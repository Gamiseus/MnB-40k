-- The people: who there is, who is wounded, missing or dead, what happened to them and what that made of them.
--
-- A person is { id, unit, name, rank = 1 to 4, xp, battles, kills, downs, state, back = turn, traits = {}, from = place,
-- friend = id, group, led = the unit whose place he took in a battle, at = site, vehicle, character, n, mourns = { name, turn } }. state is "fit", "wounded" or "away" (both until the turn in
-- `back`), "hiding" (at `site`, until `gone`) or "prisoner" (at `held`, until `gone`). The dead stand in c.dead.
-- A brood of an army that counts in broods is one person with n bodies.
local W = MnB40k

local WOUND = { 1, 2 }                     -- battles that somebody who went down misses, at least and at most
local CHARACTER_WOUND = 2                  -- the same for a story character
local PROMOTED = { 0, 3, 8, 15 }           -- experience for each rank. A battle is worth 1, and every KILLS kills one more
local KILLS = 6
local HIDES = 3                            -- turns you have to find the missing
local MOVED = 12                           -- turns before prisoners are taken away for good
local CHARACTER_TIME = 4                   -- a character who is lost in the last turns of an act can still be freed in the next
local WARN = 3                             -- the map warns so many turns ahead
local FRIENDS = 8                          -- battles together that make two people old friends
-- What of a person goes into a battle: hates = an army's id; friend, pair = ids; gift: C.gift(id); burns = "afraid" or "angry" near
-- fire; brave: never runs; deaf; faith = how much stronger a Priest is; fault = "slow", "loud", "thin" or "jams" (a vehicle's);
-- reach = times his synapse; wild: doesn't always obey; better, worse = what a brood is more and less of
local SHEET = { "name", "rank", "battles", "traits", "kit", "from", "hates", "friend", "pair", "gift", "burns", "brave", "deaf", "faith", "fault", "reach", "wild", "better", "worse", "character", "plays", "kustom" }
local GROUPS = 12                          -- that a force can have
local NODES = 4                            -- of them go before all others when somebody else picks the force
local WALL = 1500                          -- names on the wall: the newest, and every story character
local GRUDGE = 3                           -- battles together before a death makes somebody hate the army that did it
local STEADY, LUCKY, NIGHTS, CRATES, UNSEEN = 10, 3, 3, 8, 3     -- what the traits of these names need
local BASIC = 100                          -- with fewer points of fit people than this you get the free force
local SECTION = 8                          -- how many go into a group with a leader when his unit doesn't say
local LIGHT = 300                          -- the health of the heaviest light walker
local GRIEF = 6                            -- turns an old friend's death weighs on somebody
local PACE = { pushed = 0, ["very slow"] = 1, slow = 2, steady = 3, fast = 4, ["very fast"] = 5, flies = 6 }
local HATES = "hates_orks"                 -- the trait of the design. Whom he hates stands in person.hates

return function(C)
  local UNITS, VEHICLES, CHARACTERS = W.data("units"), W.data("vehicles"), W.data("characters")
  local GRADES = W.data("grades")

  --- Units that shoot over everything: whoever has no artillery has none of them either.
  C.ARTILLERY = { basilisk = true, mortar_crew = true, master_of_ordnance = true, biovore = true }
  --- The numbers of a unit, a vehicle or a story character.
  function C.unit(id) return UNITS[id] or VEHICLES[id] or CHARACTERS[id] end
  local function broods(c, unit) return C.own(c).broods and UNITS[unit] and UNITS[unit].follows end
  --- "Corporal", by the names of his army.
  function C.rank_name(c, p)
    local grades = GRADES[c.sides.you.army]
    return grades and grades.ranks[p.rank].name or tostring(p.rank)
  end

  function C.person(c, id)
    for i = 1, #c.people do if c.people[i].id == id then return c.people[i], i end end
  end
  --- The person who plays a character's part, whoever that is by now.
  function C.part(c, character)
    for _, p in ipairs(c.people) do if p.character == character or p.plays == character then return p end end
  end
  --- Everybody a test says yes to.
  function C.those(c, test)
    local out = {}
    for _, p in ipairs(c.people) do if test(p) then out[#out + 1] = p end end
    return out
  end
  function C.is_fit(c, p) return p.state == "fit" and not p.at end
  --- Who can be brought to a battle. Wounded characters can, at a risk: C.risks.
  function C.can_come(c, p) return not p.at and (p.state == "fit" or (p.character and p.state == "wounded" and not p.growing)) end
  function C.risks(p) return p.character ~= nil and p.state == "wounded" end

  --- A unit's id, or what your army has for a part: "line", "leader" and so on, and "tank", "wreck", "machine", "monster".
  --- side "axis": what the swarm among your enemies has, or else the first of them.
  function C.unit_id(c, unit, side)
    local army = c.sides.you.army
    if side == "axis" then
      army = c.sides.one.army
      for _, enemy in ipairs(C.enemies(c)) do if C.side(c, enemy).eats then army = c.sides[enemy].army end end
    end
    local units = C.rules(army).units
    unit = units and units[unit] or unit
    return W.armies[army].roles[unit] or unit
  end

  -- Whether a unit is one of those that a force of this army shouldn't be without: officers, a Nob, a node.
  local function leads(c, unit)
    for _, want in ipairs(W.armies[c.sides.you.army].muster.wants or {}) do if C.has(want.units, unit) then return true end end
    return C.unit(unit).node == true
  end
  local function rating(c, p) return (leads(c, p.unit) and 1000 or 0) + p.rank * 100 + (C.unit(p.unit).cost or 60) + p.battles end

  -- Joining. ------------------------------------------------------------------------------------------------------------
  local function name(c, unit)
    local names = W.armies[c.sides.you.army].names or {}
    if not VEHICLES[unit] and names.first and #names.first > 0 then
      local first = C.pick(c, "names", names.first)
      return names.last and #names.last > 0 and first .. " " .. C.pick(c, "names", names.last) or first
    end
    c.numbers = c.numbers or {}
    c.numbers[unit] = (c.numbers[unit] or 0) + 1
    return C.unit(unit).name .. " " .. c.numbers[unit]
  end
  local function add(c, p)
    p.id = c.next_id
    c.next_id = c.next_id + 1
    p.rank, p.xp, p.battles, p.kills, p.downs = p.rank or 1, p.xp or PROMOTED[p.rank or 1], 0, 0, 0
    p.state, p.traits, p.joined = "fit", p.traits or {}, c.turn
    c.people[#c.people + 1] = p
    return p
  end
  --- n more of a unit join. opts: rank, from (a place: he is Local there), trait, damaged (a vehicle that has to be repaired), name
  function C.join(c, unit, n, opts)
    opts = opts or {}
    unit = C.unit_id(c, unit)
    if not C.unit(unit) or n < 1 then return {} end
    if opts.damaged then c.wreck_joined = c.turn end
    local out = {}
    if broods(c, unit) then
      while n > 0 do
        local size = math.min(n, C.own(c).broods)
        out[#out + 1] = add(c, { unit = unit, name = name(c, unit), n = size, rank = opts.rank })
        n = n - size
      end
    else
      for i = 1, n do
        local p = add(c, { unit = unit, name = opts.name or name(c, unit), rank = opts.rank, vehicle = VEHICLES[unit] and true or nil, group = c.group })
        if opts.from then p.from, p.traits[1] = opts.from, "local" end
        if opts.trait then p.traits[#p.traits + 1] = opts.trait end
        if opts.damaged then p.state, p.back = "wounded", c.turn + 3 end
        if p.vehicle then p.group = nil
        elseif i % 2 == 0 then
          local other = out[#out]
          p.friend, other.friend, p.together, other.together = other.id, p.id, 0, 0
        end
        if i % SECTION == 0 then c.group = c.group + 1 end
        out[#out + 1] = p
      end
      c.group = c.group + 1
    end
    return out
  end
  --- A story character joins.
  function C.character(c, id)
    if C.part(c, id) or c.flags["lost_" .. id] then return end
    local p = add(c, { unit = id, name = CHARACTERS[id].name, rank = 4, character = id })
    if not c.leader and not CHARACTERS[id].follows then c.leader = p.id end
    C.say(c, "{name} is with you.", { name = p.name }, true)
    return p
  end
  function C.start_people(c)
    for _, u in ipairs(C.own(c).force or {}) do C.join(c, u[1], u[2], { rank = u.rank }) end
    if #c.people == 0 then C.join(c, "line", 24) end
    if #c.people < 30 and not C.own(c).broods then C.join(c, "leader", 2) end
    if c.mode == "custom" then
      local best
      for _, p in ipairs(c.people) do
        if not p.vehicle and not p.n and (not best or rating(c, p) > rating(c, best)) then best = p end
      end
      c.leader = best and best.id
    end
  end
  -- The most experienced of the best who has no part in the story yet.
  local function best_of(c)
    local best, high
    for _, q in ipairs(c.people) do
      if not q.vehicle and not q.n and not q.character and not q.plays then
        local n = rating(c, q)
        if not high or n > high then best, high = q, n end
      end
    end
    return best
  end
  --- The one who leads you. When he is gone, somebody takes over.
  function C.leader(c)
    local p = C.person(c, c.leader)
    if p then return p end
    local best = best_of(c)
    if best then
      c.leader = best.id
      C.say(c, "{name} leads you now.", { name = best.name })
    end
    return best
  end

  -- Forces. -------------------------------------------------------------------------------------------------------------
  --- What bringing somebody costs in points. Fuel, docks and shortages change it for vehicles.
  function C.points(c, p, tally)
    local cost = (C.unit(p.unit).cost or 45) * (p.n or 1)
    if p.vehicle then cost = cost * (tally or C.tally(c)).vehicles end
    return cost
  end
  local function sum(c, list)
    local n, t = 0, C.tally(c)
    for _, p in ipairs(list) do n = n + C.points(c, p, t) end
    return n
  end
  --- What a battle has to know about the people in it, by their ids: { name, rank, traits, kit, low, ... }, plain data.
  function C.sheets(c, entries)
    local out = {}
    for _, e in ipairs(entries) do
      for _, id in ipairs(e.roster or {}) do
        local p = C.person(c, id)
        if p then
          local sheet = { low = ((p.low or 0) > c.turn or (p.grief or 0) > c.turn) or nil, wounded = C.risks(p) or nil, boss = p.id == c.leader or nil }
          for _, key in ipairs(SHEET) do sheet[key] = C.copy(p[key]) end
          out[id] = sheet
        end
      end
    end
    return out
  end
  -- Troops that cost nothing, for somebody who has hardly anybody left: they fight once and aren't in the roster.
  local function basic(c, points, people)
    local own, army, nr = C.own(c).basic or { { "line", 10 } }, W.armies[c.sides.you.army], 0
    while points > 0 do
      for _, b in ipairs(own) do
        local unit = army.roles[b[1]] or b[1]
        local whole = C.own(c).broods and C.unit(unit).follows
        for _ = 1, whole and 1 or b[2] do
          nr = nr + 1
          people[#people + 1] = { id = "free" .. nr, unit = unit, name = C.unit(unit).name, state = "fit", n = whole and b[2] or nil, note = "Sent to help you out this once" }
        end
        points = points - (C.unit(unit).cost or 10) * b[2]
      end
    end
  end
  --- How somebody is, in a few words.
  function C.state_text(c, p)
    if p.at then return "Holds " .. C.site_name(p.at) end
    if p.state == "fit" then return "Fit" end
    if p.state == "prisoner" then return "Prisoner at " .. C.site_name(p.held) end
    if p.state == "hiding" then return "Missing near " .. C.site_name(p.site) end
    local left = p.back - c.turn
    local word = p.state == "away" and "Away" or p.growing and "Growing again" or p.vehicle and "In repair" or "Wounded"
    return left == 1 and word .. " for one more turn" or ("%s for %d more turns"):format(word, left)
  end
  --- The points you can bring to an offer, before its conditions change them.
  function C.muster_points(c, offer)
    local points, share = offer.points, 1
    for _, m in ipairs(offer.mods or {}) do
      if m.side == "allied" and m.id == "points" then points = points + m.n
      elseif m.side == "allied" and m.id == "army_share" then share = share * m.n end
    end
    return C.round(points * share)
  end
  --- What a force for an offer can be made of: points (of the battle, with what has been added), size (the same after its
  --- conditions), and limits for W.muster and the muster page, with everybody you have by name.
  function C.muster(c, offer)
    local tally, vehicles = C.tally(c), {}
    local points, price = C.muster_points(c, offer), tally.vehicles
    -- Only this dock can take tanks, and only to other worlds.
    if offer.place ~= "vesper_ix" and C.holds(c, "berth_nineteen") and C.gives(c, "berth_nineteen") then price = price * (C.site("berth_nineteen").gives.vehicles_away) end
    local limits = { people = {}, prices = {}, without = {}, vehicles = 0 }
    for id, v in pairs(VEHICLES) do if v.army == c.sides.you.army then vehicles[id] = v end end
    for _, m in ipairs(offer.mods or {}) do
      if m.side == "allied" then
        if m.id == "vehicle" then limits.vehicles = limits.vehicles + m.n
        elseif m.id == "vehicle_price" then price = price * m.n
        elseif m.id == "no_artillery" then for id in pairs(C.ARTILLERY) do limits.without[id] = true end
        elseif m.id == "no_vehicles" or m.id == "no_tanks" then
          for id, v in pairs(vehicles) do if m.id == "no_vehicles" or v.hp > LIGHT then limits.without[id] = true end end
        end
      end
    end
    for id, v in pairs(vehicles) do if v.cost then limits.prices[id] = C.round(v.cost * price) end end
    local there = {}
    for _, p in ipairs(c.people) do
      local comes = C.can_come(c, p)
      if comes then there[p.unit] = (there[p.unit] or 0) + (p.n or 1) end
      limits.people[#limits.people + 1] = {
        id = p.id, unit = p.unit, name = p.name, rank = C.rank_name(c, p), n = p.n, state = comes and "fit" or p.state == "fit" and "away" or p.state,
        note = C.risks(p) and "Still wounded. If he goes down, he dies." or not comes and C.state_text(c, p) or nil,
      }
    end
    -- There is room for twelve groups, so the largest broods come first.
    if C.own(c).broods then
      local nr = {}
      for i, p in ipairs(limits.people) do nr[p] = i end
      table.sort(limits.people, function(p, q) if (p.n or 1) ~= (q.n or 1) then return (p.n or 1) > (q.n or 1) end return nr[p] < nr[q] end)
    end
    -- What there are too few of for a group doesn't count, nor a section that nobody can lead.
    local worth = 0
    for unit, n in pairs(there) do
      local rule = W.muster.rule(unit)
      local led = rule.leader ~= "must"
      for _, id in ipairs(rule.leaders or {}) do led = led or there[id] ~= nil end
      if led and not limits.without[unit] and W.muster.stands(unit, c.sides.you.origin, points) and (C.own(c).broods or n >= W.muster.size(unit, c.sides.you.origin)) then
        worth = worth + (limits.prices[unit] or C.unit(unit).cost or 45) * n
      end
    end
    if worth < math.min(BASIC, points / 2) then basic(c, math.min(BASIC * 2, points), limits.people) end
    local ids, size = {}, points
    for i, e in ipairs(offer.conditions) do ids[i] = e.id end
    if W.conditions then for id, n in pairs(W.conditions.prices(ids)) do limits.prices[id] = n end end
    if W.conditions then size = W.conditions.points({ size = points, conditions = ids, sides = { allied = { points = points } } }, "allied") end
    return { points = points, size = size, limits = limits }
  end
  --- A force somebody else would pick for you for an offer: its entries, with who is in them.
  function C.force(c, offer)
    local m, army, origin = C.muster(c, offer), c.sides.you.army, c.sides.you.origin
    local M, limits = W.muster, m.limits
    limits.available = {}
    for _, p in ipairs(limits.people) do if p.state == "fit" then limits.available[p.unit] = (limits.available[p.unit] or 0) + (p.n or 1) end end
    local entries, taken, nr, list = {}, {}, {}, {}
    local boss = c.leader and C.person(c, c.leader)
    if boss and C.is_fit(c, boss) then
      entries[1] = { unit = boss.unit, n = 1, roster = { boss.id } }
      if M.check(entries, army, origin, m.size, nil, limits)[1] then entries[1] = nil else
        limits.available[boss.unit], taken[boss.id] = limits.available[boss.unit] - 1, true
      end
    end
    if not C.own(c).broods then
      local free = {}
      for _, p in ipairs(limits.people) do if not taken[p.id] then free[#free + 1] = p end end
      local rest = M.suggest(army, origin, m.size - M.points(entries, origin, limits.prices), limits)
      M.assign(rest, free)
      for _, e in ipairs(rest) do entries[#entries + 1] = #entries < GROUPS and e or nil end
      for _, e in ipairs(entries) do for _, id in pairs(e.roster) do taken[id] = true end end
    end
    if boss and taken[boss.id] then limits.available[boss.unit] = limits.available[boss.unit] + 1 end
    -- Then whoever can go as he is, a whole brood or somebody by himself: a few that lead first, then one of each kind in turn.
    local nodes = 0
    for i, p in ipairs(limits.people) do
      if p.state == "fit" and not taken[p.id] and (p.n or M.size(p.unit, origin) == 1) then
        nr[p.unit] = (nr[p.unit] or 0) + 1
        local first = C.unit(p.unit).node and nodes < NODES
        if first then nodes = nodes + 1 end
        list[#list + 1] = { p = p, at = first and 0 or nr[p.unit], i = i }
      end
    end
    table.sort(list, function(a, b)
      if a.at ~= b.at then return a.at < b.at end
      return a.i < b.i
    end)
    local left = m.size - M.points(entries, origin, limits.prices)
    for _, one in ipairs(list) do
      local e = { unit = one.p.unit, n = one.p.n or 1, roster = { one.p.id } }
      local guns, cost = M.weapons(e), M.price(e, origin, nil, limits.prices)
      if cost <= left then
        e.weapon = guns and guns[1]
        entries[#entries + 1] = e
        if M.check(entries, army, origin, m.size, nil, limits)[1] then entries[#entries] = nil else left = left - cost end
      end
    end
    -- With all the groups he can have and points left over, the dearest of the others take the place of the cheapest.
    local function price(e) return M.price(e, origin, nil, limits.prices) end
    local others = {}
    for _, one in ipairs(list) do
      local e = { unit = one.p.unit, n = one.p.n or 1, roster = { one.p.id } }
      local there = false
      for _, o in ipairs(entries) do there = there or o.roster and o.roster[1] == one.p.id end
      if not there then others[#others + 1] = { e = e, cost = price(e), i = one.i } end
    end
    table.sort(others, function(a, b) if a.cost ~= b.cost then return a.cost > b.cost end return a.i < b.i end)
    for _, o in ipairs(#entries == GROUPS and others or {}) do
      local at, least, leads = nil, nil, 0
      for _, e in ipairs(entries) do if C.unit(e.unit).node then leads = leads + 1 end end
      for i, e in ipairs(entries) do
        local cost = price(e)
        if (leads > NODES or not C.unit(e.unit).node) and #(e.roster or {}) == 1 and e.roster[1] ~= c.leader and (not least or cost < least) then at, least = i, cost end
      end
      if at and o.cost > least and o.cost - least <= left then
        local was, guns = entries[at], M.weapons(o.e)
        o.e.weapon, entries[at] = guns and guns[1], o.e
        if M.check(entries, army, origin, m.size, nil, limits)[1] then entries[at] = was else left = left - o.cost + least end
      end
    end
    if entries[1] and C.own(c).broods then return entries end
    -- What points are left go to whoever can still make a group, the kinds there are most of first.
    local units = C.sorted(limits.available)
    table.sort(units, function(a, b) if limits.available[a] ~= limits.available[b] then return limits.available[a] > limits.available[b] end return a < b end)
    for _, unit in ipairs(units) do
      local rule, boss = M.rule(unit), nil
      for _, id in ipairs(rule.leader == "must" and rule.leaders or {}) do if (limits.available[id] or 0) > 0 then boss = id end end
      local n = math.min(limits.available[unit], (select(2, M.size(unit, origin))))
      while n > 0 do
        entries[#entries + 1] = { unit = unit, n = n, leader = boss }
        if M.check(entries, army, origin, m.size, nil, limits)[1] then entries[#entries], n = nil, n - 1 end
      end
    end
    M.assign(entries, limits.people)
    return entries
  end
  --- What you could bring at most, in points.
  function C.fit_points(c) return sum(c, C.those(c, function(p) return C.is_fit(c, p) end)) end

  --- Leaves people behind to hold a site. They fight there and can't come to your next battle until C.recall.
  function C.leave(c, site, ids)
    if not C.holds(c, site) then return false end
    for _, id in ipairs(ids) do
      local p = C.person(c, id)
      if p and C.is_fit(c, p) and not p.character then p.at = site end
    end
    return true
  end
  function C.recall(c, site)
    for _, p in ipairs(c.people) do if p.at == site then p.at = nil end end
  end
  function C.guard_points(c, site)
    local n = 0
    for _, p in ipairs(c.people) do if p.at == site then n = n + (C.unit(p.unit).cost or 45) * (p.n or 1) end end
    return n
  end

  -- Wounds, the missing and the dead. -----------------------------------------------------------------------------------
  local function drop(c, p)
    local _, i = C.person(c, p.id)
    if i then table.remove(c.people, i) end
  end
  --- Somebody leaves you alive.
  function C.part_with(c, p)
    drop(c, p)
    C.leader(c)
  end
  --- Somebody is dead for good. by: what killed him, in words, or an army.
  function C.kill(c, p, how, site, army)
    drop(c, p)
    C.ring_of_teeth(c, p)
    c.count.lost = c.count.lost + (p.n or 1)
    if p.vehicle then c.count.vehicles_lost = c.count.vehicles_lost + 1 end
    c.dead[#c.dead + 1] = {
      name = p.name, unit = p.unit, rank = p.rank, battles = p.battles, kills = p.kills, turn = c.turn, site = site, how = how,
      n = p.n, character = p.character, vehicle = p.vehicle, traits = p.traits[1] and p.traits or nil,
    }
    if #c.dead > WALL then
      for i, d in ipairs(c.dead) do if not d.character then table.remove(c.dead, i) break end end
    end
    local heir
    if p.character then
      c.flags["lost_" .. p.character] = true
      local next_one = best_of(c)
      heir = next_one
      if next_one then next_one.plays = p.character end
      C.say(c, next_one and "{name} {how}. {other} takes over." or "{name} {how}.", { name = p.name, how = how, other = next_one and next_one.name })
    end
    local friend = p.friend and C.person(c, p.friend)
    if friend then
      friend.mourns = { name = p.name, turn = c.turn }
      if (friend.together or 0) >= FRIENDS then friend.grief = c.turn + GRIEF end
      if army and not friend.hates and (friend.together or 0) >= GRUDGE and C.own(c).traits ~= false then
        friend.hates = army
        C.trait(c, friend, HATES)
      end
      friend.friend, friend.together = nil, nil
    end
    if p.id == c.leader then
      c.leader = heir and heir.id
      C.leader(c)
    end
  end
  --- "Steady", or "Hates Tyranids": whom he hates is his own affair.
  function C.trait_name(p, id)
    return id == HATES and p.hates and "Hates " .. W.armies[p.hates].name or W.data("campaign").traits[id].name
  end
  --- What he has become. Once each.
  function C.trait(c, p, id)
    if C.has(p.traits, id) or p.n or p.vehicle or C.own(c).traits == false then return false end
    p.traits[#p.traits + 1] = id
    if p.battles > 0 then
      c.marked = c.marked or {}
      c.marked[#c.marked + 1] = p.name .. " (" .. C.trait_name(p, id) .. ")"
    end
    return true
  end
  function C.lose_trait(p, id)
    local i = C.has(p.traits, id)
    if i then table.remove(p.traits, i) end
  end
  --- He misses so many battles from now on, or stays away for as long.
  function C.wound(c, p, n, state)
    if not p then return end
    p.state, p.back = state or "wounded", c.turn + 1 + math.max(1, n)
  end
  local function healthy(p) p.state, p.back, p.growing, p.low = "fit", nil, nil, p.low_act and p.low or nil end
  --- Everybody's wounds are n turns nearer to healed.
  function C.heal(c, n)
    for _, p in ipairs(c.people) do
      if p.state == "wounded" and not p.vehicle and p.back then p.back = p.back - n end
    end
  end
  --- The leader, or the character named, is out for n battles.
  function C.lay_up(c, who, n)
    local p = who and C.part(c, who) or C.leader(c)
    if p then C.wound(c, p, n) end
  end

  local function prison(c, side)
    local rule = C.side(c, side).captures
    if not rule then return nil end
    if c.places[rule.at and C.place_of(rule.at)] and C.owner(c, rule.at) ~= "you" then return rule.at, rule end
    local best
    for _, id in ipairs(C.held(c, side)) do
      if C.tagged(id, "prison") then return id, rule end
      if not best and C.is_open(c, C.place_of(id)) then best = id end
    end
    return best, rule
  end
  local function left_of_act(c) return (C.act_length(c) or 99) - c.act_turn end
  --- He was left lying on the field of a lost battle. What becomes of him depends on who won it.
  function C.left_behind(c, p, side, site)
    local own, army = C.own(c), side and c.sides[side].army
    p.left_at = site
    if own.lost_for_good and not p.character then
      C.kill(c, p, "was left behind", site, army)
      return
    end
    local at, rule = nil, nil
    if side then at, rule = prison(c, side) end
    if not rule or not at then
      p.act = c.act + (left_of_act(c) < CHARACTER_TIME and 1 or 0)
      p.state, p.site, p.gone = "hiding", site, p.character and 9999 or c.turn + HIDES
      p.with = side
      return
    end
    local late = rule.late and c.act >= rule.late.act and c.places[rule.late.place]
    if not p.character and (late or C.roll(c, "people") >= rule.share) then
      C.kill(c, p, late and rule.late.text or rule.text, site, army)
      return late and "taken"
    end
    p.act = c.act + (left_of_act(c) < CHARACTER_TIME and 1 or 0)
    p.state, p.with = "prisoner", side
    p.held = late and C.pick(c, "people", rule.late.sites) or at
    p.gone = p.character and 9999 or c.turn + MOVED
  end
  --- Somebody who was missing is with you again.
  function C.found(c, p)
    p.state, p.held, p.site, p.gone, p.with = "fit", nil, nil, nil, nil
    if not C.holds(c, "the_cage_line") then C.wound(c, p, 1) end
    if not C.has(p.traits, "shaky") and not p.n and C.own(c).traits ~= false then p.traits[#p.traits + 1] = "shaky" end
  end
  --- One line about people who are back.
  function C.tell_found(c, list)
    if #list == 0 then return end
    for i, p in ipairs(list) do if p.character then table.insert(list, 1, table.remove(list, i)) break end end
    C.say(c, #list == 1 and "{name} is back with you." or #list == 2 and "{name} and {other} are back with you." or "{name} and {n} others are back with you.", { name = list[1].name, other = list[2] and list[2].name, n = #list - 1 })
  end
  --- A site where people of yours are held or hiding has a new owner. Whoever takes no prisoners finds the doors open.
  function C.cells_change_hands(c, site, side)
    local back, ran = {}, 0
    for _, p in ipairs(c.people) do
      if (p.held or p.site) == site and (p.state == "prisoner" or p.state == "hiding") then
        if side == "you" then back[#back + 1] = p
        elseif p.state == "prisoner" then
          p.with = side or p.with
          if not side or not C.side(c, side).captures then
            p.state, p.site, p.held, p.gone, ran = "hiding", site, nil, p.character and 9999 or c.turn + 1 + HIDES, ran + 1
          end
        end
      end
    end
    for _, p in ipairs(back) do C.found(c, p) end
    C.tell_found(c, back)
    if ran > 0 then C.say(c, "{enemy} have overrun {site}. The prisoners there got out and are hiding.", { enemy = side and C.called(c, side) or "others", site = C.site_name(site) }) end
  end
  --- All the missing at once: "back" or "lost".
  function C.settle_missing(c, what)
    local back = {}
    for _, p in ipairs(C.those(c, function(q) return q.state == "prisoner" or (q.state == "hiding" and what == "back") end)) do
      if what == "back" then
        C.found(c, p)
        back[#back + 1] = p
      elseif not p.character then C.kill(c, p, "was taken away and never seen again", p.held, p.with and c.sides[p.with].army) end
    end
    C.tell_found(c, back)
  end
  --- The missing by where they are: { site, side, state, gone, people }, in the order they went missing.
  function C.missing(c)
    local out, by = {}, {}
    for _, p in ipairs(c.people) do
      local site = p.state == "prisoner" and p.held or p.state == "hiding" and p.site
      if site then
        local group = by[p.state .. site]
        if not group then
          group = { site = site, side = p.with, state = p.state, gone = p.gone, people = {} }
          by[p.state .. site], out[#out + 1] = group, group
        end
        group.people[#group.people + 1] = p.id
        group.gone = math.min(group.gone, p.gone)
        group.character = group.character or p.character
      end
    end
    return out
  end

  -- A site was attacked without you. won: the attacker has it. left: the share of the defence that is still standing.
  function C.guards_after(c, site, won, left, side)
    local there = C.those(c, function(p) return p.at == site end)
    for _, p in ipairs(there) do
      p.battles, p.xp = p.battles + 1, p.xp + 1
      local survives = C.roll(c, "people") < (won and left * 0.6 or left)
      if p.n then
        local stand = math.floor(p.n * left)
        if stand > 0 then p.n, c.count.lost = stand, c.count.lost + p.n - stand
        else C.kill(c, p, "died holding a site", site, c.sides[side].army) end
      elseif not survives then
        if C.roll(c, "people") < 0.5 then C.kill(c, p, "died holding a site without you", site, c.sides[side].army)
        elseif won then
          p.at = nil
          C.left_behind(c, p, side, site)
        else
          p.at, p.downs = nil, p.downs + 1
          C.wound(c, p, C.roll(c, "people", WOUND[2]))
        end
      end
      if won and p.state == "fit" then p.at = nil end
    end
  end
  --- What losing a site does to the ones who come from there.
  function C.lost_to(c, site, side)
    local place = C.place_of(site)
    if C.side(c, side).eats and (C.tagged(site, "people") or C.tagged(site, "food") or C.tagged(site, "bodies")) then
      C.add(c, "the_swarms_food", 0.25, "What was left at " .. C.site_name(site))
    end
    if C.majority(c, place) == side then
      for _, p in ipairs(c.people) do if p.from == place then p.low = c.turn + 3 end end
    end
  end
  function C.site_lost(c, site)
    for _, p in ipairs(c.people) do if p.at == site then p.at = nil end end
    c.count.sites_lost, c.site_lost = (c.count.sites_lost or 0) + 1, c.turn
    c.last_site = site
  end

  -- After a battle. -----------------------------------------------------------------------------------------------------
  local function promote(c, p)
    while p.rank < 4 and p.xp >= PROMOTED[p.rank + 1] do
      p.rank = p.rank + 1
      C.family_sword(c, p)
      if not p.n and not p.vehicle then
        c.promoted = c.promoted or {}
        c.promoted[#c.promoted + 1] = p.id
      end
    end
  end
  --- One line about everybody who has been promoted since the last time, and one about the new traits.
  function C.tell_promotions(c)
    local traits = c.marked
    c.marked = nil
    if traits then
      local more = #traits - 3
      C.say(c, (#traits == 1 and "A new trait: " or "New traits: ") .. table.concat(traits, ", ", 1, math.min(3, #traits)) .. (more > 0 and (", and %d more."):format(more) or "."), nil, true)
    end
    local list = c.promoted or {}
    c.promoted = nil
    local p = list[1] and C.person(c, list[#list])
    if not p then return end
    if #list == 1 then C.say(c, "{name} has been promoted to {rank}.", { name = p.name, rank = C.rank_name(c, p) }, true)
    else C.say(c, "{n} of your people were promoted. {name} is {rank} now.", { n = #list, name = p.name, rank = C.rank_name(c, p) }, true) end
  end
  function C.learn(c, p, xp)
    if (p.sulks or 0) > 0 or p.character then return end
    p.xp = p.xp + xp
    promote(c, p)
  end
  function C.promote_newest(c, n)
    for i = #c.people, 1, -1 do
      local p = c.people[i]
      if n > 0 and p.rank < 4 and not p.vehicle and not p.character then
        p.xp, n = math.max(p.xp, PROMOTED[p.rank + 1]), n - 1
        promote(c, p)
      end
    end
    C.tell_promotions(c)
  end
  --- Another mob joins, in an army that has them.
  function C.new_mob(c, why)
    local mob = C.own(c).gets.mob
    if not mob then return end
    C.join(c, mob[1], mob[2])
    C.add(c, "mobs", 1, why)
    c.mob_joined = c.turn
  end
  --- n of the line are away for so many battles.
  function C.send_away(c, n, battles)
    for _, p in ipairs(C.those(c, function(q) return C.is_fit(c, q) and not q.character and not q.vehicle and q.id ~= c.leader end)) do
      if n > 0 then
        C.wound(c, p, battles, "away")
        n = n - (p.n or 1)
      end
    end
  end
  --- Your fastest vehicle is gone.
  function C.lose_vehicle(c, site)
    local best
    for _, p in ipairs(c.people) do
      if p.vehicle and (not best or PACE[C.unit(p.unit).pace] > PACE[C.unit(best.unit).pace]) then best = p end
    end
    if best then C.kill(c, best, "didn't come back", site) end
  end
  --- People of the line who leave or die where you don't see it.
  function C.desert(c, n, why)
    local line = C.those(c, function(p) return p.state == "fit" and not p.character and not p.vehicle and p.id ~= c.leader end)
    table.sort(line, function(a, b)
      if a.xp ~= b.xp then return a.xp < b.xp end
      return a.id < b.id
    end)
    for _, p in ipairs(line) do
      if n <= 0 then return end
      if p.n and p.n > n then
        p.n, c.count.lost, n = p.n - n, c.count.lost + n, 0
      else
        n = n - (p.n or 1)
        C.kill(c, p, why and "was lost: " .. why or "was lost", nil)
      end
    end
  end

  -- A character went down. Nothing kills one at a blow: he is out, and dead only when he came along wounded.
  local function character_down(c, p, body, won, side, site)
    p.downs = p.downs + 1
    local story = C.told(c)
    if story and story.safe and story.safe[p.character] then return end
    if p.risked then
      if C.own(c).regrows then
        p.rank, p.xp, p.growing = 1, 0, true
        C.wound(c, p, C.own(c).regrows.battles)
        c.owes = (c.owes or 0) + C.own(c).regrows.cost
        C.say(c, "{name} is dead, and the swarm has begun to grow it again.", { name = p.name })
      else C.kill(c, p, "went into battle with an open wound and died", site, body.by) end
    elseif won or body.outcome == "withdraw" or body.walks then C.wound(c, p, CHARACTER_WOUND)
    elseif C.own(c).regrows then
      p.rank, p.xp, p.growing = 1, 0, true
      C.wound(c, p, C.own(c).regrows.battles)
      c.owes = (c.owes or 0) + C.own(c).regrows.cost
      C.say(c, "{name} was left on the field. The swarm has begun to grow it again.", { name = p.name })
    else
      C.left_behind(c, p, side, site)
      local where = p.state == "prisoner" and "{name} was taken prisoner and is held at {site}." or "{name} was left behind and is hiding near {site}."
      C.say(c, where, { name = p.name, site = C.site_name(p.held or p.site or site) })
    end
  end

  local function traits_after(c, p, marks, offer)
    if p.n or p.vehicle then return end
    local function count(key, by) p[key] = (p[key] or 0) + (by or 0) return p[key] end
    if p.battles >= STEADY then C.trait(c, p, "steady") end
    if p.downs >= LUCKY then C.trait(c, p, "lucky") end
    if marks.run_over then C.trait(c, p, "tank_shy") end
    if count("nights", C.is_dark(offer) and 1 or 0) >= NIGHTS then C.trait(c, p, "night_eyes") end
    if count("crates", marks.crates) >= CRATES then C.trait(c, p, "hoarder") end
    if count("unseen", marks.unseen) >= UNSEEN then C.trait(c, p, "quiet_one") end
    if marks.leader then C.trait(c, p, "marked") end
    if (marks.leader or marks.raised) and C.has(p.traits, "shaky") then C.lose_trait(p, "shaky") end
    if marks.burnt and C.trait(c, p, "burnt") then p.burns = C.chance(c, "people", 0.5) and "afraid" or "angry" end
  end

  --- Makes somebody who took over from a dead leader one himself, for good.
  function C.raise(c, id)
    local p = C.person(c, id)
    if not p or not p.led or p.state ~= "fit" then return false end
    p.unit, p.was, p.led = p.led, p.unit, nil
    C.say(c, "{name} leads a section now, as a {unit}.", { name = p.name, unit = C.unit(p.unit).name })
    return true
  end
  --- What the battle did to everybody who was in it.
  function C.people_after(c, offer, result, won)
    local side, site, tally = offer.against, offer.site, C.tally(c)
    if c.beer then tally.heal = tally.heal + 1 end
    if c.sick_act == c.act then tally.heal = tally.heal - 1 end
    local ids = {}
    for i, e in ipairs(offer.conditions or {}) do ids[i] = e.id end
    local lessons = W.conditions and W.conditions.lessons(ids) or 1
    local fought, bodies, order = {}, {}, {}
    for _, body in ipairs(result.people or {}) do
      if body.roster then
        local seen = bodies[body.roster]
        if not seen then
          seen = { dead = 0, down = 0, kills = 0, marks = {} }
          bodies[body.roster], order[#order + 1] = seen, body.roster
        end
        seen.kills = seen.kills + (body.kills or 0)
        if body.state == "dead" then seen.dead, seen.by = seen.dead + 1, body.by
        elseif body.state == "missing" or (body.state == "wounded" and result.outcome == "loss" and not (body.marks and body.marks.up_again)) then seen.left = (seen.left or 0) + 1
        elseif body.state == "wounded" then seen.down = seen.down + 1 end
        for k, v in pairs(body.marks or {}) do seen.marks[k] = v end
      end
    end
    local army, hard = side and c.sides[side].army, c.options.rules.no_wounded
    local lost, wounded, missing, taken, best = 0, 0, 0, 0, nil
    for _, id in ipairs(order) do
      local p, b = C.person(c, id), bodies[id]
      if p then
        p.risked = C.risks(p)
        p.battles, p.kills, c.count.kills = p.battles + 1, p.kills + b.kills, (c.count.kills or 0) + b.kills
        if not best or b.kills > best.kills then best = { name = p.name, kills = b.kills } end
        C.learn(c, p, 1 + math.floor(b.kills * lessons / KILLS))
        if (p.sulks or 0) > 0 then p.sulks = p.sulks - 1 end
        C.kit_after(c, p, b.marks)
        fought[id] = true
        if p.character then
          if b.dead + b.down + (b.left or 0) > 0 then
            character_down(c, p, { by = army, outcome = result.outcome, walks = b.marks.up_again and not b.left }, won, side, site)
            wounded = wounded + 1
          end
        elseif p.n then
          p.n = p.n - b.dead - (b.left or 0)
          lost = lost + b.dead + (b.left or 0)
          if p.n < 1 then
            p.n = b.dead + (b.left or 0)
            C.kill(c, p, b.by or "was wiped out", site, army)
          else
            c.count.lost = c.count.lost + b.dead + (b.left or 0)
            if b.down > 0 then C.wound(c, p, WOUND[1] - tally.heal) wounded = wounded + b.down end
          end
        elseif b.dead > 0 or (hard and (b.down > 0 or b.left) and not p.vehicle) then
          C.kill(c, p, b.by or "was killed in battle", site, army)
          lost = lost + 1
        elseif b.left then
          p.downs = p.downs + 1
          if p.vehicle then C.kill(c, p, "was left behind", site, army) lost = lost + 1
          else
            local how = C.left_behind(c, p, side, site)
            if C.person(c, id) then missing = missing + 1 elseif how == "taken" then taken = taken + 1 else lost = lost + 1 end
          end
        elseif b.down > 0 then
          p.downs = p.downs + 1
          for _, item in ipairs(C.sorted(C.own(c).kit)) do
            if C.own(c).kit[item].downs == p.downs and not p.kit and not p.vehicle then p.kit = item end
          end
          if not p.vehicle and not p.kit then C.eye_lost(c, p) end
          if not p.vehicle then C.wound(c, p, C.roll(c, "people", WOUND[2]) - tally.heal)
          elseif not C.has_built(c, "bigger_workshop") then C.wound(c, p, 2 - tally.repair) end
          wounded = wounded + 1
        end
        p.risked = nil
        if C.person(c, id) and (p.state == "fit" or p.state == "wounded") then
          traits_after(c, p, b.marks, offer)
          if b.marks.led and not p.character and not p.vehicle and p.unit ~= b.marks.led then
            p.led = b.marks.led
            C.say(c, "{name} took over a section when its {unit} fell. You can give him that rank for good, on his own page.", { name = p.name, unit = C.unit(p.led).name }, true)
          end
        end
      end
    end
    -- Friends are made by fighting side by side.
    for _, p in ipairs(c.people) do
      local other = fought[p.id] and p.friend and fought[p.friend] and p.friend > p.id and C.person(c, p.friend)
      if other then
        p.together, other.together = (p.together or 0) + 1, (other.together or 0) + 1
        if p.together == FRIENDS then
          C.trait(c, p, "old_friends")
          C.trait(c, other, "old_friends")
        end
      end
    end
    local down = result.sides and result.sides.axis and result.sides.axis.down or 0
    if won and side and C.own(c).captives and C.side(c, side).talks ~= false then c.captives = math.min(30, (c.captives or 0) + math.floor(down * 0.15)) end
    if C.own(c).lost_for_good and lost > 0 and not won and side and C.side(c, side).talks ~= false then
      C.later(c, { id = "aim", n = 1.1, side = "axis", army = army, text = "They found one of your dead creatures and learned from it." }, { why = "A body left behind", side = side })
    end
    if lost > 0 then c.buried = nil end
    c.beer = nil
    c.count.last_lost, c.count.last_wounded, c.count.last_missing = lost + taken, wounded, missing
    c.count.last_brought = #order
    if best and best.kills >= 5 then c.best = best else c.best = nil end
    C.tell_promotions(c)
    C.say(c, C.losses_text(lost, wounded, missing, taken), nil, lost + wounded + missing + taken == 0)
    C.leader(c)
  end
  function C.losses_text(lost, wounded, missing, taken)
    if lost + wounded + missing + taken == 0 then return "Everybody came back unhurt." end
    local text = ("%d dead, %d wounded"):format(lost, wounded)
    if missing > 0 then text = text .. (", %d missing"):format(missing) end
    return text .. (taken > 0 and (", and %d taken prisoner for good."):format(taken) or ".")
  end

  --- A turn without a fight: the wounded recover sooner, and the tired are rested.
  function C.rested(c)
    C.heal(c, 1)
    -- What somebody has on his mind until the act ends doesn't go away in a day.
    for _, p in ipairs(c.people) do p.low, p.grief = p.low_act and p.low or nil, nil end
  end

  -- An Ork, say, who has got big enough fights the boss for his job. Most losers survive it.
  local function challenge(c)
    local chance, boss = C.own(c).challenge, C.leader(c)
    if not chance or not boss or boss.state ~= "fit" or not C.chance(c, "people", chance) then return end
    local rivals = C.those(c, function(p) return p.id ~= boss.id and p.rank >= 3 and C.is_fit(c, p) and not p.character and not p.vehicle end)
    local other = C.pick(c, "people", rivals)
    if not other then return end
    -- Whoever visits the camp this turn sees it: lua/hub.lua.
    c.duel = { turn = c.turn, boss = boss.id, other = other.id }
    if C.chance(c, "people", 0.35) then
      c.leader, c.old_boss, c.duel.won = other.id, boss.id, true
      C.wound(c, boss, 2)
      C.say(c, "{name} fought {boss} for his job in front of the whole camp and won. {boss} will be back, and you can decide then who leads.", { name = other.name, boss = boss.name })
    else
      C.wound(c, other, 1)
      C.say(c, "{name} fought {boss} for his job in front of the whole camp and lost.", { name = other.name, boss = boss.name })
    end
  end
  --- Puts somebody else in charge, such as an old boss who has come back.
  function C.lead(c, id)
    local p = C.person(c, id)
    if not p or p.vehicle or p.n or p.state ~= "fit" then return false end
    c.leader, c.old_boss = id, nil
    return true
  end

  --- What a turn does to people: wounds heal, the missing run out of time, somebody turns into something else.
  function C.people_turn(c)
    local tally = C.tally(c)
    local beds = C.has_built(c, "more_beds") and 1 or 0
    if tally.has.frees then
      local free = C.those(c, function(q) return q.state == "prisoner" and C.place_of(q.held) == "bridle" end)
      for _, p in ipairs(free) do C.found(c, p) end
      C.tell_found(c, free)
    end
    for _, p in ipairs(C.those(c, function(q) return q.state ~= "fit" end)) do
      if p.state == "wounded" or p.state == "away" then
        if beds > 0 and p.state == "wounded" and not p.vehicle and not p.growing and p.back > c.turn then beds, p.back = beds - 1, c.turn end
        if tally.has.half_wounds and p.state == "wounded" and not p.vehicle and p.back == c.turn + 1 then p.back = c.turn end
        if p.back <= c.turn then healthy(p) end
      elseif p.gone <= c.turn then
        C.kill(c, p, p.state == "hiding" and "was left behind, and nobody found him in time" or "was taken prisoner and moved to where nobody could reach him", p.held or p.site, p.with and c.sides[p.with].army)
      end
    end
    for _, group in ipairs(C.missing(c)) do
      if group.gone - c.turn == WARN and group.state == "prisoner" then
        C.say(c, "The prisoners at {site} will be moved in {n} turns. After that nobody can reach them.", { site = C.site_name(group.site), n = WARN })
      end
    end
    for _, unit in ipairs(C.sorted(C.own(c).turns_into or {})) do
      local to = C.own(c).turns_into[unit]
      for _, p in ipairs(c.people) do
        if p.unit == unit and p.battles >= to[2] and not p.character then
          p.unit, p.was = to[1], unit
          C.say(c, "{name} has changed: it is a {unit} now.", { name = p.name, unit = C.unit(to[1]).name })
        end
      end
    end
    -- Small broods join others of their kind, since a force has room for twelve groups. In larger battles a brood is larger too.
    local small, whole = {}, C.own(c).broods and math.floor(C.own(c).broods * C.grown(c))
    for _, p in ipairs(C.own(c).broods and c.people or {}) do
      if p.n and C.is_fit(c, p) and p.n < whole and not (p.better or p.worse or p.gift or p.wild) then small[#small + 1] = p end
    end
    table.sort(small, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.id < b.id end)
    for i = #small, 2, -1 do
      local p = small[i]
      for k = 1, i - 1 do
        local q = small[k]
        if q.unit == p.unit and q.n + p.n <= whole then
          q.n, q.kills = q.n + p.n, q.kills + p.kills
          for at, one in ipairs(c.people) do if one == p then table.remove(c.people, at) break end end
          break
        end
      end
    end
    challenge(c)
  end
  --- An act is over. Characters who are still in prison or in hiding are lost for good.
  function C.lose_characters(c)
    for _, p in ipairs(C.those(c, function(q) return q.character and (q.state == "prisoner" or q.state == "hiding") and (q.act or 0) <= c.act end)) do
      C.kill(c, p, p.state == "prisoner" and "was never freed" or "was never found", p.held or p.site)
    end
  end
end
