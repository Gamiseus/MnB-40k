# Art that is needed

Nearly every picture in this mod is a rough stand-in. This page lists all of them, and the things we use the game's own Second World War pictures for because we have nothing better.

If you save a new picture under the same name and in the same folder, the game uses it, and nothing else has to be changed. Where a list below gives a new file name, tell us when it's there and we'll put it in.

Pictures for the maps can be drawn larger than the size given here, as long as the shape stays the same. Twice the size is best, because players can zoom in that far. Everything else has to have exactly the size given, or it's shown too large. If you'd rather draw those larger as well, tell us first and we'll set the mod up for it.

## What to draw first

1. The basic soldiers: Cadian, Krieg, Catachan, Slugga Boy, Shoota Boy and Gretchin. They fill every battle.
2. The weapons those six carry.
3. The ground and walls inside ships and factories, and the hab blocks. They cover the whole screen.
4. The Leman Russ, Chimera, Trukk and Battlewagon.
5. The sheet of Tyranid body parts, because one sheet changes all 36 creatures.
6. All the other soldiers and vehicles.
7. Icons, portraits and pictures for the menus.

## Sizes

On the field a Guardsman is about 36 pixels across. These are the other sizes, compared with his:

| Who | Size |
| --- | --- |
| Snotlings | 0.55 |
| Gretchin | 0.75 |
| Ratlings | 0.8 |
| Guardsmen | 1 |
| Boyz and most other Orks | 1.15 |
| Nobz, Bannernobz and Big Meks | 1.5 |
| Ogryns, Bullgryns and Meganobz | 1.6 |
| Warbosses and Beastbosses | 1.7 |

The game does this scaling, so all soldiers are painted on the same Modular Soldiers sheet at the normal size. A single pixel is lost at this distance. Shoulders, back and headgear are what players recognise a unit by, and the legs hardly show unless he's lying down.

## Soldiers

Each one is a painted Modular Soldiers sheet: `units/<army>/<folder>/parts.png` with its `parts.lua`. The weapon is a separate picture.

### Astra Militarum

| Unit | Folder | Carries |
| --- | --- | --- |
| Cadian Shock Trooper | cadian | Lasgun |
| Krieg Guardsman | krieg | Lasgun, bayonet |
| Catachan Fighter | catachan | Lascarbine, knife |
| Sergeant | sergeant | Laspistol, chainsword |
| Platoon Commander | platoon_commander | Bolt pistol, power sword |
| Commissar | commissar | Bolt pistol |
| Vox Operator | vox_operator | Lasgun |
| Field Medic | field_medic | Laspistol |
| Combat Engineer | combat_engineer | Shotgun |
| Ratling Sniper | ratling | Long-las |
| Heavy Bolter Gunner | heavy_bolter | Heavy bolter |
| Lascannon Gunner | lascannon | Lascannon |
| Special Weapons Trooper | special_weapons | Flamer, plasma or melta, chosen at muster |
| Kasrkin | kasrkin | Hot-shot lasgun |
| Ogryn | ogryn | Ripper gun |
| Bullgryn | bullgryn | Grenadier gauntlet, slab shield |
| Tech-Priest Enginseer | enginseer | Laspistol, power axe |
| Primaris Psyker | psyker | Force staff |
| Conscript | conscript | Lasgun |
| Mortar Crew | mortar_crew | Mortar |
| Missile Gunner | missile_gunner | Missile launcher |
| Autocannon Crew | autocannon_crew | Autocannon |
| Krieg Grenadier | krieg_grenadier | Hot-shot lasgun |
| Ratling Spotter | ratling_spotter | Laspistol |
| Master of Ordnance | master_of_ordnance | Laspistol |
| Officer of the Fleet | officer_of_the_fleet | Laspistol |
| Astropath | astropath | Force staff |
| Ministorum Priest | ministorum_priest | Eviscerator |
| Combat Servitor | combat_servitor | Heavy bolter |
| Standard Bearer | standard_bearer | Bolt pistol |

Each of them also has a sheet for the seven other regiments, in `variants/<regiment>/`: `krieg`, `catachan`, `mordian`, `valhallan`, `vostroyan`, `tallarn` and `steel_legion`. The sheet in the unit's own folder is the Cadian one.

The Rough Rider borrows the Sergeant's sheet and needs his own: `units/guard/rough_rider/`. He sits on a horse and carries a long lance. Krieg's Rough Riders wear greatcoats and gas masks.

### Orks

| Unit | Folder | Carries |
| --- | --- | --- |
| Slugga Boy | slugga_boy | Slugga, choppa |
| Shoota Boy | shoota_boy | Shoota |
| Gretchin | gretchin | Grot blasta |
| Beast Snagga Boy | beast_snagga | Slugga, choppa |
| Nob | nob | Big choppa |
| Meganob | meganob | Power klaw |
| Runtherd | runtherd | Grabba stikk |
| Kommando | kommando | Shoota, big knife |
| Stormboy | stormboy | Slugga, choppa |
| Loota | loota | Deffgun |
| Tankbusta | tankbusta | Rokkit launcha |
| Flash Git | flash_git | Snazzgun |
| Painboy | painboy | 'Urty syringe |
| Mek | mek | Kustom mega-slugga |
| Weirdboy | weirdboy | Staff |
| Warboss | warboss | Whatever he likes |
| Big Shoota Boy | big_shoota_boy | Big shoota |
| Rokkit Boy | rokkit_boy | Rokkit launcha |
| 'Eavy Boy | eavy_boy | Slugga, choppa |
| Snotlings | snotlings | Pointy bits |
| Burna Boy | burna_boy | Burna |
| Breacha Boy | breacha_boy | Breacha ram |
| Snipa Boy | snipa_boy | Scoped big shoota |
| Spanner | spanner | Big shoota |
| Bannernob | bannernob | Big choppa |
| Big Mek | big_mek | Kustom blasta |
| Beastboss | beastboss | Beastchoppa |

Each of them also has a sheet for the six other klans, in `variants/<klan>/`: `bad_moons`, `evil_sunz`, `deathskulls`, `blood_axes`, `snakebites` and `freebooterz`. The sheet in the unit's own folder is the Goff one.

The Squighog Boy borrows the Beast Snagga Boy's sheet and needs his own: `units/orks/squighog_boy/`. He rides a squig as big as a horse and carries a spear.

### Different faces in one group

These units have five more sheets, `mix/mix1` to `mix/mix5`, so that a group isn't made of copies: Cadian, Conscript, Krieg, Catachan, Slugga Boy, Shoota Boy and Gretchin. Other heads, sleeves and gear are enough.

### Story characters

Each needs a sheet of his own and a portrait. They have to stand out from the ordinary unit they're based on.

| Who | Based on | What sets them apart |
| --- | --- | --- |
| Captain Ysolde Marrec | Platoon Commander | Long coat, no cap, grey hair |
| Commissar Dravic Holt | Commissar | The largest cap in the army, red sash |
| Vox-Corporal Pell | Vox Operator | Headphones and a second aerial |
| Quill | Ratling Sniper | A sack of other people's things |
| Sister Aune Toll | Field Medic | White hood |
| Sergeant Bram Okoro | Sergeant | Shotgun, and a shoulder stripe in another colour |
| Gutzag Ironjaw | Warboss | A metal jaw that sticks out past his helmet |
| Skabnik | Mek | Metal teeth, tools and wires on his back |
| Dok Snikk | Painboy | Bloody apron, somebody else's arm in his belt |
| Fingers | Gretchin | A small sneak. He needs a second sheet with a hat |
| The Caller | Lictor | A swollen throat |
| The Shepherd | Warrior, ranged | Half as big again, with a tall crest |

## Weapons

Each weapon has two pictures in `assets/weapons/`, both 100 by 100:

- `top_wh_<name>.png` is what the soldier holds, seen from above. The muzzle points down.
- `side_wh_<name>.png` is seen from the side, with the muzzle to the left. It's shown on pages and beside a soldier who is reloading.

The number after a name is how long the weapon is on the field, in pixels. The game's M1 rifle is 38 long and its MG 42 is 46. The picture can fill its frame, and we shrink it to that length. Weapons without a number are part of a vehicle or a creature, or are thrown.

- **Astra Militarum:** `lasgun` (40), `laspistol` (18), `chainsword` (34), `heavy_bolter` (52), `bolt_pistol` (20), `power_sword` (36), `hot_shot_lasgun` (41), `long_las` (44), `lascannon` (62), `flamer` (42), `plasma_gun` (40), `meltagun` (38), `ripper_gun` (60), `lascarbine` (31), `shotgun` (35), `grenadier_gauntlet` (42), `heavy_stubber` (52), `mortar` (40), `missile_launcher` (58), `autocannon` (62), `multi_laser` (54), `plasma_cannon` (54), `battle_cannon` (62), `inferno_cannon` (56), `earthshaker_cannon` (66), `eviscerator` (48), `bayonet` (22), `knife` (18), `power_axe` (38), `force_staff` (48), `slab_shield` (52), `frag_grenade`, `krak_grenade`, `melta_charge`, `gas_grenade`, `smoke_grenade`
- **Orks:** `slugga` (22), `shoota` (38), `choppa` (27), `big_choppa` (64), `grot_blasta` (20), `big_shoota` (50), `deffgun` (60), `rokkit_launcha` (54), `snazzgun` (48), `power_klaw` (50), `kustom_mega_slugga` (28), `kustom_blasta` (58), `burna` (42), `scoped_big_shoota` (54), `dakkagun` (42), `kannon` (56), `zzap_gun` (56), `grabba_stikk` (48), `big_knife` (26), `urty_syringe` (28), `staff` (46), `breacha_ram` (40), `beastchoppa` (68), `stikkbomb`, `tankbusta_bomb`, `bomb_squig`, `teeth`, `pointy_bits` (20), `grotzooka` (50), `saw` (32), `bubble_chukka` (56), `big_bomb`, `wurrtower` (50), `deff_rolla` (48)
- **Tyranids:** `fleshborer`, `devourer`, `deathspitter`, `venom_cannon`, `heavy_venom_cannon`, `talons`, `claws`, `boneswords`, `barblauncher`, `warp_blast`, `impaler_cannon`, `flamespurt`, `psychic_scream`, `bio_plasma`, `bio_plasmic_cannon`, `rupture_cannon`, `spore_mine`, `lash_whip`, `toxic_lashes`, `crushing_claws`, `rending_claws`, `scything_talons`

Tyranid weapons belong to the creature's body, so only their side pictures are seen.

## Vehicles

Each has a folder, `vehicles/<army>/<folder>/`. All pictures are 192 by 256, seen from above, with the front at the bottom.

- `body.png` is the hull without its turret, `turret.png` the turret with its gun, and `husk.png` the wreck.
- Walkers also have `step_left.png` and `step_right.png`.
- `debris/debris1.png` to `debris3.png`, 40 by 40, are pieces that fly off.
- `variants/<regiment or klan>/` has the same pictures in other colours, for the same regiments and klans as the soldiers.

The length is what the hull has on the field, in pixels. The game's Sherman is 186 long and its Tiger 263.

| Vehicle | Folder | Length | Carries |
| --- | --- | --- | --- |
| Chimera | guard/chimera | 213 | Multi-laser turret, hull heavy bolter |
| Scout Sentinel | guard/scout_sentinel | 77 | Autocannon |
| Leman Russ | guard/leman_russ | 224 | Battle cannon, hull lascannon |
| Armoured Sentinel | guard/armoured_sentinel | 82 | Plasma cannon or lascannon |
| Hellhound | guard/hellhound | 213 | Inferno cannon |
| Taurox | guard/taurox | 176 | Two autocannons |
| Hydra | guard/hydra | 213 | Four autocannons |
| Basilisk | guard/basilisk | 213 | Earthshaker cannon |
| Centaur | guard/centaur | 130 | Heavy stubber |
| Rogal Dorn | guard/rogal_dorn | 258 | Twin battle cannon, melta guns |
| Trukk | orks/trukk | 201 | Open-topped: Boyz fire from it |
| Deff Dread | orks/deff_dread | 113 | Two klaws and two big shootas |
| Battlewagon | orks/battlewagon | 273 | Kannon, deff rolla, a crowd on top |
| Warbiker | orks/warbiker | 95 | Twin dakkaguns |
| Killa Kan | orks/killa_kan | 77 | Grotzooka or a saw |
| Boom Buggy | orks/boom_buggy | 118 | Rokkits |
| Deffkopta | orks/deffkopta | 108 | Rokkits, big bomb |
| Mek Gun | orks/mek_gun | 76 | Zzap gun, bubble chukka or kannon |
| Looted Wagon | orks/looted_wagon | 224 | Somebody else's cannon |
| Kill Rig | orks/kill_rig | 264 | Wurrtower, saws, a very large squig |

The Sentinels, Deff Dread and Killa Kan are the walkers. The Mek Gun has a turret for each of its guns: `turret.png` is the zzap gun, and there are `turret_bubble_chukka.png` and `turret_kannon.png`.

## Tyranids

All 36 creatures are put together from one sheet of body parts, `sheets/tyranids/parts.png`. `mask.png` beside it says which parts take the hive fleet's colours. The mod Modular Creatures moves the parts. These are the creatures the sheet has to do for:

| Creature | Folder in `creatures/` | Attacks with |
| --- | --- | --- |
| Termagant | termagant | Fleshborer or devourer |
| Hormagaunt | hormagaunt | Scything talons |
| Gargoyle | gargoyle | Fleshborer |
| Neurogaunt | neurogaunt | Claws |
| Barbgaunt | barbgaunt | Barblauncher |
| Ripper swarm | ripper_swarm | Teeth |
| Warrior, ranged | warrior_ranged | Deathspitter |
| Warrior, melee | warrior_melee | Boneswords |
| Winged Prime | winged_prime | Talons |
| Hive Tyrant | hive_tyrant | Heavy venom cannon, bonesword |
| Zoanthrope | zoanthrope | Warp blast |
| Venomthrope | venomthrope | Toxic lashes |
| Genestealer | genestealer | Rending claws |
| Lictor | lictor | Rending claws |
| Ravener | ravener | Talons |
| Biovore | biovore | Spore mines |
| Carnifex | carnifex | A straight charge |
| Tervigon | tervigon | Births Termagants |
| Exocrine | exocrine | Bio-plasmic cannon |
| Mucolid Spore | mucolid_spore | Blows itself up |
| Von Ryan's Leaper | von_ryans_leaper | Rending claws |
| Pyrovore | pyrovore | Flamespurt |
| Hive Guard | hive_guard | Impaler cannon |
| Tyrant Guard | tyrant_guard | Crushing claws |
| Hyperadapted Ravener | hyperadapted_ravener | Scything talons |
| Neurolictor | neurolictor | Rending claws |
| Tyranid Prime | tyranid_prime | Lash whip, boneswords |
| Broodlord | broodlord | Rending claws |
| Neurotyrant | neurotyrant | Psychic scream |
| Screamer-Killer | screamer_killer | Talons, bio-plasma scream |
| Haruspex | haruspex | Claws, a tongue 200 long |
| Psychophage | psychophage | Mouths |
| Trygon | trygon | Talons, lightning |
| Maleceptor | maleceptor | Its mind |
| Tyrannofex | tyrannofex | Rupture cannon |
| Norn Emissary | norn_emissary | Claws, tendrils |

The six fleets are Leviathan, Kraken, Behemoth, Gorgon, Jormungandr and Tiamet. Riding horses and squigs are creatures too (`cavalry_horse`, `squig` and `squighog`), and so are two wild animals that turn up in some battles (`giant_rat` and `ice_leviathan`).

## Maps

The maps are built from separate pictures seen from above. There are 37 battlefields and a base for each army.

### Stand-ins of ours

These are in `map/`. The ones marked "repeats" are laid side by side, so their edges have to match.

| File | Size | What it is | Where |
| --- | --- | --- | --- |
| `deck_floor.png` | 1280 x 720, repeats | The steel floor of a ship | Foundry Floor, Anchorage Deck, Assembly Hall, the Guard's base |
| `deck_plates.png` | 1500 x 200, repeats along its length | Lighter steel plates on that floor | Anchorage Deck, Assembly Hall, the Guard's base |
| `deck_way.png` | 161 x 1186, repeats from top to bottom | A grated walkway with warning stripes | Foundry Floor, Anchorage Deck, Assembly Hall, the Guard's base |
| `cabin_floor.png` | 679 x 679, repeats | The floor of cabins and workshops | Foundry Floor, Anchorage Deck, the Guard's base |
| `bulkhead.png` | 41 x 200 | A thick inner wall | Anchorage Deck, the Guard's base |
| `cabin_wall.png` | 17 x 153 | A thin inner wall, also used for frames and gantries | Anchorage Deck, the Guard's base |
| `barricade.png` | 96 x 18 | Steel cover, waist high | 7 maps |
| `generator.png` | 146 x 181 | A round machine with a cable | 22 maps |
| `cargo_box.png` | 51 x 48 | A box of supplies | Anchorage Deck, Frozen Harbour, Glacier Steps, the Guard's base |
| `cargo_ship.png` | 464 x 136, best at three times that | A cargo ship, bow to the left | 9 maps |
| `rockcrete_ground.png` | 1280 x 720, repeats | Bare ground inside a hive | Hab Ruins, Customs Sheds, Cathedral Close, Hive Stair, Undercity, Cell Blocks |
| `rockcrete_floor.png` | 679 x 679, repeats | Paved floor | 11 maps |
| `rockcrete_way.png` | 161 x 1186, repeats from top to bottom | A road of concrete slabs | 13 maps |
| `ash_ground.png` | 1280 x 720, repeats | Black ash and sand | Refinery Road, Tank Farm, Flare Field, Rad Flats |
| `sand_ground.png` | 1280 x 720, repeats | Desert sand | Dune Sea, Crawler Tracks |
| `snow_ground.png` | 1280 x 720, repeats | Snow and ice | Frozen Harbour, Glacier Steps, Listening Post |
| `rock_ground.png` | 1280 x 720, repeats | Bare, cracked rock | Relay Hill, Pit Head, Prison Terraces, Bare Rock |
| `rust_ground.png` | 1280 x 720, repeats | Earth full of rust | Ork Camp, Scrap Canyons, the Ork base |
| `swarm_ground.png` | 1280 x 720, repeats | Ground the swarm has grown over | Feeding Ground, the Tyranid base |
| `hill_ground.png` | 1280 x 720, repeats | The pale ground of a hill | Relay Hill |
| `ash_track.png` | 159 x 1217, repeats from top to bottom | A track through ash | 9 maps |
| `sand_track.png` | 159 x 1217, repeats from top to bottom | A track through sand | Dune Sea, Crawler Tracks |
| `snow_track.png` | 159 x 1217, repeats from top to bottom | A track through snow | Glacier Steps, Listening Post |
| `earth_track.png` | 159 x 1217, repeats from top to bottom | An earth track | Grave Field, Grain Sea, Drowned Fields, Jungle Delta, Canopy Trail, River Line |
| `flesh_track.png` | 159 x 1217, repeats from top to bottom | A path in the nest | The Tyranid base |
| `ash_bank.png` | 159 x 1217, repeats from top to bottom | The side of a raised road | Refinery Road |
| `pit_floor.png` | 679 x 679 | Ground black with ore, frayed at its edge | Pit Head |
| `rock_patch.png` | 679 x 679 | A darker patch of rock, frayed at its edge | Bare Rock |
| `flesh_floor.png` | 679 x 679 | The floor of the nest, with veins | The Tyranid base |
| `hab_block_1.png` | 325 x 284 | A hab block without its roof | 7 maps |
| `hab_block_2.png` | 351 x 344 | A larger one with four rooms | 8 maps |
| `hab_block_3.png` | 401 x 363 | Another with four rooms | Hab Ruins, Customs Sheds, Pit Head, Feeding Ground, River Line |
| `hab_block_4.png` | 326 x 448 | A long one with three rooms | Grave Field, Cathedral Close |
| `hab_block_5.png` | 240 x 225 | A small one with a single room | 9 maps |
| `hab_block_6.png` | 680 x 680 | A whole city block | Feeding Ground |
| `shed_roof.png` | 400 x 300 | The roof of a workshop | 24 maps |
| `shed_floor.png` | 340 x 253 | Its floor, with work benches | 28 maps |
| `shed_wreck.png` | 400 x 300 | The same workshop destroyed | 28 maps |
| `mek_shed_roof.png` | 400 x 300 | The roof of an Ork workshop | Ork Camp |
| `barn_roof.png` | 507 x 334 | The roof of a barn | Grain Sea, Drowned Fields, Silo Row |
| `farm_roof.png` | 456 x 230 | The roof of a farmhouse | Grain Sea, Drowned Fields |
| `cottage_roof.png` | 342 x 241 | The roof of a small house | Drowned Fields, Silo Row |
| `machine.png` | 340 x 253 | A large machine in a factory | Foundry Floor, Assembly Hall |
| `bunker.png` | 300 x 175 | A bunker | 23 maps |
| `bunker_wreck.png` | 350 x 225 | The same bunker destroyed | 23 maps |
| `blockhouse.png` | 293 x 293 | An eight-sided blockhouse | 8 maps |
| `blockhouse_wreck.png` | 293 x 293 | The same blockhouse destroyed | 13 maps |
| `silo.png` | 293 x 293 | A grain silo from above | Grain Sea, Silo Row |
| `pump.png` | 293 x 293 | A great pump without its cover | Undercity, Foundry Floor, Temple Clearing, Listening Post, Bare Rock |
| `flare_stack.png` | 293 x 293 | A chimney that burns off gas. The game's flame is drawn on it | Flare Field |
| `church_roof.png` | 945 x 437 | The roof of a church | Hab Ruins, Grave Field, Hive Stair |
| `church_floor.png` | 945 x 437 | Its floor, with pillars and an altar | Hab Ruins, Grave Field, Cathedral Close, Hive Stair |
| `church_wreck.png` | 945 x 437 | The same church destroyed | Hab Ruins, Grave Field, Cathedral Close, Hive Stair, Catacombs, Feeding Ground |
| `cathedral_roof.png` | 945 x 437 | A third of a cathedral's roof. Three lie side by side | Cathedral Close |
| `west_tower.png` | 180 x 180 | One of the cathedral's two towers | Cathedral Close |
| `apse.png` | 190 x 400 | The round end of the cathedral | Cathedral Close |
| `rubble.png` | 258 x 266 | A heap of rubble | 32 maps |
| `fuel_tank.png` | 138 x 138 | A round fuel tank | 13 maps |
| `fuel_tank_burst.png` | 389 x 421 | The same tank after it blew up | 15 maps |
| `drums_1.png` | 61 x 146 | Two rows of fuel drums | 28 maps |
| `drums_2.png` | 81 x 121 | Three rows of fuel drums | 28 maps |
| `drum.png` | 24 x 24 | One fuel drum | 11 maps |
| `tank_trap.png` | 125 x 125 | A concrete tank trap. Only its middle is drawn on | 33 maps |
| `girder_cross.png` | 138 x 143 | Steel girders welded into a cross | 22 maps |
| `groundcar_whole.png` | 126 x 74 | A groundcar | 20 maps |
| `groundcar_wreck.png` | 126 x 74 | A burnt-out groundcar | 21 maps |
| `hauler_whole.png` | 241 x 634 | A six-wheeled truck | Grain Sea, Drowned Fields, Silo Row, Canopy Trail, Dune Sea |
| `hauler_wreck.png` | 339 x 679 | The same truck burnt out | 9 maps |
| `trailer.png` | 91 x 53 | A trailer with boxes | Grain Sea, Drowned Fields, Silo Row, Dune Sea |
| `harvester.png` | 151 x 123 | A harvesting machine on tracks | Grain Sea, Drowned Fields, Canopy Trail |
| `container.png` | 109 x 348 | A cargo container | Customs Sheds, Dune Sea, Crawler Tracks, Ork Camp |
| `tram.png` | 109 x 348 | A tram | Hab Ruins |
| `grain_wagon.png` | 109 x 348 | An open wagon full of grain | Silo Row |
| `burnt_wagon.png` | 232 x 425 | A burnt-out wagon or container | 14 maps |
| `flat_wagon.png` | 232 x 425 | A flat wagon | Hab Ruins, Pit Head, Foundry Floor, Prison Terraces, Silo Row, Crawler Tracks |
| `cistern_wagon.png` | 232 x 425 | A tank wagon | Refinery Road, Silo Row |
| `cage.png` | 109 x 348 | A cage on wheels for prisoners | Prison Terraces |
| `hatch.png` | 165 x 157 | A large hatch, shut | 9 maps |
| `stairs.png` | 165 x 157 | Stairs that lead underground | Catacombs, Temple Clearing, Scrap Canyons, Feeding Ground, Bare Rock |
| `vox_mast.png` | 300 x 300 | A vox mast with its anchors | Relay Hill, Canopy Trail, Listening Post, the Ork base |
| `vox_mast_fallen.png` | 394 x 320 | A fallen vox mast | Relay Hill, Harbour Floor, Frozen Harbour, Listening Post |
| `floodlight.png` | 64 x 64 | A floodlight on three legs | Prison Terraces |
| `cable_reel.png` | 111 x 151 | A reel of cable | Relay Hill, Grain Sea, Assembly Hall, Glacier Steps, Listening Post, the Ork base |
| `supplies.png` | 71 x 124 | A stack of supplies | Cell Blocks, Silo Row, Assembly Hall, Temple Clearing, Frozen Harbour |
| `ammo_box_1.png` | 79 x 42 | A large ammunition box | 31 maps |
| `ammo_box_2.png` | 57 x 37 | A smaller one | 31 maps |
| `ammo_box_3.png` | 43 x 16 | The smallest one | 31 maps |
| `vault.png` | 315 x 245 | The roof of a burial vault | Grave Field, Catacombs, Temple Clearing |
| `vault_floor.png` | 315 x 245 | The inside of a burial vault | Catacombs, Bare Rock |
| `tomb_1.png` | 34 x 64 | A narrow tomb with a skull | 7 maps |
| `tomb_2.png` | 40 x 74 | A larger one | Hab Ruins, Grave Field, Cathedral Close, Catacombs, Jungle Delta, Temple Clearing |
| `tomb_3.png` | 64 x 64 | A square tomb with an aquila | 7 maps |
| `tomb_slab.png` | 123 x 54 | A grave slab with an aquila | Grave Field, Cathedral Close, Catacombs, Temple Clearing |
| `coffin.png` | 102 x 47 | A coffin | Grave Field |
| `girders.png` | 174 x 52 | A stack of girders | 12 maps |
| `beam.png` | 17 x 153 | A steel beam | 30 maps |
| `beam_bent.png` | 89 x 127 | A bent steel beam | 32 maps |
| `splinter.png` | 32 x 9 | A splinter of stone | 33 maps |
| `rod.png` | 61 x 5 | A rusty rod | 33 maps |
| `locker.png` | 60 x 76 | A steel locker | 10 maps |
| `iron_sheet.png` | 190 x 150 | A rusty iron sheet, for walls and roofs | 33 maps |
| `ladder.png` | 56 x 226 | A steel ladder | 7 maps |
| `steel_bridge.png` | 438 x 619 | A steel bridge, also used as a ramp and a pier | Harbour Floor, Prison Terraces, Silo Row, Jungle Delta, Frozen Harbour, River Line |
| `rope_bridge.png` | 438 x 619 | A bridge of ropes and planks | Glacier Steps |
| `dune.png` | 89 x 920 | The crest of a dune and its dark side | Dune Sea |
| `cell_open.png` | 200 x 200 | A prison cell from above | Cell Blocks, Catacombs |
| `cell_wreck.png` | 400 x 400 | The same cell destroyed. Only its middle is drawn on | Cell Blocks, Catacombs, Dune Sea |
| `cell_shut.png` | 202 x 200 | A locked cell | Cell Blocks, Assembly Hall, Dune Sea |
| `rock_face.png` | 300 x 1252, repeats from top to bottom | A step cut into rock, with its foot on the right | Prison Terraces, Catacombs |
| `duct.png` | 256 x 900, repeats from top to bottom | A cable duct in the ground | Relay Hill |
| `berm.png` | 256 x 900, repeats from top to bottom | A bank of earth thrown up by huge tracks | Crawler Tracks |
| `rock_wall.png` | 41 x 200 | A stone wall | 18 maps |
| `ice_wall.png` | 41 x 200 | A wall of ice | Glacier Steps |
| `flesh_wall.png` | 41 x 200 | A living wall | The Tyranid base |
| `rock_ridge.png` | 87 x 200 | A low ridge of rock | Dune Sea, Bare Rock |
| `brown_water.png` | 1476 x 198, repeats along its length | Still, muddy water | Harbour Floor, Drowned Fields |
| `brown_river.png` | 155 x 1128, repeats from top to bottom | A river with muddy banks | Undercity, Jungle Delta, River Line |
| `brown_pool.png` | 612 x 612 | A pool with a muddy bank | Drowned Fields, Jungle Delta |
| `black_pool.png` | 612 x 612 | Open water in the ice | Frozen Harbour |
| `acid_pool.png` | 612 x 612 | A pool of acid | Rad Flats, Feeding Ground, the Tyranid base |
| `crevasse.png` | 155 x 1128, repeats from top to bottom | A deep crack in the ice | Glacier Steps |
| `lattice.png` | 17 x 153, repeats from top to bottom | The arm of a crane | Customs Sheds, Silo Row, Assembly Hall, Frozen Harbour |
| `conveyor.png` | 75 x 822, repeats from top to bottom | A conveyor belt | Foundry Floor, Assembly Hall |
| `rails.png` | 75 x 822, repeats from top to bottom | Railway track | Hab Ruins, Pit Head, Prison Terraces, Silo Row |
| `molten_pit.png` | 150 x 150 | A pit of molten metal | Foundry Floor |
| `grain_tuft.png` | 72 x 64 | Ripe grain, as tall as a man | Grain Sea |
| `tower_ruin.png` | 400 x 400 | The stump of a round tower | 12 maps |
| `temple_ruin.png` | 326 x 448 | A ruined temple of black stone | Temple Clearing |
| `spore_chimney.png` | 400 x 400 | A spore chimney | Feeding Ground, the Tyranid base |
| `growth.png` | 81 x 81 | A knot of growth | Feeding Ground, the Tyranid base |
| `creep.png` | 128 x 96 | A patch of growth on the ground | Feeding Ground, the Tyranid base |
| `dead_vein.png` | 79 x 124 | A dried-up vein of the swarm's | Bare Rock |
| `boss_pole.png` | 100 x 100 | A boss pole with an Ork's face | Ork Camp, the Ork base |
| `squig.png` | 48 x 44 | A squig in its pen | Ork Camp |
| `hulk_1.png` | 325 x 325 | A torn-off piece of a ship's hull, grey | Scrap Canyons |
| `hulk_2.png` | 325 x 325 | The same in brown | Scrap Canyons |
| `ice_1.png` | 86 x 123 | A block of ice | Frozen Harbour, Glacier Steps, Listening Post |
| `ice_2.png` | 111 x 141 | Another block of ice | Frozen Harbour, Glacier Steps |
| `ice_3.png` | 97 x 123 | Another block of ice | Frozen Harbour, Glacier Steps, Listening Post |
| `ice_4.png` | 144 x 114 | Another block of ice | Frozen Harbour |
| `ice_5.png` | 106 x 105 | Another block of ice | Frozen Harbour, Glacier Steps, Listening Post |

### What a battle puts on the map

These are in `map/` as well. The files are twice the size given here, and have to stay that large.

| File | Size | What it is | Type of battle |
| --- | --- | --- | --- |
| `gate.png` | 80 x 270 | A gate in a fortress wall that runs up and down | Storm the Stronghold |
| `gate_broken.png` | 150 x 270 | What is left of it | Storm the Stronghold |
| `lander.png` | 330 x 200 | A small ship that picks people up, nose to the right | Evacuation |
| `landing_pad.png` | 360 x 360 | Where it comes down | Evacuation |
| `work_lamp.png` | 56 x 56 | A lamp on three legs | Night Watch |
| `work_lamp_broken.png` | 56 x 56 | The same, broken | Night Watch |
| `blasting_charge.png` | 56 x 46 | A bundle of explosives with a clock | Demolition |
| `gun_pit.png` | 180 x 180 | A ring of sandbags with shells in it, open at the left | Battery, Reconnaissance |
| `field_gun.png` | 250 x 90 | A heavy field gun, muzzle to the right. It is turned round its middle | Battery, Reconnaissance |
| `field_gun_wreck.png` | 250 x 120 | Its wreck | Battery |
| `turret_foot.png` | 90 x 90 | What an automatic gun stands on | Power Struggle |
| `turret_guns.png` | 120 x 60 | The gun itself, muzzles to the right. It is turned round its middle | Power Struggle |
| `camp_tents.png` | 250 x 200 | Four tents round a fire | Siege, Reconnaissance |
| `command_post.png` | 240 x 180 | A headquarters tent with a map table and a dish | Storm the Stronghold, Reconnaissance |
| `pen.png` | 200 x 160 | A square of barbed wire for prisoners | Rescue |
| `order_case.png` | 44 x 34 | A case with papers | Trench Raid, Retrieve |
| `loot_crate.png` | 48 x 40 | A small crate that somebody can carry | Scavenge, Loot Run |
| `machine_part.png` | 56 x 48 | A gear and a pipe | Build It Bigger |
| `road_wire.png` | 76 x 180 | Rolls of barbed wire across a road | Tank Column |
| `road_mine.png` | 36 x 36 | A mine that can be seen | Tank Column |
| `spoor.png` | 110 x 90 | Blood, bones and the marks of claws | Hunt |
| `food_stores.png` | 150 x 116 | Crates and sacks | Burn the Fields, Siege, Sabotage, Retrieve, Reconnaissance |
| `food_stores_burnt.png` | 150 x 116 | The same, burnt | Burn the Fields, Siege, Sabotage |
| `nest.png` | 220 x 190 | A nest of the swarm, with a mouth and six sacs | Infestation |
| `nest_burnt.png` | 220 x 190 | The same, burnt | Infestation |
| `spore_tower.png` | 260 x 240 | A living chimney from above. It is drawn larger as it grows | Root the Towers |
| `spore_tower_dead.png` | 260 x 240 | The same, dead | Root the Towers |
| `womb.png` | 300 x 250 | A huge creature in its skin, before it hatches | Birth |
| `womb_empty.png` | 300 x 250 | The skin when it has hatched | Birth |

These belong to battle conditions. The last column has their names.

| File | Size | What it is | Condition |
| --- | --- | --- | --- |
| `town_wall.png` | 140 x 46 | A length of wall from left to right. Several stand side by side | Refugees at the Gate |
| `town_gate.png` | 160 x 62 | The gate in that wall, shut | Refugees at the Gate |
| `town_gate_open.png` | 160 x 62 | The same, open | Refugees at the Gate |
| `shelter.png` | 260 x 170 | The roof and the doors of a shelter under the ground | Shelter Full |
| `shelter_open.png` | 260 x 170 | The same, broken open | Shelter Full |
| `shrine_wagon.png` | 200 x 130 | A shrine on wheels, front to the right | Relic Procession |
| `grox.png` | 92 x 56 | A grox, head to the right | Loose Herds |
| `train_engine.png` | 100 x 176 | A freight engine, front to the bottom | Live Rails |
| `train_wagon.png` | 100 x 170 | A wagon with ore | Live Rails |
| `shipping_box.png` | 152 x 80 | A container on a crane or on the ground | Cranes Still Working |
| `scrap_heap.png` | 220 x 220 | A heap of scrap | Scrap Slide |
| `scrap_fallen.png` | 480 x 480 | The same heap after it has come down | Scrap Slide |
| `tank_in_build.png` | 190 x 120 | A tank hull on rollers, without its turret | Assembly Complete |
| `brazier.png` | 60 x 60 | A fire in an iron basket | Heat Is Life |
| `icebreaker.png` | 236 x 660 | A ship, bow to the bottom | Icebreaker |
| `big_hat.png` | 84 x 84 | The biggest hat | Biggest Hat |
| `officer_hat.png` | 48 x 42 | The cap of a Guard officer | Officer's Hat |
| `regiment_banner.png` | 92 x 104 | A regiment's banner on its pole | Stolen Standard |
| `fuel_can.png` | 42 x 48 | A can of fuel | Dry Tanks |
| `creature_head.png` | 52 x 48 | The head of a creature | Bug Hunt |
| `superweapon.png` | 300 x 170 | A Mek's gun, muzzle to the left | Da Big Red Button |
| `spawning_pool.png` | 180 x 150 | A pool that gaunts come out of | Endless |
| `pylon.png` | 110 x 110 | A pylon of a power line | Live Pylons |
| `pylon_down.png` | 190 x 120 | The same, fallen to the right | Live Pylons |
| `scree.png` | 140 x 280 | Loose stones in a channel. It repeats from top to bottom | Loose Scree |
| `boulder.png` | 64 x 64 | A rock that rolls | Loose Scree |
| `grain_stand.png` | 280 x 160 | Tall grain. It repeats in both directions | Tall Grain, Harvest Time |
| `ship_side.png` | 420 x 280 | The side of a ship that docks, with its clamps at the bottom. It repeats from left to right | Docking Claws |
| `crane_cabin.png` | 110 x 100 | The cabin of a crane, its arm to the right | Magnet Crane |
| `crane_boom.png` | 60 x 26 | A piece of the arm. It repeats from left to right | Magnet Crane |
| `crane_magnet.png` | 84 x 84 | The magnet | Magnet Crane |
| `control_desk.png` | 84 x 60 | A desk with a screen and buttons | Rad Leak, Lockdown and others |

### What flies over

These are in `assets/sprites/effects/`, seen from above with the nose at the top. The files are twice the size given here, and have to stay that large. The game draws the shadow.

| File | Size | What it is | Support card |
| --- | --- | --- | --- |
| `wh_effects_valkyrie.png` | 230 x 240 | The Valkyrie, a transport aircraft | Valkyrie, Medevac Flight |
| `wh_effects_lightning.png` | 210 x 220 | The Lightning, a fighter | Lightning Strike |
| `wh_effects_dakkajet.png` | 230 x 220 | The Dakkajet, all guns | Dakkajet |
| `wh_effects_burna_bommer.png` | 280 x 260 | The Burna-bommer, with its bombs | Burna-bommer |
| `wh_effects_harpy.png` | 320 x 230 | The Harpy, a flying creature | Harpy |
| `wh_effects_hive_crone.png` | 340 x 260 | The Hive Crone, which carries acid | Hive Crone |

### Inside the ships

These are stand-ins too, in `map/ship/`. They're for Ship's Spine, Boarding Bays and Warship, which are made of rooms. The size is the one on the map. Draw them at twice that.

| File | Size | What it is |
| --- | --- | --- |
| `bridge_floor.png` | 600 x 600 | The officers' floor, repeats |
| `tiles.png` | 400 x 400 | The medical floor, repeats |
| `grate.png` | 200 x 200 | The floor of service ducts, repeats |
| `hull.png` | 600 x 600 | The ship's own steel between the rooms, repeats |
| `crate.png` | 60 x 56 | A box |
| `barricade.png` | 22 x 100 | Cover, waist high |
| `container.png` | 130 x 260 | A cargo container |
| `drums.png` | 74 x 70 | Fuel drums |
| `shells.png` | 96 x 64 | Shells for the large guns |
| `wreckage.png` | 170 x 130 | Torn metal |
| `crane_foot.png` | 84 x 84 | The foot of a crane |
| `hoist.png` | 92 x 92 | A hoist for shells |
| `console.png` | 96 x 46 | A control desk |
| `cogitator.png` | 116 x 46 | A cogitator bank |
| `pillar.png` | 72 x 72 | A pillar |
| `statue.png` | 60 x 60 | A statue |
| `generator.png` | 130 x 130 | A generator |
| `pipes.png` | 170 x 34 | Pipes along a wall |
| `pod.png` | 120 x 100 | An escape pod |
| `rack.png` | 106 x 32 | A weapon rack |
| `bench.png` | 116 x 54 | A workbench |
| `bunk.png` | 46 x 90 | A bunk |
| `locker.png` | 100 x 28 | Lockers |
| `table.png` | 126 x 74 | A table with chairs |
| `bed.png` | 50 x 94 | A hospital bed |
| `altar.png` | 156 x 74 | An altar |
| `pew.png` | 116 x 26 | A pew |
| `torpedo.png` | 440 x 170 | A boarding torpedo that has broken through the hull, its ramp to the right |
| `lander.png` | 500 x 270 | A small carrier, nose to the right |
| `macro_cannon.png` | 300 x 250 | A gun of the broadside, pointing up |
| `throne.png` | 180 x 180 | The captain's throne, facing right |
| `window.png` | 90 x 620 | The great window of the bridge |
| `reactor.png` | 380 x 380 | The ship's reactor |
| `stairs.png` | 130 x 110 | Stairs |
| `ladder.png` | 64 x 64 | A ladder |
| `lift.png` | 210 x 250 | A lift large enough for a tank |

### Where we still use the game's pictures

Most of these are from the Second World War and don't belong here. Each needs a new picture, and buildings need a destroyed one as well.

| What we need | Size | What is there now | Where |
| --- | --- | --- | --- |
| Cover, waist high, in two or three kinds | 96 x 18 | Sandbags | Every map outdoors |
| A foxhole and a mortar pit | 150 x 150, 250 x 250 | The game's, with German gear beside them | Most maps outdoors |
| A gun turret set in concrete | 145 x 112 | A German tank turret | Temple Clearing, Glacier Steps, Listening Post, Crawler Tracks, Cell Blocks |
| Radar dishes, whole and wrecked | 150 x 150 | The game's radar | Listening Post |
| Barns, farmhouses and small houses, destroyed | 507 x 334, 456 x 230, 342 x 241 | Wooden ruins | Grain Sea, Drowned Fields, Silo Row |
| Ork huts | 234 x 120, 237 x 226 | A camouflaged roof of planks and an army tent | Ork Camp, Scrap Canyons, the Ork base |
| Tents of our own armies | 237 x 226 | An army tent | Glacier Steps, Frozen Harbour, Dune Sea, Temple Clearing |
| Jungle plants and giant trees | 70 to 350 across | European trees | Canopy Trail, Temple Clearing, Jungle Delta |
| Hay, fences and tree trunks | 100 to 170 across | The game's | The farm and jungle maps |
| Craters and scorched ground | 180 to 700 across | The game's | Every map |
| A lift over the mine shaft | 300 x 300 | Our hatch, enlarged | Pit Head |

### The three bases

Players walk around in these between battles, so they are seen from close by.

- **The Guard's transport ship:** a command desk with a map, bunks, weapon racks, a medical bay with beds, a vox set, a wall with the names of the dead, and a lander.
- **The Ork camp:** the boss's throne, a workshop, a fighting pit, a squig pen, a cooking fire, a dok's table and a wall for scratching on.
- **The Tyranid nest:** the nexus in the middle, birthing sacs, a digestion pool, a spine with nerves running from it, and walls of living tissue.

## Icons

The symbol has to be readable at 46 by 46. Use two or three colours and a dark outline.

### Skills

In `assets/sprites/skills/`, named `wh_skills_<army>_<name>.png`, 46 by 46.

- **Astra Militarum** (`guard`): `adjust_fire`, `air_cover`, `ambush`, `barrier`, `bash`, `big_lad`, `booby_trap`, `breach`, `charge`, `clear_it`, `creeping_fire`, `danger_close`, `dig`, `duty_and_honour`, `first_rank`, `fix_bayonets`, `flak_missile`, `follow_me`, `frag_grenade`, `gas`, `hold_fast`, `knife_charge`, `krak_grenade`, `litany`, `long_burst`, `martyr`, `melta_charge`, `melta_mine`, `minefield`, `mortar_mission`, `move_move_move`, `not_one_step`, `omnissiahs_blessing`, `overcharge_or_fuel_burst`, `patch_up`, `pick_your_target`, `plant_the_colours`, `plant_the_shield`, `psychic_maelstrom`, `rally`, `range_card`, `restart_a_disabled_one`, `sandbag_wall`, `say_again`, `scream`, `sending`, `smoke_grenade`, `smoke_mission`, `smoke_rounds`, `spotters_mark`, `stimms`, `take_aim`, `take_cover`, `take_your_time`, `traverse`
- **Orks** (`orks`): `bellow`, `big_whoosh`, `bolt_it_on`, `bomb_squig`, `da_jump`, `dat_one`, `distraction_grot`, `doks_tools`, `fix_it_harder`, `get_stuck_in`, `knife_from_behind`, `knock_knock`, `krump`, `kustom_force_field_for_15_s`, `more_dakka`, `oi_get_back_ere`, `ride_it`, `rokkit_pack`, `scrap_wall`, `send_da_grots`, `shokk_jump`, `showin_off`, `smash_a_wall_or_bunker`, `squig_hound`, `stikkbomb`, `stikkbomb_while_flying`, `strip_a_wreck_for_teef`, `tankbusta_bomb`, `tinker`, `up_ya_get`, `wave_it_about`, `zzap`
- **Tyranids** (`tyranids`): `adrenal_surge`, `alpha`, `ambush_from_hiding`, `barrier_over_its_brood`, `call`, `collapse`, `dig_in`, `dive`, `dominate`, `drag_down`, `drool`, `lead_by_killing`, `mark`, `onslaught`, `parry_stance`, `pheromone_trail`, `pounce`, `psychic_scream`, `pulse`, `relay`, `rush`, `seed_a_lane`, `shieldwall`, `spore_mines_that_drift_at_people`, `sunder`, `terror`, `thicken`, `tunnel`, `warp_lance`, `whip`, `will_of_the_hive`

### Support cards

In `assets/sprites/cards/`, named `wh_cards_<army>_<name>.png`, 46 by 46.

- **Astra Militarum** (`guard`): `basilisk`, `creeping_barrage`, `field_works`, `flare_shells`, `hunter_killer_strike`, `lightning_strike`, `medevac_flight`, `mortar_barrage`, `munitorum_drop`, `orbital_lance`, `reserve_section`, `scattered_mines`, `smoke_screen`, `valkyrie`
- **Orks** (`orks`): `burna_bommer`, `dakkajet`, `drum_krew`, `fungus_beer`, `grot_bomb`, `lobba`, `looted_shell`, `more_boyz`, `rok_drop`, `rokkit_barrage`, `scrap_heap`, `squigs_away`, `stikkbomb_rain`, `tellyporta`
- **Tyranids** (`tyranids`): `acid_rain`, `adrenal_bloom`, `capillary_growth`, `endless_swarm`, `harpy`, `hive_crone`, `mimic_call`, `psychic_static`, `regeneration`, `spore_cloud`, `spore_mines`, `sporocyst`, `tunnel_swarm`, `tyrannocyte`

### Emblems

In `assets/sprites/factions/`, named `wh_factions_<army>_<name>.png`, 46 by 46.

- **Astra Militarum** (`guard`): `cadian`, `catachan`, `krieg`, `mordian`, `steel_legion`, `tallarn`, `valhallan`, `vostroyan`
- **Orks** (`orks`): `bad_moons`, `blood_axes`, `deathskulls`, `evil_sunz`, `freebooterz`, `goffs`, `snakebites`
- **Tyranids** (`tyranids`): `behemoth`, `gorgon`, `jormungandr`, `kraken`, `leviathan`, `tiamet`

### Unit badges

In `assets/sprites/badges/`, named `wh_badges_<army>_<name>.png`, 46 by 46.

- **Astra Militarum** (`guard`): `armoured_sentinel`, `astropath`, `autocannon_crew`, `basilisk`, `bullgryn`, `cadian`, `catachan`, `centaur`, `chimera`, `combat_engineer`, `combat_servitor`, `commissar`, `conscript`, `enginseer`, `field_medic`, `heavy_bolter`, `hellhound`, `hydra`, `kasrkin`, `krieg`, `krieg_grenadier`, `lascannon`, `leman_russ`, `master_of_ordnance`, `ministorum_priest`, `missile_gunner`, `mortar_crew`, `officer_of_the_fleet`, `ogryn`, `platoon_commander`, `psyker`, `ratling`, `ratling_spotter`, `rogal_dorn`, `scout_sentinel`, `sergeant`, `special_weapons`, `standard_bearer`, `taurox`, `vox_operator`
- **Orks** (`orks`): `bannernob`, `battlewagon`, `beast_snagga`, `beastboss`, `big_mek`, `big_shoota_boy`, `boom_buggy`, `breacha_boy`, `burna_boy`, `deff_dread`, `deffkopta`, `eavy_boy`, `flash_git`, `gretchin`, `kill_rig`, `killa_kan`, `kommando`, `loota`, `looted_wagon`, `meganob`, `mek`, `mek_gun`, `nob`, `painboy`, `rokkit_boy`, `runtherd`, `shoota_boy`, `slugga_boy`, `snipa_boy`, `snotlings`, `spanner`, `squig_herd`, `stormboy`, `tankbusta`, `trukk`, `warbiker`, `warboss`, `weirdboy`
- **Tyranids** (`tyranids`): `barbgaunt`, `biovore`, `broodlord`, `carnifex`, `exocrine`, `gargoyle`, `genestealer`, `haruspex`, `hive_guard`, `hive_tyrant`, `hormagaunt`, `hyperadapted_ravener`, `lictor`, `maleceptor`, `mucolid_spore`, `neurogaunt`, `neurolictor`, `neurotyrant`, `norn_emissary`, `psychophage`, `pyrovore`, `ravener`, `ripper_swarm`, `screamer_killer`, `termagant`, `tervigon`, `trygon`, `tyranid_prime`, `tyrannofex`, `tyrant_guard`, `venomthrope`, `von_ryans_leaper`, `warrior_melee`, `warrior_ranged`, `winged_prime`, `zoanthrope`

### Ribbons for ranks

In `assets/sprites/ribbons/`, named `wh_rank_<army>_<name>.png`, 46 by 46.

- **Astra Militarum** (`guard`): `brigadier`, `captain`, `colonel`, `corporal`, `general`, `lance_corporal`, `lieutenant`, `lord_general`, `lord_militant`, `major`, `trooper`, `veteran`
- **Orks** (`orks`): `ard_boy`, `bigger_boss`, `biggest_boss`, `biggest_round_ere`, `boss`, `boy`, `dead_loud`, `loud`, `louder`, `scarboy`, `whole_waaagh`, `yoof`
- **Tyranids** (`tyranids`): `adapted`, `apex`, `brood`, `clutch`, `fed`, `hive`, `hive_fleet`, `nest`, `spawned`, `splinter`, `swarm`, `tendril`

## Pages and menus

None of these exist yet, except where the last column says what is shown instead.

| What | File | Size | Until then |
| --- | --- | --- | --- |
| A portrait for each unit, head and shoulders | `assets/sprites/portraits/wh_portraits_<army>_<folder>.png` | 74 x 72 | The soldier from above |
| A portrait for each of the 12 story characters | The same folder, `wh_portraits_story_<name>.png` | 74 x 72 | The unit he's based on |
| An icon for each kind of battle condition | `assets/sprites/interface/wh_conditions_<name>.png` | 42 x 42 | Three plain signs |
| Each army as a standing figure | `assets/sprites/pictures/` | 349 x 206 | Ten of its units from above |
| The mod's card in the menu | `assets/sprites/pictures/` | 262 x 256 | The title on black |
| The galaxy, the star systems and the planets | `assets/sprites/war_map/` | 1280 x 720, planets 200 x 200 | Circles and lines |

The 38 kinds of battle condition are `adapt`, `aim`, `air`, `allies`, `ammo`, `bodies`, `civilians`, `control`, `cover`, `drift`, `fire`, `flank`, `force`, `goal`, `harm`, `income`, `intel`, `itch`, `leader`, `loot`, `medic`, `mines`, `morale`, `move`, `noise`, `people`, `psychic`, `reserve`, `salvage`, `shells`, `sight`, `sky`, `start`, `support`, `synapse`, `time`, `waaagh`, `wheels`.

Ships for Free Play, a picture for each game mode, and a title picture would also help.

## What doesn't have to be drawn

Shots, beams, explosions, smoke, warning marks on the ground and the panels of the menus are drawn by the mod's code and will stay that way.
