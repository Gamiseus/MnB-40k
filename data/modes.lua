-- The modes outside the campaigns. Generated: don't edit it by hand.
return {
  sizes = {
    patrol = {
      id = "patrol", nr = 1, name = "Patrol", points = 200,
      text = "One group for each side, over in about ten minutes. Good for learning an army.",
    },
    clash = {
      id = "clash", nr = 2, name = "Clash", points = 400,
      text = "Two or three groups, with no room for the heaviest vehicles.",
    },
    battle = {
      id = "battle", nr = 3, name = "Battle", points = 600,
      text = "The normal size, where an army can bring a bit of everything.",
    },
    war = {
      id = "war", nr = 4, name = "War", points = 900,
      text = "Two objectives at the same time, and heavy vehicles on both sides.",
    },
    apocalypse = {
      id = "apocalypse", nr = 5, name = "Apocalypse", points = 1200,
      text = "The largest size, with reserves arriving all through the battle.",
    },
  },
  caps = { 120, 200, 300 },
  cap = 200,
  starts = {
    last_redoubt = {
      id = "last_redoubt", nr = 1, name = "Last Redoubt", was = "Classic",
      text = "You start with a leader, two groups and the command post.",
    },
    overrun = {
      id = "overrun", nr = 2, name = "Overrun", was = "Rush",
      text = "You only get seven seconds between waves and a minute to beat each one, but everything you earn is doubled.",
    },
    whoevers_left = {
      id = "whoevers_left", nr = 3, name = "Whoever's Left", was = "Hasty",
      text = "You start with 300 points of random units.",
    },
    empty_barracks = {
      id = "empty_barracks", nr = 4, name = "Empty Barracks", was = "Close Protection",
      text = "You start with no troops at all, but with plenty of resources to call some in.",
    },
    kill_team = {
      id = "kill_team", nr = 5, name = "Kill Team", was = "Special Operation",
      text = "You get six of your best units, but you start in debt and have to pay it off before you can buy anything.",
    },
    old_stores = {
      id = "old_stores", nr = 6, name = "Old Stores", was = "Proper Planning",
      text = "You start with whatever resources you had left at the end of your last run.",
    },
    nobody_coming = {
      id = "nobody_coming", nr = 7, name = "Nobody Coming", was = "Last Stand",
      text = "You start with a large stock of resources, and the relays earn you nothing during the run.",
    },
    drop_zone = {
      id = "drop_zone", nr = 8, name = "Drop Zone", was = "Airborne Challenge",
      text = "Your troops land scattered across the map and have three minutes to capture the command post.",
    },
  },
  dispatch = {
    sniper_wants_join_boots = {
      id = "sniper_wants_join_boots", nr = 1,
      text = "A sniper wants to join, but her boots have fallen apart. If you give her your medic's, he's slower from now on.",
    },
    someone_found_heavy_gun = {
      id = "someone_found_heavy_gun", nr = 2,
      text = "Someone has found a heavy gun that still works. It's outside your lines, and if you don't fetch it, the enemy uses it in the next block.",
    },
    split_next_wave_half = {
      id = "split_next_wave_half", nr = 3,
      text = "You can split the next wave. Half of it comes now, and the other half joins the wave after it.",
    },
    enemy_deserter_will_show = {
      id = "enemy_deserter_will_show", nr = 4,
      text = "An enemy deserter will show you where the next enemy leader is, if he can stay with you. The enemy wants him back, so that leader brings more guards.",
    },
    soldiers_youve_lost_comes = {
      id = "soldiers_youve_lost_comes", nr = 5,
      text = "One of the soldiers you've lost comes back. He's shaken and won't say what happened. He fights as well as before, but the others don't trust him, so his group has less morale.",
    },
    dig_tunnel_between_relays = {
      id = "dig_tunnel_between_relays", nr = 6,
      text = "You can dig a tunnel between two relays. The enemy can use it too.",
    },
    stranger_offers_repair_everything = {
      id = "stranger_offers_repair_everything", nr = 7,
      text = "A stranger offers to repair everything before the next wave. He got in through a gap in your defences, and the enemy saw him do it, so the next wave uses it too.",
    },
    truck_full_ammunition_turns = {
      id = "truck_full_ammunition_turns", nr = 8,
      text = "A truck full of ammunition turns up with nobody in it. If you open it, you either have enough for the whole block or it explodes. An engineer can tell you which before you try.",
    },
    swap_best_support_card = {
      id = "swap_best_support_card", nr = 9,
      text = "You can swap your best support card (artillery, aircraft or extra troops) for two random ones.",
    },
    give_civilians_guns_theyll = {
      id = "give_civilians_guns_theyll", nr = 10,
      text = "You can give the civilians guns. They'll fight for you, but some of them will be killed.",
    },
    light_whole_map_next = {
      id = "light_whole_map_next", nr = 11,
      text = "You can light up the whole map for the next block. Both sides will see each other from further away.",
    },
    someone_youve_never_met = {
      id = "someone_youve_never_met", nr = 12,
      text = "Someone you've never met offers to hold a relay all by himself. He does, for one block. Then he disappears and takes the relay's supplies with him.",
    },
    skip_wave_now_fight = {
      id = "skip_wave_now_fight", nr = 13,
      text = "You can skip a wave now, and fight it together with the last wave of the next block.",
    },
    give_everyone_drink_morale = {
      id = "give_everyone_drink_morale", nr = 14,
      text = "You can give everyone a drink. Morale goes up and accuracy goes down.",
    },
    enemy_wounded_calling_help = {
      id = "enemy_wounded_calling_help", nr = 15,
      text = "Enemy wounded are calling for help. If you treat them, they tell you where the next wave will attack, but your medics are busy during that wave.",
    },
    officer_turns_forty_soldiers = {
      id = "officer_turns_forty_soldiers", nr = 16,
      text = "An officer turns up with forty soldiers who've been separated from their regiment. They'll fight for you, but they only follow his orders, and if he dies they leave.",
    },
    find_crate_marked_do = {
      id = "find_crate_marked_do", nr = 17,
      text = "You find a crate marked \"Do not open\". If you open it, you get a very good weapon, but there's also a creature inside that attacks you in the next wave.",
    },
    electrify_barbed_wire_hurts = {
      id = "electrify_barbed_wire_hurts", nr = 18,
      text = "You can electrify the barbed wire. It hurts enemies who touch it, but the puddles are electrified too, and those hurt your own troops as well.",
    },
    soldiers_wants_go_over = {
      id = "soldiers_wants_go_over", nr = 19,
      text = "One of your soldiers wants to go over and talk to the enemy. If it works, you get one wave without an attack. If it doesn't, he never comes back.",
    },
    find_spys_notebook_about = {
      id = "find_spys_notebook_about", nr = 20, text = "You find a spy's notebook about how you fight.",
      choices = {
        "You can stay and read it, and learn what the next attack is meant to do.",
        "Or you can go after the spy before he reports what he saw in your last three waves.",
      },
    },
    general_wants_visit_during = {
      id = "general_wants_visit_during", nr = 21, army = "guard",
      text = "A general wants to visit during the next block. If he survives it, he sends you a tank.",
    },
    get_all_artillery_part = {
      id = "get_all_artillery_part", nr = 22, army = "guard",
      text = "You get all of the artillery on this part of the front for one block, and none of it in the next.",
    },
    commissar_list_troublemakers_let = {
      id = "commissar_list_troublemakers_let", nr = 23, army = "guard",
      text = "The Commissar has a list of troublemakers. If you let him shoot them, you lose three soldiers, and nobody runs away during the next block.",
    },
    last_survivor_vostroyan_company = {
      id = "last_survivor_vostroyan_company", nr = 24, army = "guard",
      text = "The last survivor of a Vostroyan company wants to join. He's an excellent shot, but he refuses to leave the wall you put him behind.",
    },
    priest_bless_weapons_do = {
      id = "priest_bless_weapons_do", nr = 25, army = "guard",
      text = "The Priest can bless your weapons, so they do more damage in the next block. He needs three minutes, and nobody on your side can shoot during that time.",
    },
    mail_come_hand_now = {
      id = "mail_come_hand_now", nr = 26, army = "guard",
      text = "The mail has come. Hand it out now and everyone has more morale, or keep it for a wave when you need that more. If you lose the run first, nobody ever reads it.",
    },
    ork_whos_bigger_than = {
      id = "ork_whos_bigger_than", nr = 27, army = "orks",
      text = "An Ork who's bigger than your boss wants to join. He'll probably fight your boss for the job.",
    },
    enough_red_paint_thing = {
      id = "enough_red_paint_thing", nr = 28, army = "orks",
      text = "There's enough red paint for one thing. Whatever you paint gets faster, and every enemy shoots at it first.",
    },
    squigs_hungry_feed_them = {
      id = "squigs_hungry_feed_them", nr = 29, army = "orks",
      text = "The squigs are hungry. Feed them a Grot, or they'll get out and bite whoever is closest.",
    },
    bet_teef_orks_money = {
      id = "bet_teef_orks_money", nr = 30, army = "orks",
      text = "Bet your teef, the Orks' money, that you won't lose a relay in the next wave. You get double back, or you lose them all.",
    },
    mek_wants_improve_command = {
      id = "mek_wants_improve_command", nr = 31, army = "orks",
      text = "A Mek wants to improve the command post. It'll be stronger, but so loud that it attracts more enemies.",
    },
    grots_want_day_off = {
      id = "grots_want_day_off", nr = 32, army = "orks", text = "The Grots want a day off.",
      choices = { "If you say yes, you have none for the next block.", "If you say no, they set off a bomb in your camp." },
    },
    eat_own_relays_biomass = {
      id = "eat_own_relays_biomass", nr = 33, army = "tyranids",
      text = "You can eat one of your own relays for Biomass, which is what Tyranids pay with.",
    },
    creatures_hatching_too_early = {
      id = "creatures_hatching_too_early", nr = 34, army = "tyranids",
      text = "One of your creatures is hatching too early. Feed it Biomass and it fights for you. If you don't, it attacks you.",
    },
    sacrifice_synapse_creatures_control = {
      id = "sacrifice_synapse_creatures_control", nr = 35, army = "tyranids",
      text = "You can sacrifice one of the synapse creatures that control your broods. The others can then do it from further away.",
    },
    enemy_left_food_lying = {
      id = "enemy_left_food_lying", nr = 36, army = "tyranids",
      text = "The enemy has left food lying around as a trap. If you send a small creature to get it, you lose the creature and keep the Biomass.",
    },
    grow_living_wall_heals = {
      id = "grow_living_wall_heals", nr = 37, army = "tyranids",
      text = "You can grow a living wall. It heals itself, but the noise it makes attracts the enemy.",
    },
    grow_creature_kind_swarm = {
      id = "grow_creature_kind_swarm", nr = 38, army = "tyranids",
      text = "You can grow one creature of a kind that the swarm stopped making long ago. It's strong, but it doesn't always obey you.",
    },
    their_boss_may_challenge = {
      id = "their_boss_may_challenge", nr = 39, enemy = "orks",
      text = "Their boss may challenge your leader while everyone else stops to watch. If your leader wins, the next block is weaker.",
    },
    spend_fuel_burn_dead = {
      id = "spend_fuel_burn_dead", nr = 40, enemy = "tyranids", armies = { "guard", "orks" },
      text = "You can spend fuel to burn the dead before the swarm eats them for Biomass.",
    },
  },
  scenarios = {
    the_last_train = {
      id = "the_last_train", nr = 1, army = "guard", name = "The Last Train", place = "bridle",
      text = "There are 900 people at your station and three trains that can take 200 each. They leave after waves 5, 10 and 15. The railway guards have run away, so you decide who gets on. Your own wounded can go too. You win when the third one leaves. The ending tells you how many people got away, and what happened to the ones who were still at the station.",
    },
    saints_hand = {
      id = "saints_hand", nr = 2, army = "guard", name = "Saint's Hand", place = "saint_orlans_rest",
      text = "The saint's hand is a holy relic that gives everyone near it more morale, so the enemy wants to destroy it. The monks refuse to move it, and the pilgrims refuse to leave without it. You win if it's still in its chapel after wave 20. From wave 15 on you can also win by taking it away, but then it doesn't help anyone here any more.",
    },
    well_nine = {
      id = "well_nine", nr = 3, army = "guard", name = "Well Nine", place = "calders_thirst",
      text = "You pay for everything with water from the well. It holds 150 loads and doesn't fill up again, and the enemy drinks from it whenever it gets close enough. You win if the well is yours after wave 15. Three towns depend on the same water, and each of them needs 20 loads to get through the summer. People can stay in the towns you've left enough for, and the others have to be given up.",
    },
    the_icebreakers_wake = {
      id = "the_icebreakers_wake", nr = 4, army = "guard", name = "The Icebreaker's Wake", place = "whitewake",
      text = "You're waiting for a ship to pick you up, and an icebreaker clears the way for it. At wave 8 the icebreaker cuts the map in two, and nobody can cross the open water behind it, so before that you have to choose who you want on which side. There's a landing stage on each bank, and a bank is lost when the enemy has held its landing stage for 20 seconds. The ship arrives after wave 15. You win if you still hold at least one bank, but soldiers on a bank you've lost can't get to the ship.",
    },
    sixty_rifles = {
      id = "sixty_rifles", nr = 5, army = "guard", name = "Sixty Rifles", place = "harrows_tithe",
      text = "You have a Sergeant, sixty farmers with rifles and a week to train them. One wave attacks each day. In between, the Sergeant can teach ten farmers one thing: to shoot straight, to dig in or to treat the wounded. They're defending their own harvest, and you win if the town is still theirs after the seventh wave. At least twenty of them have to be alive, or there's nobody to sow the next one.",
    },
    magos_orrin_is_not_receiving = {
      id = "magos_orrin_is_not_receiving", nr = 6, army = "guard", name = "Magos Orrin Is Not Receiving",
      place = "anvil_secundus",
      text = "You're defending the factory of Magos Orrin, a tech-priest who has locked himself in his workshop. After each block of waves the factory builds one thing for you, and you pick what: a gun turret, a tank or armour for one of your groups. Orrin won't say what he's working on or why everybody wants it. If you hold out for 20 waves, he opens the door and lends it to you for one battle of your campaign.",
    },
    dis_is_our_hole = {
      id = "dis_is_our_hole", nr = 7, army = "orks", name = "Dis Is Our Hole", place = "da_big_scrap",
      text = "Other Orks want your camp, because the roof of theirs has just fallen in. Their boss comes along with the tenth wave, and you win when he's dead. The others move in anyway, but you're their boss.",
    },
    fight_night = {
      id = "fight_night", nr = 8, army = "orks", name = "Fight Night", place = "da_big_scrap",
      text = "You're defending a fighting ring. The crowd picks who you fight next and pays you teef for putting on a good show: two for beating somebody, and up to four more if it was close or you did it without shooting. You owe the crowd's favourite boss 40 teef, and you win when you've paid him back. If you spend teef on support, it takes longer.",
    },
    da_fort = {
      id = "da_fort", nr = 9, army = "orks", name = "Da Fort", place = "thornmere",
      text = "The Boyz took a fort from the Guard by accident, and now the Guard want it back. Orks hate sitting behind walls, so their itch, which is how restless they are, never goes down. A mob whose itch is full climbs over the wall and attacks by itself. If you hold the fort for ten waves, the gates open and everybody gets to charge. You win when the Guard's camp outside has been wrecked.",
    },
    umies_inna_box = {
      id = "umies_inna_box", nr = 10, army = "orks", name = "Umies Inna Box", place = "vesper_ix",
      text = "You're guarding forty human prisoners. Somebody is coming to buy them at wave 12, and he pays a teef for each one who's still alive. He won't make the trip for fewer than twenty, so if you have less than that, you've lost. Until then the enemy tries to free them.",
    },
    grot_hill = {
      id = "grot_hill", nr = 11, army = "orks", name = "Grot Hill", place = "calders_thirst",
      text = "You have a hundred Grots and nothing else. Every Ork in the area has gone to a fight and left them to look after the camp. The Orks come back after wave 10. If the camp is still there, you've won and the Grots get to keep it.",
    },
    the_pool = {
      id = "the_pool", nr = 12, army = "tyranids", name = "The Pool", place = "bridle",
      text = "Protect a spawning pool that can't be moved. You feed it bodies, and after waves 5, 10 and 15 it makes a bigger creature for you. After wave 20 you win, and the last one climbs out. It will lead the swarm on this world, and what you've fed the pool decides what it is. If it was mostly the enemy's soldiers you get a Hive Tyrant, and if it was mostly your own creatures you get a Tervigon. Five officers or psykers make it a Maleceptor. You lose if the pool is destroyed.",
    },
    sleeping_giant = {
      id = "sleeping_giant", nr = 13, army = "tyranids", name = "Sleeping Giant", place = "lament",
      text = "A huge monster has been asleep since the swarm ate this world, and the enemy wants to kill it before it wakes. It doesn't heal while it's asleep, and you lose if it dies. If you keep it alive until wave 20, it wakes up and fights for you in the last ten waves. You win after wave 30.",
    },
    between_two_fires = {
      id = "between_two_fires", nr = 14, army = "tyranids", name = "Between Two Fires", place = "gants_furnace",
      text = "The Guard attack from one side and Orks from the other, because both want the refinery. Neither knows about you, and if you stay out of the way, they'll fight each other. If one of them sees you, it might attack you instead, and when one of them is beaten, the other comes for you. You win when you've eaten 60 bodies, and it doesn't matter who holds the refinery by then. You lose when you have no synapse creature left, or when the refinery burns down after 25 minutes.",
    },
    the_hold = {
      id = "the_hold", nr = 15, name = "The Hold", place = "mother_of_splinters",
      text = "You have six rooms with eleven doors, and enough power to light four of the rooms. In a dark room nobody can see further than 100 pixels. You win if one room is still yours after wave 15. Two decks down, forty frozen soldiers from an old war can be woken up. That takes all of the power for the rest of the battle. They join you, but then you have to fight without lights.",
    },
    the_long_deck = {
      id = "the_long_deck", nr = 16, name = "The Long Deck", place = "pilgrim_anchorage",
      text = "There's no cover at all, but both sides can open the airlocks and blow people out into space. Each airlock needs a minute before it can be opened again. The last ship is late, and comes after any wave from 10 to 15. When it does, you need twenty people alive to load it, and they need two minutes. You win when it leaves.",
    },
  },
  standing_orders = {
    white_ash = {
      id = "white_ash", nr = 1, name = "White Ash",
      text = "Every fourth wave, ash falls and nobody can see further than 200 pixels until that wave is over. Survive 20 waves. If you lose a relay, you have to take it back before the next wave comes.",
    },
    twelve_who_cant = {
      id = "twelve_who_cant", nr = 2, name = "Twelve Who Can't",
      text = "Twelve people who can't fight have to cross the map in three groups of four. A group only walks while one of your soldiers is with it. Get eight of them over.",
    },
    salvage_rights = {
      id = "salvage_rights", nr = 3, name = "Salvage Rights",
      text = "There are three dead tanks on the map. Put someone inside one for eight seconds and its gun works for your side for as long as he stays in there. The enemy can do the same. You win if you have all three at the end of wave 12.",
    },
    dead_air = {
      id = "dead_air", nr = 4, name = "Dead Air",
      text = "You can't use support cards, but the enemy can. Survive 15 waves.",
    },
    underfoot = {
      id = "underfoot", nr = 5, name = "Underfoot",
      text = "Drains keep opening behind you, two in every wave, and enemies climb out of them. It takes a soldier eight seconds to seal one, and an explosion does it at once. Seal four of them and survive 12 waves.",
    },
    iron_orchard = {
      id = "iron_orchard", nr = 6, name = "Iron Orchard",
      text = "You have three bunkers but only enough troops for two. A bunker that the enemy takes is blown up, so you can't get it back. You need to be holding at least one after 20 waves.",
    },
    the_cost_of_height = {
      id = "the_cost_of_height", nr = 7, name = "The Cost of Height",
      text = "The first side to hold the hill for 120 seconds in total wins, but it's shelled every minute. The time only counts while you're up there and the enemy isn't.",
    },
    unsealed = {
      id = "unsealed", nr = 8, name = "Unsealed",
      text = "You choose your force first. Then you find out which map, condition and enemy you've got. Survive 15 waves.",
    },
    one_magazine = {
      id = "one_magazine", nr = 9, name = "One Magazine",
      text = "Each of your soldiers has one magazine, and the only other ammunition is what's left in the guns of dead enemies. If you play the Tyranids, your creatures have to eat a body before they can shoot again.",
    },
    paper_walls = {
      id = "paper_walls", nr = 10, name = "Paper Walls",
      text = "Every building collapses the first time it's hit, even by a single bullet, and hurts everyone inside. Win with half of your force alive.",
    },
    the_quiet_mile = {
      id = "the_quiet_mile", nr = 11, name = "The Quiet Mile",
      text = "The map is full of sleeping enemies, and the first shot wakes them all. Anyone who runs past one closer than 100 pixels wakes him up too, and then you have a few seconds to stop him from shooting. Get half of your force across before anybody fires.",
    },
    musical_chairs = {
      id = "musical_chairs", nr = 12, name = "Musical Chairs",
      text = "Only one spot on the map is safe, and it moves every 60 seconds. You can see where it's going 20 seconds before it does. Everyone outside it loses two health a second, and the enemy wants to be in it as well. Survive ten moves.",
    },
    your_own_medicine = {
      id = "your_own_medicine", nr = 13, name = "Your Own Medicine",
      text = "The enemy has exactly the same force and the same support cards as you.",
    },
    leader_of_one = {
      id = "leader_of_one", nr = 14, name = "Leader of One",
      text = "Only your leader does what you tell him. The computer commands everyone else, and it doesn't know what you're planning. Win with your leader alive.",
    },
    shared_lunch = {
      id = "shared_lunch", nr = 15, name = "Shared Lunch",
      text = "Both sides pay for support out of the same pool, so whatever you spend, the enemy can't. There are 40 points in it, and nothing gets added.",
    },
    last_bullet_first = {
      id = "last_bullet_first", nr = 16, name = "Last Bullet First",
      text = "The enemy starts the battle by playing your own best support card against you. If it's artillery or aircraft, you have ten seconds to get out from under it. If it brings troops, they fight for him.",
    },
    hot_potato = {
      id = "hot_potato", nr = 17, name = "Hot Potato",
      text = "Get an object across the map. Whoever carries it loses three health a second, so you have to keep passing it on to somebody standing next to him. If it lies on the ground for 30 seconds, it's ruined and you've lost.",
    },
    the_wall_comes_closer = {
      id = "the_wall_comes_closer", nr = 18, name = "The Wall Comes Closer",
      text = "Every minute, both ends of the map move inwards by a twentieth of its length. Anyone who's still outside after ten seconds is dead. Be the last side left.",
    },
    blind_date = {
      id = "blind_date", nr = 19, name = "Blind Date",
      text = "Your force is picked at random, and you don't know what any of your own groups are until they see the enemy. Until then they're only numbers on the map.",
    },
    two_flags = {
      id = "two_flags", nr = 20, name = "Two Flags",
      text = "You control both armies, switching every minute, and the computer fights with the one you aren't controlling. It's over after twelve minutes. For the medal, each army has to have lost at least a third of its points, and what they have left has to be about the same, within a tenth.",
    },
    slow_boat = {
      id = "slow_boat", nr = 21, name = "Slow Boat",
      text = "Everyone on both sides moves at half speed, and so do vehicles. Bullets and shells are as fast as ever.",
    },
    fifty_grots = {
      id = "fifty_grots", nr = 22, name = "Fifty Grots",
      text = "You have fifty of the cheapest soldiers that can shoot and nothing else: Conscripts, Grots or Termagants. Termagants don't need a synapse creature here. The enemy has 300 points and one leader. Kill him.",
    },
    six_tanks = {
      id = "six_tanks", nr = 23, name = "Six Tanks",
      text = "You have six vehicles and nobody on foot, or six monsters if you play the Tyranids. They've broken through too far, and the enemy is between them and your own lines. Get all six back.",
    },
    fire_break = {
      id = "fire_break", nr = 24, name = "Fire Break",
      text = "A fire takes eight minutes to cross the map, and the enemy is right behind it. It stops wherever the ground is already burnt, so you can burn a strip of your own first. Win without any of your troops being burned.",
    },
    the_understudy = {
      id = "the_understudy", nr = 25, name = "The Understudy",
      text = "Each time your leader dies, a better one walks on from your edge of the map 20 seconds later. Win with the seventh one in charge.",
    },
    bring_them_home = {
      id = "bring_them_home", nr = 26, name = "Bring Them Home",
      text = "No enemies this time, only a dark minefield with 30 wounded soldiers in it. They have to be carried. Get all of them out within 15 minutes, because then it gets light and the enemy's guns can see the field.",
    },
    pyrrhic = {
      id = "pyrrhic", nr = 27, name = "Pyrrhic",
      text = "A soldier loses ten health for every enemy he kills, and you earn one point for support for every 50 health your side loses.",
    },
    borrowed_time = {
      id = "borrowed_time", nr = 28, name = "Borrowed Time",
      text = "You have ten minutes on the clock. A kill adds three seconds, and an enemy leader adds 30. Keep the clock running until you've fought for 30 minutes.",
    },
    the_census = {
      id = "the_census", nr = 29, name = "The Census",
      text = "Scout the enemy and count exactly how many there are. You have six minutes, and the enemy stays where it is unless it sees one of your scouts. You get one guess, and a wrong one costs you the medal. Then you have to beat them.",
    },
    no_mans_land = {
      id = "no_mans_land", nr = 30, name = "No Man's Land",
      text = "Neither side's troops can cross the middle of the map, but bullets, shells and aircraft can. You win when two thirds of the enemy's force is dead.",
    },
    neighbours = {
      id = "neighbours", nr = 31, name = "Neighbours",
      text = "You're between two enemies who hate each other. If you don't shoot first, they may attack each other instead of you. Be the last side standing.",
    },
    all_of_it = {
      id = "all_of_it", nr = 32, name = "All Of It",
      text = "You get all six conditions from one place at the same time, where a normal battle has three. You can choose the place.",
    },
  },
  medals = {
    { count = 8, text = "You get a new set of colours" },
    { count = 16, text = "A piece of equipment that you can take into a campaign" },
    { count = 24, text = "An enemy commander's own army to play with" },
    { count = 32, text = "A title of its own in your service record and your name on the main menu" },
  },
  fronts = {
    the_causeway = {
      id = "the_causeway", nr = 1, name = "The Causeway",
      text = "One road with a drop on each side, and room for one carrier at a time. If both sides send one, they meet in the middle and block each other. The refineries send their fuel along it, so both sides have been fighting over it since the invasion.",
    },
    nine_streets = {
      id = "nine_streets", nr = 2, name = "Nine Streets",
      text = "Every sector is a city block that has to be cleared house by house. People still live there, and they help whichever side does less damage, unless it's the Tyranids.",
    },
    the_dykes = {
      id = "the_dykes", nr = 3, name = "The Dykes",
      text = "Whoever holds sector four, the middle one, controls how deep the water is everywhere. Both sides want the harvest, but either would rather flood it than let the other have it.",
    },
    line_forty = {
      id = "line_forty", nr = 4, name = "Line Forty",
      text = "A factory in the middle sector finishes a tank every five minutes, and nobody can switch it off. The tank goes to whoever holds the sector at that moment.",
    },
    kettle_trail = {
      id = "kettle_trail", nr = 5, name = "Kettle Trail",
      text = "The jungle is so thick that you can't see into a sector until you're in it. It's the only supply road for both armies, and neither knows exactly where the other one is.",
    },
    the_long_deck = {
      id = "the_long_deck", nr = 6, name = "The Long Deck",
      text = "The airlocks in each sector can be opened once, which blows everyone in it out into space. Whoever holds the whole deck decides which ships can leave.",
    },
    ossuary_road = {
      id = "ossuary_road", nr = 7, name = "Ossuary Road",
      text = "Bodies stay where they fall and pile up into cover. The road runs through a graveyard, and fighting here used to be forbidden.",
    },
    da_track = {
      id = "da_track", nr = 8, name = "Da Track",
      text = "The sectors form a circle, so you have an enemy on both sides. Some Orks have started a race in the middle of the battle, and they run over anyone in their way, whichever side he's on.",
    },
  },
  sector_cards = {
    dig_in = {
      id = "dig_in", nr = 1, name = "Dig In", rarity = "common", price = 1, lasts = "until_lost",
      text = "Trenches are dug across the sector. The enemy needs 40 seconds to capture it, not 20.",
    },
    field_kitchen = {
      id = "field_kitchen", nr = 2, name = "Field Kitchen", rarity = "common", price = 2, seconds = 120,
      text = "Everyone close to the kitchen gets a point of health back every second, as long as nobody is shooting at them. The enemy can see the smoke from the stove and knows where your wounded are.",
    },
    trip_flares = {
      id = "trip_flares", nr = 3, name = "Trip Flares", rarity = "common", price = 1, lasts = "one_use",
      text = "Wires are stretched along the enemy's side of the sector. When somebody walks into one, flares go up, and for 30 seconds you can see everyone in the sector, even if they were hiding.",
    },
    stretcher_party = {
      id = "stretcher_party", nr = 4, name = "Stretcher Party", rarity = "common", price = 2, seconds = 120,
      text = "Two bearers carry your downed soldiers out of the sector. Each of them comes back with your next reserves at half health. The bearers aren't armed, and if they're shot, nobody replaces them.",
    },
    roadblock = {
      id = "roadblock", nr = 5, name = "Roadblock", rarity = "common", price = 1, lasts = "one_use",
      text = "A wreck is dragged across the road. The next enemy carrier has to stop until its escort has pushed the wreck aside, which takes 20 seconds. Your own carriers know the way round.",
    },
    duckboards = {
      id = "duckboards", nr = 6, name = "Duckboards", rarity = "common", price = 1, lasts = "until_lost",
      text = "Planks are laid from one end of the sector to the other. Anyone walking on them is a quarter faster, and mud, water and wire don't slow him down. The enemy's troops can use them too.",
    },
    heads_down = {
      id = "heads_down", nr = 7, name = "Heads Down", rarity = "common", price = 1, seconds = 45,
      text = "Everyone in the sector lies flat. Shells and bombs only do a quarter of their damage to them, and they can still shoot, but nobody can get up before the time is over.",
    },
    get_up_there = {
      id = "get_up_there", nr = 8, name = "Get Up There", rarity = "common", price = 1, lasts = "until_lost",
      text = "A lookout climbs onto the highest thing in the sector and shows you everything in the two sectors next to it. The enemy can see him up there. If he's shot, that's the end of the card.",
    },
    everyone_here_now = {
      id = "everyone_here_now", nr = 9, name = "Everyone Here, Now", rarity = "common", price = 2, seconds = 30,
      text = "Your groups in the sectors next to this one run here at one and a half times their speed and can't be pinned on the way. The sectors they've come from are empty until you send somebody back.",
    },
    go_through_their_pockets = {
      id = "go_through_their_pockets", nr = 10, name = "Go Through Their Pockets", rarity = "common", price = 1,
      seconds = 60,
      text = "Your troops search the bodies in the sector. For each one, a soldier gets a full magazine and a grenade. They can't shoot while they're searching. Tyranids have no use for ammunition, so they eat the bodies in half the time.",
    },
    light_the_barrels = {
      id = "light_the_barrels", nr = 11, name = "Light the Barrels", rarity = "common", price = 2, seconds = 60,
      text = "Barrels of oil burn all around the sector. Nobody outside can see in through the smoke, and nobody inside can see out. Use it to get a carrier past the enemy's guns.",
    },
    this_ones_ours = {
      id = "this_ones_ours", nr = 12, name = "This One's Ours", rarity = "common", price = 2, lasts = "until_lost",
      text = "One of your groups paints its name on a wall. While it's in this sector, its skills are ready again in half the time. If the group is wiped out here, everyone else on your side loses 10 morale.",
    },
    climb_on = {
      id = "climb_on", nr = 13, name = "Climb On", rarity = "common", price = 1, lasts = "one_carrier",
      text = "When your next carrier comes through the sector, the group closest to the road climbs on top. It rides along and shoots from up there. If the carrier is destroyed, everyone on it goes down.",
    },
    field_telephone = {
      id = "field_telephone", nr = 14, name = "Field Telephone", rarity = "common", army = "guard", price = 1,
      lasts = "until_lost",
      text = "A wire is laid to the sector, so your officers can give Orders to the troops in it from anywhere on the map. The wire hangs on poles, and a single shell can cut it.",
    },
    somefin_to_hit = {
      id = "somefin_to_hit", nr = 15, name = "Somefin' to Hit", rarity = "common", army = "orks", price = 1,
      seconds = 180,
      text = "The Boyz put up a Guardsman made of straw and take turns punching him. The itch doesn't go up in mobs that are waiting in this sector, so they stay where you put them.",
    },
    hungry_ground = {
      id = "hungry_ground", nr = 16, name = "Hungry Ground", rarity = "common", army = "tyranids", price = 1,
      seconds = 120,
      text = "Tendrils come up out of the ground and digest every body in the sector. You get the Biomass, and none of your creatures has to stop to eat. The enemy can burn the tendrils.",
    },
    dummy_camp = {
      id = "dummy_camp", nr = 17, name = "Dummy Camp", rarity = "uncommon", price = 1, seconds = 120,
      text = "For a sector with nobody in it. The enemy sees tents, fires and three groups on his map. He only finds out that they aren't real when one of his soldiers gets within 200 pixels.",
    },
    pull_back_the_wire = {
      id = "pull_back_the_wire", nr = 18, name = "Pull Back the Wire", rarity = "uncommon", price = 2, seconds = 40,
      text = "You give up the sector and it belongs to nobody. When the first enemies walk in, wire closes behind them, and for 40 seconds nobody gets in or out. Your artillery can still hit them.",
    },
    mind_the_signs = {
      id = "mind_the_signs", nr = 19, name = "Mind the Signs", rarity = "uncommon", price = 2, lasts = "until_lost",
      text = "Signs that warn of mines go up on two of the ways into the sector. There are ten mines behind one of them and nothing behind the other. The enemy can guess, send an engineer or go the long way round.",
    },
    still_runs = {
      id = "still_runs", nr = 20, name = "Still Runs", rarity = "uncommon", price = 3, lasts = "one_carrier",
      text = "If your next carrier is destroyed in this sector, it gets repaired. It drives on after 30 seconds, unless an enemy reaches it first.",
    },
    under_the_tarp = {
      id = "under_the_tarp", nr = 21, name = "Under the Tarp", rarity = "uncommon", price = 3, lasts = "until_lost",
      text = "A heavy gun is hidden next to the road. It fires at the first vehicle, monster or carrier that comes within 400 pixels, and does as much damage as a tank's main gun. The enemy can't see it until it fires. After that he knows where it is.",
    },
    down_the_cellar = {
      id = "down_the_cellar", nr = 22, name = "Down the Cellar", rarity = "uncommon", price = 2, seconds = 120,
      text = "One of your groups hides underneath the sector, and the enemy's map shows the sector as empty. You can call them out whenever you like, even if he has captured it by then. While they're down there they can't stop him from doing that.",
    },
    nobody_home = {
      id = "nobody_home", nr = 23, name = "Nobody Home", rarity = "uncommon", price = 2, seconds = 60,
      text = "Groups from this sector can capture a neighbouring one in five seconds, not 20, as long as there are no enemies in it.",
    },
    room_for_one_more = {
      id = "room_for_one_more", nr = 24, name = "Room for One More", rarity = "uncommon", price = 2,
      lasts = "one_carrier",
      text = "Your next carrier stops in this sector for 15 seconds and loads a second card, which you choose from another three. If the carrier is destroyed later on, both cards are in the wreck.",
    },
    way_through = {
      id = "way_through", nr = 25, name = "Way Through", rarity = "uncommon", price = 3, lasts = "until_lost",
      text = "A tunnel connects this sector to another one of yours, even if the enemy holds everything in between. He can use it as well once he's found the entrance. An explosion closes it.",
    },
    nothing_in_the_back = {
      id = "nothing_in_the_back", nr = 26, name = "Nothing in the Back", rarity = "uncommon", price = 2,
      lasts = "one_carrier",
      text = "When your next carrier sets out, an empty one leaves this sector at the same time. The enemy can't tell which is which until he's destroyed one of them. The empty one doesn't count as a delivery.",
    },
    fixed_lines = {
      id = "fixed_lines", nr = 27, name = "Fixed Lines", rarity = "uncommon", army = "guard", price = 3, seconds = 120,
      text = "You draw a lane through the sector. All your heavy weapons there shoot down that lane as soon as something moves in it, even through smoke or in the dark. They don't shoot at anything else, so they're helpless against an attack from the side.",
    },
    dat_way = {
      id = "dat_way", nr = 28, name = "Dat Way!", rarity = "uncommon", army = "orks", price = 2, seconds = 30,
      text = "A big arrow is painted on the ground, pointing at a sector next to this one. Every mob here charges in that direction and can't be pinned. You can't call them back until the time is up.",
    },
    grot_tollgate = {
      id = "grot_tollgate", nr = 29, name = "Grot Tollgate", rarity = "uncommon", army = "orks", price = 2,
      lasts = "until_lost",
      text = "Two Grots put a gate across the road and make everyone pay. You get a teef for every carrier that comes through, yours included, and the enemy's have to stop for ten seconds while they argue about the price. If somebody shoots at the Grots, they run away.",
    },
    nerve_cord = {
      id = "nerve_cord", nr = 30, name = "Nerve Cord", rarity = "uncommon", army = "tyranids", price = 3,
      lasts = "until_lost",
      text = "A nerve as thick as a tree root grows through the sector. Broods stay under your control there without a synapse creature. It glows, so the enemy can find it, and he can cut it or burn it.",
    },
    name_it = {
      id = "name_it", nr = 31, name = "Name It", rarity = "rare", price = 5, seconds = 180,
      text = "You put up a sign with the sector's name on it, and both sides are told. If you still hold the sector after three minutes, it counts as a delivery for you. If the enemy captures it before then, it counts as one for him.",
    },
    send_it_from_here = {
      id = "send_it_from_here", nr = 32, name = "Send It From Here", rarity = "rare", price = 5, lasts = "one_carrier",
      text = "Your next carrier starts from this sector, so it has less of the road ahead of it. It's loaded out in the open first, which takes 30 seconds, and the enemy can see it.",
    },
    shut_the_gates = {
      id = "shut_the_gates", nr = 33, name = "Shut the Gates", rarity = "rare", price = 4, seconds = 60,
      text = "Barricades close off the whole sector, and nobody can get in or out. That goes for both sides, and a carrier that's inside is stuck there.",
    },
    drop_it_on_us = {
      id = "drop_it_on_us", nr = 34, name = "Drop It on Us", rarity = "rare", price = 4, lasts = "one_use",
      text = "Ten seconds after you play this, eight heavy shells hit the sector. Both sides can see where. Your own troops know that it's coming and lie down, so they only take a third of the damage.",
    },
    reserves_land_here = {
      id = "reserves_land_here", nr = 35, name = "Reserves Land Here", rarity = "rare", price = 4, lasts = "until_lost",
      text = "A landing ground is cleared and marked with lamps. Your reserves, and troops you call in with support cards, arrive here and don't have to walk from your edge of the map. The enemy can see the lamps from two sectors away.",
    },
    all_roads_closed = {
      id = "all_roads_closed", nr = 36, name = "All Roads Closed", rarity = "rare", price = 5, seconds = 180,
      text = "Every road is blocked except the one through this sector, so all carriers on both sides have to come this way. On a map with only one road you get a different card for it.",
    },
    same_again_next_door = {
      id = "same_again_next_door", nr = 37, name = "Same Again Next Door", rarity = "rare", price = 4,
      lasts = "until_lost",
      text = "Every sector card that's working here also works in one neighbouring sector of yours, for as long as it has left.",
    },
    next_shift = {
      id = "next_shift", nr = 38, name = "Next Shift", rarity = "rare", army = "guard", price = 5, lasts = "until_lost",
      text = "When a section in this sector has lost half its soldiers, it marches out and a fresh one of the same kind takes over. That happens three times at most. The new section comes in along the road, and the enemy can stop it on the way.",
    },
    dats_ours_now = {
      id = "dats_ours_now", nr = 39, name = "Dat's Ours Now", rarity = "rare", army = "orks", price = 5,
      lasts = "one_carrier",
      text = "When the next enemy carrier comes through, your nearest mob jumps on. If any of them are still on it after ten seconds, they drive it back to your side, and it counts as your delivery when it gets there.",
    },
    mouth_in_the_road = {
      id = "mouth_in_the_road", nr = 40, name = "Mouth in the Road", rarity = "rare", army = "tyranids", price = 5,
      lasts = "one_carrier",
      text = "The road cracks, and five seconds later a mouth opens that's as wide as the road. It swallows the next enemy carrier that reaches it, and the cards are gone. The enemy can kill it first, but it has as much health as a tank.",
    },
  },
  nights = {
    first_night = {
      id = "first_night", nr = 1, name = "First Night",
      text = "A general was buried on Saint Orlan's Rest with the codes for the docks in his pocket. You've been sent to dig him up, and your ship can't land again before morning. Then Tyranids start to come up out of the graves. It's a good first battle against them, but you can pick another enemy, which arrives through tunnels or by air.",
    },
    candle_night = {
      id = "candle_night", nr = 2, name = "Candle Night",
      text = "Candle Night has a thousand candles in place of the lamps, in twenty groups of fifty. There are no power cells to move, and the more candles are lit, the more you earn. Every minute the wind blows out one or two groups, and the enemy tramples others. A soldier can light a group again in three seconds. You lose when all of them are out at the same time.",
    },
    the_bell = {
      id = "the_bell", nr = 3, name = "The Bell",
      text = "The Bell has a church bell that rings every three minutes, and for 20 seconds every enemy on the map heads towards it. The bell-ringer is still up there, trying to call for help. If one of your soldiers climbs the tower and talks to him, you decide from then on when he rings it. If the enemy gets to him first, the bell stays silent.",
    },
    family_plot = {
      id = "family_plot", nr = 4, name = "Family Plot",
      text = "Family Plot has some of your own dead soldiers in ten of the graves. You always fight Tyranids here. They dig the bodies up and eat them, which takes them eight seconds and gives them two Biomass for each, so you have to stop them at the graves.",
    },
    no_dawn = {
      id = "no_dawn", nr = 5, name = "No Dawn",
      text = "No Dawn has no sunrise and no ship. You play until you lose, and your score is the number of waves you survived.",
    },
  },
  live_events = {
    emperors_day = {
      id = "emperors_day", nr = 1, name = "Emperor's Day", when = "early January",
      text = "You get a present with every wave. Most of them are useless, because the people who send parcels to the front don't know what soldiers need.",
    },
    grudge_week = {
      id = "grudge_week", nr = 2, name = "Grudge Week", when = "February",
      text = "You fight one named commander after another.",
    },
    ork_new_year = {
      id = "ork_new_year", nr = 3, name = "Ork New Year", when = "late March",
      text = "Every Ork army starts with a full Waaagh! bar, so it can charge straight away. For Orks a new year starts after a good fight.",
    },
    the_tithe = {
      id = "the_tithe", nr = 4, name = "The Tithe", when = "April",
      text = "Some of your resources go into a chest every wave, and you get the chest at the end. It's the time of year when the Imperium collects its share.",
    },
    hatching_season = {
      id = "hatching_season", nr = 5, name = "Hatching Season", when = "May",
      text = "A Tyranid creature is growing under the middle of the map. If you dig it up early, you fight it while it's small and you can see what it is. If you don't, it comes out fully grown.",
    },
    the_long_day = {
      id = "the_long_day", nr = 6, name = "The Long Day", when = "June",
      text = "A battle in orbit is lighting up the sky, so it never gets dark. Nobody has slept, and everyone starts out tired.",
    },
    red_week = {
      id = "red_week", nr = 7, name = "Red Week", when = "July",
      text = "Anything painted red goes faster, and you can paint anything. The Evil Sunz, an Ork klan, have lost a bet and have to give their paint away.",
    },
    saint_orlans_feast = {
      id = "saint_orlans_feast", nr = 8, name = "Saint Orlan's Feast", when = "August",
      text = "There's a truce every five waves so that both sides can bury their dead. The enemy also uses the time to look at your defences. You can't play this one with or against Tyranids.",
    },
    regimental_games = {
      id = "regimental_games", nr = 9, name = "Regimental Games", when = "September",
      text = "Win eight Standing Orders in a row. It's how the regiments settle which of them is the best.",
    },
    the_quiet = {
      id = "the_quiet", nr = 10, name = "The Quiet", when = "October",
      text = "There's no music and your soldiers don't talk, because the swarm is listening for voices. There's always one more enemy than the number on the screen. The extra one is a Lictor, which you can't see while it stands still.",
    },
    remembrance = {
      id = "remembrance", nr = 11, name = "Remembrance", when = "early November",
      text = "The game's own asks you to reach wave 100 among the poppies. In ours, one wave passes without an attack or any music, while the names of soldiers you've lost in your own battles are read out.",
    },
    squigmas = {
      id = "squigmas", nr = 12, name = "Squigmas", when = "December",
      text = "The game has Santa at Bastogne. We have a squig in a hat that has eaten most of a sack of presents. You have to catch it to get them back.",
    },
  },
  ribbons = {
    first_victory = { id = "first_victory", nr = 1, name = "First Victory", text = "Win your first battle with this army." },
    everybody_home = {
      id = "everybody_home", nr = 2, name = "Everybody Home",
      text = "Win a battle with at least twenty of your own, and lose nobody. The wounded count as alive.",
    },
    last_one_standing = {
      id = "last_one_standing", nr = 3, name = "Last One Standing",
      text = "Win a battle in which you brought at least ten, and only one of them can still fight at the end.",
    },
    the_hard_way = {
      id = "the_hard_way", nr = 4, name = "The Hard Way",
      text = "Win a battle of at least 900 points against an enemy on Hard.",
    },
    twenty_and_counting = {
      id = "twenty_and_counting", nr = 5, name = "Twenty and Counting",
      text = "One of your own kills twenty enemies in a single battle and can still fight at the end.",
    },
    a_long_way_off = {
      id = "a_long_way_off", nr = 6, name = "A Long Way Off",
      text = "One of your own kills an enemy from at least 140 metres away. The page after a battle shows the longest shot.",
    },
    nothing_called_in = {
      id = "nothing_called_in", nr = 7, name = "Nothing Called In",
      text = "Win a battle of at least 600 points without using a single support card.",
    },
    out_again = {
      id = "out_again", nr = 8, name = "Out Again",
      text = "Leave Last Redoubt with your survivors after wave 20 or later.",
    },
    ten_places = { id = "ten_places", nr = 9, name = "Ten Places", text = "Win ten different scenarios with this army." },
    all_eight_fronts = {
      id = "all_eight_fronts", nr = 10, name = "All Eight Fronts",
      text = "Take all eight fronts of a line in Breach Line.",
    },
    the_end_of_a_war = {
      id = "the_end_of_a_war", nr = 11, name = "The End of a War",
      text = "Win a campaign, either a story or a war of your own.",
    },
    stubborn = {
      id = "stubborn", nr = 12, name = "Stubborn",
      text = "Reach the end of a story after losing every story battle on the way. The last battle may go either way.",
    },
    cold_steel = {
      id = "cold_steel", nr = 13, name = "Cold Steel",
      text = "Your soldiers kill fifteen enemies hand to hand in one battle.", army = "guard",
    },
    paid_in_full = {
      id = "paid_in_full", nr = 14, name = "Paid in Full",
      text = "Win a battle in which more than half of your people were killed or wounded. You need at least twenty for it.",
      army = "guard",
    },
    thunder = {
      id = "thunder", nr = 15, name = "Thunder",
      text = "Kill thirty enemies with explosions in one battle. Grenades, mortars, shells and air strikes all count.",
      army = "guard",
    },
    an_example = {
      id = "an_example", nr = 16, name = "An Example",
      text = "Win a battle in which a Commissar has shot one of your own soldiers.", army = "guard",
    },
    conscripts_day = {
      id = "conscripts_day", nr = 17, name = "Conscripts' Day",
      text = "Win a battle with at least twenty Conscripts in your force.", army = "guard",
    },
    big_and_loyal = {
      id = "big_and_loyal", nr = 18, name = "Big and Loyal",
      text = "One Ogryn or Bullgryn kills ten enemies in a single battle.", army = "guard",
    },
    small_and_sharp = {
      id = "small_and_sharp", nr = 19, name = "Small and Sharp",
      text = "One Ratling kills twelve enemies in a single battle.", army = "guard",
    },
    every_engine_running = {
      id = "every_engine_running", nr = 20, name = "Every Engine Running",
      text = "Win a battle with at least three vehicles of your own, and lose none of them.", army = "guard",
    },
    on_foot = {
      id = "on_foot", nr = 21, name = "On Foot",
      text = "Win a battle without any vehicle of your own, and destroy two enemy vehicles or monsters in it.",
      army = "guard",
    },
    field_promotion = {
      id = "field_promotion", nr = 22, name = "Field Promotion",
      text = "Win a battle in which three of your groups lost their leader and somebody else took over.",
      army = "guard",
    },
    one_good_shot = {
      id = "one_good_shot", nr = 23, name = "One Good Shot",
      text = "An ordinary Guardsman or a Conscript kills the leader of the enemy's force.", army = "guard",
    },
    nobody_left_behind = {
      id = "nobody_left_behind", nr = 24, name = "Nobody Left Behind",
      text = "Win a battle with at least eight wounded and nobody dead.", army = "guard",
    },
    proppa_krumpin = {
      id = "proppa_krumpin", nr = 25, name = "Proppa Krumpin'",
      text = "Your Orks kill forty enemies hand to hand in one battle.", army = "orks",
    },
    twice_as_loud = {
      id = "twice_as_loud", nr = 26, name = "Twice as Loud", text = "Start two Waaaghs in one battle, and win it.",
      army = "orks",
    },
    new_boss = {
      id = "new_boss", nr = 27, name = "New Boss",
      text = "Win a battle in which a challenger has beaten the boss of one of your mobs and taken his job.",
      army = "orks",
    },
    da_grots_did_it = {
      id = "da_grots_did_it", nr = 28, name = "Da Grots Did It",
      text = "Your Gretchin kill ten enemies between them in one battle.", army = "orks",
    },
    loadsa_scrap = {
      id = "loadsa_scrap", nr = 29, name = "Loadsa Scrap",
      text = "Destroy four enemy vehicles or monsters in one battle.", army = "orks",
    },
    over_before_dinner = {
      id = "over_before_dinner", nr = 30, name = "Over Before Dinner",
      text = "Win a battle of at least 600 points in less than five minutes.", army = "orks",
    },
    no_shootin = {
      id = "no_shootin", nr = 31, name = "No Shootin'",
      text = "Win a battle in which your Orks kill at least twenty enemies, all of them hand to hand.", army = "orks",
    },
    good_squigs = {
      id = "good_squigs", nr = 32, name = "Good Squigs",
      text = "Your Squig Herds kill ten enemies between them in one battle.", army = "orks",
    },
    sorry_ladz = {
      id = "sorry_ladz", nr = 33, name = "Sorry, Ladz",
      text = "Your Orks kill five of their own side in a battle, and you win it all the same.", army = "orks",
    },
    boss_against_boss = {
      id = "boss_against_boss", nr = 34, name = "Boss Against Boss",
      text = "Your Warboss kills the leader of the enemy's force.", army = "orks",
    },
    full_throttle = {
      id = "full_throttle", nr = 35, name = "Full Throttle",
      text = "Win a battle with at least four vehicles in your force.", army = "orks",
    },
    da_whole_lot = {
      id = "da_whole_lot", nr = 36, name = "Da Whole Lot",
      text = "Win a battle with at least eighty Orks and Gretchin.", army = "orks",
    },
    nothing_wasted = {
      id = "nothing_wasted", nr = 37, name = "Nothing Wasted",
      text = "Your creatures eat twenty-five bodies in one battle.", army = "tyranids",
    },
    nobody_thinking = {
      id = "nobody_thinking", nr = 38, name = "Nobody Thinking",
      text = "Win a battle after losing every synapse creature you brought, and at least two of them.",
      army = "tyranids",
    },
    behind_you = {
      id = "behind_you", nr = 39, name = "Behind You", text = "One Lictor kills eight enemies in a single battle.",
      army = "tyranids",
    },
    from_below = {
      id = "from_below", nr = 40, name = "From Below",
      text = "Your Raveners and Trygons kill fifteen enemies between them in one battle.", army = "tyranids",
    },
    there_are_always_more = {
      id = "there_are_always_more", nr = 41, name = "There Are Always More",
      text = "Win a battle in which sixty of your creatures were killed.", army = "tyranids",
    },
    claws_and_teeth = {
      id = "claws_and_teeth", nr = 42, name = "Claws and Teeth",
      text = "Your creatures kill forty enemies hand to hand in one battle.", army = "tyranids",
    },
    under_the_shadow = {
      id = "under_the_shadow", nr = 43, name = "Under the Shadow",
      text = "Kill ten enemies in one battle while your Shadow in the Warp is over it.", army = "tyranids",
    },
    only_the_small_ones = {
      id = "only_the_small_ones", nr = 44, name = "Only the Small Ones",
      text = "Win a battle of at least 600 points without a monster in your force.", army = "tyranids",
    },
    the_tyrant_walks = {
      id = "the_tyrant_walks", nr = 45, name = "The Tyrant Walks",
      text = "A Hive Tyrant kills twenty enemies in a single battle and can still fight at the end.", army = "tyranids",
    },
    small_teeth = {
      id = "small_teeth", nr = 46, name = "Small Teeth",
      text = "Your Ripper Swarms kill ten enemies between them in one battle.", army = "tyranids",
    },
    before_the_alarm = {
      id = "before_the_alarm", nr = 47, name = "Before the Alarm",
      text = "Win a battle of at least 600 points in less than five minutes.", army = "tyranids",
    },
    bad_dreams = {
      id = "bad_dreams", nr = 48, name = "Bad Dreams",
      text = "Your Zoanthropes kill ten enemies between them in one battle.", army = "tyranids",
    },
  },
}
