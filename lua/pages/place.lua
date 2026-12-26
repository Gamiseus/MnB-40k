-- A place of the war: its six sites on the left, and on the right the one that was picked, with what it gives, who holds it, what
-- can be done there and the battles there are. And the page on which people are left behind to hold a site.
--
--   W.ui.open("place", { army, place = "vesper_ix", site = "relay_hill", offer = "5.2" })     site and offer may be left out
local W = _G.MnB40k
local UI = W.ui

local LEFT_W, RIGHT = 500, 556
local RIGHT_W = UI.R - RIGHT
local STATES = { [0] = "Whole", "Damaged", "Burnt out", "In ruins" }

local function held_since(c, s)
  if s.since < 1 then return "Since before the war began" end
  return s.since == c.turn and "Since this turn" or "Since turn " .. s.since
end
-- An enemy's strength is a guess, and your own is a number.
local function strength(c, id)
  local C, s = W.campaign, c.sites[id]
  if not s.owner then return "Nobody is there" end
  if s.owner == "you" then return ("%d points of troops"):format(C.garrison(c, id)) end
  local share = s.garrison / C.full_garrison(c)
  return share < .5 and "Weakly held" or share < 1 and "Held" or "Strongly held"
end
-- What an enemy is going to do there: this turn, or the next one if somebody is listening for you.
local function coming(c, id)
  local now, after = W.campaign.seen_plans(c)
  for _, p in ipairs(now) do if p.site == id then return p, false end end
  for _, p in ipairs(after or {}) do if p.site == id and W.campaign.owner(c, id) ~= p.side then return p, true end end
end
local function offers_at(c, id)
  local out = {}
  for _, o in ipairs(c.offers) do if o.site == id then out[#out + 1] = o end end
  return out
end
-- How many of yours have died there, and the names of the last of them.
local function dead_at(c, id)
  local n, names = 0, {}
  for i = #c.dead, 1, -1 do
    local d = c.dead[i]
    if d.site == id then
      n = n + (d.n or 1)
      if #names < 12 then names[#names + 1] = d.name end
    end
  end
  return n, table.concat(names, ", ")
end

-- What some sites let their owner do. show(c): when. run(c), and tip: what it does.
local function toggle(site, key, off, on, tip_off, tip_on, call)
  return {
    show = function(c, id) return id == site and W.campaign.holds(c, site) end,
    label = function(c) return c[key] and on or off end, tip = function(c) return c[key] and tip_on or tip_off end,
    run = function(c) W.campaign[call](c, c[key] ~= nil) end,
  }
end
local SPECIAL = {
  toggle("flare_field", "flares_off", "TURN THE FLARES OFF", "LIGHT THE FLARES", "Battles on Gant's Furnace are fought in the dark until you light them again.", "Battles on Gant's Furnace are fought by daylight again.", "flares"),
  toggle("widows_light", "light_out", "TURN THE LIGHT OFF", "LIGHT THE BEACON", "Nobody gets reinforcements while it's off, and that includes you.", "Everybody gets reinforcements again.", "light"),
  {
    show = function(c, id) return id == "pit_chapel" and W.campaign.holds(c, id) and c.sites[id].tunnels ~= "shut" end,
    label = function() return "CLOSE THE CRYPTS" end, tip = function() return "Nobody can attack any site on Saint Orlan's Rest from below after that." end,
    run = function(c) W.campaign.close_crypts(c) end,
  },
  {
    show = function(c, id)
      return id ~= "the_dykes" and W.campaign.place_of(id) == "harrows_tithe" and W.campaign.holds(c, "the_dykes") and W.campaign.gives(c, "the_dykes") and not c.sites[id].flooded
    end,
    label = function() return "FLOOD IT" end, tip = function() return "You open the dykes. Half of the troops there are lost, and battles there are fought in water." end,
    run = function(c, id) W.campaign.flood(c, id) end,
  },
}

local function draw_sites(data, c)
  local C, col = W.campaign, UI.colors
  local p = W.data("places")[data.place]
  UI.sheet(UI.L, 84, LEFT_W, 216)
  UI.paragraph(p.text, UI.L + 20, 96, LEFT_W - 36, 16, col.ink, "left", 194)
  UI.list(#data.sites, UI.L, 308, LEFT_W, UI.BOTTOM - 308, 50, function(i, x, y, w, h, hot)
    local id = data.sites[i]
    local s, plan = c.sites[id], coming(c, id)
    local on = id == data.site
    UI.box(x, y, w, h, on and "on" or hot and "hot" or nil)
    UI.owner(s.owner, x + 12, y + 19, 14)
    if s.owner then UI.side_icon(c, s.owner, x + 34, y + 6, 38) end
    UI.text(C.site(id).text.name, x + 82, y + 4, 210, 18, on and col.on or col.text)
    UI.text(UI.side_name(c, s.owner), x + 82, y + 28, 210, 15, col.label)
    local n = #offers_at(c, id)
    if plan and s.owner == "you" then
      UI.warning(x + w - 32, y + 16, 20)
      UI.text("Under attack", x + 292, y + 5, w - 336, 15, col.bad, "right")
    end
    if n > 0 then UI.text(n == 1 and "1 battle" or n .. " battles", x + 292, y + 28, w - 336, 15, col.on, "right") end
  end, { name = "sites", gap = 6, run = function(i) data.site, data.nr = data.sites[i], 1 end })
end

-- A battle that can be picked: everything about it that is known now.
local function draw_offer(data, c, o, x, y, w)
  local C, K, col = W.campaign, W.modes.campaign, UI.colors
  UI.panel(x, y, w, UI.BOTTOM - y)
  local taken = K.taken()
  UI.title(o.name or W.data("battles")[o.type].name, x + 20, y + 10, w - 170, 22)
  UI.text(o.points .. " points", x + w - 150, y + 14, 130, 17, col.label, "right")
  local against = o.against and UI.side_name(c, o.against) or o.versus and (o.versus.name or W.data("origins")[o.versus.origin].name)
  -- What it is about gets the room that the lines below it leave.
  local function needs(text) return math.max(26, UI.height(text, w - 216, 15) + 6) end
  local rows = against and 1 or 0
  for i in ipairs(o.conditions) do rows = rows + (o.known[i] and 1 or 0) end
  local ty = UI.paragraph(o.why, x + 20, y + 44, w - 40, 16, nil, "left", UI.BOTTOM - 62 - y - 44 - rows * 24 - needs(o.gain) - needs(o.leave) - 8) + 2
  ty = math.max(ty, y + 86)
  if against then
    UI.row("Against", o.commander and against .. ", led by " .. W.data("commanders")[o.commander].name or against, x + 20, ty, w - 40, 16)
    ty = ty + 24
  end
  for i, e in ipairs(o.conditions) do
    if o.known[i] then
      UI.row("You know one of its conditions", W.data("conditions")[e.id].title, x + 20, ty, w - 40, 16)
      ty = ty + 24
    end
  end
  -- The rest of it above the button, however long the first lines are.
  for i, part in ipairs({ { "If you win", o.gain }, { "If you stay away", o.leave } }) do
    UI.text(part[1], x + 20, ty + 4, 160, 16, col.on)
    local below = UI.paragraph(part[2], x + 196, ty + 4, w - 216, 16, col.label, "left", UI.BOTTOM - 62 - ty - 4 - (i == 1 and needs(o.leave) or 0))
    ty = math.max(ty + 26, below + 2)
  end
  local other = taken and taken.id ~= o.id
  if other then UI.text("You have picked another battle this turn.", x + 20, UI.BOTTOM - 50, w - 40, 16, col.dim)
  else
    UI.text(taken and "You have picked this battle." or "After the briefing you can't pick another one this turn.", x + 20, UI.BOTTOM - 48, w - 260, 15, col.label, "left", 40)
    UI.button("BRIEFING", x + w - 220, UI.BOTTOM - 52, 200, 42, { state = "main", run = function() K.take(o) end })
  end
end

local function draw_site(data, c)
  local C, col, id = W.campaign, UI.colors, data.site
  local s, info = c.sites[id], C.site(id)
  local x, w = RIGHT, RIGHT_W
  UI.title(info.text.name, x, 80, w, 26)
  -- With a battle below them they don't grow with the player's size of text, or it would have no room.
  local offers = offers_at(c, id)
  local function most(text, tall) return offers[1] and math.min(tall, UI.height(text, w, 16)) or tall end
  local y = UI.paragraph(info.text.text, x, 114, w, 16, col.label, "left", most(info.text.text, 58)) + 4
  y = UI.paragraph(info.text.gives, x, y, w, 16, nil, "left", most(info.text.gives, 82)) + 8
  local plan, later = coming(c, id)
  if plan then
    local text = later and "{enemy} are going to attack it next turn." or "{enemy} are attacking it this turn."
    UI.warning(x, y, 18)
    UI.text(C.fill(text, { enemy = C.called(c, plan.side) }), x + 28, y - 1, w - 28, 16, col.bad)
    y = y + 26
  end
  local half = (w - 30) / 2
  local dead, names = dead_at(c, id)
  local rows = {
    { "Held by", UI.side_name(c, s.owner) }, { "Troops", strength(c, id) },
    { "State", s.fortified and s.owner == "you" and STATES[s.damage] .. ", dug in" or STATES[s.damage] }, { "Your dead here", dead == 0 and "Nobody" or dead },
  }
  for i, r in ipairs(rows) do UI.row(r[1], r[2], x + (i - 1) % 2 * (half + 30), y + math.floor((i - 1) / 2) * 24, half, 16) end
  if dead > 0 and UI.hit(x + half + 30, y + 24, half, 22, { name = "dead" }) then UI.tip("Your dead here", names .. (dead > 12 and " and others." or ".")) end
  y = y + 52
  if s.owner and s.owner ~= "you" or s.owner == "you" and s.since > 0 then UI.text(held_since(c, s), x, y, half, 15, col.dim) y = y + 24 end

  -- What can be done here now.
  local bx, bw, any = x, (w - 24) / 4, false
  local function button(label, tip, run, off)
    if UI.button(label, bx, y, bw, 36, { state = off and "off" or nil, run = function()
      run()
      W.modes.campaign.save()
    end }) then UI.tip(label:sub(1, 1) .. label:sub(2):lower(), tip) end
    bx, any = bx + bw + 8, true
  end
  if s.owner == "you" then
    local price = C.fortify_price(c)
    if not s.fortified then button("DIG IN", ("Trenches and walls make every soldier here harder to beat, and 50 points of troops come along. It costs %s."):format(UI.money(c, price)), function() C.fortify(c, id) end, not C.can_pay(c, price)) end
    button("LEAVE PEOPLE", "People you leave here help to hold it. They can't come to your battles until you call them back.", function() UI.open("garrison", { army = c.army, site = id }) end)
    if C.guard_points(c, id) > 0 then button("CALL BACK", "Everybody you left here comes back to you.", function() C.recall(c, id) end) end
  end
  for _, e in ipairs(SPECIAL) do if e.show(c, id) then button(e.label(c), e.tip(c), function() e.run(c, id) end) end end
  if any then y = y + 46 end

  if #offers == 0 then
    UI.text("There is no battle here this turn.", x, y + 6, w, 17, col.dim)
    return
  end
  data.nr = math.min(data.nr, #offers)
  if #offers > 1 then
    local names = {}
    for i, o in ipairs(offers) do names[i] = UI.KINDS[o.kind] end
    y = UI.tabs(names, data.nr, x, y, w, function(i) data.nr = i end)
  end
  draw_offer(data, c, offers[data.nr], x, y, w)
end

UI.page("place", {
  enter = function(data)
    local c = W.modes.campaign.current()
    data.sites, data.nr = {}, 1
    for _, s in pairs(W.data("places")[data.place].sites) do data.sites[s.nr] = s.id end
    -- The site that was asked for, or else one with a battle.
    for _, id in ipairs(data.sites) do if not data.site and #offers_at(c, id) > 0 then data.site = id end end
    data.site = data.site or data.sites[1]
    for i, o in ipairs(offers_at(c, data.site)) do if o.id == data.offer then data.nr = i end end
  end,
  wheel = function(dy) if dy < 0 then UI.back() end end,
  draw = function(data)
    local c = W.modes.campaign.current()
    UI.frame(W.campaign.place_name(data.place):upper(), UI.turn_text(c))
    draw_sites(data, c)
    draw_site(data, c)
    UI.war_buttons(c)
  end,
})

-- Leaving people behind. ----------------------------------------------------------------------------------------------------------------
UI.page("garrison", {
  enter = function(data)
    local c = W.modes.campaign.current()
    data.list, data.stay = {}, {}
    for _, p in ipairs(c.people) do
      if p.at == data.site or W.campaign.is_fit(c, p) and not p.character then data.list[#data.list + 1] = p end
      if p.at == data.site then data.stay[p.id] = true end
    end
  end,
  draw = function(data)
    local c, C, col = W.modes.campaign.current(), W.campaign, UI.colors
    UI.frame("WHO STAYS", C.site(data.site).text.name)
    local points, all = 0, 0
    for _, p in ipairs(data.list) do
      local n = (C.unit(p.unit).cost or 45) * (p.n or 1)
      all = all + n
      if data.stay[p.id] then points = points + n end
    end
    UI.paragraph("Whoever you leave behind fights here when the site is attacked, and can't come to your battles until you call him back.", UI.L, 84, 800, 17, col.label, "left", 44)
    UI.text(("%d points stay, and %d can come with you."):format(points, all - points), UI.L + 800, 84, 400, 17, nil, "right", 44)
    if #data.list == 0 then UI.text("Nobody is fit enough to stay.", UI.L, 150, 600, 17, col.dim) end
    UI.grid(#data.list, UI.L, 138, 1200, UI.BOTTOM - 138, 387, 50, function(i, x, y, w, h, hot)
      local p, on = data.list[i], data.stay[data.list[i].id]
      UI.box(x, y, w, h, on and "on" or hot and "hot" or nil)
      UI.badge(C.unit(p.unit), x + 6, y + 6, 38)
      UI.text(p.name, x + 54, y + 4, 230, 17, on and col.on or col.text)
      UI.text(p.n and p.n .. " in all" or C.unit(p.unit).name, x + 54, y + 27, 230, 15, col.label)
      UI.text(on and "Stays" or "Comes along", x + w - 122, y, 110, 15, on and col.on or col.label, "right", h)
    end, { name = "people", gap = 8, run = function(i)
      local id = data.list[i].id
      data.stay[id] = not data.stay[id] or nil
    end })
    UI.button("DONE", UI.R - 240, 666, 240, 46, { run = function()
      C.recall(c, data.site)
      local ids = {}
      for id in pairs(data.stay) do ids[#ids + 1] = id end
      table.sort(ids)
      C.leave(c, data.site, ids)
      W.modes.campaign.save()
      UI.back()
    end })
  end,
})
