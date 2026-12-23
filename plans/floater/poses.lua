-- The poses of those that hang in the air. The body fills and empties, and the tendrils follow a little later.
-- `size` of the chest would take everything on it along, so it breathes with `wide` and `long`.
return {
  idle = { every = 0.45,
    { lash1 = { bend = 6 }, lash2 = { bend = -4 } },
    { chest = { y = -0.6, wide = 1.03, long = 1.03 }, lash1 = { turn = 3, bend = 14 }, lash2 = { turn = 2, bend = 5 } },
    { chest = { y = -1, wide = 1.05, long = 1.05 }, head = 4, lash1 = { turn = 5, bend = 4 }, lash2 = { turn = 5, bend = 14 } },
    { chest = { y = -0.5, wide = 1.02, long = 1.02 }, head = -3, lash1 = { turn = 2, bend = -6 }, lash2 = { turn = 3, bend = 6 } },
  },
  -- Leans ahead, the tendrils trailing behind.
  walk = { step = 7,
    { chest = { y = 1, turn = 3 }, head = -3, lash1 = { turn = 16, bend = 24 }, lash2 = { turn = 20, bend = 18 } },
    { chest = { y = 1.6, long = 1.05 }, lash1 = { turn = 22, bend = 12 }, lash2 = { turn = 26, bend = 30 } },
    { chest = { y = 1, turn = -3 }, head = 3, lash1 = { turn = 18, bend = 0 }, lash2 = { turn = 24, bend = 18 } },
    { chest = { y = 0.4, wide = 1.04 }, lash1 = { turn = 12, bend = 12 }, lash2 = { turn = 18, bend = 4 } },
  },

  bite = { hit = 2, times = { 0.22, 0.1, 0.22 }, with = "head",
    { chest = { y = -3 }, head = { y = -1.5 }, mandible = 28, lash1 = -10, lash2 = -10 },
    { chest = { y = 4 }, head = { y = 3, long = 1.06 }, mandible = -10, lash1 = 20, lash2 = 24 },
    { chest = { y = 1 }, mandible = -2, lash1 = 8, lash2 = 10 },
  },
  strike = { like = "bite" },
  roar = { warn = 1, act = 2, hit = 3, after = 4, times = { 0.6, 0.7, 0.2, 0.4 },
    { chest = { y = -1, wide = 0.92, long = 0.92 }, head = { y = -1.5 }, lash1 = { turn = -14, bend = -30 }, lash2 = { turn = -14, bend = -30 } },
    { chest = { wide = 1.14, long = 1.14 }, head = { y = 2, size = 1.1 }, mandible = 30, lash1 = { turn = 26, bend = 90 }, lash2 = { turn = 34, bend = 90 } },
    { from = "roar:2", chest = { wide = 1.2, long = 1.2 }, head = { y = 2.6, size = 1.14 }, lash1 = { turn = 30, bend = 110 }, lash2 = { turn = 38, bend = 110 } },
    { chest = { wide = 1.05, long = 1.05 }, mandible = 8, lash1 = { turn = 10, bend = 30 }, lash2 = { turn = 12, bend = 30 } },
  },

  hurt = { times = { 0.16 },
    { chest = { turn = 13, y = -3, wide = 0.94 }, head = -20, mandible = 14, lash1 = { turn = 16, bend = 30 }, lash2 = { turn = 14, bend = 30 } },
  },
  -- Sunk almost to the ground, all of it drawn in.
  sleep = { every = 2,
    { chest = { turn = 6, wide = 0.94, long = 0.94, h = 5 }, head = { turn = 18, y = -1.5, h = 5 }, mandible = { turn = -4, h = 5 }, lash1 = { turn = -10, bend = -60, long = 0.8, h = 2 }, lash2 = { turn = -10, bend = -60, long = 0.8, h = 2 } },
  },
  eat = { every = 0.32,
    { chest = { y = 2, h = 7 }, head = { y = 2, h = 4 }, mandible = { turn = 24, h = 4 }, lash1 = { bend = -20, h = 3 }, lash2 = { bend = -20, h = 3 } },
    { chest = { y = 3, h = 7 }, head = { y = 3.5, turn = 9, h = 3 }, mandible = { turn = -10, h = 3 }, lash1 = { bend = -30, h = 3 }, lash2 = { bend = -26, h = 3 } },
    { chest = { y = 1, h = 8 }, head = { y = 0.5, turn = -12, h = 6 }, mandible = { turn = 5, h = 6 }, lash1 = { bend = -12, h = 3 }, lash2 = { bend = -30, h = 3 } },
  },

  dead = { times = { 0.16, 0.2, 0.4 },
    { chest = { turn = 14, y = -2, wide = 0.95 }, head = -22, mandible = 24, lash1 = { turn = 20, bend = 40 }, lash2 = { turn = 18, bend = 50 } },
    { chest = { turn = 30, wide = 1.06, long = 0.94, h = 6 }, head = { turn = 16, h = 5 }, mandible = { turn = 16, h = 5 }, lash1 = { turn = 34, bend = 90, h = 3 }, lash2 = { turn = 40, bend = 100, h = 3 } },
    { chest = { turn = 40, wide = 1.12, long = 0.9, h = 2 }, head = { turn = 34, y = 1, h = 2 }, mandible = { turn = 22, h = 2 }, lash1 = { turn = 44, bend = 150, h = 1 }, lash2 = { turn = 10, bend = 130, h = 1 }, wound = { hide = false } },
  },
}
