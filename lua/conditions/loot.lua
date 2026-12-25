-- Conditions about what lies on the map to be opened, picked up or carried home, and about who has run out of what.
local W = MnB40k
local A, G = W.army, W.groups
local K = W.conditions.kit
local floor, ceil, max, min, sin, cos, sqrt, pi = math.floor, math.ceil, math.max, math.min, math.sin, math.cos, math.sqrt, math.pi
local g = love.graphics
local apart = K.apart

local function army_of(side) return W.side(side).army end
local function names(id) return W.weapons[id].name end

-- What is in a crate. -----------------------------------------------------------------------------------------------------------
-- The better guns an army can use, and one that is worth a fight, from its pack's `finds`. Creatures have no use for guns: they grow.
local function finds(s) return s.wh and not s.creature and W.armies[A.of(s)].finds end
local GRENADES = { "grenade", "stikkbomb", "tankbusta_bomb", "melta_charge" }
local function thrown(skill) for _, name in ipairs(GRENADES) do if skill:find(name, 1, true) then return true end end return false end
local function arm(s, gun)
  weaponCreator(s.weapon, "wh_" .. gun)
  s.wh.rounds, s.wh.own_gun = nil, nil
  floatyText(s, names(gun))
end
local function grow(s)
  s.maxHealth = s.maxHealth * 1.4
  s.health = s.maxHealth
  floatyText(s, "It grows")
end
local SHARES = 190                     -- how near his friends have to be to get their part
local GIVES = {
  supplies = function(s)
    A.near(s.x, s.y, SHARES, function(o) A.heal(o, 35) end, s.faction)
    W.cards.gain(s.faction, 1, s.x, s.y)
    floatyText(s, A.of(s) == "tyranids" and "Food" or "Supplies")
  end,
  medicine = function(s)
    A.near(s.x, s.y, SHARES, function(o) A.heal(o, 90) end, s.faction)
    floatyText(s, A.of(s) == "orks" and "Fungus beer" or A.of(s) == "tyranids" and "Food" or "Medicine")
  end,
  ammunition = function(s)
    A.near(s.x, s.y, SHARES, function(o)
      for skill in pairs(o.wh.cool or {}) do if thrown(skill) then o.wh.cool[skill] = nil end end
      if o.weapon and not o.creature and (o.weapon.maxAmmo or 0) > 0 then
        o.weapon.ammo = o.weapon.maxAmmo
        if o.wh.rounds and not o.wh.own_gun then o.wh.rounds = o.wh.rounds + 3 * o.weapon.maxAmmo end
      end
    end, s.faction)
    floatyText(s, "Ammunition")
  end,
  weapon = function(s) if finds(s) then arm(s, K.any(finds(s).guns)) else grow(s) end end,
  heavy = function(s) if finds(s) then arm(s, finds(s).heavy) else grow(s) end end,
}
--- Gives him, and in most cases his friends near him, what a crate of that kind holds for his army.
function K.supply(s, what)
  -- Ammunition is nothing to a creature.
  if what == "ammunition" and A.of(s) == "tyranids" then what = "supplies" end
  GIVES[what](s)
end

local PICTURE = { supplies = "crate1", medicine = "crate3", ammunition = "ammoCrateMedClosed", weapon = "ammoCrateLargeClosed", heavy = "ammoCrateLargeClosed" }
local OPENS = 50
--- Crates that anybody can open who gets to them: make(c) gives a list of { x, y, what }, kept in c.crates. who(s): only some can.
--- opened(c, s, crate). c.opened counts them.
function K.lay(def)
  local start, more, ground = def.start, def.tick, def.ground
  def.every = def.every or 0.3
  function def.start(c)
    c.crates = def.make and def.make(c) or {}
    for _, p in ipairs(c.crates) do p.r = 60 end
    if start then start(c) end
  end
  function def.tick(c, dt)
    for i = #c.crates, 1, -1 do
      local p, by = c.crates[i], nil
      A.near(p.x, p.y, OPENS, function(s)
        if not def.who or def.who(s) then by = s end
        return by ~= nil
      end)
      if by then
        table.remove(c.crates, i)
        c.opened = (c.opened or 0) + 1
        K.supply(by, p.what)
        W.cards.kit.hear("crateDestroyed", p.x, p.y)
        if def.opened then def.opened(c, by, p) end
      end
    end
    if more then more(c, dt) end
  end
  function def.ground(c, ...)
    if ground then ground(c, ...) end
    K.draws("crates", function(p)
      g.setColor(1, 0.85, 0.35, 0.25 + 0.15 * sin(W.now() * 3 + p.x))
      g.setLineWidth(2)
      g.circle("line", p.x, p.y, 34)
      K.picture(PICTURE[p.what], p.x, p.y, 46)
    end)(c, ...)
  end
  return def
end
local ALL = { "supplies", "ammunition", "medicine", "weapon" }
local function litter(n, from, to, what)
  return function()
    local out = K.areas(n, 60, from, to)
    for i, p in ipairs(out) do p.what = what or ALL[i % #ALL + 1] end
    return out
  end
end
local function in_the_middle()
  local at = K.place("objective_b")
  return K.free(at.x, at.y)
end

W.condition("supply_litter", K.lay({ make = litter(12, 0.12, 0.88) }))

-- The best group of theirs sits round it and doesn't stir until somebody is close.
local NEAR = 330
W.condition("bait", K.lay({
  make = function()
    local x, y = K.spot(0.42, 0.55)
    return { { x = x, y = y, what = "weapon" }, { x = x + 40, y = y + 34, what = "supplies" }, { x = x - 36, y = y + 40, what = "medicine" } }
  end,
  who = function(s) return s.faction == "allied" end,
  start = function(c)
    local best
    for _, group in ipairs(G.all("axis")) do
      if group.kind ~= "vehicle" and (not best or #group.members > #best.members) then best = group end
    end
    if not best then return end
    c.group, c.x, c.y = best.id, c.crates[1].x, c.crates[1].y
    for i, s in ipairs(G.men(best)) do
      -- In a half circle on their own side of it.
      local a = -pi / 2 + pi * (i - 0.5) / #best.members
      local x, y = K.free(c.x + cos(a) * NEAR, K.on_map(c.y + sin(a) * NEAR))
      K.put(s, x, y)
    end
    K.sleep(best)
  end,
  tick = function(c)
    local group = c.group and not c.sprung and G.get(c.group)
    if not group then return end
    A.near(c.x, c.y, 170, function() c.sprung = true return true end, "allied")
    if c.sprung then K.wake(group) end
  end,
  hurt = function(c, s)
    local group = s.faction == "axis" and s.wh and G.of(s)
    if group and group.id == c.group and group.sleeps then
      c.sprung = true
      K.wake(group)
    end
  end,
  hold = function(c, s)
    local group = s.faction == "axis" and not c.sprung and G.of(s)
    return group and group.id == c.group and "in_hiding" or nil
  end,
}))

-- Rounds that somebody has left stand in soldier.wh.rounds, and without any he doesn't fire.
local function counted(def)
  function def.aim(_, s)
    if s.wh and s.wh.rounds and s.wh.rounds <= 0 and not s.creature then return false end
  end
  function def.on_soldier_fired(_, s)
    if not s.wh or not s.wh.rounds then return end
    s.wh.rounds = s.wh.rounds - 1
    if s.wh.rounds == 0 then floatyText(s, "Out of ammunition") end
  end
  return def
end
K.counted = counted
local function half(s)
  if s.creature or (s.weapon.maxAmmo or 0) <= 0 or s.wh.rounds then return end
  s.wh.rounds = ceil(s.weapon.maxAmmo / 2)
  s.weapon.ammo = min(s.weapon.ammo, s.wh.rounds)
end
W.condition("empty_racks", counted(K.lay({
  make = litter(16, 0.05, 0.95, "ammunition"),
  start = function() K.everybody(half) end,
  on_soldier_in = function(_, s) half(s) end,
  tick = function(c, dt)
    c.look = (c.look or 0) - dt
    if c.look > 0 then return end
    c.look = 3
    -- The machine's groups fetch some when most of them have none.
    for _, group in ipairs(G.all("axis")) do
      local men, dry = group.kind ~= "vehicle" and G.men(group) or {}, 0
      for _, s in ipairs(men) do if s.wh.rounds and s.wh.rounds <= 0 then dry = dry + 1 end end
      local x, y = G.centre(group)
      if dry * 2 > #men and x and (group.still or 0) <= W.now() then
        local best, near
        for _, p in ipairs(c.crates) do
          local d = apart(p, x, y)
          if not near or d < near then best, near = p, d end
        end
        if best and K.order(group, { x = best.x, y = best.y, run = true }) ~= false then K.keep(group, 12) end
      end
    end
  end,
})))

W.condition("contested_drop", K.strikes(K.lay({
  every = 120, warn = 5,
  spot = function()
    local x, y = in_the_middle()
    return { x = x + K.either(90), y = K.on_map(y + K.either(90)), r = 60 }
  end,
  warns = function() K.tell("A supply crate is coming down in the middle of the map") end,
  hit = function(c, h) c.crates[#c.crates + 1] = { x = h.x, y = h.y, r = 60, what = K.any({ "weapon", "supplies", "weapon" }) } end,
  goals = function(c, side, goal)
    local p = c.crates and c.crates[1]
    if p then goal({ id = "drop" .. floor(p.x), x = p.x, y = p.y, r = 60, act = "stand", exact = true, weight = 0.5, side = side }) end
  end,
  shows = function(h, k)
    g.setColor(0, 0, 0, 0.15 + 0.3 * k)
    g.ellipse("fill", h.x, h.y, 60 - 25 * k, 44 - 18 * k)
    g.setColor(1, 0.85, 0.35, 0.8)
    g.setLineWidth(2)
    g.circle("line", h.x, h.y, 60)
  end,
  sky = K.draws("due", function(h)
    local left = h.at - W.now()
    local x, y = h.x + 9 * sin(W.now() * 2), h.y - left * 95
    g.setColor(0.8, 0.78, 0.7)
    g.setLineWidth(1.5)
    for i = -1, 1 do g.line(x + i * 34, y - 62, x, y - 16) end
    g.arc("fill", x, y - 60, 46, pi, 2 * pi)
    K.picture("ammoCrateLargeClosed", x, y, 46)
  end),
})))

W.condition("last_crate", K.lay({
  make = function()
    local x, y = in_the_middle()
    return { { x = x, y = y, what = "heavy" } }
  end,
  goals = function(c, _, goal)
    local p = c.crates and c.crates[1]
    if p then goal({ id = "last_crate", x = p.x, y = p.y, r = 60, act = "stand", exact = true, weight = 0.5 }) end
  end,
}))

-- The trader. He remembers a customer: each thing somebody has bought makes the next one dearer.
local PRICE, DEARER, MOST, REACH = 6, 1, 10, 110
local function price() return min(MOST, PRICE + DEARER * (W.store("conditions").bought or 0)) end
local function buyer(c, side)
  local by
  A.near(c.x, c.y, REACH, function(s)
    if finds(s) then by = s end
    return by ~= nil
  end, side)
  return by
end
local function sell(c, side)
  local s = buyer(c, side)
  if not s or not W.cards.spend(side, price()) then return false end
  arm(s, c.item[side])
  c.sold = side
  if side == "allied" then W.store("conditions").bought = (W.store("conditions").bought or 0) + 1 end
  K.tell(side == "allied" and s.name .. " has bought a " .. names(c.item[side]):lower() or "The enemy has been to the trader")
  return true
end
W.condition("somebody_selling", {
  start = function(c)
    local houses = {}
    for _, o in ipairs(QM.Map.occupied()) do
      local x = (o[1][1] + o[1][3]) / 2
      if o[2] == "building" and x > player.endLine * 0.2 and x < player.endLine * 0.65 then houses[#houses + 1] = { x, (o[1][2] + o[1][4]) / 2 } end
    end
    local at = K.any(houses)
    if not at then
      at = { K.spot(0.25, 0.5) }
      QM.Map.place("farmHouse", at[1], at[2], { id = W.id("trader") })
    end
    c.x, c.y, c.item = at[1], at[2], {}
    for _, side in ipairs(K.SIDES) do
      local finds = W.armies[army_of(side)].finds
      c.item[side] = finds and K.any({ finds.guns[1], finds.guns[2] })
    end
  end,
  tick = function(c)
    if c.sold then return end
    c.near = buyer(c, "allied") ~= nil
    c.met = c.met or c.near
    if c.near and not c.said then
      c.said = true
      K.tell(("A trader: one %s for %d %s"):format(names(c.item.allied):lower(), price(), W.armies[army_of("allied")].purse.name))
    end
    sell(c, "axis")
  end,
  sky = function(c)
    if not c.x or c.sold or not c.met then return end
    K.figure("ratling", nil, 4, "idle", c.x, c.y, pi / 2)
    K.label(("%s: %d %s"):format(names(c.item.allied), price(), W.armies[army_of("allied")].purse.name), c.x, c.y - 56)
  end,
})
K.button("somebody_selling", {
  label = "BUY FROM THE TRADER", text = "Buys the trader's weapon for the soldier who stands next to him. He is in one of the buildings, and somebody has to be with him.",
  run = function(c)
    if sell(c, "allied") then return end
    -- It didn't come to anything, so it can be pressed again.
    c.used, c.pressed = false, 0
    K.tell(buyer(c, "allied") and "You can't pay that" or "None of your people are with the trader")
  end,
})

-- Things to carry. ---------------------------------------------------------------------------------------------------------------
local GRAB = 45
-- The machine's man leaves his group as long as he has something to carry, and goes back to it afterwards.
local function walks(it, s, x, y)
  if s.creature then return Creatures.post(s, x, y, 40) end
  local group = G.of(s)
  if not it.from and group and #group.members > 1 then
    it.from = group.id
    G.leave(s)
    group = G.make(s.faction, "solo", s)
  end
  if not group then return end
  K.order(group, { x = x, y = y, run = true })
  K.keep(group, 12)
end
local function relieved(it, s)
  if s.creature then return Creatures.post(s) end
  local group, own = G.of(s), it.from and G.get(it.from)
  if group then group.still = nil end
  if own then G.join(own, s) end
  it.from = nil
end
--- Things that somebody picks up as he comes by and carries until brought(c, item, s) says that he is there. who(s, item): who can.
--- c.items = { { x, y, by } }. to(c, s) gives where the machine's people take one. draw(item) shows one, over its carrier's head too.
function K.carry(def)
  local more, ground, sky = def.tick, def.ground, def.sky
  def.every = 0.25
  function def.tick(c, dt)
    c.items = c.items or {}
    local busy = {}
    for _, it in ipairs(c.items) do if it.by then busy[it.by] = true end end
    for i = #c.items, 1, -1 do
      local it = c.items[i]
      local s = it.by and A.by_id(it.by)
      if s and A.fit(s) then
        it.x, it.y = s.x, s.y
        if def.brought(c, it, s) then
          table.remove(c.items, i)
          if W.missions.machine(s.faction) and def.to then relieved(it, s) end
        elseif W.missions.machine(s.faction) and def.to and (it.sent or 0) < W.now() then
          it.sent = W.now() + 8
          local x, y = def.to(c, s)
          if x then walks(it, s, x, y) end
        end
      else
        it.by, it.from, it.sent = nil, nil, nil
        local best, near
        A.near(it.x, it.y, GRAB, function(o, d)
          if not busy[o.id] and not (o.wh.ride) and (not def.who or def.who(o, it)) and (not near or d < near) then best, near = o, d end
        end)
        if best then
          it.by, busy[best.id] = best.id, true
          if def.taken then def.taken(c, best, it) end
        end
      end
    end
    if more then more(c, dt) end
  end
  function def.ground(c, ...)
    if ground then ground(c, ...) end
    K.draws("items", function(it) if not it.by then def.draw(it, it.x, it.y) end end)(c, ...)
  end
  function def.sky(c, ...)
    if sky then sky(c, ...) end
    K.draws("items", function(it)
      local s = it.by and A.by_id(it.by)
      if s and (s.faction == "allied" or s.flagged > 0) then def.draw(it, s.x, s.y - 26) end
    end)(c, ...)
  end
  return def
end
-- The outer half of where a side starts.
local function home_line(side)
  local b = K.start_of(side).box
  return (b[1] + b[3]) / 2
end
local function at_home(s)
  if s.faction == "allied" then return s.x <= home_line("allied") end
  return s.x >= home_line("axis")
end
local function to_home(_, s) return home_line(s.faction) + (s.faction == "allied" and -90 or 90), s.y end
local function home_mark(text)
  return function(_, x0, y0, x1, y1)
    local x = home_line("allied")
    if x < x0 - 200 or x > x1 + 200 then return end
    g.setColor(1, 0.85, 0.35, 0.5)
    g.setLineWidth(3)
    for y = y0 - y0 % 60, y1, 60 do g.line(x, y, x, y + 32) end
    for y = 140, QM.Camera.height(), 420 do K.label(text, x - 90, y) end
  end
end

K.at_home, K.to_home, K.home_mark = at_home, to_home, home_mark
local LOADS, WORTH = 2, 1
W.condition("tithe_day", K.carry({
  start = function(c)
    c.items, c.got = {}, { allied = 0, axis = 0 }
    for _, p in ipairs(K.laid("tithe_day", 40)) do
      for k = 1, LOADS do c.items[#c.items + 1] = { x = p.x + (k * 2 - 3) * 46, y = K.on_map(p.y + 44), r = 30 } end
    end
  end,
  brought = function(c, _, s)
    if not at_home(s) then return false end
    c.got[s.faction] = c.got[s.faction] + 1
    W.cards.gain(s.faction, WORTH, s.x, s.y)
    W.missions.count("tithe", c.got.allied)
    return true
  end,
  to = to_home,
  draw = function(_, x, y) K.picture("crate3", x, y, 32) end,
  goals = function(c, side, goal)
    local best, near
    for _, it in ipairs(c.items or {}) do
      local d = math.abs(it.x - home_line(side))
      if not it.by and (not near or d < near) then best, near = it, d end
    end
    if best then goal({ id = "goods" .. floor(best.x), x = best.x, y = best.y, r = 60, act = "stand", exact = true, weight = 0.5 }) end
  end,
  ground = home_mark("Goods go here"),
  screen = function(c, w)
    if not c.got then return end
    g.setFont(QM.UI.font(18))
    g.setColor(0, 0, 0)
    g.printf(("Goods carried off: you %d, the enemy %d"):format(c.got.allied, c.got.axis), 1, 57, w, "center")
    g.setColor(1, 0.85, 0.35)
    g.printf(("Goods carried off: you %d, the enemy %d"):format(c.got.allied, c.got.axis), 0, 56, w, "center")
  end,
}))

local QUOTA = 4
W.condition("the_quota", K.carry({
  start = function(c) c.items, c.got = K.areas(7, 30, 0.2, 0.7), 0 end,
  who = function(s) return s.faction == "allied" end,
  brought = function(c, _, s)
    if not at_home(s) then return false end
    c.got = c.got + 1
    if c.got == QUOTA then
      W.missions.count("paid_double", true)
      K.tell("The Munitorum has what it wants: you get paid double")
    end
    return true
  end,
  draw = function(_, x, y) K.picture("ammoCrateMedClosed", x, y, 38) end,
  ground = home_mark("Crates go here"),
  screen = function(c, w)
    if not c.got then return end
    local text = c.got >= QUOTA and "The quota is met" or ("Crates brought back: %d of %d"):format(c.got, QUOTA)
    g.setFont(QM.UI.font(18))
    g.setColor(0, 0, 0)
    g.printf(text, 1, 57, w, "center")
    g.setColor(1, 0.85, 0.35)
    g.printf(text, 0, 56, w, "center")
  end,
}))

local HAT = 3
local OFFICERS = { platoon_commander = true, commissar = true, master_of_ordnance = true, officer_of_the_fleet = true }
local function officer(s) return OFFICERS[s.wh.unit] or (A.unit(s) or {}).commands ~= nil end
W.condition("officers_hat", K.carry({
  plan = function(forces)
    for _, e in ipairs(forces.axis) do
      if OFFICERS[e.unit] then return end
      for _, id in ipairs(e.with or {}) do if OFFICERS[id] then return end end
    end
    table.insert(forces.axis, { unit = "platoon_commander", n = 1, tag = "officers_hat" })
  end,
  on_soldier_dead = function(c, s)
    if s.faction ~= "axis" or not officer(s) or s.x >= player.endLine + 900 then return end
    c.items = c.items or {}
    c.items[#c.items + 1] = { x = s.x, y = K.on_map(s.y), r = 30 }
  end,
  who = function(s) return s.faction == "allied" end,
  brought = function(c, _, s)
    if not at_home(s) then return false end
    W.cards.gain("allied", HAT, s.x, s.y)
    c.got = (c.got or 0) + 1
    K.tell("An officer's hat: three teef")
    return true
  end,
  draw = function(_, x, y)
    g.setColor(0.1, 0.12, 0.1)
    g.ellipse("fill", x, y + 5, 15, 6)
    g.setColor(0.22, 0.27, 0.2)
    g.polygon("fill", x - 15, y - 8, x + 15, y - 8, x + 10, y + 4, x - 10, y + 4)
    g.setColor(0.9, 0.75, 0.25)
    g.circle("fill", x, y - 1, 3.5)
  end,
  ground = function(c, ...) if c.items and c.items[1] then home_mark("Hats go here")(c, ...) end end,
}))

local function big_hat(x, y)
  g.setColor(0, 0, 0, 0.35)
  g.ellipse("fill", x + 4, y + 13, 31, 11)
  g.setColor(0.42, 0.1, 0.07)
  g.polygon("fill", x - 17, y + 8, x - 20, y - 34, x + 20, y - 34, x + 17, y + 8)
  g.ellipse("fill", x, y + 9, 31, 10)
  g.setColor(0.92, 0.86, 0.66)
  for i = -2, 2 do g.polygon("fill", x + i * 7 - 3, y - 2, x + i * 7 + 3, y - 2, x + i * 7, y + 6) end
  g.setColor(0.9, 0.7, 0.2)
  g.circle("fill", x, y - 18, 8)
end
W.condition("biggest_hat", K.carry({
  start = function(c)
    local x, y = in_the_middle()
    c.items = { { x = x, y = y, r = 40 } }
  end,
  who = function(s) return A.of(s) == "orks" and G.of(s) ~= nil end,
  taken = function(c, s)
    local group = G.of(s)
    if #group.members > 1 and group.leader ~= s.id then G.lead(group, s) end
    if not s.wh.hatted then
      s.wh.hatted, s.maxHealth = true, s.maxHealth * 1.6
      s.health = s.maxHealth
    end
    c.boss = s.id
    K.tell(s.faction == "allied" and s.name .. " has the biggest hat and is boss now" or "An enemy has the biggest hat")
  end,
  brought = function() return false end,
  draw = function(_, x, y) big_hat(x, y) end,
  goals = function(c, side, goal)
    local it = c.items and c.items[1]
    if it and not it.by and army_of(side) == "orks" then goal({ id = "hat", x = it.x, y = it.y, r = 60, act = "stand", exact = true, weight = 0.5 }) end
  end,
}))

-- Nothing drives after five minutes. A can lasts as long again.
local RUNS = 300
W.condition("dry_tanks", K.carry({
  start = function(c)
    c.items, c.fuel = {}, {}
    for i, p in ipairs(K.areas(10, 30, 0.06, 0.94)) do c.items[i] = p end
  end,
  who = function(s) return not s.creature end,
  tick = function(c)
    K.cars(function(v, def)
      if def.mount then return end
      if W.now() < (c.fuel[v.id] or RUNS) then return end
      if not v.wh.dry then
        v.wh.dry = true
        floatyText(v, "Out of fuel")
      end
      v.wh.stalled = W.now() + 0.6
    end)
  end,
  brought = function(c, _, s)
    local dry
    K.cars(function(v) if v.wh.dry and v.faction == s.faction and apart(v, s.x, s.y) < 130 then dry = v end end)
    if not dry then return false end
    c.fuel[dry.id], dry.wh.dry, dry.wh.stalled = W.now() + RUNS, nil, W.now()
    c.filled = (c.filled or 0) + 1
    floatyText(dry, "Refuelled")
    return true
  end,
  to = function(_, s)
    local best, near
    K.cars(function(v)
      local d = apart(v, s.x, s.y)
      if v.wh.dry and v.faction == s.faction and (not near or d < near) then best, near = v, d end
    end)
    if best then return best.x, best.y + 60 end
  end,
  draw = function(_, x, y)
    g.setColor(0.55, 0.14, 0.09)
    g.rectangle("fill", x - 11, y - 14, 22, 28, 3)
    g.setColor(0.75, 0.25, 0.16)
    g.setLineWidth(2)
    g.line(x - 7, y - 9, x + 7, y + 9)
    g.line(x + 7, y - 9, x - 7, y + 9)
    g.setColor(0.12, 0.12, 0.12)
    g.rectangle("fill", x - 6, y - 19, 8, 6)
  end,
  screen = function(_, w) if W.now() < RUNS then K.clock("The vehicles run dry in", RUNS - W.now(), w) end end,
}))

-- One of theirs that you took, and one crate of rounds for it.
local BELTS = 4
W.condition("yours_now", counted({
  every = 0.3,
  start = function(c)
    local foe = army_of("axis")
    c.gun = W.armies[foe].creatures and "heavy_bolter" or W.units[W.armies[foe].roles.heavy].weapon
    local x, y, _, front = K.middle("allied")
    c.x, c.y = K.free((front or x or 800) + 130, y or QM.Camera.height() / 2)
  end,
  tick = function(c)
    if not c.by then
      A.near(c.x, c.y, OPENS, function(s)
        if s.creature or s.wh.ride then return end
        c.by, s.wh.own_gun = s.id, s.weapon.tag
        weaponCreator(s.weapon, "wh_" .. c.gun)
        s.wh.rounds = BELTS * s.weapon.maxAmmo
        floatyText(s, names(c.gun))
        return true
      end, "allied")
      return
    end
    local s = A.by_id(c.by)
    if s and s.wh.own_gun and s.wh.rounds <= 0 then
      weaponCreator(s.weapon, s.wh.own_gun)
      s.wh.own_gun, s.wh.rounds, c.empty = nil, nil, true
    elseif s and s.dead == 1 and not c.empty and s.wh.own_gun and s.x < player.endLine + 900 then
      -- Somebody else can take it up where he fell. It has the rounds that are left.
      c.x, c.y, c.by = s.x, s.y, nil
    end
  end,
  ground = function(c)
    if c.by or not c.x then return end
    K.picture("ammoCrateLargeClosed", c.x + 34, c.y + 20, 44)
    K.picture("side_wh_" .. c.gun, c.x, c.y, 84)
    g.setColor(1, 0.85, 0.35, 0.5 + 0.3 * sin(W.now() * 3))
    g.setLineWidth(2)
    g.circle("line", c.x, c.y, 48)
    K.label(names(c.gun), c.x, c.y - 74)
  end,
  sky = function(c)
    local s = c.by and A.by_id(c.by)
    if s and A.fit(s) and s.wh.own_gun then K.label(("%d rounds"):format(max(0, s.wh.rounds)), s.x, s.y - 48) end
  end,
}))

-- Without a crate anywhere, and with a grenade half as often as usual.
W.condition("hungry_column", {
  every = 0.5,
  start = function() K.no_crates() end,
  tick = function()
    K.everybody(function(s)
      for skill, till in pairs(s.wh.cool or {}) do
        s.wh.halved = s.wh.halved or {}
        if thrown(skill) and till > W.now() and s.wh.halved[skill] ~= till then
          s.wh.cool[skill] = till + (A.skill(skill).cooldown or 0)
          s.wh.halved[skill] = s.wh.cool[skill]
        end
      end
    end)
  end,
})

-- They can't leave a crate alone.
local SMELLS = 700
W.condition("loot_first", K.lay({
  make = litter(9, 0.12, 0.88),
  tick = function(c, dt)
    c.look = (c.look or 0) - dt
    if c.look > 0 then return end
    c.look = 1
    for _, group in ipairs(G.all("allied")) do
      local x, y = G.centre(group)
      local best, near
      for _, p in ipairs(group.kind == "mob" and x and c.crates or {}) do
        local d = apart(p, x, y)
        if d < SMELLS and (not near or d < near) then best, near = p, d end
      end
      if best then
        group.still = nil
        if group.fetches ~= floor(best.x) or not group.order then
          group.fetches = floor(best.x)
          G.order(group, { x = best.x, y = best.y, run = true })
        end
        K.keep(group, 1.5)
      elseif group.fetches then group.fetches, group.still = nil, nil end
    end
  end,
}))

W.condition("frozen_hold", {
  start = function(c)
    c.frozen = {}
    local looks = {}
    for i, unit in ipairs({ "cadian", "slugga_boy", "krieg" }) do looks[i] = W.looks.of(W.units[unit], nil, i) end
    local function lie(x, y)
      local d = { name = "grunt_dead", x = x, y = y, size = 5.1, rotation = K.rng() * 6.28, modularVariant = K.any(looks) }
      table.insert(player.deco, d)
      c.frozen[#c.frozen + 1] = { x = x, y = y, r = 40 }
    end
    -- One beside each weapon that lies here.
    for _, l in ipairs(player.lootables) do if tostring(l.name):find("^side_wh_") then lie(l.x + 18, l.y + 8) end end
    c.armed = #c.frozen
    for _ = 1, 45 do lie(K.spot(0.05, 0.95)) end
  end,
  sky = K.draws("frozen", function(p)
    K.glow(p.x, p.y, 44, 0.7, 0.88, 1, 0.45)
    g.setColor(0.85, 0.95, 1, 0.8)
    for i = 1, 4 do g.circle("fill", p.x + 20 * cos(i * 1.7 + p.x), p.y + 15 * sin(i * 1.7 + p.x), 2) end
  end),
})

-- Who is hurt eats what he comes by. With a medic near, nobody on that side touches the poisonous ones.
local EATS, KNOWS = 42, 340
local MEDICS = { field_medic = true, painboy = true }
W.condition("poison_fruit", {
  every = 0.5,
  start = function(c)
    c.fruit = K.areas(22, 30, 0.08, 0.92)
    for i, p in ipairs(c.fruit) do p.good, p.known = i % 2 == 0, {} end
  end,
  tick = function(c)
    K.everybody(function(s)
      if MEDICS[s.wh.unit] then for _, p in ipairs(c.fruit) do if apart(s, p.x, p.y) < KNOWS then p.known[s.faction] = true end end end
    end)
    for i = #c.fruit, 1, -1 do
      local p, by = c.fruit[i], nil
      A.near(p.x, p.y, EATS, function(s)
        if not s.creature and s.health < s.maxHealth - 15 and (p.good or not p.known[s.faction]) then by = s end
        return by ~= nil
      end)
      if by then
        table.remove(c.fruit, i)
        if p.good then A.heal(by, 50) else K.harm(by, 35, "poison") end
        c.eaten = (c.eaten or 0) + 1
        floatyText(by, p.good and "That helps" or "Poison!")
      end
    end
  end,
  ground = K.draws("fruit", function(p)
    K.picture("plant", p.x, p.y, 62, p.x)
    for i = 1, 5 do
      g.setColor(0.6, 0.12, 0.45)
      g.circle("fill", p.x + cos(i * 2.4) * 8 * sqrt(i), p.y + sin(i * 2.4) * 8 * sqrt(i), 6)
      g.setColor(0.9, 0.5, 0.75)
      g.circle("fill", p.x + cos(i * 2.4) * 8 * sqrt(i) - 2, p.y + sin(i * 2.4) * 8 * sqrt(i) - 2, 2)
    end
    if p.known.allied then
      g.setColor(p.good and 0.3 or 1, p.good and 1 or 0.25, 0.25)
      g.setLineWidth(3)
      g.circle("line", p.x, p.y, 31)
      K.label(p.good and "Good" or "Poison", p.x, p.y - 54, { p.good and 0.45 or 1, p.good and 1 or 0.4, 0.35 })
    end
  end),
})
