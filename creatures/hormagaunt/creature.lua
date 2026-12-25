-- Runs, leaps the last few steps and cuts.
return {
  name = "Hormagaunt", plan = "runner", size = 40,
  body = { health = 55, skill = 0, speed = 125 },
  -- What a swarm that has learned to fly grows: walls, wire and water don't stop it.
  forms = { winged = {
    name = "Winged Hormagaunt", body = { flies = "low", height = 16 },
    parts = { wing = { pair = true, on = "chest", at = { 3.5, -2 }, turn = 90, size = 1.15, order = 16, h = 8 } },
    -- The wings beat under whatever else it does; only where the whole body gives way do they hang or fold.
    poses = {
      fly = { like = "fly",
        { wing = { turn = 44, long = 0.74, wide = 0.95, h = 24 } },
        { wing = { turn = 20, long = 1.12, wide = 1.05, h = 14 } },
        { wing = { turn = -8, long = 0.92, h = 4 } },
        { wing = { turn = 24, long = 0.8, wide = 0.9, h = 10 } },
      },
      hover = { like = "hover",
        { wing = { turn = 36, long = 0.8, h = 26 } },
        { wing = { turn = 8, long = 1.12, wide = 1.1, h = 14 } },
        { wing = { turn = -22, long = 0.9, wide = 1.05, h = 3 } },
        { wing = { turn = 14, long = 0.8, wide = 0.9, h = 10 } },
      },
      -- Off the ground with wings and legs, down on its prey with the wings thrown back.
      leap = { like = "leap",
        { wing = { turn = 48, long = 0.75, h = 26 } },
        { wing = { turn = -24, long = 1.05, h = 6 } },
        { wing = { turn = 20, long = 1.15, wide = 1.05, h = 16 } },
        { wing = { turn = 56, long = 0.95, h = 24 } },
        { wing = { turn = 30, long = 0.85, h = 16 } },
      },
      cower = { like = "cower", { wing = { turn = -60, long = 0.64, wide = 0.85, order = 47, h = 6 } }, { wing = { turn = -54, long = 0.66, wide = 0.85, order = 47, h = 7 } } },
      hurt = { like = "hurt", { wingL = { turn = 40, long = 0.7, h = 20 }, wingR = { turn = -16, h = 4 } } },
      stun = { like = "stun", { wingL = { turn = 40, long = 0.75, h = 18 }, wingR = { turn = -14, h = 6 } }, { wingL = { turn = -14, h = 6 }, wingR = { turn = 40, long = 0.75, h = 18 } } },
      held = { like = "held", { wingL = { turn = 46, long = 0.8, h = 22 }, wingR = { turn = -20, long = 0.9, h = 6 } }, { wingL = { turn = -20, long = 0.9, h = 6 }, wingR = { turn = 46, long = 0.8, h = 22 } } },
      sleep = { like = "sleep", { wing = { turn = -54, long = 0.6, wide = 0.8, order = 47, h = 5 } } },
      dead = { like = "dead",
        { wingL = { turn = 46, long = 0.7, h = 20 }, wingR = { turn = -10, long = 0.9, h = 12 } },
        { wingL = { turn = 40, long = 0.9, h = 8 }, wingR = { turn = 24, long = 0.8, h = 8 } },
        { wingL = { turn = 22, long = 1.05, h = 1 }, wingR = { turn = -34, long = 0.8, wide = 0.8, h = 1 } },
      },
    },
  } },
}
