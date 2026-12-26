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
  valkyrie = { wait = 8, radius = 90, health = 4, scions = 5 },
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
  capillary_growth = { wait = 2, radius = 180, lasts = 45, heals = 1 },
  creeping_barrage = { wait = 5, across = 5, apart = 110, rows = 12, step = 75, pace = 2.2 },
  flare_shells = { wait = 2, radius = 380, lasts = 30 },
  scattered_mines = { wait = 4, mines = 14, wide = 70, high = 260 },
  reserve_section = { wait = 3, walk = 260 },
  hunter_killer_strike = { wait = 1.5, radius = 350, sure = 250 },
  field_works = { wait = 6, long = 520, gap = 130, cover = 70 },
  medevac_flight = { wait = 7, radius = 260 },
  orbital_lance = { wait = 10, radius = 150, burns = 1.4 },
  rok_drop = { wait = 6, radius = 180, chance = 0.5, boyz = 9 },
  grot_bomb = { wait = 2, radius = 400 },
  squigs_away = { wait = 3, radius = 50, squigs = 6 },
  drum_krew = { wait = 3, radius = 60, drummers = 3, reach = 80, fills = 0.6 },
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
local SHOT_DOWN = 4                    -- in a hundred, each second: that one soldier in range hits a flyer

-- What comes through armour, by the explosion's name. army.lua reads it from the weapons' table.
for id, pen in pairs({
  card_mortar = 0, card_basilisk = 3, card_autocannon = 2, card_dakka = 1, card_lobba = 1, card_burna = 0, card_thump = 1, card_bio = 2,
  card_mine = 2, card_hunter = 3, card_lance = 3, card_rok = 2, card_grot = 2, card_stikkbomb = 0, card_crash = 1, card_rokkit = 3, card_spore_mine = 1,
}) do W.weapons[id] = { id = id, penetration = pen } end

-- What a side has. ----------------------------------------------------------------------------------------------------
-- W.state.cards: one book for each side { n, cool, used, silent, grounded, lure }, and what is under way for both: jobs, marks, air, areas.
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
function M.has(side) return floor(book(side).n + 0.001), book(side).most or purse(side) and purse(side).most or 0 end
--- A mode's own rules for what a side has in this battle: { n, most, times = how much more it earns, debt = what goes away first }.
function M.rules(side, rules) for key, value in pairs(rules) do book(side)[key] = value end end

--- Gives a side some of its resource. With x and y the player sees it there when it's his. Parts of one add up.
function M.gain(side, n, x, y)
  local had, most = M.has(side)
  local mine = book(side)
  if n > 0 then
    n = n * (mine.times or 1)
    local owed = min(n, mine.debt or 0)
    n, mine.debt = n - owed, (mine.debt or 0) - owed
  end
  mine.n = max(0, min(most, mine.n + n))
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
-- An army from another mod gets one for each zone it takes and one every so many seconds, unless its own code says something else.
for army, pack in pairs(W.armies) do
  if pack.guest then M.income(army, { zone = function() return 1 end }) end
end
W.every(1, function(dt)
  for _, side in ipairs({ "allied", "axis" }) do
    local pack = W.armies[W.side(side).army]
    if pack.guest then M.gain(side, dt / pack.purse.every) end
  end
end, "cards")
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
  W.sounds.play(name, max(0.08, 1 - sqrt((x - cx) ^ 2 + (y - cy) ^ 2) / 2200) * 0.8, nil, { x = x, y = y })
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
  if seconds > 1.6 and not job.quiet then later(seconds - 1.6, "sound", { name = "falling", x = x, y = y }) end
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

-- spread: how far apart the shells land, times the usual.
local function barrage(side, id, explosion, x, y, more, spread)
  local n = N[id]
  mark(side, id, x, y, n.wait, { r = max(35, n.radius * (spread or 1)), after = (n.shells - 1) * n.gap })
  hear("farShot", x, y)
  for i = 1, n.shells do
    local sx, sy = around(x, y, (n.scatter or n.radius) * (spread or 1))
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
-- They are one group from now on.
local function gather(side, kind, leader, list, name)
  if #list == 0 then return nil end
  local g = W.groups.make(side, kind, leader or list[1], list)
  if name then g.name = name end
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

-- A side's groups of one way of control, as lists of those who are fit, the nearest to the spot first. Broods without a
-- node are in no group, and go by the number they came with.
local function bunches(side, control, x, y)
  local by, out = {}, {}
  for _, s in ipairs(A.all(side)) do
    local unit = s.wh and A.unit(s)
    local key = s.wh and (s.wh.group or s.creature and s.creature.brood and s.playerControlled ~= 1 and "brood" .. s.creature.brood)
    if unit and key and W.armies[unit.army].control == control and (control ~= "synapse" or not unit.node) then
      if not by[key] then
        by[key] = { group = s.wh.group }
        out[#out + 1] = by[key]
      end
      table.insert(by[key], s)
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
-- Each has a number, which stands as `flyer` on its mark and on everything it will drop.
local FALLS = 1.2
local function next_flyer()
  local all = state()
  all.flyers = (all.flyers or 0) + 1
  return all.flyers
end
local function fly(nr, side, kind, x, y, a)
  a.nr, a.side, a.kind, a.x, a.y, a.t, a.hits, a.look = nr, side, kind, x, y, 0, 0, 0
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
  for _, m in ipairs(state().marks) do if m.flyer == a.nr then m.till = 0 end end
  for _, j in ipairs(state().jobs) do if j.flyer == a.nr then j.what = "nothing" end end
  hear("metalHit", a.x, a.y)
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
    local off = AWAY * (left / a.wait) ^ 2                       -- slower and slower
    a.x, a.y = a.tx - a.dir * off, a.ty - off * 0.12
    return true
  end
  a.x = a.x + a.dir * a.speed * dt
  return (a.x - a.ends) * a.dir < 0
end

-- Its engines are loudest as it is over the spot, so many seconds from now.
local function passes(name, x, y, seconds) later(max(0, seconds - W.sounds.peak(name)), "sound", { name = name, x = x, y = y }) end

-- Flies in, lands on the spot when the card's wait is over, unloads there and leaves.
local function land(side, id, kind, x, y, load, more)
  local a, wait, nr = more or {}, N[id].wait, next_flyer()
  a.dir, a.tx, a.ty, a.arrives, a.stays, a.speed, a.wait, a.load = toward(side), x, y, W.now() + wait, 2.5, AWAY / wait * 1.5, wait, load
  mark(side, id, x, y, wait, { r = N[id].radius, flyer = nr })
  passes("flyer_guard", x, y, wait)
  return fly(nr, side, kind, x - a.dir * AWAY, y, a)
end

-- Flies over a line along the map, from its own side. each(x, y, seconds, i) for every shot. Gives its mark.
local function run(side, id, kind, x, y, each, wide)
  local n, dir, nr = N[id], toward(side), next_flyer()
  local from = x - dir * n.long / 2
  local strip = mark(side, id, from, y, n.wait, { x2 = from + dir * n.long, y2 = y, wide = wide or n.wide, after = n.long / n.speed, flyer = nr })
  local jobs = state().jobs
  local before = #jobs
  local comes = max(0, n.wait - AWAY / n.speed)
  later(comes, "run", {
    side = side, kind = kind, y = y, dir = dir, speed = n.speed, ends = from + dir * (n.long + AWAY),
    x = from - dir * n.speed * (n.wait - comes),                  -- he is over the first spot when the first shot lands
  })
  for i = 1, n.shots do
    local part = (i - 0.5) / n.shots
    each(from + dir * n.long * part, on_map(y + either(n.wide)), n.wait + n.long * part / n.speed, i)
  end
  passes("flyer_" .. W.side(side).army, x, y, n.wait + n.long / 2 / n.speed)
  for i = before + 1, #jobs do jobs[i].flyer = nr end
  return strip
end
function DO.run(j)
  fly(j.flyer, j.side, j.kind, j.x, j.y, { dir = j.dir, speed = j.speed, ends = j.ends })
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
    if v.faction ~= side and v.health > 0 and v.dead ~= 1 and not (v.wh and v.wh.disabled) and apart(v, x, y) <= r then out[#out + 1] = { v, 1000 + v.health, true } end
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

-- The cards. ----------------------------------------------------------------------------------------------------------
local cards = {}
--- Says what a card does. run(side, x, y, x2, y2) carries it out for either side, can(...) gives false and a sentence when it
--- can't be played there, want(side, view) a score of 1 for well worth it, and where. aim is "ground", "line" (the player draws
--- it) or "none", calls what a battle's conditions may forbid: "artillery", "airstrike" or "supply", brings how many it puts
--- on the field.
function W.card(id, def)
  local row = W.data("cards")[id] or {}
  def.id, def.name, def.text, def.army = id, row.name or def.name, row.text or def.text, row.army
  def.price, def.cools, def.once = def.price or row.price, def.cools or row.cools or 0, def.once or row.once
  def.radius, def.aim = N[id] and N[id].radius or def.radius, def.aim or "ground"
  cards[id] = def
end
function M.card(id) return cards[id] end

--- The ids of the cards a side has brought: its spec's, or the first six its army has. A mode may allow more, sides[side].hand_most.
function M.hand(side)
  local mine, out = W.side(side), {}
  for _, id in ipairs(mine and (mine.cards or W.muster.cards(mine.army, 0)) or {}) do
    if cards[id] and #out < (mine.hand_most or HAND) then out[#out + 1] = id end
  end
  return out
end

-- What an earlier battle or a site gives for nothing: { card, n }, without a card for any. In a campaign only.
local function gift(side, id)
  local mine = book(side)
  if not mine.gifts then
    mine.gifts = {}
    for _, m in ipairs(W.campaign_battle.all("card", side)) do mine.gifts[#mine.gifts + 1] = { card = m.card, n = floor(m.n) } end
  end
  for _, one in ipairs(mine.gifts) do if one.n > 0 and (one.card == id or not one.card) then return one end end
end
--- What a card costs a side now, and the seconds until it's ready again after it. A campaign can change both.
function M.price(side, id)
  local more, times = W.campaign_battle.card(side, cards[id].calls)
  return gift(side, id) and 0 or max(0, cards[id].price + more - W.guard.cheaper(side, cards[id].calls)), floor(cards[id].cools * times + 0.5)
end

--- Whether a side can pay for and play a card now, else why not, and the seconds until it's ready.
function M.ready(side, id)
  local def, mine = cards[id], book(side)
  local wait = mine.cool[id] or 0
  local campaign = W.campaign_battle
  if campaign.has("no_cards", side) then return false, "You have no support cards in this battle.", 0 end
  if campaign.has("no_artillery", side) and def.calls == "artillery" or campaign.has("no_air", side) and def.calls == "airstrike" then
    return false, "It can't be called in this battle.", 0
  end
  if W.state.battle and not W.decks.reaches(W.state.battle.spec.map, id) then return false, "Nothing from outside gets through the hull.", 0 end
  local own = W.side(side)
  local rule = (W.armies[own.army].origins or {})[own.origin]
  if rule and rule.never and rule.never[id] then return false, rule.never[id], 0 end
  if def.calls == "airstrike" and (mine.grounded or 0) > W.now() then return false, "Enemy fighters keep your aircraft away.", mine.grounded - W.now() end
  if (mine.silent or 0) > W.now() then return false, "Nothing gets through the static.", mine.silent - W.now() end
  if def.once and mine.used[id] then return false, "You can only use this once in a battle.", 0 end
  if wait > 0 then return false, "It isn't ready yet.", wait end
  if M.has(side) < M.price(side, id) then return false, "Not enough " .. purse(side).name .. ".", 0 end
  if def.calls and QM.Conditions.refuses(def.calls, side) then return false, "The conditions of this battle don't allow it.", 0 end
  if def.brings and W.state.battle and W.battle.room(side) < def.brings then return false, "There are too many people on the field already.", 0 end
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
  local mine, free = book(side), gift(side, id)
  local price, cools = M.price(side, id)
  M.spend(side, price)
  if free then free.n = free.n - 1 end
  mine.cool[id], mine.used[id] = cools, true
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
end, "cards")

W.every(0.5, function(dt)
  for _, side in ipairs({ "allied", "axis" }) do
    local cool, rate = book(side).cool, 1
    for _, s in ipairs(A.all(side)) do
      if s.wh and A.has(s, "vox_net") then rate = VOX break end
    end
    for id, wait in pairs(cool) do
      local less = rate * W.guard.sooner(side, cards[id] and cards[id].calls) * dt
      cool[id] = wait > less and wait - less or nil
    end
  end
end, "cards")

W.every(1, function(dt)
  local all, now = state(), W.now()
  for i = #all.areas, 1, -1 do
    local a = all.areas[i]
    local gone, bad = AREA[a.kind] and safely(a.kind, AREA[a.kind], a, dt)
    if gone or bad or a.till <= now then table.remove(all.areas, i) end
  end
end, "cards")

-- What the other files of the cards use: calls.lua says what each card does, looks.lua draws it, bar.lua has the player's buttons.
M.kit = {
  N = N, DO = DO, AREA = AREA, state = state, book = book, later = later, chance = chance, either = either, around = around,
  on_map = on_map, toward = toward, own_edge = own_edge, apart = apart, hear = hear, mark = mark, ring = ring, drop = drop,
  barrage = barrage, living = living, ids_of = ids_of, middle = middle, walk = walk, gather = gather, arrive = arrive,
  bunches = bunches, bunch = bunch, nodes = nodes, land = land, run = run, missile = missile, prey = prey, heavy = heavy,
  area = area, FALLS = FALLS,
}
W.cards = M
for _, name in ipairs({ "calls", "looks", "bar" }) do require(MOD .. "/cards/" .. name) end

return M
