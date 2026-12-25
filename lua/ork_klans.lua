-- What an Ork's klan changes on the field. What it changes in a force and on its vehicles is in the pack (factions/orks.lua).
local W = MnB40k
local A, O, G, V = W.army, W.orks, W.groups, W.vehicles
local K = O.kit
local own, say, pose, face, distance, chance = O.own, O.say, O.pose, O.face, O.distance, O.chance
local sqrt, max = math.sqrt, math.max
local OWNER = W.id("ork_klans")

-- The numbers. ----------------------------------------------------------------------------------------------------------
local GOFFS = { harder = 1.2, slow = 14 }             -- hand to hand; seconds from one burst to the next. A buff in qm/20_orks.toml makes those shorter
local MOONS = { more = 3 }                           -- one shot in so many costs no round and makes the burst longer: half again as many in all
local SUNZ = { itch = 4 / 3 }
local SKULLS = { smells = 260, takes = 4, teef = 2, gun = 0.4, often = 2 }
local AXES = { quiet = 5 }                           -- seconds without a fight until they can hide
local HIRED = { lost = 0.5, edge = 130 }             -- the share of the army that has to be gone, when the other side has lost less

local function klan(s) return O.ork(s) and not s.wh.ride and s.wh.origin or nil end

-- Held for as long as he is one of them.
QM.Buffs.hold_with(function(s, out)
  local k = klan(s)
  if k == "goffs" then out[W.id("klan_goffs")] = true elseif k == "evil_sunz" then out[W.id("klan_evil_sunz")] = true end
end)

QM.Damage.on(function(s, amount, source)
  local by = source.by
  if source.kind == "melee" and by and by.weapon and by.faction ~= s.faction and klan(by) == "goffs" and not O.small(by) then return amount * GOFFS.harder end
end, OWNER)

QM.Events.on("soldier_fired", function(s)
  local k = klan(s)
  if k == "goffs" and (s.currentROF or 0) <= 0 then own(s).quiet = W.now() + GOFFS.slow end
  if k ~= "bad_moons" or s.weapon.ammo >= s.weapon.maxAmmo or chance(MOONS.more) > 1 then return end
  s.weapon.ammo = s.weapon.ammo + 1
  if s.weapon.action == "bolt" then return end
  s.currentROF = max(0, s.currentROF or 0) + 1
  s.stateTimer = (1 + chance(max(1, s.weapon.bulk))) / 10
  s.actionTimer = s.stateTimer
end, OWNER)

-- CUSTOM: he aims and doesn't fire. QM checked: reaction_bonus and burst_bonus are used, and together they take away a third of the shots.
-- A helper could be: `rate_bonus` on a buff, percent more bursts in the same time.
W.on("ready", function()
  for _, name in ipairs({ "weaponFiring", "weaponFiring2" }) do
    local game = _G[name]
    _G[name] = function(i, ...)
      local s = player.deployedTroops[i]
      if s and klan(s) == "goffs" and (s.wh.orks and s.wh.orks.quiet or 0) > W.now() then return end
      return game(i, ...)
    end
  end
end, OWNER)

--- How a klan's temper changes the itch in a mob. A mob of Blood Axes that was told to hold its fire waits.
function O.klan_itch(g)
  local origin = W.side(g.side).origin
  if origin == "evil_sunz" then return SUNZ.itch end
  return origin == "blood_axes" and g.fire ~= "will" and 0 or 1
end

-- Deathskulls and wrecks. -----------------------------------------------------------------------------------------------
local GUNS = { "big_shoota", "rokkit_launcha", "snazzgun", "deffgun" }
local function search(side)
  for _, d in ipairs(player.deco) do
    if type(d.name) == "string" and d.name:find("_husk$") and not d.stripped and not d.searched and d.x < player.endLine + 600 then
      local best, least
      A.near(d.x, d.y, SKULLS.smells, function(s, far)
        if klan(s) == "deathskulls" and not O.small(s) and not A.busy(s) and s.pinned == 0 and s.onFire == 0 and (not least or far < least) then best, least = s, far end
      end, side)
      if best then
        d.searched = true
        own(best).searches = { x = d.x, y = d.y, till = W.now() + 12 }
        say(best, "wreck", true)
        return
      end
    end
  end
end
-- He goes there in the middle of a fight, too.
function K.DOES.searches(s, t)
  A.busy(s, 0.8)
  if not t.done then
    if distance(s, t) > 60 then
      O.go(s, t.x, t.y, true)
      return W.now() > t.till
    end
    t.done = W.now() + SKULLS.takes
    O.loose(s)
    face(s, t)
    pose(s, "mortar1", SKULLS.takes)
    return
  end
  if W.now() < t.done then return end
  for _, d in ipairs(player.deco) do if d.searched and d.x == t.x and d.y == t.y then d.stripped = true end end
  K.puff(t.x, t.y, 5)
  if chance() < SKULLS.gun and A.unit(s).mob then
    weaponCreator(s.weapon, "wh_" .. GUNS[chance(#GUNS)])
    say(s, "got_it", true)
  else W.cards.gain(s.faction, SKULLS.teef, t.x, t.y) end
  return true
end

-- Blood Axes hide, wait and fall back. ----------------------------------------------------------------------------------
-- A mob of theirs has the buttons of a section but for the shapes (taught_mob in orks.lua).
W.on("group_new", function(g)
  if g.kind == "mob" and W.side(g.side).army == "orks" and W.side(g.side).origin == "blood_axes" then g.control = "taught_mob" end
end, OWNER)
local function in_hiding(s)
  if underTree(s) or QM.Map.in_building(s.x, s.y) then return true end
  for _, g in ipairs(player.groundType) do
    if (g.cover or 0) > 0 then
      local x, y = s.x - g.x, s.y - g.y
      if g.radius ~= 0 and x * x + y * y < g.radius ^ 2 or g.radius == 0 and x > 0 and y > 0 and x < (g.width or 0) and y < (g.length or 0) then return true end
    end
  end
  return false
end
local function hide(side)
  for _, g in ipairs(G.all(side)) do
    if g.kind == "mob" and g.mob then
      for _, s in ipairs(O.list(g)) do
        if s.wh.unit ~= "kommando" and O.ork(s) then O.buff(s, "ork_hidden", not g.mob.going and not O.fighting(s, AXES.quiet) and in_hiding(s)) end
      end
    end
  end
end

-- Who was hired leaves a side that is losing. ----------------------------------------------------------------------------
local function losses(side)
  local n, gone = 0, 0
  for _, p in ipairs(W.state.battle.people) do
    if p.side == side then
      local s = A.by_id(p.id) or p.vehicle and O.thing(p.id)
      n = n + 1
      if not p.off and (not s or s.health <= 10 and not (s.wh and s.wh.ride)) then gone = gone + 1 end
    end
  end
  return n > 0 and gone / n or 0
end
local function hired_ones(side)
  local c = O.crowd(side)
  if not c.unpaid then
    local mine = losses(side)
    if mine < HIRED.lost or mine <= losses(W.other(side)) then return end
    c.unpaid = true
  end
  for _, g in ipairs(G.all(side)) do
    local first = O.thing(g.members[1])
    if first and first.wh and first.wh.army ~= "orks" then
      local out = side == "allied" and 60 or player.endLine + 100
      if not g.leaves then
        g.leaves = true
        if side == "allied" then W.missions.say("Your hired help is leaving") end
      end
      local _, y = G.centre(g)
      if y and not (g.order and g.order.x == out) then K.send(g, { x = out, y = y, run = true }, 5) end
      g.still = W.now() + 5
      for _, s in ipairs(G.men(g)) do
        if side == "allied" and s.x < HIRED.edge or side == "axis" and s.x > player.endLine + 100 - HIRED.edge then
          if s.weapon then W.battle.off(s) else W.battle.drive_off(s) end
        end
      end
    end
  end
end

W.every(1, function()
  for _, side in ipairs({ "allied", "axis" }) do
    local own_ = W.side(side)
    if own_ and own_.army == "orks" then
      if own_.origin == "deathskulls" and chance(SKULLS.often) == 1 then search(side)
      elseif own_.origin == "blood_axes" then hide(side)
      elseif own_.origin == "freebooterz" and W.state.battle then hired_ones(side) end
    end
  end
end, OWNER)

return O
