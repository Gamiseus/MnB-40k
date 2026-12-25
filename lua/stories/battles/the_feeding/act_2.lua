-- The second act of the Tyranids' story. kit: what the_feeding.lua shares.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local cos, sin, max, min = math.cos, math.sin, math.max, math.min

return function(kit)
  local paint, NOTES = kit.paint, kit.notes

  -- Harvest. The cattle are the first through the gates. ------------------------------------------------------------------------------------------
  local GATES = { { 0.2, 0.26, name = "A cattle pen" }, { 0.24, 0.74, name = "A cattle pen" }, { 0.46, 0.5, name = "The bull pen" } }
  local harvest = {
    told = {
      brief = "The harvest is in on Harrow's Tithe. The cattle stand in the yards, and the people who drove them there are packing their things. The Slaughter Yards can take in thousands of bodies a day and turn them into food. Somebody has built exactly what the swarm needs. Take it before they burn it.",
      win = { NOTES, "They've taken the Slaughter Yards, and they're using them. The chains run, the hooks go round, and small ones ride on them. Nobody taught them that. I've moved the camp to the ridge, from where I can hear it. It's very regular. I slept well." },
      loss = { NOTES, "The Guard burned the Slaughter Yards with the cattle still inside. For two days the whole district has smelled of dinner. The creatures came to the fence and stood there in rows, and I counted ribs." },
    },
    own = true, strength = { 1, 0.85 },
    tune = { speed = 210, tramples = 60, wide = 95, lights = 8 },
    deal = { axis = { { 0.35, from = "first" }, { 0.35, from = "second" }, { 0.3, from = "third" } } },
    zones = {
      { id = "first", name = "The pens", at = "first", owner = "axis", take = 12, links = { "allied", "second" } },
      { id = "second", name = "The killing floor", at = "second", owner = "axis", take = 14, links = { "first", "third" } },
      { id = "third", name = "The cold store", at = "third", owner = "axis", take = 14, links = { "second", "axis" } },
    },
    tasks = {
      { "hold", id = "yards", zones = { "first", "second", "third" }, text = "Take the pens, the killing floor and the cold store, one after the other.", wins = "The Slaughter Yards are yours, and so is everything in them." },
      { "work", id = "gates", spots = GATES, seconds = 4, open = true, text = "If somebody breaks the gate of a cattle pen, the herd runs, and it runs away from you." },
      { "survive", id = "time", side = "axis", minutes = 12, least = 0, text = { false, "The Guard are getting ready to burn the yards. They need some minutes." }, wins = { "", "The Slaughter Yards are burning from end to end." } },
    },
    moments = {
      { on = "start", say = {
        { "A drover", "Four thousand head, all in by nightfall. Why have they stopped making a noise? They never stop making a noise." },
        { "A sergeant", "If those things get in here, we light the straw. All of it. Don't argue with me about cows." },
      } },
      { on = { "worked", "gates", 3 }, say = { "A Guardsman", "Mind the bulls! Get out of the way, get off the floor!" } },
      { on = { "zone", "first", "allied" }, say = { "A drover", "They're not even eating. They're counting them. I swear that one is counting them!" } },
      { on = { "left", "time", 150 }, say = { "A sergeant", "Straw's soaked. Start with the cold store, and work back towards the gate." }, fire = { at = { 0.86, 0.3 }, size = 7, time = 120 } },
    },
    setup = function(m) m.own.herds = {} end,
    worked = function(m, t, i)
      if t.id == "gates" then m.own.herds[#m.own.herds + 1] = { x = t.spots[i].x, y = t.spots[i].y, bulls = i == 3 } end
    end,
    tick = function(m, dt)
      for i = #m.own.herds, 1, -1 do
        local h = m.own.herds[i]
        h.x = h.x + m.tune.speed * dt
        for _, s in ipairs(m.within("axis", { x = h.x, y = h.y, r = m.tune.wide })) do A.hurt(s, m.tune.tramples * dt * (h.bulls and 2 or 1), { kind = "melee", x = h.x, y = h.y }) end
        if h.x > m.along("allied", 1) then table.remove(m.own.herds, i) end
      end
    end,
    draw = function(m)
      local function cow(x, y, bull, k)
        paint(0.08, 0.06, 0.05)
        g.ellipse("fill", x, y, 19, 11)
        paint(bull and 0.2 or 0.42 + k % 3 * 0.08, bull and 0.15 or 0.3 + k % 3 * 0.06, bull and 0.13 or 0.2)
        g.ellipse("fill", x, y, 17, 9)
        g.ellipse("fill", x + 19, y, 7, 6)
      end
      for i, p in ipairs(m.task("gates").spots) do
        paint(0.4, 0.3, 0.18)
        g.setLineWidth(5)
        g.rectangle("line", p.x - 90, p.y - 60, 180, 120)
        g.setLineWidth(1)
        if not p.done then for k = 0, 8 do cow(p.x - 55 + k % 3 * 50 + sin(W.now() + k) * 3, p.y - 34 + math.floor(k / 3) * 34, i == 3, k) end end
      end
      for _, h in ipairs(m.own.herds) do for k = 0, 11 do cow(h.x - 80 + k % 4 * 48, h.y - 60 + math.floor(k / 4) * 56 + sin(W.now() * 14 + k) * 5, h.bulls, k) end end
    end,
  }

  -- Old Enemy. He is hunting too, and he has thought about it for longer. ----------------------------------------------------------------------------
  local old_enemy = {
    told = {
      brief = "A warboss called Grudd Bugsplitter has fought the swarm for thirty years, and he wears what he has killed. He leaves the small ones to others and goes for whoever leads them. He's been behind you since Vesper. He is in the basilica now, looking for the Shepherd. Find him first.",
      win = { NOTES, "Grudd Bugsplitter is dead. He'd written on the wall of the chapel, in chalk, how to kill them: big ones first, then have lunch. It's better than anything in our library. They ate him in under a minute, and the largest of them stayed with the skull and turned it over and over." },
      loss = { NOTES, "The Ork got away, and he's holding lectures. I watched him through the glass. He draws them in the sand, quite well, and stamps on the head. They'll all know now where to hit. I ought to be glad of it." },
    },
    own = true, strength = { 1, 0.7 },
    tune = { tough = 2.6, flees = 0.45, rests = 28, minutes = 14 },
    deal = { axis = { { 0.35, from = "second" }, { 0.3, from = "third" }, { 0.35, call = "trap" } } },
    people = {
      shepherd = { unit = "shepherd", instead = "warrior_ranged", at = { 0.06, 0.5 } },
      grudd = { unit = "beastboss", side = "axis", at = { 0.86, 0.4 }, name = "Grudd Bugsplitter", group = "Grudd Bugsplitter" },
      lads = { unit = "beast_snagga", side = "axis", n = 5, at = { 0.9, 0.46 }, group = "Grudd's ladz" },
      bait = { unit = "gretchin", side = "axis", at = { 0.48, 0.5 }, name = "A Gretchin on a rope", hold = true },
    },
    tasks = {
      { "kill", id = "grudd", who = "grudd", text = "Kill Grudd Bugsplitter. He goes wherever the Shepherd is, and when he is badly hurt he goes away for a while and thinks of something else.", wins = "Grudd Bugsplitter is dead, and he is the best meal so far." },
      { "survive", id = "shepherd", who = "shepherd", least = 1, text = "Keep the Shepherd alive.", loses = { "", "Grudd has killed the Shepherd, and he is wearing a piece of it." } },
      { "survive", id = "time", side = "axis", minutes = 14, least = 0, text = { false, "Grudd is looking for a way out. He wants to tell the others what he has learned." }, wins = { "", "Grudd has got away, and he is telling everybody how to fight you." } },
    },
    moments = {
      { on = "start", say = {
        { "grudd", "I KNOW YER 'ERE, BUGZ! I CAN SMELL DA BIG 'UN! THIRTY YEARZ I BIN DOIN' DIS!" },
        { "A woman's voice", "'ELP! 'ELP! I'M A POOR LICKLE 'UMIE AN' I'M ALL ALONE!", "from the middle, and rather deep" },
      } },
      { id = "trap", on = { "near", { 0.48, 0.5 }, 330, "allied" }, call = { "axis", "trap", { "north", 0.4, 0.54 }, 10 }, say = {
        { "grudd", "HAR! IT WORKZ ON DEM AN' ALL! YOU AIN'T DA ONLY ONEZ WOT CAN DO VOICEZ! GET 'EM, LADZ!" },
      } },
      { id = "away", on = function(m) return m.own.hurt and S.who("grudd") end, say = { "grudd", "NOT BAD! HANG ON! I'Z GOT AN IDEA!" }, run = function(m)
        m.own.back = W.now() + m.tune.rests
        S.send(m, "grudd", { 0.95, S.who("grudd").y > QM.Camera.height() / 2 and 0.86 or 0.14 })
      end },
      { id = "again", on = function(m) return m.own.back and W.now() > m.own.back end, say = { "grudd", "RIGHT! DAT WOZ DA IDEA! 'AD A SIT DOWN! WHERE WOZ WE?" }, run = function(m)
        local s = S.who("grudd")
        W.state.mission.story.sent.grudd = nil
        if not s then return end
        A.heal(s, s.maxHealth * 0.25)
        local group = G.of(s)
        if group then group.still = nil end
      end },
    },
    setup = function(m)
      local s = S.who("grudd")
      s.maxHealth = s.maxHealth * m.tune.tough
      s.health = s.maxHealth
    end,
    tick = function(m)
      local s = S.who("grudd")
      if s and s.health < s.maxHealth * m.tune.flees then m.own.hurt = true end
    end,
    goals = function(m, side, goal)
      local prey, s = S.who("shepherd"), S.who("grudd")
      if side == "axis" and prey and s and not (m.own.back and W.now() < m.own.back) then
        goal({ id = "grudd", x = prey.x, y = prey.y, r = 100, act = "kill", target = prey.id, weight = 9, who = { s.id }, moves = true })
      end
    end,
    draw = function(m)
      local s = S.who("bait")
      if not s then return end
      paint(0.3, 0.2, 0.12)
      g.rectangle("fill", s.x + 22, s.y - 60, 10, 80)
      paint(0.75, 0.68, 0.5)
      g.setLineWidth(3)
      g.line(s.x, s.y, s.x + 27, s.y - 30)
      g.setLineWidth(1)
    end,
  }

  -- Nest. It only grows while somebody thinks for it. ------------------------------------------------------------------------------------------------
  local nest = {
    told = {
      brief = "Something large is growing in the high-security block on Bridle. It will bear young for the rest of the war. The walls are thick, and there's one way in. The pool can't be moved, and it only grows while a creature that leads others stays with it. The Guard have found it.",
      win = { NOTES, "They call it a Tervigon. I heard it breathe through two metres of prison wall. One of the wardens asked what we do when a thing like that has children. I said that we count them. He didn't laugh, and I found that I hadn't meant it as a joke." },
      loss = { NOTES, "They blew up the pool on Bridle. I went in with the engineers afterwards. It had hands, small ones, folded. The others in the block had stopped fighting when it died, all at the same moment, and just stood there until they were shot." },
    },
    own = true,
    tune = { minutes = 7, near = 420, health = 1100, lost = 0.75 },
    people = {
      sappers = { unit = "sergeant", side = "axis", at = { 0.42, 0.06 }, with = { { "combat_engineer", 4 } }, group = "Engineers", wait = true },
      child = { unit = "tervigon", at = { 0.5, 0.5 }, name = "The Tervigon", wait = true },
    },
    tasks = {
      { "survive", id = "grow", minutes = 7, least = 0, text = "Protect the pool until what is in it is finished. It only grows while one of your synapse creatures is next to it.", wins = "The Tervigon is finished, and the first of its young are already here." },
      { "destroy", id = "burn", side = "axis", things = { "pool" }, text = { false, "The Guard want to destroy the pool." }, wins = { "", "The pool is destroyed." } },
    },
    moments = {
      { on = "start", say = { "The warden of Block Omega", "It's in the last cell. There's one door, so at least it can't go anywhere. I'm told that's good news." } },
      { on = function(m) return m.own.alone end, say = { "The warden of Block Omega", "It's stopped. Listen. Whenever the big ones leave it, it stops." } },
      { id = "wall", on = function(m) local t = m.task("grow") return t.got > t.seconds * 0.5 end, enter = "sappers", run = function(m)
        local x, y = S.spot(m, { 0.42, 0.08 })
        kit.boom(x, y, 20)
      end, say = { "The warden of Block Omega", "One door? Not any more. Engineers, through the north wall. Mind the pipes." } },
      { on = { "left", "grow", 45 }, enter = "child", say = { "The warden of Block Omega", "The floor's moving. Everybody back. Something's getting up in there!" } },
    },
    setup = function(m)
      local p = m.place("allied", "second")
      local x, y = m.free(p.x - 180, p.y, 110)
      m.add_thing({ id = "pool", name = "The pool", side = "allied", x = x, y = y, r = 120, health = m.tune.health })
      m.own.lonely = 0
    end,
    tick = function(m, dt)
      local t, p, node = m.task("grow"), m.thing("pool"), false
      A.near(p.x, p.y, m.tune.near, function(s) node = A.unit(s).node == true return node end, "allied")
      if node then return end
      t.got = max(0, t.got - dt)
      m.own.lonely = m.own.lonely + dt
      m.own.alone = m.own.lonely > 8
    end,
    draw = function(m)
      local t, p = m.task("grow"), m.thing("pool")
      kit.pool(p.x, p.y, t.got / t.seconds, p.gone)
      kit.ring(p.x, p.y, m.tune.near, 0.7, 0.8, 0.3, 0.35)
    end,
  }

  -- Adaptive Response. A tank among tanks of fuel. It has to be filled up like any other. ---------------------------------------------------------------
  local adaptive_response = {
    told = {
      brief = "All the fuel for the ships comes from Tank Farm Six, and a Leman Russ guards it. Nothing you have can bite through it yet. But it drinks, and when it does, the crew has to open the hatches. Get it without setting the farm on fire. Then eat it, and learn how it was made.",
      win = { NOTES, "They ate a battle tank at Tank Farm Six. It took them nine minutes, and the crew took one. Today I put a piece of the same steel in front of a captured claw. It went through without slowing down. I've written to my superiors that we may need thicker steel. I didn't write that it was beautiful." },
      loss = { NOTES, "Tank Farm Six burned all night. Some of the ships at the docks will never have fuel now. I thought that the swarm would be pleased, but it stood in the dark, and watched the fire, and I had the strange idea that it was cross with itself." },
    },
    own = true, strength = { 1, 0.65 },
    tune = { fires = 3, first = 2.4, every = 2.6, fills = 34, crew = 4 },
    deal = { axis = { { 0.35, from = "second" }, { 0.35, from = "third" }, { 0.3, at = 4 } } },
    things = {
      { id = "fuel1", name = "Fuel", side = "allied", at = { 0.38, 0.24 }, room = 90, r = 0, health = 200, image = "tanker", destroyed = "tankerDestroyed" },
      { id = "fuel2", name = "Fuel", side = "allied", at = { 0.42, 0.76 }, room = 90, r = 0, health = 200, image = "tanker", destroyed = "tankerDestroyed" },
      { id = "fuel3", name = "Fuel", side = "allied", at = { 0.58, 0.2 }, room = 90, r = 0, health = 200, image = "tanker", destroyed = "tankerDestroyed" },
      { id = "fuel4", name = "Fuel", side = "allied", at = { 0.62, 0.8 }, room = 90, r = 0, health = 200, image = "tanker", destroyed = "tankerDestroyed" },
      { id = "fuel5", name = "Fuel", side = "allied", at = { 0.78, 0.3 }, room = 90, r = 0, health = 200, image = "tanker", destroyed = "tankerDestroyed" },
    },
    people = { russ = { unit = "leman_russ", side = "axis", at = { 0.62, 0.5 }, name = "The Leman Russ", group = "The Leman Russ" } },
    tasks = {
      { "work", id = "tank", spots = {}, need = 1, seconds = 1, text = "Stop the Leman Russ. Wear it down, or catch its crew outside while they are filling it up." },
      { "work", id = "fuel", spots = {}, need = false, seconds = 1, text = "Don't let three of the five fuel tanks burn. The Russ shoots at whatever it sees, so don't stand in front of one." },
    },
    moments = {
      { on = "start", say = { "The tank's commander", "Tell the gunner that everything here burns, us included. I want to see a claw before I hear a bang." } },
      { on = function(m) return m.own.out end, say = { "The tank's commander", "She's dry again. Everybody out, hoses on. Half a minute, and keep your eyes open." } },
      { on = function(m) return m.own.outs == 2 and m.own.out end, say = { "The tank's commander", "Hoses again. I know. She drinks like a sailor. Be quick this time." } },
      { on = function(m) return m.own.burnt == 1 end, say = { "A pump hand", "Tank's gone up! Two more like that, and it takes the whole farm!" } },
      { on = { "done", "tank" }, say = { "A pump hand", "They've got the Russ. What are they doing to it? Are they eating it?" } },
    },
    setup = function(m) m.own.next, m.own.outs, m.own.burnt = W.now() + m.minutes(m.tune.first), 0, 0 end,
    broken = function(m, t)
      if not t.id:find("^fuel") then return end
      m.own.burnt = m.own.burnt + 1
      QM.Fire.start(t.x, t.y, { size = 9, time = 90 })
      m.count("burnt", m.own.burnt)
      if m.own.burnt >= m.tune.fires then m.over("axis", { "", "The whole tank farm is burning." }) end
    end,
    tick = function(m)
      local own, id, car = m.own, S.ids("russ")[1], nil
      m.task("fuel").got = 5 - own.burnt
      for _, v in ipairs(player.deployedVehicles) do if v.id == id and v.dead ~= 1 then car = v end end
      if car then own.x, own.y = car.x, car.y end
      if m.task("tank").state ~= "open" then return end
      local stopped = not car or car.wh.disabled
      if car and own.out and kit.fit(own.out) == 0 then
        stopped = true
        car.wh.stalled, car.wh.jammed, car.wh.uncounted = 1e9, 1e9, true
      end
      if stopped then
        m.task("tank").got = 1
        m.add("work", { id = "eat", spots = { { x = own.x, y = own.y, name = "The Leman Russ" } }, seconds = 14, r = 130,
          text = { "It has stopped. Get close and eat it, crew and all.", false }, wins = { "The swarm has eaten a tank, and it has learned how one is made.", "" } })
      elseif own.out and W.now() > own.till then
        for _, who in ipairs(own.out) do
          local s = A.by_id(who)
          if s and A.fit(s) then W.battle.off(s) end
        end
        own.out, own.next, car.wh.stalled, car.wh.jammed = nil, W.now() + m.minutes(m.tune.every), W.now(), nil
      elseif not own.out and W.now() > own.next then
        own.outs, own.till = own.outs + 1, W.now() + m.tune.fills
        car.wh.stalled, car.wh.jammed = own.till + 5, own.till + 5
        local group
        own.out, group = m.put("axis", { { "conscript", m.tune.crew } }, car.x - 20, car.y + 95)
        if group then
          group.name, group.still = "The tank's crew", W.now() + 1e6
          G.fire(group, "hold")
        end
        m.say("The crew of the Leman Russ is outside")
      end
    end,
  }

  -- Green Meets Green. The jungle eats as well, and it can be fed. ----------------------------------------------------------------------------------------
  local JAWS = { { 0.24, 0.5 }, { 0.44, 0.2 }, { 0.44, 0.8 }, { 0.62, 0.5 } }
  local green_meets_green = {
    told = {
      brief = "On Thornmere everything eats everything, and nobody has looked for you there yet. There are hospital ships. Three towers have to grow in the Burn, where the plants close over whatever stands still. Keep some creatures at every tower, and the vines will stay away.",
      win = { NOTES, "On Thornmere the vines have stopped at the edge of their towers. They've grown round them, like a hedge round a house. The plants on this world have killed four expeditions, and it took the swarm a week to come to an arrangement. I've taken my tent down and put it up again on their side of the hedge." },
      loss = { NOTES, "The jungle won. I found one of the towers with a tree through the middle of it, and the tree was in flower. I've never seen the swarm lose to something that wasn't even angry." },
    },
    tune = { closes = 34, near = 230, bites = 9, wide = 125, chokes = 7 },
    strength = { 1, 0.8 },
    change = { grow = { text = "Protect the three towers until two of them are fully grown. Where none of your creatures stand, the vines close over a tower and choke it.", wins = "Your towers stand, and the vines grow round them." }, towers = { text = "The vines and the Guard are both after your towers.", wins = { "", "The jungle has two of your towers." } } },
    moments = {
      { on = "start", say = { "A ranger", "They're planting something in the Burn. Good luck to them. I planted a flagpole here once. It flowered." } },
      { on = function(m) return m.own.choked end, say = { "A ranger", "Look at that. The vines have got one of the towers. I could kiss them, if they'd let go afterwards." } },
      { on = function(m) return m.own.friends end, say = {
        { "A ranger", "Harker's gone. The plants went past the bugs and took Harker. They've never done that. They've never picked a side!" },
      }, run = function(m) m.say("The plants leave you alone from now on, and eat the others") end },
    },
    setup = function(m)
      m.own.vines, m.own.jaws = { 0, 0, 0 }, kit.spots(m, JAWS)
    end,
    tick = function(m, dt)
      local own = m.own
      for i, id in ipairs(m.task("towers").things) do
        local t = m.thing(id)
        if not t.gone then
          local kept = own.friends or kit.count(t, m.tune.near, "allied") > 0
          own.vines[i] = max(0, min(1, own.vines[i] + (kept and -dt / 8 or dt / m.tune.closes)))
          if own.vines[i] >= 1 then
            own.choked = true
            t.health, t.grown = t.health - m.tune.chokes * dt, max(0, t.grown - 2 * dt / m.minutes(m.tune.minutes))
          end
          if t.grown >= 1 then own.friends = true end
        end
      end
      for _, p in ipairs(own.jaws) do
        for _, s in ipairs(m.within(own.friends and "axis" or "allied", { x = p.x, y = p.y, r = m.tune.wide })) do A.hurt(s, m.tune.bites * dt, { kind = "melee", x = p.x, y = p.y }) end
        if not own.friends then for _, s in ipairs(m.within("axis", { x = p.x, y = p.y, r = m.tune.wide })) do A.hurt(s, m.tune.bites * dt, { kind = "melee", x = p.x, y = p.y }) end end
      end
    end,
    draw = function(m)
      for k, p in ipairs(m.own.jaws) do
        for i = 1, 9 do
          local a, far = i * 0.698 + k, m.tune.wide * (0.75 + 0.2 * sin(W.now() * 1.3 + i))
          paint(0.13, 0.3, 0.12, 0.9)
          g.polygon("fill", p.x + cos(a - 0.16) * 30, p.y + sin(a - 0.16) * 24, p.x + cos(a + 0.16) * 30, p.y + sin(a + 0.16) * 24, p.x + cos(a) * far, p.y + sin(a) * far * 0.8)
        end
        paint(0.55, 0.14, 0.24)
        g.ellipse("fill", p.x, p.y, 34, 27)
        paint(0.86, 0.72, 0.4)
        for i = 1, 6 do g.circle("fill", p.x + cos(i) * 24, p.y + sin(i) * 18, 4) end
      end
      for i, id in ipairs(m.task("towers").things) do
        local t, k = m.thing(id), m.own.friends and 0.6 or m.own.vines[i]
        for n = 1, math.floor(k * 14) do
          local a = n * 0.449
          paint(0.16, 0.36 + n % 3 * 0.05, 0.14, 0.95)
          g.setLineWidth(8)
          g.line(t.x + cos(a) * 150, t.y + sin(a) * 105, t.x + cos(a + 0.3) * 100, t.y + sin(a + 0.3) * 70, t.x + cos(a + 0.2) * (110 - 70 * k), t.y + sin(a + 0.2) * (78 - 50 * k))
        end
      end
      g.setLineWidth(1)
    end,
  }

  -- Beneath the Ice. The floors know what is warm. -------------------------------------------------------------------------------------------------------
  local EYES = { { 0.2, 0.38 }, { 0.34, 0.68 }, { 0.48, 0.34 }, { 0.62, 0.66 }, { 0.76, 0.4 } }
  local ON, ROUND = 8, 17                         -- seconds a sensor works, and how long until it does again
  local function looks(i, now) return (now + i * 5.3) % ROUND < ON end
  local beneath_the_ice = {
    told = {
      brief = "The largest ships in three systems are frozen in at Hook Harbour, and a town hangs from the ice right under them. The people there are afraid of losing heat, so they've put sensors under the floors. You are warm. Go through the town while the sensors look elsewhere, and up into the hull.",
      win = { NOTES, "A freighter has left Hook Harbour. The harbourmaster mentioned that she's lying deeper in the water than she should, by about the weight of a few hundred people. He thought that it was funny. I laughed as well. I've written the ship's name on the inside of my hand, and I haven't told anybody." },
      loss = { NOTES, "The heat alarm went off in Under-Ice, and a boy saw them through a grating. They've flooded the shaft, and it's frozen solid. If you put your lamp against the ice, you can see one of them in it. It's looking up." },
    },
    tune = { near = 210, warm = 0.3, steam = 40 },
    change = { unseen = { text = "Stay out of their sight, and off the marked floors while the sensors under them are working. They show every one of you." }, across = { text = "Get half of your force through the town to the shaft at the far end.", wins = "Some of your creatures are in the hull of a freighter." } },
    people = { operator = { unit = "vox_operator", side = "axis", at = { 0.8, 0.52 }, with = { { "cadian", 3 } }, name = "The heat watch", group = "The heat watch", wait = true } },
    tasks = {
      { "work", id = "steam", spots = { { 0.3, 0.2, name = "A steam valve" }, { 0.56, 0.84, name = "A steam valve" } }, seconds = 5, need = false, text = "If somebody opens a steam valve, everything is warm for a while, and the sensors see nothing." },
    },
    moments = {
      { on = "start", say = { "The heat watch", "Floor two, warm for a second. Floor three, warm for a second. Who's walking about at this hour without a pass?" } },
      { on = { "got", "steam", 1 }, say = { "The heat watch", "Steam on every floor. Somebody go and find that valve, I can't see a thing here." } },
      { on = { "failed", "unseen" }, enter = "operator", say = { "The heat watch", "That isn't a leak. Leaks don't have legs. I'm calling the surface!" },
        add = { "survive", id = "report", side = "axis", who = "operator", minutes = 4, text = { false, "The heat watch is reporting you. If it gets through, they flood the shaft. Kill it first." }, wins = { "", "They know what is under the ice. The shaft is flooded, and it has frozen over." } } },
      { on = { "failed", "report" }, say = { "A voice from the surface", "Under-Ice, you're breaking up. Did you say legs?" } },
    },
    setup = function(m) m.own.eyes = kit.spots(m, EYES) end,
    worked = function(m, t) if t.id == "steam" then m.own.steam = W.now() + m.tune.steam end end,
    tick = function(m, dt)
      local t = m.task("unseen")
      if t.state ~= "open" or W.now() < (m.own.steam or 0) then return end
      for i, p in ipairs(m.own.eyes) do
        if looks(i, W.now()) and kit.count(p, m.tune.near, "allied") > 0 then t.got = t.got + m.tune.warm * dt end
      end
    end,
    draw = function(m)
      local blind = W.now() < (m.own.steam or 0)
      for i, p in ipairs(m.own.eyes) do
        local on = looks(i, W.now()) and not blind
        local warm = on and kit.count(p, m.tune.near, "allied") > 0
        paint(on and 1 or 0.4, warm and 0.2 or on and 0.62 or 0.5, on and 0.15 or 0.6, on and 0.2 or 0.08)
        g.circle("fill", p.x, p.y, m.tune.near)
        kit.ring(p.x, p.y, m.tune.near, on and 1 or 0.5, on and 0.6 or 0.6, on and 0.2 or 0.7, 0.7)
        -- How long it stays like this.
        local at = (W.now() + i * 5.3) % ROUND
        local left = at < ON and 1 - at / ON or 1 - (at - ON) / (ROUND - ON)
        g.arc("fill", p.x, p.y, 26, -1.571, -1.571 + 6.283 * left)
      end
      for _, p in ipairs(m.task("steam").spots) do
        kit.box(p.x, p.y, 26, 26, 0.55, 0.3, 0.18)
        if blind and p.done then for i = 1, 8 do
          local rise = (W.now() * 0.4 + i / 8) % 1
          paint(0.9, 0.92, 0.95, 0.3 * (1 - rise))
          g.circle("fill", p.x + sin(i * 2) * 70 * rise, p.y - 170 * rise, 24 + 60 * rise)
        end end
      end
    end,
  }

  -- Sand Swimmers. The ground shakes, and nobody hears you dig. ------------------------------------------------------------------------------------------
  local sand_swimmers = {
    told = {
      brief = "Forty thousand people drive through the desert in a city on tracks. To catch it, you have to know where it's going, and the crews who look after its tracks know that. The ground shakes when the city goes by. Dig then, and at no other time. Then lie still until the crew comes, and leave none of them.",
      win = { NOTES, "A track crew didn't come back to the crawler city. I looked at the place where they stopped. The sand was quite smooth, apart from a wrench. I stood on it for a moment before I understood what I was standing on, and it let me go. I've thought about that a good deal." },
      loss = { NOTES, "The crew got back to the city, and it has turned south, with guns on every deck. The creatures followed it for a day and a night, and then they lay down in its tracks, which were still warm." },
    },
    own = true, strength = { 1, 0.75 },
    tune = { dig = 14, near = 1500, speed = 95, patience = 9, wide = 135 },
    deal = { allied = { { 0.5, from = { "north", 0.3, 0.42 } }, { 0.5, from = { "south", 0.3, 0.42 } } }, axis = { { 0.5, call = "crew" }, { 0.5, call = "help" } } },
    people = { crew = { unit = "enginseer", side = "axis", at = { 1, 0.5 }, with = { { "combat_servitor", 2 }, { "conscript", 5 } }, name = "The track master", group = "The track crew", wait = true, walks = true, hold = true } },
    tasks = {
      { "sneak", id = "unseen", text = "Don't let anybody see you before the crew is between you. Whoever has dug in can't be seen." },
      { "work", id = "dig", seconds = 14, r = 100, need = 3, spots = { { 0.42, 0.34, name = "Soft sand" }, { 0.53, 0.68, name = "Soft sand" }, { 0.64, 0.34, name = "Soft sand" } },
        text = "Dig in at the three places next to the tracks, but only while the city is near and the ground shakes. Otherwise they feel it on board." },
    },
    moments = {
      { on = "start", say = { "A lookout", "Crawler City, bridge. Sand, sand, and some more sand to the left. Holding course." } },
      { on = function(m) return (m.own.noise or 0) > 3 end, say = { "A lookout", "Something is ticking on the ground plates. Probably a stone in the tracks." } },
      { id = "crew", on = function(m) return m.own.city and m.own.city < m.along("allied", -0.1) end, call = { "axis", "crew", nil, 8 }, run = function(m)
        S.enter(m, "crew")
        S.send(m, "crew", "edge", true)
        S.task(m, { "kill", id = "crew", who = "crew", text = "The track crew is coming down the road. Kill all of them. If one gets back to the city, it changes its course.", wins = "None of the crew are left, and you know where the city is going.",
          loses = { "", "One of the crew got away, and the city has changed its course." } })
      end, say = { "The track master", "Out you go. Check every link, and stay on the road. I don't like how smooth the sand is there." } },
      { on = { "failed", "unseen" }, call = { "axis", "help", nil, 8 }, say = { "A lookout", "Movement in the sand! Send somebody back there, and get that crew in!" } },
    },
    tick = function(m, dt)
      local own, t, digs = m.own, m.task("dig"), m.task("unseen")
      own.city = (own.city or m.along("allied", 1.25)) - m.tune.speed * dt
      local holes = {}
      for _, p in ipairs(t.spots) do
        if p.done then holes[#holes + 1] = p
        elseif p.busy and math.abs(own.city - p.x) > m.tune.near then
          p.got, own.noise = max(0, (p.got or 0) - dt), (own.noise or 0) + dt
        end
      end
      kit.hide(m, holes, m.tune.wide)
      if (own.noise or 0) > m.tune.patience then digs.heard = true end
    end,
    draw = function(m)
      for _, p in ipairs(m.task("dig").spots) do
        paint(0.42, 0.33, 0.2, p.done and 0.9 or 0.35)
        g.ellipse("fill", p.x, p.y, m.tune.wide, m.tune.wide * 0.6)
        if p.done then
          paint(0.3, 0.23, 0.14)
          for i = 1, 7 do g.ellipse("line", p.x + cos(i) * 60, p.y + sin(i) * 34, 30, 14) end
        end
      end
      -- The city: a wall of steel along the northern edge.
      local x = m.own.city
      if not x then return end
      local shake = sin(W.now() * 31) * 2
      paint(0.05, 0.05, 0.05, 0.6)
      g.rectangle("fill", x - 900, 0, 1800, 150)
      paint(0.32, 0.29, 0.25)
      g.rectangle("fill", x - 890, shake, 1780, 104)
      for i = 0, 17 do
        paint(0.16, 0.15, 0.14)
        g.rectangle("fill", x - 880 + i * 98 + (W.now() * 60) % 98 - 49, 98, 60, 40)
        paint(1, 0.85, 0.5, 0.8)
        g.rectangle("fill", x - 860 + i * 98, 30 + shake + i % 3 * 18, 16, 10)
      end
    end,
  }

  -- Loud Prey. They grow again where they fall, and they are delighted. ------------------------------------------------------------------------------------
  local loud_prey = {
    told = {
      brief = "Where an Ork dies, others grow from the ground. So if the swarm lives next to them, it will never go hungry again. The squig farms on Da Big Scrap feed half the moon. Overrun them. The Orks will come from everywhere to be there, and they'll enjoy it.",
      win = { NOTES, "They've fenced in the squig farms, or something very like it. New Orks come up out of the ground there, and shout, and are eaten, about forty a day. I asked one across the fence what he thought of it. He said that it was the best posting he'd ever had." },
      loss = { NOTES, "The Orks held Squig Town, and they've had such fun that they're looking for the swarm all over the moon. They came through my camp as well. They asked very politely where the bugs were, and I pointed the wrong way. I've been thinking about why." },
    },
    strength = { 1, 1.2 }, tune = { minutes = 6.5, sprouts = 42, mob = 4 },
    change = { guns = { text = "Overrun both farms, one after the other. There are three times as many of you as usual.", wins = "The squig farms are yours, and there will always be something to eat there." }, time = { text = { false, "Every Ork on the moon is on his way. Be done before they are here." } } },
    tasks = {
      { "work", id = "spores", seconds = 7, need = false, spots = { { 0.4, 0.3, name = "Something is growing" }, { 0.56, 0.72, name = "Something is growing" }, { 0.72, 0.3, name = "Something is growing" } },
        text = "New Orks grow in three places. Wherever your creatures have eaten the ground bare, no more of them come up." },
    },
    moments = {
      { on = "start", say = { "The squig farmer", "BUGZ! HUNDREDZ OF 'EM! SOMEBODY GET MY BROTHERZ! GET EVERYBODY'S BROTHERZ!" } },
      { on = function(m) return (m.own.grown or 0) > 0 end, say = { "A very new Ork", "OI OI! WOT'S ALL DIS? IS DIS A FIGHT? BEST DAY EVER!" } },
      { on = { "zone", "second", "allied" }, say = { "The squig farmer", "DEY'Z ATE MY PRIZE SQUIG! RIGHT! I'M ENJOYIN' DIS EVEN MORE NOW!" } },
      { on = { "minute", 4 }, troops = { "axis", { { unit = "stormboy", n = 6 }, { unit = "slugga_boy", n = 8, leader = "nob" } } }, say = { "Somebody's brother", "WE 'EARD DERE WOZ A FIGHT! DID WE MISS IT?" } },
    },
    setup = function(m) m.zone("second").name, m.zone("third").name, m.own.next = "The squig pens", "The breeding pits", W.now() + 25 end,
    tick = function(m)
      if W.now() < m.own.next then return end
      m.own.next = W.now() + m.tune.sprouts
      for _, p in ipairs(m.task("spores").spots) do
        if not p.done and W.battle.room("axis") >= m.tune.mob then
          m.put("axis", { { "slugga_boy", m.tune.mob } }, p.x, p.y + 40)
          m.own.grown = (m.own.grown or 0) + 1
        end
      end
    end,
    draw = function(m)
      for k, p in ipairs(m.task("spores").spots) do
        paint(p.done and 0.3 or 0.2, p.done and 0.24 or 0.3, 0.14)
        g.ellipse("fill", p.x, p.y, 86, 58)
        for i = 1, p.done and 0 or 11 do
          local grown = 0.6 + 0.4 * sin(W.now() * 1.5 + i + k)
          local x, y = p.x + cos(i * 2.4) * 18 * math.sqrt(i), p.y + sin(i * 2.4) * 12 * math.sqrt(i)
          paint(0.62, 0.6, 0.42)
          g.rectangle("fill", x - 3, y - 6, 6, 12)
          paint(0.36, 0.62, 0.2)
          g.ellipse("fill", x, y - 8, 11 * grown + 3, 7 * grown + 2)
        end
      end
    end,
  }

  -- The Other Swarm. They are asleep, and one of them must not wake up before you are there. ----------------------------------------------------------------
  local COCOONS = { { 0.36, 0.24 }, { 0.5, 0.78 }, { 0.62, 0.22 }, { 0.78, 0.6 } }
  local function wake(m, group)
    if group.awake then return end
    group.awake = true
    W.conditions.kit.wake(group)
    m.own.awake = m.own.awake + 1
  end
  local the_other_swarm = {
    told = {
      brief = "Something of your own kind is asleep on the space hulk, and it doesn't know you. When it wakes up it will be hungry, and there isn't enough for two. One of them leads the others. Find its cocoon while they sleep. Keep away from the sleepers, because each one you touch wakes the rest of its brood.",
      win = { NOTES, "I'd read that two hive fleets always fight. It isn't so simple. Ours found the other one's leader asleep, and for a long while it only stood over the cocoon and touched it. I've written ours. I'm going to leave that word in." },
      loss = { NOTES, "There are two swarms now. The other one is paler and quicker, and it left the hulk within the hour. It passed my camp without looking at it. Ours would have looked. I was almost offended." },
    },
    own = true, strength = { 1, 1.1 },
    tune = { near = 150, noise = 5, tough = 3, calls = 24, share = 0.6 },
    deal = { axis = { { 0.34, from = "second" }, { 0.33, from = "first" }, { 0.33, from = "third" } } },
    tasks = {
      { "work", id = "find", spots = COCOONS, need = false, seconds = 6, r = 95, open = true, text = "One of the four large cocoons holds the one that leads them. Go close and find out which." },
      { "work", id = "asleep", spots = {}, need = false, seconds = 1, text = "Let the others sleep. Any brood that is hurt, or that has you next to it for some seconds, wakes up." },
    },
    moments = {
      { on = "start", say = { "The hulk", "Tick. Tick. Tick.", "something is dripping" } },
      { on = function(m) return m.own.awake == 1 and m.own.awake < m.own.broods end, say = { "The hulk", "Tick tick. Tick tick.", "it isn't dripping" } },
      { id = "found", on = function(m) return m.own.found end, close = { "asleep", "done" }, run = function(m)
        local p = m.task("find").spots[m.own.right]
        local ids = m.put("axis", { { "broodlord", 1 } }, p.x, p.y, "kraken")
        W.state.mission.story.people.other = ids
        local s = A.by_id(ids[1])
        s.name, s.maxHealth = "The Other One", s.maxHealth * m.tune.tough
        s.health, m.own.next = s.maxHealth, W.now() + m.tune.calls
        S.task(m, { "kill", id = "other", who = "other", text = "It is awake. Bring it down before it has woken all of the others.", wins = "The one that leads them lies at your feet, and the others don't move any more." })
        S.task(m, { "survive", id = "leaves", side = "axis", minutes = 5, least = 0, text = { false, "When enough of them are awake, they leave the hulk together." }, wins = { "", "The other swarm has woken up, and it has left the hulk." } })
      end, say = { "The hulk", "Hello? Hello? Hello? Hello? Hello?", "in a voice you don't know" } },
    },
    setup = function(m)
      m.own.right, m.own.awake, m.own.broods = W.rng("story")(#COCOONS), 0, #G.all("axis")
      for _, group in ipairs(G.all("axis")) do W.conditions.kit.sleep(group) end
    end,
    worked = function(m, t, i)
      if t.id ~= "find" then return end
      if i == m.own.right then m.own.found = true else m.say("Nothing in it but water") end
    end,
    tick = function(m, dt)
      local own = m.own
      for _, group in ipairs(G.all("axis")) do
        if group.sleeps then
          local near, hurt = false, false
          for _, s in ipairs(G.men(group)) do
            if s.creature then
              Creatures.freeze(s, 0.9)
              Creatures.mood(s, "asleep", 0.9)
            end
            hurt = hurt or s.health < s.maxHealth - 1
            near = near or kit.count(s, m.tune.near, "allied") > 0
          end
          group.stirs = near and (group.stirs or 0) + dt or max(0, (group.stirs or 0) - dt)
          if hurt or group.stirs > m.tune.noise or own.next and W.now() > own.next then
            if own.next and W.now() > own.next then own.next = W.now() + m.tune.calls end
            wake(m, group)
          end
        end
      end
      if not own.found and own.broods > 0 and own.awake / own.broods >= m.tune.share and own.awake > 1 then m.over("axis", { "", "Too many of them have woken up, and they are leaving the hulk." }) end
    end,
    draw = function(m)
      for i, p in ipairs(m.task("find").spots) do
        local open = p.done and (i ~= m.own.right or m.own.found)
        paint(0.12, 0.08, 0.1)
        g.ellipse("fill", p.x, p.y, 62, 44)
        paint(open and 0.2 or 0.62, open and 0.15 or 0.5, open and 0.16 or 0.42)
        g.ellipse("fill", p.x, p.y, 55, 38 + (open and 0 or sin(W.now() * 0.8 + i) * 2))
        paint(0.3, 0.2, 0.22)
        g.setLineWidth(3)
        for k = -2, 2 do g.arc("line", "open", p.x + k * 18, p.y, 34, -1.2, 1.2) end
        g.setLineWidth(1)
      end
      for _, group in ipairs(G.all("axis")) do
        local x, y = G.centre(group)
        if group.sleeps and x then kit.ring(x, y - 40, 7 + 3 * sin(W.now() * 2 + group.id), 0.8, 0.85, 1, 0.8) end
      end
    end,
  }

  -- Ten Thousand Mouths. A street that is eaten feeds the next attack. A street that is burnt feeds nobody. ------------------------------------------------------
  local STREETS = { "Mill Lane", "Harrow Street", "Pump Street", "Baker's Row", "The market", "Chapel Street", "Weighhouse Lane", "Bridge Street", "The bridge to Silo Row" }
  local ten_thousand_mouths = {
    told = {
      brief = "The harvest of a whole world is stored in Silo Row, and the only bridge to it is in Harrow Town. Ten thousand people live there. Take the town a street at a time. Each street you eat pays for the attack on the next one. They've understood that as well, and they have oil.",
      win = { NOTES, "They have the grain. The town is empty, and it's tidy, like a plate. In a kitchen on Mill Lane the table was laid for six. I sat down at it to write this. One of the small ones came in, looked at me, ate the bread, and left. I wasn't on the list today." },
      loss = { NOTES, "The people of Harrow Town burned their harvest and then their houses, and walked into the river. The swarm got one street. I keep calling it a defeat, and I keep forgetting whose." },
    },
    tune = { warns = 16, every = 70, first = 100, most = 4, feeds = 2, mines = 0.3 },
    change = { blocks = { text = "Take the town, one street after another. You can only take one that lies beside a street you hold.", wins = "The town is yours, and so is the bridge to Silo Row." }, time = { text = { false, "The last grain trucks leave when they have finished loading." }, wins = { "", "The last of the grain has gone over the bridge, and the bridge is down." } } },
    tasks = { { "work", id = "burnt", spots = {}, need = false, seconds = 1, text = "They burn a street rather than lose it. Take it quickly once they pour the oil, because burnt streets feed nobody, and with four of them gone the fire takes the silos as well." } },
    moments = {
      { on = "start", say = {
        { "The mayor", "Every house has a can of oil now. If they're in your kitchen, you light it and go out at the back. That's all there is to it." },
        { "A baker", "And the bread?" },
        { "The mayor", "The bread first, Tomas." },
      } },
      { on = function(m) return m.own.eaten == 1 end, say = { "The mayor", "They've had Mill Lane, or whichever it was, and there are more of them now than before. You see how this works." } },
      { on = function(m) return m.own.lit == 1 end, say = { "A baker", "That was my street. It was a good street. Let them eat that." } },
      { on = { "zone", "thirdmiddle", "allied" }, say = { "The mayor", "They're at the bridge. Light the silos, Tomas. Tomas?" } },
    },
    setup = function(m)
      m.own.lit, m.own.eaten, m.own.next = 0, 0, W.now() + m.tune.first
      for i, id in ipairs(m.task("blocks").zones) do m.zone(id).name = STREETS[i] end
    end,
    zone = function(m, z, side)
      if side ~= "allied" or z.burnt then return end
      z.note, z.pours = nil, nil
      m.own.eaten = m.own.eaten + 1
      W.cards.gain("allied", m.tune.feeds, z.x, z.y)
    end,
    tick = function(m)
      local own = m.own
      m.task("burnt").got = own.lit
      for _, id in ipairs(m.task("blocks").zones) do
        local z = m.zone(id)
        if z.pours and z.owner ~= "allied" and W.now() > z.pours then
          z.pours, z.burnt, z.note, own.lit = nil, true, "burnt", own.lit + 1
          for i = 0, 5 do QM.Fire.start(z.x + (i % 3 - 1) * 330, z.y + (i < 3 and -90 or 90), { size = 7, time = 45 }) end
          m.count("burnt", own.lit)
          m.say(z.name .. " is burning")
          if own.lit >= m.tune.most then return m.over("axis", { "", "The fire has gone from street to street, and it has reached the silos." }) end
        elseif z.pours then z.note = ("oil, %d"):format(math.ceil(z.pours - W.now())) end
      end
      if W.now() < own.next then return end
      own.next = W.now() + m.tune.every
      -- The street that you are closest to having.
      local best
      for _, id in ipairs(m.task("blocks").zones) do
        local z = m.zone(id)
        if z.owner == "axis" and not z.burnt and not z.pours and m.can_take(z, "allied") and z.n.allied > 0 and (not best or z.got > best.got) then best = z end
      end
      if best then
        best.pours = W.now() + m.tune.warns
        m.say("They are pouring oil in " .. best.name:gsub("^The ", "the "))
      end
    end,
  }

  return {
    harvest = harvest, old_enemy = old_enemy, nest = nest, adaptive_response = adaptive_response, green_meets_green = green_meets_green, beneath_the_ice = beneath_the_ice,
    sand_swimmers = sand_swimmers, loud_prey = loud_prey, the_other_swarm = the_other_swarm, ten_thousand_mouths = ten_thousand_mouths,
  }
end
