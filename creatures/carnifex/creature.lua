-- Paws the ground, then charges in a straight line.
return {
  name = "Carnifex", plan = "brute", size = 55.1,
  parts = {
    claw   = { turn = 2, wide = 1.25, size = 1, art = "pincer", box = { 9, 15.8 }, shape = "blade" },
    thumb  = { on = "midfore", at = "end", turn = -24, wide = 1.1, flip = true, art = "pincer", box = { 9, 15.8 }, shape = "blade", order = 18, h = 12 },
    spine4 = { pair = true, on = "chest", at = { 7, -7 }, turn = 152, size = 0.87, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 34, h = 12 },
    spine3 = { pair = true, on = "chest", at = { 3, -7 }, turn = 168, size = 0.87, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 35, h = 12 },
    spine2 = { pair = true, on = "chest", at = { 7, 0 }, turn = 152, size = 0.87, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 36, h = 12 },
    spine1 = { pair = true, on = "chest", at = { 3, 0 }, turn = 168, size = 0.87, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 37, h = 12 },
    horn   = { on = "head", at = { 0, 6.5 }, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 41, h = 12 },
  },
  body = { health = 600 },
}
