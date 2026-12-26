-- The plan of a ship: rooms, the doors between them, and the stairs from one deck to the next. Whatever is no room and no door is wall.
-- Who stands where, what can be seen from where, and the way from one spot to another. Nothing in here asks the game.
--
--   local p = Plan.new()
--   local a = p:room(deck, x0, y0, x1, y1, { kind = "hold", name = ... })      the inside of it. Rooms have no slanted walls
--   p:door(a, b, at, wide, { gate = true, group = "deck_2" })     in the wall between two rooms that face each other. at: its middle along the wall
--   p:stairs(a, ax, ay, b, bx, by, { lift = true })               from a spot in one room to a spot in another one
--   p:finish()                                                    works out the ways. Again after a door has been shut or opened
local floor, max, min, abs, sqrt, huge = math.floor, math.max, math.min, math.abs, math.sqrt, math.huge

local CELL = 160
local CLIMB = 220          -- what a flight of stairs counts as, in pixels of way
local NEAR = 6             -- how exactly he lines up with it. Creatures stop 4 short of a spot, so less than that would hold them there
local EDGE = 12            -- how near to a door's post somebody goes through
local BEYOND = 30          -- and how far past the wall he aims
local KEEP = 90            -- how much shorter another way has to be before he turns round
local PAD = 26             -- how near he has to be to a stair's foot

local Plan = {}
Plan.__index = Plan

function Plan.new() return setmetatable({ rooms = {}, doors = {}, decks = {}, cells = {} }, Plan) end

function Plan:room(deck, x0, y0, x1, y1, how)
  local r = how or {}
  r.id, r.deck, r.x0, r.y0, r.x1, r.y1, r.ways = #self.rooms + 1, deck, x0, y0, x1, y1, {}
  self.rooms[r.id] = r
  return r
end

-- A door is a short piece of floor through the wall. along: "x" when one walks through it to the right or left.
function Plan:door(a, b, at, wide, how)
  local d = how or {}
  if a.x1 <= b.x0 or b.x1 <= a.x0 then
    local l, r = a, b
    if b.x1 <= a.x0 then l, r = b, a end
    local top, foot = max(l.y0, r.y0) + wide / 2 + 6, min(l.y1, r.y1) - wide / 2 - 6
    if top > foot then return nil end
    at = max(top, min(foot, at or (top + foot) / 2))
    d.along, d.x0, d.x1, d.y0, d.y1 = "x", l.x1, r.x0, at - wide / 2, at + wide / 2
    d.a, d.b = l, r
  else
    local u, v = a, b
    if b.y1 <= a.y0 then u, v = b, a end
    local left, right = max(u.x0, v.x0) + wide / 2 + 6, min(u.x1, v.x1) - wide / 2 - 6
    if left > right then return nil end
    at = max(left, min(right, at or (left + right) / 2))
    d.along, d.x0, d.x1, d.y0, d.y1 = "y", at - wide / 2, at + wide / 2, u.y1, v.y0
    d.a, d.b = u, v
  end
  d.x, d.y, d.deck = (d.x0 + d.x1) / 2, (d.y0 + d.y1) / 2, a.deck
  d.id = #self.doors + 1
  self.doors[d.id] = d
  d.a.ways[#d.a.ways + 1], d.b.ways[#d.b.ways + 1] = d, d
  return d
end

function Plan:stairs(a, ax, ay, b, bx, by, how)
  local d = how or {}
  d.stairs, d.a, d.b, d.ax, d.ay, d.bx, d.by, d.id = true, a, b, ax, ay, bx, by, #self.doors + 1
  self.doors[d.id] = d
  a.ways[#a.ways + 1], b.ways[#b.ways + 1] = d, d
  return d
end

local function spot(d, room)
  if not d.stairs then return d.x, d.y end
  if d.a == room then return d.ax, d.ay end
  return d.bx, d.by
end
local function other(d, room) return d.a == room and d.b or d.a end
local function open(d, car) return not d.shut and (not car or d.gate or d.lift) end

-- Shortest ways between all doors, once for people and once for vehicles, which only fit through gates and lifts.
local function ways(self, car)
  local n, all = #self.doors, {}
  for s = 1, n do
    local far, done = {}, {}
    for i = 1, n do far[i] = huge end
    if open(self.doors[s], car) then far[s] = 0 end
    while true do
      local at, least = nil, huge
      for i = 1, n do if not done[i] and far[i] < least then at, least = i, far[i] end end
      if not at then break end
      done[at] = true
      local d = self.doors[at]
      for _, room in ipairs({ d.a, d.b }) do
        local x, y = spot(d, room)
        for _, e in ipairs(room.ways) do
          if e ~= d and not done[e.id] and open(e, car) then
            local ex, ey = spot(e, room)
            local len = least + sqrt((ex - x) ^ 2 + (ey - y) ^ 2) + (e.stairs and CLIMB or 0)
            if len < far[e.id] then far[e.id] = len end
          end
        end
      end
    end
    all[s] = far
  end
  return all
end

function Plan:finish()
  self.far, self.far_car, self.cells = ways(self, false), nil, {}
  local function put(e)
    for i = floor(e.x0 / CELL), floor(e.x1 / CELL) do
      for k = floor(e.y0 / CELL), floor(e.y1 / CELL) do
        local key = i * 4096 + k
        local c = self.cells[key] or {}
        self.cells[key] = c
        c[#c + 1] = e
      end
    end
  end
  for _, r in ipairs(self.rooms) do put(r) end
  for _, d in ipairs(self.doors) do if not d.stairs then put(d) end end
  return self
end

--- The room or the door at a spot, or nil in a wall. A shut door is wall.
function Plan:at(x, y)
  local c = self.cells[floor(x / CELL) * 4096 + floor(y / CELL)]
  for i = 1, c and #c or 0 do
    local e = c[i]
    if x >= e.x0 and x <= e.x1 and y >= e.y0 and y <= e.y1 and not e.shut then return e end
  end
end

--- The same for a vehicle: only large rooms and corridors, and gates.
function Plan:drivable(x, y)
  local e = self:at(x, y)
  if e and (e.ways and not e.narrow and (e.large or e.kind == "corridor" or e.kind == "hangar") or e.gate) then return e end
end

--- The nearest spot in a room, that far from its walls. room: only in that one.
function Plan:snap(x, y, inset, room, car)
  inset = inset or 18
  local best, bx, by = huge, x, y
  local function try(r)
    local w, h = min(inset, (r.x1 - r.x0) / 2), min(inset, (r.y1 - r.y0) / 2)
    local px, py = max(r.x0 + w, min(r.x1 - w, x)), max(r.y0 + h, min(r.y1 - h, y))
    local d = (px - x) ^ 2 + (py - y) ^ 2
    if d < best then best, bx, by = d, px, py end
    return d == 0
  end
  if room then try(room) return bx, by end
  local here = self:at(x, y)
  if here and here.ways and (not car or self:drivable(x, y)) then try(here) return bx, by end
  for _, r in ipairs(self.rooms) do if not r.narrow and (not car or r.large or r.kind == "corridor") and try(r) then break end end
  return bx, by
end

--- Whether nothing but floor lies between two spots.
function Plan:sees(ax, ay, bx, by)
  local e = self:at(ax, ay)
  if not e or not self:at(bx, by) then return false end
  local dx, dy = bx - ax, by - ay
  local t = 0
  for _ = 1, 40 do
    -- Where the line leaves this piece of floor.
    local tx = dx > 0 and (e.x1 - ax) / dx or dx < 0 and (e.x0 - ax) / dx or huge
    local ty = dy > 0 and (e.y1 - ay) / dy or dy < 0 and (e.y0 - ay) / dy or huge
    local out = min(tx, ty)
    if out >= 1 then return true end
    t = max(t, out) + 0.5 / max(1, sqrt(dx * dx + dy * dy))
    if t >= 1 then return true end
    local x, y = ax + dx * t, ay + dy * t
    local new
    if e.ways then
      for _, d in ipairs(e.ways) do
        if not d.stairs and not d.shut and x >= d.x0 and x <= d.x1 and y >= d.y0 and y <= d.y1 then new = d break end
      end
    else
      for _, r in ipairs({ e.a, e.b }) do if x >= r.x0 and x <= r.x1 and y >= r.y0 and y <= r.y1 then new = r end end
    end
    if not new then return false end
    e = new
  end
  return false
end

-- How far it is from a door to a spot in a room.
local function rest(far, d, room, x, y, car)
  local best = huge
  for _, e in ipairs(room.ways) do
    if open(e, car) and far[d.id][e.id] < huge then
      local ex, ey = spot(e, room)
      best = min(best, far[d.id][e.id] + sqrt((ex - x) ^ 2 + (ey - y) ^ 2))
    end
  end
  return best
end

-- The same from a door, once he has gone through it into a room.
local function on(far, d, room, there, x, y, car)
  local dx, dy = spot(d, room)
  if room == there then return sqrt((dx - x) ^ 2 + (dy - y) ^ 2) end
  local best = huge
  for _, e in ipairs(room.ways) do
    if e ~= d and open(e, car) then
      local ex, ey = spot(e, room)
      best = min(best, sqrt((ex - dx) ^ 2 + (ey - dy) ^ 2) + (e.stairs and CLIMB or 0) + rest(far, e, there, x, y, car))
    end
  end
  return best
end

--- The next spot on the way from x, y to tx, ty, and the door it leads through, false in the doorway. Nothing when he can walk straight there.
--- last: the door it gave before, which is kept unless another one is clearly nearer. held: that one without looking at others.
--- false when there is no way. "climb" and the stairs when he stands at their foot and his way goes over them.
function Plan:step(x, y, tx, ty, car, last, held)
  local here, there = self:at(x, y), self:at(tx, ty)
  if not here or not there or here == there then return nil end
  if there.a then there = there.a end
  if car and not self.far_car then self.far_car = ways(self, true) end
  local far = car and self.far_car or self.far
  local edge = car and 90 or EDGE
  if here.a then                                          -- in a doorway: out of it on the side that is nearer to where he goes
    local a, b = on(far, here, here.a, there, tx, ty, car), on(far, here, here.b, there, tx, ty, car)
    if a == huge and b == huge then return false end
    if here.along == "x" then return b < a and here.x1 + BEYOND or here.x0 - BEYOND, y, false end
    return x, b < a and here.y1 + BEYOND or here.y0 - BEYOND, false
  end
  if here == there then return nil end
  local by = held and last or nil
  if not by then
    local best = huge
    for _, d in ipairs(here.ways) do
      if open(d, car) then
        local sx, sy = spot(d, here)
        local len = sqrt((sx - x) ^ 2 + (sy - y) ^ 2) + (d.stairs and CLIMB or 0) + on(far, d, other(d, here), there, tx, ty, car) - (d == last and KEEP or 0)
        if len < best then best, by = len, d end
      end
    end
  end
  if not by then return false end
  if by.stairs then
    local sx, sy = spot(by, here)
    if (sx - x) ^ 2 + (sy - y) ^ 2 < (car and 70 or PAD) ^ 2 then return "climb", by, other(by, here) end
    return sx, sy, by
  end
  local back = by.b == here
  if by.along == "x" then
    local post = max(1, (by.y1 - by.y0) / 2 - edge)
    local lane = max(by.y - post, min(by.y + post, y))
    -- Before the opening first, or he would run against the wall beside it.
    if abs(lane - y) > (car and 35 or NEAR) then return back and by.x1 + 14 or by.x0 - 14, lane, by end
    return back and by.x0 - BEYOND or by.x1 + BEYOND, lane, by
  end
  local post = max(1, (by.x1 - by.x0) / 2 - edge)
  local lane = max(by.x - post, min(by.x + post, x))
  if abs(lane - x) > (car and 35 or NEAR) then return lane, back and by.y1 + 14 or by.y0 - 14, by end
  return lane, back and by.y0 - BEYOND or by.y1 + BEYOND, by
end

--- How far it is to walk from one spot to another, or nil when there is no way.
function Plan:walk(x, y, tx, ty, car)
  local here, there = self:at(x, y), self:at(tx, ty)
  if not here or not there then return nil end
  if here.a then here = here.a end
  if there.a then there = there.a end
  if here == there then return sqrt((tx - x) ^ 2 + (ty - y) ^ 2) end
  if car and not self.far_car then self.far_car = ways(self, true) end
  local far, best = car and self.far_car or self.far, huge
  for _, d in ipairs(here.ways) do
    if open(d, car) then
      local sx, sy = spot(d, here)
      best = min(best, sqrt((sx - x) ^ 2 + (sy - y) ^ 2) + (d.stairs and CLIMB or 0) + rest(far, d, there, tx, ty, car))
    end
  end
  return best < huge and best or nil
end

--- The way from one spot to another as { { x, y, jump }, ... }, both ends in it. jump: he comes there by the stairs. nil when there is none.
function Plan:route(x, y, tx, ty)
  local out, last = { { x, y } }, nil
  for _ = 1, 160 do
    local wx, wy, by = self:step(x, y, tx, ty, nil, last)
    if wx == false then return nil end
    if wx == nil then
      out[#out + 1] = { tx, ty }
      return out
    end
    if wx == "climb" then
      if wy.a == by then x, y = wy.ax, wy.ay else x, y = wy.bx, wy.by end
      out[#out + 1], last = { x, y, true }, nil
    else
      x, y, last = wx, wy, by or nil
      out[#out + 1] = { x, y }
    end
  end
end

return Plan
