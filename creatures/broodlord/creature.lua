-- The node of the Genestealers. Four hands, and a look that stops a man.
return {
  name = "Broodlord", plan = "stalker", size = 44.1,
  parts = {
    arm      = { turn = 126, long = 1.43 },
    blade    = { turn = 1, size = 1.24, art = "hand", box = { 11.5, 14 }, shape = "hand" },
    chest    = { wide = 0.9 },
    feeler   = false,
    feeler1  = false,
    feeler2  = false,
    forearm  = { turn = -111, long = 1, wide = 1 },
    head     = { at = { 0, 3 }, size = 1.16, art = "head_dome", box = { 11, 15 }, shape = "head" },
    mandible = false,
    shin     = { turn = -105 },
    tail     = { wide = 0.4, links = 2, taper = 0.7 },
    tailtip  = { size = 0.7 },
    thigh    = { turn = 116, long = 0.75 },
    spine3   = { pair = true, on = "chest", at = { 6.5, -5.5 }, turn = 146, size = 0.71, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 32, h = 10 },
    spine2   = { pair = true, on = "chest", at = { 5.5, -3 }, turn = 146, size = 0.71, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 33, h = 10 },
    spine1   = { pair = true, on = "chest", at = { 4.5, -0.5 }, turn = 146, size = 0.71, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 34, h = 10 },
    jaw      = { on = "head", at = { 0, 8 }, size = 0.68, art = "gullet", box = { 12, 11 }, shape = "blob", order = 41, h = 10 },
    lower    = { on = "jaw", at = { 0, 3.5 }, turn = 180, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 42, h = 10 },
    upper    = { on = "jaw", at = { 0, -2.5 }, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 43, h = 10 },
  },
  body = { health = 260, skill = 0, speed = 112, morale = 95, r = 12, reach = 18 },
  brain = { "hunter", flank = 0.6, space = 16 },
  moves = {
    { "strike", damage = { 30, 55 }, hit = 95, vehicle = 30 },
    { "flurry", damage = { 25, 45 }, blows = 4, every = 0.16, hit = 90, use = { every = 7 } },
    -- Dominate: one man drops his weapon and stands still.
    { "strike", id = "dominate", verb = "grab", reach = 150, damage = 0, hit = 100, warn = 0.7, gives = { root = 6, drops_gun = true },
      use = { range = { 40, 150 }, every = 25 },
      button = { name = "Dominate", text = "One soldier drops his weapon and stands still.", icon = "wh_skills_tyranids_dominate", cooldown = 25, aim = "foe" } },
    -- Whoever it looks at can't shoot for a while.
    { "roar", id = "stare", radius = 130, fright = 15, gives = { drops_gun = true }, use = { range = { 0, 130 }, every = 14 } },
    -- An order to the Genestealers. rules.lua says what it does.
    { "roar", id = "call", verb = "call", radius = 0, fright = 0, use = { range = { 0, 900 }, every = 60 },
      button = { name = "Call", text = "Every Genestealer on the map comes to it.", icon = "wh_skills_tyranids_call", cooldown = 60 } },
  },
}
