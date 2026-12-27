-- What helps the player to follow a battle: hints until he has done what they say, the page with all keys, captions for the
-- sounds that warn him, the colours of the two sides, and whether the screen shakes.
--
--   W.hints.done(id)            he has just done it. The ids are in HINTS
--   W.hints.heard(name, spot)   a cue was played there, or everywhere
--   W.hints.key(id)             what is written on the key of an action, "Ctrl 1", or nil
--   W.colours                   { allied = { r, g, b }, axis = { r, g, b } }: the same two tables all the time, whatever is in them
local W = MnB40k
local M = {}
local OWNER = W.id("hints")
local floor, max, min = math.floor, math.max, math.min
local g = love.graphics

local function here() return W.side("allied") ~= nil end

-- The sides' colours. ---------------------------------------------------------------------------------------------------
local PAIRS = {
  blue_orange = { { 0.45, 0.78, 1 }, { 1, 0.62, 0.25 } },
  yellow_blue = { { 1, 0.9, 0.3 }, { 0.4, 0.55, 1 } },
  turquoise_red = { { 0.3, 0.95, 0.88 }, { 1, 0.32, 0.26 } },
}
W.colours = { allied = {}, axis = {} }
local function dye()
  local pair = PAIRS[W.option("side_colours")] or PAIRS.blue_orange
  for i = 1, 3 do W.colours.allied[i], W.colours.axis[i] = pair[1][i], pair[2][i] end
end
dye()

-- Keys. -----------------------------------------------------------------------------------------------------------------
local WORDS = { pageup = "Page Up", pagedown = "Page Down", backspace = "Backspace", space = "Space" }
function M.key(id)
  local act = QM.Input.actionMap[id]
  local key = act and act.primaryKey
  if not key then return nil end
  local out = {}
  for part in key:gsub("%+$", "+plus"):gmatch("[^+]+") do out[#out + 1] = WORDS[part] or part:sub(1, 1):upper() .. part:sub(2) end
  return table.concat(out, " ")
end

-- Hints. ----------------------------------------------------------------------------------------------------------------
-- One at a time, in this order. fits(): whether he could do it now.
local HINTS = {
  { id = "send", text = "The group with the bright portrait at the bottom left is selected. Click on the ground, and it goes there.",
    fits = function() return W.hands.selected()[1] ~= nil end },
  { id = "choose", text = "Click on somebody from another group, or on another portrait, to select that group. Hold Shift to select more than one.",
    fits = function() return #W.groups.all("allied") > 1 end },
  { id = "view", text = "Turn the mouse wheel to see more of the battle or to look closer. The keys W, A, S and D move the view.",
    fits = function() return true end },
  { id = "line", text = "Hold the right mouse button on the ground, pull a line and let go. The group will stand along it. A right click without pulling turns the group to face that spot.",
    fits = function() local own = W.hands.selected()[1] return own ~= nil and own.kind ~= "vehicle" and #W.groups.men(own) > 1 end },
  { id = "skill", text = "The pictures above the portraits are what this group can do. Click on one. For most of them you then click on the spot or the enemy it is meant for.",
    fits = function() return W.hands.skills() > 0 end },
  { id = "card", text = "The cards at the bottom right bring help from outside, and each has a price on it. What you can spend is written above them, and you get more as the battle goes on.",
    fits = function() return #W.cards.hand("allied") > 0 end },
}
local WAIT = 3                  -- seconds from one hint to the next
local STAYS = 12                -- seconds a hint stays when he doesn't do what it says. The page of keys has them all
local shown, since, came = nil, 0, 0     -- the hint he sees, when the last one went, and when this one came
local function known() return W.records and W.records.setting("hints") or {} end
function M.done(id)
  if known()[id] then return end
  local new = { [id] = true }
  for k in pairs(known()) do new[k] = true end
  W.records.setting("hints", new)
  if shown and shown.id == id then shown, since = nil, W.now() end
end
--- The hint that is due, or nil.
function M.now()
  if W.watching or W.option("hints") == "off" or W.state.battle and W.state.battle.leaving or not QM.Hud then shown = nil return end
  if shown and W.now() - came >= STAYS then M.done(shown.id) end
  if shown and not known()[shown.id] and shown.fits() then return shown end
  shown = nil
  if W.now() - since < WAIT then return end
  for _, h in ipairs(HINTS) do if not known()[h.id] and h.fits() then shown, came = h, W.now() return h end end
end

local RIGHT, FOOT, WIDE = 1226, 540, 400           -- the box over the cards, left of the signs at the edge of the screen
local function box(title, text)
  W.ui.theme(W.side("allied").army)
  local c, high = W.ui.colors, W.ui.height(text, WIDE - 30, 17) + 40
  local x, y = RIGHT - WIDE, FOOT - high
  M.taken = { x, y, RIGHT, FOOT }
  g.setColor(0.04, 0.05, 0.05, 0.88)
  g.rectangle("fill", x, y, WIDE, high)
  W.ui.color(c.on)
  g.rectangle("fill", x, y, 3, high)
  W.ui.text(title, x + 16, y + 7, WIDE - 30, 15, c.on)
  W.ui.paragraph(text, x + 16, y + 28, WIDE - 30, 17, c.text)
end

-- Captions. -------------------------------------------------------------------------------------------------------------
local SAID = {
  waaagh_stage = "Orks are chanting, and it is getting louder", ork_waaagh = "Orks are bellowing for the Waaagh!",
  shadow = "A shriek goes through every head", scream = "A psychic scream", rumble = "The ground is rumbling",
  falling = "A shell is whistling down", rain = "Something is hissing down from the sky", lance_warming = "A deep hum from the sky, where a lance is warming up",
  alarm = "An alarm is ringing", teleport = "The crackle of a teleporter", flyer_guard = "An aircraft is coming", flyer_orks = "An aircraft is coming",
  flyer_tyranids = "Something with wings is screeching", wave_guard = "The next wave is coming", wave_orks = "The next wave is coming",
  wave_tyranids = "The next wave is coming",
}
local LASTS, LINES = 4, 3
local captions = {}
function M.heard(name, spot)
  if not SAID[name] or W.option("captions") ~= "on" or not here() then return end
  local text = SAID[name]
  if spot then
    local x0, _, x1 = QM.Camera.view()
    text = text .. (spot.x < x0 and ", left of here" or spot.x > x1 and ", right of here" or "")
  end
  for i, c in ipairs(captions) do if c.name == name then table.remove(captions, i) break end end
  captions[#captions + 1] = { name = name, text = "[" .. text .. "]", till = W.now() + LASTS }
  if #captions > LINES then table.remove(captions, 1) end
end
local function draw_captions()
  for i = #captions, 1, -1 do if W.now() > captions[i].till then table.remove(captions, i) end end
  for i, c in ipairs(captions) do
    local w, y = W.ui.width(c.text, 18) + 20, 396 - (#captions - i) * 28
    g.setColor(0, 0, 0, 0.75)
    g.rectangle("fill", floor(640 - w / 2), y, w, 26)
    W.ui.text(c.text, 640 - w / 2, y + 2, w, 18, { 255, 255, 255 }, "center")
  end
end

W.on("ready", function()
  QM.Camera.on_screen(function()
    M.taken = nil                        -- where the box is, for the signs at the edge of the screen
    if not here() or W.state.result then return end
    draw_captions()
    local b = W.state.battle
    local away = b and b.leaving
    if away then
      box("YOUR ARMY IS WITHDRAWING", ("%d of %d are off the map. If at least %d of them get away, it was done in good order."):format(away.off, away.from, math.ceil(away.from / 2)))
      return
    end
    local hint = M.now()
    if hint then box("HINT", hint.text) end
  end, OWNER)
end, OWNER)
W.on("card_played", function(side) if side == "allied" then M.done("card") end end, OWNER)
local function begin()
  shown, since, captions = nil, 0, {}
  dye()
end
W.on("battle_start", begin, OWNER)
W.on("watch", begin, OWNER)
W.every(0, function() if W.option("shake") == "off" then _G.screenShake = 0 end end, OWNER)
W.every(1, dye, OWNER)

-- The page. -------------------------------------------------------------------------------------------------------------
local ADVICE = {
  "Click on one of your people or on a portrait to select a group. Hold Shift to select several. Click on a portrait twice to look at the group.",
  "Click on the ground to send the group there, on an enemy to attack him, and on a vehicle of yours with free seats to get in.",
  "Hold the right mouse button and pull a line, and the group stands along it. A right click without pulling turns the group to face that spot.",
  "Click on one of your people twice to take him out of the group. Your clicks now move only him, until you select his group again.",
  "The pictures above the portraits are what the group can do, and the number says how many of them are ready. When you have to pick a spot for it, a right click calls it off.",
  "A group with a lot of people can be split in two, and two groups on foot can be joined.",
  "The cards at the bottom right bring help from outside. Each has its price on it, and what you can spend is written above them.",
  "Turn the mouse wheel to see the whole battle. From far away each group has a sign on the map, and you can click on it.",
  "In most battles you can withdraw. If at least half of your army gets off the map, your wounded come home as well.",
}
local function first_last(id, n) return function() local a, b = M.key(id .. 1), M.key(id .. n) return a and b and a .. " to " .. b end end
local function hud(id) return "hud:mud_and_blood_40000:" .. id end
local ROWS = {
  { "Select a group", first_last("mud_and_blood_40000_group_", 10) }, { "Groups 11 and 12", function() local a, b = M.key("mud_and_blood_40000_group_11"), M.key("mud_and_blood_40000_group_12") return a and b and a .. " and " .. b end }, { "Skills of the group", first_last("mud_and_blood_40000_skill_", 8) },
  { "Cards", first_last("mud_and_blood_40000_card_", 8) },
  { "Shape", hud("shape") }, { "Fire", hud("fire") }, { "Fire now!", hud("now") }, { "Fall back", hud("fall_back") }, { "Stop", hud("stop") },
  { "Get out", hud("get_out") }, { "Split", hud("split") }, { "Join", hud("join") }, { "Withdraw", hud("withdraw") },
  { "Look closer", "mud_and_blood_40000_zoom_in" }, { "See more", "mud_and_blood_40000_zoom_out" }, { "Move the view", "camera_left", "W, A, S, D" },
  { "Look under roofs", "fade_roofs" }, { "Hide the portraits and cards", "toggle_faces" }, { "Call off an order", nil, "Backspace" }, { "Pause", "pause" },
}
--- The keys of a battle: { { name, key }, ... }. Those of the mode it belongs to come last.
function M.keys()
  local out = {}
  for _, r in ipairs(ROWS) do
    local key = r[3] or type(r[2]) == "function" and r[2]() or type(r[2]) == "string" and M.key(r[2])
    if key then out[#out + 1] = { r[1], key } end
  end
  local type_ = W.state.mission and W.state.mission.type
  for _, act in ipairs(QM.Input.actions) do
    -- The orders of a scenario are only named while one is played, and stand on their buttons.
    if type_ and act.id:find("hud:" .. W.id(type_ .. "_"), 1, true) == 1 and act.name ~= "Order" and act.name ~= "Build" and M.key(act.id) then
      out[#out + 1] = { act.name, M.key(act.id) }
    end
  end
  return out
end
local function draw_page()
  local UI = W.ui
  UI.theme(W.side("allied").army)
  local c = UI.colors
  UI.color(c.back)
  g.rectangle("fill", 0, 0, 1280, 720)
  UI.title("KEYS AND HINTS", 40, 22, 700, 36, c.on)
  UI.panel(40, 80, 740, 580)
  local y = 96
  for _, text in ipairs(ADVICE) do y = UI.paragraph(text, 62, y, 696, 18, c.text) + 13 end
  UI.panel(800, 80, 440, 580)
  local rows = M.keys()
  local step = min(27, 552 / #rows)
  for i, r in ipairs(rows) do UI.row(r[1], r[2], 820, 92 + (i - 1) * step, 400, 17) end
  UI.text("Every key can be changed in the options, under Controls. Escape goes back.", 40, 676, 1200, 17, c.label)
end
-- CUSTOM: the pause menu's keyboard map shows the keys of the game's own battles, where 7 selects everybody and H stops the squad.
-- QM checked: QM.UI.replace knows menu pages, and the pause menu is none. A helper could be: QM.UI.replace(mod, "keyboard", draw).
W.on("ready", function()
  local pause_menu = require("includes/pauseMenu")
  local draw = pause_menu.draw
  function pause_menu.draw(...)
    if not here() then return draw(...) end
    if keyBoardShow ~= 1 then
      for _, b in ipairs(buttons) do if b.label == "pause_keyboard" then b.title = "KEYS AND HINTS" end end
      return draw(...)
    end
    g.push("all")
    g.origin()
    g.setScissor()
    draw_page()
    g.pop()
  end
end, OWNER)

return M
