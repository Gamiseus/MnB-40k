-- What a campaign is set up with, the code that shares it, and the five goals of a custom campaign with their last battles.
local W = MnB40k

local SIZES = { "grow", 200, 400, 600, 900, 1200 }
local STARTS = { "winning", "even", "losing", "last" }
local RULES = { "no_cards", "poor", "no_reserves", "winter", "no_wounded" }
local SYSTEMS = { "vesper", "calder", "hollin", "dark_between" }
local MOST_RIVALS = 6
local SHIPS, ABOARD = 3, 60                -- Escape: what is enough to leave
local CLUES = 8                            -- Prize: clues until you know where it is
local FOUND_BY_THEM = 0.02                 -- the chance a turn that an enemy who holds the place finds it
local PRESSURE = 0.015                     -- Survival: how much stronger attacks get each turn
local CODE = 1                             -- the version of the share code

return function(C)
  local ORIGINS, GOALS = W.data("origins"), W.data("campaign").aims
  local LENGTHS = C.copy(W.data("campaign").custom_lengths)
  LENGTHS[#LENGTHS + 1] = "none"
  local NAMED = W.data("campaign").lengths

  local function origins_of(army)
    local out = {}
    for id, o in pairs(ORIGINS) do if o.army == army then out[#out + 1] = o end end
    table.sort(out, function(a, b) return a.nr < b.nr end)
    for i, o in ipairs(out) do out[i] = o.id end
    return out
  end
  -- The armies whose packs can be played: one without its creature mod can't.
  local function playable()
    local out = {}
    for _, id in ipairs(C.sorted(W.armies)) do if #(W.armies[id].problems or {}) == 0 then out[#out + 1] = id end end
    return out
  end
  local function goals()
    local out = C.sorted(GOALS)
    table.sort(out, function(a, b) return GOALS[a].nr < GOALS[b].nr end)
    return out
  end
  --- Everything the set-up page can offer.
  function C.options()
    return {
      armies = playable(), origins = origins_of, goals = goals(), lengths = C.copy(LENGTHS), systems = C.copy(SYSTEMS), starts = C.copy(STARTS),
      sizes = C.copy(SIZES), rivals = MOST_RIVALS, rules = C.copy(RULES),
    }
  end

  --- The options with everything filled in that was left out, or nil and what is wrong with them.
  function C.checked(options)
    local o = C.copy(options or {})
    if not W.armies[o.army or ""] then return nil, "There is no army called " .. tostring(o.army) .. "." end
    o.mode = o.mode or (o.goal and "custom" or "story")
    if o.mode == "story" and not C.story(o.army) then return nil, "The story of this army isn't here." end
    o.length = NAMED[o.length or "normal"] or o.length
    if o.length ~= "none" and (type(o.length) ~= "number" or o.length < 8 or o.length % 1 ~= 0) then return nil, "A campaign is at least 8 battles long." end
    if o.mode == "story" and o.length ~= "none" and o.length < NAMED.short then return nil, "A story needs at least " .. NAMED.short .. " battles." end
    if o.mode == "story" and o.length == "none" then return nil, "A story has an end. You can play on after it." end
    o.origin = o.origin or origins_of(o.army)[1]
    if o.origin and not C.has(origins_of(o.army), o.origin) then return nil, "This army has no " .. tostring(o.origin) .. "." end
    if not o.enemies then
      o.enemies = {}
      for _, id in ipairs(playable()) do if id ~= o.army and #o.enemies < 2 then o.enemies[#o.enemies + 1] = { army = id } end end
    end
    if #o.enemies < 1 or #o.enemies > 2 then return nil, "There have to be one or two enemies." end
    o.seed = (math.floor(tonumber(o.seed) or 1) - 1) % 2147483646 + 1
    for i, e in ipairs(o.enemies) do
      if type(e) ~= "table" then e = { army = e } end
      if not W.armies[e.army or ""] then return nil, "There is no army called " .. tostring(e.army) .. "." end
      local list = origins_of(e.army)
      e.origin = e.origin or list[(o.seed + i) % math.max(1, #list) + 1]
      o.enemies[i] = e
    end
    o.rules = o.rules or {}
    o.difficulty = C.clamp(o.difficulty or 2, 1, 3)
    if o.mode == "story" then
      o.goal, o.systems, o.start, o.size, o.rivals, o.rules = nil, nil, nil, "grow", nil, {}
      return o
    end
    o.goal = o.goal or "conquest"
    if not GOALS[o.goal] then return nil, "There is no goal called " .. tostring(o.goal) .. "." end
    if o.goal == "rivalry" then o.rivals = math.max(2, o.rivals or 3) end
    o.rivals = C.clamp(o.rivals or 2, 0, MOST_RIVALS)
    o.start = o.goal == "survival" and "last" or o.start or "even"
    if not C.has(STARTS, o.start) then return nil, "There is no start called " .. tostring(o.start) .. "." end
    o.size = o.size or "grow"
    if not C.has(SIZES, o.size) then return nil, "Battles can't be " .. tostring(o.size) .. " points." end
    if o.systems then
      local any = false
      for id, on in pairs(o.systems) do
        if not C.has(SYSTEMS, id) then return nil, "There is no system called " .. tostring(id) .. "." end
        any = any or on
      end
      if not any then return nil, "Pick at least one system." end
    end
    return o
  end

  --- A set-up at random, for "Surprise me".
  function C.surprise(seed)
    local r = { seed = seed % 2147483646 + 1, rng = {} }
    local function pick(list) return C.pick(r, "surprise", list) end
    local armies = playable()
    local o = { mode = "custom", army = pick(armies), goal = pick(goals()), length = pick({ 8, 20, 40, 80 }), difficulty = C.roll(r, "surprise", 3), start = pick(STARTS), size = pick(SIZES), rivals = C.roll(r, "surprise", MOST_RIVALS), rules = {}, seed = r.seed }
    o.origin = pick(origins_of(o.army))
    o.enemies = {}
    for i = 1, C.roll(r, "surprise", 2) do
      local army = pick(armies)
      o.enemies[i] = { army = army, origin = pick(origins_of(army)) }
    end
    local n = C.roll(r, "surprise", 3)
    if n < 3 then
      o.systems = { [SYSTEMS[C.roll(r, "surprise", 3)]] = true }
      if n == 2 then o.systems[SYSTEMS[C.roll(r, "surprise", 4)]] = true end
    end
    if C.roll(r, "surprise", 3) == 1 then o.rules[pick(RULES)] = true end
    return C.checked(o)
  end

  -- The share code. -----------------------------------------------------------------------------------------------------
  -- Letters that can't be taken for one another, 5 bits each. Armies and origins go in by a number made from their name, so
  -- a code stays good when armies are added.
  local LETTERS = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
  local function digits(n, count)
    local out = ""
    for _ = 1, count do
      out = LETTERS:sub(n % 32 + 1, n % 32 + 1) .. out
      n = math.floor(n / 32)
    end
    return out
  end
  local function number_of(name)
    if not name then return 0 end
    local n = 7
    for i = 1, #name do n = (n * 31 + name:byte(i)) % 1021 end
    return n + 1
  end
  local function check(text)
    local n = 0
    for i = 1, #text do n = (n * 3 + LETTERS:find(text:sub(i, i), 1, true)) % 32 end
    return digits(n, 1)
  end
  local function mask(list, on)
    local n = 0
    for i, id in ipairs(list) do if on[id] then n = n + 2 ^ (i - 1) end end
    return n
  end
  local function unmask(list, n)
    local out = {}
    for i, id in ipairs(list) do if math.floor(n / 2 ^ (i - 1)) % 2 == 1 then out[id] = true end end
    return out
  end

  --- A custom set-up as a short text to share, or nil and what is wrong with it.
  function C.encode(options)
    local o, problem = C.checked(options)
    if not o then return nil, problem end
    if o.mode ~= "custom" or not C.has(LENGTHS, o.length) then return nil, "Only a custom campaign of a usual length can be shared." end
    local all = {}
    for _, id in ipairs(SYSTEMS) do all[id] = true end
    local text = digits(CODE, 1) .. digits(number_of(o.army), 2) .. digits(number_of(o.origin), 2) .. digits(C.has(goals(), o.goal), 1)
      .. digits(C.has(LENGTHS, o.length), 1) .. digits(mask(SYSTEMS, o.systems or all), 1) .. digits(C.has(STARTS, o.start) + 8 * (o.difficulty - 1), 1) .. digits(C.has(SIZES, o.size), 1)
      .. digits(o.rivals, 1) .. digits(mask(RULES, o.rules), 1)
    for i = 1, 2 do
      local e = o.enemies[i] or {}
      text = text .. digits(number_of(e.army), 2) .. digits(number_of(e.origin), 2)
    end
    text = text .. digits(o.seed - 1, 7)
    text = text .. check(text)
    return (text:gsub("....", "%0-"):gsub("%-$", ""))
  end
  --- The set-up of a code, or nil and what is wrong with it.
  function C.decode(code)
    local text = tostring(code):upper():gsub("[%s%-]", ""):gsub("O", "0"):gsub("[IL]", "1")
    if #text ~= 28 or text:find("[^" .. LETTERS .. "]") or check(text:sub(1, -2)) ~= text:sub(-1) then return nil, "This code has a mistake in it." end
    local at = 1
    local function take(count)
      local n = 0
      for i = at, at + count - 1 do n = n * 32 + LETTERS:find(text:sub(i, i), 1, true) - 1 end
      at = at + count
      return n
    end
    local function named(list, n)
      for _, id in ipairs(list) do if number_of(id) == n then return id end end
    end
    if take(1) ~= CODE then return nil, "This code is from another version of the mod." end
    local armies, o = playable(), { mode = "custom", rules = {} }
    o.army = named(armies, take(2))
    local origin = take(2)
    o.goal, o.length, o.systems = goals()[take(1)], LENGTHS[take(1)], unmask(SYSTEMS, take(1))
    local start = take(1)
    o.start, o.difficulty = STARTS[start % 8], math.floor(start / 8) + 1
    o.size, o.rivals, o.rules, o.enemies = SIZES[take(1)], take(1), unmask(RULES, take(1)), {}
    for i = 1, 2 do
      local army, from = take(2), take(2)
      if army > 0 then
        local id = named(armies, army)
        if not id then return nil, "This code needs an army that isn't here." end
        o.enemies[i] = { army = id, origin = named(origins_of(id), from) }
      end
    end
    if not o.army then return nil, "This code needs an army that isn't here." end
    o.origin, o.seed = named(origins_of(o.army), origin), take(7) + 1
    if #C.sorted(o.systems) == #SYSTEMS then o.systems = nil end
    return C.checked(o)
  end

  -- The goals. ----------------------------------------------------------------------------------------------------------
  local PRIZES = {
    { name = "a weapon from before the Imperium", text = "It fires once in the last battle, and nothing it hits is left standing." },
    { name = "a chart of the minefields", text = "Your reserves come in from any side of the map." },
    { name = "the hand of a saint", text = "Nobody on that side loses morale." },
  }
  local TOTALS = {
    escape = { { id = "ships", name = "Ships", high = 9, text = "Ships that can take you away." }, { id = "aboard", name = "At the docks", text = "How many of your own people have reached the docks." } },
    conquest = { { id = "places", name = "Places", text = "Places where you hold more sites than anybody else." } },
    rivalry = { { id = "beaten", name = "Rivals beaten", text = "Commanders who won't come back." } },
    survival = { { id = "turns", name = "Turns", text = "How long you have lasted." } },
    prize = { { id = "clues", name = "Clues", high = CLUES, text = "What you know about where it is hidden." } },
  }
  function C.goal_totals(c) return c.mode == "custom" and TOTALS[c.options.goal] or {} end

  local function put(c, id, n, why)
    if c.totals[id] and c.totals[id] ~= n then C.add(c, id, n - c.totals[id], why) end
  end
  local function my_places(c)
    local n, last, all = 0, nil, 0
    for _, place in ipairs(C.places) do
      if c.places[place] and place ~= "lament" then
        all = all + 1
        if C.majority(c, place) == "you" then n = n + 1 else last = place end
      end
    end
    return n, all, last
  end
  --- What a turn does for the goal.
  function C.goal_turn(c)
    if c.mode ~= "custom" then return end
    local goal = c.options.goal
    if goal == "conquest" then put(c, "places", (my_places(c)), "The front")
    elseif goal == "rivalry" then put(c, "beaten", c.rivals_beaten or 0, "Your rivals")
    elseif goal == "survival" then
      put(c, "turns", c.turn, "Another turn")
      c.pressure = 1 + c.turn * PRESSURE
    elseif goal == "prize" then
      if not c.prize then
        local list = {}
        for _, id in ipairs(C.places) do if c.places[id] then list[#list + 1] = id end end
        c.prize = { place = C.pick(c, "goal", list), what = C.roll(c, "goal", #PRIZES), ruled_out = {} }
      end
      local p = c.prize
      local side = C.majority(c, p.place)
      if not p.by and side and side ~= "you" and C.chance(c, "goal", FOUND_BY_THEM) then
        p.by = side
        C.say(c, "{enemy} have found {what} on {place}. They'll use it in the last battle.", { enemy = C.called(c, side), what = PRIZES[p.what].name, place = C.place_name(p.place) })
      end
    end
  end
  --- What a battle does for it.
  function C.goal_after(c, o, result, won)
    if c.mode ~= "custom" or c.after then return end
    local goal = c.options.goal
    if goal == "escape" and won and C.tagged(o.site, "dock") then
      c.ship_at = c.ship_at or {}
      if not c.ship_at[o.site] and (c.totals.ships or 0) < 9 then
        c.ship_at[o.site] = true
        C.add(c, "ships", 1, "A ship at " .. C.site_name(o.site))
      end
      C.add(c, "aboard", (result.sides and result.sides.allied or {}).alive or 10, "The ones who got through")
    elseif goal == "prize" and won and c.prize and not c.prize.by then
      local p = c.prize
      if o.place == p.place and (c.totals.clues >= CLUES / 2 or C.chance(c, "goal", 0.3)) then
        p.by = "you"
        put(c, "clues", CLUES, "You have it")
        C.say(c, "You have found it: {what}. {text}", { what = PRIZES[p.what].name, text = PRIZES[p.what].text })
      elseif C.chance(c, "goal", 0.6) then
        C.add(c, "clues", 1, "What you found at " .. C.site_name(o.site))
        local left = {}
        for _, id in ipairs(C.places) do if c.places[id] and id ~= p.place and not C.has(p.ruled_out, id) then left[#left + 1] = id end end
        local out = C.pick(c, "goal", left)
        if c.totals.clues >= CLUES then C.say(c, "You know where it is now: on {place}.", { place = C.place_name(p.place) })
        elseif out then
          p.ruled_out[#p.ruled_out + 1] = out
          C.say(c, "Whatever is hidden isn't on {place}.", { place = C.place_name(out) })
        end
      end
    end
  end

  -- The last battle of each goal: where, as what, against whom, why.
  local function nearest(c, side)
    for _, id in ipairs(C.sites) do if c.sites[id] and C.owner(c, id) == side then return id end end
  end
  local function first(c)
    for _, id in ipairs(C.sites) do if c.sites[id] then return id end end
  end
  local FINAL = {
    escape = function(c)
      local site = c.sites.the_long_deck and "the_long_deck"
      for _, id in ipairs(C.sites) do if not site and c.sites[id] and C.tagged(id, "dock") then site = id end end
      return site or nearest(c, "you") or nearest(c, "one"), "evacuation", "The ships are loaded and ready. {enemy} know that they're leaving, and this is the last chance to stop them."
    end,
    conquest = function(c)
      local _, _, place = my_places(c)
      local best
      for _, s in pairs(place and C.PLACES[place].sites or {}) do
        local owner = C.owner(c, s.id)
        if owner and owner ~= "you" and (not best or s.nr < C.site(best).nr) then best = s.id end
      end
      return best or nearest(c, C.strongest(c)) or first(c), "storm_the_stronghold", "{enemy} have pulled back to {site} on {place} with everything they have left."
    end,
    rivalry = function(c)
      for _, id in ipairs(C.sorted(c.rivals)) do
        local r = c.rivals[id]
        if r.state ~= "gone" and nearest(c, r.side) then return nearest(c, r.side), "decapitation", "{commander} is the last one, and he has stopped running.", r.side, id end
      end
      return nearest(c, C.strongest(c)) or first(c), "assault_the_line", "Your rivals are gone, and only their troops are still fighting."
    end,
    survival = function(c)
      return nearest(c, "you") or c.last_site or first(c), "last_stand", "The last place you have is {site}, and {enemy} are coming with everything."
    end,
    prize = function(c)
      local place = c.prize and c.prize.place
      for _, id in ipairs(C.sites) do if c.sites[id] and C.place_of(id) == place then return id, "power_struggle", "Everybody knows by now that it's on {place}, and everybody is on the way there." end end
    end,
  }
  local function due(c)
    if c.after then return false end
    local goal = c.options.goal
    if c.length and c.act == #c.acts and C.act_ending(c) then return true end
    if goal == "conquest" then
      local n, all = my_places(c)
      return n >= all - 1
    elseif goal == "rivalry" then return C.rivals_left(c) <= 1 and (c.rivals_beaten or 0) > 0
    elseif goal == "survival" then return #C.held(c, "you") == 0
    elseif c.length then return false
    elseif goal == "escape" then return c.totals.ships >= SHIPS and c.totals.aboard >= ABOARD
    elseif goal == "prize" then return c.prize ~= nil and c.prize.by ~= nil end
  end
  --- The last battle of a custom campaign, when it's time for it.
  function C.final_offer(c)
    if not due(c) then return false end
    local site, type, why, side, commander = FINAL[c.options.goal](c)
    side = side or (C.owner(c, site) ~= "you" and C.owner(c, site)) or C.strongest(c)
    local o = { kind = "last", type = type, site = site, against = side, must = true, commander = commander or C.about(c, side), other = #C.enemies(c) > 1 and (side == "one" and "two" or "one") or nil }
    if not C.map_for(c, site, type) then o.type = C.owner(c, site) == "you" and "hold_the_line" or "assault_the_line" end
    o.why, o.gain, o.leave = C.fill(why, C.offer_names(c, o)), GOALS[c.options.goal].text, "This battle decides the war, so you can't stay away from it."
    C.add_offer(c, o)
    return true
  end

  --- The lines of a custom campaign's last battle.
  function C.custom_last(c, line)
    for _, t in ipairs(C.totals(c)) do
      local n = c.totals[t.id]
      if t.last and n > 0 then line(t.side or "allied", (t.last:gsub("{n}", tostring(C.round(n)))), t.name, n) end
    end
    local goal = c.options.goal
    if goal == "escape" then line("allied", ("Ships waiting: %d. Your people at the docks: %d."):format(c.totals.ships, c.totals.aboard), "Every dock you have won.", c.totals.ships)
    elseif goal == "conquest" then
      local n, all = my_places(c)
      line("allied", ("You hold %d of %d places, and each of them sends you somebody."):format(n, all), "The front.", n)
    elseif goal == "survival" then line("axis", ("Turns they have had to gather: %d."):format(c.turn), "The longer you last, the stronger they get.", c.turn)
    elseif goal == "rivalry" then line("axis", ("Rivals who are left: %d."):format(C.rivals_left(c)), "You have beaten " .. (c.rivals_beaten or 0) .. " of them.", C.rivals_left(c))
    elseif goal == "prize" and c.prize then
      local p = PRIZES[c.prize.what]
      if c.prize.by == "you" then line("allied", "You have " .. p.name .. ". " .. p.text, "You found it.", 1)
      elseif c.prize.by then line("axis", C.fill("{enemy} have {what}. ", { enemy = C.called(c, c.prize.by), what = p.name }) .. p.text, "They found it first.", 1)
      else line("both", "Whoever holds the middle of the map digs up " .. p.name .. ".", "Nobody has found it yet.", 1) end
    end
    for _, side in ipairs(C.enemies(c)) do
      line("axis", C.fill("{enemy} hold {n} sites and have {points} points of troops in reserve.", { enemy = C.called(c, side), n = #C.held(c, side), points = C.round(c.sides[side].strength) }), "What you didn't take from them.", c.sides[side].strength)
    end
  end
  --- How a custom campaign ends: id, name, text.
  function C.custom_ending(c, won)
    local goal = c.options.goal
    local texts = {
      escape = { "Away", "The ships are gone, and most of your people are on them.", "Left Behind", "The ships leave without you, or don't leave at all." },
      conquest = { "All of It", "There's nobody left to fight in the three systems.", "One Too Many", "The last place holds out, and your army is used up." },
      rivalry = { "Nobody Left", "All of your rivals are beaten.", "Outlived", "At least one of your rivals has beaten you." },
      survival = { "Still Here", "Your last place has held, and they've stopped attacking it.", "How Long It Lasted", "You held on for " .. c.turn .. " turns." },
      prize = { "Found", "It's yours, and nobody else will use it.", "Somebody Else's", "An enemy has taken it, and you can't get it back." },
    }
    local t = texts[goal]
    return goal .. (won and "_won" or "_lost"), won and t[1] or t[3], won and t[2] or t[4]
  end
end
