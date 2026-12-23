-- Three pairs of planted legs and a gun along the middle of the back: Biovore, Pyrovore, Exocrine, Tyrannofex.
return {
  size = 28,
  sheets = { "tyranids" },
  parts = {
    thigh3   = { pair = true, on = "chest", at = { 4.5, -7.5 }, turn = 141, long = 1.08, art = "limb", box = { 6, 14 }, shape = "limb", order = 10, h = 8 },
    foot3    = { on = "shin3", at = "end", turn = -22, art = "leg_spike", box = { 5, 14 }, shape = "blade", order = 11, h = 2 },
    shin3    = { on = "thigh3", at = "end", turn = -88, long = 0.7, wide = 1.1, art = "forearm", box = { 6, 10 }, shape = "limb", order = 12, h = 7 },
    thigh2   = { pair = true, on = "chest", at = { 4.5, -1 }, turn = 104, long = 1.08, art = "limb", box = { 6, 14 }, shape = "limb", order = 13, h = 8 },
    foot2    = { on = "shin2", at = "end", turn = -22, art = "leg_spike", box = { 5, 14 }, shape = "blade", order = 14, h = 2 },
    shin2    = { on = "thigh2", at = "end", turn = -88, long = 0.7, wide = 1.1, art = "forearm", box = { 6, 10 }, shape = "limb", order = 15, h = 7 },
    thigh1   = { pair = true, on = "chest", at = { 4.5, 5.5 }, turn = 67, long = 1.08, art = "limb", box = { 6, 14 }, shape = "limb", order = 16, h = 8 },
    foot1    = { on = "shin1", at = "end", turn = -22, art = "leg_spike", box = { 5, 14 }, shape = "blade", order = 17, h = 12 },
    shin1    = { on = "thigh1", at = "end", turn = -88, long = 0.7, wide = 1.1, art = "forearm", box = { 6, 10 }, shape = "limb", order = 18, h = 12 },
    chest    = { art = "chest_broad", box = { 22.5, 26 }, shape = "plate", order = 30, h = 12 },
    side3    = { pair = true, on = "chest", at = { 7.5, -5.5 }, wide = 0.83, art = "plate", box = { 13, 11 }, shape = "plate", order = 31, h = 12 },
    side2    = { pair = true, on = "chest", at = { 7.5, -0.5 }, wide = 0.83, art = "plate", box = { 13, 11 }, shape = "plate", order = 32, h = 12 },
    side1    = { pair = true, on = "chest", at = { 7.5, 4.5 }, wide = 0.83, art = "plate", box = { 13, 11 }, shape = "plate", order = 33, h = 12 },
    mandible = { pair = true, on = "head", at = { 3.4, 7 }, turn = -8, box = { 3, 5.5 }, shape = "spike", order = 39, h = 12 },
    head     = { on = "chest", at = { 0, 7.5 }, size = 0.85, box = { 11, 14 }, shape = "head", order = 40, h = 12 },
    gun      = { on = "chest", at = { 0, -5.5 }, art = "barrel", box = { 10, 24 }, shape = "gun", order = 50, h = 12, recoil = 3 },
    bore     = { on = "gun", at = "end", box = { 7.5, 6 }, shape = "eye", order = 51, h = 12, glow = true },
    wound    = { on = "chest", box = { 12, 13 }, shape = "blob", order = 60, h = 12, hide = true, shadow = false },
  },
  limbs = { leg1 = { "thigh1", "shin1", "foot1" }, leg2 = { "thigh2", "shin2", "foot2" }, leg3 = { "thigh3", "shin3", "foot3" } },
  sockets = { muzzle = { on = "gun", at = { 0, 15 } }, mouth = { on = "head", at = { 0, 10 } }, back = { on = "chest", at = { 0, -4 } } },
  attacks = { "stab", "stab2", "bite" },
  aims = { head = 40 },
  roles = { shell = "59376d", skin = "f1dcbe", cord = "d79e88", claw = "9f291f" },      -- for the plain shapes that stand in for a painting
  -- The hive fleets. Leviathan's colours are those of the paintings.
  skins = {
    leviathan = {},
    kraken = { shell = "9b2720", skin = "f0d4a6", under = "88635a", cord = "f0d4a6" },
    behemoth = { shell = "224866", skin = "b63226", under = "702227", cord = "b63226" },
    gorgon = { shell = "717938", skin = "b9d49a", under = "726356", cord = "b9d49a" },
    jormungandr = { shell = "cf9426", skin = "423c42", under = "422632", cord = "423c42" },
    tiamet = { shell = "1b706e", skin = "e48149", under = "834135", cord = "e48149" },
  },
}
