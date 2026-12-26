-- After a battle: how it ended, what it cost, who was lost and what is worth remembering. And the page of a battle that was left.
--
--   W.ui.open("debrief", { result = result, army = "guard" })     on = true: in place of the same battle again, one page back,
--                                                                 where a campaign tells what else has happened. A text: that button's label
local W = _G.MnB40k
local UI = W.ui

local TITLE = { win = "VICTORY", loss = "DEFEAT", withdraw = "WITHDRAWN" }
local NOTES = {
  leader_axis = "%s killed the enemy leader %s.",
  leader_allied = "%s killed your leader %s.",
  longest_shot = "%s made the longest shot of the battle: %d metres.",
  last_standing = "%s was the last of your people still standing.",
  last_fallen = "%s was the last of your people to fall.",
}
local ROWS = { { "Brought", "brought" }, { "Still fit", "alive" }, { "Down", "down" }, { "Dead", "dead" }, { "Kills", "kills" }, { "Points lost", "points_lost" } }

local function person(name, unit)
  unit = W.muster.item(unit).name
  return name == unit and name or name .. " (" .. unit .. ")"
end
local function clock(seconds) return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60) end

UI.page("debrief", {
  enter = function(data)
    data.lost, data.notes = {}, {}
    for _, p in ipairs(data.result.people) do
      if p.side == "allied" and (p.state == "dead" or p.state == "missing") then
        -- Creatures have no names of their own, so those of a kind or a brood stand on one line when the same has happened to them.
        local same
        for _, l in ipairs(data.lost) do if W.armies[W.muster.item(p.unit).army].creatures and l.name == p.name and l.state == p.state and l.by == p.by then same = l end end
        if same then same.n = same.n + 1 else data.lost[#data.lost + 1] = { name = p.name, unit = p.unit, state = p.state, by = p.by, n = 1 } end
      end
    end
    local spec = data.result.spec
    local army, op = spec.sides.allied.army, spec.mode == "campaign" and spec.data.op
    if op then data.told, data.teller = UI.story_told(army, op, data.result.outcome == "win" and "win" or "loss") end
    for i, n in ipairs({ unpack(data.result.highlights, 1, 4) }) do
      data.notes[i] = NOTES[n.id]:format(person(n.name, n.unit), n.other and person(n.other, n.other_unit) or n.metres)
    end
  end,
  draw = function(data)
    local r, c = data.result, UI.colors
    UI.frame(TITLE[r.outcome], "The battle lasted " .. clock(r.seconds) .. ".")
    local x, y, w = UI.L, UI.TOP, 560

    UI.panel(x, y, w, UI.BOTTOM - y)
    local ty = UI.paragraph(r.why, x + 28, y + 18, w - 56, 20) + 16
    local ours, theirs = r.spec.sides.allied.army, r.spec.sides.axis.army
    UI.text("You", x + 230, ty, 130, 17, c.label, "right")
    UI.text("The enemy", x + 380, ty, 150, 17, c.label, "right")
    UI.text(W.armies[ours].name, x + 190, ty + 22, 170, 17, nil, "right")
    UI.text(W.armies[theirs].name, x + 380, ty + 22, 150, 17, nil, "right")
    ty = ty + 54
    for _, row in ipairs(ROWS) do
      UI.text(row[1], x + 28, ty, 180, 17, c.label)
      UI.text(r.sides.allied[row[2]], x + 230, ty, 130, 17, nil, "right")
      UI.text(r.sides.axis[row[2]], x + 380, ty, 150, 17, nil, "right")
      ty = ty + 27
    end
    ty = ty + 14
    if data.told then
      -- What came of it for the story, in place of what is remembered of the fighting.
      local high = UI.BOTTOM - ty - 14
      UI.sheet(x + 14, ty, w - 28, high)
      local below = UI.paragraph(data.told, x + 34, ty + 12, w - 68, 17, c.ink, "left", high - (data.teller and 44 or 22))
      if data.teller then UI.text(data.teller, x + 34, below + 4, w - 68, 15, c.ink, "right") end
    end
    -- What the service record has made of it.
    local news = r.news or {}
    local new = {}
    if news.grade then new[#new + 1] = "Your new grade: " .. W.records.grade_name(ours, news.grade) .. ". It brings another support card." end
    if news.medal then new[#new + 1] = "You have a medal for " .. W.data("modes").standing_orders[news.medal].name .. "." end
    if news.ribbon then new[#new + 1] = "You have the ribbon of " .. W.data("modes").live_events[news.ribbon].name .. ", and " .. W.records.items[news.ribbon].name .. " for your campaigns." end
    local ribbons = {}
    for i, id in ipairs(news.ribbons or {}) do ribbons[i] = W.data("modes").ribbons[id].name end
    if ribbons[1] then new[#new + 1] = (ribbons[2] and "New ribbons: " or "You have a new ribbon: ") .. table.concat(ribbons, ", ") .. "." end
    if news.best then new[#new + 1] = "This is your best result so far." end
    for _, line in ipairs(data.told and {} or new) do ty = UI.paragraph(line, x + 28, ty, w - 56, 17, c.on) + 8 end
    for _, note in ipairs(data.told and {} or data.notes) do ty = UI.paragraph(note, x + 28, ty, w - 56, 17) + 8 end

    x, w = 616, UI.R - 616
    UI.panel(x, y, w, UI.BOTTOM - y)
    UI.title("WHO WAS LOST", x + 28, y + 14, w - 56, 24)
    if #data.lost == 0 then UI.text("Everybody you brought is still with you.", x + 28, y + 58, w - 56, 17, c.label) end
    UI.list(#data.lost, x + 28, y + 58, w - 56, UI.BOTTOM - y - 74, 46, function(i, lx, ly, lw)
      local p = data.lost[i]
      UI.text(p.n > 1 and ("%s, %d creatures"):format(p.name, p.n) or person(p.name, p.unit), lx, ly, lw, 17)
      UI.text(p.state == "missing" and (p.n > 1 and "were left on the field, wounded" or "was left on the field, wounded") or p.by or "died", lx, ly + 21, lw, 16, c.label)
    end, { name = "lost" })

    if r.spec.mode == "campaign" then
      if UI.button("COPY CODE", 160, 668, 170, 42, { run = function() data.said = W.modes.skirmish.share(r.spec) end }) then
        UI.tip("Copy code", "A short text with this battle in it. On the Skirmish page you can paste it and try the battle another way, without your campaign.")
      end
    end
    if data.said then UI.paragraph(data.said, 344, 667, 560, 16, c.label, "left", 44) end
    if data.on then UI.button(type(data.on) == "string" and data.on or "WHAT CHANGED", UI.R - 280, 666, 280, 46, { state = type(data.on) == "string" and "main" or nil, run = UI.back })
    else
      UI.button("THE SAME BATTLE AGAIN", UI.R - 330, 666, 330, 46, { state = "main", name = "again", run = function()
        local ok, why = W.battle.start(r.spec)
        if not ok and UI.current() == "debrief" then data.said = why end
      end })
    end
  end,
})

UI.page("battle_left", {
  draw = function(data)
    UI.frame("BATTLE IN PROGRESS")
    local x, w = 340, 600
    UI.panel(x, 170, w, 330)
    local spec = data.spec
    if data.why == nil then data.why = W.battle.stuck() or false end
    UI.title((W.data("maps")[spec.map] or { name = "" }).name, x + 30, 190, w - 60, 30, nil, "center")
    local ours, theirs = W.armies[spec.sides.allied.army], W.armies[spec.sides.axis.army]
    UI.text((ours and ours.name or spec.sides.allied.army) .. " against " .. (theirs and theirs.name or spec.sides.axis.army), x + 30, 240, w - 60, 18, nil, "center")
    if data.why then
      UI.paragraph("The battle can't go on now. " .. data.why .. " Nothing is lost if you go back to before it.", x + 40, 272, w - 80, 17, UI.colors.bad, "center")
      UI.button("GO BACK TO BEFORE THE BATTLE", x + 60, 404, w - 120, 46, { name = "forget", run = W.battle.forget })
      return
    end
    UI.text("You have been fighting for " .. clock(data.seconds) .. ".", x + 30, 272, w - 60, 17, UI.colors.label, "center")
    UI.button("GO ON WITH THE BATTLE", x + 60, 330, w - 120, 54, { state = "main", name = "go on", run = W.battle.resume })
    UI.button("GIVE THE BATTLE UP", x + 60, 404, w - 120, 46, { state = "danger", name = "give up", run = function()
      UI.ask("GIVE THE BATTLE UP?", "The battle is lost, and whoever is down on the field stays there.", { "NO" }, { "YES", W.battle.give_up, "danger" })
    end })
  end,
})
