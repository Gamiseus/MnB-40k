-- The service record that all modes share: grades, medals, ribbons, best results and settings. What counts is in records_rules.lua.
--
--   W.records.book()              the record: read it, and change it only between here and save()
--   W.records.save()              writes it at once
--   W.records.take(result)        battle.lua gives it every result, whatever mode it is from
--   W.records.grade(army)         0 to 8
--   W.records.setting(id, value)  reads one, or with a value sets it
--   W.records.hand(army, ids)     the support cards the player takes along with an army where he musters no force, and with ids what he has picked
--   W.records.ribbon(army, id)    gives a ribbon that no single battle can show
--
-- CUSTOM: a file of our own beside the saves. QM checked: QM.Save belongs to the profile that is open and is gone with it, options hold
-- single values, and QM.Files only reads. Its name is that of a mode's save, so the launcher keeps it with the slot and in its backups.
-- A helper could be: QM.Save.shared(mod_id), one store for all profiles of a slot.
local W = MnB40k
local R = require("mud_and_blood_40000/modes/records_rules")
local M = { rules = R }
W.records = M
local MOD = "mud_and_blood_40000"
local FILE = "saveMode_" .. MOD .. ".service.lua"
local COPIES = { FILE, FILE .. ".pending", FILE .. ".bak", FILE .. ".prev" }
local fs = love.filesystem
local serialize = require "includes/ser"
local book

local function read(name)
  if not fs.getInfo(name) then return nil end
  local text = fs.read(name)
  local chunk = text and loadstring(text, "@" .. name)
  if not chunk then return false end
  setfenv(chunk, {})
  local ok, t = pcall(chunk)
  return ok and R.valid(t) and t or false, text
end
local function write(name, text) return fs.write(name, text) and fs.read(name) == text end

-- A copy that can't be read is kept under another name before anything is written over it.
local function keep_broken(name)
  local text = fs.read(name)
  if not text or text == "" then return end
  local n = 1
  while fs.getInfo("wh_service.unreadable-" .. n .. ".txt") do n = n + 1 end
  if n <= 5 then fs.write("wh_service.unreadable-" .. n .. ".txt", text) end
  W.log("%s can't be read. It was kept as wh_service.unreadable-%d.txt", name, n)
end
--- Reads the record from the disk: the newest copy that is whole.
function M.load()
  local list = {}
  for i, name in ipairs(COPIES) do
    local one = read(name)
    list[i] = one or false
    if one == false and name == FILE then keep_broken(name) end
  end
  book = R.newest(list) or R.new()
  return book
end
function M.book() return book or M.load() end
--- Writes it. The copy before stays as .bak, and the new one is complete on the disk before the old one is touched. False when it failed.
function M.save()
  local b = M.book()
  b.revision = b.revision + 1
  local text = serialize(b)
  local whole, was = read(FILE)
  local ok = write(FILE .. ".pending", text)
  if ok and whole then ok = write(FILE .. ".bak", was) end
  ok = ok and write(FILE, text)
  if ok then fs.remove(FILE .. ".pending") else W.log("error: the service record couldn't be written") end
  return ok
end

--- Takes a result in, and says what is new: see records_rules.lua. The debrief shows it.
function M.take(result)
  local news = R.take(M.book(), result)
  if news then
    M.save()
    result.news = news
  end
end
function M.army(army) return R.army(M.book(), army) end
function M.grade(army) return R.grade(M.army(army).points) end
--- The name of a grade, or nil for the ones below the first.
function M.grade_name(army, n)
  local row = W.data("grades")[army].grades[n or M.grade(army)]
  return row and row.name
end
function M.unlocked(army, id) return R.unlocked(M.army(army), id) end
--- Whether any army has it.
function M.unlocked_by_any(id)
  for army in pairs(W.armies) do if M.unlocked(army, id) then return true end end
  return false
end
--- Whether no battle has been fought to its end yet, with any army: a new player is told where to begin.
function M.new_player()
  for _, a in pairs(M.book().armies) do if (a.battles or 0) > 0 then return false end end
  return true
end
--- The timeline of a war that has ended, to read after its campaign is gone. One that went on and ends again takes its own place.
local WARS = 20
local function keep_war(b, c)
  local over, at = c.over, nil
  b.wars = b.wars or {}
  for i, w in ipairs(b.wars) do if w.seed == c.seed and w.army == c.army then at = i end end
  if at and b.wars[at].turn == over.turn then return false end
  if at then table.remove(b.wars, at) end
  local log = {}
  for i, l in ipairs(c.log) do log[i] = { turn = l.turn, text = l.text } end
  table.insert(b.wars, 1, { seed = c.seed, army = c.army, origin = c.sides.you.origin, won = over.won and true or nil, name = over.name, text = over.text, turn = over.turn,
    wins = c.count.wins, losses = c.count.losses, kills = c.count.kills or 0, lost = c.count.lost, log = log })
  b.wars[WARS + 1] = nil
  return true
end
--- The army whose look the main menu has.
function M.last()
  local last = M.book().last
  return last and W.armies[last] and #W.armies[last].problems == 0 and last or "guard"
end
function M.setting(id, value)
  local s = M.book().settings
  if value == nil or s[id] == value then return s[id] end
  s[id] = value
  M.save()
end
--- The support cards he takes along: those he has picked last, or the first six.
function M.hand(army, picked)
  if picked then M.setting("hand_" .. army, picked) end
  local mine, deck, out = M.setting("hand_" .. army), W.modes.skirmish.limits(army).cards, {}
  local want = {}
  for _, id in ipairs(mine or {}) do want[id] = true end
  for _, id in ipairs(deck) do if #out < 6 and (not mine or want[id]) then out[#out + 1] = id end end
  return out
end
--- Gives a ribbon. Its name when it is new.
function M.ribbon(army, id)
  if not R.give(M.book(), army, id) then return nil end
  M.save()
  return W.data("modes").ribbons[id].name
end

-- What the player's side does in a battle and no result says, for the ribbons: result.data.did.
local OWNER = W.id("records")
local BLASTS = { blast = true, mine = true, backblast = true }
local function did(what)
  local b = W.state.battle
  if not b or W.state.result then return end
  b.data = b.data or {}
  b.data.did = b.data.did or {}
  b.data.did[what] = (b.data.did[what] or 0) + 1
end
W.on("soldier_dead", function(s, by, _, kind)
  local ours = by and by.wh and by.faction == "allied"
  if s.faction == "axis" and (ours or not by and BLASTS[kind]) then
    did(kind == "melee" and "melee" or BLASTS[kind] and "blast" or "shot")
    local st = W.state.swarm
    if st and st.shadow_until and W.now() < st.shadow_until and W.side("allied").army == "tyranids" then did("shadow") end
  elseif ours and by ~= s and s.faction == "allied" and s.wh.army == W.side("allied").army then did(kind == "execution" and "execution" or "own") end
end, OWNER)
W.on("card_played", function(side) if side == "allied" then did("cards") end end, OWNER)
W.on("waaagh", function(side, what) if side == "allied" and what == "on" then did("waaagh") end end, OWNER)
W.on("ork_boss", function(g, _, _, won) if won and g.side == "allied" then did("bosses") end end, OWNER)
W.on("group_leader", function(g, old, s) if g.side == "allied" and old and old ~= s and old.dead ~= 0 then did("leaders") end end, OWNER)
W.on("eaten", function(s) if s.faction == "allied" then did("eaten") end end, OWNER)

--- What the main menu shows of the campaign, whose own profile isn't open there. nil: there is none.
function M.note_campaign(c)
  local b, note = M.book(), nil
  if c and c.over then
    local function earned(id)
      local name = M.ribbon(c.army, id)
      if name then c.over.ribbon = c.over.ribbon and c.over.ribbon .. ", " .. name or name end
    end
    if c.over.won then earned("the_end_of_a_war") end
    local lost, won = 0, 0
    for _, how in pairs(c.mode == "story" and c.done or {}) do lost, won = lost + (how == "loss" and 1 or 0), won + (how == "win" and 1 or 0) end
    if lost >= 3 and won <= (c.over.won and 1 or 0) then earned("stubborn") end
  end
  if c then note = { army = c.army, act = c.act, acts = #c.acts, turn = c.turn, over = c.over and true or nil, wins = c.count.wins, losses = c.count.losses } end
  local same = (note == nil) == (b.campaign == nil)
  for key, value in pairs(note or {}) do same = same and b.campaign and b.campaign[key] == value end
  if c and c.over then same = not keep_war(b, c) and same end
  if same then return end
  b.campaign = note
  M.save()
end
--- What a new campaign gets from here: battle.lua's results put it there, lua/modes.lua hands it to the campaign.
function M.hand_over(c)
  local list = R.gifts(M.book(), c.army)
  if not list[1] then return end
  for _, g in ipairs(list) do W.campaign.effect(c, g.effect, { why = g.why }) end
  M.save()
end

-- Equipment that only events and medals give. It has no army, so no trader sells it and nobody finds it.
local ITEMS = {
  { "emperors_day", "Parcel from Home", "His whole group has a tenth more morale, because there was enough for everybody.", { group = 1.1 } },
  { "grudge_week", "Grudge List", "He is a tenth more accurate. Every name on the list is crossed out.", { skill = 1.1 } },
  { "ork_new_year", "Last Year's Tooth", "He gets on his feet by himself once in every battle.", { up = true } },
  { "the_tithe", "Tithe Seal", "He never runs away.", { brave = true } },
  { "hatching_season", "Shell Fragment", "One more point of armour, but he is a twentieth slower.", { armour = 1, speed = 0.95 } },
  { "the_long_day", "Smoked Glasses", "He is an eighth more accurate.", { skill = 1.125 } },
  { "red_week", "Tin of Red Paint", "He is a fifth faster.", { speed = 1.2 } },
  { "saint_orlans_feast", "Pilgrim's Candle", "He never runs away, and his group has a twentieth more morale.", { brave = true, group = 1.05 } },
  { "regimental_games", "Champion's Belt", "He is a tenth more accurate and a tenth faster.", { skill = 1.1, speed = 1.1 } },
  { "the_quiet", "Felt Soles", "He is an eighth faster.", { speed = 1.125 } },
  { "remembrance", "Black Armband", "He survives the first hit that would have killed him. It works once in every battle.", { luck = true } },
  { "squigmas", "Squig's Hat", "He is a tenth faster, and his group has a tenth more morale.", { speed = 1.1, group = 1.1 } },
  { "seal", "The Order's Seal", "He never runs away, and he is a tenth more accurate.", { brave = true, skill = 1.1 } },
  { "orrins_work", "Magos Orrin's Work", "Two points of armour and a quarter more accuracy. Orrin wants it back after one battle.", { armour = 2, skill = 1.25 }, true },
}
M.items = {}
for i, e in ipairs(ITEMS) do
  local id = "won_" .. e[1]
  M.items[e[1]] = { id = id, nr = 900 + i, name = e[2], who = "for anyone", text = e[3], once = e[5] }
  W.data("kit").equipment[id] = M.items[e[1]]
  W.campaign_battle.PERKS[id] = e[4]
end

return M
