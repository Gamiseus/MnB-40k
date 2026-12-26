-- The service record: the grade with each army and the support cards it brings, medals and what they unlock, ribbons, and best results.
local W = _G.MnB40k
local UI = W.ui
local MODES = { skirmish = "Skirmish", last_redoubt = "Last Redoubt", breach_line = "Breach Line", campaign = "Campaign" }

local function clock(seconds) return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60) end
local function best_of(army)
  local out = {}
  for _, b in pairs(W.records.book().best) do if b.army == army then out[#out + 1] = b end end
  table.sort(out, function(a, b)
    if a.battles ~= b.battles then return a.battles > b.battles end
    return a.mode .. (a.what or "") .. a.enemy .. a.size .. a.level < b.mode .. (b.what or "") .. b.enemy .. b.size .. b.level
  end)
  return out
end
--- The support card that comes with a grade.
local function card_of(army, n)
  local cards = W.muster.cards(army, 8)
  return W.data("cards")[cards[#W.muster.cards(army, 0) + n]]
end

-- The ribbons in three lists of twelve: anybody's, the army's own, and those of the live events.
local KINDS = {
  { name = function() return "For every army" end, rows = function(army) return W.records.rules.ribbons(army, false) end },
  { name = function(army) return "For the " .. W.armies[army].name end, rows = function(army) return W.records.rules.ribbons(army, true) end },
  { name = function() return "Live events" end, rows = function() return W.special.rows("live_events") end, event = true },
}
UI.page("ribbons", {
  draw = function(data)
    local a, c = W.records.army(data.army), nil
    UI.theme(data.army)
    c = UI.colors
    UI.frame("RIBBONS", W.armies[data.army].name)
    data.tab = data.tab or 1
    local names = {}
    for i, kind in ipairs(KINDS) do names[i] = kind.name(data.army) end
    UI.tabs(names, data.tab, UI.L, 78, 900, function(i) data.tab = i end)
    local kind = KINDS[data.tab]
    local rows = kind.rows(data.army)
    UI.grid(#rows, UI.L, 128, UI.R - UI.L, UI.BOTTOM - 128, 392, 116, function(i, x, y, w, h)
      local row = rows[i]
      local on, item = a.ribbons[row.id], kind.event and W.records.items[row.id]
      UI.panel(x, y, w, h, on and "on" or nil)
      UI.title(row.name, x + 18, y + 8, w - 120, 19, on and c.on or nil)
      UI.text(on and "Earned" or "Not yet", x + w - 98, y + 10, 80, 15, on and c.on or c.dim, "right")
      UI.paragraph(item and ("Win this event. It runs %s. You also get %s: %s"):format(W.special.events.when(row.id), item.name, item.text) or row.text, x + 18, y + 38, w - 36, 15, on and c.text or c.label, "left", h - 44)
    end, { name = "ribbons", gap = 10 })
  end,
})

UI.page("records", {
  enter = function(data) data.army = data.army or W.records.last() data.best = best_of(data.army) end,
  draw = function(data)
    local R, army = W.records, data.army
    local a, rules = R.army(army), R.rules
    local grade = R.grade(army)
    UI.theme(army)
    local c = UI.colors
    UI.frame("SERVICE RECORD", rules.unlocked(a, "title") and "Bearer of all thirty-two orders" or nil)
    local list, labels, at = W.modes.skirmish.armies(), {}, 1
    for i, pack in ipairs(list) do
      labels[i] = pack.name
      if pack.id == army then at = i end
    end
    UI.tabs(labels, at, UI.L, 78, 660, function(i) data.army, data.best = list[i].id, best_of(list[i].id) end)

    if UI.button("YOUR WARS", UI.R - 200, 82, 200, 36, { run = function() UI.open("old_wars", { army = army }) end }) then UI.tip("Your wars", "Every campaign you have played to its end, turn by turn.") end

    -- The grade.
    local x, y, w = UI.L, 128, 400
    UI.panel(x, y, w, UI.BOTTOM - y)
    UI.title(R.grade_name(army) or "No grade yet", x + 20, y + 10, w - 40, 28, c.on)
    local need = rules.GRADES[grade + 1]
    local from = rules.GRADES[grade] or 0
    UI.text(need and ("%d of %d points for the next grade"):format(math.floor(a.points), need) or "There is no higher grade.", x + 20, y + 50, w - 40, 16, c.label)
    UI.bar(x + 20, y + 74, w - 40, 12, need and (a.points - from) / (need - from) or 1)
    for i = 1, 8 do
      local ry, card = y + 98 + (i - 1) * 42, card_of(army, i)
      if UI.hit(x + 14, ry, w - 28, 38, { name = "grade " .. i }) and card then UI.tip(card.name, card.text) end
      UI.box(x + 14, ry, w - 28, 38, i == grade and "on" or i > grade and "off" or nil)
      UI.text(R.grade_name(army, i), x + 26, ry, 160, 16, i <= grade and c.text or c.dim, "left", 38)
      UI.text(card and card.name or "", x + 190, ry, w - 216, 16, i <= grade and c.link or c.dim, "right", 38)
    end
    UI.text(("Battles: %d, won: %d"):format(a.battles, a.wins), x + 20, UI.BOTTOM - 72, w - 40, 16, c.label)
    -- The game knows no name of the player, so whoever has earned the title says how he is called.
    if rules.unlocked(a, "title") then UI.field("Your name", R.setting("name") or "", x + 20, UI.BOTTOM - 42, w - 40, function(t) R.setting("name", t) end, "Commander", 20)
    else UI.paragraph("Wins bring the most points. Each grade brings the card beside it.", x + 20, UI.BOTTOM - 49, w - 40, 15, c.dim, "left", 38) end

    -- Medals and ribbons.
    x, w = 456, 384
    UI.panel(x, y, w, UI.BOTTOM - y)
    local medals = rules.medals(a)
    UI.title(("MEDALS: %d OF 32"):format(medals), x + 20, y + 10, w - 40, 22)
    for i, u in ipairs(rules.UNLOCKS) do
      local ry, on = y + 48 + (i - 1) * 42, medals >= u.need
      if UI.hit(x + 14, ry, w - 28, 38, { name = "unlock " .. i }) then UI.tip(u.name, u.text) end
      UI.box(x + 14, ry, w - 28, 38, on and "on" or "off")
      UI.text(tostring(u.need), x + 24, ry, 30, 17, on and c.on or c.dim, "left", 38)
      UI.text(u.name, x + 60, ry, w - 90, 16, on and c.text or c.dim, "left", 38)
    end
    UI.title("RIBBONS", x + 20, y + 222, w - 40, 22)
    for i, kind in ipairs(KINDS) do
      local rows, n = kind.rows(army), 0
      for _, row in ipairs(rows) do if a.ribbons[row.id] then n = n + 1 end end
      UI.row(kind.name(army), n .. " of " .. #rows, x + 20, y + 228 + i * 30, w - 40, 16)
    end
    UI.button("SEE THE RIBBONS", x + 20, y + 354, w - 40, 40, { run = function() UI.open("ribbons", { army = army }) end })
    UI.paragraph("You win medals in the Standing Orders. The numbers above say how many you need for each reward.", x + 20, y + 404, w - 40, 15, c.dim, "left", 56)
    if R.unlocked_by_any("colours") then
      UI.checkbox("Night colours", R.setting("night") == true, x + 20, UI.BOTTOM - 44, w - 40, function(on)
        R.setting("night", on == true)
        UI.night(on == true)
      end)
    end

    -- Best results.
    x, w = 856, UI.R - 856
    UI.panel(x, y, w, UI.BOTTOM - y)
    UI.title("BEST RESULTS", x + 20, y + 10, w - 40, 22)
    if not data.best[1] then UI.paragraph("Nothing yet. Every battle you finish with this army is listed here, by mode, enemy, difficulty and size.", x + 20, y + 50, w - 40, 17, c.label) end
    UI.list(#data.best, x + 14, y + 48, w - 28, UI.BOTTOM - y - 60, 70, function(i, lx, ly, lw, lh)
      local b = data.best[i]
      UI.box(lx, ly, lw, lh)
      UI.text(W.special.name(b.what) or MODES[b.mode] or b.mode, lx + 10, ly + 3, lw - 20, 17)
      UI.text(("%s, %d points, %s"):format(W.armies[b.enemy] and W.armies[b.enemy].name or b.enemy, b.size, W.modes.skirmish.LEVELS[b.level].name:lower()), lx + 10, ly + 25, lw - 20, 15, c.label)
      local what = ("%d of %d won"):format(b.wins, b.battles)
      if b.waves then what = what .. (", best %d waves"):format(b.waves) elseif b.seconds then what = what .. ", fastest " .. clock(b.seconds) end
      UI.text(what, lx + 10, ly + 46, lw - 20, 15, c.label)
    end, { name = "best", gap = 4, run = function() end })
  end,
})
