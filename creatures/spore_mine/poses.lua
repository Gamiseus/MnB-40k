-- It pulses while it drifts, and swells before it bursts.
return {
  idle = { like = "idle",
    { lash1 = { wave = { 40, 1, 0 } } },
    { chest = { wide = 1.06, long = 1.06 }, eye = { size = 1.1 }, lash1 = { wave = { 40, 1, 0.25 } } },
    { chest = { wide = 1.1, long = 1.1 }, eye = { size = 1.2 }, lash1 = { wave = { 40, 1, 0.5 } } },
    { chest = { wide = 1.04, long = 1.04 }, lash1 = { wave = { 40, 1, 0.75 } } },
  },
  walk = { like = "idle", step = 5 },
  burst = { warn = 1, act = 2, hit = 2, times = { 0.3, 0.1 },
    { chest = { wide = 1.3, long = 1.3 }, spike = { long = 1.2 }, spike1 = { long = 1.2 }, spike2 = { long = 1.2 }, eye = { size = 1.6 } },
    { chest = { wide = 1.6, long = 1.6 }, spike = { long = 1.5 }, spike1 = { long = 1.5 }, spike2 = { long = 1.5 }, cap = { size = 1.3 }, eye = { size = 2.2 } },
  },
}
