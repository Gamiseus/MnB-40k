# Adding an army

The way you add an army will change a lot before the first three are finished, so please don't start on one yet.

An army is made of data and art. You shouldn't have to touch the code for any of the modes or missions.

- `factions/<army>.lua` describes the army: its units, colours, support cards, ranks, names and texts, and how it behaves as the enemy. Copy [`factions/_template.lua`](factions/_template.lua) to start.
- `qm/<number>_<army>.toml` has its game data, such as the resource it pays for support cards with, and its buffs, artillery and sounds. It uses [QuarterMaster's tables](https://gamiseus.github.io/wiki/).
- Its weapons go in `faction.toml`.
- Its art goes in `units/<army>/<unit>/` and `vehicles/<army>/<vehicle>/`, and its sounds in `sounds/`. The READMEs in `units/`, `vehicles/` and `sounds/` explain which files to use.

Modes and missions don't know the names of your units. They ask for a role: `line` (basic troops), `leader`, `heavy`, `at` (anti-tank), `scout`, `elite` or `support`. If you've given each of those a unit, your army works in every mode and mission.

If something is missing from your army, the main menu says what it is, and the army can't be picked until it's fixed.
