-- Shoots round corners at what a node sees.
return {
  name = "Hive Guard", plan = "runner", size = 40,
  parts = {
    blade    = false,
    chest    = { long = 0.8, wide = 0.8, art = "chest_broad", box = { 22.5, 26 }, shape = "plate" },
    tail     = { links = 5 },
    back1    = { on = "chest", at = { 0, -7 }, long = 1.3, wide = 1.67, art = "plate", box = { 13, 11 }, shape = "plate", order = 31, h = 10 },
    back2    = { on = "chest", at = { 0, -0.5 }, long = 1.3, wide = 1.67, art = "plate", box = { 13, 11 }, shape = "plate", order = 32, h = 10 },
    back3    = { on = "chest", at = { 0, 5 }, long = 1.3, wide = 1.67, art = "plate", box = { 13, 11 }, shape = "plate", order = 33, h = 10 },
    pauldron = { pair = true, on = "chest", at = { 8, -4 }, long = 1.1, wide = 0.75, art = "plate", box = { 13, 11 }, shape = "plate", order = 34, h = 10 },
    forearmL = { turn = -118, long = 1.6, wide = 0.6, art = "limb", box = { 6, 14 }, shape = "limb", order = 35, h = 10 },
    forearmR = { turn = -95, long = 0.46, wide = 0.6, art = "limb", box = { 6, 14 }, shape = "limb", order = 35, h = 10 },
    horn     = { pair = true, on = "chest", at = { 9.5, -4.5 }, turn = 155, size = 0.68, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 35, h = 10 },
    armL     = { on = "chest", at = { 4, 0.5 }, turn = 35, long = 0.95, wide = 0.75, order = 36, h = 10 },
    armR     = { on = "chest", at = { 4, 0.5 }, turn = 55, long = 0.8, wide = 0.75, order = 36, h = 10 },
    bore     = { on = "gun", at = "end", turn = 6, long = 1.6, wide = 1.8, art = "mandible", box = { 3, 5.5 }, shape = "spike", order = 36, h = 10 },
    gun      = { on = "chest", at = { -9, 7.5 }, long = 1.03, art = "barrel", box = { 10, 24 }, shape = "gun", order = 37, h = 10, recoil = 2 },
    visor    = { on = "head", at = { 0, 2 }, long = 0.9, wide = 1.1, art = "plate", box = { 13, 11 }, shape = "plate", order = 41, h = 10 },
  },
  body = { health = 240, skill = 30, speed = 64 },
}
