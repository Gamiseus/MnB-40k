-- What each of the 78 sites and 13 places is good for, in numbers. What it says about itself is in data/places.lua ("gives").
--
-- tags      what is there. The enemy goes after the tags its pack wants, and causes, prices and events ask for them
-- links     true: from here every other site of the place is next door. Otherwise only the two beside it are
-- port      ships land here, so it is next door to the other ports
-- money     a turn; recruits: how many more may join a turn; heal, repair: turns sooner; kit: finds an act
-- vehicles, equipment   how much of the price is left; card: free support cards a battle
-- sees      the enemy's targets a turn earlier; shows: what you know of a battle before you choose it
-- from      a site without which the place gives nothing. bridge: one more site that is next door
-- mods      what it changes in battles, as in effects.lua, with where = "site", "place" or "all". card = true: the army's own big gun
-- eats      what it gives instead to an army that eats
local function here(id, n, side) return { id = id, n = n, side = side or "allied", where = "place" } end
local function all(id, n, side) return { id = id, n = n, side = side or "allied", where = "all" } end

return {
  sites = {
    customs_row = { tags = { "loot", "parts" }, money = 5, kit = 1 },
    the_lower_habs = { tags = { "people", "town" }, recruits = 3, eats = { money = 4 } },
    relay_hill = { tags = { "vox", "high" }, sees = true },
    the_long_stair = { tags = { "guns", "fort", "town", "lift" }, port = true, mods = { here("reserves", -60), { id = "card", n = 1, card = true, side = "allied", where = "place" } } },
    berth_nineteen = { tags = { "dock", "loot" }, port = true, vehicles_away = 0.9 },
    the_sump = { tags = { "food", "below" }, links = true, money = 1 },

    quarry_nine = { tags = { "mine", "parts" }, mods = { all("item", "demolition_satchel") } },
    the_cage_line = { tags = { "prison", "road", "rail" }, rescued = 1 },
    block_omega = { tags = { "prison", "fort" }, safe = true },
    the_lift = { tags = { "mine", "parts", "power" }, repair = 1 },
    wardens_keep = { tags = { "fort", "guns", "dock" }, port = true, kit = 1 },
    the_warren = { tags = { "below" }, links = true },

    tank_farm_six = { tags = { "fuel" }, vehicles = 0.9 },
    the_causeway = { tags = { "fuel", "road" }, vehicles = 0.95 },
    flare_field = { tags = { "fuel", "open" } },
    pump_house_ansel = { tags = { "fuel", "power" } },
    the_ash_villages = { tags = { "people", "town", "parts" }, engineers = true, eats = { money = 2 } },
    gants_chair = { tags = { "fort", "loot", "dock" }, port = true, card = 1 },

    the_ninth_rows = { tags = { "bodies", "shrine" }, eats = { money = 8 } },
    pit_chapel = { tags = { "bodies", "below", "shrine" }, seals = true, eats = { money = 4 } },
    the_pilgrim_road = { tags = { "road", "people" }, port = true, links = true, money = 4 },
    orlans_basilica = {
      tags = { "shrine", "people", "fort" }, mods = { here("morale", 1.2), here("synapse", 0.75, "axis") },
      eats = {},
    },
    the_gardens = { tags = { "cover" }, hides = true },
    gravediggers_town = { tags = { "people", "town", "bodies" }, warns = true, eats = { money = 2 } },

    the_long_deck = { tags = { "dock", "open" }, port = true, money = 2 },
    clamps_one_and_two = { tags = { "dock", "power" } },
    the_spine = { tags = { "road" }, links = true },
    gate_seven = { tags = { "people", "dock" }, recruits = 2, eats = { money = 4 } },
    fuel_ring = { tags = { "fuel" }, mods = { { id = "cooldown", n = 0.75, side = "allied", where = "all", calls = { "airstrike", "supply" } } } },
    the_door = { tags = { "dock", "fort" }, port = true },

    the_grain_sea = { tags = { "food", "cover", "open" }, money = 4, hides = true },
    silo_row = { tags = { "food", "rail" }, money = 2 },
    the_dykes = { tags = { "water", "road" }, floods = true },
    tithe_station = { tags = { "food", "dock", "rail" }, port = true, fast = true },
    harrow_town = {
      tags = { "people", "town", "road" }, bridge = "silo_row", militia = true, mods = { { id = "bring", n = 12, unit = "conscript", side = "allied", where = "place" } },
      eats = { money = 3 },
    },
    the_slaughter_yards = { tags = { "food", "bodies" }, heal = 1, eats = { money = 6 } },

    the_wells = { tags = { "water" }, mods = { here("morale", 0.85, "axis") } },
    crawler_city = { tags = { "people", "mine", "town" }, links = true, money = 6, eats = { money = 8 } },
    the_tracks = { tags = { "cover", "road" }, mods = { here("cover", 1.2) } },
    glass_flats = { tags = { "open", "high" }, mods = { { id = "card_price", n = -1, side = "allied", where = "place", calls = { "airstrike", "artillery" } } } },
    red_cathedral = { tags = { "shrine", "people" }, guides = true, mods = { here("hidden", 0.8) } },
    last_pump = { tags = { "water", "dock" }, port = true },

    station_cold_ear = { tags = { "vox" }, shows = "card" },
    hook_harbour = { tags = { "dock", "loot" }, port = true },
    the_blue_steps = { tags = { "high" }, warns = true },
    under_ice = { tags = { "below", "people", "food" }, links = true, eats = { money = 3 } },
    the_lead = { tags = { "water", "road" }, money = 1, mods = { here("resource", -2, "axis") } },
    widows_light = { tags = { "vox", "high" }, recruits = 1 },

    line_forty = { tags = { "parts", "guns", "power" }, port = true, tank = 8 },
    the_pour = { tags = { "parts", "power" }, equipment = 0.75 },
    slagside = { tags = { "people", "town", "loot" }, market = true, eats = { money = 3 } },
    the_data_crypt = { tags = { "below", "vox" }, plans = true },
    proving_ground = { tags = { "guns", "open" }, mods = { all("artillery", 1.2) } },
    magos_orrins_door = { tags = { "parts", "fort" }, equipment = 0.9 },

    the_delta = { tags = { "food", "water", "medicine" }, heal = 1 },
    kettle_trail = { tags = { "road" }, tanks = true },
    the_green_temple = { tags = { "shrine", "psychic" }, mods = { here("psychic", 1.5), here("psychic", 1.5, "axis") } },
    camp_mercy = { tags = { "medicine", "people" }, heal = 1, half_wounds = true, eats = { money = 3 } },
    the_burn = { tags = { "open", "air", "dock" }, port = true, air = true },
    listening_tree = { tags = { "vox", "cover" }, guides = true },

    where_the_city_was = { tags = { "open" }, lesson = "targets" },
    the_towers = { tags = { "power" }, lesson = "damage", eats = { money = 4 } },
    the_last_lit_window = { tags = { "vox" }, lesson = "rival" },
    the_pools = { tags = { "bodies", "nest" }, lesson = "pools", eats = { money = 4 } },
    dry_sea = { tags = { "loot", "open" }, lesson = "loot" },
    the_orbital_tether = { tags = { "dock" }, port = true, lesson = "vehicles" },

    the_penitent_hour = { tags = { "loot", "guns" }, kit = 1 },
    the_green_third = {
      tags = { "camp" }, recruits = 2, allies = true, mods = { { id = "bring", n = 8, unit = "slugga_boy", side = "allied", where = "place" } }, eats = {},
    },
    cold_storage = { tags = { "people" }, recruits = 2, eats = { money = 4 } },
    the_seam = { tags = { "road" }, port = true },
    the_nest = { tags = { "nest" }, nest = true },
    the_engine_that_works = { tags = { "power" }, steers = true },

    da_gate = { tags = { "loot", "fort", "dock" }, port = true, money = 4 },
    mek_row = { tags = { "parts" }, equipment = 0.7 },
    da_ring = { tags = { "camp" }, ring = true },
    da_track = { tags = { "open", "road" }, mods = { all("vehicle_speed", 1.1) } },
    squig_town = { tags = { "food", "camp" }, mods = { { id = "bring", n = 4, unit = "squig_herd", side = "allied", where = "all" } }, eats = { money = 5 } },
    da_pile = { tags = { "high", "camp" }, flag = true },
  },

  -- What the place itself gives to whoever holds more of its sites than anybody else.
  places = {
    vesper_ix = { recruits = 2, from = "the_lower_habs" },
    bridle = { frees = true },
    gants_furnace = { vehicles = 0.8, fuel = true },
    saint_orlans_rest = { card = 1, eats = { money = 6 } },
    pilgrim_anchorage = { mods = { all("reserves", -45) } },
    harrows_tithe = { food = true, heal = 1, eats = { money = 10 } },
    calders_thirst = { money = 10 },
    whitewake = { shows = "condition" },
    anvil_secundus = { mods = { all("vehicle", 1) } },
    thornmere = { mods = { all("start", "choose") } },
    lament = { nobody = true },                    -- its sites can't be held
    mother_of_splinters = { surprise = true },
    da_big_scrap = { mobs = true },
  },

  -- When a place opens. The army's own story can fight there earlier.
  opens = {
    vesper_ix = 1, bridle = 1, gants_furnace = 1, saint_orlans_rest = 1, pilgrim_anchorage = 1,
    harrows_tithe = 2, calders_thirst = 2, whitewake = 2, thornmere = 2, mother_of_splinters = 2, da_big_scrap = 2,
    anvil_secundus = 3, lament = 3,
  },
}
