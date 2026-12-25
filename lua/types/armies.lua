-- The types of battle that belong to one army: five for the Guard, five for the Orks, five for the Tyranids. The task is always that
-- army's, m.side here, whoever leads it. Against it, m.foe, can be any army, its own too.
local W = MnB40k

-- The numbers. strength: how many times its points the machine brings when the task is its own, and when it is the player's.
-- Minutes are those of a battle of 600 points, and a smaller one has less time (m.minutes). Shares are of the force that is there.
local T = {
  the_big_push = { strength = { 1.2, 0.7 }, lines = { 0.35, 0.3, 0.35 }, take = 10, from = 0.08, speed = 26, halt = 30, out = 12, shells = 2, wide = 70, sheltered = 0.1, behind = 280, after = 7, least = 0.25 },
  hold_the_order = { strength = { 0.8, 1.3 }, minutes = 9, waves = 5, every = 1.5, take = 15, grace = 40 },
  count_the_living = { strength = { 1, 0.7 }, minutes = 12, each = 4, search = 5, home = 0.5, shells = 75 },
  tank_column = { strength = { 1, 1 }, tanks = 5, need = 3, ready = 2.5, clear = 6, near = 85, hunters = 2 },
  burn_the_fields = { strength = { 1, 1 }, burn = 14, need = 5, take = 50, enough = 4 },
  proppa_scrap = { strength = { 1, 1 }, fills = 3, louder = 2, again = 0.45, more = 0.3, comes = 4 },
  loot_run = { strength = { 1, 0.7 }, minutes = 8, crates = 14, need = 6, slower = 12, most = 5, trukks = 2, guards = 0.4, late = 2.5 },
  krump_da_boss = { strength = { 0.7, 0.7 }, health = 1200, ring = 170, joins = 24, blow = 45, gives_up = 8, others = 0.2 },
  build_it_bigger = { strength = { 0.9, 1.1 }, parts = 8, need = 5, minutes = 2, meks = 3, near = 150, watched = 220, runs = 1.2 },
  race = { strength = { 0.7, 0.7 }, racers = 3, need = 2, ready = 8, tough = 3 },
  consume = { strength = { 1, 1.8 }, minutes = 9, need = 100, each = 12, bodies = 1.4, burn = 8, near = 150, rippers = 8 },
  root_the_towers = { strength = { 0.9, 1.1 }, minutes = 6, need = 2, health = 2000, flames = 12, near = 260, flamers = 4 },
  vanguard = { strength = { 1, 0.8 }, minutes = 13, hunters = 3, guards = 4, call = 5, sure = 8 },
  drown_them = { strength = { 1, 1.7 }, minutes = 9, heavies = 200, times = 3, every = 0.5, take = 8 },
  birth = { strength = { 0.8, 1.1 }, minutes = 6, health = 900, waves = 4, every = 1.2, runs = 1.2 },
}

local function deadline(m, minutes, text, wins)
  return m.add("survive", { id = "time", side = m.foe, seconds = m.minutes(minutes) + 60 * m.mod("time", m.side), least = 0, text = text, wins = wins })
end
local function apart(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function dir(m) return m.side == "allied" and 1 or -1 end
local function pack(m, side) return W.armies[W.side(side).army] end
-- Spots on the map, { how far along it, how far down it from 0 to 1 }, moved to where nothing stands. room: how wide a thing it is for.
local function spots(m, list, room)
  local out = {}
  for i, p in ipairs(list) do
    local x, y = m.free(m.along(m.side, p[1]), QM.Camera.height() * p[2], room)
    out[i] = { x = x, y = y }
  end
  return out
end
-- The machine's attack in parts, one after another.
local function waves(o, side, list)
  if side ~= o.foe or not o.machine(side) then return end
  local parts, from = {}, { false, "north", "south" }
  for i = 1, o.tune.waves do
    local way = from[(i - 1) % 3 + 1]
    parts[i] = { 1 / o.tune.waves, at = o.minutes((i - 1) * o.tune.every), from = way and o.flank(o.foe, way, 0.02, 0.14) or nil }
  end
  o.share(list, parts)
end
local function held(o, side, list, shares)
  if side ~= o.foe then return end
  o.share(list, { { shares[1], from = o.name(o.side, "first") }, { shares[2], from = o.name(o.side, "second") }, { shares[3], from = o.name(o.side, "third") } })
end
-- Groups that only this file moves.
local function send(g, o) W.orks.kit.send(g, o, 1e6) end
-- What has been made in the battle is there, and has to last a little longer.
local function keep_it(m, id, x, y, text, wins, loses)
  local made = m.park(m.side, id, m.free(x, y, 90))
  m.count("made", id)
  m.add("survive", { id = "made", who = { made.id }, least = 1, seconds = m.minutes(m.tune.runs), text = text, wins = wins, loses = loses })
end

-- Astra Militarum. --------------------------------------------------------------------------------------------------------

-- The Big Push. The barrage lies on a line for a while and then moves on to the next one. Whoever holds a line is in its bunkers
-- until some seconds after that: he can't shoot, and shells hardly hurt him.
local LINES = { "first", "second", "third" }
local function shelter(m, i, on)
  for _, id in ipairs(m.own.bunkers[i]) do
    local s = W.army.by_id(id)
    if s then
      s.wh.mission = on and { sheltered = true } or nil
      local g = W.groups.of(s)
      if g then
        g.still = on and W.now() + 1e6 or nil
        W.groups.fire(g, on and "hold" or "will")
      end
      if on and W.army.fit(s) then
        W.army.busy(s, 0.9)
        if s.creature then Creatures.freeze(s, 0.9)
        else s.pinned, s.aim, s.state, s.stateTimer, s.actionTimer, s.targetx, s.targety = 1, 0, "pinned", 0.9, 1, s.x, s.y end
      end
    end
  end
end
W.battle_type("the_big_push", {
  tune = T.the_big_push, strength = T.the_big_push.strength,
  deal = function(o, side, list) held(o, side, list, o.tune.lines) end,
  setup = function(m)
    local own, tune = m.own, m.tune
    own.at, own.stage, own.bunkers, own.lifted = {}, 1, { {}, {}, {} }, {}
    for i, id in ipairs(LINES) do
      local p = m.place(m.side, id)
      own.at[i] = p.x
      m.add_zone({ id = id, name = "Line " .. i, at = id, owner = m.foe, take = tune.take, locked = true, note = "in their bunkers", links = { LINES[i - 1] or m.side, LINES[i + 1] or m.foe } })
    end
    for _, s in ipairs({ unpack(W.army.all(m.foe)) }) do
      for i, x in ipairs(own.at) do if math.abs(s.x - x) < 700 then table.insert(own.bunkers[i], s.id) break end end
    end
    own.x = m.along(m.side, tune.from)
    local long = math.abs(own.at[3] - own.x) / tune.speed + 3 * tune.halt
    m.add("hold", {
      id = "lines", zones = LINES, retake = false,
      text = { "Stay close behind your barrage and take the three lines. The enemy is in his bunkers until shortly after it has moved on.",
        "Hold your three lines. Your people are in their bunkers until the barrage has moved on." },
      wins = { "You are through all three lines.", "The enemy is through all three of your lines." },
    })
    m.add("survive", { id = "time", side = m.foe, least = 0, seconds = long + m.minutes(tune.after), text = { "Hold out until their shells have run out.", "Be through soon after the barrage is over." },
      wins = { "The push has come to nothing.", "The barrage is long over, and you aren't through." } })
    m.add("survive", { id = "enough", least = math.max(1, math.floor(m.brought(m.side) * tune.least)), text = { false, false },
      loses = { "Too few of the attackers are left.", "You have too few people left to go on." } })
  end,
  tick = function(m, dt)
    local own, tune, now = m.own, m.tune, W.now()
    if own.stage <= 3 then
      local to = own.at[own.stage]
      if own.wait then
        if now >= own.wait then
          m.zone(LINES[own.stage]).locked, m.zone(LINES[own.stage]).note = nil, nil
          own.lifted[own.stage], own.wait, own.stage = now, nil, own.stage + 1
          m.say(own.stage > 3 and "The barrage is over" or "The barrage moves on")
        end
      else
        own.x = own.x + dir(m) * tune.speed * dt
        if (own.x - to) * dir(m) >= 0 then own.x, own.wait = to, now + tune.halt end
      end
      if own.stage <= 3 then
        local rng = W.rng("missions")
        for _ = 1, tune.shells do
          W.cards.kit.drop(m.side, 1.2, "card_mortar", own.x + rng(2 * tune.wide) - tune.wide, 40 + rng(QM.Camera.height() - 80), { quiet = true })
        end
      end
    end
    for i = 1, 3 do
      if not own.lifted[i] or now < own.lifted[i] + tune.out then shelter(m, i, true)
      elseif not own["out" .. i] then
        own["out" .. i] = true
        shelter(m, i, false)
      end
    end
  end,
  goals = function(m, side, goal)
    local own = m.own
    if side == m.side and own.stage <= 3 then
      goal({ id = "follow", x = own.x - dir(m) * m.tune.behind, y = QM.Camera.height() / 2, r = QM.Camera.height() / 4, act = "go", weight = 5, moves = true })
    end
  end,
  draw = function(m)
    local own, g, high = m.own, love.graphics, QM.Camera.height()
    if own.stage > 3 then return end
    local x, w, d = own.x, m.tune.wide, dir(m)
    g.setColor(1, 0.35, 0.2, 0.14)
    g.rectangle("fill", x - w, 0, 2 * w, high)
    g.setColor(1, 0.45, 0.25, 0.7)
    g.setLineWidth(2)
    g.line(x - d * w, 0, x - d * w, high)
    for y = 60, high, 180 do g.polygon("fill", x - 14 * d, y - 16, x + 14 * d, y, x - 14 * d, y + 16) end
  end,
})

-- Hold the Order. The player's Guard may go, and then nobody stops it.
local function can_leave(m) return m.side == "allied" and not m.own.left end
W.battle_type("hold_the_order", {
  tune = T.hold_the_order, strength = T.hold_the_order.strength,
  deal = function(o, side, list)
    if side == o.side then return o.share(list, { { 0.7, from = o.name(o.side, "second") }, { 0.3, from = o.name(o.side, "first") } }) end
    waves(o, side, list)
  end,
  setup = function(m)
    m.add_zone({ id = "position", name = "The position", at = "second", owner = m.side, take = m.tune.take })
    m.add("hold", {
      id = "order", zones = { "position" }, grace = m.tune.grace, seconds = m.minutes(m.tune.minutes),
      text = { "Hold the position until the set time. The enemy will let you leave, but others are counting on you.", "Take their position before the time they were told to hold it until." },
      wins = { "You held the position for as long as you were ordered to.", "The enemy held out for as long as he was ordered to." },
      loses = { "The enemy has lost the position.", "You have lost the position before the time was up." },
    })
    m.count("left", false)
  end,
  buttons = {
    { id = "leave", label = "Leave the position", key = "p", text = "Your army goes back to its own edge of the map, and the enemy lets it. Your order isn't carried out.", shown = can_leave,
      press = function(m)
        if not can_leave(m) or not W.battle.withdraw() then return false end
        m.own.left = true
        m.count("left", true)
        local t = m.task("order")
        t.loses = nil
        m.close(t, "failed")
        W.state.sides[m.foe].machine = false
        for _, w in ipairs(W.state.battle.queue[m.foe]) do w.at = 1e9 end
        for _, g in ipairs(W.groups.all(m.foe)) do
          W.groups.stop(g)
          W.groups.fire(g, "hold")
        end
        m.say("They are letting you go")
      end },
  },
})

-- Count the Living. Whoever is found goes with those who found him, and doesn't shoot.
local RUINS = { { 0.35, 0.2 }, { 0.42, 0.8 }, { 0.55, 0.5 }, { 0.62, 0.18 }, { 0.7, 0.82 }, { 0.8, 0.45 } }
W.battle_type("count_the_living", {
  tune = T.count_the_living, strength = T.count_the_living.strength,
  deal = function(o, side, list) held(o, side, list, { 0.3, 0.4, 0.3 }) end,
  setup = function(m)
    local list, all, rng = spots(m, RUINS), 0, W.rng("missions")
    for _, p in ipairs(list) do
      p.name, p.n = "Somebody is calling", m.tune.each - 2 + rng(3)
      all = all + p.n
    end
    m.own.who, m.own.home, m.own.all, m.own.hidden = {}, 0, all, all
    m.add("work", { id = "search", spots = list, seconds = m.tune.search,
      text = { "Search the ruins for survivors. Somebody has to stay at each marked place for a moment.", "They are looking for survivors in the ruins." } })
    m.add("work", {      -- without spots: tick counts who is home
      id = "home", spots = {}, seconds = 1, need = math.ceil(all * m.tune.home),
      text = { "Lead the survivors off your own edge of the map.", "Don't let them get half of the survivors off their edge of the map." },
      wins = { "Most of the survivors are safe.", "The enemy got most of the survivors out." },
    })
    deadline(m, m.tune.minutes, { "Hold out until the shelling begins.", "Be gone before the shelling begins." },
      { "The shelling has begun, and hardly anybody got out.", "The shelling has begun, and most of the survivors are still there." })
  end,
  worked = function(m, t, i)
    local p, own = t.spots[i], m.own
    local ids, g = m.put(m.side, { { pack(m, m.side).campaign.gets.conscript, p.n } }, p.x, p.y)
    g.name = "Survivors"
    W.groups.fire(g, "hold")
    own.hidden = own.hidden - p.n
    for _, id in ipairs(ids) do own.who[#own.who + 1] = id end
    m.say(m.side == "allied" and "You have found " .. #ids .. " people alive" or "They have found some of the survivors")
  end,
  tick = function(m)
    local own, edge, left, time = m.own, m.place(m.side, "edge").box, {}, m.task("time")
    for _, id in ipairs(own.who) do
      local s = W.army.by_id(id)
      if s and W.army.fit(s) or s and s.wh.ride then
        if not s.wh.ride and s.x >= edge[1] and s.x <= edge[3] then
          W.battle.off(s)
          own.home = own.home + 1
        else left[#left + 1] = id end
      end
    end
    own.who, m.task("home").got = left, own.home
    m.count("rescued", own.home)
    if own.home + #left + own.hidden < m.task("home").need then
      return m.over(m.foe, { "Too few of the survivors are left.", "Too few of the survivors are left." })
    end
    -- The first shells fall wide of the mark.
    if time.seconds - time.got < m.tune.shells and W.now() >= (own.shell or 0) then
      local rng = W.rng("missions")
      if not own.shell then m.say("The first shells are falling") end
      own.shell = W.now() + 2 + rng(4)
      W.cards.kit.drop(m.foe, 2.5, "card_mortar", m.along(m.side, 0.3 + rng() * 0.6), 60 + rng(QM.Camera.height() - 120))
    end
  end,
  goals = function(m, side, goal)
    local p = m.place(m.side, "edge")
    if side == m.side then
      if m.own.who[1] then goal({ id = "home", x = math.max(40, math.min(player.endLine + 100, p.x)), y = QM.Camera.height() / 2, r = 200, act = "go", weight = 3, who = m.own.who }) end
      return
    end
    local found = {}
    for _, id in ipairs(m.own.who) do found[#found + 1] = W.army.by_id(id) end
    m.hunt(goal, "survivor", found, p.x, 2, 2)
  end,
})

-- Tank Column. Whatever is still on the road when the first tank gets there costs that tank.
local BLOCKS = { 0.28, 0.44, 0.6, 0.76 }
W.battle_type("tank_column", {
  tune = T.tank_column, strength = T.tank_column.strength,
  deal = function(o, side, list) held(o, side, list, { 0.3, 0.4, 0.3 }) end,
  setup = function(m)
    local middle, who, list = m.place(m.side, "road").y, {}, {}
    for i = 1, m.tune.tanks do who[i] = m.park(m.side, pack(m, m.side).campaign.units.tank, m.along(m.side, 0.02) - dir(m) * (i - 1) * 210, middle).id end
    for i, share in ipairs(BLOCKS) do
      local x = m.along(m.side, share)
      list[i] = { x = x, y = middle, name = i % 2 == 1 and "Mines" or "Wire" }
      -- They lie in wait beside it, and nobody but a player moves them.
      local _, g = m.put(m.foe, { { pack(m, m.foe).roles.at, m.tune.hunters } }, m.free(x + dir(m) * 180, middle + (i % 2 == 1 and -260 or 260)))
      if m.machine(m.foe) and g then g.still = W.now() + 1e6 end
    end
    m.add("work", { id = "road", spots = list, seconds = m.tune.clear, need = false,
      text = { "Clear the mines and the wire off the road before the tanks get there. Whatever is left costs you a tank.", "Keep them from clearing the road. Whatever is left on it costs them a tank." } })
    m.add("escort", {
      id = "tanks", who = who, need = m.tune.need, place = "far", leaves = true, all = true, alone = "always", wait = m.minutes(m.tune.ready), name = "The end of the road", them = "Your tanks",
      text = { "Get at least three of your five tanks to the end of the road. Once they are on their way they don't stop for anybody.", "Stop at least three of their five tanks." },
      wins = { "Enough of the tanks are through.", "Enough of the enemy's tanks are through." },
      loses = { "Too few of the enemy's tanks are left.", "Too few of the tanks are left." },
    })
  end,
  worked = function(m, t, i) if t.side == "allied" then m.say(t.spots[i].name == "Mines" and "The mines are cleared" or "The wire is cut") end end,
  tick = function(m)
    local tanks = m.task("tanks")
    m.count("arrived", tanks.got)
    for _, p in ipairs(m.task("road").spots) do
      for _, v in ipairs(p.done and {} or m.people(tanks)) do
        if not p.done and apart(v, p) < m.tune.near then
          p.done, p.hit = true, true
          if p.name == "Mines" then createExplosion(W.id("card_lobba"), p.x, p.y) end
          v.wh.blessed = nil
          W.vehicles.hurt(v, v.health + 1, { kind = "mine", pen = 3, paced = true, x = p.x, y = p.y })
          m.say(p.name == "Mines" and "A tank has hit a mine" or "A tank is stuck in the wire")
        end
      end
    end
  end,
  draw = function(m)
    local g = love.graphics
    for _, p in ipairs(m.task("road").spots) do
      if not p.done then
        for k = 0, 4 do
          local y = p.y + (k - 2) * 24
          if p.name == "Mines" then
            local x = p.x + (k % 2) * 30 - 15
            g.setColor(0.08, 0.08, 0.07)
            g.circle("fill", x, y, 10)
            g.setColor(0.42, 0.42, 0.3)
            g.circle("fill", x, y, 8)
            g.setColor(0.6, 0.2, 0.12)
            g.circle("fill", x, y, 3)
          else
            g.setLineWidth(2)
            g.setColor(0.13, 0.12, 0.11)
            g.circle("line", p.x - 9, y, 15)
            g.setColor(0.5, 0.48, 0.44)
            g.circle("line", p.x + 7, y + 6, 14)
          end
        end
      end
    end
  end,
})

-- Burn the Fields. Eight stores. The Guard burns them, and the others carry them off or eat them.
local STORES = { { 0.3, 0.22 }, { 0.34, 0.76 }, { 0.46, 0.45 }, { 0.5, 0.82 }, { 0.54, 0.18 }, { 0.62, 0.55 }, { 0.7, 0.22 }, { 0.72, 0.8 } }
W.battle_type("burn_the_fields", {
  tune = T.burn_the_fields, strength = T.burn_the_fields.strength,
  setup = function(m)
    local mine, theirs = spots(m, STORES, 70), {}
    for i, p in ipairs(mine) do
      p.name = "Stores"
      theirs[i] = { x = p.x, y = p.y, name = "Stores" }
    end
    m.add("work", {
      id = "burn", spots = mine, seconds = m.tune.burn, need = m.tune.need,
      text = { "Set fire to five of the eight stores before the enemy has got four of them. Somebody has to stay at each for a moment.", false },
      wins = { "There is nothing left there worth having.", "The enemy has burnt the stores." },
    })
    m.add("work", {
      id = "take", side = m.foe, spots = theirs, seconds = m.tune.take, need = m.tune.enough,
      text = { "Get four of the eight stores before they have burnt five. Somebody has to stay at each for a while.", false },
      wins = { "You have got enough of the stores.", "The enemy has got enough of the stores." },
    })
  end,
  worked = function(m, t, i)
    local p = t.spots[i]
    m.task(t.id == "burn" and "take" or "burn").spots[i].done = true
    m.own[i] = t.id
    m.count(t.id == "burn" and "burnt" or "taken", t.got)
    if t.id == "burn" then
      for k = 0, 4 do QM.Fire.start(p.x + math.cos(k * 1.26) * 34, p.y + math.sin(k * 1.26) * 26, { size = 7, time = 70 }) end
    end
    if t.side == "axis" then m.say(t.id == "burn" and "They have burnt some of the stores" or "The enemy has got some of the stores") end
  end,
  draw = function(m)
    local g = love.graphics
    for i, p in ipairs(m.task("burn").spots) do
      if m.own[i] ~= "take" then
        local burnt = m.own[i] == "burn"
        for k = 0, 5 do
          local x, y = p.x + (k % 3 - 1) * 40 - 17, p.y + math.floor(k / 3) * 34 - 32
          g.setColor(0.09, 0.08, 0.06)
          g.rectangle("fill", x - 2, y - 2, 38, 32)
          if burnt then g.setColor(0.15, 0.13, 0.12) elseif k % 2 == 0 then g.setColor(0.72, 0.6, 0.3) else g.setColor(0.6, 0.52, 0.36) end
          g.rectangle("fill", x, y, 34, 28)
          g.setColor(0, 0, 0, 0.25)
          g.rectangle("fill", x + 15, y, 4, 28)
        end
      end
    end
  end,
})

-- Orks. -------------------------------------------------------------------------------------------------------------------

-- Proppa Scrap. The bar fills faster here than in other battles, and more of them come as long as there is a fight.
W.battle_type("proppa_scrap", {
  tune = T.proppa_scrap, strength = T.proppa_scrap.strength,
  setup = function(m)
    m.own.last, m.own.sent, m.own.full = { allied = 0, axis = 0 }, { allied = 0, axis = 0 }, {}
    for _, side in ipairs({ m.side, m.foe }) do
      if W.side(side).army == "orks" then
        m.add("work", {      -- without spots: tick counts the bar
          id = "waaagh_" .. side, side = side, spots = {}, seconds = 1, need = m.tune.fills,
          text = { "Fill your Waaagh! bar three times. It fills up when your Orks fight, and faster when several mobs do it close together.", "The other mob wins if it fills its own bar three times first." },
          wins = { "Yours was the loudest Waaagh!, three times over.", "The other mob was louder than yours, three times over." },
        })
      end
    end
  end,
  tick = function(m)
    local own, tune = m.own, m.tune
    for _, side in ipairs({ m.side, m.foe }) do
      local t = m.task("waaagh_" .. side)
      if t then
        local bar, stage = W.orks.bar(side)
        local more = bar - own.last[side]
        if stage < 3 and more > 0 and more <= 3 then W.orks.add_to_bar(side, more * tune.louder) end
        own.last[side], stage = W.orks.bar(side)
        if stage == 3 and not own.full[side] then t.got = t.got + 1 end
        own.full[side] = stage == 3 or nil
      end
      if m.waiting(side) == 0 and own.sent[side] < tune.comes and m.fit(side) < tune.again * m.brought(side) / (1 + own.sent[side]) then
        own.sent[side] = own.sent[side] + 1
        m.troops(side, math.floor(m.size * tune.more))
        if side == "allied" then m.say("More of your people want to join in") end
      end
    end
  end,
  goals = function(m, _, goal)
    local p = m.place(m.side, "second")
    goal({ id = "scrap", x = p.x, y = p.y, r = p.r, act = "take", weight = 2 })
  end,
})

-- Loot Run. Whoever comes near a crate has it, also from the back of a Trukk. Each one makes him slower.
for n = 1, T.loot_run.most do QM.Buffs.define(W.id("laden_" .. n), { name = "Carrying loot", move_bonus = -T.loot_run.slower * n, time = 1.2, stack = false }) end
local LOOT = { { 0.42, 0.25 }, { 0.42, 0.72 }, { 0.5, 0.3 }, { 0.5, 0.5 }, { 0.5, 0.75 }, { 0.58, 0.2 }, { 0.58, 0.62 }, { 0.66, 0.4 }, { 0.66, 0.8 }, { 0.72, 0.2 }, { 0.74, 0.55 }, { 0.8, 0.35 }, { 0.82, 0.75 }, { 0.88, 0.5 } }
local function finish_run(m)
  local won = m.task("loot").got >= m.tune.need
  m.over(won and m.side or m.foe, won and { "You got away with plenty of loot.", "They got away with plenty of your loot." } or { "They hardly got away with anything.", "You hardly got away with anything." })
end
W.battle_type("loot_run", {
  tune = T.loot_run, strength = T.loot_run.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local g = o.tune.guards
    o.share(list, { { g / 2, from = o.name(o.side, "second") }, { g / 2, from = o.name(o.side, "third") }, { (1 - g) / 2, at = o.minutes(o.tune.late) }, { (1 - g) / 2, at = o.minutes(o.tune.late * 1.8) } })
  end,
  setup = function(m)
    local ids, middle = {}, m.place(m.side, "road").y
    for i = 1, m.tune.trukks do m.park(m.side, m.carrier(W.side(m.side).army), m.along(m.side, 0.02), middle + (i * 2 - m.tune.trukks - 1) * 90) end
    for i, p in ipairs(spots(m, LOOT)) do
      ids[i] = "loot" .. i
      m.add_item({ id = ids[i], name = "Loot", x = p.x, y = p.y })
    end
    m.own.speed = {}
    m.add("carry", {
      id = "loot", items = ids, place = "edge", name = "Your edge of the map",
      text = { "Grab the loot and get it off your own edge of the map. Six crates make it a good run, and every one more is yours. Whoever carries more is slower.",
        "They are after your loot. Don't let them get six crates off their edge of the map." },
      wins = { "You got away with all of it.", "They got away with all of your loot." },
    })
    m.add("survive", { id = "time", seconds = m.minutes(m.tune.minutes), least = 0, text = { "Then the rest of their army is here.", "Then the rest of your army is here." } })
  end,
  done = function(m, t) if t.id == "time" then finish_run(m) end end,
  tick = function(m)
    local loads, got = {}, m.task("loot").got
    m.count("loot", got)
    for _, id in ipairs(m.task("loot").items) do
      local e = m.item(id)
      if e.by then loads[e.by] = (loads[e.by] or 0) + 1 end
    end
    local on = {}
    for id, n in pairs(loads) do
      local s = W.army.by_id(id)
      local v = s and W.vehicles.of(s)
      if v then on[v.id] = (on[v.id] or 0) + n elseif s then QM.Buffs.give(s, W.id("laden_" .. math.min(m.tune.most, n))) end
    end
    for _, v in ipairs(m.cars(m.side)) do
      local base = m.own.speed[v.id] or v.speed
      m.own.speed[v.id] = base
      v.speed = base * (1 - m.tune.slower / 100 * math.min(m.tune.most, on[v.id] or 0))
    end
    if got >= m.tune.need and not m.own.enough then
      m.own.enough = true
      if m.machine(m.side) then return finish_run(m) end
      m.say("That is a good run. Everything else is extra")
    end
  end,
  gone = function(m, side) if side == m.side and m.own.enough then return m.side, { "You got away with plenty of loot.", "They got away with plenty of your loot." } end end,
  buttons = {
    { id = "enough", label = "That'll do", text = "The run is over. You keep every crate that is off the map, and leave the rest.",
      shown = function(m) return m.side == "allied" and m.own.enough == true end, press = finish_run },
  },
})

-- Krump da Boss. Only the two in the ring can be hurt, by each other and by whoever jumps in. The others watch.
local function boss(m, side)
  local s = W.army.by_id(m.own.boss[side])
  return s and W.army.fit(s) and s or nil
end
local function jump_in(m, side)
  local own, list = m.own, {}
  if W.now() < own.next[side] or not boss(m, W.other(side)) then return false end
  for _, s in ipairs(W.army.all(side)) do if s.id ~= own.boss[side] and apart(s, own.ring) < own.ring.r + 260 then list[#list + 1] = s end end
  if not list[1] then return false end
  local s = list[W.rng("missions")(#list)]
  own.joiner[side], own.next[side] = { id = s.id, till = W.now() + m.tune.gives_up }, W.now() + m.tune.joins
  floatyText(s, "Lemme at 'im!")
end
W.battle_type("krump_da_boss", {
  tune = T.krump_da_boss, strength = T.krump_da_boss.strength,
  -- The ring is in the middle of the road, and a mob starts on either side of it.
  deal = function(o, side, list) o.share(list, { { 1, from = side == "allied" and { "road", 0.39, 0.475 } or { "road", 0.525, 0.61 } } }) end,
  setup = function(m)
    local at, own = m.place(m.side, "road"), m.own
    at.x, at.y = m.free(at.x, at.y, m.tune.ring * 0.8)
    own.ring, own.boss, own.joiner, own.next = { x = at.x, y = at.y, r = m.tune.ring }, {}, {}, { allied = W.now() + 15, axis = W.now() + 15 }
    for _, side in ipairs({ m.side, m.foe }) do
      local s = W.army.by_id(m.put(side, { { pack(m, side).roles.leader, 1 } }, at.x + (side == "allied" and -110 or 110), at.y)[1])
      s.maxHealth, s.health, own.boss[side] = m.tune.health, m.tune.health, s.id
      if side == "axis" then s.flagged = 1e6 end
      if W.orks.ork(s) then W.orks.grow(s, 0, 0.2) end
    end
    for _, side in ipairs({ m.side, m.foe }) do
      local other = W.army.by_id(own.boss[W.other(side)])
      m.add("kill", {
        id = "krump_" .. side, side = side, who = { other.id }, name = other.name,
        text = { "Beat " .. other.name .. " in the ring. The last boss standing wins.", "Keep " .. other.name .. " on his feet, or you aren't in charge any more." },
        wins = { other.name .. " is down, and everybody saw it.", other.name .. " is down. The other one is in charge now." },
      })
    end
  end,
  tick = function(m)
    local own = m.own
    local ring = own.ring
    for _, side in ipairs({ "allied", "axis" }) do
      local mine, other = boss(m, side), boss(m, W.other(side))
      for i, g in ipairs(W.groups.all(side)) do
        if mine and g == W.groups.of(mine) then
          -- He can't leave the ring, and the machine's goes for the other one.
          if apart(mine, ring) > ring.r then QM.AI.move(mine, ring.x, ring.y, true)
          elseif other and (m.machine(side) or not g.order) and not (g.order and g.order.attack == other.id) then W.groups.order(g, { attack = other }) end
          if m.machine(side) then g.still = W.now() + 2 end
        elseif not g.watches then
          g.watches = true
          W.groups.fire(g, "hold")
          local a = (side == "allied" and math.pi or 0) + ((i % 5) - 2) * 0.45
          if g.kind == "mob" then
            send(g, { x = ring.x, y = ring.y })
            if g.mob then g.mob.ring = { x = ring.x, y = ring.y, r = ring.r + 45 + (i % 3) * 40 } end
          else send(g, { x = ring.x + math.cos(a) * (ring.r + 130), y = ring.y + math.sin(a) * (ring.r + 130), face = math.deg(a) + 180 }) end
        end
      end
      if m.machine(side) and W.now() >= own.next[side] then jump_in(m, side) end
      local j = own.joiner[side]
      local s = j and W.army.by_id(j.id)
      if j and (W.now() > j.till or not other or not (s and W.army.fit(s))) then own.joiner[side] = nil
      elseif j then
        W.army.busy(s, 1)
        if apart(s, other) > 48 then QM.AI.move(s, other.x, other.y, true)
        else
          W.army.hurt(other, m.tune.blow, { kind = "melee", by = s, pen = 3, paced = true })
          own.joiner[side] = nil
          QM.AI.move(s, ring.x + (s.x - ring.x) * 1.4, ring.y + (s.y - ring.y) * 1.4, true)
        end
      end
    end
  end,
  draw = function(m)
    local g, ring = love.graphics, m.own.ring
    g.setColor(0.32, 0.24, 0.15, 0.45)
    g.circle("fill", ring.x, ring.y, ring.r)
    for i = 0, 23 do
      local a = i * math.pi / 12
      local x, y = ring.x + math.cos(a) * ring.r, ring.y + math.sin(a) * ring.r
      g.setColor(0.08, 0.07, 0.06)
      g.circle("fill", x, y, 10)
      g.setColor(i % 2 == 0 and 0.65 or 0.42, i % 2 == 0 and 0.2 or 0.38, i % 2 == 0 and 0.12 or 0.33)
      g.circle("fill", x, y, 7)
    end
    for _, side in ipairs({ "allied", "axis" }) do
      local s = boss(m, side)
      if s then
        g.setColor(0, 0, 0, 0.75)
        g.rectangle("fill", s.x - 42, s.y - 62, 84, 10)
        g.setColor(W.colours[side])
        g.rectangle("fill", s.x - 40, s.y - 60, 80 * s.health / s.maxHealth, 6)
      end
    end
  end,
  buttons = {
    { id = "join", label = "Get stuck in", text = "One of your people jumps into the ring and hits the other boss. His mob does the same now and then.",
      shown = function(m) return W.now() >= m.own.next.allied and boss(m, "allied") ~= nil end, press = function(m) return jump_in(m, "allied") end },
  },
})

-- Build It Bigger. As far as the parts reach, and only with a Mek beside it and nobody else about.
W.battle_type("build_it_bigger", {
  tune = T.build_it_bigger, strength = T.build_it_bigger.strength,
  deal = function(o, side, list)
    if side == o.side then o.share(list, { { 0.6, from = o.name(o.side, "second") }, { 0.4 } }) end
  end,
  setup = function(m)
    local at, ids = m.place(m.side, "second"), {}
    m.own.x, m.own.y = m.free(at.x, at.y, 90)
    m.own.worked = 0
    local who, g = m.put(m.side, { { "mek", 1 }, { "spanner", m.tune.meks - 1 } }, m.own.x - dir(m) * 70, m.own.y + 60)
    g.name, g.still = "Da Meks", W.now() + 1e6
    for i, p in ipairs(spots(m, { { 0.2, 0.25 }, { 0.22, 0.75 }, { 0.36, 0.15 }, { 0.38, 0.85 }, { 0.62, 0.15 }, { 0.64, 0.85 }, { 0.75, 0.3 }, { 0.75, 0.7 } })) do
      ids[i] = "part" .. i
      m.add_item({ id = ids[i], name = "A part", x = p.x, y = p.y })
    end
    m.add("carry", { id = "parts", items = ids, need = m.tune.need, place = { x = m.own.x, y = m.own.y, r = m.tune.near }, name = "The Meks",
      text = { "Bring your Meks five parts.", false } })
    m.add("work", {      -- without spots: tick counts in hundredths
      id = "build", spots = {}, seconds = 1, need = 100,
      text = { "Keep the enemy off the Meks until the machine is finished. They can only build as far as the parts reach.", "Their Meks are building something large. Get in among them, and it doesn't go on." },
    })
    m.add("survive", { id = "meks", who = who, least = 1, text = { "Keep at least one of them alive.", "Or get rid of the Meks." },
      loses = { "None of their Meks is left to finish the machine.", "None of your Meks is left to finish the machine." } })
  end,
  tick = function(m, dt)
    local own, build = m.own, m.task("build")
    if build.state ~= "open" then return end
    local meks, parts = 0, math.min(1, m.task("parts").got / m.tune.need)
    for _, s in ipairs(m.people(m.task("meks"))) do if apart(s, own) < m.tune.near + 60 then meks = meks + 1 end end
    own.busy = meks > 0 and own.worked < parts and not m.within(m.foe, { x = own.x, y = own.y, r = m.tune.watched })[1] or nil
    if own.busy then own.worked = math.min(parts, own.worked + dt / m.minutes(m.tune.minutes)) end
    build.got = math.floor(own.worked * 100 + 0.001)
  end,
  done = function(m, t)
    if t.id ~= "build" then return end
    m.close(m.task("meks"), "done")
    keep_it(m, pack(m, m.side).campaign.units.machine, m.own.x, m.own.y,
      { "It works. Keep it in one piece for a little longer.", "It works. Wreck it, quickly." },
      { "The machine works, and it is yours.", "The enemy has got his machine." }, { "The machine is a wreck.", "Your machine is a wreck." })
    m.say(m.side == "allied" and "The machine is finished" or "Their machine is finished")
  end,
  goals = function(m, side, goal)
    goal({ id = "machine", x = m.own.x, y = m.own.y, r = 180, act = side == m.side and "stand" or "take", weight = 3 })
  end,
  draw = function(m)
    if m.task("build").state ~= "open" then return end
    local g, own = love.graphics, m.own
    g.setColor(0.1, 0.08, 0.06)
    g.rectangle("fill", own.x - 64, own.y - 46, 128, 92)
    g.setLineWidth(4)
    g.setColor(0.45, 0.4, 0.33)
    g.rectangle("line", own.x - 58, own.y - 40, 116, 80)
    g.line(own.x - 58, own.y - 40, own.x + 58, own.y + 40)
    g.line(own.x - 58, own.y + 40, own.x + 58, own.y - 40)
    -- Plate after plate.
    for i = 0, math.floor(own.worked * 12) - 1 do
      g.setColor(i % 3 == 0 and 0.62 or 0.38, i % 3 == 0 and 0.2 or 0.36, i % 3 == 0 and 0.12 or 0.32)
      g.rectangle("fill", own.x - 56 + (i % 4) * 28, own.y - 38 + math.floor(i / 4) * 26, 26, 24)
    end
    if own.busy and W.now() * 6 % 1 < 0.5 then
      g.setColor(1, 0.9, 0.5)
      g.circle("fill", own.x + math.sin(W.now() * 2.3) * 50, own.y + math.cos(W.now() * 1.7) * 34, 6)
    end
  end,
})

-- Race. Both start side by side at the same edge. The machine's drive by themselves, and the player drives his own.
local QUICK = { ["very fast"] = 1, fast = 2, flies = 3, steady = 4 }
local function racers(army, n)
  local rows, out = {}, {}
  for id, row in pairs(W.data("vehicles")) do if row.army == army and QUICK[row.pace] and (row.monster or W.vehicles.is(id)) then rows[#rows + 1] = row end end
  table.sort(rows, function(a, b) if QUICK[a.pace] ~= QUICK[b.pace] then return QUICK[a.pace] < QUICK[b.pace] end return a.nr < b.nr end)
  for i = 1, n do out[i] = rows[(i - 1) % #rows + 1].id end
  return out
end
W.battle_type("race", {
  tune = T.race, strength = T.race.strength,
  -- Those who don't drive wait along the way.
  deal = function(o, side, list)
    if side == o.side then return o.share(list, { { 0.5, from = o.flank(o.side, "north", 0.35, 0.47) }, { 0.5, from = o.flank(o.side, "north", 0.62, 0.74) } }) end
    o.share(list, { { 0.5, from = o.flank(o.side, "south", 0.35, 0.47) }, { 0.5, from = o.flank(o.side, "south", 0.62, 0.74) } })
  end,
  setup = function(m)
    local middle, far = m.place(m.side, "road").y, m.place(m.side, "far")
    m.own.go = W.now() + m.tune.ready
    for k, side in ipairs({ m.side, m.foe }) do
      local who = {}
      for i, id in ipairs(racers(W.side(side).army, m.tune.racers)) do
        local v = m.park(side, id, m.along(m.side, 0) - dir(m) * (i - 1) * 170, middle + (k == 1 and -65 or 65))
        v.rotation, who[i] = m.side == "allied" and -math.pi / 2 or math.pi / 2, v.id
        W.groups.of(v).still = m.own.go
        v.maxHealth = v.maxHealth * m.tune.tough      -- they start so close together that the first blast would decide it
        v.health = v.maxHealth
      end
      m.add("escort", {
        id = "race_" .. side, side = side, who = who, need = m.tune.need, place = far, leaves = true, alone = m.machine(side) and "always" or nil, wait = m.tune.ready, name = "The finish", them = "Your racers",
        text = { "Get two of your three racers to the far edge of the map first. You're allowed to shoot at the others.", "They win if two of theirs are there first." },
        wins = { "Yours were first.", "Theirs were first." },
        loses = { "They have too few racers left.", "You have too few racers left." },
      })
    end
  end,
  tick = function(m)
    if not m.own.go then return end
    -- Nobody is hurt before the start.
    for _, side in ipairs({ m.side, m.foe }) do for _, e in ipairs(m.people(m.task("race_" .. side))) do e.health = e.maxHealth end end
    if W.now() >= m.own.go then
      m.own.go = nil
      m.say("Go!")
    end
  end,
  draw = function(m)
    local g, x = love.graphics, m.place(m.side, "far").box[m.side == "allied" and 1 or 3]
    for i = 0, math.floor(QM.Camera.height() / 24) do
      for k = 0, 1 do
        local c = (i + k) % 2 == 0 and 0.9 or 0.08
        g.setColor(c, c, c, 0.75)
        g.rectangle("fill", x + k * 24 - 24, i * 24, 24, 24)
      end
    end
  end,
})

-- Tyranids. ---------------------------------------------------------------------------------------------------------------

-- Consume. The dead lie in heaps, and whoever falls in this battle counts as well.
local HEAPS = { { 0.4, 0.25 }, { 0.44, 0.75 }, { 0.54, 0.5 }, { 0.6, 0.18 }, { 0.64, 0.82 }, { 0.72, 0.45 }, { 0.82, 0.7 } }
local function bodies_at(p, r)
  local n = 0
  for _, d in ipairs(player.deco) do if d.name:find("_dead$") and (d.x - p.x) ^ 2 + (d.y - p.y) ^ 2 <= r * r then n = n + 1 end end
  return n
end
W.battle_type("consume", {
  tune = T.consume, strength = T.consume.strength, at_once = true,
  setup = function(m)
    local heaps, rng, tune = spots(m, HEAPS), W.rng("missions"), m.tune
    -- One more for so many points of the battle, and more lie there than have to be eaten. A written battle has its own numbers.
    local need = tune.need + (tune.each and m.size / tune.each or 0)
    need = math.floor(need / 5) * 5
    local bodies = tune.each and need * tune.bodies or tune.bodies
    local army = pack(m, m.foe).creatures and W.armies.guard or pack(m, m.foe)
    local line = W.units[army.roles.line]
    for i, p in ipairs(heaps) do
      p.name = "The dead"
      for k = 1, bodies / #heaps do
        table.insert(player.deco, {
          name = "grunt_dead", x = p.x + math.cos(k * 2.4) * math.sqrt(k) * 27, y = p.y + math.sin(k * 2.4) * math.sqrt(k) * 24, size = 5.1, rotation = rng() * 6.28,
          modularVariant = W.looks.of(line, nil, (i + k) % 3 + 1),
        })
      end
    end
    for i = 1, 2 do
      m.put(m.side, { { "warrior_melee", 1 }, { "ripper_swarm", m.party(tune.rippers) } }, m.free(m.along(m.side, 0.08), QM.Camera.height() * (i == 1 and 0.3 or 0.7)))
    end
    m.own.eaten = 0
    m.add("work", {      -- without spots: every body that is eaten counts for it
      id = "eat", spots = {}, seconds = 1, need = need,
      text = { ("Eat %d bodies, whoever they belonged to. Creatures eat what lies near them when nobody is there to fight, and Rippers are the quickest."):format(need), ("Don't let them eat %d bodies."):format(need) },
      wins = { "The swarm has eaten well.", "The swarm has eaten its fill." },
    })
    m.add("work", {
      id = "burn", side = m.foe, spots = heaps, r = tune.near, seconds = tune.burn, need = false,
      text = { "Burn the dead before they are eaten. Somebody has to stay at each heap for a while.", "The enemy is after the dead as well, and burns them." },
    })
    deadline(m, tune.minutes, { "Hold out until there is nothing left to eat.", "Be done before more of them come to clear the field." },
      { "The swarm has gone hungry.", "The enemy has cleared the field, and you haven't eaten enough." })
  end,
  worked = function(m, t, i)
    local p = t.spots[i]
    for k = #player.deco, 1, -1 do
      local d = player.deco[k]
      if d.name:find("_dead$") and apart(d, p) <= m.tune.near then table.remove(player.deco, k) end
    end
    for k = 0, 5 do QM.Fire.start(p.x + math.cos(k) * 50, p.y + math.sin(k) * 40, { size = 6, time = 40 }) end
    m.say(t.side == "allied" and "You have burned a heap of the dead" or "They are burning the dead")
  end,
  tick = function(m)
    m.task("eat").got = m.own.eaten
    m.count("eaten", m.own.eaten)
    for _, p in ipairs(m.task("burn").spots) do
      p.n = p.done and 0 or bodies_at(p, m.tune.near)
      if p.n == 0 then p.done = true end
    end
  end,
  goals = function(m, side, goal)
    if side ~= m.side then return end
    for i, p in ipairs(m.task("burn").spots) do
      if not p.done and (p.n or 1) > 0 then goal({ id = "heap" .. i, x = p.x, y = p.y, r = 120, act = "take", weight = 1 + (p.n or 1) / 10 }) end
    end
  end,
})
W.on("eaten", function(s)
  local st = W.state.mission
  if st and st.type == "consume" and st.own.eaten and s.faction == st.side then st.own.eaten = st.own.eaten + 1 end
end, W.id("types_armies"))

-- Root the Towers. They grow by themselves, but not while somebody is cutting at them.
W.battle_type("root_the_towers", {
  tune = T.root_the_towers, strength = T.root_the_towers.strength,
  deal = function(o, side, list)
    if side == o.side then
      return o.share(list, { { 0.4, from = o.name(o.side, "second") }, { 0.3, from = o.flank(o.side, "north", 0.3, 0.42) }, { 0.3, from = o.flank(o.side, "south", 0.3, 0.42) } })
    end
    local unit = W.armies[W.side(side).army].flamers
    if not unit then return end
    for i = 1, 2 do list[#list + 1] = { unit = unit, n = o.tune.flamers, at = o.machine(side) and o.minutes(i * 1.5 - 1) or nil } end
  end,
  setup = function(m)
    local ids = {}
    for i, p in ipairs(spots(m, { { 0.36, 0.2 }, { 0.5, 0.5 }, { 0.36, 0.8 } }, 80)) do
      ids[i] = "tower" .. i
      m.add_thing({ id = ids[i], name = "Tower " .. i, side = m.side, x = p.x, y = p.y, r = 105, health = m.tune.health, grown = 0 })
    end
    m.add("work", {      -- without spots: tick counts those that are fully grown
      id = "grow", spots = {}, seconds = 1, need = m.tune.need,
      text = { "Protect the three living towers until two of them are fully grown. They don't grow while somebody is cutting at them, and flamers hurt them from afar.", false },
      wins = { "Two of the towers are fully grown.", "Two of their towers are fully grown." },
    })
    m.add("destroy", {
      id = "towers", side = m.foe, things = ids, need = m.tune.need,
      text = { "Destroy two of the three towers before two are fully grown. Flamers do it best.", "The enemy wins if two of the three towers are gone." },
      wins = { "Two of the towers are gone.", "Two of your towers are gone." },
    })
  end,
  tick = function(m, dt)
    local n, whole, flames = 0, m.minutes(m.tune.minutes), W.armies[W.side(m.foe).army].flamers
    for _, id in ipairs(m.task("towers").things) do
      local t = m.thing(id)
      if not t.gone then
        local burning = 0
        W.army.near(t.x, t.y, m.tune.near, function(s) if s.wh.unit == flames then burning = burning + 1 end end, m.foe)
        if burning > 0 then
          t.health = t.health - math.min(4, burning) * m.tune.flames * dt
          if W.now() >= (t.flame or 0) then
            t.flame = W.now() + 4
            QM.Fire.start(t.x + 40, t.y + 20, { size = 4, time = 4 })
          end
        elseif not t.breaking then t.grown = math.min(1, t.grown + dt / whole) end
        t.name = ("%s, %d%%"):format(id:gsub("tower", "Tower "), math.floor(t.grown * 100))
        if t.grown >= 1 then n = n + 1 end
      end
    end
    m.task("grow").got = n
    m.count("towers", n)
  end,
  broken = function(m, t) m.say(t.side == "allied" and "One of your towers is gone" or "One of their towers is gone") end,
  draw = function(m)
    local g = love.graphics
    for _, id in ipairs(m.task("towers").things) do
      local t = m.thing(id)
      local k = t.gone and 0.5 or 0.45 + 0.55 * t.grown
      for i = 1, 7 do
        local a = i * 0.9 + t.x
        g.setLineWidth(9 * k)
        if t.gone then g.setColor(0.12, 0.1, 0.1) else g.setColor(0.3, 0.16, 0.24) end
        g.line(t.x, t.y, t.x + math.cos(a) * 60 * k, t.y + math.sin(a) * 40 * k, t.x + math.cos(a + 0.3) * 105 * k, t.y + math.sin(a + 0.3) * 72 * k)
      end
      if not t.gone then
        -- Ring over ring, narrower towards the top.
        for i = 0, 5 do
          local r = (50 - i * 6) * k
          g.setColor(0.24 + i * 0.05, 0.13 + i * 0.035, 0.2 + i * 0.03)
          g.ellipse("fill", t.x, t.y - i * 17 * k, r, r * 0.72)
          g.setColor(0.62, 0.5, 0.36)
          g.ellipse("fill", t.x - r * 0.55, t.y - i * 17 * k + r * 0.3, 4 * k, 5 * k)
          g.ellipse("fill", t.x + r * 0.55, t.y - i * 17 * k + r * 0.3, 4 * k, 5 * k)
        end
        g.setColor(0.7, 0.85, 0.3, 0.6 + 0.3 * math.sin(W.now() * 2 + t.x))
        g.ellipse("fill", t.x, t.y - 88 * k, 12 * k, 9 * k)
      end
    end
  end,
})

-- Vanguard. Three hunters and nobody else, whatever the force was. Once they have been found, the call for help takes a moment.
local HUNTERS = { lictor = true, neurolictor = true, genestealer = true, von_ryans_leaper = true }
W.battle_type("vanguard", {
  tune = T.vanguard, strength = T.vanguard.strength,
  deal = function(o, side, list)
    if side ~= o.side then return held(o, side, list, { 0.3, 0.4, 0.3 }) end
    local own = {}
    for _, e in ipairs(list) do if HUNTERS[e.unit] and e.n == 1 and not e.leader and #own < o.tune.hunters then own[#own + 1] = e end end
    for i = math.max(#list, o.tune.hunters), 1, -1 do list[i] = nil end
    for i = 1, o.tune.hunters do list[i] = own[i] or { unit = "lictor", n = 1 } end
  end,
  setup = function(m)
    local who, roles = {}, pack(m, m.foe).roles
    for i, name in ipairs(LINES) do
      local p = m.place(m.side, name)
      local ids = m.put(m.foe, { { roles.leader, 1 }, { roles.line, m.tune.guards } }, m.free(p.x + dir(m) * 120, p.y))
      who[i] = ids[1]
    end
    m.add("sneak", { id = "unseen", text = { "Stay out of their sight. Nobody there sees what is behind him.", false } })
    m.add("kill", {
      id = "officers", who = who,
      text = { "Kill the three officers before anybody can call for help. Your hunters need only a few blows for an officer.", "Something is hunting your three officers. Keep one of them alive until help comes, or find the hunters." },
      wins = { "The last officer is dead, and nobody has called for help.", "Your last officer is dead, and nobody has called for help." },
    })
    deadline(m, m.tune.minutes, { "Hold out until it gets light.", "Be done before it gets light." }, { "It is light, and there is still somebody to give orders.", "It got light before you were done." })
  end,
  tick = function(m) if m.unaware(m.foe) then m.patrol(m.foe) end end,
  -- Each of the hunters goes by itself, for whichever officer is nearest.
  goals = function(m, side, goal)
    if side ~= m.side then return end
    local officers = m.people({ who = m.task("officers").who })
    for _, s in ipairs(W.army.all(side)) do
      local best, least
      for _, e in ipairs(officers) do if not least or apart(s, e) < least then best, least = e, apart(s, e) end end
      if best then goal({ id = "hunt" .. s.id .. ":" .. best.id, x = best.x, y = best.y, r = 60, act = "kill", target = best.id, weight = 3, who = { s.id }, moves = true }) end
    end
  end,
  failed = function(m, t)
    if t.id ~= "unseen" then return end
    m.say(m.side == "allied" and "They have found you, and are calling for help" or "They are here. You are calling for help")
    m.add("survive", { id = "call", side = m.foe, seconds = m.minutes(m.tune.call), least = 0, text = { "Keep an officer alive until the call has gone out.", "Kill the rest of them before the call has gone out." },
      wins = { "Your call for help has gone out.", "Their call for help has gone out." } })
  end,
})

-- Drown Them. The swarm comes three times over, one part after another, and those who hold out have heavy weapons beside their own.
W.battle_type("drown_them", {
  tune = T.drown_them, strength = T.drown_them.strength, at_once = true,
  deal = function(o, side, list)
    if side == o.side then
      local n = #list
      for k = 2, o.tune.times do
        for i = 1, n do
          local e = {}
          for key, v in pairs(list[i]) do if key ~= "roster" and key ~= "names" and key ~= "levels" and key ~= "reserve" then e[key] = v end end
          e.at = o.minutes((k - 1) * o.tune.every)
          list[#list + 1] = e
        end
      end
      return
    end
    local roles = W.armies[W.side(side).army].roles
    -- Two of them for so many points, up to six.
    for i, unit in ipairs({ roles.heavy, roles.at, roles.heavy }) do if i == 1 or i * o.tune.heavies <= o.size then list[#list + 1] = { unit = unit, n = 2 } end end
    o.share(list, { { 0.65, from = o.name(o.side, "second") }, { 0.35, from = o.name(o.side, "third") } })
  end,
  setup = function(m)
    for i, id in ipairs({ "second", "third" }) do
      m.add_zone({ id = id, name = i == 1 and "The guns" or "The last guns", at = id, owner = m.foe, take = m.tune.take, links = { i == 1 and m.side or "second", i == 1 and "third" or m.foe } })
    end
    m.add("hold", {
      id = "guns", zones = { "second", "third" }, retake = false,
      text = { "Overrun both of their positions, one after the other. There are three times as many of you as usual.", "Hold one of your two positions. There are far more of them than usual." },
      wins = { "The guns are silent, and there is plenty to eat.", "The swarm has overrun your guns." },
    })
    deadline(m, m.tune.minutes, { "Hold out. They can't keep this up for long.", "Be done quickly." }, { "The swarm has worn itself out.", "You took too long, and the swarm has worn itself out." })
  end,
})

-- Birth.
W.battle_type("birth", {
  tune = T.birth, strength = T.birth.strength,
  deal = function(o, side, list)
    if side == o.side then return o.share(list, { { 0.7, from = o.name(o.side, "second") }, { 0.3, from = o.name(o.side, "first") } }) end
    waves(o, side, list)
  end,
  setup = function(m)
    local p = m.place(m.side, "second")
    local x, y = m.free(p.x, p.y, 110)
    m.add_thing({ id = "womb", name = "The creature", side = m.side, x = x, y = y, r = 125, health = m.tune.health })
    m.add("survive", {
      id = "hatch", seconds = m.minutes(m.tune.minutes), least = 0,
      text = { "Protect the creature until it hatches. Then it is yours to lead.", "It hatches when this has run out." },
    })
    m.add("destroy", {
      id = "womb", side = m.foe, things = { "womb" },
      text = { "Kill the creature before it hatches. Blasts are quickest, but anyone who stands at it undisturbed can do it.", "The enemy wants to kill it first." },
      wins = { "It will never hatch.", "The enemy has killed it before it could hatch." },
    })
  end,
  done = function(m, t)
    if t.id ~= "hatch" then return end
    local womb = m.task("womb")
    local e = m.thing("womb")
    womb.wins, womb.text, e.hatched = nil, nil, true
    m.close(womb, "failed")
    e.gone = true
    keep_it(m, pack(m, m.side).campaign.units.monster, e.x, e.y,
      { "It has hatched. Lead it yourself, and keep it alive until it has fed.", "It has hatched. Kill it while it is still weak." },
      { "It has hatched, and nobody could stop it.", "It has hatched, and you couldn't stop it." }, { "The creature is dead.", "The creature you raised is dead." })
    m.say(m.side == "allied" and "It has hatched, and it is yours" or "It has hatched")
  end,
  draw = function(m)
    local g, e, t = love.graphics, m.thing("womb"), m.task("hatch")
    local k = 0.75 + 0.25 * math.min(1, t.got / t.seconds)
    local beat = 1 + 0.025 * math.sin(W.now() * (1.5 + 3 * k))
    for i = 1, 10 do
      local a = i * 0.628
      g.setLineWidth(7)
      g.setColor(0.25, 0.13, 0.18)
      g.line(e.x + math.cos(a) * 60 * k, e.y + math.sin(a) * 45 * k, e.x + math.cos(a + 0.15) * 125 * k, e.y + math.sin(a + 0.15) * 95 * k)
    end
    if e.gone then
      g.setColor(0.2, 0.12, 0.13)
      g.ellipse("fill", e.x, e.y, 84 * k, 62 * k)
      g.setColor(0.07, 0.04, 0.05)
      g.ellipse("fill", e.x, e.y, 58 * k, 40 * k)
      return
    end
    g.setColor(0.28, 0.14, 0.2)
    g.ellipse("fill", e.x, e.y, 92 * k * beat, 70 * k * beat)
    g.setColor(0.55, 0.32, 0.3)
    g.ellipse("fill", e.x - 6, e.y - 7, 78 * k * beat, 57 * k * beat)
    g.setColor(0.75, 0.52, 0.36, 0.7)
    g.ellipse("fill", e.x - 14, e.y - 14, 48 * k * beat, 32 * k * beat)
    -- What is inside, larger from minute to minute.
    g.setColor(0.2, 0.08, 0.12, 0.8)
    g.ellipse("fill", e.x - 6, e.y - 6, 44 * k * k, 25 * k * k)
    g.ellipse("fill", e.x + 30 * k, e.y - 10, 18 * k * k, 13 * k * k)
    for i = 0, 2 do
      g.setLineWidth(5)
      g.setColor(0.35, 0.18, 0.24)
      g.arc("line", "open", e.x - 50 * k + i * 24 * k, e.y, 60 * k, -1.1, 1.1)
    end
  end,
})

-- What these types change about wounds.
QM.Damage.on(function(s, amount, source)
  local st = W.state.mission
  if not st or not s.wh or W.state.result then return end
  if st.type == "the_big_push" and s.wh.mission and s.wh.mission.sheltered and source.kind ~= "melee" and source.kind ~= "shot" then return amount * T.the_big_push.sheltered end
  -- What a hunter has come for he kills in a few blows, or the call would always go out first.
  if st.type == "vanguard" and source.by and source.by.faction == st.side then
    local t = W.missions.task("officers")
    for _, id in ipairs(t and t.who or {}) do if id == s.id then return amount * T.vanguard.sure end end
  end
  if st.type == "krump_da_boss" then
    local own, by = st.own, source.by
    if not own.boss or not by or not by.wh then return end
    local other = by.faction and own.boss[by.faction]
    local joined = own.joiner[by.faction]
    if by.id ~= other and not (joined and joined.id == by.id) then return 0 end
    if s.id ~= own.boss[s.faction] then return amount * T.krump_da_boss.others end
  end
end, W.id("types_armies"))
