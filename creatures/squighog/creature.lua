-- A squig as big as a horse, with a saddle for a Squighog Boy. It bites whoever is in front of it, with him or without him.
return {
  name = "Squighog", plan = "modular-creatures:runner", size = 80,
  parts = {
    chest  = { box = { 45, 46 }, order = 20, h = 16 },
    hips   = false,
    neck   = false,
    arm    = false,
    head   = { on = "chest", at = { 0, 14 }, box = { 40, 30 }, order = 30, h = 18 },
    jaw    = { on = "head", at = { 0, 9 }, box = { 37, 28 }, order = 28, h = 14 },
    tusk   = { pair = true, on = "jaw", at = { 13, 11 }, turn = 26, box = { 9, 18 }, shape = "spike", order = 31, h = 18 },
    tail   = { on = "chest", at = { 0, -20 }, links = 3, taper = 0.5, box = { 9, 9 }, order = 15, h = 14 },
    thigh  = { pair = true, on = "chest", at = { 13, -3 }, turn = 78, box = { 13, 17 }, h = 11 },
    shin   = { turn = -62, box = { 9, 15 }, h = 5 },
    foot   = { turn = -16, box = { 20, 17 }, h = 1 },
    saddle = { on = "chest", at = { 0, -6 }, box = { 26, 28 }, shape = "plate", order = 24, h = 24 },
  },
  sockets = { seat1 = { on = "saddle", at = { 0, -1 } }, mouth = { on = "jaw", at = { 0, 12 } }, back = { on = "chest", at = { 0, -6 } }, grip = { on = "jaw", at = { 0, 12 } } },
  attacks = { "bite", "bite", "toss" },
  run_from = 0.8,
  individuals = { size = 0.06, light = 0.08 },
  seats = { { steered = "rider", riderless = "fights" } },
  body = { health = 260, speed = 130, r = 20, tall = 34, weight = 6, reach = 16, houses = "avoid", trees = "push" },
  brain = { "hunter", aggression = 1, flank = 0, focus = 3, space = 30, prey = { vehicle = 0.6 } },
  moves = {
    { "strike", damage = { 45, 80 }, vehicle = { 25, 50 }, hit = 90 },
    -- Aside with everybody who stands close.
    { "sweep", id = "toss", verb = "toss", damage = { 20, 40 }, push = 70, down = 1.5, arc = 160, use = { foes = 2, every = 7, range = { 0, 24 } } },
    { "charge", warn = 0.7, faster = 1.9, far = 500, act = 2.5, damage = { 45, 75 }, vehicle = { 40, 70 }, push = 60, recover_miss = 1, use = { range = { 130, 480 }, every = 14 } },
    -- Throws off whoever sits on it. Only when told to.
    { "dismount", id = "buck", verb = "buck", use = { chance = 0 } },
    { "mount", verb = "cower" },
  },
  voice = {
    idle = { "dogBark", 0.5, pitch = { 0.45, 0.55 }, every = 14 }, alert = { "zombieAttack", 0.7, pitch = 0.7 }, hurt = { "zombieHit", pitch = 0.6, every = 2 },
    death = { "zombieAttack", pitch = 0.5 }, strike = { "cqcHit", 0.8, pitch = 0.7 }, charge = { "zombieAttack", pitch = 0.6 },
  },
  -- The one a Beastboss rides.
  forms = {
    beastboss = {
      name = "Great squighog", size = 104, roles = { hide = "7c2430" },
      body = { health = 520, speed = 115, r = 26, tall = 44, weight = 10, reach = 20 },
      moves = {
        { "strike", damage = { 70, 120 }, vehicle = { 60, 110 }, hit = 92, victims = 2 },
        { "sweep", id = "toss", verb = "toss", damage = { 35, 60 }, push = 90, down = 2, arc = 180, use = { foes = 2, every = 6, range = { 0, 30 } } },
        { "charge", warn = 0.9, faster = 2, far = 600, act = 2.8, damage = { 70, 110 }, vehicle = { 90, 150 }, push = 80, recover_miss = 1.2, use = { range = { 140, 560 }, every = 14 } },
        { "dismount", id = "buck", verb = "buck", use = { chance = 0 } },
        { "mount", verb = "cower" },
      },
    },
  },
}
