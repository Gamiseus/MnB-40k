-- A Lictor that gets into people's heads.
return {
  name = "Neurolictor", plan = "stalker", size = 35.3,
  parts = {
    arm     = { turn = 166 },
    claw    = { size = 0.76 },
    mid     = { long = 0.45 },
    tail    = false,
    tailtip = { on = "loop", turn = 0, size = 0.42, art = "scythe", box = { 11.5, 19.5 }, shape = "blade" },
    loop    = { on = "chest", at = { 0, -5 }, turn = 242, long = 2.1, wide = 1.05, bend = -245, slices = 12, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 11, h = 7 },
    brain   = { on = "chest", at = { 0, -3.7 }, long = 1.5, wide = 1.08, order = 34, h = 10 },
    horn    = { pair = true, on = "chest", at = { 6, -5 }, turn = 165, size = 0.9, art = "spine", box = { 6.5, 12 }, shape = "spike", order = 35, h = 10 },
  },
  roles = { cord = "f1dcbe" },
  skins = {
    kraken = { cord = "f0d4a6" },
    behemoth = { cord = "b63226" },
    gorgon = { cord = "b9d49a" },
    jormungandr = { cord = "423c42" },
    tiamet = { cord = "e48149" },
  },
  body = { health = 180, skill = 0, speed = 108 },
}
