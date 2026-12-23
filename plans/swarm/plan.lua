-- One ripper: a plate, a mouth and a tail. Three of them are one unit.
return {
  size = 24,
  sheets = { "tyranids" },
  parts = {
    tail  = { on = "chest", at = { 0, -3 }, turn = 190, long = 0.6, wide = 1.1, bend = -55, slices = 12, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 15, h = 2 },
    hump  = { on = "chest", at = { 0, -2.7 }, size = 0.8, art = "plate", box = { 13, 11 }, shape = "plate", order = 29, h = 3 },
    chest = { at = { 0, 0 }, size = 1.1, art = "plate", box = { 13, 11 }, shape = "plate", order = 30, h = 3 },
    jaw   = { on = "chest", at = { 0, 4 }, size = 0.82, art = "gullet", box = { 12, 11 }, shape = "blob", order = 40, h = 3 },
    lower = { on = "jaw", at = { 0, 3.4 }, turn = 180, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 41, h = 3 },
    upper = { on = "jaw", at = { 0, -2 }, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 42, h = 3 },
    wound = { on = "chest", size = 0.6, box = { 12, 13 }, shape = "blob", order = 60, h = 3, hide = true, shadow = false },
  },
  limbs = { jaw = { "jaw" }, tail = { "tail" } },
  sockets = { mouth = { on = "jaw", at = { 0, 5 } } },
  attacks = { "bite" },
  roles = { shell = "59376d", skin = "f1dcbe", cord = "d79e88", claw = "9f291f" },      -- for the plain shapes that stand in for a painting
  -- The hive fleets. Leviathan's colours are those of the paintings.
  skins = {
    leviathan = {},
    kraken = { shell = "9b2720", cord = "d69979" },
    behemoth = { shell = "224866", cord = "b23328" },
    gorgon = { shell = "717938", cord = "b49971" },
    jormungandr = { shell = "cf9426", cord = "69393a" },
    tiamet = { shell = "1b706e", cord = "cf653e" },
  },
}
