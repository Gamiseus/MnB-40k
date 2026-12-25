-- Vehicles and monsters. stands_on is the base game's vehicle for each side. Generated: don't edit it by hand.
return {
  chimera = {
    id = "chimera", nr = 1, army = "guard", name = "Chimera", cost = 30, hp = 350, armour = { front = 2, rear = 1 },
    pace = "steady", guns = { "Multi-laser", "Hull heavy bolter" }, seats = 12,
    stands_on = { allied = "halfTrack", axis = "sdkfz" },
    text = "Carries twelve soldiers, enough for a whole section. An officer inside can still give Orders.",
  },
  scout_sentinel = {
    id = "scout_sentinel", nr = 2, army = "guard", name = "Scout Sentinel", cost = 25, hp = 220,
    armour = { front = 1, rear = 1 }, pace = "fast", guns = { "Autocannon" },
    stands_on = { allied = "greyHound", axis = "sdkfz222" },
    text = "A walker that can cross any kind of ground. Enemies it sees are marked, and artillery is more accurate against them.",
  },
  leman_russ = {
    id = "leman_russ", nr = 3, army = "guard", name = "Leman Russ", cost = 55, hp = 700,
    armour = { front = 3, rear = 1 }, pace = "slow", guns = { "Battle cannon", "Hull lascannon" },
    stands_on = { allied = "sherman", axis = "panther" },
    text = "The Guard's main battle tank. It's heavily armoured in front and weak at the back.",
  },
  armoured_sentinel = {
    id = "armoured_sentinel", nr = 4, army = "guard", name = "Armoured Sentinel", cost = 32, hp = 300,
    armour = { front = 2, rear = 1 }, pace = "steady", guns_choice = { "Plasma cannon", "Lascannon" },
    stands_on = { allied = "greyHound", axis = "sdkfz222" }, reinforcement = true,
    text = "A slower Sentinel with more armour and a bigger gun.",
  },
  hellhound = {
    id = "hellhound", nr = 5, army = "guard", name = "Hellhound", cost = 42, hp = 420, armour = { front = 2, rear = 1 },
    pace = "fast", guns = { "Inferno cannon" }, stands_on = { allied = "churchill", axis = "flakPanzer" },
    reinforcement = true,
    text = "A flame tank that can clear out a building in one go. When it's destroyed, its fuel tanks explode.",
  },
  taurox = {
    id = "taurox", nr = 6, army = "guard", name = "Taurox", cost = 26, hp = 280, armour = { front = 1, rear = 1 },
    pace = "fast", guns = { "Two autocannons" }, seats = 10, stands_on = { allied = "halfTrack", axis = "sdkfz" },
    reinforcement = true, text = "Carries ten soldiers over rough ground.",
  },
  hydra = {
    id = "hydra", nr = 7, army = "guard", name = "Hydra", cost = 42, hp = 380, armour = { front = 2, rear = 1 },
    pace = "steady", guns = { "Four autocannons" }, stands_on = { allied = "halfTrack", axis = "flakPanzer" },
    reinforcement = true, text = "An anti-aircraft tank.",
  },
  basilisk = {
    id = "basilisk", nr = 8, army = "guard", name = "Basilisk", cost = 50, hp = 350, armour = { front = 1, rear = 1 },
    pace = "slow", guns = { "Earthshaker cannon" }, stands_on = { allied = "priest", axis = "wespe" },
    reinforcement = true,
    text = "Heavy artillery that can hit the far end of the map if someone can see the target. It can't fire at anything close.",
  },
  centaur = {
    id = "centaur", nr = 9, army = "guard", name = "Centaur", cost = 18, hp = 200, armour = { front = 1, rear = 1 },
    pace = "fast", guns = { "Heavy stubber" }, seats = 5, stands_on = { allied = "weasel", axis = "kubel" },
    reinforcement = true, text = "Tows a field gun into position or carries five soldiers.",
  },
  rogal_dorn = {
    id = "rogal_dorn", nr = 10, army = "guard", name = "Rogal Dorn", cost = 85, hp = 950,
    armour = { front = 3, rear = 2 }, pace = "slow", guns = { "Twin battle cannon", "Melta guns" },
    stands_on = { allied = "sherman", axis = "tiger" }, reinforcement = true,
    text = "The heaviest tank you can get, because the Guard's bigger ones, the Baneblades, are all needed elsewhere on the Cordon.",
  },
  trukk = {
    id = "trukk", nr = 11, army = "orks", name = "Trukk", cost = 20, hp = 240, armour = { front = 1, rear = 0 },
    pace = "fast", guns = { "Big shoota" }, seats = 10, stands_on = { allied = "halfTrack", axis = "opel" },
    text = "Carries ten Boyz, who can shoot from the back. It doesn't always stop when you tell it to.",
  },
  deff_dread = {
    id = "deff_dread", nr = 12, army = "orks", name = "Deff Dread", cost = 35, hp = 450,
    armour = { front = 2, rear = 1 }, pace = "steady", guns = { "Two klaws", "Two big shootas" },
    stands_on = { allied = "greyHound", axis = "sdkfz222" }, text = "A walker. It has to get close to use its klaws.",
  },
  battlewagon = {
    id = "battlewagon", nr = 13, army = "orks", name = "Battlewagon", cost = 50, hp = 750,
    armour = { front = 3, rear = 1 }, pace = "slow", guns = { "Kannon", "Deff rolla" }, seats = 14,
    stands_on = { allied = "churchill", axis = "panther" },
    text = "Carries fourteen and drives over whatever is in front of it.",
  },
  warbiker = {
    id = "warbiker", nr = 14, army = "orks", name = "Warbiker", cost = 14, hp = 160, armour = { front = 0, rear = 0 },
    pace = "very fast", guns = { "Twin dakkaguns" }, stands_on = { allied = "jeep", axis = "kubel" },
    reinforcement = true, text = "They come in threes. They're hard to hit and hard to steer.",
  },
  killa_kan = {
    id = "killa_kan", nr = 15, army = "orks", name = "Killa Kan", cost = 20, hp = 260, armour = { front = 2, rear = 1 },
    pace = "steady", guns_choice = { "Grotzooka", "A saw" }, stands_on = { allied = "greyHound", axis = "sdkfz222" },
    reinforcement = true, text = "A small walker with a Grot driving it. He panics when the walker gets badly damaged.",
  },
  boom_buggy = {
    id = "boom_buggy", nr = 16, army = "orks", name = "Boom Buggy", cost = 30, hp = 220,
    armour = { front = 1, rear = 1 }, pace = "very fast", guns = { "Rokkits" },
    stands_on = { allied = "jeep", axis = "kubel" }, reinforcement = true,
    text = "Can shoot backwards while it drives away.",
  },
  deffkopta = {
    id = "deffkopta", nr = 17, army = "orks", name = "Deffkopta", cost = 24, hp = 180, armour = { front = 1, rear = 1 },
    pace = "flies", guns = { "Rokkits", "Big bomb" }, stands_on = { allied = "jeep", axis = "kubel" },
    reinforcement = true, text = "A small helicopter with rokkits and one big bomb.",
  },
  mek_gun = {
    id = "mek_gun", nr = 18, army = "orks", name = "Mek Gun", cost = 24, hp = 200, armour = { front = 1, rear = 0 },
    pace = "pushed", guns_choice = { "Zzap gun", "Bubblechukka", "Kannon" },
    stands_on = { allied = "m5", axis = "pak38" }, reinforcement = true,
    text = "A heavy gun that four Grots push around. With a zzap gun, the damage is different every shot.",
  },
  looted_wagon = {
    id = "looted_wagon", nr = 19, army = "orks", name = "Looted Wagon", cost = 45, hp = 550,
    armour = { front = 2, rear = 1 }, pace = "slow", guns = { "The captured tank's cannon" },
    stands_on = { allied = "sherman", axis = "panther" }, reinforcement = true,
    text = "A captured tank. What it looks like and which gun it has depend on who it was taken from.",
  },
  kill_rig = {
    id = "kill_rig", nr = 20, army = "orks", name = "Kill Rig", cost = 65, hp = 800, armour = { front = 2, rear = 2 },
    pace = "steady", guns = { "Wurrtower", "Saws", "A very large squig" },
    stands_on = { allied = "churchill", axis = "tiger" }, reinforcement = true,
    text = "A war wagon pulled by a giant squig, which bites anyone it can reach. The Wurrboy on top, an Ork psyker, shoots Waaagh! energy.",
  },
  carnifex = {
    id = "carnifex", nr = 21, army = "tyranids", name = "Carnifex", monster = true, cost = 40, hp = 600,
    armour = { front = 3, rear = 2 }, pace = "steady", guns = { "Crushing claws", "Bio-plasma" }, stands_on = "soldier",
    text = "Charges in a straight line, through soldiers, walls and light vehicles.",
  },
  tervigon = {
    id = "tervigon", nr = 22, army = "tyranids", name = "Tervigon", monster = true, cost = 48, hp = 800,
    armour = { front = 2, rear = 2 }, pace = "slow", guns = { "Stinger salvo" }, node = true, stands_on = "soldier",
    text = "A synapse creature that turns Biomass into new Termagants during the battle.",
  },
  exocrine = {
    id = "exocrine", nr = 23, army = "tyranids", name = "Exocrine", monster = true, cost = 42, hp = 550,
    armour = { front = 2, rear = 2 }, pace = "slow", guns = { "Bio-plasmic cannon" }, stands_on = "soldier",
    text = "Living artillery. It has to stop and dig itself in before it can fire.",
  },
  screamer_killer = {
    id = "screamer_killer", nr = 24, army = "tyranids", name = "Screamer-Killer", monster = true, cost = 46, hp = 620,
    armour = { front = 3, rear = 2 }, pace = "steady", guns = { "Talons", "Bio-plasma scream" }, stands_on = "soldier",
    reinforcement = true, text = "Its scream stops nearby enemies from moving for a moment.",
  },
  haruspex = {
    id = "haruspex", nr = 25, army = "tyranids", name = "Haruspex", monster = true, cost = 48, hp = 750,
    armour = { front = 2, rear = 2 }, pace = "steady", guns = { "Claws", "A tongue 200 long" }, stands_on = "soldier",
    reinforcement = true,
    text = "Swallows soldiers whole and heals each time. Its tongue can grab someone 200 pixels away.",
  },
  psychophage = {
    id = "psychophage", nr = 26, army = "tyranids", name = "Psychophage", monster = true, cost = 44, hp = 600,
    armour = { front = 2, rear = 1 }, pace = "fast", guns = { "Mouths" }, stands_on = "soldier", reinforcement = true,
    text = "Goes after psykers and officers, and spits out a cloud that protects the creatures around it.",
  },
  trygon = {
    id = "trygon", nr = 27, army = "tyranids", name = "Trygon", monster = true, cost = 54, hp = 700,
    armour = { front = 2, rear = 2 }, pace = "fast", guns = { "Talons", "Lightning" }, stands_on = "soldier",
    reinforcement = true, text = "Comes up out of the ground and leaves a tunnel that other creatures can use.",
  },
  maleceptor = {
    id = "maleceptor", nr = 28, army = "tyranids", name = "Maleceptor", monster = true, cost = 52, hp = 600,
    armour = { front = 2, rear = 2 }, pace = "slow", guns = { "Psychic energy" }, node = true, stands_on = "soldier",
    reinforcement = true, text = "A synapse creature that drains the health and then the morale of anyone near it.",
  },
  tyrannofex = {
    id = "tyrannofex", nr = 29, army = "tyranids", name = "Tyrannofex", monster = true, cost = 62, hp = 850,
    armour = { front = 3, rear = 3 }, pace = "very slow", guns = { "Rupture cannon" }, stands_on = "soldier",
    reinforcement = true, text = "Its cannon can destroy tanks.",
  },
  norn_emissary = {
    id = "norn_emissary", nr = 30, army = "tyranids", name = "Norn Emissary", monster = true, cost = 75, hp = 900,
    armour = { front = 3, rear = 3 }, pace = "steady", guns = { "Claws", "Tendrils" }, stands_on = "soldier",
    reinforcement = true,
    text = "You give it one enemy to kill or one place to hold, and it's far stronger while it's doing that.",
  },
}
