# Adding an army

An army is a mod of its own that needs Mud and Blood 40000. You don't change any of our files, and people can turn your army on and off like any other mod. Once it's there, it can be picked on either side in every mode, and the campaign can use it as an enemy.

This page first takes you from an empty folder to a battle, and then explains everything else an army can have.

## Your first battle

Make a folder for your mod in the game's `Mods` folder, with these files in it:

```
ExampleArmy/
  mod.json
  qm.toml
  factions/example_army.lua
  lua/example_army.lua
```

`mod.json` says who you are. The line `requires` is how the game finds your army, so don't leave it out.

```json
{
  "schema_version": 1,
  "id": "example_army_mod",
  "name": "Example Army",
  "version": "0.1.0",
  "game_version": ">=1.0",
  "min_qm": "3.3.0",
  "authors": ["Your Name"],
  "description": "An army for Mud and Blood 40000.",
  "category": "Content",
  "qm_features": ["mod_files"],
  "relationships": { "requires": { "mud_and_blood_40000": ">=0.1.0" } }
}
```

`qm.toml` can be nearly empty, but QuarterMaster skips a mod that doesn't have one.

```toml
# qm.toml
[manifest]
version = "0.1.0"
```

`factions/example_army.lua` is the army itself, called its pack. Copy [`factions/_template.lua`](factions/_template.lua) there. It's a small army that already works: six units, a vehicle, two support cards, two regiments and a commander. It borrows its pictures from the Astra Militarum.

`lua/example_army.lua` is the code behind the army's own traits, skills and support cards. The pack only has their names and texts. This is the file for the template:

```lua
-- lua/example_army.lua
local W = MnB40k

W.trait("example_calm", {
  every = 1,
  tick = function(s, dt)
    W.army.near(s.x, s.y, 150, function(other)
      other.morale = math.min(other.maxMorale, other.morale + 2 * dt)
    end, s.faction)
  end,
})

W.skill("example_second_wind", {
  use = "all", aim = "none", cooldown = 60,
  can = function(s) return s.health < s.maxHealth end,
  run = function(s) W.army.heal(s, 40) end,
  want = function(group)
    local hurt, all = 0, W.groups.men(group)
    for _, s in ipairs(all) do if s.health < s.maxHealth * 0.6 then hurt = hurt + 1 end end
    return hurt / #all
  end,
})

W.card("example_salvo", {
  calls = "artillery", radius = 130,
  run = W.cards.kit.aimed(function(side, x, y, spread)
    W.cards.kit.mark(side, "example_salvo", x, y, 3, { r = 130, after = 3 })
    for i = 1, 4 do
      local dx, dy = math.random(-90, 90) * spread, math.random(-90, 90) * spread
      W.cards.kit.drop(side, 2.5 + i * 0.7, "card_mortar", x + dx, y + dy)
    end
  end),
  want = W.cards.kit.strike(130, 5),
})

W.card("example_rations", {
  calls = "supply", radius = 200,
  run = function(side, x, y)
    W.army.near(x, y, 200, function(s) W.army.heal(s, 40) end, side)
  end,
  want = function(side)
    for _, s in ipairs(W.army.all(side)) do
      local hurt = 0
      W.army.near(s.x, s.y, 200, function(other) if other.health < other.maxHealth * 0.7 then hurt = hurt + 1 end end, side)
      if hurt >= 4 then return hurt / 6, s.x, s.y end
    end
  end,
})
```

Start the game with Mud and Blood 40000 and your mod turned on, choose Skirmish and pick Example Army. If it isn't there or can't be picked, read [When something is wrong](#when-something-is-wrong).

Now make it yours. Pick an id for your army, in lower case letters, digits and underscores. Use it for the names of both Lua files and for `id` in the pack. Then replace the units one after another. The ids of units, vehicles, cards and so on have to be different from those of every other army, so it's a good idea to begin them all with the same word.

## When something is wrong

The page where you choose an army shows the first thing that is wrong with yours. All the others are in QuarterMaster's log, in lines that begin with `MnB40k`.

- If the pack has a mistake that would stop the game, the army is left out. The message names the file and what is missing in it, such as a unit without a `cost`.
- If something is missing around it, such as a picture or the code for a skill, the army is on the page, but it can't be picked.
- A key that nothing reads only gets a line in the log, because your own code may be using it. Most of the time it's a typing mistake.

## The pack

You have to have `id`, `name`, `roles` and `data`. If you leave out anything else, the army gets something plain in its place.

- `id` is the name of the file without `.lua`.
- `name` is what players read.
- `plays` has three short sentences about how the army plays, for the page where it's chosen.
- `difficulty` is 1, 2 or 3, from easy to hard to learn.
- `theme = { look = "plain" }` is how its pages look. The looks are `plain`, `steel`, `plates` and `shell`.
- `voice` is the army whose voices and signals it uses: `guard`, `orks` or `tyranids`. Without it, your soldiers don't call out.
- `purse = { name, start, most, every }` is what pays for support cards: its name, how much a battle begins with, the most you can have, and the seconds until you get one more. You also get one for each zone you take.
- `scale` is how large all of its units are drawn. 1 is the size of a man.
- `control` is how its groups behave. Leave it out or use `"section"`: groups that go where they're told. `"mob"` and `"synapse"` belong to the Orks and the Tyranids and need units made for them.
- `ranks` has the names of a soldier's four ranks, and `grades` those of the commander's eight, lowest first.
- `names = { first = {...}, last = {...} }` are for its soldiers. Without any, a soldier is called what his unit is called.
- `finds = { guns = {...}, heavy = "..." }` are the weapons its soldiers take out of a crate they find. Without it, they are those of your `elite` and `heavy` units.
- `tanks = { "...", "..." }` are two vehicles that others can borrow, loot or find finished in a factory. Without it, they are your most and least expensive ones.
- `flamers` is a unit with flamers, for a battle in which something has to be burnt down.

### Roles

Battles never ask for a unit by its name. They ask for a role, and each of these needs one of your units: `line` (basic troops), `leader`, `heavy`, `at` (anti-tank), `scout`, `elite` and `support`. A unit can have more than one role. `crew` is optional and says who climbs out of a vehicle.

### Units

They are in `data.units`, by id. Every one of these is needed:

- `name` and `text`, which says what he does in a sentence or two
- `cost` in points. A Guardsman costs 9.
- `hp`, his health. A man has about 100.
- `cbt`, his skill with weapons. 30 is ordinary and 45 is a marksman.
- `speed`. 85 is ordinary.
- `morale`. 40 is ordinary, and 60 is somebody who doesn't run easily.
- `armour` from 0 to 3. A weapon whose penetration is as high does its full damage. One short does half, two short a fifth and three short a twentieth.
- `weapon`, the id of a weapon

These are optional:

- `trait = { id, name, text }` is something he always does. Without an `id` it has the unit's.
- `skills = { { id, name, text }, ... }` are up to three things he does at the press of a button. He learns one with each level.
- `reinforcement = true` means that a campaign has to earn him first.
- `nr` is his place in lists. Without it, units are in the order of their ids.

`units` in the pack, outside `data`, has more about some of them, also by id:

- `look` is another unit's folder of pictures. `"example_trooper"` is one of yours, and `"guard/cadian"` is one of another army.
- `scale` is how large he is drawn.
- `knows_all = true` gives him all his skills from the start. It's meant for leaders.
- `body = { hit_chance, radius, click, ring }` is how large he is in play: how easily he's hit, his size for explosions, and how large the spot to click on and the ring round him are.

### Weapons

All of ours can be used by any army. Their ids and numbers are in [`data/weapons.lua`](data/weapons.lua). The usual ones for soldiers:

- light: `lasgun`, `lascarbine`, `hot_shot_lasgun`, `laspistol`, `bolt_pistol`, `shotgun`, `slugga`, `shoota`
- long range: `long_las`
- heavy: `heavy_bolter`, `heavy_stubber`, `big_shoota`, `deffgun`
- for tanks: `lascannon`, `meltagun`, `plasma_gun`, `missile_launcher`, `rokkit_launcha`
- fire: `flamer`, `burna`
- close combat: `chainsword`, `power_sword`, `choppa`, `eviscerator`

A weapon of your own is in two places. In `data.weapons` it has `name`, `range`, `damage`, `penetration` and `magazine`. In your `qm.toml` it's a [`[[weapons]]` table](https://gamiseus.github.io/wiki/) whose `tag` is `wh_` and the id, with the same numbers:

```toml
[[weapons]]
tag = "wh_example_rifle"
based_on = "m1"
name = "Example Rifle"
stats = { maxAmmo = 20, range = 380, damage = 45 }
```

### Vehicles

You need at least one with `seats`, because convoys, Breach Line and some other battles send one. In `data.vehicles` a vehicle has:

- `name`, `text`, `cost` and `hp`
- `armour = { front, rear }`, from 0 to 3
- `pace`: `slow`, `steady`, `fast`, `very fast`, or `flies`
- `stands_on = { allied, axis }`, the vehicle of the base game it takes the place of on each side. `halfTrack` and `sdkfz` are right for a transport, `greyHound` and `sdkfz222` for something light, and `sherman` and `panther` for a tank.
- `seats`, how many soldiers it carries, and `reinforcement` as for units. Both are optional.

Its guns are in `heavies`, outside `data`:

- `guns` is a list. Each has a `weapon`, and `turret = "Turret"` if it turns with the turret. `at` is where it turns or stands, in pixels to the right and to the front of the middle of the picture. `muzzle` is where its shots come out, counted from there, and `muzzles` is a list of several. `arc` is how many degrees a gun in the hull can turn to each side, and `turns` how fast a turret turns. `burst` and `every` are how many shots it fires in a row and the seconds between them. `still = true` means that it only fires when the vehicle stands, and `air = true` that it shoots at aircraft first.
- `choices = { [weapon] = guns, ... }` and `choice` are for a vehicle that has one of several guns.
- `look` and `scale` are the same as for units, with another vehicle's folder: `"guard/chimera"`.
- `walks`, `flies`, `rough` (mud doesn't slow it), `marks` (enemies it sees are easier for artillery to hit), `fuel` (it burns when it's destroyed) and `crushes` are switched on with `true`.
- `deck = { cols, wide, from, gap }` lets passengers sit on top and shoot: how many sit side by side, how far apart, where the first row is, and how far apart the rows are.

A vehicle's gun can be `multi_laser`, `heavy_bolter`, `autocannon`, `heavy_stubber`, `big_shoota`, `dakkagun`, `lascannon`, `meltagun`, `zzap_gun`, `battle_cannon`, `plasma_cannon`, `kannon`, `rokkit_launcha`, `bubblechukka`, `wurrtower`, `grotzooka`, `inferno_cannon` or `earthshaker_cannon`. In close combat it can be `power_klaw`, `saw`, `squig_jaws` or `teeth`.

### Support cards

A card in `data.cards` has a `name`, a `text`, a `price` and `cools`, the seconds until it can be used again. With `once = true` it can be used once in a battle. With `reinforcement = true` the player gets it when his grade goes up. An army can do without cards.

### Where they are from

Regiments, clans, fleets: every army has at least one, in `data.origins`, with a `name` and a `text`. What makes one different is in `origins`, outside `data`:

- `range = 1.1` makes everybody's weapons reach a tenth further.
- `skills = { "dig" }` gives everybody a skill.
- `never = { [skill or card] = "Why they don't use it." }` takes one away.
- `no_fall_back = "They don't fall back."` means that they can't be ordered to fall back, and says why.
- `hardy = true` means that mud and cold don't slow them.

### Commanders

They lead the enemy's side, in person. One in `data.commanders` has a `name`, a `text` and, if you like, the `origin` he is from. In `commanders`, outside `data`, `unit` is what he is on the field, `health` how much he can take, `look` another unit's pictures, and `rides` a vehicle he comes in. If you don't have any, your leader does the job.

Your commanders don't have a part in campaigns, because each of those has events of his own there. Your army can still be the enemy in one.

### How the machine leads it

`doctrine` is for the whole army. `leanings` changes some of it for one regiment or one commander, by id.

- `moves` is how they attack. With `"bounds"` one group goes while the others shoot. With `"mass"` they gather out of sight and all go at once. With `"feelers"` a small group finds the enemy's guns first, and then the rest go where there are fewest.
- `odds` is how many times stronger than the enemy they want to be before they close in.
- `reserve` is the share of the army that waits behind, from 0 to 1.
- `flank` is the share that goes round the side.
- `hunts` is the share that looks for a fight when there's only ground to hold.
- `breaks` is how much of a group is left when it goes back to rest. 0 is never.
- `shells` is how much more they like to use artillery on people who stand still.

These are usually only for commanders: `waits` (seconds before the first attack), `sharp` (then all of them go at the same second), `answers` (the reserve goes in after so many seconds, or when somebody new arrives for the enemy), `fuel` (only vehicles and whoever is in them attack), `splits` (two attacks at once), `salvage` (they go to the enemy's wrecks) and `behind` (he stays behind his largest group).

### What a force can be made of

`muster` has the rules for putting a force together. Without it, your `line` units come in squads of 5 to 10 with a leader, and everybody else comes alone.

- `groups` says which units form groups. Each has a name of its own, `units`, `size = { least, most }`, and `step` if they are bought several at a time. `leaders` can lead it. `leader = "must"` means that it needs one. With `"should"` the player only gets a warning, which is the text in `without`, with `%s` for the group's name. `with` lists who can go along, `most_with` how many of them, and `one_for = 10` allows one for every ten soldiers.
- `units` has exceptions: `unique = true` (only one in a force), `alone = false` (he can't come by himself), `from = 600` (only in battles of that size), `costs_as` (he costs what another unit does) and `hurts_armour` (`true`, or the name of the gun that he needs for it).
- `vehicles = { { 200, 1 }, { 600, 4 } }` is how many vehicles a force can have, from which size on.
- `wants = { { units = {...}, text = "..." } }` warns the player when none of these units is in his force.
- `answers` is what the machine takes along against tanks: `{ units = {...} }` for a group, or `{ with = "...", weapon = "..." }` for somebody who joins one.
- `motor_pool` lists the vehicles for a force that should have more of them.
- `origins` changes the rules for one regiment. `instead = { [unit] = unit }` swaps units, `forbids` lists what it can't have, and `vehicles` the only ones it can have, both with a sentence in `why`. `size` changes how large groups are. `all`, `soldiers` and `times = { [unit] = n }` multiply prices. `free = { [unit] = 1 }` makes the first group of them free, and `for_each = { [unit] = { group, times } }` makes one cheaper for each group of another kind. `hire = { never = { army } }` allows one group from another army, apart from those listed.
- `templates` are the kinds of force the machine brings, by id. `first` is the one a new player is given. Each is a list of lines, the most important first. A line has `units` (one of them is picked), `or_else` (when none can be had), `groups` (how many in a battle of 600 points), `always = true` (at least one in any battle), `n = { least, most }`, `leaders`, `with`, `most_with`, `weight` (how likely it is to get the points that are left) and `most`.

A template that players can choose in Skirmish also needs a `name` and a `text` in `data.templates`, under the same id.

### Last Redoubt

Without `redoubt` your army holds the post for the usual reason and builds wire, sandbags and gun pits.

- `why` is the sentence that says what you're holding it for.
- `score = { each, text, none }` is what each wave is worth, the text for it with `%d`, and the text before the first one.
- `builds` lists what can be built: `id`, `kind` (`wire`, `bags` or `gun`), `name`, `price` and `text`.
- `leaders` are the units that lead a wave against the player, the weakest first.
- `people` are units for the people who turn up between waves: `medic`, `marksman`, `crafter`, `civilians`, `officer`, `executioner`, `priest`, `tank` and `lone`. Leave out who you don't have, and nobody asks about them.

### Campaigns

Your army can play custom campaigns and be an enemy in them. `hub = { people, kit, wall }` has its names for the barracks, the armoury and the wall of names. Everything in `campaign` is optional:

- `called` is what others call it, such as "the Examples". `currency` is the name of its money.
- `force = { { "example_trooper", 20 }, ... }` is what it starts with, and `basic` the troops it gets for free when nobody is left. You can use roles in place of units here.
- `units = { tank, wreck, machine, monster }` are the units used when an event is about one of those.
- `gets = { mob, engineer, small, tank, conscript, favour }` are the units that events hand out, and `favour` is a support card.
- `money = { start, turn, win, loss }` is what it has at the start, and what it gets each turn and for a battle.
- `prices = { body, vehicle, heal, improvement, fortify, swap }`. The first two are multiplied by a unit's points.
- `recruits` is how many can join in three turns.
- `joins = { { units = {...}, needs = {...} }, ... }` says when units with `reinforcement` can be had. `needs` can be `site = "..."`, `place = "..."`, `lost = 50` (soldiers) or `survived = { unit, battles }`.
- `kit = { [item] = { price, only, never, needs, once } }` is the equipment it can buy. The items are in [`data/kit.lua`](data/kit.lua). Without it, the armoury only sells improvements.
- `improvements = { [id] = "..." }` are its own names for these.
- `wants = { [tag] = n }` is what it goes for as the enemy, and `holds` lists the sites it has at the start. Tags and sites are in [`lua/campaign/sites.lua`](lua/campaign/sites.lua). `needs = { tags }` are the attacks it's offered more often when you play it.
- `captures = { at, share, text }` is what happens to soldiers it finds on the field: the site they're taken to, how many it takes, and what became of those who aren't rescued. Without it, they hide and can come back.
- `errands` are small jobs for local people: `id`, `where` (a tag), `type` (a type of battle), `why`, `gain`, `again`, `more`, `pays` and `extra`. The Guard's pack has five to look at.
- `talks = false` means that nobody can negotiate with it, and `fearless = true` that losses don't frighten its soldiers.

## Traits, skills and cards

`lua/<army>.lua` runs once, after all of our code. `MnB40k` has everything you need.

You can give your units any skill that another army has, by its id, without writing code: `frag_grenade`, `krak_grenade`, `smoke_grenade`, `hold_fast` or `patch_up`, for example. A skill, trait or card of your own needs its code, or your army can't be picked.

**A trait** is `W.trait(id, {...})`, with any of these:

- `every` and `tick(s, dt)`: runs every so many seconds for each soldier who has it
- `on_in(s)`: he has come onto the field
- `on_hurt(s, amount, source)`: returns how much damage he takes
- `on_hit(s, target, amount, source)`, `on_kill(s, victim, source)` and `on_dead(s, by)`

**A skill** is `W.skill(id, {...})`:

- `run(s, x, y, target)` does it.
- `use` is how many of a group do it at one press, a number or `"all"`.
- `aim` is what the player clicks on: `"ground"`, `"enemy"`, `"friend"`, `"vehicle"` or `"none"`.
- `range` is how far away that can be, and `cooldown` the seconds until he can do it again.
- `level` is the level he needs. Without it, that's 1 for his first skill, 2 for the second and 3 for the third.
- `can(s, x, y, target)` returns false when it isn't possible.
- `shouts = true` lets him do it while he's pinned.
- `want(group, view)` is for the machine. It returns how much it wants to use the skill, from 0 to 1, and then x, y and the target. Without it, the machine never uses the skill.

**A card** is `W.card(id, {...})`:

- `run(side, x, y, x2, y2)` does it, for either side.
- `aim` is `"ground"`, `"line"` or `"none"`, and `radius` the size of the circle the player sees.
- `calls` is `"artillery"`, `"airstrike"` or `"supply"`. Some conditions forbid one of these.
- `brings` is how many soldiers it puts on the field.
- `can(side, x, y)` returns false and a sentence when it can't be used there.
- `want(side, view)` works as for a skill. 1 is well worth it.

In all of these `s` is a soldier: `s.x`, `s.y`, `s.health`, `s.maxHealth`, `s.morale` and `s.faction`, which is his side. A side is `"allied"` for the player and `"axis"` for his enemy. `view.seen` lists the enemies that the machine can see.

What you'll use most:

- `W.army.near(x, y, radius, fn, side)` calls `fn(s, distance)` for everybody close to a spot.
- `W.army.all(side)` is everybody on a side.
- `W.army.heal(s, amount)` and `W.army.hurt(s, amount, { kind = "blast", by = who })`
- `W.army.spawn(unit, side, x, y)` puts a soldier on the field.
- `W.groups.men(group)` is everybody in a group.
- `W.cards.gain(side, n)` gives a side some of what pays for its cards. `W.cards.income(army, { zone = fn(side), kill = fn(side, victim, by) })` replaces the one for each zone: both return how many it gets.
- `W.cards.kit.mark(side, id, x, y, seconds, { r = radius })` shows where something is about to land.
- `W.cards.kit.drop(side, seconds, explosion, x, y)` lets a shell fall. The explosions are in [`qm/70_cards.toml`](qm/70_cards.toml).
- `W.cards.kit.aimed(run)` makes artillery follow the same rules as everybody else's, and `W.cards.kit.strike(radius, enough)` is a `want` for shells: it looks for that many enemies close together.

Buffs, explosions, conditions and anything else QuarterMaster can do go into your `qm.toml`, as in any other mod. Its [wiki](https://gamiseus.github.io/wiki/) has all of it.

## Pictures

Your own pictures go into your mod, in folders like ours:

- `units/<army>/<unit>/` has a painted sheet for Modular Soldiers, `parts.png` and `parts.lua`, or one picture for each pose. [`units/README.md`](units/README.md) explains both. With single pictures, only `idle.png` is needed, and it's used for every pose you don't have.
- `vehicles/<army>/<vehicle>/` has `body.png`, `turret.png`, `husk.png` and so on, as in [`vehicles/README.md`](vehicles/README.md).
- A folder `variants/<origin>/` inside either of them has other colours for one regiment.
- `assets/sprites/` has the small ones, 46 pixels wide and high: `wh_badges_<army>_<unit>.png`, `wh_skills_<army>_<skill>.png`, `wh_cards_<army>_<card>.png` and `wh_factions_<army>_<origin>.png`. Where one is missing, the game shows a plain one or none.

## What only our armies have

Some things need more than a pack, and an army from another mod goes without them:

- a written story, and the characters in it. The campaign page only offers custom campaigns.
- a hub to walk around in. The barracks and the armoury are still there as pages.
- sector cards of its own in Breach Line. It uses the ones that everybody has, and its own support cards.
- a part in Free Play, where you play as the armies that live there
- creatures made with Modular Creatures

Medals, ribbons, records, conditions and types of battle work with every army.
