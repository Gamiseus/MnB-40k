-- The types of battle under Bigger and stranger ones. "You" in the design is the side whose task it is, m.side here, and it can be either.
local W = MnB40k

-- The numbers. strength: how many times its points the machine brings when the task is its own, and when it is the player's.
-- Minutes are those of a battle of 600 points, and a smaller one has less time (m.minutes). Shares are of the force that is there.
local T = {
  hunt = { strength = { 1.1, 0.35 }, minutes = 14, tough = 12, near = 320, shows = 6, sign = 40, about = 300, rests = 14, strikes = 30, least = 0.35 },
  clash_of_armour = { strength = { 0.6, 0.6 }, heavy = 30, worth = 0.45, least = 2 },
  battery = { strength = { 1, 1 }, near = 320, look = 4, about = 170, health = 480, every = 7, flight = 2.5, stray = 90, guard = 0.35 },
  supply_war = { strength = { 1, 1 }, cars = 5, need = 3, gap = 190, lane = 45, ready = 1.5 },
  infestation = { strength = { 1.2, 0.3 }, minutes = 15, nests = 4, health = 280, every = 150, brood = 5, least = 0.2, held = { 0.4, 0.3, 0.3 } },
  three_way_war = { strength = { 1, 1 }, minutes = 10, share = 0.8, take = 10, stronger = 4, turns = 8, sees = 750 },
}

local function deadline(m, text, wins)
  return m.add("survive", { id = "time", side = m.foe, seconds = m.minutes(m.tune.minutes) + 60 * m.mod("time", m.side), least = 0, text = text, wins = wins })
end
local function enough_left(m, share, loses)
  return m.add("survive", { id = "enough", least = math.max(1, math.floor(m.brought(m.side) * share)), text = { false, false }, loses = loses })
end
local function apart(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

-- Hunt. The prey is its army's scout, much tougher than usual. Nobody sees it but from close by, and every now and then it leaves a sign.
QM.Buffs.define(W.id("prey_hidden"), { name = "Hidden", stealth = 100, time = "lasting", stack = false })
local function prey(m)
  local s = W.army.by_id(m.own.prey)
  return s and W.army.fit(s) and s or nil
end
-- A spot well away from everybody who is after it.
local function new_lair(m, s)
  local rng, best, most = W.rng("missions"), nil, -1
  for _ = 1, 8 do
    local p = { x = 500 + rng(math.floor(player.endLine - 900)), y = 100 + rng(QM.Camera.height() - 200) }
    local near = 1500
    W.army.near(p.x, p.y, near, function(_, d) near = math.min(near, d) end, m.side)
    local score = near - apart(p, s) * 0.15
    if score > most then best, most = p, score end
  end
  m.own.lair_nr, m.own.lair, m.own.victim, m.own.till = (m.own.lair_nr or 0) + 1, { x = best.x, y = best.y }, nil, nil
end
-- Whoever has fewest friends with him.
local function loner(m)
  local best, least
  for _, s in ipairs({ unpack(W.army.all(m.side)) }) do
    local n = 0
    W.army.near(s.x, s.y, 300, function() n = n + 1 end, m.side)
    if not least or n < least then best, least = s, n end
  end
  return best
end
W.battle_type("hunt", {
  tune = T.hunt, strength = T.hunt.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    o.share(list, { { 0.4, from = o.name(o.side, "second") }, { 0.3, from = o.name(o.side, "first") }, { 0.3, from = o.name(o.side, "third") } })
  end,
  setup = function(m)
    local at = m.place(m.side, "third")
    local s = W.army.by_id(m.put(m.foe, { { m.tune.prey or W.armies[W.side(m.foe).army].roles.scout, 1 } }, m.free(at.x, at.y))[1])
    s.maxHealth = s.maxHealth * m.tune.tough
    s.health, s.wh.level, m.own.prey, m.own.health = s.maxHealth, 3, s.id, s.maxHealth
    m.own.sign = W.now() + 10
    m.add("kill", {
      id = "prey", who = { s.id }, lone = true, name = s.name,
      text = { "Find and kill " .. s.name .. ". You can only see it from close by, but it leaves signs, and the marker shows the last one.",
        "They are hunting " .. s.name .. ". It can hide from anybody who isn't close, but now and then they find a sign of it." },
      wins = { s.name .. " is dead.", "They have killed " .. s.name .. "." },
    })
    deadline(m, { "Keep it alive until they give up.", "Finish it before the trail goes cold." }, { "They have given up the hunt.", "The trail has gone cold." })
    enough_left(m, m.tune.least, { "Too few of the hunters are left.", "Too few of your hunters are left." })
  end,
  tick = function(m)
    local own, tune, s = m.own, m.tune, prey(m)
    if not s then return end
    local hurt = s.health < own.health - 1
    own.health = s.health
    if hurt then own.shown = W.now() + tune.shows end
    local close = false
    W.army.near(s.x, s.y, tune.near, function() close = true return true end, m.side)
    local hides = not s.creature and not close and W.now() > (own.shown or 0)
    if hides ~= QM.Buffs.has(s, W.id("prey_hidden")) then
      if hides then QM.Buffs.give(s, W.id("prey_hidden")) else QM.Buffs.remove(s, W.id("prey_hidden")) end
    end
    if W.now() >= own.sign then
      local rng, t = W.rng("missions"), m.task("prey")
      own.sign, own.signs = W.now() + tune.sign, (own.signs or 0) + 1
      own.seen = { x = math.max(200, math.min(player.endLine, s.x + rng(2 * tune.about) - tune.about)), y = math.max(80, math.min(QM.Camera.height() - 80, s.y + rng(2 * tune.about) - tune.about)) }
      t.x, t.y = own.seen.x, own.seen.y
      if m.side == "allied" then m.say("There is a sign of it") end
    end
    if not m.machine(m.foe) then return end
    -- It lies somewhere for a while, goes for whoever is most alone, and is gone again as soon as it has been hurt.
    if not own.lair or hurt and own.victim then new_lair(m, s)
    elseif own.victim then
      local v = W.army.by_id(own.victim)
      if W.now() > own.till or not (v and W.army.fit(v)) then new_lair(m, s) end
    elseif apart(s, own.lair) < 160 then
      own.till = own.till or W.now() + tune.rests
      if W.now() >= own.till then
        local v = loner(m)
        if v then own.victim, own.till = v.id, W.now() + tune.strikes end
      elseif close and hurt then new_lair(m, s) end
    end
  end,
  fired = function(m, s) if s.id == m.own.prey then m.own.shown = W.now() + m.tune.shows end end,
  goals = function(m, side, goal)
    local own = m.own
    if side == m.side then
      if own.seen then goal({ id = "sign" .. own.signs, x = own.seen.x, y = own.seen.y, r = 300, act = "take", weight = 3, moves = true }) end
      return
    end
    local v = own.victim and W.army.by_id(own.victim)
    if v then goal({ id = "victim" .. v.id, x = v.x, y = v.y, r = 100, act = "kill", target = v.id, weight = 3, who = { own.prey }, moves = true })
    elseif own.lair then goal({ id = "lair" .. own.lair_nr, x = own.lair.x, y = own.lair.y, r = 60, act = "go", weight = 3, who = { own.prey } }) end
    for _, name in ipairs({ "first", "second", "third" }) do
      local p = m.place(m.side, name)
      goal({ id = "lies_" .. name, x = p.x, y = p.y, r = p.r, act = "stand", weight = 1 })
    end
  end,
})

-- Clash of Armour. Each side brings heavy ones beside its own force, as many points of them for either.
local function heavy(id, tune)
  local row = W.muster.item(id)
  return row ~= nil and (W.vehicles.is(id) or row.monster == true) and not row.mount and (row.cost or 0) >= tune.heavy
end
-- What an army has of them from the start, the dearest first.
local function heavies_of(army, tune)
  local out = {}
  for id, row in pairs(W.data("vehicles")) do if row.army == army and not row.reinforcement and not (row.seats and row.cost < 40) and heavy(id, tune) then out[#out + 1] = row end end
  table.sort(out, function(a, b) if a.cost ~= b.cost then return a.cost > b.cost end return a.nr < b.nr end)
  return out
end
-- Those on the field that still go, and how many wait.
local function heavies(m, side)
  local ids, waiting = {}, 0
  for _, v in ipairs(m.cars(side)) do if heavy(v.wh.unit, m.tune) then ids[#ids + 1] = v.id end end
  for _, s in ipairs(W.army.all(side)) do if heavy(s.wh.unit, m.tune) then ids[#ids + 1] = s.id end end
  for _, w in ipairs(W.state.battle.queue[side]) do if heavy(w.entry.unit, m.tune) then waiting = waiting + w.entry.n end end
  return ids, waiting
end
W.battle_type("clash_of_armour", {
  tune = T.clash_of_armour, strength = T.clash_of_armour.strength,
  setup = function(m)
    local high = QM.Camera.height()
    for _, side in ipairs({ m.side, m.foe }) do
      local rows, points, n = heavies_of(W.side(side).army, m.tune), 0, 0
      local list = {}
      while n < m.tune.least or points < m.size * m.tune.worth do
        local row = rows[n % #rows + 1]
        n, points = n + 1, points + row.cost
        list[n] = row.id
      end
      for i, id in ipairs(list) do
        local x, y = m.free(m.along(side, i % 2 == 0 and 0 or 0.07), high * (i - 0.5) / n, 100)
        m.park(side, id, x, y)
      end
    end
    for _, side in ipairs({ m.side, m.foe }) do
      local who = heavies(m, W.other(side))
      m.add("kill", {
        id = "armour_" .. side, side = side, who = who, lone = true,
        text = { "Destroy all of the enemy's heavy vehicles and monsters.", "Don't lose your last heavy vehicle or monster." },
        wins = { "The enemy's last heavy vehicle or monster is destroyed.", "Your last heavy vehicle or monster is destroyed." },
      })
    end
  end,
  -- Those who came later count as well.
  tick = function(m)
    for _, side in ipairs({ m.side, m.foe }) do
      local t, known = m.task("armour_" .. side), {}
      for _, id in ipairs(t.who) do known[id] = true end
      local there, waiting = heavies(m, W.other(side))
      for _, id in ipairs(there) do if not known[id] then t.who[#t.who + 1] = id end end
      t.need, t.waiting = #t.who + waiting, waiting
    end
  end,
})

-- Battery. Three guns a side, far back. Whoever has been close enough to see one tells his own where it stands, and they shoot at it.
local GUNS = { { 0.03, 0.2 }, { 0.09, 0.5 }, { 0.03, 0.8 } }
local function gun_id(side, i) return "gun_" .. side .. i end
W.battle_type("battery", {
  tune = T.battery, strength = T.battery.strength,
  deal = function(o, side, list)
    if not o.machine(side) then return end
    local g = o.tune.guard
    o.share(list, { { 1 - g }, { g, from = o.name(side, "first") } })
  end,
  setup = function(m)
    local rng = W.rng("missions")
    for _, side in ipairs({ m.side, m.foe }) do
      local spots = {}
      for i, p in ipairs(GUNS) do
        local x, y = m.free(m.along(side, p[1]), QM.Camera.height() * p[2], 60)
        m.add_thing({ id = gun_id(side, i), name = "Gun " .. i, side = side, x = x, y = y, health = m.tune.health })
        local about = m.tune.about
        spots[i] = { x = x + rng(2 * about) - about, y = math.max(100, math.min(QM.Camera.height() - 100, y + rng(2 * about) - about)), name = "A gun is near here" }
      end
      local other = W.other(side)
      m.add("work", {
        id = "look_" .. other, side = other, spots = spots, r = m.tune.near, open = true, seconds = m.tune.look, need = false,
        text = { "Get somebody close enough to see the enemy's guns. The circles show where they must be.", false },
      })
      m.add("destroy", {
        id = "guns_" .. other, side = other, things = {}, need = #GUNS,
        text = { "Your guns shoot at every gun you have seen. Knock out all three before the enemy does that to yours.", "Keep them away from your guns. They can't hit what they haven't seen." },
        wins = { "The enemy's guns are silent.", "Your guns are silent." },
      })
    end
  end,
  worked = function(m, t, i)
    table.insert(m.task("guns_" .. t.side).things, gun_id(W.other(t.side), i))
    m.say(t.side == "allied" and "You can see gun " .. i or "They have seen gun " .. i)
  end,
  broken = function(m, thing)
    -- One that fell to something else has been found all the same.
    local side = W.other(thing.side)
    local t, i = m.task("guns_" .. side), tonumber(thing.id:sub(-1))
    local known = false
    for _, id in ipairs(t.things) do known = known or id == thing.id end
    if not known then t.things[#t.things + 1] = thing.id end
    m.task("look_" .. side).spots[i].done = true
    QM.Map.place("decal", thing.x, thing.y, { image = "deepCrater" })
    QM.Fire.start(thing.x, thing.y, { size = 5, time = 40 })
    m.say(thing.side == "allied" and "One of your guns is gone" or "One of their guns is gone")
  end,
  tick = function(m)
    for _, side in ipairs({ m.side, m.foe }) do
      local target
      for _, id in ipairs(m.task("guns_" .. side).things) do if not m.thing(id).gone then target = target or m.thing(id) end end
      for i = 1, #GUNS do
        local gun, key = m.thing(gun_id(side, i)), side .. i
        if target and not gun.gone and W.now() >= (m.own[key] or 0) then
          local rng, stray = W.rng("missions"), m.tune.stray
          m.own[key] = W.now() + m.tune.every + rng() * 2
          m.own.turned = m.own.turned or {}
          m.own.turned[key] = { x = target.x, y = target.y, at = W.now() }
          W.cards.kit.hear("howitzerFireFar", gun.x, gun.y)
          W.cards.kit.drop(side, m.tune.flight, "card_basilisk", target.x + rng(2 * stray) - stray, target.y + rng(2 * stray) - stray)
        end
      end
    end
  end,
  draw = function(m)
    local g = love.graphics
    for _, side in ipairs({ "allied", "axis" }) do
      for i = 1, #GUNS do
        local gun, seen = m.thing(gun_id(side, i)), side == "allied" or m.task("look_allied").spots[i].done
        if seen and not gun.gone then
          local to = m.own.turned and m.own.turned[side .. i]
          local a = to and math.atan2(to.y - gun.y, to.x - gun.x) or side == "allied" and 0 or math.pi
          local back = to and math.max(0, 14 - (W.now() - to.at) * 20) or 0
          g.push()
          g.translate(gun.x, gun.y)
          g.setColor(0.36, 0.33, 0.24)
          g.circle("fill", 0, 0, 58)
          g.setColor(0.27, 0.25, 0.18)
          g.circle("fill", 0, 0, 50)
          g.rotate(a)
          g.setColor(0.12, 0.13, 0.1)
          g.polygon("fill", -46, -26, -40, -30, -4, -7, -4, 7, -40, 30, -46, 26, -16, 0)
          g.rectangle("fill", -14, -24, 22, 10)
          g.rectangle("fill", -14, 14, 22, 10)
          g.setColor(0.33, 0.38, 0.26)
          g.rectangle("fill", 6, -20, 6, 40)
          g.rectangle("fill", -20 - back, -8, 34, 16)
          g.setColor(0.2, 0.23, 0.17)
          g.rectangle("fill", 10 - back, -5, 70, 10)
          g.rectangle("fill", 76 - back, -8, 12, 16)
          g.pop()
        end
      end
    end
  end,
})

-- Supply War. Both columns drive by themselves, each on its own side of the same road.
W.battle_type("supply_war", {
  tune = T.supply_war, strength = T.supply_war.strength,
  setup = function(m)
    local tune, middle = m.tune, m.place(m.side, "road").y
    for _, side in ipairs({ m.side, m.foe }) do
      local who, d = {}, side == "allied" and 1 or -1
      for i = 1, tune.cars do who[i] = m.park(side, m.carrier(W.side(side).army), m.along(side, 0.02) - d * (i - 1) * tune.gap, middle + d * tune.lane).id end
      m.add("escort", {
        id = "carriers_" .. side, side = side, who = who, need = tune.need, place = "far", leaves = true, alone = true, wait = m.minutes(tune.ready), name = "The end of the road", them = "Your carriers",
        text = { "Get three of your five supply carriers to the far end of the road. They drive by themselves, and wait when none of your people are near.",
          "The enemy has five carriers on the same road. Stop them before three are through." },
        wins = { "Your supplies got through first.", "The enemy's supplies got through first." },
        loses = { "Too few of the enemy's carriers are left.", "Too few of your carriers are left." },
      })
    end
  end,
  tick = function(m)
    m.count("arrived", m.task("carriers_allied").got)
    m.count("lost", m.tune.cars - m.task("carriers_allied").got - #m.people(m.task("carriers_allied")))
  end,
})

-- Infestation. Every nest that is left brings more of them.
local NESTS = { { 0.45, 0.22 }, { 0.55, 0.75 }, { 0.75, 0.3 }, { 0.85, 0.68 } }
W.battle_type("infestation", {
  tune = T.infestation, strength = T.infestation.strength, at_once = true,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local h = o.tune.held
    o.share(list, { { h[1], from = o.name(o.side, "second") }, { h[2], from = o.name(o.side, "third") }, { h[3], from = o.flank(o.side, "north", 0.7, 0.85) } })
  end,
  setup = function(m)
    local ids = {}
    for i = 1, m.tune.nests do
      local x, y = m.free(m.along(m.side, NESTS[i][1]), QM.Camera.height() * NESTS[i][2], 90)
      ids[i] = "nest" .. i
      m.add_thing({ id = ids[i], name = "Nest", side = m.foe, x = x, y = y, r = 110, health = m.tune.health, next = W.now() + m.tune.every * i / m.tune.nests })
    end
    m.add("destroy", {
      id = "nests", things = ids,
      text = { "Destroy all of the nests. More enemies come out of each one until it is gone. Blasts are quickest, but anyone who stands at one undisturbed can do it.",
        "Don't let them destroy all of your nests. More of yours come out of each one as long as it stands." },
      wins = { "The last nest is gone.", "Your last nest is gone." },
    })
    deadline(m, { "Hold out until there are too many of you.", "Be done before there are too many of them." }, { "There are too many of you to stop now.", "There are too many of them to stop now." })
    enough_left(m, m.tune.least, { "Too few of the attackers are left.", "Too few of your people are left." })
  end,
  tick = function(m)
    local roles = W.armies[W.side(m.foe).army].roles
    for _, id in ipairs(m.task("nests").things) do
      local t = m.thing(id)
      if not t.gone and W.now() >= t.next then
        t.next = W.now() + m.tune.every
        -- Every third time somebody comes along who can lead them.
        t.broods = (t.broods or 0) + 1
        local n = m.party(m.tune.brood)
        local units = { { roles.line, n } }
        if t.broods % 3 == 1 then table.insert(units, 1, { roles.leader, 1 }) end
        if W.battle.room(m.foe) > n then m.put(m.foe, units, m.free(t.x + (m.side == "allied" and 120 or -120), t.y)) end
      end
    end
    m.count("nests", m.task("nests").got)
  end,
  -- As long as a nest stands there will be more of them.
  gone = function(m, side)
    if side ~= m.foe then return end
    for _, id in ipairs(m.task("nests").things) do if not m.thing(id).gone then return false end end
  end,
  broken = function(m, t)
    QM.Fire.start(t.x, t.y, { size = 7, time = 40 })
    m.say(t.side == "axis" and "The nest is destroyed" or "They have destroyed one of your nests")
  end,
  draw = function(m)
    local g = love.graphics
    for _, id in ipairs(m.task("nests").things) do
      local t = m.thing(id)
      local soon = math.max(0, 1 - (t.next - W.now()) / 8)      -- it swells before they come out
      local beat = 1 + 0.04 * math.sin(W.now() * (2 + 5 * soon) + t.x)
      for i = 1, 9 do
        local a = i * 0.698
        g.setColor(t.gone and 0.1 or 0.24, t.gone and 0.09 or 0.13, t.gone and 0.08 or 0.17)
        g.ellipse("fill", t.x + math.cos(a) * 62, t.y + math.sin(a) * 48, 34, 26)
      end
      g.setColor(t.gone and 0.13 or 0.38, t.gone and 0.12 or 0.2, t.gone and 0.11 or 0.26)
      g.ellipse("fill", t.x, t.y, 70 * beat, 54 * beat)
      if not t.gone then
        for i = 1, 6 do
          local a = i * 1.047 + 0.4
          g.setColor(0.62, 0.42, 0.3)
          g.ellipse("fill", t.x + math.cos(a) * 46, t.y + math.sin(a) * 35, 13 * beat, 11 * beat)
          g.setColor(0.85, 0.68, 0.42, 0.8)
          g.circle("fill", t.x + math.cos(a) * 46 - 3, t.y + math.sin(a) * 35 - 4, 4)
        end
      end
      g.setColor(0.05, 0.03, 0.04)
      g.ellipse("fill", t.x, t.y, 24, 17)
    end
  end,
})

-- Three-Way War.
-- CUSTOM: the game knows two sides and no more. The third army stands on the side of whoever isn't winning and changes over when that
-- changes, so everybody fights the leader, and the two others leave each other alone meanwhile. Nobody but this file leads it: its groups
-- have g.third. QM checked: there is no third side. A helper could be: QM.Sides.add(id, { hostile = { ... } }).
local VIOLET = { 0.78, 0.45, 1 }
local function third_of(s)
  local g = W.groups.of(s)
  return g ~= nil and g.third == true
end
local function thirds()
  local out = {}
  for _, g in ipairs(W.groups.all()) do if g.third then out[#out + 1] = g end end
  return out
end
-- How many of its own a side has, those who wait among them.
local function own_people(m, side)
  local n = m.fit(side) + m.waiting(side)
  for _, s in ipairs(W.army.all(side)) do if third_of(s) then n = n - 1 end end
  return n
end
local function third_left()
  local n = 0
  for _, g in ipairs(thirds()) do n = n + #W.groups.men(g) end
  return n
end
-- Groups with g.still take no orders but this one.
local function send(g, o) W.orks.kit.send(g, o, 1e6) end
local function change_over(m, side)
  m.own.with = side
  for _, g in ipairs(thirds()) do m.turn(g, side) end
end
-- Whom it goes for: whoever has the middle, or has had it for longer, or has more people. When it has the middle itself, the stronger one.
local function leader(m)
  local own = m.own
  if own.holder == "allied" or own.holder == "axis" then return own.holder end
  if not own.holder and own.had.allied ~= own.had.axis then return own.had.allied > own.had.axis and "allied" or "axis" end
  return own_people(m, "allied") >= own_people(m, "axis") and "allied" or "axis"
end
local function name_of(m) return W.armies[m.own.third.army].name end
local function arrive(m)
  local own, third = m.own, m.own.third
  own.with, own.came = W.other(leader(m)), W.now()
  W.state.third = third.army
  local templates, names = W.armies[third.army].muster.templates, {}
  for name in pairs(templates) do names[#names + 1] = name end
  table.sort(names)
  local rng = W.rng("missions")
  local entries = W.muster.build(third.army, third.origin, math.floor(m.size * m.tune.share), names[rng(#names)], rng, { vehicles = 0 })
  local at, high, room = m.place(m.side, "second"), QM.Camera.height(), math.max(25, W.battle.room(own.with))
  for i, e in ipairs(entries) do
    local units, n = { { e.unit, e.n } }, W.muster.bodies({ e })
    if e.leader then table.insert(units, 1, { e.leader, 1 }) end
    for _, id in ipairs(e.with or {}) do units[#units + 1] = { id, 1 } end
    if n <= room then
      room = room - n
      local before = #W.state.battle.people
      local row = math.floor((i - 1) / 2) % 5
      local _, g = m.put(own.with, units, at.x + (row % 2 == 0 and -1 or 1) * math.ceil(row / 2) * 230, i % 2 == 0 and high - 110 or 110, third.origin)
      -- In the end they are the enemy's, whoever they stood beside.
      for k = before + 1, #W.state.battle.people do W.state.battle.people[k].side = "axis" end
      if g then g.third, g.still = true, W.now() + 1e6 end
    end
  end
  m.say("A third army is here: " .. name_of(m))
end
local function look_at_middle(m, dt)
  local own, z, n = m.own, m.zone("middle"), { allied = 0, axis = 0, third = 0 }
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(m.within(side, z)) do
      local who = third_of(s) and "third" or side
      n[who] = n[who] + 1
    end
    for _, v in ipairs(m.cars(side)) do if apart(v, z) <= z.r then n[side] = n[side] + 3 end end
  end
  local strong
  for who, count in pairs(n) do if count > 0 and count >= m.tune.stronger * (n.allied + n.axis + n.third - count) then strong = who end end
  if strong and strong ~= own.holder then
    if own.by ~= strong then own.by, own.got = strong, 0 end
    own.got = own.got + dt
    if own.got >= m.tune.take then
      own.holder, own.by, own.got = strong, nil, 0
      z.note = strong == "third" and name_of(m) or nil
      m.give_zone(z, strong == "allied" and "allied" or "axis")
    end
  else own.by, own.got = nil, 0 end
  z.by, z.got = own.by and (own.by == "allied" and "allied" or "axis"), own.got
  if own.holder and own.holder ~= "third" then own.had[own.holder] = own.had[own.holder] + dt end
end
local function lead_thirds(m)
  local z = m.zone("middle")
  for i, g in ipairs(thirds()) do
    local x, y = W.groups.centre(g)
    if x then
      local foe, least = nil, m.tune.sees
      W.army.near(x, y, least, function(s, d) if d < least then foe, least = s, d end end, W.other(g.side))
      local o = g.order
      if foe then
        local old = o and o.attack and W.army.by_id(o.attack)
        if not (old and W.army.fit(old) and old.faction ~= g.side and apart(old, { x = x, y = y }) < m.tune.sees) then send(g, { attack = foe }) end
      else
        local to = z.y + ((i % 3) - 1) * 90
        if not o or o.attack or math.abs(o.x - z.x) > 60 then send(g, { x = z.x, y = to, run = true }) end
      end
    end
  end
end
W.battle_type("three_way_war", {
  tune = T.three_way_war, strength = T.three_way_war.strength,
  setup = function(m)
    local data, rng = W.state.battle.spec.data, W.rng("missions")
    local third = data and data.third
    if not third then
      -- One that isn't here yet. Where there are only two, the enemy's comes again.
      local free, ours, theirs = {}, W.side("allied").army, W.side("axis").army
      for _, pack in ipairs(W.modes.skirmish.armies()) do if pack.id ~= ours and pack.id ~= theirs then free[#free + 1] = pack.id end end
      local army = free[1] and free[rng(#free)] or theirs
      local origins = W.modes.skirmish.of("origins", army)
      third = { army = army, origin = origins[rng(#origins)].id }
    end
    m.own.third, m.own.had, m.own.got = { army = third.army, origin = third.origin }, { allied = 0, axis = 0 }, 0
    m.add_zone({ id = "middle", name = "The middle", at = "second", take = m.tune.take, locked = true })
    local seconds = m.minutes(m.tune.minutes)
    m.own.half = seconds / 2
    m.add("survive", {
      id = "time", seconds = seconds, least = 0,
      text = { "Have the middle of the map when time is up. Halfway through, a third army arrives and attacks whoever is winning.",
        "Have the middle of the map when time is up. Halfway through, a third army arrives and attacks whoever is winning." },
    })
  end,
  done = function(m, t) if t.id == "time" and not m.own.holder then m.say("The next army to have the middle wins") end end,
  tick = function(m, dt)
    local own = m.own
    look_at_middle(m, dt)
    if not own.came and (W.now() >= own.half or own_people(m, "axis") == 0) then arrive(m) end
    if own_people(m, "allied") == 0 then return m.over("axis", { "", "Nobody in your army can fight any more." }) end
    if own_people(m, "axis") == 0 and own.came and third_left() == 0 then return m.over("allied", { "Both of the other armies are beaten.", "" }) end
    if m.task("time").state == "done" and own.holder then
      return m.over(own.holder == "allied" and "allied" or "axis", {
        "You have the middle, and both of the other armies have lost.", own.holder == "third" and "The third army has the middle, and everybody else has lost." or "The enemy has the middle." })
    end
    if not own.came then return end
    local want = W.other(leader(m))
    own.want = want ~= own.with and (own.want or W.now()) or nil
    if own.want and W.now() - own.want >= m.tune.turns then
      own.want = nil
      change_over(m, want)
      m.say(want == "axis" and "The third army is coming for you" or "The third army is going for the enemy")
    end
    if W.now() >= (own.round or 0) then
      own.round = W.now() + 2
      lead_thirds(m)
    end
  end,
  -- The third army is still there, or still to come.
  gone = function(m, side)
    if side == "axis" and (not m.own.came or third_left() > 0) then return false end
  end,
  goals = function(m, side, goal)
    local z = m.zone("middle")
    goal({ id = "middle", x = z.x, y = z.y, r = z.r, act = m.own.holder == side and "stand" or "take", weight = 3 })
  end,
  draw = function()
    local g = love.graphics
    g.setLineWidth(2)
    for _, group in ipairs(thirds()) do
      for _, s in ipairs(W.groups.men(group)) do
        if s.faction == "allied" or s.flagged > 0 then
          g.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.8)
          g.ellipse("line", s.x, s.y + 4, 20, 14)
        end
      end
    end
  end,
})
