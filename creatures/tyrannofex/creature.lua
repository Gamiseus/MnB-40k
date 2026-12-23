-- Carries a cannon that breaks tanks.
return {
  name = "Tyrannofex", plan = "platform", size = 45.4,
  parts = {
    gun    = { at = { -9.5, 1.5 }, turn = -11, long = 1.6 },
    thigh1 = { turn = 69, long = 0.88, wide = 1.3 },
    thigh2 = { turn = 120, long = 0.88, wide = 1.3 },
    thigh3 = { turn = 171, long = 0.88, wide = 1.3 },
    vent1  = { pair = true, on = "chest", at = { 5, -1.5 }, turn = 153, size = 0.74, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 43, h = 12 },
    vent2  = { pair = true, on = "chest", at = { 6.5, -4.5 }, turn = 153, size = 0.74, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 12 },
    vent3  = { pair = true, on = "chest", at = { 8, -7.5 }, turn = 153, size = 0.74, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 45, h = 12 },
    feed   = { on = "chest", at = { 6, 0 }, turn = 30, long = 1.1, wide = 1.15, bend = -145, slices = 12, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 52, h = 12 },
    hose   = { on = "chest", at = { -8, -7.5 }, turn = -85, bend = 125, slices = 12, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 53, h = 12 },
  },
  roles = { cord = "f1dcbe" },
  body = { health = 850 },
}
