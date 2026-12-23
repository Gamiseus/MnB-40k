# Mud and Blood 40000: design document

Mud and Blood 40000 is a mod that turns the top-down squad game Mud and Blood into a Warhammer 40,000 game. This document explains what we want to make, how it should play, how it's built and in what order we're building it.

There's nothing to play yet, although we've tried some of the ideas in the game. All the numbers are guesses until we've tested them, and if an idea turns out to be boring we'll change it or drop it.

The details are in separate documents:

- [The armies](ARMIES.md): how the three armies play, with their units, weapons and support.
- [Reinforcements](REINFORCEMENTS.md): regiments, klans and hive fleets, and everything the armies get later.
- [Battles](BATTLES.md): how big they are, how you command that many people, the types of battle, the maps and the places.
- [Battle conditions](CONDITIONS.md): weather, terrain, shortages and everything else that changes how a battle plays.
- [Campaigns](CAMPAIGNS.md): the setting, how a campaign works and what happens between battles.
- [Free play](FREE_PLAY.md): the open sandbox.
- [Modes](MODES.md): the main menu and everything outside the campaigns.

On this page:

- [What we are making](#what-we-are-making)
- [What matters most](#what-matters-most)
- [How a battle works](#how-a-battle-works)
- [Ways to play](#ways-to-play)
- [The enemy commander](#the-enemy-commander)
- [Screens](#screens)
- [Art](#art)
- [Sound](#sound)
- [Settings](#settings)
- [How it is built](#how-it-is-built)
- [Course of action](#course-of-action)
- [Still being worked out](#still-being-worked-out)
- [References](#references)

# What we are making

You pick an army and lead it through a war. You can play that army's own story, set up a campaign yourself, start out with just a ship in free play, or fight a single battle with any army against any other.

It starts with three armies: the Astra Militarum, the Orks and the Tyranids. The war takes place in the present day of Warhammer 40,000, on the edge of the Octarius war zone, where Orks and Tyranids are already fighting each other.

A few things we want from it:

- Each army has its own story. They all happen at the same time and in the same places, so you can see the same war from three sides.
- You choose your next battle on a war map. It shows the whole galaxy, and you can zoom in until you're looking at one planet.
- Each army has a home between battles that you can walk around in: a transport ship, an Ork camp or the inside of a hive ship.
- Wounded soldiers miss a battle or two, where the game has everybody fit again for the next one. Soldiers can also go missing, and you can find them and bring them back.
- The stories have characters of their own. They're stronger than ordinary soldiers, each has a skill nobody else has, and no single hit can kill them.
- If you lose a battle it costs you something and the story carries on. In the game's Campaign you play the same battle again.
- What you do in one battle changes later ones. People you've saved, robbed or left behind turn up again later.
- There are 55 types of battle, each with its own goal, such as storming a fortress, rescuing prisoners or sneaking past guards.
- Ranks and medals fit the army, so an Ork never gets promoted to Corporal.
- You command 40 to 90 soldiers or creatures in a normal battle with most armies. The maps are two to four times as high as the game's, and you can zoom out.

A normal campaign is about eighty battles, and you can make it much longer. Each of the three armies has one, and there may be more armies later. We're planning a lot of battle types, maps and conditions so that you haven't seen all of them by the middle of your first campaign.

# What matters most

If we can't have two of these at once, we go with the one that's higher on the list.

1. Each army plays differently. Guard soldiers do exactly what you tell them. Orks go roughly where you send them, and stop listening when they're bored, winning or angry. With the Tyranids you move a few creatures, and the rest of the swarm follows them.
2. It looks like Warhammer. Every unit has at least a simple placeholder drawing from the day it's added, so nobody looks like a soldier from the base game.
3. It still plays like Mud and Blood. Anything we add has to make the battles better.
4. Each army is a set of files, so that we can add a fourth one without changing any of the modes, missions or menus.

We also try to stick to these:

- Everything in a campaign has a cause the player can find out, and it changes something afterwards. For example, your vehicles run out of fuel because you've lost your refinery, and you can take it back. The same goes for story battles, conditions, events, enemy commanders and where a unit comes from. If we can't say what causes something or what it changes, it isn't finished.
- We finish a few things properly before adding more. Units, maps and conditions are added in [stages](#course-of-action), and one stage is done before the next one starts.
- You should be able to tell why something happened by watching the battle. If you can't, we add something you can see or hear, or we take it out.
- When you use a skill you should see it happen, like a grenade being thrown or a trench being dug. "+5 accuracy while standing still" isn't a skill.
- Orks fighting each other should be fun to watch and not annoy you, so you always get a warning first and a chance to stop it.
- There's a warning before a shell lands or a monster charges. Even an enemy that attacks from hiding can be seen or heard a moment before it strikes.
- The enemy plays by the same rules as you, with the same units, support cards and prices.

# How a battle works

Every unit costs points, and you put a force together from your army's units until you reach the limit. In a normal battle that's 600 points a side, and you can change it. If your computer is slow, you can also limit how many soldiers are on the map at once.

You give orders to groups. In the game a portrait is one soldier. Here it can be a Guard section, an Ork mob, a Tyranid brood, a vehicle or a single person, and there's room for twelve on screen. [Commanding that many](BATTLES.md#commanding-that-many) explains how that works in each army.

We use the controls Mud and Blood already has: portraits, skill buttons and cards. We only add a new key if there's a good reason, and you can change all of them.

Every battle has three [conditions](CONDITIONS.md), as in the game's Campaign. Here one is about the weather or the ground, one about how the battle came about, and one about the armies in it. In our campaigns most have a cause you can do something about.

Each army has a resource of its own in place of tactical points, and spends it on support cards, which call in artillery, supplies, aircraft or more troops. You take six cards with you. Before a shell or a crate lands, there's a mark on the ground where it's going to hit, whichever side called it in.

Every unit has armour from 0 to 3, and every weapon has penetration from 0 to 3. If the penetration is at least as high as the armour, a hit does full damage. If it's lower, the hit does half or less, and you can see and hear when a shot bounces off.

Each army has its own way to stop soldiers who panic. A Commissar shoots a Guardsman who runs, once a minute at most, and the others stay. A Runtherd keeps his Grots, who are small and cowardly, from getting away. Tyranids don't panic while they're close to a synapse creature, which is one that controls the others.

Vehicles have one armour number for the front and one for the back, where in the game only the Tiger and the Churchill are weaker from behind. You order them yourself, as in Classic. Tyranids have monsters instead of vehicles.

# Ways to play

The main menu gets new pictures and colours but keeps its layout. There's an option that puts the base game's own menu cards back and moves ours to the Mods page.

- Campaign lets you pick an army and play [its story or a war of your own](CAMPAIGNS.md).
- In [Free Play](FREE_PLAY.md) you have a ship and a crew, and fly around an open map to trade, take jobs or join the war. It replaces Mazocore.
- In [Last Redoubt](MODES.md#last-redoubt) you hold a command post and the three relays your supplies come through. After every five waves you can leave with your survivors. It replaces Classic. The same menu page has scenarios, challenges (Standing Orders), single battles (Skirmish), a night battle in a graveyard with five lamps and power for only three (The Long Vigil) and live events.
- In [Breach Line](MODES.md#breach-line) two armies fight over seven sectors, and the first to get three supply deliveries down the road wins. You build your deck from what they bring, and win a line of eight fronts one by one. It replaces Trench mode.

# The enemy commander

In every mode the computer plays one of the three armies. As in Trench, it only reacts to what its own soldiers can see.

How it plays depends on the army. The Guard hold their ground, advance one section at a time and shell anyone who stands still. Orks gather out of sight, shout louder and louder, and then attack all at once, usually with a smaller group coming from another side. Tyranids send a few creatures first to find out where your guns are, and then attack from a side the guns don't cover.

There are three levels. The easiest attacks from one direction at a time and uses its support cards where they don't do much. The hardest makes fake attacks, waits for a chance to kill your leaders, and saves its best card until it can do a lot of damage.

# Screens

Every army has the same screens with the same information in the same places, so you don't have to learn the menus again when you switch. What changes is how they're drawn:

- Astra Militarum: olive green steel panels with rivets and brass edges. Text is in a typewriter font, and briefings are drawn as printed forms with a stamp on them.
- Orks: black metal plates with red paint and black and white checks. The plates are bolted on and don't line up. Headings are large and use Ork spelling, and the text that explains a rule is always in normal English.
- Tyranids: dark purple panels with bone-coloured edges, shaped like pieces of shell. Unit names, numbers and descriptions are all there, in normal English.

Some rules for every screen:

- No text smaller than 15 pixels on the game's 1280 by 720 screen.
- Pop-up text never covers the thing it's about.
- No more than five colours on a page. Red text is a warning, and a red button starts something, such as a battle.
- If something can be clicked it should look like it, and everything also works with the keyboard.
- Rules are written in plain language for every army.
- If a page needs a paragraph to explain how it works, we change the page.

During a battle the portraits are at the bottom left with the selected group's skill buttons above them. Support cards are at the bottom right with your resource above. Your goal is at the top left and the time or wave at the top.

Everything else is shown on the battlefield, so that a new player can get by without reading. When you zoom out, each group gets a marker in its side's colour. The number of Orks in a mob is shown above it. Orks who are getting restless shuffle around, then shove each other, then start shouting. An Ork who's about to attack his boss stops and stares at him first. A shadow on the ground shows where a shell will land, and it shrinks as the shell comes down.

Between battles there's the war map, the hub you can walk around in, the barracks, the wall with the names of the dead, and pages for equipment and support cards. The briefing is one page. It shows who's giving it, a few lines of text, the goal, the three conditions, and what you win or lose. After the battle you see who got hurt, who died, what has changed on the map and a few highlights, such as who killed an enemy leader.

There are about 60 ribbons to earn. Some are for any army, such as the ones for getting everyone home alive or for finishing the campaign after losing every story battle. Each army also has 12 of its own.

# Art

HappiCroco is drawing the art. He made [Modular Soldiers](https://github.com/HappiCroco/modular-soldiers), a tool that builds a soldier from about 18 separate parts and moves the parts into every pose. That way he only has to paint one sheet of parts for each unit.

Until a unit has been painted, it gets a simple placeholder drawn in code. You should still be able to tell which army it belongs to, what it does and whether it's a leader, so every placeholder has:

- the colours of its army, which are tan and dull green for the Guard, green skin and dark leather with some red or checks for Orks, and pale flesh with a dark shell for Tyranids
- the right size, so a Gretchin is three quarters as big as a Guardsman and an Ogryn is 1.6 times as big
- one thing you can recognise it by, such as a commissar's cap, a medic's armband or a rokkit launcha

When the real art is ready, we put the file in the unit's folder and it replaces the placeholder. Creatures that aren't built like people, such as Gaunts and monsters, may need poses of their own.

Basic troops come in several versions with different heads, bodies and legs, so a crowd doesn't look like the same person thirty times. Each regiment, klan and hive fleet has its own version of the units, with its own colours. The regiments also have different helmets, hats and masks.

This is roughly how much there is to draw. "Core armies" is what the three armies start with, and "Everything" is all that's planned.

| What | Core armies | Everything |
| --- | --- | --- |
| Units | 50 | 86 |
| Vehicles | 6 | 20 |
| Monsters | 3 | 10 |
| Weapons | 35 | 65 |
| Unit badges | 50 | 86 |
| Skill icons | 85 | 120 |
| Support card icons | 18 | 42 |
| Condition icons | 20 | 40 |
| Shots, explosions and blood | 25 | 45 |
| Buildings and objects | 60 | 200 |
| Ground | 15 | 45 |
| Pictures for missions, modes and events | 40 | 150 |
| Ribbons and rank badges | 72 | 96 |

On top of that there are the three hubs, the war map, the main menu, the portraits, and separate art for each of the twelve story characters. Laser beams, smoke and warning marks are drawn in code.

# Sound

We're starting with the weapons, because they do the most to make it sound like Warhammer. A lasgun makes a sharp crack. A bolter makes a thump when it fires, and the round explodes when it hits.

The Guard can use the English voice lines from the base game, except for the ones that mention America. None of the lines fit the Orks or the Tyranids. Orks need about 60 new ones in at least two voices, and Tyranids need about 30 noises. If we can't get good recordings, they'll only grunt and growl.

You can hear some dangers before they reach you. Orks get louder before a Waaagh!, which makes them faster and tougher for a few seconds. The ground cracks before something climbs out of it, and shells whistle as they do in the game. There's an option to show these sounds as text.

For now we're keeping the base game's music, which fits the Guard well enough. We don't use any sounds from Warhammer games or videos.

# Settings

You can change the difficulty, how often Orks fight each other, screen shake, flashes, text size, marker colours for colour-blind players, captions for sound warnings and every key.

# How it is built

The mod runs on [QuarterMaster](https://github.com/Gamiseus/QuarterMaster), the mod loader for Mud and Blood. Weapons, support cards, maps, conditions and vehicles are mostly data files that QuarterMaster reads. We only write our own code for things it can't do.

Each army is a set of files, and the main one is in `factions/`. It lists the army's units, colours, support cards, ranks, names and texts, and how it behaves as the enemy. The modes and missions ask for something like "two basic groups and a leader", never for a particular unit, and the army's file says which units those are. If something is missing from an army, the main menu tells you what it is, and you can't pick that army until it's fixed. Once the format stops changing, [MODDING.md](../MODDING.md) will explain how to add an army.

```
mod.json          who the mod is and what it needs
qm.toml           loads the code and has the settings every army shares
faction.toml      every weapon
config.toml       options and keys
qm/               one data file per army, plus conditions and maps
lua/              the mod's own code
factions/         one file per army, and an empty template
units/            art for each unit
vehicles/         art for each vehicle
sounds/           weapons, creatures and voices
assets/           icons, effects, buildings and menus
docs/             these documents
```

## What already works

We've tried these in the game:

- a battle on a map of our own that doesn't change your career in the base game
- units with their own class, skill, weapon and look, on both sides
- an Ork killing his boss and taking over the mob
- groups that follow a leader, and leaders who give a bonus to everyone near them
- support cards paid for with an army's own resource
- a vehicle with its own health and an extra gun
- positions that can be captured
- choosing exactly which three conditions a battle has
- a section of nine that lines up where you want it, holds its fire until you say so and throws two grenades at a time from one button
- 200 soldiers fighting on a map three screens high at about 8 milliseconds per frame

## What needs code of our own

- Ork mobs that get restless (the itch), and Orks who kill their boss and lead the mob themselves (takeovers)
- Tyranids that only obey you close to a creature that controls them (synapse)
- digging, jumping, shields, laser beams, eating bodies, and charges that knock people over
- the war map, the hub, the missions and the enemy commander
- the totals that carry on through a campaign, such as how many people the Guard have found
- everything in free play

## What waits for QuarterMaster

QuarterMaster can't do everything we want yet. Until it can, we use a simpler version.

| What we want | Until then |
| --- | --- |
| A hub you can walk around in, with people to talk to | One large picture with places to click on |
| Three armies in the same battle | The second enemy replaces the first halfway through |
| Soldiers on horses, squigs and bikes | They're built as small vehicles |
| Clicking on a radio, a trader or a crate during a battle | Walking a soldier up to it |
| Our own cards on the main menu | We draw the whole page ourselves |
| Fights between two other armies that you can watch or join | The game works out who won without showing the fight |

QuarterMaster can already change how long a campaign is, up to ten times the length of the base game's.

# Course of action

We work through ten phases in order. The things that might not be possible come first, while the plan is still easy to change. After that we make one good battle before we make a lot of them.

Something is finished when it has an automatic test, somebody has looked at it in the game and fixed what was wrong, the enemy can use it too where that makes sense, and these documents describe it correctly.

This is how much there is in total after each phase. The mod can be played at every one of these stages.

| After phase | Units | Types of battle | Maps | Conditions | Story battles |
| --- | --- | --- | --- | --- | --- |
| 1 | 8 | 3 | 2 | 12 | 0 |
| 2 | 34 | 12 | 8 | 90 | 0 |
| 3 | 50 | 18 | 12 | 150 | 0 |
| 4 | 50 | 40 | 18 | 200 | 8 |
| 5 | 63 | 45 | 28 | 270 | 36 |
| 6 | 86 | 55 | 36 | 353 | 108 |

## Phase 0: groundwork

We find out whether the difficult things are possible before anything else depends on them.

- saving and resuming a battle without touching your normal saves
- our own wins and losses, separate from the base game's war and statistics
- promotions for our own units
- bodies much bigger than a person, and ones that aren't shaped like people
- replacing placeholders with painted art
- different voices for each army
- transports that load, drive, unload, and can be destroyed with people inside
- the new main menu, and the option to switch it back

## Phase 1: one good battle

The Guard against the Orks, 600 points a side, on a large map.

- a Guard section that works properly, before anything is built on top of it
- four Guard units with three Orders
- four Ork units with the itch, takeovers and the Waaagh!
- the first weapons, three support cards for each army, a Chimera and a Trukk
- a computer opponent that can play both armies
- three types of battle, two maps and twelve conditions
- at least ten full battles with each army, and then we fix the three worst things about them

This phase is done when the two armies play so differently that you could tell them apart even if they looked the same.

## Phase 2: the rest of the Guard and the Orks

- all of their core units, vehicles and support cards
- armour and penetration
- repairing vehicles
- all the ways Orks fight each other, and the option for how often they do it
- three levels for the computer opponent
- the first regiments and klans
- choosing and saving a force
- the system that picks conditions
- balancing, with at least 30 battles for each pairing. Neither side should win more than 60% of them.

## Phase 3: Tyranids

Adding the Tyranids shows us whether a new army is as simple to add as it should be. Before we start, we'll guess how much of the other code has to change, and afterwards we'll count how much did.

- synapse creatures, and broods that stop obeying you when they're too far from one
- all 16 creatures and the three monsters
- Biomass, which they get from eating bodies, and the Shadow in the Warp, which can pin every enemy on the map once per battle
- digging, jumping and ambushes
- balancing against the other two armies

## Phase 4: missions

- the forty types of battle that every army can play
- a second enemy army that arrives halfway through
- putting battles together automatically from a place, a type, an enemy and three conditions
- the story characters, who can't be killed by a single hit
- act one of the Guard story

## Phase 5: the campaign

- choosing an army, the war map, and a front that moves every turn
- the totals that carry on from battle to battle, and campaigns of different lengths
- soldiers with names and records, the hub, equipment and money
- events between battles, and enemy commanders who come back
- the rest of the Guard's units, vehicles and support cards
- the whole Guard story, including what happens if you lose every battle

## Phase 6: the other campaigns

- the Ork story and the rest of the Orks
- the Tyranid story and the rest of the Tyranids
- custom campaigns

## Phase 7: the other modes

- Last Redoubt, Skirmish, the scenarios and the Standing Orders
- Breach Line
- The Long Vigil and the live events

After this phase we could release the mod with everything except free play.

## Phase 8: free play

- a ship, travel, trade and work
- companions, morale and reputation
- a world where the other factions trade and fight whether you're involved or not
- land, politics, sieges and your own faction

## Phase 9: finishing touches

- ribbons, sound and any art that's still missing
- another look at all the text, the settings and accessibility
- very long tests, such as a whole campaign or a year of game time in free play, without errors or slowdown
- a made-up fourth army, to check that nothing depends on the first three
- a release that only needs one download
- a guide to adding an army

# Still being worked out

- How many sections one player can command before it stops being fun.
- How to keep track of 150 soldiers when you're zoomed out.
- How soldiers get out of a transport. We build ours from vehicles in the base game, and some of those never stop to let anyone out.
- How big a Carnifex can be before shooting it, clicking on it and hiding from it stop working properly.
- Which Tyranids can use the normal soldier poses and which need their own.
- Whether Raveners should be able to control broods, as they can in the current Warhammer rules.
- How three armies fight in the same battle. The game only knows two sides, and HappiCroco is working on changing that.
- How many soldiers a normal computer can handle once all our own code is running.

# References

The setting comes from these Warhammer Community articles:

- [How the war at Octarius started](https://www.warhammer-community.com/en-gb/articles/k26Fa4Xt/the-octarius-sector-is-hell-and-its-all-inquisitor-kryptmans-fault/)
- [Inquisitor Sahansun, the Cordon and the Pankallis Sub-sector](https://www.warhammer-community.com/en-gb/articles/cuxMotEb/prepare-yourself-for-the-mayhem-of-war-zone-octarius-with-a-sneak-peek-inside-rising-tide/)
- [How the war went on](https://www.warhammer-community.com/en-gb/articles/Qdr5YKcc/get-an-early-peek-at-the-climax-of-the-octarian-war-in-our-critical-mass-preview/)

And the armies from these:

- [Astra Militarum](https://www.warhammer-community.com/en-gb/articles/p9kg7edm/warhammer-40000-faction-focus-astra-militarum/) and [Commissars](https://www.warhammer-community.com/en-gb/articles/ubGYP2fE/who-are-the-best-commissars-of-the-astra-militarum/)
- [Orks](https://www.warhammer-community.com/en-gb/articles/7cJUmBPc/warhammer-40000-faction-focus-orks/) and [Kommandos](https://www.warhammer-community.com/en-gb/articles/XeHshqaF/get-to-know-the-ork-kommandos-who-bring-giant-drills-and-triple-barreled-shootas-to-kill-team/)
- [Tyranids](https://www.warhammer-community.com/en-gb/articles/p1HvI1qo/warhammer-40000-faction-focus-tyranids/), [the Neurotyrant](https://www.warhammer-community.com/en-gb/articles/issvAoxB/unleash-the-shadow-in-the-warp-with-the-neurotyrant/) and [Neurogaunts](https://www.warhammer-community.com/en-gb/articles/yqBO6GwQ/get-a-taste-of-a-neurogaunt-swarm-with-this-months-free-miniature/)
- [The rules for each army](https://www.warhammer-community.com/en-gb/downloads/warhammer-40000/)

The mod is built with [QuarterMaster](https://github.com/Gamiseus/QuarterMaster) and [Modular Soldiers](https://github.com/HappiCroco/modular-soldiers). The idea for free play comes from Mount and Blade.

The other places, characters and stories are our own. This is an unofficial fan project, and the [credits](../CREDITS.md) say who owns what.
