-- What money buys between battles: equipment and who carries it, improvements to the hub, and in a swarm its adaptations.
local W = _G.MnB40k
local UI = W.ui

local function campaign() return W.modes.campaign.current() end
local function save() W.modes.campaign.save() end
local function kit(id) return W.data("kit").equipment[id] end

-- Equipment: what can be bought on the left, on the right what lies in the store and who could have it. -------------------------------
local function draw_shop(c, x, y, w)
  local C, col, list = W.campaign, UI.colors, {}
  -- What can be bought now comes first.
  for _, open in ipairs({ true, false }) do for _, e in ipairs(W.campaign.shop(c)) do if (e.open and true or false) == open then list[#list + 1] = e end end end
  UI.title("FOR SALE", x, y, w, 20)
  if #list == 0 then UI.text("There is nothing for sale.", x, y + 34, w, 17, col.label) end
  UI.list(#list, x, y + 32, w, UI.BOTTOM - y - 32, 124, function(i, lx, ly, lw, lh)
    local e = list[i]
    local item = kit(e.item)
    UI.panel(lx, ly, lw, lh, not e.open and "off" or nil)
    UI.title(item.name, lx + 18, ly + 8, lw - 180, 19, not e.open and col.dim or nil)
    UI.text(e.trader and "Sold by " .. e.trader or item.who:gsub("^%l", string.upper), lx + 18, ly + 34, lw - 180, 15, col.dim)
    UI.paragraph(item.text, lx + 18, ly + 52, lw - 180, 15, col.label, "left", 70)
    local off = not e.open or not C.can_pay(c, e.price)
    UI.text(UI.money(c, e.price), lx + lw - 154, ly + 14, 138, 15, col.label, "right")
    if UI.button("BUY", lx + lw - 134, ly + 48, 118, 38, { state = off and "off" or nil, run = function() if C.buy(c, e.item) then save() end end }) and not e.open then
      UI.tip(item.name, "You can't get it yet. Its text says where it comes from.")
    end
  end, { name = "shop", gap = 8 })
end
local function draw_store(data, c, x, y, w)
  local C, col = W.campaign, UI.colors
  UI.title("IN YOUR STORE", x, y, w, 20)
  if #c.stock == 0 then
    UI.paragraph("The store is empty. What you buy or find lies here until you give it to somebody.", x, y + 34, w, 17, col.label)
    return
  end
  data.at = math.min(data.at or 1, #c.stock)
  local rows = math.min(3, #c.stock)
  UI.list(#c.stock, x, y + 32, w, rows * 44, 40, function(i, lx, ly, lw, lh, hot)
    local item = kit(c.stock[i].item)
    UI.box(lx, ly, lw, lh, i == data.at and "on" or hot and "hot" or nil)
    UI.text(item.name, lx + 14, ly, lw - 28, 17, i == data.at and col.on or nil, "left", lh)
    if hot then UI.tip(item.name, item.text) end
  end, { name = "stock", run = function(i) data.at = i end })
  y = y + 32 + rows * 44 + 10
  local item, list = c.stock[data.at].item, {}
  for _, p in ipairs(c.people) do if C.kit_fits(c, item, p) and (p.state == "fit" or p.state == "wounded") then list[#list + 1] = p end end
  UI.text("Who gets it?", x, y, w, 17, col.on)
  if #list == 0 then UI.text("Nobody you have can use it.", x, y + 28, w, 17, col.label) end
  UI.grid(#list, x, y + 28, w, UI.BOTTOM - y - 28, 270, 46, function(i, lx, ly, lw, lh, hot)
    local p = list[i]
    UI.box(lx, ly, lw, lh, hot and "hot" or nil)
    UI.badge(C.unit(p.unit), lx + 4, ly + 4, 38)
    UI.text(p.name, lx + 48, ly + 3, lw - 54, 16)
    UI.text(p.kit and "Has " .. kit(p.kit).name or C.unit(p.unit).name, lx + 48, ly + 24, lw - 54, 15, col.label)
    if hot and p.kit then UI.tip(kit(p.kit).name, kit(p.kit).text .. " It goes back to the store.") end
  end, { name = "people", gap = 8, run = function(i) if C.equip(c, data.at, list[i].id) then save() end end })
end

-- Improvements. ----------------------------------------------------------------------------------------------------------------------------
local function draw_hub(c, y)
  local C, col, list = W.campaign, UI.colors, W.campaign.improvements(c)
  UI.grid(#list, UI.L, y, 1200, UI.BOTTOM - y, 594, 114, function(i, x, cy, w, h)
    local e = list[i]
    UI.panel(x, cy, w, h, e.built and "on" or nil)
    UI.title(e.name, x + 20, cy + 10, w - 200, 20, e.built and col.on or nil)
    -- The design's text begins with its own name for it.
    local text = W.data("campaign").improvements[e.id].text
    UI.paragraph(text, x + 20, cy + 42, w - 210, 16, col.label, "left", 66)
    if e.built then UI.text("Built", x + w - 170, cy, 150, 17, col.on, "right", h)
    else
      UI.text(UI.money(c, e.price), x + w - 170, cy + 14, 150, 15, col.label, "right")
      if e.damaged then UI.text("Damaged", x + w - 170, cy + 36, 150, 15, col.bad, "right") end
      UI.button(e.damaged and "REPAIR" or "BUILD", x + w - 146, cy + 60, 126, 40, { state = not C.can_pay(c, e.price) and "off" or nil, run = function() if C.improve(c, e.id) then save() end end })
    end
  end, { name = "improvements", gap = 10 })
end

-- Adaptations. -------------------------------------------------------------------------------------------------------------------------------
local function draw_adaptations(data, c, y)
  local C, col, all = W.campaign, UI.colors, W.data("kit").adaptations
  local x, w = UI.L, 588
  UI.title("WHAT THE SWARM CAN LEARN NOW", x, y, w, 20)
  if not c.adapting then
    UI.sheet(x, y + 36, w, 84)
    UI.paragraph("Nothing yet. After every third battle the swarm can learn one of two things.", x + 24, y + 52, w - 48, 17, col.ink, "left", 56)
  end
  local full = #c.adaptations >= 6
  for i, id in ipairs(c.adapting or {}) do
    local cy = y + 36 + (i - 1) * 128
    UI.panel(x, cy, w, 118)
    UI.title(all[id].name, x + 22, cy + 12, w - 190, 22)
    UI.paragraph(all[id].text, x + 22, cy + 48, w - 200, 17, col.label, "left", 62)
    UI.button("LEARN", x + w - 156, cy + 38, 136, 42, { state = full and not data.drop and "off" or nil, run = function()
      if C.adapt(c, id, data.drop) then data.drop = nil save() end
    end })
  end
  if full and c.adapting then UI.paragraph("The swarm can only keep six. Pick one of them on the right to forget.", x, y + 36 + #c.adapting * 128, w, 17, col.bad) end
  x = UI.L + w + 24
  UI.title("WHAT IT HAS LEARNED", x, y, w, 20)
  if #c.adaptations == 0 then
    UI.sheet(x, y + 36, w, 84)
    UI.paragraph("Nothing yet. What it learns counts for every creature in all later battles, and it can keep six things.", x + 24, y + 52, w - 48, 17, col.ink, "left", 56)
  end
  UI.list(#c.adaptations, x, y + 36, w, UI.BOTTOM - y - 36, 74, function(i, lx, ly, lw, lh, hot)
    local a = all[c.adaptations[i]]
    local on = data.drop == a.id
    UI.panel(lx, ly, lw, lh, on and "on" or hot and "hot" or nil)
    UI.title(a.name, lx + 20, ly + 8, lw - 160, 19, on and col.on or nil)
    if on then UI.text("Will be forgotten", lx + lw - 170, ly + 10, 150, 15, col.bad, "right") end
    UI.paragraph(a.text, lx + 20, ly + 36, lw - 40, 15, col.label, "left", 36)
  end, { name = "learned", gap = 8, run = full and c.adapting and function(i) data.drop = c.adaptations[i] end or nil })
end

UI.page("armoury", {
  enter = function(data) data.tab = data.tab or 1 end,
  draw = function(data)
    local c = campaign()
    local own = W.campaign.own(c)
    UI.frame(W.armies[c.army].hub.kit:upper(), UI.turn_text(c))
    local names, draws = {}, {}
    if own.adapts then names[1], draws[1] = "ADAPTATIONS", function(y) draw_adaptations(data, c, y) end end
    if next(own.kit) then
      names[#names + 1], draws[#draws + 1] = "EQUIPMENT", function(y)
        draw_shop(c, UI.L, y, 600)
        draw_store(data, c, 664, y, UI.R - 664)
      end
    end
    names[#names + 1], draws[#draws + 1] = "IMPROVEMENTS", function(y) draw_hub(c, y) end
    local y = UI.tabs(names, data.tab, UI.L, 82, 700, function(i) data.tab = i end) + 8
    draws[data.tab](y)
  end,
})
