-- Your ship in Free Play: its rooms and what is in the hold, and in a shipyard new rooms, repairs and other ships. And a walk through
-- it, where your crew sits, sleeps and talks.
local W = _G.MnB40k
local UI = W.ui
local X = require("mud_and_blood_40000/pages/freeplay_parts")

local TOP, FOOT = 84, X.BOTTOM - 4

local function draw_rooms(f, data, P, yard)
  local F, col, rooms = W.freeplay, UI.colors, f.ship.rooms
  local x, w = 430, 404
  UI.panel(x, TOP, w, FOOT - TOP)
  UI.title("ROOMS", x + 18, TOP + 10, 200, 21)
  local free = F.free_rooms(f)
  UI.text(free == 1 and "Space for 1 more" or "Space for " .. math.max(0, free) .. " more", x + 200, TOP + 13, w - 218, 16, col.label, "right")
  UI.list(#rooms, x + 14, TOP + 44, w - 26, FOOT - TOP - 54, 46, function(i, lx, ly, lw, lh, hot)
    local r = rooms[i]
    local rule = F.ROOMS[r.id]
    local shut = r.shut and r.shut > f.turn
    local on = data.room == i
    UI.box(lx, ly, lw, lh, on and "on" or hot and "hot" or nil)
    UI.text(rule[1] .. (r.id == "bunk_room" and (", %d bunks"):format(({ 6, 9, 12 })[r.level or 1]) or ""), lx + 10, ly + 3, lw - 20, 16, on and col.on or nil)
    UI.text(shut and "Can't be used for " .. X.whole_days(r.shut - f.turn) or r.extra and "Takes up none of the ship's space" or rule[3], lx + 10, ly + 23, lw - 20, 15, shut and col.bad or col.label, "left")
    if hot then UI.tip(rule[1], rule[3]) end
  end, { name = "rooms", run = function(i) data.room = i data.build = nil end })
end
local function draw_yard(f, data, P)
  local F, col = W.freeplay, UI.colors
  local x, w = 848, UI.R - 848
  UI.panel(x, TOP, w, FOOT - TOP)
  local ix, iw, y = x + 16, w - 32, TOP + 10
  local tabs = { "BUILD", "SHIPS" }
  for i, t in ipairs(tabs) do UI.button(t, ix + (i - 1) * 126, y, 120, 32, { state = data.yard == i and "on" or nil, run = function() data.yard = i end }) end
  y = y + 42
  if data.yard == 2 then
    local list = f.here.ships or {}
    if #list == 0 then UI.paragraph("Nobody sells a ship here at the moment.", ix, y, iw, 16, col.label) end
    UI.list(#list, ix, y, iw + 4, FOOT - y - 8, 196, function(i, lx, ly, lw, lh)
      local o = list[i]
      local ship, rule = W.data("freeplay").ships[o.kind], F.SHIPS[o.kind]
      local price = F.ship_price(f, o.kind, o.stolen)
      UI.box(lx, ly, lw, lh)
      UI.title(ship.name, lx + 12, ly + 5, lw - 24, 18)
      UI.text(("%d bunks and %d rooms"):format(ship.bunks, ship.rooms), lx + 12, ly + 32, lw - 24, 15, col.label)
      UI.text(("Speed %.0f, hull %d"):format(150 * rule.speed, rule.hull), lx + 12, ly + 51, lw - 24, 15, col.label)
      UI.paragraph(ship.text .. (o.stolen and " Its last owner is looking for it." or ""), lx + 12, ly + 72, lw - 24, 15, nil, "left", 80)
      X.button(price >= 0 and ("BUY, %d"):format(price) or ("CHANGE, AND GET %d"):format(-price), lx + lw - 212, ly + lh - 40, 200, 34, f.money >= price or "You can't pay for it.", function()
        UI.ask("CHANGE SHIPS?", "Yours stays here as part of the price, and your rooms stay in it. What doesn't fit into the new hold stays behind as well.", { "NO" }, { "YES", function() P.act(function() return F.buy_ship(f, o.kind) end) end, "main" })
      end, "Your own ship is part of the price.", { name = "ship " .. i, title = ship.name })
    end, { name = "ships", gap = 8 })
    return
  end
  local ids = {}
  for id in pairs(F.ROOMS) do ids[#ids + 1] = id end
  table.sort(ids, function(a, b) return F.ROOMS[a][1] < F.ROOMS[b][1] end)
  UI.list(#ids, ix, y, iw + 4, FOOT - y - 8, 96, function(i, lx, ly, lw, lh, hot)
    local id = ids[i]
    local rule, price = F.ROOMS[id], F.room_price(f, ids[i])
    local can = F.free_rooms(f) < 1 and "The ship has no room left. Take another room out first." or f.money < price and "You can't pay for it." or true
    UI.box(lx, ly, lw, lh)
    UI.text(rule[1] .. (F.count_rooms(f, id) > 0 and " (" .. F.count_rooms(f, id) .. ")" or ""), lx + 10, ly + 3, lw - 116, 16)
    UI.paragraph(rule[3], lx + 10, ly + 40, lw - 20, 15, col.label, "left", 54)
    X.button(tostring(price), lx + lw - 98, ly + 5, 90, 30, can, function() P.act(function() return F.build_room(f, id) end) end, rule[3], { name = "build " .. id, title = rule[1] })
  end, { name = "build", gap = 5 })
end
local function draw_hold(f, data, P, x, w)
  local F, col = W.freeplay, UI.colors
  UI.panel(x, TOP, w, FOOT - TOP)
  local ix, iw, y = x + 16, w - 32, TOP + 10
  UI.title("IN THE HOLD", ix, y, iw - 130, 21)
  UI.text(("%.0f of %.0f"):format(F.cargo(f), F.capacity(f)), ix + iw - 130, y + 3, 130, 16, col.label, "right")
  local goods = F.World.sorted(f.ship.cargo)
  for _, j in ipairs(f.jobs) do if j.loaded and (j.size or 0) > 0 then goods[#goods + 1] = j end end
  if #goods == 0 then UI.text("It's empty.", ix, y + 40, iw, 16, col.label) end
  UI.list(#goods, ix, y + 36, iw + 4, FOOT - y - 100, 36, function(i, lx, ly, lw, lh)
    local g = goods[i]
    UI.box(lx, ly, lw, lh)
    if type(g) == "table" then
      UI.text(F.job_text(f, g).name, lx + 10, ly, lw - 100, 16, g.bad and col.bad or nil, "left", lh)
      UI.text(tostring(g.size), lx + lw - 90, ly, 80, 16, nil, "right", lh)
      return
    end
    UI.text(F.GOODS[g].name, lx + 10, ly, 150, 16, F.GOODS[g].bad and col.bad or nil, "left", lh)
    UI.text(("%.0f"):format(f.ship.cargo[g]), lx + 160, ly, 60, 16, nil, "right", lh)
    X.button("THROW OUT", lx + lw - 118, ly + 3, 112, 30, true, function()
      UI.ask("THROW IT OUT?", F.GOODS[g].name .. ": all of it goes into space, and the ship is faster without it.", { "NO" }, { "YES", function() P.act(function()
        if F.GOODS[g].food then F.deed(f, "wasted") end
        F.load(f, g, -f.ship.cargo[g])
      end) end, "danger" })
    end, nil, { name = "out " .. g })
  end, { name = "hold" })
  UI.paragraph("A full hold makes the ship up to a quarter slower. Patrols take what is in red.", ix, FOOT - 48, iw, 15, col.label, "left", 40)
end

X.page("freeplay_ship", {
  enter = function(_, data) data.yard = data.yard or 1 end,
  draw = function(f, data, P)
    local F, col, rule = W.freeplay, UI.colors, W.freeplay.ship_rule(f)
    local yard = F.at_yard(f) and not f.ship.gone
    X.frame(f, f.ship.name:upper())
    if f.ship.gone then
      UI.sheet(240, 160, 800, 100)
      UI.paragraph("Your ship has been stolen. Stolen ships are sold at Slip, so that's where you'll find it.", 274, 184, 732, 19, col.ink)
      return
    end
    local w, y = 376, TOP
    UI.panel(UI.L, y, w, FOOT - y)
    local x, iw = UI.L + 18, w - 36
    local ship = W.data("freeplay").ships[f.ship.kind]
    UI.title(ship.name, x, y + 10, iw, 21)
    y = UI.paragraph(ship.text, x, y + 42, iw, 16, col.label, "left", 82) + 8
    y = UI.field("Its name", f.ship.name, x, y, iw, function(t) if t ~= "" then f.ship.name = t P.save() end end, nil, 20) and y + 44 or y + 44
    local function row(a, b, bad) UI.text(a, x, y, 130, 16, col.label) UI.text(b, x + 130, y, iw - 130, 16, bad and col.bad or nil, "right") y = y + 23 end
    row("Hull", ("%.0f of %d"):format(f.ship.hull, rule.hull), f.ship.hull < rule.hull * .35)
    UI.bar(x, y, iw, 9, f.ship.hull / rule.hull, f.ship.hull < rule.hull * .35 and col.bad or nil)
    y = y + 16
    row("Speed", ("%.0f"):format(F.fastest(f)))
    row("Fuel", ("%.0f of %.0f"):format(f.ship.fuel, F.tank(f)), f.ship.fuel < 6)
    row("Guns", ("%d points"):format(F.guns(f)))
    row("You see others", ("%.0f far"):format(F.sight(f)))
    row("Bunks", ("%d, %d taken"):format(F.bunks(f), F.sleepers(f)), F.sleepers(f) > F.bunks(f))
    if (f.ship.look or 0) > f.turn then row("New look", "for " .. X.whole_days(f.ship.look - f.turn)) end
    if (f.fleet or 0) > 0 then row("Beside it", f.fleet == 1 and "1 more ship" or f.fleet .. " more ships") end
    if f.ship.fighter then row("In the bay", "A fighter") end
    y = FOOT - 92
    local price = F.repair_price(f)
    X.button(price > 0 and ("REPAIR IT, %d THRONES"):format(price) or "REPAIR IT", x, y, iw, 36, not yard and "Only a shipyard can do that: Vesper IX, Pilgrim Anchorage, Tolliver's Knot, Slip and the Ork Embassy have one." or price <= 0 and "Nothing is broken." or f.money >= price or "You can't pay for it.",
      function() P.act(function() return F.repair(f) end) end)
    X.button("WALK THROUGH IT", x, y + 42, iw, 40, F.walk_ready() or "You can't go for a walk just now.", function() F.walk(f) end, "Your crew sits, sleeps and works there, and everybody has something to say.")

    draw_rooms(f, data, P, yard)
    if yard then draw_yard(f, data, P) else draw_hold(f, data, P, 848, UI.R - 848) end
    X.said()
    local r = data.room and f.ship.rooms[data.room]
    if r and yard then
      local bigger = F.room_price(f, "bunk_room", 2)
      X.button("TAKE OUT: " .. F.ROOMS[r.id][1]:upper(), 146, 668, 330, 40, true, function() P.act(function() return F.clear_room(f, data.room) end) data.room = nil end, "You get nothing for it, but its place is free.", { name = "take out" })
      if r.id == "bunk_room" then X.button(("MORE BUNKS IN IT, %d"):format(bigger), 484, 668, 300, 40, (r.level or 1) >= 3 and "It can't hold any more." or f.money >= bigger or "You can't pay for it.", function() P.act(function() return F.upgrade_room(f, data.room) end) end, "Nine in place of six, and then twelve.", { name = "bigger" }) end
    elseif yard and F.has_room(f, "fighter_bay") and not f.ship.fighter then
      X.button("BUY A FIGHTER, 700", 146, 668, 260, 40, f.money >= 700 or "You can't pay for it.", function() P.act(function() return F.buy_fighter(f) end) end, "It flies in one battle, and then it needs another one.")
    end
  end,
})
