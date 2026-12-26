-- Conditions about support cards: what they cost, when they can be played, how soon they land, and guns that fire by themselves.
local W = MnB40k
local A, G, M = W.army, W.groups, W.cards
local K = W.conditions.kit
local ceil, floor, max, min, huge = math.ceil, math.floor, math.max, math.min, math.huge
local g = love.graphics
local apart, state, C = K.apart, W.conditions.state, M.kit

-- What a condition says about cards, by its id. All of them get `c` first:
--   price(c, side, card, n)   what it costs in place of n
--   shut(c, side, card)       why it can't be played, and the seconds until it can
--   more(c, side)             the id of a card that a side has on top of its own
--   sooner(c, side, card, x, y)   how many seconds earlier it lands
--   at(c, side, card, x, y)   another spot for it
local rules = {}
local function cards(id, rule, def)
  rules[id] = rule
  W.condition(id, def or {})
end
local function asked(key, ...)
  for id, rule in pairs(rules) do
    local c = rule[key] and state(id)
    if c then
      local a, b = rule[key](c, ...)
      if a ~= nil then return a, b end
    end
  end
end

local price, ready, hand, play = M.price, M.ready, M.hand, M.play
function M.price(side, id)
  local n, cools = price(side, id)
  for name, rule in pairs(rules) do
    local c = n > 0 and rule.price and state(name)
    if c then n = rule.price(c, side, M.card(id), n) or n end
  end
  return n, cools
end
function M.ready(side, id)
  local why, wait = asked("shut", side, M.card(id))
  if why then return false, why, wait or 0 end
  return ready(side, id)
end
function M.hand(side)
  local out = hand(side)
  local more = asked("more", side)
  if more and not K.has(out, more) then out[#out + 1] = more end
  return out
end
function M.play(side, id, x, y, x2, y2)
  local card = M.card(id)
  local nx, ny = nil, nil
  if card and x and M.ready(side, id) then nx, ny = asked("at", side, card, x, y) end
  if nx then
    x2, y2 = x2 and x2 + nx - x, y2 and y2 + ny - y
    x, y = nx, ny
  end
  local all = C.state()
  local jobs, marks = #all.jobs, #all.marks
  local done, why = play(side, id, x, y, x2, y2)
  local early = done and asked("sooner", side, card, x, y)
  if early then
    local first = huge
    for i = jobs + 1, #all.jobs do if all.jobs[i].what ~= "sound" then first = min(first, all.jobs[i].at) end end
    early = max(0, min(early, first - W.now() - 0.3))
    for i = jobs + 1, first < huge and #all.jobs or 0 do all.jobs[i].at = all.jobs[i].at - early end
    for i = marks + 1, first < huge and #all.marks or 0 do
      local m = all.marks[i]
      m.lands, m.till = m.lands - early, m.till - early
    end
  end
  return done, why
end

local function half(calls) return function(_, _, card, n) return card.calls == calls and ceil(n / 2) or n end end
local function theirs(text) return function(_, side) if side == "axis" then return text end end end

-- None, or not now. -----------------------------------------------------------------------------------------------------
cards("overstretched", { shut = theirs("Their supplies are far behind them.") }, { points = { axis = 1.5 } })
cards("short_of_everything", { shut = theirs("They have run out of everything.") })
local DARK, OPEN, EVERY = 240, 25, 85
--- The seconds until the vox works, or nil while it does.
local function silence()
  local t = W.now()
  if t < DARK then return DARK - t end
  local k = (t - DARK) % EVERY
  if k >= OPEN then return EVERY - k end
end
cards("vox_blackout", { shut = function()
  local wait = silence()
  if wait then return "The vox doesn't work.", wait end
end }, { screen = function(_, w)
  local wait = silence()
  K.clock(wait and "The vox works again in" or "The vox works for", wait or OPEN - (W.now() - DARK) % EVERY, w)
end })
cards("once_each", { shut = function(_, side, card) if C.book(side).used[card.id] then return "Each card can only be used once in this battle." end end })
local BURNS = 300
cards("their_supplies_burn", { shut = function(_, side)
  if side == "axis" and W.now() < BURNS then return "Their depot is burning.", BURNS - W.now() end
end })

-- What they cost. -------------------------------------------------------------------------------------------------------
cards("open_sky", { price = half("airstrike") })
cards("guns_in_range", { price = half("artillery"), sooner = function(_, _, card) if card.calls == "artillery" then return 5 end end })
cards("rationed", { price = function(_, _, _, n) return n + 1 end })
W.condition("winged_night", {
  prices = { gargoyle = ceil(W.units.gargoyle.cost / 2) },
  -- Whoever hasn't looked up sees them when they are above him.
  blind = function(_, from, to)
    return to.wh ~= nil and to.wh.unit == "gargoyle" and to.faction == "allied" and from.faction == "axis" and (to.wh.shown or 0) < W.now() and apart(from, to.x, to.y) > 300
  end,
  on_soldier_fired = function(_, s) if s.wh and s.wh.unit == "gargoyle" then s.wh.shown = W.now() + 6 end end,
})

-- Somebody else's, and one more. ----------------------------------------------------------------------------------------
local function cheapest(side, not_in)
  local best
  for _, id in ipairs(hand(side)) do
    if not K.has(not_in, id) and (not best or M.card(id).price < M.card(best).price) then best = id end
  end
  return best
end
cards("stolen_codes", { more = function(c, side) return c[side] end }, {
  start = function(c) for _, side in ipairs(K.SIDES) do c[side] = cheapest(W.other(side), hand(side)) end end,
})
cards("well_fed", {
  more = function(c, side) return side == "allied" and not c.gone and c.card or nil end,
  price = function(c, side, card, n) return side == "allied" and card.id == c.card and 0 or n end,
}, {
  start = function(c)
    local all = {}
    for id, row in pairs(W.data("cards")) do
      if row.army == W.side("allied").army and M.card(id) and not row.once and not K.has(hand("allied"), id) then all[#all + 1] = id end
    end
    table.sort(all)
    c.card = K.any(all)
  end,
  on_card_played = function(c, side, id) if side == "allied" and id == c.card then c.gone = true end end,
})

-- One of theirs is worth a card.
local function mark_one(c)
  local s = K.leader("axis") or K.any(A.all("axis"))
  c.id = s and s.id
end
W.condition("priority_target", {
  every = 1, start = mark_one,
  tick = function(c)
    local s = c.id and A.by_id(c.id)
    if c.paid then return end
    if not (s and s.dead == 0) then return mark_one(c) end
    K.show("allied", s, 2)
  end,
  on_soldier_dead = function(c, s, by)
    if c.paid or s.id ~= c.id then return end
    if by and by.faction == "axis" then return end
    local dear = 2
    for _, id in ipairs(M.hand("allied")) do dear = max(dear, (M.price("allied", id))) end
    local _, most = M.has("allied")
    c.paid = min(dear, most)
    M.gain("allied", c.paid, s.x, s.y)
    K.tell("The marked one is dead. That pays for a support card")
  end,
  sky = function(c)
    local s = c.id and not c.paid and A.by_id(c.id)
    if not (s and A.fit(s)) then return end
    g.setLineWidth(3)
    g.setColor(1, 0.25, 0.2, 0.7 + 0.3 * math.sin(W.now() * 4))
    g.circle("line", s.x, s.y, 27)
    g.polygon("fill", s.x - 9, s.y - 52, s.x + 9, s.y - 52, s.x, s.y - 36)
  end,
})

-- What you use most is counted in every battle.
W.on("card_played", function(side, id)
  if side ~= "allied" then return end
  local store = W.store("conditions")
  store.cards = store.cards or {}
  store.cards[id] = (store.cards[id] or 0) + 1
end, "conditions_support")
local MAST = 260
cards("theyve_learned", {
  shut = function(c, side, card) if side == "allied" and card.id == c.card and c.hp > 0 then return "They have brought something that stops it. Destroy the mast first." end end,
}, {
  every = 0.5,
  start = function(c)
    local used, best = W.store("conditions").cards or {}, nil
    for _, id in ipairs(hand("allied")) do if not best or (used[id] or 0) > (used[best] or 0) then best = id end end
    local at = K.laid("theyve_learned", 90)[1]
    c.card, c.hp = best, at and best and MAST or 0
    if at then c.x, c.y = at.x, at.y end
    if c.hp > 0 then K.tell("They have something against " .. M.card(best).name) end
  end,
  on_explosion = function(c, x, y) if c.hp > 0 and apart(c, x, y) < 95 then c.hp = c.hp - 130 end end,
  tick = function(c, dt)
    if c.hp <= 0 then return end
    c.hp = c.hp - K.wear(c.x, c.y, dt, "allied")
    local there = QM.Map.objects({ placed = "condition:" .. W.id("theyve_learned"), near = { c.x, c.y, 8 } })[1]
    if c.hp > 0 and there then return end
    c.hp = 0
    if there then QM.Map.remove(there.entry) end
    createExplosion(W.id("card_crash"), c.x, c.y)
    K.tell("The mast is down, and you can use " .. M.card(c.card).name .. " again")
  end,
  sky = function(c)
    if c.hp <= 0 then return end
    g.setColor(1, 0.4, 0.3, 0.5)
    g.setLineWidth(2)
    g.circle("line", c.x, c.y, 24 + 50 * (W.now() * 0.6 % 1))
    K.label("Stops " .. M.card(c.card).name, c.x, c.y - 74)
  end,
})

-- Artillery. ------------------------------------------------------------------------------------------------------------
local HARMLESS = { smoke_screen = true, flare_shells = true }
cards("short_rounds", { at = function(c, side, card, x, y)
  if side ~= "allied" or card.calls ~= "artillery" or HARMLESS[card.id] then return end
  -- One in each five.
  c.n = (c.n or 0) % 5 + 1
  if c.n == 1 then c.short = K.rng(5) end
  if c.n ~= c.short then return end
  local best, near
  for _, s in ipairs(A.all("allied")) do
    local d = apart(s, x, y)
    if not near or d < near then best, near = s, d end
  end
  if not best then return end
  K.tell("Those shells are falling short")
  return best.x, best.y
end })

local PLANS, NEAR = 3, 170
cards("fire_plan", { sooner = function(c, side, card, x, y)
  if side ~= "allied" or card.calls ~= "artillery" or not x then return end
  for _, p in ipairs(c.spots or {}) do if apart(p, x, y) <= NEAR then return huge end end
end }, {
  ground = K.draws("spots", function(p)
    g.setColor(1, 0.85, 0.35, 0.6)
    g.setLineWidth(2)
    g.circle("line", p.x, p.y, NEAR)
    g.line(p.x - 20, p.y, p.x + 20, p.y)
    g.line(p.x, p.y - 20, p.x, p.y + 20)
    K.label("Fire plan", p.x, p.y - NEAR - 20)
  end),
})
K.button("fire_plan", {
  label = "Fire plan", text = "Pick three spots. Artillery that you call in on one of them lands at once.", spot = NEAR, times = PLANS, seconds = 60,
  where = function(c)
    local at = K.place(({ "objective_a", "objective_b", "objective_c" })[#(c.spots or {}) + 1])
    return at.x, at.y
  end,
  run = function(c, x, y)
    c.spots = c.spots or {}
    c.spots[#c.spots + 1] = { x = x, y = y, r = NEAR }
  end,
})

-- A group that has stood on one spot for a while.
local STILL, MOVED = 15, 45
local stood = {}
W.condition("registered_targets", {
  every = 1, enter = function() stood = {} end,
  tick = function(c, dt)
    for _, group in ipairs(G.all("allied")) do
      local x, y = G.centre(group)
      local was = stood[group.id]
      if x and (not was or apart(was, x, y) > MOVED) then stood[group.id] = { x = x, y = y, t = 0 }
      elseif x then
        was.t = was.t + dt
        if was.t >= STILL then
          was.t, c.shelled = 0, (c.shelled or 0) + 1
          C.barrage("axis", "mortar_barrage", "card_mortar", x, y)
        end
      end
    end
  end,
})

local function left(side) return W.missions.fit(side) + W.missions.waiting(side) end
cards("final_protective_fire", {
  shut = function(c, side, card) if side == "axis" and c.fired and card.calls == "artillery" then return "They have fired everything they had." end end,
}, {
  every = 1, start = function(c) c.n = left("axis") end,
  tick = function(c)
    if c.fired or left("axis") > c.n / 2 then return end
    local x0
    for _, s in ipairs(A.all("axis")) do x0 = min(x0 or huge, s.x) end
    if not x0 then return end
    c.fired = W.now()
    local x, h = max(450, x0 - 260), QM.Camera.height()
    C.mark("axis", "smoke_screen", x, 60, 4, { x2 = x, y2 = h - 60, wide = 110, after = 7 })
    for wave = 0, 2 do
      for y = 90, h - 60, 130 do C.drop("axis", 4 + wave * 2.5 + K.rng() * 1.5, "card_basilisk", x + K.either(80), y + K.either(40)) end
    end
    K.tell("They are firing everything they have in front of their lines")
  end,
})

-- Guns at both ends that fire at each other, until one side has none.
local GUNS, STRONG, LOADS = 3, 520, 20
W.condition("artillery_duel", {
  every = 0.5,
  start = function(c)
    c.guns = {}
    for i = 1, GUNS do
      local y = QM.Camera.height() * i / (GUNS + 1)
      for k, side in ipairs(K.SIDES) do
        local x, gy = K.free(side == "allied" and 420 or player.endLine - 110, y)
        c.guns[#c.guns + 1] = { x = x, y = gy, side = side, hp = STRONG, a = k == 1 and 0 or math.pi, wait = 6 + (i * 2 + k) * LOADS / 7 }
      end
    end
  end,
  tick = function(c, dt)
    local by = { allied = {}, axis = {} }
    for i = #c.guns, 1, -1 do
      local t = c.guns[i]
      t.hp = t.hp - K.wear(t.x, t.y, dt, W.other(t.side))
      if t.hp <= 0 then
        table.remove(c.guns, i)
        createExplosion(W.id("card_crash"), t.x, t.y)
      else table.insert(by[t.side], t) end
    end
    for _, side in ipairs(K.SIDES) do
      if not by[side][1] and not c.over then
        c.over = side
        K.tell(side == "axis" and "Their guns are silent" or "Your guns are silent")
      end
    end
    for _, t in ipairs(c.over and {} or c.guns) do
      t.wait = t.wait - dt
      if t.wait <= 0 then
        t.wait = LOADS
        t.shots = (t.shots or 0) + 1
        -- Every third shell is for whoever is in the way.
        local to = t.shots % 3 == 0 and K.any(A.all(W.other(t.side))) or K.any(by[W.other(t.side)])
        t.a = math.atan2(to.y - t.y, to.x - t.x)
        C.hear("farShot", t.x, t.y)
        local r, a = 130 * math.sqrt(K.rng()), K.rng() * 2 * math.pi
        C.drop(t.side, 3, "card_mortar", to.x + math.cos(a) * r, to.y + math.sin(a) * r)
      end
    end
  end,
  on_explosion = K.guns.hit,
  ground = K.draws("guns", function(t)
    local ours = t.side == "allied"
    W.missions.picture("gun_pit", t.x, t.y, ours and 0 or math.pi)
    W.missions.picture("field_gun", t.x, t.y, t.a, 0.8)
  end),
})
