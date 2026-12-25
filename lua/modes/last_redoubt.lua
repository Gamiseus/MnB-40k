-- Last Redoubt: a command post, three relays that pay, and waves in blocks of five with a leader at the end of each.
-- Its numbers are in redoubt_rules.lua, the offers after each block in dispatch.lua, its page in pages/last_redoubt.lua.
--
-- W.store("last_redoubt") = { page = what is picked, books = { [army] = { stores, survivors, runs, best } } }. What a battle remembers is m.own:
--   start, phase ("capture", "break" or "wave"), till, wave, since, block, waves (survived), relays (that pay), built = what was built,
--   leader (of this wave), mods = { ["7"] = what is different in wave 7 }, fx = { [name] = the last wave it lasts for }
local W = MnB40k
local A, G, B = W.army, W.groups, W.battle
local R = require("mud_and_blood_40000/modes/redoubt_rules")
local Panel = require("mud_and_blood_40000/modes/panel")
local M = { rules = R }
local OWNER = W.id("last_redoubt")
local TYPE = "last_redoubt"
local cos, floor, max, min, pi, sin, sqrt = math.cos, math.floor, math.max, math.min, math.pi, math.sin, math.sqrt
local T = R.T

-- The numbers of the field, in pixels.
local F = {
  post = { share = 0.03, r = 190 }, relay = { r = 130, at = { { 0.3, 0.2 }, { 0.42, 0.5 }, { 0.3, 0.8 } } },     -- how far along the map, and down it
  comes = 2700, wide = 260,                      -- how far beyond the relays a wave appears
  flank = { 350, 850 },                          -- and one from the side
  last = 5,                                      -- so many who are left of a wave are shown to the player
  guards = 0.1,                                  -- who stands at the post in Drop Zone, as a share of the battle's size
  near = 1100,                                   -- how far from the post or a relay of yours you can build
}
-- What can be built, by its kind: health, and the numbers of what it does.
local KINDS = {
  wire = { hp = 80 }, bags = { hp = 160 }, wall = { hp = 340 },
  gun = { hp = 260, reach = 560, every = 0.9, hits = 55, damage = { 12, 26 }, pen = 1 },
  tower = { hp = 220, sees = 900, reach = 420, every = 1.6, hits = 45, damage = { 6, 14 }, pen = 0 },
  fire = { hp = 200, r = 260, heals = 2 }, chimney = { hp = 260, r = 240, hurts = 2 }, pool = { hp = 320, every = 40, n = 3 },
}
M.KINDS = KINDS

local rng = W.rng("redoubt")
local function apart(a, x, y) return sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
local function run() return W.state.mission and W.state.mission.type == TYPE and W.missions.now() or nil end
M.run = run
local function pack(side) return W.armies[W.side(side).army] end
M.pack = pack
--- What a scenario, an order or an event says about this run, W.conditions.rules(): a value, or what its function gives. The keys are
--- in special.lua. One that fails is left out for the battle.
local function ruled(key, ...)
  local def, c = W.conditions.rules()
  local what = def and def[key]
  if type(what) ~= "function" then return what end
  local ok, answer = pcall(what, c, ...)
  if ok then return answer end
  W.log("error: %s of %s failed%s: %s", key, def.id, W.fails(def, key) and " and is left out for this battle" or "", answer)
end
M.ruled = ruled
--- Whether something of the dispatch still lasts in this wave.
function M.lasts(m, name) return (m.own.fx[name] or -1) >= m.own.wave end
--- What is different in a wave: a table to write into. factor, add (points), from, skipped, with = extra entries.
function M.mod(m, n)
  local key = tostring(n)
  m.own.mods[key] = m.own.mods[key] or {}
  return m.own.mods[key]
end
local function relays(m)
  local n = 0
  for i = 1, 3 do
    local z = m.zone("relay" .. i)
    if z and z.owner == "allied" and not z.dead then n = n + 1 end
  end
  return n
end
M.relays = relays
--- A spot at the post where somebody can stand.
function M.camp(m, far)
  local z, a = m.zone("post"), rng() * 2 * pi
  return m.free(z.x + cos(a) * (far or 90), z.y + sin(a) * (far or 90))
end

-- Waves. ----------------------------------------------------------------------------------------------------------------------------
local function front(m)
  local x = min(m.zone("post").x + 5200 * F.relay.at[2][1], m.along("allied", F.relay.at[2][1]))      -- where the relay in the middle would be
  for i = 1, 3 do if m.zone("relay" .. i) then x = max(x, m.zone("relay" .. i).x) end end
  return x
end
local function line_x(m) return min(player.endLine - 450, front(m) + F.comes) end
-- Where a wave comes on: in front, or beside the relays above or below.
local function box_of(m, way)
  local h = QM.Camera.height()
  if way == "front" then return { line_x(m) - F.wide, h * 0.15, line_x(m) + F.wide, h * 0.85 } end
  local x0, x1 = front(m) + F.flank[1], front(m) + F.flank[2]
  if way == "north" then return { x0, 30, x1, 330 } end
  return { x0, h - 330, x1, h - 30 }
end
M.box_of = box_of

local function without_vehicles()
  local out = {}
  for id in pairs(W.data("vehicles")) do out[id] = true end
  return out
end
local function build(army, origin, points, opts)
  local names = {}
  for name in pairs(W.armies[army].muster.templates) do names[#names + 1] = name end
  table.sort(names)
  local list = W.muster.build(army, origin, points, names[rng(#names)], rng, opts or {})
  -- Too few points for any group that the rules allow: a handful of the plainest ones.
  if W.muster.points(list, origin) < points * 0.55 then
    local p = W.armies[army]
    local left = points - W.muster.points(list, origin) - (p.control == "synapse" and 20 or 0)
    list[#list + 1] = { unit = p.roles.line, n = max(2, floor(left / W.units[p.roles.line].cost)), leader = p.control == "synapse" and p.roles.leader or nil }
  end
  return list
end
M.build_force = build
-- Those of an army on foot whose weapons get through armour.
local function heavies(army)
  local out = {}
  for id, u in pairs(W.units) do
    if u.army == army and u.cost and not u.monster and W.muster.stands(id, nil, 600) and W.muster.hurts_armour({ unit = id, n = 1 }) then out[#out + 1] = id end
  end
  table.sort(out)
  return out
end
-- One of the named commanders, or the leader of a block: his entry, and what he costs.
local function leader(m, n, origin)
  local army, all = W.side("axis").army, {}
  local own = W.armies[army]
  for id in pairs(own.commanders or {}) do all[#all + 1] = id end
  table.sort(all)
  if n >= T.commander and all[1] and not W.side("axis").commander then
    local id = all[rng(#all)]
    local def, name = own.commanders[id], W.data("commanders")[id].name
    W.side("axis").commander = id
    m.say(name .. " has come to finish this")
    -- A mob makes its boss into him by itself.
    if own.control == "mob" then return { unit = own.roles.line, n = 10, leader = own.roles.leader, boss = true }, 110 end
    return { unit = def.unit, n = def.n or 1, names = { name }, levels = { 3 }, commander = id, tag = "commander", boss = true }, (W.muster.item(def.unit).cost or 40) * (def.n or 1)
  end
  local list = own.redoubt.leaders
  local id = list[min(#list, R.block(n))]
  return { unit = id, n = 1, levels = { 3 }, boss = true }, W.units[id].cost or 45
end

--- The entries of a wave: { entries, way }.
function M.wave(m, n)
  local spec, own, mod = W.state.battle.spec, m.own, M.mod(m, n)
  local kind, axis = R.kind(n), W.side("axis")
  local points = R.points(n, spec.size, axis.level, (own.factor or 1) * (mod.factor or 1)) + (mod.add or 0)
  local opts = {}
  if n >= T.heavy then opts.vehicles = 1 + floor((n - T.heavy) / 10) else opts.without = without_vehicles() end
  local list = {}
  if kind.id == "leader" then
    local e, cost = leader(m, n)
    list[1], points = e, max(20, points - cost)
    if mod.guards then points = points * mod.guards end
    opts.favours = { W.armies[axis.army].roles.elite }
  elseif kind.id == "heavy" then
    local all = heavies(axis.army)
    opts.favours = { all[rng(#all)], all[rng(#all)] }
  end
  -- Another army that is after the same ground.
  if n >= T.second and rng() < T.joins then
    local others = {}
    for _, p in ipairs(W.modes.skirmish.armies()) do if p.id ~= axis.army then others[#others + 1] = p.id end end
    if others[1] then
      local army = others[rng(#others)]
      local from = W.modes.skirmish.of("origins", army)
      local origin = from[rng(#from)].id
      for _, e in ipairs(build(army, origin, points * T.share, { without = opts.without })) do
        e.origin = origin
        list[#list + 1] = e
      end
      points = points * (1 - T.share)
      mod.second = army
    end
  end
  for _, e in ipairs(build(axis.army, axis.origin, points, opts)) do list[#list + 1] = e end
  for _, e in ipairs(mod.with or {}) do list[#list + 1] = e end
  for _, e in ipairs(list) do e.wave = n end
  return list
end
--- Where a wave comes from. It is settled once, so that somebody may find it out before.
function M.way(m, n)
  local mod = M.mod(m, n)
  if not mod.way then mod.way = R.kind(n).id == "side" and (rng(2) == 1 and "north" or "south") or R.kind(n).id ~= "leader" and rng(4) == 1 and (rng(2) == 1 and "north" or "south") or "front" end
  return mod.way
end

-- The conditions of the run: one more with each block, and from the fourth on it takes the place of the oldest.
local function add_condition(m)
  local b = W.state.battle
  local have, spec = b.spec.conditions, { sides = b.spec.sides, map = b.spec.map, type = b.spec.type, size = b.spec.size, conditions = {} }
  for i = #have >= T.conditions and 2 or 1, #have do spec.conditions[#spec.conditions + 1] = have[i] end
  local list = {}
  for _, slot in ipairs(W.modes.skirmish.SLOTS) do
    if not W.modes.skirmish.condition(spec, slot) then
      for _, c in ipairs(W.modes.skirmish.conditions(spec, slot)) do if W.conditions.midway(c.id) and not (m.own.had or {})[c.id] then list[#list + 1] = c.id end end
    end
  end
  if not list[1] then return end
  local id = list[rng(#list)]
  spec.conditions[#spec.conditions + 1] = id
  m.own.had = m.own.had or {}
  m.own.had[id] = true
  b.spec.conditions = spec.conditions
  W.conditions.change(spec.conditions)
  local c = W.data("conditions")[id]
  m.own.news = { title = c.title, text = c.text, till = W.now() + 14 }
end
M.add_condition = add_condition

local function launch(m, n)
  local own, mod = m.own, M.mod(m, n)
  own.phase, own.wave, own.since, own.till, own.leader, own.reached = "wave", n, W.now(), nil, nil, nil
  own.relays_at = relays(m)
  if n > 1 and n % 5 == 1 and ruled("changes") ~= false then add_condition(m) end
  ruled("wave", m, n)
  if mod.skipped then own.brought = 0 return end
  local way = M.way(m, n)
  local list = M.wave(m, n)
  list = ruled("force", m, n, list) or list
  own.brought = W.muster.bodies(list)
  local box = box_of(m, way)
  if mod.half then
    -- The other half waits for the next wave.
    local later = {}
    for i = #list, 2, -2 do later[#later + 1] = table.remove(list, i) end
    local next_one = M.mod(m, n + 1)
    next_one.with = next_one.with or {}
    for _, e in ipairs(later) do table.insert(next_one.with, e) end
  end
  B.reinforce("axis", list, box)
  m.say(way == "front" and "Wave " .. n .. ": " .. R.kind(n).name:lower() or "Wave " .. n .. " comes from the " .. way)
  W.emit("redoubt_wave", n)
end
M.launch = launch

local function left_of(m)
  local n = 0
  for _, w in ipairs(W.state.battle.queue.axis) do n = n + W.muster.bodies({ w.entry }) end
  return n + m.fit("axis")
end
local function leader_gone(m)
  local own = m.own
  local s = own.leader and A.by_id(own.leader)
  return not s or s.dead ~= 0 or not A.fit(s) and not s.wh.ride, own.away
end
local function survived(m, beaten)
  local own = m.own
  own.waves = own.waves + 1 + (M.mod(m, own.wave).counts or 0)
  own.stock = nil
  m.count("redoubt", { waves = own.waves, start = own.start })
  if R.kind(own.wave).id == "leader" then
    own.factor = own.away and T.beaten.away or leader_gone(m) and T.beaten.dead or T.beaten.away
    if own.factor < 1 then m.say("Their leader is dead. The next waves will be smaller") else m.say("Their leader got away. The next waves will be larger") end
  end
  W.emit("redoubt_over", own.wave, beaten)
  own.phase, own.till = "break", W.now() + (beaten and R.of(own.start, "pause") or 0)
  local rules = W.conditions.rules()
  if own.wave % 5 == 0 then own.asks = not rules and { "stay", "offer" } or nil end
  ruled("over", m, own.wave)
  local last = ruled("waves", m)
  if last and own.waves >= last and ruled("ends") ~= false and not W.state.result then B.finish("win", ruled("won", m)) end
end
M.survived = survived

-- What is built. ------------------------------------------------------------------------------------------------------------------
local function name_of(b) return "redoubt_" .. b.id end
local function lay(b)
  local d = b.side == "axis" and -1 or 1
  Panel.uncover(name_of(b))
  if b.kind == "wire" then
    for i = -1, 1 do QM.Map.place("barbWire", b.x, b.y + i * 70, { side = b.side, id = W.id(name_of(b)) }) end
  elseif b.kind == "bags" then
    for i = -1, 1 do QM.Map.place("sandBags", b.x, b.y + i * 62, { cover = 65, side = b.side, id = W.id(name_of(b)) }) end
  elseif b.kind == "wall" then Panel.cover(name_of(b), b.x, b.y, { shape = "box", value = 65, width = 130, length = 190 }, b.side)
  elseif b.kind == "gun" then Panel.cover(name_of(b), b.x - d * 20, b.y, { shape = "round", value = 60, radius = 80 }, b.side)
  else Panel.cover(name_of(b), b.x, b.y, { shape = "round", value = 35, radius = 70 }, b.side) end
end
local function raise(m, kind, x, y, side, brings)
  local own = m.own
  own.last = (own.last or 0) + 1
  local b = { id = own.last, kind = kind, side = side or "allied", x = floor(x), y = floor(y), hp = KINDS[kind].hp, a = side == "axis" and pi or 0, wait = KINDS[kind].every or 0, brings = brings }
  own.built[#own.built + 1] = b
  lay(b)
  QM.Sounds.play("buildSound", 0.6)
  return b
end
M.raise = raise
--- Whether something can be built there, and why not.
function M.can_build(m, x, y)
  if y < 60 or y > QM.Camera.height() - 60 then return false, "It has to be on the map" end
  local near = false
  for _, z in ipairs(W.state.mission.zones) do if z.owner == "allied" and apart(z, x, y) <= F.near then near = true end end
  if not near then return false, "It's too far from your command post and your relays" end
  for _, b in ipairs(m.own.built) do if apart(b, x, y) < 80 then return false, "Something stands there already" end end
  local clear = true
  A.near(x, y, 260, function() clear = false return true end, "axis")
  if not clear then return false, "There are enemies too close to it" end
  return true
end
--- Builds the i-th thing of the player's army at a spot. False and why not.
function M.build(m, i, x, y)
  local what = pack("allied").redoubt.builds[i]
  local ok, why = M.can_build(m, x, y)
  if not ok then return false, why end
  if not W.cards.spend("allied", what.price) then return false, "You can't pay for it" end
  raise(m, what.kind, x, y, "allied", what.brings)
  return true
end
--- Everything that was built is as good as new, and so are the vehicles nearby.
function M.mend(m)
  for _, b in ipairs(m.own.built) do
    if b.side == "allied" then
      b.hp = KINDS[b.kind].hp
      lay(b)
    end
  end
  for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" and W.vehicles.unit(v) then W.vehicles.repair(v, v.maxHealth * 0.4) end end
end
local function eye(b) return { x = b.x, y = b.y, armor = 1, hawkEye = 0, faction = b.side, weapon = { tag = "" }, detectRange = 1000, onRock = 0 } end
local function shoots(b, k, dt)
  b.wait = b.wait - dt
  local best, least
  A.near(b.x, b.y, k.reach, function(s, d)
    if (not least or d < least) and (s.stealth or 0) < 100 and los3(eye(b), s) then best, least = s, d end
  end, W.other(b.side))
  if not best then return end
  b.a = math.atan2(best.y - b.y, best.x - b.x)
  if b.wait > 0 then return end
  b.wait = k.every
  local hit = rng(100) <= k.hits
  W.shots.shot("wh_heavy_bolter", b.x + cos(b.a) * 40, b.y + sin(b.a) * 40, best, hit)
  if hit then A.hurt(best, k.damage[1] + rng(k.damage[2] - k.damage[1]), { kind = "shot", pen = k.pen }) end
end
local calm = {}                        -- by soldier: his health when he was last looked at, so that nobody heals under fire
local WORKS = {
  gun = shoots,
  tower = function(b, k, dt)
    if b.side == "allied" then A.near(b.x, b.y, k.sees, function(s) s.flagged = max(s.flagged, 1.5) end, "axis") end
    shoots(b, k, dt)
  end,
  fire = function(b, k, dt)
    A.near(b.x, b.y, k.r, function(s)
      if calm[s] and s.health >= calm[s] and s.health < s.maxHealth then A.heal(s, k.heals * dt) end
      calm[s] = s.health
    end, b.side)
  end,
  chimney = function(b, k, dt)
    A.near(b.x, b.y, k.r, function(s)
      if s.faction == b.side then QM.Buffs.give(s, W.id("card_hidden")) else A.hurt(s, k.hurts * dt, { kind = "gas" }) end
    end)
  end,
  pool = function(b, k, dt)
    b.wait = b.wait - dt
    if b.wait > 0 or W.battle.room(b.side) < k.n + 4 then return end
    b.wait = k.every
    W.missions.put(b.side, { { b.brings, k.n } }, b.x + 50, b.y)
  end,
}
local function look_after(m, dt)
  local list = m.own.built
  for i = #list, 1, -1 do
    local b = list[i]
    local k = KINDS[b.kind]
    -- What a shell takes off the map is laid again until it is really broken.
    if not QM.Map.objects({ placed = W.id(name_of(b)) })[1] then
      b.hp = b.hp - 70
      if b.hp > 0 then lay(b) end
    end
    if b.kind ~= "wire" then b.hp = b.hp - W.conditions.kit.wear(b.x, b.y, dt, W.other(b.side)) end
    if b.heals then b.hp = min(k.hp, b.hp + b.heals * dt) end
    if b.hp <= 0 then
      Panel.uncover(name_of(b))
      table.remove(list, i)
      if b.kind ~= "wire" and b.kind ~= "bags" then QM.Fire.start(b.x, b.y, { size = 3, time = 12 }) end
    elseif WORKS[b.kind] then WORKS[b.kind](b, k, dt) end
  end
end
QM.Events.on("explosion", function(_, x, y)
  local m = type(x) == "number" and run()
  for _, b in ipairs(m and m.own.built or {}) do if apart(b, x, y) < 90 then b.hp = b.hp - 110 end end
end, OWNER)

-- Troops. -------------------------------------------------------------------------------------------------------------------------
--- What can be called in: { entry, name, price, text }, nine at most.
function M.troops()
  local side = W.side("allied")
  local p, out, seen = W.armies[side.army], {}, {}
  local function add(id, n)
    local rule = W.muster.rule(id)
    if seen[id] or not rule and not W.muster.is_vehicle(id) or #out == 9 then return end
    seen[id] = true
    local low, high = W.muster.size(id, side.origin)
    local e = { unit = id, n = max(low, min(high, n)), leader = rule and (rule.leader == "must" or rule.leader == "should") and rule.leaders and rule.leaders[1] or nil }
    if W.muster.is_vehicle(id) then e.n, e.leader = 1, nil end
    local u = W.muster.item(id)
    out[#out + 1] = {
      entry = e, price = R.price(W.muster.points({ e }, side.origin)), text = u.text or W.ui.abilities(u):match("^[^\n]*"),
      name = u.name .. (e.n > 1 and " (" .. e.n .. ")" or "") .. (e.leader and " with a leader" or ""),
    }
  end
  add(p.roles.line, 8)
  add(p.roles.heavy, 1)
  add(p.roles.at, 1)
  add(p.roles.support, 1)
  add(p.roles.elite, 4)
  add(p.roles.scout, 1)
  add(p.roles.leader, 1)
  for i = 1, 2 do add(p.muster.motor_pool[i], 1) end
  return out
end
--- Calls the i-th of them in. False and why not.
function M.call(i)
  local t = M.troops()[i]
  if not t then return false, "There is nobody like that" end
  if B.room("allied") < W.muster.bodies({ t.entry }) then return false, "There are too many people on the field already" end
  if not W.cards.spend("allied", t.price) then return false, "You can't pay for them" end
  B.reinforce("allied", { t.entry })
  return true
end

-- The battle. -----------------------------------------------------------------------------------------------------------------------
W.battle_type(TYPE, {
  setup = function(m)
    local spec, h = W.state.battle.spec, QM.Camera.height()
    local start = spec.data.start
    local rule, own = R.STARTS[start], m.own
    own.start, own.wave, own.waves, own.block, own.mods, own.fx, own.built, own.factor = start, 0, 0, 0, {}, {}, {}, 1
    local px, py = m.free(m.along("allied", F.post.share), h * (ruled("post_y") or 0.5), 60)
    m.add_zone({ id = "post", name = ruled("post") or "The command post", at = { x = px, y = py, r = F.post.r }, owner = not rule.capture and "allied" or nil, take = T.take.post })
    for i, at in ipairs(ruled("relays") ~= false and F.relay.at or {}) do
      -- On the longest maps they aren't further from the post than on the others.
      local x, y = m.free(min(px + 5200 * at[1], m.along("allied", at[1])), h * at[2], 50)
      m.add_zone({ id = "relay" .. i, name = (ruled("relay") or "Relay") .. " " .. i, at = { x = x, y = y, r = F.relay.r }, owner = not rule.capture and "allied" or nil, take = T.take.relay })
    end
    W.cards.rules("allied", { most = max(T.most, rule.stock or 0), times = rule.times or 1, debt = rule.debt or 0 })
    if rule.stock then W.cards.rules("allied", { n = rule.stock }) end
    if rule.stores then W.cards.rules("allied", { n = min(T.most, max(2, spec.data.stores or 0)) }) end
    W.side("allied").hand_most = 8
    if rule.capture then
      own.phase, own.till = "capture", W.now() + rule.capture
      B.reinforce("axis", build(W.side("axis").army, W.side("axis").origin, spec.size * F.guards, { without = without_vehicles() }), { px - 260, max(60, py - 260), px + 260, min(h - 60, py + 260) })
      m.add("hold", { id = "capture", zones = { "post" }, text = { "Capture the command post before the time is up.", false } })
    else M.dig_in(m) end
    -- The game needs somebody in its list of soldiers.
    if not player.deployedTroops[1] then
      local s = A.spawn(pack("axis").roles.line, "axis", 9000, 200)
      B.off(s)
    end
    m.count("redoubt", { waves = 0, start = start })
    ruled("setup", m)
  end,
  done = function(m, t)
    if t.id == "capture" then
      M.dig_in(m)
      m.say("The command post is yours")
    end
  end,
  failed = function(m, t) if t.id == "post" then M.finish(m, false, ruled("lost", m) or "The enemy held your command post for 20 seconds.") end end,
  -- The enemy comes back, and without troops you can still call some in as long as the post stands.
  gone = function() return false end,
  goals = function(m, side, goal)
    if side == "allied" then
      for _, z in ipairs(W.state.mission.zones) do
        local post = z.id == "post"
        if not z.dead then goal({ id = "zone:" .. z.id, x = z.x, y = z.y, r = z.r, act = z.owner == side and "stand" or "take", weight = post and ruled("held") ~= false and 2 or post and 0.3 or 1 }) end
      end
      return
    end
    if m.own.wave == 0 then return end
    for _, z in ipairs(W.state.mission.zones) do
      if z.owner == "allied" and not z.dead then
        goal({ id = "zone:" .. z.id, x = z.x, y = z.y, r = z.r, act = "take", weight = z.id == "post" and R.kind(m.own.wave).post or 1.5 })
      end
    end
  end,
  tick = function(m, dt)
    local own = m.own
    look_after(m, dt)
    if M.dispatch then M.dispatch.tick(m, dt) end
    if own.phase == "capture" then
      if W.now() >= own.till then M.finish(m, false, "You didn't capture the command post in time.") end
      return
    end
    local dry = M.lasts(m, "dry") and m.zone(own.dry).owner == "allied" and 1 or 0
    local pays = ruled("pays", m)
    W.cards.gain("allied", pays and pays / 60 * dt or R.pays(relays(m) - dry, own.start) * dt)
    if own.phase == "break" then
      if own.asks and own.asks[1] and not Panel.showing(own.asks[1]) then
        if m.machine("allied") then own.asks = nil
        elseif not Panel.open(own.asks[1]) then table.remove(own.asks, 1) end
        return
      end
      if W.now() >= own.till then launch(m, own.wave + 1) end
      return
    end
    local left = left_of(m)
    -- The last few can't hide, and a leader with nobody left goes home.
    if left <= F.last then for _, s in ipairs(A.all("axis")) do s.flagged = max(s.flagged, 2) end end
    M.lead_away(m, left)
    if left == 0 and W.now() - own.since > (M.mod(m, own.wave).skipped and 0 or 3) then survived(m, true)
    elseif W.now() - own.since >= R.of(own.start, "limit") then
      survived(m, false)
      launch(m, own.wave + 1)
    end
  end,
  draw = function(m) M.draw(m) end,
})

--- The run begins: the post is yours to lose, and the first wave is on its way.
function M.dig_in(m)
  local own = m.own
  own.phase, own.till = "break", W.now() + R.of(own.start, "first_pause")
  if ruled("held") ~= false then m.add("hold", { id = "post", zones = { "post" }, grace = T.grace, text = { ruled("keep") or "Don't lose the command post.", false } }) end
  if m.zone("relay1") then m.add("hold", { id = "relays", zones = { "relay1", "relay2", "relay3" }, grace = 1e9, counts = "relays", text = { "Hold the relays. Your resources come in through them.", false } }) end
end

--- The run is over: left with everybody who is alive, or lost.
function M.finish(m, left, why)
  local waves = m.own.waves
  m.count("redoubt", { waves = waves, start = m.own.start, left = left or nil, stock = (W.cards.has("allied")) })
  local score = R.score(W.side("allied").army, waves)
  if W.conditions.rules() then return B.finish(left and "win" or "loss", why) end
  B.finish(left and "win" or "loss", why .. " " .. (waves == 1 and "You survived one wave. " or "You survived " .. waves .. " waves. ") .. score)
end

-- A leader whose people are gone runs for his edge of the map, and is away when he gets there.
function M.lead_away(m, left)
  local own = m.own
  local s = own.leader and A.by_id(own.leader)
  if not s or not A.fit(s) or own.away then return end
  if not own.runs and left <= max(1, floor(own.brought * T.runs)) and W.now() - own.since > 20 then
    own.runs = true
    m.say("Their leader is running. Don't let him get away")
  end
  if not own.runs then return end
  s.flagged = max(s.flagged, 2)
  local g = G.of(s)
  local x = line_x(m)
  if s.x >= x - 60 then
    own.away = true
    B.off(s)
  elseif g then
    g.still = nil
    if not g.order or g.order.x < x - 80 then G.order(g, { x = x + 60, y = s.y, run = true }) end
    g.still = W.now() + 2
  end
end

W.on("group_in", function(g, e)
  local m = run()
  if not m then return end
  if e.origin then
    for _, s in ipairs(G.men(g)) do
      s.wh.origin = e.origin
      if s.weapon then A.look(s) end
    end
  end
  if e.boss then m.own.leader, m.own.away, m.own.runs = g.leader, nil, nil end
  if e.crate then m.own.creature = g.leader end
end, OWNER)

-- What the player is asked. ----------------------------------------------------------------------------------------------------------
Panel.make("stay", function()
  local m = run()
  if not m then return end
  local own = m.own
  local alive = 0
  for _, p in ipairs(W.state.battle.people) do
    local s = p.side == "allied" and not p.off and A.by_id(p.id)
    if s and s.dead == 0 then alive = alive + 1 end
  end
  return {
    title = "WAVE " .. own.wave .. " IS OVER",
    text = R.score(W.side("allied").army, own.waves) .. " You can leave now, or stay for the next five waves.",
    options = {
      { label = "Stay", text = "If you lose the command post after this, nobody gets out.", run = function() table.remove(own.asks, 1) end },
      { label = "Leave with everybody", text = ("Still alive: %d. They all get out, and they can come along in your next run."):format(alive),
        run = function() M.finish(m, true, "You left with everybody who was still alive.") end },
    },
  }
end)
Panel.make("troops", function()
  local m = run()
  if not m then return end
  local options, has, room = {}, W.cards.has("allied"), B.room("allied")
  local name = W.ui.resource(W.side("allied").army)
  for i, t in ipairs(M.troops()) do
    options[i] = { label = t.name, price = t.price .. " " .. name, run = function() M.call(i) end,
      off = has < t.price and "You can't pay for them yet." or room < W.muster.bodies({ t.entry }) and "There are too many people on the field already." or nil }
  end
  return { title = "CALL IN TROOPS", text = "They walk on from your edge of the map. You have " .. has .. " " .. name .. ".", options = options, close = function() end }
end)

Panel.button(TYPE, "troops", { order = 1, label = "Call in troops", text = "Soldiers and vehicles who walk on from your edge of the map.", key = "t",
  shown = function() return run() ~= nil end, press = function() return Panel.open("troops") end })
Panel.button(TYPE, "mend", { order = 5, label = "Repair everything", text = "Everything you have built is repaired, and your vehicles get two fifths of their health back.", key = "y", count = T.repair,
  shown = function() return run() ~= nil end,
  enabled = function() return W.side("allied") ~= nil and W.cards.has("allied") >= T.repair, "You can't pay for it" end,
  press = function()
    if not W.cards.spend("allied", T.repair) then return false end
    M.mend(run())
  end })
-- The three things of the player's army. Which ones they are is only known in a battle, so each has a button that changes.
for i, key in ipairs({ "z", "x", "c" }) do
  local function what() return pack("allied").redoubt.builds[i] end
  Panel.button(TYPE, "build" .. i, { order = 1 + i, label = "Build", key = key, target = 60,
    valid = function(t) return M.can_build(run(), t.x, t.y) end,
    shown = function() return run() ~= nil and what() ~= nil end,
    enabled = function() return W.side("allied") ~= nil and W.cards.has("allied") >= what().price, "You can't pay for it" end,
    press = function(t) return M.build(run(), i, t.x, t.y) end })
end
W.on("battle_start", function(fresh)
  calm = {}
  if not (W.state.battle and W.state.battle.spec.type == TYPE) then return end
  for i, b in ipairs(pack("allied").redoubt.builds) do QM.Hud.button(W.id(TYPE .. "_build" .. i), { label = b.name, name = b.name, text = b.text, count = b.price }) end
  if fresh then return end
  for _, b in ipairs(W.state.mission and W.state.mission.own.built or {}) do lay(b) end
  if #W.state.battle.spec.conditions > 0 and W.state.mission.own.had then W.conditions.change(W.state.battle.spec.conditions) end
end, OWNER)

-- On the map and the screen. ------------------------------------------------------------------------------------------------------------
local g = love.graphics
local SIDE = W.colours
local LOOK = {}
function LOOK.wall(b)
  for i = 0, 3 do
    local y = b.y - 76 + i * 50
    g.setColor(0.1, 0.09, 0.09)
    g.rectangle("fill", b.x - 13, y - 23, 26, 48)
    g.setColor(0.42 + i % 2 * 0.09, 0.3 + i % 3 * 0.05, 0.24)
    g.rectangle("fill", b.x - 10, y - 20, 20, 42)
    g.setColor(0.68, 0.6, 0.5)
    g.rectangle("fill", b.x - 10, y - 20, 4, 42)
  end
end
function LOOK.gun(b)
  g.setColor(0.32, 0.27, 0.18)
  for i = 0, 8 do
    local a = i * 2 * pi / 9
    g.ellipse("fill", b.x + cos(a) * 44, b.y + sin(a) * 44, 16, 11)
  end
  g.setColor(0.1, 0.1, 0.11)
  g.setLineWidth(8)
  g.line(b.x, b.y, b.x + cos(b.a) * 46, b.y + sin(b.a) * 46)
  g.circle("fill", b.x, b.y, 17, 8)
  g.setColor(0.4, 0.42, 0.34)
  g.circle("fill", b.x, b.y, 12, 8)
end
function LOOK.tower(b)
  g.setColor(0.13, 0.1, 0.08)
  g.rectangle("fill", b.x - 30, b.y - 30, 60, 60)
  g.setColor(0.45, 0.33, 0.2)
  for i = 0, 4 do g.rectangle("fill", b.x - 27, b.y - 27 + i * 11, 54, 9) end
  g.setColor(0.13, 0.1, 0.08)
  g.setLineWidth(3)
  g.line(b.x - 30, b.y - 30, b.x + 30, b.y + 30)
  g.line(b.x - 30, b.y + 30, b.x + 30, b.y - 30)
  g.setColor(0.35, 0.55, 0.25)
  g.circle("fill", b.x, b.y, 9)
  g.setColor(0.1, 0.1, 0.1)
  g.line(b.x, b.y, b.x + cos(b.a) * 26, b.y + sin(b.a) * 26)
end
function LOOK.fire(b)
  g.setColor(0.12, 0.08, 0.06)
  g.circle("fill", b.x, b.y, 28)
  g.setLineWidth(8)
  g.setColor(0.36, 0.24, 0.14)
  for i = 0, 2 do g.line(b.x + cos(i * 1.05) * 26, b.y + sin(i * 1.05) * 26, b.x - cos(i * 1.05) * 26, b.y - sin(i * 1.05) * 26) end
  local t = W.now()
  for i = 1, 5 do
    g.setColor(1, 0.35 + i * 0.1, 0.1, 0.8)
    g.circle("fill", b.x + sin(t * 5 + i * 2) * 8, b.y + cos(t * 4 + i) * 7, 17 - i * 2.6)
  end
end
function LOOK.chimney(b)
  g.setColor(0.2, 0.09, 0.15)
  g.circle("fill", b.x, b.y, 34)
  g.setColor(0.52, 0.26, 0.36)
  g.circle("fill", b.x, b.y, 28)
  g.setColor(0.08, 0.03, 0.05)
  g.circle("fill", b.x, b.y, 13)
  for i = 1, 9 do
    local a, d = i * 2.4 + W.now() * 0.2, (W.now() * 22 + i * 27) % 230
    g.setColor(0.55, 0.62, 0.3, 0.3 * (1 - d / 230))
    g.circle("fill", b.x + cos(a) * d, b.y + sin(a) * d, 16 + d * 0.14)
  end
end
function LOOK.pool(b)
  g.setColor(0.24, 0.1, 0.16)
  g.ellipse("fill", b.x, b.y, 60, 46)
  g.setColor(0.36, 0.52, 0.2)
  g.ellipse("fill", b.x, b.y, 49, 36)
  g.setColor(0.6, 0.72, 0.35)
  for i = 1, 5 do
    local k = (W.now() * 0.5 + i * 0.2) % 1
    g.circle("line", b.x + cos(i * 2.4) * 28, b.y + sin(i * 2.4) * 20, 2 + k * 8)
  end
end
function M.draw(m)
  for _, b in ipairs(m.own.built) do
    if LOOK[b.kind] then LOOK[b.kind](b) end
    local k = KINDS[b.kind]
    if b.hp < k.hp then
      g.setColor(0, 0, 0, 0.7)
      g.rectangle("fill", b.x - 26, b.y + 50, 52, 6)
      g.setColor(SIDE[b.side])
      g.rectangle("fill", b.x - 25, b.y + 51, 50 * max(0, b.hp / k.hp), 4)
    end
  end
  for _, z in ipairs(W.state.mission.zones) do
    local c = z.dead and { 0.4, 0.4, 0.4 } or SIDE[z.owner or ""] or { 0.86, 0.86, 0.8 }
    if z.id == "post" then
      g.setColor(0.09, 0.09, 0.09)
      g.rectangle("fill", z.x - 58, z.y - 40, 116, 80)
      g.setColor(0.33, 0.35, 0.3)
      g.rectangle("fill", z.x - 52, z.y - 34, 104, 68)
      g.setColor(0.23, 0.25, 0.21)
      g.rectangle("fill", z.x - 52, z.y - 4, 104, 8)
      g.setLineWidth(3)
      g.setColor(0.1, 0.1, 0.1)
      g.line(z.x + 34, z.y - 20, z.x + 34, z.y - 96)
      g.setColor(c)
      g.polygon("fill", z.x + 34, z.y - 96, z.x + 74, z.y - 84, z.x + 34, z.y - 70)
    else
      g.setColor(0.1, 0.1, 0.1)
      g.rectangle("fill", z.x - 17, z.y - 13, 34, 26)
      g.setLineWidth(3)
      for i = 0, 3 do g.line(z.x, z.y, z.x + cos(i * pi / 2 + 0.78) * 36, z.y + sin(i * pi / 2 + 0.78) * 36) end
      g.setColor(c)
      g.circle("fill", z.x, z.y, 7)
      if z.owner == "allied" and not z.dead then
        g.setLineWidth(2)
        local k = (W.now() * 0.7) % 1
        g.setColor(c[1], c[2], c[3], 1 - k)
        g.circle("line", z.x, z.y, 10 + k * 34)
      end
    end
  end
end
local function clock(seconds) return ("%d:%02d"):format(floor(max(0, seconds) / 60), floor(max(0, seconds) % 60)) end
W.on("ready", function()
  QM.Camera.on_screen(function()
    local m = run()
    if not m or not m.own.phase then return end
    local own, UI = m.own, W.ui
    UI.theme(W.side("allied").army)
    local c, x, w = UI.colors, 452, 376
    g.setColor(0.04, 0.05, 0.05, 0.8)
    g.rectangle("fill", x, 10, w, 58)
    local top, below
    if own.phase == "capture" then top, below = "CAPTURE THE COMMAND POST", clock(own.till - W.now()) .. " left"
    elseif own.phase == "break" then
      local mod = own.mods[tostring(own.wave + 1)] or {}
      top = "WAVE " .. (own.wave + 1) .. " IN " .. clock(own.till - W.now())
      below = (mod.known and R.kind(own.wave + 1).name .. (mod.way == "front" and ", from the front" or ", from the " .. mod.way)) or own.waves .. (own.waves == 1 and " wave survived" or " waves survived")
    else
      top = "WAVE " .. own.wave
      below = left_of(m) .. " left, and the next one comes in " .. clock(own.since + R.of(own.start, "limit") - W.now())
    end
    local last = ruled("waves", m)
    if last and own.phase ~= "capture" then top = top .. (own.phase == "wave" and " OF " .. last or "") end
    below = ruled("status", m) or below
    UI.title(top, x + 10, 14, w - 20, 22, c.on, "center")
    UI.text(below, x + 10, 42, w - 20, 16, c.text, "center")
    local n, debt = relays(m), W.state.cards and W.state.cards.allied and W.state.cards.allied.debt or 0
    local pays = ruled("pays", m) or R.pays(n, own.start) * 60 * (R.STARTS[own.start].times or 1)
    local from = m.zone("relay1") and "The relays bring" or "You get"
    g.setColor(0.04, 0.05, 0.05, 0.8)
    g.rectangle("fill", x, 70, w, 24)
    UI.text(debt > 0 and ("You still owe %d. %s %d a minute."):format(math.ceil(debt), from, pays) or ("%s %d %s a minute."):format(from, pays, UI.resource(W.side("allied").army)), x + 10, 73, w - 20, 15, debt > 0 and c.bad or c.label, "center")
    if own.news and W.now() < own.news.till then
      local tall = UI.height(own.news.text, w - 20, 16)
      g.setColor(0.04, 0.05, 0.05, 0.85)
      g.rectangle("fill", x, 98, w, tall + 36)
      UI.title(own.news.title, x + 10, 102, w - 20, 18, c.on, "center")
      UI.paragraph(own.news.text, x + 10, 128, w - 20, 16, c.text, "center")
    end
  end, OWNER)
end, OWNER)

-- The mode. ---------------------------------------------------------------------------------------------------------------------------
local function store() return W.store("last_redoubt") end
--- What is kept of an army's runs.
function M.book(army)
  local s = store()
  s.books = s.books or {}
  local book = s.books[army] or { army = army }
  s.books[army] = book
  -- Those whose kind isn't in this version of the mod any more are of the plainest one.
  for _, p in ipairs(book.survivors or {}) do if not W.muster.item(p.unit) then p.unit = W.armies[army].roles.line end end
  return book
end
--- The run the page sets up: { army, origin, enemy, from, start, map, size, level, seed, along = { [place in the survivors] = true } }.
function M.current()
  local S, s = W.modes.skirmish, store()
  local p = s.page or { start = "last_redoubt", size = 600, level = 2, along = {} }
  s.page = p
  if not R.STARTS[p.start] then p.start = "last_redoubt" end
  local function one(list, id, usual)
    for _, row in ipairs(list) do if row.id == id then return id end end
    return usual or list[1].id
  end
  p.army = one(S.armies(), p.army)
  p.origin = one(S.of("origins", p.army), p.origin)
  local other
  for _, a in ipairs(S.armies()) do if a.id ~= p.army and not other then other = a.id end end
  p.enemy = one(S.armies(), p.enemy, other or p.army)
  p.from = one(S.of("origins", p.enemy), p.from)
  p.map = one(M.maps(), p.map)
  p.seed = p.seed or love.math.random(999999)
  local people = M.book(p.army).survivors or {}
  local room = R.room(p.size)
  for i = 1, 200 do
    if p.along[tostring(i)] then
      room = room - (people[i] and W.muster.item(people[i].unit).cost or 1e9)
      if room < 0 then p.along[tostring(i)] = nil end
    end
  end
  return p
end
function M.maps() return W.modes.skirmish.maps(nil, "last_stand") end
--- Those who were picked to come along.
function M.along(p)
  local out = {}
  for i, one in ipairs(M.book(p.army).survivors or {}) do if p.along[tostring(i)] then out[#out + 1] = one end end
  return out
end
-- The force a start begins with.
local function force(p, random)
  local rule = R.STARTS[p.start]
  if rule.nobody then return {} end
  if rule.random then
    local list, spent, all = {}, 0, {}
    for id, u in pairs(W.units) do if u.army == p.army and u.cost and not u.monster and not W.muster.unique(id) then all[#all + 1] = id end end
    table.sort(all)
    while spent < rule.random - 20 do
      local id = all[random(#all)]
      local n = min(random(6), max(1, floor((rule.random - spent) / W.units[id].cost)))
      if spent + W.units[id].cost > rule.random then break end
      list[#list + 1], spent = { unit = id, n = n }, spent + n * W.units[id].cost
    end
    return list
  end
  if rule.best then
    local list = {}
    for i, id in ipairs(R.best(p.army, rule.best)) do list[i] = { unit = id, n = 1, levels = { 3 } } end
    return list
  end
  -- A leader and two groups.
  local own = W.armies[p.army]
  local points, line = p.size * T.start, W.muster.rule(own.roles.line)
  local boss = line.leaders[1]
  local each = max(5, min(own.control == "section" and 10 or 20, floor((points - W.units[own.roles.leader].cost) / 2 / W.units[own.roles.line].cost) - 1))
  local first = own.muster.wants and own.muster.wants[1] and own.muster.wants[1].units[1] or own.roles.leader
  if not W.units[first] or not W.units[first].cost then first = own.roles.leader end
  return { { unit = first, n = 1 }, { unit = own.roles.line, n = each, leader = boss }, { unit = own.roles.line, n = each, leader = boss } }
end
--- The spec of a run.
function M.spec(p)
  local s = p.seed
  local function random(n)
    s = s * 48271 % 2147483647
    return n and floor(s / 2147483647 * n) + 1 or s / 2147483647
  end
  local along, entries = M.along(p), force(p, random)
  for _, e in ipairs(R.entries(along)) do entries[#entries + 1] = e end
  -- In Drop Zone everybody comes down somewhere else.
  for i, e in ipairs(R.STARTS[p.start].scattered and entries or {}) do
    local from = (i * 0.37) % 0.5 + 0.08
    e.from = { i % 2 == 0 and "flank_north" or "flank_south", from, from + 0.08 }
  end
  local spec = {
    mode = TYPE, type = TYPE, map = p.map, seed = p.seed, size = p.size, conditions = {},
    sides = {
      allied = { army = p.army, origin = p.origin, cards = W.records.hand(p.army), force = entries },
      axis = { army = p.enemy, origin = p.from, points = p.size, level = p.level, force = {} },
    },
    data = { start = p.start, stores = M.book(p.army).stores, along = along },
  }
  local first = {}
  for _, slot in ipairs(W.modes.skirmish.SLOTS) do
    for _, c in ipairs(W.modes.skirmish.conditions(spec, slot)) do if W.conditions.midway(c.id) then first[#first + 1] = c.id end end
  end
  if first[1] then spec.conditions = { first[random(#first)] } end
  return spec
end
function M.begin(p) return B.start(M.spec(p)) end

B.mode(TYPE, {
  profile = TYPE, name = "Last Redoubt", text = "Hold a command post against one wave after another.",
  home = function() W.ui.open(TYPE) end,
  done = function(result)
    local army = result.spec.sides.allied.army
    R.take(M.book(army), result)
    local p = M.current()
    p.seed, p.along = love.math.random(999999), {}
    W.ui.open(TYPE)
    W.ui.open("debrief", { result = result, army = army, on = "BACK TO THE REDOUBT" })
  end,
})

M.dispatch = require("mud_and_blood_40000/modes/dispatch")(M)
return M
