-- The swarm's later monsters, and the tunnels that those who dig leave behind them.
-- A tunnel is one of W.state.swarm.tunnels: { id, side, by, x1, y1, x2, y2 }. Whoever is inside one is in .inside.
local W = MnB40k
local A, G, V, S = W.army, W.groups, W.vehicles, W.swarm
local K = S.kit
local OWNER = W.id("swarm_monsters")
local own, on, ours, apart, act, seen, leader = K.own, K.on, K.ours, K.apart, K.act, K.seen, K.leader
local cos, max, min, pi, sin, sqrt, atan2 = math.cos, math.max, math.min, math.pi, math.sin, math.sqrt, math.atan2

-- The numbers. Distances are pixels, times seconds. -------------------------------------------------------------------
local TUNNEL = {
  far = 1000, most = 4,                              -- how many a side keeps open
  least = 150,                                       -- a shorter one falls in at once
  mouth = 32, faster = 2,                            -- how near one has to come to go in, and times its speed below
  worth = 150,                                       -- pixels it has to save, or nobody bothers
  brood = 450,                                       -- those of its brood this near go in after a node
}
local COLLAPSE = { mouth = 70, hurts = 80, down = 2 }
local VEIL = { radius = 150, lasts = 12, takes = 0.6 }                   -- a Psychophage's cloud: what shots still do
local DRAIN = { radius = 160, every = 2, health = 12, morale = 10 }      -- a Maleceptor
local NORN = { takes = 0.5, harder = 1.5, faster = 1.2, near = 220, grab = 70, grabs = 12, room = 260 }     -- near: still at the place. grab: from so near, once in so many seconds. room: it braces itself while nobody is nearer
local SPORE = { sees = 450, air = 90, hits = 3, touch = 16, hurts = 220 }

local function officer(e)
  local unit = A.unit(e)
  return unit ~= nil and (unit.commands or unit.leads or unit.node or e.wh.commander or unit.id == W.armies[unit.army].roles.leader) and true or false
end

-- Tunnels. ------------------------------------------------------------------------------------------------------------
local function tunnels() return W.state.swarm and W.state.swarm.tunnels or {} end
local function inside() return W.state.swarm and W.state.swarm.inside or {} end
local function length(t) return sqrt((t.x2 - t.x1) ^ 2 + (t.y2 - t.y1) ^ 2) end
-- Its two ends as one who goes in at the first, or at the second.
local function ends(t, back)
  if back then return t.x2, t.y2, t.x1, t.y1 end
  return t.x1, t.y1, t.x2, t.y2
end
local function saves(t, back, s, x, y)
  local mx, my, ox, oy = ends(t, back)
  local way = sqrt((mx - s.x) ^ 2 + (my - s.y) ^ 2) + length(t) / TUNNEL.faster + sqrt((ox - x) ^ 2 + (oy - y) ^ 2)
  return sqrt((x - s.x) ^ 2 + (y - s.y) ^ 2) - way
end
local function find(id) for i, t in ipairs(tunnels()) do if t.id == id then return t, i end end end
local function fits(s) return s.creature == nil or not A.unit(s).monster and s.creature.z < 20 and s.creature.zone ~= "held" end
local function dust(x, y, n) for i = 1, n or 1 do QM.Particles.spawn("wh_dust", x + cos(i * 2.4) * i * 4, y + sin(i * 2.4) * i * 4) end end

--- Sends one through a tunnel of its side when that is the shorter way. False when it goes over the ground.
function S.through(s, x, y)
  if not fits(s) then return false end
  local best, most, back = nil, TUNNEL.worth, nil
  for _, t in ipairs(tunnels()) do
    if t.side == s.faction then
      for _, from in ipairs({ false, true }) do
        local n = saves(t, from, s, x, y)
        if n > most then best, most, back = t, n, from end
      end
    end
  end
  if not best then return false end
  local mx, my = ends(best, back)
  own(s).via = { id = best.id, back = back }
  Creatures.post(s, mx, my, 60)
  QM.AI.move(s, mx, my, true)
  return true
end

local UNDER = -4000                                  -- men wait there, like those of the card Tunnel Swarm: nothing sees or hits them
local function go_in(s, t, back)
  local st, o = K.state(), own(s)
  st.inside = st.inside or {}
  local mx, my = ends(t, back)
  local speed = max(40, s.speed) * TUNNEL.faster
  if s.creature then Creatures.stop(s) end
  st.inside[#st.inside + 1] = { id = s.id, tunnel = t.id, back = back, at = 0, len = length(t) / speed, gx = not s.creature and o.goal and o.goal.x or nil, gy = o.goal and o.goal.y }
  o.via, o.below, o.goal = nil, true, nil
  QM.AI.clear(s)
  dust(mx, my, 2)
  -- Its brood comes after it.
  if s.creature and A.unit(s).node then
    for _, m in ipairs(S.brood(s)) do
      if fits(m) and not own(m).below and (m.x - mx) ^ 2 + (m.y - my) ^ 2 < TUNNEL.brood ^ 2 then
        own(m).via = { id = t.id, back = back }
        QM.AI.move(m, mx, my, true)
      end
    end
  end
end
local function come_out(s, p, x, y)
  local o = own(s)
  o.below = nil
  o.out = W.now() + 8
  x, y = max(24, x + cos(s.id * 2.4) * 22), max(24, min(QM.Camera.height() - 24, y + sin(s.id * 2.4) * 22))
  s.x, s.y, s.targetx, s.targety = x, y, x, y
  dust(x, y, 2)
  if s.creature then
    s.creature.freeze = nil
    Creatures.Body.put(s, 0)
    Creatures.Field.goal(s, x, y)
    Creatures.post(s)
    if o.post then K.send(s, o.post.x, o.post.y) end
  else
    s.actionTimer = 0.2
    if p.gx then QM.AI.move(s, p.gx, p.gy, true) end
  end
end
W.every(0, function(dt)
  local list = inside()
  for i = #list, 1, -1 do
    local p = list[i]
    local s, t = A.by_id(p.id), find(p.tunnel)
    p.at = p.at + dt
    if not s or s.dead ~= 0 or not t then table.remove(list, i)
    else
      local x1, y1, x2, y2 = ends(t, p.back)
      local k = min(1, p.at / max(0.1, p.len))
      local x, y = x1 + (x2 - x1) * k, y1 + (y2 - y1) * k
      if k >= 1 then
        table.remove(list, i)
        come_out(s, p, x, y)
      elseif s.creature then
        s.x, s.y = x, y
        s.creature.h, s.creature.freeze, s.creature.deaf = atan2(y2 - y1, x2 - x1), 0.5, 0
        if s.creature.z > -20 then Creatures.Body.put(s, -20) end
      else
        s.x, s.y, s.targetx, s.targety, s.targetPointer, s.aim, s.actionTimer = x, UNDER, x, UNDER, 0, 0, 0.5
      end
    end
  end
end, OWNER)
-- Who stands at a mouth and wants to get to the other side. A man of the enemy's goes in after them when it is on his way.
W.every(0.25, function()
  for _, t in ipairs(tunnels()) do
    for _, back in ipairs({ false, true }) do
      local mx, my = ends(t, back)
      A.near(mx, my, TUNNEL.mouth, function(s)
        local o = s.wh and own(s)
        if not o or o.below or on(o.out) then return end
        if s.creature then
          if s.faction == t.side and o.via and o.via.id == t.id and o.via.back == back then go_in(s, t, back) end
        elseif s.faction ~= t.side and s.weapon and s.pinned == 0 then
          local order = QM.AI.order(s)
          local goal = order and order.move or s.wh.post
          if goal and saves(t, back, s, goal.x, goal.y) > TUNNEL.worth then
            o.goal = { x = goal.x, y = goal.y }
            go_in(s, t, back)
          end
        end
      end)
    end
  end
end, OWNER)

local LEAVES = { hyperadapted_ravener = true, trygon = true }
Creatures.on("move_start", function(s, move)
  if move == "burrow" and s.wh and LEAVES[s.wh.unit] then own(s).mouth = { x = s.x, y = s.y } end
end, OWNER)
Creatures.on("move_end", function(s, move, how)
  local o = s.wh and s.wh.swarm
  if move ~= "surface" or not (o and o.mouth) then return end
  local mouth = o.mouth
  o.mouth = nil
  if how == "dead" or apart(s, mouth) < TUNNEL.least then return end
  local st = K.state()
  st.tunnels, st.dug = st.tunnels or {}, (st.dug or 0) + 1
  local n, first = 0, nil
  for i, t in ipairs(st.tunnels) do if t.side == s.faction then n, first = n + 1, first or i end end
  if n >= TUNNEL.most then
    -- The oldest falls in, once nobody is in it.
    local busy = false
    for _, p in ipairs(inside()) do busy = busy or p.tunnel == st.tunnels[first].id end
    if not busy then table.remove(st.tunnels, first) end
  end
  st.tunnels[#st.tunnels + 1] = { id = st.dug, side = s.faction, by = s.id, x1 = mouth.x, y1 = mouth.y, x2 = s.x, y2 = s.y }
end, OWNER)

local tunnel = A.skill("tunnel")
W.trait("hyperadapted_ravener", {})
W.skill("long_tunnel", {
  aim = "ground", range = TUNNEL.far, cooldown = 25, use = "all", run = tunnel.run,
  want = function(g, view)
    -- Past whoever is furthest off, so that the others come up behind him.
    local s = leader(g)
    local _, foe, d = seen(view, s, TUNNEL.far - 100, function(_, far) return far > 300 and far end)
    if foe then return 0.65, foe.x + (foe.x - s.x) / d * 80, foe.y + (foe.y - s.y) / d * 80 end
  end,
})
W.on("ready", function() _G.wh_skills_tyranids_long_tunnel = _G.wh_skills_tyranids_tunnel end, OWNER)

-- The enemies at the mouths of a tunnel and in it.
local function trapped(t)
  local list, below = {}, {}
  for _, p in ipairs(inside()) do
    local s = p.tunnel == t.id and A.by_id(p.id)
    if s and s.faction ~= t.side then below[#below + 1] = s end
  end
  for _, back in ipairs({ false, true }) do
    local x, y = ends(t, back)
    A.near(x, y, COLLAPSE.mouth, function(s) list[#list + 1] = s end, W.other(t.side))
  end
  return below, list
end
local function of(s)
  local best
  for _, t in ipairs(tunnels()) do if t.by == s.id then best = t end end
  return best
end
W.skill("collapse", {
  aim = "none", cooldown = 20, level = 2,
  can = function(s) return of(s) ~= nil end,
  run = function(s)
    local t = of(s)
    local below, near = trapped(t)
    -- Its own get out at the end they were heading for.
    local list = inside()
    for i = #list, 1, -1 do
      local p = list[i]
      local m = p.tunnel == t.id and A.by_id(p.id)
      if m then
        table.remove(list, i)
        local _, _, x, y = ends(t, p.back)
        come_out(m, p, x, y)
      end
    end
    for _, e in ipairs(below) do QM.Damage.kill(e, { kind = "collapse", by = s, sure = true }) end
    for _, e in ipairs(near) do
      A.hurt(e, COLLAPSE.hurts, { kind = "collapse", by = s, pen = 1 })
      if A.fit(e) and not e.creature then
        e.state, e.stateTimer, e.actionTimer, e.aim, e.pinned = "pinned", COLLAPSE.down, COLLAPSE.down + 0.2, 0, 1
      end
    end
    local _, i = find(t.id)
    table.remove(tunnels(), i)
    local n = math.floor(length(t) / 60)
    for k = 0, n do dust(t.x1 + (t.x2 - t.x1) * k / n, t.y1 + (t.y2 - t.y1) * k / n, 3) end
    QM.Sounds.play("rockDestroyed", min(1, stepScale(s) + 0.2))
    K.gesture(s)
  end,
  want = function(g)
    local t = of(leader(g))
    if not t then return end
    local below, near = trapped(t)
    local n = 2 * #below + #near
    if n >= 2 then return min(1, 0.3 + n / 8) end
  end,
})

-- Psychophage. --------------------------------------------------------------------------------------------------------
W.on("ready", function()
  Creatures.rule(W.id("psychophage"), { target = function(_, foe, score)
    if foe.wh and foe.weapon and (A.has(foe, "psyker") or officer(foe)) then return score * 4 end
  end }, OWNER)
end, OWNER)
Creatures.on("move_contact", function(s, move)
  if not (s.wh and ours(s)) then return end
  if move == "scream" then own(s).screamed = W.now() end
  if move ~= "shroud" then return end
  local st = K.state()
  st.veils = st.veils or {}
  st.veils[#st.veils + 1] = { side = s.faction, x = s.x, y = s.y, till = W.now() + VEIL.lasts }
end, OWNER)
W.every(1, function()
  local list = W.state.swarm and W.state.swarm.veils or {}
  for i = #list, 1, -1 do if not on(list[i].till) then table.remove(list, i) end end
end, OWNER)

-- Maleceptor: health, and a moment later nerve. -----------------------------------------------------------------------
W.trait("maleceptor", { every = DRAIN.every / 2, tick = function(s)
  local o = own(s)
  o.second = not o.second
  if o.second then o.drained = W.now() end
  A.near(s.x, s.y, DRAIN.radius, function(m)
    if o.second then A.hurt(m, DRAIN.health, { kind = "aura", by = s })
    elseif not m.creature then K.frighten(m, DRAIN.morale) end
  end, W.other(s.faction))
end })

-- Norn Emissary. ------------------------------------------------------------------------------------------------------
local function man(id) return id and K.find(id) end
-- Whether it's doing what it was given to do.
local function bent(s)
  local p = s.wh.swarm and s.wh.swarm.purpose
  if not p then return false end
  if p.id then return true end
  return (s.x - p.x) ^ 2 + (s.y - p.y) ^ 2 < NORN.near ^ 2
end
--- Gives a Norn Emissary its one enemy, or its one place.
function S.purpose(s, target, x, y)
  if target then
    own(s).purpose = { id = target.id }
    QM.AI.clear(s)
    QM.AI.target(s, target)
    own(s).post = nil
    Creatures.post(s, target, 400)
    s.creature.foe = target.id
  else
    own(s).purpose = { x = x, y = y }
    K.send(s, x, y)
    Creatures.post(s, x, y, NORN.near * 0.8)
  end
  K.pace(s)
end
W.trait("norn_emissary", {})
W.every(0.5, function()
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(W.side(side).army == "tyranids" and A.all(side) or {}) do
      local p = s.wh.unit == "norn_emissary" and s.wh.swarm and s.wh.swarm.purpose
      local foe = p and p.id and man(p.id)
      if p and p.id then
        if not foe or foe.dead ~= 0 or foe.health <= 0 then
          s.wh.swarm.purpose = nil
          K.pace(s)
          K.stay(s)
        elseif foe.y > -1000 then
          s.creature.foe = foe.id
          local order = QM.AI.order(s)
          if apart(s, foe) > 300 then
            if not (order and order.move and (order.move.x - foe.x) ^ 2 + (order.move.y - foe.y) ^ 2 < 120 ^ 2) then QM.AI.move(s, foe.x, foe.y, true) end
          elseif not order or order.target ~= foe then
            QM.AI.clear(s)
            QM.AI.target(s, foe)
          end
          local o = own(s)
          if foe.weapon and apart(s, foe) < NORN.grab and not on(o.grabbed) and not Creatures.busy(s) and Creatures.act(s, "seize", foe.x, foe.y, foe) then
            o.grabbed = W.now() + NORN.grabs
          end
        end
      elseif p then
        -- At its place it stands braced until somebody comes close.
        local close = false
        A.near(s.x, s.y, NORN.room, function(e) close = e.flagged > 0 or e.faction == "allied" return close end, W.other(side))
        local busy = Creatures.busy(s)
        if busy == "hold_place" and close then Creatures.stop(s)
        elseif not busy and not close and not s.creature.order and (s.x - p.x) ^ 2 + (s.y - p.y) ^ 2 < 40 ^ 2 then Creatures.act(s, "hold_place", s.x, s.y) end
      end
    end
  end
end, OWNER)
local told = S.told
function S.told(s)
  told(s)
  if s.wh.unit == "norn_emissary" and own(s).purpose then
    own(s).purpose = nil
    K.pace(s)
  end
end
S.paces[#S.paces + 1] = function(s, o) return o.purpose and bent(s) and NORN.faster end
W.skill("one_enemy", {
  aim = "enemy", range = 900, cooldown = 30, level = 1,
  can = function(_, _, _, target) return target ~= nil end,
  run = function(s, _, _, target)
    S.purpose(s, target)
    K.gesture(s)
  end,
  want = function(g, view)
    local s = leader(g)
    if own(s).purpose then return end
    local _, foe, worth = seen(view, s, 880, function(e) return e.wh and A.unit(e) and (officer(e) and 60 or 0) + (A.unit(e).cost or 0) end)
    if foe then return min(0.9, 0.4 + worth / 150), foe.x, foe.y, foe end
  end,
})
W.skill("one_place", {
  aim = "ground", range = 900, cooldown = 30, level = 1,
  run = function(s, x, y)
    S.purpose(s, nil, x, y)
    K.gesture(s)
  end,
  want = function(g)
    local s = leader(g)
    if own(s).purpose then return end
    for _, goal in ipairs(W.goals(g.side)) do
      if goal.act == "stand" and (goal.x - s.x) ^ 2 + (goal.y - s.y) ^ 2 < 850 ^ 2 then return 0.7, goal.x, goal.y end
    end
  end,
})

-- Mucolid Spore: up to whatever flies, or a walker, and there it bursts. ----------------------------------------------
local function walker(v) return V.is(v.wh and v.wh.unit) and (V.unit(v).walks or (V.unit(v).text or ""):find("[Ww]alker")) and true or false end
W.trait("mucolid_spore", { every = 0.25, tick = function(s)
  local side = W.other(s.faction)
  for _, a in ipairs(W.cards.air()) do
    if a.side == side and not a.down and (a.x - s.x) ^ 2 + (a.y - s.y) ^ 2 < SPORE.air ^ 2 then
      W.cards.hit(a, SPORE.hits)
      createExplosion(W.id("mucolid"), s.x, s.y, s)
      QM.Damage.kill(s, { kind = "burst", sure = true })
      return
    end
  end
  local best, least = nil, SPORE.sees
  for _, v in ipairs(player.deployedVehicles) do
    if v.faction == side and v.dead ~= 1 and v.wh and not v.wh.disabled and walker(v) and apart(s, v) < least then best, least = v, apart(s, v) end
  end
  if not best then
    if own(s).rises then
      own(s).rises = nil
      QM.AI.clear(s)
    end
    return
  end
  if select(3, Creatures.Body.hull(best, s.x, s.y)) <= SPORE.touch then
    V.hurt(best, SPORE.hurts, { kind = "blast", pen = 3, by = s, x = s.x, y = s.y })
    createExplosion(W.id("mucolid"), s.x, s.y, s)
    QM.Damage.kill(s, { kind = "burst", sure = true })
    return
  end
  local r = own(s).rises
  if not r or (r.x - best.x) ^ 2 + (r.y - best.y) ^ 2 > 30 ^ 2 then
    own(s).rises = { x = best.x, y = best.y }
    QM.AI.move(s, best.x, best.y, true)
  end
end })

-- Wounds. -------------------------------------------------------------------------------------------------------------
QM.Damage.on(function(s, amount, source)
  local by = source.by
  if by and by ~= s and by.creature and by.wh and by.wh.unit == "norn_emissary" and source.kind == "melee" and bent(by) then amount = amount * NORN.harder end
  if not (s.creature and s.wh) then return amount end
  if s.wh.unit == "norn_emissary" and bent(s) then amount = amount * NORN.takes end
  if source.kind == "shot" or source.kind == "blast" then
    for _, v in ipairs(W.state.swarm and W.state.swarm.veils or {}) do
      if v.side == s.faction and on(v.till) and (v.x - s.x) ^ 2 + (v.y - s.y) ^ 2 < VEIL.radius ^ 2 then return amount * VEIL.takes end
    end
  end
  return amount
end, OWNER)

-- How it looks. -------------------------------------------------------------------------------------------------------
local g_ = love.graphics
local VIOLET, RED = K.VIOLET, K.RED
local function hole(x, y)
  g_.setColor(0.33, 0.26, 0.18, 0.9)
  g_.ellipse("fill", x, y, 30, 24)
  g_.setColor(0.2, 0.15, 0.1, 1)
  g_.ellipse("fill", x + 1, y + 1, 24, 18)
  g_.setColor(0.04, 0.03, 0.03, 1)
  g_.ellipse("fill", x + 2, y + 2, 18, 13)
  g_.setColor(0.45, 0.36, 0.25, 0.9)
  for i = 1, 9 do g_.circle("fill", x + cos(i * 0.7) * 29, y + sin(i * 0.7) * 23, 3 + i % 3) end
end
S.grounds[#S.grounds + 1] = function(now)
  for _, t in ipairs(tunnels()) do
    hole(t.x1, t.y1)
    hole(t.x2, t.y2)
  end
  for _, v in ipairs(W.state.swarm and W.state.swarm.veils or {}) do
    if on(v.till) then
      local k = min(1, (v.till - now) / 3)
      for i = 1, 9 do
        local a, d = i * 2.4 + now * 0.2, VEIL.radius * sqrt(i / 9) * 0.8
        g_.setColor(0.45, 0.36, 0.55, 0.26 * k)
        K.puff(v.x + cos(a) * d, v.y + sin(a) * d, 65)
      end
    end
  end
end
S.draws[#S.draws + 1] = function(s, o, r, now)
  if s.wh.unit == "maleceptor" then
    -- It pulls at everybody around it.
    local k = o.drained and min(1, (now - o.drained) / 0.8) or 1
    g_.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.18)
    g_.circle("line", s.x, s.y, DRAIN.radius)
    if k < 1 then
      A.near(s.x, s.y, DRAIN.radius, function(m)
        g_.setColor(VIOLET[1], VIOLET[2], VIOLET[3], 0.8 * (1 - k))
        g_.line(m.x + (s.x - m.x) * k * 0.6, m.y + (s.y - m.y) * k * 0.6, m.x + (s.x - m.x) * min(1, k * 0.6 + 0.35), m.y + (s.y - m.y) * min(1, k * 0.6 + 0.35))
      end, W.other(s.faction))
    end
  end
  local since = o.screamed and now - o.screamed
  if since and since < 0.8 then
    local GREEN = K.GREEN
    for i = 0, 2 do
      g_.setLineWidth(5 - i)
      g_.setColor(GREEN[1], GREEN[2], GREEN[3], (0.8 - since) * (1 - i * 0.25))
      g_.circle("line", s.x, s.y, max(1, 220 * sqrt(since / 0.8) - i * 20))
    end
    g_.setLineWidth(1.5)
  end
  if o.purpose then
    local p = o.purpose
    local foe = p.id and man(p.id)
    local x, y = foe and foe.x or p.x, foe and foe.y or p.y
    if bent(s) then
      g_.setLineWidth(2.5)
      K.arc(VIOLET, 0.8, s, r * 1.1, now, now + 2.4)
      K.arc(VIOLET, 0.8, s, r * 1.1, now + pi, now + pi + 2.4)
      g_.setLineWidth(1.5)
    end
    if x and y > -1000 then
      g_.setColor(RED[1], RED[2], RED[3], 0.8)
      g_.circle("line", x, y, foe and 22 or 40)
      for i = 0, 3 do
        local a = i * pi / 2
        g_.line(x + cos(a) * 14, y + sin(a) * 14, x + cos(a) * 30, y + sin(a) * 30)
      end
    end
  end
end
