-- What a written story adds to its battles: people, things to find or do, lines that somebody says, and moments at which something
-- happens. The tables are in lua/stories/battles/<story>.lua, by the id of the battle. Not every copy of the mod has them, and without
-- them a battle is what its type makes of it.
--
-- A battle is its type (W.battle_type) with some of it replaced. Such a table can hold:
--   tune, strength            in place of the type's numbers, only those that are different
--   own = true                nothing of the type but its numbers, strength, share of the force and buttons: all the tasks are here
--   deal = { axis = { { share, from, at, call }, ... } }     in place of the type's. at: minutes
--   force = { axis = { entry, ... } }                        groups beside those the side brings, as entries of a spec
--   zones, things, items, tasks, change = { id = fields }    what m.add_zone and the others take, and fields for tasks the type has made
--   people = { id = { unit, side, at, n, with, name, origin, wait, ally, hold, goes, leaves, walks, group, scale, instead, wild } }
--   moments = { { on, when, say, enter, send, call, troops, add, close, fire, count, over, run }, ... }
--   setup, tick, done, failed, zone, broken, picked, worked, freed, fired, gone, goals, draw      as in W.battle_type, after the type's own
--   buttons = { { id, label, text, shown(m), press(m, at), target }, ... }                  for the player, as in W.battle_type
--   told = { brief, win, loss }                              for the pages, W.story_battles.told
-- A place is a name of W.missions.place, { share of the way, share of the height } or { x = , y = }. With door = true it is moved to the
-- side of the nearest building that no other such place has. A text for the player is one sentence.
local W = MnB40k
local A, G, B, M = W.army, W.groups, W.battle, W.missions
local S = {}
local OWNER = W.id("story")
local floor, max, min = math.floor, math.max, math.min

local THERE = 90                       -- how near to where he was sent somebody is there
local AGAIN = 2                        -- seconds between two looks at whether he still goes there
local HEARS = 2.2                      -- seconds a line stays, and one more for so many letters
local LETTERS = 17
local HOOKS = { "done", "failed", "zone", "broken", "picked", "worked", "freed", "fired", "goals", "draw" }

-- The tables. ---------------------------------------------------------------------------------------------------------------------
local books = {}
--- What a story adds to one of its battles, or nil.
function S.battle(army, op)
  local id = op and W.campaign.rules(army).story
  if not id then return nil end
  if books[id] == nil then books[id] = W.file("lua/stories/battles/" .. id .. ".lua") or false end
  return books[id] and books[id][op] or nil
end
local function of(spec) return S.battle(spec.sides.allied.army, spec.data and spec.data.op) end
--- What the pages tell of a battle: "brief" before it, "win" or "loss" after it. { who, text } or a text, or nil.
function S.told(army, op, what)
  local b = S.battle(army, op)
  return b and b.told and b.told[what] or nil
end
--- What the campaign knows as the battle begins: flags, done, chosen, branch, totals, parts, last. C.story_facts makes it.
function S.facts()
  local d = W.state.battle and W.state.battle.spec.data
  return d and d.story or { flags = {}, done = {}, chosen = {}, totals = {}, parts = {} }
end
--- In the last battle: what an earlier one has left there, { side, text, why, n }, by its id in the campaign's file, or nil.
function S.left(id) for _, l in ipairs(S.facts().last or {}) do if l.id == id then return l end end end
--- How many of a side stand within r of a spot.
function S.count(p, r, side)
  local n = 0
  A.near(p.x, p.y, r, function(s) if not s.wh.uncounted then n = n + 1 end end, side)
  return n
end

local function book() return W.state.mission and W.state.mission.story end

-- Places and texts. ---------------------------------------------------------------------------------------------------------------
local function door(x, y)
  local best, near
  local taken = book().doors
  for _, o in ipairs(QM.Map.occupied()) do
    local b = o[1]
    local bx, by = (b[1] + b[3]) / 2, (b[2] + b[4]) / 2
    local d = (bx - x) ^ 2 + (by - y) ^ 2
    if o[2] == "building" and not taken[floor(bx) .. " " .. floor(by)] and (not near or d < near) then best, near = { x = bx, top = b[2], foot = b[4], key = floor(bx) .. " " .. floor(by) }, d end
  end
  if not best then return x, y end
  taken[best.key] = true
  -- On the side that looks to the middle of the map.
  return best.x, best.foot < QM.Camera.height() / 2 and best.foot + 45 or best.top - 45
end
local function spot(m, at, room)
  if type(at) == "string" then
    local p = m.place(m.side, at)
    return m.free(p.x, p.y, room)
  end
  if at.x then return at.x, at.y end
  local x, y = m.along(m.side, at[1]), QM.Camera.height() * at[2]
  if at.door then x, y = door(x, y) end
  return m.free(x, y, room)
end
S.spot = spot
-- The same for a task, which has places of its own: an edge, a circle, a box.
local function place(m, at)
  if type(at) == "string" or at.x or at.box then return at end
  local x, y = spot(m, at)
  return { x = x, y = y, r = at.r or 150 }
end
local function both(text) return type(text) == "string" and { text, text } or text end
-- Ids of soldiers for names of people and ids, in any mixture.
local function ids_of(who)
  local out = {}
  for _, one in ipairs(type(who) == "table" and who or { who }) do
    if type(one) == "number" then out[#out + 1] = one
    else for _, id in ipairs(book().people[one] or {}) do out[#out + 1] = id end end
  end
  return out
end
S.ids = ids_of
local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end
--- A task as the tables write it: { verb, id =, ... }. A text without a pair is the player's, and none at all isn't shown.
function S.task(m, t)
  t = copy(t)
  local verb = table.remove(t, 1)
  t.text, t.wins, t.loses = both(t.text) or { false, false }, both(t.wins), both(t.loses)
  if t.place then t.place = place(m, t.place) end
  if t.who then t.who = ids_of(t.who) end
  -- A deadline of the other side's hears what a campaign says about time, as those of the types do.
  if t.minutes then t.seconds, t.minutes = m.minutes(t.minutes) + (verb == "survive" and t.side == "axis" and 60 * m.mod("time", m.side) or 0), nil end
  if t.at then t.x, t.y = spot(m, t.at) t.at = nil end
  for i, p in ipairs(t.spots or {}) do
    local x, y = spot(m, p, p.room)
    t.spots[i] = { x = x, y = y, name = p.name }
  end
  return m.add(verb, t)
end

-- Where a character is on the field, whoever brought him.
local speaker

-- People. ---------------------------------------------------------------------------------------------------------------------------
local function character(id) return W.data("characters")[id] end
--- Puts somebody of the table's `people` on the field, with those who are with him, as one group. A character of the player's own army
--- whom he has brought himself stays where he is, and one who has died in the campaign is `instead`, with the name of whoever plays him.
function S.enter(m, id)
  local p = of(W.state.battle.spec).people[id]
  local side, hero = p.side or "allied", character(p.unit)
  local unit, name, facts = p.unit, p.name or hero and hero.name, S.facts()
  if hero and side == "allied" then
    local there = speaker(p.unit)
    if there then
      book().people[id] = { there.id }
      return book().people[id], G.of(there)
    end
    local part = facts.parts[p.unit]
    if p.instead and (part and part ~= hero.name or facts.flags["lost_" .. p.unit]) then unit, name = p.instead, part or W.units[p.instead].name end
  end
  local x, y = spot(m, p.at)
  local ids, group = {}, nil
  if W.data("vehicles")[p.unit] then
    local v = m.park(side, p.unit, x, y)
    ids[1], group = v.id, G.of(v)
    v.name = p.name or v.name
  else
    local units, times = { { unit, p.n or 1 } }, p.scale and m.size / 600 or 1
    for _, w in ipairs(p.with or {}) do units[#units + 1] = { w[1], max(1, floor(w[2] * times + 0.5)) } end
    ids, group = m.put(side, units, x, y, p.origin)
    local first = A.by_id(ids[1])
    if first then
      first.name = name or first.name
      for _, e in ipairs(W.state.battle.people) do if e.id == first.id then e.name = first.name end end
    end
  end
  book().people[id] = ids
  if not group then return ids end
  group.name = p.group or p.name or group.name
  if p.ally then group.third = true end                       -- the player's hands leave it alone
  if p.hold then G.fire(group, "hold") end
  if W.units[p.unit] and W.units[p.unit].army == "tyranids" then W.state.third = "tyranids" end
  if p.wild then                                              -- he goes for whoever is closest, and nobody leads him
    for _, one in ipairs(ids) do
      local s = A.by_id(one)
      s.wh.wild = "own"
      G.leave(s)
    end
    return ids
  end
  if p.goes then S.send(m, id, p.goes, p.leaves) end
  return ids, group
end
--- Sends somebody to a place. He keeps to it whoever leads his side, and leaves the map there if `leaves` says so.
function S.send(m, id, at, leaves)
  local x, y
  if at == "edge" or at == "far" then
    local p = m.place(m.side, at)
    x = max(40, min(player.endLine + 100, p.x))
  else x, y = spot(m, at) end
  local p = (of(W.state.battle.spec).people or {})[id]
  book().sent[id] = { x = x, y = y, leaves = leaves or nil, walks = p and p.walks }
end
local function walk(m)
  for id, to in pairs(book().sent) do
    local seen, left = {}, false
    for _, who in ipairs(book().people[id] or {}) do
      local s = A.by_id(who)
      local g = s and A.fit(s) and G.of(s)
      if g then
        left = true
        if to.leaves and math.abs(s.x - to.x) < THERE and (not to.y or math.abs(s.y - to.y) < THERE) then B.off(s)
        elseif not seen[g] then
          seen[g], g.still = true, nil                     -- one who is told to stay hears no order, this one neither
          local gx, gy = G.centre(g)
          local y = to.y or gy
          if gx and math.abs(gx - to.x) + math.abs(gy - y) > THERE and not (g.order and math.abs(g.order.x - to.x) + math.abs(g.order.y - y) < THERE) then
            G.order(g, { x = to.x, y = y, run = not to.walks })
          end
          g.still = W.now() + AGAIN + 1
        end
      end
    end
    if not left then book().sent[id] = nil end
  end
end
--- One of the people by name who is still fit, or nil.
function S.who(id)
  for _, who in ipairs(book() and book().people[id] or {}) do
    local s = A.by_id(who)
    if s and A.fit(s) then return s end
  end
end

-- What somebody says. ----------------------------------------------------------------------------------------------------------------
local lines = {}
function speaker(id)
  local s = S.who(id)
  if s then return s end
  for _, p in ipairs(character(id) and W.state.battle.people or {}) do
    local e = A.by_id(p.id)
    if e and e.wh and e.wh.character == id and A.fit(e) then return e end
  end
end
--- A line at the bottom of the screen. who: one of the people here, a character, or a name. note: how it's heard.
function S.say(who, text, note)
  local s, hero = speaker(who), character(who)
  local people = of(W.state.battle.spec).people or {}
  local name = people[who] and people[who].name or S.facts().parts[people[who] and people[who].unit or who] or hero and hero.name or who
  if hero and not s and not note then note = "over the vox" end
  lines[#lines + 1] = { name = name .. (note and ", " .. note or ""), text = text, by = s and s.id, seconds = HEARS + #text / LETTERS }
end
--- What is being said now, for whoever draws or tests it: { name, text, by }.
function S.line()
  local l = lines[1]
  if l and l.till and W.now() >= l.till then
    table.remove(lines, 1)
    l = lines[1]
  end
  if l and not l.till then l.till = W.now() + l.seconds end
  return l
end

-- Moments. ---------------------------------------------------------------------------------------------------------------------------
local ON = {
  start = function() return true end,
  minute = function(m, n) return W.now() >= m.minutes(n) end,
  done = function(m, id) local t = m.task(id) return t and t.state == "done" end,
  failed = function(m, id) local t = m.task(id) return t and t.state == "failed" end,
  got = function(m, id, n) local t = m.task(id) return t and t.got >= (n or 1) end,
  worked = function(m, id, i) local t = m.task(id) return t and t.spots[i].done end,
  -- So many seconds before a task that counts them is over.
  left = function(m, id, seconds) local t = m.task(id) return t and t.state == "open" and t.seconds - t.got <= seconds end,
  broken = function(m, id) return m.thing(id).gone end,
  picked = function(m, id) local e = m.item(id) return e and (e.by or e.home) end,
  zone = function(m, id, side) return m.zone(id).owner == side end,
  near = function(m, at, r, side)
    local x, y = spot(m, at)
    local found = false
    A.near(x, y, r, function() found = true return true end, side or "allied")
    return found
  end,
  down = function(_, id) return book().people[id] and not S.who(id) end,
  -- What a moment has to say has been said, and nobody else is speaking.
  said = function(_, id) return book().fired[id] and W.now() > book().fired[id] + 1 and not S.line() end,
  after = function(_, id, seconds) return book().fired[id] and W.now() >= book().fired[id] + seconds end,
}
local function holds(when)
  local f = S.facts()
  if type(when) == "function" then return when(f) end
  return not when or not (when.flag and not f.flags[when.flag] or when.no_flag and f.flags[when.no_flag]
    or when.won and f.done[when.won] ~= "win" or when.lost and (not f.done[when.lost] or f.done[when.lost] == "win")
    or when.choice and W.state.battle.spec.data.choice ~= when.choice)
end
local function on(m, what)
  if type(what) == "function" then return what(m) end
  if type(what) == "string" then return ON[what](m) end
  return ON[what[1]](m, unpack(what, 2))
end
local function from_of(m, side, from)
  if type(from) == "string" then return m.name(m.side, from) end
  if from and (from[1] == "north" or from[1] == "south") then return m.flank(m.side, from[1], from[2], from[3]) end
  return from
end
local function happen(m, e)
  if e.run then e.run(m) end
  for _, id in ipairs(type(e.enter) == "string" and { e.enter } or e.enter or {}) do S.enter(m, id) end
  if e.send then S.send(m, unpack(e.send)) end
  if e.call then
    local side, word, from, n = unpack(e.call, 1, 4)
    from = from_of(m, side, from)
    -- A small force may have nobody left over for this word.
    if m.call(side, word, from) == 0 and n then
      local roles = W.armies[W.side(side).army].roles
      B.reinforce(side, { { unit = roles.line, n = n, leader = roles.leader } }, from)
    end
  end
  if e.troops then
    local list = copy(e.troops)
    local side = table.remove(list, 1)
    B.reinforce(side, list[1], from_of(m, side, list.from))
  end
  for _, t in ipairs(e.add and (type(e.add[1]) == "string" and { e.add } or e.add) or {}) do S.task(m, t) end
  if e.close then m.close(m.task(e.close[1]), e.close[2]) end
  if e.fire then
    local x, y = spot(m, e.fire.at)
    QM.Fire.start(x, y, { size = e.fire.size, time = e.fire.time })
  end
  if e.count then m.count(e.count[1], e.count[2]) end
  for _, l in ipairs(e.say and (type(e.say[1]) == "string" and { e.say } or e.say) or {}) do S.say(l[1], l[2], l[3]) end
  if e.over then m.over(e.over[1], both(e.over[2])) end
end
local function look(m, b)
  for i, e in ipairs(b.moments or {}) do
    local id = e.id or i
    -- The battle can be over in the middle of them.
    if M.now() and not book().fired[id] and holds(e.when) and on(m, e.on) then
      book().fired[id] = W.now()
      happen(m, e)
    end
  end
end

-- A type with a story's part in it. --------------------------------------------------------------------------------------------------
local function setup(m, b)
  W.state.mission.story = { fired = {}, people = {}, sent = {}, doors = {} }
  for _, z in ipairs(copy(b.zones or {})) do
    if type(z.at) == "table" then z.at = place(m, z.at) end
    m.add_zone(z)
  end
  for _, t in ipairs(copy(b.things or {})) do
    t.x, t.y = spot(m, t.at, t.room)
    t.at = nil
    m.add_thing(t)
  end
  for _, t in ipairs(copy(b.items or {})) do
    t.x, t.y = spot(m, t.at)
    t.at = nil
    m.add_item(t)
  end
  local ids = {}
  for id, p in pairs(b.people or {}) do if not p.wait and holds(p.when) then ids[#ids + 1] = id end end
  table.sort(ids)
  for _, id in ipairs(ids) do S.enter(m, id) end
  for _, t in ipairs(b.tasks or {}) do if holds(t.when) then S.task(m, t) end end
  for id, fields in pairs(b.change or {}) do
    local t = m.task(id)
    for k, v in pairs(copy(fields)) do t[k] = (k == "text" or k == "wins" or k == "loses") and both(v) or v end
  end
end
local function deal(o, side, list, b, under)
  local parts = b.deal and b.deal[side]
  local function from(e) return from_of({ side = o.side, name = o.name, flank = o.flank }, side, e.from) end
  if parts then
    local out = {}
    for i, p in ipairs(parts) do out[i] = { p[1], from = from(p), at = p.at and o.minutes(p.at) or nil, call = p.call } end
    o.share(list, out)
  elseif under.deal then under.deal(o, side, list) end
  -- A character the battle needs from the start is there, whatever the others wait for.
  for _, p in pairs(side == "allied" and b.people or {}) do
    for _, e in ipairs(not p.wait and character(p.unit) and list or {}) do
      if e.unit == p.unit or e.leader == p.unit then e.from, e.at, e.call, e.reserve = nil, nil, nil, nil end
    end
  end
  for _, e in ipairs(b.force and b.force[side] or {}) do
    e = copy(e)
    e.from, e.at = from(e), e.at and o.minutes(e.at) or nil
    list[#list + 1] = e
  end
end

local made = {}
--- The type of a battle with what the story adds to it: `base` itself when it adds nothing. missions.lua asks this.
function S.def(spec, base)
  local b = base and of(spec)
  if not b then return base end
  if made[b] and made[b].base == base then return made[b] end
  local under = b.own and { deal = base.deal, strength = base.strength, river = base.river } or base
  local tune = copy(base.tune or {})
  for k, v in pairs(b.tune or {}) do tune[k] = v end
  local def = setmetatable({ base = base, tune = tune, strength = b.strength }, { __index = under })
  function def.deal(o, side, list) deal(o, side, list, b, under) end
  function def.setup(m)
    if under.setup then under.setup(m) end
    setup(m, b)
    if b.setup then b.setup(m) end
  end
  function def.tick(m, dt)
    if under.tick then under.tick(m, dt) end
    if not M.now() then return end
    if b.tick then b.tick(m, dt) end
    if not M.now() then return end
    walk(m)
    look(m, b)
  end
  for _, name in ipairs(HOOKS) do
    if b[name] then def[name] = function(m, ...)
      if under[name] then under[name](m, ...) end
      return b[name](m, ...)
    end end
  end
  if b.gone then def.gone = b.gone end
  made[b] = def
  return def
end

-- On the screen. ---------------------------------------------------------------------------------------------------------------------
local WIDE, LEFT, FOOT = 620, 196, 536   -- the box, and where it ends: over the buttons of a group, and left of the hints
local function on_screen()
  local g = love.graphics
  if not M.now() or not of(W.state.battle.spec) then return end
  local l = S.line()
  if not l then return end
  W.ui.theme(W.side("allied").army)
  local c, x = W.ui.colors, LEFT
  local high = W.ui.height(l.text, WIDE - 32, 18) + 38
  local y = FOOT - high
  g.setColor(0.04, 0.05, 0.05, 0.86)
  g.rectangle("fill", x, y, WIDE, high)
  W.ui.color(c.on)
  g.rectangle("fill", x, y, 3, high)
  W.ui.text(l.name, x + 16, y + 7, WIDE - 32, 15, c.on)
  W.ui.paragraph(l.text, x + 16, y + 27, WIDE - 32, 18, c.text)
  local s = l.by and A.by_id(l.by)
  if s then
    local sx, sy = QM.Camera.to_screen(s.x, s.y)
    W.ui.color(c.on)
    g.polygon("fill", sx - 8, sy - 46, sx + 8, sy - 46, sx, sy - 34)
  end
end
W.on("ready", function()
  QM.Camera.on_screen(on_screen, OWNER)
  for _, army in ipairs({ "guard", "orks", "tyranids" }) do
    S.battle(army, "")                   -- so that its file has been read
    for op, b in pairs(books[W.campaign.rules(army).story] or {}) do
      for i, e in ipairs(b.buttons or {}) do
        QM.Hud.button(W.id("story_" .. op .. "_" .. e.id), {
          row = W.id("mission"), order = 10 + i, label = e.label, name = e.label, text = e.text, target = e.target, key = W.MISSION_KEYS[i],
          shown_if = function() return M.now() ~= nil and of(W.state.battle.spec) == b and e.shown(M.now()) == true end,
          on_click = function(at) return e.press(M.now(), at) end,
        })
      end
    end
  end
end, OWNER)
W.on("battle_start", function() lines = {} end, OWNER)
W.on("battle_over", function() lines = {} end, OWNER)

return S
