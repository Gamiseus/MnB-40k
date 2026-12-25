-- The Orks' enemy commanders on the field: who he is, and what sets each of them apart. sides[side].commander names him.
-- Who he is stands in the pack's `commanders`, how he leads in its `leanings`. He has soldier.wh.commander, and crowd(side).boss is what
-- his side remembers: who, s (his id), since, and what each of them needs.
local W = MnB40k
local A, O, G, V = W.army, W.orks, W.groups, W.vehicles
local K = O.kit
local own, crowd, say, pose, distance, chance = O.own, O.crowd, O.say, O.pose, O.distance, O.chance
local cos, sin, atan2, sqrt, min, max, floor, pi = math.cos, math.sin, math.atan2, math.sqrt, math.min, math.max, math.floor, math.pi
local OWNER = W.id("ork_bosses")

-- The numbers. Distances in pixels, times in seconds. -------------------------------------------------------------------
local MORE_BOYZ = { share = 0.3, least = 8, most = 30 }            -- Skarfang: of the points, in Slugga Boyz
local THIEF = { from = 20, takes = 3, speed = 150, health = 90, sly = 400, sees = 700 }
local ROUND = { sees = 900, radius = 400, step = 0.7, faster = 1.2 }        -- Redwheel's vehicles round whom they fight
local GUN = { ready = 420, every = 18, warn = 2.5, sees = 900, near = 110, held = 6, guards = 200 }
local PITS = { least = 4, each = 150, most = 9, r = 26, hurts = 40, down = 3.5, seen = 110, stops = 5, bored = 150, again = 20 }
local WHISTLE = { every = 40, keeps = 25, lost = 20, muddle = 45 }
local TOW = { reach = 300, foes = 250, takes = 12 }
local TWIN = { wounded = 0.5, near = 60, health = 200, harder = 1.2, resist = 0.85, turn = 60 }

local function thing_fit(s) return s ~= nil and (A.fit(s) or s.wh.ride ~= nil) end
local function enemy_near(side, x, y, reach)
  local found = false
  A.near(x, y, reach, function() found = true return true end, W.other(side))
  return found
end
local function tell(text) W.missions.say(text) end
local function high() return QM.Camera.height() end
local function toward(side) return side == "allied" and 1 or -1 end
-- The middle of a side's people, or of those it has near a spot.
local function middle(side)
  local x, y, n = 0, 0, 0
  for _, s in ipairs(A.all(side)) do x, y, n = x + s.x, y + s.y, n + 1 end
  if n > 0 then return x / n, y / n end
end
local function points(side) return W.side(side).points or W.state.battle and W.state.battle.spec.size or 400 end

-- Making him. -----------------------------------------------------------------------------------------------------------
local BEGIN, EACH = {}, {}
local function make(side, s, who, name)
  local def = W.armies.orks.commanders[who]
  A.dress(s, def.unit, { name = name or W.data("commanders")[who].name, level = 3 })
  s.wh.commander = who
  s.maxHealth, s.health, s.flagged = def.health, def.health, side == "axis" and s.flagged or 100
  own(s).title, own(s).scale = true, def.scale
  if def.scale then A.look(s, def.scale) end
  local g = G.of(s)
  if g and g.leader == s.id then g.name = s.name end
  for _, p in ipairs(W.state.battle and W.state.battle.people or {}) do
    if p.id == s.id then p.name, p.unit, p.leads = s.name, s.wh.unit, true end
  end
  return s
end
local function begin(side, s, who)
  local b = { who = who, s = s.id, since = W.now() }
  crowd(side).boss = b
  make(side, s, who)
  if BEGIN[who] then BEGIN[who](side, b, s) end
  return b
end
local function wanted(side)
  local mine = W.side(side)
  local who = mine and mine.army == "orks" and mine.commander
  return who and W.armies.orks.commanders[who] and not crowd(side).boss and who or nil
end
local function alone(side, who, x, y)
  local s = A.spawn(W.armies.orks.commanders[who].unit, side, x, y)
  if not s then return end
  G.make(side, "solo", s)
  if W.state.battle then
    table.insert(W.state.battle.people, { id = s.id, side = side, unit = s.wh.unit, name = s.name, leads = true })
  end
  begin(side, s, who)
  return s
end
-- The boss of the first mob that comes on is him, or whoever drives if he does.
W.on("group_in", function(g)
  local who = wanted(g.side)
  if not who then return end
  local def, first = W.armies.orks.commanders[who], O.thing(g.leader)
  if def.rides then
    local v = g.kind == "vehicle" and first
    if v and V.unit(v).seats and V.room(v) > 0 then V.board(v, alone(g.side, who, v.x, v.y)) end
  elseif g.kind == "mob" and first and O.ork(first) and not O.small(first) then begin(g.side, first, who) end
end, OWNER)
-- Without a mob or a vehicle for him he comes by himself.
W.on("battle_start", function(fresh)
  if not fresh then return end
  W.after(0.3, function()
    for _, side in ipairs({ "allied", "axis" }) do
      local who = wanted(side)
      local x, y = middle(side)
      if who and x then
        local s = alone(side, who, x - toward(side) * 60, y)
        local v = s and W.armies.orks.commanders[who].rides and V.spawn(W.armies.orks.commanders[who].rides, side, s.x, min(high() - 90, s.y + 90))
        if v then
          G.make(side, "vehicle", v)
          V.board(v, s)
        end
      end
    end
  end, OWNER)
end, OWNER)

-- Skarfang: more Boyz than you can handle. ------------------------------------------------------------------------------
function BEGIN.skarfang(side)
  if not W.state.battle then return end
  -- Once both forces stand: until then the battle is still filling its own list.
  local n = max(MORE_BOYZ.least, min(MORE_BOYZ.most, floor(points(side) * MORE_BOYZ.share / W.units.slugga_boy.cost)))
  W.after(0.5, function() W.battle.reinforce(side, { { unit = "slugga_boy", n = n, leader = "nob" } }) end, OWNER)
end

-- Gitbeard: something is gone within the first minute. ------------------------------------------------------------------
local function victim_spot(victim)
  local x, y = middle(victim)
  if not x then return end
  -- A mine that lies about looks like something worth having.
  for _, m in ipairs(player.mineField) do
    if tostring(m.explo):find(W.id(""), 1, true) and (m.x - x) ^ 2 + (m.y - y) ^ 2 < THIEF.sees ^ 2 then return m.x, m.y end
  end
  -- Whoever stands furthest back.
  local back
  for _, s in ipairs(A.all(victim)) do if not back or (s.x - back.x) * toward(victim) < 0 then back = s end end
  return back.x, back.y
end
function EACH.kaptin_gitbeard(side, b)
  local victim, thief = W.other(side), b.thief and A.by_id(b.thief)
  if not b.thief then
    if W.now() < THIEF.from then return end
    local x, y = victim_spot(victim)
    if not x then return end
    thief = A.spawn("kommando", side, max(60, x), y > high() / 2 and high() - 25 or 25)
    if not thief then return end
    O.buff(thief, "ork_thief", true)
    b.thief, thief.name = thief.id, "Gitbeard's thief"
    thief.speed, thief.maxHealth, thief.health, thief.flagged = THIEF.speed, THIEF.sly, THIEF.sly, 0
    return
  end
  if b.thief_done or not thief then return end
  if thief.dead ~= 0 or not A.fit(thief) then
    b.thief_done = true
    if b.loot then
      W.cards.gain(victim, b.loot, thief.x, thief.y)
      if victim == "allied" then tell("You have back what was stolen from you") end
    end
    return
  end
  A.busy(thief, 2)
  thief.flagged = max(thief.flagged, b.loot and 4 or 0)
  if b.loot then
    local home = side == "allied" and 40 or player.endLine + 120
    O.go(thief, home, thief.y, true)
    if math.abs(thief.x - home) < 60 then
      b.thief_done = true
      if W.state.battle then W.battle.off(thief) end
    end
    return
  end
  local x, y = victim_spot(victim)
  if not x then return end
  if (thief.x - x) ^ 2 + (thief.y - y) ^ 2 > 45 ^ 2 then return O.go(thief, x, y, true) end
  if W.cards.has(victim) < 1 then return end                 -- he waits until there is something
  b.loot = min(THIEF.takes, floor(W.cards.has(victim)))
  W.cards.spend(victim, b.loot)
  O.buff(thief, "ork_thief", false)
  thief.maxHealth, thief.health = THIEF.health, THIEF.health              -- with a sack on his back he is easier to stop
  say(thief, "mine", true)
  if victim == "allied" then tell("Somebody has stolen from you. Stop him before he gets away") end
end

-- Redwheel: his vehicles drive round you at full speed. -----------------------------------------------------------------
local FAST = { fast = true, ["very fast"] = true }
function EACH.boss_zoggit_redwheel(side)
  for _, v in ipairs(player.deployedVehicles) do
    local def = v.wh and V.unit(v)
    local g = def and G.of(v)
    if g and v.faction == side and def.army == "orks" and FAST[def.pace] and not v.wh.disabled and not def.mount then
      if not v.wh.hot then
        v.wh.hot = true
        v.speed = v.speed * ROUND.faster
      end
      local foe = O.nearest_foe(v, side, ROUND.sees)
      -- Those the player leads go where he says.
      if foe and not (side == "allied" and not W.director.leads(side)) then
        local a = atan2(v.y - foe.y, v.x - foe.x) + ROUND.step * (v.id % 2 == 0 and 1 or -1)
        g.still = W.now() + 3
        v.wh.post = { x = max(60, foe.x + cos(a) * ROUND.radius), y = max(60, min(high() - 60, foe.y + sin(a) * ROUND.radius)) }
        v.wh.there, v.wh.attack = nil, nil
      end
    end
  end
end

-- Fizzgob: a gun that's ready after seven minutes. ----------------------------------------------------------------------
function BEGIN.mek_boss_fizzgob(side, b, s)
  local v = V.spawn("mek_gun", side, s.x - toward(side) * 90, max(90, min(high() - 90, s.y)), { gun = "zzap_gun", name = "Fizzgob's new gun" })
  if not v then return end
  v.wh.jammed, v.wh.stalled = 1e9, 1e9
  local g = G.make(side, "vehicle", v)
  g.still, b.gun, b.next = 1e9, v.id, GUN.ready
end
function EACH.mek_boss_fizzgob(side, b)
  local v = b.gun and O.thing(b.gun)
  if not b.gun then return end
  if not v or v.dead == 1 or v.wh.disabled then
    b.gun = nil
    if side == "axis" then tell("Fizzgob's new gun is destroyed") end
    return
  end
  -- Whoever stands at it for a while with no Ork near has it.
  if enemy_near(side, v.x, v.y, GUN.near) and not enemy_near(W.other(side), v.x, v.y, GUN.guards) then
    b.held = (b.held or 0) + 1
    if b.held >= GUN.held then
      b.gun = nil
      V.leave(v)
      if W.state.battle then W.missions.count("captured_gun", true) end
      if side == "axis" then tell("You have captured Fizzgob's new gun") end
    end
    return
  end
  b.held = 0
  if W.now() < b.next then return end
  if not b.ready then
    b.ready = true
    tell(side == "axis" and "Fizzgob's new gun is ready" or "Your new gun is ready")
  end
  local best, x, y = 0, nil, nil
  for _, e in ipairs(A.all(W.other(side))) do
    if e.flagged > 0 or enemy_near(W.other(side), e.x, e.y, GUN.sees) then
      local n = 0
      A.near(e.x, e.y, 120, function(o) n = n + (o.faction == side and -4 or 1) end)
      if n > best then best, x, y = n, e.x, e.y end
    end
  end
  b.next = W.now() + (x and GUN.every or 3)
  if not x then return end
  b.shell = { x = x, y = y, side = side, from = v.id, at = W.now() + GUN.warn }
  W.sounds.play("warp", 0.9)
end

-- Snagrot: pits, and no patience. ---------------------------------------------------------------------------------------
function BEGIN.old_snagrot(side, b)
  b.pits = {}
  for _ = 1, min(PITS.most, PITS.least + floor(points(side) / PITS.each)) do
    for _ = 1, 12 do
      local x, y = player.endLine * (0.25 + 0.5 * chance()), 60 + (high() - 120) * chance()
      if not QM.Obstacles.at(x, y)[1] and not QM.Map.in_building(x, y) and not enemy_near(side, x, y, 200) then
        b.pits[#b.pits + 1] = { x = x, y = y }
        break
      end
    end
  end
end
function EACH.old_snagrot(side, b)
  -- Nobody comes, so he goes.
  if O.contact(side) or W.now() - max(b.since, crowd(side).fought or 0) < PITS.bored or W.now() < (b.goes or 0) then return end
  if side == "allied" and not W.director.leads(side) then return end
  local x, y = middle(W.other(side))
  b.goes = W.now() + PITS.again
  for _, g in ipairs(x and G.all(side) or {}) do
    if g.kind == "mob" then
      K.send(g, { x = x, y = y, run = true }, PITS.again)
    end
  end
end
local function fall_in(side, b)
  for _, p in ipairs(b.pits or {}) do
    if not p.open then
      A.near(p.x, p.y, PITS.r, function() p.open = true return true end, W.other(side))
      for _, v in ipairs(player.deployedVehicles) do
        if v.faction ~= side and v.dead ~= 1 and distance(v, p) < 60 and v.wh and V.unit(v) and not V.unit(v).flies then
          p.open, v.wh.stalled = true, W.now() + PITS.stops
          V.hurt(v, PITS.hurts, { kind = "mine", pen = 2, x = p.x, y = p.y })
        end
      end
      if p.open then
        A.near(p.x, p.y, PITS.r * 1.8, function(e)
          A.hurt(e, PITS.hurts, { kind = "fall", by = A.by_id(b.s) })
          if A.fit(e) then
            QM.AI.clear(e)
            e.targetx, e.targety = e.x, e.y
            A.busy(e, PITS.down)
            O.knock_down(e, PITS.down)
            floatyText(e, "A pit!")
          end
        end, W.other(side))
        K.puff(p.x, p.y, 6)
      end
    end
  end
end

-- Da Kernel: the whistle. -----------------------------------------------------------------------------------------------
local function whistle(at) QM.Sounds.play("infantryWhistle" .. chance(2), 0.8 * stepScale(at)) end
function EACH.da_kernel(side, b, s)
  if s then
    if W.now() < (b.next or 0) then return end
    b.next = W.now() + WHISTLE.every
    whistle(s)
    say(s, "whistle", true)
    pose(s, "flare3", 1)
    for _, g in ipairs(G.all(side)) do
      if g.kind == "mob" then
        local m = O.mob(g)
        g.itch, m.no_itch, m.argue, m.deaf = 0, W.now() + WHISTLE.keeps, nil, nil
      end
    end
    return
  end
  if not b.lost then
    b.lost, b.next = true, W.now() + WHISTLE.muddle
    if side == "axis" then tell("The whistle has stopped, and his mobs don't know what to do") end
    for _, g in ipairs(G.all(side)) do
      if g.kind == "mob" then O.mob(g).argue, O.mob(g).no_itch, O.mob(g).going = W.now() + WHISTLE.lost, nil, nil end
    end
  elseif W.now() >= b.next then
    -- And now and then one of them stops to ask what the plan was.
    local mobs = {}
    for _, g in ipairs(G.all(side)) do if g.kind == "mob" then mobs[#mobs + 1] = g end end
    b.next = W.now() + WHISTLE.muddle
    if mobs[1] then O.mob(mobs[chance(#mobs)]).argue = W.now() + WHISTLE.lost / 2 end
  end
end

-- Nab the Lender: whatever you lose is his. -----------------------------------------------------------------------------
function BEGIN.nab_the_lender(side)
  if W.state.battle then W.after(0.5, function() W.battle.reinforce(side, { { unit = "looted_wagon", n = 1 } }) end, OWNER) end
end
local function fires(w)
  local n = 0
  for _, f in ipairs(player.fire) do if (f.x - w.x) ^ 2 + (f.y - w.y) ^ 2 < 90 ^ 2 then n = n + 1 end end
  return n
end
function EACH.nab_the_lender(side, b)
  for _, w in ipairs(W.state.vehicles and W.state.vehicles.wrecks or {}) do
    -- What was alight when it blew up doesn't count: somebody has to set fire to it.
    local n = fires(w)
    w.alight = min(w.alight or n, n)
    w.burnt = w.burnt or n > w.alight or nil
    if w.army ~= "orks" and not w.burnt then
      local mate = false
      A.near(w.x, w.y, TOW.reach, function(o) mate = O.ork(o) and not O.small(o) return mate end, side)
      w.tow = mate and not enemy_near(side, w.x, w.y, TOW.foes) and (w.tow or W.now()) or nil
      if w.tow and W.now() - w.tow >= TOW.takes then
        V.clear_wreck(w)
        K.puff(w.x, w.y, 8)
        b.towed = (b.towed or 0) + 1
        if W.state.battle then W.missions.count("wrecks_taken", b.towed) end
        if side == "axis" then tell("Nab's Boyz have towed one of your wrecks away") end
        return
      end
    end
  end
end

-- Two-'Ead Grok: two of them, and only one at a time. ----------------------------------------------------------------------
local function add_twin(side, b, s)
  local other
  for _, g in ipairs(G.all(side)) do
    local boss = g.kind == "mob" and g.leader and A.by_id(g.leader)
    if boss and boss ~= s and A.fit(boss) and not O.small(boss) then other = boss break end
  end
  if not other then
    other = A.spawn("nob", side, s.x, min(high() - 30, s.y + 60))
    if not other then return end
    G.make(side, "solo", other)
  end
  make(side, other, b.who, "The Other Grok")
  b.twin = other.id
end
function EACH.two_ead_grok(side, b, s)
  if b.one then return end
  if not b.twin then return s and add_twin(side, b, s) end
  local twin = A.by_id(b.twin)
  if not twin or not A.fit(twin) then b.one = true return end
  if not s then
    -- He's dead without the other's help.
    b.s, b.one = twin.id, true
    return
  end
  if s.health < s.maxHealth * TWIN.wounded then
    A.busy(twin, 1.5)
    if not b.warned then
      b.warned = true
      say(twin, "challenge", true)
    end
    if distance(twin, s) > TWIN.near then return O.go(twin, s.x, s.y, true) end
    b.one, b.s, twin.wh.busy = true, twin.id, nil
    pose(twin, "attack2", 0.6)
    QM.Damage.kill(s, { kind = "takeover", by = twin })
    O.grow(twin, TWIN.health, 0.15)
    twin.health, crowd(side).one_boss = twin.maxHealth, true
    say(twin, "won", true)
    if side == "axis" then tell("One Grok has killed the other and leads them all now") end
  elseif W.now() - (b.turned or b.since) > TWIN.turn then
    b.turned, b.s, b.twin = W.now(), b.twin, b.s           -- it's the other one's turn
  end
end
QM.Damage.on(function(s, amount, source)
  if not W.side("allied") then return end
  local by = source.by
  if by and by.weapon and O.ork(by) and by.faction ~= s.faction and crowd(by.faction).one_boss then amount = amount * TWIN.harder end
  if O.ork(s) and crowd(s.faction).one_boss then amount = amount * TWIN.resist end
  return amount
end, OWNER)

-- While it runs. ----------------------------------------------------------------------------------------------------------
local function each_boss(fn)
  for _, side in ipairs({ "allied", "axis" }) do
    local mine = W.side(side)
    local b = mine and mine.army == "orks" and crowd(side).boss
    if b then fn(side, b) end
  end
end
W.every(1, function()
  each_boss(function(side, b)
    local s = A.by_id(b.s)
    if EACH[b.who] then EACH[b.who](side, b, thing_fit(s) and s or nil) end
  end)
end, OWNER)
W.every(0.1, function()
  each_boss(function(side, b)
    if b.pits then fall_in(side, b) end
    local shell = b.shell
    if shell and W.now() >= shell.at then
      b.shell = nil
      local v = O.thing(shell.from)
      createExplosion(W.id("fizzgob_gun"), shell.x, shell.y, v)
    end
  end)
end, OWNER)
-- What became of him, for the campaign.
W.on("battle_over", function(result)
  each_boss(function(side, b)
    if side ~= "axis" then return end
    result.data = result.data or {}
    local s, twin = A.by_id(b.s), b.twin and A.by_id(b.twin)
    if thing_fit(s) or thing_fit(twin) then result.data.commander = "escaped"
    elseif not s or s.dead ~= 0 then result.data.commander = "dead" end
  end)
end, OWNER)

-- What is drawn. ------------------------------------------------------------------------------------------------------------
W.on("ready", function()
  QM.Camera.on_map(function()
    if not W.side("allied") then return end
    local g, now = love.graphics, W.now()
    each_boss(function(side, b)
      for _, p in ipairs(b.pits or {}) do
        -- An open one, or a patch of loose earth for whoever comes close or knows of it.
        if p.open then
          g.setColor(0.09, 0.07, 0.05)
          g.circle("fill", p.x, p.y, PITS.r)
          g.setColor(0.3, 0.23, 0.15)
          g.setLineWidth(4)
          g.circle("line", p.x, p.y, PITS.r + 1)
          g.setColor(0.55, 0.5, 0.4)
          g.setLineWidth(2)
          for i = 0, 4 do g.line(p.x - 14 + i * 7, p.y + 8, p.x - 14 + i * 7, p.y - 4 - i % 2 * 4) end
        elseif side == "allied" or enemy_near(side, p.x, p.y, PITS.seen) then
          g.setColor(0.3, 0.23, 0.15, 0.55)
          g.circle("fill", p.x, p.y, PITS.r - 3)
          g.setColor(0.42, 0.36, 0.22, 0.7)
          g.setLineWidth(1.5)
          for i = -2, 2 do g.line(p.x - 18, p.y + i * 8 - 4, p.x + 18, p.y + i * 8 + 4) end
        end
      end
      local shell = b.shell
      if shell then
        local k = 1 - max(0, shell.at - now) / GUN.warn
        g.setLineWidth(3)
        g.setColor(1, 0.25, 0.18, 0.85)
        g.circle("line", shell.x, shell.y, 140)
        g.circle("line", shell.x, shell.y, max(2, 140 * (1 - k)))
        g.setColor(0.4, 1, 0.3, 0.1 + 0.15 * k)
        g.circle("fill", shell.x, shell.y, 140 * k)
      end
    end)
    g.setColor(1, 1, 1)
  end, OWNER)
  -- His name, over his head.
  QM.Draw.at("lights", function()
    if not W.side("allied") then return end
    local g = love.graphics
    each_boss(function(side, b)
      for _, id in ipairs({ b.s, b.twin }) do
        local s = A.by_id(id)
        if s and s.wh.commander and A.fit(s) and (side == "allied" or s.flagged > 0) then
          g.setFont(QM.UI.font(18))
          g.setColor(0, 0, 0, 0.85)
          g.printf(s.name, s.x - 119, s.y - 61, 240, "center")
          g.setColor(1, 0.75, 0.25)
          g.printf(s.name, s.x - 120, s.y - 62, 240, "center")
        end
      end
      local thief = b.thief and b.loot and not b.thief_done and A.by_id(b.thief)
      if thief then
        g.setColor(0.5, 0.36, 0.2)
        g.circle("fill", thief.x - 8, thief.y - 12, 9)
        g.setColor(0.25, 0.17, 0.1)
        g.circle("line", thief.x - 8, thief.y - 12, 9)
      end
      local gun = b.gun and O.thing(b.gun)
      if gun and (side == "allied" or (gun.flagged or 0) > 0) then
        local left = max(0, GUN.ready - W.now())
        g.setFont(QM.UI.font(18))
        g.setColor(0.45, 1, 0.3)
        g.printf(left > 0 and ("Ready in %d:%02d"):format(floor(left / 60), floor(left % 60)) or "Ready", gun.x - 90, gun.y - 74, 180, "center")
      end
    end)
    g.setColor(1, 1, 1)
  end, OWNER)
end, OWNER)

return O
