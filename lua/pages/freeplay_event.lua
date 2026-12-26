-- What needs an answer in Free Play: something that happens on the way, a battle with the muster of your crew before it, what came
-- of it, and a cell.
local W = _G.MnB40k
local UI = W.ui
local X = require("mud_and_blood_40000/pages/freeplay_parts")

--- Lines of news with the money at their end.
local function draw_lines(list, x, y, w, h)
  UI.list(#list, x, y, w, h, 46, function(i, lx, ly, lw)
    local l = list[i]
    if l.money then
      UI.text(l.text, lx, ly, lw - 150, 17)
      UI.text(("%+d Thrones"):format(l.money), lx + lw - 150, ly, 146, 17, l.money < 0 and UI.colors.bad or UI.colors.on, "right")
    else UI.paragraph(l.text, lx, ly, lw - 8, 17, nil, "left", 44) end
  end, { name = "lines" })
end

-- An event. The page stays until what came of it has been read. --------------------------------------------------------------
X.page("freeplay_event", {
  back = function(data)
    if data.lines then X.play().leave_page() X.play().next() end
    return true
  end,
  draw = function(f, data, P)
    local F, col = W.freeplay, UI.colors
    local e = data.event or F.event(f)
    if not e then P.leave_page() return P.next() end
    data.event = e
    X.frame(f, data.lines and "WHAT CAME OF IT" or "SOMETHING HAS HAPPENED")
    local x, w = 180, 920
    UI.sheet(x, 92, w, 150)
    UI.paragraph(e.text, x + 34, 110, w - 68, 20, col.ink, "left", 116)
    if data.lines then
      UI.panel(x, 256, w, UI.BOTTOM - 256)
      UI.title(data.said, x + 26, 268, w - 52, 21, col.on)
      draw_lines(data.lines, x + 26, 312, w - 52, UI.BOTTOM - 324)
      UI.button("CONTINUE", UI.R - 240, 666, 240, 46, { state = "main", run = UI.back })
      return
    end
    local n = #e.answers
    local tall = math.min(116, math.floor((UI.BOTTOM - 256 - (n - 1) * 8) / n))
    for i, a in ipairs(e.answers) do
      local y = 256 + (i - 1) * (tall + 8)
      local hot = UI.hit(x, y, w, tall, { name = "answer " .. i, run = a.can and function()
        P.take()
        if not F.answer(f, i) then return end
        data.lines, data.said = P.take(), a.text
        P.save()
        -- What only leads to a battle or a cell needs no page between.
        if #data.lines == 0 then P.leave_page() P.next() end
      end or nil })
      UI.panel(x, y, w, tall, not a.can and "off" or hot and "hot" or nil)
      UI.title(a.text, x + 26, y + 6, w - 52, 20, not a.can and col.dim or hot and col.on or nil)
      local says = a.can and a.says or a.why
      if says and tall > 58 then UI.paragraph(says, x + 26, y + 38, w - 52, 16, a.can and col.label or col.dim, "left", tall - 44) elseif says and hot then UI.tip(a.text, says) end
    end
  end,
})

-- A battle: what it is about, who waits, and who of yours goes in first. ------------------------------------------------------
local SHARES = { morale = "morale", damage = "damage", monster_damage = "damage to monsters" }
local function mod_text(m)
  return SHARES[m.id] and ("%s (%+d%% %s)"):format(m.text, math.floor((m.n - 1) * 100 + .5), SHARES[m.id]) or m.text
end
X.page("freeplay_battle", {
  back = function() return true end,
  enter = function(f, data, P)
    if not f.battle then return end
    P.conditions(f)
    local spec = W.freeplay.spec(f)
    data.mods, data.size, data.first = spec.data.mods, spec.size, P.first(f)
    data.people = P.can_come(f)
    table.sort(data.people, function(a, b)
      if a.you ~= b.you then return a.you == true end
      if (a.companion ~= nil) ~= (b.companion ~= nil) then return a.companion ~= nil end
      if a.unit ~= b.unit then return a.unit < b.unit end
      return a.id < b.id
    end)
  end,
  draw = function(f, data, P)
    local F, col, b = W.freeplay, UI.colors, f.battle
    if not b then P.leave_page() return P.next() end
    X.frame(f, W.data("battles")[b.type].name:upper())
    local x, w, y = UI.L, 384, 84
    UI.sheet(x, y, w, 132)
    local ty = UI.paragraph(b.why, x + 18, y + 12, w - 36, 17, col.ink, "left", math.min(62, 108 - UI.height(W.data("battles")[b.type].text, w - 36, 15))) + 4
    UI.paragraph(W.data("battles")[b.type].text, x + 18, ty, w - 36, 15, col.ink, "left", y + 124 - ty)
    UI.panel(x, 222, w, 66)
    UI.map_sketch(b.map, x + 10, 227, w - 20, 34)
    UI.text(W.data("maps")[b.map].name .. (b.place and ", " .. F.place_name(f, b.place) or ", between the stars"), x + 14, 266, w - 28, 15, col.label, "center")
    y = 292
    for _, id in ipairs(b.conditions or {}) do
      UI.panel(x, y, w, 113)
      local row = W.data("conditions")[id]
      if UI.hit(x, y, w, 112, { name = "condition " .. id }) then UI.tip(row.title, row.text) end
      local picture = rawget(_G, "wh_conditions_" .. row.tag)
      if picture then UI.icon(picture, x + 14, y + 5, 26, 26) end
      UI.title(row.title, x + (picture and 48 or 16), y + 4, w - 64, 17)
      UI.paragraph(row.text, x + 16, y + 27, w - 28, 15, col.label, "left", 85)
      y = y + 116
    end

    x, w = 438, 474
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    local n, all = 0, #data.people
    for _, p in ipairs(data.people) do if data.first[p.id] then n = n + 1 end end
    UI.title("WHO GOES IN FIRST", x + 18, 94, w - 36, 21)
    UI.paragraph(("%d of %d. The others come from the second minute on, when there's room. Whoever dies stays dead."):format(n, all), x + 18, 124, w - 36, 15, col.label, "left", 38)
    UI.button("EVERYBODY", x + 18, 166, 140, 32, { run = function() for _, p in ipairs(data.people) do if p.state == "fit" then data.first[p.id] = true end end end })
    UI.button("ONLY YOU", x + 166, 166, 140, 32, { run = function() data.first = {} for _, p in ipairs(data.people) do if p.you then data.first[p.id] = true end end end })
    UI.button("BEST 20", x + 314, 166, 142, 32, { name = "best", run = function()
      local list = { unpack(data.people) }
      table.sort(list, function(p, q) if p.rank ~= q.rank then return p.rank > q.rank end return p.id < q.id end)
      data.first = {}
      for i = 1, math.min(20, #list) do if list[i].state == "fit" then data.first[list[i].id] = true end end
    end })
    UI.list(all, x + 12, 208, w - 24, UI.BOTTOM - 218, 56, function(i, lx, ly, lw, lh, hot)
      local p = data.people[i]
      local on = data.first[p.id]
      X.person(f, p, lx, ly, lw, lh, on and "on" or hot and "hot" or nil)
      UI.text(on and "First" or p.state == "wounded" and "Wounded" or "Later", lx + lw - 96, ly, 84, 16, on and col.on or col.label, "right", lh)
    end, { name = "people", run = function(i) local id = data.people[i].id data.first[id] = not data.first[id] or nil end })

    x, w = 926, UI.R - 926
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    local rule = F.FACTIONS[b.faction]
    UI.icon(rawget(_G, "wh_factions_" .. b.army .. "_" .. b.origin), x + 18, 98, 48, 48)
    UI.title(rule.name, x + 76, 96, w - 92, 21)
    UI.text(W.armies[b.army].name, x + 76, 124, w - 92, 15, col.label)
    y = 158
    y = UI.row("They have", b.points .. " points", x + 18, y, w - 36, 16) + 2
    y = UI.row("You have", ("%d points"):format(F.points(f) + F.fleet_points(f)), x + 18, y, w - 36, 16) + 2
    y = UI.row("Ammunition", ("%.0f, it takes %.0f"):format(f.ship.cargo.ammunition or 0, math.ceil(all / 9)), x + 18, y, w - 36, 16) + 10
    y = X.heading("WHAT ELSE COUNTS", x + 18, y, w - 36)
    if #data.mods == 0 then y = UI.paragraph("Nothing about your ship or your crew changes this battle.", x + 18, y, w - 36, 16, col.label) end
    for _, m in ipairs(data.mods) do if y < 400 then y = UI.paragraph(mod_text(m) .. ".", x + 18, y, w - 36, 16, m.side == "axis" and col.label or nil) + 3 end end
    y = X.heading("SUPPORT", x + 18, math.max(y + 8, 410), w - 36)
    UI.hand(P.army(f), x + 18, y, w - 36)
    local there = P.playable(f)
    local easy = F.easy(f) or not there
    X.button("LEAVE IT TO THEM", x + 18, 548, w - 36, 40, easy or "They aren't so much stronger than the enemy that they'd manage it without you.", function() P.auto() end,
      "Your crew fights without you. They win more often than not, and more of them get hurt that way than with you there.")
    UI.text("You stay on the ship.", x + 18, 594, w - 36, 15, col.label, "center")

    if not there and all > 0 then
      UI.paragraph(P.failed == f.battle.no and "This battle couldn't be started. It can only be settled without you." or "The creatures of the swarm are drawn and moved by the mod Modular Creatures, and it isn't there. This battle can only be settled without you.", 146, 666, 1090, 16, col.bad, "left", 44)
    elseif all == 0 then
      UI.text("Nobody on board can stand up. You can only give in.", 146, 676, 700, 17, col.bad)
      UI.button("GIVE IN", UI.R - 240, 666, 240, 46, { state = "danger", run = P.give_in })
    else
      UI.button("FIGHT", UI.R - 240, 666, 240, 46, { state = n > 0 and "main" or "off", run = function() P.fight(data.first, W.records.hand(P.army(f))) end })
      if n == 0 then UI.text("Somebody has to go in first.", 700, 676, 280, 16, col.bad, "right") end
    end
  end,
})

-- What came of a battle. ----------------------------------------------------------------------------------------------------
local TITLES = { win = "YOU WON", loss = "YOU LOST", withdraw = "YOU GOT AWAY" }
X.page("freeplay_after", {
  back = function() X.play().go_on() return true end,
  draw = function(f, data, P)
    local a = P.after()
    if not a then P.leave_page() return P.next() end
    X.frame(f, TITLES[a.outcome] or "WHAT CAME OF IT")
    UI.sheet(180, 92, 920, 84)
    UI.paragraph(a.why or "", 214, 108, 852, 19, UI.colors.ink, "left", 54)
    UI.panel(180, 190, 920, UI.BOTTOM - 190)
    if #a.lines == 0 then UI.text("Nothing else has changed.", 206, 212, 860, 17, UI.colors.label) end
    draw_lines(a.lines, 206, 208, 868, UI.BOTTOM - 220)
    UI.button("CONTINUE", UI.R - 240, 666, 240, 46, { state = "main", run = P.go_on })
  end,
})

-- A cell. ---------------------------------------------------------------------------------------------------------------------
X.page("freeplay_captive", {
  back = function() X.play().save() UI.out() return true end,
  draw = function(f, data, P)
    local F, col, c = W.freeplay, UI.colors, f.captive
    if not c then P.leave_page() return P.next(true) end
    X.frame(f, "YOU'RE A PRISONER")
    UI.sheet(280, 100, 720, 150)
    UI.paragraph(("You're locked up on %s, by %s. Your ship lies in the port, and your crew waits on board and eats your food. In %s they need the cell for somebody else."):format(
      F.place_name(f, c.place), F.faction_name(f, c.by), X.whole_days(math.max(1, c.since + 45 - f.turn))), 314, 118, 652, 18, col.ink, "left", 116)
    local y, x, w = 270, 340, 600
    local function choice(label, can, run, text)
      X.button(label, x, y, w, 46, can, function()
        P.act(run)
      end)
      UI.paragraph(text, x + 10, y + 50, w - 20, 16, col.label, "center", 40)
      y = y + 96
    end
    choice(("PAY %d THRONES"):format(c.ransom), f.money >= c.ransom or "You don't have so much money.", function() return F.pay_ransom(f) end, "They let you go, and don't ask any more questions.")
    choice("BREAK OUT", not (c.tried and c.tried > f.turn) or ("They're watching you. You can try again in %s."):format(X.whole_days(c.tried - f.turn)), function()
      if not F.escape(f) then return false, "They caught you on the stairs. They'll keep an eye on you for ten days." end
    end, "It goes well more often if you're good at not being seen.")
    choice("WAIT FOR FIVE DAYS", true, function() for _ = 1, 5 do if f.captive and not f.over then F.wait(f, 1) end end end, "The world goes on without you.")
    X.said()
  end,
})
