-- You: who you were, what you can do, what your past still wants from you, and how it ends.
-- f.you = { id = a person of the crew, background, level, xp, points, skills = { id = 0 to 10 }, leads }.
local W = MnB40k

return function(F, C)
  local TEXTS = W.data("freeplay").backgrounds
  local LEVEL, LEVELS, SKILL = 90, 30, 10

  F.SKILLS = {
    leadership = "You can lead seven more people, and morale is higher.", trade = "You buy cheaper and sell for more.", medicine = "Fewer of your people die, and the wounded recover sooner.",
    engineering = "Repairs and rooms are cheaper.", piloting = "The ship is faster, and you get away more often.", tactics = "Your people learn faster, and fight better without you.",
    stealth = "You sneak past patrols, wardens and customs.", talking = "People believe you.",
  }
  function F.skill(f, id) return f.you and f.you.skills[id] or 0 end
  --- Experience for yourself.
  function F.gain(f, n)
    local you = f.you
    you.xp = you.xp + n * (F.has_room(f, "library") and 1.25 or 1)
    while you.level < LEVELS and you.xp >= LEVEL * you.level * (you.level + 1) / 2 do
      you.level, you.points = you.level + 1, you.points + 1
      F.say(f, "You've learned something new. You're at level {n}.", { n = you.level })
    end
  end
  function F.learn_skill(f, id)
    if f.you.points < 1 or not F.SKILLS[id] or F.skill(f, id) >= SKILL then return false end
    f.you.points, f.you.skills[id] = f.you.points - 1, F.skill(f, id) + 1
    return true
  end

  -- The questions about your past. Each answer is a skill, and somebody who remembers.
  F.QUESTIONS = {
    { "What did your parents do?", { "They kept a shop at the docks.", { trade = 1 }, { vesper_ix = 8 } }, { "They farmed.", { medicine = 1 }, { harrows_tithe = 8 } }, { "They worked in a foundry.", { engineering = 1 }, { anvil_secundus = 8 } } },
    { "What got you into trouble as a child?", { "Talking.", { talking = 1 }, { tollivers_knot = 8 } }, { "Going where I wasn't allowed.", { stealth = 1 }, { slip = 8 } }, { "Fighting.", { tactics = 1 }, { gants_furnace = 8 } } },
    { "Who taught you the most?", { "A sergeant.", { leadership = 1 }, { pilgrim_anchorage = 8 } }, { "A pilot.", { piloting = 1 }, { halfway = 8 } }, { "A surgeon.", { medicine = 1 }, { mercy_annexe = 8 } } },
    { "Who can't stand you?", { "A customs officer on Vesper.", { stealth = 1 }, { vesper_ix = -10 } }, { "A merchant on Calder's Thirst.", { trade = 1 }, { calders_thirst = -10 } }, { "A captain of the Navy.", { piloting = 1 }, { captain_falk = -15 } } },
  }

  -- leads: whom you can lead beyond what everybody can. hunt: { who, days, strength, faction }.
  F.BACKGROUNDS = {
    guard_deserter = { ship = "old_lander", at = "tollivers_knot", money = 1000, unit = "sergeant", crew = { { "cadian", 4, rank = 2 } }, skills = { tactics = 2, stealth = 1 }, hunt = { "your old regiment", 9999, 130, "vesper" }, think = { vesper = -10 } },
    a_rogue_traders_unwanted_heir = { ship = "the_heirs_yacht", fuel = 0, at = "vesper_ix", money = 1400, unit = "officer_of_the_fleet", crew = { { "cadian", 2 }, { "vox_operator", 1 } }, skills = { trade = 2, talking = 1 }, hunt = { "your cousins", 9999, 90 }, fame = 40 },
    bounty_hunter = { ship = "cutter", at = "halfway", money = 1100, unit = "kasrkin", crew = { { "cadian", 1, rank = 2 } }, rooms = { "brig" }, skills = { stealth = 2, tactics = 2 }, hunt = { "somebody on your list", 200, 60, "pirates" }, fame = 40 },
    hive_ganger = { ship = "barge", at = "slip", money = 2200, unit = "sergeant", crew = { { "conscript", 6, rank = 2 } }, skills = { stealth = 2, leadership = 1 }, hunt = { "your old gang", 9999, 100, "pirates" }, think = { vesper_ix = -10 } },
    freebooter_ork = { ship = "ork_lander", at = "ork_embassy", money = 800, army = "orks", origin = "freebooterz", unit = "nob", crew = { { "slugga_boy", 8 }, { "shoota_boy", 4 }, { "gretchin", 6 } }, leads = 12, skills = { leadership = 2, tactics = 1 }, hunt = { "your old boss", 9999, 190, "freebooterz" }, think = { freebooterz = 15, goffs = 10, vesper = -20, calder = -20, hollin = -20, navy = -25 }, honour = -5 },
    navy_pilot = { ship = "cutter", at = "little_harrow", money = 900, unit = "officer_of_the_fleet", crew = { { "cadian", 2 } }, rooms = { "fighter_bay" }, fighter = true, skills = { piloting = 3 }, hunt = { "the Navy's court", 9999, 160, "navy" }, think = { navy = -30 }, ports = 8, honour = 15 },
    cook = { ship = "barge", at = "harrows_tithe", money = 1200, unit = "conscript", crew = { { "conscript", 4 }, { "cadian", 2 } }, skills = { trade = 1, talking = 2 }, goods = { grain = 14, grox = 8, brandy = 2 } },
    tithe_clerk = { ship = "barge", at = "bridle", money = 1200, unit = "conscript", crew = { { "cadian", 3 } }, skills = { trade = 3 }, hunt = { "the tithe office", 9999, 110, "calder" }, knows = true, think = { calder = -10 } },
    preacher = { ship = "pilgrim_hauler", at = "saint_orlans_rest", money = 1200, unit = "ministorum_priest", crew = { { "conscript", 40, unpaid = true } }, leads = 34, skills = { leadership = 1, talking = 2 }, goods = { grain = 45 }, honour = 15 },
    tech_priest = { ship = "salvage_claw", at = "anvil_secundus", money = 1000, unit = "enginseer", crew = { { "combat_servitor", 2 }, { "cadian", 2 } }, skills = { engineering = 3 }, think = { anvil_secundus = -10, magos_ferrin = -15 } },
    escaped_prisoner = { ship = "cutter", at = "saint_orlans_rest", money = 650, unit = "conscript", crew = { { "conscript", 2 } }, skills = { stealth = 4 }, hunt = { "the wardens", 9999, 100, "vesper" }, think = { bridle = -30 } },
    colonel_without_a_regiment = { ship = "old_lander", at = "pilgrim_anchorage", money = 1100, unit = "platoon_commander", crew = { { "cadian", 3 }, { "sergeant", 1 } }, skills = { leadership = 3, tactics = 2 }, hunt = { "the families", 9999, 60 }, fame = 60, honour = 5 },
  }

  -- What your past still wants, in steps and with two ends like a companion's.
  F.GOALS = {
    guard_deserter = {
      wants = "Command is covering up who shelled your platoon, and you can prove it.",
      steps = { { "Find the gunner who gave you the numbers. He's in a bed on Mercy Annexe.", at = "mercy_annexe" }, { "Buy the battery's log from a clerk on Anvil Secundus.", at = "anvil_secundus", pay = 300 } },
      ends = { { "Clear your name with it on Vesper.", { run = "hunt_over", think = { vesper = 30, navy = 10 }, honour = 8, fame = 20 } }, { "Sell it to those who want it to stay a secret.", { money = 1200, honour = -12 } } },
    },
    a_rogue_traders_unwanted_heir = {
      wants = "The licence is yours if you're a better trader than your three cousins.",
      steps = { { "Earn 3000 Thrones by trading.", count = "traded", n = 3000 }, { "Show your books to the registry on Vesper.", at = "vesper_ix" } },
      ends = { { "Take the licence.", { run = "licence", fame = 40 } }, { "Sell it to your cousins.", { money = 2600, run = "hunt_over" } } },
    },
    bounty_hunter = {
      wants = "There are three people on your list. Somebody has put a price on the man who gave it to you as well.",
      steps = { { "Bring in three people whom somebody is looking for.", count = "bounties", n = 3 }, { "Your client waits at Tolliver's Knot with the next list.", at = "tollivers_knot" } },
      ends = { { "Go on working for him.", { mod = { { "bounty", 1.35 } }, money = 200 } }, { "Hand him in.", { money = 1300, honour = 5, think = { vesper = 10 }, hunt = { "your client's friends", 120, 120 } } } },
    },
    hive_ganger = {
      wants = "Your old gang wants its cash box back, with 1200 Thrones in it.",
      steps = { { "They're waiting for an answer on Vesper.", at = "vesper_ix" } },
      ends = { { "Give it back.", { money = -1200, run = "hunt_over", ports = 10, flags = { kin = true } } }, { "Tell them to come and get it.", { fight = { faction = "pirates", points = 170, type = "street_by_street", why = "Your old gang has come to get its cash box.", win = { run = "hunt_over", fame = 20 } } } } },
    },
    freebooter_ork = {
      wants = "Da ship's yours if you'z da biggest. Your old boss finks he is.",
      steps = { { "Tell him where to meet you, at the Embassy.", at = "ork_embassy" }, { "Beat him.", at = "ork_embassy", fight = { faction = "freebooterz", points = 200, type = "proppa_scrap", why = "Your old boss wants his ship and his hat back." } } },
      ends = { { "Keep his other ships.", { run = "old_boss", think = { freebooterz = 20 }, fame = 30 } }, { "Sell them back to his Boyz.", { money = 2000, run = "hunt_over", think = { freebooterz = 5 } } } },
    },
    navy_pilot = {
      wants = "The refugees you didn't fire on can say what happened.",
      steps = { { "One of them is a nurse on Mercy Annexe.", at = "mercy_annexe" }, { "A family of them farms on Little Harrow.", at = "little_harrow" }, { "The hearing is at Pilgrim Anchorage.", at = "pilgrim_anchorage" } },
      ends = { { "Let them speak before the court.", { run = "hunt_over", think = { navy = 45, commodore_sable = -20, captain_falk = 30 }, honour = 5 } }, { "Have it read out on every vox instead.", { ports = 12, fame = 50, think = { navy = -15 } } } },
    },
    cook = {
      wants = "Somebody important will ask you to cook for him, sooner or later.",
      steps = { { "Governor Ulm on Harrow's Tithe has a feast in the second month.", at = "harrows_tithe", after = 35 }, { "One of his enemies has left a small bottle in your kitchen. Buy what the feast needs.", at = "harrows_tithe", pay = 120 } },
      ends = { { "Cook the best dinner of his life.", { money = 500, think = { governor_ulm = 40, calder = 15 }, fame = 25 } }, { "Use the bottle.", { money = 1600, honour = -20, run = "poison", think = { governor_orlov = 25 } } } },
    },
    tithe_clerk = {
      wants = "A tenth of the tithe goes to a world that doesn't exist. Your books say so, and somebody would pay a lot for them.",
      steps = { { "Look up the ships that carried it in the book at Halfway.", at = "halfway" }, { "One of them unloads at Slip.", at = "slip", pay = 150 } },
      ends = { { "Give the books back, and tell them what's in them.", { run = "hunt_over", think = { calder = 25, vesper = 10 }, money = 700, honour = 8 } }, { "Sell what you know to the one who did it.", { money = 3200, honour = -10, think = { governor_ulm = 10 } } } },
    },
    preacher = {
      wants = "They think that faith is enough. You have to find something that really kills the swarm, before they stop believing.",
      steps = { { "The archive on Anvil Secundus has a list of old weapons.", at = "anvil_secundus" }, { "One of them was used on Lament, eleven years ago.", at = "lament" }, { "It needs a machine spirit that still works. Look in the hulk.", at = "mother_of_splinters" } },
      ends = { { "Build it into your ship.", { flags = { weapon = true }, mood = { "It works", 10, 60 } } }, { "Give it to the governments, and show them how.", { run = "weapon_shared", ports = 10, fame = 40 } } },
    },
    tech_priest = {
      wants = "You have one part of the machine. There are two more.",
      steps = { { "A Mek on Da Big Scrap uses the second part as a stove.", at = "da_big_scrap", pay = 250 }, { "The third is in the hulk.", at = "mother_of_splinters" }, { "Put it together in the workshop on Anvil Secundus.", at = "anvil_secundus", days = 3 } },
      ends = { { "Give it to your order. It heats a room for ever, without any fuel.", { think = { anvil_secundus = 30, magos_ferrin = 40 }, money = 500 } }, { "Keep it, and run your ship with it.", { mod = { { "fuel_use", 0.1 } }, hunt = { "your order", 9999, 140, "hollin" } } } },
    },
    escaped_prisoner = {
      wants = "Your file is in Block Omega. It says what you were locked up for.",
      steps = { { "Get a plan of the block from somebody at Slip.", at = "slip", pay = 120 }, { "Get in.", at = "bridle", fight = { faction = "vesper", points = 130, type = "infiltration", why = "Your file is in Block Omega, and so are the wardens.", think = -10 } } },
      ends = { { "Read it. You saw what Governor Lang did, and there are others who saw it.", { run = "witness", fame = 15 } }, { "Burn it, and all the others with it.", { run = "hunt_over", deed = "burned_papers", honour = -3, think = { free = 10 } } } },
    },
    colonel_without_a_regiment = {
      wants = "You carry a list of everybody who died under your command. Some of their families want to hear why.",
      steps = { { "Go to the families on Gant's Furnace.", at = "gants_furnace", pay = 100 }, { "Go to those on Harrow's Tithe.", at = "harrows_tithe", pay = 100 }, { "The last ones are on Thornmere, and they won't open the door for a day.", at = "thornmere", days = 1 } },
      ends = { { "Tell them the truth, all of it.", { run = "regiment", honour = 10 } }, { "Tell them that nobody could have known.", { run = "regiment", deed = "lied", honour = -8 } } },
    },
  }
  for id, g in pairs(F.GOALS) do g.name = TEXTS[id].name end

  function F.RUN.hunt_over(f) table.remove(f.hunts, 1) end
  function F.RUN.licence(f)
    F.RUN.hunt_over(f)
    f.flags.licence = true
    F.mod(f, "prices", 0.94)
    F.claim(f, 40, "The licence")
  end
  function F.RUN.old_boss(f)
    F.RUN.hunt_over(f)
    f.fleet = (f.fleet or 0) + 2
  end
  function F.RUN.poison(f)
    F.replace_leader(f, "governor_ulm")
    F.hunt(f, "Governor Ulm's sons", 150, 130, "calder")
  end
  function F.RUN.weapon_shared(f)
    for _, p in ipairs(F.map.places(f.world)) do p.full, p.troops = p.full * 1.2, p.troops * 1.2 end
    f.war.eats = f.war.eats + 12
  end
  function F.RUN.witness(f)
    F.RUN.hunt_over(f)
    F.show_place(f, "the_quiet_moon")
  end
  --- The colonel's old soldiers come back, one at a time.
  function F.RUN.regiment(f)
    F.RUN.hunt_over(f)
    for i = 1, 10 do F.effect(f, { later = { { i * 9, { run = "old_soldier" } } } }) end
  end
  function F.RUN.old_soldier(f)
    local p = F.join(f, "kasrkin", 1, { rank = 4, squeeze = true })[1]
    F.say(f, "{name} served under you once. He's back.", { name = p.name })
  end

  function F.start_you(f, rule)
    local o = f.options
    f.you = { background = o.background, level = 1, xp = 0, points = 2, skills = C.copy(rule.skills or {}), leads = rule.leads }
    f.ship = { cargo = {}, rooms = {}, kind = rule.ship, hull = 1, fuel = 0 }
    F.change_ship(f, rule.ship, o.ship)
    f.ship.fuel, f.ship.fighter = rule.fuel or 24, rule.fighter
    for _, id in ipairs(rule.rooms or {}) do F.add_room(f, id) end
    local you = F.join(f, rule.unit, 1, { rank = 2, name = o.name, squeeze = true })[1]
    you.you, f.you.id, f.leader = true, you.id, you.id
    for _, c in ipairs(rule.crew) do
      for _, p in ipairs(F.join(f, c[1], c[2], { rank = c.rank })) do p.unpaid = c.unpaid end
    end
    f.money = rule.money
    local w = f.world
    f.party = F.map.add(w, "you", "you", w.places[rule.at], { strength = 0 }).id
    F.load(f, "grain", 14)
    F.load(f, "grox", 4)
    F.load(f, "ammunition", 5)
    for _, g in ipairs(C.sorted(rule.goods or {})) do F.load(f, g, rule.goods[g]) end
    for id, n in pairs(rule.think or {}) do f.opinion[id] = n end
    if rule.ports then for id in pairs(w.places) do f.opinion[id] = (f.opinion[id] or 0) + rule.ports end end
    if rule.hunt then F.hunt(f, unpack(rule.hunt)) end
    if rule.knows then f.flags.all_prices = true end
    for i, a in ipairs(o.answers or {}) do
      local answer = F.QUESTIONS[i][a + 1]
      for id, n in pairs(answer[2]) do f.you.skills[id] = F.skill(f, id) + n end
      for id, n in pairs(answer[3]) do f.opinion[id] = (f.opinion[id] or 0) + n end
    end
    f.quests[o.background] = { step = 1, day = 0 }
    if o.background == "preacher" then f.flags.faith = 170 end
  end
  function F.you_day(f)
    F.dared_day(f)
    -- The preacher's people wait for a weapon, and not for ever.
    if f.flags.faith and f.turn >= f.flags.faith then
      f.flags.faith = nil
      if not f.quests.preacher.done then
        F.say(f, "Your people have stopped believing that you will find anything.")
        F.desert(f, 20, "they have lost their faith")
      end
    end
  end

  -- The end. ------------------------------------------------------------------------------------------------------------
  --- You went down, and it could have been the last time. Gives true when somebody goes on.
  function F.you_die(f, how)
    local you = F.you(f)
    if f.options.heir then
      local best
      for _, p in ipairs(F.crew(f, function(q) return not q.you and q.state ~= "taken" end)) do if not best or p.rank * 100 + p.xp > best.rank * 100 + best.xp then best = p end end
      if best then
        you.you = nil
        C.kill(f, you, how)
        best.you, best.companion, best.like, best.merc = true, nil, nil, nil
        f.you.id, f.leader, f.you.skills.leadership = best.id, best.id, math.floor(F.skill(f, "leadership") / 2)
        F.say(f, "{name} takes over.", { name = best.name })
        return true
      end
    end
    if f.options.one_life or f.options.heir then
      F.finish(f, "dead", how)
      return false
    end
    F.wound(f, you, 8)
    return true
  end
  --- You stop, and hear what became of everybody.
  function F.retire(f)
    if F.stops(f) and f.stop ~= "captive" then return false end
    F.finish(f, "retired")
    return true
  end
  --- f.over = { how, day, people, places, war }: lists of lines.
  function F.finish(f, how, words)
    local w, people, places, war = f.world, {}, {}, {}
    local function line(list, text, names) list[#list + 1] = C.fill(text, names) end
    for _, p in ipairs(f.people) do
      if p.companion then
        local q = f.quests[p.companion]
        line(people, p.state == "taken" and "{name} is still a prisoner." or q and q.done and "{name} got what he wanted, and talks about you when he's asked." or p.loyal and "{name} stayed until the last day, and still writes to you."
          or q and "{name} never got what he asked you for." or "{name} found another ship.", { name = p.name })
      end
    end
    for _, d in ipairs(f.dead) do if #people < 40 and (d.battles > 5) then line(people, "{name} {how}.", { name = d.name, how = d.how }) end end
    for _, id in ipairs(C.sorted(w.places)) do
      local p, likes = w.places[id], f.opinion[id] or 0
      local name = { place = F.place_name(f, id) }
      if p.gone then line(places, likes > 20 and "{place} was eaten, and those who got out say that you tried." or "{place} was eaten.", name)
      elseif not p.hidden and likes > 40 then line(places, "On {place} they name children after you.", name)
      elseif not p.hidden and likes < -40 then line(places, "On {place} they still ask every ship if you're on it.", name)
      elseif p.rich > 1.25 then line(places, "{place} has never been richer.", name)
      elseif p.rich < 0.6 and p.people > 0 then line(places, "Hardly anybody is left on {place}.", name) end
    end
    for _, id in ipairs(C.sorted(w.factions)) do
      local n = #F.map.of(w, id)
      if id ~= "free" and F.FACTIONS[id].troops ~= nil and n > 0 then line(war, n == 1 and "{who} hold one place." or "{who} hold {n} places.", { who = F.faction_name(f, id), n = n }) end
    end
    if F.eaten(w) > 0 then line(war, F.eaten(w) == 1 and "The swarm has eaten one place." or "The swarm has eaten {n} places.", { n = F.eaten(w) }) end
    f.over = { how = how, words = words, day = f.turn, people = people, places = places, war = war, fame = f.fame, money = f.money }
  end
end
