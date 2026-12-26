-- The main menu in the mod's look: the same places as in the game's, with our four modes on the cards. The option `front` in config.toml
-- brings the game's back. The header, the links and QUIT press the game's own buttons.
--
-- CUSTOM: the game's front page is not drawn while ours is there. QM checked: [[game_modes]] can take the place of one card at a time and
-- keeps the game's page round it; QM.UI.replace is for pages with a number of their own. A helper could be: QM.Menu.front(page).
local W = _G.MnB40k
local UI = W.ui
local g = love.graphics
local F = {}

local broken = false                  -- it has failed once: then the game's own menu is there
function F.ours() return W.option("front") ~= "game" and not broken end

local TOOLS = {
  { "CAREER", function() UI.open("records") end, "Your grades, medals, ribbons and best results with each army." },
  { "SQUAD", function()
    W.modes.campaign.first = "barracks"
    W.battle.open("campaign")
  end, "The barracks of your campaign." },
  { "MODS", function() MainMenu.activate("menu_mods") end },
  { "OPTIONS", function() menu_optionsButton() end },
}
local CARDS = {
  { name = "CAMPAIGN", text = "Thirteen places, and a war that goes on between your battles.", role = "leader", run = function() W.battle.open("campaign") end },
  { name = "LAST REDOUBT", text = "Hold out against wave after wave. Scenarios, Standing Orders and single battles are here too.", role = "line", run = function() UI.open("operations") end },
  { name = "FREE PLAY", text = "Lead a few people through three star systems, and go wherever you like.", role = "scout",
    run = function() W.freeplay.open() end, off = function() return not (W.freeplay and W.freeplay.open) and "Free Play isn't in this version yet." or nil end },
  { name = "BREACH LINE", text = "Eight fronts, and carriers that bring the cards you fight with.", role = "elite", run = function() W.battle.open("breach_line") end },
}
local LINKS = {
  { "WIKI", function() menu_wikiButton() end }, { "DISCORD", function() menu_discordButton() end },
  { "QUIT", function() pause_yesButton() end, "danger" },
}

local function head(army, c)
  UI.title("MUD AND BLOOD 40000", UI.L, 0, 500, 36, nil, "left", 72)
  for i, t in ipairs(TOOLS) do
    if UI.button(t[1], 568 + (i - 1) * 171, 11, 159, 48, { run = t[2] }) and t[3] then UI.tip(t[1], t[3]) end
  end
  local a = W.records.army(army)
  local grade = W.records.grade_name(army)
  local line = W.armies[army].name .. (grade and ", " .. grade or "")
  if W.records.rules.unlocked(a, "title") then line = (W.records.setting("name") or "Commander") .. ", bearer of all thirty-two orders. " .. line end
  UI.text(line, UI.L, 104, 1200, 18, c.on)
end
-- How the campaign is going, which records.lua keeps a note of.
local function progress(c)
  local k = W.records.book().campaign
  if W.records.new_player() and not k then
    UI.title("WHERE TO BEGIN", UI.L, 130, 700, 30)
    UI.paragraph("For a war that starts small, open CAMPAIGN and choose A SHORT FIRST WAR. For a single battle of about ten minutes, open LAST REDOUBT and choose Skirmish: it is set to the smallest size for you.", UI.L, 176, 1200, 17, c.label, "left", 50)
    return
  end
  if not k then
    UI.title("NO CAMPAIGN YET", UI.L, 130, 520, 30)
    UI.text("Pick an army and start one. Your progress is shown here.", UI.L, 178, 520, 16, c.label)
    return
  end
  UI.title(k.over and "THE WAR IS OVER" or ("ACT %d, TURN %d"):format(k.act, k.turn), UI.L, 130, 420, 30)
  UI.text(("%s. Battles won: %d, lost: %d"):format(W.armies[k.army] and W.armies[k.army].name or "", k.wins, k.losses), UI.L, 178, 420, 16, c.label)
  local marks = {}
  for i = 1, k.acts do marks[i] = "Act " .. i end
  UI.track(500, 146, 740, k.over and k.acts or k.act - 1, marks)
end
local function card(i, army, c)
  local t = CARDS[i]
  local x, y, w, h = UI.L + (i - 1) * 304, 236, 288, 330
  local off = t.off and t.off()
  local hot = UI.hit(x, y, w, h, { name = t.name, run = not off and t.run or nil })
  UI.panel(x, y, w, h, off and "off" or hot and "hot" or nil)
  local pack = W.armies[army]
  local unit = W.units[pack.roles[t.role]]
  local figure = unit and UI.figure(unit, W.modes.skirmish.of("origins", army)[1].id)
  -- A creature has no figure until its pictures are read.
  if unit and not figure then UI.badge(unit, x + w / 2 - 60, y + 34, 120)
  elseif figure then
    local iw, ih = figure:getDimensions()
    local k = math.min(3, 200 / iw, 170 / ih)
    -- A creature's picture is cut off at its edges, so it has a frame.
    if pack.creatures then UI.box(x + w / 2 - 88, y + 6, 176, 176) else
      g.setColor(0, 0, 0, 0.3)
      g.ellipse("fill", x + w / 2, y + 96, 92, 66)
    end
    g.setColor(1, 1, 1, off and 0.35 or 1)
    g.draw(figure, x + w / 2, y + 94, 0, k * (hot and not pack.creatures and 1.06 or 1), nil, iw / 2, ih / 2)
  end
  UI.title(t.name, x + 18, y + 184, w - 36, 28, off and c.dim or hot and c.on or nil)
  UI.paragraph(off or t.text, x + 18, y + 230, w - 36, 16, off and c.dim or c.label, "left", 86)
end

UI.page("front", {
  back = function() return true end,                    -- there is nothing behind it
  broken = function() broken = true end,
  draw = function()
    local army = W.records.last()
    UI.theme(army)
    local c = UI.colors
    UI.backdrop()
    head(army, c)
    progress(c)
    for i = 1, #CARDS do card(i, army, c) end
    local on, soon = W.special.events.now()
    UI.text(on and "Running now: " .. on.name or "The next event: " .. soon.name, UI.L, 584, 1200, 18, on and c.on or c.label)
    UI.text(on and "It ends on " .. W.special.events.when(on.id):match("to (.+)$") .. "." or W.special.events.when(soon.id) .. ".", UI.L, 610, 1200, 16, c.label)
    if not rawget(_G, "Creatures") then
      UI.text("The mod Modular Creatures isn't loaded. Without it there are no Tyranids, and the stories in which they fight can't be played.", UI.L, 632, 1200, 16, c.label)
    end
    for i, l in ipairs(LINKS) do UI.button(l[1], 784 + (i - 1) * 156, 666, 144, 44, { run = l[2], state = l[3] }) end
  end,
})

QM.Menu.registerMenuButton({
  modId = "mud_and_blood_40000", id = "mud_and_blood_40000_modes", title = "Single battles", subtitle = "Last Redoubt and more", priority = 60,
  description = "Last Redoubt, Scenarios, Standing Orders, Skirmish, The Long Vigil and the live events.",
  on_click = function() UI.open("operations") end,
})
W.on("ready", function()
  UI.night(W.records.setting("night") == true)
  local draw, buttons = MainMenu.draw, MainMenu.buttons
  -- The first visit's page and every other one of the game's stay as they are.
  local function front() return menuPage == 1 and player.gameState ~= 0 and F.ours() end
  function MainMenu.draw(...)
    if front() then UI.open("front") return end
    -- Another page of the game's has been opened from it.
    if UI.current() == "front" then UI.close() end
    return draw(...)
  end
  function MainMenu.buttons(...)
    if front() then return end
    return buttons(...)
  end
end, W.id("front"))

return F
