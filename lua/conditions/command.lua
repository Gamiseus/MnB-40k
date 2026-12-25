-- Conditions about orders: who hears them, when, and who listens. What the player tells a group goes through `told` of W.condition,
-- and the Guard's Orders are asked for here.
local W = MnB40k
local A, G, O = W.army, W.groups, W.guard
local K = W.conditions.kit
local max, min, sin, pi, ceil = math.max, math.min, math.sin, math.pi, math.ceil
local g = love.graphics
local apart = K.apart
local state = W.conditions.state

-- The Guard's Orders. ---------------------------------------------------------------------------------------------------------------
local function army_loud() return W.orks.bar("axis") > 60 end
-- By the condition's id: deaf(c, s, by) is true when he doesn't hear this one's Order, mute(c, by) when he can't give any.
local DEAF, MUTE = {}, {}
local function asked(list, ...)
  for id, fn in pairs(list) do
    local c = state(id)
    if c and fn(c, ...) then return true end
  end
  return false
end
local speaks = O.can_speak
function O.can_speak(s) return speaks(s) and not asked(MUTE, s) end
local reach = O.reach
-- Nothing on a map is further apart.
function O.reach(s) return s.faction == "allied" and state("clear_vox") and player.endLine + 900 or reach(s) end
local give = O.order
function O.order(s, id)
  local kept = {}
  for _, m in ipairs(next(DEAF) and A.all(s.faction) or {}) do
    if m.wh and asked(DEAF, m, s) then kept[#kept + 1], m.wh.deaf, m.wh.was_deaf = m, W.now() + 1, m.wh.deaf end
  end
  local heard = give(s, id)
  for _, m in ipairs(kept) do m.wh.deaf, m.wh.was_deaf = m.wh.was_deaf, nil end
  W.conditions.ordered(s, id, heard)
  return heard
end
W.condition("clear_vox", {})

local ORDERS = {}
for id in pairs(W.data("orders").orders) do ORDERS[#ORDERS + 1] = id end
table.sort(ORDERS)
local OFFICERS = { platoon_commander = true, commissar = true, master_of_ordnance = true, officer_of_the_fleet = true }
W.condition("no_officers", {
  plan = function(forces)
    local force = forces.allied
    for i = #force, 1, -1 do
      local e = force[i]
      if OFFICERS[e.leader] then e.leader = "sergeant" end
      for k = #(e.with or {}), 1, -1 do if OFFICERS[e.with[k]] then table.remove(e.with, k) end end
      if OFFICERS[e.unit] and #force > 1 then table.remove(force, i) end
    end
    -- Somebody has to be there who can speak for them.
    for _, e in ipairs(force) do if e.leader == "sergeant" then return end end
    table.insert(force, { unit = "cadian", n = 5, leader = "sergeant" })
  end,
  tick = function() K.everybody(function(s) if s.wh.unit == "sergeant" and not s.wh.lent then s.wh.lent = { unpack(ORDERS) } end end, "allied") end,
  on_ordered = function(_, by, _, heard)
    if by.faction ~= "allied" or by.wh.unit ~= "sergeant" then return end
    for _, m in ipairs(heard) do
      local o = m.wh.guard and m.wh.guard.order
      if o then o.till = W.now() + (o.till - W.now()) / 2 end
    end
  end,
})

local QUARREL = 400
local function captains()
  local out = {}
  K.everybody(function(s) if s.wh.condition == "two_captains" or s.wh.unit == "platoon_commander" then out[#out + 1] = s end end, "allied")
  return out
end
function MUTE.two_captains(_, by)
  if by.faction ~= "allied" then return false end
  local list, his = captains(), false
  for _, s in ipairs(list) do his = his or s == by end
  for _, s in ipairs(his and list or {}) do if s ~= by and apart(s, by.x, by.y) < QUARREL then return true end end
  return false
end
W.condition("two_captains", {
  plan = function(forces)
    local n = 0
    for _, e in ipairs(forces.allied) do if e.unit == "platoon_commander" then n = n + 1 end end
    for _ = n + 1, 2 do table.insert(forces.allied, { unit = "platoon_commander", n = 1, tag = "two_captains" }) end
  end,
  sky = function()
    local list = captains()
    for i, a in ipairs(list) do
      for k = i + 1, #list do
        local b = list[k]
        if apart(a, b.x, b.y) < QUARREL then
          g.setColor(1, 0.3, 0.2, 0.55)
          g.setLineWidth(2)
          g.line(a.x, a.y, b.x, b.y)
          K.label("They don't agree", (a.x + b.x) / 2, (a.y + b.y) / 2 - 24, { 1, 0.5, 0.35 })
        end
      end
    end
  end,
})

--- Whether he stands in something that gives cover.
function K.in_cover(s)
  for _, e in ipairs(player.groundType) do
    if (e.cover or 0) > 0 then
      local r = e.radius or 0
      if r > 0 then if apart(e, s.x, s.y) < r then return true end
      elseif s.x >= e.x and s.x <= e.x + (e.width or 0) and s.y >= e.y and s.y <= e.y + (e.length or 0) then return true end
    end
  end
  return false
end
function DEAF.by_the_book(_, m, by) return by.faction == "allied" and m ~= by and not K.in_cover(m) end
W.condition("by_the_book", {
  on_ordered = function(_, by)
    if by.faction ~= "allied" then return end
    local cool = by.wh.cool or {}
    for _, id in ipairs(ORDERS) do if (cool[id] or 0) > W.now() then cool[id] = W.now() + (cool[id] - W.now()) / 2 end end
  end,
})

-- Each mast that falls takes a third of their sections with it.
local MAST = 220
function DEAF.vox_relay(c, m)
  local group = m.faction == "axis" and c.masts and G.of(m)
  return group ~= nil and group ~= false and c.masts[group.id % 3 + 1] ~= nil and c.masts[group.id % 3 + 1].hp <= 0
end
W.condition("vox_relay", {
  every = 0.5,
  start = function(c)
    c.masts = K.laid("vox_relay", 90)
    for _, m in ipairs(c.masts) do m.hp = MAST end
  end,
  on_explosion = function(c, x, y) for _, m in ipairs(c.masts or {}) do if apart(m, x, y) < 95 then m.hp = m.hp - 130 end end end,
  tick = function(c, dt)
    for _, m in ipairs(c.masts) do
      if m.hp > 0 then
        m.hp = m.hp - K.wear(m.x, m.y, dt, "allied")
        -- An explosion of the game's may have taken it off the map already.
        local there = QM.Map.objects({ placed = "condition:" .. W.id("vox_relay"), near = { m.x, m.y, 8 } })[1]
        if not there then m.hp = 0 end
        if m.hp <= 0 then
          if there then QM.Map.remove(there.entry) end
          createExplosion(W.id("card_crash"), m.x, m.y)
          K.tell("A vox mast is down: some of their sections can't hear Orders any more")
        end
      end
    end
  end,
  sky = K.draws("masts", function(m)
    if m.hp <= 0 then return end
    for i = 0, 2 do
      local k = (W.now() * 0.7 + i / 3) % 1
      g.setColor(1, 0.5, 0.3, 0.6 * (1 - k))
      g.setLineWidth(2)
      g.circle("line", m.x, m.y, 14 + 60 * k)
    end
    if m.hp < MAST then
      g.setColor(0, 0, 0, 0.7)
      g.rectangle("fill", m.x - 31, m.y - 62, 62, 7)
      g.setColor(0.75, 0.2, 0.2)
      g.rectangle("fill", m.x - 30, m.y - 61, 60 * m.hp / MAST, 5)
    end
  end),
})

function MUTE.loud_enough_for_two(_, by) return by.faction == "allied" and army_loud() end
W.condition("loud_enough_for_two", {
  screen = function(_, w)
    if not army_loud() then return end
    g.setFont(QM.UI.font(18))
    g.setColor(1, 0.45, 0.3)
    g.printf("The Orks are too loud for Orders", 0, 56, w, "center")
  end,
})

W.condition("same_codes", {
  on_ordered = function(c, by, id, heard)
    local other = W.other(by.faction)
    local n = other .. "_heard"
    c[n] = (c[n] or 0) + 1
    K.show_all(other, heard, 8)
    K.show(other, by, 8)
    if other == "allied" then K.tell("On the vox, the enemy: " .. W.data("orders").orders[id].name)
    else K.alarm("axis", by.x, by.y, 1) end
  end,
})

-- A vox that lies where its operator fell. An Ork who stands at it shouts into it.
local SHOUTS = 60
function MUTE.big_shouty_box(c, by) return by.faction == "axis" and c.shouts ~= nil end
W.condition("big_shouty_box", {
  every = 0.25,
  plan = function(forces)
    for _, e in ipairs(forces.axis) do if K.has(e.with, "vox_operator") or e.unit == "vox_operator" then return end end
    for _, e in ipairs(forces.axis) do
      if e.leader == "sergeant" then
        e.with = e.with or {}
        table.insert(e.with, "vox_operator")
        return
      end
    end
    table.insert(forces.axis, { unit = "vox_operator", n = 1 })
  end,
  on_soldier_dead = function(c, s)
    if s.faction ~= "axis" or s.wh.unit ~= "vox_operator" or s.y > QM.Camera.height() + 200 then return end
    c.boxes = c.boxes or {}
    c.boxes[#c.boxes + 1] = { x = s.x, y = K.on_map(s.y), r = 40 }
  end,
  tick = function(c)
    local was = c.shouts
    c.shouts = nil
    for _, b in ipairs(c.boxes or {}) do
      A.near(b.x, b.y, SHOUTS, function(s)
        if s.moving ~= 1 and s.pinned ~= 1 and A.of(s) == "orks" then c.shouts = s.id end
        return c.shouts ~= nil
      end, "allied")
    end
    if c.shouts and not was then K.tell("Your Ork is shouting into the vox, and the Guard can't hear any Orders") end
  end,
  ground = K.draws("boxes", function(b)
    g.setColor(0.24, 0.28, 0.2)
    g.rectangle("fill", b.x - 15, b.y - 11, 30, 22, 3)
    g.setColor(0.12, 0.13, 0.11)
    g.circle("fill", b.x - 6, b.y, 6)
    g.setColor(0.8, 0.6, 0.2)
    g.setLineWidth(2)
    g.line(b.x + 9, b.y - 9, b.x + 18, b.y - 32)
    g.setColor(1, 0.85, 0.35, 0.5 + 0.3 * sin(W.now() * 3))
    g.circle("line", b.x, b.y, 32)
  end),
  sky = function(c)
    local s = c.shouts and A.by_id(c.shouts)
    if not s then return end
    for i = 0, 2 do
      local k = (W.now() * 1.4 + i / 3) % 1
      g.setColor(0.5, 1, 0.4, 0.8 * (1 - k))
      g.setLineWidth(3)
      g.circle("line", s.x, s.y, 16 + 70 * k)
    end
  end,
})

-- What a player tells his groups. -------------------------------------------------------------------------------------------------------
W.condition("bad_signal", {
  told = function(_, group) if group.side == "allied" and group.hand then return 3 end end,
  sky = function() K.waiting("allied") end,
})

local SCREAM = { at = 90, seconds = 10, every = 90 }
local function screams() return W.now() >= SCREAM.at and (W.now() - SCREAM.at) % SCREAM.every < SCREAM.seconds end
function MUTE.psychic_scream(_, by) return by.faction == "allied" and screams() end
W.condition("psychic_scream", {
  every = 0.25,
  tick = function(c)
    local now = screams()
    if now and not c.on_now then
      K.tell("A psychic scream: nobody hears you for ten seconds")
      W.sounds.play("warp", 0.8)
    end
    c.on_now = now
  end,
  told = function(_, group) if group.side == "allied" and group.hand and screams() then return false end end,
  screen = function(_, w, h)
    local t = (W.now() - SCREAM.at) % SCREAM.every
    if not screams() then
      local left = W.now() < SCREAM.at and SCREAM.at - W.now() or SCREAM.every - t
      if left < 15 then K.clock("The next scream comes in", left, w) end
      return
    end
    local k = min(1, t, SCREAM.seconds - t)
    g.setColor(0.5, 0.15, 0.6, 0.16 * k)
    g.rectangle("fill", 0, 0, w, h)
    g.setLineWidth(3)
    for i = 0, 5 do
      local r = ((W.now() * 0.8 + i / 6) % 1) * w * 0.7
      g.setColor(0.8, 0.5, 0.95, 0.25 * k)
      g.circle("line", w / 2, h / 2, r)
    end
    K.clock("Nobody can hear you for", SCREAM.seconds - t, w)
  end,
})

W.condition("listening_in", {
  told = function(_, group) if group.side == "axis" then return 10 end end,
  sky = function() K.waiting("axis") end,
})

-- A voice that calls them somewhere, once in a while. The machine's section goes and looks.
local LURES, AGAIN = 30, 75
W.condition("voice_in_the_vox", {
  sky = function(c)
    if (c.till or 0) < W.now() then return end
    g.setColor(0.8, 0.5, 0.95, 0.6 + 0.3 * sin(W.now() * 5))
    g.setLineWidth(3)
    g.circle("line", c.x, c.y, 60)
    K.label("Help! Over here!", c.x, c.y - 84, { 0.85, 0.65, 1 })
  end,
})
K.button("voice_in_the_vox", {
  label = "CALL FOR HELP", text = "The Guard section nearest to the spot you click goes there to help. It works again after 75 seconds.", spot = 120, times = 1e9,
  run = function(c, x, y)
    if (c.ready or 0) > W.now() then return K.tell(("They would notice. Wait %d seconds"):format(ceil(c.ready - W.now()))) end
    local best, near
    for _, group in ipairs(G.all("axis")) do
      local gx, gy = G.centre(group)
      if gx and group.kind == "section" and not group.sleeps then
        local d = apart({ x = gx, y = gy }, x, y)
        if not near or d < near then best, near = group, d end
      end
    end
    if not best then return K.tell("There is no section left to hear it") end
    K.order(best, { x = x, y = y })
    K.keep(best, LURES)
    c.ready, c.x, c.y, c.till, c.lured = W.now() + AGAIN, x, y, W.now() + LURES, best.id
    K.tell(best.name .. "'s section is on its way to help")
  end,
})

-- A Boy who follows one of their nodes, until a Nob knocks some sense into him.
local STRAYS, HITS, GONE = 50, 90, 220
W.condition("spores_in_the_beer", {
  every = 0.5,
  tick = function(c, dt)
    c.next = (c.next or 30) - dt
    local s = c.id and A.by_id(c.id)
    if s and not A.fit(s) then s, c.id = nil, nil end
    if s then
      -- He slips away first: a Nob he is standing next to hasn't noticed yet.
      local nob
      A.near(s.x, s.y, c.gone and HITS or GONE, function(o) if o ~= s and A.unit(o).id:find("nob") or o ~= s and A.unit(o).commands then nob = o end return nob ~= nil end, "allied")
      if not nob then c.gone = true end
      if nob and c.gone then
        W.orks.krump(nob, s)
        c.id, c.next, c.cured = nil, STRAYS, (c.cured or 0) + 1
        s.wh.busy = nil
        local group = G.get(c.group) or G.of(nob)
        if group and A.fit(s) then G.join(group, s) end
        return K.tell(nob.name .. " has knocked some sense into " .. s.name)
      end
      local node, near
      K.everybody(function(o)
        local d = apart(o, s.x, s.y)
        if o.creature and A.unit(o).node and (not near or d < near) then node, near = o, d end
      end, "axis")
      A.busy(s, 1)
      if node and near > 70 then QM.AI.move(s, node.x, node.y, true) end
      return
    end
    if c.next > 0 then return end
    c.next = STRAYS
    local boyz = {}
    K.everybody(function(o)
      local group = G.of(o)
      if (o.wh.unit == "slugga_boy" or o.wh.unit == "shoota_boy") and group and group.leader ~= o.id then boyz[#boyz + 1] = o end
    end, "allied")
    s = K.any(boyz)
    if not s then return end
    c.gone, c.id, c.group, c.strays = nil, s.id, G.of(s).id, (c.strays or 0) + 1
    G.leave(s)
    K.tell(s.name .. " is following the swarm. A Nob has to hit him")
  end,
  sky = function(c)
    local s = c.id and A.by_id(c.id)
    if not s then return end
    g.setColor(0.8, 0.5, 0.95, 0.9)
    for i = 0, 4 do g.circle("fill", s.x + 19 * math.cos(W.now() * 2 + i * 1.26), s.y - 30 + 7 * sin(W.now() * 2 + i * 1.26), 3.5) end
    K.label(s.name, s.x, s.y - 62, { 0.85, 0.65, 1 })
  end,
})
