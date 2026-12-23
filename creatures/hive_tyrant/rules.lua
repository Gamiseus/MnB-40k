-- What the Hive Tyrant tells its broods, and when it is worth telling them. lua/synapse.lua has the orders themselves.
return {
  moves = {
    will_of_the_hive = {
      when = function(tyrant) return MnB40k.synapse.will(tyrant, true) end,
      on_contact = function(tyrant) MnB40k.synapse.will(tyrant) end,
    },
    onslaught = {
      when = function(tyrant) return MnB40k.synapse.onslaught(tyrant, true) end,
      on_contact = function(tyrant) MnB40k.synapse.onslaught(tyrant) end,
    },
  },
}
