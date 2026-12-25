-- What the later acts of the Guard's story share: small things on the ground, and people who come out of it.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local cos, sin, sqrt = math.cos, math.sin, math.sqrt
local K = {}

function K.apart(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
function K.paint(r, green, b, a) g.setColor(r, green, b, a or 1) end
--- A box with a dark edge round its middle.
function K.box(x, y, w, h, r, green, b)
  g.setColor(0.07, 0.07, 0.07)
  g.rectangle("fill", x - w / 2 - 3, y - h / 2 - 3, w + 6, h + 6)
  g.setColor(r, green, b)
  g.rectangle("fill", x - w / 2, y - h / 2, w, h)
end
--- A hole that something has dug, or the earth over one that has been closed.
function K.hole(x, y, size, closed)
  for i = 0, 10 do
    g.setColor(0.3 + i % 3 * 0.03, 0.26, 0.21)
    g.circle("fill", x + cos(i * 0.571) * size, y + sin(i * 0.571) * size * 0.72, size * 0.24)
  end
  if closed then g.setColor(0.34, 0.3, 0.24) else g.setColor(0.02, 0.02, 0.02) end
  g.ellipse("fill", x, y, size * 0.86, size * 0.62)
end
--- A light that somebody has left on, brighter and darker.
function K.glow(x, y, r, red, green, b)
  local beat = 0.9 + 0.1 * sin(W.now() * 5 + x)
  for i = 1, 4 do
    g.setColor(red, green, b, 0.1 * beat)
    g.circle("fill", x, y, r * i / 4)
  end
end
--- More of the enemy at a spot, when the field has room for them: { { unit, n }, ... }. Their ids, or nil.
function K.come(m, p, units, origin)
  local n = 0
  for _, u in ipairs(units) do n = n + u[2] end
  if W.battle.room("axis") < n then return nil end
  local x, y = m.free(p.x, p.y)
  if W.units[units[1][1]].army == "tyranids" then W.state.third = "tyranids" end
  return (m.put("axis", units, x, y, origin))
end
--- People who don't fight, at a spot, under a name that S.send and S.who know. Sent on their way if `to` says where.
function K.civilians(m, key, n, p, name, to)
  local ids, group = m.put("allied", { { "conscript", n } }, p.x, p.y)
  if not group then return {} end
  group.name, group.third = name, true
  G.fire(group, "hold")
  for _, id in ipairs(ids) do A.by_id(id).wh.uncounted = true end
  W.state.mission.story.people[key] = ids
  if to then S.send(m, key, to, true) end
  return ids
end
--- The same for people of the table who are there from the start.
function K.unarmed(name) for _, id in ipairs(S.ids(name)) do local s = A.by_id(id) if s and not s.wh.character then s.wh.uncounted = true end end end
--- How many of these are dead by now.
function K.dead(side)
  local n = 0
  for _, p in ipairs(W.state.battle.people) do
    local s = p.side == side and not p.off and not p.vehicle and A.by_id(p.id)
    if s and s.dead == 1 then n = n + 1 end
  end
  return n
end
--- Nobody shoots any more, and the enemy stays where he is.
function K.peace()
  for _, group in ipairs(G.all("allied")) do G.fire(group, "hold") end
  for _, group in ipairs(G.all("axis")) do
    G.stop(group)
    G.fire(group, "hold")
    group.still = W.now() + 1e6
  end
end
--- A group of the enemy's has had enough, and leaves over its own edge.
function K.go_home(m, group)
  local ids = {}
  for i, s in ipairs(G.men(group)) do ids[i] = s.id end
  G.fire(group, "hold")
  W.state.mission.story.people["group" .. group.id] = ids
  S.send(m, "group" .. group.id, "far", true)
end

return K
