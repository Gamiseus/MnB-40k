-- Living artillery. It digs in before it fires.
return {
  name = "Exocrine", plan = "platform", size = 45.4,
  parts = {
    bore   = { size = 1.75 },
    foot1  = { turn = -18, size = 1.07, art = "scythe", box = { 11.5, 19.5 }, shape = "blade" },
    gun    = { at = { 0, -3 }, long = 1.57, wide = 1.75 },
    thigh1 = { turn = 69, long = 0.88, wide = 1.3 },
    thigh2 = { turn = 120, long = 0.88, wide = 1.3 },
    thigh3 = { turn = 171, long = 0.88, wide = 1.3 },
    vent1  = { pair = true, on = "chest", at = { 6.5, -8.5 }, turn = 144, size = 1.1, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 43, h = 12 },
    vent2  = { pair = true, on = "chest", at = { 8.5, -5.5 }, turn = 144, size = 1.1, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 12 },
    vent3  = { pair = true, on = "chest", at = { 10.5, -2.5 }, turn = 144, size = 1.1, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 45, h = 12 },
    hood1  = { on = "chest", at = { 0, -11 }, wide = 1.25, art = "plate", box = { 13, 11 }, shape = "plate", order = 52, h = 12 },
    hood2  = { on = "chest", at = { 0, -7 }, wide = 1.25, art = "plate", box = { 13, 11 }, shape = "plate", order = 53, h = 12 },
    hood3  = { on = "chest", at = { 0, -3 }, wide = 1.25, art = "plate", box = { 13, 11 }, shape = "plate", order = 54, h = 12 },
  },
  roles = { acid = "63cffa" },
  body = { health = 550 },
}
