-- The Tyranids: broods and the nodes they hear as groups, their traits and skills, eating the dead, the Shadow in the Warp.
-- Who hears which node is known in one place, `creature.node` of synapse.lua. The groups here follow it.
-- What a creature is made of and how it fights stands in factions/tyranids.lua, under `units`. The reinforcements are in
-- swarm_units.lua, the later monsters and the tunnels in swarm_monsters.lua, hive fleets and commanders in swarm_fleets.lua.
local W = MnB40k
local A, G = W.army, W.groups
local S = {}
if not Creatures then return S end          -- an army of creatures needs Modular Creatures, and core.lua says so
local MOD, OWNER = "mud_and_blood_40000", W.id("swarm")
local PACK = W.armies.tyranids
local abs, atan2, cos, max, min, pi, sin, sqrt = math.abs, math.atan2, math.cos, math.max, math.min, math.pi, math.sin, math.sqrt

-- The numbers. Distances are pixels, times seconds. -------------------------------------------------------------------
local NEUROGAUNT = { more = 150, most = 3 }          -- what each adds to its node's reach, and how many count
local LEASH = { node = 200, monster = 460, hunter = 420 }      -- how far from its post it goes for a foe, if its gun doesn't reach further
local ATTACK = { near = 340, leash = 380 }           -- from where on one that was sent at somebody goes for him by itself
local HIDE = 260                                     -- how far feral shooters look for cover
local MEAL = {
  parts = 3, whole = 150, monster = 4,               -- small bodies in one Biomass, the health of one that is worth a whole one, a monster
  look = 550,                                        -- how far from their node Rippers go to eat
}
local SKILL = {
  mark = { lasts = 10, more = 30 },                  -- how much more they want him than anybody else
  adrenal_surge = { lasts = 10, faster = 1.4 },
  sunder = { lasts = 15, grades = 2 },
  alpha = { lasts = 8, radius = 300 },
  barrier = { lasts = 12, holds = 40 },
  pheromone = { lasts = 15, far = 1200 },
}
local CLOUD = { radius = 115 }                       -- a Venomthrope's
local LICTOR = { still = 1.5, radius = 220, fright = 25 }      -- seconds until nobody sees it; its victim's friends
local SHOCK = 220                                    -- how near to a dying Tervigon a Termagant dies too
local WIRE = 45                                      -- how far ahead a Hormagaunt sees the wire it jumps
local BIRTH = 1                                      -- Biomass for three Termagants
local SHADOW = { hush = 3, pins = 6, times = 1, foes = 10, near = 600 }    -- foes and near: when the machine uses it

-- Small things. -------------------------------------------------------------------------------------------------------
local function apart(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function ours(s) return s.wh and s.wh.army == "tyranids" and s.creature ~= nil end
--- What this file remembers of a creature, or of somebody it did something to. Saved with him.
local function own(s)
  s.wh.swarm = s.wh.swarm or {}
  return s.wh.swarm
end
local function on(till) return till ~= nil and till > W.now() end
local function state()
  local st = W.state.swarm
  if not st then
    st = { shadows = {}, open = {}, eaten = { allied = 0, axis = 0 } }
    W.state.swarm = st
  end
  return st
end
local function has_swarm()
  local allied, axis = W.side("allied"), W.side("axis")
  return allied and (allied.army == "tyranids" or axis.army == "tyranids" or W.state.third == "tyranids")
end
local function node_of(s)
  local node = s.creature.node and A.by_id(s.creature.node)
  return node and A.fit(node) and ours(node) and node or nil
end
-- Whether it goes where its node goes, or decides for itself, in place of being sent.
local function follows(s) return A.unit(s).follows == true or s.creature.node ~= nil end

--- Those who hear a node now.
function S.brood(node)
  local out = {}
  for _, s in ipairs(A.all(node.faction)) do if ours(s) and s.creature.node == node.id then out[#out + 1] = s end end
  return out
end
-- synapse.lua knows how far each kind of node is heard, and asks here what else there is.
local bare = false
local function plain_reach(node)
  bare = true
  local n = W.synapse.reach(node)
  bare = false
  return n
end
--- What this battle does to how far nodes are heard: fn(node) gives a number of times, or nil.
S.reaches = {}
--- How far a node is heard, with the Neurogaunts near it.
function S.reach(node)
  local base, n = plain_reach(node) * (A.rule(node).reach or 1), 0
  A.near(node.x, node.y, base, function(s)
    if ours(s) and s.wh.unit == "neurogaunt" and s.creature.node == node.id then n = n + 1 end
    return n == NEUROGAUNT.most
  end, node.faction)
  base = base + n * NEUROGAUNT.more
  for _, fn in ipairs(S.reaches) do base = base * (fn(node) or 1) end
  return base
end
local further = setmetatable({}, { __mode = "k" })     -- by node, for a second: every creature asks about every node
local function heard_further(node)
  if bare or not ours(node) then return 0 end
  local known, now = further[node], W.now()
  if not known or now < known.at or now - known.at >= 1 then
    known = { at = now, n = S.reach(node) - plain_reach(node) }
    further[node] = known
  end
  return known.n
end
W.on("ready", function() W.synapse.further = heard_further end, OWNER)       -- synapse.lua is read later

-- A creature as the design has it. ------------------------------------------------------------------------------------
local function tune(unit)
  local more = unit.creature or {}
  local keys = {
    body = { health = unit.hp, speed = unit.speed, skill = unit.cbt, morale = unit.morale },
    brain = { roam = not unit.follows and 0 or nil }, weapons = more.weapons, moves = more.moves,       -- whoever is sent somewhere stays there
  }
  for k, v in pairs(more.brain or {}) do if k ~= "roam" or unit.follows then keys.brain[k] = v end end
  for k, v in pairs(more.body or {}) do keys.body[k] = v end
  Creatures.tune(W.id(unit.id), keys, OWNER)
end
for _, unit in pairs(W.units) do if unit.army == "tyranids" then tune(unit) end end
for id, vehicle in pairs(W.data("vehicles")) do if vehicle.army == "tyranids" then tune(W.units[id]) end end
-- What a Biovore throws is nobody's to buy, but it stands on the field like the rest.
getmetatable(W.units).__index.spore_mine = {
  id = "spore_mine", army = "tyranids", name = "Spore mine", class = "wh_spore_mine", cost = 0, hp = 30, armour = 0, weapon = "spore_mine", scale = 1, traits = {},
}
-- An animal of the Tyranids' story, which fights for itself. It goes from one hole in the ice to another, so it digs far, and only when it's told to.
getmetatable(W.units).__index.ice_leviathan = {
  id = "ice_leviathan", army = "tyranids", name = "Ice leviathan", monster = true, cost = 0, hp = 700, armour = 2, weapon = "teeth", scale = 1, traits = {},
}
Creatures.tune(W.id("ice_leviathan"), { body = { armour = 0 }, moves = { burrow = { use = { range = { 0, 3000 } } }, tunnel = { far = 3000, act = 25, faster = 2 } } }, OWNER)
W.weapons["hive_tyrant/strike"] = W.weapons.boneswords
W.weapons["zoanthrope/warp_lance"] = { id = "warp_lance", penetration = 3 }

-- Moves that are skills, by the skill's id. In a battle of ours nobody does them unasked.
local MOVE = {
  parry_stance = "parry_stance", sunder = "sunder", dive = "dive", psychic_scream = "psychic_scream", will_of_the_hive = "will_of_the_hive",
  onslaught = "onslaught", warp_lance = "warp_lance", thicken = "thicken", rush = "rush", ambush_from_hiding = "ambush", tunnel = "burrow",
  drag_down = "drag_down", pounce = "pounce", shieldwall = "shieldwall", dig_in = "dig_in", dominate = "dominate", call = "call", relay = "relay",
  pulse = "pulse", stare = "stare", spore_mines_that_drift_at_people = "spore_mines", seed_a_lane = "seed_a_lane", birth = "birth",
}
local ASKED = {}
for _, move in pairs(MOVE) do ASKED[move] = true end
ASKED.spore_mines = nil                    -- a Biovore has no other weapon
Creatures.rule(MOD .. ":*", { move = function(s, id)
  if not s.wh then return end
  if ASKED[id] and A.unit(s).unasked ~= id or id == "feed" and s.creature.feral and s.wh.unit ~= "ripper_swarm" then return false end
end }, OWNER)

local BROODS = {}
for id, unit in pairs(W.units) do if unit.army == "tyranids" and unit.follows then BROODS[#BROODS + 1] = W.id(id) end end
-- The rule that was made last is asked first, and synapse.lua has one too.
W.on("ready", function()
  Creatures.rule(BROODS, { target = function(s, foe, score)
    local node = s.wh and s.creature.node and A.by_id(s.creature.node)
    if not (node and node.creature) then return end
    local mark = node.wh and node.wh.swarm and node.wh.swarm.mark
    local meant = mark and on(mark.till) and mark.id or s.wh.unit == "termagant" and node.creature.foe
    if meant == foe.id then return score * SKILL.mark.more end
  end }, OWNER)
end, OWNER)

-- Doing something. ----------------------------------------------------------------------------------------------------
-- A creature in the middle of a blow ends it first, so what it is told waits for that, two seconds at most.
local waiting = {}
local function begin(s, w)
  if Creatures.busy(s) and not Creatures.stop(s) then return false end
  return Creatures.act(s, w.move, w.x, w.y, w.target, w.go and { go = true } or nil)
end
local function act(s, move, x, y, target, go)
  local w = { move = move, x = x, y = y, target = target, go = go, till = W.now() + 2 }
  if not begin(s, w) then waiting[s] = w end
  return true
end
W.every(0.1, function()
  for s, w in pairs(waiting) do
    if not (A.fit(s) and on(w.till)) or begin(s, w) then waiting[s] = nil end
  end
end, OWNER)

--- What makes a creature faster for a while: fn(s, own) gives a number of times, or nil.
S.paces = { function(_, o) return on(o.surge) and SKILL.adrenal_surge.faster end }
local function pace(s)
  local o, times = own(s), 1
  for _, fn in ipairs(S.paces) do times = times * (fn(s, o) or 1) end
  if times == (o.pace or 1) then return end
  local slowed = s.creatureMark and s.creatureMark.slow or 0       -- Modular Creatures gives that back later
  s.speed, o.pace = max(0, (s.speed + slowed) / (o.pace or 1) * times - slowed), times
end

-- Groups. -------------------------------------------------------------------------------------------------------------
local function leash_of(s)
  local unit = A.unit(s)
  local gun = Creatures.kind(Creatures.of(s)).weapons
  return max(unit.monster and LEASH.monster or unit.node and LEASH.node or LEASH.hunter, gun and gun[1].gun and gun[1].range or 0)
end
local function send(s, x, y)
  own(s).post, own(s).via = { x = x, y = y }, nil
  if S.through(s, x, y) then return end
  Creatures.post(s, x, y, leash_of(s))
  QM.AI.move(s, x, y, true)
end
local function stay(s)
  own(s).post, own(s).via = { x = s.x, y = s.y }, nil
  QM.AI.clear(s)
  Creatures.post(s, s.x, s.y, leash_of(s))
end
--- Whether a creature doesn't do what its group is told, for the other files to add to.
function S.held() return false end
--- What a new order ends.
function S.told() end
-- Those of a group who are sent. The rest goes along with a node.
local function sent(men)
  local out = {}
  for _, s in ipairs(men) do if not follows(s) and not S.held(s) then out[#out + 1] = s end end
  return out
end
local function range_of(s)
  local kind = Creatures.kind(Creatures.of(s))
  return kind.brain.range > 0 and kind.brain.range or ATTACK.near
end

-- At somebody: near enough, and then each goes for him by itself.
local function attack(g, men)
  local e = A.by_id(g.order.attack)
  if not e then for _, v in ipairs(player.deployedVehicles) do if v.id == g.order.attack then e = v end end end
  if not e or e.dead ~= 0 or e.health <= 0 or e.x > 9999 and e.y > 9999 then
    g.order.attack, g.order.kind = nil, "move"
    for _, s in ipairs(men) do stay(s) end
    return
  end
  for _, s in ipairs(men) do
    local d, near, o = apart(s, e), range_of(s), QM.AI.order(s)
    if d > near * 1.1 then
      if not (o and o.move) or (o.move.x - e.x) ^ 2 + (o.move.y - e.y) ^ 2 > (near + 100) ^ 2 then
        local k = 1 - near * 0.85 / d
        send(s, s.x + (e.x - s.x) * k, s.y + (e.y - s.y) * k)
      end
    elseif not (o and o.target == e) or o.move then
      QM.AI.clear(s)
      QM.AI.target(s, e)
      own(s).post = nil
      Creatures.post(s, e, ATTACK.leash)
    end
  end
end

W.control("brood", {
  order = function(g, o)
    local men = sent(G.men(g))
    if #men == 0 then return false end
    for _, s in ipairs(men) do S.told(s) end
    if o.attack then return attack(g, men) end
    local spots, angle = G.places(g, { x = o.x, y = o.y, angle = o.angle, line = o.line, shape = "loose" }, men)
    o.angle = math.deg(angle) % 360
    for i, s in ipairs(men) do send(s, spots[i].x, spots[i].y) end
  end,
  stop = function(g)
    g.order = nil
    for _, s in ipairs(sent(G.men(g))) do stay(s) end
  end,
  tick = function(g, _, men) if g.order and g.order.attack then attack(g, sent(men)) end end,
  -- Another node, or another hunter. Broods don't lead themselves: they are gone from the group in a moment.
  leader_dead = function(_, men) return sent(men)[1] end,
  obeys = function() return false end,
  joins = function() return false end,
  count_text = function(g)
    local s = g.leader and A.by_id(g.leader)
    if s and ours(s) and s.creature.order then return "Moving" end
  end,
})

-- A brood joins the node it came with, whichever stands nearest.
local function lead(g, s)
  s.wh.level = max(s.wh.level, 3)          -- whoever leads knows all its skills
  if not A.unit(s).node then return end
  for _, m in ipairs(G.men(g)) do
    if m ~= s and A.unit(m).follows and not m.creature.node then m.creature.node, m.creature.deaf = s.id, 0 end
  end
end
W.on("group_new", function(g)
  local s = A.by_id(g.leader)
  if not (s and ours(s)) then return end
  g.kind = "brood"
  for _, m in ipairs(G.men(g)) do m.creature.h = m.rotation + pi / 2 end
  lead(g, s)
  for _, m in ipairs(sent(G.men(g))) do if not own(m).post then stay(m) end end
end, OWNER)
W.on("group_leader", function(g, _, s) if ours(s) then lead(g, s) end end, OWNER)

-- Hearing, once a second. ---------------------------------------------------------------------------------------------
-- Feral ones that shoot take the nearest cover and stay in it.
local SHOOTERS = { termagant = true, gargoyle = true, barbgaunt = true }
local function cower(s)
  local best, x, y = HIDE, s.x, s.y
  for _, g in ipairs(player.groundType) do
    if (g.cover or 0) > 0 then
      local gx, gy = g.x, g.y
      if (g.radius or 0) == 0 then gx, gy = g.x + (g.width or 0) / 2, g.y + (g.length or 0) / 2 end
      local d = sqrt((gx - s.x) ^ 2 + (gy - s.y) ^ 2)
      if d < best then best, x, y = d, gx, gy end
    end
  end
  Creatures.post(s, x, y, HIDE)
  if best < HIDE then QM.AI.move(s, x, y, true) else QM.AI.hold(s) end
end
Creatures.on("arrived", function(s) if s.wh and s.creature.feral and SHOOTERS[s.wh.unit] then QM.AI.hold(s) end end, OWNER)

local function obey(s, node)
  local o = own(s)
  local g = G.of(s)
  if node then
    -- Whoever is eating when the node goes on leaves the rest of it.
    if Creatures.busy(s) == "feed" and apart(s, node) > 0.6 * S.reach(node) then Creatures.stop(s) end
    if o.feral then
      o.feral = nil
      QM.AI.clear(s)
    end
    local home = G.of(node)
    if home and g ~= home then G.join(home, s) end
  elseif s.creature.feral and not o.feral then
    o.feral = true
    if g then G.leave(s) end
    if SHOOTERS[s.wh.unit] then cower(s) end
  end
  if (node ~= nil) ~= (o.calm == true) then
    o.calm = node ~= nil or nil
    if node then QM.Buffs.give(s, W.id("synapse")) else QM.Buffs.remove(s, W.id("synapse")) end
  end
end

-- Eating. -------------------------------------------------------------------------------------------------------------
-- What a body is worth, in Biomass. Who a man was is told by the look he lies there in.
local function worth(corpse)
  local look = corpse.look
  local id = corpse.of and corpse.of:match("^" .. MOD .. ":(.+)$") or look and look:match("^wh:units/[^/]+/([^/*]+)")
  local unit = id and W.units[id]
  corpse.unit = id
  if not unit then return 1 / MEAL.parts end
  if unit.monster then return MEAL.monster end
  local kind = corpse.of ~= "man" and Creatures.kind(corpse.of)
  local bodies = kind and kind.bodies and kind.bodies.count or 1
  return ((unit.hp or math.huge) > MEAL.whole and 1 or 1 / MEAL.parts) / bodies         -- a mount has no health in the lists
end
--- What a body is worth to whoever eats it, times this: fn(s, unit id of the body or nil) gives a number, or nil.
S.meals = {}
Creatures.on("fed", function(s, _, body)
  if not (body and s.wh and ours(s) and W.side("allied")) then return end
  body.worth = worth(body)
  for _, fn in ipairs(S.meals) do body.worth = body.worth * (fn(s, body.unit) or 1) end
  local st = state()
  st.eaten[s.faction] = st.eaten[s.faction] + body.worth
  if W.cards then W.cards.gain(s.faction, body.worth, body.x, body.y) end
  W.emit("eaten", s, body)
end, OWNER)

-- Rippers that hear a node go to the dead round it, each to another one, and leave the living alone meanwhile.
local function graze(rippers)
  local all = Creatures.corpses(player.endLine / 2, QM.Camera.height() / 2, player.endLine + 2000)
  for _, s in ipairs(rippers) do
    local node, o = node_of(s), own(s)
    if node and Creatures.busy(s) ~= "feed" then
      local best, least
      for i, body in ipairs(all) do
        local d = apart(s, body)
        if (not best or d < least) and apart(node, body) <= max(MEAL.look, S.reach(node)) then best, least = i, d end
      end
      if best then
        local body = table.remove(all, best)
        o.meal = true
        Creatures.post(s, body.x, body.y, 40)
      elseif o.meal then
        o.meal = nil
        Creatures.post(s)
      end
    end
  end
end

-- What lasts for a while. ---------------------------------------------------------------------------------------------
--- Opens somebody's armour, or a vehicle's: some grades less of it for a while.
function S.sunder(v)
  if type(v.wh) ~= "table" or type(v.wh.armour) ~= "number" then return end
  local o = own(v)
  if not o.sundered then
    o.grades = min(SKILL.sunder.grades, v.wh.armour)
    v.wh.armour = v.wh.armour - o.grades
    local open = state().open
    open[#open + 1] = v.id
  end
  o.sundered = W.now() + SKILL.sunder.lasts
end
local function find(id)
  local v = A.by_id(id)
  if v then return v end
  for _, one in ipairs(player.deployedVehicles) do if one.id == id then return one end end
end
local function close_wounds()
  local open = state().open
  for i = #open, 1, -1 do
    local v = find(open[i])
    local o = v and v.wh and v.wh.swarm
    if not (o and on(o.sundered)) then
      if o and o.sundered then v.wh.armour, o.sundered, o.grades = v.wh.armour + o.grades, nil, nil end
      table.remove(open, i)
    end
  end
end

-- What the game or another rule hands out is nothing for a creature.
local HANDED = { "radio", "medicBag", "supplyBox", "toolBox", "smoke", "frags", "flare", "redFlare", "alarmKit", "map", "loot" }
local function strip(s) for _, item in ipairs(HANDED) do if type(s[item]) == "number" and s[item] > 0 then s[item] = 0 end end end

W.every(1, function()
  if not has_swarm() then return end
  local broods, rippers = {}, {}
  for _, side in ipairs({ "allied", "axis" }) do
    if W.side(side).army == "tyranids" or W.state.third == "tyranids" then
      for _, s in ipairs(A.all(side)) do
        if ours(s) then
          strip(s)
          local unit = A.unit(s)
          if unit.follows or s.creature.node or own(s).feral then broods[#broods + 1] = s end
          if s.wh.unit == "ripper_swarm" then rippers[#rippers + 1] = s end
          local o = own(s)
          pace(s)
          -- Until it finds somebody.
          if o.trail and (s.creature.foe or not on(o.trail)) then o.trail, s.creature.hidden = nil, nil end
        end
      end
    end
  end
  for _, s in ipairs(broods) do
    local more, o = A.rule(s).dazed, own(s)
    if not s.creature.dazed then o.dazed = nil
    elseif more and not o.dazed then
      o.dazed, s.creature.dazed = true, s.creature.dazed + more
      Creatures.freeze(s, s.creature.dazed)
    end
    obey(s, node_of(s))
  end
  if rippers[1] then graze(rippers) end
  close_wounds()
end, OWNER)

-- Traits. -------------------------------------------------------------------------------------------------------------
-- synapse.lua has the nodes, and the rule above a Termagant's target. What needs no word here is in the creature: a
-- Gargoyle flies, a Zoanthrope has its field, a Barbgaunt's hooks and a Genestealer's claws are their weapon's.

-- Over the wire in its way.
W.trait("hormagaunt", { every = 0.4, tick = function(s)
  if s.moving ~= 1 or Creatures.busy(s) then return end
  local c, sa = cos(s.creature.h), sin(s.creature.h)
  for _, g in ipairs(player.groundType) do
    if g.name == "wire" and g.width and abs(g.x - s.x) < 1000 then
      for ahead = WIRE, WIRE / 3, -WIRE / 3 do
        local x, y = s.x + c * ahead, s.y + sa * ahead
        if x > g.x and x < g.x + g.width and y > g.y and y < g.y + g.length then
          Creatures.act(s, "leap", s.x + c * 120, s.y + sa * 120)
          return
        end
      end
    end
  end
end })

-- Hides its own and poisons the others.
W.trait("venomthrope", { every = 1, tick = function(s)
  A.near(s.x, s.y, CLOUD.radius, function(m)
    if m.faction == s.faction then
      if ours(m) then QM.Buffs.give(m, W.id("cloud")) end
    elseif not m.creature then QM.Buffs.give(m, W.id("poison")) end
  end)
end })

--- Takes nerve from somebody, on either side.
local function frighten(v, n)
  v.morale = max(0, v.morale - n)
  if v.faction == "axis" then v.momentum = (v.momentum or 0) - n end
end
--- Whether it stays hidden while it walks. Mirror Skin does that, campaign_battle/adaptations.lua.
function S.walks_unseen() return false end
-- Nobody sees it while it stands still. where: only there.
local function hide(s, dt, where)
  local o = own(s)
  local still = (s.moving ~= 1 or S.walks_unseen(s)) and not Creatures.busy(s) and where ~= false
  o.still = still and (o.still or 0) + dt or nil
  s.creature.hidden = still and o.still >= LICTOR.still or nil
end
W.trait("lictor", {
  every = 0.5, tick = function(s, dt) hide(s, dt) end,
  on_kill = function(_, victim)
    A.near(victim.x, victim.y, LICTOR.radius, function(m) if not m.creature then frighten(m, LICTOR.fright) end end, victim.faction)
  end,
})

W.trait("tervigon", { on_dead = function(s)
  for _, m in ipairs(S.brood(s)) do
    if m.wh.unit == "termagant" and apart(m, s) <= SHOCK then QM.Damage.kill(m, { kind = "shock", sure = true }) end
  end
end })

-- CUSTOM: a Termagant's devourer. A gun of its own fires in the bursts of its kind's, three at a time, and a devourer fires a
-- stream, so one that hits counts for several. Modular Creatures checked: its request 24, a burst that comes with the gun.
-- It also looks for the gun among the game's own and not among those of mods, so this one is put there.
-- Both are done there now: gun = { gun = "wh_devourer", burst = 8, range = 200, rounds = 40 } in dress and spawn, and guns of
-- mods are found. So STREAM, the line below it and the one in the handler can go.
local STREAM = 2.7
W.on("ready", function() Weapons.definitions.wh_devourer = Weapons.definitions.wh_devourer or QM.Weapons.get("wh_devourer") end, OWNER)
-- Two skills that change a wound: a creature that strikes twice does it twice over, and a barrier takes what it can hold.
QM.Damage.on(function(s, amount, source)
  local by = source.by
  if source.weapon == "wh_devourer" and source.kind == "shot" and by and by.creature then amount = amount * STREAM end
  if source.kind == "melee" and by and by.wh and by.wh.swarm and on(by.wh.swarm.alpha) then amount = amount * 2 end
  local b = s.wh and s.wh.swarm and s.wh.swarm.barrier
  if b and on(b.till) and b.left > 0 and source.kind ~= "shock" then
    local taken = min(b.left, amount)
    b.left, amount = b.left - taken, amount - taken
  end
  return amount
end, OWNER)

-- Skills. -------------------------------------------------------------------------------------------------------------
-- What the machine asks before it uses one: enemies it sees near a place, and the best of them.
local function seen(view, at, reach, better)
  local n, best, most = 0, nil, nil
  for _, foe in ipairs(at and view.seen or {}) do
    local d = apart(foe, at)
    if d <= reach then
      n = n + 1
      local score = better and better(foe, d) or -d
      if score and (not most or score > most) then best, most = foe, score end
    end
  end
  return n, best, most
end
local function leader(g) return A.by_id(g.leader) end
local function crowd(view, at, reach, wide)
  local _, best, n = seen(view, at, reach, function(foe)
    local k = 0
    A.near(foe.x, foe.y, wide, function() k = k + 1 end, foe.faction)
    return k
  end)
  return n or 0, best
end
local function gesture(s) act(s, "gesture") end
local function anybody(s) return S.brood(s)[1] ~= nil end

W.skill("mark", {
  aim = "enemy", range = 600, cooldown = 25, can = anybody,
  run = function(s, _, _, target)
    if not target then return false end
    own(s).mark = { id = target.id, till = W.now() + SKILL.mark.lasts }
    s.creature.foe = target.id
    gesture(s)
  end,
  want = function(g, view)
    local s = leader(g)
    local n, foe = seen(view, s, 450, function(e) return e.health end)
    if n >= 2 and #S.brood(s) >= 4 then return 0.5, foe.x, foe.y, foe end
  end,
})
W.skill("adrenal_surge", {
  aim = "none", cooldown = 40, can = anybody,
  run = function(s)
    for _, m in ipairs(S.brood(s)) do
      own(m).surge = W.now() + SKILL.adrenal_surge.lasts
      pace(m)
    end
    gesture(s)
  end,
  want = function(g, view)
    local s = leader(g)
    if #S.brood(s) >= 5 and seen(view, s, 600) >= 3 and seen(view, s, 150) == 0 then return 0.6 end
  end,
})
W.skill("parry_stance", {
  aim = "none", cooldown = 14, use = "all",
  run = function(s) return act(s, MOVE.parry_stance) end,
  want = function(g, view) if seen(view, leader(g), 60) >= 2 then return 0.5 end end,
})
W.skill("sunder", {
  aim = "enemy", range = 160, cooldown = 20,
  can = function(_, _, _, target) return target ~= nil and target.wh ~= nil and type(target.wh.armour) == "number" and target.wh.armour > 0 end,
  run = function(s, x, y, target) return act(s, MOVE.sunder, x, y, target, true) end,
  want = function(g, view)
    local _, foe, grade = seen(view, leader(g), 150, function(e) return e.wh and type(e.wh.armour) == "number" and e.wh.armour > 0 and e.wh.armour end)
    if foe then return 0.3 + grade / 5, foe.x, foe.y, foe end
  end,
})
Creatures.on("move_contact", function(_, move, victims)
  if move == "sunder" then for _, v in ipairs(victims) do if v.wh then S.sunder(v) end end end
end, OWNER)

-- From the ground it takes off first. The dive follows when it is up.
W.skill("dive", {
  aim = "ground", range = 500, cooldown = 25,
  run = function(s, x, y)
    if s.creature.z >= 60 then return act(s, MOVE.dive, x, y) end
    own(s).dive = { x = x, y = y }
    return act(s, "take_off")
  end,
  want = function(g, view)
    local n, foe = crowd(view, leader(g), 480, 60)
    if n >= 3 then return n / 6, foe.x, foe.y end
  end,
})
Creatures.on("move_end", function(s, move)
  local dive = move == "take_off" and s.wh and s.wh.swarm and s.wh.swarm.dive
  if dive then
    s.wh.swarm.dive = nil
    act(s, MOVE.dive, dive.x, dive.y)
  end
end, OWNER)
W.skill("alpha", {
  aim = "none", cooldown = 40,
  run = function(s)
    A.near(s.x, s.y, SKILL.alpha.radius, function(m) if ours(m) and A.unit(m).cbt == 0 then own(m).alpha = W.now() + SKILL.alpha.lasts end end, s.faction)
    gesture(s)
  end,
  want = function(g, view)
    local s = leader(g)
    if seen(view, s, 250) < 3 then return end
    local n = 0
    A.near(s.x, s.y, SKILL.alpha.radius, function(m) if ours(m) and A.unit(m).cbt == 0 then n = n + 1 end end, s.faction)
    if n >= 4 then return n / 10 end
  end,
})

W.skill("psychic_scream", {
  aim = "none", cooldown = 40,
  run = function(s) return act(s, MOVE.psychic_scream) end,
  want = function(g, view)
    local n = seen(view, leader(g), 230)
    if n >= 3 then return n / 6 end
  end,
})
W.skill("will_of_the_hive", {
  aim = "none", cooldown = 45,
  can = function(s) return W.synapse.will(s, true) end,
  run = function(s) return act(s, MOVE.will_of_the_hive) end,
  want = function(g)
    local n = 0
    for _, m in ipairs(A.all(g.side)) do if ours(m) and m.creature.feral then n = n + 1 end end
    if n >= 4 then return n / 10 end
  end,
})
W.skill("onslaught", {
  aim = "none", cooldown = 40,
  can = function(s) return W.synapse.onslaught(s, true) end,
  run = function(s) return act(s, MOVE.onslaught) end,
  want = function(g, view)
    local s = leader(g)
    local n = seen(view, s, 650)
    if n >= 4 and seen(view, s, 120) == 0 then return n / 10 end
  end,
})

W.skill("warp_lance", {
  aim = "enemy", range = 430, cooldown = 25,
  run = function(s, x, y, target)
    if not target then return false end
    return act(s, MOVE.warp_lance, x, y, target)
  end,
  want = function(g, view)
    local _, foe, grade = seen(view, leader(g), 420, function(e) return not e.weapon and 3 or e.wh and type(e.wh.armour) == "number" and e.wh.armour >= 2 and e.wh.armour end)
    if foe then return 0.4 + grade / 5, foe.x, foe.y, foe end
  end,
})
W.skill("barrier_over_its_brood", {
  aim = "none", cooldown = 45, can = anybody,
  run = function(s)
    local b = SKILL.barrier
    for _, m in ipairs(S.brood(s)) do own(m).barrier = { till = W.now() + b.lasts, left = b.holds } end
    own(s).barrier = { till = W.now() + b.lasts, left = b.holds }
    gesture(s)
  end,
  want = function(g, view)
    local s = leader(g)
    local n = #S.brood(s)
    if n >= 4 and seen(view, s, 400) >= 3 then return min(0.8, n / 12) end
  end,
})
W.skill("thicken", {
  aim = "none", cooldown = 30,
  run = function(s) return act(s, MOVE.thicken) end,
  want = function(g, view)
    local s = leader(g)
    local n = 0
    A.near(s.x, s.y, 170, function() n = n + 1 end, g.side)
    if n >= 4 and seen(view, s, 500) >= 2 then return 0.5 end
  end,
})

W.skill("rush", {
  aim = "enemy", range = 500, cooldown = 15, use = "all",
  run = function(s, x, y, target)
    if not target then return false end
    s.creature.foe = target.id
    QM.AI.clear(s)
    QM.AI.target(s, target)
    own(s).post = nil
    Creatures.post(s, target, ATTACK.leash)
    return act(s, MOVE.rush, x, y, target)
  end,
  want = function(g, view)
    local s = leader(g)
    local _, foe = seen(view, s, 480, function(_, d) return d > 120 and -d end)
    if foe then return 0.5, foe.x, foe.y, foe end
  end,
})

-- It leaps at him, holds on, and carries him away from the others. Modular Creatures does the last two by itself.
W.skill("ambush_from_hiding", {
  aim = "enemy", range = 330, cooldown = 25,
  can = function(_, _, _, target) return target ~= nil and target.weapon ~= nil and not target.creature end,
  run = function(s, x, y, target) return act(s, MOVE.ambush_from_hiding, x, y, target) end,
  want = function(g, view)
    -- Whoever stands furthest from his friends.
    local _, foe, score = seen(view, leader(g), 320, function(e)
      if not e.weapon or e.creature then return false end
      local n = 0
      A.near(e.x, e.y, 90, function() n = n + 1 end, e.faction)
      return 1 / n
    end)
    if foe then return 0.3 + score / 2, foe.x, foe.y, foe end
  end,
})
-- The nearest node comes to where the Lictor is, and nobody sees its brood on the way.
local function followers(s)
  local best, least
  for _, m in ipairs(A.all(s.faction)) do
    if ours(m) and A.unit(m).node and G.of(m) then
      local d = apart(m, s)
      if d > 150 and d <= SKILL.pheromone.far and (not best or d < least) then best, least = m, d end
    end
  end
  return best and G.of(best), least
end
W.skill("pheromone_trail", {
  aim = "none", cooldown = 45,
  can = function(s) return followers(s) ~= nil end,
  run = function(s)
    local g = followers(s)
    for _, m in ipairs(G.men(g)) do own(m).trail, m.creature.hidden = W.now() + SKILL.pheromone.lasts, true end
    G.order(g, { x = s.x, y = s.y })
    gesture(s)
  end,
  want = function(g, view)
    local s = leader(g)
    local home, d = followers(s)
    if home and d > 400 and #home.members >= 5 and seen(view, s, 500) >= 1 then return 0.4 end
  end,
})

-- The move `burrow` takes it under, and there it goes on to where it was sent.
W.skill("tunnel", {
  aim = "ground", range = 500, cooldown = 25, use = "all",
  run = function(s, x, y)
    own(s).post = { x = x, y = y }
    Creatures.post(s, x, y, LEASH.hunter)
    QM.AI.clear(s)
    return act(s, MOVE.tunnel, x, y, nil, true)
  end,
  want = function(g, view)
    -- To the far side of whoever it goes for.
    local s = leader(g)
    local _, foe, d = seen(view, s, 440, function(_, far) return far > 200 and far end)
    if foe then return 0.6, foe.x + (foe.x - s.x) / d * 50, foe.y + (foe.y - s.y) / d * 50 end
  end,
})
W.skill("drag_down", {
  aim = "enemy", range = 200, cooldown = 20, level = 2,
  can = function(_, _, _, target) return target ~= nil and target.weapon ~= nil and not target.creature end,
  run = function(s, x, y, target) return act(s, MOVE.drag_down, x, y, target, true) end,
  want = function(g, view)
    local _, foe = seen(view, leader(g), 180, function(e, d) return e.weapon ~= nil and not e.creature and -d end)
    if foe then return 0.4, foe.x, foe.y, foe end
  end,
})

W.skill("spore_mines_that_drift_at_people", {
  aim = "ground", range = 450, cooldown = 12, use = "all",
  run = function(s, x, y) return act(s, MOVE.spore_mines_that_drift_at_people, x, y) end,
  want = function(g, view)
    local n, foe = crowd(view, leader(g), 440, 70)
    if n >= 2 then return n / 6, foe.x, foe.y end
  end,
})
W.skill("seed_a_lane", {
  aim = "ground", range = 450, cooldown = 40, level = 2,
  run = function(s, x, y) return act(s, MOVE.seed_a_lane, x, y) end,
  want = function(g, view)
    local n, foe = crowd(view, leader(g), 440, 160)
    if n >= 5 then return n / 9, foe.x, foe.y end
  end,
})

W.skill("birth", {
  aim = "none", cooldown = 10,
  can = function(s) return W.cards ~= nil and W.cards.has(s.faction) >= BIRTH end,
  run = function(s)
    W.cards.spend(s.faction, BIRTH)
    return act(s, MOVE.birth)
  end,
  want = function(g, view) if W.cards.has(g.side) >= BIRTH + 2 or seen(view, leader(g), 700) >= 1 then return 0.6 end end,
})

-- The Shadow in the Warp. ---------------------------------------------------------------------------------------------
local loud                                 -- how loud it was before the hush
local function hush(quiet)
  if quiet and not loud then
    loud = love.audio.getVolume()
    love.audio.setVolume(loud * 0.08)
  elseif not quiet and loud then
    love.audio.setVolume(loud)
    loud = nil
  end
end

--- How often a side can use it in this battle: a campaign can add to it.
function S.shadows(side) return SHADOW.times + W.campaign_battle.sum("shadow", side) end
--- Whether a side has it now: it hasn't been used, and a node lives.
function S.can_shadow(side)
  local mine = W.side(side)
  if not mine or mine.army ~= "tyranids" or (state().shadows[side] or 0) >= S.shadows(side) or state().shadow then return false end
  for _, s in ipairs(A.all(side)) do if ours(s) and A.unit(s).node then return true end end
  return false
end
--- Casts it: three seconds of quiet, then every enemy tests his morale. Until W.state.swarm.shadow_until the officers of the
--- other side say nothing.
function S.shadow(side)
  if not S.can_shadow(side) then return false end
  local st, now = state(), W.now()
  st.shadows[side] = (st.shadows[side] or 0) + 1
  st.shadow = { side = side, from = now, falls = now + SHADOW.hush }
  st.shadow_until = now + SHADOW.hush + SHADOW.pins
  hush(true)
  W.emit("shadow", side)
  return true
end
--- When the machine should: enough enemies near its nodes. view as in the director.
function S.want_shadow(side, view)
  if not S.can_shadow(side) then return nil end
  local n = 0
  for _, foe in ipairs(view.seen) do
    local close = false
    A.near(foe.x, foe.y, SHADOW.near, function(s) close = ours(s) and A.unit(s).node == true return close end, side)
    if close then n = n + 1 end
  end
  if n >= SHADOW.foes then return min(1, n / (2 * SHADOW.foes)) end
end

local chance = W.rng("swarm")
--- Everybody in the list tests his morale. Those who fail are pinned for so many seconds.
local function cow(list, seconds)
  local till = W.now() + seconds
  for _, s in ipairs(list) do
    -- Creatures have no nerve to lose, and a large mob keeps its own.
    if not s.creature and chance(100) > s.morale and chance(100) > QM.Buffs.total(s, "pin_resist") then
      s.state, s.stateTimer, s.actionTimer, s.aim, s.pinned = "pinned", seconds, seconds + 0.2, 0, 1
      s.targetx, s.targety = s.x, s.y
      own(s).cowed = till
      state().cowed = max(state().cowed or 0, till)
    end
  end
end
W.every(0.2, function()
  local st, now = W.state.swarm, W.now()
  local shadow = st and st.shadow
  if shadow and shadow.falls and now >= shadow.falls then
    shadow.falls = nil
    hush(false)
    cow(A.all(W.other(shadow.side)), SHADOW.pins)
  end
  if shadow and now >= st.shadow_until then st.shadow = nil end
  if not (st and st.cowed) then return end
  for _, s in ipairs(player.deployedTroops) do
    local o = s.wh and s.wh.swarm
    if not (o and o.cowed) then -- he keeps his head
    elseif not on(o.cowed) then
      o.cowed = nil
      if A.fit(s) then s.pinned, s.state, s.stateTimer, s.actionTimer = 0, "idle", 0, 0.3 end
    elseif A.fit(s) then
      -- The game lets a pinned man up sooner when nobody shoots at him.
      s.pinned, s.aim = 1, 0
      if s.state ~= "pinned" and s.state ~= "pinCover" then s.state = "pinned" end
      s.stateTimer, s.actionTimer = max(s.stateTimer, 0.4), max(s.actionTimer, 0.5)
    end
  end
  if now >= st.cowed then st.cowed = nil end
end, OWNER)
QM.Events.on("battle_end", function() hush(false) end, OWNER)

-- After a save everybody is told again where he was going. ------------------------------------------------------------
W.on("battle_start", function(fresh)
  waiting = {}
  hush(false)
  if fresh or not has_swarm() then return end
  W.after(0.5, function()
    for _, s in ipairs(player.deployedTroops) do
      local post = s.dead == 0 and ours(s) and s.wh.swarm and s.wh.swarm.post
      if post and apart(s, post) > 60 and not follows(s) then QM.AI.move(s, post.x, post.y, true) end
      if s.dead == 0 and ours(s) and s.creature.feral and SHOOTERS[s.wh.unit] then cower(s) end
    end
  end, OWNER)
end, OWNER)

-- How it looks. -------------------------------------------------------------------------------------------------------
local g_ = love.graphics
local VIOLET, GREEN, RED = { 0.72, 0.5, 1 }, { 0.62, 0.85, 0.25 }, { 1, 0.35, 0.25 }
local function arc(c, alpha, s, r, from, to)
  g_.setColor(c[1], c[2], c[3], alpha)
  g_.arc("line", "open", s.x, s.y, r, from, to)
end
local soft                                 -- a round spot that is thickest in the middle
local function puff(x, y, r)
  if not soft then
    local data = love.image.newImageData(64, 64)
    data:mapPixel(function(px, py) return 1, 1, 1, max(0, 1 - sqrt((px - 31.5) ^ 2 + (py - 31.5) ^ 2) / 32) end)
    soft = g_.newImage(data)
  end
  g_.draw(soft, x, y, 0, r / 32, r / 32, 32, 32)
end
--- More pictures: fn(s, own, r, now) for a creature in sight, r is about as far out as its body.
S.draws = {}
--- And fn(now) for what lies on the ground or is on somebody else.
S.grounds = {}
local function on_ground(x0, y0, x1, y1)
  if not has_swarm() then return end
  local now = W.now()
  for _, draw in ipairs(S.grounds) do draw(now) end
  g_.setLineWidth(1.5)
  -- A selected node: how far it is heard, and by whom.
  for _, g in ipairs(W.hands and W.hands.selected() or {}) do
    for _, node in ipairs(g.kind == "brood" and G.men(g) or {}) do
      if ours(node) and A.unit(node).node then
        g_.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.3 + 0.1 * sin(now * 3))
        g_.circle("line", node.x, node.y, S.reach(node))
        g_.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.25)
        for _, s in ipairs(S.brood(node)) do g_.line(node.x, node.y, s.x, s.y) end
      end
    end
  end
  -- What a creature is under.
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(W.side(side).army == "tyranids" and A.all(side) or {}) do
      local o = s.wh and s.wh.swarm
      if o and s.creature and s.x > x0 - 50 and s.x < x1 + 50 and s.y > y0 - 50 and s.y < y1 + 50 and (side == "allied" or s.flagged > 0) then
        local r = 16 * (Creatures.kind(Creatures.of(s)).body.r / 10 + 0.4)
        if side == "allied" and s.creature.feral then
          for i = 0, 3 do arc(RED, 0.55, s, r, i * pi / 2 + now, i * pi / 2 + now + 0.7) end
        end
        if o.barrier and on(o.barrier.till) and o.barrier.left > 0 then
          g_.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.12 + 0.2 * o.barrier.left / SKILL.barrier.holds)
          g_.circle("fill", s.x, s.y, r)
          arc(VIOLET, 0.6, s, r, 0, 2 * pi)
        end
        if (o.pace or 1) > 1 or on(o.alpha) then
          local c, a = on(o.alpha) and RED or GREEN, s.creature.h + pi
          for i = -1, 1 do
            g_.setColor(c[1], c[2], c[3], 0.6)
            g_.line(s.x + cos(a + i * 0.4) * r * 0.8, s.y + sin(a + i * 0.4) * r * 0.8, s.x + cos(a + i * 0.4) * r * 1.5, s.y + sin(a + i * 0.4) * r * 1.5)
          end
        end
        local mark = o.mark and on(o.mark.till) and A.by_id(o.mark.id)
        if mark and A.fit(mark) then
          for i = 0, 2 do arc(VIOLET, 0.9, mark, 20, i * 2 * pi / 3 - now * 2, i * 2 * pi / 3 - now * 2 + 1.2) end
        end
        for _, draw in ipairs(S.draws) do draw(s, o, r, now) end
        if s.wh.unit == "venomthrope" then
          for i = 1, 9 do
            local a, d = i * 2.4 + now * 0.15, CLOUD.radius * sqrt(i / 9) * 0.8
            g_.setColor(0.5, 0.62, 0.2, 0.32)
            puff(s.x + cos(a) * d, s.y + sin(a) * d, 60)
          end
        end
        -- The Exocrine's gun fills up before it fires.
        local move = s.wh.unit == "exocrine" and s.creature.move
        if move and move.id == "brace" and move.phase == "warn" then
          local x, y = Creatures.socket(s, "bore")
          local k = 1 - max(0, move.t) / max(0.1, move.len)
          g_.setBlendMode("add")
          for i = 1, 3 do
            g_.setColor(0.3, 0.8, 1, 0.6 * k)
            puff(x, y, 10 + 14 * i * k)
          end
          g_.setBlendMode("alpha")
        end
      end
    end
  end
  for _, id in ipairs(W.state.swarm and W.state.swarm.open or {}) do
    local v = find(id)
    if v and v.dead == 0 then for i = 0, 2 do arc(GREEN, 0.7, v, 17, i * 2.1, i * 2.1 + 0.9) end end
  end
  g_.setColor(1, 1, 1)
end

-- The hush darkens everything from the edges, and then it breaks over the enemy as a wave.
local function on_screen(w, h)
  local st = has_swarm() and W.state.swarm
  if not (st and st.shadow) then return end
  local t = W.now() - st.shadow.from
  local k = st.shadow.falls and min(1, t / 1.5) or max(0, 1 - (t - SHADOW.hush) / SHADOW.pins)
  g_.setColor(0.08, 0.02, 0.14, 0.5 * k)
  g_.rectangle("fill", 0, 0, w, h)
  local wave = t - SHADOW.hush
  if wave > 0 and wave < 1 then
    g_.setLineWidth(10 * (1 - wave) + 1)
    g_.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.7 * (1 - wave))
    g_.circle("line", w / 2, h / 2, 60 + wave * w * 0.7)
  end
  g_.setColor(1, 1, 1)
end

W.on("ready", function()
  QM.Camera.on_map(on_ground, OWNER)
  QM.Camera.on_screen(on_screen, OWNER)
  if not QM.Hud then return end
  QM.Hud.row(OWNER, { x = 10, y = 580, width = 300, align = "left", size = { 180, 30 }, gap = 6 })
  QM.Hud.button(W.id("shadow"), {
    row = OWNER, label = "Shadow in the Warp", name = "Shadow in the Warp", key = ",",
    text = "Once a battle. After three seconds of silence every enemy tests his morale. Those who fail are pinned for six seconds, and enemy officers can't give Orders.",
    shown_if = function() return W.side("allied") ~= nil and W.side("allied").army == "tyranids" and (state().shadows.allied or 0) < S.shadows("allied") end,
    enabled_if = function() return S.can_shadow("allied"), "You have no synapse creature left on the field." end,
    on_click = function() return S.shadow("allied") end,
  })
end, OWNER)

-- What the other files use of this one.
S.kit = {
  own = own, on = on, ours = ours, apart = apart, state = state, act = act, pace = pace, send = send, stay = stay, seen = seen, leader = leader,
  crowd = crowd, gesture = gesture, anybody = anybody, frighten = frighten, hide = hide, cow = cow, find = find, arc = arc, puff = puff,
  VIOLET = VIOLET, GREEN = GREEN, RED = RED, ATTACK = ATTACK, MOVE = MOVE,
}
W.swarm = S
for _, name in ipairs({ "units", "monsters", "fleets" }) do require(MOD .. "/swarm_" .. name) end

return S
