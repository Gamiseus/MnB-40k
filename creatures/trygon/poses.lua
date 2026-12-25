-- When the Trygon comes up, its crown and its mouth are the last to be free of the ground.
return {
  rise = { like = "rise",
    {},
    {},
    { crown = { hide = true }, jaw = { hide = "all" } },
  },
  -- The lightning comes out of its mouth.
  roar = { like = "roar",
    { jaw = { size = 0.9 } },
    { jaw = { y = 1.5, long = 1.35, wide = 1.1 }, upper = { y = -1.4 }, lower = { y = 1.4 } },
    { jaw = { y = 2, long = 1.5, wide = 1.15 }, upper = { y = -1.7 }, lower = { y = 1.7 } },
    {},
  },
}
