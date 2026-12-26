-- What each of the 42 cards does, for either side. Its numbers are at the top of cards.lua.
local W = MnB40k
local A, M = W.army, W.cards
local K = M.kit
local MOD, OWNER = "mud_and_blood_40000", W.id("cards")
local sin, cos, sqrt, min, max, pi, floor = math.sin, math.cos, math.sqrt, math.min, math.max, math.pi, math.floor
local N = K.N
local DO, AREA, state, book, later = K.DO, K.AREA, K.state, K.book, K.later
local chance, either, around, on_map, toward, own_edge, apart = K.chance, K.either, K.around, K.on_map, K.toward, K.own_edge, K.apart
local hear, mark, ring, drop, barrage, area, prey, heavy = K.hear, K.mark, K.ring, K.drop, K.barrage, K.area, K.prey, K.heavy
local living, ids_of, middle, walk, gather, arrive = K.living, K.ids_of, K.middle, K.walk, K.gather, K.arrive
local bunches, bunch, nodes, land, run = K.bunches, K.bunch, K.nodes, K.land, K.run

-- What stays on the ground for a while. -------------------------------------------------------------------------------
function AREA.cloud(a) A.near(a.x, a.y, a.r, function(s) QM.Buffs.give(s, W.id("card_hidden")) end, a.side) end
function AREA.growth(a, dt)
  A.near(a.x, a.y, a.r, function(s)
    if s.faction == a.side then A.heal(s, N.capillary_growth.heals * dt) else QM.Buffs.give(s, W.id("card_tendrils")) end
  end)
end
function AREA.gas(a, dt) A.near(a.x, a.y, a.r, function(s) A.hurt(s, N.looted_shell.gas * dt, { kind = "gas" }) end) end
function AREA.flare(a)
  A.near(a.x, a.y, a.r, function(s)
    unstealth(s)
    s.flagged = max(s.flagged, 2)
  end, W.other(a.side))
  for _, v in ipairs(player.deployedVehicles) do
    if v.faction ~= a.side and apart(v, a.x, a.y) <= a.r then v.flagged = max(v.flagged or 0, 2) end
  end
end

-- One point of armour less, on soldiers until some time after the rain, on vehicles until somebody repairs them.
local function eat(s, till)
  s.wh.cards = s.wh.cards or {}
  if s.wh.cards.acid then
    s.wh.cards.acid = till
  elseif s.wh.armour > 0 then
    s.wh.cards.acid, s.wh.armour = till, s.wh.armour - 1
    table.insert(state().eaten, s.id)
  end
end
function AREA.acid(a, dt)
  A.near(a.x, a.y, a.r, function(s)
    A.hurt(s, N.acid_rain.hurts * dt, { kind = "acid", pen = 3 })
    if s.wh then eat(s, W.now() + N.acid_rain.back) end
  end)
  for _, v in ipairs(player.deployedVehicles) do
    if v.wh and v.health > 0 and apart(v, a.x, a.y) <= a.r then v.wh.eaten = 1 end        -- vehicles.lua, until it is repaired
  end
end

-- Medicine for the wounded, grenades for those who have thrown theirs, melta charges for whoever comes first.
function AREA.crate(a)
  A.near(a.x, a.y, a.r, function(s)
    local cool = s.wh and s.wh.cool
    if a.medicine > 0 and s.health < s.maxHealth - 20 then
      a.medicine = a.medicine - 1
      A.heal(s, N.munitorum_drop.heals)
      floatyText(s, "Medicine")
    end
    if a.grenades > 0 and cool then
      for skill in pairs(cool) do
        if skill:find("grenade", 1, true) and cool[skill] > W.now() and a.grenades > 0 then
          a.grenades, cool[skill] = a.grenades - 1, nil
          floatyText(s, "Grenades")
        end
      end
    end
    if a.melta > 0 and s.wh and not (s.wh.cards and s.wh.cards.melta) then
      a.melta = a.melta - 1
      s.wh.cards = s.wh.cards or {}
      s.wh.cards.melta = true
      floatyText(s, "Melta charge")
    end
  end, a.side)
  return a.medicine + a.grenades + a.melta == 0
end
-- Whoever has a melta charge sets it on the first vehicle or monster he can touch.
local function melta(s)
  for _, p in ipairs(prey(s.faction, s.x, s.y, 70)) do
    if p[3] or p[2] >= 500 then
      s.wh.cards.melta = nil
      drop(s.faction, 1.5, "card_hunter", p[1].x, p[1].y, { quiet = true })
      floatyText(s, "Melta charge set")
      return
    end
  end
end

W.every(1, function()
  local eaten, now = state().eaten, W.now()
  for i = #eaten, 1, -1 do
    local s = A.by_id(eaten[i])
    local acid = s and s.wh.cards and s.wh.cards.acid
    if not acid or acid <= now then
      if acid then s.wh.cards.acid, s.wh.armour = nil, s.wh.armour + 1 end
      table.remove(eaten, i)
    end
  end
  for _, side in ipairs({ "allied", "axis" }) do
    for _, s in ipairs(A.all(side)) do if s.wh and s.wh.cards and s.wh.cards.melta then melta(s) end end
  end
end, "cards")

-- Shoots at whoever is closest, and lets a mine go now and then. Enemies in range shoot back.
function AREA.sporocyst(a, dt)
  local n, near, shooters = N.sporocyst, nil, 0
  A.near(a.x, a.y, n.sees, function(s, d)
    if not near or d < apart(near, a.x, a.y) then near = s end
    if s.weapon and d <= (tonumber(s.weapon.range) or 40) then shooters = shooters + 1 end
  end, W.other(a.side))
  a.health = a.health - shooters * 3 * dt        -- shortcut: guesses their fire, until bullets can hit a thing on the map
  if a.health <= 0 then
    createExplosion(W.id("card_bio"), a.x, a.y)
    return true
  end
  a.shoot, a.mine = a.shoot - dt, a.mine - dt
  if near and a.shoot <= 0 then
    a.shoot = n.shoots
    a.shot = { x = near.x, y = near.y, at = W.now() }
    drop(a.side, 0.3, "card_bio", near.x, near.y, { quiet = true })
  end
  if near and a.mine <= 0 then
    a.mine = n.mines
    QM.Ordnance.callIn(W.id("card_spore_mine"), near.x, near.y, nil, a.side)
  end
end
QM.Events.on("explosion", function(tag, x, y)
  if type(x) ~= "number" or not W.side("allied") then return end
  -- An explosion does anything from 1 to its damage. A missile or a melta charge on something large is never wasted.
  if tag == W.id("card_hunter") then
    A.near(x, y, 45, function(s) if heavy(W.other(s.faction), s.x, s.y, 1) then A.hurt(s, N.hunter_killer_strike.sure, { kind = "blast", weapon = tag }) end end)
  end
  for _, a in ipairs(state().areas) do
    if a.kind == "sporocyst" and tag ~= W.id("card_bio") and apart(a, x, y) < 90 then a.health = a.health - 120 end
  end
end, OWNER)

-- What the machine makes of a map. ------------------------------------------------------------------------------------
local MOST = 1.5                       -- no score is higher, however many stand there
-- The seen enemy with most others round him, and how many. None where our own would be hit.
local function crowd(side, view, r, spare)
  local seen, best, x, y = view.seen, 0, nil, nil
  for i = 1, #seen, max(1, floor(#seen / 25)) do
    local foe, n = seen[i], 0
    for _, other in ipairs(seen) do if apart(foe, other.x, other.y) <= r then n = n + 1 end end
    if n > best then
      local near = false
      if not spare then A.near(foe.x, foe.y, r + 60, function() near = true return true end, side) end
      if not near then best, x, y = n, foe.x, foe.y end
    end
  end
  return best, x, y
end
local function strike(r, enough)
  return function(side, view)
    local n, x, y = crowd(side, view, r)
    if n >= enough / 2 then return min(MOST, n / enough), x, y end
  end
end
-- Along a line there are more of them than round a spot.
local function strafe(id, enough)
  return function(side, view)
    local _, x, y = crowd(side, view, 250)
    if not x then return end
    local n = 0
    for _, foe in ipairs(view.seen) do if math.abs(foe.x - x) < N[id].long / 2 and math.abs(foe.y - y) < 70 then n = n + 1 end end
    if n >= enough / 2 then return min(MOST, n / enough), x, y end
  end
end
-- More people are worth more the fewer there are, and they come where ours are.
local function helpers(ahead)
  return function(side, view)
    local ours = A.all(side)
    if #ours == 0 then return end
    local x, y = middle(ours)
    return min(1.2, (#view.seen + 8) / (#ours + 8) * 0.6), x + toward(side) * ahead, y
  end
end
-- Between ours and them.
local function between(share, score)
  return function(side, view)
    if #view.seen < 4 or A.count(side) < 4 then return end
    local ox, oy = middle(A.all(side))
    local tx, ty = middle(view.seen)
    return score, ox + (tx - ox) * share, oy + (ty - oy) * share
  end
end
local function hurt_crowd(side, enough)
  local list = {}
  for _, s in ipairs(A.all(side)) do if s.health < s.maxHealth * 0.6 then list[#list + 1] = s end end
  if #list < enough / 2 then return end
  local x, y = middle(list)
  return min(MOST, #list / enough), x, y
end

-- Fire that is called in where somebody aims: at whoever has been marked near there, as close together as the Guard has it aimed,
-- and as one barrage, which can be moved while it lasts. run(side, x, y, spread).
local function aimed(run)
  return function(side, x, y)
    local tx, ty, spread = W.guard.aimed(side, x, y)
    M.barrage(side, tx, ty, function() run(side, tx, ty, spread) end)
  end
end
--- Everything that fn() orders for later is one barrage round x, y.
function M.barrage(side, x, y, fn)
  local st = state()
  local jobs, marks = #st.jobs, #st.marks
  fn()
  st.barrages = st.barrages or {}
  st.last_barrage = (st.last_barrage or 0) + 1
  for i = jobs + 1, #st.jobs do st.jobs[i].barrage = st.last_barrage end
  for i = marks + 1, #st.marks do st.marks[i].barrage = st.last_barrage end
  table.insert(st.barrages, { nr = st.last_barrage, side = side, x = x, y = y })
end
--- The barrage of a side whose spot is nearest to this one and that still has something to come down, and how far off it is.
function M.under_way(side, x, y)
  local st, left, best, least = state(), {}, nil, nil
  for _, j in ipairs(st.jobs) do if j.barrage then left[j.barrage] = true end end
  for i = #(st.barrages or {}), 1, -1 do
    local b = st.barrages[i]
    if not left[b.nr] then table.remove(st.barrages, i)
    elseif b.side == side then
      local d = apart(b, x, y)
      if not least or d < least then best, least = b, d end
    end
  end
  return best, least
end
--- What is still to come of a barrage lands so much further along and across the map.
function M.shift(b, dx, dy)
  b.x, b.y = b.x + dx, b.y + dy
  for _, list in ipairs({ state().jobs, state().marks }) do
    for _, j in ipairs(list) do
      if j.barrage == b.nr and j.x then
        j.x, j.y = j.x + dx, list == state().jobs and on_map(j.y + dy) or j.y + dy
        if j.x2 then j.x2, j.y2 = j.x2 + dx, j.y2 + dy end
      end
    end
  end
end

K.strike, K.aimed = strike, aimed          -- for the cards of armies from other mods

-- The Guard's. --------------------------------------------------------------------------------------------------------
W.card("mortar_barrage", {
  calls = "artillery", want = strike(130, 5), run = aimed(function(side, x, y, spread) barrage(side, "mortar_barrage", "card_mortar", x, y, nil, spread) end),
})
W.card("basilisk", {
  calls = "artillery", want = strike(170, 9),
  run = aimed(function(side, x, y, spread)
    hear("howitzerFireFar", x, y)
    barrage(side, "basilisk", "card_basilisk", x, y, function() return { shakes = 260 } end, spread)
  end),
})
W.card("smoke_screen", {
  calls = "artillery", want = between(0.5, 0.5),
  run = function(side, x, y)
    local n = N.smoke_screen
    local half = (n.puffs - 1) * n.gap / 2
    mark(side, "smoke_screen", x, y - half, n.wait, { x2 = x, y2 = y + half, wide = 40 })
    for i = 1, n.puffs do later(n.wait + chance() * 0.6, "smoke", { x = x, y = y - half + (i - 1) * n.gap, lasts = n.lasts }) end
  end,
})
W.card("munitorum_drop", {
  calls = "supply", want = function(side) return hurt_crowd(side, 5) end,
  run = function(side, x, y)
    ring(side, "munitorum_drop", x, y)
    later(N.munitorum_drop.wait, "crate", { side = side, x = x, y = y, falls = "crate" })
  end,
})
function DO.crate(j)
  local n = N.munitorum_drop
  area("crate", j.side, j.x, j.y, n.radius, 1e9, { medicine = n.medicine, grenades = n.grenades, melta = n.melta })
  hear("crateDrop", j.x, j.y)
end
W.card("valkyrie", {
  calls = "airstrike", brings = N.valkyrie.scions, want = helpers(150),
  run = function(side, x, y)
    land(side, "valkyrie", "valkyrie", x, y, { what = "scions", side = side, x = x, y = y }, { shy = true, health = N.valkyrie.health })
  end,
})
function DO.scions(j)
  local list = arrive(j.side, { { "kasrkin", N.valkyrie.scions } }, j.x, j.y, 60)
  gather(j.side, "section", nil, list, "Tempestus Scions")
end
W.card("lightning_strike", {
  calls = "airstrike", want = strafe("lightning_strike", 6),
  run = function(side, x, y)
    run(side, "lightning_strike", "lightning", x, y, function(sx, sy, t) drop(side, t, "card_autocannon", sx, sy, { quiet = true }) end)
  end,
})
W.card("creeping_barrage", {
  calls = "artillery", want = strike(300, 12),
  run = aimed(function(side, x, y, spread)
    local n, dir = N.creeping_barrage, toward(side)
    local half = (n.across - 1) * n.apart / 2
    hear("farShot", x, y)
    for row = 1, n.rows do
      local at, rx = n.wait + (row - 1) * n.pace, x + dir * (row - 1) * n.step
      mark(side, "creeping_barrage", rx, y - half, at, { x2 = rx, y2 = y + half, wide = 40, plain = row > 1 })
      for i = 1, n.across do drop(side, at + chance() * 0.8, "card_mortar", rx + either(20 * spread), y - half + (i - 1) * n.apart + either(25 * spread)) end
    end
  end),
})
W.card("flare_shells", {
  calls = "artillery",
  want = function(side, view)
    if player.bcModNight ~= 1 or #view.seen > 5 or A.count(side) == 0 then return end
    local x, y = middle(A.all(side))
    return 0.6, x + toward(side) * 500, y
  end,
  run = function(side, x, y)
    local n = N.flare_shells
    ring(side, "flare_shells", x, y)
    hear("flareFire", x, y)
    later(n.wait, "area", { kind = "flare", side = side, x = x, y = y, r = n.radius, lasts = n.lasts })
  end,
})
W.card("scattered_mines", {
  calls = "supply", want = between(0.45, 0.6),
  run = function(side, x, y)
    local n = N.scattered_mines
    local y1, y2 = on_map(y - n.high / 2), on_map(y + n.high / 2)
    mark(side, "scattered_mines", x, y1, n.wait, { x2 = x, y2 = y2, wide = n.wide })
    for i = 1, n.mines do
      later(n.wait + chance(), "mine", { side = side, x = x + either(n.wide), y = y1 + (y2 - y1) * (i - 0.5) / n.mines, falls = "mine" })
    end
  end,
})
function DO.mine(j)
  player.mineField[#player.mineField + 1] = {
    faction = j.side, type = "ATMine", x = j.x, y = j.y, radius = 25, explo = W.id("card_mine"), flagged = j.side == "allied" and 1 or 0,
  }
  hear("mineDrop", j.x, j.y)
end
W.card("reserve_section", {
  aim = "none", brings = 9, want = helpers(0),
  run = function(side)
    local n, x, y = N.reserve_section, own_edge(side), QM.Camera.height() / 2
    mark(side, "reserve_section", x, y, n.wait, { r = 90 })
    later(n.wait, "section", { side = side, x = x, y = y })
  end,
})
function DO.section(j)
  local list = arrive(j.side, { { "sergeant", 1 }, { "cadian", 8 } }, j.x, j.y, 80)
  walk(gather(j.side, "section", list[1], list), list, j.x + toward(j.side) * N.reserve_section.walk, j.y)
end
W.card("hunter_killer_strike", {
  can = function(side, x, y)
    if heavy(side, x, y, N.hunter_killer_strike.radius) then return true end
    return false, "There's no enemy vehicle or monster near that spot."
  end,
  want = function(side, view)
    for _, foe in ipairs(view.vehicles or {}) do return 1, foe.x, foe.y end
    for _, foe in ipairs(view.seen) do if heavy(side, foe.x, foe.y, 40) then return 1, foe.x, foe.y end end
  end,
  run = function(side, x, y)
    local best = heavy(side, x, y, N.hunter_killer_strike.radius)
    ring(side, "hunter_killer_strike", x, y)
    later(N.hunter_killer_strike.wait, "missile", { side = side, ordnance = "card_hunter", x = x, y = y, target = best[1].id, vehicle = best[3] })
  end,
})
-- Sandbags along the line, and wire in front of them. Wire can't be turned, so a line that runs level has it at the enemy's end only.
W.card("field_works", {
  aim = "line",
  want = function(side)
    if A.count(side) < 5 then return end
    local x, y = middle(A.all(side))
    x = x + toward(side) * 50
    return 0.4, x, on_map(y - 200), x, on_map(y + 200)
  end,
  run = function(side, x, y, x2, y2)
    local n = N.field_works
    x2, y2 = x2 or x, y2 or on_map(y + n.long)
    local long = max(1, sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2))
    local k = min(1, n.long / long)
    x2, y2 = x + (x2 - x) * k, y + (y2 - y) * k
    mark(side, "field_works", x, y, n.wait, { x2 = x2, y2 = y2, wide = 30 })
    local pieces = max(1, floor(long * k / n.gap + 0.5))
    local level = math.abs(x2 - x) > math.abs(y2 - y)
    local last = (x2 > x) == (toward(side) > 0) and pieces or 1
    for i = 1, pieces do
      local part = (i - 0.5) / pieces
      later(n.wait * i / pieces, "works", { side = side, x = x + (x2 - x) * part, y = y + (y2 - y) * part, level = level,
        turn = math.deg(math.atan2(y2 - y, x2 - x)), wire = not level or i == last })
    end
  end,
})
function DO.works(j)
  local cover = N.field_works.cover
  -- Only the picture is turned with it, so its cover lies along the line by itself.
  if j.level then cover = { shape = "box", value = cover, width = 136, length = 50 } end
  QM.Map.place("sandBags", j.x, j.y, { cover = cover, side = j.side, rotation = j.turn, id = W.id("card_works") })
  if j.wire then QM.Map.place("barbWire", j.x + toward(j.side) * (j.level and 95 or 75), j.y, { side = j.side, id = W.id("card_works") }) end
  hear("buildSound", j.x, j.y)
end
local function downed(side, x, y)
  local out = {}
  for _, s in ipairs(player.deployedTroops) do
    if s.faction == side and s.wh and s.dead == 0 and s.health > 0 and s.health <= 10 and apart(s, x, y) <= N.medevac_flight.radius then out[#out + 1] = s end
  end
  return out
end
W.card("medevac_flight", {
  calls = "airstrike",
  can = function(side, x, y)
    if #downed(side, x, y) > 0 then return true end
    return false, "None of your soldiers is down near that spot."
  end,
  want = function(side)
    for _, s in ipairs(player.deployedTroops) do
      if s.faction == side and s.dead == 0 and s.health > 0 and s.health <= 10 then
        local n = #downed(side, s.x, s.y)
        if n >= 2 then return n / 4, s.x, s.y end
      end
    end
  end,
  run = function(side, x, y) land(side, "medevac_flight", "valkyrie", x, y, { what = "medevac", side = side, x = x, y = y }) end,
})
-- They are kept as the game keeps a vehicle's crew, off the map and out of every count, so a battle's result still has them.
function DO.medevac(j)
  for _, s in ipairs(downed(j.side, j.x, j.y)) do
    s.wh.cards = { evacuated = true }                  -- battle.lua counts him among the wounded
    W.groups.leave(s)
    s.x, s.y, s.targetx, s.targety, s.dead, s.health = 10000, 10000, 10000, 10000, 1, 0
  end
end
W.card("orbital_lance", {
  calls = "artillery", want = strike(150, 14),
  run = aimed(function(side, x, y)
    local n = N.orbital_lance
    ring(side, "orbital_lance", x, y, n.burns)
    later(n.wait - 5, "sound", { name = "lance_warming", x = x, y = y })       -- five seconds long, and then it strikes
    drop(side, n.wait, "card_lance", x, y, { quiet = true, shakes = 300 })
    later(n.wait, "area", { kind = "beam", side = side, x = x, y = y, r = n.radius, lasts = n.burns })
  end),
})

-- The Orks'. ----------------------------------------------------------------------------------------------------------
W.card("lobba", { calls = "artillery", want = strike(230, 7), run = function(side, x, y) barrage(side, "lobba", "card_lobba", x, y) end })
W.card("more_boyz", {
  brings = N.more_boyz.boyz, want = helpers(0),
  run = function(side, x, y)
    ring(side, "more_boyz", x, y)
    later(N.more_boyz.wait, "boyz", { side = side, x = x, y = y })
  end,
})
function DO.boyz(j)
  local x = own_edge(j.side)
  local list = arrive(j.side, { { "slugga_boy", N.more_boyz.boyz } }, x, j.y, 90)
  local g = gather(j.side, "mob", nil, list)
  if not W.vehicles.spawn("trukk", j.side, x, j.y, { riders = list, to = { j.x, j.y } }) then walk(g, list, j.x, j.y) end
  later(1, "boyz_join", { side = j.side, ids = ids_of(list), group = g and g.id })
end
-- Once all of them are out: the mob that is close to them has ten more.
function DO.boyz_join(j)
  local g, x, y = W.groups.get(j.group), nil, nil
  if not g then return end
  for _, id in ipairs(j.ids) do
    local s = A.by_id(id)
    if s and W.vehicles.of(s) then return later(1, "boyz_join", j) end
  end
  x, y = W.groups.centre(g)
  for _, b in ipairs(x and bunches(j.side, "mob", x, y) or {}) do
    if b.group and b.group ~= g.id and b.away <= N.more_boyz.join then return W.groups.join(W.groups.get(b.group), g) end
  end
end
W.card("dakkajet", {
  calls = "airstrike", want = strafe("dakkajet", 8),
  run = function(side, x, y)
    -- Now and then he hits what was meant. The strip on the ground is as wide as he may be off.
    local n = N.dakkajet
    local off = chance() < 0.4 and 0 or either(n.astray)
    run(side, "dakkajet", "dakkajet", x, y, function(sx, sy, t) drop(side, t, "card_dakka", sx, sy + off, { quiet = true }) end, n.astray + n.wide)
  end,
})
W.card("burna_bommer", {
  calls = "airstrike", want = strafe("burna_bommer", 8),
  run = function(side, x, y)
    run(side, "burna_bommer", "burna_bommer", x, y, function(sx, sy, t)
      drop(side, t, "card_burna", sx, sy, { quiet = true, burns = N.burna_bommer.burns, falls = "bomb" })
    end)
  end,
})
W.card("scrap_heap", {
  want = between(0.25, 0.35),
  run = function(side, x, y)
    ring(side, "scrap_heap", x, y)
    drop(side, N.scrap_heap.wait, "card_thump", x, y, { falls = "scrap" })
    later(N.scrap_heap.wait + 0.2, "scrap", { side = side, x = x, y = y })          -- after the blast, which would take it away
  end,
})
local scrap
W.on("ready", function()               -- named here as well, or a saved battle draws a crate in its place
  scrap = QM.Files.image(MOD, "vehicles/orks/looted_wagon/husk.png")
  QM.Map.image_name(scrap, W.id("scrap_heap"))
end, "cards")
function DO.scrap(j)
  QM.Map.place("prop", j.x, j.y, {
    image = scrap, image_key = W.id("scrap_heap"), size = 20, rotation = chance(360),
    cover = { shape = "round", value = N.scrap_heap.cover, radius = 75 }, side = j.side, id = W.id("scrap_heap"),
  })
  hear("metalSlam", j.x, j.y)
end
W.card("rokkit_barrage", {
  calls = "artillery", want = strike(300, 9),
  run = function(side, x, y)
    local n = N.rokkit_barrage
    ring(side, "rokkit_barrage", x, y, n.rokkits * n.gap)
    for i = 1, n.rokkits do later(n.wait + (i - 1) * n.gap, "rokkit", { side = side, x = x, y = y }) end
  end,
})
function DO.rokkit(j)
  local all = prey(j.side, j.x, j.y, N.rokkit_barrage.radius)
  local p = #all > 0 and all[chance(#all)]
  local x, y = around(j.x, j.y, N.rokkit_barrage.radius)
  DO.missile({ side = j.side, ordnance = "card_rokkit", x = x, y = y, target = p and p[1].id, vehicle = p and p[3] })
end
W.card("rok_drop", {
  want = strike(180, 9),
  run = function(side, x, y)
    ring(side, "rok_drop", x, y)
    drop(side, N.rok_drop.wait, "card_rok", x, y, { falls = "rok" })
    later(N.rok_drop.wait + 0.3, "rok", { side = side, x = x, y = y })
  end,
})
function DO.rok(j)
  QM.Map.place("rock", j.x, j.y, { side = j.side, id = W.id("rok") })
  if chance() < N.rok_drop.chance then later(2, "rok_mob", j) end
end
function DO.rok_mob(j)
  local list = arrive(j.side, { { "nob", 1 }, { "slugga_boy", N.rok_drop.boyz } }, j.x, j.y, 90)
  gather(j.side, "mob", list[1], list)
end
W.card("grot_bomb", {
  want = strike(90, 5),
  run = function(side, x, y)
    -- The Grot goes for whatever has most round it, and for a vehicle before that.
    local best, most
    for _, p in ipairs(prey(side, x, y, N.grot_bomb.radius)) do
      local n = p[3] and 10 or 0
      A.near(p[1].x, p[1].y, 85, function() n = n + 1 end, W.other(side))
      if not most or n > most then best, most = p, n end
    end
    ring(side, "grot_bomb", x, y)
    later(N.grot_bomb.wait, "missile", { side = side, ordnance = "card_grot", x = x, y = y, target = best and best[1].id, vehicle = best and best[3] })
  end,
})
W.card("squigs_away", {
  brings = N.squigs_away.squigs, want = strike(120, 5),
  run = function(side, x, y)
    ring(side, "squigs_away", x, y)
    drop(side, N.squigs_away.wait, "card_thump", x, y, { falls = "crate" })
    later(N.squigs_away.wait + 0.2, "squigs", { side = side, x = x, y = y })
  end,
})
function DO.squigs(j)
  gather(j.side, "mob", nil, arrive(j.side, { { "squig_herd", N.squigs_away.squigs } }, j.x, j.y, 40), "Squigs")
  hear("crateDestroyed", j.x, j.y)
end
W.card("drum_krew", {
  brings = N.drum_krew.drummers, want = helpers(-150),
  run = function(side, x, y)
    ring(side, "drum_krew", x, y)
    later(N.drum_krew.wait, "drummers", { side = side, x = x, y = y })
  end,
})
function DO.drummers(j)
  local list = arrive(j.side, { { "slugga_boy", N.drum_krew.drummers } }, own_edge(j.side), j.y, 50)
  local g = gather(j.side, "mob", nil, list, "Drum Krew")
  walk(g, list, j.x, j.y)
  state().areas[#state().areas + 1] = { kind = "drums", side = j.side, x = j.x, y = j.y, r = 0, from = W.now(), till = 1e9, ids = ids_of(list) }
end
--- How many of a side's drummers are alive. The Waaagh! bar fills while there are any.
function M.drummers(side)
  local n = 0
  for _, a in ipairs(state().areas) do
    if a.kind == "drums" and a.side == side then n = n + #living(a.ids) end
  end
  return n
end
function AREA.drums(a, dt)
  local list = living(a.ids)
  W.orks.add_to_bar(a.side, N.drum_krew.fills * #list * dt)
  for _, s in ipairs(list) do if apart(s, a.x, a.y) < N.drum_krew.reach and floor(W.now()) % 2 == 0 then hear("thump", s.x, s.y) break end end
  return #list == 0
end
W.card("looted_shell", {
  calls = "artillery", want = strike(110, 4),
  run = function(side, x, y)
    ring(side, "looted_shell", x, y)
    later(N.looted_shell.wait - 1.6, "sound", { name = "falling", x = x, y = y })
    later(N.looted_shell.wait, "looted", { side = side, x = x, y = y, falls = "shell" })
  end,
})
function DO.looted(j)
  local n, kind = N.looted_shell, chance(4)
  if kind == 1 then
    area("gas", j.side, j.x, j.y, n.radius, n.lasts)
  elseif kind == 2 then
    for _, d in ipairs({ { 0, 0 }, { -60, 0 }, { 60, 0 }, { 0, -60 }, { 0, 60 } }) do DO.smoke({ x = j.x + d[1], y = j.y + d[2], lasts = n.lasts }) end
  elseif kind == 3 then
    DO.blast({ side = j.side, explosion = "card_burna", x = j.x, y = j.y, burns = n.lasts })
    for _ = 1, 3 do QM.Fire.start(j.x + either(60), j.y + either(60), { size = 7, time = n.lasts }) end
  else
    area("dud", j.side, j.x, j.y, 0, 60)
  end
end
W.card("tellyporta", {
  can = function(side, x, y)
    if bunch(side, "mob", x, y, N.tellyporta.least) then return true end
    return false, "There's no mob far enough from that spot."
  end,
  want = function(side, view)
    local n, x, y = crowd(side, view, 200, true)
    if n >= 4 and bunch(side, "mob", x, y, 700) then return n / 8, x - toward(side) * 200, y end
  end,
  run = function(side, x, y)
    local mob = bunch(side, "mob", x, y, N.tellyporta.least)
    local tx, ty = around(x, y, N.tellyporta.radius)
    ring(side, "tellyporta", x, y)
    mark(side, "tellyporta", mob.x, mob.y, N.tellyporta.wait, { r = 100, plain = true })
    later(N.tellyporta.wait, "teleport", { side = side, x = tx, y = ty, ids = ids_of(mob), group = mob.group })
    hear("teleport", mob.x, mob.y)
  end,
})
local function place(list, x, y)
  local mx, my = middle(list)
  local wide = 0
  for _, s in ipairs(list) do wide = max(wide, apart(s, mx, my)) end
  local k = min(1, 130 / max(1, wide))           -- a mob that is all over the field comes out as one
  for _, s in ipairs(list) do
    s.x, s.y = x + (s.x - mx) * k, on_map(y + (s.y - my) * k)
    s.targetx, s.targety = s.x, s.y
  end
end
function DO.teleport(j)
  local list = living(j.ids)
  if #list == 0 then return end
  for _, s in ipairs(list) do QM.Particles.spawn("wh_flash", s.x, s.y) end
  place(list, j.x, j.y)
  hear("teleport", j.x, j.y)
  for _, s in ipairs(list) do QM.Particles.spawn("wh_flash", s.x, s.y) end
  walk(W.groups.get(j.group), list, j.x, j.y)
end
W.card("stikkbomb_rain", {
  calls = "artillery", want = strike(300, 10),
  run = function(side, x, y)
    local n = N.stikkbomb_rain
    ring(side, "stikkbomb_rain", x, y, n.bombs * n.gap)
    for i = 1, n.bombs do
      local bx, by = around(x, y, n.radius)
      drop(side, n.wait + (i - 1) * n.gap, "card_stikkbomb", bx, by, { quiet = true, falls = "bomb" })
    end
  end,
})
W.card("fungus_beer", {
  can = function(side, x, y)
    if bunch(side, "mob", x, y, 0, N.fungus_beer.radius) then return true end
    return false, "There's no mob near that spot."
  end,
  want = function(side)
    local score, x, y = hurt_crowd(side, 8)
    if x and bunch(side, "mob", x, y, 0, N.fungus_beer.radius) then return score, x, y end
  end,
  run = function(side, x, y)
    local mob = bunch(side, "mob", x, y, 0, N.fungus_beer.radius)
    mark(side, "fungus_beer", mob.x, mob.y, N.fungus_beer.wait, { r = 100 })
    later(N.fungus_beer.wait, "beer", { ids = ids_of(mob), group = mob.group })
  end,
})
function DO.beer(j)
  for _, s in ipairs(living(j.ids)) do
    A.heal(s, s.maxHealth)
    QM.Buffs.give(s, W.id("card_beer"))
    floatyText(s, "Beer!")
  end
  area("glow", nil, 0, 0, 0, 20, { ids = j.ids, tint = "beer" })
  local g = W.groups.get(j.group)
  if g then g.itch = 0 end
end

-- The Tyranids'. ------------------------------------------------------------------------------------------------------
W.card("spore_mines", {
  calls = "airstrike", want = strike(200, 5),
  run = function(side, x, y)
    -- Each circles a spot of its own, so that they don't all fall on the same one.
    local n = N.spore_mines
    ring(side, "spore_mines", x, y, 12)
    for i = 1, n.mines do
      local a = i / n.mines * 2 * pi
      later(n.wait + i * 0.2, "spore", { side = side, x = x + cos(a) * 90, y = on_map(y + sin(a) * 90) })
    end
  end,
})
function DO.spore(j) QM.Ordnance.callIn(W.id("card_spore_mine"), j.x, j.y, nil, j.side) end
W.card("spore_cloud", {
  want = between(0.4, 0.5),
  run = function(side, x, y)
    local n = N.spore_cloud
    ring(side, "spore_cloud", x, y)
    later(n.wait, "sound", { name = "smokePop", x = x, y = y })
    later(n.wait, "area", { kind = "cloud", side = side, x = x, y = y, r = n.radius, lasts = n.lasts })
  end,
})
W.card("endless_swarm", {
  brings = N.endless_swarm.gaunts,
  can = function(side)
    if nodes(side, 0, 0) then return true end
    return false, "You have no synapse creature left on the field."
  end,
  want = function(side, view)
    local node = view.seen[1] and nodes(side, view.seen[1].x, view.seen[1].y)
    if node then return 0.8, node.x + toward(side) * 100, node.y end
  end,
  run = function(side, x, y)
    -- As near to the spot as the closest node reaches.
    local n, node = N.endless_swarm, nodes(side, x, y)
    local away = apart(node, x, y)
    if away > n.reach then x, y = node.x + (x - node.x) * n.reach / away, node.y + (y - node.y) * n.reach / away end
    ring(side, "endless_swarm", x, y, 2)
    later(n.wait, "gaunts", { side = side, x = x, y = y, node = node.id, burrow = true })
    hear("thump", x, y)
  end,
})
function DO.gaunts(j)
  local n = N.endless_swarm.gaunts / 2
  local list = arrive(j.side, { { "termagant", n }, { "hormagaunt", n } }, j.x, j.y, 80)
  for _, s in ipairs(list) do QM.Particles.spawn("wh_dust", s.x, s.y) end
  gather(j.side, "brood", A.by_id(j.node), list)
end
W.card("tyrannocyte", {
  brings = N.tyrannocyte.small, want = helpers(250),
  run = function(side, x, y)
    ring(side, "tyrannocyte", x, y)
    drop(side, N.tyrannocyte.wait, "card_thump", x, y, { falls = "pod" })
    later(N.tyrannocyte.wait, "pod", { side = side, x = x, y = y })
  end,
})
function DO.pod(j)
  area("pod", j.side, j.x, j.y, 0, 60)
  hear("splat", j.x, j.y)
  later(1, "hatch", { side = j.side, x = j.x, y = j.y })
end
function DO.hatch(j)
  if chance(2) == 1 then
    return gather(j.side, "solo", nil, arrive(j.side, { { "carnifex", 1 } }, j.x, j.y, 10))
  end
  gather(j.side, "brood", nodes(j.side, j.x, j.y), arrive(j.side, { { "termagant", N.tyrannocyte.small } }, j.x, j.y, 70))
end
W.card("harpy", {
  calls = "airstrike", want = strafe("harpy", 7),
  run = function(side, x, y)
    local n = N.harpy
    run(side, "harpy", "harpy", x, y, function(sx, sy, t, i)
      drop(side, t, "card_bio", sx, sy, { quiet = true })
      if i % 3 == 2 then later(t, "screech", { side = side, x = sx, y = y }) end
    end).outer = n.screech
  end,
})
function DO.screech(j)
  A.near(j.x, j.y, N.harpy.screech, function(s)
    if s.pinned == 1 or chance(100) <= QM.Buffs.total(s, "pin_resist") then return end
    s.state, s.stateTimer, s.actionTimer, s.aim, s.pinned = "pinned", N.harpy.pins, N.harpy.pins, 0, 1
    s.targetx, s.targety = s.x, s.y
  end, W.other(j.side))
  QM.Particles.spawn("wh_screech", j.x, j.y)
end
W.card("capillary_growth", {
  want = between(0.35, 0.6),
  run = function(side, x, y)
    local n = N.capillary_growth
    ring(side, "capillary_growth", x, y)
    later(n.wait, "area", { kind = "growth", side = side, x = x, y = y, r = n.radius, lasts = n.lasts })
    hear("splat", x, y)
  end,
})
W.card("sporocyst", {
  want = between(0.4, 0.8),
  run = function(side, x, y)
    ring(side, "sporocyst", x, y)
    later(N.sporocyst.wait, "sporocyst", { side = side, x = x, y = y })
  end,
})
function DO.sporocyst(j)
  area("sporocyst", j.side, j.x, j.y, N.sporocyst.sees, 1e9, { health = N.sporocyst.health, shoot = 1, mine = 4 })
  hear("splat", j.x, j.y)
end
W.card("acid_rain", {
  calls = "artillery", want = strike(230, 8),
  run = function(side, x, y)
    local n = N.acid_rain
    ring(side, "acid_rain", x, y, n.lasts)
    later(n.wait, "area", { kind = "acid", side = side, x = x, y = y, r = n.radius, lasts = n.lasts })
    later(n.wait, "sound", { name = "rain", x = x, y = y })
  end,
})
W.card("tunnel_swarm", {
  below = true,
  can = function(side, x, y)
    if bunch(side, "synapse", x, y, N.tunnel_swarm.least) then return true end
    return false, "There's no brood far enough from that spot."
  end,
  want = function(side, view)
    local n, x, y = crowd(side, view, 200, true)
    if n >= 4 and bunch(side, "synapse", x, y, 600) then return n / 7, x + toward(side) * 150, y end
  end,
  run = function(side, x, y)
    local brood = bunch(side, "synapse", x, y, N.tunnel_swarm.least)
    ring(side, "tunnel_swarm", x, y)
    mark(side, "tunnel_swarm", brood.x, brood.y, 1, { r = 100, plain = true })
    later(1, "dig", { side = side, x = x, y = y, ids = ids_of(brood) })
  end,
})
-- Under the ground they are far above the map, where nothing sees or hits them, so they stay in their group and in the save.
local UNDER = -4000
W.every(0, function()
  for _, a in ipairs(state().areas) do
    if a.kind == "under" then
      for _, s in ipairs(living(a.ids)) do
        s.x, s.y, s.targetx, s.targety, s.targetPointer = a.x, UNDER, a.x, UNDER, 0
        s.creature.deaf = 0                      -- it still hears its node down there
      end
    end
  end
end, "cards")
function DO.dig(j)
  local list = living(j.ids)
  if #list == 0 then return end
  local mx, my = middle(list)
  for _, s in ipairs(list) do
    QM.Particles.spawn("wh_dust", s.x, s.y)
    s.wh.cards = s.wh.cards or {}
    s.wh.cards.under = { s.x - mx, s.y - my }
  end
  state().areas[#state().areas + 1] = { kind = "under", side = j.side, x = j.x, y = j.y, r = 0, from = W.now(), till = 1e9, ids = j.ids }
  hear("thump", mx, my)
  later(N.tunnel_swarm.wait - 1, "surface", j)
end
function DO.surface(j)
  local areas, list = state().areas, living(j.ids)
  for i = #areas, 1, -1 do if areas[i].kind == "under" and areas[i].ids[1] == j.ids[1] then table.remove(areas, i) end end
  for _, s in ipairs(list) do
    local d = s.wh.cards.under
    s.wh.cards.under, s.x, s.y = nil, d[1], d[2]
  end
  if #list == 0 then return end
  place(list, j.x, j.y)
  for _, s in ipairs(list) do QM.Particles.spawn("wh_dust", s.x, s.y) end
  hear("thump", j.x, j.y)
end
W.card("hive_crone", {
  calls = "airstrike", want = strafe("hive_crone", 7),
  run = function(side, x, y)
    run(side, "hive_crone", "hive_crone", x, y, function(sx, sy, t) later(t, "spray", { side = side, x = sx, y = sy }) end)
  end,
})
function DO.spray(j)
  local n = N.hive_crone
  A.near(j.x, j.y, n.wide, function(s)
    if QM.Buffs.has(s, W.id("acid")) then return end       -- each is sprayed once in a run
    A.hurt(s, n.damage, { kind = "acid", pen = 1 })
    QM.Buffs.give(s, W.id("acid"))
  end, W.other(j.side))
  QM.Particles.spawn("wh_acid", j.x, j.y)
  for _, a in ipairs(M.air()) do if a.side ~= j.side and not a.down and apart(a, j.x, j.y) <= n.sees then M.hit(a, 1) end end
end
W.card("psychic_static", {
  aim = "none", want = function(side) if M.has(W.other(side)) >= 5 then return 0.6 end end,
  run = function(side)
    book(W.other(side)).silent = W.now() + N.psychic_static.lasts
    hear("scream", QM.Camera.to_map(640, 360))
  end,
})
W.card("regeneration", {
  aim = "none",
  can = function(side)
    if nodes(side, 0, 0) then return true end
    return false, "You have no synapse creature left on the field."
  end,
  want = function(side)
    local _, all = nodes(side)
    local n = 0
    for _, node in ipairs(all) do A.near(node.x, node.y, N.regeneration.radius, function(s) if s.health < s.maxHealth * 0.7 then n = n + 1 end end, side) end
    if n >= 4 then return n / 8 end
  end,
  run = function(side)
    local _, all = nodes(side)
    for _, node in ipairs(all) do mark(side, "regeneration", node.x, node.y, N.regeneration.wait, { r = N.regeneration.radius }) end
    later(N.regeneration.wait, "regenerate", { side = side })
  end,
})
function DO.regenerate(j)
  local _, all = nodes(j.side)
  local done = {}
  for _, node in ipairs(all) do
    A.near(node.x, node.y, N.regeneration.radius, function(s)
      if done[s] then return end
      done[s] = true
      A.heal(s, s.maxHealth / 3)
    end, j.side)
  end
end
W.card("mimic_call", {
  want = function(side, view)
    if #view.seen < 6 or A.count(side) == 0 then return end
    local x, y = middle(view.seen)
    return 0.4, x, y > QM.Camera.height() / 2 and 60 or QM.Camera.height() - 60
  end,
  run = function(side, x, y)
    ring(side, "mimic_call", x, y, N.mimic_call.lasts)
    book(W.other(side)).lure = { x = x, y = y, till = W.now() + N.mimic_call.lasts }
    hear("vox_click", x, y)
  end,
})
W.card("adrenal_bloom", {
  can = function(side, x, y)
    if bunch(side, "synapse", x, y, 0, N.adrenal_bloom.radius) then return true end
    return false, "There's no brood near that spot."
  end,
  want = function(side, view)
    for _, b in ipairs(bunches(side, "synapse", 0, 0)) do
      local foes = 0
      for _, foe in ipairs(view.seen) do if apart(b, foe.x, foe.y) < 250 then foes = foes + 1 end end
      if foes >= 5 then return foes / 9, b.x, b.y end
    end
  end,
  run = function(side, x, y)
    local brood = bunch(side, "synapse", x, y, 0, N.adrenal_bloom.radius)
    mark(side, "adrenal_bloom", brood.x, brood.y, N.adrenal_bloom.wait, { r = 100 })
    later(N.adrenal_bloom.wait, "bloom", { ids = ids_of(brood) })
  end,
})
function DO.bloom(j)
  for _, s in ipairs(living(j.ids)) do
    s.wh.cards = s.wh.cards or {}
    s.wh.cards.bloom = W.now() + N.adrenal_bloom.lasts
    QM.Buffs.give(s, W.id("card_bloom"))
  end
  area("glow", nil, 0, 0, 0, N.adrenal_bloom.lasts, { ids = j.ids, tint = "bloom" })
  later(N.adrenal_bloom.lasts, "wither", j)
end
function DO.wither(j)
  for _, s in ipairs(living(j.ids)) do
    s.wh.cards.bloom = nil
    QM.Damage.kill(s, { kind = "bloom", sure = true })
  end
end
-- After armour, so what is left is what he would lose. `sure`: Modular Creatures doesn't work the wound out again.
QM.Damage.on(function(s, amount, source)
  local bloom = s.wh and s.wh.cards and s.wh.cards.bloom
  if bloom and bloom > W.now() then
    source.sure = true
    return max(0, min(amount, s.health - 15))
  end
end, OWNER)
