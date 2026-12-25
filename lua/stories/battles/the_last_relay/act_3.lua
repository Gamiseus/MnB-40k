-- The third act of the Guard's story, both sides of the split. ../the_last_relay.lua puts the acts together. HOW.md says what a table can hold.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local K = W.file("lua/stories/battles/the_last_relay/kit.lua")
local g = love and love.graphics
local cos, sin, max, min, floor = math.cos, math.sin, math.max, math.min, math.floor
local paint, box = K.paint, K.box

-- The Courier. The beacon goes out before the last assault, and without it he can't land. -------------------------------------------------
local function landed(m) return m.over("allied", { "The courier has landed, and his orders are for your eyes only.", "" }) end
local the_courier = {
  told = {
    brief = { "marrec", "Inquisitor Sahansun doesn't trust the vox any more, so he's sending his orders with a courier. The courier's ship needs the beacon at Widow's Light, and the swarm would like to put it out. Keep it burning until he's down. I'd like to know what can't be said aloud." },
    win = { "marrec", "He's down, and he has gone again. He wouldn't stay for tea. I've read the orders alone, sitting down, and then I read them again. There's a little time before anybody else has to know. I'm going to use it." },
    loss = { "marrec", "The courier missed the island. His orders were read out over the vox instead, to everybody who had one switched on. So we'll be having this conversation with the whole regiment listening." },
  },
  strength = { 0.7, 1.4 },
  tune = { grace = 35, fuel = 2.5 },
  change = {
    keep = { text = "Don't lose the beacon.", loses = "You have lost the beacon, and the courier has crashed." },
    assaults = { text = "Beat off three assaults on the beacon.", wins = false },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "One light, one island, and one man who can't see in the dark. Keep it burning." },
      { "pell", "His pilot is asking whether we're real. He wants me to tell him something that isn't on the list." },
    } },
    { on = { "got", "assaults", 1 }, say = { "holt", "They went for the light and not for us. They have somebody who tells them what it's for." } },
    { id = "dark", on = { "got", "assaults", 2 }, run = function(m) m.own.dark = true end,
      add = { "work", id = "cable", seconds = 11, spots = { { 0.34, 0.24, name = "The cable has been bitten through" }, { 0.64, 0.78, name = "The cable has been bitten through" } },
        text = "The beacon is out. The cable has been bitten through in two places. Somebody has to mend both before the courier can land." },
      say = {
        { "quill", "The light's gone. It's the cable. It didn't break, Captain, something has chewed it." },
        { "The courier's pilot", "Widow's Light, I've lost you. I can go round twice more, and then I'm swimming.", "over the vox" },
      } },
    { on = { "done", "cable" }, run = function(m) m.own.dark = nil end, say = { { "quill", "Lit! Don't anybody ask what I joined it with." }, { "The courier's pilot", "I see you. Coming in now. Keep it like that.", "over the vox" } } },
    { id = "last", on = { "got", "assaults", 3 }, when = function() return W.story_battles and not (W.missions.task("cable") and W.missions.task("cable").state == "done") end,
      add = { "survive", id = "fuel", side = "axis", minutes = 2.5, least = 0, text = { false, "The courier is running out of fuel." }, wins = { "", "The courier has come down in the sea." } },
      say = { "The courier's pilot", "Last time round, Widow's Light. I can't see anything. I can't see anything at all.", "over the vox" } },
  },
  setup = function(m) m.zone("keep").name = "The beacon" end,
  tick = function(m)
    local t = m.task("cable")
    if m.task("assaults").got >= m.tune.assaults and t and t.state == "done" then landed(m) end
  end,
  draw = function(m)
    local z, on = m.zone("keep"), not m.own.dark
    K.box(z.x, z.y, 74, 74, 0.5, 0.48, 0.43)
    paint(0.14, 0.14, 0.14)
    g.circle("fill", z.x, z.y, 30)
    if on then
      K.glow(z.x, z.y, 280, 1, 0.9, 0.55)
      for i = 0, 1 do
        local a = W.now() * 0.9 + i * 3.1416
        paint(1, 0.92, 0.6, 0.16)
        g.polygon("fill", z.x, z.y, z.x + cos(a - 0.12) * 900, z.y + sin(a - 0.12) * 900, z.x + cos(a + 0.12) * 900, z.y + sin(a + 0.12) * 900)
      end
    end
    paint(on and 1 or 0.2, on and 0.95 or 0.18, on and 0.7 or 0.15)
    g.circle("fill", z.x, z.y, 18)
    for _, p in ipairs(m.task("cable") and m.task("cable").spots or {}) do
      g.setLineWidth(5)
      paint(0.08, 0.08, 0.08)
      g.line(p.x - 70, p.y + 14, p.x - (p.done and 0 or 14), p.y)
      g.line(p.x + (p.done and 0 or 14), p.y, p.x + 70, p.y - 14)
      g.setLineWidth(1)
      if not p.done and floor(W.now() * 6) % 3 == 0 then paint(0.7, 0.9, 1) g.circle("fill", p.x, p.y, 7) end
    end
  end,
}

-- Scorched Grain. Twelve silos, and somebody in two of them. ------------------------------------------------------------------------------
local SILOS = { { 0.2, 0.24 }, { 0.22, 0.76 }, { 0.34, 0.22 }, { 0.36, 0.78 }, { 0.46, 0.26 }, { 0.48, 0.74 }, { 0.58, 0.22 }, { 0.6, 0.78 }, { 0.7, 0.25 }, { 0.72, 0.75 }, { 0.82, 0.24 }, { 0.84, 0.76 } }
local scorched_grain = {
  told = {
    brief = { "marrec", "Twelve silos, with a year's harvest in them. The swarm could live on that for longer than any of us. The order says that it burns first. I've been hungry on this world, so I'd like somebody else to hold the torch. Do it properly, and look inside before you light anything." },
    win = { "marrec", "It burned all night. You could smell bread for twenty miles. Whoever was hiding in there is on the list, and they haven't said a word to us. I didn't expect them to." },
    loss = { "marrec", "They have the grain. All of that, and they have it anyway. At least the torch was only ours for an evening." },
  },
  own = true,
  strength = { 1, 0.95 },
  tune = { burn = 6, need = 7, enough = 6 },
  deal = { axis = { { 0.35, from = "third" }, { 0.25, at = 1.2 }, { 0.2, at = 2.6, from = { "north", 0.85, 0.95 } }, { 0.2, at = 4, from = { "south", 0.8, 0.92 } } } },
  tasks = {
    { "work", id = "burn", need = 7, seconds = 6, spots = SILOS, text = "Set fire to at least seven of the twelve silos before the swarm gets to them. Somebody has to stay at each for a moment. There may be people inside.",
      wins = "The harvest is burning, and the swarm won't get it." },
    { "survive", id = "time", side = "axis", minutes = 11, least = 0, text = { false, "The rest of the swarm is on its way." }, wins = { "", "The swarm is here, and most of the harvest is still there." } },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "Seven will do. More would be better. Start with the ones that they'll reach first." },
      { "holt", "Knock before you light it. That isn't in the order. I'm adding it." },
    } },
    { on = "start", when = { flag = "bridge_lost" }, say = { "pell", "They have the bridge at Harrow, Captain. They're half an hour away, and not a day." } },
    { on = { "got", "burn", 1 }, say = { "quill", "That's a year of bread. I've stolen from that silo. It feels rude to burn it." } },
    { on = function(m) return m.own.found == 1 end, say = { { "A farmhand", "Don't! Don't light it, there are children up here! We heard that you were burning everything." }, { "holt", "Not everything. Come down. Take your time, but take it quickly." } } },
    { on = function(m) return m.own.found == 2 end, say = { "A woman in the silo", "They told us that soldiers would come. They didn't say which kind." } },
    { on = function(m) return m.own.eaten end, say = { "pell", "There was somebody in that one. I could hear them, and then I couldn't." } },
    { on = { "left", "time", 60 }, say = { "marrec", "One more minute, and then we leave whatever is still standing." } },
  },
  setup = function(m)
    local own, rng, spots = m.own, W.rng("story"), m.task("burn").spots
    local theirs = {}
    own.found, own.how, own.people = 0, {}, { [rng(4) + 2] = true, [rng(4) + 7] = true }
    for i, p in ipairs(spots) do
      p.name = "Silo " .. i
      theirs[i] = { x = p.x, y = p.y }
    end
    m.count("rescued", 0)
    m.add("work", { id = "take", side = "axis", spots = theirs, seconds = 15, need = m.tune.enough, text = { false, "The swarm eats a silo empty in a quarter of a minute. When it has had six, there is nothing left to burn." },
      wins = { "", "The swarm has got the harvest." } })
  end,
  worked = function(m, t, i)
    local own, p = m.own, t.spots[i]
    if t.id == "burn" and own.people[i] then
      -- They come out first, and the silo has to be lit again.
      own.people[i], own.found = nil, own.found + 1
      p.done, p.got, t.got = nil, nil, t.got - 1
      m.count("rescued", own.found)
      K.civilians(m, "silo" .. i, 5, p, "People from silo " .. i, "edge")
      return m.say("There were people in it. The silo still has to be burnt")
    end
    if own.people[i] then own.eaten, own.people[i] = true, nil end
    m.task(t.id == "burn" and "take" or "burn").spots[i].done = true
    own.how[i] = t.id
    if t.id == "burn" then for k = 0, 4 do QM.Fire.start(p.x + cos(k * 1.26) * 40, p.y + sin(k * 1.26) * 34, { size = 8, time = 90 }) end end
  end,
  draw = function(m)
    for i, p in ipairs(m.task("burn").spots) do
      local how = m.own.how[i]
      paint(0.07, 0.07, 0.07)
      g.circle("fill", p.x, p.y - 52, 52)
      if how == "burn" then paint(0.17, 0.14, 0.12) elseif how == "take" then paint(0.26, 0.17, 0.22) else paint(0.66, 0.64, 0.58) end
      g.circle("fill", p.x, p.y - 52, 48)
      paint(0, 0, 0, 0.25)
      for k = 0, 7 do g.line(p.x, p.y - 52, p.x + cos(k * 0.785) * 48, p.y - 52 + sin(k * 0.785) * 48) end
      paint(0.4, 0.34, 0.24)
      g.circle("fill", p.x, p.y - 52, 12)
    end
  end,
}

-- Line Forty. The charges, and a tank that the line is still building. ------------------------------------------------------------------------
local line_forty = {
  told = {
    brief = { "marrec", "Line Forty has been building tanks since everybody left. Nobody told it to stop. The Orks have found out, and they drive off with whatever comes out at the end. We can't guard it, so blow it up. There's one more on the line. If you're at the end when it's finished, it's ours." },
    win = { "marrec", "The line has stopped. It said goodbye. It has a recorded message for that, with music. It's very quiet on Anvil now." },
    loss = { "marrec", "The Orks have the line, and it builds for them just as gladly. We'll be meeting its work until the end of this." },
  },
  strength = { 1.1, 0.9 },
  tune = { need = 2, tank = 4.5 },
  change = {
    blast = { text = "Blow up the production line. Set charges on it, and guard them until two have gone off.", wins = "Line Forty won't build anything any more.", loses = nil },
    time = { text = { false, "More Orks are on their way to the factory." }, wins = { "", "The rest of the Orks are here, and Line Forty is theirs." } },
  },
  zones = { { id = "exit", name = "The end of the line", at = { 0.78, 0.5, r = 220 }, owner = "axis", take = 10 } },
  tasks = {
    { "work", id = "tank", spots = {}, need = false, seconds = 1, text = "Hold the end of the line when the last tank is finished, and it's yours. If the Orks are there, it's theirs." },
  },
  moments = {
    { on = "start", say = {
      { "Line Forty", "Unit four thousand and eleven is being assembled. Please keep your hands inside the yellow line." },
      { "marrec", "It has been saying that for two months. Charges on the line, and somebody at the far end." },
    } },
    { id = "finished", on = function(m) return W.now() >= m.minutes(m.tune.tank) end, run = function(m)
      local z, ours = m.zone("exit"), m.zone("exit").owner == "allied"
      local v = m.park(ours and "allied" or "axis", ours and "rogal_dorn" or "looted_wagon", m.free(z.x, z.y + 60, 90))
      v.name = ours and "Unit 4011" or "Da New Wun"
      m.own.built = true
      m.count("kept", ours and 1 or 0)
      m.close(m.task("tank"), ours and "done" or "failed")
    end, say = { "Line Forty", "Unit four thousand and eleven is complete. Please collect it at the exit. Thank you for choosing Line Forty." } },
    { on = { "done", "tank" }, say = { "quill", "A Rogal Dorn. New. It still has the paper on the seats." } },
    { on = { "failed", "tank" }, say = { "quill", "They've driven it out. It took them four seconds to paint it red. I counted." } },
    { on = { "got", "blast", 1 }, say = { "Line Forty", "There has been an accident. Please report it to your supervisor. You have no supervisor." } },
  },
  setup = function(m) m.count("kept", 0) end,
  tick = function(m) if not m.own.built then m.count("kept", m.zone("exit").owner == "allied" and 1 or 0) end end,
  goals = function(m, side, goal)
    local z = m.zone("exit")
    if side == "axis" and not m.own.built then goal({ id = "zone:exit", x = z.x, y = z.y, r = z.r, act = z.owner == "axis" and "stand" or "take", weight = 1.5 }) end
  end,
  draw = function(m)
    local a, z = m.place("allied", "second"), m.zone("exit")
    for x = a.x - 420, z.x - 90, 60 do
      box(x, a.y - 6, 54, 34, 0.24, 0.25, 0.26)
      paint(0.62, 0.5, 0.14)
      g.rectangle("fill", x - 22 + (W.now() * 24) % 44, a.y - 20, 6, 28)
    end
    -- The last one, on its way to the end of the line.
    if m.own.built then return end
    local share = min(1, W.now() / m.minutes(m.tune.tank))
    local x = a.x + 300 + (z.x - a.x - 300) * share
    box(x, a.y - 6, 150, 92, 0.3, 0.34, 0.24)
    if share > 0.35 then for k = -1, 1, 2 do box(x, a.y - 6 + k * 46, 160, 18, 0.16, 0.16, 0.15) end end
    if share > 0.6 then paint(0.2, 0.23, 0.17) g.circle("fill", x - 10, a.y - 6, 34) end
    if share > 0.85 then box(x + 60, a.y - 6, 90, 12, 0.2, 0.23, 0.17) end
  end,
}

-- Commissar's Business. Whoever reaches him finds a man who has stopped fighting. --------------------------------------------------------------
local commissars_business = {
  told = {
    brief = { "marrec", "Major Edrik Renn has had the same orders as we have, and he said no. He's hiding three thousand factory workers in Slagside. The Inquisitor's people want him shot in front of his troops, and they want Holt to do it. I haven't told Holt that they asked for him by name. He knew." },
    win = { "marrec", "Renn put his gun on the table and gave us a report. He wrote it eleven years ago, about Lament, and he sent it to four offices. Nobody ever answered. It has everything in it. What happens to him is up to us, and I wish it weren't." },
    loss = { "marrec", "Renn is gone, and his report went with him. The people of Slagside have seen what we came for. They'll remember it whenever we're on Anvil." },
  },
  own = true,
  strength = { 1, 0.85 },
  deal = { axis = { { 0.3, from = "first" }, { 0.35, from = "second" }, { 0.35, from = "third" } } },
  tasks = {
    { "work", id = "door", spots = { { 0.88, 0.34, door = true, name = "Major Renn's office" } }, seconds = 7, r = 90, text = "Fight your way to Major Renn's office. Somebody has to get in there, with none of his soldiers near the door." },
    { "survive", id = "time", side = "axis", minutes = 12, least = 0, text = { false, "Renn is getting his workers out through the sewers, and he'll go with the last of them." }, wins = { "", "Major Renn has got away, and so has his report." } },
    { "work", id = "talk", spots = { { 0.44, 0.76, name = "Workers in the street" } }, seconds = 6, open = true, r = 150, text = "Some of the workers have built a barricade, and they've got a vox. Holt would like somebody to talk to them. It might save lives." },
  },
  people = {
    renn = { unit = "platoon_commander", at = { 0.88, 0.4 }, name = "Major Edrik Renn", group = "Major Renn", ally = true, hold = true, wait = true },
  },
  moments = {
    { on = "start", say = {
      { "Major Edrik Renn", "You've got the same paper as I have, Captain. Did you get to the second page? Most people stop at the first.", "over the vox" },
      { "holt", "He was at the academy a year above me. He used to lend me his notes." },
    } },
    { on = { "done", "talk" }, run = function(m)
      -- Those nearest to it have had enough.
      local p, near, best = m.task("talk").spots[1], nil, nil
      for _, group in ipairs(G.all("axis")) do
        local x, y = G.centre(group)
        local d = x and (x - p.x) ^ 2 + (y - p.y) ^ 2
        if d and group.kind ~= "vehicle" and (not best or d < best) then near, best = group, d end
      end
      if not near then return end
      K.go_home(m, near)
    end, say = {
      { "A shift leader", "We're not soldiers. He told us to stay behind the barricade, and that you'd be decent about it. Are you?" },
      { "A sergeant of Renn's", "Hold your fire here. I said hold it! I'm not shooting at people who stopped to ask.", "over the vox" },
    } },
    { id = "renn", on = { "done", "door" }, enter = "renn", run = function(m)
      m.close(m.task("time"), "failed")
      K.peace()
    end, say = {
      { "Major Edrik Renn", "Cease fire, all of you. It's all right. I said that it's all right." },
      { "Major Edrik Renn", "I was on Lament. I wrote this eleven years ago, and I've carried the copy ever since. You're the first people who've come to the door." },
      { "holt", "Edrik. They've sent me to shoot you." },
      { "Major Edrik Renn", "I know. I asked for somebody who would read it first." },
    } },
    { on = { "said", "renn" }, over = { "allied", { "You have Major Renn, and the report he wrote about Lament.", "" } } },
    { on = { "left", "time", 90 }, say = { "pell", "Most of the workers are out. He'll be going himself soon, Captain." } },
  },
  draw = function(m)
    local p, d = m.task("talk").spots[1], m.task("door").spots[1]
    for i = -3, 3 do box(p.x + 40, p.y + i * 30, 40, 26, 0.36 + i % 2 * 0.1, 0.28, 0.18) end
    m.crowd(p.x - 40, p.y, 16)
    box(d.x, d.y, 60, 30, 0.42, 0.28, 0.16)
  end,
}

-- Fire Ship. The engine room, what sleeps in it, and the man at the wheel. --------------------------------------------------------------------
local SLEEPS = { { 0.6, 0.2 }, { 0.72, 0.76 }, { 0.84, 0.3 } }
local fire_ship = {
  told = {
    brief = { "marrec", "The Mother of Splinters is drifting towards the docks, full of Orks. One of her engines works, so she can be steered into something. Take the engine room, and choose what. Somebody has to stay at the wheel until she hits it. I won't choose him for you, and I won't pretend that he'll come back." },
    win = { "marrec", "She came down like a mountain. Whatever the swarm had there, it hasn't any more. I've written to his family. I said that he was at the wheel, and that he was very steady. Both of those are true." },
    loss = { "marrec", "She's still drifting. She'll be at the docks when we are, with everybody on board awake and in a good mood." },
  },
  own = true,
  strength = { 1.1, 0.9 },
  tune = { wakes = 4 },
  deal = { axis = { { 0.4, from = "second" }, { 0.25, from = "first" }, { 0.35, call = "room" } } },
  zones = { { id = "room", name = "The engine room", at = { 0.66, 0.5, r = 270 }, owner = "axis", take = 14 } },
  people = {
    sleepers_1 = { unit = "genestealer", side = "axis", n = 5, at = SLEEPS[1], origin = "kraken", group = "Those who were asleep", scale = true, wait = true },
    sleepers_2 = { unit = "genestealer", side = "axis", n = 5, at = SLEEPS[2], origin = "kraken", group = "Those who were asleep", scale = true, wait = true },
    sleepers_3 = { unit = "genestealer", side = "axis", n = 5, at = SLEEPS[3], origin = "kraken", group = "Those who were asleep", scale = true, wait = true },
  },
  tasks = {
    { "hold", id = "room", zones = { "room" }, text = "Take the engine room." },
    { "survive", id = "time", side = "axis", minutes = 14, least = 0, text = { false, "The hulk is drifting towards the docks." }, wins = { "", "The hulk is too close to the docks to be steered anywhere else." } },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "The engine room is in the middle. Try not to break anything that hums." },
      { "quill", "There are things hanging from the ceiling in here, Captain. In bags. They're breathing." },
    } },
    { id = "room", on = { "done", "room" }, run = function(m)
      m.call("axis", "room", m.flank("allied", "north", 0.86, 0.98))
      local z, spots = m.zone("room"), {}
      m.own.places = {}
      for i, t in ipairs(S.facts().more and S.facts().more.targets or {}) do m.own.places[i], spots[i] = t.id, { name = "Steer for " .. t.name } end
      if not spots[1] then spots[1] = { name = "Steer away from the docks" } end
      for i, p in ipairs(spots) do p.x, p.y = m.free(z.x - 60 + (i - 1) * 130, z.y + (i - (#spots + 1) / 2) * 210) end
      m.add("work", { id = "wheel", spots = spots, need = 1, seconds = 14, open = true, r = 65,
        text = { "Choose where the hulk comes down, and send one soldier to that wheel by himself. When the course is set he stays on board, and he won't come back. The officers are needed at the docks.", false } })
      m.own.wake = W.now() + 20
    end, say = {
      { "quill", "Each of these wheels goes somewhere. I've read the labels. It's an old ship, and they were tidy people." },
      { "marrec", "Somebody has to stay with it. Ask who. Don't tell." },
    } },
    { id = "awake", on = function(m) return W.now() >= (m.own.wake or m.minutes(m.tune.wakes)) end, enter = { "sleepers_1", "sleepers_2", "sleepers_3" }, say = {
      { "pell", "The breathing has changed. All of it, at once." },
      { "holt", "They're awake. Get away from the walls!" },
    } },
    { id = "set", on = { "done", "wheel" }, say = {
      { "The man at the wheel", "Got it, sir. She pulls a bit to the left. It's all right. Go on, or you'll miss the boat." },
      { "marrec", "What's his name? Somebody tell me his name." },
    } },
  },
  worked = function(m, t, i)
    if t.id ~= "wheel" then return end
    local p, best, least = t.spots[i], nil, 1e9
    A.near(p.x, p.y, 65, function(s, d) if not s.wh.character and d < least then best, least = s, d end end, "allied")
    if not best then
      p.done, p.got, t.got = nil, nil, 0
      return m.say("One of the soldiers has to do it")
    end
    m.count("who", best.wh.roster)
    m.count("place", m.own.places[i])
    m.own.steers = best.id
    G.leave(best)
    local group = G.make("allied", "solo", best, { best })
    group.name, group.third = best.name .. ", at the wheel", true
    m.task("time").state = "failed"
    m.add("reach", { id = "boats", place = "edge", leaves = true, need = max(1, floor(m.fit("allied") / 3)), name = "The boats",
      text = { "Get a third of the others back to the boats at your own edge of the map. " .. best.name .. " stays.", false }, wins = { "The hulk is on its way down, with one man at the wheel.", "" } })
  end,
  -- A wheel takes one man. With more of them round it nothing has been decided yet.
  tick = function(m)
    for _, p in ipairs(m.task("wheel") and m.task("wheel").state == "open" and m.task("wheel").spots or {}) do if S.count(p, 65, "allied") ~= 1 then p.got = 0 end end
  end,
  -- The course is set, whoever is left.
  gone = function(m, side) if side == "allied" and m.own.steers then return "allied", { "The hulk is on its way down, and nobody got off it.", "" } end end,
  goals = function(m, side, goal)
    if side == "axis" and m.own.steers then goal({ id = "zone:room", x = m.zone("room").x, y = m.zone("room").y, r = 270, act = "take", weight = 2 }) end
  end,
  draw = function(m)
    local z = m.zone("room")
    for i = -1, 1, 2 do
      box(z.x - 170, z.y + i * 120, 180, 90, 0.28, 0.2, 0.15)
      paint(1, 0.45, 0.15, 0.35 + 0.25 * sin(W.now() * 4 + i))
      g.rectangle("fill", z.x - 245, z.y + i * 120 - 26, 150, 52)
    end
    for _, p in ipairs(m.task("wheel") and m.task("wheel").spots or {}) do
      g.setLineWidth(6)
      paint(0.62, 0.45, 0.2)
      g.circle("line", p.x, p.y, 30)
      for k = 0, 2 do local a = k * 1.047 + (p.done and 0.8 or 0) g.line(p.x - cos(a) * 38, p.y - sin(a) * 38, p.x + cos(a) * 38, p.y + sin(a) * 38) end
      g.setLineWidth(1)
    end
    for i, at in ipairs(SLEEPS) do
      local open = W.state.mission.story.fired.awake
      for k = 0, 4 do
        local x, y = m.along("allied", at[1]) + (k - 2) * 52, QM.Camera.height() * at[2] + k % 2 * 34
        local breath = open and 1 or 1 + 0.06 * sin(W.now() * 1.6 + i + k)
        paint(0.1, 0.07, 0.09)
        g.ellipse("fill", x, y, 25 * breath, 34 * breath)
        paint(open and 0.2 or 0.44, open and 0.12 or 0.26, open and 0.13 or 0.32)
        g.ellipse("fill", x, y, 21 * breath, 30 * breath)
        if open then paint(0.04, 0.02, 0.03) g.ellipse("fill", x, y, 7, 24) end
      end
    end
  end,
}

-- The Last Census. Five wards, and doctors who would rather not have them counted. ------------------------------------------------------------
local WARDS = { { 0.4, 0.24 }, { 0.42, 0.76 }, { 0.5, 0.36 }, { 0.58, 0.72 }, { 0.61, 0.24 } }
local WARD = {
  { "Doctor Imre Lask", "That's only linen. It's linen that coughs. All right. Four hundred." },
  { "toll", "The burns ward. They've put the beds in rows by how much each of them can sing." },
  { "A patient", "Is that a uniform? Is it our turn on the ship? I've packed." },
  { "Doctor Imre Lask", "Nobody in this one can be moved. That's what I told your regiment. I left out why." },
  { "A patient", "I'm number two thousand. The doctor said that I shouldn't mention it." },
}
local the_last_census = {
  told = {
    brief = { "marrec", "Command is going to shell every place that has people in it and can't be held, so that the swarm doesn't get them. Somebody has to count them first. That's us. Camp Mercy has reported that everybody left on the hospital ships. Go and see whether that's true. I hope that it is." },
    win = { "marrec", "Two thousand patients, and doctors who lied to the regiment because of them. I have a form here with one box on it. It says how many. Whatever I write in there, somebody will act on it." },
    loss = { "marrec", "The camp has been overrun, and I never sent in a number. So the form is empty, and so is the camp." },
  },
  own = true,
  strength = { 0.85, 1.15 },
  deal = {
    allied = { { 0.6, from = "second" }, { 0.4, from = "first" } },
    axis = { { 0.25 }, { 0.25, at = 1.6, from = { "north", 0.94, 1 } }, { 0.25, at = 3.4, from = { "south", 0.94, 1 } }, { 0.25, at = 5.2 } },
  },
  zones = { { id = "camp", name = "Camp Mercy", at = "second", owner = "allied", take = 15 } },
  tasks = {
    { "hold", id = "camp", zones = { "camp" }, grace = 40, text = "Don't lose the camp while you're counting.", loses = "The camp has been overrun." },
    { "work", id = "count", spots = WARDS, seconds = 24, text = "Count the people in the five wards. Somebody has to stay in each for a while, with no enemy near." },
  },
  moments = {
    { on = "start", say = {
      { "Doctor Imre Lask", "As we reported, everybody has left. You're welcome to look at the empty beds. From here, if you don't mind." },
      { "marrec", "There's soup on that stove for two thousand people, Doctor." },
    } },
    { on = { "got", "count", 1 }, say = WARD[1] }, { on = { "got", "count", 2 }, say = WARD[2] }, { on = { "got", "count", 3 }, say = WARD[3] }, { on = { "got", "count", 4 }, say = WARD[4] },
    { id = "counted", on = { "done", "count" }, say = { WARD[5], { "holt", "The form only has room for a number. I looked for another box. There isn't one." } } },
    { on = { "said", "counted" }, over = { "allied", { "You have counted everybody in Camp Mercy.", "" } } },
    { on = { "minute", 4 }, say = { "Doctor Imre Lask", "If they ask you how many we were, you might say that you couldn't find the light switch." } },
  },
  setup = function(m) for i, p in ipairs(m.task("count").spots) do p.name = "Ward " .. i end end,
  draw = function(m)
    for i, p in ipairs(m.task("count").spots) do
      box(p.x, p.y - 70, 200, 78, 0.78, 0.76, 0.66)
      paint(0.6, 0.58, 0.5)
      g.rectangle("fill", p.x - 100, p.y - 73, 200, 5)
      paint(0.68, 0.16, 0.13)
      g.rectangle("fill", p.x - 6, p.y - 98, 12, 44)
      g.rectangle("fill", p.x - 22, p.y - 82, 44, 12)
      if p.done then m.crowd(p.x, p.y - 8, 10 + i) end
    end
  end,
}

-- Deserters' Road. The people behind you are your own regiment. ------------------------------------------------------------------------------
local deserters_road = {
  told = {
    brief = { "marrec", "They've sent a company of the 812th to arrest us. I know its captain. I was at her wedding. They've caught up with us on Kettle Trail. Get down the road and out of their reach, and keep your heads down. Keep your barrels down too. They've got families on our list." },
    win = { "marrec", "We're away. What they write in their report depends on how many of them can still hold a pen. I'll find out tonight, and then I'll either sleep or I won't." },
    loss = { "marrec", "They have half of us, and they're still on the road behind the rest. And they've told Bram to be ready for us. He won't like that, but he'll do it properly." },
  },
  tune = { home = 0.5 },
  strength = { 0.9, 1.1 },
  change = { home = { text = "Bring at least half of your army back to your own edge of the map. Your own regiment is behind you, and it will try to cut you off.", wins = "Most of you have got away.", loses = "Too few of you have got away." } },
  tasks = {
    { "work", id = "own", side = "axis", spots = {}, need = 10, seconds = 1, text = { false, "They are following orders. If ten of them die, nobody will report that you were never here." } },
    { "work", id = "trees", spots = { { 0.42, 0.42, name = "A tree that's nearly down" } }, seconds = 7, open = true, r = 90, text = "There's a tree over the road that's nearly down. Finish the job, and it'll hold them up for a while without hurting anybody." },
  },
  moments = {
    { on = "start", say = {
      { "Captain Orsa Vane, Third Company", "Ysolde, I have an order here with your name on it. Please stop, so that I don't have to run.", "over the vox" },
      { "marrec", "You were never any good at running, Orsa. Everybody, down the road. Shoot over their heads if you have to shoot." },
    } },
    { on = { "minute", 1.8 }, when = function() return K.dead("axis") < 4 end, run = function(m)
      -- One of their groups thinks better of it.
      for _, group in ipairs(G.all("axis")) do
        if group.kind ~= "vehicle" and #G.men(group) >= 3 then
          return K.go_home(m, group)
        end
      end
    end, say = { "A sergeant of Third Company", "We've got a jam. All of us. All at the same time. It's the damp.", "over the vox" } },
    { on = { "done", "trees" }, run = function(m)
      local p = m.task("trees").spots[1]
      for _, group in ipairs(G.all("axis")) do
        local x = G.centre(group)
        if x and x > p.x then
          G.stop(group)
          group.still = W.now() + 28
        end
      end
    end, say = { "quill", "Timber. I've always wanted to say that. It isn't even my tree." } },
    { on = { "got", "own", 5 }, say = { "holt", "That's five of ours. Aim at the ground, all of you. I'll shoot the next one of you who doesn't, and I've never said that before." } },
    { on = { "done", "own" }, say = { "marrec", "Ten. Then there's no way back from this one. Keep moving." } },
  },
  setup = function(m) m.count("killed", 0) end,
  tick = function(m)
    local n = K.dead("axis")
    m.count("killed", n)
    m.task("own").got = min(n, 10)
  end,
  draw = function(m)
    local p = m.task("trees").spots[1]
    g.push()
    g.translate(p.x, p.y)
    g.rotate(p.done and 1.45 or 0.25)
    box(0, 0, 300, 26, 0.3, 0.22, 0.14)
    paint(0.16, 0.27, 0.13)
    for i = 0, 6 do g.circle("fill", 120 + i % 3 * 28, (i - 3) * 17, 30) end
    g.pop()
  end,
}

-- The Walking Wounded. As fast as the slowest, unless somebody carries him. --------------------------------------------------------------------
local the_walking_wounded = {
  told = {
    brief = { "marrec", "There are still two thousand patients in Camp Mercy, and now Command knows it. The camp will be shelled from orbit before the swarm gets there. The landing field is on the other side of the jungle. Everybody walks at the speed of the slowest one. Give him an arm." },
    win = { "marrec", "All two thousand, and the last one was carried in by a doctor who had been told to lie down himself. Forty of them have asked for a lasgun. I said yes to those who could stand while they asked." },
    loss = { "marrec", "Half of them. The others were too slow. That's all it was. They weren't lost, and nobody forgot them. They were only slow." },
  },
  own = true,
  strength = { 0.8, 1 },
  tune = { carries = 6, near = 230, shells = 3, creep = 21 },
  deal = { axis = { { 0.3, from = { "north", 0.4, 0.5 } }, { 0.25, at = 1.4, from = { "south", 0.5, 0.62 } }, { 0.25, at = 3, from = "far" }, { 0.2, at = 4.5, from = { "north", 0.75, 0.88 } } } },
  people = {
    patients = { unit = "conscript", n = 18, at = { 0.06, 0.5 }, group = "Patients of Camp Mercy", name = "Doctor Imre Lask", ally = true, hold = true },
  },
  tasks = {
    { "escort", id = "patients", who = { "patients" }, need = 9, place = { 0.8, 0.5, r = 260 }, leaves = true, all = true, alone = true, name = "The landing field", them = "The patients",
      text = "Bring the patients through the jungle to the landing field. They walk by themselves while your soldiers are near. With six soldiers right beside them, those who can't walk are carried, and everybody is faster.",
      wins = "The patients of Camp Mercy are at the landing field.", loses = "Most of the patients were too slow." },
  },
  moments = {
    { on = "start", say = {
      { "Doctor Imre Lask", "They can all walk. I've had them practising. Some of them can even do it twice." },
      { "marrec", "Get in among them, and give somebody your shoulder. The jungle can wait its turn." },
    } },
    { on = function(m) return m.own.carried end, say = { "A patient", "You can put me down whenever you like, son. I'm only heavy because of the leg, and it isn't even mine." } },
    { id = "shells", on = function(m) return W.now() >= m.minutes(m.tune.shells) end, run = function(m) m.own.creep = m.along("allied", -0.06) end, add = {
      "work", id = "fire", side = "axis", spots = {}, need = false, seconds = 1, text = { false, "The ships in orbit have begun to shell the camp, and the shells are coming closer behind you." },
    }, say = {
      { "pell", "They've opened fire, Captain! From orbit. They're starting with the camp and working outwards." },
      { "Doctor Imre Lask", "That was my surgery. It had a very good lamp in it. Keep walking, everybody, don't look." },
    } },
    { on = function(m) for _, s in ipairs(m.people(m.task("patients"))) do if m.share_of("allied", s.x) > 0.5 then return true end end end, say = { "A patient", "Are those engines? I can hear engines. I can walk to that." } },
  },
  setup = function(m) K.unarmed("patients") end,
  tick = function(m, dt)
    local own, list = m.own, m.people(m.task("patients"))
    if not list[1] then return end
    local x, y = 0, 0
    for _, s in ipairs(list) do x, y = x + s.x / #list, y + s.y / #list end
    own.carried = S.count({ x = x, y = y }, m.tune.near, "allied") >= m.tune.carries
    for _, s in ipairs(list) do
      if own.carried then QM.Buffs.remove(s, W.id("worn_out")) elseif not QM.Buffs.has(s, W.id("worn_out")) then QM.Buffs.give(s, W.id("worn_out"), { time = "lasting" }) end
    end
    if not own.creep then return end
    own.creep = own.creep + m.tune.creep * dt
    if W.now() < (own.shell or 0) then return end
    local rng = W.rng("missions")
    own.shell = W.now() + 1.5 + rng(3)
    W.cards.kit.drop("axis", 2.2, "card_basilisk", own.creep - rng(420), 80 + rng(QM.Camera.height() - 160))
  end,
  draw = function(m)
    local p, own = m.task("patients").place, m.own
    if own.creep then paint(1, 0.3, 0.12, 0.1) g.rectangle("fill", -200, 0, own.creep + 200, QM.Camera.height()) end
    for i = 0, 7 do paint(1, 0.85, 0.4, 0.4 + 0.4 * sin(W.now() * 4 + i)) g.circle("fill", p.x + cos(i * 0.785) * 250, p.y + sin(i * 0.785) * 250, 8) end
    box(p.x, p.y, 210, 96, 0.4, 0.42, 0.36)
    box(p.x - 90, p.y, 24, 130, 0.3, 0.32, 0.27)
    box(p.x + 40, p.y, 44, 40, 0.2, 0.26, 0.3)
  end,
}

-- Borrowed Ship. Nobody has to be hurt, if nobody rings the bell. ------------------------------------------------------------------------------
local borrowed_ship = {
  told = {
    brief = { "marrec", "The Navy shoots at whatever leaves the docks without its codes. One of its own transports is filling up at the Fuel Ring, and the codes are on board. Quill says we'd only be borrowing it. The crew haven't done anything to us, so nobody touches them. And please, nobody ring the bell." },
    win = { "marrec", "We have a ship, and we have the codes. The crew are playing cards with Quill. I've told them not to. The Navy believes that we're the laundry." },
    loss = { "marrec", "We have the ship, and an empty safe. Her captain wiped the codes while we were on the stairs. He was very polite about it. So the Navy will be shooting at us, and I can't say that they weren't warned." },
  },
  own = true,
  strength = { 0.7, 0.8 },
  tune = { wipes = 3 },
  deal = { axis = { { 0.3, from = "second" }, { 0.25, from = "first" }, { 0.45, call = "alarm" } } },
  people = {
    crew = { unit = "conscript", n = 4, at = { 0.72, 0.42 }, name = "Boatswain Tull", group = "The ship's crew", ally = true, hold = true, wait = true },
    captain = { unit = "platoon_commander", at = { 0.86, 0.5 }, name = "Captain Ferrand Aske", group = "Captain Aske", ally = true, hold = true, wait = true },
  },
  tasks = {
    { "sneak", id = "unseen", text = "Nobody knows that you're on board. Stay out of the armsmen's sight, and don't shoot." },
    { "work", id = "safe", spots = { { 0.86, 0.5, name = "The bridge, and the safe with the codes" } }, seconds = 9, r = 90, text = "Get to the ship's bridge and open the safe before the codes are wiped. Don't hurt the crew.", wins = "You have the ship, and the Navy's codes." },
    { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "The ship will soon be full, and then she leaves." }, wins = { "", "The ship has been fuelled, and her captain has wiped the codes." } },
  },
  moments = {
    { on = "start", say = {
      { "quill", "Two armsmen on the ramp, some more inside, and one bell. The bell's the one to worry about." },
      { "marrec", "The crew are in the hold, unarmed. If somebody bumps into them, he says good evening." },
    } },
    { id = "alarm", on = { "failed", "unseen" }, call = { "axis", "alarm" }, add = {
      "survive", id = "wipe", side = "axis", minutes = 5, least = 0, text = { false, "The alarm has been raised, and the captain is wiping the codes." }, wins = { "", "You have the ship, but the captain has wiped the codes." },
    }, say = {
      { "Captain Ferrand Aske", "This is the captain. We're being robbed, I think. Armsmen to the ramp, please. I'll be a moment, there are rather a lot of codes.", "over the loudhailers" },
      { "marrec", "That was the bell. Straight for the bridge, before he finds the last page!" },
    } },
    { on = function(m) return m.own.hurt end, say = { "Boatswain Tull", "He was only the cook! He wasn't even on duty!" } },
    { on = { "near", { 0.72, 0.42 }, 420, "allied" }, enter = "crew", say = { { "Boatswain Tull", "We're not armed, and we're not paid enough. The bridge is up there. You didn't hear it from me." }, { "quill", "Lovely ship. Do you play cards?" } } },
  },
  tick = function(m)
    local n = 0
    K.unarmed("crew")
    for _, id in ipairs(S.ids("crew")) do local s = A.by_id(id) if s and A.fit(s) then n = n + 1 end end
    if n < #S.ids("crew") and not m.own.hurt then
      m.own.hurt = true
      -- Somebody screams, and that's as good as a bell.
      if m.task("unseen").state == "open" then m.close(m.task("unseen"), "failed") end
    end
    if m.unaware("axis") then m.patrol("axis") end
  end,
  draw = function(m)
    local p = m.task("safe").spots[1]
    box(p.x, p.y - 62, 220, 44, 0.24, 0.28, 0.33)
    for i = -3, 3 do paint(0.4, 0.7 + i % 2 * 0.2, 0.9) g.rectangle("fill", p.x + i * 28 - 9, p.y - 70, 18, 14) end
    box(p.x + 78, p.y, 40, 40, 0.4, 0.4, 0.36)
    paint(0.85, 0.75, 0.3)
    g.circle("line", p.x + 78, p.y, 11)
  end,
}

-- Old Friends. The man inside has known the one outside since they were at school. ---------------------------------------------------------------
local old_friends = {
  told = {
    brief = { "marrec", "The prison ships have a gate of their own at the docks, and nobody has thought of closing it. The people from the other worlds can use it, if we have Wardens' Keep. Bram Okoro has been ordered to hold the Keep. Against us. He knows everything that I'm going to do, because I learned half of it from him." },
    win = { "marrec", "Bram opened the gate himself. He said that he'd been ordered to hold it against all enemies, and that he'd looked, and couldn't find one. He's coming with us, and so are eight of his." },
    loss = { "marrec", "Bram held it. He was always the better one at that. So everybody from the other worlds has to go through Gate Seven, past the Navy, in the dark, with their children." },
  },
  strength = { 1.3, 0.8 },
  deal = { axis = { { 0.45, from = "objective_b" }, { 0.3, from = "third" }, { 0.25, call = "gate" } } },
  change = {
    gate = { text = "Break through the wall at one of its two gates. Blasts are quickest, but anyone who stands at a gate undisturbed can do it. Fourth Platoon knows how you do things." },
    time = { text = { false, "The rest of the regiment is on its way to the Keep." }, wins = { "", "The rest of the regiment is here, and the Keep is closed." } },
  },
  people = {
    okoro = { unit = "okoro", side = "axis", at = { 0.54, 0.5 }, with = { { "cadian", 8 } }, group = "Fourth Platoon" },
  },
  moments = {
    { on = "start", say = {
      { "okoro", "Ysolde. I've been told to shoot you. I'd rather that you went home.", "over the vox" },
      { "marrec", "I haven't got one, Bram. I've got forty thousand people who haven't got one either." },
      { "okoro", "Then you'd better come and take it. I'm not allowed to give it to you.", "over the vox" },
    } },
    { id = "knows", on = function(m) return m.thing("gate1").breaking or m.thing("gate2").breaking or m.thing("gate1").health < 700 or m.thing("gate2").health < 700 end, run = function(m)
      local north = m.thing("gate1").health <= m.thing("gate2").health
      m.call("axis", "gate", m.flank("allied", north and "north" or "south", 0.36, 0.46))
    end, say = { "okoro", "She'll try one gate and mean it. She never could do a feint. Everybody to that gate!", "to his own people" } },
    { id = "friends", on = { "done", "gate" }, when = { flag = "okoro_remembers" }, run = K.peace, say = {
      { "okoro", "That's the wall. Well, I've held it, and now there isn't one. Cease fire! I said cease fire!" },
      { "okoro", "You came down that lift when I asked you to. I'm not going to shoot at somebody who did that." },
    } },
    { on = { "said", "friends" }, over = { "allied", { "Okoro has opened the gate himself.", "" } } },
    { on = { "done", "gate" }, when = { no_flag = "okoro_remembers" }, say = {
      { "okoro", "She's in. Back to the Keep, and make it cost something. Not too much." },
      { "marrec", "He asked me for help with that lift, and I sent him a letter. He's still got it, I expect." },
    } },
    { on = { "down", "okoro" }, say = { "marrec", "Bram! Medic, over there. Not ours, his! It doesn't matter whose!" } },
  },
  setup = function(m) m.zone("keep").name = "Wardens' Keep" end,
}

-- The Lit Window. Three voices ask for help, and one of them can answer a question. ---------------------------------------------------------------
local WINDOWS = { { 0.56, 0.2 }, { 0.7, 0.78 }, { 0.84, 0.3 } }
local the_lit_window = {
  told = {
    brief = { "marrec", "There's a call from Lament that's different every day. Yesterday it complained about the weather, and the weather was right. The copies can't do that. So there's a person. She must have been there for eleven years. Go and knock, and before you go in, ask her something." },
    win = { "marrec", "Her name is Mira Tesk. She was on the third ship. She has been alone for eleven years, with one window, and it never came in, because it was still learning from her. She asked me who I was. Then she asked me what I'd had for breakfast. That's how you tell, she says." },
    loss = { "marrec", "It had learned enough from her. We heard it happen. Pell was in the middle of asking her about her sister. He won't take the headset off, and I haven't ordered him to." },
  },
  own = true,
  strength = { 1, 0.8 },
  tune = { trap = 6 },
  deal = { axis = { { 0.3, from = "second" }, { 0.3, from = "first" }, { 0.4, call = "door" } } },
  tasks = {
    { "sneak", id = "unseen", text = "The swarm listens to her and doesn't know about you. If it notices you, it won't need her any longer." },
    { "work", id = "ask", spots = { { 0.56, 0.2, door = true, name = "A voice" }, { 0.7, 0.78, door = true, name = "A voice" }, { 0.84, 0.3, door = true, name = "A voice" } }, need = false, seconds = 6, r = 80,
      text = "Three voices are calling for help. Two of them are copies. Go to a door and ask something that a copy can't have heard before." },
    { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "The swarm has nearly learned enough from her." }, wins = { "", "The swarm had learned enough from Mira Tesk." } },
  },
  moments = {
    { on = "start", say = {
      { "pell", "There are three of them on the vox, Captain, with the same voice. They're all asking who's there." },
      { "marrec", "Two of them are asking because she did. Knock, and ask what the weather's like." },
    } },
    { id = "noticed", on = { "failed", "unseen" }, add = { "survive", id = "learned", side = "axis", minutes = 4.5, least = 0, text = { false, "The swarm knows that you've come for her, and it's looking for her door." }, wins = { "", "The swarm has got to Mira Tesk before you." } }, say = {
      { "holt", "They've stopped listening. They're moving. All of them, the same way!" },
    } },
    { on = function(m) return m.own.fakes == 1 end, say = { { "A voice behind the door", "What's the weather like? What's the weather like? Who's there? What's the weather like?" }, { "quill", "That isn't an answer. Get back from the door. Get back!" } } },
    { on = function(m) return m.own.fakes == 2 end, say = { "A voice behind the door", "Get back from the door. Get back!" } },
    { id = "found", on = function(m) return m.own.found end, call = { "axis", "door", { "north", 0.9, 1 } }, say = {
      { "Mira Tesk", "It's going to rain. My knee says so. What did you have for breakfast?" },
      { "pell", "Dry biscuit, and something that Quill said was ham." },
      { "Mira Tesk", "Then you're people. Nobody would make that up. Wait, I have to turn the lamp off. I've never turned it off." },
    } },
    { on = function(m) return m.task("tesk") and m.task("tesk").who end, run = function(m) m.close(m.task("time"), "failed") if m.task("learned") then m.close(m.task("learned"), "failed") end end, say = {
      { "Mira Tesk", "Don't talk to it. Ask it things. It hates that." },
    } },
  },
  setup = function(m) m.own.right, m.own.fakes = W.rng("story")(3), 0 end,
  worked = function(m, t, i)
    if t.id ~= "ask" then return end
    local own, p = m.own, t.spots[i]
    if i ~= own.right then
      own.fakes = own.fakes + 1
      K.come(m, { x = p.x + 90, y = p.y + 60 }, { { "genestealer", floor(m.tune.trap * 0.7) } })
      if m.task("unseen").state == "open" then m.close(m.task("unseen"), "failed") end
      return
    end
    own.found = true
    m.close(t, "done")
    m.add("rescue", { id = "tesk", x = p.x, y = p.y, units = { { "vox_operator", 1 } }, need = 1, seconds = 5, place = "edge", leaves = true, name = "Your edge of the map", them = "Mira Tesk",
      text = { "Wait for Mira Tesk to come out, and get her off your own edge of the map, alive.", false }, wins = { "Mira Tesk is out of Lament.", "" }, loses = { "", "Mira Tesk is dead." } })
  end,
  freed = function(m, t)
    local s = A.by_id(t.who[1])
    s.name = "Mira Tesk"
    G.of(s).name = s.name
    s.health, s.maxHealth = s.maxHealth * 1.6, s.maxHealth * 1.6          -- eleven years there
    for _, p in ipairs(W.state.battle.people) do if p.id == s.id then p.name = s.name end end
  end,
  tick = function(m) if m.unaware("axis") then m.patrol("axis") end end,
  goals = function(m, side, goal)
    local t, p = m.task("learned"), m.task("ask").spots[m.own.right]
    if side == "axis" and t and t.state == "open" then goal({ id = "her", x = p.x, y = p.y, r = 260, act = "stand", weight = 4 }) end
  end,
  draw = function(m)
    for i, p in ipairs(m.task("ask").spots) do
      local lit = i == m.own.right and not (m.task("tesk") and m.task("tesk").who)
      box(p.x, p.y - 30, 44, 40, lit and 1 or 0.09, lit and 0.8 or 0.09, lit and 0.4 or 0.1)
      paint(0.2, 0.17, 0.13)
      g.line(p.x, p.y - 50, p.x, p.y - 10)
      g.line(p.x - 22, p.y - 30, p.x + 22, p.y - 30)
      -- The light can be seen from close by only.
      if lit and S.count(p, 520, "allied") > 0 then K.glow(p.x, p.y - 20, 190, 1, 0.78, 0.4) end
    end
  end,
}

-- What Lament Was. Six towers, and everybody whose voice is in them. ----------------------------------------------------------------------------
local TOWERS = { { 0.32, 0.24 }, { 0.42, 0.76 }, { 0.55, 0.22 }, { 0.64, 0.78 }, { 0.78, 0.26 }, { 0.88, 0.72 } }
local CHORUS = {
  { { "The call", "This is, this is, this is. Alive. Please. Is anybody." }, { "pell", "It's clearer. I thought that it would be quieter, and it's clearer." } },
  { { "The call", "This is the Merciful Hand. This is the Sworn Word. This is Little Aldate. We have. We have. Please." }, { "marrec", "Those are ships' names. They're all in there, one behind the other." } },
  { { "Many voices", "My name is Hanne Vould. My name is Tomas Reyk, I'm nine. My name is Sister Ilse. My name is Joss. My name is" }, { "holt", "They aren't calling for help. They're saying who they are." } },
  { { "The last voice", "My name is Corin Pell. I'm a vox-corporal. It might snow, sir." }, { "pell", "That's me. That's the newest one. It stops when somebody talks to it, Captain. Did you hear? It stopped to listen." } },
}
local what_lament_was = {
  told = {
    brief = { "marrec", "Everything we've found points to Lament. The towers there have been sending the first call for eleven years. There are six, and they've grown out of the ground. Pull down four of them, and listen while you do it. If you want it to stop, this is where you'll hear how." },
    win = { "marrec", "It was all of them. Everybody it ever ate, saying their names. And it stops when somebody talks to it, because it wants to learn. So somebody has to sit at a transmitter and keep it talking. I know who's going to offer. I'm trying to think of a reason to say no." },
    loss = { "marrec", "The towers are still standing, and we still don't know how to make them stop. We'll have to find out at the docks, with the ships waiting. I'd hoped for a better classroom." },
  },
  own = true,
  strength = { 1, 0.8 },
  tune = { seen = 620, health = 260 },
  deal = { axis = { { 0.25, from = "second" }, { 0.2, from = "first" }, { 0.2, from = "third" }, { 0.12, call = "fall1" }, { 0.12, call = "fall2" }, { 0.11, call = "fall3" } } },
  tasks = {
    { "survive", id = "time", side = "axis", minutes = 14, least = 0, text = { false, "Everything on Lament is on its way here." }, wins = { "", "There are too many of them, and the towers are still calling." } },
  },
  moments = {
    { on = "start", when = { flag = "lament_survivors" }, say = {
      { "An old man from Block Omega", "I've drawn you where they are. I see them every night. The nearest one stands where the school was." },
      { "marrec", "Thank you. Stay with the boat." },
    } },
    { on = "start", when = { no_flag = "lament_survivors" }, say = {
      { "marrec", "Nobody can tell us where they are. They hum, so listen for them." },
      { "pell", "There's one to the north. I don't hear it. I can taste it, Captain." },
    } },
    { on = { "got", "towers", 1 }, say = CHORUS[1] }, { on = { "got", "towers", 2 }, say = CHORUS[2] }, { on = { "got", "towers", 3 }, say = CHORUS[3] },
    { id = "last", on = { "got", "towers", 4 }, run = function(m) m.close(m.task("time"), "failed") end, say = CHORUS[4] },
    { on = { "said", "last" }, over = { "allied", { "Four of the towers are down, and you know how to make the call stop.", "" } } },
  },
  setup = function(m)
    local own, known = m.own, S.facts().flags.lament_survivors
    own.towers = {}
    for i, at in ipairs(TOWERS) do
      local x, y = S.spot(m, at, 90)
      own.towers[i] = "tower" .. i
      m.add_thing({ id = own.towers[i], name = "Tower", side = "axis", x = x, y = y, r = 130, health = m.tune.health })
    end
    m.add("destroy", { id = "towers", things = known and { unpack(own.towers) } or {}, need = 4,
      text = { known and "Destroy four of the six towers. The survivors of Lament have drawn you a map. Blasts are quickest, but anyone who stands at one undisturbed can do it."
        or "Find six towers, and destroy four of them. Blasts are quickest, but anyone who stands at one undisturbed can do it.", false } })
  end,
  tick = function(m)
    local list = m.task("towers").things
    for _, id in ipairs(m.own.towers) do
      local t, known = m.thing(id), false
      for _, k in ipairs(list) do known = known or k == id end
      if not known and (t.gone or S.count(t, m.tune.seen, "allied") > 0) then
        list[#list + 1] = id
        if not t.gone then m.say("There is one of the towers") end
      end
    end
  end,
  broken = function(m, t)
    local n = 0
    for _, id in ipairs(m.own.towers) do if m.thing(id).gone then n = n + 1 end end
    if n < 4 then m.call("axis", "fall" .. n, m.flank("allied", t.y < QM.Camera.height() / 2 and "south" or "north", min(0.9, m.share_of("allied", t.x) + 0.05), min(0.98, m.share_of("allied", t.x) + 0.18))) end
    QM.Fire.start(t.x, t.y, { size = 5, time = 30 })
  end,
  goals = function(m, side, goal)
    if side ~= "axis" then return end
    for _, id in ipairs(m.own.towers) do
      local t = m.thing(id)
      if not t.gone and S.count(t, 700, "allied") > 0 then goal({ id = "thing:" .. id, x = t.x, y = t.y, r = 160, act = "stand", weight = 3 }) end
    end
  end,
  draw = function(m)
    local list = m.task("towers").things
    for i, id in ipairs(m.own.towers) do
      local t, known = m.thing(id), false
      for _, k in ipairs(list) do known = known or k == id end
      if known then
        for k = 0, 6 do
          paint(0.16, 0.1, 0.14)
          local a = k * 0.898 + i
          g.polygon("fill", t.x + cos(a - 0.2) * 36, t.y + sin(a - 0.2) * 36, t.x + cos(a) * 104, t.y + sin(a) * 82, t.x + cos(a + 0.2) * 36, t.y + sin(a + 0.2) * 36)
        end
        for r = 3, 1, -1 do paint(t.gone and 0.12 or 0.26 + r * 0.05, t.gone and 0.1 or 0.15, t.gone and 0.1 or 0.24) g.circle("fill", t.x, t.y, 17 * r) end
        if not t.gone then
          for k = 0, 2 do
            local r = (W.now() * 90 + k * 110) % 330
            paint(0.8, 0.5, 0.9, 0.35 * (1 - r / 330))
            g.circle("line", t.x, t.y, r)
          end
        end
      end
    end
  end,
}

return {
  the_courier = the_courier, scorched_grain = scorched_grain, line_forty = line_forty, commissars_business = commissars_business, fire_ship = fire_ship,
  the_last_census = the_last_census, deserters_road = deserters_road, the_walking_wounded = the_walking_wounded, borrowed_ship = borrowed_ship,
  old_friends = old_friends, the_lit_window = the_lit_window, what_lament_was = what_lament_was,
}
