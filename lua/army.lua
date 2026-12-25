-- A soldier as a unit of his army: making one, armour, wounds, traits and skills, and finding him on the field.
local W = MnB40k
local A = {}
local MOD, OWNER = "mud_and_blood_40000", W.id("army")

local TAG = { allied = "grunt", axis = "axis" }     -- the game draws an American's pack on "allied" ones led by the AI
local DOWN = 10                                     -- the game's: from here on he lies there and bleeds
local SHARE = { 0.5, 0.2, 0.05 }                    -- what comes through armour one, two and three grades too good
local LETHAL = 200                                  -- a blast's middle
-- What a hit costs, times its weapon's damage, by the kind of wound. The lower, the longer a battle lasts. A creature strikes twice as
-- often as a man and seldom misses, so its blows have a share of their own. vehicle: everything that hits one. other: fire, gas and the rest.
A.PACE = { shot = 0.125, vehicle_gun = 0.09, melee = 0.029, strike = 0.026, blast = 0.062, vehicle = 0.24, aura = 1, other = 0.115 }
local REACH, ROOM, STEP = 45, 26, 2                 -- pixels: as near as somebody is who strikes, between two friends in a fight, how far they move at a time
local BARE = { shot = 0, melee = 0, vehicle_gun = 1, blast = 1, mine = 2 }     -- the penetration of what no weapon of ours did
local PAST = { fire = true, gas = true, bleed = true, fall = true, wire = true, aura = true, backblast = true }   -- armour is no help
-- What the game's own soldiers carry, and draw on their backs.
local ITEMS = {}
for name in ("faust improvedFaust lootFaust fliegerfaust shrek shrekShot shrekAmmo bazooka atGrenade contactFrag lootContactFrag lootFrag "
  .. "frags smoke redSmoke purpleSmoke greySmoke yellowSmoke blueSmoke pinkSmoke lootSmoke molotov incendiary mortar rifleGrenade radio "
  .. "medicBag toolBox detector alarmKit observationKit extinguisher camo supplyBox blendkorper leuchtPistole flare redFlare boysRifle "
  .. "pz39 atRifleShot bangalore HEMine actionableIntel flamer officerHat ammoType"):gmatch("%w+") do ITEMS[#ITEMS + 1] = name end
A.ITEMS = ITEMS

local traits, skills = {}, {}
local last = {}                    -- by soldier: the source of his last wound

-- Calls a function of a trait or a skill. One that fails is left out for the battle, with a line in the log.
local function ask(def, key, ...)
  local ok, answer = pcall(def[key], ...)
  if ok then return answer end
  W.log("%s.%s failed%s: %s", def.id, key, W.fails(def, key) and " and is left out for this battle" or "", answer)
end
local function each_trait(s, key, ...)
  local unit = W.units[s.wh.unit]
  for _, id in ipairs(unit and unit.traits or {}) do
    local def = traits[id]
    if def and def[key] then ask(def, key, s, ...) end
  end
end

-- Who is on the field. --------------------------------------------------------------------------------------------------
-- Made once a frame, when somebody asks. A soldier who comes meanwhile is put in, so nothing moves under a running search.
local CELL, WIDE = 128, 1000
local stale = true
local lists = { allied = {}, axis = {} }
local heads, used, nexts, members, count = {}, {}, {}, {}, 0
local ids = {}

function A.fit(s) return s.dead == 0 and s.health > DOWN end

local function put(s)
  if not A.fit(s) or s.wh and s.wh.unlisted then return end          -- a mount, which counts with its rider, or vermin
  local list = lists[s.faction]
  list[#list + 1] = s
  count = count + 1
  local key = math.floor(s.y / CELL) * WIDE + math.floor(s.x / CELL)
  if not heads[key] then used[#used + 1] = key end
  members[count], nexts[count], heads[key] = s, heads[key], count
end
local function look()
  if not stale then return end
  stale = false
  for _, list in pairs(lists) do for i = #list, 1, -1 do list[i] = nil end end
  for i = #used, 1, -1 do heads[used[i]], used[i] = nil, nil end
  for i = count, 1, -1 do members[i], nexts[i] = nil, nil end
  count = 0
  local troops = player.deployedTroops
  for i = 1, #troops do put(troops[i]) end
end

--- Everybody fit on a side, as of this frame. Don't keep or change the list.
function A.all(side)
  look()
  return lists[side]
end
function A.count(side) return #A.all(side) end

--- fn(s, distance) for everybody fit in the circle, or only for one side. Stops when fn returns true.
function A.near(x, y, radius, fn, side)
  look()
  local reach = radius + 8                 -- somebody may have walked a little since the frame began
  local x0, x1 = math.floor((x - reach) / CELL), math.floor((x + reach) / CELL)
  for row = math.floor((y - reach) / CELL), math.floor((y + reach) / CELL) do
    for key = row * WIDE + x0, row * WIDE + x1 do
      local i = heads[key]
      while i do
        local s = members[i]
        i = nexts[i]
        if (not side or s.faction == side) and A.fit(s) then
          local d = (s.x - x) ^ 2 + (s.y - y) ^ 2
          if d <= radius * radius and fn(s, math.sqrt(d)) then return end
        end
      end
    end
  end
end

--- One of the dead is taken out of the game's list.
function A.forget(s) last[s], ids[s.id] = nil, nil end
--- The soldier with that id, also a dead one who still lies on the field.
function A.by_id(id)
  if ids[id] then return ids[id] end
  for _, s in ipairs(player.deployedTroops) do
    if s.id == id then
      ids[id] = s
      return s
    end
  end
end

function A.unit(s) return s.wh and W.units[s.wh.unit] end
--- What his regiment, klan or fleet does on the field: the pack's `origins`, or an empty table.
local PLAIN = {}
function A.rule(s) return s.wh and s.wh.origin and (W.armies[s.wh.army].origins or PLAIN)[s.wh.origin] or PLAIN end
function A.of(s) return s.wh and s.wh.army end
--- The animal he rides, or nil. mounts.lua has it, beside Modular Creatures.
function A.mounted() end

-- Making one. -----------------------------------------------------------------------------------------------------------
local pick = W.rng("names")
local function name_from(pack, unit)
  local first, last_names = pack.names.first, pack.names.last
  if not first or #first == 0 then return unit.name end
  local name = first[pick(#first)]
  return last_names and #last_names > 0 and name .. " " .. last_names[pick(#last_names)] or name
end

--- Puts his unit's look on him, larger or smaller by `scale` if it is given.
function A.look(s, scale)
  if not s.creature then W.looks.wear(s, W.looks.of(A.unit(s), s.wh.origin, s.id, scale)) end
end

-- A unit by its id or table, or nil and a line in the log when nobody can be made into one.
local function known(unit)
  local found = type(unit) == "table" and unit or W.units[unit]
  if not found then W.log('there is no unit "%s"', tostring(unit))
  elseif W.armies[found.army].creatures and not Creatures then W.log("%s needs the mod Modular Creatures", found.id)
  else return found end
end

--- Makes any soldier into one of a unit. Who he is stays with him when he is dressed again as something else.
function A.dress(s, unit, opts)
  unit, opts = known(unit), opts or {}
  if not unit then return nil end
  local pack, was, side = W.armies[unit.army], s.wh, W.side(s.faction)
  local kind = unit.base or unit.id                    -- a character of characters.lua is his own unit by his numbers alone
  local wh = {
    unit = kind, army = unit.army, armour = unit.armour or 0, level = opts.level or was and was.level or unit.base and 3 or 1,
    origin = opts.origin or was and was.army == unit.army and was.origin or side and side.army == unit.army and side.origin or nil,
    group = opts.group or was and was.group, roster = opts.roster or was and was.roster,
    character = unit.base and unit.id or was and was.character, kills = was and was.kills or 0,
    carries = unit.base and { unit.skill.id } or was and was.character and was.carries or nil,
  }
  local name = opts.name or was and s.name or unit.base and unit.name or name_from(pack, unit)
  -- `beast` in a pack: the creature that a unit is beside Modular Creatures. Without it he is a soldier like the others.
  local body = pack.creatures and kind or Creatures and (opts.beast or unit.beast)
  if body then
    local skins = Creatures.kind(W.id(body)).skins
    local skin = skins and skins[wh.origin] and wh.origin or nil
    -- One that another creature brought is a creature already, in the middle of what it does.
    if s.creature and Creatures.of(s) == W.id(body) and not opts.weapon then s.creature.skin, s.name = skin, name
    elseif not Creatures.dress(s, W.id(body), { name = name, control = opts.control, skin = skin, size = opts.size, arrive = opts.arrive, gun = opts.weapon and "wh_" .. opts.weapon }) then return nil end
    if unit.base then
      s.maxHealth, s.health, s.skill, s.speed = unit.hp, unit.hp, unit.cbt, unit.speed
      s.morale, s.maxMorale = unit.morale, unit.morale
    end
  else
    if s.creature then Creatures.undress(s) end
    if opts.control ~= nil then s.playerControlled = opts.control and 1 or 0 end
    s.npc = 1 - s.playerControlled
    s.tag, s.spec, s.name, s.perks = TAG[s.faction], unit.class, name, {}
    for _, item in ipairs(ITEMS) do s[item] = 0 end
    s.maxHealth, s.skill, s.speed = unit.hp, unit.cbt, unit.speed
    s.health = s.dead == 0 and unit.hp or s.health
    s.morale, s.maxMorale = unit.morale, unit.morale
    s.qmBody = nil
    if not was then s.buff = {} end                    -- the game makes some of its Germans flamethrowers, by a buff
    if unit.body then QM.Bodies.set(s, unit.body) end
    weaponCreator(s.weapon, "wh_" .. (opts.weapon or unit.weapon))
    -- The game's promotions ask for a class's better guns.
    player.unlock[unit.class] = player.unlock[unit.class] or { s.weapon.tag, s.weapon.tag, s.weapon.tag }
  end
  s.wh = wh
  A.look(s)
  if not was and s.dead == 0 then
    ids[s.id] = s
    if not stale then put(s) end
    each_trait(s, "on_in")
    W.emit("soldier_in", s, opts.found)
  end
  return s
end

--- A soldier of a unit on the field. The AI leads him unless opts.control is true. size and arrive are Creatures.dress's, for creatures.
function A.spawn(unit, side, x, y, opts)
  unit = known(unit)
  if not unit then return nil end
  local made = side == "allied" and QM.Abilities.make_soldier("base", nil, x, y) or side == "axis" and QM.Waves.soldier("base", x, y)
  if not made then return nil end
  made.x, made.y, made.targetx, made.targety = x, y, x, y
  return A.dress(made, unit, opts)
end

-- Whoever the game or QuarterMaster put on the field: crews, paratroopers, riders, and bodies. A.frame finds them before
-- they are drawn; the event also has those who come outside a battle's step, and while somebody listens crews are marked.
local function adopt(s)
  if s.wh then return end
  local side = W.side(s.faction)
  local pack = side and W.armies[side.army]
  if not pack then return end
  local unit = s.qmCrew and pack.roles.crew or pack.roles.line
  if pack.creatures and s.dead ~= 0 then
    -- A dead man can't be made into a creature, so he goes where the game puts those of whom nothing is left.
    s.wh, s.x, s.y = { unit = unit, army = pack.id, armour = 0, level = 1, kills = 0, fallen = true }, 10000, 10000
  else
    -- What a creature brings stays what it is.
    local born = pack.creatures and s.creature and tostring(Creatures.of(s)):match("^" .. MOD .. ":(.+)$")
    A.dress(s, W.units[born] and born or unit, { found = not born })
  end
end

QM.Events.on("soldier_spawned", adopt, OWNER)

-- Wounds. ---------------------------------------------------------------------------------------------------------------
-- Weapons go by "wh_lasgun", what they fire or throw by "mud_and_blood_40000:frag_grenade".
local ours = {}
local function weapon_of(tag)
  if tag and ours[tag] == nil then
    local id = tag:match("^" .. MOD .. ":(.+)$") or tag
    ours[tag] = W.weapons[id:match("^wh_(.+)$") or id] or false
  end
  return tag and ours[tag] or nil
end
-- Of a range the middle, of two numbers the first, the round fired at men. What "ignores" armour beats any.
local function grade(gun)
  local p = gun and gun.penetration
  if type(p) == "table" then p = p[1] or math.floor((p.min + p.max) / 2) end
  return p == "ignores" and 3 or p
end
-- weapons.lua has already put the blade he strikes with into the source, and pen where a round has no row in the design.
local function penetration(source)
  if source.pen then return source.pen end
  if PAST[source.kind] then return nil end
  local by, gun = source.by, weapon_of(source.weapon)
  if not gun and by and by.wh and by.creature then gun = W.weapons[A.unit(by).weapon] end
  if gun and source.kind == "melee" and type(gun.range) == "number" then gun = nil end     -- a rifle's butt
  return grade(gun) or BARE[source.kind]
end

--- What share of a hit comes through armour of that grade, 1 for all of it. Vehicles ask it too.
function A.through(armour, source)
  local pen = armour > 0 and penetration(source)
  return pen and pen < armour and (SHARE[armour - pen] or SHARE[3]) or 1
end

QM.Damage.on(function(s, amount, source)
  if not s.wh then return end
  local armour, rear = s.wh.armour, A.unit(s) and A.unit(s).armour_rear
  if rear and s.creature and rear < armour and Creatures.side_of(s, source) == "rear" then armour = rear end
  local share = A.through(armour, source)
  if share < 1 then amount = (source.lethal and LETHAL or amount) * share end
  if share < SHARE[1] and (source.kind == "shot" or source.kind == "vehicle_gun") then W.emit("bounced", s, source) end
  local unit, by = A.unit(s), source.by
  for _, id in ipairs(unit and unit.traits or {}) do
    local def = traits[id]
    if def and def.on_hurt then amount = ask(def, "on_hurt", s, amount, source) or amount end
  end
  -- paced: this has been done to it, or its amount is health and no weapon's damage: a price, a hazard, a bosses' duel.
  if not source.paced and (not source.lethal or share < 1) then amount = amount * (A.PACE[source.kind == "melee" and by and by.creature and "strike" or source.kind] or A.PACE.other) end
  if amount > 0 then
    last[s] = source
    if by and by.wh and by ~= s then each_trait(by, "on_hit", s, amount, source) end
  end
  return amount
end, OWNER)

--- Wounds him, through armour and traits. source: kind, by, weapon, and pen for a penetration of its own.
function A.hurt(s, amount, source) return QM.Damage.deal(s, amount, source) end

--- Gives him health back, never more than he had. One who is down gets up with `raise`.
function A.heal(s, amount)
  if A.fit(s) then s.health = math.min(s.maxHealth, s.health + amount) end
end

--- Gets one who is down on his feet, with a share of his health. by: who did it, if anybody.
function A.raise(s, share, by)
  if s.dead ~= 0 or s.health > DOWN then return false end
  s.health = math.max(DOWN + 1, s.maxHealth * (share or 0.25))
  s.called, s.pinned, s.state = 0, 0, "idle"
  s.wh.down = nil
  if by and by.wh then
    by.wh.marks = by.wh.marks or {}
    by.wh.marks.raised = true
  end
  return true
end

--- Says that he is doing something for so many seconds: no orders, no itch. Without seconds: whether he is.
function A.busy(s, seconds)
  if seconds then s.wh.busy = W.now() + seconds end
  return (s.wh.busy or 0) > W.now()
end

QM.Events.on("soldier_killed", function(s, killer, weapon)
  if not s.wh then return end
  local source = last[s] or {}
  local by = killer or source.by
  if by and by.wh and by.wh.rider then by = A.by_id(by.wh.rider) or by end        -- what a mount does its rider has done
  s.wh.fallen = true
  if s.wh.unlisted then return end
  each_trait(s, "on_dead", by)
  if by and by.wh and by ~= s then
    by.wh.kills = (by.wh.kills or 0) + 1        -- a vehicle may have none yet
    each_trait(by, "on_kill", s, source)
  end
  W.emit("soldier_dead", s, by, weapon or source.kind, source.kind)
  last[s] = nil
end, OWNER)

-- Hand to hand. Nobody keeps his head down with an enemy on top of him, or he would lie there until he is dead. And men make room
-- for each other, since the game lets a whole mob stand on one spot. Creatures see to that themselves.
local function in_a_fight(s, side)
  local close = false
  A.near(s.x, s.y, REACH, function(e) close = not e.wh.ride return close end, W.other(side))
  if not close then return end
  if s.pinned == 1 then s.pinned, s.state, s.stateTimer, s.actionTimer, s.aim = 0, "idle", 0, 0.3, 0 end
  local dx, dy = 0, 0
  A.near(s.x, s.y, ROOM, function(m, far)
    if m == s or m.wh.ride then return end
    local x, y = s.x - m.x, s.y - m.y
    if far < 1 then x, y, far = math.cos(s.id), math.sin(s.id), 1 end
    dx, dy = dx + x / far * (ROOM - far), dy + y / far * (ROOM - far)
  end, side)
  local push = math.sqrt(dx * dx + dy * dy)
  if push < 1 then return end
  local step = math.min(STEP, push) / push
  dx, dy = dx * step, dy * step
  if QM.Obstacles.at(s.x + dx, s.y + dy)[1] then return end
  s.x, s.y, s.targetx, s.targety = s.x + dx, s.y + dy, s.targetx + dx, s.targety + dy
end
W.every(0.1, function()
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(A.all(side)) do if not s.creature and not s.wh.ride then in_a_fight(s, side) end end
  end
end, OWNER)

-- Every frame of a battle, before it is drawn. --------------------------------------------------------------------------
local now, before = {}, {}
function A.frame()
  stale = true
  local troops = player.deployedTroops
  now, before = before, now
  local n = 0
  for i = 1, #troops do
    local s = troops[i]
    adopt(s)
    local wh = s.wh
    if wh and s.dead == 0 and not wh.unlisted then
      n = n + 1
      now[n] = s
      now[s] = true
      if s.health > DOWN then wh.down = nil
      elseif not wh.down then
        wh.down = true
        W.emit("soldier_down", s, last[s] and last[s].by)
      end
    end
  end
  for i = #now, n + 1, -1 do now[i] = nil end
  -- Who was here a frame ago and neither lives here now nor fell: he walked off, or climbed into something.
  for i = 1, #before do
    local s = before[i]
    before[s] = nil
    if not now[s] and not s.wh.fallen then
      ids[s.id] = nil
      W.emit("soldier_left", s)
    end
  end
end

-- Traits and skills. ----------------------------------------------------------------------------------------------------
local SLICES = 8
--- Says what a trait does, or without def gives what was said.
function W.trait(id, def)
  def.id, traits[id] = id, def
  if not def.tick then return end
  -- An eighth of them at a time, always the same ones, so each has his turn once in def.every.
  local slice, times = 0, {}
  W.every(def.every / SLICES, function()
    slice = (slice + 1) % SLICES
    local time = W.now()
    local dt = times[slice] and times[slice] <= time and time - times[slice] or def.every
    times[slice] = time
    look()
    for _, list in pairs(lists) do
      for i = 1, #list do
        local s = list[i]
        if s.id % SLICES == slice and def.tick and s.wh and A.has(s, id) then ask(def, "tick", s, dt) end
      end
    end
  end, id)
end
function A.trait(id) return traits[id] end
function A.has(s, id)
  for _, own in ipairs(A.unit(s).traits or {}) do if own == id then return true end end
  return false
end

--- Says what a skill does. The unit's table has its name and text.
function W.skill(id, def) def.id, skills[id] = id, def end
function A.skill(id) return skills[id] end

--- The skills of his that he has learned, as ids: the first, and one more with each level. An officer has all of his.
function A.skills(s)
  local out, unit, rule = {}, A.unit(s) or PLAIN, A.rule(s)     -- a vehicle has only what it was lent
  local function add(id)
    for _, known_one in ipairs(out) do if known_one == id then return end end
    if skills[id] and not (rule.never and rule.never[id]) then out[#out + 1] = id end
  end
  for i, own in ipairs(unit.skills or {}) do
    local def = skills[own.id]
    if def and (unit.knows_all or (def.level or i) <= s.wh.level) then add(own.id) end
  end
  for _, id in ipairs(s.weapon and rule.skills or {}) do add(id) end
  for _, id in ipairs(s.wh.lent or {}) do add(id) end
  -- What he carries comes first: of most people a group shows one button.
  for i, id in ipairs(s.wh.carries or {}) do if skills[id] then table.insert(out, i, id) end end
  return out
end
--- Whether he can use it now, and else the seconds until he may, if it is only that.
function A.ready(s, id)
  local wait = (s.wh.cool and s.wh.cool[id] or 0) - W.now()
  if wait > 0 then return false, wait end
  if not A.fit(s) or s.pinned == 1 and not (skills[id] and skills[id].shouts) or A.busy(s) then return false end
  for _, own in ipairs(A.skills(s)) do if own == id then return true end end
  return false
end
--- Uses a skill at a spot or on somebody. False when he can't; then nothing has happened.
function A.use(s, id, x, y, target)
  local def = skills[id]
  if not def or not A.ready(s, id) then return false end
  if target then x, y = target.x, target.y end
  if def.range and x and (x - s.x) ^ 2 + (y - s.y) ^ 2 > def.range ^ 2 then return false end
  if def.can and not ask(def, "can", s, x, y, target) then return false end
  if not def.run or ask(def, "run", s, x, y, target) == false then return false end
  s.wh.cool = s.wh.cool or {}
  s.wh.cool[id] = W.now() + (def.cooldown or 0)
  return true
end

-- A battle begins, or goes on from its save. ----------------------------------------------------------------------------
W.on("battle_start", function(fresh)
  last, ids, now, before, stale = {}, {}, {}, {}, true
  if fresh then return end
  for _, s in ipairs(player.deployedTroops) do
    if s.wh and s.modularVariant then W.looks.want(s.modularVariant) end
  end
end, OWNER)

return A
