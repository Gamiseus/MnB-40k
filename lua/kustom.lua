-- Kustom jobs: what a Mek has added to somebody's gun, one good thing and one bad one. Also Red Wheels, which are for a vehicle.
--
-- soldier.wh.kustom, or a vehicle's, is { upgrade, problem, gun = the weapon's tag, broken }, ids of data/kit.lua, and it's gone when he
-- takes up another gun. A campaign draws them (W.kustom.draw) and puts them on the sheet of whoever has the equipment.
local W = MnB40k
local A, O, V, G = W.army, W.orks, W.vehicles, W.groups
local M = {}
local OWNER = W.id("kustom")
local atan2, cos, sin, sqrt, max, pi = math.atan2, math.cos, math.sin, math.sqrt, math.max, math.pi
local chance = W.rng("kustom")
local KIT = W.data("kit")

-- The numbers the design leaves open, or says in words. ------------------------------------------------------------------
local BARRELS = { hit = 0.6, miss = 0.2 }             -- how often each of the other two shots hits when the first did, and when it didn't
local BOOM = { r = 45, hurts = 14 }
local BOUNCE = { often = 0.5, far = 170, hurts = 0.7 }
local NOISE = { pins = 15, near = 45 }                -- in a hundred, for everybody that near
local ZAP = 3
local SNIFF = 250
local KICK = 2
local HOT = { shots = 10, hurts = 5, cools = 5 }
local TON = 0.8
local SMOKE = 600
local BACK = { one_in = 6, far = 150 }
local TEEF = { every = 5 }
local BLOWS = { one_in = 50, r = 90, hurts = 90 }
local WHEELS = { faster = 1.2, near = 260 }
M.SHINY = 4 / 3

-- What there is, and what makes a difference to which gun. --------------------------------------------------------------
-- needs: shots (so many in the magazine), bullets (it fires neither a rocket nor a flame), cold (no flame), weak (its penetration can
-- still grow), blunt (he has nothing to strike with), ork, campaign. car: a vehicle's gun can have it as well.
local PARTS = {
  more_barrels = { cold = true, shots = 3 }, bigger_bullets = { cold = true, weak = true, car = true }, longer_barrel = { cold = true }, big_drum = {},
  stabby_bit = { blunt = true }, burny_bit = { cold = true, car = true }, boom_shots = { bullets = true, car = true }, bouncy_shots = { bullets = true },
  painted_red = { car = true }, noisy_bit = { cold = true }, zappy_bit = { cold = true, car = true }, sniffer_squig = {},
  big_kick = {}, stuck_trigger = { bullets = true, shots = 4 }, gets_hot = { shots = 10, car = true }, points_left = { bullets = true, car = true },
  weighs_a_ton = { car = true }, smokes_a_lot = { car = true }, goes_off_by_itself = { bullets = true }, backfires = { bullets = true },
  bits_fall_off = { campaign = true, car = true }, runs_on_teef = { ork = true }, too_shiny = { ork = true }, might_blow_up = {},
}
local function number(v) return type(v) == "table" and (v.max or v[2]) or type(v) == "number" and v or 0 end
local function suits(part, id, campaign)
  local unit, need = W.units[id] or W.data("vehicles")[id], PARTS[part]
  if need.campaign and not campaign then return false end
  if W.data("vehicles")[id] then return need.car == true end
  local gun = W.weapons[unit.weapon]
  local flame, rocket = gun.damage == "fire", tostring(gun.route):find("fires", 1, true) ~= nil
  local shots = gun.magazine == "random" and 40 or number(gun.magazine)
  return not (need.cold and flame or need.bullets and (flame or rocket) or need.weak and number(gun.penetration) >= 3
    or need.blunt and unit.also ~= nil or need.ork and unit.army ~= "orks" or need.shots and shots < need.shots)
end
--- Whether a Mek can do anything with what a unit or a vehicle has: it needs a gun.
function M.takes(id)
  local unit = W.units[id]
  if not unit then
    local guns = W.data("vehicles")[id]
    return guns ~= nil and not guns.monster
  end
  local gun = W.weapons[unit.weapon]
  return gun ~= nil and gun.magazine ~= nil and not unit.monster
end
--- One of each list that makes a difference to that unit's gun. roll(n) gives 1 to n. campaign: the ones that cost something between battles too.
function M.draw(id, roll, campaign)
  local function pick(list)
    local out = {}
    for part in pairs(list) do if suits(part, id, campaign) then out[#out + 1] = part end end
    table.sort(out)
    return out[roll(#out)]
  end
  local upgrade = pick(KIT.kustom_upgrades)
  return { upgrade = upgrade, problem = pick(KIT.kustom_problems) }
end
--- What the design says of a job: the upgrade's row and the problem's, each with name and text.
function M.rows(job) return KIT.kustom_upgrades[job.upgrade], KIT.kustom_problems[job.problem] end

-- Giving it to him. -----------------------------------------------------------------------------------------------------
local guns = {}                                                    -- soldiers with one on this field, and what needn't be saved of each
local own_shot = false                                             -- a shot of ours, which mustn't start all this again
local STATIC = {
  longer_barrel = function(w) w.range = w.range * 4 / 3 end,
  big_drum = function(w) w.maxAmmo, w.ammo = w.maxAmmo * 2, w.ammo * 2 end,
}
--- Puts a job on somebody's gun, or on the guns of a vehicle.
function M.give(s, job)
  s.wh.kustom = { upgrade = job.upgrade, problem = job.problem, broken = job.broken, gun = s.weapon and s.weapon.tag }
  if job.problem == "weighs_a_ton" then s.speed = s.speed * TON end
  if s.weapon then
    if not job.broken and STATIC[job.upgrade] then STATIC[job.upgrade](s.weapon) end
    guns[s] = {}
  elseif job.upgrade == "painted_red" and not job.broken then
    s.wh.quicker, s.wh.rate = 1.25, 1.25                         -- ork_units.lua works out the second one for Orks
  end
end
local function has(s, part)
  local job = s and s.wh and s.wh.kustom
  if not job or s.weapon and s.weapon.tag ~= job.gun then return false end
  return job.problem == part or job.upgrade == part and not job.broken
end
M.has = has

local function hurt(e, amount, source)
  if e.weapon then return A.hurt(e, amount, source) end
  return V.hurt(e, amount, source)
end
local function shot_of(s) return { kind = "shot", by = s, weapon = s.weapon.tag } end
local function distance(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function bang(s, at, hits)
  own_shot = true
  local ok, err = pcall(O.bang, s, at, hits)
  own_shot = false
  if not ok then error(err, 0) end
end
-- Whoever stands first in the way of a shot, of either side.
local function in_the_way(s, x, y, reach, but)
  local best, least
  A.near(s.x, s.y, reach, function(o, d)
    if o ~= s and o ~= but and (not least or d < least) and O.in_line(s, x, y, o, reach) then best, least = o, d end
  end)
  return best
end
local function pin(e)
  if e.pinned == 1 or e.onFire > 0 or chance(100) <= QM.Buffs.total(e, "pin_resist") then return end
  e.state, e.pinned, e.aim, e.targetx, e.targety = underCover(e) and "pinCover" or "pinned", 1, 0, e.x, e.y
end

-- What happens with a shot. fn(s, target, hit, m), m is what is remembered of him. ----------------------------------------
local FIRED = {}
function FIRED.more_barrels(s, e, hit)
  local w = s.weapon
  local round = QM.Ordnance.byId[W.id(w.tag:sub(4))]
  local fires = tostring((W.weapons[w.tag:sub(4)] or {}).route):find("fires", 1, true)
  for _ = 1, 2 do
    if w.ammo > 0 then
      w.ammo = w.ammo - 1
      if fires and round then QM.Ordnance.launchFlat(s, round, e.x + chance(60) - 30, e.y + chance(60) - 30, e)
      else
        local hits = chance() < (hit and BARRELS.hit or BARRELS.miss)
        W.shots.shot(w.tag, s.x, s.y, e, hits)
        if hits then hurt(e, w.damage, shot_of(s)) end
      end
    end
  end
end
function FIRED.burny_bit(s, e, _, m)
  m.shots = (m.shots or 0) + 1
  if m.shots % 5 ~= 0 then return end
  if e.weapon then QM.Fire.light(e, s) else V.hurt(e, 20, { kind = "fire", by = s, pen = 1 }) end
  QM.Fire.start(e.x + chance(20) - 10, e.y + chance(20) - 10, { size = 3, time = 5 })
end
local booms = {}
function FIRED.boom_shots(s, e, hit)
  local x, y = e.x, e.y
  if hit == false then x, y = x + chance(90) - 45, y + chance(90) - 45 end
  booms[#booms + 1] = { x = x, y = y, t = 0 }
  A.near(x, y, BOOM.r, function(o)
    if o ~= s and not (hit and o == e) then A.hurt(o, BOOM.hurts, { kind = "blast", by = s, pen = 0 }) end
  end)
end
function FIRED.bouncy_shots(s, e, hit)
  if hit ~= false or chance() > BOUNCE.often then return end
  if not (QM.Map.in_building(e.x, e.y) or QM.Map.in_building(s.x, s.y) or QM.Obstacles.at(e.x + (e.x - s.x) * 0.2, e.y + (e.y - s.y) * 0.2)[1]) then return end
  local other, least
  A.near(e.x, e.y, BOUNCE.far, function(o, d) if o ~= e and (not least or d < least) then other, least = o, d end end, W.other(s.faction))
  other = other or e
  W.shots.shot(s.weapon.tag, e.x + (e.x - s.x) * 0.1, e.y + (e.y - s.y) * 0.1, other, true)
  QM.Sounds.play("metalHit" .. chance(6), 0.5 * stepScale(e))
  hurt(other, s.weapon.damage * BOUNCE.hurts, shot_of(s))
end
function FIRED.painted_red(s) s.stateTimer, s.actionTimer = s.stateTimer * 0.8, s.actionTimer * 0.8 end
function FIRED.noisy_bit(_, e)
  if e.weapon then A.near(e.x, e.y, NOISE.near, function(o) if chance(100) <= NOISE.pins then pin(o) end end, e.faction) end
end
function FIRED.big_kick(s)
  if s.weapon.ammo <= 0 then W.after(0.1, function() if A.fit(s) then O.knock_down(s, KICK) end end, OWNER) end
end
function FIRED.stuck_trigger(s, e, _, m)
  if s.weapon.ammo > 0 and not m.stuck then m.stuck = { x = e.x, y = e.y, id = e.id, t = 0 } end
end
function FIRED.gets_hot(s, _, _, m)
  m.heat = W.now() - (m.fired or -99) > HOT.cools and 1 or (m.heat or 0) + 1
  m.fired = W.now()
  if m.heat <= HOT.shots then return end
  hurt(s, HOT.hurts, { kind = "overheat", pen = 3 })
  QM.Particles.spawn("wh_smoke", s.x, s.y)
end
function FIRED.points_left(_, e, _, m)
  if m.target ~= e.id then m.void, m.target = W.now(), e.id end
end
function FIRED.smokes_a_lot(s)
  local puff = {}
  addParticle(puff, "blackSmoke", s.x, s.y, chance() * 2 * pi)
  puff.scale = 0.4
  table.insert(player.particles, puff)
  A.near(s.x, s.y, SMOKE, function() s.flagged = max(s.flagged, 20) return true end, W.other(s.faction))
end
function FIRED.backfires(s, e, _, m)
  if chance(BACK.one_in) > 1 then return end
  m.void, m.target = W.now(), e.id
  local d = max(1, distance(s, e))
  local x, y = s.x - (e.x - s.x) / d * BACK.far, s.y - (e.y - s.y) / d * BACK.far
  W.shots.shot(s.weapon.tag, s.x, s.y, { x = x, y = y }, true)
  QM.Particles.spawn("wh_smoke", s.x, s.y)
  local behind = in_the_way(s, x, y, BACK.far)
  if behind then A.hurt(behind, s.weapon.damage, shot_of(s)) end
end

local cars = setmetatable({}, { __mode = "k" })
local function fired(s, e, hit, m)
  for _, key in ipairs({ "problem", "upgrade" }) do
    local part = s.wh.kustom and s.wh.kustom[key]
    if FIRED[part] and has(s, part) then FIRED[part](s, e, hit, m) end
  end
end
QM.Events.on("soldier_fired", function(s, target, hit)
  if own_shot or not target or not (s.wh and s.wh.kustom) then return end
  guns[s] = guns[s] or {}
  fired(s, target, hit, guns[s])
end, OWNER)
W.on("vehicle_fired", function(v, target)
  if not v.wh.kustom or not target.x then return end
  cars[v] = cars[v] or {}
  -- What it fires may still be in the air.
  fired(v, target, nil, cars[v])
end, OWNER)

-- Wounds. ---------------------------------------------------------------------------------------------------------------
local function void(by)
  local m = by and by.wh and by.wh.kustom and (guns[by] or cars[by])
  return m and m.void == W.now()
end
QM.Damage.on(function(s, amount, source)
  if (source.kind == "shot" or source.kind == "vehicle_gun") and source.by ~= s and s.weapon and void(source.by) and not own_shot
    and (guns[source.by] or cars[source.by]).target == s.id then return 0 end
  if amount > 0 and s.wh and s.wh.kustom and has(s, "goes_off_by_itself") and A.fit(s) and s.weapon.ammo > 0 then
    guns[s] = guns[s] or {}
    if W.now() - (guns[s].off or -9) > 0.5 then
      guns[s].off = W.now()
      W.after(0.05, function()
        if not A.fit(s) or s.pinned == 1 or s.weapon.ammo <= 0 then return end
        local a, reach = chance() * 2 * pi, s.weapon.range * 0.7
        local spot = { x = s.x + cos(a) * reach, y = s.y + sin(a) * reach }
        local who = in_the_way(s, spot.x, spot.y, reach)
        s.weapon.ammo = s.weapon.ammo - 1
        bang(s, who or spot, who ~= nil)
      end, OWNER)
    end
  end
end, OWNER)
local through = A.through
function A.through(armour, source)
  if armour > 0 and (source.kind == "shot" or source.kind == "blast" or source.kind == "vehicle_gun") and has(source.by, "bigger_bullets") then armour = armour - 1 end
  return through(armour, source)
end
local machine = V.hurt
function V.hurt(v, amount, source)
  local by = source.by
  if by and by.wh and by.wh.kustom and source.kind ~= "fire" then
    if void(by) and (guns[by] or cars[by]).target == v.id then return 0 end
    if has(by, "zappy_bit") and v.wh and not v.wh.zapped and source.kind ~= "melee" then
      v.wh.zapped, v.wh.stalled = true, max(v.wh.stalled or 0, W.now() + ZAP)
      floatyText(v, "Zapped")
    end
  end
  return machine(v, amount, source)
end
local blade = W.shots.blade
function W.shots.blade(s) return has(s, "stabby_bit") and "wh_choppa" or blade(s) end

--- How much faster the itch builds in a mob where somebody has a gun that the others want.
function O.gun_itch(g)
  for s in pairs(guns) do if s.wh.group == g.id and has(s, "too_shiny") then return M.SHINY end end
  return 1
end

-- What goes on between shots. ---------------------------------------------------------------------------------------------
local function reloaded(s, m)
  m.loads = (m.loads or 0) + 1
  if has(s, "might_blow_up") and chance(BLOWS.one_in) == 1 then return M.blow_up(s) end
  if has(s, "runs_on_teef") and m.loads % TEEF.every == 0 then m.owes = true end
end
--- The gun goes off all at once: that's the end of it and of him.
function M.blow_up(s)
  createExplosion(W.id("kustom_gun_explodes"), s.x, s.y)
  A.near(s.x, s.y, BLOWS.r, function(e, d) if e ~= s then A.hurt(e, BLOWS.hurts * (1 - d / BLOWS.r * 0.6), { kind = "blast", by = s, pen = 1 }) end end)
  s.wh.kustom = nil
  guns[s] = nil
  QM.Damage.kill(s, { kind = "blast" })
end
W.every(0.25, function(dt)
  for s, m in pairs(guns) do
    if s.dead ~= 0 or not s.wh.kustom then guns[s] = nil
    elseif A.fit(s) then
      local ammo = s.weapon.ammo
      if (m.ammo or ammo) <= 0 and ammo > 0 then reloaded(s, m) end
      if guns[s] then
        if m.owes then
          if W.cards.spend(s.faction, 1) then m.owes = nil
          else
            -- Without a teef he waits. The game would go on loading, so the magazine stays empty.
            s.actionTimer = max(s.actionTimer, 0.6)
            if not m.told then floatyText(s, "It wants a teef") end
            m.told = true
          end
        else m.told = nil end
        m.ammo = s.weapon.ammo
        m.sniff = (m.sniff or 0) + dt
        if m.sniff >= 1 and has(s, "sniffer_squig") then
          m.sniff = 0
          A.near(s.x, s.y, SNIFF, function(e)
            if (e.stealth or 0) <= 0 and e.flagged > 0 then return end
            if hasBuffByTag("stealth", e) or hasBuffByTag("camo", e) then unstealth(e) end
            if O.ork(e) then O.buff(e, "ork_hidden", false) end
            for i = #e.buff, 1, -1 do if (e.buff[i].stealth or 0) > 0 then table.remove(e.buff, i) end end
            e.flagged, e.stealth = max(e.flagged, 4), 0
            if s.targetPointer == 0 and not A.busy(s) then QM.AI.target(s, e) end
          end, W.other(s.faction))
        end
      end
    end
  end
end, OWNER)
W.every(0.001, function(dt)
  for s, m in pairs(guns) do
    local t = m.stuck
    if t then
      if not A.fit(s) or s.pinned == 1 or s.weapon.ammo <= 0 then m.stuck = nil
      else
        t.t = t.t + dt
        if t.t >= max(0.08, s.weapon.rofTime < 5 and s.weapon.rofTime or 0.2) then
          t.t = 0
          A.busy(s, 0.4)
          local e, reach = O.thing(t.id), s.weapon.range
          if e and e.weapon and A.fit(e) then t.x, t.y = e.x, e.y else e = nil end
          local d = max(1, distance(s, t))
          local a = atan2(t.y - s.y, t.x - s.x) + (chance() - 0.5) * 0.15
          local spot = { x = s.x + cos(a) * reach, y = s.y + sin(a) * reach }
          -- Whoever stands before the target may get it as well.
          local who = chance(4) == 1 and in_the_way(s, spot.x, spot.y, e and d or reach) or e and chance(4) == 1 and e
          s.weapon.ammo = s.weapon.ammo - 1
          bang(s, who or spot, who and true or false)
          fired(s, who or { x = spot.x, y = spot.y, id = -1, weapon = who and who.weapon, faction = W.other(s.faction) }, who and true or false, m)
        end
      end
    end
  end
  for i = #booms, 1, -1 do
    booms[i].t = booms[i].t + dt
    if booms[i].t > 0.25 then table.remove(booms, i) end
  end
end, OWNER)
-- Everybody wants it when he falls: ork_acts.lua lets two of them fight over it.
W.on("soldier_down", function(s)
  if s.wh.kustom and has(s, "too_shiny") and O.ork(s) and not s.wh.kustom.dropped then
    s.wh.kustom.dropped = true
    O.drop(s.faction, s.x, s.y, s.weapon.tag:sub(4))
    O.crowd(s.faction).rest = 0
  end
end, OWNER)
W.on("soldier_dead", function(s)
  if s.wh.kustom and has(s, "too_shiny") and O.ork(s) and not s.wh.kustom.dropped and s.x < 10000 then O.drop(s.faction, s.x, s.y, s.weapon.tag:sub(4)) end
  guns[s] = nil
end, OWNER)

-- From a campaign. ----------------------------------------------------------------------------------------------------------
local function sheet(s)
  local data = W.state.battle and W.state.battle.spec.data
  return data and data.people and s.wh.roster and data.people[s.wh.roster] or nil
end
W.on("soldier_in", function(s)
  local mine = sheet(s)
  if mine and mine.kit == "kustom_job" and mine.kustom then M.give(s, mine.kustom) end
end, OWNER)
--- Red Wheels: it's a fifth faster, and the others race it.
function M.red_wheels(v) v.speed, v.wh.red_wheels = v.speed * WHEELS.faster, true end
W.on("group_in", function(g)
  if g.kind ~= "vehicle" then return end
  for _, v in ipairs(G.men(g)) do
    local mine = sheet(v)
    if mine and mine.kit == "kustom_job" and mine.kustom then M.give(v, mine.kustom) end
    if mine and mine.kit == "red_wheels" then M.red_wheels(v) end
  end
end, OWNER)
W.every(1, function()
  for _, v in ipairs(player.deployedVehicles) do
    local g = v.wh and v.wh.red_wheels and v.dead ~= 1 and G.of(v)
    if g and g.order and not v.wh.there and not v.wh.disabled then
      for _, other in ipairs(player.deployedVehicles) do
        local o = other ~= v and other.wh and other.faction == v.faction and not other.wh.red_wheels and not other.wh.disabled and G.of(other)
        if o and o ~= g and V.unit(other) and other.wh.there and other.wh.raced ~= g.order.x and distance(v, other) < WHEELS.near then
          other.wh.raced = g.order.x
          floatyText(other, "Race!")
          G.order(o, { x = g.order.x, y = g.order.y + (other.y < v.y and -110 or 110) })
        end
      end
    end
  end
end, OWNER)

W.on("battle_start", function()
  guns, booms, cars = {}, {}, setmetatable({}, { __mode = "k" })
  for _, s in ipairs(player.deployedTroops) do if s.wh and s.wh.kustom and s.dead == 0 then guns[s] = {} end end
end, OWNER)

W.on("ready", function()
  QM.Camera.on_map(function()
    if not booms[1] then return end
    local g = love.graphics
    for _, b in ipairs(booms) do
      local k = b.t / 0.25
      g.setColor(1, 0.7, 0.25, 0.7 * (1 - k))
      g.circle("fill", b.x, b.y, BOOM.r * (0.3 + 0.5 * k))
      g.setColor(1, 0.95, 0.7, 1 - k)
      g.circle("fill", b.x, b.y, BOOM.r * 0.25)
    end
    g.setColor(1, 1, 1)
  end, OWNER)
end, OWNER)

return M
