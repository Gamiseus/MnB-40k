-- A question during a battle: a title, a text and what can be answered, in the look of the player's army. The battle waits meanwhile.
-- The answers have the keys 1 to 9.
--
--   Panel.make("offer", function() return { title, text, options = { { label, text, off = why not, run }, ... }, close = fn } end)
--   Panel.open("offer")   Panel.close("offer")   Panel.showing("offer")
-- close: what Escape does, when it can be closed without an answer. plain = true: one of the answers says the same, so there is no button for it.
local W = MnB40k
local P = {}
local WIDE, PAD, LINE = 620, 24, 22
local views = {}

local function id_of(name) return W.id("mode_" .. name) end
function P.showing(name) return QM.Hud.is_open(id_of(name)) end
function P.close(name) if P.showing(name) then QM.Hud.close(id_of(name)) end end
function P.open(name)
  local view = views[name]()
  if not view then return false end
  return QM.Hud.open(id_of(name))
end

local function answer(name, option)
  if not option or option.off then return end
  P.close(name)
  option.run()
end
--- What the player could answer now, and answering it.
function P.options(name)
  local view = views[name]()
  return view and view.options or {}
end
function P.answer(name, i) return answer(name, P.options(name)[i]) end

local function high(UI, view)
  local h = 62 + (view.text and UI.height(view.text, WIDE - 2 * PAD, 17) + 14 or 0)
  for _, o in ipairs(view.options) do
    o.high = 38 + (o.text and UI.height(o.text, WIDE - 2 * PAD - 56, 16) or 0)
    h = h + o.high + 6
  end
  return h + (view.close and not view.plain and 40 or 14)
end
local function draw(name)
  local UI, view = W.ui, views[name]()
  if not view then return P.close(name) end
  local g = love.graphics
  UI.theme(W.side("allied").army)
  local c, h = UI.colors, high(UI, view)
  local x, y = (1280 - WIDE) / 2, math.max(10, (690 - h) / 2)
  g.setColor(0, 0, 0, 0.55)
  g.rectangle("fill", 0, 0, 1280, 720)
  UI.color(c.dark)
  g.rectangle("fill", x, y, WIDE, h)
  UI.panel(x, y, WIDE, h)
  UI.title(view.title, x + PAD, y + 12, WIDE - 2 * PAD, 26)
  y = y + 54
  if view.text then y = UI.paragraph(view.text, x + PAD, y, WIDE - 2 * PAD, 17) + 12 end
  for i, o in ipairs(view.options) do
    local hot = QM.UI.inside(x + PAD, y, WIDE - 2 * PAD, o.high) and not o.off
    UI.box(x + PAD, y, WIDE - 2 * PAD, o.high, o.off and "off" or hot and "hot" or nil)
    UI.text(tostring(i), x + PAD + 10, y + 8, 20, 17, o.off and c.dim or c.on)
    UI.title(o.label, x + PAD + 36, y + 5, WIDE - 2 * PAD - 50 - (o.price and 236 or 0), 19, o.off and c.dim or hot and c.text or c.link)
    if o.price then UI.text(o.price, x + WIDE - PAD - 246, y + 8, 236, 16, o.off and c.dim or c.label, "right") end
    if o.text then UI.paragraph(o.off or o.text, x + PAD + 36, y + 30, WIDE - 2 * PAD - 56, 16, c.label) end
    if not o.off then QM.UI.hit(x + PAD, y, WIDE - 2 * PAD, o.high, { run = function() answer(name, o) end }) end
    y = y + o.high + 6
  end
  if view.close and not view.plain then
    local hot = QM.UI.inside(x + WIDE - PAD - 130, y, 130, 30)
    UI.box(x + WIDE - PAD - 130, y, 130, 30, hot and "hot" or nil)
    UI.text("Not now", x + WIDE - PAD - 130, y + 5, 130, 16, c.link, "center")
    QM.UI.hit(x + WIDE - PAD - 130, y, 130, 30, { run = function() P.close(name) view.close() end })
  end
end

function P.make(name, view)
  views[name] = view
  W.on("ready", function()
    QM.Hud.panel(id_of(name), {
      w = 1280, h = 720, x = 0, y = 0, pause = true, frame = false, close = false,
      draw = function() draw(name) end,
      key = function(key)
        local now = view()
        if not now then return false end
        if key == "escape" and now.close then
          P.close(name)
          now.close()
          return true
        end
        answer(name, now.options[tonumber((tostring(key):gsub("^kp", ""))) or 0])
        return key ~= "escape"
      end,
    })
  end, W.id("mode_" .. name))
end

--- A button of a mode at the right of the screen, beside those of the types of battle. shown and press get the handle of the mode's battle.
function P.button(type, id, b)
  W.on("ready", function()
    QM.Hud.button(W.id(type .. "_" .. id), {
      row = "mission", order = b.order, label = b.label, name = b.label, text = b.text, key = b.key, count = b.count, target = b.target and {
        kind = "spot", radius = b.target, valid = b.valid,
      } or nil,
      shown_if = function() return W.state.mission ~= nil and W.state.mission.type == type and not W.state.result and b.shown() == true end,
      enabled_if = b.enabled,
      on_click = b.press,
    })
  end, W.id("mode_" .. type))
end

--- Everybody dead who lies on the field, people and creatures: { { x, y, take = fn that removes the body }, ... }
function P.bodies()
  local out = {}
  local function lies(d)
    return { x = d.x, y = d.y, take = function() for i = #player.deco, 1, -1 do if player.deco[i] == d then table.remove(player.deco, i) return end end end }
  end
  for _, d in ipairs(player.deco) do if d.name:find("_dead") and (not Creatures or d.name:find("BBQ")) then out[#out + 1] = lies(d) end end
  for _, c in ipairs(Creatures and Creatures.corpses(player.endLine / 2, QM.Camera.height() / 2, player.endLine + 2000) or {}) do
    out[#out + 1] = { x = c.x, y = c.y, take = function() c.eat(1) end }
  end
  return out
end
--- Something of the battle's own that nothing else keeps: cover on the ground that this file's callers draw themselves.
local blank
function P.cover(id, x, y, cover, side)
  if not blank then
    blank = love.graphics.newImage(love.image.newImageData(4, 4))
    QM.Map.image_name(blank, W.id("no_picture"))
  end
  QM.Map.place("prop", x, y, { image = blank, image_key = W.id("no_picture"), size = 1, cover = cover, side = side, id = W.id(id) })
end
function P.uncover(id) for _, o in ipairs(QM.Map.objects({ placed = W.id(id) })) do QM.Map.remove(o.entry) end end
W.on("ready", function()               -- named here as well, or a saved battle draws a crate in its place
  blank = love.graphics.newImage(love.image.newImageData(4, 4))
  QM.Map.image_name(blank, W.id("no_picture"))
end, W.id("mode_cover"))

return P
