-- What there is to hear, by name. sounds/README.md lists the names for whoever has a recording.
--
--   file     sounds/<file>.wav or .ogg, or several of them with numbers behind the name
--   game     what is heard when there is no such file: layers of the game's sounds, { name, volume, pitch, delay }.
--            A name without a number stands for its whole set, and a list of names for those alone
--   peak     seconds until our file is loudest, for what has to be loudest at a certain moment
--   volume, pitch (of our file), most = how many play at once (4), cut = seconds until it fades, gap = seconds until the next (0.03)
--   voice    the option for voices sets how loud it is
local C = {}

-- Weapons, by family. ---------------------------------------------------------------------------------------------------
C.las = { file = "weapons/las", most = 7 }
C.lascannon = { file = "weapons/lascannon", volume = 0.8 }
C.bolt = { file = "weapons/bolt", most = 6 }
C.plasma = { file = "weapons/plasma" }
C.melta = { file = "weapons/melta", volume = 0.9, most = 3 }
C.flame = { file = "weapons/flame", game = { { "flamerSound", 0.6, 0.85 } }, most = 3 }
C.shotgun = { file = "weapons/shotgun", game = { { "shotGunSound", 0.6 } }, cut = 1 }
C.shoota = { file = "weapons/shoota", game = { { "gunPop3", 0.8, 0.72 }, { "hmgSnap1", 0.3, 0.6 } }, most = 7, cut = 0.7 }
C.big_shoota = { file = "weapons/big_shoota", game = { { "vickerSound", 0.5, 0.72 }, { "metalHit", 0.12, 0.6 } }, most = 5, cut = 0.7 }
C.stubber = { file = "weapons/stubber", game = { { "mg42Sound", 0.6, 0.85 } }, most = 5, cut = 0.8 }
C.deffgun = { file = "weapons/deffgun", game = { { "fifty", 0.7, 0.62 }, { "hmgSnap2", 0.3, 0.55 } }, cut = 1 }
C.blasta = { file = "weapons/blasta", game = { { "gunPop8", 0.5, 1.45 } }, cut = 0.4 }
C.rokkit = { file = "weapons/rokkit", game = { { "rocketFire", 0.9, 0.85 } }, most = 5, cut = 1.6 }
C.autocannon = { file = "weapons/autocannon", game = { { "flakPanzerFireSound", 0.7, 0.9 } }, cut = 1.2 }
C.cannon = { file = "weapons/cannon", game = { { "tankFire", 0.9, 0.85 } }, most = 3 }
C.howitzer = { file = "weapons/howitzer", game = { { "howitzerFire", 1, 0.9 } }, most = 2 }
C.mortar = { file = "weapons/mortar", game = { { "mortarFireSound", 0.8 } } }
C.zap = { file = "weapons/zap" }
C.bubble = { file = "weapons/bubble" }
C.warp = { file = "weapons/warp", most = 3 }
C.spit = { file = "weapons/spit", most = 6 }
C.acid = { file = "weapons/acid" }
C.crystal = { file = "weapons/crystal" }
C.spine = { file = "weapons/spine" }
C.throw = { file = "weapons/throw", game = { { "lobingSound", 0.4 } } }
C.blade = { file = "weapons/blade", game = { { "cqcMiss", 0.6 } } }
C.crunch = { file = "weapons/crunch", game = { { "cqcHit", 0.7, 0.75 }, { "crack", 0.35, 0.55 } }, most = 5 }
C.clang = { file = "weapons/clang", game = { { "metalHit", 0.7, 0.7 } } }
C.klaw = { file = "weapons/klaw", game = { { "metalSlam", 0.6, 1.1 }, { "crack", 0.4, 0.5 } }, most = 3, cut = 0.8 }
C.ram = { file = "weapons/ram", game = { { "metalSlam", 0.9, 0.8 } }, most = 2, cut = 1.5 }
C.chain = { file = "weapons/chain", volume = 0.4 }
C.power = { file = "weapons/power" }
C.slash = { file = "weapons/slash", most = 6 }
C.whip = { file = "weapons/whip" }

-- Each weapon: its family, and how much louder and higher than the rest of it. A file under the weapon's own name comes first.
C.weapons = {
  lasgun = { "las" }, hot_shot_lasgun = { "las", 1, 0.8 }, long_las = { "las", 1, 0.62 }, laspistol = { "las", 0.7, 1.2 }, lascarbine = { "las", 0.9, 1.12 },
  multi_laser = { "las", 0.8, 0.9 }, lascannon = { "lascannon" },
  bolt_pistol = { "bolt", 0.8, 1.15 }, heavy_bolter = { "bolt", 1, 0.82 }, plasma_gun = { "plasma" }, plasma_cannon = { "plasma", 1, 0.68 }, meltagun = { "melta" },
  flamer = { "flame" }, inferno_cannon = { "flame", 1.4, 0.75 }, burna = { "flame", 0.8, 1.15 }, flamespurt = { "acid", 1, 0.7 },
  shotgun = { "shotgun" }, ripper_gun = { "shotgun", 1.4, 0.7 }, grotzooka = { "shotgun", 1, 1.2 },
  heavy_stubber = { "stubber" }, dakkagun = { "stubber", 0.9, 1.15 }, autocannon = { "autocannon" },
  slugga = { "shoota", 0.8, 1.15 }, shoota = { "shoota" }, snazzgun = { "shoota", 1.1, 0.88 }, scoped_big_shoota = { "big_shoota", 1, 1.15 },
  big_shoota = { "big_shoota" }, deffgun = { "deffgun" }, grot_blasta = { "blasta" },
  rokkit_launcha = { "rokkit", 1, 0.9 }, missile_launcher = { "rokkit", 1, 1.15 },
  mortar = { "mortar" }, grenadier_gauntlet = { "mortar", 0.7, 1.5 }, battle_cannon = { "cannon" }, kannon = { "cannon", 0.9, 1.2 }, earthshaker_cannon = { "howitzer" },
  kustom_mega_slugga = { "zap", 0.9, 1.15 }, kustom_blasta = { "zap" }, zzap_gun = { "zap", 1, 0.7 }, bubblechukka = { "bubble" }, wurrtower = { "warp", 0.7, 0.8 },
  fleshborer = { "spit" }, devourer = { "spit", 0.9, 1.25 }, barblauncher = { "spit", 1, 0.65 }, deathspitter = { "acid" }, toxic_lashes = { "acid", 0.6, 1.3 },
  venom_cannon = { "crystal" }, heavy_venom_cannon = { "crystal", 1.2, 0.72 }, impaler_cannon = { "spine" }, rupture_cannon = { "spine", 1.2, 0.7 },
  bio_plasma = { "plasma", 0.9, 1.3 }, bio_plasmic_cannon = { "plasma", 1, 0.55 }, warp_blast = { "warp" }, psychic_scream = {},
  bayonet = { "blade" }, knife = { "blade", 0.5, 1.2 }, big_knife = { "blade", 1, 0.8 }, pointy_bits = { "blade", 0.4, 1.7 }, urty_syringe = { "blade", 0.7, 1.4 },
  choppa = { "crunch" }, big_choppa = { "crunch", 1.2, 0.8 }, beastchoppa = { "crunch", 1.3, 0.7 }, grabba_stikk = { "clang", 0.8, 1.3 },
  slab_shield = { "clang", 1, 0.8 }, staff = { "clang", 0.5, 0.6 }, hunting_lance = { "crunch", 1, 1.2 }, breacha_ram = { "ram" },
  chainsword = { "chain" }, eviscerator = { "chain", 1.2, 0.8 }, saw = { "chain", 1, 1.25 },
  power_sword = { "power" }, power_axe = { "power", 1.1, 0.8 }, force_staff = { "power", 1, 1.25 }, power_klaw = { "klaw" },
  scything_talons = { "slash" }, talons = { "slash", 0.9, 1.15 }, claws = { "slash", 0.8, 1.3 }, teeth = { "slash", 0.6, 1.5 }, rending_claws = { "slash", 1, 0.85 },
  crushing_claws = { "crunch", 1.2, 0.7 }, boneswords = { "slash", 1, 0.7 }, lash_whip = { "whip" },
  frag_grenade = { "throw" }, stikkbomb = { "throw", 1, 0.85 }, krak_grenade = { "throw" }, melta_charge = { "throw" }, tankbusta_bomb = { "throw", 1, 0.85 },
  gas_grenade = { "throw" }, bomb_squig = { "throw", 1, 1.3 }, stikka = { "throw", 1, 1.2 }, spore_mine = { "spit", 0.8, 0.6 },
}

-- What an explosion of ours adds to the game's bang, by its id. ------------------------------------------------------------
C.boom = { file = "support/boom", most = 3 }
C.lance = { file = "support/lance", most = 1 }
C.blasts = {
  card_basilisk = { "boom", 0.8 }, card_rok = { "boom", 1, 0.8 }, card_crash = { "boom", 0.7, 1.2 }, card_grot = { "boom", 0.6, 1.4 }, card_lance = { "lance" },
  earthshaker_cannon = { "boom", 0.9 }, fuel_tanks = { "boom", 0.7, 1.1 }, card_bio = { "acid", 0.8 }, card_spore_mine = { "acid", 0.8, 0.8 }, spore_mine = { "acid", 0.8, 0.8 },
  mucolid = { "acid", 1, 0.6 }, plasma_gun = { "plasma", 0.4, 1.5 }, plasma_cannon = { "plasma", 0.6, 1.3 }, plasma_overcharge = { "plasma", 0.8, 0.8 },
  kustom_blasta = { "zap", 0.5, 1.3 }, kustom_mega_slugga = { "zap", 0.4, 1.5 }, kustom_gun_explodes = { "zap", 0.8, 0.6 }, venom_cannon = { "crystal", 0.7, 1.2 },
  heavy_venom_cannon = { "crystal", 0.9 }, deathspitter = { "acid", 0.6, 1.2 }, bio_plasma = { "acid", 0.7 }, bio_plasmic_cannon = { "plasma", 0.8, 0.5 },
  melta_charge = { "melta", 0.7, 1.3 }, melta_mine = { "melta", 0.7, 1.2 }, bubblechukka = { "bubble", 0.8 }, weirdboy_head = { "warp", 0.8, 0.7 }, wurrtower = { "warp", 0.5, 1.3 },
}

-- Support cards: the call when one is played, by army, and what is on its way. -----------------------------------------------
C.call_guard = { file = "support/vox", volume = 0.8, most = 1 }
C.call_orks = { file = "support/horn", volume = 0.8, most = 1 }
C.call_tyranids = { file = "support/swarm_call", most = 1 }
C.vox_click = { file = "support/vox_click", most = 1, gap = 0.4 }
C.falling = { file = "support/falling", most = 4 }
C.teleport = { file = "support/teleport", most = 3 }
C.lance_warming = { file = "support/lance_warming", game = { { "howitzerFireFar", 0.6, 0.5 } }, most = 1 }
C.rain = { file = "support/rain", most = 2 }
C.alarm = { file = "support/alarm", most = 1, gap = 5 }
C.flyer_guard = { file = "vehicles/flyer_guard", peak = 3, game = { { "me262FlyBySound", 0.9 } }, most = 2 }
C.flyer_orks = { file = "vehicles/flyer_orks", peak = 3, game = { { "me262FlyBySound", 0.9, 0.72 }, { "mg42Sound", 0.2, 0.4 } }, most = 2 }
C.flyer_tyranids = { file = "creatures/screech", pitch = 0.5, most = 2 }

-- The game's engines, by the start of their globals, and how high each vehicle's runs: by its id, else its army's.
C.loops = "jeepIdle deuceIdle medTankIdle lightTankIdle hvyTankIdle pantherIdle opelIdle"
C.engines = {
  orks = 0.8, armoured_sentinel = 0.7, scout_sentinel = 0.8, leman_russ = 0.85, rogal_dorn = 0.72, basilisk = 0.9, hellhound = 1.1,
  warbiker = 1.35, deffkopta = 1.6, boom_buggy = 1.15, trukk = 0.9, battlewagon = 0.7, kill_rig = 0.6, killa_kan = 0.9, deff_dread = 0.6,
}

-- Orders, the Waaagh!, the Shadow, powers. -------------------------------------------------------------------------------
C.order_move_move_move = { file = "powers/order_move_move_move", game = { { "infantryWhistle1", 0.7 }, { "infantryWhistle1", 0.7, 1.1, 0.35 } }, most = 2, cut = 0.9 }
C.order_take_cover = { file = "powers/order_take_cover", game = { { "infantryWhistle2", 0.7, 0.8 }, { "shovelSave", 0.6 } }, most = 2, cut = 0.9 }
C.order_take_aim = { file = "powers/order_take_aim", game = { { "foley", 1 }, { "boltClose", 0.6, 1, 0.3 } }, most = 2 }
C.order_first_rank = { file = "powers/order_first_rank", game = { { "infantryWhistle1", 0.7, 1.2 }, { "boltCycle", 0.7, 1, 0.3 } }, most = 2, cut = 1.2 }
C.order_fix_bayonets = { file = "powers/order_fix_bayonets", game = { { "whistle", 0.8 }, { "cqcParry", 0.6, 1.2, 0.4 } }, most = 2, cut = 1.4 }
C.order_duty_and_honour = { file = "powers/order_duty_and_honour", game = { { "buffSound", 0.8 } }, most = 2, cut = 3 }
C.waaagh_stage = { file = "powers/drum", most = 1 }
C.shadow = { file = "powers/shadow", most = 1 }
C.synapse = { file = "powers/synapse", most = 2, gap = 0.5 }
C.scream = { file = "powers/scream", most = 2 }
C.rumble = { file = "powers/rumble", game = { { "thump", 0.8, 0.6 }, { "rockDestroyed", 0.3, 0.6 } }, most = 2, cut = 2 }

-- What a skill that does something large sounds like: { cue, volume, pitch }. The others have a pose, a shot or a bang already.
C.skills = {
  psychic_maelstrom = { "warp", 1, 0.55 }, warp_lance = { "warp", 1, 0.85 }, barrier = { "warp", 0.7, 1.4 }, barrier_over_its_brood = { "warp", 0.7, 1.4 },
  dominate = { "scream", 0.7, 0.7 }, terror = { "scream", 1, 0.55 }, psychic_scream = { "scream" }, scream = { "scream", 0.9, 1.15 },
  relay = { "synapse" }, pulse = { "synapse", 1, 0.8 }, will_of_the_hive = { "synapse", 1, 0.7 }, pheromone_trail = { "synapse", 0.8, 1.3 }, call = { "call_tyranids" },
  onslaught = { "call_tyranids", 1, 1.2 }, adrenal_surge = { "call_tyranids", 1, 1.3 }, birth = { "acid", 0.8, 0.6 },
  tunnel = { "rumble" }, long_tunnel = { "rumble" }, dig = { "rumble", 0.6 }, dig_a_way = { "rumble", 0.7 },
  creeping_fire = { "call_guard" }, danger_close = { "call_guard" }, range_card = { "vox_click" }, flak_missile = { "rokkit", 1, 1.2 }, smash_a_wall_or_bunker = { "ram" },
}

-- Voices. ---------------------------------------------------------------------------------------------------------------
-- The Guard's are shouts of the game's in which nobody says a word: one short cry each, by their length and shape.
C.guard_hurt = { file = "voices/guard/hurt", voice = true, most = 3, gap = 0.2,
  game = { { { "alliedHurt6", "alliedHurt7", "alliedHurt8", "alliedHurt9", "alliedHurt10", "alliedHurt20" }, 1 } } }
C.guard_effort = { file = "voices/guard/effort", voice = true, most = 3, gap = 0.2,
  game = { { { "swing3", "swing9", "swing10", "swing12", "swing13", "swing14", "swing15", "swing32", "swing33", "swing35" }, 0.9 } } }
C.guard_burning = { file = "voices/guard/burning", voice = true, most = 2, gap = 0.5, game = { { { "crewScream3", "crewScream4", "crewScream7" }, 0.8 } } }
C.guard_answer = { file = "voices/guard/answer", voice = true, most = 1, gap = 1.5 }
C.ork_shout = { file = "voices/orks/shout", voice = true, volume = 0.8, most = 3, gap = 0.35 }
C.ork_grunt = { file = "voices/orks/grunt", voice = true, volume = 0.8, most = 2, gap = 0.6 }
C.ork_hurt = { file = "voices/orks/hurt", voice = true, volume = 0.8, most = 3, gap = 0.3 }
C.ork_bellow = { file = "voices/orks/bellow", voice = true, most = 1 }
C.ork_waaagh = { file = "voices/orks/waaagh", voice = true, most = 2 }

-- Which of the game's sets each army has something for. Whatever isn't here is silent in our battles.
C.occasions = {
  hurt = "alliedHurt axisHurt frenchHurt germHurt", melee = "swing axisSwing frenchSwing sargeHth", burning = "alliedBurning burning",
  shout = "contact germ frenchContact firing germFiring frenchFiring kill frenchKill taunt letsGo hthKill rally germBack panic",
  answer = "rog rdy groupRdy frenchRog frenchRdy", talk = "idle germIdle frenchIdle reloading germReload frenchReloading jam germJam frenchJam",
}
C.speaks = {
  guard = { hurt = "guard_hurt", melee = "guard_effort", burning = "guard_burning", answer = "guard_answer" },
  orks = { hurt = "ork_hurt", melee = "ork_shout", burning = "ork_hurt", shout = "ork_shout", answer = "ork_grunt", talk = "ork_grunt" },
  tyranids = { answer = "synapse" },
}
-- Somebody can be heard in these too, though the game doesn't keep them with its voices.
C.speech = "crewScream crewHit cough radioCall radioSound commandSound germnRadioChatter germanAirCalled germanEW volksReinf feldSummon soldierPromotion " ..
  "frenchPromo playerPromo sargeDeployed ironCrossSave goodJob badNews badStuff partisantsProc ambush assaultIntro combinedForceAlarm germanAlarm landMattressCall " ..
  "mattressCall hawkEye intelOps interrogationSound gnarly actioned santaSound jonnySound"

-- The game's small noises, of which 200 people make hundreds in a few seconds: only so many of each at once in our battles.
C.small = { most = 4, sets = "foley crack thump ricochet shellBigSound shellBig shell_grass_ shell_concrete_ shell_metal_ shell_wood_ shell_water_ " ..
  "shellPistol_grass shellPistol_concrete shellPistol_metal shellPistol_wood shotShell_grass_ shotShell_concrete_ shotShell_metal_ shotShell_wood_" }

-- Buttons and pages, by the look they are in, and what a battle comes to. ------------------------------------------------
C.click_guard = { file = "interface/click_guard", game = { { "keyPressed", 1 } }, most = 2 }
C.click_orks = { file = "interface/click_orks", game = { { "metalHit3", 0.7 } }, most = 2, cut = 0.5 }
C.click_tyranids = { file = "interface/click_tyranids", game = { { "crack1", 0.5 } }, most = 2 }
C.click_plain = { file = "interface/click_plain", game = { { "button7", 1 } }, most = 2 }
C.page_plain = { file = "interface/page_plain", game = { { "paperSound", 1 } }, most = 1 }
C.page_guard = { file = "interface/page_guard", game = { { "paperSound", 1 } }, most = 1 }
C.page_orks = { file = "interface/page_orks", game = { { "crateOpenSound", 0.7, 0.7 } }, most = 1, cut = 0.8 }
C.page_tyranids = { file = "interface/page_tyranids", game = { { "splat", 0.35, 0.7 } }, most = 1, cut = 0.7 }
for army, pack in pairs(MnB40k.armies) do
  for _, what in ipairs({ "wave", "win", "loss" }) do C[what .. "_" .. army] = not pack.guest and { file = "interface/" .. what .. "_" .. army, most = 1 } end
end

-- What the creatures' framework plays, by the size of the creature: files in sounds/creatures.
C.creatures = {
  small = { idle = { "chitter", 0.5, 1.1 }, alert = { "chitter", 0.8, 1.3 }, hurt = { "screech", 0.4, 1.4 }, death = { "death", 0.6, 1.3 }, strike = { "hiss", 0.4, 1.3 } },
  middle = { idle = { "hiss", 0.5, 0.9 }, alert = { "screech", 0.7, 0.9 }, hurt = { "screech", 0.5, 1 }, death = { "death", 0.8, 0.95 }, strike = { "hiss", 0.6, 0.9 } },
  large = { idle = { "hiss", 0.7, 0.5 }, alert = { "roar", 1, 1 }, hurt = { "screech", 0.6, 0.55 }, death = { "roar", 1, 0.75 }, strike = { "hiss", 0.8, 0.6 }, roar = { "roar", 1, 0.9 } },
}

return C
