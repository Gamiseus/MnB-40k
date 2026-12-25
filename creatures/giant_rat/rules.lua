-- It leaves people alone who have a friend near them, and runs when two or more come at it.
local TOGETHER, AFRAID = 130, 170

local function friend_near(man)
  local found = false
  Creatures.near(man.x, man.y, TOGETHER, nil, function(other)
    found = other ~= man and other.weapon ~= nil and other.faction == man.faction and other.dead == 0 and other.health > 10
      and not other.creature or found
    return found
  end)
  return found
end

return {
  brain = {
    prey = function(_, man) return friend_near(man) and 0 or 2 end,
    fears = function(rat, man) return man.faction ~= rat.faction and man.weapon and not man.creature and friend_near(man) and AFRAID or nil end,
  },
}
