-- Small and weak. It carries its node's voice further.
return {
  name = "Neurogaunt", plan = "runner", size = 32.7,
  parts = {
    blade = { turn = -47, size = 0.48, art = "hand", box = { 11.5, 14 }, shape = "hand" },
    head  = { size = 0.86 },
    brain = { on = "chest", at = { 0, -3 }, long = 0.71, wide = 0.67, order = 34, h = 10 },
    cap   = { on = "chest", at = { 0, -7 }, long = 0.7, wide = 0.67, art = "plate", box = { 13, 11 }, shape = "plate", order = 35, h = 10 },
  },
  body = { health = 40, skill = 0, speed = 96 },
}
