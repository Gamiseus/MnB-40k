-- A brain that floats, a node with a blast that goes through armour.
return {
  name = "Zoanthrope", plan = "floater", size = 18.6,
  parts = {
    chest    = { long = 0.85, wide = 0.71, art = "belly", box = { 25, 27 }, shape = "plate" },
    lash1    = false,
    lash2    = false,
    tail     = { on = "chest", at = { 0, -12 }, turn = 140, long = 0.75, wide = 1.4, bend = 80, slices = 12, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 12, h = 8 },
    tuck3    = { pair = true, on = "chest", at = { 5, 4 }, turn = 16, size = 0.48, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 20, h = 14 },
    tuck2    = { pair = true, on = "chest", at = { 5.5, 1.5 }, turn = 16, size = 0.48, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 21, h = 14 },
    tuck1    = { pair = true, on = "chest", at = { 5.5, -1 }, turn = 16, size = 0.48, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 22, h = 14 },
    mandible = { order = 24, h = 14 },
    head     = { at = { 0, 8.2 }, order = 25, h = 14 },
    brain    = { on = "chest", at = { 0, 1 }, long = 1.3, wide = 1.2, order = 41, h = 14, glow = 0.5 },
    cowl1    = { on = "chest", at = { 0, -7 }, long = 1.3, wide = 1.5, art = "plate", box = { 13, 11 }, shape = "plate", order = 42, h = 14 },
    cowl2    = { on = "chest", at = { 0, -11.2 }, long = 0.9, wide = 1.17, art = "plate", box = { 13, 11 }, shape = "plate", order = 43, h = 14 },
  },
  roles = { cord = "f1dcbe" },
  body = { health = 130, skill = 42, speed = 74 },
}
