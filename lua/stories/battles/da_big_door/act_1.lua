-- The first act of the Orks' story.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local cos, sin, max, min = math.cos, math.sin, math.max, math.min

return function(K)
local paint = K.paint

-- Nick Da Boat. A lock for somebody small, and then everybody at once. ------------------------------------------------------------
local nick_da_boat = {
  told = {
    brief = { "fingers", "Our ship is in three pieces, and two of them are on fire. There's a barge at Berth Nineteen that nobody is using. It's locked, but I'm small, and there's a hole that they use for the rubbish. The boss says that it was his idea." },
    win = { "fingers", "We've got a boat. The boss sat in the big chair and pressed everything. It went up, so he pressed everything again. We can go to other worlds now, if we can work out which button it was." },
    loss = { "fingers", "We've got the front half of a boat. It flies, but it isn't happy about it. Skabnik says that the back half was only the slow part. I counted the Boyz, and then I counted them again and stopped." },
  },
  own = true, strength = { 1.2, 0.9 },
  tune = { need = 0.5, slow = 30 },
  deal = { axis = { { 0.35, from = "second" }, { 0.3, from = "third" }, { 0.2, call = "open" }, { 0.15, call = "leaving" } } },
  people = { fingers = { unit = "fingers", at = { 0.06, 0.6 } } },
  tasks = {
    { "work", id = "open", who = "fingers", seconds = 12, r = 110, spots = { { 0.6, 0.5, name = "The barge" } },
      text = "Get Fingers to the barge. He's the only one who fits through the hatch, and he needs a moment there with no enemy near. The barge leaves with whoever is on board." },
    { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "The port's guns are being turned round to face the berth." },
      wins = { "", "They have shot the back half off the barge, and you got away with the rest." } },
  },
  moments = {
    { on = "start", say = {
      { "gutzag", "That's a good boat. It's mine. Somebody go and tell them." },
      { "fingers", "It's locked, boss. I can get in and open it, if everybody stands in front of me." },
    } },
    { on = { "near", "landing", 700, "allied" }, say = { "fingers", "There's writing on the crates in there. It says Lament. I don't know who that is, but he's got a lot of crates." } },
    { on = { "done", "open" }, call = { "axis", "open", { "north", 0.5, 0.6 } }, say = {
      { "fingers", "It's open! There's nobody in here. There were people in here, and now there's only their boots." },
      { "gutzag", "EVERYBODY ON THE BOAT!" },
    }, run = function(m)
      local p = m.task("open").spots[1]
      m.add("reach", { id = "aboard", place = { x = p.x, y = p.y, r = 210 }, name = "The barge", leaves = true, need = math.ceil(m.brought("allied") * m.tune.need),
        text = { "The barge is open. Get half of your army on board.", false }, wins = { "You have a ship.", "" }, loses = { "", "Too few of you are left to fly the barge." } })
    end },
    { on = { "got", "aboard", 8 }, call = { "axis", "leaving", { "south", 0.6, 0.7 } }, say = { "skabnik", "I've found the lever that makes it go. I'm going to pull it soon. I can't help it." } },
    { on = { "left", "time", 90 }, say = { "skabnik", "My teeth are ringing. They're turning the big guns round. We've got a minute and a half." } },
  },
  setup = function(m)
    local p, at = m.task("open").spots[1], m.place("allied", "landing")       -- the only place in a harbour that is empty for sure
    p.x, p.y = at.x, at.y + 60
  end,
  tick = function(m) K.anybody(m, "open", m.tune.slow, "Fingers has run away. Anybody can break the barge open, but it takes longer and makes more noise.") end,
  draw = function(m)
    local p = m.task("open").spots[1]
    g.push()
    g.translate(p.x, p.y - 105)
    paint(0.06, 0.06, 0.06)
    g.polygon("fill", -210, -62, 170, -62, 235, 0, 170, 62, -210, 62)
    paint(0.33, 0.35, 0.36)
    g.polygon("fill", -205, -57, 167, -57, 228, 0, 167, 57, -205, 57)
    paint(0.24, 0.25, 0.26)
    for i = 0, 5 do g.rectangle("fill", -190 + i * 52, -46, 44, 92) end
    paint(0.55, 0.42, 0.14)
    g.rectangle("fill", 120, -30, 60, 60)
    paint(0.12, 0.2, 0.24)
    g.rectangle("fill", 150, -22, 24, 44)
    local open = m.task("open").state == "done"
    paint(open and 0.9 or 0.1, open and 0.75 or 0.1, open and 0.35 or 0.1)
    g.rectangle("fill", -40, 44, 80, 22)
    if open then
      paint(0.4, 0.4, 0.38)
      g.polygon("fill", -36, 66, 36, 66, 48, 112, -48, 112)
    end
    g.pop()
  end,
}

-- Oo's Da Boss. One of his own finishes it, once he looks weak enough. ---------------------------------------------------------------
local oos_da_boss = {
  told = {
    brief = { "fingers", "There's a boss here called Skarfang. He says he's in charge of every Ork in the system, and our boss says that he is. They can't both be, so they're going to hit each other until one of them stops saying it." },
    win = { "fingers", "Skarfang has left. He says he'll be back, and he said it quite loudly for somebody without front teeth. His Boyz are ours now. I've moved my blanket a bit further from them." },
    loss = { "fingers", "The boss says that he won and that he was only lying down. Some of our Boyz are with Skarfang now, and so is a quarter of our Loot. The boss doesn't want to talk about it, so I've written it on the wall." },
  },
  tune = { health = 2000, weak = 0.35, coup = 8 },
  change = {
    krump_allied = { text = "Beat Skarfang in the ring while his mob is watching. His own Nobz are watching as well, and they don't want a boss who loses. When he looks weak enough, one of them will do something about it." },
  },
  moments = {
    { on = "start", say = {
      { "Skarfang", "Every Ork on this moon is mine. That makes you mine, and I don't like the look of you." },
      { "gutzag", "I've got a jaw made of iron and a mob that wants its dinner. Come here." },
    } },
    { on = function(m) local s = A.by_id(m.own.boss.axis) return s and s.health < s.maxHealth * 0.7 end, say = { "One of Skarfang's Nobz", "The boss is bleeding. Has anybody else seen that the boss is bleeding?" } },
    { id = "coup", on = function(m) local s = A.by_id(m.own.boss.axis) return s and s.health < s.maxHealth * m.tune.weak end, say = {
      { "One of Skarfang's Nobz", "That's enough of him. I'm having a go myself!" },
    }, run = function(m) m.own.coup = W.now() + m.tune.coup end },
    { on = function(m) local s = A.by_id(m.own.boss.allied) return s and s.health < s.maxHealth * 0.35 end, say = { "snikk", "He's coming apart nicely. Leave me the arm, if there's one over." } },
  },
  setup = function(m) K.ring(m, "Skarfang", m.tune.health) end,
  tick = function(m)
    K.slug(m)
    if m.own.coup and W.now() >= m.own.coup then m.over("allied", { "One of Skarfang's own Nobz has thrown him out.", "" }) end
  end,
}

-- Drive It Like Ya Stole It. The truck doesn't stop for anybody. ----------------------------------------------------------------------
local function truck_of(m) return m.own.truck and K.car(m.own.truck) end
local drive_it_like_ya_stole_it = {
  told = {
    brief = { "fingers", "The boat is empty. The Guard send a fuel truck down the causeway every day, at the same time, on the same road. If I had a truck full of fuel, I'd send it at a different time. But I don't have one yet." },
    win = { "fingers", "We've got the fuel, and we've got the truck that it was in. There were two Trukks parked at the end of the road with the keys in, so we've got those as well. It has been a very good road." },
    loss = { "fingers", "It got away. We drove after it in our last Trukk until the wheels came off, and then a bit further. The boss is still shouting at the wheels." },
  },
  own = true, strength = { 1, 0.75 },
  tune = { pace = 0.62, tough = 4, quick = 0.9 },
  deal = { axis = { { 0.3, from = { "road", 0.66, 0.74 } }, { 0.25, from = { "south", 0.4, 0.5 } }, { 0.25, at = 2.6 }, { 0.2, call = "stolen" } } },
  people = {
    trukk = { unit = "trukk", at = { 0.02, 0.42 }, group = "Da last Trukk" },
    truck = { unit = "centaur", side = "axis", at = { 0.95, 0.445 }, name = "Fuel truck", group = "Fuel truck" },
  },
  tasks = {
    { "work", id = "climb", spots = { { 0.95, 0.445, name = "Fuel truck" } }, seconds = 22, r = 190, open = true,
      text = "The fuel truck is coming down the causeway towards you, and it won't stop. Keep somebody right beside it until your Boyz have climbed on. You can go back and try again as often as you like until it reaches your edge of the map." },
  },
  moments = {
    { on = "start", say = {
      { "fingers", "There it is, boss, right on time. It isn't slowing down." },
      { "gutzag", "Then run next to it. How hard can it be?" },
    } },
    { on = function(m) local p = m.task("climb").spots[1] return (p.got or 0) > 6 end, say = { "A truck driver", "There's something green on the back. There's something green on the back!", "over the vox" } },
    { id = "stolen", on = { "done", "climb" }, call = { "axis", "stolen", { "north", 0.4, 0.5 } }, say = {
      { "gutzag", "MINE! Who can drive?" },
      { "fingers", "Nobody, boss. But it's going the right way already." },
    } },
    { on = { "after", "stolen", 25 }, say = { "skabnik", "Don't let them hit it. It's fuel. I'd like to see that, but not today." } },
  },
  setup = function(m)
    m.own.truck = S.ids("truck")[1]
    local v = truck_of(m)
    v.maxHealth, v.speed = v.maxHealth * m.tune.tough, v.speed * m.tune.pace
    v.health, v.wh.uncounted = v.maxHealth, true
    G.of(v).third = true
    G.fire(G.of(v), "hold")
  end,
  worked = function(m, t)
    if t.id ~= "climb" then return end
    local old = truck_of(m)
    local x, y = old.x, old.y
    W.vehicles.leave(old)
    local v = m.park("allied", "centaur", x, y)
    v.name, G.of(v).name = "The boss's truck", "The boss's truck"
    v.maxHealth, v.speed = v.maxHealth * m.tune.tough, v.speed * m.tune.quick
    v.health, m.own.truck, m.own.mine = v.maxHealth, v.id, true
    G.order(G.of(v), { x = 60, y = y })
    m.add("escort", { id = "home", who = { v.id }, place = "edge", leaves = true, name = "Your edge of the map", them = "The boss's truck",
      text = { "The truck is yours. Drive it off your own edge of the map before they shoot it.", false }, wins = { "You have the truck, and the fuel in it.", "" }, loses = { "", "The truck has burnt, and the fuel with it." } })
  end,
  tick = function(m)
    local v = truck_of(m)
    if m.own.mine then return end
    if not v or v.x < 130 then return m.over("axis", { "", "The truck has got away." }) end
    v.health, v.flagged = v.maxHealth, max(v.flagged or 0, 2)      -- it's no use to anybody as a wreck, and you can hear it for miles
    K.drives(v, 60, m.place("allied", "road").y)
    local p = m.task("climb").spots[1]
    p.x, p.y = v.x, v.y
  end,
}

-- Free Da Ladz. Whoever is let out hits the first one he sees. -------------------------------------------------------------------------
local free_da_ladz = {
  told = {
    brief = { "fingers", "The Guard shoot every Ork they catch, only not here. There's an important human who wants live ones. He's got hundreds of them in cages, and nobody has let them hit anything for weeks. The boss wants them. I'd stand well back when the doors open." },
    win = { "fingers", "They're with us now. It took a while, because they wanted to fight everybody first, and we were nearest. We've got the prison too. It has very good doors. Skabnik wants people to put behind them." },
    loss = { "fingers", "The Boyz we sent in are in the cages now, next to the ones that we were going to let out. They wave when we walk past. We'll have to do without them for a bit." },
  },
  own = true, strength = { 1, 0.8 },
  tune = { mad = 26, mob = 7 },
  deal = { axis = { { 0.3, from = "first" }, { 0.3, from = "second" }, { 0.25, from = "third" }, { 0.15, call = "riot" } } },
  tasks = {
    { "work", id = "cages", need = 4, seconds = 12, spots = { { 0.34, 0.22, room = 80, name = "Cage" }, { 0.42, 0.78, room = 80, name = "Cage" }, { 0.62, 0.2, room = 80, name = "Cage" }, { 0.68, 0.76, room = 80, name = "Cage" }, { 0.86, 0.5, room = 80, name = "Cage" } },
      text = "Open four of the five cages. Somebody has to stay at each for a moment, with no guard near. The Orks inside will hit whoever is closest for a while, your Boyz too, and then they're yours.",
      wins = "The cages are open, and everybody who was in them is on your side by now." },
    { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "The inquisitor's own soldiers are on their way." }, wins = { "", "The inquisitor's soldiers have locked the prison again, with your Boyz inside." } },
  },
  moments = {
    { on = "start", say = {
      { "gutzag", "Those are Orks in there. In boxes. That's no way to keep an Ork." },
      { "fingers", "They'll be in a bad mood, boss. I'd let them hit somebody before we ask them anything." },
    } },
    { on = { "got", "cages", 1 }, say = {
      { "An Ork in a cage", "WHO DO I HIT? WHO DO I HIT FIRST?" },
      { "gutzag", "That's what I like to hear. Not me!" },
    } },
    { on = { "got", "cages", 2 }, call = { "axis", "riot", { "north", 0.8, 0.95 } }, say = { "An Ork in a cage", "They put bugs in front of the cage. Then they wrote down how fast the bugs ran at us. I liked the bugs." } },
    { on = { "got", "cages", 3 }, say = { "skabnik", "Look at these locks. I could keep people in here. They could build things for me." } },
    { on = { "left", "time", 90 }, say = { "skabnik", "I can hear them in my teeth. Somebody important is coming, and he isn't pleased." } },
  },
  setup = function(m) m.own.loose = {} end,
  worked = function(m, t, i)
    if t.id ~= "cages" then return end
    local p = t.spots[i]
    local ids, group = m.put("allied", { { "nob", 1 }, { "slugga_boy", m.tune.mob } }, p.x, p.y)
    if not group then return end
    for _, id in ipairs(ids) do
      local s = A.by_id(id)
      s.wh.wild, s.wh.uncounted = "own", true
      G.leave(s)
    end
    table.insert(m.own.loose, { ids = ids, till = W.now() + m.tune.mad, name = "Cage" .. i })
    m.say("They're out, and they hit whoever is closest")
  end,
  tick = function(m)
    for _, e in ipairs(m.own.loose) do
      if not e.calm and W.now() >= e.till then
        e.calm = true
        local men = {}
        for _, id in ipairs(e.ids) do
          local s = A.by_id(id)
          if s and A.fit(s) then
            s.wh.wild, s.wh.uncounted = nil, nil
            K.sides(s, "allied")
            men[#men + 1] = s
          end
        end
        if men[1] then
          G.make("allied", "mob", men[1], men).name = e.name
          m.say("They've calmed down. They're yours now")
        end
      end
    end
  end,
  draw = function(m)
    for i, p in ipairs(m.task("cages").spots) do
      paint(0.1, 0.1, 0.1)
      g.rectangle("fill", p.x - 72, p.y - 56, 144, 112)
      paint(0.26, 0.24, 0.2)
      g.rectangle("fill", p.x - 68, p.y - 52, 136, 104)
      if not p.done then
        for k = 0, 7 do
          local x, y = p.x - 45 + k % 4 * 30 + sin(W.now() * 3 + k * 2 + i) * 4, p.y - 22 + math.floor(k / 4) * 42 + cos(W.now() * 4 + k) * 3
          paint(0.1, 0.16, 0.07)
          g.circle("fill", x, y, 12)
          paint(0.32, 0.5, 0.2)
          g.circle("fill", x, y, 9)
        end
      end
      paint(0.52, 0.5, 0.45)
      g.setLineWidth(3)
      for k = 0, 9 do if not p.done or k < 3 or k > 6 then g.line(p.x - 68 + k * 15, p.y + 52, p.x - 68 + k * 15, p.y + 34) end end
      g.rectangle("line", p.x - 68, p.y - 52, 136, 104)
      g.setLineWidth(1)
    end
  end,
}

-- Dinner. It is hungry too. ---------------------------------------------------------------------------------------------------------------
local LAIRS = { { 0.72, 0.72 }, { 0.5, 0.25 }, { 0.86, 0.3 }, { 0.4, 0.78 } }
local dinner = {
  told = {
    brief = { "fingers", "Nobody has eaten since the crash, and the Boyz have started looking at each other. There's a squig under the city. It ate the humans' emergency food, and now it's the size of a house. The boss says that's the right size." },
    win = { "fingers", "We ate for two days. Then we slept on it and ate the rest. It had young ones, and the boss is riding on one of them. He says that he's trained it. I think it hasn't noticed him yet." },
    loss = { "fingers", "It got away, and it isn't hungry any more. We are. I've counted the Boyz, and I've counted the squigs in the pen, and I'm not telling anybody either number." },
  },
  own = true, strength = { 1.1, 0.1 },
  force = { axis = { { unit = "hormagaunt", n = 6, from = "second" }, { unit = "warrior_ranged", n = 1, at = 5 }, { unit = "termagant", n = 8, at = 5 } } },
  tune = { health = 1500, armour = 1, bites = 6, long = 190, hungry = 34, hunts = 26, flees = 0.2, near = 300, sign = 22, heals = 2, minutes = 14, least = 0.3 },
  deal = { axis = { { 0.4, from = "second" }, { 0.3, from = "third" }, { 0.3, at = 4 } } },
  moments = {
    { on = "start", say = {
      { "gutzag", "I can smell it. It smells like a hundred dinners." },
      { "fingers", "It can smell us as well, boss. It smells a hundred dinners too." },
    } },
    { id = "meets", on = function(m) return m.own.hunts end, say = { "gutzag", "It's coming to us! Good! Stand still and look tasty." } },
    { on = function(m) return m.own.fled end, say = { "fingers", "It's going round the other side. It's hurt. Follow the big wet footprints." } },
    { on = { "minute", 5 }, say = { "snikk", "There are bugs down here too. They've come for the same thing. Save me its stomach, I want to see who's in it." } },
    { on = function(m) local s = A.by_id(m.own.prey) return s and s.health < s.maxHealth * 0.4 end, say = { "gutzag", "It's getting tired! Nobody eats before I say so!" } },
  },
  setup = function(m)
    local own, tune, x, y = m.own, m.tune, S.spot(m, LAIRS[1], 60)
    local s = K.beast(m, x, y, { name = "Da big squig", health = tune.health * m.size / 600, armour = tune.armour })
    own.prey, own.lairs, own.at, own.hungry, own.sign = s.id, {}, 1, W.now() + tune.hungry, W.now() + 8
    for i, at in ipairs(LAIRS) do
      local lx, ly = S.spot(m, at, 60)
      own.lairs[i] = { x = lx, y = ly }
    end
    m.add("kill", { id = "prey", who = { s.id }, lone = true, name = "Da big squig",
      text = { "Hunt the big squig and kill it. You only see it from close by, and the marker shows where it left the last sign. When it's hungry it comes for you.", false },
      wins = { "It's dead, and dinner is ready.", "" } })
    m.add("survive", { id = "time", side = "axis", seconds = m.minutes(tune.minutes), least = 0, text = { false, "It is looking for a deeper tunnel." }, wins = { "", "It has gone where nobody can follow it, and everybody is still hungry." } })
    m.add("survive", { id = "enough", least = max(1, math.floor(m.brought("allied") * tune.least)), text = { false, false }, loses = { "", "It has eaten too many of you." } })
  end,
  tick = function(m)
    local own, tune, s = m.own, m.tune, A.by_id(m.own.prey)
    if not (s and A.fit(s)) then return end
    local now = W.now()
    local close = K.count(s, tune.near, "allied") > 0
    if own.hunts then
      own.from = own.from or s.health
      if now > own.hunts or s.health < own.from - s.maxHealth * tune.flees then
        -- Enough for now: to the lair that is furthest from everybody.
        local best, most
        for i, l in ipairs(own.lairs) do
          local near = 9999
          A.near(l.x, l.y, 3000, function(_, d) near = min(near, d) end, "allied")
          if i ~= own.at and (not best or near > most) then best, most = i, near end
        end
        own.fled = own.fled or s.health < own.from - 1
        own.at, own.hunts, own.from, own.hungry, own.runs = best, nil, nil, now + tune.hungry, now + 12
      end
    elseif now >= own.hungry or close and now > (own.runs or 0) then own.hunts = now + tune.hunts end
    local lair = own.lairs[own.at]
    if own.hunts then
      if not K.bites(s, 600, tune.bites) then
        local prey, least
        for _, e in ipairs(A.all("allied")) do local d = K.apart(e, s) if not least or d < least then prey, least = e, d end end
        if prey then QM.AI.move(s, prey.x, prey.y, true) end
      end
    else
      s.wh.wild = nil
      K.sides(s, "axis")
      if K.apart(s, lair) > 80 then QM.AI.move(s, lair.x, lair.y, true) else s.health = min(s.maxHealth, s.health + tune.heals) end
    end
    K.hides(s, not own.hunts and not close)
    if now >= own.sign then
      own.sign = now + tune.sign
      own.prints = own.prints or {}
      table.insert(own.prints, 1, { x = s.x, y = s.y })
      own.prints[9] = nil
      local t = m.task("prey")
      t.x, t.y = s.x, s.y
    end
  end,
  -- While it bites somebody of yours it stands on the other side, and it's still there.
  gone = function(m, side)
    local s = A.by_id(m.own.prey)
    if side == "axis" and s and A.fit(s) then return false end
  end,
  draw = function(m)
    local s = A.by_id(m.own.prey)
    if s and not QM.Buffs.has(s, W.id("prey_hidden")) then K.draw_beast(s, m.tune.long) end
    for i, p in ipairs(m.own.prints or {}) do
      paint(0.16, 0.05, 0.04, 0.75 - i * 0.07)
      g.ellipse("fill", p.x, p.y, 34, 26)
      for k = -1, 1 do g.ellipse("fill", p.x + k * 22, p.y - 30 + math.abs(k) * 8, 9, 13) end
    end
  end,
}

-- Shiny. Whatever is in the crate, he has to tell them that it isn't that. -------------------------------------------------------------------
local ISNT = {
  "Is it that one? No. That's a kettle. Keep the kettle.",
  "It's shinier than that. And it goes round. No, the other way round.",
  "That's a box of hats! Fingers wants one, and he can't have it.",
  "That's nearly it. It's exactly it, only it's a different thing.",
}
local shiny = {
  told = {
    brief = { "fingers", "Skabnik can shout back at the voice in his teeth, but he needs a part. I asked him what it looks like, and he said shiny. There are ten thousand crates on Customs Row. I asked again, and he said very shiny." },
    win = { "fingers", "We've got it. It was in the last crate that we opened, because we stopped opening them. Skabnik cried a bit. It goes in his machine, and he says that it needs four more of something else." },
    loss = { "fingers", "We came home with less than the Guard did, so Skabnik is using something that looks similar. It's a clock. Now and then his machines stop, and I think it's because they want to know the time." },
  },
  change = {
    loot_allied = { text = "Carry off more crates than the Guard, over your own edge of the map. Four of the seven are enough. Nobody knows which of them has the shiny thing in it, and that includes Skabnik.",
      wins = { "You have most of the crates, and the shiny thing is in one of them.", "" } },
    loot_axis = { text = { false, "The Guard are carrying the same crates away." }, wins = { "", "The Guard have most of the crates." } },
  },
  people = { skabnik = { unit = "skabnik", at = { 0.05, 0.4 } } },
  moments = {
    { on = "start", say = {
      { "skabnik", "It's here! I can feel it in my teeth! It's in a crate!" },
      { "gutzag", "They're all crates." },
      { "skabnik", "It's in one of those!" },
    } },
    { on = { "minute", 4 }, say = { "A customs clerk", "I need a signature for those! Every one of them needs a signature!" } },
  },
  picked = function(m, item)
    local own = m.own
    if item.side ~= "allied" or item.told then return end
    item.told, own.opened = true, (own.opened or 0) + 1
    if ISNT[own.opened] then S.say("skabnik", ISNT[own.opened]) end
  end,
}

-- Grotz' Day Out. An empty flat, and somebody who talks in it. ----------------------------------------------------------------------------
local FLATS = { { 0.44, 0.24, door = true, name = "A flat" }, { 0.6, 0.8, door = true, name = "A flat" }, { 0.76, 0.26, door = true, name = "A flat" } }
local grotz_day_out = K.grots({
  told = {
    brief = { "fingers", "Skabnik wants to know where the voice comes from. It's somewhere in the Lower Habs, and somebody has to go and look. A Boy can be seen from a mile away. So I'm going, with some of the others, and nobody asked them either." },
    win = { "fingers", "There was a flat with nobody in it and a voice coming out of the floor. It asked for help very nicely, and it hadn't got a mouth. Humans have mouths. So it isn't the humans who are shouting. Also, I have a hat now." },
    loss = { "fingers", "I found it. I was there, and I saw it, and it's that way. No, that way. Skabnik has pointed the machine, so it's too late to ask me again. I didn't get a hat either." },
  },
  strength = { 0.5, 0.7 },
  tasks = {
    { "work", id = "flats", who = { "fingers", "grots" }, need = false, seconds = 7, spots = FLATS,
      text = "The voice is in one of three flats. Send a Grot to the door of each and let him listen, with no guard near." },
    { "work", id = "hat", who = "fingers", need = false, seconds = 3, open = true, spots = { { 0.52, 0.52, name = "A hat" } }, text = "Somebody has left an officer's hat on a wall. Fingers would like it." },
    { "survive", id = "grots", who = { "fingers", "grots" }, least = 2, loses = { "", "There aren't enough Grots left to find anything." } },
    { "survive", id = "time", side = "axis", minutes = 14, least = 0, text = { false, "It's getting light." }, wins = { "", "It is light, and everybody can see the Grots." } },
  },
  moments = {
    { on = "start", say = {
      { "fingers", "Right. We're not here. If anybody asks, we're rats." },
      { "A Grot", "What if they don't like rats?" },
      { "fingers", "Then we're not rats either. Come on." },
    } },
    { on = { "done", "hat" }, say = { "fingers", "It's a good hat. It has a skull on the front. People will do what I say now." } },
    { on = { "failed", "unseen" }, say = { "gutzag", "I heard shooting! I'm not sitting here and listening to other people's shooting!" } },
    { on = { "left", "time", 90 }, say = { "fingers", "The sky is going grey. I look a lot more like a Grot in the light." } },
  },
  setup = function(m) m.own.right = W.rng("story")(3) end,
  worked = function(m, t, i)
    if t.id == "hat" then return m.close(t, "done") end
    if t.id ~= "flats" then return end
    if i ~= m.own.right then
      m.own.wrong = (m.own.wrong or 0) + 1
      return S.say("A Grot", m.own.wrong == 1 and "There's a human asleep in here. It's snoring, but it isn't shouting." or "It's a kitchen. I've eaten the soap.")
    end
    m.close(t, "done")
    m.own.hole = { x = t.spots[i].x, y = t.spots[i].y }
    S.say("A voice from the floor", "This is the Good Measure. We have 31 alive. Please, is anybody there?")
    S.say("fingers", "There's nobody in here. It's a hole. There's a hole in the floor, and it's asking me how I am.")
    S.say("fingers", "It's stopped. I think it heard me. Everybody out, quietly, and then not quietly.")
    m.add("reach", { id = "home", who = S.ids({ "fingers", "grots" }), need = 2, place = "edge", leaves = true, name = "Your edge of the map",
      text = { "It isn't the humans who are shouting. Get two Grots back to your own edge of the map to tell the others.", false },
      wins = { "Fingers is back, and he knows where the voice comes from.", "" }, loses = { "", "Nobody has come back to say where it is." } })
  end,
  draw = function(m)
    local h, hat = m.own.hole, m.task("hat").state == "open" and m.task("hat").spots[1]
    if h then
      paint(0.24, 0.2, 0.17)
      g.ellipse("fill", h.x, h.y, 46, 33)
      paint(0.02, 0.02, 0.02)
      g.ellipse("fill", h.x, h.y, 36, 25)
      paint(0.5, 0.2, 0.32, 0.5 + 0.3 * sin(W.now() * 2))
      g.ellipse("line", h.x, h.y, 41, 29)
    end
    if hat then
      paint(0.05, 0.05, 0.06)
      g.ellipse("fill", hat.x, hat.y + 5, 17, 7)
      g.rectangle("fill", hat.x - 13, hat.y - 10, 26, 14)
      paint(0.6, 0.12, 0.1)
      g.rectangle("fill", hat.x - 13, hat.y - 1, 26, 4)
      paint(0.9, 0.8, 0.4)
      g.circle("fill", hat.x, hat.y - 4, 4)
    end
  end,
})

-- Shout Back. It gets louder, and in the end somebody comes who has been shouting himself. ------------------------------------------------
local shout_back = {
  told = {
    brief = { "fingers", "There's a pole on top of the highest hill in the city. Skabnik has bolted his machine to it, and he's going to shout back at whoever it is. The humans want their pole back. I've put moss in my ears." },
    win = { "fingers", "Three mobs heard us and came. The bugs heard us too, and they came first. So that's who has been shouting. The boss is so happy that he hit me twice. Bugs are the best fight there is, he says, after Octarius." },
    loss = { "fingers", "The machine stopped in the middle of a word. Skabnik says that it was the best word. Somebody heard us all the same, and he's brought his mob to ask what we were going to say." },
  },
  strength = { 0.8, 1 },
  tune = { minutes = 10, waves = 5, every = 1.5, machine = 900, bugs = 6.2 },
  change = {
    line = { text = "Keep Skabnik's machine running until everybody has heard it. Hold at least two of your three positions on the hill, and keep the enemy away from the machine.",
      wins = "Everybody has heard you, and so has whoever was shouting.", loses = "You have lost the hill, and the machine is quiet." },
  },
  people = {
    skabnik = { unit = "skabnik", at = { 0.46, 0.45 } },
    bugs_north = { unit = "warrior_ranged", side = "axis", at = { 0.97, 0.3 }, with = { { "termagant", 9 } }, origin = "leviathan", scale = true, wait = true },
    bugs_middle = { unit = "warrior_melee", side = "axis", at = { 0.99, 0.5 }, with = { { "hormagaunt", 10 } }, origin = "leviathan", scale = true, wait = true },
    bugs_south = { unit = "warrior_ranged", side = "axis", at = { 0.97, 0.7 }, with = { { "termagant", 9 } }, origin = "leviathan", scale = true, wait = true },
  },
  moments = {
    { on = "start", say = {
      { "skabnik", "It's on! It isn't loud yet. It has to warm up. Then it's loud." },
      { "gutzag", "What's it saying?" },
      { "skabnik", "It's saying OI." },
    } },
    { on = { "minute", 3 }, say = { "skabnik", "Louder now! They can hear that in orbit! Can you hear it? CAN YOU HEAR IT?" }, run = function(m) m.own.loud = 2 end },
    { on = { "minute", 4.7 }, say = { "An officer of the Guard", "Turn that thing off! Whoever you are, turn it off! You don't know what it brings!", "through a loudhailer" } },
    { id = "answer", on = function(m) return W.now() >= m.minutes(m.tune.bugs) end, enter = { "bugs_north", "bugs_middle", "bugs_south" }, say = {
      { "skabnik", "It's stopped. The voice has stopped. It's listening to me." },
      { "gutzag", "BUGS! It was BUGS who were shouting! That's the best thing I've ever heard!" },
    }, run = function(m)
      m.own.loud = 3
      m.say("Whoever was shouting is here")
    end },
    { on = { "left", "line", 40 }, say = { "skabnik", "Nearly done! It's got one more OI in it, and that one's the biggest!" } },
  },
  setup = function(m)
    m.own.loud = 1
    local x, y = S.spot(m, { 0.5, 0.45 }, 90)
    m.add_thing({ id = "shouta", name = "Skabnik's machine", side = "allied", x = x, y = y, r = 100, health = m.tune.machine })
    m.add("destroy", { id = "quiet", side = "axis", things = { "shouta" }, text = { false, "They want to break the machine. Blasts do it, and anybody who stands next to it undisturbed." }, wins = { "", "The machine is broken." } })
  end,
  draw = function(m)
    local t = m.thing("shouta")
    K.draw_shouta(t.x, t.y, 1.1 + m.own.loud * 0.15, not t.gone and m.own.loud or nil)
  end,
}

return {
  nick_da_boat = nick_da_boat, oos_da_boss = oos_da_boss, drive_it_like_ya_stole_it = drive_it_like_ya_stole_it, free_da_ladz = free_da_ladz,
  dinner = dinner, shiny = shiny, grotz_day_out = grotz_day_out, shout_back = shout_back,
}
end
