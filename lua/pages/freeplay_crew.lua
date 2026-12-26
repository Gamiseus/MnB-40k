-- Your crew in Free Play: everybody by name, how they feel and why, who has which job on board, what you've learned yourself, and
-- a page for each of them.
local W = _G.MnB40k
local UI = W.ui
local X = require("mud_and_blood_40000/pages/freeplay_parts")

local TOP, FOOT = 142, X.BOTTOM - 4
local TABS = { "EVERYBODY", "MORALE AND POSTS", "YOURSELF", "PRISONERS" }
local POSTS = { "medic", "scout", "engineer", "quartermaster", "pilot", "cook", "trainer", "talker" }
local SORTS = { "By rank", "By unit", "By name", "The wounded first" }

local function sorted(f, by)
  local list = { unpack(f.people) }
  local function key(p) return by == 4 and (p.state ~= "fit" and 0 or 1) or by == 2 and p.unit or by == 3 and p.name or -p.rank end
  table.sort(list, function(a, b)
    if a.you ~= b.you then return a.you == true end
    if by == 1 and (a.companion ~= nil) ~= (b.companion ~= nil) then return a.companion ~= nil end
    local x, y = key(a), key(b)
    if x ~= y then return x < y end
    return a.id < b.id
  end)
  return list
end

local function draw_all(f, data, P)
  local F, col = W.freeplay, UI.colors
  if data.count ~= #f.people or not data.sorted then data.sorted, data.count = sorted(f, data.sort), #f.people end
  local list, w = data.sorted, 846
  UI.panel(UI.L, TOP, w, FOOT - TOP)
  UI.grid(#list, UI.L + 14, TOP + 12, w - 26, FOOT - TOP - 22, 392, 70, function(i, x, y, cw, h, hot)
    local p = list[i]
    X.person(f, p, x, y, cw, h, hot and "hot" or nil, #F.choices(f, p) > 0 and "He can learn something new" or nil)
  end, { name = "crew", gap = 8, run = function(i) X.open("freeplay_person", { id = list[i].id }) end })
  local x = UI.L + w + 14
  w = UI.R - x
  UI.panel(x, TOP, w, FOOT - TOP)
  local ix, iw, y = x + 18, w - 36, TOP + 14
  UI.dropdown(nil, SORTS, data.sort, ix, y, iw, function(i) data.sort, data.sorted = i, nil end, { name = "sort" })
  y = y + 48
  local sleepers, bunks, led, lead = F.sleepers(f), F.bunks(f), F.led(f), F.can_lead(f)
  UI.row("On board", tostring(led), ix, y, iw, 16)
  UI.row("You can lead", tostring(lead), ix, y + 22, iw, 16)
  UI.bar(ix, y + 46, iw, 9, led / math.max(1, lead), led > lead and col.bad or nil)
  UI.row("Bunks taken", ("%d of %d"):format(sleepers, bunks), ix, y + 62, iw, 16)
  UI.bar(ix, y + 86, iw, 9, sleepers / math.max(1, bunks), sleepers > bunks and col.bad or nil)
  y = y + 104
  y = UI.paragraph("An Ogryn needs three bunks, and two Orks share one. With more people than you can lead, everybody's morale drops.", ix, y, iw, 15, col.label) + 12
  y = UI.row("Wages a week", X.thrones(F.wages(f)), ix, y, iw, 16) + 2
  y = UI.row("Next payday", X.whole_days(7 - f.turn % 7), ix, y, iw, 16) + 2
  local days = F.food_left(f)
  y = UI.row("Food for", days > 99 and "Very long" or days <= 0 and "None left" or X.days(math.max(0, days)), ix, y, iw, 16) + 2
  y = UI.row("Lost so far", tostring(#f.dead), ix, y, iw, 16) + 8
  if f.unpaid > 0 then y = UI.paragraph(("You owe them %d Thrones, and they're paid as soon as you can on a payday."):format(f.owed or 0), ix, y, iw, 15, col.bad) + 4 end
  if f.bodies > 0 then
    X.button("BURY THE DEAD", ix, FOOT - 46, iw, 34, true, function() P.act(function() return F.bury(f) end) end, "They get a grave in space, and everybody comes.")
  end
end

local function draw_morale(f, data, P)
  local F, col = W.freeplay, UI.colors
  local causes, goal = F.morale_causes(f)
  UI.panel(UI.L, TOP, 420, FOOT - TOP)
  local x, w, y = UI.L + 20, 380, TOP + 12
  UI.title("HOW THEY FEEL", x, y, w, 21)
  UI.bar(x, y + 38, w, 14, f.morale / 100, f.morale < 30 and col.bad or nil)
  y = UI.paragraph(("Morale is %d of 100, and it's going %s to %d. Below 25 people start to leave, and they fight worse."):format(f.morale, goal > f.morale and "up" or "down", goal), x, y + 60, w, 16, col.label) + 12
  X.causes(causes, x, y, w, FOOT - 10)

  local rx = UI.L + 434
  UI.panel(rx, TOP, UI.R - rx, FOOT - TOP)
  x, w, y = rx + 20, UI.R - rx - 40, TOP + 12
  UI.title("WHO DOES WHAT ON BOARD", x, y, w, 21)
  UI.text("Without somebody you've picked, the best of them does it.", x, y + 29, w, 15, col.label)
  y = y + 52
  for _, job in ipairs(POSTS) do
    -- Those who can do it at all, the best first.
    local list = F.crew(f, function(p) return F.good_at(f, p, job) > 0 end)
    table.sort(list, function(a, b)
      local n, m = F.good_at(f, a, job), F.good_at(f, b, job)
      if n ~= m then return n > m end
      return a.id < b.id
    end)
    local texts, chosen = { "The best there is" }, 1
    for i, p in ipairs(list) do
      texts[i + 1] = p.name .. ", " .. ({ "a little", "well", "very well", "better than anybody" })[math.min(4, math.floor(F.good_at(f, p, job)))]
      if f.posts[job] == p.id then chosen = i + 1 end
    end
    if #list == 0 then
      UI.text(X.words(job), x, y, 140, 17, col.dim, "left", 34)
      UI.text("Nobody can do it", x + w - 278, y, 278, 16, col.dim, "left", 34)
    else
      UI.text(X.words(job), x, y, 140, 17, nil, "left", 34)
      UI.dropdown(nil, texts, chosen, x + w - 290, y, 290, function(i) F.post(f, job, list[i - 1] and list[i - 1].id) P.save() end, { name = job })
    end
    UI.paragraph(F.POSTS[job], x + 146, y, w - 452, 15, col.label, "left", 40)
    y = y + 48
  end
end

local function draw_you(f, data, P)
  local F, col, you = W.freeplay, UI.colors, f.you
  local p = F.you(f)
  UI.panel(UI.L, TOP, 520, FOOT - TOP)
  local x, w, y = UI.L + 20, 480, TOP + 12
  X.person(f, p, x, y, w, 76)
  UI.row("Level", tostring(you.level), x, y + 90, w, 16)
  UI.bar(x, y + 114, w, 9, (you.xp - 90 * (you.level - 1) * you.level / 2) / (90 * you.level))
  y = UI.paragraph(W.data("freeplay").backgrounds[you.background].name .. ". " .. F.GOALS[you.background].wants, x, y + 134, w, 16, col.label) + 10
  local q, quest = F.quest(f, you.background), f.quests[you.background]
  if quest and quest.done then y = UI.paragraph("You've settled what you left behind.", x, y, w, 16, col.on) + 8
  elseif q then
    if q.text then
      y = UI.paragraph(q.text, x, y, w, 17) + 6
      X.button("DO IT", x, y, 180, 38, q.can or q.why, function() P.act(function() return F.quest_step(f, you.background) end) end)
      if q.why then UI.text(q.why, x + 194, y, w - 194, 15, col.label, "left", 38) end
      y = y + 50
    else
      for i, e in ipairs(q.ends) do
        X.button("THIS", x + w - 90, y, 90, 36, true, function() P.act(function() return F.quest_end(f, you.background, i) end) end, nil, { name = "end " .. i })
        y = math.max(y + 44, UI.paragraph(e, x, y, w - 104, 16) + 8)
      end
    end
  end
  y = math.max(y, FOOT - 128)
  UI.text(("Known: %d.  Honour: %d.  Victories: %d.  Jobs done: %d."):format(f.fame, f.honour, f.count.wins, f.count.jobs), x, y, w, 15, col.label)
  X.button("STOP FLYING FOR GOOD", x, FOOT - 54, w, 38, not F.stops(f) or "Not now.", function()
    UI.ask("STOP FLYING FOR GOOD?", "You sell the ship and settle down. This game ends, and you hear what became of everybody.", { "NO" }, { "YES", function() P.act(function() return F.retire(f) end) end, "danger" })
  end)

  local rx = UI.L + 534
  UI.panel(rx, TOP, UI.R - rx, FOOT - TOP)
  x, w, y = rx + 20, UI.R - rx - 40, TOP + 12
  UI.title("WHAT YOU CAN DO", x, y, w - 240, 21)
  UI.text(you.points == 0 and "You learn with experience." or you.points == 1 and "1 point to spend" or you.points .. " points to spend", x + w - 240, y + 4, 240, 16, you.points > 0 and col.on or col.label, "right")
  y = y + 42
  for _, id in ipairs(F.World.sorted(F.SKILLS)) do
    local n = F.skill(f, id)
    UI.text(X.words(id), x, y, 160, 17)
    for i = 1, 10 do
      UI.color(i <= n and col.fill or col.dark)
      love.graphics.rectangle("fill", x + 170 + (i - 1) * 24, y + 5, 20, 11)
    end
    UI.text(F.SKILLS[id], x, y + 23, w - 76, 15, col.label)
    X.button("LEARN", x + w - 86, y + 2, 86, 32, you.points > 0 and (n < 10 or "You can't get any better at it.") or "You have no points to spend.", function() P.act(function() return F.learn_skill(f, id) end) end, nil, { name = "learn " .. id, title = X.words(id) })
    y = y + 50
  end
end

local function draw_prisoners(f, data, P)
  local F, col = W.freeplay, UI.colors
  UI.panel(UI.L, TOP, 1200, FOOT - TOP)
  local x, w = UI.L + 20, 1160
  UI.text(("You have room for %d prisoners. They eat, they slow the ship down, and they try to get away."):format(F.cells(f)), x, TOP + 14, w, 16, col.label)
  if #f.prisoners == 0 then UI.text("There's nobody in the cells.", x, TOP + 48, w, 17) end
  UI.list(#f.prisoners, x, TOP + 48, w, FOOT - TOP - 60, 60, function(i, lx, ly, lw, lh)
    local p = f.prisoners[i]
    local unit = W.units[p.unit]
    UI.box(lx, ly, lw, lh)
    UI.portrait(unit, lx + 5, ly + 5, 50, 50, P.origin(f, unit))
    UI.text(p.leader and F.leader_name(p.leader) or unit.name, lx + 66, ly + 6, 500, 17, p.leader and col.on or nil)
    UI.text(("%s would pay %d Thrones for him."):format(X.upper(F.faction_name(f, p.faction):gsub("^the government of ", "")), p.worth), lx + 66, ly + 30, 520, 15, col.label)
    for k, b in ipairs({ { "ASK FOR A RANSOM", "ransom", "In a port of his own side, at the Embassy, on Bridle or on Mercy Annexe." }, { "TAKE HIM ON", "recruit", "He may say no." }, { "LET HIM GO", "free", "People hear about it, and most of them think better of you." } }) do
      X.button(b[1], lx + lw - 560 + (k - 1) * 186, ly + 12, 178, 36, not (p.leader and b[2] == "recruit") or "He'd never do that.", function() P.act(function() return F.settle_prisoner(f, p.id, b[2]) end) end, b[3])
    end
  end, { name = "prisoners", gap = 6 })
end

local DRAW = { draw_all, draw_morale, draw_you, draw_prisoners }
X.page("freeplay_crew", {
  enter = function(_, data) data.tab, data.sort = data.tab or 1, 1 end,
  key = function(key, data)
    local n = tonumber(key)
    if n and TABS[n] then data.tab = n return true end
  end,
  draw = function(f, data, P)
    X.frame(f, "YOUR CREW")
    UI.tabs(TABS, data.tab, UI.L, 82, 1100, function(i) data.tab = i P.said = nil end)
    DRAW[data.tab](f, data, P)
    X.said()
  end,
})

-- Somebody. -------------------------------------------------------------------------------------------------------------------
local ANGRY = {
  ran = "She hates it when you run from a fight.", broke_promise = "He won't forgive a broken promise.", left_behind = "He gets angry if you leave anybody behind.", sold_prisoners = "She won't put up with selling prisoners.",
  left_dead = "He expects you to bury the dead.", xenos = "He hates it when you work for xenos.", child = "He hates being treated like a child.", landed = "She gets upset when you land without a good reason.",
  explosives = "He hates it when you use explosives.", haggled = "It embarrasses him when you haggle.", careful = "She gets bored if you fly carefully.", wasted = "Wasting food makes him angry.", let_off = "He hates it when you let somebody off without a punishment.",
  reported_psyker = "He'll leave if you report psykers.", lied_to_recruits = "She gets angry if you lie to recruits.", gave_away = "He dislikes it when you give things away for free.", hush = "Don't tell it to stop humming.", left_animal = "She won't forgive you if you leave an animal behind.",
  burned_papers = "He gets angry if you burn books or papers.", talked = "He gets annoyed when you talk to people before fighting them.", paid_late = "He expects to be paid on time.", called_ork = "Don't tell him that he's an Ork.", lied = "She hates being lied to.", short_war = "Don't tell him that the war will be over soon.",
}
local function draw_companion(f, p, data, P, x, y, w)
  local F, col = W.freeplay, UI.colors
  local k = F.COMPANIONS[p.companion]
  UI.paragraph(F.COMPANION_LOOKS[p.companion], x, y, w, 16, col.label, "left", 62)
  y = y + 66
  UI.text(p.loyal and "Would follow you anywhere" or (p.like or 0) < 8 and "Has had almost enough of you" or (p.like or 0) < 35 and "Doesn't trust you yet" or "Likes it here", x, y, 280, 16, col.on)
  X.opinion(p.like or 0, x + 290, y + 6, w - 290)
  y = y + 28
  local lines = {}
  local first = k.name:match("^%S+")
  local short = first == "Dr" and "Dr Venn" or first == "Old" and "Old Joss" or first == "The" and k.name or first == "Little" and "Tam" or first == "Sergeant" and "Brill" or first == "Brother" and "Amiel" or first == "Dakka" and "Dave" or first
  if k.likes then lines[#lines + 1] = short .. " likes " .. (k.likes == "all" and (k.hates and "nearly everybody" or "everybody") or F.COMPANIONS[k.likes] and F.COMPANIONS[k.likes].name or X.words(k.likes):lower()) .. "." end
  if k.hates then lines[#lines + 1] = short .. " can't stand " .. (F.COMPANIONS[k.hates] and F.COMPANIONS[k.hates].name or X.words(k.hates):lower()) .. (F.who(f, k.hates) and ", who is on board." or ".") end
  lines[#lines + 1] = ANGRY[k.angry]
  y = UI.paragraph(table.concat(lines, " "), x, y, w, 16, col.label, "left", 64) + 8
  local q, quest = F.quest(f, p.companion), f.quests[p.companion]
  if quest and quest.done then y = UI.paragraph("You've helped with what mattered most. " .. (F.reward(f, p.companion) and k.gets or ""), x, y, w, 16) + 8
  elseif q then
    UI.sheet(x, y, w, 62)
    UI.paragraph("\"" .. q.wants .. "\"", x + 16, y + 9, w - 32, 16, col.ink, "left", 46)
    y = y + 70
    if q.text then
      UI.paragraph(q.text .. (q.why and " " .. q.why or ""), x, y, w - 130, 16, nil, "left", 44)
      X.button("DO IT", x + w - 116, y, 116, 38, q.can or q.why, function() P.act(function() return F.quest_step(f, p.companion) end) end)
      y = y + 48
    else
      for i, e in ipairs(q.ends) do
        UI.paragraph(e, x, y, w - 104, 16, nil, "left", 38)
        X.button("THIS", x + w - 90, y, 90, 34, true, function() P.act(function() return F.quest_end(f, p.companion, i) end) end, nil, { name = "end " .. i })
        y = y + 42
      end
    end
  end
  if p.state == "fit" and not p.at and y < FOOT - 126 then
    y = FOOT - 122
    UI.title("SEND SOMEWHERE", x, y, w - 250, 19)
    UI.stepper("With", (data.with or 0) == 0 and "Nobody" or data.with .. " people", x + w - 250, y - 4, 250, (data.with or 0) > 0 and function() data.with = data.with - 1 end, (data.with or 0) < math.min(12, #F.fit(f) - 2) and function() data.with = (data.with or 0) + 1 end)
    y = y + 38
    for i, what in ipairs({ "contract", "scout", "talk", "raid" }) do
      local e = F.ERRANDS[what]
      X.button(({ "A JOB", "SCOUT", "TALK", "HUNT" })[i], x + (i - 1) * (w + 8) / 4, y, (w + 8) / 4 - 8, 36, true, function()
        local ids, fit = {}, F.fit(f)
        for n = #fit, 1, -1 do if #ids < (data.with or 0) and not fit[n].you and not fit[n].companion then ids[#ids + 1] = fit[n].id end end
        P.act(function() return F.send(f, p.companion, what, ids) end)
      end, e[1] .. " Back in " .. e.days .. " days.")
    end
    y = y + 42
    local blunt = F.blunt(p.companion)
    if blunt then X.button("SAY IT", x + w - 100, y, 100, 32, true, function() P.act(function() return F.tell(f, p.companion) end) end) UI.text(blunt, x, y, w - 110, 15, col.label, "left", 32) end
  end
end
X.page("freeplay_person", {
  draw = function(f, data, P)
    local F, C, col = W.freeplay, W.campaign, UI.colors
    local p = F.person(f, data.id)
    if not p then return UI.back() end
    X.frame(f, p.name:upper())
    local unit = W.units[p.unit]
    local x, w, y = UI.L, 420, 84
    UI.panel(x, y, w, FOOT - y)
    UI.portrait(unit, x + 20, y + 18, 130, 130, P.origin(f, unit))
    local ix, iw = x + 166, w - 184
    UI.title(X.unit(p.unit), ix, y + 16, iw, 19)
    local text, bad = X.state(f, p)
    UI.paragraph(text, ix, y + 62, iw, 16, bad and col.bad or col.on, "left", 42)
    ix, iw, y = x + 20, w - 40, y + 162
    y = UI.row("Rank", tostring(p.rank), ix, y, iw, 16) + 1
    y = UI.row("Battles", tostring(p.battles or 0), ix, y, iw, 16) + 1
    y = UI.row("Kills", tostring(p.kills or 0), ix, y, iw, 16) + 1
    y = UI.row("Wounded", (p.downs or 0) == 0 and "Never" or p.downs == 1 and "Once" or (p.downs or 0) .. " times", ix, y, iw, 16) + 1
    y = UI.row("Wages a week", p.unpaid and "None, by choice" or X.thrones(F.wage(f, p)), ix, y, iw, 16) + 1
    if p.home and f.world.places[p.home] then y = UI.row("From", F.place_name(f, p.home), ix, y, iw, 16) + 1 end
    local friend = p.bond and F.person(f, p.bond)
    if friend then y = UI.paragraph("Fights best beside " .. friend.name .. ".", ix, y + 4, iw, 16, col.label) end
    if not p.you and p.state ~= "taken" then
      data.words = data.words or F.crew_says(f, p, true)
      local tall = math.min(FOOT - y - 60, UI.height(data.words, iw - 32, 17) + 26)
      UI.sheet(ix, y + 10, iw, tall)
      UI.paragraph(data.words, ix + 16, y + 22, iw - 32, 17, col.ink, "left", tall - 20)
      local waits = f.here ~= nil and not f.here.out and not p.at
      if waits then
        X.button("LEAVE HIM HERE", ix, FOOT - 44, iw / 2 - 4, 34, true, function() P.act(function() return F.leave_behind(f, { p.id }) end) end, "He waits in this port until you come back and there's a bunk for him. He takes up no room on the ship, and he's still paid.")
      end
      X.button("SEND AWAY", waits and ix + iw / 2 + 4 or ix, FOOT - 44, waits and iw / 2 - 4 or iw, 34, true, function()
        UI.ask("SEND " .. p.name:upper() .. " AWAY?", "He leaves your crew for good, and doesn't come back by himself.", { "NO" }, { "YES", function() P.act(function() return F.dismiss(f, p.id) end) end, "danger" })
      end)
    end
    local rx = x + w + 14
    UI.panel(rx, 84, UI.R - rx, FOOT - 84)
    ix, iw = rx + 22, UI.R - rx - 44
    if p.companion then draw_companion(f, p, data, P, ix, 98, iw)
    else
      UI.title("WHAT HE CAN BECOME", ix, 98, iw, 21)
      local list = F.choices(f, p)
      if #list == 0 then
        UI.paragraph(p.you and "You choose what you learn yourself, on the page of your crew." or "Nothing for now. With each rank he can learn something new, as long as there's something left to learn in his army. He has to be well for it.", ix, 134, iw, 17, col.label)
        if unit.text then UI.paragraph(unit.text, ix, 210, iw, 17) end
      end
      UI.list(#list, ix, 136, iw, FOOT - 146, 136, function(i, lx, ly, lw, lh)
        local u = W.units[list[i]]
        local price = C.round(C.unit(list[i]).cost * 2.5)
        UI.box(lx, ly, lw, lh)
        UI.portrait(u, lx + 8, ly + 24, 88, 88, P.origin(f, u))
        UI.title(u.name, lx + 110, ly + 8, lw - 270, 19)
        UI.paragraph(u.text or "", lx + 110, ly + 40, lw - 122, 15, col.label, "left", 92)
        X.button(price .. " THRONES", lx + lw - 146, ly + 4, 138, 32, f.money >= price or "You can't pay for the equipment.", function() P.act(function() return F.train(f, p.id, list[i]) end) end, "For his new equipment. He stays what he becomes.", { name = u.name })
      end, { name = "choices", gap = 8 })
    end
    X.said()
  end,
})
