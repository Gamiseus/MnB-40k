-- A Warrior that has lived long enough, with a bonesword and a whip.
return {
  name = "Tyranid Prime", plan = "runner", size = 49.9,
  parts = {
    bladeL = { size = 1, art = "sword", box = { 7, 23.5 }, shape = "blade" },
    bladeR = { turn = 55, long = 2.3, wide = 0.9, size = 1, bend = -250, slices = 12, art = "tendril", box = { 3, 23.5 }, shape = "link" },
    crown  = { on = "head", at = { 0, -1 }, order = 41, h = 10 },
    vent1  = { pair = true, on = "chest", at = { 5.5, -2 }, turn = 158, size = 0.68, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 43, h = 10 },
    vent2  = { pair = true, on = "chest", at = { 7, -5.5 }, turn = 158, size = 0.68, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 10 },
    crest2 = { pair = true, on = "chest", at = { 3, 4 }, turn = 168, size = 1.24, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 48, h = 10 },
    crest1 = { on = "chest", at = { 0, 4 }, turn = 180, size = 1.24, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 49, h = 10 },
  },
  roles = { cord = "9f291f" },
  body = { health = 230, skill = 38, speed = 92 },
}
