-- What is special about each of the eight fronts of Breach Line. FRONTS[id] = { setup(m), tick(m, dt), blocks(m, c, v), draw(m) }: blocks says
-- whether something keeps a carrier from going on. What they remember is m.own.f.
local W = MnB40k
local A, G, B, V = W.army, W.groups, W.battle, W.vehicles

return function(M)
local F = {}
local FRONTS = {}
F.FRONTS = FRONTS
local Panel = require("mud_and_blood_40000/modes/panel")
local cond = W.conditions.kit
local OWNER = W.id("breach_fronts")
local abs, cos, floor, max, min, sin, sqrt = math.abs, math.cos, math.floor, math.max, math.min, math.sin, math.sqrt
local rng, now = M.rng, W.now
local SIDES = { "allied", "axis" }

-- The numbers.
local N = {
  meet = 210,                                    -- how near two carriers on the causeway get to each other
  people = { every = 90, seen = 20, heals = 25 },
  water = { -20, -40 }, turn = 45,               -- how much slower everybody is, and seconds between two changes of it
  tank = 300, thicket = 40, lock = { warn = 7, crew = 8 },
  bodies = { near = 60, n = 4, every = 6, most = 40 },
  race = { every = 50, n = 4, speed = 420, reach = 42, hurts = { 40, 90 } }, doors = 1,
}
QM.Buffs.define(W.id("breach_water"), { name = "Knee-deep water", move_bonus = N.water[1], stack = false })
QM.Buffs.define(W.id("breach_flood"), { name = "Waist-deep water", move_bonus = N.water[2], stack = false })

local function run() return M.run() end
local function apart(a, x, y) return sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
local function creatures(side) return W.armies[W.side(side).army].creatures == true end

-- One road with a drop on each side.
FRONTS.the_causeway = {
  blocks = function(m, c, v)
    for _, o in ipairs(m.own.carriers) do
      if o ~= c and o.side ~= c.side and (o.x - v.x) * M.way(c) > 0 and abs(o.x - v.x) < N.meet then return true end
    end
    -- And no room to pass one of your own.
    for _, o in ipairs(m.own.carriers) do if o ~= c and o.side == c.side and (o.x - v.x) * M.way(c) > 0 and abs(o.x - v.x) < N.meet and o.road == c.road then return true end end
    return false
  end,
}

-- The people who still live here help whoever does less damage.
FRONTS.nine_streets = {
  setup = function(m) m.own.f.harm, m.own.f.next = { allied = 0, axis = 0 }, now() + N.people.every end,
  tick = function(m)
    local f = m.own.f
    if now() < f.next then return end
    f.next = now() + N.people.every
    local best
    for _, side in ipairs(SIDES) do if not creatures(side) and (not best or f.harm[side] < f.harm[best]) then best = side end end
    if not best or f.harm.allied == f.harm.axis and not creatures("allied") and not creatures("axis") then return end
    f.helps, f.till = best, now() + N.people.seen
    for _, s in ipairs(A.all(best)) do if s.health < s.maxHealth then A.heal(s, N.people.heals) end end
    m.say(best == "allied" and "The people here tell you where the enemy is, and look after your wounded" or "The people here are helping the enemy. You have done more damage")
  end,
  each = function(m)
    local f = m.own.f
    if f.till and now() < f.till then cond.show_all(f.helps, A.all(W.other(f.helps)), 2) end
  end,
}
QM.Events.on("explosion", function(_, x, y)
  local m = type(x) == "number" and run()
  local f = m and m.own.f
  if not f then return end
  if f.harm then
    local e = player.explosions[#player.explosions]
    local by = e and e.qmSide
    if by and f.harm[by] then f.harm[by] = f.harm[by] + 1 end
  end
end, OWNER)

-- Whoever holds the middle says how deep the water is.
local function water(m, deep)
  m.own.f.deep, m.own.f.next = deep, now() + N.turn
  m.say(deep == 0 and "The water is running off" or deep == 1 and "The water is knee-deep everywhere" or "The fields are flooded, and everybody wades")
end
FRONTS.the_dykes = {
  setup = function(m) m.own.f.deep, m.own.f.next = 0, 0 end,
  tick = function(m)
    local f = m.own.f
    local holder = M.sector(m, 4).owner
    -- The machine floods it while it is ahead, and lets the water off when it has to go somewhere.
    if holder and m.machine(holder) and now() >= f.next then
      local ahead = #M.held(m, holder) - #M.held(m, W.other(holder))
      local deep = ahead > 1 and 2 or ahead > 0 and 1 or 0
      if deep ~= f.deep then water(m, deep) end
    end
  end,
  each = function(m)
    local deep = m.own.f.deep
    if deep == 0 then return end
    for _, side in ipairs(SIDES) do
      for _, s in ipairs(A.all(side)) do
        if not (s.creature and s.creature.z and s.creature.z > 20) then QM.Buffs.give(s, W.id(deep == 1 and "breach_water" or "breach_flood"), { time = 1.5 }) end
      end
    end
  end,
  draw = function(m)
    local deep = m.own.f.deep
    if deep == 0 then return end
    local g, h = love.graphics, QM.Camera.height()
    g.setColor(0.18, 0.32, 0.38, deep == 1 and 0.28 or 0.5)
    g.rectangle("fill", 0, 0, player.endLine + 300, h)
    g.setColor(0.6, 0.75, 0.8, 0.25)
    g.setLineWidth(2)
    for i = 1, 90 do
      local x, y = (i * 0.618 % 1) * player.endLine, (i * 0.755 % 1) * h
      g.line(x, y, x + 30 + sin(now() + i) * 12, y + cos(now() * 0.7 + i) * 3)
    end
  end,
}
for deep, label in pairs({ [0] = "Let the water off", "Water to the knees", "Flood the fields" }) do
  Panel.button("breach_line", "water" .. deep, { order = 5 + deep, label = label, text = "Whoever holds sector 4 controls the water. It slows everybody on both sides, and you can change it every " .. N.turn .. " seconds.",
    shown = function() local m = run() return m ~= nil and m.own.front == "the_dykes" and M.sector(m, 4).owner == "allied" and m.own.f.deep ~= deep end,
    enabled = function() local m = run() return m ~= nil and now() >= m.own.f.next, "The gates are still moving" end,
    press = function() water(run(), deep) end })
end

-- A factory that finishes a tank every five minutes, for whoever holds it then.
local function best_vehicle(side)
  local best
  for _, v in pairs(W.data("vehicles")) do if v.army == W.side(side).army and not v.reinforcement and (not best or v.cost > best.cost) then best = v end end
  return best
end
FRONTS.line_forty = {
  setup = function(m) m.own.f.next = N.tank end,
  tick = function(m)
    local f, holder = m.own.f, M.sector(m, 4).owner
    if now() < f.next then return end
    f.next = f.next + N.tank
    if not holder then return m.say("The factory has finished a tank, and nobody was there to take it") end
    local v, b = best_vehicle(holder), M.sector(m, 4).box
    local x, y = (b[1] + b[3]) / 2, M.road_y(m, 1, (b[1] + b[3]) / 2)
    W.missions.park(holder, v.id, x, y)
    m.say(holder == "allied" and "The factory has finished a tank for you" or "The factory has finished a tank for the enemy")
  end,
  screen = function(m) return "The next tank is ready in " .. floor(max(0, m.own.f.next - now()) / 60) .. ":" .. ("%02d"):format(floor(max(0, m.own.f.next - now()) % 60)) end,
}

-- Nobody sees into a sector he isn't in.
FRONTS.kettle_trail = {
  blind = function(m, from, to) return M.at(m, from.x) ~= M.at(m, to.x) end,
  each = function(m)
    -- Somebody of the enemy's stays in sight only where there is one of yours.
    for i = 1, M.rules.T.sectors do
      local z = M.sector(m, i)
      if #W.missions.within("allied", z) == 0 then for _, s in ipairs(W.missions.within("axis", z)) do s.flagged = 0 end end
    end
  end,
}
W.on("ready", function()
  -- CUSTOM: who can see whom on one front. QM checked: as in lua/conditions.lua, which does the same for conditions.
  for _, name in ipairs({ "los2", "los3" }) do
    local see = _G[name]
    _G[name] = function(from, to, ...)
      local m = W.state.mission and W.state.mission.type == "breach_line" and run()
      local front = m and FRONTS[m.own.front]
      if front and front.blind and front.blind(m, from, to) then return false end
      return see(from, to, ...)
    end
  end
end, OWNER)

-- Each sector's airlocks can be opened once.
local function open_lock(m, side, i)
  local f = m.own.f
  if f.used[tostring(i)] or f.opening then return false end
  f.used[tostring(i)], f.opening = true, { i = i, side = side, at = now() + N.lock.warn }
  m.say("The airlocks in sector " .. i .. " are opening. Everybody in it has seven seconds to get out")
  return true
end
F.open_lock = open_lock
FRONTS.the_long_deck = {
  setup = function(m) m.own.f.used = {} end,
  tick = function(m)
    local f = m.own.f
    local o = f.opening
    if o and now() >= o.at then
      f.opening = nil
      local n = 0
      for _, side in ipairs(SIDES) do
        for _, s in ipairs({ unpack(W.missions.within(side, M.sector(m, o.i))) }) do
          for _, p in ipairs(W.state.battle.people) do if p.id == s.id then p.by = "was blown out of an airlock" end end
          QM.Damage.kill(s, { kind = "other" })
          s.x, s.y, n = 10000, 10000, n + 1
        end
      end
      for _, v in ipairs({ unpack(player.deployedVehicles) }) do
        if V.unit(v) and v.dead ~= 1 and M.at(m, v.x) == o.i then
          V.hurt(v, 1e5, { kind = "blast", pen = 9, x = v.x, y = v.y, direct = true })
          n = n + 1
        end
      end
      m.say(n == 0 and "The airlocks have closed again. Nobody was in there" or "The airlocks have blown everybody in sector " .. o.i .. " out into space")
    end
    if o then return end
    for _, side in ipairs(SIDES) do
      if m.machine(side) then
        for _, i in ipairs(M.held(m, side)) do
          local z = M.sector(m, i)
          if not f.used[tostring(i)] and #W.missions.within(W.other(side), z) >= N.lock.crew and #W.missions.within(side, z) <= 3 then return open_lock(m, side, i) end
        end
      end
    end
  end,
  draw = function(m)
    local f, g, h = m.own.f, love.graphics, QM.Camera.height()
    for i = 1, M.rules.T.sectors do
      local b = M.sector(m, i).box
      local x = (b[1] + b[3]) / 2
      for _, y in ipairs({ 26, h - 26 }) do
        g.setColor(0.08, 0.08, 0.09)
        g.rectangle("fill", x - 80, y - 14, 160, 28)
        if f.used[tostring(i)] and not (f.opening and f.opening.i == i) then g.setColor(0.25, 0.25, 0.27) else g.setColor(0.75, 0.55, 0.12) end
        g.rectangle("fill", x - 74, y - 9, 148, 18)
      end
    end
    if f.opening then
      local b = M.sector(m, f.opening.i).box
      g.setColor(1, 0.15, 0.1, 0.14 + 0.12 * sin(now() * 9))
      g.rectangle("fill", b[1], b[2], b[3] - b[1], b[4] - b[2])
    end
  end,
}
Panel.button("breach_line", "airlock", { order = 5, label = "Open an airlock", target = 60, text = "Pick a sector that you hold. Seven seconds later everybody in it is blown out into space, whichever side they are on. Each sector's airlocks open only once.",
  shown = function() local m = run() return m ~= nil and m.own.front == "the_long_deck" end,
  enabled = function() local m = run() return m ~= nil and not m.own.f.opening, "One is opening already" end,
  valid = function(t)
    local m = run()
    local i = M.at(m, t.x)
    if M.sector(m, i).owner ~= "allied" then return false, "You don't hold that sector" end
    return not m.own.f.used[tostring(i)], "The airlocks of this sector have been opened already"
  end,
  press = function(t) local m = run() return open_lock(m, "allied", M.at(m, t.x)) end })

-- The dead stay where they fall and pile up into cover.
FRONTS.ossuary_road = {
  setup = function(m) m.own.f.piles, m.own.f.next = {}, 0 end,
  tick = function(m)
    local f = m.own.f
    if now() < f.next or #f.piles >= N.bodies.most then return end
    f.next = now() + N.bodies.every
    local all = Panel.bodies()
    for _, d in ipairs(all) do
      local n, x, y = 0, 0, 0
      for _, o in ipairs(all) do if apart(o, d.x, d.y) < N.bodies.near then n, x, y = n + 1, x + o.x, y + o.y end end
      if n >= N.bodies.n then
        x, y = x / n, y / n
        local free = true
        for _, p in ipairs(f.piles) do if apart(p, x, y) < 110 then free = false end end
        if free then
          f.piles[#f.piles + 1] = { x = floor(x), y = floor(y) }
          Panel.cover("breach_pile", x, y, { shape = "round", value = 45, radius = 60 })
          return
        end
      end
    end
  end,
  draw = function(m)
    local g = love.graphics
    for _, p in ipairs(m.own.f.piles) do
      g.setColor(0.13, 0.1, 0.09, 0.75)
      g.ellipse("fill", p.x, p.y, 46, 34)
      g.setColor(0.62, 0.58, 0.47)
      for i = 1, 7 do g.circle("fill", p.x + cos(i * 2.4) * i * 5, p.y + sin(i * 2.4) * i * 3.6, 6) end
    end
  end,
}

-- The sectors form a circle, and some Orks have started a race.
FRONTS.da_track = {
  setup = function(m)
    local f, h = m.own.f, QM.Camera.height()
    f.next, f.racers = now() + N.race.every, {}
    -- The two ends lie beside each other: whoever is sent into one of these comes out at the other.
    f.c = { doors = {}, waits = {}, machine = 60 }
    for k, y in ipairs({ h * 0.25, h * 0.75 }) do
      local x1, y1 = m.free(560, y, 40)
      local x2, y2 = m.free(player.endLine - 460, y, 40)
      f.c.doors[k * 2 - 1], f.c.doors[k * 2] = { x = x1, y = y1, to = k * 2 }, { x = x2, y = y2, to = k * 2 - 1 }
    end
  end,
  tick = function(m, dt)
    local f = m.own.f
    M.cards.tunnel().tick(f.c, dt)
    if now() >= f.next then
      f.next = now() + N.race.every
      local d, h = rng(2) == 1 and 1 or -1, QM.Camera.height()
      local y = h * (0.15 + 0.7 * rng())
      for i = 1, N.race.n do f.racers[#f.racers + 1] = { x = d == 1 and -i * 170 or player.endLine + i * 170, y = y + (i % 2) * 70, d = d, look = i } end
      m.say("Here come the racers")
    end
  end,
  frame = function(m, dt)
    local list = m.own.f.racers
    for i = #list, 1, -1 do
      local r = list[i]
      r.x = r.x + r.d * N.race.speed * dt
      r.y = r.y + sin(r.x * 0.006 + r.look) * 90 * dt
      if r.d == 1 and r.x > player.endLine + 200 or r.d == -1 and r.x < -200 then table.remove(list, i)
      else
        A.near(r.x, r.y, N.race.reach, function(s)
          if (s.wh.raced or 0) < now() then
            s.wh.raced = now() + 2
            A.hurt(s, N.race.hurts[1] + rng(N.race.hurts[2] - N.race.hurts[1]), { kind = "vehicle", pen = 1 })
          end
        end)
      end
    end
  end,
  draw = function(m)
    local g, f = love.graphics, m.own.f
    M.cards.tunnel().ground(f.c, -1e5, -1e5, 1e5, 1e5)
    local look = W.looks.vehicle("orks", "warbiker", "evil_sunz")
    local image = look and look.images and (look.images.Base or look.images.body or look.images[""])
    for _, r in ipairs(f.racers) do
      g.setColor(0.45, 0.4, 0.33, 0.35)
      for k = 1, 5 do g.circle("fill", r.x - r.d * k * 26, r.y + sin(k * 3 + r.x * 0.05) * 6, 8 + k * 4) end
      if image then
        g.setColor(1, 1, 1)
        g.draw(image, r.x, r.y, r.d == 1 and -math.pi / 2 or math.pi / 2, 0.5, 0.5, image:getWidth() / 2, image:getHeight() / 2)
      else
        g.setColor(0.1, 0.1, 0.1)
        g.ellipse("fill", r.x, r.y, 34, 15)
        g.setColor(0.75, 0.12, 0.08)
        g.ellipse("fill", r.x, r.y, 28, 10)
        g.setColor(0.3, 0.55, 0.2)
        g.circle("fill", r.x - r.d * 4, r.y, 9)
      end
    end
  end,
}

function F.setup(m)
  m.own.f = {}
  local f = FRONTS[m.own.front]
  if f.setup then f.setup(m) end
end
function F.tick(m, dt)
  local f = FRONTS[m.own.front]
  if f.tick then f.tick(m, dt) end
  if f.each then f.each(m) end
end
function F.blocks(m, c, v)
  local f = FRONTS[m.own.front]
  return f.blocks ~= nil and f.blocks(m, c, v) or false
end
function F.draw(m)
  local f = FRONTS[m.own.front]
  if f.draw then f.draw(m) end
end
W.every(0, function(dt)
  local m = run()
  local f = m and m.own.f and FRONTS[m.own.front]
  if f and f.frame then f.frame(m, dt) end
end, OWNER)
W.on("ready", function()
  QM.Camera.on_screen(function()
    local m = run()
    local f = m and m.own.f and FRONTS[m.own.front]
    if not f or not f.screen then return end
    local g = love.graphics
    g.setColor(0.04, 0.05, 0.05, 0.8)
    g.rectangle("fill", 452, 104, 376, 24)
    W.ui.theme(W.side("allied").army)
    W.ui.text(f.screen(m), 462, 107, 356, 15, W.ui.colors.text, "center")
  end, OWNER)
end, OWNER)
return F
end
