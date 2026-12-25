-- The thirty-two Standing Orders: battles with one unusual rule each, and a medal for winning one. What a rule can say is at the top of
-- special.lua. The numbers are the design's; those it leaves open stand in T.
local W = MnB40k
local A, G, B = W.army, W.groups, W.battle
local LR = require("mud_and_blood_40000/modes/last_redoubt")
local ceil, floor, max, min, sin, cos, sqrt, abs = math.ceil, math.floor, math.max, math.min, math.sin, math.cos, math.sqrt, math.abs
local g = love.graphics

local T = {
  haze = 200,                                           -- how far anybody sees in White Ash
  drains = { behind = { 160, 900 }, every = 14, n = 2 },     -- Underfoot: how far behind the front they open, how often they send somebody, and how many
  hill = { need = 120, every = 60, warn = 8, shells = 5 },
  chairs = { every = 60, shown = 20, r = 230, hurts = 2, moves = 10 },
  potato = { hurts = 3, ground = 30, reach = 80 },
  walls = { every = 60, step = 1 / 20, late = 10 },
  mile = { near = 100, wakes = 4 },
  break_ = { minutes = 8, strip = 130, lanes = 8 },
  field = { mines = 150, wounded = 30, minutes = 15 },
  time = { clock = 600, kill = 3, leader = 30, need = 1800, every = 60 },
  census = { minutes = 6 },
}

return function(M, S)
  local K = S.kit
  local function order(id, def) return M.rule("standing_orders", id, def) end
  local function survived(n) return function() return ("You survived all %d waves."):format(n) end end
  local function high() return S.high() end
  local function has(side) return (W.cards.has(side)) end
  local function people(side)
    local out = {}
    for _, s in ipairs(A.all(side)) do if not s.wh.ride then out[#out + 1] = s end end
    return out
  end
  --- The player's leader: whoever leads and is worth most.
  local function leader(side) return K.leader(side) end
  local function kill_off(m, text) return m.add("work", { id = "goal", spots = {}, seconds = 1, need = false, text = { text, false } }) end

  order("white_ash", {
    waves = 20, won = survived(20),
    wave = function(c, m, n)
      c.ash = n % 4 == 0 or nil
      if c.ash then m.say("Ash is falling") end
      if LR.relays(m) < 3 then return S.lose("You lost a relay and didn't take it back before the next wave came.") end
    end,
    over = function(c) c.ash = nil end,
    every = 0.5,
    tick = function(c)
      local m = S.run()
      if m and m.own.phase then c.lost = 3 - LR.relays(m) end
    end,
    status = function(c) return (c.lost or 0) > 0 and "Take back the relay in time" or c.ash and "Ash is falling" or nil end,
    blind = function(c, from, to) return c.ash and K.apart(from, to.x, to.y) > T.haze end,
    screen = function(c, w, h) if c.ash then K.weather({ n = 170, size = 4, vx = 24, vy = 70, color = { 0.82, 0.8, 0.78 }, veil = 0.3 }, 1, w, h) end end,
  })

  order("twelve_who_cant", {
    middle = false,
    setup = function(c, m)
      c.groups = {}
      local all, unit = {}, S.cheapest(W.side("allied").army)
      for i = 1, 3 do
        local ids, group = m.put("allied", { { unit, 4 } }, m.free(m.along("allied", 0.03), high() * (i / 4)))
        for _, id in ipairs(ids) do
          local s = A.by_id(id)
          s.wh.uncounted, s.wh.helpless, s.name = true, true, "One of the twelve"
          all[#all + 1] = id
        end
        G.fire(group, "hold")
        c.groups[i] = { id = group.id, ids = ids }
      end
      c.twelve = all
      m.add("reach", { id = "over", place = "far", who = all, need = 8, leaves = true, text = { "Get eight of the twelve over the far edge of the map. A group only walks while one of your soldiers is with it.", false },
        wins = { "Eight of them are across.", "" }, loses = { "", "Too few of the twelve are left to get eight of them across." } })
    end,
    aim = function(_, s) if s.wh and s.wh.helpless then return false end end,
    every = 0.5,
    tick = function(c)
      for _, one in ipairs(c.groups or {}) do
        local men, group = {}, nil
        for _, id in ipairs(one.ids) do
          local s = A.by_id(id)
          if s and A.fit(s) then men[#men + 1], group = s, G.of(s) end
        end
        if group then
          group.hand = nil
          local x, y, with = men[1].x, men[1].y, false
          A.near(x, y, 170, function(s) with = with or not s.wh.helpless return with end, "allied")
          group.still = nil
          if with then G.order(group, { x = player.endLine + 90, y = y }) else G.stop(group) end
          group.still = W.now() + 1
        end
      end
    end,
    gone = function(_, m, side) if side == "axis" then return false end end,
    sky = function(c) for _, id in ipairs(c.twelve or {}) do local s = A.by_id(id) if s and A.fit(s) then K.label("Can't fight", s.x, s.y - 44, S.GOLD) end end end,
  })

  -- Guns that shoot for whoever sits in them: three wrecks.
  order("salvage_rights", {
    waves = 12, ends = false,
    setup = function(c, m)
      c.tanks = {}
      for i, at in ipairs({ { 0.2, 0.5 }, { 0.36, 0.25 }, { 0.36, 0.75 } }) do
        local x, y = m.free(m.along("allied", at[1]), high() * at[2], 90)
        c.tanks[i] = { x = x, y = y, a = 0, wait = 0, got = 0 }
      end
    end,
    every = 0.25,
    tick = function(c, dt)
      for i, t in ipairs(c.tanks or {}) do
        local ours, theirs = S.count(t.x, t.y, 85, "allied"), S.count(t.x, t.y, 85, "axis")
        local side = ours > 0 and theirs == 0 and "allied" or theirs > 0 and ours == 0 and "axis" or nil
        if t.side and t.side ~= side then t.side, t.got = nil, 0 end
        if side and side == t.by then t.got = t.got + dt else t.by, t.got = side, 0 end
        if side and t.got >= 8 and not t.side then
          t.side = side
          if side == "allied" then S.run().say("The gun of tank " .. i .. " works for you") else S.run().say("The enemy is in tank " .. i) end
        end
        if t.side then
          t.wait = t.wait - dt
          local best, near
          A.near(t.x, t.y, 620, function(s, d) if (not near or d < near) and s.flagged > 0 then best, near = s, d end end, W.other(t.side))
          if best then
            t.a = math.atan2(best.y - t.y, best.x - t.x)
            if t.wait <= 0 then
              t.wait = 2.2
              local hit = S.rng(100) <= 60
              W.shots.shot("wh_heavy_bolter", t.x + cos(t.a) * 70, t.y + sin(t.a) * 70, best, hit)
              if hit then A.hurt(best, 45 + S.rng(30), { kind = "shot", pen = 2 }) end
            end
          end
        end
      end
    end,
    status = function(c) local n = 0 for _, t in ipairs(c.tanks or {}) do if t.side == "allied" then n = n + 1 end end return n .. " of 3 tanks are yours" end,
    over = function(c, m, n)
      if n < 12 then return end
      for _, t in ipairs(c.tanks) do if t.side ~= "allied" then return S.lose("You didn't have all three tanks after wave 12.") end end
      S.win("You had all three tanks at the end of wave 12.")
    end,
    ground = function(c)
      for i, t in ipairs(c.tanks or {}) do
        g.push()
        g.translate(t.x, t.y)
        g.rotate(i * 0.7)
        g.setColor(0.07, 0.07, 0.07)
        g.rectangle("fill", -62, -40, 124, 80, 5)
        g.setColor(0.24, 0.2, 0.17)
        g.rectangle("fill", -56, -26, 112, 52)
        g.setColor(0.13, 0.12, 0.11)
        for k = -5, 4 do g.rectangle("fill", k * 11, -38, 7, 11) g.rectangle("fill", k * 11, 27, 7, 11) end
        g.pop()
        g.setLineWidth(11)
        g.setColor(0.1, 0.1, 0.1)
        g.line(t.x, t.y, t.x + cos(t.a) * 74, t.y + sin(t.a) * 74)
        g.setColor(0.33, 0.27, 0.22)
        g.circle("fill", t.x, t.y, 24, 8)
        local col = t.side == "allied" and S.BLUE or t.side == "axis" and W.colours.axis or S.GREY
        S.ring(t.x, t.y, 85, col, t.side and 1 or t.got / 8)
        K.label("Tank " .. i, t.x, t.y - 112, col)
      end
    end,
  })

  order("dead_air", { waves = 15, won = survived(15), spec = function(spec) spec.sides.allied.cards = {} end })

  local SEAL = 8
  order("underfoot", {
    waves = 12, ends = false,
    setup = function(c) c.drains, c.sealed = {}, 0 end,
    wave = function(c, m)
      for _ = 1, 2 do
        local z = m.zone("post")
        local x, y = K.free(max(140, z.x + T.drains.behind[1] - S.rng(T.drains.behind[2])), 120 + S.rng(high() - 240))
        c.drains[#c.drains + 1] = { x = x, y = y, next = W.now() + 8 }
      end
      m.say("Two drains are opening behind you")
    end,
    every = 0.5,
    tick = function(c, dt)
      local m = S.run()
      if not m or not c.drains then return end
      for i = #c.drains, 1, -1 do
        local d = c.drains[i]
        if d.shut or S.work(c, "drain" .. floor(d.x) .. "/" .. floor(d.y), d.x, d.y, "allied", SEAL, dt, 60) then
          table.remove(c.drains, i)
          c.sealed = c.sealed + 1
          m.say(c.sealed >= 4 and "Four drains are sealed" or "A drain is sealed")
        elseif W.now() >= d.next and m.own.phase == "wave" and B.room("axis") > 4 then
          d.next = W.now() + T.drains.every
          m.put("axis", { { S.pack("axis").roles.line, T.drains.n } }, d.x, d.y)
        end
      end
    end,
    on_explosion = function(c, x, y) for _, d in ipairs(c.drains or {}) do if W.now() > d.next - 8 and K.apart(d, x, y) < 110 then d.shut = true end end end,
    status = function(c) return ("%d of 4 drains sealed, %d open"):format(min(4, c.sealed or 0), #(c.drains or {})) end,
    over = function(c, _, n)
      if n < 12 then return end
      if c.sealed >= 4 then S.win("You survived 12 waves and sealed " .. c.sealed .. " drains.") else S.lose("You survived 12 waves, but fewer than four drains are sealed.") end
    end,
    ground = function(c)
      for _, d in ipairs(c.drains or {}) do
        g.setColor(0.03, 0.03, 0.03)
        g.circle("fill", d.x, d.y, 30)
        g.setColor(0.4, 0.4, 0.42)
        g.setLineWidth(5)
        g.circle("line", d.x, d.y, 31)
        for i = -2, 2 do g.line(d.x + i * 11, d.y - 24, d.x + i * 11, d.y + 24) end
        S.spot(c, "drain" .. floor(d.x) .. "/" .. floor(d.y), d, W.now() < d.next and #(c.drains) > 0 and "Drain" or "Open drain", 60, SEAL, S.RED)
      end
    end,
  })

  order("iron_orchard", {
    waves = 20, ends = false, relay = "Bunker", keep = "Don't lose the command post.",
    setup = function(_, m)
      for i = 1, 3 do local z = m.zone("relay" .. i) for k = 0, 2 do LR.raise(m, k == 1 and "wall" or "bags", z.x + (k == 1 and 95 or 0), z.y + (k - 1) * 110, "allied") end end
    end,
    every = 0.5,
    tick = function()
      local m = S.run()
      for i = 1, 3 do
        local z = m and m.zone("relay" .. i)
        if z and z.owner == "axis" and not z.dead then
          z.dead, z.locked, z.note = true, true, "blown up"
          createExplosion(W.id("card_mine"), z.x, z.y)
          K.crush({ x = z.x, y = z.y, r = 120 }, 90, 120, "blast")
          m.say("A bunker has been blown up")
          if LR.relays(m) == 0 then S.lose("All three bunkers are gone.") end
        end
      end
    end,
    status = function(_, m) return LR.relays(m) .. " of 3 bunkers are left" end,
    over = function(_, m, n) if n >= 20 then S.win(("Twenty waves, and you still have %d of the three bunkers."):format(LR.relays(m))) end end,
  })

  order("the_cost_of_height", {
    middle = false, maps = { "relay_hill", "glacier_steps", "hive_stair" },
    setup = function(c, m)
      m.add_zone({ id = "hill", name = "The hill", at = "second", take = 1 })
      c.time, c.next = { allied = 0, axis = 0 }, W.now() + T.hill.every
      m.add("hold", { id = "hill", zones = { "hill" }, grace = 1e9, counts = "hills", text = { "Be up on the hill for 120 seconds in all, without an enemy there. It is shelled every minute.", false } })
    end,
    every = 0.5,
    tick = function(c, dt)
      local m = S.run()
      local z = m and c.time and m.zone("hill")
      if not z then return end
      for _, side in ipairs(K.SIDES) do
        if z.n[side] > 0 and z.n[W.other(side)] == 0 then
          c.time[side] = c.time[side] + dt
          if c.time[side] >= T.hill.need then
            if side == "allied" then return S.win("You have held the hill for 120 seconds.") end
            return S.lose("The enemy has held the hill for 120 seconds.")
          end
        end
      end
      if W.now() >= c.next then
        c.next, c.warn = W.now() + T.hill.every, nil
        for _ = 1, T.hill.shells do createExplosion(W.id("card_mine"), z.x + K.either(z.r or 150), z.y + K.either(z.r or 150)) end
      elseif W.now() >= c.next - T.hill.warn and not c.warn then
        c.warn = true
        m.say("Shells are on their way to the hill")
      end
    end,
    screen = function(c, w)
      if not c.time then return end
      K.clock(("You %s, the enemy %s. Shells in"):format(S.clock(c.time.allied), S.clock(c.time.axis)), c.next - W.now(), w)
    end,
  })

  order("unsealed", {
    waves = 15, won = survived(15), hidden = true, brings = 0.5,
    spec = function(spec, random)
      local Sk = W.modes.skirmish
      local armies, axis = Sk.armies(), spec.sides.axis
      axis.army = armies[random(#armies)].id
      local from = Sk.of("origins", axis.army)
      axis.origin = from[random(#from)].id
    end,
  })

  -- Rounds as in Empty Racks (lua/conditions/loot.lua): with none left he doesn't fire. A creature's count stands with its group.
  local SHOTS = 6
  order("one_magazine", {
    on_soldier_in = function(_, s) if s.faction == "allied" and not s.creature and (s.weapon.maxAmmo or 0) > 0 then s.wh.rounds = s.weapon.maxAmmo end end,
    setup = function() for _, s in ipairs(people("allied")) do if not s.creature and (s.weapon.maxAmmo or 0) > 0 then s.wh.rounds = s.weapon.maxAmmo end end end,
    aim = function(_, s) if s.wh and s.faction == "allied" and s.wh.rounds and s.wh.rounds <= 0 then return false end end,
    on_soldier_fired = function(_, s)
      if s.faction ~= "allied" or not s.wh then return end
      if s.creature then
        local group = G.of(s)
        if group then group.shots = (group.shots or SHOTS * #group.members) - 1 end
      elseif s.wh.rounds then
        s.wh.rounds = s.wh.rounds - 1
        if s.wh.rounds == 0 then floatyText(s, "Out of ammunition") end
      end
    end,
    on_soldier_dead = function(c, s)
      if s.creature or s.faction == "axis" then S.falls(c, s) end
      if s.faction == "axis" and not s.creature then c.fallen[#c.fallen].rounds = max(4, s.weapon.ammo or 0) end
    end,
    every = 0.5,
    tick = function(c)
      for _, s in ipairs(people("allied")) do
        if s.wh.rounds and s.wh.rounds < s.weapon.maxAmmo then
          for i, p in ipairs(c.fallen or {}) do
            if (p.rounds or p.side == "axis") and K.apart(s, p.x, p.y) < 50 then
              s.wh.rounds = min(s.weapon.maxAmmo, s.wh.rounds + (p.rounds or 6))
              table.remove(c.fallen, i)
              floatyText(s, "Ammunition")
              break
            end
          end
        end
      end
      for _, group in ipairs(G.all("allied")) do
        if group.shots and group.shots <= 0 then
          if not group.dry then group.dry = true S.run().say("A brood has to eat before it can shoot again") end
          G.fire(group, "hold")
        end
      end
      S.eat(c, "allied", function(_, s)
        local group = s.creature and G.of(s)
        if not group or not group.shots then return end
        group.shots = max(0, group.shots) + SHOTS
        if group.dry then group.dry = nil G.fire(group, "will") end
      end)
    end,
    ground = function(c)
      for _, p in ipairs(c.fallen or {}) do
        if p.side == "axis" then g.setColor(0.95, 0.8, 0.35, 0.8) g.rectangle("fill", p.x - 5, p.y - 5, 10, 7) end
      end
    end,
  })

  -- The first building that the line from one spot to another goes through, but for the one he is in himself.
  local function between(list, s, t)
    for i = 1, 12 do
      local x, y = s.x + (t.x - s.x) * i / 12, s.y + (t.y - s.y) * i / 12
      for _, b in ipairs(list) do if K.inside(b, x, y) and not K.inside(b, s.x, s.y) then return b end end
    end
  end
  local standing, looked = {}, -1
  order("paper_walls", {
    maps = { "hab_ruins", "customs_sheds", "silo_row", "cathedral_close" },
    enter = function() looked = -1 end,
    setup = function(c, m)
      S.houses(9)
      c.half = ceil(m.brought("allied") / 2)
    end,
    on_soldier_fired = function(c, s, target)
      if W.now() - looked > 1 or looked < 0 then standing, looked = S.buildings(), W.now() end
      local b = between(standing, s, target)
      if b then S.collapse(b, 45) looked = -1 c.fallen = (c.fallen or 0) + 1 end
    end,
    on_explosion = function(c, x, y)
      for _, b in ipairs(S.buildings()) do if K.off_by(b, x, y) < 90 then S.collapse(b, 45) looked = -1 c.fallen = (c.fallen or 0) + 1 end end
    end,
    every = 1,
    tick = function(c)
      local m = S.run()
      if m and c.half and m.fit("allied") + m.waiting("allied") < c.half then S.lose("More than half of your force is down.") end
    end,
  })

  order("the_quiet_mile", {
    middle = false,
    deal = function(_, o, side, list) if side == "axis" then for i, e in ipairs(list) do local a = 0.12 + 0.72 * (i - 1) / max(1, #list) e.from = { "road", a, a + 0.08 } end end end,
    spec = function(spec) spec.sides.axis.machine = false spec.sides.allied.cards = {} end,
    setup = function(c, m)
      c.woken = {}
      for i, group in ipairs(G.all("axis")) do
        for _, s in ipairs(G.men(group)) do s.y = K.on_map(high() * (((i * 0.38) % 0.8) + 0.1) + K.either(90)) s.targety = s.y end
        K.sleep(group)
      end
      for _, group in ipairs(G.all("allied")) do G.fire(group, "hold") end
      m.add("reach", { id = "over", place = "far", need = ceil(m.brought("allied") / 2), leaves = true, text = { "Get half of your force over the far edge of the map before anybody fires. Whoever runs past a sleeping enemy wakes him.", false },
        wins = { "Half of your force is across, and nobody heard a thing.", "" }, loses = { "", "Too few of your people are left to get half of them across." } })
    end,
    aim = function(_, s) if s.wh and s.wh.group and K.asleep(s) then return false end end,
    on_soldier_fired = function(_, s)
      S.lose(s.faction == "allied" and "One of your soldiers fired, and now everybody is awake." or "One of them woke up and fired, and now everybody is awake.")
    end,
    on_explosion = function() S.lose("There was an explosion, and now everybody is awake.") end,
    every = 0.25,
    tick = function(c)
      if not c.woken then return end
      for _, s in ipairs(people("allied")) do
        local group = G.of(s)
        -- Only orders to run make anybody run: on the march a group keeps to a walk.
        local runs = s.moving == 1 and (not group or not group.order or group.order.run)
        if runs then A.near(s.x, s.y, T.mile.near, function(o) if not c.woken[tostring(o.id)] then c.woken[tostring(o.id)] = W.now() + T.mile.wakes floatyText(o, "Waking up") end end, "axis") end
      end
      for id, at in pairs(c.woken) do
        local o = A.by_id(tonumber(id))
        if o and A.fit(o) and W.now() >= at then return S.lose("One of them woke up and gave the alarm.") end
      end
    end,
    gone = function(_, _, side) if side == "axis" then return false end end,
    sky = function() for _, group in ipairs(G.all("axis")) do local x, y = G.centre(group) if x then K.label("Asleep", x, y - 60, S.GREY) end end end,
  })

  order("musical_chairs", {
    middle = false,
    setup = function(c, m)
      local x, y = m.free(player.endLine * 0.5, high() / 2, 60)
      c.at, c.moves, c.next = { x = x, y = y }, 0, W.now() + T.chairs.every + 30
      c.from = W.now() + 30
      m.add("work", { id = "chairs", spots = {}, seconds = 1, need = T.chairs.moves, text = { "Stay in the safe spot, and survive ten moves. Everybody outside loses two health a second.", false }, wins = { "The music has stopped ten times, and you are still there.", "" } })
    end,
    every = 0.5,
    tick = function(c, dt)
      local m = S.run()
      if not m or not c.at then return end
      if not c.to and W.now() >= c.next - T.chairs.shown then
        local far = 700 + S.rng(500)
        c.to = {}
        c.to.x, c.to.y = m.free(max(500, min(player.endLine - 500, c.at.x + (S.rng(2) == 1 and -far or far))), 260 + S.rng(high() - 520), 60)
        m.say("The next safe spot is marked")
      end
      if W.now() >= c.next then
        c.at, c.to, c.next, c.moves = c.to, nil, c.next + T.chairs.every, c.moves + 1
        m.task("chairs").got = c.moves
      end
      if W.now() < c.from then return end
      K.everybody(function(s) if K.apart(s, c.at.x, c.at.y) > T.chairs.r then K.harm(s, T.chairs.hurts * dt, "music") end end)
      K.cars(function(v) if K.apart(v, c.at.x, c.at.y) > T.chairs.r then W.vehicles.hurt(v, T.chairs.hurts * dt, { kind = "music", pen = 3, paced = true, x = v.x, y = v.y }) end end)
    end,
    targets = function(c, _, side, goal) local p = c.to or c.at if p then goal({ id = "chair" .. floor(p.x), x = p.x, y = p.y, r = T.chairs.r - 60, act = "take", weight = 3 }) end end,
    gone = function(_, _, side) if side == "axis" then return false end end,
    ground = function(c)
      if c.at then S.ring(c.at.x, c.at.y, T.chairs.r, S.BLUE) K.label("Safe", c.at.x, c.at.y - T.chairs.r - 24, S.BLUE) end
      if c.to then S.ring(c.to.x, c.to.y, T.chairs.r, S.GOLD) K.label("Next", c.to.x, c.to.y - T.chairs.r - 24, S.GOLD) end
    end,
    screen = function(c, w) if c.next then K.clock(("Move %d of 10 in"):format(min(10, c.moves + 1)), c.next - W.now(), w) end end,
  })

  order("your_own_medicine", {
    spec = function(spec)
      local ours, axis = spec.sides.allied, spec.sides.axis
      axis.army, axis.origin, axis.cards, axis.force = ours.army, ours.origin, { unpack(ours.cards) }, {}
      for i, e in ipairs(ours.force) do
        axis.force[i] = {}
        for k, v in pairs(e) do axis.force[i][k] = v end
      end
    end,
  })

  order("leader_of_one", {
    spec = function(spec) spec.sides.allied.machine = true end,
    setup = function(c, m)
      local s = leader("allied")
      if not s then return S.lose("Nobody in your force can lead it.") end
      local old = G.of(s)
      if old and #old.members > 1 then
        local kind = old.kind
        G.leave(s)
        old = G.make("allied", kind == "section" and "solo" or kind, s)
      end
      c.leader, c.group = s.id, old and old.id
      m.add("survive", { id = "leader", who = { s.id }, seconds = 1e6, least = 1, text = { "Keep your leader alive. He is the only one who does what you tell him.", false }, loses = { "", "Your leader is dead, and nobody else does what you tell him." } })
    end,
    every = 0,
    tick = function(c)
      if not c.group then return end
      for _, group in ipairs(G.all("allied")) do
        if group.id == c.group then group.hand = true elseif group.hand then group.hand, group.order = nil, nil end
      end
    end,
  })

  order("shared_lunch", {
    setup = function(c)
      c.pool = 40
      for _, side in ipairs(K.SIDES) do W.cards.rules(side, { n = 40, most = 40, times = 0 }) end
    end,
    every = 0,
    tick = function(c)
      if not c.pool then return end
      local left = has("allied") + has("axis") - c.pool
      if left == c.pool then return end
      c.pool = max(0, left)
      for _, side in ipairs(K.SIDES) do W.cards.rules(side, { n = c.pool }) end
    end,
    screen = function(c, w) if c.pool then K.label(("Left for both sides: %d of 40"):format(floor(c.pool)), w / 2, 84, S.GOLD) end end,
  })

  order("last_bullet_first", {
    setup = function(c)
      local best
      for _, id in ipairs(W.side("allied").cards or {}) do
        local row = W.data("cards")[id]
        if row and W.cards.card(id) and W.cards.card(id).aim ~= "line" and (not best or (row.price or 0) > (best.price or 0)) then best = row end
      end
      c.card, c.at = best and best.id, W.now() + 10
      local x, y = K.middle("allied")
      c.x, c.y = x, y
      if best then S.run().say("The enemy is about to play " .. best.name .. " against you") end
    end,
    every = 0.25,
    tick = function(c)
      if not c.card or W.now() < c.at then return end
      local had = has("axis")
      W.cards.rules("axis", { n = 99 })
      local brings = W.cards.card(c.card).brings
      local at = brings and { x = min(player.endLine - 400, c.x + 900), y = c.y } or c
      local ok, why = W.cards.play("axis", c.card, at.x, at.y)
      if not ok then W.log("Last Bullet First: %s wasn't played: %s", c.card, tostring(why)) end
      W.cards.rules("axis", { n = had })
      c.played, c.card = ok and c.card or false, nil
    end,
    ground = function(c)
      if c.card and not W.cards.card(c.card).brings then S.ring(c.x, c.y, 260, S.RED) K.label("Get out of here: " .. S.clock(c.at - W.now()), c.x, c.y - 290, S.RED) end
    end,
  })

  order("hot_potato", {
    middle = false,
    setup = function(c, m)
      local x, y = m.free(m.along("allied", 0.05), high() / 2)
      c.lies = 0
      m.add_item({ id = "potato", name = "The object", x = x, y = y })
      m.add("carry", { id = "potato", items = { "potato" }, place = "far", text = { "Get the object over the far edge of the map. Whoever carries it loses three health a second.", false }, wins = { "The object is across, and it still works.", "" } })
    end,
    every = 0.5,
    tick = function(c, dt)
      local m = S.run()
      local t = m and m.item("potato")
      if not t then return end
      local s = t.by and A.by_id(t.by)
      if s then
        c.lies = 0
        K.harm(s, T.potato.hurts * dt, "potato")
      elseif not t.home then
        c.lies = (c.lies or 0) + dt
        if c.lies >= T.potato.ground then S.lose("The object lay on the ground for 30 seconds, and now it is ruined.") end
      end
    end,
    buttons = { { label = "Pass it on", text = "Whoever carries the object hands it to the healthiest soldier standing next to him.",
      shown = function(_, m) return m.item("potato") ~= nil and m.item("potato").by ~= nil and m.item("potato").side == "allied" end,
      press = function(_, m)
        local t = m.item("potato")
        local s, best = A.by_id(t.by), nil
        A.near(s.x, s.y, T.potato.reach, function(o) if o ~= s and (not best or o.health > best.health) then best = o end end, "allied")
        if not best then m.say("Nobody is standing next to him") return false end
        t.by = best.id
        floatyText(best, "I've got it")
      end } },
    gone = function(_, _, side) if side == "axis" then return false end end,
    screen = function(c, w) if (c.lies or 0) > 0 then K.clock("The object is on the ground. It is ruined in", T.potato.ground - c.lies, w) end end,
  })

  order("the_wall_comes_closer", {
    middle = false,
    setup = function(c, m)
      c.steps, c.next = 0, W.now() + T.walls.every
      kill_off(m, "Be the last side left. Both ends of the map are coming closer, and whoever is outside dies after ten seconds.")
    end,
    every = 1,
    tick = function(c, dt)
      if not c.steps then return end
      if W.now() >= c.next and c.steps < 9 then
        c.steps, c.next = c.steps + 1, W.now() + T.walls.every
        S.run().say("Both ends of the map have come closer")
      end
      local x0, x1 = player.endLine * c.steps * T.walls.step, player.endLine * (1 - c.steps * T.walls.step)
      if c.steps == 0 then return end
      local function late(s)
        if s.x >= x0 and s.x <= x1 then s.wh.outside = nil return false end
        s.wh.outside = (s.wh.outside or 0) + dt
        return s.wh.outside >= T.walls.late
      end
      K.everybody(function(s) if late(s) then QM.Damage.kill(s, { kind = "wall", sure = true }) end end)
      K.cars(function(v) if late(v) then W.vehicles.hurt(v, 1e5, { kind = "wall", pen = 3, x = v.x, y = v.y }) end end)
    end,
    targets = function(c, _, _, goal) goal({ id = "inside", x = player.endLine / 2, y = high() / 2, r = max(300, player.endLine * (0.5 - (c.steps or 0) * T.walls.step) * 0.6), act = "stand", weight = 2 }) end,
    sky = function(c)
      if not c.steps or c.steps == 0 then return end
      local x0, x1 = player.endLine * c.steps * T.walls.step, player.endLine * (1 - c.steps * T.walls.step)
      g.setColor(0.35, 0.04, 0.03, 0.45)
      g.rectangle("fill", -900, 0, 900 + x0, high())
      g.rectangle("fill", x1, 0, 1800, high())
      g.setColor(1, 0.4, 0.3)
      g.setLineWidth(6)
      g.line(x0, 0, x0, high())
      g.line(x1, 0, x1, high())
    end,
    screen = function(c, w) if c.next and c.steps < 9 then K.clock("The ends of the map come closer in", c.next - W.now(), w) end end,
    won = function() return "You are the last side left, on what is left of the map." end,
  })

  order("blind_date", {
    given = true,
    spec = function(spec, random)
      local ours, names = spec.sides.allied, {}
      for id in pairs(W.armies[ours.army].muster.templates) do names[#names + 1] = id end
      table.sort(names)
      ours.force = W.muster.build(ours.army, ours.origin, spec.size, names[random(#names)], random, {})
    end,
    setup = function(c) c.met = {} for i, group in ipairs(G.all("allied")) do group.unknown = i end end,
    on_group_in = function(c, group) if c.met and group.side == "allied" and not group.unknown then group.unknown = #G.all("allied") end end,
    every = 0.5,
    tick = function()
      for _, group in ipairs(G.all("allied")) do
        for _, s in ipairs(group.unknown and G.men(group) or {}) do
          A.near(s.x, s.y, 700, function(o) if o.flagged > 0 and los3(s, o) then group.unknown = nil return true end end, "axis")
          if not group.unknown then
            floatyText(s, "There they are")
            break
          end
        end
      end
    end,
    sky = function()
      for _, group in ipairs(G.all("allied")) do
        for _, s in ipairs(group.unknown and G.men(group) or {}) do
          g.setColor(0.1, 0.12, 0.13)
          g.circle("fill", s.x, s.y, s.weapon and 34 or 90)
          K.label(tostring(group.unknown), s.x, s.y - 9, S.GOLD)
        end
      end
    end,
  })

  -- Both armies change sides: everything that says whose somebody is.
  local function swap()
    local st, b = W.state, W.state.battle
    local function other(side) return side == "allied" and "axis" or side == "axis" and "allied" or side end
    for _, group in ipairs(G.all()) do group.side, group.order, group.hand, group.still = other(group.side), nil, nil, nil end
    for _, s in ipairs(player.deployedTroops) do if s.wh and s.wh.unit then S.turn_soldier(s, other(s.faction)) end end
    for _, v in ipairs(player.deployedVehicles) do if W.vehicles.unit(v) then v.faction = other(v.faction) end end
    st.sides.allied, st.sides.axis = st.sides.axis, st.sides.allied
    if st.cards then st.cards.allied, st.cards.axis = st.cards.axis, st.cards.allied end
    if st.director then st.director.allied, st.director.axis = nil, nil end
    b.queue.allied, b.queue.axis = b.queue.axis, b.queue.allied
    for _, p in ipairs(b.people) do p.side = other(p.side) end
  end
  local function worth(side)
    local n = 0
    for _, s in ipairs(A.all(side)) do n = n + (A.unit(s) and A.unit(s).cost or 0) end
    for _, v in ipairs(player.deployedVehicles) do if v.faction == side and v.dead ~= 1 and W.vehicles.unit(v) then n = n + (W.vehicles.unit(v).cost or 0) end end
    for _, w in ipairs(W.state.battle.queue[side]) do n = n + W.muster.points({ w.entry }) end
    return n
  end
  order("two_flags", {
    middle = false,
    setup = function(c, m)
      c.start, c.next, c.turns = { allied = max(1, worth("allied")), axis = max(1, worth("axis")) }, W.now() + 60, 0
      kill_off(m, "You change sides every minute. After twelve minutes both armies have to have lost a third, and what is left has to be about the same.")
    end,
    every = 0.5,
    tick = function(c)
      if not c.start or W.now() < c.next then return end
      c.turns, c.next = c.turns + 1, W.now() + 60
      swap()
      c.start.allied, c.start.axis = c.start.axis, c.start.allied
      if c.turns < 12 then return S.run().say("You command the " .. S.pack("allied").name .. " now") end
      -- After twelve changes everybody is back where he began.
      local a, b = worth("allied"), worth("axis")
      local lost = a <= c.start.allied * 2 / 3 and b <= c.start.axis * 2 / 3
      if lost and abs(a - b) <= 0.1 * max(a, b) then S.win(("Both armies have bled, and nobody is ahead: %d points against %d."):format(a, b))
      else S.lose(lost and ("One army came out ahead: %d points against %d."):format(a, b) or "One of the armies hasn't lost a third of its points.") end
    end,
    gone = function() return false end,
    screen = function(c, w)
      if not c.start then return end
      K.clock("You change sides in", c.next - W.now(), w)
      K.label(("Left: %d%% of yours, %d%% of the others"):format(100 * worth("allied") / c.start.allied, 100 * worth("axis") / c.start.axis), w / 2, 84, S.GOLD)
    end,
  })

  K.buff("slow_boat", { name = "Half speed", move_bonus = -50 })
  order("slow_boat", {
    hold = function() return "slow_boat" end,
    every = 1,
    tick = function() K.cars(function(v, def) if not v.wh.slow then v.wh.slow, v.speed = true, (v.speed or def.speed) / 2 end end) end,
  })

  order("fifty_grots", {
    middle = false, given = true,
    spec = function(spec)
      local ours, axis = spec.sides.allied, spec.sides.axis
      ours.force, ours.cards = S.tens(S.cheapest(ours.army), 50), {}
      axis.points = 300
      local boss = W.armies[axis.army].roles.leader
      local cost = W.units[boss].cost
      axis.force = W.muster.build(axis.army, axis.origin, 300 - cost, W.modes.skirmish.of("templates", axis.army)[1].id, function() return 1 end, { vehicles = 0 })
      table.insert(axis.force, 1, { unit = boss, n = 1, levels = { 3 }, tag = "target" })
    end,
    setup = function(_, m)
      local s = K.men("target")[1] or leader("axis")
      if not s then return S.win("Their leader isn't here.") end
      s.name = "Their leader"
      m.add("kill", { id = "leader", who = { s.id }, name = "Their leader", text = { "Kill their leader.", false }, wins = { "Their leader is dead, and fifty of the smallest did it.", "" } })
    end,
  })

  order("six_tanks", {
    middle = false, given = true,
    spec = function(spec)
      local ours, all = spec.sides.allied, S.machines(spec.sides.allied.army)
      ours.force, ours.cards = {}, {}
      for i = 1, 6 do ours.force[i] = { unit = all[min(#all, 2 + (i - 1) % 3)].id, n = 1 } end
      spec.sides.axis.points = floor(spec.size * 0.8)
    end,
    deal = function(_, o, side, list)
      if side == "allied" then for _, e in ipairs(list) do e.from = "defender_start" end
      else o.share(list, { { 0.4, from = "objective_b" }, { 0.35, from = "objective_a" }, { 0.25, from = "objective_c" } }) end
    end,
    setup = function(_, m)
      local ids = {}
      for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" and W.vehicles.unit(v) then ids[#ids + 1] = v.id end end
      for _, s in ipairs(people("allied")) do ids[#ids + 1] = s.id end
      m.add("reach", { id = "home", place = "edge", who = ids, need = #ids, leaves = true, text = { "Get all six back over your own edge of the map.", false }, wins = { "All six are back behind your own lines.", "" }, loses = { "", "One of the six is lost." } })
    end,
    gone = function(_, _, side) if side == "axis" then return false end end,
  })

  -- The fire comes from the far edge in lanes. A lane stops where the ground is burnt already.
  order("fire_break", {
    middle = false,
    setup = function(c, m)
      c.lanes, c.burnt, c.speed = {}, {}, player.endLine / (T.break_.minutes * 60)
      for i = 1, T.break_.lanes do c.lanes[i] = player.endLine + 200 end
      m.add("survive", { id = "fire", seconds = T.break_.minutes * 60 + 60, least = 1, text = { "Let the fire burn out without any of your troops being burned, and beat whoever comes behind it. Ground that is already burnt stops it.", false } })
    end,
    deal = function(_, _, side, list) if side == "axis" then for i, e in ipairs(list) do e.at = 150 + i * 25 end end end,
    every = 0.25,
    tick = function(c, dt)
      if not c.lanes then return end
      local tall = high() / #c.lanes
      for i, x in ipairs(c.lanes) do
        local y = (i - 0.5) * tall
        if x > -200 then
          for _, b in ipairs(c.burnt) do if b.till <= W.now() and x > b.x - T.break_.strip and x < b.x + T.break_.strip and abs(y - b.y) < b.r then c.lanes[i], x = -1e6, -1e6 end end
        end
        if x > -200 then c.lanes[i] = x - c.speed * dt end
      end
      for _, s in ipairs(people("allied")) do
        local x = c.lanes[max(1, min(#c.lanes, ceil(s.y / tall)))]
        local hot = abs(s.x - x) < 36 or s.onFire == 1
        for _, b in ipairs(c.burnt) do hot = hot or b.till > W.now() and W.now() > b.at and K.apart(s, b.x, b.y) < b.r * 0.8 end
        if hot then return S.lose(s.name .. " was caught in the fire.") end
      end
      K.everybody(function(s)
        local x = c.lanes[max(1, min(#c.lanes, ceil(s.y / tall)))]
        if s.x < x + 30 and s.x > x - 36 then K.harm(s, 40 * dt, "fire") end
      end, "axis")
      if S.run().fit("axis") + S.run().waiting("axis") == 0 and (c.lanes[1] < 0 or W.now() > T.break_.minutes * 60) then S.win("The fire is out, nobody was burned, and nobody came out behind it alive.") end
    end,
    gone = function(_, _, side) if side == "axis" then return false end end,
    buttons = { { spot = true, label = "Burn a strip", text = "Sets fire to the ground you point at. It burns for 15 seconds, and after that the big fire can't cross it. Keep your own people out of it.",
      valid = function(_, _, t) return S.count(t.x, t.y, 500, "allied") > 0, "One of your people has to be near" end,
      press = function(c, _, t)
        c.burnt[#c.burnt + 1] = { x = t.x, y = t.y, r = 210, at = W.now() + 4, till = W.now() + 15 }
        return true
      end } },
    ground = function(c)
      for _, b in ipairs(c.burnt or {}) do
        g.setColor(0.06, 0.05, 0.04, 0.75)
        g.ellipse("fill", b.x, b.y, T.break_.strip, b.r)
        if b.till > W.now() then for i = -2, 2 do K.flames(b.x + (i % 2) * 40, b.y + i * 80, 40) end end
      end
      local tall = high() / T.break_.lanes
      for i, x in ipairs(c.lanes or {}) do
        if x > -200 then
          g.setColor(0.06, 0.05, 0.04, 0.6)
          g.rectangle("fill", x, (i - 1) * tall, player.endLine + 300 - x, tall)
          for k = 0, 2 do K.flames(x + sin(k + i) * 12, (i - 1) * tall + (k + 0.5) * tall / 3, 46) end
        end
      end
    end,
  })

  order("the_understudy", {
    setup = function(c, m)
      local s = leader("allied")
      c.nr, c.leader = 1, s and s.id
      m.task("middle_allied").wins = nil
      m.add("work", { id = "seven", spots = {}, seconds = 1, need = 7, text = { "Win with the seventh leader in charge. Each time one dies, a better one comes 20 seconds later.", false } })
      m.task("seven").got = 1
    end,
    every = 0.5,
    tick = function(c)
      local m = S.run()
      if not m or not c.nr then return end
      local s = c.leader and A.by_id(c.leader)
      if c.leader and (not s or s.dead ~= 0) then c.leader, c.comes = nil, W.now() + 20 m.say("Your leader is dead. The next one is on his way") end
      if c.comes and W.now() >= c.comes then
        c.comes, c.nr = nil, c.nr + 1
        local ids = m.put("allied", { { S.pack("allied").roles.leader, 1 } }, 160, high() / 2)
        local new = ids[1] and A.by_id(ids[1])
        if new then
          local better = 1 + 0.25 * (c.nr - 1)
          new.health, new.maxHealth, new.skill, new.wh.level = new.health * better, new.maxHealth * better, new.skill * (1 + 0.1 * (c.nr - 1)), min(3, c.nr)
          c.leader = new.id
        end
        m.task("seven").got = min(6, c.nr - 1)
      end
      local hold = m.task("middle_allied")
      local held = hold.state == "done" or hold.got >= hold.seconds
      if (held or m.fit("axis") + m.waiting("axis") == 0) and not S.over() then
        if c.nr >= 7 and c.leader then S.win("You have won with your seventh leader in charge.")
        elseif m.fit("axis") + m.waiting("axis") == 0 then m.troops("axis", m.size * 0.3) end      -- somebody has to be there to be beaten
      end
    end,
    gone = function(_, _, side) if side == "axis" then return false end end,
  })

  order("bring_them_home", {
    middle = false, no_enemy = true,
    spec = function(spec) spec.sides.axis.force, spec.sides.axis.machine, spec.conditions = {}, false, {} end,
    setup = function(c, m)
      c.mines, c.hurt = {}, {}
      local ids, x0, x1 = {}, m.along("allied", 0.12), m.along("allied", 0.6)
      for i = 1, T.field.wounded do
        local x, y = m.free(x0 + (x1 - x0) * ((i * 0.618) % 1), 120 + (high() - 240) * ((i * 0.377) % 1), 30)
        ids[i] = "wounded" .. i
        m.add_item({ id = ids[i], name = "Wounded", x = x, y = y })
      end
      for i = 1, T.field.mines do
        local x, y = x0 + (x1 - x0) * S.rng(), 70 + (high() - 140) * S.rng()
        local clear = true
        for _, id in ipairs(ids) do clear = clear and K.apart(m.item(id), x, y) > 60 end
        if clear then c.mines[#c.mines + 1] = { x = x, y = y, r = 20 } end
      end
      m.add("carry", { id = "home", items = ids, place = "edge", need = #ids, text = { "Carry all 30 wounded over your own edge of the map. Look out for mines.", false }, wins = { "All thirty are home, and it is still dark.", "" } })
    end,
    dark = function() return 1 end,
    every = 0.15,
    tick = function(c)
      local m = S.run()
      if not m or not c.mines then return end
      for _, s in ipairs(people("allied")) do
        -- Whoever walks sees what is right in front of him.
        for _, p in ipairs(c.mines) do if not p.seen and K.apart(s, p.x, p.y) < (s.moving == 1 and 75 or 130) then p.seen = true end end
        local p = K.area_at(c.mines, s.x, s.y)
        if p then
          for i, o in ipairs(c.mines) do if o == p then table.remove(c.mines, i) break end end
          createExplosion(W.id("card_mine"), p.x, p.y)
          return
        end
      end
      if W.now() >= T.field.minutes * 60 then S.lose("It is getting light, and the enemy's guns can see the field.") end
    end,
    gone = function(_, _, side) if side == "axis" then return false end end,
    ground = function(c)
      for _, p in ipairs(c.mines or {}) do
        if p.seen then
          g.setColor(0.05, 0.05, 0.05)
          g.circle("fill", p.x, p.y, 13)
          g.setColor(S.RED)
          g.setLineWidth(3)
          g.circle("line", p.x, p.y, 15)
        end
      end
    end,
    screen = function(c, w) if c.mines then K.clock("It gets light in", T.field.minutes * 60 - W.now(), w) end end,
  })

  order("pyrrhic", {
    setup = function(c) c.last, c.lost = {}, 0 W.cards.rules("allied", { times = 0 }) end,
    on_soldier_dead = function(_, s, by) if by and by.wh and by.faction ~= s.faction and by.health and A.unit(by) then K.harm(by, 10, "price") end end,
    every = 0.5,
    tick = function(c)
      if not c.last then return end
      local now = {}
      for _, s in ipairs(people("allied")) do
        local key = tostring(s.id)
        now[key] = s.health
        if c.last[key] and c.last[key] > s.health then c.lost = c.lost + c.last[key] - s.health end
      end
      for key, health in pairs(c.last) do if not now[key] then c.lost = c.lost + max(0, health) end end
      c.last = now
      local n = floor(c.lost / 50)
      if n > 0 then
        c.lost = c.lost - n * 50
        local had, most = W.cards.has("allied")
        W.cards.rules("allied", { n = min(most, had + n) })
      end
    end,
  })

  order("borrowed_time", {
    middle = false,
    setup = function(c, m)
      c.left, c.next = T.time.clock, W.now() + T.time.every
      m.add("survive", { id = "fight", seconds = T.time.need, least = 0, text = { "Keep the clock running until you have fought for 30 minutes. A kill adds three seconds, a leader 30.", false }, wins = { "You have fought for 30 minutes, and there is still time on the clock.", "" } })
    end,
    on_soldier_dead = function(c, s) if c.left and s.faction == "axis" then c.left = c.left + (S.led(s) and T.time.leader or T.time.kill) end end,
    every = 0.5,
    tick = function(c, dt)
      local m = S.run()
      if not m or not c.left then return end
      c.left = c.left - dt
      if c.left <= 0 then return S.lose("The clock has run out.") end
      if W.now() >= c.next then
        c.next = W.now() + T.time.every
        if B.room("axis") > 20 then m.troops("axis", m.size * 0.16) end
        if B.room("allied") > 12 and floor(W.now() / T.time.every) % 3 == 0 then m.troops("allied", m.size * 0.16) end
      end
    end,
    gone = function(_, _, side) if side == "axis" then return false end end,
    screen = function(c, w) if c.left then K.clock("Time on the clock", c.left, w) end end,
  })

  order("the_census", {
    middle = false,
    spec = function(spec) spec.sides.axis.machine = false end,
    deal = function(_, o, side, list) if side == "axis" then o.share(list, { { 0.4, from = "objective_c" }, { 0.35, from = "objective_b" }, { 0.25, from = "defender_start" } }) end end,
    setup = function(c, m)
      c.count, c.guess, c.till = m.brought("axis"), 0, W.now() + T.census.minutes * 60
      kill_off(m, "Count the enemy. You have six minutes and one guess, and then you have to beat him.")
    end,
    panels = { guess = function(c, m)
      local function step(n) return { label = (n > 0 and "+" or "") .. n, run = function() c.guess = max(0, c.guess + n) S.ask(c, "guess") end } end
      return { title = "HOW MANY ARE THERE?", text = ("Count everybody: soldiers, crews and vehicles. Your guess: %d."):format(c.guess), options = {
        step(10), step(1), step(-1), step(-10),
        { label = "That's my count: " .. c.guess, text = "You only get one guess.", run = function()
          c.done = true
          if c.guess == c.count then m.say("The count is right. Now beat them")
          else
            m.count("medal", nil)
            m.say("There are " .. c.count .. ". No medal this time, but they still have to be beaten")
          end
          W.side("axis").machine = nil
        end },
      } }
    end },
    buttons = { { label = "Give your count", text = "Say how many of them there are. You only get one guess.", shown = function(c) return c.count ~= nil and not c.done end, press = function(c) S.ask(c, "guess") end } },
    every = 1,
    tick = function(c)
      if not c.till then return end
      if not c.done and W.now() >= c.till and not (c.asks and c.asks[1]) then S.ask(c, "guess") end
      -- Whoever sees a scout wakes everybody.
      if W.side("axis").machine == false then
        for _, s in ipairs(people("allied")) do if s.flagged > 0 then W.side("axis").machine = nil S.run().say("They have seen one of your scouts") return end end
      end
    end,
    screen = function(c, w) if c.till and not c.done then K.clock("Give your count in", c.till - W.now(), w) end end,
    won = function(c) return c.guess == c.count and "You counted them, and then you beat them." or "You have beaten them, but the count was wrong." end,
    gone = function(c, _, side) if side == "axis" then return "win" end end,
  })

  order("no_mans_land", {
    middle = false,
    setup = function(c, m)
      local x = player.endLine / 2
      c.walls = { { box = { x - 150, -60, x + 150, high() + 60 } } }
      c.need = ceil(worth("axis") * 2 / 3)
      c.all = worth("axis")
      K.block("no_mans_land", c.walls)
      kill_off(m, "Kill two thirds of the enemy's force. Nobody can cross the middle of the map, but bullets, shells and aircraft can.")
    end,
    enter = function(c) K.block("no_mans_land", c.walls) end,
    stop = function() K.block("no_mans_land") end,
    every = 0.1,
    tick = function(c)
      if not c.walls then return end
      K.fence(c.walls)
      c.look = (c.look or 0) + 1
      if c.look % 10 == 0 then
        c.dead = c.all - worth("axis")
        if c.dead >= c.need then S.win("Two thirds of the enemy's force is dead, and nobody has set foot in the middle.") end
      end
    end,
    targets = function(_, _, side, goal)
      local x = player.endLine / 2 + (side == "allied" and -1 or 1) * 330
      for i = 1, 3 do goal({ id = "edge" .. i, x = x, y = high() * i / 4, r = 150, act = "stand", weight = 2 }) end
    end,
    ground = function(c)
      for _, p in ipairs(c.walls or {}) do K.fill(p, { 0.5, 0.1, 0.06, 0.2 }) g.setColor(1, 0.4, 0.3, 0.7) g.setLineWidth(4) g.rectangle("line", p.box[1], p.box[2], 300, p.box[4] - p.box[2]) end
    end,
    screen = function(c, w) if c.need then K.label(("%d of %d points"):format(c.dead or 0, c.need), w / 2, 84, S.GOLD) end end,
  })

  order("neighbours", {
    middle = false,
    spec = function(spec, random)
      local Sk, others = W.modes.skirmish, {}
      for _, a in ipairs(Sk.armies()) do if a.id ~= spec.sides.axis.army then others[#others + 1] = a.id end end
      spec.data.second = others[random(#others)] or spec.sides.axis.army
      spec.sides.axis.points = floor(spec.sides.axis.points * 0.6)
    end,
    deal = function(_, o, side, list) if side == "allied" then for _, e in ipairs(list) do e.from = "objective_b" end end end,
    setup = function(c, m)
      local second, h = W.state.battle.spec.data.second, high()
      S.second_enemy(c, m, second, W.modes.skirmish.of("origins", second)[1].id, m.size * 0.6, { 120, h * 0.15, 700, h * 0.85 })
      kill_off(m, "Be the last side standing. If you don't shoot first, your neighbours may go for each other.")
    end,
    on_soldier_fired = function(c, s) if c.third and s.faction == "allied" and not S.is_third(s) and not c.first then c.first = W.now() end end,
    every = 1,
    tick = function(c)
      if not c.third then return end
      -- Once the player has fired, or one of the two is nearly done, the second one turns on him.
      local n = S.three(c)
      c.n = n
      if c.first and W.now() - c.first > 5 or n.axis <= 2 then S.turn_third(c, "axis") end
      c.next = (c.next or 0) - 1
      if c.next <= 0 then c.next = 4 S.lead_third(c) end
      if n.allied == 0 then S.lose("One of your neighbours is the last side standing.")
      elseif n.axis == 0 and n.third == 0 and S.run().waiting("axis") == 0 then S.win("Both of your neighbours are gone, and you are the last side standing.") end
    end,
    gone = function() return false end,
    screen = function(c, w) if c.n then K.label(("You: %d. %s: %d. %s: %d"):format(c.n.allied, S.pack("axis").name, c.n.axis, W.armies[c.third.army].name, c.n.third), w / 2, 84, S.GOLD) end end,
  })

  order("all_of_it", {
    pick_place = true,
    spec = function(spec, random)
      local list = M.places(spec.sides.allied.army, spec.sides.axis.army)
      local at = list[random(#list)]
      for _, one in ipairs(list) do if one.id == spec.data.place then at = one end end
      spec.place, spec.map, spec.data.six = at.id, at.map, { unpack(at.six) }
      spec.conditions = { unpack(at.six, 1, 3) }
    end,
  })
end
