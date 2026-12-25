-- A place in Free Play: what it is and what only it has, its market, its bar, its paid work, and whoever is in charge.
local W = _G.MnB40k
local UI = W.ui
local X = require("mud_and_blood_40000/pages/freeplay_parts")
local floor, min, max = math.floor, math.min, math.max

local TOP = 142                           -- under the tabs
local TABS = { "THE PLACE", "MARKET", "THE BAR", "WORK", "IN CHARGE" }
local LEFT, LEFT_W, RIGHT, RIGHT_W = UI.L, 470, 526, UI.R - 526
local FOOT = X.BOTTOM - 4

local function rich_word(n) return n > 1.3 and "Very rich" or n > 1.08 and "Doing well" or n > 0.9 and "Getting by" or n > 0.65 and "Poor" or "Very poor" end
local function button(P, label, x, y, w, can, fn, tip, more) X.button(label, x, y, w, 36, can, function() P.act(fn) end, tip, more) end
-- Buttons under each other, each with a line that says what it does.
local function deed(P, e, x, y, w)
  UI.text(e.name, x, y + 2, w - 176, 17, e.can and UI.colors.text or UI.colors.dim)
  local tall = UI.height(e.text, w - 176, 15)
  UI.paragraph(e.text, x, y + 24, w - 176, 15, UI.colors.label)
  button(P, e.price and X.thrones(e.price):upper() or "DO IT", x + w - 164, y + 4, 164, e.can or e.why or "You can't do that now.", e.run, nil, { name = e.name, title = e.name })
  return y + max(48, tall + 30)
end
local function deeds(P, list, x, y, w, bottom, name)
  UI.list(#list, x, y, w, bottom - y, 68, function(i, lx, ly, lw) deed(P, list[i], lx, ly, lw) end, { name = name, gap = 6 })
end

-- The place itself. ------------------------------------------------------------------------------------------------------------
local function draw_place(f, data, P)
  local F, col, p = W.freeplay, UI.colors, f.world.places[f.here.place]
  UI.panel(LEFT, TOP, LEFT_W, FOOT - TOP)
  UI.color(col.dark) love.graphics.rectangle("fill", LEFT + 16, TOP + 14, 116, 116)
  UI.world(p.id, LEFT + 74, TOP + 72, 44)
  local x, w = LEFT + 146, LEFT_W - 164
  local function row(a, b, y) return UI.row(a, b, x, y, w, 16) + 1 end
  local y = row("Held by", p.owner and X.upper(F.faction_name(f, p.owner):gsub("^the ", "")) or "Nobody", TOP + 14)
  if p.owner then
    y = row("People", p.people >= 1 and ("%d thousand"):format(p.people) or "A few hundred", y)
    y = row("Soldiers", ("%d points"):format(p.troops), y)
    y = row("How it is", rich_word(p.rich), y)
    y = row("To them you're", X.thinks(F.opinion(f, p.id)):lower(), y)
  end
  y = UI.paragraph(F.place_text(p.id) or "You built this.", LEFT + 18, TOP + 144, LEFT_W - 36, 16, col.label, "left", p.people > 0 and 140 or 200) + 10
  local now = {}
  if p.siege then now[#now + 1] = "An army of " .. F.faction_name(f, p.siege.faction) .. " is all round it." end
  if p.hungry > 2 then now[#now + 1] = "People are starving here. Food sells for a lot, and whoever gives it away is remembered." end
  if f.war.shown == p.id then now[#now + 1] = "The swarm is coming here." end
  if F.refugees_here(f) > 0 then now[#now + 1] = "People are standing at the docks with everything they own, and want to leave." end
  if f.stash and p.id == "the_candle" then now[#now + 1] = "The monks still have your cargo." end
  if p.owner then now[#now + 1] = f.here.talk_of_town end
  -- What it makes and what it needs: where to buy, and where to sell.
  for _, k in ipairs({ { "makes", "They make: " }, { "eats", "They need: " } }) do
    local list = {}
    for _, g in ipairs(F.World.sorted(p[k[1]])) do list[#list + 1] = F.GOODS[g].name:lower() end
    if #list > 0 and p.people > 0 then y = UI.paragraph(k[2] .. table.concat(list, ", ") .. ".", LEFT + 18, y, LEFT_W - 36, 16) + 6 end
  end
  UI.paragraph(table.concat(now, " "), LEFT + 18, y + 4, LEFT_W - 36, 16, nil, "left", max(20, FOOT - y - 12))

  local list = F.services(f)
  for _, s in ipairs(list) do s.run = function() return F.use(f, s.id) end end
  local function add(name, text, can, run, price) table.insert(list, { name = name, text = text, can = can == true, why = can, run = run, price = price }) end
  if F.taken(f, p.id) then
    add("Break your people out without being seen", "Whoever of yours is locked up here comes out with you.", true, function() if not F.break_out(f, "sneak") then return false, "It didn't work." end end)
    add("Break your people out by force", "The guards won't like it, and neither will whoever pays them.", true, function() return F.break_out(f, "fight") end)
  end
  local n = F.refugees_here(f)
  if n > 0 then
    local room = min(n, floor(F.space(f) / 0.5))
    add("Take refugees on board", ("You have room for %d. They leave the ship at the next port, or at Pilgrim Anchorage, where they can get out of the three systems."):format(room), room > 0 or "There's no room in the hold.", function() F.take_guests(f, n) end)
    add("Take refugees who can pay", "Six Thrones a head. People will hear about it.", room > 0 or "There's no room in the hold.", function() F.take_guests(f, n, true) end)
  end
  if (f.flags.guests or 0) > 0 then add("Let your refugees go ashore", ("There are %d of them on board, and they eat what your crew eats."):format(f.flags.guests), true, function() F.land_guests(f) end) end
  if F.has_arena(f) then
    local again = (f.flags.arena or 0) <= f.turn or "The next fights are in " .. X.whole_days(f.flags.arena - f.turn) .. "."
    add("Fight in the arena yourself", "You win 140 Thrones and a name, or you're hurt for three days.", again == true and (F.you(f).state == "fit" or "You're hurt.") or again, function()
      if F.arena(f) then return true end
      return false, "You lost, and somebody carried you out."
    end)
    add("Bet 50 Thrones on somebody", "You double them a little less than half of the time.", again == true and (f.money >= 50 or "You don't have 50 Thrones.") or again, function() if not F.arena(f, 50) then return false, "He lost." end end)
  end
  if F.ship_rule(f).salvage and p.fought and f.turn - p.fought <= 10 then add("Take the wrecks here apart", "It takes a day, and gives metal and looted guns.", true, function() return F.salvage(f) end) end
  for _, s in ipairs(F.for_sale(f)) do
    local can = f.money >= s.price and "manager" or "You can't pay for it."
    add("For sale: " .. s.name, s.text, can == "manager" or can, function() data.buys = s.id end, s.price)
  end
  UI.panel(RIGHT, TOP, RIGHT_W, FOOT - TOP)
  UI.title("WHAT YOU CAN DO HERE", RIGHT + 18, TOP + 10, RIGHT_W - 36, 20)
  if #list == 0 then UI.text("There's nothing here that you couldn't do in any other port.", RIGHT + 18, TOP + 50, RIGHT_W - 36, 16, col.label) end
  deeds(P, list, RIGHT + 18, TOP + 48, RIGHT_W - 32, FOOT - 6, "deeds")
end

-- The market. ---------------------------------------------------------------------------------------------------------------------
-- How dear something is here, against what it usually costs.
local function dear(n) return n < 0.7 and "Very cheap" or n < 0.9 and "Cheap" or n <= 1.15 and "Usual" or n <= 1.6 and "Dear" or "Very dear" end
local function draw_market(f, data, P)
  local F, col = W.freeplay, UI.colors
  local here = f.here.place
  local place, goods = f.world.places[here], {}
  for _, g in ipairs(F.World.sorted(F.GOODS)) do
    if (place.stock[g] or 0) >= 1 or (f.ship.cargo[g] or 0) >= 0.5 then goods[#goods + 1] = g end
  end
  table.sort(goods, function(a, b) return F.GOODS[a].name < F.GOODS[b].name end)
  data.good = data.good and F.GOODS[data.good] and data.good or goods[1]
  local w = 770
  UI.panel(LEFT, TOP, w, FOOT - TOP)
  local at = { 150, 260, 366, 470, 580 }
  local x, y = LEFT + 14, TOP + 8
  for i, t in ipairs({ "", "Here", "In stock", "You have", "You paid", "It is" }) do if t ~= "" then UI.text(t, x + at[i - 1], y, 96, 15, col.label, "right") end end
  UI.list(#goods, x, y + 24, w - 24, FOOT - y - 32, 31, function(i, lx, ly, lw, lh, hot)
    local g = goods[i]
    local rule, stock, have = F.GOODS[g], floor(place.stock[g] or 0), f.ship.cargo[g] or 0
    local price = stock >= 1 and F.quote(f, g, 1) or F.quote(f, g, -1) or 0
    local share = F.map.price(f.world, here, g) / rule.price
    UI.box(lx, ly, lw, lh, g == data.good and "on" or hot and "hot" or nil)
    UI.text(rule.name, lx + 8, ly, 168, 16, rule.bad and col.bad or nil, "left", lh)
    UI.text(price, lx + at[1], ly, 96, 16, nil, "right", lh)
    UI.text(stock, lx + at[2], ly, 96, 16, stock < 1 and col.dim or nil, "right", lh)
    UI.text(have >= 0.5 and ("%.0f"):format(have) or "", lx + at[3], ly, 96, 16, nil, "right", lh)
    UI.text(have >= 0.5 and f.costs and f.costs[g] and ("%.0f"):format(f.costs[g]) or "", lx + at[4], ly, 96, 16, col.label, "right", lh)
    UI.text(dear(share), lx + at[5], ly, 110, 16, share > 1.15 and col.on or share < 0.9 and col.link or col.label, "right", lh)
  end, { name = "goods", gap = 2, run = function(i) data.good = goods[i] end })

  local rx = LEFT + w + 14
  local rw = UI.R - rx
  UI.panel(rx, TOP, rw, FOOT - TOP)
  x, y, w = rx + 18, TOP + 10, rw - 36
  local g = data.good
  if g then
    local rule, have, stock = F.GOODS[g], floor(f.ship.cargo[g] or 0), floor(place.stock[g] or 0)
    UI.title(rule.name, x, y, w, 21)
    local closed = place.siege and place.owner ~= "yours" and not f.here.ran and "Nobody sells anything while the place is surrounded."
    y = y + 34
    for r, n in ipairs({ 1, 5, 20 }) do
      local bx = x + (r - 1) * (w + 6) / 3
      local bw = (w + 6) / 3 - 6
      local k = min(n, stock, floor(F.space(f) / (rule.size or 1)))
      local cost = k >= 1 and F.quote(f, g, k)
      X.button("BUY " .. n, bx, y, bw, 34, closed or stock < 1 and "There's none left." or k < 1 and "Your hold is full." or cost and cost <= f.money or f.money < (F.quote(f, g, 1) or 0) and "You can't pay for it." or true, function() P.act(function() F.buy(f, g, n) end) end,
        cost and ("%d of them cost %d Thrones. Each one makes the next a little dearer."):format(k, cost), { title = rule.name })
      local s = min(n, have)
      local gain = s >= 1 and F.quote(f, g, -s)
      X.button("SELL " .. n, bx, y + 40, bw, 34, s >= 1 or "You have none.", function() P.act(function() F.sell(f, g, n) end) end, gain and ("%d of them bring %d Thrones."):format(s, gain), { title = rule.name })
    end
    y = y + 82
    X.button("SELL ALL", x, y, w / 2 - 3, 32, have >= 1 or "You have none.", function() P.act(function() F.sell(f, g, have) end) end, have >= 1 and ("They bring %d Thrones."):format(F.quote(f, g, -have) or 0) or nil)
    X.button("GIVE 5 AWAY", x + w / 2 + 3, y, w / 2 - 3, 32, have >= 1 or "You have none.", function() P.act(function() F.give(f, g, min(5, have)) end) end, "People here remember it, above all when they need it.")
    y = y + 40
    if rule.bad then y = UI.paragraph("Patrols and customs take this from you when they find it.", x, y, w, 15, col.bad) + 4 end
    -- What it costs elsewhere, as far as you have been there.
    local rows = {}
    for _, p in ipairs(F.map.places(f.world, function(q) return q.owner and q.id ~= here and (f.seen[q.id] or f.flags.all_prices or F.has_room(f, "vox_room")) and (q.stock[g] or q.eats[g]) end)) do
      rows[#rows + 1] = { p.id, F.map.price(f.world, p.id, g) }
    end
    table.sort(rows, function(a, b) return a[2] > b[2] end)
    y = X.heading("ELSEWHERE", x, y + 2, w)
    if #rows == 0 then UI.paragraph("You'll know the prices of other ports once you've been there.", x, y, w, 15, col.label, "left", 40) end
    for i = 1, min(5, #rows) do if y < FOOT - 172 then y = UI.row(F.place_name(f, rows[i][1]), ("%.0f"):format(rows[i][2]), x, y, w, 15) + 1 end end
  end
  y = FOOT - 148
  UI.text(("Your hold: %.0f of %.0f"):format(F.cargo(f), F.capacity(f)), x, y, w, 15, col.label)
  UI.bar(x, y + 20, w, 9, F.cargo(f) / F.capacity(f))
  local best = F.bargain(f)
  X.button("FOOD AND FUEL FOR 14 DAYS", x, y + 38, w, 32, true, function() P.act(function() F.restock(f, 14) end) end, "Fills the tank, and buys what your crew eats in two weeks.")
  X.button("HAGGLE", x, y + 74, w, 32, not f.here.deal or "You've done that here.", function() P.act(function() if not F.haggle(f) then return false, "They've had enough of you. Everything costs a little more now." end end) end, "It can make everything here a little cheaper for you, or a little dearer.")
  if best then
    if UI.button("WHAT WOULD PAY?", x, y + 110, w, 32, { run = function() P.said = { { text = ("%s sells well on %s. As much as you can carry and pay for would earn you about %d Thrones."):format(F.GOODS[best.good].name, F.place_name(f, best.place), best.gain) } } data.good = best.good end }) then
      UI.tip("Ask a trader", "He tells you what would earn the most from here, for free, because he's going the other way.")
    end
  end
end

-- The bar. ----------------------------------------------------------------------------------------------------------------------
local function draw_bar(f, data, P)
  local F, col, here = W.freeplay, UI.colors, f.here
  UI.panel(LEFT, TOP, LEFT_W, FOOT - TOP)
  local x, w, y = LEFT + 18, LEFT_W - 36, TOP + 10
  UI.title("THE BAR", x, y, w, 20)
  if not here.bar then UI.paragraph("There's no bar here, or it's shut.", x, y + 34, w, 16, col.label)
  else
    here.scene = here.scene or F.bar_says(f)
    y = UI.paragraph(here.scene, x, y + 34, w, 16, col.label, "left", 60) + 10
    local id = here.bar[1]
    if id then
      local k = F.COMPANIONS[id]
      UI.box(x - 6, y, w + 12, 150)
      UI.portrait(W.units[k.unit], x + 4, y + 10, 84, 84, "cadian")
      UI.title(k.name, x + 98, y + 6, w - 106, 19, col.on)
      UI.paragraph(F.COMPANION_LOOKS[id], x + 98, y + 32, w - 106, 15, nil, "left", 74)
      local price = F.companion_price(id)
      local does = {}
      for _, job in ipairs(F.World.sorted(k.does)) do does[#does + 1] = X.words(job):lower() end
      UI.text(#does > 0 and "Useful as: " .. table.concat(does, ", ") or "", x + 4, y + 108, w - 190, 15, col.label, "left", 34)
      button(P, ("TAKE ON, %d"):format(price), x + w - 176, y + 108, 176, f.money >= price and (F.sleepers(f) < F.bunks(f) or "There's no bunk left on your ship.") or "You don't have so much money.", function() return F.take_on(f, id) end, "He joins your crew for good, and wants this much in advance.", { name = "take on" })
      y = y + 162
    else y = UI.paragraph("Nobody here is looking for a ship tonight.", x, y, w, 16) + 12 end
    button(P, "BUY A ROUND, 25", x, y, w / 2 - 4, f.money >= 25 or "You don't have 25 Thrones.", function() if not F.ask(f) then return false, "Nobody has anything to tell." end end, "Somebody tells you something that's true: a price, a hiding place, an army on its way.", { name = "round" })
    local again = not (f.flags.speech and f.flags.speech > f.turn)
    X.button("SAY A FEW WORDS", x + w / 2 + 4, y, w / 2 - 4, 36, again or "They've heard enough speeches for a while.", function() data.speech = not data.speech end, "A speech to your own people and to those who might join.")
    y = y + 44
    if data.speech and again then
      for _, s in ipairs({ { "This war will be over soon.", "soon", "Your crew likes to hear it. Somebody may not." }, { "It's an easy life on my ship.", "easy", "More people want to join for twenty days. Those you have know better." }, { "It's hard, and I can't promise anything.", "true", "Your crew thinks a little better of you." } }) do
        X.button(s[1], x, y, w, 32, true, function() data.speech = nil P.act(function() return F.speech(f, s[2]) end) end, s[3])
        y = y + 36
      end
    elseif y + 36 < FOOT then
      local most = F.reward(f, "nibs") and 3000 or 600 + f.fame * 3
      button(P, "BORROW 200", x, y, w / 2 - 4, (f.debt or 0) + 200 <= most or "Nobody lends you any more.", function() return F.borrow(f, 200) end, ("You owe %d Thrones. It's a tenth more every month."):format(f.debt or 0))
      button(P, "PAY 200 BACK", x + w / 2 + 4, y, w / 2 - 4, f.debt and (f.money > 0 or "You have no money.") or "You owe nobody anything.", function() return F.repay(f, 200) end)
    end
  end

  UI.panel(RIGHT, TOP, RIGHT_W, FOOT - TOP)
  x, w, y = RIGHT + 18, RIGHT_W - 36, TOP + 10
  UI.title("WHO WOULD JOIN YOU", x, y, w - 250, 20)
  UI.text(("Bunks: %d of %d.  You can lead %d."):format(F.sleepers(f), F.bunks(f), F.can_lead(f)), x + w - 300, y + 3, 300, 15, F.sleepers(f) >= F.bunks(f) and col.bad or col.label, "right")
  local list = {}
  for i, r in ipairs(here.recruits) do if r.n > 0 then list[#list + 1] = { r, i } end end
  if #list == 0 then UI.paragraph(F.opinion(f, here.place) < -10 and "Nobody here wants to work for you. They'd have to like you better." or "Nobody is left who'd come with you. In a few days there will be others.", x, y + 40, w, 16, col.label) end
  UI.list(#list, x - 6, y + 36, w + 14, FOOT - y - 46, 74, function(i, lx, ly, lw, lh)
    local r, index = list[i][1], list[i][2]
    local unit = W.units[r.unit]
    UI.box(lx, ly, lw, lh)
    UI.portrait(unit, lx + 6, ly + 6, 62, 62, P.origin(f, unit))
    UI.text(unit.name, lx + 78, ly + 6, 330, 17)
    UI.text(("%d of them, rank %d, %d Thrones"):format(r.n, r.rank, r.price), lx + 78, ly + 28, 330, 15, col.label)
    if r.merc then UI.text("For hire, and wants higher wages", lx + 78, ly + 48, 330, 15, col.label) end
    -- Those there's no bunk for are hired all the same, and wait here.
    local full = F.sleepers(f) >= F.bunks(f)
    for k, b in ipairs({ { "HIRE 1", 1, "You can't pay them." }, { "HIRE 5", 5, "You can't pay five of them." }, { "ALL", r.n, "You can't pay all of them." } }) do
      button(P, b[1], lx + lw - 358 + k * 88, ly + 19, 82, r.n < b[2] and "There aren't five of them." or f.money >= b[2] * r.price or b[3], function()
        if full then return F.hire_later(f, index, b[2]) end
        return F.hire(f, index, b[2])
      end, full and "Your bunks are full. They're paid from today, and wait here until you come with a bunk for them." or unit.text, { title = unit.name })
    end
  end, { name = "recruits", gap = 6 })
end

-- Paid work. ----------------------------------------------------------------------------------------------------------------------
local function draw_work(f, data, P)
  local F, col = W.freeplay, UI.colors
  UI.panel(LEFT, TOP, 1200, FOOT - TOP)
  local jobs = f.here.jobs or {}
  if #jobs == 0 then UI.paragraph("Nobody here pays for anything at the moment. Work comes from what has gone wrong somewhere, so come back in a few days.", LEFT + 20, TOP + 16, 1160, 17, col.label) end
  UI.list(#jobs, LEFT + 14, TOP + 12, 1176, FOOT - TOP - 60, 124, function(i, x, y, w, h)
    local j = jobs[i]
    local t = F.job_text(f, j)
    UI.box(x, y, w, h)
    UI.title(t.name, x + 16, y + 6, 700, 19)
    UI.paragraph(t.why, x + 16, y + 36, 700, 16, col.label, "left", 42)
    local days = f.world.places[j.to] and not j.hidden and F.map.days(f.world, F.party(f), f.world.places[j.to])
    UI.text((j.hidden and "Nobody knows where he is" or X.upper(t.to) .. (days and days > 0 and ", " .. X.days(days) .. " from here" or ", where you are")) .. (t.back and ". You're paid back here" or "") .. ".", x + 16, y + 82, 700, 15, not j.hidden and F.kept_out(f, j.to) and col.bad or nil)
    if not j.hidden and F.kept_out(f, j.to) then UI.text(F.kept_out(f, j.to), x + 16, y + 101, 700, 15, col.bad) end
    local rx, rw = x + 740, 250
    UI.row("Pay", X.thrones(t.pay), rx, y + 10, rw, 16)
    UI.row("In advance", X.thrones(t.advance), rx, y + 32, rw, 16)
    UI.row("Time", X.whole_days(t.left), rx, y + 54, rw, 16)
    UI.row("Room in the hold", (j.size or 0) > 0 and tostring(j.size) or "None", rx, y + 76, rw, 16)
    button(P, "TAKE IT", x + w - 160, y + 44, 146, #f.jobs < 6 and ((j.size or 0) <= F.space(f) or "There's no room for it in the hold.") or "You have enough to do.", function() return F.take_job(f, i) end,
      (#t.ways == 1 and "One way to do it: " or "Ways to do it: ") .. table.concat((function() local out = {} for k, way in ipairs(t.ways) do out[k] = way.text end return out end)(), " "), { title = t.name })
  end, { name = "work", gap = 8 })
  UI.button("YOUR JOBS", UI.R - 200, FOOT - 44, 186, 36, { run = function() X.open("freeplay_jobs") end })
  UI.text(("You have %d. If a job goes wrong, you give the advance back and pay a little more."):format(#f.jobs), LEFT + 20, FOOT - 36, 900, 15, col.label)
end

-- Whoever is in charge. -------------------------------------------------------------------------------------------------------------
local KINDS = { decent = "Likes people who keep their word.", ruthless = "Respects people who don't care what others think.", greedy = "Likes money.", proud = "Likes people whom everybody knows." }
local DEBATES = { land = "Who gets %s?", campaign = "Who leads the next campaign?", peace = "Should there be peace?" }
local function draw_charge(f, data, P)
  local F, col, here = W.freeplay, UI.colors, f.here
  local place = f.world.places[here.place]
  local id = F.ruler(f, here.place)
  UI.panel(LEFT, TOP, LEFT_W, FOOT - TOP)
  local x, w, y = LEFT + 18, LEFT_W - 36, TOP + 12
  if f.holds[here.place] and not id or place.owner == "yours" then
    UI.title("THIS PLACE IS YOURS", x, y, w, 21, col.on)
    y = y + 40
  elseif id then
    local l = F.LEADERS[id]
    UI.title(l[1], x, y, w, 21)
    UI.text(X.upper(F.faction_name(f, place.owner):gsub("^the ", "")) .. (F.head(f, place.owner) == id and ", and in charge of all of it" or ""), x, y + 30, w, 15, col.label)
    UI.paragraph(KINDS[l[4]], x, y + 50, w, 15, col.label)
    UI.text("To him: " .. X.thinks(f.opinion[id] or 0):lower(), x, y + 74, 200, 16, col.on)
    X.opinion(f.opinion[id] or 0, x + 210, y + 80, w - 210)
    here.words = here.words or F.leader_says(f, id)
    local tall = UI.height(here.words, w - 36, 17) + 28
    UI.sheet(x, y + 104, w, tall)
    UI.paragraph(here.words, x + 18, y + 118, w - 36, 17, col.ink)
    y = y + 116 + tall
    local friend, grudge = F.LEADERS[l.friend or ""], F.LEADERS[l.grudge or ""]
    if y < FOOT - 44 then UI.paragraph((friend and "A friend of " .. friend[1] .. ". " or "") .. (grudge and "Can't stand " .. grudge[1] .. "." or ""), x, y, w, 15, col.label, "left", 40) end
  else UI.paragraph("Nobody is in charge here.", x, y, w, 17, col.label) end

  local list = {}
  local function add(name, text, can, run, price) list[#list + 1] = { name = name, text = text, can = can == true, why = can, run = run, price = price } end
  local pay = F.contract_offer(f)
  if pay then add("Sign a contract", ("Sixty days for %d Thrones a week. You fight in their war, and whoever you fought against forgives you when it's over."):format(pay), true, function() return F.sign(f) end) end
  if id and id == F.head(f, place.owner) and place.owner ~= "free" and not f.oath and not f.realm then
    local far = max(f.opinion[place.owner] or 0, f.opinion[id] or 0)
    add("Swear loyalty", "You get land and are called to every war, and leaving costs you more than money.", far >= 45 and f.fame >= 90 or f.fame < 90 and "Not enough people have heard of you." or "They'd have to like you better first.", function() return F.swear(f) end)
  end
  if f.oath and place.owner == f.oath.faction then add("Break your oath", "Everybody here will hate you for it, and what they gave you is gone.", true, function() return F.leave_oath(f) end) end
  if f.contract and place.owner == f.contract.faction then add("End your contract early", "They paid for sixty days, and they'll tell others.", true, function() return F.quit_contract(f) end) end
  if f.debate then
    local d = f.debate
    local about = DEBATES[d.about]:format(d.place and F.place_name(f, d.place) or "")
    for _, who in ipairs({ "one", "two" }) do
      add("Speak for " .. F.leader_name(d[who]), about .. (d.about == "peace" and (who == "one" and " He wants it." or " He doesn't.") or "") .. " Whoever loses will hold it against you.", true, function()
        local _, won = F.speak_for(f, who)
        if not won then return false, "The others weren't convinced." end
      end)
    end
    if d.about ~= "peace" then add("Speak for yourself", about .. " Neither of the two will like it.", true, function() local _, won = F.speak_for(f, "me") if not won then return false, "They laughed, and picked somebody else." end end) end
  end
  if id and (f.oath or f.realm) and place.owner ~= (f.oath and f.oath.faction or "yours") and id ~= F.head(f, place.owner) then
    add("Ask him to change sides", "He brings the place with him. If he says no, he may tell others that you asked.", true, function() return F.persuade(f) end)
  end
  if id then add("Ask for a claim", here.place == "tollivers_knot" and "The referee writes down that you may rule something. It costs 800 Thrones." or "A paper that says you may rule something. Others take you more seriously with it.", (here.place ~= "tollivers_knot" or f.money >= 800) or "You don't have 800 Thrones.",
    function() if not F.ask_claim(f) then return false, "Not for you, and not today." end end) end
  if id and F.LEADERS[id][2] == place.owner and not f.backs and id ~= F.head(f, place.owner) and place.owner ~= "free" and F.head(f, place.owner) then
    add("Tell him that he should be in charge", "You help him get there: three victories over his own faction, or one of its places.", (f.opinion[id] or 0) >= 30 or "He doesn't know you well enough to say yes.", function() return F.back(f, id) end)
  end
  if f.backs and place.owner == f.backs.faction then add("Rise for " .. F.leader_name(f.backs.leader), ("%d of 3 victories so far. You fight the garrison here."):format(f.backs.wins), (f.war.rose or 0) <= f.turn or "Not again so soon.", function() return F.rise(f) end) end
  if place.siege and not (f.siege and f.siege.place == here.place) then
    add("Help the defenders", "You fight the army outside, and people here will remember it.", true, function() return F.join_siege(f, "defend") end)
    add("Help the army outside", "You storm the place with them.", true, function() return F.join_siege(f, "attack") end)
  elseif f.siege and f.siege.place == here.place then
    add("Storm it", ("The garrison has %d points. After a few days without food there are fewer who shoot back."):format(place.troops), true, function() return F.storm(f) end)
    add("Go away", "You lift the siege.", true, function() F.end_siege(f) end)
  elseif place.owner and place.owner ~= "yours" and not f.holds[here.place] and place.owner ~= "free" then
    add("Surround this place", "It's war with whoever holds it. Nobody gets in or out, and you can storm it when you like.", true, function()
      if not F.besiege(f) then return false, "You can't do that here." end
    end)
  end
  if f.holds[here.place] then
    local h = f.holds[here.place]
    for _, what in ipairs({ "barracks", "walls", "market", "farm" }) do
      local r = F.WORKS[what]
      local done = what == "barracks" and h.barracks >= 3 or what ~= "barracks" and h[what]
      if not done then add("Build: " .. r[1], r[3], f.money >= r[2] or "You can't pay for it.", function() return F.build_works(f, here.place, what) end, r[2]) end
    end
    local n, room = F.garrison(f, here.place), F.garrison_room(f, here.place)
    add("Leave five people here", ("%d of %d guard this place. They cost half of their wages here."):format(n, room), n < room and #F.fit(f) > 5 or n >= room and "There's no room for more." or "You don't have enough people.", function()
      local ids = {}
      local crew = F.fit(f)
      for i = #crew, 1, -1 do if #ids < 5 and not crew[i].you and not crew[i].companion then ids[#ids + 1] = crew[i].id end end
      return F.guard_place(f, ids)
    end)
    if n > 0 then add("Take five of them with you", "As long as there are bunks.", F.sleepers(f) < F.bunks(f) or "There's no bunk left on your ship.", function() F.fetch_garrison(f, 5) end) end
    if not f.realm and not f.oath then add("Declare your own faction", ("You're nobody's any more. Your claim to it is worth %d of 100, and the lower it is, the fewer take you seriously."):format(F.right_to_rule(f)), true, function() return F.declare(f, f.ship.name .. "'s people") end) end
  end
  UI.panel(RIGHT, TOP, RIGHT_W, FOOT - TOP)
  UI.title("WHAT YOU CAN SAY AND DO", RIGHT + 18, TOP + 10, RIGHT_W - 36, 20)
  if #list == 0 then UI.text("There's nothing to settle here.", RIGHT + 18, TOP + 50, RIGHT_W - 36, 16, col.label) end
  deeds(P, list, RIGHT + 18, TOP + 48, RIGHT_W - 32, FOOT - 6, "deeds")
end

-- Somebody to run a business. ---------------------------------------------------------------------------------------------------------
local function draw_manager(f, data, P)
  local F = W.freeplay
  local list = F.crew(f, function(p) return not p.you and p.state == "fit" end)
  UI.panel(LEFT, TOP, 1200, FOOT - TOP)
  UI.title("WHO STAYS AND RUNS IT?", LEFT + 20, TOP + 12, 900, 21)
  UI.text("He leaves your crew for as long as you own it. A companion who is good with money earns you more.", LEFT + 20, TOP + 44, 900, 16, UI.colors.label)
  UI.button("NOBODY", UI.R - 180, TOP + 12, 160, 36, { run = function() data.buys = nil end })
  UI.grid(#list, LEFT + 16, TOP + 76, 1170, FOOT - TOP - 86, 380, 70, function(i, x, y, w, h, hot)
    X.person(f, list[i], x, y, w, h, hot and "hot" or nil)
  end, { name = "managers", run = function(i)
    local what = data.buys
    data.buys = nil
    P.act(function() return F.buy_business(f, what, list[i].id) end)
  end })
end

-- Nobody lets you in. ----------------------------------------------------------------------------------------------------------------
local function draw_out(f, data, P)
  local F, col, here = W.freeplay, UI.colors, f.here
  local place = f.world.places[here.place]
  UI.sheet(240, 110, 800, 110)
  UI.paragraph(here.out .. " You can lie here with your ship, and that's all.", 274, 130, 732, 19, col.ink, "left", 76)
  local list = {}
  local function add(name, text, can, run) list[#list + 1] = { name = name, text = text, can = can == true, why = can, run = run } end
  add("Get in without being seen", "It goes well more often with a good scout and a small crew. If they catch you, it costs money, or more than that.", here.tried ~= f.turn or "You've tried today. Wait a day.", function()
    if not F.sneak(f) then return false, f.captive and "" or "It didn't work." end
  end)
  if F.taken(f, here.place) then
    add("Break your people out by force", "Whoever of yours is locked up here comes out with you.", true, function() return F.break_out(f, "fight") end)
  end
  if f.siege and f.siege.place == here.place then
    add("Storm it", ("The garrison has %d points."):format(place.troops), true, function() return F.storm(f) end)
    add("Go away", "You lift the siege.", true, function() F.end_siege(f) end)
  elseif place.owner and place.owner ~= "free" and not place.siege then
    add("Surround this place", "It's war with whoever holds it.", true, function() if not F.besiege(f) then return false, "You can't do that here." end end)
  end
  UI.panel(240, 236, 800, FOOT - 236)
  deeds(P, list, 264, 254, 756, FOOT - 10, "deeds")
end

local DRAW = { draw_place, draw_market, draw_bar, draw_work, draw_charge }
X.page("freeplay_place", {
  enter = function(f, data)
    data.tab = data.tab or 1
    if f.here and not f.here.talk_of_town and f.here.place then f.here.talk_of_town = W.freeplay.war_word(f) end
  end,
  key = function(key, data)
    local n = tonumber(key)
    if n and TABS[n] then data.tab = n return true end
  end,
  draw = function(f, data, P)
    local F = W.freeplay
    if not f.here then return UI.back() end
    X.frame(f, F.place_name(f, f.here.place):upper())
    local owned = f.world.places[f.here.place].owner
    if f.here.out then draw_out(f, data, P)
    elseif data.buys then draw_manager(f, data, P)
    else
      if owned then UI.tabs(TABS, data.tab, UI.L, 82, 1100, function(i) data.tab = i data.speech, P.said = nil, nil end) else data.tab = 1 end
      DRAW[data.tab](f, data, P)
    end
    X.said()
    UI.button("YOUR CREW", 146, 668, 150, 40, { run = function() X.open("freeplay_crew") end })
    UI.button(F.at_yard(f) and "THE SHIPYARD" or "YOUR SHIP", 303, 668, 190, 40, { state = F.at_yard(f) and "on" or nil, run = function() X.open("freeplay_ship") end })
    UI.button("YOUR JOBS", 500, 668, 150, 40, { name = "jobs", run = function() X.open("freeplay_jobs") end })
    UI.button("TO THE MAP", UI.R - 200, 666, 200, 46, { state = "main", run = UI.back })
  end,
})
