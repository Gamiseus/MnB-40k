-- Breach Line between two battles: the line of eight fronts with the one to fight for next, the start of a new line, and the depot, where
-- the deck is put together. The rules are in lua/modes/breach_rules.lua.
local W = _G.MnB40k
local UI = W.ui
local g = love.graphics
local OWNERS = { you = "Yours", him = "His" }
local LEVELS = { "He has a quarter fewer points than you and makes mistakes.", "Both sides have the same number of points.", "He has a quarter more points than you and makes few mistakes." }
local DEPOT = { section = "THE DEPOT", mob = "THE LOOT PILE", synapse = "THE DIGESTION POOL" }
local ABOUT = {
  section = "The supplies that got through are here. Pick the twenty cards that go into the next battle.",
  mob = "Everything your trucks have brought is in this pile. Pick the twenty cards that go into the next battle.",
  synapse = "The pool has digested whatever your carriers brought. Pick the twenty cards that go into the next battle.",
}

local function names(list)
  local out, tips = {}, {}
  for i, row in ipairs(list) do out[i], tips[i] = row.name, row.plays and table.concat(row.plays, " ") or row.text end
  return out, tips
end
local function pick(name, list, id, x, y, w, set)
  local shown, tips = names(list)
  local at = 1
  for i, row in ipairs(list) do if row.id == id then at = i end end
  if UI.dropdown(nil, shown, at, x, y, w, function(i) set(list[i].id) end, { name = name, tips = tips }) and tips[at] then UI.tip(shown[at], tips[at]) end
end
-- What there is to know of him in a battle. The rest of his text is about a campaign.
local function about(boss) return boss.text:match("^.-%.%s.-%.") or boss.text end
local function side_colour(owner) return owner == "you" and UI.colors.on or UI.colors.bad end

--- The army tabs: a line can be under way with each.
local function armies(data)
  local M, list, labels, at = W.modes.breach_line, W.modes.skirmish.armies(), {}, 1
  for i, pack in ipairs(list) do
    labels[i] = pack.name
    if pack.id == M.army() then at = i end
  end
  UI.tabs(labels, at, UI.L, 78, 660, function(i)
    M.show_army(list[i].id)
    data.front, data.o, data.said = nil, nil, nil
  end)
end

local function draw_new(data, army)
  local M, S, c = W.modes.breach_line, W.modes.skirmish, UI.colors
  local o = data.o
  if not o then
    local enemy
    for _, a in ipairs(S.armies()) do if a.id ~= army and not enemy then enemy = a.id end end
    o = { origin = S.of("origins", army)[1].id, enemy = enemy or army, level = 2 }
    data.o = o
  end
  local x, w = UI.L, 380
  UI.panel(x, 136, w, UI.BOTTOM - 136)
  UI.title("YOU", x + 20, 146, w - 40, 22)
  pick("your origin", S.of("origins", army), o.origin, x + 20, 182, w - 40, function(id) o.origin = id end)
  UI.icon(rawget(_G, "wh_factions_" .. army .. "_" .. o.origin), x + w - 60, 142, 34, 34)
  UI.paragraph(W.data("origins")[o.origin].text, x + 20, 226, w - 40, 16, c.label, "left", 200)
  x = 436
  UI.panel(x, 136, w, UI.BOTTOM - 136)
  UI.title("THE ENEMY", x + 20, 146, w - 40, 22)
  pick("enemy army", S.armies(), o.enemy, x + 20, 182, w - 40, function(id) o.enemy = id end)
  local first = M.rules.commanders(o.enemy)[1]
  if first then
    UI.title(first.name, x + 20, 230, w - 40, 19)
    UI.paragraph(about(first), x + 20, 260, w - 40, 16, c.label, "left", 214)
  end
  local function level(i) return S.LEVELS[i] and function() o.level = i end end
  UI.stepper("Difficulty", S.LEVELS[o.level].name, x + 20, 486, w - 40, level(o.level - 1), level(o.level + 1))
  UI.paragraph(LEVELS[o.level], x + 20, 528, w - 40, 16, c.label, "left", 62)
  x, w = 836, UI.R - 836
  UI.panel(x, 136, w, UI.BOTTOM - 136)
  UI.title("ONE LONG FIGHT", x + 20, 146, w - 40, 22)
  UI.paragraph("There are eight fronts, and each of them stays the way you left it. You and the enemy take turns choosing where to fight next. When you hold all eight, you have broken through, and somebody better takes command on the other side.\n\nYou win a battle by getting three supply carriers to the other end of the map. What they bring are new cards for your deck, and you keep them. If you lose a battle, he keeps the last card you played, until you win it back on the same front.", x + 20, 184, w - 40, 16, c.text, "left", 440)
  UI.button("START THE LINE", UI.R - 260, 666, 260, 46, { state = first and "main" or "off", run = function()
    M.new(army, o.origin, o.enemy, o.level)
    data.front = nil
  end })
end

-- The eight fronts as a row of posts with the line between yours and his.
local function draw_line(data, line)
  local M, c = W.modes.breach_line, UI.colors
  local R = M.rules
  local open = R.choices(line)
  if not data.front or not line.fronts[data.front] then data.front = open[1] or R.fronts()[1].id end
  local x, w = UI.L, 470
  UI.panel(x, 136, w, UI.BOTTOM - 136)
  local yours = R.held(line, "you")
  UI.title("THE LINE", x + 20, 144, 160, 22)
  UI.text(("Yours: %d. His: %d"):format(yours, 8 - yours), x + 170, 148, w - 190, 16, c.label, "right")
  local fronts = R.fronts()
  UI.list(#fronts, x + 14, 178, w - 28, UI.BOTTOM - 190, 52, function(i, lx, ly, lw, lh, hot)
    local f = fronts[i]
    local own = line.fronts[f.id]
    local can = R.has(open, f.id)
    UI.box(lx, ly, lw, lh, data.front == f.id and "on" or hot and "hot" or nil)
    UI.color(side_colour(own.owner))
    g.rectangle("fill", lx + 4, ly + 4, 7, lh - 8)
    UI.title(f.name, lx + 22, ly + 4, 250, 18, data.front == f.id and c.on or nil)
    UI.text(OWNERS[own.owner], lx + lw - 100, ly + 5, 90, 16, side_colour(own.owner), "right")
    local note = own.lost and own.lost[1] and "He has " .. R.card(own.lost[1]).name or own.held and (own.held == "you" and "You start with the middle sector" or "He starts with the middle sector") or R.FRONTS[f.id].roads == 1 and "1 road for the carriers" or R.FRONTS[f.id].roads .. " roads for the carriers"
    UI.text(note, lx + 22, ly + 28, can and 295 or 380, 15, c.label)
    if can then UI.text(line.turn == "you" and "Attack" or "He attacks", lx + lw - 110, ly + 28, 100, 15, c.link, "right") end
  end, { name = "fronts", gap = 4, run = function(i) data.front = fronts[i].id data.said = nil end })

  x, w = 526, 372
  local f, own = W.data("modes").fronts[data.front], line.fronts[data.front]
  UI.panel(x, 136, w, UI.BOTTOM - 136)
  UI.title(f.name, x + 20, 144, w - 40, 24)
  local map = M.map(f.id)
  if map then
    UI.map_sketch(map, x + 20, 180, w - 40, 60)
    UI.map_names(W.data("maps")[map].name, x + 20, 244, w - 40)
  end
  local y = UI.paragraph(f.text, x + 20, 278, w - 40, 16, c.text, "left", 184) + 6
  y = 470
  UI.row("Roads for the carriers", R.FRONTS[f.id].roads, x + 20, y, w - 40, 16)
  local sizes, at = W.modes.skirmish.SIZES, 1
  for i, s in ipairs(sizes) do if s.points == data.size then at = i end end
  local function size(i) return sizes[i] and function() M.set_size(sizes[i].points) end end
  UI.stepper("Your points", tostring(data.size), x + 20, y + 24, w - 40, size(at - 1), size(at + 1))
  UI.row("His points", R.points(line, data.size), x + 20, y + 64, w - 40, 16)
  if own.lost and own.lost[1] then
    local list = {}
    for i, id in ipairs(own.lost) do list[i] = R.card(id).name end
    UI.paragraph("If you win here, you get back: " .. table.concat(list, ", ") .. ".", x + 20, y + 90, w - 40, 16, c.on, "left", 56)
  end

  x, w = 914, UI.R - 914
  UI.panel(x, 136, w, UI.BOTTOM - 136)
  local boss = W.data("commanders")[line.commander]
  UI.title(boss.name, x + 20, 144, w - 40, 20, nil, "left", 30)
  local below = UI.paragraph(W.armies[line.enemy].name .. (boss.of and ", " .. boss.of or ""), x + 20, 176, w - 40, 15, c.label)
  UI.paragraph(about(boss), x + 20, below + 10, w - 40, 16, c.text, "left", 220)
  UI.row("His cards", #line.his, x + 20, 446, w - 40, 16)
  UI.row("Your cards", #line.owned, x + 20, 470, w - 40, 16)
  UI.row("In your deck", #line.deck .. " of " .. math.min(R.T.deck, #line.owned), x + 20, 494, w - 40, 16)
  UI.button("YOUR CARDS", x + 20, 526, w - 40, 40, { run = function() UI.open("breach_depot", { army = line.army }) end })
  UI.button("YOUR FORCE", x + 20, 576, w - 40, 40, { run = function()
    UI.open("muster", { army = line.army, origin = line.origin, size = data.size, entries = M.force(line), cards = {}, limits = M.limits(), done = function(entries)
      line.force = entries
      M.save()
      UI.back()
    end })
  end })

  local can = R.has(open, data.front)
  UI.button("GIVE THE LINE UP", 160, 668, 230, 42, { state = "danger", run = function()
    UI.ask("GIVE THE LINE UP?", "This line and all the cards you have collected in it are gone.", { "NO" }, { "YES", function() M.drop(line.army) data.front = nil end, "danger" })
  end })
  if data.said then UI.paragraph(data.said, 410, 666, 560, 16, c.bad, "left", 46)
  elseif not can then UI.paragraph(line.turn == "you" and "You already hold this front. Pick one of his." or "It's his turn, and he attacks somewhere else.", 410, 674, 560, 16, c.label, "left", 40) end
  UI.button(line.turn == "you" and "ATTACK" or "DEFEND", UI.R - 240, 666, 240, 46, { state = can and "main" or "off", run = function()
    local ok, why = M.fight(data.front)
    if not ok then data.said = why end
  end })
end

local function draw_over(line)
  local M, c = W.modes.breach_line, UI.colors
  local won, boss = line.over == "won", W.data("commanders")[line.commander]
  UI.panel(300, 170, 680, 320)
  UI.title(won and "YOU HAVE BROKEN THROUGH" or "HE HAS BROKEN THROUGH", 330, 190, 620, 30, won and c.on or c.bad, "center")
  UI.paragraph(won and boss.name .. " has lost all eight fronts. You keep every card. The next line is against another commander, who has more points and better cards."
    or "All eight fronts are his. The cards he took from you are gone for good. You keep the others, and the next line is against " .. boss.name .. " again.", 340, 250, 600, 18, c.text, "center", 100)
  UI.text(("You have %d cards."):format(#line.owned), 340, 360, 600, 18, c.label, "center")
  UI.button("THE NEXT LINE", 500, 410, 280, 50, { state = "main", run = M.next_line })
end

UI.page("breach_line", {
  draw = function(data)
    local M = W.modes.breach_line
    local line, news = M.current()
    local army = M.army()
    data.size = W.store("breach_line").size
    UI.theme(army)
    UI.frame("BREACH LINE", line and "Line " .. line.n .. (line.over and "" or line.turn == "you" and ", your turn" or ", his turn") or nil)
    armies(data)
    if not line then return draw_new(data, army) end
    if line.over then draw_over(line) else draw_line(data, line) end
    if news and news[1] and not data.told then
      data.told = true
      UI.ask("SINCE THE LAST BATTLE", table.concat(news, "\n"), { "GO ON", M.read })
    end
  end,
})

UI.page("breach_depot", {
  draw = function(data)
    local M, c = W.modes.breach_line, nil
    local line = M.current()
    UI.theme(line.army)
    c = UI.colors
    local R, control = M.rules, W.armies[line.army].control
    local most = math.min(R.T.deck, #line.owned)
    UI.frame(DEPOT[control] or DEPOT.section, #line.deck .. " of " .. most .. " cards in the deck")
    UI.paragraph(ABOUT[control] or ABOUT.section, UI.L, 80, UI.R - UI.L, 17, c.label)
    local order = { common = 1, uncommon = 2, rare = 3 }
    local list = { unpack(line.owned) }
    table.sort(list, function(a, b)
      local ra, ka, sa = R.card(a)
      local rb, kb, sb = R.card(b)
      if sa ~= sb then return sb end
      if ka ~= kb then return order[ka] < order[kb] end
      return ra.nr < rb.nr
    end)
    UI.grid(#list, UI.L, 116, UI.R - UI.L, UI.BOTTOM - 116, 287, 74, function(i, x, y, w, h, hot)
      local row, rarity, sector = R.card(list[i])
      local on = R.has(line.deck, list[i])
      UI.panel(x, y, w, h, on and "on" or hot and "hot" or nil)
      UI.icon(sector and M.cards.icon(row.id) or rawget(_G, "wh_cards_" .. tostring(row.army) .. "_" .. row.id), x + 12, y + 14, 46, 46, on and 1 or .55)
      UI.title(row.name, x + 64, y + 8, w - 66, 17, on and c.on or c.text, "left", 24)
      UI.text(row.price .. " " .. UI.resource(line.army) .. ", " .. (sector and "sector card" or "support card"), x + 66, y + 32, w - 72, 15, c.label)
      UI.text((on and "In the deck, " or "") .. rarity, x + 66, y + 50, w - 72, 15, on and c.on or c.dim)
      if hot then UI.tip(row.name, row.text, { { sector and "Lasts" or "Ready again after", sector and W.cards.card(row.id).lasts or row.cools and row.cools .. " seconds" or "" } }) end
    end, { name = "cards", run = function(i)
      data.said = nil
      if not R.swap(line, list[i]) then data.said = "The deck is full. Take another card out of it first." else M.save() end
    end })
    if data.said then UI.text(data.said, 400, 680, 480, 17, c.bad, "center") end
    UI.button("DONE", UI.R - 240, 666, 240, 46, { state = #line.deck == most and "main" or "off", run = UI.back })
    if #line.deck < most and not data.said then UI.text(("Pick %d more."):format(most - #line.deck), 400, 680, 480, 17, c.label, "center") end
  end,
  back = function()
    local M = W.modes.breach_line
    local line = M.current()
    if line then M.rules.fill(line) M.save() end
  end,
})
