-- What the Tyranids' characters can do. characters.lua has who they are and what happens when one goes down.
-- The Caller's skill, Copied Voice, is in campaign_battle/field.lua, where a campaign's numbers for it are.
local W = MnB40k
local A, S = W.army, W.swarm
local C = W.characters
local OWNER = W.id("characters_tyranids")
C.skill("caller", "pheromone_trail", {})
if not Creatures then return end
local K = S.kit
local own, is, apart = K.own, C.is, C.apart

-- The numbers. Distances in pixels, times in seconds. -------------------------------------------------------------------
local SHEPHERD = { more = 100, patience = 10 / 3, gathers = 800, lasts = 12, faster = 1.6, there = 120 }     -- more: beside another Warrior's reach

local reach = S.reach
function S.reach(node) return reach(node) + (is(node, "shepherd") and SHEPHERD.more * W.campaign_battle.times("synapse", node.faction) or 0) end
-- CUSTOM: synapse.lua counts the seconds without a node and knows one number for all. Some are taken back here.
-- QM checked: it isn't QuarterMaster's. A helper could be: M.patience(node) in synapse.lua.
W.every(0.5, function(dt)
  for _, side in ipairs({ "allied", "axis" }) do
    local shepherd = C.find("shepherd", side)
    for _, m in ipairs(shepherd and A.all(side) or {}) do
      local c = m.creature
      if c and not c.feral and c.node == shepherd.id and (c.deaf or 0) > 0 then c.deaf = math.max(0, c.deaf - (1 - 1 / SHEPHERD.patience) * dt) end
    end
  end
end, OWNER)

-- The broods it can call: its own, and those who hear nobody.
local function lost_ones(s)
  local out = {}
  for _, m in ipairs(A.all(s.faction)) do
    if m.creature and m.wh.army == "tyranids" and A.unit(m).follows and (m.creature.node == s.id or m.creature.node == nil) and apart(m, s) <= SHEPHERD.gathers then
      out[#out + 1] = m
    end
  end
  return out
end
S.paces[#S.paces + 1] = function(m, o)
  if not K.on(o.gathers) then return end
  local node = m.creature.node and A.by_id(m.creature.node)
  if node and apart(m, node) > SHEPHERD.there then return SHEPHERD.faster end
  o.gathers = nil
end
C.skill("shepherd", "call", {
  aim = "none", cooldown = 45, reach = function() return SHEPHERD.gathers end,
  can = function(s) return lost_ones(s)[1] ~= nil end,
  run = function(s)
    for _, m in ipairs(lost_ones(s)) do
      local c = m.creature
      if c.feral or c.relay then Creatures.post(m) end
      if Creatures.busy(m) == "feed" then Creatures.stop(m) end
      c.node, c.deaf, c.feral, c.relay, c.dazed, c.called, c.foe = s.id, 0, nil, nil, nil, true, nil
      QM.AI.clear(m)
      own(m).gathers = W.now() + SHEPHERD.lasts + W.campaign_battle.longer(s)
      K.pace(m)
    end
    Creatures.pack({ s, unpack(lost_ones(s)) }, s)
    K.gesture(s)
  end,
  want = function(g)
    local s = K.leader(g)
    if not s then return end
    local n = 0
    for _, m in ipairs(lost_ones(s)) do if m.creature.feral or apart(m, s) > S.reach(s) then n = n + 1 end end
    if n >= 4 then return math.min(0.9, 0.4 + n / 20) end
  end,
})
