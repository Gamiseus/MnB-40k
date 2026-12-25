-- The Norn Emissary's own: a blow all round it, for whoever has come too close.
return {
  sweep = { hit = 3, times = { 0.24, 0.14, 0.1, 0.12, 0.26 }, with = "blade",
    { chest = { turn = 24, y = -2 }, head = -14, armL = 24, forearmL = 40, bladeL = { turn = 14, order = 51 }, armR = -46, forearmR = 10, bladeR = { turn = -20, order = 51 }, ray1 = -6, ray2 = -6, ray3 = -6, tail = { bend = -40 } },
    { chest = { turn = 10, y = 1 }, armL = { turn = 16, long = 1.15 }, forearmL = { turn = 70, long = 1.2 }, bladeL = { turn = 20, long = 1.15, order = 51 }, armR = { turn = -30, long = 1.1 }, forearmR = { turn = 40, long = 1.1 }, bladeR = { order = 51 }, mid = 20, tail = { bend = -20 } },
    { chest = { turn = -12, y = 3 }, head = 8, mandible = 28, armL = { turn = -30, long = 1.2 }, forearmL = { turn = 60, long = 1.4 }, bladeL = { turn = 6, long = 1.2, order = 51 }, armR = { turn = 14, long = 1.2 }, forearmR = { turn = 66, long = 1.3 }, bladeR = { turn = 14, long = 1.2, order = 51 }, mid = 36, midfore = 30, ray1 = 8, ray2 = 10, ray3 = 12, tail = { bend = 30 } },
    { chest = { turn = -26, y = 1 }, head = 14, armL = { turn = -58, long = 1.1 }, forearmL = 20, bladeL = { turn = -14, order = 51 }, armR = 30, forearmR = 54, bladeR = { turn = 20, order = 51 }, mid = 20, midfore = 14, tail = { bend = 50 } },
    { chest = { turn = -10 }, head = 5, armL = -30, forearmL = 6, bladeL = { turn = -20, order = 51 }, armR = 10, forearmR = 16, tail = { bend = 18 } },
  },
  -- For the one it has come for: both hands go out from under the blades and close.
  grab = { hit = 3, times = { 0.2, 0.18, 0.1, 0.3 }, with = "claw",
    { chest = { y = -3 }, head = { y = -1 }, arm = 14, forearm = 20, mid = 20, midfore = 20, claw = { turn = 20, size = 1.1 }, tail = { bend = 24 } },
    { chest = { y = -5, long = 0.94 }, head = { y = -1.5 }, mandible = 24, arm = 28, forearm = 44, blade = { turn = 16, order = 51 }, mid = { turn = 6, long = 1.3 }, midfore = { turn = 34, long = 1.2 }, claw = { turn = 28, size = 1.25 }, tail = { bend = 40 } },
    { chest = { y = 6, long = 1.05 }, head = { y = 1.5 }, mandible = -8, arm = 24, forearm = 40, blade = { turn = 14, order = 51 }, mid = { turn = -56, long = 1.7 }, midfore = { turn = 32, long = 1.8, order = 42 }, claw = { turn = -14, size = 1.4, order = 43 }, tail = { bend = -24 } },
    { chest = { y = 2 }, arm = 10, forearm = 16, mid = { turn = -56, long = 1.45 }, midfore = { turn = 24, long = 1.4, order = 42 }, claw = { turn = -32, size = 1.3, order = 43 }, tail = { bend = -8 } },
  },
  -- Here it stays: the legs wide, the blades out to both sides, the spines up.
  brace = { warn = 1, act = 2, hit = 4, after = 5, times = { 0.3, 0.6, 0.6, 0.2, 0.3 },
    { leg = { to = { 15, 8 } }, chest = { y = 1.5 }, arm = 10, forearm = 14, tail = { bend = 20 } },
    { leg = { to = { 21, 5 } }, chest = { y = -1, wide = 1.06, h = 8 }, head = { y = 1, h = 8 }, mandible = 20, arm = { turn = 10, long = 1.1 }, forearm = 44, blade = { turn = -8, order = 51 }, mid = { turn = 6, long = 1.2 }, midfore = 18, claw = { turn = 18, size = 1.15 }, ray1 = 8, ray2 = 12, ray3 = 16, tail = { bend = 60, h = 4 } },
    { from = "brace:2", chest = { y = -0.4, wide = 1.09, h = 8 }, head = { y = 1, turn = 12, h = 8 }, arm = { turn = 12, long = 1.1 }, ray1 = 10, ray2 = 15, ray3 = 20, tail = { bend = 40, h = 4 } },
    { from = "brace:2" },
    { leg = { to = { 14, 5 } }, arm = 6, forearm = 10 },
  },
}
