-- The rules of a campaign: a new one, its turns, and what a battle changes. No drawing, no battle, nothing of the game.
--
-- A campaign is one plain table `c`, saved whole with W.store. Every function takes it, and all chance comes from streams
-- kept in it, so the same seed and the same answers give the same campaign. A turn goes like this:
--
--   c = C.new({ army = "guard", length = "normal" })        its first turn has begun: c.offers, maybe c.event
--   C.answer(c, choice)                                     when there is an event. It can cost the turn, and then there are new offers
--   spec = C.spec(c, offer, { force, cards, choice })       a battle for W.battle.start
--   C.apply(c, offer, result)  or  C.rest(c)                what it changed, the enemies' turn, and the next one begins
--
-- c.news holds the lines about what has changed, c.changes the totals, c.log the whole war. C.last_battle(c) says what
-- will stand on the map at the end, and c.over how it ended. The parts are in lua/campaign/.
local W = MnB40k
local C = {}
-- These rules run for a few thousandths of a second between two battles. Compiling them would take longer than that.
if jit then jit.off(true, true) end

-- How the acts share the turns, of 80. A shorter or longer campaign has the same shares.
local ACT_SHARE = {}
for i, act in ipairs(W.data("campaign").acts) do ACT_SHARE[i] = act.battles end
-- A short campaign has room for this many story battles an act, twenty in all.
local SHORT_ROOM = { 6, 6, 4, 4 }
local SHORT = W.data("campaign").lengths.short
-- What a lost battle does when it was never fought.
C.SKIPPED = 0.5
-- Lines about the war that are kept: the newest of an endless campaign.
local LOG_LINES = 1500

local MOST = 2147483647
C.SIDES = { "you", "one", "two" }
C.ENEMIES = { "one", "two" }

-- Helpers. --------------------------------------------------------------------------------------------------------------
--- The keys of a table in order. pairs has none, and a saved campaign has to go on like the one that wasn't saved.
function C.sorted(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  return keys
end
function C.copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = C.copy(v) end
  return out
end
function C.has(list, item)
  for i = 1, #(list or {}) do if list[i] == item then return i end end
end
function C.clamp(n, low, high) return math.max(low or n, math.min(high or n, n)) end
function C.round(n) return math.floor(n + 0.5) end

--- Chance from a stream of its own: C.roll(c, "events", 6) gives 1 to 6, without a number 0 to 1.
function C.roll(c, stream, n)
  local s = c.rng[stream]
  if not s then
    s = c.seed % MOST
    for i = 1, #stream do s = (s * 31 + stream:byte(i)) % MOST end
    s = s * 48271 % MOST + 1
  end
  s = s * 16807 % MOST
  c.rng[stream] = s
  return n and math.floor(s / MOST * n) + 1 or s / MOST
end
function C.chance(c, stream, share) return C.roll(c, stream) < share end
function C.pick(c, stream, list) return #list > 0 and list[C.roll(c, stream, #list)] or nil end
--- One of a list of { weight = n, ... }.
function C.weighted(c, stream, list)
  local sum = 0
  for i = 1, #list do sum = sum + list[i].weight end
  local at = C.roll(c, stream) * sum
  for i = 1, #list do
    at = at - list[i].weight
    if at < 0 then return list[i] end
  end
  return list[#list]
end

--- Whether equipment, a gift or an adaptation does something in a battle. Nobody gets what does nothing.
function C.works(id) return W.campaign_battle == nil or W.campaign_battle.works(id) end

-- Armies. ---------------------------------------------------------------------------------------------------------------
-- What a pack without campaign rules of its own plays by. A pack's `campaign` replaces any of it: factions/_template.lua.
local PLAIN = {
  currency = "Supplies", hub = "vesper_ix",
  money = { start = 100, turn = 16, win = 24, loss = 8 },
  prices = { body = 1.2, vehicle = 1.5, heal = 6, improvement = 110, fortify = 20, swap = 15 },
  wants = {}, holds = {}, totals = {}, adds = {}, joins = {}, kit = {}, errands = {}, gets = {}, talks = true,
}
local packs = {}
--- An army's rules in a campaign.
function C.rules(army)
  if not packs[army] then
    packs[army] = setmetatable({}, { __index = function(_, key)
      local own = W.armies[army].campaign or {}
      if own[key] ~= nil then return own[key] end
      return PLAIN[key]
    end })
  end
  return packs[army]
end
function C.own(c) return C.rules(c.sides.you.army) end
function C.side(c, side) return C.rules(c.sides[side].army) end

--- "the Orks", or "the Goffs" when both enemies are the same army.
function C.called(c, side)
  local s = c.sides[side]
  if not s then return "nobody" end
  local other = c.sides[side == "one" and "two" or "one"]
  local origin = s.origin and W.data("origins")[s.origin]
  if side ~= "you" and other and origin and (other.army == s.army or s.army == c.sides.you.army) then return "the " .. origin.name end
  return C.rules(s.army).called or "the " .. W.armies[s.army].name
end

-- Texts. ----------------------------------------------------------------------------------------------------------------
--- Puts names into a line, "{site} is on fire", and starts each sentence with a capital.
function C.fill(text, names)
  text = text:gsub("{(%w+)}", function(key) return tostring(names[key] or "somebody") end)
  return (text:gsub("^%l", string.upper):gsub("([%.%?!] )(%l)", function(a, b) return a .. b:upper() end))
end
--- A line for the player: this turn's news, and for good in the log unless it is small.
function C.say(c, text, names, small)
  text = C.fill(text, names or {})
  c.news[#c.news + 1] = text
  if not small then
    c.log[#c.log + 1] = { turn = c.turn, text = text }
    if #c.log > LOG_LINES then table.remove(c.log, 1) end
  end
end

for _, part in ipairs({ "effects", "front", "people", "money", "rivals", "types", "causes", "generator", "offers", "story", "events", "custom", "mend" }) do
  local rules = require("mud_and_blood_40000/campaign/" .. part)
  if jit then jit.off(rules, true) end
  rules(C)
end

-- Stories. --------------------------------------------------------------------------------------------------------------
local stories = {}
--- The rules of an army's story with the texts of its battles, or nil when it has none here.
function C.story(army)
  local id = C.rules(army).story
  if not id then return nil end
  if stories[id] == nil then
    local told, rules = W.data("stories"), W.file("lua/stories/" .. id .. ".lua")
    if not (told.operations and rules) then stories[id] = false
    else
      -- Each battle as it is told, with what it does in place of the words for it.
      local list, operations = {}, {}
      for op, text in pairs(told.operations) do
        if text.army == army then
          local both = C.copy(text)
          both.win, both.loss = nil, nil
          for k, v in pairs(rules.operations[op]) do both[k] = v end
          list[#list + 1], operations[op] = both, both
        end
      end
      table.sort(list, function(a, b) return a.nr < b.nr end)
      rules.list, rules.operations = list, operations
      stories[id] = rules
    end
  end
  return stories[id] or nil
end
--- The story this campaign plays, or nil.
function C.told(c) return c.mode == "story" and C.story(c.army) or nil end

-- A new campaign. -------------------------------------------------------------------------------------------------------
local function lengths(length)
  if not length then return C.copy(ACT_SHARE) end
  local out, left, share = {}, length, 80
  for i = 1, #ACT_SHARE do
    out[i] = i == #ACT_SHARE and left or math.max(1, C.round(left * ACT_SHARE[i] / share))
    left, share = left - out[i], share - ACT_SHARE[i]
  end
  return out
end

--- What a campaign has before anything has happened.
function C.blank()
  return {
    turn = 1, act = 1, act_turn = 1, fought = 0,
    sites = {}, places = {}, plans = {}, totals = {}, flags = {}, last = {}, later = {}, due = {}, extra = {}, promises = {},
    people = {}, dead = {}, next_id = 1, group = 1, money = 0, improvements = {}, stock = {}, adaptations = {}, unlocked = {},
    rivals = {}, seen = {}, recent = {}, clients = {}, done = {}, offers = {}, news = {}, changes = {}, log = {},
    met = {}, count = { wins = 0, losses = 0, streak = 0, lost = 0, vehicles_lost = 0, no_rest = 0 },
  }
end
--- options: army; and as wanted origin, mode ("story" or "custom"), length (a number, "short", "normal", "long" or
--- "none"), seed, and for a custom one what C.options lists. nil and a reason when it can't be played.
function C.new(options)
  local o, problem = C.checked(options)
  if not o then return nil, problem end
  local length = o.length ~= "none" and o.length or nil
  local c = C.blank()
  c.version, c.seed, c.rng, c.army, c.mode, c.length, c.acts, c.options = 1, o.seed, {}, o.army, o.mode, length, lengths(length), o
  c.sides = { you = { army = o.army, origin = o.origin } }
  for i, enemy in ipairs(o.enemies) do
    c.sides[C.ENEMIES[i]] = { army = enemy.army, origin = enemy.origin, strength = 0, weak = 0 }
  end
  C.start_front(c)
  C.start_totals(c)
  C.start_people(c)
  C.start_money(c)
  C.start_rivals(c)
  local story = C.told(c)
  if story then C.effect(c, story.start, { why = "The start" }) end
  C.begin(c, true)
  return c
end

-- Turns. ----------------------------------------------------------------------------------------------------------------
--- How many turns the act has, or nil when it never ends.
function C.act_length(c)
  if c.after or (not c.length and c.act == #c.acts and c.mode == "custom") then return nil end
  return c.acts[c.act]
end
--- Whether this is the last turn of the act, or past it.
function C.act_ending(c)
  local n = C.act_length(c)
  return n ~= nil and c.act_turn >= n
end
--- How many more story battles of this act a short campaign has room for.
function C.room(c)
  if not c.length or c.length > SHORT then return 99 end
  return SHORT_ROOM[c.act] - (c.act_fights or 0)
end

local function next_act(c)
  if c.act == #c.acts then return end
  C.act_over(c)
  c.act, c.act_turn, c.act_fights = c.act + 1, 1, 0
  C.act_begins(c)
end

--- A turn begins: who is well again, what has come due, what the enemies plan, and what there is to choose from.
function C.begin(c, first)
  if not first then c.act_turn = c.act_turn + 1 end
  local n = C.act_length(c)
  if n and c.act_turn > n and not C.act_open(c) then next_act(c) end
  if c.over then return end
  C.come_due(c)
  C.people_turn(c)
  C.money_turn(c, first)
  C.rivals_turn(c)
  C.goal_turn(c)
  C.story_turn(c)
  C.plan(c)
  C.make_offers(c)
  C.draw_event(c)
end

--- The enemies' turn, and the turn is over. fought: the offer you took, or nil.
function C.pass(c, fought)
  C.close_offers(c, fought and fought.id)
  C.enemies_turn(c, fought and fought.site)
  c.turn = c.turn + 1
  c.event = nil
  C.begin(c)
end

-- The turns that something has cost: the enemies act, and you don't.
local function lose_turns(c)
  while (c.owed or 0) > 0 and not c.over do
    c.owed = c.owed - 1
    C.say(c, "That has cost you a turn.", nil, true)
    C.pass(c)
  end
  c.owed = nil
end

local function fresh(c) c.news, c.changes = {}, {} end

--- Nobody fights this turn. The wounded recover, and the enemies attack all the same.
function C.rest(c)
  if c.over or C.must(c) then return false end
  fresh(c)
  c.count.no_rest, c.count.rests, c.rested = 0, (c.count.rests or 0) + 1, c.turn
  C.adds(c, "rest", "A turn without a fight")
  C.rested(c)
  C.pass(c)
  lose_turns(c)
  return true
end

--- Puts the result of a battle into the campaign. A second time it does nothing and gives nil.
function C.apply(c, offer, result)
  offer = C.offer(c, type(offer) == "table" and offer.id or offer)
  if c.over or not offer or offer.turn ~= c.turn then return nil end
  C.before_split(c, offer)
  fresh(c)
  local won, count, was = result.outcome == "win", c.count, c.last_place
  c.fought, count.no_rest = c.fought + 1, count.no_rest + 1
  if won then count.wins, count.streak = count.wins + 1, math.max(1, count.streak + 1)
  else count.losses, count.streak = count.losses + 1, math.min(-1, count.streak - 1) end
  count.best_streak = math.max(count.best_streak or 0, count.streak)
  C.spend_mods(c, offer)
  C.count_battle(c, offer, result, won)
  C.people_after(c, offer, result, won)
  C.offer_over(c, offer, result, won)
  C.money_after(c, offer, result, won)
  C.rival_after(c, offer, result, won)
  C.remember_conditions(c, offer)
  C.event_after(c, offer, result, won)
  if c.slow_act == c.act and not C.holds(c, "tithe_station") and offer.place ~= c.home and offer.place ~= was then c.owed = (c.owed or 0) + 1 end
  if not c.over then C.pass(c, offer) end
  lose_turns(c)
  return { news = c.news, changes = c.changes }
end

--- What the player picks for an event. false when there is none, or no such choice.
function C.answer(c, choice)
  if not c.event then return false end
  fresh(c)
  if not C.choose(c, choice) then return false end
  lose_turns(c)
  return true
end

-- The end. --------------------------------------------------------------------------------------------------------------
--- The last battle has been fought.
function C.ended(c, result, won)
  local story = C.told(c)
  local id, name, text
  if story then
    id = story.ending(c, result, won)
    local ending = W.data("stories").endings[id]
    name, text = ending.name, story.epilogue and story.epilogue(c, C, id, result) or ending.text
  else id, name, text = C.custom_ending(c, won) end
  c.over = { ending = id, name = name, text = text, won = won, turn = c.turn }
  c.offers, c.event = {}, nil
  C.say(c, "The war is decided: {name}.", { name = name })
end

--- Goes on after the ending without the story, for as long as the player likes.
function C.play_on(c)
  if not c.over then return false end
  c.endings = c.endings or {}
  c.endings[#c.endings + 1] = c.over.ending
  c.over, c.after, c.act = nil, true, #c.acts
  fresh(c)
  C.pass(c)
  return true
end

--- The campaign as it stood before the story split in two, with only the other side open. nil when there is no such side.
function C.other_side(c)
  if not (c.over or c.after) or not c.split then return nil end
  local back = C.copy(c.split)
  back.closed = c.branch
  return back
end

return C
