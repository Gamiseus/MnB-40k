-- What the Guard's reinforcements do, and those who feel the warp: their traits and skills, and how these look.
local W = MnB40k
local A, O, V = W.army, W.guard, W.vehicles
local U = O.units
local K = W.cards.kit
local OWNER = "guard"
local own, distance, hold, hear, say, pose, face, nearest = O.own, O.distance, O.hold, O.hear, O.say, O.pose, O.face, O.nearest
local work, done, thing, each, lasting, on_map, pin = U.work, U.done, U.thing, U.each, U.lasting, U.on_map, U.pin
local near_him, at_a_crowd = U.near_him, U.at_a_crowd
local ground, above, glow, fade = O.looks.ground, O.looks.above, O.looks.glow, O.looks.fade
local cos, sin, atan2, sqrt, min, max, pi, floor = math.cos, math.sin, math.atan2, math.sqrt, math.min, math.max, math.pi, math.floor
local chance = W.rng("guard")
local g = love.graphics

-- The numbers: distances in pixels, times in seconds. Buffs and explosions are in qm/10_guard.toml. ----------------------
local N = {
  watched = 150,                                               -- how near a Sergeant a Conscript aims like a Cadian
  mortar = { every = 7, stray = 40, seen = 700, own = 110 },   -- stray: at its full range. own: how near its own side it won't fire
  smoke_rounds = { wait = 2.5, shells = 3, gap = 75, lasts = 20 },
  creeping_fire = { wait = 2.5, shells = 5, step = 60, gap = 1.3 },
  flak = { watches = 20, reach = 900, flight = 0.6, hits = 4, hurts = 170 },
  traverse = { lasts = 6, wide = 0.42, reach = 1.3, line = 26, hits = 0.5, pins = 25 },        -- wide: radians to each side
  grenades = { ahead = 190, danger = 500, again = 20, waits = 3.6 },
  clear_it = { lasts = 14, reach = 170 },
  gas = { radius = 95, lasts = 12, hurts = 9, flight = 1.6 },
  spotter = 1400,                                              -- how far he sees
  adjust = { reach = 500, most = 400 },
  air_cover = { lasts = 60, passes = 5 },
  senses = { reach = 1800, crowd = 8, round = 130 },
  scream = { reach = 750, stuns = 7 },
  priest = { near = 200, litany = 10, martyr = 60 },
  servitor = 300,
  banner = { near = 250, fetch = 400 },
  colours = { radius = 220, lasts = 45 },
  psyker = { fails = 12, hurts = 25 },
  barrier = { radius = 95, health = 60, lasts = 25 },
  maelstrom = { radius = 120, lasts = 4, hurts = 14 },
}
W.weapons.gas_grenade.penetration = "ignores"

local function sign(s, skill, seconds) own(s).sign = { skill = skill, till = W.now() + seconds } end
local function unit_is(s, id) return s.wh.unit == id end

-- Conscripts. -----------------------------------------------------------------------------------------------------------
W.trait("conscript", {
  every = 1,
  tick = function(s)
    local o, watched = own(s), false
    A.near(s.x, s.y, N.watched, function(m)
      watched = unit_is(m, "sergeant")
      return watched
    end, s.faction)
    local more = watched and W.units.cadian.cbt - W.units.conscript.cbt or 0
    if more ~= (o.watched or 0) then s.skill, o.watched = s.skill - (o.watched or 0) + more, more end
  end,
})

-- Mortars. --------------------------------------------------------------------------------------------------------------
-- Whether somebody on a side can see him.
local function seen_by(side, e)
  if side == "allied" then return e.flagged > 0 end
  local tries, yes = 0, false
  A.near(e.x, e.y, N.mortar.seen, function(m)
    tries, yes = tries + 1, los2(m, e)
    return yes or tries >= 4
  end, side)
  return yes
end
local function own_near(side, x, y, r)
  local yes = false
  A.near(x, y, r, function() yes = true return true end, side)
  return yes
end
-- The enemy he drops a shell on: whom his group was told to attack, else the one with most others round him.
local function under_the_mortar(s)
  local grp, told = W.groups.of(s), nil
  if grp and grp.order and grp.order.attack then told = A.by_id(grp.order.attack) end
  local list = {}
  A.near(s.x, s.y, s.weapon.range, function(e, d) if d >= 200 then list[#list + 1] = e end end, W.other(s.faction))
  local best, most = nil, 0
  for i = 1, #list, max(1, floor(#list / 8)) do
    local e, n = list[i], 0
    A.near(e.x, e.y, 70, function() n = n + 1 end, e.faction)
    if e == told then n = 99 end
    if n > most and not own_near(s.faction, e.x, e.y, N.mortar.own) and seen_by(s.faction, e) then best, most = e, n end
  end
  return best
end
local function lob(s, x, y)
  pose(s, "mortar1", 1)
  face(s, { x = x, y = y })
  s.flagged = max(s.flagged, 5)
  hear("mortarFireSound", s)
  QM.Ordnance.launch(s, QM.Ordnance.byId[W.id("mortar")], x, on_map(y))
end
-- CUSTOM: a gun that fires at what the others see. The game's soldiers need to see whom they shoot at themselves.
-- QM checked: `kind = "launcher"` and QM.AI.target both ask for sight. A helper could be: `indirect = true` on a weapon kind.
W.trait("mortar_crew", {
  every = 1,
  tick = function(s)
    if QM.AI.fire_of(s) ~= "hold" then QM.AI.fire(s, "hold") end
    local o, now, grp = own(s), W.now(), W.groups.of(s)
    if (o.lobs or 0) > now or s.moving == 1 or s.pinned == 1 or s.onFire > 0 or A.busy(s) or grp and grp.fire ~= "will" then return end
    local e = under_the_mortar(s)
    if not e then return end
    o.lobs = now + N.mortar.every * (0.9 + chance() * 0.2)
    local a, d = chance() * 2 * pi, sqrt(chance()) * N.mortar.stray * min(1, distance(s, e) / 900)
    lob(s, e.x + cos(a) * d, e.y + sin(a) * d)
  end,
})
local function fires_now(s, seconds) own(s).lobs = W.now() + seconds end
W.skill("smoke_rounds", {
  use = 1, aim = "ground", range = 900, cooldown = 45, level = 1,
  run = function(s, x, y)
    local n = N.smoke_rounds
    fires_now(s, N.mortar.every)
    pose(s, "mortar1", 2)
    face(s, { x = x, y = y })
    for i = 1, n.shells do
      O.later((i - 1) * 0.6, "thump", { x = s.x, y = s.y })
      K.later(n.wait + (i - 1) * 0.6, "smoke", { x = x, y = on_map(y + (i - (n.shells + 1) / 2) * n.gap), lasts = n.lasts })
    end
    thing("target", s.faction, x, y, n.wait + 1.5, { r = 60, lands = W.now() + n.wait })
  end,
  want = function(grp, view)
    local s = O.first(grp, "smoke_rounds")
    if not s or #view.seen < 5 then return end
    local n, e, d = O.close(view, s, 900)
    if n >= 5 and d > 250 and d < 600 then return 0.45, (s.x + e.x) / 2, (s.y + e.y) / 2 end
  end,
})
function O.later_do.thump(j) hear("mortarFireSound", j) end
function O.later_do.shell(j)
  createExplosion(W.id("mortar"), j.x, j.y, A.by_id(j.by))
  player.explosions[#player.explosions].qmSide = j.side
end
W.skill("creeping_fire", {
  use = 1, aim = "ground", range = 900, cooldown = 50, level = 1,
  run = function(s, x, y)
    local n, d = N.creeping_fire, max(1, distance(s, { x = x, y = y }))
    local dx, dy = (x - s.x) / d * n.step, (y - s.y) / d * n.step
    fires_now(s, n.wait + n.shells * n.gap)
    pose(s, "mortar1", 2)
    face(s, { x = x, y = y })
    for i = 0, n.shells - 1 do
      local sx, sy, at = x + dx * i, on_map(y + dy * i), n.wait + i * n.gap
      O.later(i * 0.5, "thump", { x = s.x, y = s.y })
      O.later(at, "shell", { x = sx, y = sy, by = s.id, side = s.faction })
      thing("target", s.faction, sx, sy, at + 0.3, { r = 40, lands = W.now() + at })
    end
  end,
  want = at_a_crowd("creeping_fire", 850, 110, 3),
})

-- The Missile Gunner. weapons.lua picks frag or krak by whom he fires at. -------------------------------------------------
-- The one worth most to him in sight, by worth(e, is it a vehicle).
local function pick(s, reach, worth)
  local list = {}
  for _, v in ipairs(player.deployedVehicles) do
    local d = distance(s, v)
    local n = v.faction ~= s.faction and U.alive(v) and d <= reach and QM.AI.worth(v) and worth(v, true)
    if n then list[#list + 1] = { v, n - d / 1e4 } end
  end
  A.near(s.x, s.y, reach, function(e, d)
    local n = (e.faction == "allied" or e.flagged > 0) and e.wh and worth(e, false)
    if n then list[#list + 1] = { e, n - d / 1e4 } end
  end, W.other(s.faction))
  table.sort(list, function(a, b) return a[2] > b[2] end)
  for _, it in ipairs(list) do if los3(s, it[1]) then return it[1] end end
end
-- He goes for those by himself, unless his group has been told whom to attack.
local function prefers(reach, worth)
  return {
    every = 1,
    tick = function(s)
      local grp = W.groups.of(s)
      if grp and grp.order and grp.order.attack or A.busy(s) or s.moving == 1 then return end
      local e = pick(s, s.weapon.range * reach, worth)
      if e then QM.AI.target(s, e) end
    end,
  }
end
W.trait("missile_gunner", prefers(1, function(e, car)
  local armour = car and (e.wh and e.wh.armour.front or 1) or e.wh.armour or 0
  return car and 100 + armour or armour >= 2 and armour or nil
end))
local function winged(e)
  if not e.weapon then return e.wh and V.unit(e) and V.unit(e).flies end
  local kind = e.creature and Creatures.kind(Creatures.of(e))
  return kind and kind.body and kind.body.flies ~= nil and kind.body.flies ~= false
end
-- What flies on the other side and he could hit: an aircraft first.
local function in_the_air(s)
  local best, least
  local function ask(e, kind)
    local d = distance(s, e)
    if d <= N.flak.reach and (not least or d < least) then best, least = { e = e, kind = kind }, d end
  end
  for _, a in ipairs(W.cards.air()) do if a.side ~= s.faction and not a.down then ask(a, "aircraft") end end
  if best then return best end
  for _, v in ipairs(player.deployedVehicles) do if v.faction ~= s.faction and U.alive(v) and winged(v) then ask(v, "vehicle") end end
  A.near(s.x, s.y, N.flak.reach, function(e) if winged(e) then ask(e, "creature") end end, W.other(s.faction))
  return best
end
W.skill("flak_missile", {
  use = 1, aim = "none", cooldown = 25, level = 1,
  can = function(s) return s.weapon.ammo > 0 end,
  -- He watches the sky, since a plane is gone before anybody could press a button.
  run = function(s)
    own(s).flak = W.now() + N.flak.watches
    sign(s, "flak_missile", N.flak.watches)
  end,
  want = function(grp)
    local s = O.first(grp, "flak_missile")
    if s and in_the_air(s) then return 0.9 end
  end,
})
O.steps[#O.steps + 1] = function(s, o, now)
  if not o.flak then return end
  if now >= o.flak then o.flak, o.sign = nil, nil return end
  if s.pinned == 1 or s.weapon.ammo <= 0 then return end
  local t = in_the_air(s)
  if not t then return end
  o.flak, o.sign = nil, nil
  s.weapon.ammo, s.flagged = max(0, s.weapon.ammo - 1), 15
  pose(s, "aim", 0.8)
  face(s, t.e)
  hear("rocketFire", s)
  thing("flak", s.faction, s.x, s.y, 5, { by = s.id, id = t.e.nr or t.e.id, kind = t.kind, x0 = s.x, y0 = s.y, lands = now + N.flak.flight, tx = t.e.x, ty = t.e.y })
end
local function flak_target(t)
  if t.kind == "vehicle" then return U.machine(t.id) end
  if t.kind == "creature" then return A.by_id(t.id) end
  for _, a in ipairs(W.cards.air()) do if a.nr == t.id and a.side ~= t.side then return a end end
end
function each.flak(t, _, now)
  local e = flak_target(t)
  if e then t.tx, t.ty = e.x, e.y end
  if now < t.lands then return end
  if e and t.kind == "aircraft" then W.cards.hit(e, N.flak.hits)
  elseif e then
    local hurt = t.kind == "vehicle" and V.hurt or A.hurt
    hurt(e, N.flak.hurts, { kind = "shot", by = A.by_id(t.by), pen = 3, x = t.tx, y = t.ty })
  end
  thing("burst", t.side, t.tx, t.ty, 0.5)
  hear("flak1", { x = t.tx, y = t.ty })
  return true
end
function above.flak(t, now)
  local k = max(0, min(1, 1 - (t.lands - now) / N.flak.flight))
  local x, y = t.x0 + (t.tx - t.x0) * k, t.y0 + (t.ty - t.y0) * k
  g.setLineWidth(4)
  g.setColor(0.85, 0.83, 0.8, 0.5)
  g.line(t.x0, t.y0, x, y)
  glow(1, 0.6, 0.25, 1, x, y, 26)
end
function above.burst(t, now)
  local k = (now - t.from) / 0.5
  g.setColor(0.2, 0.18, 0.17, 0.7 * (1 - k))
  g.circle("fill", t.x, t.y, 20 + 35 * k)
  glow(1, 0.65, 0.3, 1 - k, t.x, t.y, 70)
end

-- The Autocannon Crew. --------------------------------------------------------------------------------------------------
W.trait("autocannon_crew", prefers(1.3, function(e, car)
  local armour = car and (e.wh and e.wh.armour.front or 1) or e.wh.armour or 0
  if armour > 2 then return nil end
  return car and 50 or e.maxHealth >= 200 and 10 or nil
end))
W.skill("traverse", {
  use = 1, aim = "ground", range = 650, cooldown = 35, level = 1,
  can = function(s) return s.weapon.jammed ~= 1 end,
  run = function(s, x, y)
    own(s).sweep = { a = atan2(y - s.y, x - s.x), from = W.now(), till = W.now() + N.traverse.lasts, n = 0 }
    s.weapon.ammo = s.weapon.maxAmmo
    thing("sweep", s.faction, s.x, s.y, N.traverse.lasts, { a = atan2(y - s.y, x - s.x), r = s.weapon.range * N.traverse.reach, by = s.id })
  end,
  want = near_him("traverse", 550, 4),
})
local function turn(a) return (a + pi) % (2 * pi) - pi end
O.steps[#O.steps + 1] = function(s, o, now)
  local w = o.sweep
  if not w then return end
  if now >= w.till or s.pinned == 1 then
    o.sweep = nil
    s.state, s.stateTimer, s.actionTimer = "idle", 0.1, 0.3
    return
  end
  local n, reach = N.traverse, s.weapon.range * N.traverse.reach
  local a = w.a + sin((now - w.from) / n.lasts * 3 * pi) * n.wide
  local tx, ty = s.x + cos(a) * reach, s.y + sin(a) * reach
  A.busy(s, 0.5)
  QM.AI.clear(s)
  face(s, { x = tx, y = ty })
  s.state, s.stateTimer, s.actionTimer, s.aim, s.flagged = s.bipod == 1 and "proneFire" or "fire", 0.5, 0.6, 0, 15
  s.targetx, s.targety = s.x, s.y
  local best, least, car
  local function ask(e, is_car)
    local d = distance(s, e)
    if d > reach or least and d >= least or math.abs(turn(atan2(e.y - s.y, e.x - s.x) - a)) * d > n.line * (is_car and 2 or 1) then return end
    if los3(s, e) then best, least, car = e, d, is_car end
  end
  A.near(s.x, s.y, reach, function(e) ask(e, false) end, W.other(s.faction))
  for _, v in ipairs(player.deployedVehicles) do if v.faction ~= s.faction and U.alive(v) then ask(v, true) end end
  local hit = best ~= nil and chance() < n.hits
  W.shots.shot(s.weapon.tag, s.x + cos(a) * 45, s.y + sin(a) * 45, best or { x = tx, y = ty }, hit)
  local sound = _G[s.weapon.sound]
  if sound and gunScale(s) > 0 then
    sound = sound:clone()
    sound:setVolume(gunScale(s))
    sound:play()
  end
  if hit then
    local hurt = car and V.hurt or A.hurt
    hurt(best, s.weapon.damage * (0.5 + chance() * 0.5), { kind = "shot", by = s, weapon = s.weapon.tag })
  end
  if best and not car and chance(100) <= n.pins then pin(best) end
end
function ground.sweep(t, now)
  local s = A.by_id(t.by)
  if not (s and s.wh.guard and s.wh.guard.sweep) then return end
  g.setColor(1, 0.8, 0.35, 0.1 * fade(t, now))
  g.arc("fill", t.x, t.y, t.r, t.a - N.traverse.wide, t.a + N.traverse.wide)
  g.setColor(1, 0.8, 0.35, 0.5 * fade(t, now))
  g.setLineWidth(1.5)
  g.arc("line", "open", t.x, t.y, t.r, t.a - N.traverse.wide, t.a + N.traverse.wide)
end

-- Krieg Grenadiers. -----------------------------------------------------------------------------------------------------
-- The building or trench at a spot: a piece of the game's ground with a roof or walls round it.
local function shelter(x, y)
  for _, b in ipairs(player.groundType) do
    local w, l, c = b.width or 0, b.length or 0, b.cover or 0
    if w * l >= 4000 and x > b.x and x < b.x + w and y > b.y and y < b.y + l
      and (b.name == "wood" and c >= 40 or b.name == "dirt" and c >= 65 or b.name == "concrete" and c >= 75) then return b end
  end
end
local frag = U.throw("frag_grenade")
function O.later_do.second_frag(j)
  local s = A.by_id(j.id)
  if s and A.fit(s) and s.pinned == 0 then frag(s, j.x, j.y) end
end
local entered = {}                     -- by the place of a building: when somebody threw into it last
W.trait("krieg_grenadier", {
  every = 0.5,
  tick = function(s)
    if s.moving ~= 1 or s.pinned == 1 or s.wh.guard and (s.wh.guard.clear or s.wh.guard.job) or A.busy(s) then return end
    local dx, dy = s.targetx - s.x, s.targety - s.y
    local d = sqrt(dx * dx + dy * dy)
    if d < 5 then return end
    local here, n = shelter(s.x, s.y), N.grenades
    for far = 70, n.ahead, 30 do
      local x, y = s.x + dx / d * far, s.y + dy / d * far
      local b = shelter(x, y)
      if b and b ~= here then
        local key = floor(b.x) .. ":" .. floor(b.y)
        local ix, iy = max(b.x + 15, min(b.x + b.width - 15, x + dx / d * 30)), max(b.y + 15, min(b.y + b.length - 15, y + dy / d * 30))
        if W.now() - (entered[key] or -99) < n.again or own_near(s.faction, ix, iy, 60) or not nearest(s, n.danger) then return end
        entered[key] = W.now()
        A.busy(s, n.waits)
        QM.AI.clear(s)
        pose(s, "aim", n.waits)
        frag(s, ix, iy)
        O.later(0.5, "second_frag", { id = s.id, x = ix + chance() * 30 - 15, y = iy + chance() * 30 - 15 })
        return
      end
    end
  end,
})
local function near_shelter(x, y)
  local best, least
  for _, b in ipairs(player.groundType) do
    if (b.width or 0) > 0 and shelter(b.x + b.width / 2, b.y + b.length / 2) == b then
      local d = sqrt((max(b.x, min(b.x + b.width, x)) - x) ^ 2 + (max(b.y, min(b.y + b.length, y)) - y) ^ 2)
      if d <= N.clear_it.reach and (not least or d < least) then best, least = b, d end
    end
  end
  return best
end
U.shelter, U.near_shelter = shelter, near_shelter
W.skill("clear_it", {
  use = "all", aim = "ground", range = 700, cooldown = 45, level = 1,
  can = function(_, x, y) return near_shelter(x, y) ~= nil end,
  run = function(s, x, y)
    local b, o, rooms = near_shelter(x, y), own(s), {}
    local grp = W.groups.of(s)
    if grp and (grp.order or grp.march) then W.groups.stop(grp) end
    -- A quarter of it is a room. Each goes through all of them, half of them one way round and half the other.
    local corners = { { 0.25, 0.25 }, { 0.75, 0.25 }, { 0.75, 0.75 }, { 0.25, 0.75 } }
    local first, least = 1, nil
    for i, c in ipairs(corners) do
      local d = distance(s, { x = b.x + b.width * c[1], y = b.y + b.length * c[2] })
      if not least or d < least then first, least = i, d end
    end
    for i = 0, 3 do
      local c = corners[(first - 1 + (s.id % 2 == 0 and i or -i)) % 4 + 1]
      rooms[#rooms + 1] = { b.x + b.width * c[1] + (s.id % 3 - 1) * min(14, b.width * 0.1), b.y + b.length * c[2] + (floor(s.id / 3) % 3 - 1) * min(14, b.length * 0.1) }
    end
    O.unpin(s)
    o.clear = { rooms = rooms, i = 1, till = W.now() + N.clear_it.lasts }
    lasting(s, "breach", N.clear_it.lasts)
    o.breach = W.now()
    hear("foley", s, 0.6)
  end,
  want = function(grp, view)
    local s = O.first(grp, "clear_it")
    for _, e in ipairs(s and view.seen or {}) do if distance(s, e) < 450 and shelter(e.x, e.y) then return 0.9, e.x, e.y end end
  end,
})
O.steps[#O.steps + 1] = function(s, o, now)
  local c = o.clear
  if not c then return end
  local room = c.rooms[c.i]
  if not room or now >= c.till then
    o.clear = nil
    hold(s, "breach", false)
    if o.lasting then o.lasting.breach = nil end
    QM.AI.clear(s)
    s.wh.post = { x = s.x, y = s.y, a = s.wh.post and s.wh.post.a }
    return
  end
  A.busy(s, 0.5)
  if (s.x - room[1]) ^ 2 + (s.y - room[2]) ^ 2 < 28 ^ 2 then c.i, c.sent = c.i + 1, nil
  elseif c.sent ~= c.i or not QM.AI.order(s) then
    c.sent = c.i
    QM.AI.move(s, room[1], room[2], true)
  end
end

local function masked(s) return A.unit(s).masks or A.rule(s).masks end
O.wounds[#O.wounds + 1] = function(s, _, source) if source.kind == "gas" and masked(s) then return 0 end end
local throw_gas = U.throw("gas_grenade")
W.skill("gas", {
  use = 1, aim = "ground", range = W.weapons.gas_grenade.range, cooldown = 50,
  run = function(s, x, y)
    if throw_gas(s, x, y) == false then return false end
    O.later(N.gas.flight, "gas", { x = x, y = y, side = s.faction, by = s.id })
  end,
  want = at_a_crowd("gas", W.weapons.gas_grenade.range, 95, 3),
})
function O.later_do.gas(j)
  thing("gas", j.side, j.x, j.y, N.gas.lasts, { r = N.gas.radius, by = j.by, next = W.now() })
  hear("steamSound", j)
end
function each.gas(t, _, now)
  if now < t.next then return end
  t.next = now + 0.5
  A.near(t.x, t.y, t.r, function(e) A.hurt(e, N.gas.hurts / 2, { kind = "gas", by = e.faction ~= t.side and A.by_id(t.by) or nil }) end)
end
function above.gas(t, now)
  local f = fade(t, now)
  for i = 1, 16 do
    local a, d = i * 2.4 + sin(now * 0.4 + i) * 0.5, t.r * sqrt(i / 16) * 0.85
    g.setColor(0.66, 0.72, 0.22, 0.5 * f)
    O.soft(t.x + cos(a) * d, t.y + sin(a) * d, 40 + 6 * sin(now + i * 2))
  end
end

-- The Ratling Spotter. --------------------------------------------------------------------------------------------------
W.trait("ratling_spotter", {
  every = 1,
  tick = function(s)
    if s.pinned == 1 then return end
    -- Ten lines of sight at a time: those he has found stay found for a while, and then come the others.
    local left = 10
    local function spot(e)
      if left == 0 or (e.flagged or 0) >= 2 or (e.stealth or 0) >= 100 then return end
      left = left - 1
      if los3(s, e) then e.flagged = 6 end
    end
    A.near(s.x, s.y, N.spotter, spot, W.other(s.faction))
    for _, v in ipairs(player.deployedVehicles) do if v.faction ~= s.faction and U.alive(v) and distance(s, v) <= N.spotter then spot(v) end end
  end,
})

-- What a Spotter or a Master of Ordnance has worked out for his side's next strike: { range_card = who, danger_close = who }.
local function prepared(side)
  local st = O.state()
  st.aim = st.aim or { allied = {}, axis = {} }
  return st.aim[side]
end
local function use_up(side, what)
  local mine = prepared(side)
  local s = mine[what] and A.by_id(mine[what])
  if not mine[what] then return false end
  mine[what] = nil
  if s and s.wh.guard and s.wh.guard.sign and s.wh.guard.sign.skill == what then s.wh.guard.sign = nil end
  return true
end
--- Where the next strike of a side lands when it is aimed at a spot, and how far its shells are apart, times the usual. The
--- Range Card and Danger Close are used up by it.
function O.aimed(side, x, y)
  if use_up(side, "range_card") then return x, y, 0 end
  local spread = use_up(side, "danger_close") and 0.5 or 1
  local mx, my = O.marked(side, x, y)
  if mx then return mx, my, spread * 0.35 end
  return x, y, spread
end
local function prepare(what)
  return {
    use = 1, aim = "none", cooldown = 60, level = 1,
    can = function(s) return not prepared(s.faction)[what] end,
    run = function(s)
      prepared(s.faction)[what] = s.id
      pose(s, "observe", 1.5)
      sign(s, what, 1e9)
      hear("binoSound", s)
    end,
    -- When there is something to fire with, and at.
    want = function(grp, view)
      if #view.seen < 4 or not O.first(grp, what) or prepared(grp.side)[what] then return end
      for _, id in ipairs(W.cards.hand(grp.side)) do if W.cards.card(id).calls == "artillery" and W.cards.ready(grp.side, id) then return 0.6 end end
    end,
  }
end
W.skill("range_card", prepare("range_card"))
W.skill("danger_close", prepare("danger_close"))

-- The Master of Ordnance and the Officer of the Fleet. ----------------------------------------------------------------------
W.trait("master_of_ordnance", {})
W.trait("officer_of_the_fleet", {})
local lives = { allied = {}, axis = {} }
W.every(0.5, function()
  lives = { allied = {}, axis = {} }
  for _, s in ipairs(player.deployedTroops) do
    if s.wh and (s.dead == 0 or s.wh.ride) then lives[s.faction][s.wh.unit] = true end
  end
end, OWNER)
--- How much less a card of this kind costs a side, and how many times sooner it is ready.
function O.cheaper(side, calls) return calls == "artillery" and lives[side].master_of_ordnance and 1 or 0 end
function O.sooner(side, calls) return calls == "airstrike" and lives[side].officer_of_the_fleet and 2 or 1 end

W.skill("adjust_fire", {
  use = 1, aim = "ground", cooldown = 20, level = 1,
  can = function(s, x, y)
    local _, d = W.cards.under_way(s.faction, x, y)
    return d ~= nil and d <= N.adjust.reach
  end,
  run = function(s, x, y)
    local b, d = W.cards.under_way(s.faction, x, y)
    local k = min(1, N.adjust.most / max(1, d))
    W.cards.shift(b, (x - b.x) * k, (y - b.y) * k)
    pose(s, "call", 1.5)
    hear("call_guard", s)
    say(s, "Adjust fire!")
  end,
  want = function(grp, view)
    local s = O.first(grp, "adjust_fire")
    local b = s and W.cards.under_way(grp.side, s.x, s.y)
    if not b then return end
    local now_, best, x, y = O.close(view, b, 130), 0, nil, nil
    for _, e in ipairs(view.seen) do
      local n = distance(b, e) <= N.adjust.most and not own_near(grp.side, e.x, e.y, 150) and O.close(view, e, 130) or 0
      if n > best then best, x, y = n, e.x, e.y end
    end
    if best >= now_ + 3 then return 0.9, x, y end
  end,
})
W.skill("air_cover", {
  use = 1, aim = "none", cooldown = 120, level = 1,
  run = function(s)
    local n, dir = N.air_cover, O.toward(s.faction)
    K.book(W.other(s.faction)).grounded = W.now() + n.lasts
    for i = 0, n.passes - 1 do
      K.later(1 + i * n.lasts / n.passes, "run", {
        flyer = -1, side = s.faction, kind = "lightning", dir = dir, speed = 900, y = on_map(s.y + (i % 3 - 1) * 180), x = s.x - dir * 1500, ends = s.x + dir * 2200,
      })
    end
    pose(s, "call", 1.5)
    hear("call_guard", s)
    say(s, "Air cover!")
  end,
  want = function(grp, view)
    if not O.first(grp, "air_cover") or #view.seen == 0 then return end
    for _, id in ipairs(W.cards.hand(W.other(grp.side))) do if W.cards.card(id).calls == "airstrike" then return 0.5 end end
  end,
})

-- The Primaris Psyker. --------------------------------------------------------------------------------------------------
W.trait("psyker", {})
local function power(s)
  pose(s, "flare3", 1.2)
  hear("warp", s, 0.8)
  if chance(N.psyker.fails) > 1 then return end
  say(s, "It hurts him!")
  A.hurt(s, N.psyker.hurts, { kind = "warp", paced = true })
  s.confused = 3
  thing("backlash", s.faction, s.x, s.y, 0.8)
end
W.skill("barrier", {
  use = 1, aim = "ground", range = 300, cooldown = 40, level = 1,
  run = function(s, x, y)
    thing("dome", s.faction, x, y, N.barrier.lasts, { r = N.barrier.radius, health = N.barrier.health, full = N.barrier.health, hit = -9 })
    power(s)
  end,
  want = function(g, view)
    local s = O.first(g, "barrier")
    if not s then return end
    local n = 0
    A.near(s.x, s.y, N.barrier.radius, function() n = n + 1 end, g.side)
    if n >= 3 and O.close(view, s, 500) >= 3 then return 0.7, s.x, s.y end
  end,
})
-- It takes what comes from outside for everybody of its side who stands in it, until it has had enough.
table.insert(O.wounds, 1, function(s, amount, source)
  if source.kind ~= "shot" and source.kind ~= "vehicle_gun" and source.kind ~= "blast" then return end
  local from = source.explosion or source.by
  for _, t in ipairs(O.state().things) do
    if t.what == "dome" and t.side == s.faction and t.health > 0 and (s.x - t.x) ^ 2 + (s.y - t.y) ^ 2 < t.r ^ 2
      and not (from and from.x and (from.x - t.x) ^ 2 + (from.y - t.y) ^ 2 < t.r ^ 2) then
      local takes = min(t.health, amount)
      t.health, t.hit, t.angle = t.health - takes, W.now(), from and from.x and atan2(from.y - t.y, from.x - t.x) or 0
      amount = amount - takes
      if t.health <= 0 then
        t.till = W.now() + 0.4
        hear("glancingBlow", t)
      end
      return amount
    end
  end
end)
W.skill("psychic_maelstrom", {
  use = 1, aim = "ground", range = 500, cooldown = 45,
  run = function(s, x, y)
    thing("maelstrom", s.faction, x, y, N.maelstrom.lasts, { r = N.maelstrom.radius, by = s.id, next = W.now() + 0.5 })
    power(s)
  end,
  want = at_a_crowd("psychic_maelstrom", 500, 120, 3),
})
function each.maelstrom(t, _, now)
  if now < t.next then return end
  t.next = now + 0.5
  A.near(t.x, t.y, t.r, function(e)
    A.hurt(e, N.maelstrom.hurts, { kind = "psychic", by = A.by_id(t.by), pen = 1 })
    -- Round and inwards.
    local a, d = atan2(e.y - t.y, e.x - t.x) + 0.25, distance(e, t) * 0.9
    local x, y = t.x + cos(a) * d, on_map(t.y + sin(a) * d)
    if A.fit(e) and not QM.Obstacles.at(x, y)[1] then e.x, e.y, e.targetx, e.targety, e.aim = x, y, x, y, 0 end
  end, W.other(t.side))
end

-- The Astropath. --------------------------------------------------------------------------------------------------------
-- Who can use the warp and has no trait that says so.
local PSYKERS = { astropath = true, weirdboy = true, zoanthrope = true, neurotyrant = true, neurolictor = true, maleceptor = true, broodlord = true }
local function in_the_warp(e) return A.unit(e).node == true or PSYKERS[e.wh.unit] or A.has(e, "psyker") end
table.insert(W.units.astropath.traits, "psyker")               -- the campaign counts him as one
W.trait("astropath", {
  every = 1.5,
  tick = function(s)
    local n, now = N.senses, W.now()
    local st = W.state.director and W.state.director[s.faction]
    A.near(s.x, s.y, n.reach, function(e)
      if not e.wh or not A.unit(e) then return end
      local feels = in_the_warp(e)
      if not feels then
        local many = 0
        A.near(e.x, e.y, n.round, function() many = many + 1 return many >= n.crowd end, e.faction)
        feels = many >= n.crowd
      end
      if not feels then return end
      e.flagged = max(e.flagged, 3)
      if s.faction == "allied" then QM.Particles.spawn("wh_sense", e.x, e.y)
      elseif st and st.known then                              -- what the machine's commander plans by
        st.known[e.id] = st.known[e.id] or { since = now, worth = A.unit(e).cost or 10, reach = 0 }
        local k = st.known[e.id]
        k.x, k.y, k.at = e.x, e.y, now
      end
    end, W.other(s.faction))
  end,
})
QM.Particles.register("wh_sense", {
  live = true, setup = function(p) p.lifeSpan = 1.4 end,
  draw = function(p)
    local k = 1 - max(0, p.lifeSpan) / 1.4
    g.setColor(0.72, 0.5, 1, 0.8 * (1 - k))
    g.setLineWidth(2)
    g.circle("line", p.x, p.y, 12 + 22 * k)
    g.setColor(1, 1, 1)
  end,
})
-- The Order that helps a group most as it stands.
local function best_order(men)
  local n = { shaken = 0, stuck = 0, close = 0, aims = 0 }
  for _, m in ipairs(men) do
    if own(m).runs or m.morale < 20 then n.shaken = n.shaken + 1 end
    if m.pinned == 1 or m.moving == 1 then n.stuck = n.stuck + 1 end
    local e, d = nearest(m, m.weapon.range)
    if d and d < 150 then n.close = n.close + 1 elseif e and m.weapon.tag:find("^wh_las") then n.aims = n.aims + 1 end
  end
  local half = #men / 2
  return n.shaken >= half and "duty_and_honour" or n.close >= half and "fix_bayonets" or n.stuck >= half and "move_move_move"
    or n.aims >= half and "first_rank" or "take_cover"
end
W.skill("sending", {
  use = 1, aim = "friend", cooldown = 25, level = 1,
  can = function(s, _, _, m) return m ~= nil and m.faction == s.faction and O.guard(m) and W.groups.of(m) ~= nil end,
  run = function(s, _, _, m)
    local men = W.groups.men(W.groups.of(m))
    if not men[1] then return false end
    local id = best_order(men)
    for _, one in ipairs(men) do
      O.hears(one, id, s)
      if O.seen(one) then QM.Particles.spawn("wh_sense", one.x, one.y) end
    end
    if id == "first_rank" then O.first_rank(s) end
    pose(s, "flare3", 1.2)
    hear("synapse", s, 0.8)
    if O.seen(m) then floatyText({ x = m.x, y = m.y - 24 }, W.data("orders").orders[id].name) end
  end,
  want = function(grp, view)
    local s = O.first(grp, "sending")
    if not s then return end
    for _, other in ipairs(W.groups.all(grp.side)) do
      local men = other ~= grp and other.kind == "section" and W.groups.men(other) or {}
      if #men >= 4 and O.close(view, men[1], 500) >= 3 and not O.under(men[1]) then return 0.7, men[1].x, men[1].y, men[1] end
    end
  end,
})
W.skill("scream", {
  use = 1, aim = "none", cooldown = 45, reach = function() return N.scream.reach end,
  run = function(s)
    A.near(s.x, s.y, N.scream.reach, function(e)
      if e.wh and A.unit(e) and in_the_warp(e) then
        e.confused, e.aim = max(e.confused, N.scream.stuns), 0
        thing("backlash", s.faction, e.x, e.y, 0.8)
      end
    end, W.other(s.faction))
    pose(s, "flare3", 1.2)
    hear("scream", s, 0.8)
    thing("scream", s.faction, s.x, s.y, 0.9, { r = N.scream.reach })
  end,
  want = function(grp, view)
    local s = O.first(grp, "scream")
    local n = 0
    for _, e in ipairs(s and view.seen or {}) do if distance(s, e) <= N.scream.reach and e.wh and in_the_warp(e) then n = n + 1 end end
    if n > 0 then return min(1, 0.6 + n * 0.2) end
  end,
})
function above.scream(t, now)
  local k = (now - t.from) / 0.9
  for i = 0, 3 do
    g.setLineWidth(3)
    g.setColor(0.75, 0.55, 1, (1 - k) * (0.7 - i * 0.15))
    g.circle("line", t.x, t.y, max(1, t.r * sqrt(k) - i * 22))
  end
end

-- The Ministorum Priest. ------------------------------------------------------------------------------------------------
W.trait("ministorum_priest", {
  every = 1,
  tick = function(s) A.near(s.x, s.y, N.priest.near, function(m) if O.guard(m) then own(m).zeal = W.now() + 1.6 end end, s.faction) end,
  on_dead = function(s)
    local o, grp = own(s), W.groups.of(s)
    if (o.martyr or 0) <= W.now() or not grp then return end
    for _, id in ipairs(grp.members) do
      local m = A.by_id(id)
      if m and m ~= s and m.dead == 0 and m.wh and O.guard(m) then
        own(m).resolute = true
        O.stop_running(m)
        m.morale = max(m.morale, m.maxMorale)
        if O.seen(m) then QM.Particles.spawn("wh_up", m.x, m.y).heart = true end
      end
    end
  end,
})
W.skill("litany", {
  use = 1, aim = "none", cooldown = 45, level = 1, shouts = true, reach = function() return N.priest.near end,
  run = function(s)
    A.near(s.x, s.y, N.priest.near, function(m)
      if not O.guard(m) then return end
      O.unpin(m)
      lasting(m, "litany", N.priest.litany)
    end, s.faction)
    pose(s, "flare3", 1.2)
    say(s, "The Emperor protects!")
    hear("buffSound", s)
    QM.Particles.spawn("wh_order", s.x, s.y).reach = N.priest.near
  end,
  want = function(grp, view)
    local s = O.first(grp, "litany")
    if not s or O.close(view, s, 500) < 3 then return end
    local n, pinned = 0, 0
    A.near(s.x, s.y, N.priest.near, function(m) n, pinned = n + 1, pinned + (m.pinned == 1 and 1 or 0) end, grp.side)
    if n >= 4 then return min(1, 0.45 + pinned / n) end
  end,
})
W.skill("martyr", {
  use = 1, aim = "none", cooldown = 90,
  can = function(s) return W.groups.of(s) ~= nil end,
  run = function(s)
    own(s).martyr = W.now() + N.priest.martyr
    sign(s, "martyr", N.priest.martyr)
    say(s, "Follow my example!")
    hear("buffSound", s)
  end,
  want = function(grp, view)
    local s = O.first(grp, "martyr")
    if s and s.health < s.maxHealth * 0.7 and O.close(view, s, 300) >= 3 then return 0.7 end
  end,
})
O.firm[#O.firm + 1] = function(s) return s.wh.guard ~= nil and s.wh.guard.resolute end

-- The Combat Servitor. --------------------------------------------------------------------------------------------------
QM.Buffs.class("wh_combat_servitor", W.id("never_pinned"))
-- The machine keeps them and the Enginseer together: they go where he goes, and he waits for them, since he is quicker.
local function goes_along(s, by)
  local grp, C = W.groups.of(s), W.conditions.kit
  if not grp or grp.leader ~= s.id or not W.missions.machine(s.faction) then return end
  C.keep(grp, 3)
  local d = distance(s, by)
  if d > 200 and by.moving == 1 then
    QM.AI.clear(by)
    by.targetx, by.targety = by.x, by.y
    A.busy(by, 1.2)
  end
  if d > 130 and (not grp.order or not grp.order.x or distance(by, grp.order) > 90) then C.order(grp, { x = by.x + (s.faction == "allied" and 50 or -50), y = by.y }) end
end
-- And he fetches those that have shut down.
local function fetch(s)
  local grp = W.groups.of(s)
  if not grp or grp.leader ~= s.id or not W.missions.machine(s.faction) then return end
  local by, near
  for _, m in ipairs(A.all(s.faction)) do
    local d = m.wh and not m.wh.ride and A.has(m, "enginseer") and distance(s, m)
    if d and (not near or d < near) then by, near = m, d end
  end
  local his = by and W.groups.of(by)
  if not his or #his.members > 1 then return end
  W.conditions.kit.keep(his, 3)
  if not his.order or not his.order.x or distance(s, his.order) > 90 then W.conditions.kit.order(his, { x = s.x, y = on_map(s.y + 60) }) end
end
W.trait("combat_servitor", {
  every = 1,
  tick = function(s)
    local o, tended = own(s), nil
    A.near(s.x, s.y, N.servitor, function(m)
      if m.wh and A.has(m, "enginseer") then tended = m end
      return tended ~= nil
    end, s.faction)
    if tended then
      if o.off then
        o.off, o.sign, s.wh.busy = nil, nil, nil
        QM.AI.fire(s, "free")
      end
      goes_along(s, tended)
      return
    end
    if not o.off then say(s, "No Enginseer: it shuts down") end
    o.off = true
    fetch(s)
    sign(s, "restart_a_disabled_one", 2)
    QM.AI.fire(s, "hold")
    QM.AI.clear(s)
    s.targetx, s.targety, s.aim, s.state, s.stateTimer, s.actionTimer = s.x, s.y, 0, "idle", 1.5, 1.7
    A.busy(s, 1.6)
  end,
})

-- The Standard Bearer. --------------------------------------------------------------------------------------------------
W.trait("standard_bearer", {
  every = 1,
  -- As much again as comes back by itself: the game gives the player's side one point in four seconds, guard.lua the enemy's 0.15.
  tick = function(s, dt)
    A.near(s.x, s.y, N.banner.near, function(m)
      if O.guard(m) and m.morale > 0 and m.morale < min(50, m.maxMorale) then m.morale = m.morale + (O.timid(m) and 0.15 or 0.25) * dt end
    end, s.faction)
  end,
  on_dead = function(s) thing("flag", s.faction, s.x, s.y, 1e9, { group = s.wh.group }) end,
})
-- Whoever is nearest goes for it, those of his section first.
function each.flag(t)
  local by = t.by and A.by_id(t.by)
  if by and A.fit(by) and own(by).job and own(by).job.what == "flag" then return end
  t.by = nil
  local best, least
  A.near(t.x, t.y, N.banner.fetch, function(m, d)
    if not O.guard(m) or A.unit(m).commands or unit_is(m, "sergeant") or unit_is(m, "standard_bearer") or unit_is(m, "combat_servitor")
      or m.wh.ride or m.pinned == 1 or A.busy(m) or own(m).job or (A.unit(m).scale or 1) > 1 then return end
    if m.wh.group ~= t.group then d = d + 1000 end
    if not least or d < least then best, least = m, d end
  end, t.side)
  if not best then return end
  t.by = best.id
  work(best, { what = "flag", x = t.x, y = t.y, takes = 1, till = W.now() + 25 })
end
function done.flag(s, j)
  local list = O.state().things
  local found
  for i, t in ipairs(list) do if t.what == "flag" and t.x == j.x and t.y == j.y then found = i break end end
  if not found then return end
  table.remove(list, found)
  local share, mine, post, busy, lent = s.health / s.maxHealth, s.wh.guard, s.wh.post, s.wh.busy, s.wh.lent
  A.dress(s, "standard_bearer", { weapon = s.weapon.tag:match("^wh_(.+)$") })
  s.health, s.wh.guard, s.wh.post, s.wh.busy, s.wh.lent = s.maxHealth * share, mine, post, busy, lent
  say(s, "I have the colours!")
  hear("buffSound", s)
  W.emit("dressed", s)
end
W.skill("plant_the_colours", {
  use = 1, aim = "none", cooldown = 60, level = 1, reach = function() return N.colours.radius end,
  run = function(s) work(s, { what = "colours", x = s.x, y = s.y, takes = 1, sound = "shovelSave" }) end,
  want = function(grp, view)
    local s = O.first(grp, "plant_the_colours")
    if not s or O.close(view, s, 600) < 3 then return end
    local n, low = 0, 0
    A.near(s.x, s.y, N.colours.radius, function(m) if O.guard(m) then n, low = n + 1, low + (m.morale < m.maxMorale * 0.6 and 1 or 0) end end, grp.side)
    if n >= 4 and low >= n / 3 then return 0.8 end
  end,
})
function done.colours(s)
  thing("colours", s.faction, s.x + O.toward(s.faction) * 22, s.y, N.colours.lasts, { r = N.colours.radius })
  A.near(s.x, s.y, N.colours.radius, function(m) if O.guard(m) then O.stop_running(m) end end, s.faction)
  hear("buffSound", s)
end
O.firm[#O.firm + 1] = function(s)
  for _, t in ipairs(O.state().things) do
    if t.what == "colours" and t.side == s.faction and (t.x - s.x) ^ 2 + (t.y - s.y) ^ 2 < t.r ^ 2 then return true end
  end
end
-- A pole with a cloth that moves, from the side, so that it can be told from what lies about.
local function banner(x, y, now, lies)
  g.push()
  g.translate(x, y)
  if lies then g.rotate(1.2) end
  g.setColor(0.05, 0.05, 0.05, 0.35)
  g.ellipse("fill", 4, 2, 9, 4)
  g.setColor(0.32, 0.24, 0.15)
  g.setLineWidth(3.5)
  g.line(0, 0, 0, -58)
  g.setColor(0.85, 0.68, 0.25)
  g.circle("fill", 0, -60, 4)
  local wave = lies and 0 or sin(now * 3) * 3
  g.setColor(0.5, 0.07, 0.07)
  g.polygon("fill", 1, -56, 34, -54 + wave, 32, -40 - wave, 34, -26 + wave, 1, -28)
  g.setColor(0.85, 0.68, 0.25)
  g.setLineWidth(2)
  g.line(1, -56, 34, -54 + wave, 32, -40 - wave, 34, -26 + wave, 1, -28)
  g.circle("line", 16, -41, 6)
  g.pop()
end
function above.flag(t, now) banner(t.x, t.y, now, true) end
function above.colours(t, now) banner(t.x, t.y, now) end
function ground.colours(t, now)
  g.setColor(1, 0.8, 0.35, 0.07 * fade(t, now))
  g.circle("fill", t.x, t.y, t.r)
  g.setColor(1, 0.8, 0.35, 0.7 * fade(t, now))
  g.setLineWidth(2)
  for i = 0, 23 do g.arc("line", "open", t.x, t.y, t.r, i * pi / 12, i * pi / 12 + 0.16) end
end

W.on("battle_start", function() entered = {} end, OWNER)
return N
