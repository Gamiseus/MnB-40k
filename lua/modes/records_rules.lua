-- The service record without a disk: what a result is worth, which grade that makes, medals, ribbons, best results, and which of
-- several copies of the record counts. What each ribbon is for stands in design/MODES.md, and R.RIBBONS below asks whether it was done.
--
-- book = { version, revision, last = the army played last, seen = { stamps of results }, settings = {}, armies = { [army] = {
--   points, battles, wins, medals = { [order] = true }, ribbons = { [event or ribbon] = true }, items = { [event] = true }, gifts = { { why, effect } } } },
--   best = { [key] = { mode, what, army, enemy, level, size, battles, wins, waves, seconds, points_lost } }, fallen = { { name, unit, army } } }
local W = MnB40k
local R = {}
local floor, max, min = math.floor, math.max, math.min

R.VERSION = 1
R.GRADES = { 3, 9, 18, 30, 46, 66, 90, 120 }         -- the points for each grade
R.WORTH = { win = 3, withdraw = 1, loss = 1, wave = 0.3, medal = 2 }
R.SHORT = 45                                         -- a battle given up before this second counts for nothing
R.SEEN, R.FALLEN = 40, 200                           -- how many are remembered
-- What so many medals of one army unlock.
R.UNLOCKS = {
  { need = 8, id = "colours", name = "Night colours", text = "A darker set of colours for all pages. You can switch it on here." },
  { need = 16, id = "medal_box", name = "The Order's Seal", text = "A piece of equipment that comes along into every new campaign with this army." },
  { need = 24, id = "commanders", name = "An enemy commander's army", text = "In a skirmish you can play as one of this army's commanders, with his own way of fighting." },
  { need = 32, id = "title", name = "A title", text = "It stands in your service record, and on the main menu." },
}

function R.new() return { version = R.VERSION, revision = 0, armies = {}, seen = {}, settings = {}, best = {}, fallen = {} } end
--- Whether a table can be a record, and one from a later version isn't touched.
function R.valid(book)
  if type(book) ~= "table" or type(book.version) ~= "number" or type(book.revision) ~= "number" then return false end
  for _, key in ipairs({ "armies", "seen", "settings", "best", "fallen" }) do if type(book[key]) ~= "table" then return false end end
  return true
end
--- The one that was written last, of those that can be read. list: tables, or false for a broken copy.
function R.newest(list)
  local best
  for _, book in ipairs(list) do if book and R.valid(book) and (not best or book.revision > best.revision) then best = book end end
  return best
end
--- What there is about an army.
function R.army(book, army)
  local a = book.armies[army] or {}
  book.armies[army] = a
  a.points, a.battles, a.wins = a.points or 0, a.battles or 0, a.wins or 0
  for _, key in ipairs({ "medals", "ribbons", "items", "gifts" }) do a[key] = a[key] or {} end
  return a
end

function R.grade(points)
  local n = 0
  for i, need in ipairs(R.GRADES) do if points >= need then n = i end end
  return n
end
function R.medals(a)
  local n = 0
  for _, times in pairs(a.medals) do n = n + (tonumber(times) or 1) end
  return n
end
--- Whether an army has enough medals for one of R.UNLOCKS.
function R.unlocked(a, id)
  for _, u in ipairs(R.UNLOCKS) do if u.id == id then return R.medals(a) >= u.need end end
  return false
end

--- How many waves were survived, or nil in a battle without any.
function R.waves(result) return result.data and result.data.redoubt and result.data.redoubt.waves or nil end
--- What a result is worth for the grade.
function R.worth(result)
  if result.outcome ~= "win" and (result.seconds or 0) < R.SHORT then return 0 end
  local size = max(0.5, min(2, (result.spec.size or 600) / 600))
  local waves = R.waves(result)
  if waves and not (result.data.rules and result.outcome == "win") then return waves * R.WORTH.wave * size end
  return (R.WORTH[result.outcome] or 0) * size
end
--- Best results are kept apart by mode, what was played in it, both armies, difficulty and size.
function R.key(spec)
  local ours, theirs = spec.sides.allied, spec.sides.axis
  return table.concat({ spec.mode, spec.data and spec.data.rules or "", ours.army, theirs.army, theirs.level or 2, spec.size or 600 }, "/")
end

local function names_of(book, result)
  for _, p in ipairs(result.people or {}) do
    if p.side == "allied" and p.state == "dead" and p.name and p.name ~= "" then
      table.insert(book.fallen, 1, { name = p.name, unit = p.unit, army = result.spec.sides.allied.army })
    end
  end
  for i = #book.fallen, R.FALLEN + 1, -1 do book.fallen[i] = nil end
end

-- What a ribbon asks of a result. f: won, size, seconds, brought, alive, down, dead, did = what records.lua has counted, and
--   n(side, unit, ...)        how many of these units a side had
--   lost(side, unit, ...)     how many of them are dead
--   kills(unit, ...)          what the player's units of these kinds killed between them, and the most that one of them did
--   heavy(side)               how many vehicles and monsters it had, and how many of them are dead
local function facts(result)
  local ours, people = result.sides and result.sides.allied or {}, result.people or {}
  local f = {
    won = result.outcome == "win", size = result.spec.size or 600, seconds = result.seconds or 0, level = result.spec.sides.axis.level or 2,
    brought = ours.brought or 0, alive = ours.alive or 0, down = ours.down or 0, dead = ours.dead or 0,
    did = setmetatable({}, { __index = function(_, key) return (result.data and result.data.did or {})[key] or 0 end }), people = people, data = result.data or {},
  }
  local function count(side, fits, state)
    local n = 0
    for _, p in ipairs(people) do if p.side == side and fits(p.unit) and (not state or p.state == state) then n = n + 1 end end
    return n
  end
  local function any(...)
    local set = {}
    for _, id in ipairs({ ... }) do set[id] = true end
    return function(id) return set[id] end
  end
  local function heavy(id) return W.muster ~= nil and W.muster.item(id) ~= nil and (W.muster.item(id).monster or W.muster.is_vehicle(id)) end
  function f.n(side, ...) return count(side, any(...)) end
  function f.lost(side, ...) return count(side, any(...), "dead") end
  function f.heavy(side) return count(side, heavy), count(side, heavy, "dead") end
  function f.nodes() local function node(id) return (W.units and W.units[id] or {}).node end return count("allied", node), count("allied", node, "dead") end
  function f.kills(...)
    local all, most, fits = 0, 0, any(...)
    for _, p in ipairs(people) do if p.side == "allied" and fits(p.unit) then all, most = all + (p.kills or 0), max(most, p.kills or 0) end end
    return all, most
  end
  --- Who has shot or struck down the enemy's leader: his unit.
  function f.leader() for _, note in ipairs(result.highlights or {}) do if note.id == "leader_axis" then return note.unit end end end
  return f
end
local function fast(f) return f.won and f.size >= 600 and f.seconds < 300 end
local function on_his_feet(f, kills, unit)
  for _, p in ipairs(f.people) do if p.side == "allied" and p.state == "fit" and (p.kills or 0) >= kills and (not unit or p.unit == unit) then return true end end
end
-- By their ids in data/modes.lua. Those that aren't here are given by hand: R.give.
R.RIBBONS = {
  first_victory = function(f) return f.won end,
  everybody_home = function(f) return f.won and f.brought >= 20 and f.dead == 0 end,
  last_one_standing = function(f) return f.won and f.brought >= 10 and f.alive == 1 end,
  the_hard_way = function(f) return f.won and f.size >= 900 and f.level >= 3 end,
  twenty_and_counting = function(f) return on_his_feet(f, 20) end,
  a_long_way_off = function(f, result)
    for _, note in ipairs(result.highlights or {}) do if note.id == "longest_shot" and note.side == "allied" and note.metres >= 140 then return true end end
  end,
  nothing_called_in = function(f) return f.won and f.size >= 600 and f.did.cards == 0 end,
  out_again = function(f) return f.data.redoubt ~= nil and f.data.redoubt.left == true and (f.data.redoubt.waves or 0) >= 20 end,
  ten_places = function(_, result, book)
    local won, n = {}, 0
    for _, b in pairs(book.best) do
      if b.mode == "scenarios" and b.army == result.spec.sides.allied.army and b.wins > 0 and b.what and not won[b.what] then won[b.what], n = true, n + 1 end
    end
    return n >= 10
  end,

  cold_steel = function(f) return f.did.melee >= 15 end,
  paid_in_full = function(f) return f.won and f.brought >= 20 and f.dead + f.down > f.brought / 2 end,
  thunder = function(f) return f.did.blast >= 30 end,
  an_example = function(f) return f.won and f.did.execution > 0 end,
  conscripts_day = function(f) return f.won and f.n("allied", "conscript") >= 20 end,
  big_and_loyal = function(f) return select(2, f.kills("ogryn", "bullgryn")) >= 10 end,
  small_and_sharp = function(f) return select(2, f.kills("ratling", "ratling_spotter")) >= 12 end,
  every_engine_running = function(f) local n, lost = f.heavy("allied") return f.won and n >= 3 and lost == 0 end,
  on_foot = function(f) return f.won and f.heavy("allied") == 0 and select(2, f.heavy("axis")) >= 2 end,
  field_promotion = function(f) return f.won and f.did.leaders >= 3 end,
  one_good_shot = function(f) local id = f.leader() return id == "cadian" or id == "krieg" or id == "catachan" or id == "conscript" end,
  nobody_left_behind = function(f) return f.won and f.down >= 8 and f.dead == 0 end,

  proppa_krumpin = function(f) return f.did.melee >= 40 end,
  twice_as_loud = function(f) return f.won and f.did.waaagh >= 2 end,
  new_boss = function(f) return f.won and f.did.bosses > 0 end,
  da_grots_did_it = function(f) return f.kills("gretchin") >= 10 end,
  loadsa_scrap = function(f) return select(2, f.heavy("axis")) >= 4 end,
  over_before_dinner = fast,
  no_shootin = function(f) return f.won and f.did.melee >= 20 and f.did.shot + f.did.blast == 0 end,
  good_squigs = function(f) return f.kills("squig_herd") >= 10 end,
  sorry_ladz = function(f) return f.won and f.did.own >= 5 end,
  boss_against_boss = function(f) return f.leader() == "warboss" end,
  full_throttle = function(f) return f.won and f.heavy("allied") >= 4 end,
  da_whole_lot = function(f) return f.won and f.brought >= 80 end,

  nothing_wasted = function(f) return f.did.eaten >= 25 end,
  nobody_thinking = function(f) local n, lost = f.nodes() return f.won and n >= 2 and lost == n end,
  behind_you = function(f) return select(2, f.kills("lictor")) >= 8 end,
  from_below = function(f) return f.kills("ravener", "hyperadapted_ravener", "trygon") >= 15 end,
  there_are_always_more = function(f) return f.won and f.dead >= 60 end,
  claws_and_teeth = function(f) return f.did.melee >= 40 end,
  under_the_shadow = function(f) return f.did.shadow >= 10 end,
  only_the_small_ones = function(f) return f.won and f.size >= 600 and f.heavy("allied") == 0 end,
  the_tyrant_walks = function(f) return on_his_feet(f, 20, "hive_tyrant") end,
  small_teeth = function(f) return f.kills("ripper_swarm") >= 10 end,
  before_the_alarm = fast,
  bad_dreams = function(f) return f.kills("zoanthrope") >= 10 end,
}
--- The ribbons an army can earn beside those of the events: its own (own = true), or those that all of them can. In the design's order.
function R.ribbons(army, own)
  local out = {}
  for _, row in pairs(W.data and W.data("modes").ribbons or {}) do if row.army == (own and army or nil) then out[#out + 1] = row end end
  table.sort(out, function(x, y) return x.nr < y.nr end)
  return out
end
--- Gives an army a ribbon. True when it is new.
function R.give(book, army, id)
  local a = R.army(book, army)
  if a.ribbons[id] then return false end
  a.ribbons[id] = true
  return true
end

--- Takes a result into the book. Gives what is new: { grade = n, medal, ribbon = ids, ribbons = { ids }, best = true }, or nil when it was in there already.
function R.take(book, result)
  local spec, stamp = result.spec, result.stamp
  if stamp then
    for _, s in ipairs(book.seen) do if s == stamp then return nil end end
    table.insert(book.seen, 1, stamp)
    book.seen[R.SEEN + 1] = nil
  end
  local army, news = spec.sides.allied.army, {}
  local a, won, data = R.army(book, army), result.outcome == "win", result.data or {}
  local before = R.grade(a.points)
  book.last = army
  a.battles, a.wins = a.battles + 1, a.wins + (won and 1 or 0)
  a.points = a.points + R.worth(result)
  if data.medal and won and not a.medals[data.medal] then
    -- data.medals: how many it counts as.
    local times = data.medals or 1
    a.medals[data.medal], news.medal, a.points = times > 1 and times or true, data.medal, a.points + R.WORTH.medal * times
  end
  if data.ribbon and won then
    if not a.ribbons[data.ribbon] then news.ribbon = data.ribbon end
    a.ribbons[data.ribbon], a.items[data.ribbon] = true, true
  end
  if data.gift then a.gifts[#a.gifts + 1] = data.gift end
  if R.grade(a.points) > before then news.grade = R.grade(a.points) end
  local key = R.key(spec)
  local best = book.best[key] or {
    mode = spec.mode, what = spec.data and spec.data.rules or nil, army = army, enemy = spec.sides.axis.army, level = spec.sides.axis.level or 2,
    size = spec.size or 600, battles = 0, wins = 0,
  }
  book.best[key] = best
  best.battles, best.wins = best.battles + 1, best.wins + (won and 1 or 0)
  local waves = R.waves(result)
  if waves and waves > (best.waves or 0) then best.waves, news.best = waves, true end
  if won and not waves and result.seconds and (not best.seconds or result.seconds < best.seconds) then best.seconds, news.best = result.seconds, true end
  names_of(book, result)
  local f = facts(result)
  for _, own in ipairs({ true, false }) do
    for _, row in ipairs(R.ribbons(army, own)) do
      local rule = R.RIBBONS[row.id]
      if rule and not a.ribbons[row.id] and rule(f, result, book) and R.give(book, army, row.id) then
        news.ribbons = news.ribbons or {}
        table.insert(news.ribbons, row.id)
      end
    end
  end
  return news
end

--- What a new campaign with this army starts with beyond the usual: { { why, effect }, ... }. What was given once is used up.
function R.gifts(book, army)
  local a, out = R.army(book, army), {}
  local ids = {}
  for id in pairs(a.items) do ids[#ids + 1] = id end
  table.sort(ids)
  if R.unlocked(a, "medal_box") then ids[#ids + 1] = "seal" end
  for _, id in ipairs(ids) do out[#out + 1] = { why = "From your service record", effect = { kit = "won_" .. id } } end
  for _, g in ipairs(a.gifts) do out[#out + 1] = g end
  a.gifts = {}
  return out
end

return R
