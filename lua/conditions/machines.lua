-- Conditions about vehicles and wrecks: who has which, how fast they are, and what happens to them.
local W = MnB40k
local A, G, V = W.army, W.groups, W.vehicles
local K = W.conditions.kit
local floor, ceil, max, min, sin, cos, pi, abs = math.floor, math.ceil, math.max, math.min, math.sin, math.cos, math.pi, math.abs
local g = love.graphics
local apart = K.apart

local function army_of(side) return W.side(side).army end
local function on_foot(e) return W.units[e.unit] ~= nil and not V.is(e.unit) and not W.units[e.unit].monster end
local function hear(name, x, y) W.cards.kit.hear(name, x, y) end
local function by_id(id) return id and W.cards.vehicle_by_id(id) end
local function people_only(side) return function(spec) return W.armies[spec.sides[side].army].creatures ~= true end end

-- How fast. -----------------------------------------------------------------------------------------------------------------------
--- A condition that changes the pace of vehicles, once for each as it comes: car(v, def) gives how many times its speed, or nil.
--- creature(s): the same for somebody on foot.
local function paced(car, creature)
  return function()
    K.cars(function(v, def)
      if v.wh.paced then return end
      v.wh.paced, v.speed = true, v.speed * (car(v, def) or 1)
    end)
    if creature then
      K.everybody(function(s)
        if s.wh.paced then return end
        s.wh.paced, s.speed = true, s.speed * (creature(s) or 1)
      end)
    end
  end
end
local function heavy(s) return s.creature ~= nil and (A.unit(s).monster or (A.unit(s).hp or 0) >= 400) end
W.condition("deep_mud", { tick = paced(function(_, def) return def.walks and 1 or 0.8 end) })
W.condition("black_sand", { tick = paced(function() return 2 / 3 end, function(s) return heavy(s) and 2 / 3 or 1 end) })

-- Red ones. Whoever stops slides on for a moment.
local SLIDES, last = 0.45, {}
local faster = paced(function(v) return v.faction == "allied" and 1.2 or 1 end)
W.condition("red_paint", {
  every = 0,
  enter = function() last = {} end,
  tick = function(c, dt)
    c.look = (c.look or 0) - dt
    if c.look <= 0 then
      c.look = 1
      faster()
    end
    K.everybody(function(s)
      local l = last[s.id]
      if not l then
        l = { x = s.x, y = s.y, vx = 0, vy = 0, left = 0 }
        last[s.id] = l
      end
      if s.moving == 1 then
        local dx, dy = s.x - l.x, s.y - l.y
        if dt > 0 and dx * dx + dy * dy < 400 then l.vx, l.vy = dx / dt, dy / dt end
        l.left = SLIDES
      elseif l.left > 0 then
        l.left = l.left - dt
        local x, y = s.x + l.vx * dt * l.left / SLIDES, K.on_map(s.y + l.vy * dt * l.left / SLIDES)
        if not QM.Obstacles.at(x, y)[1] and s.pinned ~= 1 then
          c.slid = (c.slid or 0) + abs(x - s.x)
          s.x, s.y, s.targetx, s.targety = x, y, x, y
        end
      end
      l.x, l.y = s.x, s.y
    end, "allied")
    -- A vehicle's brakes take off three and a half times its pace in a second. Not here.
    K.cars(function(v) if v.faction == "allied" and v.wh.there and v.currentSpeed > 5 then v.currentSpeed = v.currentSpeed * (1 + 2.3 * dt) end end)
  end,
})

-- What each side drives. ------------------------------------------------------------------------------------------------------------
-- Takes the last groups away until a force is worth no more than so much.
local function make_room(force, points)
  while #force > 1 and W.muster.points(force) > points do table.remove(force) end
end
W.condition("armour_attached", {
  plan = K.brings("allied", { { unit = "leman_russ", n = 1 } }, "armour_attached"),
  tick = function(c)
    if W.now() < 360 then return end
    for _, group in ipairs(K.tagged("armour_attached")) do
      if not c.told then
        c.told = true
        K.tell("The Leman Russ is needed somewhere else and is leaving")
      end
      group.hand = true
      K.keep(group)
      for _, v in ipairs(G.men(group)) do
        if v.x < 150 then W.battle.drive_off(v) elseif not group.order or group.order.x > 100 then K.order(group, { x = 40, y = v.y }) end
      end
    end
  end,
  screen = function(c, w) if not c.told and W.now() >= 300 and K.tagged("armour_attached")[1] then K.clock("The Leman Russ leaves in", 360 - W.now(), w) end end,
})
-- What a vehicle costs less comes back as people on foot.
W.condition("rough_passage", {
  plan = function(forces)
    local saved = 0
    for _, e in ipairs(forces.allied) do if V.is(e.unit) then saved = saved + W.muster.points({ e }) / 2 end end
    if saved < 25 then return end
    for _, e in ipairs(K.force("allied", saved, "rough_passage", { vehicles = 0 })) do forces.allied[#forces.allied + 1] = e end
  end,
  tick = function()
    K.cars(function(v)
      if v.faction ~= "allied" or v.wh.battered then return end
      v.wh.battered, v.health = true, v.health / 2
    end)
  end,
})

local function tanks(army) return W.armies[army].tanks end
local NEAR = 320
W.condition("borrowed_tanks", {
  fits = people_only("axis"),
  plan = function(forces, spec)
    for _, id in ipairs(tanks(spec.sides.axis.army)) do table.insert(forces.allied, { unit = id, n = 1, tag = "borrowed_tanks" }) end
  end,
  -- Until one of them has looked at it from close by.
  blind = function(c, from, to)
    if not (to.wh and to.wh.condition == "borrowed_tanks" and from.faction == "axis") or c.known and c.known[tostring(to.id)] then return false end
    if apart(from, to.x, to.y) > NEAR then return true end
    c.known = c.known or {}
    c.known[tostring(to.id)] = true
    return false
  end,
  sky = function()
    for _, group in ipairs(K.tagged("borrowed_tanks")) do
      for _, v in ipairs(G.men(group)) do
        g.push()
        g.translate(v.x, v.y)
        g.rotate(v.rotation)
        g.setColor(0.7, 0.12, 0.07, 0.75)
        g.polygon("fill", -30, -52, -8, -58, -14, -20, -33, -26)
        g.polygon("fill", 12, 6, 34, 0, 30, 34, 16, 28)
        g.setColor(0.93, 0.9, 0.8, 0.85)
        g.polygon("fill", -4, -46, 14, -46, 10, -30, 0, -30)
        g.pop()
      end
    end
  end,
})

W.condition("too_many_meks", {
  tick = function()
    K.cars(function(v, def) if v.faction == "allied" and not def.mount and not v.wh.extra then v.wh.extra = "backwards" end end)
  end,
})

local ACE = 1.5
W.condition("tank_ace", {
  plan = function(forces)
    for _, e in ipairs(forces.axis) do if e.unit == "leman_russ" and e.n == 1 and not e.call then e.tag = "tank_ace" return end end
    table.insert(forces.axis, { unit = "leman_russ", n = 1, tag = "tank_ace" })
  end,
  on_group_in = function(_, group, e)
    if e.tag ~= "tank_ace" then return end
    for _, v in ipairs(G.men(group)) do v.speed, v.wh.rate, v.name = v.speed * 1.4, 1.25, "The veteran crew" end
    group.name = "The veteran crew"
  end,
  aim = function(_, v) if v.wh and v.wh.condition == "tank_ace" then return ACE end end,
  sky = function()
    for _, group in ipairs(K.tagged("tank_ace")) do
      for _, v in ipairs(G.men(group)) do if v.flagged > 0 then K.label("Veteran crew", v.x, v.y - 95, { 1, 0.45, 0.3 }) end end
    end
  end,
})

W.condition("looted_armour", {
  fits = people_only("allied"),
  plan = function(forces, spec)
    local list, n = tanks(spec.sides.allied.army), 0
    for _, e in ipairs(forces.axis) do
      if V.is(e.unit) then
        e.unit, e.weapon, e.with, n = list[n % #list + 1], nil, nil, n + 1
        e.n = 1
      end
    end
    if n > 0 then return end
    local all = W.muster.points(forces.axis)
    make_room(forces.axis, all - W.muster.item(list[1]).cost)
    table.insert(forces.axis, { unit = list[1], n = 1 })
  end,
})

-- Everybody on foot comes in something that drives. What that costs is taken from the others.
local function driven(car, who)
  local seats = W.muster.item(car).seats
  local function cars(bodies) return ceil(bodies / seats) end
  return {
    plan = function(forces)
      local force = forces.axis
      local all, i = W.muster.points(force), 1
      while force[i] do
        local walks = V.is(force[i].unit) and V.unit({ wh = { unit = force[i].unit } }).walks
        if who == "all" and walks then force[i].unit, force[i].weapon, force[i].with = "boom_buggy", nil, nil end
        i = i + 1
      end
      local function price()
        local n = W.muster.points(force)
        for _, e in ipairs(force) do if on_foot(e) and (who == "all" or W.muster.bodies({ e }) >= 5) then n = n + cars(W.muster.bodies({ e })) * W.muster.item(car).cost end end
        return n
      end
      while #force > 1 and price() > all * 1.05 do table.remove(force) end
    end,
    on_group_in = function(c, group)
      if group.side ~= "axis" or group.kind == "vehicle" then return end
      local men = G.men(group)
      if #men == 0 or men[1].wh.ride or men[1].wh.army ~= W.side("axis").army or who ~= "all" and #men < 5 then return end
      local x, y = G.centre(group)
      for i = 1, cars(#men) do
        local cx, cy = K.free(x + 60, y + (i - 1) * 130)
        local v = W.missions.park("axis", car, cx, cy)
        c.cars = (c.cars or 0) + 1
        for k = (i - 1) * seats + 1, min(#men, i * seats) do V.board(v, men[k]) end
      end
    end,
  }
end
W.condition("armoured_fist", driven("chimera", "sections"))
W.condition("speed_freeks", driven("trukk", "all"))

-- What a campaign does with them is in campaign/money.lua.
local MEKS = { mek = true, big_mek = true }
W.condition("nice_tanks", {
  tick = function(c)
    local meks = {}
    K.everybody(function(s) if MEKS[s.wh.unit] then meks[#meks + 1] = s end end, "allied")
    K.cars(function(v)
      if v.faction ~= "axis" or not v.wh.disabled or v.wh.wrecked then return end
      for _, s in ipairs(meks) do
        if apart(s, v.x, v.y) < 130 then
          local id, x, y, turn = v.wh.unit, v.x, v.y, v.rotation
          V.leave(v)
          local new = W.missions.park("allied", id, x, y)
          new.rotation, new.health = turn, new.maxHealth * 0.5
          c.kept = c.kept or {}
          c.kept[#c.kept + 1] = id
          W.missions.count("kept_vehicles", { unpack(c.kept) })
          K.tell(s.name .. " has got a nice tank going, and it is yours")
          return
        end
      end
    end)
  end,
})

-- Wrecks. --------------------------------------------------------------------------------------------------------------------------------
local INSIDE, WORKS = 95, 15
local guns = K.guns
W.condition("machine_graveyard", {
  every = 0.45,
  start = function(c)
    c.hulls, c.guns = K.laid("machine_graveyard", INSIDE), {}
  end,
  tick = function(c, dt)
    for _, p in ipairs(c.hulls) do
      if not p.gun then
        local by, side = {}, nil
        A.near(p.x, p.y, INSIDE, function(s) if not s.creature and s.moving ~= 1 then by[s.faction], side = true, s.faction end end)
        p.work = side and not (by.allied and by.axis) and (p.work or 0) + dt or 0
        if p.work >= WORKS then
          p.gun = true
          c.guns[#c.guns + 1] = { x = p.x, y = p.y, hp = 260, side = side, a = side == "allied" and 0 or pi, wait = 0 }
          hear("repairSound", p.x, p.y)
          if side == "allied" then K.tell("The gun in the wreck works again") end
        end
      end
    end
    guns.fire(c, dt)
  end,
  on_explosion = guns.hit,
  sky = function(c)
    guns.draw(c, -1e9, 0, 1e9)
    for _, p in ipairs(c.hulls or {}) do if not p.gun and (p.work or 0) > 0.5 then K.label(("Repairing the gun: %d"):format(ceil(WORKS - p.work)), p.x, p.y - 70) end end
  end,
})

local MENDS, AT = 40, 60
local function wreck_label(w, text) K.label(text, w.x, w.y - 80) end
W.condition("spare_parts", {
  every = 0.5,
  tick = function(c, dt)
    for i = #(W.state.vehicles and W.state.vehicles.wrecks or {}), 1, -1 do
      local w = W.state.vehicles.wrecks[i]
      local by
      A.near(w.x, w.y, w.r * 0.8 + AT, function(s)
        if not s.creature and s.moving ~= 1 and s.pinned ~= 1 then by = s end
        return by ~= nil
      end)
      w.mended = by and (w.mended or 0) + dt or 0
      if by and floor(w.mended) % 5 == 0 and floor(w.mended - dt) % 5 ~= 0 then hear("repairSound", w.x, w.y) end
      if w.mended >= MENDS then
        V.clear_wreck(w)
        local v = W.missions.park(by.faction, w.id, w.x, w.y)
        v.health = v.maxHealth * 0.5
        c.mended = (c.mended or 0) + 1
        K.tell(by.faction == "allied" and by.name .. " has repaired a wreck" or "The enemy has repaired a wreck")
      end
    end
  end,
  sky = function()
    for _, w in ipairs(W.state.vehicles and W.state.vehicles.wrecks or {}) do
      if (w.mended or 0) > 0.5 then wreck_label(w, ("Repairing: %d"):format(ceil(MENDS - w.mended))) end
    end
  end,
})

-- A wreck that is hit goes up, or away.
local AWAY = 190
local loaded = K.touchy({
  shots = 0.12, blast = 60,
  make = function() return K.laid("everything_is_loaded", 58) end,
  tick = function(c, dt)
    -- Those that are made in the battle too.
    for _, w in ipairs(W.state.vehicles and W.state.vehicles.wrecks or {}) do
      if not w.loaded then
        w.loaded = true
        c.areas[#c.areas + 1] = { x = w.x, y = w.y, r = 58, id = w.id, army = w.army, origin = w.origin }
      end
    end
    for i = #(c.runs or {}), 1, -1 do
      local m = c.runs[i]
      m.x, m.y = m.x + cos(m.a) * AWAY * dt, m.y + sin(m.a) * AWAY * dt
      K.crush({ x = m.x, y = m.y, r = 48 }, 30, 15)
      if m.x < -100 or m.x > player.endLine + 300 or m.y < -100 or m.y > QM.Camera.height() + 100 then table.remove(c.runs, i) end
    end
  end,
  burst = function(c, p)
    local w = V.wreck_near(p.x, p.y, 12)
    if w then V.clear_wreck(w)
    else for _, o in ipairs(QM.Map.objects({ placed = "condition:" .. W.id("everything_is_loaded"), near = { p.x, p.y, 6 } })) do QM.Map.remove(o.entry) break end end
    if K.rng(2) == 1 then
      c.blown = (c.blown or 0) + 1
      createExplosion(W.id("card_rok"), p.x, p.y)
      return
    end
    c.runs, c.left = c.runs or {}, (c.left or 0) + 1
    table.insert(c.runs, { x = p.x, y = p.y, r = 60, a = K.rng() * 2 * pi, id = p.id or "looted_wagon", army = p.army or "orks", origin = p.origin })
    hear("truckRev1", p.x, p.y)
  end,
  sky = K.draws("runs", function(m)
    local image = W.looks.vehicle(m.army, m.id, m.origin).images._husk
    for i = 1, 4 do K.glow(m.x - cos(m.a) * i * 34, m.y - sin(m.a) * i * 34, 40 + i * 8, 0.2, 0.2, 0.2, 0.5 - i * 0.1) end
    g.setColor(1, 1, 1)
    if image then g.draw(image, m.x, m.y, m.a - pi / 2, 1, 1, image:getWidth() / 2, image:getHeight() / 2) end
  end),
})
W.condition("everything_is_loaded", loaded)

-- Old graves: whatever is heavy goes in and doesn't come out again.
W.condition("sunken_graves", {
  every = 0.2,
  start = function(c)
    c.areas, c.sunk = {}, {}
    local a, b, roads = K.start_of("allied"), K.start_of("axis"), {}
    for _, o in ipairs(QM.Map.occupied()) do if o[2] == "road" then roads[#roads + 1] = o[1] end end
    for _, o in ipairs(QM.Map.objects({ placed = "condition:" .. W.id("sunken_graves") })) do
      for _, r in ipairs(roads) do
        if o.entry.x > r[1] - 40 and o.entry.x < r[3] + 40 and o.entry.y > r[2] - 50 and o.entry.y < r[4] + 50 then QM.Map.remove(o.entry) break end
      end
    end
    for _, p in ipairs(K.laid("sunken_graves", 48)) do
      -- Nobody begins the battle in one.
      if p.y > 0 and p.y < QM.Camera.height() and not K.inside(a, p.x, p.y) and not K.inside(b, p.x, p.y) then c.areas[#c.areas + 1] = p end
    end
  end,
  tick = function(c)
    local function falls(s, car)
      local p = not s.wh.sunk and K.area_at(c.areas, s.x, s.y)
      if not p then return end
      s.wh.sunk, s.speed = { x = s.x, y = s.y }, 0
      c.sunk[#c.sunk + 1] = { x = s.x, y = s.y, r = car and 95 or 75 }
      if car then V.hurt(s, s.maxHealth * 0.2, { kind = "crushed", pen = 3, paced = true, x = s.x, y = s.y }) else K.harm(s, s.maxHealth * 0.2, "crushed") end
      hear("rockDestroyed", s.x, s.y)
      floatyText(s, "It sinks")
    end
    K.cars(function(v) falls(v, true) end)
    K.everybody(function(s) if heavy(s) then falls(s) end end)
    local function stuck(s)
      local at = s.wh.sunk
      if at then s.x, s.y, s.targetx, s.targety = at.x, at.y, at.x, at.y end
    end
    K.cars(function(v)
      stuck(v)
      if v.wh.sunk then v.currentSpeed = 0 end
    end)
    K.everybody(function(s) if s.creature then stuck(s) end end)
  end,
  ground = K.draws("sunk", function(p)
    K.fill(p, { 0.12, 0.09, 0.07, 0.95 })
    K.fill({ x = p.x, y = p.y, r = p.r * 0.75 }, { 0.05, 0.04, 0.03, 0.95 })
  end),
})

-- Somebody who can calm them has to stand by.
local SPEAKS = { enginseer = true }
W.condition("machine_spirits_angry", {
  every = 18,
  tick = function(c)
    local list = {}
    K.cars(function(v, def)
      if v.wh.disabled or def.mount then return end
      local calm = false
      A.near(v.x, v.y, 280, function(s) calm = SPEAKS[s.wh.unit] == true return calm end, v.faction)
      if not calm then list[#list + 1] = v end
    end)
    local v = K.any(list)
    if not v then return end
    -- Whoever is about, on either side.
    local prey = {}
    A.near(v.x, v.y, 620, function(s) if not s.wh.ride then prey[#prey + 1] = s end end)
    K.cars(function(o) if o ~= v and apart(o, v.x, v.y) < 620 then prey[#prey + 1] = o end end)
    local e = K.any(prey)
    if not e then return end
    c.shots, c.last = (c.shots or 0) + 1, { by = v.id, at = e.id }
    floatyText(v, "The machine spirit is angry")
    for i = 0, 3 do
      W.after(i * 0.18, function()
        if e.x > 9000 and e.y > 9000 or v.x > 9000 and v.y > 9000 then return end
        W.shots.shot("wh_heavy_bolter", v.x, v.y, e, true)
        if e.weapon then
          spawnBlood(e)
          A.hurt(e, 14 + K.rng(10), { kind = "vehicle_gun", by = v, pen = 1 })
        else V.hurt(e, 22, { kind = "vehicle_gun", by = v, pen = 2 }) end
      end, "conditions")
    end
  end,
})

-- The crane. Whoever holds its cabin has it take the other side's, and without anybody it takes whatever it finds.
local HOOK, SWINGS = 170, 8
W.condition("magnet_crane", K.held("magnet_crane", {
  name = "The crane's cabin", every = 0.05,
  spots = function()
    local x, y = K.in_the_middle(60)
    return { { x = x, y = y, r = 150 } }
  end,
  tick = function(c, dt)
    local z = c.held[1]
    c.hook = c.hook or { x = z.x, y = z.y, rest = SWINGS }
    local h = c.hook
    h.rest = h.rest - dt
    local v = by_id(h.id)
    if v and (v.dead == 1 or v.wh.wrecked) then v, h.id, h.tx = nil, nil, nil end
    if not v then
      if h.rest > 0 then return end
      h.rest = 2
      local best, near
      K.cars(function(o, def)
        local d = apart(o, z.x, z.y)
        if not def.mount and d < 2200 and (not z.side or o.faction ~= z.side) and (o.wh.lifted or 0) < W.now() and (not near or d < near) then best, near = o, d end
      end)
      if best then h.id, h.tx = best.id, nil end
      return
    end
    local tx, ty = h.tx or v.x, h.ty or v.y
    local d = apart(h, tx, ty)
    local go = min(d, HOOK * dt)
    if d > 1 then h.x, h.y = h.x + (tx - h.x) / d * go, h.y + (ty - h.y) / d * go end
    if not h.tx and d < 16 then
      -- It has it. Off to somewhere else: for whoever holds the cabin, back to where they came from.
      h.tx = max(500, min(player.endLine - 200, v.x + (z.side and (v.faction == "allied" and -1 or 1) or K.any({ -1, 1 })) * (700 + 500 * K.rng())))
      h.ty = 150 + K.rng() * (QM.Camera.height() - 300)
      h.tx, h.ty = K.free(h.tx, h.ty)
      floatyText(v, "The crane has it")
      hear("metalSlam", v.x, v.y)
    elseif h.tx then
      v.x, v.y, v.targetx, v.targety, v.currentSpeed, v.wh.stalled = h.x, h.y, h.x, h.y, 0, W.now() + 0.5
      v.flagged = max(v.flagged or 0, 2)                      -- up there everybody sees it
      if d < 5 then
        v.wh.post, v.wh.there, v.wh.lifted, c.moved = { x = v.x, y = v.y }, true, W.now() + 60, (c.moved or 0) + 1
        local group = G.of(v)
        if group then group.order = nil end
        h.id, h.tx, h.rest = nil, nil, 25
        V.hurt(v, 70, { kind = "fall", pen = 3, paced = true, x = v.x, y = v.y })
        hear("metalSlam", v.x, v.y)
      end
    end
  end,
  sky = function(c)
    local h, z = c.hook, c.held and c.held[1]
    if not h then return end
    local dx, dy = h.x - z.x, h.y - 60 - z.y
    g.push()
    g.translate(z.x, z.y)
    g.rotate(math.atan2(dy, dx))
    K.tiled("crane_boom", 0, -13, math.sqrt(dx * dx + dy * dy) + 10, 13)
    g.pop()
    W.missions.picture("crane_cabin", z.x, z.y, math.atan2(dy, dx))
    g.setColor(0.12, 0.12, 0.12)
    g.setLineWidth(3)
    g.line(h.x, h.y - 60, h.x, h.y)
    W.missions.picture("crane_magnet", h.x, h.y)
  end,
}))
