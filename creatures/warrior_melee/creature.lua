-- A node with two boneswords: broods follow it.
return {
  name = "Warrior, melee", plan = "runner", size = 49.9,
  parts = {
    blade = { size = 1, art = "sword", box = { 7, 23.5 }, shape = "blade" },
    crown = { on = "head", at = { 0, -1 }, order = 41, h = 10 },
    vent1 = { pair = true, on = "chest", at = { 5.5, -2 }, turn = 158, size = 0.68, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 43, h = 10 },
    vent2 = { pair = true, on = "chest", at = { 7, -5.5 }, turn = 158, size = 0.68, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 10 },
  },
  body = { health = 200, skill = 0, speed = 95 },
  moves = { "strike", { "strike", id = "sunder", verb = "sunder", use = { chance = 0 } } },      -- a skill: never unasked
}
