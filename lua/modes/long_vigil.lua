-- The Long Vigil: a night among the graves of Saint Orlan's Rest, in five versions, and the other side of it for a swarm, which has to put
-- the lamps out. What a rule can say is at the top of special.lua.
local W = MnB40k
local A, G, B = W.army, W.groups, W.battle
local LR = require("mud_and_blood_40000/modes/last_redoubt")
local ceil, floor, max, min, sin, cos = math.ceil, math.floor, math.max, math.min, math.sin, math.cos
local g = love.graphics

local T = {
  lamp = { r = 300, hp = 3000, cells = 3, move = 4 }, graves = 15, warn = { lit = 8, dark = 3 },
  near = 90, flash = 1.5,                        -- how far anybody sees in the dark, and how long a shot gives somebody away
  candles = { n = 20, r = 190, light = 3, wind = 60, pays = 8, step = 40 },
  bell = { every = 180, seconds = 20, climb = 5, silence = 5 },
  bodies = { n = 10, dig = 8, gives = 2 },
  night = 15 * 60,                               -- how long a swarm has until sunrise
}

return function(M, S)
  local K = S.kit
  local fired = {}                               -- by soldier: when he shot last, since a muzzle flash can be seen
  local function lit_lamps(c)
    local n = 0
    for _, l in ipairs(c.lamps or {}) do if l.on and not l.gone then n = n + 1 end end
    return n
  end
  local function left(c)
    local n = 0
    for _, l in ipairs(c.lamps or {}) do if not l.gone then n = n + 1 end end
    return n
  end
  local function lights(c)
    local out = {}
    for _, l in ipairs(c.lamps or {}) do if l.on and not l.gone then out[#out + 1] = { x = l.x, y = l.y, r = T.lamp.r } end end
    for _, l in ipairs(c.candles or {}) do if l.on then out[#out + 1] = { x = l.x, y = l.y, r = T.candles.r } end end
    return out
  end
  -- The lights of this moment, worked out anew a few times a second and not for each look.
  local shining, shone = {}, -1
  local function light_at(c, x, y)
    if W.now() < shone or W.now() - shone > 0.3 then shining, shone = lights(c), W.now() end
    return S.lit(shining, x, y)
  end
  local function spots(m, from, to, list)
    local out = {}
    for i, at in ipairs(list) do
      local x, y = m.free(m.along("allied", from + (to - from) * at[1]), S.high() * at[2], 60)
      out[i] = { x = x, y = y }
    end
    return out
  end
  local function lamps(c, m, from, to)
    c.lamps = spots(m, from, to, { { 0, 0.5 }, { 0.45, 0.2 }, { 0.45, 0.8 }, { 1, 0.35 }, { 1, 0.65 } })
    for i, l in ipairs(c.lamps) do l.hp, l.on, l.since = T.lamp.hp, i <= T.lamp.cells, i end
  end
  local function graves(c, m)
    c.graves = {}
    for i = 1, T.graves do
      local x, y = m.free(m.along("allied", 0.1 + 0.5 * ((i * 0.618) % 1)), 130 + (S.high() - 260) * ((i - 0.5) / T.graves), 40)
      c.graves[i] = { x = x, y = y }
    end
    S.shuffle(c.graves)
  end
  local function smash(c, l, side)
    l.gone, l.on = true, nil
    if left(c) > 0 then S.run().say(side == "axis" and "A lamp is gone for good" or "A lamp is out") end
    QM.Fire.start(l.x, l.y, { size = 3, time = 8 })
  end
  -- What people and shells do to the lamps of a side.
  local function wear(c, dt, foe)
    for _, l in ipairs(c.lamps or {}) do
      if not l.gone then
        l.hp = l.hp - K.wear(l.x, l.y, dt, foe)
        if l.hp <= 0 then smash(c, l, foe) end
      end
    end
  end

  -- For the machine: the nearest group goes to a spot and works there. sent: those who have somewhere to go already.
  local function send(goal, id, p, sent)
    local best, near
    for _, s in ipairs(A.all("allied")) do
      local group, d = G.of(s), K.apart(p, s.x, s.y)
      if group and not (sent and sent[group.id]) and (not near or d < near) then best, near = s, d end
    end
    if not best then return end
    if sent then sent[G.of(best).id] = true end
    goal({ id = id, x = p.x, y = p.y, r = 60, exact = true, act = "go", weight = 3, who = { best.id } })
  end

  -- The rules as the player reads them.
  local WAVES = "Hold the cemetery for 30 waves. Then the sun comes up and your ship lands."
  local LAMPS = ("You have five lamps, but only %d power cells. To light another lamp, press Move a power cell and click on it. A soldier beside it needs %d seconds, and the lamp that has been on for longest goes out."):format(T.lamp.cells, T.lamp.move)
  local LIGHT = ("Each lamp that is on brings in resources and lights up %d pixels around it. In the dark your soldiers only see muzzle flashes and whoever is right beside them."):format(T.lamp.r)
  local GRAVES = ("Enemies climb out of %d graves. The ground moves %d seconds before in lamplight, and %d in the dark. After every fifth wave you can seal one grave for good."):format(T.graves, T.warn.lit, T.warn.dark)
  local LOST = "You lose when all five lamps are smashed."

  -- What all nights have, and their own over it.
  local function night(own)
    local def = {
      waves = 30, ends = false, relays = false, held = false, changes = false, maps = { "grave_field" }, usual = "tyranids", post = "The general's grave",
      how = { WAVES, LAMPS, LIGHT, GRAVES, LOST },
      dark = function(c) return c.dawn and 0 or 1 end,
      spec = function(spec) spec.sides.allied.force[#spec.sides.allied.force + 1] = { unit = W.armies[spec.sides.allied.army].roles.line, n = 8 } end,
      setup = function(c, m)
        c.seals, c.coming = 0, {}
        S.ask(c, "how")
        lamps(c, m, 0.05, 0.36)
        graves(c, m)
        m.add("work", { id = "night", spots = {}, seconds = 1, need = false, text = { "Keep at least one lamp until the sun comes up after wave 30.", false } })
      end,
      pays = function(c) return LR.rules.T.relays[lit_lamps(c)] or 0 end,
      status = function(c, m) return ("Lamps left: %d, lit: %d. Enemies: %d"):format(left(c), lit_lamps(c), m.fit("axis") + m.waiting("axis")) end,
      -- Each group climbs out of a grave of its own.
      force = function(c, _, n, list)
        local open, out = {}, {}
        for _, p in ipairs(c.graves) do if not p.shut then open[#open + 1] = p end end
        S.shuffle(open)
        if not open[1] then return list end
        for i, e in ipairs(list) do
          local p = open[(i - 1) % #open + 1]
          p.opens = W.now() + T.warn.lit + 1 + floor((i - 1) / 4) * 4
          e.from, e.at = K.box(p.x, p.y, W.muster.bodies({ e })), p.opens
          out[i] = e
        end
        c.wave = n
        return out
      end,
      over = function(c, m, n)
        if n % 5 == 0 and n < 30 then
          c.seals = c.seals + 1
          m.say("There is time to seal a grave for good")
        end
        if n == 30 and not c.dawn then
          c.dawn = true
          S.ask(c, "dawn")
        end
      end,
      panels = { how = S.HOW, dawn = function(_, m)
        return { title = "THE SUN IS COMING UP", text = "Your ship has landed, and you have found the codes in the general's grave. You have won this night.", options = {
          { label = "Go aboard", text = "Everybody who is alive comes along.", run = function() S.win("The sun is up. The ship has landed, and the general is coming home with you.") end },
          { label = "Stay a little longer", text = "The waves go on until you leave or lose the last lamp. The night stays won.", run = function() m.say("The ship waits") end },
        } }
      end },
      buttons = {
        { spot = true, label = "Move a power cell", text = "A soldier near the lamp you point at needs four seconds to connect it. The lamp that has been on for longest goes out.",
          shown = function(c) return c.lamps ~= nil and lit_lamps(c) > 0 and left(c) > lit_lamps(c) end,
          valid = function(c, _, t)
            for _, l in ipairs(c.lamps) do if not l.gone and K.apart(l, t.x, t.y) < 90 then return not l.on, "This lamp is on already" end end
            return false, "Point at a lamp that is off"
          end,
          press = function(c, _, t) for i, l in ipairs(c.lamps) do if not l.gone and not l.on and K.apart(l, t.x, t.y) < 90 then c.want = i return true end end return false end },
        { spot = true, label = "Seal a grave", text = "Nothing comes out of the grave you point at any more.",
          shown = function(c) return (c.seals or 0) > 0 end,
          valid = function(c, _, t) for _, p in ipairs(c.graves) do if not p.shut and K.apart(p, t.x, t.y) < 70 then return true end end return false, "Point at an open grave" end,
          press = function(c, _, t)
            for _, p in ipairs(c.graves) do if not p.shut and K.apart(p, t.x, t.y) < 70 then p.shut, c.seals = true, c.seals - 1 return true end end
            return false
          end },
        { label = "Go aboard", text = "The ship is waiting. You leave with everybody who is alive.", shown = function(c, m) return c.dawn == true and m.own.wave > 30 end,
          press = function() S.win("The ship has landed, and the general is coming home with you.") end },
      },
      every = 0.25,
      tick = function(c, dt)
        if not c.lamps then return end
        wear(c, dt, "axis")
        -- The machine sends somebody to a lamp that is off as soon as there is a cell for it.
        if S.run().machine("allied") and not c.want and lit_lamps(c) < T.lamp.cells then
          for i, l in ipairs(c.lamps) do if not l.gone and not l.on then c.want = i break end end
        end
        local w = c.want and c.lamps[c.want]
        if w and (w.gone or w.on) then c.want = nil
        elseif w and S.work(c, "cell", w.x, w.y, "allied", T.lamp.move, dt) then
          local oldest
          for _, l in ipairs(c.lamps) do if l.on and not l.gone and (not oldest or l.since < oldest.since) then oldest = l end end
          if lit_lamps(c) >= T.lamp.cells and oldest then oldest.on = nil end
          w.on, w.since, c.want, shone = true, W.now() + 10, nil, -1
        end
        if left(c) == 0 then
          if c.dawn then S.win("The last lamp is gone, but the sun was already up, and the ship takes you home.") else S.lose(("All five lamps are gone. You survived %s."):format(S.run().own.waves == 1 and "one wave" or S.run().own.waves .. " waves")) end
        end
      end,
      goals = function(c, side, goal)
        if side == "allied" then
          for i, l in ipairs(c.lamps or {}) do
            if not l.gone and i == c.want then send(goal, "cell" .. i, l)
            elseif not l.gone then goal({ id = "keep" .. i, x = l.x, y = l.y, r = 180, act = "stand", weight = l.on and 2 or 0.5 }) end
          end
          return
        end
        for i, l in ipairs(c.lamps or {}) do if not l.gone then goal({ id = "lamp" .. i, x = l.x, y = l.y, r = 60, exact = true, act = "take", weight = l.on and 3 or 1.5 }) end end
      end,
      on_soldier_fired = function(_, s) fired[s.id] = W.now() end,
      blind = function(c, from, to)
        if c.dawn or K.apart(from, to.x, to.y) < T.near then return false end
        local at = fired[to.id]
        if at and at <= W.now() and W.now() - at < T.flash or to.onFire == 1 then return false end
        return not light_at(c, to.x, to.y)
      end,
      ground = function(c)
        for _, p in ipairs(c.graves or {}) do
          local soon = p.opens and p.opens - W.now()
          local seen = soon and soon > 0 and soon <= (light_at(c, p.x, p.y) and T.warn.lit or T.warn.dark)
          local shake = seen and sin(W.now() * 40) * 3 or 0
          g.setColor(0.06, 0.05, 0.05)
          g.rectangle("fill", p.x - 24 + shake, p.y - 38, 48, 76)
          if p.shut then g.setColor(0.42, 0.42, 0.44) else g.setColor(0.23, 0.17, 0.12) end
          g.rectangle("fill", p.x - 20 + shake, p.y - 34, 40, 68)
          g.setColor(0.5, 0.5, 0.5)
          g.rectangle("fill", p.x - 16, p.y - 52, 32, 18, 5)
          if seen then S.ring(p.x, p.y, 70, S.RED, 1 - soon / T.warn.lit) end
        end
        for i, l in ipairs(c.lamps or {}) do
          g.setColor(0.07, 0.07, 0.07)
          g.circle("fill", l.x, l.y, 17)
          g.setColor(l.gone and { 0.25, 0.22, 0.2 } or l.on and { 1, 0.93, 0.66 } or { 0.45, 0.45, 0.42 })
          g.circle("fill", l.x, l.y, 11)
          if c.want == i then S.spot(c, "cell", l, "Connect the cell here", 70, T.lamp.move) end
        end
      end,
      lights = function(c)
        for _, l in ipairs(c.dawn and {} or lights(c)) do K.glow(l.x, l.y, l.r * 1.15, 1, 0.85, 0.55, 0.42) end
      end,
      screen = function(c)
        for i, l in ipairs(c.lamps or {}) do
          if not l.gone then
            local x, y = QM.Camera.to_screen(l.x, l.y)
            if x > 0 and x < 1280 and y > 60 and y < 600 then K.label(("Lamp %d%s"):format(i, l.on and "" or ", off") .. (l.hp < T.lamp.hp and (", %d%%"):format(100 * l.hp / T.lamp.hp) or ""), x, y - 38, l.on and S.GOLD or S.GREY) end
          end
        end
      end,
    }
    -- A swarm plays the other side of the night.
    def.turned = function(army) return W.armies[army].control == "synapse" and "vigil_lamps" or nil end
    for key, value in pairs(own) do def[key] = value end
    return def
  end
  local base = night({})
  local function with(first, second) return function(...) first(...) return second(...) end end

  M.rule("long_vigil", "first_night", base)

  local C = T.candles
  M.rule("long_vigil", "candle_night", night({
    how = { WAVES, ("In place of lamps you have a thousand candles, in %d groups of 50. The more of them burn, the more resources come in."):format(C.n),
      ("Every minute the wind blows out one or two groups, and enemies trample others. A soldier who stands beside a group for %d seconds lights it again."):format(C.light),
      GRAVES:gsub("lamplight", "candlelight"), "You lose when no candle is burning any more." },
    setup = function(c, m)
      S.ask(c, "how")
      c.seals, c.coming, c.candles, c.wind = 0, {}, {}, W.now() + C.wind
      graves(c, m)
      for i = 1, C.n do
        local x, y = m.free(m.along("allied", 0.03 + 0.4 * (((i - 1) % 5) / 4)), S.high() * (0.14 + 0.24 * floor((i - 1) / 5)), 40)
        c.candles[i] = { x = x, y = y, on = true }
      end
      m.add("work", { id = "night", spots = {}, seconds = 1, need = false, text = { "Keep some of the candles burning until the sun comes up after wave 30.", false } })
    end,
    pays = function(c)
      local n = 0
      for _, l in ipairs(c.candles or {}) do if l.on then n = n + 1 end end
      return C.pays * n / C.n
    end,
    status = function(c, m)
      local n = 0
      for _, l in ipairs(c.candles or {}) do if l.on then n = n + 1 end end
      return ("%d candles burning, %d enemies"):format(n * 50, m.fit("axis") + m.waiting("axis"))
    end,
    tick = function(c, dt)
      if not c.candles then return end
      local burning = {}
      for i, l in ipairs(c.candles) do
        if l.on and S.count(l.x, l.y, C.step, "axis") > 0 then l.on = nil end
        if l.on then burning[#burning + 1] = l
        elseif S.work(c, "candle" .. i, l.x, l.y, "allied", C.light, dt) then l.on = true end
      end
      if W.now() >= c.wind then
        c.wind = W.now() + C.wind
        for _ = 1, S.rng(2) do if burning[1] then table.remove(burning, S.rng(#burning)).on = nil end end
        S.run().say("The wind is blowing")
      end
      if not burning[1] then
        for _, l in ipairs(c.candles) do if l.on then return end end
        if c.dawn then S.win("The last candle is out, but the sun was already up, and the ship takes you home.") else S.lose("All of the candles are out.") end
      end
    end,
    goals = function(c, side, goal)
      if side == "allied" then
        -- The machine keeps to the rows in the middle, and lights whatever goes out.
        local list = {}
        for i, l in ipairs(c.candles or {}) do
          if not l.on then list[#list + 1] = { i = i, l = l } end
          if l.on and i % 5 == 3 then goal({ id = "keep" .. i, x = l.x, y = l.y, r = 200, act = "stand", weight = 1.5 }) end
        end
        local sent = {}
        for k = 1, min(3, #list) do send(goal, "light" .. list[k].i, list[k].l, sent) end
        return
      end
      local n = 0
      for i, l in ipairs(c.candles or {}) do if l.on and n < 6 then n = n + 1 goal({ id = "candle" .. i, x = l.x, y = l.y, r = C.step, exact = true, act = "take", weight = 1.5 }) end end
    end,
    ground = function(c)
      base.ground(c)
      for i, l in ipairs(c.candles or {}) do
        for k = 1, 25 do
          local a, d = k * 2.4 + i, 6.5 * math.sqrt(k)
          local x, y = l.x + cos(a) * d, l.y + sin(a) * d * 0.8
          g.setColor(0.86, 0.82, 0.7)
          g.rectangle("fill", x - 1.5, y - 5, 3, 7)
          if l.on then g.setColor(1, 0.75, 0.25) g.circle("fill", x, y - 7 + sin(W.now() * 7 + k) * 0.8, 2.4) end
        end
        if not l.on and S.worked(c, "candle" .. i, C.light) > 0 then S.ring(l.x, l.y, 50, S.GOLD, S.worked(c, "candle" .. i, C.light)) end
      end
    end,
    screen = function() end,
  }))

  -- The bell. c.ringer: "alone", "ours" or "silent".
  local function ring(c)
    c.till, c.rung = W.now() + T.bell.seconds, W.now()
    K.bell()
    S.run().say("The bell is ringing")
    for _, one in ipairs(G.all("axis")) do
      one.still = nil
      G.order(one, { x = c.tower.x, y = c.tower.y, run = true })
      K.keep(one, T.bell.seconds)
    end
  end
  M.rule("long_vigil", "the_bell", night({
    how = { WAVES, ("The church bell rings every %d minutes, and for %d seconds all enemies run to the tower. If a soldier of yours stands at the tower for %d seconds, the bell-ringer rings when you tell him to. If an enemy does that first, the bell stays silent."):format(T.bell.every / 60, T.bell.seconds, T.bell.climb), LAMPS, LIGHT, GRAVES, LOST },
    setup = with(base.setup, function(c, m)
      local x, y = m.free(m.along("allied", 0.24), S.high() / 2, 70)
      c.tower, c.ringer, c.rung = { x = x, y = y }, "alone", W.now()
    end),
    tick = with(base.tick, function(c, dt)
      if not c.tower then return end
      if c.ringer == "alone" then
        if S.work(c, "climb", c.tower.x, c.tower.y, "allied", T.bell.climb, dt, 80) then
          c.ringer = "ours"
          S.run().say("The bell-ringer has seen you. He rings when you tell him to")
        elseif S.work(c, "silence", c.tower.x, c.tower.y, "axis", T.bell.silence, dt, 80) and not (c.till and W.now() < c.till + 5) then
          c.ringer = "silent"
          S.run().say("The enemy got to the bell-ringer first")
        elseif W.now() - c.rung >= T.bell.every then ring(c) end
      end
    end),
    buttons = { base.buttons[1], base.buttons[2], base.buttons[3],
      { label = "Ring the bell", text = "For 20 seconds every enemy on the map heads towards the church tower. It works every three minutes.",
        shown = function(c) return c.ringer == "ours" and W.now() - c.rung >= T.bell.every end, press = function(c) ring(c) end } },
    ground = function(c)
      base.ground(c)
      local t = c.tower
      if not t then return end
      g.setColor(0.08, 0.08, 0.09)
      g.rectangle("fill", t.x - 42, t.y - 42, 84, 84)
      g.setColor(0.36, 0.35, 0.36)
      g.rectangle("fill", t.x - 36, t.y - 36, 72, 72)
      g.setColor(0.2, 0.2, 0.22)
      g.polygon("fill", t.x - 36, t.y - 36, t.x + 36, t.y - 36, t.x, t.y)
      g.polygon("fill", t.x - 36, t.y + 36, t.x + 36, t.y + 36, t.x, t.y)
      g.setColor(0.8, 0.62, 0.25)
      g.circle("fill", t.x + (c.till and W.now() < c.till and sin(W.now() * 9) * 9 or 0), t.y, 12)
      if c.ringer == "alone" then S.spot(c, "climb", t, "The bell-ringer is up there", 80, T.bell.climb) end
    end,
  }))

  M.rule("long_vigil", "family_plot", night({
    enemy = function() return "tyranids" end,
    how = { WAVES, ("Dead soldiers of your own lie in %d of the graves, and their names stand over them. The Tyranids need %d seconds to dig one up. They eat him, and then they have %d more Biomass for their support. Kill them while they dig, or seal the grave."):format(T.bodies.n, T.bodies.dig, T.bodies.gives), LAMPS, LIGHT, GRAVES, LOST },
    setup = with(base.setup, function(c)
      c.names = {}
      for _, f in ipairs(W.records.book().fallen) do if f.army == W.side("allied").army and #c.names < T.bodies.n then c.names[#c.names + 1] = f.name end end
      for i = 1, T.bodies.n do c.graves[i].body, c.graves[i].name = true, c.names[i] or "One of yours" end
    end),
    tick = with(base.tick, function(c, dt)
      for i, p in ipairs(c.graves or {}) do
        if p.body and not p.shut and S.work(c, "dig" .. i, p.x, p.y, "axis", T.bodies.dig, dt) then
          p.body = nil
          W.cards.gain("axis", T.bodies.gives, p.x, p.y)
          S.run().say(p.name .. " has been dug up")
        end
      end
    end),
    goals = function(c, side, goal)
      base.goals(c, side, goal)
      if side == "allied" then
        for i, p in ipairs(c.graves or {}) do if p.body and not p.shut and S.worked(c, "dig" .. i, T.bodies.dig) > 0 then goal({ id = "digger" .. i, x = p.x, y = p.y, r = 150, act = "take", weight = 2 }) end end
        return
      end
      for i, p in ipairs(c.graves or {}) do if p.body and not p.shut then goal({ id = "grave" .. i, x = p.x, y = p.y, r = 60, exact = true, act = "take", weight = 1.2 }) end end
    end,
    ground = function(c)
      base.ground(c)
      for i, p in ipairs(c.graves or {}) do
        if p.body then
          K.label(p.name, p.x, p.y - 76, S.BLUE)
          if S.worked(c, "dig" .. i, T.bodies.dig) > 0 then S.ring(p.x, p.y, 60, S.RED, S.worked(c, "dig" .. i, T.bodies.dig)) end
        end
      end
    end,
  }))

  M.rule("long_vigil", "no_dawn", night({
    waves = false, endless = true,
    how = { "There is no sunrise tonight, and no ship. You play until all five lamps are gone, and your score is the number of waves you have survived.", LAMPS, LIGHT, GRAVES, "The enemy smashes the lamps, and nobody can repair them." },
    setup = with(base.setup, function(_, m) m.task("night").text[1] = "Keep at least one lamp. There is no sunrise tonight." end),
    over = function(c, m, n)
      if n % 5 == 0 then
        c.seals = c.seals + 1
        m.say("There is time to seal a grave for good")
      end
    end,
  }))

  -- The other side: the enemy has the lamps.
  M.hidden("vigil_lamps", { kind = "long_vigil", row = "first_night",
    how = { ("It is night, and the enemy has the lamps. Destroy all five before the sun comes up in %d minutes."):format(T.night / 60),
      ("Each lamp that is on shows him everything within %d pixels. In the dark he only sees muzzle flashes, and whoever is right beside him."):format(T.lamp.r),
      "Your creatures smash a lamp by standing next to it, and explosions damage it too.",
      ("He has %d power cells for the five lamps. When a lamp that is on is smashed, he needs %d seconds to light another one."):format(T.lamp.cells, T.lamp.move) },
    panels = { how = S.HOW },
    middle = false, maps = { "grave_field" }, dark = function() return 1 end,
    spec = function(spec) spec.conditions = {} end,
    deal = function(_, o, side, list) if side == "axis" then o.share(list, { { 0.5, from = "objective_b" }, { 0.5, from = "objective_c" } }) end end,
    setup = function(c, m)
      S.ask(c, "how")
      lamps(c, m, 0.45, 0.85)
      m.add("survive", { id = "sunrise", side = "axis", seconds = T.night, least = 0, text = { false, "Destroy all five lamps before the sun comes up." }, wins = { "", "The sun is up, and some of the lamps are still burning." } })
    end,
    every = 0.25,
    tick = function(c, dt)
      if not c.lamps then return end
      wear(c, dt, "allied")
      -- They put the cell of a broken lamp into one that is off.
      if lit_lamps(c) < min(T.lamp.cells, left(c)) then
        c.moving = (c.moving or 0) + dt
        if c.moving >= T.lamp.move then
          c.moving, shone = nil, -1
          for _, l in ipairs(c.lamps) do if not l.gone and not l.on then l.on = true break end end
        end
      end
      if left(c) == 0 then S.win("All five lamps are out, and it is a long time until morning.") end
    end,
    targets = function(c, _, side, goal)
      for i, l in ipairs(c.lamps or {}) do if not l.gone then goal({ id = "lamp" .. i, x = l.x, y = l.y, r = side == "axis" and 200 or 60, act = side == "axis" and "stand" or "take", weight = l.on and 2 or 1 }) end end
    end,
    on_soldier_fired = base.on_soldier_fired, blind = base.blind, ground = base.ground, lights = base.lights, screen = base.screen,
  })
end
