-- The first act of the Tyranids' story. kit: what the_feeding.lua shares.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local min = math.min

return function(kit)
  local paint, NOTES = kit.paint, kit.notes

  -- Cargo. The doors open to one voice only, and the crew must not know whose it is by now. ------------------------------------------------
  local function runner(m, n)
    S.enter(m, "runner" .. n)
    S.task(m, { "escort", id = "runs" .. n, side = "axis", who = "runner" .. n, place = "edge", leaves = true, alone = "always", name = "The lifeboats", them = "One of the crew",
      text = { false, "One of the crew is running for the lifeboats to tell the port what he has seen. Stop him." }, wins = { "", "One of the crew got off the ship, and he is telling people about you." } })
  end
  local cargo = {
    told = {
      brief = "The ship lies still. Under it are thirty thousand people, and a barge is about to take the ore down to them. Every door between the holds and the barge is locked, and they open when the captain tells them to. She talks in her cabin all day. Listen to her until you can do it too, and then go.",
      win = { NOTES, "Specimen one left the ore ship by barge. I've listened to the door records: the captain ordered them open at 0310, in her own voice. She'd been in her cabin with the door locked since midnight. I must have made a mistake with the time." },
      loss = { NOTES, "One man of the crew reached the port and told them that something in the hold talks. They gave him soup. I have written down every word. The cocoon in the ore is open, and what was in it wasn't quite finished." },
    },
    own = true, strength = { 1, 0.6 },
    tune = { listen = 14, near = 190, gaunts = 6, again = 60 },
    deal = { axis = { { 0.4, from = "second" }, { 0.35, from = "third" }, { 0.25, call = "alarm" } } },
    people = {
      caller = { unit = "caller", instead = "lictor", at = { 0.02, 0.5 } },
      gaunts = { unit = "termagant", n = 6, at = { 0, 0.62 }, group = "Six Gaunts" },
      runner1 = { unit = "conscript", side = "axis", at = { 0.72, 0.3 }, name = "The bosun", hold = true, wait = true },
      runner2 = { unit = "conscript", side = "axis", at = { 0.74, 0.7 }, name = "A stoker", hold = true, wait = true },
    },
    tasks = {
      { "sneak", id = "unseen", text = "The crew doesn't know what is on board. Stay out of their sight. Nobody sees what is behind him." },
      { "work", id = "listen", who = "caller", spots = { { 0.42, 0.24, door = true, name = "The captain's cabin" } }, seconds = 14, r = 190, open = true,
        text = "The doors only open when the captain tells them to. Bring the Caller to her cabin, and let it listen to her for a while." },
      { "survive", id = "alive", who = "caller", least = 1, loses = { "", "The Caller is dead, and the others don't know where to go." } },
    },
    moments = {
      { on = "start", say = {
        { "Captain Vould", "All doors stay locked. Nobody walks alone, and nobody opens anything unless it's me who tells him to.", "over the ship's speakers" },
        { "The bosun", "That's eleven gone since Lament. The captain says rats. I've never seen a rat fold a uniform." },
      } },
      { on = function(m) return (m.task("listen").spots[1].got or 0) > 3 end, say = { "Captain Vould", "Personal log. I hear it walk above me at night. It stops when I stop talking, so I talk.", "behind her door" } },
      { on = { "done", "listen" }, say = {
        { "caller", "All hands, this is the captain. Open the doors.", "in the captain's voice" },
        { "The bosun", "Aye, Captain. All doors." },
        { "Captain Vould", "I didn't say that. Who said that?", "behind her door" },
      }, add = {
        { "reach", id = "caller", who = "caller", need = 1, place = "far", leaves = true, name = "The barge", text = "The doors are open. Get the Caller on the barge, at the far end of the ship." },
        { "reach", id = "gaunts", need = 6, place = "far", leaves = true, name = "The barge", text = "Get six of your other creatures on the barge as well.", loses = { "", "Too few of your creatures are left to go down to Vesper." } },
      } },
      { on = { "failed", "unseen" }, call = { "axis", "alarm", { "north", 0.86, 0.95 }, 8 }, run = function(m) runner(m, 1) end, say = { "The bosun", "It isn't rats! Emperor help us, it's in the corridor! I'm getting off this ship!" } },
      { id = "second_man", on = function(m) return m.task("runs1") and m.task("runs1").state == "failed" and m.own.first_down and kit.since(m.own.first_down) > m.tune.again end,
        run = function(m) runner(m, 2) end, say = { "A stoker", "They got the bosun. I'm going, and you can lock me up for it down there!" } },
    },
    failed = function(m, t) if t.id == "runs1" then m.own.first_down = W.now() end end,
    done = function(m, t)
      if (t.id == "caller" or t.id == "gaunts") and m.task("caller").state == "done" and m.task("gaunts").state == "done" then
        m.over("allied", { "The barge has left, and nobody on it knows what it carries.", "" })
      elseif t.id == "caller" then m.close(m.task("alive"), "done") end
    end,
    draw = function(m)
      local x, high, open = m.along("allied", 0.6), QM.Camera.height(), m.task("listen").state == "done"
      for i = 0, math.floor(high / 60) do
        local y = i * 60
        local gate = math.abs(y + 30 - high / 2) < 100
        if not (gate and open) then
          paint(0.08, 0.08, 0.09)
          g.rectangle("fill", x - 22, y, 44, 60)
          paint(gate and 0.5 or 0.27, gate and 0.36 or 0.28, gate and 0.12 or 0.3)
          g.rectangle("fill", x - 18, y + 2, 36, 56)
        end
      end
      paint(open and 0.4 or 1, open and 1 or 0.2, 0.2)
      g.circle("fill", x, high / 2 - 120, 8)
      local p = m.task("listen").spots[1]
      if not p.done then
        for i = 1, 3 do kit.ring(p.x, p.y, (W.now() * 40 + i * 60) % 180, 0.9, 0.85, 0.6, 0.35) end
      end
    end,
  }

  -- Reclamation. Whoever left his dead here comes back for them, and one of the dead isn't. ---------------------------------------------------
  local reclamation = {
    told = {
      brief = "The Shepherd is awake and calls, and there is hardly anybody to hear it. More can be grown, but not from nothing. Two armies fought on Customs Row today and left what they didn't need. Both of them will be back for it.",
      win = { NOTES, "Two armies went to collect their dead from Customs Row and found it clean. No blood, no boots. In the middle stood a creature I haven't seen before, a head taller than the rest, and the others walked round it in circles. I've called it the Shepherd." },
      loss = { NOTES, "They burned the bodies on Customs Row before the creatures were done. There are fewer of them than I thought, and they're thin. I found I was sorry, and I've crossed that out twice." },
    },
    strength = { 1, 0.9 }, tune = { minutes = 11, need = 80, bodies = 112, each = false },
    deal = { axis = { { 0.35, from = "third" }, { 0.35, at = 3.5 }, { 0.3, call = "vox" } } },
    change = { eat = { text = "Eat 80 bodies before both armies come back for them. Creatures eat what lies near them when nobody is there to fight, and Rippers are the quickest.", wins = "The swarm has eaten well, and it can grow." } },
    people = {
      shepherd = { unit = "shepherd", instead = "warrior_ranged", at = { 0.05, 0.5 } },
      wounded = { unit = "sergeant", side = "axis", at = { 0.62, 0.78 }, name = "A wounded sergeant", hold = true },
      orks1 = { unit = "nob", side = "axis", at = { 0.95, 0.25 }, with = { { "slugga_boy", 8 } }, group = "Looters", scale = true, wait = true },
      orks2 = { unit = "nob", side = "axis", at = { 0.95, 0.75 }, with = { { "shoota_boy", 8 } }, group = "More looters", scale = true, wait = true },
    },
    tasks = {
      { "survive", id = "vox", side = "axis", who = "wounded", seconds = 100, text = { false, "One of the dead is moving. He is trying to mend his vox, and when he has, more of them come. Find him." } },
    },
    moments = {
      { on = "start", say = { "wounded", "Is anybody there? I'm under the crane, and I can't feel my legs. I think I can fix the vox. Please don't leave me with these." } },
      { on = { "done", "vox" }, call = { "axis", "vox", nil, 8 }, say = { "wounded", "It works! Customs Row, one alive. There's something here. It's eating them. Bring fire." } },
      { on = { "failed", "vox" }, say = { "A clerk on the vox", "Customs Row, say again? Customs Row? Put them down as lost." } },
      { on = { "minute", 5.5 }, enter = { "orks1", "orks2" }, say = {
        { "A loud voice", "OI! DOSE IS OUR DEAD GITZ! WE WUZ GONNA NICK DEIR TEEF!" },
        { "A Guardsman", "Never mind the Orks, they're not even shooting at us. Look at the ground. Burn it, burn it all!" },
      } },
    },
  }

  -- The Warren. Somebody is digging from the other side as well. ------------------------------------------------------------------------------
  local HOLES = { { 0.3, 0.26 }, { 0.4, 0.78 }, { 0.54, 0.4 }, { 0.66, 0.78 }, { 0.78, 0.24, name = "Knocking" } }
  local function opened(m, i)
    local dig, fill = m.task("dig"), m.task("fill")
    local p = dig.spots[i]
    p.name = "Filled tunnel"
    fill.spots[#fill.spots + 1] = { x = p.x, y = p.y, name = "Open tunnel", hole = i }
    local _, group = m.put("allied", { { "termagant", m.tune.brood } }, p.x, p.y + 60)
    if group then group.name = "From below" end
    m.count("tunnels", dig.got)
    m.say("The tunnel is open")
  end
  local the_warren = {
    told = {
      brief = "Ships fly from this moon to the docks, through a gate that nobody else uses. Prisoners have dug tunnels to their landing field, and soldiers are filling them in with rubble. Rubble can be dug out again. Hold three of the tunnels open at the same time, and they'll never close them all.",
      win = { NOTES, "The wardens report that the tunnels under The Warren are open again, and that they were dug from below. It asked nothing and left no tracks but one. I've sent them my advice. They want to know first who's going to pay for the rubble." },
      loss = { NOTES, "The tunnels are full of rubble again, and there's a guard on each. The creatures stood in front of the last one for an hour after it was closed. I timed it. I don't think that they were waiting for anything I would recognise." },
    },
    own = true,
    strength = { 1.1, 0.6 }, tune = { dig = 14, fill = 16, brood = 6, minutes = 11 },
    deal = { axis = { { 0.35, from = "second" }, { 0.35, from = "third" }, { 0.3, at = 3 } } },
    people = { diggers = { unit = "conscript", side = "axis", n = 5, at = { 0.8, 0.27 }, name = "A prisoner", group = "Prisoners with spoons", hold = true } },
    tasks = {
      { "survive", id = "time", side = "axis", minutes = 11, least = 0, text = { false, "Then the Guard bring up the last of the rubble. Every tunnel that is open by that time stays open." } },
    },
    moments = {
      { on = "start", say = {
        { "A sergeant", "Five holes, and we've filled them all. If one opens up again, put it back the way it was, and don't look in." },
        { "diggers", "Keep knocking, lads. If somebody's knocking back, we're nearly through.", "from under the ground" },
      } },
      { on = { "got", "dig", 1 }, say = { "A sergeant", "That one was closed. I closed it myself! Get the shovels." } },
      { on = function(m) return m.task("dig").spots[5].done end, say = { "diggers", "We're through! Good evening, gentlemen, you wouldn't happen to know the way to the docks? Oh. Oh no." } },
    },
    setup = function(m)
      local list = kit.spots(m, HOLES, 60)
      for _, p in ipairs(list) do p.name = p.name or "Filled tunnel" end
      m.own.fill = {}
      m.add("work", { id = "dig", spots = list, need = 3, seconds = m.tune.dig,
        text = { "Dig out three of the five tunnels, and keep them open. Somebody is digging towards you at the last one, and he does the work for you as long as nobody eats him.", false },
        wins = { "Three of the tunnels are open, and there is nothing left to fill them with.", "" } })
      m.add("work", { id = "fill", side = "axis", spots = {}, need = false, seconds = m.tune.fill, text = { false, "The Guard fill in every open tunnel they can get to. Stay with them." } })
      m.count("tunnels", 0)
    end,
    tick = function(m, dt)
      -- Whoever digs there doesn't know for whom.
      local p, ids = m.task("dig").spots[5], S.ids("diggers")
      if p.done then return end
      if kit.fit(ids) > 0 then p.got = (p.got or 0) + dt * m.tune.dig / 170 end
      if (p.got or 0) >= m.tune.dig and kit.fit(ids) > 0 then
        p.done, m.task("dig").got = true, m.task("dig").got + 1
        opened(m, 5)
      end
    end,
    worked = function(m, t, i)
      if t.id == "dig" then return opened(m, i) end
      if t.id ~= "fill" then return end
      local dig = m.task("dig")
      local p = dig.spots[t.spots[i].hole]
      p.done, p.got, dig.got = nil, 0, dig.got - 1
      m.count("tunnels", dig.got)
      m.say("They have filled in a tunnel")
    end,
    done = function(m, t)
      if t.id ~= "time" then return end
      local n = m.task("dig").got
      if n > 0 then m.over("allied", { n == 1 and "One of the tunnels has stayed open." or "Some of the tunnels have stayed open.", "" })
      else m.over("axis", { "", "All of the tunnels are filled in." }) end
    end,
    draw = function(m) for _, p in ipairs(m.task("dig").spots) do kit.hole(p.x, p.y, p.done) end end,
  }

  -- Thin the Herd. Three ways off the refinery, and one of the groups can shoot. ------------------------------------------------------------------
  local HERD = { "shift", "families", "foremen" }
  local function settled(m)
    if m.own.caught + m.own.escaped == #HERD then
      m.over("allied", { m.own.escaped == 0 and "Nobody is left to say what they saw." or "Only one of the groups got through, and nobody believes them.", "" })
    end
  end
  local thin_the_herd = {
    told = {
      brief = "Workers on Gant's Furnace have found what was left of somebody, and it was very clean. Now they want to tell people. They leave in three groups, each by another way, and one of them has soldiers with it. Whoever doesn't arrive can't tell anybody.",
      win = { NOTES, "Three groups left the refinery to report what they'd found. The report never came, and I know what's in it only because I went and looked at the pipe myself. It was very clean work. I use that word as a scientist." },
      loss = { NOTES, "The workers from Gant's Furnace have told everybody who would listen. The port has doubled its patrols. The swarm has let them go, or it can't count to three yet. I'm not sure which I would prefer." },
    },
    own = true, strength = { 1, 0.6 },
    deal = { axis = { { 0.4, from = "second" }, { 0.35, from = "third" }, { 0.25, call = "shots" } } },
    people = {
      shift = { unit = "conscript", side = "axis", n = 8, at = { 0.55, 0.16 }, group = "The night shift", hold = true, leaves = true, walks = true },
      families = { unit = "conscript", side = "axis", n = 8, at = { 0.4, 0.84 }, group = "Clerks and cooks", hold = true, leaves = true, walks = true },
      foremen = { unit = "sergeant", side = "axis", at = { 0.62, 0.55 }, with = { { "cadian", 7 }, { "conscript", 3 } }, group = "The foremen, and soldiers", leaves = true, walks = true },
    },
    moments = {
      { on = "start", say = {
        { "A foreman", "It was on the pipe at section nine. It was only the bones, and they were in the right order. We're going to the port, all of us, and we'll say so." },
        { "A sergeant", "Not on one road. Split up. If something's out there, it can't be everywhere." },
      } },
      { on = { "minute", 1.4 }, send = { "shift", { 0.93, 0.06 }, true }, say = { "A foreman", "Night shift, off you go, over the northern pipes. Don't stop for anything that asks you to." } },
      { on = { "minute", 2.6 }, send = { "families", { 0.02, 0.95 }, true }, say = { "A cook", "We'll go the long way round, south, behind the tanks. Nobody ever looks there." } },
      { on = { "minute", 4 }, send = { "foremen", "far", true }, say = { "A sergeant", "That's us. Down the road, in the middle, guns out." } },
      { on = function(m) return m.own.caught > 0 end, call = { "axis", "shots", { "north", 0.7, 0.8 }, 8 }, say = { "A sergeant", "Night shift? Cooks? Somebody answer. We're going to have to run." } },
    },
    setup = function(m)
      m.own.caught, m.own.escaped = 0, 0
      for _, id in ipairs(HERD) do
        S.task(m, { "kill", id = id, who = id, text = ({ shift = "Stop the night shift. They leave first, over the pipes in the north.", families = "Stop the clerks and cooks. They go the other way, past you in the south.",
          foremen = "Stop the foremen. They take the road, and soldiers go with them." })[id] })
      end
      m.count("caught", 0)
      m.count("escaped", 0)
    end,
    -- One of them is enough to tell it.
    failed = function(m)
      m.own.escaped = m.own.escaped + 1
      m.count("escaped", m.own.escaped)
      m.say("Somebody has got away")
      if m.own.escaped >= 2 then return m.over("axis", { "", "Two of the groups have got away, and they are telling everybody." }) end
      settled(m)
    end,
    done = function(m)
      m.own.caught = m.own.caught + 1
      m.count("caught", m.own.caught)
      settled(m)
    end,
    tick = function(m)
      for _, id in ipairs(HERD) do
        local s, t = S.who(id), m.task(id)
        if s then t.x, t.y, t.name = s.x, s.y, G.of(s) and G.of(s).name end
      end
    end,
    draw = function(m)
      -- Where they found it.
      local x, y = m.along("allied", 0.5), QM.Camera.height() * 0.36
      paint(0.78, 0.74, 0.62)
      for i = 0, 9 do g.ellipse("fill", x + i * 9, y + (i % 2) * 4, 3, 9) end
      g.circle("fill", x - 12, y + 2, 8)
    end,
  }

  -- First Voice. They have to be alive, and they have to have been talking. ------------------------------------------------------------------------
  local TALK = {
    { "A docker", "My sister's got a place on the Saint Aldate. She says they've got real beds. Nobody's ever seen it, mind." },
    { "A crane driver", "I say good night to the crane. You would too, if you'd been up there with it for nineteen years." },
    { "A docker's boy", "If you say please, they have to answer you. That's the law on the vox. My dad told me." },
    { "A tally clerk", "One more crate, and then I'm going home. I said that an hour ago. I say it every night." },
    { "An old docker", "Hello? Is that you, Tam? Don't creep up on me like that. Tam?" },
  }
  local first_voice = {
    told = {
      brief = "The Caller has one call, and it says it again and again. The dead only give it words. To say something new it needs people who talk to each other, and it needs them alive. There are dock workers on the night shift at Berth Nineteen. Three will do. Nobody may notice.",
      win = { NOTES, "Three dockers are missing from Berth Nineteen. Tonight somebody asked for me at the gate, by my first name, very politely. There was nobody there. The guard says that it sounded like one of the dockers, and then like another one of them." },
      loss = { NOTES, "It was seen at Berth Nineteen, and the dockers ran. It was left with one word. I've heard it on the vox since, over and over, at every pitch. Please. Please. Please. It isn't good at it yet." },
    },
    own = true,
    tune = { take = 7, hunters = 2, run = 50 },
    people = { caller = { unit = "caller", instead = "lictor", at = { 0.03, 0.55 } } },
    tasks = {
      { "sneak", id = "unseen", text = "Nobody may notice. Nobody there sees what is behind him." },
      { "work", id = "take", who = "caller", need = 3, seconds = 7, r = 85, open = true, spots = { { 0.3, 0.28, name = "A docker" }, { 0.44, 0.74, name = "A crane driver" }, { 0.56, 0.24, name = "A docker's boy" }, { 0.68, 0.76, name = "A tally clerk" }, { 0.8, 0.42, name = "An old docker" } },
        text = "Take three of the five dock workers alive. The Caller has to come close and stay a moment, and the others can keep the guards away from it.", wins = "The Caller has heard enough, and it can put words together." },
      { "survive", id = "alive", who = "caller", least = 1, loses = { "", "The Caller is dead, and nobody else can learn to talk." } },
    },
    moments = {
      { on = "start", say = { "A guard", "Night shift's on the quay. Five of them, all where they should be. Wave if you see anything, lads." } },
      { on = { "got", "take", 1 }, say = { "A guard", "One of the lamps has gone out down there. No, leave it. It's only a lamp." } },
      { on = { "got", "take", 2 }, say = { "caller", "Hello? Is that you? Don't creep up on me like that.", "in somebody's voice" } },
      { on = { "failed", "unseen" }, say = { "A guard", "There's something on the quay! Run! Everybody off the quay!" },
        add = { "survive", id = "run", side = "axis", seconds = 100, least = 0, text = { false, "They have seen you, and the dock workers are running for the end of the quay." }, wins = { "", "The dock workers have got away, and the Caller has learned one word." } } },
    },
    setup = function(m) m.own.said = {} end,
    tick = function(m)
      if m.unaware("axis") then m.patrol("axis") end
      for i, p in ipairs(m.task("take").spots) do
        if not m.own.said[i] and (p.got or 0) > 0 then
          m.own.said[i] = true
          S.say(TALK[i][1], TALK[i][2])
        end
      end
    end,
    draw = function(m)
      for i, p in ipairs(m.task("take").spots) do
        if not p.done then
          paint(1, 0.88, 0.55, 0.12)
          g.circle("fill", p.x, p.y, 85)
          m.crowd(p.x, p.y, 1)
          kit.box(p.x + 34, p.y - 8 + i % 2 * 14, 34, 24, 0.46, 0.36, 0.22)
        end
      end
    end,
  }

  -- Cellar. They are looking for a leak. Give them one. ------------------------------------------------------------------------------------------
  local PARTIES = { "party1", "party2", "party3" }
  local ROUND = { { 0.78, 0.3 }, { 0.62, 0.72 }, { 0.5, 0.3 }, { 0.3, 0.55 } }           -- the way they search, and the pool is at its end
  local function found(m)
    if m.own.found then return end
    m.own.found = true
    m.call("axis", "flames")
    m.add("destroy", { id = "burn", side = "axis", things = { "pool" }, text = { false, "They know where the pool is, and they are bringing flamers. Keep them away from it." }, wins = { "", "They have burned the pool." } })
  end
  local cellar = {
    told = {
      brief = "Under the city there are tunnels that nobody has mapped, and they're warm and wet. A pool can grow there. It takes a while, and it smells, and the people above have noticed. They think it's a gas leak, so they've sent workmen to look for it.",
      win = { NOTES, "The gas office has closed the case of the smell in the Sump. The leak was found, they write, and it has stopped. The three men who found it haven't come back to sign for their lamps. There's something growing under this city. I moved my camp closer today, for the readings." },
      loss = { NOTES, "They burned a spawning pool in the Sump. I got there while it was still warm. It had a skin, and a pulse. The workman beside me was sick. I've asked myself since why I wasn't." },
    },
    own = true, strength = { 1, 0.8 },
    tune = { minutes = 8, smell = 330, quiet = 55 },
    deal = { axis = { { 0.4, call = "flames" }, { 0.3, from = "third" }, { 0.3, at = 5.5 } } },
    force = { axis = { { unit = "special_weapons", n = 4, call = "flames" }, { unit = "special_weapons", n = 4, call = "flames" } } },
    things = { { id = "pool", name = "The pool", side = "allied", at = { 0.24, 0.55 }, room = 90, r = 110, health = 900 } },
    people = {
      party1 = { unit = "conscript", side = "axis", n = 4, at = { 0.92, 0.35 }, name = "A workman", group = "Gas men", hold = true, wait = true, walks = true },
      party2 = { unit = "conscript", side = "axis", n = 5, at = { 0.92, 0.65 }, name = "A workman", group = "More gas men", hold = true, wait = true, walks = true },
      party3 = { unit = "sergeant", side = "axis", with = { { "conscript", 5 } }, at = { 0.92, 0.5 }, name = "The foreman of the gas works", group = "The foreman and his men", wait = true, walks = true },
    },
    tasks = {
      { "survive", id = "grow", minutes = 8, least = 0, text = "Keep the pool safe until it is fully grown.", wins = "The pool is grown, and it can feed a brood every night." },
      { "work", id = "pipe", spots = { { 0.74, 0.2, name = "A gas pipe" } }, seconds = 9, text = "They are looking for a gas leak. If somebody bites through the pipe in the north, they'll find one, and look no further for a while." },
    },
    moments = {
      { on = "start", say = { "A workman", "Smells like gas, but it's sweet. And warm. Has anybody else noticed that the walls are damp?" } },
      { id = "one", on = { "minute", 0.6 }, enter = "party1", run = function(m) m.own.party1 = 1 end },
      { on = { "minute", 2.6 }, enter = "party2", run = function(m) m.own.party2 = 1 end, say = { "A workman", "First lot hasn't reported. Batteries, I expect. Take lamps, and check every tunnel until you find it." } },
      { on = { "minute", 4.6 }, enter = "party3", run = function(m) m.own.party3 = 1 end, say = { "The foreman of the gas works", "Two parties gone, and nobody's heard a bang. I'll go myself. Bring something that isn't a wrench." } },
      { id = "leak", on = { "done", "pipe" }, run = function(m)
        m.own.leak = W.now()
        QM.Fire.start(m.task("pipe").spots[1].x + 60, m.task("pipe").spots[1].y, { size = 3, time = 40 })
      end, say = { "A workman", "There! Hear it hiss? That's your leak, over in the north. Everybody over there." } },
      { id = "teeth", on = function(m) return m.own.leak and not m.own.found and kit.since(m.own.leak) > m.tune.quiet and m.own.party_there end, run = found,
        say = { "A workman", "This pipe hasn't burst. It's been bitten. Those are teeth. Get the soldiers down here, and tell them to bring fire!" } },
      { on = function(m) return m.own.smelt end, run = found, say = { "A workman", "It isn't gas. It's alive, the whole floor's alive! Get the soldiers, get flamers!" } },
    },
    tick = function(m)
      local own, pool = m.own, m.thing("pool")
      if pool.gone then return m.over("axis", { "", "They have burned the pool." }) end
      own.party_there = false
      for _, id in ipairs(PARTIES) do
        local s = own[id] and S.who(id)
        if s then
          local pipe = own.leak and m.task("pipe").spots[1]
          if kit.apart(s, pool) < m.tune.smell then own.smelt = true end
          if pipe then
            if not own[id .. "_leak"] then
              own[id .. "_leak"] = true
              S.send(m, id, { x = pipe.x, y = pipe.y + 80 })
            end
            own.party_there = own.party_there or kit.apart(s, pipe) < 260
          else
            local to = ROUND[own[id]]
            local at = { x = m.along("allied", to[1]), y = QM.Camera.height() * to[2] }
            if not own[id .. "_sent"] then
              own[id .. "_sent"] = true
              S.send(m, id, to)
            elseif kit.apart(s, at) < 230 and ROUND[own[id] + 1] then own[id], own[id .. "_sent"] = own[id] + 1, nil end
          end
        end
      end
    end,
    draw = function(m)
      local t, p = m.thing("pool"), m.task("pipe").spots[1]
      kit.pool(t.x, t.y, min(1, m.task("grow").got / m.task("grow").seconds), t.gone)
      paint(0.12, 0.12, 0.12)
      g.rectangle("fill", p.x - 130, p.y - 14, 260, 28)
      paint(0.5, 0.42, 0.2)
      g.rectangle("fill", p.x - 128, p.y - 10, p.done and 100 or 256, 20)
      if p.done then
        g.rectangle("fill", p.x + 26, p.y - 10, 102, 20)
        for i = 1, 5 do
          local rise = (W.now() * 0.7 + i / 5) % 1
          paint(0.8, 0.82, 0.6, 0.35 * (1 - rise))
          g.circle("fill", p.x + rise * 30, p.y - rise * 90, 10 + rise * 26)
        end
      end
    end,
  }

  -- Still Water. One town, one night, one bell. ---------------------------------------------------------------------------------------------------
  local function ring(m, from)
    local own = m.own
    own.ringers = (own.ringers or 0) + 1
    local ids, group = m.put("axis", { { "conscript", 1 } }, from.x, from.y)
    if not group then return end
    A.by_id(ids[1]).name, group.name = "A gravedigger", "A gravedigger"
    local bell = m.task("rope").spots[1]
    m.add("escort", { id = "ringer" .. own.ringers, side = "axis", who = ids, place = { x = bell.x, y = bell.y, r = 80 }, alone = "always", name = "The bell", them = "A gravedigger", text = { false, "Somebody is running for the bell. Stop him." } })
    S.say("A gravedigger", own.ringers % 2 == 1 and "Something's in the house! I'm going to the bell!" or "Ring it! Somebody ring the bell!")
  end
  local still_water = {
    told = {
      brief = "Nine million dead lie under Gravediggers' Town, and only the people who live there know the ways down. They sleep with their doors shut, and there's a bell in the middle. If it rings, soldiers come, and then there'll be soldiers for good. It has to be over before it gets light.",
      win = { NOTES, "I passed through Gravediggers' Town at noon. The doors were shut, the lamps were lit, and nobody was there. In the chapel somebody had cut the bell rope, very neatly, at the height of my shoulder. I stood in the quiet for some time. I didn't report it until the evening." },
      loss = { NOTES, "The bell at Gravediggers' Town rang for an hour. There's a garrison now, and fires at the crypt doors. An old man told me that it had stood in his kitchen and looked at his clock." },
    },
    own = true,
    tune = { minutes = 13, hunters = 3 },
    tasks = {
      { "sneak", id = "unseen", text = "Take the town without waking it. Nobody there sees what is behind him." },
      { "work", id = "houses", seconds = 10, r = 80, spots = { { 0.28, 0.24, door = true, name = "A house" }, { 0.36, 0.78, door = true, name = "A house" }, { 0.5, 0.2, door = true, name = "A house" }, { 0.66, 0.78, door = true, name = "A house" }, { 0.76, 0.26, door = true, name = "A house" } },
        text = "Go into all five houses. From some of them somebody will get out at the back, and run for the bell.", wins = "The town is quiet, and nobody has woken up." },
      { "work", id = "rope", seconds = 9, spots = { { 0.55, 0.52, name = "The bell" } }, text = "If you cut the rope first, nobody can ring the bell. But the chapel is where the guards are." },
      { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "Be done before it gets light." }, wins = { "", "It got light, and the town woke up." } },
    },
    moments = {
      { on = "start", say = { "Father Emric", "Lamps out, everybody. The dead aren't going anywhere, and neither are we. If you hear anything, you know where the rope is." } },
      { on = { "done", "rope" }, say = { "Father Emric", "Who's up there? Is that you, Bern? The rope's come down on my head." } },
      { on = { "failed", "unseen" }, run = function(m)
        for _, p in ipairs(m.task("houses").spots) do if not p.done then return ring(m, p) end end
      end },
      { on = { "got", "houses", 4 }, say = { "Father Emric", "It's very quiet tonight. I can't hear a single one of you snoring." } },
    },
    worked = function(m, t, i)
      if t.id == "houses" and (i == 2 or i == 3 or i == 5) then ring(m, t.spots[i]) end
    end,
    done = function(m, t)
      if not t.id:find("^ringer") then return end
      if m.task("rope").state == "done" then S.say("A gravedigger", "There's no rope! Where's the rope?") return end
      m.over("axis", { "", "The bell is ringing, and it won't stop." })
    end,
    tick = function(m) if m.unaware("axis") then m.patrol("axis") end end,
    draw = function(m)
      local p = m.task("rope").spots[1]
      paint(0.1, 0.09, 0.08)
      g.rectangle("fill", p.x - 46, p.y - 46, 92, 92)
      paint(0.42, 0.38, 0.32)
      g.rectangle("fill", p.x - 42, p.y - 42, 84, 84)
      paint(0.66, 0.5, 0.2)
      g.circle("fill", p.x, p.y, 24)
      paint(0.36, 0.26, 0.1)
      g.circle("fill", p.x, p.y, 9)
      if not p.done then
        paint(0.8, 0.74, 0.58)
        g.setLineWidth(4)
        g.line(p.x, p.y, p.x + 3, p.y + 62)
        g.setLineWidth(1)
      end
    end,
  }

  -- Silence. Two armies on one hill, and each of them only sees the other, for a while. --------------------------------------------------------------
  local MOB = { "skabnik", "mob1", "mob2" }
  local silence = {
    told = {
      brief = "On Relay Hill a mast calls for a fleet, and next to it a machine shouts for a fight. Nobody can hear the Caller. The two armies there are busy with each other. The mast has two dishes that carry its voice, and all three have to fall. Do it before the call has gone out, and before they notice you.",
      win = { NOTES, "They ran past forty bodies, two armies and an open store of grain, and went for a mast. I've been saying for a year that they're only hungry. They wanted it quiet. The vox has been silent for six hours now, and then a woman asked me for help. I nearly answered." },
      loss = { NOTES, "The mast still stands, and Vesper has been told that a regiment is on its way. The creatures sat on the slope afterwards with their heads turned towards it, the way one turns away from a bright light." },
    },
    own = true, strength = { 1, 0.75 },
    tune = { minutes = 11, longer = 60, notice = 5 },
    deal = { axis = { { 0.4, from = "second" }, { 0.35, from = "third" }, { 0.25, at = 4 } } },
    things = {
      { id = "mast", name = "The mast", side = "axis", at = { 0.62, 0.48 }, room = 60, r = 100, health = 700 },
      { id = "dish1", name = "The northern dish", side = "axis", at = { 0.46, 0.2 }, room = 60, r = 100, health = 380 },
      { id = "dish2", name = "The southern dish", side = "axis", at = { 0.76, 0.8 }, room = 60, r = 100, health = 380 },
    },
    people = {
      skabnik = { unit = "skabnik", at = { 0.5, 0.55 }, with = { { "slugga_boy", 7 } }, group = "Skabnik's mob", ally = true, scale = true, goes = { 0.58, 0.52 } },
      mob1 = { unit = "nob", at = { 0.44, 0.34 }, with = { { "slugga_boy", 8 } }, group = "A mob", ally = true, scale = true, goes = { 0.6, 0.36 } },
      mob2 = { unit = "nob", at = { 0.5, 0.82 }, with = { { "shoota_boy", 8 } }, group = "Another mob", ally = true, scale = true, goes = { 0.68, 0.74 } },
    },
    tasks = {
      { "destroy", id = "quiet", things = { "mast", "dish1", "dish2" }, text = "Destroy the mast and both of its dishes. Without a dish the call takes longer.", wins = "It is quiet on Relay Hill, and everybody can hear the Caller again." },
      { "survive", id = "time", side = "axis", minutes = 11, least = 0, text = { false, "The Guard's call for a fleet goes out." }, wins = { "", "The call for help has gone out, and somebody has answered it." } },
      { "work", id = "blind", spots = {}, need = false, seconds = 1, text = "The Guard and the Orks are fighting each other. The Orks leave you alone until they notice what you are after." },
    },
    moments = {
      { on = "start", say = {
        { "skabnik", "DIS IS DA ORKS! WE'Z ON DA HILL! COME AND 'AVE A GO!", "through a very large loudhailer" },
        { "pell", "Any fleet, any ship, this is Vesper. Please, can somebody turn that Ork off? Any fleet, any ship." },
      } },
      { id = "noticed", on = function(m) return m.task("quiet").got > 0 or W.now() > m.minutes(m.tune.notice) end, close = { "blind", "failed" }, run = function(m)
        for _, id in ipairs(MOB) do
          local s = S.who(id)
          local group = s and G.of(s)
          W.state.mission.story.sent[id] = nil
          if group then
            m.turn(group, "axis")
            group.third, group.still = nil, nil
          end
        end
      end, say = {
        { "skabnik", "OI! DAT'S MY SHOUTA POLE YER CHEWIN'! LADZ! FORGET DA 'UMIES!" },
        { "marrec", "They're after the mast. Nobody is to shoot at an Ork until those things are dead. I can't believe I've said that." },
      } },
      { on = { "broken", "dish1" }, say = { "pell", "I've lost the northern dish. It still goes out, but it's slow. Keep them off the rest!" } },
      { on = { "broken", "dish2" }, say = { "pell", "That's the southern dish. I have to send every word twice." } },
      { on = { "left", "time", 70 }, say = { "pell", "Somebody's answering! It's faint, but there's somebody there. One more minute." } },
    },
    broken = function(m, t)
      if t.id == "mast" or m.task("time").state ~= "open" then return end
      m.task("time").seconds = m.task("time").seconds + m.tune.longer
    end,
    draw = function(m) for _, id in ipairs({ "mast", "dish1", "dish2" }) do kit.mast(m.thing(id), id ~= "mast") end end,
  }

  return {
    cargo = cargo, reclamation = reclamation, the_warren = the_warren, thin_the_herd = thin_the_herd, first_voice = first_voice, cellar = cellar, still_water = still_water, silence = silence,
  }
end
