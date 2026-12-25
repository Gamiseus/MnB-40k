-- As long as a man is tall. It goes for whoever is alone; rules.lua says how it tells.
return {
  name = "Giant rat", plan = "vermin", size = 50,
  parts = { tail = { links = 7, taper = 0.4 } },
  individuals = { size = 0.12, light = 0.12 },
  body = { health = 60, speed = 105, r = 9, tall = 12, weight = 0.8, reach = 14, morale = 40, wire = "ignore", houses = "enter", meat = 0.5 },
  brain = { "stalker", obey = "no", nerve = 40, patience = 0, flank = 0.6, flee_at = 0.3, focus = 6, pack = 0, leash = 100000, smell = 500, space = 40 },
  moves = {
    { "strike", damage = { 10, 20 }, hit = 80, bleed = 1 },
    { "leap", damage = { 12, 22 }, far = 110, quick = 320, warn = 0.3, recover = 0.3, mark = false, use = { range = { 30, 100 }, every = 6 } },
    { "feed", time = 6, feeds = 30, use = { every = 5, health = { 0, 1 } } },
  },
  voice = { idle = { "chickenSound", 0.25, pitch = { 1.6, 1.9 }, every = 10 }, hurt = { "chickenScared", 0.5, pitch = 1.8, every = 2 }, death = { "chickenScared", 0.6, pitch = 1.4 }, strike = { "cqcHit", 0.5, pitch = 1.5 } },
}
