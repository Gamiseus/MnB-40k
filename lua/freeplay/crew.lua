-- Your crew: bunks and leadership, wages and food, morale, who can't stand whom, wounds, and what recruits become.
--
-- A person is the campaign's (lua/campaign/people.lua) with this beside it: of = the faction or tree he comes from, merc,
-- companion = id, you = true, at = a place he guards, bond = another person's id, loyal, tag (what an event has to find again).
local W = MnB40k

return function(F, C)
  local UNITS = W.data("units")
  local EATS, CROWD = 0.12, 1.5                         -- units of food a day; morale for each one more than you can lead
  local WOUND, WOUND_BAY = 5, 3                         -- days
  local IDLE = 18                                       -- days without anything happening before they get restless
  local LEAD, MOST = 10, 150
  local RETRAIN = 2.5                                   -- what new equipment costs, times what the unit costs in points
  local BUNKS = { ogryn = 3, bullgryn = 3, gretchin = 0.34, snotlings = 0.2 }

  local function army(p) return (C.unit(p.unit) or {}).army or "guard" end
  function F.is_ork(p) return army(p) == "orks" end
  --- Everybody who is on board, wounded or not. test(person) leaves some out.
  function F.crew(f, test) return C.those(f, function(p) return not p.at and (not test or test(p)) end) end
  --- Who can fight now.
  function F.fit(f) return F.crew(f, function(p) return p.state == "fit" end) end
  function F.points(f, list)
    local n = 0
    for _, p in ipairs(list or F.fit(f)) do n = n + (C.unit(p.unit).cost or 20) * (0.85 + 0.15 * p.rank) * (F.useless(f, p) and 0 or 1) + (p.worth or 0) * 10 end
    return n
  end
  --- Somebody who can't do anything right yet.
  function F.useless(f, p) return (p.useless or 0) > f.turn end
  --- A person by what he is: a companion's id, or a tag.
  function F.who(f, key) for _, p in ipairs(f.people) do if p.companion == key or p.tag == key then return p end end end
  function F.you(f) return C.person(f, f.you.id) end
  local function share(f, test)
    local crew, n = F.crew(f), 0
    for _, p in ipairs(crew) do if test(p) then n = n + 1 end end
    return n / math.max(1, #crew), n
  end
  function F.orks(f) return share(f, F.is_ork) end

  -- How many. -----------------------------------------------------------------------------------------------------------
  --- How many bunks your people take up. Two Orks share one, and an Ogryn needs three.
  function F.sleepers(f)
    local n = 0
    for _, p in ipairs(f.people) do if not p.at and p.state ~= "taken" then n = n + (BUNKS[p.unit] or F.is_ork(p) and 0.5 or 1) end end
    return math.ceil(n)
  end
  --- How many people follow you before everybody's morale drops.
  function F.can_lead(f)
    local n = LEAD + (f.you.leads or 0) + F.skill(f, "leadership") * 7 + f.fame * 0.07 + F.rooms_sum(f, "lead") + F.fleet_leads(f)
    return math.floor(math.min(MOST, n))
  end
  function F.led(f) return #F.crew(f) end

  --- n people join. opts: rank, name, merc, tag, bond (friends of whoever joined before), of. Those there is no bunk for don't.
  function F.join(f, unit, n, opts)
    opts = opts or {}
    local you, out = f.sides.you, {}
    local own = you.army
    you.army = UNITS[unit].army
    for _ = 1, n do
      if F.sleepers(f) + (BUNKS[unit] or you.army == "orks" and 0.5 or 1) > F.bunks(f) and not opts.squeeze then break end
      local p = C.join(f, unit, 1, { rank = opts.rank, name = opts.name })[1]
      p.of, p.merc, p.tag, p.friend, p.companion = opts.of, opts.merc, opts.tag, nil, opts.companion
      out[#out + 1] = p
    end
    you.army = own
    if opts.bond then
      for i = 2, #out, 2 do out[i].bond, out[i - 1].bond = out[i - 1].id, out[i].id end
    end
    return out
  end
  --- Somebody goes away alive.
  function F.part(f, p)
    if p.you then return end
    f.flags["had_" .. (p.companion or "")] = p.companion and true or nil
    f.flags.had_ = nil
    C.part_with(f, p)
    f.leader = f.you.id
  end
  function F.dismiss(f, id)
    local p = C.person(f, id)
    if not p or p.you then return false end
    F.part(f, p)
    f.flags.thrown_off = f.flags.thrown_off or { name = p.name, day = f.turn, unit = p.unit, rank = p.rank }
    if p.companion then F.deed(f, "left_behind") end
    return true
  end
  function F.dies(f, p, how)
    if p.you then return F.you_die(f, how) end
    C.kill(f, p, how)
    f.leader = f.you.id
    f.bodies = f.bodies + 1
    F.mood(f, p.name .. " is dead", -2 * (F.reward(f, "corvin_tace") and 0.5 or 1) * (p.companion and 4 or 1), 10)
    local other = p.bond and C.person(f, p.bond)
    if other then
      F.say(f, "{name} goes home. There's nobody left here he wants to fight beside.", { name = other.name })
      F.part(f, other)
    end
  end
  --- n of the crew are hurt; how: they die of it, in words. Never you, and companions only get wounds.
  function F.hurt(f, n, how)
    local crew = F.crew(f, function(p) return p.state == "fit" and not p.you and not (how and p.companion) end)
    for _ = 1, n do
      local p = F.pick(f, "crew", crew)
      if not p then return end
      table.remove(crew, C.has(crew, p))
      if how then F.dies(f, p, how) else F.wound(f, p) end
    end
  end
  function F.wound(f, p, days)
    days = days or (F.has_room(f, "medical_bay") and WOUND_BAY or WOUND)
    if F.reward(f, "dr_ilse_venn") then days = math.ceil(days / 2) end
    C.wound(f, p, math.max(1, days) - 1)
  end
  function F.happens_to(f, id, what)
    local p = id and C.person(f, id)
    if not p then return end
    if what == "leaves" then F.part(f, p)
    elseif what == "dies" then F.dies(f, p, "died on board")
    elseif what == "wounded" then F.wound(f, p)
    elseif what == "loyal" then p.loyal = true
    elseif what == "better" then C.learn(f, p, 8) C.tell_promotions(f)
    elseif what == "useless" then p.useless = f.turn + 60
    elseif what == "chaos" then p.chaos = f.turn C.learn(f, p, 8)
    elseif what == "angry" then p.angry = true end
  end
  --- n of the least experienced leave, of those who aren't bound to you.
  function F.desert(f, n, why)
    local list = F.crew(f, function(p) return not p.you and not p.companion and not p.loyal and p.state == "fit" end)
    table.sort(list, function(a, b)
      if a.xp ~= b.xp then return a.xp < b.xp end
      return a.id < b.id
    end)
    n = math.min(n, #list)
    if n < 1 then return 0 end
    for i = 1, n do F.part(f, list[i]) end
    F.say(f, n == 1 and "{name} has left{why}." or "{n} of your people have left{why}.", { name = list[1].name, n = n, why = why and ": " .. why or "" })
    return n
  end

  -- Wages and food. -----------------------------------------------------------------------------------------------------
  function F.wage(f, p)
    if p.you or p.unpaid then return 0 end
    if p.companion then return 12 end
    local n = (3 + (C.unit(p.unit).cost or 20) * 0.5) * (0.75 + 0.25 * p.rank) * (p.merc and 1.6 or 1)
    return n * (p.at and 0.5 or 1)
  end
  --- A week's wages for everybody, garrisons too.
  function F.wages(f)
    local n = 0
    for _, p in ipairs(f.people) do if p.state ~= "taken" then n = n + F.wage(f, p) end end
    return math.max(0, n - (F.reward(f, "fennimore_quist") and n * 0.2 or 0))
  end
  local function mouths(f)
    local n = #f.prisoners * 0.5 + (f.flags.calf and 2 or 0) + (f.flags.guests or 0)
    for _, p in ipairs(F.crew(f)) do n = n + (BUNKS[p.unit] and BUNKS[p.unit] < 1 and 0.4 or p.unit == "ogryn" and 2 or 1) end
    return n
  end
  --- Units of food your people eat in a day.
  function F.eats(f) return mouths(f) * EATS * (F.has_room(f, "kitchen") and 0.9 or 1) end
  --- How many days your food lasts, and how many kinds of it there are.
  function F.food_left(f)
    local n, kinds = 0, F.has_room(f, "garden") and 1 or 0
    for g, k in pairs(f.ship.cargo) do if F.GOODS[g].food and k > 0.5 then n, kinds = n + k, kinds + 1 end end
    return n / math.max(0.01, F.eats(f)), kinds
  end
  --- Eats n units, some of everything. Gives what was missing.
  function F.eat(f, n)
    local foods = {}
    for _, g in ipairs(C.sorted(f.ship.cargo)) do if F.GOODS[g].food then foods[#foods + 1] = g end end
    for i, g in ipairs(foods) do n = n - F.load(f, g, -n / (#foods - i + 1)) end
    return math.max(0, n)
  end

  -- Morale. -------------------------------------------------------------------------------------------------------------
  local FOOD = { [0] = 0, 0, 5, 9, 12 }
  --- What morale is heading for, as a list of { text, n } that a page can show, and the sum.
  function F.morale_causes(f)
    local out, sum = {}, 0
    local function add(text, n) if math.abs(n) >= 0.5 then out[#out + 1], sum = { text = text, n = n }, sum + n end end
    add("Everybody has a bunk and a reason to be here", 48)
    local _, kinds = F.food_left(f)
    if f.starved > 0 then add("There's nothing to eat", -math.min(40, 12 + 4 * f.starved)) else add("What there is to eat", FOOD[math.min(4, kinds)]) end
    if f.unpaid > 0 then add("Nobody has been paid", -math.min(40, 10 * f.unpaid)) else add("Paid on time", 6) end
    local over = F.led(f) - F.can_lead(f)
    if over > 0 then add("More people than you can lead", -math.min(45, over * CROWD)) end
    local idle = f.turn - f.active - IDLE
    if idle > 0 then add("Nothing ever happens", -math.min(16, idle * 0.6)) end
    add("The ship", F.rooms_sum(f, "mood") + (F.ship_rule(f).mood or 0))
    local ork_share, orks = F.orks(f)
    local humans = F.led(f) - orks
    if F.has_room(f, "chapel") and ork_share < 0.5 then add("The chapel", 5) end
    if F.has_room(f, "fighting_ring") and orks > 0 then add("The fighting ring", 5) end
    if orks > 1 and humans > 1 and not F.has_room(f, "second_kitchen") then add("Orks and people at one table", -3 - 5 * math.min(1, 2 * math.min(ork_share, 1 - ork_share)))  end
    add("Your cooking", (f.you.background == "cook" and 12 or 0) + F.job_skill(f, "cook"))
    add("The way you lead", F.skill(f, "leadership") * 1.5)
    if #f.dead > 0 and f.bodies > 0 and not F.has_room(f, "cold_store") then add("The dead haven't been buried", -math.min(10, f.bodies * 2)) end
    for _, m in ipairs(f.moods) do add(m.text, m.n) end
    local quarrels = F.quarrels(f)
    if quarrels > 0 then add("People who can't stand each other", -2 * quarrels) end
    return out, C.clamp(sum, 0, 100)
  end

  -- Recruits. -----------------------------------------------------------------------------------------------------------
  --- Who can be had in a place that thinks so of you: a list of { unit, n, price, rank, of }.
  function F.recruits_at(f, id)
    local place, rule, out = f.world.places[id], F.PLACES[id], {}
    local tree = rule and F.TREES[rule.units]
    if not tree or place.siege or F.has_mod(f, "no_hire") or F.never_again(f, id) then return out end
    local likes, orks = F.opinion(f, id), F.orks(f)
    if likes < -10 then return out end
    -- Some won't come on board at all: people with a crew of Orks, and Orks with a crew of people.
    local shy = rule.orks and (1 - orks) * 0.4 or orks * 0.8
    local n = (3 + math.min(5, place.people / 50) + likes / 12 + F.eaten(f.world) * 0.3 + (place.hungry > 5 and 3 or 0)) * F.times(f, "hire") * (1 - shy) * place.rich
    local function add(unit, share, rank)
      local k = math.floor(n * share + F.roll(f, "bar"))
      if k > 0 and C.unit(unit) then out[#out + 1] = { unit = unit, n = k, rank = rank or 1, of = place.owner, price = C.round((C.unit(unit).cost or 10) * 3 * (rank or 1) ^ 0.5) } end
    end
    local line = tree[tree[1]] or {}
    add(tree[1], likes >= 30 and 0.4 or 0.9)
    if likes >= 15 or f.you.background == "colonel_without_a_regiment" and not rule.orks then add(line[1], 0.6) end
    if likes >= 40 then
      local better = tree[line[1]] or {}
      for _ = 1, 2 do if #better > 0 then add(F.pick(f, "bar", better), 0.25) end end
    end
    if likes >= 70 then add(line[1], 0.4, 3) end
    -- Dakka Dave has his rank back, and the regiment sends him people.
    if F.reward(f, "dakka_dave") and place.owner and F.FACTIONS[place.owner].imperial then add("cadian", 0.5, 2) end
    return out
  end
  function F.hire(f, index, n)
    local offer = f.here and f.here.recruits[index]
    if not offer or offer.n < 1 then return false, "Nobody is left." end
    n = math.min(n or offer.n, offer.n)
    if f.money < offer.price * n then return false, "You can't pay them." end
    local got = #F.join(f, offer.unit, n, { rank = offer.rank, of = offer.of, merc = offer.merc })
    if got == 0 then return false, "There's no bunk left." end
    F.pay(f, -offer.price * got, "Recruits")
    offer.n = offer.n - got
    return true, got
  end
  --- What somebody can become now, or an empty list. He chooses nothing himself.
  function F.choices(f, p)
    if p.you or p.companion or p.state ~= "fit" or p.rank <= (p.changed or 0) + 1 then return {} end
    local place = F.PLACES[p.home or ""]
    for _, id in ipairs({ place and place.units or "", p.of and F.PLACES[p.of] and F.PLACES[p.of].units or "", "cadian", "krieg", "catachan", "steel_legion", "free", "goffs", "freebooterz" }) do
      if F.TREES[id] and F.TREES[id][p.unit] then return F.TREES[id][p.unit] end
    end
    return {}
  end
  function F.train(f, id, unit)
    local p = C.person(f, id)
    if not p or not C.has(F.choices(f, p), unit) then return false end
    local price = C.round(C.unit(unit).cost * RETRAIN)
    if f.money < price then return false, "You can't pay for the equipment." end
    F.pay(f, -price, "Equipment")
    p.unit, p.changed = unit, (p.changed or 0) + 1
    return true
  end

  -- A day. --------------------------------------------------------------------------------------------------------------
  function F.active(f) f.active = f.turn end
  function F.bury(f, how)
    if f.bodies < 1 then return false end
    f.bodies = 0
    F.mood(f, "The dead have been buried", 4, 10)
    if how ~= "alone" then F.deed(f, "buried") end
    return true
  end
  function F.payday(f)
    local due = C.round(F.wages(f))
    local all = due + (f.owed or 0)
    if f.money >= all then
      F.pay(f, -all, "Wages")
      f.unpaid, f.owed = 0, nil
      return true
    end
    f.owed, f.unpaid = all, f.unpaid + 1
    F.deed(f, "paid_late")
    F.say(f, "You can't pay the wages. You owe your crew {n} Thrones.", { n = all })
    return false
  end
  function F.crew_day(f)
    for _, p in ipairs(f.people) do
      if p.state == "wounded" and p.back <= f.turn + F.job_skill(f, "medic") * 0.34 then p.state, p.back, p.grave = "fit", nil, nil end
    end
    local missing = F.eat(f, F.eats(f))
    if missing > 0.05 then
      f.starved = f.starved + 1
      if f.starved == 1 then F.say(f, "There's nothing left to eat on board.") end
      f.flags.hardship = f.turn
    else f.starved = 0 end
    if f.turn % 7 == 0 then F.payday(f) end
    if f.unpaid > 0 then f.flags.hardship = f.turn end
    local _, goal = F.morale_causes(f)
    f.morale = f.morale + (goal - f.morale) * 0.15
    if F.reward(f, "kettle") and f.flags.dish and f.flags.dish > f.turn then f.morale = 100 end
    -- A day of drill for those who are well.
    local drill = F.rooms_sum(f, "xp") + 0.01 * F.skill(f, "tactics")
    if drill > 0 or F.times(f, "train") ~= 1 then
      for _, p in ipairs(F.fit(f)) do if p.rank < 3 then C.learn(f, p, (drill + (F.times(f, "train") ~= 1 and 0.06 or 0))) end end
      f.promoted = nil
    end
    if F.has_room(f, "stable") then for _, p in ipairs(F.fit(f)) do if p.unit == "rough_rider" or p.unit == "squighog_boy" then C.learn(f, p, 0.1) end end end
    local crowded, orks = F.sleepers(f) / math.max(1, F.bunks(f)), select(2, F.orks(f))
    -- Orks who are crowded fight each other, and whoever can't stand somebody does as well.
    local fights = (orks >= 4 and crowded > (F.has_room(f, "fighting_ring") and 0.9 or 0.65) and 0.06 or 0) + 0.02 * F.quarrels(f)
    fights = fights * F.times(f, "fights")
    if fights > 0 and F.chance(f, "crew", fights) then
      F.hurt(f, 1)
      F.say(f, "There was a fight on board, and somebody got hurt.", nil, true)
    end
    if f.morale < 25 and F.chance(f, "crew", (25 - f.morale) / 60) then F.desert(f, 1 + math.floor(#f.people / 25), "morale is too low") end
    -- Whoever prays to the wrong god turns on the one beside him one day.
    for _, p in ipairs(F.crew(f, function(q) return q.chaos ~= nil end)) do
      if f.turn - p.chaos > 20 and F.chance(f, "crew", 0.03) then
        F.say(f, "{name} has attacked whoever stood next to him. He had to be shot.", { name = p.name })
        F.hurt(f, 2)
        F.hurt(f, 1, "was killed by " .. p.name)
        F.dies(f, p, "was shot by his own crew")
        break
      end
    end
  end
  function F.has_mod(f, id) for i = 1, #f.mods do if f.mods[i].id == id then return true end end return false end
end
