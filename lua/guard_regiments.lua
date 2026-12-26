-- The Guard's regiments on the field, and its commanders as people. What each regiment does is in factions/guard.lua, `origins`, who
-- the commanders are in `commanders`, and how they lead in `leanings`, which is for the director.
local W = MnB40k
local A, O, V, G = W.army, W.guard, W.vehicles, W.groups
local U = O.units
local PACK = W.armies.guard
local OWNER = "guard"
local own, distance, hold, hear, say, toward = O.own, O.distance, O.hold, O.hear, O.say, O.toward
local max, min, sqrt, floor, cos, sin, pi = math.max, math.min, math.sqrt, math.floor, math.cos, math.sin, math.pi
local chance = W.rng("commanders")

-- The numbers: distances in pixels, times in seconds. ---------------------------------------------------------------------
local N = {
  line = { least = 3, off = 34 },                              -- how many make a line, and how far one may be from his place in it
  arrive = { until_ = 45, gap = 46, wide = 120 },              -- how long the first attack can still choose its edge
  thole = { lasts = 120, first = 8, every = 1, radius = 320 },
  harrak = { waits = 240, sees = 450, past = 60, near = 90 },
  brack = { front = 120, every = 3, near = 500, again = 20 },
  marsh = { mud = 4, again = 14, mine = 25 },
  sable = { fights = 40, left = 0.6, near = 450, away = 700, gives_up = 45 },
}
local function kit() return W.conditions.kit end                -- loaded after this file
local function state()
  local st = O.state()
  st.commanders = st.commanders or {}
  return st
end
local function guards(side) return W.side(side) ~= nil and W.side(side).army == "guard" end
local function rule_of(side) return guards(side) and PACK.origins[W.side(side).origin] or {} end
local function each_side(fn) for _, side in ipairs({ "allied", "axis" }) do if guards(side) then fn(side, rule_of(side)) end end end
-- The commanders of the Guard, and of armies from other mods, who have nobody else to put them on the field.
local function commanders(side)
  local pack = W.side(side) and W.armies[W.side(side).army]
  return pack and (pack == PACK or pack.guest) and pack.commanders or {}
end
local function high() return QM.Camera.height() end
local function foremost(side)
  local best
  for _, s in ipairs(A.all(side)) do if not best or (s.x - best.x) * toward(side) > 0 then best = s end end
  return best
end

-- Regiments. ------------------------------------------------------------------------------------------------------------
O.firm[#O.firm + 1] = function(s) return A.rule(s).never_runs end

local function outfit(s)
  if not O.guard(s) then return end
  local rule = A.rule(s)
  if rule.buff and not V.is(s.wh.unit) then hold(s, rule.buff, true) end
  if rule.range then s.weapon.range = floor(s.weapon.range * rule.range + 0.5) end
end
W.on("soldier_in", outfit, OWNER)
W.on("dressed", outfit, OWNER)

-- Mud doesn't slow the hardy: neither the ground itself nor the condition that makes all of it mud.
W.on("ready", function()
  local game = slowedDown
  function _G.slowedDown(s) return game(s) and not (s and s.weapon and s.wh and A.rule(s).hardy) end
end, OWNER)
local function in_mud()
  for _, id in ipairs(W.state.battle and W.state.battle.spec.conditions or {}) do if id == "deep_mud" then return true end end
  return false
end

-- A section in a line shoots better, and one that isn't worse.
local function drill(side, names)
  for _, grp in ipairs(G.all(side)) do
    if grp.kind == "section" then
      local men = G.men(grp)
      local line = grp.shape == "line" and not grp.march and not grp.halves and #men >= N.line.least
      for _, s in ipairs(men) do
        if O.guard(s) then
          local p = s.wh.post
          local stands = line and s.moving == 0 and p ~= nil and (s.x - p.x) ^ 2 + (s.y - p.y) ^ 2 < N.line.off ^ 2
          hold(s, names[1], stands)
          hold(s, names[2], not stands)
        end
      end
    end
  end
end
W.every(0.5, function()
  each_side(function(side, rule)
    if rule.drill then drill(side, rule.drill) end
    if rule.hardy then
      local mud = in_mud()
      for _, s in ipairs(A.all(side)) do if O.guard(s) then hold(s, "used_to_mud", mud) end end
    end
    if rule.plants then
      local jungle = A.trait("jungle_fighter").tick
      for _, s in ipairs(A.all(side)) do if O.guard(s) and not A.has(s, "jungle_fighter") and not A.unit(s).commands then jungle(s) end end
    end
  end)
end, OWNER)

-- The first attack from any edge. -----------------------------------------------------------------------------------------
local function free(x, y)
  for i = 0, 24 do
    local a, r = i * 2.4, sqrt(i) * 26
    local fx, fy = max(30, min(player.endLine + 100, x + cos(a) * r)), max(24, min(high() - 24, y + sin(a) * r))
    if not QM.Obstacles.at(fx, fy)[1] and not QM.Map.in_building(fx, fy) then return fx, fy end
  end
  return x, y
end
--- The spot on the edge of the map nearest to this one, and which way in is from there.
local function to_edge(x, y)
  local left, right, top, bottom = x, player.endLine - x, y, high() - y
  local least = min(left, right, top, bottom)
  if least == top then return x, 40, 0, 1 elseif least == bottom then return x, high() - 40, 0, -1
  elseif least == left then return 60, y, 1, 0 end
  return player.endLine - 40, y, -1, 0
end
--- Puts a group down at the edge of the map nearest to a spot, and lets it walk in a little.
function O.arrive(grp, x, y)
  local ex, ey, ix, iy = to_edge(x, y)
  local men = G.men(grp)
  if not men[1] then return false end
  local gap = grp.kind == "vehicle" and N.arrive.wide or N.arrive.gap
  for i, s in ipairs(men) do
    local k = (i % 2 == 0 and 1 or -1) * floor(i / 2) * gap
    s.x, s.y = free(ex - iy * k, ey + ix * k)
    s.targetx, s.targety, s.moving = s.x, s.y, 0
    if s.wh.post then s.wh.post.x, s.wh.post.y = s.x, s.y end
    QM.AI.clear(s)
  end
  grp.order, grp.march, grp.halves = nil, nil, nil
  return G.order(grp, { x = ex + ix * 130, y = ey + iy * 90, face = math.deg(math.atan2(iy, ix)) })
end
-- Whether it can still choose: it hasn't fought, and hasn't chosen.
local function can_arrive(grp)
  local st = O.state()
  return rule_of(grp.side).edges and W.now() <= N.arrive.until_ and not (st.arrived and st.arrived[tostring(grp.id)])
end
--- The first attack of a group comes from the edge nearest to this spot. False when it is too late for that.
function O.first_attack(grp, x, y)
  if not can_arrive(grp) then return false end
  local st = O.state()
  st.arrived = st.arrived or {}
  st.arrived[tostring(grp.id)] = true
  return O.arrive(grp, x, y)
end
W.on("ready", function()
  QM.Hud.button(W.id("first_attack"), {
    row = "orders", order = 7, label = "Come from", name = "Come from another edge", key = ".",
    text = "Click anywhere near an edge of the map, and the group begins the battle there. Only in the first 45 seconds, and once for each group.",
    target = { kind = "spot" },
    shown_if = function()
      if not W.side("allied") or not rule_of("allied").edges or W.hands.soldier() then return false end
      for _, grp in ipairs(W.hands.selected()) do if can_arrive(grp) then return true end end
      return false
    end,
    on_click = function(t)
      local n, any = 0, false
      for _, grp in ipairs(W.hands.selected()) do
        if O.first_attack(grp, t.x + n * 260, t.y) then n, any = n + 1, true end
      end
      return any
    end,
  })
end, OWNER)

-- A strip at the top or the bottom of the map that is far enough from everybody on the other side and nearest to them, or to
-- supplies that somebody has left out.
local function unwatched(side, away)
  local foe, spots = W.other(side), {}
  if W.state.battle then
    for _, w in ipairs(W.state.battle.queue[foe]) do
      if w.at <= 0 then
        local b = W.battle.box(w.from or (foe == "allied" and "attacker_start" or "defender_start"), foe)
        spots[#spots + 1] = { x = (b[1] + b[3]) / 2, y = (b[2] + b[4]) / 2 }
      end
    end
  end
  for _, s in ipairs(A.all(foe)) do spots[#spots + 1] = s end
  local bait
  for _, a in ipairs(W.cards.kit.state().areas) do if a.kind == "crate" and a.side == foe then bait = a end end
  local best, least, bx, by
  for share = 0.12, 0.9, 0.06 do
    for _, y in ipairs({ 40, high() - 40 }) do
      local x, d = player.endLine * share, 1e9
      for _, p in ipairs(spots) do d = min(d, sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2)) end
      if d >= away then
        local cost = bait and sqrt((bait.x - x) ^ 2 + (bait.y - y) ^ 2) or d + chance() * 200
        if not least or cost < least then best, least, bx, by = true, cost, x, y end
      end
    end
  end
  if best then return bx, by end
end

-- Commanders. -----------------------------------------------------------------------------------------------------------
-- By id: before(side, queue) changes who waits outside, before anybody is put down; tick(side, c, man, dt) once a second, where man is
-- himself or nil when he can't do anything any more; dead(side, c). c is what is remembered of him, saved with the battle.
local WHO = {}

--- Makes a soldier into a commander.
function O.commander(s, id)
  local row = commanders(s.faction)[id]
  s.name, s.wh.commander, s.wh.level = W.data("commanders")[id].name, id, 3
  s.maxHealth = row.health
  if s.wh.ride then s.wh.ride.health = row.health end
  if s.dead == 0 then s.health = row.health end
  if row.look then W.looks.wear(s, W.looks.of(W.units[row.look], s.wh.origin, s.id)) end
  own(s).merciless = id == "lady_commissar_ione_brack" or nil
  state().commanders[s.faction] = { id = id, man = s.id, from = W.now() }
  return s
end
local function man_of(side)
  local c = state().commanders[side]
  local s = c and A.by_id(c.man)
  return c, s, s ~= nil and (A.fit(s) or s.wh.ride ~= nil)
end

-- A commander's name over his head, or over what he rides in.
QM.Draw.at("lights", function()
  if not W.side("allied") then return end
  local g = love.graphics
  for _, side in ipairs({ "allied", "axis" }) do
    local _, s, there = man_of(side)
    local at = there and (V.of(s) or s)
    if at and s.wh.commander and (side == "allied" or at.flagged > 0) then
      g.setFont(QM.UI.font(18))
      g.setColor(0, 0, 0, 0.85)
      g.printf(s.name, at.x - 119, at.y - 61, 240, "center")
      g.setColor(1, 0.75, 0.25)
      g.printf(s.name, at.x - 120, at.y - 62, 240, "center")
    end
  end
  g.setColor(1, 1, 1)
end, W.id("guard_commanders"))

W.on("battle_start", function(fresh)
  if not fresh or not W.state.battle then return end
  for _, side in ipairs({ "allied", "axis" }) do
    local rule = rule_of(side)
    local queue = W.state.battle.queue[side]
    local id = W.side(side).commander
    local row = id and commanders(side)[id]
    if row then
      local e = { unit = row.unit, n = 1, names = { W.data("commanders")[id].name }, levels = { 3 }, commander = id }
      if row.rides and W.state.battle.spec.type ~= "decapitation" then
        e = { unit = row.rides, n = 1, leader = row.unit, names = e.names, levels = e.levels, commander = id }
      end
      local first
      for _, w in ipairs(queue) do if w.at <= 0 then first = first or w end end
      e.from = first and first.from
      if WHO[id] and WHO[id].before then WHO[id].before(side, queue) end
      table.insert(queue, 1, { entry = e, from = e.from, at = 0 })
    end
    -- The machine's first attack comes from an edge nobody looks at. Those who already have a place keep it.
    if rule.edges and W.missions.machine(side) then
      local x, y = unwatched(side, N.sable.away)
      local n = 0
      for _, w in ipairs(x and queue or {}) do
        if w.at <= 0 and not w.from and not w.entry.commander and not V.is(w.entry.unit) then
          n = n + 1
          if n % 2 == 1 or id == "lieutenant_sable" then w.from = { x - 450, y < 100 and 24 or y - 170, x + 450, y < 100 and 210 or y + 16 } end
        end
      end
    end
  end
end, OWNER)
W.on("group_in", function(grp, e)
  if e.commander and commanders(grp.side)[e.commander] then
    for _, id in ipairs(grp.members) do
      local s = A.by_id(id)
      if s then return O.commander(s, e.commander) end
      for _, v in ipairs(G.men(grp)) do
        local rider = v.wh.riders and V.aboard(v)[1]
        if rider then return O.commander(rider, e.commander) end
      end
    end
  end
  if e.lurks then O.lurk(grp) end
  -- Somebody sends in his reserve.
  local c = state().commanders[W.other(grp.side)]
  if c and W.now() > 10 then c.answered = true end
end, OWNER)

W.every(1, function(dt)
  each_side(function(side)
    local c, s, fit = man_of(side)
    local does = c and WHO[c.id]
    if not does then return end
    if does.tick then does.tick(side, c, fit and s or nil, dt) end
  end)
end, OWNER)
W.on("soldier_dead", function(s)
  local id = s.wh.commander
  if not id then return end
  if s.faction == "axis" and W.state.battle then W.missions.say(s.name .. " is dead") end
  if WHO[id] and WHO[id].dead then WHO[id].dead(s.faction, state().commanders[s.faction]) end
end, OWNER)
-- What a campaign wants to know of him: who can still walk has got away, and whoever lies on the field hasn't.
W.on("battle_over", function(result)
  local c, s, fit = man_of("axis")
  if not c or not W.side("axis") then return end
  result.data = result.data or {}
  result.data.commander = (fit or s and s.y >= 9999 and not s.wh.fallen) and "escaped" or "dead"
end, OWNER)

-- Colonel Thole: two minutes of shells on the ground the other side would hold, and not a second more.
WHO.colonel_ansgar_thole = {
  tick = function(side, c)
    local n, t = N.thole, W.now() - c.from
    if not c.spots then
      c.spots = {}
      local foe = W.other(side)
      if QM.Maps.areas("place")[1] then
        for _, name in ipairs({ "first", "second" }) do
          local p = W.missions.place(foe, name)
          c.spots[#c.spots + 1] = { p.x, p.y }
        end
      else
        local s = foremost(foe)
        if s then c.spots[1] = { s.x, s.y } end
      end
      for _, p in ipairs(c.spots) do W.cards.kit.mark(side, "mortar_barrage", p[1], p[2], n.first, { r = n.radius, after = n.lasts - n.first }) end
      if side == "axis" and W.state.battle then W.missions.say("Two minutes of artillery") end
    end
    if t < n.first - 3 or t > n.lasts - 3 then return end
    for _, p in ipairs(c.spots) do
      local a, d = chance() * 2 * pi, sqrt(chance()) * n.radius
      W.cards.kit.drop(side, 2 + chance(), "card_mortar", p[1] + cos(a) * d, p[2] + sin(a) * d)
    end
  end,
}

-- Major Vance: her reserve comes when yours does.
WHO.major_petra_vance = {
  before = function(side, queue)
    local held = {}
    for _, w in ipairs(queue) do if w.at > 0 and not w.call then held[#held + 1] = w end end
    if not held[1] then
      for i = #queue, max(2, floor(#queue * 2 / 3) + 1), -1 do if not queue[i].call then held[#held + 1] = queue[i] end end
    end
    for _, w in ipairs(held) do w.at, w.answers = 1e9, true end
  end,
  tick = function(side, c)
    if c.sent or not W.state.battle or not (c.answered or W.now() >= PACK.leanings.major_petra_vance.answers and W.missions.waiting(W.other(side)) == 0) then return end
    c.sent = true
    for _, w in ipairs(W.state.battle.queue[side]) do if w.answers then w.at = W.now() end end
    if side == "axis" then W.missions.say("Major Vance sends in her reserve") end
  end,
}

-- Captain Lisle: at the same minute in every battle.
WHO.captain_oswin_lisle = {
  tick = function(side, c, man)
    if c.whistled or not man or W.now() < PACK.leanings.captain_oswin_lisle.waits then return end
    c.whistled = true
    hear("whistle", man, 1)
    for _, s in ipairs(A.all(side)) do if O.guard(s) then O.hears(s, "move_move_move", man) end end
    if side == "axis" and W.state.battle then W.missions.say("Captain Lisle attacks") end
  end,
}

-- "Uncle" Harrak: half of his people lie hidden where nobody looks, let the others pass, and shoot them in the back.
WHO.uncle_dov_harrak = {
  before = function(side, queue)
    local n = 0
    for _, w in ipairs(queue) do
      if w.at <= 0 and not w.from and not V.is(w.entry.unit) and W.muster.bodies({ w.entry }) >= 3 then
        n = n + 1
        if n % 2 == 1 then w.from, w.entry.lurks = W.missions.flank(side, n % 4 == 1 and "north" or "south", 0.4, 0.6), true end
      end
    end
  end,
}
--- This group hides where it is until somebody has gone past it, comes too close or shoots at it.
function O.lurk(grp)
  kit().sleep(grp)
  for _, s in ipairs(G.men(grp)) do
    own(s).lurk = { till = W.now() + N.harrak.waits, health = s.health }
    hold(s, "hidden", true)
    QM.AI.fire(s, "hold")
  end
end
O.steps[#O.steps + 1] = function(s, o, now)
  local l = o.lurk
  if not l then return end
  local n, found = N.harrak, now >= l.till or s.health < l.health
  if QM.AI.fire_of(s) ~= "hold" then QM.AI.fire(s, "hold") end        -- not saved
  hold(s, "hidden", true)
  A.near(s.x, s.y, n.sees, function(e, d)
    found = found or d < n.near or (s.x - e.x) * toward(s.faction) > n.past and los(s.x, e.x, s.y, e.y)
    return found
  end, W.other(s.faction))
  if not found then return end
  local grp = G.of(s)
  if grp then kit().wake(grp) end
  for _, m in ipairs(grp and G.men(grp) or { s }) do
    local mine = own(m)
    if mine.lurk then
      mine.lurk, mine.first, mine.loud = nil, now + 4, now
      hold(m, "hidden", false)
      QM.AI.fire(m, "free")
      m.actionTimer = 0.1
    end
  end
  say(s, "Now!")
end

-- Lady-Commissar Brack: always the furthest forward, and nobody of hers goes back past her.
WHO.lady_commissar_ione_brack = {
  tick = function(side, c, man)
    if not man then return end
    local n, now = N.brack, W.now()
    for _, grp in ipairs(G.all(side)) do
      if grp.order and grp.order.kind == "fall_back" and now >= (c.shot or -99) + n.again then
        for _, m in ipairs(G.men(grp)) do
          if m ~= man and m.weapon and O.guard(m) and distance(m, man) < n.near then
            c.shot = now
            O.execute(man, m)
            G.stop(grp)
            break
          end
        end
      end
    end
    local grp = G.of(man)
    if not grp or now < (c.next or 0) or A.busy(man) then return end
    c.next = now + n.every
    kit().keep(grp)
    local first
    for _, s in ipairs(A.all(side)) do if s ~= man and (not first or (s.x - first.x) * toward(side) > 0) then first = s end end
    if first and (first.x - man.x) * toward(side) > -20 and distance(first, man) > n.front * 0.5 then
      kit().order(grp, { x = first.x + toward(side) * 30, y = first.y, run = true })
    end
  end,
}

-- Brigadier Marsh: everything on tracks, and what stops tracks stops him.
local function tracked(v)
  local def = V.unit(v)
  return def and v.dead ~= 1 and not (def.walks or def.flies or def.rough or def.mount)
end
local function stuck(v, seconds, text)
  v.wh.stalled = max(v.wh.stalled or 0, W.now() + seconds)
  if O.seen(v) then floatyText(v, text) end
end
WHO.brigadier_tolly_marsh = {
  tick = function(side)
    for _, v in ipairs(player.deployedVehicles) do
      if v.faction == side and v.wh and tracked(v) and v.moving == 1 and (v.wh.bogged or 0) <= W.now() and slowedDown(v) then
        v.wh.bogged = W.now() + N.marsh.again
        stuck(v, N.marsh.mud, "Bogged down")
      end
    end
  end,
}
local MINES = {}
for _, id in ipairs({ "minefield", "melta_mine", "booby_trap", "card_mine" }) do MINES[W.id(id)] = true end
QM.Events.on("explosion", function(tag, x, y)
  if not MINES[tag] or type(x) ~= "number" or not W.side("allied") then return end
  -- A moment later: vehicles.lua hides ours from the blast itself.
  W.after(0.05, function()
    each_side(function(side)
      local c = state().commanders[side]
      if not c or c.id ~= "brigadier_tolly_marsh" then return end
      for _, v in ipairs(player.deployedVehicles) do
        if v.faction == side and v.wh and tracked(v) and distance(v, { x = x, y = y }) < V.unit(v).r * 2.4 + 30 then stuck(v, N.marsh.mine, "Its track is off") end
      end
    end)
  end, OWNER)
end, W.id("guard_regiments"))

-- Lieutenant Sable: his people fight for a while, ride off the map, and come back over another edge.
WHO.lieutenant_sable = {
  tick = function(side, c)
    local n, now = N.sable, W.now()
    c.raids = c.raids or {}
    for _, grp in ipairs(G.all(side)) do
      local x, y = G.centre(grp)
      local men = G.men(grp)
      if x and men[1] and men[1].weapon and not V.riding(grp) then
        local key = tostring(grp.id)
        local r = c.raids[key] or { full = #men }
        c.raids[key] = r
        if r.off then
          if y < 110 or y > high() - 110 or now > r.off + n.gives_up then
            local ex, ey = unwatched(side, n.away)
            kit().wake(grp)
            if ex and now <= r.off + n.gives_up then O.arrive(grp, ex, ey) end
            c.raids[key] = { full = #men }
          end
        else
          if not r.from then A.near(x, y, n.near, function() r.from = now return true end, W.other(side)) end
          if r.from and (now - r.from > n.fights or #men <= r.full * n.left) then
            r.off = now
            kit().keep(grp)
            kit().order(grp, { x = x - toward(side) * 100, y = y < high() / 2 and 30 or high() - 30, run = true })
          end
        end
      end
    end
  end,
}

-- The Old Man of Slagside: without him they go home.
WHO.the_old_man_of_slagside = {
  dead = function(side, c)
    c.home = true
    local s = foremost(side)
    if s then say(s, "The Old Man is dead. Let's go home!") end
  end,
  tick = function(side, c)
    if not c.home then return end
    local x = side == "allied" and 60 or player.endLine + 60
    for _, s in ipairs({ unpack(A.all(side)) }) do
      if (s.x - x) * toward(side) < 60 then
        if W.state.battle then W.battle.off(s) end
      else
        A.busy(s, 2)
        if not QM.AI.order(s) then QM.AI.move(s, x, s.y, true) end
      end
    end
  end,
}
return N
