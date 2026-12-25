-- What the Orks' characters can do. characters.lua has who they are and what happens when one goes down.
local W = MnB40k
local A, G, O = W.army, W.groups, W.orks
local C, K = W.characters, O.kit
local OWNER = W.id("characters_orks")
local own, on, is, apart, find = C.own, C.on, C.is, C.apart, C.find
local cos, sin, max, min, pi, sqrt = math.cos, math.sin, math.max, math.min, math.pi, math.sqrt
local chance = W.rng("characters")
local function longer(s) return W.campaign_battle.longer(s) end
local function on_map(x, y) return max(40, min(player.endLine + 200, x)), max(30, min(QM.Camera.height() - 30, y)) end
local function words(s, text) if C.seen(s) then floatyText(s, text) end end

-- The numbers. Distances in pixels, times in seconds. -------------------------------------------------------------------
local BITE = { reach = 60, hurts = 150, heals = 90 }
local GADGET = { field = 15, moves = 450, takes = 90, throws = 140, fuse = 1.5 }
local WARNS = 10
local ARM = { reach = 200, more = 1.35, less = 0.7 }
local AFRAID = { near = 250, share = 0.5, after = 3, health = 0.3 }
local FINGERS = { hurt = 1 / 3, faster = 1.4 }
local IDEA = { lasts = 15, reach = 900 }

-- Gutzag: he bites, and whoever takes his job from him has it. -----------------------------------------------------------
local function in_front(s)
  local best, least
  A.near(s.x, s.y, BITE.reach, function(e, d) if not least or d < least then best, least = e, d end end, W.other(s.faction))
  return best
end
C.skill("gutzag", "wave_it_about", {
  aim = "none", cooldown = 20, reach = function() return BITE.reach end,
  can = function(s) return in_front(s) ~= nil end,
  run = function(s)
    local e = in_front(s)
    O.loose(s)
    O.face(s, e)
    O.pose(s, "attack2", 0.5)
    spawnBlood(e)
    QM.Sounds.play("cqcHit" .. chance(5), 0.8 * stepScale(e))
    A.hurt(e, BITE.hurts, { kind = "melee", by = s, pen = 3 })
    A.heal(s, BITE.heals)
    words(s, "CHOMP!")
  end,
  want = function(g)
    local s = K.leader(g)
    if s and A.fit(s) and in_front(s) then return s.health < s.maxHealth * 0.7 and 1 or 0.7 end
  end,
})
C.fallen.gutzag = function(s, by, how)
  local g = O.mob_of(s)
  if how == "takeover" and by and g and by ~= s and O.mob_of(by) == g then O.crown(g, by, true, s) end
end

-- Skabnik: his teeth, and what he hasn't tested. ----------------------------------------------------------------------------
C.tick("skabnik", function(s)
  if not W.state.battle or s.faction ~= "allied" then return end
  for _, w in ipairs(W.state.battle.queue[W.other(s.faction)]) do
    if not w.heard and w.at > W.now() and w.at - W.now() <= WARNS and W.now() > 1 then
      w.heard = true
      W.missions.say("Skabnik's teeth hurt. Enemy reinforcements arrive in ten seconds")
      return
    end
  end
end)
local GADGETS = {
  function(s)
    O.own(s).field = W.now() + GADGET.field + longer(s)
    words(s, "It's a force field!")
  end,
  function(s)
    local a, d = chance() * 2 * pi, GADGET.moves * (0.6 + 0.4 * chance())
    local list = {}
    A.near(s.x, s.y, GADGET.takes, function(o) if O.ork(o) and not o.wh.ride then list[#list + 1] = o end end, s.faction)
    local tx, ty = on_map(s.x + cos(a) * d, s.y + sin(a) * d)
    -- Nobody ends up in a wall, and those who came along stay round him.
    tx, ty = W.conditions.kit.free(tx, ty)
    local dx, dy = tx - s.x, ty - s.y
    for _, o in ipairs(list) do
      K.puff(o.x, o.y, 2)
      O.loose(o)
      o.x, o.y = W.conditions.kit.free(on_map(o.x + dx, o.y + dy))
      o.targetx, o.targety = o.x, o.y
      if o.wh.post then o.wh.post.x, o.wh.post.y = o.x, o.y end
      if o ~= s then o.confused = 1 end
      K.puff(o.x, o.y, 2)
    end
    W.sounds.play("warp", 0.8 * stepScale(s))
    words(s, "It's a teleporta!")
  end,
  function(s)
    local e = O.nearest_foe(s, s.faction, 600)
    local d = e and max(1, apart(s, e)) or 1
    local far = min(GADGET.throws, d)
    local x, y = s.x + (s.faction == "allied" and 1 or -1) * GADGET.throws, s.y
    if e then x, y = s.x + (e.x - s.x) / d * far, s.y + (e.y - s.y) / d * far end
    own(s).bomb = { x = x, y = y, at = W.now() + GADGET.fuse }
    words(s, "It's a bomb! Get it away!")
  end,
}
--- Switches one on: 1 a force field, 2 a teleporter, 3 a bomb.
function C.gadget(s, n)
  O.loose(s)
  O.pose(s, "mortar1", 0.6)
  own(s).tried = n
  GADGETS[n](s)
end
C.skill("skabnik", "tinker", {
  aim = "none", cooldown = 40,
  run = function(s) C.gadget(s, chance(#GADGETS)) end,
  want = function(g, view)
    local s = O.kit.leader(g)
    if s and K.foes(view, s.x, s.y, 350) then return 0.6 end
  end,
})
W.every(0.1, function()
  for _, s in ipairs(player.deployedTroops) do
    local bomb = s.wh and s.wh.person and s.wh.person.bomb
    if bomb and W.now() >= bomb.at then
      s.wh.person.bomb = nil
      createExplosion(W.id("bomb_squig"), bomb.x, bomb.y, s)
      K.puff(bomb.x, bomb.y, 6)
    end
  end
end, OWNER)

-- Dok Snikk: nobody wants to be operated on, and one who is dead can't say no. ------------------------------------------------
W.on("soldier_down", function(s)
  if not O.ork(s) or s.wh.character or O.own(s).gets_up then return end
  local dok = find("snikk", s.faction)
  if dok and apart(dok, s) <= AFRAID.near and chance() < AFRAID.share then O.own(s).gets_up = W.now() + AFRAID.after end
end, OWNER)
C.tick("snikk", function(s)
  for _, o in ipairs(player.deployedTroops) do
    local till = o.dead == 0 and o.faction == s.faction and O.ork(o) and O.own(o).gets_up
    if till and W.now() >= till and not A.fit(o) then
      O.own(o).gets_up = 1e9           -- once is enough for him
      if A.raise(o, AFRAID.health) then words(o, "I'm fine, Dok!") end
    end
  end
end)
local PARTS = {
  { "speed", "faster", "slower" }, { "skill", "a better shot", "a worse shot" }, { "maxHealth", "tougher", "weaker" }, { "maxMorale", "braver", "more scared" },
}
local function dead_ork(s, reach)
  local best, least
  for _, o in ipairs(player.deployedTroops) do
    if o.dead == 1 and o.faction == s.faction and O.ork(o) and A.unit(o) and not O.small(o) and not o.wh.character and o.x < 9999 then
      local d = apart(s, o)
      if d <= reach and (not least or d < least) then best, least = o, d end
    end
  end
  return best
end
C.skill("snikk", "up_ya_get", {
  aim = "none", cooldown = 45, reach = function() return ARM.reach end,
  can = function(s) return dead_ork(s, ARM.reach) ~= nil end,
  run = function(s)
    local o = dead_ork(s, ARM.reach)
    local better = chance(#PARTS)
    local worse = (better + chance(#PARTS - 1) - 1) % #PARTS + 1
    K.stands_up(o, 1, s)
    o[PARTS[better][1]], o[PARTS[worse][1]] = o[PARTS[better][1]] * ARM.more, o[PARTS[worse][1]] * ARM.less
    o.health, o.morale = o.maxHealth, o.maxMorale
    if not G.of(o) then G.make(o.faction, "mob", o) end
    words(o, PARTS[better][2]:gsub("^%l", string.upper) .. ", but " .. PARTS[worse][3])
  end,
  want = function(g)
    for _, s in ipairs(O.list(g)) do if is(s, "snikk") and dead_ork(s, ARM.reach) then return 0.7 end end
  end,
})

-- Fingers: he doesn't go down, he goes away. ---------------------------------------------------------------------------------
local function runs(s)
  local p = own(s)
  if p.runs then return end
  p.runs = true
  G.leave(s)
  s.speed, s.pinned, s.onFire = s.speed * FINGERS.faster, 0, 0
  O.say(s, "eek", true)
  W.missions.say(s.faction == "allied" and "Fingers has been hurt and runs away. He'll be back after the battle" or "Fingers has been hurt and runs away")
end
C.instead.fingers = function(s, amount)
  if own(s).runs then return 0 end
  if s.health - amount > s.maxHealth * FINGERS.hurt then return amount end
  runs(s)
  return max(0, min(amount, s.health - 11))
end
W.every(0.25, function()
  for _, side in ipairs({ "allied", "axis" }) do
    local s = find("fingers", side)
    if s and own(s).runs then
      local edge = side == "allied" and 40 or player.endLine + 120
      A.busy(s, 1)
      s.pinned = 0
      if math.abs(s.x - edge) > 60 then O.go(s, edge, s.y, true)
      elseif W.state.battle then W.battle.off(s) end
    end
  end
end, OWNER)
-- One mob for a while does exactly what it is told: orks.lua has what that means.
local function mob_near(s, x, y, reach)
  local best, least
  for _, g in ipairs(G.all(s.faction)) do
    local gx, gy = G.centre(g)
    if g.kind == "mob" and gx and #g.members > 1 then
      local d = sqrt((gx - x) ^ 2 + (gy - y) ^ 2)
      if d <= reach and (not least or d < least) then best, least = g, d end
    end
  end
  return best
end
C.skill("fingers", "oi_get_back_ere", {
  aim = "ground", range = IDEA.reach, cooldown = 60,
  can = function(s, x, y) return mob_near(s, x, y, 250) ~= nil end,
  run = function(s, x, y)
    local g = mob_near(s, x, y, 250)
    local m = O.mob(g)
    O.call_off(s.faction, g)
    m.obeys, m.off, m.argue, m.deaf, m.strays, g.itch = W.now() + IDEA.lasts + longer(s), nil, nil, nil, nil, 0
    O.pose(s, "flare3", 0.8)
    words(s, "I got an idea, boss!")
  end,
  want = function(g)
    local s = K.leader(g)
    for _, o in ipairs(s and G.all(g.side) or {}) do
      local x, y = G.centre(o)
      if o.kind == "mob" and x and o.mob and #o.members > 5 and apart(s, { x = x, y = y }) < IDEA.reach
        and (o.itch > 75 or (o.mob.argue or 0) > W.now() or (o.mob.deaf or 0) > W.now()) then return 0.7, x, y end
    end
  end,
})

-- What is drawn. --------------------------------------------------------------------------------------------------------
W.on("ready", function()
  QM.Camera.on_map(function()
    if not W.side("allied") then return end
    local g, now = love.graphics, W.now()
    for _, side in ipairs({ "allied", "axis" }) do
      local mek = find("skabnik", side)
      local bomb = mek and own(mek).bomb
      if bomb then
        g.setColor(0.15, 0.15, 0.15)
        g.circle("fill", bomb.x, bomb.y, 8)
        g.setColor(1, 0.3, 0.15, now * 6 % 1 > 0.5 and 1 or 0.3)
        g.setLineWidth(2)
        g.circle("line", bomb.x, bomb.y, 80 * (1 - max(0, bomb.at - now) / GADGET.fuse) + 8)
      end
      for _, mob in ipairs(W.side(side).army == "orks" and G.all(side) or {}) do
        local boss = mob.mob and on(mob.mob.obeys) and mob.leader and A.by_id(mob.leader)
        if boss and C.seen(boss) then
          -- A light over whoever has been given an idea.
          g.setColor(1, 0.95, 0.4, 0.75 + 0.2 * sin(now * 6))
          g.circle("fill", boss.x + 26, boss.y - 44, 6)
          g.setLineWidth(1.5)
          for i = 0, 5 do g.line(boss.x + 26 + cos(i * pi / 3) * 9, boss.y - 44 + sin(i * pi / 3) * 9, boss.x + 26 + cos(i * pi / 3) * 13, boss.y - 44 + sin(i * pi / 3) * 13) end
        end
      end
    end
    g.setColor(1, 1, 1)
  end, OWNER)
end, OWNER)
