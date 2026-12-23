-- Support cards for either side: what pays for them, the hand of six, what they call in, and the marks on the ground.
-- Prices, times and texts are in data/cards.lua, shells and buffs in qm/70_cards.toml.
local W = MnB40k
local A = W.army
local M = {}
local MOD, OWNER = "mud_and_blood_40000", W.id("cards")
local sin, cos, atan2, sqrt, min, max, pi, floor = math.sin, math.cos, math.atan2, math.sqrt, math.min, math.max, math.pi, math.floor

-- The numbers the design leaves open. ----------------------------------------------------------------------------------
-- wait: seconds between the call and the first thing that lands, while the mark is on the ground. radius and wide: how far
-- from the spot or the line it can land. gap: seconds between two shells. Distances are pixels.
local N = {
  mortar_barrage = { wait = 3, shells = 6, gap = 0.7, radius = 130 },
  basilisk = { wait = 7, shells = 2, gap = 1.5, radius = 170, scatter = 60 },
  smoke_screen = { wait = 2, puffs = 6, gap = 70, lasts = 25 },
  munitorum_drop = { wait = 4, radius = 60, medicine = 8, heals = 60, grenades = 6, melta = 2 },
  valkyrie = { wait = 8, radius = 90, health = 6, scions = 5 },
  lightning_strike = { wait = 3, long = 900, wide = 30, shots = 26, speed = 900 },
  lobba = { wait = 4, shells = 5, gap = 0.9, radius = 260 },
  more_boyz = { wait = 3, radius = 80, boyz = 10, join = 400 },
  dakkajet = { wait = 3, long = 900, wide = 30, shots = 34, speed = 800, astray = 130 },
  burna_bommer = { wait = 4, long = 900, wide = 25, shots = 10, speed = 650, burns = 14 },
  scrap_heap = { wait = 2.5, radius = 45, cover = 60 },
  rokkit_barrage = { wait = 2, radius = 320, rokkits = 10, gap = 0.25 },
  spore_mines = { wait = 1, radius = 200, mines = 4 },
  spore_cloud = { wait = 2, radius = 170, lasts = 25 },
  endless_swarm = { wait = 3, radius = 90, gaunts = 8, reach = 450 },
  tyrannocyte = { wait = 5, radius = 90, small = 10 },
  harpy = { wait = 3.5, long = 900, wide = 35, shots = 9, speed = 520, screech = 230, pins = 5 },
  capillary_growth = { wait = 2, radius = 180, lasts = 45, heals = 5 },
  creeping_barrage = { wait = 5, across = 5, apart = 110, rows = 12, step = 75, pace = 2.2 },
  flare_shells = { wait = 2, radius = 380, lasts = 30 },
  scattered_mines = { wait = 4, mines = 14, wide = 70, high = 260 },
  reserve_section = { wait = 3, walk = 260 },
  hunter_killer_strike = { wait = 1.5, radius = 350 },
  field_works = { wait = 6, long = 520, gap = 130, cover = 70 },
  medevac_flight = { wait = 7, radius = 260 },
  orbital_lance = { wait = 10, radius = 150, burns = 1.4 },
  rok_drop = { wait = 6, radius = 180, chance = 0.5, boyz = 9 },
  grot_bomb = { wait = 2, radius = 400 },
  squigs_away = { wait = 3, radius = 50, squigs = 6 },
  drum_krew = { wait = 3, radius = 60, drummers = 3, reach = 80 },
  looted_shell = { wait = 3, radius = 110, lasts = 14, gas = 6 },
  tellyporta = { wait = 3, radius = 150, least = 250 },
  stikkbomb_rain = { wait = 3, radius = 300, bombs = 30, gap = 0.12 },
  fungus_beer = { wait = 1, radius = 300 },
  sporocyst = { wait = 3, radius = 70, health = 400, sees = 420, shoots = 2.5, mines = 12 },
  acid_rain = { wait = 3, radius = 230, lasts = 10, hurts = 3, back = 30 },
  tunnel_swarm = { wait = 5, radius = 130, least = 250 },
  hive_crone = { wait = 3.5, long = 900, wide = 60, shots = 18, speed = 520, damage = 45, sees = 900 },
  psychic_static = { wait = 0, lasts = 20 },
  regeneration = { wait = 1, radius = 300 },
  mimic_call = { wait = 1, radius = 120, lasts = 60 },
  adrenal_bloom = { wait = 1, radius = 300, lasts = 10 },
}
local HAND = 6
local VOX = 1.25                       -- a card that's ready 20% sooner cools a quarter faster
local AWAY = 1500                      -- how far off a flyer is before and after its run
local SHOT_DOWN = 2                    -- in a hundred, each second: that one soldier in range hits a flyer

-- What comes through armour, by the explosion's name. army.lua reads it from the weapons' table.
for id, pen in pairs({
  card_mortar = 0, card_basilisk = 3, card_autocannon = 2, card_dakka = 1, card_lobba = 1, card_burna = 0, card_thump = 1, card_bio = 2,
  card_mine = 2, card_hunter = 3, card_lance = 3, card_rok = 2, card_grot = 2, card_stikkbomb = 0, card_crash = 1,
}) do W.weapons[id] = { id = id, penetration = pen } end

-- What a side has. ----------------------------------------------------------------------------------------------------
-- W.state.cards: one book for each side { n, cool, used, silent, lure }, and what is under way for both: jobs, marks, air, areas.
local function state()
  local all = W.state.cards
  if not all then
    all = { jobs = {}, marks = {}, air = {}, areas = {}, eaten = {} }
    W.state.cards = all
  end
  return all
end
local function purse(side)
  local mine = W.side(side)
  return mine and W.armies[mine.army].purse
end
local function book(side)
  local all = state()
  if not all[side] then all[side] = { n = purse(side) and purse(side).start or 0, cool = {}, used = {} } end
  return all[side]
end

--- How much a side has to spend, in whole ones, and the most it can hold.
function M.has(side) return floor(book(side).n + 0.001), purse(side) and purse(side).most or 0 end

--- Gives a side some of its resource. With x and y the player sees it there when it's his. Parts of one add up.
function M.gain(side, n, x, y)
  local had, most = M.has(side)
  book(side).n = max(0, min(most, book(side).n + n))
  local more = M.has(side) - had
  if more > 0 and x and side == "allied" then QM.Particles.spawn("wh_gain", x, y - 20).text = "+" .. more .. " " .. purse(side).name end
end

--- Takes n from a side, or nothing and false when it hasn't got that much.
function M.spend(side, n)
  if M.has(side) < n then return false end
  book(side).n = book(side).n - n
  return true
end

local income = {}
--- What an army earns whoever plays it, asked at every kill and every zone: { kill = fn(side, victim, by), zone = fn(side, zone, from) },
--- each gives how many. victim may be a vehicle.
function M.income(army, def) income[army] = def end
local function earn(side, key, x, y, ...)
  local mine = W.side(side)
  local def = mine and income[mine.army]
  local n = def and def[key] and def[key](side, ...) or 0
  if n > 0 then M.gain(side, n, x, y) end
end
W.on("zone_taken", function(id, side, from)
  local zone = side and QM.Zones.get(id)
  if zone then earn(side, "zone", zone.x, zone.y, id, from) end
end, "cards")
W.on("soldier_dead", function(s, by)
  if not by or by.faction ~= s.faction then earn(W.other(s.faction), "kill", s.x, s.y, s, by) end
end, "cards")
QM.Events.on("vehicle_destroyed", function(v, by)
  if W.side(v.faction) and (not by or by.faction ~= v.faction) then
    earn(W.other(v.faction), "kill", by and by.x, by and by.y, v, by)      -- the wreck itself has been moved off the map
  end
end, OWNER)

QM.Particles.register("wh_gain", {
  top = true, live = true, setup = function(p) p.lifeSpan, p.text = 1.8, "" end,
  update = function(p, dt) p.y = p.y - 22 * dt end,
  draw = function(p)
    local fade = min(1, p.lifeSpan)
    love.graphics.setColor(0, 0, 0, fade)
    love.graphics.printf(p.text, p.x - 79, p.y + 1, 160, "center")
    love.graphics.setColor(1, 0.85, 0.35, fade)
    love.graphics.printf(p.text, p.x - 80, p.y, 160, "center")
    love.graphics.setColor(1, 1, 1)
  end,
})

-- Things that happen later, and are saved. ----------------------------------------------------------------------------
local DO = {}                          -- what a job does, by its name
local function later(seconds, what, job)
  job.what, job.at = what, W.now() + seconds
  local jobs = state().jobs
  jobs[#jobs + 1] = job
  return job
end

local chance = W.rng("cards")
local function either(n) return (chance() * 2 - 1) * n end
local function around(x, y, r)
  local a, d = chance() * 2 * pi, sqrt(chance()) * r
  return x + cos(a) * d, y + sin(a) * d
end
local function on_map(y) return max(20, min(QM.Camera.height() - 20, y)) end
local function toward(side) return side == "allied" and 1 or -1 end      -- the way to the enemy
local function own_edge(side) return side == "allied" and 320 or player.endLine - 20 end
local function apart(a, x, y) return sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end

local function hear(name, x, y)
  local cx, cy = QM.Camera.to_map(640, 360)
  QM.Sounds.play(name, max(0.08, 1 - sqrt((x - cx) ^ 2 + (y - cy) ^ 2) / 2200) * 0.8)
end

-- A mark on the ground: a circle, or a strip from x, y to x2, y2 that is `wide` to either side.
local function mark(side, id, x, y, seconds, more)
  local m = more or {}
  m.side, m.id, m.x, m.y, m.from, m.lands = side, id, x, y, W.now(), W.now() + seconds
  m.till = m.lands + (m.after or 0)
  local marks = state().marks
  marks[#marks + 1] = m
  return m
end
local function ring(side, id, x, y, after) mark(side, id, x, y, N[id].wait, { r = N[id].radius, after = after }) end

-- A shell, or anything else that falls and goes off as an explosion of qm/70_cards.toml.
local function drop(side, seconds, explosion, x, y, more)
  local job = more or {}
  job.side, job.explosion, job.x, job.y = side, explosion, x, on_map(y)
  if seconds > 1.6 and not job.quiet then later(seconds - 1.6, "sound", { name = "incoming", x = x, y = y }) end
  return later(seconds, "blast", job)
end
function DO.sound(j) hear(j.name, j.x, j.y) end
function DO.blast(j)
  createExplosion(W.id(j.explosion), j.x, j.y)
  player.explosions[#player.explosions].qmSide = j.side
  if j.shakes then later(0.6, "shake", { x = j.x, y = j.y, r = j.shakes }) end
  if j.burns then QM.Fire.start(j.x, j.y, { size = 9, time = j.burns }) end
end
function DO.shake(j) A.near(j.x, j.y, j.r, function(s) QM.Buffs.give(s, W.id("card_shaken")) end) end

local function barrage(side, id, explosion, x, y, more)
  local n = N[id]
  ring(side, id, x, y, (n.shells - 1) * n.gap)
  hear("farShot", x, y)
  for i = 1, n.shells do
    local sx, sy = around(x, y, n.scatter or n.radius)
    drop(side, n.wait + (i - 1) * n.gap, explosion, sx, sy, more and more())
  end
end

-- Smoke nobody sees through, as the game's own.
function DO.smoke(j)
  for _ = 1, 4 do
    local part = {}
    addParticle(part, "smokeScreen", j.x + either(25), j.y + either(25), chance() * 2 * pi)
    table.insert(player.particles, part)
  end
  player.losBlockers[#player.losBlockers + 1] = { type = "smoke", color = "white", x = j.x, y = j.y, radius = 50 }
  player.delayedAction[#player.delayedAction + 1] = { action = "removeSmokeLos", timer = j.lasts, arg1 = j.x, arg2 = j.y, arg3 = 0, arg4 = 0, arg5 = 0 }
  hear("smokePop", j.x, j.y)
end

-- People. -------------------------------------------------------------------------------------------------------------
local function living(ids)
  local out = {}
  for _, id in ipairs(ids) do
    local s = A.by_id(id)
    if s and A.fit(s) then out[#out + 1] = s end
  end
  return out
end
local function ids_of(list)
  local out = {}
  for i, s in ipairs(list) do out[i] = s.id end
  return out
end
local function middle(list)
  local x, y = 0, 0
  for _, s in ipairs(list) do x, y = x + s.x, y + s.y end
  return x / max(1, #list), y / max(1, #list)
end

local function walk(g, list, x, y)
  if g then return W.groups.order(g, { x = x, y = y, run = true }) end
  local mx, my = middle(list)
  for _, s in ipairs(list) do QM.AI.move(s, x + s.x - mx, on_map(y + s.y - my), true) end
end
-- They are one group from now on. Without groups.lua they only share its number.
local function gather(side, kind, leader, list, name)
  if #list == 0 then return nil end
  if not (W.groups and W.groups.make) then
    for _, s in ipairs(list) do s.wh.group = "card" .. list[1].id end
    return nil
  end
  local g = W.groups.make(side, kind, leader or list[1], list)
  if g and name then g.name = name end
  return g
end
-- Puts so many of each unit round a spot: { { "sergeant", 1 }, { "cadian", 8 } }.
local function arrive(side, units, x, y, r)
  local list = {}
  for _, entry in ipairs(units) do
    for _ = 1, entry[2] do
      local sx, sy = around(x, y, r)
      local s = A.spawn(entry[1], side, sx, on_map(sy))
      if s then list[#list + 1] = s end
    end
  end
  return list
end

-- A side's groups of one way of control, as lists of those who are fit, the nearest to the spot first.
local function bunches(side, control, x, y)
  local by, out = {}, {}
  for _, s in ipairs(A.all(side)) do
    local unit = s.wh and A.unit(s)
    if unit and s.wh.group and W.armies[unit.army].control == control and (control ~= "synapse" or not unit.node) then
      if not by[s.wh.group] then
        by[s.wh.group] = { group = s.wh.group }
        out[#out + 1] = by[s.wh.group]
      end
      table.insert(by[s.wh.group], s)
    end
  end
  for _, b in ipairs(out) do
    b.x, b.y = middle(b)
    b.away = apart(b, x, y)
  end
  table.sort(out, function(a, b) return a.away < b.away end)
  return out
end
local function bunch(side, control, x, y, least, most)
  for _, b in ipairs(bunches(side, control, x, y)) do
    if b.away >= (least or 0) and b.away <= (most or math.huge) then return b end
  end
end
-- The nearest synapse creature, or everybody's list of them.
local function nodes(side, x, y)
  local out, best = {}, nil
  for _, s in ipairs(A.all(side)) do
    if s.wh and A.unit(s) and A.unit(s).node then
      out[#out + 1] = s
      if x and (not best or apart(s, x, y) < apart(best, x, y)) then best = s end
    end
  end
  return best, out
end

-- What flies. ---------------------------------------------------------------------------------------------------------
-- CUSTOM: aircraft of our own. QM checked: an [[ordnance]] of the kind "airstrike" plays American or German voices and shows
-- a P-47 or a Stuka, "lands" brings only the game's soldiers and isn't in the save. A helper could be: sounds and voices as
-- keys of an air strike, and QM.Air with a function on delivery, a run along a line, and a place in the save.
local FALLS = 1.2
local function fly(side, kind, x, y, more)
  local a = more or {}
  a.side, a.kind, a.x, a.y, a.t, a.hits, a.look = side, kind, x, y, 0, 0, 0
  local air = state().air
  air[#air + 1] = a
  return a
end
--- Everything in the air, on both sides: { side, kind, x, y, down }. For guns that shoot at aircraft.
function M.air() return state().air end
--- Hits a flyer n times. True when that brings it down, and what it hadn't delivered is lost.
function M.hit(a, n)
  a.hits = a.hits + (n or 1)
  if a.down or a.hits < (a.health or 6) then return false end
  a.down, a.t, a.load = true, 0, nil
  for _, m in ipairs(state().marks) do if m.flyer == a.kind and m.side == a.side then m.till = 0 end end
  for _, j in ipairs(state().jobs) do if j.from == a.nr then j.what = "nothing" end end
  hear("planeShotDown", a.x, a.y)
  return true
end
function DO.nothing() end

-- True while it is still there.
local function flies(a, dt)
  a.t = a.t + dt
  if a.down then
    a.x = a.x + (a.dir or 1) * 160 * dt
    if a.t < FALLS then return true end
    drop(a.side, 0, "card_crash", a.x, a.y)
    return false
  end
  -- Soldiers shoot only at one that comes in to land.
  a.look = a.look + dt
  if a.shy and not a.landed and a.look >= 1 then
    a.look = 0
    local hits = 0
    for _, s in ipairs(A.all(W.other(a.side))) do
      local range = s.weapon and tonumber(s.weapon.range) or 0
      if apart(s, a.x, a.y) <= range and chance(100) <= SHOT_DOWN then hits = hits + 1 end
    end
    if hits > 0 and M.hit(a, hits) then return true end
  end
  if a.landed then
    if W.now() < a.landed then return true end
    a.x, a.y = a.x - a.dir * a.speed * dt, a.y - a.speed * 0.12 * dt
    return math.abs(a.x - a.tx) < AWAY
  elseif a.tx then
    local left = a.arrives - W.now()
    if left <= 0 then
      a.x, a.y, a.landed = a.tx, a.ty, W.now() + a.stays
      if a.load then DO[a.load.what](a.load) end
      return true
    end
    a.x, a.y = a.tx - a.dir * a.speed * left, a.ty - a.speed * 0.12 * left
    return true
  end
  a.x = a.x + a.dir * a.speed * dt
  return (a.x - a.ends) * a.dir < 0
end

-- Flies in, lands on the spot when the card's wait is over, unloads there and leaves.
local function land(side, id, kind, x, y, load, more)
  local a, wait = more or {}, N[id].wait
  a.dir, a.tx, a.ty, a.arrives, a.stays, a.speed, a.load = toward(side), x, y, W.now() + wait, 2.5, AWAY / wait, load
  mark(side, id, x, y, wait, { r = N[id].radius, flyer = kind })
  hear("me262FlyBySound", x, y)
  return fly(side, kind, x - a.dir * AWAY, y, a)
end

-- Flies over a line along the map, from its own side. each(x, y, seconds, i) for every shot.
local function run(side, id, kind, x, y, each, wide)
  local n, dir = N[id], toward(side)
  local from = x - dir * n.long / 2
  mark(side, id, from, y, n.wait, { x2 = from + dir * n.long, y2 = y, wide = wide or n.wide, after = n.long / n.speed })
  later(max(0, n.wait - AWAY / n.speed), "run", { side = side, kind = kind, x = from - dir * AWAY, y = y, dir = dir, speed = n.speed, ends = from + dir * (n.long + AWAY) })
  for i = 1, n.shots do
    local part = (i - 0.5) / n.shots
    each(from + dir * n.long * part, on_map(y + either(n.wide)), n.wait + n.long * part / n.speed, i)
  end
end
function DO.run(j)
  local a = fly(j.side, j.kind, j.x, j.y, { dir = j.dir, speed = j.speed, ends = j.ends })
  hear(a.kind == "harpy" and "zombieSpawnSound" or a.kind == "hive_crone" and "zombieSpawnSound" or "me262FlyBySound", a.x + a.dir * AWAY, a.y)
end

-- A round that steers by itself, from its own side of the map, at somebody or at the spot.
local function missile(side, ordnance, x, y, target)
  local dir = toward(side)
  local from = { x = x - dir * 900, y = y - 420, faction = side, xp = 100, health = 100, rotation = 0, qmFiredIn = true }
  from.rotation = atan2(from.y - y, from.x - x) + pi / 2
  return QM.Ordnance.launchFlat(from, QM.Ordnance.byId[W.id(ordnance)], x, y, target)
end
local function target_of(j) return j.vehicle and M.vehicle_by_id(j.target) or j.target and A.by_id(j.target) end
function DO.missile(j)
  local t = target_of(j)
  if t and not (t.health > 0 and t.dead ~= 1) then t = nil end
  missile(j.side, j.ordnance, t and t.x or j.x, t and t.y or j.y, t)
  hear("rocketFire", j.x, j.y)
end
function M.vehicle_by_id(id) for _, v in ipairs(player.deployedVehicles) do if v.id == id then return v end end end

-- The enemies near a spot, soldiers and vehicles, as { thing, weight, vehicle }.
local function prey(side, x, y, r)
  local out = {}
  A.near(x, y, r, function(s) out[#out + 1] = { s, s.maxHealth * (1 + (s.wh and s.wh.armour or 0)) } end, W.other(side))
  for _, v in ipairs(player.deployedVehicles) do
    if v.faction ~= side and v.health > 0 and v.dead ~= 1 and apart(v, x, y) <= r then out[#out + 1] = { v, 1000 + v.health, true } end
  end
  return out
end
local function heavy(side, x, y, r)
  local best
  for _, p in ipairs(prey(side, x, y, r)) do
    -- A man of ordinary size isn't worth a missile.
    if (p[3] or p[2] >= 500) and (not best or p[2] > best[2]) then best = p end
  end
  return best
end

-- What stays on the ground for a while. -------------------------------------------------------------------------------
local AREA = {}                        -- by kind: fn(area, dt) once a second; true: it's gone
local function area(kind, side, x, y, r, lasts, more)
  local a = more or {}
  a.kind, a.side, a.x, a.y, a.r, a.from, a.till = kind, side, x, y, r, W.now(), W.now() + lasts
  local areas = state().areas
  areas[#areas + 1] = a
  return a
end
function DO.area(j) area(j.kind, j.side, j.x, j.y, j.r, j.lasts) end

function AREA.cloud(a) A.near(a.x, a.y, a.r, function(s) QM.Buffs.give(s, W.id("card_hidden")) end, a.side) end
function AREA.growth(a, dt)
  A.near(a.x, a.y, a.r, function(s)
    if s.faction == a.side then A.heal(s, N.capillary_growth.heals * dt) else QM.Buffs.give(s, W.id("card_tendrils")) end
  end)
end
function AREA.gas(a, dt) A.near(a.x, a.y, a.r, function(s) A.hurt(s, N.looted_shell.gas * dt, { kind = "gas" }) end) end
function AREA.flare(a)
  A.near(a.x, a.y, a.r, function(s)
    unstealth(s)
    s.flagged = max(s.flagged, 2)
  end, W.other(a.side))
  for _, v in ipairs(player.deployedVehicles) do
    if v.faction ~= a.side and apart(v, a.x, a.y) <= a.r then v.flagged = max(v.flagged or 0, 2) end
  end
end

-- One point of armour less, on soldiers until some time after the rain, on vehicles until somebody repairs them.
local function eat(s, till)
  s.wh.cards = s.wh.cards or {}
  if s.wh.cards.acid then
    s.wh.cards.acid = till
  elseif s.wh.armour > 0 then
    s.wh.cards.acid, s.wh.armour = till, s.wh.armour - 1
    table.insert(state().eaten, s.id)
  end
end
function AREA.acid(a, dt)
  A.near(a.x, a.y, a.r, function(s)
    A.hurt(s, N.acid_rain.hurts * dt, { kind = "acid", pen = 3 })
    if s.wh then eat(s, W.now() + N.acid_rain.back) end
  end)
  for _, v in ipairs(player.deployedVehicles) do
    if v.health > 0 and apart(v, a.x, a.y) <= a.r then
      v.wh = v.wh or {}
      v.wh.acid = 1
    end
  end
end

-- Medicine for the wounded, grenades for those who have thrown theirs, melta charges for whoever comes first.
function AREA.crate(a)
  A.near(a.x, a.y, a.r, function(s)
    local cool = s.wh and s.wh.cool
    if a.medicine > 0 and s.health < s.maxHealth - 20 then
      a.medicine = a.medicine - 1
      A.heal(s, N.munitorum_drop.heals)
      floatyText(s, "Medicine")
    end
    if a.grenades > 0 and cool then
      for skill in pairs(cool) do
        if skill:find("grenade", 1, true) and cool[skill] > W.now() and a.grenades > 0 then
          a.grenades, cool[skill] = a.grenades - 1, nil
          floatyText(s, "Grenades")
        end
      end
    end
    if a.melta > 0 and s.wh and not (s.wh.cards and s.wh.cards.melta) then
      a.melta = a.melta - 1
      s.wh.cards = s.wh.cards or {}
      s.wh.cards.melta = true
      floatyText(s, "Melta charge")
    end
  end, a.side)
  return a.medicine + a.grenades + a.melta == 0
end
-- Whoever has a melta charge sets it on the first vehicle or monster he can touch.
local function melta(s)
  for _, p in ipairs(prey(s.faction, s.x, s.y, 70)) do
    if p[3] or p[2] >= 500 then
      s.wh.cards.melta = nil
      drop(s.faction, 1.5, "card_hunter", p[1].x, p[1].y, { quiet = true })
      floatyText(s, "Melta charge set")
      return
    end
  end
end

-- Shoots at whoever is closest, and lets a mine go now and then. Enemies in range shoot back.
function AREA.sporocyst(a, dt)
  local n, near, shooters = N.sporocyst, nil, 0
  A.near(a.x, a.y, n.sees, function(s, d)
    if not near or d < apart(near, a.x, a.y) then near = s end
    if s.weapon and d <= (tonumber(s.weapon.range) or 40) then shooters = shooters + 1 end
  end, W.other(a.side))
  a.health = a.health - shooters * 3 * dt        -- shortcut: guesses their fire, until bullets can hit a thing on the map
  if a.health <= 0 then
    createExplosion(W.id("card_bio"), a.x, a.y)
    return true
  end
  a.shoot, a.mine = a.shoot - dt, a.mine - dt
  if near and a.shoot <= 0 then
    a.shoot = n.shoots
    a.shot = { x = near.x, y = near.y, at = W.now() }
    drop(a.side, 0.3, "card_bio", near.x, near.y, { quiet = true })
  end
  if near and a.mine <= 0 then
    a.mine = n.mines
    QM.Ordnance.callIn(W.id("card_spore_mine"), near.x, near.y, nil, a.side)
  end
end
QM.Events.on("explosion", function(tag, x, y)
  if type(x) ~= "number" or not W.side("allied") then return end
  for _, a in ipairs(state().areas) do
    if a.kind == "sporocyst" and tag ~= W.id("card_bio") and apart(a, x, y) < 90 then a.health = a.health - 120 end
  end
end, OWNER)

-- The cards. ----------------------------------------------------------------------------------------------------------
local cards = {}
--- Says what a card does. run(side, x, y, x2, y2) carries it out for either side, can(...) gives false and a sentence when it
--- can't be played there, want(side, view) a score of 1 for well worth it, and where. aim is "ground", "line" (the player draws
--- it) or "none", calls what a battle's conditions may forbid: "artillery", "airstrike" or "supply".
function W.card(id, def)
  local row = W.data("cards")[id] or {}
  def.id, def.name, def.text, def.army = id, row.name or def.name, row.text or def.text, row.army
  def.price, def.cools, def.once = def.price or row.price, def.cools or row.cools or 0, def.once or row.once
  def.radius, def.aim = N[id] and N[id].radius, def.aim or "ground"
  cards[id] = def
end
function M.card(id) return cards[id] end

--- The ids of the cards a side has brought: its spec's, or the first six its army has.
function M.hand(side)
  local mine, out = W.side(side), {}
  for _, id in ipairs(mine and (mine.cards or W.muster.cards(mine.army, 0)) or {}) do
    if cards[id] and #out < HAND then out[#out + 1] = id end
  end
  return out
end

--- Whether a side can pay for and play a card now, else why not, and the seconds until it's ready.
function M.ready(side, id)
  local def, mine = cards[id], book(side)
  local wait = mine.cool[id] or 0
  if (mine.silent or 0) > W.now() then return false, "Nothing gets through the static.", mine.silent - W.now() end
  if def.once and mine.used[id] then return false, "You can only use this once in a battle.", 0 end
  if wait > 0 then return false, "It isn't ready yet.", wait end
  if M.has(side) < def.price then return false, "Not enough " .. purse(side).name .. ".", 0 end
  if def.calls and QM.Conditions.refuses(def.calls, side) then return false, "The conditions of this battle don't allow it.", 0 end
  return true
end

--- Plays a card for a side at a spot, or along a line from x, y to x2, y2. False and why: nothing has happened.
function M.play(side, id, x, y, x2, y2)
  local def = cards[id]
  if not def then return false, "There is no such card." end
  local ok, why = M.ready(side, id)
  if not ok then return false, why end
  if def.aim ~= "none" and not x then return false, "It needs a spot on the map." end
  if x then x, y = max(100, min(player.endLine + 200, x)), on_map(y) end
  if def.can then
    ok, why = def.can(side, x, y, x2, y2)
    if not ok then return false, why end
  end
  local mine = book(side)
  M.spend(side, def.price)
  mine.cool[id], mine.used[id] = def.cools, true
  def.run(side, x, y, x2, y2)
  W.emit("card_played", side, id, x, y)
  return true
end

--- Say Again: the card that would take longest is ready at once. False when none is waiting.
function M.again(side)
  local cool, best = book(side).cool, nil
  for id, wait in pairs(cool) do if wait > 0 and (not best or wait > cool[best]) then best = id end end
  if best then cool[best] = nil end
  return best or false
end

--- Where a side has been told that somebody is calling for help, x and y, while it lasts. Its reserves go there.
function M.lure(side)
  local lure = book(side).lure
  if lure and lure.till > W.now() then return lure.x, lure.y end
end

-- What the machine makes of a map. ------------------------------------------------------------------------------------
-- The seen enemy with most others round him, and how many. None where our own would be hit.
local function crowd(side, view, r, spare)
  local seen, best, x, y = view.seen, 0, nil, nil
  for i = 1, #seen, max(1, floor(#seen / 25)) do
    local foe, n = seen[i], 0
    for _, other in ipairs(seen) do if apart(foe, other.x, other.y) <= r then n = n + 1 end end
    if n > best then
      local near = false
      if not spare then A.near(foe.x, foe.y, r + 60, function() near = true return true end, side) end
      if not near then best, x, y = n, foe.x, foe.y end
    end
  end
  return best, x, y
end
local function strike(r, enough)
  return function(side, view)
    local n, x, y = crowd(side, view, r)
    if n >= enough / 2 then return n / enough, x, y end
  end
end
-- Along a line there are more of them than round a spot.
local function strafe(id, enough)
  return function(side, view)
    local _, x, y = crowd(side, view, 250)
    if not x then return end
    local n = 0
    for _, foe in ipairs(view.seen) do if math.abs(foe.x - x) < N[id].long / 2 and math.abs(foe.y - y) < 70 then n = n + 1 end end
    if n >= enough / 2 then return n / enough, x, y end
  end
end
-- More people are worth more the fewer there are, and they come where ours are.
local function helpers(ahead)
  return function(side, view)
    local ours = A.all(side)
    if #ours == 0 then return end
    local x, y = middle(ours)
    return min(1.2, (#view.seen + 8) / (#ours + 8) * 0.6), x + toward(side) * ahead, y
  end
end
-- Between ours and them.
local function between(share, score)
  return function(side, view)
    if #view.seen < 4 or A.count(side) < 4 then return end
    local ox, oy = middle(A.all(side))
    local tx, ty = middle(view.seen)
    return score, ox + (tx - ox) * share, oy + (ty - oy) * share
  end
end
local function hurt_crowd(side, enough)
  local list = {}
  for _, s in ipairs(A.all(side)) do if s.health < s.maxHealth * 0.6 then list[#list + 1] = s end end
  if #list < enough / 2 then return end
  local x, y = middle(list)
  return #list / enough, x, y
end

-- The Guard's. --------------------------------------------------------------------------------------------------------
W.card("mortar_barrage", {
  calls = "artillery", want = strike(130, 5), run = function(side, x, y) barrage(side, "mortar_barrage", "card_mortar", x, y) end,
})
W.card("basilisk", {
  calls = "artillery", want = strike(170, 9),
  run = function(side, x, y)
    hear("howitzerFireFar", x, y)
    barrage(side, "basilisk", "card_basilisk", x, y, function() return { shakes = 260 } end)
  end,
})
W.card("smoke_screen", {
  calls = "artillery", want = between(0.5, 0.5),
  run = function(side, x, y)
    local n = N.smoke_screen
    local half = (n.puffs - 1) * n.gap / 2
    mark(side, "smoke_screen", x, y - half, n.wait, { x2 = x, y2 = y + half, wide = 40 })
    for i = 1, n.puffs do later(n.wait + chance() * 0.6, "smoke", { x = x, y = y - half + (i - 1) * n.gap, lasts = n.lasts }) end
  end,
})
W.card("munitorum_drop", {
  calls = "supply", want = function(side) return hurt_crowd(side, 5) end,
  run = function(side, x, y)
    ring(side, "munitorum_drop", x, y)
    later(N.munitorum_drop.wait, "crate", { side = side, x = x, y = y, falls = "crate" })
  end,
})
function DO.crate(j)
  local n = N.munitorum_drop
  area("crate", j.side, j.x, j.y, n.radius, 1e9, { medicine = n.medicine, grenades = n.grenades, melta = n.melta })
  hear("crateDrop", j.x, j.y)
end
W.card("valkyrie", {
  calls = "airstrike", want = helpers(150),
  run = function(side, x, y)
    land(side, "valkyrie", "valkyrie", x, y, { what = "scions", side = side, x = x, y = y }, { shy = true, health = N.valkyrie.health })
  end,
})
function DO.scions(j)
  local list = arrive(j.side, { { "kasrkin", N.valkyrie.scions } }, j.x, j.y, 60)
  gather(j.side, "section", nil, list, "Tempestus Scions")
end
W.card("lightning_strike", {
  calls = "airstrike", want = strafe("lightning_strike", 6),
  run = function(side, x, y)
    run(side, "lightning_strike", "lightning", x, y, function(sx, sy, t) drop(side, t, "card_autocannon", sx, sy, { quiet = true }) end)
  end,
})
W.card("creeping_barrage", {
  calls = "artillery", want = strike(300, 12),
  run = function(side, x, y)
    local n, dir = N.creeping_barrage, toward(side)
    local half = (n.across - 1) * n.apart / 2
    hear("farShot", x, y)
    for row = 1, n.rows do
      local at, rx = n.wait + (row - 1) * n.pace, x + dir * (row - 1) * n.step
      mark(side, "creeping_barrage", rx, y - half, at, { x2 = rx, y2 = y + half, wide = 40, plain = row > 1 })
      for i = 1, n.across do drop(side, at + chance() * 0.8, "card_mortar", rx + either(20), y - half + (i - 1) * n.apart + either(25)) end
    end
  end,
})
W.card("flare_shells", {
  calls = "artillery",
  want = function(side, view)
    if player.bcModNight ~= 1 or #view.seen > 5 or A.count(side) == 0 then return end
    local x, y = middle(A.all(side))
    return 0.6, x + toward(side) * 500, y
  end,
  run = function(side, x, y)
    local n = N.flare_shells
    ring(side, "flare_shells", x, y)
    hear("flareFire", x, y)
    later(n.wait, "area", { kind = "flare", side = side, x = x, y = y, r = n.radius, lasts = n.lasts })
  end,
})
W.card("scattered_mines", {
  calls = "supply", want = between(0.45, 0.6),
  run = function(side, x, y)
    local n = N.scattered_mines
    local y1, y2 = on_map(y - n.high / 2), on_map(y + n.high / 2)
    mark(side, "scattered_mines", x, y1, n.wait, { x2 = x, y2 = y2, wide = n.wide })
    for i = 1, n.mines do
      later(n.wait + chance(), "mine", { side = side, x = x + either(n.wide), y = y1 + (y2 - y1) * (i - 0.5) / n.mines, falls = "mine" })
    end
  end,
})
function DO.mine(j)
  player.mineField[#player.mineField + 1] = {
    faction = j.side, type = "ATMine", x = j.x, y = j.y, radius = 25, explo = W.id("card_mine"), flagged = j.side == "allied" and 1 or 0,
  }
  hear("mineDrop", j.x, j.y)
end
W.card("reserve_section", {
  aim = "none", want = helpers(0),
  run = function(side)
    local n, x, y = N.reserve_section, own_edge(side), QM.Camera.height() / 2
    mark(side, "reserve_section", x, y, n.wait, { r = 90 })
    later(n.wait, "section", { side = side, x = x, y = y })
  end,
})
function DO.section(j)
  local list = arrive(j.side, { { "sergeant", 1 }, { "cadian", 8 } }, j.x, j.y, 80)
  walk(gather(j.side, "section", list[1], list), list, j.x + toward(j.side) * N.reserve_section.walk, j.y)
end
W.card("hunter_killer_strike", {
  can = function(side, x, y)
    if heavy(side, x, y, N.hunter_killer_strike.radius) then return true end
    return false, "There's no enemy vehicle or monster near that spot."
  end,
  want = function(side, view)
    for _, foe in ipairs(view.vehicles or {}) do return 1, foe.x, foe.y end
    for _, foe in ipairs(view.seen) do if heavy(side, foe.x, foe.y, 40) then return 1, foe.x, foe.y end end
  end,
  run = function(side, x, y)
    local best = heavy(side, x, y, N.hunter_killer_strike.radius)
    ring(side, "hunter_killer_strike", x, y)
    later(N.hunter_killer_strike.wait, "missile", { side = side, ordnance = "card_hunter", x = x, y = y, target = best[1].id, vehicle = best[3] })
  end,
})
-- Sandbags along the line, and wire in front of them. They can't be turned, so a line that runs level is a row of them.
W.card("field_works", {
  aim = "line",
  want = function(side)
    if A.count(side) < 5 then return end
    local x, y = middle(A.all(side))
    x = x + toward(side) * 50
    return 0.4, x, on_map(y - 200), x, on_map(y + 200)
  end,
  run = function(side, x, y, x2, y2)
    local n = N.field_works
    x2, y2 = x2 or x, y2 or on_map(y + n.long)
    local long = max(1, sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2))
    local k = min(1, n.long / long)
    x2, y2 = x + (x2 - x) * k, y + (y2 - y) * k
    mark(side, "field_works", x, y, n.wait, { x2 = x2, y2 = y2, wide = 30 })
    local pieces = max(1, floor(long * k / n.gap + 0.5))
    for i = 1, pieces do
      local part = (i - 0.5) / pieces
      later(n.wait * i / pieces, "works", { side = side, x = x + (x2 - x) * part, y = y + (y2 - y) * part })
    end
  end,
})
function DO.works(j)
  QM.Map.place("sandBags", j.x, j.y, { cover = N.field_works.cover, side = j.side, id = W.id("card_works") })
  QM.Map.place("barbWire", j.x + toward(j.side) * 75, j.y, { side = j.side, id = W.id("card_works") })
  hear("buildSound", j.x, j.y)
end
local function downed(side, x, y)
  local out = {}
  for _, s in ipairs(player.deployedTroops) do
    if s.faction == side and s.wh and s.dead == 0 and s.health > 0 and s.health <= 10 and apart(s, x, y) <= N.medevac_flight.radius then out[#out + 1] = s end
  end
  return out
end
W.card("medevac_flight", {
  calls = "airstrike",
  can = function(side, x, y)
    if #downed(side, x, y) > 0 then return true end
    return false, "None of your soldiers is down near that spot."
  end,
  want = function(side)
    for _, s in ipairs(player.deployedTroops) do
      if s.faction == side and s.dead == 0 and s.health > 0 and s.health <= 10 then
        local n = #downed(side, s.x, s.y)
        if n >= 2 then return n / 4, s.x, s.y end
      end
    end
  end,
  run = function(side, x, y) land(side, "medevac_flight", "valkyrie", x, y, { what = "medevac", side = side, x = x, y = y }) end,
})
-- They are kept as the game keeps a vehicle's crew, off the map and out of every count, so a battle's result still has them.
function DO.medevac(j)
  for _, s in ipairs(downed(j.side, j.x, j.y)) do
    s.wh.cards = { evacuated = true }
    s.x, s.y, s.targetx, s.targety, s.dead, s.health = 10000, 10000, 10000, 10000, 1, 0
  end
end
W.card("orbital_lance", {
  want = strike(150, 14),
  run = function(side, x, y)
    local n = N.orbital_lance
    ring(side, "orbital_lance", x, y, n.burns)
    hear("electronicWarfare", x, y)
    drop(side, n.wait, "card_lance", x, y, { quiet = true, shakes = 300 })
    later(n.wait, "area", { kind = "beam", side = side, x = x, y = y, r = n.radius, lasts = n.burns })
  end,
})

-- The Orks'. ----------------------------------------------------------------------------------------------------------
W.card("lobba", { calls = "artillery", want = strike(230, 7), run = function(side, x, y) barrage(side, "lobba", "card_lobba", x, y) end })
W.card("more_boyz", {
  want = helpers(0),
  run = function(side, x, y)
    ring(side, "more_boyz", x, y)
    later(N.more_boyz.wait, "boyz", { side = side, x = x, y = y })
  end,
})
function DO.boyz(j)
  local x = own_edge(j.side)
  local list = arrive(j.side, { { "slugga_boy", N.more_boyz.boyz } }, x, j.y, 90)
  local mob = bunch(j.side, "mob", j.x, j.y, 0, N.more_boyz.join)
  local g = gather(j.side, "mob", nil, list)
  local trukk = W.vehicles and W.vehicles.spawn and W.vehicles.spawn("trukk", j.side, x, j.y, { riders = list })
  if trukk then QM.AI.move(trukk, j.x, j.y, true) else walk(g, list, j.x, j.y) end
  if g and mob then W.groups.join(W.groups.get(mob.group), g) end
end
W.card("dakkajet", {
  calls = "airstrike", want = strafe("dakkajet", 8),
  run = function(side, x, y)
    -- Now and then he hits what was meant. The strip on the ground is as wide as he may be off.
    local n = N.dakkajet
    local off = chance() < 0.4 and 0 or either(n.astray)
    run(side, "dakkajet", "dakkajet", x, y, function(sx, sy, t) drop(side, t, "card_dakka", sx, sy + off, { quiet = true }) end, n.astray + n.wide)
  end,
})
W.card("burna_bommer", {
  calls = "airstrike", want = strafe("burna_bommer", 8),
  run = function(side, x, y)
    run(side, "burna_bommer", "burna_bommer", x, y, function(sx, sy, t)
      drop(side, t, "card_burna", sx, sy, { quiet = true, burns = N.burna_bommer.burns, falls = "bomb" })
    end)
  end,
})
W.card("scrap_heap", {
  want = between(0.25, 0.35),
  run = function(side, x, y)
    ring(side, "scrap_heap", x, y)
    drop(side, N.scrap_heap.wait, "card_thump", x, y, { falls = "scrap" })
    later(N.scrap_heap.wait, "scrap", { side = side, x = x, y = y })
  end,
})
function DO.scrap(j)
  QM.Map.place("prop", j.x, j.y, {
    image = QM.Files.image(MOD, "vehicles/orks/looted_wagon/husk.png"), image_key = W.id("scrap_heap"), size = 11, rotation = chance(360),
    cover = { shape = "round", value = N.scrap_heap.cover, radius = 75 }, side = j.side, id = W.id("scrap_heap"),
  })
  hear("metalSlam", j.x, j.y)
end
W.card("rokkit_barrage", {
  calls = "artillery", want = strike(300, 9),
  run = function(side, x, y)
    local n = N.rokkit_barrage
    ring(side, "rokkit_barrage", x, y, n.rokkits * n.gap)
    for i = 1, n.rokkits do later(n.wait + (i - 1) * n.gap, "rokkit", { side = side, x = x, y = y }) end
  end,
})
function DO.rokkit(j)
  local all = prey(j.side, j.x, j.y, N.rokkit_barrage.radius)
  local p = #all > 0 and all[chance(#all)]
  local x, y = around(j.x, j.y, N.rokkit_barrage.radius)
  DO.missile({ side = j.side, ordnance = "card_rokkit", x = x, y = y, target = p and p[1].id, vehicle = p and p[3] })
end
W.card("rok_drop", {
  want = strike(180, 9),
  run = function(side, x, y)
    ring(side, "rok_drop", x, y)
    drop(side, N.rok_drop.wait, "card_rok", x, y, { falls = "rok" })
    later(N.rok_drop.wait + 0.3, "rok", { side = side, x = x, y = y })
  end,
})
function DO.rok(j)
  QM.Map.place("rock", j.x, j.y, { side = j.side, id = W.id("rok") })
  if chance() < N.rok_drop.chance then later(2, "rok_mob", j) end
end
function DO.rok_mob(j)
  local list = arrive(j.side, { { "nob", 1 }, { "slugga_boy", N.rok_drop.boyz } }, j.x, j.y, 90)
  gather(j.side, "mob", list[1], list)
end
W.card("grot_bomb", {
  want = strike(90, 5),
  run = function(side, x, y)
    -- The Grot goes for whatever has most round it, and for a vehicle before that.
    local best, most
    for _, p in ipairs(prey(side, x, y, N.grot_bomb.radius)) do
      local n = p[3] and 10 or 0
      A.near(p[1].x, p[1].y, 85, function() n = n + 1 end, W.other(side))
      if not most or n > most then best, most = p, n end
    end
    ring(side, "grot_bomb", x, y)
    later(N.grot_bomb.wait, "missile", { side = side, ordnance = "card_grot", x = x, y = y, target = best and best[1].id, vehicle = best and best[3] })
  end,
})
W.card("squigs_away", {
  want = strike(120, 5),
  run = function(side, x, y)
    ring(side, "squigs_away", x, y)
    drop(side, N.squigs_away.wait, "card_thump", x, y, { falls = "crate" })
    later(N.squigs_away.wait + 0.2, "squigs", { side = side, x = x, y = y })
  end,
})
function DO.squigs(j)
  gather(j.side, "mob", nil, arrive(j.side, { { "squig_herd", N.squigs_away.squigs } }, j.x, j.y, 40), "Squigs")
  hear("crateDestroyed", j.x, j.y)
end
W.card("drum_krew", {
  want = helpers(-150),
  run = function(side, x, y)
    ring(side, "drum_krew", x, y)
    later(N.drum_krew.wait, "drummers", { side = side, x = x, y = y })
  end,
})
function DO.drummers(j)
  local list = arrive(j.side, { { "slugga_boy", N.drum_krew.drummers } }, own_edge(j.side), j.y, 50)
  local g = gather(j.side, "mob", nil, list, "Drum Krew")
  walk(g, list, j.x, j.y)
  state().areas[#state().areas + 1] = { kind = "drums", side = j.side, x = j.x, y = j.y, r = 0, from = W.now(), till = 1e9, ids = ids_of(list) }
end
--- How many of a side's drummers are alive and drumming. The Waaagh! bar fills while there are any.
function M.drummers(side)
  local n = 0
  for _, a in ipairs(state().areas) do
    if a.kind == "drums" and a.side == side then n = n + #living(a.ids) end
  end
  return n
end
function AREA.drums(a)
  local list = living(a.ids)
  for _, s in ipairs(list) do if apart(s, a.x, a.y) < N.drum_krew.reach and floor(W.now()) % 2 == 0 then hear("thump", s.x, s.y) break end end
  return #list == 0
end
W.card("looted_shell", {
  calls = "artillery", want = strike(110, 4),
  run = function(side, x, y)
    ring(side, "looted_shell", x, y)
    later(N.looted_shell.wait - 1.6, "sound", { name = "incoming", x = x, y = y })
    later(N.looted_shell.wait, "looted", { side = side, x = x, y = y, falls = "shell" })
  end,
})
function DO.looted(j)
  local n, kind = N.looted_shell, chance(4)
  if kind == 1 then
    area("gas", j.side, j.x, j.y, n.radius, n.lasts)
  elseif kind == 2 then
    for _, d in ipairs({ { 0, 0 }, { -60, 0 }, { 60, 0 }, { 0, -60 }, { 0, 60 } }) do DO.smoke({ x = j.x + d[1], y = j.y + d[2], lasts = n.lasts }) end
  elseif kind == 3 then
    DO.blast({ side = j.side, explosion = "card_burna", x = j.x, y = j.y, burns = n.lasts })
    for _ = 1, 3 do QM.Fire.start(j.x + either(60), j.y + either(60), { size = 7, time = n.lasts }) end
  else
    area("dud", j.side, j.x, j.y, 0, 60)
  end
end
W.card("tellyporta", {
  can = function(side, x, y)
    if bunch(side, "mob", x, y, N.tellyporta.least) then return true end
    return false, "There's no mob far enough from that spot."
  end,
  want = function(side, view)
    local n, x, y = crowd(side, view, 200, true)
    if n >= 4 and bunch(side, "mob", x, y, 700) then return n / 8, x - toward(side) * 200, y end
  end,
  run = function(side, x, y)
    local mob = bunch(side, "mob", x, y, N.tellyporta.least)
    local tx, ty = around(x, y, N.tellyporta.radius)
    ring(side, "tellyporta", x, y)
    mark(side, "tellyporta", mob.x, mob.y, N.tellyporta.wait, { r = 100, plain = true })
    later(N.tellyporta.wait, "teleport", { side = side, x = tx, y = ty, ids = ids_of(mob), group = mob.group })
    hear("electronicWarfare", mob.x, mob.y)
  end,
})
local function place(list, x, y)
  local mx, my = middle(list)
  local wide = 0
  for _, s in ipairs(list) do wide = max(wide, apart(s, mx, my)) end
  local k = min(1, 130 / max(1, wide))           -- a mob that is all over the field comes out as one
  for _, s in ipairs(list) do
    s.x, s.y = x + (s.x - mx) * k, on_map(y + (s.y - my) * k)
    s.targetx, s.targety = s.x, s.y
  end
end
function DO.teleport(j)
  local list = living(j.ids)
  if #list == 0 then return end
  for _, s in ipairs(list) do QM.Particles.spawn("wh_flash", s.x, s.y) end
  place(list, j.x, j.y)
  for _, s in ipairs(list) do QM.Particles.spawn("wh_flash", s.x, s.y) end
  walk(W.groups and W.groups.get and W.groups.get(j.group), list, j.x, j.y)
end
W.card("stikkbomb_rain", {
  calls = "artillery", want = strike(300, 10),
  run = function(side, x, y)
    local n = N.stikkbomb_rain
    ring(side, "stikkbomb_rain", x, y, n.bombs * n.gap)
    for i = 1, n.bombs do
      local bx, by = around(x, y, n.radius)
      drop(side, n.wait + (i - 1) * n.gap, "card_stikkbomb", bx, by, { quiet = true, falls = "bomb" })
    end
  end,
})
W.card("fungus_beer", {
  can = function(side, x, y)
    if bunch(side, "mob", x, y, 0, N.fungus_beer.radius) then return true end
    return false, "There's no mob near that spot."
  end,
  want = function(side)
    local score, x, y = hurt_crowd(side, 8)
    if x and bunch(side, "mob", x, y, 0, N.fungus_beer.radius) then return score, x, y end
  end,
  run = function(side, x, y)
    local mob = bunch(side, "mob", x, y, 0, N.fungus_beer.radius)
    mark(side, "fungus_beer", mob.x, mob.y, N.fungus_beer.wait, { r = 100 })
    later(N.fungus_beer.wait, "beer", { ids = ids_of(mob), group = mob.group })
  end,
})
function DO.beer(j)
  for _, s in ipairs(living(j.ids)) do
    A.heal(s, s.maxHealth)
    QM.Buffs.give(s, W.id("card_beer"))
    floatyText(s, "Beer!")
  end
  local g = W.groups and W.groups.get and W.groups.get(j.group)
  if g then g.itch = 0 end
end

-- The Tyranids'. ------------------------------------------------------------------------------------------------------
W.card("spore_mines", {
  want = strike(200, 5),
  run = function(side, x, y)
    -- Each circles a spot of its own, so that they don't all fall on the same one.
    local n = N.spore_mines
    ring(side, "spore_mines", x, y, 12)
    for i = 1, n.mines do
      local a = i / n.mines * 2 * pi
      later(n.wait + i * 0.2, "spore", { side = side, x = x + cos(a) * 90, y = on_map(y + sin(a) * 90) })
    end
  end,
})
function DO.spore(j) QM.Ordnance.callIn(W.id("card_spore_mine"), j.x, j.y, nil, j.side) end
W.card("spore_cloud", {
  want = between(0.4, 0.5),
  run = function(side, x, y)
    local n = N.spore_cloud
    ring(side, "spore_cloud", x, y)
    later(n.wait, "sound", { name = "smokePop", x = x, y = y })
    later(n.wait, "area", { kind = "cloud", side = side, x = x, y = y, r = n.radius, lasts = n.lasts })
  end,
})
W.card("endless_swarm", {
  can = function(side)
    if nodes(side, 0, 0) then return true end
    return false, "You have no synapse creature left on the field."
  end,
  want = function(side, view)
    local node = view.seen[1] and nodes(side, view.seen[1].x, view.seen[1].y)
    if node then return 0.8, node.x + toward(side) * 100, node.y end
  end,
  run = function(side, x, y)
    -- As near to the spot as the closest node reaches.
    local n, node = N.endless_swarm, nodes(side, x, y)
    local away = apart(node, x, y)
    if away > n.reach then x, y = node.x + (x - node.x) * n.reach / away, node.y + (y - node.y) * n.reach / away end
    ring(side, "endless_swarm", x, y, 2)
    later(n.wait, "gaunts", { side = side, x = x, y = y, node = node.id, burrow = true })
    hear("thump", x, y)
  end,
})
function DO.gaunts(j)
  local n = N.endless_swarm.gaunts / 2
  local list = arrive(j.side, { { "termagant", n }, { "hormagaunt", n } }, j.x, j.y, 80)
  for _, s in ipairs(list) do QM.Particles.spawn("wh_dust", s.x, s.y) end
  gather(j.side, "brood", A.by_id(j.node), list)
end
W.card("tyrannocyte", {
  want = helpers(250),
  run = function(side, x, y)
    ring(side, "tyrannocyte", x, y)
    drop(side, N.tyrannocyte.wait, "card_thump", x, y, { falls = "pod" })
    later(N.tyrannocyte.wait, "pod", { side = side, x = x, y = y })
  end,
})
function DO.pod(j)
  area("pod", j.side, j.x, j.y, 0, 60)
  hear("splat", j.x, j.y)
  later(1, "hatch", { side = j.side, x = j.x, y = j.y })
end
function DO.hatch(j)
  if chance(2) == 1 then
    if W.vehicles and W.vehicles.spawn and W.vehicles.spawn("carnifex", j.side, j.x, j.y) then return end
    return gather(j.side, "solo", nil, arrive(j.side, { { "warrior_melee", 1 } }, j.x, j.y, 10))
  end
  gather(j.side, "brood", nodes(j.side, j.x, j.y), arrive(j.side, { { "termagant", N.tyrannocyte.small } }, j.x, j.y, 70))
end
W.card("harpy", {
  want = strafe("harpy", 7),
  run = function(side, x, y)
    local n = N.harpy
    run(side, "harpy", "harpy", x, y, function(sx, sy, t, i)
      drop(side, t, "card_bio", sx, sy, { quiet = true })
      if i % 3 == 2 then later(t, "screech", { side = side, x = sx, y = y }) end
    end)
    for _, m in ipairs(state().marks) do if m.id == "harpy" and m.from == W.now() then m.outer = n.screech end end
  end,
})
function DO.screech(j)
  A.near(j.x, j.y, N.harpy.screech, function(s)
    if s.pinned == 1 or chance(100) <= QM.Buffs.total(s, "pin_resist") then return end
    s.state, s.stateTimer, s.actionTimer, s.aim, s.pinned = "pinned", N.harpy.pins, N.harpy.pins, 0, 1
    s.targetx, s.targety = s.x, s.y
  end, W.other(j.side))
  QM.Particles.spawn("wh_screech", j.x, j.y)
end
W.card("capillary_growth", {
  want = between(0.35, 0.6),
  run = function(side, x, y)
    local n = N.capillary_growth
    ring(side, "capillary_growth", x, y)
    later(n.wait, "area", { kind = "growth", side = side, x = x, y = y, r = n.radius, lasts = n.lasts })
    hear("splat", x, y)
  end,
})
W.card("sporocyst", {
  want = between(0.4, 0.8),
  run = function(side, x, y)
    ring(side, "sporocyst", x, y)
    later(N.sporocyst.wait, "sporocyst", { side = side, x = x, y = y })
  end,
})
function DO.sporocyst(j)
  area("sporocyst", j.side, j.x, j.y, N.sporocyst.sees, 1e9, { health = N.sporocyst.health, shoot = 1, mine = 4 })
  hear("splat", j.x, j.y)
end
W.card("acid_rain", {
  calls = "artillery", want = strike(230, 8),
  run = function(side, x, y)
    local n = N.acid_rain
    ring(side, "acid_rain", x, y, n.lasts)
    later(n.wait, "area", { kind = "acid", side = side, x = x, y = y, r = n.radius, lasts = n.lasts })
    later(n.wait, "sound", { name = "steamSound", x = x, y = y })
  end,
})
W.card("tunnel_swarm", {
  can = function(side, x, y)
    if bunch(side, "synapse", x, y, N.tunnel_swarm.least) then return true end
    return false, "There's no brood far enough from that spot."
  end,
  want = function(side, view)
    local n, x, y = crowd(side, view, 200, true)
    if n >= 4 and bunch(side, "synapse", x, y, 600) then return n / 7, x + toward(side) * 150, y end
  end,
  run = function(side, x, y)
    local brood = bunch(side, "synapse", x, y, N.tunnel_swarm.least)
    ring(side, "tunnel_swarm", x, y)
    mark(side, "tunnel_swarm", brood.x, brood.y, 1, { r = 100, plain = true })
    later(1, "dig", { side = side, x = x, y = y, ids = ids_of(brood) })
  end,
})
-- Under the ground they are far above the map, where nothing sees or hits them, so they stay in their group and in the save.
local UNDER = -4000
function DO.dig(j)
  local list = living(j.ids)
  if #list == 0 then return end
  local mx, my = middle(list)
  for _, s in ipairs(list) do
    QM.Particles.spawn("wh_dust", s.x, s.y)
    s.wh.cards = s.wh.cards or {}
    s.wh.cards.under = { s.x - mx, s.y - my }
  end
  state().areas[#state().areas + 1] = { kind = "under", side = j.side, x = j.x, y = j.y, r = 0, from = W.now(), till = 1e9, ids = j.ids }
  hear("thump", mx, my)
  later(N.tunnel_swarm.wait - 1, "surface", j)
end
function DO.surface(j)
  local areas, list = state().areas, living(j.ids)
  for i = #areas, 1, -1 do if areas[i].kind == "under" and areas[i].ids == j.ids then table.remove(areas, i) end end
  for _, s in ipairs(list) do
    local d = s.wh.cards.under
    s.wh.cards.under, s.x, s.y = nil, d[1], d[2]
  end
  if #list == 0 then return end
  place(list, j.x, j.y)
  for _, s in ipairs(list) do QM.Particles.spawn("wh_dust", s.x, s.y) end
  hear("thump", j.x, j.y)
end
W.card("hive_crone", {
  want = strafe("hive_crone", 7),
  run = function(side, x, y)
    run(side, "hive_crone", "hive_crone", x, y, function(sx, sy, t) later(t, "spray", { side = side, x = sx, y = sy }) end)
  end,
})
function DO.spray(j)
  local n = N.hive_crone
  A.near(j.x, j.y, n.wide, function(s)
    if QM.Buffs.has(s, W.id("acid")) then return end       -- each is sprayed once in a run
    A.hurt(s, n.damage, { kind = "acid", pen = 1 })
    QM.Buffs.give(s, W.id("acid"))
  end, W.other(j.side))
  QM.Particles.spawn("wh_acid", j.x, j.y)
  for _, a in ipairs(M.air()) do if a.side ~= j.side and not a.down and apart(a, j.x, j.y) <= n.sees then M.hit(a, 1) end end
end
W.card("psychic_static", {
  aim = "none", want = function(side) if M.has(W.other(side)) >= 5 then return 0.6 end end,
  run = function(side)
    book(W.other(side)).silent = W.now() + N.psychic_static.lasts
    hear("electronicWarfare", QM.Camera.to_map(640, 360))
  end,
})
W.card("regeneration", {
  aim = "none",
  can = function(side)
    if nodes(side, 0, 0) then return true end
    return false, "You have no synapse creature left on the field."
  end,
  want = function(side)
    local _, all = nodes(side)
    local n = 0
    for _, node in ipairs(all) do A.near(node.x, node.y, N.regeneration.radius, function(s) if s.health < s.maxHealth * 0.7 then n = n + 1 end end, side) end
    if n >= 4 then return n / 8 end
  end,
  run = function(side)
    local _, all = nodes(side)
    for _, node in ipairs(all) do mark(side, "regeneration", node.x, node.y, N.regeneration.wait, { r = N.regeneration.radius }) end
    later(N.regeneration.wait, "regenerate", { side = side })
  end,
})
function DO.regenerate(j)
  local _, all = nodes(j.side)
  local done = {}
  for _, node in ipairs(all) do
    A.near(node.x, node.y, N.regeneration.radius, function(s)
      if done[s] then return end
      done[s] = true
      A.heal(s, s.maxHealth / 3)
    end, j.side)
  end
end
W.card("mimic_call", {
  want = function(side, view)
    if #view.seen < 6 or A.count(side) == 0 then return end
    local x, y = middle(view.seen)
    return 0.4, x, y > QM.Camera.height() / 2 and 60 or QM.Camera.height() - 60
  end,
  run = function(side, x, y)
    ring(side, "mimic_call", x, y, N.mimic_call.lasts)
    book(W.other(side)).lure = { x = x, y = y, till = W.now() + N.mimic_call.lasts }
    hear("radioSound", x, y)
  end,
})
W.card("adrenal_bloom", {
  can = function(side, x, y)
    if bunch(side, "synapse", x, y, 0, N.adrenal_bloom.radius) then return true end
    return false, "There's no brood near that spot."
  end,
  want = function(side, view)
    for _, b in ipairs(bunches(side, "synapse", 0, 0)) do
      local foes = 0
      for _, foe in ipairs(view.seen) do if apart(b, foe.x, foe.y) < 250 then foes = foes + 1 end end
      if foes >= 5 then return foes / 9, b.x, b.y end
    end
  end,
  run = function(side, x, y)
    local brood = bunch(side, "synapse", x, y, 0, N.adrenal_bloom.radius)
    mark(side, "adrenal_bloom", brood.x, brood.y, N.adrenal_bloom.wait, { r = 100 })
    later(N.adrenal_bloom.wait, "bloom", { ids = ids_of(brood) })
  end,
})
function DO.bloom(j)
  for _, s in ipairs(living(j.ids)) do
    s.wh.cards = s.wh.cards or {}
    s.wh.cards.bloom = W.now() + N.adrenal_bloom.lasts
    QM.Buffs.give(s, W.id("card_bloom"))
  end
  later(N.adrenal_bloom.lasts, "wither", j)
end
function DO.wither(j)
  for _, s in ipairs(living(j.ids)) do
    s.wh.cards.bloom = nil
    QM.Damage.kill(s, { kind = "bloom" })
  end
end
-- After armour, so what is left is what he would lose.
QM.Damage.on(function(s, amount)
  local bloom = s.wh and s.wh.cards and s.wh.cards.bloom
  if bloom and bloom > W.now() then return max(0, min(amount, s.health - 15)) end
end, OWNER)

-- Each frame. ---------------------------------------------------------------------------------------------------------
local function safely(name, fn, ...)
  local ok, answer = pcall(fn, ...)
  if ok then return answer end
  W.log("%s failed: %s", name, answer)
  return nil, true
end

local due = {}
W.every(0, function(dt)
  local all, now = state(), W.now()
  for i = #all.jobs, 1, -1 do
    if all.jobs[i].at <= now then due[#due + 1] = table.remove(all.jobs, i) end
  end
  if due[1] then
    local list = due
    due = {}
    table.sort(list, function(a, b) return a.at < b.at end)
    for _, job in ipairs(list) do safely(job.what, DO[job.what], job) end
  end
  for i = #all.air, 1, -1 do
    local there, bad = safely("a flyer", flies, all.air[i], dt)
    if not there or bad then table.remove(all.air, i) end
  end
  for i = #all.marks, 1, -1 do if all.marks[i].till <= now then table.remove(all.marks, i) end end
  for _, a in ipairs(all.areas) do
    if a.kind == "under" then
      for _, s in ipairs(living(a.ids)) do s.x, s.y, s.targetx, s.targety, s.targetPointer = a.x, UNDER, a.x, UNDER, 0 end
    end
  end
end, "cards")

W.every(0.5, function(dt)
  for _, side in ipairs({ "allied", "axis" }) do
    local cool, rate = book(side).cool, 1
    for _, s in ipairs(A.all(side)) do
      if s.wh and A.has(s, "vox_net") then rate = VOX break end
    end
    for id, wait in pairs(cool) do cool[id] = wait > rate * dt and wait - rate * dt or nil end
  end
end, "cards")

W.every(1, function(dt)
  local all, now = state(), W.now()
  for i = #all.areas, 1, -1 do
    local a = all.areas[i]
    local gone, bad = AREA[a.kind] and safely(a.kind, AREA[a.kind], a, dt)
    if gone or bad or a.till <= now then table.remove(all.areas, i) end
  end
  for i = #all.eaten, 1, -1 do
    local s = A.by_id(all.eaten[i])
    local acid = s and s.wh.cards and s.wh.cards.acid
    if not acid or acid <= now then
      if acid then s.wh.cards.acid, s.wh.armour = nil, s.wh.armour + 1 end
      table.remove(all.eaten, i)
    end
  end
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(A.all(side)) do if s.wh and s.wh.cards and s.wh.cards.melta then melta(s) end end
  end
end, "cards")

-- How it looks. -------------------------------------------------------------------------------------------------------
local g = love.graphics
local OURS, THEIRS = { 1, 0.85, 0.35 }, { 1, 0.25, 0.18 }

local function draw_mark(m, now)
  local c = m.side == "allied" and OURS or THEIRS
  local left, whole = max(0, m.lands - now), max(0.1, m.lands - m.from)
  local k = 1 - left / whole
  local x, y = m.x, m.y
  g.setLineWidth(2)
  if m.x2 then
    local a = atan2(m.y2 - m.y, m.x2 - m.x)
    local px, py = -sin(a) * m.wide, cos(a) * m.wide
    local ex, ey = m.x + (m.x2 - m.x) * k, m.y + (m.y2 - m.y) * k
    g.setColor(c[1], c[2], c[3], 0.12)
    g.polygon("fill", m.x + px, m.y + py, m.x2 + px, m.y2 + py, m.x2 - px, m.y2 - py, m.x - px, m.y - py)
    g.setColor(c[1], c[2], c[3], 0.16)
    if k > 0.02 then g.polygon("fill", m.x + px, m.y + py, ex + px, ey + py, ex - px, ey - py, m.x - px, m.y - py) end
    g.setColor(c[1], c[2], c[3], 0.8)
    g.polygon("line", m.x + px, m.y + py, m.x2 + px, m.y2 + py, m.x2 - px, m.y2 - py, m.x - px, m.y - py)
    if m.outer then
      g.setColor(c[1], c[2], c[3], 0.3)
      g.rectangle("line", min(m.x, m.x2), m.y - m.outer, math.abs(m.x2 - m.x), m.outer * 2)
    end
    x, y = (m.x + m.x2) / 2, (m.y + m.y2) / 2
  else
    g.setColor(c[1], c[2], c[3], 0.1)
    g.circle("fill", x, y, m.r)
    g.setColor(c[1], c[2], c[3], 0.8)
    g.circle("line", x, y, m.r)
    if left > 0 then g.circle("line", x, y, max(2, m.r * (1 - k))) end
    for i = 0, 3 do
      local a = i * pi / 2
      g.line(x + cos(a) * m.r * 0.9, y + sin(a) * m.r * 0.9, x + cos(a) * m.r * 1.08, y + sin(a) * m.r * 1.08)
    end
  end
  if left > 0 and not m.plain then
    local text = tostring(math.ceil(left))
    g.setColor(0, 0, 0, 0.8)
    g.printf(text, x - 39, y - 9, 80, "center")
    g.setColor(c[1], c[2], c[3], 1)
    g.printf(text, x - 40, y - 10, 80, "center")
  end
end

-- A soft ball of light or of murk, made once.
local ball
local function puff(c, alpha, x, y, r, add)
  if not ball then
    local data = love.image.newImageData(64, 64)
    data:mapPixel(function(px, py) return 1, 1, 1, max(0, 1 - sqrt((px - 31.5) ^ 2 + (py - 31.5) ^ 2) / 32) ^ 1.4 end)
    ball = g.newImage(data)
  end
  if add then g.setBlendMode("add") end
  g.setColor(c[1], c[2], c[3], alpha)
  g.draw(ball, x, y, 0, r / 32, r / 32, 32, 32)
  if add then g.setBlendMode("alpha") end
end

local GREEN, MURK, PURPLE, BROWN = { 0.45, 0.75, 0.2 }, { 0.6, 0.62, 0.15 }, { 0.42, 0.16, 0.3 }, { 0.32, 0.26, 0.2 }
-- On the ground, under the soldiers.
local GROUND = {}
function GROUND.growth(a, now)
  local grown = min(1, (now - a.from) / 2) * min(1, (a.till - now) / 3)
  puff(PURPLE, 0.5 * grown, a.x, a.y, a.r * 1.15)
  for i = 1, 26 do
    local way, long = i * 2.4 + a.x, a.r * (0.55 + 0.45 * sin(i * 7.1) ^ 2) * grown
    local points = {}
    for k = 0, 6 do
      local d = long * k / 6
      local bend = way + sin(k * 0.9 + i + now * 0.8) * 0.16
      points[#points + 1], points[#points + 2] = a.x + cos(bend) * d, a.y + sin(bend) * d
    end
    g.setColor(0.2, 0.06, 0.12, 0.9)
    g.setLineWidth(6)
    g.line(points)
    g.setColor(0.66, 0.26, 0.38, 0.95)
    g.setLineWidth(3)
    g.line(points)
    g.setColor(0.85, 0.5, 0.45, 0.9)
    g.circle("fill", points[13], points[14], 4)
  end
end
function GROUND.acid(a, now)
  for i = 1, 14 do
    local way, d = i * 2.4, a.r * sqrt(i / 14) * 0.92
    puff(MURK, 0.35, a.x + cos(way) * d, a.y + sin(way) * d, 42)
  end
end
function GROUND.crate(a)
  g.setColor(0, 0, 0, 0.4)
  g.rectangle("fill", a.x - 16, a.y - 11, 40, 30)
  g.setColor(0.3, 0.33, 0.22)
  g.rectangle("fill", a.x - 20, a.y - 15, 40, 30)
  g.setColor(0.45, 0.48, 0.34)
  g.rectangle("fill", a.x - 17, a.y - 12, 34, 24)
  g.setColor(0.12, 0.12, 0.1)
  g.setLineWidth(2)
  g.rectangle("line", a.x - 20, a.y - 15, 40, 30)
  g.line(a.x - 8, a.y - 15, a.x - 8, a.y + 15)
  g.line(a.x + 8, a.y - 15, a.x + 8, a.y + 15)
  g.setColor(0.85, 0.8, 0.6)
  g.rectangle("fill", a.x - 2, a.y - 6, 4, 12)
  g.rectangle("fill", a.x - 6, a.y - 2, 12, 4)
end
local function pod(x, y, size, open)
  g.setColor(0.13, 0.06, 0.09)
  g.ellipse("fill", x, y, 40 * size, 32 * size)
  g.setColor(0.5, 0.22, 0.3)
  g.ellipse("fill", x, y, 35 * size, 27 * size)
  g.setColor(0.78, 0.7, 0.55)
  for i = 0, 4 do
    local a = i * 2 * pi / 5
    g.polygon("fill", x + cos(a) * 38 * size, y + sin(a) * 30 * size, x + cos(a + 0.5) * 34 * size, y + sin(a + 0.5) * 26 * size,
      x + cos(a + 0.25) * 14 * size, y + sin(a + 0.25) * 11 * size)
  end
  g.setColor(0.1, 0.03, 0.05)
  if open then g.ellipse("fill", x, y, 15 * size, 12 * size) end
end
function GROUND.pod(a) pod(a.x, a.y, 1.3, true) end
function GROUND.sporocyst(a, now)
  local grown = min(1, (now - a.from) / 1.5) * (1 + 0.03 * sin(now * 3))
  for i = 1, 8 do
    local w = i * pi / 4
    g.setColor(0.25, 0.1, 0.16)
    g.setLineWidth(7)
    g.line(a.x, a.y, a.x + cos(w) * 58 * grown, a.y + sin(w) * 48 * grown)
  end
  pod(a.x, a.y, 1.15 * grown, true)
  g.setColor(0, 0, 0, 0.7)
  g.rectangle("fill", a.x - 25, a.y - 54, 50, 6)
  g.setColor(0.75, 0.2, 0.2)
  g.rectangle("fill", a.x - 24, a.y - 53, 48 * max(0, a.health / N.sporocyst.health), 4)
end
function GROUND.dud(a)
  g.setColor(0.2, 0.17, 0.12, 0.8)
  g.ellipse("fill", a.x, a.y, 24, 15)
  g.setColor(0.45, 0.47, 0.4)
  g.polygon("fill", a.x - 12, a.y - 5, a.x + 8, a.y - 7, a.x + 18, a.y - 1, a.x + 9, a.y + 4, a.x - 12, a.y + 5)
end

-- Above the soldiers.
local ABOVE = {}
local function murk(c, a, now, thick)
  local fade = min(1, (now - a.from) / 1.5, (a.till - now) / 3)
  for i = 1, 22 do
    local way, d = i * 2.4 + now * 0.05, a.r * sqrt(i / 22)
    puff(c, thick * fade, a.x + cos(way) * d + sin(now * 0.5 + i) * 8, a.y + sin(way) * d, a.r * 0.42)
  end
end
function ABOVE.cloud(a, now) murk(GREEN, a, now, 0.42) end
function ABOVE.gas(a, now) murk(MURK, a, now, 0.36) end
function ABOVE.acid(a, now)
  g.setColor(0.75, 0.9, 0.2, 0.65)
  g.setLineWidth(1.5)
  for i = 1, 70 do
    local t = (now * 2.2 + i * 0.37) % 1
    local way, d = i * 2.4 + floor(now * 2.2 + i * 0.37) * 1.7, a.r * sqrt((i * 0.618) % 1)
    local x, y = a.x + cos(way) * d, a.y + sin(way) * d
    if t < 0.8 then g.line(x - 7, y - 170 * (0.8 - t) - 22, x - 4, y - 170 * (0.8 - t))
    else g.ellipse("line", x, y, (t - 0.8) * 45, (t - 0.8) * 24) end
  end
end
function ABOVE.flare(a, now)
  local fade = min(1, (a.till - now) / 4) * (0.9 + 0.1 * sin(now * 13))
  puff({ 1, 0.93, 0.75 }, 0.3 * fade, a.x, a.y, a.r * 1.3, true)
  puff({ 1, 1, 0.95 }, fade, a.x + sin(now) * 12, a.y - 120 + (now - a.from) * 2, 34, true)
end
function ABOVE.beam(a, now)
  local k = (now - a.from) / (a.till - a.from)
  local wide = a.r * (k < 0.15 and k / 0.15 or 1 - (k - 0.15) / 0.85) * 0.8
  g.setBlendMode("add")
  for i, c in ipairs({ { 0.2, 0.35, 1, 0.35 }, { 0.45, 0.6, 1, 0.5 }, { 1, 1, 1, 0.9 } }) do
    g.setColor(c)
    local w = wide * (1.2 - i * 0.32)
    g.rectangle("fill", a.x - w, a.y - 3000, w * 2, 3000)
    g.ellipse("fill", a.x, a.y, w, w * 0.6)
  end
  g.setBlendMode("alpha")
  puff({ 0.6, 0.75, 1 }, 1 - k, a.x, a.y, a.r * 2.2, true)
end
function ABOVE.sporocyst(a, now)
  if not a.shot or now - a.shot.at > 0.3 then return end
  local t = (now - a.shot.at) / 0.3
  puff({ 0.5, 1, 0.3 }, 1, a.x + (a.shot.x - a.x) * t, a.y + (a.shot.y - a.y) * t, 16, true)
end
function ABOVE.drums(a, now)
  for _, s in ipairs(living(a.ids)) do
    g.setColor(0.15, 0.1, 0.07)
    g.ellipse("fill", s.x, s.y + 17, 14, 10)
    g.setColor(0.85, 0.75, 0.55)
    g.ellipse("fill", s.x, s.y + 16, 11, 7.5)
    if apart(s, a.x, a.y) < N.drum_krew.reach then
      local k = now % 1
      g.setColor(1, 0.8, 0.3, 0.5 * (1 - k))
      g.setLineWidth(2)
      g.circle("line", s.x, s.y + 16, 14 + 34 * k)
    end
  end
end

-- What falls, in the last moments before it lands, and its shadow.
local FALLING = {
  shell = function(x, y) g.setColor(0.1, 0.1, 0.1) g.ellipse("fill", x, y, 4, 8) end,
  bomb = function(x, y) g.setColor(0.22, 0.2, 0.14) g.ellipse("fill", x, y, 6, 9) end,
  mine = function(x, y) g.setColor(0.25, 0.27, 0.2) g.circle("fill", x, y, 6) end,
  crate = function(x, y) GROUND.crate({ x = x, y = y }) end,
  scrap = function(x, y)
    g.setColor(0.35, 0.22, 0.14)
    g.polygon("fill", x - 30, y - 8, x - 8, y - 24, x + 26, y - 14, x + 30, y + 12, x - 4, y + 22)
    g.setColor(0.5, 0.45, 0.4)
    g.rectangle("fill", x - 14, y - 10, 26, 9)
  end,
  pod = function(x, y) pod(x, y, 1.3) end,
  rok = function(x, y, t)
    puff({ 1, 0.45, 0.1 }, 0.9, x + 14, y - 40, 110, true)
    g.setColor(0.2, 0.17, 0.15)
    g.polygon("fill", x - 62, y - 10, x - 34, y - 50, x + 22, y - 54, x + 60, y - 12, x + 44, y + 40, x - 10, y + 56, x - 52, y + 34)
    g.setColor(0.36, 0.31, 0.27)
    g.polygon("fill", x - 44, y - 10, x - 24, y - 36, x + 14, y - 38, x + 36, y - 6, x + 8, y + 18, x - 32, y + 16)
  end,
}
local FALL = { shell = 0.5, bomb = 0.6, mine = 0.7, crate = 2.2, scrap = 0.9, pod = 1.6, rok = 2 }
local function draw_falling(j, now)
  local kind = j.falls or not j.quiet and j.what == "blast" and "shell"
  local t = kind and (j.at - now) / FALL[kind]
  if not t or t < 0 or t > 1 then return end
  g.setColor(0, 0, 0, 0.45 * (1 - t))
  g.ellipse("fill", j.x, j.y, (kind == "rok" and 70 or kind == "pod" and 45 or 14) * (1.5 - t * 0.5), (kind == "rok" and 45 or kind == "pod" and 32 or 9) * (1.5 - t * 0.5))
  FALLING[kind](j.x - 90 * t, j.y - 520 * t)
end

-- Flyers, nose to the right, until there are pictures of them: assets/sprites/effects/wh_effects_<kind>.png, nose up.
local DARK = { 0.1, 0.1, 0.1 }
local SHAPES = {
  valkyrie = {
    { { 0.33, 0.36, 0.26 }, -58, -9, 40, -11, 66, -4, 66, 4, 40, 11, -58, 9 },
    { { 0.27, 0.3, 0.21 }, -6, -62, 16, -62, 24, -10, 24, 10, 16, 62, -6, 62, -14, 10, -14, -10 },
    { { 0.27, 0.3, 0.21 }, -66, -28, -50, -28, -44, 0, -50, 28, -66, 28 },
    { { 0.16, 0.17, 0.14 }, -16, -44, 30, -44, 30, -30, -16, -30 }, { { 0.16, 0.17, 0.14 }, -16, 30, 30, 30, 30, 44, -16, 44 },
    { { 0.55, 0.65, 0.7 }, 42, -5, 58, -3, 58, 3, 42, 5 }, { { 0.75, 0.7, 0.5 }, -8, -58, 6, -58, 6, -50, -8, -50 },
  },
  lightning = {
    { { 0.36, 0.38, 0.4 }, -46, -6, 30, -7, 62, 0, 30, 7, -46, 6 }, { { 0.3, 0.32, 0.34 }, 18, -8, -24, -48, -40, -48, -20, -6 },
    { { 0.3, 0.32, 0.34 }, 18, 8, -24, 48, -40, 48, -20, 6 }, { { 0.24, 0.25, 0.27 }, -34, -6, -52, -22, -58, -22, -50, 0, -58, 22, -52, 22, -34, 6 },
    { { 0.5, 0.62, 0.7 }, 20, -3, 38, -2, 38, 2, 20, 3 },
  },
  dakkajet = {
    { { 0.62, 0.16, 0.1 }, -48, -11, 34, -12, 58, -7, 58, 7, 34, 12, -48, 11 }, { { 0.5, 0.13, 0.08 }, 16, -56, 30, -52, 26, 52, 12, 56, -6, 10, -6, -10 },
    { { 0.35, 0.33, 0.3 }, -58, -9, -44, -13, -44, 13, -58, 9 }, { { 0.5, 0.13, 0.08 }, -52, -28, -38, -28, -30, 0, -38, 28, -52, 28 },
    { { 0.2, 0.2, 0.2 }, 26, -40, 56, -40, 56, -35, 26, -35 }, { { 0.2, 0.2, 0.2 }, 26, 35, 56, 35, 56, 40, 26, 40 },
    { { 0.85, 0.75, 0.2 }, 48, -8, 60, -5, 60, 5, 48, 8 },
  },
  burna_bommer = {
    { { 0.55, 0.38, 0.12 }, -60, -15, 40, -16, 60, -9, 60, 9, 40, 16, -60, 15 }, { { 0.45, 0.3, 0.1 }, 10, -70, 30, -66, 26, 66, 6, 70, -14, 12, -14, -12 },
    { { 0.2, 0.2, 0.2 }, -20, -46, 20, -46, 20, -32, -20, -32 }, { { 0.2, 0.2, 0.2 }, -20, 32, 20, 32, 20, 46, -20, 46 },
    { { 0.45, 0.3, 0.1 }, -64, -34, -48, -34, -40, 0, -48, 34, -64, 34 }, { { 0.75, 0.2, 0.1 }, 44, -11, 62, -7, 62, 7, 44, 11 },
  },
  harpy = {
    { { 0.62, 0.52, 0.42 }, 10, -8, 34, -56, -4, -84, -18, -52, -22, -8 }, { { 0.62, 0.52, 0.42 }, 10, 8, 34, 56, -4, 84, -18, 52, -22, 8 },
    { { 0.45, 0.17, 0.27 }, -44, -8, 26, -12, 46, 0, 26, 12, -44, 8 }, { { 0.8, 0.72, 0.58 }, 34, -9, 64, -3, 64, 3, 34, 9 },
    { { 0.45, 0.17, 0.27 }, -44, -5, -84, 0, -44, 5 },
  },
  hive_crone = {
    { { 0.55, 0.42, 0.38 }, 14, -8, 22, -64, -24, -92, -26, -44, -24, -8 }, { { 0.55, 0.42, 0.38 }, 14, 8, 22, 64, -24, 92, -26, 44, -24, 8 },
    { { 0.3, 0.14, 0.3 }, -50, -9, 24, -13, 44, 0, 24, 13, -50, 9 }, { { 0.55, 0.75, 0.2 }, 30, -7, 52, -4, 52, 4, 30, 7 },
    { { 0.8, 0.72, 0.58 }, 40, -14, 84, -9, 46, -4 }, { { 0.8, 0.72, 0.58 }, 40, 14, 84, 9, 46, 4 }, { { 0.3, 0.14, 0.3 }, -50, -5, -96, 0, -50, 5 },
  },
}
local function draw_flyer(a)
  local high = a.landed and 0 or a.down and 1 - a.t / FALLS or a.tx and min(1, max(0, (a.arrives - W.now()) / 2)) or 1
  local image = rawget(_G, "wh_effects_" .. a.kind)
  local out = a.landed and W.now() >= a.landed
  if out then high = min(1, math.abs(a.x - a.tx) / 300) end
  local size, turn = 1 + 0.45 * high, (a.dir < 0 and pi or 0) + (out and pi or 0) + (a.down and a.t * 3 or 0)
  for pass = 1, 2 do
    g.push()
    g.translate(a.x + (pass == 1 and 14 + high * 60 or 0), a.y + (pass == 1 and 14 + high * 60 or 0))
    g.rotate(turn)
    g.scale(size)
    if image then
      if pass == 1 then g.setColor(0, 0, 0, 0.35) else g.setColor(1, 1, 1) end
      g.draw(image, 0, 0, pi / 2, 1, 1, image:getWidth() / 2, image:getHeight() / 2)
    else
      -- Wings are cut into triangles from their middle, since not all of them are convex.
      for _, part in ipairs(SHAPES[a.kind]) do
        local points = {}
        for i = 2, #part do points[i - 1] = part[i] end
        if pass == 1 then g.setColor(0, 0, 0, 0.3) else g.setColor(part[1]) end
        for _, t in ipairs(love.math.triangulate(points)) do g.polygon("fill", t) end
        if pass == 2 then
          g.setColor(DARK)
          g.setLineWidth(2)
          g.polygon("line", points)
        end
      end
    end
    g.pop()
  end
  if a.down then puff({ 0.1, 0.1, 0.1 }, 0.7, a.x, a.y, 50) puff({ 1, 0.5, 0.1 }, 0.8, a.x, a.y, 40, true) end
end

local function burst_of(name, seconds, draw)
  QM.Particles.register(name, {
    top = true, live = true, setup = function(p) p.lifeSpan = seconds end,
    draw = function(p)
      draw(p, 1 - max(0, p.lifeSpan) / seconds)
      g.setColor(1, 1, 1)
    end,
  })
end
burst_of("wh_flash", 0.7, function(p, k)
  puff({ 0.35, 1, 0.3 }, 1 - k, p.x, p.y, 30 + 20 * k, true)
  g.setColor(0.6, 1, 0.5, 1 - k)
  g.setLineWidth(2)
  for i = 1, 5 do g.line(p.x + sin(i * 5 + p.x) * 16, p.y - 28 + i * 9, p.x + sin(i * 9 + p.y) * 16, p.y - 20 + i * 9) end
end)
burst_of("wh_dust", 1.2, function(p, k)
  for i = 1, 6 do puff(BROWN, 0.7 * (1 - k), p.x + cos(i * 1.05) * 26 * k, p.y + sin(i * 1.05) * 20 * k, 20 + 16 * k) end
end)
burst_of("wh_screech", 0.8, function(p, k)
  g.setLineWidth(3)
  for i = 0, 2 do
    g.setColor(0.85, 0.75, 1, (1 - k) * 0.5)
    g.circle("line", p.x, p.y, max(1, N.harpy.screech * k - i * 18))
  end
end)
burst_of("wh_acid", 1.6, function(p, k)
  for i = 1, 5 do puff({ 0.6, 0.85, 0.15 }, 0.6 * (1 - k), p.x + cos(i * 2.4) * 30, p.y + sin(i * 2.4) * 24, 26 + 10 * k) end
end)

local function here() return W.side("allied") and W.state.cards end
QM.Draw.take("mod_decals", function(list, _, _, pass)
  pass(list)
  local all, now = here(), W.now()
  if not all then return end
  for _, a in ipairs(all.areas) do if GROUND[a.kind] then GROUND[a.kind](a, now) end end
  for _, m in ipairs(all.marks) do draw_mark(m, now) end
  for _, j in ipairs(all.jobs) do
    if j.burrow then
      g.setColor(0.12, 0.09, 0.07, 0.8)
      g.setLineWidth(3)
      for i = 1, 9 do
        local w, d = i * 0.7, (30 + i % 4 * 18) * min(1, max(0, 1 - (j.at - now) / 3))
        g.line(j.x, j.y, j.x + cos(w) * d * 0.5 + 5, j.y + sin(w) * d * 0.5, j.x + cos(w + 0.2) * d, j.y + sin(w + 0.2) * d)
      end
    end
  end
  g.setColor(1, 1, 1)
end, OWNER)
QM.Camera.on_map(function()
  local all, now = here(), W.now()
  if not all then return end
  for _, a in ipairs(all.areas) do if ABOVE[a.kind] then ABOVE[a.kind](a, now) end end
  for _, j in ipairs(all.jobs) do draw_falling(j, now) end
  for _, a in ipairs(all.air) do draw_flyer(a) end
  g.setColor(1, 1, 1)
end, OWNER)

return M
