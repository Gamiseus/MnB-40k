-- The rules of Free Play: a crew and a ship in a sub-sector that goes on without them. No drawing, no battle, nothing of the
-- game. The world itself is lua/world.lua, people and their wounds are the campaign's (lua/campaign/people.lua).
--
-- Free Play is one plain table `f`, saved whole at any moment. Every function takes it, and all chance comes from it:
--
--   f = F.new({ background = "cook", seed = 7 })
--   F.travel(f, { place = "bridle" })    then F.step(f, days) as time passes, until f.stop says why it stopped
--   F.answer(f, choice)                  f.event: something has happened on the way
--   F.spec(f, opts), F.apply(f, result)  f.battle: a battle for W.battle.start, and what came of it. F.auto(f): without you
--   F.dock(f), F.leave(f)                in a place, with its market, bar, terminal and whoever is in charge: f.here
--
-- f.news holds the lines about what has changed until F.read(f). The parts are in lua/freeplay/.
local W = MnB40k
local C = W.campaign or require("mud_and_blood_40000/campaign")
local F = { World = W.world or require("mud_and_blood_40000/world") }

F.INVASION, F.ORE_SHIP = 60, 120           -- days: the Orks and the swarm arrive, and the ore ship docks
local MOODS = 14                           -- days a mood lasts when nothing is said
local EVENT_HOURS, EVENT_CHANCE = 6, 0.05  -- how often something may happen on the way, and how likely it is each time
F.MEMORY = 60                          -- events that aren't told again until so many days have passed

local copy, clamp = C.copy, C.clamp
function F.roll(f, stream, n) return C.roll(f, stream, n) end
function F.chance(f, stream, share) return C.roll(f, stream) < share end
function F.pick(f, stream, list) return C.pick(f, stream, list) end
function F.say(f, text, names, small) C.say(f, text, names, small) end
function F.person(f, id) return C.person(f, id) end
function F.party(f) return f.world.parties[f.party] end
--- The place your ship lies at, or nil.
function F.place(f) local p = F.party(f) return p.at and f.world.places[p.at] end
function F.today(f) return F.World.day(f.world) end
--- The news that has been read is over.
function F.read(f) local news = f.news f.news, f.changes = {}, {} return news end

-- Money, names and what people think. -----------------------------------------------------------------------------------
--- Changes your money. What you don't have becomes a debt.
function F.pay(f, n, why)
  n = C.round(n)
  if n == 0 then return end
  f.money = f.money + n
  if f.money < 0 then f.debt, f.money = (f.debt or 0) - f.money, 0 end
  f.changes[#f.changes + 1] = { id = "money", n = n, why = why }
end
function F.fame(f, n)
  f.fame = clamp(f.fame + n, 0, 1000)
  if n > 0 then f.known = F.today(f) end
end
function F.honour(f, n) f.honour = clamp(f.honour + n, -100, 100) end
--- What a faction, a leader or a place thinks of you, -100 to 100. A place also hears what its owner thinks.
function F.opinion(f, id)
  local own = f.opinion[id] or 0
  local place = f.world.places[id]
  if place and place.owner then own = own + (f.opinion[place.owner] or 0) * 0.35 end
  return clamp(own, -100, 100)
end
function F.think(f, id, n)
  if not id or n == 0 then return end
  local leader = F.LEADERS[id]
  -- Whoever keeps his word is liked by some, and others respect the opposite.
  if leader and n > 0 then
    if leader[4] == "decent" then n = n * (1 + f.honour / 200) elseif leader[4] == "ruthless" then n = n * (1 - f.honour / 200) end
  end
  f.opinion[id] = clamp((f.opinion[id] or 0) + n, -100, 100)
end

-- Modifiers: { id, n, til, tag }. Times something: speed, fuel_use, prices, searches, hire, pay, ambush, train, fights, bounty,
-- ship_damage. Or being there is enough: advance (nobody pays any), no_hire, no_accounts, no_medic, hunted, listed, dead, warned, at_<place>.
function F.mod(f, id, n, days, tag) f.mods[#f.mods + 1] = { id = id, n = n, til = days and F.today(f) + days, tag = tag } end
function F.times(f, id)
  local n = 1
  for i = 1, #f.mods do if f.mods[i].id == id then n = n * f.mods[i].n end end
  return n
end
function F.unmod(f, tag) for i = #f.mods, 1, -1 do if f.mods[i].tag == tag then table.remove(f.mods, i) end end end
--- Something on everybody's mind.
function F.mood(f, text, n, days) f.moods[#f.moods + 1] = { text = text, n = n, til = F.today(f) + (days or MOODS) } end

-- Effects. --------------------------------------------------------------------------------------------------------------
-- What anything here can change, as plain data that can wait in the state (`later`). In a text or an id, "$place", "$owner",
-- "$client", "$ruler", "$to" are what it is about: ctx = { place, client, person, other, job, n }.
--   money, wages (weeks of them), food (days of it), fuel, hull, goods = { good = n }, lose = { good = share }
--   days (nobody goes anywhere for so long), mood = { text, n, days }, fame, honour, think = { id = n }, ports = n (all of them)
--   mod = { { id, n, days, tag } }, unmod = "tag", flags = { id = value }, deed = "id" or a list: what companions judge you by
--   like = { companion = n }, wound, kill, xp = n, leave = n, join = { { unit, n, rank =, name =, bond =, merc = } }
--   person = "leaves", "dies", "wounded", "loyal", "angry", "better", "learns": the one it is about
--   later = { { days, effect } or { days, event = "id" } }, hunt = { "name", days, strength, faction }, fight = { a battle: F.meet_battle }
--   job = "fail", "drop", "done", { pay = times, late = days }, shut = { rooms, days }, room = "id" (one more), wreck = rooms lost
--   ban = days (at ctx.place), favours, prisoners = { n, faction }, place = { rich, troops, people, stock = { good = days } } at ctx.place,
--   say = "a line", chance = { share, this, otherwise }, run = "a name in F.RUN" (also: a second one)
F.RUN = {}
local function id_of(f, id, ctx)
  if id == "$place" then return ctx.place elseif id == "$to" then return ctx.to
  elseif id == "$owner" then return ctx.place and f.world.places[ctx.place].owner
  elseif id == "$ruler" then return ctx.place and F.ruler(f, ctx.place)
  elseif id == "$client" then return ctx.client end
  return id
end
local function names(f, ctx)
  local p = ctx.person and C.person(f, ctx.person)
  return {
    place = ctx.place and F.place_name(f, ctx.place), to = ctx.to and F.place_name(f, ctx.to), name = p and p.name or ctx.name, n = ctx.n,
    owner = ctx.place and F.faction_name(f, f.world.places[ctx.place].owner or "free"), ruler = ctx.place and F.leader_name(F.ruler(f, ctx.place)),
    client = ctx.client and (F.LEADERS[ctx.client] and F.leader_name(ctx.client) or F.FACTIONS[ctx.client] and F.faction_name(f, ctx.client) or F.place_name(f, ctx.client)), who = ctx.who,
  }
end
F.names = names

local DO = {
  money = function(f, n, ctx) F.pay(f, n, ctx.why) end,
  wages = function(f, n, ctx) F.pay(f, n * F.wages(f), ctx.why) end,
  food = function(f, n) if n < 0 then F.eat(f, -n * F.eats(f)) else F.load(f, "grain", math.ceil(n * F.eats(f))) end end,
  fuel = function(f, n) f.ship.fuel = clamp(f.ship.fuel + n, 0, F.tank(f)) end,
  hull = function(f, n) F.hull(f, n) end,
  goods = function(f, t) for _, g in ipairs(C.sorted(t)) do F.load(f, g, t[g]) end end,
  lose = function(f, t) for _, g in ipairs(C.sorted(t)) do F.load(f, g, -math.ceil((f.ship.cargo[g] or 0) * t[g])) end end,
  days = function(f, n) f.busy = math.max(f.busy or 0, F.World.now(f.world)) + n end,
  mood = function(f, m) F.mood(f, m[1], m[2], m[3]) end,
  fame = function(f, n) F.fame(f, n) end,
  honour = function(f, n) F.honour(f, n) end,
  think = function(f, t, ctx) for _, id in ipairs(C.sorted(t)) do F.think(f, id_of(f, id, ctx), t[id]) end end,
  ports = function(f, n) for _, p in ipairs(F.map.places(f.world)) do F.think(f, p.id, n) end end,
  mod = function(f, list) for _, m in ipairs(list) do F.mod(f, m[1], m[2], m[3], m[4]) end end,
  unmod = function(f, tag) F.unmod(f, tag) end,
  flags = function(f, t) for k, v in pairs(t) do f.flags[k] = v end end,
  deed = function(f, d) for _, id in ipairs(type(d) == "table" and d or { d }) do F.deed(f, id) end end,
  like = function(f, t) for _, id in ipairs(C.sorted(t)) do F.companion_likes(f, id, t[id]) end end,
  wound = function(f, n) F.hurt(f, n) end,
  kill = function(f, n, ctx) F.hurt(f, n, ctx.why or "died on board") end,
  xp = function(f, n) for _, p in ipairs(F.crew(f)) do C.learn(f, p, n) end C.tell_promotions(f) end,
  leave = function(f, n, ctx) F.desert(f, n, ctx.why) end,
  join = function(f, list, ctx)
    for _, j in ipairs(list) do ctx.joined = F.join(f, j[1], j[2] or 1, j)[1] end
  end,
  person = function(f, what, ctx) F.happens_to(f, ctx.person, what) end,
  later = function(f, list, ctx)
    for _, l in ipairs(list) do
      f.later[#f.later + 1] = { day = F.today(f) + l[1], effect = copy(l[2]), event = l.event, ctx = copy({ place = ctx.place, client = ctx.client, person = ctx.person or ctx.joined and ctx.joined.id, to = ctx.to, n = ctx.n, name = ctx.name }) }
    end
  end,
  hunt = function(f, h) F.hunt(f, h[1], h[2], h[3], h[4]) end,
  -- An event's fight isn't the job's: winning it doesn't do the job.
  fight = function(f, b, ctx) F.meet_battle(f, b, { place = ctx.place, client = ctx.client, person = ctx.person, name = ctx.name }) end,
  job = function(f, what, ctx) F.job_changes(f, ctx.job, what) end,
  shut = function(f, s) F.shut_rooms(f, s[1], s[2]) end,
  room = function(f, id) F.add_room(f, id, true) end,
  wreck = function(f, n) F.wreck_rooms(f, n) end,
  ban = function(f, n, ctx) if ctx.place then f.banned[ctx.place] = F.today(f) + n end end,
  favours = function(f, n) f.favours = f.favours + n end,
  prisoners = function(f, p) if p[1] < 0 then table.remove(f.prisoners, 1) else F.take_prisoners(f, p[1], p[2]) end end,
  place = function(f, e, ctx) F.place_changes(f, ctx.place, e) end,
  chance = function(f, c, ctx) F.effect(f, F.chance(f, "luck", c[1]) and c[2] or c[3], ctx) end,
  run = function(f, name, ctx) F.RUN[name](f, ctx) end,
  also = function(f, name, ctx) F.RUN[name](f, ctx) end,
  say = function(f, text, ctx) F.say(f, text, names(f, ctx)) end,
}
F.DO = DO
-- Money comes before what it is spent on, and the line that tells it comes last.
local ORDER = { "unmod", "money", "wages", "food", "goods", "lose", "job", "join", "person" }
local first = {}
for i, key in ipairs(ORDER) do first[key] = i end
local rest = {}
for key in pairs(DO) do if not first[key] and key ~= "say" then rest[#rest + 1] = key end end
table.sort(rest)
for _, key in ipairs(rest) do ORDER[#ORDER + 1] = key end
ORDER[#ORDER + 1] = "say"
function F.effect(f, e, ctx)
  if not e then return end
  ctx = ctx or {}
  for _, key in ipairs(ORDER) do if e[key] ~= nil then DO[key](f, e[key], ctx) end end
end

for _, part in ipairs({ "setting", "ship", "crew", "companions", "talk", "you", "ports", "holdings", "battle", "work", "events", "war", "mend" }) do
  local rules = require("mud_and_blood_40000/freeplay/" .. part)
  if jit then jit.off(rules, true) end
  rules(F, C)
end

-- The pages and battles of it, when there is a game around the rules.
if W.battle and W.battle.mode then
  for _, part in ipairs({ "play", "walk" }) do require("mud_and_blood_40000/freeplay/" .. part)(F, C) end
end

-- A new game. -----------------------------------------------------------------------------------------------------------
--- What a game has before anything has happened.
function F.blank()
  return {
    turn = 0, money = 0, favours = 0, known = 0,
    people = {}, dead = {}, next_id = 1, group = 1, totals = {}, flags = {}, count = { lost = 0, vehicles_lost = 0, wins = 0, losses = 0, jobs = 0, failed = 0, traded = 0, refugees = 0 },
    news = {}, log = {}, changes = {}, opinion = {}, mods = {}, moods = {}, morale = 55, later = {}, told = {}, banned = {}, hunts = {}, jobs = {}, prisoners = {}, bodies = 0,
    quests = {}, holds = {}, businesses = {}, unpaid = 0, starved = 0, active = 0, seen = {},
  }
end
--- options: background, seed, name; and how rough it is: one_life, heir (somebody of your crew takes over), harsh (1 to 3).
function F.new(options)
  local o = copy(options or {})
  o.background, o.seed, o.harsh = o.background or "guard_deserter", o.seed or 1, o.harsh or 2
  local rule = F.BACKGROUNDS[o.background]
  if not rule then return nil, "Nobody has lived like that: " .. tostring(o.background) end
  local f = F.blank()
  f.version, f.seed, f.rng, f.options, f.fame, f.honour = 1, o.seed, {}, o, rule.fame or 20, rule.honour or 0
  f.sides = { you = { army = rule.army or "guard", origin = rule.origin or "cadian" } }
  F.now = f
  f.world = F.map.new(o.seed)
  F.start_you(f, rule)
  F.start_companions(f)
  F.start_war(f)
  F.arrive_at(f, F.party(f).at)
  return f
end

--- Call it with a game that was taken out of a store, before anything else.
function F.resume(f) F.now = f return f end

-- Time. -----------------------------------------------------------------------------------------------------------------
--- Why nobody can go on just now: "over", "battle", "event", "captive", or nil.
function F.stops(f) return f.over and "over" or f.battle and "battle" or f.event and "event" or f.captive and "captive" or nil end
--- Lets time pass, on the way or in a place. It ends early when something needs an answer: f.stop says what, and
--- "arrived" that you are there. Gives back the days that are left.
function F.step(f, days)
  f.stop = F.stops(f)
  if f.stop and f.stop ~= "captive" then return days end
  F.now = f
  local left = F.map.step(f.world, days)
  f.stop = F.stops(f) or f.arrived and "arrived" or nil
  f.arrived = nil
  return left
end
--- Lets days pass where you are, and stops for whatever needs you.
function F.wait(f, days)
  local left = F.step(f, days)
  return days - left
end
--- Sets off: { place = id }, { party = id } or { x =, y = }. false and why not.
function F.travel(f, goal)
  F.now = f
  local why = F.stops(f)
  if why then return false, "Something needs you first." end
  if f.busy and f.busy > F.World.now(f.world) then return false, "You can't leave yet." end
  if goal.place and not F.map.open(f.world, goal.place) then return false, "There's nothing there." end
  if f.ship.gone then return false, "You have no ship." end
  if f.here then F.leave(f) end
  local ok = F.map.go(f.world, F.party(f), goal)
  if not ok and F.party(f).at then F.arrive_at(f, F.party(f).at) end
  return ok
end
function F.busy(f) return f.busy ~= nil and f.busy > F.World.now(f.world) end

function F.hour(f)
  local w, you = f.world, F.party(f)
  if you.goal and not F.busy(f) then F.burn(f, 1 / 24) end
  F.hunters_hour(f)
  if w.hour % EVENT_HOURS == 0 and not F.stops(f) and not you.at and not f.captive and F.chance(f, "events", EVENT_CHANCE) then F.draw_event(f, F.MEMORY) end
  if F.stops(f) and f.stop == nil then w.stop = true end
end
--- What has come due.
local function come_due(f)
  local due, wait = {}, {}
  for _, l in ipairs(f.later) do table.insert(l.day <= f.turn and due or wait, l) end
  f.later = wait
  for _, l in ipairs(due) do
    if l.effect then F.effect(f, l.effect, l.ctx) end
    if l.event then
      if F.stops(f) or not F.start_event(f, l.event, l.ctx, true) then
        l.day, l.tries = f.turn + 1, (l.tries or 0) + 1
        if l.tries < 20 then f.later[#f.later + 1] = l end
      end
    end
  end
end
function F.day(f)
  f.turn = F.today(f)
  for i = #f.mods, 1, -1 do if f.mods[i].til and f.mods[i].til <= f.turn then table.remove(f.mods, i) end end
  for i = #f.moods, 1, -1 do if f.moods[i].til <= f.turn then table.remove(f.moods, i) end end
  F.war_day(f)
  F.ship_day(f)
  F.crew_day(f)
  F.companions_day(f)
  F.you_day(f)
  F.jobs_day(f)
  F.holdings_day(f)
  F.captive_day(f)
  come_due(f)
  -- People forget whoever isn't heard of.
  if f.turn - f.known > 20 then f.fame = math.max(0, f.fame - (F.has_room(f, "trophy_room") and 0.5 or 1)) end
  if F.stops(f) and f.stop == nil then f.world.stop = true end
end

return F
