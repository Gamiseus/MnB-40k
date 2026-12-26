-- The battle conditions that a table can't carry, which ones a battle can have, and drawing three for it.
-- What each does is in lua/conditions/, a file for each kind of work. What they share is at the end here, in W.conditions.kit.
local W = MnB40k
local A, G = W.army, W.groups
local M = {}
local K = {}                           -- what the conditions share, see below
M.kit = K
local MOD, OWNER = "mud_and_blood_40000", W.id("conditions")
local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt
local ROWS = W.data("conditions")
local SLOTS = { "situation", "forces", "ground" }        -- the order they are drawn in
local AGAIN = 5                                          -- battles before one can come up again

local defs = {}
local active = {}                      -- in this battle: { def, c = what it remembers, left = seconds to its next tick }

--- Says what a condition does beyond its table. Everything may be left out, and every function gets `c`, a table that is
--- saved with the battle (plain data only), as its first argument.
--- Before the battle:
---   points = { allied = 1.5, axis = 2 }     what a side may bring, times this
---   prices = { [unit] = points }              what somebody of yours costs in this battle in place of the usual
---   plan(forces, spec)                      changes both sides' entries: forces.allied, forces.axis. No `c` here. An entry may
---                                           say `at` (a second of the battle) and `from` (W.battle.box says what)
---   fits(spec)                              false when a battle can't have it, beyond what the design's row says
--- In it:
---   start(c)                                once, when both sides stand on the field
---   enter(c)                                before that, and again when a saved battle goes on: caches, and what isn't saved
---   tick(c, dt), every = 1                  in battle time. every = 0: each frame
---   on_group_in(c, g, entry), on_soldier_in(c, s), on_soldier_down(c, s, by), on_soldier_dead(c, s, by, how),
---   on_soldier_left(c, s), on_zone_taken(c, zone, side, from), on_card_played(c, side, card, x, y),
---   on_soldier_fired(c, s, target) (also for a vehicle), on_explosion(c, x, y)
---   stop(c, result)                         the battle is over or left: put back what isn't the battle's own
--- Asked while it runs:
---   hold(c, s)                              the name of a buff this soldier has now, or nil. About once a second
---   blind(c, from, to)                      true when `from` can't see `to`. Vehicles look too
---   aim(c, s, target)                       his skill for this shot, times this. false: he doesn't shoot yet (a vehicle does)
---   reach(c, weapon)                        how far a vehicle's gun gets, times this
---   exact = true                            shells land where they are aimed
---   told(c, g, o)                           a group is given an order. false: it doesn't hear it. A number: in so many seconds
---   on_ordered(c, s, id, heard)             somebody of the Guard has given an Order
---   goals(c, side, goal)                    more for the machine to see to: goal({ ... }), as in W.goals
---   hurt(c, s, amount, source)              another amount, after armour
---   dark(c)                                 0 for day to 1 for the game's night
---   ground(c, x0, y0, x1, y1), sky(c), lights(c), screen(c, w, h)       drawing: under the soldiers, over roofs, over the night
function W.condition(id, def)
  def.id = id
  defs[id] = def
end

-- Which ones there are. -------------------------------------------------------------------------------------------------
--- Whether everything its text promises happens, so that it may be drawn or picked. design/effects/ says so.
function M.may(id)
  local row = ROWS[id]
  return row ~= nil and not row.no_effect and not row.part
end

local function has(list, id)
  for _, v in ipairs(list or {}) do if v == id then return true end end
  return false
end

--- Whether a battle can have it: its armies, its place, map, type and size. Not whether two of them go together.
--- A battle that isn't in a place can have those of every place.
function M.fits(id, spec)
  local row, def = ROWS[id], defs[id]
  if not M.may(id) then return false end
  local ours, theirs = spec.sides.allied.army, spec.sides.axis.army
  if has(row.never_for, ours) or has(row.never_against, theirs) then return false end
  local place = spec.place or row.place or row.places and row.places[1]
  local offer = { map = spec.map, type = spec.type, place = place, against = "one" }
  if not W.campaign.allowed({ sides = { you = { army = ours } } }, row, offer, { enemy = theirs }) then return false end
  return not (def and def.fits) or def.fits(spec) ~= false
end

--- Draws one for each slot that has none yet: { { id, why }, ... } with the ground first. opts: have = { ids that are fixed },
--- rng = function(n), war = true when those from an earlier battle can come up too.
function M.draw(spec, opts)
  opts = opts or {}
  local store, rng = W.store("conditions"), opts.rng or love.math.random
  local tags, by = {}, {}
  for _, id in ipairs(opts.have or {}) do by[ROWS[id].slot], tags[ROWS[id].tag] = id, true end
  for _, slot in ipairs(SLOTS) do
    local fresh, any = {}, {}
    for id, row in pairs(by[slot] and {} or ROWS) do
      if row.slot == slot and not tags[row.tag] and (row.pool ~= "war" or opts.war) and M.fits(id, spec) then
        any[#any + 1] = id
        local last = store.last and store.last[id]
        if not last or store.battles - last >= AGAIN then fresh[#fresh + 1] = id end
      end
    end
    local list = fresh[1] and fresh or any
    table.sort(list)
    if list[1] then
      by[slot] = list[rng(#list)]
      tags[ROWS[by[slot]].tag] = true
    end
  end
  local out = {}
  for _, slot in ipairs({ "ground", "situation", "forces" }) do
    if by[slot] then out[#out + 1] = { id = by[slot], why = ROWS[by[slot]].why } end
  end
  return out
end

-- Before the battle. ----------------------------------------------------------------------------------------------------
--- What a side may bring to a battle with these conditions. Whoever makes a force asks this.
function M.points(spec, side)
  local n = spec.sides[side].points or spec.size
  for _, id in ipairs(spec.conditions or {}) do
    local times = defs[id] and defs[id].points and defs[id].points[side]
    n = n * (times or 1)
  end
  return floor(n + 0.5)
end

--- What costs the player something else than usual with these conditions: { [unit] = points }, for the limits of W.muster.
function M.prices(ids)
  local out = {}
  for _, id in ipairs(ids or {}) do for unit, n in pairs(defs[id] and defs[id].prices or {}) do out[unit] = n end end
  return out
end

--- battle.lua: changes both forces before anybody is put down. A force that was picked without the points in mind is made to
--- fit: the last groups stay behind, or more come along.
function M.plan(spec, forces)
  for _, side in ipairs({ "allied", "axis" }) do
    local s, force = spec.sides[side], forces[side]
    local usual, now = s.points or spec.size, M.points(spec, side)
    local function worth() return W.muster.points(force, s.origin) end
    if s.force and now < usual then
      while #force > 1 and worth() > now do table.remove(force) end
    elseif s.force and now > usual and worth() <= usual then
      for _, e in ipairs(M.kit.force(side, now - usual, "conditions")) do force[#force + 1] = e end
    end
  end
  -- Who comes before when and where.
  for _, slot in ipairs({ "forces", "situation", "ground" }) do
    for _, id in ipairs(spec.conditions or {}) do
      if ROWS[id].slot == slot and defs[id] and defs[id].plan then defs[id].plan(forces, spec) end
    end
  end
end

-- While it runs. --------------------------------------------------------------------------------------------------------
-- One that fails is out for the rest of the battle, with a line in the log.
local function call(a, key, ...)
  local ok, answer = pcall(a.def[key], a.c, ...)
  if ok then return answer end
  W.log("error: the condition %s failed in %s and is left out: %s", a.def.id, key, answer)
  -- What it has changed for everybody it still puts back.
  a.def, a.off = { stop = key ~= "stop" and a.def.stop or nil }, true
end
local function each(key, ...)
  for i = 1, #active do if active[i].def[key] then call(active[i], key, ...) end end
end
local function wanted_by(id)
  for i = 1, #active do if active[i].def.id == id then return true end end
  return false
end
local function wanted(key)
  for i = 1, #active do if active[i].def[key] then return true end end
  return false
end

--- The rules a mode has given this battle (W.condition of spec.data.rules) and what they remember, or nil.
function M.rules()
  local data = W.state.battle and W.state.battle.spec.data
  local def = data and data.rules and defs[data.rules]
  if def then return def, W.state.conditions and W.state.conditions[def.id] end
end
local function begin()
  active = {}
  local all = W.state.conditions or {}
  W.state.conditions = all
  for _, e in ipairs(QM.Conditions.drawn()) do
    local id = tostring(e.id):match("^" .. MOD .. ":(.+)$")
    if id and defs[id] then
      all[id] = all[id] or {}
      active[#active + 1] = { def = defs[id], c = all[id], left = defs[id].every or 0 }
    end
  end
  -- What is special about a battle of a mode, spec.data.rules, works like a condition that nobody draws.
  local rules = M.rules()
  if rules then
    all[rules.id] = all[rules.id] or {}
    active[#active + 1] = { def = rules, c = all[rules.id], left = rules.every or 0 }
  end
end
local waiting = {}                     -- orders that take their time: by group { g, o, at }
local function finish(result)
  each("stop", result)
  active, waiting = {}, {}
end

-- For a mode whose conditions change while a battle runs: those that don't need the start of one.
local AT_START = { "plan", "points", "start", "prices" }
local BY_THE_CLOCK = {                 -- what they do has its minute of the battle
  red_dawn = true, relief_for_one = true, assembly_complete = true, vox_blackout = true, their_supplies_burn = true, against_the_clock = true, two_at_once = true,
  proppa_rules = true, gorged = true,
}
--- Whether a condition can begin in the middle of a battle.
function M.midway(id)
  if not M.may(id) or ROWS[id].pool == "war" or BY_THE_CLOCK[id] then return false end
  for _, key in ipairs(AT_START) do if defs[id] and defs[id][key] then return false end end
  local def = QM.Conditions.get(W.id(id))
  return def ~= nil and not (def.loot or def.ordnance or def.place or def.objective or def.on_start)
end
-- CUSTOM: other conditions while the battle runs. QM checked: QM.Conditions draws them before a battle only, and hold() gives what
-- the numbers in player.bc say, which is asked again after every load. A helper could be: QM.Conditions.set({ ids }) in a battle.
--- This battle has these conditions from now on, three at most. Give only those that M.midway allows.
function M.change(ids)
  finish()
  for i = 1, 3 do player.bc[i] = { id = ids[i] and QM.Conditions.number(W.id(ids[i])) or 0 } end
  QM.Conditions.release()
  player.bcModNight = 0                 -- a flag isn't taken back by itself: the ones that need the night set it again
  QM.Conditions.refresh()
  QM.Conditions.hold()
  local keep = {}
  for _, id in ipairs(ids) do keep[id] = true end
  if M.rules() then keep[M.rules().id] = true end
  for id in pairs(W.state.conditions or {}) do if not keep[id] then W.state.conditions[id] = nil end end
  begin()
  each("enter")
end

--- guard.lua's Orders: conditions/command.lua says when one has been given.
function M.ordered(s, id, heard) each("on_ordered", s, id, heard) end

--- What a condition of this battle remembers, or nil when the battle hasn't got it.
function M.state(id) return W.state.conditions and W.state.conditions[id] end

-- This file is read before battle.lua, so the conditions are there when the first one is put on the field.
W.on("battle_start", function(fresh)
  finish()
  begin()
  each("enter")
  if not fresh or not W.state.battle then return end
  local store = W.store("conditions")
  store.battles, store.last = (store.battles or 0) + 1, store.last or {}
  for _, id in ipairs(W.state.battle.spec.conditions or {}) do store.last[id] = store.battles end
end, OWNER)
W.on("battle_over", finish, OWNER)
QM.Events.on("battle_end", finish, OWNER)

local DARKEST = 0.7                    -- of the game's night: any darker, and nobody sees his own people
local night = false
W.every(0, function(dt)
  for i = 1, #active do
    local a = active[i]
    if not a then return end               -- the one before has ended the battle
    if not a.c.on then
      a.c.on = true
      if a.def.start then call(a, "start") end
    end
    a.left = a.left - dt
    if a.left <= 0 and a.def.tick then
      local every = a.def.every or 0
      call(a, "tick", max(dt, every - a.left))
      a.left = max(0, a.left + every)
    end
  end
  local dark
  for i = 1, #active do if active[i].def.dark then dark = max(dark or 0, call(active[i], "dark") or 0) end end
  -- A type of battle that is fought at night, from missions.lua: not as black as it can be, or nobody sees his own people. With `shaded` it draws that itself.
  local at_night = M.night and M.night()
  if dark or at_night then
    local look = max(DARKEST * (dark or 0), 0.5 * (at_night or 0))
    QM.Conditions.darkness = at_night and M.shaded and 0 or look > 0 and look or nil
    player.bcModNight = max(dark or 0, at_night or 0) > 0.5 and 1 or 0
    night = true
  elseif night then night, QM.Conditions.darkness = false, nil end
end, OWNER)

W.on("group_in", function(group, e)
  group.tag = e.tag
  -- Broods change their groups, so each of them knows it too.
  for _, s in ipairs(e.tag and G.men(group) or {}) do s.wh.condition = e.tag end
  each("on_group_in", group, e)
end, OWNER)
for _, name in ipairs({ "soldier_in", "soldier_down", "soldier_dead", "soldier_left", "zone_taken", "card_played" }) do
  W.on(name, function(...) each("on_" .. name, ...) end, OWNER)
end
QM.Events.on("soldier_fired", function(s, target) if target then each("on_soldier_fired", s, target) end end, OWNER)
W.on("vehicle_fired", function(v, target) each("on_soldier_fired", v, target) end, OWNER)
--- For a vehicle's gun: how good its aim is now, times the usual, and whether shells land just where they are aimed.
function M.aim(v, target)
  local times, exact = 1, false
  for i = 1, #active do
    times = times * (active[i].def.aim and call(active[i], "aim", v, target) or 1)
    exact = exact or active[i].def.exact == true
  end
  return times, exact
end
--- And how far it gets.
function M.reach(weapon)
  local times = 1
  for i = 1, #active do times = times * (active[i].def.reach and call(active[i], "reach", weapon) or 1) end
  return times
end
QM.Events.on("explosion", function(_, x, y) if type(x) == "number" then each("on_explosion", x, y) end end, OWNER)
QM.Damage.on(function(s, amount, source)
  for i = 1, #active do
    if active[i].def.hurt then amount = call(active[i], "hurt", s, amount, source) or amount end
  end
  return amount
end, OWNER)
QM.Buffs.hold_with(function(s, out)
  for i = 1, #active do
    local buff = active[i].def.hold and s.wh and call(active[i], "hold", s)
    if buff then out[W.id(buff)] = true end
  end
end)

W.on("ready", function()
  -- CUSTOM: more than three conditions in one battle, spec.data.six. QM checked: a battle has three places for them (player.bc), and
  -- everything else asks QM.Conditions.drawn. A helper could be: a mode's battle with more than three `conditions`.
  local drawn = QM.Conditions.drawn
  function QM.Conditions.drawn()
    local out = drawn()
    local data = W.state.battle and W.state.battle.spec.data
    for i = 4, data and data.six and #data.six or 0 do
      local n = QM.Conditions.number(W.id(data.six[i]))
      if n then out[#out + 1] = { id = W.id(data.six[i]), number = n, def = QM.Conditions.byNumber[n], at = i } end
    end
    return out
  end
  -- CUSTOM: who can see whom, for a time or a place. QM checked: detect_bonus goes to a whole side or a buff, and the game sees
  -- whoever has fired from 1,280 pixels whatever it says. A helper could be: QM.AI.blind(fn(from, to), owner).
  for _, name in ipairs({ "los2", "los3" }) do
    local see = _G[name]
    _G[name] = function(from, to, ...)
      if K.asleep(from) then return false end
      for i = 1, #active do
        if active[i].def.blind and call(active[i], "blind", from, to) then return false end
      end
      return see(from, to, ...)
    end
  end
  -- CUSTOM: how well he shoots at this one. QM checked: skill_bonus is for every shot. A helper could be: QM.Weapons.aim(fn(s, target), owner).
  for _, name in ipairs({ "weaponFiring", "weaponFiring2" }) do
    local fire = _G[name]
    _G[name] = function(i, ...)
      local s = player.deployedTroops[i]
      local target = s and wanted("aim") and A.by_id(s.targetPointer)
      if not target then return fire(i, ...) end
      local times = 1
      for k = 1, #active do
        local one = active[k].def.aim and call(active[k], "aim", s, target)
        if one == false then return end
        times = times * (one or 1)
      end
      local skill = s.skill
      local less = skill * times
      s.skill = less
      fire(i, ...)
      if s.skill == less then s.skill = skill end
    end
  end
  -- Beside what the type of battle asks of a side. A type that asks for nothing right now is left alone.
  local goals = W.goals
  function W.goals(side)
    local out = goals(side)
    if out[1] or not W.state.mission then each("goals", side, function(goal) out[#out + 1] = goal end) end
    return out
  end
  -- Somebody who sleeps, or has been put where he is by a condition, doesn't do what he is told.
  local order = G.order
  function G.order(g, o)
    if (g.still or 0) > W.now() then return false end
    for i = 1, K.at_once and 0 or #active do
      local after = active[i].def.told and call(active[i], "told", g, o)
      if after == false then return false end
      if after then
        -- One that changes its mind meanwhile goes to the new spot, at the old time.
        waiting[g.id] = { g = g, o = o, at = waiting[g.id] and waiting[g.id].at or W.now() + after }
        return true
      end
    end
    return order(g, o)
  end
  W.every(0.1, function()
    for id, w in pairs(waiting) do
      if W.now() >= w.at then
        waiting[id] = nil
        if G.get(id) == w.g then K.order(w.g, w.o) end
      end
    end
  end, OWNER)

  local function draw(key) return function(...)
    each(key, ...)
    love.graphics.setColor(1, 1, 1)
  end end
  QM.Draw.take("decals", function(list, _, _, pass)
    pass(list)
    if not wanted("ground") then return end
    local x0, y0 = QM.Camera.to_map(0, 0)
    local x1, y1 = QM.Camera.to_map(1280, 720)
    each("ground", x0, y0, x1, y1)
    love.graphics.setColor(1, 1, 1)
  end, OWNER)
  QM.Draw.at("sky", draw("sky"), OWNER)
  QM.Draw.at("lights", draw("lights"), OWNER)
  QM.Camera.on_screen(draw("screen"), OWNER)
end, OWNER)

-- What they share. ------------------------------------------------------------------------------------------------------
local g = love.graphics
K.rng = W.rng("conditions")
K.SIDES = { "allied", "axis" }
K.has = has
function K.apart(a, x, y) return sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
function K.tell(text) anounceStuff(text) end
function K.either(n) return (K.rng() * 2 - 1) * n end
function K.on_map(y) return max(24, min(QM.Camera.height() - 24, y)) end
--- One of a list, by the battle's own chance.
function K.any(list) return list[1] and list[K.rng(#list)] end
--- A buff of the conditions, for hold and QM.Buffs.
function K.buff(name, keys)
  keys.name = keys.name or name
  QM.Buffs.define(W.id(name), keys)
  return name
end

--- A place of the map by its name: { x, y, box }.
function K.place(name)
  for _, a in ipairs(QM.Maps.areas("place")) do
    if a.name == name then
      local b = a.box or { a.x - a.r, a.y - a.r, a.x + a.r, a.y + a.r }
      return { x = (b[1] + b[3]) / 2, y = (b[2] + b[4]) / 2, box = b }
    end
  end
  -- A map of the game's has no names: the middle of it, then.
  local x, y = player.endLine / 2, QM.Camera.height() / 2
  return { x = x, y = y, box = { x - 300, y - 200, x + 300, y + 200 } }
end
function K.start_of(side) return K.place(side == "allied" and "attacker_start" or "defender_start") end
--- Where somebody can stand, by chance, between two shares of the map's length. r: something this wide is to stand there, so it
--- looks for the place with the least in its way. y0, y1: between these, usually wherever the hands leave the map to be seen.
-- How much of the square of r round a spot something stands on, houses above all.
local function in_the_way(built, x, y, r)
  local n = 0
  for _, o in ipairs(built) do
    local b = o[1]
    local w, h = min(x + r, b[3]) - max(x - r, b[1]), min(y + r, b[4]) - max(y - r, b[2])
    if o[2] ~= "road" and o[3].name ~= "crater" and w > 0 and h > 0 then n = n + (o[2] == "building" and 10 or 2) * w * h / (r * r) end
  end
  return n
end
function K.spot(from, to, r, y0, y1)
  y0, y1 = y0 or 100, y1 or QM.Camera.height() - 210
  local built = r and QM.Map.occupied() or {}
  local bx, by, least
  for i = 1, r and 60 or 30 do
    local x, y = player.endLine * (from + (to - from) * K.rng()), K.on_map(y0 + K.rng() * (y1 - y0))
    local n = ((QM.Obstacles.at(x, y)[1] or QM.Map.in_building(x, y)) and 100 or 0) + in_the_way(built, x, y, r)
    if not least or n < least then bx, by, least = x, y, n end
    if n < 0.05 then break end
  end
  return bx, by
end
--- The middle of the map for something this wide to stand on: beside the mark that the type of battle has there, where it is clearest.
function K.in_the_middle(r)
  local at, built, marked = K.place("objective_b"), QM.Map.occupied(), false
  for _, z in ipairs(W.state.mission and W.state.mission.zones or {}) do marked = marked or K.apart(z, at.x, at.y) < 70 end
  local bx, by, least
  for _, dy in ipairs(marked and { 150, -150 } or { 0, 150, -150 }) do
    for k = 0, 6 do
      local x, y = at.x + math.ceil(k / 2) * 60 * (k % 2 == 0 and 1 or -1), at.y + dy
      local n = in_the_way(built, x, y, r or 40) + (QM.Obstacles.at(x, y)[1] and 100 or 0) + k * 0.1
      if y > 150 and y < QM.Camera.height() - 180 and (not least or n < least) then bx, by, least = x, y, n end
    end
  end
  return K.free(bx or at.x, by or at.y)
end
--- Takes away what stands in a box of the map, but for roads.
function K.make_way(box)
  for _, o in ipairs(QM.Map.occupied()) do
    local b = o[1]
    if o[2] ~= "road" and b[3] > box[1] and b[1] < box[3] and b[4] > box[2] and b[2] < box[4] then QM.Map.remove(o[3]) end
  end
end
--- Near a share of the map's length, where the fewest houses stand in the way of something so wide from the top to the bottom.
function K.lane(share, half)
  local best, least
  for k = 0, 12 do
    local x, n = player.endLine * share + math.ceil(k / 2) * 60 * (k % 2 == 0 and 1 or -1), k * 0.01
    for _, o in ipairs(QM.Map.occupied()) do
      if o[2] == "building" and o[1][3] > x - half and o[1][1] < x + half then n = n + 1 end
    end
    if not least or n < least then best, least = x, n end
  end
  return best
end
--- A box round a spot with room for so many.
function K.box(x, y, n)
  local r = 110 + 34 * sqrt(n or 9)
  local cy = max(r + 10, min(QM.Camera.height() - r - 10, y))
  return { x - r, cy - r, x + r, cy + r }
end
--- The middle of a side, and how far back and forward it stands, or nil when nobody does.
function K.middle(side)
  local list = A.all(side)
  local x, y, x0, x1 = 0, 0, 1e9, -1e9
  for _, s in ipairs(list) do x, y, x0, x1 = x + s.x, y + s.y, min(x0, s.x), max(x1, s.x) end
  if list[1] then return x / #list, y / #list, x0, x1 end
end

--- The leader who is worth most on a side.
function K.leader(side)
  local best, cost
  for _, group in ipairs(G.all(side)) do
    local s = group.leader and A.by_id(group.leader)
    local unit = s and A.fit(s) and A.unit(s)
    local n = unit and (unit.cost or 100) + (#group.members > 1 and 5 or 0)
    if n and (not cost or n > cost) then best, cost = s, n end
  end
  return best
end

--- A legal force of a side's army worth so many points. opts as for W.muster.build.
function K.force(side, points, name, opts)
  local s = W.side(side)
  local names = {}
  for id in pairs(W.armies[s.army].muster.templates) do names[#names + 1] = id end
  table.sort(names)
  local rng = W.rng(name)
  return W.muster.build(s.army, s.origin, max(40, points), names[rng(#names)], rng, opts or {})
end

--- Groups that come into the battle, as soon as the cap has room: the entries of a spec, at a box, an area's name or the
--- side's own edge. They go before the reserves. `tag` is on the group when on_group_in hears of it.
function K.arrive(side, entries, from, tag, after)
  local queue = W.state.battle and W.state.battle.queue[side]
  if not queue then return end
  for i, e in ipairs(entries) do
    e.tag = tag
    table.insert(queue, i, { entry = e, from = from, at = W.now() + (after or 0) })
  end
end
--- Behind a side's lines: a box between its edge and the last of its people.
function K.behind(side, n)
  local _, y, x0, x1 = K.middle(side)
  if not y then return K.box(side == "allied" and 460 or player.endLine - 300, QM.Camera.height() / 2, n) end
  local x = side == "allied" and max(430, x0 - 350) or min(player.endLine - 150, x1 + 350)
  return K.box(x, y, n)
end

--- Lets a side see somebody of the other for so many seconds. What the machine has been shown stands in soldier.wh.shown.
function K.show(side, s, seconds)
  s.flagged = max(s.flagged or 0, seconds)
  if s.wh then s.wh.shown = W.now() + seconds end
end
function K.show_all(side, list, seconds) for _, s in ipairs(list) do K.show(side, s, seconds) end end

--- The machine's groups that are nearest to a spot go and look: n of them, or all.
function K.alarm(side, x, y, n)
  local list = {}
  for _, group in ipairs(G.all(side)) do
    local gx, gy = G.centre(group)
    if gx then list[#list + 1] = { group = group, d = K.apart({ x = gx, y = gy }, x, y) } end
  end
  table.sort(list, function(a, b) return a.d < b.d end)
  for i = 1, side == "axis" and min(n or #list, #list) or 0 do
    local group = list[i].group
    if group.sleeps then K.wake(group) end
    if list[i].d > 600 and (group.still or 0) <= W.now() then
      G.order(group, { x = x, y = y })
      K.keep(group, 10)
    end
  end
end

-- Roofs, and wrecks, looked for every few seconds: { box } and { x, y }.
local HULK, LOOK = 95, 4
local cover = {}
local function shelters()
  if cover.of == player.deco and W.now() >= cover.at and W.now() - cover.at < LOOK then return cover end
  cover = { of = player.deco, at = W.now(), roofs = {}, hulks = {} }
  for _, o in ipairs(QM.Map.occupied()) do if o[2] == "building" then table.insert(cover.roofs, o[1]) end end
  for _, d in ipairs(player.deco) do if d.name:sub(-5) == "_husk" then table.insert(cover.hulks, d) end end
  for _, o in ipairs(player.placeables) do if o.qmObject == "tanker" then table.insert(cover.hulks, o) end end
  return cover
end
--- Under a roof or beside a vehicle or a wreck he is out of the rain, the sun and the light.
function K.in_the_open(s)
  local at, x, y = shelters(), s.x, s.y
  for _, b in ipairs(at.roofs) do if x > b[1] and x < b[3] and y > b[2] and y < b[4] then return false end end
  for _, d in ipairs(at.hulks) do if K.apart(d, x, y) < HULK then return false end end
  for _, v in ipairs(player.deployedVehicles) do if K.apart(v, x, y) < HULK then return false end end
  return insideBunker2(x, y) ~= true
end

-- What comes and goes. phase = { at, seconds, every }: from second `at` for `seconds`, and again after `every`.
local FADE = 3
--- How much of it there is now, 0 to 1 with soft edges, and the seconds until it starts or ends.
function K.level(phase, now)
  local t = (now or W.now()) - phase.at
  if t < 0 then return 0, -t end
  if phase.every then t = t % phase.every end
  local left = phase.seconds - t
  if left <= 0 then return 0, phase.every and phase.every - t end
  return min(1, t / FADE, left / FADE), left
end
--- A condition made of phases: dark = 0 to 1 at its height, sees = how far everybody still sees, as a share of the usual,
--- buff = what everybody has meanwhile, look = weather over the screen. More keys of W.condition go in as they are.
function K.phases(phase, more)
  local def = more or {}
  if phase.dark then def.dark = function() return K.level(phase) * phase.dark end end
  if phase.buff then def.hold = function() return K.level(phase) > 0.5 and phase.buff or nil end end
  if phase.sees then
    local other = def.blind
    def.blind = function(c, from, to)
      if K.level(phase) > 0.5 and K.apart(from, to.x, to.y) > K.sight(from) * phase.sees then return true end
      return other and other(c, from, to)
    end
  end
  if phase.look then def.screen = function(_, w, h) K.weather(phase.look, K.level(phase), w, h) end end
  return def
end
--- How far he sees by day.
function K.sight(s) return (s.detectRange or 1000) * (1 + (s.detectBonus or 0) / 100) end

--- Specks over the screen that drift with the wind: { n, size, vx, vy, color, long, veil }. veil: how much of the color lies
--- over everything.
function K.weather(look, k, w, h)
  if k <= 0 then return end
  local c, t = look.color, W.now()
  if look.veil then
    g.setColor(c[1], c[2], c[3], look.veil * k)
    g.rectangle("fill", 0, 0, w, h)
  end
  g.setLineWidth(look.size or 2)
  for i = 1, look.n or 0 do
    local a, b = i * 0.618 % 1, i * 0.7548 % 1
    local quick = 0.6 + 0.8 * (i * 0.377 % 1)
    local x = (a * (w + 80) + t * look.vx * quick - player.screenx * 0.6) % (w + 80) - 40
    local y = (b * (h + 80) + t * look.vy * quick + 14 * math.sin(t + i) - player.screeny * 0.6) % (h + 80) - 40
    g.setColor(c[1], c[2], c[3], k * (0.35 + 0.5 * a))
    if look.long then g.line(x, y, x + look.vx * look.long * quick, y + look.vy * look.long * quick)
    else g.circle("fill", x, y, (look.size or 2) * quick) end
  end
end

--- A line at the top of the screen: what is coming, and in how long.
function K.clock(text, seconds, w)
  local line = ("%s %d:%02d"):format(text, floor(seconds / 60), floor(seconds % 60))
  g.setFont(QM.UI.font(18))
  g.setColor(0, 0, 0)
  g.printf(line, 1, 57, w, "center")
  g.setColor(1, 0.85, 0.35)
  g.printf(line, 0, 56, w, "center")
end

local soft
--- A light on the ground, brightest in the middle.
function K.glow(x, y, r, red, green, blue, alpha)
  if not soft then
    local data = love.image.newImageData(64, 64)
    data:mapPixel(function(px, py) return 1, 1, 1, max(0, 1 - sqrt((px - 31.5) ^ 2 + (py - 31.5) ^ 2) / 32) end)
    soft = g.newImage(data)
  end
  g.setColor(red, green, blue, alpha or 1)
  g.draw(soft, x, y, 0, r / 32, r / 32, 32, 32)
end
local canvas
--- Shade over parts of the map with lights in it: shades() fills what is dark in the color it finds, lights() draws K.glow.
function K.shade(shades, lights)
  local was = g.getCanvas()
  local w, h
  if was then w, h = was:getDimensions() else w, h = g.getDimensions() end
  if not canvas or canvas:getWidth() ~= w or canvas:getHeight() ~= h then canvas = g.newCanvas(w, h) end
  g.setCanvas(canvas)
  g.clear(1, 1, 1, 1)
  g.setColor(0.32, 0.32, 0.45)
  shades()
  g.setBlendMode("add")
  if lights then lights() end
  g.setCanvas(was)
  g.push()
  g.origin()
  g.setColor(1, 1, 1)
  g.setBlendMode("multiply", "premultiplied")
  g.draw(canvas)
  g.setBlendMode("alpha")
  g.pop()
end

-- Nobody of ours runs for long: whoever has walked for `seconds` without a rest goes at two thirds of his pace until he has
-- stood still for five. 0: nobody ever runs.
K.buff("out_of_breath", { name = "Out of breath", move_bonus = -35 })
local REST = 5
--- The keys of a condition in which nobody of a side, or of both, runs longer than that. who(s): only some.
function K.no_run(seconds, who)
  local gone = {}                       -- by soldier: how long he has been on his way, and how long he has stood
  return {
    every = 0.5,
    tick = function(c, dt)
      for _, side in ipairs(K.SIDES) do
        for _, s in ipairs(A.all(side)) do
          local t = gone[s.id] or { way = 0, rest = 0 }
          gone[s.id] = t
          if s.moving == 1 then t.way, t.rest = t.way + dt, 0
          else
            t.rest = t.rest + dt
            if t.rest >= REST then t.way = 0 end
          end
        end
      end
    end,
    hold = function(_, s)
      local t = gone[s.id]
      if (seconds == 0 or t and t.way >= seconds) and (not who or who(s)) then return "out_of_breath" end
    end,
  }
end

-- Groups that a condition leads. ------------------------------------------------------------------------------------------
--- The groups on the field that came with an entry of this tag.
function K.tagged(tag)
  local out = {}
  for _, group in ipairs(G.all()) do if group.tag == tag then out[#out + 1] = group end end
  return out
end
--- Everybody fit who came with it, whatever group he is in now.
function K.men(tag)
  local out = {}
  for _, side in ipairs(K.SIDES) do for _, s in ipairs(A.all(side)) do if s.wh.condition == tag then out[#out + 1] = s end end end
  return out
end
--- Nobody but a condition moves this group for so many seconds, or for good. It still shoots.
function K.keep(group, seconds) group.still = W.now() + (seconds or 1e9) end
--- An order that a kept group follows too.
function K.order(group, o)
  local still, was = group.still, K.at_once
  group.still, K.at_once = nil, true
  local done = G.order(group, o)
  group.still, K.at_once = still, was
  return done
end
--- Draws the orders of a side that are still on their way.
function K.waiting(side)
  for _, w in pairs(waiting) do
    local x, y = G.centre(w.g)
    local to = w.o.attack or w.o
    if w.g.side == side and x and to.x then
      g.setColor(1, side == "allied" and 0.85 or 0.45, 0.3, 0.75)
      g.setLineWidth(3)
      local a, d = math.atan2(to.y - y, to.x - x), K.apart(to, x, y)
      for i = 0, d - 20, 40 do g.line(x + math.cos(a) * i, y + math.sin(a) * i, x + math.cos(a) * (i + 22), y + math.sin(a) * (i + 22)) end
      g.circle("line", to.x, to.y, 30)
      g.setFont(QM.UI.font(18))
      g.printf(tostring(math.ceil(w.at - W.now())), to.x - 40, to.y - 11, 80, "center")
    end
  end
end
--- It sees nobody and obeys nobody until it is woken.
function K.sleep(group)
  K.keep(group)
  group.sleeps = true
end
function K.wake(group) group.still, group.sleeps = nil, nil end
function K.asleep(s)
  local group = s.wh and G.of(s)
  return group ~= nil and group.sleeps == true
end
--- Puts somebody somewhere else at once. a: which way he looks, in radians.
function K.put(s, x, y, a)
  s.x, s.y, s.targetx, s.targety, s.moving, s.targetPointer = x, y, x, y, 0, 0
  s.wh.post = { x = x, y = y, a = a or (s.faction == "allied" and 0 or math.pi) }
  QM.AI.clear(s)
end

--- The nearest spot to one where somebody can stand.
function K.free(x, y)
  for ring = 0, 8 do
    for k = 0, ring == 0 and 0 or 7 do
      local fx, fy = x + math.cos(k * math.pi / 4) * ring * 34, K.on_map(y + math.sin(k * math.pi / 4) * ring * 34)
      if not QM.Obstacles.at(fx, fy)[1] then return fx, fy end
    end
  end
  return x, y
end

--- What a thing on the map loses in dt seconds to those who are close enough to break it, and to those who shoot at it.
--- shortcut: guesses their fire, until bullets can hit a thing on the map.
function K.wear(x, y, dt, side)
  local n = 0
  A.near(x, y, 420, function(s, d)
    if d < 110 then n = n + 7 elseif s.targetPointer == 0 and s.moving ~= 1 and d < (tonumber(s.weapon.range) or 40) then n = n + 3 end
  end, side)
  return min(45, n) * dt
end

-- Drawing people who aren't there. ---------------------------------------------------------------------------------------------
--- A unit's picture in a pose, turned: a ghost, or somebody who only watches.
function K.figure(unit, origin, seed, state, x, y, a, alpha)
  local name = W.looks.of(W.units[unit], origin, seed)
  W.looks.want(name)
  local image = modularSoldiers.variantFrame({ modularVariant = name, state = state })
  if not image then return end
  g.setColor(1, 1, 1, alpha or 1)
  -- They are painted at twice their size.
  g.draw(image, x, y, a - math.pi / 2, 0.5, 0.5, image:getWidth() / 2, image:getHeight() / 2)
end

local quad
--- One of our own pictures in map/, side by side all over a box of the map. o: k = how large, alpha, x = where the first one begins.
function K.tiled(name, x0, y0, x1, y1, o)
  local image = _G["wh_map_" .. name]
  if not image or x1 <= x0 or y1 <= y0 then return end
  o = o or {}
  local k, w, h = 0.5 * (o.k or 1), image:getDimensions()
  image:setWrap("repeat", "repeat")
  quad = quad or g.newQuad(0, 0, 1, 1, 1, 1)
  quad:setViewport((x0 - (o.x or 0)) / k, y0 / k, (x1 - x0) / k, (y1 - y0) / k, w, h)
  g.setColor(1, 1, 1, o.alpha or 1)
  g.draw(image, quad, x0, y0, 0, k, k)
end

-- What the player has to say. ------------------------------------------------------------------------------------------------
local buttons = {}
--- A button of a condition that can be pressed once: { icon, label, text, spot = radius of what he points at (nil: nothing to
--- point at), seconds = until it is done without him, where = function(c) giving the spot for that, run(c, x, y), times = how
--- often (1), shown = function(c) for one that isn't there all the time }. c.used is true from then on. Several of one condition go away together.
function K.button(id, b)
  b.id, b.n = id, 1
  for _, other in ipairs(buttons) do if other.id == id then b.n = b.n + 1 end end
  buttons[#buttons + 1] = b
end
local function press(b, x, y)
  local c = M.state(b.id)
  if not c or c.used then return false end
  c.pressed = (c.pressed or 0) + 1
  c.used = c.pressed >= (b.times or 1)
  b.run(c, x, y and K.on_map(y))
  return true
end
--- Presses the n-th button of a condition for the player, at a spot if it wants one.
function M.press(id, n, x, y)
  for _, b in ipairs(buttons) do
    if b.id == id then
      n = n - 1
      if n == 0 then return press(b, x, y) end
    end
  end
end
W.every(0.5, function()
  for _, b in ipairs(buttons) do
    local c = wanted_by(b.id) and M.state(b.id)
    if c and c.on and not c.used and b.seconds and W.now() >= b.seconds then
      if b.where then press(b, b.where(c)) else press(b) end
    end
  end
end, OWNER)
W.on("ready", function()
  QM.Hud.row(OWNER, { x = 14, y = 110, align = "left", width = 420, size = { 230, 34 } })
  for i, b in ipairs(buttons) do
    QM.Hud.button(OWNER .. "_" .. b.id .. b.n, {
      row = "conditions", order = i, label = b.label, name = b.label, text = b.text,
      target = b.spot and { kind = "spot", radius = b.spot } or nil,
      shown_if = function() return wanted_by(b.id) and not M.state(b.id).used and not (b.shown and not b.shown(M.state(b.id))) end,
      on_click = function(at) return press(b, at and at.x, at and at.y) end,
    })
  end
end, OWNER)

W.conditions = M
for _, name in ipairs({ "weather", "arrivals", "information", "opening", "zones", "hazards", "terrain", "loot", "civilians", "machines", "command", "morale", "support", "mobs", "broods", "rules" }) do
  local ok, err = pcall(require, MOD .. "/conditions/" .. name)
  if not ok then QM.Log.error("MnB40k", "error: conditions/" .. name .. ".lua is left out: " .. tostring(err), MOD) end
end

return M
