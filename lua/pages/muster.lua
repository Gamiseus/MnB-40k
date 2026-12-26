-- Putting a force together: its groups on the left, and on the right what can be added or the group that was clicked.
-- What is allowed and what it costs is W.muster's. The page knows nothing of who opens it.
--
--   W.ui.open("muster", { army, origin, size, entries, cards, limits, done = function(entries, cards) end })
--   start = true: done starts the battle, and the button says so
--   about = function(x, y, w, h): draws what is known of the battle, on a tab of its own
--   tanks = false: the other side is known to have none, so nobody is warned about them
--   keep = function(entries, cards): called when the page is left, with the force as it is then
--
-- entries and cards are what it starts with and may be left out: it works on copies. done gets the new ones, and closes the
-- page with W.ui.back(). limits, for whoever can't have everything, all of it optional:
--   available = { [id] = n }     there are only so many of each, and nothing else
--   without = { [id] = true }    these can't be had
--   prices = { [id] = points }   what costs something else than usual
--   vehicles = n                 so many more groups of vehicles or monsters than usual
--   cards = { ids }              the support cards there are to pick from; {} for none
--   people = { { id, unit, name, rank, state, note, n } }    who there is, by name. Only those with the state "fit" can come,
--     and note says why the others can't, or anything else about somebody. n: this one is a whole brood of so many.
--     The entries then have roster = { ids }: the leader's first, then the unit's, then those who go along.
local W = _G.MnB40k
local UI = W.ui

local GROUPS, CARDS, STEPS = 12, 6, 50
local LEFT_W, RIGHT, RIGHT_W = 640, 700, 540
local START = 0.4                        -- how large a new group is, from its smallest to its largest
local TABS = { "UNITS", "VEHICLES", "SUPPORT", "ORIGIN", "BATTLE", "SAVED" }
local ROLES = { "Troops", "Leader", "Anti-tank", "Long range", "Close combat", "Specialist", "Support" }
local LONG = 400                         -- a weapon that reaches so far is for long range

local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end
local function has(list, id)
  for i, v in ipairs(list or {}) do if v == id then return i end end
end
local function item(id) return W.muster.item(id) end
local function points(n) return n == 1 and "1 point" or n .. " points" end
local function by_chance(n) return n and love.math.random(n) or love.math.random() end

-- What a unit is for, from its numbers and from what its pack lets it do.
local function role(id)
  local M, u, muster = W.muster, item(id), W.armies[item(id).army].muster
  local gun = W.weapons[u.weapon] or {}
  for _, g in pairs(muster.groups) do if has(g.leaders, id) then return 2 end end
  for _, want in ipairs(muster.wants or {}) do if has(want.units, id) then return 2 end end
  if u.node then return 2 end
  if select(2, M.size(id)) >= 10 then return 1 end
  if M.hurts_armour({ unit = id, n = 1, weapon = u.guns_choice and u.guns_choice[1] }) and gun.range ~= "melee" then return 3 end
  if type(gun.range) == "number" and gun.range >= LONG or type(gun.range) == "table" then return 4 end
  for _, g in pairs(muster.groups) do if has(g.with, id) then return 6 end end
  if gun.range == "melee" and u.hp > 150 then return 5 end
  return 7
end

-- What the list holds. ----------------------------------------------------------------------------------------------------
local function whole(p) return p.n ~= nil end
local function fit(p) return p.state == nil or p.state == "fit" end
local function person(data, id)
  for _, p in ipairs(data.limits.people or {}) do if p.id == id then return p end end
end
-- The unit of each place in a group, as its roster has them.
local function places(e)
  local out = { e.leader }
  for _ = 1, e.n do out[#out + 1] = e.unit end
  for _, id in ipairs(e.with or {}) do out[#out + 1] = id end
  return out
end
local function assign(data)
  if data.limits.people then W.muster.assign(data.entries, data.limits.people) end
end

local function sum(data) return W.muster.points(data.entries, data.origin, data.limits.prices) end
-- Whether the force is within its points and what there is.
local function in_reach(data)
  if sum(data) > data.size then return false, "points" end
  local there = data.limits.available
  for id, n in pairs(there and W.muster.used(data.entries) or {}) do if n > (there[id] or 0) then return false, "people" end end
  return true
end
-- Does something to a group and says whether that would be in reach. It is undone.
local function would(data, e, key, value)
  local was = e[key]
  e[key] = value
  local ok = in_reach(data)
  e[key] = was
  return ok
end

--- A new group of a unit, as large as makes sense and as there are points for. Or nil and why not.
local function new_group(data, id)
  local M, l, u = W.muster, data.limits, item(id)
  local entries = data.entries
  if #entries >= GROUPS then return nil, "You can command twelve groups at most. Take one out first." end
  if M.unique(id) and M.used(entries)[id] then return nil, "You can only have one of this unit." end
  if M.is_vehicle(id) then
    local n, most = 0, M.vehicles(data.army, data.size) + (l.vehicles or 0)
    for _, e in ipairs(entries) do if M.is_vehicle(e.unit) then n = n + 1 end end
    if n >= most then return nil, ("This battle has room for %d groups of vehicles or monsters, and you have them."):format(most) end
  end
  local e = { unit = id }
  for _, p in ipairs(l.people or {}) do
    if whole(p) and p.unit == id then
      local used = not fit(p)
      for _, o in ipairs(entries) do used = used or has(o.roster, p.id) end
      if not used then e.n, e.roster = p.n, { p.id } break end
      e.none = true
    end
  end
  if e.none and not e.roster then return nil, "Everybody you have of this unit is in the force, or can't come." end
  e.none = nil
  local low, high, step = M.size(id, data.origin)
  local rule = M.rule(id)
  if not e.n then
    e.n = low + math.floor((high - low) * START / step + 0.5) * step
    if rule.leader or u.leads and e.n > M.leads(id, data.origin) then
      for _, leader in ipairs(rule.leaders or {}) do
        local there = not (l.without and l.without[leader]) and (not l.available or (l.available[leader] or 0) > (M.used(entries)[leader] or 0))
        if there and not (M.unique(leader) and M.used(entries)[leader]) then e.leader = leader break end
      end
      if rule.leader == "must" and not e.leader then return nil, "There is nobody left to lead it: " .. item(rule.leaders[1]).name .. "." end
    end
    e.n = math.max(low, math.min(e.n, math.floor(((M.leads(e.leader or id, data.origin) or high) - low) / step) * step + low))
  end
  local choice = M.weapons(e)
  e.weapon = choice and choice[1]
  entries[#entries + 1] = e
  local ok, why = in_reach(data)
  while not ok and e.n - step >= low and not e.roster do
    e.n = e.n - step
    ok, why = in_reach(data)
  end
  if not ok and e.leader and rule.leader ~= "must" then
    e.leader = nil
    ok, why = in_reach(data)
  end
  local needs = M.price(e, data.origin, entries, l.prices)
  entries[#entries] = nil
  if ok then return e end
  if why == "people" then return nil, "Everybody you have of this unit is in the force, or can't come." end
  return nil, ("It costs %s at least, and you have %s left."):format(points(needs), points(math.max(0, data.size - sum(data))))
end

-- Worked out once after each change, not in every frame.
local function refresh(data)
  assign(data)
  data.problems, data.warnings = W.muster.check(data.entries, data.army, data.origin, data.size, data.tanks == false and {} or nil, data.limits)
  data.points, data.bodies = sum(data), W.muster.bodies(data.entries)
  data.why = {}
  for _, list in ipairs({ data.units, data.vehicles }) do
    for _, id in ipairs(list) do data.why[id] = select(2, new_group(data, id)) end
  end
  data.full = data.entries[1] ~= nil and data.units[1] ~= nil
  for _, id in ipairs(data.units) do data.full = data.full and data.why[id] ~= nil end
  if data.at and not data.entries[data.at] then data.at = nil end
end
local function keep(data)
  data.past[#data.past + 1] = { entries = copy(data.entries), cards = copy(data.cards) }
  if #data.past > STEPS then table.remove(data.past, 1) end
  data.said = nil
end
--- Every change goes through here, so that it can be undone.
local function change(data, fn)
  keep(data)
  fn()
  refresh(data)
end
local function undo(data)
  local last = table.remove(data.past)
  if not last then return end
  data.entries, data.cards, data.said = last.entries, last.cards, nil
  refresh(data)
end

-- Forces that build themselves. ---------------------------------------------------------------------------------------------
-- From people who come as whole broods: one that leads, then one of each kind in turn, as long as there are points.
local function from_people(data, rng)
  local kinds, order = {}, {}
  for _, p in ipairs(data.limits.people) do
    if fit(p) and W.muster.stands(p.unit, data.origin, data.size) then
      if not kinds[p.unit] then
        kinds[p.unit] = 0
        table.insert(order, item(p.unit).node and 1 or rng and rng(#order + 1) or #order + 1, p.unit)
      end
      kinds[p.unit] = kinds[p.unit] + 1
    end
  end
  data.entries = {}
  local any = true
  while any do
    any = false
    for _, id in ipairs(order) do
      local e = kinds[id] > 0 and new_group(data, id)
      kinds[id] = kinds[id] - 1
      if e then
        data.entries[#data.entries + 1], any = e, true
        assign(data)
      end
    end
  end
end
local function broods(data)
  for _, p in ipairs(data.limits.people or {}) do if whole(p) then return true end end
end
local function options(data) return { available = data.limits.available, prices = data.limits.prices, without = data.limits.without } end
local function suggest(data)
  change(data, function()
    if broods(data) then from_people(data) else data.entries = W.muster.suggest(data.army, data.origin, data.size, options(data)) end
  end)
end
local function random(data)
  change(data, function()
    if broods(data) then return from_people(data, by_chance) end
    local names = {}
    for _, t in ipairs(UI.of_army("templates", data.army)) do names[#names + 1] = t.id end
    data.entries = W.muster.build(data.army, data.origin, data.size, names[by_chance(#names)], by_chance, options(data))
  end)
end

-- Saved forces and codes. ------------------------------------------------------------------------------------------------------
local function saved(data)
  local all, mine = W.store("forces"), {}
  for _, f in ipairs(all) do if f.army == data.army then mine[#mine + 1] = f end end
  return mine, all
end
local function code(data) return W.muster.save(data.army, data.origin, data.entries) end
local function use(data, text, cards)
  local army, why, entries = W.muster.code(text)
  if not army then data.said = why return end
  if army ~= data.army then data.said = ("That force belongs to another army: %s."):format(W.armies[army].name) return end
  change(data, function()
    data.entries = entries
    if cards then
      data.cards = {}
      for _, id in ipairs(cards) do if has(data.deck, id) then data.cards[#data.cards + 1] = id end end
    end
  end)
  data.said = "The force has been loaded."
end
local function save(data)
  local mine, all = saved(data)
  local name = data.name ~= "" and data.name or data.army_name .. " " .. #mine + 1
  local f
  for _, o in ipairs(mine) do if o.name == name then f = o end end
  if not f then f = {} all[#all + 1] = f end
  f.name, f.army, f.points, f.groups, f.code, f.cards = name, data.army, data.points, #data.entries, code(data), copy(data.cards)
  data.name, data.said = "", ('"%s" has been saved.'):format(name)
end
local function copy_code(data)
  love.system.setClipboardText(code(data))
  data.said = "The code is on the clipboard. Paste it anywhere to share this force."
end
local function paste_code(data) use(data, love.system.getClipboardText() or "") end

-- Texts beside things. ----------------------------------------------------------------------------------------------------------
local function between(v)
  if type(v) ~= "table" then return v end
  local low, high = v.min or v[1], v.max or v[2]
  return low and high and low .. " to " .. high or low and low .. " or more" or high and "up to " .. high or nil
end
--- Everything there is to know about a unit, a vehicle or a story character.
local function tell(data, id, first)
  local M, u = W.muster, item(id)
  local rows = {}
  local function row(name, value) if value then rows[#rows + 1] = { name, value } end end
  local text = M.is_vehicle(id) and u.text or UI.abilities(u)
  if first then text = first .. "\n\n" .. text end
  row("Costs", M.price({ unit = id, n = 1 }, data.origin, { unpack(data.entries) }, data.limits.prices))
  if M.stands(id, data.origin, data.size) then
    local low, high = M.size(id, data.origin)
    row("In a group", low == high and low or low .. " to " .. high)
  end
  local leads = M.leads(id, data.origin)
  row("Keeps in line", leads and leads .. " Orks")
  row("Health", u.hp) row("Skill", u.cbt) row("Speed", u.speed or u.pace) row("Morale", u.morale)
  if type(u.armour) == "table" then
    row("Front armour", u.armour.front .. " of 3") row("Rear armour", u.armour.rear .. " of 3")
  else row("Armour", u.armour .. " of 3") end
  row("Seats", u.seats)
  local gun = W.weapons[u.weapon]
  if gun then
    -- Not "Damage": a hit takes only a part of it (A.PACE), so it is there to compare weapons, not to count hits.
    row("Weapon", gun.name) row("Range", between(gun.range)) row("Strength", between(gun.damage))
    row("Gets through armour", gun.penetration == 0 and "none" or gun.penetration and between(gun.penetration) .. " of 3")
  end
  for i, name in ipairs(u.guns or u.guns_choice or {}) do row(i == 1 and "Weapons" or "", name) end
  UI.tip(u.name, text, rows)
end
local function weapon_name(id) return W.weapons[id] and W.weapons[id].name or id end

--- Opens a group on the right, or closes it when it is open.
local function open(data, i) data.at, data.who = i ~= data.at and i or nil, nil end

-- The left side: the force. -----------------------------------------------------------------------------------------------------
local function draw_group(data, i, x, y, w, h, hot)
  local M, c, e = W.muster, UI.colors, data.entries[i]
  local u = item(e.unit)
  UI.box(x, y, w, h, i == data.at and "on" or hot and "hot" or nil)
  UI.badge(u, x + 5, y + 2, h - 4)
  UI.text(u.name, x + 44, y, 212, 17, i == data.at and c.on or c.text, "left", h)
  local shown, bx = hot and e.unit, x + 262
  for k, id in ipairs({ e.leader or false, unpack(e.with or {}) }) do
    if id then
      if UI.hit(bx, y + 1, 32, h - 2, { name = "with " .. k, run = function() open(data, i) end }) then shown = id end
      UI.badge(item(id), bx + 1, y + 3, h - 6)
    end
    bx = bx + (k == 1 and 38 or 33)
  end
  local gun = M.weapons(e) and weapon_name(e.weapon or M.weapons(e)[1])
  if gun or e.reserve then UI.text((gun or "") .. (gun and e.reserve and "\n" or "") .. (e.reserve and "(later)" or ""), x + 402, y, 90, 15, c.label, "left", h) end
  local low, high, step = M.size(e.unit, data.origin)
  local whole_one = e.roster and e.roster[1] and data.limits.people and whole(person(data, e.roster[1]))
  if low == high or whole_one then UI.text(e.n, x + 496, y, 96, 17, nil, "center", h)
  else
    local function to(n) return function() change(data, function() e.n = n end) end end
    if UI.stepper(nil, e.n, x + 496, y, 96, e.n - step >= low and to(e.n - step) or nil,
      e.n + step <= high and would(data, e, "n", e.n + step) and to(e.n + step) or nil, "count") then shown = nil end
  end
  UI.text(M.price(e, data.origin, data.entries, data.limits.prices), x + 594, y, 38, 17, nil, "right", h)
  if shown then tell(data, shown, e.reserve and "This group comes later, from the second minute on." or nil) end
end

local function draw_force(data)
  local c, x, y = UI.colors, UI.L, 82
  local over = data.points > data.size
  UI.title(("%d of %d points"):format(data.points, data.size), x, y, 250, 20, over and c.bad or c.text)
  UI.bar(x + 250, y + 8, 120, 12, data.points / data.size, over and c.bad or nil)
  UI.text(("%d of %d groups, %d in all"):format(#data.entries, GROUPS, data.bodies), x + 380, y + 2, 260, 17, c.label, "right")
  if #data.entries == 0 then
    UI.sheet(x, 128, LEFT_W, 150)
    UI.paragraph("There is nobody in this force yet. SUGGESTION puts together a good one to begin with. Or click the units on the right to add them one group at a time, and click a group here to change it.", x + 28, 150, LEFT_W - 56, 18, c.ink, "left", 106)
  else
    for _, head in ipairs({ { "Group", 44 }, { "Led by", 262 }, { "With", 334 }, { "Weapon", 402 }, { "Size", 526 }, { "Points", 580 } }) do
      UI.text(head[1], x + head[2], 111, 136, 15, c.dim)
    end
    UI.list(#data.entries, x, 131, LEFT_W, 454, UI.ROW, function(...) draw_group(data, ...) end,
      { name = "force", run = function(i) open(data, i) end })
  end
  local w = 155
  for i, b in ipairs({ { "SUGGESTION", suggest, true }, { "RANDOM", random, true }, { "UNDO", undo, #data.past > 0 },
    { "CLEAR", function() change(data, function() data.entries = {} end) end, #data.entries > 0 } }) do
    UI.button(b[1], x + (i - 1) * (w + 6), 598, w, 40, { state = not b[3] and "off" or nil, run = function() b[2](data) end })
  end
end

-- The right side: what can be added. ----------------------------------------------------------------------------------------------
local function add(data, id)
  local e = new_group(data, id)
  if e then change(data, function() data.entries[#data.entries + 1] = e end) end
end
local function price_of(data, id)
  return W.muster.price({ unit = id, n = 1 }, data.origin, { unpack(data.entries) }, data.limits.prices)
end

local tab = {}
function tab.UNITS(data, y)
  local c = UI.colors
  if data.full then
    UI.text("Nothing more fits. Point at a unit to see why.", RIGHT, y, RIGHT_W, 17, c.label)
    y = y + 28
  end
  UI.grid(#data.units, RIGHT, y, RIGHT_W, UI.BOTTOM - y, 256, 56, function(i, x, cy, w, h, hot)
    local id = data.units[i]
    local u, why = item(id), data.why[id]
    UI.panel(x, cy, w, h, why and "off" or hot and "hot" or nil)
    UI.badge(u, x + 6, cy + 10, 36, why and .45 or 1)
    UI.title(u.name, x + 46, cy + 5, w - 48, 17, why and c.dim or c.text, "left", 24)
    UI.text(ROLES[data.roles[id]], x + 46, cy + 31, 120, 15, why and c.dim or c.label)
    UI.text(points(price_of(data, id)), x + w - 100, cy + 31, 90, 15, why and c.dim or c.text, "right")
    if hot then tell(data, id, why) end
  end, { name = "units", gap = 7, run = function(i) add(data, data.units[i]) end })
end
function tab.VEHICLES(data, y)
  UI.grid(#data.vehicles, RIGHT, y, RIGHT_W, UI.BOTTOM - y, 254, 156, function(i, x, cy, w, h, hot)
    local id = data.vehicles[i]
    UI.vehicle_card(W.data("vehicles")[id], x, cy, w, h, false, { origin = data.origin, state = data.why[id] and "off" or hot and "hot" or nil, cost = price_of(data, id) })
    if hot then tell(data, id, data.why[id]) end
  end, { name = "vehicles", run = function(i) add(data, data.vehicles[i]) end })
end
function tab.SUPPORT(data, y)
  UI.text(("You take %d support cards into a battle, and have picked %d."):format(math.min(CARDS, #data.deck), #data.cards), RIGHT, y, RIGHT_W, 17, UI.colors.label)
  UI.grid(#data.deck, RIGHT, y + 28, RIGHT_W, UI.BOTTOM - y - 28, 266, 58, function(i, x, cy, w, h, hot)
    local id = data.deck[i]
    local on = has(data.cards, id)
    UI.support_card(W.data("cards")[id], x, cy, w, h, hot, { state = on and "on" or #data.cards >= CARDS and "off" or nil })
  end, { name = "cards", gap = 7, run = function(i)
    local id = data.deck[i]
    local at = has(data.cards, id)
    if at then change(data, function() table.remove(data.cards, at) end)
    elseif #data.cards < CARDS then change(data, function() data.cards[#data.cards + 1] = id end) end
  end })
end
function tab.ORIGIN(data, y)
  local o = W.data("origins")[data.origin]
  UI.icon(rawget(_G, "wh_factions_" .. o.army .. "_" .. o.id), RIGHT, y, 64, 64)
  UI.title(o.name, RIGHT + 80, y, RIGHT_W - 80, 24, nil, "left", 64)
  UI.sheet(RIGHT, y + 80, RIGHT_W, UI.height(o.text, RIGHT_W - 52, 18) + 40)
  UI.paragraph(o.text, RIGHT + 26, y + 100, RIGHT_W - 52, 18, UI.colors.ink)
end
function tab.BATTLE(data, y) data.about(RIGHT, y, RIGHT_W, UI.BOTTOM - y) end
function tab.SAVED(data, y)
  local c, mine, all = UI.colors, saved(data)
  UI.field("Name", data.name, RIGHT, y, 420, function(t) data.name = t end, "Any name")
  local some = #data.entries > 0
  UI.button("SAVE", RIGHT + 430, y - 1, 110, 36, { state = not some and "off" or nil, run = function() save(data) end })
  UI.button("COPY CODE", RIGHT, y + 46, 265, 36, { state = not some and "off" or nil, run = function() copy_code(data) end })
  UI.button("PASTE CODE", RIGHT + 275, y + 46, 265, 36, { run = function() paste_code(data) end })
  UI.paragraph(data.said or "A code is a short text with the whole force in it, to send to somebody else.", RIGHT, y + 92, RIGHT_W, 16, c.label, "left", 44)
  if #mine == 0 then UI.text("No force of this army has been saved yet.", RIGHT, y + 150, RIGHT_W, 17, c.dim) end
  UI.list(#mine, RIGHT, y + 146, RIGHT_W, UI.BOTTOM - y - 146, 40, function(i, x, ry, w, h, hot)
    local f = mine[i]
    UI.box(x, ry, w, h, hot and "hot" or nil)
    UI.text(f.name, x + 14, ry, 226, 17, nil, "left", h)
    UI.text((f.groups == 1 and "1 group, " or f.groups .. " groups, ") .. points(f.points), x + 244, ry, 230, 15, c.label, "right", h)
    UI.button("X", x + w - 40, ry + 4, 32, h - 8, { name = "delete", run = function()
      UI.ask("DELETE THIS FORCE?", ('"%s" will be gone for good.'):format(f.name), { "KEEP IT" }, { "DELETE", function() table.remove(all, has(all, f)) end, "danger" })
    end })
  end, { name = "saved", run = function(i) use(data, mine[i].code, mine[i].cards) end })
end

-- The right side: the group that was clicked. ------------------------------------------------------------------------------------
-- Somebody comes into the group or goes: another one of him, or in the place of the last of his unit where there is no room.
local function pick_person(data, e, p)
  local M = W.muster
  local low, high, step = M.size(e.unit, data.origin)
  local at = has(e.roster, p.id)
  if whole(p) then
    if not at then change(data, function() e.n, e.roster = p.n, { p.id } end) end
  elseif at then
    if p.unit == e.unit and step == 1 and e.n > low then change(data, function() e.n = e.n - 1 table.remove(e.roster, at) end) end
  else
    change(data, function()
      if p.unit == e.unit and step == 1 and e.n < high and would(data, e, "n", e.n + 1) then e.n = e.n + 1
      else
        for i = #e.roster, 1, -1 do
          if person(data, e.roster[i]).unit == p.unit then table.remove(e.roster, i) break end
        end
      end
      e.roster[#e.roster + 1] = p.id
    end)
  end
end
local function draw_people(data, e, y)
  local c, units, list, where = UI.colors, {}, {}, {}
  for _, id in ipairs(places(e)) do units[id] = true end
  for i, o in ipairs(data.entries) do for _, id in ipairs(o.roster or {}) do where[id] = i end end
  for _, p in ipairs(data.limits.people) do if units[p.unit] then list[#list + 1] = p end end
  UI.list(#list, RIGHT + 16, y, RIGHT_W - 32, 584 - y, 34, function(i, x, ry, w, h, hot)
    local p = list[i]
    local at = where[p.id]
    local here, free = at == data.at, fit(p) and not at
    UI.box(x, ry, w, h, here and "on" or not free and "off" or hot and "hot" or nil)
    local color = here and c.on or free and c.text or c.dim
    UI.text(p.name, x + 12, ry, 200, 17, color, "left", h)
    UI.text(here and "In this group" or at and "In group " .. at or p.note or p.rank or whole(p) and p.n .. " in all" or "", x + 216, ry, w - 228, 15, color, "right", h)
    if hot then tell(data, p.unit, p.rank and p.note and p.rank .. ". " .. p.note or p.rank or p.note) end
  end, { name = "people", run = function(i)
    local p = list[i]
    if fit(p) and (not where[p.id] or where[p.id] == data.at) then pick_person(data, e, p) end
  end })
end

local function draw_details(data, e, y)
  local M, c, u = W.muster, UI.colors, item(e.unit)
  local rule, l = M.rule(e.unit), data.limits
  local x, w, used = RIGHT + 16, RIGHT_W - 32, M.used(data.entries)
  local function free(id) return not (l.without and l.without[id]) and (not l.available or (l.available[id] or 0) > (used[id] or 0)) end

  if UI.hit(x, y, 78, 76, { name = "about" }) then tell(data, e.unit) end
  if W.data("units")[e.unit] or W.armies[u.army].creatures then UI.portrait(u, x, y, 78, 76, data.origin) else
    UI.box(x, y, 78, 76)
    UI.badge(u, x + 9, y + 8, 60)
  end
  local ry, rx, rw = y, x + 94, w - 94
  local whole_one = e.roster and e.roster[1] and l.people and whole(person(data, e.roster[1]))
  if rule.leaders and not whole_one then
    local names, ids, at = {}, {}, 1
    if rule.leader ~= "must" then names[1], ids[1] = "Nobody", false end
    for _, id in ipairs(M.choices(rule.leaders, l.available)) do
      if id == e.leader or free(id) and not (M.unique(id) and used[id]) then
        ids[#ids + 1], names[#names + 1] = id, item(id).name
        if id == e.leader then at = #ids end
      end
    end
    UI.dropdown("Leader", names, at, rx, ry, rw, function(i) change(data, function() e.leader = ids[i] or nil end) end)
    ry = ry + 42
  end
  local guns = M.weapons(e)
  if guns then
    local names = {}
    for i, id in ipairs(guns) do names[i] = weapon_name(id) end
    UI.dropdown("Weapon", names, has(guns, e.weapon) or 1, rx, ry, rw, function(i) change(data, function() e.weapon = guns[i] end) end)
    ry = ry + 42
  end
  ry = math.max(ry, y + 88)
  if not whole_one then
    local all = #(e.with or {})
    local most = rule.one_for and math.min(rule.most_with, math.floor(e.n / rule.one_for)) or rule.most_with or 0
    if rule.with then
      UI.text(rule.one_for and ("Who goes along: %d at most, one for every %d"):format(rule.most_with, rule.one_for) or ("Who goes along: %d at most"):format(most), x, ry, w, 16, c.label)
      ry = ry + 26
    end
    for _, id in ipairs(M.choices(rule.with, l.available)) do
      local n = 0
      for _, o in ipairs(e.with or {}) do if o == id then n = n + 1 end end
      if n > 0 or not (l.without and l.without[id]) then
        local function set(more)
          local with = copy(e.with or {})
          if more then with[#with + 1] = id else table.remove(with, has(with, id)) end
          return with[1] and with or nil
        end
        local function to(more) return function() change(data, function()
          e.with = set(more)
          local choice = M.weapons(e)
          e.weapon = choice and (has(choice, e.weapon) and e.weapon or choice[1]) or nil
        end) end end
        if UI.hit(x, ry, w - 130, 34, { name = "about " .. id }) then tell(data, id) end
        UI.badge(item(id), x, ry, 34)
        UI.text(item(id).name, x + 44, ry, 230, 17, nil, "left", 34)
        UI.text(points(price_of(data, id)), x + 274, ry, 94, 15, c.label, "right", 34)
        UI.stepper(nil, n, x + w - 126, ry, 126, n > 0 and to(false) or nil,
          all < most and free(id) and would(data, e, "with", set(true)) and to(true) or nil, id)
        ry = ry + 37
      end
    end
  end
  UI.checkbox("Keep this group back until the second minute", e.reserve == true, x, ry + 2, w, function(on) change(data, function() e.reserve = on or nil end) end)
  -- What it can do, where there is room to read it without pointing.
  local text = W.data("units")[e.unit] and UI.abilities(u) or u.text or ""
  ry = ry + 52
  if ry + UI.height(text, w, 15) < 580 then UI.paragraph(text, x, ry, w, 15, c.label, "left", 580 - ry) end
end

local function draw_group_page(data)
  local e = data.entries[data.at]
  local x, y = RIGHT, 82
  UI.panel(x, y, RIGHT_W, UI.BOTTOM - y)
  UI.title(("%d. %s"):format(data.at, item(e.unit).name), x + 20, y + 8, RIGHT_W - (data.limits.people and 200 or 40), 22, nil, "left", 34)
  if data.limits.people then
    UI.button(data.who and "EQUIPMENT" or "WHO GOES", x + RIGHT_W - 166, y + 10, 150, 32, { name = "who", run = function() data.who = not data.who end })
  end
  if data.who then draw_people(data, e, y + 54) else draw_details(data, e, y + 54) end
  UI.button("ADD MORE UNITS", x + 16, 592, 260, 38, { run = function() data.at = nil end })
  UI.button("TAKE THIS GROUP OUT", x + 286, 592, 238, 38, { state = "danger", run = function() change(data, function() table.remove(data.entries, data.at) data.at = nil end) end })
end

local function draw_messages(data)
  local c, all = UI.colors, {}
  for _, list in ipairs({ data.problems, data.warnings }) do for _, text in ipairs(list) do all[#all + 1] = text end end
  if #data.entries == 0 or not all[1] then return end
  local more = #all > 1
  if more and UI.hit(160, 664, 820, 50, { name = "messages" }) then UI.tip("What to think about", table.concat(all, "\n\n")) end
  UI.paragraph(all[1], 170, 666, more and 680 or 800, 17, data.problems[1] and c.bad or c.text, "left", 46)
  if more then UI.text(("and %d more"):format(#all - 1), 860, 664, 110, 16, c.link, "right", 46) end
end

UI.page("muster", {
  enter = function(data)
    local M, l = W.muster, copy(data.limits or {})
    data.limits, data.past, data.tab, data.name = l, {}, 1, ""
    data.army_name = W.data("origins")[data.origin].name
    if l.people and not l.available then
      l.available = {}
      for _, p in ipairs(l.people) do if fit(p) then l.available[p.unit] = (l.available[p.unit] or 0) + (p.n or 1) end end
    end
    -- What can be had at all: the rest isn't shown.
    local function there(id)
      return not (l.without and l.without[id]) and (not l.available or l.available[id]) and M.stands(id, data.origin, data.size)
        and (item(id).cost or l.prices and l.prices[id]) and true or false
    end
    data.units, data.vehicles, data.roles, data.deck = {}, {}, {}, l.cards or M.cards(data.army, 8)
    for _, kind in ipairs({ "units", "characters", "vehicles" }) do
      for _, u in ipairs(UI.of_army(kind, data.army)) do
        if there(u.id) and (kind ~= "characters" or l.available) then
          table.insert(kind == "vehicles" and data.vehicles or data.units, u.id)
          data.roles[u.id] = kind == "characters" and 2 or role(u.id)
        end
      end
    end
    local nr = {}
    for i, id in ipairs(data.units) do nr[id] = i end
    table.sort(data.units, function(a, b)
      if data.roles[a] ~= data.roles[b] then return data.roles[a] < data.roles[b] end
      return nr[a] < nr[b]
    end)
    data.entries = copy(data.entries or {})
    local cards = data.cards or M.cards(data.army)
    data.cards = {}
    for _, id in ipairs(cards) do if has(data.deck, id) then data.cards[#data.cards + 1] = id end end
    data.tabs, data.labels = {}, {}
    for _, name in ipairs(TABS) do
      if not (name == "VEHICLES" and not data.vehicles[1] or name == "SUPPORT" and not data.deck[1] or name == "BATTLE" and not data.about) then
        data.tabs[#data.tabs + 1] = name
        data.labels[#data.tabs] = name == "VEHICLES" and W.armies[data.army].creatures and "MONSTERS" or name
      end
    end
    refresh(data)
  end,
  leave = function(data) if data.keep then data.keep(copy(data.entries), copy(data.cards)) end end,
  key = function(key, data)
    if not love.keyboard.isDown("lctrl", "rctrl") then return false end
    if key == "z" then undo(data) return true end
    if key == "c" and data.entries[1] then copy_code(data) return true end
    if key == "v" then paste_code(data) data.at, data.tab = nil, #data.tabs return true end
  end,
  draw = function(data)
    UI.frame("YOUR FORCE", data.army_name)
    draw_force(data)
    if data.at then draw_group_page(data) else
      local y = UI.tabs(data.labels, data.tab, RIGHT, 82, RIGHT_W, function(i) data.tab, data.said = i, nil end)
      tab[data.tabs[data.tab]](data, y + 6)
    end
    draw_messages(data)
    local ready = not data.problems[1]
    UI.button(data.start and "START" or "READY", UI.R - 240, 666, 240, 46, { state = not ready and "off" or data.start and "main" or nil, run = function() data.done(copy(data.entries), copy(data.cards)) end })
  end,
})
