-- Our pages: how they are stacked, how the mouse and the keyboard move through them, and the widgets they
-- are drawn with, in the look of the army whose page it is. Everything is drawn anew each frame, as with
-- QM.UI, whose place among the game's pages and whose clicks this stands on.
--
-- CUSTOM: boxes, buttons, links, tips and questions of our own, though QM.UI has them. Checked: its
-- QM.UI.theme holds for every page of the game and of every mod, the one of the mod loaded last counts,
-- and its text is always in the game's typeface. Neither knows the keyboard. A helper could be a look that
-- a page sets for itself, with typefaces, and a focus that Tab, the arrows and Enter move.
--
--   W.ui.page(id, { draw(data), enter(data), leave(data), key(key, data), wheel(dy, data), back(data) })
--                           back: true when the page itself had somewhere to go back to
--                           space = true: the space bar goes to key(), and doesn't press what has the focus
--   W.ui.open(id, data)     W.ui.back()     W.ui.close()     W.ui.out()
--   W.ui.theme(army)        the look of what is drawn next. A page opened with data.army starts in it
--
-- A page draws in reading order: Tab goes through its widgets in the order they were drawn.
-- Widgets take `more`, all of it optional: run (what a click does), name (a page's second widget with the
-- same label needs none, but one whose label changes does), key(key) (keys it wants while it has the
-- focus; true when it used one), state ("main", "danger", "on" or "off").
local W = _G.MnB40k
local U = QM.UI
local utf8 = require "utf8"
local g = love.graphics
local MOD = "mud_and_blood_40000"
local M = { L = 40, R = 1240, TOP = 92, BOTTOM = 640, MIN = 15 }
W.ui = M
local looks = require "mud_and_blood_40000/pages/looks"

local pages, stack = {}, {}
local number                              -- the game's number for the screen our pages are drawn on
local look = looks.plain                  -- the look of what is drawn now
local entry                               -- the page on the screen: { id, def, data, mem, focus, typing, drop, dialog }
local items, regions, names = {}, {}, {}  -- what can be focused, what scrolls, and how often a name was used, this frame
local cell                                -- the cell of a grid that is being drawn
local covered = false                     -- a dialog or a list lies over what is being drawn
local by_keys = false                     -- the keyboard moved last, so the focus counts and not the mouse
local under, tip                          -- the last widget found under the mouse or in focus, and its words
local mouse = { x = 0, y = 0 }            -- x, y, down, pressed (this frame), held (the widget being dragged)

local function set(c, a) g.setColor(c[1] / 255, c[2] / 255, c[3] / 255, a or 1) end
M.color = set
-- With the word in it, or the loader's log takes the line for a note.
local function failed(text) QM.Log.error("Pages", "error: " .. text, MOD) end

-- ---- the look, and text -------------------------------------------------------------------------
--- The look of what is drawn next: an army's, or the plain one.
function M.theme(army)
  local pack = army and W.armies[army]
  look = looks[pack and pack.theme and pack.theme.look or "plain"] or looks.plain
  M.colors = look.colors
end
M.theme()

local FILES = { typed = "fonts/CourierPrime-Regular.ttf", typed_bold = "fonts/CourierPrime-Bold.ttf" }
local fonts, bytes = {}, {}
local function font(kind, size)
  local of = fonts[kind]
  if not of then of = {} fonts[kind] = of end
  if not of[size] then
    if FILES[kind] then
      bytes[kind] = bytes[kind] or love.filesystem.newFileData(QM.Files.read(MOD, FILES[kind]), FILES[kind])
      of[size] = g.newFont(bytes[kind], size)
    elseif kind == "impact" then of[size] = g.newFont("fonts/impact.ttf", size)
    else of[size] = g.newFont(size) end
  end
  return of[size]
end
--- The look's typeface for text, or for headings.
function M.font(size, heading) return font(heading and look.head or look.body, size) end

-- Measured once: measuring costs more than drawing. For a text, a width and a size: the text as the
-- player sees it, the font it fits in, how many lines, and how wide the line is.
local measured, count = {}, 0
local function measure(kind, s, w, size, h)
  -- The player's size of text counts where there is a height to fit into again.
  if h and h < 100000 then size = math.floor(size * (W.option("text_size") or 100) / 100) end
  local of = measured[kind]
  if not of then of = {} measured[kind] = of end
  local texts = of[s]
  if not texts then
    if count > 3000 then measured, count = { [kind] = {} }, 0 of = measured[kind] end
    texts = {} of[s] = texts count = count + 1
  end
  local key = size + 64 * math.floor(w) + (h and 8388608 * math.floor(h) or 0)
  local m = texts[key]
  if not m then
    local shown = U.shown(s)
    local f, lines
    size = size + 1
    repeat
      size = size - 1
      f = font(kind, size)
      lines = math.max(1, #select(2, f:getWrap(shown, w)))
      if h and lines * f:getHeight() <= h or not h and f:getWidth(shown) <= w then break end
    until size <= M.MIN
    if h and lines * f:getHeight() > h then failed("this text doesn't fit " .. math.floor(w) .. " by " .. math.floor(h) .. ": " .. s) end
    m = { s = shown, f = f, lines = lines, w = f:getWidth(shown), h = f:getHeight() }
    texts[key] = m
  end
  return m
end
local function write(kind, s, x, y, w, size, color, align, h)
  local m = measure(kind, tostring(s), w, size)
  set(color or look.colors.text)
  g.setFont(m.f)
  -- In the middle of a height. Without one, a line that got smaller stays in the middle of its own.
  if h then
    y = y + (h - m.lines * m.h) / 2
    if m.lines * m.h > h + 6 and not m.told then
      m.told = true
      failed("this text needs " .. m.lines .. " lines, and its place is " .. h .. " high: " .. m.s)
    end
  elseif m.lines == 1 then y = y + (font(kind, size):getHeight() - m.h) / 2 end
  if m.lines > 1 then
    g.printf(m.s, math.floor(x), math.floor(y), w, align or "left")
  else
    if align == "center" then x = x + (w - m.w) / 2 elseif align == "right" then x = x + w - m.w end
    g.print(m.s, math.floor(x), math.floor(y))
  end
  return y + m.lines * m.h, m.w
end
--- One line, smaller where it would not fit in w, and on more lines where it would get smaller than 15.
--- With a height it stands in the middle of it. Returns the y below it and its width.
function M.text(s, x, y, w, size, color, align, h) return write(look.body, s, x, y, w, size or 17, color, align, h) end
--- The same in the typeface for headings.
function M.title(s, x, y, w, size, color, align, h)
  return write(look.head, s, x, y, w, math.floor((size or 24) * (look.head_size or 1)), color, align, h)
end
--- Several lines. With a height it gets smaller until it fits. Returns the y below it.
function M.paragraph(s, x, y, w, size, color, align, h)
  local m = measure(look.body, tostring(s), w, size or 17, h or 100000)
  set(color or look.colors.text)
  g.setFont(m.f)
  g.printf(m.s, math.floor(x), math.floor(y), w, align or "left")
  return y + m.lines * m.h
end
--- How tall a paragraph is, and how wide a line, before they are drawn.
function M.height(s, w, size) local m = measure(look.body, tostring(s), w, size or 17, 100000) return m.lines * m.h end
function M.width(s, size, heading) return measure(heading and look.head or look.body, tostring(s), 100000, size or 17).w end

-- ---- the stack ----------------------------------------------------------------------------------
--- Makes a page known, or puts another in its place.
function M.page(id, def) pages[id] = def end
--- Whether one of our pages is on the screen.
function M.showing() return number ~= nil and menuPage == number and player.gameState ~= 0 end
--- The page on the screen: its id and its data.
function M.current() local e = stack[#stack] if e then return e.id, e.data end end

local function leave(e)
  if e.typing then e.typing = nil love.keyboard.setKeyRepeat(false) end
  if e.def.leave then e.def.leave(e.data) end
end
local function push(id, data)
  local def = pages[id] or error("W.ui.open: there is no page '" .. tostring(id) .. "'", 3)
  data = data or {}
  stack[#stack + 1] = { id = id, def = def, data = data, mem = {} }
  local ok, err = pcall(def.enter or type, data)
  if not ok then
    failed("the page " .. id .. " can't be opened: " .. tostring(err))
    stack[#stack] = nil
    return false
  end
  W.sounds.page(look.sounds)
  return true
end
local from                                -- where the first page was opened: "mods" or the main menu
--- Opens a page over the one on the screen. From the game's own pages, or once a battle has ended, it
--- starts a new stack.
function M.open(id, data)
  if not M.showing() then
    stack = {}
    from = U.screen()
  end
  menuPage = number
  if not push(id, data) and #stack == 0 then M.out() end
end
--- Leaves all of our pages, for a battle to start or for a page of the game's.
function M.close()
  for i = #stack, 1, -1 do leave(stack[i]) stack[i] = nil end
end
--- Leaves all of them, to where the first one was opened.
function M.out()
  M.close()
  if from == "mods" then QM.Page.open("operations") else menuPage = 1 end
end
--- Back to the page before, and from the first one to where it was opened.
function M.back()
  local e = stack[#stack]
  if e and e.def.back and e.def.back(e.data) then return end
  if #stack < 2 then return M.out() end
  leave(e)
  stack[#stack] = nil
end

-- ---- what can be clicked --------------------------------------------------------------------------
local function sound()
  W.sounds.play("click_" .. look.sounds)
end
local function stop_typing(keep)
  local t = entry and entry.typing
  if not t then return end
  entry.typing = nil
  love.keyboard.setKeyRepeat(false)
  if keep and t.text ~= t.was then t.set(t.text) end
end
local function press(item)
  if entry.typing and entry.typing.name ~= item.name then stop_typing(true) end
  entry.focus = item.name
  sound()
  local ok, err = W.whole(item.more.run)
  if not ok then failed("'" .. item.name .. "' on the page " .. tostring(M.current()) .. " failed: " .. tostring(err)) end
end
-- A widget's name for the focus: its own or its label, inside its cell, and numbered from the second on.
local function named(name)
  if cell then name = name == "" and cell.name or cell.name .. "/" .. name end
  local n = (names[name] or 0) + 1
  names[name] = n
  return n == 1 and name or name .. "#" .. n
end
--- A place that can be clicked and focused. Returns whether the mouse is on it, or the focus.
function M.hit(x, y, w, h, more)
  if covered then return false end
  more = more or {}
  local item = { name = named(more.name or "place"), x = x, y = y, w = w, h = h, more = more, cell = cell }
  items[#items + 1] = item
  if more.run then U.hit(x, y, w, h, { run = function() press(item) end }) end
  local hot
  if by_keys then hot = entry.focus == item.name else hot = U.inside(x, y, w, h) end
  if hot then under = item end
  return hot, item
end
--- What can be focused on the page now, by name: { name, x, y, w, h, more }. The first with a name, or all.
function M.find(name)
  if not name then return items end
  for _, item in ipairs(items) do if item.name == name then return item end end
end
--- The name of what has the keyboard's focus, or nil while the mouse is used.
function M.focused() return by_keys and entry and entry.focus or nil end
-- The mouse held down on a place: true from the press on it until it is let go, wherever it goes meanwhile.
local function dragged(name, x, y, w, h)
  if covered then return false end
  if mouse.pressed and mouse.x >= x and mouse.x < x + w and mouse.y >= y and mouse.y < y + h then mouse.held = name end
  return mouse.held == name
end

-- ---- boxes, words, bars -----------------------------------------------------------------------------
function M.panel(x, y, w, h, state) look.panel(x, y, w, h, state) end
--- A box for a longer text: a paper form for the Guard. Its text is in colors.ink.
function M.sheet(x, y, w, h) look.sheet(x, y, w, h) end
--- A small box: what buttons and fields are drawn on.
function M.box(x, y, w, h, state) look.box(x, y, w, h, state) end

local function label_color(state, hot)
  local c = look.colors
  return state == "off" and c.dim or state == "on" and c.on or (hot or state == "main") and c.text or state == "danger" and c.bad or c.link
end
--- A button in a box. One that is off can still be pointed at, so that a tip can say why it is.
function M.button(label, x, y, w, h, more)
  more = more or {}
  local state = more.state
  local hot = M.hit(x, y, w, h, { name = more.name or label, run = state ~= "off" and more.run or nil, key = more.key })
  look.box(x, y, w, h, (state == nil or state == "on") and hot and "hot" or state)
  if hot and state ~= "off" and (state == "main" or state == "danger") then set(look.colors.text) g.rectangle("line", x + 3.5, y + 3.5, w - 7, h - 7) end
  local size = h >= 48 and 24 or h >= 40 and 20 or 17
  M.title(label, x + 6, y, w - 12, size, label_color(state, hot), "center", h)
  return hot
end
--- A word that is a button, starting, ending ("right") or centred ("center") at x.
function M.link(label, x, y, align, more, size)
  more = more or {}
  size = size or 22
  local w, h = M.width(label, size, true), font(look.head, size):getHeight()
  if align == "right" then x = x - w elseif align == "center" then x = x - w / 2 end
  local hot = M.hit(x - 10, y - 5, w + 20, h + 10, { name = more.name or label, run = more.state ~= "off" and more.run or nil, key = more.key })
  write(look.head, label, x, y, w + 1, size, label_color(more.state, hot))
  if hot or more.state == "on" then
    set(more.state == "on" and look.colors.on or look.colors.link)
    g.rectangle("fill", x, y + h + 1, w, 2)
  end
  return hot, x - 10, w + 20
end
--- A name and its value on one line. Returns the y below them.
function M.row(name, value, x, y, w, size)
  size = size or 17
  local vw = math.min(w * .6, M.width(value, size) + 1)
  local below = M.text(name, x, y, w - vw - 10, size, look.colors.label)
  return math.max(below, (M.text(value, x + w - vw, y, vw, size, look.colors.text, "right")))
end
--- A bar filled from 0 to 1.
function M.bar(x, y, w, h, part, color)
  set(look.colors.dark) g.rectangle("fill", x, y, w, h)
  part = math.max(0, math.min(1, part == part and part or 0))
  set(color or look.colors.fill) g.rectangle("fill", x + 1, y + 1, (w - 2) * part, h - 2)
end
--- Health and wounds: filled up to `now`, hatched from `most`, which is as far as he can recover before
--- his wounds have healed, to `full`.
function M.health(x, y, w, h, now, most, full)
  local c = look.colors
  M.bar(x, y, w, h, now / full, now / full < .34 and c.bad or c.fill)
  if most < full then
    local from_x = x + 1 + (w - 2) * most / full
    set(c.light) g.rectangle("fill", from_x, y + 1, x + w - 1 - from_x, h - 2)
    set(c.dark)
    for hx = from_x + 2, x + w - h, 7 do g.line(hx, y + h - 1, hx + h - 2, y + 1) end
  end
end
--- Marks, `n` of `of` filled: armour, difficulty.
function M.pips(x, y, n, of, color)
  for i = 1, of do
    set(look.colors.dark) g.polygon("fill", x, y, x + 13, y, x + 13, y + 9, x + 6.5, y + 15, x, y + 9)
    if i <= n then set(color or look.colors.fill) g.polygon("fill", x + 2, y + 2, x + 11, y + 2, x + 11, y + 8, x + 6.5, y + 12.5, x + 2, y + 8)
    else set(look.colors.light) g.polygon("line", x + 1, y + 1, x + 12, y + 1, x + 12, y + 8.5, x + 6.5, y + 14, x + 1, y + 8.5) end
    x = x + 17
  end
  return x
end
--- Steps along a line, `at` of them behind you. marks: their names, or a number of steps without names.
function M.track(x, y, w, at, marks)
  local c, n = look.colors, type(marks) == "table" and #marks or marks
  local each = w / n
  for i = 1, n do
    local cx = x + each * (i - .5)
    if i > 1 then set(i <= at + 1 and c.fill or c.light) g.rectangle("fill", cx - each + 8, y + 7, each - 16, 3) end
    set(i == at + 1 and c.on or i <= at and c.fill or c.light)
    g.circle(i <= at and "fill" or "line", cx, y + 8, 7)
    if i == at + 1 then g.circle("fill", cx, y + 8, 4) end
    if type(marks) == "table" then M.text(marks[i], x + each * (i - 1) + 4, y + 21, each - 8, 15, i == at + 1 and c.on or i <= at and c.text or c.dim, "center") end
  end
end
--- A picture in the middle of a box, whole, and never larger than it is.
function M.icon(image, x, y, w, h, alpha)
  if not image then return end
  local iw, ih = image:getDimensions()
  local k = math.min(1, w / iw, h / ih)
  g.setColor(1, 1, 1, alpha or 1)
  g.draw(image, math.floor(x + (w - iw * k) / 2), math.floor(y + (h - ih * k) / 2), 0, k, k)
end
-- A picture that fills a box, cut at its edges.
M.picture = U.picture
local pictures = {}
--- A picture file of the mod's that the game doesn't load by itself, or nil.
function M.file(path)
  if pictures[path] == nil then pictures[path] = QM.Files.image(MOD, path) or false end
  return pictures[path] or nil
end
--- Words beside what the mouse or the focus is on: a title, a text, and { name, value } rows.
function M.tip(title, body, rows) if under and not covered then tip = { title, body or "", rows or {}, under } end end

-- ---- the page itself ----------------------------------------------------------------------------------
local way_back
--- The background alone, for a page that has no name and nothing behind it.
function M.backdrop() look.back("", 0) end
--- Darker colours for all looks, or the usual ones.
M.night = looks.night
--- The background, the page's name, and BACK. note: a few words at the right of the name.
function M.frame(title, note)
  look.back(title, math.min(640, M.width(title, math.floor(36 * (look.head_size or 1)), true)))
  M.title(title, M.L, 0, 640, 36, nil, "left", 72)
  if note then M.text(note, M.R - 420, 0, 420, 17, look.colors.label, "right", 72) end
  way_back = true
end

-- ---- rows of settings: a label, and what sets it ---------------------------------------------------------
-- All are 34 high, w wide, with the control on the right 55%, so that rows of different kinds line up.
-- Without a label the control takes all of w.
local ROW = 34
M.ROW = ROW
local function labelled(label, x, y, w)
  if not label then return x, w end
  local cw = math.floor(w * .55)
  local size, tall = 17, M.height(label, w - cw - 12)
  M.paragraph(label, x, y + math.max(0, (ROW - tall) / 2), w - cw - 12, size, look.colors.label, "left", ROW + 6)
  return x + w - cw, cw
end
local function arrow(x, y, way, color)
  set(color)
  if way == "down" then g.polygon("fill", x - 6, y - 3, x + 6, y - 3, x, y + 4) else
    local d = way == "left" and -1 or 1
    g.polygon("fill", x - 3 * d, y - 6, x - 3 * d, y + 6, x + 4 * d, y)
  end
end
--- One of several values, a step at a time. less, more: what a step does, or nil at the end. Without a
--- label it is a count, with minus and plus in place of the arrows.
function M.stepper(label, shown, x, y, w, less, more, name)
  local bx, bw = labelled(label, x, y, w)
  local c, whole = look.colors, name or label or shown
  -- To the keyboard it is one thing, which Left and Right change.
  local hot, item = M.hit(bx, y, bw, ROW, { name = whole, key = function(key)
    local step = key == "left" and less or key == "right" and more
    if step then sound() step() end
    return key == "left" or key == "right"
  end })
  look.box(bx, y, bw, ROW, hot and "hot" or nil)
  for i, way in ipairs({ "left", "right" }) do
    local step, ax = i == 1 and less or i == 2 and more, i == 1 and bx or bx + bw - ROW
    if step and not covered then U.hit(ax, y, ROW, ROW, { run = function() press({ name = item.name, more = { run = step } }) end }) end
    local on = step and not by_keys and hot and U.inside(ax, y, ROW, ROW)
    local color = not step and c.plate or on and c.on or c.link
    if label then arrow(ax + ROW / 2, y + ROW / 2, way, color) else
      set(color)
      g.rectangle("fill", ax + 11, y + 15.5, 12, 3)
      if way == "right" then g.rectangle("fill", ax + 15.5, y + 11, 3, 12) end
    end
  end
  M.text(shown, bx + ROW, y, bw - 2 * ROW, 17, c.text, "center", ROW)
  return hot
end
--- A number between lo and hi, dragged or stepped. shown: the text for it, or a function of the value.
function M.slider(label, value, lo, hi, step, shown, x, y, w, change)
  local bx, bw = labelled(label, x, y, w)
  local c = look.colors
  if type(shown) == "function" then shown = shown(value) end
  local tw = 64
  local rail = bw - tw - 20
  local function to(v)
    v = math.max(lo, math.min(hi, lo + math.floor((v - lo) / step + .5) * step))
    if v ~= value then change(v) end
  end
  local function at_mouse() to(lo + (love.mouse.getX() - bx - 10) / rail * (hi - lo)) end
  -- Nothing for Enter to press here.
  local hot, item = M.hit(bx, y, bw, ROW, { name = label or "slider", still = true, run = at_mouse, key = function(key)
    if key == "left" then to(value - step) elseif key == "right" then to(value + step) else return end
    return true
  end })
  if item and dragged(item.name, bx, y, bw, ROW) then at_mouse() end
  local part = (value - lo) / (hi - lo)
  M.bar(bx + 10, y + ROW / 2 - 4, rail, 8, part)
  look.box(math.floor(bx + 10 + rail * part - 7), y + 6, 14, ROW - 12, hot and "hot" or nil)
  M.text(shown or value, bx + bw - tw, y, tw, 17, hot and c.on or c.text, "right", ROW)
  return hot
end
--- A box to tick. Its label is part of what can be clicked.
function M.checkbox(label, on, x, y, w, change)
  local hot = M.hit(x, y, w, ROW, { name = label, run = function() change(not on) end })
  local c = look.colors
  look.box(x, y + 5, 24, 24, hot and "hot" or on and "on" or nil)
  if on then
    set(c.on) g.setLineWidth(3) g.line(x + 6, y + 17, x + 11, y + 23, x + 19, y + 11) g.setLineWidth(1)
  end
  M.paragraph(label, x + 34, y + math.max(0, (ROW - M.height(label, w - 34)) / 2), w - 34, 17, hot and c.text or c.label, "left", ROW + 6)
  return hot
end
--- One of a list that opens under it. options: their texts. pick(i) is called with the one chosen.
--- more: name, for one without a label, and tips = { a text beside each option }.
function M.dropdown(label, options, chosen, x, y, w, pick, more)
  more = more or {}
  local bx, bw = labelled(label, x, y, w)
  local hot, item
  hot, item = M.hit(bx, y, bw, ROW, { name = more.name or label or "list", run = function()
    entry.drop = { options = options, tips = more.tips, chosen = chosen, x = bx, y = y, w = bw, pick = pick, back = item.name }
    entry.focus, entry.mem.drop = "drop:" .. chosen, nil
  end })
  look.box(bx, y, bw, ROW, hot and "hot" or nil)
  M.text(options[chosen], bx + 12, y, bw - 46, 17, nil, "left", ROW)
  arrow(bx + bw - 17, y + ROW / 2, "down", hot and look.colors.on or look.colors.link)
  return hot
end
--- A line to type in. change(text) is called once it is finished: Enter, or a click elsewhere. Escape
--- leaves it as it was. hint: grey words while it is empty. most: how many letters it takes, 24 if not given.
function M.field(label, text, x, y, w, change, hint, most)
  local bx, bw = labelled(label, x, y, w)
  local c, hot, item = look.colors, nil, nil
  hot, item = M.hit(bx, y, bw, ROW, { name = label or "field", run = function()
    if entry.typing then return end
    entry.typing = { name = item.name, text = text, was = text, set = change, most = most or 24, kind = look.body, w = bw - 30 }
    love.keyboard.setKeyRepeat(true)
    love.keyboard.setTextInput(true)
  end })
  local typing = item and entry.typing and entry.typing.name == item.name and entry.typing
  look.box(bx, y, bw, ROW, typing and "on" or hot and "hot" or nil)
  local shown = typing and typing.text or text
  local tw = 0
  if shown ~= "" then tw = select(2, M.text(shown, bx + 12, y, bw - 24, 17, nil, "left", ROW)) elseif not typing and hint then M.text(hint, bx + 12, y, bw - 24, 17, c.dim, "left", ROW) end
  if typing and love.timer.getTime() % 1 < .6 then set(c.on) g.rectangle("fill", bx + 13 + tw, y + 8, 2, ROW - 16) end
  return hot
end
--- Tabs in a row; Left and Right go from one to the next. Returns the y below them.
function M.tabs(labels, chosen, x, y, w, pick)
  local each = math.min(220, math.floor(w / #labels))
  for i, label in ipairs(labels) do
    local tx = x + (i - 1) * each
    M.button(label, tx, y, each - 6, 38, { state = i == chosen and "on" or nil, run = function() pick(i) end, key = function(key)
      local to = key == "left" and i - 1 or key == "right" and i + 1
      if not to then return end
      if labels[to] then entry.focus = labels[to] sound() pick(to) end
      return true
    end })
    if i == chosen then set(look.colors.on) g.rectangle("fill", tx, y + 40, each - 6, 3) end
  end
  set(look.colors.light) g.rectangle("fill", x, y + 43, w, 1)
  return y + 52
end

-- ---- what scrolls ---------------------------------------------------------------------------------------
-- By whole rows, so that nothing is ever cut in half at an edge.
local function scroll(grid, by)
  local at = entry.mem[grid.name] or 0
  entry.mem[grid.name] = math.max(0, math.min(grid.total - grid.rows, at + by))
end
--- Cells of cw by ch in as many columns as fit, and as many rows; the rest is reached with the wheel, the bar
--- at the right or the keys. draw(i, x, y, w, h, hot) draws one. more: name (when a page has two), run(i)
--- (a cell can be clicked), gap (10). Returns how many rows are to be seen.
function M.grid(n, x, y, w, h, cw, ch, draw, more)
  more = more or {}
  local gap, name = more.gap or 10, more.name or "grid"
  local rows = math.max(1, math.floor((h + gap) / (ch + gap)))
  local cols = math.max(1, math.floor((w + gap) / (cw + gap)))
  local total = math.ceil(n / cols)
  if total > rows and cols * (cw + gap) - gap > w - 20 then
    if cols == 1 then cw = w - 20 else cols = cols - 1 total = math.ceil(n / cols) end
  end
  local grid = { name = name, rows = rows, cols = cols, total = total, n = n, x = x, y = y, w = w, h = h, by = ch < 60 and 3 or 1 }
  scroll(grid, 0)
  local top = entry.mem[name]
  if not covered then regions[#regions + 1] = grid end
  if total > rows then
    local bx, tall = x + w - 12, rows * (ch + gap) - gap
    local thumb = math.max(30, tall * rows / total)
    if not covered then U.hit(bx - 4, y, 16, tall, { run = function() end }) end
    if dragged(name, bx - 4, y, 16, tall) then
      top = math.floor((mouse.y - y - thumb / 2) / (tall - thumb) * (total - rows) + .5)
      entry.mem[name] = top
      scroll(grid, 0)
      top = entry.mem[name]
    end
    set(look.colors.dark) g.rectangle("fill", bx, y, 12, tall)
    set(mouse.held == name and look.colors.on or look.colors.light)
    g.rectangle("fill", bx + 2, y + 2 + (tall - thumb) * top / (total - rows), 8, thumb - 4)
  end
  for i = top * cols + 1, math.min(n, (top + rows) * cols) do
    local at = i - 1 - top * cols
    local cx, cy = x + at % cols * (cw + gap), y + math.floor(at / cols) * (ch + gap)
    cell = { grid = grid, i = i, name = name .. ":" .. i }
    local hot = more.run and M.hit(cx, cy, cw, ch, { name = "", run = function() more.run(i) end })
    draw(i, cx, cy, cw, ch, hot)
    cell = nil
  end
  return rows
end
--- Rows under each other, each as wide as the list.
function M.list(n, x, y, w, h, row, draw, more)
  more = more or {}
  more.gap = more.gap or 4
  more.name = more.name or "list"
  return M.grid(n, x, y, w, h, w, row, draw, more)
end

-- ---- over the page ----------------------------------------------------------------------------------------
--- A question over the page, asked once. no, yes: { label, run, state }, the safe answer first, which is
--- also what Escape gives. An answer closes it.
function M.ask(title, body, no, yes)
  local e = stack[#stack]
  e.dialog = { title = title, body = body, no = no, yes = yes, back = e.focus }
  e.focus = no[1]
end
--- Something the player has to know, over the page.
function M.tell(title, body) M.ask(title, body, { "GO ON" }) end
local function answer(a)
  entry.focus, entry.dialog = entry.dialog.back, nil
  if a[2] then a[2]() end
end
local function over(alpha)
  U.cover(alpha)
  items, regions, names, under, tip, covered = {}, {}, {}, nil, nil, false
end
local function draw_dialog(d)
  over(.68)
  local w = 600
  local tall = M.height(d.body, w - 80, 18)
  local h = 158 + tall
  local x, y = (1280 - w) / 2, math.floor((720 - h) / 2)
  look.panel(x, y, w, h)
  M.title(d.title, x + 30, y + 20, w - 60, 28, nil, "center")
  M.paragraph(d.body, x + 40, y + 66, w - 80, 18, look.colors.label, "center")
  for i, a in ipairs({ d.no, d.yes }) do
    M.button(a[1], not d.yes and x + (w - 220) / 2 or i == 1 and x + 30 or x + w - 250, y + h - 66, 220, 44, { state = a[3], run = function() answer(a) end })
  end
end
local function close_drop() entry.focus, entry.drop = entry.drop.back, nil end
local function draw_drop(d)
  over(0)
  U.hit(0, 0, 1280, 720, { run = close_drop })
  local rows = math.min(#d.options, 10)
  local h = rows * 34 + 4
  local y = d.y + ROW + 2
  if y + h > 716 then y = d.y - h - 2 end
  set(look.colors.dark) g.rectangle("fill", d.x - 2, y - 2, d.w + 4, h + 4)
  M.list(#d.options, d.x, y + 2, d.w, h, 34, function(i, x, ry, w, rh, hot)
    set(hot and look.colors.light or look.colors.low) g.rectangle("fill", x, ry, w, rh)
    M.text(d.options[i], x + 12, ry, w - 24, 17, i == d.chosen and look.colors.on or look.colors.text, "left", rh)
    if hot and d.tips and d.tips[i] then M.tip(d.options[i], d.tips[i]) end
  end, { name = "drop", gap = 0, run = function(i) close_drop() d.pick(i) end })
end
local function draw_tip()
  local title, body, rows, at = tip[1], tip[2], tip[3], tip[4]
  local w = 340
  local tall = body == "" and 0 or M.height(body, w - 32, 16) + 6
  local h = 50 + tall + #rows * 22
  -- Beside the thing, on the side with more room; under or over one that is wide. Never on it.
  local x, y = at.x + at.w + 12, at.y + at.h / 2 - h / 2
  if at.x + at.w + 12 + w > 1270 then x = at.x - w - 12 end
  if x < 10 then
    x = math.max(10, math.min(1270 - w, by_keys and at.x or mouse.x - w / 2))
    y = at.y + at.h + 10
    if y + h > 710 then y = at.y - h - 10 end
  end
  x, y = math.floor(x), math.floor(math.max(10, math.min(710 - h, y)))
  look.panel(x, y, w, h)
  M.title(title, x + 16, y + 11, w - 32, 20)
  if tall > 0 then M.paragraph(body, x + 16, y + 40, w - 32, 16, look.colors.label) end
  for i, r in ipairs(rows) do M.row(r[1], r[2], x + 16, y + 40 + tall + (i - 1) * 22, w - 32, 16) end
end

-- ---- a frame ------------------------------------------------------------------------------------------------
-- The focus on something that is there. Of a cell that has nothing of that name, its first; else the page's first.
local function hold_focus()
  if not by_keys or #items == 0 then return end
  local focus = entry.focus
  if focus and M.find(focus) then return end
  local of = focus and focus:match("^(.-:%d+)")
  for _, item in ipairs(items) do
    if of and item.cell and item.cell.name == of then entry.focus = item.name return end
  end
  entry.focus = items[1].name
end
local function ring(item)
  local x, y, w, h = item.x - 4, item.y - 4, item.w + 8, item.h + 8
  set(look.colors.dark) g.setLineWidth(5) g.rectangle("line", x, y, w, h)
  set(look.colors.on) g.setLineWidth(3) g.rectangle("line", x, y, w, h)
  g.setLineWidth(1)
end

local listen
local function draw()
  listen()
  if #stack == 0 then from = "mods" push("armies") end
  entry = stack[#stack]
  local x, y, down = love.mouse.getX(), love.mouse.getY(), love.mouse.isDown(1)
  if x ~= mouse.x or y ~= mouse.y or down then by_keys = false end
  mouse.x, mouse.y, mouse.pressed, mouse.down = x, y, down and not mouse.down, down
  if not down then mouse.held = nil end
  items, regions, names, under, tip, cell, way_back = {}, {}, {}, nil, nil, nil, false
  covered = entry.drop ~= nil or entry.dialog ~= nil
  M.theme(entry.data.army)
  local ok, err = xpcall(function() entry.def.draw(entry.data) end, debug.traceback)
  if not ok then
    failed("the page " .. entry.id .. " failed: " .. tostring(err))
    if entry.def.broken then entry.def.broken() end
    -- Without asking the page: one that wants an answer first would never let go.
    pcall(leave, table.remove(stack))
    if #stack == 0 then M.out() end
    return
  end
  cell = nil
  if way_back then M.link("BACK", M.L, 674, "left", { run = M.back }) end
  if entry.dialog then draw_dialog(entry.dialog) elseif entry.drop then draw_drop(entry.drop) end
  hold_focus()
  if tip then draw_tip() end
  local at = by_keys and M.find(entry.focus)
  if at then ring(at) end
end

-- ---- the keyboard ---------------------------------------------------------------------------------------------
local function type_text(t)
  local typing = entry.typing
  local new = typing.text .. t:gsub("%c", "")
  -- No more than the box shows at the smallest size.
  if utf8.len(new) and utf8.len(new) <= typing.most and font(typing.kind, M.MIN):getWidth(new) <= typing.w then typing.text = new end
end
local function type_key(key)
  local typing = entry.typing
  if key == "backspace" then
    local at = utf8.offset(typing.text, -1)
    if at then typing.text = typing.text:sub(1, at - 1) end
  elseif key == "return" or key == "kpenter" or key == "tab" then stop_typing(true)
  elseif key == "escape" then stop_typing(false)
  elseif key == "v" and love.keyboard.isDown("lctrl", "rctrl") then
    for _, code in utf8.codes(love.system.getClipboardText() or "") do type_text(utf8.char(code)) end
  end
end
-- From one cell of a grid to another, which may not be on the screen yet. The same button in it, if it has one.
local function to_cell(item, i)
  local grid = item.cell.grid
  local row = math.floor((i - 1) / grid.cols)
  local top = entry.mem[grid.name]
  entry.mem[grid.name] = math.max(row - grid.rows + 1, math.min(row, top))
  entry.focus = grid.name .. ":" .. i .. item.name:sub(#item.cell.name + 1)
end
local function cell_key(item, key)
  local grid, i = item.cell.grid, item.cell.i
  local cols, n = grid.cols, grid.n
  local to
  if key == "down" then to = i + cols if to > n and math.ceil(i / cols) < grid.total then to = n end
  elseif key == "up" then to = i - cols
  elseif key == "right" and cols > 1 and i % cols ~= 0 then to = i + 1
  elseif key == "left" and cols > 1 and i % cols ~= 1 then to = i - 1
  elseif key == "pagedown" then to = math.min(n, i + cols * grid.rows)
  elseif key == "pageup" then to = math.max(1, i - cols * grid.rows)
  elseif key == "home" then to = 1
  elseif key == "end" then to = n end
  if not to or to < 1 or to > n then return false end
  to_cell(item, to)
  return true
end
-- The nearest thing in a direction, what stands in line with it before what doesn't.
local function towards(item, key)
  local best, least
  local side = key == "left" or key == "right"
  local cx, cy = item.x + item.w / 2, item.y + item.h / 2
  for _, o in ipairs(items) do
    if o ~= item then
      local along, across
      if side then
        along = key == "right" and o.x - item.x - item.w or item.x - o.x - o.w
        across = math.max(0, o.y - item.y - item.h, item.y - o.y - o.h) * 3 + math.abs(o.y + o.h / 2 - cy) * .3
      else
        along = key == "down" and o.y - item.y - item.h or item.y - o.y - o.h
        across = math.max(0, o.x - item.x - item.w, item.x - o.x - o.w) * 3 + math.abs(o.x + o.w / 2 - cx) * .1
      end
      if along >= -2 and (not least or along + across < least) then best, least = o, along + across end
    end
  end
  return best
end
local function next_item(item, by)
  local at
  for i, o in ipairs(items) do if o == item then at = i end end
  local to = items[at + by]
  local of = item.cell
  -- At the end of what a grid shows: its next cell, before what comes after the grid.
  if of and of.i + by >= 1 and of.i + by <= of.grid.n and not (to and to.cell and to.cell.grid.name == of.grid.name) then
    to_cell({ cell = of, name = of.name }, of.i + by)
    return
  end
  entry.focus = (to or items[by > 0 and 1 or #items]).name
end
local ARROWS = { left = true, right = true, up = true, down = true }
local PAGING = { pageup = true, pagedown = true, home = true, ["end"] = true }
local function on_key(key)
  if entry.typing then type_key(key) return true end
  if key == "escape" then
    if entry.drop then close_drop() elseif entry.dialog then answer(entry.dialog.no) else sound() M.back() end
    return true
  end
  local enter = key == "return" or key == "kpenter" or key == "space" and not entry.def.space
  if not (enter or ARROWS[key] or PAGING[key] or key == "tab") then
    return not covered and entry.def.key ~= nil and entry.def.key(key, entry.data) == true
  end
  if not by_keys then
    -- From where the mouse is, or from where the focus was. With neither, the first press only shows it.
    by_keys = true
    local start = under or entry.focus and M.find(entry.focus)
    if not start then entry.focus = nil hold_focus() return true end
    entry.focus = start.name
  end
  local item = M.find(entry.focus)
  if not item then return true end
  if enter then
    if item.more.run and not item.more.still then press(item) end
  elseif key == "tab" then next_item(item, love.keyboard.isDown("lshift", "rshift") and -1 or 1)
  elseif not (item.more.key and item.more.key(key)) and not (item.cell and cell_key(item, key)) and ARROWS[key] then
    local to = towards(item, key)
    if to then entry.focus = to.name end
  end
  return true
end
-- CUSTOM: the keyboard, taken before QuarterMaster's keybinds see it. QM.UI hands a page only the keys
-- those leave over, some under another name, and no typed text at all, so a letter typed in a field
-- would set off any mod's keybind. Checked: keys that no page of ours uses still go on to the game.
-- A helper could be a text field in QM.UI, and `text(t)` beside its `key(key)`.
listen = function()
  listen = function() end
  local key, text = love.keypressed, love.textinput
  love.keypressed = function(k, ...)
    if M.showing() and (entry ~= stack[#stack] or on_key(k)) then return end
    if key then return key(k, ...) end
  end
  love.textinput = function(t, ...)
    if M.showing() and entry and entry.typing then return type_text(t) end
    if text then return text(t, ...) end
  end
end

local input = {
  press = function(_, _, button)
    if button == 1 then stop_typing(true) return end
    -- The mouse's back button.
    if button == 4 then on_key("escape") return true end
  end,
  wheel = function(_, dy)
    for i = #regions, 1, -1 do
      local r = regions[i]
      if mouse.x >= r.x and mouse.x < r.x + r.w and mouse.y >= r.y and mouse.y < r.y + r.h then
        scroll(r, dy > 0 and -r.by or r.by)
        return true
      end
    end
    if not covered and entry.def.wheel then entry.def.wheel(dy, entry.data) end
    return true
  end,
}

number = QM.Menu.allocatePage(MOD, "Mud and Blood 40000", function() end, function() end)
U.replace(MOD, MOD .. ":Mud and Blood 40000", draw, input)
QM.Menu.registerMenuButton({
  modId = MOD, id = "mud_and_blood_40000", title = "Mud and Blood 40000", subtitle = "The armies", priority = 61,     -- before the modes with a save of their own
  description = "How each army plays, and the regiments, klans and hive fleets you can pick from.",
  on_click = function() M.open("armies") end,
})

for _, name in ipairs({ "cards", "armies", "muster", "skirmish", "debrief", "war_map", "place", "briefing", "war_report", "barracks", "armoury", "campaign_start", "story", "last_redoubt", "breach_line", "special", "support", "records", "freeplay_map", "freeplay_start", "freeplay_place", "freeplay_crew", "freeplay_ship", "freeplay_owned", "freeplay_event", "front", "gallery" }) do require("mud_and_blood_40000/pages/" .. name) end

return M
