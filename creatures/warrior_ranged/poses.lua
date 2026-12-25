-- The deathspitter, which the lower arms hold. The blades above stay out of its way.
return {
  walk = { like = "walk", { midL = 0, midR = 0 }, {}, { midL = 0, midR = 0 }, {} },
  fire = { like = "fire", times = { 0.08, 0.14 },
    { chest = { y = -3, turn = 5 }, gun = { y = -3.5 }, bore = { size = 1.45, glow = 2 }, arm = 10, forearm = 10, blade = 12, vent1 = 8, vent2 = 10 },
    { chest = { y = -1.4, turn = 2 }, gun = { y = -1.4 }, arm = 4, blade = 5 },
  },
  roar = { like = "roar", {}, { gun = { turn = -10, x = -2 } }, { gun = { turn = -14, x = -3 } }, {} },
  eat = { like = "eat", { mid = 0, midfore = 0 }, { mid = 0, midfore = 0 }, { mid = 0 } },
  dead = { like = "dead",
    {},
    { midL = 0, midR = 0, gun = { turn = -8, h = 5 } },
    { midL = { turn = 24, long = 0.9 }, midforeL = { turn = 40, long = 0.7 }, midR = 10, midforeR = 20, gun = { turn = -30, x = -4, h = 1 }, bore = { glow = false, h = 1 }, crown = { h = 3 }, vent1 = { h = 3 }, vent2 = { h = 3 } },
  },
}
