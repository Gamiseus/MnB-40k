-- The Biovore's own: a short mortar on its back and three pairs of mines waiting beside it.
return {
  idle = { like = "idle",
    {},
    { mine1 = { size = 1.06 }, mine2 = { size = 1.1 }, mine3 = { size = 1.06 }, bore = { size = 1.05 } },
    {},
  },
  -- The mortar draws together, opens wide and a mine is gone.
  fire = { like = "fire", times = { 0.5, 0.12, 0.4 },
    { gun = { long = 1.1, wide = 1.1 }, bore = { size = 0.72 }, mine1 = { size = 1.18 }, mine2 = { size = 1.12 }, mine3 = { size = 1.06 } },
    { gun = { long = 0.86, wide = 1.12, y = -1 }, bore = { size = 1.5, glow = false }, mine1 = { hide = true }, mine2 = { y = -1 }, mine3 = { y = -1 } },
    { gun = { long = 0.95 }, bore = { size = 1.1 }, mine1 = { size = 0.5 } },
  },
  dead = { like = "dead",
    {},
    { mine1 = { h = 7 }, mine2 = { h = 7 }, mine3 = { h = 7 } },
    { mine1L = { x = 3, y = -1, h = 2 }, mine1R = { h = 4 }, mine2L = { x = 4, y = 3, size = 0.9, h = 2 }, mine2R = { hide = true }, mine3 = { size = 0.8, h = 4 } },
  },
}
