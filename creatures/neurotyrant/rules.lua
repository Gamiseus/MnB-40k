-- The Neurotyrant speaks for broods that no node reaches. lua/synapse.lua has the orders themselves.
return {
  moves = {
    relay = {
      when = function(tyrant) return MnB40k.synapse.relay(tyrant, true) end,
      on_contact = function(tyrant) MnB40k.synapse.relay(tyrant) end,
    },
  },
}
