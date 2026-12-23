-- Support cards. Generated: don't edit it by hand.
return {
  mortar_barrage = {
    id = "mortar_barrage", nr = 1, army = "guard", name = "Mortar Barrage", price = 2, cools = 40,
    text = "Six light shells.", route = "artillery with a mortar explosion",
  },
  basilisk = {
    id = "basilisk", nr = 2, army = "guard", name = "Basilisk", price = 5, cools = 90,
    text = "Two very large shells from a gun that's far behind the lines. Anyone who survives is slowed down for ten seconds.",
    route = "artillery, buff on blast",
  },
  smoke_screen = {
    id = "smoke_screen", nr = 3, army = "guard", name = "Smoke Screen", price = 1, cools = 45,
    text = "A line of smoke.", route = "smoke ordnance",
  },
  munitorum_drop = {
    id = "munitorum_drop", nr = 4, army = "guard", name = "Munitorum Drop", price = 2, cools = 80,
    text = "A crate with medicine, grenades and melta charges.", route = "drop",
  },
  valkyrie = {
    id = "valkyrie", nr = 5, army = "guard", name = "Valkyrie", price = 6, cools = 150,
    text = "An aircraft that lands five Scions. It can be shot down on the way in.", route = "lands",
  },
  lightning_strike = {
    id = "lightning_strike", nr = 6, army = "guard", name = "Lightning Strike", price = 4, cools = 90,
    text = "A plane strafes along a street.", route = "airstrike",
  },
  lobba = {
    id = "lobba", nr = 7, army = "orks", name = "Lobba", price = 2, cools = 35,
    text = "Five shells that land somewhere near the spot you picked.", route = "artillery, wide spread",
  },
  more_boyz = {
    id = "more_boyz", nr = 8, army = "orks", name = "More Boyz", price = 3, cools = 60,
    text = "A Trukk brings ten Boyz, who join the nearest mob or start their own.", route = "vehicle with dismounts",
  },
  dakkajet = {
    id = "dakkajet", nr = 9, army = "orks", name = "Dakkajet", price = 4, cools = 80,
    text = "A plane strafes a line on the map, but it doesn't always hit the line you picked.", route = "airstrike",
  },
  burna_bommer = {
    id = "burna_bommer", nr = 10, army = "orks", name = "Burna-bommer", price = 5, cools = 100,
    text = "Sets a whole street on fire.", route = "airstrike with fire",
  },
  scrap_heap = {
    id = "scrap_heap", nr = 11, army = "orks", name = "Scrap Heap", price = 1, cools = 40,
    text = "Drops a pile of scrap that you can use as cover. It hurts anyone it lands on.",
    route = "place with an explosion",
  },
  rokkit_barrage = {
    id = "rokkit_barrage", nr = 12, army = "orks", name = "Rokkit Barrage", price = 3, cools = 70,
    text = "A lot of rokkits that each pick their own target.", route = "guided ordnance, low turn_rate",
  },
  spore_mines = {
    id = "spore_mines", nr = 13, army = "tyranids", name = "Spore Mines", price = 2, cools = 40,
    text = "Four mines float over an area and drop on the nearest enemies.", route = "loiter",
  },
  spore_cloud = {
    id = "spore_cloud", nr = 14, army = "tyranids", name = "Spore Cloud", price = 1, cools = 45,
    text = "A green cloud that hides the swarm.", route = "smoke ordnance, green",
  },
  endless_swarm = {
    id = "endless_swarm", nr = 15, army = "tyranids", name = "Endless Swarm", price = 3, cools = 50,
    text = "Eight Gaunts climb out of the ground near a node.", route = "Spawns",
  },
  tyrannocyte = {
    id = "tyrannocyte", nr = 16, army = "tyranids", name = "Tyrannocyte", price = 5, cools = 120,
    text = "A living pod that lands with one large creature or ten small ones inside.", route = "lands, no hover",
  },
  harpy = {
    id = "harpy", nr = 17, army = "tyranids", name = "Harpy", price = 4, cools = 90,
    text = "A flying creature that fires along a line. Its screech pins people.", route = "airstrike",
  },
  capillary_growth = {
    id = "capillary_growth", nr = 18, army = "tyranids", name = "Capillary Growth", price = 2, cools = 80,
    text = "Covers an area with living tendrils that slow enemies and heal the swarm.", route = "place with an aura",
  },
  creeping_barrage = {
    id = "creeping_barrage", nr = 19, army = "guard", name = "Creeping Barrage", price = 4, cools = 90,
    reinforcement = true,
    text = "A line of shells that moves across the map at walking pace, so your troops can follow behind it.",
    route = "artillery, spots moved",
  },
  flare_shells = {
    id = "flare_shells", nr = 20, army = "guard", name = "Flare Shells", price = 1, cools = 40, reinforcement = true,
    text = "Lights up an area for 30 seconds. Nothing in it can stay hidden.", route = "fire light, reveal",
  },
  scattered_mines = {
    id = "scattered_mines", nr = 21, army = "guard", name = "Scattered Mines", price = 3, cools = 80,
    reinforcement = true, text = "Drops mines across one lane. Your own troops can see where they are.",
    route = "drop, mine",
  },
  reserve_section = {
    id = "reserve_section", nr = 22, army = "guard", name = "Reserve Section", price = 4, cools = 75,
    reinforcement = true, text = "A Sergeant and eight Cadians walk on from your edge of the map.", route = "reinforce",
  },
  hunter_killer_strike = {
    id = "hunter_killer_strike", nr = 23, army = "guard", name = "Hunter-Killer Strike", price = 3, cools = 60,
    reinforcement = true, text = "A missile that goes for the heaviest vehicle or monster near the spot you pick.",
    route = "guided",
  },
  field_works = {
    id = "field_works", nr = 24, army = "guard", name = "Field Works", price = 2, cools = 60, reinforcement = true,
    text = "Puts up sandbags and wire along a line you draw.", route = "place",
  },
  medevac_flight = {
    id = "medevac_flight", nr = 25, army = "guard", name = "Medevac Flight", price = 3, cools = 90,
    reinforcement = true,
    text = "Picks up your downed soldiers. They survive, but they're out for the rest of the battle.",
    route = "lands, heal",
  },
  orbital_lance = {
    id = "orbital_lance", nr = 26, army = "guard", name = "Orbital Lance", price = 8, once = true, reinforcement = true,
    text = "A beam from a ship in orbit. It takes ten seconds to fire, and everyone can see where it's going to hit.",
    route = "custom beam, artillery",
  },
  rok_drop = {
    id = "rok_drop", nr = 27, army = "orks", name = "Rok Drop", price = 6, cools = 120, reinforcement = true,
    text = "Drops an asteroid on the map. Sometimes there's a mob inside it.", route = "artillery, spawn",
  },
  grot_bomb = {
    id = "grot_bomb", nr = 28, army = "orks", name = "Grot Bomb", price = 3, cools = 60, reinforcement = true,
    text = "A flying bomb with a Grot steering it.", route = "guided",
  },
  squigs_away = {
    id = "squigs_away", nr = 29, army = "orks", name = "Squigs Away", price = 2, cools = 45, reinforcement = true,
    text = "Throws a crate of angry squigs onto the map.", route = "drop, spawn",
  },
  drum_krew = {
    id = "drum_krew", nr = 30, army = "orks", name = "Drum Krew", price = 2, cools = 60, reinforcement = true,
    text = "Three drummers. As long as they're alive, the Waaagh! bar keeps filling.", route = "place, aura",
  },
  looted_shell = {
    id = "looted_shell", nr = 31, army = "orks", name = "Looted Shell", price = 1, cools = 30, reinforcement = true,
    text = "One random shell. It can be gas, smoke, fire or a dud.", route = "random ordnance",
  },
  tellyporta = {
    id = "tellyporta", nr = 32, army = "orks", name = "Tellyporta", price = 5, cools = 100, reinforcement = true,
    text = "Teleports a mob to somewhere near the spot you click.", route = "custom",
  },
  stikkbomb_rain = {
    id = "stikkbomb_rain", nr = 33, army = "orks", name = "Stikkbomb Rain", price = 2, cools = 40, reinforcement = true,
    text = "Thirty stikkbombs spread over a wide area.", route = "artillery, frag",
  },
  fungus_beer = {
    id = "fungus_beer", nr = 34, army = "orks", name = "Fungus Beer", price = 2, cools = 70, reinforcement = true,
    text = "Heals a mob and resets its itch, but they can't shoot straight for a while.", route = "buff",
  },
  sporocyst = {
    id = "sporocyst", nr = 35, army = "tyranids", name = "Sporocyst", price = 4, cools = 100, reinforcement = true,
    text = "Grows a pod that shoots at enemies and releases spore mines.", route = "place, spawn",
  },
  acid_rain = {
    id = "acid_rain", nr = 36, army = "tyranids", name = "Acid Rain", price = 3, cools = 70, reinforcement = true,
    text = "Ten seconds of acid that takes a point of armour off everything it touches. Vehicles stay like that until they're repaired.",
    route = "artillery, buff",
  },
  tunnel_swarm = {
    id = "tunnel_swarm", nr = 37, army = "tyranids", name = "Tunnel Swarm", price = 4, cools = 80, reinforcement = true,
    text = "One brood goes underground and comes up somewhere else.", route = "custom",
  },
  hive_crone = {
    id = "hive_crone", nr = 38, army = "tyranids", name = "Hive Crone", price = 5, cools = 100, reinforcement = true,
    text = "A flying creature that sprays acid along a street and attacks enemy aircraft.", route = "airstrike",
  },
  psychic_static = {
    id = "psychic_static", nr = 39, army = "tyranids", name = "Psychic Static", price = 3, cools = 90,
    reinforcement = true, text = "The enemy can't use support cards for 20 seconds.", route = "blocks",
  },
  regeneration = {
    id = "regeneration", nr = 40, army = "tyranids", name = "Regeneration", price = 2, cools = 60, reinforcement = true,
    text = "Everything close to one of your synapse creatures heals a third of its health.", route = "aura",
  },
  mimic_call = {
    id = "mimic_call", nr = 41, army = "tyranids", name = "Mimic Call", price = 2, cools = 60, reinforcement = true,
    text = "A fake call for help. The enemy sends its reserves to it.", route = "custom",
  },
  adrenal_bloom = {
    id = "adrenal_bloom", nr = 42, army = "tyranids", name = "Adrenal Bloom", price = 3, cools = 70,
    reinforcement = true,
    text = "One of your broods can't be pinned, slowed down or killed for ten seconds. After that it dies.",
    route = "buff",
  },
}
