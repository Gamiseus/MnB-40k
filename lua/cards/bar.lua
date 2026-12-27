-- The player's hand of cards at the bottom right, with what he has to spend above it. The machine never comes here.
-- QM.Hud asks for the click and draws the circle. The price and the waiting are cards.lua's, as they are for the machine.
local W = MnB40k
local M = W.cards
local N = M.kit.N
local OWNER = "mud_and_blood_40000"
local SIDE = "allied"
local MOST, SIZE, GAP, RIGHT, TOP = 8, 48, 4, 1270, 630

local hand = {}
local start                             -- where the line he is drawing begins: { x, y, long }

local function shown_here() return W.side(SIDE) ~= nil end
local function here() return shown_here() and not W.watching end
local function tell(why) anounceStuff((why:gsub("%.$", ""))) end
local function play(id, x, y, x2, y2)
  local done, why = M.play(SIDE, id, x, y, x2, y2)
  if not done then tell(why) end
  return done
end
local function click(id, t)
  if M.card(id).aim ~= "line" then return play(id, t and t.x, t and t.y) end
  start = { x = t.x, y = t.y, long = N[id].long }
  return QM.Hud.aim(OWNER .. ":line", "spot", function(to)
    start = nil
    if to then play(id, t.x, t.y, to.x, to.y) end
  end)
end

local function slot(i) return OWNER .. ":card" .. i end
local function deal(i, id)
  local def = M.card(id)
  local price, cools = M.price(SIDE, id)
  QM.Hud.button(slot(i), {
    icon_image = def.icon and def.icon() or _G["wh_cards_" .. tostring(def.army) .. "_" .. id], name = def.name, text = def.text, count = price, cooldown = cools,
    rows = { { "Price", price .. " " .. W.ui.resource(W.side(SIDE).army) }, def.lasts and { "Lasts", def.lasts } or def.once and { "Uses in a battle", 1 } or { "Ready again after", cools .. " seconds" } },
    target = def.aim ~= "none" and {
      kind = "spot", radius = def.radius,
      valid = function(t)
        if not def.can then return true end
        local ok, why = def.can(SIDE, t.x, t.y)
        return ok, why and why:gsub("%.$", "")
      end,
    } or false,
    enabled_if = function()
      local ok, why, wait = M.ready(SIDE, id)
      if ok and def.aim == "none" and def.can then ok, why = def.can(SIDE) end
      return ok or (wait or 0) > 0, why and why:gsub("%.$", "")
    end,
    on_click = function(t) return click(id, t) end,
  })
end

W.on("ready", function()
  QM.Hud.hide(OWNER, "abilities", shown_here)
  QM.Hud.row(OWNER .. ":cards", { x = RIGHT, y = TOP, width = MOST * (SIZE + GAP), align = "right", size = SIZE, gap = GAP })
  for i = 1, MOST do
    QM.Hud.button(slot(i), {
      row = "cards", order = -i, name = "",             -- the row fills from the right
      shown_if = function()
        if not here() then return false end
        if i == 1 then hand = M.hand(SIDE) end
        local id = hand[i]
        if not id then return false end
        local _, _, wait = M.ready(SIDE, id)
        QM.Hud.state(slot(i)).cooldown = wait or 0
        return true
      end,
    })
  end
  for i = 1, MOST do
    QM.Input.registerAction({
      id = OWNER .. "_card_" .. i, name = "Card " .. i, category = "Cards", tab = "Mud and Blood 40000", default = "alt+" .. i,
      description = "The same as a click on the card. The first one is on the left.",
      when = function() return here() and player.gameState == 0 and pause ~= 1 and hand[i] ~= nil end,
      on_trigger = function() QM.Hud.press(slot(i)) end,
    })
  end
  local dealt = {}
  W.every(0.2, function()
    for i, id in ipairs(M.hand(SIDE)) do
      local now = id .. M.price(SIDE, id)
      if dealt[i] ~= now then
        dealt[i] = now
        deal(i, id)
      end
    end
  end, "cards")

  local g = love.graphics
  QM.Camera.on_screen(function()
    if not here() or #hand == 0 then return end
    local n, most = M.has(SIDE)
    local font = QM.UI.font(17)
    local text = W.ui.resource(W.side(SIDE).army) .. "  " .. n .. " / " .. most
    local x, y = RIGHT - font:getWidth(text), TOP - 26
    g.setFont(font)
    g.setColor(0, 0, 0)
    for i = -1, 1, 2 do g.print(text, x + i, y) g.print(text, x, y + i) g.print(text, x + i, y + 1) end
    g.setColor(1, 0.85, 0.35)
    g.print(text, x, y)
    for i = 1, #hand do
      local key = W.hints.key(OWNER .. "_card_" .. i)
      if key then W.hands.words(key, RIGHT - (#hand - i + 1) * (SIZE + GAP) + GAP, TOP + SIZE + 2, SIZE, { 0.8, 0.8, 0.76 }) end
    end
  end, OWNER .. ":cards")
  QM.Camera.on_map(function()
    if not start then return end
    local _, _, x, y = QM.Camera.mouse()
    local dx, dy = x - start.x, y - start.y
    local k = math.min(1, start.long / math.max(1, math.sqrt(dx * dx + dy * dy)))
    g.setColor(1, 0.85, 0.35, 0.9)
    g.setLineWidth(2)
    g.line(start.x, start.y, start.x + dx * k, start.y + dy * k)
  end, OWNER .. ":cards_line")
end, "cards")
W.on("battle_start", function() start = nil end, "cards")
