-- What only the Guard's units do: their traits and skills.
local W = MnB40k
local A = W.army

-- Krieg Guardsmen shoot better the more of their section have died. The pack has the numbers.
W.trait("grim_demeanour", {})
W.on("soldier_dead", function(dead)
  if not dead.wh.group then return end
  for _, s in ipairs(A.all(dead.faction)) do
    local grim = s.wh and s.wh.group == dead.wh.group and A.has(s, "grim_demeanour") and A.unit(s).grim
    if grim then
      s.wh.guard = s.wh.guard or { grim = 0 }
      local more = math.min(grim.step, grim.most - s.wh.guard.grim)
      if more > 0 then
        s.wh.guard.grim, s.skill = s.wh.guard.grim + more, s.skill + more
        floatyText(s, "Grim Demeanour")
      end
    end
  end
end, "guard")

local function throw(id)
  return function(s, x, y)
    for i, other in ipairs(player.deployedTroops) do
      if other == s then
        s.frags = s.frags + 1                   -- a throw takes one away, and he carries none of the game's
        QM.Ordnance.throw(i, QM.Ordnance.byId[W.id(id)], x, y)
        return true
      end
    end
    return false
  end
end

W.skill("frag_grenade", {
  use = 2, aim = "ground", range = W.weapons.frag_grenade.range, cooldown = 40, level = 1,
  run = throw("frag_grenade"),
  -- Worth it where three or more stand close together and nobody of ours is among them.
  want = function(g, view)
    local thrower = A.by_id(g.leader)
    local best, x, y = 0, nil, nil
    for _, foe in ipairs(thrower and view.seen or {}) do
      if (foe.x - thrower.x) ^ 2 + (foe.y - thrower.y) ^ 2 <= W.weapons.frag_grenade.range ^ 2 then
        local n = 0
        A.near(foe.x, foe.y, 80, function(s) n = n + (s.faction == g.side and -5 or 1) end)
        if n > best then best, x, y = n, foe.x, foe.y end
      end
    end
    if best >= 3 then return best / 6, x, y end
  end,
})

return {}
