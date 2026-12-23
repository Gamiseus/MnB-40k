-- What every campaign shares. Generated: don't edit it by hand.
return {
  acts = {
    {
      act = 1, battles = 16, points = { 300, 400 },
      text = "Act one is 16 battles of 300 to 400 points around Vesper. You learn how your army works and collect what you need to survive.",
    },
    {
      act = 2, battles = 26, points = { 400, 600 },
      text = "Act two is 26 battles of 400 to 600 points. The war reaches the Calder system and the nearest part of Hollin. There's more to do than you have turns for, so you choose who to help.",
    },
    {
      act = 3, battles = 22, points = { 600, 600 },
      text = "Act three is 22 battles of 600 points. The rest of the Hollin system opens up, and you also go back to places you already know. You make a choice here that splits the story in two, with different battles on each side.",
    },
    {
      act = 4, battles = 16, points = { 600, 900 },
      text = "Act four is 16 battles of 600 to 900 points, most of them around Vesper. All three armies are heading for the docks, and what you did earlier decides how hard these battles are.",
    },
  },
  lengths = { short = 40, normal = 80, long = 160 },
  totals = {
    {
      army = "guard",
      text = "The Guard count the people they've found, the ships that can carry them, what they know about the distress call, how much command trusts them (their standing), and how much the swarm has eaten.",
    },
    {
      army = "orks",
      text = "The Orks count the mobs (groups of Orks) that follow them, the parts for a big machine their Meks (mechanics) are building, how much noise they've made by fighting, and what the other bosses think of them.",
    },
    {
      army = "tyranids",
      text = "The Tyranids count what they've eaten, how much the Imperium knows about them (the alarm), what they've learned, and how many ways they have into the docks.",
    },
  },
  offers = {
    story_battles = {
      id = "story_battles", nr = 1, name = "Story battles",
      text = "Story battles are written by hand. They stay available until the act ends, but if you've lost the place they're in, you have to win it back first. The first and last battles of an act happen either way.",
    },
    attacks = {
      id = "attacks", nr = 2, name = "Attacks",
      text = "Attacks are on sites that you need. If your vehicles are out of fuel, the map offers you a refinery. If you've just lost your food, it offers you a way to get it back.",
    },
    relief = {
      id = "relief", nr = 3, name = "Relief",
      text = "Relief means one of your own sites is under attack. You see what you'd lose, and you can go and help or leave it to the troops there.",
    },
    errands = {
      id = "errands", nr = 4, name = "Errands",
      text = "Errands are small jobs of 200 points, and you pick exactly who goes. Somebody needs help, such as a farmer whose family is behind enemy lines or a Mek who needs a part, and pays you with whatever they have. Later they come back with a better-paid job.",
    },
    personal_battles = {
      id = "personal_battles", nr = 5, name = "Personal battles",
      text = "Personal battles are about one of your own soldiers who has been with you for a while. For example, the enemy commander he once wounded is looking for him, or the town he comes from is under attack. If you win, he gets a trait or a piece of equipment that nobody else can have. If you ignore it, he may go there by himself.",
    },
    rest = {
      id = "rest", nr = 6, name = "Rest",
      text = "Rest means you don't fight. Your wounded recover, but the enemy still attacks.",
    },
  },
  errand_points = 200,
  missing = {
    {
      army = "orks",
      text = "Orks take prisoners and make them work. Yours are taken to the cells on Bridle, a prison moon, because there's no other prison in the three systems. As long as they're there, you can go and free them, and the map warns you before they're moved. In acts three and four the Orks take new prisoners straight to Da Big Scrap, their scrapyard moon, and the only ones you can get back from there are story characters.",
    },
    {
      army = "guard",
      text = "The Guard normally shoot the Orks they catch, but an inquisitor pays for live ones and keeps them on Bridle. An Ork player can break his Boyz out of the same cells.",
    },
    {
      army = "tyranids",
      text = "Tyranids don't take prisoners. Some of your people get away and hide, and you have three turns to find them before the swarm does. After that they're dead.",
    },
  },
  joins = {
    {
      army = "guard", text = "Conscripts arrive when you've lost fifty soldiers, because command has nobody else left.",
    },
    { army = "guard", text = "Krieg Grenadiers and Officers of the Fleet are sent when command trusts you." },
    { army = "guard", text = "Ministorum Priests and Standard Bearers come from Saint Orlan's Rest." },
    { army = "guard", text = "Astropaths come from the astropathic choir on Relay Hill." },
    {
      army = "guard",
      text = "Combat Servitors, Armoured Sentinels, Hydras and the Rogal Dorn come from Anvil Secundus.",
    },
    {
      army = "guard",
      text = "Mortar, autocannon and missile crews, Masters of Ordnance and Basilisks come from the Proving Ground on Anvil Secundus.",
    },
    { army = "guard", text = "Hellhounds and Tauroxes come from Gant's Furnace, where the fuel is." },
    {
      army = "guard",
      text = "Rough Riders and Centaurs come from Harrow's Tithe, which has the horses and the tractors.",
    },
    {
      army = "guard",
      text = "Ratling Spotters come once one of your Ratlings has survived five battles. He writes home, and his relatives come to join him.",
    },
    {
      army = "orks",
      text = "Once you have three mobs, every new mob brings Big Shoota Boyz, Rokkit Boyz and 'Ard Boyz.",
    },
    {
      army = "orks", text = "Bannernobz want to carry the banner of somebody who wins, so you need five wins in a row.",
    },
    {
      army = "orks",
      text = "Squig Herds, Snotlings, Squighog Boyz, the Beastboss and the Kill Rig come from Squig Town, if you get on with Old Snagrot, who breeds the squigs there.",
    },
    { army = "orks", text = "Spanners, Big Meks, Killa Kans and Mek Guns come from Mek Row." },
    {
      army = "orks",
      text = "Warbikers, Boom Buggies and Deffkoptas come from Da Track. Boss Redwheel lends them to anyone who can drive well.",
    },
    {
      army = "orks",
      text = "Snipa Boyz come from Da Kernel, a Blood Axe boss, if you get on with him. His other Orks make fun of them for aiming, so they're glad to leave.",
    },
    { army = "orks", text = "Burna Boyz come from Gant's Furnace, where the fuel for their burnas is made." },
    {
      army = "orks",
      text = "Breacha Boyz come from Quarry Nine, where the prisoners taught them how to blow things up.",
    },
    { army = "orks", text = "You make a Looted Wagon yourself, from any tank you've captured." },
    {
      army = "tyranids",
      text = "Mucolid Spores appear after the enemy has used aircraft against you often enough, and Pyrovores after it has used fire.",
    },
    {
      army = "tyranids",
      text = "The Broodlord comes from the space hulk, where Genestealers have been living for centuries.",
    },
    { army = "tyranids", text = "Von Ryan's Leapers appear when you've won three battles with Lictors." },
    {
      army = "tyranids",
      text = "Hive Guard and the Tyrannofex appear after you've destroyed five vehicles, because they're made for killing them.",
    },
    { army = "tyranids", text = "Tyrant Guard grow after you've lost a synapse creature to a sniper or an assassin." },
    {
      army = "tyranids", text = "Neurolictors, Neurotyrants and Maleceptors appear after you've eaten three psykers.",
    },
    {
      army = "tyranids",
      text = "The Hyperadapted Ravener and the Trygon need three battles in which you've used tunnels.",
    },
    { army = "tyranids", text = "A Tyranid Prime is what a Warrior turns into if it survives eight battles." },
    {
      army = "tyranids",
      text = "The Screamer-Killer, the Haruspex and the Psychophage each need a place that you've eaten completely.",
    },
    {
      army = "tyranids",
      text = "A Norn Emissary has to be grown over a whole act in the crashed hive ship, and the enemy will try to stop it.",
    },
  },
  stations = {
    picking_a_battle = {
      id = "picking_a_battle", nr = 1, name = "Picking a battle", guard = "Bridge", orks = "Boss pole",
      tyranids = "Synaptic nexus",
    },
    your_people = {
      id = "your_people", nr = 2, name = "Your people", guard = "Barracks", orks = "The mob",
      tyranids = "Brood chambers",
    },
    equipment = {
      id = "equipment", nr = 3, name = "Equipment", guard = "Armoury", orks = "Mek's shop",
      tyranids = "Adaptation pool",
    },
    healing = { id = "healing", nr = 4, name = "Healing", guard = "Medicae", orks = "Dok's tent", tyranids = "Reclamation sac" },
    support_cards = {
      id = "support_cards", nr = 5, name = "Support cards", guard = "Vox room", orks = "Signal tower",
      tyranids = "Spore vents",
    },
    your_history = {
      id = "your_history", nr = 6, name = "Your history", guard = "Shrine and wall of names", orks = "Trophy rack",
      tyranids = "Genetic memory",
    },
    leaving_for_battle = {
      id = "leaving_for_battle", nr = 7, name = "Leaving for battle", guard = "Lander", orks = "Trukk ramp",
      tyranids = "Launch cyst",
    },
  },
  improvements = {
    more_beds = { id = "more_beds", nr = 1, name = "More beds", text = "More beds. One more wounded soldier recovers each turn." },
    better_training = {
      id = "better_training", nr = 2, name = "Better training",
      text = "Better training, so recruits arrive with one promotion.",
    },
    bigger_workshop = {
      id = "bigger_workshop", nr = 3, name = "A bigger workshop",
      text = "A bigger workshop, where vehicles and monsters are fully repaired between battles.",
    },
    listening_post = {
      id = "listening_post", nr = 4, name = "A listening post",
      text = "A listening post, which shows you one enemy condition before you choose a battle.",
    },
    more_storage = {
      id = "more_storage", nr = 5, name = "More storage",
      text = "More storage, so you can keep more supplies between battles and get through a turn or two without a supply line.",
    },
    somewhere_to_unwind = {
      id = "somewhere_to_unwind", nr = 6, name = "Somewhere to unwind",
      text = "Somewhere to unwind, such as a chapel or a bigger fire, so losses hurt morale less.",
      armies = { "guard", "orks" },
    },
    second_landing_craft_or_ramp = {
      id = "second_landing_craft_or_ramp", nr = 7, name = "A second landing craft or ramp",
      text = "A second landing craft or ramp. Your reserves arrive sooner.",
    },
    bigger_memorial = {
      id = "bigger_memorial", nr = 8, name = "A bigger memorial",
      text = "A bigger memorial. Every name on it gives a little morale to the soldiers who knew that person.",
      armies = { "guard", "orks" },
    },
  },
  traits = {
    steady = { id = "steady", nr = 1, name = "Steady", when = "after ten battles", text = "Gets pinned half as often." },
    hates_orks = {
      id = "hates_orks", nr = 2, name = "Hates Orks", when = "after an Ork has killed a friend of his",
      text = "He fights better against them, but won't stop shooting at them when you tell him to. He can also hate Tyranids or enemy officers.",
    },
    lucky = {
      id = "lucky", nr = 3, name = "Lucky", when = "after going down three times and surviving",
      text = "He survives one more hit that should have killed him.",
    },
    tank_shy = {
      id = "tank_shy", nr = 4, name = "Tank-Shy", when = "after nearly being run over",
      text = "Loses morale near enemy vehicles, but is better at destroying them.",
    },
    night_eyes = {
      id = "night_eyes", nr = 5, name = "Night Eyes", when = "after three battles in the dark",
      text = "Sees better at night.",
    },
    hoarder = { id = "hoarder", nr = 6, name = "Hoarder", when = "after opening a lot of crates", text = "Finds more in them." },
    shaky = {
      id = "shaky", nr = 7, name = "Shaky", when = "after being left behind",
      text = "Loses morale faster until he kills an enemy leader or gets a wounded soldier back on his feet.",
    },
    old_friends = {
      id = "old_friends", nr = 8, name = "Old Friends", when = "for two people who've fought eight battles together",
      text = "Both fight better when they're close to each other. If one of them dies, the other fights much worse.",
    },
    ["local"] = {
      id = "local", nr = 9, name = "Local", when = "for anyone who comes from one of the thirteen places",
      text = "He fights better there and loses morale if it's captured.",
    },
    marked = {
      id = "marked", nr = 10, name = "Marked", when = "after killing an important enemy",
      text = "One of the enemy's commanders will come looking for him.",
    },
    burnt = {
      id = "burnt", nr = 11, name = "Burnt", when = "after being on fire and surviving",
      text = "From then on he either loses morale near fire or does more damage with it.",
    },
    quiet_one = {
      id = "quiet_one", nr = 12, name = "Quiet One", when = "after killing several enemies without being seen",
      text = "Harder to spot.",
    },
  },
  character_rules = {
    "No single hit can kill them, not even a tank shell. They go down instead.",
    "Anyone can help them back up, so you don't need a medic. If they go down again in the same battle, or nobody gets to them, they're out until it's over.",
    "Afterwards they're wounded and need two battles to recover.",
    "If you lose the battle while one of them is on the ground, the enemy takes them prisoner. A rescue battle appears on the map, and you have until the end of the act to play it. Tyranids don't take prisoners, so against them your character hides, and can hold out until the act ends.",
  },
  aims = {
    escape = {
      id = "escape", nr = 1, name = "Escape",
      text = "Get enough ships and enough of your own people to the docks. In the last battle you have to get them on board and away.",
    },
    conquest = {
      id = "conquest", nr = 2, name = "Conquest",
      text = "Take every place in the systems you've picked. The last battle is for the last place you don't have.",
    },
    rivalry = {
      id = "rivalry", nr = 3, name = "Rivalry",
      text = "You have several rivals, each with an army and a goal of his own. The war is over when you've beaten all of them.",
    },
    survival = {
      id = "survival", nr = 4, name = "Survival",
      text = "You start with one site, and the attacks on it get stronger. See how many turns you last.",
    },
    prize = {
      id = "prize", nr = 5, name = "Prize",
      text = "A weapon, a chart of the minefields or a saint's relic is hidden in one of the places, and every battle can tell you more about where. Whoever finds it uses it in the last battle.",
    },
  },
  custom_lengths = { 8, 20, 40, 80, 160 },
  custom_setup = {
    "Your army and where it's from",
    "One or two enemy armies, which can be the same one twice",
    "How many battles: 8, 20, 40, 80, 160 or no limit",
    "One star system, two, or all thirteen places",
    "Whether you start out winning, even, losing, or down to your last site",
    "How big the battles are, or whether they grow over time",
    "How many rivals you have",
    "House rules, such as no support cards, very little money, no reserves, winter everywhere, or that anyone who goes down is dead",
  },
}
