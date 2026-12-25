-- What a swarm has learned that isn't a number: eating, digging, flying, and what it knows of the enemy. sides[side].adaptations has it.
local W = MnB40k
local A, G = W.army, W.groups
local M = W.campaign_battle
local kit, C = M.kit, W.conditions.kit
local OWNER = W.id("campaign_swarm")
local floor, max, sin = math.floor, math.max, math.sin
local adapted = kit.adapted

local EFFICIENT = 1.5
local BELOW = { reach = 700, wait = 45, most = 3 }           -- Claws: how far a brood digs, how often, and how many ways stay open
local LIE = { weight = 2.5, r = 130, lasts = 150, stands = 12 }                       -- a false objective, and how long they stand there before they see it
local WINGS = 10                                            -- how many of a brood fly, as the form of creatures/hormagaunt/creature.lua

--- One more thing to see to, for the enemy: a place that somebody has put on his map.
local goals = W.goals
function W.goals(side)
  local out = goals(side)
  local lie = W.state.campaign and W.state.campaign.lie
  if lie and not lie.over and side == W.other(lie.side) then
    out[#out + 1] = { id = "false_objective", x = lie.x, y = lie.y, r = LIE.r, act = "take", weight = LIE.weight }
  end
  return out
end
--- Puts it there. Once in a battle.
function M.false_objective(side, x, y)
  local st = kit.state()
  if st.lie or not adapted(side, "borrowed_voice") then return false end
  st.lie = { side = side, x = x, y = y, till = W.now() + LIE.lasts, held = 0 }
  return true
end
W.every(1, function(dt)
  local lie = W.state.campaign and W.state.campaign.lie
  if not lie or lie.over then return end
  A.near(lie.x, lie.y, LIE.r, function() lie.held = lie.held + dt return true end, W.other(lie.side))
  if lie.held >= LIE.stands or W.now() > lie.till then lie.over = true end
end, OWNER)

if Creatures then
  -- What is eaten pays more or less than it is worth.
  W.on("eaten", function(s, body)
    if not kit.data() then return end
    local times = M.times("food", s.faction) * (adapted(s.faction, "efficient") and EFFICIENT or 1)
    if times ~= 1 then W.cards.gain(s.faction, body.worth * (times - 1), body.x, body.y) end
  end, OWNER)
  W.every(0, function(dt)
    if not kit.data() then return end
    for _, side in ipairs({ "allied", "axis" }) do
      if adapted(side, "greedy") then
        for _, s in ipairs(A.all(side)) do
          local move = s.creature and s.creature.move
          if move and move.id == "feed" and move.phase == "act" then move.t = move.t - dt end
        end
      end
    end
  end, OWNER)
  local unseen = W.swarm.walks_unseen
  function W.swarm.walks_unseen(s) return adapted(s.faction, "mirror_skin") or unseen(s) end

  W.on("soldier_in", function(s)
    if not kit.data() or not s.creature then return end
    if adapted(s.faction, "deep_lungs") then s.wh.clear_eyes = true end
    if A.unit(s).node and adapted(s.faction, "claws") then kit.can_use(s, "dig_a_way") end
    if s.wh.unit == "hormagaunt" and adapted(s.faction, "wings") then
      -- One brood of them: whoever has the same number as the first, or the first ten.
      local st = kit.state()
      st.wings = st.wings or { roster = s.wh.roster, n = 0 }
      if st.wings.roster == s.wh.roster and st.wings.n < WINGS and Creatures.change(s, "winged", { at_once = true }) then
        st.wings.n, s.wh.winged = st.wings.n + 1, true
      end
    end
  end, OWNER)

  W.skill("dig_a_way", {
    name = "Dig", text = "Digs a way to a spot, and the whole brood goes through under the ground. The way stays open for your creatures.",
    use = 1, aim = "ground", range = BELOW.reach, cooldown = BELOW.wait, level = 1,
    can = function(s, x, y)
      local g, spec = G.of(s), W.state.battle and W.state.battle.spec
      return g ~= nil and not W.swarm.solid(spec and spec.map) and (not x or not QM.Obstacles.at(x, y)[1])
    end,
    run = function(s, x, y)
      local st = W.swarm.kit.state()
      st.tunnels, st.dug = st.tunnels or {}, (st.dug or 0) + 1
      local mine = {}
      for i, t in ipairs(st.tunnels) do if t.side == s.faction then mine[#mine + 1] = i end end
      if #mine >= BELOW.most then table.remove(st.tunnels, mine[1]) end
      table.insert(st.tunnels, { id = st.dug, side = s.faction, by = s.id, x1 = s.x, y1 = s.y, x2 = x, y2 = y })
      for i = 1, 5 do QM.Particles.spawn("wh_dust", s.x + i * 6 - 18, s.y) end
      G.order(G.of(s), { x = x, y = y, run = true })
    end,
  })
end

-- What the player sees and presses. ---------------------------------------------------------------------------------------
W.on("ready", function()
  if not QM.Hud then return end
  QM.Hud.row(OWNER, { x = 14, y = 230, align = "left", width = 420, size = { 230, 34 } })
  QM.Hud.button(OWNER .. "_objective", {
    row = OWNER, label = "FALSE OBJECTIVE", name = "A false objective", target = { kind = "spot", radius = LIE.r },
    text = "Once in this battle: the enemy believes that it has to take the spot you click, until it has stood there for a while.",
    shown_if = function() return kit.data() ~= nil and adapted("allied", "borrowed_voice") and not kit.state().lie end,
    on_click = function(at) return M.false_objective("allied", at.x, at.y) end,
  })
  local g = love.graphics
  QM.Camera.on_map(function()
    local lie = W.state.battle and W.state.campaign and W.state.campaign.lie
    if not lie or lie.over then return end
    g.setColor(0.72, 0.5, 1, 0.55 + 0.25 * sin(W.now() * 3))
    g.setLineWidth(3)
    g.circle("line", lie.x, lie.y, LIE.r)
    g.setFont(QM.UI.font(16))
    g.printf("They think they need this", lie.x - 120, lie.y - LIE.r - 24, 240, "center")
    g.setColor(1, 1, 1)
  end, OWNER)
  -- Borrowed Eyes: their cards, and how long each still takes.
  QM.Camera.on_screen(function(w)
    if not kit.data() or not adapted("allied", "borrowed_eyes") or not W.side("axis") then return end
    local hand = W.cards.hand("axis")
    if not hand[1] then return end
    local x, y, wide = w - 236, 120, 222
    g.setColor(0, 0, 0, 0.6)
    g.rectangle("fill", x, y, wide, 26 + #hand * 20)
    g.setFont(QM.UI.font(15))
    g.setColor(0.8, 0.65, 1)
    g.printf("What they can call in", x + 8, y + 5, wide - 16, "left")
    for i, id in ipairs(hand) do
      local ok, _, wait = W.cards.ready("axis", id)
      g.setColor(ok and 1 or 0.62, ok and 0.85 or 0.62, ok and 0.35 or 0.62)
      g.printf(W.cards.card(id).name, x + 8, y + 5 + i * 20, wide - 60, "left")
      g.printf(ok and "ready" or (wait or 0) > 0 and ("%d s"):format(max(1, floor(wait))) or "", x + 8, y + 5 + i * 20, wide - 16, "right")
    end
    g.setColor(1, 1, 1)
  end, OWNER)
end, OWNER)
