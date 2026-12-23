-- Tyranids. _template.lua explains every field.
return {
  id = "tyranids",
  name = "Tyranids",
  adjective = "Tyranid",
  era = "indomitus",
  theme = { look = "shell" },
  plays = {
    "You command a few large creatures, and the small ones around them do what they do.",
    "Small creatures that are too far from a leader stop obeying. When a leader dies, its creatures need another one close by.",
    "Your creatures eat the dead of both sides, and that pays for more of them.",
  },
  difficulty = 3,
  control = "synapse",
  creatures = true,                 -- its units are creatures of Modular Creatures, in creatures/
  resource = "biomass",
  units = {},
  roles = {
    line = "termagant", leader = "warrior_ranged", heavy = "biovore", at = "zoanthrope", scout = "lictor", elite = "genestealer",
    support = "venomthrope",
  },
  cards = {},
  heavies = {},
  doctrine = {},

  -- What a force can be made of, for lua/muster.lua.
  muster = {
    groups = {
      brood = {
        units = { "termagant", "hormagaunt", "gargoyle", "barbgaunt", "ripper_swarm" }, size = { 5, 30 },
        leaders = {
          "warrior_ranged", "warrior_melee", "winged_prime", "hive_tyrant", "zoanthrope", "tyranid_prime", "broodlord", "neurotyrant",
        },
        leader = "should", shares = true,            -- a node that stands alone will do as well
        without = "%s has no synapse creature near it, so it won't do what you tell it.",
        with = { "neurogaunt" }, most_with = 3,
      },
      nodes = { units = { "warrior_ranged", "warrior_melee", "zoanthrope" }, size = { 1, 5 }, leaders = { "tyranid_prime", "winged_prime" } },
      hunters = { units = { "genestealer" }, size = { 3, 12 }, leaders = { "broodlord" } },
      leapers = { units = { "von_ryans_leaper" }, size = { 3, 9 }, step = 3 },
      diggers = { units = { "ravener" }, size = { 1, 6 }, leaders = { "hyperadapted_ravener" } },
      small = { units = { "venomthrope", "biovore", "pyrovore", "hive_guard", "tyrant_guard", "mucolid_spore" }, size = { 1, 3 } },
    },
    units = {
      hive_tyrant = { unique = true, hurts_armour = true },
      norn_emissary = { unique = true, hurts_armour = true, from = 600 },
      neurogaunt = { alone = false },
      carnifex = { hurts_armour = true },
      exocrine = { hurts_armour = true },
      screamer_killer = { hurts_armour = true },
      tyrannofex = { hurts_armour = true, from = 600 },
    },
    vehicles = { { 200, 1 }, { 300, 2 }, { 400, 3 }, { 600, 5 }, { 900, 6 }, { 1200, 8 } },
    answers = { { units = { "zoanthrope" }, n = { 1, 2 } }, { units = { "warrior_melee" }, n = { 1, 3 } } },
    motor_pool = { "carnifex", "tervigon", "exocrine" },
    origins = {
      jormungandr = {
        forbids = { "gargoyle", "winged_prime", "mucolid_spore" },
        why = "Jormungandr can't bring any creature that flies.",
      },
    },
    templates = {
      first = {
        { units = { "termagant" }, always = true, n = { 10, 20 }, leaders = { "warrior_ranged" } },
        { units = { "hormagaunt" }, always = true, n = { 10, 20 }, leaders = { "warrior_melee" } },
        { units = { "carnifex" }, groups = 1 },
        { units = { "zoanthrope" }, groups = 1, n = { 1, 2 } },
        { units = { "genestealer" }, groups = 1, n = { 3, 8 } },
        { units = { "venomthrope", "biovore", "lictor" }, weight = 2, n = { 1, 2 } },
        { units = { "termagant", "hormagaunt" }, n = { 10, 20 }, leaders = { "warrior_ranged", "warrior_melee" }, weight = 1 },
      },
      endless_swarm = {
        {
          units = { "termagant", "hormagaunt" }, always = true, groups = 4, n = { 12, 22 }, with = { "neurogaunt" }, most_with = 1,
          leaders = { "warrior_ranged", "warrior_melee" }, weight = 3,
        },
        { units = { "warrior_ranged", "warrior_melee" }, groups = 1, n = { 2, 4 }, weight = 1 },
        { units = { "gargoyle" }, or_else = { "hormagaunt" }, n = { 10, 20 }, leaders = { "winged_prime", "warrior_ranged" }, weight = 1 },
        { units = { "ripper_swarm" }, n = { 8, 15 }, leaders = { "warrior_ranged" }, weight = 1 },
      },
      crusher = {
        {
          units = { "carnifex", "screamer_killer", "haruspex", "tervigon", "psychophage", "tyrannofex", "norn_emissary", "maleceptor" },
          always = true, groups = 3,
        },
        { units = { "venomthrope" }, always = true, n = { 1, 2 } },
        { units = { "termagant", "hormagaunt" }, always = true, n = { 10, 15 }, leaders = { "warrior_melee", "warrior_ranged" }, weight = 0.5 },
        { units = { "warrior_melee", "warrior_ranged" }, groups = 1, n = { 2, 4 }, weight = 2 },
        { units = { "tyrant_guard", "hive_guard" }, or_else = { "zoanthrope" }, n = { 1, 3 }, weight = 2 },
        { units = { "hive_tyrant", "zoanthrope" }, n = { 1, 2 }, weight = 1 },
      },
      vanguard = {
        { units = { "lictor" }, always = true, groups = 2, weight = 1 },
        { units = { "genestealer" }, groups = 2, n = { 4, 10 }, weight = 2 },
        { units = { "von_ryans_leaper" }, or_else = { "genestealer" }, groups = 2, n = { 3, 6 }, weight = 2 },
        { units = { "broodlord", "neurolictor" }, or_else = { "lictor" }, groups = 1, weight = 1 },
        { units = { "ravener" }, n = { 2, 4 }, weight = 1 },
      },
      synaptic_host = {
        { units = { "hive_tyrant" }, always = true },
        {
          units = { "termagant", "hormagaunt" }, always = true, groups = 4, n = { 8, 18 }, with = { "neurogaunt" },
          leaders = { "warrior_ranged", "warrior_melee", "zoanthrope", "winged_prime", "tyranid_prime", "neurotyrant" },
        },
        { units = { "tyrant_guard" }, or_else = { "venomthrope" }, groups = 1, n = { 1, 3 } },
        { units = { "genestealer" }, n = { 4, 8 }, weight = 1 },
        { units = { "venomthrope", "hive_guard", "biovore" }, n = { 1, 3 }, weight = 1 },
      },
      artillery = {
        { units = { "biovore" }, always = true, groups = 2, n = { 1, 3 }, weight = 1 },
        { units = { "exocrine" }, groups = 2 },
        { units = { "termagant" }, always = true, groups = 1, n = { 10, 20 }, leaders = { "warrior_ranged" }, weight = 1 },
        { units = { "barbgaunt" }, groups = 1, n = { 5, 10 }, leaders = { "warrior_ranged", "zoanthrope" }, weight = 1 },
        { units = { "exocrine", "tyrannofex" }, or_else = { "exocrine" }, weight = 1 },
      },
      from_below = {
        { units = { "trygon" }, or_else = { "ravener" }, always = true, n = { 2, 4 } },
        { units = { "ravener" }, always = true, groups = 3, n = { 2, 6 }, leaders = { "hyperadapted_ravener" }, weight = 3 },
        { units = { "hormagaunt", "ripper_swarm" }, groups = 1, n = { 8, 15 }, leaders = { "warrior_melee" }, weight = 1 },
        { units = { "trygon" }, or_else = { "ravener" }, n = { 2, 4 }, weight = 1 },
      },
    },
  },
  ranks = {},
  grades = {},
  names = {},
  text = {},
  hub = {},
  campaign = {
    story = "the_feeding", story_name = "The Feeding", called = "the Tyranids", currency = "Biomatter", hub = "vesper_ix",
    eats = true, talks = false, fearless = true, traits = false, broods = 10, adapts = true, lost_for_good = true, regrows = { battles = 3, cost = 40 },
    money_is = "biomatter",
    force = { { "termagant", 30 }, { "hormagaunt", 20 }, { "warrior_ranged", 2 }, { "warrior_melee", 1 }, { "genestealer", 3 }, { "lictor", 1 }, { "venomthrope", 1 } },
    basic = { { "termagant", 20 }, { "warrior_ranged", 1 } },
    units = { tank = "carnifex", wreck = "carnifex", machine = "carnifex", monster = "carnifex" },
    gets = { favour = "spore_mines" },
    recruits = 9,
    money = { start = 90, turn = 10, win = 16, loss = 8, body = 1.6 },
    prices = { body = 0.5, vehicle = 0.9, heal = 5, improvement = 190, fortify = 18, swap = 12 },
    wants = { food = 3.5, bodies = 3, people = 3, nest = 2, below = 1.5, dock = 1, water = 1 },
    holds = { "the_sump", "the_warren", "the_ninth_rows", "gravediggers_town", "the_grain_sea", "the_slaughter_yards", "red_cathedral", "under_ice", "the_burn", "the_nest", "the_green_temple", "cold_storage" },
    needs = { "food", "bodies", "people" },
    totals = {
      { id = "biomatter", name = "Biomatter", text = "What the swarm has eaten and not used yet." },
      {
        id = "alarm", name = "Alarm", start = 2, high = 10, text = "How much the Imperium knows about you.", side = "axis", last = "They know that you're coming, and are ready for you.",
        mods = { { id = "food", n = 0.8, from = 3 }, { id = "fire", n = 1.25, from = 3 } },
      },
      { id = "voice", name = "What it has learned", story = true, start = 1, high = 4, text = "What the swarm can do that it couldn't do before." },
      { id = "ways_on_board", name = "Ways into the docks", story = true, high = 14, text = "Every way into the docks that you have found." },
    },
    adds = {
      loss = { totals = { alarm = 0.5 } }, rest = { totals = { alarm = -0.5 } }, sabotage = { win = { totals = { alarm = -1 } } }, vanguard = { win = { totals = { alarm = -0.5 } } },
      infiltration = { win = { totals = { alarm = -0.5 } } }, storm_the_stronghold = { win = { totals = { alarm = 0.5 } } }, hold_the_line = { win = { totals = { alarm = 0.5 } } },
      drown_them = { win = { totals = { alarm = 0.5 } } },
    },
    joins = {
      { units = { "mucolid_spore", "pyrovore" }, needs = { count = { fire_seen = 3 } } },
      { units = { "broodlord" }, needs = { place = "mother_of_splinters" } },
      { units = { "von_ryans_leaper" }, needs = { count = { scout_wins = 3 } } },
      { units = { "hive_guard", "tyrannofex" }, needs = { count = { vehicles_killed = 5 } } },
      { units = { "tyrant_guard" }, needs = { count = { nodes_sniped = 1 } } },
      { units = { "neurolictor", "neurotyrant", "maleceptor" }, needs = { count = { psykers_killed = 3 } } },
      { units = { "hyperadapted_ravener", "trygon" }, needs = { count = { tunnels_used = 3 } } },
      { units = { "tyranid_prime" }, needs = { survived = { "tyranid_prime", 0 } } },
      { units = { "screamer_killer", "haruspex", "psychophage" }, needs = { eaten = 1 } },
      { units = { "norn_emissary" }, needs = { flag = "norn_grown" } },
    },
    turns_into = { warrior_ranged = { "tyranid_prime", 8 }, warrior_melee = { "tyranid_prime", 8 } },
    improvements = {
      more_beds = "Larger reclamation sacs", better_training = "Richer brood chambers", bigger_workshop = "A deeper pool", listening_post = "Living ears", more_storage = "Storage cysts",
      second_landing_craft_or_ramp = "A second launch cyst",
    },
    -- Nobody asks a swarm for help. These are smells and signals that one brood can follow.
    errands = {
      {
        id = "scent", where = "people", type = "hunt", why = "One of your broods has found the trail of a patrol from {enemy} that has lost its way near {site}.", gain = "A meal, and nobody misses it.",
        again = "The trail near {site} is fresh again, and there are more of them.", more = "A larger meal.", leave = "The trail goes cold.", pays = { money = 16 }, extra = { money = 8 },
      },
      {
        id = "cocoon", where = "below", type = "retrieve", why = "Something of the swarm's is still alive in a cocoon under {site}, and it's calling.", gain = "What is inside belongs to you.",
        again = "There's a second cocoon under {site}.", more = "What is inside is larger.", leave = "It stops calling.", pays = { join = { { "genestealer", 2 } } }, extra = { join = { { "warrior_melee", 1 } } },
      },
      {
        id = "carrion", where = "road", type = "scavenge", why = "{enemy} are moving their dead past {site} on open wagons.", gain = "The wagons are full.",
        again = "The wagons are passing {site} again, with more guards.", more = "There are more wagons this time.", leave = "The wagons get through.", pays = { money = 18 }, extra = { money = 6 },
      },
      {
        id = "ears", where = "vox", type = "infiltration", why = "Somebody at {site} listens to the ground all night and writes down what he hears.", gain = "Nobody writes anything down any more, and the Imperium knows a little less.",
        again = "Somebody else at {site} has found the notes.", more = "The notes are gone too.", leave = "He goes on writing.", pays = { totals = { alarm = -1 }, money = 5 }, extra = { totals = { alarm = -0.5 } },
      },
    },
  },
}
