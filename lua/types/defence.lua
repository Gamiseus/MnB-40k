-- The types of battle under Defence. "You" in the design is the side whose task it is, m.side here, and it can be either.
local W = MnB40k

-- The numbers. strength: how many times its points the machine brings when the task is its own, and when it is the player's.
-- Minutes are those of a battle of 600 points, and a smaller one has less time (m.minutes). Shares are of the force that is there.
-- waves: into how many parts the machine's attack is cut, and every: the minutes between two of them.
local T = {
  hold_the_line = { strength = { 0.8, 1.2 }, minutes = 10, waves = 6, every = 1.5, need = 2, grace = 45, take = 12, stand = { 0.35, 0.35, 0.3 } },
  last_stand = { strength = { 0.5, 1.5 }, minutes = 10, waves = 4, every = 1.5, more = 0.3 },
  rearguard = { strength = { 0.7, 1.4 }, minutes = 15, waves = 3, every = 2.5, take = 15, wide = 420, lines = { 0.8, 0.6, 0.4, 0.2 } },
  relief = { strength = { 0.9, 1.1 }, inside = 0.3, ring = 0.3, closes = 1.5, meet = 0.4, stay = 3, near = 260, few = 8 },
  siege = { strength = { 0.7, 1.6 }, assaults = 3, quiet = 1.5, longest = 4, broken = 0.25, grace = 30, take = 20 },
  evacuation = { strength = { 0.8, 1.4 }, people = 30, each = 20, saved = 0.6, seats = 10, board = 2, away = 60, grace = 20, take = 10, waves = 5, every = 1 },
  night_watch = { strength = { 0.7, 1.4 }, minutes = 10, waves = 5, every = 1.8, lamps = 4, health = 160, light = 300 },
  hold_the_breach = { strength = { 0.8, 1.5 }, minutes = 6, lost = 0.75, waves = 4, every = 1.2, take = 8 },
}

-- An attack in waves. Each comes on somewhere else, never twice in a row at the same place. A player who attacks has all he brought at once.
local FROM = { false, "north", "south" }
local function waves(o, list, n, every)
  local parts, last = {}, 1
  for i = 1, n do
    local from
    if i > 1 then
      last = (last + W.rng("waves")(2) - 1) % 3 + 1
      from = FROM[last] and o.flank(o.foe, FROM[last], 0.02, 0.14) or nil
    end
    parts[i] = { 1 / n, at = o.minutes((i - 1) * every), from = from }
  end
  o.share(list, parts)
end
local function attack(o, side, list)
  if side == o.foe and o.machine(side) then waves(o, list, o.tune.waves, o.tune.every) return true end
end
-- Those who defend stand where they will be needed.
local function stand(o, side, list, places, shares)
  if side ~= o.side then return end
  local parts = {}
  for i, name in ipairs(places) do parts[i] = { shares and shares[i] or 1 / #places, from = o.name(o.side, name) } end
  o.share(list, parts)
end
local function last_until(m, minutes, text, wins)
  return m.add("survive", { id = "time", seconds = m.minutes(minutes), least = 0, text = text, wins = wins })
end

W.battle_type("hold_the_line", {
  tune = T.hold_the_line, strength = T.hold_the_line.strength,
  deal = function(o, side, list)
    if not attack(o, side, list) then stand(o, side, list, { "second", "third", "first" }, o.tune.stand) end
  end,
  setup = function(m)
    for i, id in ipairs({ "first", "second", "third" }) do
      m.add_zone({ id = id, name = "Position " .. i, at = id, owner = m.side, take = m.tune.take })
    end
    m.add("hold", {
      id = "line", zones = { "first", "second", "third" }, need = m.tune.need, grace = m.tune.grace, seconds = m.minutes(m.tune.minutes),
      text = { "Hold at least two of your three positions until the attack is over.", "Take two of their three positions and keep them for three quarters of a minute." },
      wins = { "You held the line.", "The enemy held out against you." },
      loses = { "The enemy has lost two of the three positions.", "You have lost two of your three positions." },
    })
  end,
})

-- However long it lasts, it ends with nobody left, or with a withdrawal. It is won from the hour on that the design asks for.
W.battle_type("last_stand", {
  tune = T.last_stand, strength = T.last_stand.strength,
  deal = function(o, side, list)
    if not attack(o, side, list) then stand(o, side, list, { "second", "first" }, { 0.7, 0.3 }) end
  end,
  setup = function(m)
    m.own.till = m.minutes(m.tune.minutes)
    m.add("survive", {
      id = "stand", counts = true,
      text = { "Last as long as you can. Every minute saves more of the people behind you.", "Break them, and quickly. Every minute they last helps the people behind them." },
    })
    m.add("survive", { id = "enough", least = 0, seconds = m.own.till, text = { "Give the first of them time to get away.", "Finish it before the first of them get away." } })
  end,
  done = function(m, t)
    if t.id ~= "enough" then return end
    if m.machine(m.side) then return m.over(m.side, { "", "They lasted long enough for the people behind them to get away." }) end
    m.say("The first of them are away. Everything you hold on for now is more")
  end,
  -- There is no end to them.
  tick = function(m)
    m.count("lasted", math.floor(W.now()))
    if m.machine(m.foe) and m.waiting(m.foe) == 0 and m.fit(m.foe) < m.size / 25 then m.troops(m.foe, math.floor(m.size * m.tune.more)) end
  end,
  gone = function(m, side)
    if side ~= m.side then return end
    local enough = m.task("enough").state == "done"
    return enough and m.side or m.foe, enough and { "You lasted long enough for the people behind you to get away.", "They lasted long enough." }
      or { "You broke them before anybody behind them got away.", "You didn't last long enough for the people behind you to get away." }
  end,
})

W.battle_type("rearguard", {
  tune = T.rearguard, strength = T.rearguard.strength,
  deal = function(o, side, list)
    if not attack(o, side, list) then stand(o, side, list, { "third", "second", "first" }, { 0.4, 0.3, 0.3 }) end
  end,
  setup = function(m)
    local ids, high = {}, QM.Camera.height()
    for i, share in ipairs(m.tune.lines) do
      local x = m.along(m.side, share)
      ids[i] = "line" .. i
      m.add_zone({
        id = ids[i], name = "Line " .. i, at = { box = { x - m.tune.wide / 2, 20, x + m.tune.wide / 2, high - 20 } }, owner = m.side, take = m.tune.take,
        links = { "line" .. i - 1, "line" .. i + 1, i == 1 and m.foe or i == 4 and m.side or nil },
      })
    end
    m.add("hold", {
      id = "lines", side = m.foe, zones = ids, retake = false,
      text = { "Take their four lines, one after the other.", "Keep them from taking all four of your lines. Fall back when you have to." },
      wins = { "You are past the last of their lines.", "The enemy is past the last of your lines." },
    })
    m.add("survive", {
      id = "time", seconds = m.minutes(m.tune.minutes), least = 0,
      text = { "Win time for your army, and lose as few as you can.", "Get through before their army is away." },
      wins = { "Your army is away.", "Their army is away, and you never got through." },
    })
  end,
  tick = function(m) m.count("saved", math.floor(100 * (m.fit(m.side) + m.waiting(m.side)) / math.max(1, m.brought(m.side)))) end,
})

W.battle_type("relief", {
  tune = T.relief, strength = T.relief.strength,
  deal = function(o, side, list)
    local s = side == o.side and o.tune.inside or o.tune.ring
    -- The machine's ring closes a little later, or a small garrison is gone before anybody can do anything.
    local late = o.machine(side) and o.minutes(o.tune.closes) or nil
    if side == o.side then o.share(list, { { 1 - s }, { s, from = o.name(o.side, "third") } })
    else o.share(list, { { s, from = "objective_b" }, { (1 - s) / 2, at = late, from = o.flank(o.side, "north", 0.6, 0.75) }, { (1 - s) / 2, at = late, from = o.flank(o.side, "south", 0.6, 0.75) } }) end
  end,
  setup = function(m)
    local fort, garrison, column = m.place(m.side, "third"), {}, {}
    for _, s in ipairs(W.army.all(m.side)) do table.insert((s.x - fort.x) ^ 2 + (s.y - fort.y) ^ 2 < 700 ^ 2 and garrison or column, s.id) end
    fort.r = m.tune.near
    -- A small army has no group to spare for one of the two, or only somebody by himself for the garrison.
    local line = W.armies[W.side(m.side).army].roles.line
    local lacks = m.tune.few - #garrison
    if lacks > 0 then for _, id in ipairs((m.put(m.side, { { line, lacks } }, fort.x, fort.y))) do garrison[#garrison + 1] = id end end
    if #column == 0 then column = m.put(m.side, { { line, m.tune.few } }, m.along(m.side, -0.02), QM.Camera.height() / 2) end
    m.add("reach", {
      id = "meet", who = column, place = fort, name = "Your garrison", need = math.ceil(#column * m.tune.meet), seconds = m.minutes(m.tune.stay),
      text = { "Get two fifths of the column through to your garrison, and stay there with it until the way is safe.", "Keep the two halves of their army apart." },
      wins = { "The column has reached the garrison.", "The enemy's column has reached the garrison." },
      loses = { "Too few of the column are left to reach the garrison.", "Too few of your column are left to reach the garrison." },
    })
    m.add("survive", {
      id = "garrison", who = garrison, least = 1, text = { "Your garrison has to hold out until then.", "Or finish off the garrison." },
      loses = { "The garrison has fallen.", "Your garrison has fallen." },
    })
  end,
})

-- Three assaults. Each is over when most of it is gone, or has had its time, and then it is quiet for a while.
local function begin_assault(m)
  local own = m.own
  own.n, own.from, own.quiet = (own.n or 0) + 1, W.now(), nil
  if not m.machine(m.foe) then
    -- A player's force comes whole, and he has three goes at it.
    own.size = m.fit(m.foe) + m.waiting(m.foe)
  else own.size = m.call(m.foe, "assault" .. own.n) + m.fit(m.foe) end
  m.task("assaults").got = own.n - 1
  m.say(m.side == "allied" and "Assault " .. own.n .. " of " .. m.tune.assaults .. " is coming" or "Your assault " .. own.n .. " of " .. m.tune.assaults .. " begins")
end
W.battle_type("siege", {
  tune = T.siege, strength = T.siege.strength,
  deal = function(o, side, list)
    if side == o.side then return stand(o, side, list, { "second", "first" }, { 0.75, 0.25 }) end
    if not o.machine(side) then return end
    local parts = {}
    for i = 1, o.tune.assaults do parts[i] = { i / 6, call = "assault" .. i, from = i > 1 and o.flank(o.foe, i == 2 and "north" or "south", 0.02, 0.14) or nil } end
    o.share(list, parts)
  end,
  setup = function(m)
    local camp = m.add_zone({ id = "keep", name = "The camp", at = "second", owner = m.side, take = m.tune.take })
    for i, d in ipairs({ { -60, -90 }, { -150, 100 } }) do
      local x, y = m.free(camp.x + (m.side == "allied" and 1 or -1) * d[1], camp.y + d[2], 100)
      m.dress(i == 1 and "camp_tents" or "food_stores", x, y, { destroyed = i == 2 and "food_stores_burnt" })
    end
    m.add("hold", {
      id = "keep", zones = { "keep" }, grace = m.tune.grace,
      text = { "Don't lose your camp. No supplies get through to you.", "Take their camp and keep it for half a minute." },
      loses = { "The besieged have lost their camp.", "You have lost your camp." },
    })
    m.add("work", {      -- without spots: tick counts the assaults
      id = "assaults", spots = {}, need = m.tune.assaults, seconds = 1,
      text = { "Beat off three assaults.", "You have three assaults to do it." },
      wins = { "You have beaten off all three assaults.", "Your third assault has failed." },
    })
    m.own.quiet = W.now() + m.minutes(m.tune.quiet) * 0.5
  end,
  tick = function(m)
    local own = m.own
    -- Nothing gets through: what the besieged could spend at the start is all there is.
    if W.cards then
      own.purse = math.min(own.purse or 1e9, (W.cards.has(m.side)))
      if W.cards.has(m.side) > own.purse then W.cards.spend(m.side, W.cards.has(m.side) - own.purse) end
    end
    if own.quiet then
      if W.now() >= own.quiet then begin_assault(m) end
    else
      local left, over = m.fit(m.foe) + (m.machine(m.foe) and 0 or m.waiting(m.foe)), W.now() - own.from
      if over > 15 and (left <= own.size * m.tune.broken or over > m.minutes(m.tune.longest)) then
        m.task("assaults").got = own.n
        if own.n < m.tune.assaults then
          own.quiet = W.now() + m.minutes(m.tune.quiet)
          m.say(m.side == "allied" and "That was assault " .. own.n .. ". Make use of the quiet" or "Your assault has failed. Get ready for the next one")
        end
      end
    end
  end,
  -- Between two assaults the machine's people keep away from the camp.
  goals = function(m, side, goal)
    if side == m.foe and m.own.quiet then
      local x = m.along(m.foe, 0.12)
      goal({ id = "camp", x = x, y = QM.Camera.height() / 2, r = 300, act = "go", weight = 60 })
    end
  end,
})

local FLIGHT = 5          -- seconds in which a ship is seen to come down or to go
-- The people who wait are a number at the pad. A ship takes them on while no enemy stands on the pad, and goes when it is told to.
local function ship_leaves(m)
  local own = m.own
  if own.ship ~= "here" or own.aboard == 0 then return false end
  own.gone, own.aboard, own.ship, own.back, own.off = own.gone + own.aboard, 0, "away", W.now() + m.minutes(m.tune.away / 60), W.now()
  m.count("rescued", own.gone)
  m.task("people").got = own.gone
  m.say(own.gone .. " of " .. own.all .. " are away")
end
W.battle_type("evacuation", {
  tune = T.evacuation, strength = T.evacuation.strength,
  deal = function(o, side, list)
    if not attack(o, side, list) then stand(o, side, list, { "landing", "second" }, { 0.6, 0.4 }) end
  end,
  setup = function(m)
    local all = math.floor(m.tune.people + m.size / m.tune.each)
    m.own.all, m.own.left, m.own.gone, m.own.aboard, m.own.ship, m.own.back = all, all, 0, 0, "away", W.now() + 20
    m.add_zone({ id = "pad", name = "The landing pad", at = "landing", owner = m.side, take = m.tune.take, up = 120 })
    m.add("work", {      -- without spots: the ships count for it
      id = "people", spots = {}, seconds = 1, need = math.ceil(all * m.tune.saved),
      text = { "Get enough of the people away. You decide when a ship leaves.", "Don't let them get too many people away." },
      wins = { "Most of the people are away.", "The enemy got most of the people away." },
    })
    m.add("hold", {
      id = "pad", zones = { "pad" }, grace = m.tune.grace, text = { "Hold the landing pad.", "Take the landing pad." },
      loses = { "The enemy has lost the landing pad, with people still waiting.", "You have lost the landing pad, with people still waiting." },
    })
  end,
  tick = function(m, dt)
    local own, pad = m.own, m.zone("pad")
    if own.ship == "away" then
      if W.now() >= own.back then
        own.ship = "here"
        if m.side == "allied" then m.say("A ship is down") end
      end
      return
    end
    if pad.n[m.foe] == 0 and pad.owner == m.side and own.left > 0 and own.aboard < m.tune.seats then
      own.boarding = (own.boarding or 0) + dt / m.tune.board
      local n = math.min(math.floor(own.boarding), own.left, m.tune.seats - own.aboard)
      own.boarding, own.aboard, own.left = own.boarding - n, own.aboard + n, own.left - n
    end
    if m.machine(m.side) and (own.aboard == m.tune.seats or own.left == 0 or own.aboard > 0 and pad.n[m.foe] > pad.n[m.side]) then ship_leaves(m) end
  end,
  draw = function(m)
    local pad, own = m.zone("pad"), m.own
    m.picture("landing_pad", pad.x, pad.y)
    m.crowd(pad.x - 210, pad.y + 140, own.left, m.civilians(W.side(m.side).army))
  end,
  -- It comes down over their heads in its last seconds, and goes the same way.
  above = function(m)
    local g, pad, own = love.graphics, m.zone("pad"), m.own
    local high = own.ship == "here" and 0 or math.min(own.back - W.now(), own.off and W.now() - own.off or 99) / FLIGHT
    if high >= 1 then return end
    local leaves = own.ship ~= "here" and own.off and W.now() - own.off < FLIGHT
    local x, y = pad.x + (leaves and 1 or -1) * high * high * 900, pad.y - high * 260
    if high > 0 then
      g.setColor(0, 0, 0, 0.3)
      g.ellipse("fill", pad.x + (x - pad.x), pad.y + 30 + high * 60, 130, 62)
    end
    m.picture("lander", x, y, 0, 1 + 0.35 * high)
    if own.ship ~= "here" then return end
    g.setFont(W.ui.font(16, true))
    g.setColor(0, 0, 0, 0.75)
    g.rectangle("fill", pad.x - 46, pad.y + 92, 92, 24)
    g.setColor(1, 0.92, 0.6)
    g.printf(own.aboard .. " of " .. m.tune.seats, pad.x - 46, pad.y + 95, 92, "center")
  end,
  buttons = {
    { id = "ship", label = "Send the ship off", text = "It leaves with whoever is on board, and the next one takes a while to come.",
      shown = function(m) return m.side == "allied" and m.own.ship == "here" end, press = ship_leaves },
  },
})

W.battle_type("night_watch", {
  tune = T.night_watch, strength = T.night_watch.strength, night = "dusk",
  deal = function(o, side, list)
    if not attack(o, side, list) then stand(o, side, list, { "second" }) end
  end,
  setup = function(m)
    local at, ids = m.place(m.side, "second"), {}
    for i = 1, m.tune.lamps do
      local a = (i - 0.5) * 2 * math.pi / m.tune.lamps
      ids[i] = "lamp" .. i
      m.add_thing({ id = ids[i], name = "Lamp", side = m.side, x = at.x + math.cos(a) * 520, y = at.y + math.sin(a) * 330, health = m.tune.health, lamp = m.tune.light,
        image = "wh_map_work_lamp", destroyed = "wh_map_work_lamp_broken", size = 5, up = 50 })
    end
    m.add("destroy", {
      id = "lamps", side = m.foe, things = ids,
      text = { "Put out all of their lamps.", "Don't let them put out all of your lamps." },
      wins = { "All of their lights are out.", "All of your lights are out." },
    })
    last_until(m, m.tune.minutes, { "Last until dawn.", "It has to be done before dawn." }, { "Dawn has come, and there is still a light.", "Dawn has come, and they still have a light." })
  end,
  broken = function(m, t) m.say(t.side == "allied" and "One of your lamps is out" or "One of their lamps is out") end,
})

W.battle_type("hold_the_breach", {
  tune = T.hold_the_breach, strength = T.hold_the_breach.strength,
  deal = function(o, side, list)
    if not attack(o, side, list) then stand(o, side, list, { "second", "first" }, { 0.75, 0.25 }) end
  end,
  setup = function(m)
    local at = m.place(m.side, "second")
    local x = at.x + (m.side == "allied" and 1 or -1) * (at.r + 60)
    m.wall(x, { { at.y, 190 } })
    for _, d in ipairs({ -165, 165 }) do m.dress("rubble", x, at.y + d, { flat = true, turn = d }) end          -- what it was
    m.add_zone({ id = "breach", name = "The breach", at = at, owner = m.side, take = m.tune.take })
    m.add("hold", {
      id = "close", zones = { "breach" }, seconds = m.minutes(m.tune.minutes),
      text = { "Hold the breach until it is closed. The work stops while there is an enemy in it.", "Get into the breach. They can't close it while you are there." },
      wins = { "The breach is closed.", "They have closed the breach." },
    })
    m.add("hold", {
      id = "through", side = m.foe, zones = { "breach" }, seconds = m.minutes(m.tune.lost),
      text = { "Hold the breach until your whole army is through.", "If they hold the breach for long, their whole army is inside." },
      wins = { "Your army is through the breach.", "The enemy's army is through the breach." },
    })
  end,
})
