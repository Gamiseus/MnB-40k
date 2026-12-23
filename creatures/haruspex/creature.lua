-- Swallows people whole and heals by it.
return {
  name = "Haruspex", plan = "brute", size = 55.1,
  parts = {
    claw       = { turn = 2, wide = 1.25, size = 1.25, art = "pincer", box = { 9, 15.8 }, shape = "blade" },
    head       = false,
    mandible   = false,
    belly      = { on = "chest", at = { 0, -4.5 }, order = 5, h = 8, core = true },
    thumb      = { on = "midfore", at = "end", turn = -24, wide = 1.1, size = 1.25, flip = true, art = "pincer", box = { 9, 15.8 }, shape = "blade", order = 18, h = 12 },
    petal1     = { on = "chest", at = { 0, 10 }, turn = 180, art = "petal", box = { 14.5, 15 }, shape = "claw", order = 42, h = 12 },
    petal2     = { pair = true, on = "chest", at = { 0, 10 }, turn = 60, art = "petal", box = { 14.5, 15 }, shape = "claw", order = 43, h = 12 },
    jaw        = { on = "chest", at = { 0, 10.5 }, size = 1.4, art = "gullet", box = { 12, 11 }, shape = "blob", order = 45, h = 12 },
    lower      = { on = "jaw", at = { 0, 3.5 }, turn = 180, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 47, h = 12 },
    upper      = { on = "jaw", at = { 0, -2.5 }, art = "fangs", box = { 9.5, 4 }, shape = "jaw", order = 48, h = 12 },
    tongue     = { on = "jaw", at = { 0, 0.5 }, turn = -45, long = 1.15, wide = 1.5, size = 0.72, bend = 135, slices = 12, art = "tendril", box = { 3, 23.5 }, shape = "link", order = 49, h = 12 },
    tonguehand = { on = "tongue", at = "end", size = 0.6, art = "hand", box = { 11.5, 14 }, shape = "hand", order = 50, h = 12 },
  },
  roles = { cord = "9f291f" },
  body = { health = 750, skill = 0, speed = 70, morale = 100, weight = 5, reach = 24 },
  brain = { "brute", aggression = 1 },
  weapons = {
    { id = "scythe", with = "armL", blow = { verb = "slash", damage = { 50, 80 }, vehicle = 80, victims = 2, arc = 110 } },
    { id = "pincer", with = "midL", blow = { verb = "stab", damage = { 60, 100 }, vehicle = 160 } },
    { id = "scythe2", with = "armR", blow = { verb = "slash2", damage = { 50, 80 }, vehicle = 80, victims = 2, arc = 110 } },
    { id = "pincer2", with = "midR", blow = { verb = "stab2", damage = { 60, 100 }, vehicle = 160 } },
  },
  moves = {
    { "strike", hit = 90 },
    -- A soldier goes in whole, wounded or not, as soon as it holds him.
    { "swallow", most = 150, digest = 10, feeds = 100 },
    -- The hand at the end of its tongue takes somebody up to 200 pixels away and brings him to the mouth.
    { "tongue", far = 200, with = "tonguehand", use = { range = { 60, 200 }, every = 12 } },
    { "seize", use = { every = 10 } },
    { "bite", damage = { 70, 120 }, drain = 0.6, reach = 14, use = { every = 8 } },
    { "feed", time = 8, feeds = 100 },
  },
}
