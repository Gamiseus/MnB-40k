-- Choosing an army, and then the regiment, klan or hive fleet it is from. Everything an army says about
-- itself here is in its pack: plays (three sentences), difficulty (1 to 3), and the units of its roles.
--
--   W.ui.open("armies", { done = function(army, origin) end })     without `done` they are only to look at
local W = _G.MnB40k
local UI = W.ui
local g = love.graphics

local DIFFICULTY = { "Good to start with", "Takes some practice", "Hard to learn" }

-- Who stands where, from the middle of the front rank: the pack's role, how far to the side, how far back.
local PLACES = { { "leader", 0, 0 }, { "line", -78, 12 }, { "line", 78, 12 }, { "support", -136, 34 }, { "heavy", 136, 34 },
  { "line", -40, 70 }, { "line", 40, 70 }, { "scout", -115, 92 }, { "at", 115, 92 }, { "elite", 0, 112 } }
-- Creatures are too large to stand together at this size, so they have a frame each.
local CREATURES = { "leader", "line", "elite", "heavy", "scout", "at", "support" }
local function creatures(pack, origin, x, y, w, h)
  local cols = math.min(#CREATURES, math.floor((w - 10) / 92))
  local rows = math.min(2, math.ceil(#CREATURES / cols))
  for i = 1, math.min(#CREATURES, cols * rows) do
    local row, at = math.floor((i - 1) / cols), (i - 1) % cols
    UI.portrait(W.units[pack.roles[CREATURES[i]]], math.floor(x + (w - cols * 92 + 14) / 2) + at * 92, math.floor(y + (h - rows * 92 + 14) / 2) + row * 92, 78, 78, origin)
  end
end
--- Some of an army as it stands on the field, seen from above, in the colours of an origin. Where there is
--- room, with two of its vehicles beside it.
local function parade(pack, origin, x, y, w, h)
  UI.color(UI.colors.dark)
  g.rectangle("fill", x, y, w, h)
  if pack.creatures then return creatures(pack, origin, x, y, w, h) end
  if w > 640 then
    for i, vehicle in ipairs(UI.of_army("vehicles", pack.id)) do
      if i > 2 then break end
      local side = i == 1 and x + 14 or x + w - 154
      local folder = "vehicles/" .. pack.id .. "/" .. vehicle.id
      for _, part in ipairs({ "/body.png", "/turret.png" }) do
        UI.icon(UI.file(folder .. "/variants/" .. origin .. part) or UI.file(folder .. part), side, y + 8, 140, h - 16)
      end
    end
  end
  for i = #PLACES, 1, -1 do
    local role, dx, back = unpack(PLACES[i])
    dx = dx * math.min(1, (w - 74) / 272)              -- closer together in a narrow box
    local figure = UI.figure(W.units[pack.roles[role]], origin)
    if figure then
      local fw, fh = figure:getDimensions()
      g.setColor(1, 1, 1)
      g.draw(figure, math.floor(x + w / 2 + dx - fw / 2), math.floor(y + h / 2 + 53 - back - fh / 2))
    end
  end
end

UI.page("armies", {
  draw = function(data)
    UI.frame("CHOOSE AN ARMY", data.done and "Click the one you want to play." or nil)
    local list = UI.armies()
    local w = math.floor((UI.R - UI.L - 16 * (#list - 1)) / #list)
    for i, pack in ipairs(list) do
      UI.theme(pack.id)
      local c = UI.colors
      local x, y, h = UI.L + (i - 1) * (w + 16), UI.TOP, UI.BOTTOM - UI.TOP - (W.refused[1] and 48 or 0)
      local problem = pack.problems[1]
      local hot = UI.hit(x, y, w, h, { name = pack.name, run = not problem and function() UI.open("origins", { army = pack.id, done = data.done }) end or nil })
      UI.panel(x, y, w, h, problem and "off" or hot and "hot" or nil)
      UI.title(pack.name, x + 24, y + 14, w - 48, 30, hot and c.on or c.text, "center")
      parade(pack, nil, x + 20, y + 62, w - 40, 192)
      if problem then
        UI.paragraph(problem, x + 28, y + 290, w - 56, 17, c.bad)
      else
        UI.pips(x + 28, y + 269, pack.difficulty, 3)
        UI.text(DIFFICULTY[pack.difficulty], x + 88, y + 266, w - 112, 17, c.label)
        local narrow = #list > 3 or W.refused[1] ~= nil
        local ty = y + (narrow and 296 or 302)
        for _, line in ipairs(pack.plays) do ty = UI.paragraph(line, x + 28, ty, w - 56, narrow and 15 or 17, c.text) + (narrow and 4 or 10) end    -- shortcut: five armies fit, more need a list to scroll
      end
      UI.theme()
    end
    -- An army of another mod that can't be read isn't in the list at all.
    if W.refused[1] then
      local more = #W.refused > 1 and (" There is more about it in the log, %d in all."):format(#W.refused) or ""
      UI.paragraph(W.refused[1] .. more, UI.L, UI.BOTTOM - 42, UI.R - UI.L, 16, UI.colors.bad, "left", 42)
    end
  end,
})

local KINDS = { regiment = "CHOOSE A REGIMENT", klan = "CHOOSE A KLAN", fleet = "CHOOSE A HIVE FLEET" }
UI.page("origins", {
  enter = function(data) data.list, data.at = UI.of_army("origins", data.army), 1 end,
  draw = function(data)
    local c, pack, origin = UI.colors, W.armies[data.army], data.list[data.at]
    UI.frame(KINDS[origin.kind] or "CHOOSE WHERE THEY ARE FROM", pack.name)
    UI.list(#data.list, UI.L, UI.TOP, 430, UI.BOTTOM - UI.TOP, 60, function(i, x, y, w, h, hot)
      local o, on = data.list[i], i == data.at
      UI.panel(x, y, w, h, on and "on" or hot and "hot" or nil)
      UI.icon(rawget(_G, "wh_factions_" .. o.army .. "_" .. o.id), x + 16, y + 7, 46, 46)
      UI.title(o.name, x + 78, y, w - 96, 20, on and c.on or c.text, "left", h)
    end, { name = "origins", gap = 9, run = function(i) data.at = i end })

    local x, y, w = 494, UI.TOP, UI.R - 494
    UI.panel(x, y, w, UI.BOTTOM - y)
    UI.title(origin.name, x + 28, y + 16, w - 56, 30)
    parade(pack, origin.id, x + 28, y + 62, w - 56, 262)
    UI.sheet(x + 28, y + 342, w - 56, 180)
    UI.paragraph(origin.text, x + 52, y + 360, w - 104, 19, c.ink, "left", 146)
    if data.done then
      UI.button("CONTINUE", UI.R - 240, 666, 240, 46, { run = function() data.done(data.army, origin.id) end })
    end
  end,
})
