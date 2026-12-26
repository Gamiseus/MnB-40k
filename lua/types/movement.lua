-- The types of battle under Movement. "You" in the design is the side whose task it is, m.side here, and it can be either.
local W = MnB40k

-- The numbers. strength: how many times its points the machine brings when the task is its own, and when it is the player's.
-- Minutes are those of a battle of 600 points, and a smaller one has less time (m.minutes). Shares are of the force that is there.
local T = {
  convoy = { strength = { 1.1, 0.85 }, cars = 4, need = 2, gap = 250, ready = 1.2, waiting = 0.5, strike = { 0.2, 0.55 } },
  fighting_withdrawal = { strength = { 0.9, 1.2 }, home = 0.5, behind = { 0.4, 0.3, 0.3 }, chase = { 0.55, 0.25, 0.2 }, cut = { 0.6, 1.6 } },
  pursuit = { strength = { 1, 0.9 }, rear = 0.3, catch = 0.5, cars = 2, slow = -78, near = 700 },
  infiltration = { strength = { 0.5, 0.9 }, minutes = 14, through = 0.5, fought = 1 / 3, held = { 0.3, 0.25, 0.2, 0.25 } },
  lost_patrols = { strength = { 0.9, 0.65 }, patrols = 6, few = 5, met = 0.6, near = 380, hunters = { 0.35, 0.25, 0.2, 0.2 } },
  ambush = { strength = { 1, 1.1 }, ready = 0.75, parts = 3, every = 0.35, through = 0.4 },
  walked_into_it = { strength = { 1.2, 0.7 }, out = 0.5, trap = { 0.3, 0.3, 0.25, 0.15 } },
  crossing = { strength = { 1.1, 0.9 }, over = 2 / 3, stay = 1.5, watch = { 0.55, 0.15, 0.15, 0.15 }, wide = 280, gap = 110, step = 125, fire = 7 },
}

-- A part of the road, from one share of the map to another as a side counts it, for whoever starts there.
local function road(side, from, to)
  if side == "axis" then from, to = 1 - to, 1 - from end
  return { "road", from, to }
end
local function fit(m, side) return { unpack(W.army.all(side)) } end
-- The edge a side leaves by, as an x.
local function home(m, side) return m.place(side, "edge").x end

-- Convoy. The vehicles keep to the road by themselves. Half of the enemy lies beside it, and the other half waits for the word where to strike.
local function strike(m, way)
  local lead
  for _, v in ipairs(m.people(m.task("convoy"))) do
    local s = m.share_of(m.side, v.x)
    lead = math.max(lead or s, s)
  end
  if not lead or m.call(m.foe, "strike", m.flank(m.side, way, math.min(0.84, lead + 0.03), math.min(0.96, lead + 0.15))) == 0 then return false end
  m.say(m.side == "allied" and "They are attacking from the " .. way or "Your second party attacks from the " .. way)
end
local function can_strike(m) return m.foe == "allied" and m.waiting(m.foe, "strike") > 0 and W.now() > (m.task("convoy").opens or 0) end
W.battle_type("convoy", {
  tune = T.convoy, strength = T.convoy.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local w = o.tune.waiting
    o.share(list, { { w, call = "strike" }, { (1 - w) / 2, from = o.flank(o.side, "north", 0.38, 0.48) }, { (1 - w) / 2, from = o.flank(o.side, "south", 0.6, 0.7) } })
  end,
  setup = function(m)
    local y, d, who = m.place(m.side, "road").y, m.side == "allied" and 1 or -1, {}
    for i = 1, m.tune.cars do who[i] = m.park(m.side, m.carrier(W.side(m.side).army), m.along(m.side, 0) + d * i * m.tune.gap, y).id end
    m.own.from = m.tune.strike[1] + W.rng("missions")() * (m.tune.strike[2] - m.tune.strike[1])
    m.add("escort", {
      id = "convoy", who = who, need = m.tune.need, place = "far", leaves = true, all = true, alone = true, wait = m.minutes(m.tune.ready), soon = "They set off in %s", name = "The end of the road", them = "The convoy",
      text = { "Get at least two of the four vehicles to the end of the road. They drive by themselves, and wait when none of your people are near.",
        "Stop at least three of their four vehicles before they reach the end of the road. You choose where your second party attacks." },
      wins = { "The convoy has arrived.", "The enemy's convoy has arrived." },
      loses = { "The enemy's convoy hasn't got through.", "Your convoy hasn't got through." },
    })
  end,
  tick = function(m)
    m.count("arrived", m.task("convoy").got)
    if not m.machine(m.foe) or m.waiting(m.foe, "strike") == 0 then return end
    for _, v in ipairs(m.people(m.task("convoy"))) do
      if m.share_of(m.side, v.x) > m.own.from then return strike(m, W.rng("missions")(2) == 1 and "north" or "south") end
    end
  end,
  buttons = {
    { id = "north", label = "Strike from the north", text = "Your second party comes on above the road, just ahead of the convoy.", shown = can_strike, press = function(m) return strike(m, "north") end },
    { id = "south", label = "Strike from the south", text = "Your second party comes on below the road, just ahead of the convoy.", shown = can_strike, press = function(m) return strike(m, "south") end },
  },
})

W.battle_type("fighting_withdrawal", {
  tune = T.fighting_withdrawal, strength = T.fighting_withdrawal.strength,
  deal = function(o, side, list)
    local b, c = o.tune.behind, o.tune.chase
    if side == o.side then
      return o.share(list, { { b[1], from = o.name(o.side, "third") }, { b[2], from = o.flank(o.side, "north", 0.68, 0.78) }, { b[3], from = o.flank(o.side, "south", 0.68, 0.78) } })
    end
    o.share(list, { { c[1] }, { c[2], at = o.minutes(o.tune.cut[1]), from = o.flank(o.side, "north", 0.35, 0.47) }, { c[3], at = o.minutes(o.tune.cut[2]), from = o.flank(o.side, "south", 0.15, 0.27) } })
  end,
  setup = function(m)
    m.add("reach", {
      id = "home", place = "edge", leaves = true, all = true, need = math.ceil(m.brought(m.side) * m.tune.home), name = "The way home",
      text = { "Bring at least half of your army back to your own edge of the map. The enemy is behind you, and will try to cut you off.",
        "Cut them off. Don't let half of their army get back to its own edge of the map." },
      wins = { "Most of your army is home.", "Most of the enemy's army has got away." },
      loses = { "Too few of the enemy have got away.", "Too few of your people have got home." },
    })
  end,
  tick = function(m) m.count("home", m.task("home").got) end,
  goals = function(m, side, goal) if side == m.foe then m.hunt(goal, "last", fit(m, m.side), home(m, m.foe), 2) end end,
})

-- Pursuit. They have been beaten once today, and are too worn out to run.
QM.Buffs.define(W.id("worn_out"), { name = "Worn out", move_bonus = T.pursuit.slow })
W.battle_type("pursuit", {
  tune = T.pursuit, strength = T.pursuit.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local r = o.tune.rear
    o.share(list, { { (1 - r) / 2, from = o.flank(o.side, "north", 0.36, 0.48) }, { r, from = o.name(o.side, "first") }, { (1 - r) / 2, from = o.flank(o.side, "south", 0.36, 0.48) } })
  end,
  setup = function(m)
    local rear, who, middle = m.place(m.side, "first"), {}, m.place(m.side, "road").y
    local function runs(e) if (e.x - rear.x) ^ 2 + (e.y - rear.y) ^ 2 > m.tune.near ^ 2 then who[#who + 1] = e.id end end
    for i = 1, m.tune.cars do m.park(m.foe, m.carrier(W.side(m.foe).army), m.along(m.side, 0.32 + i * 0.05), middle) end
    for _, s in ipairs(fit(m, m.foe)) do
      runs(s)
      if who[#who] == s.id then
        QM.Buffs.give(s, W.id("worn_out"), { time = "lasting" })
      end
    end
    for _, v in ipairs(m.cars(m.foe)) do runs(v) end
    local need = math.ceil(#who * m.tune.catch)
    m.own.all = #who
    m.add("kill", {
      id = "catch", who = who, need = need,
      text = { "Catch at least half of the troops who are running for the far edge of the map. The ones in your way are only there to slow you down.", false },
      wins = { "You have caught most of them.", "Most of your troops have been caught." },
      loses = { "Most of your troops have got away.", "Most of them have got away." },
    })
    m.add("escort", {
      id = "away", side = m.foe, who = who, need = #who - need + 1, place = "edge", leaves = true, alone = m.machine(m.foe) and "always" or nil, name = "Your edge of the map", them = "Your troops",
      text = { "Get more than half of your worn-out troops off your own edge of the map. The others can hold the enemy up.", false },
    })
  end,
  tick = function(m)
    m.count("caught", m.task("catch").got)
    m.count("escaped", m.task("away").got)
  end,
  -- Whoever stays behind keeps to the road and gets in the way.
  goals = function(m, side, goal)
    if side ~= m.foe then return end
    local p = m.place(m.side, "first")
    goal({ id = "rear", x = p.x, y = p.y, r = p.r, act = "stand", weight = 4 })
  end,
})

-- Infiltration. Until somebody has noticed something the guards walk their rounds and follow footprints.
W.battle_type("infiltration", {
  tune = T.infiltration, strength = T.infiltration.strength, night = true,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local s = o.tune.held
    o.share(list, { { s[1], from = o.name(o.side, "second") }, { s[2], from = o.name(o.side, "first") }, { s[3], from = o.name(o.side, "third") }, { s[4], call = "alarm" } })
  end,
  setup = function(m)
    m.add("sneak", { id = "unseen", tracks = true, text = { "Stay out of their sight, and don't shoot. Their patrols follow footprints, and hear an engine or a shot.", false } })
    m.add("reach", {
      id = "across", place = "far", leaves = true, need = math.ceil(m.brought(m.side) * m.tune.through),
      text = { "Get half of your force off the far edge of the map.", "Somebody may try to get past you and off the map. Go and look for them. Footprints show the way they went." },
      wins = { "Your troops are where they should be.", "The enemy got troops past you." },
      loses = { "The enemy has too few people left to get past you.", "You have too few people left to get through." },
    })
    m.add("survive", {
      id = "time", side = m.foe, seconds = m.minutes(m.tune.minutes) + 60 * m.mod("time", m.side), least = 0, text = { "Keep watch until it gets light.", "Be across before it gets light." },
      wins = { "It is light, and nobody got past you.", "It got light before you were across." },
    })
    m.count("seen", false)
  end,
  tick = function(m) if m.unaware(m.foe) then m.patrol(m.foe) end end,
  failed = function(m, t)
    if t.id ~= "unseen" then return end
    local across = m.task("across")
    across.need = math.max(1, math.ceil(m.brought(m.side) * m.tune.fought))
    across.text = { "They know you are here. Fight your way through: a third of your force has to get off the far edge.", "They have been found. Don't let a third of them get off your edge of the map." }
    m.say(m.side == "allied" and "They have found you" or "Somebody is trying to get past you")
    m.count("seen", true)
    m.call(m.foe, "alarm")
  end,
})

-- Lost Patrols. Where the six of them are, as a side counts it. A small army has fewer groups, and others are found in their places.
local LOST = { { "flank_north", 0.08, 0.16 }, { "flank_south", 0.28, 0.36 }, { "flank_north", 0.42, 0.5 }, { "flank_south", 0.52, 0.6 }, { "flank_north", 0.74, 0.82 }, { "flank_south", 0.86, 0.94 } }
local function lost(side, i)
  local p = LOST[i]
  if side == "allied" then return p end
  return { p[1], 1 - p[3], 1 - p[2] }
end
W.battle_type("lost_patrols", {
  tune = T.lost_patrols, strength = T.lost_patrols.strength,
  deal = function(o, side, list)
    local parts, h = {}, o.tune.hunters
    if side == o.side then
      for i = 1, #LOST do parts[i] = { 1 / #LOST, from = lost(o.side, i) } end
      return o.share(list, parts)
    end
    o.share(list, { { h[1], from = o.name(o.side, "second") }, { h[2], from = o.name(o.side, "first") }, { h[3], from = o.name(o.side, "third") }, { h[4] } })
  end,
  setup = function(m)
    local line, at = W.armies[W.side(m.side).army].roles.line, m.place(m.side, "landing")
    for i = 1, m.tune.patrols do
      local b, there = W.battle.box(lost(m.side, i)), false
      local x, y = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
      W.army.near(x, y, 600, function() there = true return true end, m.side)
      if not there then m.put(m.side, { { line, m.tune.few } }, m.free(x, y)) end
    end
    m.add("reach", {
      id = "meet", place = { x = at.x, y = at.y, r = m.tune.near }, name = "The meeting point", need = math.ceil(m.brought(m.side) * m.tune.met),
      text = { "Your people are scattered in six places. Bring three in five of them together at the meeting point.", "Hunt their scattered patrols down before three in five of them have come together." },
      wins = { "Your patrols have found each other.", "The enemy's patrols have found each other." },
      loses = { "Too few of the enemy's patrols are left.", "Too few of your patrols are left." },
    })
  end,
  tick = function(m) m.count("found", m.task("meet").got) end,
  goals = function(m, side, goal)
    if side ~= m.foe then return end
    local out, p = {}, m.task("meet").place
    for _, s in ipairs(W.army.all(m.side)) do if (s.x - p.x) ^ 2 + (s.y - p.y) ^ 2 > p.r ^ 2 then out[#out + 1] = s end end
    m.hunt(goal, "patrol", out, home(m, m.foe), 2, 1)
    m.hunt(goal, "straggler", out, home(m, m.side), 2, 1)
  end,
})

-- Ambush. The column marches down the road and knows of nothing until the first shot.
W.battle_type("ambush", {
  tune = T.ambush, strength = T.ambush.strength,
  deal = function(o, side, list)
    if side == o.side then return o.share(list, { { 0.5, from = o.flank(o.side, "north", 0.42, 0.56) }, { 0.5, from = o.flank(o.side, "south", 0.42, 0.56) } }) end
    if not o.machine(side) then return end
    local parts = {}
    for i = 1, o.tune.parts do parts[i] = { 1 / o.tune.parts, at = o.minutes(o.tune.ready + (i - 1) * o.tune.every) } end
    o.share(list, parts)
  end,
  setup = function(m)
    m.add("sneak", { id = "hidden", text = { "Choose your ground before they come. They know of nothing until the first shot, or until somebody is seen.", false } })
    m.add("reach", {
      id = "through", side = m.foe, place = "far", leaves = true, need = math.ceil(m.brought(m.foe) * m.tune.through),
      text = { "Lead your column down the road and off the far edge of the map. Two in five of them have to get there.",
        "An enemy column is coming down the road. Destroy it before two in five of them are past you." },
      wins = { "Enough of your column got through the ambush.", "Enough of the enemy's column got away." },
      loses = { "The enemy's column is destroyed.", "Too few of your column are left." },
    })
  end,
  tick = function(m) if m.unaware(m.foe) then m.march(m.foe) end end,
  failed = function(m, t)
    if t.id ~= "hidden" then return end
    m.say(m.side == "allied" and "They know. Don't let them out" or "You have walked into an ambush")
  end,
  goals = function(m, side, goal)
    if side ~= m.side then return end
    if m.task("hidden").state == "failed" then return m.hunt(goal, "column", fit(m, m.foe), home(m, m.side), 3, 2) end
    -- The machine lies in wait on both sides of the road.
    for _, way in ipairs({ "north", "south" }) do
      goal({ id = "lie_" .. way, x = m.along(m.side, 0.49), y = m.place(m.side, "flank_" .. way).y, r = 300, act = "stand", weight = 2 })
    end
  end,
})

W.battle_type("walked_into_it", {
  tune = T.walked_into_it, strength = T.walked_into_it.strength,
  deal = function(o, side, list)
    if side == o.side then return o.share(list, { { 0.5, from = road(o.side, 0.55, 0.61) }, { 0.5, from = road(o.side, 0.46, 0.52) } }) end
    local t = o.tune.trap
    o.share(list, { { t[1], from = o.flank(o.side, "north", 0.5, 0.62) }, { t[2], from = o.flank(o.side, "south", 0.5, 0.62) }, { t[3], from = o.name(o.side, "first") }, { t[4] } })
  end,
  setup = function(m)
    m.add("reach", {
      id = "out", place = "edge", leaves = true, all = true, need = math.ceil(m.brought(m.side) * m.tune.out), name = "The way out",
      text = { "It's an ambush. Get at least half of your army out, over your own edge of the map.", "They have walked into your ambush. Don't let half of them get out." },
      wins = { "You are out of the ambush.", "Most of them got out of your ambush." },
      loses = { "Hardly any of them got out.", "Too few of your people got out." },
    })
  end,
  tick = function(m) m.count("out", m.task("out").got) end,
  goals = function(m, side, goal) if side == m.foe then m.hunt(goal, "trapped", fit(m, m.side), home(m, m.side), 3, 2) end end,
})

-- Crossing. A river where the map has one, and else a strip of the map that burns from top to bottom but for three gaps.
local WAYS = { north = "flank_north", middle = "road", south = "flank_south" }
W.battle_type("crossing", {
  tune = T.crossing, strength = T.crossing.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local w = o.tune.watch
    local function at(way) return o.river and o.bank(o.foe, way) or way == "middle" and road(o.side, 0.6, 0.68) or o.flank(o.side, way, 0.62, 0.72) end
    o.share(list, { { w[1], from = at("middle") }, { w[2], from = at("north") }, { w[3], from = at("south") }, { w[4] } })
  end,
  setup = function(m)
    local over, tune, d, high = m.river(), m.tune, m.side == "allied" and 1 or -1, QM.Camera.height()
    if not over then
      local x = m.place(m.side, "second").x
      over = { x0 = x - tune.wide, x1 = x + tune.wide, ys = {} }
      for i, way in ipairs({ "north", "middle", "south" }) do over.ys[i] = m.place(m.side, WAYS[way]).y end
      for fx = over.x0 + tune.step / 2, over.x1, tune.step do
        for fy = 40, high, tune.step do
          local gap = false
          for _, y in ipairs(over.ys) do gap = gap or math.abs(y - fy) < tune.gap end
          if not gap then QM.Fire.start(fx, fy, { size = tune.fire, time = "lasting" }) end
        end
      end
      m.own.fire = true
    end
    m.own.over = over
    local x = d == 1 and over.x1 + 60 or over.x0 - 60
    local far = m.place(m.foe, "edge").x
    m.add("reach", {
      id = "over", place = { box = { math.min(x, far), 0, math.max(x, far), high } }, name = "The far side", need = math.ceil(m.brought(m.side) * tune.over), seconds = m.minutes(tune.stay),
      text = { m.own.fire and "Get two thirds of your army past the fire. There are three gaps in it, and the enemy is watching the easiest one. Then keep the far side until everybody has caught up."
        or "Get two thirds of your army over the river. There are three bridges, and the enemy is watching the easiest one. Then keep the far side until everybody has caught up.", "Don't let two thirds of their army get across." },
      wins = { "Your army is across.", "The enemy's army is across." },
      loses = { "Too few of the enemy are left to get across.", "Too few of your people are left to get across." },
    })
  end,
  -- Whoever crosses goes by the gaps, and whoever watches them has most people at the one the road goes through.
  goals = function(m, side, goal)
    local over = m.own.over
    if side == m.side then return m.over_by(side, goal, over) end
    for i, y in ipairs(over.ys) do
      goal({ id = "watch" .. i, x = m.side == "allied" and over.x1 + 260 or over.x0 - 260, y = y, r = 200, act = "stand", weight = i == 2 and 4 or 1.5 })
    end
  end,
  -- The gaps.
  draw = function(m)
    local over = m.own.over
    love.graphics.setColor(1, 0.86, 0.4, 0.5)
    for _, y in ipairs(over.ys) do
      for x = over.x0, over.x1, 90 do love.graphics.polygon("fill", x, y - 9, x + (m.side == "allied" and 22 or -22), y, x, y + 9) end
    end
  end,
})
