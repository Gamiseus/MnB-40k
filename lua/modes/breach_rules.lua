-- Breach Line without a battle: the line of eight fronts, the turns, both decks, and what a battle changes.
--
-- A line is plain data: { army, origin, enemy, commander, level, n = which one it is, turn = "you" or "him", front = where he attacks,
--   fronts = { [id] = { owner = "you" or "him", lost = { the cards he took here } } }, owned, deck = { ids }, his = { ids }, over = "won" or "lost" }
local W = MnB40k
local R = {}
local floor, max, min = math.floor, math.max, math.min

R.T = {
  sectors = 7, take = 20,                        -- seconds for one sector
  every = 90, wins = 3, load = 2,                -- seconds between two carriers, deliveries that win, cards on one at most
  minutes = 25, hand = 4, draw = 15, deck = 20,
  loot = { seconds = 10, near = 70 },
  reserve = { first = 90, every = 120, share = 0.1 }, delivery = 0.2,        -- fresh troops, as shares of the battle's size
  weights = { uncommon = 2, rare = 1, common = 2 },      -- how often each is offered
  start = 4,                                     -- fronts that each side has as a line begins
  better = 0.15,                                 -- how much more points each commander after the first one has
  likes = 4,                                     -- how much rather he takes a card that fits the way he fights
}
local MODES = W.data("modes")

--- The eight fronts in their order. map: the first of these that there is. roads: how many ways a carrier can take. round: the first sector lies beside the last one.
R.FRONTS = {
  the_causeway = { maps = { "refinery_road" }, roads = 1 },
  nine_streets = { maps = { "hab_ruins", "hive_stair" }, roads = 2 },
  the_dykes = { maps = { "drowned_fields", "river_line", "tank_farm" }, roads = 2 },
  line_forty = { maps = { "assembly_hall", "foundry_floor" }, roads = 2 },
  kettle_trail = { maps = { "canopy_trail", "jungle_delta", "relay_hill" }, roads = 1 },
  the_long_deck = { maps = { "anchorage_deck", "boarding_bays" }, roads = 2 },
  ossuary_road = { maps = { "grave_field", "cathedral_close" }, roads = 2 },
  da_track = { maps = { "scrap_canyons", "ork_camp", "pit_head" }, roads = 2, round = true },
}
function R.fronts()
  local out = {}
  for _, f in pairs(MODES.fronts) do out[#out + 1] = f end
  table.sort(out, function(a, b) return a.nr < b.nr end)
  return out
end

-- Cards. -----------------------------------------------------------------------------------------------------------------------------
--- A card of either kind: a sector card's row, or a support card's with its rarity.
function R.card(id)
  local s = MODES.sector_cards[id]
  if s then return s, s.rarity, true end
  local c = W.data("cards")[id]
  return c, c and "uncommon" or nil, false
end
--- What an army starts with: its first six support cards and the common sector cards that it can use.
function R.first_cards(army)
  local out = W.muster.cards(army, 0)
  local list = {}
  for _, c in pairs(MODES.sector_cards) do if c.rarity == "common" and (not c.army or c.army == army) then list[#list + 1] = c end end
  table.sort(list, function(a, b) return a.nr < b.nr end)
  for _, c in ipairs(list) do out[#out + 1] = c.id end
  return out
end
--- Every card an army can ever have, in a fixed order. works(id): whether it is there to be played.
function R.all_cards(army, works)
  local out = {}
  for id, c in pairs(MODES.sector_cards) do if (not c.army or c.army == army) and works(id) then out[#out + 1] = id end end
  for id, c in pairs(W.data("cards")) do if c.army == army and works(id) then out[#out + 1] = id end end
  table.sort(out)
  return out
end
local function has(list, id) for i, v in ipairs(list) do if v == id then return i end end end
R.has = has
--- So many cards for a carrier that aren't in `have`, uncommon ones twice as often as rare ones. rng(): 0 to 1.
--- weigh(id): how much rather this one, 1 unless given.
function R.offer(army, have, n, rng, works, weigh)
  local pool, out = {}, {}
  for _, id in ipairs(R.all_cards(army, works)) do if not has(have, id) then pool[#pool + 1] = id end end
  while #out < n and pool[1] do
    local sum = 0
    for _, id in ipairs(pool) do sum = sum + R.T.weights[select(2, R.card(id))] * (weigh and weigh(id) or 1) end
    local at, i = rng() * sum, 1
    while i < #pool do
      at = at - R.T.weights[select(2, R.card(pool[i]))] * (weigh and weigh(pool[i]) or 1)
      if at < 0 then break end
      i = i + 1
    end
    out[#out + 1] = table.remove(pool, i)
  end
  return out
end
--- What an army makes of a card it has found: the card itself if it can use it, else one of its own that is as rare. nil when it has
--- all of those.
function R.worth_as_much(army, id, have, rng, works)
  local row, rarity = R.card(id)
  if (not row.army or row.army == army) and not has(have, id) then return id end
  local pool = {}
  for _, other in ipairs(R.all_cards(army, works)) do if select(2, R.card(other)) == rarity and not has(have, other) then pool[#pool + 1] = other end end
  return pool[1] and pool[min(#pool, floor(rng() * #pool) + 1)] or nil
end

-- The other side. ----------------------------------------------------------------------------------------------------------------------
--- The commanders an army has on the field, in the design's order.
function R.commanders(army)
  local out = {}
  for _, c in pairs(W.data("commanders")) do if c.army == army and (W.armies[army].commanders or {})[c.id] then out[#out + 1] = c end end
  table.sort(out, function(a, b) return a.nr < b.nr end)
  return out
end
-- What his deck is mostly made of, by how he fights.
local LIKES = {
  vehicles = { climb_on = 1, still_runs = 1, nothing_in_the_back = 1, send_it_from_here = 1, all_roads_closed = 1, room_for_one_more = 1, roadblock = 1, under_the_tarp = 1, dats_ours_now = 1 },
  attack = { everyone_here_now = 1, nobody_home = 1, duckboards = 1, dat_way = 1, reserves_land_here = 1, trip_flares = 1, name_it = 1 },
  patient = { dig_in = 1, mind_the_signs = 1, pull_back_the_wire = 1, field_kitchen = 1, fixed_lines = 1, next_shift = 1, shut_the_gates = 1, get_up_there = 1, nerve_cord = 1 },
  raids = { light_the_barrels = 1, dummy_camp = 1, way_through = 1, down_the_cellar = 1, mouth_in_the_road = 1, trip_flares = 1, nobody_home = 1 },
}
--- How a commander fights: "vehicles", "attack", "patient" or "raids".
function R.style(id)
  local army = W.data("commanders")[id].army
  local pack = W.armies[army]
  local who, how = (pack.commanders or {})[id] or {}, {}
  for key, v in pairs(pack.doctrine) do how[key] = v end
  for key, v in pairs((pack.leanings or {})[id] or {}) do how[key] = v end
  local unit = W.muster.item(who.unit) or {}
  if who.rides or how.fuel or unit.monster then return "vehicles" end
  if (how.odds or 1) >= 1 or (how.reserve or 0) >= 0.3 or how.waits then return "patient" end
  if (how.flank or 0) >= 0.5 and (how.hunts or 0) < 0.5 then return "raids" end
  return "attack"
end
--- How much rather he takes a card.
function R.weigh(commander)
  local likes = LIKES[R.style(commander)]
  return function(id) return likes[id] and R.T.likes or 1 end
end
--- His deck: what everybody starts with, and in place of what he doesn't care for what he likes. more: how many he has beyond that.
function R.his_cards(commander, more, rng, works)
  local army = W.data("commanders")[commander].army
  local out, weigh = {}, R.weigh(commander)
  for _, id in ipairs(R.first_cards(army)) do if works(id) then out[#out + 1] = id end end
  local fresh = R.offer(army, out, 5 + more, rng, works, weigh)
  -- Five of the plain ones make room, those he likes least first.
  for i = #out, 1, -1 do
    if #out + #fresh <= R.T.deck + more then break end
    if weigh(out[i]) == 1 and i > 6 then table.remove(out, i) end
  end
  for _, id in ipairs(fresh) do out[#out + 1] = id end
  return out
end

-- The line. ----------------------------------------------------------------------------------------------------------------------------
--- A new line. options: army, origin, enemy, commander (or the first), level (1 to 3), owned (what is kept of the last one), n.
function R.new(o, rng, works)
  local all = R.commanders(o.enemy)
  local c = {
    army = o.army, origin = o.origin, enemy = o.enemy, commander = o.commander or all[1 + ((o.n or 1) - 1) % #all].id, level = o.level or 2, n = o.n or 1,
    turn = "you", fronts = {}, owned = {}, deck = {},
  }
  c.from = W.data("commanders")[c.commander].origin
  for i, f in ipairs(R.fronts()) do c.fronts[f.id] = { owner = i % 2 == 1 and "you" or "him" } end
  for i, id in ipairs(o.owned or R.first_cards(o.army)) do if works(id) and not has(c.owned, id) then c.owned[#c.owned + 1] = id end end
  for i = 1, min(R.T.deck, #c.owned) do c.deck[i] = c.owned[i] end
  for _, id in ipairs(o.deck or {}) do if has(c.owned, id) and not has(c.deck, id) and #c.deck < R.T.deck then c.deck[#c.deck + 1] = id end end
  c.his = R.his_cards(c.commander, min(10, (c.n - 1) * 2), rng, works)
  return c
end
function R.held(c, who)
  local n = 0
  for _, f in pairs(c.fronts) do if f.owner == who then n = n + 1 end end
  return n
end
--- The fronts where the next battle can be: his when it is your turn, and the one he has picked when it is his.
function R.choices(c)
  local out = {}
  for _, f in ipairs(R.fronts()) do
    if c.turn == "you" and c.fronts[f.id].owner == "him" or c.turn == "him" and c.front == f.id then out[#out + 1] = f.id end
  end
  return out
end
--- How many points he has in a battle of this size.
function R.points(c, size)
  local share = W.modes.skirmish.LEVELS[c.level].share
  return floor(size * share * (1 + R.T.better * min(4, c.n - 1)) + 0.5)
end

local function add(list, id) if id and not has(list, id) then list[#list + 1] = id return true end end
local function drop(list, id)
  local i = has(list, id)
  if i then table.remove(list, i) end
  return i ~= nil
end
--- Fills the deck up from what is owned.
function R.fill(c)
  for i = #c.deck, 1, -1 do if not has(c.owned, c.deck[i]) then table.remove(c.deck, i) end end
  for _, id in ipairs(c.owned) do if #c.deck < min(R.T.deck, #c.owned) then add(c.deck, id) end end
end
--- Puts a card into the deck, or takes it out. False when the deck is full.
function R.swap(c, id)
  if drop(c.deck, id) then return true end
  if #c.deck >= R.T.deck or not has(c.owned, id) then return false end
  return add(c.deck, id) == true
end

--- A line that another version of the mod has saved: cards, fronts and a commander that aren't in this one go, and new fronts are his.
function R.mend(c, rng, works)
  local function known(id) return R.card(id) ~= nil end
  for id, f in pairs(c.fronts) do
    if not R.FRONTS[id] then c.fronts[id] = nil end
    for i = #(f.lost or {}), 1, -1 do if not known(f.lost[i]) then table.remove(f.lost, i) end end
  end
  for _, f in ipairs(R.fronts()) do c.fronts[f.id] = c.fronts[f.id] or { owner = "him" } end
  for _, list in ipairs({ c.owned, c.deck, c.his }) do for i = #list, 1, -1 do if not known(list[i]) then table.remove(list, i) end end end
  R.fill(c)
  if not W.data("commanders")[c.commander] or not (W.armies[c.enemy].commanders or {})[c.commander] then
    c.commander = R.commanders(c.enemy)[1].id
    c.his = R.his_cards(c.commander, 0, rng, works)
  end
  if not W.data("origins")[c.origin] then c.origin = W.modes.skirmish.of("origins", c.army)[1].id end
  if c.from and not W.data("origins")[c.from] then c.from = nil end
  if c.turn == "him" and not c.over and not (c.front and c.fronts[c.front] and c.fronts[c.front].owner == "you") then
    c.turn, c.front = "you", nil
    if R.held(c, "him") == 0 then c.over = "won" end
  end
end
--- What a battle has changed, as news = { { text }, ... }. d: { got = { ids }, his = { ids }, last = the card you played last }.
--- outcome: "win", "loss" or "draw". rng for where he attacks next.
function R.apply(c, front, outcome, d, rng)
  local f, news = c.fronts[front], {}
  local function say(text, ...) news[#news + 1] = text:format(...) end
  local function name(id) return R.card(id).name end
  for _, id in ipairs(d.got or {}) do if add(c.owned, id) then say("You have a new card: %s.", name(id)) end end
  for _, id in ipairs(d.his or {}) do add(c.his, id) end
  local here = MODES.fronts[front].name
  if outcome == "win" then
    say(f.owner == "you" and "You have held %s." or "You have taken %s.", here)
    f.owner = "you"
    for _, id in ipairs(f.lost or {}) do
      drop(c.his, id)
      add(c.owned, id)
      say("You have %s back.", name(id))
    end
    f.lost = nil
  elseif outcome == "loss" then
    say(f.owner == "him" and "%s is still his." or "You have lost %s.", here)
    f.owner = "him"
    if d.last and drop(c.owned, d.last) then
      f.lost = f.lost or {}
      add(f.lost, d.last)
      add(c.his, d.last)
      say("He has kept %s, the last card you played. You get it back when you win there.", name(d.last))
    end
  else say("Nothing has changed at %s.", here) end
  R.fill(c)
  c.turn = c.turn == "you" and "him" or "you"
  c.front = nil
  if R.held(c, "you") == 8 then c.over = "won"
  elseif R.held(c, "him") == 8 then c.over = "lost"
  elseif c.turn == "him" then
    local yours = {}
    for _, one in ipairs(R.fronts()) do if c.fronts[one.id].owner == "you" then yours[#yours + 1] = one.id end end
    c.front = yours[min(#yours, floor(rng() * #yours) + 1)]
  end
  return news
end
--- The next line after one that is over: against somebody better when it was won, and against the same one when it was lost.
function R.again(c, rng, works)
  local won = c.over == "won"
  return R.new({
    army = c.army, origin = c.origin, enemy = c.enemy, commander = not won and c.commander or nil, level = won and min(3, c.level + 1) or c.level,
    n = won and c.n + 1 or c.n, owned = #c.owned >= 1 and c.owned or nil, deck = c.deck,
  }, rng, works)
end

return R
