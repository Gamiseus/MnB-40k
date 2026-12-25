-- What the Orks' reinforcements can do: traits and skills. The others are in ork_units.lua, which says what a trait can have.
local W = MnB40k
local A, O, G, V = W.army, W.orks, W.groups, W.vehicles
local K = O.kit
local own, say, pose, face, distance, chance = O.own, O.say, O.pose, O.face, O.distance, O.chance
local DOES, foes, leader, vehicle_near, puff = K.DOES, K.foes, K.leader, K.vehicle_near, K.puff
local atan2, cos, sin, sqrt, min, max, pi = math.atan2, math.cos, math.sin, math.sqrt, math.min, math.max, math.pi
local OWNER = W.id("ork_reinforcements")

-- The numbers. Distances in pixels, times in seconds. -------------------------------------------------------------------
local BIG = 300                                                    -- from how much health on something is a beast
local ASTRAY = 12                                                  -- a Big Shoota Boy: one shot in so many hits whoever stands before him
local ARD = { near = 48, takes = 0.4 }                             -- an 'Ard Boy: the share of shots he takes for one behind him
local SQUIG = { herd = 300, near = 45, wide = 110, often = 0.3, bites = 12 }
local SNOT = { smells = 400, scratch = 4, breaks = 30, one_in = 8, stops = 6 }
local BURNA = { near = 40, every = 1.5, cuts = 60 }
local WHOOSH = { reach = 230, cone = 26, lasts = 1.25, burns = 9, metal = 45 }        -- burns and metal: four times a second
local RAM = { ahead = 34, every = 0.25 }
local KNOCK = { reach = 220, wide = 95, hurts = 80, down = 3 }
local DAT_ONE = { shots = 12, every = 0.11, aim = 0.7, cools = 2 }
local MOCKED = { near = 250, itch = 1.5 }
local SPANNER = { mends = 2.5, near = 130, walks = 260 }
local BANNER = { seen = 500, waves = 20 }
local BUBBLE = { r = 130, most = 150, back = 20 }
local SHOKK = { warn = 2, own = 250, other = 300 }
local FIX = { reach = 160, takes = 3, share = 0.6, lasts = 60 }
local RIDE = { reach = 170, lasts = 8, every = 1, hits = { 50, 90 } }

local function high() return QM.Camera.height() end
local function foe_side(s) return W.other(s.faction) end
local function running(v) return not (v.wh and v.wh.disabled) end
-- How far somebody is from the side of a vehicle, more or less.
local function gap(s, v) return distance(s, v) - (V.unit(v) and V.unit(v).r * 1.4 or 45) end
local function hurt_machine(v, amount, source)
  if V.unit(v) then return V.hurt(v, amount, source) end
  v.health = v.health - amount
end
-- He goes to a spot and is there when it gives true.
local function there(s, x, y, reach)
  A.busy(s, 0.8)
  if (s.x - x) ^ 2 + (s.y - y) ^ 2 <= reach ^ 2 then return true end
  O.go(s, x, y, true)
end

--- An order that nobody else changes for so many seconds: neither the director nor the player. g.still says so to both.
function K.send(g, o, seconds)
  g.still = nil
  G.order(g, o)
  g.still = W.now() + seconds
end

-- Boyz with heavy guns, and those who go in front. ----------------------------------------------------------------------
-- He stays where he can shoot while the others run.
W.trait("big_shoota_boy", {
  stops = true,
  place = function(s, m, _, _, foe)
    if foe and (m.run or m.off or O.waaagh_on(s.faction)) and distance(s, foe) < s.weapon.range then return s.x, s.y end
  end,
})
QM.Events.on("soldier_fired", function(s, target)
  if not O.ork(s) or s.wh.unit ~= "big_shoota_boy" or not target or chance(ASTRAY) > 1 then return end
  local d, mate = distance(s, target), nil
  A.near(s.x, s.y, d, function(o)
    if o ~= s and O.in_line(s, target.x, target.y, o, d) then mate = o end
    return mate ~= nil
  end, s.faction)
  if mate then
    A.hurt(mate, s.weapon.damage, { kind = "shot", by = s, weapon = s.weapon.tag })
    say(mate, "hit_by_mate")
  end
end, OWNER)

W.trait("rokkit_boy", {
  stops = true, every = 1,
  tick = function(s) if not A.busy(s) and s.pinned == 0 then K.busts(s) end end,
})

-- An 'Ard Boy between him and whoever fires takes some of it.
QM.Damage.on(function(s, amount, source)
  local by = source.by
  if source.kind ~= "shot" or not (by and by.x) or not O.ork(s) or s.wh.unit == "eavy_boy" or by.faction == s.faction or s.wh.ride then return end
  local plates
  A.near(s.x, s.y, ARD.near, function(o)
    if o.wh.unit == "eavy_boy" and O.in_line(by, s.x, s.y, o, distance(by, s)) then plates = o end
    return plates ~= nil
  end, s.faction)
  if not plates or chance() > ARD.takes then return end
  A.hurt(plates, amount, { kind = "shot", by = by, weapon = source.weapon, paced = true })
  return 0
end, OWNER)

-- Small things with teeth. ----------------------------------------------------------------------------------------------
local function herded(s, reach)
  local herd = false
  A.near(s.x, s.y, reach, function(o) herd = O.trait(o).minds_grots or false return herd end, s.faction)
  return herd
end
W.trait("squig_herd", {
  small = true, bites = true, charge = 300, every = 1,
  tick = function(s)
    if A.busy(s) or s.pinned == 1 or own(s).pet or not O.mob_of(s) or chance() > SQUIG.often or O.nearest_foe(s, s.faction, 120) or herded(s, SQUIG.herd) then return end
    local meal, least
    A.near(s.x, s.y, s.creature and SQUIG.wide or SQUIG.near, function(o, d)
      if o.wh.unit ~= "squig_herd" and (not least or d < least) then meal, least = o, d end
    end, s.faction)
    if not meal then return end
    if least > SQUIG.near + 15 then          -- a creature keeps its distance, so it goes there first
      A.busy(s, 1)
      return Creatures.order(s, meal.x, meal.y)
    end
    face(s, meal)
    if s.creature then Creatures.act(s, "strike", meal.x, meal.y) else pose(s, "attack2", 0.4) end
    A.hurt(meal, SQUIG.bites, { kind = "melee", by = s, weapon = "wh_teeth", pen = 0 })
    say(meal, "bitten")
  end,
})

W.trait("snotlings", {
  small = true, uncounted = true, charge = 120, every = 1,
  prey = function(s, reach) return vehicle_near(s.x, s.y, SNOT.smells, foe_side(s), running) or O.nearest_foe(s, s.faction, min(reach, 120)) end,
  tick = function(s)
    local v = not A.busy(s) and s.pinned == 0 and vehicle_near(s.x, s.y, 130, foe_side(s), running)
    if not v or gap(s, v) > 25 then return end
    face(s, v)
    pose(s, "attack2", 0.5)
    local lucky = chance(SNOT.one_in) == 1
    hurt_machine(v, lucky and SNOT.breaks or SNOT.scratch, { kind = "melee", by = s, weapon = "wh_pointy_bits", pen = 3 })
    if lucky and v.wh and running(v) then
      v.wh.stalled = W.now() + SNOT.stops
      floatyText(v, "Something is in the engine")
    end
  end,
})

-- Fire. -----------------------------------------------------------------------------------------------------------------
W.trait("burna_boy", {
  charge = 260, every = BURNA.every,
  tick = function(s)
    if A.busy(s) or s.pinned == 1 then return end
    local v = vehicle_near(s.x, s.y, 140, foe_side(s))
    if v and gap(s, v) <= BURNA.near then
      face(s, v)
      pose(s, "fire", 0.6)
      hurt_machine(v, BURNA.cuts, { kind = "melee", by = s, weapon = "wh_burna", pen = 3 })
      W.shots.shot("wh_burna", s.x, s.y, v, true)
      return
    end
    -- No wall keeps the flame off whoever is behind it.
    local e = O.nearest_foe(s, s.faction, 110, function(o) return QM.Map.in_building(o.x, o.y) end)
    if e and s.weapon.ammo > 0 then QM.Fire.light(e, s) end
  end,
})
W.skill("big_whoosh", {
  use = 1, aim = "ground", range = WHOOSH.reach, cooldown = 45, level = 1,
  can = function(s) return s.weapon.ammo > 0 end,
  run = function(s, x, y)
    own(s).whoosh = { x = x, y = y, till = W.now() + WHOOSH.lasts }
    A.busy(s, WHOOSH.lasts + 0.5)
    O.loose(s)
    face(s, { x = x, y = y })
    pose(s, "aim", WHOOSH.lasts)
    say(s, "whoosh", true)
    QM.Sounds.play("flamerSound1", 0.9 * stepScale(s))
  end,
  want = function(g, view)
    local s = leader(g)
    if not s or s.weapon.ammo <= 0 then return end
    local score, x, y = K.bunched(g, view, WHOOSH.reach)
    if score then return score, x, y end
    local v = vehicle_near(s.x, s.y, WHOOSH.reach * 0.8, W.other(g.side), running)
    if v then return 0.5, v.x, v.y end
  end,
})
function DOES.whoosh(s, t)
  if s.pinned == 1 then return true end
  local a = atan2(t.y - s.y, t.x - s.x)
  QM.Fire.spray({ x = s.x, y = s.y, rotation = a - pi / 2, faction = s.faction, by = s },
    { range = WHOOSH.reach, cone = WHOOSH.cone, width = 14, chance = 45, friendly = false, flash = false })
  local function in_it(e)
    local d = max(1, distance(s, e))
    return d < WHOOSH.reach + 40 and ((e.x - s.x) * cos(a) + (e.y - s.y) * sin(a)) / d > cos(math.rad(WHOOSH.cone))
  end
  A.near(s.x, s.y, WHOOSH.reach, function(e) if in_it(e) then A.hurt(e, WHOOSH.burns, { kind = "fire", by = s }) end end, foe_side(s))
  for _, v in ipairs(player.deployedVehicles) do
    if v.faction ~= s.faction and v.dead ~= 1 and in_it(v) then hurt_machine(v, WHOOSH.metal, { kind = "fire", by = s, pen = 3 }) end
  end
  for i = -1, 1 do
    local far, b = WHOOSH.reach * (0.4 + chance() * 0.6), a + i * 0.3
    W.shots.shot("wh_big_whoosh", s.x, s.y, { x = s.x + cos(b) * WHOOSH.reach, y = s.y + sin(b) * WHOOSH.reach }, true)
    if chance(2) == 1 then QM.Fire.start(s.x + cos(b) * far, s.y + sin(b) * far, { size = 4, time = 8 }) end
  end
  if W.now() < t.till then return end
  s.weapon.ammo, s.actionTimer = 0, 2
  return true
end

-- Walls. ----------------------------------------------------------------------------------------------------------------
local WALLS = { "wall", "sandbag", "fence", "barricade", "obstacle", "crate", "haybale", "entanglement", "dragontooth", "hedge" }
local function wall_near(x, y, reach)
  for _, o in ipairs(QM.Map.objects({ near = { x, y, reach } })) do
    local name = tostring(o.entry.name):lower()
    for _, kind in ipairs(WALLS) do if name:find(kind, 1, true) then return o.entry end end
  end
end
local function break_wall(x, y)
  createExplosion(W.id("klaw_through_a_wall"), x, y)
  local wall = wall_near(x, y, 45)
  if wall then QM.Map.remove(wall) end
  puff(x, y, 9)
end
W.trait("breacha_boy", {
  charge = 320, every = RAM.every,
  tick = function(s)
    if s.moving ~= 1 or s.pinned == 1 then return end
    local d = sqrt((s.targetx - s.x) ^ 2 + (s.targety - s.y) ^ 2)
    if d < 5 then return end
    local x, y = s.x + (s.targetx - s.x) / d * RAM.ahead, s.y + (s.targety - s.y) / d * RAM.ahead
    if wall_near(x, y, 30) then
      break_wall(x, y)
      QM.Sounds.play("crateDestroyed", 0.7 * stepScale(s))
    end
  end,
})
local function wall_there(x, y)
  if wall_near(x, y, 50) then return true end
  for i = 0, 8 do
    if QM.Map.in_building(x + (i > 0 and cos(i * pi / 4) * 40 or 0), y + (i > 0 and sin(i * pi / 4) * 40 or 0)) then return true end
  end
  return false
end
local rubble = {}                                                  -- what flies about, only to be seen
W.skill("knock_knock", {
  use = 1, aim = "ground", range = KNOCK.reach, cooldown = 30, level = 1,
  can = function(_, x, y) return wall_there(x, y) end,
  run = function(s, x, y)
    local d = max(1, sqrt((x - s.x) ^ 2 + (y - s.y) ^ 2))
    own(s).knock = { x = x, y = y, dx = (x - s.x) / d, dy = (y - s.y) / d, till = W.now() + 6 }
    A.busy(s, 6)
    O.loose(s)
    say(s, "knock", true)
  end,
  want = function(g, view)
    local s = leader(g)
    for _, e in ipairs(s and view.seen or {}) do
      local d = distance(s, e)
      if d < KNOCK.reach + 40 and d > 50 then
        local x, y = e.x - (e.x - s.x) / d * 45, e.y - (e.y - s.y) / d * 45
        if (x - s.x) ^ 2 + (y - s.y) ^ 2 < KNOCK.reach ^ 2 and wall_there(x, y) then return 0.65, x, y end
      end
    end
  end,
})
function DOES.knock(s, t)
  if not there(s, t.x, t.y, 42) then return W.now() > t.till end
  pose(s, "attack2", 0.6)
  break_wall(t.x, t.y)
  A.near(t.x + t.dx * KNOCK.wide * 0.6, t.y + t.dy * KNOCK.wide * 0.6, KNOCK.wide, function(e)
    A.hurt(e, KNOCK.hurts, { kind = "wall", by = s, pen = 1 })
    if A.fit(e) then O.knock_down(e, KNOCK.down) end
  end, foe_side(s))
  for _ = 1, 12 do
    local a, r = chance() * 2 * pi, chance() * KNOCK.wide
    rubble[#rubble + 1] = { x0 = t.x, y0 = t.y, x = t.x + t.dx * KNOCK.wide * 0.6 + cos(a) * r, y = t.y + t.dy * KNOCK.wide * 0.6 + sin(a) * r, a = a, size = 5 + chance(7), t = 0 }
  end
  screenShake, screenShakeTimer = 3, 0.4
  QM.Sounds.play("crateDestroyed", stepScale(s))
  return true
end

-- One who aims. ---------------------------------------------------------------------------------------------------------
W.trait("snipa_boy", { stops = true })
W.skill("dat_one", {
  use = 1, aim = "enemy", range = W.weapons.scoped_big_shoota.range * 1.2, cooldown = 30, level = 1,
  can = function(s, _, _, target) return target ~= nil and target.weapon ~= nil and QM.AI.sees(s, target) end,
  run = function(s, _, _, target)
    say(s, "dat_one", true)
    target.flagged = max(target.flagged, 6)
    K.open_up(s, target, DAT_ONE.shots, DAT_ONE.every, DAT_ONE.cools, DAT_ONE.aim)
  end,
  -- Somebody worth it: whoever leads, or has the most health.
  want = function(g, view)
    local s = leader(g)
    local best, most
    for _, e in ipairs(s and view.seen or {}) do
      if distance(s, e) < W.weapons.scoped_big_shoota.range and QM.AI.sees(s, e) then
        local unit = A.unit(e)
        local worth = e.health + ((unit.commands or unit.leads or unit.node) and 300 or 0)
        if not most or worth > most then best, most = e, worth end
      end
    end
    if best then return most > 200 and 0.75 or 0.45, best.x, best.y, best end
  end,
})

-- How the itch builds in a mob, times the usual. A Snipa Boy is mocked, a banner is watched, and a klan has its own temper.
function O.itch_times(g, m, x, y)
  if W.now() < (m.no_itch or 0) then return 0 end
  local mocked = 1
  A.near(x, y, MOCKED.near, function(o)
    if o.wh.unit == "snipa_boy" then mocked = MOCKED.itch end
    return mocked > 1
  end, g.side)
  return mocked * (O.klan_itch and O.klan_itch(g) or 1) * (O.gun_itch and O.gun_itch(g) or 1)
end

-- In a vehicle. ---------------------------------------------------------------------------------------------------------
W.trait("spanner", {
  stops = true, loyal = true, every = 1,
  tick = function(s, dt)
    if s.wh.ride or A.busy(s) or s.pinned == 1 then return end
    local v = vehicle_near(s.x, s.y, SPANNER.walks, s.faction, function(o) return V.unit(o) ~= nil end)
    if not v then return end
    if v.wh.disabled then
      if there(s, v.x, v.y, SPANNER.near) then
        V.repair(v, SPANNER.mends * dt)
        face(s, v)
      end
    -- He belongs in it.
    elseif V.room(v) > 0 and not V.unit(v).mount and not V.unit(v).crew and there(s, v.x, v.y, 95) then
      if V.board(v, s) and G.of(s) then G.leave(s) end
    elseif not G.of(s) and V.room(v) == 0 then G.make(s.faction, "solo", s) end
  end,
})
-- Whoever is inside isn't on the field, so the vehicle asks for him, and his button is on its portrait.
W.every(0.5, function(dt)
  for _, v in ipairs(player.deployedVehicles) do
    if v.wh and v.wh.army == "orks" and V.unit(v) and v.dead ~= 1 then
      local n = 0
      for _, s in ipairs(V.aboard(v)) do if s.wh.unit == "spanner" then n = n + 1 end end
      v.wh.lent = n > 0 and not v.wh.extra and { "bolt_it_on" } or nil
      if n > 0 and v.health < v.maxHealth then
        V.repair(v, SPANNER.mends * n * dt)
        if chance(8) == 1 then QM.Sounds.play("repairSound", 0.4 * stepScale(v)) end
      end
    end
  end
end, OWNER)
local function to_bolt(s)
  if not s.weapon then return s end
  return vehicle_near(s.x, s.y, SPANNER.near, s.faction, function(v) return V.unit(v) ~= nil and not v.wh.extra and not V.unit(v).mount end)
end
W.skill("bolt_it_on", {
  use = 1, aim = "none", cooldown = 60, level = 1,
  can = function(s)
    local v = to_bolt(s)
    return v ~= nil and running(v) and not v.wh.extra
  end,
  run = function(s)
    local v = to_bolt(s)
    v.wh.extra = true
    QM.Sounds.play("repairSound", 0.8 * stepScale(v))
    floatyText(v, "One more gun")
  end,
  want = function(g, view) if #view.seen > 0 and leader(g) or g.kind == "vehicle" then return 0.6 end end,
})
local aims = setmetatable({}, { __mode = "k" })
W.on("vehicle_fired", function(v, target) if v.wh.extra then aims[v] = target end end, OWNER)

-- The banner. -----------------------------------------------------------------------------------------------------------
-- Everybody whose boss can see him.
local function watchers(s, fn)
  for _, g in ipairs(G.all(s.faction)) do
    local boss = g.kind == "mob" and g.leader and O.boss_of(g)
    if boss and A.fit(boss) and (boss == s or distance(boss, s) <= BANNER.seen and los2(boss, s)) then fn(g, O.mob(g)) end
  end
end
W.trait("bannernob", {
  charge = 300, ambitious = true, every = 1,
  tick = function(s)
    local waves = W.now() < (own(s).waves or 0)
    watchers(s, function(_, m)
      m.banner = W.now() + 1.6
      if waves then m.no_itch = W.now() + 1.6 end
    end)
  end,
})
W.skill("wave_it_about", {
  use = 1, aim = "none", cooldown = 60, level = 1,
  run = function(s)
    own(s).waves = W.now() + BANNER.waves
    watchers(s, function(g, m)
      m.no_itch = W.now() + 1.6
      O.shout(O.list(g), 1)
    end)
    pose(s, "flare3", 1.5)
    say(s, "banner", true)
  end,
  want = function(g)
    if g.itch >= 60 then return 0.5 end
  end,
})

-- Big Mek. --------------------------------------------------------------------------------------------------------------
-- His own mob, or the nearest one when he walks alone.
local function mob_with(s, x, y, reach, but)
  local best
  for _, g in ipairs(G.all(s.faction)) do
    local gx, gy = G.centre(g)
    if g.kind == "mob" and g ~= but and gx then
      local d = sqrt((gx - x) ^ 2 + (gy - y) ^ 2)
      if d <= reach then best, reach = g, d end
    end
  end
  return best
end
local function mine(s) return O.mob_of(s) or mob_with(s, s.x, s.y, SHOKK.own) end
W.trait("big_mek", {
  charge = 200, stops = true, loyal = true, every = 1,
  tick = function(s)
    local o = own(s)
    o.bubble = o.bubble or { left = BUBBLE.most, most = BUBBLE.most, r = BUBBLE.r }
    if o.bubble.left > 0 then return end
    if not o.bubble.back then
      o.bubble.back = W.now() + BUBBLE.back
      say(s, "field_gone", true)
      W.sounds.play("warp", 0.4 * stepScale(s))
    elseif W.now() >= o.bubble.back then o.bubble.left, o.bubble.back = BUBBLE.most, nil end
  end,
})
W.skill("shokk_jump", {
  use = 1, aim = "ground", range = 4000, cooldown = 90, level = 1,
  can = function(s, x, y)
    local g = mine(s)
    return g ~= nil and mob_with(s, x, y, SHOKK.other, g) ~= nil
  end,
  run = function(s, x, y)
    local g = mine(s)
    own(s).shokk = { a = g.id, b = mob_with(s, x, y, SHOKK.other, g).id, at = W.now() + SHOKK.warn }
    A.busy(s, SHOKK.warn + 0.4)
    O.loose(s)
    pose(s, "flare3", SHOKK.warn)
    say(s, "shokk", true)
    W.sounds.play("warp", 0.8 * stepScale(s))
  end,
  -- Those who are losing come out, and a larger mob that has nobody to fight goes in.
  want = function(g, view)
    local s = leader(g)
    local a = s and mine(s)
    local x, y = nil, nil
    if a then x, y = G.centre(a) end
    if not x or not foes(view, x, y, 300) then return end
    for _, b in ipairs(G.all(g.side)) do
      local bx, by = G.centre(b)
      if b.kind == "mob" and b ~= a and bx and #G.men(b) > #G.men(a) * 1.5 and not foes(view, bx, by, 700) then return 0.6, bx, by end
    end
  end,
})
function DOES.shokk(s, t)
  if W.now() < t.at then return end
  local a, b = G.get(t.a), G.get(t.b)
  if not a or not b then return true end
  local ax, ay = G.centre(a)
  local bx, by = G.centre(b)
  if not ax or not bx then return true end
  for i, g in ipairs({ a, b }) do
    local k = i == 1 and 1 or -1
    for _, o in ipairs(O.list(g)) do
      puff(o.x, o.y, 2)
      O.loose(o)
      o.x, o.y = o.x + (bx - ax) * k, max(25, min(high() - 25, o.y + (by - ay) * k))
      o.targetx, o.targety, o.confused = o.x, o.y, 1
      puff(o.x, o.y, 2)
    end
    G.order(g, i == 1 and { x = bx, y = by } or { x = ax, y = ay })
  end
  return true
end

local function broken(s)
  local v = vehicle_near(s.x, s.y, FIX.reach, s.faction, function(o) return o.wh ~= nil and o.wh.disabled == true end)
  return v, not v and V.wreck_near(s.x, s.y, FIX.reach) or nil
end
W.skill("fix_it_harder", {
  use = 1, aim = "none", cooldown = 60, level = 1,
  can = function(s)
    local v, wreck = broken(s)
    return v ~= nil or wreck ~= nil
  end,
  run = function(s)
    local v, wreck = broken(s)
    own(s).fixes = { x = (v or wreck).x, y = (v or wreck).y, till = W.now() + FIX.takes }
    A.busy(s, FIX.takes + 0.4)
    O.loose(s)
    face(s, v or wreck)
    pose(s, "mortar1", FIX.takes)
    say(s, "fix", true)
    QM.Sounds.play("repairSound", 0.8 * stepScale(s))
  end,
  want = function(g)
    for _, s in ipairs(O.list(g)) do if s.wh.unit == "big_mek" and A.skill("fix_it_harder").can(s) then return 0.6 end end
  end,
})
function DOES.fixes(s, t)
  if W.now() < t.till then return s.pinned == 1 end
  local v, wreck = broken(s)
  if v then V.repair(v, v.maxHealth * FIX.share)
  elseif wreck then
    V.clear_wreck(wreck)
    v = V.spawn(wreck.id, s.faction, wreck.x, wreck.y, { origin = wreck.origin })
    if not v then return true end
    v.health = v.maxHealth * FIX.share
    G.make(s.faction, "vehicle", v)
  else return true end
  v.wh.borrowed = W.now() + FIX.lasts
  puff(v.x, v.y, 8)
  return true
end
W.every(1, function()
  for _, v in ipairs({ unpack(player.deployedVehicles) }) do
    if v.wh and v.wh.borrowed and W.now() > v.wh.borrowed and v.dead ~= 1 then
      v.wh.borrowed = nil
      if running(v) then
        floatyText(v, "It falls apart again")
        V.hurt(v, v.health + 1, { kind = "worn", pen = 3, paced = true })
      end
    end
  end
end, OWNER)

-- Beastboss. ------------------------------------------------------------------------------------------------------------
-- The biggest enemy his side can see, within so far of him.
local function biggest_foe(s, reach)
  local best, most = nil, 0
  A.near(s.x, s.y, reach, function(e, d)
    if e.maxHealth > most and (e.flagged > 0 or d < 500) then best, most = e, e.maxHealth end
  end, foe_side(s))
  for _, v in ipairs(player.deployedVehicles) do
    if v.faction ~= s.faction and v.dead ~= 1 and v.health > 0 and running(v) and v.maxHealth > most and distance(s, v) <= reach
      and ((v.flagged or 0) > 0 or v.faction == "allied") then best, most = v, v.maxHealth end
  end
  return best
end
W.trait("beastboss", {
  charge = 420, ambitious = true,
  prey = function(s, reach) return reach > 60 and biggest_foe(s, max(reach, 1500)) or O.nearest_foe(s, s.faction, reach) end,
})
local up = {}                                                      -- by soldier: what he sits on, while it lasts
local function to_ride(s, x, y)
  local v = vehicle_near(x, y, 80, foe_side(s), function(o) return not (V.unit(o) and V.unit(o).flies) end)
  if v then return v end
  local best, least
  A.near(x, y, 80, function(e, d) if e.maxHealth >= BIG and (not least or d < least) then best, least = e, d end end, foe_side(s))
  return best
end
W.skill("ride_it", {
  use = 1, aim = "ground", range = RIDE.reach, cooldown = 40, level = 1,
  can = function(s, x, y) return to_ride(s, x, y) ~= nil end,
  run = function(s, x, y)
    if A.mounted(s) then W.mounts.get_off(s) end
    own(s).rides = { id = to_ride(s, x, y).id, till = W.now() + RIDE.lasts, next = 0 }
    A.busy(s, RIDE.lasts)
    O.loose(s)
    say(s, "ride", true)
  end,
  want = function(g)
    local s = leader(g)
    local e = s and s.wh.unit == "beastboss" and biggest_foe(s, RIDE.reach)
    if e and to_ride(s, e.x, e.y) == e then return 0.9, e.x, e.y end
  end,
})
local function get_off(s, e)
  up[s], own(s).rides = nil, nil
  s.wh.busy, s.wh.astride = nil, nil
  if s.dead ~= 0 then return end
  local r = e and not e.weapon and V.unit(e) and V.unit(e).r * 1.6 or 45
  s.x, s.y = max(20, s.x - (s.faction == "allied" and r or -r)), max(25, min(high() - 25, s.y + 20))
  s.targetx, s.targety, s.state, s.stateTimer, s.actionTimer = s.x, s.y, "idle", 0.1, 0.3
end
function DOES.rides(s, t)
  local e = O.thing(t.id)
  if not e or e.dead == 1 or e.health <= (e.weapon and 10 or 0) or e.y > 9000 or not running(e) or W.now() > t.till then
    get_off(s, e)
    return true
  end
  if not up[s] then
    up[s], s.wh.astride = e, true                      -- vehicles.lua lets nobody strike it from the side meanwhile
    QM.Sounds.play("paxDrop", 0.8 * stepScale(s))
  end
  if W.now() < t.next then return end
  t.next = W.now() + RIDE.every
  face(s, { x = e.x + chance(40) - 20, y = e.y + chance(40) - 20 })
  s.state, s.stateTimer, s.actionTimer, s.aim, s.pinned = "attack2", RIDE.every * 0.6, RIDE.every, 0, 0
  local amount = RIDE.hits[1] + chance(RIDE.hits[2] - RIDE.hits[1])
  QM.Sounds.play("cqcHit" .. chance(5), 0.7 * stepScale(s))
  if e.weapon then
    spawnBlood(e)
    A.hurt(e, amount, { kind = "melee", by = s, weapon = "wh_beastchoppa", pen = 3 })
  else hurt_machine(e, amount, { kind = "melee", by = s, weapon = "wh_beastchoppa", pen = 3 }) end
end
W.every(0.001, function(dt)
  for s, e in pairs(up) do
    if s.dead ~= 0 or not own(s).rides then up[s] = nil
    else
      s.x, s.y, s.targetx, s.targety, s.pinned, s.moving = e.x, e.y, e.x, e.y, 0, 0
      if s.state ~= "attack2" then s.state = "idle" end
      s.flagged = max(s.flagged, 2)
    end
  end
  for i = #rubble, 1, -1 do
    rubble[i].t = rubble[i].t + dt
    if rubble[i].t > 4 then table.remove(rubble, i) end
  end
end, OWNER)
W.on("soldier_down", function(s) if up[s] then get_off(s, up[s]) end end, OWNER)

W.skill("bellow", {
  use = 1, aim = "ground", range = 1500, cooldown = 30, level = 1,
  can = function(s, x, y)
    return O.mob_of(s) ~= nil and (vehicle_near(x, y, 90, foe_side(s), running) or O.nearest_foe({ x = x, y = y }, s.faction, 90)) ~= nil
  end,
  run = function(s, x, y)
    local g = O.mob_of(s)
    local e = vehicle_near(x, y, 90, foe_side(s), running) or O.nearest_foe({ x = x, y = y }, s.faction, 90)
    O.mob(g).deaf, O.mob(g).argue = nil, nil
    G.order(g, { attack = e, run = true })
    say(s, "bellow", true)
    pose(s, "flare3", 1)
    screenShake, screenShakeTimer = 1, 0.5
  end,
  want = function(g)
    local s = leader(g)
    local e = s and s.wh.unit == "beastboss" and #g.members >= 5 and biggest_foe(s, 900)
    if e and distance(s, e) > 200 and not (g.mob and g.mob.prey == e.id) then return 0.6, e.x, e.y end
  end,
})

-- From the saddle he throws at what is big, whenever there is something. mounts.lua and vehicles.lua have the squig.
W.trait("squighog_boy", {
  charge = 260, every = 1,
  tick = function(s)
    if not (s.wh.ride or A.mounted(s)) or s.weapon.ammo <= 0 then return end
    local e = vehicle_near(s.x, s.y, 310, foe_side(s), running) or O.nearest_foe(s, s.faction, 310, function(o) return o.maxHealth >= BIG end)
    local order = QM.AI.order(s)
    if e and not (order and order.target == e) then QM.AI.target(s, e) end
  end,
})

W.on("battle_start", function() up, rubble, aims = {}, {}, setmetatable({}, { __mode = "k" }) end, OWNER)

-- What is drawn. --------------------------------------------------------------------------------------------------------
local GREEN = { 0.45, 1, 0.3 }
local function shown(s) return s.faction == "allied" or (s.flagged or 0) > 0 end
local function flag(s, now)
  local g, x, y = love.graphics, s.x + 16, s.y - 16
  g.setColor(0.28, 0.2, 0.12)
  g.setLineWidth(3)
  g.line(x, y + 14, x, y - 44)
  for i = 0, 5 do
    local here, further = sin(now * 9 - i * 0.9) * i * 0.9, sin(now * 9 - (i + 1) * 0.9) * (i + 1) * 0.9
    local light = i % 2
    g.setColor(0.12 + 0.68 * light, 0.12 + 0.66 * light, 0.12 + 0.56 * light)
    g.polygon("fill", x + i * 6, y - 43 + here, x + i * 6 + 6, y - 43 + further, x + i * 6 + 6, y - 19 + further, x + i * 6, y - 19 + here)
  end
end
W.on("ready", function()
  QM.Draw.take("soldiers", function(list, _, _, pass)
    if not next(up) then return pass(list) end
    local rest, riders = {}, {}
    for _, s in ipairs(list) do
      if not up[s] then rest[#rest + 1] = s elseif up[s].weapon then riders[#riders + 1] = s end
    end
    pass(rest)
    if riders[1] then pass(riders) end
  end, OWNER)
  QM.Draw.take("vehicles", function(list, _, _, pass)
    pass(list)
    local g, riders = love.graphics, {}
    for s, e in pairs(up) do if not e.weapon and shown(s) then riders[#riders + 1] = s end end
    for _, v in ipairs(list) do
      if v.wh and v.wh.extra and V.unit(v) and shown(v) then
        local k, at, image = V.unit(v).scale, V.EXTRA.at, _G["top_wh_big_shoota"]
        local c, sn = cos(v.rotation), sin(v.rotation)
        local x, y = v.x + (at[1] * c - at[2] * sn) * k, v.y + (at[1] * sn + at[2] * c) * k
        local e = aims[v]
        local a = e and e.dead ~= 1 and e.health > 0 and atan2(e.y - y, e.x - x) or v.rotation + pi / 2
        g.setColor(0.15, 0.15, 0.14)
        g.circle("fill", x, y, 7)
        g.setColor(1, 1, 1)
        if image then g.draw(image, x, y, a + pi / 2, 0.8, 0.8, image:getWidth() / 2, image:getHeight() * 0.7) end
      end
    end
    if riders[1] then QM.Draw.run("soldiers", riders) end
  end, OWNER)
  QM.Camera.on_map(function()
    if not W.side("allied") then return end
    local g, now = love.graphics, W.now()
    for _, r in ipairs(rubble) do
      local k = min(1, r.t / 0.35)
      g.push()
      g.translate(r.x0 + (r.x - r.x0) * k, r.y0 + (r.y - r.y0) * k - 30 * k * (1 - k))
      g.rotate(r.a + k * 3)
      g.setColor(0.36, 0.32, 0.28, min(1, 4 - r.t))
      g.rectangle("fill", -r.size, -r.size * 0.6, r.size * 2, r.size * 1.2)
      g.setColor(0.2, 0.18, 0.16, min(1, 4 - r.t))
      g.rectangle("line", -r.size, -r.size * 0.6, r.size * 2, r.size * 1.2)
      g.pop()
    end
    for _, side in ipairs({ "allied", "axis" }) do
      for _, s in ipairs(W.side(side).army == "orks" and A.all(side) or {}) do
        local t = s.wh.orks and s.wh.orks.shokk
        if t and shown(s) then
          -- Both ends of it, for whoever stands there.
          local k = 1 - max(0, t.at - now) / SHOKK.warn
          for _, id in ipairs({ t.a, t.b }) do
            local x, y = G.centre(G.get(id) or { members = {} })
            if x then
              g.setLineWidth(3)
              g.setColor(GREEN[1], GREEN[2], GREEN[3], 0.8)
              for i = 0, 2 do g.arc("line", "open", x, y, 95 - 55 * k, now * 6 + i * 2.1, now * 6 + i * 2.1 + 1.3) end
              g.setColor(GREEN[1], GREEN[2], GREEN[3], 0.1 + 0.2 * k)
              g.circle("fill", x, y, 95)
            end
          end
        end
      end
    end
    g.setColor(1, 1, 1)
  end, OWNER)
  QM.Draw.at("lights", function()
    if not W.side("allied") then return end
    local now = W.now()
    for _, side in ipairs({ "allied", "axis" }) do
      for _, s in ipairs(W.side(side).army == "orks" and A.all(side) or {}) do
        if s.wh.orks and (s.wh.orks.waves or 0) > now and shown(s) then flag(s, now) end
      end
    end
    love.graphics.setColor(1, 1, 1)
  end, OWNER)
end, OWNER)

return O
