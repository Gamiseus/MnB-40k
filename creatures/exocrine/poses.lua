-- Its legs stand wider behind and close in front, the forelegs hooked under the muzzle.
return {
  idle = { like = "idle",
    { leg1 = { to = { -2.8, 24.5 } }, leg2 = { to = { 15.2, 10.7 } }, leg3 = { to = { 20.3, -8.4 } } },
    { leg1 = { to = { -2.8, 24.5 } }, leg2 = { to = { 15.2, 10.7 } }, leg3 = { to = { 20.3, -8.4 } } },
    { leg1 = { to = { -2.8, 24.5 } }, leg2 = { to = { 15.2, 10.7 } }, leg3 = { to = { 20.3, -8.4 } } },
  },
  walk = { like = "walk",
    { leg1L = { to = { -2.8, 29.5 } }, leg1R = { to = { -2.8, 19.5 } }, leg2L = { to = { 15.2, 5.7 } }, leg2R = { to = { 15.2, 15.7 } }, leg3L = { to = { 20.3, -3.4 } }, leg3R = { to = { 20.3, -13.4 } } },
    { leg1L = { to = { -2.8, 24.5 } }, leg1R = { to = { -0.8, 24.5 } }, leg2L = { to = { 17.2, 10.7 } }, leg2R = { to = { 15.2, 10.7 } }, leg3L = { to = { 20.3, -8.4 } }, leg3R = { to = { 22.3, -8.4 } } },
    { from = "walk:1", mirror = true },
    { from = "walk:2", mirror = true },
  },
  -- Before it fires the forelegs come up and go into the ground like anchors, and it lies down behind the cannon.
  brace = { warn = 1, act = 3, hit = 4, after = 5, times = { 0.8, 0.5, 0.5, 0.5, 0.5 },
    { leg1 = { to = { 11, 24 } }, foot1 = { size = 1.12, h = 18 }, leg2 = { to = { 18, 11 } }, leg3 = { to = { 23, -9 } }, chest = { y = -2 }, head = { y = -1 }, gun = { y = -1 } },
    { leg1 = { to = { 14, 19 } }, thigh1 = 16, foot1 = { turn = 26, size = 1.18, h = 22 }, leg2 = { to = { 20, 10 } }, leg3 = { to = { 25, -11 } }, chest = { y = -4 }, head = { y = -1 }, gun = { y = -2, long = 0.96 } },
    { leg1 = { to = { 9, 29 } }, foot1 = { h = 1 }, leg2 = { to = { 22, 10 } }, leg3 = { to = { 27, -13 } }, chest = { y = -1, wide = 1.05, long = 0.96, h = 8 }, vent1 = { long = 1.12 }, vent2 = { long = 1.12 }, vent3 = { long = 1.12 }, gun = { y = 2 }, bore = { size = 1.08 } },
    { from = "brace:3" },
    { leg1 = { to = { 2, 25 } }, leg2 = { to = { 18, 10.7 } }, leg3 = { to = { 22, -8.4 } } },
  },
}
