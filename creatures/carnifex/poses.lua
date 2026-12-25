-- The Carnifex's own: pincers of two halves each (claw and thumb), which open before a blow and shut on it.
return {
  stab = { like = "stab",
    { clawL = 26, thumbL = -16 },
    { clawL = { turn = -8, long = 1.1 }, thumbL = { turn = 28, long = 1.1 } },
    { clawL = -6, thumbL = 14 },
  },
  roar = { like = "roar", {}, { claw = 26, thumb = -22 }, { claw = 32, thumb = -28 }, { claw = 8, thumb = -8 } },
  gore = { like = "gore",
    { claw = -10, thumb = 14 },
    { claw = 24, thumb = -18 },
    { claw = { turn = -6 }, thumb = 20, spine1 = 10, spine2 = 12, spine3 = 10, spine4 = 12 },
    {},
  },
}
