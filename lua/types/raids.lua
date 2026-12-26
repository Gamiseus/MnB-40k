-- The types of battle under Raids. "You" in the design is the side whose task it is, m.side here, and it can be either.
local W = MnB40k

-- The numbers. strength: how many times its points the machine brings when the task is its own, and when it is the player's.
-- Minutes are those of a battle of 600 points, and a smaller one has less time (m.minutes). Shares are of the force that is there.
local T = {
  retrieve = { strength = { 1, 1 }, search = 6, slower = 45 },
  sabotage = { strength = { 1, 0.8 }, minutes = 14, need = 4, health = 220, near = 900, every = 0.6, parties = 3, held = { 0.25, 0.15, 0.15 } },
  demolition = { strength = { 1.1, 0.9 }, minutes = 14, plant = 6, remove = 6, fuse = 1.6, need = 2, held = { 0.45, 0.25, 0.3 } },
  seal = { strength = { 1.1, 0.3 }, minutes = 15, close = 7, every = 140, party = 5, least = 0.2, held = { 0.4, 0.3, 0.3 } },
  rescue = { strength = { 1, 0.8 }, minutes = 12, prisoners = 10, free = 8, need = 0.6, held = { 0.25, 0.25, 0.5 } },
  scavenge = { strength = { 1, 1 }, minutes = 12, need = 4 },
  power_struggle = { strength = { 1, 1 }, minutes = 6, need = 2, take = 10, shut = 2, light = 620, reach = 520, turret = 5 },
  reconnaissance = { strength = { 0.6, 0.9 }, minutes = 14, near = 260, look = 4, back = 0.25, held = { 0.25, 0.25, 0.25, 0.25 } },
}

-- Spots on the map, { how far along it, how far down it from 0 to 1 }, moved to where nothing stands. room: how wide a thing it is for.
local function spots(m, list, room)
  local out = {}
  for i, p in ipairs(list) do
    local x, y = m.free(m.along(m.side, p[1]), QM.Camera.height() * p[2], room)
    if room then m.clear(x - room, y - room * 0.8, x + room, y + room * 0.8) end          -- a field of grain has no free spot
    out[i] = { x = x, y = y }
  end
  return out
end
-- Things that lie at spots, for a type's draw: pictures by their place in the list, or one for all of them.
local function lie(m, list, pictures, burnt)
  for i, p in ipairs(list) do
    if not (p.done and burnt == false) then m.picture(p.done and burnt or type(pictures) == "table" and pictures[i] or pictures, p.x, p.y) end
  end
end
local function deadline(m, text, wins)
  return m.add("survive", { id = "time", side = m.foe, seconds = m.minutes(m.tune.minutes) + 60 * m.mod("time", m.side), least = 0, text = text, wins = wins })
end

-- Retrieve. Five places where it can be, and only one of them is right: one of the three halfway, or it would be home before the other
-- side has met anybody. Whoever searches one, both sides know what was there. The case is heavy, so he can be caught.
QM.Buffs.define(W.id("heavy_case"), { name = "Carrying the find", move_bonus = -T.retrieve.slower, time = 1.2, stack = false })
W.battle_type("retrieve", {
  tune = T.retrieve, strength = T.retrieve.strength,
  setup = function(m)
    local at = spots(m, { { 0.35, 0.2 }, { 0.5, 0.82 }, { 0.5, 0.5 }, { 0.5, 0.18 }, { 0.65, 0.8 } }, 80)
    m.own.at, m.own.right = at, 1 + W.rng("missions")(3)
    for _, side in ipairs({ m.side, m.foe }) do
      local list = {}
      for i, p in ipairs(at) do list[i] = { x = p.x, y = p.y, up = 90, name = "It may be here" } end
      m.add("work", { id = "search_" .. side, side = side, spots = list, need = false, seconds = m.tune.search, text = { "Search the marked places before the enemy does. What you are looking for is in one of them.", false } })
    end
  end,
  draw = function(m) lie(m, m.own.at, "food_stores") end,
  tick = function(m)
    local find = m.item("find")
    local s = find and find.by and W.army.by_id(find.by)
    if s then QM.Buffs.give(s, W.id("heavy_case")) end
  end,
  worked = function(m, t, i)
    local other = m.task("search_" .. W.other(t.side))
    other.spots[i].done = true
    if i ~= m.own.right then return t.side == "allied" and m.say("There is nothing here") end
    m.close(t, "done")
    m.close(other, "done")
    m.add_item({ id = "find", name = "The find", picture = "order_case", x = m.own.at[i].x, y = m.own.at[i].y })
    for _, side in ipairs({ m.side, m.foe }) do
      m.add("carry", {
        id = "carry_" .. side, side = side, items = { "find" }, place = "edge", name = "Your edge of the map",
        text = { "Carry it off your own edge of the map before the enemy carries it off his. It's heavy, so whoever has it is slow.", false },
        wins = { "You have got what you came for.", "The enemy has got what you came for." },
      })
    end
  end,
})

-- Sabotage. A part of the defenders waits, and comes to whichever target somebody is close to.
local TARGETS = { { 0.25, 0.22 }, { 0.3, 0.78 }, { 0.5, 0.2 }, { 0.5, 0.8 }, { 0.72, 0.22 }, { 0.75, 0.78 } }
local STOCK = { { "Fuel tank", "wh_map_fuel_tank", "wh_map_fuel_tank_burst", 6, 2.6 }, { "Supply dump", "wh_map_food_stores", "wh_map_food_stores_burnt", 6 } }
W.battle_type("sabotage", {
  tune = T.sabotage, strength = T.sabotage.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local h, parts = o.tune.held, {}
    for i, name in ipairs({ "second", "first", "third" }) do parts[i] = { h[i], from = o.name(o.side, name) } end
    local left = (1 - h[1] - h[2] - h[3]) / o.tune.parties
    for i = 1, o.tune.parties do parts[#parts + 1] = { left, call = "party" .. i } end
    o.share(list, parts)
  end,
  setup = function(m)
    local ids = {}
    for i, p in ipairs(spots(m, TARGETS, 110)) do
      local what = STOCK[i % 2 + 1]
      ids[i] = "target" .. i
      m.add_thing({ id = ids[i], name = what[1], side = m.foe, x = p.x, y = p.y, r = 130, health = m.tune.health, up = 115,
        image = what[2], destroyed = what[3], size = what[4], wreck = what[5], cover = { shape = "box", value = 50, width = 170, length = 170 } })
    end
    m.add("destroy", {
      id = "targets", things = ids, need = m.tune.need,
      text = { "Destroy four of the six targets, in any order. Blasts are quickest, but anyone who stands at one undisturbed can do it.", "Don't let them destroy four of your six stores. Your reserves go to whichever one they are heading for." },
      wins = { "Four of the targets are destroyed.", "The enemy has destroyed four of your stores." },
    })
    deadline(m, { "Hold out until more of your army is here.", "Be done before the rest of their army is here." },
      { "The rest of your army is here, and most of your stores are safe.", "The rest of their army is here, and you weren't done." })
    m.own.party, m.own.next = 1, 0
  end,
  tick = function(m)
    local own, best, least = m.own, nil, m.tune.near
    m.count("destroyed", m.task("targets").got)
    for _, id in ipairs(m.task("targets").things) do
      local t = m.thing(id)
      if not t.gone then W.army.near(t.x, t.y, least, function(_, d) if d < least then best, least = t, d end end, m.side) end
    end
    own.hot = best and best.id or nil
    if not best or own.party > m.tune.parties or W.now() < own.next then return end
    local s = m.share_of(m.side, best.x)
    local n = m.call(m.foe, "party" .. own.party, m.flank(m.side, best.y < QM.Camera.height() / 2 and "north" or "south", math.min(0.9, s + 0.12), math.min(0.99, s + 0.22)))
    own.party, own.next = own.party + 1, W.now() + m.minutes(m.tune.every)
    if n > 0 then m.say(m.side == "allied" and "The enemy is sending troops to the one you are heading for" or "Your reserves are on the way to the one in danger") end
  end,
  goals = function(m, side, goal)
    local t = side == m.foe and m.own.hot and m.thing(m.own.hot)
    if t then goal({ id = "thing:" .. t.id, x = t.x, y = t.y, r = 200, act = "stand", weight = 5 }) end
  end,
})

-- Demolition. Three charges. Each burns down by itself, unless somebody takes it away.
local function boom(p)
  createExplosion(W.id("card_basilisk"), p.x, p.y)
  QM.Map.place("decal", p.x, p.y, { image = "deepCrater" })
  QM.Fire.start(p.x, p.y, { size = 7, time = 60 })
end
W.battle_type("demolition", {
  tune = T.demolition, strength = T.demolition.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local h = o.tune.held
    o.share(list, { { h[1], from = o.name(o.side, "second") }, { h[2], from = o.name(o.side, "third") }, { h[3], call = "planted" } })
  end,
  setup = function(m)
    local at = m.place(m.side, "second")
    local list = {}
    for i, d in ipairs({ { -330, -60 }, { 0, 90 }, { 330, -60 } }) do
      local x, y = m.free(at.x + d[1], at.y + d[2])
      list[i] = { x = x, y = y, name = "Set a charge" }
    end
    m.add("work", {      -- without spots: a charge that goes off counts for it
      id = "blast", spots = {}, seconds = 1, need = m.tune.need,
      text = { "Set charges, and guard them until two have gone off.", "They want to blow this place up. Don't let two of their charges go off." },
      wins = { "The place is gone.", "The enemy has blown the place up." },
    })
    m.add("work", { id = "plant", spots = list, need = false, seconds = m.tune.plant, text = { "Stay at a marked place to set a charge there.", false } })
    m.add("work", { id = "remove", side = m.foe, spots = {}, need = false, seconds = m.tune.remove, text = { false, false } })
    deadline(m, { "Hold out until they give up.", "Be done before the rest of their army is here." },
      { "They have given up, and the place still stands.", "The rest of their army is here, and the place still stands." })
  end,
  worked = function(m, t, i)
    local plant, remove = m.task("plant"), m.task("remove")
    local p = t.spots[i]
    if t == plant then
      table.insert(remove.spots, { x = p.x, y = p.y, name = "Charge", place = i, at = W.now() + m.minutes(m.tune.fuse) })
      if not m.own.known then
        m.own.known = true
        remove.text = { "Stay at a charge to take it away.", "The enemy can take a charge away. Keep him off." }
        m.call(m.foe, "planted")
      end
      m.say(t.side == "allied" and "The charge is set" or "They have set a charge")
    elseif t == remove then
      plant.spots[p.place].done, plant.spots[p.place].got = nil, nil
      m.say(t.side == "allied" and "The charge is out" or "They have taken a charge away")
    end
  end,
  tick = function(m)
    for _, p in ipairs(m.task("remove").spots) do
      if not p.done then
        local left = math.max(0, math.ceil(p.at - W.now()))
        p.name = ("Charge, %d:%02d"):format(math.floor(left / 60), left % 60)
        if left == 0 then
          p.done, m.task("blast").got = true, m.task("blast").got + 1
          boom(p)
        end
      end
    end
  end,
  draw = function(m) lie(m, m.task("remove").spots, "blasting_charge", false) end,
})

-- Seal. More of them come out of every tunnel that is still open.
W.battle_type("seal", {
  tune = T.seal, strength = T.seal.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local h = o.tune.held
    o.share(list, { { h[1], from = o.name(o.side, "second") }, { h[2], from = o.name(o.side, "third") }, { h[3], from = o.name(o.side, "first") } })
  end,
  setup = function(m)
    local list = spots(m, { { 0.32, 0.25 }, { 0.42, 0.78 }, { 0.55, 0.45 }, { 0.68, 0.2 }, { 0.76, 0.75 } }, 60)
    m.own.next = {}
    for i, p in ipairs(list) do p.name, m.own.next[i] = "Tunnel", W.now() + m.tune.every * i / #list end
    m.add("work", {
      id = "tunnels", spots = list, seconds = m.tune.close,
      text = { "Close all five tunnels. Somebody has to stay at each for a while, with no enemy near. Until then more of them keep coming out.", "Don't let them close all five of your tunnels. More of your people come out of every one that is open." },
      wins = { "The last tunnel is closed.", "The enemy has closed your last tunnel." },
    })
    deadline(m, { "Keep a tunnel open until they give up.", "Be done before there are too many of them." }, { "There is still a tunnel open.", "There are too many of them, and there is still a tunnel open." })
    m.add("survive", { id = "enough", least = math.max(1, math.floor(m.brought(m.side) * m.tune.least)), text = { false, false },
      loses = { "Too few of them are left to close anything.", "You have too few people left to close the tunnels." } })
  end,
  worked = function(m, t, i)
    QM.Map.place("decal", t.spots[i].x, t.spots[i].y, { image = "deepCrater" })
    m.say(m.side == "allied" and "The tunnel is closed" or "They have closed a tunnel")
  end,
  tick = function(m)
    local t = m.task("tunnels")
    m.count("closed", t.got)
    for i, p in ipairs(t.spots) do
      if not p.done and W.now() >= m.own.next[i] then
        m.own.next[i] = W.now() + m.tune.every
        local n = m.party(m.tune.party)
        if W.battle.room(m.foe) >= n then m.put(m.foe, { { W.armies[W.side(m.foe).army].roles.line, n } }, p.x + (m.side == "allied" and 60 or -60), p.y) end
      end
    end
  end,
  draw = function(m)
    local g = love.graphics
    for _, p in ipairs(m.task("tunnels").spots) do
      if not p.done then
        for i = 1, 11 do
          local a = i * 0.571
          g.setColor(0.3, 0.25, 0.18)
          g.circle("fill", p.x + math.cos(a) * 47, p.y + math.sin(a) * 34, 13 + i % 3 * 3)
        end
        g.setColor(0.16, 0.12, 0.09)
        g.ellipse("fill", p.x, p.y, 44, 31)
        g.setColor(0.03, 0.02, 0.02)
        g.ellipse("fill", p.x + 3, p.y + 4, 34, 22)
      end
    end
  end,
})

-- Rescue. Whoever is freed can't fight, and has to be led all the way home.
W.battle_type("rescue", {
  tune = T.rescue, strength = T.rescue.strength,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local h = o.tune.held
    o.share(list, { { h[1], from = o.name(o.side, "first") }, { h[2], from = o.name(o.side, "second") }, { h[3], from = o.name(o.side, "third") } })
  end,
  setup = function(m)
    local pack, tune = W.armies[W.side(m.side).army], m.tune
    local units = { { pack.roles.line, tune.prisoners } }
    if pack.control == "synapse" then table.insert(units, 1, { pack.roles.leader, 1 }) end      -- without one they hear nobody
    local at = m.place(m.side, "third")
    local x, y = m.free(at.x, at.y, 60)
    m.add("rescue", {
      id = "prisoners", x = x, y = y, units = units, need = math.ceil(tune.prisoners * tune.need), seconds = tune.free, place = "edge", leaves = true, name = "Your edge of the map", them = "Prisoners",
      text = { "Free the prisoners and get at least six of them off your own edge of the map. They can't fight.", "Don't let them get six of your prisoners off their edge of the map." },
      wins = { "The prisoners are safe.", "The enemy got the prisoners out." },
      loses = { "Too few of the prisoners are left.", "Too few of the prisoners are left." },
    })
    deadline(m, { "Hold out until the prisoners are moved.", "Be gone before the prisoners are moved." }, { "The prisoners have been moved, and you still have them.", "The prisoners have been moved somewhere else." })
  end,
  draw = function(m)
    local t = m.task("prisoners")
    m.picture("pen", t.x, t.y, 0, 1.15)
  end,
  freed = function(m)
    for _, id in ipairs(m.task("prisoners").who) do
      local s = W.army.by_id(id)
      W.groups.of(s).name = "Prisoners"
    end
    m.say(m.side == "allied" and "They are free. Get them home" or "They have freed the prisoners")
  end,
  tick = function(m) m.count("rescued", m.task("prisoners").got) end,
})

-- Scavenge. Seven crates, so four are more than the other side can have. When time is up, whoever has more has won.
W.battle_type("scavenge", {
  tune = T.scavenge, strength = T.scavenge.strength, at_once = true,
  setup = function(m)
    local ids = {}
    for i, p in ipairs(spots(m, { { 0.5, 0.5 }, { 0.5, 0.2 }, { 0.5, 0.8 }, { 0.43, 0.25 }, { 0.57, 0.75 }, { 0.43, 0.75 }, { 0.57, 0.25 } })) do
      ids[i] = "crate" .. i
      m.add_item({ id = ids[i], name = "Crate " .. i, x = p.x, y = p.y })
    end
    for _, side in ipairs({ m.side, m.foe }) do
      m.add("carry", {
        id = "loot_" .. side, side = side, items = ids, need = m.tune.need, place = "edge", name = "Your edge of the map",
        text = { "Carry off more crates than the enemy, over your own edge of the map. Four of the seven are enough.", "The enemy is after the same crates." },
        wins = { "You have carried off more crates than the enemy.", "The enemy has carried off more crates than you." },
      })
    end
    m.add("survive", { id = "time", seconds = m.minutes(m.tune.minutes), least = 0, text = { "When this has run out, whoever has more crates wins.", "When this has run out, whoever has more crates wins." } })
  end,
  tick = function(m)
    local mine, theirs = m.task("loot_" .. m.side).got, m.task("loot_" .. m.foe).got
    m.count("crates", m.task("loot_allied").got)
    -- As long as both have the same it goes on.
    if m.task("time").state == "done" and mine ~= theirs then
      m.over(mine > theirs and m.side or m.foe, { "You have carried off more crates than the enemy.", "The enemy has carried off more crates than you." })
    end
  end,
})

-- Power Struggle. What the generators do for whoever runs two of them: his lamps show who comes near, the doors to his own are shut,
-- so they take twice as long to take, and the turret at each of them shoots at the other side.
local GENERATORS = { "first", "second", "third" }
local function runs(m, side)
  local n = 0
  for _, id in ipairs(GENERATORS) do if m.zone(id).owner == side then n = n + 1 end end
  return n >= m.tune.need
end
local fired = {}                       -- the last shot of each turret: x, y, when. Only for the picture
W.battle_type("power_struggle", {
  tune = T.power_struggle, strength = T.power_struggle.strength,
  setup = function(m)
    for i, id in ipairs(GENERATORS) do m.add_zone({ id = id, name = "Generator " .. i, at = id, take = m.tune.take, up = 135 }) end
    for _, side in ipairs({ m.side, m.foe }) do
      m.add("hold", {
        id = "power_" .. side, side = side, zones = GENERATORS, need = m.tune.need, seconds = m.minutes(m.tune.minutes),
        text = { "Run two of the three generators. The lamps, doors and turrets then work for you, and the time you have had them adds up.", "The enemy wins if he runs two of them for as long." },
        wins = { "The power stays on for you.", "The power stays on for the enemy." },
      })
    end
  end,
  zone = function(m)
    for _, side in ipairs({ "allied", "axis" }) do
      local on = runs(m, side)
      if on and m.own.power ~= side then
        m.own.power = side
        m.say(side == "allied" and "The lamps, doors and turrets work for you" or "The lamps, doors and turrets work for the enemy")
      elseif not on and m.own.power == side then m.own.power = nil end
    end
    for _, id in ipairs(GENERATORS) do
      local z = m.zone(id)
      local shut = m.own.power and z.owner == m.own.power
      z.take, z.note = m.tune.take * (shut and m.tune.shut or 1), shut and "doors shut" or nil
    end
  end,
  tick = function(m)
    local side = m.own.power
    if not side then return end
    for i, id in ipairs(GENERATORS) do
      local z, best, least = m.zone(id), nil, m.tune.reach
      if z.owner == side then
        W.army.near(z.x, z.y, m.tune.light, function(s, d)
          s.flagged = math.max(s.flagged, 1.5)
          if d < least then best, least = s, d end
        end, W.other(side))
        if best then
          fired[i] = { x = best.x, y = best.y, at = W.now() }
          local sound = _G.hmgSnap2:clone()
          sound:setVolume(gunScale(z) * 0.6)
          sound:play()
          W.army.hurt(best, m.tune.turret, { kind = "shot", x = z.x, y = z.y })
        end
      end
    end
  end,
  draw = function(m)
    local g = love.graphics
    for i, id in ipairs(GENERATORS) do
      local z, shot = m.zone(id), fired[i]
      local on = m.own.power and z.owner == m.own.power
      local new = shot and on and W.now() - shot.at < 0.12 and W.now() >= shot.at
      if on then
        local mine = z.owner == "allied"
        g.setColor(mine and 0.45 or 1, mine and 0.78 or 0.62, mine and 1 or 0.25, 0.1)
        g.circle("fill", z.x, z.y, m.tune.light)
      end
      -- The turret beside its generator.
      local x = z.x + 95
      local a = shot and math.atan2(shot.y - z.y, shot.x - x) or 0
      if new then
        g.setColor(1, 0.9, 0.5, 0.9)
        g.setLineWidth(2)
        g.line(x + math.cos(a) * 55, z.y + math.sin(a) * 55, shot.x, shot.y)
      end
      m.picture("generator", z.x - 15, z.y)
      m.picture("turret_foot", x, z.y)
      m.picture("turret_guns", x, z.y, a)
      if on then g.setColor(0.4, 1, 0.45) else g.setColor(0.55, 0.12, 0.08) end
      g.circle("fill", z.x - 15, z.y, 9)
    end
  end,
})

-- Reconnaissance. A look from a distance is enough, whoever stands there.
local SEEN = { "gun_pit", "food_stores", "vox_mast", "camp_tents", "command_post" }
W.battle_type("reconnaissance", {
  tune = T.reconnaissance, strength = T.reconnaissance.strength, night = true,
  deal = function(o, side, list)
    if side ~= o.foe then return end
    local h = o.tune.held
    o.share(list, { { h[1], from = o.name(o.side, "second") }, { h[2], from = o.name(o.side, "third") }, { h[3], from = o.name(o.side, "first") }, { h[4], call = "alarm" } })
  end,
  setup = function(m)
    local list, names = spots(m, { { 0.3, 0.22 }, { 0.42, 0.8 }, { 0.6, 0.2 }, { 0.68, 0.78 }, { 0.85, 0.5 } }, 90), { "Their guns", "Their stores", "Their vox mast", "Their camp", "Their headquarters" }
    for i, p in ipairs(list) do p.name, p.up = names[i], 110 end
    m.add("sneak", { id = "unseen", tracks = true, text = { "Nobody has to know that you were here. Stay out of their sight, and don't shoot.", false } })
    m.add("work", {
      id = "look", spots = list, r = m.tune.near, open = true, seconds = m.tune.look,
      text = { "Have a look at five things. From the edge of each circle is near enough.", "Their scouts want to see five things here. Don't let them." },
    })
    m.add("survive", {
      id = "scouts", least = math.max(1, math.ceil(m.brought(m.side) * m.tune.back)), text = { false, false },
      loses = { "Too few of their scouts are left to bring anything home.", "Too few of your scouts are left to bring anything home." },
    })
    deadline(m, { "Keep them from it until it gets light.", "Be back before it gets light." }, { "It is light, and they know nothing.", "It got light before you were back." })
  end,
  draw = function(m)
    local list = m.task("look").spots
    lie(m, list, SEEN)
    m.picture("field_gun", list[1].x + (m.side == "allied" and -20 or 20), list[1].y, m.side == "allied" and math.pi or 0)
  end,
  tick = function(m)
    m.count("found", m.task("look").got)
    if m.unaware(m.foe) then m.patrol(m.foe) end
  end,
  done = function(m, t)
    if t.id ~= "look" then return end
    m.close(m.task("scouts"), "done")
    m.say(m.side == "allied" and "You have seen it all. Now get back" or "They have seen it all. Don't let them get back")
    m.add("reach", {
      id = "back", place = "edge", leaves = true, need = math.max(1, math.ceil(m.brought(m.side) * m.tune.back)), name = "Your lines",
      text = { "Get a quarter of your force back to your own edge of the map.", "Don't let a quarter of them get back to their own edge of the map." },
      wins = { "You know what is there.", "The enemy knows what you have here." },
      loses = { "Too few of their scouts got back.", "Too few of your scouts got back." },
    })
  end,
  failed = function(m, t)
    if t.id ~= "unseen" then return end
    m.say(m.side == "allied" and "They have found you" or "There are scouts about")
    m.call(m.foe, "alarm")
  end,
})
