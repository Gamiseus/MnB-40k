-- An army, small and ready to play. Copy this file into the folder factions/ of your own mod, name the copy after your army,
-- and change `id` to that name. MODDING.md goes through it step by step and explains every key, with those that aren't here.
-- The game doesn't load the template itself.
return {
  id = "example_army",                       -- the file's name
  name = "Example Army",
  plays = { "How it plays, in three short sentences.", "The page where an army is chosen shows them.", "Say what it's good at, and what it isn't." },
  difficulty = 1,                            -- 1 (good to start with) to 3 (hard to learn)
  purse = { name = "Supplies", start = 3, most = 10, every = 45 },   -- what pays for support cards

  -- Battles ask for these and never for a unit by its name. Each needs a unit, and one unit can have several.
  roles = {
    line = "example_trooper", leader = "example_sergeant", heavy = "example_gunner", at = "example_hunter",
    scout = "example_scout", elite = "example_veteran", support = "example_scout",
  },

  -- Everything the army has. An id has to be one that no other army uses, so begin all of them with the same word.
  data = {
    units = {
      example_trooper = {
        name = "Example Trooper", text = "Cheap, and good enough in numbers.",
        cost = 9, hp = 100, cbt = 31, speed = 85, morale = 40, armour = 0, weapon = "lasgun",
        skills = {
          { id = "frag_grenade", name = "Frag Grenade", text = "Two of them throw at the same spot." },
          { id = "hold_fast", name = "Hold Fast", text = "Nobody in the squad can be pinned for 15 seconds." },
        },
      },
      example_sergeant = {
        name = "Example Sergeant", text = "Leads a squad. Those near him recover their morale.",
        cost = 14, hp = 120, cbt = 38, speed = 87, morale = 60, armour = 0, weapon = "bolt_pistol",
        trait = { id = "example_calm", name = "Calm", text = "Soldiers within 150 pixels of him get their morale back faster." },
      },
      example_gunner = {
        name = "Example Gunner", text = "A heavy bolter. It needs time to get into position.",
        cost = 24, hp = 110, cbt = 32, speed = 65, morale = 45, armour = 0, weapon = "heavy_bolter",
      },
      example_hunter = {
        name = "Example Hunter", text = "Carries a lascannon for tanks and monsters.",
        cost = 28, hp = 110, cbt = 34, speed = 65, morale = 45, armour = 0, weapon = "lascannon",
      },
      example_scout = {
        name = "Example Scout", text = "Shoots from a long way off.",
        cost = 16, hp = 80, cbt = 45, speed = 95, morale = 40, armour = 0, weapon = "long_las",
      },
      example_veteran = {
        name = "Example Veteran", text = "Better armour, a better gun, and a way to get out of trouble.",
        cost = 20, hp = 115, cbt = 42, speed = 88, morale = 65, armour = 1, weapon = "hot_shot_lasgun",
        skills = { { id = "example_second_wind", name = "Second Wind", text = "He heals 40 health." } },
      },
    },
    vehicles = {
      example_carrier = {
        name = "Example Carrier", text = "Takes ten soldiers to where they are needed.",
        cost = 30, hp = 350, armour = { front = 2, rear = 1 }, pace = "steady", seats = 10,
        stands_on = { allied = "halfTrack", axis = "sdkfz" },
      },
    },
    cards = {
      example_salvo = { name = "Example Salvo", text = "Four shells on one spot.", price = 3, cools = 60 },
      example_rations = { name = "Hot Rations", text = "Your soldiers near the spot heal 40 health.", price = 2, cools = 45 },
    },
    origins = {
      example_first = { name = "Example First", text = "Nothing about them is special." },
      example_coast = { name = "Example Coast", text = "They shoot a tenth further." },
    },
    commanders = {
      example_colonel = { name = "Colonel Example", text = "She attacks early and with everything she has." },
    },
  },

  -- What only this army's files say about them. The looks here are borrowed from another army until you have your own.
  units = {
    example_trooper = { look = "guard/cadian" },
    example_sergeant = { look = "guard/sergeant", knows_all = true },      -- knows_all: every skill from the start
    example_gunner = { look = "guard/heavy_bolter" },
    example_hunter = { look = "guard/lascannon" },
    example_scout = { look = "guard/ratling" },
    example_veteran = { look = "guard/kasrkin" },
  },
  heavies = {
    example_carrier = {
      look = "guard/chimera", scale = 0.8,
      guns = {
        { weapon = "multi_laser", turret = "Turret", at = { 0, -9 }, muzzles = { { -9, 84 }, { 0, 84 }, { 9, 84 } } },
        { weapon = "heavy_bolter", at = { 15, 90 }, muzzle = { 0, 26 }, arc = 35 },
      },
    },
  },
  origins = { example_coast = { range = 1.1 } },
  commanders = { example_colonel = { unit = "example_sergeant", health = 220 } },
  leanings = { example_colonel = { odds = 0.7, reserve = 0 } },
  doctrine = { moves = "bounds", reserve = 0.25, flank = 0.3, breaks = 0.4, odds = 1.1 },   -- how the machine leads it

  muster = {
    groups = {
      squad = {
        units = { "example_trooper", "example_veteran" }, size = { 5, 10 },
        leader = "must", leaders = { "example_sergeant" },
      },
      team = { units = { "example_gunner", "example_hunter", "example_scout" }, size = { 1, 3 } },
    },
  },

  ranks = { "Recruit", "Trooper", "Corporal", "Veteran" },
  names = { first = { "Ada", "Bram", "Cole", "Dora", "Emil" }, last = { "Ash", "Birch", "Cole", "Dunn", "Elder" } },
}
