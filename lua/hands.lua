-- The player's hands on his groups: choosing them, orders with the mouse and the number keys, and the row at the bottom left.
-- All of it goes through QM.Hud. The machine never comes here: it calls W.groups itself.
local W = MnB40k
local A, G = W.army, W.groups
local H = {}
local OWNER = "mud_and_blood_40000"
local atan2, cos, floor, max, min, pi, sin, sqrt = math.atan2, math.cos, math.floor, math.max, math.min, math.pi, math.sin, math.sqrt

local MOST = 12                                             -- portraits
local KEYS = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=" }
local WIDE, HIGH, SPACE, LEFT, TOP = 72, 56, 6, 10, 622      -- a portrait, what is between two, and where the row begins
local FAR = 0.6                                             -- zoomed out this far, groups get a marker
local SKILLS = LEFT + 6 * (96 + SPACE)                      -- where the row of skills begins
local TWICE = 0.35                                          -- seconds between the two clicks of a double click
local COLOURS = W.colours
local ZOOM = { min = 0.25, max = 2 }                        -- the map's edges stop it before that on most maps
local SHAPE_NAMES = { line = "Line", column = "Column", wedge = "Wedge", loose = "Loose", square = "Square" }
local FIRE_NAMES = { will = "At will", hold = "Hold", command = "On command" }

local Panel = require(OWNER .. "/modes/panel")

local chosen, one = {}, nil          -- ids of the groups he has selected, and of the soldier he has taken over and selected
local last, last_at = nil, -1        -- what he clicked before, and when
local drag                           -- the line he is drawing
local shown = {}                     -- the skills on the buttons
local fresh = false                  -- nobody has been selected yet
local menu_at = -1                   -- when a menu over the row was last asked for its buttons
local pointed                        -- { id, at }: the one he points at, if it reaches everybody round somebody
local markers = {}                   -- { group, x, y } on the screen
local marks = {}                     -- by group: where its people will stand

local function shown_here() return W.side("allied") ~= nil end
local function here() return shown_here() and not W.watching end                     -- he commands somebody
local function shift() return love.keyboard.isDown("lshift", "rshift") end
local function twice(what)
  local now = love.timer.getTime()
  local yes = last == what and now - last_at < TWICE
  last, last_at = what, now
  return yes
end

--- The groups he has selected.
function H.selected()
  local out = {}
  for _, id in ipairs(chosen) do
    local g = G.get(id)
    if g then out[#out + 1] = g end
  end
  return out
end
--- The soldier he has taken over, while he is selected.
function H.soldier()
  local s = one and A.by_id(one)
  local g = s and G.of(s)
  if g and g.taken == one and A.fit(s) then return s end
end
--- Selects a group, or with more = true puts it to the others, or takes it away again.
function H.select(g, more)
  one = nil
  if not more then chosen = { g.id } return end
  for i, id in ipairs(chosen) do if id == g.id then table.remove(chosen, i) return end end
  chosen[#chosen + 1] = g.id
end

-- The groups that have a portrait, and those there is no room for: they share the last place. A big hand of cards needs room as well.
local function portraits()
  local all, rest = G.all("allied"), {}
  for i = #all, 1, -1 do if all[i].third then table.remove(all, i) end end      -- an army that only stands beside his
  local most = #W.cards.hand("allied") > 6 and MOST - 2 or MOST
  if #all > most then for i = #all, most, -1 do table.insert(rest, 1, table.remove(all, i)) end end
  return all, rest
end
local function look_at(g)
  local x, y = G.centre(g)
  if x then QM.Camera.look(x, y) end
end
-- On a portrait, or its key. While one of the group's people is in hand, it hands him back.
local function pick(g)
  local s = H.soldier()
  if s and G.of(s) == g then G.back(s) end
  if #chosen > 0 and chosen[1] ~= g.id then W.hints.done("choose") end
  H.select(g, shift())
end
-- The last place: the next of those without a portrait.
local function pick_rest(rest)
  local at = 0
  for i, g in ipairs(rest) do if g.id == chosen[1] then at = i end end
  local g = rest[at % #rest + 1]
  pick(g)
  look_at(g)
end

-- Orders. ---------------------------------------------------------------------------------------------------------------
-- A group he has led once is his: the commander the machine plays beside him leaves it alone.
local function order(g, o)
  g.hand = true
  return G.order(g, o)
end
-- The selected groups in their order along a direction, so that their ways don't cross.
local function sorted(dx, dy)
  local list = {}
  for _, g in ipairs(H.selected()) do
    local x, y = G.centre(g)
    if x then list[#list + 1] = { g = g, at = x * dx + y * dy, n = #G.men(g) } end
  end
  table.sort(list, function(a, b) return a.at < b.at end)
  return list
end
local function send(x, y, how)
  local s = H.soldier()
  if s then return G.send(s, x, y) end
  local cx, cy, n = 0, 0, 0
  for _, g in ipairs(H.selected()) do
    local gx, gy = G.centre(g)
    if gx then cx, cy, n = cx + gx, cy + gy, n + 1 end
  end
  if n == 0 then return end
  local a = atan2(y - cy / n, x - cx / n) + pi / 2
  local list, wide = sorted(cos(a), sin(a)), 0
  for _, e in ipairs(list) do wide = wide + e.n * 45 + 30 end
  local at = -wide / 2
  for _, e in ipairs(list) do
    local own = e.n * 45 + 30
    local off = n > 1 and at + own / 2 or 0
    at = at + own
    order(e.g, { x = x + cos(a) * off, y = y + sin(a) * off, fall_back = how == "fall_back" })
  end
end
-- Each group gets its share of the line.
local function parts(l)
  local dx, dy = l.x - l.x0, l.y - l.y0
  local list, all, out, at = sorted(dx, dy), 0, {}, 0
  for _, e in ipairs(list) do all = all + e.n end
  for _, e in ipairs(list) do
    local from, to = at / all, (at + e.n) / all
    if #list > 1 then to = to - 0.04 end
    out[#out + 1] = { g = e.g, line = { l.x0 + dx * from, l.y0 + dy * from, l.x0 + dx * to, l.y0 + dy * to } }
    at = at + e.n
  end
  return out
end
local function face(x, y)
  for _, g in ipairs(H.selected()) do
    local cx, cy = G.centre(g)
    if g.order then cx, cy = g.order.x, g.order.y end
    if cx then order(g, { x = cx, y = cy, face = math.deg(atan2(y - cy, x - cx)) }) end
  end
end

local function visible(e) return e.dead ~= 1 and e.health > 0 and e.x < 10000 and (e.faction == "allied" or e.flagged > 0) end
-- Whom he clicked on: a group of his own by its marker, or a soldier or vehicle.
local function under(x, y)
  local sx, sy = QM.Camera.to_screen(x, y)
  for _, m in ipairs(markers) do
    if m.g.side == "allied" and (m.x - sx) ^ 2 + (m.y - sy) ^ 2 < 24 ^ 2 then return nil, m.g end
  end
  local reach = max(18, 14 / QM.Camera.zoom())
  local best, near
  A.near(x, y, reach, function(s, d) if visible(s) and (s.faction == "axis" or G.of(s)) and (not near or d < near) then best, near = s, d end end)
  for _, v in ipairs(player.deployedVehicles) do
    local d = sqrt((v.x - x) ^ 2 + (v.y - y) ^ 2)
    if d < max(45, reach) and not best and visible(v) and (v.faction == "axis" or v.wh and G.of(v)) then best = v end
  end
  local g = best and best.wh and best.faction == "allied" and G.of(best) or nil
  if g and g.third then return nil end
  return best, g
end

-- A click on something of his own with seats sends the groups he has selected into it.
local function board(g)
  if g.kind ~= "vehicle" or H.soldier() then return false end
  local v, done = G.men(g)[1], false
  for _, own in ipairs(v and H.selected() or {}) do if own ~= g and W.vehicles.load(v, own) then done = true end end
  return done
end

local function click(what)
  if not here() then return false end
  if what.button == 2 then
    face(what.x, what.y)
    return true
  end
  local e, g = under(what.x, what.y)
  if g and board(g) then return true end
  if g then
    local again = twice(e or g)
    if again and e and g.taken ~= e.id and G.take(e) then chosen, one = { g.id }, e.id
    elseif e and g.taken == e.id and not again then
      chosen, one = { g.id }, e.id
    else pick(g) end
  elseif e then
    local s = H.soldier()
    if s then QM.AI.target(s, e) else for _, own in ipairs(H.selected()) do order(own, { attack = e }) end end
  else
    if chosen[1] then W.hints.done("send") end
    send(what.x, what.y)
  end
  return true
end
local function dragged(what)
  if not here() then return false end
  if what.button == 2 and chosen[1] then W.hints.done("line") end
  if what.button == 2 then for _, p in ipairs(parts(what)) do order(p.g, { line = p.line }) end end
  return true
end
local function dragging(what)
  if not here() then return false end
  if what.button == 2 then drag = { x0 = what.x0, y0 = what.y0, x = what.x, y = what.y } end
  return true
end

-- The row. --------------------------------------------------------------------------------------------------------------
local faces = {}
-- Somebody in the size of a portrait. His own picture has empty room round him.
-- In its corners are the group's key and the badge of what most of them are.
local function picture(leader, troop, press)
  local wh = leader.wh
  local unit = W.units[wh.unit]
  local badge = troop and _G["wh_badges_" .. tostring(wh.army) .. "_" .. troop]
  local key = tostring(wh.unit) .. ":" .. tostring(wh.origin) .. ":" .. tostring(badge and troop) .. ":" .. press
  if faces[key] then return faces[key] end
  local image
  if unit then image = W.ui.figure(unit, wh.origin)
  elseif wh.unit then image = W.looks.vehicle(wh.army, wh.unit, wh.origin).images.Body end
  if not image then return nil end
  local w, h = image:getDimensions()
  local k = unit and 1 or min(1, WIDE / w, HIGH / h)
  local canvas = love.graphics.newCanvas(WIDE - 4, HIGH - 4)
  love.graphics.push("all")
  love.graphics.reset()
  love.graphics.setCanvas(canvas)
  love.graphics.draw(image, floor((WIDE - 4 - w * k) / 2), floor((HIGH - 4 - h * k) / 2), 0, k, k)
  if badge then
    love.graphics.setColor(0.05, 0.05, 0.06, 0.8)
    love.graphics.rectangle("fill", 0, HIGH - 26, 22, 22)
    W.ui.icon(badge, 1, HIGH - 25, 20, 20)
  end
  love.graphics.setFont(QM.UI.font(15))
  love.graphics.setColor(0, 0, 0)
  love.graphics.print(press, 4, 1)
  love.graphics.setColor(0.9, 0.9, 0.85)
  love.graphics.print(press, 3, 0)
  love.graphics.pop()
  faces[key] = canvas
  return canvas
end

-- What is going on with a group, in a word or two, and whether he should look.
local function state(g, men)
  if W.vehicles.riding(g) then return "Riding" end
  if g.fallen then return "Leader hit", true end
  if not g.leader then return "No leader", true end
  local pinned = 0
  for _, s in ipairs(men) do if s.pinned == 1 then pinned = pinned + 1 end end
  if pinned * 2 >= #men and pinned > 0 then return "Pinned", true end
  local c = G.control(g)
  if c.count_text then
    local text, warning = c.count_text(g)
    if text then return text, warning end
  end
  if g.halves then return "Falling back" end
  if g.taken then return "One by hand" end
  if g.fire ~= "will" and c.drill then return g.fire == "hold" and "Holding fire" or "On command" end
  if g.march then return "Moving" end
  return ""
end

local items = {}
local function item_of(g, i)
  local men = G.men(g)
  local item = items[i] or {}
  items[i] = item
  local now, full = 0, 0
  for _, s in ipairs(men) do now, full = now + s.health, full + s.maxHealth end
  if full == 0 then
    for _, id in ipairs(g.members) do
      local s = A.by_id(id)
      if s and s.wh.ride then now, full = now + s.wh.ride.health, full + s.maxHealth end
    end
  end
  local leader = g.leader and A.by_id(g.leader) or men[1] or A.by_id(g.members[1])        -- the last: when all of them lie wounded
  local troop = men[2] and men[2].wh and W.units[men[2].wh.unit]
  if leader and leader.wh then item.image = picture(leader, troop and troop.id or leader.wh.unit, W.hints.key(OWNER .. "_group_" .. i) or "") end
  item.group, item.number, item.health = g, #g.members > 1 and #g.members or nil, full > 0 and now / full or 0
  item.state, item.warning = state(g, men)
  local unit = leader and leader.wh and (W.units[leader.wh.unit] or W.data("vehicles")[leader.wh.unit])
  -- He sees the leader. What the others are stands under it.
  unit = troop or unit
  item.kind = unit and unit.name or ""
  item.name, item.text = g.name or unit and unit.name or "", (unit and unit.name .. ". " or "") .. "Click to select, twice to see it. Shift for more than one."
  -- One that the player doesn't know yet is a number to him.
  if g.unknown then item.image, item.name, item.text, item.number, item.state = nil, "Group " .. g.unknown, "You find out who they are when they see the enemy.", nil, "" item.kind = item.name end
  item.selected = false
  for _, id in ipairs(chosen) do if id == g.id then item.selected = true end end
  return item
end

local texts
-- What the design says of a skill.
local function told(id)
  if not texts then
    texts = {}
    local function read(unit) for _, skill in ipairs(unit and unit.skills or {}) do texts[skill.id] = texts[skill.id] or skill end end
    for _, unit in pairs(W.units) do read(unit) end
    for id in pairs(W.data("vehicles")) do read(W.units[id]) end          -- the monsters
  end
  return texts[id] or A.skill(id)          -- a skill that no unit's table has brings its own name and text
end
local AIMS = { ground = { "spot" }, enemy = { "soldier", "axis" }, friend = { "soldier", "allied" }, vehicle = { "vehicle", "any" } }
local function who() return H.soldier() or H.selected()[1] end
local function slot(i) return OWNER .. ":skill" .. i end
-- Who can reach the spot, for the circle round them while he aims.
local function ready_for(id)
  local w, out = who(), {}
  for _, s in ipairs(w and (w.members and G.men(w) or { w }) or {}) do if A.ready(s, id) then out[#out + 1] = s end end
  return out
end
local function set_slot(i, id)
  local def, said = A.skill(id), told(id)
  local aim = AIMS[def.aim]
  local army = who().members and A.of(G.men(who())[1]) or A.of(who())
  QM.Hud.button(slot(i), {
    icon_image = _G["wh_skills_" .. army .. "_" .. id] or false, label = not _G["wh_skills_" .. army .. "_" .. id] and said.name or false,
    name = said.name, text = said.text, cooldown = def.cooldown or 0,
    -- Asked while he points at the button. The circle on the ground is drawn from the same.
    rows = def.reach and function()
      pointed = { id = id, at = love.timer.getTime() }
      local by = ready_for(id)[1]
      return by and { { "Reaches", def.reach(by) .. " pixels" } } or {}
    end or false,
    target = aim and { kind = aim[1], side = aim[2], reach = def.range, from = function() return ready_for(id) end } or false,
    on_click = function(t)
      local w = who()
      W.hints.done("skill")
      return w ~= nil and G.use(w, id, t and t.x, t and t.y, t and (t.soldier or t.vehicle))
    end,
  })
end

-- Twenty times a second, after the buttons have been asked.
local function row()
  local w = who()
  local list = w and G.skills(w) or {}
  for i, b in ipairs(list) do if not (shown[i] and shown[i].id == b.id) then set_slot(i, b.id) end end
  shown = list
  local all, rest = portraits()
  if fresh and all[1] then
    fresh = false
    if not chosen[1] then chosen = { all[1].id } end
  end
  for i, g in ipairs(all) do item_of(g, i) end
  local n = #all
  if rest[1] then
    n = n + 1
    local item = { rest = rest, name = "+" .. #rest, text = "These groups have no portrait. Each click selects the next one and shows where it is.", kind = "More groups", selected = false }
    for _, g in ipairs(rest) do
      if g.fallen then item.warning = true end
      for _, id in ipairs(chosen) do if id == g.id then item.selected = true end end
    end
    items[n] = item
  end
  for i = #items, n + 1, -1 do items[i] = nil end
  return items
end
--- How many buttons for skills he sees.
function H.skills() return #shown end

local function drilled()
  for _, g in ipairs(H.selected()) do if G.control(g).drill then return true end end
  return false
end
local function each(fn) for _, g in ipairs(H.selected()) do if G.control(g).drill then fn(g) end end end

local function button(id, t)
  t.row = t.row or not t.menu and "orders" or nil
  if t.menu then
    -- The buttons of an open menu have the number keys, and the groups wait.
    t.key = tostring(t.order)
    t.shown_if = function() menu_at = love.timer.getTime() return here() end
  else
    local also = t.shown_if
    t.shown_if = function() return here() and not H.soldier() and drilled() and (not also or also()) end
  end
  QM.Hud.button(OWNER .. ":" .. id, t)
end
-- The one group that can be split, and the groups that can be joined: the first, and the others.
local function splits()
  local g = H.selected()
  if #g ~= 1 or g[1].kind == "vehicle" or not G.control(g[1]).drill or #G.men(g[1]) < 4 then return nil end
  return g[1]
end
local function joins()
  local list = H.selected()
  if #list < 2 then return nil end
  -- One on his own goes to the others, whoever was selected first.
  for i, g in ipairs(list) do
    local fits = true
    for _, other in ipairs(list) do if other ~= g and not G.can_join(g, other) then fits = false end end
    if fits then table.remove(list, i) return g, list end
  end
end

-- Withdrawing. ----------------------------------------------------------------------------------------------------------
-- A run of waves, the front of Breach Line and the battles with rules of their own have no home to go to, and end in another way.
local STAYS = { last_redoubt = true, breach_line = true, trial = true }
local function can_withdraw()
  local b, m = W.state.battle, W.state.mission
  if not (here() and b and m) or b.leaving or W.state.result or STAYS[m.type] then return false end
  return not (m.type == "hold_the_order" and m.side == "allied")          -- it has a button for that, and nobody shoots
end
local function kept_here()
  if W.conditions.state("no_way_back") then return "No Way Back: nobody can withdraw from this battle" end
  if W.conditions.state("inspection") then return "Inspection: you aren't allowed to withdraw while the officer is watching" end
end
Panel.make("withdraw", function()
  if not can_withdraw() then return nil end
  local lying, fit = 0, A.count("allied") + W.vehicles.count("allied")
  for _, s in ipairs(player.deployedTroops) do if s.faction == "allied" and s.wh and s.dead == 0 and not A.fit(s) and not s.wh.ride then lying = lying + 1 end end
  local text = "Everybody who can walk or drive goes to the left edge of the map and leaves the battle, " .. fit .. " of them now. Reserves don't come any more. The enemy goes on shooting, and you can't change your mind.\n\nIf at least half of them get away, it counts as withdrawing in good order"
    .. (lying == 0 and ", and they bring the wounded home" or ", and they bring home " .. (lying == 1 and "the one who is" or "the " .. lying .. " who are") .. " lying wounded on the field")
    .. ". It still isn't a victory. If fewer get away, the battle is lost and the wounded are left behind."
  return { title = "WITHDRAW?", text = text, close = function() end, plain = true, options = {
    { label = "Stay and fight", run = function() end },
    { label = "Withdraw", run = function()
      local s = H.soldier()
      if s then G.back(s) end
      if W.battle.withdraw() then anounceStuff("Everybody back to the edge") end
    end },
  } }
end)

local function close_menu() QM.Hud.menu(OWNER .. ":orders", nil) end

local function build()
  local U = QM.Hud
  U.hide(OWNER, { "faces", "columns", "progress", "version" }, shown_here)
  U.lines(OWNER, { hide = { "obstructed", "jam", "elapsed", "1944" }, where = shown_here })
  U.ground(OWNER, { on_click = click, on_drag = dragged, dragging = dragging })
  U.row(OWNER .. ":orders", { x = LEFT, y = TOP - 42, width = 640, align = "left", size = { 96, 30 }, gap = SPACE })
  U.row(OWNER .. ":skills", { x = SKILLS, y = TOP - 68, width = 420, align = "left", size = 44, gap = SPACE })
  button("shape", { order = 1, label = "Shape", name = "Shape", key = "m", text = "How the group stands: in a line, a column, a wedge, loose or in a square.", opens = "shapes",
    shown_if = function() for _, g in ipairs(H.selected()) do if G.control(g).drill and not G.control(g).shapeless then return true end end return false end })
  button("fire", { order = 2, label = "Fire", name = "Fire", key = "f", text = "When the group may shoot.", opens = "fire" })
  button("now", {
    order = 3, label = "Fire now!", name = "Fire now!", key = "n", text = "Everybody who has a target fires once.",
    shown_if = function() for _, g in ipairs(H.selected()) do if g.fire == "command" then return true end end return false end,
    on_click = function() each(function(g) if g.fire == "command" then G.fire(g, "now") end end) end,
  })
  button("fall_back", {
    order = 4, label = "Fall back", name = "Fall back", key = "b", text = "Half the group goes back while the other half fires, and then they change.",
    target = "spot", on_click = function(t) send(t.x, t.y, "fall_back") end,
  })
  button("stop", { order = 5, label = "Stop", name = "Stop", key = "h", text = "Everybody stays where he is.", on_click = function() each(G.stop) end })
  local function riders(g)
    local n = W.vehicles.riding(g) and 1 or 0
    for _, v in ipairs(g.kind == "vehicle" and G.men(g) or {}) do n = n + (W.vehicles.unit(v).seats and #v.wh.riders or 0) end
    return n > 0
  end
  U.button(OWNER .. ":get_out", {
    row = "orders", order = 6, label = "Get out", name = "Get out", key = "g", text = "Everybody who is riding in it gets out.",
    shown_if = function()
      if here() and not H.soldier() then for _, g in ipairs(H.selected()) do if riders(g) then return true end end end
      return false
    end,
    on_click = function()
      for _, g in ipairs(H.selected()) do
        if g.kind == "vehicle" then for _, v in ipairs(G.men(g)) do W.vehicles.out(v) end elseif riders(g) then W.vehicles.unload(g) end
      end
    end,
  })
  button("split", { order = 7, label = "Split", name = "Split", key = "k", text = "Half of the people become a group of their own, with a portrait of its own. The leader stays with the others.",
    shown_if = function() return splits() ~= nil end,
    on_click = function()
      local g = splits()
      local new = g and G.split(g, floor(#G.men(g) / 2))
      if not new then return false end
      new.hand, g.dealt = true, nil
      G.move_before(new, g, true)
      chosen = { new.id }
    end })
  button("join", { order = 8, label = "Join", name = "Join", key = "j", text = "The groups you have selected become one, led by the leader of the first.",
    shown_if = function() return joins() ~= nil end,
    on_click = function()
      local first, others = joins()
      if not first then return false end
      for _, g in ipairs(others) do G.join(first, g) end
      first.hand, first.dealt, chosen = true, nil, { first.id }
    end })
  U.button(OWNER .. ":send_off", {
    row = "orders", order = 1, label = "Send off", name = "Send off", key = "k", text = "This soldier becomes a group of his own, with a portrait. To put him back, select both groups and choose Join.",
    shown_if = function() return here() and H.soldier() ~= nil end,
    on_click = function()
      local new = G.send_off(H.soldier())
      if not new then return false end
      new.hand, chosen, one = true, { new.id }, nil
    end,
  })
  U.button(OWNER .. ":withdraw", {
    row = W.id("mission"), order = 90, label = "Withdraw", name = "Withdraw", key = "p",
    text = "Your army goes back to the left edge of the map and leaves the battle. You are asked first.",
    shown_if = function() return can_withdraw() and not Panel.showing("withdraw") end,        -- its hover text would lie over the question
    enabled_if = function() local why = kept_here() return why == nil, why end,
    on_click = function() return Panel.open("withdraw") end,
  })
  for i, shape in ipairs(G.SHAPES) do
    button("shape_" .. shape, { menu = "shapes", order = i, label = SHAPE_NAMES[shape], on_click = function()
      close_menu()
      each(function(g)
        local x, y = G.centre(g)
        local o = g.order
        if o then x, y = o.x, o.y end
        if x then order(g, { x = x, y = y, face = o and o.angle, shape = shape }) end
      end)
    end })
  end
  for i, how in ipairs({ "will", "hold", "command" }) do
    button("fire_" .. how, { menu = "fire", order = i, label = FIRE_NAMES[how], on_click = function()
      close_menu()
      each(function(g) G.fire(g, how) end)
    end })
  end
  for i = 1, 8 do
    U.button(slot(i), {
      row = "skills", order = i, name = "",
      -- The seconds on it are ours: they are the group's, not the button's.
      shown_if = function()
        if not (here() and shown[i]) then return false end
        U.state(slot(i)).cooldown = shown[i].ready == 0 and shown[i].wait or 0
        return true
      end,
      enabled_if = function() return shown[i].ready > 0 or shown[i].wait ~= nil, "Nobody can do that now" end,
      count = function() return shown[i].total > 1 and shown[i].ready or nil end,
    })
  end
  U.portraits(OWNER .. ":groups", {
    items = row, where = here, x = LEFT, y = TOP, width = MOST * (WIDE + SPACE), align = "left", size = { WIDE, HIGH }, gap = SPACE,
    on_click = function(item) if item.rest then pick_rest(item.rest) else pick(item.group) end end,
    on_double_click = function(item) if item.rest then pick_rest(item.rest) else look_at(item.group) end end,
    on_reorder = function(item, from, to)
      local other = portraits()[to]
      if other and item.group then G.move_before(item.group, other, to > from) end
    end,
  })
  -- Not in config.toml: a key there is taken from the game in every mode, and has no `when`.
  for i, key in ipairs(KEYS) do
    QM.Input.registerAction({
      id = OWNER .. "_group_" .. i, name = "Group " .. i, category = "Groups", tab = "Mud and Blood 40000", default = key, secondary = "shift+" .. key,
      description = "Selects the group. With Shift it joins those already selected. Twice moves the view there.",
      when = function() return here() and player.gameState == 0 and pause ~= 1 and items[i] ~= nil and love.timer.getTime() - menu_at > 0.2 end,
      on_trigger = function()
        local all, rest = portraits()
        local g = all[i]
        if not g then return i == #all + 1 and rest[1] and pick_rest(rest) end
        if twice(g) then look_at(g) else pick(g) end
      end,
    })
  end
  for i = 1, 8 do
    QM.Input.registerAction({
      id = OWNER .. "_skill_" .. i, name = "Skill " .. i, category = "Skills", tab = "Mud and Blood 40000", default = "ctrl+" .. i,
      description = "The same as a click on the picture above the portraits. The first one is on the left.",
      when = function() return here() and player.gameState == 0 and pause ~= 1 and shown[i] ~= nil end,
      on_trigger = function() U.press(slot(i)) end,
    })
  end
  for name, z in pairs({ zoom_in = { "Look closer", "e", "pageup", 1.3 }, zoom_out = { "See more", "q", "pagedown", 1 / 1.3 } }) do
    QM.Input.registerAction({
      id = OWNER .. "_" .. name, name = z[1], category = "View", tab = "Mud and Blood 40000", default = z[2], secondary = z[3],
      description = "The mouse wheel does the same.",
      when = function() return shown_here() and player.gameState == 0 and pause ~= 1 end,
      on_trigger = function() QM.Camera.set_zoom(QM.Camera.zoom() * z[4]) end,
    })
  end
end

-- Drawing. --------------------------------------------------------------------------------------------------------------
local g_ = love.graphics
local function set(c, a) g_.setColor(c[1], c[2], c[3], a or 1) end
local function spot(p, colour, alpha)
  set(colour, alpha)
  g_.circle("line", p.x, p.y, 9)
  g_.line(p.x + cos(p.a) * 9, p.y + sin(p.a) * 9, p.x + cos(p.a) * 17, p.y + sin(p.a) * 17)
end
-- Where a group will stand: worked out once for each order.
local function places(g, men)
  local m = marks[g.id]
  if not (m and m.order == g.order and m.n == #men) then
    local drill = G.control(g).drill and not G.control(g).shapeless
    m = { order = g.order, n = #men, spots = drill and G.places(g, g.order, men) or { { x = g.order.x, y = g.order.y, a = 0 } } }
    marks[g.id] = m
  end
  return m.spots
end
local function on_ground()
  if not here() then return end
  g_.setLineWidth(1.5)
  local mine = COLOURS.allied
  local s = H.soldier()
  for _, g in ipairs(H.selected()) do
    local men = G.men(g)
    for _, one_ in ipairs(s and { s } or men) do
      local unit = one_.wh and W.units[one_.wh.unit]
      set(mine, 0.9)
      g_.circle("line", one_.x, one_.y, unit and 17 * unit.scale or 48)
    end
    if s then spot({ x = s.wh.post.x, y = s.wh.post.y, a = s.wh.post.a or 0 }, mine, 0.6)
    elseif g.order and not drag then
      for _, p in ipairs(places(g, men)) do
        local taken = false
        for _, o in ipairs(men) do if (o.x - p.x) ^ 2 + (o.y - p.y) ^ 2 < 20 ^ 2 then taken = true break end end
        if not taken then spot(p, mine, 0.6) end
      end
    end
  end
  if pointed and love.timer.getTime() - pointed.at < 0.15 then
    for _, by in ipairs(ready_for(pointed.id)) do
      set(mine, 0.12)
      g_.circle("fill", by.x, by.y, A.skill(pointed.id).reach(by))
      set(mine, 0.9)
      g_.circle("line", by.x, by.y, A.skill(pointed.id).reach(by))
    end
  end
  if drag then
    set(mine, 0.8)
    g_.line(drag.x0, drag.y0, drag.x, drag.y)
    for _, p in ipairs(parts(drag)) do for _, q in ipairs(G.places(p.g, { line = p.line })) do spot(q, mine) end end
    drag = nil
  end
end

local function cut(text, font, w)
  while #text > 1 and font:getWidth(text) > w do text = text:sub(1, -2) end
  return text
end
local function words(text, x, y, w, colour)
  local size, font = 15, QM.UI.font(15)
  while size > 12 and font:getWidth(text) > w - 6 do size = size - 1 font = QM.UI.font(size) end       -- two names side by side don't touch
  g_.setFont(font)
  text = cut(text, font, w - 6)
  x = floor(x + (w - font:getWidth(text)) / 2)
  g_.setColor(0, 0, 0)
  for i = -1, 1, 2 do g_.print(text, x + i, y) g_.print(text, x, y + i) g_.print(text, x + i, y + 1) end          -- or it can't be read on snow
  set(colour)
  g_.print(text, x, y)
end
H.words = words
-- What stands under a portrait, in as many words as there is room for. Where the last word says the least, words go from the end.
local LEAST = { Gunner = true, Trooper = true, Crew = true, Guardsman = true, Fighter = true, Boy = true, Sniper = true, Spotter = true, Leaper = true, swarm = true }
local short = {}
local function shorter(name, w)
  if not short[name] then
    local font, text, rest = QM.UI.font(15), name:match("^([^,]+), (.+)$")
    text = text or name
    local from_end = LEAST[text:match("(%S+)$")]
    while font:getWidth(text) > w and text:find(" ") do
      if from_end then text = text:match("^(.+) %S+$") else text = text:gsub("^%S+ ", ""):gsub("^of ", "") end
    end
    short[name] = { text, rest or "" }
  end
  return short[name][1], short[name][2]
end
local seen_zoom
local function on_screen()
  markers = {}
  if not shown_here() then return end
  local zoom = QM.Camera.zoom()
  if seen_zoom and zoom ~= seen_zoom then W.hints.done("view") end
  seen_zoom = zoom
  if QM.Camera.zoom() < FAR then
    for _, g in ipairs(G.all()) do
      local seen = {}
      for _, s in ipairs(G.men(g)) do if visible(s) then seen[#seen + 1] = s end end
      local x, y = G.centre(g, seen)
      if x and seen[1] then                  -- those who ride have their vehicle's marker
        x, y = QM.Camera.to_screen(x, y)
        local wh = seen[1].wh
        markers[#markers + 1] = { g = g, x = x, y = y, n = #seen, badge = _G["wh_badges_" .. tostring(wh.army) .. "_" .. tostring(wh.unit)] }
      end
    end
    local picked = {}
    for _, id in ipairs(chosen) do picked[id] = true end
    for _, m in ipairs(markers) do
      if m.y < TOP - 70 then
        local x, y = floor(m.x) - 15, floor(m.y) - 15
        g_.setColor(0.05, 0.05, 0.06, 0.85)
        g_.rectangle("fill", x, y, 30, 30)
        W.ui.icon(m.badge, x + 2, y + 2, 26, 26)
        if picked[m.g.id] then g_.setColor(1, 1, 1) else set(COLOURS[m.g.side]) end
        g_.setLineWidth(2)
        g_.rectangle("line", x, y, 30, 30)
        if m.n > 1 then words(tostring(m.n), x, y + 30, 30, COLOURS[m.g.side]) end
      end
    end
  end
  for i, item in ipairs(items) do
    local x = LEFT + (i - 1) * (WIDE + SPACE)
    local name, rest = shorter(item.kind or "", WIDE + SPACE)
    words(name, x - SPACE / 2, TOP + HIGH + 1, WIDE + SPACE, item.selected and { 1, 1, 1 } or { 0.85, 0.85, 0.82 })
    words((item.state or "") ~= "" and item.state or rest, x - SPACE / 2, TOP + HIGH + 18, WIDE + SPACE, item.warning and { 1, 0.45, 0.35 } or { 0.65, 0.68, 0.65 })
  end
  for i = 1, min(8, #shown) do
    local key = W.hints.key(OWNER .. "_skill_" .. i)
    if key then words(key, SKILLS + (i - 1) * 50, TOP - 23, 44, { 0.8, 0.8, 0.76 }) end
  end
end

W.on("ready", function()
  if not QM.Hud then return end                  -- a QuarterMaster without it: the machine's groups still work
  build()
  QM.Camera.on_map(on_ground, OWNER .. ":hands")
  QM.Camera.on_screen(on_screen, OWNER .. ":hands")
end, "hands")
W.on("battle_start", function(first)
  chosen, one, shown, marks, items, fresh, seen_zoom = {}, nil, {}, {}, {}, first, nil
  QM.Camera.configure({ zoom = ZOOM })
end, "hands")
W.on("watch", function()
  chosen, one, shown, items, seen_zoom = {}, nil, {}, {}, nil
  QM.Camera.configure({ zoom = ZOOM })
end, "hands")
local function plain() QM.Camera.configure({ zoom = false }) end
W.on("watch_over", plain, "hands")
QM.Events.on("battle_end", plain, OWNER .. ":hands")

return H
