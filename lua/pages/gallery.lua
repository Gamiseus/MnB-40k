-- Every widget in every state, in the look of each army. In debug mode only, under Mod Operations: for
-- trying a change to a look or a widget, and the first place to see how one is called.
local W = _G.MnB40k
local UI = W.ui

local TABS = { "BOXES", "SETTINGS", "UNITS", "FORCE", "SUPPORT" }
local STATES = { { "Normal" }, { "Under the mouse", "hot" }, { "Chosen", "on" }, { "Off", "off" } }
local LONG = "Hold the crossing until the last truck is over. The enemy has more vehicles than we do, and he will use them as soon as the fog lifts. Keep the anti-tank guns hidden until then."

local draw = {}
function draw.BOXES(data, y)
  local c = UI.colors
  for i, s in ipairs(STATES) do
    local x = 40 + (i - 1) * 150
    UI.panel(x, y, 138, 84, s[2])
    UI.text(s[1], x + 12, y + 10, 114, 16, s[2] == "on" and c.on or c.text, "center", 64)
  end
  local x = 40
  for _, b in ipairs({ { "NORMAL" }, { "CHOSEN", "on" }, { "ATTACK", "main" }, { "DISMISS", "danger" }, { "OFF", "off" } }) do
    if UI.button(b[1], x, y + 104, 108, 40, { state = b[2], run = function() data.said = b[1] end }) then
      UI.tip(b[1], b[2] == "off" and "It says here why it can't be pressed." or "A button, and what it does.", { { "Costs", "2 Command" }, { "Ready again after", "40 seconds" } })
    end
    x = x + 120
  end
  x = 50
  for _, l in ipairs({ { "A LINK" }, { "CHOSEN LINK", "on" }, { "OFF LINK", "off" } }) do
    local _, lx, lw = UI.link(l[1], x, y + 166, "left", { state = l[2], run = function() data.said = l[1] end })
    x = lx + lw + 24
  end
  UI.panel(40, y + 214, 588, 276)
  UI.row("Battles won", 12, 64, y + 234, 250)
  UI.row("Pressed", data.said or "nothing", 64, y + 262, 250)
  UI.text("Half full", 340, y + 234, 100, 17, c.label)
  UI.bar(450, y + 238, 154, 12, .5)
  UI.text("Armour", 340, y + 262, 100, 17, c.label)
  UI.pips(450, y + 264, 2, 3)
  for i, h in ipairs({ { "Healthy", 100, 100 }, { "Wounded", 55, 70 }, { "Close to death", 20, 60 } }) do
    UI.text(h[1], 64, y + 290 + i * 26, 180, 17, c.label)
    UI.health(250, y + 292 + i * 26, 354, 14, h[2], h[3], 100)
  end
  UI.track(64, y + 422, 540, 2, { "Landing", "Bridgehead", "Crossing", "The city", "Last stand" })
  UI.sheet(652, y, 588, 176)
  UI.title("ORDERS", 680, y + 18, 532, 24, c.ink)
  UI.paragraph(LONG, 680, y + 56, 532, 18, c.ink, "left", 100)
  UI.panel(652, y + 196, 588, 294)
  local cy = y + 216
  for _, id in ipairs({ "low_sun", "local_militia", "no_officers" }) do cy = UI.condition(W.data("conditions")[id], 676, cy, 540) + 14 end
end

function draw.SETTINGS(data, y)
  local v = data.values
  UI.panel(40, y, 588, 330)
  UI.stepper("Battle size", v.size .. " points", 64, y + 24, 540,
    v.size > 200 and function() v.size = v.size - 200 end or nil, v.size < 1200 and function() v.size = v.size + 200 end or nil)
  UI.slider("Enemy points", v.enemy, 50, 200, 5, function(n) return n .. "%" end, 64, y + 72, 540, function(n) v.enemy = n end)
  UI.dropdown("Map", v.maps, v.map, 64, y + 120, 540, function(i) v.map = i end)
  UI.field("Name of the regiment", v.name, 64, y + 168, 540, function(t) v.name = t end, "Type a name")
  UI.checkbox("Wounds take a battle or two to heal", v.wounds, 64, y + 216, 540, function(on) v.wounds = on end)
  UI.checkbox("Enemies attack from every side at once, and there is no time to prepare", v.sides, 64, y + 264, 540, function(on) v.sides = on end)
  UI.button("ASK A QUESTION", 40, y + 354, 260, 44, { run = function()
    UI.ask("SEND THEM IN?", "Nobody has scouted this place. You can wait a day and send a patrol first, but the enemy will be stronger by then.",
      { "WAIT", function() data.said = "WAIT" end }, { "ATTACK NOW", function() data.said = "ATTACK NOW" end, "main" })
  end })
  UI.text(data.said and "Pressed: " .. data.said or "Nothing pressed", 324, y + 354, 300, 17, UI.colors.label, "left", 44)
  UI.list(40, 652, y, 588, 490, 34, function(i, x, ry, w, h, hot)
    UI.box(x, ry, w, h, i == data.row and "on" or hot and "hot" or nil)
    UI.text("Soldier " .. i, x + 14, ry, 200, 17, nil, "left", h)
    UI.text(i % 3 == 0 and "Wounded" or "Fit", x + w - 164, ry, 150, 17, i % 3 == 0 and UI.colors.bad or UI.colors.label, "right", h)
  end, { run = function(i) data.row = i end })
end

function draw.UNITS(data, y)
  local units = data.units
  UI.grid(60, 40, y, 1200, UI.BOTTOM - y, UI.CARD_W, UI.CARD_H, function(i, x, cy, w, h, hot)
    UI.unit_card(units[(i - 1) % #units + 1], x, cy, w, h, hot, { state = i == data.card and "on" or nil })
  end, { name = "units", run = function(i) data.card = i end })
end

function draw.FORCE(data, y)
  UI.list(#data.force, 40, y, 870, UI.BOTTOM - y, 60, function(i, x, ry, w, h, hot)
    local e = data.force[i]
    UI.group_entry(e, x, ry, w, h, hot, { state = i == data.group and "on" or nil, cost = (W.units[e.unit].cost or 0) * e.n,
      less = e.n > 5 and function() e.n = e.n - 1 end or nil, more = e.n < 10 and function() e.n = e.n + 1 end or nil })
  end, { name = "force", gap = 10, run = function(i) data.group = i end })
  UI.grid(#data.vehicles, 930, y, 310, UI.BOTTOM - y, UI.CARD_W, UI.CARD_H, function(i, x, cy, w, h, hot)
    UI.vehicle_card(data.vehicles[i], x, cy, w, h, hot, { state = i == data.vehicle and "on" or nil })
  end, { name = "vehicles", run = function(i) data.vehicle = i end })
end

function draw.SUPPORT(data, y)
  UI.grid(#data.cards, 40, y, 1200, UI.BOTTOM - y, 285, 70, function(i, x, cy, w, h, hot)
    UI.support_card(data.cards[i], x, cy, w, h, hot, { state = i == data.card and "on" or i % 5 == 0 and "off" or nil })
  end, { name = "cards", run = function(i) data.card = i end })
end

UI.page("gallery", {
  enter = function(data)
    data.army = data.army or UI.armies()[1].id
    data.tab = data.tab or 1
    data.values = { size = 600, enemy = 100, map = 1, name = "", wounds = true, sides = false,
      maps = { "Hab ruins", "Refinery", "Jungle", "Ice field", "Trench line", "Scrapyard", "Cathedral", "Spaceport", "Canyon", "Marsh", "Bridge", "Hive tunnels" } }
  end,
  draw = function(data)
    -- What this army has, again for another one.
    if data.of ~= data.army then
      data.of = data.army
      data.units, data.vehicles, data.cards, data.force = UI.of_army("units", data.army), UI.of_army("vehicles", data.army), UI.of_army("cards", data.army), {}
      for i = 1, 14 do
        local u = data.units
        data.force[i] = { unit = u[i].id, n = 5 + i % 6, leader = i % 2 == 1 and u[#u - i].id or nil, with = i % 3 == 0 and { u[2].id, u[4].id } or nil }
      end
    end
    UI.frame("WIDGETS")
    local x = 720
    for _, pack in ipairs(UI.armies()) do
      local _, lx, lw = UI.link(pack.name, x, 25, "left", { state = pack.id == data.army and "on" or nil, run = function() data.army = pack.id end }, 18)
      x = lx + lw + 30
    end
    local y = UI.tabs(TABS, data.tab, 40, 86, 1200, function(i) data.tab = i end)
    draw[TABS[data.tab]](data, y + 8)
  end,
})

if require("qm").debug then
  QM.Menu.registerMenuButton({ modId = "mud_and_blood_40000", id = "gallery", title = "Widgets", subtitle = "Mud and Blood 40000",
    description = "Every widget of the mod's pages, in the look of each army.", on_click = function() UI.open("gallery") end })
end
