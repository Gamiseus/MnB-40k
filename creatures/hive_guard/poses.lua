-- The Hive Guard's own: it takes the ground with both feet before it fires for long, and never lets go of the cannon.
return {
  walk = { like = "walk", { armL = 0, armR = 0 }, {}, { armL = 0, armR = 0 }, {} },
  fire = { like = "fire", times = { 0.1, 0.18 },
    { chest = { y = -4, turn = 6 }, gun = { y = -3.5 }, bore = { size = 1.4 }, pauldron = 8, horn = 10 },
    { chest = { y = -1.6, turn = 2 }, gun = { y = -1.2 } },
  },
  brace = { warn = 1, act = 2, hit = 3, after = 4, times = { 0.3, 0.6, 0.3, 0.3 },
    { leg = { to = { 14, 9 } }, chest = { y = 2 }, head = { y = 1 }, tail = { bend = 20 } },
    { leg = { to = { 19, 6 } }, chest = { y = -2, long = 0.95, wide = 1.05, h = 7 }, head = { y = -1.5, h = 7 }, gun = { y = 3.5, h = 8 }, pauldron = { x = 1.5, turn = 10 }, horn = { x = 1.5, turn = 14 }, mid = 20, tail = { bend = -30, h = 3 } },
    { from = "brace:2" },
    { leg = { to = { 14, 6 } }, tail = { bend = 0 } },
  },
  -- With the barrel, from the side.
  slash = { hit = 2, times = { 0.27, 0.08, 0.22 }, with = "gun",
    { chest = { turn = -22, y = -2 }, head = 14, gun = { turn = -10, y = -2 }, tail = { bend = 30 } },
    { chest = { turn = 24, y = 4 }, head = -12, gun = { turn = 14, y = 5 }, tail = { bend = -40 } },
    { chest = { turn = 12, y = 1.5 }, head = -6, gun = { turn = 6, y = 1 }, tail = { bend = -14 } },
  },
  slash2 = { like = "slash" },      -- the cannon is on one side only
  hurt = { like = "hurt", { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = 6 } },
  dead = { like = "dead",
    { armL = 0, forearmL = 0, armR = 0, forearmR = 0 },
    { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = { turn = -8, h = 5 } },
    { armL = { turn = 30, long = 0.9 }, forearmL = { turn = 70, long = 0.7 }, armR = 10, forearmR = 30, gun = { turn = -26, x = -4, h = 1 }, bore = { h = 1 }, visor = { h = 2 } },
  },
  stun = { like = "stun", { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = { turn = -7, h = 7 } }, { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = { turn = 5, h = 7 } } },
  held = { like = "held", { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = -9 }, { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = 9 } },
}
