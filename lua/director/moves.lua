-- How one group does its part of the commander's plan, by orders the player could give it too: where it stands, how it comes on,
-- whom it shoots at, when it goes back, who rides and what stays behind whom.
--
-- e is a group as this round sees it: g, m, x, y, n, kind, worth, reach, close, goal, front. m is what is remembered of it, saved
-- with the battle: full (its people at its strongest), goal, slot (its place beside the others), x and y (where it was sent), reserve, rests,
-- way, leg and wide (round a flank, and how far in from its edge), feeler, parked (it waits for a ride), dodge (until when it gets out from
-- under something) ...
local W = MnB40k
local A, G, V = W.army, W.groups, W.vehicles
local E = require("mud_and_blood_40000/director/view")
local M = {}
local abs, atan2, cos, deg, max, min, pi, sin, sqrt = math.abs, math.atan2, math.cos, math.deg, math.max, math.min, math.pi, math.sin, math.sqrt

local SAME = 120                      -- a new spot this near to the last one is no new order
local STUCK = 8                       -- seconds without a step until it is told again
local LEAP = 330                      -- how far a section goes while the others stand and fire
local DANGER = 1100                   -- how near enemies are when it stops marching and goes from cover to cover
local PRESS = 9                       -- seconds of shooting from one place
local AGAIN = 12                      -- and of going for the same enemy before it looks for another one
local BACK = 1000                     -- how far a broken group goes
local HANDS = 130                     -- how near is hand to hand
local REST = 40                       -- and how long it stays there
local ABREAST = { place = 240, close = 170, lane = 330 }     -- pixels between two groups side by side: at a goal, there for those who fight hand
                                      -- to hand, and on the way
local LANE = { from = 900, to = 620 } -- how far before a goal the lanes end, and where they lead to
local FLANK = 170                     -- between two groups that go round the same side
local TANKS = { behind = 500, near = 250 }        -- how far tanks may be behind before the people they belong to stop, and slow down
local RIDE = { from = 1500, near = 700, short = 480, wait = 30 }      -- how long a way is worth a ride, how near the vehicle has to be, how far
                                      -- before the enemy they get out, and how long it waits for them
local ALERT = 600                     -- how near somebody has to be until those who wait for the word fight
local EARLY = 450                     -- an artillery piece with somebody this near moves

local apart = E.apart
local function high() return QM.Camera.height() end
local function toward(side) return side == "allied" and 1 or -1 end
local function on_map(x, y) return max(40, min(player.endLine + 100, x)), max(60, min(high() - 60, y)) end
M.on_map = on_map
-- How it comes on: all at once in an attack to the minute, and else as its army does.
local function style(e) return e.front and e.front.sharp and "mass" or e.doctrine.moves end

-- What is about to land, or lands for a while yet. Both sides see the marks on the ground.
local function harms(mark, side)
  if mark.side == side or W.now() >= mark.till then return false end
  local card = W.cards.card(mark.id)
  return card ~= nil and (card.calls == "artillery" and mark.r or mark.x2) ~= nil
end
--- The nearest spot outside everything the enemy is about to hit, for one who would stand at x, y. The third value: whether that is another one.
function M.out_of(side, x, y)
  local moved = false
  for _, m in ipairs(W.cards.kit.state().marks) do
    if harms(m, side) then
      if m.x2 then
        local wide = (m.wide or 30) + 90
        if x > min(m.x, m.x2) - 60 and x < max(m.x, m.x2) + 60 and abs(y - m.y) < wide then
          local up = y < m.y and m.y - wide > 60 or m.y + wide > high() - 60
          y, moved = m.y + (up and -1 or 1) * (wide + 40), true
        end
      else
        local dx, dy = x - m.x, y - m.y
        local d, r = sqrt(dx * dx + dy * dy), m.r + 60
        if d < r then
          if d < 20 then dx, dy, d = -toward(side), 0, 1 end
          x, y = on_map(m.x + dx / d * (r + 50), m.y + dy / d * (r + 50))
          if (x - m.x) ^ 2 + (y - m.y) ^ 2 < r * r then x, y = on_map(m.x - toward(side) * (r + 50), m.y) end
          moved = true
        end
      end
    end
  end
  return x, y, moved
end

-- Orders. -----------------------------------------------------------------------------------------------------------------
-- The spot near a place that has most cover, for a group that will stand there.
local function covered(x, y)
  local near = {}
  for _, g in ipairs(player.groundType) do
    if (g.cover or 0) > 0 then
      local cx, cy = g.x, g.y
      if (g.radius or 0) == 0 then cx, cy = g.x + (g.width or 0) / 2, g.y + (g.length or 0) / 2 end
      if abs(cx - x) < 230 and abs(cy - y) < 230 then near[#near + 1] = { cx, cy, g.cover } end
    end
  end
  if not near[1] then return x, y end
  local best, bx, by = 0, x, y
  for i = 0, 8 do
    local r, a = i == 0 and 0 or 105, i * pi / 4
    local px, py = on_map(x + cos(a) * r, y + sin(a) * r)
    local score = i == 0 and 25 or 0
    for _, c in ipairs(near) do if (c[1] - px) ^ 2 + (c[2] - py) ^ 2 < 95 ^ 2 then score = score + c[3] end end
    if score > best and not QM.Obstacles.at(px, py)[1] then best, bx, by = score, px, py end
  end
  return bx, by
end

--- Sends a group somewhere, unless it is there or on its way. o: run, fall_back, exact (the spot itself and no cover near it),
--- within (how far the spot may move without a new order), look = { x, y }, pace (pixels a second, for people who go with something slow).
local function go(e, x, y, o)
  o = o or {}
  local g, m, was = e.g, e.m, e.g.order
  x, y = on_map(x, y)
  -- On a ship it is on the deck of the goal, or stays on its own.
  local deck = W.decks.on() and W.decks.of(y)
  if deck and e.goal and deck ~= W.decks.of(e.goal.y) and deck ~= W.decks.of(e.y) then
    local y0, y1 = W.decks.band(e.goal.y)
    y = max(y0 + 150, min(y1 - 150, y))
  end
  if e.level.dodges then x, y = M.out_of(e.side, x, y) end
  local within = o.within or SAME
  if m.x and m.pace == o.pace and (m.x - x) ^ 2 + (m.y - y) ^ 2 < within ^ 2 then
    if apart(e, x, y) < within + 60 then return true end
    -- Digging in or a job on the way can make it forget where it was going, so one that gets no nearer is told again.
    if not m.at or apart(e, m.at[1], m.at[2]) > 25 then m.at = { e.x, e.y, W.now() } end
    if was and not was.attack and W.now() - m.at[3] < STUCK then return true end
  end
  local tx, ty = x, y
  if not o.exact and g.kind ~= "vehicle" then tx, ty = covered(x, y) end
  local face = o.look and deg(atan2(o.look.y - ty, o.look.x - tx)) or e.side == "allied" and 0 or 180
  if G.order(g, { x = tx, y = ty, run = o.run, fall_back = o.fall_back, face = face, pace = o.pace }) == false then return false end
  m.x, m.y, m.at, m.pace = x, y, nil, o.pace
  return true
end
--- It stays where it is.
local function stay(e) if not e.m.x then go(e, e.x, e.y, { within = 60 }) end end

--- At somebody. The same one for a while, or it would never get to shoot.
local function fight(e, foe)
  local o, m = e.g.order, e.m
  if o and o.attack and (o.attack == foe.id or W.now() - (m.aimed or 0) < AGAIN and e.targets[o.attack]) then return true end
  if G.order(e.g, { attack = foe }) == false then return false end
  m.x, m.y, m.aimed = nil, nil, W.now()
  m.fought = m.fought or W.now()
  return true
end

--- Whom a group would go for among those in sight: the nearest, but rather what its weapons are made for, and the best
--- commanders rather somebody who leads.
local function prey(e, far, from)
  local best, least = nil, nil
  local at = from or e
  local function ask(foe, armour)
    local d = apart(foe, at.x, at.y)
    if d > far then return end
    local cost = d + 60
    if armour > e.pen then cost = cost * (1 + armour - e.pen) elseif e.pen >= 2 and armour < 1 then cost = cost * 1.6 end
    local k = e.view.known[foe.id]
    if e.level.heads and k and k.leads then cost = cost * 0.55 end
    if not least or cost < least then best, least = foe, cost end
  end
  for _, s in ipairs(e.view.seen) do if A.fit(s) then ask(s, s.wh.armour or 0) end end
  for _, v in ipairs(e.view.vehicles) do if E.runs(v) then ask(v, v.wh.armour.front) end end
  return best, best and apart(best, e.x, e.y)
end

-- Places. -----------------------------------------------------------------------------------------------------------------
--- The k-th place out from the middle: 0, 1, -1, 2, -2. The larger, the further down the map.
local function out(k) return (k % 2 == 1 and 1 or -1) * math.floor((k + 1) / 2) end
M.out = out
-- How far up or down from the middle a group has its place among those with the same goal, so that all of them are on the map.
local function abreast(e, goal, gap, y)
  local off = out(e.m.slot or 0)
  local y0, y1 = W.decks.band(goal.y)
  local room = off < 0 and y - y0 - 90 or y1 - 90 - y
  return off * min(gap, max(0, room) / max(1, goal.wide or 1))
end
--- Where a group has its place at a goal: side by side across it, in the order in which they come.
local function place(e, goal)
  if goal.exact and e.m.slot == 0 then return goal.x, goal.y, true end
  local r, off, d = goal.r or 150, out(e.m.slot or 0), toward(e.side)
  if goal.box then
    local high_, mid = goal.box[4] - goal.box[2], (goal.box[2] + goal.box[4]) / 2
    return goal.x, mid + off * min(ABREAST.place, high_ * 0.4 / max(1, goal.wide or 1))
  end
  -- The one in the middle is in it. Those beside it stand a little further back, and out of what is meant for him.
  return goal.x + d * (goal.act == "stand" and off == 0 and 0.2 * r or 0) - d * min(3, abs(off)) * 60, goal.y + abreast(e, goal, e.close and ABREAST.close or ABREAST.place, goal.y)
end
-- The middle of the road. Nothing that stops a vehicle stands on it, and beside it a tank trap can hold one for half a minute.
local function road(e)
  if W.decks.on() then
    local y0, y1 = W.decks.band(e.y)
    return (y0 + y1) / 2
  end
  local b = W.battle.box("road")
  return (b[2] + b[4]) / 2
end
-- The nearest enemy known of, for the way it looks.
local function look_at(e)
  local _, _, k = e.view.near(e.x, e.y, 1600)
  return k
end

-- What they do. -------------------------------------------------------------------------------------------------------------
local function rest(e)
  local m, now = e.m, W.now()
  -- In a ship whoever is near may be behind a wall.
  if now - m.rests > REST and (e.view.near(e.x, e.y, 600) == 0 or W.decks.on() and (now - m.rests > 2 * REST or not prey(e, 600))) then
    m.rests, m.full, m.goal, m.reserve = nil, e.n, nil, (e.doctrine.reserve or 0) > 0 or nil
  else go(e, m.home[1], m.home[2], { fall_back = e.g.kind == "section", within = 200 }) end
end
--- Whether a group has had enough, as its army sees it. It goes back, and comes again when it has rested.
function M.breaks(e)
  local m = e.m
  if m.rests then return true end
  local least = e.doctrine.breaks or 0
  if least == 0 or e.kind ~= "foot" and e.kind ~= "guns" or m.full < 4 or e.rides then return false end
  local nerve, n = 0, 0
  for _, s in ipairs(e.men) do nerve, n = nerve + s.morale / max(1, s.maxMorale), n + 1 end
  if e.n / m.full >= least and not (n > 0 and nerve / n < 0.2) then return false end
  -- Nor does it turn its back on somebody who stands before it with a blade.
  if e.view.near(e.x, e.y, 900) == 0 or e.view.near(e.x, e.y, HANDS) > 0 then return false end
  M.back(e)
  return true
end
--- Sends a group back to rest, unless somebody is at its throat.
function M.back(e)
  if e.rides or e.view.near(e.x, e.y, HANDS) > 0 then return end
  local m = e.m
  m.rests, m.reserve, m.feeler, m.way = W.now(), nil, nil, nil
  m.home = { on_map(e.x - toward(e.side) * BACK, e.y) }
  if W.decks.on() then
    local b = W.battle.box(e.side == "allied" and "attacker_start" or "defender_start")
    m.home = { W.decks.ahead(e.x, e.y, (b[1] + b[3]) / 2, (b[2] + b[4]) / 2, BACK) }
  end
end

--- Whether a group is on its way from one cover to the next.
local function leaping(e)
  local m = e.m
  return m.leap ~= nil and W.now() - m.leap < 12 and m.x ~= nil and apart(e, m.x, m.y) > 90
end
M.leaping = leaping

-- A step on towards a spot at a goal: on a lane of its own as long as it is far, so that they don't all come down the road. An army that
-- goes by bounds does it one part after another once it is near the enemy.
local function advance(e, goal, x, y, exact)
  local f, now, m = e.front, W.now(), e.m
  local d = apart(e, x, y)
  local mass = style(e) == "mass"
  local danger = style(e) == "bounds" and (e.view.near(e.x, e.y, DANGER) > 0 or d < DANGER and e.view.near(x, y, 500) > 0)
  local near = d < 150
  if W.decks.on() then
    if apart(e, goal.x, goal.y) > LANE.from or W.decks.of(e.y) ~= W.decks.of(goal.y) then
      x, y = W.decks.before(e.x, e.y, goal.x, goal.y, LANE.to)
      y, exact, d = y + abreast(e, goal, ABREAST.close, y), nil, apart(e, x, y)
    end
  elseif abs(e.x - goal.x) > LANE.from and not m.feeler then
    x, y, exact = goal.x + (e.x > goal.x and 1 or -1) * LANE.to, goal.y + abreast(e, goal, ABREAST.lane, goal.y), nil
    d = apart(e, x, y)
  end
  if not danger or near or m.feeler then
    -- Whoever goes with tanks goes no faster than they do. Against an enemy they know of all of them do, and else the largest group.
    local pace
    if f and f.pace and e.kind == "foot" and not near and (goal.lead == e or goal.foes > 0) then
      local gap = f.tail - apart(e, goal.x, goal.y)
      if gap > TANKS.behind then return go(e, e.x, e.y, { within = 200, look = goal }) end
      if gap > 0 or m.pace and gap > -TANKS.near then pace = f.pace end
    end
    return go(e, x, y, { run = not pace and (mass or e.close and d < 700), exact = exact, look = look_at(e), pace = pace })
  end
  if leaping(e) then return true end
  m.leap = nil
  -- Against so many they shoot from where they are for a while, and leave the first word to the artillery.
  if f and (f.holds or f.moving >= max(1, math.floor(f.foot / 2))) then return stay(e) end
  local k = min(1, LEAP / d)
  if f then f.moving = f.moving + 1 end
  local lx, ly = W.decks.ahead(e.x, e.y, x, y, d * k)
  if go(e, lx, ly, { run = true, within = 60, look = look_at(e) }) then m.leap, m.fought = now, nil end
end

-- Before an attack: where they are until it is time to leave, and then in a row, out of sight, each at the head of its lane.
local function muster(e, goal)
  local f = e.front
  local home = f.waiting and not f.left
  local foe, d = prey(e, home and ALERT or 330)
  if foe and d < (home and ALERT or 330) then return fight(e, foe) end
  if home then return stay(e) end
  return go(e, f.x, e.v and road(e) or f.y + abreast(e, goal, ABREAST.lane, f.y), { within = 160, look = goal })
end

local function near_ours(e, r) return E.ours(e.side, e.x, e.y, r) end

local function take(e, goal)
  local m, f, now = e.m, e.front, W.now()
  local x, y, exact = place(e, goal)
  -- Those who reach far stop where they can shoot into it.
  if e.kind == "guns" and not goal.exact and f.foot > 1 then
    if W.decks.on() then x, y = W.decks.before(e.x, e.y, x, y, min(420, e.reach * 0.7)) else x = x - toward(e.side) * e.reach * 0.7 end
  end
  local far = e.close and 430 or e.reach * 1.15
  local foe, d = prey(e, far)
  local way = m.way and not W.decks.on() and f.ways and f.ways[m.way]
  local p = way and way[m.leg or 1]
  -- Several on the same side of the map go beside each other, the later ones further in.
  local function lane(q) return q[1], q[2] + (goal.y > q[2] and 1 or -1) * min(0.6 * abs(goal.y - q[2]), (m.wide or 0) * FLANK) end
  if p then
    local px, py = lane(p)
    if apart(e, px, py) < 190 then
      -- They wait for those in front, and for the tanks.
      if f.holds and (m.leg or 1) == 1 and not foe then return stay(e) end
      m.leg = (m.leg or 1) + 1
      p = way[m.leg]
    end
    if p and not (foe and d < 260) then
      px, py = lane(p)
      return go(e, px, py, { run = true, within = 160 })
    end
  end
  if goal.target and e.targets[goal.target] and apart(e, goal.x, goal.y) < 900 then return fight(e, e.targets[goal.target]) end
  if not foe then
    m.fought = nil
    return advance(e, goal, x, y, exact)
  end
  if e.close or e.kind == "guns" then return fight(e, foe) end
  -- They have shot from here for a while, or are so many more: closer, and again from there.
  if leaping(e) then return true end
  local fresh = now - (m.fought or now) < PRESS
  local odds = e.doctrine.odds or 1
  -- `go` calls a spot this near reached, so nobody goes any nearer to it, and they fight.
  if (not fresh or near_ours(e, 500) > 2 * odds * e.view.near(foe.x, foe.y, 400)) and apart(e, x, y) > SAME + 60
    and near_ours(e, 700) >= odds * e.view.near(foe.x, foe.y, 400) then
    if style(e) == "bounds" then
      if f.moving < max(1, math.floor(f.foot / 2)) then return advance(e, goal, x, y, exact) end
    else
      local k = min(1, 240 / apart(e, x, y))
      local lx, ly = W.decks.ahead(e.x, e.y, x, y, apart(e, x, y) * k)
      if go(e, lx, ly, { run = true, within = 60 }) then m.leap, m.fought = now, nil end
      return
    end
  end
  return fight(e, foe)
end

local function stand(e, goal)
  local x, y, exact = place(e, goal)
  if e.kind == "guns" then x = x - toward(e.side) * min(200, (goal.r or 150) * 0.7) end
  local r = (goal.r or 150) + 130
  -- Somebody is in it, or right in front of a group that fights hand to hand.
  local foe = prey(e, r, goal)
  if not foe and e.close then foe = prey(e, 330) end
  if foe and apart(e, goal.x, goal.y) < r + 500 then return fight(e, foe) end
  if e.m.x == nil and apart(e, x, y) < 260 and prey(e, e.reach) then return end       -- they shoot from where they are
  return go(e, x, y, { exact = exact, within = goal.moves and 220 or SAME, look = look_at(e) })
end

local function hurry(e, goal)
  local foe, d = prey(e, 230)
  if foe and d < 230 and not goal.who then return fight(e, foe) end
  if not goal.who and not W.decks.on() and abs(e.x - goal.x) > LANE.from then
    return go(e, goal.x + (e.x > goal.x and 1 or -1) * LANE.to, goal.y + abreast(e, goal, ABREAST.lane, goal.y), { run = true })
  end
  local y = goal.box and e.y or not goal.who and (goal.y + ((e.m.slot or 0) % 3 - 1) * min(ABREAST.place, goal.r or 150)) or goal.y
  return go(e, goal.x, y, { run = true, exact = true })
end

-- Tanks go behind people, who see for them and keep whoever has a melta charge off them.
local function with_foot(e, goal)
  if W.decks.on() then return goal.act == "stand" and stand(e, goal) or goal.act ~= "stand" and take(e, goal) end        -- no lanes in a corridor
  local lead = goal.lead
  -- Those who ride there, or are on their way round, count too before it goes alone.
  for _, o in ipairs(not lead and e.all or {}) do
    if o.kind == "foot" and not o.m.rests and not o.m.feeler and not o.m.parked and (not lead or apart(e, o.x, o.y) < apart(e, lead.x, lead.y)) then lead = o end
  end
  if not lead or lead == e then return goal.act == "stand" and stand(e, goal) or goal.act ~= "stand" and take(e, goal) end
  local foe, d = prey(e, 900)
  local dx, dy = goal.x - lead.x, goal.y - lead.y
  local l = max(1, sqrt(dx * dx + dy * dy))
  dx, dy = dx / l, dy / l
  local before = (e.x - lead.x) * dx + (e.y - lead.y) * dy         -- how far in front of them it is
  if foe and before < 60 and (d < min(850, e.reach * 0.9) or apart(e, lead.x, lead.y) < 420) then return fight(e, foe) end
  if foe and d < e.reach and before < 220 then return fight(e, foe) end
  local k = 0
  for _, o in ipairs(e.all) do if o.v and o.goal == goal and o.g.id < e.g.id then k = k + 1 end end
  -- As long as nobody is near it takes the road, one behind the other. When it has a start on them it waits.
  local d_ = goal.x > e.x and 1 or -1
  if abs(goal.x - e.x) > DANGER + 300 and e.view.near(e.x, e.y, DANGER) == 0 then
    if before > 600 then return go(e, e.x, e.y, { within = 200 }) end
    return go(e, goal.x - d_ * (DANGER + k * 170), road(e), { within = 160 })
  end
  -- Side by side behind them, each vehicle in a lane of its own.
  local side = (k % 2 == 0 and 1 or -1) * (100 + 170 * math.floor(k / 2))
  return go(e, lead.x - dx * 130 - dy * side, lead.y - dy * 130 + dx * side, { within = 170 })
end

-- One man on his own who is there for the others stays behind them.
local function aide(e)
  local best, most
  for _, o in ipairs(e.all) do
    if o ~= e and (o.kind == "foot" or o.kind == "guns" and not best) and not o.rides and not o.m.feeler and not o.m.way and not o.m.parked
      and not (e.doctrine.fuel and apart(e, o.x, o.y) > 900) then
      local score = o.n - apart(e, o.x, o.y) / 150
      if not most or score > most then best, most = o, score end
    end
  end
  if not best then return stay(e) end
  local foe, d = prey(e, 160)
  if foe and d < 160 and e.close then return fight(e, foe) end
  local bx, by = best.x, best.y
  if best.m.x and not (best.g.order and best.g.order.attack) and apart(e, best.m.x, best.m.y) < apart(e, bx, by) then bx, by = best.m.x, best.m.y end
  return go(e, bx - toward(e.side) * 70, by + 40, { within = 130 })
end

-- Transports. -----------------------------------------------------------------------------------------------------------------
local function riders(e)
  local out = {}
  for _, o in ipairs(e.v and e.all or {}) do if o.rides == e.v then out[#out + 1] = o end end
  return out
end
--- Carries people whose way is long, puts them down short of the enemy, and then does as the other vehicles.
local function carry(e, goal)
  local m, now, list = e.m, W.now(), riders(e)
  if list[1] then
    m.waits = nil
    -- The whole group is in, or those who aren't don't come any more.
    if list[1].n > 0 and list[1].g.order and list[1].g.order.board and now - (m.loads or 0) < RIDE.wait then return end
    local to = list[1].goal or goal
    if not to then return stay(e) end
    local f = list[1].front
    local x, y, d = to.x, to.y, max(1, apart(e, to.x, to.y))
    if f and f.phase == "gather" then x, y = f.x, f.y
    else
      local k = max(0, d - RIDE.short) / d
      x, y = W.decks.ahead(e.x, e.y, to.x, to.y, d * k)
    end
    if apart(e, x, y) < 150 or not W.decks.drives(e.x, e.y, x, y) or e.view.near(e.x, e.y, 620) > 0 or e.v.health < e.v.maxHealth * 0.45 then
      for _, o in ipairs(list) do
        o.m.x, o.m.rode = nil, now
        local ox, oy = place(o, to)
        go(o, o.x + (ox - o.x) * 0.25, o.y + (oy - o.y) * 0.25, { run = true })
      end
      return
    end
    return go(e, x, abs(e.x - x) > LANE.from and not W.decks.on() and road(e) or y, { within = 160 })
  end
  if m.waits then
    if now - m.loads < RIDE.wait then return end
    m.waits = nil
  end
  -- An army that only fights from its vehicles goes back for those who still wait for a ride.
  local shuttle = e.doctrine.fuel
  local room, best, least = V.room(e.v), nil, nil
  for _, o in ipairs((shuttle or e.view.near(e.x, e.y, 800) == 0) and e.all or {}) do
    local to = o.goal
    if to and (o.kind == "foot" or o.kind == "guns") and not o.rides and not o.m.rests and o.n <= room and now - (o.m.rode or -60) > 45
      and apart(o, to.x, to.y) > RIDE.from and W.decks.drives(e.x, e.y, to.x, to.y) and (shuttle and o.m.parked or apart(o, e.x, e.y) < RIDE.near) then
      local cost = apart(o, e.x, e.y) - o.n * 40
      if not least or cost < least then best, least = o, cost end
    end
  end
  if best and apart(best, e.x, e.y) > RIDE.near then return go(e, best.x, best.y, { within = 200 }) end
  if best then
    if e.g.order then G.stop(e.g) end
    if V.load(e.v, best.g) then
      m.waits, m.loads, m.x, best.m.x, best.m.rode = true, now, nil, nil, now
      return
    end
  end
  return goal and with_foot(e, goal) or nil
end

--- One order for a group, or none when it does what it should already.
function M.lead(e)
  local m, o, goal = e.m, e.g.order, e.goal
  if e.rides then return end                                       -- its vehicle sees to it
  if o and o.board and W.now() - (m.rode or 0) < RIDE.wait then return end
  if (m.dodge or 0) > W.now() then return end                       -- it is getting out from under something
  if m.rests then return rest(e) end
  if e.kind == "battery" then
    local _, _, k, d = e.view.near(e.x, e.y, EARLY)
    if k and d then return go(e, e.x - toward(e.side) * 500, e.y) end
    return stay(e)
  end
  if e.kind == "aide" and not (goal and goal.who) then return aide(e) end
  if m.reserve then
    local foe, d = prey(e, 350)
    if foe and d < 350 then return fight(e, foe) end
    return go(e, e.st.rear[1], e.st.rear[2] + ((m.slot or 0) % 2 == 0 and -1 or 1) * 110, { within = 300, look = look_at(e) })
  end
  local f = goal and e.front
  if f and f.phase == "gather" and not m.feeler and (f.waiting and not f.left or e.kind ~= "tank" and e.kind ~= "carrier") then
    if not riders(e)[1] then return muster(e, goal) end
  end
  if m.parked then
    local foe, d = prey(e, ALERT)
    if foe and d < ALERT then return fight(e, foe) end
    return stay(e)
  end
  if e.kind == "carrier" then return carry(e, goal) end
  if not goal then return stay(e) end
  if goal.act == "go" then return hurry(e, goal) end
  if e.kind == "tank" then return with_foot(e, goal) end
  if goal.act == "stand" then return stand(e, goal) end
  return take(e, goal)
end

return M
