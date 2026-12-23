-- After a battle: how it ended, what it cost, who was lost and what is worth remembering. And the page of a battle that was left.
--
--   W.ui.open("debrief", { result = result, army = "guard" })     more: again = false leaves out the button for the same battle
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
  unit = W.units[unit].name
  return name == unit and name or name .. " (" .. unit .. ")"
end
local function clock(seconds) return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60) end

UI.page("debrief", {
  enter = function(data)
    data.lost, data.notes = {}, {}
    for _, p in ipairs(data.result.people) do
      if p.side == "allied" and (p.state == "dead" or p.state == "missing") then data.lost[#data.lost + 1] = p end
    end
    for i, n in ipairs(data.result.highlights) do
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
    for _, note in ipairs(data.notes) do ty = UI.paragraph(note, x + 28, ty, w - 56, 17) + 8 end

    x, w = 616, UI.R - 616
    UI.panel(x, y, w, UI.BOTTOM - y)
    UI.title("WHO WAS LOST", x + 28, y + 14, w - 56, 24)
    if #data.lost == 0 then UI.text("Everybody you brought is still with you.", x + 28, y + 58, w - 56, 17, c.label) end
    UI.list(#data.lost, x + 28, y + 58, w - 56, UI.BOTTOM - y - 74, 46, function(i, lx, ly, lw)
      local p = data.lost[i]
      UI.text(person(p.name, p.unit), lx, ly, lw, 17)
      UI.text(p.state == "missing" and "was left on the field, wounded" or p.by or "died", lx, ly + 21, lw, 16, c.label)
    end, { name = "lost" })

    if data.again ~= false then
      UI.button("THE SAME BATTLE AGAIN", UI.R - 330, 666, 330, 46, { state = "main", name = "again", run = function() W.battle.start(r.spec) end })
    end
  end,
})

UI.page("battle_left", {
  draw = function(data)
    UI.frame("BATTLE IN PROGRESS")
    local x, w = 340, 600
    UI.panel(x, 170, w, 330)
    local spec = data.spec
    UI.title(W.data("maps")[spec.map].name, x + 30, 190, w - 60, 30, nil, "center")
    UI.text(W.armies[spec.sides.allied.army].name .. " against " .. W.armies[spec.sides.axis.army].name, x + 30, 240, w - 60, 18, nil, "center")
    UI.text("You have been fighting for " .. clock(data.seconds) .. ".", x + 30, 272, w - 60, 17, UI.colors.label, "center")
    UI.button("GO ON WITH THE BATTLE", x + 60, 330, w - 120, 54, { state = "main", name = "go on", run = W.battle.resume })
    UI.button("GIVE THE BATTLE UP", x + 60, 404, w - 120, 46, { state = "danger", name = "give up", run = function()
      UI.ask("GIVE THE BATTLE UP?", "The battle is lost, and whoever is down on the field stays there.", { "NO" }, { "YES", W.battle.give_up, "danger" })
    end })
  end,
})
