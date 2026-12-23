-- The poses of those that stand on six planted legs with a gun on their back. They walk with three legs down at any time:
-- the front and hind one of a side with the middle one of the other.
return {
  idle = { every = 0.9,
    { leg1 = { to = { 3.4, 21.8 } }, leg2 = { to = { 13.5, 12.7 } }, leg3 = { to = { 19.9, -1.9 } } },
    { leg1 = { to = { 3.4, 21.8 } }, leg2 = { to = { 13.5, 12.7 } }, leg3 = { to = { 19.9, -1.9 } }, chest = { wide = 1.03 }, side1 = { x = 0.6 }, side2 = { x = 0.9 }, side3 = { x = 0.6 } },
    { leg1 = { to = { 3.4, 21.8 } }, leg2 = { to = { 13.5, 12.7 } }, leg3 = { to = { 19.9, -1.9 } }, head = 10 },
  },
  walk = { step = 5,
    { leg1L = { to = { 4, 26 } }, leg2L = { to = { 13.5, 8 } }, leg3L = { to = { 19.9, 2.5 } }, leg1R = { to = { 4, 16 } }, leg2R = { to = { 13.5, 18 } }, leg3R = { to = { 19.9, -7.5 } }, chest = 2, head = -3 },
    { leg1L = { to = { 4, 21 } }, leg2L = { to = { 15.5, 13 } }, leg3L = { to = { 19.9, -2.5 } }, leg1R = { to = { 6, 21 } }, leg2R = { to = { 13.5, 13 } }, leg3R = { to = { 21, -2.5 } }, foot2L = { h = 6 }, foot1R = { h = 6 }, foot3R = { h = 6 }, chest = { x = 0.6, y = 0.6 } },
    { from = "walk:1", mirror = true },
    { from = "walk:2", mirror = true },
  },

  -- A front leg comes off the ground and down like a pick.
  stab = { hit = 2, times = { 0.26, 0.1, 0.24 }, with = "leg1L",
    { chest = { y = -2, turn = -4 }, head = -8, thigh1L = { turn = 24, long = 0.95, order = 34 }, shin1L = { turn = 34, order = 36 }, foot1L = { turn = 34, long = 0.9, order = 35 } },
    { chest = { y = 2.5, turn = 4 }, head = 8, thigh1L = { turn = -38, long = 1.2, order = 34 }, shin1L = { turn = 62, long = 1.5, order = 36 }, foot1L = { turn = 14, long = 1.3, order = 35 } },
    { chest = { y = 1 }, head = 4, thigh1L = { turn = -20, order = 34 }, shin1L = { turn = 24, order = 36 }, foot1L = { turn = 4, order = 35 } },
  },
  strike = { like = "stab" },
  bite = { hit = 2, times = { 0.2, 0.09, 0.2 }, with = "head",
    { chest = { y = -1 }, head = { y = -2.5, size = 1.06 }, mandible = 28 },
    { chest = { y = 3.5 }, head = { y = 2.6, long = 1.16 }, mandible = -10 },
    { chest = { y = 0.5 }, head = { y = 1.5 }, mandible = -2 },
  },
  -- The gun swells, kicks and settles.
  fire = { hit = 2, times = { 0.34, 0.12, 0.26 },
    { chest = { y = 0.8, wide = 1.04 }, gun = { long = 0.94, wide = 1.12 }, side1 = { x = 1 }, side2 = { x = 1.4 }, side3 = { x = 1 }, head = { y = -1 } },
    { chest = { y = -2.5 }, gun = { y = -2.5, long = 1.06, wide = 0.94 }, bore = { size = 1.3, glow = 1 }, side1 = { x = -0.6 }, side2 = { x = -0.8 }, side3 = { x = -0.6 }, head = { y = -1.5, turn = 6 } },
    { chest = { y = -0.8 }, gun = { y = -0.8 } },
  },

  hurt = { times = { 0.16 },
    { chest = { turn = 8, y = -3 }, head = { turn = -22, y = -1 }, mandible = 16, side1 = { x = -0.8 }, side2 = { x = -1 } },
  },
  -- Down on its belly, the legs folded over it.
  sleep = { every = 2,
    { chest = { h = 5 }, head = { turn = 16, y = -4, h = 3 }, mandible = { turn = -4, h = 3 }, leg1 = { to = { 4, 15 } }, leg2 = { to = { 10, 7 } }, leg3 = { to = { 12, -4 } }, thigh1 = { h = 5 }, thigh2 = { h = 5 }, thigh3 = { h = 5 }, gun = { y = -1, long = 0.9, h = 6 }, bore = { glow = false, h = 6 } },
  },
  eat = { every = 0.34,
    { leg1 = { to = { 5, 21 } }, leg2 = { to = { 13.5, 12.7 } }, leg3 = { to = { 19.9, -1.9 } }, chest = { y = 2, h = 7 }, head = { y = 2, h = 4 }, mandible = { turn = 26, h = 4 } },
    { leg1 = { to = { 5, 21 } }, leg2 = { to = { 13.5, 12.7 } }, leg3 = { to = { 19.9, -1.9 } }, chest = { y = 2.6, h = 7 }, head = { y = 3, long = 1.08, turn = 10, h = 3 }, mandible = { turn = -10, h = 3 } },
    { leg1 = { to = { 5, 21 } }, leg2 = { to = { 13.5, 12.7 } }, leg3 = { to = { 19.9, -1.9 } }, chest = { y = 1, h = 8 }, head = { y = 0.5, turn = -14, h = 6 }, mandible = { turn = 6, h = 6 } },
  },

  -- The legs give way to the sides and it drops between them.
  dead = { times = { 0.14, 0.18, 0.35 },
    { chest = { turn = 6, y = -2 }, head = { turn = -24, y = -1 }, mandible = 24, leg1L = { to = { 9, 24 } }, leg1R = { to = { 3, 18 } }, leg2 = { to = { 17, 12 } }, leg3 = { to = { 22, -3 } }, gun = 6 },
    { chest = { turn = 12, y = -1, h = 6 }, head = { turn = 10, h = 4 }, mandible = { turn = 16, h = 4 }, thigh1L = 36, shin1L = 30, thigh1R = -20, thigh2 = 10, shin2 = 34, thigh3L = 10, shin3 = 30, gun = { turn = 10, h = 7 }, bore = { glow = false, h = 7 } },
    { chest = { turn = 16, wide = 1.05, h = 2 }, head = { turn = 30, y = 0.5, h = 2 }, mandible = { turn = 26, h = 2 }, side1 = { x = 1.6, h = 2 }, side2 = { x = 2.2, h = 2 }, side3 = { x = 1.4, h = 2 },
      thigh1L = { turn = 30, h = 2 }, shin1L = { turn = 56, h = 2 }, foot1L = { turn = 20, h = 1 }, thigh1R = { turn = 12, h = 2 }, shin1R = { turn = 40, h = 2 }, foot1R = { turn = 30, h = 1 }, thigh2L = { turn = 8, h = 2 }, thigh2R = { turn = -20, h = 2 }, shin2 = { turn = 66, h = 2 }, foot2 = { turn = 14, h = 1 },
      thigh3 = { turn = 14, h = 2 }, shin3 = { turn = 50, h = 2 }, foot3 = { turn = 26, h = 1 }, gun = { turn = 14, x = 2, h = 4 }, bore = { glow = false, h = 4 }, wound = { hide = false } },
  },
}
