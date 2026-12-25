-- The second act of the Orks' story.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local cos, sin, max, min, floor = math.cos, math.sin, math.max, math.min, math.floor

return function(K)
local paint = K.paint

-- Up Da Pile. Taking the flag is half of it. ---------------------------------------------------------------------------------------------
local up_da_pile = {
  told = {
    brief = { "fingers", "There's a flag on top of the highest heap on the moon. Whoever holds it is the biggest boss here, and all the others have to listen to him. So they're all up there now, not listening to each other." },
    win = { "fingers", "The boss has the flag. He's holding it in his good hand and won't put it down, not even for soup. Two mobs have come over to us. The others are thinking about it, and I can hear it from here." },
    loss = { "fingers", "We're the second biggest. I thought that was good, but it means that everybody wants to fight us, and nobody wants to fight the biggest. I've explained this to the boss, and now I've got a bump." },
  },
  tune = { keep = 1.6 },
  change = {
    line = { text = "Fight your way up the heap. Take the three ledges, one behind the other. The flag is on the third.", wins = false },
  },
  moments = {
    { on = "start", say = {
      { "gutzag", "That's my flag up there. I can tell, because I want it." },
      { "fingers", "Everybody who has ever had it is up there, boss. They'd all like it back." },
    } },
    { on = { "zone", "first", "allied" }, say = { "A boss on the heap", "You! Off my heap! I had that flag for a whole afternoon!" } },
    { on = { "done", "line" }, troops = { "axis", { { unit = "slugga_boy", n = 12, leader = "nob" } }, from = { "north", 0.86, 0.96 } }, say = {
      { "gutzag", "I'VE GOT IT! IT'S MINE! LOOK AT ME!" },
      { "fingers", "They're looking, boss. All of them." },
    }, run = function(m)
      W.battle.reinforce("axis", { { unit = "shoota_boy", n = 11, leader = "nob" } }, m.flank("allied", "south", 0.86, 0.96))
      m.add("hold", { id = "flag", zones = { "third" }, grace = 20, seconds = m.minutes(m.tune.keep), text = { "You have the flag. Keep it until the others have given up.", false },
        wins = { "Nobody on this moon has a bigger flag than you.", "" }, loses = { "", "Somebody else has the flag now." } })
    end },
    { on = { "left", "flag", 25 }, say = { "A boss on the heap", "All right! All right, it's his! For now!" } },
  },
  draw = function(m)
    local z = m.zone("third")
    local mine = z.owner == "allied"
    paint(0.16, 0.13, 0.1)
    g.ellipse("fill", z.x, z.y, 62, 44)
    paint(0.36, 0.3, 0.24)
    g.ellipse("fill", z.x, z.y - 4, 50, 34)
    paint(0.1, 0.08, 0.06)
    g.setLineWidth(7)
    g.line(z.x, z.y, z.x + 6, z.y - 120)
    g.setLineWidth(1)
    local w = sin(W.now() * 4) * 7
    paint(0.06, 0.05, 0.05)
    g.polygon("fill", z.x + 6, z.y - 122, z.x + 102, z.y - 112 + w, z.x + 92, z.y - 62 - w, z.x + 5, z.y - 62)
    paint(mine and 0.75 or 0.2, mine and 0.18 or 0.35, mine and 0.12 or 0.62)
    g.polygon("fill", z.x + 9, z.y - 118, z.x + 96, z.y - 108 + w, z.x + 87, z.y - 66 - w, z.x + 8, z.y - 66)
    paint(0.92, 0.88, 0.7)
    g.circle("fill", z.x + 48, z.y - 92, 14)
    g.rectangle("fill", z.x + 40, z.y - 84, 16, 12)
    paint(0.08, 0.06, 0.05)
    g.circle("fill", z.x + 43, z.y - 94, 4)
    g.circle("fill", z.x + 53, z.y - 94, 4)
  end,
}

-- Bug Huntin'. It hunts as well, and its head has to come home. ----------------------------------------------------------------------------
local bug_huntin = {
  told = {
    brief = { "fingers", "Some of the Boyz say that the bugs are bigger than the boss. They've only said it to me, so I told him. Now we're going to get him a big head to put on the boss pole. Skabnik wants the throat, because it's very loud." },
    win = { "fingers", "The head's on the pole. It still opens its mouth now and then, but Snikk says that's only wind. Nobody thinks that bugs are frightening any more, apart from the ones who carried it." },
    loss = { "fingers", "It ate them, and then it moved like them for a bit. It's learned how we do things. That must have been quick. The boss has gone quiet, and I'm staying out of reach." },
  },
  strength = { 1.1, 0.5 },
  tune = { prey = "carnifex", tough = 1.3, minutes = 15, rests = 20, strikes = 40 },
  change = {
    prey = { name = "Da big bug", text = "There's a big one among the dead trees. Find it and kill it before it finds whoever is standing alone. The marker shows the last sign of it.", wins = false },
    time = { text = { false, "It is eating, and the longer it eats, the more it knows about you." }, wins = { "", "It has eaten enough of you, and has gone." } },
  },
  moments = {
    { on = "start", say = {
      { "gutzag", "I want the biggest one. If there's one behind it that's bigger, I want that one." },
      { "fingers", "Boss, I don't think we're the only ones hunting." },
    } },
    { on = function(m) return m.own.victim end, say = { "fingers", "It's coming! It's picked the one who's by himself. Stay together, everybody stay together!" } },
    { on = function(m) return (m.own.lair_nr or 0) > 1 end, say = { "snikk", "It's running, and it isn't frightened. It ran the way the Boyz run. It's been watching us." } },
    { id = "dead", on = { "done", "prey" }, say = {
      { "gutzag", "HA! WHO'S BIGGER NOW?" },
      { "skabnik", "Careful with the throat! I need that! It has to come home in one piece!" },
    } },
  },
  setup = function(m) K.rename(A.by_id(m.own.prey), "Da big bug") end,
  tick = function(m)
    local s = A.by_id(m.own.prey)
    if s and A.fit(s) then m.own.last = { x = s.x, y = s.y } end
    if m.item("head") then K.laden(m, { "head" }, 3) end
  end,
  done = function(m, t)
    if t.id ~= "prey" then return end
    local p = m.own.last or m.place("allied", "second")
    m.add_item({ id = "head", name = "The big head", x = min(player.endLine, p.x), y = p.y })
    m.add("carry", { id = "home", items = { "head" }, place = "edge", name = "Your edge of the map", text = { "Carry the head off your own edge of the map. It's heavy, and the others want it back.", false },
      wins = { "There's a big head on the boss pole.", "" } })
  end,
  draw = function(m)
    local e = m.item("head")
    if not e or e.home then return end
    local y = e.y - (e.by and 34 or 0)
    paint(0.12, 0.06, 0.1)
    g.ellipse("fill", e.x, y, 34, 25)
    paint(0.5, 0.32, 0.45)
    g.ellipse("fill", e.x, y, 30, 21)
    paint(0.86, 0.8, 0.66)
    for i = -2, 2 do g.polygon("fill", e.x + 18, y + i * 7 - 3, e.x + 38, y + i * 8, e.x + 18, y + i * 7 + 3) end
    paint(0.95, 0.8, 0.2)
    g.circle("fill", e.x + 8, y - 10, 4)
    g.circle("fill", e.x + 8, y + 10, 4)
  end,
}

-- Krump Da Guns. They see you the whole way up. ----------------------------------------------------------------------------------------------
local GUNS = { "gun1", "gun2", "gun3" }
local krump_da_guns = {
  told = {
    brief = { "fingers", "There are big guns at the top of the city. They've shot down every Ork ship that tried to land here, and that's why ours is in three pieces. Skabnik wants the barrels. The boss wants to know who fired them." },
    win = { "fingers", "The guns are down, and we've got the barrels. Skabnik says that two of them make one good throat. Ships can land here now. The first one came down on top of the kitchen, but it was a good landing." },
    loss = { "fingers", "The guns are still there. A mob came in to join us while we were busy, and the guns weren't busy. It was very bright. We've written down their names, as far as we could remember them." },
  },
  own = true, strength = { 1, 0.75 },
  tune = { every = 13, lands = 6.5 },
  deal = { axis = { { 0.3, from = "second" }, { 0.2, from = { "north", 0.35, 0.45 } }, { 0.3, from = "third" }, { 0.2, call = "guns" } } },
  things = {
    { id = "gun1", name = "Port gun", side = "axis", at = { 0.86, 0.2 }, room = 90, r = 130, health = 520 },
    { id = "gun2", name = "Port gun", side = "axis", at = { 0.92, 0.5 }, room = 90, r = 130, health = 520 },
    { id = "gun3", name = "Port gun", side = "axis", at = { 0.86, 0.8 }, room = 90, r = 130, health = 520 },
  },
  tasks = {
    { "destroy", id = "guns", things = GUNS, text = "Destroy the three guns at the top of the city. They shoot at you the whole way up, so don't stand still, and get out from under the marks on the ground." },
    { "survive", id = "time", side = "axis", minutes = 15, least = 0, text = { false, "The Guard are bringing more people up in the lifts." }, wins = { "", "The lifts are full of soldiers, and the guns are still firing." } },
  },
  moments = {
    { on = "start", say = {
      { "gutzag", "There's the guns that shot my ship. Hello, guns." },
      { "fingers", "They've seen us, boss. Everybody spread out. No, not behind me!" },
    } },
    { on = { "got", "guns", 1 }, call = { "axis", "guns", { "south", 0.9, 0.99 } }, say = { "skabnik", "Mind the barrels! You're hitting the best bit!" } },
    -- A mob that has heard of you wants to land, whatever stands up there.
    { id = "ship", on = function(m) return W.now() >= m.minutes(m.tune.lands) end, run = function(m)
      m.own.ship = { x = m.along("allied", 0.3), y = QM.Camera.height() * 0.3, at = W.now() + 9 }
    end, say = {
      { "An Ork in a ship", "OI! IS THIS WHERE THE FIGHT IS? WE'RE COMING DOWN!", "over the vox" },
      { "fingers", "There's a ship! It's one of ours! Are the guns still up there?" },
    } },
  },
  tick = function(m)
    local own, up = m.own, {}
    for _, id in ipairs(GUNS) do if not m.thing(id).gone then up[#up + 1] = m.thing(id) end end
    if up[1] and W.now() >= (own.next or 20) then
      own.next = W.now() + m.tune.every
      for _, gun in ipairs(up) do K.shell(m, "allied", "card_mortar", 110, gun) end
    end
    if own.ship and not own.landed and W.now() >= own.ship.at then
      own.landed = true
      if up[1] then
        W.cards.kit.drop("axis", 0.1, "card_basilisk", own.ship.x, own.ship.y)
        QM.Fire.start(own.ship.x, own.ship.y, { size = 9, time = 90 })
        S.say("fingers", "Oh. They were still up there.")
      else
        W.battle.reinforce("allied", { { unit = "slugga_boy", n = 9, leader = "nob" } }, m.flank("allied", "north", 0.28, 0.36))
        S.say("An Ork in a ship", "THAT'S A PROPPA LANDING! WHERE ARE THEY?")
      end
    end
    if m.task("barrels") then K.laden(m, GUNS, 3) end
  end,
  done = function(m, t)
    if t.id ~= "guns" then return end
    for _, id in ipairs(GUNS) do m.add_item({ id = id, name = "A gun barrel", x = m.thing(id).x + 60, y = m.thing(id).y }) end
    m.add("carry", { id = "barrels", items = GUNS, need = 2, place = "edge", name = "Your edge of the map", text = { "The guns are quiet. Carry two of the barrels off your own edge of the map.", false },
      wins = { "The guns are gone, and Skabnik has his barrels.", "" } })
    S.say("skabnik", "Two of them! I need two! If you see a third, I need three!")
  end,
  draw = function(m)
    local all = A.all("allied")
    local to = all[1]
    for _, id in ipairs(GUNS) do
      local t, e = m.thing(id), m.item(id)
      K.draw_gun(t.x, t.y, to and math.atan2(to.y - t.y, to.x - t.x) or math.pi, t.gone)
      if e and not e.home then
        paint(0.1, 0.1, 0.09)
        g.rectangle("fill", e.x - 56, e.y - (e.by and 40 or 8), 112, 17)
        paint(0.34, 0.36, 0.3)
        g.rectangle("fill", e.x - 53, e.y - (e.by and 37 or 5), 106, 11)
      end
    end
    local ship = m.own.ship
    if ship and not m.own.landed then
      local up = max(0, ship.at - W.now()) / 9
      local x, y, big = ship.x - up * 900, ship.y - up * 500, 1 + up * 1.5
      paint(0, 0, 0, 0.35)
      g.ellipse("fill", ship.x, ship.y, 90 * (1.3 - up), 50 * (1.3 - up))
      paint(0.12, 0.1, 0.08)
      g.polygon("fill", x + 90 * big, y, x - 60 * big, y - 44 * big, x - 90 * big, y, x - 60 * big, y + 44 * big)
      paint(0.55, 0.2, 0.12)
      g.polygon("fill", x + 80 * big, y, x - 52 * big, y - 36 * big, x - 80 * big, y, x - 52 * big, y + 36 * big)
      paint(1, 0.7, 0.2)
      g.circle("fill", x - 92 * big, y, 16 * big)
    end
  end,
}

-- Da Ring. Three of them, one after another. -----------------------------------------------------------------------------------------------------
local BOSSES = {
  { name = "Urgok da Small", unit = "nob", health = 650, says = "They call me small. I like that. It means they stand closer." },
  { name = "Da Twin", unit = "meganob", health = 950, says = "I had a brother. We had one plate, and I won." },
  { name = "Old Teefgrinda", unit = "warboss", health = 1300, says = "I've been in this ring since before it was round. Which of you is next?" },
}
local function next_boss(m)
  local own = m.own
  own.nr = (own.nr or 1) + 1
  local b = BOSSES[own.nr]
  local s = A.by_id(m.put("axis", { { b.unit, 1 } }, own.ring.x + 110, own.ring.y)[1])
  s.maxHealth, s.health, s.flagged, own.boss.axis = b.health, b.health, 1e6, s.id
  K.rename(s, b.name)
  own.next = { allied = W.now() + 15, axis = W.now() + 20 }
  m.add("kill", { id = "boss" .. own.nr, who = { s.id }, name = b.name, text = { ("Beat %s in the ring. That's number %d of three."):format(b.name, own.nr), false } })
  S.say(b.name, b.says)
end
local da_ring = {
  told = {
    brief = { "fingers", "There are three bosses here who have never lost in the ring, and their mobs won't follow anybody who hasn't been in it. So somebody has to go in and fight all three. The boss asked who wanted to, and then he looked at me, and then everybody laughed." },
    win = { "fingers", "Three bosses and three mobs, and they're all ours. They're telling everybody that they always liked us. I've swept up the teeth. It's a good year for teeth." },
    loss = { "fingers", "Ours is on Snikk's table, and he won't be in a fight for a while. He keeps asking if he won. The mobs of the ones he did beat are coming with us, and the others are laughing. It's a big laugh for a small moon." },
  },
  tune = { health = 1100, between = 20, gets_back = 0.45 },
  change = {
    krump_allied = { text = "Beat three bosses in the ring, one after another. Between two fights you can send in somebody else.", wins = false },
  },
  moments = {
    { on = "start", say = {
      { "fingers", "In the red corner, our boss! In the other red corner, all of theirs!" },
      { "Urgok da Small", BOSSES[1].says },
    } },
    { on = function(m) return m.own.boss.axis and m.own.next.axis - W.now() < 1 end, say = { "gutzag", "He's got friends helping him! Get in there and help me, but not too much!" } },
  },
  setup = function(m)
    K.ring(m, BOSSES[1].name, BOSSES[1].health)
    m.count("bosses", 0)
  end,
  tick = K.slug,
  done = function(m, t)
    local own = m.own
    if t.id == "krump_allied" or t.id:find("^boss") then
      m.count("bosses", own.nr or 1)
      if own.nr == #BOSSES then return m.over("allied", { "You have beaten all three of them, and nobody else has ever done that.", "" }) end
      own.pause = (own.pause or 0) + 1
      m.add("survive", { id = "pause" .. own.pause, seconds = m.tune.between, least = 0,
        text = { "Select a mob, and its boss fights next. If you don't, the last one goes on, a bit more out of breath each time.", false } })
      m.say("The next one is getting ready")
    elseif t.id:find("^pause") then
      local mine = A.by_id(own.boss.allied)
      for _, group in ipairs(W.hands.selected()) do
        local s = group.kind == "mob" and group.leader and A.by_id(group.leader)
        if s and A.fit(s) and not s.wh.ride then
          K.steps_in(m, s, m.tune.health)
          mine, group.watches = s, true
          S.say(s.name, "My turn! Hold my shoota!")
          break
        end
      end
      if mine and A.fit(mine) then
        mine.health = min(mine.maxHealth, mine.health + mine.maxHealth * m.tune.gets_back)
        m.task("krump_axis").who, m.task("krump_axis").name = { mine.id }, mine.name
      end
      next_boss(m)
    end
  end,
}

-- Squig Town Rodeo. The crates don't stay where they are. ------------------------------------------------------------------------------------------
local function squig_at(q, now)
  local t = max(0, min(1, (now - q.from) / max(0.1, q.till - q.from)))
  return q.x0 + (q.x1 - q.x0) * t, q.y0 + (q.y1 - q.y0) * t
end
local function runs(m, q, x, y, speed)
  x, y = max(500, min(player.endLine - 500, x)), max(110, min(QM.Camera.height() - 110, y))
  x, y = m.free(x, y, 30)
  q.x0, q.y0 = squig_at(q, W.now())
  local d = math.sqrt((x - q.x0) ^ 2 + (y - q.y0) ^ 2)
  q.x1, q.y1, q.from, q.till = x, y, W.now(), W.now() + d / speed
end
local squig_town_rodeo = {
  told = {
    brief = { "fingers", "Old Snagrot has the best squigs on the moon, and he doesn't sell to people he doesn't know. He ties his crates to them so that nobody can steal them. The boss says that we'll get to know his squigs first, and him after that." },
    win = { "fingers", "Every mob has a squig now. Some of them have two, but the squigs don't know it yet. Snagrot says that anybody who can catch his can buy them, and at half price. He counted my fingers and said that I'd be all right." },
    loss = { "fingers", "We didn't catch the squigs. The squigs have come home with us. They're in the soup, and I don't mean cooked. The boss is up on the roof, and Snagrot is laughing so loudly that we can hear him from here." },
  },
  tune = { minutes = 11, walks = 34, runs = 82, near = 230 },
  change = {
    loot_allied = { text = "Every crate is tied to a squig. Catch more of them than Snagrot's Boyz and carry the crates off your own edge of the map. Four of the seven are enough. They run from whoever comes near, so come from two sides.",
      wins = { "You have caught most of the squigs, and Snagrot is impressed.", "" } },
    loot_axis = { text = { false, "Snagrot's Boyz want their squigs back." }, wins = { "", "Snagrot's Boyz have caught most of the squigs." } },
  },
  moments = {
    { on = "start", say = {
      { "Old Snagrot", "Those are my squigs! If you can catch one, you can keep what's on it! You can't catch one!" },
      { "gutzag", "I've got the longest arms on this moon." },
    } },
    { on = function(m) return m.own.caught end, say = { "fingers", "Got one! It's got me as well! Somebody take the other end!" } },
    { on = function(m) return (m.own.caught or 0) >= 3 end, say = { "Old Snagrot", "Not Gertrud! She's a good girl! Oh, he's got Gertrud." } },
  },
  setup = function(m)
    m.own.squigs = {}
    for _, id in ipairs(m.task("loot_allied").items) do
      local e = m.item(id)
      m.own.squigs[id] = { x0 = e.x, y0 = e.y, x1 = e.x, y1 = e.y, from = W.now(), till = W.now() }
      e.name = "A squig with a crate"
    end
  end,
  picked = function(m, e, s)
    if not m.own.squigs[e.id] then return end
    m.own.squigs[e.id], e.name = nil, "A crate"
    if s.faction == "allied" then m.own.caught = (m.own.caught or 0) + 1 end
  end,
  tick = function(m)
    local now, rng = W.now(), W.rng("story")
    for _, id in ipairs(m.task("loot_allied").items) do
      local q, e = m.own.squigs[id], m.item(id)
      if q then
        e.x, e.y = squig_at(q, now)
        local dx, dy, n = 0, 0, 0
        A.near(e.x, e.y, m.tune.near, function(s, d) dx, dy, n = dx + (e.x - s.x) / max(20, d), dy + (e.y - s.y) / max(20, d), n + 1 end)
        if n > 0 and now >= (q.scared or 0) then
          local d = max(0.01, math.sqrt(dx * dx + dy * dy))
          q.scared = now + 1.6
          runs(m, q, e.x + dx / d * 260 + rng(120) - 60, e.y + dy / d * 260 + rng(120) - 60, m.tune.runs)
        elseif now > q.till + 3 then runs(m, q, e.x + rng(700) - 350, e.y + rng(500) - 250, m.tune.walks) end
      end
    end
  end,
  draw = function(m)
    for _, q in pairs(m.own.squigs) do
      local x, y = squig_at(q, W.now())
      K.draw_squig(x, y, q.x1 < q.x0 and -1 or 1, 1.35, true)
    end
  end,
}

-- Da Track. Round and round, and the last one gives up. ----------------------------------------------------------------------------------------------
local da_track = {
  told = {
    brief = { "fingers", "Redwheel has more vehicles than anybody on the moon, and he only listens to people who can drive. So we're going to race him, all the way round it. I asked where the finish line is, and he laughed for so long that his moustache fell off." },
    win = { "fingers", "We were still in front when his last one gave up. Redwheel says that it was the best day of his life. He says that about most days. His bikers are riding with us for a while, and I've been told to hold on." },
    loss = { "fingers", "He lapped us. Then he told everybody that he'd lapped us, and then he lapped us again while he was telling them. He thinks less of us now, and he thinks it very loudly." },
  },
  tune = { racers = 3, tough = 9 },
  change = {
    race_allied = { need = 1, leaves = false, wins = false, name = "On and on", loses = { "", "You have nothing left that drives." },
      text = "Race Redwheel round the moon. There's no finish line. Each time the first one comes round, the last one gives up. The side that still has somebody driving wins. You're allowed to shoot." },
    race_axis = { need = 1, leaves = false, wins = false, text = { false, false }, loses = { "Redwheel has nothing left that drives.", "" } },
  },
  moments = {
    { on = "start", say = {
      { "Redwheel", "Round the moon! Whoever is last gives up! It's a very simple race, and I always win it!" },
      { "gutzag", "Which one is the pedal?" },
    } },
    { on = function(m) return (m.own.laps or 0) >= 2 end, say = { "Redwheel", "You're still here! I like you! Now get out of my way!" } },
  },
  done = function(m, t) if t.id:find("^race_") then m.own.round = t.side end end,
  tick = function(m)
    local own = m.own
    if not own.round then return end
    own.round, own.laps = nil, (own.laps or 0) + 1
    m.count("laps", own.laps)
    local all = K.racers(m)
    local last = all[#all]
    if last and #all > 1 then
      if last.faction == "allied" then S.say("fingers", "That was our last one, and he's given up. He says his legs hurt. He was driving!")
      else S.say("Redwheel", "Useless! Get off the track! Go and paint something!") end
      if last.weapon then W.battle.off(last) else W.battle.drive_off(last) end
      W.state.mission.away[last.id] = nil
      table.remove(all)
    end
    local left = { allied = 0, axis = 0 }
    for _, v in ipairs(all) do left[v.faction] = left[v.faction] + 1 end
    if left.axis == 0 then return m.over("allied", { "You are still in front, and Redwheel's last racer has given up.", "" }) end
    if left.allied == 0 then return m.over("axis", { "", "Your last racer has given up, and Redwheel is still driving." }) end
    m.say(("Round %d. You have %d left, and Redwheel has %d"):format(own.laps + 1, left.allied, left.axis))
    K.road_goes_on(m, {
      allied = { text = { "Another round. The last one of all gives up when the first one is round.", false }, loses = { "", "You have nothing left that drives." } },
      axis = { text = { false, false }, loses = { "Redwheel has nothing left that drives.", "" } },
    })
  end,
}

-- Umie Train. A city that doesn't wait. --------------------------------------------------------------------------------------------------------------------
local CITY = { long = 900, high = 560 }
local umie_train = {
  told = {
    brief = { "fingers", "The machine is going to be as big as a church, and nobody can lift a church. The humans have a city with a crane on it. It's the biggest crane in three systems. The trouble is that the city drives. The boss says that if it can drive, it can be stolen." },
    win = { "fingers", "We've got the crane, and quite a lot of the kitchen that was next to it. The city didn't stop. I don't think that they've noticed yet. Skabnik has picked up the boat with it, only to see, and then he put it down." },
    loss = { "fingers", "It got away. You wouldn't think that a city could get away, but it only has to go slightly faster than us. Then we had to walk home, and the boss made us carry him for some of it." },
  },
  own = true, strength = { 1, 0.75 },
  tune = { pace = 13, starts = 0.34, guns = 12 },
  deal = { axis = { { 0.35, from = { "road", 0.4, 0.5 } }, { 0.25, from = "second" }, { 0.2, from = "third" }, { 0.2, call = "crane" } } },
  people = { trukk = { unit = "trukk", at = { 0.03, 0.4 } }, trukk2 = { unit = "trukk", at = { 0.03, 0.62 } } },
  tasks = {
    { "work", id = "crane", need = false, spots = { { 0.34, 0.5, name = "The crane" } }, seconds = 40, r = 230, open = true,
      text = "The city is driving away. Catch it, and stay beside the crane at its back until your Boyz have taken it off. It doesn't matter if they shoot at you meanwhile." },
    { "carry", id = "bits", items = { "bit1", "bit2", "bit3", "bit4" }, place = "edge", name = "Your edge of the map", text = "Things have come loose along its tracks. Take whatever you like home with you." },
  },
  items = { { id = "bit1", name = "A piece of the city", at = { 0.3, 0.3 } }, { id = "bit2", name = "A piece of the city", at = { 0.42, 0.7 } }, { id = "bit3", name = "A piece of the city", at = { 0.52, 0.3 } }, { id = "bit4", name = "A piece of the city", at = { 0.62, 0.72 } } },
  moments = {
    { on = "start", say = {
      { "fingers", "That's the city, boss. That's all of it. It's going." },
      { "gutzag", "After it! I want the pointy bit at the back!" },
    } },
    { on = function(m) local p = m.task("crane").spots[1] return (p.got or 0) > 8 end, say = { "The driver of the city", "There are Orks on the back. Can we go any faster? No? What do you mean, this is faster?", "over the vox" } },
    { on = function(m) return m.own.city.x > m.along("allied", 0.7) and m.task("crane").state == "open" end, say = { "skabnik", "It's getting away! That's my crane! Run like something's behind you!" } },
  },
  setup = function(m) m.own.city = { x = m.along("allied", m.tune.starts) + CITY.long / 2 + 160, y = m.place("allied", "road").y } end,
  worked = function(m, t)
    if t.id ~= "crane" then return end
    local p = t.spots[1]
    m.close(t, "done")
    m.add_item({ id = "hook", name = "The crane", x = p.x, y = p.y })
    m.add("carry", { id = "home", items = { "hook" }, place = "edge", name = "Your edge of the map", text = { "The crane has come off. Drag it off your own edge of the map. It's heavy.", false },
      wins = { "You have the biggest crane in three systems.", "" } })
    m.call("axis", "crane", m.flank("allied", "south", 0.35, 0.45))
    S.say("gutzag", "It's off! It fell on somebody! Pick it up, and then pick him up!")
  end,
  tick = function(m, dt)
    local own, t = m.own, m.task("crane")
    local city = own.city
    city.x = city.x + m.tune.pace * dt
    if t.state == "open" then
      t.spots[1].x, t.spots[1].y = city.x - CITY.long / 2 - 60, city.y
      if city.x - CITY.long / 2 > player.endLine then return m.over("axis", { "", "The city has got away, and it has taken its crane with it." }) end
    end
    if W.now() >= (own.shoots or 30) and city.x - CITY.long / 2 < player.endLine then
      own.shoots = W.now() + m.tune.guns
      K.shell(m, "allied", "card_mortar", 120, city)
    end
    if m.item("hook") then K.laden(m, { "hook" }, 3) end
  end,
  draw = function(m)
    local city, w, h = m.own.city, CITY.long, CITY.high
    local x, y, now = city.x - w / 2, city.y - h / 2, W.now()
    if x < player.endLine + 900 then
      for k = 0, 1 do
        local ty = k == 0 and y - 34 or y + h - 40
        paint(0.07, 0.06, 0.05)
        g.rectangle("fill", x, ty, w, 74)
        paint(0.24, 0.22, 0.19)
        for i = 0, 29 do g.rectangle("fill", x + (i * 30 + now * 26) % (w - 14), ty + 5, 13, 64) end
      end
      paint(0.13, 0.11, 0.09)
      g.rectangle("fill", x + 10, y + 20, w - 20, h - 40)
      paint(0.42, 0.33, 0.24)
      g.rectangle("fill", x + 16, y + 26, w - 32, h - 52)
      for i = 0, 6 do for k = 0, 3 do
        local s = (i * 7 + k * 5) % 4
        paint(0.1, 0.09, 0.08)
        g.rectangle("fill", x + 130 + i * 104, y + 44 + k * 118, 90, 100)
        paint(0.3 + s * 0.06, 0.27 + s * 0.05, 0.24 + s * 0.04)
        g.rectangle("fill", x + 134 + i * 104, y + 48 + k * 118, 82, 92)
        if (i + k) % 2 == 0 then paint(0.95, 0.8, 0.4) g.rectangle("fill", x + 150 + i * 104, y + 70 + k * 118, 12, 12) end
      end end
      for i = 0, 2 do
        paint(0.1, 0.1, 0.1)
        g.circle("fill", x + 230 + i * 230, y + h / 2, 34)
        paint(0.3, 0.3, 0.3, 0.35)
        for k = 1, 4 do g.circle("fill", x + 230 + i * 230 - k * 46 - now * 30 % 46, y + h / 2 - k * 12, 20 + k * 9) end
      end
    end
    local e = m.item("hook")
    if e and e.home then return end
    local cx, cy, a = e and e.x or x - 20, e and e.y - (e.by and 26 or 0) or city.y, e and 2.7 or math.pi + sin(now * 0.7) * 0.12
    g.push()
    g.translate(cx, cy)
    g.rotate(a)
    g.scale(e and 0.55 or 1)
    paint(0.09, 0.08, 0.05)
    g.rectangle("fill", -40, -34, 74, 68)
    g.rectangle("fill", 20, -17, 200, 34)
    paint(0.8, 0.62, 0.15)
    g.rectangle("fill", -35, -29, 64, 58)
    g.rectangle("fill", 26, -12, 188, 5)
    g.rectangle("fill", 26, 7, 188, 5)
    g.setLineWidth(4)
    for i = 0, 6 do g.line(30 + i * 26, -10, 56 + i * 26, 10) end
    paint(0.15, 0.15, 0.15)
    g.setLineWidth(7)
    g.arc("line", "open", 226, 0, 15, -2.2, 2.2)
    g.setLineWidth(1)
    g.pop()
  end,
}

-- Big Cold Fing. It has to be fought without being killed. ----------------------------------------------------------------------------------------------------
local ICE = { 0.6, 0.5 }
local big_cold_fing = {
  told = {
    brief = { "fingers", "There's a Squiggoth in the ice. It's a squig the size of a building, and it's been asleep since the last time that Orks were here. The humans found it and covered it up again, which is the only clever thing that I've ever seen them do. Da Kernel wants it." },
    win = { "fingers", "It followed Skabnik home. It sleeps in the yard, and it's the yard that has had to move. Da Kernel came to see it. He stood there for a long time with his hands behind his back. I think he likes us." },
    loss = { "fingers", "It woke up, and it didn't like anybody. It's still down there somewhere. If you go to Whitewake you'll meet it, and so will everybody else. Da Kernel says that he never asked for it. He did." },
  },
  own = true, strength = { 1.1, 0.5 },
  tune = { health = 4200, floor = 0.45, long = 330, armour = 2, bites = 12, calm = 1.5, few = 4, near = 420 },
  deal = { axis = { { 0.35, from = "second" }, { 0.35, from = "third" }, { 0.3, at = 5 } } },
  people = { skabnik = { unit = "skabnik", at = { 0.06, 0.45 }, with = { { "slugga_boy", 5 } } } },
  tasks = {
    { "work", id = "wake", who = "skabnik", spots = { { 0.6, 0.5, room = 150, name = "The thing in the ice" } }, r = 170, seconds = 10,
      text = "Get Skabnik to the thing in the ice. He knows how to wake it up, or says that he does." },
    { "survive", id = "time", side = "axis", minutes = 20, least = 0, text = { false, "The tunnels are filling up with bugs." }, wins = { "", "There are too many bugs down here now, and nobody can get near it." } },
  },
  moments = {
    { on = "start", say = {
      { "Da Kernel", "It's in there. Keep it alive, keep it interested, and don't let it leave.", "over the vox" },
      { "skabnik", "All it needs is something loud and something hot. I've brought both. I've brought a lot of both." },
    } },
    { id = "awake", on = { "done", "wake" }, say = {
      { "skabnik", "It's working! It's opened an eye! It's a big eye!" },
      { "gutzag", "Keep it busy! It's only playing! KEEP IT BUSY!" },
    } },
    { on = function(m) local t = m.task("calm") return t and t.got > 45 end, say = { "skabnik", "It's slowing down! It's bitten so many of us that it's getting bored!" } },
    { on = { "done", "calm" }, say = { "skabnik", "Now! Everybody keep still! I'm going to scratch it behind the ear. Has it got an ear?" } },
  },
  setup = function(m)
    local p = m.task("wake").spots[1]
    m.own.ice = { x = p.x, y = p.y }
  end,
  worked = function(m, t)
    local own, tune = m.own, m.tune
    if t.id == "wake" then
      local s = K.beast(m, own.ice.x, own.ice.y, { name = "Da Squiggoth", health = tune.health, armour = tune.armour })
      own.beast = s.id
      m.add("work", { id = "calm", spots = {}, seconds = 1, need = 100, text = { "Keep it busy until it has calmed down. It calms down as long as four of your people are close to it. Don't worry about hurting it.", false } })
    elseif t.id == "tame" then m.over("allied", { "The Squiggoth is yours, and it knows your smell.", "" }) end
  end,
  done = function(m, t)
    if t.id ~= "calm" then return end
    local s = A.by_id(m.own.beast)
    s.wh.wild = nil
    K.sides(s, "allied")
    s.wh.uncounted = true
    m.add("work", { id = "tame", who = S.ids("skabnik"), spots = { { x = s.x, y = s.y, name = "Da Squiggoth" } }, r = 170, seconds = 6, open = true,
      text = { "It's standing still. Bring Skabnik close, so that it gets used to him.", false } })
  end,
  tick = function(m, dt)
    local own, tune = m.own, m.tune
    K.anybody(m, "wake", 20, "Skabnik is down. Somebody else will have to wake it up. Hit the ice with anything.")
    K.anybody(m, "tame", 12, "Skabnik is down. Somebody else will have to make friends with it.")
    local s, t = own.beast and A.by_id(own.beast), m.task("calm")
    if not s then return end
    s.health = max(s.health, s.maxHealth * tune.floor)            -- nothing down here can kill it
    if t.state == "open" then
      local n = K.count(s, tune.near, "allied")
      if n >= tune.few then own.calm = min(100, (own.calm or 0) + tune.calm * dt) end
      t.got = floor(own.calm or 0)
      if not K.bites(s, 700, tune.bites) then
        local prey, least
        for _, side in ipairs({ "allied", "axis" }) do for _, e in ipairs(A.all(side)) do
          local d = K.apart(e, s)
          if e ~= s and (not least or d < least) then prey, least = e, d end
        end end
        if prey then QM.AI.move(s, prey.x, prey.y, true) end
      end
    elseif m.task("tame") then
      K.sides(s, "allied")
      s.wh.wild = nil
      QM.AI.hold(s)
      m.task("tame").spots[1].x, m.task("tame").spots[1].y = s.x, s.y
    end
  end,
  gone = function(_, side) if side == "axis" then return false end end,          -- it's about the beast, whoever else is left
  draw = function(m)
    local p, awake = m.own.ice, m.own.beast
    paint(0.36, 0.52, 0.6, awake and 0.5 or 0.9)
    g.ellipse("fill", p.x, p.y, 150, 112)
    if not awake then
      paint(0.2, 0.16, 0.2, 0.75)
      g.ellipse("fill", p.x, p.y, 98, 74)
      paint(0.75, 0.7, 0.6, 0.7)
      for i = 0, 4 do g.polygon("fill", p.x + 40 + i * 9, p.y + 6, p.x + 50 + i * 9, p.y + 6, p.x + 45 + i * 9, p.y + 30) end
    end
    if awake then K.draw_beast(A.by_id(awake), m.tune.long, true) end
    paint(0.8, 0.93, 1, 0.55)
    g.setLineWidth(3)
    for i = 0, 8 do
      local a = i * 0.698 + (awake and 0.2 or 0)
      g.line(p.x + cos(a) * 40, p.y + sin(a) * 30, p.x + cos(a + 0.15) * 95, p.y + sin(a + 0.15) * 70, p.x + cos(a) * 150, p.y + sin(a) * 112)
    end
    g.setLineWidth(1)
  end,
}

-- Tithe Day. The hopper, and everybody's share. -------------------------------------------------------------------------------------------------------------------
local GRAIN = { "sack1", "sack2", "sack3", "sack4", "sack5", "sack6", "sack7", "sack8" }
local tithe_day = {
  told = {
    brief = { "fingers", "The machine needs a horn, and Skabnik has seen a grain hopper that he likes. The farmers have run away and left everything behind, and nobody has told us what they were running from. So we go in, we take the hopper, and we don't stay for lunch." },
    win = { "fingers", "We've got the horn, and we've got a whole harvest. I don't know what grain is for, but there's a lot of it, and everybody has a sack. The bugs were quite upset. We weren't there any more to see it." },
    loss = { "fingers", "The hopper fell off, and all we've got is grain. It has gone green, so the Boyz thought that it was food. Half the camp is lying down, and Snikk is happier than I've ever seen him." },
  },
  own = true, strength = { 1, 0.9 },

  deal = { axis = { { 0.15, from = "second" }, { 0.15, from = "third" }, { 0.2, at = 2.6 }, { 0.25, at = 4.4, from = { "north", 0.6, 0.75 } }, { 0.25, at = 6, from = { "south", 0.6, 0.75 } } } },
  people = { trukk = { unit = "trukk", at = { 0.02, 0.4 } }, trukk2 = { unit = "trukk", at = { 0.02, 0.62 } } },
  items = {
    { id = "hopper", name = "The hopper", at = { 0.72, 0.5 } },
    { id = "sack1", name = "Grain", at = { 0.42, 0.25 } }, { id = "sack2", name = "Grain", at = { 0.45, 0.72 } }, { id = "sack3", name = "Grain", at = { 0.55, 0.3 } }, { id = "sack4", name = "Grain", at = { 0.57, 0.78 } },
    { id = "sack5", name = "Grain", at = { 0.66, 0.2 } }, { id = "sack6", name = "Grain", at = { 0.68, 0.72 } }, { id = "sack7", name = "Grain", at = { 0.8, 0.3 } }, { id = "sack8", name = "Grain", at = { 0.82, 0.7 } },
  },
  tasks = {
    { "carry", id = "hopper", items = { "hopper" }, place = "edge", name = "Your edge of the map", text = "Get the hopper from the silos and off your own edge of the map. It's heavy, so whoever carries it is slow." },
    { "carry", id = "share", items = GRAIN, need = 4, place = "edge", name = "Your edge of the map", text = "No Ork goes home without his share. Take four loads of grain as well. Whoever carries more is slower." },
    { "survive", id = "time", side = "axis", minutes = 9, least = 0, text = { false, "The swarm is nearly here." }, wins = { "", "The swarm is everywhere, and the hopper has fallen off on the way." } },
  },
  moments = {
    { on = "start", say = {
      { "skabnik", "That's the one! Look at the shape of it! It's a horn! Somebody has been keeping grain in a perfectly good horn!" },
      { "fingers", "It's very quiet here, boss. There's a dinner on that table, and nobody has eaten it." },
    } },
    { on = { "minute", 2.6 }, say = { "fingers", "The grain is moving, and there isn't any wind. Can we go?" } },
    { on = { "picked", "hopper" }, say = { "skabnik", "Don't dent it! If you dent it, it'll be out of tune!" } },
    { on = { "minute", 6 }, say = { "gutzag", "That's a lot of bugs. Take what you've got! And him! Take what he's got!" } },
  },
  tick = function(m)
    K.laden(m, GRAIN)
    K.laden(m, { "hopper" }, 4)
  end,
  done = function(m, t) if t.id ~= "time" then K.all_done(m, { "hopper", "share" }, "You have the horn, and everybody has his share.") end end,
  draw = function(m)
    local e = m.item("hopper")
    if e.home then return end
    local y = e.y - (e.by and 40 or 0)
    paint(0.1, 0.09, 0.07)
    g.polygon("fill", e.x - 66, y - 46, e.x + 66, y - 46, e.x + 20, y + 44, e.x - 20, y + 44)
    paint(0.6, 0.56, 0.46)
    g.polygon("fill", e.x - 59, y - 41, e.x + 59, y - 41, e.x + 16, y + 39, e.x - 16, y + 39)
    paint(0.35, 0.32, 0.26)
    g.ellipse("fill", e.x, y - 42, 58, 13)
    paint(0.8, 0.65, 0.25)
    g.ellipse("fill", e.x, y - 41, 44, 8)
  end,
}

-- Da Meetin'. Everybody fights everybody until one of them is left. ------------------------------------------------------------------------------------------------------
local RIVALS = { "uzgob", "redwheel", "kernel" }
local da_meetin = {
  told = {
    brief = { "fingers", "All the bosses are here. They all want to fight the bugs, and they all want to be in charge of it. There's one way of sorting that out, and it isn't talking. I've brought a chair, and I'm sitting behind something." },
    win = { "fingers", "Our boss was the last one standing, so he's in charge of the Waaagh! Three more mobs are ours. Everybody has agreed not to argue about it, and it has lasted since breakfast." },
    loss = { "fingers", "Our boss was standing for quite a long time, but not the longest. There's another boss in charge now, and he takes half of everything. It turns out that he's a friend of Skarfang's. I wrote that on the wall, and somebody has rubbed it out." },
  },
  own = true, strength = { 1, 0.6 },
  tune = { health = 620 },
  deal = { axis = { { 0.6, from = "third" }, { 0.4, at = 2.5 } } },
  people = {
    uzgob = { unit = "warboss", side = "axis", name = "Boss Uzgob", at = { 0.76, 0.5 }, with = { { "slugga_boy", 9 } }, group = "Uzgob's mob" },
    redwheel = { unit = "nob", side = "axis", name = "Redwheel", at = { 0.58, 0.24 }, with = { { "slugga_boy", 8 } }, origin = "evil_sunz", wild = true, wait = true },
    kernel = { unit = "nob", side = "axis", name = "Da Kernel", at = { 0.6, 0.76 }, with = { { "shoota_boy", 8 } }, origin = "blood_axes", wild = true, wait = true },
  },
  moments = {
    { on = "start", when = { flag = "second_biggest" }, say = { { "Redwheel", "There's the one who couldn't get the flag! Him first!" }, { "gutzag", "Come on, then! All of you! One at a time or in a heap!" } } },
    { on = "start", when = { no_flag = "second_biggest" }, say = { { "Boss Uzgob", "He's got the flag, so he can wait. I'll do you two first!" }, { "gutzag", "I'm standing here with a flag, and nobody's hitting me. It isn't right." } } },
    { on = K.fell("redwheel"), say = { "Redwheel", "All right! That was fast! I like fast! You can be in charge!" } },
    { on = K.fell("kernel"), say = { "Da Kernel", "I'm not beaten. I'm withdrawing to a position on the floor." } },
    { on = K.fell("uzgob"), say = { "Boss Uzgob", "Skarfang's going to hear about this. He's a friend of mine. He's bigger than you." } },
    { on = function(m) return m.task("bosses").got == 2 end, say = { "gutzag", "One left! Everybody watch! I'm only going to do this once!" } },
  },
  setup = function(m)
    -- Whoever has the flag is left in peace at first, and the others start with each other.
    local flag = not S.facts().flags.second_biggest
    if not flag then
      local people = { redwheel = { 0.42, 0.26 }, kernel = { 0.42, 0.74 } }
      for id, at in pairs(people) do
        S.enter(m, id)
        for i, one in ipairs(S.ids(id)) do
          local s, x, y = A.by_id(one), S.spot(m, at, 60)
          s.x, s.y = x + cos(i * 2.4) * 40, y + sin(i * 2.4) * 40
          s.targetx, s.targety = s.x, s.y
        end
      end
    else
      S.enter(m, "redwheel")
      S.enter(m, "kernel")
    end
    local who = {}
    for i, id in ipairs(RIVALS) do
      local s = S.who(id)
      s.maxHealth, s.health, who[i] = m.tune.health, m.tune.health, s.id
    end
    m.add("kill", { id = "bosses", who = who, text = { "Beat the three other bosses. They fight each other as well as you, and it doesn't matter who hits them last.", false }, wins = { "You are the last boss standing, so you lead the Waaagh!", "" } })
    local least = max(1, floor(m.brought("allied") * 0.12))
    m.add("survive", { id = "mob", least = least, text = { false, false }, loses = { "", "You haven't got enough of a mob left to be in charge of anything." } })
  end,
  gone = function(m, side) if side == "axis" and m.task("bosses").state == "open" then return false end end,
  tick = function(m)
    -- One who has nobody left to fight but you belongs to the others now, and somebody leads him.
    if m.own.joined then return end
    local others = 0
    for _, s in ipairs(A.all("axis")) do if not s.wh.wild then others = others + 1 end end
    if others > 3 then return end
    m.own.joined = true
    for _, id in ipairs({ "redwheel", "kernel" }) do
      local men = {}
      for _, one in ipairs(S.ids(id)) do
        local s = A.by_id(one)
        if s and A.fit(s) then
          s.wh.wild = nil
          K.sides(s, "axis")
          men[#men + 1] = s
        end
      end
      if men[1] then G.make("axis", "mob", men[1], men) end
    end
  end,
}

return {
  up_da_pile = up_da_pile, bug_huntin = bug_huntin, krump_da_guns = krump_da_guns, da_ring = da_ring, squig_town_rodeo = squig_town_rodeo,
  da_track = da_track, umie_train = umie_train, big_cold_fing = big_cold_fing, tithe_day = tithe_day, da_meetin = da_meetin,
}
end
