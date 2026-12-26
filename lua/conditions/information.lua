-- Conditions about who knows what: who hears a shot, who can hide, who is betrayed, and what isn't there at all.
local W = MnB40k
local A, G = W.army, W.groups
local K = W.conditions.kit
local max, min, sqrt, sin, pi, ceil, floor = math.max, math.min, math.sqrt, math.sin, math.pi, math.ceil, math.floor
local g = love.graphics
local apart = K.apart

-- What a shot tells. ----------------------------------------------------------------------------------------------------
W.condition("pumps_off", {
  on_soldier_fired = function(c, s)
    local other = W.other(s.faction)
    K.show(other, s, 8)
    c.heard = c.heard or {}
    if W.now() - (c.heard[other] or -1e9) < 6 then return end
    c.heard[other] = W.now()
    K.alarm(other, s.x, s.y)
  end,
})

-- They don't know that anybody is there until the first shot, blast or wound.
local function woken(c)
  if c.over then return end
  c.over = true
  for _, group in ipairs(G.all("axis")) do K.wake(group) end
  K.tell("The enemy knows that you are here")
end
W.condition("not_a_shot", {
  tick = function(c) for _, group in ipairs(c.over and {} or G.all("axis")) do K.sleep(group) end end,
  start = function() for _, group in ipairs(G.all("axis")) do K.sleep(group) end end,
  on_soldier_fired = woken, on_explosion = woken,
  hurt = function(c, s) if s.faction == "axis" then woken(c) end end,
})

-- A shot shows where he stands for 15 seconds. Here it leaves him as well hidden as he was before.
local before = {}
W.condition("echoes", {
  aim = function(_, s) before[s.id] = s.flagged end,
  on_soldier_fired = function(_, s) s.flagged = before[s.id] or 0 end,
  blind = function(_, from, to) return apart(from, to.x, to.y) > K.sight(from) end,
})

-- Nobody runs, and nobody hears a step: the game's sounds of feet are silent as long as the ash lies.
local STEPS = { concreteStep = 5, metalStep = 15, mudStep = 5, rubbleStep = 5, woodStep = 15, walk = 40 }
local silence = setmetatable({}, { __index = function() return function() end end })
local mute, loud = { clone = function() return silence end }, nil
local ash = K.no_run(0)
function ash.enter()
  loud = {}
  for set, n in pairs(STEPS) do
    for i = 1, n do
      local name = set .. i
      if rawget(_G, name) then loud[name], _G[name] = _G[name], mute end
    end
  end
end
function ash.stop()
  for name, sound in pairs(loud or {}) do _G[name] = sound end
  loud = nil
end
function ash.ground(_, x0, y0, x1, y1) K.tiled("ash_ground", x0, y0, x1, y1, { k = 2, alpha = 0.72 }) end
W.condition("ash_to_the_knee", ash)

-- Somebody tells them where you are. ------------------------------------------------------------------------------------
local TOLD = 15
local function betrayed(id, every, text, sound)
  W.condition(id, {
    every = every,
    tick = function(c)
      local group = K.any(G.all("allied"))
      local x, y = nil, nil
      if group then x, y = G.centre(group) end
      if not x then return end
      c.group, c.till = group.id, W.now() + TOLD
      K.show_all("axis", G.men(group), TOLD)
      K.alarm("axis", x, y, 2)
      K.tell(text)
      if sound then QM.Sounds.play(sound, 0.7) end
    end,
    sky = function(c)
      local group = (c.till or 0) > W.now() and G.get(c.group)
      for _, s in ipairs(group and G.men(group) or {}) do
        g.setColor(1, 0.35, 0.2, 0.55 + 0.35 * sin(W.now() * 6))
        g.setLineWidth(2)
        g.circle("line", s.x, s.y, 24)
      end
    end,
  })
end
betrayed("drums_in_the_trees", 65, "Drums in the trees: the enemy knows where one of your groups is", "thump")
betrayed("nobody_opens_a_door", 80, "Somebody has told the enemy where one of your groups is")

-- What isn't there. -----------------------------------------------------------------------------------------------------
-- One in four of theirs, on top of what they bring. A false one hurts nobody and is gone as soon as he is hit.
local FALSE = 4
local function vanish(s)
  if s.dead ~= 0 then return end
  QM.Particles.spawn("wh_dust", s.x, s.y)
  if G.of(s) then G.leave(s) end
  -- Where the game puts those who are alive and not on the field.
  s.x, s.y, s.targetx, s.targety, s.dead, s.health = 10000, 10000, 10000, 10000, 1, 0
end
W.condition("mirage", {
  start = function(c)
    c.made = 0
    for _, group in ipairs(G.all("axis")) do
      local men = group.kind ~= "vehicle" and G.men(group) or {}
      for i = FALSE, max(#men, FALSE), FALSE do
        local like = men[min(i, #men)]
        if like and like.wh and W.battle.room("axis") > 0 then
          local x, y = K.free(like.x + K.either(60), like.y + K.either(60))
          local s = A.spawn(like.wh.unit, "axis", x, y, { origin = like.wh.origin })
          if s then
            s.wh.mirage, c.made = true, c.made + 1
            G.join(group, s)
          end
        end
      end
    end
  end,
  tick = function()
    local real = W.missions.waiting("axis") > 0
    for _, s in ipairs(A.all("axis")) do real = real or not s.wh.mirage end
    if real then return end
    for _, s in ipairs({ unpack(A.all("axis")) }) do vanish(s) end
  end,
  hurt = function(c, s, _, source)
    if s.wh and s.wh.mirage then
      c.gone = (c.gone or 0) + 1
      vanish(s)
      return 0
    end
    if source.by and source.by.wh and source.by.wh.mirage then return 0 end
  end,
  ground = function(_, x0, y0, x1, y1)
    g.setColor(0, 0, 0, 0.42)
    for _, side in ipairs(K.SIDES) do
      for _, s in ipairs(A.all(side)) do
        if not s.wh.mirage and (side == "allied" or s.flagged > 0) and s.x > x0 - 40 and s.x < x1 + 40 and s.y > y0 - 40 and s.y < y1 + 40 then
          g.ellipse("fill", s.x + 13, s.y + 15, 19, 11)
        end
      end
    end
  end,
})

-- Those who have goggles or lenses, or look through glass.
local GOGGLES = {}
for id in ("kasrkin krieg krieg_grenadier ratling ratling_spotter snipa_boy enginseer combat_servitor lascannon missile_gunner mek big_mek"):gmatch("%S+") do GOGGLES[id] = true end
local GLARE = { at = 210, seconds = 240 }
W.condition("snow_blind", {
  blind = function(_, from, to)
    if not from.weapon or from.wh and GOGGLES[from.wh.unit] or K.level(GLARE) < 0.5 then return false end
    return apart(from, to.x, to.y) > K.sight(from) / 2
  end,
  screen = function(_, w, h)
    local k, left = K.level(GLARE)
    if W.now() < GLARE.at then K.clock("The sun is overhead in", left, w)
    elseif k > 0 then
      g.setColor(1, 1, 1, 0.34 * k)
      g.rectangle("fill", 0, 0, w, h)
      K.clock("The glare lasts for", left, w)
    end
  end,
})

-- Who can hide. ---------------------------------------------------------------------------------------------------------
K.buff("sneaking", { name = "Sneaking", stealth = 100, move_bonus = -40 })
local LOUD = 5
local fired = {}
W.condition("proppa_sneaky", {
  enter = function() fired = {} end,
  on_soldier_fired = function(_, s) fired[s.id] = W.now() end,
  hold = function(_, s)
    local group = s.faction == "allied" and G.of(s)
    if not group or group.kind ~= "mob" or W.now() - (fired[s.id] or -1e9) < LOUD then return end
    local o = group.order
    if o and (o.run or o.attack) then return end
    return "sneaking"
  end,
})

-- Their Weirdboy and the swarm feel each other.
K.buff("no_hiding", { name = "Nowhere to hide", stealth = -200 })
W.condition("big_head", {
  plan = function(forces)
    for _, e in ipairs(forces.axis) do if e.unit == "weirdboy" and not (e.at or e.call or e.reserve) then return end end
    table.insert(forces.axis, { unit = "weirdboy", n = 1, tag = "big_head" })
  end,
  tick = function(c)
    local lives = false
    for _, s in ipairs(A.all("axis")) do lives = lives or s.wh.unit == "weirdboy" end
    c.met = c.met or lives
    if c.met and not lives and not c.over then
      c.over = true
      K.tell("The Weirdboy is dead, and nobody feels anybody any more")
    end
    if c.over then return end
    for _, side in ipairs(K.SIDES) do K.show_all(W.other(side), A.all(side), 2) end
  end,
  hold = function(c) return not c.over and "no_hiding" or nil end,
})

-- Mines and ways. -------------------------------------------------------------------------------------------------------
-- Wherever one of them has walked there is no mine: it lies beside his way.
W.condition("minefields_marked", {
  every = 0.2,
  tick = function(c)
    for _, m in ipairs(player.mineField) do
      local by
      A.near(m.x, m.y, 40, function(s) by = s return true end, "axis")
      if by then
        m.y = m.y + (m.y >= by.y and 1 or -1) * 78
        if m.y < 30 or m.y > QM.Camera.height() - 30 then m.y = by.y + (by.y < 300 and 78 or -78) end
        c.moved = (c.moved or 0) + 1
      end
    end
  end,
})
-- Mines that are drawn on your map, and a tunnel that only you know.
local old = K.passages({
  yours = true,
  start = function(c)
    c.mines = 0
    for i = 1, 4 do
      local x, y = K.spot(0.2 + 0.12 * i, 0.26 + 0.12 * i)
      for k = 1, 7 do
        table.insert(player.mineField, {
          faction = "axis", type = "ATMine", x = x + K.either(60), y = K.on_map(y + (k - 4) * 48), radius = 25, explo = W.id("card_mine"), flagged = 1, rotation = 0,
        })
        c.mines = c.mines + 1
      end
    end
    local x, y = K.spot(0.12, 0.2)
    c.doors[1] = { x = x, y = y, to = 2 }
    x, y = K.spot(0.6, 0.72)
    c.doors[2] = { x = x, y = y, to = 1 }
  end,
})
local doors = old.ground
function old.ground(c, x0, y0, x1, y1)
  doors(c, x0, y0, x1, y1)
  g.setLineWidth(2)
  for _, m in ipairs(player.mineField) do
    if m.flagged > 0 and m.x > x0 and m.x < x1 and m.y > y0 and m.y < y1 then
      g.setColor(1, 0.3, 0.2, 0.9)
      g.polygon("line", m.x, m.y - 17, m.x + 16, m.y + 11, m.x - 16, m.y + 11)
      g.circle("fill", m.x, m.y + 2, 4)
    end
  end
end
W.condition("old_hands", old)

-- Somebody who wants to talk. -------------------------------------------------------------------------------------------
local MEETS, CAUGHT, TELLS = 95, 60, 60
W.condition("old_comrades", {
  every = 0.5,
  start = function(c)
    c.x, c.y = K.spot(0.42, 0.52)
    c.origin = W.side("axis").origin
    K.arrive("axis", { { unit = "commissar", n = 1 } }, K.box(min(player.endLine - 300, c.x + 1900), c.y, 6), "old_comrades")
  end,
  tick = function(c)
    if (c.told or 0) > W.now() then K.show_all("allied", A.all("axis"), 2) end
    if c.over then return end
    local met = false
    A.near(c.x, c.y, MEETS, function() met = true return true end, "allied")
    if met then
      c.over, c.told = "yours", W.now() + TELLS
      return K.tell("He has told you where the enemy's troops are")
    end
    for _, group in ipairs(K.tagged("old_comrades")) do
      K.keep(group)
      for _, s in ipairs(G.men(group)) do
        if s.wh.unit == "commissar" and apart(s, c.x, c.y) < CAUGHT then
          c.over = "theirs"
          QM.Sounds.play("fg42Sound", 0.6)
          return K.tell("His Commissar has found him first")
        end
      end
      if not group.order then K.order(group, { x = c.x, y = c.y }) end
    end
  end,
  ground = function(c)
    if c.over or not c.x then return end
    K.figure("cadian", c.origin, 3, "idle", c.x, c.y, pi)
    local wave = 4 * sin(W.now() * 5)
    g.setColor(0.4, 0.3, 0.2)
    g.setLineWidth(3)
    g.line(c.x - 10, c.y, c.x - 14, c.y - 46)
    g.setColor(0.95, 0.95, 0.92)
    g.polygon("fill", c.x - 14, c.y - 46, c.x + 14, c.y - 44 + wave, c.x + 13, c.y - 26 + wave, c.x - 12, c.y - 28)
  end,
})

-- Both sides wear the same uniform: he looks twice before he shoots at somebody far away.
local SURE = 300
local looks = {}
W.condition("friendly_fire", {
  enter = function() looks = {} end,
  aim = function(_, s, target)
    if apart(s, target.x, target.y) <= SURE then return end
    local l = looks[s.id]
    if not l or l.at ~= target.id then
      l = { at = target.id, till = W.now() + 1 + love.math.random() }
      looks[s.id] = l
    end
    if W.now() < l.till then return false end
  end,
})

-- A force against yours. ------------------------------------------------------------------------------------------------
-- Two fifths of theirs become what does most against what you bring: against armour, against a crowd, or against a few good ones.
local AGAINST = 0.4
function K.answer(force)
  local armour, crowd, all = 0, 0, 0
  for _, e in ipairs(force) do
    local n, item = W.muster.points({ e }), W.muster.item(e.unit)
    local plate = type(item.armour) == "table" and item.armour.front or item.armour or 0
    all = all + n
    if W.vehicles.is(e.unit) or plate >= 2 then armour = armour + n elseif (item.cost or 0) <= 9 then crowd = crowd + n end
  end
  if armour > all * 0.3 then return "at" elseif crowd > all * 0.5 then return "heavy" end
  return "elite"
end
--- Two fifths of a force become so many of one unit, for a part: "at", "heavy", "elite". s: that side of the spec.
function K.counter(theirs, s, role, tag)
  local unit = W.armies[s.army].roles[role]
  local least, most = W.muster.size(unit, s.origin)
  local all = W.muster.points(theirs)
  local where, left = {}, all * AGAINST
  for i = #theirs, 1, -1 do
    local e = theirs[i]
    if #theirs > 1 and left > 0 and e.tag ~= "commander" then
      table.remove(theirs, i)
      left = left - W.muster.points({ e })
      where[#where + 1] = { from = e.from, at = e.at, call = e.call, reserve = e.reserve }
    end
  end
  local room, cost, i = all - W.muster.points(theirs), W.muster.points({ { unit = unit, n = 1 } }), 0
  repeat
    local n = max(least or 1, min(most or 5, 6, floor(room / cost)))
    local at = where[i % max(1, #where) + 1] or {}
    theirs[#theirs + 1] = { unit = unit, n = n, from = at.from, at = at.at, call = at.call, reserve = at.reserve, tag = tag }
    room, i = room - n * cost, i + 1
  until room < cost * (least or 1)
end
W.condition("they_knew", { plan = function(forces, spec) K.counter(forces.axis, spec.sides.axis, K.answer(forces.allied), "they_knew") end })
