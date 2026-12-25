-- Synapse: the nodes that carry the swarm's mind, and the broods that hear them.
-- Only loaded beside Modular Creatures. What it knows of a creature stands in `creature` and is saved with the battle:
--   brood      which came together       node    the id of the node it hears
--   deaf       seconds without one       feral   it hears nobody
--   called     comes from anywhere       relay   seconds it is held from afar
--   onslaught  on a node: seconds its broods run
local M = {}

local PACK, OWNER = "mud_and_blood_40000:", "mud_and_blood_40000:synapse"
local STEP = 1               -- seconds between two looks; the battle's clock knows no less
local PATIENCE = 3           -- seconds out of reach before a brood turns feral
local SHOCK = 2              -- seconds it stands dazed when its node dies

-- How far each node is heard, in pixels.
local REACH = {
  hive_tyrant = 500, neurotyrant = 600, broodlord = 400, winged_prime = 400, tyranid_prime = 350,
  warrior_ranged = 300, warrior_melee = 300, zoanthrope = 300, tervigon = 300, maleceptor = 300,
}
-- Who is lost without one. Genestealers aren't, but they follow a Broodlord, and only they do.
local BROOD = { termagant = true, hormagaunt = true, gargoyle = true, neurogaunt = true, barbgaunt = true, ripper_swarm = true, mucolid_spore = true }

--- What makes a node heard further, in pixels, for other files to put their own function here.
function M.further() return 0 end

-- A form ("hormagaunt/winged") that has no entry of its own is what its creature is.
local function name(s)
  local id = s.creature and (Creatures.of(s) or ""):match("^" .. PACK .. "(.+)$")
  return id and not (REACH[id] or BROOD[id]) and id:match("^[^/]+") or id
end
local function distance(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function hears(s, node)
  if Creatures.hostile(s, node) then return false end
  if name(s) == "genestealer" then return name(node) == "broodlord" end
  return name(node) ~= "broodlord"
end

--- How far a node is heard.
function M.reach(node) return (REACH[name(node)] or 0) + M.further(node) end

local living, nodes, broods = {}, {}, {}      -- by id; lists of soldiers. As of the last look
local function look()
  living, nodes, broods = {}, {}, {}
  for _, s in ipairs(player.deployedTroops) do
    local kind = s.dead == 0 and s.health > 0 and name(s)
    if kind then
      living[s.id] = s
      if REACH[kind] then nodes[#nodes + 1] = s end
      if BROOD[kind] or kind == "genestealer" then
        broods[#broods + 1] = s
        s.creature.brood = s.creature.brood or s.creature.pack or s.id
      end
    end
  end
end

-- The nearest node whose reach it is in.
local function nearest(s)
  local best, least
  for _, node in ipairs(nodes) do
    local d = distance(s, node)
    if d <= M.reach(node) and (not best or d < least) and hears(s, node) then best, least = node, d end
  end
  return best
end
local function in_reach(s, node) return distance(s, node) <= M.reach(node) end

local function join(s, node)
  local c = s.creature
  if c.feral or c.relay then Creatures.post(s) end
  c.node, c.deaf, c.feral, c.relay = node.id, 0, nil, nil
end

-- What becomes of one of a brood in this second. Gives true when it has just turned feral.
local function listen(s)
  local c = s.creature
  local lost_without = BROOD[name(s)]
  local node = living[c.node]
  if c.node and not (node and hears(s, node)) then
    c.node, c.called = nil, nil
    if c.relay then Creatures.post(s) c.relay = nil end
    -- Its node is dead: a moment without a will of its own, then feral, unless another is near enough.
    if lost_without then
      c.deaf = PATIENCE
      Creatures.stop(s)
      Creatures.freeze(s, SHOCK)
      c.dazed = SHOCK
    end
    return false
  end
  if c.dazed then
    c.dazed = c.dazed > STEP and c.dazed - STEP or nil
    if c.dazed then return false end
  end
  if c.relay then
    c.relay = c.relay - STEP
    if c.relay > 0 then return false end
    c.relay, c.node = nil, nil
    Creatures.post(s)
  elseif node and in_reach(s, node) then
    c.deaf, c.called = 0, nil
    return false
  elseif node and c.called then return false end
  local other = nearest(s)
  if other then join(s, other) return false end
  c.deaf = (c.deaf or 0) + STEP
  if c.deaf < PATIENCE or c.feral then return false end
  c.node = nil
  c.feral = lost_without
  return true
end

-- Each node leads those who hear it, and the lost go on as the broods they came in.
local function regroup(astray)
  local by_node, by_brood = {}, {}
  for _, s in ipairs(broods) do
    local c = s.creature
    if c.node and not c.relay then
      local list = by_node[c.node] or { living[c.node] }
      by_node[c.node] = list
      list[#list + 1] = s
      list.new = list.new or Creatures.leader(s) ~= list[1]
    end
  end
  for _, list in pairs(by_node) do if list.new then Creatures.pack(list, list[1]) end end
  for _, s in ipairs(astray) do
    local brood = s.creature.brood
    by_brood[brood] = by_brood[brood] or {}
    table.insert(by_brood[brood], s)
  end
  for _, list in pairs(by_brood) do Creatures.pack(list) end
end

-- Feral Rippers go to the nearest body and eat.
local function graze(s)
  local best, least
  for _, body in ipairs(Creatures.corpses(s.x, s.y, 600)) do
    local d = distance(s, body)
    if not best or d < least then best, least = body, d end
  end
  if best then Creatures.post(s, best.x, best.y, 40) else Creatures.post(s) end
end

local function step()
  QM.Events.after(STEP, step, OWNER)
  look()
  local astray = {}
  for _, s in ipairs(broods) do
    if listen(s) then astray[#astray + 1] = s end
    if s.creature.feral and name(s) == "ripper_swarm" then graze(s) end
  end
  regroup(astray)
  for _, node in ipairs(nodes) do
    local c = node.creature
    if c.onslaught then
      for _, s in ipairs(broods) do
        local foe = s.creature.node == node.id and s.creature.foe
        for _, v in ipairs(foe and player.deployedTroops or {}) do
          if v.id == foe and v.dead == 0 and distance(s, v) > 60 and not Creatures.busy(s) then Creatures.act(s, "rush", v.x, v.y, v) end
        end
      end
      c.onslaught = c.onslaught > STEP and c.onslaught - STEP or nil
    end
  end
end

-- Skills. ---------------------------------------------------------------------------------------------------------
-- Each does what it says for `node`. With `ask` it only answers whether there is anything to do.

-- Brings some of the broods back under control, wherever they are. They come to it.
local function summon(node, ask, which)
  look()
  local any = false
  for _, s in ipairs(broods) do
    if hears(s, node) and which(s) then
      any = true
      if ask then break end
      join(s, node)
      s.creature.called = true
    end
  end
  if any and not ask then regroup({}) end
  return any
end

--- Will of the Hive: every feral brood on the map comes back under control.
function M.will(node, ask) return summon(node, ask, function(s) return s.creature.feral end) end
--- Call: every Genestealer on the map comes to it.
function M.call(node, ask) return summon(node, ask, function(s) return s.creature.node ~= node.id or not in_reach(s, node) end) end

--- Relay: the two largest broods that hear nobody stay under control for 30 seconds, where they are.
function M.relay(node, ask)
  look()
  local lists, by = {}, {}
  for _, s in ipairs(broods) do
    local c = s.creature
    if hears(s, node) and not c.relay and not nearest(s) then
      if not by[c.brood] then by[c.brood] = {} lists[#lists + 1] = by[c.brood] end
      table.insert(by[c.brood], s)
    end
  end
  if ask then return #lists > 0 end
  table.sort(lists, function(a, b) if #a ~= #b then return #a > #b end return a[1].id < b[1].id end)
  for i = 1, math.min(2, #lists) do
    for _, s in ipairs(lists[i]) do
      join(s, node)
      s.creature.relay = 30
      Creatures.post(s, s.x, s.y, 400)
    end
  end
  return #lists > 0
end

--- Onslaught: for 10 seconds its broods run at whoever they are after, and shoot as they run.
function M.onslaught(node, ask)
  if not ask then node.creature.onslaught = 10 return true end
  look()
  local n = 0
  for _, s in ipairs(broods) do if s.creature.node == node.id then n = n + 1 end end
  return n >= 3
end

-- What its broods want. ----------------------------------------------------------------------------------------------
local ids = {}
for kind in pairs(BROOD) do ids[#ids + 1] = PACK .. kind ids[#ids + 1] = PACK .. kind .. "/*" end
ids[#ids + 1] = PACK .. "genestealer"
Creatures.rule(ids, {
  target = function(s, foe, score)
    local c = s.creature
    if c.feral and name(s) == "ripper_swarm" then return 0 end
    local node = living[c.node]
    if node and node.creature and node.creature.foe == foe.id then return score * 3 end
  end,
}, OWNER)

-- A selected node shows how far it reaches and who hears it. --------------------------------------------------------
QM.Camera.on_map(function()
  for _, node in ipairs(nodes) do
    if node.selected and node.dead == 0 and name(node) then
      love.graphics.setColor(0.8, 0.6, 1, 0.22 + 0.08 * math.sin(player.missionTime * 3))
      love.graphics.circle("line", node.x, node.y, M.reach(node))
      for _, s in ipairs(broods) do
        if s.dead == 0 and s.creature.node == node.id then love.graphics.line(node.x, node.y, s.x, s.y) end
      end
    end
  end
end, OWNER)

QM.Events.on("battle_start", function() QM.Events.after(0, step, OWNER) end, OWNER)

return M
