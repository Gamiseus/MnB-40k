-- Breach Line: seven sectors in a row, supply carriers on the roads between two edges of the map, and a deck of twenty cards for each side.
-- The line of eight fronts and what a battle changes in it is in breach_rules.lua, what the sector cards do in breach_cards.lua, what is
-- special about each front in breach_fronts.lua, and the page between two battles in pages/breach_line.lua.
--
-- W.store("breach_line") = { army = the line on the page, lines = { [army] = line }, news = { texts, until they are read }, size }.
-- What a battle remembers is m.own:
--   front, roads = { { { x, y }, ... }, ... }, each from left to right
--   sides = { [side] = { pile, used, draws = { seconds }, ready, next, count = deliveries, got = { cards kept }, last = the last card played } }
--   carriers = { { id, side, road, cards, x, y, sector, empty, stop, from } }, wrecks = { { x, y, cards, side, got = { [side] = seconds } } }
--   on = what the sector cards do now, load = the carrier that the player is loading
local W = MnB40k
local A, G, B, V = W.army, W.groups, W.battle, W.vehicles
local R = require("mud_and_blood_40000/modes/breach_rules")
local Panel = require("mud_and_blood_40000/modes/panel")
local M = { rules = R }
local OWNER, TYPE, T = W.id("breach_line"), "breach_line", R.T
local ceil, floor, max, min, sqrt = math.ceil, math.floor, math.max, math.min, math.sqrt
local SIDES = { "allied", "axis" }
local EDGE = 200                       -- how near the far edge of the map a carrier has arrived
local AI_WAIT = { 4, 20 }              -- seconds the enemy takes to send one off
local NEXT = 150                       -- pixels before a turn of the road at which a carrier heads for the next

local rng = W.rng("breach")
M.rng = rng
local function run() return W.state.mission and W.state.mission.type == TYPE and W.missions.now() or nil end
M.run = run
local function apart(a, x, y) return sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
local function toward(side) return side == "allied" and 1 or -1 end
local cards, fronts                    -- the other two files
--- Whether a card is there to be played.
function M.works(id) return W.cards.card(id) ~= nil end

-- Sectors. ----------------------------------------------------------------------------------------------------------------------------
--- The number of the sector at an x, 1 to 7 from the player's side.
function M.at(m, x)
  local z = W.state.mission.zones
  for i = 1, T.sectors do if x < z[i].box[3] then return i end end
  return T.sectors
end
function M.sector(m, i) return W.state.mission.zones[i] end
--- The sectors of a side: { numbers }.
function M.held(m, side)
  local out = {}
  for i = 1, T.sectors do if M.sector(m, i).owner == side then out[#out + 1] = i end end
  return out
end
--- Whether the other side could take a sector now, and so somebody has to stand there.
function M.at_front(m, i)
  local z = M.sector(m, i)
  return z.owner ~= nil and W.missions.can_take(z, W.other(z.owner))
end
--- The sectors next to one, where a front has them next to each other.
function M.beside(m, i)
  local out = {}
  for _, id in ipairs(M.sector(m, i).links) do local n = tonumber(id:match("^s(%d)$")) if n then out[#out + 1] = n end end
  return out
end
local function edge_x(side) return side == "allied" and 200 or player.endLine - 60 end

-- The road as a list of spots, { x, y }, from left to right. The second one keeps to a strip above or below, past what stands there.
local function lay_roads(m, n)
  local road = m.place("allied", "road")
  local out = { { { x = 100, y = road.y }, { x = player.endLine, y = road.y } } }
  if n < 2 then return out end
  local north, south = m.place("allied", "flank_north").y, m.place("allied", "flank_south").y
  local y = math.abs(north - road.y) > math.abs(south - road.y) and north or south
  local way = { { x = 100, y = road.y } }
  local from, to = B.box("attacker_start")[3], B.box("defender_start")[1]
  for i = 0, floor((to - from) / 500) do
    local x, py = m.free(from + i * 500, y, 60)
    way[#way + 1] = { x = x, y = py }
  end
  way[#way + 1] = { x = player.endLine, y = road.y }
  out[2] = way
  return out
end
--- Where the middle of a road is at an x.
function M.road_y(m, r, x)
  local way = m.own.roads[r]
  for i = 2, #way do
    if x <= way[i].x or i == #way then
      local a, b = way[i - 1], way[i]
      return a.y + (b.y - a.y) * max(0, min(1, (x - a.x) / max(1, b.x - a.x)))
    end
  end
end
--- The road nearest to a spot, and how far it is.
function M.road_at(m, x, y)
  local best, least
  for r = 1, #m.own.roads do
    local d = math.abs(M.road_y(m, r, x) - y)
    if not least or d < least then best, least = r, d end
  end
  return best, least
end

-- The deck. ------------------------------------------------------------------------------------------------------------------------------
local function shuffle(list)
  for i = #list, 2, -1 do
    local k = rng(i)
    list[i], list[k] = list[k], list[i]
  end
  return list
end
local function hand(side) return W.side(side).cards end
local function draw(m, side)
  local s = m.own.sides[side]
  if not s.pile[1] then
    -- What can be used only once in a battle doesn't come back.
    for _, id in ipairs(s.used) do if not W.cards.card(id).once then s.pile[#s.pile + 1] = id end end
    s.used = {}
    shuffle(s.pile)
  end
  local id = table.remove(s.pile)
  if not id then return end
  table.insert(hand(side), id)
  W.cards.kit.book(side).cool[id] = nil
end
W.on("card_played", function(side, id)
  local m = run()
  if not m then return end
  local s = m.own.sides[side]
  for i, one in ipairs(hand(side)) do
    if one == id then
      table.remove(hand(side), i)
      s.used[#s.used + 1], s.last = id, id
      -- A card that a carrier brought was one more than the hand has.
      if #hand(side) + #s.draws < T.hand then s.draws[#s.draws + 1] = W.now() + T.draw end
      break
    end
  end
  M.report(m)
end, OWNER)
--- A card that goes straight into the hand of a side, and is its own from now on.
function M.receive(m, side, id)
  local s = m.own.sides[side]
  if not id then return end
  s.got[#s.got + 1] = id
  if #hand(side) < 8 then table.insert(hand(side), id) else table.insert(s.pile, id) end
  if side == "allied" then m.say("You have a new card: " .. R.card(id).name) end
  M.report(m)
end
--- Every card that a side has by now.
function M.has(m, side)
  local s, out = m.own.sides[side], {}
  for _, list in ipairs({ W.state.battle.spec.data.owned[side], s.got }) do for _, id in ipairs(list) do out[#out + 1] = id end end
  for _, c in ipairs(m.own.carriers) do if c.side == side then for _, id in ipairs(c.cards) do out[#out + 1] = id end end end
  return out
end

-- Carriers. ------------------------------------------------------------------------------------------------------------------------------
local function thing(m, c) return m.people({ who = { c.id } })[1] end
M.thing = thing
local function army(side) return W.side(side).army end
--- So many cards for a side's next carrier to choose from.
function M.offer(m, side, n)
  local who = side == "axis" and W.state.battle.spec.data.commander
  return R.offer(army(side), M.has(m, side), n, function() return rng() end, M.works, who and R.weigh(who) or nil)
end
--- Puts a carrier on a road. more: empty, from (a sector where it starts), stop (until when it stands there).
function M.send(m, side, road, list, more)
  local own, c = m.own, more or {}
  if own.only_road and own.only_road.till > W.now() then road = own.only_road.road end
  c.side, c.road, c.cards = side, own.roads[road] and road or 1, list
  local x = c.from and (M.sector(m, c.from).box[1] + M.sector(m, c.from).box[3]) / 2 or edge_x(side)
  local v = W.missions.park(side, m.carrier(army(side)), x, M.road_y(m, c.road, x))
  c.id, c.x, c.y, c.sector = v.id, v.x, v.y, M.at(m, x)
  v.wh.uncounted = true
  own.carriers[#own.carriers + 1] = c
  if not c.empty then cards.sent(m, c) end
  if side == "allied" then m.say("Your carrier is on its way") end
  W.emit("breach_carrier", c)
  return c
end
--- Whether a side can send one now.
function M.can_send(m, side) return m.own.sides[side].ready > 0 end
--- The player's or the machine's next carrier leaves with these cards.
function M.dispatch(m, side, road, list)
  local s = m.own.sides[side]
  if s.ready == 0 then return false end
  s.ready, s.next = 0, W.now() + T.every
  local from, stop = cards.starts(m, side)
  return M.send(m, side, road, list, { from = from, stop = stop })
end

local function delivered(m, c)
  local s = m.own.sides[c.side]
  if c.empty then return end
  s.count = s.count + 1
  for _, id in ipairs(c.cards) do M.receive(m, c.side, id) end
  M.fresh_troops(m, c.side, T.delivery)
  m.say(c.side == "allied" and ("Your carrier has arrived. That makes %d of %d"):format(s.count, T.wins) or ("An enemy carrier has got through. That makes %d of %d"):format(s.count, T.wins))
  W.emit("breach_delivery", c.side, s.count)
  M.check(m)
end
M.delivered = delivered
local function wreck(m, c)
  local list = m.own.wrecks
  if cards.lost(m, c) then return end
  Panel.cover("breach_wreck", c.x, c.y, { shape = "round", value = 55, radius = 90 })
  if c.empty then return m.say(c.side == "allied" and "Your empty carrier is destroyed" or "That one was empty") end
  if c.cards[1] then list[#list + 1] = { x = c.x, y = c.y, cards = c.cards, side = c.side, got = { allied = 0, axis = 0 } } end
  m.say(c.side == "allied" and "Your carrier is destroyed. What it carried is still in the wreck" or "Their carrier is destroyed. What it carried is still in the wreck")
end
--- Takes one off the field without a wreck.
function M.take_off(m, c)
  local v = thing(m, c)
  if not v then return end
  if v.weapon then B.off(v) else B.drive_off(v) end
end
--- Which way it drives, 1 to the right. One that has been captured goes home.
function M.way(c) return toward(c.side) * (c.home and -1 or 1) end
local function drive(m, c, v, dt)
  local g, d = G.of(v), M.way(c)
  local still = c.stop and c.stop > W.now() or cards.blocks(m, c, v, dt) or fronts.blocks(m, c, v)
  if not g then return end
  g.still = nil
  if still then
    if g.order then G.stop(g) end
    c.waits = true
  else
    local way, to = m.own.roads[c.road], nil
    for i = d == 1 and 1 or #way, d == 1 and #way or 1, d do if (way[i].x - v.x) * d > NEXT then to = way[i] break end end
    to = to or { x = d == 1 and player.endLine + 100 or 40, y = v.y }
    if c.waits or not g.order or g.order.x ~= to.x then G.order(g, { x = to.x, y = to.y, run = true }) end
    c.waits = nil
  end
  g.still = W.now() + 2                -- nobody else moves it
end
local function look_at_carriers(m, dt)
  local list = m.own.carriers
  for i = #list, 1, -1 do
    local c = list[i]
    local v = thing(m, c)
    if v and v.wh.uncounted ~= true then v.wh.uncounted = true end
    if not v then
      table.remove(list, i)
      -- One that only stands there with a dead engine is given up.
      for _, o in ipairs(player.deployedVehicles) do if o.id == c.id and o.dead ~= 1 then V.hurt(o, 1e5, { kind = "blast", pen = 9, x = o.x, y = o.y, direct = true }) break end end
      wreck(m, c)
    else
      c.x, c.y = v.x, v.y
      if c.side == "axis" or A.count("axis") == 0 then v.flagged = max(v.flagged or 0, 1) end
      local at = M.at(m, v.x)
      if at ~= c.sector then c.sector, c.halfway = at, nil end
      local z = M.sector(m, at)
      if not c.halfway and (v.x - (z.box[1] + z.box[3]) / 2) * M.way(c) >= 0 then
        c.halfway = true
        cards.passes(m, c, at, v)
      end
      if M.way(c) == 1 and v.x >= player.endLine - EDGE or M.way(c) == -1 and v.x <= EDGE + 60 then
        table.remove(list, i)
        M.take_off(m, c)
        delivered(m, c)
      else drive(m, c, v, dt) end
    end
  end
end
-- The first side to keep somebody beside a wreck for ten seconds has what is in it.
local function look_at_wrecks(m, dt)
  local list = m.own.wrecks
  for i = #list, 1, -1 do
    local w = list[i]
    for _, side in ipairs(SIDES) do
      local there = false
      A.near(w.x, w.y, T.loot.near + 40, function(s) there = not s.wh.uncounted return there end, side)
      w.got[side] = there and w.got[side] + dt or 0
      if w.got[side] >= T.loot.seconds then
        table.remove(list, i)
        for _, id in ipairs(w.cards) do M.receive(m, side, R.worth_as_much(army(side), id, M.has(m, side), function() return rng() end, M.works)) end
        m.say(side == "allied" and "Your troops have emptied the wreck" or "The enemy has emptied the wreck")
        W.emit("breach_loot", side, w.cards)
        break
      end
    end
  end
end

--- More troops for a side, as a share of the battle's size, over its own edge or where its reserves land.
function M.fresh_troops(m, side, share)
  local s, spec = W.side(side), W.state.battle.spec
  local points = floor(spec.size * share * (side == "axis" and W.modes.skirmish.LEVELS[s.level or 2].share or 1))
  B.reinforce(side, W.modes.last_redoubt.build_force(s.army, s.origin, points), cards.lands(m, side))
  cards.brings_back(m, side)
end

-- How it ends. ----------------------------------------------------------------------------------------------------------------------------
--- What the line has to know of the battle, as it stands.
function M.report(m)
  local a, b = m.own.sides.allied, m.own.sides.axis
  m.count("breach", { front = m.own.front, got = a.got, his = b.got, last = a.last, deliveries = { allied = a.count, axis = b.count }, draw = m.own.draw })
end
function M.check(m)
  local own = m.own
  local a, b = own.sides.allied.count, own.sides.axis.count
  if a >= T.wins or b >= T.wins then
    M.report(m)
    return m.over(a >= T.wins and "allied" or "axis", { "Three of your carriers got through. The enemy can't hold out any longer.", "Three of the enemy's carriers got through. You can't hold out any longer." })
  end
  if W.now() < T.minutes * 60 then return end
  local x, y, by = a, b, "deliveries"
  if a == b then x, y, by = #M.held(m, "allied"), #M.held(m, "axis"), "sectors" end
  if x == y then
    own.draw = true
    M.report(m)
    return B.finish("withdraw", "After 25 minutes neither side was ahead. The front stays as it was.")
  end
  M.report(m)
  m.over(x > y and "allied" or "axis", { "After 25 minutes you had more " .. by .. " than the enemy.", "After 25 minutes the enemy had more " .. by .. " than you." })
end

-- The battle. -------------------------------------------------------------------------------------------------------------------------------
W.battle_type(TYPE, {
  setup = function(m)
    local data, own, h = W.state.battle.spec.data, m.own, QM.Camera.height()
    own.front, own.carriers, own.wrecks, own.on, own.sides = data.front, {}, {}, {}, {}
    local x0, x1 = B.box("attacker_start")[1], B.box("defender_start")[3]
    local wide = (x1 - x0) / T.sectors
    local round = R.FRONTS[own.front].round
    for i = 1, T.sectors do
      local links = { i > 1 and "s" .. i - 1 or "allied", i < T.sectors and "s" .. i + 1 or "axis" }
      if round and i == 1 then links[3] = "s" .. T.sectors elseif round and i == T.sectors then links[3] = "s1" end
      m.add_zone({
        id = "s" .. i, name = "Sector " .. i, take = T.take, links = links,
        at = { box = { i == 1 and 0 or x0 + (i - 1) * wide, 10, i == T.sectors and player.endLine + 200 or x0 + i * wide, h - 10 } },
        owner = i <= 3 and "allied" or i >= 5 and "axis" or data.holds == "you" and "allied" or data.holds == "him" and "axis" or nil,
      })
    end
    own.roads = lay_roads(m, R.FRONTS[own.front].roads)
    for _, side in ipairs(SIDES) do
      local s = { pile = {}, used = {}, draws = {}, ready = 1, next = W.now() + T.every, count = 0, got = {}, troops = W.now() + T.reserve.first }
      own.sides[side] = s
      for _, id in ipairs(data.decks[side]) do if M.works(id) and not (id == "all_roads_closed" and #own.roads < 2) then s.pile[#s.pile + 1] = id end end
      -- On a map with one road there is another card for the one that closes roads.
      if #s.pile < #data.decks[side] and #own.roads < 2 then
        local other = R.offer(army(side), data.decks[side], 1, function() return rng() end, function(id) return M.works(id) and id ~= "all_roads_closed" end)[1]
        s.pile[#s.pile + 1] = other
      end
      shuffle(s.pile)
      W.side(side).cards, W.side(side).hand_most = {}, 8
      for _ = 1, T.hand do draw(m, side) end
    end
    own.sides.axis.sends = W.now() + AI_WAIT[1] + rng(AI_WAIT[2])
    m.add("hold", { id = "sectors", side = "allied", zones = { "s1", "s2", "s3", "s4", "s5", "s6", "s7" }, need = T.sectors, grace = 1e9, counts = "sectors",
      text = { "Get three supply carriers to the other end of the map before the enemy does.", false } })
    fronts.setup(m)
    M.report(m)
  end,
  -- Fresh troops come all the time, so it is never over because nobody is left just then.
  gone = function() return false end,
  zone = function(m, z, side, from) cards.zone(m, tonumber(z.id:sub(2)), side, from) end,
  goals = function(m, side, goal)
    for _, c in ipairs(m.own.carriers) do
      local v = thing(m, c)
      if v and c.side == side then goal({ id = "guard" .. c.id, x = v.x + toward(side) * 180, y = v.y, r = 260, act = "stand", weight = 2, moves = true })
      elseif v then goal({ id = "stop" .. c.id, x = v.x, y = v.y, r = 220, act = "kill", target = c.id, weight = 3, moves = true }) end
    end
    for i, w in ipairs(m.own.wrecks) do goal({ id = "wreck" .. i .. ":" .. floor(w.x), x = w.x, y = w.y, r = 60, exact = true, act = "take", weight = i == #m.own.wrecks and 3.2 or 1 }) end
  end,
  tick = function(m, dt)
    local own = m.own
    for i = 1, T.sectors do
      local z = M.sector(m, i)
      z.take = cards.take(m, i, z.by or z.owner and W.other(z.owner) or "allied")
    end
    for _, side in ipairs(SIDES) do
      local s = own.sides[side]
      for i = #s.draws, 1, -1 do
        if s.draws[i] <= W.now() then
          table.remove(s.draws, i)
          draw(m, side)
        end
      end
      if W.now() >= s.next then
        s.ready, s.next = min(T.load, s.ready + 1), W.now() + T.every
        if side == "allied" then m.say(s.ready == 1 and "You can send a carrier" or "Your next carrier can take two cards") end
      end
      if W.now() >= s.troops then
        s.troops = W.now() + T.reserve.every
        M.fresh_troops(m, side, T.reserve.share)
      end
      if m.machine(side) and s.ready > 0 and W.now() >= (s.sends or 0) then
        s.sends = W.now() + T.every + rng(AI_WAIT[2])
        local list = M.offer(m, side, 3)
        M.dispatch(m, side, rng(#own.roads), { list[1], s.ready > 1 and list[2] or nil })
      end
    end
    cards.tick(m, dt)
    fronts.tick(m, dt)
    if not run() then return end
    look_at_carriers(m, dt)
    if not run() then return end
    look_at_wrecks(m, dt)
    M.check(m)
  end,
  draw = function(m) M.draw(m) end,
})

-- What the player loads. ----------------------------------------------------------------------------------------------------------------------
-- m.own.load = { road, offer = { ids }, picks = { ids }, n }. It stays as it is until the carrier leaves.
local function rows_of(ids, run_one)
  local out = {}
  for i, id in ipairs(ids) do
    local row, rarity, sector = R.card(id)
    out[i] = { label = row.name, text = row.text, price = (sector and "Sector card, " or "Support card, ") .. rarity, run = function() run_one(i) end }
  end
  return out
end
Panel.make("load", function()
  local m = run()
  if not m or not M.can_send(m, "allied") then return end
  local own, ready = m.own, m.own.sides.allied.ready
  local load = own.load or { picks = {}, offer = M.offer(m, "allied", 3) }
  own.load, load.n = load, min(ready, #load.offer + #load.picks)
  if not load.road and #own.roads > 1 and not (own.only_road and own.only_road.till > W.now()) then
    local options = {}
    for r = 1, #own.roads do
      options[r] = { label = r == 1 and "The main road" or "The road " .. (own.roads[2][3].y < own.roads[1][1].y and "to the north" or "to the south"),
        run = function() load.road = r Panel.open("load") end }
    end
    return { title = "WHICH ROAD?", options = options, close = function() end }
  end
  local function leave()
    M.dispatch(m, "allied", load.road or 1, load.picks)
    own.load = nil
  end
  -- Somebody who has every card can still win with a delivery.
  if load.n == 0 then return { title = "SEND A CARRIER", text = "You already have every card, so it only brings supplies.", options = { { label = "Send it", run = leave } }, close = function() end } end
  local left = load.n - #load.picks
  return {
    title = "WHAT IS ON IT?", text = (load.n > 1 and left == 2 and "It can take two cards. " or load.n > 1 and "And the second one. " or "") .. "If it gets through, the card is yours for good.",
    options = rows_of(load.offer, function(i)
      load.picks[#load.picks + 1] = table.remove(load.offer, i)
      if #load.picks >= load.n then leave() else Panel.open("load") end
    end), close = function() load.road = nil end,
  }
end)
Panel.button(TYPE, "send", { order = 1, label = "Send a carrier", key = "v", text = "You choose its road and what is on it. If you wait until the next one is ready, one carrier takes two cards.",
  shown = function() return run() ~= nil end,
  enabled = function()
    local m = run()
    if not m then return false end
    return M.can_send(m, "allied"), "The next one is ready in " .. ceil(max(0, m.own.sides.allied.next - W.now())) .. " seconds"
  end,
  press = function() return Panel.open("load") end })

-- On the map and the screen. ---------------------------------------------------------------------------------------------------------------------
local g = love.graphics
local SIDE = W.colours
function M.draw(m)
  local own = m.own
  for r, way in ipairs(own.roads) do
    g.setColor(0.9, 0.85, 0.6, r == 1 and 0.12 or 0.3)
    g.setLineWidth(4)
    for i = 2, #way do
      for k = 0, 9, 2 do
        local a, b = way[i - 1], way[i]
        g.line(a.x + (b.x - a.x) * k / 10, a.y + (b.y - a.y) * k / 10, a.x + (b.x - a.x) * (k + 1) / 10, a.y + (b.y - a.y) * (k + 1) / 10)
      end
    end
  end
  for _, w in ipairs(own.wrecks) do
    g.setColor(0.09, 0.08, 0.07)
    g.rectangle("fill", w.x - 17, w.y - 13, 34, 26)
    g.setColor(0.6, 0.5, 0.3)
    g.rectangle("fill", w.x - 14, w.y - 10, 28, 20)
    for _, side in ipairs(SIDES) do
      if w.got[side] > 0 then
        g.setColor(SIDE[side])
        g.setLineWidth(4)
        g.arc("line", "open", w.x, w.y, side == "allied" and 34 or 42, -math.pi / 2, -math.pi / 2 + 2 * math.pi * w.got[side] / T.loot.seconds)
      end
    end
  end
  cards.draw(m)
  fronts.draw(m)
end
local function clock(seconds) return ("%d:%02d"):format(floor(max(0, seconds) / 60), floor(max(0, seconds) % 60)) end
local function label(text, x, y, colour)
  g.setFont(W.ui.font(15, true))
  x = x - g.getFont():getWidth(text) / 2
  g.setColor(0, 0, 0, 0.9)
  g.print(text, floor(x) + 1, floor(y) + 1)
  g.setColor(colour)
  g.print(text, floor(x), floor(y))
end
W.on("ready", function()
  QM.Camera.on_screen(function()
    local m = run()
    if not m or not m.own.sides then return end
    local own, UI = m.own, W.ui
    UI.theme(W.side("allied").army)
    local c, x, w = UI.colors, 452, 376
    g.setColor(0.04, 0.05, 0.05, 0.8)
    g.rectangle("fill", x, 10, w, 92)
    UI.title(W.data("modes").fronts[own.front].name, x + 10, 12, w - 90, 19, c.on)
    UI.text(clock(T.minutes * 60 - W.now()), x + w - 80, 14, 70, 17, c.text, "right")
    for i, side in ipairs(SIDES) do
      UI.text(side == "allied" and "Your carriers" or "His", x + (i == 1 and 10 or 236), 38, 120, 16, c.label)
      for k = 1, T.wins do
        g.setColor(SIDE[side])
        g.rectangle(k <= own.sides[side].count and "fill" or "line", x + (i == 1 and 132 or 272) + k * 22, 41, 15, 13)
      end
    end
    local each = (w - 20) / T.sectors
    for i = 1, T.sectors do
      local z = M.sector(m, i)
      local col = SIDE[z.owner or ""] or { 0.6, 0.6, 0.55 }
      g.setColor(col[1], col[2], col[3], z.contested and 0.4 + 0.4 * math.abs(math.sin(W.now() * 5)) or 0.8)
      g.rectangle("fill", x + 10 + (i - 1) * each, 62, each - 3, 14)
      if z.got > 0 and z.by then
        g.setColor(SIDE[z.by])
        g.rectangle("fill", x + 10 + (i - 1) * each, 62, (each - 3) * min(1, z.got / z.take), 14)
      end
      label(tostring(i), x + 8 + (i - 0.5) * each, 60, { 0.05, 0.05, 0.05 })
    end
    -- Where the carriers are on it.
    for _, one in ipairs(own.carriers) do
      if one.side == "allied" or (thing(m, one) or { flagged = 0 }).flagged > 0 then
        local px = x + 10 + (w - 20) * max(0, min(1, one.x / player.endLine))
        g.setColor(SIDE[one.side])
        local d = toward(one.side) * 7
        g.polygon("fill", px - d, 78, px - d, 90, px + d, 84)
      end
    end
    local s = own.sides.allied
    UI.text(s.ready > 0 and (s.ready > 1 and "A carrier with two cards is ready" or "A carrier is ready") or "Next carrier in " .. clock(s.next - W.now()), x + 10, 82, w - 20, 15, s.ready > 0 and c.on or c.label, "center")
    -- Carriers and wrecks on the map, also those that are out of sight.
    for _, one in ipairs(own.carriers) do
      local v = thing(m, one)
      if v and (one.side == "allied" or v.flagged > 0) then
        local sx, sy = QM.Camera.to_screen(v.x, v.y - 60)
        if sx > 30 and sx < 1250 and sy > 100 then label(one.side == "allied" and (one.empty and "Empty carrier" or "Your carrier") or "Enemy carrier", sx, sy, SIDE[one.side]) end
      end
    end
    for _, one in ipairs(own.wrecks) do
      local sx, sy = QM.Camera.to_screen(one.x, one.y - 46)
      if sx > 30 and sx < 1250 and sy > 100 then label(#one.cards == 1 and "A card is in this wreck" or "Two cards are in this wreck", sx, sy, { 1, 0.86, 0.4 }) end
    end
  end, OWNER)
end, OWNER)

-- The mode. -----------------------------------------------------------------------------------------------------------------------------------------
local function store() return W.store("breach_line") end
local function dice() return love.math.random() end
--- The line on the page, or nil, and what has just happened in it.
function M.current()
  local s = store()
  s.lines = s.lines or {}
  if not (s.army and W.armies[s.army] and #W.armies[s.army].problems == 0) then s.army = W.modes.skirmish.armies()[1].id end
  s.size = s.size or 600
  return s.lines[s.army], s.news
end
function M.army() M.current() return store().army end
function M.show_army(army) store().army, store().news = army, nil end
--- How large the battles are, in points. A force that no longer fits is made anew.
function M.set_size(points) store().size = points M.save() end
function M.read() store().news = nil end
function M.save() QM.Mode.save() end
--- A new line for an army, in the place of the one it had.
function M.new(army, origin, enemy, level)
  M.current()
  store().lines[army] = R.new({ army = army, origin = origin, enemy = enemy, level = level }, dice, M.works)
  store().army, store().news = army, nil
  M.save()
  return store().lines[army]
end
--- The line after one that is over.
function M.next_line()
  local c = M.current()
  if not c or not c.over then return end
  store().lines[c.army], store().news = R.again(c, dice, M.works), nil
  M.save()
end
--- Gives a line up.
function M.drop(army)
  store().lines[army], store().news = nil, nil
  M.save()
end
--- The map of a front, the first of its list that is there.
function M.map(front)
  for _, id in ipairs(R.FRONTS[front].maps) do if QM.Maps.find(W.id(id)) then return id end end
end
--- What the player's force can be made of here: everything but cards, which are the deck's.
function M.limits() return { cards = {} } end
function M.force(c)
  if not c.force or W.muster.check(c.force, c.army, c.origin, store().size)[1] then c.force = W.muster.suggest(c.army, c.origin, store().size) end
  return c.force
end
function M.spec(c, front)
  local size, f = store().size, c.fronts[front]
  local spec = {
    mode = TYPE, type = TYPE, map = M.map(front), seed = love.math.random(999999), size = size, conditions = {},
    sides = {
      allied = { army = c.army, origin = c.origin, cards = {}, force = M.force(c) },
      axis = { army = c.enemy, origin = c.from or W.modes.skirmish.of("origins", c.enemy)[1].id, points = R.points(c, size), level = c.level, commander = c.commander, cards = {} },
    },
    data = { front = front, holds = f.held, commander = c.commander, decks = { allied = c.deck, axis = M.his_deck(c) }, owned = { allied = c.owned, axis = c.his } },
  }
  return spec
end
--- The twenty he brings: those that fit him first.
function M.his_deck(c)
  local weigh, out = R.weigh(c.commander), {}
  for _, likes in ipairs({ true, false }) do
    for _, id in ipairs(c.his) do if #out < T.deck and M.works(id) and (weigh(id) > 1) == likes then out[#out + 1] = id end end
  end
  return out
end
--- Starts the battle for a front. False when it isn't one of those that can be fought for now.
function M.fight(front)
  local c = M.current()
  if not c or c.over or not R.has(R.choices(c), front) then return false, "You can't fight there now." end
  M.save()
  return B.start(M.spec(c, front))
end

B.mode(TYPE, {
  profile = TYPE, name = "Breach Line", text = "One long fight over eight fronts, and the supplies that decide it.",
  home = function() W.ui.open(TYPE) end,
  mend = function()
    M.current()
    for army, line in pairs(store().lines) do if W.armies[army] and W.armies[line.enemy] then R.mend(line, dice, M.works) end end
  end,
  done = function(result)
    local own, d = result.spec.sides.allied.army, result.data and result.data.breach or {}
    M.show_army(own)
    local c, front = M.current(), result.spec.data.front
    if c and front and not c.over then
      local outcome = result.outcome == "win" and "win" or result.outcome == "withdraw" and d.draw and "draw" or "loss"
      store().news = R.apply(c, front, outcome, d, dice)
      local ribbon = c.over == "won" and W.records.ribbon(own, "all_eight_fronts")
      if ribbon then table.insert(store().news, "You have a new ribbon: " .. ribbon .. ".") end
      if outcome ~= "draw" then c.fronts[front].held = outcome == "win" and "you" or "him" end
    end
    W.ui.open(TYPE)
    W.ui.open("debrief", { result = result, army = own, on = "BACK TO THE LINE" })
  end,
})

cards = require("mud_and_blood_40000/modes/breach_cards")(M)
fronts = require("mud_and_blood_40000/modes/breach_fronts")(M)
M.cards, M.fronts = cards, fronts
return M
