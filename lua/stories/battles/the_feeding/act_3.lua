-- The third act of the Tyranids' story, both sides of its split. kit: what the_feeding.lua shares.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local cos, sin, max, min = math.cos, math.sin, math.max, math.min

return function(kit)
  local paint, NOTES = kit.paint, kit.notes

  -- Threshold. The engine deck, before anybody on the bridge knows that there is something on board. ------------------------------------------------
  local STEAM = { round = 14, warns = 3, blows = 3, wide = 120, hurts = 14 }
  local function steam(m)
    local at = W.now() % STEAM.round
    return m.along("allied", 0.63), at > STEAM.round - STEAM.blows, at > STEAM.round - STEAM.blows - STEAM.warns
  end
  local threshold = {
    told = {
      brief = "The mining city is on its way to the landing field with forty thousand people on board. Its lower decks are dark, and only the engine crew ever goes there. There's room for all of you. Get in while it's moving, and take the engine deck before anybody can go upstairs and tell the others.",
      win = { NOTES, "They're inside Crawler City, and the people on the upper decks don't know. I watched it drive past, all lit up, with music. I have a vox, and I know the frequency. I've been holding the thing in my hand for an hour now. I tell myself that I want to see what they'll do." },
      loss = { NOTES, "The engine crew found them. There's fighting on every deck of the city, and one can hear it from here. It isn't hiding any more. I wrote down the time, and then I noticed that I'd written 'we'." },
    },
    tune = { sooner = 90 },
    change = { decks = { text = "Fight your way through the lower decks to the engines, one deck after the other.", wins = "The engine deck is yours, and nobody upstairs knows." }, time = { text = { false, "At the end of the watch the next crew comes down." }, wins = { "", "The next watch has come down, and it has seen you." } } },
    people = { boy = { unit = "conscript", side = "axis", at = { 0.62, 0.3 }, name = "The oiler's boy", hold = true, wait = true } },
    moments = {
      { on = "start", say = {
        { "Engine master Dray", "All engines full. We'll be at the landing field by morning, and then I'm never going to be warm again." },
        { "The oiler's boy", "Master Dray, there's something in the bilge. It's looking at me. It's got a lot of." },
      } },
      { id = "runs", on = { "zone", "first", "allied" }, enter = "boy", add = { "escort", id = "runs", side = "axis", who = "boy", place = "edge", leaves = true, alone = "always", name = "The stairs", them = "The oiler's boy", text = { false, "The oiler's boy is running for the stairs to tell the bridge. Stop him." } },
        say = { "Engine master Dray", "Run, boy. Up to the bridge, all nine flights. Tell them that it isn't a leak." } },
      { on = { "done", "runs" }, troops = { "axis", { { unit = "cadian", n = 8, leader = "sergeant" }, { unit = "cadian", n = 8, leader = "sergeant" } } }, run = function(m)
        local t = m.task("time")
        t.seconds = max(t.got + 45, t.seconds - m.tune.sooner)
      end, say = { "The bridge", "The boy says what? Send the marines down. And somebody turn off the music." } },
      { on = { "failed", "runs" }, say = { "Engine master Dray", "Boy? Did you get there? Boy?" } },
      { on = { "zone", "second", "allied" }, say = { "Engine master Dray", "They've got the boilers. Open the valves, blow the whole deck through. I don't care who's on it!" } },
    },
    setup = function(m)
      m.zone("first").name, m.zone("second").name, m.zone("third").name = "The bilge deck", "The boiler deck", "The engine deck"
      m.own.air_again = 1e9                  -- a deck of the city has holes enough. It has steam in place of that
    end,
    tick = function(m, dt)
      local x, on = steam(m)
      if not on then return end
      for _, side in ipairs({ "allied", "axis" }) do
        for _, s in ipairs(m.within(side, { box = { x - STEAM.wide, 0, x + STEAM.wide, QM.Camera.height() } })) do A.hurt(s, STEAM.hurts * dt, { kind = "gas" }) end
      end
    end,
    draw = function(m)
      local x, on, warns = steam(m)
      paint(0.3, 0.28, 0.25, 0.8)
      for y = 40, QM.Camera.height(), 120 do g.rectangle("fill", x - STEAM.wide, y, STEAM.wide * 2, 12) end
      if on then
        for i = 0, 40 do
          paint(0.92, 0.92, 0.9, 0.16)
          g.circle("fill", x + sin(i * 7 + W.now() * 3) * STEAM.wide, (i * 71 + W.now() * 90) % QM.Camera.height(), 46)
        end
      elseif warns then
        paint(1, 0.5, 0.15, 0.25 + 0.2 * sin(W.now() * 12))
        g.rectangle("fill", x - STEAM.wide, 0, STEAM.wide * 2, QM.Camera.height())
      end
    end,
  }

  -- The Crawler Falls. Slow it, and then somebody has to turn the wheel. ------------------------------------------------------------------------------
  local ENGINES = { "engine1", "engine2", "engine3", "engine4" }
  local the_crawler_falls = {
    told = {
      brief = "Half of the city is eaten. The other half has got hold of the wheel, and is driving back into the desert, where there are no ships and nothing else to eat. The landing field is still next to it. Break the engines that drive the tracks, get to the wheel, and lay the city down across the field.",
      win = { NOTES, "The city fell on the landing field at dusk. It took eleven minutes to lie down. I'm on the move. I'll write more when I've found water." },
      loss = { NOTES, "The city got away, with twenty thousand on it. They've warned everybody. I had to burn the tent. Short of paper." },
    },
    own = true, strength = { 1, 0.75 },
    tune = { longer = 55 },
    deal = { axis = { { 0.3, from = "first" }, { 0.25, from = "second" }, { 0.2, from = "third" }, { 0.25, call = "wheel" } } },
    things = {
      { id = "engine1", name = "Track engine", side = "axis", at = { 0.28, 0.24 }, room = 90, r = 120, health = 420 }, { id = "engine2", name = "Track engine", side = "axis", at = { 0.44, 0.78 }, room = 90, r = 120, health = 420 },
      { id = "engine3", name = "Track engine", side = "axis", at = { 0.6, 0.24 }, room = 90, r = 120, health = 420 }, { id = "engine4", name = "Track engine", side = "axis", at = { 0.76, 0.78 }, room = 90, r = 120, health = 420 },
    },
    tasks = {
      { "destroy", id = "engines", things = ENGINES, need = 3, text = "Break three of the four track engines. Each of them makes the city slower, and gives you more time." },
      { "survive", id = "time", side = "axis", minutes = 11, least = 0, text = { false, "The city is out of reach of the landing field." }, wins = { "", "The city is back in the desert, with half of its people, and they are telling everybody." } },
    },
    moments = {
      { on = "start", say = {
        { "Driver Kess", "I've got the wheel. I've never driven anything bigger than a loader, but it's got a wheel, and I've got it." },
        { "A foreman", "South, Kess. Into the sand. They can have the lower decks, as long as they're stuck with them." },
      } },
      { on = { "got", "engines", 1 }, say = { "Driver Kess", "She's pulling to the left. That's one of the tracks gone. I can hold her." } },
      { on = { "got", "engines", 2 }, say = { "Driver Kess", "Two gone. I can see the landing field. There are soldiers on it, waving. They think that we're coming to fetch them." } },
      { on = { "done", "engines" }, call = { "axis", "wheel", nil, 8 }, add = { "work", id = "wheel", spots = { { 0.92, 0.46, name = "The wheel" } }, seconds = 11, r = 90, text = "The city hardly moves any more. Get to the wheel and turn it, before they mend an engine.",
        wins = "The city has come down across the landing field, and nothing flies from there any more." }, say = { { "A foreman", "They're coming up the stairs. Everybody to the bridge! Kess, whatever happens, don't turn right." }, { "Driver Kess", "Which one is right?" } } },
    },
    broken = function(m, t)
      if m.task("time") and t.id:find("^engine") then m.task("time").seconds = m.task("time").seconds + m.tune.longer end
    end,
    draw = function(m)
      for i, id in ipairs(ENGINES) do
        local t = m.thing(id)
        kit.box(t.x, t.y, 130, 84, 0.34, 0.3, 0.26)
        local turn = t.gone and 0.4 or W.now() * (2.5 - 0.5 * m.task("engines").got) + i
        for k = -1, 1, 2 do
          paint(0.12, 0.11, 0.1)
          g.circle("fill", t.x + k * 34, t.y, 28)
          paint(t.gone and 0.2 or 0.6, t.gone and 0.18 or 0.44, 0.18)
          g.setLineWidth(6)
          for n = 0, 2 do g.line(t.x + k * 34 - cos(turn + n * 1.047) * 24, t.y - sin(turn + n * 1.047) * 24, t.x + k * 34 + cos(turn + n * 1.047) * 24, t.y + sin(turn + n * 1.047) * 24) end
        end
        g.setLineWidth(1)
      end
      local x, y = m.along("allied", 0.92), QM.Camera.height() * 0.46
      paint(0.5, 0.36, 0.2)
      g.setLineWidth(8)
      g.circle("line", x, y, 40)
      for n = 0, 3 do g.line(x, y, x + cos(n * 1.571 + sin(W.now() * 0.6)) * 58, y + sin(n * 1.571 + sin(W.now() * 0.6)) * 58) end
      g.setLineWidth(1)
    end,
  }

  -- Drink the Sea. There is something larger than you under the ice. ------------------------------------------------------------------------------------
  local drink_the_sea = {
    told = {
      brief = "The doors of the docks are made for ships, and your monsters are too small for them. Under the ice of Whitewake lives the largest animal in three systems. It has never been hungry for long, because the whalers feed it by accident. Put meat in the water, and when it comes up, eat it.",
      win = { NOTES, "The whalers had a name for it, and a song. It took the swarm until morning. The big ones are bigger now. I've had to leave the good microscope behind." },
      loss = { NOTES, "It came up through the ice and ate until it was full, and it's following them along the coast. For once, somebody else is taking the notes. Moved camp twice." },
    },
    own = true, strength = { 1, 0.6 },
    tune = { health = 2600, comes = 7, minutes = 14 },
    deal = { axis = { { 0.4, from = "second" }, { 0.35, from = "third" }, { 0.25, at = 4 } } },
    tasks = {
      { "work", id = "bait", need = 2, seconds = 9, r = 90, spots = { { 0.34, 0.62, name = "A hole in the ice" }, { 0.52, 0.34, name = "A hole in the ice" }, { 0.7, 0.62, name = "A hole in the ice" } }, text = "Drop meat into two of the three holes in the ice. The whalers are guarding them." },
      { "survive", id = "time", side = "axis", minutes = 14, least = 0, text = { false, "The current closes the holes before long." }, wins = { "", "The animal has had enough, and it follows your trail along the coast." } },
    },
    moments = {
      { on = "start", say = { { "A whaler", "Keep off the thin bits, and don't drop anything. If the Old Lady gets the taste of it, she comes up for the rest." } } },
      { on = { "got", "bait", 1 }, say = { "A whaler", "They're feeding her. Oh, you stupid creatures. You don't feed her. You never feed her." } },
      { id = "up", on = function(m) return m.own.baited and kit.since(m.own.baited) > m.tune.comes end, run = function(m)
        local p = m.task("bait").spots[2]
        local s = A.spawn("ice_leviathan", "axis", p.x, p.y, { name = "The Old Lady", arrive = "ground" })
        if not s then return end
        -- An animal of a campaign, as in campaign_battle/field.lua: it goes for whoever is closest, whoever that is.
        s.wh.wild = "beast"
        s.maxHealth = m.tune.health * max(0.6, m.size / 600)
        s.health, m.own.beast, m.own.dives = s.maxHealth, s.id, 0
        W.state.mission.story.people.beast = { s.id }
        S.task(m, { "kill", id = "beast", who = "beast", text = "Kill the animal and eat it. It goes for whoever is nearest, the whalers too, and dives when it is hurt.", wins = "The largest animal in three systems is dead, and it feeds you for weeks." })
      end, say = { "A whaler", "There she is. God-Emperor, there she is! Off the ice, everybody off the ice!" } },
      { on = function(m) return m.own.dives == 1 end, say = { "A whaler", "She's gone under. Watch the other holes!" } },
    },
    done = function(m, t) if t.id == "bait" then m.own.baited = W.now() end end,
    tick = function(m)
      local s = m.own.beast and A.by_id(m.own.beast)
      if not s or not A.fit(s) then return end
      local does = Creatures.busy(s)
      if does == "surface" then m.own.beast_at = { x = s.x, y = s.y, at = W.now() } end
      if does == "burrow" or s.creature.zone == "below" or m.own.dives > 1 or s.health > s.maxHealth * (0.66 - 0.33 * m.own.dives) then return end
      -- It comes up again at the hole that is furthest away.
      local far
      for _, p in ipairs(m.task("bait").spots) do if not far or kit.apart(p, s) > kit.apart(far, s) then far = p end end
      if does and not Creatures.stop(s) then return end
      if Creatures.act(s, "burrow", far.x, far.y, nil, { go = true }) then m.own.dives = m.own.dives + 1 end
    end,
    draw = function(m)
      for i, p in ipairs(m.task("bait").spots) do
        paint(0.8, 0.88, 0.94)
        for k = 1, 9 do g.circle("fill", p.x + cos(k * 0.7) * 84, p.y + sin(k * 0.7) * 60, 20) end
        paint(0.04, 0.12, 0.2)
        g.ellipse("fill", p.x, p.y, 84, 58)
        paint(p.done and 0.42 or 0.12, p.done and 0.1 or 0.26, p.done and 0.12 or 0.36, 0.8)
        g.ellipse("fill", p.x + sin(W.now() + i) * 10, p.y, 58, 36)
      end
      local b = m.own.beast_at
      local k = b and kit.since(b.at) or 9
      if k < 2 then for i = 1, 14 do
        paint(0.85, 0.94, 1, 0.7 * (1 - k / 2))
        g.circle("fill", b.x + cos(i * 0.45) * (40 + k * 130), b.y + sin(i * 0.45) * (30 + k * 90), 24 - k * 9)
      end end
    end,
  }

  -- Iron Is Food. The vehicles come off the line one after another, and each wreck is a lesson. ----------------------------------------------------------------
  local LINE = { "scout_sentinel", "chimera", "armoured_sentinel", "chimera", "scout_sentinel", "leman_russ", "armoured_sentinel", "chimera" }
  local iron_is_food = {
    told = {
      brief = "The doors of the docks are thick steel, and your acid needs a day for them. It has to become stronger, and for that it needs something to practise on. In the foundry on Anvil Secundus vehicles roll off the line with their engines warm. Break them, and feed on the wrecks until the acid is good enough.",
      win = { NOTES, "They ate four vehicles and then the rails they came on. Orrin's people say that the floor is still melting. They'll go through anything now. I've counted what's between them and me, and it's canvas." },
      loss = { NOTES, "The foundry held. Orrin sent me a splinter of claw as a present, in a box, with a receipt. It's the only thing I've unpacked." },
    },
    own = true, strength = { 0.6, 0.6 },
    tune = { every = 62, most = 3, acid = 26, reach = 130, pours = 3, fills = 35, ladle = 210 },
    deal = { axis = { { 0.4, from = "second" }, { 0.35, from = "third" }, { 0.25, at = 5 } } },
    tasks = {
      { "work", id = "feed", need = 4, seconds = 11, r = 130, spots = {}, text = "Break the vehicles as they come off the line, and feed on four of the wrecks. Somebody has to stay at a wreck, with no enemy near.", wins = "The new acid goes through everything that it touches." },
      { "work", id = "ladle", spots = { { 0.46, 0.22, name = "The crane" } }, seconds = 5, r = 85, need = false, text = "Whoever pulls the chain of the crane tips a ladle of molten iron over the end of the line." },
      { "survive", id = "time", side = "axis", minutes = 14, least = 0, text = { false, "Then Orrin shuts the line down." }, wins = { "", "Orrin has shut the line down, and there is nothing left to feed on." } },
    },
    moments = {
      { on = "start", say = {
        { "Magos Orrin", "Organisms in the foundry. How interesting. The line keeps running. I want to see what they do to the hulls." },
      } },
      { on = { "got", "feed", 1 }, say = { "Magos Orrin", "It isn't destroying the metal. It's tasting it. I have had assistants who understood less." } },
      { id = "acid", on = { "got", "feed", 2 }, say = { "Magos Orrin", "The secretion has changed. Hull plates are failing on contact. Note the time. Note my excitement." }, run = function(m)
        m.own.acid = true
        m.say("Your creatures' acid eats into every vehicle near them")
      end },
      { on = { "got", "feed", 3 }, say = { "Magos Orrin", "Enough. This is no longer an experiment. It is a meal." } },
    },
    setup = function(m)
      m.own.next, m.own.made, m.own.cars, m.own.tipped = 0, 0, {}, 0
    end,
    worked = function(m, t, i)
      if t.id ~= "ladle" then return end
      local x, y = m.along("allied", 0.7), m.place("allied", "road").y
      m.own.tipped = m.own.tipped + 1
      kit.boom(x, y, 30)
      for _, v in ipairs(player.deployedVehicles) do if v.wh and v.dead ~= 1 and kit.apart(v, { x = x, y = y }) < m.tune.ladle then W.vehicles.hurt(v, 6000, { kind = "blast", x = x, y = y }) end end
      if m.own.tipped >= m.tune.pours then return end
      m.own.full = W.now() + m.tune.fills
    end,
    tick = function(m, dt)
      local own, there, n = m.own, {}, 0
      for _, v in ipairs(player.deployedVehicles) do
        if v.wh and v.faction == "axis" and v.dead ~= 1 and not v.wh.disabled then
          there[v.id], n = v, n + 1
          own.cars[v.id] = { x = v.x, y = v.y }
        end
      end
      for id, at in pairs(own.cars) do
        if not there[id] then
          own.cars[id] = nil
          table.insert(m.task("feed").spots, { x = at.x, y = at.y, name = "A wreck" })
        end
      end
      if own.acid then
        for _, v in pairs(there) do if kit.count(v, m.tune.reach, "allied") > 0 then W.vehicles.hurt(v, m.tune.acid * dt, { kind = "melee" }) end end
      end
      if own.full and W.now() > own.full then
        local p = m.task("ladle").spots[1]
        own.full = nil
        table.insert(m.task("ladle").spots, { x = p.x, y = p.y, name = p.name })
      end
      if W.now() < own.next or n >= m.tune.most then return end
      own.next, own.made = W.now() + m.tune.every, own.made + 1
      local x, y = m.free(m.along("allied", 0.86), m.place("allied", "road").y, 90)
      m.park("axis", LINE[(own.made - 1) % #LINE + 1], x, y)
    end,
    draw = function(m)
      local x, y = m.along("allied", 0.7), m.place("allied", "road").y
      kit.ring(x, y, m.tune.ladle, 1, 0.5, 0.15, 0.5)
      paint(0.9, 0.36, 0.08, 0.55 + 0.2 * sin(W.now() * 3))
      g.ellipse("fill", x, y - 96, 44, 26)
      paint(0.2, 0.18, 0.17)
      g.setLineWidth(8)
      g.ellipse("line", x, y - 96, 46, 28)
      g.setLineWidth(1)
    end,
  }

  -- Break the Basilica. Every choir that falls silent, and your creatures hear you a little better. ------------------------------------------------------------
  local CHOIRS = { "choir1", "choir2", "choir3" }
  local break_the_basilica = {
    told = {
      brief = "In the basilica they sing, day and night, and while they do, the small ones can't hear the large ones. Other places have heard that it helps, and will start singing too. A commissar has come to guard the pilgrims, with a few soldiers. Make it quiet. Three choirs first, and then the nave.",
      win = { NOTES, "The basilica is silent. I'd got used to it. Commissar Holt was still singing when they reached him, I'm told, and badly. Must move before dark." },
      loss = { NOTES, "They're still singing. People have started on Vesper as well, and on the ships. I caught myself humming it. I don't believe in it. I stopped, and the thing outside my tent came one step closer." },
    },
    own = true, strength = { 1, 0.75 },
    tune = { sung = 0.5, back = 0.12 },
    deal = { axis = { { 0.35, from = "second" }, { 0.35, from = "third" }, { 0.3, call = "nave" } } },
    zones = { { id = "nave", name = "The nave", at = "third", owner = "axis", take = 18, locked = true, note = "they are singing" } },
    things = {
      { id = "choir1", name = "The pilgrims' choir", side = "axis", at = { 0.36, 0.26 }, room = 80, r = 120, health = 300 }, { id = "choir2", name = "The children's choir", side = "axis", at = { 0.48, 0.8 }, room = 80, r = 120, health = 300 },
      { id = "choir3", name = "The bell ringers", side = "axis", at = { 0.62, 0.3 }, room = 80, r = 120, health = 300 },
    },
    people = {
      holt = { unit = "holt", side = "axis", at = { 0.8, 0.5 }, with = { { "cadian", 8 }, { "ministorum_priest", 1 } }, group = "Commissar Holt's soldiers" },
    },
    tasks = {
      { "destroy", id = "choirs", things = CHOIRS, text = "Silence the three choirs. While they sing, synapse reaches only half as far, and every one that falls silent gives you some of it back." },
      { "survive", id = "time", side = "axis", minutes = 15, least = 0, text = { false, "More pilgrims are on their way, and this time they have guns." }, wins = { "", "More pilgrims have come, and they are all singing." } },
    },
    moments = {
      { on = "start", say = {
        { "holt", "I've been told to hold this place with eleven soldiers and four thousand people who can't shoot. So you'll sing. Loudly, please." },
        { "A pilgrim", "What if we don't know the words, Commissar?" },
        { "holt", "Nobody does after the second verse. It has never made any difference." },
      } },
      { on = { "got", "choirs", 1 }, say = { "holt", "I can hear that one of the choirs has stopped. The rest of you will be louder. That's an order." } },
      { on = { "done", "choirs" }, call = { "axis", "nave", nil, 8 }, run = function(m)
        m.zone("nave").locked, m.zone("nave").note = nil, nil
      end, add = { "hold", id = "nave", zones = { "nave" }, text = "Take the nave. The last of them are there, with the commissar.", wins = "Nobody sings on Saint Orlan's Rest any more." }, say = {
        { "holt", "Then it's us. I ought to tell you that I can't sing." },
        { "A pilgrim", "It doesn't matter, Commissar. Go on. We'll join in." },
      } },
      { on = { "down", "holt" }, say = { "A pilgrim", "He's down. Don't stop. Don't anybody stop!" } },
    },
    tick = function(m) m.own.sung = m.tune.sung + m.tune.back * m.task("choirs").got end,
    goals = function(m, side, goal)
      local s = side == "axis" and S.who("holt")
      if s then goal({ id = "holt", x = m.zone("nave").x, y = m.zone("nave").y, r = 200, act = "stand", weight = 6, who = { s.id } }) end
    end,
    draw = function(m)
      local function notes(x, y, n)
        for i = 1, n do
          local rise = (W.now() * 0.35 + i / n) % 1
          paint(1, 0.86, 0.45, 0.8 * (1 - rise))
          local nx, ny = x + sin(i * 2.1 + rise * 3) * 60, y - 20 - rise * 130
          g.ellipse("fill", nx, ny, 7, 5)
          g.rectangle("fill", nx + 5, ny - 22, 2, 22)
        end
      end
      for i, id in ipairs(CHOIRS) do
        local t = m.thing(id)
        paint(0.24, 0.2, 0.18)
        g.rectangle("fill", t.x - 80, t.y - 44, 160, 100)
        if not t.gone then
          m.crowd(t.x, t.y, i == 2 and 12 or 18)
          notes(t.x, t.y, 6)
        end
      end
      local z = m.zone("nave")
      if z.owner == "axis" then
        m.crowd(z.x + 120, z.y - 40, 30)
        notes(z.x + 120, z.y - 40, 8)
      end
    end,
  }

  -- Nothing Left to Burn. A fire goes out when enough of them lie on it. ----------------------------------------------------------------------------------------
  local nothing_left_to_burn = {
    told = {
      brief = "The Guard burn whatever they can't hold. The flare field is on fire from one side to the other, and the launch pads are behind it. There are gaps, and they're watching them. A fire goes out when enough small bodies lie on it. You have small bodies.",
      win = { NOTES, "They put the fire out with themselves. They queued for it. I'm writing this on the back of a ration card. I've thought about whom I'd do that for, and the list is short." },
      loss = { NOTES, "The flare field is still burning, and they've gone the long way round. So have I. Boots nearly through." },
    },
    tune = { needs = 3, room = 175 },
    tasks = { { "work", id = "smother", spots = {}, need = false, seconds = 3, r = 120, open = true, text = "Where small creatures throw themselves on the fire, it goes out and leaves another gap. Each of these places takes three of them." } },
    moments = {
      { on = "start", say = { "A captain of engineers", "Every valve open, every ditch lit. Nothing alive walks through that. Watch the gaps, and the day's over." } },
      { on = { "got", "smother", 1 }, say = { "A captain of engineers", "It's going out over there. Why is it going out? What are they lying down for?" } },
    },
    setup = function(m)
      local over = m.own.over
      for i = 1, #over.ys - 1 do table.insert(m.task("smother").spots, { x = over.x0 - 50, y = (over.ys[i] + over.ys[i + 1]) / 2, name = "The fire" }) end
    end,
    worked = function(m, t, i)
      if t.id ~= "smother" then return end
      local p, small = t.spots[i], {}
      A.near(p.x, p.y, 260, function(s) if (A.unit(s).cost or 99) <= 6 and not s.wh.character then small[#small + 1] = s end return #small >= m.tune.needs end, "allied")
      if #small < m.tune.needs then
        p.done, p.got, t.got = nil, 0, t.got - 1
        return m.say("There aren't enough small creatures there")
      end
      local over = m.own.over
      for k, s in ipairs(small) do
        s.x = over.x0 + k * 90
        QM.Damage.kill(s, { kind = "fire" })
      end
      for x = over.x0, over.x1 + 60, 90 do QM.Fire.out(x, p.y, m.tune.room) end
      over.ys[#over.ys + 1] = p.y
      m.count("smothered", t.got)
      m.say("There is another gap in the fire")
    end,
  }

  -- Passenger. Out, wait, and in again, and the numbers have to be right. ------------------------------------------------------------------------------------------
  local passenger = {
    told = {
      brief = "The city has stopped at Last Pump for water. While it stands, the crew goes through the lower decks with lamps. Leave before they come, lie in the dunes while they look, and be back on board before it drives on. They count their people afterwards, so nobody may be missing. Not one.",
      win = { NOTES, "The crew of Crawler City checked every deck at Last Pump, and signed for it. I stood on a dune with my glasses. Behind them, one after the other and in good order, the swarm climbed back on board. The last one stopped and pulled the hatch shut. I've known officers who'd have forgotten. In the evening I drew it, twice, and I kept the second one." },
      loss = { NOTES, "They found them at Last Pump. The people of the city are searching it plank by plank, with hammers. I've listened to it all night. It's a dreadful noise, and I kept hoping that they'd missed one." },
    },
    own = true, strength = { 1, 0.4 },
    tune = { out = 2.3, check = 2, back = 3, wide = 170, home = 260 },
    deal = { axis = { { 0.5, from = "third" }, { 0.5, from = "second" } } },
    people = { inspectors = { unit = "sergeant", side = "axis", at = { 0.16, 0.5 }, with = { { "conscript", 6 } }, name = "The deck inspector", group = "The deck inspection", walks = true, hold = true, wait = true } },
    tasks = {
      { "sneak", id = "unseen", text = "Don't be seen, and don't harm anybody. The crew counts its people afterwards.", loses = { "", "They have found you, and now they are searching the whole city." } },
    },
    moments = {
      { on = "start", say = { { "The deck inspector", "Water stop. You've got two minutes to finish your tea. Then we do the lower decks, and we do them properly this time." } } },
      { id = "check", on = function(m) return W.now() > m.minutes(m.tune.out) end, enter = "inspectors", run = function(m)
        m.own.phase = "check"
        m.close(m.task("leave"), "done")
        if m.within("allied", { box = { -500, 0, m.along("allied", 0.1), QM.Camera.height() } })[1] then m.close(m.task("unseen"), "failed") return end
        S.send(m, "inspectors", { 0.02, 0.3 })
        m.add("survive", { id = "wait", seconds = m.minutes(m.tune.check), least = 0, text = { "Stay in the dunes until they have finished. Whoever lies there can't be seen.", false } })
      end, say = { "The deck inspector", "Lamps on. Look behind things. If it's got more legs than you, don't pick it up." } },
      { id = "half", on = { "after", "check", 45 }, send = { "inspectors", { 0.02, 0.75 } }, say = { "The deck inspector", "Deck two, nothing. A smell, but there's always been a smell. Write 'a smell'." } },
      { id = "back", on = { "done", "wait" }, send = { "inspectors", { 0.3, 0.5 } }, run = function(m)
        m.own.phase = "back"
        m.add("reach", { id = "back", place = { x = m.own.home.x, y = m.own.home.y, r = m.tune.home }, need = math.ceil(m.brought("allied") * 0.5), seconds = 3, name = "The hatch",
          text = { "They have finished. Get half of your creatures back to the hatch before the city drives on.", false }, wins = { "You are on board again, and nobody has noticed anything.", "" } })
        m.add("survive", { id = "drives", side = "axis", seconds = m.minutes(m.tune.back), least = 0, text = { false, "The city drives on." }, wins = { "", "The city has driven on without you." } })
      end, say = { "The deck inspector", "All decks clear. Count everybody, then get back up here. We'll be off in a few minutes." } },
    },
    setup = function(m)
      m.own.home, m.own.dunes, m.own.phase = { x = m.along("allied", 0.0), y = QM.Camera.height() * 0.5 }, kit.spots(m, { { 0.3, 0.22 }, { 0.4, 0.8 }, { 0.5, 0.36 } }), "out"
      m.add("work", { id = "leave", spots = {}, need = false, seconds = 1, text = { "Get everybody out of the city and into the dunes, before the inspection begins.", false } })
    end,
    tick = function(m)
      m.patrol("axis")
      kit.hide(m, m.own.dunes, m.tune.wide)
      local n = m.fit("axis")
      if m.task("unseen").state == "open" and n < (m.own.crew or 0) then
        return m.over("axis", { "", "One of the crew is missing, and now they are searching the whole city." })
      end
      m.own.crew = n
    end,
    draw = function(m)
      local h = m.own.home
      paint(0.05, 0.05, 0.05)
      g.rectangle("fill", h.x - 1400, 40, 1130, QM.Camera.height() - 80)
      paint(0.34, 0.31, 0.27)
      g.rectangle("fill", h.x - 1400, 48, 1122, QM.Camera.height() - 96)
      for i = 0, 14 do
        paint(1, 0.86, 0.5, 0.7)
        g.rectangle("fill", h.x - 330, 90 + i * 135, 14, 24)
      end
      paint(m.own.phase == "back" and 0.5 or 0.3, m.own.phase == "back" and 0.9 or 0.3, 0.4, 0.8)
      g.rectangle("fill", h.x - 290, h.y - 70, 18, 140)
      kit.ring(h.x, h.y, m.tune.home, 0.9, 0.8, 0.5, 0.5)
      for _, p in ipairs(m.own.dunes) do
        for i = 3, 0, -1 do
          paint(0.6 + i * 0.05, 0.48 + i * 0.045, 0.28 + i * 0.03, 0.5)
          g.ellipse("fill", p.x + i * 9, p.y - i * 7, m.tune.wide * (1 - i * 0.17), m.tune.wide * 0.62 * (1 - i * 0.17))
        end
      end
    end,
  }

  -- The Man Who Opened the Gate. He has to look, and he has to want to. ------------------------------------------------------------------------------------------
  local ROOMS = { { 0.56, 0.26 }, { 0.7, 0.7 }, { 0.8, 0.3 }, { 0.62, 0.5 } }
  local the_man_who_opened_the_gate = {
    told = {
      brief = "One warden on Bridle has the key to the gate for prison ships. He has a daughter, and no ticket for her, so he thinks about that gate every night. A Broodlord can put a thought into a man's head if it looks him in the eye. It's half there already. Don't frighten him, and don't hurt him.",
      win = { NOTES, "Warden Halloran has left his gate open. His daughter is on the list of the next prison ship, and so is a crate that nobody has weighed. I've read his letter to her. It's a good letter. Only the last line is odd: he writes that they have such kind eyes. I went to bed, and I got up again to see whether I had shut my tent." },
      loss = { NOTES, "Warden Halloran locked his gate, threw the key in the furnace and asked to be put in a cell. He won't say what he saw. He asked me whether I dream of it too. I told him no. It was the first time that I've lied in this inquiry, as far as I know." },
    },
    own = true, strength = { 1, 0.7 },
    tune = { stays = 26, walks = 46, runs = 74, scared = 230 },
    people = { broodlord = { unit = "broodlord", at = { 0.02, 0.5 }, name = "The Broodlord", group = "The Broodlord" } },
    tasks = {
      { "sneak", id = "unseen", text = "Don't let the guards see you, or the warden locks the gate for good." },
      { "work", id = "gaze", who = "broodlord", spots = { { 0.56, 0.26, name = "Warden Halloran" } }, seconds = 18, r = 175, open = true, text = "Get the Broodlord close enough to Warden Halloran to look him in the eye for some seconds. Any other creature near him would frighten him.",
        wins = "He will leave the gate open, and he thinks that it was his own idea." },
      { "survive", id = "alive", who = "broodlord", least = 1, loses = { "", "The Broodlord is dead, and the warden has come to his senses." } },
      { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "His shift ends." }, wins = { "", "The warden's shift is over, and he has gone home to his daughter." } },
    },
    moments = {
      { on = "start", say = {
        { "Warden Halloran", "Ines, I've asked again. They say next week. They've been saying next week since the harvest.", "to a picture on his desk" },
      } },
      { on = function(m) return (m.task("gaze").spots[1].got or 0) > 1 end, say = { "Warden Halloran", "Is somebody there? No. No, stay. I don't mind. You've got her mother's eyes." } },
      { on = function(m) return (m.task("gaze").spots[1].got or 0) > 7 end, say = { "Warden Halloran", "It would only take a minute. I'd leave it on the latch. Who would it hurt?" } },
      { on = function(m) return m.own.scared end, say = { "Warden Halloran", "No. No, no, no. What was I thinking? The gate. I have to lock the gate!" } },
    },
    setup = function(m)
      m.own.rooms, m.own.room, m.own.till = kit.spots(m, ROOMS), 1, W.now() + m.tune.stays
      m.own.gate = kit.spots(m, { { 0.95, 0.5 } })[1]
      local p, r = m.task("gaze").spots[1], m.own.rooms[1]
      p.x, p.y = r.x, r.y
    end,
    failed = function(m, t) if t.id == "unseen" then m.own.scared = true end end,
    tick = function(m, dt)
      local own, p = m.own, m.task("gaze").spots[1]
      if m.unaware("axis") then m.patrol("axis") end
      if not own.scared then
        local lord = S.ids("broodlord")[1]
        A.near(p.x, p.y, m.tune.scared, function(s) if s.id ~= lord then own.scared = true end return own.scared end, "allied")
      end
      local to = own.scared and own.gate or own.rooms[own.room]
      local d = kit.apart(p, to)
      if p.busy and not own.scared then return end               -- he can't look away
      if d > 6 then
        local step = min(d, (own.scared and m.tune.runs or m.tune.walks) * dt)
        p.x, p.y, own.till = p.x + (to.x - p.x) / d * step, p.y + (to.y - p.y) / d * step, W.now() + m.tune.stays
      elseif own.scared then m.over("axis", { "", "The warden has locked the gate, and thrown away the key." })
      elseif W.now() > own.till then own.room = own.room % #own.rooms + 1 end
    end,
    draw = function(m)
      local p, gate = m.task("gaze").spots[1], m.own.gate
      for _, r in ipairs(m.own.rooms) do
        paint(1, 0.86, 0.5, 0.1)
        g.circle("fill", r.x, r.y, 120)
        kit.box(r.x + 60, r.y - 30, 60, 34, 0.4, 0.28, 0.18)
      end
      kit.box(gate.x, gate.y, 46, 190, 0.36, 0.36, 0.38)
      m.crowd(p.x, p.y, 1)
      kit.ring(p.x, p.y, 175, 0.75, 0.55, 1, 0.5)
      local k = (p.got or 0) / m.task("gaze").seconds
      if k > 0 then
        paint(0.7, 0.45, 1, 0.25 + 0.4 * k)
        for i = 1, 5 do g.circle("line", p.x, p.y - 8, 12 + ((W.now() * 30 + i * 22) % 110)) end
      end
    end,
  }

  -- Marchetti's Camp. She looks through a glass, and she sees what you show her. ------------------------------------------------------------------------------------
  local GLASS = { far = 1100, wide = 0.3, turns = 0.2 }                -- wide: half of what she sees, and turns: how fast she goes round
  local function looking() return W.now() * GLASS.turns end
  local function in_glass(m, s)
    local t = m.own.tent
    local d = kit.apart(t, s)
    if d > GLASS.far or d < 40 then return false end
    return cos(math.atan2(s.y - t.y, s.x - t.x) - looking()) > cos(GLASS.wide)
  end
  local marchettis_camp = {
    told = {
      brief = "The woman who writes about you has understood the calls. She knows that they bring ships, and she doesn't know where you want to go. She watches from a camp on Widow's Light, through a glass. Let her see a part of you go north, where the way leads to Anvil Secundus. Don't let her see the others.",
      win = { NOTES, "They're going to Anvil Secundus. I saw at least eight of them on the northern road, and I've reported it, and I'm certain. There's only one thing that I've left out of the report. While I was writing, somebody outside said my name. Not Interrogator. Sel. It was my own voice. I said good night to it, and it said good night." },
      loss = { NOTES, "I've got it. They showed me eight on the northern road, so that I wouldn't look south. They know that I'm here. They've known the whole time, and they've been reading me the way I read them. It's the docks. They want to go to the docks. I've told the Guard to ask every voice a question that only a person can answer. I'd like somebody to ask me one." },
    },
    own = true, strength = { 1, 0.45 },
    tune = { show = 8, doubt = 0.09, dead = 0.34 },
    tasks = {
      { "work", id = "show", spots = {}, need = 8, seconds = 1, text = "Let her see eight of your creatures on the northern road. She sees what her glass is turned to." },
      { "work", id = "doubt", spots = {}, need = false, seconds = 1, text = "Keep the others out of her glass in the south. Each one that she sees there makes her think, and so does every guard who dies." },
      { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "Then it is light, and she sees everything." }, wins = { "", "It is light, and Marchetti has seen where all of you are going." } },
    },
    moments = {
      { on = "start", say = {
        { "Sel Marchetti", "Day ninety-four. Wind from the south, and no movement. If I were them, I'd be somewhere warm by now." },
        { "Sel Marchetti", "Sergeant, tell your people not to shoot. I want to see where they go. I can't learn anything from holes." },
      } },
      { on = { "got", "show", 1 }, say = { "Sel Marchetti", "There! On the northern road. It's in a hurry. What's in the north?" } },
      { on = { "got", "show", 5 }, say = { "Sel Marchetti", "Five of them. The road goes to the ice port, and the ice port has one ship. It goes to Anvil. Of course, they want the metal." } },
      { on = function(m) return m.own.doubts > 0.4 end, say = { "Sel Marchetti", "That one went the other way. Why would one go the other way?" } },
      { on = { "done", "show" }, say = {
        { "Sel Marchetti", "Anvil Secundus. I'm writing it down. Nobody talk to me for a minute." },
        { "caller", "Sel?", "in her own voice, from behind the tent" },
      } },
    },
    setup = function(m)
      local own, high = m.own, QM.Camera.height()
      own.tent, own.doubts, own.seen, own.guards = kit.spots(m, { { 0.5, 0.46 } }, 60)[1], 0, {}, m.fit("axis")
      for _, group in ipairs(G.all("axis")) do G.fire(group, "hold") end
      m.add("reach", { id = "pass", place = { box = { player.endLine - 260, high * 0.55, player.endLine + 900, high } }, leaves = true, need = math.ceil(m.brought("allied") * 0.4), name = "To the docks",
        text = { "Get two in five of your creatures past her camp in the south, and off the far edge.", false }, loses = { "", "Too few of your creatures are left to go anywhere." } })
      m.count("shown", 0)
    end,
    done = function(m, t)
      if (t.id == "show" or t.id == "pass") and m.task("show").state == "done" and m.task("pass").state == "done" then m.over("allied", { "She has reported that you are on the way to Anvil Secundus.", "" }) end
    end,
    tick = function(m, dt)
      local own, high, show, glimpse = m.own, QM.Camera.height(), m.task("show"), 0
      m.patrol("axis")
      for _, s in ipairs(A.all("allied")) do
        if s.y < high * 0.3 then
          if not own.seen[s.id] and in_glass(m, s) then own.seen[s.id], show.got = true, show.got + 1 end
        elseif s.y > high * 0.52 and in_glass(m, s) then glimpse = glimpse + 1 end
      end
      if show.state == "open" then m.count("shown", show.got) end
      own.doubts = own.doubts + min(4, glimpse) * m.tune.doubt * dt
      local n = m.fit("axis")
      if n < own.guards then own.doubts = own.doubts + (own.guards - n) * m.tune.dead / 4 end
      own.guards = n
      if own.doubts >= 1 then m.over("axis", { "", "Marchetti has worked out where you really want to go." }) end
    end,
    draw = function(m)
      local own, high = m.own, QM.Camera.height()
      paint(0.6, 0.85, 1, 0.07)
      g.rectangle("fill", m.along("allied", 0.1), 0, m.along("allied", 0.95) - m.along("allied", 0.1), high * 0.3)
      local t, a = own.tent, looking()
      paint(1, 0.95, 0.7, 0.13)
      g.arc("fill", t.x, t.y, GLASS.far, a - GLASS.wide, a + GLASS.wide)
      paint(0.16, 0.15, 0.12)
      g.polygon("fill", t.x - 62, t.y + 40, t.x, t.y - 52, t.x + 62, t.y + 40)
      paint(0.5, 0.46, 0.34)
      g.polygon("fill", t.x - 56, t.y + 37, t.x, t.y - 46, t.x + 56, t.y + 37)
      paint(1, 0.8, 0.4, 0.8)
      g.polygon("fill", t.x - 14, t.y + 37, t.x, t.y - 4, t.x + 14, t.y + 37)
      -- How sure she is that something is wrong.
      paint(0, 0, 0, 0.6)
      g.rectangle("fill", t.x - 62, t.y - 78, 124, 12)
      paint(1, 0.4, 0.2)
      g.rectangle("fill", t.x - 60, t.y - 76, 120 * min(1, own.doubts), 8)
    end,
  }

  -- False Dawn. Three posts in the trees, and he counts aloud in one of them. ------------------------------------------------------------------------------------------
  local POSTS = { { 0.56, 0.22, name = "A post in the trees" }, { 0.68, 0.78, name = "A post in the trees" }, { 0.82, 0.36, name = "A post in the trees" } }
  local false_dawn = {
    told = {
      brief = "The soldiers only follow a voice that knows the day's code, and they never write it down. One man at Listening Tree works it out in his head every morning. He's in one of three posts, up a trail full of traps. Ask over the vox where he is. Then bring him home, and be careful with his head.",
      win = { NOTES, "They took Lieutenant Arkwright from Listening Tree, and he was alive. This morning a whole platoon marched out of its trench and into the sea, in step. The order had come with the right code, and it ended with 'thank you, that will be all'. Arkwright always says that. I found myself wondering whether they're kind to him." },
      loss = { NOTES, "Lieutenant Arkwright is safe, and he's changed the code. Out on the trail something repeated yesterday's to him for an hour. He told me that it sounded hurt. We both knew that it can't be, and neither of us said so." },
    },
    own = true, strength = { 1, 0.8 },
    tune = { traps = 16 },
    deal = { axis = { { 0.3, from = "second" }, { 0.35, from = "third" }, { 0.35, call = "alarm" } } },
    people = { caller = { unit = "caller", instead = "lictor", at = { 0.04, 0.5 } } },
    tasks = {
      { "work", id = "ask", who = "caller", need = false, seconds = 8, r = 90, open = true, spots = { { 0.24, 0.7, name = "A field vox" }, { 0.4, 0.26, name = "A field vox" } }, text = "Let the Caller ask over a field vox. Each time it rules out one of the three posts." },
      { "work", id = "look", need = false, seconds = 5, r = 95, spots = POSTS, text = "Find the lieutenant in one of the three posts. Between the vox sets and the posts the trail is full of traps." },
    },
    moments = {
      { on = "start", say = { { "Lieutenant Arkwright", "Seventeen, four, and the third letter of the saint's day. That will be all, thank you.", "somewhere in the trees" } } },
      { on = { "got", "ask", 1 }, say = { { "caller", "Post, this is Command. Is the lieutenant with you?", "over the field vox" }, { "A sentry", "No, Command, he's not here. He's doing his sums. Are you well, sir? You sound a bit wet." } } },
      { on = { "got", "ask", 2 }, say = { { "caller", "Is the lieutenant with you?", "over the field vox" }, { "A sentry", "Not here either. Who did you say this was?" } } },
      { id = "his", on = function(m) return m.own.his end, call = { "axis", "alarm", { "north", 0.4, 0.52 }, 8 }, add = {
        "rescue", id = "him", at = { 0.5, 0.5 }, units = { { "sergeant", 1 } }, need = 1, seconds = 4, place = "edge", leaves = true, name = "Your edge of the map", them = "Lieutenant Arkwright",
        text = "Take Lieutenant Arkwright and bring him off your own edge of the map alive. His own people would rather shoot him than let you have him.", wins = "You have the man who knows the codes, and he is still counting.", loses = "The lieutenant is dead, and the codes with him.",
      }, run = function(m) m.own.place = true end, say = {
        { "Lieutenant Arkwright", "Oh dear. Sergeant, if you would be so kind as to shoot me? Quickly, please." },
        { "A sentry", "I can't, sir! It's in the way!" },
      } },
    },
    setup = function(m)
      local rng = W.rng("story")
      m.own.right, m.own.out = rng(#POSTS), {}
      local road = m.place("allied", "road")
      for _ = 1, m.tune.traps do
        local x, y = m.along("allied", 0.28 + rng() * 0.44), 120 + rng(QM.Camera.height() - 240)
        if math.abs(y - road.y) > 110 then
          placeMine2(x, y, "APMine")
          player.mineField[#player.mineField].faction = "axis"
        end
      end
    end,
    freed = function(m, t)
      local s = A.by_id(t.who[1])
      s.name = "Lieutenant Arkwright"
      G.of(s).name = s.name
    end,
    worked = function(m, t, i)
      if t.id == "ask" then
        for k, p in ipairs(m.task("look").spots) do
          if k ~= m.own.right and not p.done then
            p.done = true
            return m.say("He isn't in that one")
          end
        end
      elseif t.id == "look" then
        if i ~= m.own.right then return m.say("He isn't here") end
        for _, p in ipairs(t.spots) do p.done = true end
        m.own.his = true
      end
    end,
    tick = function(m)
      -- He is where he was found, and the task is written before anybody knows where that is.
      local t = m.own.place and m.task("him")
      if not t then return end
      local p = m.task("look").spots[m.own.right]
      t.x, t.y, m.own.place = p.x, p.y, nil
    end,
    draw = function(m)
      for i, p in ipairs(m.task("look").spots) do
        paint(0.16, 0.24, 0.1)
        g.circle("fill", p.x, p.y, 84)
        paint(0.24, 0.34, 0.14)
        for k = 1, 8 do g.circle("fill", p.x + cos(k * 0.785) * 56, p.y + sin(k * 0.785) * 56, 28) end
        paint(0.42, 0.32, 0.2)
        g.rectangle("fill", p.x - 40, p.y - 32, 80, 64)
        paint(0.3, 0.22, 0.13)
        for k = -2, 2 do g.rectangle("fill", p.x - 40, p.y + k * 13, 80, 2) end
        if not p.done then m.crowd(p.x, p.y, i % 2 + 1) end
      end
      for _, p in ipairs(m.task("ask").spots) do
        kit.box(p.x, p.y, 40, 30, 0.3, 0.33, 0.24)
        paint(0.1, 0.1, 0.1)
        g.line(p.x + 14, p.y - 14, p.x + 26, p.y - 60)
        paint(p.done and 0.4 or 1, p.done and 0.4 or 0.3, 0.2)
        g.circle("fill", p.x - 10, p.y - 7, 4)
      end
    end,
  }

  -- Quiet Ward. Under the floor, in the linen, and never where they are just about to look. ----------------------------------------------------------------------------------
  local WARDS = { { 0.24, 0.3, name = "the linen of ward one" }, { 0.36, 0.76, name = "the floor of ward two" }, { 0.5, 0.28, name = "the dispensary" }, { 0.64, 0.76, name = "the linen of ward four" }, { 0.76, 0.34, name = "the floor of the chapel" } }
  -- Somebody has seen them, and she runs.
  local function nurse(m)
    local own = m.own
    own.nurses, own.runs = own.nurses + 1, true
    local ids, group = m.put("axis", { { "field_medic", 1 } }, m.free(m.along("allied", 0.6), QM.Camera.height() * 0.5))
    if not group then return end
    A.by_id(ids[1]).name, group.name = "A nurse", "A nurse"
    G.fire(group, "hold")
    m.add("escort", { id = "nurse" .. own.nurses, side = "axis", who = ids, place = "edge", leaves = true, alone = "always", name = "The guardroom", them = "A nurse",
      text = { false, "A nurse has seen you, and she is running to the guardroom. Stop her." }, wins = { "", "One of the nurses has got away, and she has told everybody." } })
    S.say("A nurse", "It's in with the sheets! It's in with the sheets, and it's looking at me!")
  end
  local quiet_ward = {
    told = {
      brief = "Nobody searches a hospital ship, because nobody wants to go near the patients. Camp Mercy is loading three of them. Hide under its floors and in the linen carts until they're full. The nurses look everywhere in turn. When you hear where they'll look next, be somewhere else.",
      win = { NOTES, "The hospital ships have left Camp Mercy. An orderly showed me the ward list: four hundred and six patients, and four hundred and nine beds slept in. He asked me who the other three were. I said that I'd look into it. I sat with the lists until it got dark. The handwriting of the three was very careful, like a child's." },
      loss = { NOTES, "A nurse at Camp Mercy opened a linen cart, and she lived to tell it. She keeps saying that it had folded itself up so neatly. The ships are being searched bed by bed. I helped them for an hour, and then my hands shook, and I went out." },
    },
    own = true, strength = { 1, 0.5 },
    tune = { hunters = 3, every = 48, tells = 17, looks = 13, wide = 115, need = 2 },
    tasks = {
      { "sneak", id = "unseen", text = "Don't let anybody see you. Whoever is in one of the hiding places can't be seen, unless they look there." },
      { "survive", id = "loading", minutes = 7, least = 0, text = "Hide until the ships are loaded. At least two of you have to be in a hiding place then." },
    },
    moments = {
      { on = "start", say = {
        { "Sister Aune", "Three ships, and four hundred who can't walk. We load all night. Every cart gets looked at twice." },
        { "toll", "Every cart, Sister. I once found a goat.", "from the next ward" },
      } },
      { on = { "minute", 3.4 }, say = { "toll", "There's somebody humming under ward two. I thought it was a patient. It knows the whole song." } },
      { on = { "left", "loading", 60 }, say = { "Sister Aune", "Last ship. One more round, and then close the doors." } },
    },
    setup = function(m) m.own.places, m.own.next, m.own.nurses = kit.spots(m, WARDS), W.now() + 26, 0 end,
    tick = function(m)
      local own, now = m.own, W.now()
      own.hidden = kit.hide(m, own.places, m.tune.wide)
      if m.unaware("axis") then m.patrol("axis") end
      local p = own.look and own.places[own.look]
      if p and now > own.next + m.tune.looks then
        p.searched, own.look, own.next = nil, nil, now + m.tune.every - m.tune.tells
      elseif p and now > own.next then
        p.searched = true
        if kit.count(p, m.tune.wide, "allied") > 0 then
          local t = m.task("unseen")
          if t.state == "open" then m.close(t, "failed") elseif not own.runs then own.again = true end
        end
      elseif not p and now > own.next then
        -- Mostly where somebody is.
        local list = {}
        for i, one in ipairs(own.places) do for _ = 1, 1 + 3 * min(1, kit.count(one, m.tune.wide, "allied")) do list[#list + 1] = i end end
        own.look, own.next = list[W.rng("story")(#list)], now + m.tune.tells
        S.say("Sister Aune", "Somebody look at " .. own.places[own.look].name .. ", please.")
      end
      if own.again then                       -- she isn't the first one
        own.again = nil
        nurse(m)
      end
    end,
    failed = function(m, t)
      if t.id == "unseen" then nurse(m) elseif t.id:find("^nurse") then m.own.runs = nil end
    end,
    done = function(m, t)
      if t.id ~= "loading" then return end
      if (m.own.hidden or 0) >= min(m.tune.need, m.fit("allied")) and m.fit("allied") > 0 then m.over("allied", { "The ships have left, and some of the beds are fuller than they should be.", "" })
      else m.over("axis", { "", "The ships have left, and none of you are on them." }) end
    end,
    draw = function(m)
      for i, p in ipairs(m.own.places) do
        local floor = i % 2 == 0 or i == 5
        if floor then
          paint(0.34, 0.26, 0.17)
          g.rectangle("fill", p.x - 95, p.y - 62, 190, 124)
          paint(0.1, 0.07, 0.05)
          for k = -2, 2 do g.rectangle("fill", p.x - 95, p.y + k * 25 - 2, 190, 5) end
        else
          for k = -1, 1 do
            kit.box(p.x + k * 62, p.y + (k % 2) * 16, 52, 66, 0.86, 0.86, 0.82)
          end
        end
        local soon = m.own.look == i
        kit.ring(p.x, p.y, m.tune.wide, soon and 1 or 0.5, soon and 0.3 or 0.9, soon and 0.2 or 0.6, soon and 0.6 + 0.4 * sin(W.now() * 8) or 0.6)
      end
    end,
  }

  -- What Was Left. The last thing that a dying queen made. ------------------------------------------------------------------------------------------------------------------------
  local POOLS = { "pool1", "pool2", "pool3" }
  local what_was_left = {
    told = {
      brief = "Eleven years ago a hive ship fell on Lament, and the queen in it died slowly. She put everything the swarm had eaten into one last creature, that was meant to take the others away from here. It's nearly ready. The Guard have followed the call back to where it began, and they've found the pool.",
      win = { NOTES, "I followed them to Lament. Nobody had told me. There were nine million people here, and he knew, he shut the door on it and sent me to write about the smell. Then it came up out of the pool, and it looked at all of us. I'm not writing this for him any more." },
      loss = { NOTES, "Nine million people, and nobody told me. They shot at the pool until it opened. What came out was too small and too early, and it stood up all the same. I've burned my orders. They kept me warm for about a minute." },
    },
    own = true,
    tune = { minutes = 7.5, health = 1300, waves = 5, every = 1.3, faster = 0.35, fed = 1 },
    zones = {
      { id = "pool1", name = "The northern pool", at = { 0.3, 0.2, r = 170 }, owner = "allied", take = 9 }, { id = "pool2", name = "The southern pool", at = { 0.32, 0.8, r = 170 }, owner = "allied", take = 9 },
      { id = "pool3", name = "The far pool", at = { 0.66, 0.24, r = 170 }, owner = "axis", take = 9 },
    },
    tasks = {
      { "survive", id = "hatch", minutes = 7.5, least = 0, text = "Protect the great pool until what is in it hatches." },
      { "hold", id = "pools", zones = POOLS, need = 3, grace = 1e9, counts = "pools", text = "Three smaller pools feed the great one. The more of them are yours, the sooner it hatches." },
      { "destroy", id = "kill", side = "axis", things = { "womb" }, text = { false, "The Guard want to kill it before it hatches." } },
    },
    moments = {
      { on = "start", say = {
        { "marrec", "It comes from here. The first call, eleven years ago, came from here. Burn that thing, whatever it is." },
        { "An old recording", "This is the Merciful Hand. We have two hundred alive. Please, is anybody there?", "from somewhere in the wreck" },
      } },
      { on = { "minute", 3 }, say = { "An old recording", "This is the Saint Aldate. This is the Long Patience. This is the Good Measure. Please, is anybody there?", "in twenty-three voices, one after the other" } },
      { on = { "minute", 4.4 }, say = { "marrec", "Every ship that ever came. It has kept them all. Don't listen to it, shoot!" } },
      { on = { "left", "hatch", 60 }, say = { "marrec", "It's standing up in there. All guns on the pool, all of them, now!" } },
    },
    setup = function(m)
      local p = m.place("allied", "second")
      local x, y = m.free(p.x, p.y, 110)
      m.add_thing({ id = "womb", name = "The great pool", side = "allied", x = x, y = y, r = 135, health = m.tune.health })
    end,
    tick = function(m, dt)
      local t, n = m.task("hatch"), 0
      for _, id in ipairs(POOLS) do if m.zone(id).owner == "allied" then n = n + 1 end end
      if t.state == "open" then t.got = t.got + dt * m.tune.faster * (n - 1) end
    end,
    done = function(m, t)
      local e = m.thing("womb")
      if t.id == "kill" and m.task("hatch").state == "open" then
        m.count("made", "carnifex")
        return m.over("axis", { "", "It had to hatch too early, and it will never be what it was meant to be." })
      elseif t.id ~= "hatch" then return end
      m.close(m.task("kill"), "failed")
      m.close(m.task("pools"), "done")
      e.gone = true
      local v = m.park("allied", "norn_emissary", m.free(e.x, e.y, 90))
      v.name = "The creature from Lament"
      m.count("made", "norn_emissary")
      m.say("It has hatched")
      m.add("survive", { id = "fed", who = { v.id }, least = 1, seconds = m.minutes(m.tune.fed), text = { "It has hatched, and it is yours to lead. Keep it alive for its first minute.", false },
        wins = { "It has hatched, and nobody could stop it.", "" }, loses = { "", "What had been growing for eleven years lived for less than a minute." } })
    end,
    draw = function(m)
      local e, t = m.thing("womb"), m.task("hatch")
      local k = min(1, t.got / t.seconds)
      for _, id in ipairs(POOLS) do
        local z = m.zone(id)
        local yours = z.owner == "allied"
        -- What runs from it to the great one.
        paint(yours and 0.45 or 0.2, yours and 0.5 or 0.16, 0.2, 0.7)
        g.setLineWidth(14)
        g.line(z.x, z.y, (z.x + e.x) / 2, (z.y + e.y) / 2 + 30, e.x, e.y)
        g.setLineWidth(1)
        if yours then
          paint(0.8, 0.9, 0.4, 0.8)
          for i = 0, 5 do
            local s = (W.now() * 0.18 + i / 6) % 1
            g.circle("fill", z.x + (e.x - z.x) * s, z.y + (e.y - z.y) * s + 60 * s * (1 - s), 6)
          end
        end
        kit.pool(z.x, z.y, 0.1, not yours)
      end
      kit.pool(e.x, e.y, 0.8 + k * 0.6, e.gone)
      if e.gone then return end
      -- It is folded up in there, and it hardly fits.
      paint(0.16, 0.07, 0.1, 0.85)
      g.ellipse("fill", e.x, e.y, 64 * (0.6 + 0.4 * k), 40 * (0.6 + 0.4 * k))
      for i = -2, 2 do g.ellipse("fill", e.x + i * 24, e.y - 20 - k * 12, 9, 26 * (0.5 + 0.5 * k)) end
      paint(1, 0.85, 0.4, k * (0.6 + 0.4 * sin(W.now() * 4)))
      g.circle("fill", e.x + 40, e.y - 4, 4)
      g.circle("fill", e.x + 50, e.y + 3, 4)
    end,
  }

  return {
    threshold = threshold, the_crawler_falls = the_crawler_falls, drink_the_sea = drink_the_sea, iron_is_food = iron_is_food, break_the_basilica = break_the_basilica,
    nothing_left_to_burn = nothing_left_to_burn, passenger = passenger, the_man_who_opened_the_gate = the_man_who_opened_the_gate, marchettis_camp = marchettis_camp, false_dawn = false_dawn,
    quiet_ward = quiet_ward, what_was_left = what_was_left,
  }
end
