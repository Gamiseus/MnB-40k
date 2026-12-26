-- Conditions in which the ground itself is different: walls, doors and wire, water and ice, what hides somebody and what is gone.
local W = MnB40k
local A, G = W.army, W.groups
local K = W.conditions.kit
local floor, max, min, sin, cos, pi, abs = math.floor, math.max, math.min, math.sin, math.cos, math.pi, math.abs
local g = love.graphics
local apart, harm = K.apart, K.harm

local function high() return QM.Camera.height() end
local function hear(name, x, y) W.cards.kit.hear(name, x, y) end

-- What nobody gets through. -----------------------------------------------------------------------------------------------------
local kept = setmetatable({}, { __mode = "k" })       -- by soldier or vehicle: where he last stood rightly, and in which area
--- Puts whoever has walked into one of these areas back where he came from. One with `shut` keeps those in it inside as well.
--- may(s, p, car): he gets through. Call it ten times a second.
function K.fence(walls, may)
  local function look(s, car)
    local p, k = K.area_at(walls, s.x, s.y), kept[s]
    if not k then
      kept[s] = { x = s.x, y = s.y, p = p }
      return
    end
    -- It has come to him, or he has been put somewhere else.
    local fair = p == k.p or not p and not k.p.shut or p and K.inside(p, k.x, k.y) or apart(k, s.x, s.y) > 150
    if fair or may and may(s, p or k.p, car) then k.x, k.y, k.p = s.x, s.y, p return end
    s.x, s.y = k.x, k.y
    if car then s.currentSpeed = 0 end
  end
  K.everybody(function(s) look(s) end)
  K.cars(function(v) look(v, true) end)
end
--- Tells soldiers to walk round these areas.
function K.block(id, walls)
  QM.Obstacles.clear(W.id(id))
  for _, p in ipairs(walls or {}) do
    if not p.off then QM.Obstacles.add(p.box and { box = { unpack(p.box) } } or { x = p.x, y = p.y, r = p.r }, W.id(id)) end
  end
end
--- What is left of a strip from the top to the bottom of the map with gaps in it: { { y = their middle, h = how wide }, ... }.
function K.strip(x0, x1, gaps)
  local out, from = {}, -40
  table.sort(gaps, function(a, b) return a.y < b.y end)
  for _, gap in ipairs(gaps) do
    if gap.y - gap.h / 2 > from then out[#out + 1] = { box = { x0, from, x1, gap.y - gap.h / 2 } } end
    from = max(from, gap.y + gap.h / 2)
  end
  if from < high() then out[#out + 1] = { box = { x0, from, x1, high() + 40 } } end
  return out
end
--- A condition with walls in it: c.walls. Whoever changes them sets c.new.
local function walled(id, def)
  local more, stop = def.tick, def.stop
  def.every = 0.1
  function def.enter(c) if not def.unseen then K.block(id, c.walls) end end
  function def.tick(c, dt)
    if more then more(c, dt) end
    if c.new then
      c.new = nil
      if not def.unseen then K.block(id, c.walls) end
    end
    K.fence(c.walls, def.may)
  end
  function def.stop(c)
    QM.Obstacles.clear(W.id(id))
    if stop then stop(c) end
  end
  return def
end
local function plates(p, col)
  local b = p.box
  g.setColor(0, 0, 0, 0.4)
  g.rectangle("fill", b[1] + 10, b[2], b[3] - b[1], b[4] - b[2])
  K.fill(p, col or { 0.26, 0.28, 0.3 })
  g.setColor(0.4, 0.42, 0.44)
  g.setLineWidth(3)
  g.rectangle("line", b[1], b[2], b[3] - b[1], b[4] - b[2])
  for y = b[2] + 30, b[4] - 8, 60 do g.rectangle("fill", b[1] + 5, y, b[3] - b[1] - 10, 4) end
end
local function door(p, open, warn)
  local b = p.box
  if open then
    g.setColor(0.35, 0.33, 0.25, 0.5)
    g.rectangle("fill", b[1], b[2], b[3] - b[1], b[4] - b[2])
  else plates(p, { 0.42, 0.33, 0.12 }) end
  g.setColor(warn and 1 or open and 0.2 or 0.9, warn and 0.5 + 0.5 * sin(W.now() * 9) or open and 0.9 or 0.2, 0.15)
  g.circle("fill", (b[1] + b[3]) / 2, b[2] - 9, 7)
  g.circle("fill", (b[1] + b[3]) / 2, b[4] + 9, 7)
end
--- Whether somebody has stood at a spot for so many seconds. p.work counts.
local function worked(p, dt, seconds, reach)
  local by
  A.near(p.x, p.y, reach or 65, function(s) by = s return true end)
  p.work = by and (p.work or 0) + dt or 0
  return p.work >= seconds and by or nil
end
local function console(p, text)
  W.missions.picture("control_desk", p.x, p.y)
  g.setColor(0.95, 0.2, 0.12, 0.5 + 0.5 * sin(W.now() * 5))
  g.circle("fill", p.x + 20, p.y - 13, 5)
  K.label(text, p.x, p.y - 50)
end

W.condition("lockdown", walled("lockdown", {
  start = function(c)
    c.walls = {}
    for i = 1, 2 do local x = player.endLine * i / 3 c.walls[i] = { box = { x - 24, -40, x + 24, high() + 40 } } end
    -- In one of the two parts that somebody starts in.
    local x, y = K.spot(0.16, 0.28)
    if K.rng(2) == 1 then x, y = K.spot(0.72, 0.84) end
    c.switch, c.new = { x = x, y = y, r = 40 }, true
  end,
  tick = function(c, dt)
    if c.open or not worked(c.switch, dt, 2) then return end
    c.open, c.new = true, true
    for _, p in ipairs(c.walls) do p.off = true end
    K.tell("The gates are open")
    QM.Sounds.play("metalSlam", 0.8)
  end,
  goals = function(c, side, goal)
    local s = c.switch
    if s and not c.open and (s.x < player.endLine / 2) == (side == "allied") then goal({ id = "switch", x = s.x, y = s.y, r = 60, act = "take", exact = true, weight = 1 }) end
  end,
  ground = function(c, ...)
    K.draws("walls", function(p) plates(p) end)(c, ...)
    if not c.switch then return end
    -- The player sees it once somebody of his is near.
    local found = c.found or c.open
    if not found then A.near(c.switch.x, c.switch.y, 520, function() found = true return true end, "allied") end
    c.found = found
    if found then console(c.switch, c.open and "Open" or "The switch") end
  end,
}))

-- Three walls with three doors each. c.doors: { box, wall }, off while it is open.
local function doors_of(c, shares, r)
  c.walls, c.doors, c.new = {}, {}, true
  for i, share in ipairs(shares) do
    local x, gaps = player.endLine * share, {}
    for k = 1, 3 do gaps[k] = { y = high() * (k * 2 - 1) / 6, h = r } end
    for _, p in ipairs(K.strip(x - 22, x + 22, gaps)) do c.walls[#c.walls + 1] = p end
    for k = 1, 3 do
      local d = { box = { x - 22, gaps[k].y - r / 2, x + 22, gaps[k].y + r / 2 }, off = true, wall = i }
      c.doors[#c.doors + 1], c.walls[#c.walls + 1] = #c.walls + 1, d
    end
  end
end
local function open_doors(c, wall)
  local n = 0
  for _, i in ipairs(c.doors) do if c.walls[i].wall == wall and c.walls[i].off then n = n + 1 end end
  return n
end
local function empty(p)
  local b = p.box
  local x, y, free = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2, true
  A.near(x, y, 110, function() free = false return true end)
  return free
end
local function draw_doors(c, x0, y0, x1, y1)
  for _, p in ipairs(c.walls or {}) do
    if K.seen(p, x0, y0, x1, y1) then if p.wall then door(p, p.off, p.warns) else plates(p) end end
  end
end
W.condition("emergency_bulkheads", walled("emergency_bulkheads", {
  start = function(c)
    doors_of(c, { 0.3, 0.5, 0.7 }, 170)
    local x, y = K.spot(0.42, 0.47)
    c.room, c.sides, c.behind = { x = x, y = y, r = 60 }, {}, {}
  end,
  tick = function(c, dt)
    for _, group in ipairs(G.all()) do
      local x, y = G.centre(group)
      local was = c.sides[group.id] or {}
      c.sides[group.id] = was
      for wall = 1, x and 3 or 0 do
        local wx = player.endLine * (0.1 + 0.2 * wall)
        local now = x < wx and 1 or 2
        if was[wall] and was[wall] ~= now then
          local best, near
          for _, i in ipairs(c.doors) do
            local p = c.walls[i]
            local d = abs((p.box[2] + p.box[4]) / 2 - y)
            if p.wall == wall and p.off and (not near or d < near) then best, near = p, d end
          end
          if best then best.warns = true end
        end
        was[wall] = now
      end
    end
    -- It shuts when the last one is through. One in each wall always stays open.
    for _, i in ipairs(c.doors) do
      local p = c.walls[i]
      if p.warns and open_doors(c, p.wall) <= 1 then p.warns = nil
      elseif p.warns and empty(p) then
        p.off, p.warns, c.new, c.shut = nil, nil, true, (c.shut or 0) + 1
        hear("metalSlam", p.box[1], p.box[2])
      end
    end
    if worked(c.room, dt, 3) then
      c.room.work = 0
      for _, i in ipairs(c.doors) do c.new, c.walls[i].off = c.new or not c.walls[i].off, true end
      if c.new then K.tell("The blast doors are open again") end
    end
  end,
  ground = function(c, ...)
    draw_doors(c, ...)
    if c.room then console(c.room, "Control room") end
  end,
}))

local GRINDS, GROAN = 45, 6
W.condition("shifting_decks", walled("shifting_decks", {
  start = function(c)
    doors_of(c, { 0.26, 0.42, 0.58, 0.74 }, 190)
    for wall = 1, 4 do c.walls[c.doors[(wall - 1) * 3 + K.rng(3)]].off = nil end
    c.next = 20
  end,
  tick = function(c, dt)
    c.next = c.next - dt
    if c.next <= GROAN and not c.told then
      c.told = K.rng(4)
      local open, shut = {}, {}
      for _, i in ipairs(c.doors) do
        local p = c.walls[i]
        if p.wall == c.told then table.insert(p.off and open or shut, i) end
      end
      c.pair = { K.any(open), K.any(shut) }
      for _, i in ipairs(c.pair) do c.walls[i].warns = true end
      QM.Sounds.play("rockDestroyed", 0.5)
      K.tell("The wrecks are grinding together")
    elseif c.next <= 0 then
      c.next, c.told, c.new, c.moved = GRINDS, nil, true, (c.moved or 0) + 1
      for _, i in ipairs(c.pair) do c.walls[i].off, c.walls[i].warns = not c.walls[i].off or nil, nil end
      QM.Sounds.play("metalSlam", 0.7)
    end
  end,
  ground = draw_doors,
}))

-- Houses, for a map that has too few.
local function buildings()
  local out = {}
  for _, o in ipairs(QM.Map.occupied()) do
    local b = o[1]
    if o[2] == "building" and b[3] - b[1] > 70 and b[4] - b[2] > 70 then out[#out + 1] = { box = b, entry = o[3] } end
  end
  return out
end
local function houses(n)
  for i = #buildings() + 1, n do
    local x, y = K.spot(0.12 + 0.76 * (i - 1) / n, 0.12 + 0.76 * i / n)
    QM.Map.place("farmHouse", x, y, { id = W.id("houses") })
  end
end

local RINGS, LOCKED = { first = 60, every = 160 }, 60
W.condition("quarantine_bells", walled("quarantine_bells", {
  start = function(c)
    houses(6)
    c.walls, c.next = {}, RINGS.first
  end,
  tick = function(c, dt)
    c.next = c.next - dt
    if c.next <= 0 then
      c.next, c.till, c.new, c.walls = RINGS.every, W.now() + LOCKED, true, {}
      c.rung = (c.rung or 0) + 1
      for i, b in ipairs(buildings()) do c.walls[i] = { box = b.box, shut = true } end
      K.bell()
      K.tell("The bell: every door is locked for a minute")
    elseif c.till and W.now() >= c.till then
      for _, p in ipairs(c.walls) do p.shut = nil end
      c.till, c.walls, c.new = nil, {}, true
      K.tell("The doors are open again")
    end
  end,
  sky = K.draws("walls", function(p)
    local b = p.box
    g.setColor(0.95, 0.75, 0.1, 0.75 + 0.25 * sin(W.now() * 4))
    g.setLineWidth(5)
    g.rectangle("line", b[1], b[2], b[3] - b[1], b[4] - b[2])
    K.label("Locked", (b[1] + b[3]) / 2, (b[2] + b[4]) / 2 - 9)
  end),
  screen = function(c, w) if c.till then K.clock("The doors are locked for", c.till - W.now(), w) end end,
}))

-- Wire from edge to edge. Leaders and engineers have cutters, a tank flattens it, and some can jump.
local CUTS, GAP = 5, 120
local WIRES = { 0.32, 0.5, 0.68 }
local TOOLS = { combat_engineer = true, breacha_boy = true }
local OVER = { stormboy = true }
local function jumps(s)
  local unit = A.unit(s)
  if OVER[unit.id] == nil then
    OVER[unit.id] = false
    local kind = s.creature and Creatures.kind(Creatures.of(s))
    for _, move in pairs(kind and kind.moves or {}) do if move.type == "leap" then OVER[unit.id] = true end end
    if kind and kind.body and kind.body.flies then OVER[unit.id] = true end
  end
  return OVER[unit.id]
end
local function lay_wire(c)
  c.walls = {}
  for i, share in ipairs(WIRES) do
    for _, p in ipairs(K.strip(player.endLine * share - 17, player.endLine * share + 17, c.gaps[i])) do
      p.wire = i
      c.walls[#c.walls + 1] = p
    end
  end
end
local function cut(c, wire, y)
  table.insert(c.gaps[wire], { y = K.on_map(y), h = GAP })
  c.cuts = (c.cuts or 0) + 1
  lay_wire(c)
end
W.condition("wire_everywhere", walled("wire_everywhere", {
  -- Whoever walks round would never get to it.
  unseen = true,
  start = function(c)
    c.gaps, c.work = { {}, {}, {} }, {}
    lay_wire(c)
  end,
  may = function(s, _, car)
    if car then return not W.vehicles.unit(s).mount end
    return jumps(s)
  end,
  tick = function(c, dt)
    K.cars(function(v, def)
      local p = not def.mount and K.area_at(c.walls, v.x, v.y)
      if p then cut(c, p.wire, v.y) end
    end)
    local at_it = {}
    K.everybody(function(s)
      local group = G.of(s)
      if not (TOOLS[s.wh.unit] or group and group.leader == s.id) or jumps(s) then return end
      for _, p in ipairs(c.walls) do
        if abs((p.box[1] + p.box[3]) / 2 - s.x) < 52 and s.y > p.box[2] and s.y < p.box[4] then at_it[s.id] = { p.wire, s.y } break end
      end
    end)
    for id, at in pairs(at_it) do
      c.work[id] = (c.work[id] or 0) + dt
      if c.work[id] >= CUTS then
        c.work[id] = nil
        cut(c, at[1], at[2])
      end
    end
    for id in pairs(c.work) do if not at_it[id] then c.work[id] = nil end end
  end,
  ground = function(c, x0, y0, x1, y1)
    for _, p in ipairs(c.walls or {}) do
      if K.seen(p, x0, y0, x1, y1) then
        local b = p.box
        g.setLineWidth(2)
        for y = max(b[2], y0 - 30), min(b[4], y1 + 30) - 12, 15 do
          g.setColor(0.36, 0.33, 0.3)
          g.ellipse("line", (b[1] + b[3]) / 2, y + 6, 17, 11)
          g.setColor(0.6, 0.57, 0.52)
          g.line(b[1] + 3, y, b[1] + 9, y + 7)
          g.line(b[3] - 3, y + 3, b[3] - 10, y + 9)
        end
        g.setColor(0.25, 0.18, 0.12)
        for y = b[2], b[4], 120 do g.rectangle("fill", (b[1] + b[3]) / 2 - 4, y, 8, 22) end
      end
    end
  end,
  sky = function(c)
    for id, n in pairs(c.work or {}) do
      local s = A.by_id(id)
      if s and n > 0.5 and (s.faction == "allied" or s.flagged > 0) then K.label("Cutting", s.x, s.y - 44) end
    end
  end,
}))

-- Vehicles and the ground. -----------------------------------------------------------------------------------------------------------
-- They go round the rim: pushed out, and a little along it so that nobody stays behind a crater.
W.condition("shell_holed", {
  every = 0,
  start = function(c) c.areas = K.laid("shell_holed", 62) end,
  tick = function(c, dt)
    K.cars(function(v)
      local p = K.area_at(c.areas, v.x, v.y)
      if not p then return end
      local dx, dy = v.x - p.x, v.y - p.y
      local d = max(1, math.sqrt(dx * dx + dy * dy))
      local side = dy >= 0 and 1 or -1
      v.x, v.y = p.x + dx / d * p.r, K.on_map(p.y + dy / d * p.r + side * 45 * dt)
      c.kept = (c.kept or 0) + 1
    end)
  end,
})

local BESIDE = 120
W.condition("one_clear_road", {
  every = 0.05,
  start = function(c)
    c.road = K.place("road").y
    c.piles = {}
    for i = 1, 34 do
      local x, y = K.spot(0.06 + 0.9 * (i - 1) / 34, 0.06 + 0.9 * i / 34)
      if abs(y - c.road) > BESIDE + 60 then
        QM.Map.place("rubble", x, y, { id = W.id("one_clear_road") })
        c.piles[#c.piles + 1] = { x = x, y = y, r = 85 }
      end
    end
  end,
  -- Whoever starts beside it may get to it, but never further from it.
  tick = function(c)
    K.cars(function(v)
      local off, was = abs(v.y - c.road), v.wh.off_road
      if off > max(BESIDE, was or off) then
        v.y = c.road + (v.y > c.road and 1 or -1) * max(BESIDE, was)
        c.kept = (c.kept or 0) + 1
        off = abs(v.y - c.road)
      end
      v.wh.off_road = off
    end)
  end,
  ground = function(c, x0, y0, x1, y1)
    K.draws("piles", function(p)
      W.missions.picture("rubble", p.x, p.y, p.x, p.r / 125)
    end)(c, x0, y0, x1, y1)
    if not c.road then return end
    g.setColor(0.95, 0.8, 0.3, 0.22)
    g.setLineWidth(3)
    for _, y in ipairs({ c.road - BESIDE - 30, c.road + BESIDE + 30 }) do
      for x = x0 - x0 % 90, x1, 90 do g.line(x, y, x + 45, y) end
    end
  end,
})

-- Buildings that come down. ----------------------------------------------------------------------------------------------------------
--- A building comes down on whoever is in it. men: how hard it hits them.
function K.collapse(b, men)
  local x, y = (b.box[1] + b.box[3]) / 2, (b.box[2] + b.box[4]) / 2
  QM.Map.remove(b.entry)
  K.crush(b, men, 130, "rubble")
  QM.Map.place("rubble", x, y, { id = W.id("rotten_floors") })
  for _ = 1, 14 do QM.Particles.spawn("wh_dust", x + K.either((b.box[3] - b.box[1]) / 2), y + K.either((b.box[4] - b.box[2]) / 2)) end
  hear("rockDestroyed", x, y)
  K.tell("A building has collapsed")
end
K.houses, K.buildings = houses, buildings
local HOLDS = 8
W.condition("rotten_floors", {
  every = 0.5,
  start = function() houses(5) end,
  tick = function(c)
    for _, b in ipairs(buildings()) do
      local n = 0
      K.everybody(function(s) if K.inside(b, s.x, s.y) then n = n + 1 end end)
      if n > HOLDS then
        K.collapse(b, 95)
        c.fallen = (c.fallen or 0) + 1
        return
      end
    end
  end,
})

local LEFT_OVER = 0.12
--- Takes every crate off the map, and what lies about to be picked up.
function K.no_crates()
  player.lootables = {}
  for i = #player.placeables, 1, -1 do
    local o = player.placeables[i]
    -- Whatever has a picture of its own stands on a crate too.
    if o and not o.qmArt and (o.name:find("^crate%d$") or o.name:find("^ammoCrate")) then QM.Map.remove(o) end
  end
end
W.condition("nothing_left", {
  start = function(c)
    K.no_crates()
    c.taken = 0
    for _, o in ipairs(QM.Map.occupied()) do
      if o[2] ~= "road" and o[1][1] < player.endLine and K.rng() > LEFT_OVER and QM.Map.remove(o[3]) then c.taken = c.taken + 1 end
    end
  end,
})

-- Every wall as it was at the start, with the cover that belongs to it.
local GROWS, BONES = 60, { "achWall", "sandBags", "barrelWall", "barricade", "fence1", "fence2", "fence3", "brickStack" }
local function plain(t)
  local out = {}
  for k, v in pairs(t) do if type(v) ~= "table" and type(v) ~= "userdata" and type(v) ~= "function" then out[k] = v end end
  return out
end
W.condition("bones_of_the_city", {
  every = 1,
  start = function(c)
    for i = 1, 14 do
      local x, y = K.spot(0.14 + 0.72 * (i - 1) / 14, 0.14 + 0.72 * i / 14)
      QM.Map.place("achWall", x, y, { id = W.id("bones") })
    end
    c.bones = {}
    for _, name in ipairs(BONES) do
      for _, o in ipairs(QM.Map.objects({ object = name, list = "placeables" })) do
        local w, h = QM.Map.img(o.entry):getDimensions()
        local b = { x = o.entry.x, y = o.entry.y, r = 60, a = (o.entry.rotation or 0) + (w > h and 0 or pi / 2), wall = plain(o.entry), cover = {} }
        for _, e in ipairs(player.groundType) do if e.cheeseID ~= nil and e.cheeseID == o.entry.cheeseID then b.cover[#b.cover + 1] = plain(e) end end
        c.bones[#c.bones + 1] = b
      end
    end
  end,
  tick = function(c)
    local there = {}
    for _, o in ipairs(player.placeables) do there[o.name .. " " .. floor(o.x) .. " " .. floor(o.y)] = true end
    for _, b in ipairs(c.bones) do
      if there[b.wall.name .. " " .. floor(b.x) .. " " .. floor(b.y)] then b.gone = nil
      else
        b.gone = b.gone or W.now()
        if W.now() - b.gone >= GROWS then
          table.insert(player.placeables, plain(b.wall))
          for _, e in ipairs(b.cover) do table.insert(player.groundType, plain(e)) end
          b.gone, c.grown = nil, (c.grown or 0) + 1
        end
      end
    end
  end,
  sky = K.draws("bones", function(b)
    -- Ribs along it, or the stumps they grow from.
    local k = b.gone and 0.15 + 0.6 * (W.now() - b.gone) / GROWS or 1
    g.push()
    g.translate(b.x, b.y)
    g.rotate(b.a)
    g.setLineWidth(5)
    for i = -2, 2 do
      g.setColor(0.85, 0.8, 0.68, 0.9)
      g.line(i * 21, 15 * k, i * 21 + 4, 0, i * 21, -15 * k)
    end
    g.setColor(0.74, 0.68, 0.55, 0.9)
    if not b.gone then g.line(-48, 0, 48, 0) end
    g.pop()
  end),
})

-- Water. --------------------------------------------------------------------------------------------------------------------------------
K.buff("wading", { name = "In the water", move_bonus = -50 })
-- Nobody lies down in it, and nothing stands in it.
local function on_their_feet(areas)
  K.everybody(function(s)
    if s.creature or not K.area_at(areas, s.x, s.y) then return end
    s.pinned = 0
    if s.state == "pinned" or s.state == "pinCover" or tostring(s.state):find("^prone") then s.state, s.stateTimer = "idle", 0 end
  end)
end
local function clear(areas)
  for _, o in ipairs(QM.Map.occupied()) do
    local b = o[1]
    if o[2] ~= "road" and K.area_at(areas, (b[1] + b[3]) / 2, (b[2] + b[4]) / 2) then QM.Map.remove(o[3]) end
  end
end
local function banks(p) K.fill({ box = { p.box[1] - 14, p.box[2], p.box[3] + 14, p.box[4] } }, { 0.27, 0.23, 0.16, 0.85 }) end
local function water(p) K.liquid(p, K.WATER, K.WAVE) end
local function river(p) banks(p) water(p) end

W.condition("flooded", K.patches({
  every = 0.3, buff = "wading",
  make = function()
    local out = {}
    for i = 1, 3 do
      local x, h = player.endLine * (0.12 + 0.19 * i), high()
      for _, p in ipairs(K.strip(x - 95, x + 95, { { y = h * (0.12 + 0.13 * K.rng()), h = 170 }, { y = h * (0.7 + 0.15 * K.rng()), h = 170 } })) do out[#out + 1] = p end
    end
    clear(out)
    return out
  end,
  tick = function(c) on_their_feet(c.areas) end,
  ground = K.draws("areas", river),
}))

-- Deep water: nobody gets in, and whom it reaches is in trouble.
local function drown(c, dt, hurts)
  K.everybody(function(s) if K.area_at(c.walls, s.x, s.y) then harm(s, hurts * dt, "water") end end)
  on_their_feet(c.walls)
end
local function wades(c, s) return K.area_at(c.walls, s.x, s.y) and "wading" or nil end

local FORD, MOVES, CRUMBLES = 210, 90, 10
W.condition("river_in_flood", walled("river_in_flood", {
  start = function(c)
    c.y, c.next, c.new = high() * (0.3 + 0.4 * K.rng()), MOVES, true
    local x = player.endLine / 2
    clear({ { box = { x - 130, -50, x + 130, high() + 50 } } })
    c.walls = K.strip(x - 125, x + 125, { { y = c.y, h = FORD } })
  end,
  tick = function(c, dt)
    c.next = c.next - dt
    if c.next <= CRUMBLES and not c.told then
      c.told = true
      K.tell("The banks at the crossing are giving way")
    elseif c.next <= 0 then
      c.y = c.y < high() / 2 and high() * (0.6 + 0.25 * K.rng()) or high() * (0.15 + 0.25 * K.rng())
      c.next, c.told, c.new, c.moved = MOVES, nil, true, (c.moved or 0) + 1
      c.walls = K.strip(player.endLine / 2 - 125, player.endLine / 2 + 125, { { y = c.y, h = FORD } })
      K.tell("The crossing has moved")
    end
    drown(c, dt, 9)
  end,
  hold = wades,
  ground = function(c, ...)
    K.draws("walls", river)(c, ...)
    if not c.y then return end
    local x = player.endLine / 2
    local p = { box = { x - 139, c.y - FORD / 2, x + 139, c.y + FORD / 2 } }
    K.liquid(p, { 0.38, 0.32, 0.22, 0.9 }, { 0.6, 0.65, 0.6, 0.5 })
    if c.told then K.warning(p, 1 - c.next / CRUMBLES) end
  end,
}))

-- Cracks between the sheets. Where two of them touch goes up and down with the drift.
local CRACKS, TOUCH = { 0.24, 0.41, 0.59, 0.76 }, 240
local function drift(c)
  c.walls, c.touch = {}, {}
  for i, share in ipairs(CRACKS) do
    local x, y = player.endLine * share, high() * (0.5 + 0.32 * sin(W.now() * 0.045 + i * 1.9))
    c.touch[i] = { x = x, y = y, r = TOUCH / 2 }
    for _, p in ipairs(K.strip(x - 62, x + 62, { { y = y, h = TOUCH } })) do c.walls[#c.walls + 1] = p end
  end
  c.new = true
end
W.condition("pack_ice", walled("pack_ice", {
  start = drift,
  tick = function(c, dt)
    c.next = (c.next or 0) - dt
    if c.next <= 0 then
      c.next = 1.5
      drift(c)
    end
    drown(c, dt, 7)
  end,
  hold = wades,
  ground = function(c, x0, y0, x1, y1)
    g.setColor(0.82, 0.9, 0.95, 0.3)
    g.rectangle("fill", x0, y0, x1 - x0, y1 - y0)
    K.draws("walls", water)(c, x0, y0, x1, y1)
    for _, share in ipairs(CRACKS) do
      -- The edges of the sheets.
      for _, side in ipairs({ -1, 1 }) do
        local x, line = player.endLine * share + side * 62, {}
        if x > x0 - 60 and x < x1 + 60 then
          for y = -20, high() + 20, 40 do line[#line + 1], line[#line + 2] = x + 9 * sin(y * 0.05 + share * 40), y end
          g.setColor(0.92, 0.97, 1)
          g.setLineWidth(9)
          g.line(line)
        end
      end
    end
    K.draws("touch", function(p)
      K.fill({ box = { p.x - 66, p.y - p.r, p.x + 66, p.y + p.r } }, { 0.85, 0.92, 0.96, 0.95 })
      g.setColor(0.55, 0.7, 0.8)
      g.setLineWidth(2)
      g.line(p.x, p.y - p.r, p.x - 8, p.y - p.r / 3, p.x + 7, p.y + p.r / 3, p.x, p.y + p.r)
    end)(c, x0, y0, x1, y1)
  end,
}))

local TIDE, RISES = 360, 45
W.condition("low_tide", walled("low_tide", {
  start = function(c)
    local long, h = player.endLine, high()
    c.walls, c.floor = {}, { box = { long * 0.28, h * 0.52, long * 0.72, h + 40 } }
  end,
  tick = function(c, dt)
    if W.now() < TIDE then return end
    local b = c.floor.box
    local top = b[4] - (b[4] - b[2]) * min(1, (W.now() - TIDE) / RISES)
    if not c.walls[1] then
      c.walls[1] = { box = { b[1], top, b[3], b[4] } }
      K.tell("The tide is coming in")
    end
    if top ~= c.walls[1].box[2] then c.walls[1].box[2], c.new = top, true end
    drown(c, dt, 9)
  end,
  hold = wades,
  ground = function(c, ...)
    if c.floor then K.liquid(c.floor, { 0.25, 0.22, 0.17, 0.75 }, { 0.42, 0.42, 0.38, 0.35 }) end
    K.draws("walls", water)(c, ...)
  end,
  screen = function(c, w) if W.now() < TIDE then K.clock("The tide comes back in", TIDE - W.now(), w) end end,
}))

local FLOODS, ROWS, SHUTS = 75, 4, 8
W.condition("broken_dyke", K.patches({
  every = 0.5, buff = "wading",
  make = function(c)
    local x, y = K.free(player.endLine * (0.42 + 0.16 * K.rng()), high() * 0.14)
    c.gate, c.rows, c.next = { x = x, y = y, work = 0 }, 0, 20
    return {}
  end,
  tick = function(c, dt)
    on_their_feet(c.areas)
    if c.shut then return end
    c.next = c.next - dt
    if c.next <= 0 and c.rows < ROWS then
      local h = high() * 0.18
      c.rows, c.next = c.rows + 1, FLOODS
      c.areas[c.rows] = { box = { player.endLine * 0.12, high() - c.rows * h, player.endLine * 0.88, high() - (c.rows - 1) * h }, since = W.now() }
      K.tell("The next field is under water")
    end
    if worked(c.gate, dt, SHUTS) then
      c.shut = true
      K.tell("The gates of the dyke are shut")
    end
  end,
  ground = function(c, ...)
    K.draws("areas", function(p) K.liquid(p, { 0.13, 0.22, 0.25, 0.72 }, K.WAVE, min(1, (W.now() - p.since) / 6)) end)(c, ...)
    if c.gate then console(c.gate, c.shut and "The gates are shut" or c.gate.work > 0 and "Shutting the gates" or "The gates of the dyke") end
  end,
}))

local POUR = { every = 55, full = 20, warn = 6 }
local function poured(c, i)
  local t = (W.now() + i * 14) % POUR.every
  if t < POUR.full then return 1 end
  return POUR.every - t < POUR.warn and 1 - (POUR.every - t) / POUR.warn or 0
end
W.condition("molten_pour", K.patches({
  every = 0.25,
  make = function(c)
    local out = {}
    for i = 1, 4 do
      local x = player.endLine * (0.1 + 0.16 * i)
      out[i] = { box = { x - 48, -40, x + 48, high() + 40 }, off = true }
    end
    clear(out)
    c.beds = {}
    for i, p in ipairs(out) do c.beds[i] = { box = p.box, nr = i } end
    return out
  end,
  tick = function(c)
    local new = false
    for i, p in ipairs(c.areas) do
      local off = poured(c, i) < 1 or nil
      if off ~= p.off then p.off, new = off, true end
    end
    if new then K.block("molten_pour", c.areas) end
  end,
  hit = function(_, s, dt) harm(s, 70 * dt, "fire") end,
  car = function(_, v, dt) W.vehicles.hurt(v, 60 * dt, { kind = "fire", pen = 3, paced = true }) end,
  stop = function() QM.Obstacles.clear(W.id("molten_pour")) end,
  ground = K.draws("beds", function(p, c)
    local k = poured(c, p.nr)
    K.fill(p, { 0.13, 0.1, 0.09, 0.95 })
    if k == 1 then
      K.liquid(p, { 0.86, 0.3, 0.05 }, { 1, 0.85, 0.35, 0.9 })
      -- Hottest in the middle, with dark crust that floats along.
      local b = p.box
      for i = 1, 3 do K.fill({ box = { b[1] + i * 13, b[2], b[3] - i * 13, b[4] } }, { 1, 0.62, 0.14, 0.25 }) end
      for i = 1, 40 do
        local y = b[2] + ((i * 0.618 + W.now() * 0.02) % 1) * (b[4] - b[2])
        K.fill({ x = b[1] + 12 + (i * 0.7548 % 1) * 72, y = y, r = 6 + i % 4 * 3 }, { 0.42, 0.13, 0.05, 0.75 })
      end
    elseif k > 0 then K.fill(p, { 0.9, 0.3, 0.05, 0.25 + 0.4 * k * (0.5 + 0.5 * sin(W.now() * 8)) }) end
    g.setColor(0.35, 0.33, 0.3)
    g.rectangle("fill", p.box[1] - 9, p.box[2], 9, p.box[4] - p.box[2])
    g.rectangle("fill", p.box[3], p.box[2], 9, p.box[4] - p.box[2])
  end),
}))

-- Ice. ----------------------------------------------------------------------------------------------------------------------------------
local function heavy(s) return A.unit(s).monster or (A.unit(s).hp or 0) >= 400 end
--- How far down the map the ice goes: a road near the lower edge is a quay.
function K.ice_ends()
  local road = K.place("road").box
  return road[2] > high() * 0.7 and road[2] - 110 or high()
end
W.condition("marked_ice", {
  every = 0.3,
  start = function(c)
    -- Where the map has thin ice already it is that.
    c.areas = {}
    for i, p in ipairs(QM.Maps.areas("thin_ice")) do c.areas[i] = { x = p.x, y = p.y, r = p.r or p.radius or 85, drawn = true } end
    if not c.areas[4] then c.areas = K.areas(11, 150, 0.12, 0.88, nil, 100, 100, K.ice_ends() - 150) end
  end,
  on_explosion = function(c, x, y) for _, p in ipairs(c.areas or {}) do if not p.broken and K.inside(p, x, y) then p.breaks = true end end end,
  tick = function(c)
    K.cars(function(v) local p = K.area_at(c.areas, v.x, v.y) if p and not p.broken then p.breaks = true end end)
    K.everybody(function(s) local p = heavy(s) and K.area_at(c.areas, s.x, s.y) if p and not p.broken then p.breaks = true end end)
    for _, p in ipairs(c.areas) do
      if p.breaks and not p.broken then
        p.broken, p.breaks, c.broken = true, nil, (c.broken or 0) + 1
        K.everybody(function(s) if K.inside(p, s.x, s.y) then harm(s, heavy(s) and 280 or 45, "ice") end end)
        K.cars(function(v) if K.inside(p, v.x, v.y) then W.vehicles.hurt(v, 1e4, { kind = "ice", pen = 3, x = v.x, y = v.y }) end end)
        hear("rockDestroyed", p.x, p.y)
      end
    end
  end,
  hold = function(c, s)
    local p = K.area_at(c.areas, s.x, s.y)
    return p and p.broken and "wading" or nil
  end,
  ground = K.draws("areas", function(p)
    -- A map's own is open water in its picture, so there it is the ice on it that is drawn.
    if p.broken then return not p.drawn and W.missions.picture("black_pool", p.x, p.y, 0, p.r / 145) end
    K.fill({ x = p.x, y = p.y, r = p.r * (p.drawn and 1.12 or 1) }, { 0.72, 0.84, 0.92, 0.75 })
    g.setColor(0.25, 0.42, 0.55, 0.85)
    g.setLineWidth(2)
    for i = 1, 7 do
      local a, x, y, line = i * 0.9 + p.x, p.x, p.y, { p.x, p.y }
      for k = 1, 4 do
        a = a + 0.5 * sin(k * 7 + i * 3 + p.y)
        x, y = x + cos(a) * p.r * 0.22, y + sin(a) * p.r * 0.22
        line[#line + 1], line[#line + 2] = x, y
      end
      g.line(line)
    end
  end),
})

local SAILS, SHIP = 120, { speed = 48, w = 210, h = 620 }
W.condition("icebreaker", walled("icebreaker", {
  start = function(c) c.x, c.walls = player.endLine * (0.44 + 0.12 * K.rng()), {} end,
  -- Those on foot can swim, slowly and in the cold.
  may = function(_, _, car) return not car end,
  unseen = true,
  tick = function(c, dt)
    if W.now() < SAILS then return end
    if not c.y then
      c.y = -SHIP.h / 2
      c.walls[1] = { box = { c.x - 85, -60, c.x + 85, -50 } }
      K.tell("An icebreaker is coming through")
    end
    if c.y < high() + SHIP.h then
      c.y = c.y + SHIP.speed * dt
      local p = { box = { c.x - 90, c.y - SHIP.h / 2, c.x + 90, c.y + SHIP.h / 2 } }
      K.crush(p, 1e3, 1e3)
      c.walls[1].box[4] = min(high() + 60, c.y + SHIP.h / 2)
    end
    drown(c, dt, 4)
  end,
  hold = wades,
  ground = K.draws("walls", function(p)
    K.fill({ box = { p.box[1] - 16, p.box[2], p.box[3] + 16, p.box[4] } }, { 0.85, 0.93, 0.97, 0.9 })
    water(p)
  end),
  sky = function(c)
    if not c.y or c.y > high() + SHIP.h then return end
    local x, y, w = c.x, c.y, SHIP.w / 2
    W.missions.picture("icebreaker", x, y, 0, w / 113)
    for i = 0, 7 do K.glow(x + (i % 2 == 0 and -28 or 28) + 12 * sin(W.now() + i), y - 177 - floor(i / 2) * 34, 38 + i * 5, 0.25, 0.25, 0.25, 0.5 - floor(i / 2) * 0.12) end
  end,
  screen = function(c, w) if W.now() < SAILS then K.clock("The icebreaker comes through in", SAILS - W.now(), w) end end,
}))

-- What hides. ---------------------------------------------------------------------------------------------------------------------------
-- Bands from top to bottom: ridges, and dips between them.
local BAND = { ridge = 260, dip = 520 }
local function dip_of(x)
  local at = x % (BAND.ridge + BAND.dip)
  return at >= BAND.ridge and floor(x / (BAND.ridge + BAND.dip)) or nil
end
W.condition("dead_ground", {
  blind = function(_, from, to)
    local dip = dip_of(to.x)
    return dip ~= nil and dip_of(from.x) ~= dip
  end,
  ground = function(_, x0, y0, x1, y1)
    local step = BAND.ridge + BAND.dip
    for x = floor(x0 / step) * step, x1, step do
      g.setColor(0.95, 0.88, 0.65, 0.1)
      g.rectangle("fill", x + 30, y0, BAND.ridge - 60, y1 - y0)
      for i = 0, 5 do
        g.setColor(0, 0, 0, 0.055)
        g.rectangle("fill", x + BAND.ridge + i * 36, y0, BAND.dip - i * 72, y1 - y0)
      end
      g.setLineWidth(2)
      g.setColor(0, 0, 0, 0.35)
      for y = floor(y0 / 32) * 32, y1, 32 do
        g.line(x + BAND.ridge - 4, y, x + BAND.ridge + 24, y + 5)
        g.line(x + 4, y, x - 24, y + 5)
      end
    end
  end,
})

local ON_HIS_KNEE, LOUD, NEAR = 1.5, 4, 90
local rests, fired = {}, {}
-- Whoever stays where he is and doesn't shoot goes down on one knee.
local function crouches(s)
  if s.pinned == 1 or s.state == "pinCover" then return true end
  return (rests[s.id] or 0) >= ON_HIS_KNEE and W.now() - (fired[s.id] or -1e9) > LOUD
end
W.condition("tall_grain", K.patches({
  every = 0.5,
  enter = function() rests, fired = {}, {} end,
  make = function()
    local out = {}
    for i, p in ipairs(K.areas(10, 0, 0.08, 0.92)) do
      local y = i % 2 == 0 and high() * 0.06 or high() * 0.54
      out[i] = { box = { p.x - player.endLine * 0.036, y, p.x + player.endLine * 0.036, y + high() * 0.4 } }
    end
    return out
  end,
  on_soldier_fired = function(_, s) fired[s.id] = W.now() end,
  tick = function(_, dt) K.everybody(function(s) rests[s.id] = s.moving == 1 and 0 or (rests[s.id] or 0) + dt end) end,
  blind = function(c, from, to)
    return to.weapon ~= nil and to.wh ~= nil and K.area_at(c.areas, to.x, to.y) ~= nil and crouches(to) and apart(from, to.x, to.y) > NEAR
  end,
  ground = K.draws("areas", function(p) K.grain(p.box) end),
  sky = function(c)
    -- The stalks close over him.
    K.everybody(function(s)
      if not (K.area_at(c.areas, s.x, s.y) and crouches(s)) or s.faction == "axis" and s.flagged <= 0 then return end
      g.setLineWidth(3)
      for i = -4, 4 do
        g.setColor(0.72 + 0.03 * (i % 3), 0.6, 0.26, 0.85)
        g.line(s.x + i * 6, s.y + 20, s.x + i * 6 + 3 * sin(W.now() * 1.3 + i), s.y - 16 - i % 3 * 5)
      end
    end)
  end,
}))

-- Three dunes that wander to another place every few minutes.
local STANDS, WANDERS = 150, 45
W.condition("walking_dunes", K.heights({
  make = function(c)
    c.next = STANDS
    return K.areas(4, 290, 0.2, 0.8)
  end,
  tick = function(c, dt)
    c.next = c.next - dt
    if c.next <= 0 then
      c.next, c.walked = STANDS, (c.walked or 0) + 1
      for i, to in ipairs(K.areas(4, 290, 0.2, 0.8)) do
        local p = c.areas[i]
        p.x0, p.y0, p.x1, p.y1, p.at = p.x, p.y, to.x, abs(to.y - p.y) > 200 and to.y or high() - p.y, W.now()
      end
      K.tell("The dunes are moving")
    end
    for _, p in ipairs(c.areas) do
      if p.at then
        local k = min(1, (W.now() - p.at) / WANDERS)
        p.x, p.y = p.x0 + (p.x1 - p.x0) * k, p.y0 + (p.y1 - p.y0) * k
        if k == 1 then p.at = nil end
      end
    end
  end,
  ground = K.draws("areas", function(p)
    for i = 0, 5 do
      g.setColor(0.86, 0.72, 0.45, 0.2)
      g.ellipse("fill", p.x + i * 8, p.y - i * 6, p.r - i * 42, (p.r - i * 42) * 0.86)
    end
    g.setColor(0.4, 0.3, 0.16, 0.6)
    g.setLineWidth(3)
    g.arc("line", "open", p.x, p.y, p.r * 0.96, 0.15, pi - 0.5, 26)
    g.setColor(1, 0.9, 0.65, 0.4)
    for i = 1, 5 do g.arc("line", "open", p.x + 20, p.y - 10, p.r * i / 6, -2.3, -0.6, 14) end
  end),
}))

-- Glass where something has exploded.
local SHARP, PANES = 5, 70
K.buff("on_glass", { name = "On broken glass", move_bonus = -35 })
W.condition("glass_desert", K.patches({
  every = 0.5, buff = "on_glass",
  make = function() return {} end,
  on_explosion = function(c, x, y)
    c.areas = c.areas or {}
    if K.area_at(c.areas, x, y) then return end
    table.insert(c.areas, { x = x, y = y, r = 85 })
    if #c.areas > PANES then table.remove(c.areas, 1) end
  end,
  hit = function(_, s, dt) if s.moving == 1 then harm(s, SHARP * dt, "glass") end end,
  ground = K.draws("areas", function(p)
    K.fill(p, { 0.35, 0.45, 0.4, 0.4 })
    for i = 1, 22 do
      local a, d = i * 2.4 + p.x, p.r * math.sqrt(i / 22) * 0.92
      local x, y = p.x + cos(a) * d, p.y + sin(a) * d
      g.setColor(0.65 + i % 3 * 0.1, 0.85, 0.78, 0.55 + 0.35 * abs(sin(W.now() * 0.8 + i)))
      g.polygon("fill", x, y - 7, x + 8, y + 5, x - 6, y + 3 + i % 4)
    end
  end),
}))
