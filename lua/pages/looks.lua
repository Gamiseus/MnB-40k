-- How the pages look: olive steel, painted plates, shell, and a plain one for pages of no army. A pack
-- names its look in theme.look. A look only draws shapes and names colours; where things stand, their
-- texts and what a click does are ui.lua's, the same for every army.
--
--   colors    text, label, dim, link, on (what is chosen), main (the button that starts something), bad,
--             ink (text on a sheet), and what the shapes use
--   head, body    its typefaces, for headings and for text: names in ui.lua's list
--   back(title)   the page behind everything
--   panel(x, y, w, h, state)    a large box     state: nil, "hot", "on" or "off"
--   sheet(x, y, w, h)           a box for a longer text, in ink
--   box(x, y, w, h, state)      a small one: buttons, fields, knobs     state also: "main", "danger"
--   sounds    whose clicks and pages it sounds like: the end of a cue's name, click_guard
local g = love.graphics
local looks = {}

local function set(c, a) g.setColor(c[1] / 255, c[2] / 255, c[3] / 255, a or 1) end
local function rect(c, x, y, w, h, a) set(c, a) g.rectangle("fill", x, y, w, h) end
local function edge(c, x, y, w, h, t)
  set(c)
  g.rectangle("fill", x, y, w, t)
  g.rectangle("fill", x, y + h - t, w, t)
  g.rectangle("fill", x, y + t, t, h - 2 * t)
  g.rectangle("fill", x + w - t, y + t, t, h - 2 * t)
end
--- A number from -1 to 1 that is always the same for the same place and size, so nothing trembles.
local function uneven(a, b, c)
  local v = math.sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453
  return (v - math.floor(v)) * 2 - 1
end
--- Shapes are worked out once for each size, and drawn where they are needed.
local function kept(make)
  local shapes = {}
  return function(w, h, more)
    local key = w * 4096 + h
    local of = shapes[more or 0]
    if not of then of = {} shapes[more or 0] = of end
    local s = of[key]
    if not s then s = make(w, h, more) of[key] = s end
    return s
  end
end

-- ---- olive steel ------------------------------------------------------------------------------
do
  local C = { back = { 27, 31, 22 }, plate = { 62, 69, 46 }, low = { 38, 43, 29 }, light = { 96, 105, 73 }, dark = { 17, 20, 13 },
    brass = { 186, 150, 78 }, text = { 238, 231, 206 }, label = { 200, 199, 164 }, dim = { 156, 158, 128 }, link = { 226, 190, 112 },
    on = { 252, 238, 150 }, main = { 158, 42, 31 }, bad = { 255, 146, 118 }, ink = { 38, 34, 24 }, paper = { 219, 210, 180 }, fill = { 186, 150, 78 } }
  local function rivet(x, y)
    set(C.dark) g.circle("fill", x, y + 1, 4)
    set(C.brass) g.circle("fill", x, y, 3)
    set(C.text) g.circle("fill", x - 1, y - 1, 1)
  end
  local function plate(x, y, w, h, fill, line)
    rect(C.dark, x - 1, y - 1, w + 2, h + 3)
    rect(fill, x, y, w, h)
    rect(C.light, x, y, w, 1)
    if line then edge(line, x, y, w, h, 2) end
  end
  looks.steel = { colors = C, head = "typed_bold", body = "typed", sounds = "guard",
    back = function()
      rect(C.back, 0, 0, 1280, 720)
      set(C.dark)
      for x = 160, 1120, 320 do g.rectangle("fill", x, 72, 2, 584) end
      plate(0, 0, 1280, 70, C.low)
      rect(C.brass, 0, 70, 1280, 2)
      plate(0, 656, 1280, 64, C.low)
      rect(C.brass, 0, 654, 1280, 2)
      for x = 12, 1268, 157 do rivet(x, 10) rivet(x, 60) rivet(x, 709) end
    end,
    panel = function(x, y, w, h, state)
      plate(x, y, w, h, state == "off" and C.low or C.plate, state == "on" and C.on or state == "hot" and C.brass or nil)
      if w > 90 and h > 60 then rivet(x + 8, y + 8) rivet(x + w - 8, y + 8) rivet(x + 8, y + h - 8) rivet(x + w - 8, y + h - 8) end
    end,
    sheet = function(x, y, w, h)
      rect(C.dark, x + 2, y + 3, w, h)
      rect(C.paper, x, y, w, h)
      edge(C.dim, x + 6, y + 6, w - 12, h - 12, 1)
    end,
    box = function(x, y, w, h, state)
      local fill = state == "main" and C.main or state == "off" and C.back or state == "hot" and C.light or C.low
      plate(x, y, w, h, fill)
      edge(state == "on" and C.on or state == "danger" and C.bad or state == "off" and C.light or C.brass, x, y, w, h, (state == "on" or state == "hot") and 2 or 1)
    end }
end

-- ---- painted plates -----------------------------------------------------------------------------
do
  local C = { back = { 15, 14, 14 }, plate = { 49, 47, 46 }, low = { 28, 27, 27 }, light = { 108, 103, 98 }, dark = { 4, 4, 4 },
    paint = { 128, 27, 20 }, check = { 226, 222, 212 }, text = { 244, 240, 230 }, label = { 206, 201, 190 }, dim = { 164, 159, 150 },
    link = { 244, 240, 230 }, on = { 248, 206, 62 }, main = { 196, 36, 24 }, bad = { 255, 130, 104 }, ink = { 244, 240, 230 }, fill = { 226, 222, 212 } }
  -- A plate turned by a degree or two, less when it is wide, so that its ends don't run into its neighbours.
  local turned = kept(function(w, h, seed)
    local off = math.min(5, 1 + w / 60, 1 + h / 14) * (uneven(w, h, seed) < 0 and -1 or 1)
    local function p(x, y, n) return x + uneven(w, n, seed), y + uneven(h, n, seed) end
    local s = {}
    s[1], s[2] = p(0, off * .5, 1) s[3], s[4] = p(w, -off * .5, 2) s[5], s[6] = p(w, h + off * .5, 3) s[7], s[8] = p(0, h - off * .5, 4)
    return s
  end)
  local function plate(x, y, w, h, fill, line, thick, seed)
    local s = turned(w, h, seed or math.floor(x * 7 + y * 3) % 5)
    g.push()
    g.translate(x + 2, y + 3)
    set(C.dark) g.polygon("fill", s)
    g.translate(-2, -3)
    set(fill) g.polygon("fill", s)
    set(line) g.setLineWidth(thick or 1) g.polygon("line", s)
    g.setLineWidth(1)
    g.pop()
    return s
  end
  local function bolt(x, y)
    set(C.dark) g.circle("fill", x, y + 1, 5, 6)
    set(C.light) g.circle("fill", x, y, 4, 6)
    set(C.dark) g.rectangle("fill", x - 3, y - 1, 6, 1)
  end
  --- Rows of checks, painted by hand: no two pieces of it are level.
  local function checks(x, y, n, size, rows)
    for i = 0, n - 1 do
      local lift = math.floor(uneven(math.floor(i / 6), size, n) * 3 + .5)
      for r = 0, rows - 1 do rect((i + r) % 2 == 0 and C.check or C.dark, x + i * size, y + lift + r * size, size, size) end
    end
  end
  looks.plates = { colors = C, head = "impact", body = "plain", sounds = "orks", head_size = 1.12,
    back = function(title, width)
      rect(C.back, 0, 0, 1280, 720)
      plate(-8, -10, 700, 78, C.plate, C.light, 1, 1)
      plate(686, -12, 610, 72, C.low, C.light, 1, 2)
      if title ~= "" then set(C.paint) g.polygon("fill", 22, 20, width + 66, 13, width + 78, 58, 60, 64, 14, 57) end
      checks(712, 60, 70, 8, 2)
      bolt(672, 18) bolt(670, 52)
      plate(-6, 660, 860, 70, C.low, C.light, 1, 3)
      plate(840, 654, 460, 80, C.plate, C.light, 1, 4)
      bolt(856, 672) bolt(1266, 670)
    end,
    panel = function(x, y, w, h, state)
      local s = plate(x, y, w, h, state == "off" and C.low or C.plate, state == "on" and C.on or state == "hot" and C.check or C.light, state and state ~= "off" and 2 or 1)
      if w > 90 and h > 60 then
        bolt(x + s[1] + 9, y + s[2] + 9) bolt(x + s[3] - 9, y + s[4] + 9) bolt(x + s[5] - 9, y + s[6] - 9) bolt(x + s[7] + 9, y + s[8] - 9)
      end
      if w > 340 and h > 160 then checks(x + w - 116, y - 3, 11, 8, 2) end
    end,
    sheet = function(x, y, w, h)
      plate(x, y, w, h, C.low, C.light, 1, 2)
      rect(C.paint, x + 1, y + 6, 5, h - 12)
    end,
    box = function(x, y, w, h, state)
      plate(x, y, w, h, state == "main" and C.main or state == "hot" and C.light or state == "off" and C.back or C.low,
        state == "on" and C.on or state == "danger" and C.bad or state == "off" and C.plate or state == "hot" and C.check or C.light, (state == "on" or state == "hot") and 2 or 1)
    end }
end

-- ---- shell ---------------------------------------------------------------------------------------
do
  local C = { back = { 19, 11, 25 }, plate = { 52, 32, 64 }, low = { 33, 19, 42 }, light = { 82, 54, 98 }, dark = { 8, 4, 11 },
    bone = { 206, 190, 156 }, text = { 242, 234, 216 }, label = { 208, 193, 214 }, dim = { 168, 150, 178 }, link = { 226, 208, 164 },
    on = { 156, 226, 92 }, main = { 176, 34, 48 }, bad = { 255, 140, 138 }, ink = { 242, 234, 216 }, fill = { 206, 190, 156 } }
  -- Rounded, and no side straight: points along each side, pushed in and out a little.
  local grown = kept(function(w, h, seed)
    local r, s = math.min(16, w / 3, h / 3), {}
    local push = math.min(3, h / 14)
    local function put(x, y) s[#s + 1], s[#s + 2] = x, y end
    local function corner(cx, cy, from)
      for i = 0, 4 do local a = from + i / 4 * math.pi / 2 put(cx + math.cos(a) * r, cy + math.sin(a) * r) end
    end
    local function side(x1, y1, x2, y2, nx, ny)
      local n = math.max(1, math.floor((math.abs(x2 - x1) + math.abs(y2 - y1)) / 46))
      for i = 1, n - 1 do
        local by = uneven(i, w + nx * 7, h + ny * 3 + seed) * push
        put(x1 + (x2 - x1) * i / n + nx * by, y1 + (y2 - y1) * i / n + ny * by)
      end
    end
    corner(r, r, math.pi) side(r, 0, w - r, 0, 0, 1) corner(w - r, r, -math.pi / 2) side(w, r, w, h - r, 1, 0)
    corner(w - r, h - r, 0) side(w - r, h, r, h, 0, 1) corner(r, h - r, math.pi / 2) side(0, h - r, 0, r, 1, 0)
    -- Filled from the middle: with its sides pushed in it has hollows, and a plain fill would cut across them.
    local fan = { { w / 2, h / 2 } }
    for i = 1, #s, 2 do fan[#fan + 1] = { s[i], s[i + 1] } end
    fan[#fan + 1] = { s[1], s[2] }
    return { line = s, fill = g.newMesh(fan, "fan", "static") }
  end)
  local function shell(x, y, w, h, fill, line, thick, seed)
    local s = grown(w, h, seed or 0)
    set(C.dark) g.draw(s.fill, x + 1, y + 3)
    set(fill) g.draw(s.fill, x, y)
    g.push()
    g.translate(x, y)
    set(line) g.setLineWidth(thick) g.polygon("line", s.line)
    g.setLineWidth(1)
    g.pop()
  end
  looks.shell = { colors = C, head = "plain", body = "plain", sounds = "tyranids",
    back = function()
      rect(C.back, 0, 0, 1280, 720)
      -- The ribs of the ship, behind everything.
      set(C.low)
      g.setLineWidth(10)
      for i = 0, 8 do g.arc("line", "open", 640, -560 + i * 26, 700 + i * 62, .25, math.pi - .25, 48) end
      g.setLineWidth(1)
      shell(-20, -24, 1320, 94, C.low, C.bone, 2, 1)
      shell(-20, 656, 1320, 90, C.low, C.bone, 2, 2)
    end,
    panel = function(x, y, w, h, state)
      shell(x, y, w, h, state == "off" and C.low or C.plate, state == "on" and C.on or state == "off" and C.light or C.bone, (state == "on" or state == "hot") and 3 or 2)
    end,
    sheet = function(x, y, w, h) shell(x, y, w, h, C.low, C.light, 2) end,
    box = function(x, y, w, h, state)
      shell(x, y, w, h, state == "main" and C.main or state == "hot" and C.light or state == "off" and C.back or C.low,
        state == "on" and C.on or state == "danger" and C.bad or state == "off" and C.light or C.bone, (state == "on" or state == "hot") and 2 or 1)
    end }
end

-- ---- no army's --------------------------------------------------------------------------------------
do
  local C = { back = { 19, 20, 21 }, plate = { 41, 43, 45 }, low = { 28, 30, 31 }, light = { 92, 94, 94 }, dark = { 8, 8, 9 },
    text = { 243, 238, 224 }, label = { 200, 197, 184 }, dim = { 158, 156, 146 }, link = { 234, 191, 107 }, on = { 255, 226, 150 },
    main = { 158, 42, 31 }, bad = { 250, 146, 118 }, ink = { 243, 238, 224 }, fill = { 234, 191, 107 } }
  looks.plain = { colors = C, head = "impact", body = "plain", sounds = "plain",
    back = function()
      rect(C.back, 0, 0, 1280, 720)
      rect(C.low, 0, 0, 1280, 70)
      rect(C.light, 0, 70, 1280, 1)
      rect(C.low, 0, 656, 1280, 64)
      rect(C.light, 0, 655, 1280, 1)
    end,
    panel = function(x, y, w, h, state)
      rect(state == "off" and C.low or C.plate, x, y, w, h)
      edge(state == "on" and C.on or state == "hot" and C.link or C.light, x, y, w, h, (state == "on" or state == "hot") and 2 or 1)
    end,
    sheet = function(x, y, w, h) rect(C.low, x, y, w, h) end,
    box = function(x, y, w, h, state)
      rect(state == "main" and C.main or state == "hot" and C.light or state == "off" and C.back or C.low, x, y, w, h)
      edge(state == "on" and C.on or state == "danger" and C.bad or state == "off" and C.plate or state == "hot" and C.text or C.light, x, y, w, h, state == "on" and 2 or 1)
    end }
end

--- Darker colours for every look, or its own again. The tables stay the same ones, since the shapes above hold on to them.
local usual = {}
local DARKER = { back = 0.45, plate = 0.55, low = 0.5, light = 0.7, dark = 0.6, paper = 0.72 }
function looks.night(on)
  for name, look in pairs(looks) do
    if type(look) == "table" then
      usual[name] = usual[name] or {}
      for key, times in pairs(DARKER) do
        local c = look.colors[key]
        if c then
          usual[name][key] = usual[name][key] or { c[1], c[2], c[3] }
          for i = 1, 3 do c[i] = math.floor(usual[name][key][i] * (on and times or 1)) end
        end
      end
    end
  end
end

return looks
