-- A Termagant with wings.
return {
  name = "Gargoyle", plan = "runner", size = 40,
  parts = {
    blade    = false,
    claw     = false,
    mid      = false,
    midfore  = false,
    wing     = { pair = true, on = "chest", at = { 3.5, 0 }, turn = 75, size = 0.9, order = 16, h = 8 },
    forearmL = { turn = -118, long = 1.6, wide = 0.6, art = "limb", box = { 6, 14 }, shape = "limb", order = 35, h = 10 },
    forearmR = { turn = -95, long = 0.46, wide = 0.6, art = "limb", box = { 6, 14 }, shape = "limb", order = 35, h = 10 },
    armL     = { on = "chest", at = { 4, 0.5 }, turn = 35, long = 0.95, wide = 0.75, order = 36, h = 10 },
    armR     = { on = "chest", at = { 4, 0.5 }, turn = 55, long = 0.8, wide = 0.75, order = 36, h = 10 },
    gun      = { on = "chest", at = { -7.5, 7.5 }, long = 0.7, wide = 0.75, art = "barrel", box = { 10, 24 }, shape = "gun", order = 37, h = 10, recoil = 2 },
    bore     = { on = "gun", at = "end", size = 0.75, order = 38, h = 10, glow = true },
    chamber  = { on = "gun", at = { -0.6, 2.1 }, art = "sac", box = { 9, 11 }, shape = "blob", order = 39, h = 10 },
  },
  roles = { sac = "9f291f" },
  body = { health = 50, skill = 22, speed = 118 },
}
