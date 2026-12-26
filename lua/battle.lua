-- A battle from its spec to its result: the profile it is saved in, both forces and their reserves, the clock and the end.
--
-- W.state.battle is what it remembers: spec, queue (who waits outside, by side), people (everybody who was brought),
-- notes (highlights so far), leaving (a withdrawal under way), and for others to fill in: tally, objectives and data,
-- which go into the result as they are. What a soldier's marks are in the result stands in soldier.wh.marks.
local W = MnB40k
local M = {}
local MOD, OWNER = "mud_and_blood_40000", W.id("battle")
local floor, max, min, sqrt, pi = math.floor, math.max, math.min, math.sqrt, math.pi

local CAP = 200           -- on the field at once, both sides together
local RESERVES = 120      -- seconds until the first of those who were held back, and
local BETWEEN = 60        -- between two of them
local SECOND = { from = 400, share = 0.5 }      -- from this size on the machine holds so much of its force back, for a second blow
local NEVER = 1e9         -- the time of those who wait for a word
local CROWDED = 40        -- seconds until somebody whose place is full comes on further away, and as long again until he stays out
local UNCALLED = 90       -- seconds with nobody on the field until those come who wait for a word
local NOBODY = 300        -- seconds without anybody of the player's until any battle is over
local LEADERLESS = 120    -- seconds without anybody who leads until what is left of a swarm no longer counts
local STEP = 46           -- pixels between two people as they are put down
local EDGE = 130          -- whoever withdraws and is this near his edge is away
local LEAVES = 240        -- seconds until a withdrawal is over, whoever is still on the field
local ORDERLY = 0.5       -- the share of the force that has to get away, or it was a rout
local LIKE = 60           -- the Campaign's battle whose season and ground the game takes: summer, and no landing
local PAGE = MOD .. ":Mud and Blood 40000"        -- the screen of ui.lua

local function battle() return player.wh and player.wh.battle end
local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end

-- Modes and their profiles. ---------------------------------------------------------------------------------------------
-- A profile holds one battle, so whatever has to be able to wait beside something else has a profile of its own.
local modes, profiles = {}, {}
local opened                -- the mode whose card was pressed, for a profile that several share

-- A result stays in the profile until its mode has taken it, also when the game is closed in between.
local function deliver()
  local store = W.store("battle")
  local result = store.result
  if not result then return end
  local mode = modes[result.spec.mode]
  W.records.take(result)                  -- grades, medals and best results are every mode's
  local ok, err = true, nil
  if mode and mode.done then ok, err = W.whole(mode.done, result, result.spec) end
  if ok then W.store("battle").result = nil
  else QM.Log.error("MnB40k", "error: the mode " .. result.spec.mode .. " failed with a result: " .. tostring(err), MOD) end
  if player.gameState ~= 0 and not W.ui.showing() then W.ui.open("debrief", { result = result, army = result.spec.sides.allied.army }) end
end
local function next_page() return W.ui.showing() and { page = PAGE } or nil end

local function profile(name, keys)
  if profiles[name] or not QM.Mode.define then return end
  profiles[name] = true
  QM.Mode.define(W.id(name), {
    name = keys.name or "Single Battle", text = keys.text or "The last battle you left.", card = "mods",
    battle = {
      step = LIKE, squad = "none", enemies = false, counter_attacks = false, far_edge = false, retreat = false,
      squad_lost = false, experience = false,
    },
    opened = function()
      -- It may be from another version of the mod.
      for id, def in pairs(modes) do
        local ok, err = true, nil
        if def.profile == name and def.mend then ok, err = W.whole(def.mend) end
        if not ok then W.log("error: what %s has saved couldn't be looked through: %s", id, err) end
      end
      deliver()
      return next_page()
    end,
    finished = function()
      W.store("battle").result = W.state.result
      W.state = {}
      QM.Mode.save()
      deliver()
      return next_page()
    end,
    -- QuarterMaster's page of the mode: after a battle was left, and on the way back out.
    draw = function()
      if QM.Mode.battle() then W.ui.open("battle_left", { spec = battle().spec, seconds = W.now(), army = W.side("allied").army })
      elseif keys.home or opened and opened.profile == name and opened.home then (keys.home or opened.home)()
      else menuPage = 1 end
    end,
  })
end

--- Says who gets the results of the specs with this mode: done(result, spec). It may open a page or start the next battle,
--- and otherwise the debrief opens. When it fails, what it has changed in W.store is undone, and it gets the result again the next
--- time the profile is opened. mend(): makes what W.store has fit for this version of the mod, when the profile is opened. profile: a name of its own when its battle has to be able to wait beside others, with
--- name and text for the list of modes, and home(), which opens its first page. Without one it shares that of single battles.
function M.mode(id, def)
  modes[id] = def
  def.profile = def.profile or "battle"
  profile(def.profile, def)
end
profile("battle", {})

--- Opens the profile of a mode: W.store is that profile's from then on. When a battle waits in it, its page opens.
function M.open(id)
  W.ui.close()
  opened = modes[id]
  return QM.Mode.open(W.id(modes[id] and modes[id].profile or "battle"))
end

-- Putting people down. --------------------------------------------------------------------------------------------------
local function places()
  local at = {}
  for _, a in ipairs(QM.Maps.areas("place")) do at[a.name] = a end
  return at
end
local function box_of(a) return a.box or { a.x - a.r, a.y - a.r, a.x + a.r, a.y + a.r } end
-- The player's own edge is always the left one, as in the game: its soldiers fall back to the left, the enemy's to the right.
local function start_box(side) return box_of(places()[side == "allied" and "attacker_start" or "defender_start"]) end
local function edge_box(side)
  local b = start_box(side)
  if side == "allied" then return { 30, b[2], 330, b[4] } end
  return { player.endLine - 160, b[2], player.endLine + 140, b[4] }
end
--- Where somebody comes on, as a box: an area of the map by its name, a part of one along the map ({ "flank_north", 0.8, 0.95 }),
--- a box, or without anything the side's own edge.
function M.box(from, side)
  local area = places()[type(from) == "table" and from[1] or from or ""]
  local box = area and box_of(area)
  if not box then return type(from) == "table" and #from == 4 and from or edge_box(side) end
  if type(from) ~= "table" then return box end
  return { box[1] + (box[3] - box[1]) * from[2], box[2], box[1] + (box[3] - box[1]) * from[3], box[4] }
end

-- Spots in a box where somebody can stand: no building, thing, wire or person on them.
local function free_spots(box)
  local taken = {}
  local function add(x0, y0, x1, y1, pad)
    if x1 + pad > box[1] and x0 - pad < box[3] and y1 + pad > box[2] and y0 - pad < box[4] then
      taken[#taken + 1] = { x0 - pad, y0 - pad, x1 + pad, y1 + pad }
    end
  end
  for _, o in ipairs(QM.Map.occupied()) do if o[2] ~= "road" then add(o[1][1], o[1][2], o[1][3], o[1][4], 14) end end
  for _, g in ipairs(player.groundType) do
    if g.name == "wire" then add(g.x, g.y, g.x + (g.width or 0), g.y + (g.length or 0), 14) end
  end
  for _, s in ipairs(player.deployedTroops) do if s.dead == 0 then add(s.x, s.y, s.x, s.y, STEP * 0.7) end end
  for _, v in ipairs(player.deployedVehicles) do add(v.x, v.y, v.x, v.y, 90) end
  local out = {}
  for x = box[1] + STEP / 2, box[3], STEP do
    for y = box[2] + STEP / 2, box[4], STEP do
      local free = not QM.Obstacles.at(x, y)[1] and W.decks.open(x, y)
      for i = 1, free and #taken or 0 do
        local t = taken[i]
        if x > t[1] and x < t[3] and y > t[2] and y < t[4] then free = false break end
      end
      if free then out[#out + 1] = { x = x, y = y } end
    end
  end
  return out
end

-- The n spots nearest to a place, in a line of a few ranks across the way to the enemy. Large bodies take more room.
local function take(spots, n, x, y, scale)
  if #spots < n then return nil end
  for _, p in ipairs(spots) do p.far = ((p.x - x) * 2.6) ^ 2 + (p.y - y) ^ 2 end
  table.sort(spots, function(a, b)
    if a.far ~= b.far then return a.far < b.far end
    return a.x == b.x and a.y < b.y or a.x < b.x
  end)
  local out, room = {}, (STEP * max(1, scale) - 1) ^ 2
  for _, p in ipairs(spots) do
    local free = #out < n
    for i = 1, free and scale > 1 and #out or 0 do
      if (out[i].x - p.x) ^ 2 + (out[i].y - p.y) ^ 2 < room then free = false break end
    end
    if free then
      out[#out + 1] = p
      p.used = true
    end
  end
  if #out < n then
    for _, p in ipairs(out) do p.used = nil end
    return nil
  end
  -- A gap to the next group.
  for i = #spots, 1, -1 do
    local gone = spots[i].used
    for k = 1, gone and 0 or #out do
      if (out[k].x - spots[i].x) ^ 2 + (out[k].y - spots[i].y) ^ 2 < (STEP * max(1.2, scale * 0.7)) ^ 2 then gone = true break end
    end
    if gone then table.remove(spots, i) end
  end
  return out
end

-- Everybody in an entry: his unit, whether he leads, and who he is in a campaign. One id stands for a whole brood.
local function members(e)
  local out = {}
  local function add(unit, leads)
    local i = #out + 1
    out[i] = {
      unit = unit, leads = leads, roster = e.roster and (#e.roster == 1 and e.roster[1] or e.roster[i]) or nil,
      name = e.names and e.names[i], level = e.levels and e.levels[i],
    }
  end
  if e.leader then add(e.leader, true) end
  for _ = 1, e.n do add(e.unit) end
  for _, id in ipairs(e.with or {}) do add(id) end
  return out
end
local function has(list, id)
  for _, v in ipairs(list or {}) do if v == id then return true end end
end

-- A vehicle on its spot, and in the list of who was brought. A mount isn't in it, but whoever rides it is.
local function park(side, e, m, spot)
  local v = W.vehicles.spawn(m.unit, side, spot.x, spot.y, { origin = W.side(side).origin, gun = e.weapon, name = m.name, level = m.level, roster = m.roster })
  local who = v and (W.vehicles.unit(v).mount and W.army.by_id(v.wh.riders[1]) or v)
  if who then table.insert(battle().people, { id = who.id, side = side, unit = m.unit, name = who.name, roster = m.roster, vehicle = who == v or nil }) end
  return v
end

-- A group on its spots, looking at the enemy. Whoever comes with a vehicle starts inside it.
local function put_down(side, e, spots)
  local own, men, b, cars = W.side(side), {}, battle(), {}
  for i, m in ipairs(members(e)) do
    if W.vehicles.is(m.unit) then cars[#cars + 1] = park(side, e, m, spots[i])
    else
      local s = W.army.spawn(m.unit, side, spots[i].x, spots[i].y, {
        origin = own.origin, name = m.name, level = m.level, roster = m.roster,
        weapon = has(W.units[m.unit].weapon_choice, e.weapon) and e.weapon or nil,
      })
      if s then
        s.rotation = side == "allied" and -pi / 2 or pi / 2
        men[#men + 1] = s
        b.people[#b.people + 1] = { id = s.id, side = side, unit = m.unit, name = s.name, roster = m.roster, leads = m.leads }
      end
    end
  end
  if cars[1] then
    for _, s in ipairs(men) do if not W.vehicles.board(cars[1], s) then W.groups.make(side, "solo", s) end end
    return W.groups.make(side, "vehicle", cars[1], cars)
  end
  if not men[1] then return nil end
  local control = W.armies[W.units[e.unit].army].control
  return W.groups.make(side, #men == 1 and "solo" or control == "synapse" and "brood" or control, men[1], men)
end

local function widest(e)
  local scale = 1
  for _, m in ipairs(members(e)) do scale = max(scale, W.vehicles.is(m.unit) and W.vehicles.wide(m.unit) / STEP or W.units[m.unit].mount and Creatures and 2 or W.units[m.unit].scale or 1) end
  return scale
end
-- Puts groups into a box side by side, the first in front. Gives back those there was no room for.
local function line_up(side, entries, box)
  local spots, left, new = free_spots(box), {}, {}
  local high = box[4] - box[2]
  local lanes = max(1, min(#entries, floor(high / 260)))
  for i, e in ipairs(entries) do
    local lane, row = (i - 1) % lanes, floor((i - 1) / lanes)
    lane = floor(lanes / 2) + (lane % 2 == 1 and -1 or 1) * floor((lane + 1) / 2)       -- from the middle outwards
    local back = 70 + row * 170
    local x = side == "allied" and box[3] - back or box[1] + back
    local on = take(spots, #members(e), x, box[2] + high * (lane % lanes + 0.5) / lanes, widest(e))
    local g = on and put_down(side, e, on)
    if g then
      new[#new + 1] = g
      W.emit("group_in", g, e)
    elseif not on then left[#left + 1] = e end
  end
  return left, new
end

-- Reserves and the cap. -------------------------------------------------------------------------------------------------
-- Everybody on the field, and the vehicles and whoever is inside them.
local function strength(side) return W.army.count(side) + W.vehicles.count(side) end
local function waiting(side)
  local n = 0
  for _, w in ipairs(battle().queue[side]) do n = n + W.muster.bodies({ w.entry }) end
  return n
end
--- How many more of a side may come on the field now: half the cap for each, and what the other one doesn't need.
function M.room(side)
  local cap, other = battle().spec.cap or W.option("field_cap") or CAP, W.other(side)
  return max(floor(cap / 2), cap - strength(other) - waiting(other)) - strength(side)
end

--- More people for a side. They come on as soon as the cap has room, over their own edge or somewhere else on the map (M.box),
--- and those with `reserve` only after a while. An entry's own `from` and `at` (a second of the battle) come before that,
--- and one with `call` waits until its type of battle calls that word.
function M.reinforce(side, entries, from)
  local b, held = battle(), 0
  for _, e in ipairs(entries) do
    if not (W.units[e.unit] or W.vehicles.is(e.unit)) then W.log("%s is left out of the battle: there is no such unit", e.unit)
    else
      local at = W.now()
      if e.reserve then
        at = at + max(0, RESERVES + W.campaign_battle.sum("reserves", side)) + held * BETWEEN
        held = held + 1
      end
      table.insert(b.queue[side], { entry = e, from = e.from or from, at = e.call and NEVER or e.at or at, call = e.call })
    end
  end
end

-- Creatures that bring others into the world stop when the field is full.
-- shortcut: those already on their way aren't counted, so several mothers together go over it by a few.
if Creatures then
  Creatures.rule(MOD .. ":*", { move = function(s, id)
    local move = Creatures.kind(Creatures.of(s)).moves[id]
    if battle() and move and (move.type == "launch" or move.type == "spawn") and M.room(s.faction) < (move.n or 1) then return false end
  end }, OWNER)
end

-- The first in the queue whose time has come, if there is room for him. Nobody is waited for for ever, or the battle would never end.
local function next_reserve(side)
  local queue = battle().queue[side]
  local alone = battle().alone or {}
  battle().alone = alone
  local uncalled = queue[1] ~= nil and strength(side) == 0
  for _, w in ipairs(queue) do uncalled = uncalled and w.at >= NEVER end
  alone[side] = uncalled and (alone[side] or 0) + 1 or 0
  if alone[side] >= UNCALLED then for _, w in ipairs(queue) do w.at = W.now() end end
  for i, w in ipairs(queue) do
    if w.at <= W.now() then
      if W.muster.bodies({ w.entry }) > M.room(side) and strength(side) > 0 then return end
      w.tried = (w.tried or 0) + 1
      local box = M.box(w.from, side)
      if w.tried > CROWDED then box = { max(30, box[1] - 600), 30, box[3] + 600, QM.Camera.height() - 30 } end
      local ok, left, new = pcall(line_up, side, { w.entry }, box)
      if ok and left[1] and w.tried <= CROWDED * 2 then return end             -- others still stand there
      table.remove(queue, i)
      if not ok or left[1] then
        W.log("error: %s can't come on: %s", w.entry.unit, ok and "there is no room" or left)
        return
      end
      local lx, ly = W.cards.lure(side)                 -- somebody is calling for help, or so it sounds
      if new[1] and lx then W.groups.order(new[1], { x = lx, y = ly })
      elseif new[1] and not w.from then
        local start = start_box(side)
        W.groups.order(new[1], { x = side == "allied" and start[3] - 70 or start[1] + 70, y = select(2, W.groups.centre(new[1])), face = side == "allied" and 0 or 180 })
      end
      return
    end
  end
end

-- Both forces as the battle begins. What the cap or the ground has no room for stays in the queue.
local function deploy()
  for _, side in ipairs({ "allied", "axis" }) do
    local queue, now, later = battle().queue[side], {}, {}
    local left = M.room(side)
    for _, w in ipairs(queue) do
      local n = W.muster.bodies({ w.entry })
      if w.at <= 0 and n <= left then now[#now + 1], left = w, left - n else later[#later + 1] = w end
    end
    -- By the place they start from, groups in front and people on their own behind them.
    local boxes, order = {}, {}
    for _, alone in ipairs({ false, true }) do
      for _, w in ipairs(now) do
        if (W.muster.bodies({ w.entry }) == 1) == alone then
          local box = w.from and M.box(w.from, side) or start_box(side)
          local key = table.concat(box, " ")
          if not order[key] then
            order[key] = {}
            boxes[#boxes + 1] = box
          end
          table.insert(order[key], w.entry)
        end
      end
    end
    for _, box in ipairs(boxes) do
      local over = line_up(side, order[table.concat(box, " ")], box)
      -- Where there's no room in a place, they stand round it.
      if over[1] then over = line_up(side, over, { box[1] - 300, max(30, box[2] - 300), box[3] + 300, min(QM.Camera.height() - 30, box[4] + 300) }) end
      for i, e in ipairs(over) do table.insert(later, i, { entry = e, at = 0 }) end
    end
    battle().queue[side] = later
  end
end

-- The start. ------------------------------------------------------------------------------------------------------------
local function force_of(side, spec)
  local s = spec.sides[side]
  if s.force then return s.force end
  local names = {}
  for name in pairs(W.armies[s.army].muster.templates) do names[#names + 1] = name end
  table.sort(names)
  return W.muster.build(s.army, s.origin, floor(W.conditions.points(spec, side) * W.missions.strength(spec, side)), s.template or names[W.rng("template")(#names)], W.rng("force"),
    { reserve = spec.size >= SECOND.from and SECOND.share or nil })
end

local FAILED = "The battle couldn't be started. The log says why."
--- Why this version of the mod can't play a battle, as a sentence, or nil when it can.
local function unplayable(spec)
  for _, side in ipairs({ "allied", "axis" }) do
    local pack = W.armies[spec.sides[side].army]
    if not pack then return "One of its armies isn't here any more." end
    if pack.problems[1] then return pack.problems[1] end
  end
  if not QM.Maps.find(W.id(spec.map)) then return "Its map isn't in this version of the mod." end
  if not W.battle_types[spec.type] then return "This type of battle isn't in this version of the mod." end
  for _, id in ipairs(spec.conditions or {}) do
    if not QM.Conditions.number(W.id(id)) then return "One of its conditions isn't in this version of the mod." end
  end
end
--- The same for the battle that waits in the open profile.
function M.stuck()
  local why = unplayable(battle().spec)
  if why then return why end
  for _, s in ipairs(player.deployedTroops) do if s.wh and s.wh.unit and not W.units[s.wh.unit] then return "Somebody in it isn't in this version of the mod." end end
  for _, v in ipairs(player.deployedVehicles) do if v.wh and v.wh.unit and not W.vehicles.is(v.wh.unit) then return "A vehicle in it isn't in this version of the mod." end end
end
--- Takes the battle that waits out of the profile as if it had never begun. Nobody gets a result.
function M.forget()
  W.state = {}
  W.ui.close()
  return QM.Mode.give_up()
end

local prepare
-- One picture before the game stands still: the map is built, and whoever is seen for the first time is read from the disk.
local function setting_up()
  local g = love.graphics
  g.push("all")
  g.reset()
  g.clear(0, 0, 0)
  g.setFont(QM.UI.font(28))
  g.setColor(0.88, 0.86, 0.78)
  g.printf("The battlefield is being prepared", 0, g.getHeight() / 2 - 16, g.getWidth(), "center")
  g.present()
  g.pop()
end

--- Starts the battle of a spec. False and a sentence that says why when it can't be. A battle left in the same profile is lost.
function M.start(spec)
  local why = unplayable(spec)
  if why then
    W.log("the battle can't be started: %s", why)
    return false, why
  end
  setting_up()
  if not M.open(spec.mode) then return false, FAILED end
  local was = W.state
  local ok, conditions = pcall(prepare, spec)
  if ok and QM.Mode.start({ map = W.id(spec.map), seed = spec.seed, conditions = conditions }) then return true end
  if not ok then W.log("error: the battle can't be started: %s", conditions) end
  W.state = was
  return false, FAILED
end
-- Both forces, everything that changes them, and the ids of the conditions.
function prepare(spec)
  local sides = copy(spec.sides)
  sides.allied.force, sides.axis.force = nil, nil
  W.state = { seed = spec.seed, sides = sides, battle = { spec = copy(spec), queue = { allied = {}, axis = {} }, people = {}, notes = {} } }
  local forces = {}
  for _, side in ipairs({ "allied", "axis" }) do               -- in this order, or the same seed gives other forces
    forces[side] = copy(force_of(side, spec))
    W.missions.deal(spec, side, forces[side])
  end
  W.conditions.plan(spec, forces)
  W.emit("forces", spec, forces)                 -- an army's own rules may still change both before anybody is on the field
  W.campaign_battle.plan(spec, forces)
  for side, force in pairs(forces) do M.reinforce(side, force) end
  local conditions = {}
  for i, id in ipairs(spec.conditions or {}) do conditions[i] = W.id(id) end
  return conditions
end
--- Goes on with the battle that waits in the open profile.
function M.resume()
  W.ui.close()
  setting_up()
  return QM.Mode.resume()
end
--- Seconds of battle since it began.
M.time = W.now

-- The end. --------------------------------------------------------------------------------------------------------------
local function result(outcome, why)
  local b = battle()
  local on, out = {}, { allied = {}, axis = {} }
  for _, s in ipairs(player.deployedTroops) do on[s.id] = s end
  for _, v in ipairs(player.deployedVehicles) do on[v.id] = v end
  for _, side in pairs(out) do side.brought, side.alive, side.down, side.dead, side.kills, side.points_lost = 0, 0, 0, 0, 0, 0 end
  local list, last = {}, { allied = {}, axis = {} }
  local function add(p, state, kills)
    local side = out[p.side]
    side.brought, side.kills = side.brought + 1, side.kills + kills
    if state == "fit" then
      side.alive = side.alive + 1
      table.insert(last[p.side], p)
    else
      local key = state == "dead" and "dead" or "down"
      side[key] = side[key] + 1
      if state ~= "wounded" then side.points_lost = side.points_lost + (W.muster.item(p.unit).cost or 0) end
    end
    local s = on[p.id]
    list[#list + 1] = {
      unit = p.unit, name = p.name, roster = p.roster, side = p.side, state = state, kills = kills, by = p.by,
      where = p.x and { x = p.x, y = p.y } or nil, marks = copy(s and s.wh and s.wh.marks or p.marks),
    }
  end
  for _, p in ipairs(b.people) do
    local s = on[p.id]
    local state
    if p.off then state = "fit"
    elseif s and s.wh and s.wh.cards and s.wh.cards.evacuated then state = "wounded"       -- flown out
    elseif s and s.wh and s.wh.ride then state = "fit"
    elseif p.by or not s or s.dead ~= 0 then state = "dead"
    elseif p.vehicle and not s.wh.disabled or not p.vehicle and W.army.fit(s) then state = "fit"
    -- The field belongs to whoever is left on it, and he picks up his wounded. In good order you take yours with you.
    elseif p.side == "allied" and outcome ~= "loss" or p.side == "axis" and outcome ~= "win" then state = "wounded"
    else state = "missing" end
    add(p, state, s and s.wh and s.wh.kills or p.kills or 0)
  end
  for side, queue in pairs(b.queue) do
    for _, w in ipairs(queue) do
      for _, m in ipairs(members(w.entry)) do
        add({ unit = m.unit, name = m.name or W.muster.item(m.unit).name, roster = m.roster, side = side }, "fit", 0)
      end
    end
  end
  local notes = {}
  for _, id in ipairs({ "leader_axis", "leader_allied", "longest_shot" }) do if b.notes[id] then notes[#notes + 1] = b.notes[id] end end
  if out.allied.alive == 1 then notes[#notes + 1] = { id = "last_standing", name = last.allied[1].name, unit = last.allied[1].unit }
  elseif outcome == "loss" and out.allied.alive == 0 then notes[#notes + 1] = b.notes.last_fallen end
  return {
    outcome = outcome, why = why, seconds = floor(W.now()), spec = b.spec, sides = out, people = list, highlights = notes,
    objectives = b.objectives or {}, tally = b.tally, data = b.data,
    stamp = os.time() .. "/" .. love.math.random(1e9),       -- so that a result which is given twice counts once
  }
end

--- Ends the battle: "win", "loss" or "withdraw" for the player, and a sentence that says why.
function M.finish(outcome, why)
  if not battle() or W.state.result then return false end
  -- Whoever withdraws gives up what he fought for: that alone doesn't end the battle while his people are on their way.
  if battle().leaving and outcome == "loss" and not battle().leaving.over then return false end
  W.state.result = result(outcome, why)
  W.emit("battle_over", W.state.result)
  return QM.Mode.finish(outcome == "win" and "won" or outcome == "loss" and "lost" or "left")
end
--- Ends the battle that was left, from its page. It is lost.
function M.give_up()
  W.state.result = result("loss", "You gave the battle up.")
  W.emit("battle_over", W.state.result)
  W.ui.close()
  return QM.Mode.give_up()
end

--- The player's army goes back to its own edge. When the last one who can walk has left the map, the battle ends: as a
--- withdrawal if at least half of them got away, and else as a defeat. No more reserves come on.
function M.withdraw()
  local b = battle()
  if b.leaving or strength("allied") == 0 then return false end
  b.leaving = { from = strength("allied"), off = 0, at = W.now() }
  return true
end
--- Takes somebody off the map alive: he got away.
function M.off(s)
  for _, p in ipairs(battle().people) do if p.id == s.id then p.off, p.kills = true, s.wh.kills end end
  W.groups.leave(s)
  -- Where the game itself puts those who are alive and not on the field.
  s.x, s.y, s.targetx, s.targety, s.dead, s.health = 10000, 10000, 10000, 10000, 1, 0
end
--- The same for a vehicle and whoever is aboard. How many that were.
function M.drive_off(v)
  local n = 0
  for _, s in ipairs({ v, unpack(W.vehicles.aboard(v)) }) do
    for _, p in ipairs(battle().people) do if p.id == s.id and not p.off then p.off, p.kills, n = true, s.wh.kills, n + 1 end end
  end
  W.vehicles.leave(v)
  return n
end
local function leave()
  local b = battle()
  for _, g in ipairs(W.groups.all("allied")) do
    local x, y = W.groups.centre(g)
    if x and not (g.order and g.order.x < EDGE and not g.order.attack) then W.groups.order(g, { x = 60, y = y, face = 180, run = true }) end
  end
  for _, p in ipairs(b.people) do
    local s = p.side == "allied" and not p.off and W.army.by_id(p.id)
    if s and W.army.fit(s) and s.x < EDGE then
      b.leaving.off = b.leaving.off + 1
      M.off(s)
    end
  end
  for i = #player.deployedVehicles, 1, -1 do
    local v = player.deployedVehicles[i]
    if v.faction == "allied" and v.x < EDGE and W.vehicles.unit(v) then
      b.leaving.off = b.leaving.off + M.drive_off(v)
    end
  end
end

-- Whether everybody who is left of a side is a creature that hears nobody, for LEADERLESS seconds by now. They only hide or bite what comes
-- close, and nobody could ever bring the battle to its end with them.
local function leaderless(side)
  local b = battle()
  b.wild = b.wild or {}
  local wild = W.army.all(side)[1] ~= nil and W.vehicles.count(side) == 0 and waiting(side) == 0
  for _, s in ipairs(wild and W.army.all(side) or {}) do if not (s.creature and s.creature.feral) then wild = false break end end
  b.wild[side] = wild and (b.wild[side] or 0) + 1 or 0
  return b.wild[side] >= LEADERLESS
end

local function check_end()
  local mine, theirs = leaderless("allied") and 0 or strength("allied"), leaderless("axis") and 0 or strength("axis")
  local away = battle().leaving
  -- A type of battle may see it another way when one side is gone.
  local gone = mine == 0 and (away or waiting("allied") == 0) and "allied" or theirs == 0 and waiting("axis") == 0 and "axis"
  local outcome, why = nil, nil
  if gone then outcome, why = W.missions.gone(gone) end
  if away and outcome ~= "win" then outcome = nil end
  -- Its rules may go on without anybody of yours, but not for ever.
  local b = battle()
  b.nobody = gone == "allied" and (b.nobody or 0) + 1 or 0
  if outcome == false and b.nobody < NOBODY then return end
  outcome = outcome or nil
  -- Somebody may be stuck. He isn't waited for any longer.
  if away and W.now() - away.at > LEAVES then mine = 0 end
  if away then away.over = mine == 0 end
  if outcome then M.finish(outcome, why)
  elseif away and mine == 0 then
    if away.off >= away.from * ORDERLY then M.finish("withdraw", "Your army has left the field in good order.")
    else M.finish("loss", "Too few of your people got away.") end
  elseif mine == 0 and (away or waiting("allied") == 0) then M.finish("loss", "Nobody in your army can fight any more.")
  elseif theirs == 0 and waiting("axis") == 0 then M.finish("win", "Nobody on the other side can fight any more.") end
end

-- What is remembered of it. ---------------------------------------------------------------------------------------------
local function known(s)
  for _, p in ipairs(battle().people) do if p.id == s.id then return p end end
end
local function a(name) return (name:match("^[AEIOUaeiou]") and "an " or "a ") .. name end

-- Most people bleed to death where they were shot down, and then the game knows of nobody.
W.on("soldier_down", function(s, by)
  local p = battle() and known(s)
  if p then p.hit = by and by.wh and by ~= s and W.muster.item(by.wh.unit) and by.wh.unit or nil end
end, OWNER)
W.on("soldier_dead", function(s, by, how)
  local b = battle()
  local p = b and known(s)
  if not p then return end
  local killer = by and by.wh and by ~= s and W.muster.item(by.wh.unit)
  p.x, p.y, p.kills = floor(s.x), floor(s.y), s.wh.kills
  local one = killer or p.hit and W.muster.item(p.hit)
  p.by = one and "was killed by " .. a(one.name) or "died of wounds"
  if p.side == "allied" then b.notes.last_fallen = { id = "last_fallen", name = p.name, unit = p.unit } end
  if not killer or by.faction == s.faction then return end
  if p.leads then
    b.notes["leader_" .. p.side] = { id = "leader_" .. p.side, name = by.name, unit = killer.id, other = p.name, other_unit = p.unit }
    by.wh.marks = by.wh.marks or {}
    by.wh.marks.leader = true
  end
  local far = sqrt((by.x - s.x) ^ 2 + (by.y - s.y) ^ 2)
  local best = b.notes.longest_shot
  if far > 200 and far < 5000 and how ~= "melee" and (not best or far > best.far) then
    b.notes.longest_shot = { id = "longest_shot", name = by.name, unit = killer.id, side = by.faction, far = far, metres = floor(far / 4) }
  end
end, OWNER)

QM.Events.on("vehicle_destroyed", function(v, by)
  local p = battle() and v.wh and known(v)
  if not p then return end
  local killer = by and by.wh and W.muster.item(by.wh.unit)
  p.x, p.y, p.kills, p.by = floor(v.wh.post.x), floor(v.wh.post.y), v.wh.kills, killer and "was destroyed by " .. a(killer.name) or "was destroyed"
end, OWNER)

-- While it runs. --------------------------------------------------------------------------------------------------------
local function running() return battle() and not W.state.result end
-- Each on its own: whatever fails in one, the battle still ends.
W.every(1, function()
  if not running() then return end
  if battle().leaving then leave() else next_reserve("allied") end
end, OWNER)
W.every(1, function() if running() then next_reserve("axis") end end, OWNER)
W.every(1, function() if running() then check_end() end end, OWNER)

-- Whoever is pushed off the map above or below, by a blow or by a crowd, comes back on it. Nobody can hit him out there.
local RIM = 24
W.every(1, function()
  if not running() then return end
  local high = QM.Camera.height()
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(W.army.all(side)) do
      if s.y < 0 or s.y > high then
        s.y = s.y < 0 and RIM or high - RIM
        s.targety = max(RIM, min(high - RIM, s.targety))
      end
    end
  end
end, OWNER)

local seen = false
--- For tests: everybody is seen, and the camera shows all who are on the field. Until the battle ends.
function M.view_all()
  seen = true
  local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(W.army.all(side)) do
      s.flagged = max(s.flagged, 5)
      x0, y0, x1, y1 = min(x0, s.x), min(y0, s.y), max(x1, s.x), max(y1, s.y)
    end
  end
  QM.Camera.configure({ zoom = { min = 0.1, max = 2, beyond = true } })
  QM.Camera.set_zoom(max(0.1, min(1, 1280 / (x1 - x0 + 300), 720 / (y1 - y0 + 200))))
  QM.Camera.look((x0 + x1) / 2, (y0 + y1) / 2)
end
W.every(2, function()
  for _, s in ipairs(seen and W.army.all("axis") or {}) do s.flagged = max(s.flagged, 5) end
end, OWNER)

-- The name the game gives to a hard fight, across the top of the screen. The star that goes with it is off as well, below.
W.every(0, function() if battle() then _G.majorTimer = 0 end end, OWNER)

-- What the game's Campaign brings. --------------------------------------------------------------------------------------
-- CUSTOM: planes, vehicles, stray shells, tips, medals, recruits for the dead and the bar at the top do nothing in a battle of ours.
-- QM checked: a game mode's `enemies`, `counter_attacks`, `far_edge`, `retreat` and `squad_lost` are used and don't reach these.
-- A helper could be: `extras = false` beside them.
local line, blank
W.on("ready", function()
  for _, name in ipairs({ "freeAir", "randomGermanAirStrike", "openWarfareCheck", "bcArtyCheck", "checkCue", "giveAward", "bcReplacement",
    "ribReplacement", "displayMiniMap", "roadCheck" }) do
    local game = _G[name]
    _G[name] = function(...)
      if battle() then return end
      return game(...)
    end
  end
  -- What makes the game's Germans better shots the longer a war lasts. Here both sides shoot as their units do.
  for _, name in ipairs({ "skillCreep", "combatCreep" }) do
    local game = _G[name]
    _G[name] = function() return battle() and 0 or game() end
  end
  -- CUSTOM: the game gives an enemy who strikes or is struck a skill of 30 and more, for good, and he shoots with it from then on.
  -- QM checked: melee_skill adds to a blow and doesn't keep this away. A helper could be: `[fixes]` of the game's own mistakes.
  -- And his friends stand in the way of his blows as of his shots, so that in a crowd one blow in a hundred lands.
  local blow = cqc
  local function clear() return 0 end
  _G.cqc = function(by, on)
    if not (battle() and by and on) then return blow(by, on) end
    local his, theirs, obstruction = by.skill, on.skill, checkObstruction
    _G.checkObstruction = clear
    local ok, err = pcall(blow, by, on)
    by.skill, on.skill, _G.checkObstruction = his, theirs, obstruction
    if not ok then error(err, 0) end
  end
end, OWNER)

W.on("battle_start", function(fresh)
  if not battle() then return end
  blank = blank or love.graphics.newImage(love.image.newImageData(1, 1))
  line, _G.missionLine = line or missionLine, blank          -- the game's start line and finish line
  player.dragTipTimer = 0
  if fresh then
    deploy()
    local b = start_box("allied")
    QM.Camera.look(b[3], (b[2] + b[4]) / 2)
  end
end, OWNER)
QM.Events.on("battle_end", function()
  if line then _G.missionLine, line = line, nil end
  seen = false
end, OWNER)

return M
