-- Orks. _template.lua explains every field.
local big = { hit_chance = 1.2, radius = 7, click = 36, ring = 1.3 }
local small = { hit_chance = 0.85 }
local BOSSES = { "nob", "meganob", "bannernob", "warboss", "beastboss" }
return {
  id = "orks",
  name = "Orks",
  theme = { look = "plates" },
  plays = {
    "You command mobs of up to thirty Orks. The bigger a mob is, the braver it gets.",
    "Orks with nothing to do get restless, which is called the itch. Then they fight each other, or charge without being told.",
    "When enough of them are fighting they start a Waaagh!, and nothing can pin them while it lasts.",
  },
  difficulty = 2,
  control = "mob",
  purse = { name = "teef", start = 3, most = 10 },
  finds = { guns = { "big_shoota", "rokkit_launcha", "burna", "kustom_mega_slugga" }, heavy = "deffgun" },     -- the better guns in a crate, and one that is worth a fight
  tanks = { "battlewagon", "trukk" },                -- what others borrow, loot or find finished
  flamers = "burna_boy",
  scale = 1.15,                     -- how large its units are drawn, unless one says otherwise
  units = {
    slugga_boy = { grows = { kills = 3, hp = 25, scale = 1.3 } },
    gretchin = { scale = 0.75, body = small },
    snotlings = { scale = 0.55, body = { hit_chance = 0.7 } },
    squig_herd = { scale = 1, beast = "squig/herd" },            -- beast: the creature it is, beside Modular Creatures. mount: the one under him
    nob = { scale = 1.5, body = big, knows_all = true },
    bannernob = { scale = 1.5, body = big, knows_all = true },
    big_mek = { scale = 1.5, body = big, knows_all = true },
    meganob = { scale = 1.6, body = big, knows_all = true },
    runtherd = { knows_all = true },
    beastboss = { scale = 1.7, body = big, knows_all = true, mount = "squighog/beastboss" },
    squighog_boy = { look = "beast_snagga", scale = 1.3, body = big, mount = "squighog" },
    warboss = { scale = 1.7, body = big, knows_all = true },
  },
  roles = {
    line = "slugga_boy", leader = "nob", heavy = "loota", at = "tankbusta", scout = "kommando", elite = "meganob",
    support = "painboy", crew = "spanner",
  },
  cards = {},
  quick_vehicles = { evil_sunz = 1.2 },       -- by origin, times the usual pace
  quick_guns = { bad_moons = 1.5 },           -- and how fast its guns work
  heavies = {
    trukk = {
      scale = 0.85, unruly = 0.35, deck = { cols = 2, wide = 34, from = -22, gap = 17 },
      guns = { { weapon = "big_shoota", turret = "Turret", at = { 0, -3 }, muzzle = { 0, 78 } } },
    },
    deff_dread = {
      scale = 1.05, walks = true, charges = true,
      guns = {
        { weapon = "power_klaw", arc = 110 }, { weapon = "power_klaw", arc = 110 },
        { weapon = "big_shoota", turret = "Turret", at = { 15, -4 }, muzzles = { { -11, 79 }, { 11, 79 } }, arc = 70 },
      },
    },
    battlewagon = {
      scale = 0.98, crushes = true, deck = { cols = 3, wide = 32, from = -52, gap = 15 },
      guns = { { weapon = "kannon", turret = "Turret", at = { 0, -10 }, muzzle = { 0, 85 }, turns = 50 } },
    },
    warbiker = {
      scale = 0.5, r = 26, unruly = 0.3, wobbles = true, dodge = 0.4, fragile = true,
      guns = { { weapon = "dakkagun", at = { 0, -2 }, muzzles = { { -9, 57 }, { 9, 57 } }, turret = "Turret", arc = 30 } },
    },
    killa_kan = {
      scale = 0.8, walks = true, panics = true, choice = "grotzooka",
      choices = {
        grotzooka = { { weapon = "grotzooka", turret = "Turret", at = { 29, -4 }, muzzle = { 0, 78 }, arc = 70 } },
        saw = { { weapon = "saw", arc = 90, turret = "Turret_saw", at = { 29, -4 } } },
      },
    },
    boom_buggy = { scale = 0.65, unruly = 0.15, guns = { { weapon = "rokkit_launcha", turret = "Turret", at = { 0, -9 }, muzzles = { { -12, 93 }, { 12, 93 } }, turns = 160 } } },
    deffkopta = {
      scale = 0.75, flies = true, rotor = true, bomb = true, fragile = true,
      guns = { { weapon = "rokkit_launcha", at = { 0, 0 }, muzzles = { { -20, 40 }, { 20, 40 } }, arc = 60 } },
    },
    mek_gun = {
      scale = 0.75, fragile = true, choice = "zzap_gun", crew = { unit = "gretchin", n = 4, { -58, -18 }, { 58, -18 }, { -36, -62 }, { 36, -62 } },
      choices = {
        zzap_gun = { { weapon = "zzap_gun", turret = "Turret", at = { 0, -9 }, muzzle = { 0, 84 }, arc = 60, still = true } },
        bubblechukka = { { weapon = "bubblechukka", turret = "Turret_bubble_chukka", at = { 0, -9 }, muzzle = { 0, 84 }, arc = 60, still = true } },
        kannon = { { weapon = "kannon", turret = "Turret_kannon", at = { 0, -9 }, muzzle = { 0, 85 }, arc = 60, still = true } },
      },
    },
    looted_wagon = {
      scale = 0.85, unruly = 0.15, choice = "kannon", from = { guard = "battle_cannon" },
      choices = {
        battle_cannon = { { weapon = "battle_cannon", turret = "Turret", at = { 0, -9 }, muzzle = { 0, 84 }, turns = 50 } },
        kannon = { { weapon = "kannon", turret = "Turret_kannon", at = { 0, -9 }, muzzle = { 0, 85 }, turns = 50 } },
      },
    },
    kill_rig = {
      scale = 1.02,
      guns = {
        { weapon = "wurrtower", turret = "Turret", at = { 0, -9 }, muzzle = { 0, 84 } }, { weapon = "squig_jaws", arc = 60 }, { weapon = "saw", arc = 170 },
      },
    },
    squighog_boy = {
      scale = 0.75, r = 24, pace = "very fast", mount = true, fights_on = true, charges = true, guns = { { weapon = "squig_jaws", arc = 80 } },
    },
  },
  -- What Last Redoubt asks of an army: what the waves survived are worth to it, what it builds (kind: lua/modes/last_redoubt.lua),
  -- who leads a wave against you, the weakest first, and the people that an offer of the dispatch may be about.
  redoubt = {
    why = "You are holding the post for the fight. Everybody who hears it wants to come and join in.",
    score = { each = 5, text = "The fight can be heard %d kilometres away.", none = "Nobody has heard about the fight yet." },
    builds = {
      { id = "scrap_wall", kind = "wall", name = "Scrap wall", price = 1, text = "A wall of old metal plates. Orks behind it are hard to hit, and the enemy has to walk round it or break it." },
      { id = "watchtower", kind = "tower", name = "Watchtower", price = 3, text = "A Grot sits at the top and points at every enemy within 900 pixels, and he shoots at those who come close." },
      { id = "bonfire", kind = "fire", name = "Bonfire", price = 2, text = "Orks within 260 pixels get two points of health back every second while nobody is shooting at them." },
    },
    leaders = { "nob", "meganob", "big_mek", "beastboss", "warboss" },
    people = { medic = "painboy", crafter = "mek", bigger = "warboss", small = "gretchin" },
  },
  doctrine = { moves = "mass", reserve = 0.3, flank = 0.25, breaks = 0.4, odds = 0.6, hunts = 0.5 },
  -- What a klan or a commander does differently, over the doctrine. lua/director.lua says what each key does.
  leanings = {
    evil_sunz = { flank = 0.4 },
    blood_axes = { reserve = 0.2, breaks = 0.4, odds = 0.9 },
    skarfang = { flank = 0, odds = 0.3, hunts = 0.8 },
    kaptin_gitbeard = { flank = 0.5 },
    boss_zoggit_redwheel = { flank = 0.6, hunts = 0.8, odds = 0.4 },
    mek_boss_fizzgob = { waits = 420 },          -- until his gun is ready
    old_snagrot = { waits = 1e9, flank = 0 },                    -- until he gets bored: lua/ork_bosses.lua
    da_kernel = { waits = 81, sharp = true, reserve = 0.3, flank = 0.4 },  -- at his third whistle: lua/ork_bosses.lua
    nab_the_lender = { salvage = true },
    two_ead_grok = { splits = true, odds = 0.3 },
  },
  -- The enemy commanders on the field, for lua/ork_bosses.lua: what he is, his health, how large he is drawn, and what he drives.
  commanders = {
    skarfang = { unit = "warboss", health = 420, scale = 1.9 },
    kaptin_gitbeard = { unit = "warboss", health = 320 },
    boss_zoggit_redwheel = { unit = "nob", health = 280, rides = "trukk" },
    mek_boss_fizzgob = { unit = "big_mek", health = 300 },
    old_snagrot = { unit = "beastboss", health = 400 },
    da_kernel = { unit = "nob", health = 300 },
    nab_the_lender = { unit = "nob", health = 300 },
    two_ead_grok = { unit = "warboss", health = 300 },
  },

  -- The characters of the stories. factions/guard.lua says what stands here.
  characters = {
    gutzag = { unit = "warboss", trait = "Can lead 35 Orks, and only a Nob or another boss dares to go after his job." },
    skabnik = { unit = "mek", trait = "Knows ten seconds ahead when enemy reinforcements arrive." },
    snikk = { unit = "painboy", trait = "Half of the Orks who go down near him get back up by themselves." },
    fingers = { unit = "gretchin", trait = "Runs away when he gets hurt, and is back after the battle." },
  },

  -- What a force can be made of, for lua/muster.lua.
  muster = {
    groups = {
      mob = {
        units = { "slugga_boy", "shoota_boy", "eavy_boy" }, size = { 5, 30 }, leaders = { "nob", "meganob", "warboss" },
        with = { "rokkit_boy", "big_shoota_boy", "eavy_boy", "painboy", "bannernob" }, most_with = 3, one_for = 10,
      },
      snaggas = {
        units = { "beast_snagga" }, size = { 5, 20 }, leaders = { "nob", "beastboss" },
        with = { "rokkit_boy", "big_shoota_boy", "painboy" }, most_with = 2, one_for = 10,
      },
      squighogs = { units = { "squighog_boy" }, size = { 3, 9 }, leaders = { "beastboss" } },
      grots = {
        units = { "gretchin", "squig_herd", "snotlings" }, size = { 5, 30 }, leaders = { "runtherd" }, leader = "should",
        without = "%s has no Runtherd, so nobody keeps it in line.",
      },
      nobz = { units = { "nob" }, size = { 1, 10 }, leaders = { "bannernob", "warboss" } },
      meganobz = { units = { "meganob" }, size = { 1, 6 }, leaders = { "big_mek", "warboss" } },
      stormboyz = { units = { "stormboy" }, size = { 5, 15 }, step = 5, leaders = { "nob" } },
      kommandos = { units = { "kommando" }, size = { 3, 10 }, leaders = { "nob" } },
      small = {
        units = { "loota", "tankbusta", "flash_git", "burna_boy", "breacha_boy", "snipa_boy" }, size = { 1, 8 },
        leaders = { "mek", "nob" },
      },
      bikes = { units = { "warbiker" }, size = { 3, 9 }, step = 3 },
      kans = { units = { "killa_kan" }, size = { 1, 6 } },
      wagons = {
        units = { "trukk", "battlewagon", "looted_wagon", "deff_dread" }, size = { 1, 1 }, with = { "spanner" }, most_with = 1,
      },
    },
    units = {
      warboss = { unique = true, costs_as = "nob" },
      beastboss = { unique = true },
      big_shoota_boy = { alone = false },
      rokkit_boy = { alone = false },
      spanner = { alone = false },
      boom_buggy = { hurts_armour = true },
      deffkopta = { hurts_armour = true },
      deff_dread = { hurts_armour = true },
      mek_gun = { hurts_armour = "Zzap gun" },
      kill_rig = { from = 600 },
    },
    vehicles = { { 200, 2 }, { 300, 3 }, { 400, 5 }, { 600, 8 }, { 900, 9 }, { 1200, 10 } },
    answers = { { with = "rokkit_boy" }, { units = { "tankbusta" }, n = { 2, 5 } } },
    motor_pool = { "trukk", "deff_dread", "battlewagon" },
    origins = {
      goffs = {
        leads = 5, size = { slugga_boy = { 5, 35 }, shoota_boy = { 5, 35 }, eavy_boy = { 5, 35 } },
        instead = { shoota_boy = "slugga_boy" },
      },
      bad_moons = { all = 1.25 },
      snakebites = {
        times = { squig_herd = 0.5, gretchin = 0.5 }, size = { beast_snagga = { 5, 30 } }, vehicles = { "kill_rig", "trukk" },
        why = "Snakebites don't trust engines. The only vehicles they use are Kill Rigs and Trukks.",
      },
      freebooterz = { hire = { never = { "tyranids" } } },
    },
    templates = {
      first = {
        { units = { "slugga_boy" }, always = true, n = { 10, 15 }, leaders = { "nob" } },
        { units = { "shoota_boy" }, groups = 1, n = { 10, 15 }, leaders = { "nob" } },
        { units = { "tankbusta" }, groups = 1, n = { 2, 4 } },
        { units = { "deff_dread" }, or_else = { "trukk" }, groups = 1 },
        { units = { "gretchin" }, groups = 1, n = { 10, 15 } },
        { units = { "painboy" }, groups = 1 },
        { units = { "slugga_boy", "shoota_boy" }, n = { 10, 15 }, leaders = { "nob" }, weight = 1 },
        { units = { "trukk" }, weight = 1, most = 1 },
      },
      boyz = {
        {
          units = { "slugga_boy", "slugga_boy", "shoota_boy" }, always = true, groups = 3, n = { 10, 20 }, leaders = { "nob" },
          with = { "rokkit_boy", "big_shoota_boy" }, weight = 4,
        },
        { units = { "gretchin" }, groups = 1, n = { 10, 15 }, weight = 2 },
        { units = { "eavy_boy" }, or_else = { "slugga_boy" }, n = { 10, 15 }, leaders = { "nob" }, weight = 1 },
        { units = { "painboy" }, weight = 1, most = 1 },
      },
      speed_mob = {
        { units = { "warbiker" }, or_else = { "squighog_boy", "battlewagon" }, always = true, groups = 2, n = { 3, 9 }, weight = 3 },
        { units = { "trukk" }, always = true, groups = 2 },
        { units = { "slugga_boy", "shoota_boy" }, groups = 2, n = { 8, 9 }, leaders = { "nob" }, weight = 0.5 },
        { units = { "boom_buggy" }, or_else = { "trukk", "squighog_boy" }, groups = 2, weight = 2, n = { 3, 6 } },
        { units = { "deffkopta" }, or_else = { "battlewagon", "kill_rig", "trukk" }, weight = 1 },
        { units = { "battlewagon" }, or_else = { "kill_rig", "trukk" }, weight = 1 },
        { units = { "tankbusta" }, n = { 3, 5 }, weight = 1 },
        { units = { "nob" }, n = { 2, 10 }, weight = 0.5 },
      },
      dread_mob = {
        { units = { "mek" }, always = true },
        { units = { "deff_dread" }, or_else = { "kill_rig", "trukk" }, always = true, groups = 3, weight = 2 },
        { units = { "killa_kan" }, or_else = { "deff_dread", "beast_snagga" }, groups = 2, n = { 2, 4 }, weight = 2 },
        { units = { "big_mek", "mek" }, groups = 1 },
        { units = { "gretchin" }, groups = 1, n = { 10, 15 } },
        { units = { "slugga_boy", "shoota_boy" }, n = { 10, 15 }, leaders = { "nob" }, weight = 1 },
        { units = { "loota", "tankbusta" }, n = { 2, 5 }, weight = 1 },
      },
      beast_hunt = {
        { units = { "beast_snagga" }, always = true, n = { 7, 20 }, leaders = { "beastboss" } },
        { units = { "squig_herd" }, or_else = { "gretchin" }, n = { 7, 15 }, groups = 2, weight = 1 },
        { units = { "beast_snagga" }, groups = 1, n = { 8, 15 }, leaders = { "nob" }, with = { "rokkit_boy" }, weight = 2 },
        { units = { "squighog_boy" }, or_else = { "beast_snagga" }, groups = 1, n = { 3, 6 }, weight = 1 },
        { units = { "kill_rig" }, or_else = { "trukk" }, weight = 1 },
      },
      sneaky_gits = {
        { units = { "kommando" }, always = true, groups = 2, n = { 3, 8 }, weight = 2 },
        { units = { "stormboy" }, groups = 1, n = { 5, 10 }, weight = 2 },
        { units = { "snipa_boy" }, or_else = { "kommando" }, groups = 1, n = { 2, 5 }, weight = 1 },
        { units = { "tankbusta" }, groups = 1, n = { 2, 4 } },
        { units = { "nob" }, groups = 1, n = { 1, 1 } },
      },
      bosspole = {
        { units = { "nob" }, always = true, groups = 2, n = { 2, 8 }, weight = 2 },
        { units = { "meganob" }, always = true, groups = 2, n = { 1, 5 }, weight = 2 },
        { units = { "bannernob" }, or_else = { "nob" }, groups = 1, n = { 1, 1 } },
        { units = { "slugga_boy" }, n = { 10, 15 }, leaders = { "nob" }, groups = 1 },
        { units = { "big_mek", "painboy" }, weight = 1, most = 2 },
        { units = { "trukk", "battlewagon" }, or_else = { "trukk" }, weight = 1 },
      },
    },
  },
  -- What they shout, over their heads. One of each line is picked.
  says = {
    titles = { "da Loud", "da Big", "Skullkrumpa", "Ironjaw", "da Mean", "Bonebreaka", "da Green", "Rustgob", "da Tall", "Facepuncha", "da Lucky", "Threeteef" },
    bored = { "Bored!", "When's da fight?", "Dis is borin'!", "Oi! Do sumfin'!" },
    shove = { "Wot you lookin' at?", "Say dat again!", "Oi! Dat's my foot!" },
    won_scrap = { "Still got it!", "Any uvver takers?", "Dat woz fun!" },
    challenge = { "You ain't fit to be boss!", "Dat's my job now!", "I'm bigga dan you!" },
    won = { "I'M DA BOSS NOW!", "Who's da biggest? ME!", "Anyone else?" },
    still_boss = { "I'm STILL da boss!", "Told ya!" },
    heir = { "I'm da boss now!", "Right! You lot follow me!", "No, I'M da boss!" },
    joined = { "You lot are wiv me now!" },
    warboss = { "I'M DA WARBOSS!" },
    off = { "Dey're ova dere! GET 'EM!", "Can't wait no more!", "CHAAARGE!" },
    stage1 = { "Warmin' up, ladz!" }, stage2 = { "Louder!" }, stage3 = { "WAAA..." },
    waaagh = { "WAAAGH!" },
    in_the_way = { "Get outta da way!", "Oi! I'm shootin' 'ere!", "Move or get shot!" },
    mine = { "Dat's mine!", "I saw it first!", "Gimme dat!" },
    got_it = { "Mine! All mine!", "Shiny!" },
    eek = { "Not me, boss!", "Eek!", "Not again!" },
    shield = { "Hold still, ya git!" }, throw = { "Off ya go!" }, eat = { "Needed salt." },
    dakka = { "MORE DAKKA!", "Can't stop! Won't stop!" },
    grown = { "I'm gettin' bigga!" }, brag = { "Didja see dat?", "Best shot 'ere!", "Dat's how it's done!" },
    shiny = { "Dat wagon's askin' for it..." }, brimming = { "Me 'ead's full!" }, pop = { "Uh oh." }, backfire = { "Wrong way!" },
    charge = { "GET STUCK IN!" }, oi = { "OI! GET BACK 'ERE!" }, krump = { "Behave!", "I said NO!" }, grots = { "Go on, ya runts!" },
    hit_by_mate = { "Oi! I'm on your side!", "Watch it!" }, bitten = { "OW! Bad squig!" }, whoosh = { "BURN!" }, knock = { "Knock knock!" }, dat_one = { "Dat one." },
    banner = { "LOOK AT DIS!" }, shokk = { "Hold still, dis might tickle!" }, fix = { "I'll make it go!" }, field_gone = { "Field's gone! Gimme a minute!" },
    ride = { "GET OVER 'ERE!" }, bellow = { "DAT ONE'S MINE! GET IT!" }, wreck = { "Ooh, shiny!" }, whistle = { "Second mob, left! LEFT!" },
    fetch = { "Fetch!", "Go get 'im!" }, bait = { "Over 'ere! No! Not at me!" }, astray = { "Wrong waaay!" }, bomb = { "Hold dis!" },
    show_off = { "WATCH DIS!" }, oops = { "Oops." }, healed = { "Dat's better!" }, up = { "I weren't dead!" },
    field = { "Get under it, ladz!" }, tinker = { "Now it's fasta!" }, jump = { "Hold on to yer teef!" },
  },
  names = {
    first = {
      "Badgit", "Bagrot", "Bludgit", "Bokka", "Bozgul", "Dakrat", "Dregga", "Drogbad", "Duffgob", "Fragnutz", "Gobrok", "Gorbash",
      "Grimgut", "Grotsmasha", "Grubnik", "Gutrippa", "Krumpa", "Lugnutz", "Mogrot", "Mukgob", "Muzgash", "Nabgit", "Nazbod", "Ogbad",
      "Ragbog", "Ratgob", "Rukkit", "Skabgut", "Skragbad", "Slagtoof", "Snikgob", "Snotgrub", "Thragg", "Uggrim",
      "Urgok", "Wazbog", "Wurznag", "Yugrub", "Zagboss", "Zogwort",
    },
    last = {},
  },
  hub = { people = "The mob", kit = "Mek's shop", wall = "Trophy rack", door = "The camp", map = { id = "hub_orks", name = "Your Camp" } },
  campaign = {
    story = "da_big_door", story_name = "Da Big Door", called = "the Orks", currency = "Loot", hub = "vesper_ix", mobs = true, captives = true, challenge = 0.04,
    force = { { "slugga_boy", 20 }, { "shoota_boy", 10 }, { "nob", 2, rank = 2 }, { "gretchin", 8 }, { "painboy", 1 }, { "mek", 1 }, { "stormboy", 3 }, { "tankbusta", 1 } },
    basic = { { "slugga_boy", 10 }, { "gretchin", 10 } },
    units = { tank = "looted_wagon", wreck = "trukk", machine = "deff_dread", monster = "deff_dread" },
    gets = { tank = "looted_wagon", engineer = "mek", mob = { "slugga_boy", 12 }, small = "gretchin", favour = "lobba" },
    recruits = 9,
    money = { start = 80, turn = 10, win = 28, loss = 12, body = 1.2 },
    prices = { body = 0.5, vehicle = 1, heal = 5, improvement = 160, fortify = 20, swap = 12 },
    wants = { loot = 3, parts = 2.5, fuel = 2, guns = 2, camp = 2, dock = 1.5, fort = 1, open = 1 },
    holds = {
      "customs_row", "berth_nineteen", "quarry_nine", "the_lift", "the_cage_line", "block_omega", "wardens_keep", "the_causeway", "flare_field", "gants_chair",
      "the_ash_villages", "the_gardens", "da_gate", "mek_row", "da_ring", "da_track", "squig_town", "da_pile", "the_green_third", "the_seam", "the_tracks", "glass_flats", "line_forty", "the_lead",
    },
    -- Prisoners go to the cells, and from act three straight to the scrap moon, where only somebody of the story can be freed.
    captures = { at = "the_cage_line", share = 1, late = { act = 3, place = "da_big_scrap", sites = { "mek_row", "da_gate" }, text = "was taken to Da Big Scrap to work" } },
    needs = { "loot", "parts", "camp" },
    totals = {
      { id = "mobs", name = "Mobs", start = 1, high = 30, text = "How many mobs follow you.", last = "Mobs that arrive one after another: {n}." },
      { id = "bitz", name = "Bitz", story = true, high = 5, text = "Parts for the machine your Meks are building." },
      { id = "noise", name = "Noise", high = 20, text = "Every good fight fills it, and a turn without one drains it.", last = "You've been so loud that everybody is excited before the battle starts." },
      { id = "respect", name = "Respect", story = true, start = 2, high = 6, text = "What the other bosses think of you." },
    },
    adds = {
      battle = { totals = { noise = 1 } }, rest = { totals = { noise = -3 } }, proppa_scrap = { win = { totals = { noise = 2 } }, loss = { totals = { noise = 1 } } },
      krump_da_boss = { win = { totals = { noise = 1 } } }, drop_assault = { win = { totals = { noise = 1 } } },
    },
    joins = {
      { units = { "big_shoota_boy", "rokkit_boy", "eavy_boy" }, needs = { total = { mobs = 3 } } },
      { units = { "bannernob" }, needs = { wins = 5 } },
      { units = { "squig_herd", "snotlings", "squighog_boy", "beastboss", "kill_rig" }, needs = { site = "squig_town" } },
      { units = { "spanner", "big_mek", "killa_kan", "mek_gun" }, needs = { site = "mek_row" } },
      { units = { "warbiker", "boom_buggy", "deffkopta" }, needs = { site = "da_track" } },
      { units = { "snipa_boy" }, needs = { flag = "kernel_friend" } },
      { units = { "burna_boy" }, needs = { place = "gants_furnace" } },
      { units = { "breacha_boy" }, needs = { site = "quarry_nine" } },
      { units = { "looted_wagon" }, needs = { count = { vehicles_killed = 1 } } },
    },
    kit = {
      bigger_choppa = { price = 15 }, lucky_blue_paint = { price = 8, once = true }, attack_squig = { price = 20, only = BOSSES, needs = { site = "squig_town" }, upkeep = 2 }, mega_boots = { price = 15 },
      eavy_plates = { price = 18, needs = { count = { vehicles_killed = 1 } } }, kustom_job = { cars = true, price = 22, needs = { site = "mek_row" } }, da_biggest_hat = { price = 5, only = BOSSES, needs = { count = { heroes_killed = 1 } } },
      grot_with_a_tray = { price = 10, only = BOSSES, needs = { have = "gretchin" } }, red_wheels = { cars = "only", price = 25, needs = { site = "da_track" } }, big_horn = { price = 15, only = BOSSES }, gob_ring = { price = 10, only = { "runtherd" } }, somebodys_teef = {},
    },
    improvements = {
      more_beds = "A bigger tent for da Dok", better_training = "A fighting pit", bigger_workshop = "A bigger Mek's shop", listening_post = "A Grot up a pole", more_storage = "A bigger heap",
      somewhere_to_unwind = "A bigger fire", second_landing_craft_or_ramp = "A second ramp", bigger_memorial = "A taller trophy rack",
    },
    errands = {
      {
        id = "mek_with_a_plan", where = "parts", type = "retrieve", why = "A Mek you've never seen before needs a part from {site}. He won't say what for, and he has drawn it on his hand.", gain = "He pays in teef, and some of them are his own.",
        again = "The Mek is back, without his eyebrows. The next part is at {site}.", more = "You get the first thing he has built that didn't explode.",
        pays = { money = 16 }, extra = { stock = { "wreck" } },
      },
      {
        id = "runtherd", where = "below", type = "hunt", why = "A Runtherd has lost forty Grots down a hole at {site}. Something down there is eating them, and that's his job.", gain = "He lets you keep some of the Grots.",
        again = "The Runtherd has lost the Grots again, at {site} this time.", more = "He gives you more Grots, and a squig that doesn't like him.",
        pays = { join = { { "gretchin", 6 } }, money = 6 }, extra = { join = { { "gretchin", 8 } } },
      },
      {
        id = "gambler", where = "loot", type = "scavenge", why = "Somebody has bet his whole mob's teef that you can't get five crates out of {site} while {enemy} are watching.", gain = "Half of the teef are yours if he wins his bet.",
        again = "He has bet again, twice as much, and on {site}.", more = "He has learned nothing, and you get twice as much.",
        pays = { money = 20 }, extra = { recruits = 4 },
      },
      {
        id = "dok", where = "medicine", type = "rescue", why = "A Painboy's best patient was carried off to {site} by {enemy}, with his newest arm.", gain = "The Dok looks after your wounded, and he can hardly wait.",
        again = "The same patient has been carried off again, to {site}. The Dok thinks it's the arm.", more = "The patient comes with you. He says it's safer.",
        pays = { heal = 1, money = 8 }, extra = { join = { { "elite", 1 } } },
      },
      {
        id = "freeboota", where = "dock", type = "sabotage", why = "A pirate wants the guns at {site} to be looking the other way when he lands. {enemy} have got other plans.", gain = "He pays with a share of what he brings out.",
        again = "The pirate wants to land at {site} next, and this time he brings a bigger ship.", more = "A bigger ship means a bigger share.",
        pays = { money = 18 }, extra = { kit = true },
      },
    },
  },
}
