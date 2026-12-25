-- Tyranids. _template.lua explains every field.
-- How its creatures fight. `creature` of a unit is laid over what its folder in creatures/ says, in Modular Creatures' own
-- words (body, brain, weapons, moves), and lua/swarm.lua hands it over. A move with a `type` is new to that creature. Health,
-- speed, skill and morale come from data/units.lua. A blow does about a third of its weapon's damage in the design,
-- because a creature strikes about three times as often as a man.
local SHOOTS = { aggression = 1, finishes = false, flank = 0, focus = 3, nerve = 60, pack = 0.8, range = 200, roam = 100, space = 26 }
local CUTS = { aggression = 1, flank = 0.6, focus = 2, nerve = 60, pack = 0.8, roam = 150, space = 18 }
local function but(brain, more)
  local out = {}
  for k, v in pairs(brain) do out[k] = v end
  for k, v in pairs(more) do out[k] = v end
  return out
end
-- Small ones and hunters eat a body in eight seconds, when it lies beside them and they have nothing else to do.
local FEED = { type = "feed", time = 8, feeds = 15, use = { every = 3, health = { 0, 1 } } }
-- A skill: the creature never does it unasked.
local ASKED = { chance = 0 }
-- How wide the small ones are, and how far round a foe they stand. From the picture alone they would be half as wide and
-- stand on top of each other. cover and hit are what they had without it.
local function room(r, reach) return { r = r, reach = reach, cover = 1, hit = 0.86 } end
-- What it does while its mind is at work.
local GESTURE = { type = "roar", radius = 0, fright = 0, verb = "call", use = ASKED }
-- Only to be seen and heard, now and then on the way to a foe.
local ROAR = { type = "roar", radius = 0, fright = 0, use = { every = 40, range = { 150, 500 } } }

-- Under the ground and up again, like the Ravener's.
local function digs(moves, far, hurts)
  moves.burrow = { type = "burrow", use = ASKED }
  moves.tunnel = { type = "tunnel", far = far, act = 20, faster = 1, trace = true }
  moves.surface = { type = "surface", warn = 4, damage = hurts, vehicle = 60, through_floor = false }
  return moves
end
local LONG_TUNNEL = {
  id = "long_tunnel", name = "Tunnel",
  text = "Lets it dig and come up anywhere within 1,000 pixels. The ground cracks four seconds before it comes up, and the tunnel stays open for other creatures.",
}

return {
  id = "tyranids",
  name = "Tyranids",
  theme = { look = "shell" },
  plays = {
    "You command a few large creatures, called synapse creatures or nodes, and the small ones around them do what they do.",
    "Small creatures that are too far from a leader stop obeying. When a leader dies, its creatures need another one close by.",
    "Your creatures eat the dead of both sides, and that pays for more of them.",
  },
  difficulty = 3,
  control = "synapse",
  creatures = true,                 -- its units are creatures of Modular Creatures, in creatures/
  purse = { name = "Biomass", start = 3, most = 12 },
  tanks = { "carnifex" },
  flamers = "pyrovore",
  units = {
    termagant = {
      creature = {
        body = room(13, 20), brain = SHOOTS, weapons = { { gun = "wh_fleshborer", socket = "bore", burst = 3, every = 2.2, range = 235, rounds = 10, reload = 4 } },
        moves = { strike = { damage = { 8, 16 } }, feed = FEED },
      },
    },
    hormagaunt = { creature = {
      body = { r = 13, reach = 20, cover = 1, hit = 0.86, wire = "ignore" }, brain = CUTS,
      moves = {
        strike = { damage = { 18, 34 } }, feed = FEED,
        leap = { type = "leap", damage = { 20, 38 }, far = 130, quick = 380, warn = 0.2, recover = 0.2, mark = false, use = { every = 5, range = { 25, 80 } } },
      },
    } },
    gargoyle = { creature = {
      body = { flies = "always", height = 62 }, brain = but(SHOOTS, { range = 180, space = 30 }),
      weapons = { { gun = "wh_fleshborer", socket = "bore", burst = 3, every = 2.6, range = 235, rounds = 10, reload = 4 } },
      moves = { strike = { damage = { 6, 12 } } },
    } },
    neurogaunt = { creature = {
      body = room(11, 18), brain = but(CUTS, { aggression = 0.2, pack = 1, flee_at = 0 }), moves = { strike = { damage = { 6, 14 } }, feed = FEED },
    } },
    barbgaunt = { creature = {
      body = room(14, 20), brain = but(SHOOTS, { range = 290, pack = 0.7, space = 34 }),
      weapons = { { gun = "wh_barblauncher", socket = "muzzle", every = 4.5, range = 330, rounds = 4, reload = 7 } },
      moves = { strike = { damage = { 10, 20 } }, feed = FEED },
    } },
    warrior_ranged = { name = "Ranged Warrior", creature = {
      body = room(15, 20), brain = but(SHOOTS, { range = 260, nerve = 100, focus = 5, pack = 0, space = 30 }),
      weapons = { { gun = "wh_deathspitter", socket = "bore", burst = 3, every = 3, range = 310, rounds = 21, reload = 5 } },
      moves = { strike = { damage = { 25, 45 } }, gesture = GESTURE },
    } },
    warrior_melee = { name = "Melee Warrior", creature = {
      body = room(15, 22), brain = but(CUTS, { nerve = 100, focus = 5, flank = 0.2, pack = 0, space = 30 }),
      moves = {
        strike = { damage = { 40, 70 }, vehicle = { 25, 50 }, victims = 2 },
        parry_stance = { type = "guard", armour = 90, hold = 5, cover = 0, use = ASKED },
        sunder = { type = "strike", damage = { 30, 50 }, vehicle = { 40, 70 }, hit = 100, warn = 0.4, use = ASKED },
      },
    } },
    winged_prime = { creature = {
      body = { flies = "moves", height = 70 }, brain = but(CUTS, { nerve = 100, focus = 5, pack = 0, space = 30 }),
      moves = {
        strike = { damage = { 30, 55 }, victims = 2 }, take_off = { type = "take_off" }, land = { type = "land", damage = 0, down = 0 },
        dive = { type = "dive", damage = { 40, 70 }, down = 2.5, push = 40, reach = 45, quick = 200, warn = 0.8, use = ASKED }, gesture = GESTURE,
      },
    } },
    zoanthrope = { creature = {
      body = { shield = { 40, regrow = 5 } }, brain = but(SHOOTS, { range = 330, nerve = 100, focus = 5, pack = 0, space = 40 }),
      weapons = { { gun = "wh_warp_blast", socket = "mouth", every = 4.5, range = 400 } },
      moves = {
        strike = { damage = { 8, 16 } }, gesture = GESTURE,
        warp_lance = {
          type = "spit", damage = { 190, 250 }, vehicle = { 260, 340 }, far = 440, quick = 1500, splash = 12, size = 11, warn = 1, mark = true,
          color = "9f7bff", verb = "roar", use = ASKED,
        },
      },
    } },
    venomthrope = { creature = {
      brain = but(CUTS, { aggression = 0.4, nerve = 100, flank = 0, pack = 0.8, space = 30 }),
      moves = {
        strike = { damage = { 14, 26 }, victims = 2, gives = { buff = "mud_and_blood_40000:poison" } }, feed = FEED,
        thicken = { type = "cloud", radius = 135, seconds = 12, damage_per_second = 5, color = "56642f", verb = "roar", use = ASKED },
      },
    } },
    genestealer = { creature = {
      body = room(13, 20), brain = but(CUTS, { nerve = 100, focus = 4, pack = 0.6, space = 16 }),
      moves = { strike = { damage = { 26, 48 }, hit = 92, vehicle = { 15, 30 } }, feed = FEED, rush = { type = "rush", faster = 2.3, act = 4, use = ASKED } },
    } },
    lictor = { creature = {
      brain = but(CUTS, { nerve = 100, flank = 1, focus = 8, pack = 0, patience = 4, space = 60 }),
      moves = {
        strike = { damage = { 32, 56 }, hit = 95, vehicle = { 15, 30 } }, gesture = GESTURE,       -- it would be seen eating
        ambush = {
          type = "pounce", link = "held", damage = { 10, 20 }, far = 320, quick = 520, warn = 0.25, hold = 14, lifts = "man", mark = false, use = ASKED,
        },
        drag = { type = "drag", to = "away", far = 220 },
      },
    } },
    carnifex = {
      weapon = "crushing_claws",
      creature = {
        body = { speed = 72, houses = "smash", trees = "push", tread = { damage = { 6, 14 } } },
        brain = { aggression = 1, focus = 8, nerve = 100, pack = 0, space = 40 },
        weapons = { { gun = "wh_bio_plasma", socket = "mouth", every = 9, range = 240, closest = 60 } },
        moves = {
          strike = { damage = { 60, 110 }, vehicle = { 110, 180 }, victims = 2 }, roar = ROAR,
          charge = {
            type = "charge", warn = 3, far = 700, faster = 3.6, damage = { 80, 130 }, vehicle = { 180, 260 }, push = 80, down = 2, recover_miss = 2,
            use = { every = 15, range = { 130, 620 } },
          },
        },
      },
    },
    tervigon = {
      weapon = "claws",
      trait = { id = "tervigon", text = "A synapse creature with a reach of 300 pixels. When it dies, the shock kills the Termagants closest to it." },
      skills = { { id = "birth", name = "Birth", text = "Turns 1 Biomass into three Termagants." } },
      creature = {
        body = { speed = 48 }, brain = but(SHOOTS, { range = 220, nerve = 100, focus = 6, pack = 0, space = 50 }),
        weapons = { { gun = { like = "wh_fleshborer", range = 260 }, socket = "mouth", burst = 6, every = 3.5, range = 260 } },
        moves = {
          strike = { damage = { 40, 80 }, vehicle = { 30, 60 }, victims = 2 },
          birth = { type = "spawn", kind = "termagant", n = 3, most = 15, warn = 1.6, use = ASKED },
        },
      },
    },
    exocrine = {
      weapon = "bio_plasmic_cannon",
      creature = {
        body = { speed = 42 }, brain = but(SHOOTS, { range = 470, nerve = 100, focus = 8, pack = 0, space = 60 }),
        weapons = { { gun = "wh_bio_plasmic_cannon", socket = "bore", every = 10, range = 520, braced = true, arc = 80 } },
        moves = {
          strike = { damage = { 40, 80 }, vehicle = { 30, 60 } },
          brace = { type = "brace", warn = 2.5, hold = 9, armour = 0, mark = false, use = { every = 1, range = { 60, 500 } } },
        },
      },
    },
    mucolid_spore = { creature = { brain = but(CUTS, { aggression = 0, pack = 0.8, roam = 60, space = 40 }), moves = { strike = { damage = { 1, 2 } } } } },
    von_ryans_leaper = { creature = {
      body = room(13, 20), brain = but(CUTS, { nerve = 100, focus = 6, pack = 0, patience = 4, space = 24 }),
      moves = {
        strike = { damage = { 28, 50 }, hit = 92, vehicle = { 15, 30 } }, feed = FEED,
        pounce = {
          type = "pounce", link = "pin", lifts = "man", hold = 600, damage = { 10, 20 }, clings = 0, far = 280, quick = 520, warn = 0.3, mark = false, use = ASKED,
        },
      },
    } },
    pyrovore = { creature = {
      body = { burns = 0, hurt = { side = { axis = 1 }, fire = 0 } }, brain = but(SHOOTS, { range = 95, nerve = 100, focus = 5, pack = 0, space = 40 }),
      weapons = { { gun = "wh_flamespurt", socket = "gun", burst = 5, every = 3.5, range = 130, rounds = 25, reload = 5 } },
      moves = { strike = { damage = { 14, 28 } }, feed = FEED },
    } },
    hive_guard = { creature = {
      brain = but(SHOOTS, { range = 400, nerve = 100, focus = 6, pack = 0, space = 40 }),
      weapons = { { gun = "wh_impaler_cannon", socket = "bore", every = 6, range = 430, rounds = 4, reload = 8, arc = 90 } },
      moves = { strike = { damage = { 30, 55 } }, dig_in = { type = "brace", warn = 1, hold = 600, armour = 0, mark = false, use = ASKED } },
    } },
    tyrant_guard = { creature = {
      brain = but(CUTS, { nerve = 100, focus = 5, flank = 0, pack = 0, space = 30 }),
      moves = {
        strike = { damage = { 60, 110 }, vehicle = { 90, 150 } }, roar = ROAR, shieldwall = { type = "guard", armour = 95, hold = 5, cover = 90, warn = 0.1, break_at = 100, use = ASKED },
      },
    } },
    hyperadapted_ravener = {
      skills = { LONG_TUNNEL, { id = "collapse", name = "Collapse", text = "Brings the tunnel down on anyone who followed it in." } },
      creature = {
        body = { r = 14, reach = 18 }, brain = but(CUTS, { nerve = 100, focus = 5, pack = 0, space = 30 }),
        moves = digs({ strike = { damage = { 28, 52 }, hit = 92, victims = 2, vehicle = { 15, 30 } }, gesture = GESTURE }, 1000, { 40, 70 }),
      },
    },
    neurolictor = { creature = {
      body = room(13, 20), brain = but(CUTS, { nerve = 100, flank = 1, focus = 8, pack = 0, patience = 4, space = 60 }),
      moves = { strike = { damage = { 30, 52 }, hit = 95, vehicle = { 15, 30 } }, gesture = GESTURE },
    } },
    tyranid_prime = { creature = {
      body = room(15, 26), brain = but(CUTS, { nerve = 100, focus = 5, flank = 0.2, pack = 0, space = 30 }),
      moves = { strike = { damage = { 48, 84 }, vehicle = { 30, 60 }, victims = 2 }, gesture = GESTURE },
    } },
    broodlord = { creature = {
      brain = { nerve = 100, focus = 5, pack = 0 }, moves = { strike = { damage = { 34, 60 } }, dominate = { gives = { root = 8, drops_gun = true } }, gesture = GESTURE },
    } },
    neurotyrant = {
      unasked = "psychic_scream",       -- its only weapon, so it does that by itself
      creature = {
        brain = { focus = 5, pack = 0 },
        moves = { pulse = { fright = 0, gives = { root = 0 } }, psychic_scream = { fright = 0 }, gesture = GESTURE },
      },
    },
    screamer_killer = {
      weapon = "talons",
      creature = {
        body = { speed = 72, houses = "smash", trees = "push", tread = { damage = { 6, 14 } } },
        brain = { aggression = 1, focus = 8, nerve = 100, pack = 0, space = 40 },
        weapons = { { gun = "wh_bio_plasma", socket = "throat", every = 7, range = 240, closest = 60 } },
        moves = {
          strike = { damage = { 55, 100 }, vehicle = { 80, 140 }, victims = 3 },
          -- Bio-plasma goes out all round with the scream.
          scream = { type = "roar", radius = 220, fright = 15, damage = { 15, 30 }, gives = { root = 3 }, warn = 0.8, use = { every = 16, range = { 0, 200 } } },
        },
      },
    },
    haruspex = {
      weapon = "claws",
      creature = {
        brain = { focus = 8, nerve = 100, pack = 0, space = 40 },
        moves = { swallow = { most = 300 }, feed = { use = { every = 6 } }, roar = ROAR },       -- whole, whoever it holds
      },
    },
    psychophage = {
      weapon = "teeth",
      creature = {
        body = { speed = 100, houses = "smash", trees = "push" }, brain = { aggression = 1, focus = 8, nerve = 100, pack = 0, space = 40 },
        moves = {
          strike = { damage = { 45, 85 }, vehicle = { 40, 80 }, victims = 2, drain = 0.3 },
          feed = FEED,
          shroud = { type = "roar", radius = 0, fright = 0, use = { every = 24, range = { 0, 600 } } },
        },
      },
    },
    trygon = {
      weapon = "talons", skills = { LONG_TUNNEL },
      creature = {
        body = { speed = 100, r = 20, reach = 20 }, brain = { aggression = 1, focus = 6, nerve = 100, pack = 0, space = 40 },
        moves = digs({
          strike = { damage = { 55, 100 }, vehicle = { 80, 130 }, victims = 2 },
          lightning = {
            type = "spit", damage = { 40, 75 }, vehicle = { 50, 90 }, far = 300, quick = 2600, splash = 30, size = 7, warn = 0.5, color = "8fd8ff", mark = false,
            verb = "roar", use = { every = 6, range = { 60, 280 } },
          },
        }, 1000, { 60, 100 }),
      },
    },
    maleceptor = {
      weapon = "psychic_scream",
      trait = { id = "maleceptor", text = "A synapse creature with a reach of 300 pixels. It drains the health and then the morale of anyone near it." }, skills = {},
      creature = {
        body = { speed = 48 }, brain = but(SHOOTS, { range = 130, nerve = 100, focus = 6, pack = 0, space = 60 }),
        moves = {
          strike = { damage = { 40, 70 }, vehicle = { 40, 80 } },
          psychic_energy = {
            type = "spit", damage = { 50, 90 }, vehicle = { 90, 150 }, far = 300, quick = 900, splash = 45, size = 12, warn = 0.8, color = "9f7bff", mark = true,
            verb = "roar", use = { every = 7, range = { 0, 280 } },
          },
        },
      },
    },
    tyrannofex = {
      weapon = "rupture_cannon",
      creature = {
        body = { speed = 34 }, brain = but(SHOOTS, { range = 520, sight = 1000, nerve = 100, focus = 10, pack = 0, space = 60, prey = { vehicle = 4 } }),
        weapons = { { gun = "wh_rupture_cannon", socket = "gun", every = 2.5, range = 600, rounds = 2, reload = 10 } },
        moves = { strike = { damage = { 40, 80 }, vehicle = { 40, 80 } } },
      },
    },
    norn_emissary = {
      weapon = "rending_claws",
      skills = {
        { id = "one_enemy", name = "One enemy", text = "It goes after one enemy until he's dead, and is far stronger while it does." },
        { id = "one_place", name = "One place", text = "It goes to one place and holds it, and is far stronger for as long as it stays there." },
      },
      creature = {
        body = { speed = 76, r = 20, reach = 22, houses = "smash", trees = "push" },
        brain = { aggression = 1, focus = 10, nerve = 100, pack = 0, space = 60 },
        moves = {
          strike = { damage = { 60, 110 }, vehicle = { 100, 170 }, victims = 3 }, gesture = GESTURE,
          seize = { type = "seize", damage = { 25, 45 }, hold = 4, use = ASKED },
          hold_place = { type = "brace", warn = 0.5, hold = 600, armour = 0, mark = false, use = ASKED },
          tendrils = { type = "sweep", damage = { 25, 45 }, reach = 60, push = 50, down = 1.5, use = { every = 9, foes = 2, range = { 0, 60 } } },
        },
      },
    },
  },
  roles = {
    line = "termagant", leader = "warrior_ranged", heavy = "biovore", at = "zoanthrope", scout = "lictor", elite = "genestealer",
    support = "venomthrope",
  },
  cards = {},
  heavies = {},
  -- What Last Redoubt asks of an army: what the waves survived are worth to it, what it builds (kind: lua/modes/last_redoubt.lua),
  -- who leads a wave against you, the weakest first, and the people that an offer of the dispatch may be about.
  redoubt = {
    why = "You are keeping the enemy busy while the rest of the swarm grows.",
    score = { each = 4, text = "The rest of the swarm has grown by %d percent.", none = "The rest of the swarm hasn't grown yet." },
    builds = {
      { id = "bone_wall", kind = "wall", name = "Wall", price = 1, text = "A wall of bone and hide. Creatures behind it are hard to hit, and the enemy has to walk round it or break it." },
      { id = "spore_chimney", kind = "chimney", name = "Spore chimney", price = 2, text = "It blows out spores that hide your creatures within 240 pixels. Enemies who breathe them in lose health." },
      { id = "spawning_pool", kind = "pool", name = "Spawning pool", price = 4, text = "Three Termagants climb out of it every 40 seconds, as long as there is room on the field.", brings = "termagant" },
    },
    leaders = { "warrior_melee", "winged_prime", "tyranid_prime", "broodlord", "hive_tyrant" },
    people = { small = "termagant", early = "genestealer", old = "screamer_killer" },
  },
  doctrine = { moves = "feelers", reserve = 0.35, flank = 1, breaks = 0.3, odds = 0.9, hunts = 0.3 },
  -- What each hive fleet does on the field, for lua/swarm_fleets.lua. What it does to a force is under `muster`.
  --   charge   times what a blow does in a charge or a leap. eager: how far off a brood has to see somebody to charge him, asked or not
  --   waves    the second half of the force comes from another side, so many seconds later
  --   reach    times how far a node is heard. dazed: seconds more that a brood stands dazed when its node dies
  --   adapted  times what the army it faces does to it, and any other one
  --   below    the share of the force that comes up out of the ground
  --   guards   times what a monster takes while it guards a spot
  origins = {
    behemoth = { charge = 2, eager = 600 },
    kraken = { waves = 40 },
    leviathan = { reach = 4 / 3, dazed = 2 },
    gorgon = { adapted = { 0.8, 1.2 } },
    jormungandr = { below = 1 / 3 },
    tiamet = { guards = 0.35 },
  },
  -- What a hive fleet or a commander does differently, over the doctrine. lua/director.lua says what each key does.
  leanings = {
    behemoth = { odds = 0.6, hunts = 0.6 },
    the_caller = { reserve = 0.3 },
    old_red = { moves = "mass", flank = 0, breaks = 0, odds = 0, hunts = 0.8 },
    the_patient_one = { waits = 1e9, flank = 0 },          -- it never attacks first. W.side(side).hungry: now it has to
    the_choir = { flank = 0, behind = true },
    the_undertow = { flank = 0 },
  },
  -- The enemy commanders on the field: which creature, how many of them, and times its health. own: it goes its own way, and
  -- the machine leaves its group alone. What sets each apart is in lua/swarm_fleets.lua.
  commanders = {
    the_caller = { unit = "lictor", health = 1.5 },
    old_red = { unit = "carnifex", health = 1.6, own = true },
    the_patient_one = { unit = "hive_tyrant", health = 1.3 },
    subject_eleven = { unit = "tyranid_prime", health = 1.6 },
    the_choir = { unit = "neurotyrant", n = 4 },
    bride_of_cinders = { unit = "pyrovore", n = 3, health = 2, own = true },
    the_undertow = { unit = "trygon", health = 1.3 },
    the_long_shadow = { unit = "norn_emissary", health = 1.2, own = true },
  },

  -- The characters of the stories. factions/guard.lua says what stands here.
  characters = {
    caller = { unit = "lictor", trait = "Invisible while it stands still." },
    shepherd = { unit = "warrior_ranged", trait = "A synapse creature with a reach of 400 pixels. Broods that leave it turn feral after ten seconds, not after three." },
  },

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
  names = {},
  hub = { people = "Brood chambers", kit = "Adaptation pool", wall = "Genetic memory", door = "The nest", map = { id = "hub_tyranids", name = "Your Nest" } },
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
