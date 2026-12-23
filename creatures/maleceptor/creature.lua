-- Drains whoever comes near it.
return {
  name = "Maleceptor", plan = "brute", size = 55.1,
  parts = {
    belly  = { on = "chest", at = { 0, -4.5 }, order = 5, h = 8, core = true },
    lobe3  = { pair = true, on = "chest", at = { 6.5, -8.5 }, long = 0.57, wide = 0.67, art = "brain", box = { 13, 15 }, shape = "blob", order = 31, h = 12, glow = 0.4 },
    lobe2  = { pair = true, on = "chest", at = { 9, -2 }, long = 0.57, wide = 0.67, art = "brain", box = { 13, 15 }, shape = "blob", order = 32, h = 12, glow = 0.4 },
    lobe1  = { pair = true, on = "chest", at = { 6.5, 4.5 }, long = 0.57, wide = 0.67, art = "brain", box = { 13, 15 }, shape = "blob", order = 33, h = 12, glow = 0.4 },
    ridge1 = { on = "chest", at = { 0, -9 }, art = "plate", box = { 13, 11 }, shape = "plate", order = 35, h = 12 },
    ridge2 = { on = "chest", at = { 0, -3.5 }, art = "plate", box = { 13, 11 }, shape = "plate", order = 36, h = 12 },
    ridge3 = { on = "chest", at = { 0, 2 }, art = "plate", box = { 13, 11 }, shape = "plate", order = 37, h = 12 },
  },
  body = { health = 600 },
}
