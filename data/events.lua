-- Events between battles. Without an army, anybody can get it. Generated: don't edit it by hand.
return {
  ship_calling_help_soldiers = {
    id = "ship_calling_help_soldiers", nr = 1,
    text = "A ship is calling for help, and one of your soldiers recognises the voice of somebody he knows.",
    choices = {
      "If you send a group, it misses the next battle and usually brings back survivors who join you, but sometimes it never returns.",
      "If you ignore the call, the soldier loses morale for the rest of the act.",
    },
  },
  own_soldiers_stealing_supplies = {
    id = "own_soldiers_stealing_supplies", nr = 2,
    text = "One of your own soldiers has been stealing supplies and selling them.",
    choices = { "If you punish him, it stops.", "If you let him trade for you instead, he sells you one rare item each act." },
  },
  people_place_hold_starving = {
    id = "people_place_hold_starving", nr = 3,
    text = "The people in a place you hold are starving, because you've lost the place their food came from. Feeding them from your own stores costs you a turn's income. Otherwise you lose that place's bonus for three turns. If you let them starve twice, they start helping the enemy.",
  },
  another_regiment_another_ork = {
    id = "another_regiment_another_ork", nr = 4,
    text = "Another regiment, or another Ork warband, wants one of your best soldiers.",
    choices = {
      "If you let him go, he sends you a warning later in the campaign, when his new side is about to attack you.",
      "If you keep him, he's annoyed about it and earns no experience for five battles.",
    },
  },
  enemies_about_fight_each = {
    id = "enemies_about_fight_each", nr = 5, text = "Your two enemies are about to fight each other over a site.",
    choices = {
      "If you stay out of it, both of them lose troops.",
      "If you turn up late, you can take the site from the winner, who only has half a force left.",
    },
  },
  lot_soldiers_ill_because = {
    id = "lot_soldiers_ill_because", nr = 6,
    text = "A lot of your soldiers are ill, because your base is overcrowded. Rest for a turn, or fight the next battle with everyone at three quarters health.",
  },
  find_crate_nobody_will = {
    id = "find_crate_nobody_will", nr = 7,
    text = "You find a crate, and nobody will say whose it is. If you open it, you get a weapon from another army. One time in three, the people it belongs to turn up in your next battle to get it back.",
  },
  rival_enemy_commander_keep = {
    id = "rival_enemy_commander_keep", nr = 8,
    text = "Your rival, the enemy commander you keep running into, has sent you a message.",
    choices = {
      "If you answer it, he tells you where he'll attack next, and he's telling the truth about half of the time.",
      "If you find out where it was sent from instead, you can attack him there.",
    },
  },
  soldiers_havent_got_since = {
    id = "soldiers_havent_got_since", nr = 9,
    text = "Two of your soldiers haven't got on since one of them left the other behind in a battle.",
    choices = {
      "Split them up, and one of them has to change groups.",
      "Keep them together, and after three battles they've either become friends or one of them asks to leave.",
    },
  },
  going_lose_site_soon = {
    id = "going_lose_site_soon", nr = 10, text = "You're going to lose a site soon.",
    choices = {
      "You can fortify it, so the troops there hold out for longer.",
      "Or you can rig it with explosives, which kill a lot of the enemy when they take it, but then nobody gets the site's bonus for the rest of the act.",
    },
  },
  soldier_army_own_kind = {
    id = "soldier_army_own_kind", nr = 11,
    text = "A soldier from an army of your own kind, who fought against you last week, wants to change sides. He knows how the enemy plans its attacks, so if you take him, you see its targets one turn earlier. One time in four he's a spy, and the enemy sees your targets instead.",
  },
  pass_wreckage_battle_werent = {
    id = "pass_wreckage_battle_werent", nr = 12,
    text = "You pass the wreckage of a battle you weren't in. Searching it takes a turn. You get a vehicle or a heavy weapon, and find out who lost there.",
  },
  soldiers_want_stop_bury = {
    id = "soldiers_want_stop_bury", nr = 13,
    text = "Your soldiers want to stop and bury the dead from the last battle. It takes a turn, and after that nobody loses morale for those deaths any more. If you say no, everyone starts the next three battles with less morale.",
  },
  someone_offers_weapon_obviously = {
    id = "someone_offers_weapon_obviously", nr = 14,
    text = "Someone offers you a weapon that's obviously stolen. If you take it, you can use it until its owner finds you, and then you have to give it back, pay him or fight him.",
  },
  local_guide_says_knows = {
    id = "local_guide_says_knows", nr = 15,
    text = "A local guide says he knows a shortcut. If you follow him, you start the next battle behind the enemy. But if his home was destroyed because of you, he leads you into a trap.",
  },
  youve_found_good_place = {
    id = "youve_found_good_place", nr = 16,
    text = "You've found a good place to rest, but you can hear tapping inside the walls.",
    choices = {
      "If you have a look, you find either a tunnel into the next site or a Tyranid nest that you have to fight.",
      "If you move on, nobody gets any sleep and everyone starts the next battle tired.",
    },
  },
  people_place_gave_asking = {
    id = "people_place_gave_asking", nr = 17,
    text = "People in a place you gave up are asking when you're coming back.",
    choices = {
      "If you promise to, you have to win it back before the act ends, and then they join you. If you break your promise, no place on that world will help you again.",
      "If you tell them you aren't coming, some of them leave and make their own way to you.",
    },
  },
  find_diary_belongs_soldiers = {
    id = "find_diary_belongs_soldiers", nr = 18, text = "You find a diary that belongs to one of your soldiers.",
    choices = {
      "If you read it, you learn who in your army is close to breaking down.",
      "If you give it back unread, the soldier trusts you, and warns you about one bad event before it happens.",
    },
  },
  map_date_sites_arent = {
    id = "map_date_sites_arent", nr = 19,
    text = "Your map is out of date, and two of the sites aren't what you thought they were. Spend a turn on scouting, or you get the Wrong Map condition in your next battle on that world: the briefing shows you a different map from the one you fight on.",
  },
  sites_under_attack_only = {
    id = "sites_under_attack_only", nr = 20,
    text = "Two of your sites are under attack, and you only have enough fuel to reach one of them. The other has to manage by itself. If it holds out, the people there are angry and you don't get its bonus for three turns.",
  },
  voice_vox_repeats_something = {
    id = "voice_vox_repeats_something", nr = 21,
    text = "A voice on your vox repeats something you said yesterday, so somebody is listening to you. You can stay off the vox for a battle, which means no artillery or other support cards. Or you can mention a false meeting place and ambush whoever turns up.",
  },
  fighting_army_own_kind = {
    id = "fighting_army_own_kind", nr = 22,
    text = "You're fighting an army of your own kind, and one of your soldiers has an old friend on the other side.",
    choices = {
      "If you let him send a message, the two groups may refuse to shoot at each other when they meet.",
      "If you forbid it, he sends one anyway, and you don't find out until they meet.",
    },
  },
  youve_held_all_sites = {
    id = "youve_held_all_sites", nr = 23,
    text = "You've held all your sites for three turns, and your soldiers have nothing to do. A game raises everyone's morale, training gives your newest recruits some experience, and a day of sleep heals the lightly wounded. You can pick one.",
  },
  new_orders_arrive_theyre = {
    id = "new_orders_arrive_theyre", nr = 24, army = "guard",
    text = "New orders arrive, and they're based on a map that's two weeks old.",
    choices = {
      "If you follow them, you gain standing and lose the turn.",
      "If you argue, you don't have to go, but you use up a favour that you could have traded for artillery.",
      "You can also say the orders never arrived. That works twice, and the third time command treats it as a refusal.",
    },
  },
  soldiers_ran_away_last = {
    id = "soldiers_ran_away_last", nr = 25, army = "guard",
    text = "One of your soldiers ran away in the last battle, and the Commissar wants to shoot him as an example to the others.",
    choices = {
      "If you let him, you lose the soldier and nobody runs in the next three battles.",
      "If you step in, you keep him, and he never runs again.",
    },
  },
  six_tanks_delivered_regiment = {
    id = "six_tanks_delivered_regiment", nr = 26, army = "guard",
    text = "Six tanks have been delivered to you for a regiment that doesn't exist any more.",
    choices = {
      "If you report it, command takes them back and you gain standing.",
      "If you repaint them, you have one tank that works and five for spare parts, until somebody from command comes to count them.",
    },
  },
  get_box_medals_more = {
    id = "get_box_medals_more", nr = 27, army = "guard",
    text = "You get a box of medals, and there are more medals in it than names on the list.",
    choices = {
      "If you give the extra ones to living soldiers, they get experience.",
      "If you give them to the dead, everyone who knew them gets morale.",
    },
  },
  command_sent_400_recruits = {
    id = "command_sent_400_recruits", nr = 28, army = "guard",
    text = "Command has sent you 400 recruits with two weeks of training, because it has nobody else left.",
    choices = {
      "Take all of them, and you have cheap Conscripts for the rest of the act, but a lot of them die in every battle.",
      "Pick the ten best and train them, and command sends the others straight into battle somewhere else.",
    },
  },
  regiments_priest_buried_too = {
    id = "regiments_priest_buried_too", nr = 29, army = "guard",
    text = "The regiment's priest has buried too many people and is losing his faith.",
    choices = {
      "If you talk to him, it costs you a turn and he's a better Priest than before.",
      "If you only keep him busy, he carries on until the next heavy loss, and then he leaves.",
    },
  },
  munitorum_which_supplies_army = {
    id = "munitorum_which_supplies_army", nr = 30, army = "guard",
    text = "The Munitorum, which supplies the army, says you've used up too many boots. Pay for them, or explain yourself. That costs no money, but an inspector comes along to your next battle and you have to keep him alive.",
  },
  regiment_next_stopped_answering = {
    id = "regiment_next_stopped_answering", nr = 31, army = "guard",
    text = "The regiment next to you has stopped answering.",
    choices = {
      "If you send a patrol, you find out which enemy is coming a turn before it reaches you.",
      "If you cover their part of the front as well, you hold it, but your force is split in the next battle.",
    },
  },
  soldiers_won_valuable_piece = {
    id = "soldiers_won_valuable_piece", nr = 32, army = "guard",
    text = "One of your soldiers has won a valuable piece of equipment in a card game and won't say who it belonged to. He can keep it and use it. Or you can make him give it back, and the section it came from joins you for one battle to thank you.",
  },
  general_wants_visit_front = {
    id = "general_wants_visit_front", nr = 33, army = "guard", text = "A general wants to visit the front.",
    choices = {
      "If you show him a quiet part of it, he goes home happy, and you gain standing.",
      "If you show him where the fighting is, he may be killed. If he survives, he sends you more supplies.",
    },
  },
  mail_arrived_soldiers_dead = {
    id = "mail_arrived_soldiers_dead", nr = 34, army = "guard",
    text = "The mail has arrived, and some of it is for soldiers who are dead. If you read those letters out, everybody loses some morale now and fights harder in the next battle. Sending them back with a note takes your officers a whole evening. Nobody plans the next battle, so you have no briefing.",
  },
  child_stowed_away_ship = {
    id = "child_stowed_away_ship", nr = 35, army = "guard", text = "A child has stowed away on your ship.",
    choices = {
      "If you keep her, everyone's morale is a little higher for as long as she's safe, and a lot lower if the hub is attacked.",
      "If you find a family for her, it costs you a turn, and they send you food.",
    },
  },
  navy_owes_strike_orbit = {
    id = "navy_owes_strike_orbit", nr = 36, army = "guard",
    text = "The Navy owes you a strike from orbit because you helped one of its crews. Use it in the next battle, or save it for a later one and risk that the ship has left by then.",
  },
  boss_asleep_after_big = {
    id = "boss_asleep_after_big", nr = 37, army = "orks",
    text = "The boss is asleep after a big meal, and another Ork is standing over him with an axe.",
    choices = {
      "If you shout, the boss wakes up and there's a fair fight.",
      "If you keep quiet, you probably have a new boss. He knows that you helped him, so his mob does what you say in the next battle.",
    },
  },
  meks_each_built_half = {
    id = "meks_each_built_half", nr = 38, army = "orks",
    text = "Two Meks have each built half of a machine, and the halves don't fit together because the Meks aren't speaking to each other.",
    choices = {
      "If you make them join it up, you have a strange vehicle for three battles before it falls apart.",
      "If you let each of them keep his half, you get no vehicle, but both Meks are happy.",
    },
  },
  boyz_found_lot_red = {
    id = "boyz_found_lot_red", nr = 39, army = "orks",
    text = "One of the Boyz has found a lot of red paint and painted all your vehicles. They go faster now, because Orks believe that red ones do, but the enemy sees them from further away. If you make him scrub it off, the Boyz sulk and have less morale for one battle.",
  },
  boyz_says_bigger_fight = {
    id = "boyz_says_bigger_fight", nr = 40, army = "orks",
    text = "One of the Boyz says there's a bigger fight on another world. Going to look costs you a turn. Half of the time he's right, and you can join in on either side. If you thump him for making things up, everybody enjoys watching it and their itch drops.",
  },
  boyz_eaten_too_many = {
    id = "boyz_eaten_too_many", nr = 41, army = "orks",
    text = "The Boyz have eaten too many Grots, their small servants, and the Grots have formed a committee to complain.",
    choices = {
      "If you listen to them, they get helmets and stop running away so easily.",
      "If you eat the chairman, they run away sooner than ever, but there won't be another committee.",
    },
  },
  trader_wants_loot_map = {
    id = "trader_wants_loot_map", nr = 42, army = "orks",
    text = "A trader wants Loot for a map of a place you're about to attack.",
    choices = {
      "If you pay him, you know where the best things are kept there.",
      "If you just take the map, he tells the enemy where one of your mobs is camped.",
    },
  },
  squigs_biting_animals_orks = {
    id = "squigs_biting_animals_orks", nr = 43, army = "orks",
    text = "The squigs, the biting animals that Orks breed for food, have got out because nobody fed them. You can spend a turn catching them, or leave them loose and call it training. Then everyone gets a little experience, and three Boyz get bitten badly enough to miss a battle.",
  },
  boyz_found_barrel_very = {
    id = "boyz_found_barrel_very", nr = 44, army = "orks",
    text = "One of the Boyz has found a barrel of very old beer in a wreck. If they drink it before the next battle, nobody can be pinned, but nobody can shoot straight either. If you save it for afterwards, the wounded recover a battle sooner.",
  },
  weirdboy_ork_psychic_powers = {
    id = "weirdboy_ork_psychic_powers", nr = 45, army = "orks",
    text = "The Weirdboy, an Ork with psychic powers, says something terrible is coming. Getting ready for it costs you a turn. If you ignore him, nothing happens two times out of three, but when he's right there's a very strong enemy in your next battle.",
  },
  mobs_hasnt_decent_fight = {
    id = "mobs_hasnt_decent_fight", nr = 46, army = "orks",
    text = "One of your mobs hasn't had a decent fight for a while and wants to leave and start its own warband.",
    choices = {
      "If you fight them over it, the winner takes over the loser's mob.",
      "If you let them go, you meet them again later. The mob is bigger by then, and still friendly.",
    },
  },
  prisoners_makes_boyz_laugh = {
    id = "prisoners_makes_boyz_laugh", nr = 47, army = "orks", text = "One of your prisoners makes the Boyz laugh.",
    choices = {
      "If you keep him, the itch builds more slowly in the camp.",
      "If you ransom him with the others, you get more Loot, but he tells his side where your camp is.",
    },
  },
  camp_getting_too_crowded = {
    id = "camp_getting_too_crowded", nr = 48, army = "orks",
    text = "The camp is getting too crowded, because Orks keep joining when you win. Move it and lose a turn, or let everyone fight until there's room. Then you lose about ten Boyz, and the ones who are left are bigger.",
  },
  broods_eaten_something_changed = {
    id = "broods_eaten_something_changed", nr = 49, army = "tyranids",
    text = "One of your broods has eaten something that changed it. Keep the change, which is one random strength and one random weakness, or dissolve the brood for Biomatter.",
  },
  group_refugees_walking_straight = {
    id = "group_refugees_walking_straight", nr = 50, army = "tyranids",
    text = "A group of refugees is walking straight towards you. You can eat them now, or follow them home without being seen and find out where the others are hiding. That gives you an extra battle with a lot of food in it.",
  },
  something_swarm_ate_infected = {
    id = "something_swarm_ate_infected", nr = 51, army = "tyranids",
    text = "Something the swarm ate has infected one of the pools where new creatures grow.",
    choices = {
      "If you empty the pool, you can't use it for two turns.",
      "If you leave it alone, you get a creature that's stronger than normal and doesn't always obey.",
    },
  },
  lictor_scouts_hasnt_come = {
    id = "lictor_scouts_hasnt_come", nr = 52, army = "tyranids",
    text = "A Lictor, one of your scouts, hasn't come back, but it's still sending signals.",
    choices = {
      "If you go to where they're coming from, you find either the Lictor and a site it has scouted for you, or the enemies who caught it.",
      "If you give it up, the enemy studies it, and your next battle is a little harder.",
    },
  },
  synapse_creatures_ones_control = {
    id = "synapse_creatures_ones_control", nr = 53, army = "tyranids",
    text = "Two synapse creatures, the ones that control the rest of the swarm, have been close to each other for so long that their bodies have started to grow together.",
    choices = {
      "Merge them, and you have a single one that can control creatures twice as far away.",
      "Keep them apart, and you have two that are stronger when they're near each other.",
    },
  },
  bitterly_cold_moving_costs = {
    id = "bitterly_cold_moving_costs", nr = 54, army = "tyranids",
    text = "It's bitterly cold, and moving costs more food than you're finding. The swarm can hibernate for a turn and heal completely. If it keeps moving, your weakest brood dies.",
  },
  youve_found_creature_belongs = {
    id = "youve_found_creature_belongs", nr = 55, army = "tyranids",
    text = "You've found a creature that belongs to another hive fleet.",
    choices = {
      "If you study it, you learn what the other fleet is planning.",
      "If you eat it, you get Biomatter, but that fleet finds out where you are.",
    },
  },
  sel_marchetti_interrogator_studies = {
    id = "sel_marchetti_interrogator_studies", nr = 56, army = "tyranids",
    text = "Sel Marchetti, the interrogator who studies the swarm for the Imperium, has left food outside her camp.",
    choices = {
      "If you take it, you get a little Biomatter, but she learns what you eat and warns the Guard which site you'll go for next.",
      "If you leave the food alone, she only finds a piece of shell that one of your creatures has shed. She's so busy studying it that she sends the Guard no warnings for three turns.",
    },
  },
  swarm_grown_faster_than = {
    id = "swarm_grown_faster_than", nr = 57, army = "tyranids",
    text = "The swarm has grown faster than it has eaten, and there isn't enough food for all of it.",
    choices = {
      "You can send one brood off on its own, and later it comes back larger or not at all.",
      "Otherwise the whole swarm goes hungry and is weaker in the next battle.",
    },
  },
  failed_experiments_still_alive = {
    id = "failed_experiments_still_alive", nr = 58, army = "tyranids",
    text = "One of your failed experiments is still alive. In a battle it's very strong, but it attacks whatever is closest, including your own creatures. If you take it apart instead, you can choose your next adaptation from three instead of two.",
  },
  enemy_started_burning_dead = {
    id = "enemy_started_burning_dead", nr = 59, army = "tyranids",
    text = "The enemy has started burning its dead because you've been eating them.",
    choices = {
      "If you attack a turn early, you get to the bodies first, but only with the creatures that have healed by then.",
      "If you leave the bodies, you have to eat the living instead.",
    },
  },
  another_part_swarm_close = {
    id = "another_part_swarm_close", nr = 60, army = "tyranids",
    text = "Another part of the swarm is close enough to hear you.",
    choices = {
      "If you call it, you get a large force for one battle, but the Imperium notices, and the alarm goes up.",
      "If you stay quiet, the alarm stays where it is.",
    },
  },
}
