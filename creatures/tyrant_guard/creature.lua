-- Stands before its leader and takes the shots.
return {
  name = "Tyrant Guard", plan = "brute", size = 39.4,
  parts = {
    arm     = false,
    blade   = false,
    claw    = { turn = -10, size = 0.8, art = "hand", box = { 11.5, 14 }, shape = "hand" },
    forearm = false,
    tail    = false,
    tailtip = false,
    shield  = { pair = true, on = "chest", at = { 10.7, -0.3 }, order = 32, h = 12 },
    collar  = { on = "chest", at = { 0, 5 }, wide = 1.4, art = "plate", box = { 13, 11 }, shape = "plate", order = 41, h = 12 },
  },
  attacks = { "slash", "slash2" },
  body = { health = 300, skill = 0, speed = 82 },
}
