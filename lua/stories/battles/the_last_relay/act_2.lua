-- The second act of the Guard's story. ../the_last_relay.lua puts the acts together. HOW.md says what a table can hold.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local K = W.file("lua/stories/battles/the_last_relay/kit.lua")
local g = love and love.graphics
local sin, max, min, floor = math.sin, math.max, math.min, math.floor
local paint, box = K.paint, K.box

-- Grain Road. One column of three walks the dyke, and the other two are only heard. ---------------------------------------------------
local grain_road = {
  told = {
    brief = { "marrec", "The swarm has started on Harrow's Tithe, because the harvest is in. The trucks have left with the grain, so nine thousand people are walking to the station along the dykes. They're in three columns. We can be with one of them." },
    win = { "marrec", "Three thousand, on the train. There's a Hospitaller with them who had counted every one before I'd found a pencil. She says that she's staying. As for the other two columns, I'm still listening." },
    loss = { "marrec", "We had one column to look after, and we lost it. Sister Aune got out with the lamps and the list. She has crossed out the names herself, and she won't let anybody help." },
  },
  own = true,
  strength = { 1, 0.85 },
  tune = { cut = 0.5 },
  deal = { axis = { { 0.25, from = { "north", 0.36, 0.46 } }, { 0.2, from = { "south", 0.5, 0.6 } }, { 0.2, at = 1.8, from = { "north", 0.62, 0.74 } }, { 0.35, call = "cut" } } },
  people = {
    column = { unit = "toll", instead = "field_medic", with = { { "conscript", 14 } }, at = { 0.03, 0.5 }, group = "The third column", ally = true, hold = true },
  },
  tasks = {
    { "escort", id = "column", who = { "column" }, need = 8, place = "far", leaves = true, all = true, alone = true, name = "Tithe Station", them = "The third column",
      text = "Get the column along the dyke to Tithe Station. The people walk by themselves, and stop when none of your soldiers are near.",
      wins = "The third column has reached Tithe Station.", loses = "Too few of the column are left." },
    { "work", id = "roof", spots = { { 0.4, 0.16, name = "People on a roof" } }, seconds = 9, text = "There are people on the roof of a pump house, with water all round it. Somebody has to go and fetch them." },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "Three columns, and we can walk with one. Pell, keep the other two on the vox for as long as they answer." },
      { "toll", "Three thousand and four. I counted twice. Please don't make me count again." },
    } },
    { on = { "minute", 1 }, say = { "Foreman Adley, first column", "First column here. We're past the second lock. The children want to know if there will be soup.", "over the vox" } },
    { on = { "done", "roof" }, say = { { "toll", "Eight more. Three thousand and twelve." }, { "quill", "One of them has brought a goat. I haven't added it to anything." } } },
    { on = { "minute", 2.5 }, when = { flag = "warned" }, say = { "Widow Sarn, second column", "You told us to keep away from the culverts. There was something in every one of them. We're going round.", "over the vox" } },
    { on = { "minute", 2.5 }, when = { no_flag = "warned" }, say = { "Widow Sarn, second column", "There's something in the culverts. The water is moving, and there's no wind. Which way are we supposed to go?", "over the vox" } },
    { id = "cut", on = function(m)
      for _, s in ipairs(m.people(m.task("column"))) do if m.share_of("allied", s.x) >= m.tune.cut then return true end end
    end, run = function(m)
      m.call("axis", "cut", m.flank("allied", "south", m.tune.cut + 0.14, m.tune.cut + 0.24))
      local x, y = m.along("allied", m.tune.cut + 0.16), QM.Camera.height() * 0.5
      m.own.culvert = { x = x, y = y }
      K.come(m, { x = x, y = y - 60 }, { { "warrior_melee", 1 }, { "hormagaunt", 6 } })
    end, say = {
      { "pell", "Captain, there's something under the dyke. It's in the culvert in front of us!" },
      { "toll", "Everybody sits down. Nobody runs. I said nobody, and that includes the gentleman with the goat." },
    } },
    { on = { "after", "cut", 45 }, say = { { "Foreman Adley, first column", "First column. We can hear you shooting. We're going to try and", "over the vox" }, { "pell", "He stopped in the middle of the word. That can be the battery, Captain. It can be." } } },
    { on = { "got", "column", 8 }, say = { "toll", "Eight. Ten. Keep walking, please, the train is just there." } },
  },
  setup = function(m) K.unarmed("column") end,
  worked = function(m, t, i)
    if t.id ~= "roof" then return end
    for _, id in ipairs(K.civilians(m, "roof", 3, t.spots[i], "People from the roof")) do table.insert(m.task("column").who, id) end
  end,
  draw = function(m)
    local p, c = m.task("roof").spots[1], m.own.culvert
    paint(0.16, 0.26, 0.27)
    g.ellipse("fill", p.x, p.y, 105, 72)
    box(p.x, p.y, 110, 74, 0.42, 0.25, 0.18)
    for i = -2, 2 do g.setColor(0.32, 0.19, 0.14) g.line(p.x + i * 22, p.y - 37, p.x + i * 22, p.y + 37) end
    if not p.done then m.crowd(p.x, p.y, 5) end
    if c then K.hole(c.x, c.y, 62) end
  end,
}

-- Pit Chapel. Two holes in the floor, and then a third, in the middle of the people. ------------------------------------------------------
local pit_chapel = {
  told = {
    brief = { "marrec", "Everybody in Gravediggers' Town has locked himself in the chapel, all fifteen hundred of them. Something is digging towards the crypts. They can hear it under the floor. There are three ways it can come up. Close at least two, and keep them alive until it's light." },
    win = { "marrec", "It's light, and they're singing up there. The gravediggers say that nobody has ever thanked them before either. The tunnels go as far as the landing field, so each one we've closed is one we won't meet again." },
    loss = { "marrec", "They got into the crypts. There were two hundred years of dead down there, and it has eaten all of them. All the tunnels are open, and they lead to where the pilgrim ships take off." },
  },
  own = true,
  strength = { 0.7, 1 },
  tune = { close = 12, every = 40, brood = 5, need = 2, third = 2.6 },
  deal = { allied = { { 1, from = "second" } }, axis = { { 0.4 }, { 0.3, at = 2, from = { "north", 0.95, 1 } }, { 0.3, at = 4.5, from = { "south", 0.95, 1 } } } },
  people = {
    town = { unit = "conscript", n = 14, at = { 0.5, 0.5 }, name = "The sexton", group = "People of Gravediggers' Town", ally = true, hold = true },
  },
  tasks = {
    { "survive", id = "town", who = { "town" }, least = 5, text = "Keep the people in the chapel alive.", loses = "Hardly anybody in the chapel is still alive." },
    { "work", id = "close", spots = { { 0.41, 0.24, name = "An opening in the floor" }, { 0.61, 0.76, name = "An opening in the floor" } }, need = false, seconds = 12,
      text = "Close at least two of the three openings in the floor. Somebody has to stay at each for a while, with no enemy near. More of them come up until then." },
    { "survive", id = "dawn", minutes = 8, least = 0, text = "Last until dawn." },
  },
  moments = {
    { on = "start", say = {
      { "The sexton", "There are two holes. I've put a tombstone on each. They push them off again." },
      { "marrec", "And the third one?" },
      { "The sexton", "They're still digging that one, ma'am. You can hear it if you stop talking." },
    } },
    { id = "third", on = function(m) return W.now() >= m.minutes(m.tune.third) end, run = function(m)
      local x, y = S.spot(m, { 0.5, 0.56 }, 50)
      table.insert(m.task("close").spots, { x = x, y = y, name = "The third opening" })
      m.own.holes[3] = { x = x, y = y, next = W.now() + 3 }
      QM.Sounds.play("crateDestroyed", 0.8)
    end, say = {
      { "The sexton", "It's stopped digging." },
      { "holt", "Everybody away from the altar. Away from it, now!" },
    } },
    { on = { "got", "close", 1 }, say = { "quill", "One closed. There was somebody's grandfather in the way. I apologised to him." } },
    { on = { "got", "close", 3 }, say = { "The sexton", "That's all three. My family has dug holes here for nine generations, and nobody has ever asked us to fill one in." } },
    { on = { "left", "dawn", 45 }, say = { "marrec", "There's light in the window. Hold on for a little longer." } },
  },
  setup = function(m)
    K.unarmed("town")
    m.own.holes = {}
    for i, p in ipairs(m.task("close").spots) do m.own.holes[i] = { x = p.x, y = p.y, next = W.now() + 15 + i * 12 } end
    m.count("closed", 0)
  end,
  worked = function(m, t, i)
    if t.id ~= "close" then return end
    m.own.holes[i].closed = true
    m.count("closed", t.got)
  end,
  tick = function(m)
    for i, h in ipairs(m.own.holes) do
      if not h.closed and W.now() >= h.next then
        h.next, h.n = W.now() + m.tune.every, (h.n or 0) + 1
        K.come(m, { x = h.x + 70, y = h.y }, h.n % 2 == 1 and { { "warrior_melee", 1 }, { "hormagaunt", m.tune.brood } } or { { "termagant", m.tune.brood } })
        if h.n == 1 and i < 3 then m.say("Something is coming out of the floor") end
      end
    end
  end,
  done = function(m, t)
    if t.id ~= "dawn" then return end
    if m.task("close").got >= m.tune.need then return m.over("allied", { "It is light, and the people in the chapel are alive.", "" }) end
    m.over("axis", { "", "It is light, but the openings are still there, and they have reached the crypts." })
  end,
  draw = function(m) for _, h in ipairs(m.own.holes) do K.hole(h.x, h.y, 52, h.closed) end end,
}

-- Dry Dock. Two clamps that only open together, and somebody who comes the other way through the ship. ----------------------------------------
local dry_dock = {
  told = {
    brief = { "marrec", "There's a troop ship in dry dock with a hole in its side. The Orks got in through the hole, and the crew got out through everything else. It flies, but two clamps are holding it, and they only open together. I need half of you at each until the engines are warm." },
    win = { "marrec", "The Saint's Right Hand is ours. She has a hole in her side that we've closed with doors from the officers' mess. The officers have written to me about it." },
    loss = { "marrec", "They've taken the ship to pieces and carried it out through the hole. I'm told the hole is still there. Nobody has a door that big." },
  },
  own = true,
  strength = { 0.8, 1.2 },
  deal = {
    allied = { { 0.5, from = { "flank_north", 0.42, 0.5 } }, { 0.5, from = { "flank_south", 0.42, 0.5 } } },
    axis = { { 0.3 }, { 0.25, at = 1.6, from = { "north", 0.94, 1 } }, { 0.25, at = 3.2, from = { "south", 0.94, 1 } }, { 0.2, at = 4.8 } },
  },
  zones = { { id = "one", name = "Clamp One", at = { 0.5, 0.24, r = 230 }, owner = "allied", take = 10 }, { id = "two", name = "Clamp Two", at = { 0.5, 0.76, r = 230 }, owner = "allied", take = 10 } },
  people = {
    looters = { unit = "mek", side = "axis", origin = "bad_moons", with = { { "slugga_boy", 6 } }, at = { 0.24, 0.5 }, name = "Mek Grubnatz", group = "Orks from the hold", scale = true, wait = true },
  },
  tasks = {
    { "hold", id = "clamps", zones = { "one", "two" }, minutes = 5.5, text = "Hold both clamps while the engines warm up. The time only counts while you have both of them, and no enemy stands there.", wins = "The clamps are open, and the ship is free." },
    { "hold", id = "stripped", side = "axis", zones = { "one", "two" }, minutes = 1, text = { false, "If the Orks have both clamps for long, there will be no ship left." }, wins = { "", "The Orks have taken the ship to pieces." } },
    { "survive", id = "tide", side = "axis", minutes = 13, least = 0, text = { false, "The rest of the hulk's Orks are on their way." }, wins = { "", "The rest of the hulk's Orks are here, and the ship is still in its clamps." } },
  },
  moments = {
    { on = "start", say = {
      { "quill", "I've had a look at the engines. They'll go. They just need to be asked nicely for five minutes." },
      { "marrec", "Half of you at each clamp. If one of them shuts again, we start talking to the engines from where we were." },
    } },
    { id = "inside", on = function(m) return m.task("clamps").got >= m.task("clamps").seconds * 0.45 end, enter = "looters", say = {
      { "pell", "There's somebody on the ship's own vox. He's singing." },
      { "Mek Grubnatz", "OI! DIS IS MY BOAT! I FOUND IT! I WUZ ASLEEP IN IT!", "over the ship's loudhailers" },
      { "marrec", "They're behind us. Of course they are. There's a hole in it." },
    } },
    { on = { "zone", "one", "axis" }, say = { "quill", "Clamp One has shut again. The engines are sulking." } },
    { on = { "zone", "two", "axis" }, say = { "quill", "Clamp Two is shut. It's no good with only one of them." } },
    { on = { "left", "clamps", 40 }, say = { "quill", "That's them warm. Hear that? No, that's something else. That, though. That's them." } },
  },
  draw = function(m)
    for i, id in ipairs({ "one", "two" }) do
      local z = m.zone(id)
      local open, y = z.owner == "allied" and not z.contested, z.y + (i == 1 and -30 or 30)
      box(z.x, y, 190, 60, 0.32, 0.33, 0.34)
      for k = -1, 1, 2 do box(z.x + k * (open and 74 or 50), y + (i == 1 and 52 or -52), 34, 62, 0.62, 0.5, 0.16) end
      paint(open and 0.4 or 1, open and 1 or 0.2, 0.2)
      g.circle("fill", z.x, y, 8)
    end
  end,
}

-- Tithe Causeway. Both have three to bring through, and the player says when each of his leaves. -----------------------------------------------
local function send_carrier(m)
  local own = m.own
  if own.sent >= #own.cars then return false end
  own.sent, own.last = own.sent + 1, W.now()
  m.say("Carrier " .. own.sent .. " is on its way")
end
local tithe_causeway = {
  told = {
    brief = { "marrec", "The docks have eleven big guns, and all of them point the other way. The workshops on Gant's Furnace can make us barricades, and mounts for two that turn round. There's one road to the pads. The Orks want the steel for themselves, and they have their own trucks on it." },
    win = { "marrec", "Barricades for the Long Deck, and two heavy guns that point inwards. The man who built the docks would be hurt. He's dead, so I haven't asked him." },
    loss = { "marrec", "The Orks have our steel. You'll see it again soon, on the front of something. On the Long Deck we'll have to hide behind each other." },
  },
  change = {
    carriers_allied = { alone = "always", text = "Get three of your five carriers to the far end of the road. You decide when each one leaves. Then it drives by itself, and doesn't wait for anybody.", wins = "Your steel has got through first.", loses = "Too few of your carriers are left." },
    carriers_axis = { text = { false, "The Orks have five trucks on the same road. Stop them before three are through." }, wins = { "", "The Orks have got the steel through first." }, loses = { "The Orks have too few trucks left to carry the steel.", "" } },
  },
  deal = { axis = { { 0.4 }, { 0.3, from = { "north", 0.45, 0.55 } }, { 0.3, at = 2.5, from = { "south", 0.6, 0.7 } } } },
  people = {
    wrong_way = { unit = "looted_wagon", side = "axis", at = { 0.95, 0.5 }, name = "Da Wrong Way", wait = true },
  },
  moments = {
    { on = "start", say = {
      { "A workshop foreman", "Five carriers, all loaded. My drivers go when you tell them, and then they keep their foot down. They don't like stopping near Orks." },
      { "marrec", "Clear a piece of road first, and then send one. Don't send all five into the same hole." },
    } },
    { on = function(m) return m.task("carriers_allied").got >= 1 or W.now() >= m.minutes(4) end, enter = "wrong_way", say = {
      { "quill", "There's something big coming the other way, on our side of the road." },
      { "holt", "They've welded a tank to it. That's our steel already, I think." },
    } },
    { on = { "got", "carriers_allied", 2 }, say = { "A workshop foreman", "Two through! One more and I'm buying." } },
    { on = { "got", "carriers_axis", 2 }, say = { "marrec", "That's two of theirs at the pads. The next one mustn't get there." } },
  },
  setup = function(m)
    m.own.cars, m.own.sent, m.own.last = { unpack(m.task("carriers_allied").who) }, 0, 0
    for i, v in ipairs(m.people(m.task("carriers_allied"))) do v.name = "Carrier " .. i end
  end,
  tick = function(m)
    local own = m.own
    if m.machine("allied") and W.now() - own.last > 40 then send_carrier(m) end
    for _, v in ipairs(m.cars("allied")) do
      for i, id in ipairs(own.cars) do if v.id == id and i > own.sent then v.wh.stalled = W.now() + 1 end end
    end
  end,
  buttons = {
    { id = "send", label = "Send a carrier", text = "The next carrier leaves now, and drives down the road without stopping.",
      shown = function(m) return m.own.sent and m.own.sent < #m.own.cars and W.now() >= m.task("carriers_allied").opens end, press = send_carrier },
  },
}

-- Cage Train. Six cars, and time for about three of them. ----------------------------------------------------------------------------------
local INSIDE = { "soldiers", "omega", "squigs", "empty", "workers", "loot" }
local OPENED = {
  empty = { "quill", "Nothing in this one but straw. Somebody has scratched a calendar into the wall." },
  loot = { "quill", "Crates. Ours, with our numbers on them. I'll sign for those." },
  workers = { "A miner", "Is it morning? Give me something heavy. I want to talk to an Ork." },
  squigs = { "holt", "Not that one! Shut it! Shut it again!" },
}
local cage_train = {
  told = {
    brief = { "marrec", "Second Platoon is alive, some of it. The Orks keep them on Bridle to do the work, and now they're all being moved to Da Big Scrap, by train. Nobody comes back from there. Stop the train, and open what you can. There are six cars, and you'll have time for about three." },
    win = { "marrec", "Ten of Second Platoon are here. Something on that ship killed the others one at a time. It called to them with the voices of people they knew, and they went to see. I've written it down exactly as they told it. My hand wasn't very good at it." },
    loss = { "marrec", "The train has gone to Da Big Scrap with everybody in it. I've known some of them for ten years. We can't reach them there, and the Orks have found out how much faster it goes with more hands." },
  },
  own = true,
  strength = { 1, 0.75 },
  tune = { opens = 9, leaves = 5.5, more = 2.5 },
  deal = { axis = { { 0.3, from = "second" }, { 0.3, from = "third" }, { 0.15, at = 2, from = { "north", 0.9, 1 } }, { 0.25, call = "more" } } },
  things = { { id = "engine", name = "The engine", side = "axis", at = { 0.46, 0.5 }, room = 100, r = 130, health = 300 } },
  tasks = {
    { "destroy", id = "engine", things = { "engine" }, text = "Stop the train before it leaves. Blasts are quickest, but anyone who stands at the engine undisturbed can break it." },
    { "survive", id = "leaves", side = "axis", minutes = 8, least = 0, text = { false, "The train is getting up steam." }, wins = { "", "The train has left, with everybody in it." } },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "There's the train. Break the engine first. A train that can't leave has all the time in the world, and so do we." },
    } },
    { on = "start", when = { flag = "prison_lists" }, say = { "quill", "I have the prison's lists from Customs Row. They say what's in two of the cars. The others only say goods." } },
    { on = "start", when = { no_flag = "prison_lists" }, say = { "quill", "The cars all look the same, Captain, and somebody has painted over the numbers. We'll have to knock." } },
    { id = "stopped", on = { "broken", "engine" }, say = {
      { "pell", "It's stopped. They're shouting for help on every channel they have." },
      { "marrec", "Then we have a few minutes. Open the cars." },
    } },
    { on = function(m) return m.own.stopped and W.now() >= m.own.stopped + m.minutes(m.tune.more) end, run = function(m)
      m.call("axis", "more", m.flank("allied", "north", 0.55, 0.7))
      m.troops("axis", floor(m.size * 0.35), m.flank("allied", "south", 0.2, 0.32), W.now() + 25)
    end, say = { "holt", "More of them, from the hills, and they're trying to get between us and the way home. Whoever you have now, take him and go." } },
    { on = { "failed", "leaves" }, run = function(m) m.own.stopped = W.now() end },
  },
  setup = function(m)
    local own, e, rng = m.own, m.thing("engine"), W.rng("story")
    own.inside = {}
    for i, what in ipairs(INSIDE) do table.insert(own.inside, rng(i), what) end
    own.cars = {}
    for i = 1, 6 do own.cars[i] = { x = e.x + 90 + i * 215, y = e.y } end
    if S.facts().flags.prison_lists then m.count("choice", "leave") end
    m.count("omega", false)
  end,
  broken = function(m, t)
    if t.id ~= "engine" then return end
    local spots, own = {}, m.own
    for i, c in ipairs(own.cars) do
      local what = own.inside[i]
      spots[i] = { x = c.x, y = c.y + 70, name = S.facts().flags.prison_lists and (what == "soldiers" and "Prisoners of war" or what == "omega" and "Block Omega") or "Car " .. i }
    end
    m.add("work", { id = "cars", spots = spots, need = false, seconds = m.tune.opens,
      text = { "Open the cars. Somebody has to stay at each for a moment, with no enemy near. The soldiers are in one of them, and there won't be time for all six.", false } })
    m.close(m.task("leaves"), "failed")
  end,
  worked = function(m, t, i)
    if t.id ~= "cars" then return end
    local what, p = m.own.inside[i], t.spots[i]
    p = { x = p.x, y = p.y + 40 }
    if OPENED[what] then S.say(unpack(OPENED[what])) end
    if what == "soldiers" then
      local ids, group = m.put("allied", { { "cadian", 10 } }, p.x, p.y)
      group.name = "Second Platoon"
      G.fire(group, "hold")
      m.add("reach", { id = "home", who = ids, place = "edge", leaves = true, need = min(6, #ids), name = "Your edge of the map",
        text = { "Get six of Second Platoon off your own edge of the map. They have no ammunition. The battle is over then, so open the other cars before that.", false },
        wins = { "Second Platoon is on its way home.", "" }, loses = { "", "Too few of Second Platoon are left." } })
      S.say("Corporal Dace, Second Platoon", "Ysolde? Is that really you? Say something that only you would know.")
      S.say("marrec", "You owe me eleven crowns, Dace.")
      S.say("Corporal Dace, Second Platoon", "It's her. All right, it's her. On that ship they always sounded like somebody you knew.")
    elseif what == "omega" then
      K.civilians(m, "omega", 3, p, "People from Block Omega", "edge")
      m.count("omega", true)
      if S.facts().flags.prison_lists then m.count("choice", "omega") end
      S.say("An old man in chains", "Eleven years. They told us that it was for our own good. Is it calling again? Is that why you've come?")
    elseif what == "workers" then
      local _, group = m.put("allied", { { "conscript", 6 } }, p.x, p.y)
      group.name = "Miners"
    elseif what == "loot" then W.cards.gain("allied", 3, p.x, p.y)
    elseif what == "squigs" then K.come(m, p, { { "squig_herd", 5 } }, "goffs") end
  end,
  draw = function(m)
    local e, own = m.thing("engine"), m.own
    paint(0.16, 0.15, 0.14)
    for _, d in ipairs({ -22, 22 }) do g.rectangle("fill", e.x - 700, e.y + d - 3, 3200, 6) end
    box(e.x, e.y, 170, 78, e.gone and 0.15 or 0.42, 0.14, 0.1)
    box(e.x - 40, e.y, 50, 50, 0.2, 0.2, 0.2)
    if not e.gone then paint(0.7, 0.7, 0.7, 0.35) for i = 0, 3 do g.circle("fill", e.x - 40 + i * 16, e.y - 20 - (W.now() * 30 + i * 22) % 88, 12 + i * 4) end end
    for i, c in ipairs(own.cars) do
      local open = m.task("cars") and m.task("cars").spots[i].done
      box(c.x, c.y, 196, 74, 0.35, 0.3, 0.24)
      for k = -4, 4 do paint(0.13, 0.12, 0.11) g.rectangle("fill", c.x + k * 21 - 2, c.y - 34, 4, 68) end
      if open then paint(0.03, 0.03, 0.03) g.rectangle("fill", c.x - 28, c.y + 8, 56, 30) end
    end
  end,
}

-- The Wells. The one that has been ordered, or the one with people at it. ---------------------------------------------------------------------
local FOUR = { choice = "four" }
local NINE = { choice = "nine" }
local the_wells = {
  told = {
    brief = { "marrec", "Command wants ore, so we've been told to hold well nine for the mining city. At well four, the Orks have broken the pump, and four thousand people have water for two days. They're forty miles apart. I've read the order again, and it doesn't mention well four." },
    win = { "marrec", "That's one well that still has water in it. I've written to Command and told them which. Whatever they answer, somebody is drinking tonight." },
    loss = { "marrec", "Neither of them. We were at the wrong well, or at the right one for too short a time. The people at well four had two days, and that was three days ago." },
  },
  own = true,
  strength = { 0.8, 1.2 },
  tune = { mend = 22, flows = 1.5 },
  deal = {
    allied = { { 0.7, from = "second" }, { 0.3, from = "first" } },
    axis = { { 0.25 }, { 0.2, at = 1.6, from = { "north", 0.94, 1 } }, { 0.2, at = 3.2, from = { "south", 0.94, 1 } }, { 0.2, at = 4.8 }, { 0.15, at = 6.4, from = { "north", 0.94, 1 } } },
  },
  zones = { { id = "position", name = "The well", at = "second", owner = "allied", take = 15 } },
  tasks = {
    { "hold", id = "order", zones = { "position" }, grace = 40, minutes = 8.5, when = NINE, text = "Hold well nine until the city has seen that it's safe. You can leave whenever you like, but Command will know.",
      wins = "Well nine is safe, and the city is on its way to it.", loses = "You have lost well nine, and there was nobody at well four." },
    { "hold", id = "order", zones = { "position" }, grace = 40, when = FOUR, text = "Don't lose well four. Four thousand people are waiting behind you.", loses = "You have lost well four, and nobody was at well nine." },
    { "work", id = "pump", seconds = 22, when = FOUR, spots = { { 0.44, 0.24, name = "The pump's wheel" }, { 0.54, 0.78, name = "A length of pipe" }, { 0.66, 0.42, name = "The pump's motor" } },
      text = "The Orks have carried off three pieces of the pump. Somebody has to get each one loose, with no enemy near." },
  },
  moments = {
    { on = "start", when = NINE, say = {
      { "marrec", "This is well nine. It has a very good fence. Nobody lives here." },
      { "pell", "Well four is on the vox, Captain. They'd like to know when we'll be there." },
    } },
    { on = { "minute", 3 }, when = NINE, say = { { "A woman at well four", "We've put the children in the cistern, because it's cool. There's a hand of water in it. Are you still coming?", "over the vox" }, { "holt", "Nobody has to answer that. I'll do it." } } },
    { on = { "minute", 6 }, when = NINE, say = { "pell", "Well four has stopped asking." } },
    { on = { "left", "order", 45 }, when = NINE, say = { "The city's lookout", "Crawler City to well nine. We can see you. Is that all of you? We'll be there by evening.", "over the vox" } },
    { on = "start", when = FOUR, say = {
      { "A woman at well four", "You're the soldiers from well nine? Won't somebody be angry?" },
      { "marrec", "Somebody is always angry. Where's the pump?" },
      { "A woman at well four", "Most of it is over there, with the Orks. They wanted the shiny pieces." },
    } },
    { on = { "minute", 2.5 }, when = FOUR, say = { "pell", "Command is asking for our position. I've told them that the vox is very bad today." } },
    { on = { "done", "pump" }, add = { "survive", id = "flows", minutes = 1.5, least = 0, text = "The pump is being put together again. Hold the well until there's water.", wins = "There is water at well four." }, say = {
      { "quill", "That's all of it. There's a piece left over, but there always is." },
      { "A woman at well four", "Give us a moment. Don't let them near it, only for a moment!" },
    } },
  },
  setup = function(m)
    m.count("left", false)
    if W.state.battle.spec.data.choice == "four" then
      m.zone("position").name = "Well four"
      local _, group = m.put("allied", { { "conscript", 8 } }, S.spot(m, { 0.36, 0.6 }))
      group.name = "People from well four"
    else m.zone("position").name = "Well nine" end
  end,
  draw = function(m)
    local z, four = m.zone("position"), m.task("pump")
    paint(0.1, 0.1, 0.1)
    g.circle("fill", z.x, z.y, 58)
    paint(0.45, 0.4, 0.34)
    g.circle("fill", z.x, z.y, 54)
    paint(0.08, 0.13, 0.17)
    g.circle("fill", z.x, z.y, 34)
    local up = four and four.state ~= "done" and 0 or sin(W.now() * 2) * 14
    box(z.x + 74, z.y, 26, 90, 0.4, 0.24, 0.16)
    box(z.x + 34, z.y + up, 100, 14, 0.55, 0.36, 0.2)
    if four then m.crowd(z.x - 190, z.y + 40, 40) end
  end,
}

-- Cold Ear. Five reels, and the newest of them knows somebody. ----------------------------------------------------------------------------
local REELS = { { 0.42, 0.24 }, { 0.5, 0.76 }, { 0.64, 0.2 }, { 0.74, 0.72 }, { 0.86, 0.45 } }
local HEARD = {
  { "Reel one", "This is the hospital ship Merciful Hand. We have 212 alive. Please, is anybody there?", "eleven years old" },
  { "Reel two", "This is the frigate Sworn Word. We have 90 alive. Please, is anybody there?", "ten years old" },
  { "Reel three", "This is the tender Little Aldate. We have 14 alive. Please, is anybody there?", "eight years old" },
  { "Reel four", "This is the Good Measure. We have 31 alive. Please, is anybody there?", "last month" },
}
local cold_ear = {
  told = {
    brief = { "marrec", "Station Cold Ear has been recording the call for eleven years. Nobody ever told the crew why. They stopped reporting last week, but the machines are still running. Get in, get the five newest reels, and get out. If a voice asks you in, look at who is speaking first." },
    win = { "marrec", "Twenty-three ships, and the same sentence in twenty-three voices. It's eleven years old, and it's a trap. The newest reel is Pell. He said it to me yesterday, about the weather. He's sitting next to the set now, and he says he can tell theirs from ours." },
    loss = { "marrec", "They've eaten the reels. They ate the shelves too. Pell heard the newest one before it went, and it was his own voice. I've taken him off the set for a few days. He says that it makes no difference." },
  },
  own = true,
  strength = { 0.6, 0.9 },
  tune = { need = 4, eats = 110 },
  deal = { axis = { { 0.25, from = "second" }, { 0.2, from = "third" }, { 0.2, from = "first" }, { 0.35, call = "alarm" } } },
  tasks = {
    { "sneak", id = "unseen", tracks = true, text = "Nothing in here has noticed you yet. Stay out of its sight, and don't shoot." },
    { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "The swarm is coming back to its nest." }, wins = { "", "The swarm is back, and the reels are gone." } },
  },
  moments = {
    { on = "start", say = {
      { "Somebody at the station", "Come in, come in. The door's open. We have soup.", "over the vox" },
      { "pell", "That's the station's cook. It says so on his badge. The badge is on the floor here, Captain, and so is his coat." },
    } },
    { on = { "failed", "unseen" }, call = { "axis", "alarm" }, say = { { "holt", "They know we're here. Then we needn't whisper any more. Get the reels before they do!" } } },
    { on = { "picked", "reel1" }, say = HEARD[1] }, { on = { "picked", "reel2" }, say = HEARD[2] }, { on = { "picked", "reel3" }, say = HEARD[3] }, { on = { "picked", "reel4" }, say = HEARD[4] },
    { id = "newest", on = { "picked", "reel5" }, say = {
      { "The newest reel", "It might snow, sir. My mother always said that you can smell it.", "in Pell's voice" },
      { "pell", "I said that. I said that yesterday, on the closed channel, to you. Captain, I never sent that to anybody." },
      { "marrec", "Switch it off, Pell. Bring the reel. Everybody out." },
    } },
    { on = { "got", "home", 3 }, say = { "marrec", "One more would do, and all five would be better. Quickly." } },
  },
  setup = function(m)
    local items = {}
    m.own.reels = {}
    for i, at in ipairs(REELS) do
      local x, y = S.spot(m, at)
      items[i] = "reel" .. i
      m.add_item({ id = items[i], name = i == 5 and "The newest reel" or "Reel " .. i, x = x, y = y })
      m.own.reels[i] = { x = x, y = y }
    end
    m.add("carry", { id = "home", items = items, need = m.tune.need, place = "edge", name = "The way out",
      text = { "Fetch the five reels and bring at least four of them to your own edge of the map. Whoever comes near one picks it up.", false }, wins = { "You have the reels, and everything that's on them.", "" } })
    -- Once they are awake they go for whatever still lies there.
    m.add("work", { id = "eaten", side = "axis", spots = {}, need = false, seconds = m.tune.eats, text = { false, false } })
  end,
  failed = function(m, t)
    if t.id ~= "unseen" then return end
    for i, p in ipairs(m.own.reels) do m.task("eaten").spots[i] = { x = p.x, y = p.y, name = "Reel " .. i, done = m.item("reel" .. i).by and true or nil } end
  end,
  picked = function(m, item)
    local p = m.task("eaten").spots[tonumber(item.id:match("%d"))]
    if p then p.done = true end
  end,
  worked = function(m, t, i)
    local item = m.item("reel" .. i)
    if t.id ~= "eaten" or item.by or item.home then return end
    item.home = "axis"
    m.say("They have destroyed a reel")
    local left = 0
    for k = 1, 5 do if m.item("reel" .. k).home ~= "axis" then left = left + 1 end end
    if left < m.tune.need then m.over("axis", { "", "The swarm has destroyed too many of the reels." }) end
  end,
  tick = function(m) if m.unaware("axis") then m.patrol("axis") end end,
  draw = function(m)
    for i, p in ipairs(m.own.reels) do
      box(p.x, p.y - 44, 96, 34, 0.24, 0.27, 0.27)
      for k = -1, 1, 2 do
        paint(0.62, 0.6, 0.52)
        g.circle("fill", p.x + k * 24, p.y - 44, 12)
        paint(0.1, 0.1, 0.1)
        g.line(p.x + k * 24, p.y - 44, p.x + k * 24 + math.cos(W.now() * 3) * 12, p.y - 44 + sin(W.now() * 3) * 12)
      end
      paint(i == 5 and 1 or 0.5, 0.3, 0.2, 0.6 + 0.4 * sin(W.now() * 4 + i))
      g.circle("fill", p.x, p.y - 44, 4)
    end
  end,
}

-- A Town Called Harrow. Five minutes, and then every one more is worth something, until the player ends it. ---------------------------------------
local function blow_bridge(m)
  if m.task("enough").state ~= "done" then return false end
  local p = m.own.bridge
  for i = -1, 1 do W.cards.kit.drop("allied", 1 + i * 0.3, "card_basilisk", p.x, p.y + i * 90) end
  m.over("allied", { "The bridge is gone, and everybody who could get out of Harrow is out.", "" })
end
local a_town_called_harrow = {
  told = {
    brief = { "marrec", "Harrow Town has the only bridge to Silo Row, and two thousand people who won't leave it. They've been there for three hundred years. We can't hold it for good. Give me five minutes, and every minute after that gets some more farm workers out of the fields behind you." },
    win = { "marrec", "They held for longer than I'd asked, and then the bridge went up. The reeve has brought the town's bell. It weighs more than the reeve does. I said that it could come." },
    loss = { "marrec", "It went too fast. There were three hundred years in that town, and it took them four minutes. They have the bridge now, and nothing between them and the harvest." },
  },
  strength = { 0.5, 1.35 },
  tune = { minutes = 5, most = 10, every = 1.2 },
  change = {
    stand = { text = "Hold on for as long as you can. Every minute after the first five gets 200 people out of the fields." },
    enough = { text = "Five minutes, so that the town can get away." },
  },
  people = {
    militia = { unit = "conscript", n = 14, at = { 0.42, 0.62 }, name = "The reeve", group = "Harrow Town's militia", when = { choice = "train" } },
    truck_one = { unit = "taurox", at = { 0.3, 0.44 }, name = "A truck from Harrow", ally = true, when = { choice = "trucks" } },
    truck_two = { unit = "taurox", at = { 0.38, 0.52 }, name = "A truck from Harrow", ally = true, when = { choice = "trucks" } },
    ford = { unit = "ravener", side = "axis", n = 3, at = { 0.46, 0.93 }, wait = true, scale = true },
  },
  tasks = {
    { "escort", id = "trucks", when = { choice = "trucks" }, who = { "truck_one", "truck_two" }, need = 1, place = "edge", leaves = true, all = true, alone = "always", name = "The way to the station", them = "Trucks",
      text = "The trucks are leaving for the station with the first of the town. Keep the road behind you open." },
  },
  moments = {
    { on = "start", when = { choice = "train" }, say = {
      { "The reeve", "We've been practising since this morning. We can all find the end that it comes out of." },
      { "holt", "That's most of it. Stay by me, and do what I do." },
    } },
    { on = "start", when = { choice = "trucks" }, say = {
      { "The reeve", "You've got the trucks, so you may as well have us. My mother says that she's only going to the station to look." },
      { "marrec", "Tell your mother that there's a very good view from the ship." },
    } },
    { on = { "minute", 2.5 }, enter = "ford", say = {
      { "The reeve", "They're in the river! Nobody crosses there. My grandfather lost a cow there!" },
      { "marrec", "They aren't crossing it. They're coming out of it. South side, now!" },
    } },
    { id = "enough", on = { "done", "enough" }, say = {
      { "pell", "The town is clear, Captain. There are people coming in from the fields now, lots of them. They've heard the bell." },
      { "marrec", "Then we stay for a while. The charges are on the bridge. When we can't hold any longer, blow it and go." },
    } },
    { on = { "after", "enough", 60 }, say = { "The reeve", "Two hundred more on the road. One of them says that he's never seen a town burn, and that he'd rather not." } },
    { on = { "after", "enough", 180 }, say = { "marrec", "I asked for five minutes. I'll put it in the book that you can't count." } },
  },
  setup = function(m)
    local x, y = S.spot(m, { 0.62, 0.5 }, 60)
    m.own.bridge = { x = x, y = y }
    m.count("minutes", 0)
  end,
  tick = function(m)
    local over = m.task("enough").state == "done" and max(0, floor((W.now() - m.own.till) / 60)) or 0
    m.count("minutes", min(m.tune.most, over))
    if over >= m.tune.most then return m.over("allied", { "There is nobody left in the fields, and the bridge is gone.", "" }) end
  end,
  draw = function(m)
    local p = m.own.bridge
    box(p.x, p.y, 230, 118, 0.36, 0.34, 0.32)
    for i = -5, 5 do paint(0.2, 0.19, 0.18) g.line(p.x + i * 21, p.y - 59, p.x + i * 21, p.y + 59) end
    box(p.x, p.y - 62, 236, 12, 0.46, 0.44, 0.4)
    box(p.x, p.y + 62, 236, 12, 0.46, 0.44, 0.4)
    for i = -1, 1 do box(p.x + i * 60, p.y + i * 24, 18, 12, 0.6, 0.2, 0.12) end
  end,
  buttons = { { id = "bridge", label = "Blow the bridge", text = "The bridge goes up, and your people leave with the last of the farm workers. The battle is over then, and won.",
    shown = function(m) return m.task("enough") and m.task("enough").state == "done" end, press = blow_bridge } },
}

-- Moving City. It doesn't stop, its council doesn't open, and the Orks are coming up the other side. ---------------------------------------------
local moving_city = {
  told = {
    brief = { "marrec", "Forty thousand people are driving round in circles in a city on tracks. Its council thinks that nothing can catch them as long as they don't stop. They won't stop for us either, so you'll have to climb on. Get to the bridge and talk to them. The Orks are climbing up the other side." },
    win = { "marrec", "Forty thousand. I had to write the number on a new page. The council has asked if they can keep the city. I've told them that they can keep the key. They'll fill four ships, so now we need four ships." },
    loss = { "marrec", "They've turned back into the desert. They still think that they're faster. You can hear it from here, if you put your hand on the ground, and so can the swarm." },
  },
  own = true,
  strength = { 1.1, 0.9 },
  tune = { opens = 3, turns = 65, talk = 55 },
  deal = { axis = { { 0.4 }, { 0.3, at = 1.2, from = { "north", 0.9, 1 } }, { 0.3, at = 3.6, from = { "south", 0.88, 0.98 } } } },
  zones = {
    { id = "ramp", name = "The loading ramps", at = { 0.24, 0.5, r = 260 }, take = 8 }, { id = "bridge", name = "The bridge", at = "second", take = 10, locked = true },
  },
  tasks = {
    { "hold", id = "talk", zones = { "bridge" }, seconds = 55, text = "Get to the bridge, and hold it while you talk to the council. The doors are still shut.", wins = "The council has listened, and the city is turning towards the landing field." },
    { "hold", id = "theirs", side = "axis", zones = { "bridge" }, seconds = 70, text = { false, "The Orks want the bridge as well. Don't let them have it for long." }, wins = { "", "The Orks have the bridge, and the city is driving back into the desert." } },
    { "work", id = "stern", spots = { { 0.12, 0.2, name = "The lookout at the stern" } }, seconds = 10, text = "From the lookout at the stern you can see what is behind the city. Somebody should have a look at it. The council has never done that." },
    { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "The city is about to turn back into the desert." }, wins = { "", "The city has turned back into the desert." } },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "You're on. Don't look down, it's moving." },
      { "Speaker of the council", "This is a private city. Whoever is on the ramps, please get off at the next opportunity. There isn't one.", "over the loudhailers" },
    } },
    { id = "opens", on = function(m) return W.now() >= m.minutes(m.tune.opens) end, run = function(m)
      m.zone("bridge").locked, m.zone("bridge").note = nil, nil
      m.task("talk").text[1] = "Hold the bridge while you talk to the council. They stop listening when there are Orks in the room."
    end, say = {
      { "Speaker of the council", "There are Orks on the north stairs. Would the soldiers please come to the bridge? The doors are open.", "over the loudhailers" },
      { "marrec", "I thought it was a private city." },
    } },
    { on = { "done", "stern" }, run = function(m) m.task("talk").seconds = m.task("talk").seconds * 0.5 end, say = {
      { "quill", "You can see the tracks for thirty miles, Captain. There's dust on them, and it's catching up." },
      { "marrec", "Tell that to the council. Slowly, and with the number." },
    } },
    { id = "listening", on = function(m) return m.task("talk").got > 4 end, say = {
      { "Speaker of the council", "We've driven for ninety years, Captain, and nothing has ever caught us." },
      { "marrec", "It isn't trying to catch you. It feels you, through the ground. You're the loudest thing on this world, and it only has to follow." },
    } },
    { on = function(m) return m.task("talk").got > 24 end, say = { "Speaker of the council", "My grandchildren are on the lower deck. Where did you say that this landing field is?" } },
  },
  setup = function(m) m.zone("bridge").note = "doors shut" end,
  -- When it turns, whoever stands falls over.
  tick = function(m)
    local own = m.own
    own.turn = own.turn or W.now() + m.tune.turns
    if not own.warned and W.now() >= own.turn - 5 then
      own.warned = true
      m.say("The city is turning. Hold on to something")
    end
    if W.now() < own.turn then return end
    own.turn, own.warned, own.leans = W.now() + m.tune.turns, nil, W.now()
    for _, side in ipairs({ "allied", "axis" }) do
      for _, s in ipairs(A.all(side)) do if not s.creature and not s.wh.ride then s.pinned, s.state, s.stateTimer = 1, "pinned", 2 end end
    end
  end,
  draw = function(m)
    local high, wide, z = QM.Camera.height(), player.endLine, m.zone("bridge")
    -- The desert goes by on both sides.
    for i = 0, floor(wide / 260) do
      local x = (i * 260 - W.now() * 190) % wide
      paint(0.62, 0.5, 0.34, 0.75)
      g.rectangle("fill", x, 4, 150, 12)
      g.rectangle("fill", (x + 90) % wide, high - 18, 150, 12)
    end
    box(z.x, z.y - 40, 210, 46, 0.3, 0.33, 0.34)
    for i = -3, 3 do paint(0.35 + i % 2 * 0.3, 0.75, 0.6) g.circle("fill", z.x + i * 27, z.y - 40, 6) end
    m.crowd(z.x, z.y + 60, 9)
  end,
}

-- The Long Freight. Four ships in the ice, a town under it, and what comes up through it. -------------------------------------------------------
local BERTHS = { { -330, -200 }, { 330, -200 }, { -330, 200 }, { 330, 200 } }
local the_long_freight = {
  told = {
    brief = { "marrec", "Six grain ships are frozen in at Hook Harbour. Somebody has stolen the engines from two of them, and I've decided not to ask Quill. The other four can fly if they get out of the ice. The swarm is coming up through it, so it's today or not at all." },
    win = { "marrec", "Four ships. They smell of old grain, and there's ice in the bunks, and I've never seen anything so beautiful. Write down how many each of them can take. Twice, please. I'd like to look at it." },
    loss = { "marrec", "Two of them got away. I watched the third one go back under. It took a long time, and its lights stayed on." },
  },
  own = true,
  strength = { 0.8, 1.25 },
  tune = { holes = 75, longer = 2 },
  deal = {
    allied = { { 0.65, from = "landing" }, { 0.35, from = "second" } },
    axis = { { 0.3 }, { 0.25, at = 1.8, from = { "north", 0.92, 1 } }, { 0.25, at = 3.8, from = { "south", 0.92, 1 } }, { 0.2, at = 6 } },
  },
  zones = { { id = "harbour", name = "The harbour", at = "landing", owner = "allied", take = 12 } },
  tasks = {
    { "hold", id = "engines", zones = { "harbour" }, grace = 60, minutes = 7.5, text = "Hold the harbour while the four ships warm up their engines and break free of the ice.",
      wins = "All four ships are out of the ice.", loses = "You have lost the harbour. Only two of the ships got away." },
    { "work", id = "town", when = { choice = "fetch" }, seconds = 12, spots = { { 0.42, 0.2, name = "Stairs under the ice" }, { 0.34, 0.8, name = "Stairs under the ice" }, { 0.52, 0.5, name = "Stairs under the ice" } },
      text = "Three stairs lead down to the town under the ice. Somebody has to open each of them and call the people up. The ships wait for them, so it takes longer." },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "Engines on, and keep them on. You'll know that it's working when the ice starts to shout." },
      { "quill", "I'd like to say again that I had nothing to do with the other two engines." },
    } },
    { on = "start", when = { choice = "fetch" }, say = { "toll", "There are three thousand people under there who think that it's an ordinary day. Three stairs. I'll need somebody to break the locks." } },
    { on = "start", when = { choice = "leave" }, say = { "pell", "There's a town under the ice. It has a radio programme. They're playing music, Captain." } },
    { id = "first", on = function(m) return m.own.free >= 1 end, say = { "pell", "The first one is loose! It's rocking. The others will follow." } },
    { id = "ice", on = { "minute", 2.2 }, run = function(m) m.own.next = 0 end, say = {
      { "holt", "Look at the ice. No, not there. Under your feet." },
      { "marrec", "They're below us. Keep moving, and keep away from anything that's dark." },
    } },
    { on = { "got", "town", 1 }, say = { "toll", "A thousand, near enough. They brought a piano. I've told them no." } },
    { on = { "done", "town" }, say = { "toll", "That's all of them, three thousand and six. We can go, Captain. We can go now." } },
    { on = { "minute", 5 }, when = { choice = "leave" }, say = { "pell", "The music has stopped. I think I'd rather not say what's on it now." } },
    { on = { "left", "engines", 50 }, say = { "marrec", "Three are out. One more, and then nobody has to stand on this ice again." } },
  },
  setup = function(m)
    local own, z = m.own, m.zone("harbour")
    z.r, own.free, own.holes, own.next = 330, 0, {}, 1e9
    if m.task("town") then m.task("engines").seconds = m.task("engines").seconds + m.minutes(m.tune.longer) end
  end,
  worked = function(m, t, i)
    if t.id == "town" then K.civilians(m, "stairs" .. i, 5, t.spots[i], "People from under the ice", "landing") end
  end,
  tick = function(m)
    local own, t, z = m.own, m.task("engines"), m.zone("harbour")
    own.free = min(4, floor(t.got / t.seconds * 4))
    if W.now() < own.next then return end
    own.next = W.now() + m.tune.holes
    local rng = W.rng("story")
    local x, y = m.free(z.x + 420 - rng(840), max(140, min(QM.Camera.height() - 140, z.y + (rng(2) == 1 and 1 or -1) * (400 + rng(160)))), 60)
    own.holes[#own.holes + 1] = { x = x, y = y }
    K.come(m, { x = x + 50, y = y }, #own.holes % 3 == 0 and { { "ravener", 3 } } or { { "warrior_melee", 1 }, { "hormagaunt", 7 } })
    m.say("Something is coming up through the ice")
  end,
  draw = function(m)
    local z, own = m.zone("harbour"), m.own
    for _, h in ipairs(own.holes) do
      paint(0.82, 0.9, 0.95)
      g.circle("fill", h.x, h.y, 62, 9)
      paint(0.03, 0.08, 0.13)
      g.circle("fill", h.x, h.y, 48, 7)
    end
    for i, d in ipairs(BERTHS) do
      local free = i <= own.free
      local x, y = z.x + d[1], z.y + d[2] + (free and sin(W.now() * 1.5 + i) * 7 or 0)
      if not free then paint(0.75, 0.85, 0.92) g.ellipse("fill", x, y, 178, 74, 11) end
      paint(0.08, 0.08, 0.08)
      g.polygon("fill", x - 154, y - 40, x + 104, y - 44, x + 158, y, x + 104, y + 44, x - 154, y + 40)
      paint(0.42, 0.37, 0.29)
      g.polygon("fill", x - 148, y - 35, x + 101, y - 39, x + 150, y, x + 101, y + 39, x - 148, y + 35)
      for k = -2, 1 do box(x + k * 50, y, 38, 48, 0.32, 0.29, 0.23) end
      paint(1, free and 0.75 or 0.4, 0.25, 0.5 + 0.3 * sin(W.now() * 7 + i))
      g.circle("fill", x - 154, y - 18, 10)
      g.circle("fill", x - 154, y + 18, 10)
    end
  end,
}

return {
  grain_road = grain_road, pit_chapel = pit_chapel, dry_dock = dry_dock, tithe_causeway = tithe_causeway, cage_train = cage_train, the_wells = the_wells,
  cold_ear = cold_ear, a_town_called_harrow = a_town_called_harrow, moving_city = moving_city, the_long_freight = the_long_freight,
}
