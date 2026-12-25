-- Types of battle. Without armies, every army can fight it. Generated: don't edit it by hand.
return {
  breakthrough = {
    id = "breakthrough", nr = 1, name = "Breakthrough", side = "attack", built_from = { "games_advance" },
    text = "You win at the far edge of the map, as in the game's Campaign, but only a third of your force has to get off it. The enemy falls back from line to line to stop you.",
    cause = "You get this when a force of yours is cut off, or when you want to reach a site behind the front. Whoever gets off the map can fight in your next battle, and the rest are lost.",
  },
  meeting_engagement = {
    id = "meeting_engagement", nr = 2, name = "Meeting Engagement", side = "attack", built_from = { "zones" },
    text = "Both sides arrive at the same time and fight over the middle of the map. The first to hold it for ten minutes in all wins, and less in a smaller battle.",
    cause = "Two armies are after the same empty site. The winner gets it with everything that's in it.",
  },
  assault_the_line = {
    id = "assault_the_line", nr = 3, name = "Assault the Line", side = "attack", built_from = { "zones", "garrison" },
    text = "Take three enemy positions, one behind the other. The enemy counter-attacks once, and you lose if your reserves run out before you've taken the third.",
    cause = "The enemy has held a site for two turns or more and has dug in. If you take it, you get its trenches, but they face your side, so they give less cover against a counter-attack.",
  },
  storm_the_stronghold = {
    id = "storm_the_stronghold", nr = 4, name = "Storm the Stronghold", side = "attack",
    built_from = { "destroy", "zones" },
    text = "The enemy is behind walls with plenty of guns and not many troops. Break through the wall and take the keep before you run out of time.",
    cause = "The site is a fortress with an enemy commander or a garrison in it. If you win, the enemy's troops at the other sites in that place lose morale, and those sites are easier to attack for two turns.",
  },
  bridgehead = {
    id = "bridgehead", nr = 5, name = "Bridgehead", side = "attack", built_from = { "zones", "map" },
    text = "Get across a river at one of three crossings and dig in with two fifths of your force on the other side. The enemy can only cover two of the crossings.",
    cause = "There's a river or a dyke between you and the sites you want. If you hold the crossing, you can attack all the sites behind it. If you don't, the enemy blows it up.",
  },
  street_by_street = {
    id = "street_by_street", nr = 6, name = "Street by Street", side = "attack", built_from = { "zones" },
    text = "Take nine city blocks, one after another, in 20 minutes. You attack each block from the one you took before it. The enemy leaves mines behind in the blocks it gives up.",
    cause = "A town only counts as yours when you hold all of it. The more blocks you take without shelling them, the bigger the bonus you get from the town afterwards.",
  },
  trench_raid = {
    id = "trench_raid", nr = 7, name = "Trench Raid", side = "attack", built_from = { "carry", "sight" },
    text = "Sneak into the enemy's trenches at night, take what you came for and get out again.",
    cause = "You need something the enemy has, such as a map, a prisoner or a key, and you aren't strong enough to take the whole site. What you bring back helps you in the next battle against that army.",
  },
  boarding_action = {
    id = "boarding_action", nr = 8, name = "Boarding Action", side = "attack", built_from = { "zones", "map" },
    text = "Fight your way through three decks of a ship to the bridge. The defenders can lock doors and let the air out of a deck.",
    cause = "Ships and stations can't be shelled without losing what's in them. If you win, you have a working ship or deck. If you lose, the crew seals it off so you can't get in.",
  },
  drop_assault = {
    id = "drop_assault", nr = 9, name = "Drop Assault", side = "attack", built_from = { "lands", "zones" },
    text = "You land in several places in the middle of enemy territory. Connect your landing zones, then fight your way out of them.",
    cause = "The enemy's front is too strong to break through, so you land behind it. If you win, the site is yours, and the enemy has to fight on two sides to get it back.",
  },
  decapitation = {
    id = "decapitation", nr = 10, name = "Decapitation", side = "attack", built_from = { "hunt" },
    text = "Kill one enemy leader. He's heavily guarded, and he'll run if he finds out you're coming.",
    cause = "An enemy leader has been seen near the front. If you kill him, his army attacks one site fewer each turn until it has a new leader. If he gets away, he comes back later with a stronger guard.",
  },
  hold_the_line = {
    id = "hold_the_line", nr = 11, name = "Hold the Line", side = "defence", built_from = { "zones", "spawns" },
    text = "Hold at least two of your three positions for ten minutes while waves of enemies attack from changing directions.",
    cause = "One of your sites is being attacked with everything the enemy has. If you hold it, that army is too weak to attack again for two turns.",
  },
  last_stand = {
    id = "last_stand", nr = 12, name = "Last Stand", side = "defence", built_from = { "spawns" },
    text = "There are too many enemies to beat and nobody is coming to help. You're scored on how long you last.",
    cause = "You're going to lose this site, but there are people and supplies behind it that have to be moved first. Every minute you last saves more of them.",
  },
  rearguard = {
    id = "rearguard", nr = 13, name = "Rearguard", side = "defence", built_from = { "zones" },
    text = "You have four lines of defence, one behind the other. Keep the enemy from getting past all of them for 15 minutes, and lose as few of your troops as you can.",
    cause = "You've lost a battle nearby and your army is pulling back. How well you do here decides how much of it gets away.",
  },
  relief = {
    id = "relief", nr = 14, name = "Relief", side = "defence", built_from = { "escort", "zones" },
    text = "One of your forces is surrounded, and a second one is coming to get it out. You control both, and win when two fifths of the second have held out there for a few minutes.",
    cause = "One of your garrisons has been cut off and is still holding out. If you reach it, those soldiers join you as veterans. If you don't, you lose them and the site.",
  },
  siege = {
    id = "siege", nr = 15, name = "Siege", side = "defence", built_from = { "spawns", "resources" },
    text = "Survive three big assaults with quiet periods in between. You don't get any new supplies, and the enemy decides when to attack.",
    cause = "Your supply line is cut, and nothing gets through until it's open again. If you survive, the enemy has no artillery left for the rest of the act.",
  },
  evacuation = {
    id = "evacuation", nr = 16, name = "Evacuation", side = "defence", built_from = { "hold", "escort" },
    text = "Hold a landing pad while ships load up. You decide when each one leaves, and everyone who isn't on board has to wait for the next.",
    cause = "The enemy is about to take this site, and there are still people in it. Everyone you get out comes with you. Everyone who stays behind is killed, taken prisoner or eaten, depending on which enemy gets there first.",
  },
  night_watch = {
    id = "night_watch", nr = 17, name = "Night Watch", side = "defence", built_from = { "dark", "zones" },
    text = "Survive from dusk until dawn around a few lights. The enemy is trying to put them out.",
    cause = "Creatures attack this site every night, and you can't leave because there are people or supplies here to guard. If you hold out until morning, you can find their nest by daylight and burn it, and the attacks stop.",
  },
  hold_the_breach = {
    id = "hold_the_breach", nr = 18, name = "Hold the Breach", side = "defence", built_from = { "hold" },
    text = "There's a hole in the wall and the whole enemy army is coming through it. Hold until it can be closed.",
    cause = "The enemy has blown a hole in a place you hold. If you can keep it out until the hole is closed, you still have the place. Otherwise you lose every site in it.",
  },
  convoy = {
    id = "convoy", nr = 19, name = "Convoy", side = "movement", built_from = { "escort" },
    text = "Get four vehicles down a long road. The enemy chooses where to attack them.",
    cause = "Two of your places have been cut off from each other, and you've lost the bonuses of both. If the vehicles arrive, you get them back. The enemy keeps whatever you lose on the way.",
  },
  fighting_withdrawal = {
    id = "fighting_withdrawal", nr = 20, name = "Fighting Withdrawal", side = "movement",
    built_from = { "games_advance" },
    text = "Go back the way you came while the enemy chases you and tries to cut you off.",
    cause = "You've gone too far, and the enemy is behind you. You lose the site either way, but everyone you bring home gets extra experience.",
  },
  pursuit = {
    id = "pursuit", nr = 21, name = "Pursuit", side = "movement", built_from = { "hunt" },
    text = "The enemy's troops are running for the edge of the map. Catch them before they get there. Some of them stay behind to slow you down.",
    cause = "You've just won a battle, and the survivors are getting away. The more of them you catch now, the fewer you have to fight in the next battle.",
  },
  infiltration = {
    id = "infiltration", nr = 22, name = "Infiltration", side = "movement", built_from = { "plans", "sight" },
    text = "Get a small force across the map without raising the alarm. The enemy patrols, listens for noise and follows footprints. If you're discovered, you have to fight your way out.",
    cause = "You need to get some of your troops into a site without the enemy knowing. If they're not seen, your next battle there starts with them already inside.",
  },
  lost_patrols = {
    id = "lost_patrols", nr = 23, name = "Lost Patrols", side = "movement", built_from = { "zones" },
    text = "Six of your groups are scattered across a map full of enemies. Bring them together before they're hunted down.",
    cause = "A battle or a storm has scattered your people. Everyone you find comes back with some experience, and the others are missing.",
  },
  ambush = {
    id = "ambush", nr = 24, name = "Ambush", side = "movement", built_from = { "plans" },
    text = "You choose the ground and the enemy walks into your trap. Destroy them before they can fight their way out.",
    cause = "You know which way the enemy is going to come, because you've read its orders or hold a site it has to pass. If you win, its next attack doesn't happen.",
  },
  walked_into_it = {
    id = "walked_into_it", nr = 25, name = "Walked Into It", side = "movement", built_from = { "plans" },
    text = "The enemy has ambushed you, and you have to get out.",
    cause = "You attacked a site without scouting it, or trusted the wrong person. If you get out, you find out how the enemy knew that you were coming.",
  },
  crossing = {
    id = "crossing", nr = 26, name = "Crossing", side = "movement", built_from = { "zones", "buffs" },
    text = "Get two thirds of your force across something dangerous, such as a river or an open deck, and hold the far side for a while. The enemy is watching the easiest way over.",
    cause = "The only way to the next site is in the open. Whoever gets across can hold the far side, and your heavy equipment follows a turn later.",
  },
  retrieve = {
    id = "retrieve", nr = 27, name = "Retrieve", side = "raids", built_from = { "carry" },
    text = "Find something and carry it off the map before the enemy does.",
    cause = "There's something useful at a site that isn't worth holding for any other reason. Whoever has it at the end can use it for the rest of the act.",
  },
  sabotage = {
    id = "sabotage", nr = 28, name = "Sabotage", side = "raids", built_from = { "destroy" },
    text = "Destroy four out of six targets, in any order. The enemy sends reinforcements to whichever one you're heading for.",
    cause = "The enemy is about to get something it needs from a site, such as fuel, tanks or a working vox mast. For each target you destroy it gets less of it.",
  },
  demolition = {
    id = "demolition", nr = 29, name = "Demolition", side = "raids", built_from = { "hold" },
    text = "Plant explosives and protect them until they go off, while the enemy tries to remove them.",
    cause = "You can't hold a site, and the enemy mustn't have it. If it blows up, nobody gets its bonus for the rest of the act.",
  },
  seal = {
    id = "seal", nr = 30, name = "Seal", side = "raids", built_from = { "hold" },
    text = "Close five tunnels while enemies keep coming out of them.",
    cause = "Enemies keep coming out of the ground in a place you hold. Close the tunnels and the attacks stop. The enemy can use any tunnel you leave open in later battles there.",
  },
  rescue = {
    id = "rescue", nr = 31, name = "Rescue", side = "raids", built_from = { "escort" },
    text = "Free a group of prisoners who can't fight and get them off the map.",
    cause = "You know where the enemy is keeping people, and it's going to move them soon. If they're yours, you get them back with all the experience they had.",
  },
  scavenge = {
    id = "scavenge", nr = 32, name = "Scavenge", side = "raids", built_from = { "loot" },
    text = "Carry off more supply crates than the other side.",
    cause = "A supply ship or a big battle has left a lot of supplies lying around. You keep what you carry off, and the enemy uses what it carries off against you.",
  },
  power_struggle = {
    id = "power_struggle", nr = 33, name = "Power Struggle", side = "raids", built_from = { "zones" },
    text = "There are three generators on the map. Whoever runs two of them controls the lights, doors and turrets, and wins after holding them for six minutes.",
    cause = "The site has a pump, a vox mast or a shield generator, and it works for whichever side runs it. If you win, it works for you until somebody turns it off.",
  },
  reconnaissance = {
    id = "reconnaissance", nr = 34, name = "Reconnaissance", side = "raids", built_from = { "reach" },
    text = "Find five things on the map and get back out. You can do it without fighting, and that's usually easier.",
    cause = "You're about to attack something large and don't know what's in there. For each thing you find, you learn one of the conditions of the real battle or see one enemy group before it starts.",
  },
  hunt = {
    id = "hunt", nr = 35, name = "Hunt", side = "bigger", built_from = { "patrol" },
    text = "Track down and kill one dangerous enemy that moves around and hides.",
    cause = "Something is killing people or eating garrisons near one of your sites. Until it's dead, that place gives you no bonus.",
  },
  clash_of_armour = {
    id = "clash_of_armour", nr = 36, name = "Clash of Armour", side = "bigger", built_from = { "vehicles" },
    text = "Mostly vehicles and monsters, with some infantry in between. You lose when your last heavy vehicle or monster is destroyed.",
    cause = "Both sides want a stretch of open ground that infantry can't hold. The winner can use vehicles anywhere on that world, and the loser has to repair its own first.",
  },
  battery = {
    id = "battery", nr = 37, name = "Battery", side = "bigger", built_from = { "ordnance", "reach" },
    text = "Both sides have heavy artillery. Get someone close enough to see the enemy's guns, so that yours can knock them out first.",
    cause = "Enemy artillery is in range of three of your sites and makes each battle there harder. If you knock it out, that stops, and you may get the guns.",
  },
  supply_war = {
    id = "supply_war", nr = 38, name = "Supply War", side = "bigger", built_from = { "escort" },
    text = "Get three supply carriers down the road before the enemy gets three of its own through.",
    cause = "Two armies need the same road. The one that gets its carriers through can use its support cards (artillery, aircraft and other help you call in) sooner in the next three battles.",
  },
  infestation = {
    id = "infestation", nr = 39, name = "Infestation", side = "bigger", built_from = { "spawns", "destroy" },
    text = "Destroy a number of nests. They keep producing new enemies until they're gone.",
    cause = "A nest has been left alone for too long. While it's there, the enemy gets free troops every turn. If you destroy it, they stop, unless somebody brings a new nest to that world.",
  },
  three_way_war = {
    id = "three_way_war", nr = 40, name = "Three-Way War", side = "bigger", built_from = { "spawns" },
    text = "Halfway through, a second enemy army arrives and attacks whichever side is winning. The last army holding the middle wins.",
    cause = "You've attacked a site that both of your enemies wanted. If you win, each of them has lost the army it sent.",
  },
  the_big_push = {
    id = "the_big_push", nr = 41, name = "The Big Push", armies = { "guard" }, built_from = { "ordnance", "zones" },
    text = "An artillery barrage moves forward on a timetable, and you have to stay close behind it. If you fall too far back, the enemy has time to come out of its bunkers.",
    cause = "Command wants a breakthrough and is using every gun it has. If it works, you take two sites at once. If it doesn't, you can't call in artillery for a while.",
  },
  hold_the_order = {
    id = "hold_the_order", nr = 42, name = "Hold the Order", armies = { "guard" }, built_from = { "hold" },
    text = "You've been ordered to hold a position until a set time, even though it isn't worth much. The enemy will let you leave, but leaving has consequences later in the campaign.",
    cause = "Command wants the enemy kept busy here while it does something else. If you stay, Command trusts you more and its plan works. If you leave, you save your soldiers, but the force that was counting on you takes heavy losses.",
  },
  count_the_living = {
    id = "count_the_living", nr = 43, name = "Count the Living", armies = { "guard" }, built_from = { "rescue" },
    text = "Find the survivors in a ruined district and get them out before it's shelled.",
    cause = "There are people in a district that's about to be destroyed. The ones you find come with you, and some of them want to fight.",
  },
  tank_column = {
    id = "tank_column", nr = 44, name = "Tank Column", armies = { "guard" }, built_from = { "escort" },
    text = "Your tanks can't stop, so your infantry has to go ahead of them, clear the mines and wire off the road, and kill any enemy who's waiting with a rocket launcher.",
    cause = "The tanks are needed at another battle, and they'll be too late if they stop. Each one that arrives is yours to use in the next battle there.",
  },
  burn_the_fields = {
    id = "burn_the_fields", nr = 45, name = "Burn the Fields", armies = { "guard" }, built_from = { "destroy", "fire" },
    text = "Destroy the supplies you can't carry before the enemy gets them.",
    cause = "You're losing a farm world to the Tyranids, and they grow by eating what's there. The more you burn, the fewer new creatures they get.",
  },
  proppa_scrap = {
    id = "proppa_scrap", nr = 46, name = "Proppa Scrap", armies = { "orks" }, built_from = { "waaagh" },
    text = "There's no objective here, just a big fight. You win by filling the Waaagh! bar three times. It fills up when Orks fight close together.",
    cause = "Two mobs have met, and there's no other enemy around, so they fight each other. The winner gets the other mob, and the campaign's count of how much noise your Orks have made goes up.",
  },
  loot_run = {
    id = "loot_run", nr = 47, name = "Loot Run", armies = { "orks" }, built_from = { "loot", "vehicles" },
    text = "Drive in, grab as much as you can and drive out again. The more you carry, the slower you are.",
    cause = "The enemy has a lot of loot here and isn't guarding it well. Loot pays for everything at your camp, and a mob that comes home with nothing starts arguing.",
  },
  krump_da_boss = {
    id = "krump_da_boss", nr = 48, name = "Krump da Boss", armies = { "orks" }, built_from = { "hunt" },
    text = "Two bosses fight it out in a ring while their mobs watch and occasionally join in. The last boss standing wins.",
    cause = "Another boss says he's in charge. If you win, his Orks join you. If you lose, some of yours go over to him.",
  },
  build_it_bigger = {
    id = "build_it_bigger", nr = 49, name = "Build It Bigger", armies = { "orks" }, built_from = { "carry", "hold" },
    text = "Your Meks are building a machine in the middle of the battle. Bring them parts and keep the enemy off them until it's finished.",
    cause = "A Mek wants to build a machine, and this is the only place with the parts he needs. If it's finished, you can use it in this battle and in the next three.",
  },
  race = {
    id = "race", nr = 50, name = "Race", armies = { "orks" }, built_from = { "reach", "vehicles" },
    text = "Get to the other side of the map first. You're allowed to shoot at the other racers.",
    cause = "Two mobs both want to be the first to reach some loot, and they've made a bet about it. The winner gets the loot and the loser's fastest vehicle.",
  },
  consume = {
    id = "consume", nr = 51, name = "Consume", armies = { "tyranids" }, built_from = { "bodies" },
    text = "Eat enough bodies from either side: 115 in a battle of 200 points, and 150 in one of 600. The enemy burns them or carries them off to stop you.",
    cause = "There's been a big battle, and the dead haven't been collected. This is the quickest way for the swarm to grow.",
  },
  root_the_towers = {
    id = "root_the_towers", nr = 52, name = "Root the Towers", armies = { "tyranids" },
    built_from = { "hold", "spawns" },
    text = "Grow three living towers and protect them until two are fully grown. The enemy brings flamers.",
    cause = "The swarm wants to stay on a world. Every tower that survives feeds it each turn until somebody cuts it down.",
  },
  vanguard = {
    id = "vanguard", nr = 53, name = "Vanguard", armies = { "tyranids" }, built_from = { "plans", "hunt" },
    text = "You have three hunters, and the enemy has a whole garrison that doesn't know they're there. Kill the officers without being found. A few blows are enough for each.",
    cause = "A garrison is about to call for help. If its officers die first, the call never goes out, and no reinforcements arrive when you attack the site a turn later.",
  },
  drown_them = {
    id = "drown_them", nr = 54, name = "Drown Them", armies = { "tyranids" }, built_from = { "spawns" },
    text = "You have three times as many creatures as usual and nine minutes to overrun a very well-armed enemy. In a smaller battle it's less.",
    cause = "The enemy has more guns than you can fight in the normal way, and you've got plenty of creatures and little time. If you win, you can eat the creatures you lost.",
  },
  birth = {
    id = "birth", nr = 55, name = "Birth", armies = { "tyranids" }, built_from = { "hold" },
    text = "Protect a huge creature until it hatches. When it does, you get to control it.",
    cause = "The swarm has put a lot of Biomatter, the food it grows from, into one creature. If it hatches, you can use it for the rest of the act. If the enemy kills it first, all of that is gone.",
  },
}
