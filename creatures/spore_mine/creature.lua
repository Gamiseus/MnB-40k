-- A living bomb. It drifts at whoever is near and bursts when it touches him. The Biovore lobs them.
return {
  name = "Spore mine", plan = "floater", size = 12,
  parts = {
    head = false, mandible = false, lash2 = false,
    chest  = { art = "sac", box = { 9, 11 }, shape = "blob", wide = 1.5, long = 1.25 },
    lash1  = { at = { 2, -3 }, turn = 158, long = 0.55, wide = 0.9, bend = 0, wave = { 40, 1, 0 }, slices = 6 },
    spike  = { on = "chest", at = { 0, -3.5 }, turn = 180, size = 0.8, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 22, h = 14 },
    spike1 = { pair = true, on = "chest", at = { 2.6, 2.6 }, turn = 38, size = 0.8, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 22, h = 14 },
    spike2 = { pair = true, on = "chest", at = { 3.4, -1.4 }, turn = 110, size = 0.8, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 22, h = 14 },
    cap    = { on = "chest", at = { 0, -0.6 }, size = 0.8, art = "plate", box = { 13, 11 }, shape = "plate", order = 45, h = 14 },
    eye    = { on = "chest", at = { 0, 2 }, size = 0.55, art = "bore", box = { 7.5, 6 }, shape = "eye", order = 46, h = 14, glow = true },
  },
  attacks = { "burst" },
  roles = { cord = "886664", sac = "b9d652" },
  skins = {
    kraken = { cord = "88635a" },
    behemoth = { cord = "702227" },
    gorgon = { cord = "726356" },
    jormungandr = { cord = "422632" },
    tiamet = { cord = "834135" },
  },
  body = { health = 30, skill = 0, speed = 50, r = 7, weight = 0.3, flies = "low", height = 12, blood = "b9d652", meat = 0 },
  brain = { "swarm", focus = 6 },
  moves = { { "burst", damage = 90, radius = 26, warn = 0.35, push = 30, use = { range = { 0, 14 } } } },
}
