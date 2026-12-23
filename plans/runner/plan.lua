-- Upright on two legs, a long tail behind and two pairs of arms: Gaunts, Warriors, the Hive Tyrant.
-- arm, forearm, blade are the upper pair; mid, midfore, claw the lower one. Either can hold a gun.
-- One pixel here is one on the map for every plan of the Tyranids, so they all share the paintings of sheets/tyranids.
return {
  size = 43,
  sheets = { "tyranids" },
  parts = {
    foot     = { on = "shin", at = "end", turn = -10, box = { 6.5, 9 }, shape = "claw", order = 8, h = 1 },
    shin     = { on = "thigh", at = "end", turn = -127, long = 0.87, wide = 0.75, art = "limb", box = { 6, 14 }, shape = "limb", order = 9, h = 3 },
    thigh    = { pair = true, on = "chest", at = { 2.5, -2 }, turn = 137, long = 0.9, wide = 1.1, art = "limb", box = { 6, 14 }, shape = "limb", order = 10, h = 7 },
    tailtip  = { on = "tail", at = "end", turn = 4, size = 2.2, art = "tail_tip", box = { 5, 9 }, shape = "spike", order = 14, h = 5 },
    tail     = { on = "chest", at = { 0, -7 }, turn = 178, long = 0.8, wide = 0.5, bends = { -4, -22, -22, 6, 26, 26 }, links = 6, taper = 0.45, art = "link", box = { 14, 9 }, shape = "link", order = 15, h = 6 },
    claw     = { on = "midfore", at = "end", turn = -15, art = "foot", box = { 6.5, 9 }, shape = "claw", order = 17, h = 10 },
    mid      = { pair = true, on = "chest", at = { 2.5, -1 }, turn = 73, long = 0.68, wide = 0.65, art = "limb", box = { 6, 14 }, shape = "limb", order = 18, h = 10 },
    midfore  = { on = "mid", at = "end", turn = -58, wide = 0.75, art = "forearm", box = { 6, 10 }, shape = "limb", order = 19, h = 10 },
    arm      = { pair = true, on = "chest", at = { 3, 0.5 }, turn = 112, long = 1.19, wide = 0.85, art = "limb", box = { 6, 14 }, shape = "limb", order = 23, h = 10 },
    blade    = { on = "forearm", at = "end", turn = -15, size = 0.95, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 24, h = 10 },
    forearm  = { on = "arm", at = "end", turn = -97, box = { 6, 10 }, shape = "limb", order = 25, h = 10 },
    chest    = { box = { 13, 22.5 }, shape = "plate", order = 30, h = 10 },
    mandible = { pair = true, on = "head", at = { 3.4, 7 }, turn = -8, box = { 3, 5.5 }, shape = "spike", order = 39, h = 10 },
    head     = { on = "chest", at = { 0, 4.5 }, box = { 11, 14 }, shape = "head", order = 40, h = 10 },
    wound    = { on = "chest", box = { 12, 13 }, shape = "blob", order = 60, h = 10, hide = true, shadow = false },
  },
  limbs = { arm = { "arm", "forearm", "blade" }, leg = { "thigh", "shin", "foot" }, mid = { "mid", "midfore", "claw" } },
  sockets = { mouth = { on = "head", at = { 0, 10 } }, grip = { on = "blade", at = "end" }, back = { on = "chest", at = { 0, -4 } } },
  attacks = { "slash", "slash2", "bite" },
  aims = { head = 35 },
  roles = { shell = "59376d", skin = "f1dcbe", cord = "d79e88", claw = "9f291f" },      -- for the plain shapes that stand in for a painting
  -- The hive fleets. Leviathan's colours are those of the paintings.
  skins = {
    leviathan = {},
    kraken = { shell = "9b2720", skin = "f0d4a6", under = "88635a" },
    behemoth = { shell = "224866", skin = "b63226", under = "702227" },
    gorgon = { shell = "717938", skin = "b9d49a", under = "726356" },
    jormungandr = { shell = "cf9426", skin = "423c42", under = "422632" },
    tiamet = { shell = "1b706e", skin = "e48149", under = "834135" },
  },
}
