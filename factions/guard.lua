-- Astra Militarum. _template.lua explains every field.
local big = { hit_chance = 1.25, radius = 8, click = 40, ring = 1.4 }
local small = { hit_chance = 0.85 }
return {
  id = "guard",
  name = "Astra Militarum",
  adjective = "Guard",
  era = "indomitus",
  theme = { look = "steel" },
  plays = {
    "You command sections of soldiers: where they stand, which way they face and when they fire.",
    "Officers give Orders that make everyone near them faster, tougher or more accurate for ten seconds.",
    "Soldiers are easy to kill and they panic. Artillery and tanks do the heavy work.",
  },
  difficulty = 1,
  control = "section",
  resource = "command",
  units = {
    krieg = { grim = { step = 5, most = 15 } },
    ogryn = { scale = 1.6, body = big },
    bullgryn = { scale = 1.6, body = big },
    ratling = { scale = 0.8, body = small },
    rough_rider = { look = "sergeant" },
    ratling_spotter = { scale = 0.8, body = small },
    platoon_commander = { commands = 250 },          -- how far off a section without a Sergeant still hears him
    commissar = { commands = 250 },
  },
  roles = {
    line = "cadian", leader = "sergeant", heavy = "heavy_bolter", at = "lascannon", scout = "ratling",
    elite = "kasrkin", support = "field_medic", crew = "conscript",
  },
  cards = {},
  heavies = {},
  doctrine = {},

  -- What a force can be made of, for lua/muster.lua.
  muster = {
    groups = {
      section = {
        units = { "cadian", "krieg", "catachan", "kasrkin", "krieg_grenadier" }, size = { 5, 10 },
        leader = "must", leaders = { "sergeant" }, most_with = 2,
        with = { "vox_operator", "field_medic", "combat_engineer", "special_weapons", "ministorum_priest", "standard_bearer" },
      },
      conscripts = {
        units = { "conscript" }, size = { 20, 20 }, leader = "must", leaders = { "sergeant" }, most_with = 2,
        with = { "vox_operator", "field_medic", "combat_engineer", "special_weapons", "ministorum_priest", "standard_bearer" },
      },
      team = { units = { "heavy_bolter", "lascannon", "mortar_crew", "missile_gunner", "autocannon_crew" }, size = { 1, 3 } },
      small = { units = { "ogryn", "bullgryn", "combat_servitor", "ratling" }, size = { 1, 5 } },
      riders = { units = { "rough_rider" }, size = { 3, 9 } },
    },
    units = {
      master_of_ordnance = { unique = true },
      officer_of_the_fleet = { unique = true },
      kasrkin = { hurts_armour = true },             -- his first skill is the krak grenade
      leman_russ = { hurts_armour = true },
      armoured_sentinel = { hurts_armour = "Lascannon" },
      basilisk = { hurts_armour = true },
      rogal_dorn = { hurts_armour = true, from = 600 },
    },
    vehicles = { { 200, 2 }, { 400, 3 }, { 600, 5 }, { 900, 7 }, { 1200, 9 } },
    wants = {
      {
        units = { "platoon_commander", "commissar" },
        text = "This force has no officer or Commissar, so it won't earn any Command during the battle.",
      },
    },
    answers = {
      { with = "special_weapons", weapon = "meltagun" }, { units = { "lascannon" } }, { units = { "missile_gunner", "lascannon" } },
    },
    motor_pool = { "chimera", "scout_sentinel", "leman_russ" },
    origins = {
      krieg = { instead = { cadian = "krieg" } },
      catachan = {
        instead = { cadian = "catachan" }, vehicles = { "scout_sentinel", "armoured_sentinel", "centaur" },
        why = "Catachans can't bring a vehicle heavier than a Sentinel.",
      },
      valhallan = { free = { conscript = 1 } },
      vostroyan = { soldiers = 10 / 9 },
      steel_legion = { for_each = { chimera = { group = "section", times = 0.5 } } },
    },
    templates = {
      first = {
        { units = { "platoon_commander" }, always = true },
        { units = { "cadian" }, groups = 3, n = { 6, 10 }, with = { "field_medic", "vox_operator", "special_weapons" }, weight = 2 },
        { units = { "lascannon" }, groups = 1, n = { 1, 2 } },
        { units = { "leman_russ" }, or_else = { "scout_sentinel" }, groups = 1 },
        { units = { "heavy_bolter" }, weight = 1, n = { 1, 3 } },
        { units = { "chimera" }, or_else = { "scout_sentinel" }, weight = 1 },
      },
      rifle_company = {
        { units = { "platoon_commander" }, always = true },
        {
          units = { "cadian" }, groups = 5, n = { 6, 10 }, most_with = 1, weight = 3,
          with = { "vox_operator", "field_medic", "combat_engineer", "special_weapons" },
        },
        { units = { "heavy_bolter", "lascannon", "autocannon_crew" }, n = { 1, 2 }, weight = 1 },
        { units = { "commissar" }, weight = 1, most = 1 },
      },
      armoured_fist = {
        { units = { "leman_russ" }, or_else = { "armoured_sentinel", "scout_sentinel" }, always = true },
        {
          units = { "cadian", "cadian", "kasrkin" }, always = true, groups = 3, n = { 6, 10 }, most_with = 1, weight = 2,
          with = { "vox_operator", "field_medic", "special_weapons" },
        },
        { units = { "chimera" }, or_else = { "scout_sentinel", "centaur" }, groups = 3 },
        { units = { "platoon_commander" }, groups = 1, weight = 1, most = 2 },
        { units = { "leman_russ", "hellhound" }, or_else = { "armoured_sentinel", "scout_sentinel" }, weight = 1 },
      },
      gun_line = {
        { units = { "cadian" }, always = true, n = { 6, 9 }, with = { "combat_engineer" } },
        { units = { "heavy_bolter", "lascannon", "autocannon_crew", "missile_gunner" }, always = true, groups = 3, n = { 2, 3 }, weight = 3 },
        { units = { "mortar_crew", "basilisk" }, or_else = { "mortar_crew", "lascannon" }, groups = 1, n = { 2, 3 }, weight = 1 },
        { units = { "platoon_commander" }, groups = 1 },
        { units = { "cadian" }, n = { 6, 9 }, with = { "combat_engineer" }, groups = 1, weight = 1 },
        { units = { "combat_servitor", "ratling" }, n = { 2, 3 }, weight = 1 },
        { units = { "master_of_ordnance" }, weight = 1 },
      },
      tank_troop = {
        { units = { "leman_russ" }, or_else = { "armoured_sentinel", "scout_sentinel" }, always = true },
        { units = { "enginseer" }, always = true },
        { units = { "cadian", "kasrkin" }, always = true, n = { 5, 10 }, with = { "special_weapons", "field_medic" } },
        { units = { "leman_russ", "leman_russ", "hellhound", "rogal_dorn" }, or_else = { "armoured_sentinel", "scout_sentinel" }, groups = 2 },
        { units = { "scout_sentinel", "armoured_sentinel", "chimera" }, weight = 2 },
        { units = { "cadian", "kasrkin" }, n = { 5, 10 }, with = { "special_weapons", "field_medic" }, weight = 1 },
        { units = { "platoon_commander" }, weight = 1, most = 1 },
      },
      siege_company = {
        { units = { "basilisk" }, or_else = { "mortar_crew", "lascannon" }, always = true, groups = 1, n = { 2, 3 } },
        { units = { "krieg" }, always = true, groups = 3, n = { 7, 10 }, with = { "combat_engineer", "special_weapons", "field_medic" }, weight = 2 },
        { units = { "krieg_grenadier" }, or_else = { "krieg" }, groups = 1, n = { 5, 10 }, weight = 1 },
        { units = { "platoon_commander", "commissar" }, groups = 1 },
        { units = { "mortar_crew", "lascannon", "heavy_bolter" }, n = { 1, 3 }, weight = 1 },
      },
      conscript_regiment = {
        { units = { "conscript" }, or_else = { "cadian" }, always = true, groups = 3, with = { "special_weapons", "vox_operator" }, most_with = 1 },
        { units = { "commissar" }, always = true, groups = 2 },
        { units = { "ministorum_priest" }, or_else = { "field_medic" }, groups = 1 },
        { units = { "heavy_bolter", "lascannon", "mortar_crew" }, n = { 1, 3 }, weight = 2 },
        { units = { "cadian" }, n = { 5, 10 }, weight = 1 },
        { units = { "conscript" }, or_else = { "cadian" }, weight = 0.4 },
      },
    },
  },
  ranks = {},
  grades = {},
  names = {
    first = {
      "Aldric", "Anselm", "Bastian", "Benno", "Brecht", "Caden", "Corvin", "Dace", "Darrow", "Edric", "Elsa", "Ferrin", "Gerta",
      "Goran", "Halla", "Harl", "Ilse", "Ivo", "Jarek", "Jorun", "Kasper", "Katrin", "Lenz", "Lorne", "Maren", "Marek", "Nessa",
      "Niall", "Oskar", "Osric", "Petra", "Quillon", "Rafe", "Renna", "Sabine", "Soren", "Tamsin", "Teodor", "Ulrich", "Vera",
      "Viktor", "Wendel", "Yara", "Zoltan",
    },
    last = {
      "Abend", "Arkwright", "Barrow", "Bexley", "Brandt", "Calloway", "Carrick", "Corbin", "Dragan", "Dunmore", "Eckhart", "Falk",
      "Farrow", "Garland", "Grieve", "Hale", "Harker", "Hollis", "Ironside", "Jessen", "Kessler", "Krol", "Lang", "Lorrimer", "Mathis",
      "Merrow", "Novak", "Orlov", "Pascal", "Penrose", "Quist", "Radek", "Reyes", "Rusk", "Sable", "Stroud", "Tarrant", "Thorne",
      "Ulm", "Vance", "Voss", "Weller", "Wyck", "Zeller",
    },
  },
  text = {},
  hub = {},
  campaign = {
    story = "the_last_relay", story_name = "The Last Relay", called = "the Guard", currency = "Requisition", hub = "vesper_ix", orders = true,
    force = { { "cadian", 24 }, { "sergeant", 3 }, { "commissar", 1 }, { "vox_operator", 1 }, { "field_medic", 2 }, { "heavy_bolter", 1 }, { "ratling", 1 }, { "special_weapons", 1 } },
    basic = { { "conscript", 12 }, { "sergeant", 1 } },
    units = { tank = "leman_russ", wreck = "chimera", machine = "chimera", monster = "leman_russ" },
    gets = { tank = "leman_russ", engineer = "combat_engineer", conscript = "conscript", favour = "basilisk" },
    recruits = 6,
    money = { start = 100, turn = 16, win = 26, loss = 12, per = { standing = 3 } },
    prices = { body = 0.5, vehicle = 1.1, heal = 6, improvement = 170, fortify = 20, swap = 12 },
    -- As the enemy: what it goes for, where it stands when the war starts, and what it does with those it finds on the field.
    wants = { people = 3, food = 2, fuel = 2, vox = 2, dock = 2, medicine = 2, road = 1, shrine = 1, fort = 1 },
    holds = {
      "the_lower_habs", "relay_hill", "the_long_stair", "the_cage_line", "block_omega", "wardens_keep", "tank_farm_six", "the_causeway", "pump_house_ansel",
      "pit_chapel", "the_pilgrim_road", "orlans_basilica", "the_long_deck", "clamps_one_and_two", "the_spine", "gate_seven", "fuel_ring", "the_door",
      "silo_row", "the_dykes", "tithe_station", "harrow_town", "the_wells", "crawler_city", "last_pump", "station_cold_ear", "hook_harbour", "the_blue_steps",
      "widows_light", "the_pour", "proving_ground", "the_delta", "kettle_trail", "camp_mercy", "listening_tree",
    },
    captures = { at = "the_cage_line", share = 0.5, text = "was shot after the battle" },
    needs = { "people", "dock", "vox" },
    totals = {
      { id = "people", name = "People", text = "Everybody you have found and brought to the docks.", last = "{n} people are at the docks." },
      { id = "ships", name = "Ships", story = true, start = 1, high = 8, text = "The ships that can carry them." },
      { id = "proof", name = "Proof", story = true, high = 7, text = "What you know about the distress call." },
      {
        id = "standing", name = "Standing", start = 2, high = 5, text = "How much command trusts you.", last = "Command trusts you, and sends {n} more support cards.",
        mods = { { id = "resource", per = 1 }, { id = "no_artillery", n = true, to = 0 }, { id = "vehicle_price", n = 0.75, from = 4 } },
      },
      {
        id = "the_swarms_food", name = "The swarm's food", eater = true, high = 40, text = "What the swarm has eaten. It brings more monsters for it.",
        last = "The swarm has grown {n} more monsters from what it has eaten.", side = "axis",
        mods = { { id = "bring", unit = "monster", per = 0.34, side = "axis", act = 4, eater = true } },
      },
    },
    adds = {
      evacuation = { win = { totals = { people = 600 } } }, count_the_living = { win = { totals = { people = 500 } } }, rescue = { win = { totals = { people = 150 } } },
      last_stand = { win = { totals = { people = 400 } } }, street_by_street = { win = { totals = { people = 200 } } }, convoy = { win = { totals = { people = 100 } } },
      hold_the_order = { win = { totals = { standing = 1 } }, loss = { totals = { standing = -1 } } }, the_big_push = { win = { totals = { standing = 1 } } },
      burn_the_fields = { win = { totals = { the_swarms_food = -1 } } },
    },
    -- In the order of the design's list of who joins.
    joins = {
      { units = { "conscript" }, needs = { lost = 50 } },
      { units = { "krieg_grenadier", "officer_of_the_fleet" }, needs = { total = { standing = 4 } } },
      { units = { "ministorum_priest", "standard_bearer" }, needs = { place = "saint_orlans_rest" } },
      { units = { "astropath" }, needs = { site = "relay_hill" } },
      { units = { "combat_servitor", "armoured_sentinel", "hydra", "rogal_dorn" }, needs = { place = "anvil_secundus" } },
      { units = { "mortar_crew", "autocannon_crew", "missile_gunner", "master_of_ordnance", "basilisk" }, needs = { site = "proving_ground" } },
      { units = { "hellhound", "taurox" }, needs = { place = "gants_furnace" } },
      { units = { "rough_rider", "centaur" }, needs = { place = "harrows_tithe" } },
      { units = { "ratling_spotter" }, needs = { survived = { "ratling", 5 } } },
    },
    kit = {
      lucky_medal = { downs = 2 }, master_crafted_lasgun = { price = 30, needs = { site = "the_pour" } }, refractor_field = { price = 35, needs = { site = "the_long_stair" } },
      regimental_standard = {}, augur_array = { price = 20, needs = { site = "station_cold_ear" } }, bionic_eye = { price = 15, needs = { site = "camp_mercy" } },
      carapace = { price = 20 }, camo_cloak = { price = 15, needs = { site = "listening_tree", count = { helped = 1 } } },
      demolition_satchel = { price = 15, needs = { site = "quarry_nine" }, once = true }, old_family_sword = {}, extra_rations = { price = 10, once = true }, quills_little_favour = {},
    },
    improvements = {
      more_beds = "A bigger medicae", better_training = "A drill yard", bigger_workshop = "An Enginseer's bay", listening_post = "A listening post", more_storage = "Another hold",
      somewhere_to_unwind = "A chapel", second_landing_craft_or_ramp = "A second lander", bigger_memorial = "A longer wall of names",
    },
    errands = {
      {
        id = "farmer", where = "food", type = "rescue", why = "A farmer's family is behind the lines of {enemy} at {site}, and nobody else will go.", gain = "He pays with what he has: food, and a son who can shoot.",
        again = "The farmer is back. This time it's his whole village at {site}, and they've put their savings together.", more = "They pay a lot better than he could.",
        pays = { money = 10, join = { { "line", 1 } } }, extra = { join = { { "line", 3 } }, totals = { people = 100 } },
      },
      {
        id = "medic", where = "medicine", type = "retrieve", why = "A doctor has run out of medicine. There are twenty crates of it at {site}, right in front of {enemy}.", gain = "She looks after your wounded for it.",
        again = "The doctor needs instruments now, and she knows that they're at {site}.", more = "She looks after your wounded, and gives you what she can spare.",
        pays = { heal = 1, money = 6 }, extra = { kit = true },
      },
      {
        id = "stoker", where = "power", type = "sabotage", why = "A stoker who has fled from {site} knows which valve {enemy} mustn't close. He needs somebody who can get him there.", gain = "He tells you where the fuel is hidden.",
        again = "The stoker wants to finish what he began at {site}.", more = "He has found something in the machine rooms that he'd rather not keep.",
        pays = { money = 16 }, extra = { kit = true },
      },
      {
        id = "chaplain", where = "shrine", type = "retrieve", why = "A preacher wants the bones of a saint back from {site} before {enemy} throw them out.", gain = "He tells everybody who helped him.",
        again = "The preacher has heard of a second relic at {site}. He seems surprised himself.", more = "The church thanks you with money and people.",
        pays = { money = 8, later = { { id = "morale", n = 1.1, battles = 2, text = "A preacher has blessed them." } } }, extra = { recruits = 4 },
      },
      {
        id = "sutler", where = "road", type = "ambush", why = "Somebody who trades with every regiment has lost three wagons to {enemy} near {site}. She wants to know who is telling them.", gain = "She pays well, and always has.",
        again = "The trader has found out who it was, and he's at {site} tonight.", more = "She pays very well.",
        pays = { money = 20 }, extra = { kit = "foreign" },
      },
    },
  },
}
