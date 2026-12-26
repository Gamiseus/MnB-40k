-- Conditions of the sky and the light: gusts, fog, darkness that comes and goes, wind, heat and frost.
local W = MnB40k
local A = W.army
local K = W.conditions.kit
local OWNER = W.id("weather")
local floor, ceil, max, min, abs, cos, sin, pi = math.floor, math.ceil, math.max, math.min, math.abs, math.cos, math.sin, math.pi
local g = love.graphics
local apart = K.apart

local ASH = { n = 170, size = 2.5, vx = 260, vy = 60, color = { 0.42, 0.38, 0.35 }, veil = 0.42 }
local FOG = { n = 0, color = { 0.72, 0.75, 0.76 }, veil = 0.3 }
local SNOW = { n = 260, size = 2.6, vx = -190, vy = 120, color = { 0.95, 0.97, 1 }, veil = 0.3 }
local HEAT = { n = 0, color = { 1, 0.72, 0.35 }, veil = 0.08 }
local EMBERS = { n = 45, size = 1.8, vx = 35, vy = 45, color = { 1, 0.5, 0.12 } }
local LESS = 2 / 3                    -- what is left of a man's aim when he is a third less accurate

local function everybody(fn) for _, side in ipairs(K.SIDES) do for _, s in ipairs(A.all(side)) do fn(s) end end end
local function always(look) return function(_, w, h) K.weather(look, 1, w, h) end end

W.condition("ashfall", K.phases({ at = 40, seconds = 15, every = 60, sees = 0.5, look = ASH }))

-- Rain: no fire lasts, and las weapons don't reach as far.
local PUT_OUT = 4                      -- seconds a fire burns in the rain
local burning = setmetatable({}, { __mode = "k" })
local dry = {}                         -- the range of a las weapon, by its tag
local function las(id) return id:find("^las") ~= nil or id:find("_las", 1, true) ~= nil end
local function las_range(tag)
  if dry[tag] == nil then
    if las(tag:match("^wh_(.+)$") or "") then
      local gun = {}
      weaponCreator(gun, tag)
      dry[tag] = gun.range
    else dry[tag] = false end
  end
  return dry[tag]
end
W.condition("black_rain", {
  reach = function(_, weapon) return las(weapon) and 0.75 or nil end,
  tick = function(_, dt)
    for i = #player.fire, 1, -1 do
      local f = player.fire[i]
      burning[f] = (burning[f] or 0) + dt
      if burning[f] >= PUT_OUT then table.remove(player.fire, i) end
    end
    everybody(function(s)
      s.onFire = 0
      local range = s.weapon and las_range(s.weapon.tag)
      if range then s.weapon.range = floor(range * 0.75) end
    end)
  end,
})

-- Fog: 300 pixels, and 900 for whoever has just fired.
local fired = {}
W.condition("ground_fog", {
  enter = function() fired = {} end,
  on_soldier_fired = function(_, s) fired[s.id] = W.now() end,
  blind = function(_, from, to)
    local d = apart(from, to.x, to.y)
    if d <= 300 then return false end
    return d > 900 or W.now() - (fired[to.id] or -1e9) > 8
  end,
  screen = always(FOG),
})

W.condition("whiteout", {
  enter = function()
    if not rawget(_G, "wh_footprint") then
      local data = love.image.newImageData(14, 22)
      data:mapPixel(function(x, y)
        local left, right = ((x - 3.5) / 3) ^ 2 + ((y - 6) / 5.5) ^ 2, ((x - 10.5) / 3) ^ 2 + ((y - 15) / 5.5) ^ 2
        return 0.1, 0.13, 0.2, min(left, right) < 1 and 0.9 or 0
      end)
      _G.wh_footprint = g.newImage(data)
    end
    for _, side in ipairs(K.SIDES) do QM.AI.tracks({ side = side }, { life = 60, every = 38, image = "wh_footprint" }) end
  end,
  stop = function() for _, side in ipairs(K.SIDES) do QM.AI.tracks({ side = side }, false) end end,
  blind = function(_, from, to) return apart(from, to.x, to.y) > 250 end,
  screen = always(SNOW),
})

-- A wall of dust as wide as this rolls from one end of the map to the other.
local WALL, ROLL = 700, { at = 60, seconds = 20, every = 180 }
local function wall()
  local k, left = K.level(ROLL)
  if k <= 0 then return end
  local x = (player.endLine + 2 * WALL) * (1 - left / ROLL.seconds) - WALL
  return x - WALL / 2, x + WALL / 2
end
W.condition("dust_wall", {
  blind = function(_, from, to)
    local x0, x1 = wall()
    return x0 ~= nil and min(from.x, to.x) < x1 and max(from.x, to.x) > x0
  end,
  sky = function()
    local x0, x1 = wall()
    if not x0 then return end
    local h, t = QM.Camera.height(), W.now()
    for i = 0, 11 do
      local x = x0 + (x1 - x0) * (i + 0.5) / 12
      for y = -60, h + 60, 150 do
        K.glow(x + 40 * sin(t * 2 + y + i), y + 50 * sin(t + i * 2.1), 190, 0.62, 0.48, 0.3, 0.62)
      end
    end
  end,
})

-- The sun stands at one end of the map until it sets.
local SUNSET, DUSK = 360, 12
W.condition("low_sun", {
  start = function(c) c.sun = K.rng(2) == 1 and 1 or -1 end,
  aim = function(c, s, target)
    if W.now() < SUNSET and (target.x - s.x) * c.sun > abs(target.y - s.y) then return LESS end
  end,
  dark = function() return max(0, min(1, (W.now() - SUNSET) / DUSK)) end,
  screen = function(c, w, h)
    local k = max(0, min(1, 1 - (W.now() - SUNSET) / DUSK))
    if k <= 0 or not c.sun then return end
    for i = 1, 60 do
      g.setColor(1, 0.55, 0.15, 0.014 * k)
      local wide = w * 0.5 * i / 60
      g.rectangle("fill", c.sun > 0 and w - wide or 0, 0, wide, h)
    end
    if W.now() < SUNSET then K.clock("The sun sets in", SUNSET - W.now(), w) end
  end,
})

-- Half of them at a time, since it has to look for a roof over everybody.
W.condition("acid_drizzle", {
  every = 1,
  tick = function(c)
    c.half = 1 - (c.half or 0)
    local wet = {}
    everybody(function(s) if s.id % 2 == c.half and K.in_the_open(s) then wet[#wet + 1] = s end end)
    for _, s in ipairs(wet) do A.hurt(s, 1, { kind = "acid" }) end
  end,
})

-- Wind. It carries smoke, gas and fire along, and shells this far to its side.
local BLOWS, ASIDE = 16, 45
local DRIFTS = { gas = true, cloud = true, acid = true }
local function wind(c) return cos(c.way), sin(c.way) end
W.condition("crosswind", {
  every = 0.25,
  start = function(c) c.way = (K.rng(4) - 1) * pi / 2 + K.either(0.5) end,
  tick = function(c, dt)
    local wx, wy = wind(c)
    local dx, dy = wx * BLOWS * dt, wy * BLOWS * dt
    for _, b in ipairs(player.losBlockers) do if b.type == "smoke" then b.x, b.y = b.x + dx, b.y + dy end end
    for _, p in ipairs(player.particles) do if p.typez == "smokeScreen" then p.x, p.y = p.x + dx, p.y + dy end end
    -- The game finds a cloud again by its place when it is time for it to go.
    for _, a in ipairs(player.delayedAction) do if a.action == "removeSmokeLos" then a.arg1, a.arg2 = a.arg1 + dx, a.arg2 + dy end end
    for _, f in ipairs(player.fire) do f.x, f.y = f.x + dx / 2, f.y + dy / 2 end
    local cards = W.cards.kit.state()
    for _, a in ipairs(cards.areas) do if DRIFTS[a.kind] then a.x, a.y = a.x + dx, a.y + dy end end
    for _, j in ipairs(cards.jobs) do
      if j.what == "blast" and not j.quiet and not j.blown then j.x, j.y, j.blown = j.x + wx * ASIDE, j.y + wy * ASIDE, true end
    end
  end,
  screen = function(c, w)
    local x, y, wx, wy = w - 70, 120, wind(c)
    g.setColor(0, 0, 0, 0.45)
    g.circle("fill", x, y, 34)
    g.setColor(1, 0.95, 0.8)
    g.setLineWidth(4)
    g.line(x - wx * 20, y - wy * 20, x + wx * 10, y + wy * 10)
    g.polygon("fill", x + wx * 25, y + wy * 25, x + wx * 7 - wy * 11, y + wy * 7 + wx * 11, x + wx * 7 + wy * 11, y + wy * 7 - wx * 11)
    g.setFont(QM.UI.font(15))
    g.printf("Wind", x - 40, y + 36, 80, "center")
  end,
})
-- With clear skies mortars and artillery land where they are aimed. What of theirs flies as ordnance, and the cards.
local LOBBED = { [W.id("mortar")] = true, [W.id("spore_mine")] = true }
local CALLED = { "mortar_barrage", "basilisk", "lobba" }
W.condition("clear_skies", {
  exact = true,
  enter = function() for _, id in ipairs(CALLED) do W.cards.kit.N[id].scatter = 0 end end,
  stop = function() for _, id in ipairs(CALLED) do W.cards.kit.N[id].scatter = id == "basilisk" and 60 or nil end end,
})
W.on("ready", function()
  -- CUSTOM: where a lobbed round comes down. QM checked: an ordnance's scatter is one number for every battle.
  -- A helper could be: QM.Ordnance.aim(fn(from, ordnance, x, y), owner).
  local launch = QM.Ordnance.launch
  function QM.Ordnance.launch(s, ordnance, x, y, target)
    if W.conditions.state("clear_skies") and LOBBED[ordnance.id] and target then x, y = target.x, target.y end
    local blows = W.conditions.state("crosswind")
    if blows and blows.way then
      local wx, wy = wind(blows)
      x, y = x + wx * ASIDE, y + wy * ASIDE
      -- What is aimed at somebody goes to him whatever x and y say, so it is aimed at the spot.
      target = target and { x = target.x + wx * ASIDE, y = target.y + wy * ASIDE, wh = target.wh, weapon = target.weapon } or nil
    end
    return launch(s, ordnance, x, y, target)
  end
end, OWNER)

local heat = K.no_run(10)
heat.aim = function(_, s, target) if apart(s, target.x, target.y) > 400 then return LESS end end
heat.screen = always(HEAT)
W.condition("heat_shimmer", heat)

-- Frost: stiff for the first seconds after a long halt, and water holds whoever walks on it.
local STIFF, HALT = 4, 20
K.buff("stiff", { name = "Stiff with cold", move_bonus = -45 })
K.buff("on_ice", { name = "On the ice", move_bonus = 40 })          -- what wading costs
local still, cold = {}, {}
W.condition("hard_frost", {
  every = 0.5, enter = function() still, cold = {}, {} end,
  tick = function(_, dt)
    everybody(function(s)
      if s.moving == 1 then
        if (still[s.id] or 0) >= HALT then cold[s.id] = W.now() + STIFF end
        still[s.id] = 0
      else still[s.id] = (still[s.id] or 0) + dt end
    end)
  end,
  hold = function(_, s)
    if A.rule(s).hardy then return nil end
    for _, a in ipairs(QM.Maps.areas("water")) do
      local b = a.box
      if b and s.x > b[1] and s.x < b[3] and s.y > b[2] and s.y < b[4] or a.r and apart(a, s.x, s.y) < a.r then return "on_ice" end
    end
    return (cold[s.id] or 0) > W.now() and "stiff" or nil
  end,
})

-- Half of the battle: of its clock when it has one, and else of ten minutes.
local ECLIPSE = 240
local function shadow(c) return K.level({ at = c.at or 1e9, seconds = ECLIPSE }) end
W.condition("eclipse", {
  start = function(c)
    local long = 600
    for _, t in ipairs(W.state.mission and W.state.mission.tasks or {}) do if (t.seconds or 0) >= 240 then long = t.seconds end end
    c.at = long / 2
  end,
  dark = function(c) return (shadow(c)) end,
  screen = function(c, w)
    local _, left = shadow(c)
    if left then K.clock(W.now() < c.at and "The eclipse begins in" or "The eclipse ends in", left, w) end
  end,
})
W.condition("red_dawn", { dark = function() return max(0, 1 - W.now() / 300) end })

-- Clouds of spores on the wind.
local CLOUDS, CHOKES = 8, 4
W.condition("spore_fall", {
  every = 0.5,
  start = function(c)
    c.way, c.clouds = K.rng() * 2 * pi, {}
    for i = 1, CLOUDS do c.clouds[i] = { x = player.endLine * (i - 0.5) / CLOUDS, y = K.rng() * QM.Camera.height(), r = 170 + K.rng(80) } end
  end,
  tick = function(c, dt)
    local wide, high = player.endLine + 600, QM.Camera.height() + 600
    for _, p in ipairs(c.clouds) do
      p.x = (p.x + cos(c.way) * 28 * dt + 300) % wide - 300
      p.y = (p.y + sin(c.way) * 28 * dt + 300) % high - 300
      local inside = {}
      A.near(p.x, p.y, p.r, function(s) if not W.armies[A.of(s) or ""].creatures then inside[#inside + 1] = s end end)
      for _, s in ipairs(inside) do A.hurt(s, CHOKES * dt, { kind = "gas" }) end
    end
  end,
  sky = function(c)
    local t = W.now()
    for _, p in ipairs(c.clouds or {}) do
      for i = 1, 14 do
        local a, d = i * 2.4 + t * 0.06, p.r * math.sqrt(i / 14) * 0.85
        K.glow(p.x + cos(a) * d, p.y + sin(a) * d, p.r * 0.5, 0.5, 0.42, 0.16, 0.4)
      end
    end
  end,
})

-- Night, and flares over the middle.
local FLARE, LIT = { at = 8, seconds = 10, every = 30 }, 850
local function seen_by_all(s)
  K.show(W.other(s.faction), s, 1.5)
end
W.condition("flares", {
  every = 0.5,
  tick = function(c)
    QM.Conditions.darkness = 0            -- the night's rules hold, and it is drawn here, with a light in it
    if not c.x then
      local at = K.place("objective_b")
      c.x, c.y = at.x, at.y
    end
    if K.level(FLARE) > 0.3 then A.near(c.x, c.y, LIT, seen_by_all) end
  end,
  lights = function(c)
    if not c.x then return end
    local k = K.level(FLARE)
    K.shade(function() g.rectangle("fill", -2000, -2000, player.endLine + 4000, QM.Camera.height() + 4000) end, function()
      if k > 0 then K.glow(c.x, c.y, LIT * 1.5, 1, 0.92, 0.75, k) K.glow(c.x, c.y, LIT, 1, 0.95, 0.85, k) end
    end)
    if k > 0 then
      g.setBlendMode("add")
      K.glow(c.x + 25 * sin(W.now()), c.y - 200 + 14 * (W.now() % 10), 46, 1, 1, 0.9, k)
      g.setBlendMode("alpha")
    end
  end,
})

-- Something that burns, somewhere: a tree, a cart, crates, hay.
local DRY = { "hay", "wood", "cart", "crate", "barrel", "tree", "bush", "plant", "crop", "wheat" }
W.condition("falling_embers", {
  every = 18,
  tick = function(c)
    local list = {}
    for _, f in ipairs(player.forest) do list[#list + 1] = f end
    for _, o in ipairs(player.placeables) do
      local name = tostring(o.name):lower()
      for _, word in ipairs(DRY) do if name:find(word, 1, true) and not name:find("destroyed", 1, true) then list[#list + 1] = o break end end
    end
    local at = K.any(list)
    if at then
      QM.Fire.start(at.x, at.y, { size = 5, time = 45, spreads = true })
      c.lit = (c.lit or 0) + 1
    end
  end,
  screen = always(EMBERS),
})

-- The refinery burns off its gas.
local STACKS = { at = 35, seconds = 5, every = 60 }
W.condition("flare_stacks", {
  every = 1,
  tick = function()
    if K.level(STACKS) > 0 then everybody(function(s) if K.in_the_open(s) then K.show(W.other(s.faction), s, 2) end end) end
  end,
  lights = function()
    local k = min(1, K.level(STACKS) * 2)
    if k <= 0 then return end
    g.setBlendMode("add")
    g.setColor(0.42, 0.24, 0.06, k * (0.9 + 0.1 * sin(W.now() * 21)))
    g.rectangle("fill", -2000, -2000, player.endLine + 4000, QM.Camera.height() + 4000)
    g.setBlendMode("alpha")
  end,
})

-- Candles, one in each square of this size. Which have gone out is saved by their numbers.
local CELL = 58
local function candle(col, row)
  local n = col * 97 + row * 31
  return (col + 0.15 + 0.7 * (n * 0.618 % 1)) * CELL, (row + 0.15 + 0.7 * (n * 0.7548 % 1)) * CELL
end
W.condition("candle_night", {
  every = 0.2, start = function(c) c.out, c.count = {}, 0 end, dark = function() return 1 end,
  tick = function(c)
    everybody(function(s)
      if s.moving ~= 1 then return end
      local col, row = floor(s.x / CELL), floor(s.y / CELL)
      local x, y = candle(col, row)
      local key = col * 100 + row
      if not c.out[key] and apart(s, x, y) < 26 then c.out[key], c.count = true, c.count + 1 end
    end)
  end,
  lights = function(c)
    if not c.out then return end
    local x0, y0 = QM.Camera.to_map(0, 0)
    local x1, y1 = QM.Camera.to_map(1280, 720)
    local t = W.now()
    g.setBlendMode("add")
    for col = max(0, floor(x0 / CELL)), min(floor(player.endLine / CELL) + 8, floor(x1 / CELL)) do
      for row = max(0, floor(y0 / CELL)), min(floor(QM.Camera.height() / CELL) - 1, floor(y1 / CELL)) do
        if not c.out[col * 100 + row] then
          local x, y = candle(col, row)
          K.glow(x, y, 17, 1, 0.62, 0.22, 0.5 + 0.12 * sin(t * 5 + col * 3 + row))
          K.glow(x, y, 4, 1, 0.95, 0.7, 1)
        end
      end
    end
    g.setBlendMode("alpha")
  end,
})

-- Parts of the map without light. dim(c, x, y) says whether a spot is dark: whoever stands there is seen from half as far.
local function in_the_dark(dim) return function(c, from, to) return dim(c, to.x, to.y) and apart(from, to.x, to.y) > K.sight(from) / 2 end end

local TURNS = 60
local function left_is_dark() return floor(W.now() / TURNS) % 2 == 1 end
W.condition("power_to_the_lamps", {
  blind = in_the_dark(function(_, x) return (x < player.endLine / 2) == left_is_dark() end),
  lights = function()
    -- The lamps flicker as they change over.
    if W.now() % TURNS < 1 and floor(W.now() * 12) % 3 == 0 then return end
    local half, h = player.endLine / 2, QM.Camera.height() + 4000
    K.shade(function() g.rectangle("fill", left_is_dark() and -2000 or half, -2000, half + 2000, h) end)
  end,
})

local ROOM, FIRST, BETWEEN, LAMP = 720, 20, 14, 190
local function rooms() return max(1, ceil((player.endLine + 200) / ROOM)), max(1, floor(QM.Camera.height() / 480)) end
local function is_out(c, col, row)
  local cols = rooms()
  return (c.place and c.place[row * cols + col + 1] or 1e9) <= (W.now() - FIRST) / BETWEEN
end
-- Whoever leads a group carries a lamp.
local function lamps()
  local list = {}
  for _, group in ipairs(W.groups.all()) do
    local s = group.leader and group.kind ~= "vehicle" and A.by_id(group.leader)
    if s and A.fit(s) then list[#list + 1] = s end
  end
  return list
end
W.condition("lights_failing", {
  start = function(c)
    local cols, rows = rooms()
    c.place = {}
    for i = 1, cols * rows do table.insert(c.place, K.rng(i), i) end
  end,
  blind = in_the_dark(function(c, x, y)
    local cols, rows = rooms()
    if not is_out(c, max(0, min(cols - 1, floor(x / ROOM))), max(0, min(rows - 1, floor(y / QM.Camera.height() * rows)))) then return false end
    for _, s in ipairs(lamps()) do if apart(s, x, y) < LAMP then return false end end
    return true
  end),
  lights = function(c)
    local cols, rows = rooms()
    local high = QM.Camera.height() / rows
    K.shade(function()
      for col = 0, cols - 1 do
        for row = 0, rows - 1 do if is_out(c, col, row) then g.rectangle("fill", col * ROOM, row * high, ROOM, high) end end
      end
    end, function()
      for _, s in ipairs(lamps()) do
        if s.faction == "allied" or s.flagged > 0 then K.glow(s.x, s.y, LAMP * 1.4, 1, 0.9, 0.7, 0.9) end
      end
    end)
  end,
})
