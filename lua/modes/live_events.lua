-- The twelve live events, one for each month. Winning one gives a ribbon and a piece of equipment (records.lua). They are runs of waves
-- with one thing that is different; the Regimental Games are eight Standing Orders in a row. What a rule can say is in special.lua.
local W = MnB40k
local A, G, B = W.army, W.groups, W.battle
local LR = require("mud_and_blood_40000/modes/last_redoubt")
local ceil, floor, max, min, sin, cos = math.ceil, math.floor, math.max, math.min, math.sin, math.cos
local g = love.graphics

return function(M, S)
  local K, E = S.kit, M.events
  -- When each runs: month and day, first and last.
  E.DATES = {
    emperors_day = { 102, 115 }, grudge_week = { 208, 214 }, ork_new_year = { 318, 331 }, the_tithe = { 408, 421 }, hatching_season = { 505, 525 },
    the_long_day = { 614, 627 }, red_week = { 708, 714 }, saint_orlans_feast = { 810, 823 }, regimental_games = { 905, 925 },
    the_quiet = { 1010, 1031 }, remembrance = { 1101, 1114 }, squigmas = { 1211, 1231 },
  }
  local function today(now) return tonumber(os.date("%m%d", now)) end
  --- The event that runs on a day (a time as os.time gives it, or today), or nil, and the next one to come.
  function E.now(now)
    local day, on, soon, first = today(now), nil, nil, nil
    for _, row in ipairs(M.rows("live_events")) do
      local d = E.DATES[row.id]
      if day >= d[1] and day <= d[2] then on = row end
      if d[1] > day and (not soon or d[1] < E.DATES[soon.id][1]) then soon = row end
      if not first or d[1] < E.DATES[first.id][1] then first = row end
    end
    return on, soon or first
  end
  function E.on(id) local on = E.now() return on ~= nil and on.id == id end
  local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
  --- "11 to 31 December".
  function E.when(id)
    local d = E.DATES[id]
    return ("%d to %d %s"):format(d[1] % 100, d[2] % 100, MONTHS[floor(d[1] / 100)])
  end
  --- A battle in a random place of the campaign, for the time between two events.
  function E.between(p)
    local spec = W.modes.skirmish.random()
    spec.sides.allied.army, spec.sides.allied.origin, spec.sides.allied.force, spec.data.own = p.army, p.origin, nil, nil
    W.modes.skirmish.fix(spec)
    return spec
  end

  local function event(id, def)
    def.waves = def.waves or 15
    def.won = def.won or function(_, m) return ("You survived all %d waves."):format(m.own.waves) end
    return M.rule("live_events", id, def)
  end
  local function has(side) return (W.cards.has(side)) end
  local function give(n)
    local had, most = W.cards.has("allied")
    W.cards.rules("allied", { n = min(most, had + n) })
  end

  local PRESENTS = {
    { "Forty left socks" }, { "A cake that was sent in the spring" }, { "A book on good manners" }, { "One ice skate" }, { "A photograph of somebody else's family" },
    { "Twelve jars of hair oil" }, { "A flag of the wrong regiment" }, { "A drum without a skin" }, { "A map of another world" },
    { "Bandages. Everybody gets some health back", function() for _, s in ipairs(A.all("allied")) do A.heal(s, 25) end end },
    { "Something to pay with", function() give(3) end },
    { "Sandbags, already filled", function(m) local x, y = LR.camp(m, 330) LR.raise(m, "bags", x, y, "allied") end },
    { "A heavy gun. Nobody knows who sent it", function(m) local x, y = LR.camp(m, 300) LR.raise(m, "gun", x, y, "allied") end },
  }
  event("emperors_day", {
    wave = function(c, m)
      local p = PRESENTS[S.rng(4) == 1 and 9 + S.rng(#PRESENTS - 9) or S.rng(9)]
      if p[2] then p[2](m) end
      c.last, c.till = p[1], W.now() + 9
    end,
    screen = function(c, w) if c.till and W.now() < c.till then K.label("In today's parcel: " .. c.last, w / 2, 108, S.GOLD) end end,
  })

  event("grudge_week", {
    waves = 8,
    setup = function(c)
      c.names = {}
      for id in pairs(W.armies[W.side("axis").army].commanders or {}) do c.names[#c.names + 1] = id end
      table.sort(c.names)
      S.shuffle(c.names)
    end,
    force = function(c, m, n, list)
      local id, pack = c.names[(n - 1) % #c.names + 1], S.pack("axis")
      local def, name = pack.commanders[id], W.data("commanders")[id].name
      W.side("axis").commander = id
      m.say(name .. " has come for you")
      -- A mob makes its boss into him by itself.
      local e = pack.control == "mob" and { unit = pack.roles.line, n = 10, leader = pack.roles.leader, boss = true }
        or { unit = def.unit, n = def.n or 1, names = { name }, levels = { 3 }, commander = id, tag = "commander", boss = true }
      table.insert(list, 1, e)
      return list
    end,
    status = function(c, m) local id = c.names and m.own.wave > 0 and c.names[(m.own.wave - 1) % #c.names + 1] return id and m.own.phase == "wave" and W.data("commanders")[id].name or nil end,
    won = function() return "Every name on the list is crossed out." end,
  })

  event("ork_new_year", {
    enemy = function(army) return W.armies[army].control ~= "mob" and "orks" or nil end,
    setup = function() for _, side in ipairs(K.SIDES) do if S.pack(side).control == "mob" then W.orks.add_to_bar(side, 100) end end end,
    wave = function(_, _, n) if n == 1 and S.pack("axis").control == "mob" then W.orks.add_to_bar("axis", 100) end end,
  })

  event("the_tithe", {
    setup = function(c) c.chest = 0 end,
    wave = function(c, m, n)
      if n == 15 then
        W.cards.rules("allied", { most = 60 })
        give(c.chest)
        m.say("You get the chest: " .. c.chest .. " " .. S.pack("allied").purse.name)
        c.chest = 0
        return
      end
      local part = ceil(has("allied") / 4)
      if part > 0 and W.cards.spend("allied", part) then c.chest = c.chest + part end
    end,
    status = function(c, m) return m.own.wave < 15 and ("%d in the chest until wave 15"):format(c.chest or 0) or nil end,
  })

  event("hatching_season", {
    waves = 12,
    setup = function(c, m)
      local x, y = m.free(m.along("allied", 0.36), S.high() / 2, 80)
      c.egg = { x = x, y = y }
      for id, pack in pairs(W.armies) do if pack.control == "synapse" and #pack.problems == 0 then c.army = id end end
      c.kinds = {}
      for i, v in ipairs(S.machines(c.army or W.side("axis").army)) do c.kinds[i] = v.id end
    end,
    every = 0.5,
    tick = function(c, dt)
      local m = S.run()
      if not m or not c.egg or c.out then return end
      local dug = S.work(c, "egg", c.egg.x, c.egg.y, "allied", 10, dt)
      if not dug and m.own.wave < 10 then return end
      -- The later, the larger, and by itself it comes out fully grown.
      local id = c.kinds[dug and max(1, min(#c.kinds, ceil(#c.kinds * m.own.wave / 14))) or #c.kinds]
      c.out = id
      if W.vehicles.is(id) then
        local v = m.park("axis", id, c.egg.x, c.egg.y)
        if dug then v.health = v.health * 0.7 end
      else
        local ids = m.put("axis", { { id, 1 } }, c.egg.x, c.egg.y, W.modes.skirmish.of("origins", c.army)[1].id)
        local s = ids[1] and A.by_id(ids[1])
        if s and dug then s.health = s.health * 0.7 end
      end
      m.say((dug and "You have dug it up: " or "It has hatched: ") .. W.muster.item(id).name)
    end,
    status = function(c, m) return not c.out and c.kinds and "Underground: " .. (m.own.wave < 4 and "something small" or m.own.wave < 8 and "something growing" or "something large") or nil end,
    ground = function(c)
      if not c.egg or c.out then return end
      local m = S.run()
      local k = 1 + (m and m.own.wave or 0) * 0.06 + 0.04 * sin(W.now() * 2)
      g.setColor(0.12, 0.07, 0.1)
      g.ellipse("fill", c.egg.x, c.egg.y, 66 * k, 48 * k)
      g.setColor(0.44, 0.27, 0.34)
      g.ellipse("fill", c.egg.x, c.egg.y, 58 * k, 41 * k)
      g.setColor(0.6, 0.42, 0.42)
      for i = -2, 2 do g.ellipse("fill", c.egg.x + i * 20 * k, c.egg.y, 5, (34 - math.abs(i) * 8) * k) end
      S.spot(c, "egg", c.egg, "Dig here", 74 * k, 10)
    end,
  })

  K.buff("no_sleep", { name = "Hasn't slept", move_bonus = -10 })
  event("the_long_day", {
    changes = false,
    hold = function() return "no_sleep" end,
    on_soldier_in = function(_, s) s.morale = (s.morale or 0) * 0.7 end,
    lights = function()
      local t = W.now()
      for i = 1, 3 do
        local k = (t * 0.17 + i * 0.37) % 1
        if k < 0.12 then
          local x, y = QM.Camera.to_map(200 + 380 * i, 60 * i)
          K.glow(x, y, 900, 1, 0.95, 0.85, 0.22 * (1 - k / 0.12))
        end
      end
    end,
  })

  event("red_week", {
    setup = function(c) c.red = {} end,
    hold = function(c, s) local group = c.red and G.of(s) return group and c.red[tostring(group.id)] and "painted_red" or nil end,
    wave = function(c)
      -- They have found some of it too: every third group of theirs.
      c.theirs = true
    end,
    on_group_in = function(c, group) if c.red and group.side == "axis" and group.id % 3 == 0 then c.red[tostring(group.id)] = true end end,
    buttons = { { spot = true, label = "Paint a group red", text = "The group nearest to where you point goes a quarter faster from now on. Costs 1.",
      valid = function() return has("allied") >= 1, "You can't pay for the paint" end,
      press = function(c, _, t)
        local best, near
        for _, group in ipairs(G.all("allied")) do
          local x, y = G.centre(group)
          local d = x and not c.red[tostring(group.id)] and K.apart(t, x, y)
          if d and d < 350 and (not near or d < near) then best, near = group, d end
        end
        if not best or not W.cards.spend("allied", 1) then return false end
        c.red[tostring(best.id)] = true
        for _, v in ipairs(best.kind == "vehicle" and G.men(best) or {}) do v.speed = v.speed * 1.25 end
        return true
      end } },
    ground = function(c)
      for _, group in ipairs(c.red and G.all() or {}) do
        for _, s in ipairs(c.red[tostring(group.id)] and G.men(group) or {}) do
          if s.faction == "allied" or s.flagged > 0 then
            g.setColor(0.75, 0.08, 0.06, 0.55)
            g.ellipse("fill", s.x, s.y + 6, s.weapon and 17 or 60, s.weapon and 10 or 34)
          end
        end
      end
    end,
  })
  K.buff("painted_red", { name = "Painted red", move_bonus = 25 })

  event("saint_orlans_feast", {
    never = "tyranids", maps = { "cathedral_close", "grave_field" },
    over = function(c, m, n)
      if n % 5 ~= 0 or n >= 15 then return end
      m.own.till, c.truce = W.now() + 60, W.now() + 60
      for _, b in ipairs(S.Panel.bodies()) do b.take() end
      m.say("A truce. Both sides bury their dead for a minute")
      -- And they have a good look round: the next wave comes where there are fewest of you, and knows what it needs.
      local north, south = 0, 0
      for _, s in ipairs(A.all("allied")) do if s.y < S.high() / 2 then north = north + 1 else south = south + 1 end end
      local next_one = LR.mod(m, n + 1)
      next_one.way, next_one.factor = north < south and "north" or "south", 1.1
    end,
    status = function(c) return c.truce and W.now() < c.truce and "A truce. The enemy looks round" or nil end,
  })

  -- Eight Standing Orders in a row. special.lua's page starts them, and this counts.
  M.rule("live_events", "regimental_games", { games = 8, waves = 1 })
  function E.streak(army) return W.records.army(army).streak or 0 end
  --- The Standing Order that is next for an army: always the same one until it has been fought.
  function E.next_order(army)
    local rows, a = M.rows("standing_orders"), W.records.army(army)
    return rows[((a.streak or 0) * 13 + (a.games or 0) * 5 + 7) % #rows + 1]
  end
  --- After each Standing Order.
  function E.order_done(result)
    if not result.spec.data.games then return end
    local army = result.spec.sides.allied.army
    local a = W.records.army(army)
    a.streak, a.games = result.outcome == "win" and (a.streak or 0) + 1 or 0, (a.games or 0) + 1
    if a.streak >= 8 then
      a.ribbons.regimental_games, a.items.regimental_games, a.streak = true, true, 0
      result.news = result.news or {}
      result.news.ribbon = "regimental_games"
    end
    W.records.save()
  end

  local MUSIC = { "mnbMusic", "victorySong", "squadLost", "MudAndBloodFull", "beachTrack" }
  event("the_quiet", {
    enemy = function() return "tyranids" end,
    force = function(c, _, _, list)
      if S.pack("axis").control == "synapse" then list[#list + 1] = { unit = S.pack("axis").roles.scout, n = 1, tag = "extra" } c.extra = true end
      return list
    end,
    status = function(_, m)
      local n = 0
      for _, s in ipairs(K.men("extra")) do if s.faction == "axis" then n = n + 1 end end
      return m.own.phase == "wave" and max(0, m.fit("axis") + m.waiting("axis") - min(1, n)) .. " left" or nil
    end,
    every = 1,
    tick = function()
      for _, name in ipairs(MUSIC) do
        local one = rawget(_G, name)
        if type(one) == "userdata" and one:isPlaying() then one:stop() end
      end
    end,
    hold = function(_, s) return s.faction == "axis" and s.wh.condition == "extra" and s.moving ~= 1 and "sneaking" or nil end,
  })

  event("remembrance", {
    wave = function(c, m, n)
      if n ~= 11 then return end
      LR.mod(m, 11).skipped = true
      c.names = {}
      for _, f in ipairs(W.records.book().fallen) do
        if f.army == W.side("allied").army and #c.names < 40 then c.names[#c.names + 1] = f.name .. ", " .. W.muster.item(f.unit).name end
      end
      if not c.names[1] then c.names[1] = "You haven't lost anybody yet." end
      c.from = W.now()
      c.till = W.now() + 12 + 1.5 * #c.names
    end,
    over = function(c, m, n) if n == 11 then m.own.till = c.till end end,
    status = function(c) return c.till and W.now() < c.till and "Nobody attacks" or nil end,
    screen = function(c, w)
      if not c.till or W.now() >= c.till then return end
      g.setColor(0, 0, 0, 0.45)
      g.rectangle("fill", 0, 110, w, 330)
      for i, name in ipairs(c.names) do
        local y = 440 - (W.now() - c.from - (i - 1) * 1.5) * 32
        if y > 120 and y < 420 then K.label(name, w / 2, y, { 0.95, 0.92, 0.85 }) end
      end
    end,
  })

  -- The squig runs from whoever comes near, and has to rest now and then.
  local SQUIG = { speed = 185, near = 330, runs = 14, rests = 5, bites = 6 }
  event("squigmas", {
    waves = 12, ends = false,
    setup = function(c, m)
      local x, y = m.free(m.along("allied", 0.25), S.high() / 2)
      c.squig = { x = x, y = y, a = 0, breath = SQUIG.runs, got = 0 }
      m.add("work", { id = "squig", spots = {}, seconds = 1, need = SQUIG.bites, text = { "Catch the squig in the hat before the twelfth wave is over. Each time somebody touches it, it drops a present.", false } })
    end,
    every = 0.05,
    tick = function(c, dt)
      local q, m = c.squig, S.run()
      if not q or not m or c.caught then return end
      local best, near
      A.near(q.x, q.y, SQUIG.near, function(s, d) if not near or d < near then best, near = s, d end end)
      if q.rest then
        q.rest = q.rest - dt
        if q.rest <= 0 then q.rest, q.breath = nil, SQUIG.runs end
      elseif best then
        q.breath = q.breath - dt
        if q.breath <= 0 then q.rest = SQUIG.rests end
        q.a = math.atan2(q.y - best.y, q.x - best.x) + sin(W.now() * 2) * 0.7
        local x, y = q.x + cos(q.a) * SQUIG.speed * dt, q.y + sin(q.a) * SQUIG.speed * dt
        -- At the edge it turns back past whoever is after it.
        if x < 250 or x > m.along("allied", 0.55) then x = q.x + (x < 250 and 1 or -1) * 160 end
        if y < 90 or y > S.high() - 90 then y = q.y + (y < 90 and 1 or -1) * 160 end
        q.x, q.y = x, y
      end
      if best and near < 42 and best.faction == "allied" and W.now() > (q.safe or 0) then
        q.got, q.safe, q.rest = q.got + 1, W.now() + 4, nil
        give(2)
        m.task("squig").got = min(SQUIG.bites, q.got)
        floatyText(best, "A present")
        if q.got >= SQUIG.bites then
          c.caught = true
          S.win("You have caught the squig, and it has given back what was left of the presents.")
        end
      end
    end,
    over = function(_, _, n) if n >= 12 then S.lose("The twelfth wave is over, and the squig has eaten the last of the presents.") end end,
    ground = function(c)
      local q = c.squig
      if not q then return end
      local hop = q.rest and 0 or math.abs(sin(W.now() * 11)) * 9
      g.setColor(0, 0, 0, 0.35)
      g.ellipse("fill", q.x, q.y + 15, 20, 8)
      g.setColor(0.13, 0.04, 0.04)
      g.circle("fill", q.x, q.y - hop, 21)
      g.setColor(0.74, 0.2, 0.15)
      g.circle("fill", q.x, q.y - hop, 18)
      g.setColor(0.95, 0.92, 0.8)
      for i = -2, 2 do g.polygon("fill", q.x + i * 6 - 3, q.y - hop + 5, q.x + i * 6 + 3, q.y - hop + 5, q.x + i * 6, q.y - hop + 12) end
      g.setColor(1, 0.85, 0.2)
      g.circle("fill", q.x - 6, q.y - hop - 5, 3)
      g.circle("fill", q.x + 6, q.y - hop - 5, 3)
      g.setColor(0.85, 0.08, 0.08)
      g.polygon("fill", q.x - 15, q.y - hop - 14, q.x + 15, q.y - hop - 14, q.x + 9, q.y - hop - 38)
      g.setColor(1, 1, 1)
      g.rectangle("fill", q.x - 17, q.y - hop - 18, 34, 7, 3)
      g.circle("fill", q.x + 10, q.y - hop - 39, 5)
      if q.rest then K.label("Out of breath", q.x, q.y - 74, S.GOLD) end
    end,
  })
end
