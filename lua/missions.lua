-- What each side has to do in a battle and how that stands: the verbs, their markers and lines, and what the machine makes of them.
-- The types of battle are in types/*.lua, one table each. What such a table can hold stands at W.battle_type, what a verb needs above each.
--
-- W.state.mission is all a battle remembers of it: type, side (whose task it is), tasks, zones, items, things, own (the type's).
local W = MnB40k
local A, G, B = W.army, W.groups, W.battle
local M = {}
local OWNER = W.id("missions")
local ceil, cos, floor, max, min, sin, sqrt = math.ceil, math.cos, math.floor, math.max, math.min, math.sin, math.sqrt

local STEP = 0.5          -- seconds between two looks at how things stand
local STRONGER = 4        -- a side that has so many times the others' people in a zone holds it all the same
local TAKE = 12           -- seconds to take a zone
local GRAB = 45           -- how near somebody has to come to pick something up
local AT_WORK = 70        -- how near to a spot he works at it, or breaks a thing
local WATCHED = 160       -- and how near an enemy keeps him from it
local HITS = 5            -- what one of them breaks in a second. Six at most find room
local BLAST = 60          -- and an explosion near by
local SEEN, SEEN_AT_NIGHT = 480, 260      -- how far off one who sneaks can be noticed
local NOTICE = 2.5        -- seconds in plain sight until the alarm
local HEARD = 800         -- how far a shot is heard
local VEHICLE = 3         -- for how many people a vehicle counts in a zone
local WAVE = 0.25         -- one more wave, as a share of the battle's points
local EDGE = 130          -- how near the edge of the map somebody is off it

local SIDE = { allied = W.colours.allied, axis = W.colours.axis, none = { 0.86, 0.86, 0.8 } }

W.MISSION_KEYS = { ";", "'", "/" }          -- for the buttons of a type and of a story battle, in their order
local types = {}
--- By id, the types of battle that can be fought.
W.battle_types = types
local V = {}              -- the verbs

local function mission() return W.state.mission end
local function running() return mission() ~= nil and W.state.battle ~= nil and not W.state.result end
local function clock(seconds)
  seconds = max(0, ceil(seconds))
  return ("%d:%02d"):format(floor(seconds / 60), seconds % 60)
end
local function has(list, id) for _, v in ipairs(list or {}) do if v == id then return true end end end

-- Places. ---------------------------------------------------------------------------------------------------------------
-- A side counts the three objectives from its own edge: "first", "second", "third". The second is the middle for both.
local COUNTED = { allied = { first = "objective_a", third = "objective_c" }, axis = { first = "objective_c", third = "objective_a" } }
--- The map's name for a place as a side calls it.
function M.name(side, place) return place == "second" and "objective_b" or COUNTED[side][place] or place end
--- A strip above or below the middle, from one share of the way to another as this side counts it, for whoever comes on there.
function M.flank(side, which, from, to)
  if side == "axis" then from, to = 1 - to, 1 - from end
  return { "flank_" .. which, from, to }
end
local function middle(p)
  if p.box then return (p.box[1] + p.box[3]) / 2, (p.box[2] + p.box[4]) / 2 end
  return p.x, p.y
end
local function inside(p, x, y)
  if p.box then return x >= p.box[1] and x <= p.box[3] and y >= p.box[2] and y <= p.box[4] end
  return (x - p.x) ^ 2 + (y - p.y) ^ 2 <= p.r * p.r
end
--- A place for a side, as { x, y, r } or { x, y, r, box }: an area of the map, "first" to "third", "edge" (its own edge, where its
--- people leave the map) or "far" (the other side's). A table is given back as a place.
function M.place(side, name)
  local p
  if type(name) == "table" then p = name
  elseif name == "edge" or name == "far" then
    local left = (side == "allied") == (name == "edge")
    p = { box = left and { -500, 0, EDGE, QM.Camera.height() } or { player.endLine - 60, 0, player.endLine + 900, QM.Camera.height() }, edge = true }
  else
    name = M.name(side, name)
    for _, a in ipairs(QM.Maps.areas("place")) do if a.name == name then p = a end end
  end
  assert(p, "this map has no place " .. tostring(name))
  local out = { x = p.x, y = p.y, r = p.r or 150, box = p.box and { unpack(p.box) } or nil, edge = p.edge }
  out.x, out.y = middle(out)
  return out
end
--- How far along the map something is: 0 at the end of this side's start, 1 where the other side's begins.
function M.along(side, share)
  local from, to = B.box("attacker_start")[3], B.box("defender_start")[1]
  if side == "axis" then share = 1 - share end
  return from + (to - from) * share
end
--- The other way round: at what share of the way an x is, as this side counts it.
function M.share_of(side, x)
  local from, to = M.along(side, 0), M.along(side, 1)
  return (x - from) / (to - from)
end
--- The spot nearest to a place where nothing stands, with room for something as wide as r all round.
function M.free(x, y, r)
  r = r or 40
  local taken = {}
  for _, o in ipairs(QM.Map.occupied()) do if o[2] ~= "road" then taken[#taken + 1] = o[1] end end
  for ring = 0, 9 do
    for i = 0, ring == 0 and 0 or 11 do
      local px, py = x + cos(i * 0.524) * ring * 45, max(90, min(QM.Camera.height() - 90, y + sin(i * 0.524) * ring * 45))
      local free = not QM.Obstacles.at(px, py)[1]
      for _, b in ipairs(free and taken or {}) do
        if px > b[1] - r and px < b[3] + r and py > b[2] - r and py < b[4] + r then free = false break end
      end
      if free then return px, py end
    end
  end
  return x, y
end
--- Whether a map has a river with three ways over it. Those are areas of the map, boxes from bank to bank.
function M.has_river(map)
  local def, n = QM.Maps.find(W.id(map)), 0
  for _, a in ipairs(def and def.areas or {}) do if a.kind == "place" and tostring(a.name):find("^crossing_") then n = n + 1 end end
  return n >= 3
end
--- The bank on a side's own half beside a way over, for whoever starts or comes on there. way: "north", "middle" or "south".
function M.bank(side, way)
  if side == "allied" then return { "crossing_" .. way, -1.6, -0.3 } end
  return { "crossing_" .. way, 1.3, 2.6 }
end

-- What a type can ask and do. Each function of a type gets M with side, foe, size, tune and own in it. --------------------------
local handle
-- What a battle is: its type, with what a written story adds to it.
local function def_of(spec) return W.story_battles.def(spec, types[spec.type]) end
local function open_handle()
  local st = mission()
  handle = setmetatable({ side = st.side, foe = W.other(st.side), size = W.state.battle.spec.size, tune = def_of(W.state.battle.spec).tune or {}, own = st.own }, { __index = M })
end
--- What a type's functions get, for a mode that has more to do than they say. nil when no battle of ours runs.
function M.now() return running() and handle or nil end
local function call(name, ...)
  local def = def_of(W.state.battle.spec)
  if not def[name] then return end
  local ok, a, b = pcall(def[name], handle, ...)
  if ok then return a, b end
  W.log("%s of the battle %s failed%s: %s", name, mission().type, W.fails(def, name) and " and is left out for this battle" or "", a)
end

--- Whether the machine plays a side.
function M.machine(side) return side == "axis" or W.state.sides[side].machine == true end
--- What earlier battles and events change in this one, by the ids of lua/campaign/effects.lua: the sum for a side, 0 without any.
function M.mod(id, side)
  local n, data = 0, W.state.battle.spec.data
  for _, e in ipairs(data and data.mods or {}) do if e.id == id and (e.side or "allied") == side and type(e.n) == "number" then n = n + e.n end end
  return n
end
--- Minutes of a battle of 600 points as seconds of this one: a small one is over sooner.
function M.minutes(n) return floor(n * 60 * min(1.4, 0.3 + 0.7 * W.state.battle.spec.size / 600)) end
--- How many of a side can still do something, on the field and in vehicles.
function M.fit(side) return A.count(side) + W.vehicles.count(side) end
-- The vehicles of a side that stand somewhere. Whoever is `uncounted` takes and holds no ground, here and in a zone.
local function cars(side, p)
  local out = {}
  for _, v in ipairs(player.deployedVehicles) do if v.faction == side and v.dead ~= 1 and W.vehicles.unit(v) and not v.wh.disabled and not v.wh.uncounted and inside(p, v.x, v.y) then out[#out + 1] = v end end
  return out
end
--- What an army drives when something has to be brought along: its first transport, or its cheapest monster.
function M.carrier(army)
  local best
  for _, v in pairs(W.data("vehicles")) do
    if v.army == army and not v.reinforcement and (v.seats or v.monster) then
      if not best or v.seats and (not best.seats or v.nr < best.nr) or not v.seats and not best.seats and v.cost < best.cost then best = v end
    end
  end
  return best.id
end
--- Puts one down that nobody mustered, as a group of its own. A monster is a soldier to the game. The vehicle, or the soldier.
function M.park(side, id, x, y)
  local v = W.vehicles.spawn(id, side, x, y, { origin = W.side(side).origin })
  local car = W.vehicles.is(id)
  table.insert(W.state.battle.people, { id = v.id, side = side, unit = id, name = v.name, vehicle = car or nil })
  G.make(side, car and "vehicle" or W.armies[W.units[id].army].control == "synapse" and "brood" or "solo", v)
  return v
end
--- Everybody a side has brought, those who still wait among them.
function M.brought(side)
  local n = 0
  for _, p in ipairs(W.state.battle.people) do if p.side == side then n = n + 1 end end
  return n + M.waiting(side)
end
--- How many of a side wait outside, or of those who wait for a word.
function M.waiting(side, word)
  local n = 0
  for _, w in ipairs(W.state.battle.queue[side]) do if not word or w.call == word then n = n + W.muster.bodies({ w.entry }) end end
  return n
end
--- Those who wait for this word come on, somewhere else than they were told if `from` says so. How many.
function M.call(side, word, from)
  local n = 0
  for _, w in ipairs(W.state.battle.queue[side]) do
    if w.call == word then
      w.at, w.call, w.from, n = W.now(), nil, from or w.from, n + W.muster.bodies({ w.entry })
    end
  end
  return n
end
--- More troops of a side for so many points, beyond what it brought: now, or at a second of the battle.
function M.troops(side, points, from, at)
  local own = W.state.sides[side]
  local names = {}
  for name in pairs(W.armies[own.army].muster.templates) do names[#names + 1] = name end
  table.sort(names)
  local list = W.muster.build(own.army, own.origin, points, own.template or names[W.rng("missions")(#names)], W.rng("missions"), { vehicles = 0 })
  for _, e in ipairs(list) do e.at = at end
  B.reinforce(side, list, from)
end
--- Puts people down at a spot as one group: units = { { "cadian", 6 }, ... }. Their ids, and the group. origin: when it isn't their side's.
function M.put(side, units, x, y, origin)
  local men, ids, k = {}, {}, 0
  for _, u in ipairs(units) do
    for _ = 1, u[2] do
      local s = A.spawn(u[1], side, x + cos(k * 2.4) * sqrt(k) * 28, y + sin(k * 2.4) * sqrt(k) * 28, { origin = origin })
      k = k + 1
      if s then
        men[#men + 1], ids[#ids + 1] = s, s.id
        table.insert(W.state.battle.people, { id = s.id, side = side, unit = u[1], name = s.name })
      end
    end
  end
  local control = W.armies[W.units[units[1][1]].army].control
  return ids, G.make(side, control == "synapse" and "brood" or control, men[1], men)
end
--- A group goes over to the other side.
function M.turn(g, side)
  g.side, g.order = side, nil
  for _, id in ipairs(g.members) do
    local s = A.by_id(id)
    if s then
      s.faction, s.targetPointer, s.aim, s.playerControlled, s.npc = side, 0, 0, 0, 1
      if not s.creature then s.tag = side == "allied" and "grunt" or "axis" end
      s.flagged = max(s.flagged, 10)
      QM.AI.clear(s)
    end
  end
end
--- Everybody fit in a place, of one side.
function M.within(side, p)
  local out = {}
  for _, s in ipairs(A.all(side)) do if inside(p, s.x, s.y) then out[#out + 1] = s end end
  return out
end
-- Groups that walk while the commander is still unaware. to(g, x, y) gives the next spot, and how many seconds at most it is worth.
local function walk(side, to)
  if not M.machine(side) then return end
  for _, g in ipairs(G.all(side)) do
    local x, y = G.centre(g)
    local b = g.beat
    if x and (not b or W.now() > b.till or (b.x - x) ^ 2 + (b.y - y) ^ 2 < 110 ^ 2) then
      local tx, ty, seconds = to(g, x, y)
      g.beat = { x = tx, y = ty, till = W.now() + seconds }
      G.order(g, { x = tx, y = ty })
    end
  end
end
--- The machine's groups walk their rounds, for as long as they know of nobody: each near the place it had, and after any footprints
--- it comes upon. Call it in every tick.
function M.patrol(side)
  local rng = W.rng("missions")
  walk(side, function(g, x, y)
    g.round = g.round or { x, y }
    local print = QM.AI.tracks_at(x, y, 320, W.other(side))[1]
    if print then return print.x, print.y, 8 end
    return max(300, min(player.endLine - 300, g.round[1] + rng(1200) - 600)), 100 + rng(QM.Camera.height() - 200), 25
  end)
end
--- They march to the far edge without a thought of anybody, side by side along the road.
function M.march(side)
  local road, k = M.place(side, "road").y, 0
  walk(side, function()
    k = k + 1
    return side == "allied" and player.endLine or 60, road + ((k % 3) - 1) * 120, 1e6
  end)
end
--- For goals: go for whoever of these is nearest to an x, n of them.
function M.hunt(goal, id, who, x, weight, n)
  -- Those it has seen, or somebody when it has seen none: the director then looks where he was at first.
  local list = who[1] and M.known(W.other(who[1].faction or mission().side), who) or {}
  if not list[1] then list = { unpack(who) } end
  table.sort(list, function(a, b) return math.abs(a.x - x) < math.abs(b.x - x) end)
  for i = 1, min(n or 1, #list) do
    goal({ id = id .. i, x = list[i].x, y = list[i].y, r = 250, act = "kill", target = list[i].id, weight = weight, moves = true })
  end
end
--- Those of a list whom a side has seen, each { id, x, y } where he was then.
function M.known(side, list)
  local known, out = W.director.view(side).known, {}
  for _, s in ipairs(list) do
    local k = known[s.id] or s.ride and known[s.ride.id]
    if k then out[#out + 1] = { id = s.id, x = k.x, y = k.y } end
  end
  return out
end
--- For goals: gets each of the machine's groups over dangerous ground by one of the ways, { x0, x1, ys = { y, ... } }.
function M.over_by(side, goal, over)
  local d = side == "allied" and 1 or -1
  local from, to = d == 1 and over.x0 or over.x1, d == 1 and over.x1 or over.x0
  for _, g in ipairs(G.all(side)) do
    local x, y = G.centre(g)
    local s = x and G.men(g)[1]
    if s and s.weapon and (x - to) * d < 60 then
      local way = over.ys[g.id % #over.ys + 1]
      local before = (x - from) * d < 0 and ((x - from) * d < -260 or math.abs(y - way) > 80)
      goal({ id = "over" .. g.id .. (before and "a" or "b"), x = before and from - d * 130 or to + d * 230, y = way, r = 60, exact = true, act = "go", weight = 3, who = { s.id } })
    end
  end
end
--- The three ways over the river of this map as { x0, x1, ys }, or nil when it has none.
function M.river()
  if not M.has_river(W.state.battle.spec.map) then return nil end
  local out = { ys = {} }
  for i, way in ipairs({ "north", "middle", "south" }) do
    local b = B.box("crossing_" .. way)
    out.x0, out.x1, out.ys[i] = b[1], b[3], (b[2] + b[4]) / 2
  end
  return out
end
--- What somebody is called in a sentence: his own name, or "the Lictor" for one that has none. first: it begins the sentence.
function M.called(s, first)
  local unit = s.wh and W.units[s.wh.unit]
  return (unit and unit.name == s.name and (first and "The " or "the ") or "") .. s.name
end
--- A line in the middle of the screen.
function M.say(text) anounceStuff(text) end
--- Something the debrief and a campaign may want to know: result.data[key].
function M.count(key, value)
  local b = W.state.battle
  b.data = b.data or {}
  b.data[key] = value
end
--- Ends the battle for a side. text: the sentence for the debrief when the player has won, and the one when he has lost.
function M.over(winner, text)
  if running() then B.finish(winner == "allied" and "win" or "loss", text[winner == "allied" and 1 or 2]) end
end

-- Zones, things and items: what the verbs are about. Two tasks can share one. ----------------------------------------------------
local function find(list, id) for _, e in ipairs(list) do if e.id == id then return e end end end
function M.zone(id) return find(mission().zones, id) end
function M.thing(id) return find(mission().things, id) end
function M.item(id) return find(mission().items, id) end
function M.task(id) return find(mission().tasks, id) end

local function zone_id(z) return W.id("zone_" .. z.id) end
-- CUSTOM: who takes a zone and how fast. QM.Zones keeps the owner, saves him and tells everybody of a change.
-- QM checked: its own count has the wounded on the ground in it, one straggler stops a hundred, and a zone can't depend on another.
-- A helper could be: `count = fn(soldier)`, `stronger = 4` and `locked` on a zone.
local function show_zone(z)
  QM.Zones.define(zone_id(z), { area = z.box and { box = z.box } or { x = z.x, y = z.y, radius = z.r }, name = z.name, owner = z.owner, need = 1e6, show = false })
end
--- Ground that can be taken: { id, name, at = a place's name or table, owner, take = seconds, locked, links = { ids } }.
--- links: whoever doesn't own it can take it only from one of these, or from his own edge if "allied" or "axis" is among them.
function M.add_zone(z)
  local p = M.place(handle.side, z.at)
  z.x, z.y, z.r, z.box, z.at, z.got, z.n = p.x, p.y, p.r, p.box, nil, 0, { allied = 0, axis = 0 }
  z.take = z.take or TAKE
  table.insert(mission().zones, z)
  show_zone(z)
  return z
end
--- Whether a side could take a zone now.
function M.can_take(z, side)
  if z.locked or z.owner == side then return false end
  if not z.links then return true end
  for _, id in ipairs(z.links) do if id == side or M.zone(id) and M.zone(id).owner == side then return true end end
  return false
end
--- Whether it is a side's and no enemy of weight stands in it.
function M.safe(z, side)
  local foes = z.n[W.other(side)]
  return z.owner == side and (foes == 0 or z.n[side] >= STRONGER * foes)
end
-- A name in the middle of a sentence. Many are plural, so no verb may follow one.
local SMALL = { The = "the", Your = "your", Their = "their", A = "a", An = "an", Some = "some" }
local function in_text(name) return (name:gsub("^%a+", SMALL)) end
function M.give_zone(z, side)
  local from = z.owner
  z.owner, z.by, z.got = side, nil, 0
  QM.Zones.set(zone_id(z), side)
  if side and z.name then M.say((side == "allied" and "You have " or "The enemy has ") .. in_text(z.name)) end
  call("zone", z, side, from)
end
local function look_at_zone(z, dt)
  for _, side in ipairs({ "allied", "axis" }) do
    local n = 0
    for _, s in ipairs(A.all(side)) do if inside(z, s.x, s.y) and not s.wh.uncounted then n = n + 1 end end
    z.n[side] = n + VEHICLE * #cars(side, z)
  end
  local ours, theirs = z.n.allied, z.n.axis
  local strong = ours > 0 and ours >= STRONGER * theirs and "allied" or theirs > 0 and theirs >= STRONGER * ours and "axis" or nil
  z.contested = ours > 0 and theirs > 0 and not strong
  if strong and M.can_take(z, strong) then
    if z.by ~= strong then z.by, z.got = strong, 0 end
    z.got = z.got + dt
    if z.got >= z.take then M.give_zone(z, strong) end
  elseif z.got > 0 and not z.contested then
    z.got = max(0, z.got - dt)
    if z.got == 0 then z.by = nil end
  end
end

-- Our own pictures in map/, twice their size on the field. As the image of something on the map they go by "wh_map_<name>" and the size 5.
local PICTURES = {
  "gate", "gate_broken", "lander", "landing_pad", "work_lamp", "work_lamp_broken", "blasting_charge", "gun_pit", "field_gun", "field_gun_wreck", "camp_tents",
  "command_post", "pen", "order_case", "loot_crate", "machine_part", "road_wire", "road_mine", "food_stores", "food_stores_burnt",
  "fuel_tank", "fuel_tank_burst", "vox_mast", "rubble", "generator", "turret_foot", "turret_guns", "spoor", "bunker",
  "nest", "nest_burnt", "spore_tower", "spore_tower_dead", "womb", "womb_empty",
  "town_wall", "town_gate", "town_gate_open", "shelter", "shelter_open", "shrine_wagon", "grox", "train_engine", "train_wagon", "shipping_box",
  "scrap_heap", "scrap_fallen", "tank_in_build", "brazier", "icebreaker", "big_hat", "officer_hat", "regiment_banner", "fuel_can", "creature_head",
  "superweapon", "spawning_pool", "pylon", "pylon_down", "scree", "boulder", "grain_stand", "control_desk", "harvester", "rails", "acid_pool", "black_pool", "ash_ground", "ship_side", "hatch",
  "crane_cabin", "crane_boom", "crane_magnet",
}
--- Draws one of them. k: how large, 1 unless said.
function M.picture(name, x, y, a, k, alpha)
  local image = _G["wh_map_" .. name]
  if not image then return end
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(image, x, y, a or 0, 0.5 * (k or 1), 0.5 * (k or 1), image:getWidth() / 2, image:getHeight() / 2)
end
-- Puts something down that belongs to the battle. A shell can break it, and nothing else depends on it.
function M.dress(image, x, y, o)
  o = o or {}
  return QM.Map.place(o.flat and "decal" or "prop", x, y, { image = "wh_map_" .. image, destroyed = o.destroyed and "wh_map_" .. o.destroyed, size = 5, rotation = o.turn or 0 })
end
--- Takes the loose things off the map that stand in a box: what is built there mustn't stand on them.
function M.clear(x0, y0, x1, y1)
  for _, o in ipairs(QM.Map.occupied()) do
    local b = o[1]
    if o[2] == "object" and b[3] - b[1] < 300 and b[4] - b[2] < 300 and b[1] < x1 and b[3] > x0 and b[2] < y1 and b[4] > y0 then QM.Map.remove(o[3]) end
  end
  -- Grain is a picture over everything else and no object.
  for i = #player.forest, 1, -1 do
    local e = player.forest[i]
    if e.qmArt == "hogBale1" and e.x > x0 - 50 and e.x < x1 + 50 and e.y > y0 - 50 and e.y < y1 + 50 then table.remove(player.forest, i) end
  end
end
--- A wall from the top of the map to the bottom, open at gaps = { { y, half of how wide }, ... } from the top down.
function M.wall(x, gaps)
  local high, from = QM.Camera.height(), 10
  local function piece(y0, y1)
    local n = max(1, floor((y1 - y0) / 95 + 0.5))
    for i = 1, y1 - y0 > 40 and n or 0 do
      local y = y0 + (y1 - y0) * (i - 0.5) / n
      M.clear(x - 22, y - 45, x + 22, y + 45)
      QM.Map.place("prop", x, y, { image = "brestWall", rotation = 0, size = 8, cover = { shape = "box", value = 60, width = 130, length = 100 } })
    end
  end
  for _, g in ipairs(gaps) do
    piece(from, g[1] - g[2])
    from = g[1] + g[2]
  end
  piece(from, high - 10)
end

local function stand(t)
  QM.Map.place("prop", t.x, t.y, { image = t.image, destroyed = t.destroyed, cover = t.cover, size = t.size, rotation = 0, id = W.id("thing_" .. t.id) })
end
--- Something that can be broken: { id, name, side = whose it is, x, y, health, image, destroyed, size, wreck, cover, lamp, up }. Without an
--- image there is only its marker, and a lamp is a light that shows whoever comes near it. wreck: the size of what is left of it.
--- up: how far above its middle the marker stands.
function M.add_thing(t)
  t.most, t.r = t.health, t.r or AT_WORK
  if t.lamp then mission().lamps = true end
  if t.image then stand(t) end
  table.insert(mission().things, t)
  return t
end
function M.break_thing(t)
  t.gone, t.health = true, 0
  if t.image then
    for _, o in ipairs(QM.Map.objects({ placed = W.id("thing_" .. t.id) })) do QM.Map.remove(o.entry) end
    if t.destroyed then QM.Map.place("decal", t.x, t.y, { image = t.destroyed, size = t.wreck or t.size, rotation = 0 }) end
    QM.Fire.start(t.x, t.y, { size = 3, time = 25 })
  end
  call("broken", t)
end
local function look_at_thing(t, dt)
  if t.gone then return end
  local breaking, guarding, foe = 0, false, W.other(t.side)
  A.near(t.x, t.y, WATCHED, function(s, d)
    if s.faction == foe then if d <= t.r then breaking = breaking + 1 end else guarding = true end
  end)
  if not guarding then t.health = t.health - min(6, breaking) * HITS * dt end
  t.breaking = breaking > 0 and not guarding or nil
  if t.lamp then A.near(t.x, t.y, t.lamp, function(s) s.flagged = max(s.flagged, 1.5) end, "axis") end
  -- The game breaks what stands on a map with one shell, or when a tank touches it. Here that is a third of the work.
  if t.image and t.health > 0 and not QM.Map.objects({ placed = W.id("thing_" .. t.id) })[1] then
    t.health = t.health - t.most / 3
    if t.health > 0 then stand(t) end
  end
  if t.health <= 0 then M.break_thing(t) end
end

--- Something to carry: { id, name, x, y, picture }. by: who has it, home: the side that has brought it away.
function M.add_item(t)
  -- Nobody could pick it up in a building.
  if QM.Obstacles.at(t.x, t.y)[1] or QM.Map.in_building(t.x, t.y) then t.x, t.y = M.free(t.x, t.y) end
  table.insert(mission().items, t)
  return t
end
local function look_at_item(t)
  if t.home then return end
  local s = t.by and A.by_id(t.by)
  if s and A.fit(s) then t.x, t.y = s.x, s.y return end
  if t.by then
    t.by = nil
    if t.side == "allied" then M.say("Somebody has dropped " .. in_text(t.name)) end
    t.side = nil
  end
  local best, near
  A.near(t.x, t.y, GRAB, function(e, d)
    for _, task in ipairs(mission().tasks) do
      if task.verb == "carry" and task.state == "open" and task.side == e.faction and has(task.items, t.id) and (not near or d < near) then best, near = e, d end
    end
  end)
  if best then
    t.by, t.side = best.id, best.faction
    M.say((best.faction == "allied" and best.name or "The enemy") .. " has " .. in_text(t.name))
    call("picked", t, best)
  end
end

-- Tasks. ----------------------------------------------------------------------------------------------------------------
-- b.objectives, which goes into the result: every task, whose it is and whether it is done.
local function report()
  local out = {}
  for i, t in ipairs(mission().tasks) do out[i] = { id = t.id, side = t.side, done = t.state == "done" } end
  W.state.battle.objectives = out
end
--- Closes a task: "done" or "failed". It may end the battle.
function M.close(t, how)
  if t.state ~= "open" then return end
  t.state = how
  report()
  if V[t.verb].stop then V[t.verb].stop(t) end
  call(how, t)
  if how == "done" and t.wins then M.over(t.side, t.wins)
  elseif how == "failed" and t.loses then M.over(W.other(t.side), t.loses) end
end
--- Something a side has to do. verb: which of those below, with what it needs. For all of them:
---   id, side (whose task the battle is, unless said)
---   text = { what the player reads when his side has to do it, and when the enemy has }     false in place of one: he isn't told
---   wins, loses = { when the player has won by it, when he has lost by it }     the battle ends as it is done, or as it fails
---   wait = seconds until it begins, soon = what he is told until then, with %s for the time that is left
function M.add(verb, t)
  t.verb, t.state, t.got, t.side = verb, "open", 0, t.side or handle.side
  t.opens, t.wait = t.wait and W.now() + t.wait or nil, nil
  table.insert(mission().tasks, t)
  if V[verb].start then V[verb].start(t) end
  report()
  return t
end
local function begun(t) return t.state == "open" and (not t.opens or W.now() >= t.opens) end
local function told_of(t) return begun(t) or t.state == "open" and t.soon ~= nil end
-- What a task's verb says to something. One that fails is left out, and the others go on.
local function ask(t, what, ...)
  local fn = V[t.verb][what]
  if not fn or t.state == "broken" then return end
  local ok, a, b, c = pcall(fn, t, ...)
  if ok then return a, b, c end
  t.fails = (t.fails or 0) + 1
  if t.fails == 3 then t.state = "broken" end
  W.log("The task %s (%s) failed%s: %s", tostring(t.id), t.verb, t.fails == 3 and " and is left out from here on" or "", a)
end

local function car(id) for _, v in ipairs(player.deployedVehicles) do if v.id == id then return v end end end
-- Somebody by his id who can still do something: a soldier, or a vehicle that runs. Who rides is where his vehicle is.
local function one(id)
  local s = A.by_id(id)
  local v = not s and car(id) or s and W.vehicles.of(s)
  if v then
    if v.dead == 1 or v.wh.disabled then return nil end
    return s and { id = id, x = v.x, y = v.y, ride = v } or v
  end
  return s and A.fit(s) and s or nil
end
-- Those a task is about, who are fit: its `who`, or the whole side.
local function people(t)
  if not t.who then return A.all(t.side) end
  local out = {}
  for _, id in ipairs(t.who) do out[#out + 1] = one(id) end
  return out
end
M.people = people
--- The vehicles of a side that run.
function M.cars(side)
  local out = {}
  for _, v in ipairs(player.deployedVehicles) do if v.faction == side and v.wh and one(v.id) then out[#out + 1] = v end end
  return out
end
-- Off the map, alive.
local function leave(e)
  local v = e.ride or not e.weapon and e
  mission().away[e.id] = true
  if not v then B.off(e) elseif car(v.id) then B.drive_off(v) end
end
local function centre(list)
  local x, y = 0, 0
  for _, s in ipairs(list) do x, y = x + s.x / #list, y + s.y / #list end
  return x, y
end
-- Those who get to the task's place, or off the map there.
local function arrive(t, dt)
  local n, left = 0, 0
  for _, s in ipairs({ unpack(people(t)) }) do
    if not inside(t.place, s.x, s.y) then left = left + 1
    elseif t.leaves then
      leave(s)
      t.got = t.got + 1
    else n, left = n + 1, left + 1 end
  end
  if not t.who then
    for _, v in ipairs(t.leaves and cars(t.side, t.place) or {}) do t.got = t.got + B.drive_off(v) end
    left = left + W.vehicles.count(t.side)
  end
  if not t.leaves then t.got = n end
  if not t.who then left = left + M.waiting(t.side) end
  if t.seconds then t.stood = max(0, (t.stood or 0) + (t.got >= t.need and dt or -dt / 2)) end
  if t.got >= t.need and (t.stood or 0) >= (t.seconds or 0) and not (t.all and left > 0) then return "done" end
  if left + (t.leaves and t.got or 0) < t.need then return "failed" end
end
-- The first of three lines behind the leading third of those who are on their way, as far as the other side has seen them.
local function line_before(t, from)
  local xs, way = {}, t.place.x > from and 1 or -1
  for i, k in ipairs(M.known(W.other(t.side), people(t))) do xs[i] = k.x * way end
  table.sort(xs, function(a, b) return a > b end)
  local lead = xs[ceil(#xs / 3)] or from * way
  for _, name in ipairs({ "first", "second", "third" }) do
    local p = M.place(t.side, name)
    if p.x * way > lead + 300 then return p end
  end
  return { x = t.place.x - way * 500, y = QM.Camera.height() / 2, r = QM.Camera.height() / 3 }
end

--- Hold ground. zones = { ids }, need = how many of them (all). Without seconds it is done as soon as it has them, and else when it
--- has had them for so long in all. With grace they are its own from the start: it is done when seconds are over, and has failed when
--- fewer than need have been its own for grace seconds on end. counts = "relays": its line says how many of them it has. retake = false: the machine doesn't try to get back what it lost.
V.hold = {
  start = function(t) t.need = t.need or #t.zones end,
  tick = function(t, dt)
    local own, safe = 0, 0
    for _, id in ipairs(t.zones) do
      local z = M.zone(id)
      if z.owner == t.side then own = own + 1 end
      if M.safe(z, t.side) then safe = safe + 1 end
    end
    t.n, t.stops = own, own >= t.need and safe < t.need or nil
    if t.grace then
      t.got = t.got + dt
      t.lost = own < t.need and (t.lost or 0) + dt or nil
      if t.lost and t.lost >= t.grace then return "failed" end
      return t.seconds and t.got >= t.seconds and "done"
    end
    if t.seconds and safe >= t.need then t.got = t.got + dt end
    return (t.seconds and t.got >= t.seconds or not t.seconds and own >= t.need) and "done"
  end,
  say = function(t)
    if t.counts then return (t.n or 0) .. " of " .. t.need .. " " .. t.counts, (t.n or 0) / t.need end
    if t.need == 1 and not t.seconds and not t.grace then return "" end
    if t.lost then return "Lost in " .. clock(t.grace - t.lost), t.lost / t.grace, true end
    if t.grace and not t.seconds then return (t.n or t.need) >= t.need and "Held" or "Contested" end
    if not t.seconds then return (t.n or 0) .. " of " .. t.need, (t.n or 0) / t.need end
    return (t.stops and "Contested, " or "") .. clock(t.seconds - t.got), t.got / t.seconds
  end,
  goals = function(t, side, goal)
    for _, id in ipairs(t.zones) do
      local z = M.zone(id)
      local g = { id = "zone:" .. id, x = z.x, y = z.y, r = z.r, box = z.box }
      if z.owner == side then
        -- What the other side can take now needs people, and what lies behind it a few.
        g.act, g.weight = "stand", M.can_take(z, W.other(side)) and (z.n[W.other(side)] > 0 and 3 or 1.5) or 0.3
        goal(g)
      elseif M.can_take(z, side) and (side == t.side or t.retake ~= false) then
        g.act, g.weight = "take", side == t.side and 3 or 1.5
        goal(g)
      end
    end
  end,
}

--- Get people to a place: need of them (all of who, or one), all of a side or those in who = { ids }, vehicles too. leaves: whoever gets there is off the
--- map and safe. all: it goes on until nobody is left who could still come, and is done if there were enough. seconds: so many have to
--- be there for so long.
V.reach = {
  start = function(t) t.place, t.need = M.place(t.side, t.place), t.need or t.who and #t.who or 1 end,
  tick = arrive,
  say = function(t)
    if (t.stood or 0) > 0 then
      return (t.got >= t.need and "Enough are there, %s" or t.got .. " of " .. t.need .. ", %s"):format(clock(t.seconds - t.stood)), t.stood / t.seconds
    end
    return t.got .. " of " .. t.need .. (t.all and t.got >= t.need and ", and more can follow" or ""), t.got / t.need
  end,
  marks = function(t, mark) mark({ x = t.place.x, y = t.place.y, r = not t.place.edge and not t.place.box and t.place.r or nil, box = not t.place.edge and t.place.box or nil, name = t.name }) end,
  goals = function(t, side, goal)
    local p = t.place
    if side == t.side then goal({ id = t.id, x = p.x, y = p.y, r = p.r, box = not p.edge and p.box or nil, act = "go", weight = 3, who = t.who })
    elseif p.edge then
      local line = line_before(t, M.place(t.side, t.place.edge and "first").x)
      goal({ id = t.id .. ":" .. floor(line.x), x = line.x, y = line.y, r = line.r, act = "stand", weight = 2 })
    else goal({ id = t.id, x = p.x, y = p.y, r = p.r, act = "stand", weight = 2 }) end
  end,
}

--- Break things: need of things = { ids }.
V.destroy = {
  start = function(t) t.need = t.need or #t.things end,
  tick = function(t)
    t.got = 0
    for _, id in ipairs(t.things) do if M.thing(id).gone then t.got = t.got + 1 end end
    return t.got >= t.need and "done"
  end,
  say = function(t) if t.need == 1 then return "" end return t.got .. " of " .. t.need, t.got / t.need end,
  marks = function(t, mark)
    for _, id in ipairs(t.things) do
      local e = M.thing(id)
      if not e.gone then mark({ x = e.x, y = e.y, up = e.up or 70, name = e.name, colour = SIDE[e.side], share = e.health < e.most and e.health / e.most, warning = e.breaking and e.side == "allied" }) end
    end
  end,
  goals = function(t, side, goal)
    for _, id in ipairs(t.things) do
      local e = M.thing(id)
      if not e.gone then
        goal({ id = "thing:" .. id, x = e.x, y = e.y, r = 60, exact = side == t.side, act = side == t.side and "take" or "stand", weight = side == t.side and 2 or 1.5 })
      end
    end
  end,
}

--- Kill people: need of who = { ids }. One who lies wounded counts. It has failed when too many of them have left the map.
--- Up to three of them have a marker where each was seen last. lone: the machine gives nobody the task of standing by them. unmarked: the type shows where they are.
V.kill = {
  start = function(t)
    local s = one(t.who[1])
    t.need, t.x, t.y = t.need or #t.who, #t.who == 1 and s.x or nil, #t.who == 1 and s.y or nil
    if #t.who == 1 or #t.who > 3 then return end
    t.at = {}
    for i, id in ipairs(t.who) do
      s = one(id)
      t.at[i] = { x = s.x, y = s.y }
    end
  end,
  tick = function(t)
    local down, there = 0, 0
    for i, id in ipairs(t.who) do
      local s = one(id)
      if t.at and not s then t.at[i] = false
      elseif t.at and (t.side == "axis" or (s.ride or s).flagged > 0) then t.at[i] = { x = s.x, y = s.y } end
      if s then there = there + 1
      elseif not mission().away[id] then down = down + 1 end
      -- The marker stands where he was seen last.
      if #t.who == 1 and s and (t.side == "axis" or (s.ride or s).flagged > 0) then t.x, t.y = s.x, s.y end
    end
    t.got = down
    return down >= t.need and "done" or down + there + (t.waiting or 0) < t.need and "failed"      -- waiting: who counts and isn't on the field yet
  end,
  say = function(t) return t.need > 1 and t.got .. " of " .. t.need or "", t.need > 1 and t.got / t.need or nil end,
  marks = function(t, mark)
    if t.unmarked then return end
    if t.x then mark({ x = t.x, y = t.y, up = 62, name = t.name }) end
    for _, p in ipairs(t.at or {}) do if p then mark({ x = p.x, y = p.y, up = 62, name = t.name }) end end
  end,
  goals = function(t, side, goal)
    if t.lone and side ~= t.side then return end
    for _, s in ipairs({ unpack(people({ who = t.who }), 1, 3) }) do
      goal({ id = t.id .. ":" .. s.id, x = s.x, y = s.y, r = 250, act = side == t.side and "kill" or "stand", weight = side == t.side and 3 or 1.5, target = s.id, moves = true })
    end
  end,
}

--- Bring people to a place alive: need of who = { ids }. alone: they go by themselves, for the player too, over route = { { x, y }, ... }
--- if there is one, and wait when no friend is within 700 pixels, as long as there is one. alone = "always": they don't wait. halt: they stand until this second
--- of the battle. leaves and all as for reach.
--- Off an edge each group goes the straight way.
V.escort = {
  start = function(t) t.place, t.need, t.on = M.place(t.side, t.place), t.need or #t.who, 1 end,
  tick = function(t, dt)
    local how = arrive(t, dt)
    if how or not t.alone then return how end
    local list = people(t)
    if not list[1] then return end
    local x, y = centre(list)
    local to, friend = t.route and t.route[t.on] or t.place, t.alone == "always"
    if t.route and t.route[t.on] and (to.x - x) ^ 2 + (to.y - y) ^ 2 < 200 ^ 2 then t.on = t.on + 1 end
    A.near(x, y, 700, function(s) friend = friend or not has(t.who, s.id) return friend end, t.side)
    for _, s in ipairs(list) do friend = friend or not s.weapon and not s.ride and #s.wh.riders > 0 end
    friend = friend or M.fit(t.side) + M.waiting(t.side) <= #list          -- nobody else is left to wait for
    friend = friend and W.now() >= (t.halt or 0)
    local seen = {}
    for _, s in ipairs(list) do
      local g = not s.ride and G.of(s)
      if g and not seen[g] then
        seen[g], g.still = true, nil
        local tx, ty = to.edge and max(40, min(player.endLine + 100, to.x)) or to.x, to.edge and (g.order and g.order.y or s.y) or to.y
        if not friend then if g.order then G.stop(g) end
        elseif not g.order or g.order.attack or (g.order.x - tx) ^ 2 + (g.order.y - ty) ^ 2 > 60 ^ 2 then G.order(g, { x = tx, y = ty }) end
        g.still = W.now() + 2                           -- nobody else moves them
      end
    end
  end,
  say = V.reach.say,
  marks = function(t, mark)
    mark({ x = t.place.x, y = t.place.y, r = not t.place.edge and t.place.r or nil, name = t.name, glyph = "reach" })
    local list = people(t)
    local x, y = centre(list)
    if list[1] and t.side == "allied" then mark({ x = x, y = y, up = 80, name = t.them, glyph = "guard" }) end
  end,
  goals = function(t, side, goal)
    local list, p = people(t), t.place
    if not list[1] then return end
    local x, y = centre(list)
    if side == t.side then
      if not t.alone then goal({ id = t.id, x = p.x, y = p.y, r = p.r, act = "go", weight = 3, who = t.who }) end
      goal({ id = t.id .. ":guard", x = x, y = y, r = 220, act = "stand", weight = 1.5, moves = true })
    else goal({ id = t.id .. ":hunt", x = x, y = y, r = 200, act = "kill", weight = 3, target = list[1].id, moves = true }) end
  end,
}

--- Bring things to a place: need of items = { ids }. Whoever comes near one has it, and drops it when he falls. Both sides can be after
--- the same ones, each with a task of its own. It has failed when the other side has brought away too many. good: how many the player is
--- told of, when fewer than all will do.
V.carry = {
  start = function(t) t.place, t.need = M.place(t.side, t.place), t.need or #t.items end,
  tick = function(t)
    local left = 0
    t.got = 0
    for _, id in ipairs(t.items) do
      local e = M.item(id)
      if e.by and e.side == t.side and inside(t.place, e.x, e.y) then e.home, e.by = t.side, nil end
      if e.home == t.side then t.got = t.got + 1 elseif not e.home then left = left + 1 end
    end
    return t.got >= t.need and "done" or t.got + left < t.need and "failed"
  end,
  say = function(t)
    if t.good then return t.got .. " of " .. t.good .. (t.got >= t.good and ", and more can follow" or ""), t.got / t.good end
    if t.need > 1 then return t.got .. " of " .. t.need, t.got / t.need end
    local by = M.item(t.items[1]).side
    return by and (by == "allied" and "Your side has it" or "The enemy has it") or "Nobody has it", nil, by == "axis"
  end,
  marks = function(t, mark)
    local ours = false
    for _, id in ipairs(t.items) do
      local e = M.item(id)
      ours = ours or e.by and e.side == t.side
      if not e.home then mark({ x = e.x, y = e.y, up = 56, name = e.name, warning = e.by and e.side == "axis" }) end
    end
    if ours then mark({ x = t.place.x, y = t.place.y, r = not t.place.edge and t.place.r or nil, name = t.name, glyph = "reach" }) end
  end,
  goals = function(t, side, goal)
    for _, id in ipairs(t.items) do
      local e, p = M.item(id), t.place
      if e.home then
      elseif not e.by then
        goal({ id = "item:" .. id, x = e.x, y = e.y, r = 60, exact = side == t.side, act = side == t.side and "take" or "stand", weight = side == t.side and 3 or 1.5 })
      elseif e.side == side then
        if side == t.side then goal({ id = "item:" .. id .. ":home", x = p.x, y = p.y, r = p.r, act = "go", weight = 3, who = { e.by } }) end
        goal({ id = "item:" .. id .. ":guard", x = e.x, y = e.y, r = 200, act = "stand", weight = 1.5, moves = true })
      else goal({ id = "item:" .. id .. ":hunt", x = e.x, y = e.y, r = 200, act = "kill", weight = 3, target = e.by, moves = true }) end
    end
  end,
}

--- Free people who are held at a spot, x and y, and bring need of them to a place. units = { { "cadian", 6 }, ... }, seconds: how long
--- somebody has to be with them, with no enemy near. From then on they are a group that doesn't shoot. leaves as for reach.
V.rescue = {
  start = function(t)
    t.place, t.n = M.place(t.side, t.place), 0
    for _, u in ipairs(t.units) do t.n = t.n + u[2] end
    t.need, t.seconds = t.need or t.n, t.seconds or 8
  end,
  tick = function(t, dt)
    if t.who then return arrive(t, dt) end
    local helping, watched = false, false
    A.near(t.x, t.y, WATCHED, function(s, d) if s.faction ~= t.side then watched = true elseif d <= AT_WORK then helping = true end end)
    if not helping or watched then return end
    t.freed = (t.freed or 0) + dt
    if t.freed < t.seconds then return end
    local g
    t.who, g = M.put(t.side, t.units, t.x, t.y)
    t.need = min(t.need, #t.who)
    G.fire(g, "hold")
    call("freed", t)
  end,
  say = function(t)
    if not t.who then return t.freed and "Freeing them" or "", t.freed and t.freed / t.seconds or nil end
    return min(t.got, t.need) .. " of " .. t.need, t.got / t.need
  end,
  marks = function(t, mark)
    if t.who then return V.escort.marks(t, mark) end
    mark({ x = t.x, y = t.y, r = AT_WORK, up = AT_WORK + 36, name = t.them .. ": " .. t.n, share = t.freed and t.freed / t.seconds })
  end,
  draw = function(t) if not t.who then M.crowd(t.x, t.y, t.n, t.units[#t.units][1]) end end,
  goals = function(t, side, goal)
    if t.who then return V.escort.goals(t, side, goal) end
    goal({ id = t.id, x = t.x, y = t.y, r = 60, exact = side == t.side, act = side == t.side and "take" or "stand", weight = side == t.side and 3 or 2 })
  end,
}

--- Last for so many seconds with at least so many still fit, waiting ones counted: least = a number, 1 unless said, 0 for a clock and
--- nothing else. who = { ids } if it is about some of them. Without seconds it only ever fails.
V.survive = {
  tick = function(t, dt)
    t.got, t.n = t.got + dt, t.who and #people(t) or M.fit(t.side) + M.waiting(t.side)
    return t.n < (t.least or 1) and "failed" or t.seconds and t.got >= t.seconds and "done"
  end,
  say = function(t)
    if t.seconds then return clock(t.seconds - t.got), t.got / t.seconds, t.side == "axis" and t.seconds - t.got < 60 end
    if t.counts then return clock(t.got) end
    return (t.n or 0) .. " fit, " .. t.least .. " needed", nil, (t.n or 0) < t.least * 1.3 and t.side == "allied"
  end,
  marks = function(t, mark)
    if t.side == "allied" and t.who and #t.who == 1 then for _, s in ipairs(people(t)) do mark({ x = s.x, y = s.y, up = 80, name = t.name, glyph = "guard" }) end end
  end,
  goals = function(t, side, goal)
    if not t.who then return end
    for _, s in ipairs({ people(t)[1] }) do
      goal({ id = t.id .. ":who", x = s.x, y = s.y, r = 250, act = side == t.side and "stand" or "kill", weight = 1.5, target = side ~= t.side and s.id or nil, moves = true })
    end
  end,
}

--- Stay unnoticed: a side, or who = { ids }. It never gets done, only fails: that is the alarm. Until then the machine knows of nobody,
--- and everybody on the other side sees only what is in front of him. An engine is noticed from any side. tracks: they leave footprints.
--- sees: how near somebody has to be to notice them, 0 when only a shot gives them away.
V.sneak = {
  start = function(t) V.sneak.load(t) end,
  load = function(t)
    if t.state ~= "open" then return end
    QM.AI.sight({ side = W.other(t.side) }, { angle = 110, near = 80 })
    if t.tracks then QM.AI.tracks({ side = t.side }, { life = 75, image = "stepBlood0" }) end
  end,
  stop = function(t)
    QM.AI.sight({ side = W.other(t.side) }, false)
    if t.tracks then QM.AI.tracks({ side = t.side }, false) end
  end,
  tick = function(t, dt)
    local far, most, looks = t.sees or player.bcModNight == 1 and SEEN_AT_NIGHT or SEEN, 0, 0
    for _, s in ipairs(people(t)) do
      if not s.wh.uncounted then A.near(s.x, s.y, far, function(e, d)
        looks = looks + 1
        if most < 1 - d / far * 0.6 and QM.AI.sees(e, s) then most = 1 - d / far * 0.6 end
        return looks > 60
      end, W.other(t.side)) end
    end
    for _, v in ipairs(t.who and {} or player.deployedVehicles) do
      if v.faction == t.side and v.wh and v.dead ~= 1 then A.near(v.x, v.y, far, function() most = 1 return true end, W.other(t.side)) end
    end
    t.got = most > 0 and t.got + most * dt / NOTICE or max(0, t.got - dt / 10)
    return (t.heard or t.got >= 1) and "failed"
  end,
  say = function(t) return t.got > 0.05 and "Somebody has noticed something" or "Nobody knows you are here", t.got, t.got > 0.4 end,
}

--- Work at spots = { { x, y, name }, ... }: somebody has to stay at each for so many seconds, with no enemy near. need of them.
--- Searching a place, planting a charge, closing a tunnel, mending a mast. The type hears of each one: worked(m, t, i).
--- r: how near is enough. open: enemies near by don't matter. need = false: it is never done, and the type sees what comes of it.
--- With no spots at all the type counts t.got itself, percent = true: in hundredths. who = { ids }: nobody else can do it.
V.work = {
  start = function(t) if t.need == nil then t.need = #t.spots end end,
  tick = function(t, dt)
    for i, p in ipairs(t.spots) do
      if not p.done then
        local n, watched, r = 0, false, t.r or AT_WORK
        A.near(p.x, p.y, max(WATCHED, r), function(s, d) if s.faction ~= t.side then watched = watched or not t.open and d <= WATCHED elseif d <= r and not s.wh.uncounted and (not t.who or has(t.who, s.id)) then n = n + 1 end end)
        p.busy = n > 0 and not watched or nil
        if p.busy then p.got = (p.got or 0) + dt end
        if (p.got or 0) >= t.seconds then
          p.done, p.busy, t.got = true, nil, t.got + 1
          call("worked", t, i)
        end
      end
    end
    return t.need and t.got >= t.need and "done"
  end,
  say = function(t)
    if not t.need then return "" end
    if t.percent then return t.got .. "%", t.got / t.need end
    return t.got .. " of " .. t.need, t.got / t.need
  end,
  marks = function(t, mark)
    for _, p in ipairs(t.spots) do if not p.done then mark({ x = p.x, y = p.y, r = t.r or AT_WORK, up = p.up or 62, name = p.name or t.name, share = p.got and p.got / t.seconds, warning = p.busy and t.side == "axis" }) end end
  end,
  goals = function(t, side, goal)
    for i, p in ipairs(t.spots) do
      if not p.done then
        goal({ id = t.id .. ":" .. i, x = p.x, y = p.y, r = 60, exact = side == t.side, act = side == t.side and "take" or "stand", weight = side == t.side and 2 or 1.5, who = side == t.side and t.who or nil })
      end
    end
  end,
}

-- What the machine makes of it. -----------------------------------------------------------------------------------------
--- What a side should see to now, a list of { id, x, y, r, act, weight }. weight: how much of the army it is worth, against the others.
--- act: "take" (get in there, whoever is in the way), "stand" (be there and keep it), "go" (get there, and don't stop to fight),
--- "kill" (target, a soldier's id). who: only the groups of these soldiers. exact: on the spot itself. moves: it isn't always there.
function W.goals(side)
  local out, by = {}, {}
  if not running() then return out end
  local function goal(g)
    local same = by[g.id]
    if same then same.weight = max(same.weight, g.weight) return end
    out[#out + 1], by[g.id] = g, g
  end
  for _, t in ipairs(mission().tasks) do if begun(t) then ask(t, "goals", side, goal) end end
  call("goals", side, goal)
  return out
end
--- Whether a side doesn't know yet that there is anybody.
function M.unaware(side)
  if not running() then return false end
  for _, t in ipairs(mission().tasks) do if t.verb == "sneak" and t.side ~= side and begun(t) then return true end end
  return false
end

-- Before a battle, for battle.lua. ----------------------------------------------------------------------------------------
--- Whether a type of battle can be fought on a map.
function M.fits(type, map) return not (types[type] and types[type].river) or M.has_river(map) end
--- How many times its points the machine brings in this type, on this side. Whoever has mustered a force has just that.
function M.strength(spec, side)
  local def = def_of(spec)
  local strength = def and (def.on and def.on[spec.map] and def.on[spec.map].strength or def.strength)      -- on: other numbers on this map
  return strength and strength[side == (spec.task or "allied") and 1 or 2] or 1
end
--- Shares a force out: parts = { { share, from, at, call }, ... }. Whole groups, the dearest first to the part that lacks most.
--- What a part says goes on its entries. Those the player holds back himself stay with him.
function M.share(entries, parts)
  local order, all = {}, 0
  for i, e in ipairs(entries) do
    if not e.reserve then
      order[#order + 1] = { e = e, i = i, points = W.muster.points({ e }) }
      all = all + order[#order].points
    end
  end
  table.sort(order, function(a, b) if a.points ~= b.points then return a.points > b.points end return a.i < b.i end)
  local given = {}
  for _, one in ipairs(order) do
    local best, most
    for i, p in ipairs(parts) do
      local lacks = p[1] - (given[i] or 0) / max(1, all)
      if not most or lacks > most + 0.001 then best, most = i, lacks end
    end
    local p = parts[best]
    given[best] = (given[best] or 0) + one.points
    one.e.from, one.e.at, one.e.call = p.from, p.at, p.call
  end
end
--- How many come at a time in this battle, from the number for one of 600 points: a small one gets fewer.
function M.party(n) return max(2, floor(n * min(1, W.state.battle.spec.size / 600) + 0.5)) end
--- Says where each group of a force starts and when it comes. The map isn't there yet.
function M.deal(spec, side, entries)
  local def = def_of(spec)
  if not def then return end
  if def.at_once and side == "axis" then for _, e in ipairs(entries) do e.reserve = nil end end
  if not def.deal then return end
  local task = spec.task or "allied"
  local minutes = min(1.4, 0.3 + 0.7 * spec.size / 600) * 60
  def.deal({
    side = task, foe = W.other(task), size = spec.size, tune = def.tune or {}, name = M.name, flank = M.flank, share = M.share, bank = M.bank, river = M.has_river(spec.map),
    machine = function(s) return s == "axis" end, minutes = function(n) return floor(n * minutes) end,
  }, side, entries)
end
--- One side has nobody left on the field or waiting: the outcome and a sentence if the type sees it another way than usual, false
--- if the battle goes on all the same.
function M.gone(side)
  if not running() then return end
  local winner, text = call("gone", side)
  if winner == false then return false end
  -- Enough of them are safe, and the last of the others has just fallen.
  for _, t in ipairs(winner and {} or mission().tasks) do
    if t.all and t.wins and t.side == side and t.state == "open" and t.got >= t.need then winner, text = side, t.wins end
  end
  if winner then return winner == "allied" and "win" or "loss", text[winner == "allied" and 1 or 2] end
end

--- Says what a type is. All of it may be left out but setup.
---   tune                   its numbers, m.tune
---   strength = { a, b }    how many times its points the machine brings when the task is its own, and when it is the player's
---   deal(o, side, list)    before the battle, for each side: o.share and the entries' from, at and call
---   at_once = true         the machine holds nobody back: who is there first decides, or there is ground to hold
---   setup(m)               once, when everybody stands
---   tick(m, dt)            twice a second
---   done, failed(m, task)  zone(m, zone, side, from)  broken(m, thing)  picked(m, item, soldier)  worked(m, task, i)  freed(m, task)  fired(m, soldier)
---   river = true           only on a map with a river, M.has_river
---   night = true           it is dark, and gets light as its task "time" runs out. "dusk": it gets dark first
---   gone(m, side)          a side has nobody left: the winner and { sentence when the player has won, when he has lost }, false when
---                          the battle goes on, or nothing
---   goals(m, side, goal)   more for the machine to see to
---   draw(m), above(m)      on the ground, under the people, and over their heads
---   buttons = { { id, label, text, key, shown(m), press(m) } }      for the player
function W.battle_type(id, def)
  types[id] = def
  def.id = id
end

-- While it runs. --------------------------------------------------------------------------------------------------------
local TWILIGHT = 60       -- seconds from dark to light, and from light to dark
local function darkness()
  local t = M.task("time")
  local left = t and t.state == "open" and t.seconds - t.got or 0
  return max(0, min(1, left / TWILIGHT, mission().dark == "dusk" and 0.3 + W.now() / TWILIGHT or 1))
end
W.on("battle_start", function(fresh)
  local b = W.state.battle
  W.conditions.night = nil
  if not (b and types[b.spec.type]) then return end
  if fresh then
    W.state.mission = { type = b.spec.type, side = b.spec.task or "allied", tasks = {}, zones = {}, things = {}, items = {}, away = {}, own = {} }
    -- A condition that makes it night has its own way to light it.
    if player.bcModNight ~= 1 then W.state.mission.dark = def_of(b.spec).night end
    open_handle()
    call("setup")
    for _, side in ipairs({ "allied", "axis" }) do
      for i = 1, M.mod("waves", side) do M.troops(side, floor(b.spec.size * WAVE), nil, M.minutes(2 + 2 * i)) end
    end
    report()
    -- At the largest of his groups, which can be anywhere on the map.
    local largest
    for _, g in ipairs(G.all("allied")) do if not g.third and (not largest or #g.members > #largest.members) then largest = g end end
    local x, y = largest and G.centre(largest) or nil, largest and select(2, G.centre(largest))
    if x then QM.Camera.look(x, y) end
  elseif mission() then
    open_handle()
    for _, z in ipairs(mission().zones) do show_zone(z) end
    for _, t in ipairs(mission().tasks) do if V[t.verb].load then V[t.verb].load(t) end end
  end
  if mission() and mission().dark then W.conditions.night, W.conditions.shaded = darkness, mission().lamps end
end, OWNER)
local function day()
  if W.conditions.night then W.conditions.night, QM.Conditions.darkness = nil, nil end
end
W.on("battle_over", function()
  day()
  if not mission() then return end
  for _, z in ipairs(mission().zones) do QM.Zones.remove(zone_id(z)) end
  for _, t in ipairs(mission().tasks) do if V[t.verb].stop then V[t.verb].stop(t) end end
end, OWNER)
-- A battle that is left for later: what QuarterMaster was told holds for the next one too.
QM.Events.on("battle_end", function()
  day()
  for id in pairs(QM.Zones.defs) do if id:find(OWNER:match("^[^:]+") .. ":zone_", 1, true) then QM.Zones.defs[id] = nil end end
  for _, side in ipairs({ "allied", "axis" }) do
    QM.AI.sight({ side = side }, false)
    QM.AI.tracks({ side = side }, false)
  end
end, OWNER)

W.on("soldier_left", function(s) if mission() then mission().away[s.id] = true end end, OWNER)

W.every(STEP, function(dt)
  if not running() then return end
  local st = mission()
  for _, z in ipairs(st.zones) do look_at_zone(z, dt) end
  for _, t in ipairs(st.things) do look_at_thing(t, dt) end
  for _, t in ipairs(st.items) do look_at_item(t) end
  for _, t in ipairs(st.tasks) do
    if running() and begun(t) then
      local how = ask(t, "tick", dt)
      if how then M.close(t, how) end
    end
  end
  if running() then call("tick", dt) end
end, OWNER)

QM.Events.on("explosion", function(_, x, y)
  if not running() then return end
  for _, t in ipairs(mission().things) do if (t.x - x) ^ 2 + (t.y - y) ^ 2 < 120 ^ 2 then t.health = t.health - BLAST end end
end, OWNER)
QM.Events.on("soldier_fired", function(s)
  if not running() then return end
  call("fired", s)
  for _, t in ipairs(mission().tasks) do
    if t.verb == "sneak" and begun(t) and (t.who and has(t.who, s.id) or not t.who and s.faction == t.side) then
      A.near(s.x, s.y, HEARD, function() t.heard = true return true end, W.other(t.side))
    end
  end
end, OWNER)

-- On the screen. ----------------------------------------------------------------------------------------------------------
local g_ = love.graphics
local LEFT, TOP, WIDE = 12, 12, 430
local GOLD, RED = { 1, 0.86, 0.4 }, { 1, 0.4, 0.3 }
local function ink(c, a) g_.setColor(c[1], c[2], c[3], a or 1) end

-- A sign for each verb, in a square of 20 round 0, 0.
local GLYPH = {
  hold = function() g_.line(-5, 8, -5, -8) g_.polygon("fill", -5, -8, 7, -4, -5, 0) end,
  reach = function() g_.line(-7, 0, 6, 0) g_.line(1, -6, 7, 0, 1, 6) end,
  destroy = function() g_.line(-6, -6, 6, 6) g_.line(-6, 6, 6, -6) end,
  kill = function() g_.circle("line", 0, 0, 6) g_.line(-9, 0, -3, 0) g_.line(3, 0, 9, 0) g_.line(0, -9, 0, -3) g_.line(0, 3, 0, 9) end,
  carry = function() g_.rectangle("line", -6, -4, 12, 9) g_.line(-3, -4, -3, -7, 3, -7, 3, -4) end,
  guard = function() g_.polygon("line", -6, -7, 6, -7, 6, 1, 0, 8, -6, 1) end,
  work = function() g_.circle("line", 0, 0, 4) for i = 0, 5 do g_.line(cos(i * 1.047) * 5, sin(i * 1.047) * 5, cos(i * 1.047) * 8, sin(i * 1.047) * 8) end end,
}
GLYPH.escort, GLYPH.rescue = GLYPH.reach, GLYPH.guard

local function label(text, x, y, colour)
  g_.setFont(W.ui.font(16, true))
  local w = g_.getFont():getWidth(text)
  x = floor(max(6, min(1274 - w, x - w / 2)))
  g_.setColor(0, 0, 0, 0.9)
  g_.print(text, x + 1, y + 1)
  ink(colour)
  g_.print(text, x, y)
end
-- A sign at its place on the screen, `up` pixels of the map above whatever it is about. When that is outside, it stands at the edge
-- and points there, above the buttons for skills and beside the signs that are there already.
local BOTTOM, MOST = 520, 6             -- MOST: so many of a kind at the edges, the nearest
local placed = {}
local function sign(p, verb, colour)
  local x, y = QM.Camera.to_screen(p.x, p.y)
  y = y - (p.up or 0) * min(1, QM.Camera.zoom())
  local sx, sy = max(30, min(1250, x)), max(44, min(BOTTOM, y))
  if sx < LEFT + WIDE + 20 and sy < M.panel_height + 24 then sy = min(BOTTOM, M.panel_height + 24) end
  if sx > 1050 and sy < 112 then sy = 112 end          -- the Withdraw button is there
  local hint = W.hints.taken
  if hint and sx > hint[1] - 18 and sx < hint[3] + 18 and sy > hint[2] - 18 and sy < hint[4] + 18 then sy = hint[2] - 20 end
  local away = (sx - x) ^ 2 + (sy - y) ^ 2 > 60 ^ 2
  if away then
    placed[verb] = (placed[verb] or 0) + 1
    if verb ~= "hold" and placed[verb] > MOST then return end
    local step = sy > BOTTOM / 2 and -34 or 34
    for _ = 1, 8 do
      local free = true
      for _, o in ipairs(placed) do if math.abs(o[1] - sx) < 34 and math.abs(o[2] - sy) < 34 then free = false break end end
      if free then break end
      sy = sy + step
    end
    placed[#placed + 1] = { sx, sy }
  end
  g_.push()
  g_.translate(floor(sx), floor(sy))
  g_.setColor(0.05, 0.05, 0.06, 0.85)
  g_.rectangle("fill", -14, -14, 28, 28)
  colour = p.warning and RED or p.colour or colour
  ink(colour)
  g_.setLineWidth(2)
  g_.rectangle("line", -14, -14, 28, 28)
  GLYPH[p.glyph or verb]()
  if away then
    local a = math.atan2(y - sy, x - sx)
    g_.rotate(a)
    g_.polygon("fill", 20, -6, 20, 6, 30, 0)
  end
  g_.pop()
  if p.share then
    g_.setColor(0, 0, 0, 0.8)
    g_.rectangle("fill", sx - 25, sy + 17, 50, 6)
    ink(colour)
    g_.rectangle("fill", sx - 24, sy + 18, 48 * max(0, min(1, p.share)), 4)
  end
  if p.name and not away then label(p.name, sx, sy + (p.share and 24 or 16), colour) end
end
local function edge(p, colour)
  ink(colour, 0.55)
  g_.setLineWidth(2)
  if p.box then g_.rectangle("line", p.box[1], p.box[2], p.box[3] - p.box[1], p.box[4] - p.box[2]) else g_.circle("line", p.x, p.y, p.r) end
end
-- What the player is told of: his own tasks and the enemy's.
local function told(t) return t.text and t.text[t.side == "allied" and 1 or 2] or nil end
-- What both sides are after has one mark, the player's.
local function each_mark(fn)
  local seen = {}
  for _, side in ipairs({ "allied", "axis" }) do
    for _, t in ipairs(mission().tasks) do
      if t.side == side and told_of(t) and told(t) then
        ask(t, "marks", function(p)
          local spot = floor(p.x) .. ":" .. floor(p.y)
          if seen[spot] then return end
          seen[spot] = true
          fn(p, t.verb, side == "allied" and GOLD or SIDE.axis)
        end)
      end
    end
  end
end
-- Zones that a task he knows of is about, and that somebody could take or has just lost.
local function each_zone(fn)
  local seen = {}
  for _, t in ipairs(mission().tasks) do
    for _, id in ipairs(begun(t) and told(t) and t.zones or {}) do
      if not seen[id] then
        seen[id] = true
        fn(M.zone(id))
      end
    end
  end
end

--- People who wait somewhere and aren't soldiers of the battle. unit: what they are, the Guard's conscripts unless said.
function M.crowd(x, y, n, unit)
  unit = unit or "conscript"
  local creature = W.armies[W.units[unit].army].creatures and W.ui.figure(W.units[unit])
  for i = 1, n do
    local a, far = i * 2.4, 8 + sqrt(i) * 25
    local px, py, way = x + cos(a) * far, y + sin(a) * far * 0.68, i * 1.7 + 0.2 * sin(W.now() * 0.7 + i)
    if creature then
      g_.setColor(1, 1, 1)
      g_.draw(creature, px, py, way, 0.6, 0.6, creature:getWidth() / 2, creature:getHeight() / 2)
    else W.conditions.kit.figure(unit, nil, i % 3 + 1, "idle", px, py, way) end
  end
end
--- Who an army's people are when they aren't its soldiers.
function M.civilians(army)
  local gets = W.armies[army].campaign and W.armies[army].campaign.gets or {}
  return gets.conscript or gets.small or W.armies[army].roles.line
end

local function on_ground()
  if not running() then return end
  for _, t in ipairs(mission().items) do if not t.home then M.picture(t.picture or "loot_crate", t.x, t.y - (t.by and 30 or 0), 0, t.by and 0.7 or 1) end end
  for _, t in ipairs(mission().tasks) do if begun(t) then ask(t, "draw") end end
  each_zone(function(z) edge(z, SIDE[z.owner or "none"]) end)
  each_mark(function(p, _, colour) if p.r or p.box then edge(p, colour) end end)
  call("above")
  g_.setColor(1, 1, 1)
end
M.panel_height = 0
local function on_screen()
  if not running() then return end
  local lines = {}
  placed = {}
  for _, t in ipairs(mission().tasks) do if told_of(t) and told(t) then lines[#lines + 1] = t end end
  each_zone(function(z)
    local open = M.can_take(z, W.other(z.owner or "allied")) or M.can_take(z, z.owner or "axis")
    if open or z.note or not z.links then
      sign({ x = z.x, y = z.y, up = z.up, name = z.name .. (z.note and ", " .. z.note or ""), share = z.got > 0 and z.got / z.take, warning = z.owner == "allied" and z.by == "axis" }, "hold", SIDE[z.owner or "none"])
    end
  end)
  local all, view = {}, {}
  view.x, view.y = QM.Camera.to_map(640, 360)
  each_mark(function(p, verb, colour) all[#all + 1] = { p, verb, colour, (p.x - view.x) ^ 2 + (p.y - view.y) ^ 2 } end)
  table.sort(all, function(a, b) return a[4] < b[4] end)
  for _, e in ipairs(all) do sign(e[1], e[2], e[3]) end
  -- The lines: what to do, how it stands, and a bar.
  W.ui.theme(W.side("allied").army)
  local c, y = W.ui.colors, TOP
  for _, t in ipairs(lines) do
    local state, share, warning
    if begun(t) then state, share, warning = ask(t, "say") else state = t.soon:format(clock(t.opens - W.now())) end
    state = state or ""
    local rows = #select(2, W.ui.font(17):getWrap(told(t), WIDE - 24))
    local high = rows * 21 + (state ~= "" and 32 or 13)
    g_.setColor(0.04, 0.05, 0.05, 0.78)
    g_.rectangle("fill", LEFT, y, WIDE, high)
    ink(t.side == "allied" and GOLD or SIDE.axis)
    g_.rectangle("fill", LEFT, y, 3, high)
    W.ui.paragraph(told(t), LEFT + 12, y + 4, WIDE - 24, 17, c.text)
    W.ui.text(state, LEFT + 12, y + rows * 21 + 5, WIDE - 24, 16, warning and c.bad or c.label)
    if share then
      g_.setColor(1, 1, 1, 0.12)
      g_.rectangle("fill", LEFT + 12, y + high - 5, WIDE - 20, 3)
      ink(warning and RED or t.side == "allied" and GOLD or SIDE.axis)
      g_.rectangle("fill", LEFT + 12, y + high - 5, (WIDE - 20) * max(0, min(1, share)), 3)
    end
    y = y + high + 3
  end
  if M.panel_height ~= y then
    M.panel_height = y
    -- The buttons of conditions, fleets and a campaign stand under it, each kind in a row of its own.
    for i, id in ipairs({ W.id("conditions"), W.id("swarm_fleets"), W.id("campaign_field"), W.id("campaign_swarm") }) do QM.Hud.row(id, { y = max(110, y + 6) + (i - 1) * 40 }) end
  end
end

-- Lamps, over the night.
local glow
local function lights()
  if not running() then return end
  local K = W.conditions.kit
  local dark = W.conditions.night and mission().lamps and darkness() or 0
  if dark > 0 then
    K.shade(function()
      g_.setColor(1 - 0.78 * dark, 1 - 0.76 * dark, 1 - 0.62 * dark)
      g_.rectangle("fill", -2000, -2000, player.endLine + 4000, QM.Camera.height() + 4000)
    end, function()
      for _, t in ipairs(mission().things) do if t.lamp and not t.gone then K.glow(t.x, t.y, t.lamp * 1.25, 1, 0.9, 0.7, dark) end end
    end)
  end
  for _, t in ipairs(mission().things) do
    if t.lamp and not t.gone then
      if not glow then
        local data = love.image.newImageData(64, 64)
        data:mapPixel(function(x, y) return 1, 1, 1, max(0, 1 - sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2) / 32) ^ 1.6 end)
        glow = g_.newImage(data)
      end
      g_.setBlendMode("add")
      g_.setColor(1, 0.82, 0.5, (dark > 0 and 0.12 or 0.42) + 0.03 * sin(W.now() * 9 + t.x))
      g_.draw(glow, t.x, t.y, 0, t.lamp / 32, t.lamp / 32, 32, 32)
      g_.setColor(1, 0.95, 0.8, 0.9)
      g_.draw(glow, t.x, t.y, 0, 0.9, 0.9, 32, 32)
      g_.setBlendMode("alpha")
    end
  end
end

W.on("ready", function()
  for _, name in ipairs(PICTURES) do _G["wh_map_" .. name] = QM.Files.image(OWNER:match("^[^:]+"), "map/" .. name .. ".png") end
  QM.Camera.on_map(on_ground, OWNER)
  -- What a type draws lies on the ground, under whoever walks over it.
  QM.Draw.take("decals", function(list, _, _, pass)
    pass(list)
    if not running() then return end
    call("draw")
    love.graphics.setColor(1, 1, 1)
    love.graphics.setLineWidth(1)
  end, OWNER)
  QM.Camera.on_screen(on_screen, OWNER)
  QM.Draw.at("lights", lights, OWNER)
  QM.Hud.row(W.id("mission"), { x = 1270, y = 60, align = "right", width = 420, size = { 200, 34 } })
  for id, def in pairs(types) do
    for i, b in ipairs(def.buttons or {}) do
      QM.Hud.button(W.id("mission_" .. id .. "_" .. b.id), {
        row = "mission", order = i, label = b.label, name = b.label, text = b.text, key = b.key or W.MISSION_KEYS[i],
        shown_if = function() return running() and mission().type == id and b.shown(handle) == true end,
        on_click = function() return b.press(handle) end,
      })
    end
  end
end, OWNER)

for _, name in ipairs({ "attack", "defence", "movement", "raids", "bigger", "armies" }) do require("mud_and_blood_40000/types/" .. name) end

return M
