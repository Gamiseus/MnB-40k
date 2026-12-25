-- The fourth act of the Orks' story, and its last battle, which is made of everything that happened before it.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local cos, sin, max, min, floor = math.cos, math.sin, math.max, math.min, math.floor

return function(K)
local paint = K.paint

-- Everybody's 'Ere. Three armies and one staircase. ------------------------------------------------------------------------------------------------
local everybodys_ere = {
  told = {
    brief = { "fingers", "The lifts to the docks are at the top of the Long Stair. We need them, and the Guard need them, and the bugs need them too, and everybody has picked the same day. The boss says that it's the nicest thing that anybody has ever done for him." },
    win = { "fingers", "We're up. All of us. I counted the mobs into the lifts, and then I counted the lifts, because one of them went twice. You can see the door from here. It's a big door. I've got a feeling in my ears." },
    loss = { "fingers", "Half of us are up here, and the other half are still on the stairs, having a lovely time. They said that they'd come when they've finished. They always say that." },
  },
  own = true, strength = { 1, 0.85 },
  tune = { need = 0.4 },
  deal = { axis = { { 0.35, from = "second" }, { 0.35, from = "third" }, { 0.3, at = 5 } } },
  people = {
    bugs_south = { unit = "warrior_melee", side = "axis", at = { 0.42, 0.88 }, with = { { "hormagaunt", 11 } }, origin = "leviathan", scale = true, wild = true, wait = true },
    bugs_north = { unit = "warrior_ranged", side = "axis", at = { 0.62, 0.1 }, with = { { "termagant", 11 } }, origin = "leviathan", scale = true, wild = true, wait = true },
    bugs_top = { unit = "warrior_melee", side = "axis", at = { 0.8, 0.88 }, with = { { "hormagaunt", 13 } }, origin = "leviathan", scale = true, wild = true, wait = true },
  },
  tasks = {
    { "reach", id = "lifts", place = "far", leaves = true, need = 1, name = "The lifts", text = "Fight your way up six levels of the city, and get two in five of your people to the lifts at the top. The bugs fight the Guard as well as you.",
      wins = "Your mobs are in the lifts, and they're all shoving.", loses = { "", "Too few of you are left to be called a Waaagh!" } },
    { "survive", id = "time", side = "axis", minutes = 17, least = 0, text = { false, "The Guard are cutting the cables of the lifts." }, wins = { "", "The Guard have stopped the lifts, and half of your mobs are still on the stairs." } },
  },
  moments = {
    { on = "start", say = {
      { "gutzag", "Humans up there, bugs down there, and me in the middle. If I die today, nobody's to spoil it by crying." },
      { "Redwheel", "Race you to the top!" },
    } },
    { on = { "minute", 2.2 }, enter = "bugs_south", say = { "fingers", "The bugs are on the second level! They're biting everybody! It's very fair!" } },
    { on = function(m) return m.own.level >= 3 end, enter = "bugs_north", say = { "An officer of the Guard", "Orks in front, Tyranids behind. Hold the stair. Somebody tell the docks that we're holding the stair.", "over the vox" } },
    { on = function(m) return m.own.level >= 5 end, enter = "bugs_top", say = { "Da Kernel", "I'm already up here. I've been here since this morning. What kept you?", "over the vox" } },
    { on = { "left", "time", 90 }, say = { "skabnik", "They're cutting the ropes! I can hear them! It's a lovely noise, but not now!" } },
  },
  setup = function(m)
    m.own.level = 1
    m.task("lifts").need = math.ceil(m.brought("allied") * m.tune.need)
  end,
  tick = function(m)
    local up = 0
    for _, s in ipairs(A.all("allied")) do if not s.wh.wild then up = max(up, m.share_of("allied", s.x)) end end
    local level = max(1, min(6, floor(up * 6) + 1))
    if level > m.own.level then
      m.own.level = level
      m.say(level == 6 and "You are on the highest level" or "You are on level " .. level)
    end
  end,
}

-- Grot Job. It's bolted down. ---------------------------------------------------------------------------------------------------------------------------
local grot_job = K.grots({
  told = {
    brief = { "fingers", "There's a shield over the big door now. The thing that makes it is down in the Fuel Ring, in tunnels that are so narrow that an Ork can only get his head in. We've tried. It took all morning to get it out again. So it's me again." },
    win = { "fingers", "We've got their shield. Skabnik has turned it round, so it's ours now, and it'll last for about two minutes. I asked him what happens after two minutes. He'd never thought about after." },
    loss = { "fingers", "The shield is still there, and the Boyz are still digging Grots out of the pipes. We'll have to break it when we get there. The boss says that he prefers that anyway. He said it with his head still a funny shape." },
  },
  strength = { 0.5, 0.75 },
  tasks = {
    { "work", id = "bolts", who = { "fingers", "grots" }, seconds = 12, r = 80, spots = { { 0.72, 0.5, room = 80, name = "The shield generator" } }, text = "Get the Grots to the generator and let them take it off its bolts, with no guard near." },
    { "work", id = "lamps", who = { "fingers", "grots" }, need = false, seconds = 4, spots = { { 0.46, 0.28, room = 60, name = "A fuse box" } }, text = "If somebody pulls the wires out of the fuse box, the guards see less." },
    { "survive", id = "time", side = "axis", minutes = 15, least = 0, text = { false, "The next watch is coming on." }, wins = { "", "The next watch is here, and the generator is still bolted down." } },
  },
  moments = {
    { on = "start", say = {
      { "fingers", "It's nice in here. If it wasn't full of fuel, and guards, I'd live here." },
      { "gutzag", "If you get stuck, shout, and we'll make the tunnel bigger.", "through a pipe" },
    } },
    { on = { "failed", "unseen" }, say = { "gutzag", "RIGHT! STAND BACK! WE'RE COMING IN THE WIDE WAY!" } },
    { on = { "left", "time", 80 }, say = { "A guard", "Shift change in one minute. Has anybody else heard giggling?" } },
  },
  worked = function(m, t, i)
    if t.id == "lamps" then
      m.close(t, "done")
      if m.task("unseen").state == "open" then m.task("unseen").sees = 270 end
      return S.say("A Grot", "I've pulled the blue one and the red one and the one that bites!")
    elseif t.id == "bolts" then
      local p = t.spots[i]
      m.add_item({ id = "generator", name = "The generator", x = p.x, y = p.y })
      m.add("carry", { id = "home", items = { "generator" }, place = "edge", name = "Your edge of the map", text = { "It's off. Carry the generator off your own edge of the map.", false },
        wins = { "You have the shield, and they haven't.", "" } })
      S.say("fingers", "It's heavier than it looks. Everybody take a corner. It hasn't got enough corners.")
    end
  end,
  tick = function(m)
    K.anybody(m, "bolts", 30, "The Grots are gone. Let the Boyz pull the generator off its bolts. It takes longer.")
    if m.item("generator") then K.laden(m, { "generator" }, 3) end
  end,
  draw = function(m)
    local e, p = m.item("generator"), m.task("bolts").spots[1]
    if e and e.home then return end
    local x, y, on = e and e.x or p.x, e and e.y - (e.by and 34 or 0) or p.y, not e
    local size = e and 0.55 or 1
    g.push()
    g.translate(x, y)
    g.scale(size)
    paint(0.07, 0.08, 0.1)
    g.rectangle("fill", -62, -46, 124, 92)
    paint(0.36, 0.38, 0.42)
    g.rectangle("fill", -57, -41, 114, 82)
    paint(0.1, 0.12, 0.16)
    g.circle("fill", 0, 0, 33)
    paint(0.4, 0.75, 1, on and 0.55 + 0.3 * sin(W.now() * 5) or 0.25)
    g.circle("fill", 0, 0, 27)
    paint(0.85, 0.95, 1, 0.8)
    g.circle("fill", 0, 0, 9)
    for i = 0, 3 do
      paint(0.7, 0.55, 0.2)
      g.circle("fill", i % 2 == 0 and -49 or 49, i < 2 and -33 or 33, 6)
    end
    g.pop()
  end,
})

-- Skarfang Again. Everybody is watching this time, and he may have brought a friend. -----------------------------------------------------------------------------
local skarfang_again = {
  told = {
    brief = { "fingers", "Skarfang is back. He's living in a palace, and he says that the machine was calling him, so it's his Waaagh! He's bigger than last time. The boss is bigger than last time as well, but he's bigger in the middle." },
    win = { "fingers", "Our boss is the boss. Skarfang has joined us, and he complains about it. He doesn't like the food, he doesn't like the beds, and he says that the last mob he lost to was nicer. The boss thinks he's very funny." },
    loss = { "fingers", "Skarfang is the boss now. The old boss is second in command. New boss, same as the old one, only with the old one's teeth. I've changed the name on the wall. I didn't have to change much else." },
  },
  tune = { health = 2400, cheats = 0.55 },
  change = { krump_allied = { text = "Beat Skarfang in the ring, in front of everybody. Whoever is still standing leads the Waaagh!", wins = false } },
  moments = {
    { on = "start", say = {
      { "Skarfang", "It called me. I was asleep in a bath, and it called ME. That's my Waaagh! you've got there." },
      { "gutzag", "I've still got some of your teeth. Do you want them back? Come and get them back." },
    } },
    { id = "cheat", on = function(m) local s = not m.own.friend and A.by_id(m.own.boss.axis) return s and s.health < s.maxHealth * m.tune.cheats end, say = {
      { "Skarfang", "Nobz! Get in here! It isn't cheating if I'm the boss!" },
      { "fingers", "It's cheating! I'm writing it down!" },
    }, run = function(m)
      -- Two of his jump in one after the other.
      m.own.next.axis, m.own.cheated = 0, 1
    end },
  },
  setup = function(m) K.ring(m, "Skarfang", m.tune.health) end,
  tick = function(m)
    local own = m.own
    K.slug(m)
    if own.cheated and own.cheated < 3 and own.next.axis > W.now() and not own.joiner.axis then own.next.axis, own.cheated = W.now() + 3, own.cheated + 1 end
  end,
  done = function(m, t)
    local own = m.own
    if t.id == "krump_allied" and S.facts().flags.other_boss then
      -- The one who won the meeting is a friend of his.
      own.friend = true
      local mine = A.by_id(own.boss.allied)
      if mine and A.fit(mine) then mine.health = min(mine.maxHealth, mine.health + mine.maxHealth * 0.5) end
      local s = A.by_id(m.put("axis", { { "warboss", 1 } }, own.ring.x + 110, own.ring.y)[1])
      s.maxHealth, s.health, s.flagged, own.boss.axis = m.tune.health * 0.6, m.tune.health * 0.6, 1e6, s.id
      K.rename(s, "Boss Uzgob")
      own.next = { allied = W.now() + 5, axis = W.now() + 25 }
      m.add("kill", { id = "friend", who = { s.id }, name = "Boss Uzgob", text = { "Skarfang is down. Now beat Boss Uzgob, who took your Waaagh! at the meeting.", false }, wins = { "Both of them are down, and nobody else is asking.", "" } })
      S.say("Boss Uzgob", "That was my friend. He owed me money. Come here.")
    elseif t.id == "krump_allied" then m.over("allied", { "Skarfang is down, and everybody saw it. The Waaagh! is yours.", "" }) end
  end,
}

-- Bug Door. The pools, and somebody who doesn't know what he is carrying. ----------------------------------------------------------------------------------------------
local CAMP = { 0.24, 0.72 }
local bug_door = {
  told = {
    brief = { "fingers", "There are more bugs at the docks every day, and nobody sees them come. A Kommando followed one backwards. They come from a place called Lament, where nobody lives. Some Freebooterz dig for scrap there, and then they fly to the docks. They say that their ships have been feeling heavy." },
    win = { "fingers", "The pools are gone. We told the Freebooterz to look in their holds, and they looked, and then they ran past us. They're quite quick for people with wooden legs. No more bugs are coming from there. There are still all the others." },
    loss = { "fingers", "There are too many of them. The pools were still bubbling when we left, and so was some of what we'd left behind. More of them will be at the door. They'll go for whoever is winning, so the boss says that it's a compliment." },
  },
  strength = { 1.2, 0.5 },
  tune = { minutes = 15 },
  change = {
    nests = { text = "Destroy the four pools that the creatures crawl out of. Blasts are quickest, but anybody who stands at one undisturbed can do it.", wins = false },
    time = { text = { false, "The next ship leaves for the docks." }, wins = { "", "The ship has left, and it's full of them." } },
  },
  people = {
    freebooterz = { unit = "nob", name = "Kaptin Splitnose", at = { 0.24, 0.72 }, with = { { "flash_git", 2 }, { "shoota_boy", 5 } }, origin = "freebooterz", group = "Freebooterz", ally = true },
    hold = { unit = "genestealer", side = "axis", n = 6, at = { 0.17, 0.86 }, origin = "leviathan", scale = true, wait = true },
  },
  tasks = {
    { "work", id = "tell", spots = { { 0.24, 0.72, name = "Freebooterz" } }, r = 200, seconds = 5, open = true, text = "Send somebody to the Freebooterz and tell them to look in the hold of their ship." },
  },
  moments = {
    { on = "start", say = {
      { "fingers", "There's nobody here. There was a town here. Something has licked it." },
      { "Kaptin Splitnose", "This is our scrap! We've been digging here for weeks! It's a good place, it's only that some of us keep going missing!" },
    } },
    { on = { "done", "tell" }, enter = "hold", say = {
      { "Kaptin Splitnose", "Look in the hold? What for? It's only a bit of scrap and some... SHUT IT! SHUT IT AGAIN!" },
      { "gutzag", "Told you. Now hit them, and then we'll talk about what you owe me for telling you." },
    }, run = function(m)
      for _, id in ipairs(S.ids("freebooterz")) do
        local s = A.by_id(id)
        if s then s.wh.uncounted = nil end
        if s and G.of(s) then G.of(s).third = nil end
      end
      m.say("The Freebooterz fight for you now")
    end },
    { on = { "got", "nests", 2 }, say = { "snikk", "There are bones in this one, and they've been here for years. Millions of them. It's the best collection that I've ever seen." } },
    { on = { "left", "time", 90 }, say = { "Kaptin Splitnose", "One of the ships is taking off by itself! There's nobody of ours in it!" } },
  },
  setup = function() for _, id in ipairs(S.ids("freebooterz")) do A.by_id(id).wh.uncounted = true end end,      -- they can't tell it to themselves
  done = function(m, t) if t.id == "nests" or t.id == "tell" then K.all_done(m, { "nests", "tell" }, "Nothing more comes from Lament.") end end,
  draw = function()
    -- Their ship, with its hold on the ground.
    local x, y = W.missions.along("allied", CAMP[1] - 0.09), QM.Camera.height() * (CAMP[2] + 0.12)
    paint(0.08, 0.06, 0.05)
    g.polygon("fill", x + 150, y, x + 60, y - 66, x - 140, y - 54, x - 170, y, x - 140, y + 54, x + 60, y + 66)
    paint(0.38, 0.24, 0.16)
    g.polygon("fill", x + 142, y, x + 56, y - 59, x - 134, y - 48, x - 161, y, x - 134, y + 48, x + 56, y + 59)
    paint(0.75, 0.62, 0.2)
    g.polygon("fill", x + 70, y - 24, x + 112, y, x + 70, y + 24)
    paint(0.06, 0.05, 0.05)
    g.rectangle("fill", x - 90, y - 28, 100, 56)
    paint(0.9, 0.88, 0.8)
    g.circle("fill", x + 30, y, 13)
    paint(0.06, 0.05, 0.05)
    g.circle("fill", x + 25, y - 3, 4)
    g.circle("fill", x + 35, y - 3, 4)
  end,
}

-- One Last Loot. The wires have nice colours. -----------------------------------------------------------------------------------------------------------------------------
local one_last_loot = {
  told = {
    brief = { "fingers", "The Guard are going to blow the whole station up when they've left. It's full of things. There are guns, and boots, and tins with pictures on. If it all blows up, nobody has it, and that's the worst sort of stealing that I've ever heard of." },
    win = { "fingers", "Everybody has a better gun now. The Grots pulled the wires out of the bombs, because they liked the colours. I've got a blue one. The boss asked me if that means that the station won't blow up, and I said yes, and he looked a bit sad." },
    loss = { "fingers", "Somebody pressed something. I'm not saying who, but he's got no eyebrows. The Spine is blocked now, so the mobs have to go round the long way. They'll be late, and they'll want to know whose fault it was." },
  },
  tune = { minutes = 9, need = 6, bangs = 5.5 },
  change = {
    loot = { text = "Empty the stores and carry them off your own edge of the map. Six crates make it a good run, and every one more is yours. Whoever carries more is slower.", wins = { "You have emptied the stores.", "" } },
    time = { text = "Then the Guard are back." },
  },
  people = { grots = { unit = "gretchin", n = 8, at = { 0.05, 0.62 }, group = "Grots who like colours" } },
  tasks = {
    { "work", id = "wires", who = "grots", need = false, seconds = 4, spots = { { 0.4, 0.5, room = 50, name = "A bomb" }, { 0.6, 0.3, room = 50, name = "A bomb" }, { 0.76, 0.68, room = 50, name = "A bomb" } },
      text = "There are bombs among the stores. The Grots like the wires. A bomb that still has all of its wires may go off when somebody treads on something." },
  },
  moments = {
    { on = "start", say = {
      { "gutzag", "All of it! I want all of it! And the shelves!" },
      { "A Grot", "This one's got a red wire and a green wire! Can I have it? Can I have the ticking bit as well?" },
    } },
    { on = { "got", "wires", 1 }, say = { "A Grot", "It's stopped ticking. I've broken it. Don't tell anybody." } },
    { id = "bang", on = function(m) return W.now() >= m.minutes(m.tune.bangs) end, run = function(m)
      for _, p in ipairs(m.task("wires").spots) do
        if not p.done then
          p.done, p.bang = true, true
          for i = 0, 4 do W.cards.kit.drop("axis", 0.1 + i * 0.25, "card_basilisk", p.x + cos(i * 1.4) * 60 * i, p.y + sin(i * 1.4) * 40 * i) end
          m.count("bang", true)
          return S.say("An Ork", "What does this one do?")
        end
      end
      S.say("skabnik", "All of the bombs are off. I checked. I'm a bit sorry about it.")
    end },
  },
  worked = function(m, t) if t.id == "wires" then m.count("wires", t.got) end end,
  tick = function(m)
    -- Without Grots nobody cares about colours.
    local t = m.task("wires")
    if t.state == "open" and not S.who("grots") then m.close(t, "failed") end
  end,
  draw = function(m)
    for i, p in ipairs(m.task("wires").spots) do
      if not p.bang then
        paint(0.08, 0.08, 0.07)
        g.rectangle("fill", p.x - 28, p.y - 20, 56, 40)
        paint(0.5, 0.16, 0.12)
        for k = 0, 3 do g.rectangle("fill", p.x - 24 + k * 12, p.y - 16, 10, 32) end
        if not p.done then
          g.setLineWidth(2)
          for k, c in ipairs({ { 0.3, 0.6, 1 }, { 1, 0.85, 0.2 }, { 0.3, 0.9, 0.4 } }) do
            paint(c[1], c[2], c[3])
            g.arc("line", "open", p.x - 10 + k * 5, p.y - 14, 12 + k * 3, math.pi, 2 * math.pi)
          end
          g.setLineWidth(1)
          paint(1, 0.2, 0.1, (W.now() * 2 + i) % 1 < 0.5 and 1 or 0.2)
          g.circle("fill", p.x + 20, p.y + 12, 4)
        end
      end
    end
  end,
}

-- Da Big Door. ---------------------------------------------------------------------------------------------------------------------------------------------------------------
-- What the lines of the campaign's last page mean here:
--   mobs         each is a wave, and a ship that wants to go through     respect    how much of their mobs the two bosses bring
--   plan         redwheel: he goes first, with everything that drives. da_kernel: he is next to the controls already
--   port_guns, their_tanks, ammunition, guard_posts, upside_down, prison_ship, key, hinge, expecting_you, all_up, shield, bugs, stores, machine
local BOYZ = 17                                       -- a wave: twenty with the Nob and two others
local function plan_is(id) return S.facts().branch == id end
-- Lets the wall down: nothing of the Guard's stands between you and the controls any more.
local function way_in(m)
  local own, z = m.own, m.zone("controls")
  if not z.locked or (m.task("doors") and m.task("doors").state == "open") or (m.task("shield") and m.task("shield").state == "open") then return end
  z.locked = nil
  m.add("hold", { id = "controls", zones = { "controls" }, text = { "Take the control room next to the big door.", false } })
  own.way = W.now()
end
local function ended(m)
  local through, mobs = m.own.through, m.own.mobs
  if through * 2 >= mobs then return m.over("allied", { ("%d of your %d mobs are through the door, and on their way."):format(through, mobs), "" }) end
  if through > 0 then return m.over("allied", { ("The door has closed. %d of your %d mobs are through it."):format(through, mobs), "" }) end
  m.over("axis", { "", "The door is shut, and nobody got through it." })
end
local da_big_door = {
  told = {
    brief = { "fingers", "That's the door. It's the biggest one there is, and Octarius is behind it, after some mines and a left turn. Somebody has to get to the room next to it and hold the lever until all of our ships are through. The boss sez it's a door. I sez it's a boat. He hit me, so it's a door." },
    win = { "fingers", "It opened! I've never seen anything so big go so slowly. The ships went through one after another, and everybody on them was shouting, and I was shouting too, and I'm not even an Ork, not a real one. Nobody hit me." },
    loss = { "fingers", "The door is shut. We looked at it for a while. Then the boss said that there was still plenty of fight on this side of it, and everybody went to have some. I've started a new wall." },
  },
  own = true, strength = { 1.3, 0.95 },
  tune = { opens = 150, ships = 5, least = 14, closes = 45, first = 55, every = 48, late = 240, blows = 26, shells = 22, guards = 55, share = 0.16, further = 0.2 },
  deal = { axis = { { 0.3, from = "second" }, { 0.35, from = "third" }, { 0.15, from = "first" }, { 0.2, call = "door" } } },
  zones = { { id = "controls", name = "The control room", at = { 0.8, 0.5, r = 260 }, owner = "axis", take = 14, locked = true } },
  people = {
    redwheel = { unit = "nob", name = "Redwheel", at = { 0.1, 0.25 }, with = { { "slugga_boy", 8 } }, group = "Redwheel", origin = "evil_sunz" },
    kernel = { unit = "nob", name = "Da Kernel", at = { 0.1, 0.75 }, with = { { "kommando", 6 } }, group = "Da Kernel", origin = "blood_axes" },
    more_redwheel = { unit = "nob", at = { 0.06, 0.2 }, with = { { "slugga_boy", 10 } }, group = "Redboyz", origin = "evil_sunz", wait = true },
    more_kernel = { unit = "nob", at = { 0.06, 0.8 }, with = { { "shoota_boy", 10 } }, group = "Sneakboyz", origin = "blood_axes", wait = true },
    fast1 = { unit = "trukk", at = { 0.14, 0.4 }, wait = true }, fast2 = { unit = "warbiker", at = { 0.16, 0.5 }, wait = true }, fast3 = { unit = "warbiker", at = { 0.14, 0.6 }, wait = true },
    prisoners = { unit = "nob", at = { 0.6, 0.86 }, with = { { "slugga_boy", 14 } }, group = "Prisoners", wait = true },
    skarfang = { unit = "warboss", name = "Skarfang", at = { 0.08, 0.5 }, with = { { "slugga_boy", 7 } }, group = "Skarfang", origin = "goffs", when = { won = "skarfang_again" } },
    hinge_gun = { unit = "autocannon_crew", side = "axis", n = 3, at = { 0.9, 0.36 }, origin = "cadian", group = "The gun at the hinge", wait = true },
    bugs_north = { unit = "warrior_ranged", side = "axis", at = { 0.7, 0.08 }, with = { { "termagant", 10 } }, origin = "leviathan", scale = true, wild = true, wait = true },
    bugs_south = { unit = "warrior_melee", side = "axis", at = { 0.74, 0.92 }, with = { { "hormagaunt", 10 } }, origin = "leviathan", scale = true, wild = true, wait = true },
    bugs_more = { unit = "warrior_melee", side = "axis", at = { 0.9, 0.1 }, with = { { "hormagaunt", 14 } }, origin = "leviathan", scale = true, wait = true },
    bugs_last = { unit = "warrior_ranged", side = "axis", at = { 0.92, 0.9 }, with = { { "termagant", 14 } }, origin = "leviathan", scale = true, wait = true },
  },
  moments = {
    { on = "start", say = {
      { "gutzag", "There it is. I've come a long way to kick that." },
      { "fingers", "The lever is in the room on the right, boss. Somebody has to hold it while the ships go through." },
    } },
    { on = { "minute", 0.6 }, when = function(f) return f.branch == "redwheel" end, say = { "Redwheel", "First in! FIRST IN! Did everybody see that?" } },
    { on = { "minute", 0.6 }, when = function(f) return f.branch == "da_kernel" end, say = { "Da Kernel", "We've been in here since Tuesday. We've had two hot meals. The controls are behind this crate." } },
    { on = { "done", "shield" }, say = { "skabnik", "That's the shield down! Did you see the colour it went? I want one!" } },
    { on = { "done", "doors" }, say = { "gutzag", "That's how you open a door! You don't need a lever, you need a run-up!" } },
    { id = "lever", on = function(m) return m.own.opening end, call = { "axis", "door", { "north", 0.93, 1 } }, say = {
      { "fingers", "I've found the lever! It says do not pull! I'm pulling it!" },
      { "An officer of the docks", "They have the controls. Everybody to the control room. If that door opens, we lose the air in half the station.", "over the vox" },
    } },
    { id = "bugs", on = function(m) return m.own.open end, enter = "bugs_north", say = {
      { "gutzag", "IT'S OPEN! EVERYBODY ON THE BOATS! Not you, you're holding the lever!" },
      { "skabnik", "My teeth! Something else has seen the door open!" },
    } },
    { on = { "after", "bugs", 30 }, when = function() return not K.line("bugs", "allied") end, enter = "bugs_south", say = { "fingers", "Bugs! They're trying to get out of the same door! There's a queue!" } },
    { on = { "after", "bugs", 75 }, when = function() return K.line("bugs", "axis") ~= nil end, enter = { "bugs_more", "bugs_last" }, say = { "Kaptin Splitnose", "Sorry! Those were in our hold! We didn't look!", "over the vox" } },
    { on = { "after", "bugs", 100 }, when = function() return K.line("hulk") ~= nil end, enter = "bugs_more", say = { "snikk", "There's another ship at the docks, and it's made of ships. Look at what's coming out of it. Look at the size of the arms." } },
    { on = function(m) return m.own.through * 2 >= m.own.mobs end, say = { "gutzag", "That's half of us! They can hear us coming! OCTARIUS CAN HEAR US COMING!" } },
    { on = function(m) return m.own.lost end, say = { "fingers", "They've got the lever! The door is closing! Get back in there!" } },
  },
  setup = function(m)
    local own, f, tune = m.own, S.facts(), m.tune
    local t, seat = f.totals, W.rng("story")
    own.mobs, own.through, own.sent = max(1, floor(t.mobs or 1)), 0, 0
    m.count("through", 0)
    m.count("mobs", own.mobs)
    -- Who comes along.
    if (t.respect or 0) >= 3 then
      S.enter(m, "more_redwheel")
      S.enter(m, "more_kernel")
    end
    if plan_is("redwheel") then for _, id in ipairs({ "fast1", "fast2", "fast3" }) do S.enter(m, id) end end
    if K.line("prison_ship", "allied") then S.enter(m, "prisoners") end
    if K.line("hinge", "axis") then S.enter(m, "hinge_gun") end
    if K.line("expecting_you", "axis") then m.troops("axis", floor(m.size * 0.25), m.flank("allied", "north", 0.5, 0.6)) end
    for _, l in ipairs(f.last or {}) do
      for _, army in ipairs({ "guard", "tyranids" }) do
        local def = l.id and (W.armies[army].commanders or {})[l.id]
        if def then
          local x, y = S.spot(m, { 0.72 + seat() * 0.1, 0.3 + seat() * 0.4 })
          local ids = m.put("axis", { { def.unit, 1 }, { W.armies[army].roles.line, 5 } }, x, y, W.data("commanders")[l.id].origin)
          local s = A.by_id(ids[1])
          if s then
            s.wh.commander = l.id
            K.rename(s, W.data("commanders")[l.id].name)
          end
        end
      end
    end
    -- You come out of the lifts well inside the docks, unless the map was upside down. Da Kernel's people are at the controls by then.
    local there = {}
    if plan_is("da_kernel") then for _, id in ipairs(S.ids("kernel")) do there[id] = true end end
    for _, id in ipairs(S.ids("prisoners")) do there[id] = true end
    if not K.line("upside_down", "axis") then
      local by = tune.further * (player.endLine - 800)
      for _, s in ipairs({ unpack(A.all("allied")) }) do
        if not there[s.id] and not s.wh.ride then
          s.x, s.y = m.free(s.x + by, s.y, 12)
          s.targetx, s.targety = s.x, s.y
          if s.wh.post then s.wh.post.x, s.wh.post.y = s.x, s.y end
        end
      end
      for _, v in ipairs(m.cars("allied")) do v.x, v.targetx, v.wh.post = v.x + by, v.x + by, { x = v.x + by, y = v.y } end
    end
    if plan_is("da_kernel") then
      for i, id in ipairs(S.ids("kernel")) do
        local s = A.by_id(id)
        s.x, s.y = m.free(m.along("allied", 0.7) + cos(i * 2.4) * 45, QM.Camera.height() * 0.82 + sin(i * 2.4) * 45, 12)
        s.targetx, s.targety = s.x, s.y
        if s.wh.post then s.wh.post.x, s.wh.post.y = s.x, s.y end
      end
    end
    -- What stands in the way.
    if not K.line("key", "allied") then
      for i, y in ipairs({ 0.3, 0.7 }) do
        local x, py = m.free(m.along("allied", 0.55), QM.Camera.height() * y, 70)
        m.add_thing({ id = "door" .. i, name = "Inner door", side = "axis", x = x, y = py, r = 110, health = 320 })
      end
      m.add("destroy", { id = "doors", things = { "door1", "door2" }, need = 1, text = { "Break one of the two inner doors. Blasts are quickest, but anybody who stands at one undisturbed can do it.", false } })
    end
    if K.line("shield", "allied") then
      own.shield = W.now() + 120
    else
      local x, y = S.spot(m, { 0.66, 0.24 }, 80)
      m.add_thing({ id = "generator", name = "The shield generator", side = "axis", x = x, y = y, r = 120, health = 420 })
      m.add("destroy", { id = "shield", things = { "generator" }, text = { "There's a shield over the control room. Destroy the generator that makes it.", false } })
    end
    -- What the Guard are short of.
    if K.line("their_tanks", "allied") then
      for _, v in ipairs({ unpack(m.cars("axis")) }) do W.battle.drive_off(v) end
      local queue = W.state.battle.queue.axis
      for i = #queue, 1, -1 do if W.vehicles.is(queue[i].entry.unit) then table.remove(queue, i) end end
    end
    own.bar = (t.noise or 0) > 10 and 100 or -100
    if K.line("stores", "allied") then W.cards.gain("allied", 99) end
    way_in(m)
  end,
  tick = function(m, dt)
    local own, tune, now = m.own, m.tune, W.now()
    local z = m.zone("controls")
    if own.bar then
      W.orks.add_to_bar("allied", own.bar)
      own.bar = nil
    end
    way_in(m)
    -- The mobs, one wave after another.
    local soon = K.line("the_long_stair") and 15 or 0
    local at = tune.first + own.sent * tune.every - soon
    if K.line("stores", "axis") and own.sent < 2 then at = at + 90 end
    if K.line("all_up", "axis") and own.sent >= floor(own.mobs / 2) then at = at + tune.late end
    if own.sent < own.mobs - 1 and now >= at then
      own.sent = own.sent + 1
      local from = K.line("wardens_keep") and own.sent % 2 == 0 and m.flank("allied", "south", 0.4, 0.5) or nil
      W.battle.reinforce("allied", { { unit = own.sent % 3 == 0 and "shoota_boy" or "slugga_boy", n = BOYZ, leader = "nob", with = { "rokkit_boy", "bannernob" } } }, from)
      m.say(("Mob %d of %d is here"):format(own.sent + 1, own.mobs))
    end
    -- And the Guard, from everywhere else in the station, for as long as mobs come.
    if own.sent < own.mobs - 1 and now >= (own.guards or tune.first * 2) then
      own.guards, own.came = now + tune.guards, (own.came or 0) + 1
      m.troops("axis", floor(m.size * tune.share), ({ m.flank("allied", "north", 0.92, 1), m.flank("allied", "south", 0.92, 1), nil })[own.came % 3 + 1])
    end
    -- What your friends and enemies have left here.
    if K.line("port_guns", "axis") and now >= (own.shells or 40) then
      own.shells = now + tune.shells
      for _ = 1, 2 do K.shell(m, "allied", "card_mortar", 130) end
    end
    if K.line("guard_posts", "allied") then for _, s in ipairs(A.all("axis")) do if s.wh.army == "guard" then s.flagged = max(s.flagged or 0, 1.5) end end end
    if own.shield and now < own.shield then
      for _, s in ipairs(A.all("allied")) do if s.x < z.x + 300 then s.health, s.pinned = min(s.maxHealth, s.health + 14), 0 end end
    end
    if K.line("stores", "allied") then for _, s in ipairs(A.all("allied")) do QM.Buffs.give(s, W.id("better_gun")) end end
    if K.line("ammunition", "allied") and now > m.minutes(4) then for _, s in ipairs(A.all("axis")) do if s.wh.army == "guard" then QM.Buffs.give(s, W.id("short_of_bullets")) end end end
    -- The lever.
    local door = m.task("door")
    if z.owner == "allied" and not own.opening then
      own.opening = now
      door = m.add("work", { id = "door", spots = {}, seconds = 1, need = 100, text = { "The door is opening. Keep the control room until it's open. While they have it, nothing moves.", false } })
      if K.line("their_tanks", "axis") then
        for i = 1, 3 do
          local x, y = m.free(m.along("allied", 0.95), QM.Camera.height() * (0.2 + i * 0.15), 90)
          m.park("axis", "leman_russ", x, y)
        end
        S.say("fingers", "There are three tanks behind the door, boss! They were waiting for us to open it!")
      end
    end
    if door and door.state == "open" and z.owner == "allied" and not z.contested then
      own.wide = min(1, (own.wide or 0) + dt / (tune.opens * (K.line("hinge", "allied") and 0.5 or 1)))
      door.got = floor(own.wide * 100 + 0.001)
    end
    if door and door.state == "done" then
      if not own.open then
        own.open = now
        own.next = now + 10
        m.add("work", { id = "ships", spots = {}, seconds = 1, need = own.mobs, text = { "The door is open, and the mobs are flying through it. Keep the control room. If they have it for too long, the door closes again.", false } })
      end
      if z.owner == "allied" then
        own.lost, z.note = nil, nil
        if now >= own.next then
          own.next = now + max(tune.least, m.minutes(tune.ships) / own.mobs)
          own.through, own.ship = own.through + 1, now
          m.task("ships").got = own.through
          m.count("through", own.through)
          if own.through >= own.mobs then return m.over("allied", { "Every last mob is through the door. Nobody is left to pull the lever back.", "" }) end
          m.say(("Mob %d of %d is through the door"):format(own.through, own.mobs))
        end
      else
        own.lost = own.lost or now
        local left = tune.closes - (now - own.lost)
        z.note = ("the door closes in %d"):format(max(0, math.ceil(left)))
        if left <= 0 then return ended(m) end
      end
    end
    -- The Guard have other plans for the station, unless somebody has taken the wires.
    if not K.line("stores", "allied") then
      local left = m.minutes(tune.blows) - now
      if left < 180 and not own.warned then
        own.warned = true
        S.say("An officer of the docks", "All ships away in three minutes. Then we blow the station.", "over the vox")
      end
      if left <= 0 then return ended(m) end
    end
  end,
  -- As long as somebody else could come, it isn't over, and what has flown through has flown through.
  gone = function(m, side)
    if side == "axis" then return false end
    if m.own.through > 0 then return "allied", { ("Nobody is left at the lever, but %d of your %d mobs are through."):format(m.own.through, m.own.mobs), "" } end
  end,
  goals = function(m, side, goal)
    local z = m.zone("controls")
    if m.own.opening then goal({ id = "lever", x = z.x, y = z.y, r = 220, act = z.owner == side and "stand" or "take", weight = 6 }) end
  end,
  draw = function(m)
    local own, now, high = m.own, W.now(), QM.Camera.height()
    local z, x = m.zone("controls"), m.along("allied", 0.985)
    -- The door, in two halves that slide apart, with the stars behind it.
    local wide = own.wide or 0
    paint(0.01, 0.01, 0.03)
    g.rectangle("fill", x, 0, 900, high)
    for i = 0, 70 do
      paint(1, 1, 0.9, 0.35 + 0.5 * ((i * 37) % 10) / 10)
      g.circle("fill", x + 20 + (i * 97) % 860, (i * 211) % high, 1 + i % 3)
    end
    for k = 0, 1 do
      local half = high / 2 * (1 - 0.86 * wide)
      local y = k == 0 and 0 or high - half
      paint(0.06, 0.06, 0.07)
      g.rectangle("fill", x - 30, y, 230, half)
      paint(0.33, 0.34, 0.36)
      g.rectangle("fill", x - 24, y, 218, half - 6)
      paint(0.2, 0.21, 0.22)
      for i = 0, floor(half / 130) do g.rectangle("fill", x, y + 14 + i * 130, 170, 96) end
      local edge = k == 0 and half - 36 or y + 6
      for i = 0, 8 do
        paint(i % 2 == 0 and 0.85 or 0.1, i % 2 == 0 and 0.65 or 0.1, 0.1)
        g.rectangle("fill", x - 24 + i * 24, edge, 24, 26)
      end
    end
    -- The control room.
    paint(0.07, 0.07, 0.08)
    g.rectangle("fill", z.x - 80, z.y - 56, 160, 112)
    paint(0.28, 0.29, 0.31)
    g.rectangle("fill", z.x - 75, z.y - 51, 150, 102)
    for i = 0, 4 do
      paint(z.owner == "allied" and 0.4 or 0.95, z.owner == "allied" and 0.95 or 0.35, 0.25, 0.5 + 0.5 * sin(now * 3 + i))
      g.rectangle("fill", z.x - 64 + i * 27, z.y - 42, 19, 11)
    end
    paint(0.8, 0.15, 0.1)
    g.push()
    g.translate(z.x, z.y + 22)
    g.rotate(own.opening and 0.8 or -0.8)
    g.rectangle("fill", -5, -44, 10, 44)
    g.circle("fill", 0, -46, 11)
    g.pop()
    if m.thing("generator") and not m.thing("generator").gone then
      paint(0.4, 0.75, 1, 0.13 + 0.05 * sin(now * 3))
      g.circle("fill", z.x, z.y, 300)
      paint(0.6, 0.85, 1, 0.6)
      g.setLineWidth(3)
      g.circle("line", z.x, z.y, 300)
      g.setLineWidth(1)
      local t = m.thing("generator")
      paint(0.1, 0.11, 0.14)
      g.rectangle("fill", t.x - 52, t.y - 40, 104, 80)
      paint(0.4, 0.75, 1, 0.8)
      g.circle("fill", t.x, t.y, 24)
    end
    if m.thing("door1") then
      for i = 1, 2 do
        local t = m.thing("door" .. i)
        paint(0.08, 0.08, 0.08)
        g.rectangle("fill", t.x - 26, t.y - 100, 52, 200)
        paint(t.gone and 0.12 or 0.42, t.gone and 0.1 or 0.4, t.gone and 0.09 or 0.34)
        g.rectangle("fill", t.x - 20, t.y - 94, 40, t.gone and 40 or 188)
        if t.gone then g.rectangle("fill", t.x - 20, t.y + 54, 40, 40) end
      end
    end
    -- A ship on its way out.
    if own.ship and now - own.ship < 7 then
      local t = (now - own.ship) / 7
      local sx, sy = z.x - 1500 + t * 4200, high / 2 + sin(own.ship) * 60
      paint(0, 0, 0, 0.3)
      g.ellipse("fill", sx - 60, sy + 90, 230, 64)
      paint(0.09, 0.07, 0.06)
      g.polygon("fill", sx + 250, sy, sx + 130, sy - 86, sx - 190, sy - 104, sx - 240, sy, sx - 190, sy + 104, sx + 130, sy + 86)
      paint(0.42, 0.2, 0.12)
      g.polygon("fill", sx + 236, sy, sx + 124, sy - 77, sx - 182, sy - 94, sx - 228, sy, sx - 182, sy + 94, sx + 124, sy + 77)
      paint(0.85, 0.75, 0.3)
      for i = 0, 4 do g.polygon("fill", sx + 120 - i * 9, sy - 56 + i * 24, sx + 196 - i * 9, sy - 46 + i * 24, sx + 120 - i * 9, sy - 36 + i * 24) end
      paint(1, 0.75, 0.25, 0.8)
      for i = -1, 1 do g.ellipse("fill", sx - 262 - 16 * sin(now * 30 + i), sy + i * 52, 46, 17) end
    end
  end,
}
if QM then
  QM.Buffs.define(W.id("better_gun"), { name = "A better gun", skill_bonus = 12, damage_bonus = 10, time = 3, stack = false })
  QM.Buffs.define(W.id("short_of_bullets"), { name = "Short of ammunition", burst_bonus = -50, skill_bonus = -10, time = 3, stack = false })
end

return {
  everybodys_ere = everybodys_ere, grot_job = grot_job, skarfang_again = skarfang_again, bug_door = bug_door, one_last_loot = one_last_loot, da_big_door = da_big_door,
}
end
