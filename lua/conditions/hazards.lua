-- Conditions in which something strikes, burns, falls or drives over people. What stands in the way or hides is in terrain.lua.
local W = MnB40k
local A = W.army
local K = W.conditions.kit
local floor, ceil, max, min, sin, cos, sqrt, pi, abs = math.floor, math.ceil, math.max, math.min, math.sin, math.cos, math.sqrt, math.pi, math.abs
local g = love.graphics
local apart, harm = K.apart, K.harm

local function high() return QM.Camera.height() end
local function blast(id, x, y) createExplosion(W.id(id), x, y) end
--- An explosion a little later, without the sound and the picture of a shell.
local function soon(seconds, id, x, y) W.cards.kit.later(seconds, "blast", { explosion = id, x = x, y = K.on_map(y), quiet = true }) end
local function hear(name, x, y) W.cards.kit.hear(name, x, y) end
--- How far a spot is from the edge of an area, 0 inside.
function K.off_by(p, x, y)
  local b = p.box
  if not b then return max(0, sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2) - p.r) end
  return sqrt(max(b[1] - x, 0, x - b[3]) ^ 2 + max(b[2] - y, 0, y - b[4]) ^ 2)
end

local BEYOND = 220                       -- pixels, so that whoever follows a leader is out of it as well
--- The machine's groups leave an area where something is about to happen, and stay away for so many seconds.
local function clear_out(p, seconds)
  local b, G = p.box, W.groups
  for _, side in ipairs(K.SIDES) do
    for _, group in ipairs(W.director.leads(side) and not W.missions.unaware(side) and G.all(side) or {}) do
      local x, y = G.centre(group)
      if x and not group.hand and (group.still or 0) < W.now() and K.off_by(p, x, y) < BEYOND * 0.7 then
        local ways = { { b[1] - BEYOND, y, x - b[1] }, { b[3] + BEYOND, y, b[3] - x }, { x, b[2] - BEYOND, y - b[2] }, { x, b[4] + BEYOND, b[4] - y } }
        table.sort(ways, function(a, c) return a[3] < c[3] end)
        for _, way in ipairs(ways) do
          if way[1] > 60 and way[1] < player.endLine and way[2] > 50 and way[2] < high() - 50 then
            G.order(group, { x = way[1], y = way[2], run = true })
            group.still = W.now() + seconds
            break
          end
        end
      end
    end
  end
end

-- A bell: a few tones that fade at different speeds, made once.
local bell
function K.bell()
  if not bell then
    local rate, long = 22050, 2.4
    local data = love.sound.newSoundData(floor(rate * long), rate, 16, 1)
    for i = 0, data:getSampleCount() - 1 do
      local t, v = i / rate, 0
      for k, tone in ipairs({ 1, 2, 2.4, 3, 4.5 }) do v = v + sin(2 * pi * 330 * tone * t) * math.exp(-t * (1 + k)) / k end
      data:setSample(i, max(-1, min(1, v * 0.4)))
    end
    bell = love.audio.newSource(data, "static")
  end
  local one = bell:clone()
  one:setVolume(0.5 * (player.option_volume and min(1, player.option_volume / 100) or 1))
  one:play()
end

-- What comes down on a spot. --------------------------------------------------------------------------------------------------
--- first, every, warn = seconds. spot(c) says where: an area with whatever else hit(c, h) and shows(h, k, c) want to know, or nil
--- for nothing this time. shows draws the warning on the ground, k from 0 to 1. c.hits counts them. rate(c): how fast the time runs.
function K.strikes(def)
  local more = def.tick
  def.every_, def.every = def.every, 0.25
  function def.tick(c, dt)
    c.due = c.due or {}
    c.next = (c.next or def.first or def.every_) - dt
    if c.next <= 0 then
      c.next = c.next + def.every_
      local h = def.spot(c)
      if h then
        h.from, h.at = W.now(), W.now() + def.warn
        c.due[#c.due + 1] = h
        if def.warns then def.warns(c, h) end
      end
    end
    for i = #c.due, 1, -1 do
      local h = c.due[i]
      if W.now() >= h.at then
        table.remove(c.due, i)
        c.hits = (c.hits or 0) + 1
        def.hit(c, h)
      end
    end
    if more then more(c, dt) end
  end
  local ground = def.ground
  local due = K.draws("due", function(h, c) (def.shows or K.warning)(h, min(1, (W.now() - h.from) / def.warn), c) end)
  function def.ground(c, ...)
    if ground then ground(c, ...) end
    due(c, ...)
  end
  return def
end
--- A red area that fills up until it happens.
function K.warning(h, k)
  local on = 0.5 + 0.5 * sin(W.now() * 9)
  K.fill(h, { 1, 0.22, 0.12, 0.08 + 0.16 * k })
  g.setColor(1, 0.3, 0.18, 0.5 + 0.5 * on)
  g.setLineWidth(3)
  if h.box then g.rectangle("line", h.box[1], h.box[2], h.box[3] - h.box[1], h.box[4] - h.box[2])
  else
    g.circle("line", h.x, h.y, h.r)
    g.circle("line", h.x, h.y, h.r * (1 - k))
  end
end

-- The tallest: monsters and walkers, then masts, then whatever else drives.
local function tallest(c)
  local best, tall
  local function look(it, n) if not tall or n > tall then best, tall = it, n end end
  K.cars(function(v, def) look({ id = v.id, x = v.x, y = v.y }, (def.walks and 3 or 1) + def.r / 1000) end)
  K.everybody(function(s)
    local unit = A.unit(s)
    look({ id = s.id, x = s.x, y = s.y }, (unit.monster and 3 or 0) + (unit.scale or 1) / 10)
  end)
  for _, m in ipairs(c.masts) do look({ x = m.x, y = m.y }, 2) end
  return best
end
local function by_id(id) return id and (A.by_id(id) or W.cards.vehicle_by_id(id)) end
W.condition("lightning_storm", K.strikes({
  every = 40, warn = 2.5,
  start = function(c) c.masts = K.areas(3, 40, 0.25, 0.75) end,
  spot = function(c)
    local h = tallest(c)
    h.r = 110
    return h
  end,
  hit = function(c, h)
    local it = by_id(h.id)
    if it and it.x < 9999 then h.x, h.y = it.x, it.y end
    if it and it.weapon then harm(it, 90, "lightning")
    elseif it and it.wh then W.vehicles.hurt(it, 140, { kind = "lightning", pen = 3, paced = true, x = it.x, y = it.y }) end
    A.near(h.x, h.y, h.r, function(s) if s ~= it then harm(s, 45, "lightning") end end)
    c.bolt = { x = h.x, y = h.y, at = W.now(), id = h.id }
    hear("farShot", h.x, h.y)
  end,
  tick = function(c) for _, h in ipairs(c.due) do local it = by_id(h.id) if it and it.x < 9999 then h.x, h.y = it.x, it.y end end end,
  ground = K.draws("masts", function(m)
    g.setColor(0.2, 0.2, 0.22)
    g.setLineWidth(5)
    g.line(m.x - 22, m.y + 20, m.x, m.y - 6, m.x + 22, m.y + 20)
    g.line(m.x, m.y - 6, m.x, m.y + 26)
    K.picture("radarBase2", m.x, m.y, 46)
    g.setColor(1, 0.2, 0.1, 0.5 + 0.5 * sin(W.now() * 4))
    g.circle("fill", m.x, m.y - 6, 4)
  end),
  shows = function(h, k)
    g.setColor(0.7, 0.85, 1, 0.3 + 0.5 * abs(sin(W.now() * 23)) * k)
    g.setLineWidth(2)
    g.circle("line", h.x, h.y, h.r)
  end,
  lights = function(c)
    local b = c.bolt
    local t = b and W.now() - b.at or 9
    if t > 0.7 then return end
    g.setBlendMode("add")
    K.glow(b.x, b.y, 520, 0.6, 0.75, 1, 0.8 * (1 - t / 0.7))
    g.setBlendMode("alpha")
    local x, y, line = b.x + 130, b.y - 900, {}
    for i = 0, 14 do
      line[#line + 1], line[#line + 2] = x + (b.x - x) * i / 14 + (i % 14 == 0 and 0 or 34 * sin(i * 5 + floor(t * 20) * 3)), y + (b.y - y) * i / 14
    end
    g.setColor(0.7, 0.85, 1, 1 - t / 0.7)
    g.setLineWidth(9)
    g.line(line)
    g.setColor(1, 1, 1, 1 - t / 0.7)
    g.setLineWidth(3)
    g.line(line)
  end,
}))

W.condition("orbital_debris", K.strikes({
  first = 25, every = 60, warn = 5,
  spot = function()
    local x, y = K.spot(0.12, 0.88)
    return { x = x, y = y, r = 135 }
  end,
  hit = function(_, h)
    blast("card_basilisk", h.x, h.y)
    K.crush({ x = h.x, y = h.y, r = 60 }, 250, 200)
    QM.Fire.start(h.x, h.y, { size = 5, time = 20 })
  end,
  shows = function(h, k)
    g.setColor(0, 0, 0, 0.2 + 0.45 * k)
    g.ellipse("fill", h.x, h.y, 40 + (h.r - 40) * k, (40 + (h.r - 40) * k) * 0.8)
  end,
  sky = function(c)
    for _, h in ipairs(c.due or {}) do
      local left = h.at - W.now()
      if left < 1 and left > 0 then
        local x, y = h.x - 420 * left, h.y - 900 * left
        g.setBlendMode("add")
        for i = 1, 6 do K.glow(x - i * 18, y - i * 40, 60 - i * 6, 1, 0.55, 0.15, 0.6) end
        g.setBlendMode("alpha")
        g.setColor(0.25, 0.25, 0.28)
        g.polygon("fill", x - 38, y - 12, x - 10, y - 40, x + 32, y - 20, x + 40, y + 16, x + 4, y + 34, x - 30, y + 22)
      end
    end
  end,
}))

W.condition("somebody_elses_guns", K.strikes({
  every = 90, warn = 3,
  spot = function()
    local at = K.place("objective_b")
    return { x = at.x + K.either(180), y = K.on_map(at.y + K.either(180)), r = 230 }
  end,
  hit = function(c, h)
    for i = 0, 3 do soon(i * 0.8, "card_lobba", h.x + K.either(170), h.y + K.either(170)) end
    c.shells = (c.shells or 0) + 4
  end,
}))

local TERRACES = 6
W.condition("quarry_blast", K.strikes({
  first = 60, every = 60, warn = 8,
  spot = function(c)
    c.row = (c.row or 0) + 1
    if c.row > TERRACES then return end
    local h = high() / TERRACES
    return { box = { 380, (c.row - 1) * h, player.endLine - 60, c.row * h }, row = c.row }
  end,
  warns = function() K.tell("A terrace of the quarry is about to be blown up") end,
  hit = function(_, h)
    local b = h.box
    for x = b[1] + 60, b[3], 170 do soon((x - b[1]) / 2600, "card_rok", x + K.either(40), (b[2] + b[4]) / 2 + K.either((b[4] - b[2]) / 4)) end
  end,
}))

local GAUGE, PIPES = 20, 9
W.condition("pressure_rising", K.strikes({
  first = 100, every = 120, warn = GAUGE,
  start = function(c)
    c.pipes = {}
    for i = 1, PIPES do c.pipes[i] = { x = player.endLine * (0.1 + 0.8 * (i - 0.5) / PIPES), y = high() * (i % 2 == 0 and 0.36 or 0.62), r = 60 } end
  end,
  spot = function(c)
    local i
    repeat i = K.rng(PIPES) until i ~= c.last
    c.last = i
    return { x = c.pipes[i].x, y = c.pipes[i].y, r = 150 }
  end,
  warns = function() K.tell("The pressure in a pipe is rising") end,
  hit = function(_, h)
    blast("card_burna", h.x, h.y)
    K.crush({ x = h.x, y = h.y, r = h.r }, 60, 60, "fire")
    for i = 0, 4 do QM.Fire.start(h.x + cos(i * 1.26) * 75, h.y + sin(i * 1.26) * 75, { size = 9, time = 45 }) end
  end,
  ground = function(c)
    for i, p in ipairs(c.pipes or {}) do
      local n = c.pipes[i + 1]
      for _, pass in ipairs({ { 22, 0.22, 0.2, 0.17 }, { 13, 0.42, 0.36, 0.26 }, { 3, 0.6, 0.54, 0.42 } }) do
        g.setLineWidth(pass[1])
        g.setColor(pass[2], pass[3], pass[4])
        if n then
          local mx = (p.x + n.x) / 2
          g.line(p.x, p.y, mx, p.y, mx, n.y, n.x, n.y)
        end
        if i == 1 then g.line(-200, p.y, p.x, p.y) elseif i == PIPES then g.line(p.x, p.y, player.endLine + 700, p.y) end
      end
    end
  end,
  sky = K.draws("pipes", function(p, c)
    local k = 0.15 + 0.04 * sin(W.now() + p.x)
    for _, h in ipairs(c.due or {}) do if h.x == p.x then k = min(1, 0.3 + 0.7 * (W.now() - h.from) / GAUGE) end end
    g.setColor(0.1, 0.1, 0.1)
    g.circle("fill", p.x, p.y, 25)
    g.setColor(0.9, 0.9, 0.85)
    g.circle("fill", p.x, p.y, 20)
    g.setColor(0.85, 0.15, 0.1)
    g.arc("fill", p.x, p.y, 20, 0, pi / 4)
    local a = -pi * 1.25 + k * pi * 1.5
    g.setLineWidth(3)
    g.setColor(0.1, 0.1, 0.1)
    g.line(p.x, p.y, p.x + cos(a) * 17, p.y + sin(a) * 17)
  end),
}))

-- The station in parts. Each explosion fills the cup a little.
local BREACH, WIDE = 100, 640
W.condition("hull_breach", {
  every = 0.5,
  start = function(c) c.cup = 20 end,
  on_explosion = function(c) c.cup = (c.cup or 0) + 4 end,
  tick = function(c, dt)
    c.cup = c.cup + 0.8 * dt
    if c.part and W.now() >= c.at then
      local p = c.part
      c.part, c.empty, c.till = nil, p, W.now() + 8
      K.everybody(function(s) if K.inside(p, s.x, s.y) then harm(s, 1e4, "vacuum") end end)
      hear("steamSound", (p.box[1] + p.box[3]) / 2, (p.box[2] + p.box[4]) / 2)
    end
    if c.empty and W.now() > c.till then c.empty = nil end
    if c.cup < BREACH or c.part then return end
    c.cup = 0
    -- A part with somebody in it.
    local s = K.any(A.all(K.any(K.SIDES)))
    if not s then return end
    local x, y = s.x - s.x % WIDE, s.y < high() / 2 and 0 or high() / 2
    c.part, c.at, c.breaches = { box = { x, y, x + WIDE, y + high() / 2 } }, W.now() + 10, (c.breaches or 0) + 1
    K.tell("Hull breach: leave the red area")
    clear_out(c.part, 14)
    W.sounds.play("alarm", 0.7)
  end,
  ground = function(c)
    if c.part then K.warning(c.part, 1 - (c.at - W.now()) / 10) end
    if c.empty then K.fill(c.empty, { 0, 0, 0.03, 0.75 }) end
  end,
  sky = function(c)
    if not c.part then return end
    local b = c.part.box
    for i = 0, 3 do
      local x, y = i % 2 == 0 and b[1] + 30 or b[3] - 30, i < 2 and b[2] + 30 or b[4] - 30
      K.glow(x, y, 130, 1, 0.1, 0.05, 0.6 * max(0, sin(W.now() * 7 + i * pi / 2)))
    end
    K.label(("%d"):format(max(0, ceil(c.at - W.now()))), (b[1] + b[3]) / 2, (b[2] + b[4]) / 2, { 1, 0.3, 0.2 })
  end,
})

local CLAMPS, STRIP = 15, 250
W.condition("docking_claws", {
  every = 0.5,
  start = function(c) c.at, c.top = 300, K.rng(2) == 1 end,
  tick = function(c)
    if c.docked or W.now() < c.at - CLAMPS then return end
    c.strip = c.strip or { box = { -200, c.top and -20 or high() - STRIP, player.endLine + 400, c.top and STRIP or high() + 20 } }
    if not c.told then
      c.told = true
      K.tell(c.top and "A ship is about to dock along the upper edge" or "A ship is about to dock along the lower edge")
      clear_out(c.strip, CLAMPS)
    end
    if W.now() < c.at then return end
    c.docked = true
    K.crush(c.strip, 1e4, 1e4)
    local b, gone = c.strip.box, {}
    for _, o in ipairs(QM.Map.occupied()) do if o[2] ~= "road" and o[1][2] < b[4] - 40 and o[1][4] > b[2] + 40 then gone[#gone + 1] = o[3] end end
    for _, e in ipairs(gone) do QM.Map.remove(e) end
    QM.Obstacles.add({ box = b }, W.id("docking_claws"))
    QM.Sounds.play("metalSlam", 0.9)
  end,
  stop = function() QM.Obstacles.clear(W.id("docking_claws")) end,
  ground = function(c) if c.strip and not c.docked then K.warning(c.strip, 1 - (c.at - W.now()) / CLAMPS) end end,
  sky = function(c)
    if not c.strip then return end
    local b, k = c.strip.box, c.docked and 0 or min(1, (c.at - W.now()) / CLAMPS)
    local dy = (c.top and -1 or 1) * k * (STRIP + 120)
    if k > 0.9 then return end
    g.setColor(0.2, 0.22, 0.25)
    g.rectangle("fill", b[1], b[2] + dy, b[3] - b[1], b[4] - b[2])
    local edge = (c.top and b[4] or b[2]) + dy
    g.setColor(0.33, 0.35, 0.38)
    g.rectangle("fill", b[1], edge - 14, b[3] - b[1], 28)
    for x = 200, player.endLine, 420 do
      g.setColor(0.14, 0.15, 0.17)
      g.rectangle("fill", x, b[2] + dy + 40, 260, STRIP - 90)
      g.setColor(0.75, 0.6, 0.15)
      g.polygon("fill", x + 90, edge, x + 170, edge, x + 150, edge + (c.top and 30 or -30), x + 110, edge + (c.top and 30 or -30))
    end
  end,
  screen = function(c, w) if not c.docked and c.at and W.now() < c.at then K.clock("The ship docks in", c.at - W.now(), w) end end,
})

-- Explosions are counted, and then the bell rings.
local ENOUGH, FALLS = 24, 12
W.condition("avalanche_bell", {
  every = 0.5,
  on_explosion = function(c) if not c.at then c.n = (c.n or 0) + 1 end end,
  tick = function(c)
    if not c.at and (c.n or 0) >= ENOUGH then
      local x = K.middle(K.any(K.SIDES)) or player.endLine / 2
      local wide = min(900, player.endLine / 8)
      c.n, c.at, c.part = 0, W.now() + FALLS, { box = { max(400, x - wide), 0, min(player.endLine - 100, x + wide), high() * 0.62 } }
      K.tell("The bell: an avalanche is coming down")
      clear_out(c.part, FALLS)
      K.bell()
    elseif c.at and W.now() >= c.at then
      K.crush(c.part, 130, 150, "snow")
      c.areas = c.areas or {}
      table.insert(c.areas, c.part)
      c.at, c.part, c.fallen = nil, nil, (c.fallen or 0) + 1
      QM.Sounds.play("rockDestroyed", 0.9)
    elseif c.at and floor(c.at - W.now()) % 3 == 0 and c.rung ~= floor(c.at - W.now()) then
      c.rung = floor(c.at - W.now())
      K.bell()
    end
  end,
  hold = function(c, s) return K.area_at(c.areas, s.x, s.y) and "in_the_snow" or nil end,
  ground = function(c, ...)
    K.draws("areas", function(p) K.fill(p, { 0.9, 0.93, 0.97, 0.75 }) end)(c, ...)
    if c.part then K.warning(c.part, 1 - (c.at - W.now()) / FALLS) end
  end,
  screen = function(c, w)
    if c.at then K.clock("Avalanche in", c.at - W.now(), w)
    elseif (c.n or 0) >= ENOUGH / 2 then
      g.setFont(QM.UI.font(18))
      g.setColor(1, 0.85, 0.35)
      g.printf("The snow above is loose", 0, 56, w, "center")
    end
  end,
})
K.buff("in_the_snow", { name = "Deep snow", move_bonus = -40 })

-- What catches fire or goes off. ----------------------------------------------------------------------------------------------
local function flame_gun(s)
  local gun = s.weapon and W.weapons[tostring(s.weapon.tag):match("^wh_(.+)$") or ""]
  return gun ~= nil and gun.damage == "fire"
end
--- Things that go up: make(c) gives c.areas, and burst(c, p) happens to one that has been lit, a moment later. heat = how near a
--- fire has to be, blast = and an explosion, shots = the chance that a shot that passes over it does it. A flame always does.
function K.touchy(def)
  local more = def.tick
  def.every = 0.3
  function def.start(c)
    c.areas = def.make(c)
    c.lit = {}
  end
  local function light(c, p)
    if p.off or p.lit then return end
    p.lit = W.now() + 0.35
  end
  function def.tick(c, dt)
    for _, p in ipairs(c.areas) do
      if not p.off and p.lit and W.now() >= p.lit then
        p.off = true
        c.burst = (c.burst or 0) + 1
        def.burst(c, p)
      elseif not p.off and def.heat then
        for _, f in ipairs(player.fire) do if K.off_by(p, f.x, f.y) <= def.heat then light(c, p) break end end
      end
    end
    if def.heat then
      K.everybody(function(s)
        if s.onFire ~= 1 then return end
        for _, p in ipairs(c.areas) do if K.off_by(p, s.x, s.y) <= def.heat then light(c, p) end end
      end)
    end
    if more then more(c, dt) end
  end
  function def.on_soldier_fired(c, s, target)
    local flame, dx, dy = flame_gun(s), target.x - s.x, target.y - s.y
    local long = max(1, dx * dx + dy * dy)
    for _, p in ipairs(c.areas or {}) do
      if not p.off then
        local px, py = p.x or (p.box[1] + p.box[3]) / 2, p.y or (p.box[2] + p.box[4]) / 2
        local t = max(0, min(1, ((px - s.x) * dx + (py - s.y) * dy) / long))
        if K.off_by(p, s.x + dx * t, s.y + dy * t) <= (flame and 20 or 0) and (flame or def.shots and K.rng() < def.shots) then light(c, p) end
      end
    end
  end
  function def.on_explosion(c, x, y)
    for _, p in ipairs(def.blast and c.areas or {}) do if K.off_by(p, x, y) <= def.blast then light(c, p) end end
  end
  return def
end
-- Takes away what a condition's table has put there.
local function unlay(id, p)
  for _, o in ipairs(QM.Map.objects({ placed = "condition:" .. W.id(id), near = { p.x, p.y, 6 } })) do return QM.Map.remove(o.entry) end
  return false
end

W.condition("promethium_leak", K.touchy({
  heat = 25, blast = 60, shots = 0.12,
  make = function() return K.laid("promethium_leak", 55) end,
  burst = function(_, p)
    unlay("promethium_leak", p)
    for i = 0, 3 do QM.Fire.start(p.x + cos(i * 1.6) * 38, p.y + sin(i * 1.6) * 38, { size = 9, time = 40 }) end
    hear("flamerSound", p.x, p.y)
  end,
}))

W.condition("unexploded", K.touchy({
  shots = 0.2, blast = 75,
  make = function()
    local out = {}
    for _, o in ipairs(player.placeables) do if o.name == "uxoSprite" then out[#out + 1] = { x = o.x, y = o.y, r = 22 } end end
    return out
  end,
  tick = function(c)
    for _, p in ipairs(c.areas) do
      local there = false
      for _, o in ipairs(p.off and {} or player.placeables) do there = there or o.name == "uxoSprite" and abs(o.x - p.x) < 3 and abs(o.y - p.y) < 3 end
      if not there then p.off = true end
    end
  end,
  burst = function(_, p)
    for i = #player.placeables, 1, -1 do
      local o = player.placeables[i]
      if o.name == "uxoSprite" and abs(o.x - p.x) < 3 and abs(o.y - p.y) < 3 then table.remove(player.placeables, i) end
    end
    blast("card_lobba", p.x, p.y)
  end,
}))

local function burnt(id)
  return function(_, p)
    if not unlay(id, p) then return end
    QM.Map.place("decal", p.x, p.y, { image = "plant_destroyed" })
    QM.Fire.start(p.x, p.y, { size = 6, time = 14 })
  end
end
W.condition("overgrown", K.touchy({
  heat = 45, blast = 30,
  make = function() return K.laid("overgrown", 50) end,
  burst = burnt("overgrown"),
}))
W.condition("hungry_plants", K.touchy({
  heat = 20, blast = 20,
  make = function() return K.laid("hungry_plants", 45) end,
  burst = burnt("hungry_plants"),
}))

W.condition("full_tanks", K.touchy({
  heat = 25, blast = 45, shots = 0.05,
  make = function()
    local out = K.areas(8, 62, 0.16, 0.84)
    for _, p in ipairs(out) do QM.Obstacles.add({ x = p.x, y = p.y, r = p.r }, W.id("full_tanks")) end
    return out
  end,
  burst = function(_, p)
    blast("card_rok", p.x, p.y)
    K.crush({ x = p.x, y = p.y, r = 260 }, 170, 250, "fire")
    for i = 1, 5 do for _, way in ipairs({ -1, 1 }) do soon(i * 0.16, "card_basilisk", p.x + way * i * 115, p.y + K.either(70)) end end
    for i = 0, 6 do QM.Fire.start(p.x + (i - 3) * 110, p.y + K.either(90), { size = 10, time = 50 }) end
    QM.Obstacles.clear(W.id("full_tanks"))
  end,
  stop = function() QM.Obstacles.clear(W.id("full_tanks")) end,
  sky = K.draws("areas", function(p)
    g.setColor(0, 0, 0, 0.4)
    g.circle("fill", p.x + 9, p.y + 11, p.r)
    for i = 0, 4 do
      g.setColor(0.42 + i * 0.05, 0.39 + i * 0.05, 0.33 + i * 0.05)
      g.circle("fill", p.x - i * 3, p.y - i * 3, p.r - i * 11)
    end
    g.setColor(0.8, 0.3, 0.1)
    g.setLineWidth(5)
    g.circle("line", p.x, p.y, p.r - 6)
    g.polygon("fill", p.x - 3, p.y - 21, p.x + 15, p.y + 11, p.x - 21, p.y + 11)
  end),
}))

local BARN = 200
W.condition("grain_dust", K.touchy({
  heat = 0, blast = 0,
  make = function()
    local out = {}
    for i = 1, 5 do
      local x, y = K.spot(0.14 + 0.12 * i, 0.22 + 0.12 * i)
      local e = QM.Map.place("barn", x, y, { id = W.id("grain_dust") })
      if e then out[#out + 1] = { box = QM.Map.footprint(e, "buildings") } end
    end
    return out
  end,
  burst = function(_, p)
    local b = p.box
    local x, y = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
    for _, o in ipairs(QM.Map.objects({ placed = W.id("grain_dust"), list = "buildings" })) do
      local f = QM.Map.footprint(o.entry, "buildings")
      if f and abs(f[1] - b[1]) < 5 and abs(f[2] - b[2]) < 5 then QM.Map.remove(o.entry) break end
    end
    K.crush(p, BARN, BARN, "blast")
    for i = 0, 5 do soon(i * 0.09, "card_rok", b[1] + (b[3] - b[1]) * K.rng(), b[2] + (b[4] - b[2]) * K.rng()) end
    for i = 0, 3 do QM.Fire.start(x + K.either(90), y + K.either(60), { size = 8, time = 30 }) end
  end,
  sky = K.draws("areas", function(p)
    for i = 1, 9 do
      local t = W.now() * 0.05 + i * 0.37
      K.glow(p.box[1] + (p.box[3] - p.box[1]) * (t % 1), p.box[2] + (p.box[4] - p.box[2]) * (i * 0.618 % 1), 45, 0.85, 0.72, 0.35, 0.22)
    end
  end),
}))

-- Explosions that come to nothing. A round that lies there may go off when nobody expects it.
local DUD, LATER = 4, 40
local go_off
W.condition("duds", {
  every = 0.5,
  tick = function(c)
    for i = #(c.duds or {}), 1, -1 do
      local d = c.duds[i]
      if d.at and W.now() >= d.at then
        table.remove(c.duds, i)
        c.late = (c.late or 0) + 1
        go_off(d.tag, d.x, d.y)
      end
    end
  end,
  ground = K.draws("duds", function(d) K.picture("uxoSprite", d.x, d.y, 30, d.x) end),
})
W.on("ready", function()
  -- CUSTOM: whether an explosion happens at all. QM checked: nothing is asked before one. A helper could be:
  -- QM.Ordnance.before_blast(fn(tag, x, y), owner), false for a dud.
  local bang = createExplosion
  go_off = bang
  function _G.createExplosion(tag, x, y, ...)
    local c = W.state.battle and not W.state.result and W.conditions.state("duds")
    if c and c.on and type(x) == "number" and K.rng(DUD) == 1 then
      c.duds = c.duds or {}
      table.insert(c.duds, { tag = tag, x = x, y = y, r = 20, at = K.rng(100) <= 40 and W.now() + 8 + K.rng(LATER) or nil })
      -- Whoever asked for it looks at the explosion he has made, so there is one that does nothing.
      return bang(W.id("dud"), x, y, ...)
    end
    return bang(tag, x, y, ...)
  end
end, "conditions_duds")

-- Nobody knows where they are until one has gone off.
W.condition("old_minefield", {
  every = 0.15,
  start = function(c)
    c.mines, c.signs = {}, {}
    for i, p in ipairs(K.areas(5, 210, 0.2, 0.84)) do
      for k = 1, 9 do table.insert(c.mines, { x = p.x + cos(k * 2.4) * 66 * sqrt(k), y = K.on_map(p.y + sin(k * 2.4) * 62 * sqrt(k)), r = 20 }) end
      for k = 0, 2 do c.signs[#c.signs + 1] = { x = p.x + cos(k * 2.1 + i) * 235, y = K.on_map(p.y + sin(k * 2.1 + i) * 225), r = 20 } end
    end
  end,
  tick = function(c)
    local hit
    local function look(s) local m = not hit and K.area_at(c.mines, s.x, s.y) if m then hit = m end end
    K.everybody(look)
    K.cars(look)
    if not hit then return end
    for i, m in ipairs(c.mines) do if m == hit then table.remove(c.mines, i) break end end
    blast("card_mine", hit.x, hit.y)
    c.gone = (c.gone or 0) + 1
    table.sort(c.mines, function(a, b) return apart(a, hit.x, hit.y) < apart(b, hit.x, hit.y) end)
    for i = 1, min(3, #c.mines) do c.mines[i].shown = true end
  end,
  ground = function(c, ...)
    K.draws("signs", function(p)
      g.setColor(0.35, 0.25, 0.15)
      g.rectangle("fill", p.x - 3, p.y - 4, 6, 26)
      g.setColor(0.85, 0.78, 0.6)
      g.rectangle("fill", p.x - 22, p.y - 24, 44, 24)
      g.setColor(0.7, 0.1, 0.05)
      g.setLineWidth(3)
      g.line(p.x - 8, p.y - 19, p.x + 8, p.y - 5)
      g.line(p.x + 8, p.y - 19, p.x - 8, p.y - 5)
    end)(c, ...)
    K.draws("mines", function(m)
      if not m.shown then return end
      g.setColor(0.2, 0.22, 0.18)
      g.circle("fill", m.x, m.y, 11)
      g.setColor(1, 0.3, 0.2, 0.9)
      g.setLineWidth(2)
      g.polygon("line", m.x, m.y - 21, m.x + 19, m.y + 13, m.x - 19, m.y + 13)
    end)(c, ...)
  end,
})

W.condition("live_pylons", {
  every = 0.25,
  start = function(c)
    c.pylons = {}
    for i = 1, 8 do
      local x, y = K.free(player.endLine * (0.1 + 0.1 * i), high() * (0.5 + 0.24 * sin(i * 1.7)))
      c.pylons[i] = { x = x, y = y, r = 190, hp = 160 }
    end
  end,
  on_explosion = function(c, x, y) for _, p in ipairs(c.pylons or {}) do if apart(p, x, y) < 95 then p.hp = p.hp - 160 end end end,
  tick = function(c, dt)
    for _, p in ipairs(c.pylons) do
      if p.hp > 0 then K.cars(function(v) if apart(v, p.x, p.y) < 48 then p.hp = 0 end end) end
      if p.hp <= 0 and not p.till then
        p.till = W.now() + 10
        hear("zap", p.x, p.y)
        K.tell("A pylon has come down")
      end
      if p.till and W.now() < p.till then
        A.near(p.x, p.y, p.r, function(s) harm(s, 18 * dt, "shock") end)
        K.cars(function(v) if apart(v, p.x, p.y) < p.r then W.vehicles.hurt(v, 14 * dt, { kind = "shock", pen = 3, paced = true }) end end)
      end
    end
  end,
  ground = K.draws("pylons", function(p)
    if not (p.till and W.now() < p.till) then return end
    K.fill(p, { 0.4, 0.65, 1, 0.16 })
    g.setLineWidth(2)
    for i = 1, 9 do
      local a, x, y, line = i * 0.7 + floor(W.now() * 12) * 1.3, p.x, p.y, { p.x, p.y }
      for _ = 1, 5 do
        a = a + sin(x + y) * 0.7
        x, y = x + cos(a) * p.r / 5.5, y + sin(a) * p.r / 5.5
        line[#line + 1], line[#line + 2] = x, y
      end
      g.setColor(0.7, 0.88, 1, 0.8)
      g.line(line)
    end
  end),
  sky = function(c)
    for i, p in ipairs(c.pylons or {}) do
      local n = c.pylons[i + 1]
      g.setColor(0.1, 0.1, 0.1, 0.85)
      g.setLineWidth(1.5)
      if n and not p.till and not n.till then
        for _, off in ipairs({ -16, 0, 16 }) do g.line(p.x, p.y + off, (p.x + n.x) / 2, (p.y + n.y) / 2 + off + 14, n.x, n.y + off) end
      end
      g.setColor(0.32, 0.33, 0.35)
      g.setLineWidth(5)
      if p.till then g.line(p.x - 10, p.y, p.x + 90, p.y + 24) g.line(p.x + 70, p.y - 4, p.x + 58, p.y + 40)
      else
        g.line(p.x - 14, p.y + 14, p.x + 14, p.y - 14)
        g.line(p.x + 14, p.y + 14, p.x - 14, p.y - 14)
        g.line(p.x, p.y - 26, p.x, p.y + 26)
      end
    end
  end,
})

-- Bodies as a battle leaves them: they burn and are eaten like any others. Somebody who stands at one for a while finds something.
local SEARCH = 3
W.condition("yesterdays_dead", {
  every = 0.5,
  start = function(c)
    c.bodies = {}
    local looks = {}
    for i, side in ipairs(K.SIDES) do
      local army = W.side(side).army
      looks[i] = not W.armies[army].creatures and W.looks.of(W.units[W.armies[army].roles.line], W.side(side).origin, i) or nil
    end
    looks[1] = looks[1] or looks[2] or W.looks.of(W.units.cadian, "cadian", 1)
    for i = 1, 60 do
      local x, y = K.spot(0.08, 0.92)
      table.insert(player.deco, {
        name = "axis_dead", x = x, y = y, size = 5.1, rotation = K.rng() * 6.28, modularVariant = looks[i % 2 + 1] or looks[1],
      })
      c.bodies[i] = { x = x, y = y, r = 45 }
    end
  end,
  tick = function(c, dt)
    for i = #c.bodies, 1, -1 do
      local b, by = c.bodies[i], nil
      A.near(b.x, b.y, b.r, function(s)
        if s.moving ~= 1 and not s.creature then by = s end
        return by ~= nil
      end)
      b.got = by and (b.got or 0) + dt or 0
      if b.got >= SEARCH then
        table.remove(c.bodies, i)
        -- Unless it has been burnt or eaten meanwhile.
        for _, d in ipairs(player.deco) do
          if d.x == b.x and d.y == b.y and d.name:find("_dead", 1, true) then
            c.found = (c.found or 0) + 1
            K.supply(by, "ammunition")
            break
          end
        end
      end
    end
  end,
})

-- Somewhere on the slopes. A channel is a strip that begins at the edge of the map.
local ROLLS = 2.6
W.condition("loose_scree", {
  every = 0.1,
  start = function(c)
    c.runs = {}
    for i = 1, 7 do
      local x, top = player.endLine * (0.1 + 0.8 * (i - 0.5) / 7) + K.either(120), i % 2 == 1
      c.runs[i] = { box = { x - 62, top and 0 or high() * 0.45, x + 62, top and high() * 0.55 or high() }, top = top }
    end
  end,
  on_explosion = function(c, x, y)
    for _, p in ipairs(c.runs or {}) do if not p.at and K.off_by(p, x, y) < 190 then p.at, p.done = W.now(), 0 end end
  end,
  tick = function(c)
    for _, p in ipairs(c.runs) do
      if p.at then
        local b, k = p.box, min(1, (W.now() - p.at) / ROLLS)
        local from, to = b[2] + (b[4] - b[2]) * p.done, b[2] + (b[4] - b[2]) * k
        if not p.top then from, to = b[4] - (b[4] - b[2]) * p.done, b[4] - (b[4] - b[2]) * k end
        K.crush({ box = { b[1], min(from, to), b[3], max(from, to) } }, 70, 60, "rocks")
        p.done = k
        if p.done >= 1 then p.at, c.falls = nil, (c.falls or 0) + 1 end
      end
    end
  end,
  ground = K.draws("runs", function(p)
    local b = p.box
    K.fill(p, { 0.42, 0.37, 0.3, 0.6 })
    for i = 1, 44 do
      g.setColor(0.3 + i % 4 * 0.05, 0.27 + i % 4 * 0.05, 0.23 + i % 4 * 0.05)
      g.circle("fill", b[1] + 8 + (i * 0.618 % 1) * 108, b[2] + (i * 0.7548 % 1) * (b[4] - b[2]), 3 + i % 5 * 2, 6)
    end
    g.setLineWidth(3)
    for _, x in ipairs({ b[1], b[3] }) do g.setColor(0.2, 0.17, 0.13, 0.8) g.line(x, b[2], x + 6, (b[2] + b[4]) / 2, x, b[4]) end
  end),
  sky = K.draws("runs", function(p)
    if not p.at then return end
    local b = p.box
    local y = p.top and b[2] + (b[4] - b[2]) * p.done or b[4] - (b[4] - b[2]) * p.done
    for i = 1, 12 do
      local back = (i * 0.37 % 1) * 150 * (p.top and -1 or 1)
      g.setColor(0.45, 0.4, 0.34)
      g.circle("fill", b[1] + 10 + (i * 0.618 % 1) * 104, y + back, 11 + i % 4 * 5, 7)
      K.glow(b[1] + (i * 0.618 % 1) * 124, y + back, 60, 0.6, 0.52, 0.42, 0.35)
    end
  end),
})

local RUST = { { 0.42, 0.24, 0.13 }, { 0.36, 0.34, 0.32 }, { 0.5, 0.33, 0.16 }, { 0.27, 0.25, 0.24 }, { 0.46, 0.18, 0.1 } }
local function heap(p)
  if p.fallen then
    K.fill({ x = p.x, y = p.y, r = 235 }, { 0.3, 0.24, 0.18, 0.55 })
  else K.fill(p, { 0.27, 0.2, 0.14, 1 }) end
  local r = p.fallen and 215 or p.r * 0.92
  for i = 1, 40 do
    local a, d = i * 2.4 + p.x, r * sqrt(i / 40)
    g.setColor(RUST[i % 5 + 1])
    g.push()
    g.translate(p.x + cos(a) * d, p.y + sin(a) * d)
    g.rotate(a * 3)
    g.rectangle("fill", -17, -6 - i % 3 * 2, 34, 12 + i % 3 * 4)
    g.pop()
  end
end
W.condition("scrap_slide", {
  every = 0.4,
  start = function(c)
    c.heaps = K.areas(9, 95, 0.16, 0.84)
    for _, p in ipairs(c.heaps) do QM.Obstacles.add({ x = p.x, y = p.y, r = p.r }, W.id("scrap_slide")) end
  end,
  tick = function(c)
    for _, p in ipairs(c.heaps) do
      if not p.fallen and not p.at then
        K.cars(function(v) if v.maxHealth >= 400 and apart(v, p.x, p.y) < 215 then p.at = W.now() + 1.6 end end)
        if p.at then hear("metalSlam", p.x, p.y) end
      elseif p.at and W.now() >= p.at then
        p.at, p.fallen, c.falls = nil, true, (c.falls or 0) + 1
        K.crush({ x = p.x, y = p.y, r = 240 }, 75, 130, "scrap")
        QM.Obstacles.clear(W.id("scrap_slide"))
        for _, o in ipairs(c.heaps) do if not o.fallen then QM.Obstacles.add({ x = o.x, y = o.y, r = o.r }, W.id("scrap_slide")) end end
        hear("rockDestroyed", p.x, p.y)
      end
    end
  end,
  stop = function() QM.Obstacles.clear(W.id("scrap_slide")) end,
  ground = K.draws("heaps", function(p)
    if p.at then K.warning({ x = p.x, y = p.y, r = 240 }, 1 - (p.at - W.now()) / 1.6) end
    heap(p)
  end),
})

-- Things that cross the map. ------------------------------------------------------------------------------------------------------
-- c.movers = { { x, y, vx, vy, w, h, men, cars } }: who is under one is hit, and again after a while if he still is.
local struck = setmetatable({}, { __mode = "k" })
local function ram(p, men, cars, kind)
  local function free(s)
    if (struck[s] or 0) > W.now() then return false end
    struck[s] = W.now() + 1.2
    return true
  end
  local n = 0
  K.everybody(function(s)
    if K.inside(p, s.x, s.y) and free(s) then
      spawnBlood(s)
      harm(s, men, kind or "crushed")
      n = n + 1
    end
  end)
  K.cars(function(v) if K.inside(p, v.x, v.y) and free(v) then W.vehicles.hurt(v, cars or men, { kind = "crushed", pen = 3, paced = true, x = p.box and (p.box[1] + p.box[3]) / 2 or p.x, y = v.y }) end end)
  return n
end
local function hull(m) return { box = { m.x - m.w / 2, m.y - m.h / 2, m.x + m.w / 2, m.y + m.h / 2 } } end
local function drives(c, dt)
  for i = #(c.movers or {}), 1, -1 do
    local m = c.movers[i]
    m.x, m.y = m.x + (m.vx or 0) * dt, m.y + (m.vy or 0) * dt
    if m.men then c.struck = (c.struck or 0) + ram(hull(m), m.men, m.cars) end
    if m.y > high() + m.h or m.y < -m.h * 2 or m.x > player.endLine + 900 then table.remove(c.movers, i) end
  end
end

local TRAIN = { every = 75, warn = 7, speed = 520, long = 640 }
local function due(p) return (p.first - W.now()) % TRAIN.every end
W.condition("live_rails", {
  every = 0,
  start = function(c)
    c.rails, c.movers = {}, {}
    for i, share in ipairs({ 0.34, 0.64 }) do
      c.rails[i] = { box = { player.endLine * share - 46, -50, player.endLine * share + 46, high() + 50 }, first = 20 + i * 24, way = i == 1 and 1 or -1 }
    end
  end,
  tick = function(c, dt)
    for _, p in ipairs(c.rails) do
      local left = due(p)
      if p.left and left > p.left + 5 then
        c.trains = (c.trains or 0) + 1
        local x = (p.box[1] + p.box[3]) / 2
        table.insert(c.movers, { x = x, y = p.way == 1 and -TRAIN.long / 2 or high() + TRAIN.long / 2, vy = p.way * TRAIN.speed, w = 84, h = TRAIN.long, men = 400, cars = 400 })
        hear("howitzerFireFar", x, high() / 2)
      end
      p.left = left
    end
    drives(c, dt)
  end,
  ground = K.draws("rails", function(p)
    local b = p.box
    K.fill(p, { 0.24, 0.22, 0.2, 0.75 })
    g.setColor(0.32, 0.22, 0.14)
    for y = 0, high(), 34 do g.rectangle("fill", b[1] + 8, y, 76, 13) end
    g.setColor(0.6, 0.6, 0.62)
    g.rectangle("fill", b[1] + 22, -50, 6, high() + 100)
    g.rectangle("fill", b[3] - 28, -50, 6, high() + 100)
  end),
  sky = function(c)
    for _, m in ipairs(c.movers or {}) do
      for i = 0, 3 do
        local y = m.y - m.h / 2 + i * m.h / 4
        g.setColor(0.13, 0.13, 0.14)
        g.rectangle("fill", m.x - 42, y + 4, 84, m.h / 4 - 8, 8)
        g.setColor(i % 2 == 0 and 0.36 or 0.28, 0.24, 0.18)
        g.rectangle("fill", m.x - 34, y + 12, 68, m.h / 4 - 24)
      end
    end
    for _, p in ipairs(c.rails or {}) do
      local left, x = due(p), (p.box[1] + p.box[3]) / 2
      for _, y in ipairs({ 40, high() / 2, high() - 60 }) do
        local soon_ = left < TRAIN.warn
        if soon_ then K.glow(x + 66, y + 8, 44, 1, 0.1, 0.05, 0.4 + 0.5 * sin(W.now() * 10)) end
        K.label(("%d:%02d"):format(floor(left / 60), floor(left % 60)), x, y, soon_ and { 1, 0.3, 0.2 } or nil)
      end
    end
  end,
})

K.buff("beside_the_shrine", { name = "Beside the shrine", pin_resist = 100 })
W.condition("relic_procession", {
  every = 0,
  start = function(c) c.movers = { { x = 420, y = K.place("road").y, vx = (player.endLine - 800) / 540, vy = 0, w = 150, h = 90 } } end,
  tick = drives,
  hold = function(c, s)
    local m = c.movers and c.movers[1]
    return m and apart(s, m.x, m.y) < 240 and "beside_the_shrine" or nil
  end,
  sky = K.draws("movers", function(m)
    K.glow(m.x, m.y, 280, 1, 0.82, 0.4, 0.22)
    for _, wheel in ipairs({ { -52, -50 }, { 52, -50 }, { -52, 50 }, { 52, 50 } }) do
      g.setColor(0.15, 0.1, 0.06)
      g.rectangle("fill", m.x + wheel[1] - 17, m.y + wheel[2] - 7, 34, 14, 5)
    end
    g.setColor(0.36, 0.22, 0.12)
    g.rectangle("fill", m.x - 75, m.y - 44, 150, 88, 6)
    g.setColor(0.78, 0.62, 0.25)
    g.setLineWidth(5)
    g.rectangle("line", m.x - 66, m.y - 36, 132, 72)
    g.polygon("fill", m.x - 28, m.y - 26, m.x + 28, m.y - 26, m.x + 28, m.y + 26, m.x - 28, m.y + 26)
    g.setColor(0.92, 0.88, 0.75)
    g.circle("fill", m.x, m.y - 3, 14)
    g.rectangle("fill", m.x - 7, m.y + 7, 14, 10)
    g.setColor(0.1, 0.07, 0.05)
    g.circle("fill", m.x - 5, m.y - 3, 3.5)
    g.circle("fill", m.x + 5, m.y - 3, 3.5)
    for i = 0, 5 do K.glow(m.x - 58 + (i % 3) * 58, m.y + (i < 3 and -34 or 34), 17, 1, 0.75, 0.3, 0.7 + 0.2 * sin(W.now() * 8 + i)) end
  end),
})

-- Grain: a field is lanes, and what has been cut in each is a share of it from the left or from the right.
function K.grain(b)
  g.setColor(0.62, 0.5, 0.2, 0.92)
  g.rectangle("fill", b[1], b[2], b[3] - b[1], b[4] - b[2])
  local wave = 3 * sin(W.now() * 1.3)
  g.setLineWidth(3)
  for x = b[1] + 8, b[3] - 6, 19 do
    local k = x * 0.618 % 1
    g.setColor(0.72 + 0.12 * k, 0.6 + 0.1 * k, 0.26)
    g.line(x, b[2], x + wave, (b[2] + b[4]) / 2, x, b[4])
  end
end
local LANE, PACE = 150, 62
W.condition("harvest_time", {
  every = 0,
  start = function(c)
    c.fields = {}
    for i, p in ipairs(K.areas(5, 0, 0.12, 0.88)) do
      local y = max(30, min(high() - 3 * LANE - 30, p.y - 1.5 * LANE))
      c.fields[i] = { box = { p.x - 560, y, p.x + 560, y + 3 * LANE }, lane = 1, at = 0 }
    end
  end,
  tick = function(c, dt)
    for _, f in ipairs(c.fields) do
      local long = f.box[3] - f.box[1]
      f.at = f.at + PACE * dt
      if f.at > long + 160 then f.at, f.lane, f.turns = 0, f.lane % 3 + 1, (f.turns or 0) + 1 end
      local x = f.lane % 2 == 1 and f.box[1] + f.at - 80 or f.box[3] - f.at + 80
      f.x, f.y = x, f.box[2] + (f.lane - 0.5) * LANE
      c.struck = (c.struck or 0) + ram({ box = { x - 88, f.y - 70, x + 88, f.y + 70 } }, 260, 220)
    end
  end,
  ground = K.draws("fields", function(f)
    local b = f.box
    for lane = 1, 3 do
      local y = b[2] + (lane - 1) * LANE
      g.setColor(0.42, 0.34, 0.17, 0.8)
      g.rectangle("fill", b[1], y, b[3] - b[1], LANE)
      local cut = (f.turns or 0) >= lane or (f.turns or 0) >= 3
      if not cut then
        local from, to = b[1], b[3]
        if lane == f.lane then if lane % 2 == 1 then from = max(from, min(to, f.x or from)) else to = max(from, min(to, f.x or to)) end end
        if to - from > 4 then K.grain({ from, y, to, y + LANE }) end
      end
    end
  end),
  sky = K.draws("fields", function(f)
    if not f.x then return end
    local way = f.lane % 2 == 1 and 1 or -1
    g.setColor(0, 0, 0, 0.35)
    g.rectangle("fill", f.x - 74, f.y - 52, 160, 120)
    g.setColor(0.52, 0.16, 0.1)
    g.rectangle("fill", f.x - 78, f.y - 58, 156, 116, 8)
    g.setColor(0.36, 0.11, 0.07)
    g.rectangle("fill", f.x - 40 - way * 24, f.y - 40, 80, 80)
    g.setColor(0.55, 0.62, 0.62)
    g.rectangle("fill", f.x + way * 44 - 11, f.y - 30, 22, 60)
    g.setColor(0.7, 0.68, 0.62)
    g.setLineWidth(4)
    for i = 0, 8 do
      local y = f.y - 68 + i * 17
      g.line(f.x + way * 78, y, f.x + way * (96 + 7 * sin(W.now() * 14 + i)), y)
    end
  end),
})

local SHY, RUNS = { shot = 380, blast = 900 }, 175
local function scare(c, x, y, reach)
  for _, h in ipairs(c.herds or {}) do
    if (h.till or 0) < W.now() + 2 and apart(h, x, y) < reach then
      local a = math.atan2(h.y - y, h.x - x)
      -- Not off the map: they turn along its edge.
      if h.y + sin(a) * 500 < 60 or h.y + sin(a) * 500 > high() - 60 then a = math.atan2(-sin(a) * 0.4, cos(a)) end
      h.a, h.till = a, W.now() + 5
    end
  end
end
W.condition("loose_herds", {
  every = 0,
  start = function(c)
    c.herds = K.areas(6, 95, 0.14, 0.86)
    for _, h in ipairs(c.herds) do h.a, h.n = K.rng() * 2 * pi, 9 end
  end,
  on_explosion = function(c, x, y) scare(c, x, y, SHY.blast) end,
  on_soldier_fired = function(c, s) scare(c, s.x, s.y, SHY.shot) end,
  tick = function(c, dt)
    for _, h in ipairs(c.herds) do
      local wild = (h.till or 0) > W.now()
      local v = wild and RUNS or 6
      if h.x < 420 and cos(h.a) < 0 or h.x > player.endLine - 120 and cos(h.a) > 0 then h.a = pi - h.a end
      if h.y < 110 and sin(h.a) < 0 or h.y > high() - 110 and sin(h.a) > 0 then h.a = -h.a end
      h.x, h.y = h.x + cos(h.a) * v * dt, h.y + sin(h.a) * v * dt
      if wild then c.struck = (c.struck or 0) + ram(h, 45, 20, "trampled") end
    end
  end,
  sky = K.draws("herds", function(h)
    local wild = (h.till or 0) > W.now()
    for i = 1, h.n do
      local a, d = i * 2.4, 27 * sqrt(i)
      local bob = wild and 5 * sin(W.now() * 13 + i * 2) or 2 * sin(W.now() + i)
      g.push()
      g.translate(h.x + cos(a) * d + bob, h.y + sin(a) * d)
      g.rotate(h.a + (wild and 0 or 0.7 * sin(i * 3)))
      g.setColor(0, 0, 0, 0.3)
      g.ellipse("fill", 4, 7, 25, 14)
      g.setColor(0.36, 0.38, 0.27)
      g.ellipse("fill", 0, 0, 25, 14)
      g.setColor(0.27, 0.29, 0.21)
      for k = -1, 2 do g.ellipse("fill", k * 9 - 4, 0, 3, 11) end
      g.ellipse("fill", 27, 0, 11, 9)
      g.setColor(0.85, 0.8, 0.65)
      g.polygon("fill", 30, -7, 42, -12, 34, -3)
      g.polygon("fill", 30, 7, 42, 12, 34, 3)
      g.pop()
    end
  end),
})

-- Along a loop. A load that falls stays where it lies.
local LOOP, DROPS, SWINGS = 75, 45, 3
local function on_loop(c, way)
  local x0, x1, y0, y1 = player.endLine * 0.2, player.endLine * 0.8, high() * 0.3, high() * 0.7
  local w, h = x1 - x0, y1 - y0
  way = way % (2 * (w + h))
  if way < w then return x0 + way, y0 elseif way < w + h then return x1, y0 + way - w
  elseif way < 2 * w + h then return x1 - (way - w - h), y1 end
  return x0, y1 - (way - 2 * w - h)
end
local function container(x, y, k)
  g.setColor(0.55 * k, 0.24 * k, 0.12 * k)
  g.rectangle("fill", x - 72, y - 34, 144, 68)
  g.setColor(0.42 * k, 0.17 * k, 0.09 * k)
  for i = 0, 8 do g.rectangle("fill", x - 68 + i * 16, y - 30, 7, 60) end
end
W.condition("cranes_still_working", {
  every = 0,
  start = function(c)
    c.loads, c.next, c.lies = {}, DROPS, {}
    for i = 1, 4 do c.loads[i] = { way = i * 0.5 * (player.endLine * 0.6 + high() * 0.4), r = 85 } end
  end,
  enter = function(c) for _, p in ipairs(c.lies or {}) do QM.Obstacles.add({ x = p.x, y = p.y, w = 144, h = 68 }, W.id("cranes_still_working")) end end,
  tick = function(c, dt)
    c.next = c.next - dt
    if c.next <= 0 then
      c.next = DROPS
      K.any(c.loads).at = W.now() + SWINGS
    end
    for _, l in ipairs(c.loads) do
      if not l.at then l.way = l.way + LOOP * dt end
      l.x, l.y = on_loop(c, l.way)
      if l.at and W.now() >= l.at then
        l.at, c.fallen = nil, (c.fallen or 0) + 1
        K.crush({ x = l.x, y = l.y, r = l.r }, 300, 240)
        hear("metalSlam", l.x, l.y)
        c.lies[#c.lies + 1] = { x = l.x, y = l.y, r = 80 }
        QM.Obstacles.add({ x = l.x, y = l.y, w = 144, h = 68 }, W.id("cranes_still_working"))
        l.way = l.way + 700
      end
    end
  end,
  stop = function() QM.Obstacles.clear(W.id("cranes_still_working")) end,
  ground = function(c, ...)
    K.draws("lies", function(p) container(p.x, p.y, 1) end)(c, ...)
    if not c.loads then return end
    g.setColor(0.95, 0.8, 0.2, 0.35)
    g.setLineWidth(3)
    g.rectangle("line", player.endLine * 0.2, high() * 0.3, player.endLine * 0.6, high() * 0.4)
    for _, l in ipairs(c.loads) do
      if l.x then
        g.setColor(0, 0, 0, 0.45)
        g.rectangle("fill", l.x - 72, l.y - 34, 144, 68)
        if l.at then K.warning({ x = l.x, y = l.y, r = l.r }, 1 - (l.at - W.now()) / SWINGS) end
      end
    end
  end,
  sky = K.draws("loads", function(l)
    if not l.x then return end
    local dx = l.at and 14 * sin(W.now() * 9) or 0
    local x, y = l.x - 30 + dx, l.y - 90
    g.setColor(0.12, 0.12, 0.12)
    g.setLineWidth(2)
    for _, off in ipairs({ { -66, -30 }, { 66, -30 }, { -66, 30 }, { 66, 30 } }) do g.line(x + off[1], y + off[2], l.x - 40, l.y - 260) end
    container(x, y, 1.25)
  end),
})

-- Fire that moves. ------------------------------------------------------------------------------------------------------------------
local function wall_of_fire(b, x0, x1)
  for x = max(b[1], x0 or b[1]), min(b[3], x1 or b[3]), 80 do K.flames(x, (b[2] + b[4]) / 2, 40) end
end
local BURNS = 420
W.condition("moving_fire", K.patches({
  every = 0.5,
  make = function(c)
    local x = player.endLine * (0.25 + 0.17 * K.rng())
    c.from, c.down = K.rng(2) == 1 and 40 or high() - 40, false
    c.down = c.from < 100
    return { { box = { x, c.from - 35, x + player.endLine / 3, c.from + 35 } } }
  end,
  tick = function(c)
    local y = c.from + (c.down and 1 or -1) * (high() - 80) * min(1, W.now() / BURNS)
    local p = c.areas[1]
    p.box[2], p.box[4], p.off = y - 35, y + 35, W.now() > BURNS or nil
  end,
  hit = function(_, s, dt) harm(s, 16 * dt, "fire") end,
  car = function(_, v, dt) W.vehicles.hurt(v, 6 * dt, { kind = "fire", pen = 3, paced = true }) end,
  ground = function(c)
    local p = c.areas and c.areas[1]
    if not p then return end
    local b, y = p.box, (p.box[2] + p.box[4]) / 2
    g.setColor(0.07, 0.06, 0.05, 0.6)
    g.rectangle("fill", b[1], min(c.from, y), b[3] - b[1], abs(y - c.from))
    if p.off then return end
    local d = c.down and 1 or -1
    for i = 1, 4 do
      local x, ay = b[1] + (b[3] - b[1]) * (i - 0.5) / 4, y + d * 120
      g.setColor(1, 0.6, 0.15, 0.55 + 0.25 * sin(W.now() * 3))
      g.polygon("fill", x - 34, ay, x + 34, ay, x, ay + d * 46)
      g.rectangle("fill", x - 13, min(ay, ay - d * 44), 26, 44)
    end
  end,
  sky = K.draws("areas", function(p) wall_of_fire(p.box, K.screen_x()) end),
}))
--- The map's x at the left and the right of the screen, with something to spare.
function K.screen_x()
  local x0, x1 = QM.Camera.to_map(0, 0), QM.Camera.to_map(1280, 0)
  return x0 - x0 % 80 - 160, x1 + 160
end

local SEA = { from = 110, pace = 0.75, most = 0.42 }
W.condition("burning_sea", K.patches({
  every = 0.5,
  make = function() return { { box = { -400, high() - SEA.from, player.endLine + 700, high() + 60 } } } end,
  tick = function(c) c.areas[1].box[2] = high() - min(high() * SEA.most, SEA.from + SEA.pace * W.now()) end,
  hit = function(_, s, dt) harm(s, 14 * dt, "fire") end,
  car = function(_, v, dt) W.vehicles.hurt(v, 8 * dt, { kind = "fire", pen = 3, paced = true }) end,
  ground = K.draws("areas", function(p) K.liquid(p, { 0.1, 0.08, 0.07, 0.95 }, { 0.9, 0.45, 0.1, 0.6 }) end),
  sky = function(c)
    local p = c.areas and c.areas[1]
    if not p then return end
    local b, x0, x1 = p.box, K.screen_x()
    wall_of_fire({ b[1], b[2] - 20, b[3], b[2] + 60 }, x0, x1)
    for x = max(b[1], x0), min(b[3], x1), 160 do for y = b[2] + 110, b[4], 100 do K.flames(x + 40 * sin(y), y, 34) end end
  end,
}))

-- Beams that go round. A lamp that has been shot out stays dark.
local BEAM, LAMP = 185, 240
W.condition("searchlights", {
  every = 0.25,
  start = function(c)
    c.lamps = {}
    for i = 1, 3 do
      local x, y = K.free(player.endLine * (0.02 + 0.24 * i), i == 2 and high() - 90 or 90)
      c.lamps[i] = { x = x, y = y, r = 60, hp = LAMP }
    end
  end,
  on_explosion = function(c, x, y) for _, l in ipairs(c.lamps or {}) do if apart(l, x, y) < 90 then l.hp = l.hp - 130 end end end,
  tick = function(c, dt)
    for i, l in ipairs(c.lamps) do
      if l.hp > 0 then
        l.hp = l.hp - K.wear(l.x, l.y, dt)
        if l.hp <= 0 then K.tell("A searchlight is out") end
      end
      local t = W.now() * 0.16 + i * 2
      l.bx, l.by = player.endLine * (0.02 + 0.24 * i) + sin(t) * player.endLine * 0.14, high() * (0.5 + 0.38 * sin(t * 1.7 + i))
      if l.hp > 0 then
        A.near(l.bx, l.by, BEAM, function(s) K.show(W.other(s.faction), s, 1.5) end)
        K.cars(function(v) if apart(v, l.bx, l.by) < BEAM then v.flagged = max(v.flagged or 0, 1.5) end end)
      end
    end
  end,
  ground = K.draws("lamps", function(l)
    g.setColor(0.16, 0.17, 0.18)
    g.circle("fill", l.x, l.y, 26, 8)
    g.setColor(l.hp > 0 and 1 or 0.25, l.hp > 0 and 0.95 or 0.24, l.hp > 0 and 0.75 or 0.22)
    g.circle("fill", l.x, l.y, 15)
  end),
  lights = function(c)
    g.setBlendMode("add")
    for _, l in ipairs(c.lamps or {}) do
      if l.hp > 0 and l.bx then
        local a = math.atan2(l.by - l.y, l.bx - l.x)
        local px, py = -sin(a) * BEAM * 0.85, cos(a) * BEAM * 0.85
        g.setColor(0.95, 0.95, 0.75, 0.13)
        g.polygon("fill", l.x, l.y, l.bx + px, l.by + py, l.bx - px, l.by - py)
        g.setColor(1, 1, 0.85, 0.26)
        g.circle("fill", l.bx, l.by, BEAM)
      end
    end
    g.setBlendMode("alpha")
  end,
})

-- Under the ice it goes after the heaviest that is near, and breaks through when it has been under it for a while.
local HUNTS, SWIMS, WAITS = 1500, 60, 4
W.condition("under_the_ice", {
  every = 0.1,
  start = function(c)
    local x, y = K.spot(0.4, 0.6)
    c.beast, c.areas = { x = x, y = y, r = 90, a = 0, rest = 15, under = 0 }, {}
  end,
  tick = function(c, dt)
    local b = c.beast
    b.rest = b.rest - dt
    local prey, near
    local function look(s)
      local d = apart(s, b.x, b.y)
      if d < HUNTS and (not near or d < near) and not K.area_at(c.areas, s.x, s.y) then prey, near = s, d end
    end
    K.cars(function(v) if v.maxHealth >= 300 then look(v) end end)
    K.everybody(function(s) if A.unit(s).monster or (A.unit(s).hp or 0) >= 400 then look(s) end end)
    if not prey then
      b.a = b.a + 0.3 * dt
      b.x, b.y, b.under = max(420, min(player.endLine - 200, b.x + cos(b.a) * 25 * dt)), K.on_map(b.y + sin(b.a) * 25 * dt), 0
      return
    end
    b.a = math.atan2(prey.y - b.y, prey.x - b.x)
    if near > 30 then b.x, b.y = b.x + cos(b.a) * SWIMS * dt, b.y + sin(b.a) * SWIMS * dt end
    b.under = near < 70 and b.rest <= 0 and b.under + dt or 0
    if b.under < WAITS then return end
    b.under, b.rest, c.broken = 0, 40, (c.broken or 0) + 1
    local hole = { x = prey.x, y = prey.y, r = 125 }
    table.insert(c.areas, hole)
    K.crush(hole, 60, 330, "ice")
    if prey.weapon then harm(prey, 250, "ice") end
    hear("rockDestroyed", hole.x, hole.y)
    K.tell("Something has broken through the ice")
  end,
  hold = function(c, s) return K.area_at(c.areas, s.x, s.y) and "wading" or nil end,
  ground = function(c, ...)
    K.draws("areas", function(p) K.fill({ x = p.x, y = p.y, r = p.r * 1.12 }, { 0.75, 0.85, 0.92, 0.9 }) K.liquid(p, K.WATER, K.WAVE) end)(c, ...)
    local b = c.beast
    if not b then return end
    for i = 0, 8 do
      local back = i * 24
      g.setColor(0.03, 0.08, 0.14, 0.42)
      g.ellipse("fill", b.x - cos(b.a) * back + 9 * sin(W.now() * 3 - i) * -sin(b.a), b.y - sin(b.a) * back + 9 * sin(W.now() * 3 - i) * cos(b.a), 52 - i * 5, 40 - i * 4)
    end
    if b.under > 0 then K.warning({ x = b.x, y = b.y, r = 125 }, b.under / WAITS) end
  end,
})

-- Lighter than at home. ---------------------------------------------------------------------------------------------------------------
local FARTHER, usual = 2, {}
local function heavier()
  for id, range in pairs(usual) do A.skill(id).range = range end
  usual = {}
end
-- What one of a creature's moves is when it jumps.
local JUMPS = { leap = true, pounce = true }
local moves = {}
W.condition("light_gravity", {
  every = 0,
  enter = function()
    heavier()
    for _, unit in pairs(W.units) do
      for _, own in ipairs(unit.skills or {}) do
        local def = A.skill(own.id)
        local id = own.id
        if def and def.range and not usual[id] and (id:find("grenade") or id:find("bomb") or id:find("jump") or id:find("leap") or id:find("flying") or id:find("charge$")) then
          usual[id], def.range = def.range, def.range * FARTHER
        end
      end
      local kind = unit.army == "tyranids" and Creatures and Creatures.kind(W.id(unit.id))
      for _, move in pairs(kind and kind.moves or {}) do
        if JUMPS[move.type] and move.far and not moves[move] then moves[move], move.far = move.far, move.far * 1.6 end
      end
    end
  end,
  stop = function()
    heavier()
    for move, far in pairs(moves) do move.far = far end
    moves = {}
  end,
  tick = function(c, dt)
    for i = #player.deco, 1, -1 do
      local d = player.deco[i]
      if d.name:find("_dead", 1, true) then
        d.x, d.y, d.rotation = d.x + 5 * sin(i * 2) * dt, d.y - (9 + i % 4 * 3) * dt, (d.rotation or 0) + 0.25 * sin(i) * dt
        if d.y < -60 then
          table.remove(player.deco, i)
          c.floated = (c.floated or 0) + 1
        end
      end
    end
  end,
})
