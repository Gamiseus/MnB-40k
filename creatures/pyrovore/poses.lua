-- The Pyrovore's own: with every burst of its flame it goes down in front and swings its head from side to side.
return {
  fire = { hit = 1, times = { 0.12, 0.12, 0.2 },
    { chest = { y = 2, turn = 5 }, head = { y = 2, turn = 14 }, mandible = 26, gun = { y = -2, turn = 4, long = 1.05 }, bore = { size = 1.4, glow = 2 }, bladder = { size = 0.86 }, tail = 10 },
    { chest = { y = 1.5, turn = -5 }, head = { y = 2, turn = -14 }, mandible = 20, gun = { y = -0.5, turn = -4 }, bore = { size = 1.15 }, bladder = { size = 0.94 }, tail = -10 },
    { chest = { y = 0.5 }, head = { y = 0.6 }, bladder = { size = 1.08 } },
  },
}
