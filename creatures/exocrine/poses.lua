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
}
