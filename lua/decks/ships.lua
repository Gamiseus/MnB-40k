-- The ships: how each map is cut into rooms. The large rooms, where a battle has its places, are always the same, and the map type names
-- them (qm/56_ships.toml). Everything between them is dealt out anew for each battle.
--
-- A room's kind says what stands in it, and its floor. FURNITURE: { picture, how many, where }: "wall" along the walls, "rows", "any".
local Plan = require("mud_and_blood_40000/decks/plan")
local floor, max, min = math.floor, math.max, math.min

local WALL = 22
-- Width and depth of what stands at a place of its own.
local LARGE = { torpedo = { 440, 170 }, lander = { 500, 270 }, macro_cannon = { 300, 250 }, throne = { 180, 180 }, window = { 90, 620 }, reactor = { 380, 380 } }
local OUT = 460             -- how far the outermost rooms reach past the ends of the map, for whoever comes on or leaves

local M = {}

M.KINDS = {
  hall = { name = "Hall", floor = "deck_floor" },
  corridor = { name = "Corridor", floor = "deck_way" },
  crawlway = { name = "Service duct", floor = "grate" },
  breach = { name = "The breach", floor = "deck_floor", things = { { "crate", 5, "any" }, { "barricade", 6, "any" }, { "wreckage", 3, "any" } } },
  hangar = { name = "Hangar", floor = "deck_plates", things = { { "crate", 16, "any" }, { "barricade", 12, "any" }, { "container", 5, "any" }, { "drums", 6, "any" }, { "crane_foot", 3, "any" } } },
  battery = { name = "Gun deck", floor = "deck_plates", things = { { "shells", 9, "any" }, { "barricade", 12, "any" }, { "crate", 6, "any" }, { "hoist", 3, "any" } } },
  bridge = { name = "Bridge", floor = "bridge_floor", things = { { "console", 10, "rows" }, { "cogitator", 6, "wall" }, { "barricade", 4, "any" } } },
  antechamber = { name = "Antechamber", floor = "bridge_floor", things = { { "pillar", 8, "rows" }, { "barricade", 6, "any" }, { "statue", 3, "wall" } } },
  stairs = { name = "Stairwell", floor = "deck_plates", things = { { "barricade", 5, "any" }, { "crate", 3, "any" } } },
  engines = { name = "Engine room", floor = "deck_plates", things = { { "generator", 5, "any" }, { "pipes", 5, "wall" }, { "drums", 3, "any" }, { "barricade", 3, "any" } } },
  pods = { name = "Escape pods", floor = "deck_plates", things = { { "pod", 5, "wall" }, { "crate", 2, "any" } } },
  junction = { name = "Junction", floor = "deck_plates", things = { { "barricade", 8, "any" }, { "crate", 6, "any" }, { "generator", 2, "any" }, { "drums", 3, "any" } } },
  store = { name = "Store", floor = "cabin_floor", things = { { "crate", 12, "rows" }, { "rack", 2, "wall" } } },
  fuel = { name = "Fuel store", floor = "cabin_floor", things = { { "drums", 9, "rows" }, { "pipes", 2, "wall" } } },
  workshop = { name = "Workshop", floor = "cabin_floor", things = { { "bench", 6, "rows" }, { "rack", 3, "wall" }, { "generator", 1, "any" } } },
  bunks = { name = "Crew quarters", floor = "cabin_floor", things = { { "bunk", 14, "rows" }, { "locker", 3, "wall" } } },
  mess = { name = "Mess", floor = "cabin_floor", things = { { "table", 8, "rows" }, { "locker", 1, "wall" } } },
  magazine = { name = "Magazine", floor = "cabin_floor", things = { { "shells", 10, "rows" }, { "crate", 2, "any" } } },
  armoury = { name = "Armoury", floor = "cabin_floor", things = { { "rack", 6, "wall" }, { "crate", 3, "any" } } },
  medicae = { name = "Medicae", floor = "tiles", things = { { "bed", 12, "rows" }, { "locker", 3, "wall" } } },
  chapel = { name = "Chapel", floor = "bridge_floor", things = { { "altar", 1, "end" }, { "pew", 10, "rows" }, { "statue", 2, "wall" } } },
  vox = { name = "Vox room", floor = "cabin_floor", things = { { "cogitator", 5, "wall" }, { "console", 5, "rows" } } },
  officers = { name = "Officers' quarters", floor = "bridge_floor", things = { { "bunk", 2, "wall" }, { "table", 2, "any" }, { "locker", 2, "wall" }, { "statue", 1, "wall" } } },
  plot = { name = "Chart room", floor = "bridge_floor", things = { { "table", 4, "rows" }, { "cogitator", 3, "wall" } } },
}
local LOWER = { "store", "store", "fuel", "workshop", "workshop", "bunks" }
local MIDDLE = { "bunks", "bunks", "mess", "magazine", "armoury", "medicae" }
local UPPER = { "officers", "officers", "vox", "plot", "chapel", "armoury" }
local MIXED = { "store", "workshop", "bunks", "bunks", "mess", "magazine", "armoury", "medicae", "fuel", "vox" }

-- A bag nothing is drawn from twice until it is empty.
local function bag(rng, list)
  local left = {}
  return function()
    if #left == 0 then left = { unpack(list) } end
    return table.remove(left, rng(#left))
  end
end

-- A row of rooms from x0 to x1, each with a door to the corridor beside it and some to the next one.
local function row(p, rng, deck, x0, x1, y0, y1, lane, kinds, most)
  local out, x = {}, x0
  while x < x1 do
    local wide = 300 + rng(max(1, (most or 560) - 300))
    if x1 - (x + wide) < 320 then wide = x1 - x end
    local r = p:room(deck, x, y0, min(x1, x + wide), y1, { kind = kinds() })
    out[#out + 1] = r
    local n = wide > 470 and 2 or 1
    for k = 1, n do p:door(r, lane, r.x0 + (r.x1 - r.x0) * (k - 1 + 0.25 + 0.5 * rng()) / n, 96) end
    if out[#out - 1] and rng() < 0.5 then p:door(out[#out - 1], r, y0 + (y1 - y0) * (0.25 + 0.5 * rng()), 84) end
    x = r.x1 + WALL
  end
  return out
end
-- Hatches from a service duct into what lies beside it: one at each end, and some between.
local function hatches(p, rng, duct, rooms, share)
  local near = {}
  for _, r in ipairs(rooms) do
    if max(duct.y0, r.y0) - min(duct.y1, r.y1) <= WALL and min(duct.x1, r.x1) - max(duct.x0, r.x0) > 90 then near[#near + 1] = r end
  end
  table.sort(near, function(a, b) return a.x0 < b.x0 end)
  for i, r in ipairs(near) do
    if i == 1 or i == #near or rng() < share then
      -- Not behind something large.
      for _ = 1, 12 do
        local x, free = max(duct.x0, r.x0) + (min(duct.x1, r.x1) - max(duct.x0, r.x0)) * (0.1 + 0.8 * rng()), true
        for _, t in ipairs(r.stands or {}) do free = free and (math.abs(t[2] - x) > LARGE[t[1]][1] / 2 + 60 or math.abs(t[3] - duct.y0) > LARGE[t[1]][2] / 2 + 200) end
        if free then p:door(duct, r, x, 64, { hatch = true }) break end
      end
    end
  end
end

-- Three decks, one above the other: the hangars at the bottom of the map, the guns over them and the bridge at the top. One goes up at
-- the far end of the first deck and at the near end of the second. Ladders in the middle are shorter and narrow, and a lift takes vehicles to the guns.
function M.warship(rng, long)
  local p = Plan.new()
  local HIGH, GAP, TOP = 1000, 330, 110
  local names = { "Hangar deck", "Gun deck", "Bridge deck" }
  for i = 1, 3 do
    local y = TOP + (3 - i) * (HIGH + GAP)
    p.decks[i] = { name = names[i], y0 = y, y1 = y + HIGH, x0 = -OUT, x1 = long + OUT }
  end
  local ducts, beside = {}, { {}, {}, {} }
  local function y_of(i) return p.decks[i].y0 end
  for i = 1, 3 do
    ducts[i] = {
      p:room(i, 420, y_of(i), long - 420, y_of(i) + 66, { kind = "crawlway", narrow = true }),
      p:room(i, 420, y_of(i) + HIGH - 66, long - 420, y_of(i) + HIGH, { kind = "crawlway", narrow = true }),
    }
  end
  local function full(i, x0, x1, kind, how)
    how = how or {}
    how.kind, how.large = kind, true
    local r = p:room(i, x0, y_of(i) + 66 + WALL, x1, y_of(i) + HIGH - 66 - WALL, how)
    table.insert(beside[i], r)
    return r
  end
  -- Rooms on both sides of a corridor.
  local function cabins(i, x0, x1, kinds)
    local top, foot = y_of(i) + 66 + WALL, y_of(i) + HIGH - 66 - WALL
    local mid = (top + foot) / 2
    local lane = p:room(i, x0, mid - 105, x1, mid + 105, { kind = "corridor" })
    local up, down = row(p, rng, i, x0, x1, top, mid - 105 - WALL, lane, kinds), row(p, rng, i, x0, x1, mid + 105 + WALL, foot, lane, kinds)
    for _, list in ipairs({ up, down }) do for _, r in ipairs(list) do table.insert(beside[i], r) end end
    return { lane = lane, up = up, down = down, first = { up[1], down[1] }, last = { up[#up], down[#down] } }
  end
  local function gates(a, b, n, group)
    for k = 1, n do p:door(a, b, a.y0 + (a.y1 - a.y0) * (k - 0.5) / n, 230, { gate = true, group = group }) end
  end
  -- From a hall into a stretch of cabins: along the corridor, and through the rooms at its end.
  local function into(hall, c, first, group)
    p:door(hall, c.lane, nil, 180, { gate = true, group = group })
    for _, r in ipairs(first and c.first or c.last) do p:door(hall, r, nil, 96, { group = group }) end
  end

  local kinds = { bag(rng, LOWER), bag(rng, MIDDLE), bag(rng, UPPER) }
  local east = long + OUT
  -- The hangar deck.
  local breach = full(1, -OUT, 1150, "breach")
  local hangar = full(1, 1150 + WALL, 3300, "hangar")
  local holds = cabins(1, 3300 + WALL, 4900, kinds[1])
  local well = full(1, 4900 + WALL, 5600, "stairs")
  local engines = full(1, 5600 + WALL, east, "engines")
  gates(breach, hangar, 3, "first")
  into(hangar, holds, true)
  into(well, holds, false)
  gates(well, engines, 1)
  -- The gun deck.
  local pods = full(2, -OUT, 378, "pods")
  local up = full(2, 378 + WALL, 1150, "stairs")
  local guns = full(2, 1150 + WALL, 3300, "battery")
  local crew = cabins(2, 3300 + WALL, 4900, kinds[2])
  local down = full(2, 4900 + WALL, 5600, "stairs")
  local shells = full(2, 5600 + WALL, east, "magazine")
  gates(pods, up, 1)
  gates(up, guns, 2, "third")
  into(guns, crew, true, "second")
  into(down, crew, false)
  gates(down, shells, 1)
  -- The bridge deck.
  local pods_up = full(3, -OUT, 378, "pods")
  local arrive = full(3, 378 + WALL, 1150, "stairs")
  local wards = cabins(3, 1150 + WALL, 3300, kinds[3])
  local ante = full(3, 3300 + WALL, 4300, "antechamber")
  local bridge = full(3, 4300 + WALL, east, "bridge")
  gates(pods_up, arrive, 1)
  into(arrive, wards, true)
  into(ante, wards, false)
  gates(ante, bridge, 2, "third")
  -- Up and down. The foot of a flight lies under its head.
  local y1, y2, y3 = y_of(1), y_of(2), y_of(3)
  p:stairs(well, 5260, y1 + 300, down, 5260, y2 + 300, { group = "second" })
  p:stairs(well, 5260, y1 + 700, down, 5260, y2 + 700, { group = "second" })
  p:stairs(well, 5010, y1 + 500, down, 5010, y2 + 500, { lift = true, group = "second" })
  p:stairs(up, 760, y2 + 300, arrive, 760, y3 + 300, { group = "third" })
  p:stairs(up, 760, y2 + 700, arrive, 760, y3 + 700, { group = "third" })
  local function ladder(from, to, deck, group)
    for _, a in ipairs(from) do
      for _, b in ipairs(to) do
        local x0, x1, ya, yb = max(a.x0, b.x0) + 50, min(a.x1, b.x1) - 50, a.y0 - y_of(deck), b.y0 - y_of(deck + 1)
        if x1 > x0 and max(ya, yb) + 60 < min(a.y1 - y_of(deck), b.y1 - y_of(deck + 1)) then
          local x, y = x0 + (x1 - x0) * rng(), max(ya, yb) + 60
          return p:stairs(a, x, y_of(deck) + y, b, x, y_of(deck + 1) + y, { ladder = true, group = group })
        end
      end
    end
  end
  ladder(holds.up, crew.up, 1, "second")
  ladder(crew.down, { ante }, 2, "third")
  -- What only this ship has, at its place.
  local function stand(room, what, x, y, turn) room.stands = room.stands or {} table.insert(room.stands, { what, x, y, turn or 0 }) end
  stand(breach, "torpedo", 150, breach.y0 + 190) stand(breach, "torpedo", 150, breach.y1 - 190)
  stand(hangar, "lander", 1720, hangar.y0 + 190) stand(hangar, "lander", 2860, hangar.y1 - 190, 180)
  for i = 0, 4 do stand(guns, "macro_cannon", 1400 + i * 420, guns.y0 + 105) end
  stand(bridge, "throne", 5230, (bridge.y0 + bridge.y1) / 2)
  stand(bridge, "window", long + 60, (bridge.y0 + bridge.y1) / 2)
  stand(engines, "reactor", 6250, (engines.y0 + engines.y1) / 2)
  for i = 1, 3 do for _, d in ipairs(ducts[i]) do hatches(p, rng, d, beside[i], 0.55) end end
  p.zones = { hangar, guns, bridge }
  return p
end

-- One corridor from the bow to the engines, with rooms on both sides, a junction at each place that matters, and two service ducts behind them.
function M.ships_spine(rng, long)
  local p = Plan.new()
  p.decks[1] = { name = "The spine", y0 = 30, y1 = 1410, x0 = -OUT, x1 = long + OUT }
  local top, foot = 30 + 120 + WALL, 1410 - 120 - WALL
  local ducts = {
    p:room(1, 1200, 30, long - 1200, 150, { kind = "crawlway", narrow = true }),
    p:room(1, 1200, 1290, long - 1200, 1410, { kind = "crawlway", narrow = true }),
  }
  local beside, kinds = {}, bag(rng, MIXED)
  local function full(x0, x1, kind)
    local r = p:room(1, x0, top, x1, foot, { kind = kind, large = true })
    beside[#beside + 1] = r
    return r
  end
  local halls = { full(-OUT, 1250, "breach") }
  for _, x in ipairs({ 4000, 8000, 12000 }) do halls[#halls + 1] = full(x - 520, x + 520, "junction") end
  halls[#halls + 1] = full(long - 1250, long + OUT, "engines")
  for i = 1, #halls - 1 do
    local a, b = halls[i], halls[i + 1]
    -- The way between two halls is cut in the middle by a passage from duct to duct.
    local mid = (a.x1 + b.x0) / 2
    local cross = p:room(1, mid - 110, top, mid + 110, foot, { kind = "corridor", upright = true })
    beside[#beside + 1] = cross
    for _, part in ipairs({ { a, cross, a.x1 + WALL, mid - 110 - WALL }, { cross, b, mid + 110 + WALL, b.x0 - WALL } }) do
      local lane = p:room(1, part[3], 610, part[4], 830, { kind = "corridor" })
      for _, list in ipairs({ row(p, rng, 1, part[3], part[4], top, 610 - WALL, lane, kinds), row(p, rng, 1, part[3], part[4], 830 + WALL, foot, lane, kinds) }) do
        for _, r in ipairs(list) do beside[#beside + 1] = r end
        if rng() < 0.6 then p:door(part[1], list[1], nil, 96) end
        if rng() < 0.6 then p:door(list[#list], part[2], nil, 96) end
      end
      local group = part[2] == b and ({ "first", "second", "third" })[i] or nil
      p:door(part[1], lane, nil, 190, { gate = true })
      p:door(lane, part[2], nil, 190, { gate = true, group = group })
    end
  end
  for _, d in ipairs(ducts) do hatches(p, rng, d, beside, 0.4) end
  return p
end

-- Three hangars side by side with blast doors between them, and stores and control rooms above and below each.
function M.boarding_bays(rng, long)
  local p = Plan.new()
  local top, foot = 60, 2100
  p.decks[1] = { name = "The bays", y0 = top, y1 = foot, x0 = -OUT, x1 = long + OUT }
  local kinds = bag(rng, MIXED)
  local first = p:room(1, -OUT, top, 1250, foot, { kind = "breach", large = true })
  local last = p:room(1, long - 1250, top, long + OUT, foot, { kind = "engines", large = true })
  local before = first
  local bounds = { { 1250 + WALL, 3200 }, { 3200 + WALL, 5800 }, { 5800 + WALL, long - 1250 - WALL } }
  for i, b in ipairs(bounds) do
    local bay = p:room(1, b[1], 520, b[2], 1640, { kind = "hangar", large = true })
    for _, list in ipairs({ row(p, rng, 1, b[1], b[2], top, 520 - WALL, bay, kinds, 700) }) do
      if i > 1 then p:door(before.side[1], list[1], nil, 96) else p:door(first, list[1], nil, 96) end
      bay.side = { list[#list] }
      if i == 3 then p:door(list[#list], last, nil, 96) end
    end
    local low
    if i == 2 then       -- where a lander comes in, there is room for it
      low = { p:room(1, b[1], 1640 + WALL, 4060, foot, { kind = "store" }), p:room(1, 4060 + WALL, 1640 + WALL, 4940, foot, { kind = "stairs", large = true, name = "Landing bay" }),
        p:room(1, 4940 + WALL, 1640 + WALL, b[2], foot, { kind = "workshop" }) }
      for k, r in ipairs(low) do
        p:door(r, bay, nil, k == 2 and 230 or 110, { gate = k == 2 or nil })
        if k > 1 then p:door(low[k - 1], r, nil, 96) end
      end
    else low = row(p, rng, 1, b[1], b[2], 1640 + WALL, foot, bay, kinds, 700) end
    p:door(i > 1 and before.side[2] or first, low[1], nil, 96)
    bay.side[2] = low[#low]
    if i == 3 then p:door(low[#low], last, nil, 96) end
    for _, y in ipairs({ 760, 1080, 1400 }) do p:door(before, bay, y, 240, { gate = true, group = ({ "first", "second", "third" })[i] }) end
    bay.stands = { { "lander", (b[1] + b[2]) / 2 - 380, 700, 0 }, { "lander", (b[1] + b[2]) / 2 + 420, 1450, 180 } }
    before = bay
  end
  for _, y in ipairs({ 760, 1080, 1400 }) do p:door(before, last, y, 240, { gate = true }) end
  first.stands = { { "torpedo", 200, 560, 0 }, { "torpedo", 200, 1600, 0 } }
  return p
end

-- What a room has in it. -------------------------------------------------------------------------------------------------------------
-- Width, depth, and how much cover it is. What has none can be walked over or is out of reach.
local SIZE = {
  crate = { 60, 56, 50 }, barricade = { 22, 100, 60 }, container = { 130, 260, 60 }, drums = { 74, 70, 45 }, shells = { 96, 64, 45 }, wreckage = { 170, 130, 55 },
  crane_foot = { 84, 84, 55 }, hoist = { 92, 92 }, console = { 96, 46, 45 }, cogitator = { 116, 46, 50 }, pillar = { 72, 72, 65 }, statue = { 60, 60, 55 },
  generator = { 130, 130, 55 }, pipes = { 170, 34, 40 }, pod = { 120, 100, 50 }, rack = { 106, 32, 35 }, bench = { 116, 54, 45 }, bunk = { 46, 90, 35 }, locker = { 100, 28, 40 },
  table = { 126, 74, 40 }, bed = { 50, 94, 35 }, altar = { 156, 74, 55 }, pew = { 116, 26, 35 }, torpedo = { 440, 170, 60 }, lander = { 500, 270, 55 },
  macro_cannon = { 300, 250, 60 }, throne = { 180, 180, 50 }, window = { 90, 620 }, reactor = { 380, 380, 60 },
}
local LANE = 78             -- what stays free round a door and in front of the stairs

--- Puts something into every room, where it leaves the doors and the ways between them free.
function M.furnish(p, rng)
  p.things = {}
  for _, r in ipairs(p.rooms) do
    local kind, taken = M.KINDS[r.kind], {}
    for _, d in ipairs(r.ways) do
      if d.stairs then
        local x, y = d.a == r and d.ax or d.bx, d.a == r and d.ay or d.by
        local wide = d.lift and 150 or d.ladder and 60 or 84
        taken[#taken + 1] = { x - wide, y - wide, x + wide, y + wide }
      else
        local more = d.gate and 60 or 0
        taken[#taken + 1] = { d.x0 - LANE - more, d.y0 - (d.along == "x" and 6 or LANE), d.x1 + LANE + more, d.y1 + (d.along == "x" and 6 or LANE) }
      end
    end
    local function free(x0, y0, x1, y1, room)
      if x0 < r.x0 + 6 or y0 < r.y0 + 6 or x1 > r.x1 - 6 or y1 > r.y1 - 6 then return false end
      for _, t in ipairs(taken) do if x0 - room < t[3] and x1 + room > t[1] and y0 - room < t[4] and y1 + room > t[2] then return false end end
      return true
    end
    local function put(what, x, y, turn, sure, tight)
      local size = SIZE[what]
      local w, h = size[1], size[2]
      if turn % 180 ~= 0 then w, h = h, w end
      if not sure and not free(x - w / 2, y - h / 2, x + w / 2, y + h / 2, r.large and not tight and 34 or 12) then return false end
      taken[#taken + 1] = { x - w / 2, y - h / 2, x + w / 2, y + h / 2 }
      p.things[#p.things + 1] = { what = what, x = x, y = y, w = w, h = h, turn = turn, cover = size[3] }
      return true
    end
    for _, t in ipairs(r.stands or {}) do put(t[1], t[2], t[3], t[4], true) end
    local area = (r.x1 - r.x0) * (r.y1 - r.y0)
    for _, t in ipairs(kind.things or {}) do
      local what, n, how = t[1], t[2], t[3]
      local w, h = SIZE[what][1], SIZE[what][2]
      if r.large and how ~= "wall" and area > 1.2e6 then n = floor(n * min(2, area / 1.2e6)) end
      if how == "end" then
        if not put(what, r.x1 - h / 2 - 10, (r.y0 + r.y1) / 2, 90) then put(what, (r.x0 + r.x1) / 2, r.y0 + h / 2 + 10, 0) end
      elseif how == "wall" then
        for _ = 1, n * 6 do
          if n == 0 then break end
          local side = rng(3)
          local at = rng()
          local ok
          if side == 1 then ok = put(what, r.x0 + w / 2 + (r.x1 - r.x0 - w) * at, r.y0 + h / 2 + 8, 0)
          elseif side == 2 then ok = put(what, r.x0 + w / 2 + (r.x1 - r.x0 - w) * at, r.y1 - h / 2 - 8, 180)
          else ok = put(what, r.x0 + h / 2 + 8, r.y0 + w / 2 + (r.y1 - r.y0 - w) * at, 270) end
          if ok then n = n - 1 end
        end
      elseif how == "rows" then
        local dx, dy = w + (r.large and 110 or 34), h + (r.large and 120 or 30)
        local cols, rows = max(1, floor((r.x1 - r.x0 - 60) / dx)), max(1, floor((r.y1 - r.y0 - 60) / dy))
        for i = 0, cols * rows - 1 do
          if n == 0 then break end
          local x = (r.x0 + r.x1) / 2 + (i % cols - (cols - 1) / 2) * dx
          local y = (r.y0 + r.y1) / 2 + (floor(i / cols) - (rows - 1) / 2) * dy
          if put(what, x, y, 0) then n = n - 1 end
        end
      else
        for _ = 1, n * 8 do
          if n == 0 then break end
          local turn = what == "barricade" and (rng() < 0.75 and 0 or 90) or what == "container" and 90 * rng(2) or 0
          if put(what, r.x0 + (r.x1 - r.x0) * rng(), r.y0 + (r.y1 - r.y0) * rng(), turn) then n = n - 1 end
        end
      end
    end
    -- In a long hall there is something to go for every few steps.
    if r.large and not r.name then
      for x = r.x0 + 200, r.x1 - 120, 260 do
        for y = r.y0 + 110, r.y1 - 90, 230 do put(rng() < 0.7 and "barricade" or "crate", x + 90 * (rng() - 0.5), y + 90 * (rng() - 0.5), 0) end
      end
      for x = r.x0 + 130, r.x1 - 100, 220 do
        local bare = true
        for _, t in ipairs(p.things) do bare = bare and not (t.cover and t.x > x - 170 and t.x < x + 170 and t.y > r.y0 and t.y < r.y1) end
        -- The first spot from a random height on that is free.
        local from, high = rng() * (r.y1 - r.y0), r.y1 - r.y0
        for i = 0, bare and 7 * 40 - 1 or -1 do
          local dx = ({ 0, 25, -25, 50, -50, 75, -75 })[i % 7 + 1]
          if put("barricade", x + dx, r.y0 + (from + floor(i / 7) * high / 40) % high, 0, false, true) then break end
        end
      end
    elseif r.kind == "corridor" then
      local long = r.upright and r.y1 - r.y0 or r.x1 - r.x0
      for at = 190, long - 150, 300 do
        local off = rng() < 0.5 and 58 or -58
        if r.upright then put("crate", (r.x0 + r.x1) / 2 + off, r.y0 + at, 0) else put(rng() < 0.6 and "barricade" or "crate", r.x0 + at, (r.y0 + r.y1) / 2 + off, 0) end
      end
    end
  end
end

return M
