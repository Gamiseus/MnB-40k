-- In a place: whether they let you in, the market, the bar, and what each place has that no other has.
-- f.here = { place, day, out = why you aren't let in, recruits, bar = { ids }, jobs, ships, deal, did } while you lie there.
return function(F, C)
  local FRESH = 3                                       -- days after which a port has other people in it
  local BAR, OWN_BAR = 0.38, 0.95                       -- how likely somebody worth meeting sits in the bar
  local SEARCHED, FINE = 0.22, 0.5                      -- how often customs look, and what they ask for what they find
  local HATED, WANTED = -45, -60                        -- opinions of a place, and of whoever owns it, that keep you out
  local INFO = 25

  local function here(f) return f.here and f.world.places[f.here.place] end
  local function inside(f) return f.here ~= nil and not f.here.out end
  F.inside = inside
  function F.at_yard(f) return inside(f) and F.PLACES[f.here.place] ~= nil and F.PLACES[f.here.place].dock == "ships" end
  function F.never_again(f, id) return f.flags["never_" .. id] == true end
  --- A place that wasn't on your map.
  function F.show_place(f, id)
    local p = f.world.places[id]
    if not p.hidden then return end
    p.hidden = nil
    F.say(f, "{place} is on your map now.", { place = F.place_name(f, id) })
  end
  function F.wanted(f, faction) return F.FACTIONS[faction] ~= nil and F.FACTIONS[faction].law == true and (f.opinion[faction] or 0) <= WANTED end
  --- Why a place won't let you in, in words, or nil.
  function F.kept_out(f, id)
    local p, rule = f.world.places[id], F.PLACES[id] or {}
    if not p.owner or p.owner == "yours" or f.holds[id] then return nil end
    if F.reward(f, "pask") then return nil end
    if (f.banned[id] or 0) > f.turn then return "You're banned here." end
    if (f.opinion[id] or 0) <= HATED then return "They know you here, and they don't want you." end
    if F.wanted(f, p.owner) then return "You're wanted here." end
    if f.realm and F.map.at_war(f.world, "yours", p.owner) or f.oath and F.map.at_war(f.world, f.oath.faction, p.owner) then return "You're at war with whoever holds this place." end
    -- Slip works on every ship.
    if F.ship_rule(f).ork and not rule.orks and id ~= "slip" and (f.ship.look or 0) <= f.turn then return "Nobody here lets an Ork ship dock." end
    if rule.orks and id ~= F.EMBASSY and f.sides.you.army ~= "orks" and not F.ship_rule(f).ork and (f.opinion[p.owner] or 0) < 10 then return "The Orks here shoot at whoever isn't one." end
  end

  -- Arriving and leaving. -----------------------------------------------------------------------------------------------
  local function people_of(f, id)
    local p, out = f.world.places[id], {}
    out.recruits = F.recruits_at(f, id)
    if (p.people >= 4 or F.SPECIAL[id]) and p.owner and not p.siege then
      if F.chance(f, "bar", 0.5) then
        local unit = F.pick(f, "bar", F.PLACES[id] and F.PLACES[id].orks and { "nob", "kommando", "loota" } or { "cadian", "sergeant", "ratling", "kasrkin", "ogryn", "krieg", "heavy_bolter" })
        out.recruits[#out.recruits + 1] = { unit = unit, n = F.roll(f, "bar", 3), rank = 2, merc = true, price = C.round(C.unit(unit).cost * 7), of = "free" }
      end
      out.bar = {}
      local unmet = F.unmet(f)
      if F.chance(f, "bar", f.businesses.bar and f.businesses.bar.place == id and OWN_BAR or BAR) then out.bar[1] = F.pick(f, "bar", unmet) end
    end
    if F.PLACES[id] and F.PLACES[id].dock == "ships" then
      out.ships = {}
      local kinds = C.sorted(F.SHIPS)
      for _ = 1, 3 do
        local kind = F.pick(f, "bar", kinds)
        if (kind == "ork_lander") == (F.PLACES[id].orks == true) then out.ships[#out.ships + 1] = { kind = kind, stolen = id == "slip" or nil } end
      end
      if F.PLACES[id].orks then out.ships[#out.ships + 1] = { kind = "ork_lander" } end
    end
    out.jobs = p.owner and F.make_jobs(f, id) or {}
    return out
  end
  function F.arrive_at(f, id)
    local p, seen = f.world.places[id], f.seen[id]
    if not seen or f.turn - seen.day >= FRESH then
      seen = people_of(f, id)
      seen.day = f.turn
      f.seen[id] = seen
    end
    f.here = seen
    f.here.place, f.here.out, f.here.deal, f.here.did = id, F.kept_out(f, id), nil, nil
    f.arrived = true
    F.unmod(f, "cables")
    if not p.owner and id ~= "watchpost_iona" and id ~= F.HULK and id ~= F.LAMENT then return end
    -- Without a dock you have to send people down, unless the ship can land.
    if p.remote and not F.ship_rule(f).land and not F.has_room(f, "lander_bay") then
      f.busy = F.World.now(f.world) + 0.5
      F.hull(f, -2)
    end
    if id == F.LAMENT then F.think(f, "inquisition", -6) end
    if not f.here.out then
      F.deliver(f)
      F.free_food(f, id)
      -- Important people invite whoever has a ship like that.
      if F.ship_rule(f).rich and F.ruler(f, id) then F.think(f, F.ruler(f, id), 1) end
      local law = p.owner and F.FACTIONS[p.owner].law
      local look = SEARCHED * F.times(f, "searches") * (F.ship_rule(f).quiet and not f.flags.hauler_known and 0.15 or 1) * (F.has_mod(f, "listed") and 2.5 or 1) * (1 - 0.06 * F.skill(f, "stealth"))
      if law and F.chance(f, "customs", look) then F.search(f, p.owner) end
      if f.flags.live_squigs and id == F.EMBASSY then
        F.pay(f, f.flags.live_squigs * 50, "Squigs")
        f.flags.live_squigs = nil
      end
      if not F.stops(f) and f.turn > 3 and F.chance(f, "events", 0.25) then F.draw_event(f, F.MEMORY, true) end
    end
  end
  function F.free_food(f, id)
    if id == "little_harrow" and f.flags.harrow_fed and f.world.places[id].owner then
      local want = math.floor(F.eats(f) * 14 - (f.ship.cargo.grain or 0))
      if want > 0 then
        F.load(f, "grain", want)
        F.say(f, "The farmers of Little Harrow have filled your kitchen, and won't hear of money.")
      end
    end
  end
  --- Goes in although nobody wants you there. false when you were seen.
  function F.sneak(f)
    if not f.here or not f.here.out then return true end
    if f.here.tried == f.turn then return false end
    f.here.tried = f.turn
    if F.chance(f, "customs", 0.3 + 0.07 * F.skill(f, "stealth") + 0.05 * F.job_skill(f, "scout") - math.min(0.2, #F.crew(f) / 300)) then
      f.here.out = nil
      F.deliver(f)
      return true
    end
    local owner = here(f).owner
    if F.wanted(f, owner) then F.arrest(f, owner) else
      F.pay(f, -math.min(f.money, 80), "A fine")
      F.say(f, "You were seen, and had to pay to get back to your ship.")
    end
    return false
  end
  function F.leave(f)
    local id, did = f.here.place, f.here.did
    local p = f.world.places[id]
    if not did and not f.here.out and p.people >= 10 and F.PLACES[id].dock ~= "ships" then F.deed(f, "landed") end
    if f.bodies > 0 and not F.has_room(f, "cold_store") and f.turn - (f.fought or 0) > 12 then F.deed(f, "left_dead") f.bodies = 0 end
    f.here = nil
  end
  local function did(f) f.here.did = true end
  F.did = did

  --- Somebody searches the ship. by: a faction. What he finds is gone, and costs you.
  function F.search(f, by)
    local found, worth = F.found_cargo(f), 0
    for key, n in pairs(found) do
      if type(key) == "string" then worth = worth + n * F.GOODS[key].price F.load(f, key, -n) end
    end
    for _, id in ipairs(found) do
      worth = worth + 150
      F.job_changes(f, id, "fail")
    end
    if worth > 0 then
      F.pay(f, -math.min(f.money, worth * FINE), "A fine")
      F.think(f, by, -8)
      if F.ship_rule(f).quiet then f.flags.hauler_known = true end
      F.say(f, "They searched the ship and found what they were looking for.")
    else F.think(f, by, 1) end
    if by == "inquisition" and (F.who(f, "wick") or F.who(f, "psyker")) and F.chance(f, "customs", 0.35 - 0.03 * F.skill(f, "talking")) then
      F.say(f, "The Inquisitor has found out about the psyker in your crew.")
      F.arrest(f, by)
    end
    return worth > 0
  end

  -- The market. ---------------------------------------------------------------------------------------------------------
  local function better(f) return 0.012 * F.skill(f, "trade") + 0.014 * F.job_skill(f, "quartermaster") end
  local function factor(f, good, buys)
    local n = (buys and 1 - better(f) or 1 + better(f)) * (f.here.deal and (buys and f.here.deal or 2 - f.here.deal) or 1)
    local mod = F.times(f, "prices") * (F.has_mod(f, "at_" .. f.here.place) and 0.9 or 1)
    n = buys and n * mod or n * (2 - mod)
    if buys and good == "weapons" and F.reward(f, "garrick_stile") then n = n * 0.5 end
    -- What isn't allowed is sold under the table where there's a law, for more.
    if not buys and F.GOODS[good].bad and here(f).owner and F.FACTIONS[here(f).owner].law then n = n * 1.35 end
    return n
  end
  --- What n of a good cost, or bring with n below 0.
  function F.quote(f, good, n)
    if not inside(f) or not here(f).owner then return nil end
    local sum, really = F.map.quote(f.world, f.here.place, good, n)
    return C.round(sum * factor(f, good, n > 0)), really
  end
  function F.buy(f, good, n)
    if not inside(f) or here(f).siege and here(f).owner ~= "yours" and not f.here.ran then return 0 end
    n = math.floor(math.min(n, F.space(f) / (F.GOODS[good].size or 1)))
    local cost, really = F.quote(f, good, n)
    while cost and cost > f.money and n > 0 do
      n = math.min(n - 1, math.floor(n * f.money / cost))
      cost, really = F.quote(f, good, n)
    end
    if n < 1 or not cost or really < 1 then return 0 end
    F.map.trade(f.world, f.here.place, good, n)
    F.pay(f, -cost, F.GOODS[good].name)
    f.costs = f.costs or {}
    local have = f.ship.cargo[good] or 0
    f.costs[good] = ((f.costs[good] or 0) * have + cost) / (have + really)
    F.load(f, good, really)
    did(f)
    return really, cost
  end
  function F.sell(f, good, n)
    n = math.floor(math.min(n, f.ship.cargo[good] or 0))
    local gain = n > 0 and F.quote(f, good, -n)
    if not gain then return 0 end
    local place = here(f)
    local starving = place.hungry > 0 and F.GOODS[good].food
    F.map.trade(f.world, f.here.place, good, -n)
    F.pay(f, gain, F.GOODS[good].name)
    F.load(f, good, -n)
    local won = gain - (f.costs and f.costs[good] or gain / n) * n
    f.count.traded = f.count.traded + math.max(0, won)
    F.gain(f, math.max(0, won) / 25)
    F.think(f, f.here.place, math.min(5, n * (starving and 0.4 or 0.04)))
    place.rich = math.min(2, place.rich + n * 0.0008)
    if won > 60 then F.active(f) F.deed(f, "traded") F.fame(f, math.min(3, won / 200)) end
    if starving and n >= 8 then F.fame(f, 3) F.say(f, "{place} was hungry, and you brought food. People will remember that.", { place = F.place_name(f, f.here.place) }) end
    did(f)
    return n, gain
  end
  --- Gives something away: food for the hungry, weapons for the garrison.
  function F.give(f, good, n)
    if not inside(f) then return 0 end
    n = F.load(f, good, -n)
    local place = here(f)
    place.stock[good] = (place.stock[good] or 0) + n
    if good == "weapons" then place.troops = place.troops + n * 5 elseif good == "ammunition" then place.troops = place.troops + n * 2.5 end
    F.think(f, f.here.place, math.min(25, n * F.GOODS[good].price / 40 * (place.hungry > 0 and 2 or 1)))
    F.honour(f, math.min(4, n * 0.2))
    F.fame(f, math.min(5, n * 0.2))
    if n >= 3 then F.deed(f, "gave_away") end
    if f.here.place == "the_teeth" and F.opinion(f, "the_teeth") >= 20 and not F.party(f).map then
      F.party(f).map = true
      F.say(f, "Granny Wyck has drawn you a map of the mines. You can fly straight through now, and nobody can follow you.")
    end
    did(f)
    return n
  end
  --- Once in each port: better prices, or worse ones when they've had enough of you.
  function F.haggle(f)
    if not inside(f) or f.here.deal then return false end
    F.deed(f, "haggled")
    f.here.deal = F.chance(f, "customs", 0.45 + 0.05 * F.skill(f, "talking") + 0.05 * F.job_skill(f, "talker")) and 0.93 or 1.05
    return f.here.deal < 1
  end
  --- Fills the tank and buys food for so many days: what a page's "the usual" does.
  function F.restock(f, days)
    if not inside(f) or not here(f).owner then return end
    local missing = math.floor(F.tank(f) - f.ship.fuel)
    if missing > 0 then
      local cost, n = F.quote(f, "fuel", missing)
      if f.here.place == "gants_furnace" then cost = cost / 2 end
      if n > 0 and cost > f.money then n, cost = math.floor(n * f.money / cost), f.money end
      if n > 0 then
        F.map.trade(f.world, f.here.place, "fuel", n)
        F.pay(f, -cost, "Fuel")
        f.ship.fuel = f.ship.fuel + n
      end
    end
    local left = F.food_left(f)
    local want = math.ceil((days - left) * F.eats(f))
    local kinds = {}
    for _, g in ipairs({ "grain", "biscuit", "grox" }) do if (here(f).stock[g] or 0) > 2 then kinds[#kinds + 1] = g end end
    for i, g in ipairs(kinds) do
      if want > 0 then want = want - F.buy(f, g, math.ceil(want * (g == "grain" and #kinds > 1 and 0.65 or 1 / (#kinds - i + 1)))) end
    end
  end
  --- The best bargain from here, as anybody in a port could tell you who knows the prices there.
  function F.bargain(f, room, purse)
    if not inside(f) or not here(f).owner then return nil end
    return F.map.bargain(f.world, f.here.place, room or F.space(f), purse or f.money, function(p)
      return p.owner ~= nil and F.kept_out(f, p.id) == nil and (f.seen[p.id] or f.flags.all_prices or F.has_room(f, "vox_room") or not p.remote)
    end)
  end

  -- The bar. ------------------------------------------------------------------------------------------------------------
  function F.take_on(f, id)
    if not inside(f) or not C.has(f.here.bar, id) then return false end
    local price = F.companion_price(id)
    if f.money < price then return false, "He wants something in advance, and you don't have it." end
    local p = F.companion_joins(f, id)
    if not p then return false, "There's no bunk left." end
    F.pay(f, -price, p.name)
    f.here.bar = {}
    did(f)
    return true
  end
  --- The round you buy before a word is said: something true, as a line and as data for the map.
  function F.ask(f)
    if not inside(f) or f.money < INFO then return nil end
    F.pay(f, -INFO, "A round")
    did(f)
    local w, told = f.world, {}
    if w.places.the_quiet_moon.hidden and f.turn > 30 and F.chance(f, "bar", 0.06) then F.show_place(f, "the_quiet_moon") end
    if f.turn >= F.INVASION and F.chance(f, "bar", 0.3) then F.reveal(f) f.flags.knows_swarm = f.turn + 20 end
    for _, p in ipairs(F.map.parties(w, function(q) return q.kind == "army" and q.goal and q.goal.place end)) do
      told[#told + 1] = { text = "{who} are marching on {place}.", who = F.faction_name(f, p.faction), place = p.goal.place }
    end
    for _, j in ipairs(f.jobs) do if j.hidden then told[#told + 1] = { text = "The man you're looking for is on {place}.", place = j.to, job = j.id } end end
    local best = F.map.bargain(w, f.here.place, 40)
    if best then told[#told + 1] = { text = "{good} sells well on {place}.", good = F.GOODS[best.good].name, place = best.place } end
    for _, p in ipairs(F.map.places(w, function(q) return q.hungry > 2 end)) do told[#told + 1] = { text = "They're starving on {place}.", place = p.id } end
    local one = F.pick(f, "bar", told)
    if not one then return nil end
    if one.job then F.job(f, one.job).hidden = nil end
    F.say(f, one.text, { who = one.who, good = one.good, place = F.place_name(f, one.place) }, true)
    return one
  end
  --- A speech: what you say to new people, or to those you have. "soon": the war will be over soon. "easy": it's an easy life.
  function F.speech(f, what)
    if f.flags.speech and f.flags.speech > f.turn then return false end
    f.flags.speech = f.turn + 20
    if what == "soon" then F.mood(f, "The war will be over soon", 6, 12) F.deed(f, "short_war")
    elseif what == "easy" then F.mod(f, "hire", 1.4, 20) F.deed(f, "lied_to_recruits")
    else F.mood(f, "You told them how things are", 3, 15) F.deed(f, "told_truth") end
    return true
  end

  -- What only one place has. Each: { id, name, text, price, can = f(f) -> true or why not, run = f(f) }. ----------------------
  local function once(flag) return function(f) return not f.flags[flag] or "You've done that." end end
  local function likes(id, n) return function(f) return F.opinion(f, id) >= n or "They don't know you well enough." end end
  local S = {}
  F.SPECIAL = S
  S.vesper_ix = {
    {
      id = "captain_lend", name = "Lend the ore ship's captain six people", text = "She's looking for a crew. The ship comes home whole, and she remembers you.",
      can = function(f) return f.turn < F.ORE_SHIP - 30 and not f.flags.captain and (#F.fit(f) > 7 or "You don't have six people to spare.") or "She isn't here." end,
      run = function(f) f.flags.captain = "helped" F.desert(f, 6, "they sail with the ore ship") F.think(f, "vesper", 12) F.effect(f, { later = { { F.ORE_SHIP - f.turn, { money = 900, fame = 30, say = "The ore ship has docked at Vesper, and its captain has sent you a share." } } } }) end,
    },
    {
      id = "captain_warn", name = "Tell the ore ship's captain not to go", text = "If she believes you, nobody hears the call for help, and the swarm needs longer to find its way.",
      can = function(f) return f.turn < F.ORE_SHIP - 30 and not f.flags.captain or "She isn't here." end,
      run = function(f)
        if F.chance(f, "luck", 0.35 + 0.08 * F.skill(f, "talking") + 0.08 * F.job_skill(f, "talker")) then
          f.flags.captain, f.war.eats = "warned", f.war.eats + 45
          F.say(f, "She has turned round, and is looking for other work.")
        else f.flags.captain = "laughed" F.say(f, "She laughs, and buys you a drink.") end
      end,
    },
  }
  S.bridle = {
    { id = "hand_over", name = "Hand over your prisoners", text = "The wardens pay for whoever fought against the Imperium.", can = function(f) return #f.prisoners > 0 or "You have no prisoners." end, run = function(f) F.sell_prisoners(f) end },
    {
      id = "buy_out", name = "Buy somebody's freedom", text = "The wardens are easy to talk to when they're alone.", price = 220, can = function(f) return F.taken(f, "bridle") ~= nil or "None of yours is in here." end,
      run = function(f) F.set_free(f, F.taken(f, "bridle")) end,
    },
  }
  S.gants_furnace = { { id = "tank", name = "Fuel straight from the refinery", text = "It costs half of what others pay.", can = function() return true end, run = function(f) F.restock(f, 0) end } }
  S.saint_orlans_rest = {
    { id = "bury", name = "Bury your dead", text = "Among the soldiers of every war there has been here.", can = function(f) return f.bodies > 0 or "Nobody needs a grave." end, run = function(f) F.bury(f) F.honour(f, 2) end },
    { id = "bless", name = "Have the ship blessed", text = "Your crew sleeps better. Orks don't care.", price = 60, can = function(f) return F.orks(f) < 0.5 or "Not with this crew." end, run = function(f) F.mood(f, "The blessing", 5, 20) end },
  }
  S.pilgrim_anchorage = {
    {
      id = "way_out", name = "Put your refugees on a ship out", text = "It's the only way out of the three systems.", can = function(f) return (f.flags.guests or 0) > 0 or "You have no refugees on board." end,
      run = function(f) F.land_guests(f, true) end,
    },
  }
  S.harrows_tithe = { { id = "harvest", name = "Help with the harvest", text = "Three days of work for fifteen units of grain.", can = function(f) return F.space(f) >= 15 or "You have no room for it." end, run = function(f) f.busy = F.World.now(f.world) + 3 F.load(f, "grain", 15) F.active(f) F.think(f, "harrows_tithe", 2) end } }
  S.calders_thirst = { { id = "ride", name = "Ride along with Crawler City", text = "Two days on the roof, and you're paid for whatever you shoot.", can = function() return true end, run = function(f) f.busy = F.World.now(f.world) + 2 F.pay(f, 25 + 4 * #F.fit(f), "Crawler City") F.effect(f, { xp = 0.2 }) end } }
  S.whitewake = {
    { id = "listen", name = "An hour in the listening station", text = "You hear every army that is on its way, and where the swarm is heading.", price = 60, can = function() return true end, run = function(f) f.flags.sees_all = f.turn + 15 f.flags.knows_swarm = f.turn + 15 F.reveal(f) end },
  }
  S.anvil_secundus = {
    { id = "archive", name = "A week in the sealed archive", text = "You learn something that nobody else remembers.", price = 400, can = once("archive"), run = function(f) f.flags.archive = true f.busy = F.World.now(f.world) + 5 f.you.points = f.you.points + 2 end },
  }
  S.thornmere = { { id = "guides", name = "Hire guides", text = "In your next three battles nobody surprises you, and you may stand further forward.", price = 90, can = function(f) return (f.guides or 0) < 1 or "You still have some." end, run = function(f) f.guides = 3 end } }
  S.lament = {
    {
      id = "study", name = "Look at what the swarm left", text = "You find out how it chooses where to go. It isn't safe.", can = once("studied"),
      run = function(f) f.flags.studied, f.flags.knows_swarm = true, 99999 F.reveal(f) f.busy = F.World.now(f.world) + 1 if F.chance(f, "luck", 0.4) then F.hurt(f, 2) end F.gain(f, 60) F.active(f) end,
    },
    { id = "dig", name = "Take something with you", text = "Collectors pay for it, and the Inquisition asks where it came from.", can = function(f) return f.turn >= (f.flags.dug or 0) or "You've taken what can be carried." end, run = function(f) f.flags.dug = f.turn + 60 F.load(f, "relics", 2) if F.chance(f, "luck", 0.3) then F.hurt(f, 2) end end },
  }
  S.mother_of_splinters = {
    {
      id = "explore", name = "Go in", text = "Every time you find something, and it can be useful or dangerous.", can = function(f) return f.turn >= (f.flags.hulk or 0) or "Give the last corridor a few days." end,
      run = function(f)
        f.flags.hulk = f.turn + 6
        f.busy = F.World.now(f.world) + 1
        F.active(f)
        local n = F.roll(f, "luck", 5)
        if n == 1 then F.effect(f, { goods = { relics = 1 }, say = "You found a relic in the chapel of a ship that nobody has a name for." })
        elseif n == 2 then F.effect(f, { goods = { metal = 14, ammunition = 4 }, say = "One of the forty ships still had its stores." })
        elseif n == 3 then F.effect(f, { wound = 2, xp = 0.5, say = "Something lived in the ducts. Two of your people are hurt." })
        elseif n == 4 then F.effect(f, { join = { { "combat_servitor", 1 } }, say = "A servitor was still sweeping the same corridor. It follows you now." })
        else F.meet_battle(f, { faction = "swarm", points = 130, type = "infestation", why = "The nest in the hulk has woken up.", win = { goods = { relics = 1 }, fame = 12 } }, { place = F.HULK }) end
      end,
    },
  }
  S.da_big_scrap = { { id = "engine", name = "Have an Ork engine put in", text = "A fifth faster. Sometimes it catches fire.", price = 450, can = function(f) return not f.ship.ork_engine or "You have one." end, run = function(f) f.ship.ork_engine = true F.mod(f, "speed", 1.2, nil, "ork_engine") end } }
  S.tollivers_knot = {
    { id = "sit_in", name = "Sit in when the referee works", text = "You hear who is about to go to war with whom, before they do.", can = likes("tollivers_knot", 25), run = function(f) f.flags.hears_wars = f.turn + 30 f.busy = F.World.now(f.world) + 0.5 F.think(f, "the_referee", 1) end },
    { id = "ruling", name = "Have the referee settle a debt or a grudge", text = "Somebody who is looking for you stops, if you pay what he decides.", price = 500, can = function(f) return f.hunts[1] ~= nil or "Nobody is after you." end, run = function(f) table.remove(f.hunts, #f.hunts) F.think(f, "the_referee", 3) end },
  }
  S.halfway = { { id = "book", name = "Look something up in the book", text = "Whoever hides has stopped here for fuel.", price = 40, can = function() return true end, run = function(f) F.look_up(f) end } }
  S.the_candle = {
    { id = "hide", name = "Hide with the monks for ten days", text = "Nobody speaks, and nobody who is after you finds you.", can = function() return true end, run = function(f) f.busy = F.World.now(f.world) + 10 for _, h in ipairs(f.hunts) do h.next = f.turn + 45 end F.forget_heat(f) end },
    { id = "leave", name = "Leave your forbidden cargo here", text = "They don't look, and they don't ask.", can = function(f) for _, g in ipairs(C.sorted(f.ship.cargo)) do if F.GOODS[g].bad then return true end end return "You have nothing you'd rather not be caught with." end, run = function(f) F.stash(f) end },
    { id = "fetch", name = "Fetch what you left", text = "It's where you put it.", can = function(f) return f.stash ~= nil or "You've left nothing here." end, run = function(f) F.unstash(f) end },
  }
  S.slip = {
    { id = "paint", name = "A new look for the ship", text = "For two months no patrol recognises it.", price = F.LOOK, can = function(f) return not f.ship.gone or "You have no ship." end, run = function(f) f.ship.look = f.turn + 60 end },
    { id = "buy_back", name = "Buy your own ship back", text = "Stolen ships end up here, and yours is for sale.", price = 600, can = function(f) return f.ship.gone and true or "You have a ship." end, run = function(f) f.ship.gone = nil end },
    {
      id = "steal_back", name = "Take your own ship back at night", text = "Nobody at Slip would call it stealing.", can = function(f) return f.ship.gone and (f.flags.stole ~= f.turn or "Not twice in a night.") or "You have a ship." end,
      run = function(f) f.flags.stole = f.turn if F.chance(f, "luck", 0.45 + 0.08 * F.skill(f, "stealth")) then f.ship.gone = nil F.ban_here(f, 30) else F.hurt(f, 1) F.say(f, "Somebody was sleeping on board, with a gun.") end end,
    },
  }
  S.mercy_annexe = {
    { id = "treat", name = "Leave your wounded here", text = "They're well in half the time.", price = 30, can = function(f) return #F.crew(f, function(p) return p.state == "wounded" end) > 0 or "Nobody is hurt." end, run = function(f) for _, p in ipairs(F.crew(f)) do if p.state == "wounded" then p.back = f.turn + math.ceil((p.back - f.turn) / 2) end end end },
    { id = "patients", name = "Sit with the other patients", text = "They come from every side, and they tell you what the war is like there.", can = function() return true end, run = function(f) f.flags.sees_all = f.turn + 8 f.flags.hears_wars = f.turn + 8 F.say(f, F.war_word(f), nil, true) end },
    { id = "talks", name = "Have two enemies meet here", text = "Nobody is allowed to fight on this ship, so it's the best place to talk.", price = 350, can = function(f) return F.can_mediate(f) end, run = function(f) F.mediate(f) end },
  }
  S.grey_market = {
    { id = "f_guard", name = "Two bodyguards", text = "For a favour: Kasrkin who don't ask who you are.", can = function(f) return F.can_owe(f) end, run = function(f) F.join(f, "kasrkin", 2, { rank = 3, squeeze = true }) F.owe(f) end },
    { id = "f_papers", name = "An old family tree with your name on it", text = "For a favour. It helps whoever wants to rule something.", can = function(f) return f.flags.tree and "One is enough." or F.can_owe(f) end, run = function(f) f.flags.tree = true F.claim(f, 20, "The family tree") F.owe(f) end },
    { id = "f_hidden", name = "A hidden hold that isn't on the plans", text = "For a favour. It takes up none of your rooms.", can = function(f) return F.can_owe(f) end, run = function(f) f.ship.rooms[#f.ship.rooms + 1] = { id = "hidden_hold", level = 1, extra = true } F.owe(f) end },
    { id = "f_forget", name = "Have the Navy lose your file", text = "For a favour.", can = function(f) return F.can_owe(f) end, run = function(f) f.opinion.navy = math.max(0, f.opinion.navy or 0) F.unmod(f, "navy_hunts") F.owe(f) end },
  }
  S.little_harrow = {
    {
      id = "winter", name = "Bring them through the winter", text = "Ten units of cloth, five of medicine and five of ammunition. They'll feed your crew for free from then on.",
      can = function(f)
        local c = f.ship.cargo
        return not f.flags.harrow_fed and ((c.cloth or 0) >= 10 and (c.medicine or 0) >= 5 and (c.ammunition or 0) >= 5 or "You don't have it all on board.") or "They have what they need."
      end,
      run = function(f) f.flags.harrow_fed = true F.load(f, "cloth", -10) F.load(f, "medicine", -5) F.load(f, "ammunition", -5) F.think(f, "little_harrow", 45) F.honour(f, 5) F.fame(f, 8) F.deed(f, "gave_away") F.free_food(f, "little_harrow") end,
    },
  }
  S.the_teeth = { { id = "guide", name = "Mend their pumps", text = "Six units of metal. They might let you through the mines after that.", can = function(f) return F.party(f).map and "You have their map." or (f.ship.cargo.metal or 0) >= 6 or "You don't have six units of metal." end, run = function(f) F.think(f, "the_teeth", 25) F.give(f, "metal", 6) end } }
  S.ork_embassy = {
    { id = "ransom", name = "Buy back whoever the Orks have", text = "They ask for the same price for everybody, and it's a low one.", price = 120, can = function(f) return F.taken(f, nil, "orks") ~= nil or "They have nobody of yours." end, run = function(f) F.set_free(f, F.taken(f, nil, "orks")) end },
    {
      id = "arrange", name = "Arrange a proper fight", text = "A place, a time, and the Goffs send as many as you bring.", can = function(f) return #F.fit(f) >= 6 or "They'd laugh at so few." end,
      run = function(f) F.meet_battle(f, { faction = "goffs", even = 1, type = "proppa_scrap", why = "You've arranged a fight with the Goffs, and they're bringing as many as you have.", win = { fame = 25, think = { goffs = 12, skarfang = 10 } }, loss = { think = { goffs = 5 } }, fair = true }, { place = F.EMBASSY }) end,
    },
  }
  local function iona(flag, run) return { can = once("iona"), run = function(f) f.flags.iona = flag f.world.places.watchpost_iona.people = 0 F.active(f) run(f) end } end
  local function said(e, id, name, text) e.id, e.name, e.text = id, name, text return e end
  S.watchpost_iona = {
    said(iona("truth", function(f) F.join(f, "cadian", 4, { rank = 3 }) F.deed(f, "told_truth") F.honour(f, 6) F.say(f, "They sat down for an hour. Four of them are coming with you, and the others will wait for a ship home.") end), "truth", "Tell them the truth", "The world they're guarding against was eaten eleven years ago."),
    said(iona("orders", function(f) F.own_place(f, "watchpost_iona", 60) F.deed(f, "lied") F.honour(f, -6) end), "orders", "Give them orders", "They'll hold this post for you, for as long as you like."),
    said(iona("home", function(f) f.flags.guests, f.flags.guests_from = (f.flags.guests or 0) + 11, "watchpost_iona" F.deed(f, "brought_home") F.honour(f, 8) F.fame(f, 15) end), "home", "Bring them home", "Eleven people for the next port."),
  }
  S.the_quiet_moon = {
    { id = "secret", name = "Keep the governor's secret", text = "He pays you every week for as long as you do.", can = once("moon"), run = function(f) f.flags.moon = "kept" F.honour(f, -10) F.think(f, "governor_lang", 25) F.deed(f, "lied") end },
    {
      id = "witnesses", name = "Take the witnesses with you", text = "Everybody will hear what they saw, and Governor Lang will know who brought them.", can = once("moon"),
      run = function(f) f.flags.moon = "told" F.honour(f, 15) F.fame(f, 40) F.deed(f, "told_truth") F.think(f, "governor_lang", -90) for _, id in ipairs({ "vesper", "calder", "colonel_harrak" }) do F.think(f, id, 15) end F.hunt(f, "Governor Lang's people", 120, 170, "hollin") end,
    },
  }
  --- What this place has: a list of { id, name, text, price, can, why }.
  function F.services(f)
    local out = {}
    for _, s in ipairs(f.here and (inside(f) or not here(f).owner) and S[f.here.place] or {}) do
      local can = s.can(f)
      if s.price and f.money < s.price then can = "You can't pay for it." end
      out[#out + 1] = { id = s.id, name = s.name, text = s.text, price = s.price, can = can == true, why = can ~= true and can or nil }
    end
    return out
  end
  function F.use(f, id)
    for i, s in ipairs(F.services(f)) do
      if s.id == id then
        if not s.can then return false, s.why end
        if s.price then F.pay(f, -s.price, s.name) end
        did(f)
        S[f.here.place][i].run(f)
        return true
      end
    end
    return false
  end

  -- What some of them do. -----------------------------------------------------------------------------------------------
  function F.stash(f)
    f.stash = f.stash or {}
    for _, g in ipairs(C.sorted(f.ship.cargo)) do if F.GOODS[g].bad then f.stash[g] = (f.stash[g] or 0) + F.load(f, g, -f.ship.cargo[g]) end end
  end
  function F.unstash(f)
    for _, g in ipairs(C.sorted(f.stash)) do
      f.stash[g] = f.stash[g] - F.load(f, g, f.stash[g])
      if f.stash[g] < 0.01 then f.stash[g] = nil end
    end
    if not next(f.stash) then f.stash = nil end
  end
  function F.forget_heat(f) F.unmod(f, "navy_hunts") F.unmod(f, "listed") end
  function F.ban_here(f, days) if f.here then f.banned[f.here.place] = f.turn + days end end
  function F.look_up(f)
    for _, j in ipairs(f.jobs) do if j.hidden then j.hidden = nil F.say(f, "He was here. He went on to {place}.", { place = F.place_name(f, j.to) }) return end end
    for _, p in ipairs(f.people) do if p.state == "taken" then F.say(f, "{name} was seen on the way to {place}.", { name = p.name, place = F.place_name(f, p.held) }) return end end
    f.flags.sees_all = f.turn + 6
    F.say(f, "The book says who has been here this week, and where they went. You see them all on your map.", nil, true)
  end
  -- The Grey Market is paid in favours, and asks for them when it likes.
  function F.can_owe(f) return f.favours < 2 or "They want the last two favours first." end
  function F.owe(f)
    f.favours = f.favours + 1
    F.effect(f, { later = { { 15 + F.roll(f, "luck", 40), { run = "favour" } } } }, { place = "grey_market" })
  end
  function F.RUN.favour(f)
    if f.favours < 1 then return end
    f.favours = f.favours - 1
    F.favour_job(f)
  end

  -- Refugees. -----------------------------------------------------------------------------------------------------------
  --- How many people want to leave this place, because it starves, is besieged, or the swarm is coming.
  function F.refugees_here(f)
    local p = here(f)
    if not p or not p.owner or p.people < 2 or F.PLACES[p.id].orks then return 0 end
    return (p.hungry > 3 or p.siege or f.war.next == p.id and f.turn >= F.ORE_SHIP - 10) and 60 or 0
  end
  --- Takes some of them on board, for free or for what they have.
  function F.take_guests(f, n, paid)
    n = math.min(n, F.refugees_here(f), math.floor(F.space(f) / 0.5))
    if n < 1 then return 0 end
    f.flags.guests, f.flags.guests_from, f.flags.guests_paid = (f.flags.guests or 0) + n, f.here.place, paid
    if paid then F.pay(f, n * 6, "Refugees") F.honour(f, -2) end
    did(f)
    return n
  end
  --- out: they leave the three systems, from Pilgrim Anchorage or on your own way through the mines.
  function F.land_guests(f, out)
    if out and f.here.place ~= "pilgrim_anchorage" and not f.flags.way_out then return end
    local n = f.flags.guests or 0
    if n < 1 then return end
    f.count.refugees = f.count.refugees + n
    if not out then here(f).people = here(f).people + n / 1000 end
    F.fame(f, math.min(20, n / 5))
    if not f.flags.guests_paid then
      F.honour(f, math.min(6, n / 10))
      if f.flags.guests_from then F.think(f, f.flags.guests_from, 6) end
      F.think(f, f.here.place, out and 3 or 1)
    end
    F.active(f)
    F.deed(f, "brought_home")
    f.flags.landed_guests = { place = f.here.place, day = f.turn, n = n }
    f.flags.guests, f.flags.guests_paid, f.flags.guests_from = nil, nil, nil
    F.say(f, "{n} refugees have left your ship on {place}.", { n = n, place = F.place_name(f, f.here.place) })
  end
end
