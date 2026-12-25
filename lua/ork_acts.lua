-- What Orks do to each other. Each act gives a warning that can be seen and has an answer: heal the boss, walk somebody away,
-- send the mob at something, or have a Nob krump one of them. The rules are the same for either side.
local W = MnB40k
local A, O = W.army, W.orks
local own, crowd, say, pose, face, distance, chance = O.own, O.crowd, O.say, O.pose, O.face, O.distance, O.chance
local atan2, cos, sin, sqrt, min, max, floor, pi = math.atan2, math.cos, math.sin, math.sqrt, math.min, math.max, math.floor, math.pi

-- The numbers. ----------------------------------------------------------------------------------------------------------
-- How rowdy they are: how often it happens, how often it goes further than the warning, and whether anybody may die of it.
local ROWDY = {
  well_behaved = { often = 0.5, goes_on = 0.2, deaths = false },
  proppa = { often = 1, goes_on = 1, deaths = true },
  ladz = { often = 1.8, goes_on = 1, deaths = true },
}
local PEACE = 30           -- nothing of this in the first seconds of a fight
local REST = 12            -- seconds between two things on one side
local A_MINUTE = 60 * 30   -- one killed by his own side a minute for every thirty Orks
-- warn: seconds of warning. chance: in a second, while it could happen.
local TAKEOVER = { warn = 3, chance = 0.25, hurt = 1 / 3, near = 150, away = 220, kills = 3, title = "Takeover!" }
local SCRAP = { warn = 2.5, chance = 0.03, itch = 70, lasts = 9, calms = 45, bar = 6, health = 5, title = "Scrap" }
local BOSSES = { warn = 4, chance = 0.1, itch = 40, near = 200, alike = 1.25, lasts = 16, title = "Boss fight!" }
local IN_THE_WAY = { warn = 1.6, wait = 4, chance = 0.4, reach = 150, wide = 13, title = "In the way" }
local MINE = { warn = 2, near = 320, lasts = 40, argues = 2.5, title = "Dat's mine!" }
local GROT = { warn = 1.6, chance = 0.05, itch = 45, near = 70, watched = 250, throw = 170, shield = 6, title = "Grot!" }
local DAKKA = { chance = 0.3, warn = 1.2, lasts = 3, every = 0.12, wide = 14, title = "Dakka!" }

local function rowdy() return ROWDY[W.option("rowdiness")] or ROWDY.proppa end
local function sees_no_foe(s, reach) return not O.nearest_foe(s, s.faction, reach) end
local function count(side)
  local n = 0
  for _, s in ipairs(A.all(side)) do if O.ork(s) then n = n + 1 end end
  return n
end
--- Whether an Ork of this side may be killed by another now.
local function may_die(side)
  local c = crowd(side)
  return rowdy().deaths and W.now() - (c.killed or -1e9) >= A_MINUTE / max(1, count(side))
end
--- Whether they leave each other alone: in a Waaagh!, and as a fight begins.
local function peace(side)
  local contact = O.contact(side)
  return crowd(side).waaagh ~= nil or contact ~= nil and contact < PEACE
end

-- Whatever an Ork does to one of his own side comes through here. Past the limit he is left on his feet, just.
function O.own_hurt(s, amount, source)
  if source.kind == "takeover" or amount < s.health - 10 or not O.ork(source.by) then return amount end
  if not may_die(s.faction) then return max(0, s.health - 11) end
  local c = crowd(s.faction)
  c.killed, c.deaths = W.now(), (c.deaths or 0) + 1
  return amount + 10
end

-- Blows and shots of one Ork at another. --------------------------------------------------------------------------------
local function thump(a, b, amount, kind)
  face(a, b)
  pose(a, "attack2", 0.35)
  spawnBlood(b)
  QM.Sounds.play("cqcHit" .. chance(5), 0.6 * stepScale(b))
  A.hurt(b, amount, { kind = kind, by = a, pen = 3, paced = true })
end
--- One round out of his gun at a soldier or a spot, whoever that is. hits: whether it does.
local function bang(a, at, hits, kind)
  face(a, at)
  a.state, a.stateTimer, a.actionTimer, a.flagged = "fire", 0.15, 0.15, max(a.flagged, 5)
  local flash = {}
  addParticle(flash, "muzzleFlash", a.x, a.y, a.rotation)
  table.insert(player.particles, flash)
  local sound = _G[a.weapon.sound]
  if sound then
    local s = sound:clone()
    s:setVolume(gunScale(a) * 0.7)
    s:play()
  end
  if at.weapon then QM.Events.emit("soldier_fired", a, at, hits, at.x, at.y) end
  if hits then A.hurt(at, a.weapon.damage, { kind = kind or "shot", by = a, weapon = a.weapon.tag })
  else smallArmMiss(a, at, a.rotation) end
end
O.bang = bang
local function has_gun(s) return QM.Weapons.get(s.weapon.tag) == nil or QM.Weapons.get(s.weapon.tag).ranged ~= false end
local function blow(a, b, amount, kind)
  if has_gun(a) and distance(a, b) > 45 then bang(a, b, false) A.hurt(b, amount, { kind = kind, by = a, pen = 3, paced = true })
  else thump(a, b, amount, kind) end
end

-- The acts. -------------------------------------------------------------------------------------------------------------
-- Each is { warn, title, see = as the warning begins, off = whether it is off, run = what happens (false: nothing more),
-- step = then twice a second until it gives true, stop = whatever happened }. t is what it remembers, and is saved:
-- what, g (the mob), a and b (soldiers), at (when the warning is over), goes (whether it goes further).
local ACTS = {}
local function call_off(side, t, how)
  local c = crowd(side)
  for i, other in ipairs(c.acts) do if other == t then table.remove(c.acts, i) break end end
  local def = ACTS[t.what]
  local a, b = t.a and A.by_id(t.a), t.b and A.by_id(t.b)
  for _, s in ipairs({ a or false, b or false }) do
    if s and A.fit(s) then
      s.wh.busy = nil
      O.loose(s)
    end
  end
  for _, id in ipairs({ t.g or false, t.g2 or false }) do
    local g = id and W.groups.get(id)
    if g and g.mob then g.mob.ring = nil end
  end
  if def.stop then def.stop(t, a, b) end
  W.emit("ork_act", side, t.what, how, t)
end
--- Everything that is going on between Orks of this side stops, or only what is going on in one mob.
function O.call_off(side, g)
  local acts = { unpack(crowd(side).acts) }
  for _, t in ipairs(acts) do if not g or t.g == g.id or t.g2 == g.id then call_off(side, t, "off") end end
end
local function begin(side, what, g, a, b, more)
  local c, def = crowd(side), ACTS[what]
  local t = more or {}
  t.what, t.g, t.a, t.b, t.at, t.goes = what, g and g.id, a and a.id, b and b.id, W.now() + def.warn, chance() < rowdy().goes_on
  c.acts[#c.acts + 1], c.rest = t, W.now() + def.warn + REST / rowdy().often
  -- A boss who may lose his job can still do something about it.
  for _, s in ipairs({ a or false, what ~= "takeover" and b or false }) do
    if s then
      O.loose(s)
      O.stay(s)
      A.busy(s, def.warn + 0.6)
    end
  end
  if def.see then def.see(t, a, b, g) end
  W.emit("ork_act", side, what, "warning", t)
  return t
end
--- Starts one, for a story or a test: what, the mob and whom it is about. False while something else goes on in that mob.
function O.act(what, g, a, b, more)
  for _, t in ipairs(crowd(g.side).acts) do if t.g == g.id or t.g2 == g.id then return false end end
  return begin(g.side, what, g, a, b, more)
end
--- What goes on in a mob, in a word.
function O.act_of(g)
  for _, t in ipairs(crowd(g.side).acts) do if t.g == g.id or t.g2 == g.id then return ACTS[t.what].title end end
end

local function ambitious(s, boss)
  if s == boss or O.small(s) or O.trait(s).loyal or s.pinned == 1 then return false end
  if boss.wh.character and not O.trait(s).ambitious then return false end         -- only a Nob or another boss dares
  return s.wh.kills >= TAKEOVER.kills or O.trait(s).ambitious
end
ACTS.takeover = {
  warn = TAKEOVER.warn, title = TAKEOVER.title,
  see = function(_, a) say(a, "challenge", true) end,
  off = function(_, a, b) return b.health >= b.maxHealth * TAKEOVER.hurt or distance(a, b) > TAKEOVER.away or a.pinned == 1 end,
  run = function(t) t.till, t.turn, t.next = W.now() + 12, "a", 0 end,
  step = function(t, a, b, g)
    if W.now() > t.till then return true end
    if W.now() < t.next then return end
    if not has_gun(a) and distance(a, b) > 40 then
      O.go(a, b.x, b.y, true)
      A.busy(a, 1)
      A.busy(b, 1)
      return
    end
    local from, to = a, b
    if t.turn == "b" then from, to = b, a end
    local amount = has_gun(from) and 45 + chance(50) or 60 + chance(80)
    t.turn, t.next = t.turn == "a" and "b" or "a", W.now() + 0.8
    A.busy(a, 1.2)
    A.busy(b, 1.2)
    if amount >= to.health - 10 then
      -- Whoever goes for a captain who stands by himself (O.dares) isn't of his mob, so there is no job to give away. A captain never dies of it.
      local own_mob = a.wh.group == b.wh.group
      if rowdy().deaths and own_mob and not to.wh.captain then amount = to.health + 50
      else
        -- He keeps his life and loses the job.
        blow(from, to, max(0, to.health - 11), "takeover")
        O.knock_down(to, 4)
        if to == b and own_mob then O.crown(g, a, true) end
        t.won = from.id
        return true
      end
    end
    blow(from, to, amount, "takeover")               -- whoever kills a boss like this is the next: soldier_dead in orks.lua
    if not A.fit(to) then
      say(from, to == b and "won" or "still_boss", true)
      return true
    end
  end,
}

-- Two go at it, and the others stand round them.
local function ring(g, x, y, r)
  if g and g.mob then g.mob.ring = { x = x, y = y, r = r } end
end
local function brawl(t, a, b, each, enough)
  if W.now() > t.till then return true end
  if W.now() < t.next then return end
  if distance(a, b) > 34 then
    O.go(a, b.x, b.y, true)
    O.go(b, a.x, a.y, true)
  else
    local from, to = a, b
    if t.turn == "b" then from, to = b, a end
    t.turn, t.next = chance(2) == 1 and "a" or "b", W.now() + 0.4 + chance() * 0.4
    thump(from, to, min(each * (0.6 + chance() * 0.8), max(0, to.health - 12)), "scrap")
    if to.health <= to.maxHealth * enough then
      t.won, t.lost = from.id, to.id
      return true
    end
  end
  A.busy(a, 1.2)
  A.busy(b, 1.2)
end
ACTS.scrap = {
  warn = SCRAP.warn, title = SCRAP.title,
  see = function(t, a, b, g)
    t.shove = true
    ring(g, (a.x + b.x) / 2, (a.y + b.y) / 2, 40 + #g.members * 2)
    say(a, "shove", true)
  end,
  off = function(_, a, b) return distance(a, b) > 160 or not sees_no_foe(a, 700) end,
  run = function(t) t.till, t.next, t.turn = W.now() + SCRAP.lasts, 0, "a" end,
  step = function(t, a, b, g)
    if not brawl(t, a, b, 16, 0.45) then return end
    local won, lost = A.by_id(t.won or t.a), A.by_id(t.lost or t.b)
    O.knock_down(lost, 2.5)
    if not own(won).tough then
      own(won).tough = true
      O.grow(won, SCRAP.health, 0.03)
    end
    pose(won, "flare3", 1.2)
    say(won, "won_scrap", true)
    g.itch = max(0, g.itch - SCRAP.calms)
    O.add_to_bar(g.side, SCRAP.bar)
    if chance(3) == 1 then O.drop(g.side, lost.x, lost.y, "teef") end
    return true
  end,
}
ACTS.boss_fight = {
  warn = BOSSES.warn, title = BOSSES.title,
  see = function(t, a, b, g)
    local x, y, other = (a.x + b.x) / 2, (a.y + b.y) / 2, W.groups.get(t.g2)
    local r = 60 + (#g.members + #other.members) * 1.6
    ring(g, x, y, r)
    ring(other, x, y, r + 22)
    say(a, "challenge", true)
    O.shout(O.list(g), 1.5)
    O.shout(O.list(other), 1.5)
  end,
  -- An order to either mob is enough.
  off = function(t, a, b)
    local g, other = W.groups.get(t.g), W.groups.get(t.g2)
    return not (g and other) or g.mob.going or other.mob.going or distance(a, b) > BOSSES.near * 1.5 or not sees_no_foe(a, 700)
  end,
  run = function(t) t.till, t.next, t.turn = W.now() + BOSSES.lasts, 0, "a" end,
  step = function(t, a, b, g)
    if not brawl(t, a, b, 30, 0.4) then return end
    local other = W.groups.get(t.g2)
    if not t.won then t.won, t.lost = t.a, t.b if b.health / b.maxHealth > a.health / a.maxHealth then t.won, t.lost = t.b, t.a end end
    local won, lost = A.by_id(t.won), A.by_id(t.lost)
    local mine, his = g, other
    if t.won == t.b then mine, his = other, g end
    O.knock_down(lost, 3)
    -- He is hurt, but nobody goes for him over this.
    won.health = max(won.health, won.maxHealth * 0.6)
    pose(won, "flare3", 1.5)
    say(won, "won", true)
    g.itch, other.itch = 0, 0
    g.mob.ring, other.mob.ring = nil, nil
    if #g.members + #other.members <= 30 and not O.never_merges(g.side) then
      W.groups.join(mine, his)
      W.emit("mobs_joined", mine, his)
    end
    return true
  end,
}

local function in_line(a, x, y, s, reach)
  local dx, dy = x - a.x, y - a.y
  local d = max(1, sqrt(dx * dx + dy * dy))
  local along = ((s.x - a.x) * dx + (s.y - a.y) * dy) / d
  return along > 18 and along < reach and math.abs((s.x - a.x) * dy - (s.y - a.y) * dx) / d < IN_THE_WAY.wide
end
O.in_line = in_line
ACTS.in_the_way = {
  warn = IN_THE_WAY.warn, title = IN_THE_WAY.title,
  see = function(_, a, b)
    b.wh.busy = nil
    O.loose(b)
    face(a, b)
    pose(a, "flare3", 1)
    say(a, "in_the_way", true)
  end,
  off = function(t, a, b) return not in_line(a, t.x, t.y, b, IN_THE_WAY.reach + 30) end,
  run = function(_, a, b)
    local d = max(1, distance(a, b))
    bang(a, b, true, "in_the_way")
    if A.fit(b) then
      O.knock_down(b, 1.5)
      O.slide(b, -(b.y - a.y) / d * 34, (b.x - a.x) / d * 34, 0.3)
    end
    return false
  end,
}

-- Things worth having. They lie on the ground and are saved with the battle.
local function drop(side, x, y, what)
  local c = crowd(side)
  c.items = c.items or {}
  c.items[#c.items + 1] = { x = x, y = y, what = what, t = W.now() }
  return c.items[#c.items]
end
O.drop = drop
local function item(t)
  for i, it in ipairs(crowd(t.side).items or {}) do if it.t == t.item and it.x == t.x then return it, i end end
end
local GIVES = {
  teef = function(s) if W.cards then W.cards.gain(s.faction, 1, s.x, s.y) end end,
  hat = function(s)
    s.skill = s.skill + 6
    O.grow(s, 25, 0.06)
  end,
}
ACTS.dats_mine = {
  warn = MINE.warn, title = MINE.title,
  see = function(t, a, b)
    face(a, t)
    if b then face(b, t) end
    say(a, "mine", true)
  end,
  off = function(t) return item(t) == nil end,
  run = function(t) t.till, t.next = W.now() + 10, 0 end,
  step = function(t, a, b)
    if W.now() > t.till then return true end
    for _, s in ipairs({ a, b or a }) do
      A.busy(s, 1.2)
      if distance(s, t) > 16 then O.go(s, t.x, t.y, true) end
    end
    local first = distance(a, t) < 20 and a or b and distance(b, t) < 20 and b
    if not first then return end
    local other = first == a and b or first == b and a
    if other and distance(first, other) < 60 and not t.argued then
      t.argued = W.now() + MINE.argues
      say(other, "mine", true)
    end
    if t.argued and W.now() < t.argued and other then
      local from, to = first, other
      if chance(2) == 1 then from, to = to, from end
      if distance(from, to) < 45 then thump(from, to, chance(6), "scrap") end
      return
    end
    local it, i = item(t)
    if it then
      table.remove(crowd(t.side).items, i)
      if GIVES[it.what] then GIVES[it.what](first)
      else weaponCreator(first.weapon, "wh_" .. it.what) end
      pose(first, "flare3", 1)
      say(first, "got_it", true)
    end
    t.won = first.id
    return true
  end,
}

-- What becomes of a Grot. a is the Boy, b the Grot, how: "shield", "throw" or "eat".
ACTS.grot = {
  warn = GROT.warn, title = GROT.title,
  see = function(_, a, b)
    face(a, b)
    face(b, a)
    say(b, "eek", true)
  end,
  off = function(_, a, b) return distance(a, b) > GROT.near * 1.6 end,
  run = function(t, a, b)
    if t.how == "shield" then
      own(a).shield, own(a).shield_till = b.id, W.now() + GROT.shield
      t.till = W.now() + GROT.shield
      say(a, "shield")
      return
    elseif t.how == "throw" then
      local foe = O.nearest_foe(a, a.faction, 900)
      local dir = foe and atan2(foe.y - a.y, foe.x - a.x) or chance() * 2 * pi
      face(a, { x = a.x + cos(dir) * 50, y = a.y + sin(dir) * 50 })
      pose(a, "fragThrow2", 0.5)
      b.x, b.y = a.x + cos(dir) * 14, a.y + sin(dir) * 14
      O.slide(b, cos(dir) * GROT.throw, sin(dir) * GROT.throw, 0.7)
      O.knock_down(b, 2.2)
      say(a, "throw")
      local g = O.mob_of(a)
      if g then g.itch = max(0, g.itch - 25) end
      W.after(0.7, function() if A.fit(b) then A.hurt(b, 8, { kind = "fall", by = a }) end end, "orks")
      return false
    end
    -- Eaten, when the limit lets him.
    if may_die(a.faction) then
      b.x, b.y = a.x + 10, a.y
      thump(a, b, b.health + 10, "eaten")
      A.heal(a, 40)
      say(a, "eat")
      local g = O.mob_of(a)
      if g then g.itch = max(0, g.itch - 25) end
    end
    return false
  end,
  -- He is held where the shots come from.
  step = function(t, a, b)
    if W.now() > t.till then return true end
    local foe = O.nearest_foe(a, a.faction, 900)
    if foe then
      local d = max(1, distance(a, foe))
      b.x, b.y = a.x + (foe.x - a.x) / d * 14, a.y + (foe.y - a.y) / d * 14
      b.targetx, b.targety = b.x, b.y
      face(b, foe)
    end
    A.busy(b, 1)
  end,
  stop = function(_, a) if a then own(a).shield, own(a).shield_till = nil, nil end end,
}

-- He goes on firing at whatever stands behind the one he has just shot.
ACTS.dakka = {
  warn = DAKKA.warn, title = DAKKA.title,
  see = function(t, a)
    t.till, t.a_x, t.a_y = W.now() + DAKKA.warn + DAKKA.lasts, a.x, a.y
    say(a, "dakka", true)
  end,
  off = function(_, a) return a.pinned == 1 end,
  run = function() end,
  step = function(t) return W.now() > t.till end,
}
local since = {}
local function keep_firing(t, a, dt)
  since[t] = (since[t] or 0) + dt
  if since[t] < DAKKA.every then return end
  since[t] = 0
  A.busy(a, 0.5)
  local dir = atan2(t.y - a.y, t.x - a.x) + (chance() - 0.5) * 0.12
  local reach = a.weapon.range
  local spot = { x = a.x + cos(dir) * reach, y = a.y + sin(dir) * reach }
  -- The first second only makes a noise.
  if W.now() >= t.at and chance(5) == 1 then
    local best, least
    A.near(a.x, a.y, reach, function(s, d)
      if s ~= a and (not least or d < least) and d > distance(a, t) * 0.8 and in_line(a, spot.x, spot.y, s, reach) then best, least = s, d end
    end)
    if best then return bang(a, best, true, "shot") end
  end
  bang(a, spot, false)
end

QM.Damage.on(function(s, amount, source)
  if not O.ork(s) or source.kind ~= "shot" or not own(s).shield then return end
  local grot = A.by_id(own(s).shield)
  if not grot or not A.fit(grot) or W.now() > own(s).shield_till then return end
  A.hurt(grot, amount, { kind = "shot", by = source.by, weapon = source.weapon, paced = true })
  return 0
end, W.id("orks_shield"))

--- Somebody near a boss who has nobody of his own goes for his job when he is badly hurt: the captain of Free Play. True when one does.
function O.dares(boss, dt)
  if boss.health >= boss.maxHealth * TAKEOVER.hurt or O.trait(boss).unchallenged or chance() >= TAKEOVER.chance * rowdy().often * dt then return false end
  local best, near
  for _, o in ipairs(A.all(boss.faction)) do
    local d = distance(boss, o)
    if d < TAKEOVER.near and o.wh.group ~= boss.wh.group and O.ork(o) and not o.wh.ride and not A.busy(o) and ambitious(o, boss) and (not near or d < near) then best, near = o, d end
  end
  local g = best and W.groups.of(best)
  return g ~= nil and O.act("takeover", g, best, boss) ~= false
end

-- When they happen. -----------------------------------------------------------------------------------------------------
local function mate_near(s, list, reach, fits)
  local best, least
  for _, o in ipairs(list) do
    local d = distance(s, o)
    if o ~= s and d < reach and not A.busy(o) and (not least or d < least) and fits(o) then best, least = o, d end
  end
  return best
end
local function grown(o) return not O.small(o) end
local function unwatched(s)
  local watched = false
  A.near(s.x, s.y, GROT.watched, function(o) watched = O.trait(o).minds_grots or false return watched end, s.faction)
  return not watched
end

-- A look at one mob, once a second.
local function watch(side, g, list, dt)
  local r, m, now = rowdy(), g.mob, W.now()
  local boss = g.leader and O.boss_of(g)
  if not boss or not A.fit(boss) or m.off then return end
  local function likely(p) return chance() < p * r.often * dt end
  -- The top job first: nothing else waits for it.
  if boss.health < boss.maxHealth * TAKEOVER.hurt and not O.trait(boss).unchallenged and not own(boss).hat and likely(TAKEOVER.chance) then
    local a = mate_near(boss, list, TAKEOVER.near, function(o) return ambitious(o, boss) end)
    if a then return begin(side, "takeover", g, a, boss) end
  end
  if now < (crowd(side).rest or 0) then return end
  local quiet = sees_no_foe(boss, 900) and not O.fighting(boss, 6)
  if quiet and not m.going then
    -- Da Biggest Hat: nobody in his own mob challenges him, but every other boss wants it.
    local hat = own(boss).hat
    if (g.itch >= BOSSES.itch or hat) and not m.band and likely(BOSSES.chance * (hat and 2 or 1)) then
      for _, other in ipairs(W.groups.all(side)) do
        local b = other ~= g and other.kind == "mob" and other.mob and not other.mob.band and not other.mob.going and other.leader and O.boss_of(other)
        if b and A.fit(b) and (other.itch >= BOSSES.itch or hat) and grown(b) and grown(boss) and distance(boss, b) < BOSSES.near
          and (hat or not O.gives_in(boss, b) and not O.gives_in(b, boss)) and not O.act_of(other) then
          return begin(side, "boss_fight", g, boss, b, { g2 = other.id })
        end
      end
    end
    if g.itch >= SCRAP.itch and likely(SCRAP.chance + (g.itch >= 95 and 0.3 or 0)) then
      local a = list[chance(#list)]
      local b = grown(a) and a ~= boss and not A.busy(a) and mate_near(a, list, 90, function(o) return grown(o) and o ~= boss end)
      if b then return begin(side, "scrap", g, a, b) end
    end
  end
  for _, a in ipairs(list) do
    if not A.busy(a) and grown(a) then
      if a.aim == 1 and a.pinned == 0 and has_gun(a) then
        local target = a.targetPointer ~= 0 and A.by_id(a.targetPointer)
        local b = target and mate_near(a, list, IN_THE_WAY.reach, function(o) return o ~= boss and in_line(a, target.x, target.y, o, IN_THE_WAY.reach) end)
        local o = own(a)
        if not b then o.blocked = nil
        elseif not o.blocked or o.blocked.id ~= b.id then o.blocked = { id = b.id, since = now }
        elseif now - o.blocked.since >= IN_THE_WAY.wait and likely(IN_THE_WAY.chance) then
          o.blocked = nil
          return begin(side, "in_the_way", g, a, b, { x = target.x, y = target.y })
        end
      end
      local bored = g.itch >= GROT.itch and quiet
      local shot = O.fighting(a, 2) and a.health < a.maxHealth * 0.7
      if (bored or shot) and likely(GROT.chance * (shot and 3 or 1)) then
        local grot
        A.near(a.x, a.y, GROT.near, function(s) grot = O.small(s) and A.unit(s).id == "gretchin" and not A.busy(s) and s end, side)
        if grot and unwatched(grot) then
          return begin(side, "grot", g, a, grot, { how = shot and "shield" or chance(3) == 1 and "eat" or "throw" })
        end
      end
    end
  end
end

local function worth_having(side, c)
  for i = #(c.items or {}), 1, -1 do
    local it = c.items[i]
    if W.now() - it.t > MINE.lasts then table.remove(c.items, i)
    elseif not it.taken and W.now() - it.t > 0.7 then
      local near = {}
      A.near(it.x, it.y, MINE.near, function(s, d)
        if O.ork(s) and grown(s) and not A.busy(s) and s.pinned == 0 then near[#near + 1] = { s = s, d = d } end
      end, side)
      if #near > 0 then
        table.sort(near, function(a, b) return a.d < b.d end)
        it.taken = true
        return begin(side, "dats_mine", O.mob_of(near[1].s), near[1].s, near[2] and near[2].s, { x = it.x, y = it.y, item = it.t, side = side })
      end
    end
  end
end

--- What goes on between the Orks of one side, twice a second.
function O.step_acts(side, c, dt)
  local now = W.now()
  if peace(side) then
    O.call_off(side)
    return
  end
  for _, t in ipairs({ unpack(c.acts) }) do
    local def = ACTS[t.what]
    local a, b, g = t.a and A.by_id(t.a), t.b and A.by_id(t.b), t.g and W.groups.get(t.g)
    if not (a and A.fit(a)) or t.b and not (b and A.fit(b)) then call_off(side, t, "over")
    elseif not t.on then
      if def.off(t, a, b) then call_off(side, t, "off")
      elseif now >= t.at then
        if not t.goes then call_off(side, t, "off")
        else
          t.on = true
          W.emit("ork_act", side, t.what, "on", t)
          if def.run(t, a, b, g) == false then call_off(side, t, "over") end
        end
      elseif t.shove then
        local from, to = a, b
        if chance(2) == 1 then from, to = b, a end
        O.shove(from, to)
      end
    elseif def.step(t, a, b, g) then call_off(side, t, "over") end
  end
  c.look = (c.look or 0) + dt
  if c.look < 1 then return end
  local passed = c.look
  c.look = 0
  if now >= (c.rest or 0) and c.items and c.items[1] and worth_having(side, c) then return end
  for _, g in ipairs(W.groups.all(side)) do
    if g.kind == "mob" and g.mob and not O.act_of(g) then watch(side, g, O.list(g), passed) end
  end
end

--- Somebody with a big gun has just shot his man, and may like it too much to stop.
function O.enjoys_it(s, victim)
  local side = s.faction
  if s.weapon.ammo < 2 or peace(side) or W.now() < (crowd(side).rest or 0) or A.busy(s) or chance() > DAKKA.chance * rowdy().often then return end
  begin(side, "dakka", O.mob_of(s), s, nil, { x = victim.x, y = victim.y })
end

W.on("soldier_dead", function(s, by, how)
  if s.x >= 10000 then return end
  local unit = A.unit(s)
  -- What a leader or a Flash Git leaves is worth having for any Orks near.
  local what = unit and (unit.id == "flash_git" and "snazzgun" or unit.army ~= "orks" and (unit.commands or unit.leads or unit.id == W.armies[unit.army].roles.leader) and "hat")
  if how == "takeover" then what = what or "teef" end
  if not what then return end
  local side = O.ork(s) and s.faction or by and O.ork(by) and by.faction
  if side then drop(side, s.x, s.y, what) end
end, "orks")
W.on("battle_start", function() since = {} end, "orks")

W.every(0.001, function(dt)
  for _, side in ipairs({ "allied", "axis" }) do
    if W.side(side) and W.side(side).army == "orks" then
      for _, t in ipairs(crowd(side).acts) do
        local a, b = A.by_id(t.a), t.b and A.by_id(t.b)
        if t.what == "dakka" and a and A.fit(a) then keep_firing(t, a, dt)
        elseif not t.on and t.what == "takeover" and a and b then face(a, b) end      -- he stares
      end
    end
  end
end, "orks")

-- What is drawn: a mark over whoever is about to do something, and the things on the ground. ----------------------------
local MARK = { takeover = { 1, 0.2, 0.15 }, boss_fight = { 1, 0.2, 0.15 } }
W.on("ready", function()
  QM.Draw.at("lights", function()
    if not W.side("allied") then return end
    local g = love.graphics
    for _, side in ipairs({ "allied", "axis" }) do
      for _, t in ipairs(W.side(side).army == "orks" and crowd(side).acts or {}) do
        for _, id in ipairs({ t.a or false, (t.what == "boss_fight" or t.what == "scrap") and t.b or false }) do
          local s = id and A.by_id(id)
          if s and A.fit(s) and (side == "allied" or s.flagged > 0) then
            local bob = sin(W.now() * 9) * 2
            local c = MARK[t.what] or { 1, 0.8, 0.2 }
            g.setColor(0, 0, 0, 0.85)
            g.rectangle("fill", s.x + 15, s.y - 41 + bob, 8, 21)
            g.setColor(c[1], c[2], c[3])
            g.rectangle("fill", s.x + 17, s.y - 39 + bob, 4, 11)
            g.rectangle("fill", s.x + 17, s.y - 26 + bob, 4, 4)
          end
        end
      end
    end
    g.setColor(1, 1, 1)
  end, W.id("ork_acts"))
  QM.Camera.on_map(function()
    if not W.side("allied") then return end
    local g = love.graphics
    for _, side in ipairs({ "allied", "axis" }) do
      for _, it in ipairs(W.side(side).army == "orks" and crowd(side).items or {}) do
        local shine = 0.35 + 0.2 * sin(W.now() * 5)
        g.setColor(1, 0.9, 0.4, shine)
        g.circle("fill", it.x, it.y, 13)
        g.setColor(1, 1, 1)
        local gun = _G["side_wh_" .. it.what]
        if gun then g.draw(gun, it.x, it.y, 0.4, 0.5, 0.5, gun:getWidth() / 2, gun:getHeight() / 2)
        elseif it.what == "hat" then
          g.setColor(0.12, 0.14, 0.12)
          g.ellipse("fill", it.x, it.y, 8, 6)
          g.setColor(0.75, 0.62, 0.2)
          g.ellipse("line", it.x, it.y, 5, 3.5)
        else
          g.setColor(0.95, 0.92, 0.8)
          for i = -1, 1 do g.polygon("fill", it.x + i * 5 - 2, it.y - 3, it.x + i * 5 + 2, it.y - 3, it.x + i * 5, it.y + 4) end
        end
      end
    end
    g.setColor(1, 1, 1)
  end, W.id("ork_acts"))
end, "orks")

return O
