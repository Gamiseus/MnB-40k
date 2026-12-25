-- Conditions about people who aren't soldiers. QM.Civilians has them on the map: who is hit by a stray shot, who burns, who lies
-- there. Where they go and what a dead one costs or feeds is here.
local W = MnB40k
local A = W.army
local K = W.conditions.kit
local floor, max, min, sin, cos, sqrt, pi = math.floor, math.max, math.min, math.sin, math.cos, math.sqrt, math.pi
local g = love.graphics
local apart = K.apart

-- The game's own pictures of people without a uniform. None of them comes by itself: count = 0.
W.on("ready", function()
  local function kind(name, idle, speed)
    QM.Civilians.add(W.id(name), { { count = 0, spawn = "anywhere", speed = speed, looks = {
      { id = name, frames = { idle = idle, pinned = idle ~= "french_pinCover" and "french_pinned" or nil, dead = "french_dead", deadBBQ = "french_deadBBQ" } },
    } } })
  end
  kind("citizen", "french_idle", 45)
  kind("pilgrim", "french_pinCover", 30)
end, "conditions_civilians")

local function living(p) return not p.dead and not p.gone end
local function put(kind, x, y) return QM.Civilians.spawn(x, K.on_map(y), W.id(kind)) end
--- Sends one somewhere, unless he is running for his life.
local function send(p, x, y) if (p.fear or 0) <= 0 then p.tx, p.ty, p.wait = x, y, 0 end end

local EATS, MEAL = 42, 1 / 3
--- What all of them have: Tyranids eat whoever they get hold of, and it feeds their swarm.
local function crowd(def)
  local more = def.tick
  def.every = 0.5
  function def.tick(c, dt)
    if W.side("allied").army == "tyranids" or W.side("axis").army == "tyranids" then
      for _, p in ipairs(QM.Civilians.list()) do
        if not p.gone and not p.bbq then
          local by
          A.near(p.x, p.y, EATS, function(s)
            if A.of(s) == "tyranids" then by = s end
            return by ~= nil
          end)
          if by and not p.dead then QM.Civilians.hurt(p, 120 * dt, by)
          elseif by then
            p.gone, c.eaten = true, (c.eaten or 0) + 1
            W.cards.gain(by.faction, MEAL, p.x, p.y)
          end
        end
      end
    end
    if more then more(c, dt) end
  end
  return def
end

-- They come over the upper edge a few at a time and want to get to the lower one.
local FLOW, MANY = 8, 48
W.condition("people_in_the_way", crowd({
  tick = function(c, dt)
    c.next, c.sent = (c.next or 0) - dt, c.sent or 0
    if c.next <= 0 and c.sent < MANY then
      c.next, c.sent = FLOW, c.sent + 6
      local x = player.endLine * (0.25 + 0.5 * K.rng())
      for i = 1, 6 do put("citizen", x + K.either(120), 34 + i * 6) end
    end
    local y = QM.Camera.height()
    for _, p in ipairs(QM.Civilians.list()) do
      if living(p) then
        if p.y > y - 60 then p.gone, c.safe = true, (c.safe or 0) + 1 else send(p, p.x + 20 * sin(p.hx), y - 32) end
      end
    end
  end,
}))
QM.Events.on("civilian_killed", function(_, by)
  local c = W.conditions.state("people_in_the_way")
  if not c or W.state.result or type(by) ~= "table" or not by.wh or by.wh.army ~= "guard" then return end
  c.cost = (c.cost or 0) + 1
  W.cards.gain(by.faction, -1)
  if by.faction == "allied" then K.tell("Your people have killed a civilian: 1 Command less") end
end, W.id("civilians"))

-- Whatever happens round them, they stay on their knees.
W.condition("pilgrims_at_prayer", crowd({
  start = function(c)
    c.kneels = 0
    for i = 1, 5 do
      local x, y = K.spot(0.12 + 0.13 * i, 0.22 + 0.13 * i)
      y = max(200, min(QM.Camera.height() - 200, y))
      for k = 0, 39 do
        if put("pilgrim", x + (k % 8 - 3.5) * 52 + K.either(9), y + (floor(k / 8) - 2) * 58 + K.either(9)) then c.kneels = c.kneels + 1 end
      end
    end
  end,
  tick = function()
    for _, p in ipairs(QM.Civilians.list()) do
      if living(p) and not p.burn then p.fear, p.pin, p.x, p.y, p.tx, p.ty, p.wait, p.rot = 0, nil, p.hx, p.hy, p.hx, p.hy, 9, 0 end
    end
  end,
}))

local GROWS, MOST, OPENS = 3, 120, 4
W.condition("refugees_at_the_gate", crowd({
  start = function(c)
    local x, y = K.spot(0.38, 0.62)
    c.gate = { x = x, y = max(260, min(QM.Camera.height() - 160, y)), work = 0 }
    c.came = 0
  end,
  tick = function(c, dt)
    local at = c.gate
    if not c.side then
      c.next = (c.next or 0) - dt
      if c.next <= 0 and c.came < MOST then
        c.next = GROWS
        for _ = 1, c.came == 0 and 14 or 2 do
          c.came = c.came + 1
          local far = 34 + 15 * sqrt(c.came)
          local a = pi * (0.1 + 0.8 * K.rng())
          local p = put("citizen", at.x + cos(a) * far * 1.7, at.y + 30 + sin(a) * far)
          if p then p.hx, p.hy = p.x, p.y end
        end
      end
      for _, p in ipairs(QM.Civilians.list()) do if living(p) then send(p, p.hx, p.hy) end end
      local by
      A.near(at.x, at.y, 75, function(s)
        if not s.creature then by = s end
        return by ~= nil
      end)
      at.work = by and at.work + dt or 0
      if at.work >= OPENS then
        c.side, c.leader = by.faction, by.id
        K.tell(by.faction == "allied" and "The gate is open, and the refugees come with you" or "The enemy has opened the gate, and the refugees go with him")
      end
      return
    end
    local s = A.by_id(c.leader)
    if not s or not A.fit(s) then
      -- Whoever of that side is nearest to them.
      local best, near
      for _, o in ipairs(A.all(c.side)) do
        local d = apart(o, at.x, at.y)
        if not near or d < near then best, near = o, d end
      end
      s = best
      c.leader = s and s.id
    end
    for i, p in ipairs(s and QM.Civilians.list() or {}) do
      if living(p) then send(p, s.x + cos(i * 2.4) * 15 * sqrt(i) - 60, s.y + sin(i * 2.4) * 15 * sqrt(i)) end
    end
  end,
  ground = function(c)
    local at = c.gate
    if not at then return end
    for _, side in ipairs({ -1, 1 }) do
      g.setColor(0.27, 0.29, 0.31)
      g.rectangle("fill", side == -1 and at.x - 340 or at.x + 60, at.y - 34, 280, 34)
      g.setColor(0.42, 0.44, 0.46)
      g.rectangle("fill", side == -1 and at.x - 340 or at.x + 60, at.y - 34, 280, 7)
    end
    g.setColor(0.6, 0.48, 0.14, c.side and 0.25 or 1)
    g.rectangle("fill", at.x - 60, at.y - 29, 120, 24)
    K.label(c.side and "Open" or at.work > 0 and "Opening the gate" or "The gate", at.x, at.y - 60)
  end,
}))

-- Half men and half machines, each with something to do between two places. Shoot at one, and all who are near fight back.
local WORKERS, ANGER, STRAY = 14, 380, 0.12
local function provoked(c, x, y, side)
  local n = 0
  for i = #(c.work or {}), 1, -1 do
    local w = c.work[i]
    if apart(w, x, y) < ANGER and W.battle.room(W.other(side)) > 0 then
      table.remove(c.work, i)
      local ids = W.missions.put(W.other(side), { { "combat_servitor", 1 } }, w.x, w.y)
      n = n + #ids
    end
  end
  c.fights = (c.fights or 0) + n
  if n > 0 then K.tell(side == "allied" and "The servitors fight back" or "The servitors have turned on the enemy") end
end
W.condition("servitors_working", {
  every = 0,
  start = function(c)
    c.work = K.areas(WORKERS, 26, 0.14, 0.86)
    for i, w in ipairs(c.work) do
      w.x0, w.y0, w.a = w.x, w.y, 0
      w.x1, w.y1 = K.free(w.x + 130 * cos(i * 2), w.y + 130 * sin(i * 2))
    end
  end,
  tick = function(c, dt)
    for i, w in ipairs(c.work) do
      -- There, some seconds of work, and back.
      local t = (W.now() + i * 3) % 24
      local back = t >= 12
      local tx, ty = back and w.x0 or w.x1, back and w.y0 or w.y1
      local d = apart(w, tx, ty)
      if d > 4 then
        w.a = math.atan2(ty - w.y, tx - w.x)
        w.x, w.y = w.x + cos(w.a) * min(d, 32 * dt), w.y + sin(w.a) * min(d, 32 * dt)
      end
      w.busy = d <= 4
    end
  end,
  -- Nobody aims at them, but a shot that flies past somebody can hit one.
  on_soldier_fired = function(c, s, target)
    local dx, dy = target.x - s.x, target.y - s.y
    local long = max(1, dx * dx + dy * dy)
    for _, w in ipairs(c.work or {}) do
      local t = max(0, min(1.1, ((w.x - s.x) * dx + (w.y - s.y) * dy) / long))
      if apart(w, s.x + dx * t, s.y + dy * t) < w.r and K.rng() < STRAY then return provoked(c, w.x, w.y, s.faction) end
    end
  end,
  on_explosion = function(c, x, y)
    for _, w in ipairs(c.work or {}) do
      if apart(w, x, y) < 90 then
        local last = player.explosions[#player.explosions]
        local side = last and last.qmSide
        if not side then
          -- Nobody knows whose it was: the side that isn't in the middle of it.
          local ours, theirs = 0, 0
          A.near(x, y, 250, function(s) if s.faction == "allied" then ours = ours + 1 else theirs = theirs + 1 end end)
          side = theirs >= ours and "allied" or "axis"
        end
        return provoked(c, x, y, side)
      end
    end
  end,
  ground = K.draws("work", function(w)
    K.figure("combat_servitor", nil, 2, w.busy and "unjam1" or "idle", w.x, w.y, w.a)
    if w.busy and floor(W.now() * 6 + w.x) % 3 == 0 then K.glow(w.x + cos(w.a) * 24, w.y + sin(w.a) * 24, 22, 1, 0.85, 0.5, 0.9) end
  end),
})

local SHOWS = 210
W.condition("hidden_among_us", crowd({
  fits = function() return Creatures ~= nil end,
  start = function(c)
    c.hides = 0
    for i, at in ipairs(K.areas(32, 0, 0.12, 0.86)) do
      local p = put("citizen", at.x, at.y)
      if p and i % 3 == 0 then p.theirs, c.hides = true, c.hides + 1 end
    end
  end,
  tick = function(c)
    for _, p in ipairs(QM.Civilians.list()) do
      if p.theirs and living(p) then
        local near = false
        A.near(p.x, p.y, SHOWS, function() near = true return true end, "allied")
        if near and W.battle.room("axis") > 0 then
          p.gone, c.shown = true, (c.shown or 0) + 1
          spawnBlood({ x = p.x, y = p.y, rotation = 0, faction = "allied" })
          W.missions.put("axis", { { "genestealer", 1 } }, p.x, p.y)
          if c.shown == 1 then K.tell("One of the civilians isn't human") end
        end
      end
    end
  end,
}))

-- What they find there lasts for some battles of the same campaign or mode.
local DOOR, FEEDS = 520, { battles = 3, biomass = 3 }
W.condition("shelter_full", crowd({
  start = function(c)
    local x, y = K.spot(0.5, 0.72)
    c.x, c.y, c.hp = x, max(150, min(QM.Camera.height() - 150, y)), DOOR
  end,
  tick = function(c, dt)
    if c.broken then return end
    local n, guarded = 0, false
    A.near(c.x, c.y, 330, function(s, d) if s.faction == "allied" then if d < 110 then n = n + 1 end elseif d < 150 then guarded = true end end)
    if not guarded then c.hp = c.hp - 7 * min(6, n) * dt end
    if c.hp > 0 then return end
    c.broken = true
    W.store("conditions").shelter = FEEDS.battles
    for i = 1, 40 do put("citizen", c.x + cos(i * 2.4) * 11 * sqrt(i), c.y + 40 + sin(i * 2.4) * 11 * sqrt(i)) end
    QM.Civilians.scare(c.x, c.y, 400)
    K.tell("The shelter is open: there is Biomass for your next three battles")
  end,
  on_explosion = function(c, x, y) if c.hp and not c.broken and apart(c, x, y) < 110 then c.hp = c.hp - 130 end end,
  ground = function(c)
    if not c.x then return end
    local x, y = c.x, c.y
    g.setColor(0.3, 0.31, 0.3)
    g.rectangle("fill", x - 120, y - 74, 240, 148, 12)
    g.setColor(0.42, 0.43, 0.41)
    g.rectangle("fill", x - 106, y - 62, 212, 124, 8)
    g.setColor(c.broken and 0.05 or 0.55, c.broken and 0.05 or 0.44, 0.1)
    g.rectangle("fill", x - 42, y - 32, 84, 64, 5)
    if not c.broken then
      g.setColor(0.2, 0.17, 0.08)
      g.setLineWidth(5)
      g.circle("line", x, y, 17)
      g.line(x - 17, y, x + 17, y)
      if c.hp < DOOR then
        g.setColor(0, 0, 0, 0.7)
        g.rectangle("fill", x - 51, y - 96, 102, 9)
        g.setColor(0.75, 0.2, 0.2)
        g.rectangle("fill", x - 50, y - 95, 100 * max(0, c.hp / DOOR), 7)
      end
    end
    K.label(c.broken and "The shelter is open" or "The shelter", x, y - 122)
  end,
}))
W.on("battle_start", function(fresh)
  local store = W.store("conditions")
  if not fresh or not W.state.battle or (store.shelter or 0) <= 0 or W.side("allied").army ~= "tyranids" then return end
  store.shelter = store.shelter - 1
  W.cards.gain("allied", FEEDS.biomass)
end, "conditions_shelter")
