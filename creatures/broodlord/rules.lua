-- The Broodlord calls when there is a Genestealer too far away to hear it. lua/synapse.lua has the orders themselves.
return {
  moves = {
    call = {
      when = function(lord) return MnB40k.synapse.call(lord, true) end,
      on_contact = function(lord) MnB40k.synapse.call(lord) end,
    },
  },
}
