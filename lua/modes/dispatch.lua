-- The dispatch of Last Redoubt: one offer after each block of five waves, to take or to leave. The texts are in data/modes.lua.
--
-- OFFERS[id] = {
--   can(m)                 whether it can come up now. Without one it always can
--   yes, no                what the two answers are called. more: a second text under each, { yes, no }
--   take(m), leave(m)      what they do. Who leaves an offer mostly gets nothing: then there is no leave
--   tick(m, dt)            while m.own.fx[id] lasts, twice a second
--   over(m)                when it has run out
-- }
-- What an offer changes for a block lasts until the wave in m.own.fx[id], and what it does to one wave stands in R.mod(m, n).
local W = MnB40k
local A, G, B, V = W.army, W.groups, W.battle, W.vehicles

return function(M)
local D = {}
local OFFERS = {}
D.OFFERS = OFFERS
local Panel = require("mud_and_blood_40000/modes/panel")
local OWNER = W.id("dispatch")
local floor, max, min = math.floor, math.max, math.min
local rng = W.rng("dispatch")
local ROWS = W.data("modes").dispatch

-- The numbers that the design leaves open.
local N = {
  boots = -25, half = 0.5, guards = 1.4, less_morale = 15, repaired = 1.1, explodes = 2, civilians = 10, hold = 4, drink = { morale = 20 },
  strays = { groups = 4, each = 10 }, guns = 300, bless = 180, creature = 1, talks = 2, spy = 1.12, squig = 45, loud = 1.2, eaten = 8,
  hatch = 3, bait = 4, wall = 6, noise = 1.15, disobeys = 6, boss = { win = 0.85, seconds = 90 }, burn = 2, shot = 3, mail = 25, wire = 5,
  painted = 25,
}
local BUFFS = {
  slow_boots = { name = "Bad boots", move_bonus = N.boots }, drunk = { name = "Has had a drink", skill_bonus = -15 },
  supplied = { name = "Plenty of ammunition", burst_bonus = 40, bulk_bonus = 40, skill_bonus = 8 }, blessed = { name = "Blessed weapons", damage_bonus = 25 },
  painted = { name = "Red paint", move_bonus = N.painted }, far_sight = { name = "Flares", detect_bonus = 60 },
}
for id, keys in pairs(BUFFS) do
  keys.stack = false
  QM.Buffs.define(W.id("redoubt_" .. id), keys)
end
local function buff(s, id) QM.Buffs.give(s, W.id("redoubt_" .. id), { time = 2 }) end

local function who(name) return (M.pack("allied").redoubt.people or {})[name] end
local function army_is(army) return W.side("axis").army == army end
local function talkers() return not W.armies[W.side("allied").army].creatures and not W.armies[W.side("axis").army].creatures end
local function mine() return A.all("allied") end
local function first(unit, side)
  for _, s in ipairs(A.all(side or "allied")) do if s.wh.unit == unit then return s end end
end
local function apart(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function lasts_block(m, id) m.own.fx[id] = m.own.wave + 5 end
local function next_wave(m) return M.mod(m, m.own.wave + 1) end
local function forget(s) for i, p in ipairs(W.state.battle.people) do if p.id == s.id then table.remove(W.state.battle.people, i) return p end end end
-- Dead without a fight, with a sentence for the page after the battle.
local function dies(s, how)
  for _, p in ipairs(W.state.battle.people) do if p.id == s.id then p.by = how end end
  QM.Damage.kill(s, { kind = "other" })
  for _, p in ipairs(W.state.battle.people) do if p.id == s.id then p.by = how end end
end
local function joins(m, unit, n, name)
  local ids, g = W.missions.put("allied", { { unit, n } }, M.camp(m, 120))
  local s = A.by_id(ids[1])
  if name and s then
    s.name = name
    for _, p in ipairs(W.state.battle.people) do if p.id == s.id then p.name = name end end
  end
  return s, g, ids
end
local function strongest(side)
  local best
  for _, s in ipairs(A.all(side)) do if not best or (A.unit(s).cost or 0) > (A.unit(best).cost or 0) then best = s end end
  return best
end
local function weakest(side)
  local best
  for _, s in ipairs(A.all(side)) do if not s.creature or not s.creature.node_of then if not best or (A.unit(s).cost or 99) < (A.unit(best).cost or 99) then best = s end end end
  return best
end
local function bang(x, y, what) createExplosion(W.id(what or "card_basilisk"), x, y) end
local function held(m)
  local out = {}
  for i = 1, 3 do local z = m.zone("relay" .. i) if z.owner == "allied" and not z.dead then out[#out + 1] = z end end
  return out
end
-- A few of the enemy's plainest soldiers, or one unit of anybody's, on his side at a spot.
local function foe(unit, n, x, y)
  local ids = W.missions.put("axis", { { unit, n } }, x, y)
  return A.by_id(ids[1])
end

-- For everybody. ----------------------------------------------------------------------------------------------------------------
OFFERS.sniper_wants_join_boots = {
  yes = "Give her the boots", no = "Send her away",
  can = function() return who("marksman") and first(who("medic")) end,
  take = function(m)
    local s = joins(m, who("marksman"), 1)
    if s then s.wh.level = 3 end
    m.own.slow = first(who("medic")).id
    m.own.fx.sniper_wants_join_boots = 1e6
  end,
  tick = function(m)
    local s = A.by_id(m.own.slow)
    if s then buff(s, "slow_boots") end
  end,
}
OFFERS.someone_found_heavy_gun = {
  yes = "Fetch it", no = "Leave it there", more = { "Send somebody to the mark on the map before the next block begins to count, and bring it to the command post.", "The enemy gets it for sure." },
  take = function(m)
    local z = m.zone("relay2")
    local x, y = m.free(z.x + 1100, z.y + (rng(2) == 1 and -260 or 260), 60)
    m.add_item({ id = "gun", name = "The heavy gun", x = x, y = y })
    m.add("carry", { id = "gun" .. m.own.wave, items = { "gun" }, place = { x = m.zone("post").x, y = m.zone("post").y, r = 190 }, name = "Bring it here",
      text = { "Bring the heavy gun to your command post before the enemy takes it.", false } })
    m.own.gun, m.own.fx.someone_found_heavy_gun = { x = x, y = y, till = m.own.wave + 1 }, m.own.wave + 2
  end,
  leave = function(m) D.enemy_gun(m) end,
  tick = function(m)
    local gun, item = m.own.gun, m.item("gun")
    if not gun then return end
    if item and item.home then
      M.raise(m, "gun", M.camp(m, 170))
      m.own.gun = nil
    elseif m.own.wave > gun.till and item and not item.by then
      D.enemy_gun(m)
      m.own.gun = nil
    else return end
    -- Fetched or lost, there is nothing to carry any more.
    for i, t in ipairs(W.state.mission.items) do if t.id == "gun" then table.remove(W.state.mission.items, i) break end end
    for i, t in ipairs(W.state.mission.tasks) do if t.verb == "carry" and t.items[1] == "gun" then table.remove(W.state.mission.tasks, i) break end end
  end,
}
function D.enemy_gun(m)
  local z = m.zone("relay2")
  local x, y = m.free(z.x + 620, z.y + 140, 60)
  M.raise(m, "gun", x, y, "axis")
  m.say("The enemy has the heavy gun, and has put it up near your relays")
end
OFFERS.split_next_wave_half = {
  yes = "Split it", no = "Fight it whole",
  can = function(m) return m.own.wave % 5 == 0 end,
  take = function(m) next_wave(m).half = true end,
}
OFFERS.enemy_deserter_will_show = {
  yes = "Let him stay", no = "Send him back", can = talkers,
  take = function(m)
    M.mod(m, m.own.wave + 5).guards = N.guards
    m.own.fx.enemy_deserter_will_show = m.own.wave + 5
  end,
  tick = function(m)
    local s = m.own.leader and A.by_id(m.own.leader)
    if s and A.fit(s) then s.flagged = max(s.flagged, 2) end
  end,
}
OFFERS.soldiers_youve_lost_comes = {
  yes = "Take him back", no = "Turn him away", can = function() return talkers() and D.lost() ~= nil end,
  take = function(m)
    local p = D.lost()
    p.back = true
    local s = joins(m, p.unit, 1, p.name)
    local g, near, least = s and G.of(s), nil, nil
    for _, o in ipairs(s and G.all("allied") or {}) do
      local x, y = G.centre(o)
      local d = x and o ~= g and o.kind ~= "vehicle" and #o.members > 2 and (x - s.x) ^ 2 + (y - s.y) ^ 2
      if d and (not least or d < least) then near, least = o, d end
    end
    if not near then return end
    G.join(near, g)
    for _, o in ipairs(G.men(near)) do if o ~= s then o.morale, o.maxMorale = max(5, o.morale - N.less_morale), max(20, o.maxMorale - N.less_morale) end end
  end,
}
--- The last soldier on foot who died, and hasn't been back yet.
function D.lost()
  local people = W.state.battle.people
  for i = #people, 1, -1 do
    local p = people[i]
    if p.side == "allied" and p.by and not p.back and not p.vehicle and W.units[p.unit] and not W.units[p.unit].monster then return p end
  end
end
OFFERS.dig_tunnel_between_relays = {
  yes = "Dig it", no = "Don't", can = function(m) return #held(m) >= 2 and not m.own.tunnel end,
  take = function(m)
    local z = held(m)
    m.own.tunnel = {}
    D.passage(z[1], z[#z]).start(m.own.tunnel)
    m.own.fx.dig_tunnel_between_relays = 1e6
  end,
  tick = function(m, dt) D.passage().tick(m.own.tunnel, dt) end,
}
local passage
--- Two holes that lead to each other, as the conditions have them.
function D.passage(from, to)
  if not passage or from then
    passage = W.conditions.kit.passages({ start = function(c)
      for i, z in ipairs({ from, to }) do
        local x, y = W.missions.free(z.x - 90, z.y + 70, 40)
        c.doors[i] = { x = x, y = y, to = 3 - i }
      end
    end })
  end
  return passage
end
OFFERS.stranger_offers_repair_everything = {
  yes = "Let him work", no = "Throw him out", can = function(m) return m.own.built[1] ~= nil end,
  take = function(m)
    M.mend(m)
    local mod = next_wave(m)
    mod.way, mod.factor = rng(2) == 1 and "north" or "south", N.repaired
  end,
}
OFFERS.truck_full_ammunition_turns = {
  yes = "Open it", no = "Push it off the road",
  more = { function()
    local unit = who("crafter")
    if not (unit and first(unit)) then return "Nobody here can tell whether it's safe." end
    return D.trap() and "Your " .. W.units[unit].name .. " has found a wire on the door. It will explode." or "Your " .. W.units[unit].name .. " has looked at it, and says it's safe."
  end },
  take = function(m)
    if D.trap() then
      local x, y = M.camp(m, 150)
      bang(x, y)
      bang(x + 40, y - 30)
    else lasts_block(m, "truck_full_ammunition_turns") end
  end,
  tick = function() for _, s in ipairs(mine()) do buff(s, "supplied") end end,
}
-- Settled when the offer comes, so that an engineer can tell.
function D.trap() return W.missions.now().own.trap == 1 end
OFFERS.swap_best_support_card = {
  yes = "Swap it", no = "Keep it", can = function() return W.cards.hand("allied")[1] ~= nil and #D.other_cards() >= 2 end,
  more = { function() return "You would give up " .. W.cards.card(D.best_card()).name .. "." end },
  take = function()
    local hand, best, other = W.side("allied").cards, D.best_card(), D.other_cards()
    for i, id in ipairs(hand) do if id == best then table.remove(hand, i) break end end
    for _ = 1, 2 do hand[#hand + 1] = table.remove(other, rng(#other)) end
  end,
}
function D.best_card()
  local best
  for _, id in ipairs(W.cards.hand("allied")) do if not best or W.cards.card(id).price > W.cards.card(best).price then best = id end end
  return best
end
function D.other_cards()
  local have, out = {}, {}
  for _, id in ipairs(W.cards.hand("allied")) do have[id] = true end
  for _, id in ipairs(W.modes.skirmish.limits(W.side("allied").army).cards) do if not have[id] then out[#out + 1] = id end end
  return out
end
OFFERS.give_civilians_guns_theyll = {
  yes = "Give them guns", no = "Keep them out of it", can = function() return who("civilians") ~= nil and B.room("allied") >= N.civilians end,
  take = function(m) joins(m, who("civilians"), N.civilians) end,
}
OFFERS.light_whole_map_next = {
  yes = "Light it up", no = "Leave it dark",
  take = function(m) lasts_block(m, "light_whole_map_next") end,
  tick = function() for _, side in ipairs({ "allied", "axis" }) do for _, s in ipairs(A.all(side)) do buff(s, "far_sight") end end end,
}
OFFERS.someone_youve_never_met = {
  yes = "Let him", no = "No", can = function(m) return talkers() and #held(m) > 0 end,
  take = function(m)
    local z = held(m)[rng(#held(m))]
    local ids, g = W.missions.put("allied", { { W.armies[W.side("allied").army].roles.elite, 1 } }, z.x + 40, z.y)
    local s = A.by_id(ids[1])
    if not s then return end
    s.name, s.maxHealth, s.health, g.still = "The stranger", s.maxHealth * N.hold, s.maxHealth * N.hold, 1e9
    forget(s)
    m.own.stranger = { id = s.id, relay = z.id }
    lasts_block(m, "someone_youve_never_met")
  end,
  over = function(m)
    local s = A.by_id(m.own.stranger.id)
    if s and s.dead == 0 then B.off(s) end
    m.own.dry, m.own.fx.dry = m.own.stranger.relay, m.own.wave + 5
    m.say("The stranger is gone, and so are the supplies of his relay")
  end,
}
OFFERS.skip_wave_now_fight = {
  yes = "Skip it", no = "Fight it now",
  take = function(m)
    local n = m.own.wave + 1
    local skipped, last = M.mod(m, n), M.mod(m, n + 4)
    skipped.skipped, skipped.counts = true, -1
    last.add, last.counts = (last.add or 0) + M.rules.points(n, W.state.battle.spec.size, W.side("axis").level, 1), 1
  end,
}
OFFERS.give_everyone_drink_morale = {
  yes = "Hand it out", no = "Pour it away", can = function() return not W.armies[W.side("allied").army].creatures end,
  take = function(m)
    for _, s in ipairs(mine()) do s.maxMorale = max(s.maxMorale, s.morale + N.drink.morale) s.morale = s.morale + N.drink.morale end
    lasts_block(m, "give_everyone_drink_morale")
  end,
  tick = function() for _, s in ipairs(mine()) do buff(s, "drunk") end end,
}
OFFERS.enemy_wounded_calling_help = {
  yes = "Treat them", no = "Leave them there", can = function() return talkers() and who("medic") and first(who("medic")) ~= nil end,
  take = function(m)
    local mod = next_wave(m)
    M.way(m, m.own.wave + 1)
    mod.known, m.own.fx.enemy_wounded_calling_help = true, m.own.wave + 1
  end,
  tick = function() for _, s in ipairs(mine()) do if s.wh.unit == who("medic") then A.busy(s, 1.5) end end end,
}
OFFERS.officer_turns_forty_soldiers = {
  yes = "Take them in", no = "Send them on", can = function() return who("officer") ~= nil and B.room("allied") >= 41 end,
  take = function(m)
    local o = joins(m, who("officer"), 1)
    if not o then return end
    m.own.strays = { officer = o.id, ids = {} }
    for _ = 1, N.strays.groups do
      local _, _, ids = joins(m, W.armies[W.side("allied").army].roles.line, N.strays.each)
      for _, id in ipairs(ids) do table.insert(m.own.strays.ids, id) end
    end
    m.own.fx.officer_turns_forty_soldiers = 1e6
  end,
  tick = function(m)
    local all = m.own.strays
    local o = A.by_id(all.officer)
    if o and o.dead == 0 then return end
    for _, id in ipairs(all.ids) do
      local s = A.by_id(id)
      if s and s.dead == 0 then B.off(s) end
    end
    m.own.fx.officer_turns_forty_soldiers = nil
    m.say("The officer is dead, and his soldiers have left")
  end,
}
OFFERS.find_crate_marked_do = {
  yes = "Open it", no = "Leave it shut", can = function() return D.creature() ~= nil and D.good_gun() ~= nil end,
  take = function(m)
    local gun, s = D.good_gun()
    weaponCreator(s.weapon, "wh_" .. gun)
    floatyText(s, W.weapons[gun].name)
    m.own.box = m.own.wave + 1
    m.own.fx.find_crate_marked_do = m.own.box
  end,
  tick = function(m)
    if m.own.box ~= m.own.wave then return end
    m.own.box = nil
    local x, y = M.camp(m, 260)
    foe(D.creature(), 1, x, y)
    m.say("Whatever was in the crate has got out")
  end,
}
--- A creature that isn't of either army, if there can be any.
function D.creature()
  local list = {}
  for _, pack in ipairs(W.modes.skirmish.armies()) do
    if pack.creatures then for id, u in pairs(W.units) do if u.army == pack.id and (u.cost or 0) >= 15 and (u.cost or 0) <= 30 and not u.node then list[#list + 1] = id end end end
  end
  table.sort(list)
  return list[1] and list[W.missions.now().own.wave % #list + 1]
end
--- The best gun of the army that one of its plain soldiers could carry, and him.
function D.good_gun()
  local side = W.armies[W.side("allied").army]
  if side.creatures then return end
  local best, cost
  for id, u in pairs(W.units) do
    if u.army == side.id and u.cost and u.cost <= 24 and not u.monster and W.weapons[u.weapon] and type(W.weapons[u.weapon].range) == "number" and W.weapons[u.weapon].range >= 250
      and (not cost or u.cost > cost or u.cost == cost and id < best) then best, cost = id, u.cost end
  end
  local s = first(side.roles.line)
  if best and s then return W.units[best].weapon, s end
end
OFFERS.electrify_barbed_wire_hurts = {
  yes = "Switch it on", no = "Leave it", can = function(m)
    for _, b in ipairs(m.own.built) do if b.kind == "wire" and b.side == "allied" then return true end end
    return false
  end,
  take = function(m) m.own.fx.electrify_barbed_wire_hurts = 1e6 end,
  tick = function(m, dt)
    for _, b in ipairs(m.own.built) do
      if b.kind == "wire" then
        A.near(b.x, b.y, 130, function(s, d)
          if s.faction == "axis" and math.abs(s.x - b.x) < 45 or d < 60 then
            A.hurt(s, N.wire * (s.faction == "axis" and 3 or 1) * dt, { kind = "gas" })
          end
        end)
      end
    end
  end,
}
OFFERS.soldiers_wants_go_over = {
  yes = "Let him try", no = "Keep him here", can = function() return talkers() and #mine() > 4 end,
  take = function(m)
    local s = weakest("allied")
    if rng(N.talks) == 1 then
      next_wave(m).skipped = true
      m.say(s.name .. " is back. They won't attack you in the next wave")
    else
      local name = s.name
      dies(s, "went over to talk to the enemy and never came back")
      s.x, s.y = 10000, 10000
      m.say(name .. " hasn't come back")
    end
  end,
}
OFFERS.find_spys_notebook_about = {
  yes = "Stay and read it", no = "Go after the spy",
  take = function(m)
    M.way(m, m.own.wave + 1)
    next_wave(m).known = true
    D.reported(m)
  end,
  leave = function(m)
    local z = m.zone("relay2")
    local s = foe(W.armies[W.side("axis").army].roles.line, 1, m.free(z.x + 260, z.y - 200))
    if not s then return end
    s.name = "The spy"
    forget(s)
    m.own.spy, m.own.fx.find_spys_notebook_about = s.id, m.own.wave + 2
    m.say("The spy is running. Get him before he reaches his own people")
  end,
  tick = function(m)
    local s = m.own.spy and A.by_id(m.own.spy)
    if not s then return end
    if not A.fit(s) then
      m.own.spy = nil
      return m.say("The spy won't tell anybody anything")
    end
    s.flagged = max(s.flagged, 2)
    local g, x = G.of(s), M.box_of(m, "front")[1]
    if s.x > x then
      m.own.spy = nil
      B.off(s)
      return D.reported(m)
    end
    if g and not g.order then G.order(g, { x = x + 200, y = s.y, run = true }) end
    if g then g.still = W.now() + 2 end
  end,
}
function D.reported(m)
  for i = 1, 3 do
    local mod = M.mod(m, m.own.wave + i)
    mod.factor = (mod.factor or 1) * N.spy
  end
  m.say("The enemy knows how you fight. The next three waves are larger")
end

-- For the armies that have somebody for them. --------------------------------------------------------------------------------------
OFFERS.general_wants_visit_during = {
  yes = "Invite him", no = "Tell him it's too dangerous", can = function() return who("tank") ~= nil end,
  take = function(m)
    local s = joins(m, who("officer"), 1, "The General")
    m.own.guest = s and s.id
    lasts_block(m, "general_wants_visit_during")
  end,
  over = function(m)
    local s = A.by_id(m.own.guest)
    if not s or s.dead ~= 0 then return m.say("The General is dead. Nobody is sending you a tank") end
    B.off(s)
    B.reinforce("allied", { { unit = who("tank"), n = 1 } })
    m.say("The General has left, and his tank is on its way")
  end,
}
local function guns(ready)
  local book = W.cards.kit.book("allied")
  for _, id in ipairs(W.cards.hand("allied")) do
    if W.cards.card(id).calls == "artillery" then book.cool[id] = not ready and max(5, book.cool[id] or 0) or nil end
  end
end
OFFERS.get_all_artillery_part = {
  yes = "Take it all", no = "Share it", can = function()
    for _, id in ipairs(W.cards.hand("allied")) do if W.cards.card(id).calls == "artillery" then return true end end
    return false
  end,
  take = function(m) m.own.fx.get_all_artillery_part, m.own.guns = m.own.wave + 10, m.own.wave + 5 end,
  tick = function(m) guns(m.own.wave <= m.own.guns) end,
}
OFFERS.commissar_list_troublemakers_let = {
  yes = "Let him", no = "Tear up the list", can = function() return who("executioner") and first(who("executioner")) ~= nil and #mine() >= 8 end,
  take = function(m)
    for _ = 1, N.shot do
      local s = weakest("allied")
      if s then dies(s, "was shot by the Commissar") end
    end
    lasts_block(m, "commissar_list_troublemakers_let")
  end,
  tick = function() for _, s in ipairs(mine()) do s.morale = max(s.morale, 40) end end,
}
OFFERS.last_survivor_vostroyan_company = {
  yes = "Take him in", no = "Send him on", can = function() return who("lone") ~= nil end,
  take = function(m)
    local lone = who("lone")
    local x, y = M.camp(m, 170)
    local s = A.spawn(lone.unit, "allied", x, y, { origin = lone.origin, name = lone.name, level = 3 })
    if not s then return end
    s.skill = min(100, s.skill * 2)
    G.make("allied", "solo", s).still = 1e9
    table.insert(W.state.battle.people, { id = s.id, side = "allied", unit = lone.unit, name = lone.name })
    QM.Map.place("sandBags", x + 45, y, { cover = 65, side = "allied", id = W.id("redoubt_lone") })
  end,
}
OFFERS.priest_bless_weapons_do = {
  yes = "Let him bless them", no = "There's no time", can = function() return who("priest") and first(who("priest")) ~= nil end,
  take = function(m) m.own.blessed = W.now() + N.bless lasts_block(m, "priest_bless_weapons_do") end,
  tick = function(m)
    local before = W.now() < m.own.blessed
    for _, g in ipairs(G.all("allied")) do
      if before then g.fire = "hold" elseif not m.own.amen then g.fire = "will" end
    end
    if before then return end
    if not m.own.amen then m.say("Your weapons are blessed. Everybody can shoot again") end
    m.own.amen = true
    for _, s in ipairs(mine()) do buff(s, "blessed") end
  end,
  over = function(m) m.own.amen = nil end,
}
OFFERS.mail_come_hand_now = {
  yes = "Hand it out now", no = "Keep it for later",
  take = function(m) D.mail(m) end, leave = function(m) m.own.mail = true end,
}
function D.mail(m)
  m.own.mail = nil
  for _, s in ipairs(mine()) do s.maxMorale = s.maxMorale + N.mail s.morale = min(s.maxMorale, s.morale + N.mail) end
  m.say("Everybody has a letter from home")
end
OFFERS.ork_whos_bigger_than = {
  yes = "Let him join", no = "Send him away", can = function() return who("bigger") ~= nil and not first(who("bigger")) end,
  take = function(m) joins(m, who("bigger"), 1) end,
}
OFFERS.enough_red_paint_thing = {
  yes = "Paint your best one", no = "Keep the paint", more = { function() local name = D.to_paint(true) return name and "It goes on " .. name .. "." end },
  can = function() return D.to_paint() ~= nil end,
  take = function(m)
    local e, id = D.to_paint()
    m.own.painted = { car = e and id or nil, group = not e and id or nil }
    m.own.fx.enough_red_paint_thing = 1e6
  end,
  tick = function(m)
    local list, p = {}, m.own.painted
    local v = p.car and W.cards.vehicle_by_id(p.car)
    if v and v.dead ~= 1 then
      list[1] = v
      local def = V.unit(v)
      v.speed = def and v.speed and max(v.speed, (m.own.pace or v.speed) * 1.25) or v.speed
      m.own.pace = m.own.pace or v.speed / 1.25
    end
    local g = p.group and G.get(p.group)
    for _, s in ipairs(g and G.men(g) or {}) do
      list[#list + 1] = s
      if s.weapon then buff(s, "painted") end
    end
    -- Every enemy who could see one of them shoots at him first.
    for i, s in ipairs(list) do
      if i <= 3 then A.near(s.x, s.y, 420, function(e) if e.weapon and e.aim == 0 then QM.AI.target(e, s) end end, "axis") end
    end
  end,
}
--- The vehicle, or else the largest group: with name its name, else the vehicle (or false) and an id.
function D.to_paint(name)
  local best, size
  for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" and v.dead ~= 1 and V.unit(v) then if name then return "the " .. V.unit(v).name end return v, v.id end end
  for _, g in ipairs(G.all("allied")) do if not size or #g.members > size then best, size = g, #g.members end end
  if not best then return end
  if name then return best.name and "the group of " .. best.name or "your largest group" end
  return false, best.id
end
OFFERS.squigs_hungry_feed_them = {
  yes = "Feed them a Grot", no = "Let them go hungry", can = function() return who("small") and first(who("small")) ~= nil end,
  take = function() dies(first(who("small")), "was fed to the squigs") end,
  leave = function(m)
    local x, y = M.camp(m, 60)
    local n = 0
    A.near(x, y, 900, function(s)
      A.hurt(s, N.squig, { kind = "melee", pen = 0 })
      n = n + 1
      return n == 4
    end, "allied")
    m.say("The squigs have got out")
  end,
}
OFFERS.bet_teef_orks_money = {
  yes = "Bet", no = "Keep them", can = function(m) return (W.cards.has("allied")) >= 2 and #held(m) > 0 end,
  take = function(m)
    m.own.bet = { n = (W.cards.has("allied")), relays = #held(m) }
    W.cards.spend("allied", m.own.bet.n)
    m.own.fx.bet_teef_orks_money = m.own.wave + 1
  end,
  tick = function(m)
    if m.own.phase == "wave" and #held(m) < m.own.bet.relays then
      m.own.fx.bet_teef_orks_money, m.own.bet = nil, nil
      m.say("You have lost a relay, and the bet")
    end
  end,
  over = function(m)
    W.cards.gain("allied", m.own.bet.n * 2 / (W.state.cards.allied.times or 1))
    m.say("You have won the bet")
  end,
}
OFFERS.mek_wants_improve_command = {
  yes = "Let him", no = "Leave it as it is",
  can = function(m) return not m.own.louder end,
  take = function(m)
    m.own.louder = true
    m.task("post").grace, m.zone("post").take = m.task("post").grace * 2, m.zone("post").take * 1.5
    m.task("post").text = { "Don't lose the command post. It takes them 40 seconds now.", false }
    m.own.loud = N.loud
  end,
}
OFFERS.grots_want_day_off = {
  yes = "Give it to them", no = "Not a chance", can = function() return who("small") and first(who("small")) ~= nil end,
  take = function(m)
    m.own.off = 0
    for _, s in ipairs({ unpack(mine()) }) do
      if s.wh.unit == who("small") then
        B.off(s)
        m.own.off = m.own.off + 1
      end
    end
    lasts_block(m, "grots_want_day_off")
  end,
  leave = function(m) bang(M.camp(m, 130)) end,
  over = function(m) if m.own.off > 0 then B.reinforce("allied", { { unit = who("small"), n = m.own.off } }) end end,
}
OFFERS.eat_own_relays_biomass = {
  yes = "Eat it", no = "Keep it", can = function(m) return #held(m) >= 2 end,
  take = function(m)
    local z = held(m)
    z = z[#z]
    z.dead, z.locked, z.name = true, true, "An eaten relay"
    W.cards.gain("allied", N.eaten)
    local t = m.task("relays")
    for i, id in ipairs(t.zones) do if id == z.id then table.remove(t.zones, i) break end end
    t.need = #t.zones
  end,
}
OFFERS.creatures_hatching_too_early = {
  yes = "Feed it", no = "Don't", can = function() return who("early") ~= nil end,
  more = { "It costs " .. N.hatch .. " Biomass." },
  off = function() return (W.cards.has("allied")) < N.hatch and "You don't have enough Biomass." or nil end,
  take = function(m)
    W.cards.spend("allied", N.hatch)
    joins(m, who("early"), 1)
  end,
  leave = function(m) foe(who("early"), 1, M.camp(m, 200)) end,
}
OFFERS.sacrifice_synapse_creatures_control = {
  yes = "Sacrifice it", no = "Keep it", can = function() return #D.nodes() >= 2 end,
  take = function(m)
    local list = D.nodes()
    table.sort(list, function(a, b) return (A.unit(a).cost or 0) < (A.unit(b).cost or 0) end)
    dies(list[1], "was sacrificed")
    m.own.fx.sacrifice_synapse_creatures_control = 1e6
  end,
  -- Those who follow the nearest one hear it from half as far again.
  tick = function()
    for _, s in ipairs(mine()) do
      local c = s.creature
      if c and not (A.unit(s) and A.unit(s).node) then
        for _, node in ipairs(D.nodes()) do if apart(s, node) <= W.swarm.reach(node) * 1.5 then c.deaf = 0 break end end
      end
    end
  end,
}
function D.nodes()
  local out = {}
  for _, s in ipairs(mine()) do if s.creature and A.unit(s) and A.unit(s).node then out[#out + 1] = s end end
  return out
end
OFFERS.enemy_left_food_lying = {
  yes = "Send one", no = "Leave it", can = function() return who("small") and first(who("small")) ~= nil end,
  take = function()
    dies(first(who("small")), "was sent into a trap")
    W.cards.gain("allied", N.bait)
  end,
}
OFFERS.grow_living_wall_heals = {
  yes = "Grow it", no = "Don't", can = function(m) return #held(m) > 0 end,
  take = function(m)
    local z = held(m)
    z = z[rng(#z)]
    M.raise(m, "wall", m.free(z.x + 130, z.y, 60)).heals = N.wall
    for i = 1, 5 do
      local mod = M.mod(m, m.own.wave + i)
      mod.factor = (mod.factor or 1) * N.noise
    end
  end,
}
OFFERS.grow_creature_kind_swarm = {
  yes = "Grow it", no = "Don't", can = function() return who("old") ~= nil end,
  take = function(m)
    local x, y = M.camp(m, 160)
    local s = W.missions.park("allied", who("old"), x, y)
    m.own.old, m.own.fx.grow_creature_kind_swarm = s and s.id, 1e6
  end,
  tick = function(m, dt)
    local s = m.own.old and A.by_id(m.own.old)
    local g = s and A.fit(s) and G.of(s)
    if not g or rng() > dt / 20 then return end
    -- For a few seconds it goes for whoever is closest, whatever it was told.
    local x, y = s.x + 300, s.y
    A.near(s.x, s.y, 1200, function(e) x, y = e.x, e.y return true end, "axis")
    G.order(g, { x = x, y = y })
    g.still = W.now() + N.disobeys
    floatyText(s, "It isn't listening")
  end,
}
-- Their boss against your leader. Nobody else moves until one of them is down, or the time is up.
OFFERS.their_boss_may_challenge = {
  yes = "Send your leader", no = "Refuse", can = function() return strongest("allied") ~= nil and #mine() > 3 end,
  take = function(m)
    local s = strongest("allied")
    local z = m.zone("relay2")
    local theirs = foe(W.armies[W.side("axis").army].roles.leader, 1, z.x + 260, z.y)
    if not theirs then return end
    A.busy(s, 0)
    s.x, s.y, s.targetx, s.targety = z.x + 120, z.y, z.x + 120, z.y
    G.leave(s)
    G.make("allied", "solo", s)
    m.own.duel, m.own.fx.their_boss_may_challenge = { ours = s.id, theirs = theirs.id, till = W.now() + N.boss.seconds }, m.own.wave + 5
    m.own.till = W.now() + N.boss.seconds
  end,
  tick = function(m)
    local d = m.own.duel
    if not d then return end
    local a, b = A.by_id(d.ours), A.by_id(d.theirs)
    local up, down = a and A.fit(a), not (b and A.fit(b))
    if up and not down and W.now() < d.till then
      for _, g in ipairs(G.all()) do
        local s = g.leader and A.by_id(g.leader)
        local one = s == a or s == b
        if one then g.still = nil G.order(g, { attack = s == a and b or a, x = (a.x + b.x) / 2, y = (a.y + b.y) / 2, run = true }) else g.fire = "hold" end
        g.still = W.now() + 1.5
      end
      b.flagged = max(b.flagged, 2)
      return
    end
    for _, g in ipairs(G.all()) do g.fire, g.still = "will", nil end
    m.own.duel = nil
    if down and up then
      m.own.factor = (m.own.factor or 1) * N.boss.win
      m.say("Your leader has won. The next waves will be smaller")
    else
      if b and b.dead == 0 then B.off(b) end
      m.say("Your leader has lost the fight")
    end
    m.own.till = min(m.own.till or 0, W.now() + M.rules.of(m.own.start, "pause"))
  end,
}
OFFERS.spend_fuel_burn_dead = {
  yes = "Burn them", no = "Leave them", more = { "It costs " .. N.burn .. " of what you pay with." }, can = function() return D.bodies(false) > 0 end,
  off = function() return (W.cards.has("allied")) < N.burn and "You can't pay for the fuel." or nil end,
  take = function()
    W.cards.spend("allied", N.burn)
    D.bodies(true)
  end,
}
--- How many bodies lie about. burn: none do any more.
function D.bodies(burn)
  local list = Panel.bodies()
  for i, d in ipairs(burn and list or {}) do
    if i % 6 == 1 then QM.Fire.start(d.x, d.y, { size = 3, time = 8 }) end
    d.take()
  end
  return #list
end

-- One after each block. ---------------------------------------------------------------------------------------------------------------
--- Whether an offer could come up now.
function D.may(m, id)
  local row, def = ROWS[id], OFFERS[id]
  if not row or not def or (m.own.told or {})[id] then return false end
  if row.army and row.army ~= W.side("allied").army or row.enemy and not army_is(row.enemy) then return false end
  local ours = not row.armies
  for _, army in ipairs(row.armies or {}) do ours = ours or army == W.side("allied").army end
  if not ours then return false end
  if not def.can then return true end
  local ok, yes = pcall(def.can, m)
  if not ok then W.log("error: the offer %s failed and is left out: %s", id, tostring(yes)) OFFERS[id] = nil end
  return ok and yes and true or false
end
--- Draws the next one, or nil.
function D.draw(m)
  local list = {}
  for id in pairs(OFFERS) do if D.may(m, id) then list[#list + 1] = id end end
  table.sort(list)
  local id = list[1] and list[rng(#list)]
  m.own.offer, m.own.trap = id, rng(N.explodes)
  if id then
    m.own.told = m.own.told or {}
    m.own.told[id] = true
  end
  return id
end
local function answered(m, how)
  local id = m.own.offer
  m.own.offer = nil
  if m.own.asks then table.remove(m.own.asks, 1) end
  local def = OFFERS[id]
  if not def or not def[how] then return end
  local ok, err = pcall(def[how], m)
  if not ok then W.log("error: the offer %s failed: %s", id, tostring(err)) end
end
--- Takes or leaves the offer that is on the table.
function D.answer(m, yes) return answered(m, yes and "take" or "leave") end
Panel.make("offer", function()
  local m = M.run()
  if not m then return end
  local id = m.own.offer or D.draw(m)
  if not id then return end
  local row, def = ROWS[id], OFFERS[id]
  local function more(i)
    local t = def.more and def.more[i] or row.choices and row.choices[i]
    if type(t) == "function" then t = t() end
    return t
  end
  return { title = "THE DISPATCH", text = row.text, options = {
    { label = def.yes, text = more(1), off = def.off and def.off() or nil, run = function() answered(m, "take") end },
    { label = def.no, text = more(2), run = function() answered(m, "leave") end },
  } }
end)
Panel.button("last_redoubt", "mail", { order = 6, label = "Hand out the mail", text = "Everybody gets a letter, and has more morale from then on.",
  shown = function() local m = M.run() return m ~= nil and m.own.mail == true end, press = function() D.mail(M.run()) end })

--- Twice a second, for what still lasts.
function D.tick(m, dt)
  local own = m.own
  if own.loud and own.wave > 0 and own.phase == "break" and not M.mod(m, own.wave + 1).loud then
    local mod = M.mod(m, own.wave + 1)
    mod.loud, mod.factor = true, (mod.factor or 1) * own.loud
  end
  for id, last in pairs(own.fx) do
    local def = OFFERS[id]
    -- A wave that is over counts as over: what lasts for a block ends in the break after its last wave.
    local over = own.wave > last or own.wave == last and own.phase == "break"
    if over then own.fx[id] = nil end
    if def then
      local fn = over and def.over or not over and def.tick
      local ok, err = true, nil
      if fn then ok, err = pcall(fn, m, dt) end
      if not ok then
        W.log("error: the offer %s failed and is left out: %s", id, tostring(err))
        own.fx[id] = nil
      end
    end
  end
end
W.on("battle_start", function() passage = nil end, OWNER)
W.on("ready", function()
  QM.Camera.on_map(function(x0, y0, x1, y1)
    local m = M.run()
    local t = m and m.own.tunnel
    if t and t.doors then D.passage().ground(t, x0, y0, x1, y1) end
  end, OWNER)
end, OWNER)
return D
end
