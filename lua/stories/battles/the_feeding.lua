-- The battles of the Tyranids' story, by id, and what its four acts share. Not in the repository, because they give the story away.
-- What a table can hold is at the top of lua/story_battles.lua, and how one is made in lua/stories/HOW.md.
local W = MnB40k
local A, S = W.army, W.story_battles
local g = love and love.graphics
local cos, sin, max, sqrt = math.cos, math.sin, math.max, math.sqrt

local kit = { notes = "Sel Marchetti, in her notes" }
local HIDDEN = W.id("prey_hidden")            -- the buff of a hunt's prey
local NEAR = 430                               -- an enemy so near keeps those who hide quite still

function kit.apart(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
kit.count = S.count
--- How many of these can still do something.
function kit.fit(ids)
  local n = 0
  for _, id in ipairs(ids) do
    local s = A.by_id(id)
    if s and A.fit(s) then n = n + 1 end
  end
  return n
end
--- Spots of a table, moved to where nothing stands. They keep their names.
function kit.spots(m, list, room)
  local out = {}
  for i, p in ipairs(list) do
    local x, y = S.spot(m, p, room)
    out[i] = { x = x, y = y, name = p.name }
  end
  return out
end
--- Whoever of the player's stands in one of these places is hidden, and keeps still while somebody is near. The task `unseen` is about the
--- others only. How many are hidden.
function kit.hide(m, places, r)
  local out, n = {}, 0
  for _, s in ipairs(A.all("allied")) do
    local inside = false
    for _, p in ipairs(places) do inside = inside or not p.searched and kit.apart(s, p) <= r end
    if inside ~= QM.Buffs.has(s, HIDDEN) then
      if inside then QM.Buffs.give(s, HIDDEN) else QM.Buffs.remove(s, HIDDEN) end
    end
    if inside then
      n = n + 1
      if s.creature and kit.count(s, NEAR, "axis") > 0 then Creatures.freeze(s, 0.9) end
    else out[#out + 1] = s.id end
  end
  local t = m.task("unseen")
  if t then t.who = out end
  return n
end
--- Something goes up: what stands there is hurt, and it burns for a while.
function kit.boom(x, y, burns)
  createExplosion(W.id("card_basilisk"), x, y)
  QM.Map.place("decal", x, y, { image = "deepCrater" })
  if burns then QM.Fire.start(x, y, { size = 6, time = burns }) end
end
--- Seconds since something happened, -1 while it hasn't.
function kit.since(at) return at and W.now() - at or -1 end

-- Pictures, in map coordinates. ---------------------------------------------------------------------------------------------------
function kit.paint(r, green, b, a) g.setColor(r, green, b, a or 1) end
local paint = kit.paint
function kit.ring(x, y, r, red, green, b, a)
  paint(red, green, b, a)
  g.setLineWidth(3)
  g.circle("line", x, y, r)
  g.setLineWidth(1)
end
--- A hole in the ground, or the rubble that fills it.
function kit.hole(x, y, open)
  for i = 1, 11 do
    local a = i * 0.571
    paint(0.3, 0.25, 0.18)
    g.circle("fill", x + cos(a) * 47, y + sin(a) * 34, 13 + i % 3 * 3)
  end
  paint(open and 0.03 or 0.24, open and 0.02 or 0.2, open and 0.02 or 0.15)
  g.ellipse("fill", x, y, 42, 29)
  if open then return end
  for i = 1, 9 do
    paint(0.36 + i % 3 * 0.04, 0.31 + i % 3 * 0.03, 0.24)
    g.circle("fill", x + cos(i * 2.4) * 7 * sqrt(i), y + sin(i * 2.4) * 5 * sqrt(i), 9)
  end
end
--- A pool in which something grows. k: from 0 to 1, how far it is.
function kit.pool(x, y, k, dead)
  local beat = 1 + 0.03 * sin(W.now() * 2)
  for i = 1, 9 do
    local a = i * 0.698
    g.setLineWidth(8)
    paint(0.26, 0.14, 0.2)
    g.line(x + cos(a) * 60, y + sin(a) * 42, x + cos(a + 0.2) * (85 + 55 * k), y + sin(a + 0.2) * (60 + 40 * k))
  end
  g.setLineWidth(1)
  local r = (62 + 34 * k) * (dead and 1 or beat)
  paint(0.24, 0.13, 0.18)
  g.ellipse("fill", x, y, r + 10, r * 0.72 + 8)
  if dead then paint(0.08, 0.06, 0.06) else paint(0.42, 0.5, 0.2) end
  g.ellipse("fill", x, y, r, r * 0.72)
  if dead then return end
  for i = 0, 6 do
    local rise = (W.now() * 0.5 + i * 0.37) % 1
    paint(0.66, 0.74, 0.34, 0.8 * (1 - rise))
    g.circle("fill", x + cos(i * 2.4) * r * 0.6, y + sin(i * 2.4) * r * 0.42, 3 + 9 * rise)
  end
end
--- A mast or a dish on its base.
function kit.mast(t, dish)
  paint(0.06, 0.06, 0.06)
  g.circle("fill", t.x, t.y, 46)
  paint(0.34, 0.35, 0.33)
  g.circle("fill", t.x, t.y, 42)
  if t.gone then
    paint(0.42, 0.43, 0.41)
    g.setLineWidth(9)
    g.line(t.x, t.y, t.x - 150, t.y + 60)
  elseif dish then
    paint(0.62, 0.63, 0.6)
    g.ellipse("fill", t.x, t.y - 12, 58, 40)
    paint(0.4, 0.41, 0.4)
    g.ellipse("fill", t.x + 5, t.y - 14, 46, 30)
    paint(0.75, 0.76, 0.72)
    g.setLineWidth(4)
    g.line(t.x + 5, t.y - 14, t.x + 34, t.y - 50)
  else
    paint(0.14, 0.14, 0.14)
    g.setLineWidth(5)
    for i = 0, 3 do g.line(t.x, t.y, t.x + cos(i * 1.571 + 0.785) * 88, t.y + sin(i * 1.571 + 0.785) * 88) end
    paint(0.56, 0.57, 0.54)
    g.setLineWidth(4)
    for i = 1, 3 do g.rectangle("line", t.x - 9 * i, t.y - 9 * i, 18 * i, 18 * i) end
    paint(1, 0.25, 0.15, 0.55 + 0.45 * sin(W.now() * 3))
    g.circle("fill", t.x, t.y, 7)
  end
  g.setLineWidth(1)
end
--- A chest, a cart, a hatch: a box with a lid. wide and high in pixels.
function kit.box(x, y, wide, high, red, green, b)
  paint(0.06, 0.06, 0.06)
  g.rectangle("fill", x - wide / 2 - 3, y - high / 2 - 3, wide + 6, high + 6)
  paint(red, green, b)
  g.rectangle("fill", x - wide / 2, y - high / 2, wide, high)
  paint(red * 0.6, green * 0.6, b * 0.6)
  g.rectangle("fill", x - wide / 2, y - 2, wide, 4)
end

-- Singing that comes between a node and its brood: m.own.sung, times how far synapse reaches while it goes on. ----------------------------
if Creatures then
  W.swarm.reaches[#W.swarm.reaches + 1] = function(node)
    local own = node.faction == "allied" and W.state.mission and W.state.mission.own
    return own and own.sung or nil
  end
end

local out = {}
for act = 1, 4 do
  for id, b in pairs(W.file("lua/stories/battles/the_feeding/act_" .. act .. ".lua")(kit)) do out[id] = b end
end
return out
