-- The twenty-four companions: whom they like, what makes them angry, what they can do for you, and what each of them wants.
-- A companion is a person of the crew with companion = id, like = 0 to 100 (what he thinks of you), and f.quests[id] =
-- { step, day } once he has asked. Their texts are in the design's data; the steps of what they want are here.
local W = MnB40k

return function(F, C)
  local TEXTS = W.data("freeplay").companions
  local ASKS, ASKS_AFTER = 45, 25                       -- what he has to think of you, and days on board, before he asks
  local LEAVES_AFTER = 90                               -- days that some wait before they go and do it alone
  local STAYS = 75                                      -- from here on he stays through anything
  local FLEET = { bunks = 30, leads = 15, points = 90 } -- what a companion's own ship adds

  -- unit: what he is in a battle. likes, hates: other companions ("all": everybody). angry: the deed he can't stand, loves:
  -- one he thinks well of. does: how good he is at a job, 1 to 3. slow: takes long to like anyone. leaves: won't wait for ever.
  -- wants: what he asks. steps: { text, at = place, pay =, goods =, fight =, days = }. ends: { text, effect }, you pick one, or
  -- `luck` picks. gets: what you have from then on, in words. Whether he has it: F.reward(f, id, which end).
  local K = {
    ottoline_reave = {
      unit = "heavy_bolter", likes = "bosun", hates = "pask", angry = "ran", loves = "bold", does = { scout = 1, engineer = 1 }, leaves = true,
      wants = "My old ship is still flying, with the officer who got rid of me on its bridge. I want it back.",
      steps = {
        { "Ask at Halfway where the ship was last seen.", at = "halfway" }, { "Pay a clerk at Pilgrim Anchorage for its orders.", at = "pilgrim_anchorage", pay = 250 },
        { "Board it.", at = "tollivers_knot", fight = { faction = "navy", points = 190, type = "boarding_action", why = "Ottoline's old ship is lying at Tolliver's Knot with half its crew on land.", think = -15 } },
      },
      ends = { { "Put the officer in a lifeboat.", { honour = 5 } }, { "Hand him to the people he cheated.", { money = 300, honour = -6 } } }, gets = "She commands her own ship next to yours, with room for 30 more people.",
    },
    pask = {
      unit = "conscript", likes = "the_archivist", hates = "ottoline_reave", angry = "broke_promise", loves = "kept_promise", slow = true, does = { quartermaster = 2 },
      wants = "I once forged an order, and a regiment went to the wrong world. I'm looking for whoever is left of it.",
      steps = { { "Look for the regiment in the book at Halfway.", at = "halfway" }, { "Ask the patients at Mercy Annexe.", at = "mercy_annexe" }, { "The last of them live on Whitewake. Go there with him.", at = "whitewake" } },
      ends = { { "Let him tell them the truth.", { honour = 6, mood = { "Pask told the truth for once", 5, 20 } } }, { "Tell them the order came from somebody else.", { deed = "lied", honour = -5, money = 200 }, nothing = true } },
      gets = "His forged papers get you into any port.",
    },
    bosun = {
      unit = "ogryn", likes = "all", hates = "dr_ilse_venn", angry = "left_behind", loves = "brought_home", does = { engineer = 1 },
      wants = "Ship went down. Everybody still on it. Bosun wants to bring them home.",
      steps = { { "Find out at Vesper where the ship went down.", at = "vesper_ix" }, { "Hire a diving bell on Whitewake.", at = "whitewake", pay = 300 }, { "Go down with him.", at = "whitewake", days = 3 } },
      ends = { { "Tell him they have been asleep for a long time.", { mood = { "The bell from Bosun's ship", 6, 40 } } }, { "Bring up as many as you can and bury them.", { days = 4, honour = 6, deed = "buried" } } },
      gets = "He carries the ship's bell, and nobody who fights near him loses heart.",
    },
    dr_ilse_venn = {
      unit = "field_medic", likes = "corvin_tace", hates = "bosun", angry = "sold_prisoners", loves = "gave_away", does = { medic = 3 },
      wants = "I know how to make wounds close in half the time. I need a ward, and somebody who doesn't ask questions.",
      steps = { { "Bring ten units of medicine to Mercy Annexe.", at = "mercy_annexe", goods = { medicine = 10 } }, { "Find her an Ork who holds still. The Embassy has some.", at = "ork_embassy", pay = 200 }, { "Give her ten days in the ward.", at = "mercy_annexe", days = 10 } },
      ends = { { "Give what she found to every hospital.", { ports = 6, honour = 8 } }, { "Keep it for your crew.", { money = 400 } } }, gets = "Your wounded recover twice as fast.",
    },
    corvin_tace = {
      unit = "cadian", likes = "dr_ilse_venn", hates = "brother_amiel", angry = "left_dead", loves = "buried", does = { scout = 2 },
      wants = "I promised to bury this coffin on a world that the swarm has eaten since. It has to go somewhere.",
      steps = { { "Ask the Abbess at Saint Orlan's Rest for a grave.", at = "saint_orlans_rest", pay = 100 }, { "She wants to know who is in it. The monks on the Candle keep the lists.", at = "the_candle" }, { "Go to Lament with him first, because she came from there.", at = "lament" } },
      ends = { { "Bury it among the soldiers on Saint Orlan's Rest.", { think = { saint_orlans_rest = 15 } } }, { "Bury it on Lament, where nobody will visit.", { mood = { "The grave on Lament", 4, 30 }, fame = 5 } } },
      gets = "He looks after your dead, and each death weighs half as much on your crew.",
    },
    brother_amiel = {
      unit = "ministorum_priest", likes = "little_tam", hates = "corvin_tace", angry = "xenos", loves = "fought_xenos", does = { medic = 1 },
      wants = "I burned a village because I was told it was infected. I want to know if that was true.",
      steps = { { "Find the man who told him so. He is in prison on Bridle.", at = "bridle", pay = 150 }, { "Have the ashes looked at on Thornmere.", at = "thornmere" }, { "Go back to the village with him. It's on Harrow's Tithe.", at = "harrows_tithe" } },
      luck = 0.5, ends = { { "They weren't infected. He puts the flamer away.", { honour = 4 } }, { "They were. He has never been so sure of anything.", { mood = { "Amiel was right", 3, 20 } } } },
      gets = "He becomes the best medic you can get, or fights without fear.",
    },
    little_tam = {
      unit = "conscript", likes = "bosun", hates = nil, angry = "child", loves = "bold", does = { scout = 1 },
      wants = "My sister is in debt to a mine. I've saved a bit. I'd need somebody they take seriously.",
      steps = { { "Ask on Calder's Thirst what she owes.", at = "calders_thirst" }, { "Pay it, or most of it.", at = "calders_thirst", pay = 500 }, { "The foreman has sold her on to Bridle. Fetch her.", at = "bridle", days = 1 } },
      ends = { { "Take her on board.", { join = { { "ratling_spotter", 1, rank = 4, name = "Tam's sister Elsa", squeeze = true } } } }, { "Take her on board, and make the mine pay the money back.", { money = 500, think = { calders_thirst = -20 }, join = { { "ratling_spotter", 1, rank = 4, name = "Tam's sister Elsa", squeeze = true } } } } },
      gets = "His sister joins you as well, and she's the better shot of the two.",
    },
    mags_underhull = {
      unit = "combat_engineer", likes = "slate", hates = nil, angry = "landed", loves = "repaired", does = { engineer = 3 },
      wants = "They're breaking up the ship I was born on. I want one part of it for ours.",
      steps = { { "Ask at Pilgrim Anchorage who bought the wreck.", at = "pilgrim_anchorage" }, { "The scrapyard is on Anvil Secundus, on the ground. She has to land.", at = "anvil_secundus" }, { "Buy the part.", at = "anvil_secundus", pay = 350 } },
      ends = { { "Build it in as an engine.", { room = "second_engine" } }, { "Build it in as somewhere to sleep.", { room = "bunk_room" } } }, gets = "The part becomes one more room, which takes up no place on your ship.",
    },
    slate = {
      unit = "combat_engineer", likes = "mags_underhull", hates = "fennimore_quist", angry = "explosives", loves = "dug_out", does = { engineer = 2, scout = 1 },
      wants = "I'm the only one who got out of that mine. I still hear knocking when I sleep.",
      steps = { { "The mine is on Bridle. Ask the warden to let you in.", at = "bridle" }, { "Bring eight units of metal to hold up the roof.", at = "bridle", goods = { metal = 8 } }, { "Dig. It takes a week.", at = "bridle", days = 7 } },
      luck = 0.5, ends = { { "Somebody is alive. Four of them.", { join = { { "combat_engineer", 3, rank = 2, squeeze = true } }, fame = 15, honour = 5 } }, { "It was water in a pipe. He laughs, and then he doesn't.", { mood = { "Slate can sleep again", 5, 30 } } } },
      gets = "He sleeps at last, and he's a better engineer when he's awake.",
    },
    fennimore_quist = {
      unit = "platoon_commander", likes = "ysaura_dane", hates = "slate", angry = "haggled", loves = "gave_away", does = { quartermaster = 2 },
      wants = "I lost my house at cards. The game was rigged, and the man who did it is a governor today.",
      steps = { { "Find the dealer. He runs a table at Tolliver's Knot.", at = "tollivers_knot" }, { "Pay the dealer for the marked cards.", at = "tollivers_knot", pay = 400 }, { "Put them on Governor Ulm's table.", at = "harrows_tithe" } },
      ends = { { "Say it in front of everybody.", { think = { governor_ulm = -50, governor_orlov = 20 }, honour = 5, fame = 15 } }, { "Say it quietly, and ask for something as well.", { think = { governor_ulm = -15 }, money = 600, honour = -8 } } },
      gets = "He gets his house back, and pays a fifth of your crew's wages.",
    },
    ysaura_dane = {
      unit = "officer_of_the_fleet", likes = nil, hates = "fennimore_quist", angry = "careful", loves = "bold", does = { pilot = 3 },
      wants = "There's one way through the minefields that nobody has flown and lived. I want to try it.",
      steps = { { "Get the old charts from Granny Wyck in the Teeth.", at = "the_teeth" }, { "Buy her a ship you can afford to lose.", at = "slip", pay = 1200 }, { "Wait for her at Pilgrim Anchorage.", at = "pilgrim_anchorage", days = 2 } },
      luck = 0.8, ends = { { "She made it. She says it was boring.", { fame = 25, flags = { way_out = true } } }, { "She had to turn back, with the ship in pieces.", { person = "wounded", flags = { way_out = true }, days = 3 } } },
      gets = "You have your own way out of the three systems.",
    },
    kettle = {
      unit = "ratling", likes = "snikrag", hates = "hollis_marr", angry = "wasted", loves = "good_food", does = { cook = 3 },
      wants = "There's one dish I want to cook once in my life. Three of the ingredients are illegal and one bites.",
      steps = { { "Buy four units of squig eggs, wherever they have them.", goods = { squig_eggs = 4 } }, { "Buy two units of stimms. It's a spice, he says.", goods = { stimms = 2 } }, { "Catch the one that bites, on Thornmere.", at = "thornmere", wound = 1 } },
      ends = { { "Cook it for the crew.", { flags = { dish = "month" } } }, { "Cook it for the crew, and sell what's left at the Grey Market.", { money = 350, flags = { dish = "month" } } } }, gets = "Everybody who eats it has full morale for a month.",
    },
    hollis_marr = {
      unit = "commissar", likes = "wick", hates = "kettle", angry = "let_off", loves = "punished", does = { quartermaster = 1 },
      wants = "I was ordered to shoot a company of my own side. I shot the general. I'd like to know what became of the company.",
      steps = { { "Look for them in the lists of the dead on Saint Orlan's Rest. They aren't there.", at = "saint_orlans_rest" }, { "Ask in Calder's harbour on Whitewake.", at = "whitewake" }, { "They hold a trench on Thornmere that nobody relieved.", at = "thornmere", fight = { faction = "swarm_or_pirates", points = 200, type = "relief", why = "The company that Hollis Marr didn't shoot is cut off on Thornmere." } } },
      ends = { { "Let them thank him.", { join = { { "kasrkin", 5, rank = 3, squeeze = true } }, mood = { "The company Marr didn't shoot", 5, 30 } } }, { "Send them home, and take only those who won't go.", { join = { { "kasrkin", 3, rank = 4, squeeze = true } }, honour = 6 } } }, gets = "The best of the company join your crew.",
    },
    wick = {
      unit = "psyker", likes = "hollis_marr", hates = nil, angry = "reported_psyker", loves = "hid_psyker", does = { scout = 3 }, leaves = true,
      wants = "I dream about places before we get there. It's getting louder. I need somebody who can teach me.",
      steps = { { "Ask the monks on the Candle, and keep their silence for three days.", at = "the_candle", days = 3 }, { "Bring them a relic for their trouble.", at = "the_candle", goods = { relics = 1 } }, { "The teacher is old and lives on Watchpost Iona.", at = "watchpost_iona" } },
      ends = { { "Let him learn to listen.", { mod = { { "ambush", 0.4 } } } }, { "Have him learn to shut it out as well.", { mod = { { "ambush", 0.6 } }, mood = { "Wick sleeps, and so does everybody else", 5, 40 } } } },
      gets = "He warns you of ambushes.",
    },
    sergeant_anya_brill = {
      unit = "sergeant", likes = "little_tam", hates = "garrick_stile", angry = "lied_to_recruits", loves = "brought_home", does = { trainer = 3 },
      wants = "One of the names on my list isn't dead. He's fighting for somebody else. I want to ask him why he left.",
      steps = { { "Somebody saw him at the Ork Embassy.", at = "ork_embassy" }, { "He works for pirates near Slip now. Beat them, and leave him standing.", at = "slip", fight = { faction = "pirates", points = 150, type = "decapitation", why = "One of Brill's dead soldiers leads these people." } }, { "Give the two of them a day to talk.", days = 1 } },
      ends = { { "Ask him to come back.", { join = { { "sergeant", 1, rank = 3, name = "Corporal Dunmore", squeeze = true } } } }, { "Let him go, and let her cross him off the list.", { honour = 5, mood = { "Brill has put her list away", 6, 40 } } } }, gets = "The soldier may come back with her.",
    },
    garrick_stile = {
      unit = "cadian", likes = nil, hates = "sergeant_anya_brill", angry = "gave_away", loves = "traded", does = { quartermaster = 3 },
      wants = "I want to sell to every side of one war in the same month. Nobody has ever done it.",
      steps = { { "Sell eight units of weapons to Vesper.", at = "vesper_ix", goods = { weapons = 8 }, money = 800 }, { "Sell eight to Harrow's Tithe.", at = "harrows_tithe", goods = { weapons = 8 }, money = 800 }, { "And eight to the Orks.", at = "ork_embassy", goods = { weapons = 8 }, money = 900 } },
      ends = { { "Shake his hand.", { deed = "xenos", honour = -8 } }, { "Tell every side who sold them the guns, and call it a sale.", { ports = -3, fame = 25 } } }, gets = "You buy weapons at half price.",
    },
    seven = {
      unit = "combat_servitor", likes = nil, hates = nil, angry = "hush", loves = "sang", does = { engineer = 2 },
      wants = "It hums the same tune every night. Somebody must know it.",
      steps = { { "Hum it to the old people on Little Harrow.", at = "little_harrow" }, { "They know a woman who sang it, in the Lower Habs on Vesper.", at = "vesper_ix" }, { "Bring her on board for a few days.", days = 3 } },
      ends = { { "Ask her to tell it who it was.", { mood = { "Seven has said a word", 8, 40 } } }, { "Ask her to sing, and nothing else.", { mood = { "The lullaby", 5, 60 } } } }, gets = "Seven talks, and it can repair almost anything.",
    },
    magda_rusk = {
      unit = "rough_rider", likes = nil, hates = nil, angry = "left_animal", loves = "saved_animal", does = { scout = 2 },
      wants = "They took my horse. Somebody rides it in an arena, in front of people who eat while they watch.",
      steps = { { "Find out at the arena on Tolliver's Knot who owns it.", at = "tollivers_knot" }, { "Win a fight there, or they won't talk to you.", at = "tollivers_knot", arena = true }, { "Buy it, or ride out of the gate on it.", at = "tollivers_knot", pay = 350 } },
      ends = { { "Give her a week alone with it.", { person = "better" } }, { "Let the crowd see the two of them once.", { fame = 20, money = 200 } } }, gets = "With her horse she's worth ten soldiers.",
    },
    the_archivist = {
      unit = "astropath", likes = "pask", hates = nil, angry = "burned_papers", loves = "believed", does = { scout = 2, quartermaster = 1 },
      wants = "I used to tell people what was coming. They blamed me when it came. I'd like not to be blamed, once.",
      steps = { { "Read his notes about the last month with him.", days = 1 }, { "Go to Bridle, where they locked him up for a fire he had warned them of.", at = "bridle" }, { "He tells you of something bad, and it happens. Pay for it, and say nothing.", pay = 300 } },
      ends = { { "Tell him it wasn't his fault.", { mod = { { "warned", 1 } } } }, { "Ask him to tell you everything from now on.", { mod = { { "warned", 1 } }, mood = { "The Archivist's notes", -3, 20 } } } }, gets = "He starts to warn you in time.",
    },
    snikrag = {
      unit = "nob", likes = "nibs", hates = nil, angry = "talked", loves = "bold", does = {},
      wants = "I'z got a list. One of everyfing. Den a big one.",
      steps = { { "Fight soldiers, Orks, pirates and the swarm, one of each, with him along.", list = { "guard", "orks", "pirates", "tyranids" } }, { "Buy him somewhere to stand on Anvil Secundus, close to the Titans.", at = "anvil_secundus", pay = 200 }, { "The Titan.", at = "anvil_secundus", fight = { faction = "hollin", points = 260, type = "clash_of_armour", why = "Snikrag has walked up to a Titan and hit it. Its guards have noticed.", think = -10 } } },
      ends = { { "Cross it off.", { fame = 40, person = "better" } }, { "Tell him there's a bigger one somewhere.", { person = "better", mood = { "Snikrag has a longer list", 5, 30 } } } }, gets = "He's bigger and stronger with every one that he crosses off.",
    },
    nibs = {
      unit = "gretchin", likes = nil, hates = "snikrag", angry = "paid_late", loves = "traded", does = { quartermaster = 3 },
      wants = "Nibs is savin' for a ship. Wiv Boyz on it. Big ones. Dat say yes.",
      steps = { { "Put 400 Thrones to what he has.", pay = 400 }, { "Find the ship at Slip.", at = "slip", pay = 500 }, { "Find Boyz at the Embassy who take orders from a Grot.", at = "ork_embassy", days = 1 } },
      ends = { { "Break a bottle on it.", { money = 200 } }, { "Ask for a tenth of what he makes.", { money = 900, like = { nibs = -10 } } } }, gets = "He's one of the richest people in the sub-sector, and lends you money without interest.",
    },
    dakka_dave = {
      unit = "shoota_boy", likes = "all", hates = nil, angry = "called_ork", loves = "punished", does = { trainer = 2 },
      wants = "Private Dave, sir. I got separated from the regiment, sir. Must be worried sick about me, sir.",
      steps = { { "Ask at Pilgrim Anchorage for the regiment.", at = "pilgrim_anchorage" }, { "It exists, and it's on Gant's Furnace.", at = "gants_furnace" }, { "Get him a uniform that fits.", at = "gants_furnace", goods = { cloth = 4 } } },
      ends = { { "Salute when they give him his rank.", { think = { vesper = 8 } } }, { "Ask the regiment for a few of its people as well.", { join = { { "cadian", 4, rank = 2 } } } } }, gets = "He can recruit Guardsmen for you.",
    },
    aurelie_voss = {
      unit = "cadian", likes = nil, hates = "wick", angry = "lied", loves = "told_truth", does = { scout = 2 },
      wants = "I'm expected to hand in one last report, in person. I'd rather you were there when I do.",
      steps = { { "Go with her to the Inquisitor's office on Vesper.", at = "vesper_ix" }, { "Fetch the file about you from Block Omega.", at = "bridle", pay = 200 }, { "Read it with her, and correct what's wrong.", days = 1 } },
      ends = { { "Have her hand it in as it is now.", { think = { inquisition = 25 } } }, { "Have her lose it.", { think = { inquisition = -5 }, unmod = "file", mood = { "Aurelie has burned her last report", 4, 20 } } } }, gets = "She stops reporting what could get you arrested.",
    },
    old_joss = {
      unit = "conscript", likes = nil, hates = "aurelie_voss", angry = "short_war", loves = "made_peace", does = { talker = 3 },
      wants = "I've seen every war here begin. I'd like to see one that doesn't.",
      steps = { { "Hear from the referee at Tolliver's Knot who is about to start one.", at = "tollivers_knot" }, { "Speak to the governor on Harrow's Tithe.", at = "harrows_tithe" }, { "Speak to the governor on Vesper.", at = "vesper_ix" } },
      ends = { { "Have them sign it on Mercy Annexe.", { run = "joss_peace" } }, { "Have them shake hands on it and keep it quiet.", { run = "joss_peace", think = { the_referee = 15 } } } }, gets = "Both sides trust you afterwards.",
    },
  }
  F.COMPANIONS = K
  for _, id in ipairs(C.sorted(K)) do K[id].id, K[id].name = id, TEXTS[id].name end

  -- Who is where. -------------------------------------------------------------------------------------------------------
  function F.start_companions(f) f.posts = f.posts or {} end
  --- Whether a companion has ended what he wanted, and got it. which: only that end.
  function F.reward(f, id, which)
    local q = f.quests[id]
    if not q or not q.done or K[id].ends[q.done].nothing or not F.who(f, id) then return false end
    return not which or q.done == which
  end
  --- Those you haven't met or lost, and who would sit in a bar.
  function F.unmet(f)
    local out = {}
    for _, id in ipairs(C.sorted(K)) do if not F.who(f, id) and not f.flags["had_" .. id] and not f.flags["lost_" .. id] then out[#out + 1] = id end end
    return out
  end
  function F.companion_price(id)
    local n = 40
    for _, k in pairs(K[id].does) do n = n + 30 * k end
    return n
  end
  --- He joins for good.
  function F.companion_joins(f, id)
    local p = F.join(f, K[id].unit, 1, { rank = 3, name = K[id].name, companion = id })[1]
    if not p then return nil end
    p.like, p.since = K[id].slow and 12 or 30, f.turn
    if id == "aurelie_voss" then F.think(f, "inquisition", -5) end
    F.say(f, "{name} is with you.", { name = p.name })
    return p
  end
  function F.companions(f) return F.crew(f, function(p) return p.companion ~= nil and p.state ~= "taken" end) end

  -- What they think. ----------------------------------------------------------------------------------------------------
  function F.companion_likes(f, id, n)
    local p = F.who(f, id)
    if not p or not p.like then return end
    if n > 0 and K[id].slow then n = n * 0.5 end
    p.like = C.clamp(p.like + n, p.like >= STAYS and STAYS or -20, 100)
    if p.like >= STAYS and not p.loyal then
      p.loyal = true
      F.say(f, "{name} would follow you anywhere now.", { name = p.name })
    end
  end
  --- You have done something that some of them judge you by.
  function F.deed(f, deed)
    for _, p in ipairs(F.companions(f)) do
      local k = K[p.companion]
      if k.angry == deed then
        F.companion_likes(f, p.companion, -14)
        F.say(f, "{name} won't forget that.", { name = p.name }, true)
      elseif k.loves == deed then F.companion_likes(f, p.companion, 5) end
    end
    if deed == "reported_psyker" and F.who(f, "wick") then
      F.say(f, "Wick has packed his things and gone.")
      F.part(f, F.who(f, "wick"))
    end
  end
  --- What somebody can say to one of them that he can't stand.
  local BLUNT = { seven = { "Tell it to stop humming.", "hush" }, dakka_dave = { "Tell him that he's an Ork.", "called_ork" }, little_tam = { "Tell him to go to bed.", "child" }, old_joss = { "Tell him that this war will be over soon.", "short_war" } }
  function F.blunt(id) return BLUNT[id] and BLUNT[id][1] end
  function F.tell(f, id)
    if not BLUNT[id] then return false end
    F.deed(f, BLUNT[id][2])
    return true
  end
  --- How many pairs on board can't stand each other.
  function F.quarrels(f)
    local n = 0
    if f.flags.peace_on_board and f.flags.peace_on_board > f.turn then return 0 end
    for _, p in ipairs(F.companions(f)) do
      local hates = K[p.companion].hates
      if hates and F.who(f, hates) and not F.has_room(f, "second_kitchen") then n = n + 1 end
    end
    return n
  end

  -- Jobs for the whole group. -------------------------------------------------------------------------------------------
  F.POSTS = {
    medic = "Fewer of your people die, and the wounded recover sooner.", scout = "You see others from further away, and are ambushed less.",
    engineer = "Repairs the ship while it flies.", quartermaster = "You buy cheaper and sell for more.", cook = "Better food, better morale.",
    pilot = "The ship is faster.", trainer = "Your people gain experience every day.", talker = "People are easier to talk to.",
  }
  local HANDS = { medic = { field_medic = 1, painboy = 1 }, engineer = { combat_engineer = 1, enginseer = 2, mek = 2 }, scout = { ratling = 1, kommando = 1 }, trainer = { commissar = 1 } }
  --- How good somebody is at a job, 0 to 4.
  function F.good_at(f, p, job)
    if p.state ~= "fit" or p.at or p.away then return 0 end
    if not p.companion then return p.learned == job and 2 or HANDS[job] and HANDS[job][p.unit] or 0 end
    local n = p.learned == job and 2 or K[p.companion].does[job] or 0
    if job == "medic" and p.companion == "brother_amiel" and F.reward(f, p.companion, 1) then n = 4 end
    if job == "engineer" and (p.companion == "seven" and F.reward(f, "seven") or p.companion == "slate" and F.reward(f, "slate")) then n = p.companion == "seven" and 4 or 3 end
    return n
  end
  --- Gives somebody a job. Without anybody the best does it.
  function F.post(f, job, id) f.posts[job] = id end
  function F.posted(f, job)
    local own = f.posts[job] and C.person(f, f.posts[job])
    if own then return own, F.good_at(f, own, job) end
    local best, high = nil, 0
    for _, p in ipairs(F.crew(f)) do
      local n = F.good_at(f, p, job)
      if n > high then best, high = p, n end
    end
    return best, high
  end
  function F.job_skill(f, job)
    local _, n = F.posted(f, job)
    if job == "quartermaster" and F.has_mod(f, "no_accounts") then n = 0 end
    if job == "medic" and F.has_mod(f, "no_medic") then n = 0 end
    return n + (job == "medic" and F.skill(f, "medicine") * 0.3 or 0)
  end

  -- Somebody goes off with a few people. --------------------------------------------------------------------------------
  F.ERRANDS = {
    contract = { "Takes a job of his own.", days = 10 }, scout = { "Finds out who is about to attack whom, and where the swarm goes next.", days = 6 },
    talk = { "Tells people about you.", days = 8 }, raid = { "Hunts pirates with a group of his own.", days = 14 },
  }
  function F.send(f, id, what, ids)
    local p, rule = F.who(f, id), F.ERRANDS[what]
    if not p or not rule or p.state ~= "fit" or p.at then return false end
    local group, points = {}, 0
    for _, k in ipairs(ids or {}) do
      local q = C.person(f, k)
      if q and q.state == "fit" and not q.at and not q.you and not q.companion then
        q.at, group[#group + 1], points = "away", q.id, points + C.unit(q.unit).cost
      end
    end
    p.at = "away"
    f.away = f.away or {}
    f.away[#f.away + 1] = { id = p.id, what = what, back = f.turn + rule.days, group = group, points = points + 40 }
    return true
  end
  local function come_back(f, a)
    local p = C.person(f, a.id)
    if not p then return end
    local group = {}
    for _, id in ipairs(a.group) do local q = C.person(f, id) if q then q.at, group[#group + 1] = nil, q end end
    p.at = nil
    local risk = a.what == "raid" and 0.3 or a.what == "contract" and 0.2 or 0.06
    if F.chance(f, "errands", risk * 100 / (60 + a.points)) then
      if F.chance(f, "errands", 0.4) and not p.loyal then
        p.state, p.held, p.gone = "taken", F.prison(f), f.turn + 60
        F.say(f, "{name} hasn't come back. He's a prisoner on {place}.", { name = p.name, place = F.place_name(f, p.held) })
      else
        F.wound(f, p)
        F.say(f, "{name} is back, and it went wrong.", { name = p.name })
      end
      if group[1] and F.chance(f, "errands", 0.5) then F.dies(f, group[1], "didn't come back with " .. p.name) end
      return
    end
    local n = a.points / 40
    if a.what == "contract" then F.pay(f, 90 + 45 * n, p.name .. "'s job")
    elseif a.what == "raid" then F.pay(f, 60 + 55 * n, "Pirates") F.fame(f, 6) for _, q in ipairs(group) do C.learn(f, q, 2) end
    elseif a.what == "talk" then F.fame(f, 10 + 4 * n)
    else f.flags.knows_swarm = f.turn + 40 F.reveal(f) end
    F.say(f, "{name} is back, and it went well.", { name = p.name })
  end

  -- What they want. -----------------------------------------------------------------------------------------------------
  -- Your own past asks for something in the same way: F.GOALS in you.lua, by the background's id.
  local function rule(id) return K[id] or F.GOALS[id] end
  local function holder(f, id) return K[id] and F.who(f, id) or not K[id] and F.you(f) or nil end
  --- What a companion wants now: { text, can, why } for a page, or nil. After the last step `ends` has the choices.
  function F.quest(f, id)
    local q, k = f.quests[id], rule(id)
    if not q or q.done or not holder(f, id) then return nil end
    local step = k.steps[q.step]
    if not step then return { wants = k.wants, ends = k.luck and {} or { k.ends[1][1], k.ends[2][1] }, luck = k.luck ~= nil, can = true } end
    local why
    if step.at and (not f.here or f.here.place ~= step.at) then why = "You have to be on " .. F.place_name(f, step.at) .. "."
    elseif step.pay and f.money < step.pay then why = ("It costs %d Thrones."):format(step.pay)
    elseif step.list then
      for _, army in ipairs(step.list) do if not f.flags["list_" .. army] then why = "There's more on the list." end end
    elseif step.count and (f.count[step.count] or 0) < step.n then why = ("%d of %d so far."):format(f.count[step.count] or 0, step.n)
    elseif step.after and f.turn < step.after then why = "It isn't time yet."
    elseif step.arena and not f.flags.arena_won then why = "You haven't won in the arena there yet." end
    for _, g in ipairs(C.sorted(step.goods or {})) do if (f.ship.cargo[g] or 0) < step.goods[g] then why = why or ("You need %d units of %s."):format(step.goods[g], F.GOODS[g].name:lower()) end end
    return { wants = k.wants, text = step[1], can = why == nil, why = why }
  end
  local function advance(f, id)
    local q = f.quests[id]
    q.step = q.step + 1
    F.companion_likes(f, id, 6)
    F.gain(f, 30)
    F.active(f)
    local k = rule(id)
    if not k.steps[q.step] and k.luck then F.quest_end(f, id, F.chance(f, "quests", k.luck) and 1 or 2) end
  end
  --- Does the step that is next. false and why not.
  function F.quest_step(f, id)
    local now = F.quest(f, id)
    if not now or not now.text then return false end
    if not now.can then return false, now.why end
    local step = rule(id).steps[f.quests[id].step]
    if step.fight then
      F.meet_battle(f, step.fight, { place = step.at, quest = id })
      return true
    end
    if step.pay then F.pay(f, -step.pay, rule(id).name) end
    if step.goods then for _, g in ipairs(C.sorted(step.goods)) do F.load(f, g, -step.goods[g]) end end
    if step.money then F.pay(f, step.money, rule(id).name) end
    if step.wound then F.hurt(f, step.wound) end
    if step.days then f.busy = F.World.now(f.world) + step.days end
    advance(f, id)
    return true
  end
  function F.quest_fight(f, id, won) if won then advance(f, id) end end
  --- Ends it one way or the other.
  function F.quest_end(f, id, which)
    local q, k = f.quests[id], rule(id)
    if not q or q.done or k.steps[q.step] or not k.ends[which] then return false end
    local e, p = k.ends[which], holder(f, id)
    q.done = which
    F.effect(f, e[2], { person = p.id, why = p.name })
    if f.flags.dish == "month" then f.flags.dish = f.turn + 30 end
    F.companion_likes(f, id, e.nothing and -10 or 40)
    if e.nothing or not K[id] then if e.say then F.say(f, e.say) end return true end
    F.say(f, "{name} has what he wanted. {gets}", { name = p.name, gets = k.luck and e[1] or k.gets })
    if id == "ottoline_reave" then f.fleet = (f.fleet or 0) + 1 end
    if id == "wick" then f.flags.dreams = nil end
    if id == "magda_rusk" then p.worth = 10 end
    if id == "brother_amiel" and which == 2 then p.brave = true end
    return true
  end
  F.RUN.joss_peace = function(f)
    F.map.peace(f.world, "vesper", "calder", 400)
    F.map.like(f.world, "vesper", "calder", 45)
    F.think(f, "vesper", 30)
    F.think(f, "calder", 30)
    F.deed(f, "made_peace")
  end

  -- Ships that fly beside yours. ----------------------------------------------------------------------------------------
  function F.fleet_bunks(f) return (f.fleet or 0) * FLEET.bunks end
  function F.fleet_leads(f) return (f.fleet or 0) * FLEET.leads end
  function F.fleet_points(f) return (f.fleet or 0) * FLEET.points end

  function F.companions_day(f)
    for i = #(f.away or {}), 1, -1 do
      if f.away[i].back <= f.turn then come_back(f, table.remove(f.away, i)) end
    end
    for _, p in ipairs(F.companions(f)) do
      local id, k = p.companion, K[p.companion]
      if f.turn % 7 == p.id % 7 then
        F.companion_likes(f, id, (f.unpaid == 0 and f.starved == 0 and f.morale > 40) and 2.5 or -2)
        for _, other in ipairs(F.companions(f)) do
          if k.likes == other.companion or k.likes == "all" and other ~= p and k.hates ~= other.companion then F.companion_likes(f, id, 0.5) break end
        end
      end
      if not f.quests[id] and p.like >= ASKS - (k.slow and 15 or 0) and f.turn - p.since >= ASKS_AFTER then
        f.quests[id] = { step = 1, day = f.turn }
        F.say(f, "{name} would like to talk to you about something.", { name = p.name })
      end
      local q = f.quests[id]
      if q and not q.done and f.turn - q.day > LEAVES_AFTER then
        if id == "wick" then
          if not f.flags.dreams then
            f.flags.dreams = true
            F.say(f, "You've started to have Wick's dreams as well.")
            F.mood(f, "Bad dreams", -4, 400)
          end
        elseif k.leaves and q.step == 1 and not p.loyal then
          F.say(f, "{name} has left to do it alone.", { name = p.name })
          F.part(f, p)
        end
      end
      if p.like and p.like < 0 and not p.loyal and f.here and C.person(f, p.id) then
        F.say(f, "{name} has had enough of you and has gone ashore.", { name = p.name })
        F.part(f, p)
      end
      -- She reports on you until she likes you.
      if id == "aurelie_voss" and p.like < 60 and (f.turn - p.since) % 30 == 29 and not F.reward(f, id) then F.think(f, "inquisition", -4) end
      if id == "seven" and f.turn % 9 == 0 then F.mood(f, "Seven is humming", 1, 9) end
    end
    if f.turn % 40 == 0 and F.pilot_bored(f) then F.deed(f, "careful") end
    -- Brill finds out who sold the guns.
    if F.reward(f, "garrick_stile") and F.who(f, "sergeant_anya_brill") and not f.flags.brill_knows and F.chance(f, "quests", 0.05) then
      f.flags.brill_knows = true
      F.start_event(f, "brill_finds_out", {}, true)
    end
  end
  function F.pilot_bored(f) return f.turn - (f.fought or 0) > 40 end
end
