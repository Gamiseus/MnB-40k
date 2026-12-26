-- What a side has seen of the enemy: who is in sight now, and where the others were when somebody last saw them.
-- The commander plans by this and by nothing else. It is W.state.director[side].known, by the id of a soldier or a vehicle:
--   { x, y, at = when he was last seen, since = from when on he has stood there, worth = in points, car, reach, leads }
local W = MnB40k
local A = W.army
local E = {}
local max, min, sqrt = math.max, math.min, math.sqrt

local SIGHT, AT_NIGHT = 1000, 500     -- how far a soldier looks
local NOW = 3                         -- seconds after which somebody counts as out of sight
local KEPT = 90                       -- and after which he is forgotten
local THERE = 170                     -- whoever is this near to a spot would see that nobody is there any more
local MOVED = 90                      -- somebody within this distance of where he was still stands there
local CROWD = 75                      -- who sees one of a crowd sees those this near to him
local LOOKS = 5                       -- how many enemies are gone through in a frame, with one line of sight at most: that costs 0.2 ms

local chance = W.rng("director")
local sweeps = {}                     -- by side: where its look round stands

local function apart(a, x, y)
  if W.decks.on() and W.decks.of(a.y) ~= W.decks.of(y) then return W.decks.far(a.x, a.y, x, y) end        -- up the stairs
  return sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2)
end
E.apart = apart

--- A soldier or a vehicle by its id.
function E.thing(id) return A.by_id(id) or W.cards.vehicle_by_id(id) end
--- What somebody is worth in points.
function E.worth(s)
  local row = s.wh and W.muster.item(s.wh.unit)
  return row and row.cost or 10
end
--- How far a weapon of the design reaches, 0 for one to strike with, and whether it shoots over everything.
function E.reach_of(id)
  local range = W.weapons[id] and W.weapons[id].range
  if type(range) == "table" then return range.max or 1e5, true end
  return type(range) == "number" and range or 0, false
end
--- The guns of a vehicle: those of its row, or of the choice it was given.
function E.guns(v)
  local def = W.vehicles.unit(v)
  return def and (def.choices and def.choices[v.wh.gun] or def.guns) or {}
end
--- Whether a vehicle can still do something.
function E.runs(v) return v.dead ~= 1 and v.health > 0 and v.y < 9999 and W.vehicles.unit(v) ~= nil and not v.wh.disabled end

local function hidden(foe)
  return (foe.stealth or 0) >= 100 or foe.creature and foe.creature.hidden
    or foe.buff and (hasBuffByTag("camo", foe) or hasBuffByTag(W.id("ork_hidden"), foe)) or false
end

local function note(known, foe)
  local k, now = known[foe.id], W.now()
  if not k then
    local reach = 0
    if foe.weapon then reach = E.reach_of(foe.wh.unit and W.units[foe.wh.unit] and W.units[foe.wh.unit].weapon)
    else for _, gun in ipairs(E.guns(foe)) do reach = max(reach, min(900, (E.reach_of(gun.weapon)))) end end
    local unit = W.muster.item(foe.wh.unit) or {}
    k = { x = foe.x, y = foe.y, since = now, worth = E.worth(foe), car = not foe.weapon or nil, reach = reach }
    k.leads = (unit.commands or unit.node or unit.leads or foe.wh.unit == W.armies[foe.wh.army].roles.leader) and true or nil
    known[foe.id] = k
  end
  if (k.x - foe.x) ^ 2 + (k.y - foe.y) ^ 2 > MOVED ^ 2 then k.x, k.y, k.since = foe.x, foe.y, now end
  k.at = now
end

-- Everybody whom one of its people aims at has been seen by him.
local function aimed_at(side)
  local set = {}
  for _, s in ipairs(A.all(side)) do
    if s.targetPointer and s.targetPointer ~= 0 and s.vehicleTarget ~= 1 then set[s.targetPointer] = s end
  end
  return set
end

-- One of ours who may see him from where he is: by chance, and rather one who stands near.
local function watcher(side, foe, far)
  local best, least
  local function ask(s, d)
    d = d * (0.5 + chance())
    if not least or d < least then best, least = s, d end
  end
  A.near(foe.x, foe.y, far, ask, side)
  for _, v in ipairs(player.deployedVehicles) do
    if v.faction == side and E.runs(v) then
      local d = apart(v, foe.x, foe.y)
      if d < far then ask(v, d) end
    end
  end
  return best
end

local function forget(side, known)
  local now = W.now()
  for id, k in pairs(known) do
    local gone = now - k.at > KEPT
    if not gone then
      local s = k.car and W.cards.vehicle_by_id(id) or not k.car and A.by_id(id)
      -- Whoever falls in plain sight is known to be down.
      if not s or not (k.car and E.runs(s) or not k.car and A.fit(s)) then gone = now - k.at < NOW + 2 end
      if not gone and now - k.at > NOW + 2 then A.near(k.x, k.y, THERE, function() gone = true return true end, side) end
    end
    if gone then known[id] = nil end
  end
end

--- A few of the enemies for a side, every other frame. It takes a second or two to get through a hundred of them.
function E.look(side, st)
  local sw = sweeps[side]
  if not sw or sw.i > #sw.list then
    if sw then forget(side, st.known) end
    sw = { i = 1, list = {}, done = {}, aimed = aimed_at(side) }
    for _, s in ipairs(A.all(W.other(side))) do sw.list[#sw.list + 1] = s end
    for _, v in ipairs(player.deployedVehicles) do if v.faction ~= side and E.runs(v) then sw.list[#sw.list + 1] = v end end
    sweeps[side] = sw
  end
  local far = player.bcModNight == 1 and AT_NIGHT or SIGHT
  for _ = 1, LOOKS do
    local foe = sw.list[sw.i]
    if not foe then return end
    sw.i = sw.i + 1
    if sw.done[foe.id] then      -- seen already
    elseif foe.weapon and A.fit(foe) and foe.wh and not foe.wh.ride or not foe.weapon and E.runs(foe) then
      local aims = foe.weapon and sw.aimed[foe.id]
      if (foe.wh.shown or 0) > W.now() then note(st.known, foe)          -- somebody or something has given him away
      elseif aims and apart(aims, foe.x, foe.y) <= far then note(st.known, foe)
      elseif not (foe.weapon and hidden(foe)) then
        local s = watcher(side, foe, foe.weapon and far or far * W.campaign_battle.shows(foe))
        if s then
          if (foe.weapon and QM.AI.sees or los3)(s, foe) then
            note(st.known, foe)
            A.near(foe.x, foe.y, CROWD, function(o)
              if not sw.done[o.id] and o.wh and not o.wh.ride and not hidden(o) then
                sw.done[o.id] = true
                note(st.known, o)
              end
            end, W.other(side))
          end
          return
        end
      end
    end
  end
end

local views = {}
--- What a side knows: seen (the enemy soldiers in sight, which skills and cards ask for), vehicles (those in sight), known.
--- view.near(x, y, r): what the enemies known of round a spot are worth, how many, and the nearest of them.
--- view.still(x, y, r): what share of them has stood there for a while.
function E.view(side, st)
  local v, now = views[side], W.now()
  if v and v.known == st.known and now >= v.at and now - v.at < 0.5 then return v end
  v = { side = side, at = now, seen = {}, vehicles = {}, known = st.known }
  for id, k in pairs(st.known) do
    if now - k.at <= NOW then
      local s = k.car and W.cards.vehicle_by_id(id) or not k.car and A.by_id(id)
      if s and not k.car and A.fit(s) then v.seen[#v.seen + 1] = s elseif s and k.car and E.runs(s) then v.vehicles[#v.vehicles + 1] = s end
    end
  end
  table.sort(v.seen, function(a, b) return a.id < b.id end)
  function v.near(x, y, r)
    local worth, n, best, least = 0, 0, nil, r
    for _, k in pairs(v.known) do
      local d = apart(k, x, y)
      if d <= r then
        worth, n = worth + k.worth, n + 1
        if d <= least then best, least = k, d end
      end
    end
    return worth, n, best, least
  end
  function v.still(x, y, r)
    local n, still = 0, 0
    for _, k in pairs(v.known) do if apart(k, x, y) <= r then n, still = n + 1, still + (k.at - k.since > 6 and 1 or 0) end end
    return n > 0 and still / n or 0
  end
  views[side] = v
  return v
end

--- What a side's own people round a spot are worth.
function E.ours(side, x, y, r)
  local worth = 0
  A.near(x, y, r, function(s) worth = worth + E.worth(s) end, side)
  for _, v in ipairs(player.deployedVehicles) do if v.faction == side and E.runs(v) and apart(v, x, y) <= r then worth = worth + E.worth(v) end end
  return worth
end

function E.reset() sweeps, views = {}, {} end

return E
