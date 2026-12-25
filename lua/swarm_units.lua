-- The swarm's reinforcements: what each of them does and what it can be told to do. Their bodies and blows are in
-- factions/tyranids.lua, what they share with the rest of the swarm in swarm.lua.
local W = MnB40k
local A, G, S = W.army, W.groups, W.swarm
local K = S.kit
local OWNER = W.id("swarm_units")
local own, on, ours, apart, act, seen, leader = K.own, K.on, K.ours, K.apart, K.act, K.seen, K.leader
local cos, max, min, pi, sin, sqrt, atan2 = math.cos, math.max, math.min, math.pi, math.sin, math.sqrt, math.atan2

-- The numbers. Distances are pixels, times seconds. -------------------------------------------------------------------
local DROOL = { lasts = 10, every = 24, behind = 26, size = 2.5, burns = 10 }        -- every: pixels from one fire to the next
local BURST = { fires = 4, around = 45, near = 70, sure = 30 }        -- a Pyrovore that dies. sure: what nobody near is spared
local SHIELD = {                                     -- a Tyrant Guard
  near = 700,                                        -- how far off it looks for a leader to protect
  ahead = 42, close = 95,                            -- where it stands, and from how near it takes his hits
  rage = 30, faster = 1.4, harder = 1.5,             -- when he dies: seconds, times its speed and its blows
}
local EYES = 700                                     -- how far a node sees for a Hive Guard
local HUSH = 250                                     -- how near a Neurolictor nobody hears an Order
local TERROR = { runs = 6, far = 420, morale = 30 }
local WHIP = { lasts = 10, damage = { 25, 45 } }
local LEAD = { lasts = 20, faster = 0.12, most = 5 } -- for each kill, and how many count
local STARE = { reach = 260, blind = 2, again = 6 }
local DOMINATE = 8                                   -- seconds he stands there
local PULSE = { radius = 250, pins = 6 }
local HIDES = 14                                     -- how far beside a piece of cover still counts

local chance = W.rng("swarm_units")
local function faces(s, foe) return Creatures.side_of(s, foe) == "front" end
local function soldier(e) return e ~= nil and e.weapon ~= nil and not e.creature end
local function heavy(e) return e.wh ~= nil and type(e.wh.armour) == "number" and e.wh.armour >= 2 end

--- He can't shoot for so many seconds.
function S.blind(s, seconds) own(s).blind = max(own(s).blind or 0, W.now() + seconds) end
W.on("ready", function()
  for _, name in ipairs({ "weaponFiring", "weaponFiring2" }) do
    local game = _G[name]
    _G[name] = function(i, ...)
      local s = player.deployedTroops[i]
      local o = s and s.wh and s.wh.swarm
      if o and on(o.blind) then return end
      return game(i, ...)
    end
  end
end, OWNER)

-- Von Ryan's Leaper. --------------------------------------------------------------------------------------------------
local function in_cover(s)
  for _, g in ipairs(player.groundType) do
    if (g.cover or 0) > 0 then
      local w, h, r = g.width or 0, g.length or 0, g.radius or 0
      if r > 0 then if (g.x - s.x) ^ 2 + (g.y - s.y) ^ 2 < (r + HIDES) ^ 2 then return true end
      elseif s.x > g.x - HIDES and s.x < g.x + w + HIDES and s.y > g.y - HIDES and s.y < g.y + h + HIDES then return true end
    end
  end
  return false
end
-- Nobody sees it in cover until it comes out. Three of a group go for the same man, whom the first of them picks.
W.trait("von_ryans_leaper", { every = 0.5, tick = function(s, dt)
  K.hide(s, dt, s.moving ~= 1 and in_cover(s))
  local g, k = G.of(s), 0
  own(s).first = nil
  for _, m in ipairs(g and G.men(g) or {}) do
    if m.wh.unit == s.wh.unit then
      if k % 3 == 0 then own(s).first = m.id end
      if m == s then break end
      k = k + 1
    end
  end
end })
W.on("ready", function()
  Creatures.rule(W.id("von_ryans_leaper"), { target = function(s, foe, score)
    local first = s.wh and s.wh.swarm and s.wh.swarm.first
    first = first and first ~= s.id and A.by_id(first)
    if first and first.creature and A.fit(first) and first.creature.foe == foe.id then return score * 10 end
  end }, OWNER)
end, OWNER)
W.skill("pounce", {
  aim = "enemy", range = 270, cooldown = 20,
  can = function(_, _, _, target) return soldier(target) end,
  run = function(s, x, y, target) return act(s, K.MOVE.pounce, x, y, target) end,
  want = function(g, view)
    local _, foe, health = seen(view, leader(g), 260, function(e) return soldier(e) and not e.creatureLinks and e.health end)
    if foe then return min(0.7, 0.3 + health / 400), foe.x, foe.y, foe end
  end,
})

-- Pyrovore. -----------------------------------------------------------------------------------------------------------
W.trait("pyrovore", {
  every = 0.2,
  tick = function(s)
    local o = own(s)
    if not on(o.drool) then return end
    local x, y = s.x - cos(s.creature.h) * DROOL.behind, s.y - sin(s.creature.h) * DROOL.behind
    if o.drip and (x - o.drip.x) ^ 2 + (y - o.drip.y) ^ 2 < DROOL.every ^ 2 then return end
    o.drip = { x = x, y = y }
    QM.Fire.start(x, y, { size = DROOL.size, time = DROOL.burns, spreads = false })
  end,
  on_dead = function(s)
    if s.creature and s.creature.zone == "inside" then return end
    local x, y = s.x, s.y
    createExplosion(W.id("pyrovore"), x, y, s)
    A.near(x, y, BURST.near, function(m) if m ~= s then A.hurt(m, BURST.sure, { kind = "blast", by = s, pen = 1 }) end end)
    for i = 1, BURST.fires do
      local a = i / BURST.fires * 2 * pi + chance()
      QM.Fire.start(x + cos(a) * BURST.around, y + sin(a) * BURST.around, { size = 4, time = 12, spreads = false })
    end
  end,
})
W.skill("drool", {
  aim = "none", cooldown = 25, use = "all",
  run = function(s) own(s).drool, own(s).drip = W.now() + DROOL.lasts, nil end,
  want = function(g, view)
    local s = leader(g)
    if s.moving == 1 and seen(view, s, 260) >= 2 then return 0.5 end
  end,
})

-- Hive Guard. ---------------------------------------------------------------------------------------------------------
-- CUSTOM: a Hive Guard sees what a node of its side sees. The game asks los2 for every line of sight, Modular Creatures too.
-- QM checked: QM.AI has no key for who may see whom. A helper could be: QM.AI.sees(fn).
W.on("ready", function()
  local game = los2
  function _G.los2(a, b, ...)
    local yes = game(a, b, ...)
    if yes or not (a and b and a.creature and a.wh and a.wh.unit == "hive_guard" and b.x) then return yes end
    A.near(b.x, b.y, EYES, function(node)
      yes = ours(node) and A.unit(node).node == true and game(node, b) or yes
      return yes
    end, a.faction)
    return yes
  end
end, OWNER)
-- Dug in, it fires twice as fast: Modular Creatures does that for whoever braces itself.
W.trait("hive_guard", {})
W.skill("dig_in", {
  aim = "none", cooldown = 6, use = "all",
  can = function(s) return s.moving ~= 1 and Creatures.busy(s) ~= "dig_in" end,
  run = function(s) return act(s, K.MOVE.dig_in) end,
  want = function(g, view)
    local s = leader(g)
    if s.moving ~= 1 and seen(view, s, 420) >= 1 then return 0.6 end
  end,
})

-- Tyrant Guard. -------------------------------------------------------------------------------------------------------
-- The one it protects: the army's commander or its Hive Tyrant, or else the dearest node near it.
local function ward_of(s)
  local best, most
  A.near(s.x, s.y, SHIELD.near, function(m)
    if m ~= s and ours(m) and (A.unit(m).node or m.wh.commander) then
      local worth = (m.wh.commander and 1000 or 0) + (A.unit(m).cost or 0)
      if not best or worth > most then best, most = m, worth end
    end
  end, s.faction)
  return best
end
W.trait("tyrant_guard", { every = 0.5, tick = function(s)
  local o = own(s)
  if on(o.rage) then
    -- Nobody leads it now: at whoever is nearest.
    local best, least
    A.near(s.x, s.y, 1200, function(e, d) if (not least or d < least) and (e.stealth or 0) < 100 then best, least = e, d end end, W.other(s.faction))
    if best and s.creature.post == nil or best and s.creature.post.id ~= best.id then
      QM.AI.clear(s)
      Creatures.post(s, best, 1500)
    end
    return
  end
  if o.rage then
    o.rage, o.ward = nil, nil
    K.stay(s)
  end
  local ward = o.ward and A.by_id(o.ward)
  if ward and ward.dead ~= 0 then
    o.rage = W.now() + SHIELD.rage
    K.pace(s)
    return
  end
  if not (ward and A.fit(ward)) then
    ward = ward_of(s)
    o.ward = ward and ward.id
  end
  if not ward or Creatures.busy(s) == "shieldwall" then return end
  local g = G.of(s)
  -- The player can send it somewhere else. The machine never does.
  if g and g.order and not W.missions.machine(s.faction) then return end
  if g then g.hand = true end
  local foe, least
  A.near(ward.x, ward.y, 700, function(e, d) if not least or d < least then foe, least = e, d end end, W.other(s.faction))
  local a = foe and atan2(foe.y - ward.y, foe.x - ward.x) or ward.creature.h
  -- Several of them stand side by side.
  local k, n = 0, 0
  for _, m in ipairs(g and G.men(g) or {}) do
    if m.wh.unit == s.wh.unit then
      n = n + 1
      if m == s then k = n end
    end
  end
  a = a + (k - (n + 1) / 2) * 0.8
  local x, y = ward.x + cos(a) * SHIELD.ahead, ward.y + sin(a) * SHIELD.ahead
  if (x - s.x) ^ 2 + (y - s.y) ^ 2 > 24 ^ 2 and not (foe and s.creature.foe == foe.id and apart(s, foe) < 60) then
    Creatures.post(s, x, y, 110)
    QM.AI.move(s, x, y, true)
  end
end })
S.paces[#S.paces + 1] = function(s, o) return s.wh.unit == "tyrant_guard" and on(o.rage) and SHIELD.faster end
local held = S.held
function S.held(s) return held(s) or s.wh.unit == "tyrant_guard" and s.wh.swarm ~= nil and on(s.wh.swarm.rage) end
W.skill("shieldwall", {
  aim = "none", cooldown = 18, use = "all",
  run = function(s) return act(s, K.MOVE.shieldwall) end,
  want = function(g, view)
    local s = leader(g)
    if s.health < s.maxHealth * 0.9 and seen(view, s, 450) >= 3 then return 0.6 end
  end,
})
-- The guard who takes a wound for him.
local function guard_of(s)
  local best, least
  A.near(s.x, s.y, SHIELD.close, function(m, d)
    if m ~= s and m.wh and m.wh.unit == "tyrant_guard" and m.wh.swarm and m.wh.swarm.ward == s.id and (not least or d < least) then best, least = m, d end
  end, s.faction)
  return best
end

-- Neurolictor. --------------------------------------------------------------------------------------------------------
-- soldier.wh.deaf: guard.lua asks it before somebody hears or gives an Order.
W.trait("neurolictor", { every = 0.5, tick = function(s, dt)
  K.hide(s, dt)
  A.near(s.x, s.y, HUSH, function(m) if m.wh then m.wh.deaf = max(m.wh.deaf or 0, W.now() + 1) end end, W.other(s.faction))
end })
local function flee(s, from)
  local a = atan2(s.y - from.y, s.x - from.x)
  local x, y = s.x + cos(a) * TERROR.far, s.y + sin(a) * TERROR.far
  s.morale = max(1, s.morale - TERROR.morale)
  s.pinned, s.state, s.stateTimer, s.actionTimer, s.aim = 0, "idle", 0, 0, 0
  QM.AI.clear(s)
  QM.AI.move(s, max(60, min(player.endLine + 150, x)), max(24, min(QM.Camera.height() - 24, y)), true)
  A.busy(s, TERROR.runs)
  own(s).terror = W.now() + TERROR.runs
end
W.skill("terror", {
  aim = "enemy", range = 350, cooldown = 40,
  can = function(_, _, _, target) return soldier(target) and target.wh ~= nil end,
  run = function(s, _, _, target)
    local g = G.of(target)
    for _, m in ipairs(g and g.kind ~= "vehicle" and G.men(g) or { target }) do if soldier(m) then flee(m, s) end end
    K.gesture(s)
  end,
  want = function(g, view)
    local _, foe, n = seen(view, leader(g), 340, function(e)
      local own_group = soldier(e) and G.of(e)
      return own_group and #own_group.members
    end)
    if foe and n >= 3 then return min(0.8, 0.3 + n / 20), foe.x, foe.y, foe end
  end,
})

-- Tyranid Prime. ------------------------------------------------------------------------------------------------------
local function mean(unit) local d = W.units[unit].creature.moves.strike.damage return (d[1] + d[2]) / 2 end
local TAUGHT = {}                                    -- times what a Warrior's blow does beside a Prime
for _, id in ipairs({ "warrior_ranged", "warrior_melee" }) do TAUGHT[id] = max(1, mean("tyranid_prime") / mean(id)) end
W.trait("tyranid_prime", {
  every = 0.5,
  tick = function(s)
    A.near(s.x, s.y, S.reach(s), function(m)
      if ours(m) and TAUGHT[m.wh.unit] then
        local o = own(m)
        o.taught = W.now() + 1.5
        if not o.unskilled then o.unskilled, m.skill = m.skill, max(m.skill, m.skill - A.unit(m).cbt + A.unit(s).cbt) end
      end
    end, s.faction)
  end,
  on_kill = function(s)
    local o = own(s)
    if not on(o.leading) then return end
    o.killed = min(LEAD.most, (o.killed or 0) + 1)
    for _, m in ipairs(S.brood(s)) do
      own(m).led = { till = o.leading, n = o.killed }
      K.pace(m)
    end
  end,
})
W.every(1, function()
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(W.side(side).army == "tyranids" and A.all(side) or {}) do
      local o = s.wh.swarm
      if o and o.unskilled and not on(o.taught) then s.skill, o.unskilled = o.unskilled, nil end
    end
  end
end, OWNER)
S.paces[#S.paces + 1] = function(_, o) return o.led and on(o.led.till) and 1 + LEAD.faster * o.led.n end
W.skill("whip", {
  aim = "none", cooldown = 25,
  run = function(s)
    own(s).whip = W.now() + WHIP.lasts
    K.gesture(s)
  end,
  want = function(g, view) if seen(view, leader(g), 70) >= 1 then return 0.55 end end,
})
W.skill("lead_by_killing", {
  aim = "none", cooldown = 45, can = K.anybody,
  run = function(s)
    own(s).leading, own(s).killed = W.now() + LEAD.lasts, 0
    K.gesture(s)
  end,
  want = function(g, view)
    local s = leader(g)
    if #S.brood(s) >= 4 and seen(view, s, 160) >= 2 then return 0.6 end
  end,
})

-- Broodlord. ----------------------------------------------------------------------------------------------------------
W.trait("broodlord", { every = 0.5, tick = function(s)
  -- One at a time, the nearest in front of it whom it hasn't just looked at.
  local best, least
  A.near(s.x, s.y, STARE.reach, function(e, d)
    if (not least or d < least) and soldier(e) and e.wh and not on(own(e).stared) and faces(s, e) and los2(s, e) then best, least = e, d end
  end, W.other(s.faction))
  if not best then return end
  own(best).stared = W.now() + STARE.again
  S.blind(best, STARE.blind)
end })
W.skill("call", {
  aim = "none", cooldown = 60,
  can = function(s) return W.synapse.call(s, true) end,
  run = function(s) return act(s, K.MOVE.call) end,
  want = function(g, view)
    local s, n = leader(g), 0
    for _, m in ipairs(A.all(g.side)) do if m.wh.unit == "genestealer" and m.creature.node ~= s.id then n = n + 1 end end
    if n >= 3 and seen(view, s, 700) >= 1 then return min(0.8, 0.3 + n / 15) end
  end,
})
W.skill("dominate", {
  aim = "enemy", range = 260, cooldown = 25,
  can = function(_, _, _, target) return soldier(target) end,
  run = function(s, x, y, target) return act(s, K.MOVE.dominate, x, y, target, true) end,
  want = function(g, view)
    local _, foe, worth = seen(view, leader(g), 240, function(e) return soldier(e) and e.wh and A.unit(e) and (A.unit(e).cost or 1) end)
    if foe then return min(0.8, 0.3 + worth / 60), foe.x, foe.y, foe end
  end,
})

-- Neurotyrant. --------------------------------------------------------------------------------------------------------
W.trait("neurotyrant", {})
W.skill("relay", {
  aim = "none", cooldown = 45,
  can = function(s) return W.synapse.relay(s, true) end,
  run = function(s) return act(s, K.MOVE.relay) end,
  want = function(g) if W.synapse.relay(leader(g), true) then return 0.6 end end,
})
W.skill("pulse", {
  aim = "none", cooldown = 45, reach = function() return PULSE.radius end,
  run = function(s) return act(s, K.MOVE.pulse) end,
  want = function(g, view)
    local n = seen(view, leader(g), PULSE.radius)
    if n >= 3 then return min(0.9, n / 7) end
  end,
})
Creatures.on("move_contact", function(s, move, victims)
  if not (s.wh and ours(s)) then return end
  if move == "dominate" then
    for _, v in ipairs(victims) do
      if soldier(v) and v.wh and A.fit(v) then
        own(v).dominated = W.now() + DOMINATE
        S.blind(v, DOMINATE)
        A.busy(v, DOMINATE)
        QM.AI.clear(v)
      end
    end
  elseif move == "pulse" then
    local list = {}
    A.near(s.x, s.y, PULSE.radius, function(m)
      if m.wh then list[#list + 1], m.wh.deaf = m, W.now() + PULSE.pins end
    end, W.other(s.faction))
    K.cow(list, PULSE.pins)
    own(s).pulsed = W.now()
  end
end, OWNER)
-- One who is dominated does nothing at all.
W.every(0.1, function()
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(W.side(W.other(side)).army == "tyranids" and A.all(side) or {}) do
      local o = s.wh and s.wh.swarm
      if o and on(o.dominated) then s.aim, s.targetx, s.targety, s.actionTimer = 0, s.x, s.y, max(s.actionTimer, 0.3) end
    end
  end
end, OWNER)

-- Wounds. -------------------------------------------------------------------------------------------------------------
-- `sure` keeps Modular Creatures from working a lethal wound out again after this.
local TAKES = { shot = true, melee = true, blast = true, vehicle_gun = true }        -- what a guard can step into the way of
local function none(source)
  source.sure = true
  return 0
end
QM.Damage.on(function(s, amount, source)
  local by = source.by
  local o, b = s.wh and s.wh.swarm, by and by ~= s and by.wh and by.wh.swarm
  if b and source.kind == "melee" and by.creature then
    if on(b.taught) then amount = amount * (TAUGHT[by.wh.unit] or 1) end
    if on(b.rage) and by.wh.unit == "tyrant_guard" then amount = amount * SHIELD.harder end
  end
  if not (o and s.creature) or amount <= 0 then return amount end
  -- He strikes first, whoever comes at him.
  if on(o.whip) and source.kind == "melee" and by and by.weapon and by ~= s and not source.whip then
    o.lashed = { x = by.x, y = by.y, at = W.now() }
    A.hurt(by, WHIP.damage[1] + chance(WHIP.damage[2] - WHIP.damage[1]), { kind = "melee", by = s, weapon = "wh_lash_whip", whip = true })
    if not A.fit(by) then return none(source) end
  end
  if s.wh.unit == "tyrant_guard" then
    local move = Creatures.busy(s) == "shieldwall" and s.creature.move
    if move and move.phase == "act" and Creatures.side_of(s, source) == "front" then return none(source) end
  elseif TAKES[source.kind] and not source.sure and (A.unit(s).node or s.wh.commander) then
    local guard = guard_of(s)
    if guard then
      A.hurt(guard, amount, { kind = source.kind, by = by, weapon = source.weapon, pen = 3, paced = true })
      return none(source)
    end
  end
  return amount
end, OWNER)

-- How it looks. -------------------------------------------------------------------------------------------------------
local g_ = love.graphics
local VIOLET, GREEN = K.VIOLET, K.GREEN
local STEEL = { 0.75, 0.88, 1 }
S.draws[#S.draws + 1] = function(s, o, r, now)
  local h, unit = s.creature.h, s.wh.unit
  if unit == "hive_guard" and Creatures.busy(s) == "dig_in" then
    -- Earth thrown up in front of it.
    for i = -3, 3 do
      local a = h + i * 0.28
      g_.setColor(0.3, 0.23, 0.15, 0.9)
      g_.circle("fill", s.x + cos(a) * r * 1.2, s.y + sin(a) * r * 1.2, 6 + (i % 2) * 2)
      g_.setColor(0.42, 0.33, 0.22, 0.9)
      g_.circle("fill", s.x + cos(a) * r * 1.2 - 1, s.y + sin(a) * r * 1.2 - 2, 4)
    end
  elseif unit == "tyrant_guard" then
    local move = Creatures.busy(s) == "shieldwall" and s.creature.move
    if move and move.phase == "act" then
      g_.setLineWidth(4)
      K.arc(STEEL, 0.75, s, r * 1.25, h - 0.9, h + 0.9)
      g_.setLineWidth(1.5)
      K.arc(STEEL, 0.4, s, r * 1.45, h - 0.9, h + 0.9)
    end
    if on(o.rage) then K.arc(K.RED, 0.8, s, r * 1.1, now * 4, now * 4 + 4) end
  elseif unit == "neurolictor" then
    g_.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.16 + 0.06 * sin(now * 2))
    g_.circle("line", s.x, s.y, HUSH)
  end
  if on(o.whip) then
    g_.setLineWidth(2)
    for i = 0, 1 do
      local a = now * 7 + i * pi
      local px, py = s.x, s.y
      g_.setColor(0.75, 0.35, 0.4, 0.85)
      for k = 1, 7 do
        local x, y = s.x + cos(a - k * 0.22) * k * 6, s.y + sin(a - k * 0.22) * k * 6
        g_.line(px, py, x, y)
        px, py = x, y
      end
    end
    if o.lashed and now - o.lashed.at < 0.25 then g_.line(s.x, s.y, o.lashed.x, o.lashed.y) end
    g_.setLineWidth(1.5)
  end
  if on(o.leading) then K.arc(GREEN, 0.8, s, r * 1.2, -pi / 2, -pi / 2 + 2 * pi * (o.leading - now) / LEAD.lasts) end
  if o.pulsed and now - o.pulsed < 1 then
    g_.setLineWidth(6 * (1 - now + o.pulsed) + 1)
    g_.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.8 * (1 - now + o.pulsed))
    g_.circle("line", s.x, s.y, max(1, PULSE.radius * sqrt(now - o.pulsed)))
    g_.setLineWidth(1.5)
  end
end
-- Over whoever it was done to.
S.grounds[#S.grounds + 1] = function(now)
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(W.side(W.other(side)).army == "tyranids" and A.all(side) or {}) do
      local o = s.wh and s.wh.swarm
      if o and (side == "allied" or s.flagged > 0) then
        local y = s.y - 24
        if on(o.dominated) or on(o.blind) then
          -- An eye.
          g_.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.95)
          g_.setLineWidth(1.5)
          g_.ellipse("line", s.x, y, 9, 5)
          g_.circle("fill", s.x, y, on(o.dominated) and 3.5 or 2)
        end
        if on(o.dominated) then for i = 0, 2 do K.arc(VIOLET, 0.7, s, 15, i * 2.1 + now, i * 2.1 + now + 1.2) end
        elseif on(o.terror) then
          g_.setColor(1, 0.3, 0.25, 0.9)
          g_.rectangle("fill", s.x - 1.5, y - 8, 3, 9)
          g_.rectangle("fill", s.x - 1.5, y + 3, 3, 3)
        end
      end
    end
  end
end
