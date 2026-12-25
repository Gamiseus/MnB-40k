-- What happens on the way: the sixty events of the design, and a few that the rest of the rules need. The texts of the sixty
-- are in the design's data; here is when each can happen, and what each answer does (F.effect in ../freeplay.lua).
local W = MnB40k

return function(F, C)
  local TEXTS = W.data("freeplay").events
  local E = {}
  F.EVENTS = E

  -- When. ---------------------------------------------------------------------------------------------------------------
  local function carrying(item)
    return function(f) for _, j in ipairs(f.jobs) do if j.item == item and not j.ready and not j.seen then return { job = j.id, place = j.to, to = j.to, client = j.client, n = j.pay } end end end
  end
  local function with(id, more) return function(f) local p = F.who(f, id) return p and p.state == "fit" and not p.at and (not more or more(f, p)) and { person = p.id } end end
  local function somebody(f, test) return F.pick(f, "events", F.crew(f, function(p) return p.state == "fit" and not p.you and not p.companion and not p.loyal and (not test or test(p)) end)) end
  local function within(f, day, from, to) return day and f.turn - day >= from and f.turn - day <= to end
  local function some_job(f) return F.pick(f, "events", f.jobs) end
  local function best(f)
    local top
    for _, p in ipairs(F.crew(f, function(q) return q.state == "fit" and not q.you and not q.companion and not F.is_ork(q) and not q.chaos end)) do if not top or p.xp > top.xp then top = p end end
    return top
  end
  local function near(f, kind, far) for _, p in ipairs(F.map.parties(f.world, function(q) return q.kind == kind end)) do if F.World.apart(p, F.party(f)) < far then return p end end end
  local function here(f) return f.here and { place = f.here.place, client = F.ruler(f, f.here.place) } end
  local function once(id, test) return function(f) return not f.told[id] and test(f) end end

  -- What can't be said as plain data. -----------------------------------------------------------------------------------
  local RUN = F.RUN
  function RUN.navy_search(f)
    -- An officer who has met you before and found nothing only looks at the papers.
    if f.flags.met_navy and (f.opinion.navy or 0) >= 0 and F.chance(f, "customs", 0.5) then return end
    f.flags.met_navy = not F.search(f, "navy")
  end
  function RUN.navy_flee(f)
    if F.chance(f, "events", 0.35 + F.speed(f) / 600 + 0.05 * F.skill(f, "piloting")) then
      F.effect(f, { mod = { { "searches", 3, 30, "navy_hunts" }, { "hunted", 1, 30, "navy_hunts" } }, think = { navy = -6 }, say = "You got away. The Navy will be looking for this ship for a month." })
    else
      F.hull(f, -12)
      F.search(f, "navy")
      F.think(f, "navy", -10)
    end
  end
  function RUN.ork_engine(f) f.ship.ork_engine = true end
  function RUN.parts_missing(f) f.ship.parts = true end
  function RUN.rifles_town(f, ctx) F.pay(f, ctx.n * 0.5, "Rifles") F.job_changes(f, ctx.job, "drop") f.flags["never_" .. (ctx.client or "")] = true F.effect(f, { place = { troops = 60 }, think = { ["$to"] = 25 }, honour = 5 }, ctx) end
  function RUN.never_again(f, ctx) if ctx.client then f.flags["never_" .. ctx.client] = true end end
  function RUN.never_people(f, ctx) if ctx.place then f.flags["never_" .. ctx.place] = true end end
  function RUN.water_sold(f, ctx) F.pay(f, ctx.n * 2, "Water") F.job_changes(f, ctx.job, "drop") end
  function RUN.brother(f)
    local p = f.prisoners[1]
    if p then table.remove(f.prisoners, 1) end
    F.honour(f, 4)
    local to = F.pick(f, "events", F.map.places(f.world, function(q) return q.owner == "free" end))
    if to and #f.jobs < 6 then
      f.job_nr = (f.job_nr or 0) + 1
      f.jobs[#f.jobs + 1] = { id = f.job_nr, kind = "bounty", from = "bridle", client = F.ruler(f, "bridle"), to = to.id, til = f.turn + 25, pay = 260, advance = 0, why = "The right brother is on {to}." }
    end
  end
  function RUN.letters_sold(f) F.pay(f, (f.flags.dead_mail or {}).pay or 100, "Letters") end
  function RUN.mail_over(f) f.flags.dead_mail = nil end
  function RUN.eggs(f) f.flags.live_squigs = 12 F.load(f, "squig_eggs", -99) end
  function RUN.eggs_eaten(f) f.flags.squigs = 2 F.load(f, "squig_eggs", -99) end
  function RUN.owner_job(f) F.pay(f, 80, "Containers") F.mod(f, "pay", 1.2, 20) F.honour(f, 3) end
  function RUN.marry(f, ctx)
    local a, b = C.person(f, ctx.person), C.person(f, ctx.other)
    if a and b then a.bond, b.bond = b.id, a.id C.learn(f, a, 2) C.learn(f, b, 2) end
  end
  function RUN.no_wedding(f, ctx) for _, id in ipairs({ ctx.person, ctx.other }) do local p = C.person(f, id) if p then F.part(f, p) end end end
  function RUN.wall_out(f) f.ship.more_bunks = (f.ship.more_bunks or 0) + 3 end
  function RUN.kitchen(f) if F.free_rooms(f) < 1 then table.remove(f.ship.rooms) F.drop_too_much(f) end F.add_room(f, "second_kitchen") end
  function RUN.tam_learns(f) local p = F.who(f, "little_tam") if p then p.learned = F.job_skill(f, "medic") > F.job_skill(f, "engineer") and "medic" or "engineer" F.say(f, "Little Tam is a real {what} now, and proud of it.", { what = p.learned }) end end
  function RUN.recruit_home(f, ctx) if ctx.place then F.mod(f, "at_" .. ctx.place, 0.9) end end
  function RUN.psyker(f, ctx) local p = C.person(f, ctx.person) if p then p.unit, p.tag = "psyker", "psyker" end end
  function RUN.tired_medic(f) for _, p in ipairs(F.crew(f, function(q) return q.state == "wounded" and not q.you and not q.companion end)) do if F.chance(f, "events", 0.1) then F.dies(f, p, "died of a wound that should have healed") end end end
  function RUN.cracked(f) f.flags.cracked = true end
  function RUN.serviced(f) f.flags.serviced, f.flags.cracked = f.turn, nil end
  function RUN.two_ships(f)
    -- Whoever has been around can hear which of them is lying.
    local right = F.chance(f, "events", 0.5 + 0.05 * F.skill(f, "talking") + 0.05 * F.job_skill(f, "scout"))
    local place = F.pick(f, "events", F.map.places(f.world, function(p) return p.owner ~= nil end)).id
    if right then F.effect(f, { think = { ["$ruler"] = 15, ["$place"] = 8 }, money = 120, fame = 5, honour = 3, say = "You picked the right one. He comes from {place}, and he owes you a favour." }, { place = place })
    else F.effect(f, { ports = -2, honour = -5, say = "You picked the wrong one, and have helped pirates to rob somebody." }) end
  end
  function RUN.leave_some(f) F.desert(f, math.max(1, math.floor(#F.crew(f) / 7)), "you ignored their list") end
  function RUN.fair_ones(f) F.pay(f, -10 * #F.crew(f), "The list") end
  function RUN.look_closer(f)
    local _, how = F.pick(f, "events", { 1 }), F.roll(f, "events", 3)
    if how == 1 then F.say(f, "Somebody at his home port says that it's a trap. You leave it alone.")
    elseif how == 2 then F.pay(f, 450, "An offer") F.say(f, "He's desperate, and tells the truth. You both get something out of it.")
    else F.pay(f, 700, "An offer") F.say(f, "He's stupid, and it's a good bargain.") end
  end
  function RUN.avenger(f, ctx)
    local p = C.person(f, ctx.person)
    if not p then return end
    if f.morale >= 45 then p.loyal = true F.say(f, "{name} has told you whose son he is, and that he's decided to stay.", { name = p.name })
    else F.say(f, "{name} has told you whose son he is, with a knife in his hand.", { name = p.name }) F.wound(f, F.you(f)) F.dies(f, p, "attacked you, and didn't live") end
  end
  function RUN.bill(f) local w = f.flags.walked or {} F.pay(f, -(w.pay or 100) * 0.5, "A bill") if w.client then F.think(f, w.client, 12) end f.flags.walked = nil end
  function RUN.no_bill(f) f.flags.walked = nil end
  function RUN.dumped_back(f) local d = f.flags.dumped if not d then return end F.pay(f, -d.worth * 0.5, "Your own cargo") for _, g in ipairs(C.sorted(d.goods)) do F.load(f, g, d.goods[g]) end f.flags.dumped = nil end
  function RUN.dumped_trace(f) f.flags.dumped = nil end
  function RUN.old_mercy(f) f.flags.let_go = nil end
  function RUN.landed(f, ctx)
    f.flags.landed_guests = nil
    F.think(f, ctx.place, -10)
  end
  function RUN.call_owner(f) f.flags.landed_guests = nil F.pay(f, 260, "For whoever you bring") end
  function RUN.taken_back(f) local t = f.flags.thrown_off F.join(f, t.unit, 1, { rank = t.rank, name = t.name }) f.flags.thrown_off = nil end
  function RUN.every_crate(f, ctx) f.flags.thrown_off = nil F.search(f, f.world.places[ctx.place].owner) end
  function RUN.pays_debt(f) F.repay(f) F.join(f, "kasrkin", 1, { rank = 3 }) end
  function RUN.guest_leaves(f) if f.debt then F.wreck_rooms(f, 1) f.debt = f.debt * 0.7 F.say(f, "The man who lived on your ship has left, and so has everything in one of your rooms.") end end
  function RUN.rippers_gone(f) f.flags.rippers = nil end
  function RUN.store_burnt(f) f.flags.rippers, f.bodies = nil, 0 end
  function RUN.spores_gone(f) f.flags.spores = nil end
  function RUN.tithe(f, ctx) f.flags.tithe_due = nil if f.oath then F.think(f, f.oath.to, ctx.n or 8) F.think(f, f.oath.faction, 4) end end
  function RUN.tithe_lie(f)
    f.flags.tithe_due = nil
    if f.oath then F.think(f, f.oath.to, f.flags.lied_tithe and -25 or 2) end
    f.flags.lied_tithe = true
  end
  function RUN.look_at_garrison(f, ctx)
    f.flags.report = nil
    F.pay(f, -120, "Supplies for a garrison")
    local h = f.holds[ctx.place]
    if h then h.since = f.turn end
  end
  function RUN.garrison_leaves(f, ctx)
    f.flags.report = nil
    if not f.holds[ctx.place] then return end
    local fief = f.holds[ctx.place].fief
    for _, p in ipairs(C.those(f, function(q) return q.at == ctx.place and not q.waits end)) do F.part(f, p) end
    F.lose_hold(f, ctx.place)
    F.map.take(f.world, ctx.place, fief or "free", 30)
  end
  function RUN.brill_stays(f) local p = F.who(f, "garrick_stile") if p then F.part(f, p) end F.companion_likes(f, "sergeant_anya_brill", 20) end
  function RUN.garrick_stays(f) local p = F.who(f, "sergeant_anya_brill") if p then F.part(f, p) end end
  -- Somebody has caught you.
  local function them(f, ctx) return f.world.parties[ctx.party] end
  local function rid(f, ctx, hours) local p = them(f, ctx) if p then p.goal, p.tired = nil, f.world.hour + (hours or 90) if p.kind == "hunter" then F.map.remove(f.world, p) end end end
  function RUN.fight_them(f, ctx)
    local p = them(f, ctx)
    if not p then return end
    -- Guns on the ship thin them out before they are on board.
    local points = math.max(40, p.strength - F.guns(f) * 0.35)
    F.meet_battle(f, { faction = p.faction, points = points, type = "boarding_action", why = p.name and C.fill("{who} caught up with you.", { who = p.name }) or "They caught up with you, and want what you have.",
      think = p.kind ~= "hunter" and p.kind ~= "pirate" and -10 or p.kind == "pirate" and -2 or nil, win = p.kind == "pirate" and { ports = 1 } or nil }, { party = p.id })
  end
  function RUN.pay_them(f, ctx) F.pay(f, -math.max(60, f.money * 0.2), "Pirates") rid(f, ctx) end
  function RUN.dump(f, ctx)
    local d = { goods = {}, worth = 0 }
    for _, g in ipairs(C.sorted(f.ship.cargo)) do
      if g ~= "fuel" and not (F.GOODS[g].food and F.food_left(f) < 10) then
        local n = f.ship.cargo[g] * 0.8
        d.goods[g], d.worth = n, d.worth + n * F.GOODS[g].price
        F.load(f, g, -n)
        if F.GOODS[g].food then F.deed(f, "wasted") end
      end
    end
    if d.worth > 0 then d.day = f.turn f.flags.dumped = d end
    rid(f, ctx)
  end
  function RUN.run_away(f, ctx)
    if f.flags.cracked then
      f.flags.cracked = nil
      F.mod(f, "speed", 0.67, nil, "engine")
      F.say(f, "The engine has cracked, as Mags said it would.")
    end
    local p = them(f, ctx)
    if p and F.chance(f, "events", 0.3 + (F.speed(f) - F.map.speed(f.world, p)) / 180 + 0.04 * F.skill(f, "piloting") + 0.05 * F.job_skill(f, "pilot")) then
      rid(f, ctx)
      F.deed(f, "ran")
      F.say(f, "You got away.")
    else RUN.fight_them(f, ctx) end
  end
  function RUN.talk_them(f, ctx)
    local p = them(f, ctx)
    F.deed(f, "talked")
    if p and F.chance(f, "events", 0.2 + 0.06 * F.skill(f, "talking") + 0.05 * F.job_skill(f, "talker") + f.fame / 1500 + (p.faction == "pirates" and -math.min(0, f.honour) / 300 or 0)) then
      rid(f, ctx)
      F.say(f, "They've let you go. You still don't know which word it was.")
    else RUN.fight_them(f, ctx) end
  end
  function RUN.their_news(f, ctx)
    local p = them(f, ctx)
    f.flags.sees_all = f.turn + 3
    if p and p.kind == "trader" then F.think(f, p.faction, 0.5) end
  end
  function RUN.rob_them(f, ctx)
    local p = them(f, ctx)
    if not p then return end
    local friend = p.kind ~= "pirate" and p.kind ~= "hunter"
    F.meet_battle(f, { faction = p.faction, points = math.max(40, p.strength), type = "boarding_action", why = "You caught up with them.", think = friend and -14 or nil,
      win = { goods = C.copy(p.cargo or {}), honour = friend and -8 or 1, ports = not friend and 1.5 or nil, fame = friend and 0 or 3 } }, { party = p.id })
    if friend then F.own_side(f, p.faction) end
    if p.kind == "pirate" then F.think(f, "pirates", -2) elseif friend then F.think(f, "pirates", 3) end
  end

  local function both(f, ctx) return them(f, ctx), f.world.parties[ctx.other] end
  local function join(first)
    return function(f, ctx)
      local a, b = both(f, ctx)
      if a and b then F.help_in_fight(f, first and a or b, first and b or a) else F.say(f, "The fight was over before you got there.") end
    end
  end
  RUN.help_one, RUN.help_other = join(true), join(false)
  -- { text, effect, ... } of an answer about one of the two.
  local function help(first, run)
    local function him(f, ctx) local a, b = both(f, ctx) if first then return a, b end return b, a end
    return { function(f, ctx) local p = him(f, ctx) return p and "Help " .. F.party_name(f, p) .. "." or "Help them." end, { run = run },
      only = function(f, ctx)
        local p, foe = him(f, ctx)
        if not p or not foe then return "They are gone." end
        if (F.FACTIONS[p.faction] or {}).eats then return "Nobody can help the swarm." end
        return not F.is_hostile(f, p, F.party(f)) or "They would shoot at you as well."
      end,
      note = function(f, ctx)
        local p, foe = him(f, ctx)
        return p and foe and C.fill("Some of their people fight beside yours. {who} will hold it against you.", { who = F.upper(F.party_name(f, foe)) }) or ""
      end }
  end
  -- An Ork captain who is hurt has to show that he is still the biggest.
  local function odds(f, ctx)
    local you, p = F.you(f), C.person(f, ctx.person)
    return C.clamp(0.45 + 0.04 * F.skill(f, "tactics") + 0.05 * (you.rank - (p and p.rank or 1)) - (you.state == "wounded" and 0.2 or 0), 0.1, 0.9)
  end
  function RUN.fight_dared(f, ctx)
    local p = C.person(f, ctx.person)
    if not p then return end
    if F.chance(f, "events", odds(f, ctx)) then
      F.wound(f, p, 5)
      F.mood(f, "You showed them who is the biggest", 6, 20)
      F.say(f, "You beat {name} in front of everybody, and you're still the captain. He needs five days to get up again.", { name = p.name })
    else
      F.wound(f, F.you(f), 6)
      F.pay(f, -f.money * 0.3, "Taken by " .. p.name)
      F.mood(f, "You lost a fight on your own ship", -8, 20)
      F.say(f, "{name} beat you, and took a third of your money and everybody who wanted to go with him. You need six days to get up again.", { name = p.name })
      p.loyal = nil
      F.part(f, p)
      F.desert(f, math.ceil(#F.crew(f) / 5), "they follow whoever is the biggest")
    end
  end
  function RUN.pay_dared(f) F.pay(f, -math.max(80, f.money * 0.15), "Teef for a big Ork") end
  function RUN.share_dared(f, ctx)
    local p = C.person(f, ctx.person)
    if p then p.loyal = true end
    F.mood(f, "Two Orks are giving orders", -6, 25)
  end
  --- Now and then one of the mob wants the job of a captain who is hurt, and whoever beat him in a battle claims it.
  function F.dared_day(f)
    if f.sides.you.army ~= "orks" or F.stops(f) or not F.you(f) then return end
    local id = f.flags.dared
    f.flags.dared = nil
    local p, beaten = id and C.person(f, id), id ~= nil
    if not p and F.you(f).state == "wounded" and not (f.told.captain_dared and f.turn - f.told.captain_dared < 25) and F.chance(f, "events", 0.12) then
      for _, q in ipairs(F.crew(f, function(o) return o.state == "fit" and not o.you and not o.companion and not o.loyal and F.is_ork(o) and o.unit ~= "gretchin" end)) do
        if not p or q.rank > p.rank or q.rank == p.rank and q.kills > p.kills then p = q end
      end
    end
    if p and p.state ~= "dead" then F.start_event(f, "captain_dared", { person = p.id, beaten = beaten or nil }, true) end
  end

  -- The rules. { when = f(f) -> what it is about, weight, port = in a port, answers = { { "What you say", effect, only = f(f, ctx) } } }.
  -- The answers stand in the order of the design's, and `says` is the number of its sentence where that isn't so.
  local function strengths(f, ctx)
    local p = them(f, ctx)
    return p and (F.guns(f) > 0 and "After your ship's guns have fired, they're worth about %d points, and you have %d." or "They're worth about %d points, and you have %d."):format(math.max(40, p.strength - F.guns(f) * 0.35), F.points(f) + F.fleet_points(f)) or ""
  end
  local R = {
    several_people_ill_because = {
      when = function(f) local j, p = some_job(f), somebody(f) return j and p and #F.crew(f) >= 5 and F.cargo(f) > 4 and { job = j.id, person = p.id } end,
      answers = { { "Give it to him.", { goods = { medicine = -1 }, wound = 2, mood = { "Only one of them got the medicine", -6, 15 } } }, { "Turn round and get more.", { days = 1, money = -60, job = { late = 99 } } } },
    },
    navy_wants_search_ship = {
      weight = 2, when = function(f) return F.times(f, "searches") > 0 and near(f, "patrol", 90) ~= nil and {} end,
      answers = { { "Let them.", { days = 0.5, run = "navy_search" } }, { "Run.", { run = "navy_flee" } } },
    },
    ork_wants_buy_engine = {
      when = function(f) return not f.ship.ork_engine and not f.ship.parts and (near(f, "freebooter", 140) or select(2, F.orks(f)) > 0 or F.World.apart(F.party(f), f.world.places[F.EMBASSY]) < 160) and {} end,
      answers = { { "Take his money, and the engine he has.", { money = 380, run = "ork_engine", mod = { { "speed", 1.2, nil, "ork_engine" } } } }, { "Make him put it back.", { days = 2, mod = { { "fuel_use", 1.35, nil, "engine" } }, run = "parts_missing" } } },
    },
    rats_got_into_grain = {
      when = function(f) return (f.ship.cargo.grain or 0) >= 8 and not f.flags.rats and {} end,
      answers = { { "Poison them.", { lose = { grain = 0.2 }, deed = "wasted" } }, { "Leave them alone.", { flags = { rats = true }, later = { { 10, { mod = { { "speed", 0.85, 30, "cables" } }, say = "The rats have started on the cables." } }, { 25, { flags = { rats = false } } } } } } },
    },
    transporting_live_grox_them = {
      weight = 6, when = carrying("grox_alive"),
      answers = { { "Deliver it with the others.", { job = { pay = 1.17, item = "none" }, mood = { "The calf", -5, 15 }, deed = "left_animal" } }, { "Keep it.", { job = { item = "none" }, flags = { calf = true }, deed = "saved_animal", mood = { "The calf", 3, 30 }, later = { { 60, { flags = { calf = false, calf_grown = true }, say = "The calf is fully grown, and doesn't like strangers." } } } } } },
    },
    rifles_hold_ordered_governor = {
      weight = 6, when = carrying("rifles"),
      answers = { { "Sell them to the town.", { run = "rifles_town" } }, { "Deliver them as agreed.", { job = { item = "none" }, honour = -6, later = { { 12, { place = { rich = -0.25, people = -0.1 }, say = "The town next to {place} has been looted, with new rifles." } } } } } },
    },
    taking_six_dead_soldiers = {
      weight = 6, when = carrying("coffins"),
      answers = { { "Open it.", { job = { item = "none" }, goods = { looted_guns = 8, weapons = 3 }, hunt = { "the smuggler", 90, 90 } } }, { "Deliver it, and don't ask.", { job = { item = "none" }, money = 250, mod = { { "pay", 1.1, 25 } }, later = { { 20, { chance = { 0.4, { think = { ["$place"] = -60 }, run = "never_people", say = "A family on {place} has opened a coffin." }, {} } } } } } } },
    },
    water_board_calders_thirst = {
      weight = 6, when = carrying("water"),
      answers = { { "Give them a third of it.", { job = { pay = 0.67, item = "none" }, ports = 3, honour = 5, fame = 8, deed = "gave_away" } }, { "Sell it to them.", { run = "water_sold", ports = -3, honour = -7, fame = 5 } } },
    },
    crew_found_crates_full = {
      weight = 6, when = carrying("crates"),
      answers = { { "Tell your customer.", { days = 1, job = { item = "none" }, money = -80, honour = 2 } }, { "Fill the bottles with something from the engine room.", { days = 1, job = { item = "none" }, chance = { 0.5, {}, { think = { ["$client"] = -15 }, run = "never_again", say = "Your customer has been ill for a week, and knows why." } } } } },
    },
    youve_paid_deliver_saints = {
      weight = 6, when = carrying("bone"),
      answers = { { "Hurry.", { fuel = -5, job = { item = "none" } } }, { "Go to the Candle together.", { days = 3, job = { item = "none" }, think = { the_candle = 4 }, chance = { 0.5, { job = { pay = 2 }, say = "Yours is the real one." }, { job = { pay = 0 }, say = "Yours was a chicken's." } } } } },
    },
    prisoners_says_youve_got = {
      weight = 2, when = function(f) return f.prisoners[1] and not f.prisoners[1].leader and {} end,
      answers = { { "Hand him over anyway.", { money = 120, prisoners = { -1 }, honour = -5, deed = "sold_prisoners", hunt = { "the prisoner's brother", 120, 80 } } }, { "Look it up at Halfway.", { days = 2, run = "brother" } } },
    },
    carrying_mail_place_swarm = {
      weight = 9, when = function(f) return f.flags.dead_mail and {} end,
      answers = { { "Take the letters back.", { days = 7, ports = 5, honour = 6, run = "mail_over" } }, { "Open them.", { run = "letters_sold", mood = { "You opened the letters of the dead", -7, 20 }, honour = -5, flags = { dead_mail = false } } } },
    },
    servitor_cargo_soldiers_recognises = {
      weight = 6, when = function(f) local c, p = carrying("servitor")(f), somebody(f, function(q) return not F.is_ork(q) end) if c and p then c.person = p.id return c end end,
      answers = { { "Buy it from your customer.", { money = -300, job = "drop", person = "loyal", join = { { "combat_servitor", 1 } } } }, { "Leave it where it is.", { job = { item = "none" }, chance = { 0.5, { person = "leaves", think = { ["$client"] = -15 }, run = "never_again", job = "fail", say = "{name} was caught with the servitor at the dock." }, { person = "leaves", job = "fail", say = "{name} and the servitor are gone." } } } } },
    },
    jungle_plant_taking_collector = {
      weight = 6, when = carrying("plant"),
      answers = { { "Burn it.", { job = "drop", shut = { 2, 25 } } }, { "Let it grow.", { job = { pay = 2, item = "none" }, shut = { 2, 10 }, wound = 1 } } },
    },
    eggs_bought_cheaply_da = {
      weight = 6, when = function(f) return (f.ship.cargo.squig_eggs or 0) >= 2 and {} end,
      answers = { { "Catch them.", { wound = 3, run = "eggs" } }, { "Let the Orks deal with it.", { run = "eggs_eaten", mood = { "Squig for dinner", 3, 10 } }, only = function(f) return select(2, F.orks(f)) > 0 or "You have no Orks on board." end } },
    },
    hold_empty_fly_past = {
      when = function(f) return F.cargo(f) < F.capacity(f) * 0.35 and {} end,
      answers = { { "Bring them to him.", { run = "owner_job", days = 0.5 } }, { "Sell them.", { money = 400, honour = -4, mod = { { "listed", 1, 30, "listed" } } } } },
    },
    youve_got_rich_somebody = {
      weight = 2, when = function(f) local p = somebody(f) return f.money > 2500 and not f.flags.no_kidnap and p and { person = p.id } end,
      answers = { { "Pay.", { money = -450, later = { { 25, event = "youve_got_rich_somebody" } } } }, { "Follow the man who comes for the money.", { fight = { faction = "pirates", points = 140, type = "rescue", why = "This is where they've locked him up.", win = { flags = { no_kidnap = true }, fame = 10, deed = "brought_home" }, loss = { person = "dies" } } } } },
    },
    money_missing_wages_chest = {
      when = function(f) return #F.crew(f) >= 8 and f.money > 200 and {} end,
      answers = { { "Pay the missing wages yourself.", { wages = -1 } }, { "Search the ship.", { mood = { "They searched our bunks", -8, 14 }, deed = "punished" } }, { "Ask somebody who trusts you.", { wages = -0.3, mood = { "Whoever it was won't do it again", 3, 14 }, deed = "let_off" }, says = 2, only = function(f) for _, p in ipairs(F.companions(f)) do if p.loyal or p.like >= 60 then return true end end return "Nobody trusts you that much." end } },
    },
    best_fighters_turns_praying = {
      when = function(f) local p = best(f) return p and p.xp >= 6 and #F.crew(f) >= 10 and { person = p.id } end,
      answers = { { "Let him.", { person = "chaos", honour = -4 } }, { "Send him away.", { person = "leaves", leave = 2, deed = "punished" } } },
    },
    pilot_made_mistake_overnight = {
      when = function(f) return f.job_nr and {} end,
      answers = { { "Fly straight back.", { days = 1, fuel = -2 } }, { "Land, and search the place.", { days = 1.5, fuel = -8, chance = { 0.5, { goods = { metal = 9 }, money = 120 }, { goods = { relics = 1 } } }, deed = "bold" } } },
    },
    find_stowaway_board_different = {
      when = function(f) return f.turn > 20 and {} end,
      answers = { { "Hand him over to one of them.", { money = 900, honour = -6, hunt = { "whoever didn't get the stowaway", 100, 130 } } }, { "Hide him.", { honour = 5, deed = "lied", hunt = { "both of those who want the stowaway", 80, 150 }, later = { { 25, { money = 1700, say = "The stowaway has told you what he knows, and somebody has paid you not to repeat it." } } } } } },
    },
    people_crew_want_get = {
      when = function(f)
        local a = somebody(f, function(p) return not p.bond and not F.is_ork(p) and p.battles > 0 end)
        local b = a and somebody(f, function(p) return p ~= a and not p.bond and not F.is_ork(p) end)
        return b and { person = a.id, other = b.id }
      end,
      answers = { { "Do it.", { food = -3, mood = { "The wedding", 9, 20 }, run = "marry" } }, { "Say no.", { run = "no_wedding", mood = { "You said no", -3, 10 } } } },
    },
    orks_crew_thought_their = {
      weight = 3, when = function(f) return select(2, F.orks(f)) >= 5 and not f.ship.more_bunks and {} end,
      answers = { { "Leave it like that.", { run = "wall_out", mod = { { "ship_damage", 1.5 } } } }, { "Have it put back.", { money = -90, mod = { { "fights", 1.7, 60 } } } } },
    },
    kettles_last_stew_best = {
      weight = 3, port = true, when = function(f) return F.who(f, "kettle") and here(f) and F.PLACES[f.here.place] and not F.PLACES[f.here.place].orks and here(f) end,
      answers = { { "Pay for it.", { food = -1, money = -90, mood = { "The goose", 5, 14 } } }, { "Say that you haven't.", { mood = { "The goose", 5, 14 }, deed = "lied", chance = { 0.45, { say = "Kettle had thrown the feathers away in time." }, { ban = 60, think = { ["$ruler"] = -12 }, say = "They found the feathers." } } } } },
    },
    brother_amiel_refuses_eat = {
      weight = 4, when = with("brother_amiel", function(f) return select(2, F.orks(f)) > 0 and not F.has_room(f, "second_kitchen") end),
      answers = { { "Give the Orks a kitchen of their own.", { run = "kitchen", like = { brother_amiel = 5 } } }, { "Tell him to put up with it.", { wound = 1, like = { brother_amiel = -8 }, mod = { { "fights", 2.5, 30 } }, later = { { 30, { flags = { peace_on_board = 99999 }, say = "Brother Amiel and the Orks have stopped throwing plates." } } } } } },
    },
    little_tams_birthday_hes = {
      weight = 3, when = once("little_tams_birthday_hes", with("little_tam", function(f, p) return f.turn - p.since > 15 end)),
      answers = { { "Give him the rifle.", { money = -80, person = "better", like = { little_tam = 12 } } }, { "Have somebody give him lessons.", { like = { little_tam = -4 }, later = { { 30, { run = "tam_learns", like = { little_tam = 14 } } } } } } },
    },
    recruits_cant_shoot_march = {
      when = function(f) local p = somebody(f, function(q) return q.rank == 1 and q.battles < 3 and not F.is_ork(q) end) local home = F.pick(f, "events", F.map.places(f.world, function(q) return q.owner and F.FACTIONS[q.owner].law end)) return p and home and { person = p.id, place = home.id } end,
      answers = { { "Tell his father.", { money = 350, person = "leaves", think = { ["$ruler"] = 10 } } }, { "Keep him.", { person = "useless", run = "recruit_home", later = { { 60, { person = "better", say = "{name} has learned to shoot, march and make his bed." } } } } } },
    },
    nibs_won_everybodys_wages = {
      weight = 3, when = with("nibs"),
      answers = { { "Make him give it back.", { like = { nibs = -10 }, mod = { { "no_accounts", 1, 30 }, { "prices", 1.04, 30 } } } }, { "Let him keep it.", { mood = { "Nibs has our wages", -9, 7 }, like = { nibs = 6 } } }, { "Play him for it.", { chance = { 0.34, { mood = { "You beat Nibs at cards", 8, 14 }, fame = 3 }, { wages = -1, mood = { "Nibs has our wages, and yours", -5, 7 } } } } } },
    },
    dakka_dave_gets_recruits = {
      weight = 3, when = with("dakka_dave", function(f) return #F.crew(f, function(p) return p.rank == 1 end) >= 3 end),
      answers = {
        { "Let him.", { mod = { { "train", 2, 42 } }, like = { dakka_dave = 8 }, later = { { 7, { wound = 1 } }, { 14, { wound = 1 } }, { 21, { wound = 1 } }, { 28, { wound = 1 } }, { 35, { wound = 1 } } } } },
        { "Tell him to stop.", { like = { dakka_dave = -6 }, mood = { "Dave isn't a sergeant any more", -2, 14 } } },
      },
    },
    lamps_go_whenever_new = {
      when = function(f) local p = somebody(f, function(q) return q.rank == 1 and not F.is_ork(q) end) return p and not F.who(f, "psyker") and { person = p.id } end,
      answers = { { "Report him.", { person = "leaves", think = { vesper = 6, calder = 6, hollin = 6, navy = 6, inquisition = 12 }, deed = "reported_psyker" } }, { "Keep him.", { run = "psyker", deed = "hid_psyker" } }, { "Take him to the Candle.", { days = 2, person = "leaves", think = { the_candle = 12 }, honour = 4, deed = "hid_psyker" } } },
    },
    medic_treated_many_wounded = {
      weight = 3, when = function(f) return F.job_skill(f, "medic") >= 1 and #F.crew(f, function(p) return p.state == "wounded" end) >= 3 and {} end,
      answers = { { "Leave him at Mercy Annexe for ten days.", { mod = { { "no_medic", 1, 10 } } } }, { "Let him carry on.", { run = "tired_medic" } } },
    },
    find_report_about_yourself = {
      weight = 4, when = with("aurelie_voss", function(f, p) return p.like < 60 end),
      answers = {
        { "Burn it.", { like = { aurelie_voss = -10 }, deed = "burned_papers", think = { inquisition = -8 } } }, { "Read it, and put it back.", { mod = { { "ambush", 0.9, 60 } }, think = { inquisition = -3 }, say = "You know what the Inquisition knows about you, and where it is looking." } },
        { "Correct the mistakes, and give it to her.", { like = { aurelie_voss = 8 }, think = { inquisition = 10 }, deed = "told_truth" } },
      },
    },
    spare_ammunition_gone_garrick = {
      weight = 4, when = with("garrick_stile", function(f) return (f.ship.cargo.ammunition or 0) >= 3 end),
      answers = { { "Make him buy it back.", { like = { garrick_stile = -10 } } }, { "Take half of the money.", { lose = { ammunition = 1 }, money = 160, later = { { 4, { fight = { faction = "pirates", points = 120, type = "boarding_action", why = "The ship behind you has caught up, and it's shooting with your own ammunition." } } } } } } },
    },
    fennimore_quist_invited_governor = {
      weight = 4, port = true, when = function(f) return F.who(f, "fennimore_quist") and here(f) and F.ruler(f, f.here.place) and F.PLACES[f.here.place] and not F.PLACES[f.here.place].orks and here(f) end,
      answers = { { "Play along.", { food = -7, think = { ["$ruler"] = 15 }, mod = { { "pay", 1.25, 45 } }, like = { fennimore_quist = 8 }, deed = "lied", later = { { 45, { think = { ["$ruler"] = -10 }, say = "Somebody has told {ruler} the truth about your family." } } } } }, { "Cancel it.", { think = { ["$ruler"] = -12 }, like = { fennimore_quist = -8 }, mod = { { "no_accounts", 1, 30 } } } } },
    },
    mags_underhull_says_engine = {
      weight = 4, when = with("mags_underhull", function(f) return f.turn - (f.flags.serviced or 0) > 60 and not f.flags.cracked end),
      answers = { { "Stop, and look.", { days = 1, run = "serviced", like = { mags_underhull = 8 }, deed = "repaired" } }, { "Fly on.", { run = "cracked", like = { mags_underhull = -5 } } } },
    },
    ysaura_dane_bet_another = {
      weight = 4, when = with("ysaura_dane", function(f) return f.ship.fuel > 8 end),
      answers = { { "Let her race.", { fuel = -6, like = { ysaura_dane = 8 }, deed = "bold", chance = { 0.67, { wages = 1, say = "She won by an hour." }, { wages = -1, say = "She lost by a minute." } } } }, { "Say no.", { deed = "careful", mod = { { "speed", 0.85, 10 } } } } },
    },
    pick_distress_call_own = {
      when = function(f) return f.turn > 15 and {} end,
      answers = { { "Answer it.", { hunt = { "whoever has your voice", 60, 120 }, fame = 2 } }, { "Try to trace it.", { days = 1, goods = { metal = 7, brandy = 3, cloth = 4 } } } },
    },
    ships_fighting_both_them = {
      when = function(f) return f.count.jobs + f.count.wins >= 4 and {} end,
      answers = { { "Help the one that called first.", { run = "two_ships" } }, { "Help the other one.", { run = "two_ships" } } },
    },
    crew_hands_list_complaints = {
      weight = 8, when = function(f) return within(f, f.flags.hardship, 0, 12) and #F.crew(f) >= 6 and {} end,
      answers = { { "Ignore it.", { run = "leave_some" } }, { "Do something about the fair ones.", { run = "fair_ones", mood = { "You read the list", 6, 20 } } } },
    },
    someone_makes_offer_much = {
      weight = 4, when = function(f) return f.money < 300 and {} end,
      answers = { { "Take it without asking.", { chance = { 0.34, { fight = { faction = "pirates", points = 105, type = "ambush", why = "The offer was a trap." } }, { money = 650 } } } }, { "Turn it down.", { fame = -2, think = { free = -1 } } }, { "Ask somebody at his home port.", { days = 1, run = "look_closer" }, says = 1, only = function(f) return F.fame_or_friends(f) or "You don't know anybody there." end } },
    },
    town_throws_party_because = {
      port = true, when = function(f) return f.fame > 50 and here(f) end,
      answers = { { "Keep the thanks.", { think = { ["$place"] = 14 }, fame = 12, money = -220, deed = "lied", honour = -4 } }, { "Tell the town the truth.", { think = { ["$place"] = 20 }, honour = 6, deed = "told_truth" } } },
    },
    lord_offers_good_money = {
      weight = 6, port = true, when = function(f) return within(f, f.flags.arena_known, 0, 60) and here(f) and F.ruler(f, f.here.place) and here(f) end,
      answers = { { "Lose on purpose.", { money = 420, fame = -12, honour = -5, think = { ["$ruler"] = 15 } } }, { "Win it anyway.", { money = 150, fame = 18, think = { ["$ruler"] = -30 }, deed = "bold" } } },
    },
    find_grave_own_name = {
      when = function(f) return f.fame > 40 and {} end,
      answers = { { "Warn him.", { money = 210, honour = 4, days = 1 } }, { "Let it happen.", { honour = -3, mod = { { "dead", 1, 30 }, { "no_hire", 1, 30 } }, say = "Half of the sub-sector thinks that you're dead." } } },
    },
    young_man_wants_join = {
      port = true, when = function(f) return f.count.wins >= 3 and here(f) end,
      answers = { { "Send him away.", { later = { { 30, { hunt = { "a pirate's son", 100, 110 } } } } } }, { "Take him.", { join = { { "kasrkin", 1, rank = 3, tag = "avenger" } }, later = { { 30, { run = "avenger" } } } } } },
    },
    somebody_written_song_about = {
      weight = 3, port = true, when = function(f) return within(f, f.flags.big_win, 3, 50) and here(f) end,
      answers = { { "Pay him for another verse.", { money = -60, fame = 20, hunt = { "the captain in the song", 60, 110 } } }, { "Tell him what really happened.", { mood = { "You told it as it was", 6, 20 }, deed = "told_truth" } } },
    },
    walked_away_job_man = {
      weight = 5, when = function(f) return f.flags.walked and within(f, f.flags.walked.day, 5, 60) and {} end,
      answers = { { "Pay it.", { run = "bill" } }, { "Don't.", { run = "no_bill", mod = { { "advance", 0, nil, "no_advance" } }, honour = -3 } } },
    },
    meet_ship_left_behind = {
      weight = 8, when = function(f) return within(f, f.flags.ran_from, 1, 60) and {} end,
      answers = { { "Stay, and help them repair it.", { days = 3, honour = 6, flags = { ran_from = false }, deed = "brought_home" } }, { "Fly past.", { mod = { { "hire", 0.25, 60 } }, honour = -5, flags = { ran_from = false }, deed = "left_behind" } } },
    },
    cargo_dumped_last_week = {
      weight = 9, port = true, when = function(f) return f.flags.dumped and f.flags.dumped.worth > 40 and within(f, f.flags.dumped.day, 1, 40) and here(f) end,
      answers = { { "Buy it back.", { run = "dumped_back" }, only = function(f) return f.money >= f.flags.dumped.worth * 0.5 or "You can't pay for it." end }, { "Find out who he got it from.", { days = 1, run = "dumped_trace", fight = { faction = "pirates", points = 125, type = "storm_the_stronghold", why = "This is where your cargo went.", win = { goods = { brandy = 5, cloth = 8, metal = 5 } } } } } },
    },
    pirate_captain_stops_ship = {
      weight = 6, when = function(f) return within(f, f.flags.let_go, 40, 400) and {} end,
      answers = { { "Remind him.", { run = "old_mercy" } }, { "Offer him a job.", { run = "old_mercy", join = { { "sergeant", 1, rank = 3 }, { "cadian", 5 } }, hunt = { "the pirates he left", 100, 120 } } } },
    },
    merchant_ship_keeps_flying = {
      when = function(f) return (f.count.wins >= 6 or (f.opinion.pirates or 0) > 15) and {} end,
      answers = { { "Let it.", { mod = { { "speed", 0.85, 8 } }, ports = 1.5 } }, { "Charge him for it.", { mod = { { "speed", 0.85, 8 } }, money = 130, later = { { 4, { chance = { 0.4, { fight = { faction = "pirates", points = 115, type = "convoy", why = "Somebody has attacked the merchant who pays you." } }, {} } } } } } }, { "Lose him.", { honour = -4, fuel = -2 } } },
    },
    brought_forty_refugees_mining = {
      weight = 9, when = function(f) local l = f.flags.landed_guests return l and within(f, l.day, 12, 80) and not f.world.places[l.place].gone and { place = l.place, n = l.n } end,
      answers = {
        { "Go back, and pay the owner.", { days = 2, money = -320, honour = 9, run = "landed", ports = 2 } }, { "Go back, and fight his guards.", { run = "landed", honour = 7, fight = { faction = "pirates", points = 120, type = "rescue", why = "They're locked in at night, and the guards have the key.", win = { fame = 12, join = { { "conscript", 4 } }, deed = "brought_home" } } }, says = 1 },
        { "Call the owner.", { run = "call_owner", honour = -14, leave = 3, deed = "sold_prisoners" }, says = 2 },
      },
    },
    threw_somebody_off_ship = {
      weight = 9, port = true, when = function(f) local t = f.flags.thrown_off return t and within(f, t.day, 10, 200) and here(f) and F.place(f).owner and F.FACTIONS[F.place(f).owner].law and { place = f.here.place, name = t.name } end,
      answers = { { "Apologise.", { run = "taken_back" } }, { "Don't.", { days = 1, run = "every_crate" } } },
    },
    behind_debts_man_sent = {
      weight = 9, when = function(f) return f.debt and within(f, f.debt_since, 20, 999) and {} end,
      answers = { { "Pay, and offer him a place in your crew.", { run = "pays_debt" }, only = function(f) return f.money >= f.debt or "You can't pay it." end }, { "Lay another plate on the table.", { later = { { 30, { run = "guest_leaves" } } } } } },
    },
    damaged_ship_following_three = {
      weight = 9, when = function(f) return within(f, f.flags.shelled, 3, 60) and {} end,
      answers = { { "Take them to a port.", { money = -180, honour = 9, ports = 5, flags = { shelled = false } } }, { "Tell them to stop following you.", { mood = { "That ship", -9, 25 }, honour = -5, flags = { shelled = false } } } },
    },
    something_eating_bodies_cold = {
      weight = 9, when = function(f) return within(f, f.flags.rippers, 1, 60) and {} end,
      answers = { { "Hunt them from room to room.", { days = 1, wound = 2, run = "rippers_gone" } }, { "Seal the deck, and burn it out.", { run = "store_burnt", lose = { grox = 1, grain = 0.3 } } } },
    },
    since_orks_boarded_ship = {
      weight = 9, when = function(f) return within(f, f.flags.spores, 14, 120) and {} end,
      answers = { { "Burn it out.", { shut = { 3, 4 }, run = "spores_gone" } }, { "Leave it.", { run = "spores_gone", later = { { 30, { join = { { "slugga_boy", 6, squeeze = true } }, say = "Six young Orks have come out of the air ducts, and they think that you're their boss." } } } } } },
    },
    lord_youve_sworn_loyalty = {
      weight = 9, when = function(f)
        if not f.oath or not within(f, f.flags.tithe_due, 0, 60) then return nil end
        local p = F.pick(f, "events", F.map.of(f.world, f.oath.faction))
        return p and { place = p.id, client = f.oath.to }
      end,
      answers = { { "Collect it.", { run = "tithe", think = { ["$place"] = -25 }, honour = -5, place = { rich = -0.08 }, also = "never_people" } }, { "Pay it yourself.", { money = -240, run = "tithe", think = { ["$place"] = 18 }, honour = 5 } }, { "Tell him that there was nothing left.", { run = "tithe_lie", think = { ["$place"] = 10 }, deed = "lied" } } },
    },
    garrison_left_behind_sent = {
      weight = 20, when = function(f) return f.flags.report and f.holds[f.flags.report] and { place = f.flags.report } end,
      answers = { { "Go and look.", { days = 2, run = "look_at_garrison" } }, { "It's a quiet place.", { later = { { 7, { run = "garrison_leaves", say = "Your garrison on {place} has gone home." } } }, flags = { report = false } } } },
    },
    three_ships_ask_help = {
      when = function(f) return f.fame > 110 and f.honour > 5 and {} end,
      answers = { { "Help the merchant.", { money = 320, days = 0.5, think = { navy = -3 } } }, { "Help the Navy patrol.", { days = 0.5, think = { navy = 12 }, mod = { { "searches", 0, 60 } } } }, { "Help the refugees.", { days = 0.5, honour = 6, join = { { "conscript", 6 } }, think = { navy = -3 } } } },
    },
    name_bad_merchant_surrenders = {
      weight = 5, when = function(f) return f.honour <= -18 and {} end,
      answers = { { "Take his cargo.", { goods = { cloth = 9, brandy = 4 }, honour = -7, mod = { { "ambush", 1.3, 90 } }, think = { free = -5 } } }, { "Tell him to keep it.", { honour = 7, ports = 1 } } },
    },

    -- Not of the sixty: what the rest of the rules asks you.
    caught = {
      text = function(f, ctx) local p = them(f, ctx) return p and C.fill(p.name and "{who} has caught up with you, with enough people for a battle of about {n} points." or "{who} have caught up with you. There are enough of them for a battle of about {n} points.", { who = p.name or p.kind == "pirate" and "Pirates" or F.faction_name(f, p.faction), n = ctx.n }) or "They are gone." end,
      answers = {
        { "Fight.", { run = "fight_them" }, note = strengths }, { "Pay them to go away.", { run = "pay_them" }, only = function(f, ctx) local p = them(f, ctx) return p and (p.kind == "pirate" or p.kind == "freebooter") and f.money >= 60 or "They don't want your money." end,
          note = function(f) return ("It costs you %d Thrones."):format(math.max(60, f.money * 0.2)) end },
        { "Throw the cargo out, and run.", { run = "dump" }, only = function(f, ctx) local p = them(f, ctx) return p and p.kind ~= "hunter" and F.cargo(f) > 6 or "They don't want your cargo." end,
          note = function() return "They stop to pick it up. You keep a fifth of it, and enough food for ten days." end },
        { "Run.", { run = "run_away" }, note = function(f, ctx) local p = them(f, ctx) return p and (F.map.speed(f.world, p) < F.fastest(f) and "You're faster than they are, but they're close." or "They're faster than you.") .. " If it doesn't work, you have to fight." end },
        { "Talk to them.", { run = "talk_them" }, note = function() return "It works more often when people know you. If it doesn't, you have to fight." end },
      },
    },
    hail = {
      text = function(f, ctx) local p = them(f, ctx) return p and C.fill("You're close enough to see their faces: {who}, about {n} points strong.", { who = ({ trader = "a trader", pirate = "pirates", convoy = "a convoy", refugees = "refugees", inquisitor = "the Inquisitor's ship", swarm = "the swarm" })[p.kind] or F.faction_name(f, p.faction), n = ctx.n }) or "They are gone." end,
      answers = { { "Attack.", { run = "rob_them" }, note = function(f, ctx) local p = them(f, ctx) return strengths(f, ctx) .. (p and p.kind ~= "pirate" and p.kind ~= "hunter" and p.kind ~= "swarm" and " It's robbery, and everybody on their side will hear about it." or "") end }, { "Ask for news.", { run = "their_news" }, only = function(f, ctx) local p = them(f, ctx) return p and p.kind ~= "swarm" and p.kind ~= "pirate" or "They don't talk." end, note = function() return "For three days you know where everybody is." end }, { "Let them go.", {}, note = function() return "Nothing happens." end } },
    },
    two_fighting = {
      text = function(f, ctx)
        local a, b = both(f, ctx)
        return a and b and C.fill("{one} and {two} are fighting here. The first of them brought about {n} points of troops, and the second about {m}.", { one = F.upper(F.party_name(f, a)), two = F.party_name(f, b), n = ctx.n, m = ctx.m }) or "The fight is over, and both of them are gone."
      end,
      answers = { help(true, "help_one"), help(false, "help_other"), { "Stay out of it.", {}, note = function() return "They fight it out, and the stronger side usually wins." end } },
    },
    captain_dared = {
      text = function(f, ctx)
        return C.fill(ctx.beaten and "{name} beat you during the battle, and everybody saw it. He says that he is the captain now." or "{name} has noticed that you're hurt. He says that a captain has to be the biggest Ork on board, and that this is him now.", { name = ctx.name })
      end,
      answers = {
        { "Fight him.", { run = "fight_dared" }, note = function(f, ctx) return ("You'd win about %d times in 10. If you lose, he leaves with a third of your money, and some of your crew go with him."):format(C.round(odds(f, ctx) * 10)) end },
        { "Give him teef.", { run = "pay_dared" }, only = function(f) return f.money >= 80 or "You don't have enough." end, note = function(f) return ("It costs you %d Thrones, and he forgets about it for a while."):format(math.max(80, f.money * 0.15)) end },
        { "Let him give orders too.", { run = "share_dared" }, note = function() return "He never leaves you after that, but the crew don't like having two bosses, and morale drops for 25 days." end },
      },
    },
    swarm_comes = {
      text = function(f, ctx) return C.fill("The swarm has come to {place}, and you're here.", { place = F.place_name(f, ctx.place) }) end,
      answers = {
        { "Stay, and fight beside the garrison.", { fight = { faction = "swarm", points = 330, type = "last_stand", why = "The swarm has come to eat this place, and you stayed.", win = { run = "swarm_held" } } } },
        { "Get as many out as you can.", { fight = { faction = "swarm", points = 180, type = "evacuation", why = "There's still time for one more ship.", win = { run = "swarm_out", honour = 8, fame = 20 } } } }, { "Leave.", { run = "swarm_leave", deed = "ran" } },
      },
    },
    brill_finds_out = {
      text = function() return "Sergeant Brill has read the number on one of Garrick's old rifles. It's the kind that killed her section, and he sold them. She wants him off the ship." end,
      answers = { { "She's right. He has to go.", { run = "brill_stays" } }, { "He's worth more to you.", { run = "garrick_stays", honour = -6 } } },
    },
  }
  function RUN.swarm_leave(f)
    local id = f.here and f.here.place
    if not id then return end
    local to = F.next_port(f, id)
    f.busy = nil
    if to then F.travel(f, { place = to }) end
  end
  for id, r in pairs(R) do
    r.id = id
    E[id] = r
  end
  function F.fame_or_friends(f)
    for id, n in pairs(f.opinion) do if n >= 20 and f.world.places[id] then return true end end
    return f.fame >= 60
  end

  -- Telling them. -------------------------------------------------------------------------------------------------------
  --- Begins an event. forced: it's due, so its own conditions don't matter when ctx says what it's about.
  function F.start_event(f, id, ctx, forced)
    local r = E[id]
    if not r or F.stops(f) then return false end
    local about = r.when and r.when(f)
    if not about and not (forced and (not r.when or next(ctx or {}))) then return false end
    about = about or ctx or {}
    for k, v in pairs(ctx or {}) do about[k] = about[k] or v end
    local p = about.person and C.person(f, about.person)
    if p then about.name = p.name end
    f.event = { id = id, ctx = about, day = f.turn }
    f.told[id] = f.turn
    if f.stop == nil then f.world.stop = true end
    return true
  end
  --- One of those that can happen now, on the way or in a port.
  function F.draw_event(f, memory, port)
    local list = {}
    for _, id in ipairs(C.sorted(E)) do
      local r = E[id]
      if r.when and (r.port == true) == (port == true) and not (f.told[id] and f.turn - f.told[id] < memory) then
        local about = r.when(f)
        if about then list[#list + 1] = { id = id, weight = r.weight or 1 } end
      end
    end
    if #list == 0 then return false end
    return F.start_event(f, C.weighted(f, "events", list).id)
  end
  --- What stands on the page: { id, text, answers = { { text, says, can, why } } }. `says` is the design's sentence about it.
  function F.event(f)
    local e = f.event
    if not e then return nil end
    local r, text, out = E[e.id], TEXTS[e.id], {}
    for i, a in ipairs(r.answers) do
      local can = not a.only or a.only(f, e.ctx)
      if a[2].money and a[2].money < 0 and f.money < -a[2].money then can = "You can't pay for it." end
      out[i] = { text = type(a[1]) == "function" and a[1](f, e.ctx) or a[1], says = text and text.choices[a.says or i] or a.note and a.note(f, e.ctx), can = can == true, why = can ~= true and can or nil }
    end
    return { id = e.id, text = r.text and r.text(f, e.ctx) or text.text, answers = out }
  end
  function F.answer(f, index)
    local now = F.event(f)
    local a = now and now.answers[index]
    if not a or not a.can then return false, a and a.why end
    local e = f.event
    F.now, f.event, f.stop = f, nil, nil
    F.effect(f, E[e.id].answers[index][2], e.ctx)
    return true
  end
end
