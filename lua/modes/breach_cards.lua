-- What the forty sector cards of Breach Line do, for either side. Names, texts, prices and times are in data/modes.lua.
--
-- CARDS[id] = {
--   aim                      "line" when it needs two spots. Without it one spot in a sector of yours
--   can(m, side, i, x, y, x2, y2)     false and a sentence when it can't be played in sector i there
--   start(m, e)              e is what is remembered of it in m.own.on: { id, side, z = the sector, x, y, x2, y2, from, till }. false: over at once
--   tick(m, e, dt)           twice a second. true: it is over
--   stop(m, e, lost)         when it ends. lost: because the sector was lost
--   stays                    it goes on when the sector is lost
--   draw(m, e)               on the ground
--   where, score, need(m, side, i)    for the machine: "front", "rear" or "road", how much it is worth there, and whether it makes sense
-- }
-- Cards for a carrier wait in m.own.on until sent, passes, blocks or lost below finds them.
local W = MnB40k
local A, G, B, V = W.army, W.groups, W.battle, W.vehicles

return function(M)
local K = {}
local CARDS = {}
K.CARDS = CARDS
local Panel = require("mud_and_blood_40000/modes/panel")
local kit, cond = W.cards.kit, W.conditions.kit
local ROWS = W.data("modes").sector_cards
local OWNER = W.id("breach_cards")
local cos, floor, max, min, pi, sin, sqrt = math.cos, math.floor, math.max, math.min, math.pi, math.sin, math.sqrt
local rng = M.rng
local now = W.now

-- The numbers that the texts leave open, in seconds, pixels and points.
local N = {
  kitchen = 260, calm = 5, carry = 7, board = 55, sees = 60, smoke = 95, name = 10, burnt = 260, fake = 200, fake_worth = 60,
  ways = 330, mines = 10, tarp = { reach = 400, every = 9, damage = 320, hp = 260 }, tunnel = 70, found = 160, lane = 70, gate = 26,
  tolls = 1, cut = { r = 70, seconds = 6 }, shells = 8, falls = 10, landing = 200, jump = 130, mouth = { hp = 700, opens = 5 }, climb = 420,
  wire_in = 40, room = 15, repair = 30, next_shift = 3, load = 30, deck = 90, pushes = 220,
}
local BUFFS = {
  duckboards = { name = "Duckboards", move_bonus = 25 }, lying = { name = "Heads down", move_bonus = -100, pin_resist = 100 },
  running = { name = "Everyone here", move_bonus = 50, pin_resist = 100 }, dat_way = { name = "Dat way!", pin_resist = 100, move_bonus = 15 },
  below = { name = "In the cellar", stealth = 100, move_bonus = -100 },
}
for id, keys in pairs(BUFFS) do
  keys.stack = false
  QM.Buffs.define(W.id("breach_" .. id), keys)
end
local function buff(s, id) QM.Buffs.give(s, W.id("breach_" .. id), { time = 1.5 }) end

local function run() return M.run() end
local function apart(a, x, y) return sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
local function toward(side) return side == "allied" and 1 or -1 end
local function box(m, i) return M.sector(m, i).box end
local function mid(m, i) local b = box(m, i) return (b[1] + b[3]) / 2, (b[2] + b[4]) / 2 end
local function inside(m, i, e) local b = box(m, i) return e.x >= b[1] and e.x <= b[3] and e.y >= b[2] and e.y <= b[4] end
local function people(m, i, side) return W.missions.within(side, M.sector(m, i)) end
local function groups(m, i, side)
  local out = {}
  for _, g in ipairs(G.all(side)) do
    local x, y = G.centre(g)
    if x and x >= box(m, i)[1] and x <= box(m, i)[3] and not K.is_carrier(m, g) then out[#out + 1] = g end
  end
  return out
end
function K.is_carrier(m, g)
  for _, c in ipairs(m.own.carriers) do for _, id in ipairs(g.members) do if id == c.id then return true end end end
  return false
end
local function nearest_group(m, side, x, y, reach, test)
  local best, least
  for _, g in ipairs(G.all(side)) do
    local gx, gy = G.centre(g)
    local d = gx and sqrt((gx - x) ^ 2 + (gy - y) ^ 2)
    if d and d <= reach and (not least or d < least) and not K.is_carrier(m, g) and g.kind ~= "vehicle" and (not test or test(g)) then best, least = g, d end
  end
  return best
end
local function say(side, text) if side == "allied" then W.missions.say(text) end end
local function show(side, list) for _, s in ipairs(list) do cond.show(side, s, 2) end end
local function active(m, id, side, i)
  for _, e in ipairs(m.own.on) do if e.id == id and (not side or e.side == side) and (not i or e.z == i) then return e end end
end
K.active = active
local function finish(m, e, lost)
  for i, o in ipairs(m.own.on) do if o == e then table.remove(m.own.on, i) break end end
  local def = CARDS[e.id]
  if def.stop then def.stop(m, e, lost) end
end
K.finish = finish
local function bodies(m, i)
  local out = {}
  for _, d in ipairs(Panel.bodies()) do if inside(m, i, d) then out[#out + 1] = d end end
  return out
end
local function put(side, units, x, y)
  local ids, g = W.missions.put(side, units, x, y)
  return ids, g
end
local function fit(id) local s = A.by_id(id) return s and A.fit(s) and s or nil end

-- Common. --------------------------------------------------------------------------------------------------------------------------------
CARDS.dig_in = { where = "front", score = 1, need = function(m, side, i) return not active(m, "dig_in", side, i) end,
  start = function(m, e)
    local x = toward(e.side) == 1 and box(m, e.z)[3] - 120 or box(m, e.z)[1] + 120
    e.x = x
    for k = 0, floor((QM.Camera.height() - 160) / 190) do Panel.cover("breach_trench" .. e.nr, x, 100 + k * 190, { shape = "box", value = 60, width = 90, length = 170 }, e.side) end
  end,
  stop = function(_, e) Panel.uncover("breach_trench" .. e.nr) end,
  draw = function(_, e)
    local g = love.graphics
    for k = 0, floor((QM.Camera.height() - 160) / 190) do
      local y = 100 + k * 190
      g.setColor(0.3, 0.23, 0.15)
      g.rectangle("fill", e.x - 34, y - 88, 68, 176, 12)
      g.setColor(0.12, 0.09, 0.06)
      g.rectangle("fill", e.x - 18, y - 82, 36, 164, 8)
    end
  end,
}
local seen_health = {}                 -- by soldier: his health at the last look
CARDS.field_kitchen = { where = "rear", score = 0.8, need = function(m, side, i)
    local n = 0
    for _, s in ipairs(people(m, i, side)) do if s.health < s.maxHealth * 0.8 then n = n + 1 end end
    return n >= 3
  end,
  tick = function(_, e, dt)
    local hurt = {}
    A.near(e.x, e.y, N.kitchen, function(s)
      local was = seen_health[s]
      if was and s.health < was then e.shot = e.shot or {} e.shot[tostring(s.id)] = now() end
      if s.health < s.maxHealth then
        hurt[#hurt + 1] = s
        if now() - (e.shot and e.shot[tostring(s.id)] or -99) > N.calm then A.heal(s, dt) end
      end
      seen_health[s] = s.health
    end, e.side)
    show(W.other(e.side), hurt)
  end,
  draw = function(_, e)
    local g, t = love.graphics, now()
    g.setColor(0.15, 0.15, 0.14)
    g.rectangle("fill", e.x - 26, e.y - 16, 52, 32, 5)
    g.setColor(0.9, 0.45, 0.15)
    g.circle("fill", e.x - 10, e.y, 8)
    g.setColor(0.6, 0.6, 0.56)
    g.circle("fill", e.x + 12, e.y, 10)
    for i = 0, 6 do
      local k = (t * 0.25 + i / 7) % 1
      g.setColor(0.7, 0.7, 0.7, 0.4 * (1 - k))
      g.circle("fill", e.x + sin(t + i) * 8, e.y - 20 - k * 150, 8 + k * 20)
    end
  end,
}
CARDS.trip_flares = { where = "front", score = 0.75, need = function(m, side, i) return not active(m, "trip_flares", side, i) end,
  tick = function(m, e)
    local foes = people(m, e.z, W.other(e.side))
    if not e.lit then
      if not foes[1] then return end
      e.lit = now() + 30
      say(e.side, "A trip flare has gone up in sector " .. e.z)
    end
    for _, s in ipairs(foes) do unstealth(s) end
    show(e.side, foes)
    return now() >= e.lit
  end,
  draw = function(m, e)
    local x = toward(e.side) == 1 and box(m, e.z)[3] - 40 or box(m, e.z)[1] + 40
    if e.lit then return cond.glow((box(m, e.z)[1] + box(m, e.z)[3]) / 2, QM.Camera.height() / 2, 900, 1, 0.95, 0.8, 0.25) end
    if e.side ~= "allied" then return end
    love.graphics.setColor(0.8, 0.8, 0.7, 0.5)
    love.graphics.setLineWidth(1)
    love.graphics.line(x, 30, x, QM.Camera.height() - 30)
  end,
}
local function downed(m, i, side)
  local out = {}
  for _, s in ipairs(player.deployedTroops) do if s.faction == side and s.wh and s.dead == 0 and s.health > 0 and s.health <= 10 and not s.wh.ride and inside(m, i, s) then out[#out + 1] = s end end
  return out
end
CARDS.stretcher_party = { where = "front", score = 0.9, need = function(m, side, i) return #downed(m, i, side) >= 2 end,
  start = function(_, e)
    local g
    e.who, g = put(e.side, { { W.armies[W.side(e.side).army].roles.line, 2 } }, e.x, e.y)
    if g then g.fire, g.still = "hold", 1e9 end
    e.busy = now() + N.carry
  end,
  tick = function(m, e)
    local s = fit(e.who[1]) or fit(e.who[2])
    if not s then return true end
    local list = downed(m, e.z, e.side)
    table.sort(list, function(a, b) return apart(a, s.x, s.y) < apart(b, s.x, s.y) end)
    local one = list[1]
    local g = G.of(s)
    if not one or not g then return end
    if apart(one, s.x, s.y) > 60 then
      e.busy, g.still = now() + N.carry, nil
      G.order(g, { x = one.x, y = one.y, run = true })
      g.still = 1e9
    elseif now() >= e.busy then
      m.own.back = m.own.back or { allied = {}, axis = {} }
      table.insert(m.own.back[e.side], { unit = one.wh.unit, name = one.name, level = one.wh.level })
      B.off(one)
      e.busy = now() + N.carry
    end
  end,
  stop = function(_, e) for _, id in ipairs(e.who) do local s = A.by_id(id) if s and s.dead == 0 then B.off(s) end end end,
}
CARDS.roadblock = { where = "road", score = 0.85, need = function(m, side, i) return not active(m, "roadblock", side, i) end,
  start = function(m, e)
    e.road = M.road_at(m, e.x, e.y)
    e.y = M.road_y(m, e.road, e.x)
  end,
  draw = function(_, e)
    local g = love.graphics
    g.setColor(0.12, 0.1, 0.09)
    g.rectangle("fill", e.x - 30, e.y - 70, 60, 140, 8)
    g.setColor(0.36, 0.22, 0.14)
    g.rectangle("fill", e.x - 24, e.y - 62, 48, 122, 6)
    g.setColor(0.2, 0.18, 0.17)
    g.rectangle("fill", e.x - 18, e.y - 30, 36, 44, 5)
  end,
}
CARDS.duckboards = { where = "road", score = 0.6, need = function(m, side, i) return not active(m, "duckboards", nil, i) end,
  tick = function(m, e)
    local b = box(m, e.z)
    for _, side in ipairs({ "allied", "axis" }) do
      for _, s in ipairs(people(m, e.z, side)) do
        if math.abs(s.y - e.y) < 60 and s.x > b[1] and s.x < b[3] then
          -- Whatever slows him takes nothing here: the planks give back what mud and water have taken.
          buff(s, "duckboards")
          if (s.moveBonus or 0) < 0 then s.moveBonus = 25 end
        end
      end
    end
  end,
  draw = function(m, e)
    local g, b = love.graphics, box(m, e.z)
    for x = max(20, b[1]), b[3] - 24, 28 do
      g.setColor(0.18, 0.13, 0.08)
      g.rectangle("fill", x, e.y - 34, 24, 70)
      g.setColor(0.48, 0.36, 0.22)
      g.rectangle("fill", x + 2, e.y - 32, 20, 64)
    end
  end,
}
CARDS.heads_down = { where = "front", score = 0.7, need = function(m, side, i)
    for _, mark in ipairs(kit.state().marks) do if mark.side ~= side and mark.lands > now() and mark.x > box(m, i)[1] and mark.x < box(m, i)[3] then return true end end
    return false
  end,
  start = function(m, e)
    e.who = {}
    for _, s in ipairs(people(m, e.z, e.side)) do e.who[tostring(s.id)] = true end
  end,
  tick = function(m, e)
    for _, s in ipairs(people(m, e.z, e.side)) do
      if e.who[tostring(s.id)] and not s.wh.uncounted then
        buff(s, "lying")
        s.wh.lies = now() + 1
        s.targetx, s.targety = s.x, s.y
        if s.weapon and not s.creature and s.aim == 0 then QM.AI.state(s, "proneAim", 0.6) end
      end
    end
  end,
}
CARDS.get_up_there = { where = "front", score = 0.75, need = function(m, side, i) return not active(m, "get_up_there", side) end,
  start = function(_, e)
    local g
    e.who, g = put(e.side, { { W.armies[W.side(e.side).army].roles.line, 1 } }, e.x, e.y)
    if g then g.still = 1e9 end
  end,
  tick = function(m, e)
    local s = fit(e.who[1])
    if not s then return true end
    if s.creature then s.creature.deaf = 0 end
    s.flagged = max(s.flagged, 2)
    show(W.other(e.side), { s })
    for _, i in ipairs(M.beside(m, e.z)) do show(e.side, people(m, i, W.other(e.side))) end
  end,
  stop = function(_, e) local s = fit(e.who[1]) local g = s and G.of(s) if g then g.still = nil end end,
  draw = function(_, e)
    local g = love.graphics
    g.setColor(0.15, 0.12, 0.09)
    g.setLineWidth(5)
    for _, d in ipairs({ { -24, -24 }, { 24, -24 }, { -24, 24 }, { 24, 24 } }) do g.line(e.x, e.y, e.x + d[1], e.y + d[2]) end
    g.setColor(0.44, 0.33, 0.2)
    g.rectangle("fill", e.x - 18, e.y - 18, 36, 36)
  end,
}
CARDS.everyone_here_now = { where = "front", score = 0.9, need = function(m, side, i) return #people(m, i, W.other(side)) > #people(m, i, side) end,
  start = function(m, e)
    e.who = {}
    for _, i in ipairs(M.beside(m, e.z)) do
      if M.sector(m, i).owner == e.side then
        for _, g in ipairs(groups(m, i, e.side)) do
          if not (g.still and g.still > now()) and G.order(g, { x = e.x, y = e.y, run = true }) then e.who[#e.who + 1] = g.id end
        end
      end
    end
  end,
  tick = function(_, e)
    for _, id in ipairs(e.who) do
      local g = G.get(id)
      for _, s in ipairs(g and G.men(g) or {}) do if s.weapon then buff(s, "running") s.pinned = 0 end end
    end
  end,
}
local function restock(s)
  if s.weapon then s.weapon.ammo, s.weapon.jammed = max(s.weapon.ammo or 0, s.weapon.magazine or s.weapon.maxAmmo or s.weapon.ammo or 0), 0 end
  for skill in pairs(s.wh.cool or {}) do if skill:find("grenade", 1, true) or skill:find("bomb", 1, true) then s.wh.cool[skill] = nil return end end
end
CARDS.go_through_their_pockets = { where = "rear", score = 0.6, need = function(m, side, i) return #bodies(m, i) >= 4 and #people(m, i, side) >= 3 end,
  start = function(_, e) if W.armies[W.side(e.side).army].creatures then e.till = now() + 30 end end,
  tick = function(m, e, dt)
    local men, list = people(m, e.z, e.side), bodies(m, e.z)
    if not men[1] or not list[1] then return true end
    for _, s in ipairs(men) do if s.aim ~= nil then s.aim, s.currentROF = 0, 0 end end
    -- They get to all of them in the time there is.
    e.owed = (e.owed or 0) + #list * dt / max(1, e.till - now())
    while e.owed >= 1 and list[1] do
      e.owed = e.owed - 1
      local d = table.remove(list)
      d.take()
      if W.armies[W.side(e.side).army].creatures then W.cards.gain(e.side, 1 / 3, d.x, d.y) else restock(men[rng(#men)]) end
    end
  end,
}
CARDS.light_the_barrels = { where = "road", score = 0.7, need = function(m, side, i)
    for _, c in ipairs(m.own.carriers) do if c.side == side and math.abs(c.sector - i) <= 1 then return true end end
    return false
  end,
  start = function(m, e)
    local b = box(m, e.z)
    for _, x in ipairs({ max(40, b[1]), min(player.endLine, b[3]) }) do
      for y = 30, QM.Camera.height(), N.smoke do
        kit.later(rng() * 1.5, "smoke", { x = x, y = y, lasts = 60 })
        if y % 3 < 1 then QM.Fire.start(x, y, { size = 2, time = 50 }) end
      end
    end
  end,
}
CARDS.this_ones_ours = { where = "front", score = 0.6, need = function(m, side, i) return #groups(m, i, side) > 0 and not active(m, "this_ones_ours", side) end,
  can = function(m, side, i, x, y)
    local g = nearest_group(m, side, x, y, 700)
    if not g or M.at(m, (G.centre(g))) ~= i then return false, "None of your groups is near that spot." end
    return true
  end,
  start = function(m, e)
    local g = nearest_group(m, e.side, e.x, e.y, 700)
    if not g then return false end
    local s = G.men(g)[1]
    e.group, e.name = g.id, g.name or s and s.name or "Ours"
  end,
  tick = function(m, e, dt)
    local g = G.get(e.group)
    local men = g and G.men(g) or {}
    if men[1] then
      local x = G.centre(g)
      e.here = M.at(m, x) == e.z
      for _, s in ipairs(e.here and men or {}) do for skill, at in pairs(s.wh.cool or {}) do if at > now() then s.wh.cool[skill] = at - dt end end end
      return
    end
    if e.here then for _, s in ipairs(A.all(e.side)) do s.morale = max(0, s.morale - N.name) end say(e.side, "The group of " .. e.name .. " is gone, and everybody has less morale") end
    return true
  end,
  draw = function(_, e)
    local g = love.graphics
    g.setColor(0.2, 0.19, 0.18)
    g.rectangle("fill", e.x - 70, e.y - 16, 140, 32)
    g.setFont(W.ui.font(17, true))
    g.setColor(0.95, 0.9, 0.8)
    g.printf(e.name, e.x - 68, e.y - 11, 136, "center")
  end,
}
CARDS.climb_on = { where = "road", score = 0.6, need = function(m, side) return m.own.sides[side].next - now() < 30 or m.own.sides[side].ready > 0 end }
CARDS.field_telephone = { where = "front", score = 0.65, need = function(m, side, i) return not active(m, "field_telephone", side, i) end,
  draw = function(m, e)
    local g, b = love.graphics, box(m, e.z)
    g.setLineWidth(2)
    for x = b[1] + 80, b[3], 220 do
      g.setColor(0.3, 0.22, 0.14)
      g.rectangle("fill", x - 4, e.y - 4, 8, 8)
      g.setColor(0.08, 0.08, 0.08)
      if x + 220 < b[3] then g.line(x, e.y, x + 110, e.y + 8, x + 220, e.y) end
    end
  end,
}
CARDS.somefin_to_hit = { where = "rear", score = 0.6, need = function(m, side, i)
    for _, g in ipairs(groups(m, i, side)) do if g.kind == "mob" and g.itch > 40 then return true end end
    return false
  end,
  start = function(_, e) e.itch = {} end,
  tick = function(m, e)
    for _, g in ipairs(groups(m, e.z, e.side)) do
      if g.kind == "mob" and not g.order then
        local key = tostring(g.id)
        e.itch[key] = min(e.itch[key] or g.itch, g.itch)
        g.itch = e.itch[key]
      end
    end
  end,
  draw = function(_, e)
    local g = love.graphics
    g.setColor(0.3, 0.2, 0.1)
    g.setLineWidth(5)
    g.line(e.x - 22, e.y, e.x + 22, e.y)
    g.setColor(0.78, 0.66, 0.34)
    g.ellipse("fill", e.x, e.y, 13, 17)
    g.setColor(0.35, 0.42, 0.28)
    g.circle("fill", e.x, e.y - 12, 8)
  end,
}
CARDS.hungry_ground = { where = "front", score = 0.85, need = function(m, _, i) return #bodies(m, i) >= 5 end,
  tick = function(m, e, dt)
    local list = bodies(m, e.z)
    e.owed = min(3, (e.owed or 0) + dt / 2)
    if e.owed >= 1 and list[1] then
      e.owed = e.owed - 1
      list[1].take()
      W.cards.gain(e.side, 1 / 3, list[1].x, list[1].y)
    end
  end,
  draw = function(m, e)
    local g, b = love.graphics, box(m, e.z)
    g.setColor(0.5, 0.2, 0.3, 0.8)
    g.setLineWidth(4)
    for i = 1, 40 do
      local x, y = b[1] + (i * 0.618 % 1) * (b[3] - b[1]), 40 + (i * 0.755 % 1) * (QM.Camera.height() - 80)
      local a = sin(now() * 2 + i) * 9
      g.line(x, y, x + a * 0.5, y - 14, x + a, y - 28)
    end
  end,
}

-- Uncommon. ------------------------------------------------------------------------------------------------------------------------------------
CARDS.dummy_camp = { where = "front", score = 0.6,
  need = function(m, side, i) return #people(m, i, side) == 0 end,
  can = function(m, side, i)
    if #people(m, i, side) > 0 then return false, "There are troops of yours in this sector." end
    return true
  end,
  start = function(m, e)
    local x, y = mid(m, e.z)
    e.at = {}
    for k = 1, 3 do local fx, fy = m.free(x + (k - 2) * 260, y + (k % 2 * 2 - 1) * 180, 40) e.at[k] = { x = fx, y = fy } end
  end,
  tick = function(_, e)
    local other = W.other(e.side)
    local known = W.state.director and W.state.director[other] and W.state.director[other].known
    for k, p in ipairs(e.at) do
      local found = false
      A.near(p.x, p.y, N.fake, function() found = true return true end, other)
      local key = "camp" .. e.nr .. "_" .. k
      if found then
        for i = 1, 3 do if known then known["camp" .. e.nr .. "_" .. i] = nil end end
        say(other, "The camp in sector " .. e.z .. " is empty. Nobody was ever there")
        return true
      end
      if known then known[key] = { x = p.x, y = p.y, at = now(), since = e.from, worth = N.fake_worth, reach = 300 } end
    end
  end,
  stop = function(_, e)
    local st = W.state.director and W.state.director[W.other(e.side)]
    for i = 1, 3 do if st then st.known["camp" .. e.nr .. "_" .. i] = nil end end
  end,
  draw = function(_, e)
    local g = love.graphics
    for _, p in ipairs(e.at) do
      g.setColor(0.16, 0.16, 0.12)
      g.polygon("fill", p.x - 40, p.y + 26, p.x - 40, p.y - 26, p.x + 40, p.y - 26, p.x + 40, p.y + 26)
      g.setColor(0.44, 0.42, 0.3)
      g.polygon("fill", p.x - 36, p.y - 22, p.x + 36, p.y - 22, p.x + 36, p.y - 2, p.x - 36, p.y - 2)
      g.setColor(0.36, 0.34, 0.24)
      g.polygon("fill", p.x - 36, p.y + 22, p.x + 36, p.y + 22, p.x + 36, p.y + 2, p.x - 36, p.y + 2)
      g.setColor(1, 0.55, 0.15, 0.7 + 0.3 * sin(now() * 7 + p.x))
      g.circle("fill", p.x + 64, p.y + 10, 9)
    end
  end,
}
-- Nobody gets through the edge of a sector: whoever is inside stays in, and everybody else out.
local function shut(m, i, dt)
  local b = box(m, i)
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(A.all(side)) do
      if not (s.creature and s.creature.body and s.creature.body.flies) then
        for k, x in ipairs({ b[1], b[3] }) do
          local d = s.x - x
          if math.abs(d) < N.gate + 14 and x > 100 and x < player.endLine then
            local out = k == 1 and d < 0 or k == 2 and d > 0
            local way = (k == 1) == out and -1 or 1
            s.x = x + way * (N.gate + 14)
            s.targetx = way == 1 and max(s.targetx or s.x, s.x) or min(s.targetx or s.x, s.x)
          end
        end
      end
    end
  end
end
local function fence(m, i, wire)
  local g, b = love.graphics, box(m, i)
  for _, x in ipairs({ b[1], b[3] }) do
    if x > 100 and x < player.endLine then
      for y = 20, QM.Camera.height() - 20, 40 do
        if wire then
          g.setColor(0.6, 0.6, 0.6, 0.9)
          g.setLineWidth(2)
          g.circle("line", x, y, 15)
          g.line(x - 12, y - 18, x + 12, y + 18)
        else
          g.setColor(0.14, 0.12, 0.1)
          g.rectangle("fill", x - 14, y - 19, 28, 38)
          g.setColor(0.46, 0.38, 0.28)
          g.rectangle("fill", x - 11, y - 16, 22, 32)
        end
      end
    end
  end
end
CARDS.pull_back_the_wire = { stays = true, where = "front", score = 0.85,
  need = function(m, side, i) return #people(m, i, W.other(side)) == 0 and #people(m, i, side) <= 2 and #M.held(m, side) >= 3 end,
  start = function(m, e)
    e.till = nil
    W.missions.give_zone(M.sector(m, e.z), nil)
  end,
  tick = function(m, e, dt)
    if not e.shut then
      if M.sector(m, e.z).owner then return true end
      local b = box(m, e.z)
      for _, s in ipairs(people(m, e.z, W.other(e.side))) do
        if s.x > b[1] + N.wire_in + 60 and s.x < b[3] - N.wire_in - 60 then
          e.shut = now() + 40
          say(e.side, "The wire has closed behind them in sector " .. e.z)
          say(W.other(e.side), "Wire has closed behind your troops in sector " .. e.z)
          break
        end
      end
      return
    end
    return now() >= e.shut
  end,
  draw = function(m, e) if e.shut then fence(m, e.z, true) end end,
}
CARDS.mind_the_signs = { where = "front", score = 0.8, need = function(m, side, i) return not active(m, "mind_the_signs", side, i) end,
  start = function(m, e)
    local b, h = box(m, e.z), QM.Camera.height()
    e.x = toward(e.side) == 1 and b[3] - 200 or b[1] + 200
    e.ways = { h * 0.25, h * 0.75 }
    e.real = rng(2)
    for i = 1, N.mines do kit.later(rng() * 2, "mine", { side = e.side, x = e.x + (rng() * 2 - 1) * 90, y = e.ways[e.real] + (i - (N.mines + 1) / 2) * 34 }) end
  end,
  draw = function(_, e)
    local g = love.graphics
    for k, y in ipairs(e.ways) do
      g.setColor(0.3, 0.2, 0.1)
      g.rectangle("fill", e.x + 98, y - 4, 26, 8)
      g.setColor(0.75, 0.15, 0.1)
      g.polygon("fill", e.x + 112, y - 28, e.x + 150, y - 28, e.x + 150, y + 2, e.x + 112, y + 2)
      g.setFont(W.ui.font(15, true))
      g.setColor(1, 0.95, 0.85)
      g.printf("MINES", e.x + 106, y - 23, 50, "center")
      if e.side == "allied" and k == e.real then g.circle("line", e.x + 131, y - 13, 32) end
    end
  end,
}
CARDS.still_runs = { where = "road", score = 0.7 }
CARDS.under_the_tarp = { where = "road", score = 0.85, need = function(m, side, i) return not active(m, "under_the_tarp", side, i) end,
  start = function(m, e)
    local r = M.road_at(m, e.x, e.y)
    e.x, e.y = m.free(e.x, M.road_y(m, r, e.x) + 120, 40)
    e.hp, e.wait = N.tarp.hp, 0
  end,
  tick = function(m, e, dt)
    e.wait = e.wait - dt
    if e.fired then
      e.hp = e.hp - cond.wear(e.x, e.y, dt, W.other(e.side))
      if e.hp <= 0 then createExplosion(W.id("card_crash"), e.x, e.y) return true end
    end
    if e.wait > 0 then return end
    local best, least, soldier
    for _, v in ipairs(player.deployedVehicles) do
      local d = v.faction ~= e.side and v.dead ~= 1 and V.unit(v) and not v.wh.disabled and apart(v, e.x, e.y)
      if d and d <= N.tarp.reach and (not least or d < least) then best, least, soldier = v, d, false end
    end
    A.near(e.x, e.y, N.tarp.reach, function(s, d) if A.unit(s) and A.unit(s).monster and (not least or d < least) then best, least, soldier = s, d, true end end, W.other(e.side))
    if not best then return end
    e.wait, e.fired = N.tarp.every, true
    W.shots.shot("wh_battle_cannon", e.x, e.y, best, true)
    createExplosion(W.id("card_lobba"), best.x + 30, best.y)
    local source = { kind = "blast", pen = 3, x = e.x, y = e.y, direct = true }
    if soldier then A.hurt(best, N.tarp.damage, source) else V.hurt(best, N.tarp.damage, source) end
    say(e.side, "The hidden gun in sector " .. e.z .. " has fired")
  end,
  draw = function(_, e)
    local g = love.graphics
    if e.side ~= "allied" and not e.fired then return end
    g.setColor(0.13, 0.12, 0.1)
    g.rectangle("fill", e.x - 32, e.y - 26, 64, 52, 6)
    g.setColor(e.fired and 0.3 or 0.42, e.fired and 0.32 or 0.38, 0.25)
    g.rectangle("fill", e.x - 27, e.y - 21, 54, 42, 6)
    if e.fired then
      g.setColor(0.08, 0.08, 0.08)
      g.setLineWidth(9)
      g.line(e.x, e.y, e.x + toward(e.side) * 58, e.y - 24)
    end
  end,
}
CARDS.down_the_cellar = { stays = true, where = "front", score = 0.65,
  need = function(m, side, i) return #groups(m, i, side) == 1 and #people(m, i, W.other(side)) > #people(m, i, side) * 2 end,
  can = function(m, side, i, x, y)
    local g = nearest_group(m, side, x, y, 700)
    if not g or M.at(m, (G.centre(g))) ~= i then return false, "None of your groups is near that spot." end
    return true
  end,
  start = function(m, e)
    local g = nearest_group(m, e.side, e.x, e.y, 700)
    if not g then return false end
    e.group, g.still, g.sleeps = g.id, 1e9, true
    e.who = {}
    for _, s in ipairs(G.men(g)) do
      e.who[#e.who + 1] = s.id
      s.wh.below, s.wh.uncounted = true, true
      s.targetx, s.targety = s.x, s.y
    end
  end,
  tick = function(m, e)
    local x, y = nil, nil
    for _, id in ipairs(e.who) do
      local s = A.by_id(id)
      if s then
        buff(s, "below")
        s.stealth, s.flagged, s.targetPointer = 100, e.side == "allied" and s.flagged or 0, 0
        x, y = x or s.x, y or s.y
      end
    end
    -- The machine comes out when somebody stands on top of it.
    if e.side == "allied" or not x then return end
    local n = 0
    A.near(x, y, 260, function() n = n + 1 end, "allied")
    return n >= 1 and now() - e.from > 15
  end,
  stop = function(_, e)
    local g = G.get(e.group)
    if g then g.still, g.sleeps = nil, nil end
    for _, id in ipairs(e.who or {}) do
      local s = A.by_id(id)
      if s then
        s.wh.below, s.wh.uncounted, s.stealth = nil, nil, 0
        QM.Buffs.remove(s, W.id("breach_below"))
      end
    end
    say(e.side, "Your group has come out of the cellar")
  end,
}
CARDS.nobody_home = { where = "front", score = 0.8, need = function(m, side, i)
    for _, k in ipairs(M.beside(m, i)) do if M.sector(m, k).owner ~= side and #people(m, k, W.other(side)) == 0 then return #people(m, i, side) >= 4 end end
    return false
  end }
CARDS.room_for_one_more = { where = "road", score = 0.7 }
CARDS.way_through = { aim = "line", where = "front", score = 0.4, need = function(m, side) return #M.held(m, side) >= 3 and not active(m, "way_through", side) end,
  can = function(m, side, i, _, _, x2)
    if not x2 then return #M.held(m, side) >= 2, "You need two sectors for it." end
    local other = M.at(m, x2)
    if other == i or M.sector(m, other).owner ~= side then return false, "It has to end in another sector of yours." end
    return true
  end,
  start = function(m, e)
    local x, y = m.free(e.x, e.y, 40)
    local x2, y2 = m.free(e.x2, e.y2, 40)
    e.c = { doors = { { x = x, y = y, to = 2 }, { x = x2, y = y2, to = 1 } }, waits = {}, machine = 35 }
  end,
  tick = function(_, e, dt)
    if not e.found then for _, d in ipairs(e.c.doors) do A.near(d.x, d.y, N.found, function() e.found = true return true end, W.other(e.side)) end end
    if not e.found then
      -- Until he has found it, only yours are asked.
      local all = G.all
      G.all = function(side) if side then return all(side) end return all(e.side) end
      local ok, err = pcall(K.tunnel().tick, e.c, dt)
      G.all = all
      if not ok then error(err, 0) end
      return
    end
    K.tunnel().tick(e.c, dt)
  end,
  draw = function(_, e) if e.side == "allied" or e.found then K.tunnel().ground(e.c, -1e5, -1e5, 1e5, 1e5) end end,
}
kit.N.way_through = { long = 1e5 }
local tunnel
--- Holes that lead to each other, as the conditions have them.
function K.tunnel()
  tunnel = tunnel or cond.passages({ start = function() end })
  return tunnel
end
CARDS.nothing_in_the_back = { where = "rear", score = 0.65 }
local function to_line(e, x, y)
  local dx, dy = e.x2 - e.x, e.y2 - e.y
  local long = max(1, sqrt(dx * dx + dy * dy))
  local t = ((x - e.x) * dx + (y - e.y) * dy) / long
  return math.abs((x - e.x) * dy - (y - e.y) * dx) / long, t >= -80 and t <= long + 80
end
local function big_gun(s) return s.weapon and s.wh and not s.creature and (W.muster.rule(s.wh.unit).id == "team" or s.wh.unit == W.armies[s.wh.army].roles.heavy or s.wh.unit == W.armies[s.wh.army].roles.at) end
CARDS.fixed_lines = { aim = "line", where = "front", score = 0.7,
  can = function(m, side, i)
    for _, s in ipairs(people(m, i, side)) do if big_gun(s) then return true end end
    return false, "You have no heavy weapon in this sector."
  end,
  need = function(m, side, i) for _, s in ipairs(people(m, i, side)) do if big_gun(s) then return true end end return false end,
  start = function(m, e)
    -- A lane goes on past the spot that was drawn, as far as a heavy weapon reaches.
    local dx, dy = e.x2 - e.x, e.y2 - e.y
    local long = max(1, sqrt(dx * dx + dy * dy))
    e.x2, e.y2 = e.x + dx / long * max(long, 700), e.y + dy / long * max(long, 700)
  end,
  tick = function(m, e)
    local lane = {}
    for _, s in ipairs(A.all(W.other(e.side))) do
      local d, on = to_line(e, s.x, s.y)
      if on and d <= N.lane then lane[#lane + 1] = s end
    end
    show(e.side, lane)
    for _, s in ipairs(people(m, e.z, e.side)) do
      if big_gun(s) then
        local best, least
        for _, o in ipairs(lane) do
          local d = apart(o, s.x, s.y)
          if o.moving == 1 and d <= (tonumber(s.weapon.range) or 400) * 1.2 and (not least or d < least) then best, least = o, d end
        end
        if best then
          if s.targetPointer ~= best.id then QM.AI.target(s, best) end
        else s.targetPointer, s.aim = 0, 0 end
      end
    end
  end,
  draw = function(_, e)
    if e.side ~= "allied" then return end
    local g = love.graphics
    local a = math.atan2(e.y2 - e.y, e.x2 - e.x)
    local px, py = -sin(a) * N.lane, cos(a) * N.lane
    g.setColor(1, 0.86, 0.4, 0.14)
    g.polygon("fill", e.x + px, e.y + py, e.x2 + px, e.y2 + py, e.x2 - px, e.y2 - py, e.x - px, e.y - py)
    g.setColor(1, 0.86, 0.4, 0.7)
    g.setLineWidth(2)
    g.line(e.x + px, e.y + py, e.x2 + px, e.y2 + py)
    g.line(e.x - px, e.y - py, e.x2 - px, e.y2 - py)
  end,
}
CARDS.dat_way = { aim = "line", where = "front", score = 0.8, need = function(m, side, i)
    for _, g in ipairs(groups(m, i, side)) do if g.kind == "mob" and #g.members >= 6 then return true end end
    return false
  end,
  start = function(m, e)
    local d = e.x2 < e.x and -1 or 1
    local i = e.z + d
    if i < 1 or i > M.rules.T.sectors then return false end
    e.tx, e.d, e.who = mid(m, i), d, {}
    for _, g in ipairs(groups(m, e.z, e.side)) do
      if g.kind == "mob" and G.order(g, { x = e.tx, y = select(2, G.centre(g)), run = true }) then
        e.who[#e.who + 1] = g.id
        g.still = e.till
      end
    end
  end,
  tick = function(_, e)
    for _, id in ipairs(e.who) do
      local g = G.get(id)
      for _, s in ipairs(g and G.men(g) or {}) do buff(s, "dat_way") s.pinned = 0 end
    end
  end,
  stop = function(_, e) for _, id in ipairs(e.who or {}) do local g = G.get(id) if g then g.still = nil end end end,
  draw = function(_, e)
    local g, d = love.graphics, e.d
    g.setColor(0.85, 0.2, 0.1, 0.8)
    g.polygon("fill", e.x - d * 150, e.y - 34, e.x + d * 40, e.y - 34, e.x + d * 40, e.y + 34, e.x - d * 150, e.y + 34)
    g.polygon("fill", e.x + d * 40, e.y - 84, e.x + d * 160, e.y, e.x + d * 40, e.y + 84)
  end,
}
CARDS.grot_tollgate = { where = "road", score = 0.75, need = function(m, side, i) return not active(m, "grot_tollgate", side) end,
  start = function(m, e)
    e.road = M.road_at(m, e.x, e.y)
    e.y = M.road_y(m, e.road, e.x)
    local g
    e.who, g = put(e.side, { { "gretchin", 2 } }, e.x, e.y - 90)
    if g then g.still, g.fire = 1e9, "hold" end
    e.health = 0
    for _, id in ipairs(e.who) do 
      local s = A.by_id(id)
      if s then s.wh.toll, e.health = true, e.health + s.health end
    end
  end,
  tick = function(_, e)
    local health = 0
    for _, id in ipairs(e.who) do local s = A.by_id(id) health = health + (s and s.dead == 0 and s.health or 0) end
    if health >= e.health - 1 then return end
    say(e.side, "Somebody has shot at your Grots, and they have run away")
    return true
  end,
  stop = function(_, e) for _, id in ipairs(e.who) do local s = A.by_id(id) if s and s.dead == 0 then B.off(s) end end end,
  draw = function(_, e)
    local g = love.graphics
    for k = 0, 5 do
      if k % 2 == 0 then g.setColor(0.85, 0.75, 0.2) else g.setColor(0.12, 0.12, 0.12) end
      g.rectangle("fill", e.x - 7, e.y - 72 + k * 24, 14, 24)
    end
  end,
}
CARDS.nerve_cord = { where = "front", score = 0.8, need = function(m, side, i) return not active(m, "nerve_cord", side, i) end,
  start = function(_, e) e.cut = 0 end,
  tick = function(m, e, dt)
    for _, s in ipairs(people(m, e.z, e.side)) do
      if s.creature then
        s.creature.deaf = 0
        if s.creature.feral then s.creature.feral = nil end
      end
    end
    local cutting = false
    for _, s in ipairs(people(m, e.z, W.other(e.side))) do if math.abs(s.y - e.y) < N.cut.r then cutting = true end end
    e.cut = cutting and e.cut + dt or 0
    if e.cut < N.cut.seconds then return end
    say(e.side, "The nerve in sector " .. e.z .. " has been cut")
    return true
  end,
  draw = function(m, e)
    local g, b = love.graphics, box(m, e.z)
    local points = {}
    for x = max(20, b[1]), b[3], 60 do points[#points + 1], points[#points + 2] = x, e.y + sin(x * 0.02) * 14 end
    g.setColor(0.25, 0.08, 0.2)
    g.setLineWidth(22)
    g.line(points)
    g.setColor(0.75, 0.35, 0.75, 0.6 + 0.3 * sin(now() * 3))
    g.setLineWidth(8)
    g.line(points)
  end,
}

-- Rare. -----------------------------------------------------------------------------------------------------------------------------------------
CARDS.name_it = { stays = true, where = "rear", score = 1,
  need = function(m, side, i) return not M.at_front(m, i) or #people(m, i, side) >= 8 end,
  start = function(m, e)
    e.ends, e.till = e.till, nil
    m.say(e.side == "allied" and "You have put your name on sector " .. e.z or "The enemy has put up a sign in sector " .. e.z .. ". Take it from him within three minutes")
  end,
  tick = function(m, e)
    local z = M.sector(m, e.z)
    local winner = z.owner == W.other(e.side) and z.owner or now() >= e.ends and z.owner == e.side and e.side
    if not winner then return z.owner == nil and now() >= e.ends end
    M.delivered(m, { side = winner, cards = {} })
    return true
  end,
  draw = function(_, e)
    local g = love.graphics
    g.setColor(0.28, 0.2, 0.12)
    g.rectangle("fill", e.x - 5, e.y, 10, 46)
    g.setColor(0.9, 0.87, 0.75)
    g.rectangle("fill", e.x - 74, e.y - 28, 148, 36)
    g.setFont(W.ui.font(17, true))
    g.setColor(0.1, 0.1, 0.1)
    g.printf("SECTOR " .. e.z .. ", " .. math.ceil(max(0, e.ends - now())), e.x - 72, e.y - 20, 144, "center")
  end,
}
CARDS.send_it_from_here = { where = "front", score = 0.95 }
CARDS.shut_the_gates = { where = "front", score = 0.7,
  need = function(m, side, i)
    for _, c in ipairs(m.own.carriers) do if c.side == side and c.sector == i then return false end end
    return #people(m, i, W.other(side)) == 0
  end,
  tick = function(m, e, dt) shut(m, e.z, dt) end,
  draw = function(m, e) fence(m, e.z, false) end,
}
CARDS.drop_it_on_us = { stays = true, where = "front", score = 1, need = function(m, side, i) return #people(m, i, W.other(side)) >= 8 end,
  start = function(m, e)
    local b, h = box(m, e.z), QM.Camera.height()
    for k = 1, N.shells do
      local x, y = b[1] + (b[3] - b[1]) * (0.1 + 0.8 * rng()), h * (0.08 + 0.84 * rng())
      kit.mark(e.side, "drop_it_on_us", x, y, N.falls + k * 0.35, { r = 130 })
      kit.drop(e.side, N.falls + k * 0.35, "card_basilisk", x, y)
    end
    e.till = now() + N.falls + 4
    m.say("Eight heavy shells are coming down on sector " .. e.z)
  end,
  tick = function(m, e)
    if now() < e.from + N.falls - 2 then return end
    for _, s in ipairs(people(m, e.z, e.side)) do
      s.wh.expects = now() + 1
      buff(s, "lying")
    end
  end,
}
CARDS.reserves_land_here = { where = "front", score = 0.8, need = function(m, side) return not active(m, "reserves_land_here", side) end,
  tick = function(m, e)
    -- He sees the lamps from two sectors away.
    if e.side ~= "allied" and not e.told then
      for i = max(1, e.z - 2), min(7, e.z + 2) do if #people(m, i, "allied") > 0 then e.told = true m.say("The enemy's reserves are landing in sector " .. e.z) break end end
    end
  end,
  draw = function(_, e)
    if e.side ~= "allied" and not e.told then return end
    local g = love.graphics
    g.setColor(0.2, 0.2, 0.18, 0.6)
    g.circle("fill", e.x, e.y, N.landing * 0.7)
    for k = 0, 7 do
      local a = k * pi / 4
      cond.glow(e.x + cos(a) * N.landing * 0.7, e.y + sin(a) * N.landing * 0.7, 40, 1, 0.85, 0.4, 0.7 + 0.3 * sin(now() * 4 + k))
    end
  end,
}
CARDS.all_roads_closed = { where = "road", score = 0.8,
  can = function(m) if #m.own.roads < 2 then return false, "There is only one road here." end return true end,
  need = function(m, side, i) return #people(m, i, side) >= 6 end,
  start = function(m, e)
    e.road = M.road_at(m, e.x, e.y)
    m.own.only_road = { road = e.road, till = e.till }
    for _, c in ipairs(m.own.carriers) do c.road = e.road end
    m.say("All carriers have to go through sector " .. e.z .. " now, by the road " .. (e.road == 1 and "in the middle" or "round it"))
  end,
  stop = function(m) m.own.only_road = nil end,
  draw = function(m, e)
    local g = love.graphics
    for r = 1, #m.own.roads do
      if r ~= e.road then
        for i = 2, M.rules.T.sectors - 1 do
          local x = mid(m, i)
          local y = M.road_y(m, r, x)
          g.setColor(0.8, 0.15, 0.1)
          g.setLineWidth(8)
          g.line(x - 26, y - 26, x + 26, y + 26)
          g.line(x - 26, y + 26, x + 26, y - 26)
        end
      end
    end
  end,
}
local ONCE = { same_again_next_door = true, drop_it_on_us = true, pull_back_the_wire = true, all_roads_closed = true, name_it = true, down_the_cellar = true }
CARDS.same_again_next_door = { where = "front", score = 0.7,
  can = function(m, side, i)
    local some, there = false, false
    for _, e in ipairs(m.own.on) do some = some or e.side == side and e.z == i and not ONCE[e.id] end
    for _, k in ipairs(M.beside(m, i)) do there = there or M.sector(m, k).owner == side end
    if not some then return false, "No sector card is working in this sector." end
    return there, "You hold no sector next to this one."
  end,
  start = function(m, e)
    local best, most
    for _, k in ipairs(M.beside(m, e.z)) do
      local n = M.sector(m, k).owner == e.side and (M.at_front(m, k) and 1 or 0)
      if n and (not most or n > most) then best, most = k, n end
    end
    if not best then return false end
    for _, o in ipairs({ unpack(m.own.on) }) do
      if o.side == e.side and o.z == e.z and o ~= e and not ONCE[o.id] and not active(m, o.id, e.side, best) then
        local x, y = o.x + mid(m, best) - mid(m, e.z), o.y
        K.play(m, o.id, e.side, x, y, o.x2 and o.x2 + x - o.x, o.y2, o.till)
      end
    end
    return false
  end,
}
CARDS.next_shift = { where = "front", score = 0.9, need = function(m, side, i) return #groups(m, i, side) > 0 and not active(m, "next_shift", side, i) end,
  start = function(m, e)
    e.left, e.full = N.next_shift, {}
    for _, g in ipairs(groups(m, e.z, e.side)) do e.full[tostring(g.id)] = #G.men(g) end
  end,
  tick = function(m, e)
    for _, g in ipairs(groups(m, e.z, e.side)) do
      local key, men = tostring(g.id), G.men(g)
      e.full[key] = max(e.full[key] or 0, #men)
      if g.kind == "section" and not g.leaves and e.full[key] >= 4 and #men <= e.full[key] / 2 and men[1] then
        local own, line = W.side(e.side), men[#men].wh.unit
        local rule = W.muster.rule(line)
        g.leaves, g.hand = true, true
        g.still = nil
        G.order(g, { x = e.side == "allied" and 60 or player.endLine + 100, y = G.men(g)[1].y, run = true })
        g.still = 1e9
        B.reinforce(e.side, { { unit = line, n = max(1, e.full[key] - 1), leader = rule.leaders and rule.leaders[1] or own.leader } })
        m.own.leaving = m.own.leaving or {}
        table.insert(m.own.leaving, g.id)
        e.left = e.left - 1
        say(e.side, "A section marches out of sector " .. e.z .. ", and a fresh one is on its way")
        if e.left == 0 then return true end
      end
    end
  end,
}
CARDS.dats_ours_now = { where = "road", score = 1, need = function(m, side)
    for _, c in ipairs(m.own.carriers) do if c.side ~= side then return true end end
    return false
  end }
CARDS.mouth_in_the_road = { where = "road", score = 1, need = function(m, side, i) return not active(m, "mouth_in_the_road", side) end,
  start = function(m, e)
    e.road = M.road_at(m, e.x, e.y)
    e.y, e.hp, e.opens = M.road_y(m, e.road, e.x), N.mouth.hp, now() + N.mouth.opens
  end,
  tick = function(_, e, dt)
    if now() < e.opens then return end
    e.hp = e.hp - cond.wear(e.x, e.y, dt, W.other(e.side))
    if e.hp > 0 then return end
    createExplosion(W.id("card_bio"), e.x, e.y)
    say(e.side, "The mouth in sector " .. e.z .. " is dead")
    return true
  end,
  draw = function(_, e)
    local g = love.graphics
    local open = min(1, max(0.15, (now() - e.from) / N.mouth.opens))
    g.setColor(0.2, 0.07, 0.1)
    g.ellipse("fill", e.x, e.y, 84 * open, 100 * open)
    g.setColor(0.6, 0.2, 0.25)
    g.ellipse("fill", e.x, e.y, 70 * open, 86 * open)
    g.setColor(0.05, 0.02, 0.03)
    g.ellipse("fill", e.x, e.y, 50 * open, 64 * open)
    g.setColor(0.9, 0.86, 0.7)
    for k = 0, 13 do
      local a = k * pi / 7
      g.polygon("fill", e.x + cos(a) * 62 * open, e.y + sin(a) * 78 * open, e.x + cos(a + 0.24) * 62 * open, e.y + sin(a + 0.24) * 78 * open, e.x + cos(a + 0.12) * 34 * open, e.y + sin(a + 0.12) * 46 * open)
    end
  end,
}

-- Playing one. -------------------------------------------------------------------------------------------------------------------------------------
--- Puts a card to work in the sector of a spot. till: until when, for a copy.
function K.play(m, id, side, x, y, x2, y2, till)
  local def, row = CARDS[id], ROWS[id]
  m.own.last_card = (m.own.last_card or 0) + 1
  local e = { id = id, side = side, z = M.at(m, x), x = x, y = y, x2 = x2, y2 = y2, from = now(), nr = m.own.last_card, till = till or row.seconds and now() + row.seconds or nil }
  table.insert(m.own.on, e)
  if def.start and def.start(m, e) == false then finish(m, e) return end
  return e
end
local function allowed(id, side, x, y, x2, y2)
  local m = run()
  if not m then return false, "It only works in Breach Line." end
  if not x then return true end
  local i = M.at(m, x)
  if M.sector(m, i).owner ~= side then return false, "You don't hold that sector." end
  local def = CARDS[id]
  if def.can then return def.can(m, side, i, x, y, x2, y2) end
  return true
end
-- Where the machine would play it, and how much it is worth.
local function wanted(id, side, view)
  local m, def = run(), CARDS[id]
  if not m then return end
  local best, most
  for _, i in ipairs(M.held(m, side)) do
    local front = M.at_front(m, i)
    if (def.where ~= "front" or front) and (def.where ~= "rear" or not front or #M.held(m, side) < 2) then
      local x, y = mid(m, i)
      if allowed(id, side, x, y) and (not def.need or def.need(m, side, i)) then
        local score = def.score + min(0.3, view.near(x, y, 900) / 400)
        if not most or score > most then best, most = i, score end
      end
    end
  end
  if not best then return end
  local x, y = mid(m, best)
  if def.where == "road" then y = M.road_y(m, rng(#m.own.roads), x) end
  if id == "this_ones_ours" or id == "down_the_cellar" then
    local g = groups(m, best, side)[1]
    if g then x, y = G.centre(g) end
  end
  if def.aim == "line" then
    if id == "way_through" then
      for _, i in ipairs(M.held(m, side)) do if i ~= best then return most, x, y, mid(m, i), y end end
      return
    end
    return most, x, y, x + toward(side) * 700, y
  end
  return most, x, y
end
local RARITY = { common = { 0.36, 0.38, 0.4 }, uncommon = { 0.2, 0.38, 0.52 }, rare = { 0.55, 0.36, 0.12 } }
local icons = {}
-- Until somebody has drawn one: the first letters of its name, in the colour of its rarity.
local function icon(row)
  if icons[row.id] then return icons[row.id] end
  local g, was = love.graphics, love.graphics.getCanvas()
  local canvas = g.newCanvas(48, 48)
  g.push("all")
  g.reset()
  g.setCanvas(canvas)
  local c, letters = RARITY[row.rarity], ""
  for word in row.name:gmatch("%a[%a']*") do if #letters < 3 then letters = letters .. word:sub(1, 1):upper() end end
  g.setColor(0.06, 0.06, 0.07)
  g.rectangle("fill", 0, 0, 48, 48)
  g.setColor(c)
  g.rectangle("fill", 2, 2, 44, 44)
  g.setColor(c[1] * 0.6, c[2] * 0.6, c[3] * 0.6)
  g.rectangle("fill", 2, 33, 44, 13)
  g.setFont(QM.UI.font(22))
  g.setColor(1, 1, 0.94)
  g.printf(letters, 0, 6, 48, "center")
  g.setCanvas(was)
  g.pop()
  icons[row.id] = g.newImage(canvas:newImageData())
  return icons[row.id]
end
function K.icon(id) return ROWS[id] and icon(ROWS[id]) or nil end
local LASTS = { until_lost = "Until you lose the sector", one_use = "One use", one_carrier = "One carrier" }
for id, row in pairs(ROWS) do
  if CARDS[id] then
    W.card(id, {
      name = row.name, text = row.text, price = row.price, cools = 0, aim = CARDS[id].aim or "ground",
      can = function(side, x, y, x2, y2) return allowed(id, side, x, y, x2, y2) end,
      want = function(side, view) return wanted(id, side, view) end,
      run = function(side, x, y, x2, y2) K.play(run(), id, side, x, y, x2, y2) end,
    })
    local card = W.cards.card(id)
    card.army, card.icon, card.sector = row.army, function() return icon(row) end, true
    card.lasts = LASTS[row.lasts] or row.seconds and (row.seconds % 60 == 0 and (row.seconds == 60 and "1 minute" or row.seconds / 60 .. " minutes") or row.seconds .. " seconds")
  end
end

-- What the battle asks. -------------------------------------------------------------------------------------------------------------------------------
--- How long a side takes for a sector.
function K.take(m, i, by)
  local z = M.sector(m, i)
  if #people(m, i, W.other(by)) == 0 then
    for _, e in ipairs(m.own.on) do
      if e.id == "nobody_home" and e.side == by then for _, k in ipairs(M.beside(m, e.z)) do if k == i then return 5 end end end
    end
  end
  return z.owner and z.owner ~= by and active(m, "dig_in", z.owner, i) and 40 or M.rules.T.take
end
--- A sector has another owner: what was done to it stops working.
function K.zone(m, i, side, from)
  for _, e in ipairs({ unpack(m.own.on) }) do if e.z == i and e.side == from and side ~= from and not CARDS[e.id].stays then finish(m, e, true) end end
end
--- Where a side's next carrier starts, and until when it stands there.
function K.starts(m, side)
  local e = active(m, "send_it_from_here", side)
  if not e then return end
  finish(m, e)
  return e.z, now() + N.load
end
--- A carrier has left.
function K.sent(m, c)
  local e = active(m, "nothing_in_the_back", c.side)
  if e then
    finish(m, e)
    M.send(m, c.side, #m.own.roads > 1 and 3 - c.road or c.road, {}, { empty = true, from = e.z })
  end
end
--- A carrier is past the middle of a sector.
function K.passes(m, c, i, v)
  local other = W.other(c.side)
  local e = active(m, "climb_on", c.side, i)
  if e then
    finish(m, e)
    local g = nearest_group(m, c.side, v.x, v.y, 1200, function(g) return M.at(m, (G.centre(g))) == i end)
    if g then
      c.riders = {}
      if not v.weapon and V.room(v) > 0 then
        for _, s in ipairs(G.men(g)) do if s.weapon and V.room(v) > 0 and V.board(v, s) then c.riders[#c.riders + 1] = s.id end end
      else c.guard = g.id end                          -- a creature has no seats: they run along with it
      say(c.side, "A group has climbed onto your carrier")
    end
  end
  e = active(m, "room_for_one_more", c.side, i)
  if e and not c.empty then
    finish(m, e)
    c.stop = now() + N.room
    local list = M.offer(m, c.side, 3)
    if c.side == "axis" or m.machine(c.side) then c.cards[#c.cards + 1] = list[1]
    elseif list[1] then
      m.own.second = { carrier = c.id, offer = list }
      Panel.open("second")
    end
  end
  for _, toll in ipairs({ active(m, "grot_tollgate", nil, i) }) do
    if toll.road == c.road then
      W.cards.gain(toll.side, N.tolls, toll.x, toll.y)
      if toll.side ~= c.side then c.stop = now() + 10 end
    end
  end
  e = active(m, "dats_ours_now", other, i)
  if e then
    local g = nearest_group(m, other, v.x, v.y, 900, function(g) return g.kind == "mob" end)
    if g then
      finish(m, e)
      c.jumped = { group = g.id, till = now() + 10 }
      say(other, "Your Boyz are jumping onto their carrier")
    end
  end
end
Panel.make("second", function()
  local m = run()
  local second = m and m.own.second
  if not second then return end
  local options = {}
  for i, id in ipairs(second.offer) do
    local row = M.rules.card(id)
    options[i] = { label = row.name, text = row.text, run = function()
      for _, c in ipairs(m.own.carriers) do if c.id == second.carrier then c.cards[#c.cards + 1] = id end end
      m.own.second = nil
    end }
  end
  return { title = "ROOM FOR ONE MORE", text = "What else goes on your carrier?", options = options }
end)
--- Whether something keeps a carrier from going on.
function K.blocks(m, c, v, dt)
  -- Whoever is about to jump onto it doesn't break it.
  v.wh.spared = (c.jumped or active(m, "dats_ours_now", W.other(c.side), c.sector)) and W.other(c.side) or nil
  -- Those who ran along with it.
  local g = c.guard and G.get(c.guard)
  if g and G.men(g)[1] then
    g.still = nil
    if not g.order or math.abs(g.order.x - v.x) > 200 then G.order(g, { x = v.x + M.way(c) * 60, y = v.y + 90, run = true }) end
    g.still = now() + 2
  end
  if c.jumped then
    local mob = G.get(c.jumped.group)
    local on = 0
    for _, s in ipairs(mob and G.men(mob) or {}) do
      if apart(s, v.x, v.y) <= N.jump then on = on + 1 elseif s.wh.post then QM.AI.move(s, v.x, v.y, true) end
    end
    if now() >= c.jumped.till then
      c.jumped = nil
      if on > 0 then
        local side, id, x, y = W.other(c.side), v.wh.unit, v.x, v.y
        M.take_off(m, c)
        local new = W.missions.park(side, id, x, y)
        new.wh.uncounted = true
        c.id, c.side, c.waits, c.halfway, c.taken = new.id, side, true, true, true
        -- It takes them home, and so it goes the other way. What was on it is theirs.
        local list = {}
        for _, card in ipairs(c.cards) do list[#list + 1] = M.rules.worth_as_much(W.side(side).army, card, M.has(m, side), function() return rng() end, M.works) end
        c.cards = list
        c.home = true
        say(side, "The carrier is yours. It has to get back to your side")
      end
    end
    return true
  end
  for _, e in ipairs(m.own.on) do
    if e.id == "roadblock" and e.side ~= c.side and e.road == c.road and math.abs(v.x - e.x) < 150 then
      local pushing = false
      A.near(v.x, v.y, N.pushes, function(s) pushing = pushing or not s.wh.uncounted return pushing end, c.side)
      e.pushed = (e.pushed or 0) + (pushing and dt or 0)
      if e.pushed < 20 then return true end
      finish(m, e)
      return false
    elseif e.id == "mouth_in_the_road" and e.side ~= c.side and e.road == c.road and now() >= e.opens and math.abs(v.x - e.x) < 70 then
      finish(m, e)
      c.cards, c.swallowed = {}, true
      M.take_off(m, c)
      m.say(c.side == "allied" and "A mouth in the road has swallowed your carrier" or "The mouth has swallowed their carrier")
      return true
    end
  end
  for _, e in ipairs(m.own.on) do
    if e.id == "shut_the_gates" or e.id == "pull_back_the_wire" and e.shut then
      local b, d = box(m, e.z), M.way(c)
      for _, x in ipairs({ b[1], b[3] }) do if (x - v.x) * d > 0 and (x - v.x) * d < 130 then return true end end
    end
  end
  return false
end
--- A carrier is gone. True when nothing is left of it on the road.
function K.lost(m, c)
  for _, id in ipairs(c.riders or {}) do local s = A.by_id(id) if s and A.fit(s) then A.hurt(s, max(0, s.health - 6), { kind = "wreck", paced = true }) end end
  if c.swallowed then return true end
  local e = not c.empty and active(m, "still_runs", c.side, c.sector)
  if not e then return false end
  finish(m, e)
  m.own.repairs = m.own.repairs or {}
  table.insert(m.own.repairs, { side = c.side, road = c.road, x = c.x, y = c.y, cards = c.cards, at = now() + N.repair })
  say(c.side, "Your carrier is broken, and is being repaired. Keep the enemy away from it")
  say(W.other(c.side), "Their carrier is being repaired. Get to it before it drives on")
  return true
end
--- Where a side's fresh troops come on, or nil for its edge.
function K.lands(m, side)
  local e = active(m, "reserves_land_here", side)
  if e then return { e.x - N.landing, max(24, e.y - N.landing), e.x + N.landing, min(QM.Camera.height() - 24, e.y + N.landing) } end
end
--- Those whom a stretcher party has carried out come back with fresh troops, at half their health.
function K.brings_back(m, side)
  local list = m.own.back and m.own.back[side] or {}
  if not list[1] then return end
  local entries = W.modes.last_redoubt.rules.entries(list)
  for _, e in ipairs(entries) do e.half = true end
  B.reinforce(side, entries, K.lands(m, side))
  m.own.back[side] = {}
end
W.on("group_in", function(g, e) if e.half and run() then for _, s in ipairs(G.men(g)) do s.health = max(11, s.maxHealth / 2) end end end, OWNER)

function K.tick(m, dt)
  for _, e in ipairs({ unpack(m.own.on) }) do
    local def = CARDS[e.id]
    local ok, over = true, false
    if def.tick then ok, over = pcall(def.tick, m, e, dt) end
    if not ok then W.log("error: the card %s failed and is over: %s", e.id, tostring(over)) end
    if not ok or over or e.till and now() >= e.till then finish(m, e) end
  end
  local list = m.own.repairs or {}
  for i = #list, 1, -1 do
    local r = list[i]
    local reached = false
    A.near(r.x, r.y, N.deck, function() reached = true return true end, W.other(r.side))
    if reached then
      table.remove(list, i)
      Panel.cover("breach_wreck", r.x, r.y, { shape = "round", value = 55, radius = 90 })
      table.insert(m.own.wrecks, { x = r.x, y = r.y, cards = r.cards, side = r.side, got = { allied = 0, axis = 0 } })
    elseif now() >= r.at then
      table.remove(list, i)
      local v = W.missions.park(r.side, m.carrier(W.side(r.side).army), r.x, r.y)
      v.wh.uncounted = true
      v.health = v.maxHealth * 0.6
      table.insert(m.own.carriers, { id = v.id, side = r.side, road = r.road, cards = r.cards, x = r.x, y = r.y, sector = M.at(m, r.x), halfway = true })
      say(r.side, "Your carrier runs again")
    end
  end
  for i = #(m.own.leaving or {}), 1, -1 do
    local g = G.get(m.own.leaving[i])
    local men = g and G.men(g) or {}
    for _, s in ipairs(men) do if s.x < 140 or s.x > player.endLine - 60 then B.off(s) end end
    if not men[1] then table.remove(m.own.leaving, i) end
  end
end
function K.draw(m)
  for _, e in ipairs(m.own.on) do
    local def = CARDS[e.id]
    if def.draw then def.draw(m, e) end
    if e.side == "allied" and (ROWS[e.id].lasts == "one_carrier" or e.id == "nobody_home") and e.id ~= "mouth_in_the_road" then
      love.graphics.setColor(1, 1, 1, 0.9)
      love.graphics.draw(icon(ROWS[e.id]), e.x - 24, e.y - 24)
    end
  end
  for _, r in ipairs(m.own.repairs or {}) do
    love.graphics.setColor(0.1, 0.1, 0.1)
    love.graphics.rectangle("fill", r.x - 40, r.y - 26, 80, 52, 6)
    love.graphics.setColor(1, 0.85, 0.4)
    love.graphics.setFont(W.ui.font(20, true))
    love.graphics.printf(tostring(math.ceil(max(0, r.at - now()))), r.x - 40, r.y - 13, 80, "center")
  end
end

-- What a hit does to those who lie down, and to those who are under the ground.
QM.Damage.on(function(s, amount, source)
  if not s.wh then return end
  if s.wh.below or s.wh.spared and source.by and source.by.faction == s.wh.spared then return 0 end
  -- A carrier argues about the price. It doesn't shoot at whoever asks for it.
  if s.wh.toll and source.by and source.by.wh and source.by.wh.uncounted then return 0 end
  if source.kind ~= "blast" then return end
  if (s.wh.expects or 0) > now() then return amount / 3 end
  if (s.wh.lies or 0) > now() then return amount / 4 end
end, OWNER)
-- A shell cuts a telephone wire, a nerve or tendrils, and closes a tunnel.
QM.Events.on("explosion", function(_, x, y)
  local m = type(x) == "number" and run()
  if not m then return end
  for _, e in ipairs({ unpack(m.own.on) }) do
    local over = false
    if e.id == "field_telephone" or e.id == "nerve_cord" then over = M.at(m, x) == e.z and math.abs(y - e.y) < N.cut.r
    elseif e.id == "hungry_ground" then over = M.at(m, x) == e.z and apart(e, x, y) < N.burnt
    elseif e.id == "way_through" then for _, d in ipairs(e.c.doors) do over = over or apart(d, x, y) < N.tunnel end end
    if over then
      finish(m, e)
      say(e.side, ROWS[e.id].name .. " has been destroyed")
    end
  end
end, OWNER)
-- Troops that a support card brings land where the reserves do.
W.on("card_played", function(side, id)
  local m = run()
  if m and W.cards.card(id).brings and active(m, "reserves_land_here", side) then m.own.lands = { side = side, till = now() + 12 } end
end, OWNER)
W.on("soldier_in", function(s)
  local m = run()
  local l = m and m.own.lands
  if not l or l.till < now() or s.faction ~= l.side or s.wh.uncounted then return end
  local to = K.lands(m, l.side)
  if not to or (l.side == "allied") ~= (s.x < 700) or l.side == "axis" and s.x < player.endLine - 400 then return end
  cond.put(s, to[1] + rng(floor(to[3] - to[1])), to[2] + rng(floor(to[4] - to[2])))
end, OWNER)
W.on("ready", function()
  -- An Order that an officer gives is heard by wire in a sector with a telephone.
  local give = W.guard.order
  function W.guard.order(s, id)
    local heard = give(s, id)
    local m = run()
    for _, e in ipairs(m and m.own.on or {}) do
      if e.id == "field_telephone" and e.side == s.faction then
        local had = {}
        for _, one in ipairs(heard) do had[one] = true end
        for _, one in ipairs(people(m, e.z, e.side)) do if not had[one] and one.weapon and W.army.of(one) == W.army.of(s) then W.guard.hears(one, id, s) end end
      end
    end
    return heard
  end
end, OWNER)
W.on("battle_start", function() seen_health = {} end, OWNER)
Panel.button("breach_line", "cellar", { order = 2, label = "Call them out", text = "Your group comes out of the cellar.",
  shown = function() local m = run() return m ~= nil and active(m, "down_the_cellar", "allied") ~= nil end,
  press = function() local m = run() finish(m, active(m, "down_the_cellar", "allied")) end })
return K
end
