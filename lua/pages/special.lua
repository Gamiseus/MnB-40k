-- Scenarios, Standing Orders, The Long Vigil and the live events, one tab each: the list on the left, what is picked in the middle, and who
-- fights whom on the right. And the page with all modes of single battles, "operations". The rules are W.special's.
local W = _G.MnB40k
local UI = W.ui
local LEVELS = { "A quarter fewer enemy points", "The usual number of points", "A quarter more enemy points" }

local function pick(label, name, list, id, x, y, w, set, off)
  local names, tips, at = {}, {}, 1
  for i, row in ipairs(list) do
    names[i], tips[i] = row.name, row.plays and table.concat(row.plays, " ") or row.text
    if row.id == id then at = i end
  end
  if off then
    UI.box(x, y, w, UI.ROW, "off")
    return UI.text(names[at], x + 12, y, w - 24, 17, UI.colors.label, "left", UI.ROW)
  end
  if UI.dropdown(label, names, at, x, y, w, function(i) set(list[i].id) end, { name = name, tips = tips }) and tips[at] then UI.tip(names[at], tips[at]) end
end

-- What an army has done with one of them: a word for the list.
local function done_with(p, row)
  local a = W.records.army(p.army)
  if p.kind == "standing_orders" then return a.medals[row.id] and "Medal" or nil end
  if p.kind == "live_events" then return a.ribbons[row.id] and "Ribbon" or nil end
  local wins, waves = 0, 0
  for _, b in pairs(W.records.book().best) do
    if b.mode == p.kind and b.army == p.army and b.what and W.special.name(b.what) == row.name then wins, waves = wins + b.wins, math.max(waves, b.waves or 0) end
  end
  if row.id == "no_dawn" then return waves > 0 and waves .. " waves" or nil end
  return wins > 0 and "Won" or nil
end

UI.page("special", {
  enter = function(data) data.p = W.special.current() end,
  draw = function(data)
    local M, S = W.special, W.modes.skirmish
    local p, def, row = M.current()
    local kind = M.kind(p.kind)
    UI.theme(p.army)
    local c = UI.colors
    local function changed() M.current() data.said = nil end
    local a = W.records.army(p.army)
    UI.frame(kind.name:upper(), p.kind == "standing_orders" and ("Medals with this army: %d of 32"):format(W.records.rules.medals(a)) or nil)
    local labels, at = {}, 1
    for i, k in ipairs(M.KINDS) do
      labels[i] = k.name
      if k.id == p.kind then at = i end
    end
    UI.tabs(labels, at, UI.L, 78, 800, function(i) M.pick(M.KINDS[i].id) data.said = nil end)

    -- The list.
    local rows, x, y, w = M.rows(p.kind), UI.L, 128, 370
    UI.panel(x, y, w, UI.BOTTOM - y)
    UI.list(#rows, x + 12, y + 12, w - 24, UI.BOTTOM - y - 24, 36, function(i, lx, ly, lw, lh, hot)
      local r = rows[i]
      local on = r.id == p.id
      local mark = done_with(p, r)
      UI.box(lx, ly, lw, lh, on and "on" or hot and "hot" or nil)
      UI.title(r.name, lx + 12, ly, lw - (mark and 110 or 24), 17, on and c.on or nil, "left", lh)
      if mark then UI.text(mark, lx + lw - 92, ly, 80, 15, c.label, "right", lh) end
    end, { name = "rows", gap = 4, run = function(i) M.pick(p.kind, rows[i].id) data.said = nil end })

    -- What it is.
    x, w = 426, 440
    UI.panel(x, y, w, UI.BOTTOM - y)
    local ty = y + 14
    UI.title(row.name, x + 22, ty, w - 44, 26, c.on)
    ty = ty + 42
    local place = row.place and W.data("places")[row.place]
    if place then ty = UI.text(place.name .. (row.army and ", written for the " .. W.armies[row.army].name or ""), x + 22, ty, w - 44, 16, c.label) + 8 end
    local on, soon
    if p.kind == "live_events" then
      on, soon = M.events.now()
      ty = UI.text(M.events.when(row.id) .. (on and on.id == row.id and ", running now" or ""), x + 22, ty, w - 44, 16, on and on.id == row.id and c.on or c.label) + 8
    end
    local how = M.how(p)
    if not how or how == def.how and p.id == rows[1].id then ty = UI.paragraph(row.text, x + 22, ty, w - 44, how and 15 or 17, c.text, "left", UI.BOTTOM - ty - (p.kind == "live_events" and 100 or 60)) + 12 end
    for _, line in ipairs(how or {}) do ty = UI.paragraph(line, x + 22, ty, w - 44, 15, c.label) + 6 end
    if p.kind == "live_events" then
      local item = W.records.items[row.id]
      ty = UI.paragraph("If you win, you get a ribbon, and " .. item.name .. " for a soldier in your next campaign. " .. item.text, x + 22, ty, w - 44, 16, c.label) + 8
      if def.games then UI.text(("Won in a row: %d of 8. Next: %s"):format(M.events.streak(p.army), M.events.next_order(p.army).name), x + 22, UI.BOTTOM - 34, w - 44, 16, c.on) end
    elseif M.musters(def) and p.own then UI.text("You have put your own force together for this.", x + 22, UI.BOTTOM - 34, w - 44, 16, c.label) end

    -- Who fights.
    x, w = 882, UI.R - 882
    UI.panel(x, y, w, UI.BOTTOM - y)
    x, w = x + 18, w - 36
    UI.title("YOU", x, y + 8, w, 22)
    UI.icon(rawget(_G, "wh_factions_" .. p.army .. "_" .. p.origin), x + w - 36, y + 4, 34, 34)
    pick(nil, "your army", S.armies(), p.army, x, y + 42, w, function(id) p.army, p.origin, p.own = id, nil, nil changed() end)
    pick(nil, "your origin", S.of("origins", p.army), p.origin, x, y + 82, w, function(id) p.origin, p.own = id, nil changed() end)
    UI.title("THE ENEMY", x, y + 132, w, 22)
    if def.hidden then UI.paragraph("You find out who it is when the battle starts.", x, y + 168, w, 16, c.label)
    else
      pick(nil, "enemy army", S.armies(), p.enemy, x, y + 166, w, function(id) p.enemy, p.from = id, nil changed() end, p.fixed or def.no_enemy)
      pick(nil, "enemy origin", S.of("origins", p.enemy), p.from, x, y + 206, w, function(id) p.from = id changed() end, def.no_enemy)
    end
    local function level(i) return S.LEVELS[i] and function() p.level = i changed() end end
    UI.stepper("Difficulty", S.LEVELS[p.level].name, x, y + 262, w, level(p.level - 1), level(p.level + 1))
    UI.text(LEVELS[p.level], x, y + 298, w, 15, c.label)
    local si = 3
    for i, s in ipairs(S.SIZES) do if s.points == p.size then si = i end end
    local function size(i) return S.SIZES[i] and function() p.size, p.own = S.SIZES[i].points, nil changed() end end
    UI.stepper("Size", p.size .. " points", x, y + 330, w, size(si - 1), size(si + 1))
    UI.field("Seed", tostring(p.seed), x, y + 372, w, function(t) p.seed = tonumber(t:match("^%d+$")) or p.seed end, nil, 6)
    if def.pick_place then
      local places = { { id = false, name = "Any place", text = "A place is drawn when the battle starts." } }
      for _, one in ipairs(M.places(p.army, p.enemy)) do places[#places + 1] = one end
      pick("Place", nil, places, p.where or false, x, y + 468, w, function(id) p.where = id or nil changed() end)
    end
    if M.musters(def) then
      UI.button(p.own and "CHANGE YOUR FORCE" or "CHOOSE YOUR FORCE", x, y + 420, w, 40, { name = "force", run = function() M.muster(p) end })
    else UI.hand(p.army, x, y + 420, w) end

    if data.said then UI.paragraph(data.said, 426, 666, 540, 16, c.bad, "left", 46) end
    if p.kind == "live_events" and not (on and on.id == row.id) then
      if not data.said then UI.paragraph(on and on.name .. " is the event that is running now." or ("No event is running. The next one is %s, %s."):format(soon.name, M.events.when(soon.id)), 380, 666, 500, 16, c.label, "left", 46) end
      UI.button("A BATTLE SOMEWHERE ELSE", UI.R - 340, 666, 340, 46, { state = "main", name = "between", run = function()
        local ok, why = W.battle.start(M.events.between(p))
        if not ok then data.said = why end
      end })
    else
      UI.button("START", UI.R - 240, 666, 240, 46, { state = "main", run = function()
        local ok, why = M.begin(p)
        if not ok then data.said = why end
      end })
    end
  end,
})

-- Everything that is one battle or one run, on one page.
local CARDS = {
  { id = "last_redoubt", name = "Last Redoubt", text = "Hold a command post against one wave after another. After every fifth wave you can leave with everybody who is still alive." },
  { id = "scenarios" }, { id = "standing_orders" },
  { id = "skirmish", name = "Skirmish", text = "One battle that you set up yourself: both armies, the place, the type of battle and up to three conditions." },
  { id = "long_vigil" }, { id = "live_events" },
}
UI.page("operations", {
  draw = function()
    UI.theme(W.records.last())
    local c, on, soon = UI.colors, W.special.events.now()
    UI.frame("LAST REDOUBT AND SINGLE BATTLES")
    UI.grid(#CARDS, UI.L, 100, UI.R - UI.L, 520, 390, 220, function(i, x, y, w, h, hot)
      local card = CARDS[i]
      local kind = W.special.kind(card.id)
      UI.panel(x, y, w, h, hot and "hot" or nil)
      UI.title(card.name or kind.name, x + 22, y + 16, w - 44, 26, hot and c.on or nil)
      UI.paragraph(card.text or kind.text, x + 22, y + 60, w - 44, 17, c.text, "left", 110)
      if card.id == "scenarios" or card.id == "standing_orders" then
        local n, rows = 0, W.special.rows(card.id)
        for _, row in ipairs(rows) do if done_with({ kind = card.id, army = W.records.last() }, row) then n = n + 1 end end
        UI.text(("%s: %d of %d"):format(card.id == "scenarios" and "Won" or "Medals", n, #rows), x + 22, y + h - 40, w - 44, 16, c.label)
      end
      if card.id == "live_events" then
        UI.paragraph(on and "Running now: " .. on.name .. ", until " .. W.special.events.when(on.id):match("to (.+)$") or "Next: " .. soon.name .. ", " .. W.special.events.when(soon.id), x + 22, y + h - 58, w - 44, 16, on and c.on or c.label, "left", 44)
      end
    end, { name = "modes", gap = 14, run = function(i) W.battle.open(CARDS[i].id) end })
  end,
})
