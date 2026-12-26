-- Vehicles of either side: making one, driving, guns, armour front and rear, who rides in it, and what is left of it.
--
-- The design's numbers are in data/vehicles.lua. A pack's `heavies` say where the guns sit on the picture and what else is
-- special about each. The game's own AI and guns are switched off for ours. It drives them, draws them and lets them make noise.
-- vehicle.wh, saved with the battle: unit, army, origin, gun (one of several), armour = { front, rear }, riders = { ids },
-- post = { x, y, a }, attack (an id), disabled, kills, level, extra (a gun more), rate (how fast its guns work, times the usual),
-- jammed (until when they don't) and stalled (until when neither they nor the engine do). A soldier's place is soldier.wh.ride = { v = id, seat, health }.
local W = MnB40k
local A, G = W.army, W.groups
local V = {}
local MOD, OWNER = "mud_and_blood_40000", W.id("vehicles")
local abs, atan2, cos, floor, max, min, pi, rad, sin, sqrt =
  math.abs, math.atan2, math.cos, math.floor, math.max, math.min, math.pi, math.rad, math.sin, math.sqrt

local SIGHT = 1000        -- how far a crew sees
local HULK = 0.3          -- of its health, what a disabled one can still take before it's a wreck
local RUNS = 0.5          -- repaired up to here it starts by itself
local HARD = 0.15         -- one hit of that share of its health, and everybody gets out
local BOARD = 45          -- how near its side one has to be to climb in
local STOPS = 95          -- the game stops a vehicle 100 pixels short of its spot
local AI_OFF = 1e9

-- Pixels a second, and radians a second in a turn.
local PACE = {
  slow = { 45, 0.6 }, steady = { 62, 0.9 }, fast = { 95, 1.3 }, ["very fast"] = { 140, 2.4 }, flies = { 130, 2 }, pushed = { 28, 0.7 },
}

-- How a weapon works on a vehicle. Range, damage and penetration are the design's, and stand here for what has no row there.
-- fires: it flies as ordnance of that name. aim: hits in a hundred at its range. seeks: what it would rather shoot at.
local ARMS = {
  multi_laser = { burst = { 6, 10 }, every = 0.08, reload = 4, aim = 40, sound = "sound_wh_multi_laser" },
  heavy_bolter = { burst = { 4, 7 }, every = 0.15, reload = 5, aim = 40, sound = "sound_wh_heavy_bolter" },
  autocannon = { burst = { 2, 4 }, every = 0.3, reload = 4, aim = 50, sound = "sound_wh_autocannon", seeks = "vehicles", casing = "bigShell" },
  heavy_stubber = { burst = { 5, 9 }, every = 0.1, reload = 4, aim = 34, sound = "sound_wh_heavy_stubber", casing = "shell" },
  big_shoota = { burst = { 6, 12 }, every = 0.08, reload = 4.5, aim = 28, sound = "sound_wh_big_shoota", casing = "bigShell", look = "dakkagun" },
  dakkagun = { burst = { 8, 14 }, every = 0.06, reload = 4, aim = 26, sound = "sound_wh_dakkagun", casing = "shell" },
  lascannon = { reload = 6, aim = 65, sound = "sound_wh_lascannon", seeks = "vehicles" },
  meltagun = { reload = 4, aim = 80, sound = "sound_wh_meltagun", seeks = "vehicles" },
  zzap_gun = { reload = 5, aim = 70, sound = "sound_wh_zzap_gun", seeks = "vehicles" },
  battle_cannon = { fires = "battle_cannon", stray = 45, reload = 10, sound = "sound_wh_battle_cannon", seeks = "vehicles", big = true },
  plasma_cannon = { fires = "plasma_cannon", stray = 30, reload = 8, sound = "sound_wh_plasma_cannon" },
  kannon = { fires = "kannon", stray = 60, reload = 9, sound = "sound_wh_kannon", seeks = "vehicles", big = true },
  rokkit_launcha = { fires = "rokkit_launcha", stray = 60, burst = { 2, 2 }, every = 0.35, reload = 6, sound = "sound_wh_rokkit_launcha", seeks = "vehicles" },
  bubblechukka = { fires = "bubblechukka", stray = 70, reload = 6, sound = "sound_wh_bubblechukka", range = 420, seeks = "vehicles" },
  wurrtower = { fires = "wurrtower", stray = 35, reload = 4.5, sound = "sound_wh_wurrtower", range = 400 },
  grotzooka = { reload = 3, aim = 60, pellets = 3, sound = "sound_wh_grotzooka", look = "grotzooka", range = 260, damage = 55, penetration = 1 },
  inferno_cannon = { flame = true, burst = { 9, 14 }, every = 0.1, reload = 3, sound = "sound_wh_inferno_cannon" },
  earthshaker_cannon = { shell = 2.6, stray = 130, marked = 45, reload = 14, sound = "sound_wh_earthshaker_cannon", big = true },
  power_klaw = { melee = true, reload = 1.6, sound = "sound_wh_power_klaw", knocks = true },
  saw = { melee = true, reload = 0.9, sound = "sound_wh_saw", damage = 90, penetration = 2 },
  squig_jaws = { melee = true, reload = 1.5, sound = "cqcHit3", damage = 120, penetration = 1, knocks = true },
  teeth = { melee = true, reload = 1.2, sound = "sound_wh_teeth" },
  hunting_lance = { melee = true, reload = 1, sound = "sound_wh_hunting_lance", knocks = true, once = true },
}

local defs = {}
for army, pack in pairs(W.armies) do
  for id, more in pairs(pack.heavies or {}) do if not (more.mount and Creatures) then      -- else he rides a creature: mounts.lua
    local def = {}
    for k, v in pairs(W.data("vehicles")[id] or W.units[id] or {}) do def[k] = v end
    for k, v in pairs(more) do def[k] = v end
    def.id, def.army = id, army
    if type(def.armour) == "number" then def.armour = { front = def.armour, rear = def.armour } end
    def.r = def.r or 48 * def.scale
    defs[id] = def
  end end
end

--- What is known of a vehicle: the design's row and the pack's.
function V.unit(v) return v.wh and defs[v.wh.unit] end
--- Whether a vehicle can have that weapon, and the names of the paces.
function V.arm(weapon) return ARMS[weapon] ~= nil end
V.paces = PACE
--- Whether that id is a vehicle of this file, mounts too, and how much room it takes.
function V.is(id) return defs[id] ~= nil end
function V.wide(id) return defs[id].r * 2.6 + 30 end

local mem = setmetatable({}, { __mode = "k" })      -- by vehicle: guns, steps and whatever else needn't be saved
local function memory(v)
  local m = mem[v]
  if not m then
    m = { guns = {}, walked = 0, x = v.x, y = v.y, r = v.rotation, look = 0 }
    mem[v] = m
  end
  return m
end
local function state()
  local st = W.state.vehicles
  if not st then
    st = { wrecks = {}, made = {} }
    W.state.vehicles = st
  end
  return st
end

local function ours(v) return v.wh and defs[v.wh.unit] and v.dead ~= 1 end
local function by_id(id) for _, v in ipairs(player.deployedVehicles) do if v.id == id then return v end end end
local function apart(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function now() return W.now() end
local function chance(p) return love.math.random() < p end
local function roll(n) return n * (0.5 + love.math.random() * 0.5) end
local function ahead(v) return -sin(v.rotation), cos(v.rotation) end
-- A spot on its picture, right and forward of the middle, as a spot on the map.
local function on_hull(v, right, forward)
  local c, s = cos(v.rotation), sin(v.rotation)
  return v.x + right * c - forward * s, v.y + right * s + forward * c
end
-- How far a spot is from its side. A hull is about as long as five times def.r and three times as wide.
local function edge(v, x, y)
  local def, d = defs[v.wh.unit], sqrt((x - v.x) ^ 2 + (y - v.y) ^ 2)
  if d < 1 then return 0 end
  local fx, fy = ahead(v)
  local along = ((x - v.x) * fx + (y - v.y) * fy) / d
  return max(0, d - def.r / sqrt((along / 2.4) ^ 2 + (1 - along * along) / 1.6 ^ 2))
end
local function bearing(x, y, t) return atan2(y - t.y, x - t.x) + pi / 2 end
local function turned(a) return (a + pi) % (2 * pi) - pi end
local function hear(name, at, pitch)
  local source = _G[name]:clone()
  source:setVolume(min(1, gunScale(at)))
  source:setPitch(pitch or 0.9 + love.math.random() * 0.2)
  source:play()
end
local function puff(kind, x, y, a, top)
  local p = {}
  addParticle(p, kind, x, y, a or rad(randNbr(360)))
  table.insert(top and player.topParticles or player.particles, p)
  return p
end

-- Making one. -----------------------------------------------------------------------------------------------------------
--- The gun that somebody can bolt on: vehicle.wh.extra = true, or the id of another weapon in its place.
V.EXTRA = { weapon = "big_shoota", at = { -20, 24 } }
V.BACKWARDS = { weapon = "big_shoota", at = { 14, -44 }, arc = 60, back = true }      -- extra = "backwards"
local with_extra = {}
-- The guns it has: all of them, or those of the choice it was given.
local function guns_of(v)
  local def = V.unit(v)
  local list = def.choices and def.choices[v.wh.gun] or def.guns or {}
  if not v.wh.extra then return list end
  local extra = v.wh.extra
  with_extra[extra] = with_extra[extra] or {}
  local with = with_extra[extra]
  if not with[list] then
    with[list] = { unpack(list) }
    table.insert(with[list], extra == true and V.EXTRA or extra == "backwards" and V.BACKWARDS or { weapon = extra, at = V.EXTRA.at })
  end
  return with[list]
end

local made = {}
-- The variant with its pictures for a side and an origin, made when the first of them comes.
local function variant(v_wh, side)
  local def = defs[v_wh.unit]
  local key = ("wh_%s_%s_%s_%s"):format(def.id, v_wh.origin or "plain", v_wh.gun or "all", side)
  local tag = (def.stands_on or { allied = "jeep", axis = "kubel" })[side]
  state().made[key] = state().made[key] or { unit = def.id, origin = v_wh.origin, gun = v_wh.gun, side = side }
  if made[key] then return tag, key end
  made[key] = true
  local look = W.looks.vehicle(def.army, def.id, v_wh.origin)
  -- One at exactly its own size counts as unsized to QuarterMaster, which then stretches it over the box of the game's vehicle.
  for _, image in pairs(look.images) do QM.Sprites.setScale(image, def.scale == 1 and 0.995 or def.scale) end
  for _, image in ipairs(look.debris) do QM.Sprites.setScale(image, 0.9) end        -- else each gets the size of the game's piece
  local turrets, k = {}, def.scale
  for i, gun in ipairs(guns_of({ wh = v_wh })) do
    if gun.turret then
      turrets[#turrets + 1] = {
        id = "gun" .. i, image = look.images[gun.turret], offset = { gun.at[1] * k, gun.at[2] * k }, pivot = { gun.at[1] * k, gun.at[2] * k },
        aims = "target", arc = gun.arc and { -gun.arc, gun.arc } or nil, turn_rate = gun.turns or 90, range = 9000, layer = "above_body",
      }
    end
  end
  local pace, quick = PACE[def.pace or "fast"], W.armies[def.army].quick_vehicles
  QM.Vehicles.variant(tag, key, {
    weight = 0, name = def.name, images = look.images, debris = look.debris, turrets = turrets,
    overlays = def.rotor and { { image = look.images.Turret, spin = 900, layer = "top" } } or {},
    stats = { health = def.hp, speed = (def.speed or pace[1]) * (quick and quick[v_wh.origin] or 1), pivot_speed = pace[2], operational_timer = 999, detect_range = SIGHT, smoke = 0, armor = 2, max_passengers = 0 },
  })
  return tag, key
end
local function art(v) return "qmv_" .. v.qmVariant end

-- What the game put on it, taken off again, and its pictures. Also for one that comes from a save.
local function strip(v)
  local tag, key = variant(v.wh, v.faction)
  v.qmVariant, v.qmArt = key, "qmv_" .. key
  if tag ~= v.tag then W.log("%s stands on a %s and should be a %s", v.wh.unit, v.tag, tag) end
  for _, field in ipairs({ "turret", "secondTurret", "secondTurretGunner", "module", "coax", "coaxBurst", "cannonAmmo", "bodyGun", "rockets", "maxRockets",
    "showDriver", "showGunner", "showSecondaryGunner", "smoke", "hidden" }) do v[field] = 0 end
  v.passengers, v.operationalTimer, v.actionTimer = {}, 999, AI_OFF
  if tag == "priest" then v.arty = 1 end               -- else the game draws a picture of its own
end

local function choose_gun(def, side, wanted)
  if not def.choices then return nil end
  if def.choices[wanted] then return wanted end
  local foe = W.side(W.other(side))
  return def.from and def.from[foe and foe.army] or def.choice
end

-- What its crew calls it, for the game's hover text.
local pick = W.rng("names")
local function called(army)
  local names = W.armies[army].names
  local list = #names.last > 0 and names.last or names.first
  return list[pick(#list)]
end

--- A vehicle on the field. opts: origin, gun (one of its choices, else the pack's), riders (soldiers who start inside), name,
--- to = { x, y }: it drives there, lets them out and leaves; and for a mount what W.army.spawn takes for its rider.
function V.spawn(id, side, x, y, opts)
  opts = opts or {}
  local def = defs[id]
  if not def then return W.units[id] and A.spawn(id, side, x, y, opts) or nil end      -- a monster is a soldier to the game
  local own = W.side(side)
  local wh = {
    unit = id, army = def.army, origin = opts.origin or own and own.army == def.army and own.origin or nil, level = opts.level or 1, kills = 0,
    armour = { front = def.armour.front, rear = def.armour.rear }, riders = {}, gun = choose_gun(def, side, opts.gun), roster = not def.mount and opts.roster or nil,
  }
  local tag, key = variant(wh, side)
  local spawns = QM.Vehicles.SPAWN
  spawns.priest = spawns.priest or { fn = "spawnPriest" }      -- QuarterMaster leaves it out of its list
  local v = QM.Vehicles.spawn(tag, x, y, { variant = key, side = side })
  if not v then
    W.log("%s can't be put on the field", id)
    return nil
  end
  -- Set again: QuarterMaster keeps a new vehicle above y 660, whatever the map's height.
  v.x, v.y, v.targetx, v.targety = x, y, x, y
  v.rotation = side == "allied" and -pi / 2 or pi / 2
  v.wh, v.name, v.callSign, v.driver, v.gunner = wh, opts.name or def.name, called(def.army), 1, 1
  strip(v)
  if side == "allied" then v.flagged = 100 end
  wh.post, wh.there = { x = x, y = y }, true
  QM.AI.hold(v)
  if def.mount then
    local rider = A.spawn(id, side, x, y, { origin = wh.origin, name = opts.name, level = opts.level, roster = opts.roster, weapon = def.rider_weapon })
    V.board(v, rider)
  end
  for i = 1, def.crew and def.crew.n or 0 do V.board(v, A.spawn(def.crew.unit, side, x + i, y, { origin = wh.origin })) end
  for _, s in ipairs(opts.riders or {}) do V.board(v, s) end
  if opts.to then
    local g = W.groups.make(side, "vehicle", v)
    W.groups.order(g, { x = opts.to[1], y = opts.to[2] })
    g.order.delivers = true
  end
  return v
end

-- Riders. ---------------------------------------------------------------------------------------------------------------
--- The vehicle he is in or on, or nil.
function V.of(s) return s.wh and s.wh.ride and by_id(s.wh.ride.v) or nil end
--- Who is aboard, as soldiers.
function V.aboard(v)
  local out = {}
  for _, id in ipairs(v.wh.riders) do out[#out + 1] = A.by_id(id) end
  return out
end
--- How many more it has room for.
function V.room(v)
  local def = V.unit(v)
  return max(0, (def.mount and 1 or (def.seats or 0) + (def.crew and def.crew.n or 0)) - #v.wh.riders)
end
--- The vehicle that somebody of a group is in, or nil.
function V.riding(g)
  if g.kind == "vehicle" then return nil end
  for _, id in ipairs(g.members) do
    local s = A.by_id(id)
    local v = s and V.of(s)
    if v then return v end
  end
end

-- Where a rider on top sits, across and forward on the map's scale.
local function seat(def, i)
  local k, deck = def.scale, def.deck
  if def.mount then return 0, 0 end
  if def.crew then return def.crew[i][1] * k, def.crew[i][2] * k end
  local col, row = (i - 1) % deck.cols, floor((i - 1) / deck.cols)
  return (col - (deck.cols - 1) / 2) * deck.wide * k, (deck.from - row * deck.gap) * k
end

--- He is aboard from now on. False when it is full or can't take him.
function V.board(v, s)
  if not s or A.mounted(s) or not ours(v) or v.wh.disabled or V.room(v) == 0 or not A.fit(s) or s.wh.ride then return false end
  local def, used = V.unit(v), {}
  for _, r in ipairs(V.aboard(v)) do used[r.wh.ride.seat] = true end
  local i = 1
  while used[i] do i = i + 1 end
  v.wh.riders[#v.wh.riders + 1] = s.id
  s.wh.ride, s.wh.post = { v = v.id, seat = i, health = s.health }, nil
  QM.AI.clear(s)
  if def.deck or def.crew or def.mount then
    s.state, s.pinned, s.onFire = "idle", 0, 0
  else
    -- Parked as the game parks a crewman. Nobody sees, counts, shoots or draws him.
    s.x, s.y, s.targetx, s.targety, s.dead, s.health = 10000, 10000, 10000, 10000, 1, 0
  end
  return true
end

local function off(v, s)
  local ride = s.wh.ride
  for i, id in ipairs(v.wh.riders) do if id == s.id then table.remove(v.wh.riders, i) break end end
  s.wh.ride = nil
  if s.dead == 1 and s.x == 10000 then s.dead, s.health = 0, ride.health end
end
-- A free spot beside it, first behind and then further round.
local function beside(v, i)
  local def = V.unit(v)
  local x, y
  for try = 0, 5 do
    local k = i + try * 3
    local turn = (k % 2 == 0 and 1 or -1) * (0.2 + floor(k / 2) % 5 * 0.36)
    local a, d = v.rotation - pi / 2 + turn, def.r / sqrt((cos(turn) / 2.4) ^ 2 + (sin(turn) / 1.6) ^ 2) + 20 + floor(k / 10) * 34
    x, y = v.x + cos(a) * d, v.y + sin(a) * d
    x, y = max(30, min(player.endLine + 200, x)), max(24, min(QM.Camera.height() - 24, y))
    if not QM.Obstacles.at(x, y)[1] and not QM.Map.in_building(x, y) then break end
  end
  return x, y
end
--- Lets them out: all of them, or those in the list. wound(s) gives what it costs each of them.
function V.out(v, list, wound)
  local crew = V.unit(v).crew
  local n = 0
  for i, s in ipairs(list or V.aboard(v)) do
    if s.wh.ride and not (crew and s.wh.ride.seat <= crew.n and not wound and not list) then
      local x, y = beside(v, i)
      off(v, s)
      if s.dead == 0 then
        s.x, s.y, s.targetx, s.targety, s.rotation = x, y, x, y, v.rotation
        s.state, s.aim, s.pinned, s.stateTimer, s.actionTimer, s.moving = "idle", 0, 0, 0, 0.3 + i * 0.1, 0
        s.wh.post = { x = x, y = y, a = v.rotation + pi / 2 }
        n = n + 1
        if wound then A.hurt(s, wound(s), { kind = "wreck", paced = true }) end
      end
      local g = G.of(s)
      if g then g.order, g.march, g.halves = nil, nil, nil end
    end
  end
  if n > 0 then hear("paxDrop", v) end
  return n
end

--- Everybody of a group gets out of whatever they are in.
function V.unload(g)
  local by = {}
  for _, id in ipairs(g.members) do
    local s = A.by_id(id)
    local v = s and V.of(s)
    if v then
      by[v] = by[v] or {}
      table.insert(by[v], s)
    end
  end
  for v, list in pairs(by) do V.out(v, list) end
end

--- A group goes to a vehicle and gets in. Those there is no room for stay behind as a group of their own. False: it can't.
function V.load(v, g)
  local men, room = G.men(g), V.room(v)
  if not ours(v) or v.wh.disabled or v.faction ~= g.side or room == 0 or #men == 0 or g.kind == "vehicle" or A.mounted(men[1]) then return false end
  if #men > room then G.split(g, #men - room) end
  if not G.order(g, { x = v.x, y = v.y, run = true }) then return false end
  g.order.board = v.id
  return true
end
W.every(0.5, function()
  for _, g in ipairs(G.all()) do
    local o = g.order
    local v = o and o.board and by_id(o.board)
    if o and o.board then
      local men = G.men(g)
      if not v or not ours(v) or v.wh.disabled or V.room(v) == 0 or #men == 0 then g.order = nil
      else
        for i, s in ipairs(men) do
          if edge(v, s.x, s.y) < BOARD and s.pinned == 0 then V.board(v, s)
          else
            local x, y = beside(v, i)
            s.wh.post = { x = x, y = y, slot = i }
          end
        end
        g.dealt = #G.men(g)
        if g.dealt == 0 then g.order = nil end
      end
    end
  end
end, OWNER)

-- Whoever dies or goes down up there falls off.
local function fell(s)
  local v = V.of(s)
  if not v then return end
  local x, y = beside(v, s.wh.ride.seat)
  off(v, s)
  s.x, s.y, s.targetx, s.targety = x, y, x, y
  if V.unit(v).mount and not V.unit(v).fights_on then v.wh.bolted = true end
end
W.on("soldier_down", fell, OWNER)
W.on("soldier_dead", fell, OWNER)

-- Armour. ---------------------------------------------------------------------------------------------------------------
-- Which armour a hit meets. Without anybody who fired it goes by where it went off, and in front if that is under it.
local function side_hit(v, source)
  local x, y = source.x, source.y
  if source.by and source.by.x and source.by.x < 9999 then x, y = source.by.x, source.by.y end
  return x and QM.Damage.side(v, x, y) == "rear" and "rear" or "front"
end

local function sparks(v, source, big, through)
  local def = V.unit(v)
  local x, y = source.x or v.x, source.y or v.y
  local by = source.by
  if by and by.x and by.x < 9999 then
    local d = max(1, apart(by, v))
    x, y = v.x + (by.x - v.x) / d * def.r * 0.8, v.y + (by.y - v.y) / d * def.r * 0.8
  end
  local a = atan2(y - v.y, x - v.x) - pi / 2
  if source.sparked and not big then return end
  for _ = 1, big and 7 or 3 do puff("muzzleSpark", x, y, a + (love.math.random() - 0.5) * 2, true) end
  if through then
    puff(big and "bigArmorHit" or "armorHit", x, y, a, true)
    if big then hear("bigArmorHitSound", v) else hear("metalHit" .. randNbr(6), v) end
  elseif big then
    hear("glancingBlow", v)
    floatyText(v, "It bounces off")
  else hear("metalHit" .. randNbr(6), v, 1.3) end
end

local wreck
local function disable(v, over)
  local wh = v.wh
  wh.disabled, wh.attack, v.health = true, nil, v.maxHealth * HULK - over
  v.driver, v.gunner, v.immobilized, v.currentSpeed, v.moving = 0, 0, 1, 0, 0
  wh.post, wh.there = { x = v.x, y = v.y }, true
  QM.AI.hold(v)
  V.out(v, nil, function() return randNbr(20) end)
  hear("tankDamage" .. randNbr(5), v)
  floatyText(v, "Disabled")
end

--- Hits a vehicle. source as for W.army.hurt, x and y for where it went off, and direct for a round that struck it: other
--- blasts don't reach what flies. paced: it costs what it says. Gives what it cost.
function V.hurt(v, amount, source)
  if not ours(v) or amount <= 0 then return 0 end
  local def, wh = V.unit(v), v.wh
  if wh.spared and source.by and source.by.faction == wh.spared then return 0 end       -- a side that wants to have it whole
  if def.flies and (source.kind == "melee" or source.kind == "mine" or source.kind == "fire" or source.kind == "blast" and not source.direct) then return 0 end
  source.side = side_hit(v, source)
  local share = A.through(max(0, wh.armour[source.side] - (wh.eaten or 0)), source)
  if wh.blessed and amount * share >= 10 then
    wh.blessed = nil
    floatyText(v, "The machine spirit holds")
    hear("glancingBlow", v)
    return 0
  end
  sparks(v, source, amount >= 60, share == 1)
  amount = amount * share * (source.paced and 1 or A.PACE.vehicle)
  if v.faction == "axis" then v.flagged = max(v.flagged, 10) end
  v.health = v.health - amount
  if wh.disabled then
    if v.health <= 0 then wreck(v, source) end
  elseif v.health <= 0 then
    if def.fragile or def.mount or -v.health >= v.maxHealth * HULK then wreck(v, source) else disable(v, -v.health) end
  else
    if #wh.riders > 0 and not def.mount and not def.crew and amount >= v.maxHealth * HARD then V.out(v) end
    if def.panics and not wh.panicked and v.health < v.maxHealth * 0.35 then
      wh.panicked, wh.panic = true, now() + 8
      floatyText(v, "The Grot panics!")
    end
  end
  return amount
end

--- Gives it health back, and its armour what acid took. One that is disabled runs again at half its health.
function V.repair(v, amount)
  if not ours(v) then return false end
  v.health, v.wh.eaten = min(v.maxHealth, v.health + amount), nil
  if v.wh.disabled and v.health >= v.maxHealth * RUNS then V.restart(v) end
  return true
end
--- Gets a disabled one going again.
function V.restart(v)
  if not ours(v) or not v.wh.disabled then return false end
  v.wh.disabled = nil
  v.driver, v.gunner, v.immobilized, v.health = 1, 1, 0, max(v.health, v.maxHealth * HULK)
  floatyText(v, "It runs again")
  hear("truckRev1", v)
  return true
end
--- The next hit that would hurt it does nothing.
function V.bless(v) v.wh.blessed = true end

--- Takes it off the field with everybody aboard. Nothing is destroyed.
function V.leave(v)
  for i, o in ipairs(player.deployedVehicles) do if o == v then table.remove(player.deployedVehicles, i) break end end
  local g = G.of(v)
  if g then G.leave(v) end
end

-- Wrecks: a picture on the ground with cover round it. Kept in W.state.vehicles.wrecks, because a save knows pictures by name only.
local function wreck_picture(w)
  local look = W.looks.vehicle(w.army, w.id, w.origin).images._husk
  QM.Sprites.setScale(look, defs[w.id].scale)
  local key = "wh_wreck_" .. w.id .. "_" .. (w.origin or "plain")
  QM.Map.image_name(look, key)
  return look, key
end
local function lay(v, x, y)
  local def, wh = V.unit(v), v.wh
  local w = { id = def.id, army = def.army, origin = wh.origin, x = x, y = y, r = def.r }
  local image, key = wreck_picture(w)
  local on_ground = QM.Map.place("decal", x, y, {
    image = image, image_key = key, size = 10, rotation = math.deg(v.rotation), id = W.id("wreck"),
    cover = { shape = "circle", value = 55, radius = def.r + 34 },
  })
  on_ground.name = "sherman_husk"                -- a wreck to whoever looks for one, and drawn as one without the mod
  QM.Sprites.setScale(image, def.scale)          -- QuarterMaster has just given it the size of the game's decal
  QM.Obstacles.add({ x = x, y = y, r = def.r * 0.8, tag = "wreck" }, OWNER)
  table.insert(state().wrecks, w)
end

--- The nearest wreck of a vehicle of ours to a spot: { id, army, origin, x, y, r }.
function V.wreck_near(x, y, reach)
  local best
  for _, w in ipairs(state().wrecks) do
    local d = sqrt((w.x - x) ^ 2 + (w.y - y) ^ 2)
    if d <= reach then best, reach = w, d end
  end
  return best
end
--- Takes a wreck off the field.
function V.clear_wreck(w)
  for i, other in ipairs(state().wrecks) do if other == w then table.remove(state().wrecks, i) break end end
  for _, o in ipairs(QM.Map.objects({ placed = W.id("wreck") })) do
    if abs(o.entry.x - w.x) < 3 and abs(o.entry.y - w.y) < 3 then QM.Map.remove(o.entry) break end
  end
  QM.Obstacles.clear(OWNER)
  for _, other in ipairs(state().wrecks) do QM.Obstacles.add({ x = other.x, y = other.y, r = other.r * 0.8, tag = "wreck" }, OWNER) end
end

-- CUSTOM: QM.Events.combat is QuarterMaster's own. It names the killer in vehicle_destroyed, which the game's code can't for ours.
local function killed(source, fn)
  local C = QM.Events.combat
  C.watch(C.newCause(source.by, source.weapon or source.kind), nil, fn)
end
function wreck(v, source)
  local def, at, turn = V.unit(v), { x = v.x, y = v.y }, v.rotation
  if v.wh.wrecked then return end
  v.wh.wrecked, v.wh.post = true, { x = at.x, y = at.y }
  V.out(v, nil, def.mount and function() return randNbr(20) end or function() return randNbr(90) end)
  if source.by and source.by.wh and source.by ~= v then source.by.wh.kills = (source.by.wh.kills or 0) + 1 end
  if def.mount then
    for _ = 1, 6 do spawnBlood({ x = at.x, y = at.y, rotation = turn, faction = v.faction }) end
    killed(source, function() v.x, v.y, v.dead, v.health = 10000, 10000, 1, 0 end)
    return
  end
  local before = #player.deco
  v.qmArt = art(v)
  killed(source, function() _G[v.tag .. "Explo"](v, at) end)
  -- The game turns the wreck any way it likes and gives no cover.
  for i = #player.deco, before + 1, -1 do if player.deco[i].name:sub(-5) == "_husk" then table.remove(player.deco, i) end end
  v.rotation = turn
  lay(v, at.x, at.y)
  if def.fuel then
    createExplosion(W.id("fuel_tanks"), at.x, at.y)
    for i = 1, 6 do QM.Fire.start(at.x + cos(i) * 70, at.y + sin(i) * 60, { size = 6, time = 25 }) end
  end
end

-- What others do to it. -------------------------------------------------------------------------------------------------
local function weapon_id(tag) return tag and (tag:match("^" .. MOD .. ":(.+)$") or tag:match("^wh_(.+)$")) end

-- Runs a function of the game's that shan't see some of the vehicles. Gives those.
local function without(which, fn, ...)
  local all, rest, hidden = player.deployedVehicles, {}, {}
  for _, v in ipairs(all) do table.insert(which(v) and hidden or rest, v) end
  player.deployedVehicles = rest
  local ok, err = pcall(fn, ...)
  player.deployedVehicles = all
  if not ok then error(err, 0) end
  return hidden
end

local function wrap_traps()
  -- Tank traps hold a vehicle for a minute, but none that flies, climbs over them or flattens them.
  local traps, mines = obstacleCheck, mineCheck
  function _G.obstacleCheck() without(function(v) return ours(v) and (V.unit(v).flies or V.unit(v).walks or V.unit(v).crushes) end, traps) end
  function _G.mineCheck() without(function(v) return ours(v) and V.unit(v).flies end, mines) end
end

-- What a hit does is worked out as soon as the game is done with it: a wreck in the middle would set off more under its hands.
local function hit(v, amount, source) W.after(0, function() V.hurt(v, amount, source) end, OWNER) end
-- The game's own hit does nothing to one of ours but its sound and sparks. Our blasts are measured below.
QM.Damage.on_vehicle(function(v, amount, source)
  if not ours(v) then return end
  local gun = source.by and source.by.weapon
  if source.kind == "blast" then
    if not weapon_id(source.explosion.tag) then hit(v, amount, source) end
  elseif not chance(V.unit(v).dodge or 0) then
    source.sparked = true
    hit(v, roll(type(gun) == "table" and tonumber(gun.damage) or 50), source)
  end
  return false
end, OWNER)
-- CUSTOM: a blast counts from the side of the hull. QM checked: on_vehicle isn't asked for one that is too far from the middle of
-- a long vehicle, though it goes off against its side. A helper could be: `length` and `width` in [vehicles], for blasts to go by.
QM.Events.on("explosion", function(tag, x, y)
  local e, id = player.explosions[#player.explosions], weapon_id(tag)
  if not id or not e or e.tag ~= tag or e.x ~= x or e.y ~= y then return end
  local by = type(e.dad) == "table" and e.dad.wh and e.dad or nil
  for _, v in ipairs(player.deployedVehicles) do
    if ours(v) and v ~= e.dad then
      local far = edge(v, x, y)
      hit(v, far < e.atRadius and roll(e.atDamage) or far < e.fragRadius and roll(e.fragDamage) / 2 or 0,
        { kind = "blast", by = by, weapon = tag, pen = W.shots.penetration[id], x = x, y = y, direct = far < e.atRadius and e.atRadius < 50 })
    end
  end
end, OWNER)

-- Half of what is shot at somebody on an open deck hits the side of the vehicle in its place.
QM.Damage.on(function(s, amount, source)
  local v = V.of(s)
  if not v or V.unit(v).mount or source.kind == "wreck" then return end
  if source.kind == "blast" then return amount / 2 end
  if (source.kind == "shot" or source.kind == "vehicle_gun") and chance(0.5) then
    V.hurt(v, amount, source)
    return 0
  end
end, OWNER)

-- Guns. -----------------------------------------------------------------------------------------------------------------
-- CUSTOM: our own guns on QuarterMaster's turrets, which turn, carry the picture and say where the muzzle is.
-- QM checked: a turret's `gun` has no shortest range, doesn't choose between soldiers and vehicles, and what it does to a soldier has
-- no weapon's name for armour to go by. A helper could be: `min_range`, `prefers` and `weapon = "<tag>"` on a turret's gun.
local function row(gun) return W.weapons[gun.weapon] or {} end
local function number(x, which) return type(x) == "table" and (x[which] or x[1]) or type(x) == "number" and x or nil end
-- From where to where a gun reaches.
local function reach(gun)
  local arm, w = ARMS[gun.weapon], row(gun)
  if arm.shell then return number(w.range, "min") or 900, 1e5 end
  return 0, (arm.range or number(w.range, "max") or 100) * W.conditions.reach(gun.weapon)
end
local function damage_of(gun)
  local arm, w = ARMS[gun.weapon], row(gun)
  local d = arm.damage or w.damage
  if type(d) == "table" then return d.min + love.math.random() * (d.max - d.min) end
  return roll(d)
end

local function standing(e)
  return e.dead == 0 and e.x < 9999 and (e.weapon and A.fit(e) or not e.weapon and e.health > 0 and not (e.wh and e.wh.disabled))
end
local function sees(v, e) return (e.weapon and los2 or los3)(v, e) end
local function night() return player.bcModNight == 1 and 0.5 or 1 end

-- Whether somebody on its side can see him, for a gun that shoots over everything.
local function reported(side, e)
  if side == "allied" then return e.flagged > 0 end
  local seen = false
  A.near(e.x, e.y, 700, function() seen = true return true end, side)
  return seen
end

-- Whether its own people are too close to somebody for a shell that bursts so wide.
local function own_near(side, e, wide)
  local found = false
  A.near(e.x, e.y, wide, function() found = true return true end, side)
  for _, v in ipairs(player.deployedVehicles) do if v.faction == side and v.dead == 0 and apart(v, e) < wide + 60 then found = true end end
  return found
end

local function in_arc(v, gun, e)
  if not gun.arc then return true end
  local x, y = v.x, v.y
  if gun.at then x, y = on_hull(v, gun.at[1] * V.unit(v).scale, gun.at[2] * V.unit(v).scale) end
  return abs(turned(bearing(x, y, e) - v.rotation + (gun.back and pi or 0))) <= rad(gun.arc)
end

-- The one a gun shoots at: whom it was told to attack, else the nearest it can see, with those it is made for first.
local function choose(v, gun)
  local arm = ARMS[gun.weapon]
  local least, far = reach(gun)
  if arm.melee then far = 42 elseif not arm.shell then far = min(far * 1.3, max(far, v.detectRange * night())) end
  local told = v.wh.attack and (A.by_id(v.wh.attack) or by_id(v.wh.attack))
  local list = {}
  local function add(e, _, machine)
    local d = edge(v, e.x, e.y)
    if (arm.melee or arm.shell) and machine and defs[e.wh and e.wh.unit] and V.unit(e).flies then return end
    if d < least or d > far + (machine and 38 or 0) or not in_arc(v, gun, e) then return end
    local cost = d
    if e == told then cost = -1
    elseif arm.seeks == "vehicles" and not machine and (e.wh and e.wh.armour or 0) < 2 or arm.seeks ~= "vehicles" and machine then cost = d + 900 end
    list[#list + 1] = { e, cost }
  end
  if gun.air then
    for _, a in ipairs(W.cards and W.cards.air and W.cards.air() or {}) do if a.side ~= v.faction and not a.down and apart(v, a) < 900 then return a end end
  end
  if arm.shell then for _, e in ipairs(A.all(W.other(v.faction))) do add(e, apart(v, e)) end
  else A.near(v.x, v.y, far + V.unit(v).r * 2.4, add, W.other(v.faction)) end
  for _, e in ipairs(player.deployedVehicles) do
    if e.faction ~= v.faction and (standing(e) or e == told and e.dead == 0) and not (arm.melee and defs[e.wh and e.wh.unit] and V.unit(e).flies) then add(e, apart(v, e), true) end
  end
  table.sort(list, function(a, b) return a[2] < b[2] end)
  for i = 1, min(#list, 6) do
    local e = list[i][1]
    if arm.shell then if reported(v.faction, e) and not own_near(v.faction, e, 170) then return e end
    elseif not (arm.big and own_near(v.faction, e, 85)) and (e.stealth or 0) < 100 and (arm.melee or sees(v, e)) then return e end
  end
end

local function flash(gun, x, y, a, big)
  if W.shots.flashes[gun] ~= nil then return end        -- the shot's own picture has it
  local p = puff("muzzleFlash", x, y, a, true)
  p.xoffset, p.yoffset = _G[p.sprite]:getWidth() / 2, 0
  if not big then return end
  p.scale = 2.4
  for _ = 1, 5 do QM.Particles.spawn("wh_smoke", x + randNbr(24) - 12, y + randNbr(24) - 12) end
end

-- One hit on whatever it is.
local function strike(v, e, amount, source)
  if not e.weapon then return V.hurt(e, amount, source) end
  if source.kind == "vehicle_gun" and savedByCover(e, v) then return 0 end
  spawnBlood(e)
  return A.hurt(e, amount, source)
end

local function shoot(v, gun, st, e, x, y, a)
  local arm = ARMS[gun.weapon]
  local tag, d, big = "wh_" .. (arm.look or gun.weapon), apart(v, e), arm.big
  local source = { kind = "vehicle_gun", by = v, weapon = "wh_" .. gun.weapon, pen = arm.penetration }
  local good, exact = W.conditions.aim(v, e)          -- what the battle's conditions make of his aim
  v.flagged = v.faction == "axis" and max(v.flagged, 12) or v.flagged
  W.emit("vehicle_fired", v, e)
  if arm.shell then
    hear(arm.sound, v)
    flash(tag, x, y, a, true)
    local stray = exact and 0 or (W.vehicles.marked(e) and arm.marked or arm.stray) / good
    local turn, off_ = love.math.random() * 2 * pi, sqrt(love.math.random()) * stray
    local tx, ty = e.x + cos(turn) * off_, e.y + sin(turn) * off_
    W.after(arm.shell - 1, function() hear("incomingNebel", { x = tx, y = ty }) end)
    W.after(arm.shell, function() createExplosion(W.id(gun.weapon), tx, ty, v) end, OWNER)
    return
  end
  if arm.flame then
    if (st.heard or 0) < now() then
      st.heard = now() + 0.9
      hear("flamerSound" .. randNbr(3), v)
    end
    QM.Fire.spray({ x = x, y = y, rotation = a, faction = v.faction, by = v }, { range = 215, cone = 14, width = 10, chance = 45, friendly = false, flash = false })
    W.shots.shot(tag, x, y, e, true)
    if not e.weapon then V.hurt(e, 14, { kind = "fire", by = v, pen = 1 }) end
    if chance(0.35) then QM.Fire.start(e.x + randNbr(50) - 25, e.y + randNbr(50) - 25, { size = 4, time = 7 }) end
    -- Everybody in the same house, and mines on the way.
    local house = e.weapon and insideBuilding2(e.x, e.y)
    if house and house > 0 then
      A.near(e.x, e.y, 220, function(o) if insideBuilding2(o.x, o.y) == house and chance(0.25) then QM.Fire.light(o, v) end end, W.other(v.faction))
    end
    local dx, dy = (e.x - x) / max(d, 1), (e.y - y) / max(d, 1)
    for i = #player.mineField, 1, -1 do
      local m = player.mineField[i]
      local along = m and (m.x - x) * dx + (m.y - y) * dy or 0             -- one that goes off takes others along
      if along > 0 and along < 215 and abs((m.x - x) * dy - (m.y - y) * dx) < 45 then
        table.remove(player.mineField, i)
        createExplosion(m.explo, m.x, m.y)
      end
    end
    return
  end
  hear(arm.sound, v)
  flash(tag, x, y, a, big)
  if arm.casing then puff(arm.casing, v.x, v.y).velocity = 170 end
  if arm.fires then
    local o = QM.Ordnance.byId[W.id(arm.fires)]
    local k = arm.stray / good * min(1.5, d / select(2, reach(gun)))
    local tx, ty = e.x + (love.math.random() - 0.5) * 2 * k, e.y + (love.math.random() - 0.5) * 2 * k
    -- It goes off at the near side of a hull, not in its middle.
    if not e.weapon and defs[e.wh and e.wh.unit] then tx, ty = tx - (e.x - x) / d * V.unit(e).r * 0.5, ty - (e.y - y) / d * V.unit(e).r * 0.5 end
    local round = QM.Ordnance.launchFlat({ x = x, y = y, rotation = a, faction = v.faction, xp = 100, health = 100, dead = 0, qmFiredIn = true }, o, tx, ty, e)
    round.qmBy = v
    return
  end
  local _, far = reach(gun)
  for _ = 1, arm.pellets or 1 do
    local p = arm.aim / 100 * good * (d > far and 0.4 or d < far / 2 and 1.4 or 1) * (e.weapon and 1 or 1.6)
    local hit = chance(p)
    W.shots.shot(tag, x, y, e, hit)
    if e.dead == nil then                           -- something in the air
      if hit and chance(0.35) then W.cards.hit(e, 1) end
    elseif hit then
      if e.weapon or not chance(V.unit(e) and V.unit(e).dodge or 0) then strike(v, e, damage_of(gun), source) end
    elseif e.weapon then moraleHit(e, 1) end
  end
end

-- Something with a blade, a claw or teeth.
local function swing(v, gun, e)
  local arm = ARMS[gun.weapon]
  hear(arm.sound, v)
  strike(v, e, damage_of(gun), { kind = "melee", by = v, weapon = "wh_" .. gun.weapon, pen = arm.penetration })
  for _ = 1, 4 do puff("muzzleSpark", e.x, e.y, bearing(v.x, v.y, e) + (love.math.random() - 0.5), true) end
  if arm.knocks and e.weapon and A.fit(e) then
    local d = max(1, apart(v, e))
    e.x, e.y = e.x + (e.x - v.x) / d * 22, e.y + (e.y - v.y) / d * 22
    e.targetx, e.targety, e.state, e.stateTimer, e.actionTimer, e.aim = e.x, e.y, "pinned", 1.2, 1.4, 0
  end
  if arm.once then
    v.wh.spent = true
    QM.Particles.spawn("wh_smoke", e.x, e.y)
  end
end

local function work_guns(v, m, dt)
  local wh, def = v.wh, V.unit(v)
  local group = G.of(v)
  local silent = wh.disabled or (wh.jammed or 0) > now() or (wh.stalled or 0) > now() or wh.panic and wh.panic > now() or group and group.fire == "hold"
  local where                                             -- the turrets as they stand, asked for once
  for i, gun in ipairs(guns_of(v)) do
    local arm, st = ARMS[gun.weapon], m.guns[i]
    if not st then
      st = { wait = 0, left = 0, look = i * 0.13, dummy = { faction = W.other(v.faction) } }
      m.guns[i] = st
    end
    st.look, st.wait = st.look - dt, st.wait - dt * (wh.rate or 1)
    if st.look <= 0 then
      st.look = arm.melee and 0.12 or 0.5
      st.target = not silent and not (arm.once and wh.spent) and not (gun.still and v.moving == 1) and choose(v, gun) or nil
    end
    local e = st.target
    if e and (silent or e.dead and not standing(e) and e.id ~= wh.attack or e.down) then e, st.target = nil, nil end
    local k = def.scale
    local x, y, a = 0, 0, 0
    if gun.turret then
      where = where or QM.Vehicles.turrets(v)
      for _, t in ipairs(where) do if t.id == "gun" .. i then x, y, a = t.x, t.y, t.angle end end
      -- Without anybody to shoot at it gets a spot straight ahead, or QuarterMaster turns it to somebody the crew can't see.
      local spot = e and e.dead and e or st.dummy
      if spot == st.dummy then
        if e then spot.x, spot.y = e.x, e.y else spot.x, spot.y = on_hull(v, gun.at[1] * k, gun.at[2] * k + 400) end
      end
      if st.told ~= spot then QM.Vehicles.aim(v, "gun" .. i, spot) st.told = spot end
    elseif e then
      x, y = on_hull(v, (gun.at or { 0, 0 })[1] * k, (gun.at or { 0, 0 })[2] * k)
      a = bearing(x, y, e)
    end
    if e and st.wait <= 0 then
      if arm.melee then
        st.wait = arm.reload
        swing(v, gun, e)
      elseif abs(turned(bearing(x, y, e) - a)) < rad(6) then
        local burst = gun.burst or arm.burst or { 1, 1 }
        if st.left <= 0 then st.left = love.math.random(burst[1], burst[2]) end
        local muzzles = gun.muzzles or { gun.muzzle or { 0, 0 } }
        st.shots = (st.shots or 0) + 1
        local mz = muzzles[st.shots % #muzzles + 1]
        local c, s = cos(a), sin(a)
        shoot(v, gun, st, e, x + (mz[1] * c - mz[2] * s) * k, y + (mz[1] * s + mz[2] * c) * k, a)
        st.left = st.left - 1
        st.wait = st.left > 0 and (gun.every or arm.every) or arm.reload * (0.85 + love.math.random() * 0.3)
      end
    end
    if e and not arm.melee and i == 1 then m.main = e elseif i == 1 then m.main = nil end
  end
end

-- What its crew sees, and for a scout's what everybody on its side knows from then on.
local function look_round(v, m)
  -- At most six at a time, and next time it goes on with the others.
  local left, i, from, def = 6, 0, m.seen or 0, V.unit(v)
  m.seen = 0
  local function spot(e)
    i = i + 1
    if i > from and left > 0 and (e.flagged < 2 or def.marks and (e.wh and e.wh.marked or 0) < now() + 4) and sees(v, e) then
      left = left - 1
      if left == 0 then m.seen = i end
      if v.faction == "allied" then e.flagged = max(e.flagged, 6) end
      if def.marks and e.wh then e.wh.marked = now() + 8 end
    end
  end
  m.look = 0.7
  A.near(v.x, v.y, v.detectRange * night(), spot, W.other(v.faction))
  for _, e in ipairs(player.deployedVehicles) do if e.faction ~= v.faction and standing(e) and apart(v, e) < v.detectRange * night() then spot(e) end end
end
--- Whether a scout has marked him: artillery lands closer.
function V.marked(e) return e.wh ~= nil and (e.wh.marked or 0) > now() end

-- Driving. --------------------------------------------------------------------------------------------------------------
-- CUSTOM: ours turn round instead of backing up, and in a curve. QM checked: QM.AI.move leaves the turning to the game.
-- A helper could be: `turns = true` on a vehicle.
local function steer(v, dt, speed, tx, ty)
  local m, want = memory(v), bearing(v.x, v.y, { x = tx, y = ty })
  if V.unit(v).wobbles then want = want + sin(now() * 2.3 + v.id % 7) * 0.22 end
  local diff = turned(want - v.rotation)
  local step = v.pivotSpeed * dt
  v.rotation = turned(v.rotation + max(-step, min(step, diff)))
  v.intendedRotation, v.moving = v.rotation, 1
  local go = abs(diff) < 1.2 and cos(diff) ^ 2 or 0
  local fx, fy = ahead(v)
  v.x, v.y = v.x + fx * speed * go * dt, v.y + fy * speed * go * dt
  m.turning = go < 0.1
end

local function wrap_driving()
  local turn = handleRotation
  function _G.handleRotation(v, dt, speed, tx, ty, reverse)
    if ours(v) then
      tx, ty = tx or v.targetx, ty or v.targety
      local x, y, z = W.decks.toward(v, tx, ty, true)
      if x == false then v.currentSpeed = 0 return end
      return steer(v, dt, speed, x or y or tx, x and y or z or ty)
    end
    return turn(v, dt, speed, tx, ty, reverse)
  end
  -- What flies goes straight over houses, and mud doesn't slow that, a walker or whatever is made for rough ground.
  local Traffic = require("includes/vehicleTraffic")
  local auto = Traffic.auto
  -- In a ship two that meet in a corridor drive past each other, or both would stand there for good.
  function Traffic.auto(v) return not (ours(v) and (V.unit(v).flies or v.wh.bolted or W.decks.on())) and auto(v) end
  local mud = slowedDown
  function _G.slowedDown(v)
    if v and v.wh and defs[v.wh.unit] and (V.unit(v).flies or V.unit(v).walks or V.unit(v).rough) then return false end
    return mud(v)
  end
end

local function on_map(x, y) return max(40, min(player.endLine + 160, x)), max(50, min(QM.Camera.height() - 50, y)) end
local function stay(v)
  v.wh.there = true
  QM.AI.hold(v)
end
local function drive(v, x, y)
  local d = max(1, sqrt((x - v.x) ^ 2 + (y - v.y) ^ 2))
  local tx, ty = x + (x - v.x) / d * STOPS, y + (y - v.y) / d * STOPS
  local o = QM.AI.order(v)
  v.wh.there = nil
  if not (o and o.move) or (o.move.x - tx) ^ 2 + (o.move.y - ty) ^ 2 > 40 ^ 2 then QM.AI.move(v, tx, ty, true) end
end

-- Whether its first gun is sure of him from where it stands.
local function near_enough(v, e)
  local gun = guns_of(v)[1]
  if ARMS[gun.weapon].melee then return edge(v, e.x, e.y) < (e.weapon and 32 or 65) end
  return apart(v, e) < min(900, select(2, reach(gun)) * 0.85) and sees(v, e)
end

local function go(v, g)
  local wh, def, o = v.wh, V.unit(v), g.order
  if wh.disabled then return end
  if wh.bolted or wh.panic then
    -- A horse without its rider, or a Grot who has had enough: back to where they came from.
    if wh.panic and wh.panic < now() then
      wh.panic, wh.post = nil, { x = v.x, y = v.y }
      return stay(v)
    end
    local home = v.faction == "allied" and 40 or player.endLine + 150
    if wh.bolted and abs(v.x - home) < 120 then return V.leave(v) end
    return drive(v, wh.bolted and home or v.x + (v.faction == "allied" and -400 or 400), v.y)
  end
  local p, foe = wh.post, wh.attack and (A.by_id(wh.attack) or by_id(wh.attack))
  if wh.attack and not (foe and foe.dead == 0 and foe.health > (foe.weapon and 10 or 0)) then
    foe, wh.attack, wh.post = nil, nil, { x = v.x, y = v.y }
    p = wh.post
  end
  -- One who fights hand to hand and has nothing else to do goes for whoever comes near.
  if not foe and def.charges and (wh.there or wh.chases) then
    local near, best
    A.near(v.x, v.y, 320, function(e, d) if not best or d < best then near, best = e, d end end, W.other(v.faction))
    foe = near and sees(v, near) and near or nil
    if wh.chases and not foe then p.x, p.y = v.x, v.y end
    wh.chases = foe and true or nil
  end
  if foe then
    if not near_enough(v, foe) then return drive(v, on_map(foe.x, foe.y)) end
    if not wh.there then stay(v) end
    p.x, p.y, p.look = v.x, v.y, bearing(v.x, v.y, foe)
    return
  end
  p.look = nil
  local d = sqrt((p.x - v.x) ^ 2 + (p.y - v.y) ^ 2)
  if d > (wh.there and 100 or 42) then return drive(v, p.x, p.y) end
  if wh.there then return end
  if def.unruly and not wh.wild and chance(def.unruly) then
    wh.wild = true
    local fx, fy = ahead(v)
    local on = 150 + randNbr(170)
    p.x, p.y = on_map(v.x + fx * on, v.y + fy * on)
    floatyText(v, "It doesn't stop")
    return
  end
  stay(v)
  if o and o.delivers then
    V.out(v)
    o.delivers = nil
    wh.bolted = true                 -- it has done what it came for
  end
end

W.control("vehicle", {
  order = function(g)
    local o, men = g.order, G.men(g)
    local x, y = on_map(o.x, o.y)
    local cx, cy = G.centre(g, men)
    if not cx then return false end
    local a = o.angle and rad(o.angle)
    local way = a or atan2(y - cy, x - cx)
    for i, v in ipairs(men) do
      local side = (i % 2 == 0 and 1 or -1) * floor(i / 2) * (V.unit(v).r * 2 + 36)
      local px, py = on_map(x - sin(way) * side, y + cos(way) * side)
      v.wh.post, v.wh.attack, v.wh.wild, v.wh.chases = { x = px, y = py, a = a and a - pi / 2 }, o.attack, nil, nil
      if not o.attack and sqrt((px - v.x) ^ 2 + (py - v.y) ^ 2) > 42 then v.wh.there = nil end
    end
  end,
  stop = function(g)
    g.order = nil
    for _, v in ipairs(G.men(g)) do
      v.wh.post, v.wh.attack = { x = v.x, y = v.y }, nil
      stay(v)
    end
  end,
  tick = function(g, _, men) for _, v in ipairs(men) do go(v, g) end end,
  joins = function() return false end,
  leader_dead = function(_, men) return men[1] end,
  count_text = function(g)
    local n, full, down, all = 0, 0, 0, 0
    for _, v in ipairs(G.men(g)) do
      local def = V.unit(v)
      if not def.mount then n, full = n + #v.wh.riders, full + (def.seats or 0) end
      down, all = down + (v.wh.disabled and 1 or 0), all + 1
    end
    if down > 0 then return down == all and "Disabled" or down .. " disabled", true end
    if full > 0 then return n .. "/" .. full .. " in" end
  end,
})

-- What it does to whoever is in its way. ----------------------------------------------------------------------------------
local FLAT = { sandBags = true, barrelWall = true, barricade = true, entanglement = true, crate = true, hayBale = true, obstacle = true, dragonTooth = true }
local run_over = setmetatable({}, { __mode = "k" })
local function crush(v, def)
  local fx, fy = ahead(v)
  local x, y = v.x + fx * def.r * 1.8, v.y + fy * def.r * 1.8
  A.near(x, y, 60 * def.scale + 8, function(e)
    if (run_over[e] or 0) < now() then
      run_over[e] = now() + 1.5
      hear("cqcHit" .. randNbr(5), e)
      spawnBlood(e)
      A.hurt(e, 160, { kind = "rolla", by = v, pen = 3, paced = true })
      e.wh.marks = e.wh.marks or {}
      e.wh.marks.run_over = true
    end
  end, W.other(v.faction))
  for _, e in ipairs(player.deployedVehicles) do
    if e.faction ~= v.faction and e.dead == 0 and (run_over[e] or 0) < now() and sqrt((e.x - x) ^ 2 + (e.y - y) ^ 2) < 70 then
      run_over[e] = now() + 1.5
      V.hurt(e, 120, { kind = "rolla", by = v, pen = 3 })
    end
  end
  for _, o in ipairs(QM.Map.objects({ near = { x, y, 60 }, list = "placeables" })) do
    if FLAT[o.entry.name] or (o.entry.name or ""):match("^crate") or (o.entry.name or ""):match("^barrelWall") then
      QM.Map.remove(o.entry)
      for _ = 1, 8 do puff("metalChunk", x, y) end
      hear("crateDestroyed", v)
    end
  end
end

-- The one big bomb of something that flies: on a vehicle, or on three people close together.
local function bomb(v)
  local n = 0
  A.near(v.x, v.y, 75, function() n = n + 1 end, W.other(v.faction))
  for _, e in ipairs(player.deployedVehicles) do if e.faction ~= v.faction and standing(e) and apart(v, e) < 60 then n = n + 3 end end
  if n < 3 then return end
  v.wh.bombed = true
  local x, y = v.x, v.y
  hear("bettyPopSound", v)
  W.after(0.7, function() createExplosion(W.id("big_bomb"), x, y, v) end, OWNER)
end

-- Somebody with a blade at the side of an enemy vehicle uses it.
local function hacked(v)
  A.near(v.x, v.y, V.unit(v).r * 2.4 + 30, function(s)
    if edge(v, s.x, s.y) > 30 then return end
    local blade = W.shots.blade(s)
    local keys, w = QM.Weapons.get(blade), W.weapons[weapon_id(blade)]
    if keys and keys.ranged == false and w and type(w.damage) == "number" and s.pinned == 0 and not s.wh.ride and not s.wh.astride and (run_over[s] or 0) < now() and not (s.targetPointer > 0 and s.vehicleTarget == 0) then
      run_over[s] = now() + 1.6
      s.rotation = bearing(s.x, s.y, v)
      s.state, s.stateTimer, s.actionTimer = "attack2", 0.5, 0.7
      V.hurt(v, roll(w.damage), { kind = "melee", by = s, weapon = blade })
    end
  end, W.other(v.faction))
end

-- CUSTOM: one that wants to go somewhere and hasn't moved for ten seconds is caught between two walls, since the game knows no way round
-- for a vehicle. It is put on the next free ground ahead. QM checked: QM.AI has nothing for it. A helper could be: `QM.AI.free(vehicle)`.
local CAUGHT, NUDGE = 10, 20            -- seconds, and pixels that count as having moved
local function work_free(v)
  local m, wh = memory(v), v.wh
  local goes = not (wh.there or wh.disabled or wh.stalled or wh.attack) and wh.post and not V.unit(v).flies
  if not goes or not m.from or (m.from.x - v.x) ^ 2 + (m.from.y - v.y) ^ 2 > NUDGE ^ 2 then m.from = { x = v.x, y = v.y, at = now() } return end
  if now() - m.from.at < CAUGHT or apart(v, wh.post) < 150 then return end
  m.from.at = now()
  for _, o in ipairs(player.deployedVehicles) do if o ~= v and o.dead ~= 1 and apart(v, o) < 170 then return end end      -- it waits for that one
  local d = apart(v, wh.post)
  for ahead = 80, 400, 80 do
    local x, y = W.missions.free(v.x + (wh.post.x - v.x) / d * ahead, v.y + (wh.post.y - v.y) / d * ahead, V.unit(v).r + 15)
    if (wh.post.x - x) ^ 2 + (wh.post.y - y) ^ 2 < (d - 40) ^ 2 then
      v.x, v.y, m.x, m.y = x, y, x, y
      return
    end
  end
end

W.every(0.25, function()
  for i = #player.deployedVehicles, 1, -1 do
    local v = player.deployedVehicles[i]
    if v and ours(v) then
      work_free(v)
      local def, wh = V.unit(v), v.wh
      v.operationalTimer = 999
      if def.crushes and not wh.disabled and v.currentSpeed > 12 then crush(v, def) end
      if def.bomb and not wh.bombed and not wh.disabled then bomb(v) end
      if not def.flies then hacked(v) end
      if wh.disabled then puff("blackSmoke", v.x + randNbr(30) - 15, v.y + randNbr(30) - 15).scale = 0.8 end
      if wh.spent and (v.faction == "allied" and v.x < 260 or v.faction == "axis" and v.x > player.endLine - 120) then
        wh.spent = nil
        floatyText(v, "A new lance")
      end
      if not G.of(v) and (wh.panic or wh.bolted) then go(v, {}) end
    end
  end
end, OWNER)

-- Two of a side don't stand in each other. Neither the game nor QuarterMaster keeps vehicles apart, so the nearer of two that have come
-- too close make room, and take the place they were sent to along with them.
local ROOM, SHOVE = 1.7, 45             -- times the size of both hulls, and pixels a second
local function moves(v) return not (v.wh.disabled or v.wh.stalled) end
local function make_room(v, dx, dy)
  if not v.wh.there then                 -- one that drives isn't pushed backwards
    local fx, fy = -sin(v.rotation), cos(v.rotation)
    local back = min(0, dx * fx + dy * fy)
    dx, dy = dx - back * fx, dy - back * fy
  end
  if QM.Obstacles.at(v.x + dx, v.y + dy)[1] then return end
  v.x, v.y = on_map(v.x + dx, v.y + dy)
  if v.wh.there and v.wh.post then v.wh.post.x, v.wh.post.y = v.wh.post.x + dx, v.wh.post.y + dy end
end
-- And whoever stands about where one of his own side's vehicles is steps out from under it, to the nearer side.
local function step_aside(v, dt)
  local def = V.unit(v)
  local fx, fy = -sin(v.rotation), cos(v.rotation)
  local long, wide = def.r * (def.walks and 1.1 or 1.9), def.r * (def.walks and 1.1 or 1.2) + 12
  for _, s in ipairs(A.all(v.faction)) do
    if s.moving ~= 1 and s.wh and not s.wh.ride and abs(s.x - v.x) < long + wide and abs(s.y - v.y) < long + wide and not (V.unit(s) or A.unit(s).monster) then
      local along, across = (s.x - v.x) * fx + (s.y - v.y) * fy, (s.y - v.y) * fx - (s.x - v.x) * fy
      if abs(along) < long and abs(across) < wide then
        local step = min(SHOVE * 1.6 * dt, wide - abs(across)) * ((across > 0 or across == 0 and s.id % 2 == 0) and 1 or -1)
        local dx, dy = -fy * step, fx * step
        if not QM.Obstacles.at(s.x + dx, s.y + dy)[1] then
          s.x, s.y, s.targetx, s.targety = s.x + dx, s.y + dy, (s.targetx or s.x) + dx, (s.targety or s.y) + dy
          if s.wh.post then s.wh.post.x, s.wh.post.y = s.wh.post.x + dx, s.wh.post.y + dy end
        end
      end
    end
  end
end
W.every(0, function(dt)
  local on = {}
  for _, v in ipairs(player.deployedVehicles) do if ours(v) and v.dead ~= 1 and not V.unit(v).flies and not V.unit(v).mount then on[#on + 1] = v end end
  for _, v in ipairs(on) do step_aside(v, dt) end
  for i, a in ipairs(on) do
    for k = i + 1, #on do
      local b = on[k]
      local least = (V.unit(a).r + V.unit(b).r) * ROOM
      local d = a.faction == b.faction and abs(a.x - b.x) < least and abs(a.y - b.y) < least and apart(a, b)
      if d and d < least and (moves(a) or moves(b)) and not (W.decks.on() and not (a.wh.there and b.wh.there)) then
        local step = min(SHOVE * dt, least - d) / (moves(a) and moves(b) and 2 or 1)
        local dx, dy = 0, step
        if d > 1 then dx, dy = (b.x - a.x) / d * step, (b.y - a.y) / d * step end
        if moves(b) then make_room(b, dx, dy) end
        if moves(a) then make_room(a, -dx, -dy) end
      end
    end
  end
end, OWNER)

-- Every frame, after the game has moved them. -----------------------------------------------------------------------------
local on_top = {}
local function frame(v, dt)
  local m, wh, def = memory(v), v.wh, V.unit(v)
  if v.actionTimer < AI_OFF / 2 then v.actionTimer = AI_OFF end           -- QM.AI.move sets it
  if wh.disabled then v.immobilized = 1 end
  if wh.stalled then
    v.immobilized = 1
    if wh.stalled <= now() then v.immobilized, wh.stalled = wh.disabled and 1 or 0, nil end
  end
  if wh.there then v.currentSpeed = max(0, v.currentSpeed - v.currentSpeed * 3.5 * dt) end       -- by itself it rolls on for a hundred pixels
  if wh.there and v.currentSpeed > 0 then
    -- The game pulls one that rolls past the spot it holds back to it, nose first or not. So the spot goes along until it stands.
    local o = QM.AI.orders[v]
    if o and o.hold then o.hold.x, o.hold.y = v.x, v.y end
    v.targetx, v.targety = v.x, v.y
  end
  if wh.there and not wh.disabled then
    -- Its front to where it was told to look, else to whom it shoots at.
    local want = wh.post.a or wh.post.look or m.main and m.main.x and apart(v, m.main) < 1200 and bearing(v.x, v.y, m.main)
    local diff = want and turned(want - v.rotation) or 0
    if wh.post.a or abs(diff) > 0.5 then m.aligns = true end
    if abs(diff) < 0.03 then m.aligns = nil end
    if want and m.aligns and v.currentSpeed < 8 then
      local step = v.pivotSpeed * dt
      v.rotation = turned(v.rotation + max(-step, min(step, diff)))
    end
    v.intendedRotation = v.rotation
  end
  m.look = m.look - dt
  if m.look <= 0 and not wh.disabled then look_round(v, m) end
  work_guns(v, m, dt)
  if def.walks then
    m.walked = m.walked + sqrt((v.x - m.x) ^ 2 + (v.y - m.y) ^ 2) + abs(turned(v.rotation - m.r)) * 45
    local step = floor(m.walked / (30 * def.scale)) % 4
    if step ~= m.step then
      m.step = step
      v.qmArt = art(v) .. (step == 1 and "_l" or step == 3 and "_r" or "")
      if step % 2 == 1 then hear("metalStep" .. randNbr(15), v, 0.7) end
    end
  end
  m.x, m.y, m.r = v.x, v.y, v.rotation
  if def.deck or def.crew or def.mount then
    for _, id in ipairs(wh.riders) do
      local s = A.by_id(id)
      if s then
        s.x, s.y = on_hull(v, seat(def, s.wh.ride.seat))
        s.targetx, s.targety, s.moving, s.flagged = s.x, s.y, 0, v.flagged
        if s.state == "idle" and s.aim == 0 then s.rotation = v.rotation end
        on_top[#on_top + 1] = s
      end
    end
  end
end

local faults = 0                   -- how many the log has told of
local function wrap_update()
  local game = vehicleUpdate
  function _G.vehicleUpdate(dt, ...)
    game(dt, ...)
    for i = #on_top, 1, -1 do on_top[i] = nil end
    if not W.side("allied") then return end
    local list = player.deployedVehicles
    for i = #list, 1, -1 do
      -- One that goes wrong stands still, and the battle goes on.
      local ok, err = true, nil
      if ours(list[i]) then ok, err = pcall(frame, list[i], dt) end
      if not ok and faults < 5 then
        faults = faults + 1
        W.log("error: a vehicle failed: %s", err)
      end
    end
  end
  -- CUSTOM: a vehicle hides whatever is within 100 pixels of it from soldiers, so nobody could shoot from beside or on one.
  -- For one of ours that only holds when he stands further off. QM checked: nothing about sight past vehicles.
  -- A helper could be: `hides = 60` on a vehicle.
  local sight = los2
  function _G.los2(a, b, ...)
    if a.armor ~= 0 or not W.side("allied") then return sight(a, b, ...) end
    local moved, n = nil, 0
    for _, v in ipairs(player.deployedVehicles) do
      -- Never the one that is looked at: the game goes from a to b in steps of 10 pixels, past everything on the map.
      if v.wh and v ~= a and v ~= b and v.x < 9999 and ((v.x - a.x) ^ 2 + (v.y - a.y) ^ 2 < 125 ^ 2 or (v.x - b.x) ^ 2 + (v.y - b.y) ^ 2 < 125 ^ 2) then
        moved, n = moved or {}, n + 1
        moved[n] = v
        v.hid = v.x
        v.x = -1e5
      end
    end
    local seen = sight(a, b, ...)
    for i = 1, n do moved[i].x, moved[i].hid = moved[i].hid, nil end
    return seen
  end
end

-- Drawing. --------------------------------------------------------------------------------------------------------------
QM.Draw.take("soldiers", function(list, _, _, pass)
  if #on_top == 0 then return pass(list) end
  local rest = {}
  for _, s in ipairs(list) do if not (s.wh and s.wh.ride) then rest[#rest + 1] = s end end
  pass(rest)
end, OWNER)
QM.Draw.take("vehicles", function(list, _, _, pass)
  local g = love.graphics
  for _, v in ipairs(list) do
    if ours(v) and V.unit(v).flies and (v.faction == "allied" or v.flagged > 0) then
      local image = _G[art(v) .. "Body"]
      g.setColor(0, 0, 0, 0.35)
      g.draw(image, v.x + 26, v.y + 34, v.rotation, 1, 1, image:getWidth() / 2, image:getHeight() / 2)
      g.setColor(1, 1, 1)
    end
  end
  pass(list)
  if #on_top > 0 then QM.Draw.run("soldiers", on_top) end
end, OWNER)
-- Whom a scout has marked for its side's artillery.
QM.Camera.on_map(function(x0, y0, x1, y1)
  if not W.side("allied") then return end
  local g = love.graphics
  g.setLineWidth(1.5)
  g.setColor(1, 0.55, 0.15, 0.85)
  local function mark(e, r)
    if V.marked(e) and e.x > x0 and e.x < x1 and e.y > y0 and e.y < y1 then
      for i = 0, 3 do
        local a = i * pi / 2 + pi / 4
        g.arc("line", "open", e.x, e.y, r, a - 0.35, a + 0.35, 6)
      end
    end
  end
  for _, e in ipairs(A.all("axis")) do if e.flagged > 0 then mark(e, 20) end end
  for _, e in ipairs(player.deployedVehicles) do if ours(e) and e.faction == "axis" and e.flagged > 0 then mark(e, V.unit(e).r + 12) end end
  g.setColor(1, 1, 1)
end, OWNER)

-- Counting, and mounts. ---------------------------------------------------------------------------------------------------------------
--- How many of a side can still do something and aren't in the list of soldiers on the field: vehicles that run, and whoever is inside one.
function V.count(side)
  local n = 0
  for _, v in ipairs(player.deployedVehicles) do
    if ours(v) and v.faction == side then
      local def = V.unit(v)
      if not def.mount then n = n + (v.wh.disabled and 0 or 1) + (def.deck and 0 or def.crew and 0 or #v.wh.riders) end
    end
  end
  return n
end

W.skill("lance_charge", {
  use = "all", aim = "ground", range = 700, cooldown = 30, level = 1,
  can = function(v) return v.wh.riders ~= nil and #v.wh.riders > 0 end,       -- not one who has got off
  -- Through them and out on the other side.
  run = function(v, x, y)
    local d = max(1, sqrt((x - v.x) ^ 2 + (y - v.y) ^ 2))
    v.wh.post, v.wh.attack, v.wh.there = { x = select(1, on_map(x + (x - v.x) / d * 220, y)), y = select(2, on_map(x, y + (y - v.y) / d * 220)) }, nil, nil
    v.wh.charge = now() + 7
    floatyText(v, "Charge!")
  end,
  want = function(g, view)
    local men = G.men(g)
    local best, x, y = 0, nil, nil
    for _, foe in ipairs(men[1] and not men[1].wh.spent and view.seen or {}) do
      if apart(men[1], foe) < 700 then
        local n = 0
        A.near(foe.x, foe.y, 90, function(s) n = n + (s.faction == g.side and -3 or 1) end)
        if n > best then best, x, y = n, foe.x, foe.y end
      end
    end
    if best >= 3 then return best / 6, x, y end
  end,
})
W.skill("dismount", {
  use = "all", aim = "none", cooldown = 3, level = 1,
  -- One on foot gets back on with the same button.
  can = function(v) return not v.weapon or v.wh.mount ~= nil and by_id(v.wh.mount) ~= nil end,
  run = function(v)
    if v.weapon then v = by_id(v.wh.mount) end
    local s = A.by_id(v.wh.riders[1])
    if s then
      V.out(v)
      s.wh.mount, v.wh.owner = v.id, s.id
      -- Those who get off together fight together.
      local mine, group = G.of(v), nil
      for _, id in ipairs(mine and mine.members or {}) do
        local other = by_id(id)
        local o = other and other.wh.owner and A.by_id(other.wh.owner)
        group = group or o and o ~= s and G.of(o)
      end
      if group then G.join(group, s) else G.make(v.faction, "section", s) end
      return true
    end
    s = v.wh.owner and A.by_id(v.wh.owner)
    if not (s and A.fit(s) and apart(s, v) < 200) then return false end
    G.leave(s)
    v.wh.owner = nil
    return V.board(v, s)
  end,
  want = function() end,
})
W.every(0.2, function()
  for _, v in ipairs(player.deployedVehicles) do
    if ours(v) and v.wh.charge then
      local def = V.unit(v)
      v.speed = def.speed * 1.5
      A.near(v.x, v.y, def.r + 22, function(e)
        if (run_over[e] or 0) < now() then
          run_over[e] = now() + 2
          A.hurt(e, 45, { kind = "rolla", by = v, pen = 1 })
          if A.fit(e) then e.state, e.stateTimer, e.actionTimer, e.aim = "pinned", 1.4, 1.6, 0 end
        end
      end, W.other(v.faction))
      if v.wh.charge < now() or v.wh.there then v.wh.charge, v.speed = nil, def.speed end
    end
  end
end, OWNER)

W.on("ready", function()
  wrap_traps()
  wrap_driving()
  wrap_update()
end, OWNER)
W.on("battle_start", function(fresh)
  run_over = setmetatable({}, { __mode = "k" })
  QM.Obstacles.clear(OWNER)
  if fresh then return end
  -- Pieces of one that is gone can still be flying: a save knows their pictures by name only.
  for _, m in pairs(state().made) do if defs[m.unit] then variant(m, m.side) end end
  for _, v in ipairs(player.deployedVehicles) do if v.wh and defs[v.wh.unit] and v.dead ~= 1 then strip(v) end end
  for _, w in ipairs(state().wrecks) do
    wreck_picture(w)
    QM.Obstacles.add({ x = w.x, y = w.y, r = w.r * 0.8, tag = "wreck" }, OWNER)
  end
end, OWNER)

return V
