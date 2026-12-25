-- The Neurolictor can't be seen while it stands still, so standing still is lying low, with a foe about too. It strikes out
-- of that. Meanwhile it feeds on fear: the feelers spread out and close again.
return {
  idle = { like = "cower",
    { feeler1 = 14, feeler2 = 26 },
    { feeler1 = { turn = 22, long = 1.15 }, feeler2 = { turn = 44, long = 1.2 }, brain = { size = 1.05 } },
  },
}
