-- Conditions about how a battle begins: how much each side brings, where it stands, and who comes later.
local W = MnB40k
local A, G = W.army, W.groups
local K = W.conditions.kit
local floor, ceil, max, min, pi = math.floor, math.ceil, math.max, math.min, math.pi
local halves, brings, apart = K.halves, K.brings, K.apart
local BATTLES = W.data("battles")

-- A plain fight, where neither side has a place of its own to hold.
local function plain(spec) return not spec.type or spec.type == "meeting_engagement" or not (W.battle_types or {})[spec.type] end
local function side_of(spec) return BATTLES[spec.type or ""] and BATTLES[spec.type].side end
local function on_foot(e) return not W.vehicles.is(e.unit) end
local function men_of(side)
  local out = {}
  for _, s in ipairs(A.all(side)) do out[#out + 1] = s end
  return out
end
-- Everybody is there from the start.
local function no_reserves(entries) for _, e in ipairs(entries) do e.reserve, e.at, e.call = nil, nil, nil end end
-- Fewer in a group. In a campaign the ones who stay behind are the last of its unit.
local function cut(e, n)
  local first = (e.leader and 1 or 0) + e.n - n
  for _, list in ipairs({ e.roster or {}, e.names or {}, e.levels or {} }) do
    if #list > 1 then for _ = 1, n do table.remove(list, first + 1) end end
  end
  e.n = e.n - n
end

-- How much. -------------------------------------------------------------------------------------------------------------
W.condition("delaying_action", {
  points = { axis = 2 },
  -- It is the machine that has to win in time, so the player has to be the one who holds out.
  fits = function(spec) return side_of(spec) == "defence" and (W.battle_types or {})[spec.type] ~= nil end,
  plan = function(forces) for _, e in ipairs(forces.axis) do e.at = e.at and e.at / 2 end end,
})
W.on("ready", function()
  local minutes = W.missions.minutes
  function W.missions.minutes(n) return floor(minutes(n) * (W.conditions.state("delaying_action") and 0.5 or 1)) end
end, "conditions")

W.condition("everything_we_have", {
  points = { allied = 1.5, axis = 1.5 },
  fits = function(spec) return spec.size <= 400 end,
  plan = function(forces)
    no_reserves(forces.allied)
    no_reserves(forces.axis)
    -- Nobody waits outside for room on the field.
    local spec = W.state.battle.spec
    spec.cap = max(spec.cap or 200, 2 * max(W.muster.bodies(forces.allied), W.muster.bodies(forces.axis)))
  end,
})
W.condition("full_strength", { plan = brings("allied", { { unit = "cadian", n = 9, leader = "sergeant" } }, "full_strength") })
W.condition("tanks_to_the_rear", {
  plan = function(forces)
    local force = forces.allied
    for i = #force, 1, -1 do if not on_foot(force[i]) then table.remove(force, i) end end
    for _, e in ipairs(K.force("allied", 100, "infantry", { vehicles = 0 })) do force[#force + 1] = e end
  end,
})
W.condition("whiteshields", {
  plan = function(forces)
    local n = 0
    for _, e in ipairs(forces.allied) do
      local k = on_foot(e) and e.n >= 5 and floor(e.n / 3 + 0.5) or 0
      if k > 0 then cut(e, k) end
      n = n + 2 * k
    end
    while n > 0 do
      table.insert(forces.allied, { unit = "conscript", n = min(20, n), tag = "whiteshields" })
      n = n - 20
    end
  end,
})
W.condition("fresh_from_the_pool", {
  plan = function(forces)
    local owed = 0
    for _, e in ipairs(forces.allied) do
      e.levels, e.names = nil, nil
      if on_foot(e) and e.n >= 3 then
        owed = owed + e.n * 0.2
        e.n, owed = e.n + floor(owed), owed - floor(owed)
      end
    end
  end,
})
-- Half of them: health, aim and nerve.
W.condition("conscript_wave", {
  plan = function(forces) for _, e in ipairs(forces.axis) do if on_foot(e) then e.n = e.n * 2 end end end,
  on_soldier_in = function(_, s)
    if s.faction ~= "axis" then return end
    s.maxHealth, s.skill, s.maxMorale = ceil(s.maxHealth / 2), s.skill / 2, s.maxMorale / 2
    s.health, s.morale = min(s.health, s.maxHealth), min(s.morale, s.maxMorale)
  end,
})
local BOYZ = { slugga_boy = true, shoota_boy = true, eavy_boy = true }
local HEAVY = { loota = true, tankbusta = true, big_shoota_boy = true, rokkit_boy = true, flash_git = true, snipa_boy = true, big_mek = true }
W.condition("green_tide", {
  plan = function(forces)
    local out, any = {}, false
    for _, e in ipairs(forces.axis) do
      if on_foot(e) and not HEAVY[e.unit] then
        for i = #(e.with or {}), 1, -1 do if HEAVY[e.with[i]] or not W.units[e.with[i]] then table.remove(e.with, i) end end
        if BOYZ[e.unit] then e.n, any = ceil(e.n * 1.5), true end
        out[#out + 1] = e
      end
    end
    if not any then out[#out + 1] = { unit = "slugga_boy", n = 22, leader = "nob" } end
    forces.axis = out
  end,
})
W.condition("dread_mob", {
  fits = function(spec) return spec.size >= 400 end,
  plan = function(forces)
    local was = forces.axis
    forces.axis = { { unit = "slugga_boy", n = 12, leader = "nob" } }
    for i = 1, 4 do forces.axis[i + 1] = { unit = "deff_dread", n = 1 } end
    for i, e in ipairs(forces.axis) do
      local like = was[(i - 1) % #was + 1]
      e.from, e.at, e.call = like.from, like.at, like.call
    end
  end,
})
W.condition("genestealer_night", {
  plan = function(forces)
    local was, left = forces.axis, W.muster.points(forces.axis)
    local cost, lead = W.units.genestealer.cost, W.units.broodlord.cost
    forces.axis = {}
    while left >= cost * 3 or #forces.axis == 0 do
      local leader = #forces.axis == 0 and left > 150
      local n = max(3, min(10, floor((left - (leader and lead or 0)) / cost)))
      local like = was[#forces.axis % #was + 1]
      table.insert(forces.axis, { unit = "genestealer", n = n, leader = leader and "broodlord" or nil, from = like.from, at = like.at, call = like.call, reserve = like.reserve })
      left = left - n * cost - (leader and lead or 0)
    end
  end,
})

-- Who comes later. ------------------------------------------------------------------------------------------------------
W.condition("late_arrival", {
  plan = function(forces)
    local first, rest = halves(forces.allied, 0.5)
    for _, e in ipairs(first) do e.reserve = nil end
    for _, e in ipairs(rest) do e.at, e.reserve = 180, nil end
  end,
})
-- Those who are held back. When nobody is, the last quarter.
local function reserves(entries)
  local out = {}
  for _, e in ipairs(entries) do if e.reserve then out[#out + 1] = e end end
  if out[1] then return out end
  local _, rest = halves(entries, 0.75)
  return rest
end
local SOON, NEXT = 60, 15              -- half of what battle.lua makes them wait
W.condition("reserves_forward", {
  plan = function(forces)
    for _, side in ipairs(K.SIDES) do
      local list, force = reserves(forces[side]), forces[side]
      for i, e in ipairs(list) do
        e.at, e.reserve = SOON + (i - 1) * NEXT, nil
        if i % 3 == 0 then
          for k = #force, 1, -1 do if force[k] == e then table.remove(force, k) end end
        elseif #list < 3 and on_foot(e) and e.n >= 4 then cut(e, floor(e.n / 3)) end
      end
    end
  end,
})
local BRIDGE = 300
W.condition("burnt_bridge", {
  plan = function(forces) for i, e in ipairs(reserves(forces.allied)) do e.at, e.reserve = BRIDGE + (i - 1) * 2 * NEXT, nil end end,
  start = function() for _, w in ipairs(W.state.battle.queue.allied) do w.at = max(w.at, BRIDGE) end end,
})

-- Where. ----------------------------------------------------------------------------------------------------------------
-- One or two groups aren't a force that can be split: whoever went the other way would be alone.
local SPLIT_LEAST = 3
W.condition("split_force", {
  fits = function(spec) local force = spec.sides.allied.force return not force or not force[1] or #force >= SPLIT_LEAST end,
  plan = function(forces)
    if #forces.allied < SPLIT_LEAST then return end
    local _, rest = halves(forces.allied, 0.5)
    local which = K.rng(2) == 1 and "flank_north" or "flank_south"
    for _, e in ipairs(rest) do e.from = { which, 0.26, 0.42 } end
  end,
})
W.condition("head_on", {
  fits = plain,
  start = function()
    for _, side in ipairs(K.SIDES) do
      for _, group in ipairs(G.all(side)) do
        local men, i = group.kind ~= "vehicle" and G.men(group) or {}, 1
        while men[i] do
          local x, y = K.spot(0.3, 0.7)
          local n = 1 + K.rng(2)
          for k = 0, min(n - 1, #men - i) do
            local fx, fy = K.free(x + k * 38, y + k % 2 * 38)
            K.put(men[i + k], fx, fy)
          end
          i = i + n
        end
      end
    end
  end,
})
local CLOSE = 700
W.condition("point_blank", {
  fits = plain,
  start = function()
    local _, _, _, front = K.middle("allied")
    local _, _, theirs = K.middle("axis")
    if not front or not theirs then return end
    local dx = max(0, theirs - front - CLOSE)
    for _, s in ipairs(men_of("axis")) do
      local x, y = K.free(s.x - dx, s.y)
      K.put(s, x, y)
    end
    for _, v in ipairs(player.deployedVehicles) do
      if v.faction == "axis" and v.x < 20000 then
        v.x, v.targetx = v.x - dx, v.x - dx
        if v.wh and v.wh.post then v.wh.post.x = v.wh.post.x - dx end
      end
    end
  end,
})

-- A long column on the road. It sees nobody until somebody shoots or stands in front of it, and then needs time to form up.
local REACTS, MEETS = 8, 420
local function found(c) c.found = c.found or W.now() end
W.condition("broken_column", {
  fits = plain,
  plan = function(forces)
    local n = #forces.axis
    for i, e in ipairs(forces.axis) do
      e.from, e.at, e.reserve = { "road", 0.42 + 0.5 * (i - 1) / n, 0.42 + 0.5 * i / n }, nil, nil
    end
  end,
  start = function() for _, group in ipairs(G.all("axis")) do K.sleep(group) end end,
  tick = function(c)
    if c.over then return end
    if c.found and W.now() - c.found >= REACTS then
      c.over = true
      for _, group in ipairs(G.all("axis")) do K.wake(group) end
      return
    end
    for _, group in ipairs(G.all("axis")) do
      local x, y = G.centre(group)
      if x and not c.found then
        A.near(x, y, MEETS, function() found(c) return true end, "allied")
        if not group.order then K.order(group, { x = max(900, x - 2500), y = K.place("road").y, shape = "column" }) end
      end
    end
  end,
  on_soldier_fired = found, on_explosion = found,
})
W.condition("leader_missing", {
  every = 0.5,
  start = function(c)
    local s = K.leader("allied")
    if not s then return end
    local group, at = G.of(s), K.place("objective_b")
    local x, y = K.free(at.x, at.y)
    c.id, c.group = s.id, group.id
    if #group.members > 1 then
      G.leave(s)
      G.make("allied", "solo", s)
    end
    K.put(s, x, y)
    s.health = max(25, floor(s.maxHealth * 0.35))
    K.keep(G.of(s))
    K.tell(s.name .. " is alone in the middle of the map")
  end,
  tick = function(c)
    local s = c.id and not c.back and A.by_id(c.id)
    if not s or not A.fit(s) then return end
    local met = false
    A.near(s.x, s.y, 130, function(o) met = o ~= s return met end, "allied")
    if not met then return end
    c.back = true
    G.of(s).still = nil
    local group = G.get(c.group)
    if group and G.of(s) ~= group then
      G.join(group, s)
      G.lead(group, s)
    end
    K.tell("You have reached " .. s.name)
  end,
  sky = function(c)
    local s = c.id and not c.back and A.by_id(c.id)
    if not s or not A.fit(s) then return end
    local g = love.graphics
    g.setLineWidth(3)
    g.setColor(1, 0.85, 0.35, 0.6 + 0.4 * math.sin(W.now() * 4))
    g.circle("line", s.x, s.y, 32)
    g.setFont(QM.UI.font(16))
    g.printf(s.name, s.x - 100, s.y - 58, 200, "center")
  end,
})
-- Their guns stand behind what they have dug, and look down the ways in.
W.condition("all_night_to_dig", {
  fits = function(spec) return plain(spec) or side_of(spec) == "attack" end,
  plan = function(forces) no_reserves(forces.axis) end,
  start = function(c)
    local bags, roles = {}, W.armies[W.side("axis").army].roles
    for _, o in ipairs(QM.Map.objects({ placed = "condition:" .. W.id("all_night_to_dig") })) do
      if o.entry.qmObject == "sandBags" and o.entry.x < player.endLine then bags[#bags + 1] = o.entry end
    end
    c.guns = 0
    for _, group in ipairs(G.all("axis")) do
      local men = group.kind ~= "vehicle" and G.men(group) or {}
      local unit = men[1] and men[1].wh.unit
      if unit == roles.heavy or unit == roles.at then
        for _, s in ipairs(men) do
          local bag = bags[1] and table.remove(bags, K.rng(#bags))
          if bag then
            local x, y = K.free(bag.x + 38, bag.y)
            K.put(s, x, y, pi)
            c.guns = c.guns + 1
          end
        end
        K.keep(group)
      end
    end
  end,
})
-- Half of yours, asleep somewhere on the map until an enemy comes near or wakes them up.
local SCENTS = 380
W.condition("hibernating", {
  every = 0.5, fits = function() return Creatures ~= nil end,
  plan = function(forces)
    local _, rest = halves(forces.allied, 0.5)
    for _, e in ipairs(rest) do e.tag, e.reserve, e.at = "hibernating", nil, nil end
  end,
  start = function()
    for i, group in ipairs(K.tagged("hibernating")) do
      local x, y = K.spot(0.22 + 0.08 * (i % 5), 0.3 + 0.08 * (i % 5))
      for k, s in ipairs(G.men(group)) do
        local fx, fy = K.free(x + (k % 6 - 3) * 42, y + (floor(k / 6) - 1) * 42)
        K.put(s, fx, fy)
        if s.creature then Creatures.post(s, fx, fy, 40) end
      end
      K.sleep(group)
    end
  end,
  tick = function()
    for _, group in ipairs(K.tagged("hibernating")) do
      local x, y = G.centre(group)
      if x and group.sleeps then
        local near = false
        A.near(x, y, SCENTS, function() near = true return true end, "axis")
        if near then
          K.wake(group)
          for _, s in ipairs(G.men(group)) do if s.creature then Creatures.post(s) end end
        else
          for _, s in ipairs(G.men(group)) do
            if s.creature then
              Creatures.mood(s, "asleep", 2)
              Creatures.freeze(s, 0.9)
            end
          end
        end
      end
    end
  end,
  hurt = function(_, s)
    local group = s.faction == "allied" and s.wh and G.of(s)
    if group and group.sleeps then K.wake(group) end
  end,
})

-- How they are. ---------------------------------------------------------------------------------------------------------
local TIRED = 120
local tired = K.no_run(0)
local slow = tired.hold
tired.hold = function(c, s) if W.now() < TIRED then return slow(c, s) end end
tired.start = function() for _, side in ipairs(K.SIDES) do for _, s in ipairs(A.all(side)) do s.morale, s.momentum = s.maxMorale / 2, (s.momentum or 0) / 2 end end end
W.condition("worn_out", tired)
-- Every third of the line has never been in a battle.
W.condition("green_replacements", {
  start = function(c)
    local line, n = W.armies[W.side("allied").army].roles.line, 0
    c.green = 0
    for _, s in ipairs(A.all("allied")) do
      local unit = A.unit(s)
      if unit.id == line or s.wh.roster == nil and unit.cost and unit.cost <= W.units[line].cost + 3 and G.of(s) and #G.of(s).members >= 5 and G.of(s).leader ~= s.id then
        n = n + 1
        if n % 3 == 0 then
          s.skill, s.wh.level, s.wh.kills = s.skill * 0.7, 1, 0
          s.maxMorale = s.maxMorale * 0.7
          s.morale, c.green = s.maxMorale, c.green + 1
        end
      end
    end
  end,
})

-- What events and sites of a campaign bring. The briefing's page does the first two, so there is nothing of them elsewhere.
local function briefed(spec) return spec.mode == "campaign" end
W.condition("no_briefing", { fits = briefed })
W.condition("wrong_map", { fits = briefed })
W.condition("big_breakfast", {})
local HUNGRY = 1.25                    -- how much harder a hungry one hits
W.condition("no_breakfast", { hurt = function(_, _, amount, source)
  local by = source.by
  if by and by.wh and by.faction == "allied" and by.wh.army == "orks" then return amount * HUNGRY end
end })
local itch = W.orks.itch_times
function W.orks.itch_times(group, ...)
  local eaten = group.side ~= "allied" and 1 or W.conditions.state("big_breakfast") and 0.5 or W.conditions.state("no_breakfast") and 2 or 1
  return itch(group, ...) * eaten
end
-- On either side, whoever gives Orders.
W.condition("the_signal_is_loud", {})
local reach = W.guard.reach
function W.guard.reach(s) return reach(s) * (W.conditions.state("the_signal_is_loud") and 0.5 or 1) end

-- Trenches with wire in front of them, where he wants them. The enemy waits until they are dug.
local DIGS = 40
W.condition("sappers_forward", {
  start = function() for _, group in ipairs(G.all("axis")) do K.keep(group, DIGS) end end,
})
K.button("sappers_forward", {
  label = "TRENCH AND WIRE", text = "Puts a line of trenches with wire in front of it where you click. You have three of them, and the enemy comes after 40 seconds.",
  spot = 200, seconds = DIGS, times = 3,
  where = function(c)
    local x, y = K.middle("allied")
    return (x or 900) + 450, (y or QM.Camera.height() / 2) + ((c.pressed or 0) - 1) * 420
  end,
  run = function(c, x, y)
    c.works = c.works or 0
    for i = -1, 1 do
      if QM.Map.place("trench", x, K.on_map(y + i * 120), { side = "allied", id = W.id("sappers") }) then c.works = c.works + 1 end
      QM.Map.place("barbWire", x + 120, K.on_map(y + i * 120), { side = "allied", id = W.id("sappers") })
    end
  end,
})
