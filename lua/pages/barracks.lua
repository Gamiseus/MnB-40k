-- Your people between battles: everybody by how he is, recruits, the page of one of them, and the wall with the names of the dead.
-- What an army calls these places is in its pack, under `hub`.
local W = _G.MnB40k
local UI = W.ui

local function campaign() return W.modes.campaign.current() end
local function save() W.modes.campaign.save() end
local function unit_of(p) return W.campaign.unit(p.unit) end
local function kit_of(id) return W.data("kit").equipment[id] end

local ORDER = { fit = 1, away = 2, wounded = 3, hiding = 4, prisoner = 5 }
local TABS = {
  { "EVERYBODY", function() return true end },
  { "FIT", function(p) return p.state == "fit" end },
  { "WOUNDED", function(p) return p.state == "wounded" or p.state == "away" end },
  { "MISSING", function(p) return p.state == "hiding" or p.state == "prisoner" end },
}
--- The people a tab shows: by how they are, then the leader, then by unit and rank.
local function people(c, test)
  local out = {}
  for _, p in ipairs(c.people) do if test(p) then out[#out + 1] = p end end
  table.sort(out, function(a, b)
    if ORDER[a.state] ~= ORDER[b.state] then return ORDER[a.state] < ORDER[b.state] end
    if (a.id == c.leader) ~= (b.id == c.leader) then return a.id == c.leader end
    if a.unit ~= b.unit then return a.unit < b.unit end
    if a.rank ~= b.rank then return a.rank > b.rank end
    return a.id < b.id
  end)
  return out
end
--- His face in a frame, or the sign of his unit or vehicle.
local function face(c, p, x, y, w, h)
  if W.units[p.unit] and W.data("units")[p.unit] or W.armies[c.army].creatures then return UI.portrait(unit_of(p), x, y, w, h, c.sides.you.origin) end
  UI.box(x, y, w, h)
  local folder = "vehicles/" .. c.army .. "/" .. p.unit
  UI.icon(p.vehicle and UI.file(folder .. "/body.png") or rawget(_G, "wh_badges_" .. c.army .. "_" .. p.unit), x + 3, y + 3, w - 6, h - 6)
end
local function state_color(p) return p.state == "fit" and UI.colors.label or UI.colors.bad end

-- Recruits. -----------------------------------------------------------------------------------------------------------------------------
local function draw_recruits(data, c, y)
  local C, col = W.campaign, UI.colors
  local list, step = C.hireable(c), C.own(c).broods and 5 or 1
  -- Below them who can't come yet, and what it takes.
  local now = #list
  for _, e in ipairs(C.not_yet(c)) do list[#list + 1] = e end
  local closed = (c.pool_closed or 0) >= c.turn
  local grows = C.own(c).broods ~= nil
  local text = grows and "Room for new creatures: %d. A small one takes a quarter of a place, and monsters take none." or "Waiting to join you: %d. Vehicles don't count."
  UI.text(closed and "Nobody can join you this turn." or text:format(math.floor(c.recruits)), UI.L, y, 760, 17, closed and col.bad or nil)
  if #list > now then UI.text(("Further down: %d more that can't join you yet"):format(#list - now), UI.R - 430, y, 430, 16, col.label, "right") end
  UI.grid(#list, UI.L, y + 32, 1200, UI.BOTTOM - y - 32, 387, 84, function(i, x, cy, w, h)
    local e = list[i]
    local u = C.unit(e.unit)
    if i > now then
      UI.panel(x, cy, w, h, "off")
      UI.badge(u, x + 12, cy + 20, 44, .45)
      if UI.hit(x + 8, cy + 8, w - 16, h - 16, { name = "not yet" }) then UI.tip(u.name, e.text) end
      UI.text(u.name, x + 66, cy + 10, w - 78, 17, col.dim)
      UI.paragraph(e.short or "Not yet. Point here to see what it takes.", x + 66, cy + 36, w - 78, 15, col.dim, "left", 40)
      return
    end
    UI.panel(x, cy, w, h)
    UI.badge(u, x + 12, cy + 20, 44)
    if UI.hit(x + 8, cy + 8, 226, h - 16, { name = "about" }) then
      if e.vehicle then UI.tip(u.name, u.text, { { "Points", u.cost } }) else UI.tip(u.name, UI.abilities(u), { { "Points", u.cost } }) end
    end
    UI.text(u.name, x + 66, cy + 10, w - 152, 17)
    local have = 0
    for _, p in ipairs(c.people) do if p.unit == e.unit then have = have + (p.n or 1) end end
    UI.text("You have " .. have, x + 66, cy + 50, 170, 15, col.label)
    local function button(n, bx, bw)
      local places = C.own(c).broods and u.follows and .25 or 1
      local off = closed or not C.can_pay(c, e.price * n) or not e.vehicle and c.recruits < n * places
      UI.button(n > 1 and (grows and "GROW 5" or "HIRE 5") or grows and "GROW" or "HIRE", bx, cy + 38, bw, 34, { state = off and "off" or nil, run = function()
        if C.hire(c, e.unit, n) then save() end
      end })
    end
    UI.text(e.price .. " each", x + w - 154, cy + 11, 136, 15, col.label, "right")
    if step == 5 and u.follows then button(5, x + w - 154, 136)
    else
      button(1, x + w - 160, e.vehicle and 142 or 62)
      if not e.vehicle then button(5, x + w - 94, 76) end
    end
  end, { name = "recruits", gap = 9 })
end

UI.page("barracks", {
  enter = function(data) data.tab = data.tab or 1 end,
  draw = function(data)
    local c, col = campaign(), UI.colors
    UI.frame(W.armies[c.army].hub.people:upper(), UI.turn_text(c))
    local labels = {}
    for i, t in ipairs(TABS) do labels[i] = t[1] end
    labels[#labels + 1] = W.campaign.own(c).broods and "GROW MORE" or "RECRUITS"
    local y = UI.tabs(labels, data.tab, UI.L, 82, 1000, function(i) data.tab = i end) + 6
    if data.tab > #TABS then return draw_recruits(data, c, y) end
    local list = people(c, TABS[data.tab][2])
    if #list == 0 then UI.text(data.tab == 4 and "Nobody is missing." or data.tab == 3 and "Nobody is wounded." or "There is nobody here.", UI.L, y + 6, 600, 17, col.label) end
    UI.grid(#list, UI.L, y, 1200, UI.BOTTOM - y, 386, 90, function(i, x, cy, w, h, hot)
      local p = list[i]
      UI.panel(x, cy, w, h, hot and "hot" or nil)
      face(c, p, x + 14, cy + 8, 74, 74)
      UI.text(p.name, x + 100, cy + 4, w - 118, 17, hot and col.on or col.text)
      UI.text(unit_of(p).name, x + 100, cy + 26, w - 110, 15, col.label)
      UI.text(p.n and p.n .. " in all" or p.vehicle and "Vehicle" or W.campaign.rank_name(c, p), x + 100, cy + 45, w - 110, 15, col.label)
      UI.text(p.id == c.leader and p.state == "fit" and "Leads you" or W.campaign.state_text(c, p), x + 100, cy + 65, w - 118, 15, p.id == c.leader and p.state == "fit" and col.on or state_color(p))
    end, { name = "people", gap = 10, run = function(i) UI.open("person", { army = c.army, id = list[i].id }) end })
  end,
})

-- One of them. ----------------------------------------------------------------------------------------------------------------------------
UI.page("person", {
  draw = function(data)
    local c, C, col = campaign(), W.campaign, UI.colors
    local p = C.person(c, data.id)
    if not p then return UI.back() end
    local u = unit_of(p)
    UI.frame(p.name:upper(), UI.turn_text(c))
    local w = 384
    UI.panel(UI.L, 84, w, UI.BOTTOM - 84)
    face(c, p, UI.L + 24, 108, 120, 120)
    UI.title(u.name, UI.L + 160, 108, w - 180, 20)
    UI.text(p.n and p.n .. " in all" or p.vehicle and "" or C.rank_name(c, p), UI.L + 160, 140, w - 180, 17, col.label)
    if p.id == c.leader then UI.text("Leads you", UI.L + 160, 166, w - 180, 17, col.on) end
    local y = 246
    y = UI.paragraph(C.state_text(c, p), UI.L + 24, y, w - 48, 17, state_color(p), "left", 44) + 14
    for _, r in ipairs({
      { "Battles", p.battles }, { "Kills", p.kills }, { "Went down", p.downs == 1 and "Once" or p.downs == 2 and "Twice" or p.downs == 0 and "Never" or p.downs .. " times" },
      { "With you since", "Turn " .. p.joined },
    }) do
      UI.row(r[1], r[2], UI.L + 24, y, w - 48, 17)
      y = y + 27
    end
    if p.from then UI.row("Comes from", C.place_name(p.from), UI.L + 24, y, w - 48, 17) y = y + 27 end
    local friend = p.friend and C.person(c, p.friend)
    if friend then UI.row("Friend", friend.name, UI.L + 24, y, w - 48, 17) y = y + 27 end
    if p.led then
      local off = p.state ~= "fit"
      if UI.button("MAKE HIM A " .. C.unit(p.led).name:upper(), UI.L + 24, 532, w - 48, 42, { name = "raise", state = off and "off" or nil, run = function()
        if C.raise(c, p.id) then save() end
      end }) then UI.tip(C.unit(p.led).name, off and "He has to be fit again first." or "He took over when his section lost its leader. He keeps his name and everything he has learned, and leads a section from now on.") end
    end
    local price = C.own(c).prices.heal
    if p.state == "wounded" and not p.growing then
      UI.button(("%s FOR %s"):format(p.vehicle and "REPAIR" or "TREAT", UI.money(c, price):upper()), UI.L + 24, 580, w - 48, 42, { name = "treat", state = not C.can_pay(c, price) and "off" or nil, run = function()
        if C.treat(c, p.id) then save() end
      end })
    end

    local x = UI.L + w + 24
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    UI.title("TRAITS", x + 24, 96, w - 48, 22)
    local about = {}
    for _, id in ipairs(p.traits) do
      local t = W.data("campaign").traits[id]
      if t then about[#about + 1] = { C.trait_name(p, id), t.text } end
    end
    if p.gift then about[#about + 1] = { C.gift(p.gift).name, C.gift(p.gift).text } end
    if p.better then about[#about + 1] = { "Changed", ("This brood is %s than others of its kind."):format(p.better) } end
    if #about == 0 then
      UI.paragraph(C.own(c).traits == false and "Creatures have no traits of their own. What the whole swarm learns counts for all of them." or p.vehicle and "Vehicles stay as they are." or "Nothing out of the ordinary has happened to this soldier yet.", x + 24, 136, w - 48, 17, col.label)
    end
    UI.list(#about, x + 24, 134, w - 44, UI.BOTTOM - 146, 112, function(i, lx, ly, lw)
      UI.title(about[i][1], lx, ly, lw, 19, col.on)
      UI.paragraph(about[i][2], lx, ly + 26, lw, 16, col.label, "left", 86)
    end, { name = "traits" })

    x = x + w + 24
    UI.panel(x, 84, w, UI.BOTTOM - 84)
    UI.title("ABILITIES", x + 24, 96, w - 48, 22)
    local text = W.data("units")[p.unit] and UI.abilities(u) or u.text or ""
    local size = UI.height(text, w - 48, 16) > 270 and 15 or 16
    y = 134
    for line in text:gmatch("[^\n]+") do y = UI.paragraph(line, x + 24, y, w - 48, size, col.label) + 8 end
    y = y + 8
    if not p.n and not p.vehicle and next(C.own(c).kit) then
      y = math.max(y, 456)
      UI.title("EQUIPMENT", x + 24, y, w - 48, 20)
      if p.kit then
        UI.text(kit_of(p.kit).name, x + 24, y + 32, w - 48, 17, col.on)
        UI.paragraph(kit_of(p.kit).text, x + 24, y + 56, w - 48, 15, col.label, "left", UI.BOTTOM - y - 64)
      else UI.text("Nothing special.", x + 24, y + 32, w - 48, 17, col.label) end
      UI.button(W.armies[c.army].hub.kit:upper(), x + 24, UI.BOTTOM - 48, w - 48, 38, { name = "kit", run = function() UI.open("armoury", { army = c.army }) end })
    end
  end,
})

-- The dead. ---------------------------------------------------------------------------------------------------------------------------------
UI.page("wall", {
  draw = function(data)
    local c, C, col = campaign(), W.campaign, UI.colors
    UI.frame(W.armies[c.army].hub.wall:upper())
    if #c.dead == 0 then
      UI.sheet(340, 250, 600, 120)
      UI.text("Nobody has died yet.", 340, 250, 600, 20, col.ink, "center", 120)
      return
    end
    UI.grid(#c.dead, UI.L, 92, 1200, UI.BOTTOM - 92, 585, 82, function(i, x, y, w)
      local d = c.dead[#c.dead + 1 - i]
      UI.sheet(x, y, w, 82)
      local unit = C.unit(d.unit)
      UI.title(d.name, x + 24, y + 11, 225, 20, col.ink)
      UI.text(unit.name, x + 24, y + 52, 225, 15, col.ink)
      UI.paragraph(C.fill("{how}.", { how = d.how or "died" }), x + 254, y + 10, w - 278, 15, col.ink, "right", 38)
      if d.site then UI.text(C.site(d.site).text.name .. ", " .. C.place_name(C.place_of(d.site)), x + 254, y + 52, w - 278, 15, col.ink, "right") end
    end, { name = "names", gap = 10 })
  end,
})
