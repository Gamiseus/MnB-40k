-- Its scream holds people where they stand.
return {
  name = "Screamer-Killer", plan = "brute", size = 55.1,
  parts = {
    arm      = { turn = 171, long = 1.25, wide = 1.2 },
    blade    = { size = 1.05 },
    claw     = { size = 1.05 },
    head     = false,
    mandible = false,
    mid      = { turn = 95, long = 1.25, wide = 1.2 },
    brow     = { on = "chest", at = { 0, 7 }, long = 1.4, wide = 1.6, art = "sac", box = { 9, 11 }, shape = "blob", order = 43, h = 12 },
    vent1    = { pair = true, on = "chest", at = { 4.5, -1 }, turn = 161, size = 0.78, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 43, h = 12 },
    cheek    = { pair = true, on = "chest", at = { 5, 8 }, turn = 160, size = 0.8, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 44, h = 12 },
    vent2    = { pair = true, on = "chest", at = { 6, -4.5 }, turn = 161, size = 0.78, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 44, h = 12 },
    jaw      = { on = "chest", at = { 0, 10.5 }, size = 1.15, art = "gullet", box = { 12, 11 }, shape = "blob", order = 45, h = 12 },
    vent3    = { pair = true, on = "chest", at = { 7.5, -8 }, turn = 161, size = 0.78, art = "chimney", box = { 7, 11.5 }, shape = "limb", order = 45, h = 12 },
    throat   = { on = "jaw", at = { 0, 0.5 }, size = 0.65, art = "bore", box = { 7.5, 6 }, shape = "eye", order = 46, h = 12, glow = true },
    lower    = { on = "jaw", at = { 0, 3.5 }, turn = 180, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 47, h = 12 },
    upper    = { on = "jaw", at = { 0, -2.5 }, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 48, h = 12 },
  },
  roles = { sac = "f1dcbe", acid = "63cffa" },
  skins = {
    kraken = { sac = "f0d4a6" },
    behemoth = { sac = "b63226" },
    gorgon = { sac = "b9d49a" },
    tiamet = { sac = "e48149" },
  },
  body = { health = 620 },
}
