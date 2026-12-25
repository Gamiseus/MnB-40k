-- The front: who holds the 78 sites, what they give, and the two enemies, who each attack every turn and fight each other.
--
-- c.sites[id] = { owner = "you", "one", "two" or nil, garrison = points, damage = 0 to 3, since = turn, battles, last, dead, ... }
-- c.plans is what the enemies do at the end of this turn, c.next_plans what they do after that.
local W = MnB40k

local GARRISON = { 70, 95, 125, 155 }      -- points a garrison grows to, by act. A site just taken has half
local DIG_IN = 10                          -- points a garrison gets back in a turn
local ATTACK = { 115, 155, 205, 255 }      -- points an enemy sends against a site, by act, give or take a quarter
local GROWTH = { 55, 75, 95, 115 }         -- points an enemy gets every turn, by act
local PER_SITE = 2                         -- and for each site it holds
local RESERVE = { 400, 550, 700, 850 }     -- the most it has waiting, by act
local TOO_WEAK = 0.45                      -- with less than this share of an attack it stays at home
local LUCK = 0.25                          -- the most that luck adds or takes away for either side
local GROUND = { fort = 0.35, high = 0.15, cover = 0.1, below = 0.1, open = -0.1 }   -- what the ground adds for whoever defends
local RUBBLE = -0.08                       -- for each step of damage: walls that have come down
local CUT_OFF = 0.75                       -- of its strength, when no friendly site is next door
local BLIND = 0.6                          -- what an enemy knows about how strong a garrison is
local BEFORE = -5                          -- the turn since which everybody has held what he holds at the start
local HOLDS = { winning = 0.45, even = 0.33, losing = 0.15, last = 0 }  -- your share of the sites, in a custom campaign
local SMALL_FRY = 1.5                        -- how much less an enemy cares for your sites while somebody else holds more than you
local ENOUGH = 2                           -- sites of a place you need at least for its bonus
local TIRED = 6                            -- how much less anybody wants a site that has just been fought over
local LAST_SITE = 3                        -- times the usual garrison, when you start with a single site
local EMPTY = 0.12                         -- the share that nobody holds
local NEST_EVERY = 6                       -- turns between the attacks out of the nest on the space hulk
local RIGGED = 0.4                         -- what is left of those who take a site that is full of explosives
local PEOPLE_EVERY = 6                     -- turns between the crowds at the gate, a thousand people each
local MOB_EVERY = 10                       -- turns between the mobs that join whoever holds their moon

return function(C)
  local SITES = require("mud_and_blood_40000/campaign/sites")
  local PLACES = W.data("places")
  local places, list, info = {}, {}, {}
  for id, p in pairs(PLACES) do places[#places + 1] = id end
  table.sort(places, function(a, b) return PLACES[a].nr < PLACES[b].nr end)
  for _, place in ipairs(places) do
    local inside = {}
    for id, s in pairs(PLACES[place].sites) do inside[s.nr] = id end
    for nr, id in ipairs(inside) do
      list[#list + 1] = id
      local tags = {}
      for _, tag in ipairs(SITES.sites[id].tags) do tags[tag] = true end
      info[id] = { place = place, nr = nr, text = PLACES[place].sites[id], gives = SITES.sites[id], tags = tags, next = {} }
    end
  end
  for _, a in ipairs(list) do
    for _, b in ipairs(list) do
      local x, y = info[a], info[b]
      local near
      if a ~= b and x.place == y.place then
        local step = math.abs(x.nr - y.nr)
        near = step == 1 or step == 5 or x.gives.links or y.gives.links or x.gives.bridge == b or y.gives.bridge == a
      elseif a ~= b then
        near = x.gives.port and y.gives.port
          and (PLACES[x.place].system == PLACES[y.place].system or a == "the_long_deck" or b == "the_long_deck")
      end
      if near then x.next[#x.next + 1] = b end
    end
  end

  C.places, C.sites, C.opens = places, list, SITES.opens
  --- What is known about a site: { place, nr, text (data/places.lua), gives, tags, next }
  function C.site(id) return info[id] end
  function C.place_of(site) return site and info[site].place end
  function C.system_of(place) return PLACES[place].system end
  --- As it stands inside a sentence: "the Lower Habs".
  function C.site_name(id) return (info[id].text.name:gsub("^The ", "the ")) end
  function C.place_name(id) return PLACES[id].name end
  function C.tagged(site, tag) return info[site].tags[tag] == true end

  --- Whether a place is part of this campaign and the war has got there.
  function C.is_open(c, place) return c.places[place] ~= nil and (c.places[place].open or false) end
  function C.owner(c, site) return c.sites[site] and c.sites[site].owner end
  function C.holds(c, site) return C.owner(c, site) == "you" end
  --- The sites of a side, in order.
  function C.held(c, side)
    local out = {}
    for _, id in ipairs(list) do
      if c.sites[id] and c.sites[id].owner == side then out[#out + 1] = id end
    end
    return out
  end
  --- Who holds more sites of a place than anybody else, and how many each has.
  function C.majority(c, place)
    local n = { you = 0, one = 0, two = 0 }
    for _, s in pairs(PLACES[place].sites) do
      local owner = C.owner(c, s.id)
      if owner then n[owner] = n[owner] + 1 end
    end
    for side, k in pairs(n) do
      local most = k > 0
      for other, o in pairs(n) do if other ~= side and o >= k then most = false end end
      if most then return side, n end
    end
    return nil, n
  end
  --- The enemies of this campaign, in order.
  function C.enemies(c)
    local out = {}
    for _, side in ipairs(C.ENEMIES) do if c.sides[side] and not c.sides[side].gone then out[#out + 1] = side end end
    return out
  end
  function C.strongest(c)
    local best
    for _, side in ipairs(C.enemies(c)) do
      if not best or #C.held(c, side) > #C.held(c, best) then best = side end
    end
    return best
  end
  -- The seam lies between the first three wrecks of the hulk and the last two.
  local function half(id) return info[id].place == "mother_of_splinters" and id ~= "the_seam" and (info[id].nr < 4 and 1 or 2) or nil end
  --- Whether a side gets from one site to the next. Clamps, doors and gaps that you hold stand in an enemy's way.
  function C.way(c, from, to, side)
    if side == "you" then return true end
    local a, b = info[from].place, info[to].place
    if a ~= b then return not ((a == "pilgrim_anchorage" or b == "pilgrim_anchorage") and C.holds(c, "clamps_one_and_two")) end
    if to == "the_spine" and C.holds(c, to) then return false end
    return not (half(from) and half(to) and half(from) ~= half(to) and C.holds(c, "the_seam"))
  end
  -- A site of yours that an enemy can't get at: beyond the seam, or the cells while the whole prison round them is yours.
  local function out_of_reach(c, side, id)
    if not C.holds(c, id) then return false end
    if id == "block_omega" then return C.omega_safe(c) end
    if not half(id) or not C.holds(c, "the_seam") then return false end
    for _, other in ipairs(list) do if half(other) == half(id) and C.owner(c, other) == side then return false end end
    return true
  end
  --- Whether what you keep in Block Omega is safe: you hold all of Bridle.
  function C.omega_safe(c)
    if not c.places.bridle then return false end
    local _, n = C.majority(c, "bridle")
    return n.you == 6 and C.gives(c, "block_omega")
  end
  --- How many of a site's neighbours a side holds, and can come from.
  function C.beside(c, site, side)
    local n = 0
    for _, id in ipairs(info[site].next) do if C.owner(c, id) == side and C.way(c, id, site, side) then n = n + 1 end end
    return n
  end

  --- The points a garrison grows to by itself.
  function C.full_garrison(c) return GARRISON[c.act] end

  -- The start. ----------------------------------------------------------------------------------------------------------
  local function set(c, id, side)
    local s = c.sites[id]
    s.owner, s.garrison = side, side and GARRISON[c.act] or 0
    if not c.places[info[id].place].open then s.garrison = GARRISON[C.opens[info[id].place]] end
  end
  local function shuffled(c, ids)
    local out = C.copy(ids)
    for i = #out, 2, -1 do
      local k = C.roll(c, "start", i)
      out[i], out[k] = out[k], out[i]
    end
    return out
  end

  --- A site that nobody holds yet.
  function C.new_site() return { garrison = 0, damage = 0, since = BEFORE, battles = 0, dead = 0 } end
  function C.start_front(c)
    local o, all = c.options, {}
    for _, place in ipairs(places) do
      if o.systems == nil or o.systems[PLACES[place].system] then
        c.places[place] = { open = o.mode == "custom" or C.opens[place] == 1 }
      end
    end
    for _, id in ipairs(list) do
      if c.places[info[id].place] then
        c.sites[id] = C.new_site()
        if not SITES.places[info[id].place].nobody then all[#all + 1] = id end
      end
    end
    local story = C.told(c)
    if story then
      for _, side in ipairs(C.enemies(c)) do
        for _, id in ipairs(C.side(c, side).holds) do
          if c.sites[id] and not c.sites[id].owner then set(c, id, side) end
        end
      end
      for _, id in ipairs(story.holds) do set(c, id, "you") end
    else
      -- Yours: next to home first. Theirs: what their army holds in the war, then the rest by turns, a place at a time.
      local home = c.places[C.own(c).hub] and C.own(c).hub or info[all[1]].place
      local want = math.max(1, math.floor(#all * HOLDS[o.start]))
      local mine = {}
      for _, id in ipairs(all) do if info[id].place == home then mine[#mine + 1] = id end end
      for _, id in ipairs(C.own(c).holds) do mine[#mine + 1] = id end
      for _, id in ipairs(shuffled(c, all)) do mine[#mine + 1] = id end
      for _, id in ipairs(mine) do
        if want > 0 and c.sites[id] and not c.sites[id].owner then
          set(c, id, "you")
          if o.start == "last" then c.sites[id].garrison, c.sites[id].fortified = c.sites[id].garrison * LAST_SITE, true end
          want = want - 1
        end
      end
      local enemies = C.enemies(c)
      for _, side in ipairs(enemies) do
        for _, id in ipairs(C.side(c, side).holds) do
          if c.sites[id] and not c.sites[id].owner then set(c, id, side) end
        end
      end
      for _, id in ipairs(shuffled(c, all)) do
        if not c.sites[id].owner and not C.chance(c, "start", EMPTY) then
          local fewest = enemies[1]
          for _, side in ipairs(enemies) do if #C.held(c, side) < #C.held(c, fewest) then fewest = side end end
          set(c, id, fewest)
        end
      end
    end
    for _, side in ipairs(C.enemies(c)) do c.sides[side].strength = RESERVE[1] / 2 end
    c.home = c.places[C.own(c).hub] and C.own(c).hub or C.place_of((C.held(c, "you"))[1] or all[1])
    C.mark_places(c)
  end

  --- Notes which places you have been driven out of. Coming back ends it.
  function C.mark_places(c)
    for _, place in ipairs(places) do
      local p = c.places[place]
      if p and not p.destroyed then
        local _, n = C.majority(c, place)
        if n.you > 0 then
          p.yours, p.lost = true, nil
        elseif p.yours and not p.lost then
          p.lost = c.turn
          C.say(c, "You have been driven out of {place}. Whatever you wanted to do there has to wait until you're back.", { place = PLACES[place].name })
        end
      end
    end
  end

  -- Changes. ------------------------------------------------------------------------------------------------------------
  --- A site changes hands. side nil: nobody holds it. garrison: points that stay there.
  function C.take(c, id, side, garrison)
    local s = c.sites[id]
    if not s or (side and SITES.places[info[id].place].nobody) then return false end
    local was = s.owner
    if was ~= side then
      s.from, s.owner, s.since = was, side, c.turn
      s.rigged, s.tower, s.fortified = nil, nil, nil
      if was == "you" then C.site_lost(c, id, side) end
      C.cells_change_hands(c, id, side)
    end
    s.garrison = garrison or (side and GARRISON[c.act] / 2 or 0)
    C.mark_places(c)
    return was ~= side
  end
  --- 1: scarred, 2: burnt out, 3: rubble. A fuel or food store that goes up is missed by every army.
  function C.damage(c, id, n)
    local s = c.sites[id]
    if not s then return end
    local was = s.damage
    s.damage = C.clamp(was + n, 0, 3)
    if n > 0 then s.burnt = c.turn end
    if s.damage == 3 and was < 3 then
      if id == "tank_farm_six" then
        c.no_fuel = c.turn + 5
        C.say(c, "{site} has burned down. Every army is short of fuel for five turns.", { site = C.site_name(id) })
      elseif id == "silo_row" then
        c.hungry = c.turn + 8
        C.say(c, "The silos at {site} have blown up, and every army goes hungry.", { site = C.site_name(id) })
      elseif id == "fuel_ring" then
        for _, x in ipairs({ "the_spine", "gate_seven" }) do c.sites[x].damage = math.min(3, c.sites[x].damage + 1) end
        C.say(c, "A tank in {site} has exploded and taken a quarter of the station with it.", { site = C.site_name(id) })
      end
    end
  end
  function C.strengthen(c, side, n)
    local s = c.sides[side]
    if s then s.strength = math.max(0, s.strength + n) end
  end
  --- An enemy that can't attack for so many turns.
  function C.weaken(c, side, turns)
    local s = c.sides[side]
    if s then s.weak = math.max(s.weak, c.turn + turns) end
  end
  --- n more sites for you, or fewer below 0: the easiest ones near where it happened.
  function C.shift_sites(c, n, ctx)
    local near = ctx.place or C.place_of(ctx.site)
    local function best(test, score)
      local found, high
      for _, id in ipairs(list) do
        local s = c.sites[id]
        if s and test(s, id) and C.is_open(c, info[id].place) and not SITES.places[info[id].place].nobody then
          local points = score(s, id) + (info[id].place == near and 500 or 0)
          if not high or points > high then found, high = id, points end
        end
      end
      return found
    end
    for _ = 1, math.abs(n) do
      if n > 0 then
        local id = best(function(s) return s.owner ~= "you" end, function(s, id) return C.beside(c, id, "you") * 60 - s.garrison end)
        if not id then return end
        C.take(c, id, "you")
        C.say(c, "You hold {site} as well now.", { site = C.site_name(id) })
      else
        local id = best(function(s) return s.owner == "you" end, function(s) return -s.garrison end)
        if not id then return end
        local side = ctx.side or C.strongest(c)
        C.take(c, id, side)
        C.say(c, "{enemy} have taken {site}.", { enemy = side and C.called(c, side) or "others", site = C.site_name(id) })
      end
    end
  end
  --- Whether a site gives its bonus now.
  function C.gives(c, id)
    local s = c.sites[id]
    if not s or (s.barren or 0) > c.turn then return false end
    return not (s.damage >= 2 and C.cinders(c))
  end

  --- Everything your sites and places give, added up.
  function C.tally(c)
    local t = { money = 0, recruits = 0, heal = 0, repair = 0, kit = 0, card = 0, vehicles = 1, equipment = 1, shows = {}, has = {}, mods = {} }
    local eats = C.own(c).eats
    local function count(gives, id, damage)
      gives = eats and gives.eats or gives
      if gives.from and not (C.holds(c, gives.from) and C.gives(c, gives.from)) then return end
      -- Whoever you have let down there doesn't join you any more.
      local place = c.places[info[id] and info[id].place or id]
      if gives.recruits and place and place.abandoned then t.recruits = t.recruits - gives.recruits end
      for key in pairs({ money = 1, recruits = 1, heal = 1, repair = 1, kit = 1, card = 1 }) do
        t[key] = t[key] + (gives[key] or 0) * (key == "money" and 1 - damage * 0.2 or 1)
      end
      t.vehicles, t.equipment = t.vehicles * (gives.vehicles or 1), t.equipment * (gives.equipment or 1)
      if gives.shows then t.shows[gives.shows] = true end
      for key, v in pairs(gives) do if v == true then t.has[key] = id end end
      for _, m in ipairs(gives.mods or {}) do t.mods[#t.mods + 1] = { mod = m, from = id } end
    end
    for _, id in ipairs(list) do
      if C.holds(c, id) and C.gives(c, id) then
        count(info[id].gives, id, c.sites[id].damage)
        t.money = t.money + (c.sites[id].tower or 0)
      end
    end
    for _, place in ipairs(places) do
      local p = c.places[place]
      local side, held = C.majority(c, place)
      if p and p.open and side == "you" and held.you >= ENOUGH and not (p.barren and p.barren > c.turn) then
        t.has[place] = true
        count(SITES.places[place], place, 0)
      end
    end
    if c.spares then t.repair = t.repair + 1 end
    if c.no_fuel and c.no_fuel > c.turn then t.vehicles = t.vehicles * 1.3 end
    return t
  end

  --- What your sites change in a battle, and what the ground of a place forbids. See effects.lua for the ids.
  function C.site_mods(c, offer)
    local out, t = {}, C.tally(c)
    local function add(id, n, from, side, more)
      local m = { id = id, n = n, side = side or "allied", why = info[from] and info[from].text.name or C.place_name(from) }
      for k, v in pairs(more or {}) do m[k] = v end
      out[#out + 1] = m
    end
    for _, e in ipairs(t.mods) do
      local where = info[e.from] and info[e.from].place or e.from
      if e.mod.where == "all" or (e.mod.where == "place" and where == offer.place) or e.from == offer.site then
        local gun = e.mod.id == "card" and e.mod.card and C.own(c).gets.favour
        if e.mod.id ~= "card" or gun then add(e.mod.id, e.mod.n, e.from, e.mod.side, { calls = e.mod.calls, unit = e.mod.unit, card = gun }) end
      end
    end
    if t.card > 0 then add("card", t.card, t.has.saint_orlans_rest and "saint_orlans_rest" or "gants_chair") end
    if t.has.plans and (offer.type == "storm_the_stronghold" or offer.type == "boarding_action") then add("knows", true, "the_data_crypt") end
    for _, id in ipairs({ "red_cathedral", "listening_tree", "gravediggers_town" }) do
      if info[id].place == offer.place and C.holds(c, id) and C.gives(c, id) then add("no_surprise", true, id) end
    end
    if offer.kind == "attack" then
      for _, id in ipairs({ "the_gardens", "the_grain_sea", "the_warren", "under_ice" }) do
        if info[id].place == offer.place and id ~= offer.site and C.holds(c, id) then add("hidden", 0.6, id) end
      end
    end
    if offer.site == "crawler_city" and C.holds(c, "last_pump") and offer.kind == "attack" then add("knows", true, "last_pump") end
    if offer.place == "vesper_ix" and not C.holds(c, "relay_hill") and (W.conditions == nil or W.conditions.may("the_signal_is_loud")) and C.own(c).orders then
      add("condition", "the_signal_is_loud", "relay_hill")
    end
    -- A store that has burned down is missed by the enemies too, and fuel goes only where you let it.
    if offer.against and not C.side(c, offer.against).eats then
      local dry = (c.no_fuel or 0) > c.turn and "tank_farm_six" or C.holds(c, "the_causeway") and "the_causeway"
      if dry then add("breakdowns", true, dry, "axis") end
    end
    if (c.hungry or 0) > c.turn then add("morale", 0.9, "silo_row", "axis") end
    -- Two worlds that nothing heavy gets to unless somebody keeps the way open, and one with a single landing field.
    if offer.place == "thornmere" then
      if not C.holds(c, "kettle_trail") then add("no_tanks", true, "kettle_trail") end
      if not C.holds(c, "the_burn") then add("no_air", true, "the_burn") end
      if offer.against and C.owner(c, "kettle_trail") ~= offer.against then add("no_tanks", true, "kettle_trail", "axis") end
      if offer.against and C.owner(c, "the_burn") ~= offer.against then add("no_air", true, "the_burn", "axis") end
    elseif offer.place == "lament" and c.sites.the_orbital_tether.damage == 3 then
      add("no_vehicles", true, "the_orbital_tether")
      add("no_vehicles", true, "the_orbital_tether", "axis")
    end
    if c.flares_off and offer.place == "gants_furnace" then add("condition", "night", "flare_field") end
    if c.light_out then
      add("no_reserves", true, "widows_light")
      add("no_reserves", true, "widows_light", "axis")
    end
    local against = offer.against and C.side(c, offer.against)
    if (c.lessons or 0) > 0 and against and against.eats then add("damage", 1 + math.min(6, c.lessons) * 0.05, "lament") end
    return out
  end

  -- What some sites let you do. false when you don't hold them.
  --- The Dykes: floods another site of that world.
  function C.flood(c, site)
    local dykes = info[site].place == "harrows_tithe" and C.holds(c, "the_dykes") and C.gives(c, "the_dykes")
    if not dykes or c.sites[site].flooded then return false end
    c.sites[site].flooded = true
    c.sites[site].garrison = C.round(c.sites[site].garrison / 2)
    C.say(c, "You have opened the dykes, and {site} is under water.", { site = C.site_name(site) })
    return true
  end
  --- Flare Field: turns the flares on that moon off or on. Without them its battles are fought in the dark.
  function C.flares(c, on)
    if not C.holds(c, "flare_field") then return false end
    c.flares_off = not on or nil
    return true
  end
  --- Widow's Light: while it is out, nobody gets reinforcements from outside, you included.
  function C.light(c, on)
    if not C.holds(c, "widows_light") then return false end
    c.light_out = not on or nil
    return true
  end
  --- Pit Chapel: closes the crypts, and nobody attacks that world from below any more.
  function C.close_crypts(c)
    if not C.holds(c, "pit_chapel") then return false end
    for _, id in ipairs(list) do if info[id].place == "saint_orlans_rest" and c.sites[id] then c.sites[id].tunnels = "shut" end end
    return true
  end

  -- The enemies. --------------------------------------------------------------------------------------------------------
  local function worth(c, side, id)
    local wants, sum = C.side(c, side).wants, 0
    for _, tag in ipairs(info[id].gives.tags) do sum = sum + (wants[tag] or 0) end
    return sum
  end
  --- What would stop an attack there: the garrison, and whoever of your people was left behind.
  function C.garrison(c, id)
    local s = c.sites[id]
    return s.garrison + (s.owner == "you" and C.guard_points(c, id) or 0)
  end
  --- What the ground is worth to whoever defends a site, times.
  function C.ground(c, id)
    local n = 1 + c.sites[id].damage * RUBBLE + (c.sites[id].fortified and 0.3 or 0)
    for tag, plus in pairs(GROUND) do if info[id].tags[tag] then n = n + plus end end
    return n
  end

  -- What a side would go for: what it wants, what it can reach, what is weakly held, and what its commander is after.
  local function choose(c, side, taken)
    local biggest, best, high = nil, nil, nil
    for _, other in ipairs(C.SIDES) do
      if c.sides[other] and (not biggest or #C.held(c, other) > #C.held(c, biggest)) then biggest = other end
    end
    local t, mobs = C.tally(c), C.side(c, side).mobs
    for _, id in ipairs(list) do
      local s, place = c.sites[id], info[id].place
      if s and s.owner ~= side and not taken[id] and not out_of_reach(c, side, id) and not (s.closed and s.closed > c.turn) and C.is_open(c, place) and not SITES.places[place].nobody and (s.owner or s.battles > 0 or worth(c, side, id) > 0) then
        local n = 2 + worth(c, side, id) + C.commander_wants(c, side, id)
        n = n + (C.beside(c, id, side) > 0 and 2.5 or 0) + (C.majority(c, place) == side and 1 or 0)
        n = n - C.garrison(c, id) * BLIND / ATTACK[c.act] * 3 * C.ground(c, id)
        if s.last and s.last > c.turn - 5 then n = n - TIRED end
        if s.owner == biggest then n = n + 1.5 elseif s.owner == "you" then n = n - SMALL_FRY end
        if s.owner == "you" and mobs and (t.has.da_big_scrap or t.has.flag) then n = n - 4 end
        n = n * (0.6 + 0.8 * C.roll(c, "front")) + 3 * C.roll(c, "front")
        if not high or n > high then best, high = id, n end
      end
    end
    return best
  end

  local function new_plans(c, taken)
    local out = {}
    for _, side in ipairs(C.enemies(c)) do
      local e = c.sides[side]
      local commander, twice = C.commander_for(c, side)
      for _ = 1, twice and 2 or 1 do
        local site = choose(c, side, taken)
        if site then
          taken[site] = true
          local points = ATTACK[c.act] * (0.75 + 0.5 * C.roll(c, "front")) * (twice and 0.6 or 1) * (e.boost or 1) * (c.pressure or 1)
          out[#out + 1] = { side = side, site = site, points = C.round(points), commander = commander }
        end
      end
    end
    return out
  end

  --- What the enemies do this turn and the next. The map shows this turn's, and the next one's if you can see them.
  function C.plan(c)
    c.plans = {}
    for _, p in ipairs(c.next_plans or new_plans(c, {})) do
      local e = c.sides[p.side]
      if not e.gone and C.owner(c, p.site) ~= p.side and e.weak < c.turn and e.strength >= p.points * TOO_WEAK and C.may_attack(c, p) then
        p.points = math.min(p.points, C.round(e.strength))
        c.plans[#c.plans + 1] = p
      end
    end
    local taken = {}
    for _, p in ipairs(c.plans) do taken[p.site] = true end
    c.next_plans = new_plans(c, taken)
  end
  --- This turn's attack on a site, or nil.
  function C.attack_on(c, site)
    for _, p in ipairs(c.plans) do if p.site == site then return p end end
  end
  --- What you may see on the map: this turn's targets, and the next turn's when somebody is listening for you.
  function C.seen_plans(c)
    local t = C.tally(c)
    if t.has.sees or (c.sees_until or 0) >= c.turn then return c.plans, c.next_plans end
    local out, coast = {}, C.holds(c, "the_blue_steps") and C.gives(c, "the_blue_steps")
    for _, p in ipairs(c.next_plans or {}) do if C.shows_himself(c, p.side) or coast and info[p.site].place == "whitewake" then out[#out + 1] = p end end
    return c.plans, out
  end

  --- A battle nobody of yours decides: attack against defence in points, the defence with its ground counted in. Gives
  --- who won and what each side has left. The closer it was, the more the winner has lost.
  function C.clash(c, attack, defence, ground)
    local a = attack * (1 - LUCK + 2 * LUCK * C.roll(c, "front"))
    local d = defence * (ground or 1) * (1 - LUCK + 2 * LUCK * C.roll(c, "front"))
    local won = a > d
    local share = won and d / a or a / math.max(d, 1)
    local winner, loser = 0.55 * share ^ 1.5, 0.45 + 0.35 * share
    return won, C.round(attack * (1 - (won and winner or loser))), C.round(defence * (1 - (won and loser or winner)))
  end

  --- The charges you left somewhere go off under whoever moves in. Gives the share of his troops that is still standing.
  function C.go_off(c, id, side)
    c.sites[id].barren, c.sites[id].barren_act = c.turn + 99, c.act
    C.damage(c, id, 1)
    C.say(c, "The charges you left at {site} went off when {enemy} moved in.", { site = C.site_name(id), enemy = side and C.called(c, side) or "others" })
    return RIGGED
  end
  local function resolve(c, p)
    local s, e, id = c.sites[p.site], c.sides[p.side], p.site
    local owner, before = s.owner, C.garrison(c, p.site)
    local strength = p.points * (C.beside(c, id, p.side) > 0 and 1 or CUT_OFF)
    local held = before * (owner and C.beside(c, id, owner) > 0 and 1 or CUT_OFF)
    local won, left, stays = C.clash(c, strength, held, C.ground(c, id))
    left = C.round(p.points * left / math.max(strength, 1))
    stays = C.round(before * math.min(1, stays / math.max(held, 1)))
    if s.rigged and won then left = C.round(left * C.go_off(c, id, p.side)) end
    e.strength = math.max(0, e.strength - p.points)
    s.dead = s.dead + C.round((p.points - left + before - stays) / 10)
    s.battles, s.last, s.fought = s.battles + 1, c.turn, { p.side, owner }
    local names = { site = C.site_name(id), place = C.place_name(info[id].place), enemy = C.called(c, p.side), other = owner and C.called(c, owner) }
    if owner == "you" then C.guards_after(c, id, won, before > 0 and stays / before or 0, p.side) end
    if won then
      if owner and owner ~= "you" then C.strengthen(c, owner, stays) end
      if C.roll(c, "front") < 0.4 then C.damage(c, id, 1) end
      C.take(c, id, p.side, math.min(left, GARRISON[c.act]))
      C.strengthen(c, p.side, math.max(0, left - GARRISON[c.act]))
      if owner == "you" then
        C.lost_to(c, id, p.side)
        C.say(c, before > 0 and "{enemy} have taken {site} on {place} from you." or "{enemy} walked into {site} on {place}, because nobody was there to stop them.", names)
      elseif owner then C.say(c, "{enemy} have taken {site} on {place} from {other}.", names)
      else C.say(c, "{enemy} have moved into {site} on {place}.", names, true) end
    else
      s.garrison = owner == "you" and C.round(s.garrison * (before > 0 and stays / before or 0)) or stays
      C.strengthen(c, p.side, left)
      if owner == "you" then
        C.say(c, "{enemy} attacked {site} on {place}, and your troops there held it without you.", names)
        s.held_alone = c.turn
      elseif owner then C.say(c, "{enemy} attacked {other} at {site} on {place} and were beaten off.", names, true) end
    end
    return won
  end

  --- Both enemies attack, dig in and grow. `fought` is where you were: what they planned there was your battle.
  function C.enemies_turn(c, fought)
    for _, p in ipairs(c.plans) do
      if p.site ~= fought and not c.sides[p.side].gone and C.owner(c, p.site) ~= p.side then resolve(c, p) end
    end
    c.plans = {}
    for _, side in ipairs(C.enemies(c)) do
      local e, n = c.sides[side], #C.held(c, side)
      local food = C.side(c, side).eats and C.majority(c, "harrows_tithe") == side and 2 or 1
      e.strength = C.clamp(e.strength + (GROWTH[c.act] + n * PER_SITE) * food * (e.boost or 1), 0, RESERVE[c.act])
    end
    for _, id in ipairs(list) do
      local s = c.sites[id]
      if s and s.owner then
        local most = GARRISON[c.act]
        if s.garrison < most then s.garrison = math.min(most, s.garrison + DIG_IN) end
      end
    end
    C.world_turn(c)
  end

  --- Somebody who isn't in this war as a whole attacks one of your sites: a mob, a beast. who: in words.
  function C.raid(c, who, points)
    local id = C.pick(c, "world", C.held(c, "you"))
    if not id then return end
    local s, before = c.sites[id], C.garrison(c, id)
    local won, _, stays = C.clash(c, points or ATTACK[c.act] * 0.6, before, C.ground(c, id))
    local names = { who = who, site = C.site_name(id) }
    if won then
      C.take(c, id, nil)
      C.damage(c, id, 1)
      C.say(c, "{who} have overrun {site}. Nobody holds it now.", names)
    else
      s.garrison = C.round(s.garrison * (before > 0 and stays / before or 0))
      C.say(c, "{who} attacked {site} and were driven off.", names)
    end
  end
  --- What moves by itself: the nest on the hulk, the crowd at the gate, the mobs on their moon.
  function C.world_turn(c)
    local nest = c.sites.the_nest
    if nest and C.is_open(c, "mother_of_splinters") and not c.flags.nest_cleared and c.turn % NEST_EVERY == 0 then
      local id = C.pick(c, "world", { "the_green_third", "cold_storage", "the_seam", "the_penitent_hour" })
      local s = c.sites[id]
      if s.owner then
        s.garrison = math.max(0, s.garrison - 30)
        if s.owner == "you" then C.say(c, "Creatures from the Nest came out at night and killed part of your garrison at {site}.", { site = C.site_name(id) }) end
      end
    end
    if C.holds(c, "gate_seven") and c.turn % PEOPLE_EVERY == 0 and not C.own(c).eats then
      C.add(c, "people", 1000, "New arrivals at Gate Seven")
      c.sees_until = math.max(c.sees_until or 0, c.turn + 2)
      c.sites.gate_seven.garrison = math.max(0, c.sites.gate_seven.garrison - 10)
    end
    local mob = C.own(c).gets.mob
    if mob and C.tally(c).has.da_big_scrap and c.turn % MOB_EVERY == 0 then
      C.add(c, "mobs", 1, "You hold most of Da Big Scrap")
      C.join(c, mob[1], mob[2], {})
      C.say(c, "Another mob on {place} has decided to follow you.", { place = C.place_name("da_big_scrap") })
    end
  end

  --- New worlds, and the hulk that drifts towards the docks as long as nobody steers it.
  function C.open_places(c)
    local new = {}
    for _, place in ipairs(places) do
      local p = c.places[place]
      if p and not p.open and C.opens[place] <= c.act then
        p.open = true
        new[#new + 1] = C.place_name(place)
      end
    end
    if #new > 0 then C.say(c, "The war has reached " .. (#new > 1 and table.concat(new, ", ", 1, #new - 1) .. " and " or "") .. new[#new] .. ".") end
    if c.sites.the_engine_that_works and not C.owner(c, "the_engine_that_works") then
      c.hulk = (c.hulk or 0) + 1
      C.say(c, "Nobody is steering the Mother of Splinters, and it has drifted closer to the docks.")
    end
  end
end
