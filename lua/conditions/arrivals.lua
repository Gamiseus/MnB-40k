-- Conditions that bring more people into a battle: friends, enemies, creatures of nobody's, and guns that shoot at everybody.
local W = MnB40k
local A, G = W.army, W.groups
local K = W.conditions.kit
local floor, max, min, sqrt, sin, cos, atan2, pi = math.floor, math.max, math.min, math.sqrt, math.sin, math.cos, math.atan2, math.pi
local g = love.graphics
local apart, arrive, box = K.apart, K.arrive, K.box

local function creatures(army) return W.armies[army].creatures == true end
local function army_of(side) return W.side(side).army end
-- Entries that are there from the start, or come at a second of the battle.
local function brings(side, entries, tag)
  return function(forces)
    for _, e in ipairs(entries) do
      local own = {}
      for k, v in pairs(e) do own[k] = v end
      own.tag = tag
      table.insert(forces[side], own)
    end
  end
end
-- The groups of a force in two lots: as close as whole groups come to so much of its points, and the rest. Those who wait for
-- a word of their type of battle are in neither.
local function halves(entries, share)
  local all, first, rest = 0, {}, {}
  for _, e in ipairs(entries) do if not e.call then all = all + W.muster.points({ e }) end end
  local n = 0
  for _, e in ipairs(entries) do
    if not e.call then
      local points = W.muster.points({ e })
      if n + points / 2 <= all * share then first[#first + 1], n = e, n + points else rest[#rest + 1] = e end
    end
  end
  if not first[1] and rest[2] then first[1] = table.remove(rest) end
  if not rest[1] and first[2] then rest[1] = table.remove(first) end
  return first, rest
end
K.halves, K.brings = halves, brings
-- A strip above or below the middle, where the enemy is not expected. The player starts at its left end.
local function flank(which, from, to) return { "flank_" .. which, from, to } end
local function some_flank(from, to) return flank(K.rng(2) == 1 and "north" or "south", from, to) end
-- Whether the machine is the one who comes: its places in a type of battle where it waits are its own.
local function attacked(spec)
  local row = W.data("battles")[spec.type or ""]
  return not row or row.side ~= "attack"
end
K.attacked = attacked
local function wounded_by(kind, by) return { kind = kind, by = by, pen = 1 } end

-- On your side. ---------------------------------------------------------------------------------------------------------
-- Locals with whatever they have found: scared ones, and keen ones.
local function locals(id, n, morale, weapon, name)
  W.condition(id, {
    plan = brings("allied", { { unit = "conscript", n = n } }, id),
    on_group_in = function(_, group, e)
      if e.tag ~= id then return end
      group.name = name
      for _, s in ipairs(G.men(group)) do
        s.morale, s.maxMorale = morale, morale
        if weapon then weaponCreator(s.weapon, "wh_" .. weapon) end
      end
    end,
  })
end
locals("local_militia", 12, 15, nil, "Local Militia")
locals("volunteers", 12, 75, "laspistol", "Volunteers")

W.condition("penal_detail", {
  plan = brings("allied", { { unit = "conscript", n = 20 } }, "penal_detail"),
  on_group_in = function(_, group, e) if e.tag == "penal_detail" then group.name = "Penal Detail" end end,
  tick = function() for _, s in ipairs(K.men("penal_detail")) do s.morale = s.maxMorale end end,
})

K.buff("unshaken", { name = "He can see the banner", pin_resist = 100 })
W.condition("priest_on_the_line", {
  plan = brings("allied", { { unit = "ministorum_priest", n = 1 } }, "priest_on_the_line"),
  hold = function(_, s)
    if s.faction ~= "allied" then return end
    for _, priest in ipairs(K.men("priest_on_the_line")) do
      if s == priest or apart(s, priest.x, priest.y) < 900 and los2(s, priest) then return "unshaken" end
    end
  end,
  sky = function()
    for _, s in ipairs(K.men("priest_on_the_line")) do
      g.setColor(0.35, 0.25, 0.12)
      g.setLineWidth(3)
      g.line(s.x - 12, s.y + 6, s.x - 12, s.y - 44)
      local wave = 3 * sin(W.now() * 3)
      g.setColor(0.75, 0.68, 0.5)
      g.polygon("fill", s.x - 11, s.y - 44, s.x + 15, s.y - 42 + wave, s.x + 15, s.y - 20 + wave, s.x - 11, s.y - 22)
      g.setColor(0.55, 0.12, 0.1)
      g.polygon("fill", s.x - 1, s.y - 42, s.x + 5, s.y - 41 + wave, s.x + 5, s.y - 21 + wave, s.x - 1, s.y - 22)
    end
  end,
})

-- Hidden until somebody who can win them comes close. c.hiding = { { x, y, entries, side } }, without a side for anybody.
local REACHED = 150
local function hidden(def)
  def.every = 0.5
  def.tick = function(c)
    for i = #(c.hiding or {}), 1, -1 do
      local h, won = c.hiding[i], nil
      A.near(h.x, h.y, REACHED, function(s)
        if (not h.side or h.side == s.faction) and not creatures(A.of(s)) then won = s.faction end
        return won ~= nil
      end)
      if won then
        table.remove(c.hiding, i)
        arrive(won, h.entries, box(h.x, h.y, W.muster.bodies(h.entries)), def.id)
        c.joined = won
        K.tell(won == "allied" and def.yours or def.theirs)
      end
    end
  end
  return def
end
W.condition("deserters", hidden({
  yours = "The deserters have joined you", theirs = "The deserters have joined the enemy",
  start = function(c)
    local armies = {}
    for _, side in ipairs(K.SIDES) do if not creatures(army_of(side)) then armies[#armies + 1] = army_of(side) end end
    local x, y = K.spot(0.4, 0.6)
    c.hiding = { { x = x, y = y, entries = { { unit = W.armies[K.any(armies) or "guard"].roles.line, n = 12 } } } }
  end,
}))
W.condition("lost_company", hidden({
  yours = "The lost company has joined you",
  start = function(c)
    local x, y = K.spot(0.3, 0.6)
    c.hiding = { { x = x, y = y, side = "allied", entries = { { unit = "cadian", n = 7, leader = "sergeant" }, { unit = "heavy_bolter", n = 1 } } } }
  end,
}))

-- Prisoners come out in groups and go to whoever is closest.
W.condition("cell_doors_open", {
  every = 40,
  tick = function(c)
    c.out = (c.out or 0) + 1
    if c.out > 6 then return end
    local x, y = K.spot(0.25, 0.75)
    local best, side
    for _, one in ipairs(K.SIDES) do
      for _, s in ipairs(creatures(army_of(one)) and {} or A.all(one)) do
        local d = apart(s, x, y)
        if not best or d < best then best, side = d, one end
      end
    end
    if side then arrive(side, { { unit = "conscript", n = 6 } }, box(x, y, 6), "cell_doors_open") end
  end,
})

-- Orks who watch from the edge, eight at a time, until they can't stand it any longer.
local CROWD = 8
local function onlooker(c, i, k) return c.watch[i].x + (k - (CROWD + 1) / 2) * 42, 34 + (k % 2) * 26 end
W.condition("fight_night", {
  every = 70,
  start = function(c)
    c.watch = {}
    for i = 1, 6 do c.watch[i] = { x = player.endLine * (0.15 + 0.13 * (i - 1)) + K.either(150), seed = K.rng(1000) } end
  end,
  tick = function(c)
    local i = c.watch[1] and K.rng(#c.watch)
    if not i then return end
    local crowd = table.remove(c.watch, i)
    local side = K.any(K.SIDES)
    c.joined = c.joined or { allied = 0, axis = 0 }
    c.joined[side] = c.joined[side] + 1
    arrive(side, { { unit = "slugga_boy", n = CROWD - 1, leader = "nob" } }, { crowd.x - 380, 10, crowd.x + 380, 330 }, "fight_night")
    K.tell(side == "allied" and "Some of the crowd have joined you" or "Some of the crowd have joined the enemy")
  end,
  ground = function(c, x0, _, x1)
    for i, crowd in ipairs(c.watch or {}) do
      if crowd.x > x0 - 250 and crowd.x < x1 + 250 then
        for k = 1, CROWD do
          local x, y = onlooker(c, i, k)
          K.figure(k == 1 and "nob" or k % 3 == 0 and "shoota_boy" or "slugga_boy", nil, crowd.seed + k, "idle", x, y + 3 * sin(W.now() * 5 + k * 2), pi / 2)
        end
      end
    end
  end,
})

-- Holes in the ground that lead to each other. --------------------------------------------------------------------------
-- c.doors = { { x, y, to = the only one it leads to, shut, hidden } }. A group that is sent to one while it stands at another
-- goes through. The machine's groups do it by themselves now and then, unless it is `yours`.
local AT, AIMED, BY_ITSELF = 130, 90, 35
local function door_at(c, x, y, reach, not_this)
  local best, near
  for i, d in ipairs(c.doors) do
    local far = apart(d, x, y)
    if not d.shut and i ~= not_this and far <= reach and (not near or far < near) then best, near = i, far end
  end
  return best
end
local function through(c, group, from, to)
  local d = c.doors[to]
  for i, s in ipairs(G.men(group)) do
    if apart(s, c.doors[from].x, c.doors[from].y) < 380 then
      QM.Particles.spawn("wh_dust", s.x, s.y)
      K.put(s, d.x + (i % 5 - 2) * 30, K.on_map(d.y + (floor(i / 5) - 1) * 30))
    end
  end
  d.hidden, c.used = nil, (c.used or 0) + 1
  K.order(group, { x = d.x, y = d.y, run = true })
end
local function passages(def)
  def.every = 0.4
  local make = def.start
  def.start = function(c)
    c.doors, c.waits, c.machine = {}, {}, BY_ITSELF
    make(c)
  end
  def.tick = function(c, dt)
    c.machine = c.machine - dt
    for _, group in ipairs(G.all()) do
      local x, y = G.centre(group)
      local from = x and group.kind ~= "vehicle" and door_at(c, x, y, AT)
      local to = from and group.order and door_at(c, group.order.x, group.order.y, AIMED, from)
      -- He can't be sent to an end that nobody has seen, so whoever is sent to this one and stays goes in.
      local unseen = from and c.doors[from].to and c.doors[c.doors[from].to].hidden and group.side == "allied" and group.order
        and apart(c.doors[from], group.order.x, group.order.y) < AIMED
      c.waits[group.id] = unseen and (c.waits[group.id] or 0) + dt or nil
      if from and to and (not c.doors[from].to or c.doors[from].to == to) then through(c, group, from, to)
      elseif unseen and c.waits[group.id] > 2 then through(c, group, from, c.doors[from].to)
      elseif x and group.side == "axis" and group.kind ~= "vehicle" and c.machine <= 0 and not def.yours then
        from = door_at(c, x, y, 700)
        local mx = K.middle("allied")
        local best = from and mx and c.doors[from].to
        for i, d in ipairs(from and mx and not best and c.doors or {}) do
          if not d.shut and i ~= from and (not best or math.abs(d.x - mx) < math.abs(c.doors[best].x - mx)) then best = i end
        end
        if best and not c.doors[best].shut and math.abs(c.doors[best].x - mx) < math.abs(x - mx) then
          c.machine = BY_ITSELF
          through(c, group, from, best)
        end
      end
    end
  end
  def.ground = def.ground or function(c, x0, y0, x1, y1)
    for i, d in ipairs(c.doors or {}) do
      if not d.hidden and d.x > x0 - 60 and d.x < x1 + 60 and d.y > y0 - 60 and d.y < y1 + 60 then
        local image = d.shut and trapDoorDestroyed or trapDoor_open
        g.setColor(1, 1, 1)
        g.draw(image, d.x, d.y, 0, 0.5, 0.5, image:getWidth() / 2, image:getHeight() / 2)
        g.setFont(QM.UI.font(17))
        g.setColor(1, 0.85, 0.35)
        g.printf(d.to and tostring(floor((i + 1) / 2)) or tostring(i), d.x - 30, d.y + 24, 60, "center")
      end
    end
  end
  return def
end
K.passages = passages
W.condition("tunnels_below", passages({
  start = function(c)
    for _, o in ipairs(QM.Map.objects({ placed = "condition:" .. W.id("tunnels_below") })) do
      c.doors[#c.doors + 1] = { x = o.entry.x, y = K.on_map(o.entry.y) }
    end
  end,
  on_explosion = function(c, x, y)
    for _, d in ipairs(c.doors or {}) do
      if not d.shut and apart(d, x, y) < 80 then
        d.shut = true
        K.tell("A tunnel has collapsed")
      end
    end
  end,
}))
W.condition("lifts_running", passages({
  start = function(c)
    local high = QM.Camera.height()
    for i = 1, 4 do
      local x = player.endLine * (0.1 + 0.2 * i) + K.either(200)
      for k = 1, 2 do c.doors[#c.doors + 1] = { x = x + (k == 2 and 500 or 0), y = high * (k == 1 and 0.12 or 0.88), to = #c.doors + (k == 1 and 2 or 0) } end
    end
  end,
  ground = function(c, x0, _, x1)
    for i, d in ipairs(c.doors or {}) do
      if d.x > x0 - 90 and d.x < x1 + 90 then
        g.setColor(0.17, 0.18, 0.2)
        g.rectangle("fill", d.x - 58, d.y - 58, 116, 116)
        g.setColor(0.36, 0.37, 0.38)
        for k = 0, 5 do g.rectangle("fill", d.x - 52 + k * 18, d.y - 52, 14, 104) end
        g.setColor(0.9, 0.7, 0.15)
        g.setLineWidth(4)
        g.rectangle("line", d.x - 56, d.y - 56, 112, 112)
        g.setFont(QM.UI.font(26))
        g.setColor(1, 0.9, 0.5)
        g.printf(tostring(floor((i + 1) / 2)), d.x - 30, d.y - 15, 60, "center")
      end
    end
  end,
}))
-- Nobody knows where it comes out until somebody has gone through.
W.condition("tunnel_under", passages({
  yours = true,
  start = function(c)
    local at = K.start_of("allied").box
    c.doors[1] = { x = at[3] - 60, y = K.on_map((at[2] + at[4]) / 2 + 160), to = 2 }
    local x, y = K.spot(0.65, 0.85)
    c.doors[2] = { x = x, y = y, to = 1, hidden = true }
  end,
}))

-- Creatures of nobody's. ------------------------------------------------------------------------------------------------
-- The game knows two sides, so a wild one is always on the side that isn't his who is closest: he bites him, and is shot at.
-- c.wild = their ids.
local BITES, SMELLS = 34, 1100
local TAG = { allied = "grunt", axis = "axis" }
local function wild(c, unit, n, x, y)
  c.wild = c.wild or {}
  for _ = 1, n do
    local s = A.spawn(unit, "axis", x + K.either(90), K.on_map(y + K.either(90)))
    if s then c.wild[#c.wild + 1] = s.id end
  end
end
local function turn(s, side)
  if s.faction == side then return end
  s.faction, s.targetPointer = side, 0
  if not s.creature then s.tag = TAG[side] end
end
K.turn = turn
local function roam(c)
  local mine, all = {}, {}
  for i = #(c.wild or {}), 1, -1 do
    local s = A.by_id(c.wild[i])
    if s and A.fit(s) then mine[s], all[#all + 1] = true, s elseif not s or s.dead ~= 0 then table.remove(c.wild, i) end
  end
  for _, s in ipairs(all) do
    local prey, near
    A.near(s.x, s.y, SMELLS, function(o, d) if not mine[o] and (not near or d < near) then prey, near = o, d end end)
    if prey then
      turn(s, W.other(prey.faction))
      if s.creature then Creatures.order(s, prey.x, prey.y)
      elseif near > BITES then QM.AI.move(s, prey.x, prey.y, true)
      else
        s.rotation = atan2(prey.y - s.y, prey.x - s.x) - pi / 2
        spawnBlood(prey)
        A.hurt(prey, 9 + K.rng(9), wounded_by("melee", s))
      end
    end
  end
  return #all
end
-- Rats have no side to count for: army.lua leaves out whoever is `unlisted`. Whom they go for is in their creature's rules.lua, and here
-- they only change over to the side that whoever is alone near them isn't on.
local RATS = { nests = 4, each = 3, smell = 500, friend = 130 }
if Creatures then
  getmetatable(W.units).__index.giant_rat = { id = "giant_rat", name = "Giant rat", cost = 0, armour = 0, weapon = "teeth", scale = 1, traits = {} }
end
local function friendless(s)
  local other = false
  A.near(s.x, s.y, RATS.friend, function(o) other = o ~= s return other end, s.faction)
  return not other
end
W.condition("vermin", {
  every = 0.6, fits = function() return Creatures ~= nil end,
  start = function(c)
    c.rats = {}
    for i = 1, RATS.nests do
      local x, y = K.spot(0.15 + 0.14 * i, 0.25 + 0.14 * i)
      for _ = 1, 60 do                     -- in a house, where there is one
        local hx, hy = player.endLine * (0.15 + 0.14 * i + 0.1 * K.rng()), K.on_map(K.rng() * QM.Camera.height())
        if QM.Map.in_building(hx, hy) then x, y = hx, hy break end
      end
      for k = 1, RATS.each do
        local rat = Creatures.spawn(W.id("giant_rat"), x + 14 * k - 28, y + k % 2 * 14, { side = "axis", pack = false })
        if rat then
          rat.wh = { unit = "giant_rat", armour = 0, level = 1, kills = 0, unlisted = true }
          c.rats[#c.rats + 1] = rat.id
        end
      end
    end
  end,
  tick = function(c)
    for _, id in ipairs(c.rats) do
      local rat = A.by_id(id)
      if rat and rat.creature and A.fit(rat) then
        local prey, near
        A.near(rat.x, rat.y, RATS.smell, function(o, d) if (not near or d < near) and friendless(o) then prey, near = o, d end end)
        if prey then turn(rat, W.other(prey.faction)) end
      end
    end
  end,
})
W.condition("squig_pens_open", {
  every = 0.6,
  start = function(c)
    for i = 1, 5 do
      local x, y = K.spot(0.12 + 0.13 * i, 0.2 + 0.13 * i)
      wild(c, "squig_herd", 4, x, y)
    end
  end,
  tick = roam,
})
W.condition("open_tombs", {
  every = 0.6, fits = function() return Creatures ~= nil end,
  tick = function(c, dt)
    c.next = (c.next or 15) - dt
    if roam(c) >= 14 or c.next > 0 then return end
    c.next = 22
    local tomb = K.any(QM.Map.objects({ placed = "condition:" .. W.id("open_tombs") }))
    if tomb then wild(c, K.rng(2) == 1 and "termagant" or "hormagaunt", 4, tomb.entry.x, K.on_map(tomb.entry.y)) end
  end,
})

-- One squig for each of your mobs. It keeps near its boss and bites whatever is closest.
W.condition("squigs_for_everybody", {
  every = 0.6,
  start = function(c)
    c.pets = {}
    for _, group in ipairs(G.all("allied")) do
      local boss = group.kind == "mob" and A.by_id(group.leader)
      local pet = boss and A.spawn("squig_herd", "allied", boss.x + 45, K.on_map(boss.y + 45))
      if pet then c.pets[#c.pets + 1] = { id = pet.id, group = group.id } end
    end
  end,
  tick = function(c)
    for _, p in ipairs(c.pets) do
      local pet, group = A.by_id(p.id), G.get(p.group)
      if pet and A.fit(pet) then
        local x, y = nil, nil
        if group then x, y = G.centre(group) end
        -- An enemy smells better than a friend who is a little closer.
        local best, near, foe, least
        A.near(pet.x, pet.y, 320, function(s, d)
          local other = s.faction ~= pet.faction
          local score = other and d or d + BITES
          if s ~= pet and (not least or score < least) and (other or d < BITES + 8) then best, near, foe, least = s, d, other, score end
        end)
        if best and near < BITES + 8 then
          -- A friend gets off lightly, and not every time.
          if foe or K.rng(14) == 1 then
            spawnBlood(best)
            A.hurt(best, foe and 10 + K.rng(10) or 5, wounded_by("melee", pet))
            p.bites = (p.bites or 0) + 1
          end
        elseif best then QM.AI.move(pet, best.x, best.y, true)
        elseif x and apart(pet, x, y) > 90 then QM.AI.move(pet, x + K.either(50), y + K.either(50), true) end
      end
    end
  end,
})

-- An old battle that isn't over for those who fought it. Every third ghost can hurt.
local HAUNT = 12
W.condition("warp_echo", {
  every = 0.5,
  tick = function(c, dt)
    c.next = (c.next or 25) - dt
    local h = c.ghosts
    if h and W.now() - h.at > HAUNT then c.ghosts, h = nil, nil end
    if not h and c.next <= 0 then
      c.next = 45
      local s = K.any(A.all(K.any(K.SIDES)))
      if not s then return end
      local way = K.rng(2) == 1 and 1 or -1
      c.ghosts = { at = W.now(), x = s.x - way * 330, y = s.y, way = way, unit = K.any({ "cadian", "krieg", "slugga_boy" }), seed = K.rng(500) }
      h = c.ghosts
    end
    for i = 1, h and 9 or 0, 3 do
      local x, y = h.x + h.way * (W.now() - h.at) * 55 + (i % 3) * 40, h.y + (i - 5) * 32
      local close = {}
      A.near(x, y, 60, function(o) close[#close + 1] = o end)
      for _, o in ipairs(close) do A.hurt(o, 14 * dt, { kind = "ghost" }) end
    end
  end,
  sky = function(c)
    local h = c.ghosts
    if not h then return end
    local t = W.now() - h.at
    local k = max(0, min(1, t, (HAUNT - t) / 2))
    for i = 1, 9 do
      local x, y = h.x + h.way * t * 55 + (i % 3) * 40, h.y + (i - 5) * 32
      K.glow(x, y, 42, i % 3 == 1 and 0.55 or 0.4, 0.75, 1, 0.3 * k)
      K.figure(h.unit, nil, h.seed + i, floor(t * 2 + i) % 3 == 0 and "fire" or "aim", x, y, h.way > 0 and 0 or pi, 0.4 * k)
    end
  end,
})

-- Guns that nobody mans. ------------------------------------------------------------------------------------------------
-- c.guns = { { x, y, hp, side, a, wait } }. Without a side it shoots at everybody.
local REACH, HP = 560, 260
local function place_guns(c, n, from, to)
  c.guns = {}
  for i = 1, n do
    local x, y = K.spot(from + (to - from) * (i - 1) / n, from + (to - from) * i / n)
    c.guns[i] = { x = x, y = y, hp = HP, a = pi, wait = 0 }
  end
end
local function eye(t) return { x = t.x, y = t.y, armor = 1, hawkEye = 0, faction = "axis", weapon = { tag = "" }, detectRange = REACH, onRock = 0 } end
local function fire_guns(each_other)
  return function(c, dt)
    for i = #(c.guns or {}), 1, -1 do
      local t = c.guns[i]
      t.wait = t.wait - dt
      t.hp = t.hp - K.wear(t.x, t.y, dt, t.side and W.other(t.side))
      local best, near
      A.near(t.x, t.y, REACH, function(s, d)
        -- arc: how far to either side of the way it faces it can turn.
        local off = t.arc and math.abs((atan2(s.y - t.y, s.x - t.x) - (t.faces or pi) + pi) % (2 * pi) - pi) or 0
        if (not near or d < near) and off <= (t.arc or 0) and s.stealth < 100 and los3(eye(t), s) then best, near = s, d end
      end, t.side and W.other(t.side))
      if each_other then
        for _, o in ipairs(c.guns) do
          local d = apart(o, t.x, t.y)
          if o ~= t and d < REACH and (not near or d < near) then best, near = o, d end
        end
      end
      if best then
        t.a = atan2(best.y - t.y, best.x - t.x)
        if t.wait <= 0 then
          t.wait = 0.9
          local hit = K.rng(100) <= 55
          W.shots.shot("wh_heavy_bolter", t.x + cos(t.a) * 40, t.y + sin(t.a) * 40, best, hit)
          t.shots = (t.shots or 0) + 1
          if hit and best.hp then best.hp = best.hp - 14 elseif hit then A.hurt(best, 12 + K.rng(14), { kind = "shot", pen = 1 }) end
        end
      end
      if t.hp <= 0 then
        table.remove(c.guns, i)
        createExplosion(W.id("card_crash"), t.x, t.y)
      end
    end
  end
end
local function hit_guns(c, x, y) for _, t in ipairs(c.guns or {}) do if apart(t, x, y) < 90 then t.hp = t.hp - 130 end end end
local SHELL = { allied = { 0.3, 0.42, 0.55 }, axis = { 0.55, 0.22, 0.17 } }
local function draw_guns(c, x0, _, x1)
  for _, t in ipairs(c.guns or {}) do
    if t.x > x0 - 60 and t.x < x1 + 60 then
      local col = SHELL[t.side] or { 0.4, 0.4, 0.36 }
      g.setColor(0, 0, 0, 0.35)
      g.circle("fill", t.x + 5, t.y + 6, 27)
      g.setColor(0.14, 0.14, 0.15)
      g.circle("fill", t.x, t.y, 27, 8)
      g.setColor(col)
      g.circle("fill", t.x, t.y, 22, 8)
      g.setLineWidth(7)
      g.setColor(0.1, 0.1, 0.11)
      for _, off in ipairs({ -6, 6 }) do
        local ox, oy = -sin(t.a) * off, cos(t.a) * off
        g.line(t.x + ox, t.y + oy, t.x + ox + cos(t.a) * 40, t.y + oy + sin(t.a) * 40)
      end
      g.setColor(col[1] * 1.4, col[2] * 1.4, col[3] * 1.4)
      g.circle("fill", t.x, t.y, 12)
      g.setColor(1, 0.2, 0.1)
      g.circle("fill", t.x + cos(t.a) * 8, t.y + sin(t.a) * 8, 3)
    end
  end
end
K.guns = { fire = fire_guns(false), hit = hit_guns, draw = draw_guns }
W.condition("old_defences", {
  every = 0.45, start = function(c) place_guns(c, 7, 0.2, 0.8) end, tick = fire_guns(true), on_explosion = hit_guns, ground = draw_guns,
})
local ROOM = W.id("control_room")
local fire = fire_guns(false)
W.condition("wardens_turrets", {
  every = 0.45,
  start = function(c)
    place_guns(c, 6, 0.2, 0.8)
    local x, y = K.spot(0.45, 0.55)
    c.room = { x = x, y = y, radius = 150 }
  end,
  tick = function(c, dt)
    -- The zone's own save knows who holds it.
    if not QM.Zones.get(ROOM) then QM.Zones.define(ROOM, { area = c.room, name = "The control room", take = 6 }) end
    fire(c, dt)
  end,
  on_zone_taken = function(c, zone, side)
    if zone ~= ROOM then return end
    for _, t in ipairs(c.guns) do t.side = side end
    if side then K.tell(side == "allied" and "The turrets are yours" or "The enemy has the turrets") end
  end,
  on_explosion = hit_guns, ground = draw_guns, stop = function() QM.Zones.remove(ROOM) end,
})

-- More of them. ---------------------------------------------------------------------------------------------------------
W.condition("surrounded", {
  fits = function(spec) return attacked(spec) and spec.size >= 300 end,
  plan = function(forces)
    local lots = { false, flank("north", 0.02, 0.3), flank("south", 0.02, 0.3) }
    local i = 0
    for _, later in ipairs({ false, true }) do         -- the first three are there from the start, each on a side of its own
      for _, e in ipairs(forces.axis) do
        if not e.call and (e.reserve or false) == later then
          e.from, i = lots[i % 3 + 1] or nil, i + 1
          if i <= 3 then e.reserve = nil end
        end
      end
    end
  end,
})
W.condition("feint", {
  fits = attacked,
  plan = function(forces)
    local _, rest = halves(forces.axis, 0.25)
    local from = some_flank(0.02, 0.3)
    for _, e in ipairs(rest) do e.at, e.from, e.reserve = 120, from, nil end
  end,
})
local function points_of(side)
  local spec = W.state.battle.spec
  return spec.sides[side].points or spec.size
end
W.condition("second_wave", {
  every = 2,
  start = function(c) c.first, c.dead = W.missions.brought("axis"), 0 end,
  on_soldier_dead = function(c, s) if s.faction == "axis" then c.dead = (c.dead or 0) + 1 end end,
  tick = function(c)
    if c.sent or c.dead * 2 < c.first then return end
    c.sent = true
    arrive("axis", K.force("axis", points_of("axis"), "second_wave"), nil, "second_wave")
    K.tell("A second enemy force has arrived")
  end,
})
W.condition("counter_attack", {
  on_zone_taken = function(c, zone, side)
    local z = side == "allied" and QM.Zones.get(zone)
    if not z or W.now() - (c.last or -1e9) < 25 then return end
    c.last, c.x, c.y = W.now(), z.x, z.y
    arrive("axis", K.force("axis", points_of("axis") * 0.15, "counter_attack", { vehicles = 0 }), box(min(player.endLine - 200, z.x + 1100), z.y, 40), "counter_attack", 10)
  end,
  on_group_in = function(c, group, e)
    if e.tag ~= "counter_attack" then return end
    K.order(group, { x = c.x, y = c.y, run = true })
    K.keep(group, 45)
  end,
})
W.condition("hatch_you_left_open", {
  every = 110,
  tick = function(c)
    c.came = (c.came or 0) + 1
    if c.came > 3 then return end
    arrive("axis", K.force("axis", points_of("axis") * 0.12, "hatch", { vehicles = 0 }), K.behind("allied", 16), "hatch_you_left_open")
    K.tell("The enemy has come up behind you")
  end,
})
W.condition("airborne", {
  every = 180,
  tick = function()
    if W.battle.room("axis") < 5 then return end
    local b = K.behind("allied", 6)
    local x, y = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
    W.cards.kit.land("axis", "valkyrie", "valkyrie", x, y, { what = "scions", side = "axis", x = x, y = y }, { shy = true, health = W.cards.kit.N.valkyrie.health })
  end,
})
W.condition("kommandos_about", { plan = brings("axis", { { unit = "kommando", n = 6, from = { "attacker_start", 0, 0.16 } } }, "kommandos_about") })
W.condition("squig_stampede", {
  every = 1.5,
  plan = brings("axis", { { unit = "squig_herd", n = 16 } }, "squig_stampede"),
  start = function() for _, group in ipairs(G.all("axis")) do if group.tag ~= "squig_stampede" then K.keep(group, 14) end end end,
  tick = function()
    for _, group in ipairs(K.tagged("squig_stampede")) do
      K.keep(group)
      local x, y = G.centre(group)
      local best, near
      for _, s in ipairs(x and A.all("allied") or {}) do
        local d = apart(s, x, y)
        if not near or d < near then best, near = s, d end
      end
      if best then K.order(group, { x = best.x, y = best.y, run = true }) end
    end
  end,
})
W.condition("stormboyz_overhead", {
  every = 70,
  tick = function(c)
    local roles, guns, last = W.armies[army_of("allied")].roles, {}, nil
    for _, s in ipairs(A.all("allied")) do
      if s.wh.unit == roles.heavy or s.wh.unit == roles.support or s.wh.unit == roles.at then guns[#guns + 1] = s end
      if not last or s.x < last.x then last = s end
    end
    local at = K.any(guns) or last
    if not at then return end
    c.landed = (c.landed or 0) + 1
    arrive("axis", { { unit = "stormboy", n = 5 } }, box(at.x, at.y, 6), "stormboyz_overhead", 2)
    W.cards.kit.mark("axis", "more_boyz", at.x, at.y, 2, { r = 100 })
  end,
})
W.condition("under_your_feet", {
  every = 120,
  tick = function()
    local x, y = K.middle("allied")
    if not x then return end
    W.cards.kit.mark("axis", "tunnel_swarm", x, y, 3, { r = 120 })
    arrive("axis", { { unit = "ravener", n = 4 } }, box(x, y, 6), "under_your_feet", 3)
  end,
})
W.condition("lictor_loose", {
  every = 2,
  plan = brings("axis", { { unit = "lictor", n = 1 } }, "lictor_loose"),
  tick = function(c)
    for _, group in ipairs(K.tagged("lictor_loose")) do
      K.keep(group)
      local x, y = G.centre(group)
      local best, near
      for _, s in ipairs(x and A.all("allied") or {}) do
        local friends = false
        A.near(s.x, s.y, 240, function(o) friends = o ~= s return friends end, "allied")
        local d = apart(s, x, y)
        if not friends and (not near or d < near) then best, near = s, d end
      end
      c.prey = best and best.id or nil
      if best then K.order(group, near < 500 and { attack = best } or { x = best.x, y = best.y, run = true }) end
    end
  end,
})
W.condition("living_artillery", {
  every = 14,
  plan = brings("axis", { { unit = "biovore", n = 1, from = { "defender_start", 0.75, 1 } }, { unit = "biovore", n = 1, from = { "defender_start", 0.75, 1 } } }, "living_artillery"),
  tick = function(c)
    for _, s in ipairs(K.men("living_artillery")) do
      if G.of(s) then K.keep(G.of(s)) end
      local at = K.any(A.all("allied"))
      if at then
        c.shells = (c.shells or 0) + 1
        W.cards.kit.mark("axis", "spore_mines", at.x, at.y, 3, { r = 110 })
        for _ = 1, 3 do W.cards.kit.drop("axis", 3 + K.rng(), "card_bio", at.x + K.either(90), at.y + K.either(90)) end
      end
    end
  end,
})
W.condition("winged_swarm", {
  fits = function(spec) return spec.sides.axis.origin ~= "jormungandr" end,
  plan = function(forces, spec)
    local wings = (spec.sides.axis.points or spec.size) * 0.35 - W.units.winged_prime.cost
    local n = max(5, floor(wings / W.units.gargoyle.cost))
    -- What they cost is taken from the others.
    local all = W.muster.points(forces.axis)
    while #forces.axis > 1 and W.muster.points(forces.axis) > all * 0.65 do table.remove(forces.axis) end
    for _, e in ipairs(forces.axis) do e.at, e.reserve = max(180, e.at or 0), nil end
    table.insert(forces.axis, { unit = "gargoyle", n = min(30, n), leader = "winged_prime", tag = "winged_swarm" })
    if n > 34 then table.insert(forces.axis, { unit = "gargoyle", n = min(30, n - 30), tag = "winged_swarm" }) end
  end,
})

-- Pools in the enemy's half. Soldiers who get to one break it up, and so do explosions.
local POOL = 320
W.condition("endless", {
  every = 0.5,
  start = function(c)
    c.pools = {}
    for i = 1, 4 do
      local x, y = K.spot(0.5 + 0.09 * i, 0.55 + 0.09 * i)
      c.pools[i] = { x = x, y = y, hp = POOL, wait = 6 * i }
    end
  end,
  tick = function(c, dt)
    for i = #c.pools, 1, -1 do
      local p = c.pools[i]
      p.wait, p.hp = p.wait - dt, p.hp - K.wear(p.x, p.y, dt, "allied")
      if p.hp <= 0 then
        table.remove(c.pools, i)
        createExplosion(W.id("card_bio"), p.x, p.y)
        K.tell(c.pools[1] and "A spawning pool has been destroyed" or "The last spawning pool has been destroyed")
      elseif p.wait <= 0 then
        p.wait = 24
        if W.battle.room("axis") >= 6 then
          c.born = (c.born or 0) + 6
          arrive("axis", { { unit = K.rng(2) == 1 and "termagant" or "hormagaunt", n = 6 } }, box(p.x, p.y, 8), "endless")
        end
      end
    end
  end,
  on_explosion = function(c, x, y) for _, p in ipairs(c.pools or {}) do if apart(p, x, y) < 100 then p.hp = p.hp - 130 end end end,
  ground = function(c, x0, _, x1)
    for _, p in ipairs(c.pools or {}) do
      if p.x > x0 - 100 and p.x < x1 + 100 then
        local t = W.now()
        g.setColor(0.2, 0.07, 0.11)
        g.ellipse("fill", p.x, p.y, 74, 56)
        g.setColor(0.42, 0.5, 0.12)
        g.ellipse("fill", p.x, p.y, 58, 42)
        for i = 1, 7 do
          local k = (t * 0.6 + i * 0.37) % 1
          g.setColor(0.65, 0.75, 0.25, 1 - k)
          g.circle("line", p.x + 40 * cos(i * 2.4), p.y + 26 * sin(i * 2.4), 3 + 8 * k)
        end
        g.setColor(0, 0, 0, 0.7)
        g.rectangle("fill", p.x - 31, p.y - 72, 62, 7)
        g.setColor(0.75, 0.2, 0.2)
        g.rectangle("fill", p.x - 30, p.y - 71, 60 * max(0, p.hp / POOL), 5)
      end
    end
  end,
})

-- A new one may grow where an Ork has died, unless somebody has eaten him.
W.condition("green_spores", {
  every = 4,
  on_soldier_dead = function(c, s)
    if A.of(s) ~= "orks" or s.x >= player.endLine + 600 then return end
    c.spores = c.spores or {}
    table.insert(c.spores, { x = s.x, y = s.y, side = s.faction, at = W.now() + 60 + K.rng(60) })
  end,
  tick = function(c)
    for i = #(c.spores or {}), 1, -1 do
      local p = c.spores[i]
      if p.at <= W.now() then
        table.remove(c.spores, i)
        local there = false
        for _, d in ipairs(player.deco) do there = there or d.name:find("_dead", 1, true) ~= nil and apart(d, p.x, p.y) < 45 end
        if there and K.rng(100) <= 30 then
          c.grown = (c.grown or 0) + 1
          arrive(p.side, { { unit = "slugga_boy", n = 1 } }, box(p.x, p.y, 1), "green_spores")
        end
      end
    end
  end,
})

-- Who they are and what they carry. -------------------------------------------------------------------------------------
W.condition("gun_line", {
  plan = brings("axis", { { unit = "heavy_bolter", n = 1 }, { unit = "heavy_bolter", n = 1 }, { unit = "heavy_bolter", n = 1 } }, "gun_line"),
  -- The lane that is open for the longest way, looking west from where they can stand.
  start = function(c)
    local best, at, y_at = 0, nil, nil
    for _, share in ipairs({ 0.6, 0.7, 0.8 }) do
      for y = 100, QM.Camera.height() - 100, 60 do
        local x, long = player.endLine * share, 0
        if not QM.Obstacles.at(x, y)[1] then
          while long < 2600 and los3({ x = x - long, y = y, armor = 1, hawkEye = 0, faction = "axis", weapon = { tag = "" } }, { x = x - long - 200, y = y, onRock = 0 }) do long = long + 200 end
          if long > best then best, at, y_at = long, x, y end
        end
      end
    end
    c.lane = { x = at, y = y_at, long = best }
    for i, group in ipairs(K.tagged("gun_line")) do
      for _, s in ipairs(at and G.men(group) or {}) do K.put(s, at + (i % 2) * 40, K.on_map(y_at + (i - 2) * 60), pi) end
      K.keep(group)
    end
  end,
})
K.buff("in_hiding", { name = "In hiding", stealth = 80 })
W.condition("snipers_in_the_ruins", {
  every = 2.5,
  start = function(c)
    local houses = {}
    for _, o in ipairs(QM.Map.occupied()) do
      local x = (o[1][1] + o[1][3]) / 2
      if o[2] == "building" and x > player.endLine * 0.25 and x < player.endLine * 0.7 then houses[#houses + 1] = { x = x, y = (o[1][2] + o[1][4]) / 2 } end
    end
    c.nests = {}
    for i = 1, 4 do
      local h = houses[1] and table.remove(houses, K.rng(#houses))
      if not h then
        local x, y = K.spot(0.25, 0.7)
        h = { x = x, y = y }
      end
      c.nests[i] = h
      arrive("axis", { { unit = "ratling", n = 1 } }, box(h.x, h.y, 4), "snipers_in_the_ruins")
    end
  end,
  tick = function(c)
    local leader = K.leader("allied")
    c.leader = leader and leader.id
    for _, group in ipairs(K.tagged("snipers_in_the_ruins")) do
      K.keep(group)
      for _, s in ipairs(G.men(group)) do
        if leader and apart(s, leader.x, leader.y) < K.sight(s) * 1.3 and los2(s, leader) then QM.AI.target(s, leader) end
      end
    end
  end,
  hold = function(_, s)
    local group = s.faction == "axis" and G.of(s)
    return group and group.tag == "snipers_in_the_ruins" and "in_hiding" or nil
  end,
})
-- Every so many-th of theirs has another weapon in his hands.
local function armed(id, every, weapon, who, fits)
  W.condition(id, {
    fits = fits,
    on_soldier_in = function(c, s)
      if s.faction ~= "axis" or s.creature or not who(s.wh.unit) then return end
      c.n = (c.n or 0) + 1
      if c.n % every == 0 then weaponCreator(s.weapon, "wh_" .. weapon()) end
    end,
  })
end
armed("captured_guns", 7, function() return W.units[W.armies[army_of("allied")].roles.heavy].weapon end,
  function(unit) return unit == W.armies[army_of("axis")].roles.line end,
  function(spec) return not creatures(spec.sides.allied.army) and not creatures(spec.sides.axis.army) end)
local BOYZ = { slugga_boy = true, shoota_boy = true, eavy_boy = true }
armed("rokkits", 2, function() return "rokkit_launcha" end, function(unit) return BOYZ[unit] == true end)

W.condition("commissars", {
  plan = function(forces)
    for _, e in ipairs(forces.axis) do
      if e.leader and not K.has(e.with, "commissar") then
        e.with = e.with or {}
        table.insert(e.with, "commissar")
      end
    end
  end,
  tick = function()
    for _, group in ipairs(G.all("axis")) do
      local men, led = G.men(group), false
      for _, s in ipairs(men) do led = led or s.wh.unit == "commissar" end
      for _, s in ipairs(led and men or {}) do s.morale, s.momentum = max(s.morale, s.maxMorale * 0.6), max(s.momentum or 0, 50) end
    end
  end,
})

local BIG = 1.3
W.condition("alpha_beast", {
  fits = function() return Creatures ~= nil end,
  plan = brings("axis", { { unit = "carnifex", n = 1 } }, "alpha_beast"),
  on_group_in = function(c, group, e)
    local s = e.tag == "alpha_beast" and G.men(group)[1]
    if not s then return end
    local wh = s.wh
    Creatures.dress(s, W.id("carnifex"), { size = BIG, skin = wh.origin, name = "The Scarred One", control = false })
    s.wh, group.name = wh, "The Scarred One"
    s.maxHealth = s.maxHealth * 1.5
    s.health, s.speed, c.id = s.maxHealth, s.speed * 1.25, s.id
  end,
  sky = function(c)
    local s = c.id and A.by_id(c.id)
    if not (s and s.dead == 0 and s.flagged > 0) then return end
    local a = s.rotation + pi / 2
    g.setLineWidth(3)
    g.setColor(0.85, 0.75, 0.68, 0.85)
    for i = -1, 1 do
      local x, y = s.x + cos(a) * i * 9, s.y + sin(a) * i * 9
      g.line(x - sin(a + 0.4) * 13, y + cos(a + 0.4) * 13, x + sin(a + 0.4) * 11, y - cos(a + 0.4) * 11)
    end
  end,
})

-- The one of yours with the most kills, and else whoever leads.
W.condition("known_by_name", {
  every = 3,
  start = function(c)
    local best
    for _, s in ipairs(A.all("allied")) do if s.wh.kills > 0 and (not best or s.wh.kills > best.wh.kills) then best = s end end
    best = best or K.leader("allied") or A.all("allied")[1]
    c.id = best and best.id
  end,
  tick = function(c)
    local him = c.id and A.by_id(c.id)
    if not him or not A.fit(him) then return end
    local n = 0
    A.near(him.x, him.y, 900, function(s)
      if los2(s, him) then
        QM.AI.target(s, him)
        n = n + 1
      end
      return n >= 14
    end, "axis")
    c.after = n
  end,
  sky = function(c)
    local s = c.id and A.by_id(c.id)
    if not s or not A.fit(s) then return end
    g.setLineWidth(2)
    g.setColor(1, 0.85, 0.35, 0.9)
    g.circle("line", s.x, s.y, 26 + 2 * sin(W.now() * 4))
    g.setFont(QM.UI.font(15))
    g.printf(s.name, s.x - 100, s.y - 50, 200, "center")
  end,
})

-- The biggest mob walks in a field: what is fired from outside it stops there.
local FIELD = 175
local function bubble(c)
  local group = c.mob and G.get(c.mob)
  if group and #group.members >= 3 then return G.centre(group) end
end
local STOPS = { shot = true, blast = true, vehicle_gun = true }
W.condition("bubblechukka", {
  start = function(c)
    local most = 0
    for _, group in ipairs(G.all("axis")) do if group.kind == "mob" and #group.members > most then c.mob, most = group.id, #group.members end end
  end,
  hurt = function(c, s, amount, source)
    if s.faction ~= "axis" or not STOPS[source.kind] then return end
    local x, y = bubble(c)
    if not x or apart(s, x, y) > FIELD then return end
    local by = source.by
    if by and by.x and apart(by, x, y) <= FIELD then return amount end
    c.stopped = (c.stopped or 0) + 1
    return 0
  end,
  sky = function(c)
    local x, y = bubble(c)
    if not x then return end
    local t = W.now()
    K.glow(x, y, FIELD * 1.1, 0.35, 0.95, 0.55, 0.16)
    g.setLineWidth(3)
    for i = 0, 2 do
      g.setColor(0.45, 1, 0.65, 0.4 - i * 0.1)
      g.circle("line", x, y, FIELD - i * 7 + 2 * sin(t * 6 + i))
    end
  end,
})

-- Large ones of yours. --------------------------------------------------------------------------------------------------
W.condition("brood_mother", {
  every = 18, fits = function() return Creatures ~= nil end,
  plan = brings("allied", { { unit = "tervigon", n = 1, from = "objective_b" } }, "brood_mother"),
  on_group_in = function(c, group, e)
    if e.tag ~= "brood_mother" then return end
    c.x, c.y = G.centre(group)
    K.keep(group)
  end,
  tick = function(c)
    local mother = K.men("brood_mother")[1]
    if mother and W.battle.room("allied") >= 5 then
      c.born = (c.born or 0) + 5
      arrive("allied", { { unit = "termagant", n = 5 } }, box(mother.x, mother.y, 12), "born")
    end
  end,
})
W.on("ready", function()
  W.every(0.2, function()
    local c = W.conditions.state("brood_mother")
    local s = c and c.x and K.men("brood_mother")[1]
    if s then s.speed, s.x, s.y, s.targetx, s.targety = 0, c.x, c.y, c.x, c.y end
  end, "conditions")
end, "conditions")

-- They walk to the closest body and eat it. swarm.lua pays for what they have eaten.
W.condition("ripper_tide", {
  every = 2, fits = function() return Creatures ~= nil end,
  -- Nobody leads them: they go where there is something to eat.
  on_group_in = function(_, group, e) if e.tag == "ripper_tide" then for _, s in ipairs(G.men(group)) do G.leave(s) end end end,
  tick = function(c, dt)
    c.next = (c.next or 10) - dt
    if c.next <= 0 and W.battle.room("allied") >= 6 then
      c.next, c.came = 40, (c.came or 0) + 6
      arrive("allied", { { unit = "ripper_swarm", n = 6 } }, nil, "ripper_tide")
    end
    local mine = K.men("ripper_tide")
    local bodies = mine[1] and Creatures.corpses(player.endLine / 2, QM.Camera.height() / 2, player.endLine) or {}
    for _, s in ipairs(mine) do
      local best, near
      for _, body in ipairs(Creatures.busy(s) ~= "feed" and bodies or {}) do
        local d = apart(body, s.x, s.y)
        if not near or d < near then best, near = body, d end
      end
      if best then Creatures.post(s, best.x, best.y, 40) end
    end
  end,
})

-- Where he says. --------------------------------------------------------------------------------------------------------
-- The groups that wait for the word `rok` or `below` come up there.
local LANDS = 4
W.condition("fresh_off_da_rok", {
  every = 0.2,
  plan = function(forces)
    for _, e in ipairs(forces.allied) do
      if W.muster.bodies({ e }) >= 5 and W.units[e.unit] then
        e.call, e.reserve = "rok", nil
        return
      end
    end
  end,
  tick = function(c)
    if not c.lands or W.now() < c.lands or c.down then return end
    c.down = true
    W.missions.call("allied", "rok", box(c.x, c.y, 34))
  end,
})
K.button("fresh_off_da_rok", {
  label = "BRING DOWN DA ROK", text = "Your first mob comes down about where you click, and hurts whatever is there.", spot = 180, seconds = 45,
  where = function() local x, y = K.middle("allied") return x and x + 500 or 1500, y or QM.Camera.height() / 2 end,
  run = function(c, x, y)
    c.x, c.y, c.lands = max(450, x + K.either(120)), K.on_map(y + K.either(120)), W.now() + LANDS + 0.4
    W.cards.kit.mark("allied", "rok_drop", c.x, c.y, LANDS, { r = 180 })
    W.cards.kit.drop("allied", LANDS, "card_rok", c.x, c.y, { falls = "rok" })
  end,
})
W.condition("burrowers", {
  plan = function(forces)
    local below = halves(forces.allied, 1 / 3)
    for _, e in ipairs(below) do e.call, e.reserve = "below", nil end
  end,
})
K.button("burrowers", {
  label = "COME UP HERE", text = "The third of your swarm that waits under the ground comes up around the spot you click.", spot = 160, seconds = 240,
  where = function() local x, y = K.middle("axis") return x and min(player.endLine - 200, x + 450) or player.endLine / 2, y or QM.Camera.height() / 2 end,
  run = function(c, x, y)
    c.x, c.y = x, y
    W.cards.kit.mark("allied", "tunnel_swarm", x, y, 2, { r = 160 })
    W.missions.call("allied", "below", box(x, y, 45))
  end,
})

-- One of three, once.
local OWED = 90
W.condition("debt_called_in", {
  tick = function(c) if (c.told or 0) > W.now() then K.show_all("allied", A.all("axis"), 2) end end,
})
local function repay(label, text, run, seconds) K.button("debt_called_in", { label = label, text = text, run = run, seconds = seconds }) end
repay("ASK FOR TROOPS", "Two groups who owe you something come over your edge of the map.", function(c)
  c.got = "troops"
  local line = W.armies[army_of("allied")].roles.line
  arrive("allied", { { unit = line, n = 8 }, { unit = line, n = 8 } }, nil, "debt_called_in")
end, OWED)
repay("ASK FOR SUPPLIES", "You get enough for one or two support cards at once.", function(c)
  c.got = "supplies"
  W.cards.gain("allied", 6)
end)
repay("ASK WHERE THEY ARE", "You see every enemy on the map for one minute.", function(c) c.got, c.told = "information", W.now() + 60 end)
