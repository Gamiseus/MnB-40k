-- The support cards for the battles without a page to choose a force on: W.records.hand has them.
--   y = W.ui.hand(army, x, y, w)      the cards that come along, and a button to change them. Gives where it ends, 84 further down
local W = _G.MnB40k
local UI = W.ui
local MOST = 6

function UI.hand(army, x, y, w)
  for i, id in ipairs(W.records.hand(army)) do
    local card, cx = W.data("cards")[id], x + (i - 1) * 46
    UI.icon(rawget(_G, "wh_cards_" .. card.army .. "_" .. id), cx, y, 40, 40)
    if UI.hit(cx, y, 40, 40, { name = "card " .. id }) then UI.tip(card.name, card.text) end
  end
  UI.button("CHOOSE SUPPORT CARDS", x, y + 46, w, 34, { run = function() UI.open("support", { army = army }) end })
  return y + 84
end

UI.page("support", {
  draw = function(data)
    local R, army = W.records, data.army
    UI.theme(army)
    local c, deck, hand, on = UI.colors, W.modes.skirmish.limits(army).cards, R.hand(army), {}
    for i, id in ipairs(hand) do on[id] = i end
    UI.frame("SUPPORT CARDS", #hand .. " of " .. math.min(MOST, #deck) .. " picked")
    UI.paragraph(("These cards come along whenever you play the %s in Last Redoubt, a scenario, a Standing Order, The Long Vigil, a live event or Free Play. Each new grade in your service record brings another card to choose from."):format(W.armies[army].name), UI.L, 80, UI.R - UI.L, 16, c.label)
    UI.grid(#deck, UI.L, 136, UI.R - UI.L, UI.BOTTOM - 136, 392, 58, function(i, x, y, w, h, hot)
      UI.support_card(W.data("cards")[deck[i]], x, y, w, h, hot, { state = on[deck[i]] and "on" or #hand >= MOST and "off" or nil })
    end, { name = "cards", gap = 10, run = function(i)
      local at = on[deck[i]]
      if at then table.remove(hand, at) elseif #hand < MOST then hand[#hand + 1] = deck[i] else return end
      R.hand(army, hand)
    end })
    if #hand >= MOST and #deck > MOST then UI.text("To take another card, take one of these out first.", 400, 680, 560, 16, c.label, "center") end
    UI.button("DONE", UI.R - 240, 666, 240, 46, { state = "main", run = UI.back })
  end,
})
