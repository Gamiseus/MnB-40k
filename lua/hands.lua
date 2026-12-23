-- The player's hands on his groups: choosing them, orders with the mouse and the number keys, and the row at the bottom left.
-- All of it goes through QM.Hud. The machine never comes here: it calls W.groups itself.
local W = MnB40k
local A, G = W.army, W.groups
local H = {}
local OWNER = "mud_and_blood_40000"
local atan2, cos, floor, max, min, pi, sin, sqrt = math.atan2, math.cos, math.floor, math.max, math.min, math.pi, math.sin, math.sqrt

local MOST = 12                                             -- portraits
local KEYS = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=" }
local WIDE, HIGH, SPACE, LEFT, TOP = 72, 56, 6, 10, 622      -- a portrait, what is between two, and where the row begins
local FAR = 0.6                                             -- zoomed out this far, groups get a marker
local TWICE = 0.35                                          -- seconds between the two clicks of a double click
local COLOURS = { allied = { 0.45, 0.78, 1 }, axis = { 1, 0.62, 0.25 } }
local SHAPE_NAMES = { line = "Line", column = "Column", wedge = "Wedge", loose = "Loose", square = "Square" }
local FIRE_NAMES = { will = "At will", hold = "Hold", command = "On command" }

local chosen, one = {}, nil          -- ids of the groups he has selected, and of the soldier he has taken over and selected
local last, last_at = nil, -1        -- what he clicked before, and when
local drag                           -- the line he is drawing
local shown = {}                     -- the skills on the buttons
local markers = {}                   -- { group, x, y } on the screen
local marks = {}                     -- by group: where its people will stand

local function here() return W.side("allied") ~= nil end
local function shift() return love.keyboard.isDown("lshift", "rshift") end
local function twice(what)
  local now = love.timer.getTime()
  local yes = last == what and now - last_at < TWICE
  last, last_at = what, now
  return yes
end

--- The groups he has selected.
function H.selected()
  local out = {}
  for _, id in ipairs(chosen) do
    local g = G.get(id)
    if g then out[#out + 1] = g end
  end
  return out
end
--- The soldier he has taken over, while he is selected.
function H.soldier()
  local s = one and A.by_id(one)
  local g = s and G.of(s)
  if g and g.taken == one and A.fit(s) then return s end
end
--- Selects a group, or with more = true puts it to the others, or takes it away again.
function H.select(g, more)
  one = nil
  if not more then chosen = { g.id } return end
  for i, id in ipairs(chosen) do if id == g.id then table.remove(chosen, i) return end end
  chosen[#chosen + 1] = g.id
end

local function portraits()
  local all = G.all("allied")
  for i = #all, MOST + 1, -1 do all[i] = nil end
  return all
end
local function look_at(g)
  local x, y = G.centre(g)
  if x then QM.Camera.look(x, y) end
end
-- On a portrait, or its key. While one of the group's people is in hand, it hands him back.
local function pick(g)
  local s = H.soldier()
  if s and G.of(s) == g then G.back(s) end
  H.select(g, shift())
end

-- Orders. ---------------------------------------------------------------------------------------------------------------
-- The selected groups in their order along a direction, so that their ways don't cross.
local function sorted(dx, dy)
  local list = {}
  for _, g in ipairs(H.selected()) do
    local x, y = G.centre(g)
    if x then list[#list + 1] = { g = g, at = x * dx + y * dy, n = #G.men(g) } end
  end
  table.sort(list, function(a, b) return a.at < b.at end)
  return list
end
local function send(x, y, how)
  local s = H.soldier()
  if s then return G.send(s, x, y) end
  local cx, cy, n = 0, 0, 0
  for _, g in ipairs(H.selected()) do
    local gx, gy = G.centre(g)
    if gx then cx, cy, n = cx + gx, cy + gy, n + 1 end
  end
  if n == 0 then return end
  local a = atan2(y - cy / n, x - cx / n) + pi / 2
  local list, wide = sorted(cos(a), sin(a)), 0
  for _, e in ipairs(list) do wide = wide + e.n * 45 + 30 end
  local at = -wide / 2
  for _, e in ipairs(list) do
    local own = e.n * 45 + 30
    local off = n > 1 and at + own / 2 or 0
    at = at + own
    G.order(e.g, { x = x + cos(a) * off, y = y + sin(a) * off, fall_back = how == "fall_back" })
  end
end
-- Each group gets its share of the line.
local function parts(l)
  local dx, dy = l.x - l.x0, l.y - l.y0
  local list, all, out, at = sorted(dx, dy), 0, {}, 0
  for _, e in ipairs(list) do all = all + e.n end
  for _, e in ipairs(list) do
    local from, to = at / all, (at + e.n) / all
    if #list > 1 then to = to - 0.04 end
    out[#out + 1] = { g = e.g, line = { l.x0 + dx * from, l.y0 + dy * from, l.x0 + dx * to, l.y0 + dy * to } }
    at = at + e.n
  end
  return out
end
local function face(x, y)
  for _, g in ipairs(H.selected()) do
    local cx, cy = G.centre(g)
    if g.order then cx, cy = g.order.x, g.order.y end
    if cx then G.order(g, { x = cx, y = cy, face = math.deg(atan2(y - cy, x - cx)) }) end
  end
end

local function visible(e) return e.dead ~= 1 and e.health > 0 and e.x < 10000 and (e.faction == "allied" or e.flagged > 0) end
-- Whom he clicked on: a group of his own by its marker, or a soldier or vehicle.
local function under(x, y)
  local sx, sy = QM.Camera.to_screen(x, y)
  for _, m in ipairs(markers) do
    if m.g.side == "allied" and (m.x - sx) ^ 2 + (m.y - sy) ^ 2 < 24 ^ 2 then return nil, m.g end
  end
  local reach = max(18, 14 / QM.Camera.zoom())
  local best, near
  A.near(x, y, reach, function(s, d) if visible(s) and (s.faction == "axis" or G.of(s)) and (not near or d < near) then best, near = s, d end end)
  for _, v in ipairs(player.deployedVehicles) do
    local d = sqrt((v.x - x) ^ 2 + (v.y - y) ^ 2)
    if d < max(45, reach) and not best and visible(v) and (v.faction == "axis" or v.wh and G.of(v)) then best = v end
  end
  return best, best and best.wh and best.faction == "allied" and G.of(best) or nil
end

local function click(what)
  if not here() then return false end
  if what.button == 2 then
    face(what.x, what.y)
    return true
  end
  local e, g = under(what.x, what.y)
  if g then
    local again = twice(e or g)
    if again and e and g.taken ~= e.id and G.take(e) then chosen, one = { g.id }, e.id
    elseif e and g.taken == e.id and not again then
      chosen, one = { g.id }, e.id
    else pick(g) end
  elseif e then
    local s = H.soldier()
    if s then QM.AI.target(s, e) else for _, own in ipairs(H.selected()) do G.order(own, { attack = e }) end end
  else send(what.x, what.y) end
  return true
end
local function dragged(what)
  if not here() then return false end
  if what.button == 2 then for _, p in ipairs(parts(what)) do G.order(p.g, { line = p.line }) end end
  return true
end
local function dragging(what)
  if not here() then return false end
  if what.button == 2 then drag = { x0 = what.x0, y0 = what.y0, x = what.x, y = what.y } end
  return true
end

-- The row. --------------------------------------------------------------------------------------------------------------
local faces = {}
-- Somebody in the size of a portrait. His own picture has empty room round him.
local function picture(leader)
  local wh = leader.wh
  local unit = W.units[wh.unit]
  local key = tostring(wh.unit) .. ":" .. tostring(wh.origin)
  if faces[key] then return faces[key] end
  local image
  if unit then image = W.ui.figure(unit, wh.origin)
  elseif wh.unit then image = W.looks.vehicle(wh.army, wh.unit, wh.origin).images.Body end
  if not image then return nil end
  local w, h = image:getDimensions()
  local k = unit and 1 or min(1, WIDE / w, HIGH / h)
  local canvas = love.graphics.newCanvas(WIDE - 4, HIGH - 4)
  love.graphics.push("all")
  love.graphics.reset()
  love.graphics.setCanvas(canvas)
  love.graphics.draw(image, floor((WIDE - 4 - w * k) / 2), floor((HIGH - 4 - h * k) / 2), 0, k, k)
  love.graphics.pop()
  faces[key] = canvas
  return canvas
end

-- What is going on with a group, in a word or two, and whether he should look.
local function state(g, men)
  if g.fallen then return "Leader down", true end
  if not g.leader then return "No leader", true end
  local pinned = 0
  for _, s in ipairs(men) do if s.pinned == 1 then pinned = pinned + 1 end end
  if pinned * 2 >= #men and pinned > 0 then return "Pinned", true end
  local c = G.control(g)
  if c.count_text then
    local text, warning = c.count_text(g)
    if text then return text, warning end
  end
  if g.halves then return "Falling back" end
  if g.taken then return "One by hand" end
  if g.fire ~= "will" and c.drill then return g.fire == "hold" and "Holding fire" or "On command" end
  if g.march then return "Moving" end
  return ""
end

local items = {}
local function item_of(g, i)
  local men = G.men(g)
  local item = items[i] or {}
  items[i] = item
  local now, full = 0, 0
  for _, s in ipairs(men) do now, full = now + s.health, full + s.maxHealth end
  local leader = g.leader and (A.by_id(g.leader) or men[1]) or men[1]
  if leader and leader.wh then item.image = picture(leader) end
  item.group, item.number, item.health = g, #g.members > 1 and #g.members or nil, full > 0 and now / full or 0
  item.state, item.warning = state(g, men)
  local unit = leader and leader.wh and (W.units[leader.wh.unit] or W.data("vehicles")[leader.wh.unit])
  -- He sees the leader. What the others are stands in the hover text.
  local troop = men[2] and men[2].wh and W.units[men[2].wh.unit]
  unit = troop or unit
  item.name, item.text = g.name or unit and unit.name or "", (unit and unit.name .. ". " or "") .. "Click to select, twice to see it. Shift for more than one."
  item.selected = false
  for _, id in ipairs(chosen) do if id == g.id then item.selected = true end end
  return item
end

local texts
-- What the design says of a skill.
local function told(id)
  if not texts then
    texts = {}
    for _, unit in pairs(W.units) do for _, skill in ipairs(unit.skills or {}) do texts[skill.id] = texts[skill.id] or skill end end
  end
  return texts[id] or { name = id }
end
local AIMS = { ground = { "spot" }, enemy = { "soldier", "axis" }, friend = { "soldier", "allied" }, vehicle = { "vehicle", "any" } }
local function who() return H.soldier() or H.selected()[1] end
local function slot(i) return OWNER .. ":skill" .. i end
-- Who can reach the spot, for the circle round them while he aims.
local function ready_for(id)
  local w, out = who(), {}
  for _, s in ipairs(w and (w.members and G.men(w) or { w }) or {}) do if A.ready(s, id) then out[#out + 1] = s end end
  return out
end
local function set_slot(i, id)
  local def, said = A.skill(id), told(id)
  local aim = AIMS[def.aim]
  local army = who().members and A.of(G.men(who())[1]) or A.of(who())
  QM.Hud.button(slot(i), {
    icon_image = _G["wh_skills_" .. army .. "_" .. id] or false, label = not _G["wh_skills_" .. army .. "_" .. id] and said.name or false,
    name = said.name, text = said.text, cooldown = def.cooldown or 0,
    target = aim and { kind = aim[1], side = aim[2], reach = def.range, from = function() return ready_for(id) end } or false,
    on_click = function(t)
      local w = who()
      return w ~= nil and G.use(w, id, t and t.x, t and t.y, t and (t.soldier or t.vehicle))
    end,
  })
end

-- Twenty times a second, after the buttons have been asked.
local function row()
  local w = who()
  local list = w and G.skills(w) or {}
  for i, b in ipairs(list) do if not (shown[i] and shown[i].id == b.id) then set_slot(i, b.id) end end
  shown = list
  local all = portraits()
  for i, g in ipairs(all) do item_of(g, i) end
  for i = #items, #all + 1, -1 do items[i] = nil end
  return items
end

local function drilled()
  for _, g in ipairs(H.selected()) do if G.control(g).drill then return true end end
  return false
end
local function each(fn) for _, g in ipairs(H.selected()) do if G.control(g).drill then fn(g) end end end

local function button(id, t)
  t.row = t.row or not t.menu and "orders" or nil
  if not t.menu then
    local also = t.shown_if
    t.shown_if = function() return here() and not H.soldier() and drilled() and (not also or also()) end
  end
  QM.Hud.button(OWNER .. ":" .. id, t)
end
local function close_menu() QM.Hud.menu(OWNER .. ":orders", nil) end

local function build()
  local U = QM.Hud
  U.hide(OWNER, { "faces", "columns" }, here)
  U.lines(OWNER, { hide = { "obstructed", "jam" }, where = here })
  U.ground(OWNER, { on_click = click, on_drag = dragged, dragging = dragging })
  U.row(OWNER .. ":orders", { x = LEFT, y = TOP - 42, width = 640, align = "left", size = { 96, 30 }, gap = SPACE })
  U.row(OWNER .. ":skills", { x = LEFT + 6 * (96 + SPACE), y = TOP - 56, width = 420, align = "left", size = 44, gap = SPACE })
  button("shape", { order = 1, label = "Shape", name = "Shape", text = "How the group stands: in a line, a column, a wedge, loose or in a square.", opens = "shapes" })
  button("fire", { order = 2, label = "Fire", name = "Fire", text = "When the group may shoot.", opens = "fire" })
  button("now", {
    order = 3, label = "Fire now!", name = "Fire now!", text = "Everybody who has a target fires once.",
    shown_if = function() for _, g in ipairs(H.selected()) do if g.fire == "command" then return true end end return false end,
    on_click = function() each(function(g) if g.fire == "command" then G.fire(g, "now") end end) end,
  })
  button("fall_back", {
    order = 4, label = "Fall back", name = "Fall back", text = "Half the group goes back while the other half fires, and then they change.",
    target = "spot", on_click = function(t) send(t.x, t.y, "fall_back") end,
  })
  button("stop", { order = 5, label = "Stop", name = "Stop", text = "Everybody stays where he is.", on_click = function() each(G.stop) end })
  for i, shape in ipairs(G.SHAPES) do
    button("shape_" .. shape, { menu = "shapes", order = i, label = SHAPE_NAMES[shape], on_click = function()
      close_menu()
      each(function(g)
        local x, y = G.centre(g)
        local o = g.order
        if o then x, y = o.x, o.y end
        if x then G.order(g, { x = x, y = y, face = o and o.angle, shape = shape }) end
      end)
    end })
  end
  for i, how in ipairs({ "will", "hold", "command" }) do
    button("fire_" .. how, { menu = "fire", order = i, label = FIRE_NAMES[how], on_click = function()
      close_menu()
      each(function(g) G.fire(g, how) end)
    end })
  end
  for i = 1, 8 do
    U.button(slot(i), {
      row = "skills", order = i, name = "",
      -- The seconds on it are ours: they are the group's, not the button's.
      shown_if = function()
        if not (here() and shown[i]) then return false end
        U.state(slot(i)).cooldown = shown[i].ready == 0 and shown[i].wait or 0
        return true
      end,
      enabled_if = function() return shown[i].ready > 0 or shown[i].wait ~= nil, "Nobody can do that now" end,
      count = function() return shown[i].total > 1 and shown[i].ready or nil end,
    })
  end
  U.portraits(OWNER .. ":groups", {
    items = row, where = here, x = LEFT, y = TOP, width = MOST * (WIDE + SPACE), align = "left", size = { WIDE, HIGH }, gap = SPACE,
    on_click = function(item) pick(item.group) end,
    on_double_click = function(item) look_at(item.group) end,
    on_reorder = function(item, from, to)
      local other = portraits()[to]
      if other then G.move_before(item.group, other, to > from) end
    end,
  })
  -- Not in config.toml: a key there is taken from the game in every mode, and has no `when`.
  for i, key in ipairs(KEYS) do
    QM.Input.registerAction({
      id = OWNER .. "_group_" .. i, name = "Group " .. i, category = "Groups", tab = "Mud and Blood 40000", default = key, secondary = "shift+" .. key,
      description = "Selects the group. With Shift it joins those already selected. Twice moves the view there.",
      when = function() return here() and player.gameState == 0 and pause ~= 1 and G.all("allied")[i] ~= nil end,
      on_trigger = function()
        local g = portraits()[i]
        if not g then return end
        if twice(g) then look_at(g) else pick(g) end
      end,
    })
  end
end

-- Drawing. --------------------------------------------------------------------------------------------------------------
local g_ = love.graphics
local function set(c, a) g_.setColor(c[1], c[2], c[3], a or 1) end
local function spot(p, colour, alpha)
  set(colour, alpha)
  g_.circle("line", p.x, p.y, 9)
  g_.line(p.x + cos(p.a) * 9, p.y + sin(p.a) * 9, p.x + cos(p.a) * 17, p.y + sin(p.a) * 17)
end
-- Where a group will stand: worked out once for each order.
local function places(g, men)
  local m = marks[g.id]
  if not (m and m.order == g.order and m.n == #men) then
    local drill = G.control(g).drill
    m = { order = g.order, n = #men, spots = drill and G.places(g, g.order, men) or { { x = g.order.x, y = g.order.y, a = 0 } } }
    marks[g.id] = m
  end
  return m.spots
end
local function on_ground()
  if not here() then return end
  g_.setLineWidth(1.5)
  local mine = COLOURS.allied
  local s = H.soldier()
  for _, g in ipairs(H.selected()) do
    local men = G.men(g)
    for _, one_ in ipairs(s and { s } or men) do
      local unit = one_.wh and W.units[one_.wh.unit]
      set(mine, 0.9)
      g_.circle("line", one_.x, one_.y, unit and 17 * unit.scale or 48)
    end
    if s then spot({ x = s.wh.post.x, y = s.wh.post.y, a = s.wh.post.a or 0 }, mine, 0.6)
    elseif g.order and not drag then
      for _, p in ipairs(places(g, men)) do
        local taken = false
        for _, o in ipairs(men) do if (o.x - p.x) ^ 2 + (o.y - p.y) ^ 2 < 20 ^ 2 then taken = true break end end
        if not taken then spot(p, mine, 0.6) end
      end
    end
  end
  if drag then
    set(mine, 0.8)
    g_.line(drag.x0, drag.y0, drag.x, drag.y)
    for _, p in ipairs(parts(drag)) do for _, q in ipairs(G.places(p.g, { line = p.line })) do spot(q, mine) end end
    drag = nil
  end
end

local function cut(text, font, w)
  while #text > 1 and font:getWidth(text) > w do text = text:sub(1, -2) end
  return text
end
local function words(text, x, y, w, colour)
  local font = QM.UI.font(15)
  g_.setFont(font)
  text = cut(text, font, w)
  x = floor(x + (w - font:getWidth(text)) / 2)
  g_.setColor(0, 0, 0)
  g_.print(text, x + 1, y + 1)
  set(colour)
  g_.print(text, x, y)
end
local function on_screen()
  markers = {}
  if not here() then return end
  if QM.Camera.zoom() < FAR then
    for _, g in ipairs(G.all()) do
      local seen = {}
      for _, s in ipairs(G.men(g)) do if visible(s) then seen[#seen + 1] = s end end
      local x, y = G.centre(g, seen)
      if x then
        x, y = QM.Camera.to_screen(x, y)
        local wh = seen[1].wh
        markers[#markers + 1] = { g = g, x = x, y = y, n = #seen, badge = _G["wh_badges_" .. tostring(wh.army) .. "_" .. tostring(wh.unit)] }
      end
    end
    local picked = {}
    for _, id in ipairs(chosen) do picked[id] = true end
    for _, m in ipairs(markers) do
      if m.y < TOP - 70 then
        local x, y = floor(m.x) - 15, floor(m.y) - 15
        g_.setColor(0.05, 0.05, 0.06, 0.85)
        g_.rectangle("fill", x, y, 30, 30)
        W.ui.icon(m.badge, x + 2, y + 2, 26, 26)
        if picked[m.g.id] then g_.setColor(1, 1, 1) else set(COLOURS[m.g.side]) end
        g_.setLineWidth(2)
        g_.rectangle("line", x, y, 30, 30)
        if m.n > 1 then words(tostring(m.n), x, y + 30, 30, COLOURS[m.g.side]) end
      end
    end
  end
  for i, item in ipairs(items) do
    local x = LEFT + (i - 1) * (WIDE + SPACE)
    words(item.name:match("(%S+)$") or item.name, x, TOP + HIGH + 1, WIDE, item.selected and { 1, 1, 1 } or { 0.85, 0.85, 0.82 })
    words(item.state or "", x, TOP + HIGH + 18, WIDE, item.warning and { 1, 0.45, 0.35 } or { 0.65, 0.68, 0.65 })
  end
end

W.on("ready", function()
  if not QM.Hud then return end                  -- a QuarterMaster without it: the machine's groups still work
  build()
  QM.Camera.on_map(on_ground, OWNER .. ":hands")
  QM.Camera.on_screen(on_screen, OWNER .. ":hands")
end, "hands")
W.on("battle_start", function() chosen, one, shown, marks, items = {}, nil, {}, {}, {} end, "hands")

return H
