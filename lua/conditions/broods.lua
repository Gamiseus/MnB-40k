-- Conditions of the Tyranids: who hears whom, what is eaten and what it's worth, what the swarm learns; and of psykers in all armies.
local W = MnB40k
local A, G, S = W.army, W.groups, W.swarm
local K = W.conditions.kit
local floor, max, min, sin, cos, pi, huge = math.floor, math.max, math.min, math.sin, math.cos, math.pi, math.huge
local g = love.graphics
local apart, state = K.apart, W.conditions.state
local psychic

-- Psykers. --------------------------------------------------------------------------------------------------------------
-- Skills that reach into the warp, and who else fights with it.
local POWERS = {}
for id in ("barrier psychic_maelstrom zzap da_jump sending scream warp_lance psychic_scream barrier_over_its_brood pulse relay dominate terror will_of_the_hive"):gmatch("%S+") do
  POWERS[id] = true
end
local MINDS = { psyker = true, astropath = true, weirdboy = true, zoanthrope = true, neurotyrant = true, neurolictor = true, maleceptor = true, broodlord = true }
local BACKFIRES = 25
local function backfire(s, amount)
  floatyText(s, "It hurts him!")
  A.hurt(s, amount or BACKFIRES, { kind = "warp", pen = 3, paced = true })
end
-- used(c, s, skill): somebody has just used a power.
local used = {}
local use = A.use
function A.use(s, id, ...)
  local done = use(s, id, ...)
  if done and POWERS[id] then
    for name, fn in pairs(used) do
      local c = state(name)
      if c then fn(c, s, id) end
    end
  end
  return done
end
function psychic(source)
  local by = source.by
  return source.kind == "psychic" or source.kind == "warp" or by ~= nil and by.wh ~= nil and MINDS[by.wh.unit] == true and source.kind ~= "melee"
end

local LIKELIER = 7                     -- in a hundred, for each time somebody of this side has used one
function used.witch_light(c, s, id)
  local wait = s.wh.cool[id] - W.now()
  s.wh.cool[id] = W.now() + wait / 2
  local n = c[s.faction] or 0
  c[s.faction] = n + 1
  if K.rng(100) <= n * LIKELIER then
    c[s.faction], c.backfired = 0, (c.backfired or 0) + 1
    backfire(s)
  end
end
W.condition("witch_light", {
  screen = function(_, w, h)
    g.setColor(0.35, 0.8, 0.5, 0.05 + 0.03 * sin(W.now() * 0.7))
    g.rectangle("fill", 0, 0, w, h)
  end,
})
-- As often again as the psyker's own mishaps.
function used.warp_storm(c, s) if K.rng(12) == 1 then c.backfired = (c.backfired or 0) + 1 backfire(s) end end
W.condition("warp_storm", {
  hurt = function(_, s, amount, source) if source.by and source.by ~= s and psychic(source) then return amount * 2 end end,
  screen = function(_, w, h)
    g.setColor(0.55, 0.2, 0.75, 0.07 + 0.04 * sin(W.now() * 1.3))
    g.rectangle("fill", 0, 0, w, h)
  end,
})
local BESIDE = { reach = 90, hurts = 18, one_in = 3 }
function used.moons_out(c, s)
  if s.wh.unit ~= "weirdboy" or s.faction ~= "allied" or K.rng(BESIDE.one_in) > 1 then return end
  c.shocked = (c.shocked or 0) + 1
  A.near(s.x, s.y, BESIDE.reach, function(m) if m ~= s then A.hurt(m, BESIDE.hurts, { kind = "warp", pen = 3 }) end end)
end
W.condition("moons_out", {
  hurt = function(_, _, amount, source)
    local by = source.by
    if by and by.wh and by.wh.unit == "weirdboy" and by.faction == "allied" and psychic(source) then return amount * 1.5 end
  end,
})
if not Creatures then
  W.condition("capillary_towers", { fits = function() return false end })
  return
end

local O = W.orks
local function tyranids(side) return W.side(side).army == "tyranids" end
local function creature(s) return s.creature ~= nil and s.wh ~= nil and s.wh.army == "tyranids" end
local function basic(s) return creature(s) and A.unit(s).follows == true end
local function nodes(side)
  local out = {}
  for _, s in ipairs(A.all(side)) do if creature(s) and A.unit(s).node then out[#out + 1] = s end end
  table.sort(out, function(a, b)
    local x, y = A.unit(a).cost or 0, A.unit(b).cost or 0
    if x ~= y then return x > y end
    return a.id < b.id
  end)
  return out
end

-- What a condition does to the numbers of swarm.lua, by its id: fn(c, node), fn(c, s), fn(c, s, unit of the body).
local REACH, PACE, MEAL = {}, {}, {}
local function times(list, ...)
  local n = 1
  for id, fn in pairs(list) do
    local c = state(id)
    if c then n = n * (fn(c, ...) or 1) end
  end
  return n
end
S.reaches[#S.reaches + 1] = function(node) return times(REACH, node) end
S.paces[#S.paces + 1] = function(s) return times(PACE, s) end
S.meals[#S.meals + 1] = function(s, unit) return times(MEAL, s, unit) end

--- It obeys nobody from now on. As long as it is dazed, synapse.lua looks for no node for it.
local LOST = 1e8
local function wild(s)
  local c = s.creature
  if c.node == nil and c.feral and (c.dazed or 0) > LOST / 2 then return false end
  S.kit.own(s).dazed = true            -- a fleet that stands dazed for longer doesn't do so now
  c.node, c.called, c.relay, c.feral, c.dazed = nil, nil, nil, true, LOST
  Creatures.post(s)
  return true
end
local function tame(s) if (s.creature.dazed or 0) > LOST / 2 then s.creature.dazed = nil end end

-- Synapse. --------------------------------------------------------------------------------------------------------------
-- The nodes of a force, dearest first: { entry, key, unit }.
local function nodes_of(force)
  local out = {}
  for _, e in ipairs(force) do
    if e.leader and W.units[e.leader] and W.units[e.leader].node then out[#out + 1] = { e = e, key = "leader", unit = e.leader } end
    if W.units[e.unit] and W.units[e.unit].node then out[#out + 1] = { e = e, key = "unit", unit = e.unit } end
  end
  table.sort(out, function(a, b) return (W.units[a.unit].cost or 0) > (W.units[b.unit].cost or 0) end)
  return out
end
-- Leaves so many of them, and the broods of the others without one.
local function keep_nodes(force, n)
  local list = nodes_of(force)
  for i, one in ipairs(list) do
    if one.key == "leader" and i > n then one.e.leader = nil
    elseif one.key == "unit" then
      if i <= n then one.e.n = 1 else for k = #force, 1, -1 do if force[k] == one.e then table.remove(force, k) end end end
    end
  end
  for _ = #list + 1, n do force[#force + 1] = { unit = "warrior_ranged", n = 1 } end
end

W.condition("one_mind", {
  plan = function(forces) keep_nodes(forces.allied, 1) end,
  on_soldier_in = function(c, s)
    if s.faction ~= "allied" or not creature(s) or not A.unit(s).node or c.id then return end
    c.id, s.maxHealth, s.health = s.id, s.maxHealth * 2, s.health * 2
  end,
})
function REACH.one_mind(_, node) return node.faction == "allied" and 2 or nil end
W.condition("many_voices", {
  plan = K.brings("allied", { { unit = "warrior_ranged", n = 1 }, { unit = "warrior_ranged", n = 1 }, { unit = "warrior_melee", n = 1 } }, "many_voices"),
})
function REACH.many_voices(_, node) return node.faction == "allied" and 0.5 or nil end
function REACH.too_much_noise(c, node) return node.faction == "allied" and c.loud and 2 / 3 or nil end
W.condition("too_much_noise", {
  every = 0.5, tick = function(c) c.loud = O.waaagh_on("axis") or O.bar("axis") > 60 end,
  screen = function(c, w)
    if not c.loud then return end
    g.setFont(QM.UI.font(18))
    g.setColor(1, 0.45, 0.3)
    g.printf("The Orks drown out your synapse", 0, 56, w, "center")
  end,
})

local shadows = S.shadows
function S.shadows(side) return shadows(side) + (side == "allied" and state("shadow_deepens") and 1 or 0) end
W.condition("shadow_deepens", {})

W.condition("feral_tide", {
  every = 0.25,
  tick = function(c)
    c.wild = c.wild or {}
    for _, s in ipairs(A.all("allied")) do
      if basic(s) then
        local id = tostring(s.id)
        if s.creature.feral and not c.wild[id] then c.wild[id] = true end
        if c.wild[id] then wild(s) end
      end
    end
  end,
  hurt = function(c, _, amount, source)
    local by = source.by
    if by and by.creature and by.faction == "allied" and c.wild and c.wild[tostring(by.id)] then return amount * 2 end
  end,
})

-- Each brood knows the node it came with.
W.condition("splintered", {
  every = 0.25,
  plan = function(forces) keep_nodes(forces.allied, 2) end,
  tick = function(c)
    c.home = c.home or {}
    for _, s in ipairs(A.all("allied")) do
      if basic(s) then
        local id, node = tostring(s.id), s.creature.node
        if node and not c.home[id] then c.home[id] = node end
        local own = c.home[id] and A.by_id(c.home[id])
        if own and own.dead == 0 and own.health > 0 then
          -- Its own takes it back when it is near enough.
          if node and node ~= own.id then wild(s)
          elseif not node and apart(own, s.x, s.y) <= S.reach(own) * 0.9 then tame(s) end
        elseif c.home[id] then wild(s) end
      end
    end
  end,
  ground = function()
    for i, node in ipairs(nodes("allied")) do
      g.setColor(i == 1 and 0.75 or 0.35, 0.5, i == 1 and 1 or 0.9, 0.5)
      g.setLineWidth(3)
      g.circle("line", node.x, node.y, 34)
    end
  end,
})

-- They wait outside until somebody has been killed.
W.condition("silent_approach", {
  plan = function(forces)
    local force = forces.allied
    for i = #force, 1, -1 do
      local e = force[i]
      if e.leader and W.units[e.leader] and W.units[e.leader].node then
        -- The node's own part of what belongs to a group goes along with it.
        local first = { unit = e.leader, n = 1, call = "silent_approach" }
        for _, key in ipairs({ "roster", "names", "levels" }) do if e[key] and #e[key] > 0 then first[key] = { table.remove(e[key], 1) } end end
        e.leader = nil
        table.insert(force, first)
      elseif W.units[e.unit] and W.units[e.unit].node then e.call, e.reserve, e.at = "silent_approach", nil, nil end
    end
  end,
  on_soldier_dead = function(c, s, by)
    if c.over or s.faction ~= "axis" or by and by.faction == "axis" then return end
    c.over = true
    W.missions.call("allied", "silent_approach")
    K.tell("Your synapse creatures are coming")
  end,
})

local FLEES = { from = 750, step = 700 }
W.condition("the_node_runs", {
  every = 1,
  start = function(c)
    local s = nodes("axis")[1]
    c.id = s and s.id
  end,
  tick = function(c)
    local s = c.id and A.by_id(c.id)
    if c.over or not c.id then return end
    if not (s and s.dead == 0 and s.health > 0) then
      c.over = true
      for _, m in ipairs(A.all("axis")) do if basic(m) then wild(m) end end
      K.tell("Their synapse creature is dead, and the swarm falls apart")
      return
    end
    local group = G.of(s)
    if not group then return end
    K.keep(group, 3)
    local foe, near
    A.near(s.x, s.y, FLEES.from, function(e, d) if not near or d < near then foe, near = e, d end end, "allied")
    if not foe then return end
    -- To wherever the fewest of yours are close.
    local bx, by, best
    for i = 0, 7 do
      local a = i * pi / 4
      local x, y = max(player.endLine * 0.3, min(player.endLine - 60, s.x + cos(a) * FLEES.step)), K.on_map(s.y + sin(a) * FLEES.step)
      local far = 0
      if apart(s, x, y) > 200 then
        far = huge
        for _, e in ipairs(A.all("allied")) do far = min(far, apart(e, x, y)) end
      end
      if not best or far > best then bx, by, best = x, y, far end
    end
    K.order(group, { x = bx, y = by, run = true })
    c.ran = true
  end,
  sky = function(c)
    local s = c.id and not c.over and A.by_id(c.id)
    if s and s.flagged > 0 then K.label("The node", s.x, s.y - 60, { 0.8, 0.6, 1 }) end
  end,
})

-- Where the nodes of both sides are heard, a brood hears neither.
W.condition("crossed_minds", {
  every = 0.5,
  tick = function(c)
    local ours, theirs = nodes("allied"), nodes("axis")
    local function heard(s, list) for _, node in ipairs(list) do if apart(node, s.x, s.y) <= S.reach(node) then return true end end return false end
    c.n = 0
    K.everybody(function(s)
      if basic(s) then
        if heard(s, ours) and heard(s, theirs) then
          wild(s)
          c.n = c.n + 1
        else tame(s) end
      end
    end)
  end,
})

W.condition("one_survives", {
  every = 1, tick = function() for _, side in ipairs(K.SIDES) do K.show_all(W.other(side), nodes(side), 2.5) end end,
  sky = function()
    for _, side in ipairs(K.SIDES) do
      for _, s in ipairs(nodes(side)) do
        g.setColor(0.8, 0.6, 1, 0.5 + 0.3 * sin(W.now() * 3))
        g.setLineWidth(2)
        g.circle("line", s.x, s.y, 30)
      end
    end
  end,
})

local EATEN = { every = 60, most = 12 }
W.condition("cannibals", {
  every = 1,
  tick = function(c)
    if W.now() < (c.next or EATEN.every) then return end
    c.next = W.now() + EATEN.every
    local e = S.kit.state().eaten
    if e.allied == e.axis then return end
    local side = e.allied > e.axis and "allied" or "axis"
    local broods, most = {}, nil
    for _, s in ipairs(A.all(W.other(side))) do
      local b = basic(s) and s.wh.unit .. (s.creature.node or 0)           -- those of a kind who hear the same node
      if b then
        broods[b] = broods[b] or {}
        if #broods[b] < EATEN.most then table.insert(broods[b], s) end
        if not most or #broods[b] > #most then most = broods[b] end
      end
    end
    for _, s in ipairs(most or {}) do K.turncoat(s, side) end
    c.taken = (c.taken or 0) + #(most or {})
    if most then K.tell(side == "allied" and "One of their broods is yours now" or "They have taken over one of your broods") end
  end,
})

-- Biomass. --------------------------------------------------------------------------------------------------------------
local function start_with(full)
  return function()
    local _, most = W.cards.has("allied")
    W.cards.rules("allied", { n = full and most or 0 })
  end
end
W.condition("starved", { start = start_with(false) })
function MEAL.starved(_, s) return s.faction == "allied" and 2 or nil end
W.condition("gorged", { start = start_with(true) })
function PACE.gorged(_, s) return s.faction == "allied" and W.now() < 120 and 2 / 3 or nil end
W.condition("good_eating", {})
function MEAL.good_eating(_, _, unit) return unit and W.units[unit] and W.units[unit].army == "orks" and 2 or nil end

local TOWER = { n = 3, hp = 420, every = 20, long = 420, wide = 55 }
W.condition("capillary_towers", {
  every = 0.5, fits = function(spec) return spec.sides.allied.army == "tyranids" or spec.sides.axis.army == "tyranids" end,
  start = function(c)
    c.towers, c.fed = K.areas(TOWER.n, 34, 0.35, 0.8, function(x, y) return y > 200 and y < QM.Camera.height() - 200 end), 0
    for _, t in ipairs(c.towers) do t.hp = TOWER.hp end
  end,
  on_explosion = function(c, x, y) for _, t in ipairs(c.towers or {}) do if t.hp > 0 and apart(t, x, y) < 95 then t.hp = t.hp - 130 end end end,
  tick = function(c, dt)
    c.next = (c.next or TOWER.every) - dt
    local pays = c.next <= 0
    if pays then c.next = TOWER.every end
    for _, t in ipairs(c.towers) do
      if t.hp > 0 then
        for _, side in ipairs(K.SIDES) do
          if tyranids(side) then
            if pays then W.cards.gain(side, 1, t.x, t.y) c.fed = c.fed + 1 end
          else t.hp = t.hp - K.wear(t.x, t.y, dt, side) end
        end
        if t.hp <= 0 then
          -- It falls away from the middle of the map's height, or it wouldn't fit.
          local down = t.y < QM.Camera.height() / 2
          t.box = { t.x - TOWER.wide, down and t.y or t.y - TOWER.long, t.x + TOWER.wide, down and t.y + TOWER.long or t.y }
          K.crush({ box = t.box }, 110, 200)
          QM.Sounds.play("rockDestroyed", 0.9)
          K.tell("A tower has come down")
        end
      end
    end
  end,
  sky = function(c)
    for _, t in ipairs(c.towers or {}) do
      if t.box then
        K.fill({ box = t.box }, { 0.36, 0.2, 0.24 })
        g.setColor(0.55, 0.32, 0.36)
        for y = t.box[2] + 15, t.box[4], 30 do g.rectangle("fill", t.box[1] + 6, y, TOWER.wide * 2 - 12, 9) end
      else
        g.setColor(0, 0, 0, 0.35)
        g.ellipse("fill", t.x + 18, t.y + 22, 46, 34)
        K.fill({ x = t.x, y = t.y, r = 44 }, { 0.36, 0.2, 0.24 })
        K.fill({ x = t.x, y = t.y - 6, r = 30 }, { 0.55, 0.32, 0.36 })
        g.setColor(0.6, 0.85, 0.3, 0.6 + 0.3 * sin(W.now() * 2 + t.x))
        g.circle("fill", t.x, t.y - 8, 14)
      end
    end
  end,
  goals = function(c, side, goal)
    for i, t in ipairs(not tyranids(side) and c.towers or {}) do if t.hp > 0 then goal({ id = "tower" .. i, x = t.x, y = t.y, r = 90, act = "stand", weight = 0.7 }) end end
  end,
})

local BITE = { reach = 60, heals = 60 }
W.condition("wounded_node", {
  every = 1,
  start = function(c)
    local s = nodes("allied")[1]
    if s then c.id, s.health = s.id, s.maxHealth / 3 end
  end,
  tick = function(c)
    local s = c.id and A.by_id(c.id)
    if not (s and A.fit(s)) or s.health >= s.maxHealth then return end
    local body = Creatures.corpses(s.x, s.y, BITE.reach)[1]
    if not body then return end
    body.eat(1)
    A.heal(s, BITE.heals)
    c.ate = (c.ate or 0) + 1
  end,
})

-- Theirs burn whatever lies near them.
W.condition("burning_ground", {
  every = 2,
  plan = K.brings("axis", { { unit = "cadian", n = 6, leader = "sergeant", with = { "special_weapons" }, weapon = "flamer" }, { unit = "cadian", n = 6, leader = "sergeant", with = { "special_weapons" }, weapon = "flamer" } }, "burning_ground"),
  tick = function(c)
    for _, s in ipairs(A.all("axis")) do
      local body = s.weapon and s.weapon.tag == "wh_flamer" and Creatures.corpses(s.x, s.y, 220)[1]
      if body then
        body.eat(1)
        QM.Fire.start(body.x, body.y, { size = 3, time = 6, spreads = false })
        c.burnt = (c.burnt or 0) + 1
      end
    end
  end,
})

W.on("eaten", function(s, body)
  local c = state("the_officers_mind")
  local unit = body.unit and W.units[body.unit]
  if c and not c.known and s.faction == "allied" and unit and unit.army == "guard" and (unit.commands or unit.knows_all) then
    c.known = true
    K.tell("The swarm knows what he knew: where all of them are")
  end
end, "conditions_broods")
W.condition("the_officers_mind", {
  every = 2, plan = K.brings("axis", { { unit = "platoon_commander", n = 1 } }, "the_officers_mind"),
  tick = function(c) if c.known then K.show_all("allied", A.all("axis"), 5) end end,
})

local STOPS = { reach = 170, lasts = 4, most = 6 }
W.condition("feeding_frenzy", {
  on_soldier_dead = function(c, s)
    local x, y, n = s.x, s.y, 0
    if x > 9000 then return end
    A.near(x, y, STOPS.reach, function(m)
      if creature(m) and not A.unit(m).node and n < STOPS.most and m ~= s then
        n = n + 1
        Creatures.stop(m)
        Creatures.freeze(m, STOPS.lasts)
        m.wh.gorges = W.now() + STOPS.lasts
      end
      return n >= STOPS.most
    end, "axis")
    c.stopped = (c.stopped or 0) + n
  end,
  aim = function(_, _, target) if target.wh and (target.wh.gorges or 0) > W.now() then return 1.4 end end,
})

-- What it learns. -------------------------------------------------------------------------------------------------------
local AGAINST = {
  guard = { text = "Its hide has grown thick against their guns", change = function(s) s.wh.armour = max(s.wh.armour or 0, 1) end },
  orks = { text = "It has grown tougher against their blows", change = function(s) s.maxHealth, s.health = s.maxHealth * 1.25, s.health * 1.25 end },
  tyranids = { text = "It has grown faster than the other swarm", pace = 1.2 },
}
local function prey() return AGAINST[W.side("axis").army] or AGAINST.guard end
W.condition("old_prey", {
  start = function() K.tell(prey().text) end,
  on_soldier_in = function(_, s)
    local a = s.faction == "allied" and basic(s) and prey()
    if a and a.change then a.change(s) end
  end,
})
function PACE.old_prey(_, s) return s.faction == "allied" and basic(s) and prey().pace or nil end

local SKIN = 180
W.condition("changing_skin", {
  every = 1,
  tick = function(c)
    local fast = floor(W.now() / SKIN) % 2 == 1
    if c.fast ~= nil and c.fast ~= fast then K.tell(fast and "Your swarm is faster now" or "Your swarm has better armour now") end
    c.fast = fast
    for _, s in ipairs(A.all("allied")) do
      if basic(s) then
        s.wh.skin = s.wh.skin or { armour = s.wh.armour or 0 }
        s.wh.armour = s.wh.skin.armour + (fast and 0 or 1)
      end
    end
  end,
})
function PACE.changing_skin(c, s) return c.fast and s.faction == "allied" and basic(s) and 1.25 or nil end

W.condition("acid_blood", {
  on_soldier_dead = function(c, s, by, how)
    if s.faction ~= "allied" or not creature(s) or not (by and by.wh) or how ~= "melee" and apart(by, s.x, s.y) > 55 then return end
    c.burnt = (c.burnt or 0) + 1
    K.takes(by, 22, "acid", s)
    if by.weapon and not by.creature then QM.Buffs.give(by, W.id("poison")) end
  end,
})

-- The weapon that has done most to it does less and less, down to two fifths.
local LEARNS = { every = 400, step = 0.1, most = 0.6 }
W.condition("adapted", {
  hurt = function(c, s, amount, source)
    local by = source.by
    if s.faction ~= "axis" or not creature(s) or not (by and by.faction == "allied") then return end
    local gun = tostring(source.weapon or source.kind)
    c.done = c.done or {}
    c.done[gun] = (c.done[gun] or 0) + amount
    if gun ~= c.gun then
      if c.gun and c.done[gun] <= c.done[c.gun] then return end
      c.gun, c.less, c.from = gun, 0, c.done[gun]
    end
    local less = min(LEARNS.most, floor((c.done[gun] - c.from) / LEARNS.every) * LEARNS.step)
    if less > c.less and c.less == 0 then K.tell("The swarm is getting used to the weapon you use most") end
    c.less = less
    return amount * (1 - less)
  end,
})

-- Where the last battle's dead lay, by thirds of the map's height.
local THIRDS = { "north", "middle", "south" }
W.on("soldier_dead", function(s)
  if s.faction ~= "allied" or s.y < 0 or s.y > 5000 or not W.state.battle then return end
  local store = W.store("conditions")
  store.lost = store.lost or {}
  if store.lost.seed ~= W.state.seed then store.lost, store.lost_before = { seed = W.state.seed }, store.lost end
  local k = THIRDS[min(3, floor(s.y / QM.Camera.height() * 3) + 1)]
  store.lost[k] = (store.lost[k] or 0) + 1
end, "conditions_broods")
W.condition("it_remembers", {
  plan = function(forces, spec)
    local store = W.store("conditions")
    local last = store.lost and store.lost.seed ~= spec.seed and store.lost or store.lost_before or {}
    local worst = "south"
    for _, k in ipairs(THIRDS) do if (last[k] or 0) > (last[worst] or 0) then worst = k end end
    local first = K.halves(forces.axis, 0.6)
    for _, e in ipairs(first) do
      e.reserve, e.at, e.tag = nil, nil, e.tag or "it_remembers"
      if worst ~= "middle" then e.from = { "flank_" .. worst, 0.5, 0.68 } end
    end
  end,
})

-- What a kind can do that others can't, as something that a whole swarm can have. One of theirs has to die for it.
local GIFTS = {
  faster = { text = "faster", pace = 1.08 }, harder = { text = "harder blows", blows = 1.12 }, tougher = { text = "a thicker hide", takes = 0.92 },
  shoots = { text = "a better aim", shots = 1.12 }, further = { text = "a voice that carries further", reach = 1.12 }, mends = { text = "wounds that close", mends = 0.6 },
}
local HAS = {
  hormagaunt = "faster", gargoyle = "faster", winged_prime = "faster", ravener = "faster", hyperadapted_ravener = "faster", trygon = "faster", lictor = "faster", genestealer = "harder",
  warrior_melee = "harder", carnifex = "harder", screamer_killer = "harder", von_ryans_leaper = "harder", haruspex = "harder", norn_emissary = "harder",
  tyrant_guard = "tougher", hive_tyrant = "tougher", venomthrope = "tougher", termagant = "shoots", barbgaunt = "shoots", warrior_ranged = "shoots", hive_guard = "shoots",
  exocrine = "shoots", tyrannofex = "shoots", biovore = "shoots", pyrovore = "shoots", zoanthrope = "further", neurogaunt = "further", neurotyrant = "further",
  broodlord = "further", maleceptor = "further", tyranid_prime = "further", neurolictor = "further",
}
local function gifts(c, key)
  local n = 1
  for _, id in pairs(c.learned or {}) do n = n * (GIFTS[id][key] or 1) end
  return n
end
W.condition("stolen_shape", {
  every = 1,
  on_soldier_dead = function(c, s, by)
    if s.faction ~= "axis" or not creature(s) or by and by.faction == "axis" then return end
    c.learned = c.learned or {}
    if c.learned[s.wh.unit] then return end
    local id = HAS[s.wh.unit] or "mends"
    c.learned[s.wh.unit] = id
    K.tell(("From the %s your swarm has learned %s"):format(A.unit(s).name, GIFTS[id].text))
  end,
  tick = function(c, dt)
    local n = 0
    for _, id in pairs(c.learned or {}) do n = n + (GIFTS[id].mends or 0) end
    if n > 0 then for _, s in ipairs(A.all("allied")) do if creature(s) then A.heal(s, n * dt) end end end
  end,
  hurt = function(c, s, amount, source)
    local by = source.by
    if s.faction == "allied" and creature(s) then amount = amount * gifts(c, "takes") end
    if by and by.wh and by.faction == "allied" and s.faction == "axis" and creature(by) then amount = amount * gifts(c, source.kind == "melee" and "blows" or "shots") end
    return amount
  end,
})
function PACE.stolen_shape(c, s) return s.faction == "allied" and gifts(c, "pace") or nil end
function REACH.stolen_shape(c, node) return node.faction == "allied" and gifts(c, "reach") or nil end

-- Against them, for the Guard. ------------------------------------------------------------------------------------------
local NET = { health = 0.45, reach = 60, seconds = 1, pays = 3, new = 3 }
W.condition("sample_wanted", K.carry({
  start = function(c) c.items, c.got = {}, 0 end,
  who = function(s) return s.faction == "allied" and not s.creature end,
  brought = function(c, it, s)
    if not K.at_home(s) then return false end
    local store = W.store("conditions")
    store.samples = store.samples or {}
    local fresh = not store.samples[it.unit]
    store.samples[it.unit], c.got = true, c.got + 1
    W.missions.count("samples", c.got)
    W.cards.gain("allied", NET.pays + (fresh and NET.new or 0), s.x, s.y)
    K.tell(fresh and "A live one, and a kind she hasn't got yet" or "The Ordo Xenos has its live Tyranid")
    return true
  end,
  -- One that is badly hurt can be tied up by whoever stands next to it for a moment.
  tick = function(c, dt)
    for _, m in ipairs({ unpack(A.all("axis")) }) do
      if creature(m) and not A.unit(m).monster and m.health <= m.maxHealth * NET.health and m.creature.z < 20 then
        local by
        A.near(m.x, m.y, NET.reach, function(s) if not s.creature and s.pinned == 0 then by = s return true end end, "allied")
        m.wh.netted = by and (m.wh.netted or 0) + dt or nil
        if by and m.wh.netted >= NET.seconds then
          c.items[#c.items + 1] = { x = m.x, y = m.y, r = 24, unit = m.wh.unit }
          W.battle.off(m)
          floatyText(by, "Got it!")
        end
      end
    end
  end,
  draw = function(it, x, y)
    g.setColor(0.35, 0.2, 0.28)
    g.ellipse("fill", x, y, 17, 10)
    g.setColor(0.85, 0.8, 0.6)
    g.setLineWidth(2)
    for i = -1, 1 do g.line(x + i * 9, y - 9, x + i * 9 + 3, y + 9) end
  end,
  ground = K.home_mark("Bring it here alive"),
}))

local LISTEN = 2.5                     -- morale a second
local function operator()
  for _, s in ipairs(A.all("allied")) do if s.wh.unit == "vox_operator" then return s end end
end
W.condition("synaptic_static", {
  every = 0.5,
  plan = function(forces)
    for _, e in ipairs(forces.allied) do if e.unit == "vox_operator" or K.has(e.with, "vox_operator") then return end end
    table.insert(forces.allied, { unit = "cadian", n = 6, leader = "sergeant", with = { "vox_operator" } })
  end,
  tick = function(c, dt)
    local s = c.listens and operator()
    if not s then c.listens = nil return end
    s.morale = max(0, s.morale - LISTEN * dt)
    if s.morale <= 5 then
      c.listens = nil
      K.tell("He can't listen to it any longer")
      return
    end
    K.show_all("allied", nodes("axis"), 1.5)
  end,
  sky = function(c)
    local s = c.listens and operator()
    if not s then return end
    g.setLineWidth(2)
    for i = 0, 2 do
      local k = (W.now() * 0.8 + i / 3) % 1
      g.setColor(0.8, 0.6, 1, 1 - k)
      g.circle("line", s.x, s.y, 10 + 40 * k)
    end
  end,
})
K.button("synaptic_static", {
  label = "LISTEN / STOP", text = "Your vox operator listens in on the swarm. You see its synapse creatures, and he loses morale until you press this again.", times = 1e9,
  run = function(c)
    if not operator() then return K.tell("You have no vox operator left") end
    c.listens = not c.listens or nil
  end,
})
