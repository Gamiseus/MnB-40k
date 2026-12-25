-- What the battles of this story change. The texts are in data/stories.lua. Not in the repository, because it gives the story away.
-- lua/campaign/story.lua explains the fields, lua/campaign/effects.lua the effects.

-- The two columns nobody protects each have a chance of their own, better when they have been warned.
local function columns(c, C)
  for _ = 1, 2 do
    if C.chance(c, "story", c.flags.warned and 0.75 or 0.5) then C.add(c, "people", 3000, "A column that made it by itself")
    else C.add(c, "the_swarms_food", 1, "A column that didn't make it") end
  end
end
local function capacity(c, C)
  local half = c.done.night_shift ~= "win" and not c.flags.fuel_found
  return c.totals.ships * (half and 5000 or 10000), half
end
-- How many minutes the warning takes in the last battle.
local function warning(c)
  local minutes = 10 - c.totals.proof + (c.last.two_minutes and c.last.two_minutes.n or 0)
  return c.last.frequency and minutes / 2 or minutes
end
-- Where the hulk can be steered: the places an enemy holds, those with most of him first. Not Vesper, the docks, or where a story
-- battle still waits.
local function targets(c, C)
  local waits, out = { vesper_ix = true, pilgrim_anchorage = true, mother_of_splinters = true }, {}
  for act = c.act, 4 do for _, op in ipairs(C.act_operations(c, act)) do if not c.done[op.id] then waits[op.place] = true end end end
  for i, place in ipairs(C.places) do
    local side, n = C.majority(c, place)
    if not waits[place] and side and side ~= "you" and n.you == 0 then out[#out + 1] = { id = place, name = C.place_name(place), n = n[side], nr = i } end
  end
  table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.nr < b.nr end)
  return { unpack(out, 1, 3) }
end
local function crash(c, C, ctx)
  local want, list = ctx.result and ctx.result.data and ctx.result.data.place, targets(c, C)
  local best = list[1] and list[1].id
  for _, t in ipairs(list) do if t.id == want then best = want end end
  if best then
    c.places[best].destroyed = true
    for _, id in ipairs(C.sites) do
      if C.place_of(id) == best then
        C.take(c, id, nil)
        c.sites[id].closed, c.sites[id].damage, c.sites[id].garrison = 99999, 3, 0
      end
    end
    C.say(c, "The hulk has come down on {place}. Nobody will hold anything there again.", { place = C.place_name(best) })
  end
  local steers = C.person(c, ctx.result and ctx.result.data and ctx.result.data.who) or C.pick(c, "story", C.those(c, function(p) return C.is_fit(c, p) and not p.character and not p.vehicle and p.id ~= c.leader end))
  if steers then
    C.say(c, "{name} stayed on board to steer.", { name = steers.name })
    C.kill(c, steers, "steered the space hulk", ctx.site)
  end
end
local function send_off(c, C, id)
  local p = C.part(c, id)
  if p then p.state, p.back = "away", 99999 end
end

return {
  not_rivals = { "the_caller", "skarfang" }, safe = {},
  holds = { "the_long_stair", "the_lower_habs", "gate_seven", "the_long_deck", "the_spine", "orlans_basilica", "harrow_town", "camp_mercy", "tithe_station" },
  start = { characters = { "marrec", "holt", "pell", "quill" }, run = function(c) c.favours = 1 end },

  branches = {
    follow = {
      totals = { standing = 2 }, flags = { sahansuns_men = true }, join = { { "heavy_bolter", 2 }, { "lascannon", 2 } },
      later = { { id = "card", n = 1, card = "orbital_lance", always = true, text = "Sahansun's people have lent you the Orbital Lance." } },
      last = {
        { "papers", "allied", "Sahansun's papers get you to your ships before the Navy notices." },
        { "okoro", "allied", "Okoro holds Bridle, and the prison ships bring you reserves.", 1 },
        { "toll", "allied", "Sister Aune is with the refugees at the ships." },
      },
      run = function(c, C) send_off(c, C, "toll") end,
    },
    refuse = {
      totals = { standing = -5, the_swarms_food = 2 }, flags = { outlaws = true },
      last = { { "hulk", "axis", "Orks board the Long Deck from the space hulk, because nobody steered it.", 1 } },
      run = function(c, C)
        local n = 0
        for act = 1, 2 do for _, op in ipairs(C.act_operations(c, act)) do if c.done[op.id] == "win" then n = n + 1 end end end
        c.flags.friends = n
        c.favours = 0
      end,
    },
  },

  -- What goes on from turn to turn.
  turn = function(c, C)
    if c.flags.hungry_two and c.act == 2 and C.chance(c, "story", 0.3) then
      C.later(c, { id = "condition", n = "hungry_column", text = "You're feeding refugees from your own supplies." }, { why = "Cold Kitchen" })
    end
    if c.act == 4 and c.act_turn == 1 and C.holds(c, "pump_house_ansel") then c.flags.fuel_found = true end
    if c.flags.found_out and c.turn >= c.flags.found_out then
      c.flags.found_out = nil
      C.add(c, "standing", -2, "What you wrote about Camp Mercy")
      C.say(c, "Command has found out that Camp Mercy wasn't empty.")
    end
    -- Everybody you helped before you refused sends you something.
    if c.flags.friends and c.flags.friends > 0 then
      local what = C.roll(c, "story", 4)
      C.pay(c, c.flags.friends, "The people you helped")
      if what == 1 then c.recruits = c.recruits + math.ceil(c.flags.friends / 4)
      elseif what == 2 then c.unfed = 0
      elseif what == 3 then C.heal(c, 1) end
    end
  end,

  operations = {
    -- Act one ------------------------------------------------------------------------------------------------------------
    customs = { enemy = "orks", win = { totals = { proof = 1 }, flags = { prison_lists = true } }, loss = { flags = { papers_burnt = true } } },
    chain_lift = {
      enemy = "orks", win = { flags = { okoro_remembers = true }, strength = -60 },
      loss = {
        later = {
          { id = "start", n = "behind", side = "axis", op = "listening_post", text = "They have blown their way in behind you." },
          { id = "mines", n = true, place = "vesper_ix", act = true, side = "axis", text = "They booby-trap every site they leave." },
        },
      },
    },
    tank_farm = {
      enemy = "orks", win = { supplied = true, join = { { "leman_russ", 1 } } },
      loss = { later = { { id = "vehicle_price", n = 1.25, act = true, text = "Fuel is rationed." } } },
    },
    headcount = {
      enemy = "orks", map = "hab_ruins", win = { totals = { people = 2000, proof = 1 }, join = { { "conscript", 30 } } },
      loss = {
        totals = { the_swarms_food = 1 }, per = { count = "blocks", most = 4, usual = 2, on = { totals = { people = 400 } } },
        later = { { id = "waves", n = 1, side = "axis", op = "homecoming", text = "Tyranids are nesting in the flats you never reached." } },
      },
    },
    cold_kitchen = {
      enemy = "tyranids", win = { supplied = true, money = 15, later = { { id = "army_share", n = 0.85, side = "axis", op = "homecoming", text = "There's one nest fewer under the city." } } },
      loss = { totals = { the_swarms_food = 1 }, flags = { hungry_two = true } },
    },
    the_harbourmaster = {
      versus = { army = "guard", origin = "mordian", name = "Ormund's hired guards" }, win = { totals = { ships = 1, people = 5000 }, flags = { orrin = true } },
      loss = { later = { { id = "waves", n = 1, side = "axis", op = "homecoming", text = "The harbourmaster's customers are rioting in the streets." } } },
    },
    night_shift = {
      enemy = "orks", win = { totals = { people = 1000 }, later = { { id = "reserves", n = -30, always = true, text = "The crew of Pump House Ansel keeps your transports running." } } },
      loss = { flags = { short_of_fuel = true } },
    },
    listening_post = {
      enemy = "orks", win = { totals = { proof = 1 }, sites = 1, flags = { warned = true } }, loss = { sites = -2, flags = { mast_down = true } },
    },

    -- Act two ------------------------------------------------------------------------------------------------------------
    grain_road = {
      enemy = "tyranids", both = { characters = { "toll" }, run = columns }, win = { totals = { people = 3000 } },
      loss = { totals = { the_swarms_food = 1 }, later = { { id = "morale", n = 0.9, text = "You lost a column of three thousand people." } } },
    },
    pit_chapel = {
      enemy = "tyranids", map = "catacombs",
      win = { totals = { people = 1500 }, run = function(c, _, ctx)
        local closed = math.max(0, math.min(3, ctx.result and ctx.result.data and ctx.result.data.closed or 2))
        if closed < 3 then c.last.tunnels = { id = "tunnels", side = "axis", text = "Tyranids come out of the tunnels under the landing field.", why = "Pit Chapel", n = 3 - closed } end
      end },
      loss = { totals = { the_swarms_food = 2 }, last = { { "tunnels", "axis", "Tyranids come out of all three tunnels under the landing field.", 3 } } },
    },
    dry_dock = {
      enemy = "orks", win = { totals = { ships = 1 } },
      loss = { strength = 40, last = { { "hole", "axis", "There's still a hole in the side of the docks, and the enemy uses it.", 1 } } },
    },
    tithe_causeway = {
      enemy = "orks", win = { last = { { "barricades", "allied", "The Long Deck has barricades and two heavy guns.", 2 } } },
      loss = { last = { { "no_cover", "axis", "There's no cover on the Long Deck." } }, later = { { id = "bring", unit = "looted_wagon", n = 1, side = "axis", army = "orks", act = true, text = "They have built your steel into their vehicles." } } },
    },
    cage_train = {
      enemy = "orks",
      win = { totals = { proof = 1 }, missing = "back", join = { { "cadian", 10, rank = 3 } } },
      choice = {
        { id = "omega", on = "win", when = { flag = "prison_lists" }, name = "Open the car from Block Omega as well", text = "You know from the customs papers which one it is.", win = { flags = { lament_survivors = true } } },
        { id = "guess", on = "win", when = function(c) return not c.flags.prison_lists end, name = "Open one more car", text = "You don't know who is in it.", win = { run = function(c, C, ctx)
          local found = ctx.result and ctx.result.data and ctx.result.data.omega
          if found or found == nil and C.chance(c, "story", 0.4) then
            c.flags.lament_survivors = true
            C.say(c, "The other car you opened was the one from Block Omega.")
          else C.say(c, "The car from Block Omega was still shut when you left.") end
        end } },
        { id = "leave", on = "win", when = { flag = "prison_lists" }, name = "Leave the car from Block Omega", text = "Nobody will tell you who is in it.", win = { heal = 1 } },
      },
      loss = { missing = "lost", strength = 80, last = { { "more_orks", "axis", "The Orks have finished their machine sooner, and there are more of them.", 1 } } },
    },
    the_wells = {
      enemy = "orks", before = true,
      choice = {
        {
          id = "nine", name = "Hold well nine", text = "Command wants the city's ore. The people at well four have water for two days.",
          win = { totals = { standing = 1, the_swarms_food = 1 }, kit = "lucky_medal", flags = { city_drives_on = true } },
        },
        {
          id = "four", name = "Go to well four", text = "Four thousand people. Command will know that you left.",
          win = { totals = { people = 4000, standing = -1 }, flags = { city_stops = true }, later = { { id = "bring", unit = "conscript", n = 8, place = "calders_thirst", always = true, text = "People from well four have come to help you." } } },
        },
      },
      loss = { totals = { the_swarms_food = 1 }, flags = { city_stops = true } },
    },
    cold_ear = {
      enemy = "tyranids", win = { totals = { proof = 1 }, flags = { reels = true }, later = { { id = "knows_one", n = true, act = 3, text = "Pell can pick out the swarm's own calls." } } },
      loss = { later = { { id = "skill", who = "pell", n = 0, act = 2, text = "Pell has heard his own voice on the reel." }, { id = "skill", who = "pell", n = 0, act = 3, text = "Pell has heard his own voice on the reel." } } },
    },
    a_town_called_harrow = {
      enemy = "tyranids", before = true,
      win = { per = { count = "minutes", most = 10, usual = 3, on = { totals = { people = 200 } } } },
      choice = {
        { id = "train", name = "Train them to fight", text = "Half of them will get away, and sixty will fight for you at the end.", win = { totals = { people = 1000 }, last = { { "militia", "allied", "Sixty people from Harrow Town fight for you.", 60 } } } },
        { id = "trucks", name = "Take their trucks", text = "All of them get away, and the ships are loaded faster at the end.", win = { totals = { people = 2000 }, last = { { "trucks", "allied", "Forty trucks load the ships a third faster.", 40 } } } },
      },
      loss = { totals = { the_swarms_food = 1 }, flags = { bridge_lost = true } },
    },
    moving_city = {
      enemy = "orks",
      win = { totals = { people = 40000 }, run = function(c, C, ctx)
        if not c.flags.city_stops then return end
        C.extra_offer(c, {
          type = "last_stand", site = "last_pump", against = "tyranids", turns = 3, win = { money = 20 }, loss = { totals = { people = -20000, the_swarms_food = 2 } }, left = { totals = { people = -20000, the_swarms_food = 2 } },
          why = "The city has had to stop at {site} to fill its tanks, and {enemy} have caught up with it.", gain = "Everybody on board gets to the docks.", leave = "Half of the people on board die there.",
        }, ctx)
      end },
      loss = { totals = { the_swarms_food = 4 } },
    },
    the_long_freight = {
      enemy = "tyranids", before = true, win = { totals = { ships = 4 } }, loss = { totals = { ships = 2 } },
      choice = {
        { id = "fetch", name = "Fetch the people under the ice", text = "Three thousand people. It costs you time at the harbour.", both = { totals = { people = 3000 } } },
        { id = "leave", name = "Stay with the ships", text = "Nobody will come for them later.", both = { totals = { the_swarms_food = 1 } } },
      },
    },

    -- Act three ----------------------------------------------------------------------------------------------------------
    the_courier = {
      enemy = "tyranids", win = { flags = { read_first = true } }, loss = { later = { { id = "morale", n = 0.92, act = true, text = "The orders were read out over the vox, and not everybody agrees with you." } } },
      choice = {
        { id = "follow", branch = "follow", name = "Follow the orders", text = "The three systems are sealed and burned, and the swarm starves here." },
        { id = "refuse", branch = "refuse", name = "Refuse the orders", text = "You get these people out, whatever Command says." },
      },
    },
    scorched_grain = {
      enemy = "tyranids", mods = function(c) return c.flags.bridge_lost and { { id = "time", n = -5, why = "A Town Called Harrow", text = "The swarm has the bridge, and it's already close." } } or {} end,
      win = { totals = { the_swarms_food = -2 }, per = { count = "rescued", most = 2, usual = 1, on = { totals = { people = 300 } } } }, loss = { totals = { the_swarms_food = 2 } },
    },
    line_forty = {
      enemy = "orks", win = { strength = -80, per = { count = "kept", most = 1, usual = 1, on = { join = { { "rogal_dorn", 1 } } } } },
      loss = { later = { { id = "bring", unit = "looted_wagon", n = 2, side = "axis", army = "orks", act = 4, text = "They have the factory on Line Forty." } } },
    },
    commissars_business = {
      versus = { army = "guard", origin = "steel_legion" }, win = { totals = { proof = 1 } },
      choice = {
        {
          id = "let_go", on = "win", name = "Let him go", text = "Three thousand workers go with him.",
          win = { totals = { people = 3000, standing = -1 }, later = { { id = "skill_time", who = "holt", n = 5, always = true, text = "Holt has done what he thought was right." } } },
        },
        {
          id = "shoot", on = "win", name = "Have him shot", text = "That's what you were sent for.",
          win = { totals = { standing = 1 }, flags = { renn_shot = true }, later = { { id = "skill", who = "holt", n = 0, always = true, text = "Holt hasn't been the same since Slagside." } } },
        },
      },
      loss = { later = { { id = "bring", unit = "line", n = 8, side = "axis", place = "anvil_secundus", always = true, text = "The people of Slagside fight against you." } } },
    },
    fire_ship = {
      enemy = "orks", facts = function(c, C) return { targets = targets(c, C) } end, win = { totals = { the_swarms_food = -2 }, run = crash },
      loss = { last = { { "hulk", "axis", "The hulk has reached the docks, and Orks board the Long Deck from it.", 1 } } },
    },
    the_last_census = {
      enemy = "tyranids", map = "jungle_delta",
      choice = {
        { id = "report", on = "win", name = "Report the camp", text = "It will be shelled next turn, with everybody in it.", win = { totals = { standing = 1 }, damage = 3 } },
        {
          id = "empty", on = "win", name = "Write down that it was empty", text = "The patients come with you. Somebody might check.",
          win = { totals = { people = 2000 }, join = { { "field_medic", 2 } }, run = function(c, C) if C.chance(c, "story", 1 / 3) then c.flags.found_out = c.turn + 4 end end },
        },
      },
      loss = { totals = { the_swarms_food = 1, standing = -1 } },
    },
    deserters_road = {
      versus = { army = "guard", origin = "cadian" },
      win = { run = function(c, C, ctx)
        local killed = ctx.result and ctx.result.data and ctx.result.data.killed or C.roll(c, "story", 14)
        if killed < 10 then
          C.join(c, "cadian", 8)
          C.say(c, "They report that they never found you, and one of their sections has joined you.")
        else
          c.flags.hunted = true
          C.say(c, "Too many of them died. They'll keep following you.")
        end
      end },
      loss = { flags = { hunted = true } },
    },
    the_walking_wounded = { enemy = "tyranids", map = "jungle_delta", win = { totals = { people = 2000 }, join = { { "field_medic", 2 }, { "cadian", 40 } } }, loss = { totals = { people = 1000 } } },
    borrowed_ship = {
      versus = { army = "guard", origin = "mordian", name = "The Navy's armsmen" }, both = { totals = { ships = 1 } }, win = { last = { { "navy", "allied", "You have the Navy's codes, and it lets your ships through." } } },
      loss = { last = { { "navy", "axis", "The Navy shoots at your ships until the warning has been sent.", 1 } } },
    },
    old_friends = {
      versus = { army = "guard", origin = "cadian" },
      mods = function(c)
        local out = {}
        if c.flags.okoro_remembers then out[1] = { id = "time", n = 5, why = "Chain Lift", text = "Okoro stops fighting as soon as you're through the first wall." } end
        if c.flags.hunted then out[#out + 1] = { id = "army_share", n = 1.4, side = "axis", why = "Deserters' Road", text = "Okoro has a full company." } end
        return out
      end,
      win = { characters = { "okoro" }, join = { { "cadian", 8, rank = 3 } }, last = { { "gate", "allied", "Your reserves come in through the prison ships' gate, which the Navy can't close.", 1 } } },
      loss = { flags = { crowd = true } },
    },
    the_lit_window = {
      enemy = "tyranids", when = function(c) return c.flags.lament_survivors or c.flags.reels or c.act_turn >= 3 end,
      why = function(c) if not (c.flags.lament_survivors or c.flags.reels) then return "A crew that has flown too close to Lament has heard a call from there that's different every day. A person must be sending it." end end,
      win = { totals = { proof = 1 }, flags = { tesk = true }, later = { { id = "skill_time", who = "pell", n = 5, always = true, text = "Pell has learned how to tell a real call from a fake." } } },
      loss = { run = function(c, C)
        local pell = C.part(c, "pell")
        if pell then pell.low, pell.low_act = 99999, c.act end
      end },
    },
    what_lament_was = {
      enemy = "tyranids", mods = function(c) return c.flags.lament_survivors and { { id = "spoils", n = true, why = "Cage Train", text = "The survivors from Block Omega have drawn you a map of the towers." } } or {} end,
      win = { totals = { proof = 1 }, flags = { knows_how = true } }, loss = { last = { { "two_minutes", "axis", "You have to find out how to stop the call while the battle is going on. It takes two minutes.", 2 } } },
    },

    -- Act four -----------------------------------------------------------------------------------------------------------
    homecoming = {
      enemy = "tyranids", win = { totals = { people = 6000 } },
      loss = { totals = { the_swarms_food = 1 }, turns = 2, offer = {
        type = "rearguard", site = "the_long_stair", against = "tyranids", turns = 3, win = { totals = { people = 3000 } }, loss = { gone = 6 }, left = { gone = 8 },
        why = "Everybody has to climb the outside of the Long Stair, and {enemy} can see all of it.", gain = "Half of the last people of Vesper get to the docks.", leave = "They climb without you.",
      } },
    },
    every_working_gun = {
      enemy = "orks", why = function(c) if c.flags.orrin then return "The test range on Anvil Secundus has forty old siege guns, and eight of them would fit on a barge. Orrin has sent you his servitors to load them, so that you don't ask him what he wanted the ore ship's cargo for." end end,
      win = { last = { { "barrage", "allied", "Eight siege guns fire one huge barrage, whenever you like.", 8 } } }, loss = { last = { { "their_guns", "axis", "The siege guns shell the Long Deck.", 8 } } },
    },
    pells_frequency = {
      enemy = "tyranids",
      both = { run = function(c, C)
        if c.flags.renn_shot then
          send_off(c, C, "pell")
          C.say(c, "Everybody has seen what Pell is. Holt has reported him, and he's under arrest.")
        else C.say(c, "Everybody has seen what Pell is. Holt says that he saw nothing.") end
      end },
      win = {
        last = { { "frequency", "allied", "The frequency is clear, so the warning takes half as long." } },
        run = function(c, C, ctx)
          local said = ctx.result and ctx.result.data and ctx.result.data.commander
          if said == "dead" or (said == nil and C.chance(c, "story", 0.5)) then c.flags.caller_dead = true
          else c.last.caller = { id = "caller", side = "axis", text = "The Caller got away from Relay Hill, and gives your troops false orders.", why = "Pell's Frequency", n = 1 } end
        end,
      },
      loss = { last = { { "caller", "axis", "The swarm knows everybody's name, and gives your troops false orders.", 1 } } },
    },
    holts_company = {
      enemy = "tyranids", win = { totals = { people = 3000 } },
      choice = {
        { id = "go_back", on = "win", name = "Go back for Holt", text = "It takes the turn that he has won for you.", win = { heal = 1 } },
        { id = "leave_him", on = "win", name = "Go on without him", text = "You have one more turn before the last battle. He dies there.", win = { run = function(c, C)
          c.acts[c.act] = c.acts[c.act] + 1
          local holt = C.part(c, "holt")
          if holt and holt.character then C.kill(c, holt, "stayed behind in the basilica", "orlans_basilica") end
        end } },
      },
      loss = { totals = { people = 1500 }, run = function(c, C, _, share)
        local holt = C.part(c, "holt")
        if share == 1 and holt and holt.character then C.kill(c, holt, "held the basilica to the end", "orlans_basilica") end
      end },
    },
    gate_seven = {
      enemy = "tyranids", mods = function(c) return c.flags.crowd and { { id = "army_share", n = 1.3, side = "axis", why = "Old Friends", text = "Everybody from the other worlds has to go in this way too." } } or {} end,
      win = { run = function(c, C)
        local room = capacity(c, C) - c.totals.people
        C.add(c, "people", math.max(0, math.min(12000, room)), "Everybody from the gate you have room for")
        if room > 0 then c.last.on_board = { id = "on_board", side = "allied", text = "The people from Gate Seven are already on board.", why = "Gate Seven", n = math.min(12000, room) } end
      end },
      loss = { totals = { the_swarms_food = 1 }, last = { { "stowaways", "axis", "There are Tyranids on one of your ships.", 1 } } },
    },
    last_transmission = { enemy = "tyranids", facts = function(c, C)
      local room = capacity(c, C)
      return { ships = c.totals.ships, each = room / math.max(1, c.totals.ships), people = c.totals.people, minutes = warning(c), food = math.max(0, math.floor(c.totals.the_swarms_food)) }
    end },
  },

  last = function(c, C, line)
    local t = c.totals
    local room, half = capacity(c, C)
    line("allied", ("Ships at the end of the Long Deck: %d. Each can take %s people."):format(t.ships, half and "5,000" or "10,000"), half and "There's too little fuel to lift a full ship." or "There's fuel for every ship.", t.ships)
    line("allied", ("%d people are on your list, and there's room for %d."):format(t.people, room), "Everybody you have found.", math.min(t.people, room))
    local minutes = warning(c)
    line("allied", ("The warning takes %g minutes to send."):format(minutes), ("Proof: %g pieces of 7."):format(t.proof), minutes)
    if t.proof < 3 then line("axis", "Nobody will believe the warning.", "You have fewer than three pieces of proof.", 1) end
    if t.the_swarms_food >= 1 then line("axis", ("Monsters that come with the swarm: %d."):format(math.floor(t.the_swarms_food)), "What the swarm has eaten.", math.floor(t.the_swarms_food)) end
    if t.standing > 0 then line("allied", ("You start with %d more Command."):format(t.standing), "How much Command trusts you.", t.standing)
    else line("axis", "You have no artillery.", "Command doesn't trust you any more.", 0) end
    if c.flags.okoro_remembers and C.part(c, "okoro") then line("allied", "Okoro and his section are with you.", "Old Friends", 8, "okoro_there") end
  end,

  -- The ending as this campaign has it: who got away, what the warning says, and what becomes of whoever took part.
  epilogue = function(c, C, id, result)
    local d, t = result.data or {}, c.totals
    local away = id ~= "silence" and d.loaded ~= false and math.min(t.people, d.away or (capacity(c, C))) or 0
    local out = {}
    local function say(text) out[#out + 1] = text end
    local function part(who) return C.part(c, who) end
    if id == "passage" then
      say(("The ships are gone, with %d of the %d people on your list. They're taken to Tarrow, a farming world on the safe side of the Cordon, and kept apart for months, until it's certain that nothing came with them. Then they're given land."):format(away, t.people))
      say(c.flags.tesk and "Every ship that hears the warning passes it on. It tells crews how to tell a real call from a fake, so they can go on answering them." or "Every ship that hears the warning passes it on, and a lot of captains stop answering distress calls at all.")
      say((d.stays or "Somebody") .. " stayed at the transmitter and kept the swarm busy until the last ship had gone. Then the call stopped.")
    elseif id == "fragment" and away > 0 then
      say(("The ships are gone, with %d of the %d people on your list. Nobody believed the warning, or heard it, so nobody at the next port knows what might be on board with them."):format(away, t.people))
    elseif id == "fragment" then
      say(("The warning has gone out. It saves people you'll never meet. The %d on your list are still at the docks."):format(t.people))
    else
      local last = C.leader(c)
      say("The Navy destroys the docks, so that the swarm can't use them.")
      say(("Some time later another ship picks up a distress call. The voice in it is %s's."):format(last and last.name or "your last officer"))
    end
    if id ~= "silence" then
      if c.branch == "refuse" then say("Sahansun knows who you are, so the platoon can never go back to its regiment.") end
      if c.flags.renn_shot and c.done.pells_frequency and c.done.pells_frequency ~= "skipped" then say("Holt's report has arrived. A Black Ship takes Pell away, as it does with every psyker the Imperium finds.")
      elseif part("pell") and c.done.pells_frequency == "win" then say("Nobody has asked about Pell, and Holt still says that he saw nothing.") end
      if part("holt") == nil and c.flags.lost_holt then say("Holt's name is on the wall of a farmhouse on Tarrow. Nobody there ever saw him smile.") end
    end
    return table.concat(out, "\n\n")
  end,
  ending = function(c, result, won)
    local d = result.data or {}
    local loaded, warned = d.loaded, d.warned
    if loaded == nil then loaded = won end
    if warned == nil then warned = won end
    warned = warned and c.totals.proof >= 3
    loaded = loaded and c.totals.ships >= 1
    return loaded and warned and "passage" or (loaded or warned) and "fragment" or "silence"
  end,
}
