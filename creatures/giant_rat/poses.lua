-- The giant rat's own; the rest is the plan's.
return {
  -- Up on its hind legs, the nose in the wind.
  alert = { every = 0.28,
    { leg1 = { to = { 6, 11 }, h = 10, order = 21 }, leg2 = { to = { 9, -6 } }, chest = { y = -3, long = 0.84, wide = 1.06, h = 10 }, head = { turn = 9, y = 0.5, size = 1.1, h = 16 }, tail = { bend = 30 } },
    { leg1 = { to = { 6, 11.6 }, h = 10, order = 21 }, leg2 = { to = { 9, -6 } }, chest = { y = -3, long = 0.86, wide = 1.05, h = 10 }, head = { turn = -9, y = 1, size = 1.13, h = 16 }, tail = { bend = -20 } },
  },
  held = { every = 0.1,
    { leg1L = { to = { 12, 11 }, h = 8 }, leg1R = { to = { 8, 2 }, h = 8 }, leg2L = { to = { 8, -14 }, h = 8 }, leg2R = { to = { 12, -5 }, h = 8 }, chest = 20, head = { turn = -34, size = 1.1 }, tail = { bend = 160 } },
    { leg1R = { to = { 12, 11 }, h = 8 }, leg1L = { to = { 8, 2 }, h = 8 }, leg2R = { to = { 8, -14 }, h = 8 }, leg2L = { to = { 12, -5 }, h = 8 }, chest = -20, head = { turn = 34, size = 1.1 }, tail = { bend = -160 } },
  },
}
