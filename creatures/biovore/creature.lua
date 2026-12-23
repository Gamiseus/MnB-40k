-- Lobs spore mines from its back.
return {
  name = "Biovore", plan = "platform", size = 26,
  parts = {
    bore  = { size = 1.4, glow = false },
    gun   = { at = { 0, -9.5 }, long = 0.5, wide = 1.6 },
    mine3 = { pair = true, on = "chest", at = { 6.3, -0.1 }, size = 0.44, art = "sac", box = { 9, 11 }, shape = "blob", order = 52, h = 12 },
    mine2 = { pair = true, on = "chest", at = { 6.3, -3.3 }, size = 0.44, art = "sac", box = { 9, 11 }, shape = "blob", order = 53, h = 12 },
    mine1 = { pair = true, on = "chest", at = { 6.3, -6.5 }, size = 0.44, art = "sac", box = { 9, 11 }, shape = "blob", order = 54, h = 12 },
  },
  roles = { sac = "b9d652", acid = "301d46" },
  body = { health = 180, skill = 30, speed = 66, morale = 40, weight = 1.4, reach = 16 },
  brain = { "shooter", range = 320, flee_at = 0, space = 40 },
  moves = {
    { "launch", id = "spore_mines", kind = "spore_mine", verb = "fire", n = 1, most = 6, use = { range = { 90, 450 }, every = 6 },
      button = { name = "Spore mine", text = "A mine that drifts at whoever is near.", icon = "wh_skills_tyranids_spore_mines_that_drift_at_people", cooldown = 6, aim = "spot" } },
    { "launch", id = "seed_a_lane", kind = "spore_mine", verb = "fire", n = 4, most = 8, use = { range = { 120, 450 }, foes = 3, every = 40 },
      button = { name = "Seed a lane", text = "Four mines at once.", icon = "wh_skills_tyranids_seed_a_lane", cooldown = 40, unlock = 2, aim = "spot" } },
    { "strike", damage = { 20, 40 } },
  },
}
