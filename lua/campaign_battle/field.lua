-- What a campaign puts on the field: guns that go on firing, booby traps, crates you know of, a beast, a friend on the other side, and
-- the like. What of it a battle remembers is W.state.campaign, saved with it.
local W = MnB40k
local A, G, V = W.army, W.groups, W.vehicles
local M = W.campaign_battle
local kit, C = M.kit, W.conditions.kit
local OWNER = W.id("campaign_field")
local SIDES = { "allied", "axis" }
local cos, sin, max, min, floor, pi = math.cos, math.sin, math.max, math.min, math.floor, math.pi
local apart = kit.apart
local rng = W.rng("campaign_field")

-- The numbers. Distances in pixels, times in seconds. -------------------------------------------------------------------
local GUNS = { first = 40, every = 45, shells = 2, wait = 4, scatter = 110 }
local MINES = { spots = 5, each = 4, wide = 95 }
local CRATE = { n = 4, reach = 45, takes = 2, gives = 2, more = 1 }           -- more: what a Hoarder finds on top
local BEAST = { comes = 20, health = 1600, armour = 2, scale = 3.2, speed = 1.3, bites = 16, reach = 62 }
local BITES = { every = 0.6, smells = 1400, hurts = 3, reach = 34 }
local TRUCE = { meets = 650, lasts = 120 }
local FAULTS = { every = 40, one_in = 4, lasts = 8 }
local BACK = { sees = 900, shows = 2 }
local PLACES = { seconds = 30, far = 0.45 }                                 -- choosing where to start: how long, and how far up the map
local FLAME = "inferno_cannon"
local LURED = 20                       -- seconds until they see through a false order

--- What this battle remembers of it.
local function state()
  W.state.campaign = W.state.campaign or {}
  return W.state.campaign
end
kit.state = state

-- Who goes for whoever is closest, friends too. -------------------------------------------------------------------------
-- The game knows two sides, so a wild one is always on the one that isn't his whom it is after.
local TAG = { allied = "grunt", axis = "axis" }
local function turn(s, side)
  if s.faction == side then return end
  s.faction, s.targetPointer = side, 0
  if not s.creature then s.tag = TAG[side] end
end
local DIVES = { burrow = true, tunnel = true, surface = true }        -- on its way below it goes where it was sent
local function savage(s, others)
  if s.creature and DIVES[Creatures.busy(s)] then return end
  local prey, near
  A.near(s.x, s.y, BITES.smells, function(o, d) if o ~= s and not o.wh.wild and (not near or d < near) then prey, near = o, d end end)
  if not prey then
    -- It has nothing left to do here once one side has nobody but such as it.
    if others.allied == 0 or others.axis == 0 then W.battle.off(s) end
    return
  end
  turn(s, W.other(prey.faction))
  local beast = s.wh.wild == "beast"
  if s.creature then
    s.creature.foe = prey.id
    Creatures.order(s, prey.x, prey.y)
  elseif near > (beast and BEAST.reach or BITES.reach) then QM.AI.move(s, prey.x, prey.y, true)
  else
    s.rotation = math.atan2(prey.y - s.y, prey.x - s.x) - pi / 2
    local hurts = beast and BEAST.bites or BITES.hurts
    A.near(prey.x, prey.y, beast and 40 or 1, function(o)
      if o == s then return end
      spawnBlood(o)
      A.hurt(o, hurts * (0.6 + rng() * 0.8), { kind = "melee", by = s, pen = beast and 2 or 1, paced = true })
    end)
  end
end
W.on("group_in", function(g, e)
  if not kit.data() or e.tag ~= "wild" then return end
  for _, s in ipairs({ unpack(G.men(g)) }) do
    if s.weapon then
      s.wh.wild = "own"
      G.leave(s)
    end
  end
end, OWNER)
local function beast(st)
  if st.beast or W.now() < BEAST.comes then return end
  st.beast = true
  local x, y = C.spot(0.42, 0.62)
  local s = A.spawn("squig_herd", "axis", x, y, { name = "The beast" })
  if not s then return end
  s.wh.wild, s.wh.armour = "beast", BEAST.armour
  s.maxHealth, s.health, s.speed = BEAST.health, BEAST.health, s.speed * BEAST.speed
  QM.Bodies.set(s, { hit_chance = 2.5, obstruction = 0 })
  A.look(s, BEAST.scale)
  C.tell("Something huge is on the map, and it's hungry")
end
W.every(BITES.every, function()
  if not kit.data() then return end
  local all, others = {}, { allied = 0, axis = 0 }
  for _, side in ipairs(SIDES) do
    for _, s in ipairs(A.all(side)) do
      if s.wh.wild then all[#all + 1] = s else others[side] = others[side] + 1 end
    end
    others[side] = others[side] + V.count(side) + W.missions.waiting(side)
  end
  for _, s in ipairs(all) do savage(s, others) end
end, OWNER)

-- What lies there from the start. ---------------------------------------------------------------------------------------
-- Traps against the other side of whoever left them: round the places worth having, and on the ways between.
local function traps(side)
  for i = 1, MINES.spots do
    local x, y
    if i <= 3 then local p = C.place("objective_" .. ({ "a", "b", "c" })[i]) x, y = p.x, p.y else x, y = C.spot(0.25, 0.8) end
    for _ = 1, MINES.each do
      table.insert(player.mineField, {
        faction = side, type = "ATMine", x = x + C.either(MINES.wide), y = C.on_map(y + C.either(MINES.wide)), radius = 20, explo = W.id("card_mine"), flagged = 0, rotation = 0,
      })
    end
  end
end
local function crates()
  local out = {}
  for i = 1, CRATE.n do
    local x, y = C.spot(0.36 + 0.12 * i, 0.44 + 0.12 * i)
    out[i] = { x = x, y = y, held = 0 }
  end
  return out
end
--- Somebody has opened a crate: he remembers it, and one who has a nose for them finds more.
function M.opened(s, x, y)
  kit.mark(s, "crates", 1)
  local own, more = kit.sheet(s), 0
  for _, t in ipairs(own and own.traits or {}) do if t == "hoarder" then more = CRATE.more end end
  if more > 0 then W.cards.gain(s.faction, more, x, y) end
end
local function open_crates(st, dt)
  for i = #st.crates, 1, -1 do
    local it, who = st.crates[i], nil
    A.near(it.x, it.y, CRATE.reach, function(s) who = s return true end, "allied")
    it.held = who and it.held + dt or 0
    if it.held >= CRATE.takes then
      table.remove(st.crates, i)
      W.cards.gain("allied", CRATE.gives, it.x, it.y)
      kit.tally("spoils")
      M.opened(who, it.x, it.y)
      QM.Sounds.play("crateDestroyed", 0.5)
      floatyText(who, "Just where the map said")
    end
  end
end
-- And those of a type of battle, when somebody picks one up.
local function carried(st)
  st.had = st.had or {}
  for _, it in ipairs(W.state.mission and W.state.mission.items or {}) do
    if it.by and not st.had[tostring(it.id)] then
      local s = A.by_id(it.by)
      st.had[tostring(it.id)] = true
      if s and s.wh then M.opened(s, it.x, it.y) end
    end
  end
end

-- Guns somewhere behind the map. ----------------------------------------------------------------------------------------
local function siege_guns(st, side)
  local due = st.guns or GUNS.first
  if W.now() < due then return end
  st.guns = due + GUNS.every
  local at = C.any(A.all(W.other(side)))
  if not at then return end
  local K = W.cards.kit
  K.mark(side, "basilisk", at.x, at.y, GUNS.wait, { r = GUNS.scatter })
  for i = 1, GUNS.shells do K.drop(side, GUNS.wait + i, "card_basilisk", at.x + C.either(GUNS.scatter), at.y + C.either(GUNS.scatter)) end
end

-- Two old friends. ------------------------------------------------------------------------------------------------------
-- st.truce = { a, b = their groups, till = until when nobody shoots, once they have met }
local truce                            -- the one of this battle while it holds
local function group_of(roster)
  local s = roster and kit.soldier_of(roster)
  return s and G.of(s)
end
local function on_foot(side, but)
  for _, g in ipairs(G.all(side)) do
    local men = g.kind ~= "vehicle" and G.men(g) or {}
    if g ~= but and #men >= 3 then return g end
  end
end
local function friends(st)
  if not st.truce then
    local a, b = group_of(M.all("mutinous", "allied")[1].who) or on_foot("allied"), on_foot("axis")
    if not (a and b) then return end
    st.truce = { a = a.id, b = b.id }
  end
  local t = st.truce
  if t.till then
    truce = W.now() < t.till and t or nil
    return
  end
  local a, b = G.get(t.a), G.get(t.b)
  if not b then local other = on_foot("axis") b, t.b = other, other and other.id end
  if not (a and b) then return end
  local ax, ay = G.centre(a)
  local bx, by = G.centre(b)
  if ax and bx and (ax - bx) ^ 2 + (ay - by) ^ 2 < TRUCE.meets ^ 2 then
    t.till, truce = W.now() + TRUCE.lasts, t
    C.tell(a.name .. "'s group and an enemy group know each other, and won't shoot")
  end
end
--- Whether one of these two won't shoot at the other.
function M.no_shooting(a, b)
  if not truce or not a or not a.wh or not b.wh then return false end
  local x, y = a.wh.group, b.wh.group
  return x == truce.a and y == truce.b or x == truce.b and y == truce.a
end
W.on("ready", function()
  -- CUSTOM: two groups that don't see each other, and somebody whom smoke doesn't stop. QM checked: no answer of its own about who
  -- sees whom can be given by a mod. A helper could be: QM.AI.blind(fn(from, to), owner), as conditions.lua says.
  for _, name in ipairs({ "los2", "los3" }) do
    local see = _G[name]
    _G[name] = function(from, to, ...)
      if truce and M.no_shooting(from, to) then return false end
      if not (from.wh and from.wh.clear_eyes) then return see(from, to, ...) end
      local all, rest = player.losBlockers, {}
      for _, b in ipairs(all) do if b.type ~= "smoke" then rest[#rest + 1] = b end end
      player.losBlockers = rest
      local ok, answer = pcall(see, from, to, ...)
      player.losBlockers = all
      if not ok then error(answer, 0) end
      return answer
    end
  end
end, OWNER)

-- Orders in a voice that isn't theirs. ----------------------------------------------------------------------------------
--- The n nearest groups of the other side go to a spot because they think they have been told to. How many did.
function M.false_order(side, x, y, n)
  local list = {}
  for _, g in ipairs(G.all(W.other(side))) do
    local gx, gy = G.centre(g)
    local first = g.kind ~= "vehicle" and G.men(g)[1]
    -- A swarm doesn't listen to voices.
    if gx and first and not first.creature then list[#list + 1] = { g = g, d = (gx - x) ^ 2 + (gy - y) ^ 2 } end
  end
  table.sort(list, function(a, b) return a.d < b.d end)
  for i = 1, min(n, #list) do
    C.order(list[i].g, { x = x, y = y })
    C.keep(list[i].g, LURED * M.times("fakes", side))
  end
  return min(n, #list)
end
-- The Caller's own skill: its numbers are a campaign's too.
W.skill("copied_voice", {
  name = "Copied Voice", text = "You pick a spot, and the nearest enemy group goes there because it hears someone calling for help.",
  use = 1, aim = "ground", range = 1200, cooldown = 60, level = 1,
  can = function(s) return 1 + M.sum("copies", s.faction) > 0 end,
  run = function(s, x, y) return M.false_order(s.faction, x, y, 1 + M.sum("copies", s.faction)) > 0 end,
  want = function(g, view)
    local s = A.by_id(g.leader)
    if s and select(2, view.near(s.x, s.y, 700)) >= 4 then return 0.6, s.x, s.y end
  end,
})

-- Skills of the people of a story. --------------------------------------------------------------------------------------
-- skill: he can use his so many times more, or with 0 not at all. skill_time: whoever builds one adds M.longer to what it lasts.
local function about(id, s)
  local n, any = 0, false
  if not (s.wh and s.wh.character and kit.data()) then return n, any end
  for _, m in ipairs(M.all(id, s.faction)) do
    if m.who == s.wh.character or m.who == (kit.sheet(s) or {}).plays then n, any = m.n == 0 and -1e9 or n + m.n, true end
  end
  return n, any
end
local function own_skill(s, id)
  local row = s.wh and W.data("characters")[s.wh.character or ""]
  return row ~= nil and row.skill.id == id
end
--- How many seconds longer the skill of a character lasts.
function M.longer(s) return max(0, (about("skill_time", s))) end
local ready, use = A.ready, A.use
function A.ready(s, id)
  if own_skill(s, id) and about("skill", s) < 0 then return false end
  return ready(s, id)
end
function A.use(s, id, ...)
  local done = use(s, id, ...)
  if done and own_skill(s, id) and (s.wh.again or 0) < about("skill", s) then s.wh.again, s.wh.cool[id] = (s.wh.again or 0) + 1, 0 end
  return done
end

-- Machines. -------------------------------------------------------------------------------------------------------------
--- What one off a line that nobody minds has wrong with it.
function M.ailing(v, own)
  if M.has("vehicle_fire", v.faction) and V.unit(v) and not V.unit(v).monster then v.wh.extra = FLAME end
  local fault = own and own.fault
  if fault == "slow" then v.speed = v.speed * 0.75
  elseif fault == "thin" then v.wh.armour.front = max(0, v.wh.armour.front - 1) end
  v.wh.fault = fault
end
local function machines(dt)
  for _, v in ipairs(player.deployedVehicles) do
    if v.wh and V.unit(v) and v.dead ~= 1 and not v.wh.disabled then
      if v.wh.fault == "loud" then C.show(W.other(v.faction), v, 3) end
      local bad = v.wh.fault == "jams"
      if bad or M.has("breakdowns", v.faction) then
        v.wh.sound = (v.wh.sound or FAULTS.every * rng()) - dt
        if v.wh.sound <= 0 then
          v.wh.sound = FAULTS.every
          if rng(bad and 2 or FAULTS.one_in) == 1 then
            v.wh[bad and "jammed" or "stalled"] = W.now() + FAULTS.lasts
            if v.faction == "allied" then floatyText(v, bad and "Its gun is jammed" or "It has broken down") end
          end
        end
      end
    end
  end
end

-- Nobody comes up behind you. ---------------------------------------------------------------------------------------------
local function watch_backs(side)
  local x = C.middle(side)
  if not x then return end
  for _, e in ipairs(A.all(W.other(side))) do
    if side == "allied" and e.x < x or side == "axis" and e.x > x then
      A.near(e.x, e.y, BACK.sees, function() C.show(side, e, BACK.shows) return true end, side)
    end
  end
end
M.watch_backs = watch_backs

-- The boss who does what he is told, for orks.lua. ------------------------------------------------------------------------
local function obedient(st)
  if not st.obeys then
    for _, g in ipairs(G.all("allied")) do
      local boss = g.kind == "mob" and A.by_id(g.leader)
      if boss and (not st.obeys or (kit.sheet(boss) or {}).boss) then st.obeys = g.id end
    end
  end
  local g = st.obeys and G.get(st.obeys)
  if g and g.mob then g.mob.obeys = W.now() + 2 end
end

W.every(0.5, function(dt)
  if not kit.data() or W.state.result then return end
  local st = state()
  for _, side in ipairs(SIDES) do
    if M.has("guns", side) then siege_guns(st, side) end
    if M.has("beast", side) then beast(st) end
    if M.has("no_surprise", side) then watch_backs(side) end
  end
  if st.crates then open_crates(st, dt) end
  carried(st)
  if M.has("mutinous", "allied") or M.has("mutinous", "axis") then friends(st) end
  if M.has("obeys", "allied") then obedient(st) end
  machines(dt)
end, OWNER)
-- A place that has been fought over looks like it: craters and burnt ground, more for each step of the site's damage, on any map. What
-- a swarm has stripped bare has mud and remains in place of them. Flat, so nobody gets cover from it or has to walk round it.
local WORN = {
  hit = { { "crater", 0.9, 1.5 }, { "deepCrater", 0.8, 1.2 }, { "burnedSpot", 1, 2.4 }, { "burnedSpot", 0.7, 1.3 }, { "crater", 0.6, 1 } },
  eaten = { { "mudSpot3", 1, 2 }, { "gib_spot", 1, 1.6 }, { "gib_gut", 0.8, 1.2 } },
  per = 1 / 300000,                    -- of them on each pixel of ground, for each step of damage
  clear = 60,                          -- pixels between the middle of one and the nearest building
  eats = 2,                            -- a stripped place counts as so many steps
}
local function wear(list, steps)
  local wide, high = player.endLine, QM.Camera.height()
  for _ = 1, floor(wide * high * WORN.per * steps) do
    local x, y, one = rng() * wide, rng() * high, list[rng(#list)]
    if QM.Map.fits({ x - WORN.clear, y - WORN.clear, x + WORN.clear, y + WORN.clear }, { pad = 0, roads = true, objects = false }) then QM.Map.place("decal", x, y, { image = one[1], size = 10 * (one[2] + rng() * (one[3] - one[2])), rotation = rng(360) }) end
  end
end
W.on("battle_start", function(fresh)
  truce = nil
  if not fresh or not kit.data() then return end
  local ground = kit.data()
  if (ground.damage or 0) > 0 then wear(WORN.hit, ground.damage) end
  if ground.eaten then wear(WORN.eaten, WORN.eats) end
  local st = state()
  for _, side in ipairs(SIDES) do if M.has("mines", side) then traps(side) end end
  if M.has("spoils", "allied") then st.crates = crates() end
  for _, m in ipairs(M.all("start", "allied")) do
    if m.n == "choose" then
      st.chooses = PLACES.seconds
      for _, g in ipairs(G.all("axis")) do C.keep(g, PLACES.seconds) end
    end
  end
end, OWNER)

-- What the player has to say. ---------------------------------------------------------------------------------------------
-- Everybody who is selected, or else the whole army, stands there now.
local function start_here(at)
  if at.x > player.endLine * PLACES.far then return false, "That's too close to the enemy to start from." end
  local list = {}
  for _, g in ipairs(W.hands.selected()) do list[#list + 1] = g end
  if not list[1] then list = G.all("allied") end
  local k = 0
  for i, g in ipairs(list) do
    local row = floor((i - 1) / 4)
    local x, y = at.x - row * 120, C.on_map(at.y + ((i - 1) % 4 - 1.5) * 170)
    if g.kind == "vehicle" then
      for _, v in ipairs(G.men(g)) do
        local fx, fy = C.free(x, y)
        v.x, v.y, v.targetx, v.targety, v.wh.post = fx, fy, fx, fy, { x = fx, y = fy }
      end
    else
      for j, s in ipairs(G.men(g)) do
        local fx, fy = C.free(x + (floor((j - 1) / 5) - 1) * 42, C.on_map(y + ((j - 1) % 5 - 2) * 42))
        C.put(s, fx, fy)
        if s.creature then Creatures.post(s, fx, fy, 60) end
        k = k + 1
      end
    end
    g.order = nil
  end
  return k > 0
end
M.start_here = start_here
W.on("ready", function()
  if not QM.Hud then return end
  QM.Hud.row(OWNER, { x = 14, y = 190, align = "left", width = 420, size = { 230, 34 } })
  QM.Hud.button(OWNER .. "_start", {
    row = OWNER, label = "START HERE", name = "Start here", target = { kind = "spot", radius = 160 },
    text = "Your guides know the ground. For half a minute you can put the groups you've selected, or your whole army, anywhere on your side of the map.",
    shown_if = function() return kit.data() ~= nil and state().chooses ~= nil and W.now() < state().chooses end,
    on_click = start_here,
  })
  QM.Hud.button(OWNER .. "_false_order", {
    row = OWNER, label = "FALSE ORDER", name = "A false order", target = { kind = "spot", radius = 90 },
    text = "Once in this battle, the nearest enemy group goes where you want, because it thinks it has been told to.",
    shown_if = function() return kit.data() ~= nil and M.has("false_orders", "allied") and not state().lied end,
    on_click = function(at)
      if M.false_order("allied", at.x, at.y, 1) == 0 then return false end
      state().lied = true
    end,
  })
  local g = love.graphics
  QM.Camera.on_map(function(x0, _, x1)
    for _, it in ipairs(W.state.battle and W.state.campaign and W.state.campaign.crates or {}) do
      if it.x > x0 - 60 and it.x < x1 + 60 then
        g.setColor(1, 1, 1)
        g.draw(supplyCrate, it.x, it.y, 0, 0.6, 0.6, supplyCrate:getWidth() / 2, supplyCrate:getHeight() / 2)
        g.setColor(1, 0.85, 0.35, 0.6 + 0.3 * sin(W.now() * 3))
        g.setLineWidth(2)
        g.circle("line", it.x, it.y, 34)
        if it.held > 0 then g.arc("line", "open", it.x, it.y, 40, 0, 2 * pi * it.held / CRATE.takes) end
      end
    end
    if truce then
      g.setFont(QM.UI.font(15))
      for _, id in ipairs({ truce.a, truce.b }) do
        local group = G.get(id)
        local s = group and group.leader and A.by_id(group.leader)
        if s and (group.side == "allied" or s.flagged > 0) then
          g.setColor(0.95, 0.95, 0.85, 0.9)
          g.printf("Won't shoot", s.x - 80, s.y - 58, 160, "center")
        end
      end
    end
    g.setColor(1, 1, 1)
  end, OWNER)
end, OWNER)
-- The machine does it by itself: when somebody stands where he does harm.
W.every(5, function()
  if not kit.data() or not M.has("false_orders", "axis") or state().their_lie or W.now() < 60 then return end
  local x, y = C.middle("axis")
  if x and M.false_order("axis", x, y, 1) > 0 then
    state().their_lie = true
    C.tell("Somebody has given one of your groups an order, and it wasn't you")
  end
end, OWNER)
