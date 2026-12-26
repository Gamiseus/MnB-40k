-- Draws a ship's inside: steel wherever there is no room, the floors, the walls' edges, the doors, what stands in the rooms, and the dark in
-- rooms that nobody of yours can look into.
local W = MnB40k
local MOD = "mud_and_blood_40000"
local g = love.graphics
local floor, max, min, sin, pi, rad = math.floor, math.max, math.min, math.sin, math.pi, math.rad
local M = { kinds = require("mud_and_blood_40000/decks/ships").KINDS }

-- Which file a floor is, and how many of its pixels are one on the map.
local FLOORS = {
  deck_floor = { "map/deck_floor.png", 2 }, deck_plates = { "map/deck_floor.png", 2, 1.12 }, cabin_floor = { "map/cabin_floor.png", 2 }, deck_way = { "map/deck_way.png", 2 },
  bridge_floor = { "map/ship/bridge_floor.png", 2 }, tiles = { "map/ship/tiles.png", 2 }, grate = { "map/ship/grate.png", 2 }, hull = { "map/ship/hull.png", 2 },
}
local HALF = 0.5             -- things are drawn at twice their size
local UNSEEN, SEEN = 0.62, 0.3        -- how dark a room is that nobody has been in, and one that nobody is in now

local pictures, floors, quad, dark, been = {}, {}, nil, {}, {}
local function picture(name)
  pictures[name] = pictures[name] or QM.Files.image(MOD, "map/ship/" .. name .. ".png")
  return pictures[name]
end
local function floor_of(name)
  if not floors[name] then
    local image = QM.Files.image(MOD, FLOORS[name][1])
    image:setWrap("repeat", "repeat")
    floors[name] = image
  end
  return floors[name], FLOORS[name][2], FLOORS[name][3] or 1
end

function M.new(p)
  dark, been = {}, {}
  if p then M.look(p) end
end

-- A stretch of floor. The pattern runs on from one room to the next.
local function lay(name, x0, y0, x1, y1)
  local image, k, bright = floor_of(name)
  local w, h = image:getPixelDimensions()
  quad = quad or g.newQuad(0, 0, 1, 1, w, h)
  quad:setViewport(x0 * k % w, y0 * k % h, (x1 - x0) * k, (y1 - y0) * k, w, h)
  g.setColor(bright > 1 and 1 or 1, 1, 1)
  g.draw(image, quad, x0, y0, 0, 1 / k, 1 / k)
  if bright > 1 then
    g.setColor(1, 1, 1, bright - 1)
    g.rectangle("fill", x0, y0, x1 - x0, y1 - y0)
  end
end
-- The walkway of a corridor, along it.
local function walkway(r)
  local image = floor_of("deck_way")
  local w, h = image:getPixelDimensions()
  local wide, long = r.upright and r.x1 - r.x0 or r.y1 - r.y0, r.upright and r.y1 - r.y0 or r.x1 - r.x0
  local k = wide / w
  quad = quad or g.newQuad(0, 0, 1, 1, w, h)
  quad:setViewport(0, 0, w, long / k, w, h)
  g.setColor(1, 1, 1)
  if r.upright then g.draw(image, quad, r.x0, r.y0, 0, k, k) else g.draw(image, quad, r.x0, r.y1, -pi / 2, k, k) end
end

local function edges(r)
  -- The wall throws a shadow on the floor at the top and on the left, and its other edge catches the light.
  for i = 1, 3 do
    g.setColor(0, 0, 0, 0.17)
    g.rectangle("fill", r.x0, r.y0, r.x1 - r.x0, i * 6)
    g.rectangle("fill", r.x0, r.y0, i * 6, r.y1 - r.y0)
  end
  g.setLineWidth(3)
  g.setColor(0.07, 0.08, 0.09)
  g.rectangle("line", r.x0, r.y0, r.x1 - r.x0, r.y1 - r.y0)
  g.setLineWidth(2)
  g.setColor(0.62, 0.66, 0.69, 0.75)
  g.rectangle("line", r.x0 - 4, r.y0 - 4, r.x1 - r.x0 + 8, r.y1 - r.y0 + 8)
end

local function bars(x0, y0, x1, y1, upright)
  g.setColor(0.1, 0.1, 0.09)
  g.rectangle("fill", x0, y0, x1 - x0, y1 - y0)
  g.setColor(0.66, 0.52, 0.17)
  for i = 0, floor((upright and y1 - y0 or x1 - x0) / 22) do
    local at = i * 22
    if upright then g.polygon("fill", x0, min(y1, y0 + at), x1, min(y1, y0 + at + 9), x1, min(y1, y0 + at + 18), x0, min(y1, y0 + at + 9))
    else g.polygon("fill", min(x1, x0 + at), y0, min(x1, x0 + at + 9), y0, min(x1, x0 + at + 18), y1, min(x1, x0 + at + 9), y1) end
  end
end
local function door(d)
  local along = d.along == "x"
  if d.shut then
    g.setColor(0.33, 0.35, 0.37)
    g.rectangle("fill", d.x0 - 2, d.y0 - 2, d.x1 - d.x0 + 4, d.y1 - d.y0 + 4)
    if along then bars(d.x - 5, d.y0, d.x + 5, d.y1, true) else bars(d.x0, d.y - 5, d.x1, d.y + 5) end
  else
    if along then lay(d.hatch and "grate" or "deck_plates", d.x0 - 2, d.y0, d.x1 + 2, d.y1) else lay(d.hatch and "grate" or "deck_plates", d.x0, d.y0 - 2, d.x1, d.y1 + 2) end
  end
  -- The posts, and a lamp on each: green, or red when it is shut.
  for i = 0, 1 do
    local x, y = along and d.x0 - 5 or (i == 0 and d.x0 - 12 or d.x1), along and (i == 0 and d.y0 - 12 or d.y1) or d.y0 - 5
    local w, h = along and d.x1 - d.x0 + 10 or 12, along and 12 or d.y1 - d.y0 + 10
    g.setColor(d.gate and 0.5 or 0.42, d.gate and 0.42 or 0.44, d.gate and 0.24 or 0.46)
    g.rectangle("fill", x, y, w, h)
    g.setColor(0.07, 0.08, 0.09)
    g.setLineWidth(2)
    g.rectangle("line", x, y, w, h)
    if d.shut then g.setColor(1, 0.25, 0.18) else g.setColor(0.4, 0.95, 0.5) end
    g.circle("fill", x + w / 2, y + h / 2, 2.6)
  end
end

local function put(name, x, y, turn, alpha)
  local image = picture(name)
  local w, h = image:getPixelDimensions()
  g.setColor(0, 0, 0, 0.3 * (alpha or 1))
  g.draw(image, x + 5, y + 6, rad(turn or 0), HALF, HALF, w / 2, h / 2)
  g.setColor(1, 1, 1, alpha or 1)
  g.draw(image, x, y, rad(turn or 0), HALF, HALF, w / 2, h / 2)
end
M.put = put

--- What lies under everybody's feet.
function M.ground(p)
  g.push("all")
  local vx0, vy0 = QM.Camera.to_map(0, 0)
  local vx1, vy1 = QM.Camera.to_map(1280, 720)
  local function on(x0, y0, x1, y1) return x1 > vx0 and x0 < vx1 and y1 > vy0 and y0 < vy1 end
  g.setColor(0.02, 0.02, 0.04)
  g.rectangle("fill", vx0 - 10, vy0 - 10, vx1 - vx0 + 20, vy1 - vy0 + 20)
  for i, d in ipairs(p.decks) do
    local top, foot = d.y0 - 44, d.y1 + 44
    if on(d.x0 - 60, top, d.x1 + 60, foot) then
      local x0, y0, x1, y1 = max(d.x0 - 60, vx0 - 20), max(top, vy0 - 20), min(d.x1 + 60, vx1 + 20), min(foot, vy1 + 20)
      lay("hull", x0, y0, x1, y1)
      g.setColor(0.45, 0.48, 0.5)
      g.setLineWidth(5)
      g.rectangle("line", d.x0 - 60, top, d.x1 - d.x0 + 120, foot - top)
    end
    if #p.decks > 1 and on(d.x0, d.y0 - 110, d.x1, d.y0) then
      g.setFont(QM.UI.font(40))
      g.setColor(0.6, 0.63, 0.66, 0.8)
      for x = 700, d.x1, 1900 do g.print(("%d  %s"):format(i, d.name:upper()), x, d.y0 - 100) end
    end
  end
  for _, r in ipairs(p.rooms) do
    if on(r.x0, r.y0, r.x1, r.y1) then
      local kind = M.kinds[r.kind]
      if kind.floor == "deck_way" then walkway(r)
      else lay(kind.floor, max(r.x0, floor(vx0) - 4), max(r.y0, floor(vy0) - 4), min(r.x1, vx1 + 4), min(r.y1, vy1 + 4)) end
      edges(r)
    end
  end
  for _, d in ipairs(p.doors) do
    if d.stairs then
      for _, at in ipairs({ { d.ax, d.ay, 1 }, { d.bx, d.by, -1 } }) do
        if on(at[1] - 130, at[2] - 130, at[1] + 130, at[2] + 130) then
          put(d.lift and "lift" or d.ladder and "ladder" or "stairs", at[1], at[2], 0, d.shut and 0.6 or 1)
          g.setFont(QM.UI.font(20, true))
          g.setColor(d.shut and 1 or 0.92, d.shut and 0.4 or 0.82, d.shut and 0.3 or 0.4)
          g.printf(d.shut and "SHUT" or at[3] == 1 and "UP" or "DOWN", at[1] - 60, at[2] + (d.lift and 130 or d.ladder and 34 or 58), 120, "center")
        end
      end
    elseif on(d.x0 - 20, d.y0 - 20, d.x1 + 20, d.y1 + 20) then door(d) end
  end
  for _, t in ipairs(p.things) do
    if on(t.x - t.w, t.y - t.h, t.x + t.w, t.y + t.h) then put(t.what, t.x, t.y, t.turn) end
  end
  g.pop()
end

--- Which rooms somebody of yours can look into: his own, and those whose open door he is near.
function M.look(p)
  local now = {}
  local function from(s)
    local e = p:at(s.x, s.y)
    if not e then return end
    if e.a then now[e.a], now[e.b] = true, true return end
    now[e] = true
    for _, d in ipairs(e.ways) do
      if not d.stairs and not d.shut and (d.x - s.x) ^ 2 + (d.y - s.y) ^ 2 < 620 ^ 2 then now[d.a], now[d.b] = true, true end
    end
  end
  for _, s in ipairs(W.army.all("allied")) do from(s) end
  for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" and v.health > 0 then from(v) end end
  for _, r in ipairs(p.rooms) do
    if now[r] then been[r] = true end
    r.want = now[r] and 0 or been[r] and SEEN or UNSEEN
  end
end

--- The dark, over everything that is in the room.
function M.dark(p)
  local vx0, vy0 = QM.Camera.to_map(0, 0)
  local vx1, vy1 = QM.Camera.to_map(1280, 720)
  for _, r in ipairs(p.rooms) do
    local want, is = r.want or UNSEEN, dark[r] or r.want or UNSEEN
    is = is + max(-0.02, min(0.02, want - is))
    dark[r] = is
    if is > 0.01 and r.x1 > vx0 and r.x0 < vx1 and r.y1 > vy0 and r.y0 < vy1 then
      g.setColor(0.01, 0.015, 0.03, is)
      g.rectangle("fill", r.x0, r.y0, r.x1 - r.x0, r.y1 - r.y0)
    end
  end
  for _, d in ipairs(p.doors) do
    local is = not d.stairs and min(dark[d.a], dark[d.b]) or 0
    if is > 0.01 and d.x1 > vx0 and d.x0 < vx1 and d.y1 > vy0 and d.y0 < vy1 then
      g.setColor(0.01, 0.015, 0.03, is)
      g.rectangle("fill", d.x0, d.y0, d.x1 - d.x0, d.y1 - d.y0)
    end
  end
  g.setColor(1, 1, 1)
end

return M
