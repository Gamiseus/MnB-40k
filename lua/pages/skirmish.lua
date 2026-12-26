-- A single battle set up by hand: you on the left, the battle in the middle, the enemy on the right. What can be picked, and
-- what the battle then is, is W.modes.skirmish's.
local W = _G.MnB40k
local UI = W.ui

local SIDE_W, MIDDLE, MIDDLE_W = 360, 416, 448
local SLOTS = { ground = "The ground", situation = "The situation", forces = "The forces" }

local function names(list, first)
  local out, tips = { first and first[1] }, { first and first[2] }
  for _, row in ipairs(list) do
    local i = #out + 1
    out[i], tips[i] = row.name or row.title, row.plays and table.concat(row.plays, " ") or row.text
  end
  return out, tips
end
local function place_of(list, id)
  for i, row in ipairs(list) do if row.id == id then return i end end
end
-- After every change, so that nothing stays that no longer fits.
local function changed(data) W.modes.skirmish.fix(data.spec) data.said = nil end

--- A dropdown of rows from data/, and what is picked beside it when it is hot. first: { name, text } for picking none.
local function pick(label, name, list, id, x, y, w, set, first)
  local shown, tips = names(list, first)
  local skip = first and 1 or 0
  local at = id and place_of(list, id)
  at = at and at + skip or 1
  if UI.dropdown(label, shown, at, x, y, w, function(i) set(i > skip and list[i - skip].id or nil) end, { name = name, tips = tips }) and tips[at] then
    UI.tip(shown[at], tips[at])
  end
end

local function draw_army(data, side, x, title)
  local S, c, s = W.modes.skirmish, UI.colors, data.spec.sides[side]
  local w = SIDE_W - 40
  UI.panel(x, 84, SIDE_W, UI.BOTTOM - 84)
  UI.title(title, x + 20, 92, w, 22)
  pick(nil, side .. " army", S.armies(), s.army, x + 20, 126, w, function(id)
    s.army = id
    changed(data)
  end)
  pick(nil, side .. " origin", S.of("origins", s.army), s.origin, x + 20, 166, w, function(id)
    s.origin = id
    changed(data)
  end)
  UI.icon(rawget(_G, "wh_factions_" .. s.army .. "_" .. s.origin), x + SIDE_W - 56, 88, 34, 34)
  -- With the medals for it he can be one of the army's commanders. Then there is no room for the text, which stands beside each name.
  local commanders = side == "allied" and S.commanders(s.army) or {}
  if commanders[1] then
    pick(nil, "commander", commanders, s.commander, x + 20, 206, w, function(id)
      s.commander = id
      s.origin = id and S.commander(s.army, id).origin or s.origin
      changed(data)
    end, { "Nobody in particular", "You lead this army yourself." })
    UI.paragraph("Point at a name to read more about it.", x + 20, 250, w, 16, c.label)
  else UI.paragraph(W.data("origins")[s.origin].text, x + 20, 210, w, 16, c.label, "left", 172) end
  return x + 20, 394, w
end

local function draw_ours(data)
  local c, spec = UI.colors, data.spec
  local s = spec.sides.allied
  local x, y, w = draw_army(data, "allied", UI.L, "YOU")
  UI.text(spec.data.own and "Your own force" or "The suggested force", x, y, w - 100, 17, c.label)
  UI.text(W.muster.points(s.force, s.origin) .. " points", x + w - 110, y, 110, 17, nil, "right")
  for i, e in ipairs(s.force) do
    local cx, cy = x + (i - 1) % 4 * 80, y + 28 + math.floor((i - 1) / 4) * 46
    local u = W.muster.item(e.unit)
    if UI.hit(cx, cy, 76, 42, { name = "group " .. i }) then UI.tip(u.name, nil, { { "In this group", W.muster.bodies({ e }) }, e.leader and { "Led by", W.muster.item(e.leader).name } }) end
    UI.badge(u, cx, cy, 40)
    UI.text(W.muster.bodies({ e }), cx + 43, cy, 32, 17, nil, "left", 42)
  end
  UI.button("CHANGE YOUR FORCE", x, 584, w, 42, { run = function()
    UI.open("muster", { army = s.army, origin = s.origin, size = W.modes.skirmish.points(spec, "allied"), entries = s.force, cards = s.cards, limits = W.modes.skirmish.limits(s.army, spec.conditions, spec.map),
      done = function(entries, cards)
        s.force, s.cards, spec.data.own = entries, cards, true
        UI.back()
      end })
  end })
end

local function draw_theirs(data)
  local S, c, s = W.modes.skirmish, UI.colors, data.spec.sides.axis
  local x, y, w = draw_army(data, "axis", UI.R - SIDE_W, "THE ENEMY")
  local list = S.of("templates", s.army)
  local any = { "Any kind of force", "You find out what they have brought when you meet them." }
  pick(nil, "axis force", list, s.template, x, y, w, function(id)
    s.template = id
    changed(data)
  end, any)
  UI.paragraph(s.template and W.data("templates")[s.template].text or any[2], x, y + 42, w, 16, c.label, "left", 62)
  local function to(level) return S.LEVELS[level] and function()
    s.level = level
    changed(data)
  end end
  UI.stepper("Difficulty", S.LEVELS[s.level].name, x, 524, w, to(s.level - 1), to(s.level + 1))
  UI.paragraph(("The enemy has %d points, and you have %d."):format(S.points(data.spec, "axis"), S.points(data.spec, "allied")), x, 566, w, 16, c.label, "left", 60)
end

local function draw_battle(data)
  local S, c, spec = W.modes.skirmish, UI.colors, data.spec
  local x, w = MIDDLE + 20, MIDDLE_W - 40
  UI.panel(MIDDLE, 84, MIDDLE_W, UI.BOTTOM - 84)
  local at
  for i, s in ipairs(S.SIZES) do if s.points == spec.size then at = i end end
  local function to(i) return S.SIZES[i] and function()
    spec.size = S.SIZES[i].points
    changed(data)
  end end
  if UI.stepper("Size", spec.size .. " points", x, 98, w, to(at - 1), to(at + 1)) then UI.tip(S.SIZES[at].name, S.SIZES[at].text) end

  pick("Type of battle", nil, S.types(spec.sides.allied.army), spec.type, x, 138, w, function(id)
    spec.type = id
    changed(data)
  end)
  UI.paragraph(W.data("battles")[spec.type].text, x, 178, w, 16, c.label, "left", 74)

  pick("Place", nil, S.places(), spec.place, x, 258, w, function(id)
    spec.place = id
    changed(data)
  end, { "Anywhere", "Any map, and conditions from every place." })
  pick("Map", nil, S.maps(spec.place, spec.type), spec.map, x, 298, w, function(id)
    spec.map = id
    changed(data)
  end)
  UI.map_sketch(spec.map, x, 338, w, 84)
  UI.text("You", x, 424, 100, 15, c.on)
  UI.text("The enemy", x + w - 120, 424, 120, 15, c.label, "right")

  for i, slot in ipairs(S.SLOTS) do
    pick(SLOTS[slot], nil, S.conditions(spec, slot), S.condition(spec, slot), x, 408 + i * 40, w, function(id)
      S.set_condition(spec, slot, id)
      changed(data)
    end, { "Nothing special" })
  end
  UI.field("Seed", tostring(spec.seed), x, 572, w - 110, function(t)
    spec.seed = tonumber(t:match("^%d+$")) or spec.seed
  end, nil, 6)
  UI.button("NEW", x + w - 100, 571, 100, 36, { run = function() spec.seed = love.math.random(999999) end })
  UI.text("Same seed, same map and same enemy", x, 612, w, 15, c.dim)
end

local function paste(data)
  local spec, why = W.modes.skirmish.read(love.system.getClipboardText() or "")
  if spec then
    data.spec = spec
    W.modes.skirmish.keep(spec)
  end
  data.said = why or "The battle has been loaded."
end
local function copy_code(data)
  love.system.setClipboardText(W.modes.skirmish.code(data.spec))
  data.said = "The code is on the clipboard."
end

UI.page("skirmish", {
  enter = function(data) data.spec = W.modes.skirmish.current() end,
  key = function(key, data)
    if not love.keyboard.isDown("lctrl", "rctrl") then return false end
    if key == "c" then copy_code(data) return true end
    if key == "v" then paste(data) return true end
  end,
  draw = function(data)
    UI.theme(data.spec.sides.allied.army)
    UI.frame("SKIRMISH")
    draw_ours(data)
    draw_battle(data)
    UI.theme(data.spec.sides.axis.army)
    draw_theirs(data)
    UI.theme(data.spec.sides.allied.army)
    UI.button("ALL AT RANDOM", 160, 668, 210, 42, { run = function()
      data.spec, data.said = W.modes.skirmish.random(), nil
      W.modes.skirmish.keep(data.spec)
    end })
    UI.button("COPY CODE", 380, 668, 150, 42, { run = function() copy_code(data) end })
    UI.button("PASTE CODE", 540, 668, 150, 42, { run = function() paste(data) end })
    if data.said then UI.paragraph(data.said, 704, 666, 290, 16, nil, "left", 46) end
    UI.button("START", UI.R - 240, 666, 240, 46, { state = "main", run = function()
      local ok, why = W.battle.start(data.spec)
      if not ok then data.said = why end
    end })
  end,
})
