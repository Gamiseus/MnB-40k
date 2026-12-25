-- What the Guard's units do: their traits and skills. Orders, courage and Command are in guard.lua.
local W = MnB40k
local A, O, V = W.army, W.guard, W.vehicles
local MOD, OWNER = "mud_and_blood_40000", "guard"
local own, distance, hold, hear, say, pose, face, nearest = O.own, O.distance, O.hold, O.hear, O.say, O.pose, O.face, O.nearest
local cos, sin, atan2, sqrt, min, max, pi = math.cos, math.sin, math.atan2, math.sqrt, math.min, math.max, math.pi
local chance = W.rng("guard")

-- The numbers: distances in pixels, times in seconds. Buffs and explosions are in qm/10_guard.toml. ----------------------
local N = {
  hold_fast = { lasts = 15 },
  dig = { takes = 5, cover = 45, size = 8 },
  not_one_step = { lasts = 10 },
  jungle = { loud = 6 },                                       -- how long he can't hide after a shot
  knife_charge = { lasts = 10, reach = 350 },
  booby_trap = { takes = 2 },
  ambush = { lasts = 30, springs = 230, late = 3 },            -- how near an enemy sets it off
  rally = { reach = 200, morale = 20 },
  follow_me = { reach = 180, lasts = 9, charge = 400 },
  voice = 0.25,                                                -- how often a pinned man shakes it off, each second
  mortar_mission = { calls = 1.5, wait = 6, radius = 110, shells = 4, gap = 0.7, spread = 60 },
  smoke_mission = { calls = 1.5, wait = 3, puffs = 5, gap = 75 },
  stretcher = { reach = 260, takes = 4, share = 0.25 },
  patch_up = { takes = 1.5, heals = 30 },
  stimms = { lasts = 12 },
  engineer = { sees = 260, clears = 160, takes = 2 },
  sandbag_wall = { takes = 6, cover = 65 },
  melta_charge = { takes = 1.5, fuse = 3, near = 110 },
  minefield = { mines = 5, gap = 42, takes = 0.9 },
  melta_mine = { takes = 2 },
  scarper = { back = 80, hidden = 6 },
  pick = { reach = 1040, lasts = 20, times = 1.5 },
  spotters_mark = { lasts = 25, near = 220 },
  heavy_bolter = { pins = 35, round = 45 },                    -- chance in a hundred for the target and whoever is that near him
  long_burst = { lasts = 6, gap = 0.15 },
  lascannon = { reach = 1000 },
  take_your_time = { takes = 3, stops = 20 },
  fuel_burst = { reach = 230, cone = 24, hurts = 45 },
  overcharge = { times = 2, hot = 0.4 },
  driven = { near = 70, back = 110 },                          -- who is flamed out of his cover
  breach = { lasts = 8, gap = 0.7 },
  ogryn = { lasts = 3.5, round = 42, down = 2.5, hurts = 35, push = 45 },
  big_lad = { lasts = 15, reach = 400, before = 34 },
  shield = { stops = 0.6, behind = 65 },
  plant = { takes = 1, lasts = 30, cover = 65 },
  bash = { reach = 130, lasts = 4, down = 3, hurts = 60, push = 40 },
  repair = { reach = 130, health = 2.5 },
  restart = { takes = 3 },
}

for id, pen in pairs({ melta_mine = 3, booby_trap = 1, minefield = 2, plasma_overcharge = 3, mortar_mission = 0 }) do W.weapons[id] = W.weapons[id] or { id = id, penetration = pen } end

local function alive(v) return v.dead ~= 1 and v.health > 0 and v.x < 9000 end
local function machine(id) for _, v in ipairs(player.deployedVehicles) do if v.id == id then return v end end end
--- The nearest vehicle to a spot that the function takes.
local function vehicle(x, y, reach, fn)
  local best, least
  for _, v in ipairs(player.deployedVehicles) do
    local d = sqrt((v.x - x) ^ 2 + (v.y - y) ^ 2)
    if alive(v) and d <= reach and fn(v) and (not least or d < least) then best, least = v, d end
  end
  return best, least
end
local function foe_vehicle(side, x, y, reach) return vehicle(x, y, reach, function(v) return v.faction ~= side end) end
local function bits(name, x, y, n)
  for _ = 1, n do
    local p = {}
    addParticle(p, name, x + chance() * 24 - 12, y + chance() * 24 - 12, chance() * 2 * pi)
    table.insert(player.particles, p)
  end
end
local function on_map(y) return max(20, min(QM.Camera.height() - 20, y)) end
local function knock_down(e, seconds, from, push)
  if e.wh and A.unit(e) and A.unit(e).traits[1] == "ogryn" then return end
  QM.AI.clear(e)
  local d = max(1, distance(e, from))
  local x, y = e.x + (e.x - from.x) / d * push, on_map(e.y + (e.y - from.y) / d * push)
  if not QM.Obstacles.at(x, y)[1] then e.x, e.y = x, y end
  e.targetx, e.targety, e.aim, e.pinned = e.x, e.y, 0, 0
  e.state, e.stateTimer, e.actionTimer = "pinned", seconds, seconds + 0.2
end

-- Work: he walks to something and is busy with it for a while. ----------------------------------------------------------
-- o.job = { what, x, y, reach, takes, till, id, machine, pose, sound }, and what `done` needs. Pinned he waits and begins again.
local done = {}
local function work(s, job)
  job.till, job.reach = job.till or W.now() + 20, job.reach or 30
  own(s).job = job
end
O.steps[#O.steps + 1] = function(s, o, now)
  local j = o.job
  if not j then return end
  local at = j.id and (j.machine and machine(j.id) or not j.machine and A.by_id(j.id))
  if j.id and not (at and at.dead ~= 1 and at.x < 9000) or now > j.till then
    o.job = nil
    QM.AI.clear(s)
    return
  end
  if at then j.x, j.y = at.x, at.y end
  if s.pinned == 1 then j.ready = nil return end
  A.busy(s, 0.5)
  if (s.x - j.x) ^ 2 + (s.y - j.y) ^ 2 > j.reach ^ 2 and not j.ready then
    local order = QM.AI.order(s)
    if not (order and order.move and (order.move.x - j.x) ^ 2 + (order.move.y - j.y) ^ 2 < 100) then QM.AI.move(s, j.x, j.y, true) end
    return
  end
  if not j.ready then
    j.ready = now + j.takes
    if distance(s, j) > 5 then face(s, j) end
    pose(s, j.pose or "mortar1", j.takes)
    if j.sound then hear(j.sound, s) end
  end
  if j.dirt then bits("mudDrip", s.x, s.y, 3) end
  if now >= j.ready then
    o.job = nil
    done[j.what](s, j)
  end
end
O.drawn[#O.drawn + 1] = function(s, o) return o.breach and s.moving == 1 and "aim" or nil end

-- Things that stand or lie on the field: { what, side, x, y, till }. ----------------------------------------------------
local each = {}
local function thing(what, side, x, y, lasts, more)
  local t = more or {}
  t.what, t.side, t.x, t.y, t.from, t.till = what, side, x, y, W.now(), W.now() + lasts
  table.insert(O.state().things, t)
  return t
end
W.every(0.25, function(dt)
  local all, now = O.state().things, W.now()
  for i = #all, 1, -1 do
    local t = all[i]
    if now >= t.till or each[t.what] and each[t.what](t, dt, now) then table.remove(all, i) end
  end
end, OWNER)

--- A shot he took his time for: it hits, and does so many times its damage.
local function sure_shot(s, e, times)
  face(s, e)
  s.state, s.stateTimer, s.actionTimer, s.aim, s.flagged = s.bipod == 1 and "proneFire" or "fire", 0.5, 2, 0, 15
  s.weapon.ammo, s.weapon.cycled = max(0, s.weapon.ammo - 1), 0
  local sound = _G[s.weapon.sound]
  if sound then
    sound = sound:clone()
    sound:setVolume(gunScale(s))
    sound:play()
  end
  QM.Events.emit("soldier_fired", s, e, true, e.x, e.y)
  local hurt = QM.AI.is_vehicle(e) and V.hurt or A.hurt
  hurt(e, s.weapon.damage * times, { kind = "shot", by = s, weapon = s.weapon.tag })
end

-- When the machine would press a button. --------------------------------------------------------------------------------
-- With `n` or more of the enemies it sees within reach of somebody who can.
local function near_him(id, reach, n)
  return function(g, view)
    local s = O.first(g, id)
    if not s then return end
    local many, e, d = O.close(view, s, reach)
    if many >= n then return min(1, many / n / 2), e.x, e.y, e, d end
  end
end
-- Where most stand together and nobody of ours is among them.
local function at_a_crowd(id, reach, round, n)
  return function(g, view)
    local s = O.first(g, id)
    if not s then return end
    local best, x, y = 0, nil, nil
    for _, e in ipairs(view.seen) do
      if distance(s, e) <= reach then
        local many = 0
        A.near(e.x, e.y, round, function(m) many = many + (m.faction == g.side and -5 or 1) end)
        if many > best then best, x, y = many, e.x, e.y end
      end
    end
    if best >= n then return best / n / 2, x, y end
  end
end
local function at_a_vehicle(id, reach)
  return function(g)
    local s = O.first(g, id)
    local v = s and foe_vehicle(g.side, s.x, s.y, reach)
    if v then return 1, v.x, v.y, v end
  end
end
-- In front of the group, where it stands and expects somebody.
local function ahead(id, how_far, score)
  return function(g, view)
    local s = O.first(g, id)
    if not s or s.moving == 1 or #view.seen == 0 or O.close(view, s, 250) > 0 then return end
    return score, s.x + O.toward(g.side) * how_far, on_map(s.y)
  end
end

-- Grenades. -------------------------------------------------------------------------------------------------------------
local function throw(id)
  return function(s, x, y)
    for i, other in ipairs(player.deployedTroops) do
      if other == s then
        s.frags = s.frags + 1                   -- a throw takes one away, and he carries none of the game's
        QM.Ordnance.throw(i, QM.Ordnance.byId[W.id(id)], x, y)
        return true
      end
    end
    return false
  end
end
W.skill("frag_grenade", {
  use = 2, aim = "ground", range = W.weapons.frag_grenade.range, cooldown = 40, level = 1,
  run = throw("frag_grenade"), want = at_a_crowd("frag_grenade", W.weapons.frag_grenade.range, 80, 3),
})
local krak = throw("krak_grenade")
W.skill("krak_grenade", {
  use = 2, aim = "ground", range = W.weapons.krak_grenade.range, cooldown = 40,
  run = function(s, x, y)
    local v = foe_vehicle(s.faction, x, y, 70)
    return krak(s, v and v.x or x, v and v.y or y)
  end,
  want = at_a_vehicle("krak_grenade", W.weapons.krak_grenade.range),
})
W.skill("smoke_grenade", {
  use = 1, aim = "ground", range = 300, cooldown = 45, level = 1, run = throw("smoke_grenade"),
  want = function(g, view)
    local s = O.first(g, "smoke_grenade")
    local n, e = 0, nil
    if s then n, e = O.close(view, s, 700) end
    if n >= 4 and s.moving == 1 then return 0.5, s.x + (e.x - s.x) * min(0.5, 280 / distance(s, e)), s.y + (e.y - s.y) * min(0.5, 280 / distance(s, e)) end
  end,
})

-- Cadians. --------------------------------------------------------------------------------------------------------------
-- Buffs that last some seconds: o.lasting = { name = till }.
local function lasting(s, name, seconds)
  local o = own(s)
  o.lasting = o.lasting or {}
  o.lasting[name] = W.now() + seconds
  hold(s, name, true)
end
O.steps[#O.steps + 1] = function(s, o, now)
  for name, till in pairs(o.lasting or {}) do
    if now >= till then
      o.lasting[name] = nil
      hold(s, name, false)
    end
  end
end
local function has(s, name)
  local o = s.wh.guard
  return o and o.lasting and (o.lasting[name] or 0) > W.now()
end
W.skill("hold_fast", {
  use = "all", aim = "none", cooldown = 60,
  run = function(s)
    O.unpin(s)
    lasting(s, "hold_fast", N.hold_fast.lasts)
    hear("buffSound", s, 0.3)
  end,
  want = near_him("hold_fast", 400, 4),
})

-- Krieg. ----------------------------------------------------------------------------------------------------------------
-- They shoot better the more of their section have died. The pack has the numbers.
W.trait("grim_demeanour", {})
W.on("soldier_dead", function(dead)
  if not dead.wh.group then return end
  local told
  for _, s in ipairs(A.all(dead.faction)) do
    local grim = s.wh and s.wh.group == dead.wh.group and A.has(s, "grim_demeanour") and A.unit(s).grim
    if grim then
      local o = own(s)
      local more = min(grim.step, grim.most - (o.grim or 0))
      if more > 0 then
        o.grim, s.skill = (o.grim or 0) + more, s.skill + more
        if not told then say(s, "Grim Demeanour") end
        told = true
      end
    end
  end
end, OWNER)

W.skill("dig", {
  use = "all", aim = "none", cooldown = 60,
  can = function(s) return not underCover(s) end,
  run = function(s) work(s, { what = "scrape", x = s.x, y = s.y, takes = N.dig.takes + chance(), sound = "shovelSave", dirt = true }) end,
  want = function(g, view)
    local s = O.first(g, "dig")
    if s and s.moving == 0 and not underCover(s) and #view.seen > 0 and O.close(view, s, 450) == 0 then return 0.7 end
  end,
})
function done.scrape(s)
  QM.Map.place("decal", s.x, s.y, {
    image = "shellScrape", size = N.dig.size, rotation = chance(20) - 10, side = s.faction, id = W.id("scrape"),
    cover = { shape = "box", value = N.dig.cover, width = 40, length = 36 },
  })
  if s.wh.post then s.wh.post.x, s.wh.post.y = s.x, s.y end
end

-- Whoever can't fall yet is held at just enough to stand. At the end of Not One Step he falls; Stimms let him live.
O.wounds[#O.wounds + 1] = function(s, amount, source)
  local o = s.wh.guard
  if not o or s.health <= 10 or amount < s.health - 11 then return end
  if has(s, "not_one_step") then o.doomed = o.doomed or { by = source.by and source.by.id or 0 }
  elseif not has(s, "stimms") then return end
  return max(0, s.health - 11)
end
W.skill("not_one_step", {
  use = "all", aim = "none", cooldown = 90,
  run = function(s)
    O.unpin(s)
    lasting(s, "not_one_step", N.not_one_step.lasts)
    hear("buffSound", s, 0.3)
  end,
  want = near_him("not_one_step", 250, 5),
})
O.steps[#O.steps + 1] = function(s, o)
  if o.doomed and not has(s, "not_one_step") then
    local by = A.by_id(o.doomed.by)
    o.doomed = nil
    QM.Damage.kill(s, { kind = "bleed", by = by })
  end
end

-- Catachans. ------------------------------------------------------------------------------------------------------------
-- The game draws its own "stealth" faded and ends it with his first shot, but an enemy with it never opens fire.
local function hide(s, on)
  local o = own(s)
  if (o.hidden or false) == on then return end
  o.hidden = on or nil
  if s.faction == "axis" then hold(s, "hidden", on)
  elseif on then QM.Buffs.give(s, "stealth", { time = 999 })
  else QM.Buffs.remove(s, "stealth") end
  if on then s.flagged = 0 end
end
local function in_the_green(s) return closeTree(s) or insideBuilding(s) end
W.trait("jungle_fighter", {
  every = 0.5,
  tick = function(s)
    local o, now = own(s), W.now()
    -- The game took it off him: he has been seen.
    if o.hidden and s.faction == "allied" and not QM.Buffs.has(s, "stealth") then o.hidden, o.loud = nil, now end
    hide(s, now >= (o.loud or -99) + N.jungle.loud and in_the_green(s))
  end,
})
-- CUSTOM: nothing slows him among trees and in ruins. QM checked: a buff's move_bonus is added whether the ground is slow or not.
-- A helper could be: a buff number that takes off what slow ground costs.
W.on("ready", function()
  local game = slowedDown
  function _G.slowedDown(s) return game(s) and not (s.wh and s.wh.unit and s.weapon and A.has(s, "jungle_fighter") and in_the_green(s)) end
end, OWNER)

local function group_charge(s)
  local mine = W.groups.of(s)
  if mine and (mine.order or mine.march) then W.groups.stop(mine) end
end
W.skill("knife_charge", {
  use = "all", aim = "none", cooldown = 45, level = 1,
  can = function(s) return nearest(s, N.knife_charge.reach) ~= nil end,
  run = function(s)
    group_charge(s)
    O.charge(s, N.knife_charge.lasts, N.knife_charge.reach, { fast = true })
    hear("swing", s, 0.6)
  end,
  want = near_him("knife_charge", 280, 3),
})

-- A mine of ours. The player sees his own side's, and its people walk round them.
local function mine(side, x, y, explosion)
  player.mineField[#player.mineField + 1] = {
    faction = side, type = "ATMine", x = x, y = y, radius = 25, explo = W.id(explosion), flagged = side == "allied" and 1 or 0,
  }
  QM.Obstacles.add({ x = x, y = y, r = 20, side = side, tag = "wh_mine" }, OWNER)
  hear("mineDrop", { x = x, y = y })
end
W.every(1, function()
  local gone = {}
  for _, e in ipairs(QM.Obstacles.list("wh_mine")) do
    local lies = false
    for _, m in ipairs(player.mineField) do if (m.x - e.x) ^ 2 + (m.y - e.y) ^ 2 < 4 then lies = true break end end
    if not lies then gone[#gone + 1] = e end
  end
  for _, e in ipairs(gone) do QM.Obstacles.remove(e) end
end, OWNER)
function done.mine(s, j) mine(s.faction, j.x, j.y, j.explosion) end
local function lay(explosion, takes)
  return function(s, x, y) work(s, { what = "mine", x = x, y = on_map(y), reach = 25, takes = takes, explosion = explosion, sound = "magPouch" }) end
end
W.skill("booby_trap", {
  use = 1, aim = "ground", range = 300, cooldown = 45, run = lay("booby_trap", N.booby_trap.takes), want = ahead("booby_trap", 120, 0.5),
})

-- They hold their fire until somebody comes near or the time is up. The first shot of each from hiding does double.
local function spring(s)
  local mates = { s }
  local g = W.groups.of(s)
  for _, m in ipairs(g and W.groups.men(g) or {}) do if m ~= s then mates[#mates + 1] = m end end
  for _, m in ipairs(mates) do
    local o = m.wh.guard
    if o and o.ambush then
      o.ambush, o.first = nil, W.now() + N.ambush.late
      QM.AI.fire(m, "free")
      m.actionTimer = 0.1
    end
  end
  say(s, "Now!")
end
W.skill("ambush", {
  use = "all", aim = "none", cooldown = 60,
  can = function(s) return own(s).hidden end,
  run = function(s)
    own(s).ambush = W.now() + N.ambush.lasts
    s.aim, s.state = 0, "idle"
    QM.AI.fire(s, "hold")
  end,
  want = function(g, view)
    local s = O.first(g, "ambush")
    if s and own(s).hidden and #view.seen > 0 and O.close(view, s, 350) == 0 then return 0.8 end
  end,
})
O.steps[#O.steps + 1] = function(s, o, now)
  if not o.ambush then return end
  local _, d = nearest(s, N.ambush.springs)
  if d or now >= o.ambush or not o.hidden then spring(s) end
end

-- Sergeants. ------------------------------------------------------------------------------------------------------------
W.trait("steady", {})
QM.Buffs.class("wh_sergeant", W.id("steady"))
W.skill("rally", {
  use = 1, aim = "none", cooldown = 30, level = 1, shouts = true,
  run = function(s)
    A.near(s.x, s.y, N.rally.reach, function(m)
      if not O.guard(m) then return end
      O.unpin(m)
      O.stop_running(m)
      m.morale = min(m.maxMorale, max(0, m.morale) + N.rally.morale)
      if O.seen(m) then QM.Particles.spawn("wh_up", m.x, m.y).heart = true end
    end, s.faction)
    hear("whistle", s)
    say(s, "Rally!")
    QM.Particles.spawn("wh_order", s.x, s.y).reach = N.rally.reach
  end,
  want = function(g)
    local men, n = W.groups.men(g), 0
    if not O.first(g, "rally") then return end
    for _, m in ipairs(men) do if m.pinned == 1 or own(m).runs then n = n + 1 end end
    if n >= 2 then return min(1, n / #men * 2) end
  end,
})
W.skill("follow_me", {
  use = 1, aim = "none", cooldown = 45, level = 1,
  can = function(s) return nearest(s, N.follow_me.charge) ~= nil end,
  run = function(s)
    group_charge(s)
    A.near(s.x, s.y, N.follow_me.reach, function(m)
      if O.guard(m) and (m == s or m.wh.group == s.wh.group or not m.wh.group) then O.charge(m, N.follow_me.lasts, N.follow_me.charge, { fast = true }) end
    end, s.faction)
    hear("whistle", s)
    say(s, "Follow me!")
  end,
  want = near_him("follow_me", 260, 3),
})

-- The Platoon Commander and the Commissar. Their Orders are in guard.lua. -------------------------------------------------
W.trait("voice_of_command", {
  every = 1,
  tick = function(s)
    A.near(s.x, s.y, O.reach(s), function(m)
      if m.pinned == 1 and O.guard(m) and chance() < N.voice then O.unpin(m) end
    end, s.faction)
  end,
})

-- The Vox Operator. -----------------------------------------------------------------------------------------------------
W.trait("vox_net", {})                                        -- O.reach asks for it, and so does cards.lua
--- Where an enemy with a mark on him stands near a spot, or nil. Artillery lands closer to him.
function O.marked(side, x, y)
  local mx, my
  A.near(x, y, N.spotters_mark.near, function(e)
    if V.marked(e) then mx, my = e.x, e.y return true end
  end, W.other(side))
  return mx, my
end
W.skill("mortar_mission", {
  use = 1, aim = "ground", range = 1200, cooldown = 60, level = 1,
  run = function(s, x, y)
    if QM.Conditions.refuses("artillery", s.faction) then return false end
    local n, spread = N.mortar_mission, nil
    x, y, spread = O.aimed(s.faction, x, y)
    W.cards.barrage(s.faction, x, y, function()
      W.cards.kit.mark(s.faction, "mortar_barrage", x, y, n.wait, { r = max(35, n.radius * spread), after = (n.shells - 1) * n.gap })
      for i = 1, n.shells do
        local a, d = chance() * 2 * pi, sqrt(chance()) * n.spread * spread
        W.cards.kit.drop(s.faction, n.wait + (i - 1) * n.gap, "mortar_mission", x + cos(a) * d, y + sin(a) * d)
      end
    end)
    pose(s, "call", n.calls)
    hear("call_guard", s)
  end,
  want = at_a_crowd("mortar_mission", 1200, 130, 4),
})
function O.later_do.smoke(j) smokeBlast(j.x, j.y) end
W.skill("smoke_mission", {
  use = 1, aim = "ground", range = 1200, cooldown = 60,
  run = function(s, x, y)
    local n = N.smoke_mission
    for i = 1, n.puffs do O.later(n.wait + i * 0.25, "smoke", { x = x, y = on_map(y + (i - (n.puffs + 1) / 2) * n.gap) }) end
    thing("target", s.faction, x, y, n.wait + 1, { r = 60, lands = W.now() + n.wait })
    pose(s, "call", n.calls)
    hear("call_guard", s)
  end,
  want = function(g, view)
    local s = O.first(g, "smoke_mission")
    if not s or #view.seen < 5 then return end
    local n, e, d = O.close(view, s, 800)
    if n >= 5 and d > 250 then return 0.4, (s.x + e.x) / 2, (s.y + e.y) / 2 end
  end,
})
local function waiting(side)
  for _, id in ipairs(W.cards and W.cards.hand and W.cards.hand(side) or {}) do
    local _, _, left = W.cards.ready(side, id)
    if (left or 0) > 0 then return left end
  end
end
W.skill("say_again", {
  use = 1, aim = "none", cooldown = 120,
  can = function(s) return waiting(s.faction) ~= nil end,
  run = function(s)
    if not W.cards.again(s.faction) then return false end
    pose(s, "call", 1.5)
    hear("call_guard", s)
    say(s, "Say again!")
  end,
  want = function(g) if (waiting(g.side) or 0) > 30 and O.first(g, "say_again") then return 0.6 end end,
})

-- The Field Medic. ------------------------------------------------------------------------------------------------------
local function tended(id)
  for _, m in ipairs(player.deployedTroops) do
    local o = m.wh and m.wh.guard
    if o and o.job and o.job.what == "raise" and o.job.id == id and A.fit(m) then return true end
  end
end
W.trait("stretcher_drill", {
  every = 1,
  tick = function(s)
    if A.busy(s) or s.pinned == 1 or own(s).job then return end
    local best, least
    for _, m in ipairs(player.deployedTroops) do
      if m.faction == s.faction and m.wh and m.dead == 0 and m.health > 0 and m.health <= 10 and not m.wh.out then
        local d = distance(s, m)
        if d <= N.stretcher.reach and (not least or d < least) and not tended(m.id) then best, least = m, d end
      end
    end
    if best then work(s, { what = "raise", id = best.id, x = best.x, y = best.y, takes = N.stretcher.takes, sound = "healSound" }) end
  end,
})
function done.raise(s, j)
  local m = A.by_id(j.id)
  if m and A.raise(m, N.stretcher.share, s) and O.seen(m) then QM.Particles.spawn("wh_up", m.x, m.y) end
end
W.skill("patch_up", {
  use = 1, aim = "friend", range = 260, cooldown = 15, level = 1,
  can = function(s, _, _, m) return m ~= nil and m.faction == s.faction and A.fit(m) and m.health < m.maxHealth end,
  run = function(s, _, _, m) work(s, { what = "patch", id = m.id, x = m.x, y = m.y, takes = N.patch_up.takes, sound = "healSound" }) end,
  want = function(g)
    local s = O.first(g, "patch_up")
    if not s then return end
    local worst
    A.near(s.x, s.y, 260, function(m) if m.health < m.maxHealth * 0.5 and (not worst or m.health < worst.health) then worst = m end end, g.side)
    if worst then return 0.6, worst.x, worst.y, worst end
  end,
})
function done.patch(_, j)
  local m = A.by_id(j.id)
  if not (m and A.fit(m)) then return end
  A.heal(m, N.patch_up.heals)
  if O.seen(m) then QM.Particles.spawn("wh_up", m.x, m.y) end
end
W.skill("stimms", {
  use = 1, aim = "friend", range = 260, cooldown = 40,
  can = function(s, _, _, m) return m ~= nil and O.guard(m) and m.faction == s.faction and A.fit(m) end,
  run = function(s, _, _, m) work(s, { what = "inject", id = m.id, x = m.x, y = m.y, takes = 1, sound = "healSound" }) end,
  want = function(g, view)
    local s, best, most = O.first(g, "stimms"), nil, 1
    if not s then return end
    A.near(s.x, s.y, 260, function(m)
      local n = m ~= s and O.close(view, m, 200) or 0
      if n > most then best, most = m, n end
    end, g.side)
    if best then return 0.5, best.x, best.y, best end
  end,
})
function done.inject(_, j)
  local m = A.by_id(j.id)
  if not (m and A.fit(m)) then return end
  O.unpin(m)
  lasting(m, "stimms", N.stimms.lasts)
end

-- The Combat Engineer. --------------------------------------------------------------------------------------------------
W.trait("combat_engineer", {
  every = 1,
  tick = function(s)
    local best, least
    for _, m in ipairs(player.mineField) do
      local d = m.faction ~= s.faction and distance(s, m)
      if d and d <= N.engineer.sees and los(s.x, m.x, s.y, m.y) then
        if s.faction == "allied" and m.flagged == 0 then
          m.flagged = 1
          floatyText(m, mineDetectTxt)
        end
        if d <= N.engineer.clears and (not least or d < least) then best, least = m, d end
      end
    end
    -- From the edge of it, or it would go off.
    if best and not A.busy(s) and s.pinned == 0 and not own(s).job and not nearest(s, 200) then
      work(s, { what = "clear", x = best.x, y = best.y, reach = 45, takes = N.engineer.takes, sound = "jamFix" })
    end
  end,
})
function done.clear(s, j)
  for i, m in ipairs(player.mineField) do
    if m.faction ~= s.faction and (m.x - j.x) ^ 2 + (m.y - j.y) ^ 2 < 4 then
      table.remove(player.mineField, i)
      hear("mineDisarmSound", s)
      return
    end
  end
end
W.skill("sandbag_wall", {
  use = 1, aim = "ground", range = 300, cooldown = 45, level = 1,
  can = function(_, x, y) return QM.Map.fits({ x - 25, y - 50, x + 25, y + 50 }, { roads = true }) end,
  run = function(s, x, y)
    work(s, { what = "sandbags", x = x - O.toward(s.faction) * 40, y = y, wall = x, reach = 22, takes = N.sandbag_wall.takes, sound = "buildSound", dirt = true })
  end,
  want = ahead("sandbag_wall", 40, 0.6),
})
function done.sandbags(s, j) QM.Map.place("sandBags", j.wall, j.y, { cover = N.sandbag_wall.cover, side = s.faction, id = W.id("sandbags") }) end

W.skill("melta_charge", {
  use = 1, aim = "ground", range = 400, cooldown = 60,
  run = function(s, x, y)
    local v = foe_vehicle(s.faction, x, y, N.melta_charge.near)
    work(s, {
      what = "charge", x = v and v.x or x, y = v and v.y or y, id = v and v.id, machine = v ~= nil, reach = v and 75 or 45,
      takes = N.melta_charge.takes, sound = "tntPlace",
    })
  end,
  want = at_a_vehicle("melta_charge", 400),
})
function done.charge(s, j)
  -- On a vehicle it goes where the vehicle goes.
  thing("charge", s.faction, j.x, j.y, N.melta_charge.fuse, { id = j.id })
  QM.AI.move(s, s.x - O.toward(s.faction) * 150, s.y, true)
  A.busy(s, N.melta_charge.fuse)
end
function each.charge(t, dt, now)
  local v = t.id and machine(t.id)
  if v and alive(v) then t.x, t.y = v.x, v.y end
  if now + dt < t.till then return end
  createExplosion(W.id("melta_charge"), t.x, t.y)
  return true
end
W.skill("minefield", {
  use = 1, aim = "ground", range = 350, cooldown = 90,
  run = function(s, x, y)
    work(s, { what = "row", x = x, y = on_map(y - (N.minefield.mines - 1) / 2 * N.minefield.gap), reach = 25, takes = N.minefield.takes, left = N.minefield.mines, till = W.now() + 45 })
  end,
  want = ahead("minefield", 220, 0.7),
})
function done.row(s, j)
  mine(s.faction, j.x, j.y, "minefield")
  j.left, j.ready = j.left - 1, nil
  j.y = j.y + N.minefield.gap
  if j.left > 0 and j.y < QM.Camera.height() - 15 then own(s).job = j end
end

-- The Ratling. ----------------------------------------------------------------------------------------------------------
W.trait("shoot_sharp_and_scarper", {})
W.skill("pick_your_target", {
  use = 1, aim = "none", cooldown = 30, level = 1,
  can = function(s) return O.leader_in_sight(s) ~= nil end,
  run = function(s)
    local e = O.leader_in_sight(s)
    own(s).picked = { id = e.id, at = W.now() + 1.5 }
    pose(s, "aim", 1.4)
    face(s, e)
    e.flagged = max(e.flagged, 5)
    hear("binoSound", s)
  end,
  want = function(g)
    local s = O.first(g, "pick_your_target")
    if s and O.leader_in_sight(s) then return 0.9 end
  end,
})
-- Whoever leads the others: an officer, a node, or the first of a group.
function O.leader_in_sight(s)
  return nearest(s, N.pick.reach, function(e)
    if not e.wh then return false end
    local unit, g = A.unit(e), W.groups.of(e)
    return (unit.commands or unit.node or unit.leads and not unit.mob or g and g.leader == e.id and #g.members > 1) and los2(s, e)
  end)
end
W.skill("spotters_mark", {
  use = 1, aim = "enemy", range = 900, cooldown = 30,
  can = function(s, _, _, e) return e ~= nil and e.faction ~= s.faction and e.wh ~= nil end,
  run = function(s, _, _, e)
    e.wh.marked = W.now() + N.spotters_mark.lasts            -- vehicles.lua and the cards ask for it too
    thing("mark", s.faction, e.x, e.y, N.spotters_mark.lasts, { id = e.id })
    pose(s, "observe", 1)
    face(s, e)
    hear("binoSound", s)
  end,
  want = at_a_crowd("spotters_mark", 900, 150, 4),
})
function each.mark(t)
  local e = A.by_id(t.id)
  if not (e and A.fit(e)) then return true end
  t.x, t.y, e.flagged = e.x, e.y, max(e.flagged, 1)
end

-- Everybody whose shot does something more. -----------------------------------------------------------------------------
local bursting = {}                                           -- soldiers in a long burst, rebuilt when a battle goes on
local function pin(e)
  if e.pinned == 1 or e.onFire > 0 or e.health <= 10 or chance(100) <= QM.Buffs.total(e, "pin_resist") then return end
  e.state, e.pinned, e.aim, e.targetx, e.targety = underCover(e) and "pinCover" or "pinned", 1, 0, e.x, e.y
end
local function drive_out(e, s)
  if A.busy(e) or not underCover(e) then return end
  local d = max(1, distance(e, s))
  e.pinned, e.state = 0, "idle"
  QM.AI.move(e, e.x + (e.x - s.x) / d * N.driven.back, on_map(e.y + (e.y - s.y) / d * N.driven.back), true)
  A.busy(e, 2)
end
local fired = {
  shoot_sharp_and_scarper = function(s, e, o)
    if o.slip or not (underCover(s) or closeTree(s)) then return end
    local d = max(1, distance(s, e))
    o.slip = { at = W.now() + 0.6, x = s.x + (s.x - e.x) / d * N.scarper.back, y = on_map(s.y + (s.y - e.y) / d * N.scarper.back) }
  end,
  heavy_bolter = function(s, e)
    if not e.weapon then return end
    A.near(e.x, e.y, N.heavy_bolter.round, function(m) if chance(100) <= N.heavy_bolter.pins then pin(m) end end, e.faction)
  end,
  jungle_fighter = function(s, _, o)
    o.loud = W.now()
    hide(s, false)
  end,
  special_weapons = function(s, e)
    if s.weapon.tag == "wh_flamer" then A.near(e.x, e.y, N.driven.near, function(m) drive_out(m, s) end, e.faction) end
  end,
}
QM.Events.on("soldier_fired", function(s, e, hit)
  if not O.guard(s) or not e then return end
  local o = own(s)
  if o.first then
    if hit and o.first > W.now() then o.twice = W.now() + 1 end
    o.first = nil
  end
  local does = fired[A.unit(s).traits[1]]
  if does then does(s, e, o) end
  if A.rule(s).plants and does ~= fired.jungle_fighter then fired.jungle_fighter(s, e, o) end
end, W.id("guard_units"))
O.steps[#O.steps + 1] = function(s, o, now)
  if o.slip and now >= o.slip.at then
    if not o.slip.gone then
      o.slip.gone, o.slip.at = true, now + N.scarper.hidden
      o.job = nil
      QM.AI.move(s, o.slip.x, o.slip.y, true)
      A.busy(s, N.scarper.hidden)
      s.actionTimer = N.scarper.hidden / 2
      hide(s, true)
    else
      o.slip = nil
      hide(s, false)
    end
  end
  if o.picked and now >= o.picked.at then
    local e = A.by_id(o.picked.id)
    o.picked = nil
    if e and A.fit(e) and s.pinned == 0 and los2(s, e) then sure_shot(s, e, N.pick.times) end
  end
end

-- Weapon teams. ---------------------------------------------------------------------------------------------------------
W.trait("heavy_bolter", {})
local function in_sight(s, reach) return nearest(s, reach, function(e) return los2(s, e) end) end
W.skill("long_burst", {
  use = 1, aim = "none", cooldown = 30, level = 1,
  can = function(s) return s.weapon.jammed ~= 1 and in_sight(s, s.weapon.range * 2) ~= nil end,
  run = function(s)
    own(s).burst = W.now() + N.long_burst.lasts
    s.weapon.ammo = s.weapon.maxAmmo
    bursting[#bursting + 1] = s
  end,
  want = near_him("long_burst", 500, 4),
})
W.every(N.long_burst.gap, function()
  for i = #bursting, 1, -1 do
    local s = bursting[i]
    local o = s.wh.guard
    local e = A.fit(s) and s.pinned == 0 and W.now() < (o.burst or 0) and s.weapon.ammo > 0 and in_sight(s, s.weapon.range * 2)
    if e then
      s.currentROF, s.weapon.jammed = 1, 0
      QM.AI.shoot(s, e)
      s.actionTimer = 0.5
    elseif not A.fit(s) or W.now() >= (o.burst or 0) then
      o.burst, s.weapon.ammo, s.currentROF, s.actionTimer = nil, 0, 0, 0.2
      table.remove(bursting, i)
    end
  end
end, OWNER)

-- The one with the heaviest armour he can see, or nil: vehicles first, then whoever has any.
local function heaviest(s)
  local list = {}
  for _, v in ipairs(player.deployedVehicles) do
    if v.faction ~= s.faction and alive(v) and distance(s, v) <= N.lascannon.reach and QM.AI.worth(v) then list[#list + 1] = { v, 100 + (v.wh and v.wh.armour.front or 0) * 10 + v.maxHealth / 1000 } end
  end
  A.near(s.x, s.y, N.lascannon.reach, function(e)
    if e.wh and (e.wh.armour or 0) > 0 and (e.faction == "allied" or e.flagged > 0) then list[#list + 1] = { e, e.wh.armour * 10 + e.maxHealth / 1000 } end
  end, W.other(s.faction))
  table.sort(list, function(a, b) return a[2] > b[2] end)
  for _, it in ipairs(list) do if los3(s, it[1]) then return it[1] end end
end
W.trait("lascannon", {
  every = 1,
  tick = function(s)
    local g = W.groups.of(s)
    if g and g.order and g.order.attack or own(s).aims then return end      -- he has been told whom
    local e = heaviest(s)
    if e then QM.AI.target(s, e) end
  end,
})
local function his_target(s)
  local order = QM.AI.order(s)
  local e = order and order.target
  return e and e.health > 0 and los3(s, e) and e or heaviest(s) or (in_sight(s, N.lascannon.reach))
end
W.skill("take_your_time", {
  use = 1, aim = "none", cooldown = 30, level = 1,
  can = function(s) return s.weapon.ammo > 0 and his_target(s) ~= nil end,
  run = function(s)
    local e = his_target(s)
    pose(s, "proneAim", N.take_your_time.takes)
    face(s, e)
    own(s).aims = { id = e.id, machine = QM.AI.is_vehicle(e), at = W.now() + N.take_your_time.takes, from = W.now() }
    hear("binoSound", s)
  end,
  want = function(g)
    local s = O.first(g, "take_your_time")
    if s and heaviest(s) then return 0.8 end
  end,
})
O.steps[#O.steps + 1] = function(s, o, now)
  local a = o.aims
  if not a then return end
  local e = a.machine and machine(a.id) or not a.machine and A.by_id(a.id)
  if s.pinned == 1 or not (e and e.health > 0 and e.dead ~= 1) then
    o.aims = nil
    return
  end
  face(s, e)
  if now < a.at then return end
  o.aims, o.pose = nil, nil
  sure_shot(s, e, 1)
  if a.machine and e.health > 0 and e.dead ~= 1 then e.immobilized = max(e.immobilized or 0, N.take_your_time.stops) end
end

-- The Special Weapons Trooper. ------------------------------------------------------------------------------------------
W.trait("special_weapons", {})
local function burst_of_fuel(s, e)
  local n = N.fuel_burst
  local a, facing = atan2(e.y - s.y, e.x - s.x), nil
  face(s, e)
  s.state, s.stateTimer, s.actionTimer, s.flagged = "fire", 0.8, 1.5, 15
  facing = a - pi / 2
  QM.Fire.spray({ x = s.x, y = s.y, rotation = facing, faction = s.faction, by = s }, { range = n.reach, cone = n.cone, width = 14, chance = 60, friendly = false, flash = true })
  A.near(s.x, s.y, n.reach, function(m, d)
    local off = math.abs((atan2(m.y - s.y, m.x - s.x) - a + pi) % (2 * pi) - pi)
    if math.deg(off) <= n.cone then
      A.hurt(m, n.hurts * (1 - d / n.reach / 2), { kind = "fire", by = s, weapon = s.weapon.tag })
      drive_out(m, s)
    end
  end, W.other(s.faction))
  for i = 1, 5 do
    local d = n.reach * i / 5
    QM.Fire.start(s.x + cos(a) * d + chance() * 40 - 20, s.y + sin(a) * d + chance() * 40 - 20, { size = 5, time = 8 })
  end
  thing("flames", s.faction, s.x, s.y, 0.7, { a = a, r = n.reach })
  s.weapon.ammo = max(0, s.weapon.ammo - 1)
  hear("flamerSound", s)
end
local function overcharge(s, e)
  if s.weapon.tag == "wh_plasma_gun" then
    face(s, e)
    s.state, s.stateTimer, s.actionTimer, s.flagged = "fire", 0.5, 2, 15
    s.weapon.ammo = max(0, s.weapon.ammo - 1)
    QM.Ordnance.launchFlat(s, QM.Ordnance.byId[W.id("plasma_overcharge")], e.x, e.y, e)
    thing("glow", s.faction, s.x, s.y, 0.5)
    hear("rocketFire", s)
    if chance() < N.overcharge.hot then W.shots.overheat(s) end
  else sure_shot(s, e, N.overcharge.times) end
end
W.skill("overcharge_or_fuel_burst", {
  use = 1, aim = "enemy", range = 400, cooldown = 25, level = 1,
  can = function(s, _, _, e)
    local reach = s.weapon.tag == "wh_flamer" and N.fuel_burst.reach or s.weapon.range * 1.3
    return e ~= nil and e.faction ~= s.faction and s.weapon.ammo > 0 and distance(s, e) <= reach and los2(s, e)
  end,
  run = function(s, _, _, e)
    if s.weapon.tag == "wh_flamer" then burst_of_fuel(s, e) else overcharge(s, e) end
  end,
  want = function(g)
    local s = O.first(g, "overcharge_or_fuel_burst")
    local e = s and in_sight(s, s.weapon.tag == "wh_flamer" and N.fuel_burst.reach or s.weapon.range)
    if e then return 0.7, e.x, e.y, e end
  end,
})

-- Kasrkin. --------------------------------------------------------------------------------------------------------------
W.trait("warrior_elite", {})                                  -- guard.lua asks for it when he hears an Order
W.skill("breach", {
  use = "all", aim = "none", cooldown = 45,
  run = function(s)
    O.unpin(s)
    lasting(s, "breach", N.breach.lasts)
    own(s).breach = W.now()
    hear("foley", s, 0.6)
  end,
  want = function(g, view)
    local s = O.first(g, "breach")
    if s and s.moving == 1 and O.close(view, s, 450) >= 2 then return 0.7 end
  end,
})
O.steps[#O.steps + 1] = function(s, o, now)
  if not o.breach then return end
  if not has(s, "breach") then o.breach = nil return end
  if s.moving == 0 or now < o.breach or s.weapon.ammo <= 0 then return end
  local e = in_sight(s, s.weapon.range * 1.5)
  if not e then return end
  o.breach = now + N.breach.gap
  s.currentROF, s.weapon.jammed = 1, 0
  QM.AI.shoot(s, e)
  s.temporaryStop = 0
end
W.skill("melta_mine", { use = 1, aim = "ground", range = 300, cooldown = 60, run = lay("melta_mine", N.melta_mine.takes), want = ahead("melta_mine", 160, 0.5) })

-- Ogryns. ---------------------------------------------------------------------------------------------------------------
W.trait("ogryn", {})
QM.Buffs.class("wh_ogryn", W.id("never_pinned"))
local function floor_him(s, e, n)
  knock_down(e, n.down, s, n.push)
  A.hurt(e, n.hurts, { kind = "charge", by = s })
  hear("cqcHit", e)
end
W.skill("charge", {
  use = "all", aim = "ground", range = 450, cooldown = 30, level = 1,
  run = function(s, x, y)
    group_charge(s)
    -- Each straight ahead, so that they come in a line and don't all run over one spot.
    local g = W.groups.of(s)
    local cx, cy = s.x, s.y
    if g then cx, cy = W.groups.centre(g) end
    own(s).ram = { x = x + (s.x - cx) * 0.5, y = on_map(y + (s.y - cy)), till = W.now() + N.ogryn.lasts, hit = {} }
    hold(s, "charging", true)
    say(s, "Charge!")
  end,
  want = near_him("charge", 350, 3),
})
O.steps[#O.steps + 1] = function(s, o, now)
  local r = o.ram
  if not r then return end
  A.busy(s, 0.5)
  A.near(s.x, s.y, N.ogryn.round, function(e)
    if not r.hit[e.id] then
      r.hit[e.id] = true
      floor_him(s, e, N.ogryn)
    end
  end, W.other(s.faction))
  if now >= r.till or (s.x - r.x) ^ 2 + (s.y - r.y) ^ 2 < 25 ^ 2 then
    o.ram = nil
    hold(s, "charging", false)
    QM.AI.clear(s)
    if s.wh.post then s.wh.post.x, s.wh.post.y = s.x, s.y end
  elseif not QM.AI.order(s) then QM.AI.move(s, r.x, r.y, true) end
end

local function officer_near(s, reach)
  local best, least
  A.near(s.x, s.y, reach, function(m, d) if O.guard(m) and A.unit(m).commands and (not least or d < least) then best, least = m, d end end, s.faction)
  return best
end
W.skill("big_lad", {
  use = 1, aim = "none", cooldown = 40,
  can = function(s) return officer_near(s, N.big_lad.reach) ~= nil end,
  run = function(s)
    own(s).shields = { id = officer_near(s, N.big_lad.reach).id, till = W.now() + N.big_lad.lasts }
    say(s, "Behind me!")
  end,
  want = function(g, view)
    local s = O.first(g, "big_lad")
    local m = s and officer_near(s, N.big_lad.reach)
    if m and O.close(view, m, 500) >= 2 then return 0.8 end
  end,
})
O.steps[#O.steps + 1] = function(s, o, now)
  local p = o.shields
  if not p then return end
  local m = A.by_id(p.id)
  if now >= p.till or not (m and A.fit(m)) then
    o.shields = nil
    QM.AI.clear(s)
    return
  end
  local e = nearest(m, 900)
  local a = e and atan2(e.y - m.y, e.x - m.x) or O.toward(s.faction) == 1 and 0 or pi
  local x, y = m.x + cos(a) * N.big_lad.before, m.y + sin(a) * N.big_lad.before
  A.busy(s, 0.5)
  if (s.x - x) ^ 2 + (s.y - y) ^ 2 > 18 ^ 2 then QM.AI.move(s, x, y, true) end
end
-- What is meant for the officer hits the one who stands before him.
O.wounds[#O.wounds + 1] = function(s, amount, source)
  if source.kind ~= "shot" and source.kind ~= "vehicle_gun" or not A.unit(s).commands then return end
  local lad
  A.near(s.x, s.y, 70, function(m)
    local p = m.wh and m.wh.guard and m.wh.guard.shields
    if p and p.id == s.id then lad = m return true end
  end, s.faction)
  if not lad then return end
  A.hurt(lad, amount, { kind = source.kind, by = source.by, weapon = source.weapon, paced = true })
  return 0
end

-- Bullgryns. ------------------------------------------------------------------------------------------------------------
W.trait("shield", {})
local function has_shield(s) return O.guard(s) and A.has(s, "shield") and not (s.wh.guard and s.wh.guard.planted) and s.state ~= "pinned" end
local function between(m, s, by)
  -- Behind him as seen from whoever fires, and close to that line.
  local a = atan2(s.y - by.y, s.x - by.x)
  local dx, dy = m.x - s.x, m.y - s.y
  return dx * cos(a) + dy * sin(a) < 0 and math.abs(-dx * sin(a) + dy * cos(a)) < 32
end
O.wounds[#O.wounds + 1] = function(s, amount, source)
  local by = source.by
  if source.kind ~= "shot" or not by then return end
  local who = has_shield(s) and QM.Buffs.in_front(s, by) and s or nil
  if not who then
    A.near(s.x, s.y, N.shield.behind, function(m)
      if m ~= s and has_shield(m) and between(m, s, by) then who = m return true end
    end, s.faction)
  end
  if not who or chance() >= N.shield.stops then return end
  bits("spark2", who.x, who.y, 3)
  hear("glancingBlow", who, 0.4)
  return 0
end
W.skill("plant_the_shield", {
  use = 1, aim = "none", cooldown = 45, level = 1,
  run = function(s) work(s, { what = "plant", x = s.x, y = s.y, takes = N.plant.takes, sound = "metalSlam" }) end,
  want = function(g, view)
    local s = O.first(g, "plant_the_shield")
    if s and s.moving == 0 and O.close(view, s, 600) >= 3 then return 0.6 end
  end,
})
local function planted(p) return QM.Map.objects({ placed = W.id("shield"), near = { p.x, p.y, 6 } })[1] end
function done.plant(s)
  local dir = O.toward(s.faction)
  local x = s.x + dir * 34
  QM.Map.place("prop", x, s.y, {
    image = QM.Files.image(MOD, "assets/weapons/top_wh_slab_shield.png"), image_key = W.id("slab_shield"), size = 28, rotation = -90 * dir,
    cover = { shape = "sides", value = N.plant.cover, length = 90, width = 50, gap = 5 }, side = s.faction, id = W.id("shield"),
  })
  own(s).planted = { x = x, y = s.y, till = W.now() + N.plant.lasts }
end
-- He takes it up again when the time is over or he walks away from it.
O.steps[#O.steps + 1] = function(s, o, now)
  local p = o.planted
  if not p or now < p.till and (s.x - p.x) ^ 2 + (s.y - p.y) ^ 2 < 90 ^ 2 then return end
  local it = planted(p)
  if it then QM.Map.remove(it.entry) end
  o.planted = nil
end
W.on("soldier_dead", function(s) if s.wh.guard then s.wh.guard.planted = nil end end, OWNER)     -- then it stays where it stands

W.skill("bash", {
  use = 1, aim = "enemy", range = N.bash.reach, cooldown = 15,
  can = function(s, _, _, e) return e ~= nil and e.faction ~= s.faction end,
  run = function(s, _, _, e) own(s).bash = { id = e.id, till = W.now() + N.bash.lasts } end,
  want = near_him("bash", N.bash.reach, 1),
})
O.steps[#O.steps + 1] = function(s, o, now)
  local b = o.bash
  if not b then return end
  local e = A.by_id(b.id)
  if now >= b.till or not (e and A.fit(e)) or s.pinned == 1 then
    o.bash = nil
    QM.AI.clear(s)
    return
  end
  if distance(s, e) > 42 then
    A.busy(s, 0.5)
    QM.AI.move(s, e.x, e.y, true)
    return
  end
  o.bash = nil
  pose(s, "attack2", 0.5)
  face(s, e)
  floor_him(s, e, N.bash)
  hear("metalSlam", s)
end

-- The Enginseer. --------------------------------------------------------------------------------------------------------
W.trait("enginseer", {
  every = 1,
  tick = function(s, dt)
    if s.pinned == 1 then return end
    local v = vehicle(s.x, s.y, N.repair.reach, function(v) return v.faction == s.faction and v.health < v.maxHealth end)
    if not v then return end
    V.repair(v, N.repair.health * dt)
    bits("spark2", (s.x + v.x) / 2, (s.y + v.y) / 2, 10)
    if chance(3) == 1 then
      hear("repairSound", s, 0.4)
      bits("repairDebris", v.x, v.y, 3)
    end
  end,
})
local function can_bless(side) return function(v) return v.faction == side and v.wh ~= nil and not v.wh.blessed and not v.wh.disabled end end
W.skill("omnissiahs_blessing", {
  use = 1, aim = "vehicle", range = 300, cooldown = 45, level = 1,
  can = function(s, _, _, v) return v ~= nil and can_bless(s.faction)(v) end,
  run = function(s, _, _, v)
    V.bless(v)
    thing("blessed", s.faction, v.x, v.y, 1e9, { id = v.id })
    pose(s, "flare3", 1.2)
    face(s, v)
    hear("call_guard", s, 0.6)
  end,
  want = function(g, view)
    local s = O.first(g, "omnissiahs_blessing")
    local v = s and vehicle(s.x, s.y, 300, can_bless(g.side))
    if v and O.close(view, v, 700) > 0 then return 0.6, v.x, v.y, v end
  end,
})
function each.blessed(t)
  local v = machine(t.id)
  if not (v and alive(v)) then return true end
  t.x, t.y = v.x, v.y
  if v.wh.blessed then return end
  thing("saved", t.side, v.x, v.y, 0.8)
  return true
end
local function disabled(v) return v.wh ~= nil and (v.wh.disabled or (v.immobilized or 0) > 0) end
W.skill("restart_a_disabled_one", {
  use = 1, aim = "vehicle", range = 400, cooldown = 30,
  can = function(s, _, _, v) return v ~= nil and v.faction == s.faction and disabled(v) end,
  run = function(s, _, _, v)
    work(s, { what = "restart", id = v.id, machine = true, x = v.x, y = v.y, reach = 80, takes = N.restart.takes, sound = "repairSound", till = W.now() + 30 })
  end,
  want = function(g)
    local s = O.first(g, "restart_a_disabled_one")
    local v = s and vehicle(s.x, s.y, 400, function(v) return v.faction == g.side and disabled(v) end)
    if v then return 0.8, v.x, v.y, v end
  end,
})
function done.restart(_, j)
  local v = machine(j.id)
  v.immobilized = 0
  V.restart(v)
  bits("repairDebris", v.x, v.y, 12)
  hear("deBuffSound", v)
end

W.on("battle_start", function()
  bursting = {}
  for _, s in ipairs(player.deployedTroops) do if s.wh and s.wh.guard and s.wh.guard.burst then bursting[#bursting + 1] = s end end
end, OWNER)

-- What guard_support.lua and guard_regiments.lua build with.
O.units = {
  numbers = N, has = has, machine = machine, vehicle = vehicle, foe_vehicle = foe_vehicle, alive = alive, on_map = on_map, bits = bits,
  work = work, done = done, thing = thing, each = each, lasting = lasting, throw = throw, hide = hide, spring = spring, pin = pin,
  fired = fired, in_sight = in_sight, near_him = near_him, at_a_crowd = at_a_crowd,
}
require("mud_and_blood_40000/guard_looks")
return N
