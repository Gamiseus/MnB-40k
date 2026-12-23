-- Goes after one enemy or one place and nothing else.
return {
  name = "Norn Emissary", plan = "runner", size = 69.7,
  parts = {
    arm   = { wide = 1.1 },
    blade = { size = 1.2 },
    chest = { long = 0.85, wide = 0.85, art = "chest_broad", box = { 22.5, 26 }, shape = "plate" },
    claw  = { turn = 0, size = 0.92, art = "hand", box = { 11.5, 14 }, shape = "hand" },
    head  = { size = 1.1 },
    mid   = { turn = 97 },
    tail  = { wide = 0.55, links = 5 },
    thigh = { long = 1.1 },
    crown = { on = "head", at = { 0, -1 }, order = 41, h = 10 },
    chin  = { on = "head", at = { 0, 7 }, size = 0.68, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 42, h = 10 },
    vent1 = { pair = true, on = "chest", at = { 5.5, -2 }, turn = 158, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 43, h = 10 },
    vent2 = { pair = true, on = "chest", at = { 7, -5.5 }, turn = 158, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 10 },
    vent3 = { pair = true, on = "chest", at = { 8.5, -9 }, turn = 158, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 45, h = 10 },
    brain = { on = "chest", at = { 0, -2 }, long = 1.5, wide = 1.17, order = 46, h = 10 },
    ray1  = { pair = true, on = "chest", at = { 6.5, -6.5 }, turn = 163, size = 1.26, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 47, h = 10 },
    ray2  = { pair = true, on = "chest", at = { 8.2, -2.4 }, turn = 149, size = 1.26, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 48, h = 10 },
    ray3  = { pair = true, on = "chest", at = { 10, 1.8 }, turn = 135, size = 1.26, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 49, h = 10 },
  },
  body = { health = 900 },
}
