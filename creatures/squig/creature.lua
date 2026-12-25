-- A mouth on two legs. As it is, one that bites; its forms are a herd in one, a hound, and one with a bomb.
return {
  name = "Squig", plan = "vermin", size = 36,
  parts = {
    chest = { box = { 20, 19 }, h = 7 },
    head  = { at = { 0, 5 }, box = { 17, 13 }, h = 8, order = 22 },
    jaw   = { on = "head", at = { 0, 2.5 }, box = { 15, 12 }, shape = "jaw", order = 21, h = 6 },
    leg1  = false,
    leg2  = { at = { 6, 0 }, turn = 50, box = { 9, 13 } },
    tail  = { at = { 0, -8 }, links = 2, taper = 0.7, box = { 5, 6 }, h = 7 },
    -- What the hound and the one with the bomb wear.
    collar = { on = "chest", at = { 0, 9 }, box = { 24, 7 }, shape = "plate", order = 23, h = 9, hide = true },
    bomb   = { on = "chest", at = { 0, -3 }, box = { 18, 15 }, shape = "blob", order = 25, h = 14, hide = true },
    fuse   = { on = "bomb", at = { 0, -7 }, turn = 165, box = { 3, 9 }, shape = "link", order = 26, h = 15, hide = true },
    spark  = { on = "fuse", at = "end", box = { 8, 8 }, shape = "eye", order = 27, h = 16, glow = true, shadow = false, hide = true },
  },
  sockets = { mouth = { on = "jaw", at = { 0, 6 } } },
  individuals = { size = 0.12, light = 0.12 },
  body = { health = 70, speed = 112, r = 10, tall = 14, weight = 0.6, reach = 16, morale = 30, wire = "hurts" },
  brain = { "swarm", roam = 200, space = 14 },
  moves = {
    { "strike", damage = { 14, 26 }, hit = 85 },
    { "leap", damage = { 14, 26 }, far = 90, quick = 300, warn = 0.25, recover = 0.25, mark = false, use = { range = { 25, 80 }, every = 5 } },
    { "feed", time = 6, feeds = 20, use = { every = 6, health = { 0, 0.9 } } },
  },
  voice = { idle = { "dogBark", 0.35, pitch = { 1.3, 1.6 }, every = 9 }, hurt = { "dogBark", 0.6, pitch = 1.7, every = 2 }, death = { "dogBark", pitch = 1.1 }, strike = { "cqcHit", 0.5, pitch = 1.4 } },
  forms = {
    -- Three of them share the health of one unit; the others fall as it goes down.
    herd = { name = "Squig herd", bodies = { count = 3, radius = 15 } },
    -- Lean and long, with a collar. It runs one man down.
    hound = {
      name = "Squig hound", roles = { hide = "9a5a26" },
      parts = {
        chest = { long = 1.28, wide = 0.84 }, head = { at = { 0, 9 } }, tail = { at = { 0, -11 }, links = 5, taper = 0.5 }, leg2 = { long = 1.15 },
        collar = { hide = false },
      },
      body = { health = 90, speed = 150 },
      brain = { "hunter", focus = 25, pack = 0, flank = 0 },
      moves = {
        { "strike", damage = { 18, 32 }, hit = 90, bleed = 2 },
        { "leap", damage = { 18, 32 }, down = 1, far = 160, quick = 380, warn = 0.2, recover = 0.25, mark = false, use = { range = { 40, 150 }, every = 4 } },
      },
    },
    -- It runs in and goes off, by itself beside a foe or when it is killed.
    bomb = {
      name = "Bomb squig",
      parts = { bomb = { hide = false }, fuse = { hide = false }, spark = { hide = false } },
      attacks = { "burst" },
      body = { health = 40, speed = 150 },
      brain = { "hunter", pack = 0, flank = 0, prey = { vehicle = 4, man = 0.5, creature = 0.5 } },
      moves = {
        { "burst", explosion = "mud_and_blood_40000:bomb_squig", vehicle = 1, warn = 0.35, use = { range = { 0, 22 } } },
        { "burst", id = "falls", explosion = "mud_and_blood_40000:bomb_squig", use = { dying = true } },
      },
    },
  },
}
