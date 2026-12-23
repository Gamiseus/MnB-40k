-- The characters of the stories: numbers and skills. Generated: don't edit it by hand.
return {
  marrec = {
    id = "marrec", nr = 1, army = "guard", name = "Captain Ysolde Marrec", cost = 42, hp = 220, cbt = 46, speed = 88,
    morale = 95, armour = 1, weapon = "bolt_pistol", also = { "power_sword" },
    skill = {
      id = "all_sections", name = "All Sections",
      text = "Once per battle she can give one Order to your whole army at the same time.",
    },
  },
  holt = {
    id = "holt", nr = 2, army = "guard", name = "Commissar Dravic Holt", cost = 40, hp = 260, cbt = 46, speed = 90,
    morale = 100, armour = 1, weapon = "bolt_pistol", also = { "chainsword" },
    skill = {
      id = "behind_me", name = "Behind Me",
      text = "For ten seconds every enemy close by shoots at him, and he only takes half damage.",
    },
  },
  pell = {
    id = "pell", nr = 3, army = "guard", name = "Vox-Corporal Pell", cost = 28, hp = 190, cbt = 30, speed = 84,
    morale = 55, armour = 1, weapon = "lasgun",
    skill = {
      id = "jam", name = "Jam",
      text = "For ten seconds the enemy can't use support cards or give orders, and synapse stops working.",
    },
  },
  quill = {
    id = "quill", nr = 4, army = "guard", name = "Quill", cost = 30, hp = 140, cbt = 62, speed = 98, morale = 60,
    armour = 0, weapon = "long_las",
    skill = {
      id = "spare_parts", name = "Spare Parts",
      text = "He sneaks up to an enemy vehicle or heavy weapon and takes a piece out of it, so that it can't fire for 20 seconds.",
    },
  },
  toll = {
    id = "toll", nr = 5, army = "guard", name = "Sister Aune Toll", cost = 32, hp = 230, cbt = 34, speed = 92,
    morale = 100, armour = 1, weapon = "bolt_pistol",
    skill = {
      id = "not_yet", name = "Not Yet",
      text = "For ten seconds, a hit that would kill someone near her only wounds him badly.",
    },
  },
  okoro = {
    id = "okoro", nr = 6, army = "guard", name = "Sergeant Bram Okoro", cost = 34, hp = 240, cbt = 44, speed = 88,
    morale = 85, armour = 1, weapon = "shotgun", also = { "chainsword" },
    skill = {
      id = "everyone_in", name = "Everyone In",
      text = "His section throws a grenade through every window of a building and then storms it.",
    },
  },
  gutzag = {
    id = "gutzag", nr = 7, army = "orks", name = "Gutzag Ironjaw", cost = 48, hp = 380, cbt = 28, speed = 88,
    morale = 95, armour = 2, weapon = "big_choppa", also = { "slugga" }, leads = 35,
    skill = {
      id = "big_bite", name = "Big Bite",
      text = "He bites whoever is in front of him, which does a lot of damage and heals him.",
    },
  },
  skabnik = {
    id = "skabnik", nr = 8, army = "orks", name = "Skabnik", cost = 32, hp = 250, cbt = 30, speed = 82, morale = 70,
    armour = 1, weapon = "kustom_mega_slugga",
    skill = {
      id = "try_dis", name = "Try Dis",
      text = "He switches on a gadget that he hasn't tested yet. It can be a force field, a teleporter or a bomb, and he doesn't know which.",
    },
  },
  snikk = {
    id = "snikk", nr = 9, army = "orks", name = "Dok Snikk", cost = 30, hp = 260, cbt = 24, speed = 88, morale = 75,
    armour = 1, weapon = "urty_syringe",
    skill = {
      id = "spare_arm", name = "Spare Arm",
      text = "He brings a dead Ork back at full health with some parts from another one. That makes one of his numbers better and another one worse.",
    },
  },
  fingers = {
    id = "fingers", nr = 10, army = "orks", name = "Fingers", cost = 10, hp = 90, cbt = 38, speed = 108, morale = 40,
    armour = 0, weapon = "grot_blasta",
    skill = { id = "good_idea", name = "Good Idea", text = "For 15 seconds, one mob does exactly what you tell it to." },
  },
  caller = {
    id = "caller", nr = 11, army = "tyranids", name = "The Caller", cost = 44, hp = 320, cbt = 0, speed = 112,
    morale = 100, armour = 1, weapon = "rending_claws",
    skill = {
      id = "copied_voice", name = "Copied Voice",
      text = "You pick a spot, and the nearest enemy group goes there because it hears someone calling for help.",
    },
  },
  shepherd = {
    id = "shepherd", nr = 12, army = "tyranids", name = "The Shepherd", cost = 46, hp = 340, cbt = 38, speed = 90,
    morale = 100, armour = 2, weapon = "deathspitter", also = { "boneswords" },
    skill = { id = "gather", name = "Gather", text = "Every brood within 800 pixels comes back to it at a run." },
  },
}
