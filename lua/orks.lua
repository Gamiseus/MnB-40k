-- The Orks as a crowd: mobs and their bosses, the itch and the Waaagh!.
-- What they do to each other is in ork_acts.lua, what each kind of them can do in ork_units.lua.
local W = MnB40k
local A = W.army
local O = {}
local OWNER = "orks"
local sin, cos, atan2, sqrt, min, max, floor, pi = math.sin, math.cos, math.atan2, math.sqrt, math.min, math.max, math.floor, math.pi

-- The numbers. ----------------------------------------------------------------------------------------------------------
local STEP = 0.5                                     -- seconds between two looks at a mob
local MOB = {
  brave = 8, fast = 15, hard = 25, most = 30,        -- how many it takes until none is pinned, they run faster, they hit harder
  harder = 1.25,                                     -- how much harder
  leads = 5,                                         -- how many follow somebody who is no boss
  argue = 10,                                        -- seconds of arguing after a boss has been killed
  touch = 40, merge = 3,                             -- pixels between two mobs that count as touching, and the seconds until they are one
  charge = 380, passing = 160,                       -- how far off they go for an enemy: where they stand, and on their way somewhere
}
local ITCH = {                                       -- in a second
  idle = 0.8, near = 2.4, walk = 0, fight = -4,      -- standing about; the same with a fight in earshot; walking; fighting
  ears = 900,                                        -- how far they hear one
  shuffle = 30, shove = 60, shout = 85,              -- from where on it shows, and how
}
local BAR = {
  each = 0.04, crowd = 0.25, near = 350, most = 3,   -- in a second: for each Ork who fights, more for each other mob that near, at most
  fall = 0.5,                                        -- and in quiet
  stages = { 30, 60, 100 }, wait = 15,               -- how long the crowd waits at 100 before somebody starts it anyway
}
local WAAAGH = { bellow = 3, jump = 350, every = 0.8, short = 8, long = 16, resist = 0.75, daze = 8 }   -- every: seconds between two jumps
local JOSTLE = 0.2                                   -- how much of the game's penalty for friends close by is left
local GANG = 3                                       -- how many go for one enemy while there are others
local BLOW = 2.6                                     -- seconds between two blows of one Ork
local MELEE = 20                                     -- added to an Ork's combat skill hand to hand
local QUIET = 30                                     -- after so long without a fight the next one is a new one
local ROOM = 18                                      -- how loosely a crowd stands
local NEAR = 600                                     -- how close an enemy is whom they are fighting
local CHARGE = 15                                    -- seconds a mob runs that nobody told to

-- By soldier, until he is forgotten.
local function by_soldier() return setmetatable({}, { __mode = "k" }) end
local fought, noises = by_soldier(), {}              -- when each last fought, by soldier; where shots were heard, by square
local posing, slides, heading, blows = {}, {}, by_soldier(), by_soldier()
local chases, hunted = {}, {}                        -- by soldier: whom he goes for; by enemy: how many do
local chance = W.rng("orks")
local says = W.armies.orks.says

-- Small things. ---------------------------------------------------------------------------------------------------------
local function distance(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function ork(s) return s and s.wh and s.wh.army == "orks" end
--- What this file remembers of a soldier. Saved with him.
local function own(s)
  s.wh.orks = s.wh.orks or {}
  return s.wh.orks
end
O.own = own
--- What it remembers of a side: bar, stage, waaagh, when it began to fight, and for ork_acts.lua what goes on between its Orks.
local function crowd(side)
  local all = W.state.orks
  if not all then
    all = {}
    W.state.orks = all
  end
  all[side] = all[side] or { bar = 0, stage = 0, acts = {} }
  return all[side]
end
O.crowd = crowd
O.distance, O.chance = distance, chance
local NONE = {}
local function trait(s) return ork(s) and A.trait(A.unit(s).traits[1]) or NONE end
local function small(s) return trait(s).small end
O.ork, O.trait, O.small = ork, trait, small
local function face(s, at) s.rotation = atan2(s.y - at.y, s.x - at.x) + 1.5 end
O.face = face

-- Every line an Ork says comes through here. The game's voices don't fit them, so they are silent until there are sounds.
W.voice = W.voice or function() end

local spoken = {}
--- A line over his head, out of the pack's `says`, at most one every few seconds for a side unless it matters.
local function say(s, id, matters)
  W.voice(s, id)
  local lines, now = says[id], W.now()
  if not lines or not matters and now - (spoken[s.faction] or -9) < 3 then return end
  if s.faction == "axis" and s.flagged <= 0 then return end
  spoken[s.faction] = now
  floatyText(s, lines[chance(#lines)])
end
O.say = say

--- A pose for some seconds. Where the game would go on from it by itself, frame() ends it before.
local function pose(s, name, seconds)
  if s.pinned == 1 then return end
  s.state, s.stateTimer, s.actionTimer, s.aim, s.targetx, s.targety = name, seconds + 1, seconds + 0.2, 0, s.x, s.y
  posing[s] = { name = name, till = W.now() + seconds }
end
O.pose = pose
local function knock_down(s, seconds) s.state, s.stateTimer, s.actionTimer, s.aim, s.pinned = "pinned", seconds, seconds + 0.2, 0, 0 end
O.knock_down = knock_down

local function on_map(x, y) return x > 20 and x < player.endLine + 600 and y > 20 and y < QM.Camera.height() - 20 end
--- Moves him a little against his will. At a wall or the edge he stays where he is.
local function slide(s, dx, dy, seconds)
  local x, y = s.x + dx, s.y + dy
  if not on_map(x, y) or QM.Obstacles.at(x, y)[1] then return end
  QM.AI.clear(s)
  heading[s] = nil
  slides[#slides + 1] = { s = s, dx = dx / seconds, dy = dy / seconds, left = seconds }
end
O.slide = slide

local function buff(s, name, on)
  local o = own(s)
  o.buffs = o.buffs or {}
  if (o.buffs[name] or false) == on then return end
  o.buffs[name] = on or nil
  if on then QM.Buffs.give(s, W.id(name)) else QM.Buffs.remove(s, W.id(name)) end
end
O.buff = buff

--- Sends him somewhere. The same spot again costs nothing and doesn't take the gun off his shoulder.
local function go(s, x, y, force)
  local h = heading[s]
  if h and (h.x - x) ^ 2 + (h.y - y) ^ 2 < 200 and QM.AI.order(s) then return end
  heading[s] = { x = x, y = y }
  QM.AI.move(s, x, y, force)
end
O.go = go
local function stay(s)
  local h = heading[s]
  if h and h.stay and QM.AI.order(s) then return end
  heading[s] = { x = s.x, y = s.y, stay = true }
  QM.AI.hold(s)
end
local function loose(s)
  heading[s] = nil
  QM.AI.clear(s)
end
O.stay, O.loose = stay, loose

local function seen(foe, d) return (foe.flagged > 0 or d < 500) and not hasBuffByTag("camo", foe) and not hasBuffByTag(W.id("ork_hidden"), foe) end
--- The nearest enemy he can know of, and how far off he is. `better(foe)` picks out who counts.
local function nearest_foe(at, side, reach, better)
  local best, least
  A.near(at.x, at.y, reach, function(foe, d)
    if (not least or d < least) and seen(foe, d) and (not better or better(foe)) then best, least = foe, d end
  end, W.other(side))
  return best, least
end
O.nearest_foe = nearest_foe

-- A mob. ----------------------------------------------------------------------------------------------------------------
-- What a group of this kind carries beyond the others, in g.mob: spot (where it belongs), going and since (on its way there), run,
-- back (called back: until when nobody chases), prey (whom it was told to go for), n (its size), argue, deaf and off (until when it argues,
-- doesn't listen, runs by itself), ring (round what they stand), strays (who does what he likes), band (specialists, no crowd),
-- banner and no_itch (until when it sees a banner, and one that is waved), obeys (until when it does exactly what it is told),
-- hears (everybody hears its boss, however far off).
local function list_of(g)
  local out = {}
  for _, id in ipairs(g.members) do
    local s = A.by_id(id)
    if s and A.fit(s) then out[#out + 1] = s end
  end
  return out
end
O.list = list_of
--- The soldier or the vehicle with that id.
local function thing(id)
  local s = A.by_id(id)
  if s then return s end
  for _, v in ipairs(player.deployedVehicles) do if v.id == id then return v end end
end
O.thing = thing
local function middle(list)
  local x, y = 0, 0
  for _, s in ipairs(list) do x, y = x + s.x, y + s.y end
  return x / max(1, #list), y / max(1, #list)
end
local function mob_of(s)
  local g = s.wh.group and W.groups.of(s)
  return g and g.kind == "mob" and g or nil
end
O.mob_of = mob_of
local function boss_of(g) return A.by_id(g.leader) end
O.boss_of = boss_of
local function radius(n) return ROOM * sqrt(n) + 10 end

local function leads(s) return W.muster.leads(s.wh.character or s.wh.unit, s.wh.origin) or MOB.leads end
O.leads = leads
-- Who is bigger. What he can lead comes first, then what he can take.
local function rank(s) return (small(s) and 0 or leads(s) * 1000) + s.maxHealth + s.wh.level end
local function biggest(list, but)
  local best
  for _, s in ipairs(list) do if s ~= but and (not best or rank(s) > rank(best)) then best = s end end
  return best
end

local function mob(g)
  if not g.mob then
    local x, y = middle(list_of(g))
    g.mob = { spot = { x = x, y = y }, since = W.now(), n = #g.members, calm = 0 }
  end
  return g.mob
end
O.mob = mob

-- Those past what the boss can keep in line, the furthest from him first. They do what they like.
local function find_strays(g, m, list)
  local boss = boss_of(g)
  m.strays = nil
  if not boss or m.band or #list <= leads(boss) or m.hears or W.now() < (m.obeys or 0) then return end
  local far = {}
  for i, s in ipairs(list) do far[i] = { s.id, distance(s, boss) } end
  table.sort(far, function(a, b) return a[2] < b[2] end)
  m.strays = {}
  for i = leads(boss) + 1, #far do m.strays[far[i][1]] = true end
end

-- Everybody has a number, and with it a place in the crowd, the boss the middle one.
local function slots(g, list)
  local taken = {}
  for _, s in ipairs(list) do
    local o = own(s)
    if s.id == g.leader then o.slot = 0 end
    if o.slot and (taken[o.slot] or o.slot > #list + 3 or o.slot == 0 and s.id ~= g.leader) then o.slot = nil end
    if o.slot then taken[o.slot] = true end
  end
  local free = 0
  for _, s in ipairs(list) do
    if not own(s).slot then
      repeat free = free + 1 until not taken[free]
      own(s).slot = free
    end
  end
end

local function tiers(m, list)
  local n, crowd_ = 0, 0
  for _, s in ipairs(list) do
    if A.unit(s).mob then crowd_ = crowd_ + 1 end
    if not trait(s).uncounted then n = n + 1 end
  end
  local brave = n >= MOB.brave or W.now() < (m.banner or 0)
  m.n, m.band = n, crowd_ * 2 < #list or nil
  for _, s in ipairs(list) do
    buff(s, "mob_brave", brave)
    buff(s, "mob_fast", n >= MOB.fast)
    buff(s, "stuck_in", m.run == true)
    own(s).hard = n >= MOB.hard or nil
    -- The game wears down the player's side alone. An Ork's heart is the size of his mob, whoever leads it.
    if brave or own(s).waaagh then s.morale = max(s.morale, s.maxMorale) end
  end
end

--- He is larger and tougher from now on.
local function grow(s, health, scale)
  local o, unit = own(s), A.unit(s)
  s.maxHealth, s.health = s.maxHealth + health, s.health + health
  o.scale = min(unit.scale + 0.45, (o.scale or unit.scale) + scale)
  A.look(s, o.scale)
end
O.grow = grow

local function warboss(s)
  local o = own(s)
  if s.wh.unit ~= "nob" or s.wh.commander or (o.won or 0) < 2 and (o.waaaghs or 0) < 2 then return end
  o.scale = nil
  A.dress(s, "warboss", { control = s.playerControlled == 1 })
  s.wh.orks = o
  say(s, "warboss", true)
  W.emit("ork_warboss", s)
end

--- Makes him the boss of a mob: a level, all his health, a bigger look and a name. `won` when he took the job by force.
local function crown(g, s, won, old)
  old = old or g.leader and boss_of(g)
  local o = own(s)
  s.wh.level = s.wh.level + 1
  s.health = s.maxHealth
  grow(s, 20, 0.12)
  if not o.title then
    o.title = true
    s.name = s.name .. " " .. says.titles[chance(#says.titles)]
  end
  if won then o.won = (o.won or 0) + 1 end
  -- Whoever the player was leading himself hands that on, or the game would find nobody left to play.
  if old and old.playerControlled == 1 and mob(g).hand ~= old.id then s.playerControlled, s.npc, old.playerControlled, old.npc = 1, 0, 0, 1 end
  W.groups.lead(g, s)
  warboss(s)
  W.emit("ork_boss", g, s, old, won)
end
O.crown = crown

local function shout(list, seconds)
  for _, s in ipairs(list) do if not A.busy(s) and not small(s) then pose(s, "flare3", seconds * (0.7 + chance() * 0.3)) end end
end
O.shout = shout

-- Where each of them stands: somewhere in the crowd, always the same somewhere. Never a shape, but for Stormboyz.
local function place(s, m, list, i, foe)
  local t = trait(s)
  if m.ring then
    local a = i / #list * 2 * pi
    return m.ring.x + cos(a) * m.ring.r, m.ring.y + sin(a) * m.ring.r
  end
  if t.place then
    local x, y = t.place(s, m, list, i, foe)
    if x then return x, y end
  end
  local k = own(s).slot or 0
  local a, r = k * 2.4 + s.id % 7 * 0.05, ROOM * sqrt(k) * (A.mounted(s) and 2 or 1) + s.id % 5 * 2
  local x, y = m.spot.x + cos(a) * r, m.spot.y + sin(a) * r
  return max(20, min(player.endLine + 600, x)), max(25, min(QM.Camera.height() - 25, y))
end

-- He fights, and with him his side.
local function in_contact(s)
  local c, now = crowd(s.faction), W.now()
  if now - (c.fought or -99) > QUIET then c.contact = now end
  fought[s], c.fought = now, now
end

-- The game's own hand to hand, begun at once: by itself a man waits up to three seconds and loses whoever takes a step.
local function strike(s, foe)
  if s.state:find("^attack") or s.state == "parry" then return end
  loose(s)
  in_contact(s)
  s.state, s.stateTimer, s.actionTimer, s.aim, s.targetPointer, s.vehicleTarget, s.targetx, s.targety = "attack1", chance() * 0.3, 3, 0, foe.id, 0, s.x, s.y
  face(s, foe)
end

local function chase(s, prey)
  local old = chases[s]
  if old == prey then return end
  if old then hunted[old] = hunted[old] > 1 and hunted[old] - 1 or nil end
  chases[s] = prey
  if prey then hunted[prey] = (hunted[prey] or 0) + 1 end
end

-- What one of them does now, unless he is busy with something better.
local function drive(s, g, m, list, i, foe, wild, told)
  local t, now = trait(s), W.now()
  local stray = m.strays and m.strays[s.id]
  local reach = t.charge and ((now < (m.back or 0) or g.fire ~= "will") and 60 or wild and 900 or stray and 700 or m.going and MOB.passing or t.charge)
  local prey = not m.ring and reach and told and distance(s, told) < 600 and told or not m.ring and reach and (t.prey and t.prey(s, reach)
    or foe and (nearest_foe(s, g.side, reach, function(e) return chases[s] == e or (hunted[e] or 0) < GANG end) or nearest_foe(s, g.side, reach))) or nil
  chase(s, prey)
  if prey then
    -- One with teeth of its own, or on something that has them, does the last steps and the biting by itself.
    local beast = s.creature and s or A.mounted(s)
    if beast and distance(s, prey) < (prey.weapon and 150 or 220) then
      loose(s)
      in_contact(s)
      beast.creature.foe = prey.id
    elseif distance(s, prey) > 30 or not prey.weapon then go(s, prey.x, prey.y, true)
    elseif now >= (blows[s] or 0) then
      blows[s] = now + BLOW * (0.7 + chance() * 0.6)
      strike(s, prey)
    end
    return
  end
  if now < (m.argue or 0) then return stay(s) end
  if stray and distance(s, m.spot) < 400 then
    local o = own(s)
    if now > (o.whim or 0) then
      local a = chance() * 2 * pi
      o.whim = now + 5 + chance() * 6
      go(s, m.spot.x + cos(a) * 200, max(25, min(QM.Camera.height() - 25, m.spot.y + sin(a) * 200)), false)
    end
    return
  end
  if m.going and now < m.since + s.id * 0.7321 % 1 * 1.5 then return end      -- a crowd doesn't set off all at once
  local x, y = place(s, m, list, i, foe)
  local far = (s.x - x) ^ 2 + (s.y - y) ^ 2
  if far > ((m.going or t.place) and 900 or 3600) then
    if wild and foe and not t.charge and distance(s, foe) < 130 then return stay(s) end
    -- Those who like to stand and shoot stop as soon as they can reach somebody.
    go(s, x, y, m.run or not (t.stops and foe and distance(s, foe) < s.weapon.range))
  else stay(s) end
end

-- The itch. -------------------------------------------------------------------------------------------------------------
local function noise(x, y)
  local key = floor(y / 256) * 1000 + floor(x / 256)
  local n = noises[key]
  if n then n.x, n.y, n.t = x, y, W.now() else noises[key] = { x = x, y = y, t = W.now() } end
end
local function hears_a_fight(x, y)
  local now = W.now()
  for key, n in pairs(noises) do
    if now - n.t > 4 then noises[key] = nil
    elseif (n.x - x) ^ 2 + (n.y - y) ^ 2 < ITCH.ears ^ 2 then return true end
  end
  return false
end

local function shove(a, b)
  local d = max(1, distance(a, b))
  face(a, b)
  pose(a, "attack2", 0.4)
  slide(b, (b.x - a.x) / d * 16, (b.y - a.y) / d * 16, 0.2)
  QM.Sounds.play("cqcHit" .. chance(5), 0.35 * stepScale(b))
end
O.shove = shove
--- A boss puts one of his own in his place.
function O.krump(s, who)
  shove(s, who)
  A.hurt(who, 25, { kind = "krump", by = s, pen = 3, paced = true })
  if A.fit(who) then knock_down(who, 2) end
end
local function mate(s, list, reach)
  local start = chance(#list)
  for k = 0, #list - 1 do
    local other = list[(start + k - 1) % #list + 1]
    if other ~= s and not A.busy(other) and not small(other) and distance(s, other) < reach then return other end
  end
end

-- How a player reads it: from 30 they can't keep still, from 60 they shove each other, from 85 they shout.
local function fidget(g, list)
  local itch = g.itch
  if itch < ITCH.shuffle then return end
  local often = (itch - ITCH.shuffle) / 70 * 0.3 + 0.04
  for _, s in ipairs(list) do
    if not A.busy(s) and not trait(s).sly and s.state == "idle" and chance() < often then
      if chance(3) == 1 then s.rotation = s.rotation + (chance() - 0.5) * 2.5
      else
        local a = chance() * 2 * pi
        local x, y = s.x + cos(a) * 14, s.y + sin(a) * 14
        if not QM.Obstacles.at(x, y)[1] then
          loose(s)
          QM.AI.move(s, x, y, true)
        end
      end
    end
  end
  if itch >= ITCH.shove and chance() < 0.3 + #list / 100 then
    local a = list[chance(#list)]
    local b = not A.busy(a) and not small(a) and mate(a, list, 45)
    if b then shove(a, b) end
  end
  if itch >= ITCH.shout then
    local s = list[chance(#list)]
    if not A.busy(s) and not small(s) then
      pose(s, "flare3", 0.8)
      say(s, "bored")
    end
  end
end

-- The Waaagh!. ----------------------------------------------------------------------------------------------------------
--- How fast the itch builds in this mob, times the usual. ork_reinforcements.lua knows better.
function O.itch_times() return 1 end
--- How full a side's bar is, 0 to 100, and its stage, 0 to 3.
function O.bar(side)
  local c = crowd(side)
  return c.bar, c.stage
end
function O.waaagh_on(side) return crowd(side).waaagh ~= nil end

local function add_to_bar(side, amount)
  local c = crowd(side)
  if c.waaagh then return end
  c.bar = max(0, min(100, c.bar + amount))
  local stage = 0
  for i, from in ipairs(BAR.stages) do if c.bar >= from then stage = i end end
  if stage > c.stage then
    local loudest
    for _, g in ipairs(W.groups.all(side)) do
      if g.kind == "mob" and boss_of(g) and (not loudest or #g.members > #loudest.members) then loudest = g end
    end
    if loudest then
      say(boss_of(loudest), "stage" .. stage, true)
      shout(list_of(loudest), 1)
    end
    W.emit("waaagh_stage", side, stage)
  end
  if stage == 3 and c.stage < 3 then c.full = W.now() end
  c.stage = stage
end
O.add_to_bar = add_to_bar

local function rowdy_ones(side)
  local n = 0
  for _, s in ipairs(A.all(side)) do if ork(s) then n = n + 1 end end
  return n
end

-- Everybody of this mob, and whoever walks with it, is in it now.
local function swept_up(c, g)
  c.waaagh.mobs[g.id] = true
  local m = mob(g)
  m.argue, m.deaf, m.off, m.ring = nil, nil, nil, nil
  local list = list_of(g)
  local x, y = middle(list)
  local function in_it(s)
    if ork(s) and not own(s).waaagh then
      own(s).waaagh = true
      c.waaagh.n = c.waaagh.n + 1
      buff(s, "waaagh", true)
    end
  end
  for _, s in ipairs(list) do in_it(s) end
  A.near(x, y, 120, in_it, g.side)
  shout(list, 0.8)
end

--- Starts it with this mob, when the bar is full. The first one bellows, and then it jumps from mob to mob.
function O.start_waaagh(g)
  local c = crowd(g.side)
  local boss = boss_of(g)
  if c.waaagh or c.bar < 100 or not boss or g.kind ~= "mob" then return false end
  mob(g)
  O.call_off(g.side)
  c.waaagh = { from = g.id, boss = boss.id, bellow = W.now() + WAAAGH.bellow, mobs = {}, n = 0 }
  for _, s in ipairs(list_of(g)) do
    A.busy(s, WAAAGH.bellow)
    loose(s)
    pose(s, "flare3", WAAAGH.bellow - 0.1)
  end
  say(boss, "waaagh", true)
  screenShake, screenShakeTimer = 2, 1
  W.emit("waaagh", g.side, "bellow", g)
  return true
end

local function end_waaagh(side, c)
  local boss = A.by_id(c.waaagh.boss)
  local mobs = c.waaagh.mobs
  c.waaagh, c.bar, c.stage, c.full = nil, 0, 0, nil
  for _, s in ipairs(player.deployedTroops) do
    if s.faction == side and ork(s) and own(s).waaagh then
      own(s).waaagh = nil
      buff(s, "waaagh", false)
    end
  end
  for _, g in ipairs(W.groups.all(side)) do
    if mobs[g.id] and g.mob then
      local x, y = middle(list_of(g))
      g.itch, g.mob.deaf, g.mob.run, g.mob.going, g.mob.spot = 0, W.now() + WAAAGH.daze, nil, nil, { x = x, y = y }
    end
  end
  if boss and A.fit(boss) then
    own(boss).waaaghs = (own(boss).waaaghs or 0) + 1
    warboss(boss)
  end
  W.emit("waaagh", side, "over")
end

local function run_waaagh(side, c)
  local now, w = W.now(), c.waaagh
  if not w then
    if c.stage == 3 and now - (c.full or now) > BAR.wait then
      -- Nobody told them to. The mob that wants it most starts it.
      local keen
      for _, g in ipairs(W.groups.all(side)) do
        if g.kind == "mob" and boss_of(g) and A.fit(boss_of(g)) and (not keen or g.itch > keen.itch) then keen = g end
      end
      if keen then O.start_waaagh(keen) end
    end
    return
  end
  if now < w.bellow then return end
  if not w.start then
    local g = W.groups.get(w.from)
    w.start, w.all = now, max(1, rowdy_ones(side))
    if g then swept_up(c, g) end
    w.first, w.jump = w.n, now + WAAAGH.every
    W.emit("waaagh", side, "on", g)
  end
  if now >= w.jump then
    w.jump = now + WAAAGH.every
    local reached = {}
    for id in pairs(w.mobs) do
      local x, y = W.groups.centre(W.groups.get(id) or { members = {} })
      if x then reached[#reached + 1] = { x = x, y = y } end
    end
    for _, g in ipairs(W.groups.all(side)) do
      local x, y = W.groups.centre(g)
      for _, from in ipairs(g.kind == "mob" and x and not w.mobs[g.id] and reached or {}) do
        if (from.x - x) ^ 2 + (from.y - y) ^ 2 <= WAAAGH.jump ^ 2 then
          swept_up(c, g)
          break
        end
      end
    end
  end
  local share = w.all > w.first and min(1, (w.n - w.first) / (w.all - w.first)) or 0
  w.till = w.start + WAAAGH.short + (WAAAGH.long - WAAAGH.short) * share
  if now >= w.till then end_waaagh(side, c) end
end

-- How a mob obeys. ------------------------------------------------------------------------------------------------------
local function settle(g, m)
  local x, y = middle(list_of(g))
  m.spot, m.going, m.run, m.back, m.prey, g.order = { x = x, y = y }, nil, nil, nil, nil, nil
end

-- What a boss of this mob would say to one of another that stands beside it: whether that one gives in without a fight.
function O.never_merges(side) return W.side(side).origin == "blood_axes" end      -- they don't trust each other
local function gives_in(big, little) return rank(big) > rank(little) * 1.25 end
O.gives_in = gives_in

-- Two mobs that have come together: after a moment they are one, if there is no doubt whose.
local function touching(g, m, list, x, y)
  if O.never_merges(g.side) then return end
  if m.band or m.going or not m.moved and not m.near then return end
  for _, b in ipairs(W.groups.all(g.side)) do
    local o = b.mob
    if b.id ~= g.id and b.kind == "mob" and o and not o.band and not o.going and b.leader and (m.moved or o.moved) and #b.members <= #g.members
      and #b.members + #g.members <= MOB.most and small(boss_of(b)) == small(boss_of(g))
      and (A.mounted(boss_of(b)) == nil) == (A.mounted(boss_of(g)) == nil) then
      local bx, by = W.groups.centre(b)
      if bx and sqrt((bx - x) ^ 2 + (by - y) ^ 2) < radius(#list) + radius(#b.members) + MOB.touch then
        local mine, his = boss_of(g), boss_of(b)
        local big, little = mine, his
        if rank(his) > rank(mine) then big, little = his, mine end
        if gives_in(big, little) then
          if m.near ~= b.id then m.near, m.near_since = b.id, W.now()
          elseif W.now() - m.near_since >= MOB.merge then
            m.near = nil
            W.groups.join(g, b)
            if big ~= mine then W.groups.lead(g, big) end
            say(big, "joined", true)
            W.emit("mobs_joined", g, b)
          end
          return
        end
      end
    end
  end
  m.near = nil
end

local function tick(g, _, list)
  local m, now = mob(g), W.now()
  m.odd = not m.odd or nil
  m.hand = g.taken
  if m.odd then return end
  local boss = boss_of(g)
  local side = crowd(g.side)
  local x, y = middle(list)
  local foe, away = nearest_foe({ x = x, y = y }, g.side, 1100)
  tiers(m, list)
  slots(g, list)
  find_strays(g, m, list)
  if now < (m.obeys or 0) then m.argue, m.deaf, m.no_itch = nil, nil, max(m.no_itch or 0, m.obeys) end
  if boss then boss.wh.lent = side.bar >= 100 and not side.waaagh and { "waaagh" } or nil end
  if m.off and (now > m.off or not foe) then
    m.off = nil
    settle(g, m)
  end
  local wild = m.off or side.waaagh and side.waaagh.mobs[g.id]
  local told
  if m.prey then
    local e = thing(m.prey)
    if e and A.fit(e) and not (e.wh and e.wh.disabled) then told, m.spot.x, m.spot.y = e, e.x, e.y else settle(g, m) end
  elseif m.off then m.spot.x, m.spot.y = foe.x, foe.y end
  if m.going then
    local there = 0
    for _, s in ipairs(list) do if distance(s, m.spot) < radius(#list) + 45 then there = there + 1 end end
    if there >= #list * 0.8 or now - m.since > 90 then m.going, m.run = nil, nil end
  end
  -- The itch.
  local fighting, grown = 0, 0
  for _, s in ipairs(list) do
    if now - (fought[s] or -99) < 3 then fighting = fighting + 1 end
    if not small(s) then grown = grown + 1 end
  end
  if grown > 0 and not side.waaagh then
    local more = fighting * 4 >= #list and ITCH.fight or m.going and ITCH.walk or (foe and away < ITCH.ears or hears_a_fight(x, y)) and ITCH.near or ITCH.idle
    if more > 0 then more = more * (m.itches or 1) * O.itch_times(g, m, x, y) end
    g.itch = max(0, min(100, g.itch + more * STEP))
  end
  if g.itch >= 100 and foe and not m.off then
    if not m.shouted then
      m.shouted = now
      shout(list, 1.5)
      if boss then say(boss, "off", true) end
    elseif now - m.shouted > 3 then
      m.off, m.shouted, m.going, m.prey = now + CHARGE, nil, nil, nil
      g.itch = 60
      W.emit("ork_act", g.side, "off_they_go", "on", { g = g.id })
    end
  elseif g.itch < 100 then m.shouted = nil end
  if fighting > 0 then
    -- Everybody who fights here adds to the bar, and more so with other mobs close by.
    local others = 0
    for _, b in ipairs(W.groups.all(g.side)) do
      if b ~= g and b.kind == "mob" then
        local bx, by = W.groups.centre(b)
        if bx and (bx - x) ^ 2 + (by - y) ^ 2 < BAR.near ^ 2 then others = others + 1 end
      end
    end
    side.rise = (side.rise or 0) + fighting * BAR.each * (1 + BAR.crowd * others)
  end
  if not wild then touching(g, m, list, x, y) end
  if not foe and not m.going and not m.ring then fidget(g, list) end
  for i, s in ipairs(list) do
    if not A.busy(s) and s.pinned == 0 and s.onFire == 0 then drive(s, g, m, list, i, foe, wild, told) end
  end
end

-- What its portrait says. The player reads the itch from words here and from what they do on the field, never from a number.
local function count_text(g)
  local m, now, c = mob(g), W.now(), crowd(g.side)
  local act = O.act_of and O.act_of(g)
  if act then return act, true end
  if c.waaagh and c.waaagh.mobs[g.id] then return "Waaagh!" end
  if m.off then return "Charging", true end
  if now < (m.argue or 0) then return "Arguing", true end
  if now < (m.deaf or 0) then return "Dazed" end
  if g.itch >= ITCH.shout then return "Shouting", true end
  if g.itch >= ITCH.shove then return "Shoving", true end
  if g.itch >= ITCH.shuffle then return "Restless" end
  if m.strays then return "Straying" end
end

local MOB_CONTROL = {
  -- It hears an order while it argues or is dazed, and follows it as soon as it can.
  order = function(g, o)
    local m, now = mob(g), W.now()
    m.spot = { x = o.x + (chance() - 0.5) * 50, y = max(30, min(QM.Camera.height() - 30, o.y + (chance() - 0.5) * 50)) }
    m.going, m.moved, m.since, m.run, m.back, m.prey, m.ring = true, true, max(now, m.argue or 0, m.deaf or 0), o.run or o.kind == "fall_back", nil, o.attack, nil
    if o.kind == "fall_back" then m.back = now + 15 end
  end,
  stop = function(g) settle(g, mob(g)) end,
  tick = tick,
  -- Only for one who is down: after a death the next one is there at once.
  leader_dead = function(g, men)
    local heir = biggest(men)
    crown(g, heir)
    mob(g).argue = W.now() + MOB.argue
    return heir
  end,
  joins = function(g, s) return #g.members < MOB.most and not mob(g).band and A.unit(s).mob == true and small(s) == small(boss_of(g) or s) end,
  count_text = count_text,
}
W.control("mob", MOB_CONTROL)
-- A mob that has been taught to hold its fire and to fall back, as the Blood Axes' are. It is a mob in everything else.
local taught = { drill = true, shapeless = true }
for key, fn in pairs(MOB_CONTROL) do taught[key] = fn end
W.control("taught_mob", taught)

W.on("soldier_dead", function(s, by, how)
  chase(s, nil)
  local g = W.groups.of(s)
  if not (g and g.kind == "mob") or g.leader then return end
  local men = list_of(g)
  local taker = how == "takeover" and by and by.wh.group == g.id and by
  local heir = taker or biggest(men, s)
  if not heir then return end
  crown(g, heir, taker ~= nil and taker ~= false, s)
  if not taker then
    mob(g).argue = W.now() + MOB.argue
    say(heir, "heir", true)
    for _, o in ipairs(men) do if not A.busy(o) and not small(o) and chance(4) == 1 then pose(o, "flare3", 1 + chance() * 2) end end
  end
end, OWNER)

-- They fight in a heap. The game takes 25 points off a man's aim, and off his blows, for each friend within 20 pixels.
for _, unit in pairs(W.units) do
  if unit.army == "orks" then
    unit.body = unit.body or {}
    unit.body.obstruction = JOSTLE
  end
end

-- One of the teef for every three kills, two for a vehicle or whoever leads them.
if W.cards then
  W.cards.income("orks", { kill = function(_, victim)
    local unit = victim.weapon and A.unit(victim)
    if not victim.weapon or unit and (unit.commands or unit.node or (unit.leads or 0) >= 15 or unit.id == W.armies[unit.army].roles.leader) then return 2 end
    return 1 / 3
  end })
end

-- Who fights. -----------------------------------------------------------------------------------------------------------
--- Seconds since this side's fight began, or nil while there is none.
function O.contact(side)
  local c = crowd(side)
  return c.fought and W.now() - c.fought <= QUIET and W.now() - c.contact or nil
end
--- Whether he has fought in the last seconds.
function O.fighting(s, seconds) return W.now() - (fought[s] or -99) < (seconds or 3) end

QM.Events.on("soldier_fired", function(s, target)
  if not W.side("allied") or not target or target.faction == s.faction then return end
  noise(s.x, s.y)
  if ork(s) and distance(s, target) < NEAR then in_contact(s) end      -- a shot across the whole field is no fight
end, W.id("orks"))

QM.Damage.on(function(s, amount, source)
  local by = source.by
  local theirs = by and by.faction ~= s.faction
  if by and by.weapon and ork(by) and own(by).hard and theirs then amount = amount * MOB.harder end
  if ork(s) then
    if own(s).waaagh then amount = amount * WAAAGH.resist end
    if theirs then in_contact(s) end
  end
  if theirs and by.weapon and ork(by) then in_contact(by) end
  if O.own_hurt and by and not theirs and by ~= s and ork(s) then amount = O.own_hurt(s, amount, source) end
  return amount
end, W.id("orks"))

-- CUSTOM: an Ork is better with his hands than with a gun. The game has one skill for both. QM checked: melee_skill is a
-- weapon's, and a Nob's would then be anybody's who picks it up. A helper could be: the same number on a buff.
local skill = __qm_wk_melee_skill
function _G.__qm_wk_melee_skill(s) return skill(s) + (ork(s) and (not small(s) or trait(s).bites) and MELEE or 0) end

-- The clock. ------------------------------------------------------------------------------------------------------------
W.every(STEP, function(dt)
  for _, side in ipairs({ "allied", "axis" }) do
    if W.side(side) and W.side(side).army == "orks" then
      local c = crowd(side)
      local rise = c.rise or 0
      c.rise = nil
      if rise > 0 then add_to_bar(side, min(BAR.most, rise) * dt)
      elseif c.stage < 3 and (not O.contact(side) or W.now() - c.fought > 5) then add_to_bar(side, -BAR.fall * dt) end
      run_waaagh(side, c)
      if O.step_acts then O.step_acts(side, c, dt) end
    end
  end
end, OWNER)

W.every(0.001, function(dt)
  local now = W.now()
  for s, p in pairs(posing) do
    if s.dead == 1 or s.state ~= p.name then posing[s] = nil
    elseif now >= p.till then
      posing[s] = nil
      s.state, s.stateTimer, s.actionTimer = "idle", 0.1, 0.1
    end
  end
  for i = #slides, 1, -1 do
    local d = slides[i]
    local s = d.s
    local x, y = s.x + d.dx * dt, s.y + d.dy * dt
    d.left = d.left - dt
    if s.dead == 1 or d.left <= 0 or not on_map(x, y) then table.remove(slides, i)
    else s.x, s.y, s.targetx, s.targety = x, y, x, y end
  end
end, OWNER)

W.on("battle_start", function(fresh)
  fought, noises, posing, slides, heading, blows, spoken, chases, hunted = by_soldier(), {}, {}, {}, by_soldier(), by_soldier(), {}, {}, {}
  if fresh then return end
  -- The game goes on from this pose by firing a flare.
  for _, s in ipairs(player.deployedTroops) do if ork(s) and s.state == "flare3" then s.state, s.stateTimer = "idle", 0.1 end end
end, OWNER)

W.skill("waaagh", {
  name = "Waaagh!", text = "Starts the Waaagh! with this mob. It jumps to every mob close enough.",
  use = 1, aim = "none", cooldown = 0,
  can = function(s) return mob_of(s) ~= nil and crowd(s.faction).bar >= 100 end,
  run = function(s) return O.start_waaagh(mob_of(s)) end,
  want = function(g, view) if crowd(g.side).bar >= 100 and #view.seen > 0 then return 1 end end,
})

-- What is drawn. --------------------------------------------------------------------------------------------------------
local STAGES = { [0] = "Quiet", "Warmin' up", "Gettin' loud", "Waaagh!" }
local GREEN, HOT = { 0.35, 0.8, 0.25 }, { 1, 0.45, 0.15 }
-- How loud they are. For the enemy's Orks only what anybody can hear.
local function draw_bar(side, x)
  local c = crowd(side)
  if side == "axis" and c.stage == 0 and not c.waaagh then return end
  local part = c.waaagh and (c.waaagh.start and max(0, (c.waaagh.till - W.now()) / WAAAGH.long) or 1) or c.bar / 100
  local g, w = love.graphics, 200
  g.setColor(0, 0, 0, 0.6)
  g.rectangle("fill", x, 12, w, 30)
  g.setColor(c.stage == 3 and HOT or GREEN)
  g.rectangle("fill", x + 3, 34, (w - 6) * part, 5)
  g.setColor(1, 1, 1, 0.6)
  for i = 1, 2 do g.rectangle("fill", x + 3 + (w - 6) * BAR.stages[i] / 100, 33, 1, 7) end
  g.setFont(QM.UI.font(16))
  g.setColor(1, 1, 1)
  g.printf((side == "axis" and "Their Waaagh!: " or "Your Waaagh!: ") .. (c.waaagh and "WAAAGH!" or STAGES[c.stage]), x, 13, w, "center")
end
W.on("ready", function()
  QM.Camera.on_screen(function()
    for i, side in ipairs({ "allied", "axis" }) do
      if W.side(side) and W.side(side).army == "orks" then draw_bar(side, i == 1 and 842 or 1060) end
    end
    love.graphics.setColor(1, 1, 1)
  end, W.id("orks"))
  -- Whoever is in the Waaagh! glows with it.
  QM.Camera.on_map(function(x0, y0, x1, y1)
    if not W.side("allied") then return end
    local g, now = love.graphics, W.now()
    for _, side in ipairs({ "allied", "axis" }) do
      if W.side(side).army == "orks" and crowd(side).waaagh then
        for _, s in ipairs(A.all(side)) do
          if ork(s) and own(s).waaagh and (side == "allied" or s.flagged > 0) and s.x > x0 - 30 and s.x < x1 + 30 and s.y > y0 - 30 and s.y < y1 + 30 then
            local beat = sin(now * 11 + s.id % 7)
            g.setColor(0.35, 1, 0.2, 0.22 + 0.1 * beat)
            g.circle("fill", s.x, s.y, 19 + 3 * beat)
          end
        end
      end
    end
    g.setColor(1, 1, 1)
  end, W.id("ork_glow"))
  -- How many they are stands over the mob, since size is courage.
  QM.Draw.at("lights", function()
    if not W.side("allied") or QM.Camera.zoom() < 0.6 then return end
    local font = QM.UI.font(18)
    for _, g in ipairs(W.groups.all("allied")) do
      local boss = g.kind == "mob" and g.leader and boss_of(g)
      if boss and A.fit(boss) and g.mob and not g.mob.band then
        local n = g.mob.n
        love.graphics.setFont(font)
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.printf(n, boss.x - 39, boss.y - 51, 80, "center")
        love.graphics.setColor((n >= MOB.brave or W.now() < (g.mob.banner or 0)) and GREEN or { 0.8, 0.8, 0.75 })
        love.graphics.printf(n, boss.x - 40, boss.y - 52, 80, "center")
        for i, from in ipairs({ MOB.brave, MOB.fast, MOB.hard }) do
          if n >= from then love.graphics.rectangle("fill", boss.x - 22 + i * 10, boss.y - 31, 7, 3) end
        end
      end
    end
    love.graphics.setColor(1, 1, 1)
  end, W.id("orks"))
end, OWNER)

return O
