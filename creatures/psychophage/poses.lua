-- The Psychophage's own: the great mouth and the feelers round it, which are never still.
return {
  idle = { like = "idle",
    {},
    { jaw = { long = 1.06 }, lip1 = { bend = 14 }, lip2 = { bend = -16 }, lip3 = { bend = 12 } },
    { lip1 = { bend = -12 }, lip2 = { bend = 12 }, lip3 = { bend = -14 } },
  },
  roar = { like = "roar",
    { jaw = { size = 0.9 }, lip1 = { bend = -30 }, lip2 = { bend = -40 }, lip3 = { bend = 30 }, vent1 = { long = 0.84 }, vent2 = { long = 0.84 }, vent3 = { long = 0.84 } },
    { jaw = { y = 1.5, long = 1.3, wide = 1.06 }, upper = { y = -1.5 }, lower = { y = 1.5 }, lip1 = { turn = 20, bend = 60 }, lip2 = { turn = 26, bend = 50 }, lip3 = { turn = 20, bend = -60 }, vent1 = { turn = -8, long = 1.25, wide = 1.1 }, vent2 = { long = 1.3, wide = 1.1 }, vent3 = { long = 1.3, wide = 1.1 } },
    { jaw = { y = 2.5, long = 1.42, wide = 1.1 }, upper = { y = -1.9 }, lower = { y = 1.9 }, lip1 = { turn = 30, bend = 80 }, lip2 = { turn = 36, bend = 60 }, lip3 = { turn = 28, bend = -80 }, vent1 = { turn = -12, long = 1.4, wide = 1.15 }, vent2 = { long = 1.45, wide = 1.15 }, vent3 = { long = 1.45, wide = 1.15 } },
    { lip1 = { bend = 20 }, lip3 = { bend = -20 } },
  },
  -- Face down in a body: the mouth works, the feelers push it in.
  eat = { every = 0.34,
    { leg = { to = { 16, 3 } }, chest = { y = 4, h = 8 }, jaw = { y = 1, long = 1.35, wide = 1.08, h = 3 }, upper = { y = -1.7, h = 3 }, lower = { y = 1.7, h = 3 }, lip1 = { turn = 24, bend = 20, h = 2 }, lip2 = { turn = 20, bend = 30, h = 2 }, lip3 = { turn = 20, bend = -30, h = 2 }, arm = 8, mid = { turn = -24, h = 8 }, midfore = -10, vent1 = { long = 0.92 }, vent2 = { long = 0.92 }, vent3 = { long = 0.92 }, belly = { long = 0.96 }, tail = { bend = 14 } },
    { leg = { to = { 16, 3 } }, chest = { y = 6, h = 7 }, jaw = { y = 2, long = 0.78, wide = 1.12, h = 2 }, upper = { y = 1.2, h = 2 }, lower = { y = -1.2, h = 2 }, lip1 = { turn = -14, bend = -30, h = 1 }, lip2 = { turn = -18, bend = -40, h = 1 }, lip3 = { turn = -10, bend = 30, h = 1 }, arm = 11, mid = { turn = -32, h = 8 }, midfore = -16, vent1 = { long = 1.06, wide = 1.08 }, vent2 = { long = 1.06, wide = 1.08 }, vent3 = { long = 1.06, wide = 1.08 }, belly = { long = 1.04, wide = 1.03 }, tail = { bend = -10 } },
    { leg = { to = { 16, 3 } }, chest = { y = 1, turn = 5, h = 10 }, jaw = { y = -1, turn = -10, long = 0.95, h = 9 }, upper = { y = 0.4, h = 9 }, lower = { y = -0.4, h = 9 }, lip1 = { bend = -50, h = 8 }, lip2 = { bend = -60, h = 8 }, lip3 = { bend = 40, h = 8 }, arm = 4, mid = -12, belly = { wide = 1.07 }, tail = { bend = 24 } },
  },
}
