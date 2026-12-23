-- Breathes fire and explodes when it is killed.
return {
  name = "Pyrovore", plan = "platform", size = 26,
  parts = {
    gun     = { long = 0.93, h = 12 },
    bladder = { pair = true, on = "chest", at = { 6.5, 0 }, long = 1.2, wide = 0.75, art = "sac", box = { 9, 11 }, shape = "blob", order = 48, h = 12 },
    tail    = { on = "chest", at = { 0, -7.5 }, turn = 158, long = 2.2, wide = 1.55, bend = -240, slices = 12, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 55, h = 12 },
    tailtip = { on = "tail", at = "end", turn = -10, size = 0.58, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 56, h = 12 },
  },
  roles = { cord = "f1dcbe", sac = "9f291f", acid = "e76332" },
  body = { health = 190, skill = 0, speed = 74 },
}
