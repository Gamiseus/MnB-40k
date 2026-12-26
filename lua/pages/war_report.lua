-- What the war does between battles, in words: something that came up and wants an answer, what has changed since, how the war
-- stands as a whole, and how it ended.
local W = _G.MnB40k
local UI = W.ui

local function campaign() return W.modes.campaign.current() end
local draw_left, draw_places
--- The name of a total or of the army's money, by the id that a change has.
local function total_name(c, id)
  if id == "money" then return W.campaign.own(c).currency end
  for _, t in ipairs(W.campaign.totals(c)) do if t.id == id then return t.name end end
  return id
end
local function number(n) return n % 1 == 0 and ("%d"):format(n) or ("%.1f"):format(n) end
local function signed(n) return (n > 0 and "+" or "-") .. number(math.abs(n)) end
--- Lines of the war, one under the other, each as tall as it needs to be.
local function lines(list, x, y, w, h, name, size)
  local tall = 0
  for _, l in ipairs(list) do tall = math.max(tall, UI.height(l.text or l, w - 40, size or 17)) end
  UI.list(#list, x, y, w, h, math.max(30, tall + 10), function(i, lx, ly, lw)
    local l = list[i]
    UI.color(UI.colors.fill)
    love.graphics.rectangle("fill", lx, ly + 8, 6, 6)
    UI.paragraph(l.text or l, lx + 18, ly, lw - 18, size or 17)
  end, { name = name })
end

-- Something came up. --------------------------------------------------------------------------------------------------------------------
UI.page("came_up", {
  draw = function(data)
    local c, col = campaign(), UI.colors
    local e = c.event
    if not e then return UI.back() end
    UI.frame("SOMETHING HAS COME UP", UI.turn_text(c))
    local x, w, n = 200, 880, #e.choices
    -- As high as the texts are, at the player's size of text.
    local function high(text, size) return UI.height(text, w - 68, math.floor(size * (W.option("text_size") or 100) / 100)) end
    local sheet = math.min(190, high(e.text, 20) + (e.about and high(e.about, 17) + 6 or 0) + 40)
    UI.sheet(x, 92, w, sheet)
    local y = UI.paragraph(e.text, x + 34, 112, w - 68, 20, col.ink, "left", e.about and 120 or sheet - 40)
    if e.about then UI.paragraph(e.about, x + 34, y + 6, w - 68, 17, col.ink, "left", 72 + sheet - y) end
    local top, tall = 108 + sheet, 0
    for _, choice in ipairs(e.choices) do tall = math.max(tall, high(choice.text, 17) + 62) end
    tall = math.min(tall, math.floor((UI.BOTTOM - top - (n - 1) * 10) / n))
    for i, choice in ipairs(e.choices) do
      local cy = top + (i - 1) * (tall + 10)
      local hot = UI.hit(x, cy, w, tall, { name = "choice " .. i, run = function() W.modes.campaign.answer(choice.id) end })
      UI.panel(x, cy, w, tall, hot and "hot" or nil)
      UI.title(choice.name, x + 26, cy + 10, w - 330, 22, hot and col.on or col.text)
      if e.last == choice.id then UI.text("You picked this the last time.", x + w - 300, cy + 14, 274, 15, col.label, "right") end
      UI.paragraph(choice.text, x + 26, cy + 42, w - 52, 17, col.label, "left", tall - 50)
    end
  end,
})

-- What has changed. ----------------------------------------------------------------------------------------------------------------------
local TITLES = { start = "THE WAR BEGINS", battle = "WHAT CHANGED", rest = "A TURN HAS PASSED", event = "WHAT CAME OF IT" }
UI.page("what_changed", {
  back = function()
    W.modes.campaign.go_on()
    return true
  end,
  draw = function(data)
    local K, col = W.modes.campaign, UI.colors
    local c, after = K.current()
    if not after then return UI.out() end
    UI.frame(TITLES[after.kind], UI.turn_text(c))
    local x, w = UI.L, 690
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    local first, y = after.kind == "start", 104
    if first then
      y = UI.paragraph("Each turn you pick one battle on the map, or you rest. The others go on without you, so you can lose a site that you don't defend.\n\nWhoever dies in a battle is gone, and the wounded need some turns to recover. In between you can find new people, spend what you have earned and look after those who are hurt. The game saves by itself.", x + 26, y, w - 52, 17, col.label) + 22
    elseif #after.news == 0 then UI.text(#after.changes > 0 and "What it has changed is on the right." or "Nothing else has happened.", x + 26, 106, w - 52, 17, col.label) end
    lines(after.news, x + 26, y, w - 46, UI.BOTTOM - y - 14, "news")

    x, w = 750, UI.R - 750
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    UI.title("WHAT IT ADDS UP TO", x + 24, 96, w - 48, 22)
    if first or #after.changes == 0 then
      -- Before the first battle it says what will be counted.
      y = UI.paragraph(first and "Your battles change the numbers below. Together they decide what the last battle of the war will be like." or "Nothing that you are counting has changed.", x + 24, 136, w - 48, 17, col.label) + 14
      local list = first and W.campaign.totals(c) or {}
      UI.list(#list, x + 24, y, w - 48, UI.BOTTOM - y - 12, 66, function(i, lx, ly, lw)
        UI.text(list[i].name, lx, ly, lw, 17)
        UI.paragraph(list[i].text, lx, ly + 23, lw, 15, col.label, "left", 38)
      end, { name = "totals" })
    end
    UI.list(first and 0 or #after.changes, x + 24, 136, w - 48, UI.BOTTOM - 150, 50, function(i, lx, ly, lw)
      local e = after.changes[i]
      UI.text(total_name(c, e.id), lx, ly, lw - 100, 17)
      UI.text(signed(e.n), lx + lw - 90, ly, 90, 17, e.n < 0 and col.bad or col.on, "right")
      UI.text(e.why, lx, ly + 23, lw, 15, col.label)
    end, { name = "changes" })

    local lost = after.result and after.result.outcome ~= "win"
    if after.result then
      UI.button("THE BATTLE", 160, 668, 170, 42, { run = function() UI.open("debrief", { result = after.result, army = c.army, on = true }) end })
    end
    if lost then
      if UI.button("FIGHT IT AGAIN", 340, 668, 210, 42, { run = K.fight_again }) then UI.tip("Fight it again", "The campaign goes back to just before this battle, and the same battle starts anew with the same force.") end
      if UI.button("BACK TO THE START OF THE TURN", 560, 668, 340, 42, { run = K.turn_again }) then UI.tip("Back to the start of the turn", "The campaign goes back to where this turn began, and you can pick another battle.") end
    end
    UI.button("CONTINUE", UI.R - 240, 666, 240, 46, { run = K.go_on })
  end,
})

-- The war so far. ------------------------------------------------------------------------------------------------------------------------
local function draw_totals(c, x, y, w, h)
  local col = UI.colors
  local list = W.campaign.totals(c)
  UI.list(#list, x, y, w, h, 102, function(i, lx, ly, lw)
    local t = list[i]
    local n, moved = c.totals[t.id] or 0, (c.moved or {})[t.id]
    UI.title(t.name, lx, ly, lw - 130, 19)
    UI.title(t.high and number(n) .. " of " .. t.high or number(n), lx + lw - 130, ly, 130, 19, col.on, "right")
    local below = UI.paragraph(t.text, lx, ly + 26, lw, 15, col.label, "left", 38)
    if moved then UI.text(("%s in turn %d: %s"):format(signed(moved.n), moved.turn, moved.why), lx, below + 3, lw, 15, col.dim) end
  end, { name = "totals" })
end
--- The log, the newest line first.
local function draw_log(c, x, y, w, h, name)
  local list, tall = {}, 0
  for i = #c.log, math.max(1, #c.log - 199), -1 do
    list[#list + 1] = c.log[i]
    tall = math.max(tall, UI.height(c.log[i].text, w - 20, 15))
  end
  UI.list(#list, x, y, w, h, tall + 26, function(i, lx, ly, lw)
    UI.text("Turn " .. list[i].turn, lx, ly, 200, 15, UI.colors.on)
    UI.paragraph(list[i].text, lx, ly + 19, lw, 15, UI.colors.label)
  end, { name = name or "log" })
end
local function ask_new(title, text) return function() UI.ask(title, text, { "NO" }, { "YES", W.modes.campaign.drop, "danger" }) end end

UI.page("war_so_far", {
  draw = function(data)
    local c, col = campaign(), UI.colors
    local aim = W.data("campaign").aims[c.options.goal]
    UI.frame("THE WAR SO FAR", UI.turn_text(c))
    data.last = data.last or W.campaign.last_battle(c)
    local w = 384
    UI.panel(UI.L, 84, w, UI.BOTTOM - 84)
    UI.title(aim and aim.name or "Your totals", UI.L + 20, 94, w - 40, 22)
    local y = aim and UI.paragraph(aim.text, UI.L + 20, 126, w - 40, 15, col.label, "left", 96) + 10 or 130
    draw_totals(c, UI.L + 20, y, w - 36, UI.BOTTOM - y - 10)

    local x = UI.L + w + 24
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    UI.title("THE LAST BATTLE", x + 20, 94, w - 40, 22)
    UI.paragraph("If it came now. Squares are on your side, triangles on the enemy's.", x + 20, 124, w - 40, 15, col.label, "left", 38)
    UI.list(#data.last, x + 20, 170, w - 36, UI.BOTTOM - 180, 84, function(i, lx, ly, lw)
      local l = data.last[i]
      if l.side == "allied" then UI.owner("you", lx, ly + 3, 12) elseif l.side == "axis" then UI.warning(lx - 1, ly + 1, 15) end
      local below = UI.paragraph(l.text, lx + 22, ly, lw - 22, 15, nil, "left", 56)
      UI.text(l.why or "", lx + 22, below + 2, lw - 22, 15, col.dim)
    end, { name = "last" })

    x = x + w + 24
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    UI.title("WHAT HAS HAPPENED", x + 20, 94, w - 40, 22)
    if #c.log == 0 then UI.text("Nothing yet.", x + 20, 132, w - 40, 17, col.label) end
    draw_log(c, x + 20, 132, w - 36, UI.BOTTOM - 142)
    UI.button("GIVE THIS WAR UP", UI.R - 240, 668, 240, 42, { state = "danger", run = ask_new("GIVE THIS WAR UP?", "The campaign ends here, and you can't go back to it. You can set up a new one then.") })
  end,
})

--- Everybody who has come through it: the characters, and then whoever fought in most battles.
function draw_left(c, x, y, w, h)
  local list = W.campaign.those(c, function(p) return p.state ~= "prisoner" and p.state ~= "hiding" end)
  local function battles(p) return (p.character and 1e6 or 0) + (p.battles or 0) end
  table.sort(list, function(a, b) if battles(a) ~= battles(b) then return battles(a) > battles(b) end return a.id < b.id end)
  if #list == 0 then UI.text("Nobody.", x, y, w, 17, UI.colors.label) end
  UI.list(#list, x, y, w, h, 46, function(i, lx, ly, lw)
    local p = list[i]
    UI.text(p.name, lx, ly, lw - 160, 17)
    UI.text(p.state == "wounded" and "Wounded" or p.state == "away" and "Not with you" or "Fit", lx + lw - 160, ly, 160, 15, UI.colors.label, "right")
    local n, kills = p.battles or 0, p.kills or 0
    local text = (n == 1 and "%d battle, " or "%d battles, ") .. (kills == 1 and "%d kill" or "%d kills")
    UI.text((p.character and "" or W.campaign.unit(p.unit).name .. ", ") .. text:format(n, kills), lx, ly + 21, lw, 15, UI.colors.label)
  end, { name = "left" })
end
--- Who has what in the end.
function draw_places(c, x, y, w, h)
  local list = {}
  for _, id in ipairs(W.campaign.places) do if c.places[id] then list[#list + 1] = id end end
  UI.list(#list, x, y, w, h, 34, function(i, lx, ly, lw)
    local side, n = W.campaign.majority(c, list[i])
    if c.places[list[i]].destroyed then side = nil end
    UI.owner(side, lx, ly + 5, 13)
    UI.text(W.campaign.place_name(list[i]), lx + 24, ly, 230, 17)
    UI.text(c.places[list[i]].destroyed and "Destroyed" or side and ("%s, %d of %d sites"):format(UI.side_name(c, side), n[side], 6) or "Nobody holds it", lx + 254, ly, lw - 254, 16, UI.colors.label, "right")
  end, { name = "places" })
end

-- The wars that are over, as the service record keeps them: the list on the left, and the timeline of one on the right.
UI.page("old_wars", {
  draw = function(data)
    local col, wars = UI.colors, W.records.book().wars or {}
    UI.frame("YOUR WARS")
    local w = 500
    if not wars[1] then
      UI.sheet(340, 250, 600, 120)
      UI.paragraph("No war has ended yet. When a campaign is over, everything that happened in it is kept here.", 370, 280, 540, 18, col.ink, "center")
      return
    end
    data.at = data.at or 1
    UI.list(#wars, UI.L, 84, w, UI.BOTTOM - 84, 84, function(i, x, y, lw, h, hot)
      local war = wars[i]
      UI.box(x, y, lw, h, i == data.at and "on" or hot and "hot" or nil)
      UI.icon(rawget(_G, "wh_factions_" .. war.army .. "_" .. war.origin), x + 12, y + 14, 56, 56)
      UI.text(war.name, x + 82, y + 6, lw - 94, 18, i == data.at and col.on or nil)
      UI.text(("%s, %d turns"):format(W.armies[war.army] and W.armies[war.army].name or war.army, war.turn), x + 82, y + 32, lw - 94, 15, col.label)
      UI.text(("Battles won: %d, lost: %d"):format(war.wins, war.losses), x + 82, y + 54, lw - 94, 15, col.label)
    end, { name = "wars", gap = 8, run = function(i) data.at = i end })
    local war, x = wars[data.at], UI.L + w + 24
    w = UI.R - x
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    UI.title(war.won and "THE WAR WAS WON" or "THE WAR WAS LOST", x + 24, 94, w - 48, 22)
    local y = UI.paragraph(war.text, x + 24, 128, w - 48, 16, col.label, "left", 120) + 12
    -- A list for each war, so that one that was scrolled down doesn't leave the next one there.
    draw_log(war, x + 24, y, w - 44, UI.BOTTOM - y - 10, "timeline " .. data.at)
  end,
})

-- The end. --------------------------------------------------------------------------------------------------------------------------------
UI.page("war_over", {
  back = function() UI.out() return true end,
  draw = function(data)
    local c, col = campaign(), UI.colors
    local over = c.over
    if not over then return UI.back() end
    UI.frame(over.won and "THE WAR IS WON" or "THE WAR IS LOST", ("%d turns"):format(over.turn))
    local w = 588
    UI.panel(UI.L, 84, w, UI.BOTTOM - 84)
    UI.title(over.name, UI.L + 28, 104, w - 56, 32)
    local told = c.mode == "story"
    local y = UI.paragraph(over.text, UI.L + 28, 156, w - 56, told and 17 or 19, nil, "left", told and 330 or 180) + (told and 12 or 24)
    for _, r in ipairs({ { "Battles won", c.count.wins }, { "Battles lost", c.count.losses }, { "Enemies killed", c.count.kills or 0 }, { "People you have lost", c.count.lost } }) do
      UI.row(r[1], r[2], UI.L + 28, y, w - 56, 18)
      y = y + 30
    end
    if over.ribbon then UI.row("New ribbons", over.ribbon, UI.L + 28, y, w - 56, 18) end
    local x = UI.L + w + 24
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    data.tab = data.tab or 1
    local below = UI.tabs({ "What has happened", "Who is left", "The places" }, data.tab, x + 24, 98, w - 48, function(i) data.tab = i end) + 10
    ;({ draw_log, draw_left, draw_places })[data.tab](c, x + 24, below, w - 44, UI.BOTTOM - below - 10)
    UI.button(W.armies[c.army].hub.wall:upper(), 160, 668, 240, 42, { run = function() UI.open("wall", { army = c.army }) end })
    if W.campaign.other_side(c) then
      if UI.button("THE OTHER WAY", 460, 668, 240, 42, { run = W.modes.campaign.other_side }) then
        UI.tip("The other way", "The campaign goes back to the battle after which its story split in two, with the army and everything else you had then, and goes on along the other side.")
      end
    end
    UI.button("GO ON FIGHTING", 720, 666, 240, 46, { run = W.modes.campaign.play_on })
    UI.button("A NEW WAR", UI.R - 240, 666, 240, 46, { state = "main", run = ask_new("START A NEW WAR?", "This one is over then, with its people and its wall. What has happened in it stays in your service record.") })
  end,
})
