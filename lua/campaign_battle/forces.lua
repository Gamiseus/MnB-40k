-- What a campaign changes in both forces before anybody is on the field: who else comes, who doesn't, when, and where from.
-- battle.lua calls M.plan last of all, so types, conditions and an army's own rules have had their say.
local W = MnB40k
local M = W.campaign_battle
local kit = M.kit
local floor, max, min = math.floor, math.max, math.min

local LIGHT = 300                      -- the health of the heaviest light walker
local WAVE = { share = 0.3, first = 240, every = 90 }        -- one more wave: of the battle's points, and when it comes
local HALF = 150                       -- seconds until the other half is there
local INSIDE = 0.25                    -- the share of a force that is inside already
local HURRY = 0.5                      -- of the time, when twice as many come
-- What stops what beat them: the part of an army that two fifths of their force turn into.
local STOPS = { line = "heavy", vehicles = "at", specialists = "elite" }

local function halves(...) return W.conditions.kit.halves(...) end
local function from(entries, area) for _, e in ipairs(entries) do if not e.call then e.from, e.at, e.reserve = area, nil, nil end end end
-- A strip above or below the middle, as a side counts it: 0 is its own edge.
local function flank(side, which, a, b)
  if side == "allied" then return { "flank_" .. which, a, b } end
  return { "flank_" .. which, 1 - b, 1 - a }
end
local OWN = { allied = "attacker_start", axis = "defender_start" }
-- What `start` can say, for either side.
local WAYS = {
  -- The enemy looks the other way.
  behind = function(force, side)
    if side == "axis" then force = halves(force, 0.5) end
    from(force, flank(side, "north", 0.85, 1))
  end,
  inside = function(force, side) from(halves(force, INSIDE), flank(side, "south", 0.7, 0.85)) end,
  trap = function(_, side, forces) from(halves(forces[W.other(side)], 0.5), flank(side, "south", 0, 0.15)) end,
  split = function(force, side) from(halves(force, 0.5), flank(side, "south", 0.3, 0.45)) end,
  half = function(force)
    local _, rest = halves(force, 0.5)
    for _, e in ipairs(rest) do e.at, e.reserve = max(HALF, e.at or 0), nil end
  end,
  wrong_end = function(_, side, forces)
    from(forces[side], OWN[W.other(side)])
    from(forces[W.other(side)], OWN[side])
  end,
  choose = function() end,             -- field.lua has the button
}
--- Whether a battle does what this mod says, and the player may know of it.
function M.reads(m) return M.READS[m.id] == true and not m.secret and (m.id ~= "start" or WAYS[m.n] ~= nil) end

-- Whether an entry comes on in the back of the side it fights. The strips and the starts run from the player's edge to the other.
local function in_the_back(e, side)
  local area = type(e.from) == "table" and e.from or { e.from }
  if type(area[1]) == "number" then
    local x = (area[1] + area[3]) / 2 / player.endLine
    return side == "allied" and x > 0.6 or side == "axis" and x < 0.4
  end
  if area[1] == OWN[W.other(side)] then return true end
  return tostring(area[1]):find("^flank_") ~= nil and area[2] ~= nil and (side == "allied" and area[2] >= 0.6 or side == "axis" and area[3] <= 0.4)
end

local function add(force, unit, n, more)
  local most = W.vehicles.is(unit) and 1 or select(2, W.muster.size(unit)) or 10
  while n > 0 do
    local e = { unit = unit, n = min(n, most) }
    for k, v in pairs(more or {}) do e[k] = v end
    force[#force + 1], n = e, n - most
  end
end
-- Takes out what a test says yes to, and puts infantry worth as much in its place.
local function without(force, side, test)
  local worth = 0
  for i = #force, 1, -1 do
    if test(force[i]) then worth = worth + W.muster.points({ table.remove(force, i) }) end
  end
  if worth <= 0 then return end
  local line = W.armies[W.side(side).army].roles.line
  add(force, line, max(W.muster.size(line) or 1, floor(worth / W.units[line].cost)))
end

--- Changes both forces by what the campaign says of this battle.
function M.plan(spec, forces)
  if not kit.data() then return end
  for _, side in ipairs({ "allied", "axis" }) do
    local force, own = forces[side], spec.sides[side]
    local function points() return own.points or spec.size end
    if side == "axis" and M.has("no_vehicles", side) then without(force, side, function(e) return W.vehicles.is(e.unit) end)
    elseif side == "axis" and M.has("no_tanks", side) then
      without(force, side, function(e) return W.vehicles.is(e.unit) and W.data("vehicles")[e.unit].hp > LIGHT end)
    end
    -- The player's muster has left his own out already.
    if side == "axis" and M.has("no_artillery", side) then without(force, side, function(e) return W.campaign.ARTILLERY[e.unit] end) end
    for _, m in ipairs(M.all("prepared", side)) do if STOPS[m.n] then W.conditions.kit.counter(force, own, STOPS[m.n], "prepared") end end
    if M.has("hurry", side) then
      for i = 1, #force do
        local e, twin = force[i], {}
        for k, v in pairs(e) do twin[k] = v end
        twin.roster, twin.names, twin.levels = nil, nil, nil
        if e.tag ~= "commander" then force[#force + 1] = twin end
      end
    end
    for _, m in ipairs(M.all("bring", side)) do
      local wild = false
      for _, w in ipairs(M.all("wild", side)) do wild = wild or w.unit == m.unit end
      add(force, m.unit, max(1, floor((m.n or 1) + 0.5)), wild and { tag = "wild" } or nil)
    end
    if side == "axis" and M.has("vehicle", side) then add(force, W.campaign.rules(own.army).units.tank, M.sum("vehicle", side)) end
    -- What was taken from somebody else and works for one battle.
    for _, m in ipairs(M.all("yours", side)) do if m.n == "experimental_weapon" then add(force, "mek_gun", 1, { weapon = "zzap_gun" }) end end
    for _, m in ipairs(M.all("guest", side)) do force[#force + 1] = { unit = m.unit, n = 1, names = { m.name }, tag = "guest" } end
    if M.has("no_reserves", side) then for _, e in ipairs(force) do e.reserve, e.at = nil, nil end end
    if kit.adapted(side, "brood_sacs") then
      for _, e in ipairs(force) do if e.reserve and W.units[e.unit] and W.units[e.unit].follows then e.n = e.n * 2 end end
    end
    for i = 1, M.sum("waves", side) do
      for _, e in ipairs(W.conditions.kit.force(side, points() * WAVE.share, "wave" .. i, { vehicles = 0 })) do
        e.at, e.reserve = WAVE.first + (i - 1) * WAVE.every, nil
        force[#force + 1] = e
      end
    end
  end
  for _, side in ipairs({ "allied", "axis" }) do
    for _, m in ipairs(M.all("start", side)) do if WAYS[m.n] then WAYS[m.n](forces[side], side, forces) end end
  end
  for _, side in ipairs({ "allied", "axis" }) do
    if M.has("no_surprise", side) then
      for _, e in ipairs(forces[W.other(side)]) do if e.from and in_the_back(e, W.other(side)) then e.from = nil end end
    end
  end
end

-- Twice as many of them, for half the time.
W.on("ready", function()
  local minutes = W.missions.minutes
  function W.missions.minutes(n) return floor(minutes(n) * ((M.has("hurry", "allied") or M.has("hurry", "axis")) and HURRY or 1)) end
end, W.id("campaign_forces"))
