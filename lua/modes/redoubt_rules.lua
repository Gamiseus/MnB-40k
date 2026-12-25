-- Last Redoubt without a battle: how large a wave is and of what kind, what the relays pay, and which survivors can come back.
local W = MnB40k
local R = {}
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min

-- The numbers. Points are shares of the size of the battle, seconds are seconds.
R.T = {
  first_pause = 75,                              -- before the first wave
  pause = 20, limit = 180,                       -- between two waves, and until the next one comes anyway
  grace = 20, take = { post = 8, relay = 12 },   -- the command post is lost after so long in enemy hands
  first = 0.14, more = 0.022,                    -- the first wave, and how much each one after it adds
  beaten = { dead = 0.85, away = 1.15 },         -- the next block after its leader was killed, or got away
  relays = { 3, 5, 7 },                          -- what one, two and three of them bring in a minute
  most = 20,                                     -- how much a side can hold here
  start = 0.25,                                  -- the force you begin with
  back = 0.25,                                   -- how much of it more can be survivors of an earlier run
  second = 10, heavy = 15, commander = 25,       -- the waves from which on a second army, vehicles and named commanders come
  joins = 0.4, share = 0.35,                     -- how often the second army does, and how much of the wave it is
  conditions = 3,                                -- at the same time
  runs = 0.3,                                    -- a leader leaves when so few of his wave are left
  points = 12,                                   -- points of troops for one of what you pay with
  repair = 2,
}
-- What each wave of a block is: times the usual size, and what it's worth to them to get into the command post.
R.KINDS = {
  { id = "probe", name = "A small attack", size = 0.7, post = 1 },
  { id = "side", name = "An attack from the side", size = 0.9, post = 1.5 },
  { id = "heavy", name = "Heavy weapons", size = 0.95, post = 1.5 },
  { id = "assault", name = "A full assault", size = 1.35, post = 4 },
  { id = "leader", name = "A leader and his bodyguard", size = 1.15, post = 3 },
}
-- The eight ways to start, where they differ from the first one. debt and stock are in what the army pays with.
R.STARTS = {
  last_redoubt = {},
  overrun = { first_pause = 30, pause = 7, limit = 60, times = 2 },
  whoevers_left = { random = 300 },
  empty_barracks = { nobody = true, stock = 20 },
  kill_team = { best = 6, debt = 14, stock = 0 },
  old_stores = { stores = true },
  nobody_coming = { stock = 40, unpaid = true },
  drop_zone = { scattered = true, capture = 180 },
}

--- A number of a run: its start's, or the usual one.
function R.of(start, key)
  local own = R.STARTS[start][key]
  if own ~= nil then return own end
  return R.T[key]
end
function R.block(n) return ceil(n / 5) end
function R.kind(n) return R.KINDS[(n - 1) % 5 + 1] end
--- The points of a wave. level: 1 to 3, factor: what the last leader's fate and the dispatches make of it.
function R.points(n, size, level, factor)
  local share = W.modes.skirmish.LEVELS[level or 2].share
  return max(24, floor(size * (R.T.first + R.T.more * (n - 1)) * R.kind(n).size * share * (factor or 1) + 0.5))
end
--- What the relays bring in a second.
function R.pays(relays, start)
  if R.STARTS[start].unpaid then return 0 end
  return (R.T.relays[min(#R.T.relays, relays)] or 0) / 60
end
--- What troops cost here, from their points.
function R.price(points) return max(1, ceil(points / R.T.points)) end

--- What the waves survived have been good for, as the army sees it.
function R.score(army, waves)
  local s = W.armies[army].redoubt.score
  return waves == 0 and s.none or s.text:format(s.each * waves)
end

--- The six best soldiers on foot of an army, the dearest first: { ids }.
function R.best(army, n)
  local list = {}
  for id, u in pairs(W.units) do
    if u.army == army and u.cost and not u.monster and not W.muster.is_vehicle(id) and not W.muster.unique(id) and not u.reinforcement and W.muster.stands(id, nil, 600) then list[#list + 1] = u end
  end
  table.sort(list, function(a, b) if a.cost ~= b.cost then return a.cost > b.cost end return a.id < b.id end)
  local out = {}
  for i = 1, n do out[i] = list[(i - 1) % #list + 1].id end
  return out
end

--- Survivors as entries for a force: those of a unit are one group. people: { { unit, name, level }, ... }
function R.entries(people)
  local out, by = {}, {}
  for _, p in ipairs(people) do
    local e = by[p.unit]
    if not e or W.muster.is_vehicle(p.unit) or e.n >= 10 then
      e = { unit = p.unit, n = 0, names = {}, levels = {} }
      out[#out + 1], by[p.unit] = e, e
    end
    e.n = e.n + 1
    e.names[e.n], e.levels[e.n] = p.name, p.level or 1
  end
  return out
end
--- How many points of survivors can come along, and what these ones are worth.
function R.room(size) return floor(size * R.T.back) end
function R.worth(people)
  local n = 0
  for _, p in ipairs(people) do n = n + (W.muster.item(p.unit).cost or 0) end
  return n
end

--- Takes the result of a run into the book of its army: { stores, survivors, runs, best }. Those who came along are used up either way.
function R.take(book, result)
  local d = result.data and result.data.redoubt or {}
  book.runs = (book.runs or 0) + 1
  book.stores = d.stock or 0
  book.best = max(book.best or 0, d.waves or 0)
  local went = {}
  for _, p in ipairs(result.spec.data and result.spec.data.along or {}) do went[p.unit .. "/" .. p.name] = true end
  local left = {}
  for _, p in ipairs(book.survivors or {}) do if not went[p.unit .. "/" .. p.name] then left[#left + 1] = p end end
  if d.left then
    for _, p in ipairs(result.people) do
      -- Whoever leaves with you takes the wounded along.
      if p.side == "allied" and (p.state == "fit" or p.state == "wounded") and W.muster.item(p.unit).army == book.army then
        table.insert(left, 1, { unit = p.unit, name = p.name, kills = p.kills, waves = d.waves, level = min(3, 1 + floor((p.kills or 0) / 5)) })
      end
    end
  end
  for i = #left, 121, -1 do left[i] = nil end    -- shortcut: 120 names at most, until all modes share their records
  book.survivors = left
  return book
end

return R
