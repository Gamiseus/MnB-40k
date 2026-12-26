-- The commander the machine plays, on either side. He knows what his people have seen (director/view.lua), weighs the goals of the
-- battle (W.goals), shares his groups out between them, and gives each an order the player could give too (director/moves.lua).
-- Skills and support cards say themselves when they are worth it (`want`), and cost him what they cost the player.
--
-- He leads the enemy's side, and the player's when sides.allied.machine is true. sides.axis.machine = false leaves that side alone.
-- What he remembers is W.state.director[side]: known, groups (by id, director/moves.lua), fronts (by goal), marks, rear.
-- How an army fights is its pack's `doctrine`. Over it lie the pack's `leanings`, by the id of the side's origin and then of its commander:
--   moves    "bounds": one section goes while the others shoot. "mass": they gather out of sight, and then all go at once.
--            "feelers": a small group goes first and finds the guns, and then all go where there are fewest
--   reserve  the share of the army that waits behind until it is needed
--   flank    the share that goes round while the others keep the front busy, 1 for the whole army
--   breaks   a group that is down to this share of its people goes back and rests, 0 for never
--   odds     how many times stronger than the enemy they know of they want to be before they close in
--   hunts    the share that goes looking for a fight while there is only ground to hold
--   shells   how much more artillery is worth on somebody who stands still
--   waits    seconds before the first attack. Until then they keep to where they stand, and fight only whoever comes close. He doesn't wait
--            when the enemy's clock is running out, nor when his side is `hungry`
--   sharp    then all of them go at once, to the second
--   answers  the reserve goes in, all of it, when somebody new comes on for the enemy, or after so many seconds if he has nobody left to send
--   fuel     only vehicles and whoever rides in them attack. The others wait for a ride
--   splits   two attacks at once: at two places, or from two sides
--   salvage  they go and stand at the enemy's wrecks
--   behind   the commander's own group stays behind the largest one
local W = MnB40k
local A, G, V = W.army, W.groups, W.vehicles
local E = require("mud_and_blood_40000/director/view")
local Moves = require("mud_and_blood_40000/director/moves")
local M = {}
local OWNER = W.id("director")
local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local HEAD_START = 8                  -- seconds before he does anything
-- Easy, normal, hard. think: seconds between two rounds of orders. fronts: how many places he goes for at a time. card, skill: from
-- which score on he uses one. flank, reserve: whether he does that at all. feints: small groups that attack somewhere else first.
-- heads: his people rather shoot at leaders. saves: he waits for a card that is worth more than those he could pay for.
-- dodges: how many seconds after a mark appears on the ground they run out from under it.
-- What a commander's own leanings say he does, he does on every level.
local LEVELS = {
  { think = 8, fronts = 1, card = 0.3, skill = 0.6 },
  { think = 4, fronts = 2, card = 0.7, skill = 0.4, flank = true, reserve = true, dodges = 1.8 },
  { think = 2.5, fronts = 3, card = 0.95, skill = 0.3, flank = true, reserve = true, feints = 1, heads = true, saves = true, dodges = 0.8 },
}
-- How far before the goal they gather, and those who wait for the hour; what share has to be there, and how many seconds they have for it.
local GATHER = { short = 950, far = 1300, ready = 0.75, wait = 30, pace = 70 }
local TOO_LATE = 0.4                  -- what share of a clock that wins the battle for the enemy may run off while he waits
local HOLD = 45                       -- how long an army that goes by bounds shoots at a stronger one before it goes on
local BEHIND = 500                    -- and how far behind them their tanks may be before they wait for them
local SPENT = 0.5                     -- an attack with less than this of what it began with is over
local LONG = 100                      -- seconds after which one that gets nowhere begins anew
local LAST = 0.3                      -- with less of his army than this nobody rests, waits or stays behind any more
local FEW = 0.05                      -- and with less than this, when only fast vehicles are left, they drive home: nobody would ever catch them
local FEW_GROUPS, REAR = 4, 0.5        -- with so few groups nobody stays at ground that matters less than this while there is some to take
local CALL = 60                       -- and after which the reserve goes in

local apart = E.apart
local function battle() return W.state.battle ~= nil and W.state.sides ~= nil and not W.state.result end
--- Whether the machine leads a side.
function M.leads(side)
  local own = W.side(side)
  return own ~= nil and (own.machine == true or side == "axis" and own.machine ~= false)
end
local function level_of(side) return LEVELS[W.side(side).level or 2] or LEVELS[2] end
local function state(side)
  local all = W.state.director
  if not all then
    all = {}
    W.state.director = all
  end
  all[side] = all[side] or { known = {}, groups = {}, fronts = {}, marks = {}, looked = {} }
  return all[side]
end
--- What a side knows of the other one: what its soldiers have seen, never the truth. director/view.lua says what is in it.
function M.view(side)
  local v = E.view(side, state(side))
  v.at_goals = state(side).at_goals or {}
  return v
end

-- Whether something that wins the battle for the enemy is well on its way, or something of ours is being lost.
local function pressed(side)
  for _, t in ipairs(W.state.mission and W.state.mission.tasks or {}) do
    if t.state == "open" and (t.side ~= side and t.wins and t.seconds and (t.got or 0) > TOO_LATE * t.seconds or t.side == side and t.lost) then return true end
  end
  return false
end
--- How a side fights now: the doctrine of its army with the leanings of its origin and its commander, as far as his level goes.
function M.doctrine(side)
  local own, level, d = W.side(side), level_of(side), {}
  local pack = W.armies[own.army]
  local function lay(more) for k, v in pairs(more or {}) do d[k] = v end end
  lay(pack.doctrine)
  lay(pack.leanings and pack.leanings[own.origin])
  if not level.flank then d.flank = 0 end
  if not level.reserve then d.reserve = 0 end
  lay(pack.leanings and pack.leanings[own.commander])
  if d.waits and (W.now() >= d.waits or own.hungry or pressed(side)) then d.waited, d.waits = d.waits, nil end
  return d
end

-- Goals. ------------------------------------------------------------------------------------------------------------------
local function toward(side) return side == "allied" and 1 or -1 end
local function box_middle(name)
  local b = W.battle.box(name)
  return (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
end
local function home(side) return box_middle(side == "allied" and "attacker_start" or "defender_start") end

-- Where most of the enemy he knows of is, or nil.
local function crowd(view)
  local best, x, y = 0, nil, nil
  local i = 0
  for _, k in pairs(view.known) do
    i = i + 1
    if i % 4 == 1 then
      local worth = view.near(k.x, k.y, 350)
      if worth > best then best, x, y = worth, k.x, k.y end
    end
  end
  return x, y
end

-- The next place nobody has looked at yet, and then all over again: x, y and its name.
local function search(side, st)
  local names = { "objective_a", "objective_b", "objective_c", "defender_start" }
  if side == "axis" then names = { "objective_c", "objective_b", "objective_a", "attacker_start" } end
  for _ = 1, 2 do
    for _, name in ipairs(names) do
      if not st.looked[name] then
        local x, y = box_middle(name)
        if E.ours(side, x, y, 350) == 0 then return x, y, name end
        st.looked[name] = true
      end
    end
    st.looked = {}
  end
end

-- In a battle that says nothing to do: whoever has to last stays where he is, and the other one goes for him, or looks for him.
local function plain_goals(side, st, view)
  local mission = W.state.mission
  if mission and mission.side == side then
    local a, b = W.missions.place(side, "second"), W.missions.place(side, "first")
    return { { id = "stand:second", x = a.x, y = a.y, r = a.r, act = "stand", weight = 2 }, { id = "stand:first", x = b.x, y = b.y, r = b.r, act = "stand", weight = 1 } }
  end
  local x, y = crowd(view)
  if x then return { { id = "hunt", x = x, y = y, r = 250, act = "take", weight = 1, moves = true } } end
  local name
  x, y, name = search(side, st)
  return x and { { id = "look:" .. name, x = x, y = y, r = 250, act = "take", weight = 1 } } or {}
end

local function goals_of(side, st, view, doctrine)
  local list, quiet = W.goals(side), true
  for _, goal in ipairs(list) do
    -- Somebody of the enemy's is where he was seen last, or where the briefing had him. When he isn't there they look elsewhere.
    local s = goal.target and E.thing(goal.target)
    if s and s.faction ~= side then
      local k, mark = view.known[goal.target] or s.wh.ride and view.known[s.wh.ride.v], st.marks[goal.id]
      if k then mark = { k.x, k.y }
      elseif not mark then mark = { goal.x, goal.y }
      elseif E.ours(side, mark[1], mark[2], 260) > 0 then
        local x, y = crowd(view)
        if not x then x, y = search(side, st) end
        if x then mark = { x, y } end
      end
      st.marks[goal.id], goal.x, goal.y = mark, mark[1], mark[2]
    end
    if goal.act ~= "stand" then quiet = false end
  end
  if not list[1] then list, quiet = plain_goals(side, st, view), false end
  -- When only some of them have something to do, the others clear the way for them.
  local all = true
  for _, goal in ipairs(list) do all = all and goal.who ~= nil end
  if all then
    local goal = list[1]
    list[#list + 1] = { id = goal.id .. ":with", x = goal.x, y = goal.y, r = 300, act = "take", weight = 1, moves = goal.moves }
  end
  -- The nearest wreck that isn't his and isn't burnt out. Everybody sees where one lies.
  local best, least
  for i, w in ipairs(doctrine.salvage and W.state.vehicles and W.state.vehicles.wrecks or {}) do
    local d = E.ours(side, w.x, w.y, 300) > 0 and 0 or apart(w, home(side))
    if w.army ~= W.side(side).army and not w.burnt and (not least or d < least) then best, least = w, d end
  end
  if best then list[#list + 1] = { id = ("wreck:%d:%d"):format(best.x, best.y), x = best.x, y = best.y, r = 150, act = "stand", weight = 1.5 } end
  if quiet and (doctrine.hunts or 0) > 0 then
    local x, y = crowd(view)
    local sum, theirs, ours = 0, 0, 0
    for _, goal in ipairs(list) do sum = sum + goal.weight end
    for _, k in pairs(view.known) do theirs = theirs + k.worth end
    for _, s in ipairs(A.all(side)) do ours = ours + E.worth(s) end
    -- Nearly everybody goes after a beaten enemy.
    local share = theirs < ours / 2 and max(0.8, doctrine.hunts) or doctrine.hunts
    if x then list[#list + 1] = { id = "hunt", x = x, y = y, r = 250, act = "take", weight = sum * share / (1 - share), moves = true } end
  end
  return list
end

-- His groups. ---------------------------------------------------------------------------------------------------------------
-- Groups that somebody else moves: the player, a condition, or the battle itself.
local function taken(side)
  local out = {}
  if side == "allied" then for _, g in ipairs(W.hands.selected()) do out[g.id] = true end end
  for _, t in ipairs(W.state.mission and W.state.mission.tasks or {}) do
    if t.alone and t.state == "open" and t.side == side then
      for _, id in ipairs(t.who or {}) do
        local s = E.thing(id)
        if s and s.wh.group then out[s.wh.group] = true end
      end
    end
  end
  return out
end
local function moved_by_others(g, out) return out[g.id] or g.hand or g.taken ~= nil or g.sleeps or (g.still or 0) > W.now() end

local function grade(id)
  local p = W.weapons[id] and W.weapons[id].penetration
  if type(p) == "table" then p = p[1] or p.max end
  return type(p) == "number" and p or p and 3 or 1
end

-- What a group is to him: "foot", "guns" (reach far, stay behind), "fast" (goes round), "tank", "carrier", "battery" (shoots over
-- everything), "aide" (one man who is there for the others).
local function describe(e)
  local first, roles = e.men[1], W.armies[W.side(e.side).army].roles
  if e.g.kind == "vehicle" then
    local def, gun = V.unit(first), E.guns(first)[1]
    local reach, shells = E.reach_of(gun and gun.weapon)
    e.v, e.reach, e.pen, e.close = first, shells and 0 or reach, grade(gun and gun.weapon), def.charges or reach == 0 and not shells
    e.kind = shells and "battery" or (def.seats or 0) > 0 and "carrier" or (def.mount or def.pace == "very fast" or def.pace == "flies") and "fast" or "tank"
    if def.pace == "pushed" then e.kind = "guns" end
    return
  end
  local unit = A.unit(e.men[2] or first) or A.unit(first)
  local own = (e.men[2] or first).weapon.tag:match("^wh_(.+)$")
  if not W.weapons[own] then own = unit.weapon end
  local reach = E.reach_of(own)
  e.reach, e.pen, e.close = max(60, min(900, reach)), grade(own), reach < 200
  if A.mounted(first) then e.kind, e.close = "fast", true
  elseif #e.g.members == 1 and not unit.monster and not unit.node and unit.id ~= roles.scout and reach < 400 then e.kind = "aide"
  elseif unit.id == roles.scout and reach < 400 then e.kind = "fast"
  elseif reach >= 400 and not unit.monster and not unit.node then e.kind = "guns"
  else e.kind = "foot" end
  if e.doctrine.behind and first.wh.commander then e.kind = "aide" end
end

local function groups_of(side, st, view, level, doctrine)
  local out, others, there = {}, taken(side), {}
  local targets = {}
  for _, s in ipairs(view.seen) do targets[s.id] = s end
  for _, v in ipairs(view.vehicles) do targets[v.id] = v end
  for _, g in ipairs(G.all(side)) do
    local men = G.men(g)
    local x, y = G.centre(g, men)
    there[g.id] = true
    if x and not moved_by_others(g, others) then
      local m = st.groups[g.id]
      if not m then
        m = { full = #men }
        st.groups[g.id] = m
      end
      local e = { g = g, m = m, x = x, y = y, n = #men, men = men, side = side, st = st, view = view, targets = targets, level = level, doctrine = doctrine }
      e.rides = V.riding(g)
      if men[1] then
        describe(e)
        e.worth = 0
        for _, s in ipairs(men) do e.worth = e.worth + E.worth(s) end
        m.full = max(m.full, #men)
      else e.kind, e.worth, e.reach, e.pen, e.close = "foot", 1, 300, 0, false end        -- all of them ride
      if not (e.v and e.v.wh.disabled) then out[#out + 1] = e end
    end
  end
  for id in pairs(st.groups) do if not there[id] then st.groups[id] = nil end end
  -- Nobody has to be there for the others when there are no others.
  local alone = out[1] ~= nil
  for _, e in ipairs(out) do alone = alone and e.kind == "aide" end
  for _, e in ipairs(alone and out or {}) do e.kind = "foot" end
  -- Everybody can ask about the others.
  local cars = false
  for _, e in ipairs(out) do
    e.all = out
    cars = cars or e.v ~= nil and e.kind ~= "battery"
  end
  for _, e in ipairs(out) do e.m.parked = doctrine.fuel and cars and not e.v and not e.rides and not e.m.rode or nil end
  return out
end

-- Sharing them out. ---------------------------------------------------------------------------------------------------------------
local function fights(e) return e.kind ~= "aide" and e.kind ~= "battery" and not e.m.rests end

local function free_slot(all, goal, own)
  if own.kind == "tank" then return nil end                        -- they go behind others
  local used, k = {}, 0
  for _, e in ipairs(all) do if e.goal == goal and e.m.slot then used[e.m.slot] = true end end
  while used[k] do k = k + 1 end
  return k
end
local function give(all, e, goal)
  e.m.goal, e.m.slot = goal.id, free_slot(all, goal, e)
  e.m.way, e.m.leg, e.m.feeler, e.m.fought = nil, nil, nil, nil
  e.goal, goal.have = goal, goal.have + e.worth
end

local function share_out(side, view, goals, all, level, doctrine)
  local by, of, sum, total, stands = {}, {}, 0, 0, false
  -- Whoever defends a ship with several decks keeps to his own as long as there is something to hold on it, and then goes up to the next.
  local guarded, ship = {}, W.decks.on()
  if ship and #ship.decks > 1 and W.state.mission and W.state.mission.side ~= side then
    for _, goal in ipairs(goals) do if goal.act == "stand" then guarded[W.decks.of(goal.y)] = true end end
  end
  local function stays(e, goal)
    if ship and e.v and not W.decks.drives(e.x, e.y, goal.x, goal.y) then return true end           -- no vehicle gets up there
    local deck = next(guarded) and W.decks.of(e.y)
    return deck and guarded[deck] and W.decks.of(goal.y) ~= deck
  end
  -- And whoever attacks it goes on with all he has. Nobody stays on a deck that is his unless an enemy is there.
  if ship and #ship.decks > 1 and W.state.mission and W.state.mission.side == side then
    for _, goal in ipairs(goals) do if goal.act == "stand" and not goal.who and view.near(goal.x, goal.y, 700) == 0 then goal.later = true end end
  end
  local groups = 0
  for _, e in ipairs(all) do if fights(e) then total, groups = total + e.worth, groups + 1 end end
  -- The weaker commander goes for one thing at a time.
  local hx, hy = home(side)
  table.sort(goals, function(a, b)
    if a.weight ~= b.weight then return a.weight > b.weight end
    local da, db = (a.x - hx) ^ 2 + (a.y - hy) ^ 2, (b.x - hx) ^ 2 + (b.y - hy) ^ 2
    if da ~= db then return da < db end
    return a.id < b.id
  end)
  local attacks, most_ = 0, doctrine.splits and max(2, level.fronts) or level.fronts
  for _, goal in ipairs(goals) do stands = stands or goal.act == "stand" end
  for i = 1, #goals do
    local goal = goals[i]
    if not goal.who and (goal.act == "take" or goal.act == "kill") then
      attacks = attacks + 1
      -- While he waits, whoever has ground to hold does that.
      if attacks > most_ or doctrine.waits and stands then goal.later = true end
    end
  end
  for _, goal in ipairs(goals) do
    if not goal.later then
      by[goal.id], goal.have = goal, 0
      goal.foes = view.near(goal.x, goal.y, (goal.r or 150) + 400)
      local near = E.ours(side, goal.x, goal.y, (goal.r or 150) + 150)
      goal.ours = near
      if goal.who then
        for _, id in ipairs(goal.who) do
          local s = E.thing(id)
          if s and s.wh.group then of[s.wh.group] = goal end
        end
      else sum = sum + goal.weight end
      goal.need = goal.act == "stand" and goal.foes * 1.2 or goal.foes * (doctrine.odds or 1)
    end
  end
  for _, e in ipairs(all) do
    local goal = of[e.g.id] or not (e.m.reserve or e.m.rests or e.kind == "aide") and by[e.m.goal]
    if goal and not goal.who and stays(e, goal) then goal = nil end
    if goal and e.m.goal ~= goal.id then give(all, e, goal)
    elseif goal then
      e.goal, goal.have = goal, goal.have + e.worth
      e.m.slot = e.m.slot or free_slot(all, goal, e)
    else e.m.goal = nil end
  end
  -- The attack that matters most of those that nobody has, or that anybody has when few are left.
  local function open_attack(least, any)
    local best
    for _, goal in ipairs(goals) do
      if not goal.later and not goal.who and goal.act ~= "stand" and goal.weight > least and (any or goal.have == 0) and (not best or goal.weight > best.weight) then best = goal end
    end
    return best
  end
  -- Where more stand than are needed, the last to come go on.
  for i = #all, 1, -1 do
    local e = all[i]
    local goal = e.goal
    if goal and not goal.who and goal.act == "stand" and fights(e) and goals[2] and view.near(e.x, e.y, 500) == 0 then
      local on = goal.foes == 0 and open_attack(goal.weight, groups <= FEW_GROUPS and goal.weight < REAR)
      if on and not stays(e, on) then
        goal.have = goal.have - e.worth
        give(all, e, on)
      elseif goal.have - e.worth > max(goal.need, goal.weight / sum * total * 1.25) then
        goal.have, e.goal, e.m.goal = goal.have - e.worth, nil, nil
      end
    end
  end
  -- Something that matters and that nobody sees to gets one from where most are.
  for _, goal in ipairs(goals) do
    if not goal.later and not goal.who and goal.have == 0 and goal.weight >= 1.5 then
      local best, least
      for _, e in ipairs(all) do
        if not e.goal and not e.m.reserve and fights(e) then best = nil break end
        local from = e.goal
        if from and not from.who and not stays(e, goal) and fights(e) and not e.rides and from.have > e.worth * 1.5 and view.near(e.x, e.y, 500) == 0 then
          local d = apart(e, goal.x, goal.y)
          if not least or d < least then best, least = e, d end
        end
      end
      if best then best.goal.have, best.goal, best.m.goal = best.goal.have - best.worth, nil, nil break end
    end
  end
  -- Some of those who have nothing to do yet wait behind the others.
  if (doctrine.reserve or 0) > 0 then
    local held, foot = 0, 0
    for _, e in ipairs(all) do
      if e.m.reserve then held = held + e.worth end
      if e.kind == "foot" then foot = foot + 1 end
    end
    -- With so few left nobody can be spared.
    for _, e in ipairs(foot < 3 and not doctrine.answers and all or {}) do e.m.reserve = nil end
    for i = foot >= 3 and #all or 0, 1, -1 do
      local e = all[i]
      if not e.goal and not e.m.reserve and not e.m.called and e.kind == "foot" and fights(e) and not e.rides and held + e.worth * 0.5 <= doctrine.reserve * total then
        e.m.reserve, held, e.m.slot = true, held + e.worth, floor(held / max(1, e.worth)) % 2
      end
    end
  end
  local order = {}
  for _, e in ipairs(all) do if not e.goal and not e.m.reserve and fights(e) then order[#order + 1] = e end end
  table.sort(order, function(a, b) if a.worth ~= b.worth then return a.worth > b.worth end return a.g.id < b.g.id end)
  for _, e in ipairs(order) do
    local best, most
    for _, goal in ipairs(goals) do
      if not goal.later and not goal.who and not stays(e, goal) then
        local lacks = max(goal.weight / sum, min(0.8, goal.need / max(1, total))) - goal.have / max(1, total) - apart(e, goal.x, goal.y) / 20000
        if not most or lacks > most then best, most = goal, lacks end
      end
    end
    if best then give(all, e, best) end
  end
end

-- Fronts: how the attack on one goal goes. ---------------------------------------------------------------------------------------
-- Round the middle, above or below it: along the strip, and then in from the side.
local function round_by(name, x, y, goal)
  local strip = W.battle.box(name)
  local fy, way = (strip[2] + strip[4]) / 2, goal.x > x and 1 or -1
  return { { x + (goal.x - x) * 0.4, fy }, { goal.x - way * 60, fy } }
end
-- What stands along a way, as he knows it.
local function danger(view, x, y, points, goal)
  local n, ax, ay = 0, x, y
  local legs = {}
  for _, p in ipairs(points) do
    legs[#legs + 1] = { ax, ay, p[1], p[2] }
    ax, ay = p[1], p[2]
  end
  legs[#legs + 1] = { ax, ay, goal.x, goal.y }
  for _, k in pairs(view.known) do
    for _, l in ipairs(legs) do
      local dx, dy = l[3] - l[1], l[4] - l[2]
      local t = max(0, min(1, ((k.x - l[1]) * dx + (k.y - l[2]) * dy) / max(1, dx * dx + dy * dy)))
      if (l[1] + dx * t - k.x) ^ 2 + (l[2] + dy * t - k.y) ^ 2 < 330 ^ 2 then n = n + k.worth break end
    end
  end
  return n
end

-- Sends some of them round the sides, only those who aren't fighting yet.
local function go_round(f, team, view, goal, doctrine, x, y)
  -- In a ship everybody takes the nearest doors, and that is by several ways as it is.
  if W.decks.on() then f.round = true return end
  f.ways = { north = round_by("flank_north", x, y, goal), south = round_by("flank_south", x, y, goal) }
  local cost = { north = danger(view, x, y, f.ways.north, goal), south = danger(view, x, y, f.ways.south, goal), front = danger(view, x, y, {}, goal) }
  local side_way = cost.north < cost.south and "north" or cost.south < cost.north and "south" or W.rng("director")(2) == 1 and "north" or "south"
  f.cost = cost
  local flank = doctrine.splits and 0.5 or doctrine.flank or 0
  local held, on = goal.foes > 0 or cost.front > 0, { north = 0, south = 0 }
  -- One section after another waits for a front that is held, and feelers find out. Whoever never comes from the front doesn't ask.
  if not held and (flank >= 1 and doctrine.moves == "feelers" or flank < 1 and doctrine.moves == "bounds") then return end
  f.round = true
  if flank == 0 or sqrt((goal.x - x) ^ 2 + (goal.y - y) ^ 2) < 350 then return end
  local function free(e) return not e.m.feeler and view.near(e.x, e.y, 300) == 0 and apart(e, goal.x, goal.y) > 500 end
  local function round(e, way)
    -- Whoever is further on than the first spot doesn't go back for it.
    e.m.way, e.m.leg, e.m.wide = way, math.abs(f.ways[way][1][1] - goal.x) < math.abs(e.x - goal.x) and 1 or 2, on[way]
    on[way] = on[way] + 1
  end
  if flank >= 1 then
    -- All of them, where fewest stand. Whoever holds the goal looks to the front, so a side as strong as that is still better.
    if cost[side_way] <= cost.front then for _, e in ipairs(team) do if free(e) then round(e, side_way) end end end
    return
  end
  local list, gone = {}, 0
  for _, e in ipairs(team) do if (e.kind == "fast" or e.kind == "foot") and free(e) then list[#list + 1] = e end end
  table.sort(list, function(a, b)
    if (a.kind == "fast") ~= (b.kind == "fast") then return a.kind == "fast" end
    if a.worth ~= b.worth then return a.worth < b.worth end
    return a.g.id < b.g.id
  end)
  for i, e in ipairs(list) do
    if i < #team and gone + e.worth * 0.5 <= flank * f.worth then
      round(e, side_way)
      gone = gone + e.worth
    elseif doctrine.splits then round(e, side_way == "north" and "south" or "north") end
  end
end

local function set_off(f, team, view, goal, doctrine, x, y)
  local now = W.now()
  f.phase, f.since, f.start, f.round = "go", now, f.worth, nil
  f.sharp = doctrine.sharp and doctrine.waited and now - doctrine.waited < 10 or nil
  go_round(f, team, view, goal, doctrine, x, y)
end

-- Everybody beside the others in the order in which they stand now, so that nobody's way crosses another's.
local function line_up(team)
  local list = {}
  for _, e in ipairs(team) do if e.kind ~= "tank" then list[#list + 1] = e end end
  table.sort(list, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.g.id < b.g.id end)
  for i, e in ipairs(list) do
    local off = i - floor((#list + 1) / 2)
    e.m.slot = off > 0 and 2 * off - 1 or -2 * off
  end
end

local function run_front(side, st, view, goal, all, level, doctrine)
  local f, now, team = st.fronts[goal.id], W.now(), {}
  local x, y, n, worth, foot, lead = 0, 0, 0, 0, 0, nil
  if not f then
    f = { since = now }
    st.fronts[goal.id] = f
  end
  f.pace, f.tail = nil, 0
  for _, e in ipairs(all) do
    if e.goal == goal and fights(e) then
      team[#team + 1], worth = e, worth + e.worth
      if (e.kind == "foot" or e.kind == "guns") and not e.rides and not e.m.parked then
        foot = foot + 1
        if e.kind == "foot" and not e.m.way and not e.m.feeler and (not lead or e.worth > lead.worth) then lead = e end
      end
      if not e.m.feeler and not e.m.way then x, y, n = x + e.x, y + e.y, n + 1 end
      if e.kind == "tank" and e.v.speed < 75 then f.pace, f.tail = min(f.pace or 1e9, e.v.speed * 0.95), max(f.tail, apart(e, goal.x, goal.y)) end
    end
  end
  if n > 0 then x, y = x / n, y / n else x, y = home(side) end
  if W.decks.on() and team[1] then x, y = (lead or team[1]).x, (lead or team[1]).y end       -- the middle of them may be in a wall, or between two decks
  f.worth, f.foot, f.moving, f.seen = worth, foot, 0, now
  for _, e in ipairs(team) do
    e.front = f
    if Moves.leaping(e) then f.moving = f.moving + 1 end
  end
  local away = W.decks.far(x, y, goal.x, goal.y)
  local waits = doctrine.waits and goal.act ~= "stand" and not goal.who and doctrine.waits or nil
  local gathers = waits or doctrine.moves ~= "bounds" and goal.act ~= "go" and #team >= 2 and away > GATHER.short * 0.8
  local slow = min(f.pace or GATHER.pace, GATHER.pace)
  f.waiting = waits and true or nil
  f.met = goal.foes > 0 and (f.met or now) or nil
  -- They stand and shoot while the enemy is too strong, or while their tanks are still on the way.
  f.holds = doctrine.moves == "bounds" and (goal.foes * (doctrine.odds or 1) > worth and now - f.since < HOLD
    or f.pace and f.met and f.tail > away + BEHIND and now - f.met < HOLD) or nil
  if goal.act == "stand" then
    if f.phase ~= "stand" then line_up(team) end
    f.phase = "stand"
  elseif not f.phase or f.phase == "stand" then
    f.phase, f.start, f.left, f.sharp = nil, worth, nil, nil
    for _, e in ipairs(team) do e.m.way, e.m.leg, e.m.feeler, e.m.wide = nil, nil, nil, nil end
    line_up(team)
    if gathers then
      f.phase, f.since, f.found = "gather", now, nil
      -- Out of sight, on this side of whoever is known.
      local short = waits and GATHER.far or GATHER.short
      local k = min(1, short / max(1, away))
      f.x, f.y = goal.x + (x - goal.x) * k, goal.y + (y - goal.y) * k
      if W.decks.on() then f.x, f.y = W.decks.before(x, y, goal.x, goal.y, short)
      else for _ = 1, 4 do if view.near(f.x, f.y, 750) > 0 then f.x = f.x - toward(side) * 250 end end end
      f.x, f.y = Moves.on_map(f.x, f.y)
      f.last = now + GATHER.wait + max(0, away - short) / slow
      -- The smallest go ahead: they find out what stands there, or make him look the wrong way.
      local list = {}
      for _, e in ipairs(team) do if e.kind == "foot" or e.kind == "fast" then list[#list + 1] = e end end
      table.sort(list, function(a, b) if a.worth ~= b.worth then return a.worth < b.worth end return a.g.id < b.g.id end)
      for i = 1, waits and 0 or min(#list - 2, (doctrine.moves == "feelers" and 1 or 0) + (level.feints or 0)) do
        list[i].m.feeler = true
        f.ways = { north = round_by("flank_north", x, y, goal), south = round_by("flank_south", x, y, goal) }
        if i > 1 or doctrine.moves ~= "feelers" then list[i].m.way, list[i].m.leg = W.rng("director")(2) == 1 and "north" or "south", 1 end
      end
    else set_off(f, team, view, goal, doctrine, x, y) end
  elseif f.phase == "gather" and waits then
    -- They leave so that they are there in time.
    f.waited = true
    f.left = f.left or now > waits - max(0, away - GATHER.far) / slow - 10 or nil
  elseif f.phase == "gather" then
    local there, feelers = 0, 0
    for _, e in ipairs(team) do
      if e.m.feeler then
        feelers = feelers + 1
        if view.near(e.x, e.y, 550) > 0 or apart(e, goal.x, goal.y) < (goal.r or 150) then f.found = f.found or now end
      elseif e.kind == "guns" or apart(e, f.x, f.y) < 600 or apart(e, goal.x, goal.y) < GATHER.short then there = there + e.worth end
    end
    if feelers == 0 then f.found = f.found or 0 end
    local ready = there >= GATHER.ready * worth and f.found and now - f.found > 6
    if ready or f.waited or now > f.last or view.near(x, y, 420) > 0 then
      f.waited = nil
      set_off(f, team, view, goal, doctrine, x, y)
    end
  elseif f.phase == "go" then
    if not f.round then go_round(f, team, view, goal, doctrine, x, y) end
    if goal.moves and goal.id == "hunt" then f.start = max(f.start, worth) end
    local beaten = worth < SPENT * f.start and goal.foes > worth
    if beaten or worth < SPENT * f.start or now - f.since > LONG and goal.foes > 0 then
      f.calls = now
      f.phase = nil                                  -- it begins anew with whoever is there
      -- Beaten by more than they are, all of them go back first, and don't come one after another.
      if beaten and (doctrine.breaks or 0) > 0 then for _, e in ipairs(team) do Moves.back(e) end end
    elseif now - f.since > CALL and goal.foes > 0.4 * worth and view.near(x, y, 800) > 0 then f.calls = now end
  end
  goal.lead, goal.wide = lead, 0
  for _, e in ipairs(team) do goal.wide = max(goal.wide, math.abs(Moves.out(e.m.slot or 0))) end
end

-- The reserve goes where it is needed most, or where nobody else is left.
local function call_reserve(side, goals, all, st, doctrine)
  if doctrine.answers then
    -- All of it, and not before the enemy's.
    if not st.answered and (W.now() < doctrine.answers or W.missions.waiting(W.other(side)) > 0) then return end
    for _, e in ipairs(all) do if e.m.reserve then e.m.reserve, e.m.called, e.m.x = nil, W.now(), nil end end
    return
  end
  local best, most = nil, 0
  for _, goal in ipairs(goals) do
    local f = st.fronts[goal.id]
    if not goal.later and not goal.who then
      local want = goal.act == "stand" and goal.foes > 0.8 * goal.ours and goal.foes / max(20, goal.ours)
        or f and f.calls and W.now() - f.calls < 10 and 1 + goal.weight / 10
        or goal.act ~= "stand" and f and f.worth == 0 and 1 or 0
      if want > most then best, most = goal, want end
    end
  end
  if not best then return end
  for _, e in ipairs(all) do
    if e.m.reserve and not e.m.rests then
      e.m.reserve, e.m.called, e.m.x = nil, W.now(), nil
      give(all, e, best)
      e.front = st.fronts[best.id]
      return                                                    -- one at a time
    end
  end
end

-- Where the reserve waits: behind the middle of those who are out in front.
local function rear_of(side, view, all)
  local hx, hy = home(side)
  local x, y, n = 0, 0, 0
  for _, e in ipairs(all) do if e.goal and fights(e) and not e.m.way and not e.m.feeler then x, y, n = x + e.x, y + e.y, n + 1 end end
  if n == 0 then return { hx, hy } end
  if W.decks.on() then
    for _, e in ipairs(all) do if e.goal and fights(e) then return { W.decks.before(hx, hy, e.x, e.y, 750) } end end
  end
  x, y = x / n - toward(side) * 750, y / n
  if (x - hx) * toward(side) < 0 then x = hx end
  for _ = 1, 3 do if view.near(x, y, 600) > 0 then x = x - toward(side) * 250 end end
  return { x, y }
end

-- Skills and cards. -----------------------------------------------------------------------------------------------------------------
-- What a `want` says. One that fails is left out for the battle.
local function wants(def, ...)
  local out = { pcall(def.want, ...) }
  if out[1] then return select(2, unpack(out, 1, 6)) end
  W.log("error: the machine can't use %s%s: %s", def.id, W.fails(def, "want") and " for the rest of this battle" or "", out[2])
end
local function use_skill(e)
  if e.rides or e.m.rests or #e.view.seen == 0 and #e.view.vehicles == 0 and (e.m.quiet or 0) > W.now() then return end
  e.m.quiet = W.now() + 10
  local best, most, x, y, target = nil, e.level.skill, nil, nil, nil
  for _, b in ipairs(G.skills(e.g)) do
    local def = b.ready > 0 and A.skill(b.id)
    if def and def.want then
      local score, sx, sy, on = wants(def, e.g, e.view)
      if score and score >= most then best, most, x, y, target = b.id, score, sx, sy, on end
    end
  end
  if best then G.use(e.g, best, x, y, target) end
end

local function play_card(side, view, level, doctrine, pause)
  local best, most, spot, better = nil, 0, nil, 0
  local has, full = W.cards.has(side)
  for _, id in ipairs(W.cards.hand(side)) do
    local def = W.cards.card(id)
    local ready = W.cards.ready(side, id)
    if def.want and (ready or level.saves and has < W.cards.price(side, id)) then
      local at = { wants(def, side, view) }
      local score = at[1] or 0
      if score > 0 and def.calls == "artillery" and at[2] then score = score * (1 + ((doctrine.shells or 1) - 1) * view.still(at[2], at[3], def.radius or 150)) end
      if not ready then better = max(better, score)
      elseif score > most then best, most, spot = id, score, at end
    end
    pause()
  end
  -- A purse that is full earns nothing more.
  local least = has >= full - 1 and level.card * 0.6 or level.card
  if best and most >= least and not (better > most + 0.3 and has < full - 1) then W.cards.play(side, best, unpack(spot, 2, 5)) end
end

-- The last few vehicles drive to their edge and off the map. False when there is somebody on foot, or one a task is about.
-- So do guns that shoot over everything, once nobody is left to see for them.
local function flee(side, all)
  for _, e in ipairs(all) do
    if not e.v or e.kind ~= "fast" and e.kind ~= "battery" then return false end
    for _, t in ipairs(W.state.mission and W.state.mission.tasks or {}) do
      for _, id in ipairs(t.who or {}) do if id == e.v.id then return false end end
    end
  end
  local edge = side == "allied" and 60 or player.endLine - 60
  for _, e in ipairs(all) do
    if math.abs(e.x - edge) > 200 then G.order(e.g, { x = edge, y = e.y, run = true })
    else for _, v in ipairs(e.men) do W.battle.drive_off(v) end end
  end
  return true
end

-- A round of his thinking. ------------------------------------------------------------------------------------------------------
-- It runs as a coroutine that gives way after each piece, so that no frame has more than one of them.
local function round(side)
  local pause = coroutine.yield
  local st, level, doctrine = state(side), level_of(side), M.doctrine(side)
  local view = M.view(side)
  local goals, all = goals_of(side, st, view, doctrine), groups_of(side, st, view, level, doctrine)
  local worth = 0
  for _, e in ipairs(all) do worth = worth + e.worth end
  local later = 0
  for _, w in ipairs(W.state.battle.queue[side]) do later = later + W.muster.points({ w.entry }) end
  st.most = max(st.most or 0, worth + later)
  local blind = later == 0 and A.count(side) == 0
  for _, e in ipairs(all) do blind = blind and e.kind == "battery" end
  if all[1] and (blind or worth + later < FEW * st.most) and flee(side, all) then return end
  if worth + later < LAST * st.most then
    doctrine.breaks, doctrine.reserve = 0, 0
    for _, e in ipairs(all) do
      e.m.rests, e.m.reserve = nil, nil
      if e.kind == "aide" then e.kind = "foot" end
    end
  end
  pause()
  for _, e in ipairs(all) do
    if Moves.breaks(e) then e.goal = nil end
  end
  share_out(side, view, goals, all, level, doctrine)
  pause()
  st.at_goals = {}
  for _, goal in ipairs(goals) do
    if not goal.later then
      st.at_goals[goal.id] = { ours = goal.ours, theirs = goal.foes }
      run_front(side, st, view, goal, all, level, doctrine)
    end
  end
  for id, f in pairs(st.fronts) do if f.seen ~= W.now() then st.fronts[id] = nil end end
  call_reserve(side, goals, all, st, doctrine)
  st.rear = rear_of(side, view, all)
  -- Those furthest back go first, so that the others wait for them.
  table.sort(all, function(a, b)
    local da, db = a.goal and apart(a, a.goal.x, a.goal.y) or 0, b.goal and apart(b, b.goal.x, b.goal.y) or 0
    if da ~= db then return da > db end
    return a.g.id < b.g.id
  end)
  pause()
  for _, e in ipairs(all) do
    if G.get(e.g.id) and (e.rides or e.men[1]) and not moved_by_others(e.g, {}) then Moves.lead(e) end
    pause()
  end
  for _, e in ipairs(all) do
    e.view = M.view(side)
    if G.get(e.g.id) and (#e.view.seen + #e.view.vehicles > 0 or e.g.kind == "mob") then
      use_skill(e)
      pause()
    end
  end
  play_card(side, M.view(side), level, doctrine, pause)
  local shadow = W.swarm.want_shadow and W.swarm.want_shadow(side, M.view(side))
  if shadow and shadow >= level.card * 0.7 then W.swarm.shadow(side) end
end

local jobs, turn, odd = {}, "axis", false
W.every(0, function()
  if not battle() then return end
  turn = W.other(turn)
  if not M.leads(turn) or not M.leads(W.other(turn)) then turn = M.leads("axis") and "axis" or "allied" end
  if not M.leads(turn) or W.missions.unaware(turn) then return end
  local side, st = turn, state(turn)
  if side == "axis" or not M.leads("axis") then odd = not odd end
  if odd then E.look(side, st) end
  local job = jobs[side]
  if not job then
    if W.now() < max(HEAD_START, st.next or 0) or side == "allied" and W.state.battle.leaving then return end
    job = coroutine.create(round)
    jobs[side], st.next = job, W.now() + level_of(side).think
  end
  local ok, err = coroutine.resume(job, side)
  if not ok then W.log("error: a round of the commander failed: %s", debug.traceback(job, tostring(err))) end
  if coroutine.status(job) == "dead" then jobs[side] = nil end
end, OWNER)

-- Out from under what is about to land. Whoever is hand to hand with somebody stays, and those in the air don't care.
W.every(0.4, function()
  if not battle() then return end
  for _, side in ipairs({ "allied", "axis" }) do
    local wait = M.leads(side) and not W.missions.unaware(side) and level_of(side).dodges
    local st, others = wait and state(side), nil
    for _, mark in ipairs(wait and W.cards.kit.state().marks or {}) do
      if mark.side ~= side and W.now() >= mark.from + wait and W.now() < mark.till then
        others = others or taken(side)
        for _, g in ipairs(G.all(side)) do
          local m = st.groups[g.id]
          local x, y = G.centre(g)
          if m and x and (m.dodge or 0) < W.now() and not moved_by_others(g, others) and not V.riding(g) then
            local tx, ty, out = Moves.out_of(side, x, y)
            local close = false
            if out then A.near(x, y, 110, function() close = true return true end, W.other(side)) end
            if out and not close and G.order(g, { x = tx, y = ty, run = true }) then
              m.x, m.y, m.at, m.pace, m.leap = tx, ty, nil, nil, nil
              m.dodge = W.now() + min(6, max(2, mark.till - W.now()))
            end
          end
        end
        break                                                     -- out_of looks at all of them
      end
    end
  end
end, OWNER)
W.on("group_in", function(g)
  if W.now() > 10 and W.side(W.other(g.side)) then state(W.other(g.side)).answered = true end
end, OWNER)

W.on("battle_start", function()
  jobs = {}
  E.reset()
end, OWNER)

return M
