-- What the battles of the Orks' story share. da_big_door.lua beside this folder puts them together.
local W = MnB40k
local A, G, S = W.army, W.groups, W.story_battles
local g = love and love.graphics
local cos, sin, max, min, sqrt = math.cos, math.sin, math.max, math.min, math.sqrt
local K = {}

local HIDDEN = W.id("prey_hidden")                  -- the buff of a hunt's prey
local HAT = W.id("nobody_looks_twice")
local LADEN = 12                                    -- percent slower for each thing somebody carries
if QM then
  QM.Buffs.define(HAT, { name = "Nobody looks twice", stealth = 100, time = "lasting", stack = false })
  for n = 1, 5 do QM.Buffs.define(W.id("carries_" .. n), { name = "Carrying something heavy", move_bonus = -LADEN * n, time = 1.2, stack = false }) end
end

function K.apart(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
--- How many of a side stand within r of a spot.
function K.count(p, r, side)
  local n = 0
  A.near(p.x, p.y, r, function(s) if not s.wh.uncounted then n = n + 1 end end, side)
  return n
end
function K.paint(r, green, b, a) g.setColor(r, green, b, a or 1) end
--- One of the last battle's lines by its id, or nil. Only for its side when one is given.
function K.line(id, side)
  for _, l in ipairs(S.facts().last or {}) do if l.id == id and (not side or l.side == side) then return l end end
end
function K.car(id) for _, v in ipairs(player.deployedVehicles) do if v.id == id and v.dead ~= 1 then return v end end end
--- For a moment's `on`: the one a group of the battle's people is about can't fight any more, whoever is left of his.
function K.fell(id)
  return function()
    local first = S.ids(id)[1]
    local s = first and A.by_id(first)
    return first and not (s and A.fit(s))
  end
end
--- A vehicle that drives somewhere by itself, whoever leads its side.
function K.drives(v, x, y)
  local group = G.of(v)
  v.immobilized = 0
  if not group or group.order and math.abs(group.order.x - x) < 60 then return end
  group.still = nil
  G.order(group, { x = x, y = y, run = true })
  group.still = W.now() + 1e6
end
--- Whoever a battle's people are in the campaign's roster, or nil.
function K.roster(id) for _, p in ipairs(W.state.battle.people) do if p.id == id then return p.roster end end end
function K.rename(s, name)
  s.name = name
  if G.of(s) then G.of(s).name = name end
  for _, p in ipairs(W.state.battle.people) do if p.id == s.id then p.name = name end end
end

--- Whether all of these tasks are done, and then the player has won.
function K.all_done(m, ids, text)
  for _, id in ipairs(ids) do if not (m.task(id) and m.task(id).state == "done") then return false end end
  m.over("allied", { text, "" })
  return true
end
--- A task that only some people can do: when none of them is left, anybody can, and it takes longer.
function K.anybody(m, id, seconds, text)
  local t = m.task(id)
  if not (t and t.state == "open" and t.who) then return end
  for _, who in ipairs(t.who) do
    local s = A.by_id(who)
    if s and A.fit(s) and not (s.wh.person and s.wh.person.runs) then return end
  end
  t.who, t.seconds, t.text = nil, seconds, { text, false }
end
--- Whoever carries some of these is slower, and one who carries something heavy as if it were `heavy` of them.
function K.laden(m, items, heavy)
  local loads = {}
  for _, id in ipairs(items) do
    local e = m.item(id)
    if e and e.by then loads[e.by] = (loads[e.by] or 0) + (heavy or 1) end
  end
  for id, n in pairs(loads) do
    local s = A.by_id(id)
    if s then QM.Buffs.give(s, W.id("carries_" .. min(5, n))) end
  end
end
--- One shell on somebody of a side who is on the field, near him.
function K.shell(m, side, what, stray, from)
  local all, rng = A.all(side), W.rng("missions")
  local s = all[1] and all[rng(#all)]
  if not s then return end
  if from then W.cards.kit.hear("howitzerFireFar", from.x, from.y) end
  W.cards.kit.drop(W.other(side), 3, what or "card_mortar", s.x + rng(2 * stray) - stray, s.y + rng(2 * stray) - stray)
end

--- Everybody on the player's side looks as if he belonged there, or not any more. Those who are led by nobody else keep their mouths shut.
function K.pass(on)
  for _, s in ipairs(A.all("allied")) do
    if on and not QM.Buffs.has(s, HAT) then QM.Buffs.give(s, HAT)
    elseif not on and QM.Buffs.has(s, HAT) then QM.Buffs.remove(s, HAT) end
  end
  -- They keep their guns down until they're found out, or told otherwise.
  for _, group in ipairs(G.all("allied")) do
    if on ~= (group.pretends or false) then
      group.pretends = on
      G.fire(group, on and "hold" or "will")
    end
  end
end
--- Mobs that keep still for once.
function K.hush() for _, group in ipairs(G.all("allied")) do if group.kind == "mob" then group.itch = 0 end end end

-- The ring. -------------------------------------------------------------------------------------------------------------------------
--- Gives the two in the ring of krump_da_boss their names, and the player's own boss his place there if he has come along.
function K.ring(m, theirs, health)
  local own, name = m.own, S.facts().parts.gutzag or "Gutzag Ironjaw"
  local him, mine = A.by_id(own.boss.axis), A.by_id(own.boss.allied)
  him.maxHealth, him.health = health, health
  K.rename(him, theirs)
  for _, p in ipairs(W.state.battle.people) do
    local s = p.side == "allied" and p.name == name and p.id ~= mine.id and A.by_id(p.id)
    if s and A.fit(s) and not s.wh.ride then
      W.battle.off(mine)
      K.steps_in(m, s, mine.maxHealth)
      s.x, s.y = own.ring.x - 110, own.ring.y
      mine = s
      break
    end
  end
  K.rename(mine, name)
  m.count("fighter", K.roster(mine.id))
  m.task("krump_allied").name, m.task("krump_axis").name = theirs, name
  m.task("krump_axis").who = { mine.id }
  local lost = name .. " is down. The other one is in charge now."
  m.task("krump_axis").wins, m.task("krump_axis").text = { lost, lost }, { false, "Keep " .. name .. " on his feet, or you aren't in charge any more." }
  if m.task("krump_allied").wins then m.task("krump_allied").wins = { theirs .. " is down, and everybody saw it.", "" } end
  return him, mine
end
local SLUGS = { every = 8, allied = { 27, 14 }, axis = { 16, 14 }, reach = 110 }        -- at least so much, and by chance so much more
--- Twice a second: the two in the ring hit each other properly now and then. Two bosses who only fence would be at it for half an hour.
function K.slug(m)
  local own = m.own
  local a, b = A.by_id(own.boss.allied), A.by_id(own.boss.axis)
  if W.now() < (own.slugs or 6) or not (a and b and A.fit(a) and A.fit(b)) or K.apart(a, b) > SLUGS.reach then return end
  own.slugs = W.now() + SLUGS.every
  local rng = W.rng("story")
  for side, pair in pairs({ allied = { a, b }, axis = { b, a } }) do
    if A.fit(pair[1]) and A.fit(pair[2]) then
      W.orks.shove(pair[1], pair[2])
      A.hurt(pair[2], SLUGS[side][1] + rng(SLUGS[side][2]), { kind = "melee", by = pair[1], pen = 3, paced = true })
    end
  end
end
--- From now on he is the one who fights in the ring for the player.
function K.steps_in(m, s, health)
  G.leave(s)
  G.make("allied", "solo", s)
  s.maxHealth = max(s.maxHealth, health)
  s.health = s.maxHealth
  m.own.boss.allied = s.id
  m.count("fighter", K.roster(s.id))
end

-- A beast. --------------------------------------------------------------------------------------------------------------------------
--- Something huge that bites whoever is close, on any side: o = { name, health, armour }. Nobody leads it but the battle, and K.draw_beast
--- draws it, because no squig in the pack is as large as that.
function K.beast(m, x, y, o)
  local s = A.spawn("squig_herd", "axis", x, y, { name = o.name })
  s.wh.armour, s.maxHealth, s.health = o.armour, o.health, o.health
  s.wh.uncounted = true
  QM.Bodies.set(s, { hit_chance = 2.5, obstruction = 0 })
  A.look(s, 0.05)
  table.insert(W.state.battle.people, { id = s.id, side = "axis", unit = "squig_herd", name = o.name })
  return s
end
--- Somebody changes over. The game knows two sides, and whoever fights everybody is always on the one that isn't his whom he is after.
function K.sides(s, side)
  if s.faction == side then return end
  s.faction, s.targetPointer = side, 0
  if not s.creature then s.tag = side == "allied" and "grunt" or "axis" end
end
--- Twice a second: it goes for whoever is this near, friend or enemy, and bites whoever is in front of its mouth. True while there is
--- somebody. The teeth of a squig are no use to something of that size, so this is what it does to him.
function K.bites(s, near, hurts)
  local prey, mouth = false, nil
  A.near(s.x, s.y, near, function(e, d)
    if e == s or e.wh.wild then return end
    prey = true
    if d < 95 then mouth = e return true end
  end)
  if mouth then
    spawnBlood(mouth)
    A.hurt(mouth, hurts, { kind = "melee", by = s, pen = 2, paced = true })
  end
  s.wh.wild = prey and "beast" or nil
  if not prey then K.sides(s, "axis") end
  return prey
end
function K.hides(s, yes)
  if yes == QM.Buffs.has(s, HIDDEN) then return end
  if yes then QM.Buffs.give(s, HIDDEN) else QM.Buffs.remove(s, HIDDEN) end
end

-- Races. ----------------------------------------------------------------------------------------------------------------------------
--- The racers of `race`, all of them, the first one first.
function K.racers(m)
  local out = {}
  for _, side in ipairs({ "allied", "axis" }) do for _, v in ipairs(m.people(m.task("race_" .. side))) do out[#out + 1] = v end end
  table.sort(out, function(a, b) return a.x > b.x end)
  return out
end
--- The road goes on after the edge of the map: everybody is as far from the others as before, back where he began, but nobody is left
--- behind the map. fields: of both tasks.
function K.road_goes_on(m, fields)
  local st, far, back = W.state.mission, m.place("allied", "far"), m.along("allied", 0.03)
  local all = K.racers(m)
  local shift = all[1] and all[1].x - back or 0
  local who = { allied = {}, axis = {} }
  for i, v in ipairs(all) do
    local group = G.of(v)
    local o = group and group.order
    if v.x - shift < 60 then v.x, v.y = 60, m.place("allied", "road").y + (i % 6 - 2.5) * 75 else v.x = v.x - shift end
    v.targetx, v.targety, v.wh.post = v.x, v.y, { x = v.x, y = v.y }
    if group then
      group.order = nil
      if v.faction == "allied" and o then G.order(group, { x = far.x, y = o.y }) end
    end
    table.insert(who[v.faction], v.id)
  end
  for i = #st.tasks, 1, -1 do if st.tasks[i].id:find("^race_") then table.remove(st.tasks, i) end end
  for _, side in ipairs({ "allied", "axis" }) do
    local t = { id = "race_" .. side, side = side, who = who[side], need = 1, place = far, alone = side == "axis" and "always" or nil, name = "On and on", them = "Your racers" }
    for k, v in pairs(fields[side]) do t[k] = v end
    m.add("escort", t)
  end
  QM.Camera.look(m.along("allied", 0.08), m.place("allied", "road").y)
end

-- Sneaking Grots. --------------------------------------------------------------------------------------------------------------------
--- What Fingers and his Grots need, to be put into a battle's table: they go in by themselves, and the Boyz come when somebody sees them.
function K.grots(b)
  b.own = true
  b.people = b.people or {}
  b.people.fingers = { unit = "fingers", at = { 0.05, 0.5 } }
  b.people.grots = { unit = "gretchin", n = 9, at = { 0.05, 0.58 }, group = "Fingers' Grots" }
  b.deal = { allied = { { 1, call = "boyz" } }, axis = { { 0.3, from = "second" }, { 0.25, from = "first" }, { 0.2, from = "third" }, { 0.25, call = "alarm" } } }
  local setup, tick, failed = b.setup, b.tick, b.failed
  b.setup = function(m)
    m.add("sneak", { id = "unseen", tracks = true, text = { "Only Fingers and his Grots are here. Stay out of sight, and don't shoot. The guards follow footprints.", false } })
    for _, id in ipairs(S.ids({ "fingers", "grots" })) do if G.of(A.by_id(id)) then G.fire(G.of(A.by_id(id)), "hold") end end
    m.count("seen", false)
    if setup then setup(m) end
  end
  b.tick = function(m, dt)
    if m.unaware("axis") then
      m.patrol("axis")
      K.hush()
    end
    if tick then tick(m, dt) end
  end
  b.failed = function(m, t)
    if t.id == "unseen" then
      m.count("seen", true)
      m.say("They've seen the Grots. The Boyz are coming to dig them out")
      m.call("allied", "boyz")
      m.call("axis", "alarm")
      for _, id in ipairs(S.ids({ "fingers", "grots" })) do
        local s = A.by_id(id)
        if s and G.of(s) then G.fire(G.of(s), "will") end
      end
    end
    if failed then failed(m, t) end
  end
  return b
end

-- What is drawn. --------------------------------------------------------------------------------------------------------------------
--- Skabnik's shouting machine, larger the more of it there is, with its noise going out in rings.
function K.draw_shouta(x, y, size, loud)
  local paint = K.paint
  g.push()
  g.translate(x, y)
  g.scale(size)
  paint(0.07, 0.06, 0.05)
  g.rectangle("fill", -58, -40, 96, 80)
  paint(0.4, 0.36, 0.3)
  g.rectangle("fill", -54, -36, 88, 72)
  for i = 0, 5 do
    paint(i % 2 == 0 and 0.6 or 0.3, i % 2 == 0 and 0.2 or 0.28, i % 2 == 0 and 0.1 or 0.24)
    g.rectangle("fill", -50 + i % 3 * 28, -32 + math.floor(i / 3) * 34, 24, 30)
  end
  paint(0.08, 0.07, 0.06)
  g.polygon("fill", 34, -16, 92, -48, 92, 48, 34, 16)
  paint(0.72, 0.55, 0.2)
  g.polygon("fill", 36, -13, 88, -43, 88, 43, 36, 13)
  paint(0.12, 0.09, 0.07)
  g.ellipse("fill", 90, 0, 11, 45)
  paint(0.75, 0.75, 0.7)
  for i = -2, 2 do g.polygon("fill", 86, i * 17 - 6, 100, i * 17, 86, i * 17 + 6) end
  g.pop()
  if not loud then return end
  g.setLineWidth(3)
  for i = 0, 3 do
    local r = (W.now() * 170 * loud + i * 90) % 360
    paint(1, 0.85, 0.35, 0.5 * (1 - r / 360))
    g.arc("line", "open", x + 80 * size, y, r, -0.7, 0.7)
  end
  g.setLineWidth(1)
end
--- A big gun that looks along an angle.
function K.draw_gun(x, y, a, gone)
  local paint = K.paint
  g.push()
  g.translate(x, y)
  paint(0.24, 0.23, 0.2)
  g.circle("fill", 0, 0, 74)
  paint(0.36, 0.35, 0.31)
  g.circle("fill", 0, 0, 64)
  g.rotate(a)
  paint(gone and 0.12 or 0.2, gone and 0.11 or 0.23, gone and 0.1 or 0.19)
  g.rectangle("fill", -40, -34, 62, 68)
  if not gone then
    paint(0.14, 0.15, 0.13)
    g.rectangle("fill", 10, -20, 118, 14)
    g.rectangle("fill", 10, 6, 118, 14)
    g.rectangle("fill", 120, -24, 14, 22)
    g.rectangle("fill", 120, 2, 14, 22)
  end
  g.pop()
end
--- A beast from above, the way it looks. long: how much of the map it covers. big: a Squiggoth, with plates and tusks.
function K.draw_beast(s, long, big)
  if not s or s.dead ~= 0 then return end
  local paint, now, u = K.paint, W.now(), long / 200
  local step, bite = sin(now * 7) * 9, s.wh.wild and math.abs(sin(now * 8)) or 0.15
  g.push()
  g.translate(s.x, s.y)
  g.scale(u)
  paint(0, 0, 0, 0.35)
  g.ellipse("fill", -6, 14, 104, 70)
  g.rotate(s.rotation + math.pi / 2)
  for k = -1, 1, 2 do
    for i = 0, 1 do
      paint(0.12, 0.04, 0.03)
      g.ellipse("fill", -46 + i * 78 + step * k * (i == 0 and 1 or -1), k * 58, 25, 19)
      paint(0.5, 0.16, 0.11)
      g.ellipse("fill", -46 + i * 78 + step * k * (i == 0 and 1 or -1), k * 57, 21, 15)
    end
  end
  paint(0.13, 0.04, 0.03)
  g.ellipse("fill", -10, 0, 88, 62)
  paint(0.55, 0.17, 0.12)
  g.ellipse("fill", -10, 0, 83, 57)
  paint(0.68, 0.25, 0.17)
  g.ellipse("fill", -20, 0, 62, 38)
  if big then
    for i = 0, 3 do
      paint(0.12, 0.11, 0.1)
      g.rectangle("fill", -74 + i * 30, -30, 26, 60)
      paint(0.42, 0.4, 0.36)
      g.rectangle("fill", -71 + i * 30, -27, 20, 54)
    end
  else
    paint(0.36, 0.1, 0.08)
    for i = 0, 6 do g.circle("fill", -66 + i * 14, (i * 29) % 46 - 22, 6 + i % 3 * 2) end
  end
  -- The mouth is most of it.
  local open = 16 + 20 * bite
  paint(0.13, 0.04, 0.03)
  g.ellipse("fill", 62, 0, 46, 52)
  paint(0.6, 0.2, 0.14)
  g.ellipse("fill", 60, 0, 41, 47)
  paint(0.16, 0.02, 0.03)
  g.ellipse("fill", 80, 0, open, 38)
  paint(0.95, 0.9, 0.72)
  for i = -3, 3 do
    g.polygon("fill", 80 - open + 4, i * 10 - 4, 80 - open + 17, i * 10, 80 - open + 4, i * 10 + 4)
    g.polygon("fill", 78 + open, i * 9 - 4, 66 + open, i * 9, 78 + open, i * 9 + 4)
  end
  if big then for k = -1, 1, 2 do g.polygon("fill", 70, k * 44, 124, k * 34, 84, k * 54) end end
  for k = -1, 1, 2 do
    paint(1, 0.82, 0.15)
    g.circle("fill", 44, k * 25, 8)
    paint(0.05, 0.03, 0.03)
    g.circle("fill", 47, k * 25, 3.5)
  end
  g.pop()
end
--- A squig on the run, with a crate on its back.
function K.draw_squig(x, y, look, size, crate)
  local paint, hop = K.paint, math.abs(sin(W.now() * 9 + x * 0.01)) * 5
  g.push()
  g.translate(x, y)
  paint(0, 0, 0, 0.3)
  g.ellipse("fill", 0, 14 * size, 20 * size, 8 * size)
  g.scale(look * size, size)
  g.translate(0, -hop)
  paint(0.75, 0.6, 0.45)
  g.rectangle("fill", -9, 8, 5, 10)
  g.rectangle("fill", 5, 8, 5, 10)
  paint(0.24, 0.05, 0.04)
  g.circle("fill", 0, 0, 19)
  paint(0.68, 0.2, 0.14)
  g.circle("fill", 0, 0, 17)
  paint(0.15, 0.03, 0.03)
  g.ellipse("fill", 9, 5, 9, 6)
  paint(0.95, 0.92, 0.75)
  for i = 0, 3 do g.polygon("fill", 2 + i * 4, 1, 5 + i * 4, 1, 3.5 + i * 4, 6) end
  paint(1, 0.85, 0.2)
  g.circle("fill", 9, -7, 3)
  if crate then
    paint(0.12, 0.09, 0.05)
    g.rectangle("fill", -16, -29, 24, 18)
    paint(0.6, 0.46, 0.26)
    g.rectangle("fill", -14, -27, 20, 14)
  end
  g.pop()
end
--- Something to stand at: a dark hatch with a coloured rim.
function K.draw_hatch(x, y, r, open)
  local paint = K.paint
  paint(0.08, 0.08, 0.08)
  g.circle("fill", x, y, r + 5)
  paint(open and 0.3 or 0.45, open and 0.32 or 0.4, 0.28)
  g.circle("fill", x, y, r)
  paint(0.05, 0.05, 0.05)
  if open then g.circle("fill", x, y, r - 7) else
    g.setLineWidth(4)
    for i = 0, 3 do g.line(x, y, x + cos(i * 1.571) * (r - 4), y + sin(i * 1.571) * (r - 4)) end
    g.setLineWidth(1)
  end
end

return K
