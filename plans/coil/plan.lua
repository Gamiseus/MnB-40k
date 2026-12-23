-- No legs: three pairs of blades and a tail of plates that lies curled behind it and pushes it along. The Ravener and the Trygon.
-- arm, forearm, blade are the front pair; mid, midfore, claw the middle one; back, backfore, backblade the last.
return {
  size = 48,
  sheets = { "tyranids" },
  parts = {
    tail      = { on = "chest", at = { 0, -5 }, turn = -85, long = 0.85, bend = -300, links = 16, taper = 0.4, under = true, art = "link", box = { 14, 9 }, shape = "link", order = 12, h = 2 },
    back      = { pair = true, on = "chest", at = { 3.5, -4 }, turn = 171, wide = 0.7, art = "limb", box = { 6, 14 }, shape = "limb", order = 17, h = 9 },
    backblade = { on = "backfore", at = "end", turn = -19, size = 0.62, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 18, h = 9 },
    backfore  = { on = "back", at = "end", turn = -80, art = "forearm", box = { 6, 10 }, shape = "limb", order = 19, h = 9 },
    mid       = { pair = true, on = "chest", at = { 3.5, 0 }, turn = 127, wide = 0.7, art = "limb", box = { 6, 14 }, shape = "limb", order = 20, h = 9 },
    claw      = { on = "midfore", at = "end", turn = -19, size = 0.62, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 21, h = 9 },
    midfore   = { on = "mid", at = "end", turn = -80, art = "forearm", box = { 6, 10 }, shape = "limb", order = 22, h = 9 },
    arm       = { pair = true, on = "chest", at = { 3.5, 4 }, turn = 83, wide = 0.7, art = "limb", box = { 6, 14 }, shape = "limb", order = 23, h = 9 },
    blade     = { on = "forearm", at = "end", turn = -19, size = 0.62, art = "scythe", box = { 11.5, 19.5 }, shape = "blade", order = 24, h = 9 },
    forearm   = { on = "arm", at = "end", turn = -80, box = { 6, 10 }, shape = "limb", order = 25, h = 9 },
    chest     = { box = { 13, 22.5 }, shape = "plate", order = 30, h = 9 },
    mandible  = { pair = true, on = "head", at = { 3.4, 7 }, turn = -8, box = { 3, 5.5 }, shape = "spike", order = 39, h = 9 },
    head      = { on = "chest", at = { 0, 5.5 }, box = { 11, 14 }, shape = "head", order = 40, h = 9 },
    wound     = { on = "chest", box = { 12, 13 }, shape = "blob", order = 60, h = 9, hide = true, shadow = false },
  },
  limbs = { arm = { "arm", "forearm", "blade" }, back = { "back", "backfore", "backblade" }, mid = { "mid", "midfore", "claw" } },
  sockets = { mouth = { on = "head", at = { 0, 10 } }, grip = { on = "blade", at = "end" }, back = { on = "chest", at = { 0, -4 } } },
  attacks = { "slash", "slash2", "stab", "stab2" },
  aims = { head = 40 },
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
