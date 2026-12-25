-- The sixteen scenarios: each defends one place and has an ending of its own. What a rule can say is at the top of special.lua.
local W = MnB40k
local A, G, B = W.army, W.groups, W.battle
local LR = require("mud_and_blood_40000/modes/last_redoubt")
local floor, max, min, sin, sqrt = math.floor, math.max, math.min, math.sin, math.sqrt
local g = love.graphics

return function(M, S)
  local K = S.kit
  local function scenario(id, def) return M.rule("scenarios", id, def) end
  local function post(m) return m.zone("post") end
  local function has() return (W.cards.has("allied")) end
  -- Something with its own health beside the post, which the enemy is after: the battle is lost with it.
  local function treasure(m, id, name, health, line, lost, x, y)
    local p = post(m)
    m.add_thing({ id = id, name = name, side = "allied", x = x or p.x, y = y or p.y - 70, health = health })
    m.add("destroy", { id = id, side = "axis", things = { id }, text = { false, line }, wins = { "", lost } })
  end
  local function drop_task(m, id) if m.task(id) then m.task(id).state = "over" end end

  -- For the Guard. -------------------------------------------------------------------------------------------------------------------
  local WHO = { "people with children", "miners", "prisoners" }
  local function wounded()
    local out = {}
    for _, s in ipairs(player.deployedTroops) do if s.faction == "allied" and s.wh and s.dead == 0 and not A.fit(s) and not s.wh.ride and s.y < 9000 then out[#out + 1] = s end end
    return out
  end
  scenario("the_last_train", {
    waves = 15, ends = false, post = "The station", keep = "Don't lose the station.", lost = function() return "The enemy held the station for 20 seconds, and no more trains came." end,
    setup = function(c) c.left, c.gone, c.trains = { 300, 300, 300 }, 0, 0 end,
    status = function(c) return ("%d people at the station, %d away"):format(c.left[1] + c.left[2] + c.left[3], c.gone) end,
    over = function(c, m, n) if n == 5 or n == 10 or n == 15 then S.ask(c, "train") end end,
    panels = { train = function(c, m)
      local hurt = wounded()
      local options = {}
      local function leaves(i, seats)
        local n = min(seats, c.left[i])
        c.left[i], c.gone, c.trains = c.left[i] - n, c.gone + n, c.trains + 1
        -- Free seats go to whoever stands nearest.
        for k = 1, 3 do
          local more = min(seats - n, c.left[k])
          c.left[k], c.gone, n = c.left[k] - more, c.gone + more, n + more
        end
        m.say("A train has left with " .. n .. " people")
        if c.trains < 3 then return end
        local rest = {}
        for k = 1, 3 do if c.left[k] > 0 then rest[#rest + 1] = c.left[k] .. " " .. WHO[k] end end
        S.win(("The third train has left. %d people got away. %s stayed behind and walked into the mines with whatever they could carry."):format(c.gone, table.concat(rest, ", ")))
      end
      for i = 1, 3 do
        options[i] = { label = ("200 %s"):format(WHO[i]), text = ("%d of them are waiting."):format(c.left[i]), off = c.left[i] == 0 and "None of them is left." or nil, run = function() leaves(i, 200) end }
      end
      options[4] = { label = "Your wounded, and people with children in the other seats", text = ("%d of your soldiers are lying wounded."):format(#hurt), off = #hurt == 0 and "None of your soldiers is wounded." or nil,
        run = function()
          for _, s in ipairs(hurt) do B.off(s) end
          c.gone = c.gone + min(200, #hurt)
          leaves(1, 200 - min(200, #hurt))
        end }
      return { title = "TRAIN " .. (c.trains + 1) .. " OF 3", text = "The train has 200 seats. Who gets on?", options = options }
    end },
    ground = function(c)
      local m = S.run()
      if m and c.left then m.crowd(post(m).x, post(m).y + 150, floor((c.left[1] + c.left[2] + c.left[3]) / 15)) end
    end,
  })

  K.buff("near_the_saint", { name = "Near the saint's hand", pin_resist = 50, morale_per_second = 2 })
  scenario("saints_hand", {
    waves = 20, post = "The chapel", keep = "Don't lose the chapel.", lost = function() return "The enemy held the chapel for 20 seconds." end,
    won = function() return "The saint's hand is still in its chapel, and the pilgrims can stay with it." end,
    setup = function(_, m) treasure(m, "hand", "The saint's hand", 700, "Don't let them destroy the saint's hand.", "The enemy has destroyed the saint's hand.") end,
    hold = function(c, s)
      local m = not c.taken and s.faction == "allied" and S.run()
      local t = m and m.thing("hand")
      return t and not t.gone and K.apart(s, t.x, t.y) < 700 and "near_the_saint" or nil
    end,
    buttons = { {
      label = "Take the hand", text = "Your soldiers carry the hand away. You win when it is off your edge of the map, but it no longer helps anybody here.",
      shown = function(c, m) return m.own.waves >= 15 and not c.taken end,
      press = function(c, m)
        local t = m.thing("hand")
        c.taken = true
        m.add_item({ id = "relic", name = "The saint's hand", x = t.x, y = t.y })
        m.add("carry", { id = "relic", items = { "relic" }, place = "edge", text = { "Bring the saint's hand off your edge of the map.", false }, wins = { "The saint's hand is safe. The pilgrims are walking behind it.", "" } })
      end,
    } },
    tick = function(c)
      local m = c.taken and S.run()
      if m then m.thing("hand").x, m.thing("hand").y = m.item("relic").x, m.item("relic").y end
    end,
  })

  local TOWNS = { "Saltpan", "Dry Halt", "Marrow" }
  scenario("well_nine", {
    waves = 15, relays = false, post = "Well Nine", keep = "Don't lose the well.", lost = function() return "The enemy held the well for 20 seconds, and it's his now." end,
    setup = function() W.cards.rules("allied", { n = 150, most = 150, times = 0 }) end,
    pays = function() return 0 end,
    status = function(c) return (c.drinks or 0) > 0 and ("%d loads left, the enemy drinks"):format(has()) or ("%d loads left in the well"):format(has()) end,
    every = 1,
    tick = function(c, dt)
      local m = S.run()
      c.drinks = m and min(10, S.count(post(m).x, post(m).y, 280, "axis")) or 0
      if c.drinks > 0 then W.cards.rules("allied", { n = max(0, has() - c.drinks * 0.12 * dt) }) end
    end,
    won = function()
      local n = min(3, floor(has() / 20))
      if n == 0 then return "The well is yours, but there isn't enough water in it for a single town. All three have to be given up." end
      local kept, lost = {}, {}
      for i, name in ipairs(TOWNS) do table.insert(i <= n and kept or lost, name) end
      return "The well is yours. There is enough water for " .. table.concat(kept, " and ") .. " to get through the summer." .. (lost[1] and " " .. table.concat(lost, " and ") .. " had to be given up." or " Nobody has to leave.")
    end,
  })

  local CUT = 70                       -- half as wide as the open water
  scenario("the_icebreakers_wake", {
    waves = 15, maps = { "frozen_harbour" }, relays = false, post = "The north landing stage", post_y = 0.2, held = false,
    pays = function(c) return 7 - 3 * ((c.lost and c.lost.post and 1 or 0) + (c.lost and c.lost.south and 1 or 0)) end,
    setup = function(c, m)
      local z = post(m)
      local x, y = m.free(z.x, S.high() * 0.8, 60)
      m.add_zone({ id = "south", name = "The south landing stage", at = { x = x, y = y, r = z.r }, owner = "allied", take = 8 })
      m.add("hold", { id = "stages", zones = { "post", "south" }, grace = 1e9, counts = "landing stages", text = { "Hold at least one of the two landing stages until the ship comes.", false } })
      c.lost, c.away = {}, {}
    end,
    every = 0.1,
    enter = function(c) K.block("wake", c.water) end,
    stop = function() K.block("wake") end,
    wave = function(c, m, n)
      if n == 7 then m.say("The icebreaker comes with the next wave. Decide who stays on which side") end
      if n ~= 8 then return end
      local y = S.high() / 2
      c.water = { { box = { -200, y - CUT, player.endLine + 400, y + CUT } } }
      -- Nobody stands in it when it opens.
      K.everybody(function(s) if math.abs(s.y - y) < CUT + 12 then K.put(s, s.x, y + (s.y < y and -1 or 1) * (CUT + 30)) end end)
      K.cars(function(v) if math.abs(v.y - y) < CUT + 12 then v.y = y + (v.y < y and -1 or 1) * (CUT + 60) end end)
      K.block("wake", c.water)
      m.say("The icebreaker has cut the map in two")
    end,
    tick = function(c, dt)
      local m = S.run()
      if not m or not c.lost then return end
      if c.water then K.fence(c.water) end
      for _, id in ipairs({ "post", "south" }) do
        if not c.lost[id] then
          c.away[id] = m.zone(id).owner == "axis" and (c.away[id] or 0) + dt or 0
          if c.away[id] >= 20 then
            c.lost[id], m.zone(id).locked = true, true
            m.say(id == "post" and "The north bank is lost" or "The south bank is lost")
          end
        end
      end
      if c.lost.post and c.lost.south then S.lose("The enemy has both landing stages, and the ship has turned round.") end
    end,
    status = function(c, m) return m.own.wave < 8 and "The icebreaker comes with wave 8" or c.lost.post and "Only the south bank is left" or c.lost.south and "Only the north bank is left" or nil end,
    won = function(c)
      local n, left, y = 0, 0, S.high() / 2
      for _, s in ipairs(A.all("allied")) do
        if c.lost[s.y < y and "post" or "south"] then left = left + 1 else n = n + 1 end
      end
      return ("The ship is here, and %d of your people have gone aboard.%s"):format(n, left > 0 and (" %d were on the bank you had lost and couldn't get to it."):format(left) or "")
    end,
    ground = function(c, x0, _, x1)
      if not c.water then return end
      K.liquid(c.water[1], { 0.05, 0.16, 0.24, 0.95 }, { 0.4, 0.6, 0.7, 0.5 })
      g.setColor(0.86, 0.94, 0.98, 0.9)
      for _, y in ipairs({ c.water[1].box[2], c.water[1].box[4] }) do for x = floor(x0 / 60) * 60, x1, 60 do g.ellipse("fill", x + sin(x) * 9, y, 36, 10) end end
    end,
  })

  local LESSONS = {
    { id = "shoot", label = "To shoot straight", text = "They are a third more accurate." },
    { id = "dig", label = "To dig in", text = "While they stand still, they take a third less damage." },
    { id = "treat", label = "To treat the wounded", text = "They heal whoever is near them, as long as no enemy is close." },
  }
  scenario("sixty_rifles", {
    waves = 7, post = "The town hall", relay = "Barn", keep = "Don't lose the town.", changes = false, lost = function() return "The enemy held the town for 20 seconds, and the harvest is his." end,
    spec = function(spec)
      local army = spec.sides.allied.army
      spec.sides.allied.force = S.tens(S.cheapest(army), 60, { tag = "farmers" })
      table.insert(spec.sides.allied.force, 1, { unit = W.armies[army].roles.leader, n = 1, levels = { 3 } })
    end,
    setup = function(c) c.taught, c.farmers = {}, {} for _, s in ipairs(K.men("farmers")) do c.farmers[#c.farmers + 1] = s.id end end,
    over = function(c, _, n) if n < 7 then S.ask(c, "lesson") end end,
    status = function(c, m) return ("Day %d of 7. %d farmers are alive"):format(max(1, m.own.wave), c.alive or 60) end,
    panels = { lesson = function(c)
      local next_ones = {}
      for _, id in ipairs(c.farmers) do
        local s = A.by_id(id)
        if s and A.fit(s) and not c.taught[tostring(id)] and #next_ones < 10 then next_ones[#next_ones + 1] = s end
      end
      local options = {}
      for i, l in ipairs(LESSONS) do
        options[i] = { label = l.label, text = l.text, off = not next_ones[1] and "Everybody has learned something already." or nil, run = function()
          for _, s in ipairs(next_ones) do
            c.taught[tostring(s.id)] = l.id
            if l.id == "shoot" then s.skill = s.skill * 1.35 end
            floatyText(s, l.label)
          end
        end }
      end
      options[4] = { label = "Let them rest", text = "Nobody learns anything today." }
      return { title = "BEFORE THE NEXT DAY", text = ("The Sergeant has time to teach %d farmers one thing."):format(#next_ones), options = options }
    end },
    hurt = function(c, s, amount) return c.taught and c.taught[tostring(s.id)] == "dig" and s.moving ~= 1 and amount * 0.67 or amount end,
    every = 1,
    tick = function(c, dt)
      if not c.farmers or not c.farmers[1] then return end
      local n = 0
      for _, id in ipairs(c.farmers) do
        local s = A.by_id(id)
        if s and s.dead == 0 then n = n + 1 end
        if s and A.fit(s) and c.taught[tostring(id)] == "treat" and S.count(s.x, s.y, 200, "axis") == 0 then
          A.near(s.x, s.y, 130, function(o) if o.health < o.maxHealth then A.heal(o, 2 * dt) end end, "allied")
        end
      end
      c.alive = n
      if n < 20 then S.lose("Fewer than twenty of the farmers are alive, and there is nobody left to sow the next harvest.") end
    end,
    won = function(c) return ("The week is over and the town is still theirs. %d of the sixty farmers are alive to bring in the harvest."):format(c.alive or 0) end,
  })

  scenario("magos_orrin_is_not_receiving", {
    waves = 20, post = "The factory", keep = "Don't lose the factory.", lost = function() return "The enemy held the factory for 20 seconds and has broken open the workshop door." end,
    over = function(c, _, n) if n % 5 == 0 and n < 20 then S.ask(c, "builds") end end,
    panels = {
      builds = function(c, m)
        local tank = S.machine_for(W.side("allied").army, 110)
        local p = post(m)
        return { title = "THE FACTORY HAS TIME FOR ONE THING", text = "Orrin has pushed a note under his door: \"Choose. Do not knock.\"", options = {
          { label = "A gun turret", text = "It stands beside the factory and shoots at every enemy it can reach.", run = function()
            local x, y = LR.camp(m, 300)
            LR.raise(m, "gun", x, y, "allied")
          end },
          { label = tank.name, text = "It rolls out of the gate and is yours.", run = function() m.park("allied", tank.id, K.free(p.x + 200, p.y)) end },
          { label = "Armour for one group", text = "Everybody in your largest group gets one more point of armour.", run = function()
            local best
            for _, one in ipairs(G.all("allied")) do if one.kind ~= "vehicle" and (not best or #one.members > #best.members) then best = one end end
            for _, s in ipairs(best and G.men(best) or {}) do
              s.wh.armour = min(3, (s.wh.armour or 0) + 1)
              floatyText(s, "New armour")
            end
          end },
        } }
      end,
    },
    won = function(_, m)
      m.count("gift", { why = "Magos Orrin keeps his word", effect = { kit = "won_orrins_work" } })
      return "Orrin has opened the door. He won't say what it is, but he lends it to you: it is waiting in the armoury of your next campaign, for one battle."
    end,
  })

  -- For the Orks. --------------------------------------------------------------------------------------------------------------------
  scenario("dis_is_our_hole", {
    waves = 10, ends = false, post = "Your camp", keep = "Don't lose your camp.", lost = function() return "The others held your camp for 20 seconds, and now it's theirs." end,
    enemy = function(army) return army == "orks" and "orks" or nil end,
    status = function(_, m) return m.own.wave < 10 and "Their boss comes with wave 10" or "Kill their boss" end,
    tick = function(c)
      local m = S.run()
      if not m or m.own.wave < 10 then return end
      -- Whoever leads the wave when it comes on. One who got away comes back with the next leader's wave.
      if m.own.leader and m.own.leader ~= c.boss then c.boss, c.wave = m.own.leader, m.own.wave end
      local s = c.boss and A.by_id(c.boss)
      if c.boss and not m.own.away and (not s or s.dead ~= 0 or not A.fit(s) and not s.wh.ride) then
        S.win("Their boss is dead. The others are moving in anyway, but everybody knows who is in charge now.")
      end
    end,
    every = 0.5,
  })

  local FOES = {
    { name = "their biggest", build = function(army, origin, points) return LR.build_force(army, origin, points, { favours = { W.armies[army].roles.elite }, without = {} }) end },
    { name = "a crowd of small ones", build = function(army, _, points) local id = S.cheapest(army) return S.tens(id, max(6, floor(points / W.units[id].cost))) end },
    { name = "one machine", build = function(army, _, points) return { { unit = S.machine_for(army, max(45, points)).id, n = 1 } } end },
    { name = "a proper army", build = function(army, origin, points) return LR.build_force(army, origin, points, {}) end },
  }
  scenario("fight_night", {
    endless = true, relays = false, post = "The ring", keep = "Don't lose the ring.", changes = false, lost = function() return "The enemy held the ring for 20 seconds, and the crowd has gone home." end,
    setup = function(c) W.cards.rules("allied", { n = 0, most = 40, times = 0 }) c.next = 4 end,
    pays = function() return 0 end,
    status = function(c) return ("%d of 40. Next: %s"):format(has(), FOES[c.next or 4].name) end,
    wave = function(c, m) c.shot, c.before = nil, m.fit("allied") end,
    force = function(c, _, n)
      local axis, size = W.side("axis"), W.state.battle.spec.size
      return FOES[c.next].build(axis.army, axis.origin, LR.rules.points(n, size, axis.level) * 0.9)
    end,
    on_soldier_fired = function(c, s) if s.faction == "allied" then c.shot = true end end,
    over = function(c, m, n)
      local pay, why = 2, {}
      if m.fit("allied") <= (c.before or 0) * 0.7 then pay, why[1] = pay + 2, "it was close" end
      if not c.shot then pay, why[#why + 1] = pay + 2, "nobody fired a shot" end
      W.cards.rules("allied", { n = min(40, has() + pay) })
      c.next = S.rng(n < 3 and 2 or #FOES)
      m.say("The crowd pays " .. pay .. (why[1] and ", because " .. table.concat(why, " and ") or ""))
      if has() >= 40 then S.win("You have paid back all 40. You owe the crowd's favourite boss nothing any more.") end
    end,
  })

  scenario("da_fort", {
    waves = 10, ends = false, post = "The fort", keep = "Don't lose the fort.", lost = function() return "The enemy held the fort for 20 seconds and has it back." end,
    enemy = function(army) return army == "orks" and "guard" or nil end,
    setup = function(c, m)
      local p = post(m)
      for i = -2, 2 do if i ~= 0 then LR.raise(m, "wall", p.x + 330, p.y + i * 190, "allied") end end
      c.itch = {}
    end,
    status = function(c, m) return c.charge and "Wreck their camp" or m.own.wave < 10 and "The gates open after wave 10" or nil end,
    every = 0.5,
    -- The itch only ever goes up behind a wall, and a mob that is full of it goes by itself (lua/orks.lua).
    tick = function(c)
      for _, one in ipairs(not c.charge and c.itch and G.all("allied") or {}) do
        if one.kind == "mob" then
          local key = tostring(one.id)
          one.itch = min(100, max(one.itch or 0, (c.itch[key] or 0)) + 0.25)
          c.itch[key] = one.itch >= 100 and 40 or one.itch
        end
      end
    end,
    over = function(c, m, n)
      if n ~= 10 then return end
      c.charge = true
      local x, y = m.free(min(player.endLine - 700, m.along("allied", 0.75)), S.high() / 2, 120)
      m.add_thing({ id = "camp", name = "Their camp", side = "axis", x = x, y = y, health = 500, image = "supplyDepot", destroyed = "supplyDepotDestroyed" })
      m.add("destroy", { id = "camp", side = "allied", things = { "camp" }, text = { "Wreck the enemy's camp outside.", false }, wins = { "Their camp is in pieces, and so is the gate. Nobody is going back behind that wall.", "" } })
      for _, one in ipairs(G.all("allied")) do G.order(one, { x = x, y = y, run = true }) end
      m.say("The gates are open. Everybody charges")
    end,
  })

  scenario("umies_inna_box", {
    waves = 12, post = "The box", keep = "Don't let the enemy get to the prisoners.", lost = function() return "The enemy held the box for 20 seconds and has freed everybody in it." end,
    setup = function(c) c.left = 40 end,
    status = function(c) return c.left .. " of 40 prisoners are left" end,
    every = 1,
    tick = function(c, dt)
      local m = S.run()
      if not m or not c.left then return end
      local p = post(m)
      local theirs, ours = S.count(p.x, p.y, 170, "axis"), S.count(p.x, p.y, 170, "allied")
      if theirs > ours then
        c.free = (c.free or 0) + dt * 0.5
        if c.free >= 1 then c.left, c.free = c.left - 1, 0 end
      end
      if c.left < 20 then S.lose("Fewer than twenty prisoners are left, and the buyer won't make the trip for that.") end
    end,
    on_explosion = function(c, x, y)
      local m = S.run()
      if m and c.left and K.apart(post(m), x, y) < 130 then c.left = c.left - 2 end
    end,
    won = function(c) return ("The buyer is here. He counts the prisoners, counts them again, and pays %d teef."):format(c.left) end,
    ground = function(c)
      local m = S.run()
      if not m or not c.left then return end
      local p = post(m)
      g.setColor(0.3, 0.2, 0.12)
      g.setLineWidth(6)
      g.rectangle("line", p.x - 95, p.y + 55, 190, 110)
      m.crowd(p.x, p.y + 110, c.left)
      g.setLineWidth(1)
    end,
  })

  scenario("grot_hill", {
    waves = 10, relays = false, post = "The camp", keep = "Don't lose the camp.", lost = function() return "The enemy held the camp for 20 seconds. There is nothing left of it for the others to come back to." end,
    spec = function(spec) spec.sides.allied.force, spec.cap = S.tens(S.cheapest(spec.sides.allied.army), 100), 200 end,
    setup = function() W.cards.rules("allied", { n = 0, times = 0 }) end,
    pays = function() return 0 end,
    status = function(_, m) return m.fit("allied") .. " of 100 are left" end,
    won = function(_, m) return ("Everybody is back from the fight, and the camp is still here. The %d who are left get to keep it."):format(m.fit("allied")) end,
  })

  -- For the Tyranids. ----------------------------------------------------------------------------------------------------------------
  local POOL = { tyranids = "The spawning pool", "The field hospital" }
  scenario("the_pool", {
    waves = 20, post = function() return S.by(POOL) end, keep = "Hold the ground round the pool, and bring bodies to it.", lost = function() return "The enemy held the ground here for 20 seconds." end,
    setup = function(c, m)
      c.fed, c.new = { theirs = 0, own = 0, minds = 0 }, 0
      treasure(m, "pool", S.by(POOL), 900, "Protect it. It can't be moved.", S.by({ tyranids = "The spawning pool has been destroyed.", "The field hospital has been destroyed." }))
    end,
    on_soldier_dead = S.falls,
    every = 0.5,
    tick = function(c)
      local m = S.run()
      if not m or not c.fed then return end
      S.haul(c, post(m), 150, function(body)
        c.new = c.new + 1
        local key = body.side == "axis" and "theirs" or "own"
        c.fed[key] = c.fed[key] + 1
        if body.led or body.psyker then c.fed.minds = c.fed.minds + 1 end
      end)
    end,
    status = function(c) return ("%d bodies, %d since the last %s"):format(c.fed.theirs + c.fed.own, c.new, S.by({ tyranids = "birth", "group" })) end,
    over = function(c, m, n)
      if n % 5 ~= 0 or n >= 20 then return end
      local army, p = W.side("allied").army, post(m)
      if S.pack("allied").control == "synapse" then
        local big = S.machine_for(army, 30 + c.new * 5)
        m.park("allied", big.id, K.free(p.x + 170, p.y))
        m.say(big.name .. " climbs out of the pool")
      else
        local id = S.pack("allied").roles.elite
        m.put("allied", { { id, max(2, min(10, floor(c.new / 3))) } }, K.free(p.x + 170, p.y))
        m.say("Everybody who could be patched up is back")
      end
      c.new = 0
    end,
    won = function(c, m)
      if S.pack("allied").control ~= "synapse" then return ("The field hospital is still here. %d people were carried in, and most of them will walk out."):format(c.fed.own + c.fed.theirs) end
      local id = c.fed.minds >= 5 and "maleceptor" or c.fed.theirs >= c.fed.own and "hive_tyrant" or "tervigon"
      m.count("gift", { why = "What you fed the pool", effect = { join = { { id, 1 } } } })
      return "The last one climbs out of the pool: " .. W.muster.item(id).name .. ". It joins your next campaign with this army."
    end,
    sky = S.loads,
  })

  scenario("sleeping_giant", {
    waves = 30, post = function() return S.by({ tyranids = "The sleeping giant", "The dead engine" }) end, keep = "Hold the ground round it until it wakes.", lost = function() return "The enemy held the ground here for 20 seconds, and that was enough for the charges." end,
    setup = function(c, m)
      local all = S.machines(W.side("allied").army)
      c.giant = all[#all].id
      treasure(m, "giant", all[#all].name, 1800, "Protect it. It doesn't heal while it can't move.", S.by({ tyranids = "The giant has been killed in its sleep.", "The engine has been destroyed." }))
    end,
    status = function(c, m) return c.awake and "It is awake" or m.own.wave < 20 and "It wakes after wave 20" or nil end,
    over = function(c, m, n)
      if n ~= 20 then return end
      local t = m.thing("giant")
      c.awake = true
      drop_task(m, "giant")
      t.gone = true
      local v = m.park("allied", c.giant, K.free(t.x + 60, t.y))
      v.health = max(1, v.health * t.health / t.most)
      m.say(S.by({ tyranids = "The giant is awake", "The engine is running" }))
    end,
    won = function() return S.by({ tyranids = "The giant is awake, and it has fought off everybody who came to kill it.", "The engine is running, and it takes you wherever you want to go." }) end,
    ground = function(c)
      local m = S.run()
      local t = m and m.thing("giant")
      if not t or t.gone then return end
      local k = 1 + 0.02 * sin(W.now() * 1.3)
      g.setColor(0.09, 0.07, 0.09)
      g.ellipse("fill", t.x, t.y + 8, 104 * k, 68 * k)
      g.setColor(0.34, 0.28, 0.33)
      g.ellipse("fill", t.x, t.y, 98 * k, 60 * k)
      g.setColor(0.48, 0.41, 0.43)
      for i = -3, 3 do g.ellipse("fill", t.x + i * 25 * k, t.y - 8 + math.abs(i) * 5, 12, 38 - math.abs(i) * 7) end
    end,
  })

  scenario("between_two_fires", {
    middle = false, maps = { "refinery_road", "tank_farm" }, enemy = function() return "guard" end,
    spec = function(spec)
      spec.sides.axis.points = floor(spec.size * 0.6)
      spec.data.second = "orks"
      if spec.sides.allied.army == "guard" then spec.sides.axis.army, spec.sides.axis.origin = "tyranids", nil end
      if spec.sides.allied.army == "orks" then spec.data.second = "tyranids" end
      if not spec.sides.axis.origin then spec.sides.axis.origin = W.modes.skirmish.of("origins", spec.sides.axis.army)[1].id end
    end,
    deal = function(_, o, side, list) if side == "axis" then o.share(list, { { 0.6, from = "objective_c" }, { 0.4, from = "objective_b" } }) end end,
    setup = function(c, m)
      local second, h = W.state.battle.spec.data.second, S.high()
      local x = m.along("allied", 0.55)
      S.second_enemy(c, m, second, W.modes.skirmish.of("origins", second)[1].id, m.size * 0.6, { x, h * 0.7, x + 700, h - 90 })
      c.eaten = 0
      m.add("work", { id = "eat", spots = {}, seconds = 1, need = 60, text = { S.by({ tyranids = "Eat 60 bodies. Stay out of the way, and they will fight each other.", "Search 60 bodies. Stay out of the way, and they will fight each other." }), false },
        wins = { "You have what you came for, and it doesn't matter who holds the refinery now.", "" } })
      m.add("survive", { id = "blaze", side = "axis", seconds = 25 * 60, least = 0, text = { false, "Be done before the refinery burns down." }, wins = { "", "The refinery has burnt down, and the bodies with it." } })
    end,
    on_soldier_dead = S.falls,
    -- Whoever of them is hurt by the player's side is no longer blind to it.
    hurt = function(c, s, amount, source)
      if c.third and source.by and source.by.faction == "allied" and not S.is_third(source.by) and S.is_third(s) then c.angry = true end
      return amount
    end,
    every = 1,
    tick = function(c)
      local m = S.run()
      if not m or not c.third then return end
      S.eat(c, "allied", function(_, s) if not S.is_third(s) then c.eaten = c.eaten + 1 end end)
      m.task("eat").got = c.eaten
      if c.third.with == "allied" and not c.angry then
        for _, s in ipairs(A.all("allied")) do
          if S.is_third(s) then A.near(s.x, s.y, 240, function(o) if not S.is_third(o) and (o.stealth or 0) < 100 then c.angry = true return true end end, "allied") end
        end
      end
      -- When one of the two is beaten, the other comes for you.
      if S.three(c).axis == 0 then c.angry = true end
      if c.angry then S.turn_third(c, "axis") end
      c.next = (c.next or 0) - 1
      if c.next <= 0 then c.next = 4 S.lead_third(c) end
      if S.pack("allied").control == "synapse" then
        local node = false
        for _, s in ipairs(A.all("allied")) do node = node or s.creature and not S.is_third(s) and W.synapse.reach(s) > 0 end
        if not node then S.lose("There is no synapse creature left to lead the swarm.") end
      elseif S.three(c).allied == 0 then S.lose("Nobody in your army can fight any more.") end
    end,
    -- The machine goes where most of the dead lie together.
    targets = function(c, _, side, goal)
      if side ~= "allied" then return end
      local best, most
      for _, p in ipairs(c.fallen or {}) do
        local n = 0
        for _, q in ipairs(c.fallen) do if K.apart(p, q.x, q.y) < 250 then n = n + 1 end end
        n = n - 2 * S.count(p.x, p.y, 500, "axis")
        if not most or n > most then best, most = p, n end
      end
      if best then goal({ id = "eat", x = best.x, y = best.y, r = 120, act = "take", weight = 3, moves = true }) end
    end,
    gone = function(c, m, side) if side == "axis" or c.third and S.three(c).allied > 0 then return false end end,
  })

  -- For any army. --------------------------------------------------------------------------------------------------------------------
  -- Six rooms in two rows of three. A wall has a gap for each door.
  local ROOM, DOOR = { w = 620, h = 520 }, 110
  local function rooms(m)
    local x0, y0, out = m.along("allied", 0.08), S.high() / 2 - ROOM.h, {}
    for i = 0, 5 do
      local x, y = x0 + (i % 3) * ROOM.w, y0 + floor(i / 3) * ROOM.h
      out[i + 1] = { box = { x, y, x + ROOM.w, y + ROOM.h }, x = x + ROOM.w / 2, y = y + ROOM.h / 2, on = i < 4 }
    end
    return out
  end
  local function room_walls(list)
    local out, b = {}, list[1].box
    local x0, y0 = b[1], b[2]
    local x1, y1, t = x0 + 3 * ROOM.w, y0 + 2 * ROOM.h, 14
    -- Four doors to the outside, two on each side, and seven between the rooms.
    for i, x in ipairs({ x0, x0 + ROOM.w, x0 + 2 * ROOM.w, x1 }) do
      for row = 0, 1 do
        local a, y = y0 + row * ROOM.h, y0 + (row + 0.5) * ROOM.h
        out[#out + 1] = { box = { x - t, a, x + t, y - DOOR / 2 } }
        out[#out + 1] = { box = { x - t, y + DOOR / 2, x + t, a + ROOM.h } }
      end
    end
    for i = 0, 2 do
      local a, x = x0 + i * ROOM.w, x0 + (i + 0.5) * ROOM.w
      out[#out + 1] = { box = { a, y0 - t, a + ROOM.w, y0 + t } }
      out[#out + 1] = { box = { a, y1 - t, a + ROOM.w, y1 + t } }
      out[#out + 1] = { box = { a, y0 + ROOM.h - t, x - DOOR / 2, y0 + ROOM.h + t } }
      out[#out + 1] = { box = { x + DOOR / 2, y0 + ROOM.h - t, a + ROOM.w, y0 + ROOM.h + t } }
    end
    return out
  end
  local function room_at(c, x, y) return c.rooms and K.area_at(c.rooms, x, y) end
  scenario("the_hold", {
    waves = 15, relays = false, held = false, maps = { "ships_spine", "boarding_bays" }, post = "The stairs", changes = false,
    pays = function(c)
      local n = 0
      for _, r in ipairs(c.rooms or {}) do if S.run().zone(r.id).owner == "allied" then n = n + 1 end end
      return n
    end,
    setup = function(c, m)
      c.rooms = rooms(m)
      -- What stands where a wall or a door has to be goes.
      local a, z = c.rooms[1].box, c.rooms[6].box
      for _, o in ipairs(QM.Map.occupied()) do
        local b = o[1]
        if o[2] ~= "road" and o[3] and b[3] > a[1] - 60 and b[1] < z[3] + 60 and b[4] > a[2] - 60 and b[2] < z[4] + 60 then QM.Map.remove(o[3]) end
      end
      for i, r in ipairs(c.rooms) do
        r.id = "room" .. i
        m.add_zone({ id = r.id, name = "Room " .. i, at = { box = { r.box[1] + 20, r.box[2] + 20, r.box[3] - 20, r.box[4] - 20 } }, owner = "allied", take = 10 })
      end
      c.walls = room_walls(c.rooms)
      K.block("hold", c.walls)
      local list = A.all("allied")
      for i, s in ipairs(list) do local r = c.rooms[(i % 6) + 1] K.put(s, K.free(r.x + K.either(180), r.y + K.either(140))) end
      m.add("hold", { id = "rooms", zones = { "room1", "room2", "room3", "room4", "room5", "room6" }, grace = 1e9, counts = "rooms", text = { "Still have one of the six rooms after wave 15.", false } })
    end,
    enter = function(c) K.block("hold", c.walls) end,
    stop = function() K.block("hold") end,
    every = 0.1,
    tick = function(c)
      if not c.walls or not S.run() then return end
      K.fence(c.walls)
      for _, r in ipairs(c.rooms) do if S.run().zone(r.id).owner ~= "axis" then return end end
      S.lose("The enemy has all six rooms.")
    end,
    blind = function(c, from, to)
      local r = room_at(c, to.x, to.y)
      return r ~= nil and (not r.on or c.woken) and K.apart(from, to.x, to.y) > 100
    end,
    buttons = {
      { spot = true, label = "Move the power", text = "Lights the room you point at. There is power for four, so the light that has been on for longest goes out.",
        shown = function(c) return not c.woken end,
        valid = function(c, _, t) local r = room_at(c, t.x, t.y) return r ~= nil and not r.on, "Point at a dark room" end,
        press = function(c, _, t)
          local r, oldest = room_at(c, t.x, t.y), nil
          if not r or r.on then return false end
          for _, o in ipairs(c.rooms) do if o.on and (not oldest or (o.since or 0) < (oldest.since or 0)) then oldest = o end end
          oldest.on, r.on, r.since = false, true, W.now()
        end },
      { label = "Wake the frozen", text = "Forty soldiers from an old war wake up two decks down and join you. It takes all of the power for the rest of the battle.",
        shown = function(c) return not c.woken end,
        press = function(c, m)
          if B.room("allied") < 40 then m.say("There are too many people on the field already") return false end
          c.woken = true
          local p = post(m)
          for i = 1, 4 do m.put("allied", { { S.pack("allied").roles.line, 10 } }, K.free(p.x + 60, p.y + (i - 2.5) * 130)) end
          m.say("Forty soldiers are climbing up the stairs, and the lights are out")
        end },
    },
    won = function() return "The hold is quiet, and one of its rooms is still yours." end,
    sky = function(c)
      for _, r in ipairs(c.rooms or {}) do
        if not r.on or c.woken then K.fill(r, { 0, 0, 0.03, 0.62 }) end
      end
      for _, p in ipairs(c.walls or {}) do
        local b = p.box
        g.setColor(0.08, 0.08, 0.09)
        g.rectangle("fill", b[1], b[2], b[3] - b[1], b[4] - b[2])
        g.setColor(0.33, 0.34, 0.36)
        g.rectangle("fill", b[1] + 4, b[2] + 4, b[3] - b[1] - 8, b[4] - b[2] - 8)
      end
    end,
  })

  local LOCK = { r = 260, again = 60, open = 6 }
  scenario("the_long_deck", {
    waves = 15, ends = false, maps = { "anchorage_deck" }, post = "The dock", keep = "Don't lose the dock.", lost = function() return "The enemy held the dock for 20 seconds, and the last ship has turned away." end,
    setup = function(c, m)
      c.locks, c.after = {}, 9 + S.rng(6)
      -- No cover at all.
      for _, o in ipairs(QM.Map.occupied()) do if o[2] ~= "road" and o[3] then QM.Map.remove(o[3]) end end
      for i, at in ipairs({ { 0.16, 0.12 }, { 0.28, 0.88 }, { 0.4, 0.12 }, { 0.52, 0.88 } }) do c.locks[i] = { x = m.along("allied", at[1]), y = S.high() * at[2], r = LOCK.r, ready = 0 } end
    end,
    status = function(c, m)
      if c.ship then return "The ship is loading: " .. S.clock(c.ship - W.now()) end
      return m.own.wave >= 10 and "The last ship can come any time now" or nil
    end,
    over = function(c, m, n)
      if n ~= c.after then return end
      if m.fit("allied") < 20 then return S.lose("The last ship is here, but there aren't twenty people left to load it.") end
      c.ship = W.now() + 120
      m.say("The last ship is here. Loading it takes two minutes")
      LR.launch(m, n + 1)
    end,
    every = 0.25,
    tick = function(c, dt)
      local m = S.run()
      if not m or not c.locks then return end
      for _, l in ipairs(c.locks) do
        if l.till and W.now() >= l.warn and W.now() < l.till then
          -- Everything near it slides out.
          K.everybody(function(s)
            local d = K.apart(l, s.x, s.y)
            if d < l.r then
              s.x, s.y = s.x + (l.x - s.x) / max(d, 1) * 90 * dt, s.y + (l.y - s.y) / max(d, 1) * 90 * dt
              if d < 40 then QM.Damage.kill(s, { kind = "space", sure = true }) end
            end
          end)
        elseif l.ready <= W.now() and S.count(l.x, l.y, l.r, "allied") >= 5 and S.count(l.x, l.y, l.r, "axis") == 0 and S.count(l.x, l.y, 700, "axis") > 0 then
          l.ready, l.warn, l.till = W.now() + LOCK.again + 3, W.now() + 3, W.now() + 3 + LOCK.open
          m.say("The enemy is opening an airlock")
        end
      end
      if c.ship then
        if m.fit("allied") < 20 then S.lose("Fewer than twenty of your people are left, and the ship leaves half empty without them.")
        elseif W.now() >= c.ship then S.win(("The last ship has left, with %d of your people on board."):format(m.fit("allied"))) end
      end
    end,
    buttons = { { spot = true, label = "Open an airlock", text = "Everybody near the airlock you point at is pulled out into space, your own people too. It takes three seconds to open and a minute until it can be opened again.",
      valid = function(c, _, t)
        for _, l in ipairs(c.locks or {}) do if K.apart(l, t.x, t.y) < l.r then return l.ready <= W.now(), "This one isn't ready yet" end end
        return false, "Point at an airlock"
      end,
      press = function(c, _, t)
        for _, l in ipairs(c.locks) do
          if K.apart(l, t.x, t.y) < l.r and l.ready <= W.now() then
            l.ready, l.warn, l.till = W.now() + LOCK.again + 3, W.now() + 3, W.now() + 3 + LOCK.open
            return true
          end
        end
        return false
      end } },
    ground = function(c)
      for _, l in ipairs(c.locks or {}) do
        local open = l.till and W.now() < l.till
        g.setColor(0.02, 0.02, 0.05)
        g.circle("fill", l.x, l.y, 46)
        g.setColor(open and S.RED or l.ready <= W.now() and S.GOLD or S.GREY)
        g.setLineWidth(6)
        g.circle("line", l.x, l.y, 46)
        S.ring(l.x, l.y, l.r, open and S.RED or S.GREY)
        K.label(open and "Airlock open" or l.ready <= W.now() and "Airlock" or "Airlock, " .. S.clock(l.ready - W.now()), l.x, l.y - 80, open and S.RED or S.GOLD)
      end
    end,
  })
end
