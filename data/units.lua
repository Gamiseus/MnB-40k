-- The units of all three armies, by id. nr is the design's order, here and in every other file. Generated: don't edit it by hand.
return {
  cadian = {
    id = "cadian", nr = 1, army = "guard", name = "Cadian Shock Trooper", cost = 10, hp = 100, cbt = 31, speed = 85,
    morale = 40, armour = 0, weapon = "lasgun",
    text = "Positions he helped to capture take twice as long for the enemy to retake. Skills: Frag Grenade for infantry, Krak Grenade for vehicles and walls, and Hold Fast, which means he can't be pinned for 15 seconds.",
    trait = {
      id = "shock_troops", name = "Shock Troops",
      text = "Positions he helped to capture take twice as long for the enemy to retake.",
    },
    skills = {
      { id = "frag_grenade", name = "Frag Grenade", text = "The two closest soldiers throw at the same spot." },
      {
        id = "krak_grenade", name = "Krak Grenade",
        text = "The two closest soldiers throw at the same vehicle or wall.",
      },
      { id = "hold_fast", name = "Hold Fast", text = "Nobody who knows it can be pinned for 15 seconds." },
    },
  },
  krieg = {
    id = "krieg", nr = 2, army = "guard", name = "Krieg Guardsman", cost = 11, hp = 100, cbt = 30, speed = 82,
    morale = 60, armour = 0, weapon = "lasgun", also = { "bayonet" },
    text = "Gets 5 skill for each soldier his section loses, up to 15. Skills: Smoke Grenade, Dig, which makes a small trench where he's standing, and Not One Step, which lasts ten seconds. If he takes a fatal hit in that time, he keeps fighting until the ten seconds are over.",
    trait = {
      id = "grim_demeanour", name = "Grim Demeanour",
      text = "Gets 5 skill for each soldier his section loses, up to 15.",
    },
    skills = {
      { id = "smoke_grenade", name = "Smoke Grenade", text = "One soldier throws it." },
      {
        id = "dig", name = "Dig",
        text = "Everyone digs in where he's standing, so a section in a line ends up in a trench.",
      },
      {
        id = "not_one_step", name = "Not One Step",
        text = "For ten seconds, a soldier who takes a fatal hit keeps fighting until the time is up.",
      },
    },
  },
  catachan = {
    id = "catachan", nr = 3, army = "guard", name = "Catachan Fighter", cost = 12, hp = 105, cbt = 30, speed = 95,
    morale = 45, armour = 0, weapon = "lascarbine", also = { "knife" },
    text = "Can't be seen among trees and ruins until he attacks, and isn't slowed down by them. Skills: Knife Charge, Booby Trap, and Ambush, which doubles the damage of his first shot from hiding.",
    trait = {
      id = "jungle_fighter", name = "Jungle Fighter",
      text = "Can't be seen among trees and ruins until he attacks, and isn't slowed down by them.",
    },
    skills = {
      { id = "knife_charge", name = "Knife Charge", text = "Everyone charges at once." },
      { id = "booby_trap", name = "Booby Trap", text = "One soldier sets a trap." },
      {
        id = "ambush", name = "Ambush",
        text = "The section holds its fire, and everyone's first shot from hiding does double damage.",
      },
    },
  },
  sergeant = {
    id = "sergeant", nr = 4, army = "guard", name = "Sergeant", cost = 15, hp = 110, cbt = 36, speed = 87, morale = 60,
    armour = 0, weapon = "laspistol", also = { "chainsword" },
    text = "Soldiers within 180 pixels of him are 20% more likely to resist being pinned. Skills: Rally, which gets pinned soldiers moving again, the Order Take Aim!, and Follow Me, where he charges and takes everyone near him along.",
    trait = {
      id = "steady", name = "Steady",
      text = "Soldiers within 180 pixels of him are 20% more likely to resist being pinned.",
    },
    skills = {
      { id = "rally", name = "Rally", text = "Gets pinned soldiers moving again." },
      {
        id = "take_aim", name = "Take Aim!",
        text = "Everyone in his section who's standing still is a quarter more accurate. You see them all raise their rifles at the same moment.",
      },
      { id = "follow_me", name = "Follow Me", text = "He charges and takes everyone near him along." },
    },
  },
  platoon_commander = {
    id = "platoon_commander", nr = 5, army = "guard", name = "Platoon Commander", cost = 23, hp = 110, cbt = 36,
    speed = 85, morale = 70, armour = 0, weapon = "bolt_pistol", also = { "power_sword" },
    text = "Pinned soldiers within reach of his Orders get moving again a little sooner. Skills: the Orders Move! Move! Move!, Take Cover! and First Rank, Fire!",
    trait = {
      id = "voice_of_command", name = "Voice of Command",
      text = "Pinned soldiers within reach of his Orders get moving again a little sooner.",
    },
    skills = {
      { id = "move_move_move", name = "Move! Move! Move!", text = "Everyone runs 35% faster and can't be pinned." },
      { id = "take_cover", name = "Take Cover!", text = "Everyone who's standing still takes 30% less damage." },
      {
        id = "first_rank", name = "First Rank, Fire! Second Rank, Fire!",
        text = "Everyone with a lasgun who has an enemy in sight and in range fires at the same moment, and again a second later.",
      },
    },
  },
  commissar = {
    id = "commissar", nr = 6, army = "guard", name = "Commissar", cost = 22, hp = 115, cbt = 40, speed = 88,
    morale = 90, armour = 0, weapon = "bolt_pistol",
    text = "When a soldier near him tries to run away, he shoots that soldier dead and everyone else stays. He does this once a minute at most. Skills: the Orders Fix Bayonets! and Duty and Honour!",
    trait = {
      id = "summary_execution", name = "Summary Execution",
      text = "When a soldier near him tries to run away, he shoots that soldier dead and everyone else stays. He does this once a minute at most.",
    },
    skills = {
      {
        id = "fix_bayonets", name = "Fix Bayonets!",
        text = "Everyone does half again as much damage in close combat, and charges the nearest enemy within 150 pixels.",
      },
      {
        id = "duty_and_honour", name = "Duty and Honour!",
        text = "Nobody runs away, and the enemy can't capture any ground these soldiers are standing on.",
      },
    },
  },
  vox_operator = {
    id = "vox_operator", nr = 7, army = "guard", name = "Vox Operator", cost = 14, hp = 100, cbt = 21, speed = 80,
    morale = 35, armour = 0, weapon = "lasgun",
    text = "While he's alive, Orders reach 500 pixels and support cards are ready again 20% sooner. Skills: a mortar strike with four shells, a smoke barrage, and Say Again, which makes one support card ready immediately.",
    trait = {
      id = "vox_net", name = "Vox-net",
      text = "While he's alive, Orders reach 500 pixels and support cards are ready again 20% sooner.",
    },
    skills = {
      { id = "mortar_mission", name = "Mortar mission", text = "A mortar strike with four shells." },
      { id = "smoke_mission", name = "Smoke mission", text = "A smoke barrage." },
      { id = "say_again", name = "Say Again", text = "Makes one support card ready immediately." },
    },
  },
  field_medic = {
    id = "field_medic", nr = 8, army = "guard", name = "Field Medic", cost = 14, hp = 100, cbt = 21, speed = 88,
    morale = 40, armour = 0, weapon = "laspistol",
    text = "Gets a downed soldier back up in four seconds. Skills: Patch Up, which heals someone, and Stimms, which lets someone ignore his wounds for 12 seconds.",
    trait = { id = "stretcher_drill", name = "Stretcher drill", text = "Gets a downed soldier back up in four seconds." },
    skills = {
      { id = "patch_up", name = "Patch Up", text = "Heals someone." },
      { id = "stimms", name = "Stimms", text = "Lets someone ignore his wounds for 12 seconds." },
    },
  },
  combat_engineer = {
    id = "combat_engineer", nr = 9, army = "guard", name = "Combat Engineer", cost = 15, hp = 105, cbt = 29, speed = 82,
    morale = 45, armour = 0, weapon = "shotgun",
    text = "Finds and removes mines. Skills: Sandbag Wall, which builds a low wall that three soldiers can shoot from behind, Melta Charge for walls and vehicles, and Minefield, which lays five mines in a row. Your own troops can see the mines and walk around them.",
    trait = { id = "combat_engineer", text = "Finds and removes mines." },
    skills = {
      {
        id = "sandbag_wall", name = "Sandbag Wall",
        text = "Builds a low wall that three soldiers can shoot from behind.",
      },
      { id = "melta_charge", name = "Melta Charge", text = "For walls and vehicles." },
      {
        id = "minefield", name = "Minefield",
        text = "Lays five mines in a row. Your own troops can see the mines and walk around them.",
      },
    },
  },
  ratling = {
    id = "ratling", nr = 10, army = "guard", name = "Ratling Sniper", cost = 17, hp = 65, cbt = 52, speed = 92,
    morale = 25, armour = 0, weapon = "long_las",
    text = "After shooting from cover he moves back 80 pixels and disappears from sight. Skills: Pick Your Target, which makes his next shot go for a leader, and Spotter's Mark, which marks an enemy so that artillery is more accurate against it.",
    trait = {
      id = "shoot_sharp_and_scarper", name = "Shoot Sharp and Scarper",
      text = "After shooting from cover he moves back 80 pixels and disappears from sight.",
    },
    skills = {
      { id = "pick_your_target", name = "Pick Your Target", text = "Makes his next shot go for a leader." },
      {
        id = "spotters_mark", name = "Spotter's Mark",
        text = "Marks an enemy so that artillery is more accurate against it.",
      },
    },
  },
  heavy_bolter = {
    id = "heavy_bolter", nr = 11, army = "guard", name = "Heavy Bolter Gunner", cost = 24, hp = 105, cbt = 31,
    speed = 72, morale = 40, armour = 0, weapon = "heavy_bolter",
    text = "His fire pins people, and he shoots best lying down. Skill: Long Burst, six seconds of continuous fire before he has to reload.",
    trait = { id = "heavy_bolter", text = "His fire pins people, and he shoots best lying down." },
    skills = { { id = "long_burst", name = "Long Burst", text = "Six seconds of continuous fire before he has to reload." } },
  },
  lascannon = {
    id = "lascannon", nr = 12, army = "guard", name = "Lascannon Gunner", cost = 27, hp = 105, cbt = 34, speed = 70,
    morale = 40, armour = 0, weapon = "lascannon",
    text = "Always aims at the most heavily armoured target he can see. Skill: Take Your Time. He aims for three seconds, and the shot is certain to hit and stops a vehicle's engine.",
    trait = { id = "lascannon", text = "Always aims at the most heavily armoured target he can see." },
    skills = {
      {
        id = "take_your_time", name = "Take Your Time",
        text = "He aims for three seconds, and the shot is certain to hit and stops a vehicle's engine.",
      },
    },
  },
  special_weapons = {
    id = "special_weapons", nr = 13, army = "guard", name = "Special Weapons Trooper", cost = 16, hp = 100, cbt = 33,
    speed = 84, morale = 40, armour = 0, weapon = "flamer", weapon_choice = { "flamer", "plasma_gun", "meltagun" },
    text = "Carries a flamer, a plasma gun or a melta gun, which you choose before the battle. Flamers drive people out of cover. Plasma guns can overheat and burn him. Melta guns only reach a short way. Skill: a more powerful shot, or a bigger burst of flame if he has the flamer.",
    trait = {
      id = "special_weapons",
      text = "Carries a flamer, a plasma gun or a melta gun, which you choose before the battle. Flamers drive people out of cover. Plasma guns can overheat and burn him. Melta guns only reach a short way.",
    },
    skills = {
      {
        id = "overcharge_or_fuel_burst", name = "Overcharge or fuel burst",
        text = "A more powerful shot, or a bigger burst of flame if he has the flamer.",
      },
    },
  },
  kasrkin = {
    id = "kasrkin", nr = 14, army = "guard", name = "Kasrkin", cost = 19, hp = 115, cbt = 44, speed = 88, morale = 60,
    armour = 1, weapon = "hot_shot_lasgun",
    text = "Orders last ten seconds longer on him. Skills: Krak Grenade, Breach, which lets him shoot while running, and Melta Mine, which he puts on the ground.",
    trait = { id = "warrior_elite", name = "Warrior Elite", text = "Orders last ten seconds longer on him." },
    skills = {
      {
        id = "krak_grenade", name = "Krak Grenade",
        text = "The two closest soldiers throw at the same vehicle or wall.",
      },
      { id = "breach", name = "Breach", text = "The section runs and shoots at the same time." },
      { id = "melta_mine", name = "Melta Mine", text = "One soldier places a mine." },
    },
  },
  ogryn = {
    id = "ogryn", nr = 15, army = "guard", name = "Ogryn", cost = 26, hp = 260, cbt = 24, speed = 84, morale = 55,
    armour = 1, weapon = "ripper_gun",
    text = "Can't be pinned, but he's big, so he gets hit more often. Skills: Charge, which knocks down anyone in the way, and Big Lad, where he shields the nearest officer by stepping in front of him.",
    trait = { id = "ogryn", text = "Can't be pinned, but he's big, so he gets hit more often." },
    skills = {
      { id = "charge", name = "Charge", text = "Knocks down anyone in the way." },
      { id = "big_lad", name = "Big Lad", text = "He shields the nearest officer by stepping in front of him." },
    },
  },
  bullgryn = {
    id = "bullgryn", nr = 16, army = "guard", name = "Bullgryn", cost = 31, hp = 290, cbt = 18, speed = 70, morale = 60,
    armour = 2, weapon = "grenadier_gauntlet", also = { "slab_shield" },
    text = "His shield stops six out of ten bullets from the front and covers anyone walking behind him. Skills: Plant the Shield, which sets it on the ground as cover, and Bash, which knocks an enemy down with it.",
    trait = {
      id = "shield", name = "Shield",
      text = "His shield stops six out of ten bullets from the front and covers anyone walking behind him.",
    },
    skills = {
      { id = "plant_the_shield", name = "Plant the Shield", text = "Sets it on the ground as cover." },
      { id = "bash", name = "Bash", text = "Knocks an enemy down with it." },
    },
  },
  enginseer = {
    id = "enginseer", nr = 17, army = "guard", name = "Tech-Priest Enginseer", cost = 19, hp = 140, cbt = 30,
    speed = 75, morale = 70, armour = 1, weapon = "laspistol", also = { "power_axe" },
    text = "Repairs vehicles near him. Skills: Omnissiah's Blessing, which protects a vehicle from the next hit, and one that gets a disabled vehicle running again.",
    trait = { id = "enginseer", text = "Repairs vehicles near him." },
    skills = {
      { id = "omnissiahs_blessing", name = "Omnissiah's Blessing", text = "Protects a vehicle from the next hit." },
      {
        id = "restart_a_disabled_one", name = "Restart a disabled one", text = "Gets a disabled vehicle running again.",
      },
    },
  },
  psyker = {
    id = "psyker", nr = 18, army = "guard", name = "Primaris Psyker", cost = 22, hp = 100, cbt = 38, speed = 82,
    morale = 50, armour = 0, weapon = "force_staff",
    text = "Each time he uses a power there's a 1 in 12 chance that it hurts him. Skills: Barrier, a dome that absorbs 60 damage, and Psychic Maelstrom, which hurts every enemy in one area.",
    trait = { id = "psyker", text = "Each time he uses a power there's a 1 in 12 chance that it hurts him." },
    skills = {
      { id = "barrier", name = "Barrier", text = "A dome that absorbs 60 damage." },
      { id = "psychic_maelstrom", name = "Psychic Maelstrom", text = "Hurts every enemy in one area." },
    },
  },
  slugga_boy = {
    id = "slugga_boy", nr = 19, army = "orks", name = "Slugga Boy", cost = 8, hp = 125, cbt = 15, speed = 90,
    morale = 35, armour = 0, weapon = "slugga", also = { "choppa" }, mob = true, leads = 8,
    text = "Charges the nearest enemy.", trait = { id = "slugga_boy", text = "Charges the nearest enemy." },
    skills = {},
  },
  shoota_boy = {
    id = "shoota_boy", nr = 20, army = "orks", name = "Shoota Boy", cost = 8, hp = 125, cbt = 18, speed = 85,
    morale = 32, armour = 0, weapon = "shoota", mob = true, leads = 8,
    text = "Shoots from the hip while he walks. He fires a lot and isn't a good shot.",
    trait = { id = "shoota_boy", text = "Shoots from the hip while he walks. He fires a lot and isn't a good shot." },
    skills = {},
  },
  gretchin = {
    id = "gretchin", nr = 21, army = "orks", name = "Gretchin", cost = 3, hp = 45, cbt = 25, speed = 98, morale = 12,
    armour = 0, weapon = "grot_blasta", mob = true, text = "Hides behind bigger Orks.",
    trait = { id = "gretchin", text = "Hides behind bigger Orks." }, skills = {},
  },
  beast_snagga = {
    id = "beast_snagga", nr = 22, army = "orks", name = "Beast Snagga Boy", cost = 13, hp = 150, cbt = 18, speed = 92,
    morale = 45, armour = 0, weapon = "slugga", also = { "choppa" }, mob = true, leads = 8,
    text = "Goes for vehicles and monsters first and does extra damage to them.",
    trait = { id = "beast_snagga", text = "Goes for vehicles and monsters first and does extra damage to them." },
    skills = {},
  },
  nob = {
    id = "nob", nr = 23, army = "orks", name = "Nob", cost = 19, hp = 200, cbt = 24, speed = 86, morale = 65,
    armour = 1, weapon = "big_choppa", leads = 15,
    text = "Can lead 15 Orks, and is the most likely one to go after the boss's job. Skills: Get Stuck In, which sends his mob somewhere at a run, Oi! Get Back 'Ere, which calls them back to him, and Krump, where he hits one of his own mob. Krump resets the itch and stops any takeover that's about to happen.",
    trait = { id = "nob", text = "Can lead 15 Orks, and is the most likely one to go after the boss's job." },
    skills = {
      { id = "get_stuck_in", name = "Get Stuck In", text = "Sends his mob somewhere at a run." },
      { id = "oi_get_back_ere", name = "Oi! Get Back 'Ere", text = "Calls them back to him." },
      {
        id = "krump", name = "Krump",
        text = "He hits one of his own mob. Krump resets the itch and stops any takeover that's about to happen.",
      },
    },
  },
  meganob = {
    id = "meganob", nr = 24, army = "orks", name = "Meganob", cost = 26, hp = 260, cbt = 22, speed = 60, morale = 70,
    armour = 3, weapon = "power_klaw", leads = 15,
    text = "Can lead 15 Orks. Slow and heavily armoured. When he's the boss, nobody tries to take his job. Skill: smashes a wall or a bunker.",
    trait = {
      id = "meganob",
      text = "Can lead 15 Orks. Slow and heavily armoured. When he's the boss, nobody tries to take his job.",
    },
    skills = { { id = "smash_a_wall_or_bunker", name = "Smash a wall or bunker", text = "Smashes a wall or a bunker." } },
  },
  runtherd = {
    id = "runtherd", nr = 25, army = "orks", name = "Runtherd", cost = 11, hp = 130, cbt = 22, speed = 88, morale = 50,
    armour = 0, weapon = "grabba_stikk", leads = 15,
    text = "Keeps up to 15 Grots from running away. Skills: Send Da Grots, which sends them at a gun, into a minefield or onto a position, and Squig Hound, an animal that chases one enemy.",
    trait = { id = "runtherd", text = "Keeps up to 15 Grots from running away." },
    skills = {
      {
        id = "send_da_grots", name = "Send Da Grots",
        text = "Sends them at a gun, into a minefield or onto a position.",
      },
      { id = "squig_hound", name = "Squig Hound", text = "An animal that chases one enemy." },
    },
  },
  kommando = {
    id = "kommando", nr = 26, army = "orks", name = "Kommando", cost = 16, hp = 130, cbt = 30, speed = 97, morale = 45,
    armour = 0, weapon = "shoota", also = { "big_knife" },
    text = "Can't be seen among trees and ruins until he attacks. He doesn't shuffle around when his itch is high, so the first warning you get is when he starts shoving. Skills: Stikkbomb, which is a hand grenade, Distraction Grot, which sends out a Gretchin for the enemy to shoot at, and a knife attack from behind.",
    trait = {
      id = "kommando",
      text = "Can't be seen among trees and ruins until he attacks. He doesn't shuffle around when his itch is high, so the first warning you get is when he starts shoving.",
    },
    skills = {
      { id = "stikkbomb", name = "Stikkbomb", text = "A hand grenade." },
      { id = "distraction_grot", name = "Distraction Grot", text = "Sends out a Gretchin for the enemy to shoot at." },
      { id = "knife_from_behind", name = "Knife from behind", text = "A knife attack from behind." },
    },
  },
  stormboy = {
    id = "stormboy", nr = 27, army = "orks", name = "Stormboy", cost = 14, hp = 125, cbt = 16, speed = 95, morale = 45,
    armour = 0, weapon = "slugga", also = { "choppa" },
    text = "They come in groups of five. Skills: Rokkit Pack, which lets him jump 350 pixels, and a stikkbomb that he can throw while he's in the air. A ring on the ground shows where he'll land, one second before he does. One jump in ten ends up somewhere else.",
    trait = { id = "stormboy", text = "They come in groups of five." },
    skills = {
      {
        id = "rokkit_pack", name = "Rokkit Pack",
        text = "Lets him jump 350 pixels. A ring on the ground shows where he'll land, one second before he does. One jump in ten ends up somewhere else.",
      },
      {
        id = "stikkbomb_while_flying", name = "Stikkbomb while flying",
        text = "A stikkbomb that he can throw while he's in the air.",
      },
    },
  },
  loota = {
    id = "loota", nr = 28, army = "orks", name = "Loota", cost = 15, hp = 125, cbt = 20, speed = 72, morale = 30,
    armour = 0, weapon = "deffgun",
    text = "His gun fires a random number of shots each time. Skills: More Dakka, which fires everything at once, after which the gun has to cool down, and stripping a wreck for teef.",
    trait = { id = "loota", text = "His gun fires a random number of shots each time." },
    skills = {
      {
        id = "more_dakka", name = "More Dakka",
        text = "Fires everything at once, after which the gun has to cool down.",
      },
      { id = "strip_a_wreck_for_teef", name = "Strip a wreck for teef", text = "Stripping a wreck for teef." },
    },
  },
  tankbusta = {
    id = "tankbusta", nr = 29, army = "orks", name = "Tankbusta", cost = 17, hp = 125, cbt = 24, speed = 83,
    morale = 38, armour = 0, weapon = "rokkit_launcha",
    text = "Shoots at vehicles whenever he can, including yours if there aren't any others. Skills: Tankbusta Bomb, which he has to put on the target by hand, and Bomb Squig, an animal carrying a bomb. It runs at a tank and can be shot on the way.",
    trait = { id = "tankbusta", text = "Shoots at vehicles whenever he can, including yours if there aren't any others." },
    skills = {
      {
        id = "tankbusta_bomb", name = "Tankbusta Bomb",
        text = "Tankbusta Bomb, which he has to put on the target by hand.",
      },
      {
        id = "bomb_squig", name = "Bomb Squig",
        text = "An animal carrying a bomb. It runs at a tank and can be shot on the way.",
      },
    },
  },
  flash_git = {
    id = "flash_git", nr = 30, army = "orks", name = "Flash Git", cost = 21, hp = 175, cbt = 30, speed = 76,
    morale = 55, armour = 1, weapon = "snazzgun",
    text = "Gets better with every kill. When he dies, other Orks fight over his gun. Skill: Showin' Off, which triples his rate of fire and makes every enemy shoot at him.",
    trait = { id = "flash_git", text = "Gets better with every kill. When he dies, other Orks fight over his gun." },
    skills = {
      {
        id = "showin_off", name = "Showin' Off", text = "Triples his rate of fire and makes every enemy shoot at him.",
      },
    },
  },
  painboy = {
    id = "painboy", nr = 31, army = "orks", name = "Painboy", cost = 16, hp = 140, cbt = 20, speed = 86, morale = 50,
    armour = 0, weapon = "urty_syringe",
    text = "Heals Orks while they're fighting. If you want to stop a takeover, have him heal the boss. Skills: Dok's Tools, a big heal that hurts the patient instead one time in ten, and Up Ya Get, which brings a dead Boy back with half his health.",
    trait = {
      id = "painboy",
      text = "Heals Orks while they're fighting. If you want to stop a takeover, have him heal the boss.",
    },
    skills = {
      { id = "doks_tools", name = "Dok's Tools", text = "A big heal that hurts the patient instead one time in ten." },
      { id = "up_ya_get", name = "Up Ya Get", text = "Brings a dead Boy back with half his health." },
    },
  },
  mek = {
    id = "mek", nr = 32, army = "orks", name = "Mek", cost = 16, hp = 130, cbt = 26, speed = 82, morale = 45,
    armour = 0, weapon = "kustom_mega_slugga",
    text = "Repairs vehicles. Skills: Scrap Wall, which he builds for cover, Kustom Force Field, which protects the Orks inside it for 15 seconds, and Tinker, which makes a vehicle's gun fire twice as fast until it jams.",
    trait = { id = "mek", text = "Repairs vehicles." },
    skills = {
      { id = "scrap_wall", name = "Scrap Wall", text = "Scrap Wall, which he builds for cover." },
      {
        id = "kustom_force_field_for_15_s", name = "Kustom Force Field",
        text = "Protects the Orks inside it for 15 seconds.",
      },
      { id = "tinker", name = "Tinker", text = "Makes a vehicle's gun fire twice as fast until it jams." },
    },
  },
  weirdboy = {
    id = "weirdboy", nr = 33, army = "orks", name = "Weirdboy", cost = 21, hp = 120, cbt = 24, speed = 85, morale = 40,
    armour = 0, weapon = "staff",
    text = "An Ork psyker. As the Waaagh! bar fills up, his powers get stronger and he gets more dangerous to stand next to. When it's full, his head may explode and hurt everyone close to him. Skills: Zzap, a bolt of energy that hits one enemy, and Da Jump, which teleports a mob to another part of the map.",
    trait = {
      id = "weirdboy",
      text = "An Ork psyker. As the Waaagh! bar fills up, his powers get stronger and he gets more dangerous to stand next to. When it's full, his head may explode and hurt everyone close to him.",
    },
    skills = {
      { id = "zzap", name = "Zzap", text = "A bolt of energy that hits one enemy." },
      { id = "da_jump", name = "Da Jump", text = "Teleports a mob to another part of the map." },
    },
  },
  warboss = {
    id = "warboss", nr = 34, army = "orks", name = "Warboss", hp = 260, cbt = 26, speed = 84, morale = 80, armour = 2,
    weapon = "big_choppa", leads = 30,
    text = "You can't buy one. A Nob turns into a Warboss after he's won two takeovers or led two Waaaghs. He gets bigger and keeps the Nob's skills, and he can still be challenged like any other boss.",
    trait = {
      id = "warboss",
      text = "You can't buy one. A Nob turns into a Warboss after he's won two takeovers or led two Waaaghs. He gets bigger and keeps the Nob's skills, and he can still be challenged like any other boss.",
    },
    skills = {
      { id = "get_stuck_in", name = "Get Stuck In", text = "Sends his mob somewhere at a run." },
      { id = "oi_get_back_ere", name = "Oi! Get Back 'Ere", text = "Calls them back to him." },
      {
        id = "krump", name = "Krump",
        text = "He hits one of his own mob. Krump resets the itch and stops any takeover that's about to happen.",
      },
    },
  },
  termagant = {
    id = "termagant", nr = 35, army = "tyranids", name = "Termagant", cost = 5, hp = 60, cbt = 26, speed = 98,
    morale = 20, armour = 0, weapon = "fleshborer", weapon_choice = { "fleshborer", "devourer" }, follows = true,
    text = "Shoots at whatever its node is shooting at.",
    trait = { id = "termagant", text = "Shoots at whatever its node is shooting at." }, skills = {},
  },
  hormagaunt = {
    id = "hormagaunt", nr = 36, army = "tyranids", name = "Hormagaunt", cost = 5, hp = 55, cbt = 0, speed = 125,
    morale = 20, armour = 0, weapon = "scything_talons", follows = true,
    text = "Jumps the last 80 pixels to its target, and can jump over barbed wire.",
    trait = { id = "hormagaunt", text = "Jumps the last 80 pixels to its target, and can jump over barbed wire." },
    skills = {},
  },
  gargoyle = {
    id = "gargoyle", nr = 37, army = "tyranids", name = "Gargoyle", cost = 6, hp = 50, cbt = 22, speed = 118,
    morale = 18, armour = 0, weapon = "fleshborer", follows = true, text = "Flies over everything.",
    trait = { id = "gargoyle", text = "Flies over everything." }, skills = {},
  },
  neurogaunt = {
    id = "neurogaunt", nr = 38, army = "tyranids", name = "Neurogaunt", cost = 4, hp = 40, cbt = 0, speed = 96,
    morale = 15, armour = 0, weapon = "claws", follows = true,
    text = "Adds 150 pixels to its node's reach. A node can have up to three.",
    trait = { id = "neurogaunt", text = "Adds 150 pixels to its node's reach. A node can have up to three." },
    skills = {},
  },
  barbgaunt = {
    id = "barbgaunt", nr = 39, army = "tyranids", name = "Barbgaunt", cost = 11, hp = 105, cbt = 27, speed = 74,
    morale = 35, armour = 0, weapon = "barblauncher", follows = true,
    text = "Anyone it hits is slowed down by a third.",
    trait = { id = "barbgaunt", text = "Anyone it hits is slowed down by a third." }, skills = {},
  },
  ripper_swarm = {
    id = "ripper_swarm", nr = 40, army = "tyranids", name = "Ripper swarm", cost = 4, hp = 60, cbt = 0, speed = 92,
    morale = 10, armour = 0, weapon = "teeth", follows = true, text = "Eats bodies to collect Biomass.",
    trait = { id = "ripper_swarm", text = "Eats bodies to collect Biomass." }, skills = {},
  },
  warrior_ranged = {
    id = "warrior_ranged", nr = 41, army = "tyranids", name = "Warrior, ranged", cost = 20, hp = 190, cbt = 35,
    speed = 88, morale = 80, armour = 1, weapon = "deathspitter", node = true,
    text = "A node. Skills: Mark, which makes all its creatures shoot at one target, and Adrenal Surge, which makes them faster.",
    trait = { id = "node", name = "Node", text = "A node." },
    skills = {
      { id = "mark", name = "Mark", text = "Makes all its creatures shoot at one target." },
      { id = "adrenal_surge", name = "Adrenal Surge", text = "Makes them faster." },
    },
  },
  warrior_melee = {
    id = "warrior_melee", nr = 42, army = "tyranids", name = "Warrior, melee", cost = 20, hp = 200, cbt = 0, speed = 95,
    morale = 80, armour = 1, weapon = "boneswords", node = true,
    text = "A node. Skills: Parry, which blocks attacks in close combat, and Sunder, which breaks a target's armour so that the rest of the swarm can hurt it more easily.",
    trait = { id = "node", name = "Node", text = "A node." },
    skills = {
      { id = "parry_stance", name = "Parry", text = "Blocks attacks in close combat." },
      {
        id = "sunder", name = "Sunder",
        text = "Breaks a target's armour so that the rest of the swarm can hurt it more easily.",
      },
    },
  },
  winged_prime = {
    id = "winged_prime", nr = 43, army = "tyranids", name = "Winged Prime", cost = 30, hp = 220, cbt = 0, speed = 112,
    morale = 90, armour = 1, weapon = "talons", node = true,
    text = "A flying node with a reach of 400 pixels. Skills: Dive, which staggers whoever it lands on, and Alpha, which makes creatures near it hit twice with every attack in close combat.",
    trait = { id = "node", name = "Node", text = "A flying node with a reach of 400 pixels." },
    skills = {
      { id = "dive", name = "Dive", text = "Staggers whoever it lands on." },
      { id = "alpha", name = "Alpha", text = "Makes creatures near it hit twice with every attack in close combat." },
    },
  },
  hive_tyrant = {
    id = "hive_tyrant", nr = 44, army = "tyranids", name = "Hive Tyrant", cost = 60, hp = 420, cbt = 43, speed = 80,
    morale = 100, armour = 2, weapon = "heavy_venom_cannon", also = { "boneswords" }, node = true,
    text = "A node with a reach of 500 pixels. Skills: Psychic Scream, which hurts every enemy nearby, Will of the Hive, which brings every feral brood on the map back under control, and Onslaught, which lets broods run and shoot for ten seconds.",
    trait = { id = "node", name = "Node", text = "A node with a reach of 500 pixels." },
    skills = {
      { id = "psychic_scream", name = "Psychic Scream", text = "Hurts every enemy nearby." },
      {
        id = "will_of_the_hive", name = "Will of the Hive",
        text = "Brings every feral brood on the map back under control.",
      },
      { id = "onslaught", name = "Onslaught", text = "Lets broods run and shoot for ten seconds." },
    },
  },
  zoanthrope = {
    id = "zoanthrope", nr = 45, army = "tyranids", name = "Zoanthrope", cost = 23, hp = 130, cbt = 42, speed = 74,
    morale = 70, armour = 0, weapon = "warp_blast", node = true,
    text = "A node with a shield that absorbs 40 damage and grows back. Skills: Warp Lance, an attack on one armoured target, and a barrier that protects its brood.",
    trait = { id = "node", name = "Node", text = "A node with a shield that absorbs 40 damage and grows back." },
    skills = {
      { id = "warp_lance", name = "Warp Lance", text = "An attack on one armoured target." },
      { id = "barrier_over_its_brood", name = "Barrier over its brood", text = "A barrier that protects its brood." },
    },
  },
  venomthrope = {
    id = "venomthrope", nr = 46, army = "tyranids", name = "Venomthrope", cost = 17, hp = 135, cbt = 0, speed = 80,
    morale = 45, armour = 0, weapon = "toxic_lashes",
    text = "Surrounded by a cloud that hides creatures inside it and poisons enemies. Skill: makes the cloud thicker, so it hides and poisons better.",
    trait = { id = "venomthrope", text = "Surrounded by a cloud that hides creatures inside it and poisons enemies." },
    skills = { { id = "thicken", name = "Thicken", text = "Makes the cloud thicker, so it hides and poisons better." } },
  },
  genestealer = {
    id = "genestealer", nr = 47, army = "tyranids", name = "Genestealer", cost = 15, hp = 115, cbt = 0, speed = 115,
    morale = 60, armour = 0, weapon = "rending_claws",
    text = "Doesn't need a node. Its claws ignore armour. Skill: Rush, a charge that can't be stopped.",
    trait = { id = "genestealer", text = "Doesn't need a node. Its claws ignore armour." },
    skills = { { id = "rush", name = "Rush", text = "A charge that can't be stopped." } },
  },
  lictor = {
    id = "lictor", nr = 48, army = "tyranids", name = "Lictor", cost = 26, hp = 190, cbt = 0, speed = 108, morale = 80,
    armour = 1, weapon = "rending_claws",
    text = "Invisible while it stands still. When it kills a soldier, his friends lose morale. Skills: Ambush, which drags one soldier away, and Pheromone Trail, which lets a brood follow its path without being seen.",
    trait = { id = "lictor", text = "Invisible while it stands still. When it kills a soldier, his friends lose morale." },
    skills = {
      { id = "ambush_from_hiding", name = "Ambush", text = "Drags one soldier away." },
      { id = "pheromone_trail", name = "Pheromone Trail", text = "Lets a brood follow its path without being seen." },
    },
  },
  ravener = {
    id = "ravener", nr = 49, army = "tyranids", name = "Ravener", cost = 18, hp = 165, cbt = 0, speed = 110,
    morale = 50, armour = 1, weapon = "talons",
    text = "Skills: Tunnel, which lets it dig and come up anywhere within 500 pixels, and Drag Down, which pulls an enemy to the ground. The ground cracks four seconds before a Ravener comes up.",
    skills = {
      {
        id = "tunnel", name = "Tunnel",
        text = "Lets it dig and come up anywhere within 500 pixels. The ground cracks four seconds before a Ravener comes up.",
      },
      { id = "drag_down", name = "Drag Down", text = "Pulls an enemy to the ground." },
    },
  },
  biovore = {
    id = "biovore", nr = 50, army = "tyranids", name = "Biovore", cost = 22, hp = 180, cbt = 30, speed = 66,
    morale = 40, armour = 1, weapon = "spore_mine",
    text = "Skills: firing spore mines, which are living bombs that drift towards enemies, and laying a whole line of them.",
    skills = {
      {
        id = "spore_mines_that_drift_at_people", name = "Spore mines that drift at people",
        text = "Firing spore mines, which are living bombs that drift towards enemies.",
      },
      { id = "seed_a_lane", name = "Seed a lane", text = "Laying a whole line of them." },
    },
  },
  conscript = {
    id = "conscript", nr = 51, army = "guard", name = "Conscript", cost = 5, hp = 90, cbt = 20, speed = 84, morale = 22,
    armour = 0, weapon = "lasgun", follows = true,
    text = "Shoots as well as a Cadian while there's a Sergeant within 150 pixels.",
    trait = { id = "conscript", text = "Shoots as well as a Cadian while there's a Sergeant within 150 pixels." },
    skills = {}, reinforcement = true,
  },
  mortar_crew = {
    id = "mortar_crew", nr = 52, army = "guard", name = "Mortar Crew", cost = 22, hp = 100, cbt = 28, speed = 66,
    morale = 38, armour = 0, weapon = "mortar",
    text = "Fires over walls at anything a friendly soldier can see. Skills: Smoke Rounds, which fires three smoke shells that hide everything behind them for 20 seconds, and Creeping Fire, where each shell lands further forward than the last.",
    trait = { id = "mortar_crew", text = "Fires over walls at anything a friendly soldier can see." },
    skills = {
      {
        id = "smoke_rounds", name = "Smoke Rounds",
        text = "Fires three smoke shells that hide everything behind them for 20 seconds.",
      },
      { id = "creeping_fire", name = "Creeping Fire", text = "Each shell lands further forward than the last." },
    },
    reinforcement = true,
  },
  missile_gunner = {
    id = "missile_gunner", nr = 53, army = "guard", name = "Missile Gunner", cost = 24, hp = 100, cbt = 33, speed = 74,
    morale = 40, armour = 0, weapon = "missile_launcher",
    text = "Uses frag missiles against infantry and krak missiles against vehicles. Skill: Flak Missile, for shooting at anything that flies.",
    trait = { id = "missile_gunner", text = "Uses frag missiles against infantry and krak missiles against vehicles." },
    skills = { { id = "flak_missile", name = "Flak Missile", text = "For shooting at anything that flies." } },
    reinforcement = true,
  },
  autocannon_crew = {
    id = "autocannon_crew", nr = 54, army = "guard", name = "Autocannon Crew", cost = 25, hp = 105, cbt = 32,
    speed = 68, morale = 40, armour = 0, weapon = "autocannon",
    text = "Good against light vehicles and large creatures. Skill: Traverse, which sweeps an area with fire for six seconds.",
    trait = { id = "autocannon_crew", text = "Good against light vehicles and large creatures." },
    skills = { { id = "traverse", name = "Traverse", text = "Sweeps an area with fire for six seconds." } },
    reinforcement = true,
  },
  krieg_grenadier = {
    id = "krieg_grenadier", nr = 55, army = "guard", name = "Krieg Grenadier", cost = 17, hp = 120, cbt = 34,
    speed = 82, morale = 70, armour = 1, weapon = "hot_shot_lasgun",
    text = "Throws two grenades before going into a building or trench. Skills: Clear It, to go from room to room without stopping, and Gas, a grenade that doesn't hurt him because he wears a mask.",
    trait = { id = "krieg_grenadier", text = "Throws two grenades before going into a building or trench." },
    skills = {
      {
        id = "clear_it", name = "Clear It", text = "The section goes through a building room by room without stopping.",
      },
      {
        id = "gas", name = "Gas",
        text = "One soldier throws a gas grenade. It doesn't hurt the others because they wear masks.",
      },
    },
    reinforcement = true,
  },
  ratling_spotter = {
    id = "ratling_spotter", nr = 56, army = "guard", name = "Ratling Spotter", cost = 9, hp = 65, cbt = 25, speed = 94,
    morale = 25, armour = 0, weapon = "laspistol",
    text = "Everyone in your army can see what he sees. Skill: Range Card, which makes the next artillery strike land exactly where you aim it.",
    trait = { id = "ratling_spotter", text = "Everyone in your army can see what he sees." },
    skills = {
      {
        id = "range_card", name = "Range Card", text = "Makes the next artillery strike land exactly where you aim it.",
      },
    },
    reinforcement = true,
  },
  master_of_ordnance = {
    id = "master_of_ordnance", nr = 57, army = "guard", name = "Master of Ordnance", cost = 24, hp = 105, cbt = 28,
    speed = 80, morale = 55, armour = 0, weapon = "laspistol",
    text = "Artillery costs one Command less while he's alive. Skills: Adjust Fire, to move a barrage that has already started, and Danger Close, to halve the spread of one barrage.",
    trait = { id = "master_of_ordnance", text = "Artillery costs one Command less while he's alive." },
    skills = {
      { id = "adjust_fire", name = "Adjust Fire", text = "To move a barrage that has already started." },
      { id = "danger_close", name = "Danger Close", text = "To halve the spread of one barrage." },
    },
    reinforcement = true,
  },
  officer_of_the_fleet = {
    id = "officer_of_the_fleet", nr = 58, army = "guard", name = "Officer of the Fleet", cost = 24, hp = 105, cbt = 28,
    speed = 80, morale = 55, armour = 0, weapon = "laspistol",
    text = "Aircraft are ready again twice as fast. Skill: Air Cover, which keeps enemy aircraft away for a minute.",
    trait = { id = "officer_of_the_fleet", text = "Aircraft are ready again twice as fast." },
    skills = { { id = "air_cover", name = "Air Cover", text = "Keeps enemy aircraft away for a minute." } },
    reinforcement = true,
  },
  astropath = {
    id = "astropath", nr = 59, army = "guard", name = "Astropath", cost = 20, hp = 90, cbt = 22, speed = 78,
    morale = 45, armour = 0, weapon = "force_staff",
    text = "Can sense synapse creatures, psykers and large crowds through walls. The Tyranids' Shadow in the Warp stops him from reaching other systems, but not people on the same battlefield. Skills: Sending, which gives an Order to one group anywhere on the map, and Scream, which stuns enemy psykers and synapse creatures.",
    trait = {
      id = "astropath",
      text = "Can sense synapse creatures, psykers and large crowds through walls. The Tyranids' Shadow in the Warp stops him from reaching other systems, but not people on the same battlefield.",
    },
    skills = {
      { id = "sending", name = "Sending", text = "Gives an Order to one group anywhere on the map." },
      { id = "scream", name = "Scream", text = "Stuns enemy psykers and synapse creatures." },
    },
    reinforcement = true,
  },
  ministorum_priest = {
    id = "ministorum_priest", nr = 60, army = "guard", name = "Ministorum Priest", cost = 16, hp = 110, cbt = 28,
    speed = 90, morale = 80, armour = 0, weapon = "eviscerator",
    text = "Soldiers near him hit harder in close combat. Skills: Litany, so nobody near him can be pinned for ten seconds, and Martyr. If he dies within a minute of using Martyr, his section won't break for the rest of the battle.",
    trait = { id = "ministorum_priest", text = "Soldiers near him hit harder in close combat." },
    skills = {
      { id = "litany", name = "Litany", text = "Nobody near him can be pinned for ten seconds." },
      {
        id = "martyr", name = "Martyr",
        text = "If he dies within a minute of using Martyr, his section won't break for the rest of the battle.",
      },
    },
    reinforcement = true,
  },
  combat_servitor = {
    id = "combat_servitor", nr = 61, army = "guard", name = "Combat Servitor", cost = 18, hp = 180, cbt = 26,
    speed = 60, morale = 100, armour = 2, weapon = "heavy_bolter",
    text = "Can't be pinned and never takes cover. It shuts down if there's no Enginseer within 300 pixels.",
    trait = {
      id = "combat_servitor",
      text = "Can't be pinned and never takes cover. It shuts down if there's no Enginseer within 300 pixels.",
    },
    skills = {}, reinforcement = true,
  },
  standard_bearer = {
    id = "standard_bearer", nr = 62, army = "guard", name = "Standard Bearer", cost = 15, hp = 110, cbt = 28,
    speed = 86, morale = 70, armour = 0, weapon = "bolt_pistol",
    text = "Morale near him recovers twice as fast. If he's killed, another soldier has to pick up the flag. Skill: Plant the Colours, which creates an area that nobody will run from.",
    trait = {
      id = "standard_bearer",
      text = "Morale near him recovers twice as fast. If he's killed, another soldier has to pick up the flag.",
    },
    skills = { { id = "plant_the_colours", name = "Plant the Colours", text = "Creates an area that nobody will run from." } },
    reinforcement = true,
  },
  rough_rider = {
    id = "rough_rider", nr = 63, army = "guard", name = "Rough Rider", cost = 22, hp = 130, cbt = 28, speed = 145,
    morale = 55, armour = 0, weapon = "hunting_lance", also = { "laspistol" },
    text = "Rides a horse, so he's the fastest soldier the Guard have, but he can't use cover or go into buildings. His lance explodes on the first hit, and he has to ride back to your edge of the map for a new one. Skills: Charge, which goes straight through a group and out on the other side, and Dismount, which makes him an ordinary soldier until he gets back on.",
    trait = {
      id = "rough_rider",
      text = "Rides a horse, so he's the fastest soldier the Guard have, but he can't use cover or go into buildings. His lance explodes on the first hit, and he has to ride back to your edge of the map for a new one.",
    },
    skills = {
      { id = "lance_charge", name = "Charge", text = "Goes straight through a group and out on the other side." },
      { id = "dismount", name = "Dismount", text = "Makes him an ordinary soldier until he gets back on." },
    },
    reinforcement = true,
  },
  big_shoota_boy = {
    id = "big_shoota_boy", nr = 64, army = "orks", name = "Big Shoota Boy", cost = 13, hp = 130, cbt = 20, speed = 76,
    morale = 38, armour = 0, weapon = "big_shoota", mob = true, leads = 8,
    text = "You can have one for every ten Boyz. He keeps shooting while the rest of the mob charges, and sometimes hits one of them.",
    trait = {
      id = "big_shoota_boy",
      text = "You can have one for every ten Boyz. He keeps shooting while the rest of the mob charges, and sometimes hits one of them.",
    },
    skills = {}, reinforcement = true,
  },
  rokkit_boy = {
    id = "rokkit_boy", nr = 65, army = "orks", name = "Rokkit Boy", cost = 14, hp = 125, cbt = 20, speed = 84,
    morale = 36, armour = 0, weapon = "rokkit_launcha", mob = true, leads = 8,
    text = "Shoots at vehicles, and misses a lot.",
    trait = { id = "rokkit_boy", text = "Shoots at vehicles, and misses a lot." }, skills = {}, reinforcement = true,
  },
  eavy_boy = {
    id = "eavy_boy", nr = 66, army = "orks", name = "'Ard Boy", cost = 12, hp = 150, cbt = 15, speed = 80, morale = 45,
    armour = 1, weapon = "slugga", also = { "choppa" }, mob = true, leads = 8,
    text = "Wears thick metal plates and walks at the front so the others can hide behind him.",
    trait = { id = "eavy_boy", text = "Wears thick metal plates and walks at the front so the others can hide behind him." },
    skills = {}, reinforcement = true,
  },
  squig_herd = {
    id = "squig_herd", nr = 67, army = "orks", name = "Squig Herd", cost = 5, hp = 70, cbt = 0, speed = 112,
    morale = 30, armour = 0, weapon = "teeth", mob = true,
    text = "Bites whatever is closest, including your own Orks. With a Runtherd nearby it only bites the enemy.",
    trait = {
      id = "squig_herd",
      text = "Bites whatever is closest, including your own Orks. With a Runtherd nearby it only bites the enemy.",
    },
    skills = {}, reinforcement = true,
  },
  snotlings = {
    id = "snotlings", nr = 68, army = "orks", name = "Snotlings", cost = 2, hp = 20, cbt = 0, speed = 100, morale = 5,
    armour = 0, weapon = "pointy_bits", mob = true,
    text = "Tiny and almost harmless, but they're good at getting into engines and breaking them. They don't count towards the size of a mob.",
    trait = {
      id = "snotlings",
      text = "Tiny and almost harmless, but they're good at getting into engines and breaking them. They don't count towards the size of a mob.",
    },
    skills = {}, reinforcement = true,
  },
  burna_boy = {
    id = "burna_boy", nr = 69, army = "orks", name = "Burna Boy", cost = 15, hp = 125, cbt = 18, speed = 84,
    morale = 42, armour = 0, weapon = "burna",
    text = "Sets things on fire. Up close he can use the same flame to cut through doors and tanks. Skill: Big Whoosh, which uses up all his fuel at once.",
    trait = {
      id = "burna_boy",
      text = "Sets things on fire. Up close he can use the same flame to cut through doors and tanks.",
    },
    skills = { { id = "big_whoosh", name = "Big Whoosh", text = "Uses up all his fuel at once." } },
    reinforcement = true,
  },
  breacha_boy = {
    id = "breacha_boy", nr = 70, army = "orks", name = "Breacha Boy", cost = 17, hp = 140, cbt = 20, speed = 88,
    morale = 48, armour = 0, weapon = "breacha_ram",
    text = "Runs straight through walls. Skill: Knock Knock, which drops the wall onto whoever is behind it.",
    trait = { id = "breacha_boy", text = "Runs straight through walls." },
    skills = { { id = "knock_knock", name = "Knock Knock", text = "Drops the wall onto whoever is behind it." } },
    reinforcement = true,
  },
  snipa_boy = {
    id = "snipa_boy", nr = 71, army = "orks", name = "Snipa Boy", cost = 16, hp = 120, cbt = 38, speed = 88,
    morale = 40, armour = 0, weapon = "scoped_big_shoota",
    text = "A good shot, for an Ork. The others make fun of him for it, so the itch builds faster around him. Skill: Dat One, a whole burst at one target.",
    trait = {
      id = "snipa_boy",
      text = "A good shot, for an Ork. The others make fun of him for it, so the itch builds faster around him.",
    },
    skills = { { id = "dat_one", name = "Dat One", text = "A whole burst at one target." } }, reinforcement = true,
  },
  spanner = {
    id = "spanner", nr = 72, army = "orks", name = "Spanner", cost = 12, hp = 125, cbt = 22, speed = 82, morale = 42,
    armour = 0, weapon = "big_shoota",
    text = "Rides in a vehicle and repairs it while it's moving. Skill: Bolt It On, which adds another gun to it.",
    trait = { id = "spanner", text = "Rides in a vehicle and repairs it while it's moving." },
    skills = { { id = "bolt_it_on", name = "Bolt It On", text = "Adds another gun to it." } }, reinforcement = true,
  },
  bannernob = {
    id = "bannernob", nr = 73, army = "orks", name = "Bannernob", cost = 21, hp = 200, cbt = 22, speed = 84,
    morale = 75, armour = 1, weapon = "big_choppa", leads = 15,
    text = "Can lead up to 15 Orks. Mobs that can see his banner stay brave even when they get small. Skill: Wave It About, which stops the itch for 20 seconds for everyone who can see him.",
    trait = {
      id = "bannernob",
      text = "Can lead up to 15 Orks. Mobs that can see his banner stay brave even when they get small.",
    },
    skills = {
      {
        id = "wave_it_about", name = "Wave It About",
        text = "Stops the itch for 20 seconds for everyone who can see him.",
      },
    },
    reinforcement = true,
  },
  big_mek = {
    id = "big_mek", nr = 74, army = "orks", name = "Big Mek", cost = 30, hp = 190, cbt = 28, speed = 74, morale = 60,
    armour = 1, weapon = "kustom_blasta", leads = 15,
    text = "Can lead up to 15 Orks. Has a force field that covers his mob and absorbs 150 damage before it needs to recharge. Skills: Shokk Jump, which makes two mobs swap places, and Fix It Harder, which gets a wreck running again for a while.",
    trait = {
      id = "big_mek",
      text = "Can lead up to 15 Orks. Has a force field that covers his mob and absorbs 150 damage before it needs to recharge.",
    },
    skills = {
      { id = "shokk_jump", name = "Shokk Jump", text = "Makes two mobs swap places." },
      { id = "fix_it_harder", name = "Fix It Harder", text = "Gets a wreck running again for a while." },
    },
    reinforcement = true,
  },
  beastboss = {
    id = "beastboss", nr = 75, army = "orks", name = "Beastboss", cost = 38, hp = 300, cbt = 22, speed = 90,
    morale = 85, armour = 2, weapon = "beastchoppa", leads = 30,
    text = "Can lead up to 30 Orks and always goes for the biggest enemy on the map. Skills: Ride It, to climb onto a tank or monster and fight from on top of it, and Bellow, which sends his whole mob after one target.",
    trait = { id = "beastboss", text = "Can lead up to 30 Orks and always goes for the biggest enemy on the map." },
    skills = {
      { id = "ride_it", name = "Ride It", text = "To climb onto a tank or monster and fight from on top of it." },
      { id = "bellow", name = "Bellow", text = "Sends his whole mob after one target." },
    },
    reinforcement = true,
  },
  squighog_boy = {
    id = "squighog_boy", nr = 76, army = "orks", name = "Squighog Boy", cost = 18, hp = 190, cbt = 16, speed = 130,
    morale = 50, armour = 1, weapon = "stikka", mob = true, leads = 8,
    text = "Rides a squig that's as big as a horse and bites whatever is in front of it. He throws spears at vehicles and monsters. If he's shot out of the saddle, the squig keeps fighting without him.",
    trait = {
      id = "squighog_boy",
      text = "Rides a squig that's as big as a horse and bites whatever is in front of it. He throws spears at vehicles and monsters. If he's shot out of the saddle, the squig keeps fighting without him.",
    },
    skills = {}, reinforcement = true,
  },
  mucolid_spore = {
    id = "mucolid_spore", nr = 77, army = "tyranids", name = "Mucolid Spore", cost = 6, hp = 80, cbt = 0, speed = 50,
    morale = 10, armour = 0, weapon = "explosion", follows = true,
    text = "Floats up and explodes when it touches an aircraft or a tall walker.",
    trait = { id = "mucolid_spore", text = "Floats up and explodes when it touches an aircraft or a tall walker." },
    skills = {}, reinforcement = true,
  },
  von_ryans_leaper = {
    id = "von_ryans_leaper", nr = 78, army = "tyranids", name = "Von Ryan's Leaper", cost = 14, hp = 110, cbt = 0,
    speed = 122, morale = 50, armour = 0, weapon = "rending_claws",
    text = "Attacks out of cover in groups of three. Skill: Pounce, which pins a soldier to the ground until someone helps him.",
    trait = { id = "von_ryans_leaper", text = "Attacks out of cover in groups of three." },
    skills = { { id = "pounce", name = "Pounce", text = "Pins a soldier to the ground until someone helps him." } },
    reinforcement = true,
  },
  pyrovore = {
    id = "pyrovore", nr = 79, army = "tyranids", name = "Pyrovore", cost = 20, hp = 190, cbt = 0, speed = 74,
    morale = 45, armour = 1, weapon = "flamespurt",
    text = "Breathes fire, and explodes when it's killed. Skill: Drool, which leaves burning ground behind it.",
    trait = { id = "pyrovore", text = "Breathes fire, and explodes when it's killed." },
    skills = { { id = "drool", name = "Drool", text = "Leaves burning ground behind it." } }, reinforcement = true,
  },
  hive_guard = {
    id = "hive_guard", nr = 80, army = "tyranids", name = "Hive Guard", cost = 28, hp = 240, cbt = 30, speed = 64,
    morale = 60, armour = 2, weapon = "impaler_cannon",
    text = "Can shoot around corners at anything a synapse creature can see. Skill: Dig In, which doubles its rate of fire for as long as it stays where it is.",
    trait = { id = "hive_guard", text = "Can shoot around corners at anything a synapse creature can see." },
    skills = { { id = "dig_in", name = "Dig In", text = "Doubles its rate of fire for as long as it stays where it is." } },
    reinforcement = true,
  },
  tyrant_guard = {
    id = "tyrant_guard", nr = 81, army = "tyranids", name = "Tyrant Guard", cost = 28, hp = 300, cbt = 0, speed = 82,
    morale = 90, armour = 2, weapon = "crushing_claws",
    text = "Stands in front of your leader and takes the hits. If the leader dies anyway, it goes berserk. Skill: Shieldwall, which blocks everything from one side for five seconds.",
    trait = {
      id = "tyrant_guard",
      text = "Stands in front of your leader and takes the hits. If the leader dies anyway, it goes berserk.",
    },
    skills = { { id = "shieldwall", name = "Shieldwall", text = "Blocks everything from one side for five seconds." } },
    reinforcement = true,
  },
  hyperadapted_ravener = {
    id = "hyperadapted_ravener", nr = 82, army = "tyranids", name = "Hyperadapted Ravener", cost = 28, hp = 210,
    cbt = 0, speed = 112, morale = 60, armour = 1, weapon = "scything_talons",
    text = "Digs twice as far as a normal Ravener and leaves its tunnel open for other creatures. Skill: Collapse, which brings the tunnel down on anyone who followed it in.",
    trait = {
      id = "hyperadapted_ravener",
      text = "Digs twice as far as a normal Ravener and leaves its tunnel open for other creatures.",
    },
    skills = { { id = "collapse", name = "Collapse", text = "Brings the tunnel down on anyone who followed it in." } },
    reinforcement = true,
  },
  neurolictor = {
    id = "neurolictor", nr = 83, army = "tyranids", name = "Neurolictor", cost = 30, hp = 180, cbt = 0, speed = 108,
    morale = 85, armour = 1, weapon = "rending_claws",
    text = "Can't be seen while it stands still, and enemies near it can't hear Orders. Skill: Terror, which makes one group run away.",
    trait = { id = "neurolictor", text = "Can't be seen while it stands still, and enemies near it can't hear Orders." },
    skills = { { id = "terror", name = "Terror", text = "Makes one group run away." } }, reinforcement = true,
  },
  tyranid_prime = {
    id = "tyranid_prime", nr = 84, army = "tyranids", name = "Tyranid Prime", cost = 34, hp = 230, cbt = 38, speed = 92,
    morale = 90, armour = 1, weapon = "lash_whip", also = { "boneswords" }, node = true,
    text = "A synapse creature with a reach of 350 pixels. Warriors near it fight as well as it does. Skills: Whip, so that anyone attacking it up close always strikes last, and Lead by Killing, where every kill makes its broods faster.",
    trait = {
      id = "tyranid_prime",
      text = "A synapse creature with a reach of 350 pixels. Warriors near it fight as well as it does.",
    },
    skills = {
      { id = "whip", name = "Whip", text = "Anyone attacking it up close always strikes last." },
      { id = "lead_by_killing", name = "Lead by Killing", text = "Every kill makes its broods faster." },
    },
    reinforcement = true,
  },
  broodlord = {
    id = "broodlord", nr = 85, army = "tyranids", name = "Broodlord", cost = 36, hp = 260, cbt = 0, speed = 112,
    morale = 95, armour = 1, weapon = "rending_claws", node = true,
    text = "A synapse creature for Genestealers, with a reach of 400 pixels. Anyone it looks at can't shoot for two seconds. Skills: Call, which brings every Genestealer on the map to it, and Dominate, which makes one soldier drop his weapon and stand still.",
    trait = {
      id = "broodlord",
      text = "A synapse creature for Genestealers, with a reach of 400 pixels. Anyone it looks at can't shoot for two seconds.",
    },
    skills = {
      { id = "call", name = "Call", text = "Brings every Genestealer on the map to it." },
      { id = "dominate", name = "Dominate", text = "Makes one soldier drop his weapon and stand still." },
    },
    reinforcement = true,
  },
  neurotyrant = {
    id = "neurotyrant", nr = 86, army = "tyranids", name = "Neurotyrant", cost = 46, hp = 260, cbt = 40, speed = 70,
    morale = 95, armour = 1, weapon = "psychic_scream", node = true,
    text = "A floating synapse creature with a reach of 600 pixels. Skills: Relay, which keeps two broods under control anywhere on the map for 30 seconds, and Pulse, a Shadow in the Warp that only affects enemies close to it.",
    trait = { id = "neurotyrant", text = "A floating synapse creature with a reach of 600 pixels." },
    skills = {
      { id = "relay", name = "Relay", text = "Keeps two broods under control anywhere on the map for 30 seconds." },
      { id = "pulse", name = "Pulse", text = "A Shadow in the Warp that only affects enemies close to it." },
    },
    reinforcement = true,
  },
}
