-- Conditions about how people feel, who is wounded, and whether anybody may go home.
local W = MnB40k
local A, G = W.army, W.groups
local K = W.conditions.kit
local floor, ceil, max, min, sin, cos, pi = math.floor, math.ceil, math.max, math.min, math.sin, math.cos, math.pi
local g = love.graphics
local apart, state = K.apart, W.conditions.state

local function guard(s) return s.wh ~= nil and s.wh.army == "guard" end
local function no_creatures(spec)
  for _, side in ipairs(K.SIDES) do if W.armies[spec.sides[side].army].creatures then return false end end
  return true
end
local function no_reserves(forces) for _, e in ipairs(forces.allied) do e.reserve, e.at = nil, nil end end

-- Air. ----------------------------------------------------------------------------------------------------------------------------------
W.condition("thin_air", K.no_run(5))

-- What somebody gets back or loses between two looks. change(c, s, was) gives another amount for what he has now, or nil.
local had = {}
local function watched(every, change, more)
  local def = more or {}
  def.every = every
  def.enter = function() had = {} end
  def.tick = function(c)
    K.everybody(function(s)
      local was = had[s.id]
      if was and s.morale then s.morale = change(c, s, was) or s.morale end
      had[s.id] = s.morale
    end)
  end
  return def
end
K.buff("no_air", { name = "Hardly any air", move_bonus = -15 })
local MASKS = {}
for id in ("krieg krieg_grenadier kasrkin enginseer combat_servitor burna_boy"):gmatch("%S+") do MASKS[id] = true end
local function gasps(s) return not s.creature and not MASKS[s.wh.unit] end
local COMES_BACK = 4                   -- what comes in one go is somebody's doing, and helps as much as ever
W.condition("thin_atmosphere", watched(0.25, function(_, s, was)
  local more = s.morale - was
  if more > 0 and more < COMES_BACK and gasps(s) then return was + more / 2 end
end, { hold = function(_, s) return gasps(s) and "no_air" or nil end }))

-- Nobody goes home. -----------------------------------------------------------------------------------------------------------------------
W.condition("no_way_back", {
  told = function(_, _, o) if o.fall_back then return false end end,
})
W.on("ready", function()
  local withdraw = W.battle.withdraw
  function W.battle.withdraw()
    if state("no_way_back") then
      K.tell("There is no way back")
      return false
    elseif state("inspection") then
      K.tell("Not while they are watching")
      return false
    end
    return withdraw()
  end
end, "conditions_morale")

-- Somebody important is watching. records_rules.lua counts the medal.
W.condition("inspection", { start = function() W.missions.count("medals", 2) end })

-- Between the lines. ---------------------------------------------------------------------------------------------------------------------
local function lying(unit, origin, seed, x, y, colour)
  K.figure(unit, origin, seed, "pinned", x, y, seed)
  g.setColor(colour)
  g.setLineWidth(2)
  g.circle("line", x, y, 24 + 2 * sin(W.now() * 3 + seed))
end
local OURS, THEIRS = W.colours.allied, W.colours.axis
W.condition("leave_nobody", K.carry({
  fits = no_creatures,
  start = function(c)
    c.items = K.areas(8, 30, 0.36, 0.62)
    for i, it in ipairs(c.items) do
      local side = K.SIDES[i % 2 + 1]
      it.side, it.unit, it.origin, it.seed = side, W.armies[W.side(side).army].roles.line, W.side(side).origin, i
    end
    c.saved, c.taken = 0, 0
  end,
  who = function(s) return s.faction == "allied" end,
  brought = function(c, it, s)
    if not K.at_home(s) then return false end
    local key = it.side == "allied" and "saved" or "taken"
    c[key] = c[key] + 1
    W.missions.count("rescued", c.saved)
    W.missions.count("prisoners", c.taken)
    W.cards.gain("allied", 1, s.x, s.y)
    K.tell(it.side == "allied" and "One of your wounded is safe" or "You have taken a prisoner")
    return true
  end,
  draw = function(it, x, y) lying(it.unit, it.origin, it.seed, x, y, it.side == "allied" and OURS or THEIRS) end,
  ground = K.home_mark("The wounded go here"),
}))

local GUARDS, SEES, NOTICES, KILLS, FREES = 3, 270, 3.5, 5, 58
local function alarmed(c)
  if c.over or c.kills then return end
  c.kills = W.now() + KILLS
  local group = c.group and G.get(c.group)
  if group then K.wake(group) end
  K.tell("The guards are alarmed. They'll kill the prisoner")
end
local function loud(c, x, y) if c.x and apart(c, x, y) < 750 then alarmed(c) end end
W.condition("they_have_one_of_ours", {
  every = 0.25, fits = no_creatures,
  start = function(c)
    local x, y = K.spot(0.5, 0.68)
    c.x, c.y, c.seen = x, max(120, min(QM.Camera.height() - 120, y)), 0
    local ids, group = W.missions.put("axis", { { W.armies[W.side("axis").army].roles.line, GUARDS } }, c.x + 90, c.y)
    c.guards, c.group = ids, group.id
    for i, id in ipairs(ids) do
      local a = (i - 1) * 2 * pi / GUARDS
      local gx, gy = K.free(c.x + 95 * cos(a), c.y + 95 * sin(a))
      K.put(A.by_id(id), gx, gy, a)
    end
    K.sleep(group)
  end,
  on_soldier_fired = function(c, s) if s.faction == "allied" then loud(c, s.x, s.y) end end,
  on_explosion = loud,
  tick = function(c, dt)
    if c.over then return end
    local guards = {}
    for _, id in ipairs(c.guards) do
      local s = A.by_id(id)
      if s and A.fit(s) then guards[#guards + 1] = s end
    end
    local near, freed = false, nil
    A.near(c.x, c.y, SEES, function(s, d)
      if d < FREES then freed = s end
      if not near then for _, e in ipairs(guards) do if los2(s, e) then near = true break end end end
      return freed ~= nil
    end, "allied")
    if freed then
      c.over = "free"
      local ids = W.missions.put("allied", { { W.armies[W.side("allied").army].roles.line, 1 } }, c.x, c.y)
      c.id = ids[1]
      W.missions.count("rescued", 1)
      if G.get(c.group) then K.wake(G.get(c.group)) end
      return K.tell("Your man is free")
    end
    c.seen = near and c.seen + dt or max(0, c.seen - dt)
    if c.seen >= NOTICES then alarmed(c) end
    if c.kills and #guards == 0 then c.kills = nil end
    if c.kills and W.now() >= c.kills then
      c.over = "dead"
      QM.Sounds.play("fg42Sound", 0.5)
      spawnBlood({ x = c.x, y = c.y, rotation = 0, faction = "allied" })
      K.tell("The guards have killed the prisoner")
    end
  end,
  ground = function(c)
    if not c.x or c.over == "free" then return end
    local side = W.side("allied")
    K.figure(W.armies[side.army].roles.line, side.origin, 5, c.over and "dead" or "pinCover", c.x, c.y, 0)
    if c.over then return end
    g.setColor(OURS)
    g.setLineWidth(2)
    g.circle("line", c.x, c.y, 28)
    if c.kills then K.label(("%d"):format(max(0, ceil(c.kills - W.now()))), c.x, c.y - 60, { 1, 0.3, 0.2 })
    elseif c.seen > 0 then
      g.setColor(1, 0.75, 0.2)
      g.arc("line", "open", c.x, c.y, 36, -pi / 2, -pi / 2 + 2 * pi * min(1, c.seen / NOTICES))
    else K.label("One of yours", c.x, c.y - 56, OURS) end
  end,
})

-- A truce. Nobody sees anybody to shoot at, and whoever breaks it is the first to see again.
local TRUCE, FIRST, GRUDGE = { at = 300, seconds = 90 }, 6, { battles = 3, skill = 1.15 }
local function truce(c) return not c.broken and W.now() >= TRUCE.at and W.now() < TRUCE.at + TRUCE.seconds end
W.condition("a_minutes_peace", {
  every = 0.5, fits = no_creatures,
  tick = function(c)
    local now = truce(c)
    if now and not c.was then K.tell("A truce: nobody shoots for ninety seconds") end
    if c.was and not now and not c.broken then K.tell("The truce is over") end
    c.was = now
  end,
  blind = function(c, from)
    return truce(c) or c.broken ~= nil and from.faction == "axis" and W.now() < c.broken + FIRST
  end,
  hurt = function(c) if truce(c) then return 0 end end,
  screen = function(c, w)
    if truce(c) then K.clock("The truce lasts for", TRUCE.at + TRUCE.seconds - W.now(), w)
    elseif W.now() < TRUCE.at and TRUCE.at - W.now() < 60 then K.clock("A truce begins in", TRUCE.at - W.now(), w) end
  end,
})
K.button("a_minutes_peace", {
  label = "BREAK THE TRUCE", text = "Your people open fire at once, and the enemy takes six seconds to see what is going on. In your next three battles they'll fight harder for it.",
  shown = truce,
  run = function(c)
    c.broken = W.now()
    W.store("conditions").grudge = GRUDGE.battles
    K.tell("You have broken the truce")
  end,
})
W.on("battle_start", function(fresh)
  local store = W.store("conditions")
  if not fresh or not W.state.battle or (store.grudge or 0) <= 0 or W.armies[W.side("axis").army].creatures then return end
  store.grudge, W.state.grudge = store.grudge - 1, true
  for _, s in ipairs(A.all("axis")) do s.skill = s.skill * GRUDGE.skill end
  K.tell("They haven't forgotten the truce that you broke")
end, "conditions_morale")
W.on("soldier_in", function(s) if W.state.grudge and s.faction == "axis" and s.skill then s.skill = s.skill * GRUDGE.skill end end, "conditions_morale")

-- Wounded. -------------------------------------------------------------------------------------------------------------------------------
-- Nobody gets anybody on his feet here. Somebody has to carry him home.
W.condition("no_beds_left", K.carry({
  fits = no_creatures,
  on_soldier_down = function(c, s)
    c.items = c.items or {}
    for _, it in ipairs(c.items) do if it.id == s.id then return end end
    c.items[#c.items + 1] = { id = s.id, x = s.x, y = K.on_map(s.y), r = 30, side = s.faction }
  end,
  who = function(s, it) return s.faction == it.side and s.id ~= it.id end,
  tick = function(c)
    for i = #c.items, 1, -1 do
      local it = c.items[i]
      local s = A.by_id(it.id)
      if not s or s.dead ~= 0 or A.fit(s) then table.remove(c.items, i)
      elseif it.by then s.x, s.y, s.targetx, s.targety = it.x + 8, it.y + 8, it.x + 8, it.y + 8 end
    end
  end,
  brought = function(c, it, by)
    local s = K.at_home(by) and A.by_id(it.id)
    if not s then return false end
    c.saved = c.saved or {}
    c.saved[s.name] = true
    -- As one who has been flown out.
    s.wh.cards = { evacuated = true }
    G.leave(s)
    s.x, s.y, s.targetx, s.targety, s.dead, s.health = 10000, 10000, 10000, 10000, 1, 0
    if s.faction == "allied" then K.tell(s.name .. " is safe") end
    return true
  end,
  to = K.to_home,
  draw = function(it, x, y)
    g.setColor(it.side == "allied" and OURS or THEIRS)
    g.setLineWidth(2)
    g.circle("line", x, y, 22)
    g.rectangle("fill", x - 2, y - 38, 4, 13)
    g.rectangle("fill", x - 6.5, y - 33.5, 13, 4)
  end,
  ground = K.home_mark("The wounded go here"),
  -- Whoever still lies there when it is over dies.
  stop = function(c, result)
    for _, p in ipairs(result and result.people or {}) do
      if p.state == "wounded" and not (c.saved and c.saved[p.name]) then
        p.state = "dead"
        local side = result.sides[p.side]
        side.down, side.dead = side.down - 1, side.dead + 1
        side.points_lost = side.points_lost + (W.muster.item(p.unit).cost or 0)
      end
    end
  end,
}))
local raise = A.raise
function A.raise(s, ...)
  if state("no_beds_left") then return false end
  return raise(s, ...)
end

local AGAIN, ANGRY = 0.4, 1.3
W.condition("doks_day_off", {
  plan = function(forces)
    local force, n = forces.allied, 0
    for i = #force, 1, -1 do
      local e = force[i]
      for k = #(e.with or {}), 1, -1 do if e.with[k] == "painboy" then table.remove(e.with, k) n = n + 2 end end
      if e.unit == "painboy" and #force > 1 then
        n = n + 2 * e.n
        table.remove(force, i)
      end
    end
    -- Boyz for what they cost.
    if n > 0 then table.insert(force, { unit = "slugga_boy", n = n }) end
  end,
  on_soldier_down = function(c, s)
    if s.faction ~= "allied" or s.wh.army ~= "orks" or s.wh.angry or K.rng() > AGAIN then return end
    c.up = c.up or {}
    c.up[#c.up + 1] = { id = s.id, at = W.now() + 5 + K.rng() * 7 }
  end,
  tick = function(c)
    for i = #(c.up or {}), 1, -1 do
      if W.now() >= c.up[i].at then
        local s = A.by_id(table.remove(c.up, i).id)
        if s and A.raise(s, 0.5) then
          s.wh.angry, c.raised = true, (c.raised or 0) + 1
          floatyText(s, "Right! That's it!")
        end
      end
    end
  end,
  hurt = function(_, _, amount, source)
    local by = source.by
    if by and by.wh and by.wh.angry then return amount * ANGRY end
  end,
})

-- Heart. ---------------------------------------------------------------------------------------------------------------------------------
local FED = 300
W.condition("good_food", {
  every = 0.25,
  tick = function()
    if W.now() >= FED then return end
    K.everybody(function(s)
      s.morale = max(s.morale or 0, (s.maxMorale or 0) / 2)
      if s.faction == "axis" then s.momentum = max(s.momentum or 0, 0) end
    end)
  end,
})

local MAIL = 4 / 3
local function cheered(s)
  if s.faction ~= "allied" or s.wh.mail then return end
  s.wh.mail, s.maxMorale, s.morale = true, s.maxMorale * MAIL, s.morale * MAIL
end
W.condition("letters_from_home", {
  start = function() K.everybody(cheered, "allied") end,
  on_soldier_in = function(c, s) if not c.lost then cheered(s) end end,
  on_soldier_dead = function(c, s)
    if s.faction ~= "allied" or c.lost then return end
    c.lost = s.name
    K.everybody(function(o)
      if not o.wh.mail then return end
      o.wh.mail, o.maxMorale = nil, o.maxMorale / MAIL
      o.morale = min(o.morale, o.maxMorale)
    end, "allied")
    K.tell(s.name .. " is dead, and the letters no longer raise anybody's morale")
  end,
})
W.condition("sleepless", {
  on_soldier_in = function(_, s) if s.faction == "allied" then s.morale = s.morale * 0.75 end end,
})
K.buff("rested", { name = "Rested", pin_resist = 100 })
W.condition("rested", {
  hold = function(_, s) return s.faction == "allied" and W.now() < 60 and "rested" or nil end,
  tick = function() if W.now() < 60 then K.everybody(function(s) s.pinned = 0 end, "allied") end end,
})

local STRIKE, HEART, ITCHES = 75, 20, 30
W.condition("the_bells_toll", {
  every = STRIKE,
  tick = function(c)
    c.tolls = (c.tolls or 0) + 1
    K.bell()
    K.everybody(function(s) if guard(s) then s.morale = min(s.maxMorale, s.morale + HEART) end end)
    for _, group in ipairs(G.all()) do if group.kind == "mob" then group.itch = min(100, (group.itch or 0) + ITCHES) end end
  end,
})

-- Whoever has seen a kind of them once has seen it.
local FRIGHT = 12
W.condition("nerves", {
  tick = function(c)
    c.seen = c.seen or {}
    K.everybody(function(e)
      if not e.creature or e.flagged <= 0 or c.seen[e.wh.unit] then return end
      local by = false
      A.near(e.x, e.y, 1300, function(s) by = los2(s, e) return by end, "allied")
      if not by then return end
      c.seen[e.wh.unit], c.kinds = true, (c.kinds or 0) + 1
      K.everybody(function(s) if guard(s) then s.morale = s.morale - FRIGHT end end, "allied")
      K.tell("Nobody here has seen a " .. A.unit(e).name .. " before")
    end, "axis")
  end,
})
local CLOSE = 130
W.condition("soft_shells", watched(0.2, function(c, s, was)
  if s.faction ~= "axis" or not guard(s) or s.morale >= was then return end
  local near = false
  A.near(s.x, s.y, CLOSE, function(o) near = o.creature ~= nil return near end, "allied")
  if not near then return end
  c.lost = (c.lost or 0) + was - s.morale
  return s.morale - (was - s.morale)
end))

-- One of yours stands behind their lines, and it isn't theirs.
local function banner(x, y)
  local wave = 4 * sin(W.now() * 3)
  g.setColor(0.35, 0.25, 0.14)
  g.setLineWidth(4)
  g.line(x, y + 12, x, y - 62)
  g.setColor(0.14, 0.27, 0.2)
  g.polygon("fill", x + 2, y - 62, x + 46, y - 59 + wave, x + 44, y - 22 + wave, x + 2, y - 26)
  g.setColor(0.9, 0.75, 0.3)
  g.polygon("fill", x + 24, y - 54 + wave / 2, x + 30, y - 41 + wave / 2, x + 24, y - 29 + wave / 2, x + 18, y - 41 + wave / 2)
end
W.condition("stolen_standard", K.carry({
  start = function(c)
    local x, y = K.spot(0.72, 0.84)
    c.items = { { x = x, y = y, r = 60 } }
  end,
  who = function(s) return s.faction == "allied" end,
  taken = function(c, s)
    if c.back then return end
    c.back = s.id
    K.everybody(function(o) if guard(o) then o.maxMorale = o.maxMorale * 1.25 end end, "allied")
    K.cheer("allied", 50)
    K.tell(s.name .. " has your banner back")
  end,
  brought = function() return false end,
  draw = function(_, x, y) banner(x, y) end,
}))

-- Whose side they are on. -----------------------------------------------------------------------------------------------------------------
local TURNS, FIRST_LOOK = 0.35, 5
W.condition("loyalty_test", {
  tick = function(c)
    c.led = c.led or {}
    for _, group in ipairs(G.all()) do
      local s = group.kind == "section" and group.leader and A.by_id(group.leader)
      if s and A.fit(s) and s.wh.unit == "sergeant" then c.led[tostring(group.id)] = s.id end
    end
    for id, leader in pairs(c.led) do
      local group, s = G.get(tonumber(id)), A.by_id(leader)
      if not group or #group.members < 2 then c.led[id] = nil
      elseif not s or not A.fit(s) and not s.wh.ride then
        c.led[id] = nil
        if K.rng() < TURNS then
          local side, men = W.other(group.side), G.men(group)
          local name = group.name
          for _, m in ipairs(men) do
            G.leave(m)
            K.turn(m, side)
            m.flagged = side == "axis" and FIRST_LOOK or m.flagged
          end
          if men[1] then G.make(side, "section", men[1], men).name = name end
          A.frame()
          c.turned = (c.turned or 0) + 1
          K.tell(side == "allied" and name .. "'s section has come over to you" or name .. "'s section has gone over to the enemy")
        end
      end
    end
  end,
})

-- The last of them. ------------------------------------------------------------------------------------------------------------------------
local QUICKER = 0.01
W.condition("last_of_the_tendril", {
  plan = no_reserves,
  on_soldier_dead = function(c, s) if s.faction == "allied" and s.creature then c.lost = (c.lost or 0) + 1 end end,
})
-- Without Modular Creatures there is no swarm.
if W.swarm.paces then W.swarm.paces[#W.swarm.paces + 1] = function(s)
  local c = s.faction == "allied" and state("last_of_the_tendril")
  return c and c.lost and 1 + min(0.6, QUICKER * c.lost) or nil
end end

K.buff("nothing_to_lose", { name = "Nobody is coming", skill_bonus = 20, damage_bonus = 20, pin_resist = 50 })
W.condition("nobody_is_coming", {
  plan = no_reserves,
  tick = function(c)
    c.full = c.full or {}
    for _, group in ipairs(G.all("allied")) do
      local id = tostring(group.id)
      c.full[id] = max(c.full[id] or 0, #G.men(group))
    end
  end,
  hold = function(c, s)
    local group = s.faction == "allied" and c.full and G.of(s)
    local full = group and c.full[tostring(group.id)] or 0
    return full >= 2 and #G.men(group) * 2 <= full and "nothing_to_lose" or nil
  end,
})
