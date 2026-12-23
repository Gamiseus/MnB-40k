-- Hunts in threes and jumps out of cover.
return {
  name = "Von Ryan's Leaper", plan = "stalker", size = 35.3,
  parts = {
    blade = { turn = -20, size = 1.08 },
    claw  = { turn = -41, size = 0.64, art = "scythe", box = { 11.5, 19.5 }, shape = "blade" },
    head  = { size = 0.79 },
  },
  body = { health = 110, skill = 0, speed = 122 },
}
