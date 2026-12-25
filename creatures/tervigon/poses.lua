-- The Tervigon's own: its young come out of the belly behind it, three at a time.
return {
  idle = { like = "idle",
    {},
    { egg1 = { size = 1.05 }, egg3 = { size = 1.06 }, belly = { long = 1.03 }, young1 = 8 },
    { egg2 = { size = 1.06 }, egg4 = { size = 1.05 }, young2 = -10 },
  },
  -- It squats, the belly fills, bears down three times, and hangs empty.
  birth = { warn = 1, act = 4, hit = 5, after = 6, times = { 0.4, 0.5, 0.5, 0.2, 0.25, 0.4 },
    { leg = { to = { 18, 3 } }, chest = { y = 2 }, head = { y = -1 }, arm = 8, mid = 10, belly = { y = -2, long = 1.1, wide = 1.04 }, tail = { bend = 30 } },
    { leg = { to = { 20, 2 } }, chest = { y = 4, long = 0.96 }, head = { y = -1.5, turn = 8 }, mandible = 20, arm = 14, forearm = 14, mid = 22, midfore = 12, belly = { y = -7, long = 1.3, wide = 1.1 }, egg1 = { size = 1.1 }, egg2 = { size = 1.12 }, egg3 = { size = 1.16 }, egg4 = { size = 1.22 }, young1 = 16, young2 = -14, tail1 = { turn = 34, y = -5 }, tail = { bend = 30 } },
    { leg = { to = { 20, 2 } }, chest = { y = 5, long = 0.93 }, head = { y = -2, turn = -8 }, mandible = 28, arm = 18, forearm = 22, mid = 26, midfore = 16, belly = { y = -11, long = 1.45, wide = 1.02 }, egg1 = { size = 1, y = -1 }, egg2 = { size = 1.04, y = -2 }, egg3 = { size = 1.12, y = -3 }, egg4 = { size = 1.3, y = -4 }, young1 = -10, young2 = 12, tail1 = { turn = 44, y = -8 }, tail = { bend = 30 } },
    { leg = { to = { 20, 2 } }, chest = { y = 6, long = 0.92 }, head = { y = 1, size = 1.06 }, mandible = 36, arm = 22, forearm = 34, mid = 30, midfore = 22, belly = { y = -14, long = 1.5, wide = 0.9 }, egg1 = { size = 0.9, y = -2 }, egg2 = { size = 0.9, y = -3 }, egg3 = { size = 0.9, y = -4 }, egg4 = { size = 1.1, y = -7 }, tail1 = { turn = 50, y = -9 }, tail = { bend = 20 } },
    { leg = { to = { 20, 2 } }, chest = { y = 3 }, head = { y = 2, size = 1.08 }, mandible = 36, arm = 24, forearm = 38, mid = 32, midfore = 26, belly = { y = -4, long = 1.05, wide = 1.12 }, egg1 = { size = 0.8 }, egg2 = { size = 0.7 }, egg3 = { size = 0.6 }, egg4 = { size = 0.45 }, tail1 = { turn = 30, y = -3 }, tail = { bend = 20 } },
    { leg = { to = { 17, 2 } }, chest = { y = 1 }, head = { y = -1, turn = 10 }, mandible = 4, arm = 6, mid = 6, belly = { long = 0.92, wide = 0.95 }, egg1 = { size = 0.9 }, egg2 = { size = 0.85 }, egg3 = { size = 0.8 }, egg4 = { size = 0.75 }, tail = { bend = 14 } },
  },
}
