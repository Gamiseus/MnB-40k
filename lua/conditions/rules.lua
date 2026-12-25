-- Conditions about ammunition, close combat and what a battle is won by, commanders you know, and what you know beforehand.
local W = MnB40k
local A, G, V = W.army, W.groups, W.vehicles
local K = W.conditions.kit
local ceil, floor, max, min, sin, cos, pi, abs = math.ceil, math.floor, math.max, math.min, math.sin, math.cos, math.pi, math.abs
local g = love.graphics
local apart, state, brings = K.apart, W.conditions.state, K.brings
local OWNER = "conditions_rules"

-- Ammunition. -----------------------------------------------------------------------------------------------------------
-- A second one can be thrown soon after the first.
local THROWN = {}
for id in ("frag_grenade krak_grenade smoke_grenade grenade stikkbomb tankbusta_bomb melta_charge"):gmatch("%S+") do THROWN[id] = true end
local function throws(id) return THROWN[id] or id:find("grenade", 1, true) ~= nil or id:find("stikkbomb", 1, true) ~= nil end
local AGAIN = 3
local use = A.use
function A.use(s, id, ...)
  local done = use(s, id, ...)
  if done and throws(id) and state("fresh_stock") then
    s.wh.second = s.wh.second or {}
    s.wh.second[id] = not s.wh.second[id] or nil
    if s.wh.second[id] then s.wh.cool[id] = min(s.wh.cool[id], W.now() + AGAIN) end
  end
  return done
end
W.condition("fresh_stock", {})

-- Every fifth shot of everybody, and it looks different.
local fired, white = {}, {}
local function piercing(by) return by ~= nil and (fired[by.id] or 0) % 5 == 0 and fired[by.id] ~= nil end
local through = A.through
function A.through(armour, source)
  if armour > 0 and source.kind == "shot" and state("good_batch") and piercing(source.by) then armour = armour - 1 end
  return through(armour, source)
end
W.condition("good_batch", {
  enter = function() fired, white = {}, {} end,
  on_soldier_fired = function(c, s, target)
    if s.creature or not s.weapon then return end
    fired[s.id] = (fired[s.id] or 0) + 1
    if fired[s.id] % 5 == 0 then
      c.n = (c.n or 0) + 1
      white[#white + 1] = { s.x, s.y, target.x, target.y, W.now() + 0.18 }
    end
  end,
  sky = function()
    for i = #white, 1, -1 do
      local l = white[i]
      if W.now() > l[5] then table.remove(white, i)
      else
        g.setColor(1, 1, 1, (l[5] - W.now()) / 0.18)
        g.setLineWidth(2)
        g.line(l[1], l[2], l[3], l[4])
      end
    end
  end,
})

W.condition("fix_bayonets_all_of_them", {
  hurt = function(_, s, amount, source) if source.kind == "melee" and source.by and source.by.faction == "allied" and s.faction == "axis" then return amount * 2 end end,
})

local function counts(s) return s.weapon and not s.creature and (s.weapon.maxAmmo or 0) > 0 end
W.condition("last_magazine", K.counted({
  points = { axis = 1.4 },
  start = function() for _, s in ipairs(A.all("allied")) do if counts(s) then s.wh.rounds = s.weapon.maxAmmo end end end,
  on_soldier_in = function(_, s) if s.faction == "allied" and counts(s) then s.wh.rounds = s.weapon.maxAmmo end end,
}))

W.condition("somebody_pinched_da_ammo", K.counted({
  on_soldier_in = function(c, s)
    if s.faction ~= "allied" or not counts(s) or s.wh.rounds then return end
    c.n = (c.n or 0) + 1
    if c.n % 2 == 0 then s.wh.rounds, s.weapon.ammo = 0, 0 end
  end,
  start = function() W.store("conditions").pinched = true end,
}))
-- Whoever took it has it in the battle after that.
W.on("battle_start", function(fresh)
  local store = fresh and W.state.battle and W.store("conditions")
  if not store or not store.pinched or W.side("allied").army ~= "orks" or state("somebody_pinched_da_ammo") then return end
  store.pinched = nil
  W.after(1, function()
    for _, group in ipairs(G.all("allied")) do
      if group.kind == "mob" then
        for _, s in ipairs(G.men(group)) do
          if counts(s) then s.weapon.maxAmmo, s.weapon.ammo = s.weapon.maxAmmo * 2, s.weapon.maxAmmo * 2 end
        end
        K.tell("This mob has all that ammunition from the last battle")
        return
      end
    end
  end, OWNER)
end, OWNER)

-- Nobody shoots, and whoever does has both sides after him. Those in the player's own hands can, and now and then somebody forgets.
local PROPPA = { lasts = 180, forgets = 40, near = 600, blow = 14 }
local function proppa() return W.now() < PROPPA.lasts end
W.condition("proppa_rules", {
  every = 0.5,
  aim = function(c, s, target)
    if not proppa() or not s.wh or s.playerControlled == 1 then return end
    if c.lout == s.id or c.lout == target.id then return end
    return false
  end,
  on_soldier_fired = function(c, s)
    if not proppa() or not s.wh or not s.weapon or c.lout then return end
    c.lout = s.id
    K.tell(s.faction == "allied" and "One of yours has shot somebody. Everybody is after him" or "One of theirs has shot somebody. Everybody is after him")
  end,
  tick = function(c, dt)
    if not proppa() then c.lout = nil return end
    local s = c.lout and A.by_id(c.lout)
    if s and not A.fit(s) then
      c.lout, s, c.next, c.caught = nil, nil, W.now() + PROPPA.forgets, (c.caught or 0) + 1
    end
    if not s then
      if W.now() >= (c.next or PROPPA.forgets) then
        c.next = W.now() + PROPPA.forgets
        for _ = 1, 20 do
          local one = K.any(A.all(K.any(K.SIDES)))
          if one and counts(one) then
            local close = false
            A.near(one.x, one.y, 420, function() close = true return true end, W.other(one.faction))
            if close then c.lout = one.id K.tell("Somebody has forgotten the rules") break end
          end
        end
      end
      return
    end
    s.flagged = max(s.flagged, 2)
    local n = 0
    A.near(s.x, s.y, PROPPA.near, function(m, d)
      if m ~= s and not A.busy(m) and n < 14 then
        n = n + 1
        if d > 34 then QM.AI.move(m, s.x, s.y, true)
        elseif m.faction == s.faction then K.takes(s, PROPPA.blow * dt, "scrap", m) end
        if m.faction ~= s.faction then QM.AI.target(m, s) end
      end
    end)
  end,
  screen = function(_, w) if proppa() then K.clock("No shooting for", PROPPA.lasts - W.now(), w) end end,
})

-- How it is won. --------------------------------------------------------------------------------------------------------
--- Who is ahead: 1 for you, -1 for them. Ground first, and then what is left of each side.
local function ahead()
  local ours, theirs = 0, 0
  for _, z in ipairs(W.state.mission and W.state.mission.zones or {}) do
    if z.owner == "allied" then ours = ours + 1 elseif z.owner == "axis" then theirs = theirs + 1 end
  end
  if ours ~= theirs then return ours > theirs and 1 or -1 end
  local function left(side) return W.missions.fit(side) / max(1, W.missions.brought(side)) end
  return left("allied") >= left("axis") and 1 or -1
end
local TIME = 600
W.condition("against_the_clock", {
  every = 0.5,
  tick = function(c)
    if W.now() < TIME or c.over then return end
    c.over = true
    local won = ahead() > 0
    W.battle.finish(won and "win" or "loss", won and "The time was up, and you were ahead." or "The time was up, and the enemy was ahead.")
  end,
  screen = function(_, w) K.clock(ahead() > 0 and "You are ahead" or "They are ahead", max(0, TIME - W.now()), w) end,
})

-- Two spots, both within a minute.
local BOTH = 60
W.condition("two_at_once", K.held("two_at_once", {
  name = "Generator", take = 8,
  fits = function(spec) local row = W.data("battles")[spec.type or ""] return not row or row.side == "attack" end,
  spots = function()
    local out = {}
    for i, share in ipairs({ 0.3, 0.7 }) do
      local x, y = K.free(player.endLine * 0.66, QM.Camera.height() * share)
      out[i] = { x = x, y = y, r = 110 }
    end
    return out
  end,
  tick = function(c)
    local a, b = c.held[1], c.held[2]
    if c.over then return end
    if a.side == "allied" and b.side == "allied" then
      c.over = true
      return W.battle.finish("win", "You have taken both generators at once, and everything here has stopped.")
    end
    local one = a.side == "allied" and 1 or b.side == "allied" and 2 or nil
    if not one then c.till = nil return end
    c.till = c.till or W.now() + BOTH
    if W.now() < c.till then return end
    -- The other one has started it again.
    c.till, c.lost = nil, (c.lost or 0) + 1
    QM.Zones.set(W.id("two_at_once_" .. one), nil)
    K.tell("The other generator has started this one again")
  end,
  ground = K.draws("held", function(z)
    K.picture("crate1", z.x, z.y, 70)
    g.setColor(z.side == "allied" and 0.3 or 1, z.side == "allied" and 0.8 or 0.7, 0.3, 0.5 + 0.3 * sin(W.now() * 5))
    g.circle("fill", z.x, z.y, 12)
  end),
  screen = function(c, w) if c.till then K.clock("Take the other one within", max(0, c.till - W.now()), w) end end,
}))

-- Who shoots with whom. -------------------------------------------------------------------------------------------------
local TOGETHER = 3
local hits = {}                        -- by target: { [group] = when }
W.condition("overlapping_fire", {
  enter = function() hits = {} end,
  hurt = function(c, s, amount, source)
    local by = source.by
    if source.kind ~= "shot" and source.kind ~= "vehicle_gun" or not (by and by.wh and by.wh.group and by.faction == "allied") or s.faction ~= "axis" then return end
    local list = hits[s.id] or {}
    hits[s.id] = list
    list[by.wh.group] = W.now()
    for group, at in pairs(list) do
      if group ~= by.wh.group and W.now() - at < TOGETHER then
        c.n = (c.n or 0) + 1
        return amount * 1.25
      end
    end
  end,
})

local BIG = 150                        -- the health of its kind: a dead one has no number of its own left
W.condition("crunchy_ones", {
  on_soldier_dead = function(c, s, by)
    if s.faction ~= "axis" or not s.creature or (A.unit(s).hp or 0) < BIG or not (by and by.wh and by.weapon and by.wh.army == "orks" and by.faction == "allied") then return end
    if by.wh.shell then return end
    by.wh.shell, by.wh.armour, c.n = true, min(3, (by.wh.armour or 0) + 1), (c.n or 0) + 1
    floatyText(by, "Shiny!")
  end,
  sky = function()
    for _, s in ipairs(A.all("allied")) do
      if s.wh.shell then
        local a = s.rotation + pi / 2
        g.setColor(0.5, 0.28, 0.35)
        g.ellipse("fill", s.x - cos(a) * 3, s.y - sin(a) * 3, 11, 8)
        g.setColor(0.85, 0.78, 0.62)
        g.setLineWidth(2)
        for i = -1, 1 do g.line(s.x + i * 5 - 2, s.y - 6, s.x + i * 5 + 1, s.y + 5) end
      end
    end
  end,
})

local HEADS, PAYS = 3, 3
W.condition("bug_hunt", K.carry({
  start = function(c)
    c.items, c.marked, c.got = {}, {}, 0
    local list = {}
    for _, s in ipairs(A.all("axis")) do if s.creature then list[#list + 1] = s end end
    table.sort(list, function(a, b) if a.maxHealth ~= b.maxHealth then return a.maxHealth > b.maxHealth end return a.id < b.id end)
    for i = 1, min(HEADS, #list) do c.marked[i] = { id = list[i].id, unit = list[i].wh.unit } end
  end,
  who = function(s) return s.faction == "allied" end,
  on_soldier_dead = function(c, s)
    for i = #(c.marked or {}), 1, -1 do
      if c.marked[i].id == s.id and s.x < 9000 then
        c.items[#c.items + 1] = { x = s.x, y = s.y, r = 24, unit = table.remove(c.marked, i).unit }
        K.tell("That's one of the heads. Bring it home")
      end
    end
  end,
  brought = function(c, _, s)
    if not K.at_home(s) then return false end
    c.got = c.got + 1
    W.missions.count("heads", c.got)
    W.cards.gain("allied", PAYS, s.x, s.y)
    K.tell(c.got == HEADS and "All three heads are home" or "One head is home")
    return true
  end,
  draw = function(_, x, y)
    g.setColor(0.45, 0.22, 0.32)
    g.ellipse("fill", x, y, 13, 10)
    g.setColor(0.9, 0.85, 0.7)
    for i = -1, 1 do g.polygon("fill", x + i * 6 - 3, y + 6, x + i * 6 + 3, y + 6, x + i * 6, y + 15) end
  end,
  tick = function(c) for _, m in ipairs(c.marked or {}) do local s = A.by_id(m.id) if s and A.fit(s) then K.show("allied", s, 0.6) end end end,
  sky = function(c)
    for _, m in ipairs(c.marked or {}) do
      local s = A.by_id(m.id)
      if s and A.fit(s) then
        g.setColor(1, 0.75, 0.2)
        g.setLineWidth(3)
        g.circle("line", s.x, s.y, 32)
      end
    end
  end,
  ground = K.home_mark("The heads go here"),
}))

-- The Guard behind something. -------------------------------------------------------------------------------------------
W.condition("thin_line", { points = { axis = 2 } })
K.button("thin_line", {
  label = "BARBED WIRE", text = "Puts up barbed wire where you click. One of your people has to be within 500 pixels, and the enemy can't be closer than 250.", spot = 60, times = 1e9,
  run = function(c, x, y)
    local ours, foe = false, false
    A.near(x, y, 500, function() ours = true return true end, "allied")
    A.near(x, y, 250, function() foe = true return true end, "axis")
    if not ours then return K.tell("None of your people are close enough") end
    if foe then return K.tell("The enemy is too close") end
    if not QM.Map.place("barbWire", x, y, { side = "allied", id = W.id("thin_line") }) then return K.tell("There's no room for it there") end
    c.laid = (c.laid or 0) + 1
    QM.Sounds.play("buildSound", 0.7)
  end,
})

local SLIT = pi / 3.4
W.condition("fortress_company", {
  every = 0.45,
  start = function(c)
    c.guns = K.laid("fortress_company", 60)
    for _, t in ipairs(c.guns) do t.hp, t.side, t.a, t.wait, t.arc = 700, "axis", pi, 0, SLIT end
  end,
  tick = K.guns.fire, on_explosion = K.guns.hit,
  sky = function(c)
    for _, t in ipairs(c.guns or {}) do
      g.setColor(0.1, 0.1, 0.11)
      g.setLineWidth(8)
      g.line(t.x + cos(t.a) * 34, t.y + sin(t.a) * 34, t.x + cos(t.a) * 62, t.y + sin(t.a) * 62)
      g.setColor(1, 0.4, 0.3, 0.13)
      g.arc("fill", t.x, t.y, 300, pi - SLIT, pi + SLIT)
    end
  end,
})

-- Seven minutes. --------------------------------------------------------------------------------------------------------
local BUTTON = { ready = 420, again = 40, warn = 4, r = 230, guards = 6 }
W.condition("da_big_red_button", {
  every = 0.5,
  start = function(c)
    local x, y = K.spot(0.86, 0.93)
    local ids, group = W.missions.put("axis", { { "mek", 1 }, { "slugga_boy", BUTTON.guards } }, x, y)
    c.x, c.y, c.id, c.group = x, y, ids[1], group and group.id
    if group then K.keep(group) end
  end,
  tick = function(c)
    if c.over or not c.id then return end
    local s = A.by_id(c.id)
    if not (s and A.fit(s)) then
      c.over, c.hit = true, nil
      K.tell("The Mek is dead, and nobody else knows how it works")
      return
    end
    if s.moving ~= 1 and apart(s, c.x, c.y) < 90 then s.flagged = max(s.flagged, 0) else QM.AI.move(s, c.x + 40, c.y, true) end
    if c.hit and W.now() >= c.hit.at then
      local h = c.hit
      c.hit, c.fired = nil, (c.fired or 0) + 1
      for i = 0, 6 do
        local a = i * 2 * pi / 6
        createExplosion(W.id("card_basilisk"), h.x + (i > 0 and cos(a) * 110 or 0), K.on_map(h.y + (i > 0 and sin(a) * 110 or 0)))
      end
      K.everybody(function(o) if apart(o, h.x, h.y) < BUTTON.r then K.takes(o, 130, "superweapon") end end)
      screenShake, screenShakeTimer = 6, 1.5
    elseif not c.hit and W.now() >= (c.next or BUTTON.ready) then
      local x, y = K.middle("allied")
      if not x then return end
      c.next, c.hit = W.now() + BUTTON.again, { x = x, y = y, r = BUTTON.r, from = W.now(), at = W.now() + BUTTON.warn }
      K.tell("The Mek has pressed the button")
    end
  end,
  goals = function(c, side, goal) if side == "allied" and c.id and not c.over then goal({ id = "mek", x = c.x, y = c.y, r = 120, act = "stand", weight = 1 }) end end,
  sky = function(c)
    if c.x then
      K.fill({ x = c.x, y = c.y, r = 58 }, { 0.25, 0.22, 0.2 })
      g.setColor(0.55, 0.5, 0.42)
      g.setLineWidth(12)
      g.line(c.x, c.y, c.x - 90, c.y - 24)
      g.setColor(0.3, 0.3, 0.3)
      g.circle("fill", c.x, c.y, 26)
      g.setColor(c.over and 0.3 or 1, 0.1, 0.05, c.over and 1 or 0.6 + 0.4 * sin(W.now() * 4))
      g.circle("fill", c.x, c.y, 13)
    end
    if c.hit then K.warning(c.hit, min(1, (W.now() - c.hit.from) / BUTTON.warn)) end
  end,
  screen = function(c, w) if not c.over and W.now() < BUTTON.ready then K.clock("Their superweapon is ready in", BUTTON.ready - W.now(), w) end end,
})

-- What you know, and whom. ----------------------------------------------------------------------------------------------
-- Everybody of theirs by unit, and where the first of them come from.
local SHOWN = 40
local WHERE = { flank_north = "from the north", flank_south = "from the south" }
W.condition("we_knew", {
  start = function(c)
    local n = {}
    for _, s in ipairs(A.all("axis")) do n[s.wh.unit] = (n[s.wh.unit] or 0) + 1 end
    for _, v in ipairs(player.deployedVehicles) do if v.faction == "axis" and v.wh and v.wh.unit then n[v.wh.unit] = (n[v.wh.unit] or 0) + 1 end end
    c.from = "straight at you"
    for _, w in ipairs(W.state.battle.queue.axis) do
      local e = w.entry
      n[e.unit] = (n[e.unit] or 0) + (e.n or 1)
      for _, id in ipairs({ e.leader, unpack(e.with or {}) }) do n[id] = (n[id] or 0) + 1 end
      local way = type(w.from) == "table" and w.from[1] or w.from
      if WHERE[way or ""] and not c.sure then c.from, c.sure = WHERE[way], true end
    end
    c.list = {}
    for id, k in pairs(n) do c.list[#c.list + 1] = { name = W.muster.item(id).name, n = k } end
    table.sort(c.list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
    if not c.sure then
      -- The side of the map that most of them stand on.
      local _, y = K.middle("axis")
      local h = QM.Camera.height()
      c.from = y and y < h * 0.4 and "from the north" or y and y > h * 0.6 and "from the south" or c.from
    end
  end,
  every = 1, tick = function() if W.now() < SHOWN then K.show_all("allied", A.all("axis"), 2) end end,
  screen = function(c)
    if W.now() > SHOWN or not c.list then return end
    local rows = min(16, #c.list)
    g.setColor(0, 0, 0, 0.7)
    g.rectangle("fill", 480, 84, 320, 66 + rows * 21)
    g.setFont(QM.UI.font(18))
    g.setColor(1, 0.85, 0.35)
    g.printf("What they have", 480, 92, 320, "center")
    g.setColor(1, 1, 1)
    for i = 1, rows do
      g.printf(c.list[i].name, 500, 96 + i * 21, 220, "left")
      g.printf(tostring(c.list[i].n), 700, 96 + i * 21, 80, "right")
    end
    g.setColor(1, 0.85, 0.35)
    g.printf("They attack " .. c.from .. ".", 480, 122 + rows * 21, 320, "center")
  end,
})

-- One side of the map where nobody of theirs gets in. Which one is the battle's seed's to say.
local function sealed(spec) return (spec.seed or 0) % 2 == 0 and "flank_north" or "flank_south" end
W.on("ready", function()
  local box = W.battle.box
  function W.battle.box(from, side)
    local way = type(from) == "table" and from[1] or from
    local spec = side == "axis" and way ~= nil and state("hatch_you_shut") and W.state.battle and W.state.battle.spec
    if spec and way == sealed(spec) then from = nil end
    return box(from, side)
  end
end, OWNER)
W.condition("hatch_you_shut", {
  start = function(c)
    c.way = sealed(W.state.battle.spec)
    K.tell(c.way == "flank_north" and "The tunnels in the north are sealed" or "The tunnels in the south are sealed")
  end,
  ground = function(c, x0, _, x1)
    if not c.way then return end
    local y = c.way == "flank_north" and 34 or QM.Camera.height() - 34
    for i = 1, 4 do
      local x = player.endLine * (i / 5)
      if x > x0 - 200 and x < x1 + 200 then
        K.fill({ x = x, y = y, r = 30 }, { 0.3, 0.27, 0.24 })
        g.setColor(0.6, 0.55, 0.45)
        g.setLineWidth(5)
        g.line(x - 22, y - 12, x + 22, y + 12)
        g.line(x - 22, y + 12, x + 22, y - 12)
        K.label("Sealed", x, c.way == "flank_north" and y + 34 or y - 56)
      end
    end
  end,
})

-- Theirs is led by one of the war's commanders. One who gets away is the first to come again.
local function commanders(army)
  local out = {}
  for id in pairs(W.armies[army].commanders or {}) do if W.data("commanders")[id] then out[#out + 1] = id end end
  table.sort(out)
  return out
end
local function led(spec)
  local mine = W.state.sides.axis
  if mine.commander then return mine.commander end
  local store = W.store("conditions")
  local list = commanders(mine.army)
  local again = store.away and store.away[mine.army]
  mine.commander = K.has(list, again) and again or list[W.rng("commander")(#list)]
  spec.sides.axis.commander = mine.commander
  return mine.commander
end
local function has_one(spec) return commanders(spec.sides.axis.army)[1] ~= nil end
local function his_name(id) return W.data("commanders")[id].name end
local function the_commander()
  for _, s in ipairs(A.all("axis")) do if s.wh.commander then return s end end
end
local LEFT = 0.25                      -- of his health: with less he leaves
local function gets_away(c)
  local s = the_commander()
  if s then c.id = s.id end
  if s and not c.away and s.health < s.maxHealth * LEFT and s.x > player.endLine - 120 then
    c.away = true
    W.battle.off(s)
    K.tell(his_name(c.who) .. " has got away. You'll meet again")
  elseif s and not c.away and s.health < s.maxHealth * LEFT then
    local group = G.of(s)
    if group then
      K.keep(group, 4)
      if not c.runs then
        c.runs = true
        K.order(group, { x = player.endLine - 40, y = s.y, run = true })
      end
    end
  end
end
local function remembers(c)
  local store = W.store("conditions")
  store.away = store.away or {}
  local s = c.id and A.by_id(c.id)
  store.away[W.side("axis").army] = c.who and (c.away or s and A.fit(s)) and c.who or nil
end
local function start_led(c)
  c.who = W.side("axis").commander
  if c.who then K.tell(his_name(c.who) .. " leads them") end
end
W.condition("known_face", { every = 1, fits = has_one, plan = function(_, spec) led(spec) end, start = start_led, tick = gets_away, stop = remembers })
W.condition("hes_back", {
  every = 1, fits = has_one, start = start_led, tick = gets_away, stop = remembers,
  plan = function(forces, spec)
    led(spec)
    K.counter(forces.axis, spec.sides.axis, K.answer(forces.allied), "hes_back")
  end,
})

-- A building with light in it, and what somebody has said there.
local SEARCH = { seconds = 6, tells = 25, more = 1.3 }
W.condition("last_broadcast", {
  every = 0.5,
  start = function(c)
    local best, near
    for _, o in ipairs(QM.Map.occupied()) do
      local b = o[1]
      if o[2] == "building" then
        local x, y = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
        local d = apart({ x = x, y = y }, player.endLine * 0.55, QM.Camera.height() / 2)
        if not near or d < near then best, near = b, d end
      end
    end
    local at = K.place("objective_b")
    c.box = best and { best[1] - 30, best[2] - 30, best[3] + 30, best[4] + 30 } or { at.x - 60, at.y - 60, at.x + 60, at.y + 60 }
    c.x, c.y, c.t = (c.box[1] + c.box[3]) / 2, (c.box[2] + c.box[4]) / 2, 0
    local list = {}
    for id, row in pairs(W.data("commanders")) do if row.army == "tyranids" then list[#list + 1] = id end end
    table.sort(list)
    local mine = W.side("axis").army == "tyranids" and W.side("axis").commander
    c.of = mine or K.any(list)
  end,
  tick = function(c, dt)
    if c.known then return end
    local inside = false
    for _, s in ipairs(A.all("allied")) do if K.inside(c, s.x, s.y) then inside = true break end end
    if not inside then return end
    c.t = c.t + dt
    if c.t < SEARCH.seconds then return end
    c.known = W.now()
    W.store("conditions").weakness = c.of
    K.tell("The last broadcast was about " .. his_name(c.of))
  end,
  goals = function(c, side, goal) if side == "allied" and c.x and not c.known then goal({ id = "broadcast", x = c.x, y = c.y, r = 80, act = "take", weight = 0.8 }) end end,
  lights = function(c) if c.x and not c.known then K.glow(c.x, c.y, 150, 1, 0.85, 0.5, 0.5 + 0.1 * sin(W.now() * 9)) end end,
  sky = function(c)
    if not c.x or c.known then return end
    K.label(c.t > 0 and ("Searching %d%%"):format(floor(c.t / SEARCH.seconds * 100)) or "Somebody has power here", c.x, c.box[2] - 26)
  end,
  screen = function(c, w)
    if not c.known or W.now() - c.known > SEARCH.tells then return end
    local text = W.data("commanders")[c.of].text
    g.setFont(QM.UI.font(17))
    local _, lines = QM.UI.font(17):getWrap(text, 640)
    g.setColor(0, 0, 0, 0.75)
    g.rectangle("fill", w / 2 - 340, 84, 680, 48 + #lines * 20)
    g.setColor(1, 0.85, 0.35)
    g.printf(his_name(c.of), w / 2 - 320, 92, 640, "center")
    g.setColor(1, 1, 1)
    g.printf(text, w / 2 - 320, 118, 640, "left")
  end,
})
-- Whoever knows a commander's weakness hits him harder, in this battle and in those after it.
QM.Damage.on(function(s, amount, source)
  if s.wh and s.wh.commander and s.faction == "axis" and source.by and source.by.faction == "allied" and W.state.battle and W.store("conditions").weakness == s.wh.commander then
    return amount * SEARCH.more
  end
end, W.id(OWNER))

-- Half of everything. What a kill is worth is for the campaign, which asks for W.conditions.lessons.
W.condition("skeleton_force", { points = { allied = 0.5, axis = 0.5 } })
--- How much a kill in a battle with these conditions teaches, times the usual.
function W.conditions.lessons(ids) return K.has(ids, "skeleton_force") and 2 or 1 end
