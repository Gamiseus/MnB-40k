-- Who rides an animal: the horse under a Rough Rider, the squighog under a Squighog Boy or a Beastboss. Only beside Modular Creatures.
-- Without it a rider sits on the small vehicle that the pack's `heavies` have for him (vehicles.lua), and a Beastboss walks.
--
-- The rider is the unit: he stands in the group, in the muster's count and among the losses. His animal (`mount` in the pack) is a
-- creature with `rider` and `unlisted` in its soldier.wh: army.lua lists it nowhere. soldier.wh of the rider, saved with the battle: mount (its id),
-- walks (he got down because he was told to) and spent (his lance has gone off).
local W = MnB40k
local A, G, V = W.army, W.groups, W.vehicles
local M = {}
if not Creatures then return M end
local OWNER = W.id("mounts")
local atan2, abs, cos, max, min, pi, sin, sqrt = math.atan2, math.abs, math.cos, math.max, math.min, math.pi, math.sin, math.sqrt

local NEAR, CALLS = 110, 200        -- he gets back on by himself from so near, and from so far when he is told to
local CHARGE = { past = 220, takes = 5 }
local LANCE = { weapon = "hunting_lance", reach = 34, arc = 0.9, times = 1.3 }     -- times: army.lua takes a creature's blow for less than a man's

-- The animals as units, for whoever asks what a creature on the field is. Nobody can buy one.
local beasts = getmetatable(W.units).__index
for id, name in pairs({ cavalry_horse = "Horse", squighog = "Squighog", ["squighog/beastboss"] = "Great squighog" }) do
  beasts[id] = { id = id, name = name, army = id == "cavalry_horse" and "guard" or "orks", cost = 0, armour = 0, weapon = id == "cavalry_horse" and "teeth" or "squig_jaws", scale = 1, traits = {} }
end
-- Somebody else says where they go.
for _, id in ipairs({ "cavalry_horse", "squighog", "squighog/beastboss", "squig/herd" }) do Creatures.tune(W.id(id), { brain = { roam = 0 } }, OWNER) end
W.weapons.squig_jaws = { id = "squig_jaws", penetration = 1 }

local function apart(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function on_map(x, y) return max(40, min(player.endLine + 160, x)), max(50, min(QM.Camera.height() - 50, y)) end

--- The animal he sits on now, or nil.
function A.mounted(s) return s.wh.mount and (Creatures.linked(s, "ride")) or nil end
--- His animal, wherever it is, while it lives.
function M.of(s)
  local beast = s.wh.mount and A.by_id(s.wh.mount)
  return beast and beast.wh and beast.wh.rider == s.id and A.fit(beast) and beast or nil
end

local function get_on(s, beast)
  s.wh.walks = nil
  Creatures.post(beast)
  return Creatures.link(beast, s, "ride")
end
--- He gets down beside it. It stays there when he was told to, and else it keeps near him.
function M.get_off(s, told)
  local beast, state = A.mounted(s), s.state
  if not beast then return false end
  Creatures.unlink(beast, s, "ride")
  local a = beast.creature.h + pi / 2
  s.x, s.y = on_map(beast.x + cos(a) * 30, beast.y + sin(a) * 30)
  s.targetx, s.targety, s.state, s.wh.walks = s.x, s.y, state, told
  if told then Creatures.post(beast, beast.x, beast.y, 0) end
  return true
end

-- Beside a man on foot an animal takes him up by itself. Here he says when.
Creatures.rule({ W.id("cavalry_horse"), W.id("squighog"), W.id("squighog/beastboss") }, { move = function(_, id) if id == "mount" then return false end end }, OWNER)

W.on("soldier_in", function(s)
  local unit = A.unit(s)
  if not unit.mount or s.creature or s.wh.mount then return end
  local skins = Creatures.kind(W.id(unit.mount)).skins
  local beast = Creatures.spawn(W.id(unit.mount), s.x, s.y, { side = s.faction, crew = false, skin = skins and skins[s.wh.origin] and s.wh.origin or nil })
  if not beast then return end
  beast.wh = { unit = unit.mount, army = s.wh.army, origin = s.wh.origin, armour = 0, level = 1, kills = 0, unlisted = true, rider = s.id }
  s.wh.mount = beast.id
  if unit.weapon == LANCE.weapon then weaponCreator(s.weapon, "wh_" .. unit.also[1]) end        -- the lance is under his arm until it hits
  get_on(s, beast)
end, OWNER)
W.on("soldier_down", function(s) M.get_off(s) end, OWNER)

-- Without its rider. ----------------------------------------------------------------------------------------------------
local function gone(beast)
  beast.x, beast.y, beast.targetx, beast.targety, beast.dead, beast.health, beast.wh.fallen = 10000, 10000, 10000, 10000, 1, 0, true
end
local function alone(beast, rider)
  if rider and rider.x > 9999 then return gone(beast) end          -- he has left the field, and it with him
  if beast.wh.unit ~= "cavalry_horse" then
    if not beast.wh.loose then beast.wh.loose = true Creatures.post(beast) end
    return
  end
  local home = beast.faction == "allied" and 40 or player.endLine + 150
  beast.wh.loose = true
  if abs(beast.x - home) < 120 then return gone(beast) end
  Creatures.order(beast, home, beast.y)
end
W.every(0.5, function()
  for i = 1, #player.deployedTroops do
    local beast = player.deployedTroops[i]
    if beast.creature and beast.dead == 0 and beast.wh and beast.wh.rider then
      local s = A.by_id(beast.wh.rider)
      if not s or not A.fit(s) or beast.wh.loose then alone(beast, s)
      elseif not s.wh.walks and not A.mounted(s) and not s.wh.astride then
        if s.pinned == 0 and s.onFire == 0 and not A.busy(s) and apart(s, beast) < NEAR then get_on(s, beast)
        else Creatures.post(beast, s, NEAR / 2) end
      end
    end
  end
end, OWNER)

-- What they do. ---------------------------------------------------------------------------------------------------------
local function roll(n) return n * (0.5 + love.math.random() * 0.5) end
local function lance(s, beast)
  local function ahead(e, r)
    local off = (atan2(e.y - beast.y, e.x - beast.x) - beast.creature.h + pi) % (2 * pi) - pi
    return abs(off) < LANCE.arc and apart(e, beast) < Creatures.kind(Creatures.of(beast)).body.r + LANCE.reach + r
  end
  local foe
  A.near(beast.x, beast.y, 90, function(e) foe = ahead(e, 0) and e or nil return foe ~= nil end, W.other(s.faction))
  for _, v in ipairs(foe and {} or player.deployedVehicles) do
    if v.faction ~= s.faction and v.dead ~= 1 and V.unit(v) and not V.unit(v).flies and ahead(v, V.unit(v).r * 1.6) then foe = v break end
  end
  if not foe then return end
  s.wh.spent = true
  local source = { kind = "melee", by = beast, weapon = "wh_" .. LANCE.weapon, pen = W.weapons[LANCE.weapon].penetration }
  local amount = roll(W.weapons[LANCE.weapon].damage) * LANCE.times
  local sound = sound_wh_hunting_lance:clone()
  sound:setVolume(min(1, gunScale(beast)))
  sound:play()
  for _ = 1, 3 do QM.Particles.spawn("wh_smoke", foe.x + love.math.random(16) - 8, foe.y + love.math.random(16) - 8) end
  if not foe.weapon then return V.hurt(foe, amount, source) end
  spawnBlood(foe)
  A.hurt(foe, amount, source)
  if A.fit(foe) and not foe.creature and not A.mounted(foe) then foe.state, foe.stateTimer, foe.actionTimer, foe.aim = "pinned", 1.2, 1.4, 0 end
end
W.trait("rough_rider", {
  every = 0.2,
  tick = function(s)
    local beast = A.mounted(s)
    if not beast then return end
    if not s.wh.spent then
      local g = G.of(s)
      if not g or g.fire ~= "hold" then lance(s, beast) end
    elseif s.faction == "allied" and s.x < 260 or s.faction == "axis" and s.x > player.endLine - 120 then
      s.wh.spent = nil
      floatyText(s, "A new lance")
    end
  end,
})

W.skill("lance_charge", {
  use = "all", aim = "ground", range = 700, cooldown = 30, level = 1,
  can = function(s) return A.mounted(s) ~= nil end,
  -- Through them and out on the other side, and there he stays.
  run = function(s, x, y)
    local beast = A.mounted(s)
    if Creatures.busy(beast) and not Creatures.stop(beast) then return false end
    local d = max(1, sqrt((x - s.x) ^ 2 + (y - s.y) ^ 2))
    x, y = on_map(x + (x - s.x) / d * CHARGE.past, y + (y - s.y) / d * CHARGE.past)
    QM.AI.clear(s)
    if not Creatures.act(beast, "charge", x, y) then return false end
    A.busy(s, CHARGE.takes)
    local g = G.of(s)
    if g then g.order, g.march, g.halves = nil, nil, nil end
    s.wh.post = { x = x, y = y, slot = s.wh.post and s.wh.post.slot or 1 }
    floatyText(s, "Charge!")
  end,
  want = A.skill("lance_charge").want,
})
W.skill("dismount", {
  use = "all", aim = "none", cooldown = 3, level = 1,
  -- One on foot gets back on with the same button.
  can = function(s) return M.of(s) ~= nil end,
  run = function(s)
    if A.mounted(s) then
      M.get_off(s, true)
      s.wh.post = { x = s.x, y = s.y, slot = s.wh.post and s.wh.post.slot or 1 }
      local g = G.of(s)
      if g then g.order = nil end
      return true
    end
    local beast = M.of(s)
    return apart(s, beast) < CALLS and get_on(s, beast)
  end,
  want = function() end,
})

return M
