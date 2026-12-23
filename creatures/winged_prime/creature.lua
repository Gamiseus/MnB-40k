-- A node that flies and comes down among the enemy.
return {
  name = "Winged Prime", plan = "runner", size = 49.9,
  parts = {
    claw    = false,
    mid     = false,
    midfore = false,
    wing    = { pair = true, on = "chest", at = { 3.5, 0 }, turn = 75, order = 16, h = 8 },
    root    = { pair = true, on = "chest", at = { 6.5, -3 }, turn = 146, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 36, h = 10 },
    crown   = { on = "head", at = { 0, -1 }, order = 41, h = 10 },
    vent1   = { pair = true, on = "chest", at = { 5.5, -2 }, turn = 158, size = 0.68, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 43, h = 10 },
    vent2   = { pair = true, on = "chest", at = { 7, -5.5 }, turn = 158, size = 0.68, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 10 },
    crest2  = { pair = true, on = "chest", at = { 3, 4 }, turn = 168, size = 1.24, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 48, h = 10 },
    crest1  = { on = "chest", at = { 0, 4 }, turn = 180, size = 1.24, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 49, h = 10 },
  },
  body = { health = 220, skill = 0, speed = 112 },
}
