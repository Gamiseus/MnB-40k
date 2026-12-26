-- The hub: an army's home between the battles of a campaign, as a map to walk about on with your own people in it.
-- What an army's hub looks like is in lua/hub/<army>.lua and on its map type in qm/55_hubs.toml: the stations, where people lie,
-- sit, stand and walk, what each improvement adds, and what people say. An army without that file has no hub.
-- What an army's written story adds to say is in lua/stories/hub.lua, which not every copy of the mod has.
--
--   W.hub.has(army)            whether there is one
--   W.hub.words(c, p)          what somebody has to say this turn
--   W.hub.go(id)               what a station does, from wherever the player is
--   W.hub.resume()             back in, when the game was closed in there
local W = _G.MnB40k
local UI = W.ui
local g = love.graphics
local H = {}

local MOD, OWNER = "mud_and_blood_40000", W.id("hub")
local MOST = 60                         -- people at once
local BODIES = 5                        -- of a brood, at most
local BAR_Y, BAR_H = 680, 34            -- the row of stations along the bottom

local function campaign() return W.modes.campaign.current() end
local function book() return W.store("campaign") end

local places = {}
--- What lua/hub/<army>.lua says, or nil.
local function place_of(army)
  if places[army] == nil then places[army] = W.file("lua/hub/" .. army .. ".lua") or false end
  return places[army] or nil
end
function H.has(army) return place_of(army) ~= nil end

-- What people say. ------------------------------------------------------------------------------------------------------
-- A row is { when = function(c, p, x), "text", ... }, and x is what everybody knows. The first row in `own` that fits is about
-- him. Without one he says something from `all`, where each row that fits is as likely as any other.
local told
local function facts(c)
  local x = { fought = c.fought > 0 and c.rested ~= c.turn - 1, dead = {}, broken = nil, built = nil }
  x.won, x.lost = x.fought and c.last_win == c.turn - 1, x.fought and c.last_win ~= c.turn - 1
  for i = #c.dead, 1, -1 do
    if c.dead[i].turn < c.turn - 1 then break end
    x.dead[#x.dead + 1] = c.dead[i]
  end
  for _, i in ipairs(W.campaign.improvements(c)) do if i.damaged then x.broken = i.name elseif i.built then x.built = i.name end end
  for _, o in ipairs(c.offers) do if o.kind == "hub" then x.attack = o end end
  local at = x.won and c.won_at or c.lost_at
  x.names = {
    site = at and W.campaign.site_name(at), enemy = W.campaign.called(c, x.attack and x.attack.against or c.last_against or "one"),
    broken = x.broken and x.broken:gsub("^%u", string.lower), built = x.built and x.built:gsub("^%u", string.lower), dead = x.dead[1] and x.dead[1].name, n = #x.dead,
  }
  return x
end
local function fits(row, c, p, x) return not row.when or row.when(c, p, x) end
-- Neighbours in the list, who are often friends, say different things.
local function pick(row, c, p) return row[(p.id + math.floor(p.id / 2) + c.turn) % #row + 1] end

--- What somebody says this turn. For an army that doesn't talk, what can be seen of him.
function H.words(c, p)
  local place, C = place_of(c.army), W.campaign
  local x = facts(c)
  local friend, leader = p.friend and C.person(c, p.friend), C.person(c, c.leader)
  x.friend = friend
  local names = setmetatable({ name = p.name, unit = C.unit(p.unit).name, friend = friend and friend.name, mourned = p.mourns and p.mourns.name,
    leader = leader and leader.name, n = p.n or x.names.n, kills = p.kills, battles = p.battles, better = p.better }, { __index = x.names })
  if told == nil then told = W.file("lua/stories/hub.lua") or false end
  for _, rows in ipairs({ told and c.mode == "story" and told[c.army] or {}, place.own }) do
    for _, row in ipairs(rows) do if fits(row, c, p, x) then return C.fill(pick(row, c, p), names) end end
  end
  local all = {}
  for _, row in ipairs(place.all) do if fits(row, c, p, x) then all[#all + 1] = row end end
  return C.fill(pick(all[(p.id * 7 + c.turn) % #all + 1], c, p), names)
end

-- Who is there, and where. ----------------------------------------------------------------------------------------------
-- Whether he is somebody who walks about. The others stand in the garage.
local function walks(c, p) return not p.vehicle or W.armies[c.army].creatures and W.units[p.unit] ~= nil end
--- Everybody who isn't away, those with something to tell first: the leader, characters, the wounded, friends, then by rank.
local function here(c)
  local C = W.campaign
  local function worth(p)
    return p.id == c.leader and 9 or p.character and 8 or p.state == "wounded" and 7 or p.mourns and p.mourns.turn >= c.turn - 2 and 6 or p.friend and 2 + math.min(3, p.together or 0) or 1
  end
  local out = C.those(c, function(p) return not p.at and (p.state == "fit" or p.state == "wounded") and walks(c, p) end)
  table.sort(out, function(a, b)
    local x, y = worth(a), worth(b)
    if x ~= y then return x > y end
    if a.rank ~= b.rank then return a.rank > b.rank end
    return a.id < b.id
  end)
  return out
end

local function about(c, p)
  local C = W.campaign
  local what = C.unit(p.unit).name
  if p.n then what = ("%d %s"):format(p.n, p.n == 1 and "creature" or "creatures")
  elseif C.own(c).talks ~= false then what = C.rank_name(c, p) .. ", " .. what end
  return what .. ". " .. (p.id == c.leader and p.state == "fit" and "Leads you" or C.state_text(c, p)) .. "."
end

local function people(c, place)
  local C, out, used = W.campaign, {}, {}
  local mute = C.own(c).talks == false
  local taken = {}
  -- The next free spot of a list, for somebody who has none yet.
  local function spot(list, p)
    if p and used[p.id] then return nil end
    taken[list] = (taken[list] or 0) + 1
    return list[taken[list]]
  end
  local function put(p, at, does)
    if not at or used[p.id] or #out >= MOST then return end
    used[p.id] = true
    local talk = {
      name = p.name, text = function() return H.words(c, p) end,
      choices = { { text = mute and "Look at it more closely" or "See the whole record", run = function() H.leave("person", { id = p.id }) end }, { text = mute and "Leave it alone" or "Go on your way" } },
    }
    if p.id == c.leader and facts(c).attack then table.insert(talk.choices, 1, { text = "Defend this place", run = function() H.go("lander") end }) end
    local n = math.min(BODIES, math.ceil((p.n or 1) / 2))
    for i = 1, n do
      if #out >= MOST then return end
      local a = i * 2.4
      local far = i > 1 and (n > 1 and 44 or 0) or 0
      out[#out + 1] = {
        id = i == 1 and "p" .. p.id or "p" .. p.id .. "_" .. i, person = p, name = p.name, text = about(c, p), talk = talk, armed = at.armed == true,
        at = at[1] and { at[1] + math.cos(a) * far, at[2] + math.sin(a) * far } or { at.route[1][1], at.route[1][2] }, face = at[3] and (at[3] + (i - 1) * 50) or nil,
        route = i == 1 and at.route or nil, pause = 4, speed = 55, does = at.route and i == 1 and "walk" or at.does or does, with = at.with,
        says = place.says and p.state == "fit" and p.id % 6 == c.turn % 6 and place.says or nil,
      }
    end
  end
  local list = here(c)
  -- Somebody fights the boss for his job, with the others round them. It is seen once.
  local duel = c.duel and c.duel.turn == c.turn and not c.duel.seen and place.duel and { C.person(c, c.duel.boss), (C.person(c, c.duel.other)) }
  if duel and duel[1] and duel[2] then
    for i, p in ipairs(duel) do
      put(p, { place.duel[i][1], place.duel[i][2], with = "p" .. duel[3 - i].id }, "stand")
      out[#out].duels = i
    end
    for _, p in ipairs(list) do
      if p.state == "fit" and p.id ~= c.leader and not p.character and not used[p.id] and walks(c, p) then
        local at = spot(place.ring, p)
        if at then
          put(p, { at[1], at[2], with = "p" .. duel[1].id }, "stand")
          out[#out].says = place.cheers
        end
      end
    end
  end
  for _, p in ipairs(list) do if p.state == "wounded" then put(p, spot(place.beds, p), "lie") end end
  local leader = C.person(c, c.leader)
  if leader and leader.state == "fit" and not leader.at then put(leader, place.leader, "stand") end
  for _, p in ipairs(list) do if p.mourns and p.mourns.turn >= c.turn - 2 then put(p, spot(place.mourners, p), "stand") end end
  for _, p in ipairs(list) do if p.character then put(p, spot(place.best, p), "stand") end end
  -- Two who have fought beside each other for longest sit together.
  for _, p in ipairs(list) do
    local other = p.friend and (p.together or 0) > 0 and C.person(c, p.friend)
    if other and p.id < other.id and not used[p.id] and not used[other.id] and other.state == "fit" and p.state == "fit" and not other.at then
      local pair = spot(place.pairs)
      if pair then
        put(p, { pair[1], pair[2], with = "p" .. other.id }, "sit")
        put(other, { pair[3], pair[4], with = "p" .. p.id }, "sit")
      end
    end
  end
  local healer = W.armies[c.army].roles.support
  for _, p in ipairs(list) do if p.unit == healer then put(p, spot(place.healers, p), "work") end end
  for _, p in ipairs(list) do put(p, spot(place.posts, p) or spot(place.crowd, p), "stand") end
  -- More people saved than there are places for sleep wherever there is room.
  for i = 1, math.min(#(place.refugees or {}), math.floor(((c.totals.people or 0) - 400) / 300)) do
    if #out < MOST + #place.refugees then
      local at = place.refugees[i]
      out[#out + 1] = { id = "refugee" .. i, unit = "french", name = place.refugee, armed = false, at = { at[1], at[2] }, face = at[3], does = i % 3 == 0 and "stand" or i % 3 == 1 and "sit" or "lie" }
    end
  end
  return out
end

--- Gives a soldier of the scene his unit's look. He is only there to be seen: no traits, no group, nothing that a battle keeps.
--- walks: he has somewhere to go.
local function dress(s, unit, origin, seed, name, armed, walks)
  if W.armies[unit.army].creatures then
    if Creatures then Creatures.dress(s, W.id(unit.id), { name = name, control = false, skin = origin, seed = seed, arrive = not walks and "stands" or nil }) end
    return
  end
  s.tag, s.spec, s.name = "grunt", unit.class, name
  for _, k in ipairs(W.army.ITEMS) do s[k] = 0 end
  if armed then weaponCreator(s.weapon, "wh_" .. unit.weapon) end
  s.modularVariant, s.qmArt = W.looks.of(unit, origin, seed), false
  W.looks.want(s.modularVariant, true)
end
H.dress = dress                         -- lua/freeplay/walk.lua too

-- What improvements add, and what became of them. -----------------------------------------------------------------------
local function furnish(c, place)
  local Map = QM.Map
  local function put(e)
    local file = e.image:find("/", 1, true)
    Map.place(e.flat and "decal" or "prop", e[1], e[2], {
      image = file and QM.Files.image(MOD, e.image) or e.image, image_key = file and MOD .. ":" .. e.image or nil, rotation = e[3] or 0, size = (e[4] or 1) * 10,
      cover = e.cover or false, center = true, id = OWNER,
    })
  end
  for _, i in ipairs(W.campaign.improvements(c)) do
    local add = place.builds[i.id]
    if add and i.built then for _, e in ipairs(add) do put(e) end
    elseif add and i.damaged then
      put({ add.at[1], add.at[2], 0, 1.1, image = "burnedSpot", flat = true })
      for k = 1, 3 do put({ add.at[1] - 90 + k * 45, add.at[2] + (k % 2) * 34 - 12, k * 70, 1.4, image = "crate1_destroyed", flat = true }) end
    end
  end
  return put
end

-- The scene. ------------------------------------------------------------------------------------------------------------
-- What each station does. A page opens in place of the hub, and the way back from it leads to where the player stood.
local GO = {
  map = function() H.out() end,
  people = function() H.leave("barracks") end,
  heal = function() H.leave("barracks", { tab = 3 }) end,
  kit = function() H.leave("armoury") end,
  cards = function() H.leave("hub_cards") end,
  wall = function() H.leave("wall") end,
  so_far = function() H.leave("war_so_far") end,
  everybody = function() H.leave("hub_people") end,
  -- To the battle that has been picked, or that has come here. Without one there is the map to pick it on.
  lander = function(c)
    local offer = facts(c).attack or W.modes.campaign.taken()
    if not offer then return H.out() end
    H.gone()
    W.modes.campaign.take(offer)
  end,
}
function H.go(id) return GO[id](campaign()) end

--- Out of the scene, to our pages. Closed and not left: left, it would open again in place of the hub of the next campaign.
function H.gone()
  if QM.Scenes.on_map() then QM.Scenes.close() end
end
--- To one of our pages. BACK leads into the hub again.
function H.leave(id, data)
  H.gone()
  data = data or {}
  data.army = campaign().army
  UI.open(id, data)
end
--- Back to the map.
function H.out()
  H.gone()
  if UI.current() == "hub" then UI.back() end
end

local function bar_at(place, x, y)
  if y < BAR_Y or y > BAR_Y + BAR_H then return nil end
  local w = 1264 / #place.stations
  local i = math.floor((x - 8) / w) + 1
  return place.stations[i]
end
local function draw_bar(c, place)
  local w, attack = 1264 / #place.stations, facts(c).attack
  local hot = bar_at(place, love.mouse.getPosition())
  for i, s in ipairs(place.stations) do
    local x = 8 + (i - 1) * w
    UI.box(x, BAR_Y, w - 4, BAR_H, s == hot and "hot" or nil)
    UI.text(i .. "  " .. s.short, x + 4, BAR_Y, w - 12, 15, s.id == "lander" and attack and UI.colors.bad or s == hot and UI.colors.on or UI.colors.text, "center", BAR_H)
  end
  -- What it is for, over the one that the mouse is on.
  if hot and hot.text then
    local wide = UI.width(hot.text, 16) + 24
    local x = math.max(8, math.min(1272 - wide, love.mouse.getX() - wide / 2))
    UI.color(UI.colors.dark, .9)
    g.rectangle("fill", x, BAR_Y - 32, wide, 26)
    UI.text(hot.text, x, BAR_Y - 32, wide, 16, UI.colors.text, "center", 26)
  end
end
-- The last names on the wall itself, as far as it has room.
local function draw_names(c, place, scene)
  local n = place.names
  local x, y = QM.Scenes.to_screen(scene, n.x, n.y)
  if #c.dead == 0 or x < -n.w or x > 1280 or y > 720 then return end
  for i = 0, math.min(n.rows * n.cols, #c.dead) - 1 do
    local nx, ny = x + i % n.cols * (n.w / n.cols), y + math.floor(i / n.cols) * 20
    UI.color(UI.colors.dark, .7)
    g.rectangle("fill", nx, ny, n.w / n.cols - 4, 19)
    UI.text(c.dead[#c.dead - i].name, nx + 4, ny, n.w / n.cols - 12, 15, UI.colors.text, "center", 19)
  end
end

-- Names of the stations under them, but for the one that the mouse is on or the player stands at: QuarterMaster names that. QuarterMaster's own labels crowd at the edge of the screen
-- when what they belong to is outside it.
local function draw_labels(place, scene)
  local near = QM.Scenes.Map.near(scene)
  for _, s in ipairs(place.stations) do
    local at = s.name and QM.Scenes.bounds({ def = s })
    if at and not (scene.hot and scene.hot.id == s.id) and not (near and near.id == s.id) then
      local x, y = QM.Scenes.to_screen(scene, (at[1] + at[3]) / 2, s.above and at[2] - 26 or at[4])
      local w = UI.width(s.name, 16) + 16
      if x > w / 2 and x < 1280 - w / 2 and y > 0 and y < BAR_Y - 26 then
        UI.color(UI.colors.dark, .75)
        g.rectangle("fill", x - w / 2, y + 2, w, 22)
        UI.text(s.name, x - w / 2, y + 2, w, 16, UI.colors.text, "center", 22)
      end
    end
  end
end

local function spots(c, place)
  local out = {}
  for i, s in ipairs(place.stations) do
    if s.box or s.at then
      out[#out + 1] = { id = s.id, name = s.name, text = s.text, at = s.at, box = s.box, r = s.r, stand = s.stand, run = function() H.go(s.id) end }
    end
  end
  for _, i in ipairs(W.campaign.improvements(c)) do
    local add = place.builds[i.id]
    if add and (i.built or i.damaged) then
      out[#out + 1] = { id = "built_" .. i.id, name = i.name, text = i.damaged and "It was destroyed when this place was attacked. It can be repaired." or W.data("campaign").improvements[i.id].text, at = add.at, r = add.r or 60,
        run = function() H.leave("armoury", { tab = 2 }) end }
    end
  end
  -- Your vehicles, as many as there is room for.
  local n = 0
  for _, p in ipairs(c.people) do
    local at = not walks(c, p) and not p.at and (p.state == "fit" or p.state == "wounded") and place.garage[n + 1]
    if at then
      n = n + 1
      out[#out + 1] = { id = "car" .. p.id, name = p.name, text = W.campaign.state_text(c, p) .. ".", at = { at[1], at[2] }, r = 85, vehicle = p, turn = at[3], run = function() H.leave("person", { id = p.id }) end }
    end
  end
  return out
end

-- The fight for the boss's job: they take turns to strike, and at the end the loser lies there.
local DUEL = { lasts = 14, turn = 0.6, lunge = 14 }
local function fight(c, place, dt)
  local d = c.duel
  if not d or d.seen or not place.duel then return end
  local both = {}
  for _, p in ipairs(QM.Scenes.people()) do if p.def.duels then both[p.def.duels] = p end end
  if not (both[1] and both[2]) then return end
  local before = math.floor((d.time or 0) / DUEL.turn)
  d.time = (d.time or 0) + dt
  local n, part = math.floor(d.time / DUEL.turn), d.time % DUEL.turn / DUEL.turn
  local lost = d.won and both[1] or both[2]
  local won = lost == both[1] and both[2] or both[1]
  if d.time >= DUEL.lasts then
    d.seen = true
    lost.def.pose, lost.def.does, won.def.pose = nil, "lie", "call"
    QM.Scenes.say(won.id, won == both[2] and "I'M THE BOSS NOW!" or "ANYBODY ELSE?", 4)
    W.sounds.at("ork_bellow", won.s, 1)
  else
    for i, p in ipairs(both) do
      local strikes = n % 2 == i - 1
      p.def.pose = strikes and "attack" .. math.min(4, 1 + math.floor(part * 4)) or "parry"
      p.s.x = place.duel[i][1] + (i == 1 and 1 or -1) * (strikes and math.sin(part * math.pi) * DUEL.lunge or 0)
    end
    if n ~= before then W.sounds.at(n % 3 == 0 and "ork_shout" or "crunch", both[1].s, .8) end
  end
end

local function scene_of(c)
  local place = place_of(c.army)
  local pack = W.armies[c.army]
  local you, stood = W.units[pack.roles.leader], book().stood
  stood = stood and stood.seed == c.seed and stood or nil             -- another campaign's is on another map
  return {
    title = place.title, map = W.id(pack.hub.map.id), seed = c.seed % 2147483646 + 1, rooms = { { id = "home", box = place.home } }, walls = place.walls,
    you = { at = stood and { stood.x, stood.y } or place.you, name = "You", armed = false }, people = function() return people(c, place) end, spots = spots(c, place),
    enter = function(scene)
      -- CUSTOM: QuarterMaster draws battle conditions for a scene's map as for a Classic battle, so one opening in some was at night or
      -- in the rain. A helper could be: none, it is a bug of QM.Scenes.
      bcReset()
      local put = furnish(c, place)
      for _, s in ipairs(scene.def.spots) do
        if s.vehicle then
          local folder = (W.units[s.vehicle.unit] and "units/" or "vehicles/") .. c.army .. "/" .. s.vehicle.unit
          put({ s.at[1], s.at[2], s.turn, 1, image = folder .. "/body.png", flat = true })
        end
      end
      for _, p in ipairs(QM.Scenes.people()) do
        local who = p.def.person
        if who then dress(p.s, W.units[who.unit], c.sides.you.origin, who.id, who.name, p.def.armed, p.def.route) end
      end
      dress(QM.Scenes.you().s, you, c.sides.you.origin, 1, "You", false, true)
    end,
    -- However he left it. Only when the game was closed in there does the campaign go on in there.
    leave = function()
      local s = QM.Scenes.you().s
      book().hub, book().stood = nil, { seed = c.seed, x = s.x, y = s.y }
    end,
    update = function(_, dt)
      for _ = 1, 2 do W.looks.work() end
      fight(c, place, dt)
    end,
    draw = function(scene)
      UI.theme(c.army)
      draw_names(c, place, scene)
      if not (scene.talk or scene.panel) then
        draw_labels(place, scene)
        draw_bar(c, place)
      end
    end,
    input = function(scene, what, a, b)
      if scene.talk or scene.panel then return false end
      if what == "press" then return bar_at(place, a, b) ~= nil
      elseif what == "release" then
        local s = bar_at(place, a, b)
        if s then H.go(s.id) end
        return s ~= nil
      elseif what == "key" then
        if a == "escape" then H.out() return true end
        local s = place.stations[tonumber(a) or tonumber(a:match("^kp(%d)$")) or 0]
        if s then H.go(s.id) end
        return s ~= nil
      end
    end,
  }
end

-- Our pages. ------------------------------------------------------------------------------------------------------------
-- The hub stands among our pages as an empty one, so that BACK leads into it from the pages that open from it.
UI.page("hub", { draw = function()
  local c = campaign()
  if not c or not H.has(c.army) then return UI.back() end
  local id = W.id("hub_" .. c.army)
  book().hub = true
  W.modes.campaign.save()
  QM.Scenes.define(id, scene_of(c))
  local open = QM.Scenes.start(id)
  -- The hub of a campaign before this one, that was left by the pause menu, would go on.
  if open and QM.Scenes.current().id ~= id then
    QM.Scenes.close()
    open = QM.Scenes.open(id)
  end
  if not open then
    book().hub = nil
    UI.back()
  end
end })
--- Back in, when the game was closed in there.
function H.resume()
  if book().hub and UI.current() == "war_map" then UI.open("hub", { army = campaign().army }) end
end

-- Everybody who is there and what they say, for whoever doesn't want to walk.
UI.page("hub_people", { draw = function(data)
  local c, col = campaign(), UI.colors
  local mute = W.campaign.own(c).talks == false
  UI.frame(mute and "WHAT IS HERE" or "WHO IS HERE", UI.turn_text(c))
  local list = here(c)
  UI.grid(#list, UI.L, 88, 1200, UI.BOTTOM - 88, 584, 140, function(i, x, y, w, h, hot)
    local p = list[i]
    UI.panel(x, y, w, h, hot and "hot" or nil)
    if W.data("units")[p.unit] then UI.portrait(W.units[p.unit], x + 16, y + 14, 76, 76, c.sides.you.origin) end
    UI.text(p.name, x + 104, y + 6, w - 122, 17, hot and col.on or col.text)
    local below = UI.paragraph(about(c, p), x + 104, y + 27, w - 118, 15, col.label, "left", 40)
    UI.paragraph(H.words(c, p), x + 104, below + 4, w - 118, 15, col.text, "left", y + h - below - 8)
  end, { name = "people", gap = 10, run = function(i) UI.open("person", { army = c.army, id = list[i].id }) end })
end })

-- The support cards that a campaign's battles can have.
UI.page("hub_cards", { draw = function(data)
  local c = campaign()
  local place = place_of(c.army)
  for _, s in ipairs(place.stations) do if s.id == "cards" then UI.frame(s.name:upper(), UI.turn_text(c)) end end
  local cards = {}
  for _, id in ipairs(W.muster.cards(c.army, W.records.grade(c.army))) do if W.cards.card(id) then cards[#cards + 1] = id end end
  UI.text("You can take six of these into a battle, and pick them when you put your force together.", UI.L, 84, 1100, 17, UI.colors.label)
  UI.grid(#cards, UI.L, 120, 1200, UI.BOTTOM - 120, 386, 99, function(i, x, y, w, h, hot) UI.support_card(W.data("cards")[cards[i]], x, y, w, h, hot) end, { name = "cards", gap = 5 })
end })

-- The attack on it. -----------------------------------------------------------------------------------------------------
-- What has been built stands on the battlefield as well.
W.on("battle_start", function(fresh)
  local b = W.state.battle
  if not fresh or not b or b.spec.mode ~= "campaign" or b.spec.data.kind ~= "hub" then return end
  local c = campaign()
  if c and b.spec.map == W.armies[c.army].hub.map.id then furnish(c, place_of(c.army)) end
end, OWNER)

return H
