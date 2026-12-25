-- Conditions about a piece of ground: spots that give something to whoever holds them, and areas that do something to whoever is
-- in them. What the other files need of areas is at the top.
local W = MnB40k
local A, G = W.army, W.groups
local K = W.conditions.kit
local floor, max, min, sin, cos, pi, abs = math.floor, math.max, math.min, math.sin, math.cos, math.pi, math.abs
local g = love.graphics
local apart = K.apart

-- Areas. ----------------------------------------------------------------------------------------------------------------
-- An area is plain data: { x, y, r } or { box = { x0, y0, x1, y1 } }. One with `off` isn't there for now.
function K.inside(p, x, y)
  local b = p.box
  if b then return x >= b[1] and x <= b[3] and y >= b[2] and y <= b[4] end
  return (x - p.x) ^ 2 + (y - p.y) ^ 2 <= p.r * p.r
end
--- The first area of a list that a spot is in.
function K.area_at(list, x, y)
  for _, p in ipairs(list or {}) do if not p.off and K.inside(p, x, y) then return p end end
end
--- Everybody fit, of one side or both. They may be hurt, moved and killed meanwhile.
function K.everybody(fn, side)
  for _, one in ipairs(side and { side } or K.SIDES) do for _, s in ipairs({ unpack(A.all(one)) }) do fn(s) end end
end
--- Every vehicle of ours on the field that stands on the ground.
function K.cars(fn)
  for i = #player.deployedVehicles, 1, -1 do
    local v = player.deployedVehicles[i]
    local def = v and v.dead ~= 1 and W.vehicles.unit(v)
    if def and not def.flies then fn(v, def) end
  end
end
--- Something out of the ground, the weather or the sky hurts him. Armour is no help.
function K.harm(s, amount, kind) A.hurt(s, amount, { kind = kind, pen = 3, paced = true }) end
--- Takes so much of his health, however long battles are made to last.
function K.takes(s, health, kind, by) A.hurt(s, health, { kind = kind, by = by, pen = 3, paced = true }) end
--- Everybody in an area is hit once, and every vehicle: men, cars = how hard.
function K.crush(p, men, cars, kind)
  K.everybody(function(s) if K.inside(p, s.x, s.y) then K.harm(s, men, kind or "crushed") end end)
  if (cars or 0) > 0 then K.cars(function(v) if K.inside(p, v.x, v.y) then W.vehicles.hurt(v, cars, { kind = kind or "crushed", pen = 3, paced = true, x = v.x, y = v.y }) end end) end
end
--- n areas of that size, spread over the map between two shares of its length. ok(x, y): where one may be.
function K.areas(n, r, from, to, ok)
  local out = {}
  for i = 1, n do
    local x, y
    for _ = 1, 12 do
      x, y = K.spot(from + (to - from) * (i - 1) / n, from + (to - from) * i / n)
      if not ok or ok(x, y) then break end
    end
    out[i] = { x = x, y = y, r = r }
  end
  return out
end
--- The spots where a condition's table has put its things, as areas.
function K.laid(id, r, object)
  local out = {}
  for _, o in ipairs(QM.Map.objects({ placed = "condition:" .. W.id(id) })) do
    if not object or o.entry.qmObject == object then out[#out + 1] = { x = o.entry.x, y = o.entry.y, r = r } end
  end
  return out
end

-- Drawing them. -----------------------------------------------------------------------------------------------------------
function K.seen(p, x0, y0, x1, y1)
  local b = p.box
  if b then return b[3] > x0 and b[1] < x1 and b[4] > y0 and b[2] < y1 end
  local r = (p.r or 60) + 60
  return p.x > x0 - r and p.x < x1 + r and p.y > y0 - r and p.y < y1 + r
end
--- For `ground`, `sky` or `lights`: fn(p, c) for each of c[key] that is on the screen.
function K.draws(key, fn)
  return function(c, x0, y0, x1, y1)
    if not x0 then x0, y0, x1, y1 = -1e9, -1e9, 1e9, 1e9 end
    for _, p in ipairs(c[key] or {}) do if not p.off and K.seen(p, x0, y0, x1, y1) then fn(p, c) end end
  end
end
--- An area filled with a colour, { r, g, b, a }. A circle gets an edge that isn't round.
function K.fill(p, col, times)
  g.setColor(col[1], col[2], col[3], (col[4] or 1) * (times or 1))
  if p.box then return g.rectangle("fill", p.box[1], p.box[2], p.box[3] - p.box[1], p.box[4] - p.box[2]) end
  local edge = {}
  for i = 0, 21 do
    local a = i * 2 * pi / 22
    local r = p.r * (0.93 + 0.07 * sin(a * 3 + p.x) + 0.05 * sin(a * 7 + p.y))
    edge[#edge + 1], edge[#edge + 2] = p.x + cos(a) * r, p.y + sin(a) * r
  end
  g.polygon("fill", edge)
end
--- Water, or whatever else flows, with waves on it.
function K.liquid(p, col, wave, times)
  K.fill(p, col, times)
  local b = p.box or { p.x - p.r * 0.7, p.y - p.r * 0.7, p.x + p.r * 0.7, p.y + p.r * 0.7 }
  g.setColor(wave[1], wave[2], wave[3], (wave[4] or 0.5) * (times or 1))
  g.setLineWidth(2)
  local w, h, t = b[3] - b[1], b[4] - b[2], W.now()
  for i = 1, min(90, floor(w * h / 9000)) do
    local x, y = b[1] + (i * 0.618 % 1) * w, b[2] + ((i * 0.7548 + t * 0.006) % 1) * h
    local long = min(26, w / 4) * (0.7 + 0.3 * sin(t * 1.5 + i))
    if x + long < b[3] then g.line(x, y, x + long / 2, y - 3, x + long, y) end
  end
end
K.WATER, K.WAVE = { 0.1, 0.2, 0.26, 0.92 }, { 0.5, 0.65, 0.7, 0.4 }
--- A line of text over a spot.
function K.label(text, x, y, col)
  g.setFont(QM.UI.font(16))
  g.setColor(0, 0, 0, 0.8)
  g.printf(text, x - 149, y + 1, 300, "center")
  g.setColor(col or { 1, 0.85, 0.35 })
  g.printf(text, x - 150, y, 300, "center")
end
--- One of the game's pictures by its name.
function K.picture(name, x, y, size, a)
  local image = rawget(_G, name)
  if not image then return end
  g.setColor(1, 1, 1)
  local k = (size or 60) / max(image:getWidth(), image:getHeight())
  g.draw(image, x, y, a or 0, k, k, image:getWidth() / 2, image:getHeight() / 2)
end

-- Two kinds of condition. ---------------------------------------------------------------------------------------------------
--- Areas that do something: make(c) gives c.areas, hit(c, s, dt, p) for everybody in one, car(c, v, dt, p) for vehicles,
--- buff = what they have meanwhile. roof = true: nothing happens to whoever is under one. The other keys are W.condition's.
function K.patches(def)
  local more, start = def.tick, def.start
  def.every = def.every or 1
  function def.start(c)
    if def.make then c.areas = def.make(c) end
    if start then start(c) end
  end
  if def.hit or def.car or more then
    function def.tick(c, dt)
      if def.hit then
        K.everybody(function(s)
          local p = K.area_at(c.areas, s.x, s.y)
          if p and not (def.roof and not K.in_the_open(s)) then def.hit(c, s, dt, p) end
        end)
      end
      if def.car then
        K.cars(function(v)
          local p = K.area_at(c.areas, v.x, v.y)
          if p then def.car(c, v, dt, p) end
        end)
      end
      if more then more(c, dt) end
    end
  end
  if def.buff then def.hold = function(c, s) return K.area_at(c.areas, s.x, s.y) and def.buff or nil end end
  return def
end

--- Spots that a side can hold: spots(c) gives a list of { x, y, r }, name, take = seconds. gives(c, z, side, dt) runs twice a
--- second for each that somebody holds. z.side is who. The machine sends somebody to those it hasn't got.
function K.held(id, def)
  local more, stop = def.tick, def.stop
  local function zone(i) return W.id(id .. "_" .. i) end
  def.every = def.every or 0.5
  function def.tick(c, dt)
    c.held = c.held or def.spots(c)
    for i, z in ipairs(c.held) do
      -- The zone's own save knows who holds it.
      if not QM.Zones.get(zone(i)) then
        QM.Zones.define(zone(i), { area = { x = z.x, y = z.y, radius = z.r }, name = def.name, take = def.take or 8 })
      end
      z.side = QM.Zones.owner(zone(i))
      if z.side and def.gives then def.gives(c, z, z.side, dt) end
    end
    if more then more(c, dt) end
  end
  function def.stop(c)
    for i = 1, #(c.held or {}) do QM.Zones.remove(zone(i)) end
    if stop then stop(c) end
  end
  def.goals = def.goals or function(c, side, goal)
    for i, z in ipairs(c.held or {}) do
      if z.side ~= side then goal({ id = id .. i, x = z.x, y = z.y, r = z.r, act = "stand", weight = 0.6 }) end
    end
  end
  return def
end
--- One spot in the middle of the map.
local function middle(r)
  return function()
    local at = K.place("objective_b")
    local x, y = K.free(at.x, at.y)
    return { { x = x, y = y, r = r } }
  end
end

--- A side's resource can't rise while `shut`. mem: a table that is saved, for what it had.
function K.no_income(mem, side, shut)
  local book = W.cards.kit.book(side)
  if shut and mem[side] and book.n > mem[side] then book.n = mem[side] end
  mem[side] = book.n
end
--- More heart for everybody on a side.
function K.cheer(side, n)
  K.everybody(function(s)
    s.morale = min(s.maxMorale or 100, (s.morale or 0) + n)
    if side == "axis" then s.momentum = min(100, (s.momentum or 0) + n) end
  end, side)
end

-- Held. -----------------------------------------------------------------------------------------------------------------------
local RELIEF = 480
W.condition("relief_for_one", K.held("relief_for_one", {
  name = "The middle", spots = middle(260),
  tick = function(c)
    if c.sent or W.now() < RELIEF then return end
    local side = c.held[1].side
    c.sent = side or "nobody"
    if not side then return K.tell("Nobody holds the middle, so no reinforcements come") end
    K.arrive(side, K.force(side, 150, "relief_for_one"), nil, "relief_for_one")
    K.tell(side == "allied" and "You hold the middle: reinforcements are here" or "The enemy holds the middle and gets reinforcements")
  end,
  goals = function(c, side, goal)
    local z = c.held and c.held[1]
    if z and not c.sent then goal({ id = "relief_for_one", x = z.x, y = z.y, r = z.r, act = "stand", weight = 0.4 + W.now() / RELIEF }) end
  end,
  screen = function(c, w) if not c.sent then K.clock("Reinforcements for whoever holds the middle in", max(0, RELIEF - W.now()), w) end end,
}))

W.condition("field_hospital", K.held("field_hospital", {
  name = "The field hospital", spots = middle(170),
  gives = function(c, z, side, dt)
    A.near(z.x, z.y, z.r, function(s)
      if s.health < s.maxHealth then
        A.heal(s, 12 * dt)
        c.healed = (c.healed or 0) + 12 * dt
      end
    end, side)
    -- Those who are down and lie at it.
    for _, s in ipairs(player.deployedTroops) do
      if s.faction == side and s.wh and s.dead == 0 and not A.fit(s) and apart(s, z.x, z.y) < z.r then A.raise(s) end
    end
  end,
  ground = K.draws("held", function(z)
    K.picture("tent_floor", z.x, z.y, 190)
    K.picture("tent_roof", z.x, z.y, 190)
    g.setColor(0.8, 0.12, 0.1)
    g.rectangle("fill", z.x - 7, z.y - 24, 14, 48)
    g.rectangle("fill", z.x - 24, z.y - 7, 48, 14)
  end),
}))

local function crates(z, n)
  for i = 0, n - 1 do K.picture(i % 3 == 1 and "ammoCrateLargeClosed" or "crate" .. (i % 3 + 1), z.x + (i % 4 - 1.5) * 44, z.y + (floor(i / 4) - 0.5) * 48, 44, i * 0.3) end
end
W.condition("cut_off", K.held("cut_off", {
  name = "The supply depot", every = 0.25, spots = middle(190),
  tick = function(c)
    c.had = c.had or {}
    for _, side in ipairs(K.SIDES) do K.no_income(c.had, side, c.held[1].side ~= side) end
  end,
  ground = K.draws("held", function(z) crates(z, 8) end),
}))

W.condition("water_rights", K.held("water_rights", {
  name = "The well", take = 6, spots = function() return K.laid("water_rights", 190) end,
  gives = function(_, z, side, dt) A.near(z.x, z.y, z.r + 60, function(s) A.heal(s, 3 * dt) end, side) end,
}))

-- Somebody goes down in the ring by the hand of somebody else who stands in it.
local function won(c, s, by)
  local r = c.ring
  if not (r and by and by.x and by.faction ~= s.faction and K.inside(r, s.x, s.y) and K.inside(r, by.x, by.y)) or c.counted == s.id then return end
  c.counted, c.fights = s.id, (c.fights or 0) + 1
  K.cheer(by.faction, 15)
  K.tell(by.faction == "allied" and by.name .. " has won a fight in the ring" or "The enemy has won a fight in the ring")
end
W.condition("ring_in_the_way", {
  start = function(c) c.ring = middle(190)()[1] end,
  on_soldier_down = won, on_soldier_dead = won,
  goals = function(c, _, goal) if c.ring then goal({ id = "ring", x = c.ring.x, y = c.ring.y, r = c.ring.r, act = "stand", weight = 0.4 }) end end,
  ground = function(c)
    local r = c.ring
    if not r then return end
    K.fill(r, { 0.33, 0.24, 0.15, 0.9 })
    for i = 1, 14 do
      local a, d = i * 2.4, r.r * (i * 0.618 % 1) * 0.8
      g.setColor(0.35, 0.05, 0.04, 0.5)
      g.circle("fill", r.x + cos(a) * d, r.y + sin(a) * d, 7 + i % 5 * 3)
    end
    for i = 0, 19 do
      local a, b = i * pi / 10, (i + 1) * pi / 10
      g.setColor(0.5, 0.38, 0.2)
      g.setLineWidth(5)
      if i % 5 ~= 0 then g.line(r.x + cos(a) * r.r, r.y + sin(a) * r.r, r.x + cos(b) * r.r, r.y + sin(b) * r.r) end
      g.setColor(0.75, 0.15, 0.1)
      g.circle("fill", r.x + cos(a) * r.r, r.y + sin(a) * r.r, 8)
    end
  end,
})

local BUILT = 360
W.condition("assembly_complete", K.held("assembly_complete", {
  name = "The end of the line", spots = middle(180),
  tick = function(c)
    local z = c.held[1]
    if c.made or W.now() < BUILT or not z.side then return end
    c.made = W.armies[W.side(z.side).army].tanks[1]
    W.missions.park(z.side, c.made, K.free(z.x, z.y))
    K.tell(z.side == "allied" and "A finished tank rolls off the line, and it is yours" or "A finished tank rolls off the line for the enemy")
  end,
  ground = K.draws("held", function(z, c)
    for i = 0, 5 do
      g.setColor(0.2, 0.2, 0.22)
      g.rectangle("fill", z.x + 40 + i * 70, z.y - 62, 66, 124)
      g.setColor(0.55, 0.45, 0.12)
      g.rectangle("fill", z.x + 40 + i * 70, z.y - 62, 66, 8)
      g.rectangle("fill", z.x + 40 + i * 70, z.y + 54, 66, 8)
    end
    if not c.made then
      -- What there is of it moves along with the time.
      local x = z.x + 400 - 330 * min(1, W.now() / BUILT)
      g.setColor(0.32, 0.36, 0.28)
      g.rectangle("fill", x - 50, z.y - 32, 100, 64)
      g.setColor(0.42, 0.46, 0.36)
      if W.now() > BUILT / 2 then g.circle("fill", x, z.y, 22) end
    end
  end),
  screen = function(c, w) if not c.made and W.now() < BUILT then K.clock("The tank is finished in", BUILT - W.now(), w) end end,
}))

local BORN = 30
local function pool(z)
  K.liquid(z, { 0.42, 0.5, 0.12, 0.85 }, { 0.7, 0.8, 0.3, 0.6 })
  for i = 1, 7 do
    local k = (W.now() * 0.6 + i * 0.37) % 1
    g.setColor(0.75, 0.85, 0.35, 1 - k)
    g.circle("line", z.x + z.r * 0.5 * cos(i * 2.4), z.y + z.r * 0.5 * sin(i * 2.4), 4 + 12 * k)
  end
end
W.condition("pool_war", K.held("pool_war", {
  name = "The spawning pool",
  spots = function()
    local out = K.areas(2, 130, 0.22, 0.46)
    for _, p in ipairs(K.areas(2, 130, 0.54, 0.78)) do out[#out + 1] = p end
    return out
  end,
  gives = function(c, z, side, dt)
    z.wait = (z.wait or BORN) - dt
    if z.wait > 0 then return end
    z.wait = BORN
    if W.battle.room(side) < 5 then return end
    c.born = c.born or { allied = 0, axis = 0 }
    c.born[side] = c.born[side] + 5
    K.arrive(side, { { unit = K.rng(2) == 1 and "termagant" or "hormagaunt", n = 5 } }, K.box(z.x, z.y, 8), "pool_war")
  end,
  ground = K.draws("held", pool),
}))

-- What either earns goes on the pile, and whoever holds the pile has all of it in his hand.
W.condition("winner_takes_the_lot", K.held("winner_takes_the_lot", {
  name = "Da Pile", every = 0.25, spots = middle(150),
  tick = function(c)
    c.pile, c.had = c.pile or 0, c.had or { allied = 0, axis = 0 }
    for _, side in ipairs(K.SIDES) do c.pile = max(0, c.pile + W.cards.kit.book(side).n - c.had[side]) end
    for _, side in ipairs(K.SIDES) do
      local book, most = W.cards.kit.book(side), select(2, W.cards.has(side))
      book.n = c.held[1].side == side and min(most, c.pile) or 0
      c.had[side] = book.n
    end
  end,
  ground = K.draws("held", function(z, c)
    for i = 1, min(60, 12 + floor(c.pile or 0) * 3) do
      local a, d = i * 2.4, 7 * math.sqrt(i)
      g.setColor(0.9 - i % 3 * 0.08, 0.86 - i % 3 * 0.08, 0.68)
      g.polygon("fill", z.x + cos(a) * d - 5, z.y + sin(a) * d - 4, z.x + cos(a) * d + 6, z.y + sin(a) * d - 3, z.x + cos(a) * d, z.y + sin(a) * d + 11)
    end
    K.label(("%d teef"):format(c.pile or 0), z.x, z.y - 95)
  end),
}))

-- Creatures who reach a pyre put it out, and somebody who stays there lights it again.
local PYRE, LIGHTS = 260, 8
W.condition("hold_the_pyres", {
  every = 0.25,
  start = function(c)
    c.pyres = K.areas(3, 110, 0.36, 0.64)
    for _, p in ipairs(c.pyres) do p.hp = PYRE end
  end,
  tick = function(c, dt)
    local lit = false
    for _, p in ipairs(c.pyres) do
      local ours, theirs = 0, 0
      A.near(p.x, p.y, 150, function(s) if s.faction == "allied" then ours = ours + 1 else theirs = theirs + 1 end end)
      if p.hp > 0 then
        p.hp = min(PYRE, p.hp - 7 * min(6, theirs) * dt)
        if p.hp <= 0 then
          p.hp, p.work = 0, 0
          K.tell("A pyre has gone out")
        end
      elseif ours > 0 and theirs == 0 then
        p.work = p.work + dt
        if p.work >= LIGHTS then
          p.hp = PYRE
          K.tell("The pyre burns again")
        end
      end
      lit = lit or p.hp > 0
      if p.hp > 0 then A.near(p.x, p.y, 55, function(s) K.harm(s, 9 * dt, "fire") end) end
    end
    c.lit, c.had = lit, c.had or {}
    K.no_income(c.had, "axis", lit)
  end,
  goals = function(c, side, goal)
    for i, p in ipairs(side == "axis" and c.pyres or {}) do
      if p.hp > 0 then goal({ id = "pyre" .. i, x = p.x, y = p.y, r = 120, act = "take", weight = 0.5 }) end
    end
  end,
  ground = K.draws("pyres", function(p)
    K.fill({ x = p.x, y = p.y, r = 62 }, { 0.09, 0.08, 0.07, 0.9 })
    for i = 1, 11 do K.picture("french_deadBBQ", p.x + cos(i * 2.4) * 9 * math.sqrt(i), p.y + sin(i * 2.4) * 8 * math.sqrt(i), 46, i) end
  end),
  sky = K.draws("pyres", function(p)
    if p.hp <= 0 then return K.label("Out", p.x, p.y - 80, { 0.8, 0.8, 0.8 }) end
    K.flames(p.x, p.y, 58)
  end),
})

-- Fire that is only drawn: r is how wide.
function K.flames(x, y, r)
  local t = W.now()
  g.setBlendMode("add")
  K.glow(x, y, r * 2.6, 0.9, 0.4, 0.1, 0.35)
  for i = 1, 9 do
    local k = (t * 1.1 + i * 0.37) % 1
    local a = i * 2.4
    K.glow(x + cos(a) * r * 0.6 * (1 - k * 0.5), y + sin(a) * r * 0.4 - k * r * 1.2, r * (0.65 - 0.45 * k), 1, 0.65 - 0.4 * k, 0.12, 0.75 * (1 - k))
  end
  g.setBlendMode("alpha")
end

-- Areas that hurt. ----------------------------------------------------------------------------------------------------------
-- The high places of the map, where it has any.
local function high(x, y)
  for _, kind in ipairs({ "heights", "high_road" }) do if K.area_at(QM.Maps.areas(kind), x, y) then return true end end
  return false
end
local function soft(p, col, times)
  for i = 1, 6 do
    local a = i * 1.05 + W.now() * 0.04
    K.glow(p.x + cos(a) * p.r * 0.45, p.y + sin(a) * p.r * 0.45, p.r * 0.85, col[1], col[2], col[3], col[4] * (times or 1))
  end
end
W.condition("heavy_smog", K.patches({
  roof = true,
  make = function() return K.areas(9, 330, 0.14, 0.86, function(x, y) return not high(x, y) end) end,
  hit = function(_, s, dt) if not high(s.x, s.y) then K.harm(s, 1.5 * dt, "gas") end end,
  sky = K.draws("areas", function(p) soft(p, { 0.5, 0.46, 0.2, 0.3 }) end),
}))

-- Every five seconds in one takes a tenth of what he had at first.
local STAYS = 5
W.condition("sick_ground", K.patches({
  every = 0.5,
  make = function() return K.areas(9, 180, 0.14, 0.86) end,
  hit = function(_, s, dt)
    s.wh.sick, s.wh.sound = (s.wh.sick or 0) + dt, s.wh.sound or s.maxHealth
    if s.wh.sick < STAYS then return end
    s.wh.sick = 0
    s.maxHealth = max(15, s.maxHealth - s.wh.sound / 10)
    s.health = min(s.health, s.maxHealth)
    floatyText(s, "Radiation")
  end,
  ground = K.draws("areas", function(p) K.fill(p, { 0.22, 0.3, 0.1, 0.55 }) end),
  sky = K.draws("areas", function(p)
    g.setBlendMode("add")
    soft(p, { 0.25, 0.75, 0.15, 0.1 + 0.03 * sin(W.now() * 2 + p.x) })
    g.setBlendMode("alpha")
  end),
}))

local DISSOLVES = 6
W.condition("digestion_pools", K.patches({
  make = function() return K.laid("digestion_pools", 235) end,
  tick = function(c, dt)
    for i = #player.deco, 1, -1 do
      local d = player.deco[i]
      if d.name:find("_dead", 1, true) and K.area_at(c.areas, d.x, d.y) then
        d.size = d.size - 5.1 / DISSOLVES * dt
        if d.size <= 0.6 then
          table.remove(player.deco, i)
          c.gone = (c.gone or 0) + 1
        end
      end
    end
  end,
  ground = K.draws("areas", pool),
}))

-- c.safe = where nothing happens. Everybody else loses so much in a second.
local function outside(hurts, kind, safe)
  return function(c, dt)
    K.everybody(function(s) if not K.area_at(c.safe, s.x, s.y) and not (safe and safe(c, s)) then K.harm(s, hurts * dt, kind) end end)
  end
end
W.condition("rad_leak", {
  every = 2,
  start = function(c)
    c.safe = {}
    for i, p in ipairs(K.areas(6, 0, 0.08, 0.92)) do
      local x, y = p.x, max(130, min(QM.Camera.height() - 130, p.y))
      c.safe[i] = { box = { x - 170, y - 115, x + 170, y + 115 } }
    end
  end,
  tick = outside(0.3, "radiation"),
  ground = K.draws("safe", function(p)
    local b = p.box
    K.fill(p, { 0.2, 0.25, 0.28, 0.9 })
    g.setColor(0.75, 0.68, 0.2)
    g.setLineWidth(6)
    g.rectangle("line", b[1], b[2], b[3] - b[1], b[4] - b[2])
    for i = 0, 5 do
      g.setColor(0.32, 0.38, 0.42)
      g.rectangle("fill", b[1] + 20 + i * 52, b[2] + 12, 44, 26)
      g.setColor(0.35, 0.85, 0.5, 0.6 + 0.4 * sin(W.now() * 3 + i))
      g.rectangle("fill", b[1] + 26 + i * 52, b[2] + 17, 20, 9)
    end
    K.label("Control room", (b[1] + b[3]) / 2, b[4] - 28)
  end),
  screen = function(_, w, h)
    g.setColor(0.35, 0.6, 0.1, 0.07 + 0.02 * sin(W.now() * 2))
    g.rectangle("fill", 0, 0, w, h)
  end,
})

local WARMTH = 230
W.condition("heat_is_life", {
  every = 2,
  start = function(c) c.safe = K.areas(12, WARMTH, 0.03, 0.97) end,
  tick = outside(0.4, "cold", function(_, s)
    for _, f in ipairs(player.fire) do if apart(s, f.x, f.y) < WARMTH then return true end end
    for _, v in ipairs(player.deployedVehicles) do
      if v.wh and v.dead ~= 1 and not v.wh.disabled and (v.wh.stalled or 0) <= W.now() and apart(s, v.x, v.y) < 190 then return true end
    end
    return W.vehicles.of(s) ~= nil
  end),
  ground = K.draws("safe", function(p)
    g.setColor(0.13, 0.12, 0.12)
    g.circle("fill", p.x, p.y, 21)
    g.setColor(0.9, 0.4, 0.1)
    g.circle("fill", p.x, p.y, 14)
    g.setColor(1, 0.6, 0.25, 0.25)
    g.setLineWidth(2)
    g.circle("line", p.x, p.y, p.r)
  end),
  sky = K.draws("safe", function(p) K.flames(p.x, p.y, 24) end),
  screen = function(_, w, h)
    g.setColor(0.75, 0.87, 1, 0.1)
    g.rectangle("fill", 0, 0, w, h)
  end,
})

W.condition("noon", {
  every = 2,
  tick = outside(0.4, "heat", function(_, s) return (s.wh.armour or 0) < 2 or not K.in_the_open(s) end),
  screen = function(_, w, h)
    g.setColor(1, 0.85, 0.5, 0.13)
    g.rectangle("fill", 0, 0, w, h)
  end,
})

local BOTHERS, still = 15, {}
W.condition("insects", {
  enter = function() still = {} end,
  tick = function(_, dt)
    K.everybody(function(s)
      still[s.id] = s.moving == 1 and 0 or (still[s.id] or 0) + dt
      if still[s.id] > BOTHERS then K.harm(s, 0.6 * dt, "insects") end
    end)
  end,
  sky = function()
    local t = W.now()
    K.everybody(function(s)
      if (still[s.id] or 0) <= BOTHERS or s.faction == "axis" and s.flagged <= 0 then return end
      g.setColor(0.08, 0.08, 0.05, 0.85)
      for i = 1, 14 do g.circle("fill", s.x + 24 * sin(t * (3 + i % 4) + i * 2), s.y - 8 + 20 * cos(t * (4 + i % 3) + i), 1.7) end
    end)
  end,
})

-- Areas that move, hide or raise. -----------------------------------------------------------------------------------------------
local BELT = 34
local function carried(c, s, dt, p)
  local dx = p.way * BELT * dt
  if s.x + dx < 340 or s.x + dx > player.endLine - 40 then return end
  s.x, s.targetx = s.x + dx, (s.targetx or s.x) + dx
  local post = s.wh.post
  if post then post.x = post.x + dx end
  c.moved = (c.moved or 0) + abs(dx)
end
W.condition("the_line_is_moving", K.patches({
  every = 0,
  make = function()
    local high_, out = QM.Camera.height(), {}
    for i = 1, 3 do
      local y, x = high_ * (0.25 * i), player.endLine * (0.24 + 0.05 * i)
      out[i] = { box = { x, y - 48, x + player.endLine * 0.42, y + 48 }, way = i % 2 == 0 and -1 or 1 }
    end
    return out
  end,
  hit = carried, car = carried,
  ground = function(c, x0, y0, x1, y1)
    for _, p in ipairs(c.areas or {}) do
      local b = p.box
      if K.seen(p, x0, y0, x1, y1) then
        K.fill(p, { 0.16, 0.16, 0.17, 0.95 })
        g.setColor(0.6, 0.5, 0.15)
        g.rectangle("fill", b[1], b[2], b[3] - b[1], 6)
        g.rectangle("fill", b[1], b[4] - 6, b[3] - b[1], 6)
        g.setLineWidth(5)
        g.setColor(0.4, 0.4, 0.42)
        local from = b[1] + (W.now() * BELT * p.way) % 70
        for x = from + 70 * floor(max(0, x0 - from) / 70), min(b[3] - 20, x1), 70 do
          g.line(x, b[2] + 14, x + 16 * p.way, (b[2] + b[4]) / 2, x, b[4] - 14)
        end
      end
    end
  end,
}))

W.condition("trail_of_scent", K.patches({
  fits = function() return Creatures ~= nil end,
  make = function()
    local out, x, y = {}, 420, QM.Camera.height() * (0.3 + 0.4 * K.rng())
    while x < player.endLine - 200 do
      out[#out + 1] = { x = x, y = y, r = 125 }
      x, y = x + 105, K.on_map(max(130, min(QM.Camera.height() - 130, y + K.either(75))))
    end
    return out
  end,
  blind = function(c, _, to) return to.creature ~= nil and to.faction == "allied" and K.area_at(c.areas, to.x, to.y) ~= nil end,
  ground = K.draws("areas", function(p)
    K.glow(p.x, p.y, p.r * 1.2, 0.6, 0.25, 0.65, 0.24)
    for i = 1, 3 do
      local a = i * 2.1 + p.x
      K.glow(p.x + cos(a) * 60, p.y + sin(a) * 60, 9, 0.9, 0.5, 0.95, 0.5 + 0.3 * sin(W.now() * 2 + p.x + i))
    end
  end),
}))

K.buff("on_the_ridge", { name = "On high ground", detect_bonus = 40 })
-- His gun gets a quarter further up there, and as far as before when he is down again.
local FURTHER = 1.25
--- Areas from which one sees and shoots further.
function K.heights(def)
  local more = def.tick
  def.every, def.buff = 0.5, "on_the_ridge"
  function def.tick(c, dt)
    K.everybody(function(s)
      local gun, up = s.weapon, K.area_at(c.areas, s.x, s.y) ~= nil
      if not gun or s.creature then return end
      local full = s.wh.reaches
      if up and not (full and full[1] == gun.tag) and (tonumber(gun.range) or 0) > 60 then
        s.wh.reaches = { gun.tag, gun.range }
        gun.range = floor(gun.range * FURTHER)
      elseif not up and full then
        if full[1] == gun.tag then gun.range = full[2] end
        s.wh.reaches = nil
      end
    end)
    if more then more(c, dt) end
  end
  return K.patches(def)
end
local function slope(b)
  local w = b[3] - b[1]
  for i = 0, 7 do
    g.setColor(0.85, 0.78, 0.6, 0.035)
    g.rectangle("fill", b[1] + i * 14, b[2], w - i * 28, b[4] - b[2])
  end
  g.setLineWidth(2)
  for y = b[2] + 20, b[4], 34 do
    g.setColor(0, 0, 0, 0.35)
    g.line(b[1], y, b[1] + 30, y + 6)
    g.line(b[3], y, b[3] - 30, y + 6)
  end
end
W.condition("high_ground", K.heights({
  make = function() local x = player.endLine / 2 return { { box = { x - 260, 0, x + 260, QM.Camera.height() } } } end,
  ground = K.draws("areas", function(p) slope(p.box) end),
}))

local CLOSE = 130
W.condition("smokestack_street", K.patches({
  make = function()
    local high_, long = QM.Camera.height(), player.endLine
    return { { box = { long * 0.14, high_ * 0.16, long * 0.86, high_ * 0.16 + 200 } }, { box = { long * 0.14, high_ * 0.84 - 200, long * 0.86, high_ * 0.84 } } }
  end,
  blind = function(c, from, to) return K.area_at(c.areas, to.x, to.y) ~= nil and apart(from, to.x, to.y) > CLOSE end,
  sky = function(c, x0, _, x1)
    -- Over roofs nobody says what is on the screen.
    local cx = QM.Camera.to_map(640, 360)
    x0, x1 = x0 or cx - 2600, x1 or cx + 2600
    for _, p in ipairs(c.areas or {}) do
      local b, t = p.box, W.now()
      for x = max(b[1], x0 - x0 % 80), min(b[3], x1), 80 do
        for k = 0, 1 do K.glow(x + 30 * sin(t * 0.3 + x), b[2] + 55 + k * 90 + 14 * sin(t * 0.4 + x + k), 125, 0.36, 0.34, 0.32, 0.5) end
      end
    end
  end,
}))
