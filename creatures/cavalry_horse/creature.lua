-- The horse of a Rough Rider. He says where it goes; without him it runs from the enemy.
return {
  name = "Cavalry horse", plan = "beast", size = 96,
  parts = {
    chest  = { box = { 24, 30 } },
    hips   = { at = { 0, -15 }, box = { 23, 28 } },
    neck   = { at = { 0, 11 }, box = { 11, 18 }, h = 22 },
    head   = { box = { 11, 21 }, h = 22 },
    jaw    = { at = { 0, 14 }, box = { 6, 10 }, h = 21 },
    horn   = false,
    tail   = { at = { 0, -17 }, links = 5, taper = 0.8, bend = 16, box = { 6, 6 } },
    thigh1 = { at = { 7, 6 }, turn = 60, box = { 8, 9 } },
    shin1  = { turn = -58, box = { 5, 8 } },
    foot1  = { turn = -2, box = { 6, 6 } },
    thigh2 = { at = { 7.5, -5 }, turn = 70, box = { 11, 10 } },
    shin2  = { turn = -68, box = { 6, 9 } },
    foot2  = { turn = -2, box = { 6, 6 } },
    pad    = { on = "chest", at = { 0, -6 }, box = { 27, 22 }, shape = "plate", order = 24, h = 21 },
    bag    = { pair = true, on = "hips", at = { 11, 3 }, turn = 6, box = { 8, 11 }, shape = "plate", order = 24, h = 20 },
    roll   = { on = "chest", at = { 0, -17 }, box = { 25, 6 }, shape = "limb", order = 25, h = 22 },
    saddle = { on = "chest", at = { 0, -6 }, box = { 26, 18 }, shape = "plate", order = 26, h = 22 },
  },
  sockets = { seat1 = { on = "saddle", at = { 0, 1 } }, mouth = { on = "head", at = { 0, 20 } }, back = { on = "chest", at = { 0, -6 } } },
  attacks = { "stamp", "bite" },
  groups = { hair = { "tail" } },
  joined = { "leg1", "leg2", "hair" },
  run_from = 0.7,             -- it gallops from 70 percent of its speed on; slower than that it trots
  skins = { krieg = {} },     -- grey, with a gas mask and blankets: parts@krieg.png
  seats = { { steered = "rider", riderless = "flees" } },
  body = { health = 160, speed = 145, r = 14, tall = 34, weight = 5, wire = "hurts", houses = "avoid", trees = "push", blood = "red" },
  brain = { "grazer", obey = "yes", nerve = 70, space = 24, flee_at = 0.25, aggression = 0 },
  moves = {
    { "strike", damage = { 20, 40 }, push = 20 },
    -- Straight through a group and out on the other side. Only when told to.
    { "charge", warn = 0.5, faster = 2, far = 650, act = 3, damage = { 30, 55 }, push = 45, down = 1.4, through = true, recover = 0.3, recover_miss = 0.4,
      use = { chance = 0 } },
    { "mount", verb = "cower" }, "dismount",
  },
  voice = {
    idle = { "horseSound", 0.5, every = 20 }, alert = { "horseSound", 0.6 }, hurt = { "horseScared", 0.7, every = 3 }, death = { "horseDeath", 0.8 }, charge = "horseScared",
  },
}
