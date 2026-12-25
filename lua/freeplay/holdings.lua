-- What you own and whom you hold: businesses, places with their garrisons, people who wait for you somewhere, prisoners,
-- and the arena. f.businesses[id] = { place, manager }, f.holds[place] = { barracks, walls, market, farm, fief }.
local W = MnB40k

return function(F, C)
  local TEXTS = W.data("freeplay").businesses
  local CELLS = 2                                       -- prisoners you can watch without a brig
  local BARRACKS = { 40, 80, 120 }
  local RAIDED = 0.012                                  -- a week and business, for everybody who is after you
  local OUTPOST = { price = 1500, metal = 15 }

  -- at: where it can be bought, false for any place with a bar. pays: Thrones a week when everything is quiet there.
  local B = {
    well = { at = { "calders_thirst" }, price = 1400, pays = 110 }, bar = { at = false, price = 900, pays = 75 }, mine = { at = { "bridle", "anvil_secundus" }, price = 2200, pays = 150 },
    ferry = { at = { "pilgrim_anchorage" }, price = 1800, pays = 120 }, printing_press = { at = { "vesper_ix" }, price = 1200, pays = 60 }, fighting_pit = { at = { "tollivers_knot", "ork_embassy" }, price = 1300, pays = 100 },
    bakery_on_little_harrow = { at = { "little_harrow" }, price = 1000, pays = 70 }, share_in_crawler_city = { at = { "calders_thirst" }, price = 3000, pays = 190 },
  }
  F.BUSINESSES = B
  function F.business(f, id)
    local b = f.businesses[id]
    return b ~= nil and not b.burnt and b or nil
  end
  --- What can be bought here: { id, name, text, price }.
  function F.for_sale(f)
    local out = {}
    for _, id in ipairs(C.sorted(B)) do
      local at = B[id].at
      if F.inside(f) and not f.businesses[id] and (at and C.has(at, f.here.place) or at == false and f.here.bar) then out[#out + 1] = { id = id, name = TEXTS[id].name, text = TEXTS[id].text, price = B[id].price } end
    end
    return out
  end
  --- Buys a business. manager: the person of your crew who stays and runs it.
  function F.buy_business(f, id, manager)
    local p, here = C.person(f, manager), nil
    for _, s in ipairs(F.for_sale(f)) do if s.id == id then here = s end end
    if not here then return false, "It isn't for sale here." end
    if not p or p.you or p.at or p.state ~= "fit" then return false, "You need somebody to run it." end
    if f.money < here.price then return false, "You can't pay for it." end
    F.pay(f, -here.price, here.name)
    f.businesses[id] = { place = f.here.place, manager = p.id }
    p.at = f.here.place
    if id == "bakery_on_little_harrow" then f.world.places.little_harrow.makes.biscuit = 5 f.world.places.little_harrow.stock.biscuit = 30 end
    F.active(f)
    F.fame(f, 4)
    return true
  end
  function F.sell_business(f, id)
    local b = f.businesses[id]
    if not b or not f.here or f.here.place ~= b.place then return false end
    F.pay(f, B[id].price * (b.burnt and 0.2 or 0.6), TEXTS[id].name)
    local p = C.person(f, b.manager)
    if p then p.at = nil end
    f.businesses[id] = nil
    return true
  end
  function F.rebuild_business(f, id)
    local b = f.businesses[id]
    local price = b and B[id].price * 0.35 or 0
    if not b or not b.burnt or f.money < price then return false end
    F.pay(f, -price, TEXTS[id].name)
    b.burnt = nil
    return true
  end
  local function business_week(f)
    for _, id in ipairs(C.sorted(f.businesses)) do
      local b = f.businesses[id]
      local place, p = f.world.places[b.place], C.person(f, b.manager)
      if place.gone then
        F.say(f, "Your {name} was on {place}, and it's gone.", { name = TEXTS[id].name:lower(), place = F.place_name(f, b.place) })
        if p and p.at then p.at = nil F.wait_for(f, p, F.next_port(f, b.place)) end
        f.businesses[id] = nil
      elseif not b.burnt then
        local skill = p and p.companion and 1 + 0.12 * F.good_at(f, { state = "fit", companion = p.companion }, "quartermaster") or 1
        local n = B[id].pays * place.rich * (place.siege and 0.2 or 1) * (p and 1 or 0.4) * skill
        F.pay(f, n, TEXTS[id].name)
        if #f.hunts > 0 and F.chance(f, "businesses", RAIDED * #f.hunts * 4) then
          b.burnt = true
          F.say(f, "Somebody who is looking for you has set fire to your {name} on {place}.", { name = TEXTS[id].name:lower(), place = F.place_name(f, b.place) })
        end
      end
    end
  end
  --- What your printing press writes: about you, or about a faction or leader, good or bad. Once a week.
  function F.print(f, about, good)
    if not F.business(f, "printing_press") or (f.flags.printed or 0) > f.turn then return false end
    f.flags.printed = f.turn + 7
    if about == "you" then F.effect(f, { ports = 2, fame = 4 }) return true end
    local n = good and 8 or -8
    for _, id in ipairs(C.sorted(f.world.factions)) do if id ~= about and f.world.factions[about] then F.map.like(f.world, id, about, n) end end
    if F.LEADERS[about] then f.war.talk[about] = (f.war.talk[about] or 0) + n end
    F.think(f, about, good and 5 or -12)
    return true
  end
  --- Your vote on where Crawler City goes next: "ore", "water" or "away" from the war.
  function F.vote(f, to)
    if not F.business(f, "share_in_crawler_city") or (f.flags.voted or 0) > f.turn then return false end
    f.flags.voted = f.turn + 30
    local p = f.world.places.calders_thirst
    p.makes.ore, p.eats.water, p.walls = to == "ore" and 13 or 7, to == "water" and 5 or 9, to == "away" and 0.5 or nil
    if to == "ore" then F.pay(f, 150, "Crawler City") elseif to == "water" then F.think(f, "calders_thirst", 10) else p.crowd = nil F.think(f, "guildmaster_reyes", -8) end
    F.say(f, "Crawler City has turned.")
    return true
  end

  -- People who wait for you. --------------------------------------------------------------------------------------------
  --- Somebody stays in a place until you come back, or your ferry brings him: the wounded, and recruits without a bunk.
  function F.wait_for(f, p, place) p.at, p.waits = place, place and true or nil end
  function F.leave_behind(f, ids)
    if not F.inside(f) then return false end
    for _, id in ipairs(ids) do
      local p = C.person(f, id)
      if p and not p.you and not p.at then F.wait_for(f, p, f.here.place) end
    end
    return true
  end
  --- Hires more than you have bunks for. They wait here.
  function F.hire_later(f, index, n)
    local offer = f.here and f.here.recruits[index]
    if not offer or offer.n < 1 then return false end
    n = math.min(n, offer.n)
    if f.money < offer.price * n then return false end
    for _, p in ipairs(F.join(f, offer.unit, n, { rank = offer.rank, of = offer.of, merc = offer.merc, squeeze = true })) do F.wait_for(f, p, f.here.place) end
    F.pay(f, -offer.price * n, "Recruits")
    offer.n = offer.n - n
    return true
  end
  local function pick_up(f)
    for _, p in ipairs(f.people) do
      if p.waits and p.state == "fit" and (p.at == f.here.place or F.business(f, "ferry")) and F.sleepers(f) < F.bunks(f) then p.at, p.waits = nil, nil end
    end
  end

  -- Places of your own. -------------------------------------------------------------------------------------------------
  --- A place is yours. fief: it belongs to the faction you've sworn to, and you look after it.
  function F.own_place(f, id, troops, fief)
    local w = f.world
    if not fief and not w.factions.yours then F.map.add_faction(w, "yours", { troops = 0, strongest = F.FACTIONS.yours.strongest }) end
    f.holds[id] = { since = f.turn, barracks = 0, fief = fief }
    if w.places[id].hidden then w.places[id].hidden = nil end
    if w.places[id].owner ~= (fief or "yours") then F.map.take(w, id, fief or "yours", troops) end
    f.holds[id] = f.holds[id] or { since = f.turn, barracks = 0, fief = fief }
    w.places[id].full = math.max(w.places[id].full * 0.6, troops or 40)
    f.banned[id] = nil
    F.fame(f, 20)
    F.say(f, "{place} is yours to look after.", { place = F.place_name(f, id) })
  end
  --- Builds an outpost where your ship is, away from other places.
  function F.build_outpost(f, name)
    local you = F.party(f)
    if you.at then return false, "Somebody lives here already." end
    local _, far = F.map.nearest(f.world, you)
    if far < 25 then return false, "It's too close to another place." end
    if f.money < OUTPOST.price or (f.ship.cargo.metal or 0) < OUTPOST.metal then return false, ("It takes %d Thrones and %d units of metal."):format(OUTPOST.price, OUTPOST.metal) end
    F.pay(f, -OUTPOST.price, "An outpost")
    F.load(f, "metal", -OUTPOST.metal)
    f.outposts = (f.outposts or 0) + 1
    local id = "outpost_" .. f.outposts
    F.map.found(f.world, id, { x = you.x, y = you.y, people = 1, troops = 40, rich = 0.9, eats = { grain = 0.4 }, makes = { ore = 1 }, name = name or "Outpost " .. f.outposts })
    F.own_place(f, id, 40)
    you.goal, you.at = nil, id
    F.arrive_at(f, id)
    return true, id
  end
  F.WORKS = {
    barracks = { "Barracks", 600, "Room for 40 people, then 80, then 120." }, walls = { "Walls", 800, "Whoever storms it needs a lot more people." },
    market = { "Market", 900, "It earns a third more, and has better goods." }, farm = { "Farm", 500, "It makes its own food." },
  }
  function F.build_works(f, id, what)
    local h, p, rule = f.holds[id], f.world.places[id], F.WORKS[what]
    if not h or not rule or what ~= "barracks" and h[what] or what == "barracks" and h.barracks >= #BARRACKS then return false end
    if f.money < rule[2] then return false, "You can't pay for it." end
    F.pay(f, -rule[2], rule[1])
    if what == "barracks" then h.barracks = h.barracks + 1 else h[what] = true end
    if what == "walls" then p.walls = (p.walls or 0) + 0.5 elseif what == "farm" then p.makes.grain = (p.makes.grain or 0) + 4 end
    return true
  end
  function F.garrison(f, id)
    local n, points = 0, 0
    for _, p in ipairs(f.people) do if p.at == id and not p.waits then n, points = n + 1, points + C.unit(p.unit).cost end end
    return n, points
  end
  function F.garrison_room(f, id) local h = f.holds[id] return h and (BARRACKS[h.barracks] or 10) or 0 end
  --- Leaves people to guard a place of yours, or takes them with you again.
  function F.guard_place(f, ids)
    local id = f.here and f.here.place
    if not id or not f.holds[id] then return false end
    for _, k in ipairs(ids) do
      local p = C.person(f, k)
      if p and not p.you and not p.at and F.garrison(f, id) < F.garrison_room(f, id) then p.at = id f.world.places[id].troops = f.world.places[id].troops + C.unit(p.unit).cost end
    end
    return true
  end
  function F.fetch_garrison(f, n)
    local id = f.here and f.here.place
    for _, p in ipairs(f.people) do
      if n > 0 and p.at == id and not p.waits and F.sleepers(f) < F.bunks(f) and not F.runs_business(f, p) then
        p.at, n = nil, n - 1
        f.world.places[id].troops = math.max(0, f.world.places[id].troops - C.unit(p.unit).cost)
      end
    end
  end
  function F.runs_business(f, p) for _, b in pairs(f.businesses) do if b.manager == p.id then return true end end return false end
  --- What a place earns in a week.
  function F.rent(f, id)
    local h, p = f.holds[id], f.world.places[id]
    if not h or p.gone or p.siege then return 0 end
    return (90 + p.people * 1.1) * p.rich * (h.market and 1.35 or 1) * (h.fief and 0.75 or 1)
  end
  function F.lose_hold(f, id, how)
    f.holds[id] = nil
    for _, p in ipairs(C.those(f, function(q) return q.at == id end)) do
      if p.waits or F.runs_business(f, p) then p.at, p.waits = nil, nil F.wait_for(f, p, id)
      elseif how == "eaten" and F.chance(f, "battles", 0.6) then F.dies(f, p, "died when " .. F.place_name(f, id) .. " fell") f.bodies = math.max(0, f.bodies - 1)
      elseif F.chance(f, "battles", 0.35) then F.dies(f, p, "died when " .. F.place_name(f, id) .. " fell") f.bodies = math.max(0, f.bodies - 1)
      else F.wait_for(f, p, F.next_port(f, id) or id) end
    end
  end

  -- Prisoners. ----------------------------------------------------------------------------------------------------------
  function F.cells(f) return CELLS + F.rooms_sum(f, "cells") end
  function F.take_prisoners(f, n, faction)
    local rule = F.FACTIONS[faction]
    if rule.eats then return 0 end
    n = math.min(n, F.cells(f) - #f.prisoners)
    for i = 1, n do
      f.caught = (f.caught or 0) + 1
      local p = { id = f.caught, unit = rule.ork and "slugga_boy" or "cadian", faction = faction, since = f.turn, worth = 25 + F.roll(f, "prisoners", 30) }
      -- Now and then it's somebody who matters.
      if i == 1 and F.chance(f, "prisoners", 0.12) then
        for _, id in ipairs(C.sorted(F.LEADERS)) do
          local l = F.LEADERS[id]
          if l[2] == faction and faction ~= "free" and not f.war.gone[id] and F.chance(f, "prisoners", 0.5) then p.leader, p.worth = id, 700 break end
        end
      end
      f.prisoners[#f.prisoners + 1] = p
      if p.leader then
        F.think(f, p.leader, -15)
        F.say(f, "One of your prisoners is {name}. As long as you have him, his army stays at home.", { name = F.leader_name(p.leader) })
      end
    end
    return n
  end
  function F.prisoner(f, id) for i, p in ipairs(f.prisoners) do if p.id == id then return p, i end end end
  local function drop(f, id)
    local p, i = F.prisoner(f, id)
    if p then table.remove(f.prisoners, i) end
    return p
  end
  --- What becomes of a prisoner: "ransom" (his own side pays, in a place of theirs or at the Embassy or Bridle), "recruit", "free".
  function F.settle_prisoner(f, id, how)
    local p = F.prisoner(f, id)
    if not p then return false end
    if how == "ransom" then
      local place = F.place(f)
      if not F.inside(f) or place.owner ~= p.faction and place.id ~= F.EMBASSY and place.id ~= "bridle" and place.id ~= "mercy_annexe" then return false, "Nobody here would pay for him." end
      F.pay(f, p.worth * (p.leader and 1.5 or 1), "A ransom")
      F.think(f, p.faction, 1)
    elseif how == "recruit" then
      if p.leader or F.sleepers(f) >= F.bunks(f) or not F.chance(f, "prisoners", 0.3 + 0.05 * F.skill(f, "talking") + math.min(0.2, f.fame / 1000)) then
        if not p.leader then p.no = f.turn end
        return false, "He won't."
      end
      F.join(f, p.unit, 1, { of = p.faction })
    else
      F.honour(f, p.leader and 5 or 1)
      F.think(f, p.leader or p.faction, p.leader and 35 or 1.5)
      if p.faction == "pirates" then f.flags.let_go = f.turn end
      F.deed(f, "let_off")
    end
    drop(f, id)
    return true
  end
  --- The wardens of Bridle take all who fought against the Imperium.
  function F.sell_prisoners(f)
    for i = #f.prisoners, 1, -1 do
      local p = f.prisoners[i]
      local human = F.FACTIONS[p.faction].imperial
      if not human then
        F.pay(f, p.worth * 0.8 * F.times(f, "bounty"), "Prisoners")
        table.remove(f.prisoners, i)
      end
    end
    F.deed(f, "sold_prisoners")
    F.deed(f, "punished")
    F.think(f, "bridle", 2)
  end
  local function prisoners_day(f)
    for i = #f.prisoners, 1, -1 do
      if F.chance(f, "prisoners", F.has_room(f, "brig") and 0.006 or 0.03) then
        local p = table.remove(f.prisoners, i)
        F.say(f, p.leader and "{name} has escaped." or "A prisoner has escaped.", { name = p.leader and F.leader_name(p.leader) })
      end
    end
  end

  -- The arena. ----------------------------------------------------------------------------------------------------------
  function F.has_arena(f) return F.inside(f) and (f.here.place == "tollivers_knot" or f.here.place == "da_big_scrap" or f.here.place == F.EMBASSY) end
  --- One evening: you fight, or bet on somebody else. Whoever impressed you may be hired afterwards.
  function F.arena(f, bet)
    if not F.has_arena(f) or (f.flags.arena or 0) > f.turn then return nil end
    f.flags.arena = f.turn + 4
    F.did(f)
    F.active(f)
    local won
    if bet then
      bet = math.min(bet, f.money, 400)
      won = F.chance(f, "arena", 0.46 + 0.02 * F.skill(f, "tactics"))
      F.pay(f, won and bet or -bet, "A bet")
    else
      local you = F.you(f)
      if you.state ~= "fit" then f.flags.arena = nil return nil end
      won = F.chance(f, "arena", C.clamp(0.3 + 0.08 * you.rank + 0.05 * F.skill(f, "tactics"), 0, 0.85))
      f.flags.arena_known = f.turn
      F.gain(f, 20)
      C.learn(f, you, 1)
      if won then
        f.flags.arena_won = true
        F.pay(f, 140, "The arena")
        F.fame(f, 7)
        F.deed(f, "bold")
      else F.wound(f, you, 3) end
    end
    f.here.recruits[#f.here.recruits + 1] = { unit = f.here.place == "tollivers_knot" and F.pick(f, "arena", { "kasrkin", "ogryn", "krieg_grenadier" }) or "nob", n = 1, rank = 3, merc = true, price = 190, of = "free" }
    return won
  end

  -- Debts. --------------------------------------------------------------------------------------------------------------
  --- Borrows money: from Nibs without interest, or from somebody in a bar, a tenth more every month.
  function F.borrow(f, n)
    local nibs = F.reward(f, "nibs")
    if not nibs and not (F.inside(f) and f.here.bar) or (f.debt or 0) + n > (nibs and 3000 or 600 + f.fame * 3) then return false end
    f.debt, f.nibs = (f.debt or 0) + n, nibs or nil
    f.debt_since = f.debt_since or f.turn
    F.pay(f, n, "A loan")
    return true
  end
  function F.repay(f, n)
    n = math.min(n or 1e9, f.debt or 0, f.money)
    if n <= 0 then return false end
    F.pay(f, -n, "Your debts")
    f.debt = f.debt - n > 0.5 and f.debt - n or nil
    if not f.debt then f.debt_since = nil end
    return true
  end

  function F.holdings_day(f)
    prisoners_day(f)
    if f.here then pick_up(f) end
    for _, p in ipairs(f.people) do
      if p.at and F.business(f, "fighting_pit") and p.at == f.businesses.fighting_pit.place and p.waits then C.learn(f, p, 0.15) end
    end
    f.promoted = nil
    for _, id in ipairs(C.sorted(f.holds)) do
      local _, points = F.garrison(f, id)
      local p = f.world.places[id]
      p.full = math.max(p.full, 40 + points)
    end
    if f.turn % 7 ~= 0 then return end
    business_week(f)
    local rent = 0
    for _, id in ipairs(C.sorted(f.holds)) do
      rent = rent + F.rent(f, id)
      local n = F.garrison(f, id)
      if n >= 5 and not f.flags.report and f.turn - f.holds[id].since > 30 and F.chance(f, "holdings", 0.03) then f.flags.report = id end
    end
    if rent > 0 then F.pay(f, rent, "Your land") F.active(f) end
    if f.flags.moon == "kept" and not f.war.gone.governor_lang then F.pay(f, 60, "The governor's secret") end
    if f.debt and not f.nibs and f.turn % 28 == 0 then f.debt = f.debt * 1.1 end
    if f.debt and not f.debt_since then f.debt_since = f.turn end
    if F.has_room(f, "guest_cabin") and F.party(f).goal == nil and f.here then F.pay(f, F.rooms_sum(f, "fare"), "Passengers") end
  end
end
