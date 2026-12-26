-- Units, vehicles, groups, support cards and conditions as a page shows them. Each takes a row of data/ and
-- a place; what a click does is the page's, which also says whether the mouse is on it (`hot`): in a grid
-- that comes with the cell. Hot, they show what they can do beside themselves.
local W = _G.MnB40k
local UI = W.ui
local g = love.graphics

-- The size the cards are made for: four beside each other and three rows on a page with tabs.
UI.CARD_W, UI.CARD_H = 285, 156

--- The packs in the order they are shown.
function UI.armies()
  local out = {}
  for _, pack in pairs(W.armies) do out[#out + 1] = pack end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end
--- What data/<name>.lua has of an army, in the design's order.
function UI.of_army(name, army)
  local out = {}
  for _, row in pairs(W.data(name)) do if row.army == army then out[#out + 1] = row end end
  table.sort(out, function(a, b) return a.nr < b.nr end)
  return out
end

local function image(kind, army, id) return rawget(_G, "wh_" .. kind .. "_" .. army .. "_" .. tostring(id)) end
--- "command" as a player reads it.
function UI.resource(army) return (W.armies[army].purse.name:gsub("^%l", string.upper)) end

-- ---- pictures of people ---------------------------------------------------------------------------
local figures, last_made = {}, -1
local function make_figure(unit, origin)
  if W.armies[unit.army].creatures then
    return rawget(_G, "Creatures") and Creatures.portrait(W.id(unit.id), { skin = origin }, 74, 74)
  end
  local name = W.looks.of(unit, origin, 0, 1)
  W.looks.want(name)
  return modularSoldiers.variantFrame({ modularVariant = name, state = "idle" })
end
--- A unit's portrait, or until it has one himself as he stands on the field, in his origin's colours.
--- nil when there is none, or it isn't made yet: one is made in a frame, so that a page of sixty doesn't
--- hold the game up.
function UI.figure(unit, origin)
  local portrait = image("portraits", unit.army, unit.id)
  if portrait then return portrait end
  local key = unit.id .. ":" .. (origin or "")
  if figures[key] == nil then
    local now = love.timer.getTime()
    if now == last_made then return nil end
    last_made = now
    figures[key] = make_figure(unit, origin) or false
  end
  return figures[key] or nil
end
--- His figure in a box, or his badge where there is no figure.
function UI.portrait(unit, x, y, w, h, origin)
  UI.box(x, y, w, h)
  local figure = UI.figure(unit, origin)
  if not figure then return UI.badge(unit, x, y, h) end
  -- At its real size: there is empty room around him in the picture, for a weapon held out.
  local fw, fh = figure:getDimensions()
  g.setScissor(x + 2, y + 2, w - 4, h - 4)
  g.setColor(1, 1, 1)
  -- Larger only in a frame that would look empty around him.
  local k = math.min(w, h) >= 120 and (math.min(w, h) - 4) / math.min(fw, 82) or 1
  g.draw(figure, math.floor(x + (w - fw * k) / 2), math.floor(y + (h - fh * k) / 2), 0, k, k)
  g.setScissor()
end
function UI.badge(unit, x, y, size, alpha) UI.icon(image("badges", unit.army, unit.id) or image("badges", unit.army, unit.look), x, y, size, size, alpha) end
-- The picture is square and the weapon lies across its middle. The tallest, claws, just fit a card like this.
local function weapon(id, x, y, w, h)
  local side = rawget(_G, "side_wh_" .. tostring(id))
  if not side then return end
  local iw, ih = side:getDimensions()
  g.setColor(1, 1, 1)
  g.draw(side, math.floor(x + (w - iw * .85) / 2), math.floor(y + (h - ih * .85) / 2), 0, .85, .85)
end

-- ---- units ------------------------------------------------------------------------------------------
--- What a unit can do, a line for its trait and for each skill.
function UI.abilities(unit)
  local lines = {}
  -- Not every trait has a name, nor every skill a text.
  local function add(a) if a then lines[#lines + 1] = a.name and a.text and a.name .. ": " .. a.text or a.name or a.text end end
  add(unit.trait)
  for _, skill in ipairs(unit.skills or { unit.skill }) do add(skill) end
  return #lines > 0 and table.concat(lines, "\n") or unit.text
end
--- What a unit can do, beside what the mouse is on.
function UI.unit_tip(unit)
  local gun = W.weapons[unit.weapon]
  UI.tip(unit.name, UI.abilities(unit), gun and { { "Weapon", gun.name } } or nil)
end

-- The number a bar is full at.
local NUMBERS = { { "Health", "hp", 300 }, { "Skill", "cbt", 55 }, { "Speed", "speed", 125 }, { "Morale", "morale", 100 }, { "Range", "range", 520 } }
-- The Warboss has none: he can't be bought.
local function points(n) return n == nil and "" or n == 1 and "1 point" or n .. " points" end
--- A unit: who he is, what he costs, five numbers, armour, weapon. more: origin, state ("on" or "off").
function UI.unit_card(unit, x, y, w, h, hot, more)
  more = more or {}
  local c = UI.colors
  local gun = W.weapons[unit.weapon]
  UI.panel(x, y, w, h, more.state or hot and "hot" or nil)
  UI.title(unit.name, x + 18, y + 5, w - 36, 18, more.state == "on" and c.on or c.text, "left", 24)
  UI.portrait(unit, x + 14, y + 33, 78, 76, more.origin)
  for i, n in ipairs(NUMBERS) do
    local ny = y + 29 + (i - 1) * 16.5
    local value
    if n[2] == "range" then value = gun and gun.range else value = unit[n[2]] end
    if value then
      UI.text(n[1], x + 104, ny, 60, 15, c.label)
      -- A weapon's range can be a word: "melee".
      if type(value) == "number" then UI.bar(x + 168, ny + 5, w - 168 - 50, 8, value / n[3]) end
      UI.text(value, x + 168, ny, w - 182, 15, c.text, "right")
    end
  end
  UI.badge(unit, x + 14, y + 111, 40)
  UI.text(points(unit.cost), x + 62, y + 112, 100, 17, c.text)
  UI.pips(x + 62, y + 133, unit.armour, 3)
  weapon(unit.weapon, x + w - 118, y + 110, 104, 42)
  if hot then UI.unit_tip(unit) end
end

-- ---- vehicles and monsters ----------------------------------------------------------------------------
--- A vehicle or a monster. more: origin, state, cost when it isn't the usual one.
function UI.vehicle_card(vehicle, x, y, w, h, hot, more)
  more = more or {}
  local c = UI.colors
  UI.panel(x, y, w, h, more.state or hot and "hot" or nil)
  UI.title(vehicle.name, x + 18, y + 5, w - 36, 18, more.state == "on" and c.on or c.text, "left", 24)
  local folder, creature = "vehicles/" .. vehicle.army .. "/" .. vehicle.id, W.armies[vehicle.army].creatures
  if creature then UI.portrait(vehicle, x + 14, y + 47, 84, 84, more.origin) else UI.box(x + 14, y + 33, 84, 110) end
  local body = not creature and (more.origin and UI.file(folder .. "/variants/" .. more.origin .. "/body.png") or UI.file(folder .. "/body.png"))
  if not creature then UI.icon(body or image("badges", vehicle.army, vehicle.id), x + 16, y + 35, 80, 106) end
  if body then UI.icon(UI.file(folder .. "/turret.png"), x + 16, y + 35, 80, 106) end
  local armour, nx, nw = vehicle.armour, x + 108, w - 122
  UI.text("Health", nx, y + 29, 60, 15, c.label)
  UI.bar(nx + 60, y + 34, nw - 96, 8, vehicle.hp / 900)
  UI.text(vehicle.hp, nx + nw - 34, y + 29, 34, 15, c.text, "right")
  UI.text("Front", nx, y + 48, 60, 15, c.label)
  UI.pips(nx + 60, y + 50, armour.front, 3)
  UI.text("Rear", nx, y + 67, 60, 15, c.label)
  UI.pips(nx + 60, y + 69, armour.rear, 3)
  UI.row("Speed", vehicle.pace, nx, y + 86, nw, 15)
  if vehicle.seats then UI.row("Seats", vehicle.seats, nx, y + 104, nw, 15) end
  UI.text(points(more.cost or vehicle.cost), nx, y + 126, nw, 17, c.text)
  if hot then
    local rows = {}
    for i, gun in ipairs(vehicle.guns or vehicle.guns_choice or {}) do rows[i] = { i == 1 and "Weapons" or "", gun } end
    UI.tip(vehicle.name, vehicle.text, rows)
  end
end

-- ---- a group of the force -------------------------------------------------------------------------------
--- A line of a force: { unit, n, leader, with = { units } }. more: less, more (what a step does, or nil),
--- cost (its points), origin, state. The buttons in it are its own; the line itself is the page's to click.
function UI.group_entry(entry, x, y, w, h, hot, more)
  more = more or {}
  local c, unit = UI.colors, W.units[entry.unit]
  local leader = entry.leader and W.units[entry.leader]
  UI.panel(x, y, w, h, more.state or hot and "hot" or nil)
  local mid = y + (h - 46) / 2
  UI.badge(leader or unit, x + 14, mid, 46)
  local steps = 130
  local with = entry.with or {}
  local shown = hot and (leader or unit)
  local right = x + w - 14 - 102 - steps - 14
  local wide = right - x - 72 - #with * 44 - 8
  UI.title(unit.name, x + 72, y + h / 2 - (leader and 23 or 12), wide, 18, more.state == "on" and c.on or c.text)
  if leader then UI.text(leader.name, x + 72, y + h / 2 + 2, wide, 15, c.label) end
  for i, id in ipairs(with) do
    local bx = right - (#with - i + 1) * 44
    if UI.hit(bx, mid + 3, 40, 40, { name = "with " .. id }) then shown = W.units[id] end
    UI.badge(W.units[id], bx, mid + 3, 40)
  end
  if UI.stepper(nil, entry.n, right + 14, y + (h - UI.ROW) / 2, steps, more.less, more.more, "count") then shown = nil end
  UI.text(points(more.cost), x + w - 112, y, 98, 17, c.text, "right", h)
  if shown then UI.unit_tip(shown) end
end

-- ---- support cards ----------------------------------------------------------------------------------------
--- A card of the support deck. more: state. What it does is beside it when it is hot, and on it when it is 90 high or more.
function UI.support_card(card, x, y, w, h, hot, more)
  more = more or {}
  local c, off = UI.colors, more.state == "off"
  UI.panel(x, y, w, h, more.state or hot and "hot" or nil)
  UI.icon(image("cards", card.army, card.id), x + 14, y + (h - 46) / 2, 46, 46, off and .45 or 1)
  local color, price = more.state == "on" and c.on or off and c.dim or c.text, card.price .. " " .. UI.resource(card.army)
  if h >= 90 then
    UI.title(card.name, x + 72, y + 5, w - 178, 18, color)
    UI.text(price, x + w - 110, y + 7, 90, 15, off and c.dim or c.label, "right")
    UI.paragraph(card.text, x + 72, y + 28, w - 86, 15, off and c.dim or c.label, "left", h - 30)
  else
    UI.title(card.name, x + 72, y + h / 2 - 25, w - 82, 18, color)
    UI.text(price, x + 72, y + h / 2 + 2, w - 90, 16, off and c.dim or c.label)
  end
  if hot then UI.tip(card.name, card.text, { card.once and { "Uses in a battle", 1 } or { "Ready again after", card.cools .. " seconds" } }) end
end

-- ---- conditions ---------------------------------------------------------------------------------------------
-- Until a tag has a picture, a sign for what kind of thing it is: hills, a clock, or the marks of a force.
local function sign(slot, x, y)
  local c = UI.colors
  UI.box(x, y, 42, 42)
  UI.color(c.fill)
  if slot == "ground" then
    g.polygon("fill", x + 7, y + 32, x + 17, y + 13, x + 27, y + 32)
    g.polygon("fill", x + 20, y + 32, x + 28, y + 20, x + 36, y + 32)
  elseif slot == "situation" then
    g.setLineWidth(3)
    g.circle("line", x + 21, y + 21, 12)
    g.line(x + 21, y + 13, x + 21, y + 21, x + 27, y + 24)
    g.setLineWidth(1)
  else
    for i = 0, 2 do g.polygon("fill", x + 9, y + 17 + i * 8, x + 21, y + 9 + i * 8, x + 33, y + 17 + i * 8, x + 33, y + 21 + i * 8, x + 21, y + 13 + i * 8, x + 9, y + 21 + i * 8) end
  end
end
--- A battle condition: its sign, its name and what it does. Returns the y below it.
function UI.condition(condition, x, y, w)
  local picture = rawget(_G, "wh_conditions_" .. condition.tag)
  if picture then UI.icon(picture, x, y, 42, 42) else sign(condition.slot, x, y) end
  local below = UI.title(condition.title, x + 54, y - 1, w - 54, 19)
  return math.max(y + 46, (UI.paragraph(condition.text, x + 54, below, w - 54, 16, UI.colors.label)))
end

-- ---- maps ----------------------------------------------------------------------------------------------------
--- A battle's map from above, from the places it names: both starts, the ground worth holding, the road and what is high.
function UI.map_sketch(id, x, y, w, h)
  local c, def = UI.colors, QM.Maps.find(W.id(id))
  local k = math.min(w / def.length, h / def.height)
  local mw, mh = def.length * k, def.height * k
  x, y = math.floor(x + (w - mw) / 2), math.floor(y + (h - mh) / 2)
  local function rect(a, color, alpha)
    UI.color(color, alpha)
    g.rectangle("fill", x + (a.from or 0) * k, y + (a.top or 0) * k, ((a.to or def.length) - (a.from or 0)) * k, ((a.bottom or def.height) - (a.top or 0)) * k)
  end
  rect({}, c.dark)
  local at = {}
  for _, a in ipairs(def.areas) do
    if a.kind == "place" then at[a.name] = a
    elseif a.radius then UI.color(c.light, .5) g.circle("fill", x + a.x * k, y + a.y * k, a.radius * k)
    else rect(a, c.light, .35) end
  end
  rect(at.road, c.light)
  rect(at.attacker_start, c.on)
  rect(at.defender_start, c.label)
  for _, name in ipairs({ "objective_a", "objective_b", "objective_c" }) do
    local a = at[name]
    UI.color(c.on)
    g.setLineWidth(2)
    g.circle("line", x + a.x * k, y + a.y * k, math.max(6, a.radius * k))
    g.setLineWidth(1)
  end
  UI.color(c.light)
  g.rectangle("line", x + .5, y + .5, mw - 1, mh - 1)
end
--- Under a sketch: which end is whose, and the map's name between them.
function UI.map_names(name, x, y, w)
  UI.text("You", x, y, 60, 15, UI.colors.on)
  UI.text(name, x + 60, y, w - 150, 15, UI.colors.label, "center")
  UI.text("The enemy", x + w - 90, y, 90, 15, UI.colors.label, "right")
end
