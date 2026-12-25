-- The battles of the Guard's story, by id: the first act, and the others from the folder of its name. Not in the repository, because they give the story away.
-- What a table can hold is at the top of lua/story_battles.lua, and how one is made in lua/stories/HOW.md.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local cos, sin, max, min, sqrt = math.cos, math.sin, math.max, math.min, math.sqrt

local function apart(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
-- How many of a side stand within r of a spot.
local function count(p, r, side)
  local n = 0
  A.near(p.x, p.y, r, function(s) if not s.wh.uncounted then n = n + 1 end end, side)
  return n
end
local function paint(r, green, b, a) g.setColor(r, green, b, a or 1) end

-- Customs. Three sheds, and Grots who are slower at it than soldiers are. --------------------------------------------------------
-- The box is there, and has to be carried home.
local function find_papers(m, p)
  m.add_item({ id = "papers", name = "The ship's papers", x = p.x, y = p.y })
  m.add("carry", { id = "carry", items = { "papers" }, place = "edge", name = "Your edge of the map",
    text = { "Carry the box off your own edge of the map. Everybody has seen that you have it.", false },
    wins = { "You have the ship's papers, and its fuel log.", "" }, loses = { "", "You have lost the ship's papers." } })
  m.add("carry", { id = "carry_axis", side = "axis", items = { "papers" }, place = "edge", text = { false, false },
    wins = { "", "They have carried the ship's papers off." } })
end
local customs = {
  told = {
    brief = { "marrec", "The Good Measure says it's from Calder's Thirst, and nobody on Calder's Thirst has heard of it. The ship won't let us in. Its papers will be in a shed on Customs Row. Find them before somebody lights a pipe with them." },
    win = { "marrec", "The papers are forged, and badly. Nobody thought of forging the fuel log, though. It says that the ship's last stop was Lament, and nobody is allowed to go to Lament. The prison's delivery lists were in the same box. I've kept them. They say what each car of the prison train is for." },
    loss = { "marrec", "They burned it. All we know now is that somebody had something to hide, and we knew that before we came. The prison's lists went into the same fire." },
  },
  own = true, strength = { 1, 0.85 },
  tune = { loot = 150, burns = 50, put_out = 4 },
  deal = { axis = { { 0.4, from = "second" }, { 0.3, from = "third" }, { 0.3, call = "found" } } },
  force = { axis = { { unit = "gretchin", n = 8, from = { "north", 0.5, 0.58 } }, { unit = "gretchin", n = 8, from = { "south", 0.62, 0.7 } } } },
  tasks = {
    { "work", id = "search", seconds = 8, need = false, spots = { { 0.32, 0.24, door = true, name = "Warehouse" }, { 0.5, 0.78, door = true, name = "Warehouse" }, { 0.68, 0.26, door = true, name = "Warehouse" } },
      text = "Search the three warehouses for the ship's papers. Somebody has to stay in each for a moment, with no enemy near. The Grots are looking for them too." },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "Three sheds, and one of them has the papers. Quill, you know what a customs shed looks like from the inside." },
      { "quill", "I've heard about them. If the Grots find it first they'll burn it, Captain. They burn whatever they can't eat." },
    } },
    { on = { "got", "search", 1 }, say = { "pell", "The call has changed again. It said 31 alive this morning, and now it says 47." } },
    { on = { "picked", "papers" }, call = { "axis", "found", { "south", 0.16, 0.26 }, 8 }, say = {
      { "pell", "It's all forged. The seals, the names, everything. But this is the fuel log, and it says that they filled up at Lament." },
      { "holt", "There is no port on Lament. There's nothing on Lament. It's forbidden to go there." },
      { "marrec", "Then somebody has been somewhere he shouldn't. Take the whole box, and get it home." },
    } },
    { on = { "failed", "fire" }, say = { "quill", "Got it. It's a bit brown at the edges." } },
  },
  setup = function(m)
    local own, spots = m.own, m.task("search").spots
    own.right = W.rng("story")(3)
    local theirs = {}
    for i, p in ipairs(spots) do theirs[i] = { x = p.x, y = p.y } end
    m.add("work", { id = "loot", side = "axis", spots = theirs, need = false, seconds = m.tune.loot, text = { false, false } })
  end,
  worked = function(m, t, i)
    local p, other = t.spots[i], m.task(t.id == "search" and "loot" or "search")
    if t.id == "fire" then
      QM.Fire.out(p.x, p.y, 160)
      m.close(m.task("burnt"), "failed")
      m.close(t, "failed")
      return find_papers(m, p)
    end
    if t.id ~= "search" and t.id ~= "loot" then return end
    other.spots[i].done = true
    if i ~= m.own.right then return t.id == "search" and m.say("The papers aren't here") end
    m.close(t, "done")
    m.close(other, "done")
    m.count("found_by", t.side)
    if t.id == "search" then return find_papers(m, p) end
    -- They have it, and light it. There's still time to get there.
    QM.Fire.start(p.x, p.y, { size = 5, time = m.tune.burns })
    S.say("pell", "The Grots have the papers. They're lighting a fire with them!")
    m.add("work", { id = "fire", spots = { { x = p.x, y = p.y, name = "Burning papers" } }, need = false, seconds = m.tune.put_out, open = true, r = 110,
      text = { "The Grots have found the papers and are burning them. Get somebody to the fire before nothing is left.", false } })
    m.add("survive", { id = "burnt", side = "axis", seconds = m.tune.burns, least = 0, text = { false, "The papers are burning." },
      wins = { "The papers are safe.", "The papers have burnt." } })
  end,
}

-- Chain Lift. Two winches a long way apart, and the second one gets its guards once somebody touches the first. ---------------------
local WINCHES = { winch_north = "winch_south", winch_south = "winch_north" }
local function draw_winch(t)
  local turn = t.gone and 0 or W.now() * 1.4
  paint(0.08, 0.08, 0.08)
  g.rectangle("fill", t.x - 74, t.y - 50, 148, 100)
  paint(0.3, 0.29, 0.26)
  g.rectangle("fill", t.x - 70, t.y - 46, 140, 92)
  paint(0.16, 0.15, 0.14)
  g.circle("fill", t.x, t.y, 38)
  paint(t.gone and 0.2 or 0.46, t.gone and 0.18 or 0.4, t.gone and 0.16 or 0.3)
  g.circle("fill", t.x, t.y, 32)
  g.setLineWidth(4)
  paint(0.12, 0.11, 0.1)
  for i = 0, 5 do g.line(t.x, t.y, t.x + cos(turn + i * 1.047) * 31, t.y + sin(turn + i * 1.047) * 31) end
  g.setLineWidth(1)
  -- The chain runs off to the shaft while the winch turns.
  for i = 0, t.gone and 3 or 13 do
    paint(0.36, 0.34, 0.3)
    g.ellipse("line", t.x + 48 + i * 15 + (turn * 10) % 15, t.y - 32, 8, i % 2 == 0 and 5 or 2)
  end
end
local chain_lift = {
  told = {
    brief = { "marrec", "Bram Okoro was sent to Bridle on the day we were sent here. He has a prison full of Orks and thirty soldiers. He says he could use a hand with the mine lift, and he doesn't ask often. I've known him since school." },
    win = { "marrec", "Both winches are at the bottom of the shaft, and so are the blasting charges. That's one door on Vesper they can't blow in. Bram said thank you. I've written down the date." },
    loss = { "marrec", "The charges are on their way to Vesper. Expect holes where there weren't any, and don't pick anything up that the Orks have left lying." },
  },
  own = true,
  deal = { axis = { { 0.3, from = { "north", 0.38, 0.46 } }, { 0.3, from = { "south", 0.76, 0.86 } }, { 0.4, call = "second" } } },
  things = {
    { id = "winch_north", name = "The first winch", side = "axis", at = { 0.42, 0.2 }, room = 110, r = 130, health = 260 },
    { id = "winch_south", name = "The second winch", side = "axis", at = { 0.82, 0.78 }, room = 110, r = 130, health = 260 },
  },
  people = {
    okoro = { unit = "okoro", at = { 0.06, 0.86 }, with = { { "cadian", 8 } }, group = "Fourth Platoon", ally = true, goes = { 0.3, 0.72 } },
  },
  tasks = {
    { "destroy", id = "winches", things = { "winch_north", "winch_south" }, need = 2, text = "Destroy both winches of the lift. Blasts are quickest, but anyone who stands at one undisturbed can do it. Once one of them is under attack, the Orks send everybody they have to the other.",
      wins = "Both winches are gone, and nothing comes up the shaft any more." },
    { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "The next load of charges is on its way up." }, wins = { "", "The charges have come up the shaft, and they are on their way to Vesper." } },
  },
  moments = {
    { on = "start", say = {
      { "okoro", "Ysolde. You took your time." },
      { "marrec", "The lift was full of Orks, Bram. We had to walk." },
      { "okoro", "There are two winches. Touch one and they'll all run to the other. I'll go for the ones in the south and make some noise." },
    } },
    { id = "touched", on = function(m) return m.thing("winch_north").breaking or m.thing("winch_south").breaking or m.thing("winch_north").health < 200 or m.thing("winch_south").health < 200 or m.task("winches").got > 0 end,
      run = function(m)
        local near = m.thing("winch_north").health <= m.thing("winch_south").health and "winch_north" or "winch_south"
        m.own.second = WINCHES[near]
        local x = m.share_of("allied", m.thing(m.own.second).x)
        m.call("axis", "second", m.flank("allied", near == "winch_north" and "south" or "north", min(0.93, x + 0.08), min(0.99, x + 0.16)))
        m.say("The Orks are sending everybody to the other winch")
      end },
    { on = { "broken", "winch_north" }, send = { "okoro", { 0.72, 0.84 } }, say = { { "okoro", "One down, I heard it go past. We're moving to the southern one. Hurry up, or it's all of them and eight of us." } } },
    { on = { "down", "okoro" }, say = { "marrec", "Bram? Bram, say something rude." } },
    { on = { "left", "time", 120 }, say = { "okoro", "The chain is moving. They've got a load on it. Two minutes." } },
  },
  goals = function(m, side, goal)
    local t = side == "axis" and m.own.second and m.thing(m.own.second)
    if t and not t.gone then goal({ id = "thing:" .. t.id, x = t.x, y = t.y, r = 200, act = "stand", weight = 5 }) end
  end,
  draw = function(m) for id in pairs(WINCHES) do draw_winch(m.thing(id)) end end,
}

-- Tank Farm. A wall of fire on the only road, and somebody who can shut the valve. ------------------------------------------------
local tank_farm = {
  told = {
    brief = { "marrec", "The Patience has enough fuel left to be proud of. There are four trucks of it on Gant's Furnace, and one road. The road goes between forty tanks that are still full, so please think about where you're standing when you shoot." },
    win = { "marrec", "We have fuel. We also have a Leman Russ that somebody parked and forgot when it ran dry. The Regiment hasn't asked about it, and I haven't mentioned it." },
    loss = { "marrec", "It burns very well, I'm told. From now on the vehicles get what's left, and what's left is dear." },
  },
  tune = { fire_at = 0.42, ahead = 620, burns = 100, valve = 8 },
  change = {
    convoy = { them = "The fuel trucks", text = "Get at least two of the four fuel trucks to the end of the road. They drive by themselves, and wait when none of your people are near. One that is destroyed burns for a long time.",
      wins = "The fuel has arrived.", loses = "The fuel hasn't got through." },
  },
  people = {
    russ = { unit = "leman_russ", at = { 0.2, 0.85 }, name = "Leman Russ without fuel", group = "Leman Russ", ally = true },
  },
  tasks = {
    { "work", id = "russ", spots = { { 0.2, 0.85, name = "A tank without fuel" } }, seconds = 12, r = 150, text = "Somebody has left a Leman Russ here because it had run dry. If one of your people stays with it for a moment, he can fill it up." },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "Four trucks, one road. Keep the Orks off it, and don't hit anything round and full." },
      { "quill", "There's a Russ behind the tanks to the south. Nothing wrong with it but the fuel. I only mention it." },
    } },
    { on = { "done", "russ" }, say = { "quill", "She's running. Nobody signed for her, so I did. I used your name, Captain." }, run = function(m)
      local id = S.ids("russ")[1]
      for _, v in ipairs(player.deployedVehicles) do
        if v.id == id then
          v.wh.stalled, v.wh.jammed, v.wh.uncounted, v.name = nil, nil, nil, "Nobody's Russ"
          G.of(v).third = nil
        end
      end
    end },
    { id = "wall", on = function(m)
      local lead
      for _, v in ipairs(m.people(m.task("convoy"))) do lead = max(lead or 0, m.share_of("allied", v.x)) end
      return lead and lead >= m.tune.fire_at
    end, run = function(m)
      local lead = 0
      for _, v in ipairs(m.people(m.task("convoy"))) do lead = max(lead, v.x) end
      local x, y = lead + m.tune.ahead, m.place("allied", "road").y
      m.own.wall = { x = x, y = y }
      for i = -3, 3 do for k = -1, 1 do QM.Fire.start(x + k * 75 + (i % 2) * 35, y + i * 58, { size = 9, time = m.tune.burns }) end end
      W.cards.kit.drop("axis", 0.2, "card_mortar", x, y - 200)
      m.task("convoy").halt = W.now() + m.tune.burns
      -- The valve is on the side of the road the Orks aren't coming from.
      local vx, vy = m.free(x + 160, y + 420, 50)
      m.add("work", { id = "valve", spots = { { x = vx, y = vy, name = "The valve" } }, seconds = m.tune.valve,
        text = { "Burning fuel is running over the road, and the trucks can't pass. It takes a while to burn out. Shut the valve and it's over sooner.", false } })
    end, say = { "pell", "They've hit one of the tanks! It's all over the road. The drivers won't go through that." } },
    { on = { "done", "valve" }, say = { "marrec", "It's going out. Tell the drivers to breathe in and keep moving." }, run = function(m)
      QM.Fire.out(m.own.wall.x, m.own.wall.y, 260)
      m.task("convoy").halt = 0
    end },
    { on = function(m) return m.task("valve") and m.task("valve").state == "open" and W.now() >= m.task("convoy").halt end, run = function(m)
      m.close(m.task("valve"), "failed")
    end },
  },
  setup = function(m)
    for i, v in ipairs(m.people(m.task("convoy"))) do
      v.name = "Fuel truck " .. i
      G.of(v).name = "Truck " .. ({ "One", "Two", "Three", "Four" })[i]
      m.own.trucks = m.own.trucks or {}
      m.own.trucks[i] = { id = v.id, x = v.x, y = v.y }
    end
    for _, v in ipairs(m.cars("allied")) do
      if v.id == S.ids("russ")[1] then v.wh.stalled, v.wh.jammed, v.wh.uncounted = 1e9, 1e9, true end
    end
  end,
  gone = function(_, side) if side == "axis" then return "allied", { "Nobody is left to stop the trucks, and the fuel has arrived.", "" } end end,
  -- What was in a truck burns where it was.
  tick = function(m)
    local there = {}
    for _, v in ipairs(player.deployedVehicles) do if v.dead ~= 1 then there[v.id] = v end end
    for _, t in ipairs(m.own.trucks) do
      local v = there[t.id]
      if v then t.x, t.y = v.x, v.y
      elseif not t.gone then
        t.gone = true
        if not W.state.mission.away[t.id] then QM.Fire.start(t.x, t.y, { size = 7, time = 60 }) end
      end
    end
  end,
}

-- Headcount. Nine blocks, time for five, and a voice at one of the doors. ---------------------------------------------------------------
local EACH = 4                         -- bodies on the map for the four hundred people of a block
local headcount = {
  told = {
    brief = { "marrec", "Nobody can tell me how many people are left in the Lower Habs, so go and knock. The Orks have guns on the district and they start at dawn. There are nine blocks, and you'll have time for five. I'd like to be wrong about that." },
    win = { "marrec", "Two thousand people, and thirty of them want a lasgun. One was a sailor on the Good Measure. He says that the voice in the call is Captain Vould's. He also says that he helped to carry her body." },
    loss = { "marrec", "We have the ones we found. I don't want to talk about the others, and I'd like you to remember that there were others." },
  },
  own = true,
  strength = { 1, 1 },
  tune = { shells = 75 },
  deal = { axis = { { 0.35, from = "second" }, { 0.35, from = "third" }, { 0.3, at = 5 } } },
  tasks = {
    { "work", id = "search", need = 5, seconds = 30, spots = {
      { 0.14, 0.2, door = true, name = "Block 1" }, { 0.26, 0.8, door = true, name = "Block 2" }, { 0.38, 0.25, door = true, name = "Block 3" }, { 0.46, 0.82, door = true, name = "Block 4" }, { 0.56, 0.22, door = true, name = "Block 5" },
      { 0.64, 0.8, door = true, name = "Block 6" }, { 0.74, 0.2, door = true, name = "Block 7" }, { 0.82, 0.82, door = true, name = "Block 8" }, { 0.9, 0.3, door = true, name = "Block 9" } },
      text = "Get the people out of five of the nine blocks. Somebody has to stay at the door for a while, with no enemy near. You won't have time for all of them.",
      wins = "Two thousand people are out of the Lower Habs." },
    { "survive", id = "time", side = "axis", minutes = 9.5, least = 0, text = { false, "The shelling starts at dawn." }, wins = { "", "It is dawn, and the shelling has started. Most of the people are still in there." } },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "Knock first. They've been hiding from Orks for two months, and you're loud." },
      { "quill", "Some of these doors have been knocked on already, Captain. From the inside." },
    } },
    { on = { "got", "search", 1 }, say = { "marrec", "Four hundred. Send them home by the road, and don't let them go back for furniture." } },
    -- The third door that anybody comes to is hers.
    { id = "voice", on = function(m)
      local t = m.task("search")
      if t.got < 2 then return false end
      for i, p in ipairs(t.spots) do
        if not p.done and count(p, 300, "allied") > 0 then
          m.own.voice = i
          return true
        end
      end
    end, say = {
      { "A woman behind the door", "This is the Good Measure. We have 31 alive. Please, is anybody there?" },
      { "pell", "That's the call. That's the voice in the call. She's in there!" },
    } },
    { on = function(m) return m.own.voice and m.task("search").spots[m.own.voice].got end, say = { "A woman behind the door", "Help us. Help us. Please, is anybody there?" } },
    { id = "empty", on = function(m) return m.own.voice and m.task("search").spots[m.own.voice].done end, say = {
      { "pell", "There's nobody here, Captain. It's an empty flat. She was talking when we broke the door." },
      { "quill", "There's a hole in the floor, and it isn't one that people make. It goes all the way down to the Sump." },
      { "marrec", "Nobody goes down there. Get the neighbours out, and count your own people." },
    } },
    { on = { "got", "search", 4 }, enter = "volunteers", say = {
      { "A sailor", "I heard that through the wall. That's Captain Vould. I sailed with her for nine years." },
      { "marrec", "Then she got off the ship." },
      { "A sailor", "No, sir. She died in the second week. I helped to carry her." },
    } },
    { on = { "left", "time", 75 }, say = { "marrec", "It's getting light. Whoever you have, bring them now." } },
  },
  people = {
    volunteers = { unit = "conscript", n = 8, at = { 0.3, 0.6 }, group = "Volunteers", wait = true },
  },
  setup = function(m) m.count("blocks", 0) end,
  worked = function(m, t, i)
    local p = t.spots[i]
    m.count("blocks", t.got)
    -- They find the way home by themselves, and don't fight.
    local ids, group = m.put("allied", { { "conscript", EACH } }, p.x, p.y)
    if not group then return end
    group.name, group.third = "People from " .. p.name:lower(), true
    G.fire(group, "hold")
    for _, id in ipairs(ids) do A.by_id(id).wh.uncounted = true end
    local key = "block" .. i
    W.state.mission.story.people[key] = ids
    S.send(m, key, "edge", true)
  end,
  tick = function(m)
    local time, own = m.task("time"), m.own
    if time.seconds - time.got < m.tune.shells and W.now() >= (own.shell or 0) then
      local rng = W.rng("missions")
      own.shell = W.now() + 2 + rng(4)
      W.cards.kit.drop("axis", 2.5, "card_mortar", m.along("allied", 0.35 + rng() * 0.6), 60 + rng(QM.Camera.height() - 120))
    end
  end,
  draw = function(m)
    local p = m.own.voice and m.task("search").spots[m.own.voice]
    if not (p and p.done) then return end
    paint(0.2, 0.17, 0.14)
    g.ellipse("fill", p.x, p.y, 50, 36)
    for i = 0, 8 do
      paint(0.32, 0.29, 0.25)
      g.push()
      g.translate(p.x + cos(i * 0.7) * 48, p.y + sin(i * 0.7) * 35)
      g.rotate(i * 1.3)
      g.rectangle("fill", -12, -5, 24, 10)
      g.pop()
    end
    paint(0.02, 0.02, 0.02)
    g.ellipse("fill", p.x + 2, p.y + 3, 38, 26)
    paint(0.3, 0.16, 0.2, 0.8)
    g.setLineWidth(3)
    for i = 0, 2 do g.line(p.x - 12 + i * 12, p.y - 6, p.x - 16 + i * 15, p.y + 20) end
    g.setLineWidth(1)
  end,
}

-- Cold Kitchen. The nests spread from store to store, unless somebody stands in the way. -----------------------------------------------
local STORES = { { 0.36, 0.3 }, { 0.62, 0.78 }, { 0.68, 0.22 } }
local cold_kitchen = {
  told = {
    brief = { "marrec", "The city keeps its emergency food in the Sump because it's cool down there. The people who fetch it went down two days ago and haven't come up. Go and find out what's eating our dinner, and then stop it." },
    win = { "marrec", "There's food for everybody on the list. It's mostly grey, and it says on the tins that it's meat. The nests are burnt out." },
    loss = { "marrec", "They ate all of it, tins included. So we feed people from our own kitchen from now on, and our own kitchen wasn't good to begin with." },
  },
  strength = { 1.2, 0.3 },
  tune = { nests = 3, brood = 4, every = 110, minutes = 14, spread = 3.5, guards = 3, near = 330 },
  change = {
    nests = { text = "Destroy all of the nests. They spread to a food store every few minutes, unless a few of your people are standing there. Blasts are quickest, but anyone who stays at a nest undisturbed can do it.",
      wins = "The last nest in the stores is gone." },
  },
  moments = {
    { on = "start", say = {
      { "quill", "I was down here last week. I didn't see anything. I didn't take anything either." },
      { "marrec", "Three stores still have food in them. Anything that isn't a crate, you may shoot." },
    } },
    { id = "boots", on = function(m)
      for _, id in ipairs(m.task("nests").things) do if count(m.thing(id), 420, "allied") > 0 then return true end end
    end, say = { "holt", "Four pairs of boots, laced up. We know now where the people went who fetch the food. Burn it." } },
  },
  setup = function(m)
    local own = m.own
    own.stores, own.next, own.nr = {}, W.now() + m.minutes(m.tune.spread), 1
    for i, at in ipairs(STORES) do
      local x, y = S.spot(m, at, 80)
      own.stores[i] = { x = x, y = y }
    end
    m.count("stores", #STORES)
    m.add("work", { id = "stores", spots = {}, need = false, seconds = 1, text = { "Keep at least one of the three food stores.", false } })
  end,
  tick = function(m)
    local own, left = m.own, 0
    for _, s in ipairs(own.stores) do if not s.lost then left = left + 1 end end
    m.task("stores").got = left
    local s = own.stores[own.nr]
    if not s or W.now() < own.next then return end
    if count(s, m.tune.near, "allied") >= m.tune.guards then
      own.next = W.now() + 20                        -- it waits until they are gone
      return
    end
    -- One more nest, where the food was.
    s.lost, own.nr, own.next, left = true, own.nr + 1, W.now() + m.minutes(m.tune.spread), left - 1
    m.count("stores", left)
    local id, t = "spread" .. own.nr, m.task("nests")
    m.add_thing({ id = id, name = "Nest", side = "axis", x = s.x, y = s.y, r = 110, health = m.tune.health, next = W.now() + 25 })
    t.things[#t.things + 1], t.need = id, t.need + 1
    if left == 0 then return m.over("axis", { "", "They have eaten the last of the food." }) end
    S.say("pell", "They're in another store. It's all moving in there.")
  end,
  draw = function(m)
    for k, s in ipairs(m.own.stores) do
      if not s.lost then
        for i = 0, 8 do
          local x, y = s.x + (i % 3 - 1) * 46 + (i % 2) * 5, s.y + (math.floor(i / 3) - 1) * 38 + (i * k % 3) * 4
          paint(0.07, 0.06, 0.05)
          g.rectangle("fill", x - 21, y - 16, 42, 32)
          paint(0.42 + i % 3 * 0.04, 0.4, 0.27)
          g.rectangle("fill", x - 19, y - 14, 38, 28)
          paint(0.72, 0.68, 0.5)
          g.rectangle("fill", x - 19, y - 3, 38, 5)
        end
        paint(0.72, 0.9, 0.55, 0.6)
        g.circle("line", s.x, s.y, m.tune.near)
      end
    end
  end,
}

-- The Harbourmaster. Whoever gets there first: you, or the people he has sold places to. ---------------------------------------------------
local WAY = { { 0.34, 0.86 }, { 0.5, 0.7 }, { 0.66, 0.62 }, { 0.8, 0.4 } }        -- the way his customers take, to his door
local HOUSE = { 0.82, 0.26 }
local the_harbourmaster = {
  told = {
    brief = { "marrec", "Cass Ormund let the Good Measure dock without looking inside, and now he's selling five thousand people places on ships that don't exist. One does, and he's keeping it for himself. Some of his customers have worked that out. Get to him before they do, and bring him back able to talk." },
    win = { "marrec", "He talked before we'd sat down. We have his ship, and his five thousand go on the list with everybody else. The ore was bought by a tech-priest called Orrin, on Anvil Secundus. He paid in advance, which should have worried somebody." },
    loss = { "marrec", "His customers got to him first. I can't say that I blame them, but they've thrown the only man who knew where the ship is down four hundred steps." },
  },
  own = true,
  strength = { 1, 0.7 },
  tune = { speed = 9, patience = 5, chase = 34, stops = 6, reach = 190, kills = 60 },
  deal = { axis = { { 0.4, from = "second" }, { 0.6, from = "third" } } },
  tasks = {
    { "rescue", id = "ormund", at = HOUSE, units = { { "conscript", 1 } }, need = 1, seconds = 6, place = "edge", leaves = true, name = "Your edge of the map", them = "Cass Ormund",
      text = "Get Cass Ormund out of his house and off your own edge of the map, alive. His hired guards are in the way.", wins = "You have the harbourmaster, and he is still able to talk.", loses = "The harbourmaster is dead, and he hasn't told anybody where the ship is." },
    { "work", id = "crowd", spots = { { 0.34, 0.86, name = "His customers" } }, need = false, seconds = 1e9, r = 190, open = true,
      text = "Some of the people he has cheated are on their way to kill him. Six of your soldiers in front of them can hold them up, but not for ever." },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "He's at the top, behind people who are paid to be there. And that noise is his customers." },
      { "holt", "We don't shoot at civilians, whatever they mean to do. Stand in front of them. They'll stop for a uniform." },
    } },
    { on = function(m) return m.own.held end, say = { "Somebody in the crowd", "He took my mother's ring for a place on the Saint Aldate. There is no Saint Aldate! Let us through!" } },
    { on = function(m) return (m.own.waited or 0) >= m.minutes(m.tune.patience) end, say = { "Somebody in the crowd", "There are three hundred of us, and you won't shoot. Go round them!" } },
    { on = function(m) return m.own.close end, say = { "pell", "The crowd is nearly at his door, Captain." } },
    { on = function(m) return m.task("ormund").who end, say = {
      { "Cass Ormund", "Soldiers, thank the Throne. How much do you want?" },
      { "marrec", "The ship. And who bought the ore?" },
      { "Cass Ormund", "Orrin! A tech-priest, on Anvil. He paid me not to open the holds. Can we please go?" },
    } },
  },
  setup = function(m)
    local own = m.own
    own.way, own.leg = {}, 2
    for i, p in ipairs(WAY) do own.way[i] = { x = m.along("allied", p[1]), y = QM.Camera.height() * p[2] } end
    own.way[#own.way + 1] = { x = m.task("ormund").x, y = m.task("ormund").y }
    own.x, own.y = own.way[1].x, own.way[1].y
  end,
  freed = function(m, t)
    local s = A.by_id(t.who[1])
    s.name = "Cass Ormund"
    G.of(s).name = s.name
    for _, p in ipairs(W.state.battle.people) do if p.id == s.id then p.name = s.name end end
  end,
  tick = function(m, dt)
    local own, t = m.own, m.task("ormund")
    local him = t.who and A.by_id(t.who[1])
    if t.who and not (him and A.fit(him)) then return end
    local to, speed = him or own.way[own.leg], him and m.tune.chase or m.tune.speed
    own.held = (own.waited or 0) < m.minutes(m.tune.patience) and count(own, m.tune.reach, "allied") >= m.tune.stops
    if own.held then own.waited = (own.waited or 0) + dt end
    local d = apart(own, to)
    if not own.held and d > 1 then
      local step = min(d, speed * dt)
      own.x, own.y = own.x + (to.x - own.x) / d * step, own.y + (to.y - own.y) / d * step
    end
    local spot = m.task("crowd").spots[1]
    spot.x, spot.y, spot.got = own.x, own.y, nil
    own.close = own.close or not him and own.leg == #own.way and d < 500
    if him then
      if d < m.tune.kills then
        m.count("lynched", true)
        QM.Damage.kill(him, { kind = "melee" })
      end
    elseif d < 20 then
      if own.leg == #own.way then
        m.count("lynched", true)
        return m.over("axis", { "", "His customers got to the harbourmaster first." })
      end
      own.leg = own.leg + 1
    end
  end,
  draw = function(m) m.crowd(m.own.x, m.own.y, 46) end,
}

-- Night Shift. The Orks carry fuel away while they can, and wreck a pump when they've had it for too long. --------------------------------
local PUMPS = { "first", "second", "third" }
local night_shift = {
  told = {
    brief = { "marrec", "Every ship that leaves here is fuelled at Pump House Ansel. The night shift hasn't gone home for six days. They say they'll go when the last ship is full. I'd like the Orks not to be there before that." },
    win = { "marrec", "Every ship we find can leave with a full tank. The night shift has gone to bed. A thousand of them are on the list, and they've asked whether our transports always sound like that." },
    loss = { "marrec", "What's left will lift a ship that's half full. If we can hold the pump house later on, we can still mend that. The night shift won't be there to help." },
  },
  own = true,
  strength = { 1, 0.8 },
  tune = { wreck = 70, smash = 30, crew = 9 },
  deal = {
    allied = { { 0.4, from = "second" }, { 0.35, from = "third" }, { 0.25, from = "first" } },
    axis = { { 0.3 }, { 0.25, at = 1.6, from = { "north", 0.95, 1 } }, { 0.25, at = 3.4, from = { "south", 0.95, 1 } }, { 0.2, at = 5 } },
  },
  zones = {
    { id = "first", name = "Pump 1", at = "first", owner = "allied", take = 10 }, { id = "second", name = "Pump 2", at = "second", owner = "allied", take = 10 },
    { id = "third", name = "Pump 3", at = "third", owner = "allied", take = 10 },
  },
  tasks = {
    { "hold", id = "pumps", zones = PUMPS, need = 2, grace = 45, minutes = 9,
      text = "Keep two of the three pumps running until the ships are fuelled. A pump that the Orks have had for too long is wrecked, and nobody can start it again.",
      wins = "The last ship is full.", loses = "Two of the pumps have stopped, and there isn't enough fuel." },
  },
  moments = {
    { on = "start", say = {
      { "The shift foreman", "You must be the soldiers. We need nine minutes with the pumps running, and then you can have your war back." },
      { "marrec", "How many pumps?" },
      { "The shift foreman", "Two will do. Three would be nice." },
    } },
    { on = { "minute", 3 }, say = { "The shift foreman", "That's the first tank full. Don't let anybody smoke." } },
    { id = "smash", on = { "minute", 5 }, run = function(m) m.own.smash = true end, say = {
      { "quill", "They've stopped carrying it off, Captain. They've got hammers out." },
      { "The shift foreman", "If they can't have it, nobody can. They'll wreck a pump in half a minute like that!" },
    } },
    { on = function(m) return m.own.wrecked end, say = { "The shift foreman", "That pump's gone. My brother-in-law was on that pump." } },
    { on = { "left", "pumps", 60 }, say = { "The shift foreman", "One more minute. Nobody on my shift is leaving, so don't you leave either." } },
  },
  setup = function(m) m.own.had = {} end,
  tick = function(m, dt)
    local own = m.own
    for _, id in ipairs(PUMPS) do
      local z = m.zone(id)
      if z.owner == "axis" and not z.locked then
        own.had[id] = (own.had[id] or 0) + dt
        local left = (own.smash and m.tune.smash or m.tune.wreck) - own.had[id]
        z.note = left > 0 and ("wrecked in %d"):format(math.ceil(left)) or "wrecked"
        if left <= 0 then
          z.locked, own.wrecked = true, (own.wrecked or 0) + 1
          QM.Fire.start(z.x, z.y, { size = 7, time = 60 })
          m.count("wrecked", own.wrecked)
          m.say(z.name .. " is wrecked")
          if own.wrecked >= 2 then return m.over("axis", m.task("pumps").loses) end
        end
      elseif not z.locked then own.had[id], z.note = max(0, (own.had[id] or 0) - dt), nil end
    end
  end,
  draw = function(m)
    for i, id in ipairs(PUMPS) do
      local z = m.zone(id)
      local on = z.owner == "allied" and not z.locked
      local beat = on and sin(W.now() * 5 + i) * 7 or 0
      paint(0.07, 0.07, 0.07)
      g.rectangle("fill", z.x - 56, z.y - 40, 112, 80)
      paint(z.locked and 0.18 or 0.5, z.locked and 0.15 or 0.36, z.locked and 0.12 or 0.16)
      g.rectangle("fill", z.x - 52, z.y - 36, 104, 72)
      paint(0.16, 0.16, 0.15)
      g.circle("fill", z.x - 24, z.y, 22)
      g.circle("fill", z.x + 24, z.y, 22)
      paint(0.62, 0.6, 0.55)
      g.circle("fill", z.x - 24, z.y, 14 + beat * 0.5)
      g.circle("fill", z.x + 24, z.y, 14 - beat * 0.5)
      paint(on and 0.4 or 0.6, on and 1 or 0.12, 0.2)
      g.circle("fill", z.x, z.y - 28, 5)
      if on then m.crowd(z.x - 10, z.y + 88, m.tune.crew) end
    end
  end,
}

-- Listening Post. Three waves, then Orks who have no time for anybody, and then what they were running from. -------------------------------------
local HILL = { 0.52, 0.45 }
local listening_post = {
  told = {
    brief = { "marrec", "The mast on Relay Hill is the only one that reaches Command, and the worlds on the other side of the mines. An Ork called Skabnik wants it, because he has built something that shouts. If he gets it, the only thing anybody will hear from Vesper is him." },
    win = { "marrec", "They ran past the food, the guns and us, and went for the mast. Something that only wants to eat doesn't care who's talking. The call is theirs. It's bait. We've warned the Calder worlds, and I've stopped wondering why nobody came back." },
    loss = { "marrec", "The mast is down, and so is anybody who could have told Calder in time. The engineers say that they can put up a smaller one, in a month or two. Until then we send letters." },
  },
  strength = { 0.8, 1 },
  tune = { waves = 3, every = 1.7, minutes = 9.5, mast = 700, runs = 5, swarm = 5.7 },
  change = {
    line = { text = "Hold at least two of your three positions on Relay Hill, and don't let anybody bring down the mast.", wins = "The mast still stands, and the warning has gone out.", loses = "You have lost Relay Hill, and the mast with it." },
  },
  people = {
    skabnik = { unit = "skabnik", side = "axis", at = { 0.97, 0.45 }, with = { { "slugga_boy", 7 } }, group = "Skabnik's mob", hold = true, goes = "edge", leaves = true, wait = true },
    runners_north = { unit = "nob", side = "axis", at = { 0.99, 0.28 }, with = { { "slugga_boy", 8 } }, hold = true, goes = "edge", leaves = true, wait = true },
    runners_south = { unit = "nob", side = "axis", at = { 0.99, 0.72 }, with = { { "slugga_boy", 8 } }, hold = true, goes = "edge", leaves = true, wait = true },
    swarm_north = { unit = "warrior_ranged", side = "axis", at = { 0.97, 0.3 }, with = { { "termagant", 10 } }, origin = "leviathan", scale = true, wait = true },
    swarm_middle = { unit = "warrior_melee", side = "axis", at = { 0.99, 0.5 }, with = { { "hormagaunt", 10 } }, origin = "leviathan", scale = true, wait = true },
    swarm_south = { unit = "warrior_ranged", side = "axis", at = { 0.97, 0.7 }, with = { { "termagant", 10 } }, origin = "leviathan", scale = true, wait = true },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "That mast is the last one that anybody can hear. Dig in round it." },
      { "skabnik", "OI! DAT'S MY SHOUTA POLE! GERROFF!", "through a very large loudhailer" },
    } },
    { id = "runners", on = function(m) return W.now() >= m.minutes(m.tune.runs) end, enter = { "skabnik", "runners_north", "runners_south" }, say = {
      { "pell", "There's another wave, a big one. But they're not shooting, Captain. They're not even looking at us." },
      { "skabnik", "OUTTA DA WAY! DEY'RE RIGHT BEHIND US!", "at the top of his voice" },
      { "holt", "I've never seen an Ork run from a fight. Hold your fire for whatever comes after them." },
    } },
    { id = "swarm", on = function(m) return W.now() >= m.minutes(m.tune.swarm) end, enter = { "swarm_north", "swarm_middle", "swarm_south" },
      add = { "destroy", id = "mast", side = "axis", things = { "mast" }, text = { false, "The swarm hasn't come for you. It has come for the mast. Keep it away from there." }, wins = { "", "The mast has come down." } },
      say = { "marrec", "Tyranids. Dozens of them, straight up the hill. What do they want with a mast?" } },
    { on = function(m) return count(m.thing("mast"), 420, "axis") > 3 and m.task("mast") end, say = { "pell", "They're going past our people to get at it. They don't want to eat. They want it quiet!" } },
    { on = { "left", "line", 50 }, say = {
      { "pell", "I have Calder. I'm telling them now: don't answer it. Whatever it says, don't answer it." },
      { "marrec", "So that's who has been calling." },
    } },
  },
  setup = function(m)
    local x, y = S.spot(m, HILL, 60)
    m.add_thing({ id = "mast", name = "The mast", side = "allied", x = x, y = y, r = 90, health = m.tune.mast })
  end,
  broken = function(m, t) if t.id == "mast" then m.count("mast", "down") end end,
  goals = function(m, side, goal)
    local t = side == "axis" and m.task("mast") and m.thing("mast")
    if not t or t.gone then return end
    local who = S.ids({ "swarm_north", "swarm_middle", "swarm_south" })
    goal({ id = "mast:swarm", x = t.x, y = t.y, r = 60, exact = true, act = "take", weight = 9, who = who })
  end,
  draw = function(m)
    local t = m.thing("mast")
    paint(0.06, 0.06, 0.06)
    g.circle("fill", t.x, t.y, 46)
    paint(0.34, 0.35, 0.33)
    g.circle("fill", t.x, t.y, 42)
    paint(0.14, 0.14, 0.14)
    g.setLineWidth(5)
    for i = 0, 3 do g.line(t.x, t.y, t.x + cos(i * 1.571 + 0.785) * 88, t.y + sin(i * 1.571 + 0.785) * 88) end
    if t.gone then
      paint(0.42, 0.43, 0.41)
      g.setLineWidth(9)
      g.line(t.x, t.y, t.x - 190, t.y + 70)
    else
      paint(0.56, 0.57, 0.54)
      g.setLineWidth(4)
      for i = 1, 3 do g.rectangle("line", t.x - 9 * i, t.y - 9 * i, 18 * i, 18 * i) end
      paint(1, 0.25, 0.15, 0.55 + 0.45 * sin(W.now() * 3))
      g.circle("fill", t.x, t.y, 7)
    end
    g.setLineWidth(1)
  end,
}

local book = {
  customs = customs, chain_lift = chain_lift, tank_farm = tank_farm, headcount = headcount, cold_kitchen = cold_kitchen,
  the_harbourmaster = the_harbourmaster, night_shift = night_shift, listening_post = listening_post,
}
for act = 2, 4 do for id, battle in pairs(W.file("lua/stories/battles/the_last_relay/act_" .. act .. ".lua") or {}) do book[id] = battle end end
return book
