-- Fires barbs that slow whoever they hit.
return {
  name = "Barbgaunt", plan = "runner", size = 40,
  parts = {
    arm     = false,
    blade   = false,
    forearm = false,
    tail    = { links = 3, taper = 0.6 },
    tailtip = { size = 1.3 },
    barb3   = { on = "gun", at = { -3.2, 6.4 }, turn = -125, size = 0.78, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 33, h = 10 },
    barb2   = { on = "gun", at = { -3.2, 3.8 }, turn = -125, size = 0.78, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 34, h = 10 },
    brain   = { on = "chest", at = { 3, -4.5 }, long = 0.64, wide = 0.58, order = 34, h = 10 },
    barb1   = { on = "gun", at = { -3.2, 1.1 }, turn = -125, size = 0.78, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 35, h = 10 },
    loop    = { on = "gun", at = { -1.2, -3.8 }, turn = -120, long = 1.35, wide = 1.35, bend = -250, slices = 12, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 36, h = 10 },
    gun     = { on = "chest", at = { -7.5, -3 }, turn = -14, long = 1.33, wide = 1.25, art = "barrel", box = { 10, 24 }, shape = "gun", order = 42, h = 10, recoil = 2 },
    bore    = { on = "gun", at = "end", size = 1.25, order = 43, h = 10, glow = true },
  },
  skins = {
    kraken = { cord = "d69979" },
    behemoth = { cord = "b23328" },
    gorgon = { cord = "b49971" },
    jormungandr = { cord = "69393a" },
    tiamet = { cord = "cf653e" },
  },
  body = { health = 105, skill = 27, speed = 74 },
}
