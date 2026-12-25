-- The two boneswords: crossed before it in its parry stance, and both at once for Sunder.
return {
  shield = { warn = 1, act = 2, hit = 4, after = 5, times = { 0.12, 0.4, 0.4, 0.1, 0.2 },
    { leg = { to = { 13, 7 } }, chest = { y = -1 }, arm = -24, forearm = 20, blade = { turn = -20, order = 46 }, tail = { bend = 20 } },
    { leg = { to = { 15, 7 } }, chest = { y = -2, long = 0.94 }, head = { y = -1.5 }, arm = -56, forearm = 36, bladeL = { turn = -40, order = 47 }, bladeR = { turn = -40, order = 46 }, mid = 16, tail = { bend = 34 } },
    { from = "shield:2", chest = { y = -1.4, long = 0.95 }, head = { y = -1.5, turn = 5 }, bladeL = { turn = -36, order = 47 }, bladeR = { turn = -36, order = 46 } },
    { from = "shield:2" },
    { leg = { to = { 13, 6 } }, arm = -20, forearm = 16, blade = { turn = -10, order = 46 } },
  },
  sunder = { hit = 3, times = { 0.2, 0.2, 0.1, 0.3 }, with = "blade",
    { chest = { y = -2 }, head = { y = -1 }, arm = 16, forearm = 36, blade = { turn = 10, order = 46 }, tail = { bend = 24 } },
    { chest = { y = -5, long = 0.92 }, head = { y = -1.5, turn = 6 }, mandible = 24, arm = { turn = 30, long = 0.9 }, forearm = { turn = 74, long = 0.9 }, blade = { turn = 24, long = 0.85, wide = 1.15, order = 46, h = 16 }, mid = 14, tail = { bend = 50 } },
    { chest = { y = 6, long = 1.05 }, head = { y = 1 }, mandible = -8, arm = { turn = -68, long = 1.15 }, forearm = { turn = 56, long = 1.35 }, blade = { turn = 6, long = 1.2, order = 46 }, mid = 22, tail = { bend = -30 } },
    { chest = { y = 3 }, arm = { turn = -58, long = 1.05 }, forearm = { turn = 44, long = 1.1 }, blade = { turn = -6, order = 46 }, mid = 10, tail = { bend = -12 } },
  },
}
