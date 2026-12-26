-- The briefing for the battle that was picked: what it's about, its three conditions and why they are there, who is waiting,
-- what earlier battles and your sites change in it, and what winning and losing do. The muster comes after it.
--
--   W.ui.open("briefing", { army, offer = "5.2" })
local W = _G.MnB40k
local UI = W.ui

local A_X, A_W = UI.L, 372
local B_X, B_W = 428, 418
local C_X, C_W = 862, UI.R - 862

-- What a mod does, for your side and for the other. n is its number. Those whose number is a share say more or less.
local function share(more, less)
  return function(n)
    local percent = math.floor(math.abs(n - 1) * 100 + .5)
    return percent > 0 and (n >= 1 and more or less):format(percent) or nil
  end
end
local function count(one, many)
  return function(n)
    n = math.floor(math.abs(n) + .5)
    return n == 1 and one or many:format(n)
  end
end
local function either(more, less) return function(n) return n >= 0 and more(n) or less(n) end end
local EFFECTS = {
  allied = {
    morale = share("Your soldiers have %d%% more morale.", "Your soldiers have %d%% less morale."),
    health = share("Your soldiers have %d%% more health.", "Your soldiers have %d%% less health."),
    aim = share("Your soldiers shoot %d%% better.", "Your soldiers shoot %d%% worse."),
    damage = share("Your soldiers do %d%% more damage.", "Your soldiers do %d%% less damage."),
    monster_damage = share("You do %d%% more damage to vehicles and monsters.", "You do %d%% less damage to vehicles and monsters."),
    monster_health = share("Your monsters have %d%% more health.", "Your monsters have %d%% less health."),
    melee = share("Your soldiers do %d%% more damage up close.", "Your soldiers do %d%% less damage up close."),
    cover = share("Cover helps your soldiers %d%% more.", "Cover helps your soldiers %d%% less."),
    fire = share("Fire does %d%% more damage to your side.", "Fire does %d%% less damage to your side."),
    artillery = share("Your artillery does %d%% more damage.", "Your artillery does %d%% less damage."),
    synapse = share("Your synapse reaches %d%% further.", "Your synapse reaches %d%% less far."),
    itch = share("Your mobs get bored %d%% faster.", "Your mobs get bored %d%% more slowly."),
    vehicle_speed = share("Your vehicles are %d%% faster.", "Your vehicles are %d%% slower."),
    vehicle_price = share("Your vehicles cost %d%% more points.", "Your vehicles cost %d%% fewer points."),
    army_share = share("You can bring %d%% more points of troops.", "You can bring %d%% fewer points of troops."),
    detected = share("The enemy sees you from %d%% further away.", "The enemy has to be %d%% closer to see you."),
    hidden = share("The enemy sees you from %d%% further away.", "The enemy has to be %d%% closer to see you."),
    cooldown = share("Your support cards take %d%% longer to come back.", "Your support cards come back %d%% sooner."),
    income = share("This battle pays %d%% more.", "This battle pays %d%% less."), food = share("What you eat here is worth %d%% more.", "What you eat here is worth %d%% less."),
    brave = "None of your soldiers will run away.", unpinned = "None of your soldiers can be pinned.", unit_morale = share("Some of your soldiers have %d%% more morale.", "Some of your soldiers have %d%% less morale."),
    resource = either(count("You start with 1 more to spend on support cards.", "You start with %d more to spend on support cards."), count("You start with 1 less to spend on support cards.", "You start with %d less to spend on support cards.")),
    points = count("You can bring 1 more point of troops.", "You can bring %d more points of troops."), bring = "More troops than you have picked fight on your side.",
    guest = "Somebody comes along who has to be kept alive.", card = count("You can play 1 support card for nothing.", "You can play %d support cards for nothing."),
    card_price = either(count("Your support cards cost 1 more.", "Your support cards cost %d more."), count("Your support cards cost 1 less.", "Your support cards cost %d less.")),
    no_cards = "You have no support cards.", no_artillery = "You have no artillery.", no_air = "You have no aircraft.",
    reserves = either(count("Your reserves arrive 1 second later.", "Your reserves arrive %d seconds later."), count("Your reserves arrive 1 second sooner.", "Your reserves arrive %d seconds sooner.")),
    no_reserves = "Nobody can arrive later: whoever you bring is there from the start.", waves = count("One more wave of reserves comes for you.", "%d more waves of reserves come for you."),
    vehicle = count("You can bring 1 more vehicle or monster.", "You can bring %d more vehicles or monsters."), no_vehicles = "You can't bring vehicles.", no_tanks = "You can't bring any vehicle that is heavier than a light walker.",
    time = either(count("The side that has to hurry has 1 more minute.", "The side that has to hurry has %d more minutes."), count("The side that has to hurry has 1 minute less.", "The side that has to hurry has %d minutes less.")),
    item = function(n) return W.data("kit").equipment[n] and ("You have one %s for nothing."):format(W.data("kit").equipment[n].name) end,
    psychic = share("Psychic powers are %d%% stronger, and hurt more when they go wrong.", "Psychic powers are %d%% weaker."),
    feral = share("Your broods last %d%% longer without synapse.", "Your broods turn feral %d%% sooner."),
    wild = "One of your creatures attacks whatever is closest, friends too.", obeys = "Your boss's mob does exactly what you tell it to.",
    mutinous = "One of your groups and an enemy group may refuse to shoot at each other.", breakdowns = "Your vehicles break down now and then.",
    no_surprise = "Nobody can come up behind you without being seen.", adapted = "The enemy's weapons do 15% less damage to your side.",
    copies = either(count("Copied Voice reaches 1 more group.", "Copied Voice reaches %d more groups."), count("Copied Voice reaches 1 group fewer.", "Copied Voice reaches %d groups fewer.")),
    fakes = share("The enemy takes %d%% longer to see through a false call.", "The enemy sees through a false call %d%% sooner."),
    false_orders = "Once, you can send an enemy group where you want.", shadow = count("You can use the Shadow in the Warp 1 more time.", "You can use the Shadow in the Warp %d more times."),
    vehicle_fire = "Your vehicles have flamethrowers.", yours = "You have a captured weapon in this battle.", spoils = "The best things are marked on the map.", hurry = "Twice as many of yours come, and there is half as much time.",
    guns = "Old siege guns fire at the enemy now and then.",
  },
  axis = {
    morale = share("The enemy has %d%% more morale.", "The enemy has %d%% less morale."), health = share("The enemy has %d%% more health.", "The enemy has %d%% less health."),
    aim = share("The enemy shoots %d%% better.", "The enemy shoots %d%% worse."), damage = share("The enemy does %d%% more damage.", "The enemy does %d%% less damage."),
    monster_damage = share("The enemy does %d%% more damage to vehicles and monsters.", "The enemy does %d%% less damage to vehicles and monsters."),
    monster_health = share("The enemy's monsters have %d%% more health.", "The enemy's monsters have %d%% less health."), melee = share("The enemy does %d%% more damage up close.", "The enemy does %d%% less damage up close."),
    fire = share("Fire does %d%% more damage to the enemy.", "Fire does %d%% less damage to the enemy."), synapse = share("The enemy's synapse reaches %d%% further.", "The enemy's synapse reaches %d%% less far."),
    army_share = share("The enemy brings %d%% more points of troops.", "The enemy brings %d%% fewer points of troops."), points = count("The enemy brings 1 more point of troops.", "The enemy brings %d more points of troops."),
    bring = "More enemies come than usual.", veterans = count("One of the enemies has fought for a long time.", "%d of the enemies have fought for a long time."), no_cards = "The enemy has no support cards.",
    no_artillery = "The enemy has no artillery.", no_air = "The enemy has no aircraft.", no_reserves = "Nobody can arrive later: whoever the enemy brings is there from the start.",
    waves = count("One more wave of reserves comes for the enemy.", "%d more waves of reserves come for the enemy."), no_vehicles = "The enemy can't bring vehicles.",
    detected = share("You see the enemy from %d%% further away.", "You have to be %d%% closer to see the enemy."), hidden = share("You see the enemy from %d%% further away.", "You have to be %d%% closer to see the enemy."),
    resource = either(count("The enemy starts with 1 more to spend on support cards.", "The enemy starts with %d more to spend on support cards."), count("The enemy starts with 1 less to spend on support cards.", "The enemy starts with %d less to spend on support cards.")),
    psychic = share("The enemy's psychic powers are %d%% stronger, and hurt more when they go wrong.", "The enemy's psychic powers are %d%% weaker."), no_tanks = "The enemy can't bring any vehicle that is heavier than a light walker.",
    cooldown = share("The enemy's support cards take %d%% longer to come back.", "The enemy's support cards come back %d%% sooner."),
    vehicle = count("The enemy brings 1 more vehicle.", "The enemy brings %d more vehicles."), adapted = "Your weapons do 15% less damage to the enemy.",
    no_surprise = "The enemy sees whoever comes up behind it.", thief = "Their commander steals something from you within the first minute.", beast = "A huge animal is on the map and attacks everybody.",
    mines = "The site is full of booby traps.", hurry = "Twice as many enemies come, for half the time.", guns = "The enemy's siege guns fire at you now and then.",
    breakdowns = "The enemy's vehicles break down now and then.",
    reserves = either(count("The enemy's reserves arrive 1 second later.", "The enemy's reserves arrive %d seconds later."), count("The enemy's reserves arrive 1 second sooner.", "The enemy's reserves arrive %d seconds sooner.")),
  },
}
EFFECTS.allied.start = function(n)
  return ({
    behind = "Your army starts behind the enemy.", trap = "Half of the enemy comes from behind you.", split = "Your army starts in two halves that are far apart.",
    inside = "Some of your troops are inside already.", choose = "You can choose where your army starts.", half = "Half of your army arrives later.", wrong_end = "You and the enemy start at each other's end of the map.",
  })[n]
end
EFFECTS.axis.start = function(n) return n == "behind" and "Half of the enemy comes from behind you." or nil end
-- A commander remembers what beat him. What it was is in m.n.
EFFECTS.axis.prepared = function(n)
  return ({ line = "The enemy has brought guns against a crowd.", vehicles = "The enemy has brought guns against vehicles.", specialists = "The enemy has brought its best troops.", cards = "Your support cards take half as long again to come back." })[n]
end

--- What the campaign changes in a battle: { text, why } line by line. What a battle doesn't read isn't told either.
local function changes(o)
  local out = {}
  for _, m in ipairs(o.mods) do
    local text = W.campaign_battle.reads(m) and EFFECTS[m.side or "allied"][m.id]
    if type(text) == "function" then text = text(m.n) end
    if text and m.calls and m.id == "cooldown" then text = "Aircraft and supplies are ready again " .. math.floor((1 - m.n) * 100 + .5) .. "% sooner."
    elseif text and m.calls then text = "Your aircraft and artillery cost 1 less." end
    if m.vehicles then text = "The enemy sees your vehicles from further away." end
    if text then out[#out + 1] = { text = text, why = m.text or m.why or "" } end
  end
  return out
end

--- What a defeat costs, beyond the people.
local function if_lost(c, o)
  local C = W.campaign
  local text
  if o.kind == "hub" then text = "Something in your hub is destroyed, and part of your money is taken."
  elseif o.kind == "last" then text = "The war is lost."
  elseif C.is_last(c, o) then text = "This is where the story ends, won or lost."
  elseif o.op then text = "The story goes on, but what comes later is harder."
  elseif C.holds(c, o.site) then text = o.kind == "relief" and "You lose {site}." or "You keep {site}, but you get nothing for the battle."
  elseif o.takes and C.owner(c, o.site) then text = "{enemy} keep {site}."
  elseif o.takes then text = "{enemy} take {site}."
  else text = "You get nothing for it." end
  return C.fill(text, C.offer_names(c, o)) .. (C.own(c).lost_for_good and " Whoever is still lying on the field is lost." or " Whoever is still lying on the field stays there.")
end

local function heading(text, x, y, w) UI.title(text, x, y, w, 20) return y + 32 end

local function decided(o) for _, x in ipairs(o.choice and o.choices or {}) do if x.id == o.choice then return x.name end end end
-- A battle of the written story has more to tell, and no picture of the ground.
local function draw_story(c, o)
  local col = UI.colors
  UI.sheet(A_X, 84, A_W, 384)
  local text, who = UI.story_told(c.army, o.op, "brief")
  -- Whoever briefs you says why, and else the page of the place has said it already.
  local below = UI.height(o.text, A_W - 40, 16)
  local y = UI.paragraph(text or o.why, A_X + 20, 96, A_W - 40, 17, col.ink, "left", 330 - below)
  if who then y = UI.text(who, A_X + 20, y + 2, A_W - 40, 15, col.ink, "right") end
  UI.paragraph(o.text, A_X + 20, y + 12, A_W - 40, 16, col.ink, "left", 446 - y)
  local h = heading("IF YOU WIN", A_X, 474, A_W)
  h = UI.paragraph(o.gain, A_X, h - 4, A_W, 16, col.label, "left", 58)
  h = heading("IF YOU LOSE", A_X, math.max(554, h + 4), A_W)
  UI.paragraph(if_lost(c, o), A_X, h - 4, A_W, 16, col.label, "left", UI.BOTTOM - h + 4)
end
local function draw_about(c, o)
  if o.op then return draw_story(c, o) end
  local col, y = UI.colors, 84
  UI.panel(A_X, y, A_W, 100)
  local map = W.campaign.shown_map(o)
  UI.map_sketch(map, A_X + 12, y + 10, A_W - 24, 80)
  UI.map_names(W.data("maps")[map].name, A_X, y + 104, A_W)
  UI.sheet(A_X, 214, A_W, 196)
  local ty = UI.paragraph(o.why, A_X + 20, 226, A_W - 40, 17, col.ink, "left", 92) + 8
  UI.paragraph(o.text or W.data("battles")[o.type].text, A_X + 20, ty, A_W - 40, 16, col.ink, "left", 400 - ty)
  local h = heading("IF YOU WIN", A_X, 422, A_W)
  h = UI.paragraph(o.gain, A_X, h - 4, A_W, 16, col.label, "left", 82) + 8
  h = heading("IF YOU LOSE", A_X, math.max(h, 522), A_W)
  UI.paragraph(if_lost(c, o), A_X, h - 4, A_W, 16, col.label, "left", UI.BOTTOM - h + 4)
end

--- A condition of the battle as far as it is known: its row of data/, and whether nobody has told you what it is.
local function condition_of(o, i)
  local e, untold = o.conditions[i], false
  for _, other in ipairs(o.conditions) do untold = untold or other.id == "no_briefing" end
  local row = W.data("conditions")[e.id]
  if not untold or e.id == "no_briefing" or o.known[i] then return row, false end
  return { id = "no_briefing", tag = "intel", title = "Nobody knows", slot = row.slot, text = "Something else is going on there, and nobody has told you what." }, true
end
--- What you know of the enemy, line by line: { name, value }.
local function enemy_of(o)
  local out = { { "Size of the battle", o.points .. " points" } }
  if o.commander then out[#out + 1] = { "Led by", W.data("commanders")[o.commander].name } end
  local knows = false
  for _, m in ipairs(o.mods) do knows = knows or m.id == "knows" and m.side ~= "axis" end
  for _, e in ipairs(o.conditions) do knows = knows or e.id == "we_knew" end
  if knows and o.template then out[#out + 1] = { "They bring", W.data("templates")[o.template].name } end
  if o.card then out[#out + 1] = { "They can call in", W.data("cards")[o.card].name } end
  return out
end
--- Who it is that waits: his sign, his name and where he is from. Returns the y below.
local function draw_foe(c, o, x, y, w)
  local col, them = UI.colors, o.versus or c.sides[o.against]
  UI.icon(rawget(_G, "wh_factions_" .. them.army .. "_" .. tostring(them.origin)), x, y, 48, 48)
  UI.text(them.name or W.armies[them.army].name, x + 60, y, w - 60, 18)
  local from = W.data("origins")[them.origin]
  UI.text(them.name and W.armies[them.army].name or from and from.name or "", x + 60, y + 24, w - 60, 16, col.label)
  return y + 58
end
--- The battle in short, for the page where its force is put together.
function UI.battle_about(c, o, x, y, w, h)
  local col = UI.colors
  local map = W.data("maps")[W.campaign.shown_map(o)]
  UI.panel(x, y, w, h)
  local ix, iw, below = x + 18, w - 36, y + h
  y = draw_foe(c, o, ix, y + 14, iw)
  for _, r in ipairs(enemy_of(o)) do
    UI.row(r[1], r[2], ix, y, iw, 16)
    y = y + 24
  end
  UI.map_sketch(map.id, ix, y + 8, iw, 60)
  UI.map_names(map.name, ix, y + 70, iw)
  y = y + 98
  -- What the conditions say, if there is room for all of it. Else their names, and the rest where the mouse is.
  local rows, tall = {}, 0
  for i in ipairs(o.conditions) do
    rows[i] = condition_of(o, i)
    tall = tall + UI.height(rows[i].text, iw, 15) + 29
  end
  local all = tall <= below - y - 6
  for i, row in ipairs(rows) do
    local high = all and UI.height(row.text, iw, 15) + 29 or 27
    if UI.hit(ix, y, iw, high - 2, { name = "condition " .. i }) then UI.tip(row.title, row.text) end
    UI.text(row.title, ix, y, iw, 17, col.on)
    if all then UI.paragraph(row.text, ix, y + 23, iw, 15, col.label) end
    y = y + high
  end
end

local function draw_conditions(data, c, o)
  local C, col = W.campaign, UI.colors
  UI.panel(B_X, 84, B_W, UI.BOTTOM - 84)
  local price = C.own(c).prices.swap
  local tall = math.floor((UI.BOTTOM - 84 - 16) / 3)
  for i, e in ipairs(o.conditions) do
    local y = 94 + (i - 1) * tall
    local row, hidden = condition_of(o, i)
    if hidden then e = { swapped = true, why = "You'll find out when you get there." } end
    local below = UI.condition(row, B_X + 14, y, B_W - 30)
    local room = 94 + i * tall - 8 - below
    local swap = not o.op and not e.swapped
    if room >= 20 then UI.paragraph(e.why or "Nothing that you or the enemy have done is the cause of it.", B_X + 68, below + 4, B_W - (swap and 176 or 86), 15, col.on, "left", room - 4) end
    if swap then
      local off = not C.can_pay(c, price)
      if UI.button("CHANGE", B_X + B_W - 100, y + tall - 42, 86, 30, { name = "change " .. i, state = off and "off" or nil, run = function()
        if C.swap(c, o, i) then W.modes.campaign.save() end
      end }) then UI.tip("Another condition", ("For %s this condition is replaced by another one. You don't know which."):format(UI.money(c, price))) end
    end
    if i < #o.conditions then
      UI.color(col.light)
      love.graphics.rectangle("fill", B_X + 14, y + tall - 6, B_W - 28, 1)
    end
  end
end

-- What can be spent on this battle: something saved, owed or paid for.
local function extras(c)
  local C, out = W.campaign, {}
  for i, m in ipairs(c.saved or {}) do
    out[#out + 1] = { label = "USE WHAT YOU SAVED", tip = m.text or m.why or "", run = function() C.use(c, i) end }
  end
  if c.strike then out[#out + 1] = { label = "CALL THE NAVY", tip = "The Navy owes you a strike from orbit. It's ready in this battle, and costs nothing.", run = function() C.call_strike(c) end } end
  if (c.favours or 0) > 0 then out[#out + 1] = { label = "ASK FOR A FAVOUR", tip = "Command owes you a favour, and sends you a support card that costs nothing in this battle.", run = function() C.call_favour(c) end } end
  out[#out + 1] = {
    label = W.armies[c.army].creatures and "ONE MORE MONSTER" or "ONE MORE VEHICLE", tip = ("For %s you can bring one more vehicle or monster to this battle than usual."):format(UI.money(c, C.EXTRA_VEHICLE)), off = not C.can_pay(c, C.EXTRA_VEHICLE),
    run = function() C.one_more(c) end,
  }
  return out
end

local function draw_enemy(c, o)
  local C, col = W.campaign, UI.colors
  local y = draw_foe(c, o, C_X, heading("WHO IS WAITING", C_X, 80, C_W), C_W)
  for _, r in ipairs(enemy_of(o)) do
    UI.row(r[1], r[2], C_X, y, C_W, 16)
    y = y + 24
  end
  y = heading("WHAT ELSE COUNTS", C_X, y + 8, C_W)
  local list, extra = changes(o), extras(c)
  -- The last battle is made of everything that came before it.
  if C.is_last(c, o) then
    for i, l in ipairs(C.last_battle(c)) do table.insert(list, i, { text = l.text, why = l.why or "" }) end
  end
  local bottom = UI.BOTTOM - math.ceil(#extra / 2) * 44
  if #list == 0 then UI.paragraph("Nothing you hold and nothing that has happened changes this battle.", C_X, y - 4, C_W, 16, col.label) end
  UI.list(#list, C_X, y - 4, C_W, bottom - y - 4, 66, function(i, x, ry, w)
    local below = UI.paragraph(list[i].text, x, ry, w, 16, nil, "left", 40)
    UI.text(list[i].why, x, below + 2, w, 15, col.label)
  end, { name = "changes", gap = 6 })
  for i, e in ipairs(extra) do
    local w = (C_W - 8) / 2
    if UI.button(e.label, C_X + (i - 1) % 2 * (w + 8), bottom + 8 + math.floor((i - 1) / 2) * 44, w, 36, { name = "extra " .. i, state = e.off and "off" or nil, run = function()
      e.run()
      W.modes.campaign.save()
    end }) then UI.tip("For this battle", e.tip) end
  end
end

UI.page("briefing", {
  draw = function(data)
    local c = W.modes.campaign.current()
    local o = W.campaign.offer(c, data.offer)
    if not o then return UI.back() end
    UI.frame((o.name or W.data("battles")[o.type].name):upper(), W.campaign.site(o.site).text.name .. ", " .. W.campaign.place_name(o.place))
    draw_about(c, o)
    draw_conditions(data, c, o)
    draw_enemy(c, o)
    UI.text(UI.money(c), 160, 676, 200, 17, UI.colors.label)
    if data.said then UI.paragraph(data.said, 370, 667, 390, 15, UI.colors.label, "left", 42)
    elseif decided(o) then UI.text("You have decided: " .. decided(o), 370, 676, 390, 17, UI.colors.on) end
    if UI.button("COPY CODE", 780, 668, 200, 42, { run = function() data.said = W.modes.skirmish.share(W.campaign.spec(c, o)) end }) then
      UI.tip("Copy code", "A short text with this battle in it. On the Skirmish page you can paste it and try the battle another way, without your campaign. Characters, equipment and what the campaign changes in the battle stay behind.")
    end
    UI.button(o.choices and o.choices[2] and not o.choice and "DECIDE" or "MUSTER", UI.R - 240, 666, 240, 46, { state = "main", run = function() W.modes.campaign.muster(o) end })
  end,
})
