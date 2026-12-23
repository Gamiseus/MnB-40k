-- Goes under the ground and comes up behind the enemy.
return {
  name = "Ravener", plan = "coil", size = 44.6,
  body = { health = 165, skill = 0, speed = 110, morale = 50, r = 14, reach = 16 },
  brain = { "hunter", flank = 0.8, space = 24 },
  moves = {
    { "strike", damage = { 25, 45 }, hit = 90, vehicle = 20 },
    -- Under within a second, up to 500 pixels below, and four seconds of cracking ground before it comes up.
    { "burrow", use = { range = { 180, 900 }, every = 25 },
      button = { name = "Tunnel", text = "Goes under and comes up within 500 pixels. The ground cracks for four seconds first.", icon = "wh_skills_tyranids_tunnel", cooldown = 25, aim = "spot" } },
    { "tunnel", far = 500, trace = true },
    { "surface", warn = 4, damage = { 30, 60 }, vehicle = 40, through_floor = false },
    -- Drag Down: the front blades close round a man, and it goes under the ground with him.
    { "seize", id = "drag_down", use = { every = 20 },
      button = { name = "Drag down", text = "Pulls a soldier under the ground.", icon = "wh_skills_tyranids_drag_down", cooldown = 20, aim = "foe" } },
    { "drag", to = "down" },
  },
}
