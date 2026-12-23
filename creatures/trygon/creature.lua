-- Comes up out of the ground and leaves a tunnel for the others.
return {
  name = "Trygon", plan = "coil", size = 77.8,
  parts = {
    backblade = { size = 0.84 },
    blade     = { size = 0.84 },
    chest     = { long = 0.8, wide = 0.75, art = "chest_broad", box = { 22.5, 26 }, shape = "plate" },
    claw      = { size = 0.84 },
    head      = { size = 1.18 },
    mandible  = { at = { 4.5, 4 }, turn = 12, size = 1.9 },
    crown     = { on = "head", at = { 0, -1 }, order = 41, h = 9 },
    jaw       = { on = "head", at = { 0, 8 }, size = 0.66, art = "gullet", box = { 12, 11 }, shape = "blob", order = 42, h = 9 },
    lower     = { on = "jaw", at = { 0, 3.5 }, turn = 180, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 43, h = 9 },
    upper     = { on = "jaw", at = { 0, -2.5 }, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 44, h = 9 },
  },
  body = { health = 700 },
}
