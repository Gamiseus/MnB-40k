-- Scenarios, Standing Orders, The Long Vigil and the live events: battles with rules of their own. This file picks and starts them. Each one
-- is a W.condition that nobody draws, named in spec.data.rules, so it has everything a condition can do (the list is in lua/conditions.lua),
-- and what it remembers, c, is saved with the battle. They are in scenarios, standing_orders, long_vigil and live_events.
--
-- Beyond a condition's keys. A function gets c and m (the handle of the type of battle), before the battle only the spec and random(n):
--   spec(spec, random)        changes the spec before the battle
--   setup(c, m)               once, when the ground is there
--   panels = { name = fn(c, m) }     questions, asked with S.ask(c, name)
--   buttons = { { label, text, spot = true, shown(c, m), valid(c, m, t), press(c, m, t) } }       two with a spot and two without at most
--   enemy(army)               the army it is always fought against. never = army: it isn't for that one, on either side
--   usual = army              whom it is fought against unless the player picks somebody else
--   brings = 0.5              a run of waves for which the player musters a force, of so much of the size. pick_place: he picks the place
--   how = { sentences }       the rules in a few sentences: its page shows them, and so does the panel S.how asks for at the start
--   place, maps               where it is, if not where data/modes.lua says. given = true: the player doesn't muster for it
--   lost(c, m)                the sentence when the command post is lost
-- With waves they are played as Last Redoubt (lua/modes/last_redoubt.lua asks for these):
--   waves = n                 won after so many, unless ends = false. endless = true: no number, only the score
--   won(c, m)                 the sentence for it
--   post, relay, keep         the names of the command post and the relays, and the line about the post. relays = false: there are none
--   post_y                    how far down the map the post is. held = false: losing it doesn't end the battle
--   pays(c, m)                what comes in each minute, in place of the relays'
--   changes = false           no new conditions during the run
--   wave(c, m, n), force(c, m, n, list), over(c, m, n)       a wave begins, who is in it, and it is beaten
--   status(c, m)              the second line at the top
-- Without waves they are a battle of the type "trial":
--   middle = false            nobody wins by holding the middle for three minutes
--   gone(c, m, side)          a side has nobody left: "win", "loss" or false. Nothing: the usual
--   targets(c, m, side, goal) what the machine sees to
local W = MnB40k
local LR = require("mud_and_blood_40000/modes/last_redoubt")
local S = require("mud_and_blood_40000/modes/special_kit")
local M = { kit = S }
local OWNER = W.id("special")
local HOLD = 180                     -- seconds in the middle that win a trial
local floor = math.floor

-- The four lists, in the order of the page. rows: their table in data/modes.lua. what: how a rule's id begins.
M.KINDS = {
  { id = "scenarios", rows = "scenarios", what = "scenario_", name = "Scenarios", text = "Sixteen battles for one particular place, each with its own story and ending." },
  { id = "standing_orders", rows = "standing_orders", what = "order_", name = "Standing Orders", text = "Thirty-two challenges with one unusual rule each, and a medal for every one." },
  { id = "long_vigil", rows = "nights", what = "vigil_", name = "The Long Vigil", text = "One night among nine million graves, with five lamps and thirty waves." },
  { id = "live_events", rows = "live_events", what = "event_", name = "Live events", text = "Twelve events, one for each month, with a ribbon and a piece of equipment to win." },
}
function M.kind(id) for _, k in ipairs(M.KINDS) do if k.id == id then return k end end end
--- The rows of a list in the design's order.
function M.rows(kind)
  local out = {}
  for _, row in pairs(W.data("modes")[M.kind(kind).rows]) do out[#out + 1] = row end
  table.sort(out, function(a, b) return a.nr < b.nr end)
  return out
end
local all = {}
--- Makes the rules of one: kind and id as in data/modes.lua.
function M.rule(kind, id, def)
  assert(W.data("modes")[M.kind(kind).rows][id], id)
  def.kind, def.row = kind, id
  local name = M.kind(kind).what .. id
  all[name] = def
  W.condition(name, def)
  return def
end
--- Rules that no page lists: another one uses them in its place, turned(army) = their name. def has its own kind and row.
function M.hidden(name, def)
  all[name] = def
  W.condition(name, def)
end
function M.rules_of(kind, id) return all[M.kind(kind).what .. id] end
--- The name a player knows, for the rules of a battle. nil when there are none.
function M.name(rules)
  local def = all[rules or ""]
  return def and W.data("modes")[M.kind(def.kind).rows][def.row].name
end

local ruled = LR.ruled
local function running() return W.conditions.rules() ~= nil and W.missions.now() ~= nil end

W.battle_type("trial", {
  deal = function(o, side, list) ruled("deal", o, side, list) end,
  setup = function(m)
    if ruled("middle") ~= false then
      m.add_zone({ id = "middle", name = ruled("middle_name") or "The middle", at = "second", take = 10 })
      for _, side in ipairs({ "allied", "axis" }) do
        m.add("hold", {
          id = "middle_" .. side, side = side, zones = { "middle" }, seconds = HOLD,
          text = { "Hold the middle of the map for three minutes in all.", "Don't let the enemy hold the middle for three minutes." },
          wins = { "You held the middle of the map for three minutes.", "The enemy held the middle of the map for three minutes." },
        })
      end
    end
    ruled("setup", m)
  end,
  gone = function(m, side)
    local how = ruled("gone", m, side)
    if how == nil then return end
    if how == false then return false end
    return how == "win" and "allied" or "axis", { how == "win" and ruled("won", m) or "Nobody on the other side can fight any more.", "Nobody in your army can fight any more." }
  end,
  goals = function(m, side, goal) ruled("targets", m, side, goal) end,
})

-- What waits for the ground to be there is done once by each type, and here the medal and the ribbon that a win is worth.
W.on("battle_start", function(fresh)
  local def = W.conditions.rules()
  if not def then return end
  for _, spot in ipairs({ true, false }) do
    local n = 0
    for _, b in ipairs(def.buttons or {}) do
      if (b.spot == true) == spot then
        n = n + 1
        for _, type in ipairs({ "trial", "last_redoubt" }) do QM.Hud.button(W.id(type .. (spot and "_spot" or "_act") .. n), { label = b.label, name = b.label, text = b.text }) end
      end
    end
  end
  local m = W.missions.now()
  if not (fresh and m) then return end
  if def.kind == "standing_orders" then m.count("medal", def.row)
  elseif def.kind == "live_events" then m.count("ribbon", def.row) end
end, OWNER)

local function button_of(spot, n)
  local def, c = W.conditions.rules()
  local k = 0
  for _, b in ipairs(def and def.buttons or {}) do
    if (b.spot == true) == spot then
      k = k + 1
      if k == n then return b, c end
    end
  end
end
local KEYS = { spot = { "u", "i" }, act = { "o", "l" } }
for _, type in ipairs({ "trial", "last_redoubt" }) do
  for what, keys in pairs(KEYS) do
    for i, key in ipairs(keys) do
      local spot = what == "spot"
      S.Panel.button(type, what .. i, {
        order = (spot and 10 or 20) + i, label = "Order", key = key, target = spot and 60 or nil,
        valid = spot and function(t)
          local b, c = button_of(true, i)
          if b and b.valid then return b.valid(c, W.missions.now(), t) end
          return b ~= nil
        end or nil,
        shown = function()
          local b, c = button_of(spot, i)
          return b ~= nil and running() and (not b.shown or b.shown(c, W.missions.now()) == true)
        end,
        press = function(t)
          local b, c = button_of(spot, i)
          if b then return b.press(c, W.missions.now(), t) end
        end,
      })
    end
  end
end

-- Picking one. --------------------------------------------------------------------------------------------------------------------
local function store() return W.store("special") end
local function has(list, id) for _, row in ipairs(list) do if row.id == id then return true end end return false end
--- Whether an army can play it, and why not.
function M.may(kind, id, army, enemy)
  local def = M.rules_of(kind, id)
  if def.never and (def.never == army or def.never == enemy) then
    return false, "You can't play this one with or against the " .. W.armies[def.never].name .. "."
  end
  return true
end
--- What the page shows: { kind, id, army, origin, enemy, from, size, level, seed, own = whether the force was mustered, entries, cards }.
function M.current()
  local Sk, s = W.modes.skirmish, store()
  local p = s.page or { kind = "scenarios", size = 600, level = 2 }
  s.page = p
  local rows = M.rows(p.kind)
  if not has(rows, p.id) then p.id = rows[1].id end
  local def, row = M.rules_of(p.kind, p.id), W.data("modes")[M.kind(p.kind).rows][p.id]
  local armies = Sk.armies()
  if not has(armies, p.army) then p.army, p.origin = has(armies, W.records.last()) and W.records.last() or armies[1].id, nil end
  if not has(Sk.of("origins", p.army), p.origin) then p.origin, p.own = Sk.of("origins", p.army)[1].id, nil end
  local fixed = def.enemy and def.enemy(p.army)
  if fixed and has(armies, fixed) then p.enemy, p.fixed = fixed, true else p.fixed = nil end
  if not has(armies, p.enemy) or p.enemy == def.never then
    p.enemy = nil
    for _, a in ipairs(armies) do if a.id ~= p.army and a.id ~= def.never then p.enemy = a.id end end
    p.enemy = p.enemy or p.army
  end
  if not has(Sk.of("origins", p.enemy), p.from) then p.from = Sk.of("origins", p.enemy)[1].id end
  if p.entries and not W.muster.known(p.entries) then p.own, p.entries = nil, nil end
  p.seed, p.row, p.def = p.seed or love.math.random(999999), nil, nil
  p.maps = nil
  return p, def, row
end
--- Another one is picked. A scenario brings the army it is written for.
function M.pick(kind, id)
  local p = M.current()
  if p.kind ~= kind or p.id ~= id then p.own = nil end
  id = id or M.rows(kind)[1].id
  p.kind, p.id = kind, id
  local row = W.data("modes")[M.kind(kind).rows][id]
  if row.army and row.army ~= p.army and W.armies[row.army] and #W.armies[row.army].problems == 0 then p.army, p.origin, p.own = row.army, nil, nil end
  local usual = M.rules_of(kind, id).usual
  if usual and usual ~= p.army then p.enemy, p.from = usual, nil end
  return M.current()
end
--- Its rules in sentences, for an army, or nil: { sentences }.
function M.how(p)
  local def = M.rules_of(p.kind, p.id)
  local name = def.turned and def.turned(p.army)
  return (name and all[name] or def).how
end
--- Whether the player musters his own force for it.
function M.musters(def) return def.brings ~= nil or not def.waves and not def.endless and not def.given end
local function points_of(def, p) return floor((def.size or p.size) * (def.brings or 1)) end
--- The places where one map can have six conditions of its own at once, for the rules that ask for one (pick_place):
--- { id, name, text, map, six = ids }.
local six = {}
function M.places(army, enemy)
  local key = army .. "/" .. enemy
  if six[key] then return six[key] end
  local out = {}
  for _, place in ipairs(W.modes.skirmish.places()) do
    for _, map in ipairs(W.modes.skirmish.maps(place.id, "trial")) do
      local spec, own = { place = place.id, map = map.id, type = "trial", size = 600, conditions = {}, sides = { allied = { army = army }, axis = { army = enemy } } }, {}
      for id, row in pairs(W.data("conditions")) do if row.place == place.id and W.conditions.fits(id, spec) then own[#own + 1] = id end end
      if #own >= 6 and (not out[#out] or out[#out].id ~= place.id) then
        table.sort(own)
        out[#out + 1] = { id = place.id, name = place.name, text = place.text, map = map.id, six = { unpack(own, 1, 6) } }
      end
    end
  end
  six[key] = out
  return out
end

local function random_of(seed)
  local s = seed % 2147483646 + 1
  for _ = 1, 4 do s = s * 48271 % 2147483647 end            -- small seeds are near each other at first
  return function(n)
    s = s * 48271 % 2147483647
    return n and floor(s / 2147483647 * n) + 1 or s / 2147483647
  end
end
local function map_for(def, row, random)
  local list = W.modes.skirmish.maps(def.place or row.place, "trial")
  if def.maps then
    local own = {}
    for _, map in ipairs(W.modes.skirmish.maps(nil, "trial")) do for _, id in ipairs(def.maps) do if id == map.id then own[#own + 1] = map end end end
    if own[1] then list = own end
  end
  if not list[1] then list = W.modes.skirmish.maps(nil, "trial") end
  return list[random(#list)].id
end
--- The spec of what the page shows.
function M.spec(p)
  local name = M.kind(p.kind).what .. p.id
  name = all[name].turned and all[name].turned(p.army) or name
  local def, row, random, Sk = all[name], W.data("modes")[M.kind(p.kind).rows][p.id], random_of(p.seed), W.modes.skirmish
  local size, spec = def.size or p.size, nil
  local map = map_for(def, row, random)
  if def.waves or def.endless then
    spec = LR.spec({ army = p.army, origin = p.origin, enemy = p.enemy, from = p.from, start = "last_redoubt", map = map, size = size, level = p.level, seed = p.seed, along = {} })
    if def.changes == false then spec.conditions = {} end
    if def.brings then
      local points = points_of(def, p)
      spec.sides.allied.force = p.own and p.entries or W.muster.suggest(p.army, p.origin, points)
    end
  else
    spec = {
      type = "trial", map = map, seed = p.seed, size = size, conditions = {}, data = {},
      sides = {
        allied = { army = p.army, origin = p.origin, cards = W.records.hand(p.army), force = p.own and p.entries or W.muster.suggest(p.army, p.origin, size) },
        axis = { army = p.enemy, origin = p.from, points = floor(size * Sk.LEVELS[p.level].share), level = p.level },
      },
    }
  end
  spec.mode, spec.place, spec.data.rules = p.kind, def.place or row.place, name
  spec.data.place = def.pick_place and p.where or nil
  if def.spec then def.spec(spec, random) end
  return spec
end
--- Starts it. false and why not.
function M.begin(p)
  local ok, why = M.may(p.kind, p.id, p.army, p.enemy)
  if not ok then return false, why end
  if p.kind == "live_events" and not M.events.on(p.id) then return false, "This event isn't running now." end
  if M.rules_of(p.kind, p.id).games then
    local q = {}
    for k, v in pairs(p) do q[k] = v end
    q.kind, q.id, q.own = "standing_orders", M.events.next_order(p.army).id, nil
    local spec = M.spec(q)
    spec.data.games = true
    return W.battle.start(spec)
  end
  return W.battle.start(M.spec(p))
end
--- The force for it, on the muster page.
function M.muster(p)
  local def = M.rules_of(p.kind, p.id)
  local size = points_of(def, p)
  W.ui.open("muster", {
    army = p.army, origin = p.origin, size = size, entries = p.own and p.entries or W.muster.suggest(p.army, p.origin, size),
    cards = W.records.hand(p.army), limits = W.modes.skirmish.limits(p.army),
    done = function(entries, cards)
      p.own, p.entries = true, entries
      W.records.hand(p.army, cards)
      W.ui.back()
    end,
  })
end

for _, k in ipairs(M.KINDS) do
  W.battle.mode(k.id, {
    profile = "battle", name = k.name, text = k.text,
    home = function()
      if not store().page then store().page = { kind = k.id, size = 600, level = 2 } end
      if store().page.kind ~= k.id then M.pick(k.id) end
      -- The event that is running is what he has come for.
      local on = k.id == "live_events" and M.events.now()
      if on then M.pick(k.id, on.id) end
      W.ui.open("special")
    end,
    done = function(result)
      local p = M.current()
      p.seed = love.math.random(999999)
      M.events.order_done(result)
      W.ui.open("special")
      W.ui.open("debrief", { result = result, army = result.spec.sides.allied.army })
    end,
  })
end

M.events = {}
W.special = M
for _, name in ipairs({ "scenarios", "standing_orders", "long_vigil", "live_events" }) do require("mud_and_blood_40000/modes/" .. name)(M, S) end
return M
