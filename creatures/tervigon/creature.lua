-- A node that bears Termagants in the middle of a battle.
return {
  name = "Tervigon", plan = "brute", size = 55.1,
  parts = {
    blade  = { turn = -16, size = 1, art = "leg_spike", box = { 5, 14 }, shape = "blade" },
    claw   = { turn = -16, size = 1, art = "leg_spike", box = { 5, 14 }, shape = "blade" },
    tail   = { bends = { -10, -25, 10, 25 }, links = 4, taper = 0.6 },
    belly  = { on = "chest", at = { 0, -4 }, order = 5, h = 8, core = true },
    egg4   = { pair = true, on = "chest", at = { 6, -9 }, long = 0.9, art = "sac", box = { 9, 11 }, shape = "blob", order = 31, h = 12 },
    egg3   = { pair = true, on = "chest", at = { 8.5, -4 }, long = 0.9, art = "sac", box = { 9, 11 }, shape = "blob", order = 32, h = 12 },
    egg2   = { pair = true, on = "chest", at = { 6, 1 }, long = 0.9, art = "sac", box = { 9, 11 }, shape = "blob", order = 33, h = 12 },
    egg1   = { pair = true, on = "chest", at = { 8.5, 6 }, long = 0.9, art = "sac", box = { 9, 11 }, shape = "blob", order = 34, h = 12 },
    ridge1 = { on = "chest", at = { 0, -8.5 }, long = 1.3, wide = 1.4, art = "plate", box = { 13, 11 }, shape = "plate", order = 35, h = 12 },
    ridge2 = { on = "chest", at = { 0, -3.5 }, long = 1.2, wide = 1.17, art = "plate", box = { 13, 11 }, shape = "plate", order = 36, h = 12 },
    young1 = { on = "chest", at = { -3.5, 2 }, size = 0.5, art = "head", box = { 11, 14 }, shape = "head", order = 37, h = 12 },
    young2 = { on = "chest", at = { 2.5, 1 }, size = 0.5, art = "head", box = { 11, 14 }, shape = "head", order = 37, h = 12 },
  },
  skins = {
    jormungandr = { sac = "69393a" },
  },
  body = { health = 800 },
}
