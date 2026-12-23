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
local HEAD_START = 8      -- seconds before the enemy moves
local RESERVES = 120      -- seconds until the first of those who were held back, and
local BETWEEN = 30        -- between two of them
local STEP = 46           -- pixels between two people as they are put down
local EDGE = 130          -- whoever withdraws and is this near his edge is away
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

-- A result stays in the profile until its mode has taken it, also when the game is closed in between.
local function deliver()
  local store = W.store("battle")
  local result = store.result
  if not result then return end
  local mode = modes[result.spec.mode]
  local ok, err = true, nil
  if mode and mode.done then ok, err = pcall(mode.done, result, result.spec) end
  if ok then store.result = nil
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
      elseif keys.home then keys.home()
      else menuPage = 1 end
    end,
  })
end

--- Says who gets the results of the specs with this mode: done(result, spec). It may open a page or start the next battle,
--- and otherwise the debrief opens. profile: a name of its own when its battle has to be able to wait beside others, with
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
      local free = not QM.Obstacles.at(x, y)[1]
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
      if (out[k].x - spots[i].x) ^ 2 + (out[k].y - spots[i].y) ^ 2 < (STEP * 1.2) ^ 2 then gone = true break end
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

-- A group on its spots, looking at the enemy.
local function put_down(side, e, spots)
  local own, men, b = W.side(side), {}, battle()
  for i, m in ipairs(members(e)) do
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
  if not men[1] then return nil end
  local control = W.armies[W.units[e.unit].army].control
  return W.groups.make(side, #men == 1 and "solo" or control == "synapse" and "brood" or control, men[1], men)
end

local function widest(e)
  local scale = 1
  for _, m in ipairs(members(e)) do scale = max(scale, W.units[m.unit].scale or 1) end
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
    if g then new[#new + 1] = g elseif not on then left[#left + 1] = e end
  end
  return left, new
end

-- Reserves and the cap. -------------------------------------------------------------------------------------------------
local function waiting(side)
  local n = 0
  for _, w in ipairs(battle().queue[side]) do n = n + W.muster.bodies({ w.entry }) end
  return n
end
--- How many more of a side may come on the field now: half the cap for each, and what the other one doesn't need.
function M.room(side)
  local cap, other = battle().spec.cap or CAP, W.other(side)
  return max(floor(cap / 2), cap - W.army.count(other) - waiting(other)) - W.army.count(side)
end

--- More people for a side. They come on as soon as the cap has room, over their own edge or in an area of the map (its name,
--- or { x0, y0, x1, y1 }), and those with `reserve` only after a while.
function M.reinforce(side, entries, from)
  local b, held = battle(), 0
  for _, e in ipairs(entries) do
    if not W.units[e.unit] then W.log("%s is left out of the battle: vehicles aren't there yet", e.unit)
    else
      local at = W.now()
      if e.reserve then
        at = at + RESERVES + held * BETWEEN
        held = held + 1
      end
      table.insert(b.queue[side], { entry = e, from = from, at = at })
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

-- The first in the queue whose time has come, if there is room for him.
local function next_reserve(side)
  local queue = battle().queue[side]
  for i, w in ipairs(queue) do
    if w.at <= W.now() then
      if W.muster.bodies({ w.entry }) > M.room(side) then return end
      local area = type(w.from) == "string" and places()[w.from]
      local box = area and box_of(area) or type(w.from) == "table" and w.from or edge_box(side)
      local left, new = line_up(side, { w.entry }, box)
      if left[1] then return end                        -- others still stand there
      table.remove(queue, i)
      if new[1] and not w.from then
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
      if w.at <= 0 and n <= left then now[#now + 1], left = w.entry, left - n else later[#later + 1] = w end
    end
    -- Groups in front, people on their own behind them.
    local order = {}
    for _, e in ipairs(now) do if W.muster.bodies({ e }) > 1 then order[#order + 1] = e end end
    for _, e in ipairs(now) do if W.muster.bodies({ e }) == 1 then order[#order + 1] = e end end
    local over = line_up(side, order, start_box(side))
    for i, e in ipairs(over) do table.insert(later, i, { entry = e, at = 0 }) end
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
  return W.muster.build(s.army, s.origin, s.points or spec.size, s.template or names[W.rng("template")(#names)], W.rng("force"),
    { vehicles = not W.vehicles and 0 or nil })
end

--- Starts the battle of a spec. False when it can't be, with a line in the log. A battle left in the same profile is lost.
function M.start(spec)
  if not QM.Maps.find(W.id(spec.map)) then
    W.log('there is no map "%s"', tostring(spec.map))
    return false
  end
  if not M.open(spec.mode) then return false end
  local was, sides = W.state, copy(spec.sides)
  sides.allied.force, sides.axis.force = nil, nil
  W.state = { seed = spec.seed, sides = sides, battle = { spec = copy(spec), queue = { allied = {}, axis = {} }, people = {}, notes = {} } }
  for _, side in ipairs({ "allied", "axis" }) do               -- in this order, or the same seed gives other forces
    if spec.sides[side].cards then W.log("the support cards of the side %s are left out: cards aren't there yet", side) end
    M.reinforce(side, copy(force_of(side, spec)))
  end
  local conditions = {}
  for i, id in ipairs(spec.conditions or {}) do conditions[i] = W.id(id) end
  if QM.Mode.start({ map = W.id(spec.map), seed = spec.seed, conditions = conditions }) then return true end
  W.state = was
  return false
end
--- Goes on with the battle that waits in the open profile.
function M.resume()
  W.ui.close()
  return QM.Mode.resume()
end
--- Seconds of battle since it began.
M.time = W.now

-- The end. --------------------------------------------------------------------------------------------------------------
local function result(outcome, why)
  local b = battle()
  local on, out = {}, { allied = {}, axis = {} }
  for _, s in ipairs(player.deployedTroops) do on[s.id] = s end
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
      if state ~= "wounded" then side.points_lost = side.points_lost + (W.units[p.unit].cost or 0) end
    end
    local s = on[p.id]
    list[#list + 1] = {
      unit = p.unit, name = p.name, roster = p.roster, side = p.side, state = state, kills = kills, by = p.by,
      where = p.x and { x = p.x, y = p.y } or nil, marks = s and s.wh and copy(s.wh.marks) or nil,
    }
  end
  for _, p in ipairs(b.people) do
    local s = on[p.id]
    local state
    if p.off then state = "fit"
    elseif p.by or not s or s.dead ~= 0 then state = "dead"
    elseif W.army.fit(s) then state = "fit"
    -- The field belongs to whoever is left on it, and he picks up his wounded. In good order you take yours with you.
    elseif p.side == "allied" and outcome ~= "loss" or p.side == "axis" and outcome ~= "win" then state = "wounded"
    else state = "missing" end
    add(p, state, s and s.wh and s.wh.kills or p.kills or 0)
  end
  for side, queue in pairs(b.queue) do
    for _, w in ipairs(queue) do
      for _, m in ipairs(members(w.entry)) do
        add({ unit = m.unit, name = m.name or W.units[m.unit].name, roster = m.roster, side = side }, "fit", 0)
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
  }
end

--- Ends the battle: "win", "loss" or "withdraw" for the player, and a sentence that says why.
function M.finish(outcome, why)
  if not battle() or W.state.result then return false end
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
  if b.leaving or W.army.count("allied") == 0 then return false end
  b.leaving = { from = W.army.count("allied"), off = 0 }
  return true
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
      p.off, p.kills, b.leaving.off = true, s.wh.kills, b.leaving.off + 1
      W.groups.leave(s)
      -- Where the game itself puts those who are alive and not on the field.
      s.x, s.y, s.targetx, s.targety, s.dead, s.health = 10000, 10000, 10000, 10000, 1, 0
    end
  end
end

local function check_end()
  local mine, theirs = W.army.count("allied"), W.army.count("axis")
  local away = battle().leaving
  if away and mine == 0 then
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
  if p then p.hit = by and by.wh and by ~= s and W.units[by.wh.unit] and by.wh.unit or nil end
end, OWNER)
W.on("soldier_dead", function(s, by, how)
  local b = battle()
  local p = b and known(s)
  if not p then return end
  local killer = by and by.wh and by ~= s and W.units[by.wh.unit]
  p.x, p.y, p.kills = floor(s.x), floor(s.y), s.wh.kills
  local one = killer or p.hit and W.units[p.hit]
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
    b.notes.longest_shot = { id = "longest_shot", name = by.name, unit = killer.id, far = far, metres = floor(far / 4) }
  end
end, OWNER)

-- While it runs. --------------------------------------------------------------------------------------------------------
--- A plain order for each group of a side: to the nearest enemy, and at him.
-- REPLACE: director.lua gives the orders once it is there, from what its side has seen.
function M.plain_orders(side)
  for _, g in ipairs(W.groups.all(side)) do
    local x, y = W.groups.centre(g)
    local near, best = nil, nil
    for _, e in ipairs(x and W.army.all(W.other(side)) or {}) do
      local d = (e.x - x) ^ 2 + (e.y - y) ^ 2
      if not best or d < best then near, best = e, d end
    end
    if near then
      local far, o = sqrt(best), g.order
      if far < 700 then
        -- Whoever gets nowhere from where he stands goes closer, and tries again from there.
        local since = o and (o.attack or o.closer) and o.since
        if not since or W.now() - since > (o.closer and 8 or 15) then
          local closer = since and o.attack
          if closer then o = { x = x + (near.x - x) * 0.7, y = y + (near.y - y) * 0.7, run = true } else o = { attack = near } end
          if W.groups.order(g, o) then g.order.since, g.order.closer = W.now(), closer and true or nil end
        end
      elseif not o or o.attack or (o.x - x) ^ 2 + (o.y - y) ^ 2 < 150 ^ 2 then
        local go = min(1, max(300, min(far - 450, 1200)) / far)
        W.groups.order(g, { x = x + (near.x - x) * go, y = y + (near.y - y) * go })
      end
    end
  end
end

local function running() return battle() and not W.state.result end
W.every(1, function()
  if not running() then return end
  if battle().leaving then leave() else next_reserve("allied") end
  next_reserve("axis")
  check_end()
end, OWNER)
W.every(2, function() if running() and W.now() > HEAD_START then M.plain_orders("axis") end end, OWNER)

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
