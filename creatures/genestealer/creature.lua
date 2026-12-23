-- Four hands and no need of a node. Its claws go through armour.
return {
  name = "Genestealer", plan = "stalker", size = 35.3,
  parts = {
    arm      = { turn = 126, long = 1.43 },
    blade    = { turn = 1, size = 0.94, art = "hand", box = { 11.5, 14 }, shape = "hand" },
    chest    = { wide = 0.9 },
    feeler   = false,
    feeler1  = false,
    feeler2  = false,
    forearm  = { turn = -111, long = 1, wide = 1 },
    head     = { at = { 0, 4 }, art = "head_dome", box = { 11, 15 }, shape = "head" },
    mandible = { size = 0.8 },
    shin     = { turn = -105 },
    tail     = { wide = 0.4, links = 2, taper = 0.7 },
    tailtip  = { size = 0.7 },
    thigh    = { turn = 116, long = 0.75 },
  },
  body = { health = 115, skill = 0, speed = 115 },
}
