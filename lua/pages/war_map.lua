-- The war map: the galaxy, the sub-sector, a star system with its places, and beside it what there is to choose from this turn.
-- A click or the wheel goes closer, and Escape goes back out. A place has a page of its own, pages/place.lua.
--
-- CUSTOM: a page of ours and no scene of QM.Scenes. Checked: a drawn scene wants pictures, and there are none of the war yet, only
-- what changes each turn. It is drawn with QM.UI's look and typeface, its list of battles would be a panel over the map, and its
-- keys and Escape know nothing of the pages that open from here. A helper could be: scenes without layers, whose `draw` and
-- spots a mod's own pages can hold.
local W = _G.MnB40k
local UI = W.ui
local g = love.graphics
local sin, cos, pi, floor, min, max = math.sin, math.cos, math.pi, math.floor, math.min, math.max

local X, Y, WIDE, HIGH = UI.L, 84, 800, 494
local PANEL_X, PANEL_W = 856, UI.R - 856
local ZOOM = 0.3                       -- seconds that a step in or out takes

-- Who holds what has the same colours for every army, and a pattern beside the colour.
local SIDES = { one = { 98, 158, 224 }, two = { 224, 118, 178 } }
local function side_color(side) return side == "you" and UI.colors.on or SIDES[side] or UI.colors.light end
UI.side_color = side_color
--- A square in the colour of whoever holds something: filled, striped for the second enemy, empty for nobody.
function UI.owner(side, x, y, size)
  UI.color(UI.colors.dark)
  g.rectangle("fill", x - 1, y - 1, size + 2, size + 2)
  UI.color(side_color(side))
  if side == "two" then for i = 0, size - 2, 4 do g.rectangle("fill", x, y + i, size, 2) end
  elseif side then g.rectangle("fill", x, y, size, size) end
  g.rectangle("line", x + .5, y + .5, size - 1, size - 1)
end
--- The sign of a side's regiment, klan or fleet.
function UI.side_icon(c, side, x, y, size)
  local s = c.sides[side]
  if s then UI.icon(rawget(_G, "wh_factions_" .. s.army .. "_" .. tostring(s.origin)), x, y, size, size) end
end
--- "The Orks", to begin a sentence or to stand alone. "Nobody" for no side.
function UI.side_name(c, side) return side == "you" and "You" or side and (W.campaign.called(c, side):gsub("^%l", string.upper)) or "Nobody" end
--- "126 Requisition"
function UI.money(c, n) return ("%d %s"):format(n or c.money, W.campaign.own(c).currency) end

UI.KINDS = {
  story = "Story", attack = "Attack", relief = "Your site is under attack", errand = "Errand", personal = "Personal battle", rescue = "Rescue",
  extra = "Only for a while", hub = "Your hub is under attack", last = "The last battle",
}
--- A warning sign.
local function warning(x, y, size)
  UI.color(UI.colors.bad)
  g.polygon("fill", x, y + size, x + size / 2, y, x + size, y + size)
  UI.color(UI.colors.dark)
  g.rectangle("fill", x + size / 2 - 1, y + size * .38, 2, size * .3)
  g.rectangle("fill", x + size / 2 - 1, y + size * .78, 2, 2)
end
UI.warning = warning

--- One of the turn's offers in a list: what, where, against whom.
function UI.offer_row(c, o, x, y, w, h, state)
  local col, taken = UI.colors, W.modes.campaign.taken()
  local off = taken and taken.id ~= o.id
  UI.box(x, y, w, h, off and "off" or state)
  if o.kind == "rest" then
    UI.title("Rest", x + 14, y + 8, w - 28, 19, off and col.dim or col.text)
    UI.text("Nobody fights this turn.", x + 14, y + 38, w - 28, 15, off and col.dim or col.label)
    return
  end
  UI.title(o.name or W.data("battles")[o.type].name, x + 14, y + 6, w - 136, 19, off and col.dim or col.text)
  UI.text(o.points .. " points", x + w - 122, y + 9, 110, 15, off and col.dim or col.label, "right")
  local C = W.campaign
  UI.text(C.site(o.site).text.name .. ", " .. C.place_name(o.place), x + 14, y + 31, w - 24, 15, off and col.dim or col.label)
  local danger = o.kind == "relief" or o.kind == "hub"
  UI.text(taken and not off and "You have picked this battle" or UI.KINDS[o.kind], x + 14, y + 51, w - 62, 15, off and col.dim or danger and col.bad or col.on)
  if o.against then UI.side_icon(c, o.against, x + w - 36, y + 48, 24) end
end

-- What is at a place now. ---------------------------------------------------------------------------------------------------------
local function here(c, place)
  local fights, attacked, story = 0, false, nil
  for _, o in ipairs(c.offers) do
    if o.place == place then fights, story = fights + 1, story or o.op and o.name end
  end
  for _, p in ipairs((W.campaign.seen_plans(c))) do if W.campaign.place_of(p.site) == place and p.side ~= "you" then attacked = attacked or W.campaign.holds(c, p.site) end end
  return fights, attacked, story
end
-- A star at a place where a battle of the written story is waiting.
local function star(x, y, r)
  local points = {}
  for i = 0, 9 do
    local a, far = -pi / 2 + i * pi / 5, i % 2 == 0 and r or r * .45
    points[#points + 1], points[#points + 2] = x + cos(a) * far, y + sin(a) * far
  end
  UI.color(UI.colors.dark)
  g.circle("fill", x, y, r + 4)
  UI.color(UI.colors.on)
  for _, t in ipairs(love.math.triangulate(points)) do g.polygon("fill", t) end
end
local function battles_text(n) return n == 1 and "1 battle" or n .. " battles" end

-- The sky. --------------------------------------------------------------------------------------------------------------------------
local stars
local function sky(k)
  UI.color(UI.colors.dark)
  g.rectangle("fill", X, Y, WIDE, HIGH)
  if not stars then
    stars = {}
    for i = 1, 170 do stars[i] = { i * 0.618 % 1, i * 0.7548 % 1, 0.25 + 0.5 * (i * 0.377 % 1), i % 9 == 0 and 2 or 1 } end
  end
  for _, s in ipairs(stars) do
    g.setColor(1, 1, 1, s[3])
    g.rectangle("fill", floor(X + (s[1] * WIDE - WIDE / 2) * k + WIDE / 2), floor(Y + (s[2] * HIGH - HIGH / 2) * k + HIGH / 2), s[4], s[4])
  end
end

-- A spot that can be gone closer to: a circle that a click opens. Its name stands under it.
local function spot(data, name, x, y, r, label, more)
  local hot = UI.hit(x - r, y - r, 2 * r, 2 * r, { name = name, run = more.run })
  if hot then
    data.over = more.run
    UI.color(UI.colors.text)
    g.setLineWidth(2)
    g.circle("line", x, y, r + 3)
    g.setLineWidth(1)
  end
  if data.calm then
    -- The stars don't show through a name.
    local lw = max(UI.width(label, 17), more.under and UI.width(more.under, 15) or 0) + 10
    UI.color(UI.colors.dark, .8)
    g.rectangle("fill", x - lw / 2, y + r + 5, lw, more.under and 40 or 21)
    UI.text(label, x - 95, y + r + 5, 190, 17, more.off and UI.colors.dim or hot and UI.colors.on or UI.colors.text, "center")
    if more.under then UI.text(more.under, x - 95, y + r + 26, 190, 15, more.warn and UI.colors.bad or UI.colors.label, "center") end
  end
  return hot
end

local draw = {}
local dots
function draw.galaxy(data)
  if not dots then
    dots = {}
    for i = 1, 900 do
      local t = i / 900
      local a = (i % 2) * pi + t * 8.5 + (i * 0.618 % 1 - .5) * (0.9 - .4 * t)
      local r = 16 + 300 * t
      dots[i] = { cos(a) * r, sin(a) * r * .62, .8 - .5 * t, i % 5 == 0 and 3 or 2 }
    end
  end
  local cx, cy = X + WIDE / 2, Y + HIGH / 2
  local col = UI.colors.text
  for _, d in ipairs(dots) do
    g.setColor(col[1] / 255, col[2] / 255, col[3] / 255, d[3])
    g.rectangle("fill", floor(cx + d[1]), floor(cy + d[2]), d[4], d[4])
  end
  UI.color(UI.colors.text, .5)
  g.circle("fill", cx, cy, 11)
  spot(data, "Pankallis Sub-sector", cx + 218, cy - 66, 26, "Pankallis Sub-sector", { run = function() data.go("sector", cx + 218, cy - 66) end, under = "Your war" })
  UI.color(UI.colors.on)
  g.circle("fill", cx + 218, cy - 66, 7)
  for _, other in ipairs({ { "Armageddon", -250, 40 }, { "Tallarn", -96, -148 }, { "Valhalla", 60, 150 } }) do
    UI.color(UI.colors.label)
    g.circle("line", cx + other[2], cy + other[3], 7)
    if data.calm then
      UI.color(UI.colors.dark, .8)
      g.rectangle("fill", cx + other[2] - 56, cy + other[3] + 12, 112, 40)
      UI.text(other[1], cx + other[2] - 80, cy + other[3] + 12, 160, 17, UI.colors.label, "center")
      UI.text("Not yet", cx + other[2] - 80, cy + other[3] + 33, 160, 15, UI.colors.dim, "center")
    end
  end
end

local SYSTEMS = {
  { id = "vesper", name = "Vesper", x = 170, y = 330, sun = { 255, 214, 130 }, text = "The port of the three systems. Everything that is mined, grown or built in the other two goes through it, and so does anyone who wants to leave." },
  { id = "calder", name = "Calder", x = 610, y = 350, sun = { 255, 168, 96 }, text = "It grows the food for all three systems, and mines the ore." },
  { id = "hollin", name = "Hollin", x = 490, y = 105, sun = { 206, 224, 255 }, text = "It has a world of factories, a jungle that medicine is made from, and a world that nobody is allowed to visit." },
  { id = "dark_between", name = "The dark between", x = 356, y = 232, text = "The space between the three stars, where a hulk made of old wrecks and a moon of scrap are drifting." },
}
local function system(id) for _, s in ipairs(SYSTEMS) do if s.id == id then return s end end end
local function places_in(c, id)
  local out = {}
  for _, place in ipairs(W.campaign.places) do if c.places[place] and W.campaign.system_of(place) == id then out[#out + 1] = place end end
  return out
end
local function sun(x, y, r, colour)
  for i = 3, 1, -1 do
    UI.color(colour, .12 * i)
    g.circle("fill", x, y, r * (1 + .28 * (4 - i)))
  end
  UI.color(colour)
  g.circle("fill", x, y, r)
end
-- How many sites of some places each side has, and how many there are.
local function count(c, places)
  local n, all = { you = 0, one = 0, two = 0 }, 0
  for _, place in ipairs(places) do
    for _, s in pairs(W.data("places")[place].sites) do
      local owner = W.campaign.owner(c, s.id)
      if owner then n[owner] = n[owner] + 1 end
      all = all + 1
    end
  end
  return n, all
end
-- The same as a bar.
local function shares(c, places, x, y, w)
  local n, all = count(c, places)
  UI.color(UI.colors.light)
  g.rectangle("line", x + .5, y + .5, w - 1, 9)
  local at = x + 1
  for _, side in ipairs(W.campaign.SIDES) do
    local long = floor((w - 2) * n[side] / max(1, all))
    UI.color(side_color(side))
    if side == "two" then for i = 0, long - 1, 3 do g.rectangle("fill", at + i, y + 1, 2, 8) end else g.rectangle("fill", at, y + 1, long, 8) end
    at = at + long
  end
end

function draw.sector(data, c)
  UI.color(UI.colors.light, .5)
  for i = 1, 3 do
    local a, b = SYSTEMS[i], SYSTEMS[i % 3 + 1]
    g.line(X + a.x, Y + a.y, X + b.x, Y + b.y)
  end
  for _, s in ipairs(SYSTEMS) do
    local x, y, places = X + s.x, Y + s.y, places_in(c, s.id)
    local open, fights, story = false, 0, nil
    for _, place in ipairs(places) do
      open = open or W.campaign.is_open(c, place)
      local n, _, told = here(c, place)
      fights, story = fights + n, story or told
    end
    if s.sun then sun(x, y, 24, s.sun)
    else
      UI.color(UI.colors.light)
      for k = 0, 6 do g.rectangle("fill", x - 26 + k * 8, y - 8 + (k * 5) % 13, 9, 6 + k % 3 * 3) end
    end
    local hot = spot(data, s.name, x, y, 46, s.name, { off = not open, run = places[1] and function() data.go("system", x, y, s.id) end or nil,
      under = fights > 0 and battles_text(fights) or not places[1] and "Not part of this campaign" or not open and "The war hasn't come here yet" or nil })
    if places[1] and open and data.calm then shares(c, places, x - 50, y + (fights > 0 and 94 or 76), 100) end
    if story then star(x + 40, y - 38, 10) end
    if hot then
      local n, rows = count(c, places), {}
      for _, side in ipairs(W.campaign.SIDES) do if c.sides[side] then rows[#rows + 1] = { UI.side_name(c, side), n[side] == 1 and "1 site" or n[side] .. " sites" } end end
      UI.tip(s.name, s.text, places[1] and rows or {})
    end
  end
end

-- Where the places of a system stand, by how many there are, and what each looks like from far off.
local SPOTS = {
  { { 420, 220 } }, { { 270, 200 }, { 560, 250 } }, { { 230, 130 }, { 460, 300 }, { 680, 130 } }, { { 210, 120 }, { 370, 330 }, { 530, 120 }, { 690, 320 } },
  { { 200, 120 }, { 310, 330 }, { 430, 120 }, { 560, 330 }, { 690, 120 } },
}
local WORLDS = {
  vesper_ix = { 120, 136, 146 }, bridle = { 140, 128, 112 }, gants_furnace = { 190, 104, 54 }, saint_orlans_rest = { 150, 148, 120 }, pilgrim_anchorage = "station",
  harrows_tithe = { 172, 156, 74 }, calders_thirst = { 206, 158, 98 }, whitewake = { 196, 214, 226 }, anvil_secundus = { 152, 92, 70 }, thornmere = { 78, 130, 74 },
  lament = { 98, 84, 104 }, mother_of_splinters = "hulk", da_big_scrap = "scrap",
  tollivers_knot = "station", halfway = "station", the_candle = "station", mercy_annexe = "station", slip = "station", ork_embassy = "scrap", grey_market = { 122, 112, 104 },
  little_harrow = { 134, 160, 84 }, the_teeth = "scrap", watchpost_iona = { 150, 150, 158 }, the_quiet_moon = { 108, 108, 120 },
}
--- A place as it is seen from far off.
function UI.world(place, x, y, r, dim)
  local look = WORLDS[place] or { 130, 130, 130 }
  local a = dim and .35 or 1
  if type(look) == "table" then
    UI.color(look, a)
    g.circle("fill", x, y, r)
    -- Bands of weather, and the night side.
    g.setColor(1, 1, 1, .12 * a)
    for i = -1, 1 do
      local by = i * r * .5
      local half = math.sqrt(r * r - by * by) * .96
      g.rectangle("fill", x - half, y + by - r * .07, half * 2, r * .14)
    end
    g.setColor(0, 0, 0, .42 * a)
    g.arc("fill", "closed", x, y, r, -pi * .28, pi * .72)
    return
  end
  UI.color(UI.colors.label, a)
  if look == "station" then
    -- Four pixels thick at the size of the war map, and thinner on a map where it is smaller.
    local thick = max(1.5, r * .12)
    g.setLineWidth(thick)
    g.circle("line", x, y, r * .72)
    g.setLineWidth(1)
    g.rectangle("fill", x - r, y - thick * .75, 2 * r, thick * 1.5)
    g.rectangle("fill", x - thick * .75, y - r, thick * 1.5, 2 * r)
  else
    for k = 0, 10 do
      local bx, by = sin(k * 2.4) * r * .55, cos(k * 1.7) * r * (look == "hulk" and .28 or .55)
      local k = max(.4, min(1, r / 34))
      g.rectangle("fill", floor(x + bx - 8 * k), floor(y + by - 5 * k), (look == "hulk" and 22 or 13) * k, 9 * k)
    end
  end
end
--- Who holds the six sites of a place: a ring in six pieces.
function UI.ring(c, place, x, y, r)
  for _, s in pairs(W.data("places")[place].sites) do
    local from = -pi / 2 + (s.nr - 1) * pi / 3 + .07
    local to = from + pi / 3 - .14
    local owner = W.campaign.owner(c, s.id)
    UI.color(side_color(owner), owner and 1 or .7)
    if owner == "two" then
      g.setLineWidth(2)
      g.arc("line", "open", x, y, r - 2, from, to, 14)
      g.arc("line", "open", x, y, r + 3, from, to, 14)
    else
      g.setLineWidth(owner and 7 or 1)
      g.arc("line", "open", x, y, r, from, to, 14)
    end
  end
  g.setLineWidth(1)
end

function draw.system(data, c)
  local s, places = system(data.system), places_in(c, data.system)
  if s.sun then
    sun(X + 34, Y + HIGH / 2 - 20, 40, s.sun)
    UI.color(UI.colors.light, .4)
    for i = 1, 5 do g.arc("line", "open", X + 34, Y + HIGH / 2 - 20, 80 + i * 130, -.9, .9, 60) end
  end
  for i, place in ipairs(places) do
    local at = SPOTS[#places][i]
    local x, y, open = X + at[1], Y + at[2], W.campaign.is_open(c, place)
    local fights, attacked, story = here(c, place)
    UI.world(place, x, y, 34, not open)
    if open then UI.ring(c, place, x, y, 47) end
    local hot = spot(data, W.campaign.place_name(place), x, y, 54, W.campaign.place_name(place), {
      off = not open, warn = attacked, under = not open and "The war hasn't come here yet" or attacked and "Under attack" or fights > 0 and battles_text(fights) or nil,
      run = function() UI.open("place", { army = c.army, place = place }) end,
    })
    if hot then
      local _, n = W.campaign.majority(c, place)
      local rows = {}
      for _, side in ipairs(W.campaign.SIDES) do if c.sides[side] and n[side] > 0 then rows[#rows + 1] = { UI.side_name(c, side), n[side] == 1 and "1 site" or n[side] .. " sites" } end end
      if fights > 0 then rows[#rows + 1] = { "This turn", battles_text(fights) } end
      if story then rows[#rows + 1] = { "Story", story } end
      UI.tip(W.campaign.place_name(place), open and "" or "The war comes here in a later act.", open and rows or {})
    end
    if attacked then warning(x + 30, y - 52, 22) end
    if story then star(x - 40, y - 40, 11) end
  end
  data.legend = true
end

-- The key to the colours, and what the enemies are after.
local function legend(c)
  local x, y = X + 4, Y + HIGH + 12
  for _, side in ipairs({ "you", "one", "two", false }) do
    if side == false or c.sides[side] then
      local name = UI.side_name(c, side or nil)
      UI.owner(side or nil, x, y + 3, 14)
      UI.text(name, x + 22, y, 160, 16)
      x = x + 22 + UI.width(name, 16) + 26
    end
  end
  UI.text(c.mode == "story" and "The ring shows who holds a planet's six sites. A star marks a battle of the story." or "Each planet has six sites, and the ring shows who holds them.", X + 4, y + 26, WIDE - 8, 15, UI.colors.label)
end

-- What there is to choose from. ---------------------------------------------------------------------------------------------------------
--- Everything about an offer that is known before it is picked, for a tip.
local function tell(c, o)
  local rows = { { "Against", o.against and UI.side_name(c, o.against) or o.versus and (o.versus.name or W.data("origins")[o.versus.origin].name) or "Others" } }
  if o.commander then rows[#rows + 1] = { "Led by", W.data("commanders")[o.commander].name } end
  for i, e in ipairs(o.conditions) do if o.known[i] then rows[#rows + 1] = { "Condition", W.data("conditions")[e.id].title } end end
  UI.tip(o.name or W.data("battles")[o.type].name, o.why .. "\n\n" .. o.gain .. "\n\n" .. o.leave, rows)
end
local function turn_panel(data, c)
  local K, col = W.modes.campaign, UI.colors
  local y = 84
  if c.event then
    UI.button("SOMETHING HAS COME UP", PANEL_X, y, PANEL_W, 48, { state = "main", run = function() UI.open("came_up", { army = c.army }) end })
    y = y + 56
  else
    UI.title("THIS TURN", PANEL_X, y - 4, PANEL_W, 22)
    y = y + 28
  end
  local taken = K.taken()
  UI.list(#c.offers, PANEL_X, y, PANEL_W, UI.BOTTOM - y, 76, function(i, x, ry, w, h, hot)
    local o = c.offers[i]
    UI.offer_row(c, o, x, ry, w, h, taken and taken.id == o.id and "on" or hot and "hot" or nil)
    if hot and o.kind ~= "rest" then tell(c, o) elseif hot then UI.tip("Rest", o.gain .. " " .. o.leave) end
  end, { name = "offers", gap = 8, run = function(i)
    local o = c.offers[i]
    if taken and taken.id == o.id then return K.take(o) end
    if o.kind ~= "rest" then UI.open("place", { army = c.army, place = o.place, site = o.site, offer = o.id })
    elseif not taken then
      UI.ask("REST THIS TURN?", o.why .. " " .. o.gain .. " " .. o.leave, { "NO" }, { "REST", K.rest })
    end
  end })
  if #c.offers == 0 then UI.text("There is nothing to choose from.", PANEL_X, y, PANEL_W, 17, col.label) end
end
--- The buttons along the bottom that the map and a place's page share.
function UI.war_buttons(c)
  local hub, x = W.armies[c.army].hub, 146
  local function to(label, page, w, state)
    UI.button(label:upper(), x, 668, w, 40, { state = state, run = function() UI.open(page, { army = c.army }) end })
    x = x + w + 7
  end
  if W.hub.has(c.army) then to(hub.door, "hub", 126) end
  to(hub.people, "barracks", 182)
  to(hub.kit, "armoury", 188, c.adapting and "on" or nil)
  to(hub.wall, "wall", 182)
  to("The war so far", "war_so_far", 182)
end
--- What the turn is, for the right of a page's name.
function UI.turn_text(c)
  local turn = c.length and not c.after and ("Turn %d of %d"):format(c.turn, c.length) or "Turn " .. c.turn
  return turn .. "     " .. UI.money(c)
end

UI.page("war_map", {
  enter = function(data)
    local c = W.modes.campaign.current()
    data.level, data.system = "system", W.campaign.system_of(c.last_place or c.home)
    data.zoomed = -ZOOM
    -- Goes to another level: from the spot at x, y on the way in, to the middle on the way out.
    data.go = function(level, x, y, id)
      data.closer = level ~= "galaxy" and (level == "system" or data.level == "galaxy")
      data.level, data.system, data.from, data.zoomed = level, id or data.system, { x or X + WIDE / 2, y or Y + HIGH / 2 }, love.timer.getTime()
    end
  end,
  back = function(data)
    if data.level == "galaxy" then return false end
    data.go(data.level == "system" and "sector" or "galaxy")
    return true
  end,
  wheel = function(dy, data)
    if dy > 0 and data.over then data.over() elseif dy < 0 and data.level ~= "galaxy" then data.go(data.level == "system" and "sector" or "galaxy") end
  end,
  draw = function(data)
    local c = W.modes.campaign.current()
    if not c then return UI.back() end
    local name = data.level == "galaxy" and "THE GALAXY" or data.level == "sector" and "PANKALLIS SUB-SECTOR" or system(data.system).name:upper()
    UI.frame(name, UI.turn_text(c))
    data.over, data.legend = nil, nil
    -- 0 to 1 while it moves. Names and marks come once it stands still.
    local t = min(1, (love.timer.getTime() - data.zoomed) / ZOOM)
    data.calm = t >= 1
    sky(data.calm and 1 or data.closer and .8 + .2 * t or 1.25 - .25 * t)
    g.setScissor(X, Y, WIDE, HIGH)
    g.push()
    if not data.calm then
      local k = data.closer and .25 + .75 * t or 1.8 - .8 * t
      local fx, fy = data.from[1] + (X + WIDE / 2 - data.from[1]) * t, data.from[2] + (Y + HIGH / 2 - data.from[2]) * t
      g.translate(fx, fy)
      g.scale(k, k)
      g.translate(-(X + WIDE / 2), -(Y + HIGH / 2))
    end
    draw[data.level](data, c)
    g.pop()
    g.setScissor()
    UI.color(UI.colors.light)
    g.rectangle("line", X + .5, Y + .5, WIDE - 1, HIGH - 1)
    if data.legend then legend(c)
    else UI.text(data.level == "galaxy" and "Click the sub-sector to go closer." or "Click a system to see its places.", X + 4, Y + HIGH + 12, WIDE - 8, 16, UI.colors.label) end
    turn_panel(data, c)
    UI.war_buttons(c)
    UI.button("SAVE AND LEAVE", UI.R - 190, 668, 190, 40, { run = function()
      W.modes.campaign.save()
      UI.out()
    end })
  end,
})
