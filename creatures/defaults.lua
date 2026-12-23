-- What all of them have in common.
return {
  body = {
    -- Armour goes by grades from 0 to 3 against a weapon's penetration, and a blast is weighed by the same rule.
    frail = 0,
    -- Six German rifles do half of what six American ones do to a creature. With this it is as hard to keep alive on either side.
    hurt = { side = { axis = 2 } },
  },
}
