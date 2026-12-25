-- The fourth act of the Tyranids' story. kit: what the_feeding.lua shares.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local ceil, cos, sin, max, min = math.ceil, math.cos, math.sin, math.max, math.min

return function(kit)
  local paint, NOTES = kit.paint, kit.notes

  -- Falling Upward. Six levels, and a charge under each. ------------------------------------------------------------------------------------------------
  local LEVELS = { "level1", "level2", "level3", "level4", "level5", "level6" }
  local falling_upward = {
    told = {
      brief = "The lifts to the docks are at the top of the Long Stair. The Guard fall back to them, one level after another, and blow up each level when they have left it. Follow them. If you stay where you have won, you go down with it, unless somebody bites through the fuse.",
      win = { NOTES, "They have the lifts. I stood at the bottom of the stair with forty people and watched them go up, through the smoke, like water that has made up its mind. I should have been afraid. I took the service ladder. I want to be there when they arrive." },
      loss = { NOTES, "The stair came down on them. I could hear them moving under the rubble for most of the night, and then I could see them. They come out one at a time, and wait for the next one. Nobody ordered that. I've checked." },
    },
    own = true, strength = { 1.2, 0.85 },
    tune = { fuse = 17, cut = 4, minutes = 15, take = 7, hurts = 90, wide = 250 },
    deal = { axis = { { 0.25, from = "first" }, { 0.25, from = "second" }, { 0.25, from = "third" }, { 0.25, call = "top" } } },
    tasks = {
      { "survive", id = "time", side = "axis", minutes = 15, least = 0, text = { false, "The last lift goes up, and they cut the cables." }, wins = { "", "They have cut the cables of the lifts, and you have to climb." } },
    },
    moments = {
      { on = "start", say = {
        { "marrec", "Six levels, and a charge under each. When you leave one, you light it. When I say leave, you leave." },
        { "quill", "I've measured the fuses myself, Captain. They're all the same length. Nearly." },
      } },
      { on = { "zone", "level1", "allied" }, say = { "marrec", "Level one is gone. Light it, and up." } },
      { on = function(m) return m.own.cut == 1 end, say = { "quill", "That one should have gone off by now. I think they ate it." } },
      { on = { "zone", "level4", "allied" }, call = { "axis", "top", nil, 10 }, say = { "marrec", "Everybody who is left, to the lifts. There's nothing above us but the docks." } },
      { on = { "zone", "level5", "allied" }, say = { "holt", "I'll take the last one. Somebody has to push the button, and I've got long arms." } },
    },
    setup = function(m)
      local high = QM.Camera.height()
      m.own.cut, m.own.blown = 0, 0
      for i, id in ipairs(LEVELS) do
        local x = m.along("allied", 0.1 + (i - 1) * 0.165)
        m.add_zone({ id = id, name = i == 6 and "The lifts" or "Level " .. i, at = { box = { x - m.tune.wide, 40, x + m.tune.wide, high - 40 } }, owner = "axis", take = m.tune.take, links = { LEVELS[i - 1] or "allied" } })
      end
      m.add("hold", { id = "stair", zones = LEVELS, retake = false, text = { "Go up through all six levels to the lifts. Every level blows up some seconds after you have taken it.", false }, wins = { "The lifts are yours, and all of you can go up.", "" } })
      m.add("work", { id = "fuses", spots = {}, need = false, seconds = m.tune.cut, text = { "Somebody who gets to the fuse in time bites it through. Otherwise keep going up.", false } })
    end,
    zone = function(m, z, side)
      if side ~= "allied" or z.id == "level6" or z.lit then return end
      local rng = W.rng("story")
      local x, y = m.free(z.x + rng(2 * m.tune.wide - 160) - m.tune.wide + 80, 200 + rng(QM.Camera.height() - 400))
      z.lit = W.now() + m.tune.fuse
      table.insert(m.task("fuses").spots, { x = x, y = y, name = "The fuse", level = z.id })
    end,
    worked = function(m, t, i)
      if t.id ~= "fuses" then return end
      local z = m.zone(t.spots[i].level)
      z.cut, m.own.cut = true, m.own.cut + 1
      m.count("fuses", m.own.cut)
      m.say(z.name .. " stays where it is")
    end,
    tick = function(m)
      for _, p in ipairs(m.task("fuses").spots) do
        local z = m.zone(p.level)
        if not p.done then
          p.name = ("The fuse, %d"):format(max(0, ceil(z.lit - W.now())))
          if W.now() >= z.lit then
            p.done, z.blown, m.own.blown = true, true, m.own.blown + 1
            for y = 160, QM.Camera.height() - 100, 330 do kit.boom(z.x + (y % 3 - 1) * 120, y, 14) end
            for _, side in ipairs({ "allied", "axis" }) do for _, s in ipairs(m.within(side, z)) do A.hurt(s, m.tune.hurts, { kind = "blast", x = z.x, y = z.y }) end end
            m.say(z.name .. " has gone")
          end
        end
      end
    end,
    draw = function(m)
      local high = QM.Camera.height()
      for i, id in ipairs(LEVELS) do
        local z = m.zone(id)
        paint(0.16, 0.15, 0.14, 0.8)
        for k = 0, 2 do g.rectangle("fill", z.box[1] - 40 + k * 14, 40, 7, high - 80) end
        if z.blown then
          for n = 1, 26 do
            paint(0.26 + n % 3 * 0.05, 0.24 + n % 3 * 0.04, 0.22)
            g.push()
            g.translate(z.x + sin(n * 12.9 + i) * m.tune.wide * 0.9, 80 + (n * 137 + i * 60) % (high - 160))
            g.rotate(n)
            g.rectangle("fill", -26, -15, 52, 30)
            g.pop()
          end
        elseif z.lit and not z.cut then
          paint(1, 0.3, 0.1, 0.1 + 0.1 * sin(W.now() * (4 + 10 * (1 - (z.lit - W.now()) / m.tune.fuse))))
          g.rectangle("fill", z.box[1], z.box[2], z.box[3] - z.box[1], z.box[4] - z.box[2])
        end
      end
    end,
  }

  -- Break the Choir. Twelve voices, in four places, and the rings show where, more or less. ----------------------------------------------------------------------
  local CELLS = { { 0.36, 0.2 }, { 0.42, 0.82 }, { 0.58, 0.3 }, { 0.64, 0.84 }, { 0.8, 0.18 }, { 0.84, 0.62 } }
  local break_the_choir = {
    told = {
      brief = "Twelve people on Relay Hill sing without opening their mouths. Alone, none of them can get through the Shadow, but together they might, and there's a fleet on the other side that could shell the docks. While they sing, your large ones can't hear each other. Find all twelve before they finish.",
      win = { NOTES, "The choir has stopped. I knew two of them. When the last one went, everybody on the hill sat down at the same moment, the soldiers too, and nobody could say why. I could. For a second it was so quiet that I could hear them think. It wasn't about food." },
      loss = { NOTES, "The message has got through. There will be ships, and guns, and an end to this. I was in the room when they told us. People cheered. I counted to three before I joined in." },
    },
    own = true, strength = { 1, 0.75 },
    tune = { cells = 4, each = 3, slower = 9, deaf = 0.4 },
    deal = { axis = { { 0.35, from = "second" }, { 0.35, from = "third" }, { 0.3, at = 3.5 } } },
    tasks = {
      { "survive", id = "time", side = "axis", minutes = 11, least = 0, text = { false, "The message gets through. Each astropath who falls slows the others down." }, wins = { "", "The message has gone out, and the battlefleet has heard it." } },
    },
    moments = {
      { on = "start", say = { { "Choirmaster Ilse", "Twelve of us. That ought to be enough, and there aren't any more. Breathe in, hold hands, and don't listen to what answers." } } },
      { on = { "got", "choir", 3 }, say = { "Choirmaster Ilse", "Somebody has let go. Close the circle. Don't look who it was." } },
      { on = { "got", "choir", 8 }, say = { "Choirmaster Ilse", "It's so loud now. It isn't angry. Why did nobody tell us that it isn't angry?" } },
      { on = { "left", "time", 60 }, say = { "Choirmaster Ilse", "They hear us. They're asking who we are. One more minute, all of you. One more." } },
    },
    setup = function(m)
      local rng, who, cells = W.rng("story"), {}, kit.spots(m, CELLS, 60)
      m.own.cells = {}
      for i = 1, m.tune.cells do
        local p = table.remove(cells, rng(#cells))
        local ids, group = m.put("axis", { { "astropath", m.tune.each } }, p.x, p.y)
        if group then
          group.name, group.still = "Astropaths", W.now() + 1e6
          G.fire(group, "hold")
        end
        for _, id in ipairs(ids) do who[#who + 1] = id end
        -- The rings start somewhere near them.
        m.own.cells[i] = { ids = ids, x = p.x, y = p.y, rx = p.x + rng(440) - 220, ry = p.y + rng(300) - 150 }
      end
      m.own.sung, m.own.dead = m.tune.deaf, 0
      m.add("kill", { id = "choir", who = who, lone = true, text = { "Find the twelve astropaths and kill all of them. They sit in four places, and the rings start close to each. While they sing, synapse hardly reaches anywhere.", false }, wins = { "The choir has fallen silent, and nobody has heard it.", "" } })
    end,
    tick = function(m)
      local t = m.task("choir")
      if t.got > m.own.dead then
        m.task("time").seconds = m.task("time").seconds + (t.got - m.own.dead) * m.tune.slower
        m.own.dead = t.got
      end
      m.own.sung = m.tune.deaf + (1 - m.tune.deaf) * t.got / #t.who
    end,
    draw = function(m)
      for i, c in ipairs(m.own.cells) do
        if kit.fit(c.ids) > 0 then
          for k = 0, 3 do
            local r = (W.now() * 90 + k * 130 + i * 40) % 520
            kit.ring(c.rx, c.ry, r, 0.65, 0.6, 1, 0.45 * (1 - r / 520))
          end
          paint(0.4, 0.3, 0.6, 0.35)
          g.ellipse("fill", c.x, c.y, 58, 40)
        end
      end
    end,
  }

  -- Every Gate. While they push, nobody looks at the floor. ------------------------------------------------------------------------------------------------------
  local PUSH = { round = 27, quiet = 8, warns = 3 }
  local function push() return W.now() % PUSH.round end
  local CARTS = { { 0.18, 0.3 }, { 0.3, 0.72 }, { 0.42, 0.3 }, { 0.54, 0.72 }, { 0.66, 0.3 }, { 0.8, 0.68 } }
  local every_gate = {
    told = {
      brief = "Twelve thousand people push against Gate Seven, and behind it are ships. If they get in, so does whatever is between their feet. Move while they push and shout. When they go quiet, the guards look down. Then stop where you are, or lie under the baggage.",
      win = { NOTES, "I was in the crowd at Gate Seven, with my papers in my hand, because I wanted to see it from the front. Something went past my ankle, and stopped, and went round me. It was very polite. I didn't shout. The woman next to me was holding a child, and I thought about that afterwards, and I still think about it." },
      loss = { NOTES, "They saw one at Gate Seven, and twelve thousand people ran. I don't want to write down what that was like. The ships are being searched. A man thanked me for being there, because of my uniform." },
    },
    tune = { near = 135, seen = 0.22, step = 9 },
    change = {
      unseen = { text = "Stay out of the guards' sight, and move only while the crowd pushes. Whatever moves when it is quiet is noticed, except under the baggage." },
      across = { text = "Get half of your creatures through the gate at the far end.", wins = "You are inside, and on two of the ships already." },
    },
    moments = {
      { on = "start", say = {
        { "A guard at the gate", "One at a time! Papers out! You at the back, stop pushing!" },
        { "Somebody in the crowd", "We've been one at a time since Tuesday! Push, everybody! Push!" },
      } },
      { id = "hush", on = function() return push() > PUSH.round - PUSH.quiet end, say = { "A guard at the gate", "Quiet! Quiet, all of you! What was that? On the floor, there. No, not you, madam." } },
      { on = { "after", "hush", 40 }, say = { "A child", "Mama, there's a dog under the bags. It's got too many arms." } },
      { on = { "failed", "unseen" }, say = { "A guard at the gate", "Under the baggage! They're under the baggage! Shut the gate!" } },
    },
    setup = function(m) m.own.carts, m.own.at = kit.spots(m, CARTS), {} end,
    tick = function(m, dt)
      local quiet, moved, t = push() > PUSH.round - PUSH.quiet, 0, m.task("unseen")
      if t.state ~= "open" then return end
      kit.hide(m, m.own.carts, m.tune.near)
      local at = {}
      for _, id in ipairs(t.who) do
        local s, was = A.by_id(id), m.own.at[id]
        if s then
          at[id] = { x = s.x, y = s.y }
          if was and kit.apart(s, was) > m.tune.step then moved = moved + 1 end
        end
      end
      m.own.at = at
      if quiet and push() > PUSH.round - PUSH.quiet + 1.5 and moved > 0 then t.got = t.got + min(4, moved) * m.tune.seen * dt end
    end,
    draw = function(m)
      local at, high = push(), QM.Camera.height()
      local quiet = at > PUSH.round - PUSH.quiet
      -- The crowd, on both sides of the way in.
      for i = 0, 9 do
        local x = m.along("allied", 0.08 + i * 0.095)
        local shove = quiet and 0 or sin(W.now() * 5 + i) * 7
        m.crowd(x + shove, 90 + i % 2 * 40, 22)
        m.crowd(x + 60 - shove, high - 90 - i % 2 * 40, 22)
      end
      for i, p in ipairs(m.own.carts) do
        for k = 0, 5 do kit.box(p.x - 58 + k % 3 * 58, p.y - 28 + math.floor(k / 3) * 52, 48, 38, 0.3 + (k + i) % 3 * 0.12, 0.24 + k % 2 * 0.08, 0.2) end
        kit.ring(p.x, p.y, m.tune.near, 0.5, 0.9, 0.6, 0.5)
      end
      -- How long there is still noise. It turns red when it goes quiet.
      local x, y = m.along("allied", 0.5), high * 0.5
      local left = quiet and (PUSH.round - at) / PUSH.quiet or 1 - at / (PUSH.round - PUSH.quiet)
      local soon = not quiet and at > PUSH.round - PUSH.quiet - PUSH.warns
      for i = 0, 4 do
        paint(quiet and 1 or 0.5, quiet and 0.25 or soon and 0.7 or 0.9, 0.3, quiet and 0.5 or 0.35)
        g.arc("fill", m.along("allied", 0.1 + i * 0.2), y, 34, -1.571, -1.571 + 6.283 * max(0.01, left))
      end
      if quiet then
        paint(1, 0.2, 0.1, 0.06)
        g.rectangle("fill", m.along("allied", 0) - 400, 0, x * 3, high)
      end
    end,
  }

  -- Last Supper. The fields are full, and the fire comes from the other end. ----------------------------------------------------------------------------------------
  local FIELDS = { { 0.28, 0.5 }, { 0.42, 0.22 }, { 0.46, 0.78 }, { 0.62, 0.44 }, { 0.78, 0.74 } }
  local last_supper = {
    told = {
      brief = "There is a little left on Harrow's Tithe, in the fields that nobody has cut. It's enough for one more generation, and that's the one that will take the docks. The Guard know it. They're coming through the grain with torches, from the far end. Eat faster than they burn.",
      win = { NOTES, "I walked over the Grain Sea today. There's no grain on it, no straw and no root. There's no dust either. It's very beautiful, if you don't know what it was. Something is growing in the cellars of the farm, and I can feel it through my boots. It'll be ready when the ships are." },
      loss = { NOTES, "The fields have burned. They stood in the ash and ate that. There will be another generation, but a small one, and thin. I left my rations at the edge of the field. All of them. I don't have to explain that to anybody." },
    },
    strength = { 1, 0.9 }, tune = { bodies = 30, need = 80, each = false, field = 13, burns = 78, minutes = 12 },
    change = { eat = { text = "Eat as much as 80 bodies are worth. A field that you have stripped counts for 13, and the dead that lie there count too.", wins = "It is enough for one more generation." } },
    tasks = {
      { "work", id = "strip", spots = FIELDS, seconds = 20, r = 150, need = false, text = "Strip the fields before the fire gets to them. It starts at the far end, and the wind is behind it." },
    },
    moments = {
      { on = "start", say = { { "A farmer's daughter", "My grandfather sowed that. If it's anybody's to burn, it's mine. Give me the torch." } } },
      { on = function(m) return (m.own.lit or 0) == 1 end, say = { "A farmer's daughter", "It goes quickly, doesn't it? It smells like bread." } },
      { on = { "got", "strip", 2 }, say = { "A sergeant", "They don't leave a stalk. Light the next one, never mind who's in it." } },
    },
    setup = function(m) m.own.lit, m.own.next = 0, W.now() + m.minutes(1.8) end,
    worked = function(m, t) if t.id == "strip" then m.own.eaten = m.own.eaten + m.tune.field end end,
    tick = function(m)
      local own, spots = m.own, m.task("strip").spots
      if W.now() < own.next then return end
      own.next = W.now() + m.tune.burns
      for i = #spots, 1, -1 do
        local p = spots[i]
        if not p.done then
          p.done, p.ash, own.lit = true, true, own.lit + 1
          for k = 0, 8 do QM.Fire.start(p.x + (k % 3 - 1) * 105, p.y + (math.floor(k / 3) - 1) * 75, { size = 7, time = 45 }) end
          m.count("fields_burnt", own.lit)
          return m.say("The Guard have lit a field")
        end
      end
    end,
    draw = function(m)
      for i, p in ipairs(m.task("strip").spots) do
        paint(p.ash and 0.1 or 0.3, p.ash and 0.09 or 0.23, p.ash and 0.08 or 0.14)
        g.rectangle("fill", p.x - 170, p.y - 115, 340, 230)
        if not p.done then
          for n = 0, 90 do
            local x, y = p.x - 160 + n * 37 % 320, p.y - 105 + n * 53 % 212
            local lean = sin(W.now() * 1.6 + x * 0.02) * 6
            paint(0.8 + n % 3 * 0.06, 0.62 + n % 3 * 0.05, 0.24)
            g.setLineWidth(3)
            g.line(x, y, x + lean, y - 22)
          end
          g.setLineWidth(1)
        end
      end
    end,
  }

  -- Teeth for the Dark. Three generators are quicker than two, and hotter. ------------------------------------------------------------------------------------------------
  local teeth_for_the_dark = {
    told = {
      brief = "One of the ships in the hulk has an engine that still works. If it runs, a part of the swarm gets away, whatever happens at the docks. It needs the power of two generators, and three are quicker, but then it runs hot. The Orks don't guard it. They're only sitting there.",
      win = { NOTES, "The Mother of Splinters has moved. After four thousand years one of her engines is burning, and nobody at the docks can tell me why. I know why. I waved. I don't suppose that it could see me. I'd like it noted that I looked round first, to see whether anybody was watching." },
      loss = { NOTES, "The last engine of the Mother of Splinters burned out this morning. It lit up the whole anchorage. All of them on the docks turned their heads to it, every one, even those that haven't got eyes." },
    },
    tune = { minutes = 6.5, hot = 42, quicker = 0.6, cools = 0.5 },
    change = {
      power_allied = { text = "Run two of the three generators until the engine has carried the hulk out. With all three it is quicker, but the engine gets hot, and can burn out.", wins = "The hulk is moving, and a part of you is on it." },
      power_axis = { text = { false, "The Orks want the lamps for themselves. Don't let them run two generators for as long." }, wins = { "", "The Orks have put all of the power into their lamps, and the engine is cold." } },
    },
    things = { { id = "engine", name = "The engine", side = "allied", at = { 0.5, 0.16 }, room = 120, r = 0, health = 1 } },
    moments = {
      { on = "start", say = {
        { "An Ork on a crate", "OI! WOT YOU LOT DOIN' WIV DA LIGHTZ? WE WOZ SITTIN' 'ERE!" },
      } },
      { on = function(m) return (m.own.heat or 0) > m.tune.hot * 0.5 end, say = { "An Ork on a crate", "IT'Z GLOWIN'! DAT'S GOOD, DAT IZ! OR IZ IT?" } },
      { id = "moves", on = { "got", "power_allied", 130 }, troops = { "axis", { { unit = "slugga_boy", n = 9, leader = "nob" }, { unit = "shoota_boy", n = 9, leader = "nob" } } }, say = {
        { "An Ork on a crate", "IT MOVEZ? DA 'OLE 'ULK MOVEZ? I'Z LIVED 'ERE ALL ME LIFE AN' NOBODY SAID! LADZ! GET ON DA STEERIN' WHEEL!" },
      } },
    },
    setup = function(m) m.own.heat = 0 end,
    tick = function(m, dt)
      local own, n, t = m.own, 0, m.task("power_allied")
      for _, id in ipairs({ "first", "second", "third" }) do if m.zone(id).owner == "allied" then n = n + 1 end end
      if n == 3 then
        own.heat, t.got = own.heat + dt, t.got + m.tune.quicker * dt
        if own.heat > m.tune.hot * 0.6 and not own.warned then
          own.warned = true
          m.say("The engine is getting too hot. Give up one of the generators for a while")
        end
        if own.heat >= m.tune.hot then
          local e = m.thing("engine")
          kit.boom(e.x, e.y, 60)
          m.over("axis", { "", "The engine has burned out, and the hulk will never move again." })
        end
      else
        own.heat = max(0, own.heat - m.tune.cools * dt)
        if own.heat < m.tune.hot * 0.3 then own.warned = nil end
      end
    end,
    draw = function(m)
      local e, hot, on = m.thing("engine"), min(1, m.own.heat / m.tune.hot), (m.task("power_allied").n or 0) >= 2
      kit.box(e.x, e.y, 250, 130, 0.3, 0.29, 0.27)
      for i = -2, 2 do
        paint(0.1, 0.1, 0.1)
        g.circle("fill", e.x + i * 46, e.y, 21)
        paint(0.35 + 0.65 * hot, on and 0.55 - 0.35 * hot or 0.2, on and 0.8 * (1 - hot) or 0.18, on and 0.7 + 0.3 * sin(W.now() * 9 + i) or 0.6)
        g.circle("fill", e.x + i * 46, e.y, 15)
      end
      paint(0, 0, 0, 0.7)
      g.rectangle("fill", e.x - 104, e.y + 80, 208, 14)
      paint(1, 0.7 - 0.5 * hot, 0.15)
      g.rectangle("fill", e.x - 102, e.y + 82, 204 * hot, 10)
    end,
  }

  -- Ascent. First the door, and then the ships behind it, which don't wait for each other. ----------------------------------------------------------------------------------
  local HATCHES = { { 0.34, 0.16 }, { 0.34, 0.84 }, { 0.5, 0.14 }, { 0.5, 0.86 }, { 0.64, 0.2 }, { 0.64, 0.8 } }      -- where the ways in come out
  local SHIPS = {
    { 0.7, 0.14, name = "Saint Orlan's Mercy" }, { 0.84, 0.86, name = "The Patience" }, { 0.8, 0.14, name = "Second Harvest" }, { 0.96, 0.84, name = "Lady of Hollin" }, { 0.92, 0.16, name = "The Long Way Home" }, { 0.99, 0.5, name = "Emperor's Leave" },
  }
  local ENOUGH = 3                     -- ships for the best of the endings
  local GROWS = {
    many = { { { "termagant", 10 } }, { { "hormagaunt", 10 } } },
    monsters = { { { "carnifex", 1 } } }, hunters = { { { "lictor", 1 }, { "genestealer", 3 } } },
  }
  local function brood(m, units, p, name)
    local _, group = m.put("allied", units, p.x, p.y)
    if group then group.name = name end
  end
  local function begin_ships(m)
    local own = m.own
    own.stage, own.leave = "ships", W.now() + m.minutes(m.tune.first)
    m.close(m.task("lost"), "failed")
    local list = kit.spots(m, SHIPS, 60)
    for i, p in ipairs(list) do p.at, p.aboard = own.leave + (i - 1) * m.minutes(m.tune.between), 0 end
    own.ships, own.mine = list, 0
    m.add("work", { id = "ships", spots = {}, need = false, seconds = 1, text = { ("Get %d creatures on board each of three ships, before they leave. The ships go one after another, and the clock at each says when."):format(m.tune.aboard), false } })
    if S.left("voice") and (S.left("voice").n or 0) >= 3 then
      -- Orders, in a voice that they know.
      W.campaign_battle.false_order("allied", m.along("allied", 0.55), QM.Camera.height() * 0.5, 2)
      S.say("caller", "All sections at the ships, this is Captain Marrec. Fall back to the big door.", "in Captain Marrec's voice")
      S.say("marrec", "That wasn't me. That was not me! Stay where you are!")
    else S.say("caller", "Please hold the ship. We have wounded. Please.", "in somebody's voice") end
  end
  local ascent = {
    told = {
      brief = "The last ships are loading. After them there won't be any others, and you know what it's like to be left behind. The rest of you comes in through every way that you have found. Hold the big door until they're all inside. Then get on the ships. Each one goes to another world.",
      win = { NOTES, "I'm on the last ship. I don't know who opened the door for me. It's warm here, and something is breathing behind the wall, slowly, the way one does when a child is asleep and shouldn't be woken. Everybody around me is talking about what they'll do when we arrive. I've stopped taking notes. I'm only listening now." },
      loss = { NOTES, "They have won, and I've been given a medal, and one specimen. It's in a jar on my desk. It taps on the glass when I stop writing. Tonight I said good night to it, as I always do, and it said good night. I'm going to sit here for a little while longer." },
    },
    own = true, strength = { 1, 1.05 },
    tune = { minutes = 4.5, waves = 5, every = 1.2, lost = 0.8, first = 1.5, between = 0.8, aboard = 5, reach = 150, hatch = 5, shells = 11, grows = 2, most = 500, each = 9 },
    zones = { { id = "door", name = "The big door", at = "second", owner = "allied", take = 10 } },
    tasks = {
      { "hold", id = "door", zones = { "door" }, minutes = 4.5, text = "Hold the big door until all of you are inside. Nobody comes through while an enemy stands in it." },
      { "hold", id = "lost", side = "axis", zones = { "door" }, minutes = 0.8, text = { false, "If they have the door for long, they shut it for good." }, wins = { "", "They have shut the big door, and the ships are leaving without you." } },
    },
    moments = {
      { on = "start", say = {
        { "marrec", "This is the last door in three systems. Everybody who can walk is behind us. Nothing comes through it." },
        { "holt", "Then I'll read the names while we wait. It will take a while, and I don't mean to finish early." },
      } },
      { on = { "minute", 2 }, when = { flag = "hulk_away" }, say = { "quill", "Captain, the hulk is moving. The whole thing. There's nobody on it, is there? Tell me that there's nobody on it." } },
      { on = { "minute", 3 }, say = { "pell", "I'm getting the call again. From inside the docks. From four places. It's asking for me." } },
      { on = function(m) return m.own.mine == 1 end, say = { "marrec", "They aren't attacking the ships. They're boarding them. Don't let another one leave like that!" } },
      { on = function(m) return m.own.mine == ENOUGH - 1 end, say = { "caller", "This is the Good Measure. Everybody is well. We're nearly home.", "over every speaker in the docks" } },
      { on = function(m) return m.own.gone_mine == 1 end, say = { "pell", "She's away. She's answering the harbour, all the right words. Captain, I don't think that there's anybody left on her to say them." } },
    },
    setup = function(m)
      local facts, own = S.facts(), m.own
      local alarm, ways = facts.totals.alarm or 2, math.floor(facts.totals.ways_on_board or 0) - (S.left("searched") and 1 or 0)
      own.hatches, own.ways, own.stage = kit.spots(m, HATCHES, 60), max(0, ways), "door"
      m.count("ships", 0)
      -- Every way in is a place where a brood comes up. The first six at once, the others behind them.
      for i = 1, own.ways do
        local p = own.hatches[(i - 1) % #own.hatches + 1]
        if i <= #own.hatches then
          p.open = true
          brood(m, { { i % 2 == 1 and "warrior_ranged" or "warrior_melee", 1 }, { i % 2 == 1 and "termagant" or "hormagaunt", m.tune.each - 1 } }, p, "From way " .. i)
        else p.more = (p.more or 0) + 1 end
      end
      own.next_way = W.now() + 50
      -- What is left to grow creatures from, and the generation that was grown for this.
      local points = min(m.tune.most, (facts.totals.biomatter or 0) * m.tune.grows)
      local late = S.left("lifts") and 0 or 60               -- the others have to climb
      if points >= 30 then
        m.troops("allied", points / 2, nil, W.now() + 15 + late)
        m.troops("allied", points / 2, nil, W.now() + 85 + late)
      end
      local line, kind = S.left("generation"), facts.chosen.last_supper or "many"
      local units, n = GROWS[kind] or GROWS.many, line and line.n or 0
      local size = kind == "monsters" and 1 or kind == "hunters" and 4 or 10
      for i = 1, math.ceil(n / size) do
        local list = {}
        for _, u in ipairs(units[(i - 1) % #units + 1]) do list[#list + 1] = { unit = u[1], n = u[2], at = W.now() + 5 + i * 14 + (kind == "hunters" and 0 or late) } end
        W.battle.reinforce("allied", list, kind == "hunters" and m.flank("allied", i % 2 == 0 and "north" or "south", 0.55, 0.7) or nil)
      end
      -- And what is known about you.
      if alarm >= 3 then W.battle.reinforce("axis", { { unit = "special_weapons", n = 4, at = W.now() + 40 }, alarm >= 6 and { unit = "special_weapons", n = 4, at = W.now() + 120 } or nil }) end
      own.shells = alarm >= 10 and not S.left("no_fleet") and W.now() + 30 or nil
      -- Whoever you have made an enemy of, and didn't finish.
      local at = 100
      for _, l in ipairs(facts.last or {}) do
        local who = l.id and W.data("commanders")[l.id]
        if who then
          local roles = W.armies[who.army].roles
          W.battle.reinforce("axis", { { unit = roles.line, n = 8, leader = roles.leader, names = { who.name }, at = W.now() + at } })
          at = at + 60
        end
      end
    end,
    done = function(m, t) if t.id == "door" and m.own.stage == "door" then begin_ships(m) end end,
    tick = function(m, dt)
      local own, now = m.own, W.now()
      if S.left("whole_map") then for _, s in ipairs(A.all("axis")) do s.flagged = max(s.flagged, 1.5) end end
      if own.shells and now > own.shells then
        local rng = W.rng("missions")
        own.shells = now + m.tune.shells
        W.cards.kit.drop("axis", 2.5, "card_mortar", m.along("allied", 0.2 + rng() * 0.75), 90 + rng(QM.Camera.height() - 180))
      end
      if now > own.next_way then
        own.next_way = now + 45
        for _, p in ipairs(own.hatches) do
          if p.more and W.battle.room("allied") >= m.tune.each then
            p.more = p.more > 1 and p.more - 1 or nil
            brood(m, { { "warrior_ranged", 1 }, { "termagant", m.tune.each - 1 } }, p, "From below")
            break
          end
        end
      end
      if own.stage ~= "ships" then return end
      local left, need = 0, m.tune.hatch * (S.left("doors") and 0.2 or 1)
      for _, p in ipairs(own.ships) do
        if not p.left then
          left = left + 1
          local there = m.within("allied", { x = p.x, y = p.y, r = m.tune.reach })
          -- Its hatch first. Acid that goes through doors makes short work of it.
          if there[1] and not p.open and kit.count(p, 160, "axis") == 0 then
            p.got = (p.got or 0) + dt
            p.open = p.got >= need
          end
          if p.open and p.aboard < m.tune.aboard then
            for _, s in ipairs({ unpack(there) }) do
              if p.aboard < m.tune.aboard and not (s.wh.character == "caller") then
                W.battle.off(s)
                p.aboard = p.aboard + 1
              end
            end
            if p.aboard >= m.tune.aboard then
              own.mine = own.mine + 1
              m.task("ships").got = own.mine
              m.say("You are on board " .. p.name:gsub("^The ", "the "))
            end
          end
          if now >= p.at then
            p.left, left = true, left - 1
            if p.aboard >= m.tune.aboard then own.gone_mine = (own.gone_mine or 0) + 1 end
            m.count("ships", own.gone_mine or 0)
            m.say(p.name .. " has left")
          end
        end
      end
      if (own.gone_mine or 0) >= ENOUGH then return m.over("allied", { "You are on three ships, and each of them goes to another world.", "" }) end
      if left > 0 then return end
      if m.zone("door").owner == "allied" then m.over("allied", { "Too few of you are on the ships, but the docks are yours, and so is everybody who is still there.", "" })
      else m.over("axis", { "", "The last ship has left, and you aren't on it." }) end
    end,
    goals = function(m, side, goal)
      for i, p in ipairs(side == "axis" and m.own.ships or {}) do
        if not p.left then goal({ id = "ship" .. i, x = p.x, y = p.y, r = 200, act = "stand", weight = i == (m.own.gone or 0) + 1 and 3 or 1.5 }) end
      end
      if side == "allied" then for i, p in ipairs(m.own.ships or {}) do
        if not p.left and p.aboard < m.tune.aboard then goal({ id = "ship" .. i, x = p.x, y = p.y, r = 80, exact = true, act = "go", weight = 4 }) end
      end end
    end,
    draw = function(m)
      local own = m.own
      for _, p in ipairs(own.hatches) do if p.open then kit.hole(p.x, p.y, true) end end
      for _, p in ipairs(own.ships or {}) do
        local up = p.y < QM.Camera.height() / 2
        local y = p.y + (up and -70 or 70)
        if not p.left then
          paint(0.06, 0.06, 0.07)
          g.ellipse("fill", p.x, y, 176, 72)
          paint(0.42, 0.42, 0.4)
          g.ellipse("fill", p.x, y, 168, 65)
          paint(0.3, 0.3, 0.3)
          g.ellipse("fill", p.x - 20, y, 120, 34)
          for i = -3, 3 do
            paint(1, 0.86, 0.5, 0.8)
            g.circle("fill", p.x + i * 34, y - 20, 5)
          end
          paint(p.open and 0.1 or 0.6, p.open and 0.08 or 0.42, p.open and 0.08 or 0.16)
          g.rectangle("fill", p.x - 24, y + (up and 30 or -62), 48, 32)
        end
        kit.ring(p.x, p.y, m.tune.reach, p.left and 0.4 or 0.75, p.left and 0.4 or 0.9, 0.4, p.left and 0.25 or 0.7)
        local s = p.left and p.name .. (p.aboard >= m.tune.aboard and ", with you on board" or ", gone")
          or p.aboard >= m.tune.aboard and p.name .. ": yours" or ("%s: %d of %d, leaves in %d:%02d"):format(p.name, p.aboard, m.tune.aboard, math.floor(max(0, p.at - W.now()) / 60), max(0, p.at - W.now()) % 60)
        W.ui.text(s, p.x - 200, p.y + (up and 40 or -64), 400, 20, W.ui.colors.text, "center")
      end
    end,
  }

  return {
    falling_upward = falling_upward, break_the_choir = break_the_choir, every_gate = every_gate, last_supper = last_supper, teeth_for_the_dark = teeth_for_the_dark, ascent = ascent,
  }
end
