-- Money and the hub: income, prices, recruits, equipment, improvements and adaptations. Each army's own numbers are in its pack.
local W = MnB40k

local BODY = 0.35                          -- a battle's money for each enemy who died, before the pack's own factor
local SIZE = 400                           -- points of a battle that pays exactly what the pack says. Larger ones pay more, but not twice as much for twice the size.
                                           -- As the battles grow, so does what a turn brings by itself: recruits and the pack's money
local FIRST, DEARER = 0.75, 0.2            -- what the first improvement costs, times the pack's price, and how much more each after it
local POOR = 0.4                           -- the house rule "very little money"
local POOL = 30                            -- recruits who wait at most
local HUNGRY_AFTER = 1                     -- turns without a food site before your army goes hungry; with storage two more
local STORAGE = 2
local KEPT = 6                             -- adaptations a swarm can have
local EVERY_THIRD = 3                      -- battles won or lost between adaptations in a custom campaign
local EXTRA_VEHICLE = 40                   -- for one more vehicle in one battle
local TRUSTED = 4                          -- from this standing vehicles are a quarter cheaper
local UNLUCKY_KIT = 25                     -- what a find is worth to an army that uses no equipment
local EATEN_SITES, EATEN_TURNS = 4, 5       -- a place is eaten completely when an army that eats held so many of its sites for so long
local PRISONER = 4                         -- for each enemy who was wounded and brought in
local BITS = 1                             -- what a Mek wants after each battle for putting them back on
local FAVOUR = "quills_little_favour"
local OWNER_COMES = 0.5                    -- how often somebody wants back what was his
local EYE = 0.15                           -- how many of the wounded have lost an eye
local SWORD = 0.3                          -- how many families still have a sword
local ROW_BLOWS = 0.25                     -- how many guns from Mek Row are worse than others
local RARE = 20                            -- what somebody who trades for you takes for a rare piece
local MEMORIAL = 0.001                     -- morale for each name on a bigger memorial, up to a tenth

return function(C)
  local KIT, IMPROVE = W.data("kit"), W.data("campaign").improvements

  --- How many times larger than usual the battles of this act are, 1 at least.
  function C.grown(c) return math.max(1, C.battle_points(c) / SIZE) end

  -- Money. --------------------------------------------------------------------------------------------------------------
  --- Pays n, or takes it below 0. Never below nothing. An army whose money is one of its totals changes that too.
  function C.pay(c, n, why)
    n = C.round(n)
    local was = c.money
    c.money = math.max(0, was + n)
    local total = C.own(c).money_is
    if total then c.totals[total] = c.money end
    if c.money ~= was then c.changes[#c.changes + 1] = { id = total or "money", n = c.money - was, why = why or "" } end
  end
  function C.can_pay(c, n) return c.money >= C.round(n) end
  local function buy(c, n, why)
    if not C.can_pay(c, n) then return false end
    C.pay(c, -n, why)
    return true
  end
  local function factor(c) return c.options.rules.poor and POOR or 1 end

  function C.start_money(c)
    C.pay(c, C.own(c).money.start * factor(c), "What you start with")
    c.recruits, c.unfed, c.dry, c.changes = C.own(c).recruits or 6, 0, 0, {}
  end
  local function stores(c) return HUNGRY_AFTER + (C.has_built(c, "more_storage") and STORAGE or 0) end
  --- What a turn pays: the army's own, and what your sites earn.
  function C.income(c)
    local own = C.own(c).money
    local n = own.turn * C.grown(c) + C.tally(c).money
    for _, id in ipairs(C.sorted(own.per or {})) do n = n + (c.totals[id] or 0) * own.per[id] end
    if c.unfed > stores(c) then n = n * 0.75 end
    return C.round(n * factor(c))
  end
  --- Whether your army has gone without food, or its vehicles without fuel, for longer than its stores last.
  function C.is_hungry(c) return (c.hungry or 0) > c.turn or c.unfed > stores(c) end
  function C.is_dry(c) return (c.no_fuel or 0) > c.turn or c.dry > stores(c) end

  function C.money_turn(c, first)
    local food, fuel = false, false
    for _, id in ipairs(C.held(c, "you")) do
      food, fuel = food or C.tagged(id, "food") or (C.own(c).eats and C.tagged(id, "bodies")), fuel or C.tagged(id, "fuel")
    end
    local tally = C.tally(c)
    food, fuel = food or tally.has.food, fuel or tally.has.fuel
    c.unfed, c.dry = food and 0 or c.unfed + 1, fuel and 0 or c.dry + 1
    if not first and not (c.no_income and c.no_income >= c.turn) then C.pay(c, C.income(c), "Your sites") end
    if (c.owes or 0) > 0 then
      local n = math.min(c.owes, c.money)
      c.owes = c.owes - n
      C.pay(c, -n, "Growing a creature again")
    end
    local more = (C.own(c).recruits or 3) / 3 * C.grown(c) + tally.recruits
    if tally.has.allies then more = more + 2 end
    c.recruits = math.min(POOL, c.recruits + more)
    if C.own(c).eats then
      for _, id in ipairs(C.places) do
        local p = c.places[id]
        local side, n = C.majority(c, id)
        p = p or {}
        p.fed = side == "you" and n.you >= EATEN_SITES and (p.fed or 0) + 1 or 0
        if p.fed == EATEN_TURNS and not p.eaten then
          p.eaten = true
          C.say(c, "There is nothing left to eat on {place}.", { place = C.place_name(id) })
        end
      end
    end
    -- What an act or a turn brings by itself.
    if c.kit_act ~= c.act then
      c.kit_act = c.act
      for _ = 1, tally.kit do C.find_kit(c, true, "Found in a store you hold") end
      if tally.has.harrows_tithe and C.own(c).kit.extra_rations then C.find_kit(c, "extra_rations", "The harvest") end
    end
    if c.broken and c.broken[1] and C.holds(c, "the_pour") then
      local item = table.remove(c.broken, 1)
      c.stock[#c.stock + 1] = { item = item }
      C.say(c, "The foundry has repaired a piece of equipment for you: {name}.", { name = KIT.equipment[item].name }, true)
    end
    local tank = C.own(c).gets.tank
    if C.holds(c, "line_forty") and C.gives(c, "line_forty") and c.turn % C.site("line_forty").gives.tank == 0 then
      if tank then
        local new = C.join(c, tank, 1)[1]
        new.fault = C.pick(c, "money", { "slow", "loud", "thin", "jams" })
        C.say(c, "Another tank has come off Line Forty for you, and like all of them it has a fault.")
      else C.pay(c, UNLUCKY_KIT, "Line Forty") end
    end
    local engineer = C.own(c).gets.engineer
    if engineer and tally.has.engineers and c.turn % 8 == 0 then
      C.join(c, engineer, 1, { from = "gants_furnace" })
      C.say(c, "Somebody who can repair anything has come to you from {site}.", { site = C.site_name("the_ash_villages") })
    end
    C.unlock_joins(c, first)
  end

  --- What a battle pays: the pack's share for a win or a loss, and something for the enemies who died in it.
  function C.money_after(c, offer, result, won)
    local own = C.own(c)
    local size = (offer.points or SIZE) / SIZE
    local dead = result.sides and result.sides.axis and result.sides.axis.dead or 0
    local pay = (won and own.money.win or own.money.loss) * size + dead * BODY * (own.money.body or 0) * (won and 1 or 0.3)
    if won and size > 1 then pay = pay / math.sqrt(size) end
    for _, m in ipairs(offer.mods or {}) do if (m.id == "income" or m.id == "food") and m.side == "allied" then pay = pay * m.n end end
    if result.data and result.data.paid_double then pay = pay * 2 end      -- the condition the_quota
    C.pay(c, pay * factor(c), won and "The battle" or "What you brought home from the battle")
    for _, p in ipairs(c.people) do
      local kit = p.kit and own.kit[p.kit]
      if kit and kit.upkeep then C.pay(c, -kit.upkeep, "Food for " .. KIT.equipment[p.kit].name) end
      if kit and kit.once or p.kit and KIT.equipment[p.kit].once then p.kit = nil end
      if p.kit == "kustom_job" and p.kustom and p.kustom.problem == "bits_fall_off" then
        p.kustom.broken = c.money < BITS or nil
        if not p.kustom.broken then C.pay(c, -BITS, "Bits for " .. p.name .. "'s gun") end
      end
    end
    -- What people brought home: the conditions leave_nobody and nice_tanks.
    local data = result.data or {}
    c.recruits = math.min(POOL, c.recruits + (data.rescued or 0))
    if (data.prisoners or 0) > 0 then C.pay(c, data.prisoners * PRISONER * factor(c), "Prisoners") end
    for _ in ipairs(data.kept_vehicles or {}) do C.join(c, own.gets.tank, 1) end
    if own.adapts and ((offer.op and won) or (c.mode == "custom" and c.fought % EVERY_THIRD == 0)) then C.offer_adaptation(c) end
  end

  -- What a rule needs. --------------------------------------------------------------------------------------------------
  --- Tests a list of needs, all of them: site, place (one site of it), total = { id = n }, lost = n people, wins = n in a row,
  --- count = { id = n } (c.count), survived = { unit, battles }, eaten = n places, act, flag, done = { op = "win" }, captured.
  function C.meets(c, needs)
    if not needs then return true end
    if needs.site and not C.holds(c, needs.site) then return false end
    if needs.place then
      local _, n = C.majority(c, needs.place)
      if n.you == 0 then return false end
    end
    for id, n in pairs(needs.total or {}) do if (c.totals[id] or 0) < n then return false end end
    for id, n in pairs(needs.count or {}) do if (c.count[id] or 0) < n then return false end end
    if needs.lost and c.count.lost < needs.lost then return false end
    if needs.wins and (c.count.best_streak or 0) < needs.wins then return false end
    if needs.have and #C.those(c, function(p) return p.unit == needs.have and C.is_fit(c, p) end) == 0 then return false end
    if needs.act and c.act < needs.act then return false end
    if needs.flag and not c.flags[needs.flag] then return false end
    if needs.eaten and C.eaten(c) < needs.eaten then return false end
    for op, how in pairs(needs.done or {}) do if c.done[op] ~= how then return false end end
    if needs.survived then
      local unit, battles = needs.survived[1], needs.survived[2]
      if #C.those(c, function(p) return p.unit == unit and p.battles >= battles end) == 0 then return false end
    end
    return true
  end
  --- How many places an army that eats has stripped bare.
  function C.eaten(c)
    local n = 0
    for _, place in ipairs(C.places) do
      if c.places[place] and c.places[place].eaten then n = n + 1 end
    end
    return n
  end
  --- New units, once what they wait for has happened. The texts are the design's, in the same order as in the pack.
  --- quiet: those who can join from the first turn on. The page of the recruits has them all, and the first turn has enough to read.
  function C.unlock_joins(c, quiet)
    local texts = {}
    for _, j in ipairs(W.data("campaign").joins) do if j.army == c.sides.you.army then texts[#texts + 1] = j.text end end
    for i, j in ipairs(C.own(c).joins) do
      if not c.unlocked[j.units[1]] and C.meets(c, j.needs) then
        for _, unit in ipairs(j.units) do c.unlocked[unit] = true end
        if not quiet then C.say(c, "New troops can join you. " .. (texts[i] or "")) end
      end
    end
  end

  -- Recruits, care, repairs. --------------------------------------------------------------------------------------------
  --- What can be hired now: { unit, price } a body, in the order of the design.
  function C.hireable(c)
    local out, army = {}, c.sides.you.army
    for _, kind in ipairs({ "units", "vehicles" }) do
      local found = {}
      for id, u in pairs(W.data(kind)) do
        if u.army == army and u.cost and (not u.reinforcement or c.unlocked[id]) then found[#found + 1] = u end
      end
      table.sort(found, function(a, b) return a.nr < b.nr end)
      for _, u in ipairs(found) do out[#out + 1] = { unit = u.id, price = C.price(c, u.id), vehicle = kind == "vehicles" or nil } end
    end
    return out
  end
  -- What some of them wait for, in a few words: a number in c.count, or a flag.
  local WAITS = {
    fire_seen = "After you have faced fire %d times", scout_wins = "After %d wins with Lictors", vehicles_killed = "After destroying %d of the enemy's vehicles", nodes_sniped = "After a sniper has killed a synapse creature",
    psykers_killed = "After eating %d psykers", tunnels_used = "After you have used tunnels %d times", norn_grown = "Has to be grown over a whole act", kernel_friend = "If you get on with Da Kernel",
  }
  --- What can't be hired yet, in the design's order: { unit, short = what it takes in a few words, or nil, text = the design's sentence }.
  function C.not_yet(c)
    local texts, out = {}, {}
    for _, j in ipairs(W.data("campaign").joins) do if j.army == c.sides.you.army then texts[#texts + 1] = j.text end end
    for i, j in ipairs(C.own(c).joins) do
      local needs, short = j.needs or {}, nil
      if needs.place then short = "From " .. C.place_name(needs.place)
      elseif needs.site then short = "From " .. C.site_name(needs.site)
      elseif needs.lost then short = ("After you have lost %d people. So far: %d"):format(needs.lost, c.count.lost)
      elseif needs.wins then short = ("After %d wins in a row"):format(needs.wins)
      elseif needs.survived and needs.survived[2] > 0 then short = ("After a %s has survived %d battles"):format(C.unit(needs.survived[1]).name, needs.survived[2])
      elseif needs.eaten then short = "After you have eaten a place completely" end
      for id, n in pairs(needs.count or {}) do short = WAITS[id] and WAITS[id]:format(n) end
      short = short or WAITS[needs.flag or ""]
      for unit, to in pairs(C.own(c).turns_into or {}) do if C.has(j.units, to[1]) then short = ("From a %s that survives %d battles"):format(C.unit(unit).name, to[2]) end end
      for _, t in ipairs(C.totals(c)) do
        if needs.total and needs.total[t.id] then short = ("%s: you need %d and have %d"):format(t.name, needs.total[t.id], math.floor(c.totals[t.id] or 0)) end
      end
      for _, unit in ipairs(j.units) do
        if not c.unlocked[unit] and C.unit(unit) and C.unit(unit).cost then out[#out + 1] = { unit = unit, short = short, text = texts[i] } end
      end
    end
    return out
  end
  function C.price(c, unit)
    local u, prices = C.unit(unit), C.own(c).prices
    local n = u.cost * (W.data("vehicles")[unit] and prices.vehicle or prices.body)
    if c.half_price and C.has(c.half_price, unit) then n = n / 2 end
    if W.data("vehicles")[unit] and (c.totals.standing or 0) >= TRUSTED then n = n * 0.75 end
    return math.max(1, C.round(n))
  end
  --- Hires n of a unit. They come from the recruits that are waiting; vehicles don't.
  function C.hire(c, unit, n)
    local u, vehicle = C.unit(unit), W.data("vehicles")[unit] ~= nil
    if not u or u.army ~= c.sides.you.army or not u.cost or (u.reinforcement and not c.unlocked[unit]) then return false end
    if (c.pool_closed or 0) >= c.turn then return false end
    local places = C.own(c).broods and u.follows and 0.25 or 1
    if not vehicle and c.recruits < n * places then return false end
    if not buy(c, C.price(c, unit) * n, "Recruits") then return false end
    if not vehicle then c.recruits = c.recruits - n * places end
    local home = C.recruits_from(c)
    C.join(c, unit, n, { from = not vehicle and not C.own(c).broods and home or nil, rank = C.has_built(c, "better_training") and 2 or nil })
    return true
  end
  --- The place that recruits come from now: one you hold where people live.
  function C.recruits_from(c)
    local out = {}
    for _, id in ipairs(C.held(c, "you")) do if C.tagged(id, "people") then out[#out + 1] = C.place_of(id) end end
    return C.pick(c, "people", out)
  end
  --- Pays for somebody to be fit again at once. Vehicles are repaired for the same price.
  function C.treat(c, id)
    local p = C.person(c, id)
    if not p or p.state ~= "wounded" or p.growing or not buy(c, C.own(c).prices.heal, "Care for " .. p.name) then return false end
    p.back = c.turn
    p.state = "fit"
    return true
  end
  --- What it costs you to dig in. Some regiments ask nothing for it.
  function C.fortify_price(c)
    local you = c.sides.you
    local rule = (W.armies[you.army].origins or {})[you.origin]
    return rule and rule.digs_free and 0 or C.own(c).prices.fortify
  end
  --- Digs in at one of your sites: more troops there, and better cover for them.
  function C.fortify(c, site)
    local s = c.sites[site]
    if not C.holds(c, site) or s.fortified or not buy(c, C.fortify_price(c), "Fortifications") then return false end
    s.fortified, s.garrison = true, s.garrison + 50
    return true
  end
  C.EXTRA_VEHICLE = EXTRA_VEHICLE
  --- One more vehicle or monster than usual, for the next battle.
  function C.one_more(c)
    if not buy(c, EXTRA_VEHICLE, "One more vehicle") then return false end
    C.later(c, { id = "vehicle", n = 1, text = "You paid for one more vehicle." }, { why = "Paid for" })
    return true
  end

  -- Equipment. ----------------------------------------------------------------------------------------------------------
  local function foreign(c)
    local out = {}
    for id, e in pairs(KIT.equipment) do if e.army and e.army ~= c.sides.you.army and id ~= FAVOUR and C.works(id) then out[#out + 1] = id end end
    table.sort(out)
    return out
  end
  --- What can be bought: { item, price, needs } with `open` when you have what it takes.
  function C.shop(c)
    local out, tally = {}, C.tally(c)
    local list = {}
    for id in pairs(C.own(c).kit) do if C.works(id) then list[#list + 1] = KIT.equipment[id] end end
    table.sort(list, function(a, b) return a.nr < b.nr end)
    for _, item in ipairs(list) do
      local rule = C.own(c).kit[item.id]
      if rule.price then
        out[#out + 1] = { item = item.id, price = C.round(rule.price * tally.equipment), open = C.meets(c, rule.needs) and not (c.squigs_closed and rule.closes) }
      end
    end
    -- One rare thing an act from somebody who trades for you.
    local trader = c.trader and C.person(c, c.trader.id)
    if trader and c.trader.sold ~= c.act then
      local list = foreign(c)
      out[#out + 1] = { item = list[(c.seed + c.act * 7) % #list + 1], price = RARE, open = true, trader = trader.name }
    end
    if tally.has.market and c.market_sold ~= c.act and next(C.own(c).kit) then
      local list = foreign(c)
      out[#out + 1] = { item = list[(c.seed + c.act * 7 + 3) % #list + 1], price = RARE, open = true, trader = "somebody in Slagside", market = true }
    end
    return out
  end
  function C.buy(c, item)
    for _, e in ipairs(C.shop(c)) do
      if e.item == item and e.open and buy(c, e.price, KIT.equipment[item].name) then
        c.stock[#c.stock + 1] = { item = item }
        if e.market then c.market_sold = c.act elseif e.trader then c.trader.sold = c.act end
        -- What needs one of your own takes him with it.
        local own = C.own(c).kit[item]
        local taken = own and own.needs and own.needs.have
        if taken then C.part_with(c, C.those(c, function(p) return p.unit == taken and C.is_fit(c, p) end)[1]) end
        return true
      end
    end
    return false
  end
  --- Whether a piece of equipment is for somebody like him. The pack says who can't have it, or who are the only ones.
  function C.kit_fits(c, item, p)
    local rule = C.own(c).kit[item] or {}
    local cars = (C.rules(KIT.equipment[item].army).kit[item] or rule).cars
    if p.vehicle and not cars or cars == "only" and not p.vehicle then return false end
    if item == "kustom_job" and W.kustom and not W.kustom.takes(p.unit) then return false end
    return not p.n and not C.has(rule.never, p.unit) and (not rule.only or C.has(rule.only, p.unit) ~= nil)
  end
  --- Gives a piece of the store to somebody. What he had goes back.
  function C.equip(c, index, id)
    local p, e = C.person(c, id), c.stock[index]
    if not p or not e or not C.kit_fits(c, e.item, p) then return false end
    table.remove(c.stock, index)
    if p.kit then c.stock[#c.stock + 1] = { item = p.kit, owner = p.kit_owner } end
    p.kit, p.kit_owner = e.item, e.owner
    -- What the Mek does to his gun he does once: with another try it would come out the same.
    if e.item == "kustom_job" and W.kustom then 
      p.kustom = p.kustom or W.kustom.draw(p.unit, function(n) return C.roll(c, "money", n) end, true)
      if C.holds(c, "mek_row") and not p.vehicle and C.chance(c, "money", ROW_BLOWS) then p.kustom.problem = "might_blow_up" end
    end
    return true
  end
  --- What a battle did to what he carries. marks: what the battle says of him.
  function C.kit_after(c, p, marks)
    if marks.saved then
      if p.kit == "lucky_medal" then
        p.kit, c.broken = nil, c.broken or {}
        c.broken[#c.broken + 1] = "lucky_medal"
      else C.lose_trait(p, "lucky") end
    end
    if marks.spent and p.kit == "somebodys_teef" then
      p.kit = nil
      if C.chance(c, "money", OWNER_COMES) then
        C.later(c, { id = "waves", n = 1, side = "axis", text = "They have come for the teef that " .. p.name .. " has spent." }, { why = "Somebody's Teef" })
        C.say(c, "The owner of the teef that {name} spent is looking for him.", { name = p.name })
      end
    end
  end
  --- He was wounded, and it may have been an eye. Camp Mercy has another one for him.
  function C.eye_lost(c, p)
    if C.own(c).kit.bionic_eye and C.holds(c, "camp_mercy") and C.gives(c, "camp_mercy") and C.kit_fits(c, "bionic_eye", p) and C.chance(c, "money", EYE) then
      p.kit = "bionic_eye"
      C.say(c, "{name} has lost an eye, and Camp Mercy has given him a new one.", { name = p.name })
    end
  end
  function C.family_sword(c, p)
    local rule = C.own(c).kit.old_family_sword
    if rule and p.rank >= 3 and p.battles > 0 and not p.kit and not p.character and rule.only and C.has(rule.only, p.unit) and C.chance(c, "money", SWORD) then
      p.kit = "old_family_sword"
      C.say(c, "{name}'s family has sent him the old sword, because he's been promoted.", { name = p.name }, true)
    end
  end
  --- When a Runtherd dies, the next one makes a ring out of his teeth.
  function C.ring_of_teeth(c, dead)
    local rule = C.own(c).kit.gob_ring
    if not rule or not C.has(rule.only, dead.unit) then return end
    local heir = C.those(c, function(p) return C.has(rule.only, p.unit) and not p.kit end)[1]
    if heir then
      heir.kit = "gob_ring"
      C.say(c, "{name} has made a ring out of {other}'s teeth.", { name = heir.name, other = dead.name }, true)
    end
  end
  --- A piece is found: the one named, or true for one of your army's, or "foreign" for another army's. who: something for him, if there is.
  function C.find_kit(c, what, why, owner, who)
    if not next(C.own(c).kit) then
      C.pay(c, UNLUCKY_KIT, why)
      return
    end
    local item = what
    if not KIT.equipment[what] then
      local list = {}
      for id, e in pairs(KIT.equipment) do
        if e.army and (what == "foreign") ~= (e.army == c.sides.you.army) and C.works(id) and not (what == "foreign" and id == FAVOUR) then list[#list + 1] = id end
      end
      table.sort(list)
      local his = {}
      for _, id in ipairs(who and list or {}) do if C.kit_fits(c, id, who) and id ~= FAVOUR then his[#his + 1] = id end end
      item = C.pick(c, "money", his[1] and his or list)
    end
    -- Quill's favour is a piece of another army's, and somebody will miss it.
    if item == FAVOUR then
      item = C.pick(c, "money", foreign(c))
      if C.chance(c, "money", OWNER_COMES) then C.due(c, 2 + C.roll(c, "money", 5), "someone_offers_weapon_obviously", "owner", { item = item, name = KIT.equipment[item].name }) end
      C.say(c, "{favour}: {name}. It belonged to somebody in another army.", { favour = KIT.equipment[FAVOUR].name, name = KIT.equipment[item].name })
    end
    c.stock[#c.stock + 1] = { item = item, owner = owner }
    C.say(c, "You have a new piece of equipment: {name}.", { name = KIT.equipment[item].name }, true)
    return item
  end
  --- Takes a piece away again, from the store or from whoever has it.
  function C.lose_kit(c, item)
    for i, e in ipairs(c.stock) do
      if e.item == item then return table.remove(c.stock, i) end
    end
    for _, p in ipairs(c.people) do
      if p.kit == item then p.kit, p.kit_owner = nil, nil return true end
    end
  end

  -- The hub. ------------------------------------------------------------------------------------------------------------
  --- The improvements of your army: { id, name, price, built, damaged }.
  function C.improvements(c)
    local out, own, had = {}, C.own(c), #C.sorted(c.improvements)
    for _, id in ipairs(C.sorted(IMPROVE)) do
      local i = IMPROVE[id]
      if not i.armies or C.has(i.armies, c.sides.you.army) then
        local built = c.improvements[id]
        local price = own.prices.improvement * (built == "damaged" and 0.4 or FIRST + DEARER * had)
        out[#out + 1] = { id = id, nr = i.nr, name = own.improvements and own.improvements[id] or i.name, price = C.round(price), built = built == true, damaged = built == "damaged" }
      end
    end
    table.sort(out, function(a, b) return a.nr < b.nr end)
    return out
  end
  --- Builds one, or repairs it.
  function C.improve(c, id)
    for _, i in ipairs(C.improvements(c)) do
      if i.id == id and not i.built and buy(c, i.price, i.name) then
        c.improvements[id] = true
        return true
      end
    end
    return false
  end
  function C.has_built(c, id) return c.improvements[id] == true end
  --- The hub was attacked and not held: something breaks and stays broken until it's repaired.
  function C.hub_damaged(c)
    local built = {}
    for _, id in ipairs(C.sorted(c.improvements)) do if c.improvements[id] == true then built[#built + 1] = id end end
    local id = C.pick(c, "money", built)
    if id then
      c.improvements[id] = "damaged"
      C.say(c, "Something in your hub was destroyed: {name}. It has to be repaired.", { name = IMPROVE[id].name })
    end
    if not C.omega_safe(c) then C.pay(c, -math.floor(c.money / 4), "Taken from your hub") end
  end

  --- What your hub, your standing with command and your people change in every battle.
  function C.standing_mods(c, offer)
    local out, rules = {}, c.options.rules
    local function add(id, n, why, side, more)
      local m = { id = id, n = n, side = side or "allied", why = why }
      for k, v in pairs(more or {}) do m[k] = v end
      out[#out + 1] = m
    end
    local own = C.own(c)
    if C.has_built(c, "second_landing_craft_or_ramp") then add("reserves", -40, "Your second landing craft") end
    if C.has_built(c, "bigger_memorial") and #c.dead > 0 then add("morale", 1 + math.min(0.1, #c.dead * MEMORIAL), "The names on the memorial") end
    -- Losses weigh on everybody for a battle, less with somewhere to unwind.
    local lost = c.count.last_lost or 0
    if lost >= 8 and not own.fearless and not c.buried then
      add("morale", C.has_built(c, "somewhere_to_unwind") and 0.96 or 0.9, "Your losses in the last battle")
    end
    for _, t in ipairs(own.totals) do
      if t.mods and c.totals[t.id] then for _, m in ipairs(t.mods) do
        local n = c.totals[t.id]
        local meets = (not m.act or c.act >= m.act) and (not m.eater or offer.against and C.side(c, offer.against).eats) and n >= (m.from or 0) and n <= (m.to or n)
        local value = m.per and C.round(n * m.per) or m.n
        if meets and value ~= 0 then add(m.id, value, t.text, m.side, { unit = m.unit and C.unit_id(c, m.unit, m.side) }) end
      end end
    end
    if c.child then add("morale", 1.04, "The child on your ship") end
    if rules.no_cards then add("no_cards", true, "House rule") add("no_cards", true, "House rule", "axis") end
    if rules.no_reserves then add("no_reserves", true, "House rule") add("no_reserves", true, "House rule", "axis") end
    if rules.winter then add("condition", "hard_frost", "House rule") end
    for _, m in ipairs(C.rival_mods(c, offer)) do out[#out + 1] = m end
    return out
  end

  -- Adaptations. --------------------------------------------------------------------------------------------------------
  --- Two of a pair to choose from, and a third when something has been taken apart for it. c.adapting holds them.
  function C.offer_adaptation(c)
    local pairs_left = {}
    for _, a in pairs(KIT.adaptations) do
      if not C.has(c.adaptations, a.id) and C.works(a.id) then
        pairs_left[a.pair] = pairs_left[a.pair] or {}
        table.insert(pairs_left[a.pair], a.id)
      end
    end
    local nr = {}
    for _, n in ipairs(C.sorted(pairs_left)) do if #pairs_left[n] == 2 then nr[#nr + 1] = n end end
    local n = C.pick(c, "money", nr)
    if not n then return end
    table.sort(pairs_left[n])
    c.adapting = pairs_left[n]
    if (c.adapt_more or 0) > 0 and #nr > 1 then
      local other = C.pick(c, "money", nr)
      if other ~= n then
        table.sort(pairs_left[other])
        c.adapting[3], c.adapt_more = pairs_left[other][1], c.adapt_more - 1
      end
    end
  end
  --- Takes one of them. With six already, one of those has to go.
  function C.adapt(c, id, drop)
    if not C.has(c.adapting, id) then return false end
    if #c.adaptations >= KEPT then
      local i = C.has(c.adaptations, drop)
      if not i then return false end
      table.remove(c.adaptations, i)
    end
    c.adaptations[#c.adaptations + 1], c.adapting = id, nil
    return true
  end
end
