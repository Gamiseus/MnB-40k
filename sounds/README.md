# Sounds

Put a recording here under one of the names below, as `.wav` or `.ogg`, and the game plays it. Nothing else has to be changed. If you have several recordings of the same sound, number them without a gap (`las1.wav`, `las2.wav`) and the game picks one at random.

The files that are here now are cut from recordings. Replace any of them: keep the name, and delete the old file. Where there is no file, the mod uses the game's own sounds, or nothing at all.

Record in mono. Only then can a sound come from the left or the right. Start right at the sound, without silence in front. A shot should be shorter than a second.

Add every file to the [credits](../CREDITS.md) with where it came from and its licence. Please don't use anything from Warhammer games or videos, and no voices that speak a language of our own world.

## `weapons/`

One file for a family of weapons is enough. The mod plays it higher, lower or louder for each weapon in it.

| Name | What it is | Without a file |
| --- | --- | --- |
| `las` | Lasguns, laspistols, the multi-laser | there is one |
| `lascannon` | | there is one |
| `bolt` | Bolt pistol, heavy bolter: a thump, then the round's rocket | there is one |
| `plasma`, `melta`, `zap` (the Orks' energy weapons), `bubble` (bubblechukka), `warp` (psychic blasts) | | there is one of each |
| `spit` (fleshborer, devourer), `acid`, `crystal` (venom cannon), `spine` (impaler cannon) | The Tyranids' guns | there is one of each |
| `chain`, `power`, `slash`, `whip` | Chainswords, power weapons, claws and talons, lash whip | there is one of each |
| `flame`, `shotgun`, `stubber`, `autocannon`, `cannon`, `howitzer`, `mortar` | | there is one of each |
| `throw` | A grenade leaves the hand | the game's |
| `shoota`, `big_shoota`, `deffgun`, `blasta`, `rokkit` | The Orks' guns | there is one of each |
| `blade`, `crunch` (choppas), `clang` (shields, staffs), `klaw`, `ram` | Close combat | there is one of each |

A weapon can have a sound of its own as well. Name the file after its id in `data/weapons.lua`: `long_las`, `ripper_gun`, `snazzgun`. It is then played as you recorded it. If a weapon and its family have the same name, as with `shotgun`, the file counts for the whole family.

## `vehicles/`

- `engine_<vehicle>`, with its id in `data/vehicles.lua`: `engine_leman_russ`. It is played round and round. Without a file it is the game's engine, higher or lower.
- `flyer_guard`, `flyer_orks`: an aircraft that passes. It has to be loudest after three seconds, because that is when it is over the target. Without a file it is the game's jet.

## `support/`

- `vox`, `horn`, `swarm_call`: what an army sounds like when it calls for support
- `vox_click`: a short click of the vox
- `falling`: a shell on its way down, 1.6 seconds long, because it lands when the sound ends
- `boom`: the bang of the largest shells, on top of the game's
- `lance_warming` and `lance`: the orbital lance before and when it fires. The first is five seconds long and gets louder, because the lance fires when it ends
- `teleport`, `alarm`
- `rain`: acid rain, ten seconds long like the rain itself

## `powers/`

- `order_move_move_move`, `order_take_cover`, `order_take_aim`, `order_first_rank`, `order_fix_bayonets`, `order_duty_and_honour`: the Guard's Orders. Without a file, whistles and rifle bolts from the game
- `drum`: the Waaagh! bar reaches its next stage
- `shadow`: the Shadow in the Warp falls
- `synapse`: a node gives an order
- `scream`: a psychic scream
- `rumble`: something digs below the ground

## `voices/`

- `guard/hurt`, `guard/effort` (close combat)
- `guard/burning`: without a file, screams from the game without words in them
- `guard/answer`: a soldier who was given an order. Silent without a file
- `orks/shout`, `orks/grunt`, `orks/hurt`
- `orks/bellow` (the boss who starts a Waaagh!) and `orks/waaagh` (everybody joins in)

## `creatures/`

`chitter`, `hiss`, `screech`, `roar` and `death`, for creatures of every size: a large one sounds lower. These need a number, even if there is only one: `roar1.wav`.

## `interface/`

- `click_guard`, `click_orks`, `click_tyranids`, `click_plain`: a button. `click_plain` is the game's without a file
- `page_guard`, `page_orks`, `page_tyranids`, `page_plain`: a page opens. `page_plain` is the game's without a file
- `wave_guard`, `win_guard`, `loss_guard`, and the same for `orks` and `tyranids`: that army comes on with a new wave, and you have won or lost with it
