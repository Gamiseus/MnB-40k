-- A world that goes on by itself: places on a map, time in small steps, travellers with aims, goods and what they cost, and
-- factions that make war and peace. It draws nothing, needs nothing of the game and knows no names.
--
--   local world = World.define(rules)      what there is, below. Kept in the code, never saved
--   local w = world.new(seed)              the state: plain data, saved whole, and at any moment
--   world.step(w, days)                    any length. It ends early when a rule has set w.stop, and gives back what is left
--
-- rules = {
--   goods = { id = { price, food = true } },
--   places = { id = { x, y, owner, people, rich = 1, troops, makes = { good = a day }, eats = { good = a day }, hidden, remote } },   remote: no trader goes there
--   factions = { id = { like = { other = -100 to 100 }, troops, strongest, wars = false, restless = 0 to 1, fierce } },
--   kinds = { id = { speed, see, bold, outlaw, aim = "trade" | "prowl" | "patrol" | "army" | "go", many = f(w), born = f(w) } },
--   areas = { { x, y, r, speed, free = f(w, party) } },       slow to cross for whoever isn't free there: he goes round
--   All of these are asked when they are there:
--   lasts(w, party, other) -> the hours that a fight between those two goes on, so that somebody can join in. Nothing: it is over at once,
--   speed(w, party), hostile(w, a, b), meet(w, party, other) -> true when it is settled, arrive(w, party, place),
--   assault(w, place, army) -> true when it has to wait, taken(w, place, from, to), beaten(w, party, by), unity(w, faction),
--   news(w, what, a, b, place), hour(w), day(w)
-- }
-- A party is { id, kind, faction, x, y, at = place, goal = { place }, { party } or { x, y }, strength, cargo, home, fight = { with = id, till = hour } }.
local M = {}

local HOURS = 24
local THINK = 4                            -- hours between two decisions of a party
local TOUCH = 4                            -- so near two parties meet
local STORE = 45                           -- days of what it needs that a place wants to have in store
local CHEAP, DEAR, CURVE = 0.4, 3, 0.5     -- the price of a good: at least, at most, and how fast it follows the store
local SPREAD = 0.04                        -- what a market keeps on each side of the price
local SMALL_TRADE = 0.05                   -- of what is missing or too much, what small traders move in a day
local LOTS = { 1, 0.6, 0.3 }                -- the shares of a full hold a trader thinks about
local MARGIN, RATIO = 1.15, 1.25           -- a trader leaves for so much more; a party attacks what is so much weaker
local SIEGE, STORM, TIRED = 4, 1.15, 16    -- days before an assault, how much stronger it has to be, days until they give up
local TRUCE = { 35, 80 }                   -- days
local NEWS = 80
local MOST = 2147483647

-- Helpers. --------------------------------------------------------------------------------------------------------------
--- The keys of a table in order: pairs has none, and a saved world has to go on like one that wasn't saved.
function M.sorted(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  return keys
end
function M.copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = M.copy(v) end
  return out
end
function M.clamp(n, low, high) return math.max(low, math.min(high, n)) end
--- Chance from a stream of its own, kept in w: 1 to n, or without n a number from 0 to 1.
function M.roll(w, stream, n)
  local s = w.rng[stream]
  if not s then
    s = w.seed % MOST
    for i = 1, #stream do s = (s * 31 + stream:byte(i)) % MOST end
    s = s * 48271 % MOST + 1
  end
  s = s * 16807 % MOST
  w.rng[stream] = s
  return n and math.floor(s / MOST * n) + 1 or s / MOST
end
function M.pick(w, stream, list) return #list > 0 and list[M.roll(w, stream, #list)] or nil end
local function apart(a, b)
  local x, y = a.x - b.x, a.y - b.y
  return math.sqrt(x * x + y * y)
end
M.apart = apart
function M.day(w) return math.floor(w.hour / HOURS) end
function M.now(w) return (w.hour + w.part) / HOURS end

--- Who wins when nobody watches. a and b are { n = strength, supply = 1, lead = 1 }, ground = how much it helps b.
--- Gives whether a wins, and the share each of them loses.
function M.fight(w, a, b, ground)
  local x = a.n * (a.supply or 1) * (a.lead or 1) * (0.75 + 0.5 * M.roll(w, "fights"))
  local y = b.n * (b.supply or 1) * (b.lead or 1) * (ground or 1) * (0.75 + 0.5 * M.roll(w, "fights"))
  local won = x > y
  local even = math.min(x, y) / math.max(x, y, 0.001)
  local winner, loser = 0.05 + 0.4 * even * even, 0.4 + 0.35 * (1 - even)
  return won, won and winner or loser, won and loser or winner
end

function M.define(rules)
  local R = { rules = rules }
  local GOODS, goods = rules.goods, M.sorted(rules.goods)
  local ask = function(name, ...) if rules[name] then return rules[name](...) end end
  local function kind(p) return rules.kinds[p.kind] end

  -- The ids of the parties and places in order, made anew only when there are new ones. Those of who is gone stay in it.
  local orders = setmetatable({}, { __mode = "k" })
  local function ids(w, key, stamp)
    local o = orders[w]
    if not o then
      o = {}
      orders[w] = o
    end
    if o[key .. "_at"] ~= stamp then o[key], o[key .. "_at"] = M.sorted(w[key]), stamp end
    return o[key]
  end
  local function party_ids(w) return ids(w, "parties", w.next_id) end
  local function place_ids(w) return ids(w, "places", w.sites) end

  local function tell(w, what, a, b, place)
    w.news[#w.news + 1] = { day = M.day(w), what = what, a = a, b = b, place = place }
    if #w.news > NEWS then table.remove(w.news, 1) end
    ask("news", w, what, a, b, place)
  end
  R.tell = tell

  -- Places. -------------------------------------------------------------------------------------------------------------
  --- A place that wasn't there before, or all that `new` needs of one.
  function R.found(w, id, p)
    local place = {
      id = id, x = p.x, y = p.y, owner = p.owner, people = p.people or 0, rich = p.rich or 1, troops = p.troops or 0, full = p.troops or 0,
      makes = M.copy(p.makes or {}), eats = M.copy(p.eats or {}), stock = {}, hidden = p.hidden, remote = p.remote, hungry = 0, name = p.name,
    }
    w.places[id], w.sites = place, w.sites + 1
    for _, g in ipairs(goods) do place.stock[g] = R.wants(place, g) * (0.75 + 0.5 * M.roll(w, "goods")) end
    return place
  end
  --- Whether somebody can go there.
  function R.open(w, id) local p = w.places[id] return p ~= nil and not p.gone and not p.hidden end
  --- The places that are left, in order. test(place) leaves some out.
  function R.places(w, test)
    local out = {}
    for _, id in ipairs(place_ids(w)) do
      local p = w.places[id]
      if not p.gone and not p.hidden and (not test or test(p)) then out[#out + 1] = p end
    end
    return out
  end
  function R.of(w, faction) return R.places(w, function(p) return p.owner == faction end) end
  --- The nearest place that test says yes to, and how far it is.
  function R.nearest(w, from, test)
    local best, far
    for _, p in ipairs(R.places(w, test)) do
      local d = apart(from, p)
      if p ~= from and (not far or d < far) then best, far = p, d end
    end
    return best, far
  end
  --- A place is no more: whoever lived there and whatever it had is gone.
  function R.destroy(w, id)
    local p = w.places[id]
    p.gone, p.owner, p.people, p.troops, p.siege, p.stock = M.day(w), nil, 0, 0, nil, {}
    tell(w, "destroyed", nil, nil, id)
  end

  -- Goods. --------------------------------------------------------------------------------------------------------------
  --- How much of a good a place likes to have in store.
  function R.wants(place, good) return 8 + STORE * (place.eats[good] or 0) + STORE * 0.6 * (place.makes[good] or 0) end
  -- Who makes a thing has more of it than he wants, and it is cheap there; who eats it has less.
  local function lean(place, good)
    local makes, eats = place.makes[good] or 0, place.eats[good] or 0
    return makes > eats and 0.72 or eats > 0 and 1.2 or 1
  end
  local function price_at(place, good, stock)
    return GOODS[good].price * lean(place, good) * M.clamp((R.wants(place, good) / math.max(stock, 0.5)) ^ CURVE, CHEAP, DEAR)
  end
  --- The price of one, halfway between buying and selling.
  function R.price(w, id, good) return price_at(w.places[id], good, w.places[id].stock[good] or 0) end
  --- What n of a good cost there, or bring with n below 0, and how many there really are. Each one moves the price.
  function R.quote(w, id, good, n)
    local place, sum = w.places[id], 0
    local stock, buys = place.stock[good] or 0, n > 0
    if buys then n = math.min(n, math.floor(stock)) end
    for _ = 1, math.abs(n) do
      sum = sum + price_at(place, good, stock)
      stock = stock + (buys and -1 or 1)
    end
    return sum * (buys and 1 + SPREAD or 1 - SPREAD), math.abs(n)
  end
  --- The same, and the goods change hands.
  function R.trade(w, id, good, n)
    local sum, really = R.quote(w, id, good, n)
    local stock = w.places[id].stock
    stock[good] = (stock[good] or 0) + (n > 0 and -really or really)
    return sum, really
  end

  -- Factions. -----------------------------------------------------------------------------------------------------------
  function R.add_faction(w, id, f)
    w.factions[id] = { id = id, like = M.copy(f.like or {}), war = {}, truce = {}, troops = f.troops or 0, most = f.strongest or (f.troops or 0) * 1.5 }
    return w.factions[id]
  end
  local function trait(id) return rules.factions[id] or rules.factions.anybody or {} end
  function R.likes(w, a, b) return w.factions[a] and w.factions[a].like[b] or 0 end
  function R.like(w, a, b, n)
    for _, pair in ipairs({ { a, b }, { b, a } }) do
      local f = w.factions[pair[1]]
      if f then f.like[pair[2]] = M.clamp((f.like[pair[2]] or 0) + n, -100, 100) end
    end
  end
  function R.at_war(w, a, b) return a ~= b and w.factions[a] ~= nil and w.factions[a].war[b] ~= nil end
  function R.enemies(w, id)
    local out = {}
    for _, other in ipairs(M.sorted(w.factions[id] and w.factions[id].war or {})) do out[#out + 1] = other end
    return out
  end
  function R.war(w, a, b)
    local x, y = w.factions[a], w.factions[b]
    if a == b or not x or not y or x.war[b] then return false end
    x.war[b], y.war[a], x.truce[b], y.truce[a] = M.day(w), M.day(w), nil, nil
    R.like(w, a, b, -20)
    tell(w, "war", a, b)
    return true
  end
  function R.peace(w, a, b, days)
    local x, y = w.factions[a], w.factions[b]
    if not x or not y or not x.war[b] then return false end
    x.war[b], y.war[a] = nil, nil
    x.truce[b] = M.day(w) + (days or TRUCE[1] + M.roll(w, "war", TRUCE[2] - TRUCE[1]))
    y.truce[a] = x.truce[b]
    R.like(w, a, b, 15)
    for _, p in pairs(w.parties) do
      local place = p.siege and w.places[p.siege]
      if place and ((p.faction == a and place.owner == b) or (p.faction == b and place.owner == a)) then R.lift(w, place) end
    end
    tell(w, "peace", a, b)
    return true
  end
  --- Whether there is anything left of it: a place, an army, or troops for one.
  function R.alive(w, id)
    local f = w.factions[id]
    if not f then return false end
    if f.troops >= 20 or R.of(w, id)[1] then return true end
    for _, p in pairs(w.parties) do if p.faction == id and p.kind == "army" then return true end end
    return false
  end
  --- A place gets another owner.
  function R.take(w, id, faction, troops)
    local p = w.places[id]
    local from = p.owner
    R.lift(w, p)
    p.owner, p.troops, p.taken = faction, troops or p.troops, M.day(w)
    ask("taken", w, id, from, faction)
    tell(w, "taken", faction, from, id)
  end

  -- Parties. ------------------------------------------------------------------------------------------------------------
  function R.add(w, k, faction, from, more)
    local p = { id = w.next_id, kind = k, faction = faction, x = from.x, y = from.y, at = from.stock and from.id or nil, strength = 10, cargo = {} }
    for key, v in pairs(more or {}) do p[key] = v end
    w.next_id = w.next_id + 1
    w.parties[p.id] = p
    return p
  end
  function R.remove(w, p)
    if p.siege then R.lift(w, w.places[p.siege]) end
    w.parties[p.id] = nil
  end
  --- The parties in order. test(party) leaves some out.
  function R.parties(w, test)
    local out = {}
    for _, id in ipairs(party_ids(w)) do
      local p = w.parties[id]
      if p and (not test or test(p)) then out[#out + 1] = p end
    end
    return out
  end
  function R.hostile(w, a, b)
    local says = ask("hostile", w, a, b)
    if says ~= nil then return says end
    if a.faction == b.faction then return false end
    if kind(a).outlaw or kind(b).outlaw then return not (kind(a).outlaw and kind(b).outlaw) end
    return R.at_war(w, a.faction, b.faction)
  end
  function R.speed(w, p) return ask("speed", w, p) or kind(p).speed end

  -- Whether the way from a to b leads through a circle.
  local function through(a, b, c)
    local dx, dy = b.x - a.x, b.y - a.y
    local long = dx * dx + dy * dy
    local t = long > 0 and M.clamp(((c.x - a.x) * dx + (c.y - a.y) * dy) / long, 0, 1) or 0
    local x, y = a.x + dx * t - c.x, a.y + dy * t - c.y
    return x * x + y * y < c.r * c.r
  end
  local function target(w, p)
    local g = p.goal
    if not g then return nil end
    if g.place then return w.places[g.place] end
    if g.party then return w.parties[g.party] end
    return g
  end
  -- A point beside a slow area, when the way leads through one: nil when it doesn't, or when he starts or ends in it.
  local function round(w, p, to)
    for _, a in ipairs(rules.areas or {}) do
      if a.speed < 1 and through(p, to, a) and apart(p, a) > a.r * 1.02 and apart(to, a) > a.r and not (a.free and a.free(w, p)) then
        local dx, dy = to.x - p.x, to.y - p.y
        local long = math.sqrt(dx * dx + dy * dy)
        local side = (a.x - p.x) * dy - (a.y - p.y) * dx > 0 and 1 or -1
        return { x = a.x - dy / long * a.r * 1.25 * side, y = a.y + dx / long * a.r * 1.25 * side }
      end
    end
  end
  --- Sends a party somewhere: { place = id }, { party = id } or { x =, y = }.
  function R.go(w, p, goal)
    if p.siege then R.lift(w, w.places[p.siege]) end
    p.goal, p.via = goal, nil
    local to = target(w, p)
    if not to or (to.gone or to.hidden) then p.goal = nil return false end
    if goal.place and goal.place == p.at then p.goal = nil return true end
    p.at = nil
    if not goal.party then p.via = round(w, p, to) end
    return true
  end
  --- The days from a party to a place, a party or a point, at the speed it has now.
  function R.days(w, p, to)
    local via = round(w, p, to)
    local far = via and apart(p, via) + apart(via, to) or apart(p, to)
    return far / math.max(1, R.speed(w, p))
  end

  -- Fights between others. ----------------------------------------------------------------------------------------------
  local function side_of(w, p, n) return { n = n or p.strength, supply = p.supply, lead = ask("unity", w, p.faction) } end
  local function fall_back(w, p)
    local own = R.nearest(w, p, function(q) return q.owner == p.faction or q.id == p.home end)
    if own then R.go(w, p, { place = own.id }) else p.goal = nil end
  end
  --- Two parties fight it out. Gives the winner and the loser, who may be gone.
  function R.battle(w, a, b)
    local won, lose_a, lose_b = M.fight(w, side_of(w, a), side_of(w, b))
    a.strength, b.strength = a.strength * (1 - lose_a), b.strength * (1 - lose_b)
    local winner, loser = won and a or b, won and b or a
    for _, g in ipairs(goods) do
      if loser.cargo[g] then winner.cargo[g] = (winner.cargo[g] or 0) + loser.cargo[g] * 0.7 end
    end
    loser.cargo = {}
    ask("beaten", w, loser, winner)
    tell(w, "beaten", winner.kind, loser.kind, (R.nearest(w, loser) or {}).id)
    if loser.strength < 6 or kind(loser).aim ~= "army" then R.remove(w, loser) else fall_back(w, loser) end
    return winner, loser
  end
  --- They stop fighting, and nobody has won.
  function R.part(w, p)
    local other = p.fight and w.parties[p.fight.with]
    p.fight = nil
    if other and other.fight and other.fight.with == p.id then other.fight = nil end
  end
  --- The siege is over, whoever has won.
  function R.lift(w, place)
    local army = place.siege and w.parties[place.siege.by]
    place.siege = nil
    if army then army.siege = nil end
  end
  --- The army that lies before a place storms it. Gives whether it has won.
  function R.storm(w, place)
    local army = w.parties[place.siege.by]
    local won, lose_a, lose_b = M.fight(w, side_of(w, army), { n = math.max(1, place.troops), supply = place.hungry > 0 and 0.7 or 1, lead = ask("unity", w, place.owner) }, 1.25 + (place.walls or 0))
    place.fought = M.day(w)
    army.strength, place.troops = army.strength * (1 - lose_a), place.troops * (1 - lose_b)
    place.rich, place.people = math.max(0.2, place.rich - 0.12), place.people * 0.97
    if won then
      R.take(w, place.id, army.faction, army.strength * 0.6)
      army.strength = army.strength * 0.4
      fall_back(w, army)
    else
      tell(w, "held", place.owner, army.faction, place.id)
      R.lift(w, place)
      if army.strength < 12 then R.remove(w, army) else fall_back(w, army) end
    end
    return won
  end

  -- What they do. -------------------------------------------------------------------------------------------------------
  -- What n of a good are worth in one go, from a store of so many: the sum that quote counts up, in one step.
  local function lot(place, good, stock, n)
    local each = 2 * (math.sqrt(stock + n) - math.sqrt(stock)) / n * math.sqrt(R.wants(place, good))
    return GOODS[good].price * lean(place, good) * M.clamp(each, CHEAP, DEAR) * n
  end
  --- The best thing to carry from a place: a good, how many, where to, and what it earns.
  function R.bargain(w, id, room, purse, test)
    local best
    local from, all = w.places[id], R.places(w, test)
    for _, g in ipairs(goods) do
      local stock = from.stock[g] or 0
      local most = math.min(room / (GOODS[g].size or 1), math.floor(stock))
      local here = most >= 4 and price_at(from, g, stock)
      for _, q in ipairs(here and all or {}) do
        if q ~= from and not q.siege then
          local have = q.stock[g] or 0
          if price_at(q, g, have) > here * MARGIN then
            for _, share in ipairs(LOTS) do
              local n = math.floor(math.min(most, (purse or 1e9) / (here * 1.2)) * share)
              local gain = n > 0 and lot(q, g, have, n) * (1 - SPREAD) - lot(from, g, stock - n, n) * (1 + SPREAD) or 0
              local worth = gain / (60 + apart(from, q))
              if gain > 0 and (not best or worth > best.worth) then best = { good = g, n = n, place = q.id, gain = gain, worth = worth } end
            end
          end
        end
      end
    end
    return best
  end
  local function sell_all(w, p)
    for _, g in ipairs(goods) do
      if p.cargo[g] then R.trade(w, p.at, g, -math.floor(p.cargo[g])) end
    end
    p.cargo = {}
  end
  local AIMS = {}
  function AIMS.trade(w, p)
    if p.goal or not p.at then
      if not p.goal then fall_back(w, p) end
      return
    end
    sell_all(w, p)
    if M.roll(w, "trade") < 0.6 then return end          -- they have other things to do in a port as well
    local function safe(q) return not q.remote and (q.owner == nil or not R.at_war(w, p.faction, q.owner)) end
    local best = R.bargain(w, p.at, p.room or 40, nil, safe)
    if best then
      R.trade(w, p.at, best.good, best.n)
      p.cargo[best.good] = best.n
      R.go(w, p, { place = best.place })
    end
  end
  function AIMS.prowl(w, p)
    local home = p.home and w.places[p.home]
    if p.goal then return end
    if p.at and next(p.cargo) then sell_all(w, p) end
    local from = home or p
    local turn, far = M.roll(w, "parties") * 6.283, 30 + 110 * M.roll(w, "parties")
    if next(p.cargo) and home and not home.gone then R.go(w, p, { place = home.id })
    else R.go(w, p, { x = from.x + math.cos(turn) * far, y = from.y + math.sin(turn) * far }) end
  end
  function AIMS.patrol(w, p)
    if p.goal or M.roll(w, "parties") < 0.7 then return end
    local own = R.of(w, p.faction)
    if #own == 0 then own = R.places(w) end
    local to = M.pick(w, "parties", own)
    if to then R.go(w, p, { place = to.id }) end
  end
  function AIMS.army(w, p)
    if p.siege or (p.goal and not p.goal.party) then return end
    local place = p.at and w.places[p.at]
    if place and place.owner == p.faction then
      -- Home again: it goes back to where the next army comes from.
      local f = w.factions[p.faction]
      f.troops = f.troops + p.strength
      R.remove(w, p)
    else fall_back(w, p) end
  end
  function AIMS.go() end

  -- Looks round: who to chase, who to run from.
  local function look(w, p, all)
    local k = kind(p)
    local see = (k.see or 0) * (k.see or 0)
    if see == 0 or p.at or p.siege then return end
    local prey, danger, near, close
    for i = 1, #all do
      local q = all[i]
      local dx, dy = q.x - p.x, q.y - p.y
      local d = dx * dx + dy * dy
      if d < see and q ~= p and not q.at and not q.siege and not q.fight and w.parties[q.id] and R.hostile(w, p, q) then
        if k.bold and p.strength > q.strength * RATIO and (not near or d < near) then prey, near = q, d
        elseif kind(q).bold and q.strength > p.strength * RATIO and (not close or d < close) then danger, close = q, d end
      end
    end
    if danger and k.aim ~= "army" then
      if not p.flees then
        p.flees = true
        fall_back(w, p)
      end
    elseif prey and not (p.tired and p.tired > w.hour) then
      if not (p.goal and p.goal.party) then p.tired_at, p.errand = w.hour + 30, k.aim == "army" and p.goal or nil end
      p.goal, p.via, p.flees = { party = prey.id }, nil, nil
    else p.flees = nil end
  end

  local function arrive(w, p)
    local g = p.goal
    p.goal, p.via, p.flees = nil, nil, nil
    if g.place then
      p.at = g.place
      local place = w.places[g.place]
      p.x, p.y = place.x, place.y
      ask("arrive", w, p, g.place)
      if not w.parties[p.id] then return end
      if kind(p).aim == "army" and place.owner and R.at_war(w, p.faction, place.owner) then
        p.at = nil
        if place.siege then fall_back(w, p) else
          place.siege, p.siege = { by = p.id, faction = p.faction, since = M.day(w) }, place.id
          tell(w, "siege", p.faction, place.owner, place.id)
        end
      end
    end
  end

  local function fight_out(w, p, q)
    R.part(w, p)
    if R.hostile(w, p, q) then R.battle(w, p, q) end
    if w.parties[p.id] and p.errand then R.go(w, p, p.errand) end
    p.errand = nil
  end
  local function catch(w, p, q)
    p.goal, p.via = nil, nil
    if ask("meet", w, p, q) then return end
    if q.fight or not R.hostile(w, p, q) then return end
    local hours = ask("lasts", w, p, q)
    if not hours then return fight_out(w, p, q) end
    p.fight, q.fight = { with = q.id, till = w.hour + hours }, { with = p.id, till = w.hour + hours }
  end
  local function fights(w)
    for _, id in ipairs(party_ids(w)) do
      local p = w.parties[id]
      if p and p.fight then
        local q = w.parties[p.fight.with]
        if not q then p.fight = nil elseif p.fight.till <= w.hour then fight_out(w, p, q) end
      end
    end
  end

  local function move(w, days)
    for _, id in ipairs(party_ids(w)) do
      local p = w.parties[id]
      local to = p and p.goal and not p.fight and (p.via or target(w, p))
      if to then
        local speed = R.speed(w, p) * days
        for _, a in ipairs(rules.areas or {}) do
          if apart(p, a) < a.r then speed = speed * (a.free and a.free(w, p) and math.max(1, a.fast or 1) or a.speed) end
        end
        local dx, dy = to.x - p.x, to.y - p.y
        local far = math.sqrt(dx * dx + dy * dy)
        local reach = p.goal.party and not p.via and TOUCH or 0
        if far <= speed + reach then
          if p.via then
            p.x, p.y, p.via = to.x, to.y, nil
            if not p.goal.party then p.via = round(w, p, target(w, p)) end
          elseif p.goal.party then
            p.x, p.y = p.x + dx * 0.5, p.y + dy * 0.5
            catch(w, p, to)
          else
            p.x, p.y = to.x, to.y
            arrive(w, p)
          end
        else p.x, p.y = p.x + dx / far * speed, p.y + dy / far * speed end
      elseif p and p.goal and not p.fight then p.goal, p.via = nil, nil end
    end
  end

  local function think(w)
    local all = R.parties(w)
    for i = 1, #all do
      local p = all[i]
      if (p.id + w.hour) % THINK == 0 and w.parties[p.id] and not p.fight then
        local k = kind(p)
        local hunted = p.goal and p.goal.party and w.parties[p.goal.party]
        if p.goal and p.goal.party and k.aim and (not hunted or hunted.at or p.tired_at and p.tired_at < w.hour) then
          p.tired, p.goal = w.hour + 48, nil
          if p.errand then R.go(w, p, p.errand) end
          p.errand = nil
        end
        if k.aim then
          look(w, p, all)
          AIMS[k.aim](w, p)
        end
      end
    end
  end

  -- A day. --------------------------------------------------------------------------------------------------------------
  -- How much of each good is made for what is eaten: small traders can't bring what nobody makes.
  local function supply(w)
    local out = {}
    for _, g in ipairs(goods) do
      local makes, eats = 0, 0
      for _, p in pairs(w.places) do if not p.gone then makes, eats = makes + (p.makes[g] or 0), eats + (p.eats[g] or 0) end end
      out[g] = eats > 0 and math.min(1, makes / eats) or 1
    end
    w.supply = out
  end
  -- How many places each faction has, and whether there is anything left of it, once a day for all of them.
  local function count(w)
    local has, lives = {}, {}
    for _, p in pairs(w.places) do if p.owner and not p.gone and not p.hidden then has[p.owner] = (has[p.owner] or 0) + 1 end end
    for id, f in pairs(w.factions) do lives[id] = f.troops >= 20 or has[id] ~= nil end
    for _, p in pairs(w.parties) do if p.kind == "army" then lives[p.faction] = true end end
    return has, lives
  end
  local function place_day(w, place, has)
    local shut, hungry = place.siege ~= nil, false
    for _, g in ipairs(goods) do
      local have, want = place.stock[g] or 0, R.wants(place, g)
      have = have + (place.makes[g] or 0) * (shut and 0.3 or 1) * (0.6 + 0.4 * place.rich)
      local eats = place.eats[g] or 0
      if eats > 0 and GOODS[g].food and have < eats then hungry = true end
      have = math.max(0, have - eats)
      local there = eats > 0 and want * w.supply[g] or want
      if not shut then have = have + (there - have) * SMALL_TRADE end
      place.stock[g] = math.min(have, want * 4)
    end
    place.hungry = hungry and place.hungry + 1 or 0
    if hungry then
      place.rich, place.people = math.max(0.2, place.rich - 0.008), place.people * 0.997
    elseif shut then place.rich = math.max(0.2, place.rich - 0.006)
    else place.rich = place.rich + (1 - place.rich) * 0.004 end
    if shut then place.troops = place.troops * (hungry and 0.95 or 0.985)
    elseif place.owner and place.full > 0 then
      -- The last place of a faction has everybody it can send.
      local full = place.full * (0.5 + 0.5 * place.rich) * (has[place.owner] == 1 and 2.2 or 1)
      place.troops = place.troops + (full - place.troops) * 0.03
    end
  end

  local function siege_day(w, place)
    local s = place.siege
    local army = s and w.parties[s.by]
    if s and not army then place.siege = nil return end
    if not s then return end
    if not kind(army).aim then return end             -- whoever isn't moved by the world decides for himself
    army.strength = army.strength * 0.99
    local days, ground = M.day(w) - s.since, 1.25 + (place.walls or 0)
    if days >= SIEGE and army.strength > place.troops * ground * STORM then
      if not ask("assault", w, place, army) then R.storm(w, place) end
    elseif days > TIRED then
      tell(w, "held", place.owner, army.faction, place.id)
      R.lift(w, place)
      fall_back(w, army)
    end
  end

  --- Sends an army of a faction to a place. Without one it looks for the weakest that is near. nil when there is no point.
  function R.march(w, id, to, strength)
    local f, own = w.factions[id], R.of(w, id)
    if not to then
      local best
      for _, q in ipairs(R.places(w, function(q) return q.owner and q.owner ~= id and f.war[q.owner] ~= nil and not q.siege end)) do
        local _, far = R.nearest(w, q, function(o) return o.owner == id end)
        local worth = (q.troops + 25) * (120 + (far or 300))
        if not best or worth < best then best, to = worth, q end
      end
      if not to then return nil end
    end
    strength = strength or math.min(f.troops * 0.75, to.troops * 2.2 + 30)
    if strength < 25 then return nil end
    f.troops = math.max(0, f.troops - strength)
    local from = R.nearest(w, to, function(o) return o.owner == id end)
    if not from then                                    -- a faction without land comes out of nowhere
      local turn = M.roll(w, "war") * 6.283
      from = { x = to.x + math.cos(turn) * 120, y = to.y + math.sin(turn) * 120 }
    end
    local army = R.add(w, "army", id, from, { strength = strength, home = from.id })
    R.go(w, army, { place = to.id })
    tell(w, "march", id, to.owner, to.id)
    return army
  end

  local function faction_day(w, id, ids, lives)
    local f, rule, own = w.factions[id], trait(id), R.of(w, id)
    local rich = 0
    for _, p in ipairs(own) do rich = rich + p.rich * p.full end
    f.troops = math.min(f.most, f.troops + 0.35 + rich * 0.012)
    if rule.wars == false then return end
    for _, other in ipairs(ids) do
      local o = w.factions[other]
      if id < other and trait(other).wars ~= false and lives[id] and lives[other] then
        local fierce = rule.fierce or trait(other).fierce
        if f.war[other] then
          local long, worn = M.day(w) - f.war[other], f.troops < f.most * 0.3 or o.troops < o.most * 0.3
          if not fierce and long > 20 and M.roll(w, "war") < (worn and 0.05 or 0.012) then R.peace(w, id, other) end
        elseif M.day(w) >= (f.truce[other] or 0) and R.likes(w, id, other) <= -30 then
          if M.roll(w, "war") < 0.02 * ((rule.restless or 0.5) + (trait(other).restless or 0.5)) then R.war(w, id, other) end
        end
      end
    end
    local armies = 0
    for _, p in pairs(w.parties) do if p.faction == id and p.kind == "army" then armies = armies + 1 end end
    if armies < 1 + math.floor(#own / 4) and f.troops > f.most * 0.45 and next(f.war) and M.roll(w, "war") < 0.08 + 0.12 * (rule.restless or 0.5) then R.march(w, id) end
  end

  local function day(w)
    supply(w)
    local has, lives = count(w)
    for _, id in ipairs(place_ids(w)) do
      local p = w.places[id]
      if not p.gone and not p.hidden then
        place_day(w, p, has)
        siege_day(w, p)
      end
    end
    local ids = M.sorted(w.factions)
    for _, id in ipairs(ids) do faction_day(w, id, ids, lives) end
    for _, k in ipairs(M.sorted(rules.kinds)) do
      local rule = rules.kinds[k]
      if rule.many then
        local n = 0
        for _, p in pairs(w.parties) do if p.kind == k then n = n + 1 end end
        if n < rule.many(w) then rule.born(w, k) end
      end
    end
    ask("day", w)
  end

  -- Time. ---------------------------------------------------------------------------------------------------------------
  function R.new(seed)
    local w = { seed = seed, rng = {}, hour = 0, part = 0, places = {}, parties = {}, factions = {}, next_id = 1, sites = 0, news = {} }
    for _, id in ipairs(M.sorted(rules.factions)) do if id ~= "anybody" then R.add_faction(w, id, rules.factions[id]) end end
    for _, id in ipairs(M.sorted(rules.places)) do R.found(w, id, rules.places[id]) end
    return w
  end
  function R.step(w, days)
    local left = days * HOURS
    w.stop = nil
    while left > 1e-9 and not w.stop do
      local go = math.min(left, 1 - w.part)
      move(w, go / HOURS)
      w.part, left = w.part + go, left - go
      if w.part >= 1 - 1e-9 then
        w.hour, w.part = w.hour + 1, 0
        fights(w)
        think(w)
        ask("hour", w)
        if w.hour % HOURS == 0 then day(w) end
      end
    end
    return math.max(0, left / HOURS)
  end
  return R
end

return M
