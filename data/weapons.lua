-- Weapons. no_numbers: a unit carries it and it has none yet. Generated: don't edit it by hand.
return {
  lasgun = {
    id = "lasgun", nr = 1, name = "Lasgun", range = 350, damage = 40, penetration = 0, magazine = 30,
    look = "A thin, straight red beam that flashes for an instant, with a short, sharp crack. No empty cases",
    route = "beam (custom), casing = \"none\"",
  },
  hot_shot_lasgun = {
    id = "hot_shot_lasgun", nr = 2, name = "Hot-shot lasgun", range = 320, damage = 50, penetration = 1, magazine = 24,
    look = "The lasgun's red beam and crack, but the beam is thicker and brighter and the crack is louder",
    route = "beam (custom), casing = \"none\"",
  },
  long_las = {
    id = "long_las", nr = 3, name = "Long-las", range = 520, damage = 110, penetration = 1, magazine = 5,
    look = "A thin red beam that stays in the air for half a second, with one loud crack",
    route = "beam (custom), casing = \"none\"",
  },
  laspistol = {
    id = "laspistol", nr = 4, name = "Laspistol", range = 170, damage = 35, penetration = 0, magazine = 12,
    look = "A short red beam, with a quieter crack than the lasgun", route = "beam (custom), casing = \"none\"",
  },
  lascannon = {
    id = "lascannon", nr = 5, name = "Lascannon", range = 520, damage = 190, penetration = 3, magazine = 4,
    look = "A thick red beam, almost white in the middle, with a deep, loud crack. It leaves a black scorch mark where it hits",
    route = "beam (custom), casing = \"none\", vehicle_damage",
  },
  bolt_pistol = {
    id = "bolt_pistol", nr = 6, name = "Bolt pistol", range = 180, damage = 65, penetration = 1, magazine = 8,
    look = "Each round is a small rocket with a short flame behind it. There's a thump when it's fired and a small explosion when it hits",
    route = "fires with a small explosion",
  },
  heavy_bolter = {
    id = "heavy_bolter", nr = 7, name = "Heavy bolter", range = 420, damage = 42, penetration = 1, magazine = 40,
    look = "Each round is a small rocket with a short flame behind it. There's a thump when it's fired and a small explosion when it hits",
    route = "fires with a small explosion",
  },
  flamer = {
    id = "flamer", nr = 8, name = "Flamer", range = 110, damage = "fire", penetration = 0, magazine = 5,
    look = "A cone of orange fire with a steady roar. The ground keeps burning where it hit",
    route = "the game's flamethrower or fire ordnance",
  },
  plasma_gun = {
    id = "plasma_gun", nr = 9, name = "Plasma gun", range = 320, damage = 100, penetration = 2, magazine = 6,
    look = "A bright blue bolt, slow enough to watch as it flies. The gun glows blue afterwards, and it hisses with steam when it overheats and burns the user",
    route = "fires, custom overheat",
  },
  meltagun = {
    id = "meltagun", nr = 10, name = "Meltagun", range = 140, damage = 210, penetration = 3, magazine = 3,
    look = "A loud hiss. The air shimmers with heat between the gun and the target, and a hole with glowing orange edges melts into whatever it hits",
    route = "short beam",
  },
  ripper_gun = {
    id = "ripper_gun", nr = 11, name = "Ripper gun", range = 185, damage = 49, penetration = 1, magazine = 18,
    look = "A very powerful shotgun: a wide spray of pellets, a big muzzle flash and a deep bang", route = "pellets",
  },
  slugga = {
    id = "slugga", nr = 12, name = "Slugga", range = 170, damage = 45, penetration = 0, magazine = 8,
    look = "Loud bangs and big yellow muzzle flashes. Many of the bullets miss, and a lot of brass cases land on the ground",
    route = "casings, wide spread",
  },
  shoota = {
    id = "shoota", nr = 13, name = "Shoota", range = 280, damage = 32, penetration = 0, magazine = 24,
    look = "Loud bangs and big yellow muzzle flashes. Many of the bullets miss, and a lot of brass cases land on the ground",
    route = "casings, wide spread",
  },
  big_shoota = {
    id = "big_shoota", nr = 14, name = "Big shoota", range = 360, damage = 36, penetration = 1, magazine = 48,
    look = "Loud bangs and big yellow muzzle flashes. Many of the bullets miss, and a lot of brass cases land on the ground",
    route = "casings, wide spread",
  },
  deffgun = {
    id = "deffgun", nr = 15, name = "Deffgun", range = 430, damage = 62, penetration = 1, magazine = "random",
    look = "A heavy, deep machine-gun sound with a big muzzle flash. The number of shots is different every time",
    route = "custom burst roll",
  },
  rokkit_launcha = {
    id = "rokkit_launcha", nr = 16, name = "Rokkit launcha", range = 360, damage = 160, penetration = 3, magazine = 1,
    look = "A whoosh, and a rokkit that flies in a corkscrew and leaves a spiral of smoke. It explodes when it hits",
    route = "launcher, scatter",
  },
  snazzgun = {
    id = "snazzgun", nr = 17, name = "Snazzgun", range = 330, damage = 54, penetration = 2, magazine = 24,
    look = "Fires like a shoota, but the muzzle flash is bright gold", route = "tracer",
  },
  fleshborer = {
    id = "fleshborer", nr = 18, name = "Fleshborer", range = 235, damage = 50, penetration = 0, magazine = 10,
    look = "The fleshborer fires small beetles and the devourer a stream of worms, and both bite whoever they hit. A wet spitting sound and no muzzle flash",
    route = "custom particle, no flash",
  },
  devourer = {
    id = "devourer", nr = 19, name = "Devourer", range = 200, damage = 22, penetration = 0, magazine = 40,
    look = "The fleshborer fires small beetles and the devourer a stream of worms, and both bite whoever they hit. A wet spitting sound and no muzzle flash",
    route = "custom particle, no flash",
  },
  deathspitter = {
    id = "deathspitter", nr = 20, name = "Deathspitter", range = 310, damage = 45, penetration = 1, magazine = 21,
    look = "A blob of yellow-green acid that splashes and hisses when it hits. Whoever it hits keeps burning",
    route = "fires, buff",
  },
  venom_cannon = {
    id = "venom_cannon", nr = 21, name = "Venom cannon", range = 420, damage = 135, penetration = 2, magazine = 5,
    look = "A long shard of green crystal that breaks when it hits, with a sound like shattering glass. The heavy cannon's shard is thicker and leaves a green glow where it broke",
    route = "fires",
  },
  heavy_venom_cannon = {
    id = "heavy_venom_cannon", nr = 22, name = "Heavy venom cannon", range = 420, damage = 160, penetration = 3,
    magazine = 5,
    look = "A long shard of green crystal that breaks when it hits, with a sound like shattering glass. The heavy cannon's shard is thicker and leaves a green glow where it broke",
    route = "fires",
  },
  choppa = {
    id = "choppa", nr = 23, name = "Choppa", range = "melee", damage = 75, penetration = 1,
    look = "Fast swings, with a loud sound for each hit: a crunch for the choppa, a motor grinding for the chainsword, a slash for talons and claws, and a wet snap for teeth",
    route = "ranged = false, charge, melee_damage",
  },
  chainsword = {
    id = "chainsword", nr = 24, name = "Chainsword", range = "melee", damage = 80, penetration = 0,
    look = "Fast swings, with a loud sound for each hit: a crunch for the choppa, a motor grinding for the chainsword, a slash for talons and claws, and a wet snap for teeth",
    route = "ranged = false, charge, melee_damage",
  },
  scything_talons = {
    id = "scything_talons", nr = 25, name = "Scything talons", range = "melee", damage = 70, penetration = 1,
    look = "Fast swings, with a loud sound for each hit: a crunch for the choppa, a motor grinding for the chainsword, a slash for talons and claws, and a wet snap for teeth",
    route = "ranged = false, charge, melee_damage",
  },
  talons = {
    id = "talons", nr = 26, name = "Talons", range = "melee", damage = 90, penetration = 1,
    look = "Fast swings, with a loud sound for each hit: a crunch for the choppa, a motor grinding for the chainsword, a slash for talons and claws, and a wet snap for teeth",
    route = "ranged = false, charge, melee_damage",
  },
  claws = {
    id = "claws", nr = 27, name = "Claws", range = "melee", damage = 30, penetration = 0,
    look = "Fast swings, with a loud sound for each hit: a crunch for the choppa, a motor grinding for the chainsword, a slash for talons and claws, and a wet snap for teeth",
    route = "ranged = false, charge, melee_damage",
  },
  teeth = {
    id = "teeth", nr = 28, name = "Teeth", range = "melee", damage = 40, penetration = 0,
    look = "Fast swings, with a loud sound for each hit: a crunch for the choppa, a motor grinding for the chainsword, a slash for talons and claws, and a wet snap for teeth",
    route = "ranged = false, charge, melee_damage",
  },
  rending_claws = {
    id = "rending_claws", nr = 29, name = "Rending claws", range = "melee", damage = 90, penetration = 3,
    look = "Very fast slashes that cut straight through armour, with a sound like tearing metal",
    route = "ranged = false, charge, melee_damage",
  },
  power_klaw = {
    id = "power_klaw", nr = 30, name = "Power klaw", range = "melee", damage = 180, penetration = 3,
    look = "Slow swings that get through any armour. The klaw crackles with blue sparks and crunches shut, and boneswords make a heavy, wet cut",
    route = "ranged = false, charge, melee_damage",
  },
  boneswords = {
    id = "boneswords", nr = 31, name = "Boneswords", range = "melee", damage = 140, penetration = 3,
    look = "Slow swings that get through any armour. The klaw crackles with blue sparks and crunches shut, and boneswords make a heavy, wet cut",
    route = "ranged = false, charge, melee_damage",
  },
  lascarbine = {
    id = "lascarbine", nr = 32, name = "Lascarbine", range = 280, damage = 38, penetration = 0, magazine = 30,
    look = "A thin red beam, shorter than a lasgun's, with a higher-pitched crack", route = "beam",
  },
  shotgun = {
    id = "shotgun", nr = 33, name = "Shotgun", range = 160, damage = 70, penetration = 0, magazine = 8,
    look = "A wide spread of pellets", route = "pellets",
  },
  grenadier_gauntlet = {
    id = "grenadier_gauntlet", nr = 34, name = "Grenadier gauntlet", range = 220, damage = 60, penetration = 1,
    magazine = 6, look = "Small grenades that land in a row", route = "fires, thrown",
  },
  heavy_stubber = {
    id = "heavy_stubber", nr = 35, name = "Heavy stubber", range = 340, damage = 34, penetration = 0, magazine = 60,
    look = "Looks and sounds like a normal machine gun, only louder", route = "base-game machine gun",
  },
  mortar = {
    id = "mortar", nr = 36, name = "Mortar", range = { min = 200, max = 900 }, damage = 80, penetration = 0,
    magazine = 1, look = "The shell takes a few seconds to come down", route = "mortar",
  },
  missile_launcher = {
    id = "missile_launcher", nr = 37, name = "Missile launcher", range = 520, damage = { 60, 170 },
    penetration = { 0, 3 }, magazine = 1, look = "Frag or krak, each with its own explosion",
    route = "fires, two rounds",
  },
  autocannon = {
    id = "autocannon", nr = 38, name = "Autocannon", range = 460, damage = 75, penetration = 2, magazine = 20,
    look = "Slow, heavy shots with a small explosion where they hit", route = "fires, small burst",
  },
  multi_laser = {
    id = "multi_laser", nr = 39, name = "Multi-laser", range = 400, damage = 36, penetration = 0, magazine = 60,
    look = "A fast stream of thin beams", route = "beam",
  },
  plasma_cannon = {
    id = "plasma_cannon", nr = 40, name = "Plasma cannon", range = 380, damage = 130, penetration = 2, magazine = 4,
    look = "A blue ball that spreads out where it lands", route = "fires, custom overheat",
  },
  battle_cannon = {
    id = "battle_cannon", nr = 41, name = "Battle cannon", range = 700, damage = 220, penetration = 3, magazine = 1,
    look = "A very loud bang, a big muzzle flash and a large explosion", route = "game's main gun",
  },
  inferno_cannon = {
    id = "inferno_cannon", nr = 42, name = "Inferno cannon", range = 200, damage = "fire", penetration = 1,
    magazine = 8, look = "A long stream of burning fuel", route = "flame",
  },
  earthshaker_cannon = {
    id = "earthshaker_cannon", nr = 43, name = "Earthshaker cannon", range = { min = 900 }, damage = 260,
    penetration = 3, magazine = 1, look = "A long whistle, then a very large explosion", route = "artillery",
  },
  eviscerator = {
    id = "eviscerator", nr = 44, name = "Eviscerator", range = "melee", damage = 90, penetration = 2,
    look = "A two-handed chainsword", route = "ranged = false",
  },
  bayonet = {
    id = "bayonet", nr = 45, name = "Bayonet", range = "melee", damage = 65, penetration = 0,
    look = "A quick stab with the blade on the end of the rifle", route = "ranged = false",
  },
  knife = {
    id = "knife", nr = 46, name = "Knife", range = "melee", damage = 65, penetration = 0,
    look = "A short, fast slash that hardly makes a sound", route = "ranged = false",
  },
  power_sword = {
    id = "power_sword", nr = 47, name = "Power sword", range = "melee", damage = 85, penetration = 2,
    look = "Blue sparks run along the blade. It hums, and crackles when it cuts", route = "ranged = false",
  },
  power_axe = {
    id = "power_axe", nr = 48, name = "Power axe", range = "melee", damage = 95, penetration = 2,
    look = "The same blue sparks as the power sword, on a slower and heavier swing", route = "ranged = false",
  },
  force_staff = {
    id = "force_staff", nr = 49, name = "Force staff", range = "melee", damage = 75, penetration = 1,
    look = "A pale blue flash at the end of the staff when it hits", route = "ranged = false",
  },
  slab_shield = {
    id = "slab_shield", nr = 50, name = "Slabshield", range = "melee", damage = 60, penetration = 0,
    look = "A shove with a thick steel plate, with a deep clang", route = "ranged = false",
  },
  hunting_lance = {
    id = "hunting_lance", nr = 51, name = "Hunting lance", range = "melee", damage = 200, penetration = 3,
    look = "The tip explodes on the first hit, and only the pole is left", route = "ranged = false, explosion on hit",
  },
  big_choppa = {
    id = "big_choppa", nr = 52, name = "Big choppa", range = "melee", damage = 100, penetration = 2,
    look = "A slow swing with both hands and a heavy crunch", route = "ranged = false",
  },
  beastchoppa = {
    id = "beastchoppa", nr = 53, name = "Beastchoppa", range = "melee", damage = 140, penetration = 3,
    look = "A wide swing with an axe that's as big as a Grot, and a crack like splitting wood",
    route = "ranged = false",
  },
  big_knife = {
    id = "big_knife", nr = 54, name = "Big knife", range = "melee", damage = 75, penetration = 0,
    look = "A long, wide slash", route = "ranged = false",
  },
  grabba_stikk = {
    id = "grabba_stikk", nr = 55, name = "Grabba stikk", range = "melee", damage = 60, penetration = 0,
    look = "A pole with metal jaws on the end that snap shut", route = "ranged = false",
  },
  urty_syringe = {
    id = "urty_syringe", nr = 56, name = "'Urty syringe", range = "melee", damage = 60, penetration = 0,
    look = "A stab with a very large needle, and a hiss when it empties", route = "ranged = false",
  },
  staff = {
    id = "staff", nr = 57, name = "Staff", range = "melee", damage = 60, penetration = 0,
    look = "A dull knock with a heavy pole", route = "ranged = false",
  },
  breacha_ram = {
    id = "breacha_ram", nr = 58, name = "Breacha ram", range = "melee", damage = 110, penetration = 2,
    look = "He runs into the target with it. There's a loud boom, and dust if it was a wall",
    route = "ranged = false, charge",
  },
  stikka = {
    id = "stikka", nr = 59, name = "Stikka", range = 160, damage = 120, penetration = 2, magazine = 3,
    look = "A spear thrown from the saddle, which stays stuck in whatever it hits", route = "fires, thrown",
  },
  pointy_bits = {
    id = "pointy_bits", nr = 60, name = "Pointy bits", range = "melee", damage = 10, penetration = 0,
    look = "Tiny scratches and a lot of squeaking", route = "ranged = false",
  },
  grot_blasta = {
    id = "grot_blasta", nr = 61, name = "Grot blasta", range = 190, damage = 25, penetration = 0, magazine = 10,
    look = "A small gun with a quiet pop", route = "casing small",
  },
  kustom_mega_slugga = {
    id = "kustom_mega_slugga", nr = 62, name = "Kustom mega-slugga", range = 190, damage = 95, penetration = 2,
    magazine = 5, look = "A green energy blast. Smoke comes out of the back of the gun", route = "fires, custom",
  },
  kustom_blasta = {
    id = "kustom_blasta", nr = 63, name = "Kustom mega-blasta", range = 240, damage = 110, penetration = 2,
    magazine = 6, look = "Like the mega-slugga, with a bigger blast", route = "fires, custom",
  },
  burna = {
    id = "burna", nr = 64, name = "Burna", range = 100, damage = "fire", penetration = 0, magazine = 6,
    look = "A short flame, or a cutting torch up close", route = "flame",
  },
  scoped_big_shoota = {
    id = "scoped_big_shoota", nr = 65, name = "Scoped big shoota", range = 480, damage = 70, penetration = 1,
    magazine = 12, look = "A burst of shots at one target", route = "wide spread off",
  },
  dakkagun = {
    id = "dakkagun", nr = 66, name = "Dakkagun", range = 260, damage = 34, penetration = 0, magazine = 40,
    look = "Fires very fast and throws out a lot of empty cases", route = "casings",
  },
  kannon = {
    id = "kannon", nr = 67, name = "Kannon", range = 500, damage = 150, penetration = 2, magazine = 1,
    look = "A loud bang, then a metal clang when the shell hits", route = "fires",
  },
  zzap_gun = {
    id = "zzap_gun", nr = 68, name = "Zzap gun", range = 420, damage = { min = 60, max = 260 }, penetration = 3,
    magazine = 1, look = "A green beam that does a random amount of damage", route = "beam, random",
  },
  crushing_claws = {
    id = "crushing_claws", nr = 69, name = "Crushing claws", range = "melee", damage = 190, penetration = 3,
    look = "Very slow. The claws close with a loud crack", route = "ranged = false",
  },
  lash_whip = {
    id = "lash_whip", nr = 70, name = "Lash whip", range = "melee", damage = 70, penetration = 1,
    look = "A long whip of muscle that cracks and wraps around the target", route = "ranged = false",
  },
  toxic_lashes = {
    id = "toxic_lashes", nr = 71, name = "Toxic lashes", range = "melee", damage = 55, penetration = 0,
    look = "Thin tentacles that sting, with yellow poison dripping from them", route = "ranged = false, buff",
  },
  barblauncher = {
    id = "barblauncher", nr = 72, name = "Barblauncher", range = 330, damage = 55, penetration = 0, magazine = 4,
    look = "Bursts into hooks that slow whoever they hit", route = "fires, buff",
  },
  warp_blast = {
    id = "warp_blast", nr = 73, name = "Warp blast", range = 400, damage = 120, penetration = 3,
    look = "No projectile. The air ripples in a straight line to the target", route = "beam",
  },
  impaler_cannon = {
    id = "impaler_cannon", nr = 74, name = "Impaler cannon", range = 430, damage = 95, penetration = 2, magazine = 4,
    look = "A spine that turns in flight to follow its target", route = "guided",
  },
  flamespurt = {
    id = "flamespurt", nr = 75, name = "Flamespurt", range = 130, damage = "fire", penetration = 1, magazine = 5,
    look = "A spray of burning slime", route = "flame",
  },
  psychic_scream = {
    id = "psychic_scream", nr = 76, name = "Psychic scream", range = 250, damage = 40, penetration = 3,
    look = "No sound and no projectile. Everyone nearby is hit at once", route = "aura, Damage",
  },
  bio_plasma = {
    id = "bio_plasma", nr = 77, name = "Bio-plasma", range = 240, damage = 120, penetration = 2, magazine = 1,
    look = "A green blob that lights up the ground as it flies", route = "fires",
  },
  bio_plasmic_cannon = {
    id = "bio_plasmic_cannon", nr = 78, name = "Bio-plasmic cannon", range = 520, damage = 170, penetration = 3,
    magazine = 3, look = "The cannon glows while it charges, before each shot", route = "fires, arc",
  },
  rupture_cannon = {
    id = "rupture_cannon", nr = 79, name = "Rupture cannon", range = 600, damage = 230, penetration = 3, magazine = 2,
    look = "The first shot sticks to the target, and the second one sets it off", route = "fires, two rounds",
  },
  frag_grenade = {
    id = "frag_grenade", nr = 80, name = "Frag grenade", range = 300, damage = 75, penetration = 0,
    against = "Infantry standing close together",
  },
  stikkbomb = {
    id = "stikkbomb", nr = 81, name = "Stikkbomb", range = 300, damage = 75, penetration = 0,
    against = "Infantry standing close together",
  },
  krak_grenade = {
    id = "krak_grenade", nr = 82, name = "Krak grenade", range = 220, damage = 140, penetration = 3,
    against = "One vehicle or large creature",
  },
  melta_charge = {
    id = "melta_charge", nr = 83, name = "Melta charge", range = "touch", damage = 320, penetration = 3,
    against = "Walls and tanks",
  },
  tankbusta_bomb = {
    id = "tankbusta_bomb", nr = 84, name = "Tankbusta bomb", range = "touch", damage = 320, penetration = 3,
    against = "Walls and tanks",
  },
  gas_grenade = {
    id = "gas_grenade", nr = 85, name = "Gas grenade", range = 260, damage = "slow harm", penetration = "ignores",
    against = "Soldiers without masks inside a building",
  },
  bomb_squig = {
    id = "bomb_squig", nr = 86, name = "Bomb squig", range = 500, on_foot = true, damage = 200, penetration = 3,
    against = "Vehicles, if nobody shoots it on the way",
  },
  spore_mine = {
    id = "spore_mine", nr = 87, name = "Spore mine", range = "drifts", damage = 90, penetration = 1,
    against = "Anyone it drifts into",
  },
  explosion = {
    id = "explosion", nr = 88, name = "Explosion", range = "touch", damage = 220, penetration = 3,
    against = "Aircraft and tall walkers. This is what a Mucolid Spore does when it bursts",
  },
}
