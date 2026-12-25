-- How the cards look: marks on the ground, what falls, flies and lies about.
local W = MnB40k
local K = W.cards.kit
local OWNER = W.id("cards")
local sin, cos, atan2, sqrt, min, max, pi, floor = math.sin, math.cos, math.atan2, math.sqrt, math.min, math.max, math.pi, math.floor
local N, FALLS, living, apart = K.N, K.FALLS, K.living, K.apart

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
end
-- The seconds left, over everybody's heads at the top of the mark.
local function draw_seconds(m, now)
  local left = m.lands - now
  if left <= 0 or m.plain then return end
  local c, font = m.side == "allied" and OURS or THEIRS, QM.UI.font(24)
  local text = tostring(math.ceil(left))
  local x = floor((m.x + (m.x2 or m.x)) / 2 - font:getWidth(text) / 2)
  local y = max(4, floor(m.x2 and min(m.y, m.y2) - m.wide * math.abs(cos(atan2(m.y2 - m.y, m.x2 - m.x))) or m.y - m.r) - 34)
  g.setFont(font)
  g.setColor(0, 0, 0, 0.8)
  g.print(text, x + 1, y + 1)
  g.setColor(c)
  g.print(text, x, y)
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

-- Under everybody who is under the influence of something.
local TINTS = { beer = { 0.95, 0.7, 0.15 }, bloom = { 1, 0.15, 0.2 } }
function GROUND.glow(a, now)
  for _, s in ipairs(living(a.ids)) do puff(TINTS[a.tint], 0.6 + 0.25 * sin(now * 6 + s.id), s.x, s.y, 34, true) end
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
QM.Draw.take("decals", function(list, _, _, pass)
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
  for _, m in ipairs(all.marks) do draw_seconds(m, now) end
  for _, j in ipairs(all.jobs) do draw_falling(j, now) end
  for _, a in ipairs(all.air) do draw_flyer(a) end
  g.setColor(1, 1, 1)
end, OWNER)
