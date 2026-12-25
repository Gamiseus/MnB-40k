-- The largest animal of a frozen sea. It lies under the ice, breaks up through a hole, bites whoever is nearest and dives again.
return {
  name = "Ice leviathan", plan = "serpent", size = 160,
  parts = {
    head     = { at = { 0, 36 }, box = { 38, 38 }, order = 30, h = 14 },
    jaw      = { at = { 0, 5 }, box = { 38, 30 }, order = 29, h = 12 },
    chest    = { at = { 0, 2 }, links = 9, taper = 0.32, box = { 34, 14 }, h = 10, under = true },
    tailtip  = { art = "fluke", box = { 42, 20 }, shape = "wing", size = 1.9, order = 18, h = 6 },
    flipper  = { pair = true, on = "chest1", at = { 11, 9 }, turn = 122, box = { 15, 34 }, shape = "wing", order = 17, h = 5 },
    flipper2 = { pair = true, on = "chest6", at = { 9, 5 }, turn = 60, size = 1.0, art = "flipper", box = { 15, 34 }, shape = "wing", order = 16, h = 4 },
  },
  groups = { trunk = { "chest" } },
  joined = { "trunk" },
  sockets = { mouth = { on = "head", at = { 0, 26 } }, back = { on = "chest3", at = { 0, 0 } }, grip = { on = "jaw", at = { 0, 12 } } },
  attacks = { "bite" },
  body = {
    health = 700, speed = 70, reach = 32, armour = 30, digs = "water", water = "swim", wire = "ignore", houses = "avoid", blood = "red",
  },
  brain = { "hunter", nerve = 100, flee_at = 0 },
  moves = {
    { "strike", damage = { 50, 130 }, use = { every = 2.4 } },
    "feed",
    { "burrow", act = 1.2, use = { range = { 160, 900 }, every = 20 } },
    { "tunnel", faster = 1.6, far = 900 },
    { "surface", warn = 2.5, damage = { 40, 80 }, caption = "Something is coming up under the ice" },
  },
}
