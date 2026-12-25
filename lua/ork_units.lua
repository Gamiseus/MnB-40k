-- What each kind of Ork can do: traits and skills. How they behave in a mob is in orks.lua.
-- What the reinforcements can do is in ork_reinforcements.lua.
-- A trait says to a mob: charge (how far off he runs at an enemy), stops (he stands still to shoot), small (a Grot: no blows,
-- no job, no itch), ambitious, loyal, unchallenged, sly (his itch doesn't show), minds_grots, uncounted (he doesn't make a mob bigger), bites (small, and as good as the others hand to hand), and place(s, m, list, i, foe).
local W = MnB40k
local A, O = W.army, W.orks
local own, crowd, say, pose, face, distance, chance = O.own, O.crowd, O.say, O.pose, O.face, O.distance, O.chance
local atan2, cos, sin, sqrt, min, max, floor, pi = math.atan2, math.cos, math.sin, math.sqrt, math.min, math.max, math.floor, math.pi
local OWNER = W.id("ork_units")

-- The numbers. ----------------------------------------------------------------------------------------------------------
local HIP = { chance = 0.5, goffs = 0.12, hits = 0.12 }            -- shots on the move: in half a second, for a Goff, and how many hit
local HIDE = { again = 8 }                                         -- seconds after an attack until a Kommando is unseen again
local BEAST = { big = 300, more = 1.5, every = 1.5 }               -- from how much health on something is a beast, and what he does to it more
local BRAG = { skill = 2, most = 20 }
local DOK = { near = 130, heals = 1 }                              -- in a second
local MEK = { near = 130, mends = 2.5 }
local WEIRD = { from = 60, burst = 0.04, near = 130, hurts = 70 }  -- the bar from which it shows; in a second at 100; how far and how much
local ARGUE_OVER_TANKS = { itch = 80, near = 350, warn = 3 }

local function foes(view, x, y, reach)
  local best, least
  for _, e in ipairs(view.seen) do
    local d = sqrt((e.x - x) ^ 2 + (e.y - y) ^ 2)
    if d <= reach and (not least or d < least) then best, least = e, d end
  end
  return best, least
end
local function vehicle_near(x, y, reach, side, fits)
  local best, least
  for _, v in ipairs(player.deployedVehicles) do
    local d = sqrt((v.x - x) ^ 2 + (v.y - y) ^ 2)
    if v.dead ~= 1 and v.health > 0 and d <= reach and (not side or v.faction == side) and (not least or d < least)
      and (v.faction == "allied" or (v.flagged or 0) > 0 or side == "axis" and d < 500) and (not fits or fits(v)) then best, least = v, d end
  end
  return best, least
end
local function leader(g) return g.leader and A.by_id(g.leader) end
-- Where three or more of them stand close together and none of ours, for the machine.
local function bunched(g, view, reach, from)
  local s = from or leader(g)
  local best, x, y = 0, nil, nil
  for _, e in ipairs(s and view.seen or {}) do
    if distance(s, e) <= reach then
      local n = 0
      A.near(e.x, e.y, 80, function(o) n = n + (o.faction == g.side and -5 or 1) end)
      if n > best then best, x, y = n, e.x, e.y end
    end
  end
  if best >= 3 then return best / 6, x, y end
end
local function puff(x, y, n)
  for _ = 1, n do QM.Particles.spawn("wh_smoke", x + chance(30) - 15, y + chance(30) - 15) end
end

-- Traits. ---------------------------------------------------------------------------------------------------------------
-- After a few kills a Boy is larger, tougher and louder. The pack has the numbers.
local function grows(s)
  local g = W.units.slugga_boy.grows
  if own(s).grown or s.wh.kills < g.kills then return end
  own(s).grown = true
  O.grow(s, g.hp, g.scale - A.unit(s).scale)
  say(s, "grown")
end
W.trait("slugga_boy", { charge = 380, on_kill = grows })
-- In front, where the shots come from.
W.trait("eavy_boy", {
  charge = 300, on_kill = grows,
  place = function(s, m, _, _, foe)
    if not foe or m.going then return end
    local d, k = max(1, distance(m.spot, foe)), (s.id % 7 - 3) * 22
    local dx, dy = (foe.x - m.spot.x) / d, (foe.y - m.spot.y) / d
    local front = 18 * sqrt(m.n) + 14
    return m.spot.x + dx * front - dy * k, max(25, min(QM.Camera.height() - 25, m.spot.y + dy * front + dx * k))
  end,
})

-- From the hip, while he walks: a lot of noise, and now and then a hit.
local function hip(s)
  if s.moving ~= 1 or A.busy(s) or s.pinned == 1 or s.weapon.ammo <= 0 or chance() > (s.wh.origin == "goffs" and HIP.goffs or HIP.chance) then return end
  local foe = O.nearest_foe(s, s.faction, s.weapon.range)
  if not foe or not QM.AI.sees(s, foe) then return end
  local x, y = s.targetx, s.targety
  for _ = 1, chance(3) do
    if A.fit(foe) then O.bang(s, foe, chance() < HIP.hits) end
  end
  s.weapon.ammo = max(0, s.weapon.ammo - 2)
  -- He doesn't stop for it.
  s.state, s.stateTimer, s.actionTimer, s.targetx, s.targety = "idle", 0.1, 0.1, x, y
end
W.trait("shoota_boy", { every = 0.5, tick = hip, on_kill = grows })

-- Behind the nearest bigger Ork, as seen from the enemy. Without a Runtherd he runs when one comes close.
W.trait("gretchin", {
  small = true,
  place = function(s, m, _, _, foe)
    if not foe then return end
    local herd
    A.near(s.x, s.y, 300, function(o) herd = O.trait(o).minds_grots or false return herd end, s.faction)
    O.buff(s, "steady_grots", herd or false)
    -- Once he runs he keeps further away, or he would come straight back.
    -- The more morale he has for one of his kind, the closer they may come.
    if not herd and distance(s, foe) < (own(s).ran and 260 or 170) * A.unit(s).morale / max(1, s.maxMorale) then
      local d = max(1, distance(s, foe))
      if not own(s).ran then
        own(s).ran = true
        say(s, "eek")
      end
      return s.x + (s.x - foe.x) / d * 160, max(25, min(QM.Camera.height() - 25, s.y + (s.y - foe.y) / d * 160))
    end
    own(s).ran = nil
    local big, least
    A.near(s.x, s.y, 220, function(o, d)
      if O.ork(o) and not O.small(o) and (not least or d < least) then big, least = o, d end
    end, s.faction)
    if not big or distance(m.spot, big) > 350 then return end
    local d = max(1, distance(big, foe))
    local side = (s.id % 5 - 2) * 9
    return big.x + (big.x - foe.x) / d * 26 - (big.y - foe.y) / d * side, big.y + (big.y - foe.y) / d * 26 + (big.x - foe.x) / d * side
  end,
})

-- Vehicles and beasts first, and worse for them.
W.trait("beast_snagga", {
  charge = 420, on_kill = grows, every = 0.5,
  prey = function(s, reach)
    return vehicle_near(s.x, s.y, reach + 200, W.other(s.faction))
      or O.nearest_foe(s, s.faction, reach + 200, function(e) return e.maxHealth >= BEAST.big end) or O.nearest_foe(s, s.faction, reach)
  end,
  tick = function(s)
    local v = not A.busy(s) and s.pinned == 0 and vehicle_near(s.x, s.y, 75, W.other(s.faction))
    if not v or W.now() < (own(s).hacked or 0) then return end
    own(s).hacked = W.now() + BEAST.every
    face(s, v)
    pose(s, "attack2", 0.5)
    createExplosion(W.id("chop_at_a_vehicle"), v.x, v.y)
  end,
})

W.trait("nob", { charge = 300, ambitious = true })
W.trait("warboss", { charge = 340, ambitious = true })
W.trait("meganob", { charge = 260, unchallenged = true, loyal = true })
W.trait("runtherd", { charge = 120, minds_grots = true, loyal = true })

-- Unseen among trees, in ruins and behind cover, until he attacks.
local function hidden_place(s)
  if underTree(s) or QM.Map.in_building(s.x, s.y) then return true end
  for _, g in ipairs(player.groundType) do
    if (g.cover or 0) > 0 and g.radius ~= 0 and (g.x - s.x) ^ 2 + (g.y - s.y) ^ 2 < g.radius ^ 2 then return true end
  end
  return false
end
W.trait("kommando", {
  charge = 160, sly = true, loyal = true, every = 1,
  tick = function(s) O.buff(s, "ork_hidden", not O.fighting(s, HIDE.again) and hidden_place(s)) end,
  on_hit = function(s) O.buff(s, "ork_hidden", false) end,
})
QM.Events.on("soldier_fired", function(s) if O.ork(s) and own(s).buffs and own(s).buffs.ork_hidden then O.buff(s, "ork_hidden", false) end end, OWNER)

-- Rows of five, dressed to the right. They think they're soldiers.
W.trait("stormboy", {
  charge = 260,
  place = function(_, m, list, i)
    local row, file = floor((i - 1) / 5), (i - 1) % 5
    local rows = math.ceil(#list / 5)
    return m.spot.x + (row - (rows - 1) / 2) * 40, m.spot.y + (file - 2) * 32
  end,
})

local function enjoys(s, victim, source) if source.kind == "shot" then O.enjoys_it(s, victim) end end
W.trait("loota", { stops = true, loyal = true, on_kill = enjoys })
W.trait("flash_git", {
  stops = true,
  on_kill = function(s, victim, source)
    local o = own(s)
    if (o.brag or 0) < BRAG.most then
      o.brag, s.skill = (o.brag or 0) + BRAG.skill, s.skill + BRAG.skill
    end
    say(s, "brag")
    enjoys(s, victim, source)
  end,
})

-- He aims at a vehicle when there is one, and that is the answer.
local function busts(s)
  local v = vehicle_near(s.x, s.y, 520, W.other(s.faction), function(v) return not (v.wh and v.wh.disabled) end)
  if not v then return false end
  local o = QM.AI.order(s)
  if not (o and o.target == v) then QM.AI.target(s, v) end
  return true
end
-- Vehicles first. With nothing to shoot at, one of ours will do.
W.trait("tankbusta", {
  stops = true, loyal = true, every = 1,
  tick = function(s)
    if A.busy(s) or s.pinned == 1 then return end
    if busts(s) then
      own(s).fancies = nil
      return
    end
    local g = O.mob_of(s)
    local o = own(s)
    if o.fancies then
      local mine = vehicle_near(s.x, s.y, ARGUE_OVER_TANKS.near, s.faction)
      if not mine or not g or g.itch < ARGUE_OVER_TANKS.itch then o.fancies = nil
      elseif W.now() >= o.fancies then
        o.fancies = nil
        g.itch = 30
        O.rokkit(s, mine.x + chance(80) - 40, mine.y + chance(80) - 40)
      else face(s, mine) end
    elseif g and g.itch >= ARGUE_OVER_TANKS.itch and O.contact(s.faction) == nil and chance(12) == 1
      and vehicle_near(s.x, s.y, ARGUE_OVER_TANKS.near, s.faction) then
      o.fancies = W.now() + ARGUE_OVER_TANKS.warn
      say(s, "shiny", true)
    end
  end,
})
function O.rokkit(s, x, y)
  face(s, { x = x, y = y })
  pose(s, "aim", 0.6)
  QM.Ordnance.launchFlat(s, QM.Ordnance.byId[W.id("rokkit_launcha")], x, y)
end

-- He treats whoever is hurt worst near him, also while they fight.
W.trait("painboy", {
  charge = 60, loyal = true, every = 1,
  tick = function(s, dt)
    if A.busy(s) then return end
    local worst, share = nil, 0.95
    A.near(s.x, s.y, DOK.near, function(o) if O.ork(o) and o.health / o.maxHealth < share then worst, share = o, o.health / o.maxHealth end end, s.faction)
    if not worst then return end
    A.heal(worst, DOK.heals * dt)
    own(s).treats = { id = worst.id, till = W.now() + 1.2 }
  end,
})
W.trait("mek", {
  stops = true, loyal = true, every = 1, on_kill = enjoys,
  tick = function(s, dt)
    if A.busy(s) or O.fighting(s) then return end
    local v = vehicle_near(s.x, s.y, MEK.near, s.faction, function(o) return o.health < o.maxHealth end)
    if not v then return end
    if not W.vehicles.repair(v, MEK.mends * dt) then v.health = min(v.maxHealth, v.health + MEK.mends * dt) end
    face(s, v)
    if chance(3) == 1 then QM.Sounds.play("repairSound", 0.4 * stepScale(v)) end
  end,
})

-- The louder they get, the more there is in his head.
local function burst(s)
  say(s, "pop", true)
  createExplosion(W.id("weirdboy_head"), s.x, s.y)
  A.near(s.x, s.y, WEIRD.near, function(o, d)
    if o ~= s then A.hurt(o, WEIRD.hurts * (1 - d / WEIRD.near * 0.6), { kind = "warp", by = s, pen = 3 }) end
  end)
  QM.Damage.kill(s, { kind = "warp" })
  crowd(s.faction).bar = min(crowd(s.faction).bar, 90)
end
W.trait("weirdboy", {
  loyal = true, every = 1,
  tick = function(s, dt)
    local c = crowd(s.faction)
    if c.waaagh or c.bar < 100 then own(s).brim = nil return end
    if not own(s).brim then
      own(s).brim = W.now()
      say(s, "brimming", true)
    elseif W.now() - own(s).brim > 4 and chance() < WEIRD.burst * dt then burst(s) end
  end,
})

QM.Damage.on(function(s, amount, source)
  local by = source.by
  if by and by.weapon and O.ork(by) and A.has(by, "beast_snagga") and s.maxHealth >= BEAST.big then return amount * BEAST.more end
end, W.id("ork_beasts"))

-- Skills. ---------------------------------------------------------------------------------------------------------------
local function mob_of(s)
  local g = O.mob_of(s)
  return g and g.leader == s.id and g or nil
end
W.skill("get_stuck_in", {
  use = 1, aim = "ground", cooldown = 20,
  can = function(s) return mob_of(s) ~= nil end,
  run = function(s, x, y)
    local g = mob_of(s)
    O.mob(g).deaf, O.mob(g).argue = nil, nil
    W.groups.order(g, { x = x, y = y, run = true })
    say(s, "charge", true)
    pose(s, "flare3", 0.8)
  end,
  want = function(g, view)
    local s = leader(g)
    local e, d = foes(view, s and s.x or 0, s and s.y or 0, 700)
    if e and d > 200 and #g.members >= 8 then return 0.6, e.x, e.y end
  end,
})
W.skill("oi_get_back_ere", {
  use = 1, aim = "none", cooldown = 15,
  can = function(s) return mob_of(s) ~= nil end,
  run = function(s)
    local g = mob_of(s)
    O.mob(g).off = nil
    W.groups.order(g, { x = s.x, y = s.y, run = true })
    g.mob.back, g.mob.spot = W.now() + 12, { x = s.x, y = s.y }
    for _, o in ipairs(O.list(g)) do if o ~= s then O.loose(o) end end
    say(s, "oi", true)
    pose(s, "flare3", 1)
  end,
  want = function(g)
    if g.mob and g.mob.off and #g.members < 8 then return 0.4 end
  end,
})
W.skill("krump", {
  use = 1, aim = "none", cooldown = 12,
  can = function(s) return mob_of(s) ~= nil and #mob_of(s).members > 1 end,
  run = function(s)
    local g = mob_of(s)
    -- Whoever is about to try something, or else the nearest.
    local who, least
    for _, t in ipairs(crowd(s.faction).acts) do
      local a = t.g == g.id and A.by_id(t.a)
      if a and a ~= s and A.fit(a) then who = a break end
    end
    for _, o in ipairs(who and {} or O.list(g)) do
      if o ~= s and (not least or distance(s, o) < least) then who, least = o, distance(s, o) end
    end
    if not who then return false end
    O.call_off(s.faction, g)
    g.itch, g.mob.off, g.mob.argue = 0, nil, nil
    local d = distance(s, who)
    if d > 60 then
      -- He runs him down first.
      local seconds = (d - 40) / 400
      O.loose(who)
      A.busy(who, seconds + 0.3)
      A.busy(s, seconds + 0.3)
      O.slide(s, (who.x - s.x) * (1 - 40 / d), (who.y - s.y) * (1 - 40 / d), seconds)
      W.after(seconds + 0.05, function() if A.fit(s) and A.fit(who) then O.krump(s, who) end end, "orks")
    else O.krump(s, who) end
    say(s, "krump", true)
  end,
  want = function(g) if g.itch >= 80 then return 0.5 end end,
})

local flying, squigs, bursts, fields = {}, {}, {}, {}

W.skill("smash_a_wall_or_bunker", {
  use = 1, aim = "ground", range = 220, cooldown = 15,
  run = function(s, x, y)
    own(s).smash = { x = x, y = y, till = W.now() + 6 }
    A.busy(s, 6)
    O.loose(s)
    O.go(s, x, y, true)
  end,
  want = function(g, view)
    local s = leader(g)
    local e = s and foes(view, s.x, s.y, 220)
    if e and QM.Map.in_building(e.x, e.y) then return 0.5, e.x, e.y end
  end,
})

W.skill("send_da_grots", {
  use = 1, aim = "ground", range = 900, cooldown = 20,
  can = function(s) return O.mob_of(s) ~= nil end,
  run = function(s, x, y)
    local n = 0
    for _, o in ipairs(O.list(O.mob_of(s))) do
      if O.small(o) then
        n = n + 1
        A.busy(o, 14)
        O.loose(o)
        O.go(o, x + chance(70) - 35, y + chance(70) - 35, true)
        own(o).sent = W.now() + 14
      end
    end
    if n == 0 then return false end
    say(s, "grots", true)
    pose(s, "flare3", 1)
  end,
  want = function(g, view)
    local s = leader(g)
    local e, d = foes(view, s and s.x or 0, s and s.y or 0, 700)
    if e and d > 150 then return 0.5, e.x, e.y end
  end,
})

-- An animal, or a Grot, that belongs to nobody's mob: it runs somewhere and does one thing.
local function let_loose(unit, s, more, beast)
  local dir = s.faction == "allied" and 1 or -1
  local pet = A.spawn(unit, s.faction, s.x + dir * 22, s.y + chance(20) - 10, { beast = beast })
  if not pet then return nil end
  own(pet).pet = more
  A.busy(pet, more.lasts)
  more.till = W.now() + more.lasts
  squigs[pet.id] = true
  return pet
end
W.skill("squig_hound", {
  use = 1, aim = "enemy", range = 700, cooldown = 30, level = 1,
  run = function(s, _, _, target)
    if not target then return false end
    local dog = let_loose("squig_herd", s, { what = "hound", prey = target.id, lasts = 25 }, "squig/hound")
    if dog then dog.speed, dog.maxHealth, dog.health = 150, 90, 90 end
    say(s, "fetch", true)
  end,
  want = function(g, view)
    local s = leader(g)
    local e = s and foes(view, s.x, s.y, 600)
    if e then return 0.45, e.x, e.y, e end
  end,
})

--- He throws one, with the wind-up. It leaves his hand after a second.
local function throws(id)
  return function(s, x, y)
    local round, had = QM.Ordnance.byId[W.id(id)], s.frags
    s.state, s.stateTimer, s.actionTimer, s.aim, s.pinned, s.fragx, s.fragy, s.grenadeType, s.frags =
      "fragThrow1", 0.4, 3, 0, 0, x, y, round.type, had + 1
    player.kitchenSink = 0                 -- the game lets an enemy throw a kitchen sink now and then, in place of what he holds
    A.busy(s, 1.6)
    -- Whoever is pinned, struck or turned to something else during the wind-up forgets the throw, and it is paid for: he throws then.
    W.after(1.2, function()
      if s.frags <= had or not A.fit(s) then return end
      for i, o in ipairs(player.deployedTroops) do if o == s then QM.Ordnance.throw(i, round, x, y) break end end
    end)
    O.loose(s)
    face(s, { x = x, y = y })
  end
end
W.skill("stikkbomb", {
  use = 3, aim = "ground", range = W.weapons.stikkbomb.range, cooldown = 40, level = 1,
  run = throws("stikkbomb"),
  want = function(g, view) return bunched(g, view, W.weapons.stikkbomb.range) end,
})
W.skill("distraction_grot", {
  use = 1, aim = "ground", range = 450, cooldown = 45, level = 2,
  run = function(s, x, y)
    local grot = let_loose("gretchin", s, { what = "bait", x = x, y = y, lasts = 14 })
    if grot then say(grot, "bait", true) end
  end,
  want = function(g, view)
    local s = leader(g)
    local e, d = foes(view, s and s.x or 0, s and s.y or 0, 600)
    if e and d > 200 then return 0.4, s.x + (e.x - s.x) * 0.5, min(QM.Camera.height() - 40, s.y + 160) end
  end,
})
-- From behind it's the end of nearly anybody.
W.skill("knife_from_behind", {
  use = 1, aim = "enemy", range = 260, cooldown = 25, level = 3,
  can = function(_, _, _, target) return target ~= nil and target.weapon ~= nil end,
  run = function(s, _, _, target)
    own(s).knife = { id = target.id, till = W.now() + 6 }
    A.busy(s, 6)
    O.loose(s)
  end,
  want = function(g, view)
    local s = leader(g)
    local e = s and foes(view, s.x, s.y, 240)
    if e then return 0.45, e.x, e.y, e end
  end,
})

-- Up, over and down again. A ring shows where, for the second it takes.
local LEAP = { time = 1, reach = 350, astray = 10, wide = 45, hurts = 40 }
local function leap(s, x, y, bomb)
  if chance(LEAP.astray) == 1 then
    local a = chance() * 2 * pi
    x, y = x + cos(a) * 170, y + sin(a) * 170
    say(s, "astray", true)
  end
  x, y = max(40, min(player.endLine + 300, x)), max(40, min(QM.Camera.height() - 40, y))
  A.busy(s, LEAP.time + 0.6)
  O.loose(s)
  flying[s] = { x0 = s.x, y0 = s.y, x1 = x, y1 = y, t = 0, bomb = bomb }
  face(s, { x = x, y = y })
  QM.Sounds.play("flamerStop", 0.6 * stepScale(s))
end
W.skill("rokkit_pack", {
  use = 5, aim = "ground", range = LEAP.reach, cooldown = 25, level = 1,
  run = function(s, x, y) leap(s, x + chance(60) - 30, y + chance(60) - 30) end,
  want = function(g, view)
    local s = leader(g)
    local e, d = foes(view, s and s.x or 0, s and s.y or 0, LEAP.reach)
    if e and d > 90 then return 0.7, e.x, e.y end
  end,
})
-- Over the spot, with a bomb for whoever stands there, and down on the other side.
W.skill("stikkbomb_while_flying", {
  use = 2, aim = "ground", range = LEAP.reach * 0.6, cooldown = 45, level = 2,
  run = function(s, x, y)
    local d = max(1, sqrt((x - s.x) ^ 2 + (y - s.y) ^ 2))
    local far = min(LEAP.reach, d + 130)
    leap(s, s.x + (x - s.x) / d * far, s.y + (y - s.y) / d * far, { x = x, y = y })
  end,
  want = function(g, view) return bunched(g, view, LEAP.reach * 0.6) end,
})

-- Everything at once, at one target.
-- sure: how good his aim is, and then he doesn't change to somebody else.
local function open_up(s, target, n, every, cool, sure)
  bursts[s] = { target = target, left = n, every = every, t = 0, cool = cool, sure = sure }
  A.busy(s, n * every + 0.5)
  O.loose(s)
end
local function gunner_wants(reach)
  return function(g, view)
    local s = leader(g)
    local e = s and foes(view, s.x, s.y, reach)
    if e then return 0.55, e.x, e.y, e end
  end
end
W.skill("more_dakka", {
  use = "all", aim = "enemy", range = W.weapons.deffgun.range, cooldown = 45, level = 1,
  run = function(s, _, _, target)
    if not target or not target.weapon then return false end
    say(s, "dakka", true)
    open_up(s, target, 36, 0.08, 8)
  end,
  want = gunner_wants(400),
})
local function wreck_near(x, y, reach)
  for i, d in ipairs(player.deco) do
    if type(d.name) == "string" and d.name:find("_husk$") and not d.stripped and (d.x - x) ^ 2 + (d.y - y) ^ 2 < reach ^ 2 then return d, i end
  end
end
W.skill("strip_a_wreck_for_teef", {
  use = 1, aim = "none", cooldown = 10, level = 2,
  can = function(s) return wreck_near(s.x, s.y, 140) ~= nil end,
  run = function(s)
    local d = wreck_near(s.x, s.y, 140)
    d.stripped = true
    own(s).strips = { x = d.x, y = d.y, till = W.now() + 6 }
    face(s, d)
    pose(s, "mortar1", 5.8)
    A.busy(s, 6.2)
  end,
  want = function(g, view)
    local s = leader(g)
    if s and #view.seen == 0 and wreck_near(s.x, s.y, 140) then return 0.3 end
  end,
})

W.skill("tankbusta_bomb", {
  use = 1, aim = "vehicle", range = 260, cooldown = 45, level = 1,
  run = function(s, _, _, target)
    if not target then return false end
    own(s).plants = { id = target.id, till = W.now() + 9 }
    A.busy(s, 9)
    O.loose(s)
    say(s, "bomb", true)
  end,
  want = function(g)
    local s = leader(g)
    local v = s and vehicle_near(s.x, s.y, 240, W.other(g.side))
    if v then return 0.7, v.x, v.y, v end
  end,
})
W.skill("bomb_squig", {
  use = 1, aim = "vehicle", range = W.weapons.bomb_squig.range, cooldown = 60, level = 2,
  run = function(s, _, _, target)
    if not target then return false end
    local squig = let_loose("squig_herd", s, { what = "bomb", vehicle = target.id, lasts = 15 }, "squig/bomb")
    if squig then squig.speed, squig.maxHealth, squig.health = 150, 40, 40 end
    say(s, "fetch", true)
  end,
  want = function(g)
    local s = leader(g)
    local v = s and vehicle_near(s.x, s.y, 480, W.other(g.side))
    if v then return 0.65, v.x, v.y, v end
  end,
})

W.skill("showin_off", {
  use = 1, aim = "none", cooldown = 60, level = 1,
  can = function(s) return O.nearest_foe(s, s.faction, s.weapon.range * 1.2) ~= nil end,
  run = function(s)
    say(s, "show_off", true)
    own(s).shows = W.now() + 7
    s.flagged = 30
    open_up(s, O.nearest_foe(s, s.faction, s.weapon.range * 1.2), 48, 0.14)
    A.near(s.x, s.y, 600, function(e) QM.AI.target(e, s) end, W.other(s.faction))
  end,
  want = gunner_wants(380),
})

local function patient(s, reach)
  local worst, share = nil, 0.6
  A.near(s.x, s.y, reach, function(o) if O.ork(o) and not O.small(o) and o.health / o.maxHealth < share then worst, share = o, o.health / o.maxHealth end end, s.faction)
  return worst
end
W.skill("doks_tools", {
  use = 1, aim = "friend", range = 220, cooldown = 25, level = 1,
  can = function(_, _, _, target) return target ~= nil and O.ork(target) and target.health < target.maxHealth end,
  run = function(s, _, _, target)
    face(s, target)
    pose(s, "mortar1", 1)
    own(s).treats = { id = target.id, till = W.now() + 1.2 }
    if chance(10) == 1 then
      say(s, "oops", true)
      A.hurt(target, 40, { kind = "doks_tools", by = s, pen = 3, paced = true })
    else
      A.heal(target, 120)
      say(target, "healed", true)
      QM.Sounds.play("healSound", 0.7 * stepScale(target))
    end
  end,
  want = function(g)
    for _, s in ipairs(O.list(g)) do
      local p = A.has(s, "painboy") and patient(s, 220)
      if p then return 0.7, p.x, p.y, p end
    end
  end,
})
-- A dead Boy of his side near by, or one who lies there. Nobody a shell has taken to pieces.
local function fallen_boy(s, reach)
  local best, least
  for _, o in ipairs(player.deployedTroops) do
    if o.faction == s.faction and O.ork(o) and not A.fit(o) and A.unit(o).mob and not O.small(o) and o.x < 10000 then
      local d = distance(s, o)
      if d < reach and (not least or d < least) then best, least = o, d end
    end
  end
  return best
end
--- He stands up again with that share of his health, also when he was dead, and his body with him.
local function stands_up(o, share, by)
  if o.dead == 1 then
    for i = #player.deco, 1, -1 do
      local d = player.deco[i]
      if type(d.name) == "string" and d.name:find("_dead$") and (d.x - o.x) ^ 2 + (d.y - o.y) ^ 2 < 15 ^ 2 then table.remove(player.deco, i) break end
    end
    o.dead, o.health, o.onFire, o.wh.fallen = 0, 5, 0, nil
  end
  A.raise(o, share, by)
  o.targetx, o.targety, o.stateTimer, o.actionTimer = o.x, o.y, 0, 1
  local g = O.mob_of(by)
  if g and W.groups.of(o) ~= g then W.groups.join(g, o) end
  face(by, o)
  pose(by, "mortar1", 1)
end
W.skill("up_ya_get", {
  use = 1, aim = "none", cooldown = 40, level = 2,
  can = function(s) return fallen_boy(s, 150) ~= nil end,
  run = function(s)
    local o = fallen_boy(s, 150)
    stands_up(o, 0.5, s)
    say(o, "up", true)
  end,
  want = function(g)
    for _, s in ipairs(O.list(g)) do if A.has(s, "painboy") and fallen_boy(s, 150) then return 0.6 end end
  end,
})

local WALL = 2.5
W.skill("scrap_wall", {
  use = 1, aim = "ground", range = 160, cooldown = 40, level = 1,
  run = function(s, x, y)
    own(s).builds = { x = x, y = y, till = W.now() + WALL }
    face(s, { x = x, y = y })
    pose(s, "mortar1", WALL)
    A.busy(s, WALL + 0.3)
  end,
  want = function(g, view)
    local s = leader(g)
    local e, d = foes(view, s and s.x or 0, s and s.y or 0, 700)
    if e and d > 250 then return 0.35, s.x + (e.x - s.x) / d * 70, s.y + (e.y - s.y) / d * 70 end
  end,
})
local FIELD = { r = 110, time = 15, stops = 0.75 }
W.skill("kustom_force_field_for_15_s", {
  use = 1, aim = "none", cooldown = 60, level = 2,
  run = function(s)
    own(s).field = W.now() + FIELD.time
    say(s, "field", true)
    W.sounds.play("warp", 0.6 * stepScale(s))
  end,
  want = function(g, view)
    local s = leader(g)
    if s and foes(view, s.x, s.y, 500) then return 0.5 end
  end,
})
local TINKER = { near = 170, time = 15, jam = 8 }
W.skill("tinker", {
  use = 1, aim = "vehicle", range = TINKER.near, cooldown = 60, level = 3,
  can = function(s, _, _, target) return target ~= nil and target.faction == s.faction end,
  run = function(s, _, _, target)
    target.wh = target.wh or {}
    target.wh.tinkered = W.now() + TINKER.time
    face(s, target)
    pose(s, "mortar1", 1.5)
    say(s, "tinker", true)
  end,
  want = function(g, view)
    local s = leader(g)
    local v = s and #view.seen > 0 and vehicle_near(s.x, s.y, TINKER.near, g.side)
    if v then return 0.45, v.x, v.y, v end
  end,
})

-- What goes wrong with a Weirdboy's powers, the more often the fuller the bar is.
local function backfires(s)
  local bar = crowd(s.faction).bar
  if bar < WEIRD.from or chance() > (bar - 40) / 300 then return false end
  say(s, "backfire", true)
  A.hurt(s, 30, { kind = "warp", pen = 3, paced = true })
  return true
end
local zaps = {}
W.skill("zzap", {
  use = 1, aim = "enemy", range = 420, cooldown = 12, level = 1,
  run = function(s, x, y, target)
    if not target then return false end
    face(s, target)
    pose(s, "flare3", 0.7)
    local missed = backfires(s)
    if missed then x, y = x + chance(200) - 100, y + chance(200) - 100
    else
      local amount = 60 + crowd(s.faction).bar * 1.2
      if target.weapon then A.hurt(target, amount, { kind = "warp", by = s, pen = 3 }) else createExplosion(W.id("chop_at_a_vehicle"), x, y) end
    end
    zaps[#zaps + 1] = { x0 = s.x, y0 = s.y - 12, x1 = x, y1 = y, t = 0.45 }
    QM.Sounds.play("rocketFire4", 0.7 * stepScale(s))
  end,
  want = function(g, view)
    for _, s in ipairs(O.list(g)) do
      local e = A.has(s, "weirdboy") and foes(view, s.x, s.y, 420)
      if e then return 0.7, e.x, e.y, e end
    end
  end,
})
local JUMP = { warn = 2, wide = 90 }
W.skill("da_jump", {
  use = 1, aim = "ground", range = 1600, cooldown = 90, level = 2,
  -- His own mob, or the nearest when he walks alone.
  run = function(s, x, y)
    local g = O.mob_of(s)
    if not g then
      A.near(s.x, s.y, 250, function(o) g = O.mob_of(o) return g ~= nil end, s.faction)
    end
    if not g then return false end
    if backfires(s) then x, y = x + chance(700) - 350, y + chance(300) - 150 end
    own(s).jump = { g = g.id, x = max(60, min(player.endLine + 200, x)), y = max(60, min(QM.Camera.height() - 60, y)), at = W.now() + JUMP.warn }
    A.busy(s, JUMP.warn + 0.3)
    pose(s, "flare3", JUMP.warn)
    say(s, "jump", true)
    W.sounds.play("warp", 0.8 * stepScale(s))
  end,
  want = function(g, view)
    local s = leader(g)
    local e, d = foes(view, s and s.x or 0, s and s.y or 0, 1500)
    if not e or d < 700 then return end
    for _, o in ipairs(O.list(g)) do if A.has(o, "weirdboy") then return 0.55, e.x - (e.x - s.x) / d * 180, e.y end end
  end,
})

QM.Damage.on(function(s, amount, source)
  if not O.ork(s) or source.kind ~= "shot" and source.kind ~= "blast" and source.kind ~= "vehicle_gun" then return end
  for _, f in ipairs(fields) do
    local r = f.shield and f.shield.r or FIELD.r
    if f.s.faction == s.faction and distance(f.s, s) < r and not (source.by and source.by.x and distance(f.s, source.by) < r)
      and (not f.shield or f.shield.left > 0) then
      f.hit = W.now()
      if not f.shield then return amount * (1 - FIELD.stops) end
      local off = min(amount, f.shield.left)
      f.shield.left = f.shield.left - off
      return amount - off
    end
  end
end, W.id("ork_field"))

-- What takes a while. ---------------------------------------------------------------------------------------------------
local DOES = {}
-- He runs up to it and hits it once. Whatever wall is there comes down.
function DOES.smash(s, t)
  if distance(s, t) > 45 and W.now() < t.till - 0.5 then return end
  pose(s, "attack2", 0.6)
  createExplosion(W.id("klaw_through_a_wall"), t.x, t.y)
  A.near(t.x, t.y, 60, function(e) A.hurt(e, 90, { kind = "melee", by = s, weapon = s.weapon.tag }) end, W.other(s.faction))
  puff(t.x, t.y, 10)
  screenShake, screenShakeTimer = 2, 0.3
  return true
end
function DOES.knife(s, t)
  local e = A.by_id(t.id)
  if not e or not A.fit(e) or W.now() > t.till then return true end
  local a = e.rotation + pi / 2                       -- the way he looks
  local bx, by = e.x - cos(a) * 20, e.y - sin(a) * 20
  if distance(s, e) > 30 then O.go(s, bx, by, true) return end
  local behind = (s.x - e.x) * cos(a) + (s.y - e.y) * sin(a) < 0
  pose(s, "attack2", 0.4)
  A.hurt(e, behind and 250 or 60, { kind = "knife", by = s, weapon = "wh_big_knife", pen = behind and 3 or 0, paced = behind })
  O.buff(s, "ork_hidden", false)
  QM.Sounds.play("cqcHit" .. chance(5), 0.7 * stepScale(e))
  return true
end
function DOES.strips(s, t)
  if W.now() < t.till then return s.pinned == 1 end
  if W.cards then W.cards.gain(s.faction, 2, t.x, t.y) end
  puff(t.x, t.y, 6)
  return true
end
local function machine(id) for _, v in ipairs(player.deployedVehicles) do if v.id == id and v.dead ~= 1 and v.health > 0 then return v end end end
function DOES.plants(s, t)
  local v = not t.x and machine(t.id)
  if not t.x and (not v or W.now() > t.till) then return true end
  if v then
    if distance(s, v) > 62 then O.go(s, v.x, v.y, true) return end
    pose(s, "mortar1", 0.8)
    t.x, t.y, t.boom = v.x, v.y, W.now() + 2.2
    A.busy(s, 1)
    -- Away from it.
    W.after(0.9, function() if A.fit(s) then O.go(s, s.x + (s.x - t.x) * 2, max(30, min(QM.Camera.height() - 30, s.y + (s.y - t.y) * 2 + 60)), true) A.busy(s, 1.5) end end, "orks")
  elseif W.now() >= t.boom then
    local on = machine(t.id)
    if on and distance(on, t) < 120 then t.x, t.y = on.x, on.y end       -- it sticks
    createExplosion(W.id("tankbusta_bomb"), t.x, t.y)
    return true
  end
end
function DOES.builds(s, t)
  if W.now() < t.till then return s.pinned == 1 end
  QM.Map.place("barricade", t.x, t.y, { cover = 65, side = s.faction, id = W.id("scrap_wall") })
  puff(t.x, t.y, 6)
  return true
end
function DOES.jump(s, t)
  if W.now() < t.at then return end
  local g = W.groups.get(t.g)
  if g then
    for _, o in ipairs(O.list(g)) do
      o = A.mounted(o) or o
      puff(o.x, o.y, 2)
      local a, r = chance() * 2 * pi, sqrt(chance()) * JUMP.wide
      O.loose(o)
      o.x, o.y = t.x + cos(a) * r, max(25, min(QM.Camera.height() - 25, t.y + sin(a) * r))
      o.targetx, o.targety, o.confused = o.x, o.y, 1.5
      puff(o.x, o.y, 2)
    end
    W.groups.order(g, { x = t.x, y = t.y })
  end
  return true
end
-- Those with something to do, and the four things that run by themselves.
local PETS = {}
function PETS.hound(s, t)
  local e = A.by_id(t.prey)
  if not e or not A.fit(e) then return true end
  if s.creature then s.creature.foe = e.id Creatures.post(s, e, 60) return end
  if distance(s, e) > 26 then O.go(s, e.x, e.y, true) return end
  if W.now() < (t.bit or 0) then return end
  t.bit = W.now() + 0.8
  face(s, e)
  A.hurt(e, 18 + chance(20), { kind = "melee", by = s, weapon = "wh_teeth", pen = 0 })
  if chance(3) == 1 then O.knock_down(e, 1) end
end
function PETS.bomb(s, t)
  local v = machine(t.vehicle)
  if not v then return true end
  if s.creature then s.creature.foe = v.id Creatures.post(s, v, 60) return end
  if distance(s, v) > 58 then O.go(s, v.x, v.y, true) return end
  return true
end
function PETS.bait(s, t)
  s.flagged = 5
  if distance(s, t) > 25 then O.go(s, t.x, t.y, true)
  elseif not t.there then
    t.there = true
    pose(s, "flare3", t.till - W.now())
    say(s, "bait", true)
  end
  if W.now() >= (t.call or 0) then
    t.call = W.now() + 2
    A.near(s.x, s.y, 450, function(e) if chance(3) > 1 then QM.AI.target(e, s) end end, W.other(s.faction))
  end
end
local function pet_done(s, t)
  squigs[s.id] = nil
  own(s).pet = nil
  if t.what == "bomb" then
    if not s.creature then createExplosion(W.id("bomb_squig"), s.x, s.y) end        -- a creature goes off by itself as it dies
    if s.dead == 0 then QM.Damage.kill(s, { kind = "bomb_squig" }) end
  elseif t.what == "hound" or not O.nearest_foe(s, s.faction, 900) then
    s.wh.busy = nil
    QM.AI.clear(s)
    if s.creature then Creatures.post(s) end
  end
end

W.every(0.25, function()
  for i = #fields, 1, -1 do fields[i] = nil end
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(W.side(side) and W.side(side).army == "orks" and A.all(side) or {}) do
      local o = s.wh and s.wh.orks
      if o then
        for what, fn in pairs(DOES) do if o[what] and fn(s, o[what]) then
          o[what] = nil
          if what ~= "plants" then s.wh.busy = W.now() + 0.4 end
        end end
        if o.pet and (W.now() > o.pet.till or PETS[o.pet.what](s, o.pet)) then pet_done(s, o.pet) end
        if o.field then
          if W.now() > o.field then o.field = nil else fields[#fields + 1] = { s = s } end
        end
        if o.bubble and o.bubble.left > 0 then fields[#fields + 1] = { s = s, shield = o.bubble } end
      end
    end
  end
  -- A tinkered gun: twice as fast, and then it jams.
  for _, v in ipairs(player.deployedVehicles) do
    local t = v.wh and v.wh.tinkered
    if v.wh and v.wh.army == "orks" then v.wh.rate = (W.armies.orks.quick_guns[v.wh.origin] or 1) * (t and 2 or 1) * (v.wh.quicker or 1) end
    if t then
      if W.now() >= t then
        v.wh.tinkered, v.wh.jammed = nil, W.now() + TINKER.jam
        if v.faction == "allied" or (v.flagged or 0) > 0 then floatyText(v, "Jammed") end
      end
    end
  end
end, "orks")
-- A bomb squig that is shot goes off where it falls.
W.on("soldier_dead", function(s)
  local t = O.ork(s) and s.wh.orks and s.wh.orks.pet
  if t then pet_done(s, t) end
end, "orks")

W.every(0.001, function(dt)
  for s, f in pairs(flying) do
    f.t = f.t + dt
    local k = min(1, f.t / LEAP.time)
    s.x, s.y = f.x0 + (f.x1 - f.x0) * k, f.y0 + (f.y1 - f.y0) * k
    s.targetx, s.targety, s.pinned, s.state, s.stateTimer, s.actionTimer = s.x, s.y, 0, "idle", 0.2, 0.3
    if chance(3) == 1 then QM.Particles.spawn("wh_smoke", s.x, s.y) end
    if f.bomb and (f.t > LEAP.time * 0.5) then
      createExplosion(W.id("stikkbomb"), f.bomb.x, f.bomb.y)
      f.bomb = nil
    end
    if s.dead == 1 or k == 1 then
      flying[s] = nil
      if s.dead == 0 then
        puff(s.x, s.y, 5)
        A.near(s.x, s.y, LEAP.wide, function(e)
          A.hurt(e, LEAP.hurts, { kind = "melee", by = s, weapon = "wh_choppa", pen = 1 })
          if A.fit(e) then O.knock_down(e, 1.2) end
        end, W.other(s.faction))
      end
    end
  end
  for s, b in pairs(bursts) do
    b.t = b.t - dt
    if s.dead == 1 or s.pinned == 1 or b.left <= 0 then
      bursts[s] = nil
      if b.cool and A.fit(s) then
        s.weapon.ammo, s.actionTimer = 0, b.cool
        A.busy(s, b.cool)
        puff(s.x, s.y, 8)
      end
    elseif b.t <= 0 then
      b.t, b.left = b.every, b.left - 1
      if b.sure and b.target.dead ~= 0 then b.target = nil
      elseif not b.sure and not A.fit(b.target) then b.target = O.nearest_foe(s, s.faction, s.weapon.range) end
      if not b.target then b.left = 0
      else
        local d = distance(s, b.target)
        O.bang(s, b.target, chance() < (b.sure or max(0.08, 0.35 - d / 1600)))
      end
    end
  end
  for i = #zaps, 1, -1 do
    zaps[i].t = zaps[i].t - dt
    if zaps[i].t <= 0 then table.remove(zaps, i) end
  end
end, "orks")
W.on("battle_start", function() flying, squigs, bursts, fields, zaps = {}, {}, {}, {}, {} end, "orks")

-- What the reinforcements and the klans use of this. DOES[what](s, t) is asked four times a second while own(s)[what] stands, until true.
O.kit = {
  foes = foes, vehicle_near = vehicle_near, leader = leader, bunched = bunched, puff = puff, busts = busts, open_up = open_up, machine = machine,
  DOES = DOES, wreck_near = wreck_near, gunner_wants = gunner_wants, stands_up = stands_up,
}

-- What is drawn. --------------------------------------------------------------------------------------------------------
local GREEN = { 0.45, 1, 0.3 }
local function visible(s) return s.faction == "allied" or s.flagged > 0 end
W.on("ready", function()
  QM.Camera.on_map(function()
    if not W.side("allied") then return end
    local g, now = love.graphics, W.now()
    for s, f in pairs(flying) do
      -- The ring where he comes down, and his shadow.
      local k = f.t / LEAP.time
      g.setLineWidth(2)
      g.setColor(1, 0.55, 0.15, 0.9)
      g.circle("line", f.x1, f.y1, LEAP.wide)
      g.setColor(1, 0.55, 0.15, 0.5)
      g.circle("line", f.x1, f.y1, max(1, LEAP.wide * (1 - k)))
      g.setColor(0, 0, 0, 0.3)
      g.ellipse("fill", s.x, s.y + 10 + 60 * k * (1 - k), 13, 8)
    end
    for _, f in ipairs(fields) do
      if visible(f.s) then
        local hit = f.hit and now - f.hit < 0.25
        local r, left = f.shield and f.shield.r or FIELD.r, f.shield and f.shield.left / f.shield.most or 1
        g.setColor(GREEN[1], GREEN[2], GREEN[3], (hit and 0.16 or 0.08) * (0.4 + 0.6 * left))
        g.circle("fill", f.s.x, f.s.y, r)
        g.setColor(GREEN[1], GREEN[2], GREEN[3], 0.2 + 0.4 * left)
        g.setLineWidth(hit and 3 or 1.5)
        g.circle("line", f.s.x, f.s.y, r + sin(now * 7) * 2)
      end
    end
    for _, side in ipairs({ "allied", "axis" }) do
      for _, s in ipairs(W.side(side).army == "orks" and A.all(side) or {}) do
        local o = s.wh and s.wh.orks
        if o and visible(s) then
          local e = o.treats and now < o.treats.till and A.by_id(o.treats.id)
          if e then
            g.setColor(0.9, 0.2, 0.2, 0.8)
            g.setLineWidth(2)
            g.line(e.x - 5, e.y - 27, e.x + 5, e.y - 27)
            g.line(e.x, e.y - 32, e.x, e.y - 22)
          end
          if o.jump then
            g.setColor(GREEN[1], GREEN[2], GREEN[3], 0.7)
            g.setLineWidth(2)
            g.circle("line", o.jump.x, o.jump.y, JUMP.wide * (1 - max(0, o.jump.at - now) / JUMP.warn * 0.7))
          end
          if s.wh.unit == "weirdboy" and crowd(side).bar >= WEIRD.from then
            local n = (crowd(side).bar - WEIRD.from) / (100 - WEIRD.from)
            g.setColor(GREEN[1], GREEN[2], GREEN[3], 0.25 + 0.35 * n)
            g.circle("fill", s.x, s.y, 14 + 10 * n + sin(now * 12) * 3 * n)
          end
        end
      end
    end
    g.setColor(1, 1, 1)
  end, OWNER)
  QM.Draw.at("lights", function()
    local g = love.graphics
    for _, z in ipairs(zaps) do
      g.setColor(GREEN[1], GREEN[2], GREEN[3], z.t / 0.45)
      for line = 1, 2 do
        g.setLineWidth(line == 1 and 4 or 1.5)
        if line == 2 then g.setColor(0.9, 1, 0.8, z.t / 0.45) end
        local px, py = z.x0, z.y0
        for i = 1, 8 do
          local k = i / 8
          local off = i < 8 and sin(i * 2.4 + z.t * 90) * 11 or 0
          local x, y = z.x0 + (z.x1 - z.x0) * k + off, z.y0 + (z.y1 - z.y0) * k + off
          g.line(px, py, x, y)
          px, py = x, y
        end
      end
    end
    g.setColor(1, 1, 1)
  end, OWNER)
end, "orks")

return O
