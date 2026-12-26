-- Setting up a run of Last Redoubt: the army and the enemy on the left, how it starts in the middle, and on the right who comes along
-- from the last run. What the run then is, is W.modes.last_redoubt's.
local W = _G.MnB40k
local UI = W.ui
local LEVELS = { "Each wave is a quarter smaller.", "Waves have their usual size.", "Each wave is a quarter larger." }

local HOW = "You lose the run when the enemy holds your command post for 20 seconds. What you pay with comes from the three relay stations further forward, and each one you lose brings in less until you take it back. "
  .. "Waves come in blocks of five, and the fifth is a leader with his bodyguard: if you kill him, the next five waves are weaker, and if he gets away, they are stronger."

local function rows(list)
  local names, tips = {}, {}
  for i, row in ipairs(list) do names[i], tips[i] = row.name, row.plays and table.concat(row.plays, " ") or row.text end
  return names, tips
end
local function pick(label, name, list, id, x, y, w, set)
  local names, tips = rows(list)
  local at = 1
  for i, row in ipairs(list) do if row.id == id then at = i end end
  if UI.dropdown(label, names, at, x, y, w, function(i) set(list[i].id) end, { name = name, tips = tips }) and tips[at] then UI.tip(names[at], tips[at]) end
end
local function starts()
  local out = {}
  for _, s in pairs(W.data("modes").starts) do out[#out + 1] = s end
  table.sort(out, function(a, b) return a.nr < b.nr end)
  return out
end

UI.page("last_redoubt", {
  enter = function(data) data.p, data.starts = W.modes.last_redoubt.current(), starts() end,
  draw = function(data)
    local L, S = W.modes.last_redoubt, W.modes.skirmish
    local p = data.p
    local book, R = L.book(p.army), L.rules
    UI.theme(p.army)
    local c, pack = UI.colors, W.armies[p.army]
    UI.frame("LAST REDOUBT", (book.runs or 0) > 0 and ("Runs: %d. Most waves survived: %d"):format(book.runs, book.best) or nil)
    local function changed() L.current() data.said = nil end

    local x, w = UI.L, 352
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    x, w = x + 20, w - 40
    UI.title("YOU", x, 92, w, 22)
    UI.icon(rawget(_G, "wh_factions_" .. p.army .. "_" .. p.origin), x + w - 36, 88, 34, 34)
    pick(nil, "your army", S.armies(), p.army, x, 126, w, function(id) p.army, p.origin, p.along = id, nil, {} changed() end)
    pick(nil, "your origin", S.of("origins", p.army), p.origin, x, 166, w, function(id) p.origin = id changed() end)
    UI.paragraph(pack.redoubt.why, x, 210, w, 16, c.label, "left", 62)
    UI.title("THE ENEMY", x, 282, w, 22)
    pick(nil, "enemy army", S.armies(), p.enemy, x, 316, w, function(id) p.enemy, p.from = id, nil changed() end)
    pick(nil, "enemy origin", S.of("origins", p.enemy), p.from, x, 356, w, function(id) p.from = id changed() end)
    local function level(i) return S.LEVELS[i] and function() p.level = i changed() end end
    UI.stepper("Difficulty", S.LEVELS[p.level].name, x, 404, w, level(p.level - 1), level(p.level + 1))
    UI.text(LEVELS[p.level], x, 440, w, 16, c.label)
    local at
    for i, s in ipairs(S.SIZES) do if s.points == p.size then at = i end end
    local function size(i) return S.SIZES[i] and function() p.size = S.SIZES[i].points changed() end end
    UI.stepper("Size", p.size .. " points", x, 470, w, size(at - 1), size(at + 1))
    pick("Map", nil, L.maps(), p.map, x, 510, w, function(id) p.map = id changed() end)
    UI.field("Seed", tostring(p.seed), x, 550, w, function(t) p.seed = tonumber(t:match("^%d+$")) or p.seed end, nil, 6)
    UI.text("Same seed, same map and same waves", x, 592, w, 15, c.dim)

    x, w = 404, 452
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    UI.title("HOW IT STARTS", x + 20, 92, w - 40, 22)
    UI.list(#data.starts, x + 14, 126, w - 28, 340, 38, function(i, lx, ly, lw, lh, hot)
      local s = data.starts[i]
      local on = p.start == s.id
      UI.box(lx, ly, lw, lh, on and "on" or hot and "hot" or nil)
      UI.title(s.name, lx + 14, ly, lw - 28, 18, on and c.on or nil, "left", lh)
      if hot then UI.tip(s.name, s.text) end
    end, { name = "starts", gap = 5, run = function(i) p.start = data.starts[i].id changed() end })
    local start = W.data("modes").starts[p.start]
    UI.title(start.name, x + 20, 482, w - 40, 20, c.on)
    UI.paragraph(start.text, x + 20, 512, w - 40, 17, c.text, "left", 104)

    x, w = 872, UI.R - 872
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    UI.title("HOW IT WORKS", x + 20, 92, w - 40, 22)
    local ny = UI.paragraph(HOW, x + 20, 124, w - 40, 15, c.text) + 10
    UI.title("SUPPORT CARDS", x + 20, ny, w - 40, 22)
    ny = UI.hand(p.army, x + 20, ny + 32, w - 40) + 10
    UI.title("WHO COMES ALONG", x + 20, ny, w - 40, 22)
    ny = ny + 32
    local people = book.survivors or {}
    local along, room = L.along(p), R.room(p.size)
    if #people == 0 then
      UI.paragraph("Nobody yet. After every fifth wave you can leave with everybody who is still alive, and then they are listed here. You can take some of them along in your next run.", x + 20, ny, w - 40, 15, c.label)
    else
      UI.paragraph(("If you lose the run, they are gone. Picked: %d of %d points."):format(R.worth(along), room), x + 20, ny, w - 40, 15, c.label, "left", 42)
      UI.list(#people, x + 14, ny + 46, w - 28, UI.BOTTOM - ny - 54, 64, function(i, lx, ly, lw, lh, hot)
        local one = people[i]
        local unit, on = W.muster.item(one.unit), p.along[tostring(i)]
        UI.box(lx, ly, lw, lh, on and "on" or hot and "hot" or nil)
        UI.badge(unit, lx + 4, ly + 13, 38)
        UI.text(one.name, lx + 48, ly + 2, lw - 60, 16, on and c.on or nil)
        UI.text(("%d points, %d %s, %d waves"):format(unit.cost or 0, one.kills or 0, one.kills == 1 and "kill" or "kills", one.waves or 0), lx + 48, ly + 42, lw - 60, 15, c.label)
        UI.text(unit.name, lx + 48, ly + 22, lw - 60, 15, c.label)
      end, { name = "survivors", gap = 4, run = function(i)
        local key = tostring(i)
        if p.along[key] then p.along[key] = nil return end
        if R.worth(along) + (W.muster.item(people[i].unit).cost or 0) > room then data.said = "That is more than can come along." return end
        p.along[key], data.said = true, nil
      end })
    end
    if data.said then UI.paragraph(data.said, 520, 666, 480, 16, c.bad, "left", 46) end
    if (book.stores or 0) > 0 then UI.text(("Left in your stores: %d %s"):format(book.stores, UI.resource(p.army)), UI.L + 150, 680, 340, 16, c.label) end
    UI.button("START", UI.R - 240, 666, 240, 46, { state = "main", run = function()
      local ok, why = L.begin(p)
      if not ok then data.said = why end
    end })
  end,
})
