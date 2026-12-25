-- The Guard as an army: Orders and who hears them, who runs and who stops him, Command, and the ground its soldiers took.
-- What each unit can do beyond that is in guard_units.lua and guard_support.lua, the regiments and commanders in guard_regiments.lua.
local W = MnB40k
local A = W.army
local O = {}
W.guard = O
local OWNER = "guard"
local cos, sin, atan2, sqrt, min, max, pi = math.cos, math.sin, math.atan2, math.sqrt, math.min, math.max, math.pi

-- The numbers. How far Orders carry and how long they last is in data/orders.lua, what a buff does in qm/10_guard.toml. ------
local STEP = 0.2                       -- seconds between two looks at everybody
local SAID = W.data("orders")
local COVER = 0.7                      -- what is left of a wound under Take Cover!
local BAYONET = 1.5                    -- times what a blow does under Fix Bayonets!
local FROM = 150                       -- pixels they charge from under Fix Bayonets!
local LONGER = 10                      -- seconds more a Kasrkin keeps an Order
local RANKS = { gap = 1, range = 2, with = { wh_lasgun = true, wh_lascarbine = true, wh_hot_shot_lasgun = true } }   -- range: times the gun's
local COURAGE = {
  loss = 15, comrade = 4, near = 250,  -- morale it costs when somebody who gives Orders falls, or anybody else, and how near him
  runs = 6, far = 420, back = 25,      -- seconds and pixels he runs, and his morale after that
  least = 10,                          -- what those have who never run
  shot = 6, miss = 1, hit = 5,         -- the enemy's Guard: one point for so much damage, for a shot that missed him, and back for a hit of his
  again = 0.15,                        -- and what comes back in a second, up to 50
}
local EXECUTION = { near = 250, every = 60, gives = 30 }
local ZEAL = 1.25                      -- times what a blow does near a Priest: guard_support.lua says who is
local SLOW = 0.5                       -- how fast ground is taken back from Shock Troops

local chance = W.rng("guard")

-- Small things. ---------------------------------------------------------------------------------------------------------
--- What these files remember of a soldier. Saved with him.
local function own(s)
  s.wh.guard = s.wh.guard or {}
  return s.wh.guard
end
O.own = own
--- What they remember of a battle: { later, things, zones }.
local function state()
  W.state.guard = W.state.guard or { later = {}, things = {}, zones = {} }
  return W.state.guard
end
O.state = state
function O.guard(s) return s.wh ~= nil and s.wh.army == "guard" end
local function distance(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
O.distance = distance
function O.toward(side) return side == "allied" and 1 or -1 end          -- the way to the enemy
local function face(s, at) s.rotation = atan2(s.y - at.y, s.x - at.x) + pi / 2 end
O.face = face
local function seen(s) return s.faction == "allied" or s.flagged > 0 end
O.seen = seen
local function hear(name, at, volume)
  local loud = stepScale(at) * (volume or 0.8)
  if loud > 0 then W.sounds.play(name, loud) end
end
O.hear = hear
local function say(s, text) if seen(s) then floatyText(s, text) end end
O.say = say

--- Holds one of the buffs of qm/10_guard.toml, or lets go of it.
local function hold(s, name, on)
  local o = own(s)
  o.buffs = o.buffs or {}
  if (o.buffs[name] or false) == (on or false) then return end
  o.buffs[name] = on or nil
  if on then QM.Buffs.give(s, W.id(name)) else QM.Buffs.remove(s, W.id(name)) end
end
O.hold = hold

--- Gets him on his feet, and keeps him there until his buffs are counted again.
local function unpin(s)
  if s.pinned == 1 then s.pinned, s.state, s.stateTimer, s.actionTimer, s.aim = 0, "idle", 0, 0.3, 0 end
  s.pinResist = 100
end
O.unpin = unpin

--- A pose for some seconds, in which he does nothing else. step() ends it before the game would go on from it.
function O.pose(s, name, seconds)
  QM.AI.clear(s)
  s.state, s.stateTimer, s.actionTimer, s.aim, s.targetx, s.targety = name, seconds + 1, seconds + 0.2, 0, s.x, s.y
  A.busy(s, seconds)
  own(s).pose = { name = name, till = W.now() + seconds }
end

--- The nearest enemy he can know of, and how far off he is.
local function nearest(s, reach, better)
  local best, least
  A.near(s.x, s.y, reach, function(e, d)
    if (not least or d < least) and (e.faction == "allied" or e.flagged > 0 or d < 500) and (not better or better(e)) then best, least = e, d end
  end, W.other(s.faction))
  return best, least
end
O.nearest = nearest

--- Does O.later_do[what](job) so many seconds from now. Saved with the battle.
O.later_do = {}
function O.later(seconds, what, job)
  job.what, job.at = what, W.now() + seconds
  table.insert(state().later, job)
end

-- Hand to hand. ---------------------------------------------------------------------------------------------------------
--- He runs at the nearest enemy within reach and fights him with what he has in his hands, for so many seconds.
--- stays: without an enemy he does what he did before. fast: he runs, and nothing pins him.
function O.charge(s, seconds, reach, how)
  local o = own(s)
  o.charge = { till = W.now() + seconds, reach = reach, stays = how.stays, fast = how.fast, id = how.id }
  if how.fast then
    hold(s, "charging", true)
    unpin(s)
  end
end
local function end_charge(s, o)
  local c = o.charge
  o.charge = nil
  hold(s, "charging", false)
  QM.AI.clear(s)
  -- Where it took him is where he stays.
  if not c.stays and s.wh.post then s.wh.post.x, s.wh.post.y = s.x, s.y end
end
local function strike(s, e)
  if s.state:find("^attack") or s.state == "parry" then return end
  QM.AI.clear(s)
  face(s, e)
  s.targetPointer, s.vehicleTarget, s.state, s.stateTimer, s.actionTimer, s.aim = e.id, 0, "attack1", 0.15, 3, 0
  s.targetx, s.targety = s.x, s.y
end
local function run_charge(s, o, now)
  local c = o.charge
  if now >= c.till or s.pinned == 1 and not c.stays then return end_charge(s, o) end
  if s.pinned == 1 then return end
  local e = c.id and A.by_id(c.id)
  if not (e and A.fit(e) and distance(s, e) < c.reach * 1.5) then
    e = nearest(s, c.reach)
    c.id, c.x = e and e.id, nil
    if not e and not c.stays then return end_charge(s, o) end
    if not e then return end
  end
  A.busy(s, STEP * 2)
  if distance(s, e) <= 28 then return strike(s, e) end
  if not c.x or (e.x - c.x) ^ 2 + (e.y - c.y) ^ 2 > 100 or not QM.AI.order(s) then
    c.x, c.y = e.x, e.y
    QM.AI.move(s, e.x, e.y, true)
  end
end

-- Orders. ---------------------------------------------------------------------------------------------------------------
--- How far his Orders carry.
function O.reach(s)
  for _, v in ipairs(A.all(s.faction)) do if O.guard(v) and A.has(v, "vox_net") then return SAID.reach_with_vox end end
  return SAID.reach
end
--- The Order he is under, or nil.
local function under(s)
  local o = s.wh.guard
  return o and o.order and o.order.till > W.now() and o.order.id or nil
end
O.under = under
local function still(s) return s.moving == 0 and s.pinned == 0 end

--- Everybody in the list fires once, now, at the nearest enemy he sees. The only place that knows how.
local function volley(list)
  local held = {}
  for _, s in ipairs(list) do
    s.currentROF = 1
    local g = W.groups.of(s)
    if g and g.fire ~= "will" then held[g], g.fire = g.fire, "will" end        -- an Order counts for more than the group's rule
  end
  local n = #list > 0 and QM.Weapons.volley({ who = list }) or 0
  for g, fire in pairs(held) do g.fire = fire end
  -- Nobody fires by himself between the two ranks.
  for _, s in ipairs(list) do s.currentROF, s.stateTimer, s.actionTimer = 0, RANKS.gap + 0.3, RANKS.gap + 0.4 end
  return n
end
local function can_fire(s)
  if not RANKS.with[s.weapon.tag] or s.pinned == 1 or A.busy(s) or s.weapon.ammo <= 0 or s.weapon.jammed == 1 or s.onFire > 0 then return false end
  local yes = false
  A.near(s.x, s.y, s.weapon.range * RANKS.range, function(e)
    yes = (e.faction == "allied" or e.flagged > 0) and los2(s, e)
    return yes
  end, W.other(s.faction))
  return yes
end
local function rank_fires(side, by)
  local list = {}
  for _, s in ipairs(A.all(side)) do
    local o = O.guard(s) and s.wh.guard
    if o and o.order and o.order.id == "first_rank" and o.order.by == by and can_fire(s) then list[#list + 1] = s end
  end
  return volley(list)
end
function O.later_do.second_rank(j) rank_fires(j.side, j.by) end
local function first_rank(s)
  rank_fires(s.faction, s.id)
  O.later(RANKS.gap, "second_rank", { side = s.faction, by = s.id })
end
O.first_rank = first_rank

local function stop_running(s)
  local o = own(s)
  if not o.runs then return end
  o.runs = nil
  s.wh.busy, s.retreating = nil, 0
  QM.AI.clear(s)
end
O.stop_running = stop_running

-- What an Order does to each who hears it, and what is heard of it.
local ORDERS = {
  move_move_move = { buff = "move_move_move", start = unpin },
  take_cover = {},
  take_aim = { steady = "take_aim", section = true },
  first_rank = { given = first_rank },
  fix_bayonets = { start = function(s, seconds) O.charge(s, seconds, FROM, { stays = true }) end },
  duty_and_honour = { start = function(s)
    stop_running(s)
    s.morale = max(s.morale, COURAGE.least)
  end },
}
local function end_order(s)
  local o = own(s)
  local was = o.order
  if not was then return end
  o.order = nil
  local def = ORDERS[was.id]
  if def.buff or def.steady then hold(s, def.buff or def.steady, false) end
  if was.id == "fix_bayonets" and o.charge and o.charge.stays then end_charge(s, o) end
end
local function hears(s, id, by)
  end_order(s)
  local def, seconds = ORDERS[id], SAID.seconds + (A.rule(by).order_seconds or 0) + (A.has(s, "warrior_elite") and LONGER or 0)
  own(s).order = { id = id, till = W.now() + seconds, by = by.id }
  if def.buff then hold(s, def.buff, true) end
  if def.steady then hold(s, def.steady, still(s)) end
  if def.start then def.start(s, seconds) end
end

-- An officer inside a vehicle gives Orders from it: the vehicle has his skills as long as he is in it, and they wait together.
local gives = {}                       -- by unit: he gives Orders
for id, unit in pairs(W.units) do
  for _, skill in ipairs(unit.army == "guard" and unit.skills or {}) do if ORDERS[skill.id] then gives[id] = true end end
end
local function officers(v)
  local out = {}
  for _, s in ipairs(v.wh.riders and W.vehicles.aboard(v) or {}) do if s.wh and gives[s.wh.unit] then out[#out + 1] = s end end
  return out
end
W.every(0.5, function()
  for _, v in ipairs(player.deployedVehicles) do
    if v.wh and O.guard(v) and v.wh.riders and not W.vehicles.unit(v).mount then
      local lent, cool = {}, v.wh.cool or {}
      for _, s in ipairs(v.dead ~= 1 and officers(v) or {}) do
        for _, skill in ipairs(A.unit(s).skills) do
          if ORDERS[skill.id] and not ORDERS[skill.id].section then
            lent[#lent + 1] = skill.id
            cool[skill.id] = max(cool[skill.id] or 0, s.wh.cool and s.wh.cool[skill.id] or 0)
          end
        end
      end
      v.wh.lent, v.wh.cool = lent[1] and lent or nil, cool
    end
  end
end, OWNER)

--- Somebody hears an Order from this one, wherever they both are.
O.hears = hears
--- Gives an Order, whoever it is who gives it and whether or not he may.
function O.order(s, id)
  local def, reach = ORDERS[id], O.reach(s)
  local heard = {}
  A.near(s.x, s.y, reach, function(m)
    -- wh.deaf: until when the swarm keeps him from hearing any, lua/swarm.lua and lua/swarm_units.lua.
    if O.guard(m) and (m.wh.deaf or 0) <= W.now() and (not def.section or m == s or m.wh.group == s.wh.group) then heard[#heard + 1] = m end
  end, s.faction)
  for _, m in ipairs(heard) do hears(m, id, s) end
  if def.given then def.given(s) end
  hear("order_" .. id, s)
  if seen(s) then floatyText({ x = s.x, y = s.y - 24 }, SAID.orders[id].name) end        -- above his mark
  if seen(s) then QM.Particles.spawn("wh_order", s.x, s.y).reach = reach end
  -- All his Orders wait for the same time.
  local who = s.weapon and {} or officers(s)
  who[#who + 1] = s
  for _, one in ipairs(who) do
    one.wh.cool = one.wh.cool or {}
    for order in pairs(ORDERS) do one.wh.cool[order] = W.now() + SAID.cooldown end
  end
  return heard
end

--- Whether an officer of his side can say anything: while the Shadow in the Warp lies on it, none can.
function O.can_speak(s)
  local st = W.state.swarm
  return not (st and st.shadow and st.shadow.side ~= s.faction and (st.shadow_until or 0) > W.now())
end

-- When the machine gives one. -------------------------------------------------------------------------------------------
--- The first of a group who can use a skill now.
function O.first(g, id)
  for _, s in ipairs(W.groups.men(g)) do if s.wh and A.ready(s, id) then return s end end
end
--- How many of the enemies a side sees are near a spot, and the nearest.
function O.close(view, at, reach)
  local n, best, least = 0, nil, nil
  for _, e in ipairs(view.seen) do
    local d = distance(at, e)
    if d <= reach then
      n = n + 1
      if not least or d < least then best, least = e, d end
    end
  end
  return n, best, least
end
-- What share of those who would hear him are as the function says, and how many they are.
local function share(g, id, fn)
  local s = O.first(g, id)
  if not s or not O.can_speak(s) then return 0, 0 end
  local n, all = 0, 0
  A.near(s.x, s.y, O.reach(s), function(m)
    if O.guard(m) and (not ORDERS[id].section or m.wh.group == s.wh.group) then
      all = all + 1
      if fn(m) then n = n + 1 end
    end
  end, g.side)
  return n / max(1, all), n
end
local function when(id, least, fn)
  return function(g, view)
    if #view.seen == 0 then return end
    local part, n = share(g, id, function(m) return fn(m, view) end)
    if n >= least then return part end
  end
end
local WANT = {
  move_move_move = when("move_move_move", 4, function(m) return m.pinned == 1 or m.moving == 1 and QM.AI.order(m) ~= nil end),
  take_cover = when("take_cover", 5, function(m, view) return still(m) and m.health < m.maxHealth and O.close(view, m, 500) > 0 end),
  take_aim = when("take_aim", 4, function(m, view) return still(m) and O.close(view, m, m.weapon.range * 2) > 0 end),
  first_rank = when("first_rank", 5, function(m) return can_fire(m) end),
  fix_bayonets = when("fix_bayonets", 3, function(m, view) return O.close(view, m, FROM) > 0 end),
  duty_and_honour = when("duty_and_honour", 3, function(m) return m.morale < 20 or own(m).runs ~= nil end),
}
for id in pairs(SAID.orders) do
  W.skill(id, {
    use = 1, aim = "none", cooldown = SAID.cooldown, level = 1, shouts = true, reach = function(s) return O.reach(s) end, can = function(s) return O.can_speak(s) end,
    run = function(s) O.order(s, id) end, want = WANT[id],
  })
end

-- Courage. --------------------------------------------------------------------------------------------------------------
--- fn(s) for everything that keeps somebody from running, whatever his courage. guard_support.lua adds its own.
O.firm = { function(s) return A.unit(s).commands ~= nil or s.wh.character ~= nil or s.wh.commander ~= nil or under(s) == "duty_and_honour" end }
local function firm(s) for _, fn in ipairs(O.firm) do if fn(s) then return true end end end

local function execute(c, s)
  own(c).executed = W.now()
  face(c, s)
  QM.AI.clear(c)
  c.state, c.stateTimer, c.actionTimer, c.aim = "fire", 0.8, 1.2, 0
  A.busy(c, 1)
  local shot = _G[c.weapon.sound]
  if shot then
    shot = shot:clone()
    shot:setVolume(gunScale(c))
    shot:play()
  end
  QM.Events.emit("soldier_fired", c, s, true, s.x, s.y)
  say(c, "Nobody runs!")
  local kills = c.wh.kills
  QM.Damage.kill(s, { kind = "execution", by = c })
  c.wh.kills = kills                   -- not one to be proud of
  A.near(c.x, c.y, EXECUTION.near, function(m)
    if not O.guard(m) then return end
    stop_running(m)
    m.morale = min(m.maxMorale, max(0, m.morale) + EXECUTION.gives)
  end, c.faction)
end

-- He has no courage left. The first to run near a Commissar is shot, and the others stand.
local function breaks(s, o, now)
  if firm(s) then
    s.morale, s.retreating = COURAGE.least, 0
    return
  end
  local judge
  A.near(s.x, s.y, EXECUTION.near, function(c)
    if c.wh and c.wh.guard ~= nil and O.guard(c) and A.has(c, "summary_execution") and c.pinned == 0
      and now >= (c.wh.guard.executed or -1e9) + (c.wh.guard.merciless and 1 or EXECUTION.every) then
      judge = c
      return true
    end
  end, s.faction)
  if judge then return execute(judge, s) end
  o.runs = now + COURAGE.runs
  o.charge, o.pose, o.job = nil, nil, nil
  hold(s, "charging", false)
  unpin(s)
  QM.AI.move(s, max(60, min(player.endLine + 150, s.x - O.toward(s.faction) * COURAGE.far)), s.y, true)
  A.busy(s, COURAGE.runs)
  hear("panic", s, 0.4)
end
O.execute = execute
W.trait("summary_execution", { on_in = function(s) own(s) end })

W.on("soldier_dead", function(s)
  if not O.guard(s) then return end
  local loss = gives[s.wh.unit] and COURAGE.loss or COURAGE.comrade
  A.near(s.x, s.y, COURAGE.near, function(m) if O.guard(m) then m.morale = m.morale - loss end end, s.faction)
end, OWNER)
-- CUSTOM: the game halves the morale of everybody the AI leads on the player's side at each death near him, and does nothing
-- of the kind on the other. All of the player's are led by it here. QM checked: no key and no event for it.
-- A helper could be: the same `morale = "both"` as below.
W.on("ready", function()
  local game = demoralizeThirdParty
  function _G.demoralizeThirdParty(...) if not W.side("allied") then return game(...) end end
end, OWNER)

-- CUSTOM: the enemy's Guard loses heart as the player's does. The game takes morale from the player's side only, and
-- "momentum" from the other, which makes nobody run. QM checked: a buff's morale_per_second is for one who holds it.
-- A helper could be: morale = "both", the same rules for either side.
local function timid(s) return s.faction == "axis" and O.guard(s) end
O.timid = timid
QM.Events.on("soldier_fired", function(_, target, hit)
  if hit == false and target and target.weapon and timid(target) then target.morale = target.morale - COURAGE.miss end
end, W.id("guard"))

-- Every wound a guardsman gives or takes, after armour and traits. --------------------------------------------------------
--- fn(s, amount, source) for each wound of a guardsman, in the order they were added. guard_units.lua adds its own.
O.wounds = {}
QM.Damage.on(function(s, amount, source)
  if not s.wh or source.kind == "execution" then return end
  local by = source.by
  local b = by and by.weapon and by.wh and by.wh.guard
  if source.kind == "melee" and by and by.weapon and by.wh then amount = amount * (A.rule(by).melee or 1) end
  if b then
    if source.kind == "melee" and b.zeal and b.zeal > W.now() then amount = amount * ZEAL end
    if source.kind == "melee" and under(by) == "fix_bayonets" then amount = amount * BAYONET end
    if source.kind == "shot" and b.twice and b.twice > W.now() then amount, b.twice = amount * 2, nil end
    if source.kind == "shot" and timid(by) then by.morale = min(by.maxMorale, by.morale + COURAGE.hit) end
  end
  if not O.guard(s) then return amount end
  if under(s) == "take_cover" and still(s) then amount = amount * COVER end
  for _, fn in ipairs(O.wounds) do amount = fn(s, amount, source) or amount end
  if source.kind == "shot" and timid(s) then s.morale = s.morale - amount / COURAGE.shot end
  return amount
end, W.id("guard"))

-- Command. The pack has the rule: income = { every, zone, from }. ---------------------------------------------------------
local function officer_lives(side, from)
  for _, s in ipairs(player.deployedTroops) do
    if s.faction == side and s.wh and (s.dead == 0 or s.wh.ride) then for _, unit in ipairs(from) do if s.wh.unit == unit then return true end end end
  end
  return false
end
W.on("ready", function()
  local rule = W.armies.guard.income
  if not (W.cards and W.cards.gain) then return end
  W.every(1, function(dt)
    for _, side in ipairs({ "allied", "axis" }) do
      if W.side(side).army == "guard" and officer_lives(side, rule.from) then W.cards.gain(side, dt / rule.every) end
    end
  end, OWNER)
  W.cards.income("guard", { zone = function(side) return officer_lives(side, rule.from) and rule.zone or 0 end })
end, OWNER)

-- Ground. ---------------------------------------------------------------------------------------------------------------
W.trait("shock_troops", {})
W.on("zone_taken", function(id, side)
  local by = {}
  for _, s in ipairs(side and A.all(side) or {}) do
    if O.guard(s) and A.has(s, "shock_troops") then
      for _, z in ipairs(QM.Zones.at(s.x, s.y)) do if z.id == id then by[#by + 1] = s.id end end
    end
  end
  state().zones[id] = by[1] and { side = side, by = by, held = 0 } or nil
end, OWNER)
-- CUSTOM: ground that takes one side longer than the other. A zone has one `take` for both, and hands out copies only.
-- QM checked: QM.Zones.define needs the whole zone again, and has no key for a side. A helper could be: take = { allied = 15, axis = 30 }.
W.every(0.5, function()
  for id, z in pairs(state().zones) do
    local kept = player.qmGround and player.qmGround.zones[id]
    if not kept or kept.owner ~= z.side then state().zones[id] = nil
    elseif kept.by and kept.held > z.held then
      z.held = z.held + (kept.held - z.held) * SLOW
      kept.held = z.held
    else z.held = kept.held or 0 end
  end
end, OWNER)

-- Every look. -----------------------------------------------------------------------------------------------------------
--- fn(s, o, now) for every guardsman these files remember something of. guard_units.lua adds its own.
O.steps = {}
local function step(s, o, now)
  local order = o.order
  if order then
    local def = ORDERS[order.id]
    if now >= order.till then end_order(s)
    else
      if def.steady then hold(s, def.steady, still(s)) end
      if order.id == "move_move_move" and s.moving == 1 and seen(s) then QM.Particles.spawn("wh_boots", s.x, s.y) end
    end
  end
  if o.pose and (now >= o.pose.till or s.pinned == 1) then
    if s.state == o.pose.name then s.state, s.stateTimer, s.actionTimer = "idle", 0.1, 0.2 end
    o.pose = nil
  end
  if o.runs then
    s.morale, s.retreating = max(s.morale, 1), 0
    if now >= o.runs then
      stop_running(s)
      s.morale = max(s.morale, COURAGE.back)
    end
  end
  if o.charge then run_charge(s, o, now) end
  for _, fn in ipairs(O.steps) do fn(s, o, now) end
end
W.every(STEP, function(dt)
  local now, st = W.now(), state()
  for i = #st.later, 1, -1 do
    local job = st.later[i]
    if job.at <= now then
      table.remove(st.later, i)
      O.later_do[job.what](job)
    end
  end
  for _, side in ipairs({ "allied", "axis" }) do
    if W.side(side).army == "guard" then
      for _, s in ipairs(A.all(side)) do
        if A.fit(s) and O.guard(s) then
          if s.morale <= 0 and not own(s).runs then breaks(s, own(s), now) end
          if timid(s) and s.morale < min(50, s.maxMorale) then s.morale = s.morale + COURAGE.again * dt end
          if A.fit(s) and s.wh.guard then step(s, s.wh.guard, now) end
        end
      end
    end
  end
end, OWNER)

-- How it looks. ---------------------------------------------------------------------------------------------------------
local g = love.graphics
local ball
--- A soft ball, brightest in the middle, in the colour that is set.
function O.soft(x, y, size)
  if not ball then
    local data = love.image.newImageData(64, 64)
    data:mapPixel(function(px, py) return 1, 1, 1, max(0, 1 - sqrt((px - 31.5) ^ 2 + (py - 31.5) ^ 2) / 32) ^ 1.6 end)
    ball = g.newImage(data)
  end
  g.draw(ball, x, y, 0, size / 32, size / 32, 32, 32)
end
local LOOKS = {                        -- the pose of one who stands under an Order with nothing else to do, and the colour of his mark
  move_move_move = { colour = { 0.95, 0.85, 0.5 } },
  take_cover = { pose = "pinCover", colour = { 0.5, 0.8, 0.5 } },
  take_aim = { pose = "aim", colour = { 1, 0.45, 0.35 } },
  first_rank = { pose = "aim", colour = { 1, 0.35, 0.25 } },
  fix_bayonets = { pose = "parry", colour = { 0.85, 0.9, 1 } },
  duty_and_honour = { colour = { 1, 0.85, 0.35 } },
}
--- The pose he is drawn in, or nil for the one he is in. He does what he would do anyway: a man who really crouches isn't shot at.
O.drawn = {}
local function drawn(s)
  local o = s.wh and s.wh.guard
  if not o or s.dead ~= 0 or s.health <= 10 or s.state ~= "idle" then return nil end
  for _, fn in ipairs(O.drawn) do
    local pose = fn(s, o)
    if pose then return pose end
  end
  local id = under(s)
  return id and s.moving == 0 and LOOKS[id].pose or nil
end
QM.Draw.take("soldiers", function(list, _, _, pass)
  local changed
  if W.side("allied") then
    for _, s in ipairs(list) do
      local pose = drawn(s)
      if pose then
        changed = changed or {}
        s.state, changed[s] = pose, s.state
      end
    end
  end
  local ok, err = pcall(pass, list)
  for s, was in pairs(changed or {}) do s.state = was end
  if not ok then error(err, 0) end
end, OWNER)

QM.Particles.register("wh_order", {
  top = true, live = true, setup = function(p) p.lifeSpan, p.reach = 1.2, 0 end,
  draw = function(p)
    local k = 1 - max(0, p.lifeSpan) / 1.2
    g.setLineWidth(3)
    g.setColor(1, 0.9, 0.5, 0.7 * (1 - k))
    g.circle("line", p.x, p.y, max(1, p.reach * min(1, k * 2.5)))
    g.setColor(1, 1, 1)
  end,
})
QM.Particles.register("wh_boots", {
  live = true,
  setup = function(p, x, y) p.lifeSpan, p.x, p.y = 0.9, x + chance() * 14 - 7, y + chance() * 14 - 7 end,
  draw = function(p)
    local k = 1 - max(0, p.lifeSpan) / 0.9
    g.setColor(0.62, 0.5, 0.33, 0.75 * (1 - k))
    O.soft(p.x, p.y, 13 + 15 * k)
    g.setColor(1, 1, 1)
  end,
})

-- A mark beside everybody who is under an Order: its picture on a plate in its colour. One who runs has a red one.
local function mark(s, image, colour)
  local x, y = s.x + 12, s.y - 28
  g.setColor(0.05, 0.05, 0.05, 0.85)
  g.rectangle("fill", x - 1, y - 1, 18, 18)
  g.setColor(colour[1], colour[2], colour[3])
  g.setLineWidth(1.5)
  g.rectangle("line", x - 1, y - 1, 18, 18)
  if image then
    g.setColor(1, 1, 1)
    g.draw(image, x, y, 0, 16 / image:getWidth(), 16 / image:getHeight())
  else
    g.rectangle("fill", x + 7, y + 3, 3, 7)
    g.rectangle("fill", x + 7, y + 12, 3, 3)
  end
end
O.mark = mark
local RED, GREEN, GOLD = { 1, 0.25, 0.2 }, { 0.45, 0.8, 0.4 }, { 1, 0.85, 0.35 }
QM.Camera.on_map(function(x0, y0, x1, y1)
  if not W.side("allied") then return end
  local now = W.now()
  for _, s in ipairs(player.deployedTroops) do
    local o = s.dead == 0 and s.health > 10 and s.wh and s.wh.guard
    if o and s.x > x0 - 40 and s.x < x1 + 40 and s.y > y0 - 40 and s.y < y1 + 40 and seen(s) then
      if o.runs then mark(s, nil, RED)
      elseif o.sign and o.sign.till > now then mark(s, _G["wh_skills_guard_" .. o.sign.skill], GOLD)
      elseif o.ambush then mark(s, wh_skills_guard_ambush, GREEN)
      elseif o.order and o.order.till > now then mark(s, _G["wh_skills_guard_" .. o.order.id], LOOKS[o.order.id].colour) end
    end
  end
  g.setColor(1, 1, 1)
end, W.id("guard"))

for _, name in ipairs({ "guard_units", "guard_support", "guard_regiments" }) do require("mud_and_blood_40000/" .. name) end
return O
