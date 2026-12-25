-- The third act of the Orks' story: the split, both sides of it, and the machine.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local cos, sin, max, min, floor = math.cos, math.sin, math.max, math.min, math.floor

return function(K)
local paint = K.paint

-- Best Lads. Two bosses, two halves of the map, and whoever hurts more of them has the better plan. ------------------------------------------
local function score_text(m)
  local own = m.own
  return { ("Redwheel attacks in the north and has got %d of them. Da Kernel attacks in the south and has got %d. What you do in either half counts for the boss there, and whoever has more in the end gets his plan."):format(own.redwheel, own.da_kernel), false }
end
local best_lads = {
  told = {
    brief = { "fingers", "Redwheel wants to go in at the front. Da Kernel wants to go in at the back. Each of them says that the other one's plan is stupid. So they're going to have a competition, and the Guard are the thing that they're having it with." },
    win = { "fingers", "We've got a plan now. The other one says that it was a fair fight, and that he only lost because of the wind. He's bringing everybody anyway. I've got two hats now, one for each plan, and I've had to give one back." },
    loss = { "fingers", "The Guard still have the rock. Redwheel says that it was Da Kernel's fault, and Da Kernel has a drawing that shows it was Redwheel's. One of them has gone home and taken two of our mobs with him. He slammed a tent." },
  },
  strength = { 1, 1 },
  change = {
    middle_allied = { text = "Hold the middle of the rock for longer than the Guard. The time you have had it adds up." },
    middle_axis = { text = { false, "The Guard hold the rock, and the time they have had it adds up too." } },
  },
  people = {
    redwheel = { unit = "nob", name = "Redwheel", at = { 0.08, 0.2 }, with = { { "slugga_boy", 10 } }, group = "Redwheel", ally = true, scale = true, goes = { 0.52, 0.24 } },
    kernel = { unit = "nob", name = "Da Kernel", at = { 0.08, 0.8 }, with = { { "shoota_boy", 10 } }, group = "Da Kernel", ally = true, scale = true, goes = { 0.52, 0.76 } },
  },
  moments = {
    { on = "start", say = {
      { "Redwheel", "Straight up the left! Fast! If you're thinking, you're doing it wrong!" },
      { "Da Kernel", "We'll go round by the right, quietly. I've drawn an arrow." },
      { "gutzag", "I'll help whoever I like, and the best one gets to be right." },
    } },
    { on = function(m) return m.own.redwheel + m.own.da_kernel >= 12 end, say = { "fingers", "I'm keeping count. It would be easier if they fell over one at a time." } },
    { on = K.fell("redwheel"), say = { "Redwheel", "I'm only having a lie down! Keep counting!" } },
    { on = K.fell("kernel"), say = { "Da Kernel", "This is part of the plan. It's a small part." } },
    { on = { "left", "middle_allied", 60 }, say = { "fingers", "One more minute, and then somebody has won. One of us, I mean, as well as all of us." } },
  },
  setup = function(m)
    local own = m.own
    own.redwheel, own.da_kernel, own.y = 0, 0, {}
    m.add("work", { id = "score", spots = {}, need = false, seconds = 1, text = score_text(m) })
    m.count("choice", "redwheel")
  end,
  tick = function(m)
    local own, there = m.own, {}
    for _, s in ipairs(A.all("axis")) do own.y[s.id], there[s.id] = s.y, true end
    for id, y in pairs(own.y) do
      if not there[id] then
        local s = A.by_id(id)
        if s and not A.fit(s) or not s then
          local who = y < QM.Camera.height() / 2 and "redwheel" or "da_kernel"
          own[who] = own[who] + 1
        end
        own.y[id] = nil
      end
    end
    m.task("score").text = score_text(m)
    m.count("choice", own.da_kernel > own.redwheel and "da_kernel" or "redwheel")
  end,
}

-- The front way. --------------------------------------------------------------------------------------------------------------------------------

-- Red Road. The convoy doesn't know that it is in a race. ----------------------------------------------------------------------------------------
local STRETCHES = 3
local red_road = {
  told = {
    brief = { "fingers", "Red things go faster. Everybody knows that. The best red paint on Calder's Thirst is in a convoy, and it's going to a hospital, to paint a sign on the roof. We're going to be at the end of the road before them. They don't know that it's a race." },
    win = { "fingers", "Everything is red. The Trukks are red, the wheels are red, and there's a Grot who stood too close. It all goes faster now, and I'm not saying it only looks like that, because the boss is standing behind me." },
    loss = { "fingers", "They got through with the paint, and then they told everybody about us. The Guard will be waiting for a bit. There's a hospital with a very red roof, and it hasn't gone anywhere." },
  },
  tune = { racers = 3, tough = 9, quicker = 1.12 },
  change = {
    race_allied = { need = 1, leaves = false, wins = false, name = "The road goes on", loses = { "", "You have nothing left that drives." },
      text = "Get one of your vehicles to the end of the road before the convoy does. The road is three stretches long. Drums of red paint have fallen off along it, and whoever drives through one goes faster." },
    race_axis = { need = 1, leaves = false, wins = false, text = { false, false }, loses = { "The convoy has nothing left that drives, so the paint is yours.", "" } },
  },
  moments = {
    { on = "start", say = {
      { "Redwheel", "Don't tell them it's a race! They'd only try!" },
      { "A convoy driver", "Control, there are some Orks driving next to us. They're waving.", "over the vox" },
    } },
    { on = function(m) return m.own.painted end, say = { "Redwheel", "RED! Did you feel that? That was the red!" } },
    { on = function(m) return (m.own.laps or 0) >= 1 end, say = { "A convoy driver", "Control, they're still here, and they're shouting numbers at us. I think that we're losing something.", "over the vox" } },
    { on = function(m) return (m.own.laps or 0) >= 2 end, say = { "Redwheel", "Last bit! Everything you've got! Push that one with your feet!" } },
  },
  setup = function(m) m.own.drums = { { 0.3, 0.38 }, { 0.5, 0.62 }, { 0.72, 0.4 } } end,
  done = function(m, t) if t.id:find("^race_") then m.own.round = t.side end end,
  tick = function(m)
    local own, high = m.own, QM.Camera.height()
    for _, d in ipairs(own.drums) do
      local x, y = m.along("allied", d[1]), high * d[2]
      for _, v in ipairs(m.people(m.task("race_allied"))) do
        if not d.gone and (v.x - x) ^ 2 + (v.y - y) ^ 2 < 130 ^ 2 then
          d.gone, own.painted, v.speed = true, true, v.speed * m.tune.quicker
          m.say("Red paint. " .. v.name .. " goes faster")
        end
      end
    end
    if not own.round then return end
    local side = own.round
    own.round, own.laps = nil, (own.laps or 0) + 1
    if own.laps == STRETCHES then
      return m.over(side, { "You were at the end of the road first, and the paint is yours.", "The convoy was at the end of the road first." })
    end
    for _, d in ipairs(own.drums) do d.gone, d[2] = nil, 1 - d[2] end
    m.say(side == "allied" and "You are in front" or "The convoy is in front")
    local text = own.laps == STRETCHES - 1 and "This is the last stretch. Get one of your vehicles to the end of it before the convoy." or "Two stretches are left."
    K.road_goes_on(m, {
      allied = { text = { text, false }, loses = { "", "You have nothing left that drives." } },
      axis = { text = { false, false }, loses = { "The convoy has nothing left that drives, so the paint is yours.", "" } },
    })
  end,
  draw = function(m)
    for _, d in ipairs(m.own.drums) do
      local x, y = m.along("allied", d[1]), QM.Camera.height() * d[2]
      paint(0.62, 0.06, 0.05, 0.9)
      g.ellipse("fill", x, y, d.gone and 74 or 48, d.gone and 40 or 27)
      g.ellipse("fill", x + 42, y + 20, 26, 14)
      if not d.gone then
        for i = -1, 1 do
          paint(0.1, 0.03, 0.03)
          g.circle("fill", x + i * 26, y - 8, 14)
          paint(0.8, 0.13, 0.1)
          g.circle("fill", x + i * 26, y - 8, 11)
        end
      end
    end
  end,
}

-- Crawler Krumpin'. The city shakes them off when it can. --------------------------------------------------------------------------------------------
local EDGE = 330                                      -- how near to the side of the city somebody can fall off
local crawler_krumpin = {
  told = {
    brief = { "fingers", "Redwheel wants something to open the city with. The heaviest thing on tracks is another city. It has a ram on the front for breaking rocks. We're going to drive next to it, jump over, and ask for the wheel." },
    win = { "fingers", "We drove a city. We drove it round in a circle, and over something, and then we took the ram off. The people who live there were quite good about it, apart from the shouting. The Long Stair has walls, and they won't like this." },
    loss = { "fingers", "We fell off. It's a long way down from a city, and it doesn't stop to let you get back on. Redwheel thinks less of us. He says that he's never fallen off anything, and he had to shout it, because he was on the ground too." },
  },
  tune = { minutes = 15, turns = 70, warns = 6, hurts = 26 },
  deal = {
    allied = { { 0.5 }, { 0.3, at = 0.6, from = { "north", 0, 0.12 } }, { 0.2, at = 1.2, from = { "south", 0, 0.12 } } },
    axis = { { 0.35, from = "first" }, { 0.3, from = "second" }, { 0.35, from = "third" } },
  },
  change = {
    decks = { text = "Fight your way over the tracks and the engine deck to the wheel. When the city turns sharply, get away from its sides.", wins = { "You have the wheel, and the city goes where you want.", "" } },
    time = { text = { false, "The crew are locking the wheelhouse." }, wins = { "", "They have locked the wheel and shaken you off." } },
  },
  moments = {
    { on = "start", say = {
      { "Redwheel", "Closer! Closer! Now JUMP!" },
      { "fingers", "Some of them jumped before he said closer." },
    } },
    { on = { "zone", "first", "allied" }, say = { "The driver of the city", "They're on the tracks! Everybody hold on to something, I'm going to turn!", "over the vox" } },
    { on = { "zone", "second", "allied" }, say = { "skabnik", "Look at that engine! I could live in that engine! I'm going to live in it for a minute!" } },
    { on = { "left", "time", 80 }, say = { "Redwheel", "They're shutting the door up front! Get your foot in it! Get his foot in it!" } },
  },
  setup = function(m)
    for id, name in pairs({ first = "The tracks", second = "The engine deck", third = "The wheel" }) do m.zone(id).name = name end
    m.own.turn = W.now() + m.tune.turns
  end,
  tick = function(m)
    local own, high = m.own, QM.Camera.height()
    if not own.warned and W.now() >= own.turn - m.tune.warns then
      own.warned = W.rng("story")(2) == 1 and "north" or "south"
      m.say("The city is turning. Get away from its " .. own.warned .. " side")
    elseif own.warned and W.now() >= own.turn then
      local way = own.warned == "north" and -1 or 1
      for _, side in ipairs({ "allied", "axis" }) do
        for _, s in ipairs({ unpack(A.all(side)) }) do
          if way < 0 and s.y < EDGE or way > 0 and s.y > high - EDGE then
            s.pinned = max(s.pinned or 0, 3)
            A.hurt(s, m.tune.hurts, { kind = "fall", paced = true })
          end
        end
      end
      screenShake, screenShakeTimer = 3, 1
      own.turn, own.warned = W.now() + m.tune.turns, nil
    end
  end,
  draw = function(m)
    local high, w, now = QM.Camera.height(), player.endLine + 600, W.now()
    -- Sand goes by on both sides of the city, and a side that is about to be dangerous is marked.
    for k = 0, 1 do
      local y = k == 0 and 0 or high - 46
      paint(0.62, 0.47, 0.3)
      g.rectangle("fill", -300, y, w + 300, 46)
      paint(0.5, 0.37, 0.23)
      for i = 0, floor(w / 140) do g.rectangle("fill", w - (i * 140 + now * 260) % w, y + 10 + i % 3 * 9, 80, 5) end
    end
    if m.own.warned then
      paint(1, 0.35, 0.1, 0.16 + 0.1 * sin(now * 9))
      g.rectangle("fill", -300, m.own.warned == "north" and 0 or high - EDGE, w + 300, EDGE)
    end
  end,
}

-- Jump Da Dyke. Most of them land. ---------------------------------------------------------------------------------------------------------------------
local RAMP = { 0.3, 0.5 }
local DEPOT = { "depot1", "depot2", "depot3" }
local jump_da_dyke = {
  told = {
    brief = { "fingers", "The Guard get their bullets from a depot behind a lot of water. They've blown up the bridges, so nobody can drive there. Skabnik has built a ramp. He says that it's the same as a bridge, only that it stops earlier." },
    win = { "fingers", "The depot went up for the whole evening. The Guard at the docks have got half as many bullets now, so they'll have to aim. Four of our Trukks are still in the water, and somebody has caught a fish in one." },
    loss = { "fingers", "I've counted the vehicles. They're all there, but they're under the water. Skabnik says that the ramp was right and the water was in the wrong place. We'll be walking for a while." },
  },
  own = true, strength = { 1.1, 0.8 },
  tune = { near = 120, dry = 0.7, lands = 0.63 },
  deal = { axis = { { 0.3, from = "second" }, { 0.35, from = "third" }, { 0.15, from = { "north", 0.62, 0.72 } }, { 0.2, call = "landed" } } },
  people = {
    jumper1 = { unit = "trukk", at = { 0.06, 0.4 }, group = "First jumper" }, jumper2 = { unit = "trukk", at = { 0.06, 0.5 }, group = "Second jumper" },
    jumper3 = { unit = "trukk", at = { 0.06, 0.6 }, group = "Third jumper" }, jumper4 = { unit = "warbiker", at = { 0.09, 0.5 }, group = "Fourth jumper" },
  },
  things = {
    { id = "depot1", name = "Ammunition", side = "axis", at = { 0.72, 0.28 }, room = 110, r = 130, health = 260, image = "supplyDepot", destroyed = "supplyDepotDestroyed", cover = { shape = "box", value = 50, width = 170, length = 170 } },
    { id = "depot2", name = "Ammunition", side = "axis", at = { 0.8, 0.52 }, room = 110, r = 130, health = 260, image = "supplyDepot", destroyed = "supplyDepotDestroyed", cover = { shape = "box", value = 50, width = 170, length = 170 } },
    { id = "depot3", name = "Ammunition", side = "axis", at = { 0.72, 0.76 }, room = 110, r = 130, health = 260, image = "supplyDepot", destroyed = "supplyDepotDestroyed", cover = { shape = "box", value = 50, width = 170, length = 170 } },
  },
  tasks = {
    { "destroy", id = "depots", things = DEPOT, text = "Blow up the three stacks of ammunition behind the water. Blasts are quickest, but anybody who stands at one undisturbed can do it.", wins = "The depot is gone, and it can be seen from the next farm." },
    { "work", id = "ramp", spots = { { 0.3, 0.5, name = "Skabnik's ramp" } }, need = false, seconds = 1e9, r = 120, open = true,
      text = "Drive onto the ramp with whoever should come along, and you land next to the depot. Most of the time. Whoever goes on foot can wade across." },
    { "survive", id = "time", side = "axis", minutes = 14, least = 0, text = { false, "More of the Guard are on their way round the water." }, wins = { "", "The Guard are here in numbers, and most of your vehicles are in the water." } },
  },
  moments = {
    { on = "start", say = {
      { "skabnik", "It's a ramp! You go up it, and then you're somewhere else! I've tried it with a Grot!" },
      { "fingers", "He was somewhere else, that's true." },
    } },
    { on = function(m) return m.own.landed end, call = { "axis", "landed", { "south", 0.86, 0.97 } }, say = { "A guard at the depot", "They came over the water. They came OVER the water!" } },
    { on = function(m) return m.own.wet end, say = { "skabnik", "That one was too heavy! Or too light! Everybody else, be different!" } },
  },
  setup = function(m) m.own.air = {} end,
  tick = function(m)
    local own, tune, p = m.own, m.tune, m.task("ramp").spots[1]
    for _, v in ipairs({ unpack(m.cars("allied")) }) do
      if not own.air[tostring(v.id)] and (v.x - p.x) ^ 2 + (v.y - p.y) ^ 2 < tune.near ^ 2 then
        local rng = W.rng("story")
        own.jumps = (own.jumps or 0) + 1
        local dry = own.jumps == 1 or rng() < tune.dry             -- somebody has to land, or nobody would try again
        local x, y = m.along("allied", dry and tune.lands + rng() * 0.05 or 0.5), QM.Camera.height() * (0.3 + 0.4 * rng())
        if dry then x, y = m.free(x, y, 70) end
        W.cards.kit.hear("howitzerFireFar", v.x, v.y)
        v.x, v.y, v.targetx, v.targety, v.wh.post = x, y, x, y, { x = x, y = y }
        local group = G.of(v)
        if group then group.order = nil end
        own.air[tostring(v.id)] = W.now()
        A.near(x, y, 90, function(s) A.hurt(s, 60, { kind = "melee", pen = 2, paced = true }) end, "axis")
        screenShake, screenShakeTimer = 2, 0.5
        if dry then
          own.landed = true
          m.say(v.name .. " has landed")
        else
          own.wet = true
          own.splash = { x = x, y = y, at = W.now() }
          m.say(v.name .. " is in the water")
          W.vehicles.out(v, nil, function() return 15 end)
          W.vehicles.leave(v)
        end
      end
    end
  end,
  draw = function(m)
    local p, s = m.task("ramp").spots[1], m.own.splash
    paint(0.08, 0.06, 0.04)
    g.polygon("fill", p.x - 110, p.y - 52, p.x + 100, p.y - 72, p.x + 100, p.y + 72, p.x - 110, p.y + 52)
    for i = 0, 6 do
      paint(0.34 + i * 0.05, 0.27 + i * 0.04, 0.18 + i * 0.03)
      g.rectangle("fill", p.x - 104 + i * 29, p.y - 48 - i * 3, 25, 96 + i * 6)
    end
    paint(0.75, 0.16, 0.1)
    for i = 0, 2 do g.polygon("fill", p.x - 70 + i * 50, p.y - 26, p.x - 40 + i * 50, p.y, p.x - 70 + i * 50, p.y + 26, p.x - 58 + i * 50, p.y) end
    if s then
      local t = (W.now() - s.at) % 4 / 4
      paint(0.75, 0.88, 0.95, 0.7 * (1 - t))
      g.setLineWidth(4)
      g.ellipse("line", s.x, s.y, 40 + t * 90, 25 + t * 60)
      g.setLineWidth(1)
      paint(0.3, 0.1, 0.07)
      g.polygon("fill", s.x - 34, s.y + 10, s.x + 10, s.y - 22, s.x + 34, s.y - 8, s.x - 6, s.y + 22)
    end
  end,
}

-- Burnin' Rubba. Whoever stands still burns. ----------------------------------------------------------------------------------------------------------------
local burnin_rubba = {
  told = {
    brief = { "fingers", "The Guard have a lot of tanks, and they're filling them up in a field that's soaked in fuel. It's also on fire. Redwheel says that it's the best place for a tank fight that he's ever seen, as long as nobody stops." },
    win = { "fingers", "They haven't got any tanks now. Skabnik watched it all burn, and then he went very quiet, and then he drew something. Everything we've got has a flamethrower on it now. I cook next to a different fire these days." },
    loss = { "fingers", "The tanks got away. Somebody saw three of them go up in a lift, so I know where they'll be. They'll be behind the door. I've told the boss, and he said good." },
  },
  tune = { still = 13, warns = 7, moved = 70, spreads = 16, starts = 7, most = 34 },
  change = {
    armour_allied = { text = "Destroy all of the Guard's tanks. The whole field is soaked in fuel, and any vehicle that stands still for too long catches fire, yours too.", wins = { "The Guard's last tank is burning.", "" } },
    armour_axis = { text = { false, "Don't lose your last heavy vehicle." }, wins = { "", "You have nothing heavy left, and the tanks are getting away." } },
  },
  moments = {
    { on = "start", say = {
      { "Redwheel", "Don't stop! Whatever you do, don't stop! It's like a dance, only that it's on fire!" },
      { "fingers", "It's soaking into my feet." },
    } },
    { on = function(m) return m.own.burnt == "axis" end, say = { "A tank commander", "We're burning! Move, move, somebody move this thing!", "over the vox" } },
    { on = function(m) return m.own.burnt == "allied" end, say = { "Redwheel", "I SAID DON'T STOP!" } },
  },
  setup = function(m)
    local own, rng = m.own, W.rng("story")
    own.fires, own.was, own.next = {}, {}, W.now() + m.tune.spreads
    for i = 1, m.tune.starts do
      local x, y = m.along("allied", 0.2 + 0.09 * i), 160 + rng(floor(QM.Camera.height() - 320))
      own.fires[i] = { x = x, y = y }
      QM.Fire.start(x, y, { size = 8, time = "lasting" })
    end
  end,
  tick = function(m)
    local own, tune, now = m.own, m.tune, W.now()
    if now >= own.next and #own.fires < tune.most then
      own.next = now + tune.spreads
      local rng = W.rng("story")
      local from, a = own.fires[rng(#own.fires)], rng() * 6.28
      local x, y = max(300, min(player.endLine - 300, from.x + cos(a) * 170)), max(60, min(QM.Camera.height() - 60, from.y + sin(a) * 170))
      own.fires[#own.fires + 1] = { x = x, y = y }
      QM.Fire.start(x, y, { size = 8, time = "lasting" })
    end
    for _, side in ipairs({ "allied", "axis" }) do
      for _, v in ipairs(m.cars(side)) do
        local key = tostring(v.id)
        local w = own.was[key]
        if not w or (v.x - w.x) ^ 2 + (v.y - w.y) ^ 2 > tune.moved ^ 2 then own.was[key] = { x = v.x, y = v.y, at = now }
        elseif now - w.at > tune.still and now > 25 then
          own.was[key], own.burnt = { x = v.x, y = v.y, at = now }, side
          QM.Fire.start(v.x + 20, v.y + 30, { size = 6, time = 25 })
          W.vehicles.hurt(v, v.maxHealth * 0.22, { kind = "fire", paced = true })
          floatyText(v, "It's on fire!")
        elseif now - w.at > tune.warns and not w.told and side == "allied" then
          w.told = true
          floatyText(v, "It's getting hot!")
        end
      end
    end
  end,
}

-- No Brakes. They come off the line whether anybody is ready or not. --------------------------------------------------------------------------------------------------
local LINES = { { 0.74, 0.28 }, { 0.8, 0.72 } }
local no_brakes = {
  told = {
    brief = { "fingers", "There's a factory that builds tanks all by itself. Nobody has told it to stop, and nobody has told it who they're for. The Guard want to blow it up. We want to be sitting in them. Redwheel says that they come without brakes, and he means it as a good thing." },
    win = { "fingers", "We've got six tanks. They don't stop, so we've got them driving round the camp until we need them. If you want to get on, you have to run. If you want to get off, you have to want it very much." },
    loss = { "fingers", "The Guard got the tanks, and then they sent them after us. I've never been chased by something that I'd picked out for myself. The boss says that it was a good factory. It was." },
  },
  own = true, strength = { 1, 0.8 },
  tune = { every = 42, need = 4, built = 8, tough = 1.6, quick = 1.7 },
  deal = { axis = { { 0.3, from = "second" }, { 0.3, from = "third" }, { 0.2, at = 3, from = { "north", 0.55, 0.65 } }, { 0.2, at = 6, from = { "south", 0.55, 0.65 } } } },
  tasks = {
    { "work", id = "climb", need = false, seconds = 4, r = 110, spots = {}, text = "A new tank rolls off one of the two lines every so often. Get somebody to it, and your Boyz climb in." },
    { "survive", id = "time", side = "axis", minutes = 11, least = 0, text = { false, "The Guard are going to blow the factory up." }, wins = { "", "The factory is gone, and the Guard have the rest of the tanks." } },
  },
  moments = {
    { on = "start", say = {
      { "Redwheel", "Listen to that! It never stops! It's building tanks, and nobody is even asking!" },
      { "An engineer", "The charges are set, sir. We only need to get everybody out. Sir, there are Orks.", "over the vox" },
    } },
    { on = function(m) return m.own.driven end, say = { "gutzag", "How do you stop it?" } },
    { id = "stop", on = function(m) return (m.own.driven or 0) >= 1 and W.now() > (m.own.first or 0) + 4 end, say = { "Redwheel", "You don't! That's the beauty of it! Point it at the gate!" } },
    { on = { "got", "out", 2 }, say = { "fingers", "That one went through the gate, and it's taken the gate with it. It was in the way of the next one anyway." } },
    { on = { "left", "time", 75 }, say = { "skabnik", "I can hear a clock in my teeth. It's a big clock, and it's nearly finished." } },
  },
  setup = function(m)
    m.own.next, m.own.nr, m.own.at = W.now() + 25, 0, {}
    for i, at in ipairs(LINES) do
      local x, y = S.spot(m, at, 90)
      m.own.at[i] = { x = x, y = y }
    end
    m.add("work", { id = "out", spots = {}, seconds = 1, need = m.tune.need, text = { "Four tanks have to get off your own edge of the map. They have no brakes, so they drive there by themselves once somebody is in them. Keep the road clear.", false },
      wins = { "You have the tanks, and nobody can stop them.", "" } })
    m.own.driving = {}
  end,
  worked = function(m, t, i)
    if t.id ~= "climb" then return end
    local own, p = m.own, t.spots[i]
    local v = m.park("allied", "looted_wagon", p.x, p.y)
    v.maxHealth = v.maxHealth * m.tune.tough
    v.health, v.speed, v.name = v.maxHealth, v.speed * m.tune.quick, "A tank without brakes"
    G.of(v).name, G.of(v).third = "No brakes", true
    own.driven, own.first = (own.driven or 0) + 1, own.first or W.now()
    own.driving[#own.driving + 1] = v.id
    p.gone = true
  end,
  tick = function(m)
    local own = m.own
    if own.nr < m.tune.built and W.now() >= own.next then
      own.nr, own.next = own.nr + 1, W.now() + m.tune.every
      local p = own.at[own.nr % 2 + 1]
      table.insert(m.task("climb").spots, { x = p.x - own.nr % 3 * 20, y = p.y + 130, name = "A new tank" })
      m.say("A tank rolls off the line")
    end
    for i = #own.driving, 1, -1 do
      local v = K.car(own.driving[i])
      if not v then
        table.remove(own.driving, i)
        if own.nr >= m.tune.built and m.task("out").got + #own.driving < m.tune.need then
          local left = 0
          for _, p in ipairs(m.task("climb").spots) do if not p.done then left = left + 1 end end
          if m.task("out").got + #own.driving + left < m.tune.need then return m.over("axis", { "", "Too few of the tanks are left." }) end
        end
      elseif v.x < 120 then
        table.remove(own.driving, i)
        W.battle.drive_off(v)
        m.task("out").got = m.task("out").got + 1
        m.count("tanks", m.task("out").got)
      else K.drives(v, 40, m.place("allied", "road").y + (i % 3 - 1) * 90) end
    end
  end,
  draw = function(m)
    for _, p in ipairs(m.own.at) do
      paint(0.08, 0.08, 0.08)
      g.rectangle("fill", p.x - 80, p.y - 120, 160, 290)
      paint(0.22, 0.21, 0.19)
      for i = 0, 8 do g.rectangle("fill", p.x - 74, p.y - 116 + (i * 32 + W.now() * 22) % 280, 148, 24) end
      paint(0.75, 0.55, 0.12)
      g.rectangle("fill", p.x - 94, p.y - 128, 12, 306)
      g.rectangle("fill", p.x + 82, p.y - 128, 12, 306)
    end
    for _, p in ipairs(m.task("climb").spots) do
      if not p.gone then
        paint(0.08, 0.08, 0.07)
        g.rectangle("fill", p.x - 58, p.y - 38, 116, 76)
        paint(0.42, 0.42, 0.36)
        g.rectangle("fill", p.x - 53, p.y - 24, 106, 48)
        paint(0.28, 0.28, 0.25)
        g.rectangle("fill", p.x - 53, p.y - 36, 106, 11)
        g.rectangle("fill", p.x - 53, p.y + 25, 106, 11)
        paint(0.5, 0.5, 0.43)
        g.circle("fill", p.x + 4, p.y, 19)
        paint(0.2, 0.2, 0.18)
        g.rectangle("fill", p.x - 74, p.y - 4, 66, 8)
      end
    end
  end,
}

-- The back way. ------------------------------------------------------------------------------------------------------------------------------------

-- Everybody wears something that isn't his. `people`: whoever does, and the hats that are drawn on them.
local function draw_hats(m)
  if m.task("unseen").state ~= "open" then return end
  for _, s in ipairs(A.all("allied")) do
    paint(0.05, 0.07, 0.04)
    g.ellipse("fill", s.x, s.y - 3, 11, 9)
    paint(0.38, 0.42, 0.26)
    g.ellipse("fill", s.x, s.y - 4, 9, 7.5)
    paint(0.8, 0.75, 0.5)
    g.circle("fill", s.x, s.y - 7, 1.8)
  end
end

-- Hats. It works until somebody has a good look. --------------------------------------------------------------------------------------------------------
local WORDS = { "Today's word. It's a long one. It begins with a cough.", "That's the end of it. It's something about an emperor. It's always something about an emperor.", "That's the middle bit! So we've got all of it. Does anybody know which order it goes in?" }
local hats = {
  told = {
    brief = { "fingers", "Nobody gets near the docks without the password, and it's a new one every day. The patrols on Kettle Trail always have it. So everybody gets a hat, and we walk down their road until one of them says it. Da Kernel has told the Boyz to look human. I've seen it, and I wish I hadn't." },
    win = { "fingers", "We know how they choose their passwords. It's the same three words in a different order, so we can work out tomorrow's. Everybody has kept his hat. One of the Boyz got saluted, and he hasn't stopped talking about it." },
    loss = { "fingers", "They looked under the hats. I don't know what they thought that they'd find there. They're looking under all the hats now, and the ones at the docks have been told as well. Mine doesn't even fit me any more." },
  },
  own = true, strength = { 0.6, 0.85 },
  tune = { near = 210, notices = 3.2, need = 0.4 },
  deal = { axis = { { 0.3, from = { "road", 0.28, 0.36 } }, { 0.3, from = { "road", 0.5, 0.58 } }, { 0.2, from = { "road", 0.72, 0.8 } }, { 0.2, call = "alarm" } } },
  tasks = {
    { "sneak", id = "unseen", sees = 0, text = "Everybody has a hat on, so nobody looks twice. Stay a good way off from the patrols, because they do look twice from close by, and don't shoot." },
    { "work", id = "listen", seconds = 9, r = 330, open = true, spots = { { 0.32, 0.72, name = "A patrol, talking" }, { 0.54, 0.26, name = "A patrol, talking" }, { 0.76, 0.72, name = "A patrol, talking" } },
      text = "Listen to three patrols. Each of them says a part of the password. From the edge of each circle is near enough." },
    { "survive", id = "time", side = "axis", minutes = 14, least = 0, text = { false, "They choose a new password when it gets light." }, wins = { "", "It is a new day, and there's a new password." } },
  },
  moments = {
    { on = "start", say = {
      { "Da Kernel", "Walk like a human. Slower. Humans aren't happy." },
      { "gutzag", "My hat's too small." },
      { "Da Kernel", "Then think of it as a hat for a part of your head." },
    } },
    { on = function(m) return m.task("unseen").got > 0.45 and m.task("unseen").state == "open" end, say = { "A guard", "You there. You're a big lad. What are they feeding you?" } },
    { on = { "failed", "unseen" }, call = { "axis", "alarm" }, say = {
      { "A guard", "That isn't a man! None of those are men! ORKS!" },
      { "gutzag", "FINALLY! Keep your hats on, they're good hats!" },
    } },
  },
  worked = function(m, t, i) if t.id == "listen" then S.say("A guard", ({ "Password? Saint.", "Password? Emperor.", "Password? Candle. Who thinks of these?" })[i]) S.say("fingers", WORDS[t.got]) end end,
  done = function(m, t)
    if t.id ~= "listen" then return end
    m.add("reach", { id = "home", place = "far", leaves = true, need = math.ceil(m.brought("allied") * m.tune.need), text = { "You have the whole password. Get two in five of your people off the far edge of the map, past the last patrol.", false },
      wins = { "You know their password, and how they choose the next one.", "" }, loses = { "", "Nobody is left who remembers the password." } })
  end,
  failed = function(m, t)
    if t.id == "unseen" then
      K.pass(false)
      m.say("They've looked under the hats")
    end
  end,
  tick = function(m, dt)
    local t = m.task("unseen")
    if t.state ~= "open" then return end
    K.pass(true)
    K.hush()
    m.patrol("axis")
    local close = false
    for _, s in ipairs(A.all("allied")) do
      A.near(s.x, s.y, m.tune.near, function() close = true return true end, "axis")
      if close then break end
    end
    -- The sneaking itself lets it fade again, a little at a time.
    if close then t.got = t.got + dt / m.tune.notices end
  end,
  draw = draw_hats,
}

-- Da Kernel's Big Map. Five rooms, and he draws in each. ---------------------------------------------------------------------------------------------------
local ROOMS = {
  "Post one. Two men and a kettle. I'm drawing the kettle.",
  "Post two is asleep. You can hear him sleeping. I'll put him down as asleep.",
  "Hm. Which way is up on this? It'll be the way that I'm holding it.",
  "This one says that he's seen something in the walls. Nobody answers him. I'll draw a wall.",
  "That's all of them. That's a very fine map. It has a border.",
}
local da_kernels_big_map = {
  told = {
    brief = { "fingers", "The humans had a station here that listens to everything, and it has got the docks on tape. Every guard says where he is and that nothing is happening. Da Kernel wants to hear all of it and draw a map. He's brought his own pencil. The bugs have moved in, so we have to be quiet." },
    win = { "fingers", "It's a good map. It has all the guard posts on it, and a sea monster. I asked him about the sea monster, and he said that a map needs one. The boss has hung it on the wall." },
    loss = { "fingers", "He finished it while he was running, and he had it upside down. He won't hear anything about it. So we've got a map of the docks, and it's completely right if you stand on your head." },
  },
  own = true, strength = { 0.6, 0.85 },

  deal = { axis = { { 0.25, from = "second" }, { 0.2, from = "third" }, { 0.25, from = "first" }, { 0.3, call = "alarm" } } },
  people = { kernel = { unit = "nob", name = "Da Kernel", at = { 0.06, 0.5 }, with = { { "kommando", 4 } }, group = "Da Kernel" } },
  tasks = {
    { "sneak", id = "unseen", tracks = true, text = "The bugs in here don't know about you yet. Stay out of their sight, and don't shoot." },
    { "work", id = "rooms", who = "kernel", seconds = 9, r = 110, spots = { { 0.26, 0.24, name = "Recordings" }, { 0.4, 0.78, name = "Recordings" }, { 0.56, 0.22, name = "Recordings" }, { 0.7, 0.76, name = "Recordings" }, { 0.84, 0.36, name = "Recordings" } },
      text = "Take Da Kernel or one of his Kommandos to five rooms, and give him time to listen and draw. No bug may be near." },
    { "survive", id = "drawer", who = "kernel", least = 1, loses = { "", "Nobody is left who can draw." }, text = "Keep at least one of them alive. Nobody else can draw." },
    { "survive", id = "time", side = "axis", minutes = 15, least = 0, text = { false, "The batteries are running out." }, wins = { "", "The recordings have stopped, and he has drawn the rest from memory." } },
  },
  moments = {
    { on = "start", say = {
      { "Da Kernel", "Not a sound. I'm going to listen to some humans being bored, and I don't want to miss any of it." },
      { "fingers", "There's nobody here. All the chairs are pushed back, as if they'd stood up together." },
    } },
    { on = { "got", "rooms", 4 }, say = { "A recording", "Post nine. All quiet. Post nine. All quiet. Post nine. There's somebody at the hatch, and she says she's from the Good Measure." } },
    { on = { "failed", "unseen" }, call = { "axis", "alarm", { "north", 0.75, 0.95 } }, say = { "Da Kernel", "They've noticed. Everybody stand round me. I haven't done the legend yet." } },
  },
  worked = function(m, t) if t.id == "rooms" then S.say("Da Kernel", ROOMS[t.got]) end end,
  done = function(m, t)
    if t.id ~= "rooms" then return end
    m.add("reach", { id = "home", who = S.ids("kernel"), need = 1, place = "edge", leaves = true, name = "Your edge of the map", text = { "The map is finished. Get Da Kernel or one of his Kommandos off your own edge of the map with it.", false },
      wins = { "You have a map of every guard post at the docks.", "" }, loses = { "", "The map hasn't come back." } })
  end,
  tick = function(m)
    if not m.unaware("axis") then return end
    m.patrol("axis")
    K.hush()
  end,
  draw = function(m)
    for i, p in ipairs(m.task("rooms").spots) do
      paint(0.07, 0.08, 0.09)
      g.rectangle("fill", p.x - 46, p.y - 62, 92, 40)
      paint(0.3, 0.34, 0.36)
      g.rectangle("fill", p.x - 42, p.y - 58, 84, 32)
      local a = p.done and 0 or W.now() * 2
      for k = -1, 1, 2 do
        paint(0.08, 0.08, 0.08)
        g.circle("fill", p.x + k * 20, p.y - 44, 11)
        paint(0.7, 0.68, 0.6)
        for j = 0, 2 do g.circle("fill", p.x + k * 20 + cos(a + j * 2.09) * 6, p.y - 44 + sin(a + j * 2.09) * 6, 2.4) end
      end
      paint(p.done and 0.8 or 0.3, p.done and 0.2 or 0.95, 0.3, 0.6 + 0.4 * sin(W.now() * 3 + i))
      g.circle("fill", p.x, p.y - 32, 3)
    end
  end,
}

-- Bad Prisoners. They are inside already, and nobody minds until it starts. --------------------------------------------------------------------------------------
local bad_prisoners = {
  told = {
    brief = { "fingers", "The Guard have got the prison back. They put Orks on ships there, and nobody ever looks inside a ship full of prisoners. So we've let them catch us. The boss held out his hands and said please. The guard who took him is having a lie down." },
    win = { "fingers", "We've got a prison ship. It has its own gate at the docks, and one of our mobs is going to be sitting in it when it all starts. The other Orks in the block have come along. They'd paid for the trip, in a way." },
    loss = { "fingers", "So now we really are in prison. The boss is in the good cell, and he says that it's part of the plan. I'm looking for the keys. It would go quicker if everybody stopped telling me where they aren't." },
  },
  own = true, strength = { 0.9, 0.85 },
  tune = { need = 0.34, cell = 7 },
  deal = {
    allied = { { 0.5, from = { "north", 0.6, 0.72 } }, { 0.5, from = { "south", 0.6, 0.72 } } },
    axis = { { 0.3, from = "third" }, { 0.35, from = "second" }, { 0.15, from = "first" }, { 0.2, call = "riot" } },
  },
  tasks = {
    { "sneak", id = "unseen", sees = 0, text = "They think that you're prisoners, so nobody shoots at you until you begin. Walk where you like first." },
    { "work", id = "box", seconds = 6, r = 90, open = true, spots = { { 0.52, 0.3, room = 60, name = "The control room" } },
      text = "Get somebody to the control room and break the switch for the doors. Then everybody in the block knows that it has started." },
    { "work", id = "cells", need = false, seconds = 8, spots = { { 0.4, 0.78, room = 60, name = "A full cell" }, { 0.66, 0.5, room = 60, name = "A full cell" } }, text = "There are more Orks in two of the cells. They'd like to be asked." },
    { "survive", id = "time", side = "axis", minutes = 13, least = 0, text = { false, "The prison ship leaves." }, wins = { "", "The ship has left without you, and the doors are locked again." } },
  },
  moments = {
    { on = "start", say = {
      { "A guard", "Forty of them, and they came quietly. I don't like it. I've never seen one come quietly." },
      { "gutzag", "I'm being good. Look how good I'm being." },
    } },
    { on = { "worked", "cells", 1 }, say = { "An Ork in a cell", "Are we still pretending? I'm no good at pretending!" } },
    { id = "riot", on = { "failed", "unseen" }, call = { "axis", "riot", { "north", 0.02, 0.12 } }, say = {
      { "gutzag", "RIGHT! THAT'S ENOUGH BEING GOOD!" },
      { "A guard", "Shut the block! Shut everything! Oh, Throne, it's already shut, and we're in here with them!" },
    } },
    { on = { "done", "box" }, say = { "Da Kernel", "The doors are ours. Down to the ship, everybody, and don't forget that you're desperate criminals.", "over the vox" }, run = function(m)
      local t = m.task("unseen")
      if t.state == "open" then m.close(t, "failed") end
      m.add("reach", { id = "ship", place = "landing", name = "The prison ship", leaves = true, need = math.ceil(m.brought("allied") * m.tune.need), text = { "The way to the prison ship is open. Get a third of your people on board before it leaves.", false },
        wins = { "You have the prison ship, and nobody will search it.", "" }, loses = { "", "Too few of you are left to fly the ship." } })
    end },
    { on = { "left", "time", 80 }, say = { "The pilot of the prison ship", "I've got a schedule. I'm leaving on time, whoever is on board.", "over the vox" } },
  },
  worked = function(m, t, i)
    if t.id ~= "cells" then return end
    local ids, group = m.put("allied", { { "slugga_boy", m.tune.cell } }, t.spots[i].x, t.spots[i].y)
    if group then group.name = "From the cells" end
    return ids
  end,
  failed = function(_, t) if t.id == "unseen" then K.pass(false) end end,
  tick = function(m)
    if m.task("unseen").state ~= "open" then return end
    K.pass(true)
    K.hush()
  end,
  draw = function(m)
    local ship = m.task("ship")
    local p = m.place("allied", "landing")
    paint(0.07, 0.07, 0.08)
    g.ellipse("fill", p.x, p.y, 200, 92)
    paint(0.32, 0.34, 0.37)
    g.ellipse("fill", p.x, p.y, 192, 85)
    paint(0.2, 0.21, 0.23)
    for i = 0, 5 do g.rectangle("fill", p.x - 130 + i * 44, p.y - 40, 32, 80) end
    paint(0.75, 0.6, 0.15)
    g.rectangle("fill", p.x - 24, p.y + 62, 48, 26)
    paint(ship and 0.3 or 0.9, ship and 1 or 0.2, 0.25, 0.5 + 0.5 * sin(W.now() * 4))
    g.circle("fill", p.x - 175, p.y, 6)
    for i, c in ipairs(m.task("cells").spots) do
      if not c.done then m.crowd(c.x, c.y - 10 * i, 6) end
      paint(0.55, 0.55, 0.52)
      g.setLineWidth(3)
      for k = 0, 6 do if not c.done or k < 2 or k > 4 then g.line(c.x - 48 + k * 16, c.y + 34, c.x - 48 + k * 16, c.y + 8) end end
      g.setLineWidth(1)
    end
  end,
}

-- Quiet Waaagh. The more they walk, the more they want to shout. -----------------------------------------------------------------------------------------------------
local quiet_waaagh = {
  told = {
    brief = { "fingers", "There's a key that opens every door inside the docks, and some priests keep it in a grave. We have to go in and come out again, and nobody is allowed to shout. I've explained it to the Boyz. They asked if they could shout afterwards, and I said yes, and then they asked how long that was." },
    win = { "fingers", "We've got the key, and nobody knows that it was us. That's the trouble. They did something clever, and they can't tell anybody. One of them told a tree. We've had to bring the tree along." },
    loss = { "fingers", "Somebody shouted. I'm not saying who, but it was all of them. Then the bells rang, and I've never heard so many bells. They've changed the locks, and there's another whole company of Guard in the city now." },
  },
  own = true, strength = { 0.6, 0.8 },
  tune = { itch = 1.15, rests = 1.6, key = 1.35 },
  deal = { axis = { { 0.35, from = "second" }, { 0.25, from = "first" }, { 0.15, from = "third" }, { 0.25, call = "bells" } } },
  items = { { id = "key", name = "The saint's key", at = { 0.72, 0.42 } } },
  tasks = {
    { "sneak", id = "unseen", text = "Stay out of the guards' sight, and don't shoot. Nobody there sees what is behind him." },
    { "work", id = "shout", spots = {}, seconds = 1, need = 100, text = "This is how close the Boyz are to shouting. Every step makes it worse, and it goes down again when they stand still. At a hundred, somebody does." },
    { "carry", id = "key", items = { "key" }, place = "edge", name = "Your edge of the map", text = "Take the key from the saint's tomb and carry it off your own edge of the map.", wins = "You have the key to every door in the docks." },
    { "survive", id = "time", side = "axis", minutes = 14, least = 0, text = { false, "The priests get up early." }, wins = { "", "The bells are ringing, and there are priests everywhere." } },
  },
  moments = {
    { on = "start", say = {
      { "Da Kernel", "Not a word. Nod if you've understood." },
      { "gutzag", "YES!" },
      { "Da Kernel", "That's where we're starting from, then." },
    } },
    { on = function(m) return m.task("shout").got >= 35 end, say = { "A Boy", "I've got a tickle. It's a Waaagh. It's only a small one." } },
    { on = function(m) return m.task("shout").got >= 70 end, say = { "Da Kernel", "Everybody stand still. Breathe through your ears. Think about something quiet, like soup." } },
    { on = { "picked", "key" }, say = { "fingers", "I've got to say something to him. It's his grave. Sorry, mister saint. It's only until we've finished with the doors." } },
    { on = { "failed", "unseen" }, call = { "axis", "bells", { "north", 0.4, 0.6 } }, say = {
      { "A Boy", "WAAAAAAAGH! Sorry!" },
      { "A priest", "The bells! Ring the bells! There are Orks among the graves!" },
    } },
  },
  tick = function(m, dt)
    local own, t, seen = m.own, m.task("shout"), m.task("unseen")
    if seen.state ~= "open" then
      if t.state == "open" then m.close(t, "failed") end
      return
    end
    K.hush()
    m.patrol("axis")
    -- How many of them walk, as a share of all: a small party can go further.
    local n, all = 0, A.all("allied")
    own.was = own.was or {}
    for _, s in ipairs(all) do
      local w = own.was[tostring(s.id)]
      if w and (w.x - s.x) ^ 2 + (w.y - s.y) ^ 2 > 100 then n = n + 1 end
      own.was[tostring(s.id)] = { x = s.x, y = s.y }
    end
    own.itch = max(0, (own.itch or 0) + (n > #all * 0.15 and m.tune.itch * (0.4 + 0.6 * n / max(1, #all)) * (m.item("key").by and m.tune.key or 1) or -m.tune.rests) * dt)
    t.got = min(100, floor(own.itch))
  end,
  done = function(m, t) if t.id == "shout" then m.close(m.task("unseen"), "failed") end end,
  draw = function(m)
    local e = m.item("key")
    if not e.by and not e.home then
      paint(0.16, 0.16, 0.17)
      g.rectangle("fill", e.x - 54, e.y - 34, 108, 68)
      paint(0.55, 0.55, 0.52)
      g.rectangle("fill", e.x - 49, e.y - 29, 98, 58)
      paint(0.42, 0.42, 0.4)
      g.rectangle("fill", e.x - 42, e.y - 22, 84, 44)
    end
    if e.home then return end
    local y = e.y - (e.by and 38 or 0)
    paint(0.95, 0.8, 0.3)
    g.setLineWidth(4)
    g.circle("line", e.x - 14, y, 8)
    g.line(e.x - 6, y, e.x + 20, y)
    g.line(e.x + 12, y, e.x + 12, y + 8)
    g.line(e.x + 19, y, e.x + 19, y + 8)
    g.setLineWidth(1)
  end,
}

-- Inside Job. Somebody else wants that door open too. ---------------------------------------------------------------------------------------------------------------------
local inside_job = {
  told = {
    brief = { "fingers", "The big door takes a long time to open, and they'll be shooting at us while it does. If somebody breaks a hinge first, it'll fall open by itself. So we're going through the walls. They're human walls, so they're narrow, and Da Kernel says that somebody is living in them." },
    win = { "fingers", "The hinge is bent. You can't see it, but you can hear it if you know. The bugs were chewing on it when we got there, and they'd done a good job. I didn't know what to say to them, so I nodded." },
    loss = { "fingers", "The Guard found the hole and welded it shut, and they put a gun next to it. Some of us were still in the wall. We came out through the kitchen, one at a time, and we said good evening." },
  },
  own = true, strength = { 1, 0.7 },
  tune = { chews = 2.2, welds = 3.2, health = 1100 },
  deal = { axis = { { 0.3, from = "first" }, { 0.35, from = "second" }, { 0.35, call = "chewing" } } },
  things = { { id = "hinge", name = "The hinge", side = "axis", at = { 0.88, 0.5 }, room = 90, r = 140, health = 1100 } },
  people = {
    welders = { unit = "sergeant", side = "axis", at = { 0.97, 0.3 }, with = { { "combat_engineer", 3 }, { "cadian", 7 } }, origin = "cadian", group = "Welders", scale = true, wait = true, goes = { 0.88, 0.42 } },
    more = { unit = "sergeant", side = "axis", at = { 0.97, 0.7 }, with = { { "combat_engineer", 2 }, { "cadian", 7 } }, origin = "cadian", group = "More welders", scale = true, wait = true, goes = { 0.88, 0.58 } },
  },
  tasks = {
    { "work", id = "hatches", seconds = 9, spots = { { 0.3, 0.26, room = 60, name = "A hatch in the wall" }, { 0.56, 0.76, room = 60, name = "A hatch in the wall" } }, text = "Open two hatches, so that you can get through the walls to the hinges. No enemy may be near." },
    { "survive", id = "time", side = "axis", minutes = 15, least = 0, text = { false, "The Guard are looking for the hole." }, wins = { "", "The Guard have found the hole and welded it shut." } },
  },
  moments = {
    { on = "start", say = {
      { "fingers", "It's nice in here. It's dark, and everything is the right size. Why is it wet?" },
      { "Da Kernel", "Something has been living in these walls. It's eaten the last people who had this idea.", "over the vox" },
    } },
    { on = { "got", "hatches", 1 }, say = { "fingers", "One of them went past me. A bug. It looked at me, and then it went on. It had somewhere to be." } },
    { id = "hinge", on = { "done", "hatches" }, call = { "axis", "chewing", { "north", 0.84, 0.94 } }, add = { "destroy", id = "hinge", things = { "hinge" }, text = "Break the hinge. Blasts are quickest, but anybody who stands at it undisturbed can do it. The bugs are chewing on it as well, and you can let them.",
      wins = "The hinge is bent, and the door will fall open by itself." }, say = {
      { "fingers", "They aren't after us. They're all at the hinge, and they're biting it. They want the door open too!" },
      { "gutzag", "Then we're helping each other. I don't like it. Hit them afterwards." },
    } },
    { id = "weld", on = function(m) return m.task("hinge") and m.thing("hinge").health < m.tune.health * 0.75 end, enter = "welders", say = { "A sergeant", "There's a hole in the bulkhead, and something is at the hinge! Get a torch on that, quickly!" } },
    { on = { "after", "weld", 75 }, enter = "more", say = { "A sergeant", "It's not only the bugs! There are Orks in the wall! Weld it anyway!" } },
  },
  tick = function(m, dt)
    local t, own = m.thing("hinge"), m.own
    if t.gone or not m.task("hinge") then return end
    local chew, weld = 0, 0
    A.near(t.x, t.y, 260, function(s) if s.wh.army == "tyranids" then chew = chew + 1 elseif s.wh.army == "guard" then weld = weld + 1 end end, "axis")
    t.health = min(t.most, t.health - min(5, chew) * m.tune.chews * dt + min(4, weld) * m.tune.welds * dt)
    own.sparks = weld > 0 or nil
  end,
  -- The bugs go for the hinge, and leave the rest alone.
  goals = function(m, side, goal)
    local t = side == "axis" and m.task("hinge") and m.thing("hinge")
    if t and not t.gone then goal({ id = "chew", x = t.x, y = t.y, r = 90, exact = true, act = "take", weight = 7 }) end
  end,
  draw = function(m)
    for _, p in ipairs(m.task("hatches").spots) do K.draw_hatch(p.x, p.y, 34, p.done) end
    local t = m.thing("hinge")
    local bent = t.gone and 0.5 or 0
    paint(0.07, 0.07, 0.08)
    g.rectangle("fill", t.x + 40, t.y - 230, 70, 460)
    paint(0.34, 0.35, 0.37)
    g.rectangle("fill", t.x + 46, t.y - 224, 58, 448)
    g.push()
    g.translate(t.x, t.y)
    g.rotate(bent)
    paint(0.09, 0.09, 0.09)
    g.rectangle("fill", -66, -50, 132, 100)
    paint(0.55, 0.5, 0.38)
    g.rectangle("fill", -60, -44, 120, 88)
    paint(0.2, 0.19, 0.17)
    for i = 0, 3 do g.circle("fill", -42 + i * 28, i % 2 == 0 and -26 or 26, 10) end
    g.rectangle("fill", -8, -44, 16, 88)
    g.pop()
    if m.own.sparks then
      for i = 0, 7 do
        paint(1, 0.85, 0.4, 0.8)
        local a, r = i * 0.8 + W.now() * 9, (W.now() * 130 + i * 17) % 60
        g.circle("fill", t.x + 30 + cos(a) * r, t.y - 20 + sin(a) * r, 3)
      end
    end
  end,
}

-- Build Da Shouta. Five parts, one Ork to shout, and everybody hears it. -----------------------------------------------------------------------------------------------------
local build_da_shouta = {
  told = {
    brief = { "fingers", "The plan is ready, and now the boss wants to tell everybody, all the way to Octarius. Skabnik needs a workshop for it. The biggest one belongs to somebody called Orrin, and he won't open his door. So we're building it against the door." },
    win = { "fingers", "I had moss in both ears and my head in a bucket, and I still heard it. Everybody did. They're all coming now, every mob that there is. Orrin's door has fallen off. He came out to complain, but nobody can hear anything any more." },
    loss = { "fingers", "It blew up. It was the loudest thing that Skabnik has ever built, so he's counting it. Two mobs came to look at the hole. One of our Orks is deaf and quite a lot bigger, and he thinks that it went very well." },
  },
  tune = { minutes = 2.6, after = 7 },
  change = {
    parts = { text = "Bring Skabnik five parts for the machine." },
    build = { text = "Keep the enemy off Skabnik until the machine is finished. He can only build as far as the parts reach." },
    meks = { text = "Keep Skabnik or one of his helpers alive.", loses = { "", "Nobody is left who knows how it goes together, and it has blown up." } },
  },
  people = {
    bugs_north = { unit = "warrior_ranged", side = "axis", at = { 0.96, 0.25 }, with = { { "termagant", 9 } }, origin = "leviathan", scale = true, wait = true },
    bugs_south = { unit = "warrior_melee", side = "axis", at = { 0.96, 0.75 }, with = { { "hormagaunt", 9 } }, origin = "leviathan", scale = true, wait = true },
  },
  moments = {
    { on = "start", say = {
      { "Magos Orrin", "Whoever is out there, you are leaning on my door. Please lean on something else.", "through the door" },
      { "skabnik", "It's the right size! It's a lovely door! It'll hold the back of it up!" },
    } },
    { on = { "got", "build", 40 }, say = { "Magos Orrin", "What is that? It has no right to work. The horn is a grain hopper. Is that a clock?", "through the door" } },
    { on = { "got", "build", 75 }, enter = { "bugs_north", "bugs_south" }, say = { "skabnik", "It's humming! It isn't even on, and it's humming! And something's humming back!" } },
    { id = "ready", on = { "done", "build" }, say = {
      { "skabnik", "IT'S FINISHED! Now somebody has to shout into it! He'll be deaf! He'll be HUGE!" },
      { "gutzag", "Who's got the biggest mouth? Everybody, one at a time. No, not me. I need my ears for being right with." },
    } },
    { id = "shouted", on = { "done", "shout" }, say = { "skabnik", "BREATHE IN! NOW!" } },
  },
  setup = function(m)
    -- The Mek of the type is Skabnik, or helps him when he has come along himself.
    local first = A.by_id(m.task("meks").who[1])
    local here = false
    for _, p in ipairs(W.state.battle.people) do
      local s = p.side == "allied" and A.by_id(p.id)
      here = here or s and s.wh.character == "skabnik"
    end
    if first and not here then K.rename(first, S.facts().parts.skabnik or "Skabnik") end
    G.of(first).name = "Skabnik and his helpers"
    m.own.bitz = min(5, max(0, S.facts().totals.bitz or 0))
  end,
  done = function(m, t)
    if t.id == "build" then
      local made = m.task("made")
      made.wins, made.seconds, made.text = nil, nil, { "The machine is finished. Keep it in one piece until somebody has shouted into it.", false }
      made.loses = { "", "The machine has blown up." }
      m.own.machine = made.who[1]
      m.add("work", { id = "shout", spots = { { x = m.own.x + 130, y = m.own.y, name = "The mouth of the machine" } }, r = 80, seconds = 5, open = true,
        text = { "Send somebody to the mouth of the machine to shout into it. Choose well: he'll be deaf afterwards, and a good deal bigger.", false } })
    end
  end,
  worked = function(m, t, i)
    if t.id ~= "shout" then return end
    local own, p, best, least = m.own, t.spots[i], nil, nil
    A.near(p.x, p.y, 90, function(s, d) if not s.wh.uncounted and (not least or d < least) then best, least = s, d end end, "allied")
    own.boom = W.now() + 3
    if best then
      own.shouter = best.id
      m.count("shouter", K.roster(best.id))
      floatyText(best, "WAAAAAAAAAGH!")
    end
  end,
  tick = function(m)
    local own = m.own
    if own.boom and not own.heard and W.now() >= own.boom then
      own.heard = W.now()
      screenShake, screenShakeTimer = 8, 4
      local s = own.shouter and A.by_id(own.shouter)
      if s and A.fit(s) and W.orks.ork(s) then W.orks.grow(s, 80, 0.3) end
      for _, e in ipairs({ unpack(A.all("axis")) }) do e.pinned = max(e.pinned or 0, 6) end
      S.say("gutzag", "They heard that. They heard that on OCTARIUS!")
      S.say("Magos Orrin", "My door has fallen off.")
    end
    if own.heard and W.now() >= own.heard + m.tune.after then m.over("allied", { "Every Ork within light years has heard you.", "" }) end
  end,
  draw = function(m)
    local own = m.own
    -- Orrin's door, which the machine leans on.
    paint(0.08, 0.07, 0.06)
    g.rectangle("fill", own.x - 210, own.y - 130, 60, 260)
    paint(0.42, 0.2, 0.14)
    if own.heard then g.polygon("fill", own.x - 330, own.y - 110, own.x - 215, own.y - 124, own.x - 215, own.y + 124, own.x - 320, own.y + 96)
    else g.rectangle("fill", own.x - 205, own.y - 125, 50, 250) end
    paint(0.75, 0.66, 0.4)
    if not own.heard then g.circle("fill", own.x - 180, own.y, 17) end
    local size = 0.6 + 0.24 * (own.bitz or 0)
    if m.task("build").state ~= "open" then
      local made = m.task("made")
      if not made or made.state == "open" then K.draw_shouta(own.x, own.y - 20, size, own.heard and 5 or own.boom and 2 or 0.6) end
    end
  end,
}

return {
  best_lads = best_lads, red_road = red_road, crawler_krumpin = crawler_krumpin, jump_da_dyke = jump_da_dyke, burnin_rubba = burnin_rubba, no_brakes = no_brakes,
  hats = hats, da_kernels_big_map = da_kernels_big_map, bad_prisoners = bad_prisoners, quiet_waaagh = quiet_waaagh, inside_job = inside_job,
  build_da_shouta = build_da_shouta,
}
end
