-- The Tyrant Guard's own: two halves of one shell. It shuts them in front of it, and strikes with them.
return {
  shield = { warn = 1, act = 2, hit = 4, after = 5, times = { 0.1, 0.5, 0.5, 0.1, 0.3 },
    { shield = { y = 5, x = -1, turn = -8, order = 42 }, chest = { y = -1 } },
    { leg = { to = { 17, 4 } }, chest = { y = -2, long = 0.95 }, head = { y = -4 }, shield = { x = -4, y = 11, turn = -14, order = 45 }, mid = 14, claw = { hide = true } },
    { from = "shield:2", chest = { y = -1.4, long = 0.96 }, shield = { x = -4, y = 11.6, turn = -14, order = 45 } },
    { from = "shield:2" },
    { shield = { y = 4, turn = -5, order = 42 } },
  },
  -- The shell opens, one claw is drawn back over the head, shoots out between the halves and tears back in.
  slash = { hit = 3, times = { 0.2, 0.22, 0.1, 0.12, 0.2 }, with = "clawL",
    { chest = { y = -2 }, shield = { x = 2, turn = 8 } },
    { chest = { turn = 14, y = -5 }, head = -10, mandible = 14, shield = { x = 4, y = -2, turn = 18 }, midL = { turn = -52, long = 0.62, order = 29 }, midforeL = { turn = 22, long = 0.7, order = 40.5 }, clawL = { turn = 10, size = 1.25, order = 45, h = 20 } },
    { chest = { turn = -12, y = 6 }, head = 10, mandible = 20, shield = { x = 5, y = -1, turn = 20 }, midL = { turn = -78, long = 1.3, wide = 1.2, order = 29 }, midforeL = { turn = 84, long = 1.7, wide = 1.2, order = 40.5 }, clawL = { turn = 14, size = 1.55, order = 45 } },
    { chest = { turn = -18, y = 4 }, head = 12, mandible = 8, shield = { x = 4, turn = 14 }, midL = { turn = -98, long = 1.1, wide = 1.2, order = 29 }, midforeL = { turn = 56, long = 1.25, wide = 1.2, order = 40.5 }, clawL = { turn = -26, size = 1.45, order = 45 } },
    { chest = { turn = -6, y = 1 }, head = 4, shield = { x = 1, turn = 5 } },
  },
  roar = { like = "roar", {}, { shield = { x = 4, turn = 16 } }, { shield = { x = 5, turn = 22 } }, { shield = { x = 1, turn = 4 } } },
}
