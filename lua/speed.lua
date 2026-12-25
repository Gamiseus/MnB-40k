-- What a battle with hundreds of people on a map full of things costs. The game's own functions run and give their own answers, over
-- fewer things.
--
-- CUSTOM: the game walks a line of sight in steps of 10 pixels, and at each step it asks every piece of ground, every cloud of smoke and
-- every object of the whole map whether it is there. slowedDown and onIncline ask all the ground again, for everybody who walks. Here
-- they get what lies near the line or near him and is of the kind they look for. closestflaggedEnemy, which everybody asks who comes to
-- a halt, draws a line to each foe nearer than the best so far, in the order of the list, and only turns him towards the one it finds.
-- Here the nearest are tried first, and no more than a few. PerfKit does all this too. With it these are left alone, since each would
-- take the other's short list for the map's.
-- An explosion looks at everybody on the map, and copies a sound for each, before it asks how far away he is.
-- So does a fire, for everything that lies on the map.
-- Whoever is torn to pieces leaves thirty of them, and each drips blood as it flies: a thousand drops for one man. The game never has
-- thirty at once, and we do. Blood on the ground stays for the whole battle, and the game looks at each pool of it at every step.
-- QM checked: with map groups it keeps trees and rocks in a grid, the rest it leaves as it is. A helper could be: that grid for these
-- lists as well.
local W = MnB40k
local OWNER = W.id("speed")
local min, max, abs, floor, huge = math.min, math.max, math.abs, math.floor, math.huge

local PAD = 20            -- what has moved since the frame began
local COLUMN = 512
local LOOKS = 8           -- foes he looks for as he halts. If he sees none of the nearest, he goes on facing where he went
local DRIPS = 2500        -- with so many particles in the air, further pieces don't drip
local PIECES = 6000       -- and with so many, those that have come to rest go, which the game leaves for four minutes
local POOLS = 120         -- pools of the torn that stay, and
local SPOTS = 800         -- other stains. The oldest go first
local BURNT = 300         -- and marks of our own weapons
local DEAD = 300          -- of the dead the game keeps in its list of soldiers, those who have lain
local LAIN = 120          -- so many seconds. What lies on the ground isn't theirs any more, and stays

-- Where each entry of a list is, as a box: its middle and half its size. One without them is everywhere, and with false it doesn't count.
local function circle(e) return e.x, e.y, e.radius, e.radius end
local LISTS = {
  { name = "groundType", box = function(e)
    if e.name ~= "concrete" and e.name ~= "wood" and e.slowy ~= "yes" and (e.incline or 0) == 0 then return false end
    if e.radius and e.radius ~= 0 then return circle(e) end
    if not (e.x and e.y and e.width and e.length) then return end
    return e.x + e.width / 2, e.y + e.length / 2, abs(e.width) / 2, abs(e.length) / 2
  end },
  { name = "losBlockers", box = circle },
  { name = "placeables", box = circle },
}
for _, l in ipairs(LISTS) do l.x, l.y, l.w, l.h = {}, {}, {}, {} end

-- Read once in each step of the battle, and again when something has come or gone.
local function read(l, list)
  local n, now = #list, W.now()
  if l.list == list and l.n == n and l.at == now then return n end
  l.list, l.n, l.at, l.columns = list, n, now, nil
  for i = 1, n do
    local x, y, w, h = l.box(list[i])
    if x == false then l.x[i], l.y[i], l.w[i], l.h[i] = 0, 0, -huge, -huge
    elseif x and y and w and h then l.x[i], l.y[i], l.w[i], l.h[i] = x, y, w + PAD, h + PAD
    else l.x[i], l.y[i], l.w[i], l.h[i] = 0, 0, huge, huge end
  end
  return n
end

local function near_line(l, list, ax, ay, bx, by)
  local n, out, k = read(l, list), {}, 0
  local X, Y, H, V = l.x, l.y, l.w, l.h
  local mx, my, lx, ly = (ax + bx) / 2, (ay + by) / 2, abs(bx - ax) / 2, abs(by - ay) / 2
  local far = max(1, ((bx - ax) ^ 2 + (by - ay) ^ 2) ^ 0.5)
  local nx, ny = (ay - by) / far, (bx - ax) / far
  local at, px, py = nx * ax + ny * ay, abs(nx), abs(ny)
  for i = 1, n do
    local w, h = H[i], V[i]
    if abs(X[i] - mx) <= w + lx and abs(Y[i] - my) <= h + ly and (w == huge or abs(nx * X[i] + ny * Y[i] - at) <= w * px + h * py) then
      k = k + 1
      out[k] = list[i]
    end
  end
  return out
end

-- The ground in his strip of the map. Never empty: the game looks at his buffs beside each piece.
local function column(l, list, x)
  local n = read(l, list)
  if not l.columns then
    l.columns = {}
    for i = 1, n do
      local w = max(-1e5, min(l.w[i], 1e5))
      for c = floor((l.x[i] - w) / COLUMN), floor((l.x[i] + w) / COLUMN) do
        local at = l.columns[c] or {}
        l.columns[c] = at
        at[#at + 1] = list[i]
      end
    end
  end
  return l.columns[floor(x / COLUMN)] or { list[1] }
end

-- Takes the first so many of a list out that match. gone: called with each.
local function thin(list, match, n, gone)
  if n <= 0 then return end
  local k = 0
  for i = 1, #list do
    local e = list[i]
    list[i] = nil
    if n > 0 and match(e) then
      n = n - 1
      if gone then gone(e) end
    else
      k = k + 1
      list[k] = e
    end
  end
end

W.on("ready", function()
  -- Beyond twice the reach of its splinters it harms nobody, but a dying man may still be waiting for it.
  local blast, stun = exploDamageCheck, confuseTroops
  function _G.exploDamageCheck(s, e)
    if W.side("allied") and (s.health > 10 or s.called ~= 0) and (s.x - e.x) ^ 2 + (s.y - e.y) ^ 2 >= max(e.blastRadius / 2, e.fragRadius * 2) ^ 2 then return end
    return blast(s, e)
  end
  function _G.confuseTroops(e, range, ...)
    if not W.side("allied") then return stun(e, range, ...) end
    local all, near = player.deployedTroops, {}
    for _, s in ipairs(all) do if (s.x - e.x) ^ 2 + (s.y - e.y) ^ 2 < range ^ 2 then near[#near + 1] = s end end
    player.deployedTroops = near
    local ok, err = pcall(stun, e, range, ...)
    player.deployedTroops = all
    if not ok then error(err, 0) end
  end

  -- Each fire asks everything that lies on the map whether it is a body or a shell. Only those are shown to it.
  local burn = fireUpdate
  function _G.fireUpdate(...)
    if not (W.side("allied") and player.fire[1]) then return burn(...) end
    local all, some, gone = player.deco, {}, {}
    for _, e in ipairs(all) do
      if e.name == "axis_dead" or e.name == "allied_dead" or e.name:find("liveRound", 1, true) then
        some[#some + 1], gone[e] = e, true
      end
    end
    player.deco = some
    local ok, err = pcall(burn, ...)
    player.deco = all
    local new = {}
    for _, e in ipairs(some) do if gone[e] then gone[e] = nil else new[#new + 1] = e end end
    if next(gone) then thin(all, function(e) return gone[e] end, #all) end
    for _, e in ipairs(new) do all[#all + 1] = e end
    if not ok then error(err, 0) end
  end

  local tear = gib
  function _G.gib(...)
    local list = player.particles
    local n = #list
    tear(...)
    if n > DRIPS and W.side("allied") then for i = n + 1, #list do list[i].trail = "" end end
  end

  if package.loaded["includes/perfkit_sight"] then return end
  local busy = false
  -- The game's own function, on the short lists.
  local function on_line(see, ax, ay, bx, by, ...)
    if busy or not (ax and ay and bx and by) or not W.side("allied") then return see(...) end
    local p, one, two, three = player, player.groundType, player.losBlockers, player.placeables
    busy = true
    p.groundType = near_line(LISTS[1], one, ax, ay, bx, by)
    p.losBlockers = near_line(LISTS[2], two, ax, ay, bx, by)
    p.placeables = near_line(LISTS[3], three, ax, ay, bx, by)
    local ok, yes = pcall(see, ...)
    p.groundType, p.losBlockers, p.placeables, busy = one, two, three, false
    if not ok then error(yes, 0) end
    return yes
  end
  local line, unit, any = los, los2, los3
  function _G.los(ax, bx, ay, by, ...) return on_line(line, ax, ay, bx, by, ax, bx, ay, by, ...) end
  function _G.los2(a, b, ...) return on_line(unit, a.x, a.y, b.x, b.y, a, b, ...) end
  function _G.los3(a, b, ...) return on_line(any, a.x, a.y, b.x, b.y, a, b, ...) end

  for _, name in ipairs({ "slowedDown", "onIncline" }) do
    local ask = _G[name]
    _G[name] = function(s)
      local all = player.groundType
      if not (s and s.x and all[1]) or not W.side("allied") then return ask(s) end
      player.groundType = column(LISTS[1], all, s.x)
      local ok, yes = pcall(ask, s)
      player.groundType = all
      if not ok then error(yes, 0) end
      return yes
    end
  end

  local nearest = closestflaggedEnemy
  function _G.closestflaggedEnemy(s)
    if not W.side("allied") then return nearest(s) end
    local foes, x, y = {}, s.x, s.y
    for _, e in ipairs(player.deployedTroops) do
      if e.flagged > 0 and e.stealth <= 0 and e.faction ~= s.faction and e.health > 10 and e.id ~= s.id then foes[#foes + 1] = { e, (e.x - x) ^ 2 + (e.y - y) ^ 2 } end
    end
    table.sort(foes, function(a, b) return a[2] < b[2] end)
    for i = 1, min(LOOKS, #foes) do if los2(s, foes[i][1]) then return foes[i][1].id end end
    return -1
  end
end, OWNER)

local function count(list, match)
  local n = 0
  for i = 1, #list do if match(list[i]) then n = n + 1 end end
  return n
end
local function pool(e) return e.name == "blood" end
local function spot(e) return e.name:find("^blood%d*$") or e.name == "stepBlood" end
local function lies(p) return p.velocity == 0 and (p.typez:find("^gib_") or p.typez:find("^bloodPix") or p.typez:find("_debris")) end
W.every(1, function() thin(player.particles, lies, #player.particles - PIECES) end, OWNER)
W.every(7, function()
  local old = {}
  thin(player.groundType, pool, count(player.groundType, pool) - POOLS, function(e) old[e.cheeseID or 0] = true end)
  if next(old) then thin(player.deco, function(e) return e.name == "gib_spot" and old[e.cheeseID] end, #player.deco) end
  thin(player.deco, spot, count(player.deco, spot) - SPOTS)
  local burnt = {}
  for _, d in ipairs(QM.Decals.list()) do if d.name == "wh_scorch" then burnt[#burnt + 1] = d end end
  for i = 1, #burnt - BURNT do QM.Decals.remove(burnt[i]) end
end, OWNER)

-- The game goes through that list for everybody at every turn, and a long battle has two thousand in it.
local fell = setmetatable({}, { __mode = "k" })
W.every(11, function()
  local list, now, n = player.deployedTroops, W.now(), 0
  for _, s in ipairs(list) do
    if s.dead ~= 0 then n, fell[s] = n + 1, fell[s] or now end
  end
  if n <= DEAD or not W.state.battle then return end
  n = n - DEAD
  local k, places, gone, marks = 0, {}, {}, {}
  for i = 1, #list do
    local s = list[i]
    list[i] = nil
    -- Whoever rides or was flown out is kept there as dead, and is alive.
    if n > 0 and s.dead ~= 0 and now - fell[s] > LAIN and not (s.wh and (s.wh.ride or s.wh.cards)) then
      n, gone[s.id], marks[s.id] = n - 1, true, s.wh and s.wh.marks
      W.army.forget(s)
    else
      k = k + 1
      list[k], places[i] = s, k
    end
  end
  for _, p in ipairs(W.state.battle.people) do if marks[p.id] then p.marks = marks[p.id] end end
  require("includes/actorReferences").remap(player, places, gone)
end, OWNER)

return {}
