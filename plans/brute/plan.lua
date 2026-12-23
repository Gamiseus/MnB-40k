-- A broad trunk on two thick legs with two pairs of heavy limbs: the Carnifex and those like it.
-- arm, forearm, blade are the upper pair; mid, midfore, claw the lower one.
return {
  size = 34,
  sheets = { "tyranids" },
  parts = {
    tailtip  = { on = "tail", at = "end", turn = 10, size = 1.15, art = "tail_tip", box = { 5, 9 }, shape = "spike", order = 6, h = 5 },
    tail     = { on = "chest", at = { 0, -7 }, turn = 178, wide = 0.6, bends = { -30, -15 }, links = 2, taper = 0.7, art = "link", box = { 14, 9 }, shape = "link", order = 7, h = 6 },
    foot     = { on = "shin", at = "end", turn = -10, box = { 6.5, 9 }, shape = "claw", order = 8, h = 1 },
    shin     = { on = "thigh", at = "end", turn = -108, long = 0.76, wide = 0.75, art = "limb", box = { 6, 14 }, shape = "limb", order = 9, h = 4 },
    thigh    = { pair = true, on = "chest", at = { 2.5, -6 }, turn = 119, long = 1.14, wide = 1.1, art = "limb", box = { 6, 14 }, shape = "limb", order = 10, h = 8 },
    mid      = { pair = true, on = "chest", at = { 4.5, 0.5 }, turn = 93, long = 1.06, art = "limb", box = { 6, 14 }, shape = "limb", order = 18, h = 12 },
    claw     = { on = "midfore", at = "end", turn = -20, size = 0.88, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 19, h = 12 },
    midfore  = { on = "mid", at = "end", turn = -94, wide = 1.1, art = "forearm", box = { 6, 10 }, shape = "limb", order = 20, h = 12 },
    arm      = { pair = true, on = "chest", at = { 4.5, 0.5 }, turn = 148, long = 1.06, art = "limb", box = { 6, 14 }, shape = "limb", order = 23, h = 12 },
    blade    = { on = "forearm", at = "end", turn = -20, size = 0.88, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 24, h = 12 },
    forearm  = { on = "arm", at = "end", turn = -94, wide = 1.1, box = { 6, 10 }, shape = "limb", order = 25, h = 12 },
    chest    = { long = 0.96, art = "chest_broad", box = { 22.5, 26 }, shape = "plate", order = 30, h = 12 },
    mandible = { pair = true, on = "head", at = { 3.4, 7 }, turn = -8, box = { 3, 5.5 }, shape = "spike", order = 39, h = 12 },
    head     = { on = "chest", at = { 0, 4.6 }, size = 1.1, box = { 11, 14 }, shape = "head", order = 40, h = 12 },
    wound    = { on = "chest", box = { 12, 13 }, shape = "blob", order = 60, h = 12, hide = true, shadow = false },
  },
  limbs = { arm = { "arm", "forearm", "blade" }, leg = { "thigh", "shin", "foot" }, mid = { "mid", "midfore", "claw" } },
  sockets = { mouth = { on = "head", at = { 0, 10 } }, grip = { on = "claw", at = "end" }, back = { on = "chest", at = { 0, -4 } }, birth = { on = "chest", at = { 0, -12 } } },
  attacks = { "slash", "slash2", "stab", "stab2" },
  aims = { head = 25 },
  roles = { shell = "59376d", skin = "f1dcbe", cord = "d79e88", claw = "9f291f" },      -- for the plain shapes that stand in for a painting
  -- The hive fleets. Leviathan's colours are those of the paintings.
  skins = {
    leviathan = {},
    kraken = { shell = "9b2720", skin = "f0d4a6", under = "88635a", sac = "d69979" },
    behemoth = { shell = "224866", skin = "b63226", under = "702227", sac = "b23328" },
    gorgon = { shell = "717938", skin = "b9d49a", under = "726356", sac = "b49971" },
    jormungandr = { shell = "cf9426", skin = "423c42", under = "422632", sac = "423c42" },
    tiamet = { shell = "1b706e", skin = "e48149", under = "834135", sac = "cf653e" },
  },
}
