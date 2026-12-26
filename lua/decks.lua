-- The inside of a ship: rooms with walls that hold, doors, and decks one above the other. decks/ships.lua lays them out, decks/plan.lua
-- knows the ways, decks/draw.lua draws them.
--
-- The decks lie one above the other on one tall map with solid steel between them, and stairs carry people from one to the next. So
-- nobody sees, shoots or hears through a floor, and whatever else there is in a battle works on every deck without knowing of them.
-- A wall stands for everybody: soldiers, creatures and vehicles are asked where they step next, and are sent round by the doors.
-- Orders, the enemy commander and the groups say only where to go.
--
--   W.decks.on()                   the plan of this battle's ship, or nil on any other map
--   W.decks.snap(x, y)             the nearest spot where somebody can stand
--   W.decks.beside(x, y, px, py)   px, py, but in the same room as x, y
--   W.decks.of(y)                  the number of the deck, 1 at the bottom
--   W.decks.shut(group, shut)      the doors, stairs and lifts of a group: "first", "second", "third" lead to the places of the same name
local W = MnB40k
local Ships = require("mud_and_blood_40000/decks/ships")
local Draw = require("mud_and_blood_40000/decks/draw")
local M = {}
local OWNER = W.id("decks")
local abs, floor, max, min, random = math.abs, math.floor, math.max, math.min, math.random

local CLIMB = 1.1          -- seconds on the stairs
local LIFT = 2.5           -- and on the lift
local AGAIN = 0.35         -- how long somebody goes for the same door before he looks at the others
local SMALL = 100          -- the service ducts are too low for whoever has a larger body than this scale, in hundredths

-- Of what is shelled or flown in, only this can be used inside a ship: your people have it with them.
local INSIDE = { mortar_barrage = true, rokkit_barrage = true, smoke_screen = true, stikkbomb_rain = true, looted_shell = true, spore_cloud = true, spore_mines = true }

local plan, kept           -- of the battle `kept` belongs to
local ways = setmetatable({}, { __mode = "k" })       -- by soldier, creature or vehicle: { door, till, x, y, climb }

-- The plan is made again from the battle's seed, so none of it is saved. What is shut is.
local function build(battle)
  local spec = battle.spec
  local make = Ships[spec.map]
  if type(make) ~= "function" then return nil end
  local seed = (spec.seed or 1) % 2147483646 + 1
  local function rng(n)
    seed = seed * 48271 % 2147483647
    local v = seed / 2147483647
    return n and 1 + floor(v * n) or v
  end
  local p = make(rng, W.data("maps")[spec.map].width)
  for _, d in ipairs(p.doors) do d.shut = battle.shut and battle.shut[d.group] or nil end
  Ships.furnish(p, rng)
  return p:finish()
end
function M.on()
  local battle = player and player.wh and player.wh.battle
  if not battle then return nil end
  if kept ~= battle then
    kept, ways = battle, setmetatable({}, { __mode = "k" })
    plan = build(battle) or false
    Draw.new()
  end
  return plan or nil
end

--- Whether a support card is of any use on a map: nothing comes through the hull of a ship.
function M.ship(map) return type(Ships[map]) == "function" and map ~= "furnish" end
function M.reaches(map, id)
  local calls = M.ship(map) and W.cards.card(id).calls
  return not (calls == "artillery" or calls == "airstrike") or INSIDE[id] == true
end

function M.snap(x, y) return M.on() and plan:snap(x, y) or x, M.on() and select(2, plan:snap(x, y)) or y end
function M.beside(x, y, px, py)
  if not M.on() then return px, py end
  x, y = plan:snap(x, y)
  local room = plan:at(x, y)
  if not room then return px, py end
  return plan:snap(px, py, 20, room.ways and room or room.a)
end
function M.same(ax, ay, bx, by) return not M.on() or plan:at(ax, ay) == plan:at(bx, by) end
--- The spot that many pixels of way from one place towards another, and the one that many before the other. On open ground a straight line.
function M.ahead(ax, ay, bx, by, far, back)
  local way = M.on() and plan:route(ax, ay, bx, by)
  if not way then way = { { ax, ay }, { bx, by } } end
  if back then
    local other = {}
    for i = #way, 1, -1 do other[#other + 1] = { way[i][1], way[i][2], way[i + 1] and way[i + 1][3] } end
    way = other
  end
  for i = 2, #way do
    local p, q = way[i - 1], way[i]
    local len = q[3] and 0 or ((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2) ^ 0.5
    if len >= far and len > 0 then return p[1] + (q[1] - p[1]) * far / len, p[2] + (q[2] - p[2]) * far / len end
    far = far - len
  end
  return way[#way][1], way[#way][2]
end
function M.before(ax, ay, bx, by, far) return M.ahead(ax, ay, bx, by, far, true) end
--- Whether a vehicle can drive from one place to the other.
function M.drives(ax, ay, bx, by) return not M.on() or plan:walk(ax, ay, bx, by, true) ~= nil end
--- How far it is to walk.
function M.far(ax, ay, bx, by) return M.on() and plan:walk(ax, ay, bx, by) or ((bx - ax) ^ 2 + (by - ay) ^ 2) ^ 0.5 end
--- The top and the bottom of the deck somebody at y is on, or of the map.
function M.band(y)
  if not M.on() then return 0, QM.Camera.height() end
  local d = plan.decks[M.of(y)]
  return d.y0, d.y1
end
function M.open(x, y) return not M.on() or plan:at(x, y) ~= nil end
function M.of(y)
  if not M.on() then return 1 end
  local best, least = 1, math.huge
  for i, d in ipairs(plan.decks) do
    local far = y < d.y0 and d.y0 - y or y > d.y1 and y - d.y1 or 0
    if far < least then best, least = i, far end
  end
  return best
end
function M.shut(group, shut)
  if not M.on() then return end
  kept.shut = kept.shut or {}
  kept.shut[group] = shut or nil
  for _, d in ipairs(plan.doors) do if d.group == group then d.shut = shut or nil end end
  plan:finish()
  ways = setmetatable({}, { __mode = "k" })
end

-- Where somebody steps next. ------------------------------------------------------------------------------------------------------
-- The spot to walk to on the way to tx, ty, nil when that is the spot itself, and false while he waits or can't get there.
local function toward(s, tx, ty, car)
  local now, w = W.now(), ways[s]
  if not w then
    w = { till = 0 }
    ways[s] = w
  end
  if w.climb then
    if now < w.climb then return false end
    s.x, s.y, w.climb, w.door = w.x, w.y, nil, nil
  end
  if not plan:at(s.x, s.y) then s.x, s.y = plan:snap(s.x, s.y, car and 60 or 18, nil, car) end        -- from inside a wall there is no way anywhere
  if not (car and plan:drivable(tx, ty) or not car and plan:at(tx, ty)) then tx, ty = plan:snap(tx, ty, car and 80 or 18, nil, car) end
  local held = w.door and now < w.till and w.tx and abs(w.tx - tx) + abs(w.ty - ty) < 40 and plan:at(s.x, s.y) == w.room
  local x, y, by = plan:step(s.x, s.y, tx, ty, car, w.door, held)
  if x == "climb" then
    -- Whoever arrives steps off a little to the side, so that they don't all stand on one spot.
    local head = y.a == by and { y.ax, y.ay } or { y.bx, y.by }
    w.climb, w.door = now + (y.lift and LIFT or CLIMB), nil
    w.x, w.y = plan:snap(head[1] + (random() - 0.5) * 60, head[2] + (random() - 0.5) * 60, 18, by)
    if car then w.x, w.y = head[1], head[2] end
    return false
  end
  if by then
    if not held then w.till, w.room, w.tx, w.ty = now + AGAIN, plan:at(s.x, s.y), tx, ty end
    w.door = by
  else w.door = nil end
  if x == nil then return nil, tx, ty end
  return x, y
end
M.toward = function(s, tx, ty, car) if M.on() then return toward(s, tx, ty, car) end end

-- What stands in the way of sight. ------------------------------------------------------------------------------------------------
local function sees(a, b)
  -- Somebody the game keeps outside the map, or who is on his way in.
  if a.y > 9000 or b.y > 9000 then return true end
  return plan:sees(a.x, a.y, b.x, b.y)
end

W.on("ready", function()
  local Hazards = require("includes/infantryHazards")
  local steer = Hazards.steer
  function Hazards.steer(p, s)
    if not M.on() or p ~= player or s.pinned ~= 0 or s.temporaryStop > 0 then return steer(p, s) end
    local tx, ty = s.targetx, s.targety
    if not tx or not ty then return end
    local w = ways[s]
    if not (w and w.climb) and (tx - s.x) ^ 2 + (ty - s.y) ^ 2 < 100 then return end
    local x, y, z = toward(s, tx, ty)
    if x == false then return false end
    if x then return x, y end
    -- The spot he was sent to is in a wall: the nearest one beside it is as good.
    if y ~= tx or z ~= ty then s.targetx, s.targety = y or tx, z or ty end
  end

  local line, unit, any = los, los2, los3
  function _G.los(ax, bx, ay, by, ...)
    if M.on() and not plan:sees(ax, ay, bx, by) then return false end
    return line(ax, bx, ay, by, ...)
  end
  function _G.los2(a, b, ...) if M.on() and not sees(a, b) then return false end return unit(a, b, ...) end
  function _G.los3(a, b, ...) if M.on() and not sees(a, b) then return false end return any(a, b, ...) end
  -- A wall keeps a blast off whoever stands behind it.
  local blast = exploDamageCheck
  function _G.exploDamageCheck(s, e)
    if M.on() and plan:at(e.x, e.y) and not plan:sees(e.x, e.y, s.x, s.y) then return end
    return blast(s, e)
  end

  if Creatures and Creatures.Brain and Creatures.Field then
    local walk = Creatures.Brain.walk
    function Creatures.Brain.walk(s, c, dt)
      if not M.on() then return walk(s, c, dt) end
      local b, goal = Creatures.Field.body(s), c.goal
      local wx, wy = b.wx, b.wy
      if wx and goal then
        local x, y, z = toward(s, goal.targetx, goal.targety)
        if x == false then b.wx, b.wy = s.x, s.y
        elseif x then b.wx, b.wy = x, y
        else b.wx, b.wy = y or wx, z or wy end
        b.corners = 0                 -- it counts how often it had to turn, and gives up
      end
      return walk(s, c, dt)
    end
  end

  -- Whoever comes on, by whatever way, stands in a room.
  for _, way in ipairs({ W.army, W.vehicles }) do
    local spawn = way.spawn
    way.spawn = function(id, side, x, y, opts)
      if M.on() then x, y = plan:snap(x, y, way == W.vehicles and 90 or 20, nil, way == W.vehicles) end
      return spawn(id, side, x, y, opts)
    end
  end
end, OWNER)

-- Nothing gets into a wall, whoever pushes it.
local stood = setmetatable({}, { __mode = "k" })
local function hold(s, car)
  local at = car and plan.drivable or plan.at
  if s.x > 9900 and s.y > 9900 then return end
  local k = stood[s]
  if at(plan, s.x, s.y) then
    if k then k[1], k[2] = s.x, s.y else stood[s] = { s.x, s.y } end
    return
  end
  if not k or abs(k[1] - s.x) + abs(k[2] - s.y) > 400 or not at(plan, k[1], k[2]) then
    s.x, s.y = plan:snap(s.x, s.y, car and 60 or 18, nil, car)
    stood[s] = { s.x, s.y }
  elseif at(plan, s.x, k[2]) then s.y = k[2] k[1] = s.x
  elseif at(plan, k[1], s.y) then s.x = k[1] k[2] = s.y
  else s.x, s.y = k[1], k[2] end
end
W.every(0, function()
  if not M.on() then return end
  for _, s in ipairs(player.deployedTroops) do if s.dead == 0 and not (s.wh and s.wh.ride) then hold(s) end end
  for _, v in ipairs(player.deployedVehicles) do if not (v.wh and v.wh.riders and W.vehicles.unit(v) and W.vehicles.unit(v).mount) then hold(v, true) else hold(v) end end
end, OWNER)

-- The view. -------------------------------------------------------------------------------------------------------------------------
--- The deck that is on the screen.
function M.shown()
  local _, y0, _, y1 = QM.Camera.view()
  return M.of((y0 + y1) / 2)
end
--- Looks at the same part of another deck.
function M.view(i)
  local d, from = plan.decks[i], plan.decks[M.shown()]
  if not d then return end
  local x0, y0, x1, y1 = QM.Camera.view()
  QM.Camera.look((x0 + x1) / 2, d.y0 + max(0, min(d.y1 - d.y0, (y0 + y1) / 2 - from.y0)))
end

W.on("ready", function()
  local function here() return M.on() ~= nil and #plan.decks > 1 and not W.state.result end
  QM.Hud.row(OWNER .. ":decks", { x = 1070, y = 142, width = 204, align = "left", size = { 62, 28 }, gap = 7 })
  for i = 1, 3 do
    QM.Hud.button(OWNER .. ":deck_" .. i, {
      row = OWNER .. ":decks", order = i, label = "Deck " .. i, name = "Look at another deck",
      text = "Shows the same part of the ship on this deck. Your people find the stairs by themselves when you send them there.",
      shown_if = here, selected_if = function() return M.shown() == i end,
      on_click = function() M.view(i) end,
    })
  end
  for name, a in pairs({ deck_up = { "One deck up", "r", 1 }, deck_down = { "One deck down", "v", -1 } }) do
    QM.Input.registerAction({
      id = "mud_and_blood_40000_" .. name, name = a[1], category = "View", tab = "Mud and Blood 40000", default = a[2],
      description = "On a ship with more than one deck, looks at the next one.",
      when = function() return here() and player.gameState == 0 and pause ~= 1 end,
      on_trigger = function() M.view(max(1, min(#plan.decks, M.shown() + a[3]))) end,
    })
  end
  QM.Draw.take("decals", function(list, _, _, pass)
    if M.on() then Draw.ground(plan) end
    pass(list)
  end, OWNER)
  QM.Draw.at("sky", function() if M.on() then Draw.dark(plan) end end, OWNER)
end, OWNER)
W.every(0.3, function() if M.on() then Draw.look(plan) end end, OWNER)

-- Before anybody is put on the field: what stands in the rooms is cover.
W.on("battle_start", function(fresh)
  kept, stood = nil, setmetatable({}, { __mode = "k" })
  if not M.on() then return end
  Draw.new()
  if not fresh then return end
  for _, t in ipairs(plan.things) do
    if t.cover then
      local w, h = t.w + 34, t.h + 34
      table.insert(player.groundType, { name = "concrete", x = t.x - w / 2, y = t.y - h / 2, width = w, length = h, radius = 0, cover = t.cover, incline = 0, slowy = "", midpoint = 0, cheeseID = 0 })
    end
  end
end, OWNER)

return M
