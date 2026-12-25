-- Equipment and gifts that do more than change a number of whoever has them. They join M.PERKS, whose keys stand above it.
-- soldier.wh.carries is what he can use of them, as skills. clear_eyes: smoke doesn't stop his sight.
local W = MnB40k
local A, G, V = W.army, W.groups, W.vehicles
local M = W.campaign_battle
local kit, C, P = M.kit, W.conditions.kit, M.PERKS
local OWNER = W.id("campaign_kit")
local max, min, pi = math.max, math.min, math.pi
local rng = W.rng("campaign_kit")
local apart = kit.apart

-- The numbers the texts leave open. Distances in pixels, times in seconds. ----------------------------------------------
local FLAG = { near = 250, wide = 500, morale = 0.25, seen = 700, shoot = 5 }          -- near: what it does anyway, guard_support.lua
local AUGUR = { sees = 350, heard = 260 }
local EARS = 320
local BACK = 450
local SATCHEL = { reach = 350, slower = 0.85, near = 38, fuse = 5, r = 130, hurts = 160, one_in = 6 }
local SWORD = { near = 260, one_in = 50, lasts = 8 }
local BOOTS = 500
local HORN = 8
local RING = 200
local TEEF = 3
local LAST = 10
local BIG = 1.25
local HANDS = 130                      -- how near to a vehicle somebody quick has to be to help with it

local function carries(s, id)
  local own = s and s.wh and kit.data() and kit.sheet(s)
  return own ~= nil and own ~= false and (own.kit == id or own.gift == id)
end
local function can_use(s, id)
  s.wh.carries = s.wh.carries or {}
  for _, had in ipairs(s.wh.carries) do if had == id then return end end
  table.insert(s.wh.carries, id)
end
kit.can_use = can_use
local function used(s, id)
  for i, had in ipairs(s.wh.carries or {}) do if had == id then table.remove(s.wh.carries, i) return end end
end
local function show_near(s, x, y, reach)
  A.near(x, y, reach, function(e) C.show(s.faction, e, 1.5) end, W.other(s.faction))
end
local function near_foe(s, reach)
  local best, least
  A.near(s.x, s.y, reach, function(e, d) if not least or d < least then best, least = e, d end end, W.other(s.faction))
  return best
end

-- The Guard's. ----------------------------------------------------------------------------------------------------------
P.master_crafted_lasgun = {}
local through = A.through
function A.through(armour, source)
  if armour > 0 and source.kind == "shot" and carries(source.by, "master_crafted_lasgun") then armour = armour - 1 end
  return through(armour, source)
end
P.refractor_field = {
  hold = function() return "glows" end,
  hurt = function(_, amount, source) return source.kind == "shot" and rng(5) == 1 and 0 or amount end,
}
P.regimental_standard = {
  tick = function(s, dt)
    -- As much for those further away as for the ones round him.
    A.near(s.x, s.y, FLAG.wide, function(m, d)
      if d > FLAG.near and m.wh and m.morale > 0 and m.morale < min(50, m.maxMorale) then m.morale = m.morale + FLAG.morale * dt end
    end, s.faction)
    local n = 0
    A.near(s.x, s.y, FLAG.seen, function(e)
      if n < FLAG.shoot and e.targetPointer ~= s.id and QM.AI.sees(e, s) then
        n = n + 1
        if e.creature then e.creature.foe = s.id else QM.AI.target(e, s) end
      end
      return n >= FLAG.shoot
    end, W.other(s.faction))
  end,
}
P.augur_array = { tick = function(s)
  show_near(s, s.x, s.y, AUGUR.sees)
  A.near(s.x, s.y, AUGUR.heard, function() C.show(W.other(s.faction), s, 1.5) return true end, W.other(s.faction))
end }
P.bionic_eye = {
  morale = 0.9, hold = function() return kit.night() and "bionic_eye" end,
  enter = function(s) s.wh.clear_eyes = true end,
}
P.old_family_sword = { tick = function(s)
  if A.busy(s) or s.pinned == 1 or s.creature or rng(SWORD.one_in) > 1 then return end
  local foe = near_foe(s, SWORD.near)
  if not foe or not QM.AI.sees(s, foe) then return end
  if W.guard.guard(s) then W.guard.charge(s, SWORD.lasts, SWORD.near, { fast = true })
  else
    A.busy(s, SWORD.lasts / 2)
    QM.AI.move(s, foe.x, foe.y, true)
  end
  if s.faction == "allied" or s.flagged > 0 then floatyText(s, "He can't wait") end
end }
local blade = W.shots.blade
function W.shots.blade(s) return carries(s, "old_family_sword") and "wh_power_sword" or blade(s) end

-- The satchel: he walks there, puts it down and gets away. One that is shot goes off where it is.
local function blow(side, x, y)
  createExplosion(W.id("card_basilisk"), x, y)
  player.explosions[#player.explosions].qmSide = side
  A.near(x, y, SATCHEL.r, function(e, d) A.hurt(e, SATCHEL.hurts * (1 - d / SATCHEL.r * 0.7), { kind = "blast", pen = 3 }) end)
  for _, v in ipairs({ unpack(player.deployedVehicles) }) do
    if v.wh and V.unit(v) and v.dead ~= 1 and apart(v, { x = x, y = y }) < SATCHEL.r then V.hurt(v, SATCHEL.hurts * 2, { kind = "blast", pen = 3, x = x, y = y }) end
  end
  for _, o in ipairs(QM.Map.occupied()) do
    local b = o[1]
    if o[2] == "building" and x > b[1] - 60 and x < b[3] + 60 and y > b[2] - 60 and y < b[4] + 60 then
      QM.Map.remove(o[3])
      A.near((b[1] + b[3]) / 2, (b[2] + b[4]) / 2, max(b[3] - b[1], b[4] - b[2]) / 2, function(e)
        if e.x > b[1] and e.x < b[3] and e.y > b[2] and e.y < b[4] then A.hurt(e, SATCHEL.hurts, { kind = "crushed", pen = 3 }) end
      end)
      QM.Map.place("rubble", (b[1] + b[3]) / 2, (b[2] + b[4]) / 2, { id = W.id("satchel") })
      break
    end
  end
end
local function shoulder(s)
  if s.wh.satchel then return end
  s.wh.satchel, s.speed = true, s.speed * SATCHEL.slower
  can_use(s, "demolition_satchel")
end
P.demolition_satchel = { enter = shoulder }
W.skill("demolition_satchel", {
  name = "Demolition Satchel", text = "He walks there, puts the charges down and gets away. After five seconds they bring down the building next to them.",
  use = 1, aim = "ground", range = SATCHEL.reach, cooldown = 1, level = 1,
  can = function(s) return s.wh.satchel == true end,
  run = function(s, x, y)
    s.wh.lays = { x = x, y = y, till = W.now() + 15 }
    A.busy(s, 15)
    QM.AI.move(s, x, y, true)
  end,
})
local function rid_of(s)
  s.wh.satchel, s.speed = nil, s.speed / SATCHEL.slower
  used(s, "demolition_satchel")
end
W.every(0.25, function()
  if not kit.data() then return end
  for _, s in ipairs(A.all("allied")) do
    local j = s.wh.lays
    if j and (apart(s, j) < SATCHEL.near or W.now() > j.till) then
      s.wh.lays, s.wh.busy = nil, nil
      if W.now() <= j.till then
        local st = kit.state()
        st.charges = st.charges or {}
        table.insert(st.charges, { x = s.x, y = s.y, side = s.faction, at = W.now() + SATCHEL.fuse })
        rid_of(s)
        QM.AI.move(s, max(60, s.x - 260), s.y, true)
        A.busy(s, SATCHEL.fuse - 1)
        QM.Sounds.play("tntPlace", 0.6)
      end
    end
  end
  local list = W.state.campaign and W.state.campaign.charges or {}
  for i = #list, 1, -1 do
    local c = list[i]
    if W.now() >= c.at then
      table.remove(list, i)
      blow(c.side, c.x, c.y)
    end
  end
end, OWNER)
QM.Damage.on(function(s, amount, source)
  if amount > 0 and s.wh and s.wh.satchel and source.kind == "shot" and source.by and source.by ~= s and rng(SATCHEL.one_in) == 1 then
    rid_of(s)
    local st = kit.state()
    st.charges = st.charges or {}
    table.insert(st.charges, { x = s.x, y = s.y, side = s.faction, at = W.now() })
  end
end, OWNER)
-- The one that a site gives you for nothing: somebody who works with such things has it, or else whoever leads the first group.
W.on("battle_start", function(fresh)
  if not fresh or not kit.data() then return end
  for _, m in ipairs(M.all("item", "allied")) do
    if m.n == "demolition_satchel" then
      local best
      for _, g in ipairs(G.all("allied")) do
        for _, s in ipairs(g.kind ~= "vehicle" and G.men(g) or {}) do
          local able = s.wh.unit == "combat_engineer" or s.wh.unit == "breacha_boy"
          if not s.wh.satchel and not (s.creature and A.unit(s).monster) and (not best or able and best.wh.unit ~= s.wh.unit) then best = s end
          if able then break end
        end
      end
      if best then shoulder(best) end
    end
  end
end, OWNER)

-- The Orks'. ------------------------------------------------------------------------------------------------------------
P.attack_squig = { joined = function(s, g)
  local pet = A.spawn("squig_herd", s.faction, s.x + 26, C.on_map(s.y + 16), { origin = s.wh.army == "orks" and s.wh.origin or nil })
  if not pet then return end
  pet.wh.orks = { pet = { what = "friend" } }                  -- it doesn't bite its own
  G.join(g, pet)
end }
P.mega_boots = { tick = function(s, dt)
  if s.moving ~= 1 then return end
  A.trait("breacha_boy").tick(s, dt)
  A.near(s.x, s.y, BOOTS, function() C.show(W.other(s.faction), s, 2) return true end, W.other(s.faction))
end }
P.da_biggest_hat = { enter = function(s) if W.orks.ork(s) then W.orks.own(s).hat = true end end }
P.grot_with_a_tray = {
  enter = function(s) s.wh.tray, s.wh.quick = true, "tray" end,
  hurt = function(s, amount, source)
    if not s.wh.tray or source.kind ~= "shot" or amount <= 0 then return amount end
    s.wh.tray = nil
    if s.faction == "allied" or s.flagged > 0 then
      spawnBlood({ x = s.x - 14, y = s.y + 40 })
      floatyText(s, "The Grot has got it")
    end
    return 0
  end,
}
P.big_horn = { tick = function(s)
  local g = G.of(s)
  if not g or g.leader ~= s.id then return end
  if g.mob then g.mob.hears, g.mob.argue, g.mob.deaf = true, nil, nil end
  local o = g.order
  if o and s.wh.blew ~= o.x + o.y then
    s.wh.blew = o.x + o.y
    C.show(W.other(s.faction), s, HORN)
    C.alarm(W.other(s.faction), s.x, s.y, 1)
    QM.Sounds.play("infantryWhistle1", 0.5)
  end
end }
-- An officer who has found one is heard as far.
local reach = W.guard.reach
function W.guard.reach(s) return carries(s, "big_horn") and 1e5 or reach(s) end
P.gob_ring = { tick = function(s)
  A.near(s.x, s.y, RING, function(m)
    if W.orks.small(m) then m.morale, m.retreating, m.wh.orks = max(m.morale, m.maxMorale), 0, m.wh.orks or {} m.wh.orks.ran = nil end
  end, s.faction)
end }
P.somebodys_teef = { enter = function(s) can_use(s, "somebodys_teef") end }
W.skill("somebodys_teef", {
  name = "Somebody's Teef", text = "Spends them: you have three more to pay support cards with. Their owner may come to get them back.",
  use = 1, aim = "none", cooldown = 1, level = 1,
  run = function(s)
    W.cards.gain(s.faction, TEEF, s.x, s.y)
    kit.mark(s, "spent")
    used(s, "somebodys_teef")
  end,
})

-- What only one of yours has. -------------------------------------------------------------------------------------------
-- The game doesn't say where a shot hits, so it is the first one that would have been worst: any that is lethal or takes a third of him.
P.thick_skull = { hurt = function(s, amount, source)
  if s.wh.skull or not (source.kind == "shot" or source.kind == "vehicle_gun" or source.kind == "melee") or not (source.lethal or amount >= s.maxHealth / 3) then return amount end
  s.wh.skull = true
  if s.faction == "allied" then floatyText(s, "Right on the head") end
  return 0
end }
P.long_memory = { deal = function(victim, amount)
  local unit = victim.wh and A.unit(victim)
  return unit and (victim.wh.commander or unit.commands) and amount * BIG or amount
end }
P.light_sleeper = { tick = function(s)
  local g = G.of(s)
  local x, y = nil, nil
  if g then x, y = G.centre(g) end
  show_near(s, x or s.x, y or s.y, BACK)
end }
P.steady_hands = { enter = function(s) s.wh.quick = "hands" end }
P.good_ears = { tick = function(s) show_near(s, s.x, s.y, EARS) end }
P.last_word = { tick = function(s)
  if s.wh.last_word and W.now() >= s.wh.last_word then
    s.wh.last_word, s.wh.had_it = nil, true
    s.health = min(s.health, 5)                                -- down, as after any wound
  end
end }
--- What should have put him down doesn't yet: from now on he fights for ten seconds, and then he falls.
function M.last_word(s, amount)
  if s.wh.had_it or s.wh.last_word or s.health - amount > 10 then return amount end
  s.wh.last_word = W.now() + LAST
  if s.faction == "allied" then floatyText(s, "Not yet") end
  return max(0, s.health - 11)
end

-- Quick hands: a reload takes half as long, and so does a repair they help with.
W.every(0, function(dt)
  if not kit.data() then return end
  for _, s in ipairs(A.all("allied")) do
    if s.wh.quick and s.state:find("^reload") and (s.wh.quick ~= "tray" or s.wh.tray) then s.stateTimer, s.actionTimer = s.stateTimer - dt, s.actionTimer - dt end
  end
end, OWNER)
local repair = V.repair
function V.repair(v, amount)
  local quick = false
  if kit.data() then A.near(v.x, v.y, HANDS, function(s) quick = s.wh and s.wh.quick == "hands" return quick end, v.faction) end
  return repair(v, quick and amount * 2 or amount)
end

-- Whoever hates an army shoots at it, whatever he has been told.
P.hates_orks.tick = function(s, _, own)
  local g = G.of(s)
  if not g or g.fire == "will" or s.targetPointer == 0 then return end
  local e = A.by_id(s.targetPointer)
  if e and e.wh and e.wh.army == own.hates then s.wh.defies = W.now() + 1 end
end
-- A Priest who has found his faith again: those round him get their courage back sooner.
W.every(1, function(dt)
  if not kit.data() then return end
  for _, s in ipairs(A.all("allied")) do
    local own = kit.sheet(s)
    if own and own.faith then
      A.near(s.x, s.y, 200 * own.faith, function(m) if m.morale > 0 and m.morale < m.maxMorale then m.morale = min(m.maxMorale, m.morale + (own.faith - 1) * 3 * dt) end end, "allied")
    end
    -- One that doesn't always obey goes off by itself now and then.
    local g = own and own.wild and G.of(s)
    if g and W.now() >= (s.wh.whim or 20) then
      s.wh.whim = W.now() + 18
      local foe = rng(3) == 1 and near_foe(s, 1500)
      if foe then
        C.order(g, { attack = foe })
        C.keep(g, 8)
        floatyText(s, "It doesn't listen")
      end
    end
  end
end, OWNER)

W.on("ready", function()
  QM.Camera.on_map(function()
    if not kit.data() then return end
    local g = love.graphics
    for _, s in ipairs(A.all("allied")) do
      if s.wh.tray then C.figure("gretchin", nil, s.id, "idle", s.x - 14, s.y + 40, s.rotation + pi / 2) end
      if s.wh.satchel then
        g.setColor(0.32, 0.27, 0.16)
        g.rectangle("fill", s.x - 5, s.y - 4, 11, 9)
        g.setColor(0.8, 0.15, 0.1)
        g.rectangle("fill", s.x - 2, s.y - 4, 3, 9)
      end
    end
    for _, c in ipairs(W.state.campaign and W.state.campaign.charges or {}) do
      g.setColor(0.32, 0.27, 0.16)
      g.rectangle("fill", c.x - 9, c.y - 7, 18, 14)
      g.setColor(1, 0.2, 0.1, (W.now() * 3) % 1 > 0.5 and 1 or 0.3)
      g.circle("fill", c.x, c.y, 4)
    end
    g.setColor(1, 1, 1)
  end, OWNER)
end, OWNER)
