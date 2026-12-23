-- An army pack: copy this file, name it after the army, and fill it in. The game doesn't load
-- the template itself. A pack is data, with no logic beyond short trait functions, and it is
-- the only place that names its units.
return {
  id = "example_army",              -- the file's name
  name = "Example Army",
  adjective = "Example",            -- "an Example attack"
  era = "indomitus",

  -- What its pages look like: one of the looks in lua/pages/looks.lua. Without one, the plain look.
  theme = { look = "plain" },

  -- What the page where an army is chosen says about it.
  plays = { "", "", "" },           -- how it plays, in three short sentences
  difficulty = 1,                   -- 1 (good to start with) to 3 (hard to learn)

  control = "section",              -- "section", "mob" or "synapse"
  resource = "",                    -- its battle resource, a key of [resources] in its qm/ file

  scale = 1,                        -- how large its units are drawn, unless one says otherwise
  creatures = nil,                  -- true when its units are creatures of Modular Creatures

  -- A unit's numbers, weapon, texts and skills are in data/units.lua. Here is what else there is to say
  -- about it, and most need nothing. Its look is in units/<army>/<unit>/.
  units = {
    -- example_trooper = {
    --   look = "example_guard",         -- another unit's folder
    --   scale = 1.5,                    -- drawn half as big again
    --   body = { hit_chance = 1.2, radius = 6, click = 34, ring = 1.3 },   -- how large he is in play
    -- },
  },

  -- Modes and missions ask for these. Each needs a unit. crew is optional: whoever climbs out of a vehicle.
  roles = { line = "", leader = "", heavy = "", at = "", scout = "", elite = "", support = "", crew = nil },

  cards = {},                       -- its support deck, "mud_and_blood_40000:<key>" each
  heavies = {},                     -- its vehicles or monsters
  doctrine = {},                    -- how it fights as the enemy

  -- What a force can be made of, for lua/muster.lua. Sizes are of a battle, in points a side.
  muster = {
    groups = {                      -- which units form groups, and how large. A unit in none of them stands alone
      -- squad = {
      --   units = { "example_trooper" }, size = { 5, 10 }, step = 1,   -- step: they are bought so many at a time
      --   leaders = { "example_sergeant" },    -- who can lead one
      --   leader = "must",                     -- or "should": then `without` is the warning, with %s for the group's name.
      --                                        -- shares = true: a node anywhere in the force will do
      --   with = { "example_medic" }, most_with = 2, one_for = 10,     -- who can go along, how many, and one for every ten
      -- },
    },
    units = {},                     -- id = { unique, alone = false, from = <size>, costs_as = <unit>, hurts_armour = true or a gun's name }
    vehicles = { { 200, 1 }, { 600, 4 } },   -- the most groups of vehicles or monsters, from this size on
    wants = {},                     -- { units = {...}, text }: the warning when none of these is there. They are never held back
    answers = {},                   -- against tanks: { with = <unit>, weapon } joins a group, { units = {...} } is one of its own
    motor_pool = {},                -- the vehicles for a force that should have more of them
    -- By origin: instead = { [unit] = unit }, forbids = {...} or vehicles = { the only ones }, with why = "A sentence.",
    -- size = { [unit] = {...} }, leads = more in line for every boss, hire = { never = { army } }, and what changes prices:
    -- all, soldiers, times = { [unit] = ... }, free = { [unit] = groups }, for_each = { [unit] = { group, times } }.
    origins = {},
    -- The kinds of force in data/templates.lua, and "first" for a new player. Lines, the most important first:
    -- { units (one is picked), or_else (when none can be had), groups (at 600 points), always (one at any size),
    --   n = { 5, 10 }, leaders, with, most_with, weight (how likely when points are left), most (groups of this line) }.
    templates = {},
  },

  ranks = { "", "", "", "" },       -- a soldier's four
  grades = { "", "", "", "", "", "", "", "" },   -- the commander's eight
  names = { first = {}, last = {} },   -- a soldier gets one of each. Without any he has his unit's name
  text = {},                        -- its lines, by where they are said
  hub = {},                         -- stations: where, what they open, how they change
  -- Its rules in a campaign. All of it may be left out, and then the plain rules in lua/campaign.lua apply.
  campaign = {
    -- story = "its_story",         -- lua/stories/<story>.lua. Without one the army has custom campaigns only
    -- called = "the Examples", currency = "Supplies", hub = "vesper_ix",
    -- force, basic = { { unit, how many }, ... }: what it starts with, and the free troops when nobody is left
    -- units = { tank, wreck, machine, monster }: its unit for each. gets = { mob, engineer, small, tank, conscript, favour }
    -- money = { start, turn, win, loss, body, per = { total = n } }, prices = { body, vehicle, heal, improvement, fortify, swap }
    -- recruits = 6: how many may join in three turns
    -- wants = { tag = n }: what it goes for as the enemy, by the tags in lua/campaign/sites.lua. holds = { sites } at the start
    -- needs = { tags }: which attacks are offered to it more often
    -- captures = { at = site, share, text, late }: what becomes of those it finds on the field. Without it they hide
    -- totals = { { id, name, text, start, low, high, story, last, side, mods }, ... }, and adds = { battle or type = effects }
    -- joins = { { units, needs }, ... } in the design's order, kit = { item = { price, needs, once, upkeep, downs } }
    -- errands = { { id, where = tag, type, why, gain, again, more, pays, extra }, ... }, improvements = { id = its own name }
    -- eats, talks = false, traits = false, fearless, broods = 10, adapts, lost_for_good, regrows, turns_into, captives, challenge:
    -- how its people differ. lua/campaign/people.lua and money.lua read them
  },
}
