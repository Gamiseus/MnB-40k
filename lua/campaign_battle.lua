-- What a campaign changes in one of its battles, and what it wants to know afterwards.
--
-- spec.data.mods     what earlier events, sites and battles do to this one: { id, n, side, ... }, the ids are in campaign/effects.lua
-- spec.data.people   who somebody is, by his roster id: traits, equipment, and what has happened to him
-- result.tally       what the campaign counts: vehicles, leaders and nodes killed, the cards that were played, and so on
--
-- What only needs a number is here. In campaign_battle/ are the rest: kit.lua (equipment and gifts), adaptations.lua, field.lua (what
-- mods put on the map) and forces.lua (what they change in both forces before it begins).
--
-- M.READS, M.PERKS and M.ADAPTED are the ones that do something in a battle. The briefing shows no other mods, and the campaign
-- hands out no other equipment, gifts and adaptations. Whoever adds one here adds it there.
local W = MnB40k
local A, G = W.army, W.groups
local M = {}
local OWNER = W.id("campaign_battle")
local floor, max, min = math.floor, math.max, math.min

local STEP = 0.5                       -- seconds between two looks at what goes on
local LUCK = 11                        -- the health of one who has survived what should have killed him
local FRIEND = 260                     -- pixels at which an old friend still counts as beside him
local TANK = 380                       -- and an enemy vehicle as close
local AGAIN = 5                        -- seconds until one who gets up by himself does
local SPITE = 30                       -- what killing such a creature up close costs
local TERROR = 6                       -- morale that everybody on the other side loses
local MINDS = 10 / 3                   -- times the seconds until a brood turns feral, with Many Minds: ten in place of three
local JAMMED = 1.5                     -- times the seconds until a card is ready again, against somebody who was beaten by them
local LEARNED = 0.85                   -- what is left of a wound for an army that knows the other side's weapons
local SHAKES = 1.6                     -- how much faster somebody shaky loses morale
local PAIR = { near = 400, does = 1.25, takes = 0.8 }        -- two synapse creatures that grew together

--- The mods that a battle reads here or in cards.lua, missions.lua, battle.lua and the muster page.
M.READS = {}
for id in ("morale health aim damage monster_damage monster_health melee cover fire artillery synapse brave unpinned itch resource points "
  .. "army_share bring guest veterans unit_morale card card_price cooldown no_cards no_artillery no_air reserves no_reserves waves vehicle no_vehicles "
  .. "no_tanks vehicle_price vehicle_speed start condition detected hidden food income time knows knows_one item psychic feral wild obeys mutinous "
  .. "breakdowns no_surprise adapted copies fakes false_orders shadow skill skill_time vehicle_fire yours prepared thief spoils beast mines hurry guns"):gmatch("%S+") do M.READS[id] = true end

-- The mods of this battle, added up once: by side and id { times, sum, all = { mods } }. ----------------------------------------
local of, book
local NONE = { times = 1, sum = 0, all = {} }
local function data() return W.state.battle and W.state.battle.spec.data end
local function mods(side, id)
  local b = W.state.battle
  if b ~= of then
    of, book = b, { allied = {}, axis = {} }
    local function put(side, m)
      local list = book[side]
      local e = list[m.id] or { times = 1, sum = 0, all = {} }
      list[m.id] = e
      e.all[#e.all + 1] = m
      if type(m.n) == "number" and not m.calls then e.times, e.sum = e.times * m.n, e.sum + m.n end
    end
    for _, m in ipairs(b and b.spec.data and b.spec.data.mods or {}) do
      put(m.side or "allied", m)
      -- Whoever was beaten by support cards has found out how to get in their way.
      if m.id == "prepared" and m.n == "cards" then put(W.other(m.side or "allied"), { id = "cooldown", n = JAMMED }) end
    end
  end
  return b and book[side][id] or NONE
end
--- What the mods of an id come to for a side: multiplied, added up, or whether there is one at all.
function M.times(id, side) return mods(side, id).times end
function M.sum(id, side) return mods(side, id).sum end
--- The mods of support cards for one that calls in something: what comes on top of the price, and times its seconds.
function M.card(side, calls)
  local more, times = M.sum("card_price", side), M.times("cooldown", side)
  local function mine(m)
    for _, c in ipairs(m.calls or {}) do if c == calls then return true end end
    return false
  end
  for _, m in ipairs(mods(side, "card_price").all) do if mine(m) then more = more + m.n end end
  for _, m in ipairs(mods(side, "cooldown").all) do if mine(m) then times = times * m.n end end
  return more, times
end
function M.has(id, side) return mods(side, id).all[1] ~= nil end
function M.all(id, side) return mods(side, id).all end

-- Who somebody is. ------------------------------------------------------------------------------------------------------------
local BUFFS = {
  steady = { name = "Steady", pin_resist = 50 },
  night_eyes = { name = "Night Eyes", detect_bonus = 50 },
  at_home = { name = "Local", skill_bonus = 10, pin_resist = 15 },
  with_friend = { name = "Old Friends", skill_bonus = 12 },
  without_friend = { name = "Has lost a friend", skill_bonus = -25 },
  quiet_one = { name = "Quiet One", stealth = 25 },
  camo_cloak = { name = "Camo Cloak", stealth = 100 },
  unpinned = { name = "Can't be pinned", pin_resist = 100 },
  harder_to_see = { name = "Harder to see", stealth = 25 },
  easier_to_see = { name = "Easier to see", stealth = -25 },
  glows = { name = "Glows", stealth = -50 },
  bionic_eye = { name = "Bionic Eye", detect_bonus = 100 },
}
for id, keys in pairs(BUFFS) do QM.Buffs.define(W.id("campaign_" .. id), keys) end

local function sheet(s)
  local all = s.wh and s.wh.roster and data() and data().people
  return all and all[s.wh.roster] or nil
end
local function night() return (QM.Conditions.darkness or 0) > 0.3 or player.bcModNight == 1 end
local function apart(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
-- Soldiers by who they are in the campaign.
local function soldier_of(roster)
  for _, p in ipairs(W.state.battle.people) do if p.roster == roster then return A.by_id(p.id) end end
end

--- Traits, equipment and gifts. As he comes on: morale, health, skill and speed (times), armour (at least). luck: he survives one
--- hit that should have killed him. hold(s, sheet) gives a buff of BUFFS while it's true, hurt(s, amount, source) and
--- deal(victim, amount, source, sheet) another amount, for what he gets and what he does. up: gets on his feet by himself, once.
--- brave: never runs. group: a tenth or more of morale for everybody in his group. enter(s, sheet): once, as he comes on, and
--- joined(s, group) when his group stands. tick(s, dt, sheet): twice a second. kit.lua adds those that need more than a line.
M.PERKS = {
  steady = { hold = function() return "steady" end },
  hates_orks = { deal = function(victim, amount, _, own) return victim.wh and victim.wh.army == own.hates and amount * 1.2 or amount end },
  lucky = { luck = true },
  tank_shy = {}, hoarder = {},
  night_eyes = { hold = function() return night() and "night_eyes" end },
  shaky = { shakes = true },
  old_friends = { hold = function(s, own)
    local friend = own.friend and soldier_of(own.friend)
    if not friend then return end
    return friend.dead ~= 0 and "without_friend" or apart(s, friend) < FRIEND and "with_friend"
  end },
  ["local"] = { hold = function(_, own) return own.from == W.state.battle.spec.place and "at_home" end },
  burnt = {
    deal = function(_, amount, source, own) return own.burns == "angry" and source.kind == "fire" and amount * 1.25 or amount end,
    hurt = function(s, amount, source, own)
      if own.burns == "afraid" and source.kind == "fire" then s.morale = s.morale - 10 end
      return amount
    end,
  },
  quiet_one = { hold = function() return "quiet_one" end },
  -- Gifts.
  dead_shot = { skill = 1.2 },
  nothing_to_prove = { brave = true },
  keepsake = { group = 1.1 },
  borrowed_time = { up = true },
  -- Equipment.
  lucky_medal = { luck = true },
  carapace = { armour = 1, speed = 0.9 },
  camo_cloak = { hold = function(s) return s.moving ~= 1 and "camo_cloak" end },
  extra_rations = { group = 1.2 },
  bigger_choppa = {
    speed = 0.9,
    deal = function(_, amount, source) return source.kind == "melee" and amount * 1.5 or amount end,
  },
  lucky_blue_paint = {
    hurt = function(_, amount, source) return source.kind == "shot" and W.rng("campaign")(6) == 1 and 0 or amount end,
  },
  eavy_plates = { armour = 1, speed = 0.9 },
  kustom_job = {}, red_wheels = {},           -- lua/kustom.lua does what these two do
}
--- What a swarm has learned. basic: for its small creatures, monster: for its monsters.
M.ADAPTED = {
  hardened_shell = { basic = { armour = 1 } }, long_legs = { basic = { speed = 1.2 } },
  acid_glands = true, barbs = true, loud_mind = true, many_minds = true, second_heart = true, spite = true, brood_sacs = true,
  bulk = { monster = { health = 1.25 } },
  deep_lungs = true, cold_blood = true, greedy = true, efficient = true, borrowed_voice = true, borrowed_eyes = true, wings = true, claws = true,
  mirror_skin = true, terror = true,
}
--- Whether a piece of equipment, a gift or an adaptation does something in a battle. The campaign asks before it hands one out.
function M.works(id) return M.PERKS[id] ~= nil or M.ADAPTED[id] ~= nil or id == "quills_little_favour" end      -- that one is another army's piece

local lists = setmetatable({}, { __mode = "k" })
-- All of his at once, by his sheet.
local function perks(own)
  if not lists[own] then
    local out = {}
    local function add(id) if id and M.PERKS[id] then out[#out + 1] = M.PERKS[id] end end
    for _, id in ipairs(own.traits or {}) do add(id) end
    add(own.kit)
    add(own.gift)
    lists[own] = out
  end
  return lists[own]
end
local function has_trait(s, id)
  local own = sheet(s)
  for _, t in ipairs(own and own.traits or {}) do if t == id then return true end end
  return false
end
local function adapted(side, id)
  local mine = W.side(side)
  for _, a in ipairs(mine and mine.adaptations or {}) do if a == id then return true end end
  return false
end

-- Everybody as he comes on the field. ---------------------------------------------------------------------------------------------
local function change(s, times)
  if times.health then
    s.maxHealth = max(1, s.maxHealth * times.health)
    s.health = min(s.maxHealth, s.health * times.health)
  end
  if times.morale then s.maxMorale, s.morale = s.maxMorale * times.morale, s.morale * times.morale end
  if times.skill then s.skill = s.skill * times.skill end
  if times.speed then s.speed = s.speed * times.speed end
  if times.armour then s.wh.armour = max(s.wh.armour or 0, times.armour) end
end
local GROWN = {
  faster = { speed = 1.15 }, tougher = { health = 1.2 }, sharper = { skill = 1.15 }, braver = { morale = 1.2 },
}
local SHRUNK = {
  faster = { speed = 0.88 }, tougher = { health = 0.85 }, sharper = { skill = 0.87 }, braver = { morale = 0.8 },
}
W.on("soldier_in", function(s)
  if not data() then return end
  local side, unit, own = s.faction, A.unit(s), sheet(s)
  local monster = unit.monster == true
  change(s, {
    morale = M.times("morale", side), skill = M.times("aim", side),
    health = M.times("health", side) * (monster and M.times("monster_health", side) or 1),
  })
  for _, m in ipairs(mods(side, "unit_morale").all) do if m.unit == unit.id then change(s, { morale = m.n }) end end
  for _, id in ipairs(W.side(side).adaptations or {}) do
    local a = M.ADAPTED[id]
    local times = type(a) == "table" and (monster and a.monster or unit.follows and a.basic)
    if times then change(s, times) end
  end
  local b = W.state.battle
  if (b.veterans or 0) < M.sum("veterans", side) and side == "axis" and not monster and s.wh.level < 3 then b.veterans, s.wh.level = (b.veterans or 0) + 1, 3 end
  local cover = M.times("cover", side)
  if cover ~= 1 and not s.creature then
    local body = { cover_scale = cover }
    for k, v in pairs(unit.body or {}) do body[k] = k == "cover_scale" and v * cover or v end
    QM.Bodies.set(s, body)
  end
  if not own then return end
  for _, perk in ipairs(perks(own)) do change(s, perk) end
  -- Tired, or somebody he knew has died.
  if own.low then change(s, { morale = 0.7 }) end
  if own.better then change(s, GROWN[own.better] or {}) end
  if own.worse then change(s, SHRUNK[own.worse] or {}) end
  for _, perk in ipairs(perks(own)) do if perk.enter then perk.enter(s, own) end end
end, OWNER)

W.on("group_in", function(g, e)
  if not data() then return end
  if e.tag == "guest" and g.members[1] then W.state.battle.guest = g.members[1] end
  if g.kind == "vehicle" then
    local times, health = M.times("vehicle_speed", g.side), M.times("monster_health", g.side)
    for _, v in ipairs(G.men(g)) do
      v.speed, v.health, v.maxHealth = v.speed * times, v.health * health, v.maxHealth * health
      M.ailing(v, sheet(v))
    end
    return
  end
  local men, more = G.men(g), 1
  for _, s in ipairs(men) do
    local own = sheet(s)
    for _, perk in ipairs(own and perks(own) or {}) do
      more = max(more, perk.group or 1)
      if perk.joined then perk.joined(s, g) end
    end
  end
  if more > 1 then for _, s in ipairs(men) do change(s, { morale = more }) end end
end, OWNER)

-- Wounds. ---------------------------------------------------------------------------------------------------------------------------
local function tally(key, n)
  local b = W.state.battle
  b.tally = b.tally or {}
  b.tally[key] = (b.tally[key] or 0) + (n or 1)
end
local function mark(s, key, n)
  s.wh.marks = s.wh.marks or {}
  s.wh.marks[key] = n and (s.wh.marks[key] or 0) + n or true
end
-- Whoever takes over a section when the one who led it falls can have his rank afterwards. `lent` is the skill he gets for it.
W.on("group_leader", function(g, _, s)
  if g.side ~= "allied" or not s.wh.lent or type(g.led) ~= "string" or g.led == s.wh.unit then return end
  mark(s, "led")
  s.wh.marks.led = g.led
end, OWNER)
local PSYCHIC = { psychic = true, warp = true }
local COLD = { fire = true, cold = true, frost = true, heat = true }
local AIR = { gas = true, vacuum = true, poison = true }
-- The other half of a pair of synapse creatures, while it is close.
local function twin(s, own)
  local other = own and own.pair and soldier_of(own.pair)
  return other and A.fit(other) and apart(s, other) < PAIR.near
end
local function artillery(source) return source.kind == "blast" and tostring(source.weapon):find(":card_", 1, true) ~= nil end
-- Times what a side does, for a soldier or a vehicle that is hit.
local function dealt(side, source, heavy)
  local n = M.times("damage", side)
  if source.kind == "melee" then n = n * M.times("melee", side) end
  if artillery(source) then n = n * M.times("artillery", side) end
  return heavy and n * M.times("monster_damage", side) or n
end

QM.Damage.on(function(s, amount, source)
  if not s.wh or not data() then return end
  local by = source.by
  local side = by and by.wh and by.faction or artillery(source) and W.other(s.faction) or nil
  if side and side ~= s.faction then
    if M.no_shooting(by, s) then return 0 end
    amount = amount * dealt(side, source, A.unit(s) and A.unit(s).monster)
    if M.has("adapted", s.faction) then amount = amount * LEARNED end
  end
  if PSYCHIC[source.kind] then amount = amount * M.times("psychic", side or s.faction) end
  if s.creature then
    if AIR[source.kind] and adapted(s.faction, "deep_lungs") then return 0 end
    if COLD[source.kind] and adapted(s.faction, "cold_blood") then amount = amount / 2 end
  end
  if source.kind == "fire" then
    amount = amount * M.times("fire", s.faction)
    if s.faction == "allied" then
      if amount > 0 then mark(s, "burnt") end
      if W.state.battle.tally == nil or not W.state.battle.tally.fire then tally("fire") end
    end
  end
  local his = by and by ~= s and by.wh and sheet(by)
  for _, perk in ipairs(his and perks(his) or {}) do if perk.deal then amount = perk.deal(s, amount, source, his) end end
  if his and by.creature and source.kind ~= "fire" and twin(by, his) then amount = amount * PAIR.does end
  local own = sheet(s)
  local luck = false
  if twin(s, own) then amount = amount * PAIR.takes end
  for _, perk in ipairs(own and perks(own) or {}) do
    if perk.hurt then amount = perk.hurt(s, amount, source, own) end
    luck = luck or perk.luck
  end
  if s.wh.last_word then return 0 end                         -- kit.lua: he goes on for a while
  -- What would have been the end of him.
  if amount > 0 and (source.lethal or amount >= s.health) and s.health > LUCK and not s.wh.lucky then
    if luck or adapted(s.faction, "second_heart") and s.creature and W.rng("campaign")(5) == 1 then
      s.wh.lucky = true
      if luck then mark(s, "saved") end
      return s.health - LUCK
    end
    if s.creature then s.wh.lucky = true end         -- one in five has a second heart, and this one hasn't
  end
  if own and own.gift == "last_word" then amount = M.last_word(s, amount, source) end
  return amount
end, OWNER)

local hurt = W.vehicles.hurt
function W.vehicles.hurt(v, amount, source)
  if data() and v.wh and source then
    local by = source.by
    local side = by and by.wh and by.faction or W.other(v.faction)
    if side ~= v.faction then
      amount = amount * dealt(side, source, true)
      if M.has("adapted", v.faction) then amount = amount * LEARNED end
    end
    if by and by.wh and has_trait(by, "tank_shy") then amount = amount * 1.25 end
    if source.kind == "fire" then amount = amount * M.times("fire", v.faction) end
    if by and by.creature and adapted(by.faction, "acid_glands") and source.kind == "shot" then v.wh.eaten = max(v.wh.eaten or 0, 1) end
  end
  return hurt(v, amount, source)
end
QM.Buffs.define(W.id("campaign_barbed"), { name = "Barbs", time = 4, stack = false, move_bonus = -30 })
QM.Events.on("soldier_fired", function(s, target, hit)
  if not (hit and target and target.wh and s.creature and data()) then return end
  if adapted(s.faction, "barbs") and target.weapon then QM.Buffs.give(target, W.id("campaign_barbed")) end
  if adapted(s.faction, "acid_glands") and not target.wh.acid and target.weapon then
    target.wh.acid, target.wh.armour = true, max(0, (target.wh.armour or 0) - 1)
  end
end, OWNER)

-- Buffs that last as long as something is true. ---------------------------------------------------------------------------------------
-- How far a side is seen is a matter of how well the other one sees.
local sight = {}
local function sight_buff(side)
  local n = M.times("hidden", W.other(side))
  for _, m in ipairs(mods(W.other(side), "detected").all) do if not m.vehicles then n = n * m.n end end
  if n == 1 then return nil end
  local percent = floor((n - 1) * 100 + 0.5)
  if not sight[percent] then
    sight[percent] = W.id("campaign_sight_" .. (percent + 1000))
    QM.Buffs.define(sight[percent], { name = "Sees further or less far", detect_bonus = percent })
  end
  return sight[percent]
end
--- How much further off this vehicle is seen than usual, for the machine's view. Red ones, say.
function M.shows(v)
  local n = 1
  for _, m in ipairs(not v.weapon and data() and mods(v.faction, "detected").all or {}) do if m.vehicles then n = n * m.n end end
  return n
end
QM.Buffs.hold_with(function(s, out)
  if not s.wh or not data() then return end
  if M.has("unpinned", s.faction) then out[W.id("campaign_unpinned")] = true end
  local seen = sight_buff(s.faction)
  if seen then out[seen] = true end
  local own = sheet(s)
  if not own then return end
  if own.better == "harder to see" then out[W.id("campaign_harder_to_see")] = true end
  if own.worse == "harder to see" then out[W.id("campaign_easier_to_see")] = true end
  for _, perk in ipairs(perks(own)) do
    local buff = perk.hold and perk.hold(s, own)
    if buff then out[W.id("campaign_" .. buff)] = true end
  end
end)

if W.swarm.reach then
  local reach = W.swarm.reach
  function W.swarm.reach(node)
    local n, own = reach(node), sheet(node)
    if not data() then return n end
    return n * M.times("synapse", node.faction) * (adapted(node.faction, "loud_mind") and 1.25 or 1) * (own and own.reach or 1)
  end
end

-- While it runs. ------------------------------------------------------------------------------------------------------------------------
local function brave(side, against)
  for _, m in ipairs(mods(side, "brave").all) do if not m.of or m.of == against then return true end end
  return false
end
local nerve = setmetatable({}, { __mode = "k" })           -- the morale somebody shaky had when we last looked
W.every(STEP, function(dt)
  if not data() then return end
  for _, side in ipairs({ "allied", "axis" }) do
    local all_brave = brave(side, W.side(W.other(side)).army)
    local feral = M.times("feral", side) * (adapted(side, "many_minds") and MINDS or 1)
    for _, s in ipairs(A.all(side)) do
      local own = sheet(s)
      local keeps = all_brave or own and own.brave
      for _, perk in ipairs(own and perks(own) or {}) do
        keeps = keeps or perk.brave
        if perk.tick then perk.tick(s, dt, own) end
        if perk.shakes then
          if nerve[s] and s.morale < nerve[s] then s.morale = max(1, s.morale - (nerve[s] - s.morale) * (SHAKES - 1)) end
          nerve[s] = s.morale
        end
      end
      if keeps then s.morale, s.retreating = max(s.morale, s.maxMorale), 0 end
      if feral ~= 1 and s.creature and not s.creature.feral and (s.creature.deaf or 0) > 0 then s.creature.deaf = max(0, s.creature.deaf - (1 - 1 / feral) * dt) end
      if own and has_trait(s, "tank_shy") then
        for _, v in ipairs(player.deployedVehicles) do
          if v.faction ~= side and v.dead ~= 1 and apart(s, v) < TANK then s.morale = max(1, s.morale - 4 * dt) break end
        end
      end
    end
    local itch = M.times("itch", side)
    if itch ~= 1 then for _, g in ipairs(G.all(side)) do if g.mob then g.mob.itches = itch end end end
  end
end, OWNER)

W.on("battle_start", function(fresh)
  if not fresh or not data() then return end
  for _, side in ipairs({ "allied", "axis" }) do W.cards.gain(side, M.sum("resource", side)) end
end, OWNER)

W.on("soldier_down", function(s)
  local own = data() and sheet(s)
  for _, perk in ipairs(own and perks(own) or {}) do
    -- shortcut: a battle that is saved and left in these few seconds forgets it, until W.after is saved.
    if perk.up and not s.wh.got_up then W.after(AGAIN, function() if A.raise(s) then s.wh.got_up = true end end, OWNER) end
  end
end, OWNER)

-- What the campaign counts. ------------------------------------------------------------------------------------------------------------
W.on("soldier_dead", function(s, by)
  local b = W.state.battle
  local unit = b and data() and A.unit(s)
  if not unit then return end
  if b.guest == s.id then W.missions.count("guest", "dead") end
  local leads = false
  for _, p in ipairs(b.people) do if p.id == s.id then leads = p.leads == true end end
  local psyker = A.has(s, "psyker")
  if s.faction == "axis" then
    if leads then tally("leaders") end
    if unit.node then tally("nodes") end
    if psyker then tally("psykers") end
    if by and by.wh and by.faction == "allied" and (by.flagged or 0) <= 0 then mark(by, "unseen", 1) end
  else
    if unit.node then tally("nodes_lost") end
    if psyker then tally("psykers_lost") end
    if (unit.cost or 99) <= 4 then tally("small_lost") end
  end
  local killer = by and by.wh and by.faction ~= s.faction and by.creature and A.unit(by)
  if killer and not s.creature and not (killer.follows or killer.node or killer.monster) and adapted(by.faction, "terror") then
    for _, m in ipairs(A.all(s.faction)) do m.morale = max(0, m.morale - TERROR) end
  end
  if s.creature and by and by.wh and by ~= s and by.weapon and by.faction ~= s.faction and adapted(s.faction, "spite") and apart(s, by) < 60 then
    A.hurt(by, SPITE, { kind = "fire", by = s })
  end
end, OWNER)
QM.Events.on("vehicle_destroyed", function(v) if data() and v.wh and v.faction == "axis" then tally("vehicles") end end, OWNER)
W.on("card_played", function(side, card)
  if not data() then return end
  if side == "axis" then
    if W.cards.card(card).calls == "airstrike" then tally("air") end
    return
  end
  if W.cards.card(card).below then tally("tunnels") end
  local t = W.state.battle.tally or {}
  W.state.battle.tally, t.cards = t, t.cards or {}
  for _, id in ipairs(t.cards) do if id == card then return end end
  t.cards[#t.cards + 1] = card
end, OWNER)

M.kit = {
  data = data, sheet = sheet, mods = mods, adapted = adapted, mark = mark, tally = tally, apart = apart, night = night, soldier_of = soldier_of, change = change,
}
W.campaign_battle = M
for _, name in ipairs({ "forces", "field", "kit", "adaptations" }) do require("mud_and_blood_40000/campaign_battle/" .. name) end

return M
