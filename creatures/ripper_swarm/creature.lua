-- Three small mouths that eat the dead.
return {
  name = "Ripper swarm", plan = "swarm", size = 13.9,
  bodies = { kind = "self", count = 3, radius = 10 },
  body = { health = 60, skill = 0, speed = 92, morale = 10 },
  -- Nobody gives it orders: it follows its node, and goes up to 500 pixels away from it for a foe.
  brain = { "swarm", obey = "no", pack = 0.5 },
  moves = {
    { "strike", damage = { 8, 16 }, warn = 0.16 },
    -- A body in three seconds, where the others need eight.
    { "feed", time = 3, feeds = 20, use = { every = 1, health = { 0, 1 } } },
  },
}
