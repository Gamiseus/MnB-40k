-- What the battles of this story change. The texts are in data/stories.lua. Not in the repository, because it gives the story away.
-- lua/campaign/story.lua explains the fields, lua/campaign/effects.lua the effects.

local RAIDS = 4                            -- turns between the attacks of the mobs who think you're only the second biggest

-- One of the line, or of the best, is picked for a job: whoever did it in the battle, when the battle says so.
local function somebody(c, C, id)
  local did = id and C.person(c, id)
  if did and not did.vehicle and did.unit ~= "gretchin" then return did end
  return C.pick(c, "story", C.those(c, function(p) return C.is_fit(c, p) and not p.character and not p.vehicle and p.id ~= c.leader and p.unit ~= "gretchin" end))
end

return {
  not_rivals = { "skarfang", "boss_zoggit_redwheel", "da_kernel", "old_snagrot" }, safe = { fingers = true },
  holds = { "the_gardens", "the_ash_villages", "berth_nineteen", "the_green_third", "da_ring", "the_seam" },
  start = { characters = { "gutzag", "skabnik", "snikk", "fingers" }, run = function(c, C)
    local boss = C.part(c, "gutzag")
    c.leader = boss and boss.id or c.leader
  end },

  branches = {
    redwheel = { flags = { plan = "redwheel" }, later = { { id = "vehicle", n = 1, act = true, text = "Redwheel brings a vehicle of his own." } }, last = { { "plan", "allied", "Redwheel leads the first attack, as fast as it goes.", 1 } } },
    da_kernel = { flags = { plan = "da_kernel", kernel_friend = true }, later = { { id = "hidden", n = 0.85, act = true, text = "Da Kernel has taught them to keep their heads down." } }, last = { { "plan", "allied", "Da Kernel's Boyz are already inside when it starts.", 1 } } },
  },

  turn = function(c, C)
    if c.flags.second_biggest and c.act == 2 and c.turn % RAIDS == 0 then C.raid(c, "Another boss's Boyz") end
  end,

  operations = {
    -- Act one ------------------------------------------------------------------------------------------------------------
    nick_da_boat = { enemy = "guard", win = { flags = { boat = true } }, loss = { slow = true } },
    oos_da_boss = {
      versus = { army = "orks", origin = "goffs" }, win = { mob = true, say = "Skarfang has left, and says that he'll be back." },
      loss = {
        run = function(c, C, ctx, share)
          if share < 1 then C.desert(c, 6, "went over to Skarfang")
          elseif c.totals.mobs > 1 then
            C.add(c, "mobs", -1, "A mob that went over to Skarfang")
            C.desert(c, 8, "went over to Skarfang")
          else C.desert(c, 12, "went over to Skarfang") end
        end,
        later = { { id = "income", n = 0.75, act = true, text = "Skarfang takes a quarter of your Loot." } },
      },
    },
    drive_it_like_ya_stole_it = {
      enemy = "guard", win = { supplied = true, join = { { "trukk", 2 } } }, loss = { lose_vehicle = true, later = { { id = "no_vehicles", n = true, battles = 2, text = "Your last Trukk is a wreck." } } },
    },
    free_da_ladz = { enemy = "guard", win = { mob = true, sites = 1, flags = { cells = true } }, loss = { away = { 12, 2 } } },
    dinner = {
      enemy = "tyranids", win = { supplied = true, kit = "attack_squig", later = { { id = "condition", n = "big_breakfast", battles = 5, text = "Everybody has eaten as much squig as they could hold." } } },
      loss = { later = { { id = "condition", n = "no_breakfast", battles = 5, text = "Nobody has eaten since the crash." } } },
    },
    shiny = { enemy = "guard", win = { totals = { bitz = 1 } }, loss = { later = { { id = "breakdowns", n = true, always = true, text = "Skabnik used something that looks similar." } } } },
    grotz_day_out = {
      enemy = "guard", win = { flags = { knows_where = true }, kit = "da_biggest_hat", later = { { id = "skill", who = "fingers", n = 1, always = true, text = "Fingers has a hat now." } } }, loss = { flags = { wrong_way = 1 } },
    },
    shout_back = {
      enemy = "guard",
      win = { run = function(c, C, ctx) for _ = 1, c.flags.wrong_way and 2 or 3 do C.new_mob(c, ctx.why) end end },
      loss = { run = function(c, C, ctx) if not c.flags.wrong_way then C.new_mob(c, ctx.why) end end },
    },

    -- Act two ------------------------------------------------------------------------------------------------------------
    up_da_pile = {
      versus = { army = "orks", origin = "deathskulls" }, win = { mob = 2, later = { { id = "no_surprise", n = true, op = "da_meetin", text = "You have the flag, so nobody attacks you first." } } }, loss = { flags = { second_biggest = true } },
    },
    bug_huntin = {
      enemy = "tyranids", win = { totals = { bitz = 1 }, later = { { id = "brave", n = true, of = "tyranids", always = true, text = "There's a big head on the boss pole." } } },
      loss = { gone = 4, later = { { id = "adapted", n = true, side = "axis", army = "tyranids", act = true, text = "They have eaten your hunters and learned from them." } } },
    },
    krump_da_guns = {
      enemy = "guard", win = { totals = { bitz = 1 }, last = { { "port_guns", "allied", "The port's guns are gone, so the enemy has no artillery." } } },
      loss = { gone = 10, totals = { mobs = -1 }, last = { { "port_guns", "axis", "The port's big guns shoot at the docks.", 3 } } },
    },
    da_ring = {
      versus = { army = "orks", origin = "bad_moons" }, win = { per = { count = "bosses", most = 3, on = { mob = true } } },
      loss = { per = { count = "bosses", most = 2, usual = 1, on = { mob = true } }, run = function(c, C, ctx)
        local p = somebody(c, C, ctx.result and ctx.result.data and ctx.result.data.fighter)
        if p then
          C.wound(c, p, 3)
          C.say(c, "{name} lost in the ring, and won't fight for three battles.", { name = p.name })
        end
      end },
    },
    squig_town_rodeo = {
      versus = { army = "orks", origin = "snakebites" }, win = { kit = "attack_squig", unlock = { "squighog_boy" }, run = function(c) c.half_price = { "squighog_boy", "beast_snagga" } end }, loss = { turns = 1, run = function(c) c.squigs_closed = true end },
    },
    da_track = { versus = { army = "orks", origin = "evil_sunz" }, win = { totals = { respect = 1 }, later = { { id = "bring", unit = "warbiker", n = 4, battles = 4, text = "Redwheel's bikers ride with you." } } }, loss = { totals = { respect = -1 } } },
    umie_train = { enemy = "guard", win = { totals = { bitz = 1 }, money = 45 }, loss = { turns = 1 } },
    big_cold_fing = {
      enemy = "tyranids", win = { totals = { respect = 1 }, flags = { kernel_friend = true }, save = { { id = "bring", unit = "monster", n = 1, text = "The Squiggoth from the ice fights for you." } } },
      loss = { later = { { id = "beast", n = true, side = "axis", place = "whitewake", always = true, text = "The Squiggoth from the ice attacks everybody." } } },
    },
    tithe_day = { enemy = "tyranids", win = { totals = { bitz = 1 }, money = 10, later = { { id = "resource", n = 1, always = true, text = "A year's harvest." } } }, loss = { sick = true } },
    da_meetin = {
      versus = { army = "orks", origin = "goffs" }, win = { mob = 3 },
      loss = { flags = { other_boss = true }, later = { { id = "income", n = 0.5, always = true, tag = "other_boss", text = "The boss who won takes half of your Loot." } } },
    },

    -- Act three ----------------------------------------------------------------------------------------------------------
    best_lads = {
      enemy = "guard", win = { totals = { respect = 1 } }, loss = { totals = { respect = -1, mobs = -2 }, gone = 12 },
      choice = {
        { id = "redwheel", branch = "redwheel", name = "Help Redwheel", text = "In at the front, as fast as possible." },
        { id = "da_kernel", branch = "da_kernel", name = "Help Da Kernel", text = "In at the back, and nobody says a word." },
      },
    },
    red_road = {
      enemy = "guard", win = { later = { { id = "vehicle_speed", n = 1.2, always = true, text = "Everything you have is red." } } },
      loss = { later = { { id = "condition", n = "they_knew", battles = 2, text = "The convoy got through and reported you." } } },
    },
    crawler_krumpin = {
      enemy = "guard", win = { later = { { id = "cover", n = 0.6, side = "axis", op = "everybodys_ere", text = "The city's ram has flattened the walls." } } }, loss = { totals = { respect = -1 } },
    },
    jump_da_dyke = {
      enemy = "guard", win = { last = { { "ammunition", "allied", "The Guard have half as much ammunition." } } },
      loss = { lose_vehicle = true, later = { { id = "no_vehicles", n = true, battles = 2, text = "Most of your vehicles are in the water." } } },
    },
    burnin_rubba = {
      enemy = "guard", win = { last = { { "their_tanks", "allied", "The Guard have no tanks." } }, later = { { id = "vehicle_fire", n = true, always = true, text = "Skabnik has put flamethrowers on everything." } } },
      loss = { last = { { "their_tanks", "axis", "Three tanks are waiting behind the big door.", 3 } } },
    },
    no_brakes = { enemy = "guard", win = { join = { { "tank", 6 } } }, loss = { later = { { id = "vehicle", n = 3, side = "axis", text = "They send the tanks after you." } } } },
    hats = {
      enemy = "guard", win = { save = { { id = "start", n = "behind", text = "You know their passwords, and everybody has a hat." } } },
      loss = { flags = { no_disguise = true }, last = { { "expecting_you", "axis", "The Guard at the docks are expecting you.", 1 } } },
    },
    da_kernels_big_map = {
      enemy = "tyranids", win = { last = { { "guard_posts", "allied", "You know where every guard post is." } } }, loss = { last = { { "upside_down", "axis", "You start at the wrong end of the docks.", 1 } } },
    },
    bad_prisoners = {
      enemy = "guard", win = { mob = true, last = { { "prison_ship", "allied", "One of your mobs starts inside the docks.", 1 } } }, loss = { out = 2 },
    },
    quiet_waaagh = {
      enemy = "guard", win = { last = { { "key", "allied", "You have the key to the inner doors." } } },
      loss = { later = { { id = "waves", n = 1, side = "axis", op = "everybodys_ere", text = "The bells rang, and the Guard have sent another company." } } },
    },
    inside_job = {
      enemy = "tyranids", win = { last = { { "hinge", "allied", "One of the hinges is weak, so the door needs half as long to open." } } }, loss = { last = { { "hinge", "axis", "The door takes the full time to open, and there's a gun next to it.", 1 } } },
    },
    build_da_shouta = {
      enemy = "guard",
      both = { run = function(c, C, ctx)
        local p = somebody(c, C, ctx.result and ctx.result.data and ctx.result.data.shouter)
        if p then
          p.deaf, p.rank, p.xp = true, 4, math.max(p.xp, 15)
          C.say(c, "{name} did the shouting. He's deaf now, and a good deal bigger.", { name = p.name })
        end
      end },
      win = { kit = true, run = function(c, C, ctx)
        for _ = 1, math.floor(c.totals.bitz) do C.new_mob(c, ctx.why) end
        c.they_know = c.turn + 6
        c.last.machine = { id = "machine", side = "allied", text = "The shouting machine is in one piece.", why = ctx.why, n = 1 }
      end },
      loss = { mob = 2 },
    },

    -- Act four -----------------------------------------------------------------------------------------------------------
    everybodys_ere = { enemy = "guard", win = { last = { { "all_up", "allied", "All of your mobs have made it up to the docks." } } }, loss = { last = { { "all_up", "axis", "Half of your mobs are still fighting in the city, and come late.", 1 } } } },
    grot_job = {
      enemy = "guard", win = { last = { { "shield", "allied", "The door has no shield, and the generator protects your first wave for two minutes.", 2 } } }, loss = { last = { { "shield", "axis", "The door has a shield until you've destroyed the generator.", 1 } } },
    },
    skarfang_again = {
      versus = { army = "orks", origin = "goffs" }, win = { mob = 2, drop = "other_boss", join = { { "nob", 1, rank = 4, name = "Skarfang" } } },
      loss = { drop = "other_boss", run = function(c, C, _, share)
        if share < 1 then return end
        local old = C.leader(c)
        local new = C.join(c, "nob", 1, { rank = 4, name = "Skarfang" })[1]
        c.leader = new.id
        C.say(c, old and "Skarfang is the boss now, and {name} is his second in command." or "Skarfang is the boss now.", { name = old and old.name })
      end },
    },
    bug_door = { enemy = "tyranids", win = { last = { { "bugs", "allied", "Only half as many Tyranids turn up." } } }, loss = { last = { { "bugs", "axis", "More Tyranids arrive halfway through and attack whoever is winning.", 1 } } } },
    one_last_loot = {
      enemy = "guard", win = { money = 20, last = { { "stores", "allied", "Everybody has a better gun, you start with full teef, and the station won't blow up." } } }, loss = { last = { { "stores", "axis", "The Spine is blocked, and your first two waves arrive late.", 2 } } },
    },
    da_big_door = { enemy = "guard" },
  },

  last = function(c, C, line)
    local t = c.totals
    line("allied", ("%d mobs arrive as waves of twenty Boyz, one after another."):format(t.mobs), "Every mob that follows you.", t.mobs)
    if t.respect >= 3 then line("allied", "Redwheel and Da Kernel bring all of their mobs.", "They respect you.", t.respect)
    else line("axis", "Redwheel and Da Kernel keep half of their mobs at home.", "They don't think much of you.", t.respect) end
    if t.noise > 10 then line("allied", "You begin with a full Waaagh! bar.", "You've been loud enough.", t.noise)
    else line("axis", "Your Waaagh! bar is empty at the start.", "You haven't been fighting enough.", t.noise) end
    for i, m in ipairs(c.saved or {}) do line("allied", m.text, m.why, i) end
  end,

  -- The ending as this campaign has it. Fingers writes it on the wall.
  epilogue = function(c, C, id, result)
    local mobs, through = math.max(1, c.totals.mobs), result.data and result.data.through or 0
    local boss, first = C.leader(c), C.part(c, "gutzag")
    local name, out = boss and boss.name or "The boss", {}
    local function say(text) out[#out + 1] = text end
    if id == "proppa_waaagh" then
      say(("%d of your %d mobs are through the door and past the mines. Then they turn round, because that's where Octarius is."):format(through, mobs))
      if c.last.machine then say("They've taken as much of the shouting machine with them as they could carry. It's still shouting. Everybody on Octarius has heard them coming, and they've started to tidy up for it.")
      else say("They haven't got the shouting machine any more, so they're doing it themselves, all of them at once. It carries further than you'd think.") end
    elseif id == "good_scrap" then
      say(("%d of your %d mobs got through. The others hold the docks. They've put up a flag, and they're waiting for somebody to come and take it all back from them. Nobody has yet, and they're getting impatient."):format(through, mobs))
    else
      say("The door is shut, and it's going to stay shut. Vesper belongs to the Orks now. They talked for a while about going somewhere else, and then somebody asked what for, and nobody could remember.")
    end
    if boss and first and boss.id ~= first.id then say(("%s is the boss. %s is second in command, and he says that he isn't counting the days."):format(name, first.name))
    elseif boss and not first and boss.name ~= "Gutzag Ironjaw" then say(("%s is the boss. Nobody has seen Gutzag Ironjaw, but every now and then somebody finds a bite mark."):format(name))
    else say(("%s is still the boss. He has told everybody how it all went, and it's nearly true."):format(name)) end
    if c.branch == "da_kernel" then say("Da Kernel has drawn a map of the whole war. It's the right way up, and there's a sea monster on it.")
    elseif c.branch == "redwheel" then say("Redwheel says that it would have been quicker by road.") end
    say("Fingers has started a new wall.")
    return table.concat(out, "\n\n")
  end,
  ending = function(c, result, won)
    local mobs = math.max(1, c.totals.mobs)
    local through = result.data and result.data.through
    if not through then through = won and mobs * (c.totals.respect >= 3 and 1 or 0.4) or 0 end
    return through * 2 >= mobs and "proppa_waaagh" or through > 0 and "good_scrap" or "best_fight_ever"
  end,
}
