-- The standalone modes: Last Redoubt, scenarios, Standing Orders, Skirmish, Breach Line and The Long Vigil.
local W = MnB40k
local M = {}
require("mud_and_blood_40000/modes/records")

local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end
local function has(list, id)
  for _, v in ipairs(list or {}) do if v == id then return true end end
  return false
end
--- What data/<name>.lua has and a test says yes to, in the design's order.
local function rows(name, test)
  local out = {}
  for _, row in pairs(W.data(name)) do if test(row) then out[#out + 1] = row end end
  table.sort(out, function(a, b) return a.nr < b.nr end)
  return out
end

-- Skirmish: one battle, set up by hand. What can be picked is what has been built. ----------------------------------------------
local S = {}
M.skirmish = S
S.SIZES = {
  { points = 200, name = "Patrol", text = "One or two groups on each side. It's over in about ten minutes and good for learning an army." },
  { points = 400, name = "Clash", text = "A few groups on each side, with no room for the heaviest vehicles." },
  { points = 600, name = "Battle", text = "The normal size, where an army can bring a bit of everything." },
  { points = 900, name = "War", text = "Large forces, with heavy vehicles on both sides." },
  { points = 1200, name = "Apocalypse", text = "The largest size, with reserves arriving all through the battle." },
}
S.LEVELS = {
  { name = "Easy", share = 0.75 }, { name = "Normal", share = 1 }, { name = "Hard", share = 1.25 },
}
S.SLOTS = { "ground", "situation", "forces" }
local SEEDS = 999999
local SHIP_CARDS = 5

--- The packs that can be played.
function S.armies()
  local out = {}
  for _, pack in pairs(W.armies) do if #pack.problems == 0 then out[#out + 1] = pack end end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end
function S.of(name, army) return rows(name, function(row) return row.army == army end) end
--- The maps there are, or those of a place, on which this type of battle can be fought.
function S.maps(place, type)
  local own
  if place then
    own = {}
    for _, site in pairs(W.data("places")[place].sites) do for _, id in ipairs(site.maps or {}) do own[id] = true end end
  end
  return rows("maps", function(map) return QM.Maps.find(W.id(map.id)) ~= nil and (not own or own[map.id] == true) and W.missions.fits(type, map.id) end)
end
function S.places() return rows("places", function(place) return #S.maps(place.id) > 0 end) end
--- The types of battle an army can fight.
function S.types(army)
  return rows("battles", function(b) return W.battle_types[b.id] ~= nil and (not b.armies or has(b.armies, army)) end)
end
--- The conditions of a slot that can come up in this battle beside the others it has.
function S.conditions(spec, slot)
  local tags = {}
  for _, id in ipairs(spec.conditions) do
    local c = W.data("conditions")[id]
    if c.slot ~= slot then tags[c.tag] = true end
  end
  return rows("conditions", function(c) return c.slot == slot and not tags[c.tag] and W.conditions.fits(c.id, spec) end)
end
--- The condition a battle has in a slot, or nil.
function S.condition(spec, slot)
  for _, id in ipairs(spec.conditions) do if W.data("conditions")[id].slot == slot then return id end end
end
function S.set_condition(spec, slot, id)
  local out = {}
  for _, s in ipairs(S.SLOTS) do
    local one = s == slot and id or s ~= slot and S.condition(spec, s)
    if one then out[#out + 1] = one end
  end
  spec.conditions = out
end
--- What the player's force can be made of, for the muster page: every unit, and the support cards that his grade has brought him.
--- conditions: those of the battle, which can change what somebody costs. map: leaves out the cards that are of no use there.
function S.limits(army, conditions, map)
  local limits = { cards = {}, prices = W.conditions.prices(conditions) }
  for _, id in ipairs(W.muster.cards(army, W.records.grade(army))) do
    if W.cards.card(id) and (not map or W.decks.reaches(map, id)) then table.insert(limits.cards, id) end
  end
  -- So little of what he has is of use inside a ship that he gets some for it that he would have later.
  for _, id in ipairs(map and W.decks.ship(map) and W.muster.cards(army, 8) or {}) do
    if #limits.cards < SHIP_CARDS and W.cards.card(id) and W.decks.reaches(map, id) and not has(limits.cards, id) then table.insert(limits.cards, id) end
  end
  return limits
end
local function first_cards(side, map)
  local deck = S.limits(side.army, nil, map).cards
  if side.cards then
    local out = {}
    for _, id in ipairs(side.cards) do if has(deck, id) and #out < 6 then out[#out + 1] = id end end
    return out
  end
  return { unpack(deck, 1, 6) }
end

--- The commanders the player may be with an army, once he has the medals for it, and one of them by his id.
function S.commanders(army)
  return W.records.unlocked(army, "commanders") and rows("commanders", function(row) return row.army == army and (W.armies[army].commanders or {})[row.id] ~= nil end) or {}
end
function S.commander(army, id) for _, row in ipairs(S.commanders(army)) do if row.id == id then return row end end end
--- What a side has to spend. Some conditions change it, and some types of battle give the enemy more or less.
function S.points(spec, side)
  return math.floor(W.conditions.points(spec, side) * (side == "axis" and W.missions.strength(spec, side) or 1))
end

local function one_of(list, id)
  for _, row in ipairs(list) do if row.id == id then return id end end
  return list[1] and list[1].id
end
--- Makes something that can be fought out of whatever is there: what isn't allowed or isn't known goes. The player's own force
--- (spec.data.own) stays as long as it is allowed, and else he gets the one that is suggested.
function S.fix(spec)
  spec = spec or {}
  spec.mode, spec.data = "skirmish", spec.data or {}
  spec.sides = spec.sides or { allied = {}, axis = { army = "orks" } }
  local ours, theirs = spec.sides.allied, spec.sides.axis
  local size = spec.size == nil and W.records.new_player() and 1 or 3
  for i, s in ipairs(S.SIZES) do if s.points == spec.size then size = i end end
  if ours.commander and not S.commander(ours.army, ours.commander) then ours.commander = nil end
  spec.size, spec.seed = S.SIZES[size].points, spec.seed or love.math.random(SEEDS)
  for _, side in pairs(spec.sides) do
    local army = one_of(S.armies(), side.army)
    if army ~= side.army then side.cards, side.force, side.template = nil, nil, nil end
    side.army, side.origin = army, one_of(S.of("origins", army), side.origin)
  end
  theirs.level = S.LEVELS[theirs.level] and theirs.level or 2
  theirs.points = math.floor(spec.size * S.LEVELS[theirs.level].share)
  if theirs.template and one_of(S.of("templates", theirs.army), theirs.template) ~= theirs.template then theirs.template = nil end
  if spec.place and not (W.data("places")[spec.place] and S.maps(spec.place)[1]) then spec.place = nil end
  spec.type = one_of(S.types(ours.army), spec.type)
  if not S.maps(spec.place, spec.type)[1] then spec.place = nil end
  spec.map = one_of(S.maps(spec.place, spec.type), spec.map)
  local wanted = spec.conditions or {}
  spec.conditions = {}
  for _, id in ipairs(wanted) do
    local c = W.data("conditions")[id]
    if c and not S.condition(spec, c.slot) and one_of(S.conditions(spec, c.slot), id) == id then S.set_condition(spec, c.slot, id) end
  end
  ours.cards = first_cards(ours, spec.map)
  local limits = { prices = W.conditions.prices(spec.conditions) }
  if not (spec.data.own and ours.force and not W.muster.check(ours.force, ours.army, ours.origin, S.points(spec, "allied"), nil, limits)[1]) then
    spec.data.own, ours.force = nil, W.muster.suggest(ours.army, ours.origin, S.points(spec, "allied"), limits)
  end
  return spec
end

--- Everything at random.
function S.random()
  local function any(list) return list[love.math.random(#list)] end
  local spec = { size = any(S.SIZES).points, sides = {} }
  for _, side in ipairs({ "allied", "axis" }) do
    local army = any(S.armies()).id
    spec.sides[side] = { army = army, origin = any(S.of("origins", army)).id }
  end
  local axis = spec.sides.axis
  axis.level, axis.template = love.math.random(#S.LEVELS), any(S.of("templates", axis.army)).id
  spec.place = any(S.places()).id
  spec.map = any(S.maps(spec.place)).id
  spec.type = any(S.types(spec.sides.allied.army)).id
  S.fix(spec)
  spec.conditions = {}
  for i, c in ipairs(W.conditions.draw(spec)) do spec.conditions[i] = c.id end
  return S.fix(spec)
end

--- The battle as a text to share: "whb1/", twelve parts, and the player's force as W.muster.save gives it.
function S.code(spec)
  local ours, theirs = spec.sides.allied, spec.sides.axis
  local parts = { "whb1", spec.type, spec.map, spec.place or "", spec.seed, spec.size, table.concat(spec.conditions, "+"),
    theirs.army, theirs.origin, theirs.template or "", theirs.level, table.concat(ours.cards, "+") }
  return (table.concat(parts, "/"):gsub("_", "-")) .. "/" .. W.muster.save(ours.army, ours.origin, ours.force)
end
--- A battle of a campaign as one of ours, to share or to try another way: the same map, enemy and conditions, with a force of the
--- same units. What only a campaign has stays there: its characters, gifts, equipment, and what earlier battles have changed.
function S.from(spec)
  local out = { type = spec.type, map = spec.map, place = spec.place, seed = spec.seed % SEEDS + 1, conditions = copy(spec.conditions), data = { own = true }, sides = {} }
  for _, s in ipairs(S.SIZES) do if not out.size or out.size < spec.size then out.size = s.points end end
  local there = false
  for _, m in ipairs(S.maps(out.place, out.type)) do there = there or m.id == out.map end
  if not there then out.place = nil end
  local ours, theirs, force = spec.sides.allied, spec.sides.axis, {}
  local heroes = W.data("characters")
  for _, e in ipairs(ours.force) do
    if not heroes[e.unit] then
      local with = {}
      for _, id in ipairs(e.with or {}) do if not heroes[id] then with[#with + 1] = id end end
      force[#force + 1] = { unit = e.unit, n = e.n, leader = not heroes[e.leader or ""] and e.leader or nil, with = with[1] and with or nil, weapon = e.weapon, reserve = e.reserve }
    end
  end
  local share = theirs.points / spec.size
  out.sides.allied = { army = ours.army, origin = ours.origin, cards = ours.cards, force = force }
  out.sides.axis = { army = theirs.army, origin = theirs.origin, template = theirs.template, level = share < 0.9 and 1 or share > 1.1 and 3 or 2 }
  return S.fix(out)
end
--- Puts the code of a campaign's battle on the clipboard, and gives a sentence about it.
function S.share(spec)
  love.system.setClipboardText(S.code(S.from(spec)))
  return "The code is on the clipboard. Paste it on the Skirmish page to try this battle there."
end
--- The battle in such a text, or nil and a sentence that says why not.
function S.read(text)
  local parts, at = {}, 1
  text = tostring(text):lower():gsub("%s", "")
  for part, after in text:gmatch("([^/]*)/()") do
    if #parts == 12 then break end
    parts[#parts + 1], at = part:gsub("%-", "_"), after
  end
  if parts[1] ~= "whb1" or #parts < 12 then return nil, "This isn't the code of a battle." end
  local army, origin, force = W.muster.code(text:sub(at))
  if not army then return nil, origin end
  local function list(part)
    local out = {}
    for id in part:gmatch("[^+]+") do out[#out + 1] = id end
    return out
  end
  local function some(part) return part ~= "" and part or nil end
  local spec = {
    type = parts[2], map = parts[3], place = some(parts[4]), seed = tonumber(parts[5]:match("^%d+$")), size = tonumber(parts[6]),
    conditions = list(parts[7]), data = { own = true },
    sides = {
      allied = { army = army, origin = origin, cards = list(parts[12]), force = force },
      axis = { army = parts[8], origin = parts[9], template = some(parts[10]), level = tonumber(parts[11]) },
    },
  }
  -- A card that he hasn't got yet stays out, and the rest of the battle is as it was.
  local known, mine = W.muster.cards(army, 8), {}
  for _, id in ipairs(spec.sides.allied.cards) do if not has(known, id) or has(S.limits(army).cards, id) then mine[#mine + 1] = id end end
  spec.sides.allied.cards = mine
  local fixed = S.fix(copy(spec))
  if not spec.seed or not spec.size or not spec.sides.axis.level or S.code(fixed) ~= S.code(spec) then
    return nil, "This battle has something in it that isn't allowed or isn't in this version."
  end
  return fixed
end

--- The battle the page shows. It is kept with the mode's profile.
function S.current()
  local store = W.store("skirmish")
  store.spec = S.fix(store.spec)
  return store.spec
end
function S.keep(spec) W.store("skirmish").spec = spec end

W.battle.mode("skirmish", {
  profile = "skirmish", name = "Skirmish", text = "One battle, set up the way you want it.",
  home = function() W.ui.open("skirmish") end,
  done = function(result)
    -- The next battle isn't the same one again: the page after this one has a button for that.
    S.current().seed = love.math.random(SEEDS)
    W.ui.open("skirmish")
    W.ui.open("debrief", { result = result, army = result.spec.sides.allied.army })
  end,
})

-- The campaign: one at a time, in a profile of its own. Its rules are campaign.lua's, and here is what is kept of it and which
-- page comes when. W.store("campaign") = { c, turn, battle, after }: the campaign, as it stood when the turn began, as it stood
-- before the battle with that battle's spec, and what has just happened, until the player has read it.
local K = {}
M.campaign = K
K.LEVELS = S.LEVELS

local function book() return W.store("campaign") end
--- The campaign that is being played, or nil, and the news of the last battle or turn while they haven't been read.
function K.current() return book().c, book().after end
--- Writes it to the disk. Called after everything that changes it.
function K.save() QM.Mode.save() end

-- Everything that is kept of it, for this version of the mod.
local function mend()
  local b, C = book(), W.campaign
  for _, c in ipairs({ b.c or false, b.turn or false, b.battle and b.battle.c or false }) do if c then C.mend(c) end end
  if b.after and b.after.kind == "battle" and not b.after.result then b.after = nil end
  if b.decide and not (b.c and C.offer(b.c, b.decide.spec.data.offer)) then b.decide = nil end
end
--- Why the campaign can't go on now, as a sentence, or nil: one of its armies isn't there.
function K.away()
  for _, side in pairs(book().c and book().c.sides or {}) do
    local pack = W.armies[side.army]
    if not pack then return "One of its armies isn't here any more." end
    if pack.problems[1] then return pack.problems[1] end
  end
end

--- Opens the page the campaign is at: the start of one, what has just happened, an event, or the map.
function K.show()
  local b = book()
  local c = b.c
  W.records.note_campaign(c)
  W.ui.close()
  if not c then return W.ui.open("campaign_start") end
  if K.away() then return W.ui.open("campaign_away") end
  if not b.after and (not b.turn or b.turn.turn ~= c.turn) then b.turn, b.battle = copy(c), nil end
  K.save()
  W.ui.open("war_map", { army = c.army })
  if b.decide then W.ui.open("story_choice", { army = c.army })
  elseif (not b.after or b.after.kind == "start") and (b.act or 0) < c.act and not c.over and W.campaign.act_text(c) then W.ui.open("story_act", { army = c.army })
  elseif b.after then W.ui.open("what_changed", { army = c.army })
  elseif c.over then W.ui.open("war_over", { army = c.army })
  elseif c.event then W.ui.open("came_up", { army = c.army }) end
end

--- Whom an army fights when nothing else is said: the other armies that can be played, or itself.
local function enemies_of(army)
  local out = {}
  for _, pack in ipairs(S.armies()) do if pack.id ~= army and #out < 2 then out[#out + 1] = { army = pack.id } end end
  if not out[1] then out[1] = { army = army } end
  return out
end
--- What has happened stays on its page until the player goes on from there.
local function tell(after)
  local b = book()
  after.news, after.changes = b.c.news, b.c.changes
  if after.result or after.news[1] or after.changes[1] then b.after = after end
  K.show()
end
function K.go_on()
  book().after = nil
  K.show()
end

--- The armies that an army's written story is fought against, or nil when it isn't here or one of them can't be played.
function K.story(army)
  local story, out = W.campaign.story(army), {}
  for _, op in ipairs(story and story.list or {}) do
    if op.enemy and op.enemy ~= army and not has(out, op.enemy) then
      if not W.armies[op.enemy] or #W.armies[op.enemy].problems > 0 then return nil end
      out[#out + 1] = op.enemy
    end
  end
  return story and out or nil
end
--- A new campaign, in place of the one there was. false and why not. options: army, origin, goal, length, difficulty, and
--- mode = "story" for the army's written one, which has no goal.
function K.begin(options)
  local o = copy(options)
  local against = o.mode == "story" and K.story(o.army)
  if o.mode == "story" and not against then return false, "The story of this army can't be played here." end
  o.mode, o.enemies, o.seed = o.mode or "custom", against or o.enemies or enemies_of(o.army), o.seed or love.math.random(2147483646)
  local c, why = W.campaign.new(o)
  if not c then return false, why end
  local b = book()
  W.records.hand_over(c)
  b.c, b.turn, b.battle, b.after, b.decide, b.act = c, nil, nil, nil, nil, nil
  tell({ kind = "start" })
  return true
end
--- Forgets the campaign there is.
function K.drop()
  local b = book()
  b.c, b.turn, b.battle, b.after, b.decide, b.act = nil, nil, nil, nil, nil, nil
  K.show()
end
--- The page of an act has been read.
function K.act_read()
  local b = book()
  b.act = b.c.act
  K.show()
end
--- After a story has ended: back to where it split, to play the other side of it.
function K.other_side()
  local b = book()
  local back = W.campaign.other_side(b.c)
  if not back then return end
  b.c, b.turn, b.battle, b.after, b.decide, b.act = back, nil, nil, nil, nil, back.act
  K.show()
end

--- The battle of this turn that the player has picked, or nil. After its briefing there is no other one.
function K.taken()
  local c = book().c
  return c and c.taken and W.campaign.offer(c, c.taken) or nil
end
--- Picks a battle, and opens its briefing. An event has to be answered before.
function K.take(offer)
  local c = book().c
  if c.event then return W.ui.open("came_up", { army = c.army }) end
  if K.taken() and c.taken ~= offer.id then return end
  c.taken = offer.id
  K.save()
  W.ui.open("briefing", { army = c.army, offer = offer.id })
end
--- Nobody fights this turn.
function K.rest()
  local c = book().c
  if c.event then return W.ui.open("came_up", { army = c.army }) end
  if K.taken() or not W.campaign.rest(c) then return end
  tell({ kind = "rest" })
end
--- What the player picks for the event.
function K.answer(choice)
  if W.campaign.answer(book().c, choice) then tell({ kind = "event" }) end
end
--- The war goes on after its last battle.
function K.play_on()
  if W.campaign.play_on(book().c) then tell({ kind = "rest" }) end
end

--- The support cards for a campaign's battle: those the army has from the start, and one that somebody owes you.
local function deck(c, offer)
  local out = {}
  for _, m in ipairs(offer.mods) do
    if m.side == "allied" and m.id == "no_cards" then return {} end
    if m.side == "allied" and m.id == "card" and m.card and W.cards.card(m.card) and not has(out, m.card) then out[#out + 1] = m.card end
  end
  for _, id in ipairs(W.muster.cards(c.army, W.records.grade(c.army))) do if W.cards.card(id) and not has(out, id) then out[#out + 1] = id end end
  return out
end
--- The result of a battle that leaves something to decide, and its offer. nil when there is none.
function K.undecided()
  local b = book()
  if b.decide then return b.decide, W.campaign.offer(b.c, b.decide.spec.data.offer) end
end
-- Puts the result of a battle into the campaign.
local function apply(result)
  if W.campaign.apply(book().c, result.spec.data.offer, result) then tell({ kind = "battle", result = result }) else K.show() end
end
--- What the player has decided: after a battle, or before one, and then the muster comes.
function K.decide(choice)
  local b = book()
  local result = b.decide
  if result then
    b.decide, result.data = nil, result.data or {}
    result.data.choice = choice
    return apply(result)
  end
  local offer = K.taken()
  offer.choice = choice
  K.save()
  W.ui.back()
  K.muster(offer)
end
--- The muster for a battle of the campaign. The battle starts from there. What has to be decided before comes first.
function K.muster(offer)
  local C, c = W.campaign, book().c
  if offer.choices and offer.choices[1] and not offer.choice then
    if offer.choices[2] then return W.ui.open("story_choice", { army = c.army, offer = offer.id }) end
    offer.choice = offer.choices[1].id
  end
  local m, cards = C.muster(c, offer), deck(c, offer)
  m.limits.cards = cards
  -- What he had put together before he went back a page is still there.
  local draft = offer.draft
  W.ui.open("muster", {
    army = c.army, origin = c.sides.you.origin, size = m.size, entries = draft and draft.entries or C.force(c, offer), cards = draft and draft.cards or { unpack(cards, 1, 6) }, limits = m.limits, start = true,
    tanks = C.tanks(c, offer), about = function(...) W.ui.battle_about(c, offer, ...) end,
    keep = function(entries, picked) offer.draft = entries[1] and { entries = entries, cards = picked } or nil end,
    done = function(entries, picked) K.fight(offer, entries, picked) end,
  })
end
-- One that can't be started leaves the turn as it was, with every battle of it to choose from.
local function start(spec)
  local ok, why = W.battle.start(spec)
  if ok then return end
  book().c.taken = nil
  K.show()
  W.ui.tell("THE BATTLE CAN'T BE FOUGHT", why)
end
--- Starts the battle. The campaign as it is now is kept, to come back to after a defeat.
function K.fight(offer, entries, cards)
  local b = book()
  offer.draft = nil
  b.battle = { c = copy(b.c), spec = W.campaign.spec(b.c, offer, { force = entries, cards = cards }) }
  b.battle.spec.data.story = W.campaign.story_facts(b.c, offer)
  K.save()
  start(b.battle.spec)
end
--- After a defeat: the same battle again, or back to where the turn began.
function K.fight_again()
  local b = book()
  if not b.battle then return end
  b.c, b.after = copy(b.battle.c), nil
  K.save()
  start(b.battle.spec)
end
function K.turn_again()
  local b = book()
  if not b.turn then return end
  b.c, b.battle, b.after, b.decide = copy(b.turn), nil, nil, nil
  K.show()
end

W.battle.mode("campaign", {
  profile = "campaign", name = "Campaign", text = "A war over thirteen places that goes on between your battles.", mend = mend,
  home = function()
    K.show()
    if K.away() then return end
    W.hub.resume()
    -- The main menu may want one of its pages at once.
    if K.first and book().c then W.ui.open(K.first, { army = book().c.army }) end
    K.first = nil
  end,
  done = function(result)
    local b, C = book(), W.campaign
    local offer = b.c and C.offer(b.c, result.spec.data.offer)
    if offer and offer.op and not offer.choice and not (result.data and result.data.choice) and C.choices(b.c, offer, result.outcome == "win")[2] then
      b.decide = result
      K.show()
    elseif offer then apply(result) else K.show() end
    if b.after or b.decide then W.ui.open("debrief", { result = result, army = result.spec.sides.allied.army, on = not b.decide or "DECIDE" }) end
  end,
})

-- The modes with files of their own.
for _, name in ipairs({ "last_redoubt", "breach_line", "special" }) do M[name] = require("mud_and_blood_40000/modes/" .. name) end

return M
