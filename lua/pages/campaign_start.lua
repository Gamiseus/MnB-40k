-- Setting up a campaign: which army and where it is from, what the war is about, whom it is against, where, how long and how hard.
-- What can be picked, what is chosen at random and the code to share are W.campaign's (lua/campaign/custom.lua).
local W = _G.MnB40k
local UI = W.ui

local LENGTHS = {
  [8] = "A very short war, over in an evening or two.", [20] = "A short war that still leaves time to win back what you lose.",
  [40] = "A war with time to lose people and win new ones.", [80] = "The normal length. Every place opens, and your soldiers have time to change.",
  [160] = "A long war, for people who don't want it to end.", none = "It goes on until what it is about has been decided.",
}
-- A written story has an end, and it takes a while to get there.
local STORY_LENGTHS = {
  [40] = "The shortest story. It has no room for every battle, so you choose.",
  [80] = "The normal length, with room for every battle on your side of the story.", [160] = "All of the story, with a long war around it.",
}
local STORY_ORDER = { 40, 80, 160 }
local LEVELS = {
  "The enemy has a quarter fewer points than you in every battle.", "Both sides have the same number of points.", "The enemy has a quarter more points than you in every battle.",
}
local SYSTEMS = { vesper = "Vesper", calder = "Calder", hollin = "Hollin", dark_between = "Deep space" }
local STARTS = {
  winning = { "Winning", "You begin with almost half of all sites." }, even = { "Even", "You begin with a third of all sites." },
  losing = { "Losing", "You begin with about one site in seven." }, last = { "One site left", "You begin with a single site, and have to win back everything else." },
}
local RULES = {
  no_cards = { "No cards", "Neither side has support cards in any battle." }, poor = { "Little money", "You begin with little and are paid little, so everybody you lose is hard to replace." },
  no_reserves = { "No reserves", "Whoever comes to a battle is there from the start, and nobody arrives later." }, winter = { "Always winter", "It is cold and there is snow wherever you fight." },
  no_wounded = { "Down is dead", "Anyone of yours who goes down in a battle is dead when it ends." },
}
-- What a new player is offered: one system, small battles and an enemy who has fewer troops.
local FIRST = { goal = "conquest", length = 8, difficulty = 1, systems = { vesper = true }, size = 200, start = "even", rivals = 1, rules = {} }

local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end
local function place_of(list, id)
  for i, v in ipairs(list) do if v == id then return i end end
end
local function first_origin(army) return UI.of_army("origins", army)[1].id end

local function aims(army)
  local C, out = W.campaign, {}
  if C.story(army) then
    local playable = W.modes.campaign.story(army) ~= nil
    out[1] = { nr = 0, id = "story", name = UI.story_name(army), off = not playable, text = playable
      and "The written story of this army, in four acts, with characters of its own. What you do in one battle changes later ones, and the last battle is made of all of it."
      or "This story is fought against the Tyranids, and they need the mod Modular Creatures. Add it to your mods to play the story." }
  end
  for _, a in pairs(W.data("campaign").aims) do out[#out + 1] = a end
  table.sort(out, function(a, b) return a.nr < b.nr end)
  return out
end
local function pick(data, id)
  local o = data.o
  o.goal, o.mode = id ~= "story" and id or nil, id == "story" and "story" or "custom"
  if o.mode == "story" and not STORY_LENGTHS[o.length] then o.length = 80 end
  data.said = nil
end
-- Everything filled in, so that the page has something to show for each setting. Another army keeps the rest.
local function fill(data)
  local o = data.o
  o.origin = o.origin or first_origin(o.army)
  if not o.enemies then
    o.enemies = {}
    for _, pack in ipairs(W.modes.skirmish.armies()) do if pack.id ~= o.army and #o.enemies < 2 then o.enemies[#o.enemies + 1] = { army = pack.id, origin = first_origin(pack.id) } end end
    o.enemies[1] = o.enemies[1] or { army = o.army, origin = first_origin(o.army) }
  end
  o.start, o.size, o.rivals, o.rules, o.seed = o.start or "even", o.size or "grow", o.rivals or 2, o.rules or {}, o.seed or love.math.random(2147483646)
  if not o.systems then
    o.systems = {}
    for _, id in ipairs(W.campaign.options().systems) do o.systems[id] = true end
  end
  data.aims = aims(o.army)
end
local function use(data, o)
  data.o = copy(o)
  fill(data)
end

local function options(data)
  local o = data.o
  if o.mode == "story" then return { army = o.army, origin = o.origin, mode = "story", length = o.length, difficulty = o.difficulty } end
  return copy(o)
end
local function copy_code(data)
  local code, why = W.campaign.encode(options(data))
  if code then love.system.setClipboardText(code) end
  data.said = code and "The code is on the clipboard. Whoever pastes it here gets the same war." or why
end
local function paste_code(data)
  local o, why = W.campaign.decode(love.system.getClipboardText() or "")
  if o then use(data, o) end
  data.said = o and "The war of this code has been set up." or why
end

-- A setting with a few values, one step at a time.
local function steps(label, list, value, shown, x, y, w, set)
  local at = place_of(list, value) or 1
  local function to(i) return list[i] ~= nil and function() set(list[i]) end or nil end
  return UI.stepper(label, shown(list[at]), x, y, w, to(at - 1), to(at + 1))
end

local function draw_army(data, x, w)
  local o, col = data.o, UI.colors
  local origin, pack = W.data("origins")[o.origin], W.armies[o.army]
  local ix, iw = x + 20, w - 40
  UI.panel(x, 84, w, UI.BOTTOM - 84)
  UI.title("YOUR ARMY", ix, 92, iw, 22)
  UI.icon(rawget(_G, "wh_factions_" .. o.army .. "_" .. o.origin), ix, 130, 56, 56)
  UI.title(pack.name, ix + 68, 128, iw - 68, 19)
  UI.text(origin.name, ix + 68, 160, iw - 68, 16, col.label)
  UI.paragraph(origin.text, ix, 196, iw, 15, col.label, "left", 132)
  UI.button("ANOTHER ARMY", ix, 334, iw, 38, { run = function()
    UI.open("armies", { done = function(army, from)
      o.army, o.origin = army, from
      data.aims = aims(army)
      if o.mode == "story" then pick(data, data.aims[1].off and "conquest" or data.aims[1].id) end
      UI.back()
      UI.back()
    end })
  end })
  UI.title("YOUR ENEMIES", ix, 384, iw, 22)
  if o.mode == "story" then
    local names = {}
    for i, id in ipairs(W.modes.campaign.story(o.army) or {}) do names[i] = W.armies[id].name end
    UI.paragraph("The story decides whom you fight: " .. table.concat(names, " and ") .. ".", ix, 420, iw, 16, col.label)
    return
  end
  local list = W.modes.skirmish.armies()
  for i = 1, 2 do
    local e, shown, ids, y = o.enemies[i], {}, {}, 420 + (i - 1) * 86
    if i == 2 then shown[1], ids[1] = "Nobody else", false end
    for _, p in ipairs(list) do shown[#shown + 1], ids[#ids + 1] = p.name, p.id end
    UI.dropdown(nil, shown, place_of(ids, e and e.army or false), ix, y, iw, function(n) o.enemies[i] = ids[n] and { army = ids[n], origin = first_origin(ids[n]) } or nil end, { name = "enemy " .. i })
    if e then
      local from, at, texts = {}, 1, {}
      local origins = UI.of_army("origins", e.army)
      for n, row in ipairs(origins) do
        from[n], texts[n] = row.name, row.text
        if row.id == e.origin then at = n end
      end
      UI.dropdown(nil, from, at, ix, y + 39, iw, function(n) e.origin = origins[n].id end, { name = "enemy " .. i .. " origin", tips = texts })
    end
  end
end

local function draw_aim(data, x, w)
  local o, col = data.o, UI.colors
  local ix, iw = x + 20, w - 40
  UI.panel(x, 84, w, UI.BOTTOM - 84)
  UI.title("WHAT IT IS ABOUT", ix, 92, iw, 22)
  local y, text = 128, nil
  for i, a in ipairs(data.aims) do
    local on = (o.goal or o.mode) == a.id
    local hot = UI.hit(ix, y, iw, 34, { name = "aims:" .. i, run = not a.off and function() pick(data, a.id) end or nil })
    UI.box(ix, y, iw, 34, a.off and "off" or on and "on" or hot and "hot" or nil)
    UI.text(a.off and a.name .. ": needs the mod Modular Creatures" or a.name, ix + 14, y, iw - 28, a.off and 15 or 17, a.off and col.dim or on and col.on or nil, "left", 34)
    if hot and not on then UI.tip(a.name, a.text) end
    if on then text = a.text end
    y = y + 38
  end
  y = UI.paragraph(text or "", ix, y + 4, iw, 16, col.label, "left", 452 - y)
  local list = o.mode == "story" and STORY_ORDER or W.campaign.options().lengths
  steps("Battles", list, o.length, function(n) return n == "none" and "No limit" or tostring(n) end, ix, 462, iw, function(n) o.length = n end)
  UI.paragraph((o.mode == "story" and STORY_LENGTHS or LENGTHS)[o.length], ix, 500, iw, 15, col.label, "left", 40)
  steps("Difficulty", { 1, 2, 3 }, o.difficulty, function(n) return W.modes.campaign.LEVELS[n].name end, ix, 546, iw, function(n) o.difficulty = n end)
  UI.paragraph(LEVELS[o.difficulty], ix, 584, iw, 15, col.label, "left", 44)
end

local function draw_war(data, x, w)
  local o, col = data.o, UI.colors
  local ix, iw = x + 20, w - 40
  UI.panel(x, 84, w, UI.BOTTOM - 84)
  local y = 92
  if W.records.new_player() then
    UI.title("YOUR FIRST WAR", ix, y, iw, 22)
    y = UI.paragraph("If you're new, begin with a short one: eight small battles in one star system, against one enemy who has fewer troops than you.", ix, y + 32, iw, 16, col.label) + 8
    UI.button("A SHORT FIRST WAR", ix, y, iw, 38, { run = function()
      local new = copy(FIRST)
      new.army, new.origin, new.mode = o.army, o.origin, "custom"
      local other
      for _, army in ipairs(W.campaign.options().armies) do if army ~= o.army then other = army == "orks" and army or other or army end end
      new.enemies = { { army = other, origin = first_origin(other) } }
      use(data, new)
      data.said = "A short first war has been set up. You can still change any of it."
    end })
    y = y + 52
  end
  if o.mode == "story" then
    UI.title("SAVING", ix, y, iw, 22)
    UI.sheet(ix, y + 38, iw, 156)
    UI.paragraph("The game saves by itself, at the start and end of every battle and while you are fighting. If you lose a battle, you can fight it again or go back to the start of the turn.", ix + 20, y + 52, iw - 40, 16, col.ink, "left", 130)
    return
  end
  UI.title("WHERE", ix, y, iw, 22)
  y = y + 30
  local all = W.campaign.options()
  for i, id in ipairs(all.systems) do
    UI.checkbox(SYSTEMS[id], o.systems[id] == true, ix + (i - 1) % 2 * (iw / 2), y + math.floor((i - 1) / 2) * 32, iw / 2 - 6, function(on) o.systems[id] = on or nil end)
  end
  y = y + 72
  if o.goal == "survival" then UI.row("You begin", STARTS.last[1], ix, y + 7, iw, 17)
  elseif steps("You begin", all.starts, o.start, function(id) return STARTS[id][1] end, ix, y, iw, function(id) o.start = id end) then UI.tip(STARTS[o.start][1], STARTS[o.start][2]) end
  if steps("Size of battles", all.sizes, o.size, function(n) return n == "grow" and "They grow" or n .. " points" end, ix, y + 38, iw, function(n) o.size = n end) then
    UI.tip("Size of battles", "Battles can have the same size all through the war, or begin small and get larger as it goes on.")
  end
  local counts = {}
  for n = o.goal == "rivalry" and 2 or 0, all.rivals do counts[#counts + 1] = n end
  if o.rivals < counts[1] then o.rivals = counts[1] end
  if steps("Rivals", counts, o.rivals, tostring, ix, y + 76, iw, function(n) o.rivals = n end) then
    UI.tip("Rivals", "Enemy commanders who come back until you have beaten them for good. They remember what beat them.")
  end
  y = y + 122
  UI.title("HOUSE RULES", ix, y, iw, 22)
  y = y + 28
  for i, id in ipairs(all.rules) do
    if UI.checkbox(RULES[id][1], o.rules[id] == true, ix + (i - 1) % 2 * (iw / 2), y + math.floor((i - 1) / 2) * 32, iw / 2 - 6, function(on) o.rules[id] = on or nil end) then UI.tip(RULES[id][1], RULES[id][2]) end
  end
end

-- A campaign with an army that can't be played now. It is kept, and goes on once the army is there again.
UI.page("campaign_away", {
  draw = function()
    local K = W.modes.campaign
    local why = K.away()
    if not why then return K.show() end
    UI.frame("THE CAMPAIGN HAS TO WAIT")
    UI.panel(300, 190, 680, 290)
    UI.paragraph(why .. " Your campaign is kept as it is, and goes on as soon as nothing is missing any more.", 340, 220, 600, 18, nil, "center")
    UI.button("BACK TO THE MENU", 470, 340, 340, 48, { state = "main", run = UI.out })
    UI.button("START ANOTHER ONE", 470, 404, 340, 42, { state = "danger", run = function()
      UI.ask("START ANOTHER ONE?", "This campaign will be gone for good.", { "NO" }, { "YES", K.drop, "danger" })
    end })
  end,
})
UI.page("campaign_start", {
  enter = function(data)
    data.o = data.o or { army = W.modes.skirmish.armies()[1].id, goal = "conquest", mode = "custom", length = 40, difficulty = 2 }
    fill(data)
    if data.aims[1].id == "story" and not data.aims[1].off then
      pick(data, "story")
      data.o.length = 80
    end
  end,
  key = function(key, data)
    if not love.keyboard.isDown("lctrl", "rctrl") then return false end
    if key == "c" then copy_code(data) return true end
    if key == "v" then paste_code(data) return true end
  end,
  draw = function(data)
    UI.theme(data.o.army)
    UI.frame("A NEW WAR")
    draw_army(data, UI.L, 384)
    draw_aim(data, UI.L + 400, 384)
    draw_war(data, UI.L + 800, 400)
    if UI.button("SURPRISE ME", 160, 668, 170, 42, { run = function()
      use(data, W.campaign.surprise(love.math.random(2147483646)))
      data.said = nil
    end }) then UI.tip("Surprise me", "Fills in the whole page at random, your army too.") end
    UI.button("COPY CODE", 340, 668, 140, 42, { run = function() copy_code(data) end })
    UI.button("PASTE CODE", 490, 668, 140, 42, { run = function() paste_code(data) end })
    if data.said then UI.paragraph(data.said, 644, 666, 350, 16, nil, "left", 46) end
    UI.button("BEGIN", UI.R - 240, 666, 240, 46, { state = "main", run = function()
      local ok, why = W.modes.campaign.begin(options(data))
      if not ok then data.said = why end
    end })
  end,
})
