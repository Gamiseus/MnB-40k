-- The Orks as a crowd: mobs and their bosses, the itch, the Waaagh!, and what Orks do to each other.
-- What each kind of Ork can do is in ork_units.lua.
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
  each = 0.05, crowd = 0.25, near = 350, fall = 1,   -- in a second: for each Ork who fights, more for each other mob that near, and in quiet
  stages = { 30, 60, 100 }, wait = 15,               -- how long the crowd waits at 100 before somebody starts it anyway
}
local WAAAGH = { bellow = 3, jump = 350, short = 8, long = 16, resist = 0.75, daze = 8 }
local MELEE = 40                                     -- added to an Ork's combat skill hand to hand
local KILLS = 3                                      -- what makes a Boy grow, and think of the top job
local QUIET, CONTACT = 30, 30                        -- after so long without a fight the next one is a new one; nobody is hit by his own in its first seconds
-- How rowdy they are: how often it happens, how often it goes further than the warning, and whether anybody may die of it.
local ROWDY = {
  well_behaved = { often = 0.5, goes_on = 0.2, deaths = false },
  proppa = { often = 1, goes_on = 1, deaths = true },
  ladz = { often = 1.8, goes_on = 1, deaths = true },
}

local fought, noises = {}, {}                        -- when each last fought, by soldier; where shots were heard, by square
local posing, slides, heading, items = {}, {}, {}, {}
local chance = W.rng("orks")
local says = W.armies.orks.says

-- Small things. ---------------------------------------------------------------------------------------------------------
local function distance(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function ork(s) return s and s.wh and s.wh.army == "orks" end
local function rowdy() return ROWDY[W.option("rowdiness")] or ROWDY.proppa end
--- What this file remembers of a soldier. Saved with him.
local function own(s)
  s.wh.orks = s.wh.orks or {}
  return s.wh.orks
end
O.own = own
--- What it remembers of a side: bar, stage, waaagh, and what is going on between its Orks.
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
local function trait(s) return A.trait(A.unit(s).traits[1]) or {} end
local function small(s) return trait(s).small end
local function face(s, at) s.rotation = atan2(s.y - at.y, s.x - at.x) + 1.5 end
O.face = face

-- CUSTOM: a voice. The game's lines don't fit, so nobody says anything until there are sounds for it.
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
O.loose = loose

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
-- What a group of this kind carries beyond the others: g.mob = { spot, going, run, since, n, argue, deaf, off, contact, calm ... }.
local function list_of(g)
  local out = {}
  for _, id in ipairs(g.members) do
    local s = A.by_id(id)
    if s and A.fit(s) then out[#out + 1] = s end
  end
  return out
end
O.list = list_of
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
local function radius(n) return 14 * sqrt(n) + 12 end

local function leads(s) return W.muster.leads(s.wh.unit, s.wh.origin) or MOB.leads end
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
  if not boss or #list <= leads(boss) then return end
  local far = {}
  for i, s in ipairs(list) do far[i] = { s.id, distance(s, boss) } end
  table.sort(far, function(a, b) return a[2] < b[2] end)
  m.strays = {}
  for i = leads(boss) + 1, #far do m.strays[far[i][1]] = true end
end

local function tiers(g, m, list)
  local n = 0
  for _, s in ipairs(list) do if not trait(s).no_size then n = n + 1 end end
  m.n = n
  for _, s in ipairs(list) do
    buff(s, "mob_brave", n >= MOB.brave)
    buff(s, "mob_fast", n >= MOB.fast)
    buff(s, "stuck_in", m.run == true)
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
  if s.wh.unit ~= "nob" or (o.won or 0) < 2 and (o.waaaghs or 0) < 2 then return end
  o.scale = nil
  A.dress(s, "warboss", { control = s.playerControlled == 1 })
  s.wh.orks = o
  say(s, "warboss", true)
  W.emit("ork_warboss", s)
end

--- Makes him the boss of a mob: a level, all his health, a bigger look and a name. `won` when he took the job by force.
local function crown(g, s, won)
  local old, o = boss_of(g), own(s)
  s.wh.level = s.wh.level + 1
  s.health = s.maxHealth
  grow(s, 20, 0.12)
  if not o.title then
    o.title = true
    s.name = s.name .. " " .. says.titles[chance(#says.titles)]
  end
  if won then o.won = (o.won or 0) + 1 end
  -- Whoever the player was leading himself hands that on, or the game would find nobody left to play.
  if old and old.playerControlled == 1 then s.playerControlled, s.npc, old.playerControlled, old.npc = 1, 0, 0, 1 end
  W.groups.lead(g, s)
  warboss(s)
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
  local h = s.id * 0.618034 % 1
  local a, r = h * 2 * pi, sqrt((s.id * 0.414214) % 1) * radius(#list)
  local x, y = m.spot.x + cos(a) * r, m.spot.y + sin(a) * r
  return max(20, min(player.endLine + 600, x)), max(25, min(QM.Camera.height() - 25, y))
end

-- What one of them does now, unless he is busy with something better.
local function drive(s, g, m, list, i, foe, wild)
  local t, now = trait(s), W.now()
  local stray = m.strays and m.strays[s.id]
  local reach = t.charge and (m.back and 0 or wild and 900 or stray and 700 or m.going and MOB.passing or t.charge)
  local prey = reach and reach > 0 and foe and (t.prey and t.prey(s, reach) or nearest_foe(s, g.side, reach))
  if prey then
    if distance(s, prey) > 28 then go(s, prey.x, prey.y, true)
    elseif heading[s] then loose(s) end               -- the game's own hand to hand does the rest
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
  if far > (m.going and 900 or 3600) then
    if wild and foe and not t.charge and distance(s, foe) < 130 then return stay(s) end
    go(s, x, y, not t.stops)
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
  g.mob.argue, g.mob.deaf, g.mob.off = nil, nil, nil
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
      g.itch, g.mob.deaf, g.mob.run, g.mob.spot.x, g.mob.spot.y = 0, W.now() + WAAAGH.daze, nil, middle(list_of(g))
    end
  end
  if boss and A.fit(boss) then
    own(boss).waaaghs = (own(boss).waaaghs or 0) + 1
    warboss(boss)
  end
  W.emit("waaagh", side, "over")
end

local function run_waaagh(side, c, dt)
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
    w.first = w.n
    W.emit("waaagh", side, "on", g)
  end
  if now >= w.next_jump or not w.next_jump then end
  local share = w.all > w.first and min(1, (w.n - w.first) / (w.all - w.first)) or 0
  w.till = w.start + WAAAGH.short + (WAAAGH.long - WAAAGH.short) * share
  if now >= w.till then return end_waaagh(side, c) end
end

return O
