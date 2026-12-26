-- The pages only a written story has: an act that begins, and something to decide before or after one of its battles.
local W = _G.MnB40k
local UI = W.ui

local ACTS = { "ACT ONE", "ACT TWO", "ACT THREE", "ACT FOUR" }

--- What the story tells of a battle, "brief", "win" or "loss": the text, and who says it. The design's own words when nobody does.
function UI.story_told(army, op, what)
  local told = W.story_battles.told(army, op, what)
  if type(told) == "table" then
    local hero = W.data("characters")[told[1]]
    return told[2], hero and hero.name or told[1]
  end
  local text = W.data("stories").operations[op]
  return told or what ~= "brief" and text and text[what] or nil
end

UI.page("story_act", {
  back = function()
    W.modes.campaign.act_read()
    return true
  end,
  draw = function()
    local c, col = W.modes.campaign.current(), UI.colors
    UI.frame(UI.story_name(c.army):upper(), UI.turn_text(c))
    local act = W.campaign.act_text(c)
    if not act then return UI.back() end
    local x, w = 240, 800
    local tall = UI.height(act.text, w - 120, math.floor(20 * (W.option("text_size") or 100) / 100))
    UI.panel(x, 130, w, math.min(430, tall + 210))
    UI.title(ACTS[c.act], x + 40, 164, w - 80, 24, col.on, "center")
    UI.title(act.name, x + 40, 200, w - 80, 46, nil, "center")
    UI.paragraph(act.text, x + 60, 290, w - 120, 20, nil, "left", 240)
    UI.button("CONTINUE", UI.R - 240, 666, 240, 46, { state = "main", run = UI.back })
  end,
})

-- One of two or three ways: a panel each, side by side, that is a button as a whole.
UI.page("story_choice", {
  -- After a battle there is no way round it. Before one the briefing is still there.
  back = function()
    if W.modes.campaign.undecided() then
      UI.out()
      return true
    end
  end,
  draw = function(data)
    local K, C, col = W.modes.campaign, W.campaign, UI.colors
    local c = K.current()
    local result, o = K.undecided()
    if not result then o = C.offer(c, data.offer) end
    if not o then return UI.back() end
    local list = C.choices(c, o, result and result.outcome == "win" or nil)
    UI.frame(o.name:upper(), C.site(o.site).text.name .. ", " .. C.place_name(o.place))
    UI.sheet(UI.L, 84, UI.R - UI.L, 122)
    local text, who = o.why .. " " .. o.text, nil
    if result then text, who = UI.story_told(c.army, o.op, result.outcome == "win" and "win" or "loss") end
    local y = UI.paragraph(text or "", UI.L + 28, 94, UI.R - UI.L - 56, 18, col.ink, "left", who and 80 or 104)
    if who then UI.text(who, UI.L + 28, y + 2, 600, 16, col.ink) end
    UI.title("WHAT WILL YOU DO?", UI.L, 212, 600, 22)
    local w = math.floor((UI.R - UI.L - 20 * (#list - 1)) / #list)
    -- As high as the longest of them needs, at the player's size of text.
    local top, h, more = 246, 0, (W.option("text_size") or 100) / 100
    for _, choice in ipairs(list) do
      local branch = C.branch_text(choice.id)
      h = math.max(h, 90 + UI.height(choice.text, w - 52, math.floor(18 * more)) + (branch and UI.height(branch, w - 52, math.floor(16 * more)) + 10 or 0))
    end
    h = math.min(h, UI.BOTTOM - top)
    for i, choice in ipairs(list) do
      local x = UI.L + (i - 1) * (w + 20)
      local branch = C.branch_text(choice.id)
      local function pick() K.decide(choice.id) end
      local hot = UI.hit(x, top, w, h, { name = "choice " .. i, run = branch and function()
        UI.ask(choice.name:upper() .. "?", "There's no way back from this until the war is over.", { "NO" }, { "YES", pick, "main" })
      end or pick })
      UI.panel(x, top, w, h, hot and "hot" or nil)
      UI.title(choice.name, x + 26, top + 14, w - 52, 24, hot and col.on or col.text)
      local ty = UI.paragraph(choice.text, x + 26, top + 54, w - 52, 18, nil, "left", branch and math.min(90, h - 76 - UI.height(branch, w - 52, 15)) or 90) + 10
      if branch then UI.paragraph(branch, x + 26, ty, w - 52, 16, col.label, "left", top + h - ty - 12) end
    end
  end,
})

--- The name of an army's written story.
function UI.story_name(army) return W.campaign.rules(army).story_name end
