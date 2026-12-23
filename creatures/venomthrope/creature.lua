-- Its cloud hides the swarm and poisons men.
return {
  name = "Venomthrope", plan = "floater", size = 18.6,
  parts = {
    feeler2 = { pair = true, on = "head", at = { 3.1, 7.3 }, turn = 24, long = 0.4, wide = 0.6, bend = -28, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 36, h = 14 },
    feeler1 = { pair = true, on = "head", at = { 1.6, 7.5 }, turn = 12, long = 0.4, wide = 0.6, bend = -14, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 37, h = 14 },
    feeler  = { on = "head", at = { 0, 7.5 }, long = 0.4, wide = 0.6, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 38, h = 14 },
    vent1   = { pair = true, on = "chest", at = { 2.6, -5.3 }, turn = 168, size = 1.08, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 43, h = 14 },
    vent2   = { pair = true, on = "chest", at = { 5.2, -6.5 }, turn = 155, size = 1.08, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 14 },
    vent3   = { pair = true, on = "chest", at = { 7.8, -7.7 }, turn = 142, size = 1.08, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 45, h = 14 },
    bladder = { pair = true, on = "chest", at = { 7, -5.9 }, long = 0.8, wide = 0.62, art = "sac", box = { 9, 11 }, shape = "blob", order = 47, h = 14 },
  },
  roles = { cord = "f1dcbe", sac = "b9d652" },
  body = { health = 135, skill = 0, speed = 80 },
}
