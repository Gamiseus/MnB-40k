-- The Termagant's own: both upper arms stay on the gun whatever it does, and up close it rakes with the claws below.
return {
  walk = { like = "walk", { armL = 0, armR = 0 }, {}, { armL = 0, armR = 0 }, {} },
  cower = { like = "cower",
    { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = { y = -4, turn = 12, h = 5 }, bore = { h = 5 }, chamber = { h = 5 }, mid = { turn = -34, h = 4 } },
    { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = { y = -4, turn = 12, h = 5 }, bore = { h = 5 }, chamber = { h = 5 }, mid = { turn = -34, h = 4 } },
  },
  -- Three shots, one after the other: each throws the gun back and lights its mouth.
  fire = { like = "fire",
    { gun = { y = -3 }, bore = { size = 1.4, glow = 2 }, chamber = { size = 0.86 } },
    { gun = { y = -1 }, chamber = { size = 1.12 } },
  },
  slash = { hit = 2, times = { 0.27, 0.08, 0.22 }, with = "midL",
    { chest = { turn = 14, y = -2.5 }, head = -8, midL = { turn = 30, long = 1.3 }, midforeL = { turn = 34, long = 1.2 }, clawL = { turn = 10, size = 1.2 }, tail = { bend = -30 } },
    { chest = { turn = -16, y = 4 }, head = { turn = 10, y = 1 }, mandible = 20, midL = { turn = -42, long = 1.9 }, midforeL = { turn = 34, long = 1.5, order = 41 }, clawL = { turn = -8, size = 1.35, order = 44 }, tail = { bend = 36 } },
    { chest = { turn = -8, y = 1.5 }, head = 5, midL = { turn = -40, long = 1.3 }, midforeL = 6, clawL = { turn = -14, order = 44 }, tail = { bend = 16 } },
  },
  hurt = { like = "hurt", { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = 8 } },
  eat = { like = "eat", { armL = 0, forearmL = 0, armR = 0, forearmR = 0 }, { armL = 0, forearmL = 0, armR = 0, forearmR = 0 }, { armL = 0, forearmL = 0, armR = 0, forearmR = 0 } },
  -- It lets go of the gun only when it lies.
  dead = { like = "dead",
    { armL = 0, forearmL = 0, armR = 0, forearmR = 0 },
    { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = { turn = -8, h = 5 }, chamber = { h = 5 } },
    { armL = { turn = 30, long = 0.9 }, forearmL = { turn = 70, long = 0.7 }, armR = 10, forearmR = 30, gun = { turn = -34, x = -4, h = 1 }, bore = { glow = false, h = 1 }, chamber = { h = 1 } },
  },
  stun = { like = "stun", { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = { turn = -7, h = 7 } }, { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = { turn = 5, h = 7 } } },
  held = { like = "held", { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = -9 }, { armL = 0, forearmL = 0, armR = 0, forearmR = 0, gun = 9 } },
}
