-- Low on two legs, big blades high over the back and hands below, feelers at the mouth: Genestealers, Lictors, Leapers.
-- arm, forearm, blade are the upper pair; mid, midfore, claw the hands below.
return {
  size = 38,
  sheets = { "tyranids" },
  parts = {
    foot     = { on = "shin", at = "end", turn = -10, box = { 6.5, 9 }, shape = "claw", order = 8, h = 1 },
    shin     = { on = "thigh", at = "end", turn = -115, long = 0.76, wide = 0.75, art = "limb", box = { 6, 14 }, shape = "limb", order = 9, h = 3 },
    thigh    = { pair = true, on = "chest", at = { 3, -6.2 }, turn = 126, long = 0.93, wide = 1.1, art = "limb", box = { 6, 14 }, shape = "limb", order = 10, h = 7 },
    tailtip  = { on = "tail", at = "end", turn = 4, size = 1.9, art = "tail_tip", box = { 5, 9 }, shape = "spike", order = 14, h = 5 },
    tail     = { on = "chest", at = { 0, -7.5 }, turn = 178, long = 0.72, wide = 0.45, bends = { -4, -22, -20, 10, 30 }, links = 5, taper = 0.45, art = "link", box = { 14, 9 }, shape = "link", order = 15, h = 6 },
    mid      = { pair = true, on = "chest", at = { 4.3, 3.8 }, turn = 67, long = 0.65, wide = 0.75, art = "limb", box = { 6, 14 }, shape = "limb", order = 18, h = 10 },
    midfore  = { on = "mid", at = "end", turn = -52, art = "forearm", box = { 6, 10 }, shape = "limb", order = 19, h = 10 },
    claw     = { on = "midfore", at = "end", turn = -27, size = 0.9, art = "hand", box = { 11.5, 14 }, shape = "hand", order = 20, h = 10 },
    arm      = { pair = true, on = "chest", at = { 4.3, -1.9 }, turn = 142, long = 1.5, art = "limb", box = { 6, 14 }, shape = "limb", order = 23, h = 10 },
    blade    = { on = "forearm", at = "end", turn = -3, size = 1.36, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 24, h = 10 },
    forearm  = { on = "arm", at = "end", turn = -127, long = 0.3, wide = 1.3, box = { 6, 10 }, shape = "limb", order = 25, h = 10 },
    chest    = { long = 0.8, wide = 0.82, box = { 13, 22.5 }, shape = "plate", order = 30, h = 10 },
    feeler2  = { pair = true, on = "head", at = { 3.1, 7.3 }, turn = 24, long = 0.4, wide = 0.6, bend = -28, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 36, h = 10 },
    feeler1  = { pair = true, on = "head", at = { 1.6, 7.5 }, turn = 12, long = 0.4, wide = 0.6, bend = -14, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 37, h = 10 },
    feeler   = { on = "head", at = { 0, 7.5 }, long = 0.4, wide = 0.6, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 38, h = 10 },
    mandible = { pair = true, on = "head", at = { 3.4, 7 }, turn = -8, box = { 3, 5.5 }, shape = "spike", order = 39, h = 10 },
    head     = { on = "chest", at = { 0, 6 }, box = { 11, 14 }, shape = "head", order = 40, h = 10 },
    wound    = { on = "chest", box = { 12, 13 }, shape = "blob", order = 60, h = 10, hide = true, shadow = false },
  },
  limbs = { arm = { "arm", "forearm", "blade" }, leg = { "thigh", "shin", "foot" }, mid = { "mid", "midfore", "claw" } },
  sockets = { mouth = { on = "head", at = { 0, 10 } }, grip = { on = "claw", at = "end" }, back = { on = "chest", at = { 0, -4 } } },
  attacks = { "slash", "slash2", "stab", "stab2" },
  aims = { head = 40 },
  roles = { shell = "59376d", skin = "f1dcbe", cord = "d79e88", claw = "9f291f" },      -- for the plain shapes that stand in for a painting
  -- The hive fleets. Leviathan's colours are those of the paintings.
  skins = {
    leviathan = {},
    kraken = { shell = "9b2720", skin = "f0d4a6", under = "88635a", cord = "d69979" },
    behemoth = { shell = "224866", skin = "b63226", under = "702227", cord = "b23328" },
    gorgon = { shell = "717938", skin = "b9d49a", under = "726356", cord = "b49971" },
    jormungandr = { shell = "cf9426", skin = "423c42", under = "422632", cord = "69393a" },
    tiamet = { shell = "1b706e", skin = "e48149", under = "834135", cord = "cf653e" },
  },
}
