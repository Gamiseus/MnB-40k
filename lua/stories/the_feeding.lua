-- What the battles of this story change. The texts are in data/stories.lua. Not in the repository, because it gives the story away.
-- lua/campaign/story.lua explains the fields, lua/campaign/effects.lua the effects.

local RAIDS = 5                            -- turns between the attacks of somebody you have angered or woken
local CRYPTS, FARMS = 8, 6                 -- Biomatter a turn from the crypts and from the squig farms

return {
  not_rivals = { "two_ead_grok" }, safe = {},
  holds = { "the_sump", "the_spine", "the_grain_sea", "under_ice", "the_burn", "the_nest" },
  start = { characters = { "caller" } },

  branches = {
    eat = { money = 110, totals = { alarm = 3 }, flags = { eating = true } },
    hide = { totals = { alarm = -2 }, flags = { hiding = true } },
  },

  turn = function(c, C)
    if c.flags.crypts then
      if c.lost_at and C.place_of(c.lost_at) == "saint_orlans_rest" then
        c.flags.crypts = nil
        C.say(c, "The Guard have found the way into the crypts, and the swarm can't feed there any more.")
      else C.pay(c, CRYPTS, "The crypts of Saint Orlan's Rest") end
    end
    if c.flags.squig_farms then C.pay(c, FARMS, "The squig farms") end
    if c.turn % RAIDS == 0 then
      if c.flags.bugsplitter and c.act == 3 then C.raid(c, "Grudd Bugsplitter and his Orks") end
      if c.flags.orks_enjoyed_it == c.act then C.raid(c, "Ork mobs who enjoyed the last fight") end
      if c.flags.other_swarm and c.act == 3 then
        local list = {}
        for _, id in ipairs(C.sites) do if c.sites[id] and (C.tagged(id, "people") or C.tagged(id, "food")) and not ((c.sites[id].barren or 0) > c.turn) then list[#list + 1] = id end end
        local id = C.pick(c, "story", list)
        if id then
          c.sites[id].barren = c.turn + 20
          C.say(c, "The other swarm has eaten everything at {site}. There's nothing left there for you.", { site = C.site_name(id) })
        end
      end
    end
  end,

  operations = {
    -- Act one ------------------------------------------------------------------------------------------------------------
    cargo = {
      enemy = "guard", both = { characters = { "shepherd" } }, win = { later = { { id = "copies", n = 1, always = true, text = "The Caller has the captain's voice." } } },
      loss = { totals = { alarm = 1 }, later = { { id = "synapse", n = 0.75, act = true, text = "The Shepherd hatched too early." } } },
    },
    reclamation = {
      enemy = "guard", win = { money = 45, later = { { id = "resource", n = 3, battles = 3, text = "You have had enough to eat." } } }, loss = { later = { { id = "resource", n = -3, battles = 3, text = "You have had nothing to eat." } } },
    },
    the_warren = {
      enemy = "guard", win = { run = function(c, C, ctx)
        local n = math.max(1, math.min(3, ctx.result and ctx.result.data and ctx.result.data.tunnels or 3))
        c.flags.warren = n
        C.add(c, "ways_on_board", n, ctx.why)
      end }, loss = { totals = { alarm = 1 } },
    },
    thin_the_herd = { enemy = "guard", win = { per = { count = "caught", most = 3, on = { money = 12 } } }, loss = { per = { count = "escaped", most = 3, usual = 2, on = { totals = { alarm = 1 } } } } },
    first_voice = {
      enemy = "guard", win = { totals = { voice = 1 }, later = { { id = "fakes", n = 2, always = true, text = "The Caller can put sentences together." } } }, loss = { flags = { only_please = true } },
    },
    cellar = {
      enemy = "guard", win = { later = { { id = "army_share", n = 1.2, place = "vesper_ix", always = true, text = "You have a pool under the city." } } },
      loss = { totals = { alarm = 1 }, later = { { id = "no_surprise", n = true, side = "axis", place = "vesper_ix", always = true, text = "The Guard patrol the tunnels." } } },
    },
    still_water = { enemy = "guard", win = { flags = { crypts = true } }, loss = { totals = { alarm = 2 }, hold = 40 } },
    silence = {
      enemy = "guard", win = { totals = { alarm = -2 }, later = { { id = "shadow", n = 1, always = true, text = "It's quiet, and the Shadow in the Warp reaches further." } } },
      loss = { strength = 120, later = { { id = "army_share", n = 1.15, side = "axis", army = "guard", act = 2, text = "They have another regiment here." } } },
    },

    -- Act two ------------------------------------------------------------------------------------------------------------
    harvest = { enemy = "guard", win = { later = { { id = "army_share", n = 1.33, act = true, text = "The slaughter yards are yours." } } }, loss = { damage = 2 } },
    old_enemy = { enemy = "orks", win = { money = 35, join = { { "monster", 1 } } }, loss = { flags = { bugsplitter = true } } },
    nest = { enemy = "guard", win = { join = { { "tervigon", 1 } } }, loss = { totals = { alarm = 1 } } },
    adaptive_response = {
      enemy = "guard", win = { later = { { id = "monster_damage", n = 1.25, always = true, text = "Your warriors' weapons go through one more point of armour." } } }, loss = { totals = { ways_on_board = -1 }, damage = 3 },
    },
    green_meets_green = {
      enemy = "guard", win = { flags = { hospital = true }, later = { { id = "hidden", n = 0.7, place = "thornmere", always = true, text = "Your creatures can hide among plants." } } },
      loss = { later = { { id = "health", n = 0.9, place = "thornmere", always = true, text = "The plants have fed on your creatures and grow faster." } } },
    },
    beneath_the_ice = { enemy = "guard", win = { totals = { ways_on_board = 1 } }, loss = { totals = { alarm = 1 } } },
    sand_swimmers = {
      enemy = "guard", win = { unlock = { "ravener" }, join = { { "ravener", 1 } }, later = { { id = "start", n = "inside", op = "threshold", text = "You know which way the city is going, and wait next to its lowest deck." } } },
      loss = { later = { { id = "waves", n = 1, side = "axis", op = "threshold", text = "The city has changed its route and put more guards on its decks." } } },
    },
    loud_prey = { enemy = "orks", win = { flags = { squig_farms = true } }, loss = { run = function(c) c.flags.orks_enjoyed_it = c.act end } },
    the_other_swarm = {
      versus = { army = "tyranids", origin = "kraken" },
      choice = {
        { id = "eat", on = "win", name = "Eat it", text = "You can grow one of its creatures from now on.", win = { unlock = { "broodlord" }, join = { { "broodlord", 1 } } } },
        { id = "share", on = "win", name = "Let it share what it knows", text = "You learn about the docks.", win = { totals = { voice = 1 }, last = { { "whole_map", "allied", "You see the whole map." } } } },
      },
      loss = { flags = { other_swarm = true } },
    },
    ten_thousand_mouths = {
      enemy = "guard", win = { money = 30, later = { { id = "income", n = 2, act = 3, text = "You have the grain." } } }, loss = { later = { { id = "income", n = 0.5, act = 3, text = "The grain has burned." } } },
    },

    -- Act three ----------------------------------------------------------------------------------------------------------
    threshold = {
      enemy = "guard", win = { totals = { ways_on_board = 0 } }, loss = { gone = 6 },
      choice = {
        { id = "eat", branch = "eat", name = "Eat", text = "Forty thousand people, and enough strength to break into the docks." },
        { id = "hide", branch = "hide", on = "win", name = "Hide", text = "The city takes you there by itself." },
      },
    },
    the_crawler_falls = {
      enemy = "guard", win = { money = 20, later = { { id = "reserves", n = 60, side = "axis", place = "vesper_ix", always = true, text = "The wreck blocks the landing field on Calder's Thirst." } } }, loss = { totals = { alarm = 2 } },
    },
    drink_the_sea = {
      enemy = "guard", win = { money = 25, later = { { id = "monster_health", n = 1.25, always = true, text = "You have eaten the largest animal in three systems." } } },
      loss = { later = { { id = "beast", n = true, side = "axis", place = "whitewake", always = true, text = "It has followed your trail." } } },
    },
    iron_is_food = {
      enemy = "guard", win = { later = { { id = "resource", n = 2, always = true, text = "Your acid dissolves wrecks." } }, last = { { "doors", "allied", "Your creatures can get through doors." } } }, loss = { gone = 12 },
    },
    break_the_basilica = {
      enemy = "guard", win = { totals = { ways_on_board = 1 } }, loss = { later = { { id = "synapse", n = 0.75, army = "guard", always = true, text = "People are singing on every world." } } },
    },
    nothing_left_to_burn = { enemy = "guard", win = { totals = { ways_on_board = 1 }, later = { { id = "fire", n = 0.5, always = true, text = "The swarm has walked through fire." } } }, loss = { turns = 2 } },
    passenger = { enemy = "guard", win = { totals = { ways_on_board = 1 } }, loss = { totals = { alarm = 2 } } },
    the_man_who_opened_the_gate = {
      enemy = "guard", win = { totals = { ways_on_board = 1 } }, loss = { run = function(c, C, ctx, share)
        if share == 1 and c.flags.warren then
          C.add(c, "ways_on_board", -c.flags.warren, ctx.why)
          c.flags.warren = nil
        end
        C.add(c, "alarm", 0.5, ctx.why)
      end },
    },
    marchettis_camp = {
      enemy = "guard", win = { totals = { alarm = -3 } }, loss = { totals = { alarm = 2 }, later = { { id = "copies", n = -1, always = true, text = "The Guard test every call by asking questions." } } },
    },
    false_dawn = {
      enemy = "guard", win = { totals = { voice = 1 }, later = { { id = "false_orders", n = true, always = true, text = "The Caller knows the Guard's codes." } } }, loss = { flags = { old_codes = true } },
    },
    quiet_ward = { enemy = "guard", when = { flag = "hospital" }, missed = true, win = { totals = { ways_on_board = 1 } }, loss = { totals = { alarm = 1 } } },
    what_was_left = {
      enemy = "guard", win = {
        flags = { norn_grown = true },
        save = { { id = "bring", unit = "norn_emissary", n = 1, text = "The creature from Lament fights for you." }, { id = "bring", unit = "norn_emissary", n = 1, text = "The creature from Lament fights for you." } },
      }, loss = { join = { { "carnifex", 1 } } },
    },

    -- Act four -----------------------------------------------------------------------------------------------------------
    falling_upward = {
      enemy = "guard", win = { last = { { "lifts", "allied", "You have the lifts, so the whole swarm gets to the docks." } } },
      loss = { turns = 1, run = function(c, C, ctx, share)
        local n = 0
        for _, p in ipairs(c.people) do if not p.character then n = n + (p.n or 1) end end
        C.desert(c, C.round(n * 0.2 * share), "in the rubble of the Long Stair")
      end },
    },
    break_the_choir = { enemy = "guard", win = { last = { { "no_fleet", "allied", "Nobody shells the docks, whatever the alarm is." } } }, loss = { totals = { alarm = 3 } } },
    every_gate = { enemy = "guard", win = { totals = { ways_on_board = 2 } }, loss = { totals = { ways_on_board = -1 } } },
    last_supper = {
      enemy = "guard",
      choice = {
        { id = "many", on = "win", name = "A lot of small creatures", text = "As many as there's food for.", win = { last = { { "generation", "allied", "Eighty small creatures of the last generation.", 80 } } } },
        { id = "monsters", on = "win", name = "A few monsters", text = "Large enough for any door.", win = { last = { { "generation", "allied", "Four monsters of the last generation.", 4 } } } },
        { id = "hunters", on = "win", name = "Hunters that can hide", text = "Nobody sees them coming.", win = { last = { { "generation", "allied", "Twelve hunters of the last generation, already hidden.", 12 } } } },
      },
      loss = { last = { { "generation", "axis", "The last generation is small, and nobody chose what it would be.", 20 } } },
    },
    teeth_for_the_dark = {
      enemy = "orks", win = { flags = { hulk_away = true }, last = { { "hulk", "allied", "Part of the swarm leaves on the hulk, whatever happens here." } } }, loss = { last = { { "hulk", "axis", "The hulk can't be steered any more." } } },
    },
    ascent = { enemy = "guard" },
  },

  last = function(c, C, line)
    local t = c.totals
    local ways = math.floor(t.ways_on_board)
    if t.alarm >= 6 and ways > 0 then
      line("axis", "The ships are searched, and one of your ways on board is found.", "The alarm is at six or more.", 1, "searched")
      ways = ways - 1
    end
    line("allied", ("You start from %d places inside the docks."):format(ways), "Every way on board that you've found.", ways)
    line("allied", ("%d Biomatter grows %d points of creatures."):format(t.biomatter, C.round(t.biomatter * 2)), "What the swarm has left.", t.biomatter)
    if t.alarm >= 10 and not c.last.no_fleet then line("axis", "The Navy shells the docks.", "The alarm is at ten.", 1) end
    if t.alarm >= 3 then line("axis", "The Guard carry flamers and burn their dead.", "The alarm is at three or more.", t.alarm) end
    line("allied", ({ "The Caller repeats one distress call.", "The Caller can talk.", "The Caller can talk and give orders.", "The Caller can say anything it likes." })[C.clamp(math.floor(t.voice), 1, 4)], "What it has learned.", t.voice, "voice")
    for i, m in ipairs(c.saved or {}) do line("allied", m.text, m.why, i) end
  end,

  ending = function(c, result, won)
    local ships = result.data and result.data.ships
    if not ships then ships = won and (c.totals.ways_on_board >= 3 and 3 or 2) or 0 end
    return ships >= 3 and "seeded" or (won or c.flags.hulk_away) and "consumed" or "sample"
  end,

  epilogue = function(c, _, id, result)
    local ships, out = result.data and result.data.ships or 0, {}
    local function say(text) out[#out + 1] = text end
    if id == "seeded" then
      say(("You're on %s ships when they leave. Each of them goes to a different world and carries a creature that has learned from the Caller how to send fake distress calls. The same thing will happen to those worlds."):format(({ [3] = "three", [4] = "four", [5] = "five", [6] = "six" })[ships] or "enough"))
    elseif id == "consumed" then
      say(c.flags.hulk_away and ships < 3 and "Part of the swarm leaves on the Mother of Splinters, very slowly, and nobody is looking for it there." or "The docks are yours, and there are no ships left in them.")
      say("The swarm eats what's left of Vesper. Then the Caller sends out the distress call again and waits for the next ship.")
    else
      say("Only one creature survives, in a jar on Marchetti's desk. It keeps tapping on the glass, and in her last note she writes that it has started to copy her voice.")
    end
    if id ~= "sample" then
      say(c.done.marchettis_camp == "win" and "Marchetti's report says that you went to Anvil Secundus. The Guard are still looking for you there." or
        c.branch == "eat" and "The last page of Marchetti's notebook is found on the landing field. It only says that they were quicker than she was." or
        "Marchetti's notebook is found in her tent, with a clean cup and an unmade bed. The last note isn't in her handwriting, but it's very close.")
      if (c.totals.voice or 0) >= 3 then say("Some weeks later, an officer in the next sub-sector gets an order in his general's voice, with the right code. It asks him to open the docks.") end
      if c.flags.crypts then say("Under Saint Orlan's Rest something is still eating. It has nine million dead, and all the time in the world.") end
    end
    return table.concat(out, "\n\n")
  end,
}
