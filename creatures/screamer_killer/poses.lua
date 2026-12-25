-- The Screamer-Killer's own: the mouth, and the plasma that glows in it.
return {
  roar = { like = "roar",
    { jaw = { size = 0.88 }, throat = { size = 1.2, glow = 1.4 }, vent1 = { long = 0.86 }, vent2 = { long = 0.86 }, vent3 = { long = 0.86 } },
    { jaw = { y = 2, long = 1.35, wide = 1.12 }, upper = { y = -1.6 }, lower = { y = 1.6 }, throat = { size = 1.7, glow = 2 }, cheek = 16, vent1 = { turn = -10, long = 1.2 }, vent2 = { long = 1.25 }, vent3 = { turn = 10, long = 1.3 } },
    { jaw = { y = 3, long = 1.5, wide = 1.2 }, upper = { y = -2 }, lower = { y = 2 }, throat = { size = 2.1, glow = 3 }, cheek = 24, vent1 = { turn = -14, long = 1.35 }, vent2 = { long = 1.4 }, vent3 = { turn = 14, long = 1.45 } },
    { jaw = { long = 1.08 }, throat = { size = 0.9 } },
  },
  fire = { hit = 1, times = { 0.1, 0.16 },
    { chest = { y = -2.5 }, jaw = { y = 2, long = 1.35, wide = 1.1 }, upper = { y = -1.6 }, lower = { y = 1.6 }, throat = { size = 1.7, glow = 3 }, cheek = 14, arm = 6, mid = 6, tail = { bend = 14 } },
    { chest = { y = -1 }, jaw = { long = 1.12 }, upper = { y = -0.6 }, lower = { y = 0.6 }, throat = { size = 0.8, glow = 0.6 } },
  },
}
