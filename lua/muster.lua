-- Putting a force together: what it costs, what is allowed, and forces that build themselves. No game code in here.
-- What an army may bring is in its pack, under "muster"; factions/_template.lua explains the fields.
-- An entry is { unit, n, leader, with, weapon, roster, reserve }. n counts neither the leader nor those in "with".
local W = MnB40k
local M = {}

local GROUPS = 12                  -- portraits on the screen
local NEAR = 0.95                  -- how much of the points a force that builds itself has to use
local TRIES = 100                  -- nearly always one is enough
local FEW = 10                     -- where there are only so many of each: more tries find nothing better

local function item(id) return W.units[id] or W.data("vehicles")[id] or W.data("characters")[id] end
local function is_vehicle(id) return W.data("vehicles")[id] ~= nil end
M.item, M.is_vehicle = item, is_vehicle
local function has(list, id)
  for _, v in ipairs(list or {}) do if v == id then return true end end
  return false
end
local function pack(army) return W.armies[army].muster end
local function origin_rules(origin)
  local o = origin and W.data("origins")[origin]
  return o and (pack(o.army).origins or {})[origin] or {}
end

local function sorted(t)
  local keys = {}
  for k in pairs(t or {}) do keys[#keys + 1] = k end
  table.sort(keys)
  return keys
end

local rules = {}
local ALONE = { size = { 1, 1 } }
--- What the pack says of a unit's groups. One alone, unless it says more.
function M.rule(id)
  if not rules[id] then
    rules[id] = ALONE
    for name, group in pairs(pack(item(id).army).groups) do
      if has(group.units, id) then
        rules[id], group.id = group, name
        break
      end
    end
  end
  return rules[id]
end
local function special(id) return (pack(item(id).army).units or {})[id] or {} end
local function character(id) return (W.armies[item(id).army].characters or {})[id] end
-- Whether a list of units has this one, or the one that a character stands on: he can lead whom that one leads, and go along with them.
local function takes(list, id) return has(list, id) or character(id) ~= nil and has(list, character(id).unit) end
--- A list of units with the characters that can take their places, of those there are.
function M.choices(list, available)
  local out = { unpack(list or {}) }
  for _, id in ipairs(sorted(available)) do if not has(out, id) and character(id) and takes(list, id) then out[#out + 1] = id end end
  return out
end

--- The smallest and the largest number in a group of them, and the step between.
function M.size(id, origin)
  local rule = M.rule(id)
  local size = (origin_rules(origin).size or {})[id] or rule.size
  return size[1], size[2], rule.step or 1
end
--- How many a boss keeps in line, or nil for one who isn't a boss.
function M.leads(id, origin)
  local n = id and item(id).leads
  return n and n + (origin_rules(origin).leads or 0)
end
--- The weapons a group can choose from, or nil. The choice is for whoever in it has one.
function M.weapons(e)
  for _, id in ipairs({ e.unit, unpack(e.with or {}) }) do
    local u = item(id)
    if u.weapon_choice or u.guns_choice then return u.weapon_choice or u.guns_choice end
  end
end

-- Price. ----------------------------------------------------------------------------------------------------------------
-- prices: { [id] = points } for what costs something else than usual here. It may be left out everywhere.
local function cost(id, rule, prices)
  local c = prices and prices[id] or item(id).cost or item(special(id).costs_as).cost
  c = c * ((rule.times or {})[id] or 1) * (rule.all or 1)
  return is_vehicle(id) and c or c * (rule.soldiers or 1)
end
-- How many before this entry are of the group's kind, or of the unit.
local function count(entries, id, last)
  local n = 0
  for _, e in ipairs(entries) do
    if e == last then break end
    if e.unit == id or M.rule(e.unit).id == id then n = n + 1 end
  end
  return n
end

--- What an entry costs. Some origins get only so many of a thing cheaper, so give the whole force where there is one.
function M.price(e, origin, entries, prices)
  local rule = origin_rules(origin)
  local free, each = (rule.free or {})[e.unit], (rule.for_each or {})[e.unit]
  local before = (free or each) and entries and count(entries, e.unit, e) or 0
  local group = e.n * cost(e.unit, rule, prices) + (e.leader and cost(e.leader, rule, prices) or 0)
  if free and before < free then group = 0 end
  if each and (not entries or before < count(entries, each.group)) then group = group * each.times end
  for _, id in ipairs(e.with or {}) do group = group + cost(id, rule, prices) end
  return math.floor(group + 0.5)
end
function M.points(entries, origin, prices)
  local n = 0
  for _, e in ipairs(entries) do n = n + M.price(e, origin, entries, prices) end
  return n
end
--- Whether everybody in a force is there. One that was saved may be from another version of the mod.
function M.known(entries)
  for _, e in ipairs(entries) do
    for _, id in ipairs({ e.unit, e.leader or e.unit, unpack(e.with or {}) }) do if not item(id) then return false end end
  end
  return true
end
--- How many will stand on the field. A vehicle or a monster counts as one.
function M.bodies(entries)
  local n = 0
  for _, e in ipairs(entries) do n = n + e.n + (e.leader and 1 or 0) + #(e.with or {}) end
  return n
end

--- How many of each are in a force: { [id] = n }.
function M.used(entries)
  local used = {}
  local function add(id, n) used[id] = (used[id] or 0) + n end
  for _, e in ipairs(entries) do
    add(e.unit, e.n)
    if e.leader then add(e.leader, 1) end
    for _, id in ipairs(e.with or {}) do add(id, 1) end
  end
  return used
end

-- What is allowed. ------------------------------------------------------------------------------------------------------
--- How many groups of vehicles or monsters an army can bring to a battle of this size.
function M.vehicles(army, size)
  local most = 0
  for _, step in ipairs(pack(army).vehicles) do
    if size >= step[1] or most == 0 then most = step[2] end
  end
  return most
end

local function cuts(id)            -- does this weapon get through the heaviest armour?
  local p = (W.weapons[id] or {}).penetration
  if type(p) == "table" then p = p.max or p[2] end
  return type(p) == "number" and p >= 3
end
--- Everybody in a group, once for each kind.
local function kinds(e)
  local out = { e.unit, unpack(e.with or {}) }
  if e.leader then out[#out + 1] = e.leader end
  return out
end
--- Whether a group can hurt a tank from the front.
function M.hurts_armour(e)
  for _, id in ipairs(kinds(e)) do
    local u, listed = item(id), special(id).hurts_armour
    if listed == true or listed and listed == (e.weapon or u.guns_choice[1]) then return true end
    if cuts(u.weapon_choice and e.weapon or u.weapon) then return true end
    for _, w in ipairs(u.also or {}) do if cuts(w) then return true end end
  end
  return false
end
local function some(entries, test)
  for _, e in ipairs(entries) do if test(e) then return true end end
  return false
end
local function armoured(e)
  local a = item(e.unit).armour
  return is_vehicle(e.unit) or a and a >= 2
end
--- Whether a kind of force usually brings a vehicle or anything else that only heavy weapons hurt.
function M.brings_armour(army, template)
  for _, line in ipairs(pack(army).templates[template] or {}) do
    for _, id in ipairs((line.always or line.groups) and line.units or {}) do if armoured({ unit = id }) then return true end end
  end
  return false
end
local function forbidden(id, rule)
  return has(rule.forbids, id) or rule.vehicles and is_vehicle(id) and not has(rule.vehicles, id)
end
--- Whether a unit can be a group of its own in a force of this origin and size.
function M.stands(id, origin, size)
  local more = special(id)
  return more.alone ~= false and not forbidden(id, origin_rules(origin)) and size >= (more.from or 0)
end
function M.unique(id) return special(id).unique == true or character(id) ~= nil end
local function called(i, e) return ("Group %d (%s)"):format(i, item(e.unit).name) end

-- What is wrong with one group on its own.
local function check_group(e, name, origin, size, bad)
  local rule, with, from = M.rule(e.unit), e.with or {}, special(e.unit).from
  if special(e.unit).alone == false then bad("%s can only be part of another group.", name) end
  if from and size < from then bad("%s is too heavy for this battle. It needs a battle of %d points or more.", name, from) end

  local low, high, step = M.size(e.unit, origin)
  -- What is left of a brood comes as it is.
  if e.roster and #e.roster == 1 then low, step = 1, 1 end
  if e.n < low then bad("%s needs at least %d.", name, low)
  elseif e.n > high then bad("%s can't have more than %d.", name, high)
  elseif (e.n - low) % step ~= 0 then bad("%s can only be bought %d at a time.", name, step) end

  if e.leader and not takes(rule.leaders, e.leader) then bad("%s can't be led by this unit: %s.", name, item(e.leader).name)
  elseif not e.leader and rule.leader == "must" then bad("%s needs a leader: %s.", name, item(rule.leaders[1]).name) end

  for _, id in ipairs(with) do
    if not takes(rule.with, id) then bad("%s can't take this unit along: %s.", name, item(id).name) end
  end
  if rule.with and #with > rule.most_with then
    bad("%s has too many others with it. The most it can take is %d.", name, rule.most_with)
  elseif rule.one_for and #with > math.floor(e.n / rule.one_for) then
    bad("%s has too many others with it. It can take one for every %d.", name, rule.one_for)
  end
  if e.weapon and not has(M.weapons(e), e.weapon) then bad("%s can't have the weapon that was picked for it.", name) end

  for _, id in ipairs(kinds(e)) do
    if not item(id).cost and not e.roster then bad("%s has somebody who can't be bought: %s.", name, item(id).name) end
    if forbidden(id, origin_rules(origin)) then bad("%s can't be in this force. %s", name, origin_rules(origin).why) end
  end
end

local function problems(entries, army, origin, size, limits)
  local out, seen = {}, {}
  local function bad(text, ...) out[#out + 1] = text:format(...) end
  if #entries == 0 then bad("There's nobody in this force yet.") end
  if #entries > GROUPS then bad("You can command %d groups at most, and this force has %d.", GROUPS, #entries) end
  local hired, vehicles, hire = 0, 0, origin_rules(origin).hire
  for i, e in ipairs(entries) do
    local name, from = called(i, e), item(e.unit).army
    check_group(e, name, origin, size, bad)
    if from ~= army then
      hired = hired + 1
      if not hire or has(hire.never, from) then bad("%s belongs to another army.", name)
      elseif hired == 2 then bad("You can only hire one group from another army.") end
    end
    if is_vehicle(e.unit) then vehicles = vehicles + 1 end
    for _, id in ipairs(kinds(e)) do
      seen[id] = (seen[id] or 0) + (id == e.unit and e.n or 1)
      if M.unique(id) and seen[id] == 2 then bad("You can only have one of this unit: %s.", item(id).name) end
    end
  end
  local most = M.vehicles(army, size) + (limits.vehicles or 0)
  if vehicles > most then
    bad("This force has too many vehicles or monsters. It has %d groups of them, and the most for this battle is %d.", vehicles, most)
  end
  for _, id in ipairs(sorted(limits.available or limits.without and seen)) do
    local n = limits.available and limits.available[id] or 0
    if limits.without and limits.without[id] and seen[id] then bad("This unit can't be brought to this battle: %s.", item(id).name)
    elseif limits.available and (seen[id] or 0) > n then bad("This force needs %d of this unit, and you have %d: %s.", seen[id], n, item(id).name) end
  end
  for _, id in ipairs(limits.available and sorted(seen) or {}) do
    if not limits.available[id] then bad("You have none of this unit: %s.", item(id).name) end
  end
  local points = M.points(entries, origin, limits.prices)
  if points > size then bad("This force costs %d points, and you have %d.", points, size) end
  return out
end

local function warnings(entries, army, origin, enemy)
  local out = {}
  local function warn(text, ...) out[#out + 1] = text:format(...) end
  if #entries == 0 then return out end
  if (not enemy or some(enemy, armoured)) and not some(entries, M.hurts_armour) then
    warn("Nothing in this force can get through the front of a tank or a large monster.")
  end
  for _, need in ipairs(pack(army).wants or {}) do
    if not some(entries, function(e) return takes(need.units, e.unit) end) then warn("%s", need.text) end
  end
  for i, e in ipairs(entries) do
    local rule = M.rule(e.unit)
    if rule.leader == "should" and not e.leader
      and not (rule.shares and some(entries, function(o) return item(o.unit).node end)) then
      warn(rule.without, called(i, e))
    end
    local leads = M.leads(e.leader or e.unit, origin)
    if leads and e.n > leads then
      warn("%s is too big for its boss, who can only keep %d in line. The rest will do what they like.", called(i, e), leads)
    end
  end
  return out
end

--- Two lists of whole sentences for the player: what makes the force impossible, and what he should think about.
--- size is the points of the battle. enemy is the other side's entries where they are known: without tanks there, no warning about them.
--- limits, where not everything can be had: available = { [id] = n }, without = { [id] = true }, prices = { [id] = points },
--- vehicles = so many more groups of vehicles or monsters than usual.
function M.check(entries, army, origin, size, enemy, limits)
  if not M.known(entries) then return { "Somebody in this force isn't in this version of the mod." }, {} end
  return problems(entries, army, origin, size, limits or {}), warnings(entries, army, origin, enemy)
end

--- Gives everybody in a force a name: entry.roster = { ids }, the leader's first, then the unit's, then those of `with`. people
--- is the list of a campaign, { id, unit, state, n }. Who was in a group and still has a place there keeps it, and the other
--- places go to whoever is free. One with n is a whole brood, and its group has only his id.
function M.assign(entries, people)
  local by, taken, open = {}, {}, {}
  for _, p in ipairs(people) do by[p.id] = p end
  for _, e in ipairs(entries) do
    local was, now = e.roster or {}, {}
    local first = was[1] and by[was[1]]
    if first and first.n and first.unit == e.unit then
      now[1], taken[first.id] = first.id, true
    else
      local units = { e.leader }
      for _ = 1, e.n do units[#units + 1] = e.unit end
      for _, id in ipairs(e.with or {}) do units[#units + 1] = id end
      for i, unit in ipairs(units) do
        for k, id in pairs(was) do
          local p = by[id]
          if p and (p.state or "fit") == "fit" and p.unit == unit and not taken[id] then
            now[i], taken[id], was[k] = id, true, nil
            break
          end
        end
        if not now[i] then open[#open + 1] = { now, i, unit } end
      end
    end
    e.roster = now
  end
  for _, o in ipairs(open) do
    for _, p in ipairs(people) do
      if (p.state or "fit") == "fit" and p.unit == o[3] and not p.n and not taken[p.id] then
        o[1][o[2]], taken[p.id] = p.id, true
        break
      end
    end
  end
end

-- Forces that build themselves. -----------------------------------------------------------------------------------------
-- A template in a pack is a list of lines, the most important first. First each line gets its groups at their smallest,
-- then the rest of the points makes them larger and adds more groups.
-- A line's groups are for 600 points. Larger battles have more of them, and larger ones too, since twelve is the most.
-- What is left of a group is the chance of one more.
local function groups_for(line, points, rng)
  local share = points / 600
  local n = math.floor((line.groups or 0) * (share > 1 and share ^ 0.7 or share) + rng())
  return math.max(n, line.always and 1 or 0)
end

-- early: the answer to tanks comes before all but the most important lines, for when the points are short.
local function attempt(army, origin, points, lines, rng, options, early)
  local entries, spent, vehicles, limits, dropped = {}, 0, 0, {}, {}
  local rule, without, available, prices = origin_rules(origin), options.without or {}, options.available, options.prices
  local most_vehicles = math.min(M.vehicles(army, points), options.vehicles or GROUPS)

  local function price(e) return M.price(e, origin, entries, prices) end
  -- More of somebody than there are.
  local function short()
    if not available then return false end
    local used = M.used(entries)
    for id, n in pairs(used) do if n > (available[id] or 0) then return true end end
    return false
  end
  local function there(id)
    local more = special(id)
    if without[id] or available and (available[id] or 0) < 1 or not item(id).cost or forbidden(id, rule) or more.from and points < more.from then return false end
    return not (more.unique and some(entries, function(e) return has(kinds(e), id) end))
  end
  local function any(list, test)
    local good, liked = {}, {}
    for _, id in ipairs(list or {}) do
      id = (rule.instead or {})[id] or id
      if there(id) and (not test or test(id)) then
        good[#good + 1] = id
        if has(options.favours, id) then liked[#liked + 1] = id end
      end
    end
    if liked[1] then good = liked end
    return good[1] and good[rng(#good)]
  end
  local function room_for(id)
    return special(id).alone ~= false and not dropped[id] and (not is_vehicle(id) or vehicles < most_vehicles)
  end

  -- A new group at its smallest, if there is room and money for it.
  local function add(line, id)
    local have = 0
    for _, e in ipairs(entries) do if limits[e].line == line then have = have + 1 end end
    if #entries >= GROUPS or have >= (line.most or GROUPS) then return false end
    id = id or any(any(line.units) and line.units or line.or_else, room_for)
    if not id or not room_for(id) then return false end
    local group = M.rule(id)
    local low, high, step = M.size(id, origin)
    local least = low + math.ceil((math.max(low, math.min(high, line.n and line.n[1] or low)) - low) / step) * step
    local most = math.max(least, math.min(high, line.n and line.n[2] or high))
    local e = { unit = id, n = least }
    e.leader = any(line.leaders, function(l) return has(group.leaders, l) end)
    for _, l in ipairs(not e.leader and group.leader and group.leaders or {}) do
      if there(l) then e.leader = l break end
    end
    if group.leader == "must" and not e.leader then return false end
    local leads = M.leads(e.leader or id, origin)
    if leads then
      high = math.max(low, math.min(high, leads))
      e.n, most = math.min(e.n, high), math.min(most, high)
    end
    entries[#entries + 1] = e
    local now = M.points(entries, origin, prices)
    if now > points or short() then
      entries[#entries] = nil
      return false
    end
    -- Not every group gets as large as the line allows, or forces of one kind would all look the same.
    local steps = math.floor((most - e.n) / step)
    most = e.n + (steps - rng(math.floor(steps / 2) + 1) + 1) * step
    spent, limits[e] = now, { most = most, high = high, step = step, with = line.with, most_with = line.most_with, line = line }
    if is_vehicle(id) then vehicles = vehicles + 1 end
    return true
  end

  -- Changes a group, and takes it back when that costs too much.
  local function change(e, change_it, undo)
    local now = spent - price(e)
    change_it()
    now = now + price(e)
    if now <= points and not short() then
      spent = now
      return true
    end
    undo()
    return false
  end
  local function larger(e)
    local l = limits[e]
    if e.n + l.step > l.most then return false end
    return change(e, function() e.n = e.n + l.step end, function() e.n = e.n - l.step end)
  end
  local function take(e, id, weapon)
    local group, with = M.rule(e.unit), e.with or {}
    local most = math.min(group.most_with or 0, limits[e].most_with or GROUPS)
    if group.one_for then most = math.min(most, math.floor(e.n / group.one_for)) end
    if #with >= most or not has(group.with, id) or weapon and e.weapon then return false end
    return change(e, function()
      e.with, e.weapon = with, weapon or e.weapon
      with[#with + 1] = id
    end, function()
      with[#with] = nil
      if #with == 0 then e.with = nil end
      if weapon then e.weapon = nil end
    end)
  end
  -- Somebody of whom the force has the fewest so far.
  local function specialist(e)
    local have, fewest = {}, nil
    for _, o in ipairs(entries) do
      for _, id in ipairs(o.with or {}) do have[id] = (have[id] or 0) + 1 end
    end
    for _, id in ipairs(limits[e].with or {}) do
      if there(id) then fewest = math.min(fewest or GROUPS * 9, have[id] or 0) end
    end
    local id = fewest and any(limits[e].with, function(id) return (have[id] or 0) == fewest end)
    return id and take(e, id) or false
  end
  local function grow()
    local from = rng(#entries)
    for i = 1, #entries do
      local e = entries[(from + i) % #entries + 1]
      if rng(3) == 1 and specialist(e) or larger(e) or specialist(e) then return true end
    end
    return false
  end
  local function more()
    local sum, open = 0, {}
    for _, line in ipairs(lines) do
      if line.weight then
        open[#open + 1] = line
        sum = sum + line.weight
      end
    end
    while open[1] do
      local at, i = rng() * sum, 1
      while open[i + 1] and at >= open[i].weight do
        at = at - open[i].weight
        i = i + 1
      end
      if add(open[i]) then return true end
      sum = sum - table.remove(open, i).weight
    end
    return false
  end

  local function arm()
    if not entries[1] or some(entries, M.hurts_armour) then return end
    local answers = pack(army).answers
    local from = rng(#answers)
    for i = 1, #answers do
      local a = answers[(from + i) % #answers + 1]
      if a.units then
        if add(a) then return end
      elseif there(a.with) then
        for _, e in ipairs(entries) do if take(e, a.with, a.weapon) then return end end
      end
    end
  end
  -- All portraits are taken and there are points left: the cheapest group that a line has too many of makes room.
  local function drop()
    local have, at = {}, nil
    for _, e in ipairs(entries) do have[limits[e].line] = (have[limits[e].line] or 0) + 1 end
    for i, e in ipairs(entries) do
      local line = limits[e].line
      if have[line] > (line.weight and 0 or line.groups or 1) and line ~= lines[1]
        and (not at or price(e) < price(entries[at])) then at = i end
    end
    if not at then return false end
    local id = table.remove(entries, at).unit
    dropped[id] = true
    if is_vehicle(id) then vehicles = vehicles - 1 end
    spent = M.points(entries, origin, prices)
    return more()
  end

  for _, id in ipairs(sorted(rule.free)) do
    if there(id) then add({}, id) end
  end
  for _, id in ipairs(options.favours or {}) do
    if item(id).army == army and there(id) then
      local its = {}
      for _, line in ipairs(lines) do if has(line.units, id) then its = line break end end
      add(its, id)
    end
  end
  if early then
    for _, line in ipairs(lines) do if line.always then add(line) end end
    arm()
  end
  for _, line in ipairs(lines) do
    local have = 0
    for _, e in ipairs(entries) do if has(line.units, e.unit) then have = have + 1 end end
    -- What came first for another reason counts, so that a favourite tank isn't a fourth one.
    for _ = 1 + ((early or options.favours) and have or 0), groups_for(line, points, rng) do add(line) end
  end
  while options.vehicles and vehicles < most_vehicles and add({ units = pack(army).motor_pool }) do end

  arm()
  local swaps = 0
  if entries[1] then
    while true do
      local room = 0
      for _, e in ipairs(entries) do room = room + (limits[e].most - e.n) * cost(e.unit, rule, prices) end
      if not (points - spent > room and more() or grow() or more()) then
        -- Nothing fits as the template has it. With points to spare the groups grow to the size that is allowed.
        local wider = false
        for _, e in ipairs(spent < points * NEAR and entries or {}) do
          local l = limits[e]
          wider = wider or l.most < l.high or l.most_with
          l.most, l.most_with = l.high, nil
        end
        if not wider then
          swaps = swaps + 1
          if spent >= points * NEAR or #entries < GROUPS or swaps > 20 or not drop() then break end
        end
      end
    end
  end

  for _, e in ipairs(entries) do
    local choice = M.weapons(e)
    if choice and not e.weapon then e.weapon = choice[rng(#choice)] end
  end
  return entries, spent
end

-- Some groups come later, never those the force can't do without.
local function hold_back(entries, army, origin, share, rng)
  local order, kept, left = {}, {}, share * M.points(entries, origin)
  for _, want in ipairs(pack(army).wants or {}) do for _, id in ipairs(want.units) do kept[id] = true end end
  for i, e in ipairs(entries) do if not kept[e.unit] then table.insert(order, rng(#order + 1), i) end end
  for k, i in ipairs(order) do
    local price = M.price(entries[i], origin, entries)
    if k < #order and price <= left then entries[i].reserve, left = true, left - price end
  end
end

--- A legal force of one of the kinds in data/templates.lua. rng is a stream like W.rng gives.
--- options: without = { [id] = true } for what can't be had, favours = { id, ... } for what a commander likes to bring,
--- vehicles = how many groups of vehicles or monsters, as far as size and points allow, reserve = the share that comes after the start,
--- available = { [id] = n } when there are only so many of each, and nobody else, prices as for M.price.
function M.build(army, origin, points, template, rng, options)
  options = options or {}
  local lines = pack(army).templates[template]
  local best, best_worth
  local early = false
  for _ = 1, options.available and FEW or TRIES do
    local entries, spent = attempt(army, origin, points, lines, rng, options, early)
    local armed = some(entries, M.hurts_armour)
    if armed and spent >= points * NEAR then best = entries break end
    early = early or not armed
    local worth = spent + (armed and points or 0)
    if not best or worth > best_worth then best, best_worth = entries, worth end
  end
  if options.reserve then hold_back(best, army, origin, options.reserve, rng) end
  return best
end

--- A first force for somebody new: some of everything the army starts with, and the same one every time.
--- options: available, prices and without, as for M.build.
function M.suggest(army, origin, points, options)
  local s, later = 1, {}
  options = options or {}
  for _, kind in ipairs(options.available and {} or { W.units, W.data("vehicles") }) do
    for id, u in pairs(kind) do later[id] = u.reinforcement end
  end
  for id in pairs(options.without or {}) do later[id] = true end
  return M.build(army, origin, points, "first", function(n)
    s = s * 16807 % 2147483647
    return n and math.floor(s / 2147483647 * n) + 1 or s / 2147483647
  end, { without = later, available = options.available, prices = options.prices })
end

-- A force as a text. ----------------------------------------------------------------------------------------------------
-- "wh1/guard/cadian/8.cadian.sergeant.vox-operator+field-medic/3.lascannon/!1.leman-russ": the number, the unit, its
-- leader, who goes along, which of its weapons, and a ! before what comes later. No underscores, since chats eat them.
local function split(text, by)
  local out = {}
  for part in (text .. by):gmatch("([^" .. by .. "]*)" .. by) do out[#out + 1] = part end
  return out
end

--- The force as a short text that can be shared. Who the soldiers are in a campaign isn't in it.
function M.save(army, origin, entries)
  local out = { "wh1", army, origin or "" }
  for _, e in ipairs(entries) do
    local weapon = ""
    for i, w in ipairs(e.weapon and M.weapons(e) or {}) do if w == e.weapon then weapon = i end end
    local text = table.concat({ e.n, e.unit, e.leader or "", table.concat(e.with or {}, "+"), weapon }, ".")
    out[#out + 1] = (e.reserve and "!" or "") .. text:gsub("%.+$", "")
  end
  return (table.concat(out, "/"):gsub("_", "-"))
end

--- What such a text says: army, origin, entries. Or nil and a sentence that says why not. It may still break the rules: check it.
function M.code(text)
  local parts = split(tostring(text):lower():gsub("%s", ""):gsub("%-", "_"), "/")
  local army, origin = parts[2], parts[3] ~= "" and parts[3] or nil
  if parts[1] ~= "wh1" or #parts < 4 then return nil, "This isn't the code of a force." end
  if not W.armies[army] then return nil, "This force is from an army that isn't in this version." end
  local from = origin and W.data("origins")[origin]
  if origin and not (from and from.army == army) then return nil, "This code names a regiment, klan or hive fleet that the army doesn't have." end
  local entries = {}
  for i = 4, #parts do
    local later, rest = parts[i]:match("^(!?)(.*)$")
    local f = split(rest, ".")
    local e = { n = tonumber(f[1]:match("^%d%d?$")), unit = f[2], reserve = later == "!" or nil }
    if (f[3] or "") ~= "" then e.leader = f[3] end
    if (f[4] or "") ~= "" then e.with = split(f[4], "+") end
    if not e.n or not e.unit then return nil, "A part of this code is missing or damaged." end
    for _, id in ipairs(kinds(e)) do
      if not item(id) then return nil, "This force has a unit that isn't in this version." end
    end
    if (f[5] or "") ~= "" then
      e.weapon = (M.weapons(e) or {})[tonumber(f[5])]
      if not e.weapon then return nil, "A part of this code is missing or damaged." end
    end
    entries[#entries + 1] = e
  end
  return army, origin, entries
end

-- Support cards. --------------------------------------------------------------------------------------------------------
--- The cards an army has at a grade, in order. Without a grade the six it starts with. Each grade, 1 to 8, brings one more.
function M.cards(army, grade)
  local first, later = {}, {}
  for id, card in pairs(W.data("cards")) do
    if card.army == army then table.insert(card.reinforcement and later or first, id) end
  end
  local function by_nr(a, b) return W.data("cards")[a].nr < W.data("cards")[b].nr end
  table.sort(first, by_nr)
  table.sort(later, by_nr)
  for i = 1, math.min(grade or 0, #later) do first[#first + 1] = later[i] end
  return first
end

return M
