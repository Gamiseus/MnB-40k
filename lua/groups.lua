-- Groups: who belongs to one, how it moves, stands and fires, its skills, and the player's hands on it.
local W = MnB40k
local A = W.army
local G = {}
local OWNER = W.id("groups")
local abs, atan2, ceil, cos, floor, max, min, pi, rad, sin, sqrt =
  math.abs, math.atan2, math.ceil, math.cos, math.floor, math.max, math.min, math.pi, math.rad, math.sin, math.sqrt

local GAP = 45            -- pixels between two men. Within 20 the game takes points off a man's aim
local RANK = 12           -- a longer line stands in ranks
local STEP = 0.25         -- seconds between two looks at a group
local SHORT = 150         -- up to here everybody just walks to his place
local AHEAD = 60          -- on the march each heads for a spot this far beyond his place, so nobody stops and starts
local GIVE_UP = 5         -- seconds the others wait for one who gets no nearer
local COVER = 55          -- how far from his place a man goes for cover
local INSET = 14          -- and how far into it: the game lets a man stop up to 10 pixels short of his spot
local LEAP = 180          -- how far half a section falls back while the other half fires
local LEADERLESS = 10     -- seconds until somebody takes over from a dead Sergeant

local controls = {}
local walk = setmetatable({}, { __mode = "k" })     -- by soldier: where he marches and how fast

--- How a kind of group obeys. All functions are optional, and what a kind leaves out it does as a section does:
--- order(g, o)          it was told something, and o stands in g.order. false: it doesn't do it
--- tick(g, dt, men)     four times a second. men: those who are fit and not taken over, the leader first
--- stop(g)
--- leader_dead(g)       asked until it returns the soldier who leads from now on
--- joins(g, s)          whether a soldier nobody leads may come to it
--- count_text(g)        what its portrait says in place of the number, and true for a warning
--- obeys(g)             whether it listens while it has no leader
--- leader_skills = true: its buttons are the leader's alone
--- drill = true: the player gives it a shape and says when it may shoot. This one isn't taken from the section.
function W.control(kind, def)
  controls[kind] = setmetatable(def, { __index = function(_, key) return kind ~= "section" and key ~= "drill" and controls.section and controls.section[key] or nil end })
end

-- Who is in one. --------------------------------------------------------------------------------------------------------
local kept, index = nil, {}
local function state()
  local st = W.state.groups
  if not st then
    st = { last = 0, list = {} }
    W.state.groups = st
  end
  if st ~= kept then            -- a new battle, or one that was loaded
    kept, index = st, {}
    for _, g in ipairs(st.list) do index[g.id] = g end
  end
  return st
end

function G.get(id)
  state()
  return index[id]
end
function G.of(s)
  local g = s.wh and s.wh.group and G.get(s.wh.group)
  return g or nil
end
--- The groups of a side in the order they were made, or of both.
function G.all(side)
  local out = {}
  for _, g in ipairs(state().list) do if not side or g.side == side then out[#out + 1] = g end end
  return out
end

--- Puts a group before another in the order of its side, or after it.
function G.move_before(g, other, after)
  local list = state().list
  for i, e in ipairs(list) do if e == g then table.remove(list, i) break end end
  for i, e in ipairs(list) do if e == other then table.insert(list, after and i + 1 or i, g) break end end
end

local function machine(id)
  for _, v in ipairs(player.deployedVehicles) do if v.id == id then return v end end
end
local function thing(id) return A.by_id(id) or machine(id) end
local function alive(e) return e.dead ~= 1 and e.health > (e.weapon and 10 or 0) and e.y < 10000 end

--- Its people who can do something now, the leader first. Without the one the player has taken over and those who ride in something.
function G.men(g)
  local men, find = {}, g.kind == "vehicle" and machine or A.by_id
  for i = 0, #g.members do
    local id = i == 0 and g.leader or i > 0 and g.members[i] ~= g.leader and g.members[i]
    local s = id and id ~= g.taken and find(id)
    if s and alive(s) and not (s.wh and s.wh.ride) then men[#men + 1] = s end
  end
  return men
end
--- The middle of them, or nil when nobody is fit.
function G.centre(g, men)
  men = men or G.men(g)
  local x, y = 0, 0
  for _, s in ipairs(men) do x, y = x + s.x, y + s.y end
  if men[1] then return x / #men, y / #men end
  local v = W.vehicles.riding(g)
  if v then return v.x, v.y end
end

local function has(g, id) for i, own in ipairs(g.members) do if own == id then return i end end end
local function gone(g)
  local st = state()
  for i, other in ipairs(st.list) do if other == g then table.remove(st.list, i) break end end
  index[g.id] = nil
  W.emit("group_gone", g)
end
--- The table of its kind, or of another one that g.control names.
function G.control(g) return controls[g.control or g.kind] end
local function drop(g, s)
  local i = has(g, s.id)
  if not i then return end
  table.remove(g.members, i)
  walk[s], g.dealt = nil, nil
  if g.taken == s.id then g.taken = nil end
  if g.leader == s.id then g.leader = nil end
  if #g.members == 0 then gone(g) end
end
local function enter(g, s)
  if G.of(s) and G.of(s) ~= g then G.leave(s) end
  g.members[#g.members + 1] = s.id
  s.wh = s.wh or {}
  s.wh.group, s.wh.post, g.dealt = g.id, { x = s.x, y = s.y }, nil
end

--- A new group. Its people stay where they stand until it is told something.
function G.make(side, kind, leader, members)
  local st = state()
  st.last = st.last + 1
  if not controls[kind] then kind = "section" end
  local g = { id = st.last, side = side, kind = kind, leader = leader.id, members = {}, name = leader.name, shape = "line", fire = "will", itch = 0 }
  st.list[#st.list + 1], index[g.id] = g, g
  enter(g, leader)
  for _, s in ipairs(members or {}) do if s ~= leader then enter(g, s) end end
  -- One who leads people of another kind is missed when he falls: led is his unit.
  local second = g.kind ~= "vehicle" and g.members[2] and A.by_id(g.members[2])
  g.led = second and leader.wh.unit ~= second.wh.unit and leader.wh.unit or nil
  W.emit("group_new", g)
  return g
end

--- He goes his own way.
function G.leave(s)
  local g = G.of(s)
  if not g then return end
  if g.taken == s.id then G.back(s) end
  drop(g, s)
  s.wh.group, s.wh.post = nil, nil
  QM.AI.clear(s)
end
--- Everybody of b goes over to a, or the soldier b does.
function G.join(a, b)
  if not b.members then return enter(a, b) end
  for _, id in ipairs({ unpack(b.members) }) do
    local s = thing(id)
    if s then enter(a, s) else table.remove(b.members, has(b, id)) end
  end
  if index[b.id] and #b.members == 0 then gone(b) end
end
local function senior(a, b)
  if a.wh.level ~= b.wh.level then return (a.wh.level or 1) > (b.wh.level or 1) end
  if a.wh.kills ~= b.wh.kills then return (a.wh.kills or 0) > (b.wh.kills or 0) end
  return a.id < b.id
end
--- Whether the player may put b to a: both on foot, of the same kind, and whoever has a portrait to himself for his orders keeps it.
function G.can_join(a, b)
  local one = G.men(b)[1]
  if a == b or a.third or b.third or not one or not (G.control(a).drill and G.control(b).drill) or a.kind == "solo" then return false end
  return a.kind == b.kind or a.kind == "section" and b.kind == "solo" and not A.unit(one).commands and not one.creature
end
--- One of its people goes his own way, as a group of one.
function G.send_off(s)
  local g = G.of(s)
  if not g or #g.members < 2 or g.kind == "vehicle" then return nil end
  G.leave(s)
  return G.make(g.side, "solo", s)
end
--- n of its people become a group of their own, led by the most promoted. The leader stays.
function G.split(g, n)
  local men = G.men(g)
  local out = {}
  for i = #men, 2, -1 do if #out < n then out[#out + 1] = men[i] end end
  if #out == 0 then return nil end
  table.sort(out, senior)
  local new = G.make(g.side, g.kind, out[1], out)
  new.shape = g.shape
  G.fire(new, g.fire)
  return new
end

-- Shapes. ---------------------------------------------------------------------------------------------------------------
-- The k-th place out from the middle, right and left in turn: 0, 1, -1, 2, -2.
local function out(k) return (k % 2 == 1 and 1 or -1) * floor((k + 1) / 2) end
local function ranks(k, per, wide, deep)
  local rank = floor(k / per)
  return -rank * deep, (out(k % per) + rank % 2 / 2) * wide        -- the second rank looks through the gaps of the first
end
-- For the k-th of n, the leader is 0: how far ahead, how far to the right, and how far he is turned from the group's way.
local SHAPES = {
  line = function(k, n) return ranks(k, ceil(n / ceil(n / RANK)), 1, 1) end,
  column = function(k) return -floor(k / 2), k % 2 end,
  wedge = function(k) return -abs(out(k)) * 0.8, out(k) end,
  loose = function(k, n) return ranks(k, ceil(n / (n > RANK and 3 or 2)), 1.8, 1.4) end,
  square = function(k, n)
    if k == 0 then return 0, 0, 0 end
    local side = max(1.6, (n - 1) / 4)
    local along = (k - 0.5) / (n - 1) * 4
    local edge, t = floor(along), along % 1 - 0.5
    local a = edge * pi / 2
    return (cos(a) * 0.5 - sin(a) * t) * side, (sin(a) * 0.5 + cos(a) * t) * side, a
  end,
}
G.SHAPES = { "line", "column", "wedge", "loose", "square" }

-- Places round 0, 0 for a group that looks along the angle.
local function layout(shape, n, angle, gap)
  local list, x, y = {}, 0, 0
  local c, s = cos(angle), sin(angle)
  for k = 0, n - 1 do
    local ahead, right, turn = SHAPES[shape](k, n)
    local p = { x = (ahead * c - right * s) * gap, y = (ahead * s + right * c) * gap, a = angle + (turn or 0) }
    list[k + 1], x, y = p, x + p.x / n, y + p.y / n
  end
  for _, p in ipairs(list) do p.x, p.y = p.x - x, p.y - y end
  return list
end
-- Places along a line from end to end, in ranks when it is too short. The middle one comes first.
local function along(l, n, angle)
  local wide = sqrt((l[3] - l[1]) ^ 2 + (l[4] - l[2]) ^ 2)
  local per = min(n, floor(wide / 26) + 1)
  local list = {}
  for i = 0, n - 1 do
    local rank = floor(i / per)
    local here = min(per, n - rank * per)
    local t = here == 1 and 0.5 or (i % per) / (here - 1)
    list[i + 1] = { x = l[1] + (l[3] - l[1]) * t - cos(angle) * rank * GAP, y = l[2] + (l[4] - l[2]) * t - sin(angle) * rank * GAP, a = angle }
  end
  local middle = floor(per / 2) + 1
  list[1], list[middle] = list[middle], list[1]
  return list
end

-- The ground. -----------------------------------------------------------------------------------------------------------
local function inside(g, x, y)
  if g.radius ~= 0 then return (x - g.x) ^ 2 + (y - g.y) ^ 2 < g.radius ^ 2 end
  return g.width ~= 0 and x > g.x and x < g.x + g.width and y > g.y and y < g.y + g.length
end
local function blocked(x, y)
  if QM.Obstacles.at(x, y)[1] then return true end
  for _, v in ipairs(player.deployedVehicles) do if (v.x - x) ^ 2 + (v.y - y) ^ 2 < 55 ^ 2 then return true end end
  for _, f in ipairs(player.fire) do if (f.x - x) ^ 2 + (f.y - y) ^ 2 < (f.size * 75 + 10) ^ 2 then return true end end
  return false
end
local function clear_spot(x, y)
  if not blocked(x, y) then return x, y end
  for ring = 1, 6 do
    for k = 0, 7 do
      local cx, cy = x + cos(k * pi / 4) * ring * 25, y + sin(k * pi / 4) * ring * 25
      if not blocked(cx, cy) then return cx, cy end
    end
  end
  return x, y
end

-- The spot in a piece of cover nearest to a place, for somebody who looks along the angle. Some cover holds on one side only:
-- the game keeps the middle of the thing in midpoint, and it helps against shots from beyond that.
local function spot_in(g, p)
  if g.midpoint and g.midpoint ~= 0 then
    local right = g.midpoint > g.x + g.width / 2        -- the thing stands to the right of this strip
    if (cos(p.a) > 0) ~= right or abs(cos(p.a)) < 0.3 then return nil end
  end
  if g.radius ~= 0 then
    local d = sqrt((p.x - g.x) ^ 2 + (p.y - g.y) ^ 2)
    local k = min(1, max(0, g.radius - INSET) / max(d, 0.01))
    return g.x + (p.x - g.x) * k, g.y + (p.y - g.y) * k
  end
  local mx, my = min(INSET, g.width / 2), min(INSET, g.length / 2)
  return max(g.x + mx, min(g.x + g.width - mx, p.x)), max(g.y + my, min(g.y + g.length - my, p.y))
end
-- Everybody to the best cover near his place that nobody else has.
local function take_cover(spots)
  local near = {}
  local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
  for _, p in ipairs(spots) do x0, y0, x1, y1 = min(x0, p.x), min(y0, p.y), max(x1, p.x), max(y1, p.y) end
  for _, g in ipairs(player.groundType) do
    if (g.cover or 0) > 0 then
      local w, h, r = g.width or 0, g.length or 0, g.radius or 0
      if g.x + max(w, r) > x0 - COVER and g.x - r < x1 + COVER and g.y + max(h, r) > y0 - COVER and g.y - r < y1 + COVER then near[#near + 1] = g end
    end
  end
  if not near[1] then return end
  for i, p in ipairs(spots) do
    local best, bx, by = 0, nil, nil
    for _, g in ipairs(near) do
      local x, y = spot_in(g, p)
      local far = x and sqrt((x - p.x) ^ 2 + (y - p.y) ^ 2)
      if far and far <= COVER and g.cover - far * 0.5 > best and not blocked(x, y) and W.decks.same(x, y, p.x, p.y) then
        local free = true
        for k, other in ipairs(spots) do if k ~= i and (other.x - x) ^ 2 + (other.y - y) ^ 2 < 26 ^ 2 then free = false break end end
        if free then best, bx, by = g.cover - far * 0.5, x, y end
      end
    end
    if bx then p.x, p.y, p.cover = bx, by, true end
  end
end

-- Which way it looks when nobody says: at the nearest enemy it knows of, else the way it goes.
local function facing(g, x, y)
  local best, bx, by
  A.near(x, y, 1000, function(e, d)
    if (e.faction == "allied" or e.flagged > 0) and (not best or d < best) then best, bx, by = d, e.x, e.y end
  end, W.other(g.side))
  if best then return atan2(by - y, bx - x) end
  local cx, cy = G.centre(g)
  if cx and (x - cx) ^ 2 + (y - cy) ^ 2 > 80 ^ 2 then return atan2(y - cy, x - cx) end
  return g.order and g.order.angle and rad(g.order.angle) or g.side == "allied" and 0 or pi
end

local function gap_of(men)
  local unit = men[1].wh and A.unit(men[1])
  return GAP * max(1, unit and unit.scale or 1, unit and A.mounted(men[1]) and 2 or 1)
end
--- Where its people would stand for an order, { x, y, a (radians), cover }, the leader's place first. Nobody moves.
function G.places(g, o, men)
  men = men or G.men(g)
  local n = #men
  if n == 0 then return {} end
  local angle = o.angle and rad(o.angle) or o.face and rad(o.face)
    or o.line and atan2(o.line[4] - o.line[2], o.line[3] - o.line[1]) - pi / 2 or facing(g, o.x, o.y)
  local spots
  if o.line then spots = along(o.line, n, angle)
  else
    spots = layout(o.shape or g.shape, n, angle, gap_of(men))
    for _, p in ipairs(spots) do p.x, p.y = p.x + o.x, p.y + o.y end
  end
  -- All of it on the map.
  local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
  for _, p in ipairs(spots) do x0, y0, x1, y1 = min(x0, p.x), min(y0, p.y), max(x1, p.x), max(y1, p.y) end
  local wide, high = player.endLine + 180, QM.Camera.height() - 24
  local dx, dy = max(0, 24 - x0) - max(0, x1 - wide), max(0, 24 - y0) - max(0, y1 - high)
  for _, p in ipairs(spots) do
    p.x, p.y = clear_spot(max(24, min(wide, p.x + dx)), max(24, min(high, p.y + dy)))
  end
  for _, p in ipairs(W.decks.on() and spots or {}) do p.x, p.y = W.decks.beside(o.x, o.y, p.x, p.y) end
  if not (men[1].wh and A.unit(men[1]) and (A.unit(men[1]).no_cover or A.mounted(men[1]))) then take_cover(spots) end
  return spots, angle
end

-- Who gets which place: the leader the first, the others so that together they walk least. Two change places while that helps.
local function deal(men, spots)
  local at, n = {}, #men
  for i = 1, n do at[i] = i end
  local function far(i, k) return (men[i].x - spots[k].x) ^ 2 + (men[i].y - spots[k].y) ^ 2 end
  for _ = 1, 20 do
    local better = false
    for i = 2, n - 1 do
      for j = i + 1, n do
        if far(i, at[j]) + far(j, at[i]) < far(i, at[i]) + far(j, at[j]) - 1 then
          at[i], at[j], better = at[j], at[i], true
        end
      end
    end
    if not better then break end
  end
  return at
end

-- Moving. ---------------------------------------------------------------------------------------------------------------
local function haste(s) return max(0.1, 1 + (s.moveBonus or 0) / 100) end       -- the game takes his buffs times what stands in his speed
local function speed_of(s) return max(10, (s.speed - s.weapon.bulk) * haste(s)) end

-- CUSTOM: people who march together at one pace. The game takes everybody's speed and target from his own fields.
-- QM checked: QM.AI.follow keeps places but doesn't turn them and knows no pace. A helper could be: formations that turn and hold.
W.on("ready", function()
  local game = infantryUpdate
  function _G.infantryUpdate(...)
    for s, w in pairs(walk) do
      if A.fit(s) then
        w.own, w.set = s.speed, w.v / haste(s) + s.weapon.bulk
        s.speed, s.targetx, s.targety, s.temporaryStop, s.patrolTimer = w.set, w.x, w.y, 0, 2
      else walk[s] = nil end
    end
    game(...)
    for s, w in pairs(walk) do if s.speed == w.set then s.speed = w.own end end
  end
end, OWNER)

local function free(s) return s.pinned == 0 and s.onFire == 0 and not A.busy(s) end

-- Everybody to his place and then stays there, looking his way until he has somebody to aim at.
local function stand(men)
  for _, s in ipairs(men) do
    local p = s.wh.post
    if p and free(s) then
      local off = (s.x - p.x) ^ 2 + (s.y - p.y) ^ 2
      local o = QM.AI.order(s)
      if off > 16 ^ 2 then
        if not (o and o.move and o.move.x == p.x and o.move.y == p.y) then QM.AI.move(s, p.x, p.y, true) end
      elseif not (o and (o.hold or o.move)) then QM.AI.hold(s)
      elseif p.a and s.moving == 0 and s.targetPointer == 0 then s.rotation = p.a - pi / 2 end
    end
  end
end
local function post(men, spots)
  local at = deal(men, spots)
  for i, s in ipairs(men) do
    local p = spots[at[i]]
    s.wh.post, walk[s] = { x = p.x, y = p.y, a = p.a, slot = at[i] }, nil
  end
end

-- The march: a spot goes ahead at the pace of the slowest, everybody keeps his place round it, and it waits for those behind.
local function form_up(g, men)
  local m = g.march
  local spots = layout(m.shape, #men, m.a, gap_of(men))
  for _, p in ipairs(spots) do p.x, p.y = p.x + m.x, p.y + m.y end
  post(men, spots)
  for _, s in ipairs(men) do QM.AI.clear(s) end
end
local function march(g, men)
  local m, o = g.march, g.order
  local spots, c, s_ = layout(m.shape, #men, m.a, gap_of(men)), cos(m.a), sin(m.a)
  local pace, late = 1e9, 0
  for _, s in ipairs(men) do if not s.wh.post.astray then pace = min(pace, speed_of(s)) end end
  if pace == 1e9 then pace = speed_of(men[1]) end
  pace = min(pace, o.pace or pace)
  for _, s in ipairs(men) do
    local p, spot = s.wh.post, spots[s.wh.post.slot]
    p.x, p.y = clear_spot(m.x + spot.x, m.y + spot.y)
    local dx, dy = p.x - s.x, p.y - s.y
    local off = sqrt(dx * dx + dy * dy)
    if off < 40 then p.astray, p.off, p.lost = nil, nil, nil
    elseif not p.off or off < p.off - 6 then p.off, p.lost = off, 0
    else
      p.lost = p.lost + STEP
      p.astray = p.astray or p.lost > GIVE_UP or nil
    end
    if not p.astray then late = max(late, off) end
    if free(s) then
      walk[s] = walk[s] or {}
      local w = walk[s]
      -- Behind his place he hurries, in front of it he takes his time.
      w.x, w.y, w.v = p.x + c * AHEAD, p.y + s_ * AHEAD, max(pace * 0.3, min(speed_of(s), pace + (dx * c + dy * s_) * 0.8))
    else walk[s] = nil end
  end
  local left = sqrt((o.x - m.x) ^ 2 + (o.y - m.y) ^ 2)
  local step = pace * STEP * max(0, min(1, 1.6 - late / 70))
  if left <= AHEAD then
    g.march = nil
    post(men, G.places(g, o, men))
  else m.x, m.y = m.x + c * step, m.y + s_ * step end
end

-- Falling back in two halves: one goes, the other stands and fires, then they change.
local function fall_back(g, men)
  local b = g.halves
  local there = true
  b.since = b.since + STEP
  for _, s in ipairs(men) do
    local p = s.wh.post
    local half = p.slot % 2 + 1
    p.x, p.y = p.home_x + b.x * b.left[half], p.home_y + b.y * b.left[half]
    if half == b.half and free(s) and (s.x - p.x) ^ 2 + (s.y - p.y) ^ 2 > 24 ^ 2 then there = false end
  end
  if there or b.since > 8 then
    if b.left[1] == 0 and b.left[2] == 0 then g.halves = nil return end
    b.half, b.since = 3 - b.half, 0
    b.left[b.half] = max(0, min(b.left[1], b.left[2]) - LEAP)
  end
end

-- Sets it going to where its order says.
local function go(g, men)
  local o = g.order
  local spots, angle = G.places(g, o, men)
  o.angle = math.deg(angle) % 360
  g.march, g.halves, g.dealt = nil, nil, #men
  local cx, cy = G.centre(g, men)
  local far = sqrt((o.x - cx) ^ 2 + (o.y - cy) ^ 2)
  if o.kind == "fall_back" and far > 1 then
    post(men, spots)
    for _, s in ipairs(men) do s.wh.post.home_x, s.wh.post.home_y = s.wh.post.x, s.wh.post.y end
    g.halves = { x = (cx - o.x) / far, y = (cy - o.y) / far, left = { max(0, far - LEAP), far }, half = 1, since = 0 }
  elseif far < SHORT or o.run or #men == 1 or A.mounted(men[1]) or W.decks.on() then post(men, spots)      -- through doors nobody keeps in step
  else
    g.march = { x = cx, y = cy, a = atan2(o.y - cy, o.x - cx), shape = o.line and "line" or g.shape }
    form_up(g, men)
  end
end

-- How far away it attacks from: most of its people's reach.
local function reach_of(men)
  local far = 1e9
  for _, s in ipairs(men) do
    local range = s.weapon and s.weapon.range
    if range and range > 100 and not (A.mounted(s) and not s.wh.spent and A.unit(s).weapon == "hunting_lance") then far = min(far, range) end
  end
  return far < 1e9 and far * 0.8 or 40
end
local function attack(g, men)
  local o = g.order
  local e = thing(o.attack)
  if not e or not alive(e) then
    o.attack, o.kind = nil, "move"
    return
  end
  for _, s in ipairs(men) do
    local now = QM.AI.order(s)
    if not (now and now.target == e) then QM.AI.target(s, e) end
  end
  local cx, cy = G.centre(g, men)
  local reach = reach_of(men)
  local far = sqrt((e.x - cx) ^ 2 + (e.y - cy) ^ 2)
  if far > reach * 1.15 and (not o.ex or (e.x - o.ex) ^ 2 + (e.y - o.ey) ^ 2 > 100 ^ 2) then
    o.ex, o.ey, o.angle = e.x, e.y, nil
    o.x, o.y = e.x + (cx - e.x) / far * reach * 0.9, e.y + (cy - e.y) / far * reach * 0.9
    go(g, men)
  elseif far <= reach and g.march then
    o.x, o.y, o.angle = cx, cy, nil
    go(g, men)
  end
end

--- An order: x, y, or line = { x1, y1, x2, y2 } (it looks to the left of the way the line was drawn), or attack = somebody.
--- face: degrees on the map, 0 right and 90 down. shape. run: everybody at his own speed. pace: no faster on the march, in pixels a second. fall_back: in two halves.
--- False when it doesn't obey.
function G.order(g, o)
  local c = controls[g.kind]
  if not g.leader and c.obeys and not c.obeys(g) then return false end
  if o.shape then g.shape = o.shape end
  -- Whoever is inside something gets out first.
  if W.vehicles.riding(g) then W.vehicles.unload(g) end
  local first = o.fall_back and G.men(g)[1]
  local never = first and A.rule(first).no_fall_back        -- the sentence that says why
  if never then
    if g.side == "allied" then floatyText(first, never) end
    return false
  end
  local l, was = o.line, g.order
  local new = { x = o.x, y = o.y, angle = o.face, run = o.run, pace = o.pace, kind = o.fall_back and "fall_back" or l and "line" or o.attack and "attack" or "move" }
  if l then new.line, new.x, new.y = { l[1], l[2], l[3], l[4] }, (l[1] + l[3]) / 2, (l[2] + l[4]) / 2 end
  if o.attack then new.attack = o.attack.id end
  if not new.x then new.x, new.y = G.centre(g) end
  if not new.x then return false end
  if not o.attack then new.x, new.y = W.decks.snap(new.x, new.y) end
  g.order = new
  if c.order(g, new) == false then
    g.order = was
    return false
  end
  return true
end
--- It stops and stays where it stands.
function G.stop(g) return controls[g.kind].stop(g) end

--- One soldier to a spot, where he stays.
function G.send(s, x, y, face)
  walk[s] = nil
  x, y = clear_spot(x, y)
  s.wh.post = { x = x, y = y, a = face and rad(face) or atan2(y - s.y, x - s.x) }
end

-- Fire. -----------------------------------------------------------------------------------------------------------------
-- CUSTOM: holding fire. A soldier who may not shoot aims and stops there. Taken-over men shoot as they like.
-- QM checked: a weapon's cost in a resource holds fire too, but writes "too low" over him at every try. A helper could be: QM.AI.fire(who, "hold").
local word = false
W.on("ready", function()
  for _, name in ipairs({ "weaponFiring", "weaponFiring2" }) do
    local game = _G[name]
    _G[name] = function(i, ...)
      local s = player.deployedTroops[i]
      local g = not word and s and G.of(s)
      -- wh.defies: until then he shoots at whom he hates, whatever he has been told.
      if g and g.fire ~= "will" and g.taken ~= s.id and (s.wh.defies or 0) <= W.now() then return end
      return game(i, ...)
    end
  end
end, OWNER)

--- "will", "hold", or "command": everybody with a target shoots once at "now", and then waits for the next one.
function G.fire(g, how)
  if how ~= "now" then
    g.fire = how
    return
  end
  local mine = {}
  for _, s in ipairs(G.men(g)) do mine[s] = true end
  word = true
  for i, s in ipairs(player.deployedTroops) do
    if mine[s] and s.aim == 1 and s.vehicleTarget ~= 1 and s.pinned == 0 and s.weapon.ammo > 0 and s.weapon.jammed == 0 then
      local e = A.by_id(s.targetPointer)
      if e and A.fit(e) then
        s.currentROF = 1
        weaponFiring(i)
      end
    end
  end
  word = false
end

-- The kinds. ------------------------------------------------------------------------------------------------------------
W.control("section", {
  drill = true,
  order = function(g)
    local men = G.men(g)
    if #men == 0 then return false end
    g.halves = nil
    if g.order.attack then attack(g, men) else go(g, men) end
  end,
  stop = function(g)
    g.order, g.march, g.halves = nil, nil, nil
    for _, s in ipairs(G.men(g)) do
      walk[s] = nil
      s.wh.post = { x = s.x, y = s.y, a = s.wh.post and s.wh.post.a }
      QM.AI.clear(s)
    end
  end,
  tick = function(g, _, men)
    if g.order and g.order.attack then attack(g, men) end
    -- Somebody fell, came or went: the others close up.
    for _, s in ipairs(men) do if not (s.wh.post and s.wh.post.slot) then g.dealt = nil break end end
    if g.order and g.dealt ~= #men then
      g.dealt = #men
      if g.march then form_up(g, men)
      elseif g.halves then go(g, men)
      else post(men, G.places(g, g.order, men)) end
    end
    if g.march then march(g, men) end
    if g.halves then fall_back(g, men) end
    if not g.march then stand(men) end
  end,
  leader_dead = function(g, men)
    if not g.led then return men[1] end
    if not g.lost then
      g.lost = W.now()
      G.stop(g)
    end
    if W.now() - g.lost < LEADERLESS then return nil end
    table.sort(men, senior)
    men[1].wh.lent = { "rally" }
    return men[1]
  end,
  -- An officer near by can tell them what to do. The pack says who is one, and how far his word carries.
  obeys = function(g)
    if not g.led then return true end
    local x, y = G.centre(g)
    local heard = false
    if x then
      A.near(x, y, 500, function(s, d)
        local far = s.wh and A.unit(s).commands
        heard = far ~= nil and d <= far
        return heard
      end, g.side)
    end
    return heard
  end,
  joins = function(g, s)
    if #g.members >= RANK then return false end
    for _, other in ipairs(G.men(g)) do if other.wh.unit == s.wh.unit then return true end end
    return false
  end,
})
W.control("solo", { drill = true, joins = function() return false end })
--- Somebody else of the group leads it from now on.
function G.lead(g, s)
  local old = g.leader and thing(g.leader) or g.fallen and thing(g.fallen)
  if old and old.wh and old ~= s then old.wh.lent = nil end
  g.leader, g.fallen, g.lost, g.name, g.dealt = s.id, nil, nil, s.name, nil
  W.emit("group_leader", g, old, s)
end

local function look(g)
  local men, c = G.men(g), controls[g.kind]
  if g.leader and g.kind ~= "vehicle" then
    local s = A.by_id(g.leader)
    if s and not A.fit(s) and s.dead == 0 then       -- down, and perhaps up again later
      g.fallen, g.leader = g.leader, nil
    end
  end
  local before = g.fallen and A.by_id(g.fallen)
  if before and A.fit(before) and has(g, g.fallen) then
    G.lead(g, before)
    men = G.men(g)
  end
  if not men[1] then return end
  if not g.leader and c.leader_dead then
    local new = c.leader_dead(g, men)
    if new and g.leader ~= new.id then
      local down = g.fallen
      G.lead(g, new)
      g.fallen = down                       -- he leads again if somebody gets him up
      men = G.men(g)
    end
  end
  c.tick(g, STEP, men)
  local taken = g.taken and A.by_id(g.taken)
  if taken and A.fit(taken) then stand({ taken }) end
end

-- A quarter of the groups at a time.
local slice = 0
function G.tick()
  slice = (slice + 1) % 4
  for _, g in ipairs(G.all()) do if g.id % 4 == slice then look(g) end end
end
W.every(STEP / 4, function() G.tick() end, OWNER)

-- Skills. ---------------------------------------------------------------------------------------------------------------
local function known(s) return s.wh and (A.unit(s) or s.wh.lent) and A.skills(s) or {} end
--- Its buttons, or one soldier's: { id, ready, total, wait } with the seconds until the next is ready. The leader's come first,
--- then up to three of its troops', then one for each specialist, eight at most.
function G.skills(who)
  local men = who.members and G.men(who) or { who }
  local count, most = {}, nil
  for i = 2, #men do
    local unit = men[i].wh.unit
    count[unit] = (count[unit] or 0) + 1
    if not most or count[unit] > count[most] then most = unit end
  end
  local list, by = {}, {}
  local function add(s, n)
    for i, id in ipairs(known(s)) do
      if i <= n and not by[id] and #list < 8 then
        by[id] = { id = id, ready = 0, total = 0 }
        list[#list + 1] = by[id]
      end
    end
  end
  if men[1] and (men[1].id == who.leader or not who.members) then add(men[1], 3 + #(men[1].wh.lent or {}) + #(men[1].wh.carries or {})) end
  if not (who.members and controls[who.kind].leader_skills) then
    for _, s in ipairs(men) do if s.wh.unit == most then add(s, 3) end end
    for _, s in ipairs(men) do if s.wh.unit ~= most then add(s, 1) end end
  end
  for _, s in ipairs(men) do
    for _, id in ipairs(known(s)) do
      local b = by[id]
      if b then
        local ready, wait = A.ready(s, id)
        b.total = b.total + 1
        if ready then b.ready = b.ready + 1 elseif wait then b.wait = min(b.wait or wait, wait) end
      end
    end
  end
  return list
end
--- The nearest who are ready do it, as many as the skill says. True when somebody did.
function G.use(who, skill, x, y, target)
  local def = A.skill(skill)
  if not def then return false end
  if target then x, y = target.x, target.y end
  local men = {}
  for _, s in ipairs(who.members and G.men(who) or { who }) do if known(s)[1] and A.ready(s, skill) then men[#men + 1] = s end end
  if x then table.sort(men, function(a, b) return (a.x - x) ^ 2 + (a.y - y) ^ 2 < (b.x - x) ^ 2 + (b.y - y) ^ 2 end) end
  local left = def.use == "all" and #men or def.use or 1
  local done = false
  for _, s in ipairs(men) do
    if left > 0 and A.use(s, skill, x, y, target) then left, done = left - 1, true end
  end
  return done
end

-- One soldier in the player's own hands. --------------------------------------------------------------------------------
--- He leaves the ranks, stays where he is put (G.send) and shoots as he likes. One of a group at a time.
function G.take(s)
  local g = G.of(s)
  if not g or g.kind == "vehicle" or #g.members < 2 or not A.fit(s) then return false end
  if g.taken then G.back(A.by_id(g.taken)) end
  g.taken, walk[s] = s.id, nil
  s.playerControlled, s.npc = 1, 0
  s.wh.post = { x = s.x, y = s.y, a = s.wh.post and s.wh.post.a }
  QM.AI.clear(s)
  return true
end
--- Hands him back. He walks to the others.
function G.back(s)
  local g = G.of(s)
  if not g or g.taken ~= s.id then return false end
  g.taken, g.dealt = nil, nil
  s.playerControlled, s.npc, s.selected = 0, 1, false
  return true
end

-- Who comes and goes. ---------------------------------------------------------------------------------------------------
W.on("soldier_dead", function(s)
  local g = G.of(s)
  if g then
    if g.leader == s.id then g.fallen = nil end
    drop(g, s)
  end
end, OWNER)
-- One who climbed into something is still on the game's list, and stays with his group.
W.on("soldier_left", function(s)
  local g = G.of(s)
  if g and A.by_id(s.id) ~= s then drop(g, s) end
end, OWNER)
QM.Events.on("vehicle_destroyed", function(v)
  local g = v.wh and G.of(v)
  if g then drop(g, v) end
end, OWNER)

-- People the game itself put on the field: they join a group near them, or become one together.
local KIND = { section = "section", mob = "mob", synapse = "brood" }
local loose = {}
W.on("soldier_in", function(s, found)
  if found and s.playerControlled ~= 1 then loose[#loose + 1] = s end
end, OWNER)
W.every(1, function()
  for _, s in ipairs(loose) do
    if A.fit(s) and s.wh and not G.of(s) and s.playerControlled ~= 1 then
      local best, near = nil, 300
      for _, g in ipairs(G.all(s.faction)) do
        local x, y = G.centre(g)
        local d = x and sqrt((x - s.x) ^ 2 + (y - s.y) ^ 2)
        if d and d < near and controls[g.kind].joins(g, s) then best, near = g, d end
      end
      if best then enter(best, s)
      else
        G.make(s.faction, KIND[W.armies[s.wh.army].control], s)
      end
    end
  end
  loose = {}
end, OWNER)

W.on("battle_start", function()
  loose, walk, kept = {}, setmetatable({}, { __mode = "k" }), nil
end, OWNER)

return G
