-- The thirteen places and their sites. Generated: don't edit it by hand.
return {
  vesper_ix = {
    id = "vesper_ix", nr = 1, name = "Vesper IX", system = "vesper",
    text = "A port city that used to have 400,000 people. Most of them left on the first ships after the invasion, and the ones who couldn't pay are still here. Some of them are ready to fight, so you get new recruits if you hold Vesper.",
    sites = {
      customs_row = {
        id = "customs_row", nr = 1, name = "Customs Row", text = "Warehouses full of cargo nobody has claimed.",
        gives = "Selling the cargo earns you a little money every turn, and you find one random piece of equipment in every act.",
        maps = { "customs_sheds" }, battles = { "retrieve", "scavenge", "hold_the_line" },
      },
      the_lower_habs = {
        id = "the_lower_habs", nr = 2, name = "The Lower Habs",
        text = "Housing for forty thousand people. Most of it is empty now.",
        gives = "The recruits you get on Vesper come from here, so you don't get any without it.",
        maps = { "hab_ruins", "undercity" }, battles = { "street_by_street", "count_the_living", "infiltration" },
      },
      relay_hill = {
        id = "relay_hill", nr = 3, name = "Relay Hill",
        text = "The vox mast that all of Vesper's communications go through.",
        gives = "You can hear what the enemy is planning, so you see its targets a turn earlier. Without the mast you get The Signal Is Loud condition on Vesper, which halves the reach of officers' Orders.",
        maps = { "relay_hill" }, battles = { "hold_the_line", "sabotage", "power_struggle" },
      },
      the_long_stair = {
        id = "the_long_stair", nr = 4, name = "The Long Stair",
        text = "The main part of the city, built on six levels up the side of a cliff.",
        gives = "Your reserves reach any site on Vesper sooner. You also get the lifts to the docks and the port's big guns, which are both at the top.",
        maps = { "hive_stair" }, battles = { "breakthrough", "rearguard", "siege" },
      },
      berth_nineteen = {
        id = "berth_nineteen", nr = 5, name = "Berth Nineteen", text = "The dock for the heaviest barges.",
        gives = "Vehicles cost less to bring to other worlds, because this is the only dock on Vesper that can take tanks.",
        maps = { "harbour_floor", "boarding_bays" }, battles = { "reconnaissance", "boarding_action", "hunt" },
      },
      the_sump = {
        id = "the_sump", nr = 6, name = "The Sump", text = "The drains and tunnels under the city.",
        gives = "You get the city's emergency food, and you can attack any other site in the city through the tunnels. If the enemy has the Sump, it can attack you from below.",
        maps = { "undercity" }, battles = { "infestation", "lost_patrols", "seal" },
      },
    },
  },
  bridle = {
    id = "bridle", nr = 2, name = "Bridle", system = "vesper",
    text = "A prison moon. The prisoners broke stone for the Cordon, the ring of fortresses around the war zone, until the Orks arrived. It's still the only prison in the three systems, so everyone who takes prisoners brings them here. If you take it, you free any of your soldiers who are locked up there.",
    sites = {
      quarry_nine = {
        id = "quarry_nine", nr = 1, name = "Quarry Nine", text = "The deepest of the quarries, dug by prisoners.",
        gives = "You get one free Demolition Satchel in every battle, made from the blasting charges that are stored here.",
        maps = { "prison_terraces" }, battles = { "assault_the_line", "ambush", "battery" },
      },
      the_cage_line = {
        id = "the_cage_line", nr = 2, name = "The Cage Line",
        text = "The railway used to move prisoners around in cages.",
        gives = "Soldiers you rescue are ready to fight a turn sooner. Everyone who's brought to Bridle comes along this line.",
        maps = { "prison_terraces", "cell_blocks" }, battles = { "rescue", "convoy", "pursuit" },
      },
      block_omega = {
        id = "block_omega", nr = 3, name = "Block Omega",
        text = "The high-security block. The wardens never told anyone who was kept there.",
        gives = "Prisoners and supplies that you keep here can't be attacked while you hold the rest of the prison.",
        maps = { "cell_blocks" }, battles = { "boarding_action", "seal", "hunt" },
      },
      the_lift = {
        id = "the_lift", nr = 4, name = "The Lift", text = "A platform on chains that goes a mile down into the mine.",
        gives = "Your vehicles are repaired faster, because there's still metal in the mine. You can also reach the Warren from here.",
        maps = { "pit_head" }, battles = { "sabotage", "hold_the_breach", "demolition" },
      },
      wardens_keep = {
        id = "wardens_keep", nr = 5, name = "Wardens' Keep",
        text = "The wardens' fortress on the high ground above the cells.",
        gives = "You get the weapons in the armoury, which is full. The prison ships also land here, and your troops can use their private gate at Pilgrim Anchorage.",
        maps = { "cathedral_close", "prison_terraces" },
        battles = { "storm_the_stronghold", "last_stand", "decapitation" },
      },
      the_warren = {
        id = "the_warren", nr = 6, name = "The Warren",
        text = "Tunnels that prisoners dug to escape. They aren't on any of the prison's plans.",
        gives = "You can attack any other site on Bridle through the tunnels, and the enemy doesn't know where they come up.",
        maps = { "catacombs", "undercity" }, battles = { "infestation", "lost_patrols", "root_the_towers" },
      },
    },
  },
  gants_furnace = {
    id = "gants_furnace", nr = 3, name = "Gant's Furnace", system = "vesper",
    text = "A moon covered in ash, where promethium, the Imperium's fuel, is refined. Every ship and tank in the three systems runs on fuel from here, so all three armies need it. If you hold it, your vehicles cost less and never run out of fuel.",
    sites = {
      tank_farm_six = {
        id = "tank_farm_six", nr = 1, name = "Tank Farm Six", text = "A huge fuel store in thin steel tanks.",
        gives = "Every vehicle in your force costs less as long as you have it. If it burns, every army's vehicles are short of fuel for five turns.",
        maps = { "tank_farm" }, battles = { "convoy", "sabotage", "burn_the_fields" },
      },
      the_causeway = {
        id = "the_causeway", nr = 2, name = "The Causeway", text = "The only road across the moon. It's falling apart.",
        gives = "All the fuel leaves the moon on this road, so you decide which of the armies gets any.",
        maps = { "refinery_road" }, battles = { "tank_column", "supply_war", "race" },
      },
      flare_field = {
        id = "flare_field", nr = 3, name = "Flare Field", text = "Where the refineries burn off their waste gas.",
        gives = "You can turn the flares off, which makes the whole moon dark. That way you decide which battles here are fought at night.",
        maps = { "flare_field" }, battles = { "night_watch", "clash_of_armour", "infiltration" },
      },
      pump_house_ansel = {
        id = "pump_house_ansel", nr = 4, name = "Pump House Ansel",
        text = "The three big pumps that keep the refineries going.",
        gives = "You have fuel for your ships. No ship can leave the three systems without it, so all three armies need the pumps.",
        maps = { "foundry_floor" }, battles = { "power_struggle", "hold_the_line", "demolition" },
      },
      the_ash_villages = {
        id = "the_ash_villages", nr = 5, name = "The Ash Villages",
        text = "Workers' villages, buried up to the windows in ash.",
        gives = "You get engineers, because the people here know how to repair anything. If you play the Orks you get Meks, who come to learn from them.",
        maps = { "hab_ruins", "rad_flats" }, battles = { "rescue", "pursuit", "consume" },
      },
      gants_chair = {
        id = "gants_chair", nr = 6, name = "Gant's Chair",
        text = "The palace of the baron who owns the moon, built on legs above the ash.",
        gives = "The money he left behind when he fled pays for one free support card a turn. You can also use his landing pad, the only one on the moon that isn't under fire.",
        maps = { "assembly_hall", "cathedral_close" }, battles = { "storm_the_stronghold", "decapitation", "loot_run" },
      },
    },
  },
  saint_orlans_rest = {
    id = "saint_orlans_rest", nr = 4, name = "Saint Orlan's Rest", system = "vesper",
    text = "A cemetery world, where the Imperium buries the dead of all its wars in this part of space. Pilgrims have left gifts here for centuries. The Tyranids want the bodies as food. Holding it gives you one more support card in every battle.",
    sites = {
      the_ninth_rows = {
        id = "the_ninth_rows", nr = 1, name = "The Ninth Rows", text = "Nine million graves in straight rows.",
        gives = "The priests embalm everyone they bury, so nine million bodies are still whole. They'd feed the Tyranids for the rest of the war. Any other army holds this site to stop that.",
        maps = { "grave_field" }, battles = { "night_watch", "rearguard", "consume" },
      },
      pit_chapel = {
        id = "pit_chapel", nr = 2, name = "Pit Chapel",
        text = "A church built downwards into the ground, with the crypts below its lowest floor.",
        gives = "You can close the crypts, and then nobody can attack this world from below. If you play the Tyranids, you can open them and feed there.",
        maps = { "catacombs", "cathedral_close" }, battles = { "seal", "infestation", "trench_raid" },
      },
      the_pilgrim_road = {
        id = "the_pilgrim_road", nr = 3, name = "The Pilgrim Road",
        text = "Two hundred miles of road with a shrine at every mile.",
        gives = "The pilgrims who walk along it pay you for protecting them. The road also connects all the other sites, so your troops can help each other.",
        maps = { "refinery_road", "grave_field" }, battles = { "convoy", "fighting_withdrawal", "rescue" },
      },
      orlans_basilica = {
        id = "orlans_basilica", nr = 4, name = "Orlan's Basilica",
        text = "The church where the saint's left hand is kept. The Sisters who guarded it were sent to the Cordon and haven't come back.",
        gives = "Everyone who fights near it has more morale, and Tyranid synapse reaches less far. The choir sings day and night and thousands of pilgrims pray with it, and that much faith weakens the link between synapse creatures and their broods.",
        maps = { "cathedral_close" }, battles = { "siege", "retrieve", "hold_the_order" },
      },
      the_gardens = {
        id = "the_gardens", nr = 5, name = "The Gardens", text = "Avenues of dead trees.",
        gives = "You can hide a large force here, and nowhere else on this world. The next site you attack from here doesn't see you coming.",
        maps = { "grave_field", "temple_clearing" }, battles = { "hunt", "ambush", "vanguard" },
      },
      gravediggers_town = {
        id = "gravediggers_town", nr = 6, name = "Gravediggers' Town",
        text = "The town where the gravediggers live with their families.",
        gives = "They know where all the tunnels are, so they warn you before an enemy attacks from below on this world.",
        maps = { "hab_ruins" }, battles = { "count_the_living", "street_by_street", "birth" },
      },
    },
  },
  pilgrim_anchorage = {
    id = "pilgrim_anchorage", nr = 5, name = "Pilgrim Anchorage", system = "vesper",
    text = "The docks in orbit above Vesper. Most large ships can't land on a planet, so nearly everything is loaded here. Since the Navy mined the other routes, it's also the only way out of the three systems. Holding most of it lets you bring reserves from anywhere.",
    sites = {
      the_long_deck = {
        id = "the_long_deck", nr = 1, name = "The Long Deck", text = "Two miles of open steel deck.",
        gives = "You decide which ships leave first, because every ship has to be loaded here.",
        maps = { "anchorage_deck" }, battles = { "breakthrough", "crossing", "race" },
      },
      clamps_one_and_two = {
        id = "clamps_one_and_two", nr = 2, name = "Clamps One and Two",
        text = "The clamps that hold a docked ship in place. Both have to be released at the same time.",
        gives = "No ship can leave if you don't want it to.", maps = { "boarding_bays" },
        battles = { "hold_the_breach", "demolition", "hold_the_line" },
      },
      the_spine = {
        id = "the_spine", nr = 3, name = "The Spine", text = "The main corridor through the station.",
        gives = "You can reach every other part of the station from here, and close the doors behind you so the enemy can't follow.",
        maps = { "warship", "ships_spine" }, battles = { "boarding_action", "rearguard", "pursuit" },
      },
      gate_seven = {
        id = "gate_seven", nr = 4, name = "Gate Seven",
        text = "The departure gate, packed with people trying to leave.",
        gives = "A thousand more people arrive every few turns. You get recruits and news about the enemy from them, but also trouble.",
        maps = { "anchorage_deck", "boarding_bays" }, battles = { "evacuation", "rescue", "hold_the_order" },
      },
      fuel_ring = {
        id = "fuel_ring", nr = 5, name = "Fuel Ring",
        text = "Narrow, freezing tunnels around the station's fuel tanks.",
        gives = "Your ships and aircraft are ready sooner. If one of the tanks is hit, the explosion destroys a quarter of the station.",
        maps = { "ships_spine", "tank_farm" }, battles = { "sabotage", "trench_raid", "infiltration" },
      },
      the_door = {
        id = "the_door", nr = 6, name = "The Door", text = "The largest airlock in the system.",
        gives = "Your ships can leave the three systems. There's only one route without mines, and ships are given the chart for it in the dock behind this door.",
        maps = { "boarding_bays", "anchorage_deck" },
        battles = { "storm_the_stronghold", "build_it_bigger", "last_stand" },
      },
    },
  },
  harrows_tithe = {
    id = "harrows_tithe", nr = 6, name = "Harrow's Tithe", system = "calder",
    text = "Flooded farmland that feeds three systems. This year's harvest has just come in, so there's more food here now than at any other time of the year. Holding it feeds your army, and your wounded recover a turn sooner. If the swarm holds it, it grows twice as fast.",
    sites = {
      the_grain_sea = {
        id = "the_grain_sea", nr = 1, name = "The Grain Sea", text = "Grain fields that go on for hundreds of miles.",
        gives = "You earn money from the harvest, and you can hide an army in the last fields that haven't been cut.",
        maps = { "grain_sea" }, battles = { "ambush", "pursuit", "meeting_engagement" },
      },
      silo_row = {
        id = "silo_row", nr = 2, name = "Silo Row",
        text = "Twelve grain silos next to the railway, with a year's food for three systems in them.",
        gives = "Your army doesn't go hungry. If the silos blow up, every army does.", maps = { "silo_row" },
        battles = { "hold_the_line", "burn_the_fields", "battery" },
      },
      the_dykes = {
        id = "the_dykes", nr = 3, name = "The Dykes", text = "The walls that keep the water out of the fields.",
        gives = "You can open them and flood any other site on Harrow's Tithe, including the ones you hold.",
        maps = { "drowned_fields" }, battles = { "bridgehead", "demolition", "crossing" },
      },
      tithe_station = {
        id = "tithe_station", nr = 4, name = "Tithe Station", text = "Where the harvest is counted and shipped out.",
        gives = "You can move troops to another world faster than from anywhere else here, because grain ships still take off from the station.",
        maps = { "silo_row", "customs_sheds" }, battles = { "scavenge", "loot_run", "supply_war" },
      },
      harrow_town = {
        id = "harrow_town", nr = 5, name = "Harrow Town",
        text = "A small farming town with a church and its own militia.",
        gives = "You get the only bridge to Silo Row and the help of the militia, sixty people with rifles who know every ditch.",
        maps = { "hab_ruins" }, battles = { "street_by_street", "last_stand", "rescue" },
      },
      the_slaughter_yards = {
        id = "the_slaughter_yards", nr = 6, name = "The Slaughter Yards", text = "Cattle pens and slaughterhouses.",
        gives = "Your wounded get meat, so they recover sooner. If you play the Tyranids, you use the yards to turn people into food.",
        maps = { "assembly_hall", "cell_blocks" }, battles = { "consume", "hunt", "infestation" },
      },
    },
  },
  calders_thirst = {
    id = "calders_thirst", nr = 7, name = "Calder's Thirst", system = "calder",
    text = "A desert world. The ore lies in a thin layer under the sand, so the mining city has to keep moving to scrape it up. Holding this world earns you more money every turn.",
    sites = {
      the_wells = {
        id = "the_wells", nr = 1, name = "The Wells", text = "Nine wells, the only water for hundreds of miles.",
        gives = "The enemy's troops on this world start every battle tired, because you have the water.",
        maps = { "dune_sea" }, battles = { "power_struggle", "siege", "hold_the_order" },
      },
      crawler_city = {
        id = "crawler_city", nr = 2, name = "Crawler City",
        text = "The moving city, with forty thousand people on board.",
        gives = "You earn money from the ore, because the city mines most of it. You also decide where it drives, so you can move it next to any other site here.",
        maps = { "assembly_hall", "hive_stair" },
        battles = { "boarding_action", "storm_the_stronghold", "decapitation" },
      },
      the_tracks = {
        id = "the_tracks", nr = 3, name = "The Tracks", text = "The trenches the city leaves behind it.",
        gives = "Your troops can use them as cover, and there's no other cover for a hundred miles. They also show you where the city is going next.",
        maps = { "crawler_tracks" }, battles = { "ambush", "tank_column", "walked_into_it" },
      },
      glass_flats = {
        id = "glass_flats", nr = 4, name = "Glass Flats",
        text = "Desert that was melted into glass by a weapon long ago.",
        gives = "Your aircraft and artillery are cheaper in battles on this world, because you can see for miles from here.",
        maps = { "rad_flats", "bare_rock" }, battles = { "clash_of_armour", "crossing", "race" },
      },
      red_cathedral = {
        id = "red_cathedral", nr = 5, name = "Red Cathedral",
        text = "A rock shaped like a cathedral. The locals hold services in it.",
        gives = "If you protect the rock, they guide your troops and don't tell the enemy where you are.",
        maps = { "temple_clearing", "cathedral_close" }, battles = { "assault_the_line", "relief", "hunt" },
      },
      last_pump = {
        id = "last_pump", nr = 6, name = "Last Pump",
        text = "The pumping station at the far end of the water pipeline.",
        gives = "You can fill your ships' water tanks. The mining city also has to stop here when its own water runs out, so you know where to catch it.",
        maps = { "dune_sea", "tank_farm" }, battles = { "last_stand", "convoy", "retrieve" },
      },
    },
  },
  whitewake = {
    id = "whitewake", nr = 8, name = "Whitewake", system = "calder",
    text = "An ice world at the edge of the system. Its beacon guides ships in, and its listening station hears everything that's sent between the three systems. If you hold it, you can see one of a battle's three conditions before you choose that battle.",
    sites = {
      station_cold_ear = {
        id = "station_cold_ear", nr = 1, name = "Station Cold Ear",
        text = "A listening station with forty dishes. One of them still works.",
        gives = "You know one of your enemy's support cards before each battle, because the station hears everything that's sent by vox. The crew has orders not to say what it was built to listen for.",
        maps = { "listening_post" }, battles = { "sabotage", "hold_the_line", "reconnaissance" },
      },
      hook_harbour = {
        id = "hook_harbour", nr = 2, name = "Hook Harbour",
        text = "A harbour where six grain ships were frozen in before they could leave.",
        gives = "You can break the ships out of the ice and use them. They're the largest ones left that were built to land, and most can still fly.",
        maps = { "frozen_harbour" }, battles = { "evacuation", "boarding_action", "scavenge" },
      },
      the_blue_steps = {
        id = "the_blue_steps", nr = 3, name = "The Blue Steps", text = "A glacier with climbing ropes fixed to it.",
        gives = "You can see the whole coast from the top, so you know about every landing on Whitewake.",
        maps = { "glacier_steps" }, battles = { "assault_the_line", "bridgehead", "fighting_withdrawal" },
      },
      under_ice = {
        id = "under_ice", nr = 4, name = "Under-Ice",
        text = "A town that hangs from the underside of the ice. The people there farm fish and algae, and none of the armies has paid any attention to them.",
        gives = "Your troops can move between the other sites without being seen.", maps = { "undercity", "catacombs" },
        battles = { "infiltration", "seal", "lost_patrols" },
      },
      the_lead = {
        id = "the_lead", nr = 5, name = "The Lead",
        text = "A stretch of open water that keeps freezing over and breaking up.",
        gives = "You decide who gets supplies on Whitewake. Supply ships can only land here, when the water is open.",
        maps = { "frozen_harbour" }, battles = { "crossing", "pursuit", "rescue" },
      },
      widows_light = {
        id = "widows_light", nr = 6, name = "Widow's Light", text = "The beacon that guides ships in to land.",
        gives = "Your reinforcements from outside the three systems can find their way in. The Tyranids' Shadow in the Warp hides the Astronomican, the beacon that ships normally steer by. If you turn this light off, nobody gets reinforcements, and that includes you.",
        maps = { "listening_post", "relay_hill" }, battles = { "night_watch", "siege", "hunt" },
      },
    },
  },
  anvil_secundus = {
    id = "anvil_secundus", nr = 9, name = "Anvil Secundus", system = "hollin",
    text = "A small forge world that built tanks for the Cordon. Most of its tech-priests were called away to Sigma-Ulstari, a much larger forge world, when the war reached it. They sealed the archive, left the machines running and meant to come back. Holding it lets you bring one more vehicle to any battle.",
    sites = {
      line_forty = {
        id = "line_forty", nr = 1, name = "Line Forty",
        text = "A production line that's still building tanks with nobody in charge of it.",
        gives = "You get a free tank every few turns, and each one has a fault.", maps = { "assembly_hall" },
        battles = { "clash_of_armour", "hold_the_line", "build_it_bigger" },
      },
      the_pour = {
        id = "the_pour", nr = 2, name = "The Pour", text = "The foundry, where the molten iron is poured.",
        gives = "Your equipment is cheaper, because weapons are made here, and you can have broken pieces repaired.",
        maps = { "foundry_floor" }, battles = { "crossing", "demolition", "power_struggle" },
      },
      slagside = {
        id = "slagside", nr = 3, name = "Slagside", text = "A slum built out of the forge's scrap.",
        gives = "The people who live here used to work in the forge, and they sell you forbidden weapons that you can't get anywhere else.",
        maps = { "hab_ruins", "rad_flats" }, battles = { "street_by_street", "count_the_living", "loot_run" },
      },
      the_data_crypt = {
        id = "the_data_crypt", nr = 4, name = "The Data Crypt",
        text = "An underground archive with plans of every ship and building that was ever made here.",
        gives = "You know the layout before you attack a stronghold or board a ship.",
        maps = { "catacombs", "cell_blocks" }, battles = { "retrieve", "boarding_action", "trench_raid" },
      },
      proving_ground = {
        id = "proving_ground", nr = 5, name = "Proving Ground", text = "The range where the forge tests its guns.",
        gives = "Your artillery does more damage, because your gunners can practise here.",
        maps = { "rad_flats", "dune_sea" }, battles = { "battery", "assault_the_line", "the_big_push" },
      },
      magos_orrins_door = {
        id = "magos_orrins_door", nr = 6, name = "Magos Orrin's Door",
        text = "The sealed workshop of a tech-priest who refuses to come out.",
        gives = "You can buy things from him through the letterbox, and he has the best workshop in the system. If you get the door open, you can have one of his inventions.",
        maps = { "cathedral_close", "assembly_hall" }, battles = { "storm_the_stronghold", "siege", "relief" },
      },
    },
  },
  thornmere = {
    id = "thornmere", nr = 10, name = "Thornmere", system = "hollin",
    text = "A jungle world where even the plants are dangerous. Some of them are what the Imperium makes its medicine from, so there has been a regiment here for as long as anyone can remember. Holding it gets you local guides, so you can choose where your force starts in a battle.",
    sites = {
      the_delta = {
        id = "the_delta", nr = 1, name = "The Delta", text = "A river delta with about a hundred islands.",
        gives = "Your army doesn't run out of food or medicine. Every animal on this world comes here to drink, and medicine plants grow on the islands.",
        maps = { "jungle_delta" }, battles = { "bridgehead", "crossing", "lost_patrols" },
      },
      kettle_trail = {
        id = "kettle_trail", nr = 2, name = "Kettle Trail",
        text = "A road through the jungle. The regiment that built it has to keep repairing it.",
        gives = "You can bring tanks to battles on Thornmere. Without the road, nothing heavier than a Sentinel (a light walker) gets through.",
        maps = { "canopy_trail" }, battles = { "convoy", "walked_into_it", "tank_column" },
      },
      the_green_temple = {
        id = "the_green_temple", nr = 3, name = "The Green Temple",
        text = "A building older than the Imperium. A machine is still running inside, and it gives people nightmares, so the regiment that camped here has asked to be moved.",
        gives = "Psychic powers are stronger near it, and more dangerous when they go wrong. The walls are made of blackstone, which can push the warp away or draw it in, and this stone draws it in.",
        maps = { "temple_clearing" }, battles = { "retrieve", "three_way_war", "hunt" },
      },
      camp_mercy = {
        id = "camp_mercy", nr = 4, name = "Camp Mercy", text = "A field hospital built on stilts.",
        gives = "The doctors treat anybody and don't ask questions. Your wounded recover in half the time.",
        maps = { "jungle_delta", "hab_ruins" }, battles = { "evacuation", "last_stand", "rescue" },
      },
      the_burn = {
        id = "the_burn", nr = 5, name = "The Burn",
        text = "A piece of jungle that was burned down and is growing back.",
        gives = "Your aircraft can land on Thornmere. This is the only open ground, so they can't land anywhere else.",
        maps = { "flare_field", "temple_clearing" }, battles = { "meeting_engagement", "consume", "root_the_towers" },
      },
      listening_tree = {
        id = "listening_tree", nr = 6, name = "Listening Tree",
        text = "A vox mast hidden in a giant tree, surrounded by traps.",
        gives = "You hear what's being said on every vox in the jungle, so nobody can ambush you on Thornmere.",
        maps = { "canopy_trail", "relay_hill" }, battles = { "sabotage", "infiltration", "ambush" },
      },
    },
  },
  lament = {
    id = "lament", nr = 11, name = "Lament", system = "hollin",
    text = "This world was called Hollin's Hope until eleven years ago, when the Tyranids ate it. The hive ships were gone before the swarm had finished, so the towers and pools that fed them are still here. The Imperium has taken it off its maps, and nobody is allowed to come here. You can't hold any of its sites after a battle, but every battle you win here teaches you more about how the swarm works, so you do more damage to Tyranids afterwards. If you play the Tyranids, you can use the pools and towers that are left.",
    sites = {
      where_the_city_was = {
        id = "where_the_city_was", nr = 1, name = "Where the City Was",
        text = "The foundations of a city. Nothing else is left of it.",
        gives = "You learn which of your sites the swarm goes for next, because you can see here how it took a city of a million people.",
        maps = { "bare_rock", "feeding_ground" }, battles = { "reconnaissance", "fighting_withdrawal", "drown_them" },
      },
      the_towers = {
        id = "the_towers", nr = 2, name = "The Towers",
        text = "Living towers the swarm grew to pump what it had eaten up to its ships.",
        gives = "They still work. If you cut one down, you learn how the swarm's creatures signal to each other, and that adds to the damage you do to Tyranids.",
        maps = { "feeding_ground" }, battles = { "sabotage", "root_the_towers", "demolition" },
      },
      the_last_lit_window = {
        id = "the_last_lit_window", nr = 3, name = "The Last Lit Window",
        text = "The only building that still has power.",
        gives = "If you search it, you learn the weakness of one Tyranid commander you haven't beaten yet.",
        maps = { "hab_ruins", "bare_rock" }, battles = { "rescue", "last_stand", "relief" },
      },
      the_pools = {
        id = "the_pools", nr = 4, name = "The Pools",
        text = "The pools where the swarm digested everything it collected.",
        gives = "Creatures are still growing in some of them. If you're the Tyranids, they join you. Any other army can destroy them before the swarm gets them.",
        maps = { "feeding_ground" }, battles = { "infestation", "burn_the_fields", "birth" },
      },
      dry_sea = {
        id = "dry_sea", nr = 5, name = "Dry Sea", text = "The bed of an ocean that isn't there any more.",
        gives = "You can search the ships that were lost here, which are lying on the bottom. Some still have fuel, weapons and logbooks on board.",
        maps = { "bare_rock", "dune_sea" }, battles = { "crossing", "clash_of_armour", "pursuit" },
      },
      the_orbital_tether = {
        id = "the_orbital_tether", nr = 6, name = "The Orbital Tether", text = "A damaged cable that goes up to orbit.",
        gives = "You can bring vehicles to Lament, because the cable is the only way to get anything heavy down here. If it's cut, you fight without them.",
        maps = { "ships_spine", "bare_rock" }, battles = { "breakthrough", "rearguard", "evacuation" },
      },
    },
  },
  mother_of_splinters = {
    id = "mother_of_splinters", nr = 12, name = "Mother of Splinters", system = "dark_between",
    text = "A space hulk made of forty ships crushed together. It came out of the warp when the invasion started, and it's drifting towards the docks. If nobody has the engine under control by the last battle, it reaches them. Every time you go there you find something, and it can be useful or dangerous.",
    sites = {
      the_penitent_hour = {
        id = "the_penitent_hour", nr = 1, name = "The Penitent Hour", text = "An Imperial cruiser lying upside down.",
        gives = "You get one very old and very good weapon in every act, from an armoury that has been closed for four hundred years.",
        maps = { "warship", "ships_spine" }, battles = { "boarding_action", "retrieve", "night_watch" },
      },
      the_green_third = {
        id = "the_green_third", nr = 2, name = "The Green Third", text = "The part of the hulk where the Orks live.",
        gives = "If you beat their boss, the Orks here fight for you. More of them grow all the time.",
        maps = { "ork_camp", "boarding_bays" }, battles = { "proppa_scrap", "krump_da_boss", "loot_run" },
      },
      cold_storage = {
        id = "cold_storage", nr = 3, name = "Cold Storage",
        text = "Thousands of soldiers from an older war, frozen in their sleep.",
        gives = "If you wake some of them up and tell them what has happened since, they join you.",
        maps = { "catacombs", "cell_blocks" }, battles = { "rescue", "seal", "vanguard" },
      },
      the_seam = {
        id = "the_seam", nr = 4, name = "The Seam", text = "A gap between two of the wrecks.",
        gives = "Nobody can attack you from the other half of the hulk, because this is the only way between the two.",
        maps = { "scrap_canyons", "ships_spine" }, battles = { "crossing", "hold_the_breach", "ambush" },
      },
      the_nest = {
        id = "the_nest", nr = 5, name = "The Nest",
        text = "A nest of Tyranids that were living here before anyone else arrived.",
        gives = "Most of the creatures are asleep, but a few get out and attack the other sites. If you clear the nest, that stops.",
        maps = { "feeding_ground", "undercity" }, battles = { "infestation", "hunt", "birth" },
      },
      the_engine_that_works = {
        id = "the_engine_that_works", nr = 6, name = "The Engine That Works",
        text = "The only one of the forty ships' engines that still runs.",
        gives = "You decide where the hulk goes. If nobody holds the engine, the hulk gets closer to the docks in every act.",
        maps = { "foundry_floor", "boarding_bays" }, battles = { "power_struggle", "demolition", "last_stand" },
      },
    },
  },
  da_big_scrap = {
    id = "da_big_scrap", nr = 13, name = "Da Big Scrap", system = "dark_between",
    text = "The Imperium used to send its old ships here to be broken up. Orks took it over thirty years ago. The Navy couldn't spare the troops to clear it, so its ships shot down whatever tried to leave. Since the invasion nobody has been guarding it. If you hold it as the Orks, more mobs join you. For any other army, the mobs here stop attacking you.",
    sites = {
      da_gate = {
        id = "da_gate", nr = 1, name = "Da Gate", text = "The main gate. It opens if you hit it in the right place.",
        gives = "You get the best parts of everything that comes to the moon to be scrapped, because it all passes through here.",
        maps = { "ork_camp" }, battles = { "storm_the_stronghold", "proppa_scrap", "breakthrough" },
      },
      mek_row = {
        id = "mek_row", nr = 2, name = "Mek Row",
        text = "A street of workshops, each one building something different.",
        gives = "You can have any weapon improved here. It costs less than anywhere else, but the weapon is more likely to explode.",
        maps = { "assembly_hall", "ork_camp" }, battles = { "build_it_bigger", "sabotage", "scavenge" },
      },
      da_ring = {
        id = "da_ring", nr = 3, name = "Da Ring", text = "The fighting pit where Orks settle their arguments.",
        gives = "Orks come from all over the moon to watch. If you win a fight here, another mob wants to join you.",
        maps = { "ork_camp", "pit_head" }, battles = { "krump_da_boss", "meeting_engagement", "last_stand" },
      },
      da_track = {
        id = "da_track", nr = 4, name = "Da Track", text = "A racetrack that goes all the way around the moon.",
        gives = "Your vehicles are faster for as long as you hold it, because you can test them here.",
        maps = { "scrap_canyons", "crawler_tracks" }, battles = { "race", "pursuit", "convoy" },
      },
      squig_town = {
        id = "squig_town", nr = 5, name = "Squig Town", text = "Where the squigs are bred.",
        gives = "You never run out of food, and you get squigs to fight for you.", maps = { "scrap_canyons" },
        battles = { "scavenge", "hunt", "lost_patrols" },
      },
      da_pile = {
        id = "da_pile", nr = 6, name = "Da Pile", text = "The highest scrap heap on the moon, with a flag on top.",
        gives = "Every Ork on the moon can see your flag, so the other mobs attack you much less often.",
        maps = { "scrap_canyons", "relay_hill" }, battles = { "assault_the_line", "siege", "decapitation" },
      },
    },
  },
}
