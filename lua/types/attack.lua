-- The types of battle under Attack. "You" in the design is the side whose task it is, m.side here, and it can be either.
local W = MnB40k

-- The numbers. strength: how many times its points the machine brings when the task is its own, and when it is the player's.
-- Minutes are those of a battle of 600 points, and a smaller one has less time (m.minutes). Shares are of the force that is there.
local T = {
  breakthrough = { strength = { 1.2, 0.9 }, through = 1 / 3, lines = { 0.35, 0.3, 0.35 }, last_line = 3 },
  meeting_engagement = { strength = { 1, 1 }, minutes = 10, take = 10 },
  assault_the_line = { strength = { 1.3, 0.8 }, lines = { 0.25, 0.25, 0.25, 0.25 }, take = 12, spent = 0.25, counter = 1.5 },
  storm_the_stronghold = { strength = { 1.4, 0.7 }, minutes = 15, gate = 900, inside = { 0.6, 0.4 }, take = 15 },
  bridgehead = { strength = { 1.3, 0.95 }, minutes = 15, over = 0.4, dig_in = 5, watch = { 0.4, 0.35, 0.25 }, deep = 1500, few = 3 },
  street_by_street = { strength = { 1.3, 0.8 }, minutes = 20, take = 8, held = { 0.35, 0.35, 0.3 }, mines = 0.6 },
  trench_raid = { strength = { 0.7, 0.9 }, minutes = 12, held = { 0.4, 0.25, 0.35 } },
  boarding_action = { strength = { 1.3, 0.8 }, minutes = 16, held = { 0.35, 0.3, 0.35 }, take = 12, shut = 40, warn = 5, air = 10, hurt = 6, again = 75,
    -- Three decks are a long way, and whoever falls back is stronger on the next.
    on = { warship = { strength = { 2, 0.45 }, minutes = 20 } } },
  drop_assault = { strength = { 1.1, 1 }, joined = 1, grace = 60, take = 12 },
  decapitation = { strength = { 1, 1 }, minutes = 14, guard = { 0.5, 0.5 }, ready = 3, least = 0.2 },
}

-- Everybody else of a side waits for a word, and comes as a counter-attack or when the alarm has been given.
local function positions(o, list, shares, call)
  local parts = {}
  for i, name in ipairs({ "first", "second", "third" }) do if shares[i] then parts[i] = { shares[i], from = o.name(o.side, name) } end end
  if call then parts[#shares] = { shares[#shares], call = call } end
  o.share(list, parts)
end
-- Three positions one behind the other, held by the other side.
local function three(m, names, take)
  local ids = { "first", "second", "third" }
  for i, id in ipairs(ids) do
    m.add_zone({ id = id, name = names[i], at = id, owner = m.foe, take = take, links = { ids[i - 1] or m.side, ids[i + 1] or m.foe } })
  end
  return ids
end
local function deadline(m, minutes, text, wins)
  return m.add("survive", { id = "time", side = m.foe, seconds = m.minutes(minutes) + 60 * m.mod("time", m.side), least = 0, text = text, wins = wins })
end

W.battle_type("breakthrough", {
  tune = T.breakthrough, strength = T.breakthrough.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local s = o.tune.lines
    o.share(list, { { s[1], from = o.name(o.side, "second") }, { s[2], from = o.name(o.side, "third") }, { s[3], call = "last" } })
  end,
  setup = function(m)
    m.add("reach", {
      id = "through", place = "far", leaves = true, need = math.ceil(m.brought(m.side) * m.tune.through),
      text = { "Get a third of your army off the far edge of the map.", "Don't let a third of their army get past you and off the map." },
      wins = { "A third of your army has broken through.", "A third of the enemy's army has broken through your lines." },
      loses = { "The enemy has too few people left to break through.", "You have too few people left to break through." },
    })
  end,
  tick = function(m) if W.now() > m.minutes(m.tune.last_line) then m.call(m.foe, "last") end end,
})

W.battle_type("meeting_engagement", {
  tune = T.meeting_engagement, strength = T.meeting_engagement.strength,
  setup = function(m)
    m.add_zone({ id = "middle", name = "The middle", at = "second", take = m.tune.take })
    for _, side in ipairs({ m.side, m.foe }) do
      m.add("hold", {
        id = "middle_" .. side, side = side, zones = { "middle" }, seconds = m.minutes(m.tune.minutes),
        text = { "Hold the middle of the map. The time you have had it adds up.", "Don't let the enemy hold the middle for as long." },
        wins = { "You held the middle for longer than the enemy.", "The enemy held the middle for longer than you." },
      })
    end
  end,
})

W.battle_type("assault_the_line", {
  tune = T.assault_the_line, strength = T.assault_the_line.strength,
  deal = function(o, side, list) if side == o.foe then positions(o, list, o.tune.lines, "counter") end end,
  setup = function(m)
    m.add("hold", {
      id = "line", zones = three(m, { "The first line", "The second line", "The third line" }, m.tune.take), retake = false,
      text = { "Take the three lines, one behind the other.", "Hold your three lines." },
      wins = { "You hold all three of the enemy's lines.", "The enemy has taken all three of your lines." },
    })
    m.add("survive", {
      id = "reserves", least = math.max(1, math.floor(m.brought(m.side) * m.tune.spent)),
      text = { "Keep enough of your army fit to go on.", false },
      loses = { "The enemy's attack has run out of people.", "Your reserves ran out before you had taken the third line." },
    })
  end,
  zone = function(m, z, side)
    if side == m.side and z.id == "second" and not m.own.counter then
      m.own.counter = W.now() + m.minutes(m.tune.counter)
      m.task("line").retake = nil
      if m.call(m.foe, "counter") > 0 then m.say(m.side == "allied" and "The enemy is counter-attacking" or "Your reserves are counter-attacking") end
    end
  end,
  tick = function(m) if m.own.counter and W.now() > m.own.counter then m.task("line").retake = false end end,
})

W.battle_type("storm_the_stronghold", {
  tune = T.storm_the_stronghold, strength = T.storm_the_stronghold.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    o.share(list, { { o.tune.inside[1], from = "objective_b" }, { o.tune.inside[2], from = o.name(o.side, "third") } })
  end,
  setup = function(m)
    local keep, high = m.place(m.side, "second"), QM.Camera.height()
    local x = keep.x + (m.side == "allied" and -1 or 1) * m.tune.gate
    local gates = { high * 0.3, high * 0.7 }
    m.wall(x, { { gates[1], 130 }, { gates[2], 130 } })
    for i, y in ipairs(gates) do
      m.clear(x - 70, y - 130, x + 70, y + 130)
      m.add_thing({ id = "gate" .. i, name = "Gate", side = m.foe, x = x, y = y, health = 900, image = "wh_map_gate", destroyed = "wh_map_gate_broken", size = 5, up = 0 })
    end
    local cx, cy = m.free(keep.x + (m.side == "allied" and 1 or -1) * 60, keep.y - 60, 90)
    m.dress("command_post", cx, cy)
    m.add_zone({ id = "keep", name = "The keep", at = keep, owner = m.foe, take = m.tune.take, locked = true })
    m.add("destroy", {
      id = "gate", things = { "gate1", "gate2" }, need = 1,
      text = { "Break through the wall at one of its two gates. Blasts are quickest, but anyone who stands at a gate undisturbed can do it.", "Keep them away from the two gates in your wall." },
    })
    deadline(m, m.tune.minutes, { "Hold out until help arrives.", "Take the keep before the enemy gets help." },
      { "You held the stronghold until help arrived.", "You ran out of time before you had the keep." })
  end,
  done = function(m, t)
    if t.id ~= "gate" then return end
    m.zone("keep").locked = nil
    m.say(m.side == "allied" and "There is a hole in the wall" or "They are through the wall")
    m.add("hold", {
      id = "keep", zones = { "keep" }, text = { "Take the keep.", "Don't lose the keep." },
      wins = { "You have taken the keep.", "The enemy has taken your keep." },
    })
  end,
})

-- The defenders are at two of the three bridges, and nobody knows which. The rest of them come when somebody is over.
W.battle_type("bridgehead", {
  tune = T.bridgehead, strength = T.bridgehead.strength, river = true,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local ways, w = { "north", "middle", "south" }, o.tune.watch
    table.remove(ways, W.rng("missions")(3))
    o.share(list, { { w[1], from = o.bank(o.foe, ways[1]) }, { w[2], from = o.bank(o.foe, ways[2]) }, { w[3], call = "over" } })
  end,
  setup = function(m)
    local over, high, d = m.river(), QM.Camera.height(), m.side == "allied" and 1 or -1
    local x = d == 1 and over.x1 + 40 or over.x0 - 40
    m.own.over = over
    m.add("reach", {
      id = "bank", place = { box = { math.min(x, x + d * m.tune.deep), 30, math.max(x, x + d * m.tune.deep), high - 30 } }, name = "The far bank",
      need = math.ceil(m.brought(m.side) * m.tune.over), seconds = m.minutes(m.tune.dig_in),
      text = { "Get two fifths of your force over one of the three bridges, and stay there until it has dug in. The enemy can only cover two of them.",
        "Don't let two fifths of their force dig in on your side of the river. You can only cover two of the three bridges." },
      wins = { "You have dug in on the far bank.", "The enemy has dug in on your side of the river." },
      loses = { "The enemy has too few people left to hold a bank.", "You have too few people left to hold the far bank." },
    })
    deadline(m, m.tune.minutes, { "Hold out until the bridges are blown.", "Be over before the enemy blows the bridges." },
      { "The bridges are blown, and nobody is over.", "The enemy has blown the bridges." })
  end,
  tick = function(m)
    if m.own.called or #m.within(m.side, m.task("bank").place) < m.tune.few then return end
    m.own.called = true
    if m.call(m.foe, "over") > 0 then m.say(m.side == "allied" and "You are over. Their reserves are coming" or "They are over. Your reserves are coming") end
  end,
  goals = function(m, side, goal)
    if side == m.side then return m.over_by(side, goal, m.own.over) end
    -- Two of the bridges, and whoever has got over.
    local box = m.task("bank").place.box
    m.hunt(goal, "over", m.within(m.side, { box = box }), m.place(side, "edge").x, 4)
  end,
})

local COLUMNS, ROWS = { "first", "second", "third" }, { "north", "middle", "south" }
W.battle_type("street_by_street", {
  tune = T.street_by_street, strength = T.street_by_street.strength,
  deal = function(o, side, list) if side == o.foe then positions(o, list, o.tune.held) end end,
  setup = function(m)
    local ids, high = {}, QM.Camera.height()
    for c, column in ipairs(COLUMNS) do
      local x = m.place(m.side, column).x
      for r = 1, 3 do
        local function block(dc, dr) return COLUMNS[c + dc] and ROWS[r + dr] and COLUMNS[c + dc] .. ROWS[r + dr] or nil end
        local links = {}
        for _, id in pairs({ block(-1, 0) or m.side, block(1, 0) or m.foe, block(0, -1) or false, block(0, 1) or false }) do if id then links[#links + 1] = id end end
        ids[#ids + 1] = block(0, 0)
        m.add_zone({
          id = block(0, 0), name = "Block " .. #ids, at = { box = { x - 550, (r - 1) * high / 3 + 10, x + 550, r * high / 3 - 10 } },
          owner = m.foe, take = m.tune.take, links = links,
        })
      end
    end
    m.add("hold", {
      id = "blocks", zones = ids,
      text = { "Take all nine blocks. You can only take one that lies beside a block you hold.", "Don't let them have all nine blocks." },
      wins = { "The whole town is yours.", "The enemy has the whole town." },
    })
    deadline(m, m.tune.minutes, { "Hold out until they give up.", "Take the town before your time is up." },
      { "The enemy ran out of time, and the town is still yours.", "You ran out of time before you had the whole town." })
  end,
  -- Whoever is driven out leaves mines behind, but none under anybody's feet.
  zone = function(m, z, side, from)
    if side ~= m.side or from ~= m.foe then return end
    local rng = W.rng("missions")
    if rng() > m.tune.mines then return end
    for _ = 1, 4 do
      local x, y = z.box[1] + rng(z.box[3] - z.box[1]), z.box[2] + rng(z.box[4] - z.box[2])
      local near = false
      W.army.near(x, y, 130, function() near = true return true end)
      if not near then
        placeMine2(x, y, "APMine")
        player.mineField[#player.mineField].faction = from
      end
    end
  end,
})

W.battle_type("trench_raid", {
  tune = T.trench_raid, strength = T.trench_raid.strength, night = true,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local s = o.tune.held
    o.share(list, { { s[1], from = o.name(o.side, "second") }, { s[2], from = o.name(o.side, "first") }, { s[3], call = "alarm" } })
  end,
  setup = function(m)
    local trench = m.place(m.side, "second")
    m.add_item({ id = "orders", name = "The case with their orders", picture = "order_case", x = trench.x, y = trench.y })
    m.add("sneak", { id = "unseen", text = { "Stay out of their sight, and don't shoot. Nobody there sees what is behind him.", false } })
    m.add("carry", {
      id = "orders", items = { "orders" }, place = "edge", name = "Your lines",
      text = { "Fetch the case with their orders and bring it back to your own edge of the map.", "The enemy is after the case with your orders. Don't let them take it home." },
      wins = { "You have the enemy's orders.", "The enemy got away with your orders." },
    })
    deadline(m, m.tune.minutes, { "Keep the case until it gets light.", "Get back before it gets light." },
      { "It is light, and you still have your orders.", "It got light before you were back with the orders." })
  end,
  failed = function(m, t)
    if t.id ~= "unseen" then return end
    m.say(m.side == "allied" and "They have given the alarm" or "The alarm has been given")
    m.call(m.foe, "alarm")
  end,
})

-- The defenders can shut the doors to the deck in front of the fight, or let the air out of the one that has been lost.
local DECKS = { "first", "second", "third" }
local function front(m)
  for i, id in ipairs(DECKS) do if m.zone(id).owner == m.foe then return i end end
end
local function shut(m)
  local i = front(m)
  if not i or (m.own.shut_again or 0) > W.now() then return false end
  m.zone(DECKS[i]).locked, m.zone(DECKS[i]).note = true, "doors shut"
  W.decks.shut(DECKS[i], true)
  m.own.shut, m.own.shut_till, m.own.shut_again = i, W.now() + m.tune.shut, W.now() + m.tune.shut + m.tune.again
  m.say("The doors to " .. m.zone(DECKS[i]).name:gsub("^The ", "the ") .. " are shut")
end
local function vent(m)
  local i = front(m)
  if not i or i == 1 or (m.own.air_again or 0) > W.now() then return false end
  m.own.air, m.own.air_from, m.own.air_again = i - 1, W.now() + m.tune.warn, W.now() + m.tune.warn + m.tune.air + m.tune.again
  m.say("The air is going out of " .. m.zone(DECKS[i - 1]).name:gsub("^The ", "the ") .. ". Everybody out!")
end
-- Where there is no air: the whole deck on a ship with several, and else what lies round the place.
local function airless_at(m)
  local at = m.place(m.side, DECKS[m.own.air])
  local ship = W.decks.on()
  if ship and #ship.decks > 1 then
    local deck = W.decks.of(at.y)
    return function(_, y) return W.decks.of(y) == deck end, ship.decks[deck]
  end
  return function(x) return math.abs(x - at.x) < 700 end, { x0 = at.x - 700, x1 = at.x + 700, y0 = 0, y1 = QM.Camera.height() }
end
local function defends(m) return m.foe == "allied" end
W.battle_type("boarding_action", {
  tune = T.boarding_action, strength = T.boarding_action.strength, on = T.boarding_action.on,
  deal = function(o, side, list) if side == o.foe then positions(o, list, o.tune.held) end end,
  setup = function(m)
    m.add("hold", {
      id = "decks", zones = three(m, { "The hangar deck", "The gun deck", "The bridge" }, m.tune.take),
      text = { "Fight your way through the hangar deck and the gun deck to the bridge.", "Keep them off the bridge. You can shut the doors, or let the air out of a deck you have lost." },
      wins = { "The bridge is yours, and so is the ship.", "The enemy has your bridge." },
    })
    deadline(m, (m.tune.on[W.state.battle.spec.map] or m.tune).minutes, { "Hold out until the lower decks are sealed.", "Get to the bridge before the crew seals it off." },
      { "The lower decks are sealed, and the ship is still yours.", "The crew has sealed off the bridge." })
  end,
  tick = function(m, dt)
    local own, now = m.own, W.now()
    if own.shut and now > own.shut_till then
      local z = m.zone(DECKS[own.shut])
      W.decks.shut(DECKS[own.shut], false)
      z.locked, z.note, own.shut = nil, nil, nil
      m.say("The doors are open")
    end
    if own.air and now > own.air_from then
      local airless = airless_at(m)
      for _, s in ipairs({ unpack(W.army.all("allied")) }) do if airless(s.x, s.y) then W.army.hurt(s, m.tune.hurt * dt, { kind = "gas", paced = true }) end end
      for _, s in ipairs({ unpack(W.army.all("axis")) }) do if airless(s.x, s.y) then W.army.hurt(s, m.tune.hurt * dt, { kind = "gas", paced = true }) end end
      if now > own.air_from + m.tune.air then own.air = nil end
    end
    -- The machine shuts a door when somebody is at it, and lets out the air when enough of them stand in a deck and none of its own.
    if m.machine(m.foe) and front(m) then
      local z = m.zone(DECKS[front(m)])
      if z.by == m.side and z.got > z.take * 0.5 then shut(m) end
      local lost = front(m) > 1 and m.zone(DECKS[front(m) - 1])
      if lost and lost.n[m.side] >= 6 and lost.n[m.foe] == 0 then vent(m) end
    end
  end,
  draw = function(m)
    if not m.own.air then return end
    local _, box = airless_at(m)
    love.graphics.setColor(0.6, 0.85, 1, 0.1 + 0.05 * math.sin(W.now() * 6))
    love.graphics.rectangle("fill", box.x0, box.y0, box.x1 - box.x0, box.y1 - box.y0)
  end,
  buttons = {
    { id = "doors", label = "Shut the doors", text = "Nobody can take the next deck while its doors are shut.",
      shown = function(m) return defends(m) and front(m) ~= nil and (m.own.shut_again or 0) < W.now() end, press = shut },
    { id = "air", label = "Let the air out", text = "Everybody on the last deck you lost is hurt for some seconds, your own people too.",
      shown = function(m) return defends(m) and (front(m) or 1) > 1 and (m.own.air_again or 0) < W.now() end, press = vent },
  },
})

local LANDED = { "north", "landing", "south" }
W.battle_type("drop_assault", {
  tune = T.drop_assault, strength = T.drop_assault.strength,
  deal = function(o, side, list)
    if side == o.side then
      o.share(list, { { 0.34, from = "landing" }, { 0.33, from = o.flank(o.side, "north", 0.45, 0.6) }, { 0.33, from = o.flank(o.side, "south", 0.45, 0.6) } })
    else o.share(list, { { 0.4, from = o.name(o.side, "third") }, { 0.4, from = o.name(o.side, "first") }, { 0.2 } }) end
  end,
  setup = function(m)
    local x = m.along(m.side, 0.52)
    local north, south = m.place(m.side, "flank_north"), m.place(m.side, "flank_south")
    m.add_zone({ id = "north", name = "The northern landing zone", at = { x = x, y = north.y, r = 230 }, owner = m.side, take = m.tune.take })
    m.add_zone({ id = "landing", name = "The middle landing zone", at = "landing", owner = m.side, take = m.tune.take })
    m.add_zone({ id = "south", name = "The southern landing zone", at = { x = x, y = south.y, r = 230 }, owner = m.side, take = m.tune.take })
    m.add_zone({ id = "centre", name = "The ground between them", at = "second", owner = m.foe, take = m.tune.take })
    m.add("hold", {
      id = "join", zones = { "north", "landing", "south", "centre" }, seconds = m.minutes(m.tune.joined),
      text = { "Join your three landing zones: hold them and the ground between them.", "Don't let them join their landing zones. Keep one of them, or the ground between them." },
    })
    m.add("hold", {
      id = "foothold", zones = LANDED, need = 1, grace = m.minutes(m.tune.grace / 60), text = { false, "Take all three of their landing zones and keep them." },
      loses = { "The enemy has nowhere left to land.", "You have lost all your landing zones." },
    })
  end,
  done = function(m, t)
    if t.id ~= "join" then return end
    m.say(m.side == "allied" and "Your landing zones are joined. Now fight your way out" or "They have joined their landing zones")
    m.add_zone({ id = "first", name = "The rear position", at = "first", owner = m.foe, take = m.tune.take })
    m.add_zone({ id = "third", name = "The forward position", at = "third", owner = m.foe, take = m.tune.take })
    m.add("hold", {
      id = "out", zones = { "first", "third" }, need = 1,
      text = { "Fight your way out: take one of the two enemy positions.", "Keep both of your positions, or they are out." },
      wins = { "You have fought your way out of the landing zones.", "The enemy has fought its way out of its landing zones." },
    })
  end,
})

-- The leader is the one of the most points on the field, or somebody the force brings along for this.
local function pick_leader(m)
  local best, cost
  for _, g in ipairs(W.groups.all(m.foe)) do
    local s = g.leader and W.army.by_id(g.leader)
    if s and s.wh and s.wh.commander and W.army.fit(s) then return s end
    local unit = s and s.wh and W.units[s.wh.unit]
    if unit and (not cost or (unit.cost or 0) > cost) then best, cost = s, unit.cost or 0 end
  end
  -- Nobody leads anybody there: anyone will do.
  return best or W.army.all(m.foe)[1] or m.cars(m.foe)[1]
end
W.battle_type("decapitation", {
  tune = T.decapitation, strength = T.decapitation.strength,
  deal = function(o, side, list)
    if side == o.foe then o.share(list, { { o.tune.guard[1], from = o.name(o.side, "third") }, { o.tune.guard[2], from = o.name(o.side, "second") } }) end
  end,
  setup = function(m)
    local s = pick_leader(m)
    m.own.leader = s.id
    m.add("kill", {
      id = "leader", who = { s.id }, name = s.name,
      text = { "Kill " .. m.called(s) .. ", their leader.", "They have come for " .. m.called(s) .. ". Keep your leader alive." },
      wins = { m.called(s, true) .. " is out of the fight.", m.called(s, true) .. " is out of the fight, and your army has no leader." },
    })
    m.add("sneak", { id = "unseen", text = { "Get close before anybody notices you. Once they know, " .. m.called(s) .. " will run.", false } })
    m.add("survive", {
      id = "hunters", least = math.max(1, math.floor(m.brought(m.side) * m.tune.least)), text = { false, false },
      loses = { "Too few of the enemy are left to be a danger to your leader.", "You have too few people left to go on with the hunt." },
    })
  end,
  failed = function(m, t)
    if t.id ~= "unseen" then return end
    m.say(m.side == "allied" and "They know you are here" or "The enemy is after your leader")
    m.add("escort", {
      id = "escape", side = m.foe, who = { m.own.leader }, place = "edge", leaves = true, alone = m.machine(m.foe) and "always" or nil, wait = m.minutes(m.tune.ready),
      text = { "Your leader's transport is ready. Get him off your edge of the map.", "Their leader is running for the edge of the map. Stop him." },
      wins = { "Your leader got away.", "The enemy's leader got away." },
    })
  end,
})
