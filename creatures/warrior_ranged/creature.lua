-- A node with a deathspitter: broods follow it.
return {
  name = "Warrior, ranged", plan = "runner", size = 49.9,
  parts = {
    claw     = false,
    midforeL = { turn = -118, long = 1.6, wide = 0.6, art = "limb", box = { 6, 14 }, shape = "limb", order = 35, h = 10 },
    midforeR = { turn = -95, long = 0.46, wide = 0.6, art = "limb", box = { 6, 14 }, shape = "limb", order = 35, h = 10 },
    midL     = { on = "chest", at = { 4, 0.5 }, turn = 35, long = 0.95, wide = 0.75, order = 36, h = 10 },
    midR     = { on = "chest", at = { 4, 0.5 }, turn = 55, long = 0.8, wide = 0.75, order = 36, h = 10 },
    gun      = { on = "chest", at = { -9, 7.5 }, long = 1.03, art = "barrel", box = { 10, 24 }, shape = "gun", order = 37, h = 10, recoil = 2 },
    bore     = { on = "gun", at = "end", order = 38, h = 10, glow = true },
    crown    = { on = "head", at = { 0, -1 }, order = 41, h = 10 },
    vent1    = { pair = true, on = "chest", at = { 5.5, -2 }, turn = 158, size = 0.68, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 43, h = 10 },
    vent2    = { pair = true, on = "chest", at = { 7, -5.5 }, turn = 158, size = 0.68, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 10 },
  },
  body = { health = 190, skill = 35, speed = 88 },
}
