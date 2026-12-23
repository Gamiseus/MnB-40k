-- What the Hive Tyrant does besides or differently: its cannon, and the vents on its back.
return {
  idle = { like = "idle",
    {},
    { vents = { long = 1.06 } },
  },
  -- The cannon comes up and stays on its target; then it kicks.
  fire = { hit = 2, times = { 0.3, 0.16 },
    { chest = { turn = -3, y = 0.5 }, gun = { y = 1.5 }, bore = { size = 1.12 }, vents = { long = 1.08 } },
    { chest = { turn = 3, y = -1.5 }, gun = { y = -3 }, bore = { size = 1.45, glow = 2 }, vents = { long = 0.9, wide = 1.15 }, head = -4, tail = { bend = 18 } },
  },
  roar = { like = "roar",
    { gun = -4, vents = { long = 0.86 } },
    { gun = { turn = -10, x = -2 }, vent1 = { turn = -18, long = 1.15, wide = 1.15 }, vent2 = { turn = -6, long = 1.2, wide = 1.2 }, vent3 = { turn = 10, long = 1.25, wide = 1.2 } },
    { gun = { turn = -14, x = -3 }, vent1 = { turn = -24, long = 1.25, wide = 1.2 }, vent2 = { turn = -8, long = 1.3, wide = 1.25 }, vent3 = { turn = 14, long = 1.35, wide = 1.25 } },
    { vents = { long = 1.05 } },
  },
  dead = { like = "dead",
    {},
    { gun = { turn = -10, h = 5 }, bore = { glow = false }, vents = { h = 6 } },
    { gun = { turn = -24, x = -3, h = 2 }, bore = { glow = false, h = 2 }, feed = { h = 3 }, crown = { h = 3 }, chin = { h = 2 }, vent1 = { turn = -12, h = 3 }, vent2 = { turn = 8, h = 3 }, vent3 = { turn = 14, h = 3 } },
  },
}
