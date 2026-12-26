-- What you own and owe in Free Play, the jobs you've taken, and what is new in the three systems.
local W = _G.MnB40k
local UI = W.ui
local X = require("mud_and_blood_40000/pages/freeplay_parts")

local TOP, FOOT = 84, X.BOTTOM - 4

-- Money, businesses, land, and whom you serve. ------------------------------------------------------------------------------
X.page("freeplay_owned", {
  draw = function(f, data, P)
    local F, col = W.freeplay, UI.colors
    X.frame(f, "WHAT YOU OWN AND OWE")
    local x, w, y = UI.L, 380, TOP
    UI.panel(x, y, w, FOOT - y)
    local ix, iw = x + 18, w - 36
    UI.title("MONEY", ix, y + 10, iw, 21)
    y = y + 46
    y = UI.row("You have", X.thrones(f.money), ix, y, iw, 17) + 4
    y = UI.row("You owe", X.thrones(f.debt or 0), ix, y, iw, 17) + 4
    y = UI.row("Wages a week", X.thrones(F.wages(f)), ix, y, iw, 17) + 4
    if f.owed then y = UI.row("Wages not paid yet", X.thrones(f.owed), ix, y, iw, 17) + 4 end
    local rent = 0
    for id in pairs(f.holds) do rent = rent + F.rent(f, id) end
    if rent > 0 then y = UI.row("Your land, a week", X.thrones(rent), ix, y, iw, 17) + 4 end
    if f.contract then y = UI.row("Your contract, a week", X.thrones(f.contract.pay), ix, y, iw, 17) + 4 end
    if f.favours > 0 then y = UI.row("Favours owed", tostring(f.favours), ix, y, iw, 17) + 4 end
    y = y + 8
    X.button("PAY 200 BACK", ix, y, iw / 2 - 4, 34, f.debt and (f.money > 0 or "You have no money.") or "You owe nobody anything.", function() P.act(function() return F.repay(f, 200) end) end)
    X.button("PAY ALL BACK", ix + iw / 2 + 4, y, iw / 2 - 4, 34, f.debt and (f.money > 0 or "You have no money.") or "You owe nobody anything.", function() P.act(function() return F.repay(f) end) end, "As much of it as you have.")
    y = X.heading("WHOM YOU SERVE", ix, y + 48, iw)
    local text = "Nobody but yourself."
    if f.realm then text = ("You lead %s. Your claim to it is worth %d of 100."):format(F.faction_name(f, "yours"), F.right_to_rule(f))
    elseif f.oath then text = ("You've sworn loyalty to %s."):format(F.leader_name(f.oath.to)) .. (f.oath.call and (" You're called to %s, within %s."):format(F.place_name(f, f.oath.call.place), X.whole_days(f.oath.call.til - f.turn)) or "")
    elseif f.contract then text = ("You fight for %s for another %s."):format(F.faction_name(f, f.contract.faction), X.whole_days(f.contract.til - f.turn)) end
    y = UI.paragraph(text, ix, y, iw, 16) + 6
    if f.backs then y = UI.paragraph(("You want %s to be in charge of %s. %d of 3 victories so far."):format(F.leader_name(f.backs.leader), F.faction_name(f, f.backs.faction), f.backs.wins), ix, y, iw, 16) + 6 end
    if f.debate then y = UI.paragraph(("%s and %s don't agree. You can speak for one of them, with whoever is in charge of a place, for another %s."):format(F.leader_name(f.debate.one), F.leader_name(f.debate.two), X.whole_days(math.max(1, f.debate.til - f.turn))), ix, y, iw, 16) + 6 end
    if #f.hunts > 0 and y < FOOT - 60 then
      y = X.heading("WHO IS AFTER YOU", ix, y + 6, iw)
      for _, h in ipairs(f.hunts) do if y < FOOT - 24 then y = UI.text(X.upper(h.who), ix, y, iw, 16, col.bad) + 2 end end
    end

    x, w = 434, UI.R - 434
    UI.panel(x, TOP, w, FOOT - TOP)
    ix, iw, y = x + 18, w - 34, TOP + 10
    UI.title("BUSINESSES AND LAND", ix, y, iw, 21)
    local list = {}
    for _, id in ipairs(F.World.sorted(f.businesses)) do list[#list + 1] = { business = id, b = f.businesses[id] } end
    for _, id in ipairs(F.World.sorted(f.holds)) do list[#list + 1] = { hold = id, h = f.holds[id] } end
    if #list == 0 then UI.paragraph("Nothing yet. A business earns money while you're away and does something else for you as well: wells, bars and mines are for sale in some ports. Land comes from those you serve, from a siege, or from building an outpost.", ix, y + 40, iw, 16, col.label) end
    UI.list(#list, ix, y + 40, iw, FOOT - y - 110, 116, function(i, lx, ly, lw, lh)
      local e = list[i]
      UI.box(lx, ly, lw, lh)
      if e.business then
        local texts, b = W.data("freeplay").businesses[e.business], e.b
        local manager = F.person(f, b.manager)
        UI.title(texts.name, lx + 12, ly + 5, 420, 18)
        UI.text("On " .. F.place_name(f, b.place) .. (manager and ", run by " .. manager.name or ", and nobody runs it"), lx + 12, ly + 32, 440, 15, col.label)
        UI.text(b.burnt and "It has burned down." or ("About %d Thrones a week"):format(F.BUSINESSES[e.business].pays * f.world.places[b.place].rich), lx + 12, ly + 52, 440, 15, b.burnt and col.bad or nil)
        UI.paragraph(texts.text, lx + 12, ly + 72, lw - 240, 15, col.label, "left", 40)
        local bx = lx + lw - 212
        if b.burnt then X.button("REBUILD IT", bx, ly + 10, 200, 32, f.money >= F.BUSINESSES[e.business].price * .35 or "You can't pay for it.", function() P.act(function() return F.rebuild_business(f, e.business) end) end, ("It costs %d Thrones."):format(F.BUSINESSES[e.business].price * .35), { name = "rebuild " .. i })
        elseif e.business == "printing_press" then X.button("PRINT SOMETHING", bx, ly + 10, 200, 32, (f.flags.printed or 0) <= f.turn or "Once a week is enough.", function() data.print = not data.print end, "It changes what people think about you, or about others.")
        elseif e.business == "share_in_crawler_city" then X.button("VOTE", bx, ly + 10, 200, 32, (f.flags.voted or 0) <= f.turn or "The next vote is in " .. X.whole_days(f.flags.voted - f.turn) .. ".", function() data.vote = not data.vote end, "Where Crawler City goes next.") end
        X.button("SELL IT", bx, ly + 48, 200, 32, f.here and f.here.place == b.place or "You have to be on " .. F.place_name(f, b.place) .. ".", function()
          UI.ask("SELL IT?", "You get back a little more than half of what you paid.", { "NO" }, { "YES", function() P.act(function() return F.sell_business(f, e.business) end) end })
        end, nil, { name = "sell " .. i })
        return
      end
      local p = f.world.places[e.hold]
      local n = F.garrison(f, e.hold)
      UI.title(F.place_name(f, e.hold), lx + 12, ly + 5, 420, 18)
      UI.text(("%d of %d of your people guard it, and it has %d points of soldiers."):format(n, F.garrison_room(f, e.hold), p.troops), lx + 12, ly + 32, lw - 24, 15, col.label)
      UI.text(p.siege and "It's surrounded." or ("It earns %d Thrones a week."):format(F.rent(f, e.hold)), lx + 12, ly + 52, lw - 24, 15, p.siege and col.bad or nil)
      local has = {}
      for _, what in ipairs({ "barracks", "walls", "market", "farm" }) do if e.h[what] and e.h[what] ~= 0 then has[#has + 1] = F.WORKS[what][1]:lower() end end
      UI.text((#has > 0 and "It has: " .. table.concat(has, ", ") .. ". " or "Nothing has been built yet. ") .. (e.h.fief and "You look after it for those you serve." or "It's your own."), lx + 12, ly + 72, lw - 24, 15, col.label)
    end, { name = "owned", gap = 8 })
    y = FOOT - 56
    if data.print and F.business(f, "printing_press") then
      for i, b in ipairs({ { "GOOD ABOUT YOU", "you", true }, { "BAD ABOUT THE GOFFS", "goffs", false }, { "BAD ABOUT CALDER", "calder", false }, { "GOOD ABOUT VESPER", "vesper", true } }) do
        X.button(b[1], ix + (i - 1) * (iw + 6) / 4, y, (iw + 6) / 4 - 6, 40, true, function() data.print = nil P.act(function() return F.print(f, b[2], b[3]) end) end)
      end
    elseif data.vote and F.business(f, "share_in_crawler_city") then
      for i, b in ipairs({ { "TO THE ORE", "ore", "More ore, more thirst, and 150 Thrones for you." }, { "TO THE WATER", "water", "It needs less water from others, and digs up less ore." }, { "AWAY FROM THE WAR", "away", "It's harder to attack. The Guildmaster won't like it." } }) do
        X.button(b[1], ix + (i - 1) * (iw + 6) / 3, y, (iw + 6) / 3 - 6, 40, true, function() data.vote = nil P.act(function() return F.vote(f, b[2]) end) end, b[3])
      end
    else
      local far = not F.party(f).at and select(2, F.map.nearest(f.world, F.party(f)))
      X.button("BUILD AN OUTPOST HERE", ix, y, 300, 40, not far and "You have to be out between the stars for it." or far < 25 and "It's too close to another place." or f.money < 1500 and "It takes 1500 Thrones and 15 units of metal." or (f.ship.cargo.metal or 0) >= 15 or "It takes 1500 Thrones and 15 units of metal.",
        function() P.act(function() return F.build_outpost(f) end) end, "A place of your own, for 1500 Thrones and 15 units of metal. You can put people in it and build it up.")
    end
    X.said()
  end,
})

-- The jobs you've taken. ---------------------------------------------------------------------------------------------------------
X.page("freeplay_jobs", {
  enter = function(f, data) for i, j in ipairs(f.jobs) do if j.id == data.id then data.at = i end end data.at = data.at or 1 end,
  draw = function(f, data, P)
    local F, col = W.freeplay, UI.colors
    X.frame(f, "YOUR JOBS")
    if #f.jobs == 0 then
      UI.sheet(340, 220, 600, 120)
      UI.paragraph("You have none. Most ports have a terminal with paid work: go ashore, and look under WORK.", 370, 250, 540, 18, col.ink, "center", 70)
      return X.said()
    end
    UI.panel(UI.L, TOP, 430, FOOT - TOP)
    data.at = math.max(1, math.min(data.at, #f.jobs))
    UI.list(#f.jobs, UI.L + 14, TOP + 12, 404, FOOT - TOP - 22, 66, function(i, x, y, w, h, hot)
      local j = f.jobs[i]
      local t = F.job_text(f, j)
      UI.box(x, y, w, h, i == data.at and "on" or hot and "hot" or nil)
      UI.text(t.name, x + 12, y + 7, w - 24, 17, i == data.at and col.on or nil)
      UI.text((j.ready and "Done. You're paid on " .. F.place_name(f, j.from) or X.upper(t.to)) .. ", " .. X.whole_days(math.max(0, t.left)) .. " left", x + 12, y + 35, w - 24, 15, t.left < 3 and col.bad or col.label)
    end, { name = "list", gap = 6, run = function(i) data.at = i end })
    local j = f.jobs[data.at]
    local x, w, y = 484, UI.R - 484, TOP
    UI.panel(x, y, w, FOOT - y)
    local t = F.job_text(f, j)
    UI.title(t.name, x + 22, y + 12, w - 44, 23)
    y = UI.paragraph(t.why, x + 22, y + 50, w - 44, 17, col.label) + 10
    UI.row("Where", X.upper(t.to), x + 22, y, 340, 16)
    UI.row("Pay", X.thrones(t.pay), x + 390, y, w - 412, 16)
    UI.row("Time left", X.whole_days(math.max(0, t.left)), x + 22, y + 24, 340, 16)
    UI.row("Paid already", X.thrones(t.advance or 0), x + 390, y + 24, w - 412, 16)
    y = y + 58
    if j.ready then UI.paragraph("That's done. Go back to " .. F.place_name(f, j.from) .. ", and you get your money.", x + 22, y, w - 44, 17, col.on)
    else
      y = X.heading("HOW IT CAN BE DONE", x + 22, y, w - 44)
      UI.list(#t.ways, x + 16, y, w - 32, FOOT - y - 56, 62, function(i, lx, ly, lw, lh)
        local way = t.ways[i]
        UI.box(lx, ly, lw, lh, not way.can and "off" or nil)
        UI.text(way.text, lx + 14, ly + 6, lw - 150, 17, way.can and col.text or col.dim)
        local odds = way.points and ("A battle against about %d points. You have %d."):format(way.points, F.points(f)) or way.chance and ("It goes well about %d times in 10."):format(math.floor(way.chance * 10 + .5)) or nil
        UI.text(not way.can and way.why or odds or "It just takes doing.", lx + 14, ly + 32, lw - 150, 15, col.label)
        X.button("DO IT", lx + lw - 122, ly + 12, 110, 38, way.can or way.why or "Not now.", function() P.act(function()
          local ok, why = F.do_job(f, j.id, i)
          if ok and why == "failed" then return true end
          return ok, why
        end) end, odds, { name = "way " .. i, title = way.text })
      end, { name = "ways", gap = 6 })
    end
    local to = j.ready and j.from or not j.hidden and j.to
    X.button("SET COURSE", x + 22, FOOT - 48, 180, 38, to and (not (f.here and f.here.place == to) or "You're here.") or "Nobody knows where he is. The bars may, or the book at Halfway.", function()
      while UI.current() ~= "freeplay_map" and UI.current() do UI.back() end
      P.go({ place = to })
    end)
    X.button("GIVE IT UP", x + w - 172, FOOT - 48, 150, 38, true, function()
      UI.ask("GIVE THE JOB UP?", "You pay the advance back and a little more, and whoever gave it to you will remember.", { "NO" }, { "YES", function() P.act(function() return F.give_up(f, j.id) end) end, "danger" })
    end)
    X.said()
  end,
})

-- What is new. ---------------------------------------------------------------------------------------------------------------------
local NEWS = { "NEWS", "THE WAR", "WHO THINKS WHAT" }
local function draw_news(f, data, P)
  local col, log = UI.colors, f.log
  UI.panel(UI.L, 142, 1200, FOOT - 142)
  if #log == 0 then UI.text("Nothing has happened yet.", UI.L + 22, 160, 1100, 17, col.label) end
  UI.list(#log, UI.L + 22, 156, 1162, FOOT - 166, 26, function(i, x, y, w)
    local l = log[#log + 1 - i]
    UI.text("Day " .. l.turn, x, y, 80, 16, col.label)
    UI.text(l.text, x + 90, y, w - 100, 16)
  end, { name = "news", gap = 2 })
end
local function draw_war(f)
  local F, col, w = W.freeplay, UI.colors, f.world
  UI.panel(UI.L, 142, 1200, FOOT - 142)
  local list = {}
  for _, id in ipairs(F.World.sorted(w.factions)) do
    if id ~= "free" and id ~= "pirates" and id ~= "inquisition" and id ~= "swarm" and (#F.map.of(w, id) > 0 or #F.map.parties(w, function(p) return p.kind == "army" and p.faction == id end) > 0) then list[#list + 1] = id end
  end
  local eaten = F.eaten(w)
  local text = f.turn < F.INVASION and "Nobody has heard of the swarm yet, and the Orks out there mostly fight each other."
    or eaten == 0 and "The Orks have landed. There are stories about something worse behind them." or ("The swarm has eaten %d %s."):format(eaten, eaten == 1 and "place" or "places")
  if f.war.shown and not w.places[f.war.shown].gone then text = text .. " It goes to " .. F.place_name(f, f.war.shown) .. " next." elseif f.turn >= F.INVASION then text = text .. " You don't know where it goes next. Whitewake listens for it, and people in bars talk." end
  -- Who is close to a war, for those who hear such things.
  local close = {}
  for _, t in ipairs(F.tempers(f)) do if #close < 2 then close[#close + 1] = X.upper(F.faction_name(f, t.a)) .. " and " .. F.faction_name(f, t.b) .. " may be at war soon." end end
  UI.paragraph(text .. " " .. table.concat(close, " "), UI.L + 22, 152, 1156, 16, nil, "left", 54)
  UI.list(#list, UI.L + 16, 208, 1172, FOOT - 218, 62, function(i, x, y, wide, h)
    local id = list[i]
    local rule = F.FACTIONS[id]
    UI.box(x, y, wide, h)
    if rule.army then UI.icon(rawget(_G, "wh_factions_" .. rule.army .. "_" .. rule.origin), x + 8, y + 8, 46, 46) end
    UI.text(X.upper(F.faction_name(f, id):gsub("^the government of ", "")), x + 66, y + 7, 240, 17)
    local places = #F.map.of(w, id)
    UI.text(places == 1 and "Holds 1 place" or ("Holds %d places"):format(places), x + 66, y + 32, 240, 15, col.label)
    local at_war = {}
    for _, e in ipairs(F.map.enemies(w, id)) do at_war[#at_war + 1] = F.faction_name(f, e):gsub("^the government of ", "") end
    UI.paragraph(#at_war > 0 and "At war with " .. table.concat(at_war, ", ") .. "." or "At peace with everybody.", x + 320, y + 9, 520, 15, #at_war > 0 and col.text or col.label, "left", 44)
    UI.text(X.thinks(f.opinion[id] or 0), x + wide - 310, y + 8, 140, 15, col.label)
    X.opinion(f.opinion[id] or 0, x + wide - 310, y + 36, 290)
  end, { name = "factions", gap = 5 })
end
local function draw_thinks(f, data)
  local F, col = W.freeplay, UI.colors
  local parts = { { "THOSE IN CHARGE", {} }, { "PLACES", {} } }
  for _, id in ipairs(F.World.sorted(F.LEADERS)) do if not f.war.gone[id] then table.insert(parts[1][2], { F.LEADERS[id][1], f.opinion[id] or 0 }) end end
  for _, p in ipairs(F.map.places(f.world, function(q) return q.owner and not q.hidden end)) do table.insert(parts[2][2], { F.place_name(f, p.id), F.opinion(f, p.id) }) end
  for i, part in ipairs(parts) do
    local x, w = UI.L + (i - 1) * 607, 593
    UI.panel(x, 142, w, FOOT - 142)
    UI.title(part[1], x + 20, 154, w - 40, 21)
    table.sort(part[2], function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    UI.list(#part[2], x + 20, 190, w - 36, FOOT - 200, 28, function(n, lx, ly, lw)
      UI.text(part[2][n][1], lx, ly, 240, 16)
      UI.text(X.thinks(part[2][n][2]), lx + 244, ly, 150, 15, col.label)
      X.opinion(part[2][n][2], lx + 400, ly + 6, lw - 410)
    end, { name = "thinks " .. i, gap = 1 })
  end
end
local DRAW = { draw_news, draw_war, draw_thinks }
X.page("freeplay_news", {
  enter = function(_, data) data.tab = data.tab or 1 end,
  key = function(key, data)
    local n = tonumber(key)
    if n and NEWS[n] then data.tab = n return true end
  end,
  draw = function(f, data, P)
    X.frame(f, "NEWS")
    UI.tabs(NEWS, data.tab, UI.L, 82, 900, function(i) data.tab = i end)
    DRAW[data.tab](f, data, P)
    UI.text(("You're known to %s, and %s."):format(f.fame < 40 and "hardly anybody" or f.fame < 150 and "some people" or f.fame < 400 and "most people" or "everybody", f.honour > 25 and "people say that you're honourable" or f.honour < -25 and "people say that you can't be trusted" or "nobody can say whether you can be trusted"), 146, 676, 900, 16, UI.colors.label)
  end,
})
