-- A Ravener that digs further and leaves its tunnel open.
return {
  name = "Hyperadapted Ravener", plan = "coil", size = 44.6,
  parts = {
    claw  = { turn = 10, size = 1.4, art = "hand", box = { 11.5, 14 }, shape = "hand" },
    gland = { on = "claw", at = { 0, 0 }, size = 0.42, art = "sac", box = { 9, 11 }, shape = "blob", order = 26, h = 9 },
    bead3 = { pair = true, on = "chest", at = { 5.5, 2.5 }, long = 0.3, wide = 0.38, art = "sac", box = { 9, 11 }, shape = "blob", order = 33, h = 9 },
    bead2 = { pair = true, on = "chest", at = { 4.5, 0 }, long = 0.3, wide = 0.38, art = "sac", box = { 9, 11 }, shape = "blob", order = 34, h = 9 },
    bead1 = { pair = true, on = "chest", at = { 3.5, -2.5 }, long = 0.3, wide = 0.38, art = "sac", box = { 9, 11 }, shape = "blob", order = 35, h = 9 },
    vent  = { pair = true, on = "chest", at = { 4, -5.5 }, turn = 155, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 9 },
  },
  groups = { crust = { "vent", "bead1", "bead2", "bead3" } },
  roles = { sac = "b9d652" },
  body = { health = 210, skill = 0, speed = 112 },
}
