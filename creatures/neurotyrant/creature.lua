-- A floating brain with two small ones beside it, the node that reaches furthest.
return {
  name = "Neurotyrant", plan = "floater", size = 23.2,
  parts = {
    chest    = { long = 1.45, wide = 1.6, art = "brain", box = { 13, 15 }, shape = "blob" },
    head     = { at = { 0, 4 }, size = 0.91 },
    lash1    = { at = { 0.3, 2.7 }, turn = 66, long = 1.35, wide = 0.75, bend = -105, slices = 8 },
    lash2    = { at = { 1.3, 2.7 }, turn = 78, long = 1.45, wide = 0.75, bend = -112, slices = 8 },
    moteR    = { at = { 13, 2 } },
    lash3    = { pair = true, on = "chest", at = { 2.5, 2.7 }, turn = 92, long = 1.55, wide = 0.75, bend = -122, slices = 8, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 14, h = 8 },
    lash4    = { pair = true, on = "chest", at = { 3.7, 2.7 }, turn = 106, long = 1.6, wide = 0.75, bend = -134, slices = 8, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 15, h = 8 },
    mantle   = { pair = true, on = "chest", at = { 1.25, 1 }, turn = 127, order = 28, h = 14 },
    feeler2  = { pair = true, on = "head", at = { 3.1, 7.3 }, turn = 24, long = 0.4, wide = 0.6, bend = -28, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 36, h = 14 },
    feeler1  = { pair = true, on = "head", at = { 1.6, 7.5 }, turn = 12, long = 0.4, wide = 0.6, bend = -14, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 37, h = 14 },
    feeler   = { on = "head", at = { 0, 7.5 }, long = 0.4, wide = 0.6, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 38, h = 14 },
    motetail = { on = "mote", at = { 0, 4 }, turn = 25, long = 0.5, bend = -60, slices = 3, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 49, h = 14 },
    mote     = { pair = true, on = "chest", at = { 13, 8.3 }, size = 0.46, art = "brain", box = { 13, 15 }, shape = "blob", order = 50, h = 14 },
    motecap  = { on = "mote", at = { 0, -4 }, art = "plate", box = { 13, 11 }, shape = "plate", order = 51, h = 14 },
  },
  groups = { lashes = { "lash1", "lash2", "lash3", "lash4" }, feelers = { "feeler", "feeler1", "feeler2" } },
  attacks = { "bite" },
  skins = {
    kraken = { cord = "d69979" },
    behemoth = { cord = "b23328" },
    gorgon = { cord = "b49971" },
    jormungandr = { cord = "69393a" },
    tiamet = { cord = "cf653e" },
  },
  body = { health = 260, skill = 40, speed = 70, morale = 95, weight = 1.6, reach = 18, flies = "low", height = 14 },
  brain = { "shooter", range = 170, flee_at = 0, nerve = 100, space = 45 },
  moves = {
    { "strike", damage = { 15, 30 } },
    -- Everybody near is hurt at once, without a sound.
    { "roar", id = "psychic_scream", radius = 250, damage = 40, fright = 20, use = { range = { 0, 240 }, every = 7 } },
    -- A Shadow in the Warp for those close to it only.
    { "roar", id = "pulse", radius = 150, fright = 60, gives = { root = 3 }, use = { range = { 0, 130 }, foes = 2, every = 45 },
      button = { name = "Pulse", text = "Enemies close to it lose their nerve.", icon = "wh_skills_tyranids_pulse", cooldown = 45 } },
    -- An order to its broods. rules.lua says what it does.
    { "roar", id = "relay", verb = "call", radius = 0, fright = 0, use = { range = { 0, 900 }, every = 45 },
      button = { name = "Relay", text = "Keeps two broods under control anywhere on the map for 30 seconds.", icon = "wh_skills_tyranids_relay", cooldown = 45 } },
  },
}
