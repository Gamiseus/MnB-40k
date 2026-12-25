-- The Tyranid Prime's own: the whip on its right lies curled up and flies out straight.
return {
  slash2 = { hit = 3, times = { 0.14, 0.13, 0.08, 0.22 }, with = "armR",
    { chest = -6, head = 4, armR = 14, forearmR = 24, bladeR = { bend = 40 }, tail = { bend = 14 } },
    { chest = { turn = -18, y = -2 }, head = 12, armR = 34, forearmR = 60, bladeR = { turn = 30, bend = 170, order = 46 }, armL = -8, tail = { bend = 34 } },
    { chest = { turn = 14, y = 4 }, head = -8, armR = { turn = -46, long = 1.1 }, forearmR = { turn = 34, long = 1.2 }, bladeR = { turn = -56, bend = 236, order = 46 }, armL = 16, tail = { bend = -36 } },
    { chest = { turn = 8, y = 1.5 }, head = -5, armR = -30, forearmR = 14, bladeR = { turn = -20, bend = 90, order = 46 }, armL = 8, tail = { bend = -18 } },
  },
}
