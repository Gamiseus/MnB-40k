-- Conditions of the Orks: the itch, the Waaagh! bar, bosses, and mobs that fall out with each other.
local W = MnB40k
local A, G, O = W.army, W.groups, W.orks
local K = W.conditions.kit
local floor, max, min, sin, cos, sqrt = math.floor, math.max, math.min, math.sin, math.cos, math.sqrt
local g = love.graphics
local apart, state, brings = K.apart, W.conditions.state, K.brings

local function orks(side) return W.side(side).army == "orks" end
local function boss_of(group) return group.leader and A.by_id(group.leader) or nil end
local function mobs(side)
  local out = {}
  for _, group in ipairs(G.all(side)) do if group.kind == "mob" and boss_of(group) then out[#out + 1] = group end end
  return out
end
local function grown(group) local s = boss_of(group) return s ~= nil and not O.small(s) end
-- A side's two largest mobs of grown Orks. The smaller second one may be nil.
local function two(side)
  local out = {}
  for _, group in ipairs(mobs(side)) do if grown(group) then out[#out + 1] = group end end
  table.sort(out, function(a, b) if #a.members ~= #b.members then return #a.members > #b.members end return a.id < b.id end)
  return out[1], out[2]
end
-- For a plan: another mob or two for a side whose force hasn't got two that fight on foot from the start.
local function makes_two(side, tag)
  return function(forces)
    local n = 0
    for _, e in ipairs(forces[side]) do
      if e.unit ~= "gretchin" and not (e.at or e.call or e.reserve) and W.muster.rule(e.unit).id == "mob" then n = n + 1 end
    end
    for _ = n + 1, 2 do table.insert(forces[side], 1, { unit = "slugga_boy", n = 9, leader = "nob", tag = tag }) end
  end
end
local function fighting(group)
  for _, s in ipairs(G.men(group)) do if O.fighting(s, 4) then return true end end
  return false
end
local function between(a, b)
  local ax, ay = G.centre(a)
  local bx, by = G.centre(b)
  return ax and bx and apart({ x = ax, y = ay }, bx, by) or 1e9
end
local function thump(a, b, amount)
  a.rotation = math.atan2(a.y - b.y, a.x - b.x) + 1.5
  O.pose(a, "attack2", 0.35)
  A.hurt(b, min(amount, max(0, b.health - 14)), { kind = "scrap", by = a, pen = 3, paced = true })
end

-- The itch, times the usual: fn(c, group, x, y) by the condition's id. ----------------------------------------------------
local ITCH = {}
local usual = O.itch_times
function O.itch_times(group, m, x, y)
  local n = usual(group, m, x, y)
  for id, fn in pairs(ITCH) do
    local c = state(id)
    if c then n = n * (fn(c, group, x, y) or 1) end
  end
  return n
end

local UNDER = 5
local shot_at = {}                     -- when a mob was last shot at, by its id
function ITCH.shooting_gallery(_, group) return group.side == "allied" and W.now() - (shot_at[group.id] or -99) < UNDER and 2 or nil end
W.condition("shooting_gallery", {
  enter = function() shot_at = {} end,
  on_soldier_fired = function(_, s, target)
    local group = s.faction == "axis" and target.wh and G.of(target)
    if group then shot_at[group.id] = W.now() end
  end,
})

local EARS, QUIET = 700, 5
local shots = {}                       -- the last ones: { x, y, at }
function ITCH.no_shouting_back(_, _, x, y)
  for i = #shots, 1, -1 do
    if W.now() - shots[i].at > QUIET then table.remove(shots, i)
    elseif apart(shots[i], x, y) < EARS then return 1 end
  end
  return 1.7
end
W.condition("no_shouting_back", {
  enter = function() shots = {} end,
  on_soldier_fired = function(_, s)
    local last = shots[#shots]
    if last and W.now() - last.at < 0.3 and apart(last, s.x, s.y) < 200 then return end
    shots[#shots + 1] = { x = s.x, y = s.y, at = W.now() }
  end,
})

-- The bar. --------------------------------------------------------------------------------------------------------------
-- changes(c, up): what the bar does beyond the usual, for a bar that has gone up or down by so much since the last look.
local function bar(id, side, def, changes)
  def.every = def.every or 0.5
  local more = def.tick
  function def.tick(c, dt)
    local now = O.bar(side)
    if c.bar and not O.waaagh_on(side) and now ~= c.bar then
      local extra = changes(c, now - c.bar)
      if extra then O.add_to_bar(side, extra) end
    end
    c.bar = O.bar(side)
    if more then more(c, dt) end
  end
  W.condition(id, def)
end
bar("go_on_then", "allied", { start = function() O.add_to_bar("allied", 60) end }, function(_, up) return up < 0 and up or nil end)
-- What the drums say: the fuller the bar, the faster they are.
bar("drums_in_the_distance", "axis", { tick = function(c, dt)
  c.beat = (c.beat or 0) - dt
  if c.beat > 0 then return end
  local full = O.bar("axis")
  c.beat, c.beats = O.waaagh_on("axis") and 0.5 or 6 - 5 * full / 100, (c.beats or 0) + 1
  QM.Sounds.play("thump", 0.25 + 0.5 * full / 100)
end }, function(_, up) return up > 0 and up / 3 or nil end)

local DRUM = 0.25                      -- in a second, each of them. In quiet the bar loses half a point
W.condition("drums", {
  every = 1, plan = brings("allied", { { unit = "slugga_boy", n = 5 } }, "drums"),
  on_group_in = function(_, group, e) if e.tag == "drums" then group.name = "The Drummers" end end,
  tick = function(_, dt)
    local men = K.men("drums")
    if not men[1] then return end
    O.add_to_bar("allied", DRUM * dt * #men)
    if floor(W.now()) % 2 == 0 then W.cards.kit.hear("thump", men[1].x, men[1].y) end
  end,
  sky = function()
    for i, s in ipairs(K.men("drums")) do
      g.setColor(0.35, 0.16, 0.1)
      g.circle("fill", s.x + 10, s.y + 10, 9)
      g.setColor(0.8, 0.72, 0.55)
      g.circle("fill", s.x + 10, s.y + 9, 7 + sin(W.now() * 9 + i))
    end
  end,
})

-- One bar for both. When it's full it belongs to whoever has more of his in the fight.
local function in_the_fight(side)
  local n = 0
  for _, s in ipairs(A.all(side)) do if O.ork(s) and O.fighting(s, 8) then n = n + 1 end end
  return n
end
W.condition("whose_waaagh", {
  every = 0.5,
  tick = function(c)
    if O.waaagh_on("allied") or O.waaagh_on("axis") then c.bar = 0 return end
    local a, b, was = O.bar("allied"), O.bar("axis"), c.bar or 0
    local full = max(0, min(100, was + (a - was) + (b - was)))
    if full >= 100 then
      local ours, theirs = in_the_fight("allied"), in_the_fight("axis")
      local side = ours > theirs and "allied" or theirs > ours and "axis" or K.any(K.SIDES)
      O.add_to_bar(W.other(side), -100)
      O.add_to_bar(side, 100)
      local best
      for _, group in ipairs(mobs(side)) do if not best or #group.members > #best.members then best = group end end
      if best and O.start_waaagh(best) then
        c.won, c.bar = side, 0
        K.tell(side == "allied" and "It's your Waaagh!" or "It's their Waaagh!")
        return
      end
      full = 99
    end
    O.add_to_bar("allied", full - a)
    O.add_to_bar("axis", full - b)
    c.bar = full
  end,
})

W.condition("dead_bugs", {
  on_soldier_dead = function(_, s)
    if s.faction == "axis" and s.wh and s.wh.army == "tyranids" and orks("allied") then O.add_to_bar("allied", A.unit(s) and A.unit(s).monster and 12 or 1.5) end
  end,
})

-- Bosses. ---------------------------------------------------------------------------------------------------------------
local CLOSE = 190
W.condition("two_bosses", {
  every = 1,
  plan = function(forces)
    local n = 0
    for _, e in ipairs(forces.allied) do
      if n < 2 and W.muster.rule(e.unit).id == "mob" and e.unit ~= "gretchin" then n, e.leader, e.tag = n + 1, "warboss", "two_bosses" end
    end
    for _ = n + 1, 2 do table.insert(forces.allied, { unit = "slugga_boy", n = 10, leader = "warboss", tag = "two_bosses" }) end
  end,
  tick = function(c)
    local a, b
    for _, group in ipairs(mobs("allied")) do
      local s = boss_of(group)
      if s.wh.unit == "warboss" and A.fit(s) then if a then b = b or group else a = group end end
    end
    if not b or W.now() < (c.rest or 0) or apart(boss_of(a), boss_of(b).x, boss_of(b).y) > CLOSE then return end
    if O.act("boss_fight", a, boss_of(a), boss_of(b), { g2 = b.id }) then c.rest, c.fights = W.now() + 40, (c.fights or 0) + 1 end
  end,
})

local EACH = 20
W.condition("nob_squad", {
  every = 1, plan = brings("axis", { { unit = "nob", n = 6 } }, "nob_squad"),
  on_group_in = function(_, group, e) if e.tag == "nob_squad" then group.name = "Nobz" end end,
  tick = function(c)
    for _, group in ipairs(K.tagged("nob_squad")) do
      local men = G.men(group)
      if men[2] and W.now() >= (c.next or EACH) then
        c.next = W.now() + EACH
        local a = K.any(men)
        local b = men[1] ~= a and men[1] or men[2]
        -- In the middle of a fight too: each goes for whoever stands next to him.
        for _, s in ipairs({ a, b }) do A.busy(s, 3) QM.AI.move(s, (a.x + b.x) / 2, (a.y + b.y) / 2, true) end
        c.pair, c.till = { a.id, b.id }, W.now() + 4
      end
    end
    local a, b = c.pair and A.by_id(c.pair[1]), c.pair and A.by_id(c.pair[2])
    if not (a and b and A.fit(a) and A.fit(b)) or W.now() > c.till then c.pair = nil return end
    if apart(a, b.x, b.y) < 60 then
      thump(a, b, 14)
      thump(b, a, 14)
      c.blows = (c.blows or 0) + 2
    end
  end,
})

W.condition("wounded_boss", {
  every = 1,
  start = function(c)
    local best
    for _, group in ipairs(mobs("axis")) do
      local s = boss_of(group)
      if not best or O.leads(s) * 1000 + s.maxHealth > O.leads(best) * 1000 + best.maxHealth then best = s end
    end
    if not best then return end
    c.id, best.health = best.id, best.maxHealth / 3
  end,
  tick = function(c)
    local boss = c.id and A.by_id(c.id)
    local group = boss and A.fit(boss) and G.of(boss)
    if not group or W.now() < (c.next or 45) then return end
    c.next = W.now() + 25 + K.rng(20)
    local best = {}
    for _, s in ipairs(G.men(group)) do if s ~= boss and not O.small(s) then best[#best + 1] = s end end
    table.sort(best, function(a, b) if a.maxHealth ~= b.maxHealth then return a.maxHealth > b.maxHealth end return a.id < b.id end)
    if best[2] then
      for _ = 1, 3 do thump(best[1], best[2], 18) thump(best[2], best[1], 18) end
      A.busy(best[1], 3)
      A.busy(best[2], 3)
      c.fights = (c.fights or 0) + 1
    end
  end,
  sky = function(c)
    local s = c.id and A.by_id(c.id)
    if s and A.fit(s) and s.flagged > 0 then K.label("Badly hurt", s.x, s.y - 58, { 1, 0.4, 0.3 }) end
  end,
})

-- Somebody goes over to the other side: one of the same kind stands there in his place, with what is left of his health.
function K.turncoat(s, side)
  local new = A.spawn(s.wh.unit, side, s.x, s.y, { origin = s.wh.origin, name = s.name, level = s.wh.level })
  if not new then return end
  new.health, new.rotation, new.flagged = min(new.maxHealth, max(11, s.health)), s.rotation, 5
  if new.creature and s.creature then new.creature.h = s.creature.h end
  W.battle.off(s)
  return new
end
local FULL = 30
W.condition("swapping_sides", {
  on_soldier_dead = function(c, s, by)
    local old = by and by.wh and by.faction ~= s.faction and c.led and c.led[tostring(s.id)]
    local home = old and O.mob_of(by)
    if not home then return end
    c.go = c.go or {}
    c.go[#c.go + 1] = { from = old, to = home.id }
  end,
  every = 0.5,
  tick = function(c)
    -- The one who leads now, for the moment he dies: his mob has another boss by then.
    c.led = {}
    for _, side in ipairs(K.SIDES) do for _, group in ipairs(mobs(side)) do c.led[tostring(group.leader)] = group.id end end
    for _, go in ipairs(c.go or {}) do
      local from, to = G.get(go.from), G.get(go.to)
      if from and to and from.side ~= to.side then
        local men = {}
        for _, s in ipairs({ unpack(G.men(from)) }) do
          local new = K.turncoat(s, to.side)
          if new then men[#men + 1] = new end
        end
        if men[1] and #men + #to.members <= FULL then for _, s in ipairs(men) do G.join(to, s) end
        elseif men[1] then G.make(to.side, "mob", men[1], men) end
        c.went = (c.went or 0) + #men
        K.tell(to.side == "allied" and "Their boss is dead, and his mob is yours now" or "Your boss is dead, and his mob has joined them")
      end
    end
    c.go = nil
  end,
})

-- Among themselves. -----------------------------------------------------------------------------------------------------
W.condition("beef", {
  plan = makes_two("allied", "beef"),
  start = function(c)
    local a, b = two("allied")
    if not b then return end
    c.mobs, c.kills = { a.id, b.id }, { 0, 0 }
  end,
  on_soldier_dead = function(c, s, by)
    local group = c.mobs and s.faction == "axis" and by and by.wh and G.of(by)
    for i = 1, group and 2 or 0 do if c.mobs[i] == group.id then c.kills[i] = c.kills[i] + 1 end end
  end,
  stop = function(c)
    if not c.mobs or c.won then return end
    local a, b = G.get(c.mobs[1]), G.get(c.mobs[2])
    c.won = c.kills[2] > c.kills[1] and 2 or 1
    if not (a and b) then return end
    if c.won == 2 then a, b = b, a end
    W.missions.count("beef", c.kills[c.won])
    G.join(a, b)
  end,
  screen = function(c, w)
    if not c.mobs then return end
    local a, b = G.get(c.mobs[1]), G.get(c.mobs[2])
    if not (a and b) then return end
    local line = ("%s %d : %d %s"):format(a.name or "One mob", c.kills[1], c.kills[2], b.name or "The other mob")
    g.setFont(QM.UI.font(18))
    g.setColor(1, 0.85, 0.35)
    g.printf(line, 0, 56, w, "center")
  end,
})
function ITCH.beef(c, group) return c.mobs and (c.mobs[1] == group.id or c.mobs[2] == group.id) and 1.5 or nil end

local WATCH = 420
W.condition("best_seats", {
  every = 1, enter = function(c) c.cheered = {} end,
  tick = function(c)
    c.cheered = {}
    local all = mobs("allied")
    for _, group in ipairs(all) do
      if fighting(group) then
        for _, other in ipairs(all) do
          if other ~= group and not fighting(other) and between(group, other) < WATCH then
            c.cheered[tostring(group.id)] = true
            local s = K.any(G.men(other))
            if s and not A.busy(s) and s.moving ~= 1 then O.pose(s, "flare3", 0.9) end
          end
        end
      end
    end
  end,
  hurt = function(c, _, amount, source)
    local group = source.by and source.by.wh and source.by.faction == "allied" and G.of(source.by)
    if group and c.cheered[tostring(group.id)] then return amount * 1.2 end
  end,
})

W.condition("da_boss_iz_watchin", {
  every = 1, enter = function(c) c.fled = c.fled or {} end,
  on_soldier_dead = function(_, s, by)
    if s.faction ~= "axis" or not (by and by.wh and by.faction == "allied") then return end
    local unit = A.unit(s)
    W.cards.gain("allied", unit and (unit.commands or unit.node or unit.id == W.armies[unit.army].roles.leader) and 2 or 1 / 3, s.x, s.y)
  end,
  -- A mob that runs: half of it at once.
  tick = function(c)
    for _, group in ipairs(mobs("allied")) do
      local n, men = 0, G.men(group)
      for _, s in ipairs(men) do if (s.retreating or 0) > 0 or s.morale <= 0 then n = n + 1 end end
      local id = tostring(group.id)
      if n * 2 >= #men and n > 0 and not c.fled[id] then
        c.fled[id], c.runs = true, (c.runs or 0) + 1
        W.cards.gain("allied", -2)
        K.tell("He saw that mob run. It costs you two teef")
      elseif n == 0 then c.fled[id] = nil end
    end
  end,
})

-- Two mobs go at each other until somebody attacks them.
local function awake(c)
  if c.over then return end
  c.over = true
  for _, id in ipairs(c.mobs or {}) do
    local group = G.get(id)
    if group then K.wake(group) end
  end
end
W.condition("fightin_over_loot", {
  plan = makes_two("axis", "fightin_over_loot"),
  every = 0.5,
  start = function(c)
    local a, b = two("axis")
    if not b then c.over = true return end
    c.mobs = { a.id, b.id }
    local x, y = K.spot(0.5, 0.62)
    c.x, c.y = x, y
    for i, group in ipairs({ a, b }) do
      for k, s in ipairs(G.men(group)) do
        local px, py = K.free(x + (i == 1 and -1 or 1) * (26 + floor(k / 7) * 30), K.on_map(y - 90 + k % 7 * 30))
        K.put(s, px, py, i == 1 and 0 or math.pi)
      end
      group.itch = 0
      K.sleep(group)
    end
  end,
  hurt = function(c, s, amount, source)
    if c.over or s.faction ~= "axis" or not (source.by and source.by.faction == "allied") then return end
    local group = s.wh and G.of(s)
    if group and (group.id == c.mobs[1] or group.id == c.mobs[2]) then awake(c) end
  end,
  tick = function(c)
    if c.over then return end
    local a, b = G.get(c.mobs[1]), G.get(c.mobs[2])
    if not (a and b) then return awake(c) end
    for _ = 1, 3 do
      local s, e = K.any(G.men(a)), K.any(G.men(b))
      if s and e then
        thump(s, e, 9)
        thump(e, s, 9)
        c.blows = (c.blows or 0) + 2
      end
    end
  end,
  ground = function(c) if c.x then for i = 0, 3 do K.picture("crate1", c.x + (i % 2) * 34 - 17, c.y + 130 + floor(i / 2) * 30, 30) end end end,
})

local LOUD = { shot = 420, blast = 900 }
local function noise(x, y, reach)
  for _, group in ipairs(K.tagged("cant_be_bothered")) do
    local gx, gy = G.centre(group)
    if group.sleeps and gx and apart({ x = gx, y = gy }, x, y) < reach then K.wake(group) end
  end
end
W.condition("cant_be_bothered", {
  start = function(c)
    c.n = 0
    local all = { unpack(G.all("axis")) }
    -- Mobs before vehicles, where everybody can see who sleeps.
    table.sort(all, function(a, o) if (a.kind == "vehicle") ~= (o.kind == "vehicle") then return o.kind == "vehicle" end return a.id < o.id end)
    for i = 1, math.ceil(#all / 2) do
      all[i].tag, c.n = "cant_be_bothered", c.n + 1
      K.sleep(all[i])
    end
  end,
  on_soldier_fired = function(_, s) noise(s.x, s.y, LOUD.shot) end,
  on_explosion = function(_, x, y) noise(x, y, LOUD.blast) end,
  hurt = function(_, s)
    local group = s.wh and G.of(s)
    if group and group.sleeps then K.wake(group) end
  end,
  sky = function()
    for _, group in ipairs(K.tagged("cant_be_bothered")) do
      for _, s in ipairs(group.sleeps and G.men(group) or {}) do
        if s.flagged > 0 then
          g.setFont(QM.UI.font(16))
          g.setColor(1, 1, 1, 0.8)
          g.print("Z", s.x + 6, s.y - 34 - 6 * (W.now() * 0.7 + s.id % 5 / 5) % 12)
        end
      end
    end
  end,
})

-- Two mobs of both sides who know each other.
local CHAT = { every = 45, lasts = 12, near = 520 }
local function chatting(c, a, b)
  if not c.till or W.now() > c.till or not (a.wh and b.wh) then return false end
  local x, y = a.wh.group, b.wh.group
  return x == c.a and y == c.b or x == c.b and y == c.a
end
W.condition("family", {
  every = 1,
  tick = function(c)
    if W.now() < (c.next or CHAT.every) then return end
    for _, a in ipairs(mobs("allied")) do
      for _, b in ipairs(mobs("axis")) do
        if grown(a) and grown(b) and between(a, b) < CHAT.near then
          c.a, c.b, c.till, c.next, c.chats = a.id, b.id, W.now() + CHAT.lasts, W.now() + CHAT.every + CHAT.lasts, (c.chats or 0) + 1
          for _, group in ipairs({ a, b }) do
            G.stop(group)
            K.keep(group, CHAT.lasts)
            group.itch = 0
            O.pose(boss_of(group), "flare3", 1.2)
          end
          floatyText(boss_of(a), "Oi, it's you!")
          floatyText(boss_of(b), "Wotcha!")
          return
        end
      end
    end
  end,
  aim = function(c, s, target) if chatting(c, s, target) then return false end end,
  blind = function(c, from, to) return chatting(c, from, to) end,
  hurt = function(c, s, _, source) if source.by and source.by ~= s and chatting(c, s, source.by) then return 0 end end,
  sky = function(c)
    if not c.till or W.now() > c.till then return end
    for _, id in ipairs({ c.a, c.b }) do
      local group = G.get(id)
      local s = group and boss_of(group)
      if s then K.label("Having a chat", s.x, s.y - 56) end
    end
  end,
})

-- Grots with a mind of their own. ---------------------------------------------------------------------------------------
K.buff("grots_own", { name = "Following their own leader", skill_bonus = 18, pin_resist = 60, move_bonus = 10 })
W.condition("grot_uprising", {
  plan = brings("allied", { { unit = "gretchin", n = 15 } }, "grot_uprising"),
  on_group_in = function(c, group, e)
    if e.tag ~= "grot_uprising" or c.id then return end
    local s = boss_of(group)
    if not s then return end
    c.id, group.name = s.id, "Grot Uprising"
    s.name, s.maxHealth, s.health = "Da Red Gobbo", 120, 120
  end,
  hold = function(c, s)
    local boss = s.faction == "allied" and O.small(s) and c.id and A.by_id(c.id)
    return boss and A.fit(boss) and "grots_own" or nil
  end,
  every = 0.5,
  tick = function(c)
    local boss = c.id and A.by_id(c.id)
    local lives = boss ~= nil and A.fit(boss)
    for _, s in ipairs(A.all("allied")) do
      if O.small(s) then
        if lives then s.morale, s.retreating = max(s.morale, s.maxMorale or 0), 0
        elseif c.led then s.morale = 0 end
      end
    end
    if c.led and not lives then K.tell("The Grots' leader is dead, and they have lost their courage") end
    c.led = lives
    for _, group in ipairs(lives and mobs("allied") or {}) do if O.small(boss_of(group)) then O.mob(group).hears = true end end
  end,
  sky = function(c)
    local s = c.id and A.by_id(c.id)
    if not (s and A.fit(s)) then return end
    g.setColor(0.35, 0.25, 0.12)
    g.setLineWidth(2)
    g.line(s.x - 8, s.y, s.x - 8, s.y - 40)
    g.setColor(0.8, 0.12, 0.1)
    g.polygon("fill", s.x - 7, s.y - 40, s.x + 14, s.y - 35 + 2 * sin(W.now() * 4), s.x - 7, s.y - 24)
  end,
})

-- One lies down on the wire, and the others walk over him. ----------------------------------------------------------------
local WIDE, REACH = 46, 30
local function wire_at(x, y)
  for i, one in ipairs(player.groundType) do
    if one.name == "wire" and one.width and x > one.x - REACH and x < one.x + one.width + REACH and y > one.y - 8 and y < one.y + one.length + 8 then return one, i end
  end
end
W.condition("ladz_at_the_wire", {
  every = 0.25,
  tick = function(c)
    c.mats = c.mats or {}
    for _, s in ipairs(A.all("axis")) do
      if O.ork(s) and not O.small(s) and s.moving == 1 and s.pinned == 0 then
        local wire = wire_at(s.x, s.y)
        local free = wire ~= nil
        for _, m in ipairs(c.mats) do if apart(m, s.x, s.y) < WIDE then free = false end end
        if free then
          c.mats[#c.mats + 1] = { x = wire.x + wire.width / 2, y = s.y, seed = s.id, unit = s.wh.unit, origin = s.wh.origin, r = 30 }
          -- The wire is in two pieces from now on, with him between them.
          local from, to = wire.y, wire.y + wire.length
          local rest = {}
          for k, v in pairs(wire) do rest[k] = v end
          wire.length = max(0, s.y - WIDE / 2 - from)
          rest.y, rest.length = s.y + WIDE / 2, max(0, to - s.y - WIDE / 2)
          table.insert(player.groundType, rest)
          A.hurt(s, 15, { kind = "wire" })
          if A.fit(s) then O.knock_down(s, 6) end
          floatyText(s, "Over me, ladz!")
        end
      end
    end
  end,
  ground = K.draws("mats", function(m) K.figure(m.unit, m.origin, m.seed, "pinned", m.x, m.y, math.pi) end),
})
