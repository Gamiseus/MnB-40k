-- What there is to choose from in a turn, and what happens to it: attacks, relief, errands, personal battles, rescues, rest.
--
-- An offer is { id, nr, turn, kind, type, site, place, against = side, commander, points, map, template, conditions, mods,
-- known, why, gain, leave, ... }, plain data in c.offers until the turn is over. kind is "story", "attack", "relief",
-- "errand", "personal", "rescue", "extra", "hub", "last" or "rest". must = true: there is nothing else this turn.
local W = MnB40k

local MOST = 5                             -- battles to choose from. Rest is the sixth
local LEAST = 3                            -- and at least
local STORY = 2                            -- story battles shown when there is a lot else, 3 otherwise
local ERRAND, PERSONAL = 0.35, 0.3         -- chance of one in a turn
local PERSONAL_EVERY = 4                   -- turns between two personal battles
local BY_HIMSELF = 0.35                    -- how often somebody goes on his own when you say no
local FROM_ANYWHERE = 0.2                  -- a type that isn't one of the site's three
local ABOUT_YOURS = 0.3                    -- chance that one of the attacks is a battle at a site of yours
local BETTER = 1.6                         -- what a client who comes back pays
local RAID = 0.5                           -- how much less likely a raid is than a battle for the site itself
local NEXT_DOOR = 0.8                      -- what is left of the garrisons next to a site you have just taken
local STAYS = 0.7                          -- of a full garrison: who stays behind at a site you have just taken
local NEW_TROOPS = 2                       -- how much more a site draws where new troops come from, twice for that very site
local SEEN = 2.5                           -- how much less a site draws that was on offer last turn already
local SAME_TYPE = 0.25                     -- how much less likely a type is that came up in the last battles
local COUNTED_ON = 0.4                     -- what is left of those who were counting on you to stay
local HUB_NEAR, HUB_CHANCE = 4, 0.12       -- an enemy with so many sites around your hub attacks it now and then

-- What somebody gets for a battle of his own. Each of them only once in a campaign.
local GIFTS = {
  { id = "dead_shot", name = "Dead Shot", text = "Shoots a fifth better than anybody of his kind." },
  { id = "thick_skull", name = "Thick Skull", text = "The first hit to the head in every battle doesn't hurt him." },
  { id = "nothing_to_prove", name = "Nothing to Prove", text = "Never runs away again." },
  { id = "keepsake", name = "Keepsake", text = "Whoever fights next to him has a tenth more morale." },
  { id = "long_memory", name = "Long Memory", text = "Does a quarter more damage to enemy commanders." },
  { id = "light_sleeper", name = "Light Sleeper", text = "Nobody can come up behind his group without being seen." },
  { id = "borrowed_time", name = "Borrowed Time", text = "Gets back up by himself once in every battle." },
  { id = "steady_hands", name = "Steady Hands", text = "Reloads and repairs in half the time." },
  { id = "good_ears", name = "Good Ears", text = "Hears enemies through walls and smoke." },
  { id = "last_word", name = "Last Word", text = "Fights for ten more seconds after a hit that should have put him down." },
}

return function(C)
  local BATTLES = W.data("battles")

  function C.offer(c, id)
    for _, o in ipairs(c.offers) do if o.id == id then return o end end
  end
  --- Whether there is only one thing to do this turn.
  function C.must(c) return c.offers[1] ~= nil and c.offers[1].must == true end

  local function names(c, o)
    local other
    for _, p in ipairs(c.plans) do if p.site == o.site and p.side ~= o.against then other = p.side end end
    return {
      site = C.site_name(o.site), place = C.place_name(C.place_of(o.site)), enemy = o.against and C.called(c, o.against) or "others",
      other = other and C.called(c, other), turns = C.clamp(c.turn - c.sites[o.site].since, 2, math.max(2, c.turn)), commander = o.commander and W.data("commanders")[o.commander].name,
    }
  end
  local function add(c, o, fixed)
    o.nr = #c.offers + 1
    o.id, o.turn = c.turn .. "." .. o.nr, c.turn
    C.prepare(c, o, fixed)
    c.offers[o.nr] = o
    return o
  end
  C.add_offer, C.offer_names = add, names

  -- Which type of battle. -----------------------------------------------------------------------------------------------
  local function state_of(c, site)
    local s = c.sites[site]
    if s.owner == "you" then return C.attack_on(c, site) and "attacked" or "yours" end
    return s.owner and "theirs" or "empty"
  end
  --- Types that a site has a cause for now: { type, map, weight }. kind "errand" gives those for a small force.
  function C.types_for(c, site, side, kind)
    local s, on, out = c.sites[site], state_of(c, site), {}
    local x = { site = site, s = s, side = side, plan = C.attack_on(c, site) }
    local listed = C.chance(c, "offers", 1 - FROM_ANYWHERE)
    local army = c.sides.you.army
    for _, only in ipairs(listed and { true, false } or { false }) do
      for _, id in ipairs(C.sorted(C.TYPES)) do
        local rule, b = C.TYPES[id], BATTLES[id]
        if C.has(rule.on, on) and (not b.armies or C.has(b.armies, army)) and (not only or C.has(C.site(site).text.battles, id))
          and (side or rule.kin) and (kind ~= "errand" or rule.errand) and (not rule.when or rule.when(c, x)) then
          local map = C.map_for(c, site, id)
          if map then out[#out + 1] = { type = id, map = map, weight = (rule.weight or 1) * (C.has(c.last_types, id) and SAME_TYPE or 1) * (rule.raid and on ~= "yours" and kind == "attack" and RAID or 1) } end
        end
      end
      if #out > 0 then return out end
    end
    return out
  end

  -- The enemy you'd meet at a site: whoever holds it, whoever is coming, or whoever is closest.
  local function against(c, site)
    local s, p = c.sites[site], C.attack_on(c, site)
    if s.owner and s.owner ~= "you" then return s.owner end
    if p then return p.side end
    local best, high
    for _, side in ipairs(C.enemies(c)) do
      local n = C.beside(c, site, side) * 3 + (C.majority(c, C.place_of(site)) == side and 2 or 0) + C.roll(c, "offers")
      if not high or n > high then best, high = side, n end
    end
    return best
  end

  -- Whether troops you can't recruit yet come from there.
  local function brings_troops(c, id)
    for _, j in ipairs(C.own(c).joins) do
      if j.needs and (j.needs.site == id or j.needs.place == C.place_of(id)) and not c.unlocked[j.units[1]] then return j.needs.site and 2 or 1 end
    end
    return 0
  end

  local function offer_at(c, kind, site, side)
    side = side or against(c, site)
    local list = C.types_for(c, site, side, kind)
    if #list == 0 then return nil end
    local pick = C.weighted(c, "offers", list)
    local rule = C.TYPES[pick.type]
    local o = { kind = kind, type = pick.type, map = pick.map, site = site, against = not rule.kin and side or nil, kin = rule.kin }
    if o.against then
      local p = C.attack_on(c, site)
      if rule.commander then o.commander = C.about(c, side)
      elseif p and p.side == side then o.commander = p.commander
      elseif c.sites[site].owner == side and C.commander_wants(c, side, site) >= 4 and C.chance(c, "offers", 0.4) then o.commander = C.about(c, side) end
    end
    local n = names(c, o)
    o.why = C.fill(rule.why, n)
    local takes = not rule.raid and not rule.gives_up and c.sites[site].owner ~= "you"
    local gives = C.site(site).text.gives
    o.gain = C.fill(rule.gain or takes and "You take {site}." or c.sites[site].owner == "you" and "You keep {site}." or "It changes what comes next.", n)
    if takes or (kind == "relief" and not rule.gives_up) then o.gives = gives end
    if kind == "relief" then
      o.leave = C.fill(rule.leave or "The troops you left at {site} have to manage by themselves, and you could lose it.", n)
    else o.leave = C.fill(rule.leave or "{enemy} keep {site} and dig in further.", n) end
    o.takes = takes or nil
    if takes and brings_troops(c, site) > 0 then o.gain = o.gain .. " Troops you don't have yet come from there." end
    if takes and c.wanted_place == C.place_of(site) then o.gain = o.gain .. C.fill(" That opens the way to the story battles on {place} again.", n) end
    return o
  end

  -- Attacks. ------------------------------------------------------------------------------------------------------------
  local function need(c, id)
    local tags, n = C.site(id).tags, NEW_TROOPS * brings_troops(c, id)
    if tags.fuel and c.dry > 0 then n = n + 4 end
    if tags.food and c.unfed > 0 then n = n + 4 end
    for _, tag in ipairs(C.own(c).needs or {}) do if tags[tag] then n = n + 1.5 end end
    return n
  end
  --- The sites worth fighting for this turn, best first: { site, score }.
  local function targets(c, yours)
    local out = {}
    local taken = {}
    for _, o in ipairs(c.offers) do if o.site then taken[o.site] = true end end
    for _, id in ipairs(C.sites) do
      local s, place = c.sites[id], C.place_of(id)
      if s and not taken[id] and C.is_open(c, place) and (s.owner == "you") == (yours or false) and not (s.closed and s.closed > c.turn) and not C.attack_on(c, yours and id or nil) then
        local n = need(c, id) + math.min(3, C.beside(c, id, "you") * 1.5) + 4 * C.roll(c, "offers")
        if s.owner and s.garrison < C.full_garrison(c) * 0.5 then n = n + 1 end
        if c.places[place].lost then n = n + 2 end
        if c.wanted_place == place then n = n + 20 end
        if c.promises[id] then n = n + 8 end
        if (c.shown or {})[id] then n = n - SEEN end
        out[#out + 1] = { site = id, score = n }
      end
    end
    table.sort(out, function(a, b) return a.score > b.score end)
    return out
  end
  local function attacks(c, n)
    local yours = C.chance(c, "offers", ABOUT_YOURS)
    local at, made, places = {}, 0, {}
    for _, t in ipairs(targets(c)) do at[#at + 1] = t.site end
    if yours then
      local mine = targets(c, true)
      for i = math.min(4, #mine), 1, -1 do table.insert(at, 2, mine[i].site) end
    end
    local about_yours = false
    for _, id in ipairs(at) do
      if made >= n then return made end
      local place, own = C.place_of(id), C.holds(c, id)
      if (places[place] or 0) < 2 and not (own and about_yours) then
        local o = offer_at(c, "attack", id)
        if o then
          add(c, o)
          made, places[place], about_yours = made + 1, (places[place] or 0) + 1, about_yours or own
        end
      end
    end
    return made
  end

  -- Errands. ------------------------------------------------------------------------------------------------------------
  local function errand(c)
    local list = {}
    for _, e in ipairs(C.own(c).errands) do
      if (c.clients[e.id] or 0) < 2 and not C.recently(c, (c.asked or {})[e.id], 6) then list[#list + 1] = e end
    end
    local e = C.pick(c, "offers", list)
    if not e then return end
    local sites = {}
    for _, id in ipairs(C.sites) do
      if c.sites[id] and C.is_open(c, C.place_of(id)) and C.tagged(id, e.where) and not C.attack_on(c, id) and C.map_for(c, id, e.type) then sites[#sites + 1] = id end
    end
    local site = C.pick(c, "offers", sites)
    if not site then return end
    local side = against(c, site)
    if not side then return end
    local again = (c.clients[e.id] or 0) > 0
    c.asked = c.asked or {}
    c.asked[e.id] = c.turn
    local o = { kind = "errand", type = e.type, site = site, against = side, client = e.id, takes = nil }
    local n = names(c, o)
    o.why, o.gain, o.leave = C.fill(again and e.again or e.why, n), C.fill(again and e.more or e.gain, n), C.fill(e.leave or "They have to find somebody else.", n)
    return add(c, o)
  end

  -- Personal battles. ---------------------------------------------------------------------------------------------------
  -- Each: why it is about him, where, against whom, and as what.
  local ABOUT = {
    { test = function(c, p)
      if not (C.has(p.traits, "marked") or p.hunted) then return end
      for _, side in ipairs(C.enemies(c)) do
        local id = C.about(c, side)
        local site = id and C.held(c, side)
        if site and #site > 0 then return C.pick(c, "offers", site), side, "decapitation", id end
      end
    end, why = "{commander} has heard who {name} is, and is looking for him at {site}.", leave = "{commander} goes on looking, and {name} knows it." },
    { test = function(c, p)
      if not p.from then return end
      for _, plan in ipairs(c.plans) do
        if C.place_of(plan.site) == p.from and C.holds(c, plan.site) then return plan.site, plan.side, "hold_the_line", plan.commander end
      end
    end, why = "{name} comes from {place}, and {enemy} are about to attack {site}.", leave = "{name} has to hear about it from somebody else." },
    { test = function(c, p)
      if not p.hates then return end
      for _, side in ipairs(C.enemies(c)) do
        local held = C.held(c, side)
        if c.sides[side].army == p.hates and #held > 0 then return C.pick(c, "offers", held), side, "hunt" end
      end
    end, why = "{name} knows which of {enemy} killed his friend, and that he's at {site} now.", leave = "{name} doesn't forget it." },
    { test = function(c, p)
      if not C.has(p.traits, "shaky") or not p.left_at then return end
      local side = against(c, p.left_at)
      return c.sites[p.left_at] and p.left_at, side, "rescue"
    end, why = "{name} was left behind at {site} once. He says there are others who are still hiding there.", leave = "{name} doesn't sleep well." },
    { test = function(c, p)
      if p.battles < 8 or p.n then return end
      local side = C.pick(c, "offers", C.enemies(c))
      local held = side and C.held(c, side) or {}
      return C.pick(c, "offers", held), side, "retrieve"
    end, why = "{name} has fought in {battles} of your battles. He has found out that {enemy} have something of his at {site}, and he wants it back.", leave = "He has to do without it." },
    { test = function(c, p)
      if p.battles < 6 or not p.n then return end
      local side = C.pick(c, "offers", C.enemies(c))
      local held = side and C.held(c, side) or {}
      return C.pick(c, "offers", held), side, "hunt"
    end, why = "{name} has been hunting the same prey since your last battles, and has followed it to {site}.", leave = "The prey gets away." },
  }
  local function gift(c)
    c.gifts = c.gifts or {}
    local left = {}
    for _, g in ipairs(GIFTS) do if not c.gifts[g.id] and C.works(g.id) then left[#left + 1] = g end end
    return C.pick(c, "offers", left)
  end
  local function personal(c)
    if C.recently(c, c.last_personal, PERSONAL_EVERY) then return end
    local old = C.those(c, function(p) return p.battles >= 3 and C.is_fit(c, p) and not p.character and not p.vehicle and not p.gift end)
    for _ = 1, math.min(6, #old) do
      local p = C.pick(c, "offers", old)
      for i, about in ipairs(ABOUT) do
        local site, side, type, commander = about.test(c, p)
        if site and side and C.is_open(c, C.place_of(site)) and C.map_for(c, site, type) then
          for _, o in ipairs(c.offers) do if o.site == site then return end end
          local g = gift(c)
          if not g then return end
          c.last_personal = c.turn
          local o = { kind = "personal", type = type, site = site, against = side, commander = commander, person = p.id, gift = g.id, about = i }
          local n = names(c, o)
          n.name, n.battles, n.gift = p.name, p.battles, g.name
          o.why, o.gain, o.leave = C.fill(about.why, n), C.fill("{name} becomes something nobody else is: {gift}. ", n) .. g.text, C.fill(about.leave, n)
          return add(c, o)
        end
      end
    end
  end
  function C.gift(id) for _, g in ipairs(GIFTS) do if g.id == id then return g end end end

  -- Rescues, extra battles and the hub. ---------------------------------------------------------------------------------
  local function rescues(c)
    local list = C.missing(c)
    table.sort(list, function(a, b)
      if (a.character ~= nil) ~= (b.character ~= nil) then return a.character ~= nil end
      if a.gone ~= b.gone then return a.gone < b.gone end
      return a.site < b.site
    end)
    for _, g in ipairs(list) do
      local holder = C.owner(c, g.site)
      local side = holder and holder ~= "you" and holder or g.side
      local told = false
      for _, o in ipairs(c.offers) do told = told or o.site == g.site end
      if side and not c.sides[side].gone and not told then
        local type = g.state == "prisoner" and "rescue" or "lost_patrols"
        local first = g.character and C.part(c, g.character) or C.person(c, g.people[1])
        local o = { kind = "rescue", type = type, site = g.site, against = side, people = C.copy(g.people), gone = g.gone }
        local n = names(c, o)
        n.name, n.n, n.left = first.name, #g.people, g.gone - c.turn
        local one = #g.people == 1
        if g.state == "prisoner" then
          o.why = C.fill(one and "{enemy} are holding {name} at {site}." or "{enemy} are holding {n} of your people at {site}. {name} is one of them.", n)
        else o.why = C.fill(one and "{name} was left behind and is hiding near {site}." or "{n} of your people were left behind and are hiding near {site}. {name} is one of them.", n) end
        o.gain = one and C.fill("{name} comes back to you.", n) or "They come back to you."
        o.leave = C.fill(g.character and "{name} can be freed until the end of the act." or n.left <= 1 and "It's the last chance." or "You have {left} turns left.", n)
        return add(c, o)
      end
    end
  end

  --- A battle that wasn't there before. e: type, why, gain, leave, turns = how long it stays (or act = true), site or where =
  --- a tag, against = an army or a side, points, win, loss, left = effects.
  function C.extra_offer(c, e, ctx)
    local x = C.copy(e)
    x.site = e.site == true and ctx.site or e.site
    if not x.site and not e.where then x.site = ctx.site end
    if e.where then
      local list = {}
      for _, id in ipairs(C.sites) do
        if c.sites[id] and C.is_open(c, C.place_of(id)) and C.tagged(id, e.where) and C.map_for(c, id, e.type) then list[#list + 1] = id end
      end
      x.site = C.pick(c, "offers", list)
    end
    if not x.site or not c.sites[x.site] then x.site = (C.held(c, C.strongest(c)))[1] end
    x.side = e.against == true and ctx.side or nil
    for _, side in ipairs(C.enemies(c)) do if side == e.against or c.sides[side].army == e.against then x.side = side end end
    x.act, x.gone = e.act and c.act or nil, not e.act and c.turn + (e.turns or 3) + 1 or nil
    x.why_from = ctx.why
    c.next_extra = (c.next_extra or 0) + 1
    x.nr = c.next_extra
    c.extra[#c.extra + 1] = x
  end
  local function extra(c, x)
    if x.win and x.win.take and x.side and C.owner(c, x.site) ~= x.side then return end
    local side = x.side and c.sides[x.side] and not c.sides[x.side].gone and x.side or against(c, x.site)
    if not side then return end
    local o = { kind = "extra", type = x.type, site = x.site, against = side, points = x.points, extra = x.nr, commander = x.commander, must = x.must }
    local n = names(c, o)
    o.why, o.gain = C.fill(x.why, n), C.fill(x.gain, n)
    o.leave = C.fill(x.leave or (x.act and "It stays until the end of the act." or "It won't be there for long."), n)
    return add(c, o, x.conditions)
  end

  C.show_extra = extra

  local function hub(c)
    local at = c.hub_attack
    if not at then return end
    local o = { kind = "hub", type = "hold_the_line", site = at.site, against = at.side, map = C.hub_map(c) }
    local n = names(c, o)
    o.why = C.fill(at.angry and "{enemy} have had enough of you, and they've found your hub on {place}." or "{enemy} hold most of {place}, and now they're coming for your hub.", n)
    o.gain, o.leave = "Everything in your hub stays whole.", "Something you've built is destroyed, and they take part of your money."
    return add(c, o)
  end
  local function hub_threat(c)
    c.hub_attack = nil
    if C.recently(c, c.hub_last, 8) or c.act_turn <= 2 then return end
    for _, side in ipairs(C.enemies(c)) do
      local _, n = C.majority(c, c.home)
      local angry = (c.anger or 0) >= 3
      if (n[side] >= HUB_NEAR and C.chance(c, "offers", HUB_CHANCE)) or angry then
        local first = C.PLACES[c.home].sites
        local list = {}
        for _, s in pairs(first) do list[#list + 1] = s.id end
        table.sort(list)
        c.hub_attack, c.hub_last = { site = C.pick(c, "offers", list), side = side, angry = angry }, c.turn
        if angry then c.anger = 0 end
        return
      end
    end
  end

  -- The turn's offers. --------------------------------------------------------------------------------------------------
  function C.make_offers(c)
    c.offers = {}
    if C.fixed_offer(c) then return end
    for _, x in ipairs(c.extra) do if x.must and extra(c, x) then return end end
    local shown = {}
    hub_threat(c)
    local function left() return MOST - #c.offers end
    -- What your people were promised comes first, then what is urgent, and at least one attack always finds room.
    local story = C.story_offers(c, STORY)
    hub(c)
    local attacked = 0
    for _, p in ipairs(c.plans) do
      if C.holds(c, p.site) and left() > 1 and attacked < 2 then
        local o = offer_at(c, "relief", p.site, p.side)
        if o then
          add(c, o)
          attacked = attacked + 1
        end
      end
    end
    if left() > 1 then rescues(c) end
    for _, x in ipairs(c.extra) do if left() > 1 or x.must then extra(c, x) end end
    if left() > 2 and #c.people > 5 and C.chance(c, "offers", PERSONAL) then personal(c) end
    if left() > 2 and C.chance(c, "offers", ERRAND) then errand(c) end
    if left() > 2 and story == STORY then C.story_offers(c, STORY + 1) end
    local want = math.max(1, LEAST + 1 - #c.offers, math.min(2, left()))
    attacks(c, math.min(left(), want))
    -- A front with nothing left to attack still has raids on whatever is there.
    if #c.offers < LEAST - 1 then
      for _, side in ipairs(C.enemies(c)) do
        for _, id in ipairs(C.held(c, side)) do
          if #c.offers < LEAST - 1 then
            add(c, { kind = "attack", type = "assault_the_line", site = id, against = side, takes = true, gives = C.site(id).text.gives,
              why = C.fill(C.TYPES.assault_the_line.why, names(c, { site = id, against = side })), gain = C.fill("You take {site}.", { site = C.site_name(id) }),
              leave = "Nothing changes there." })
          end
        end
      end
    end
    for _, o in ipairs(c.offers) do if o.kind == "attack" then shown[o.site] = true end end
    c.shown = shown
    local nr = #c.offers + 1
    c.offers[nr] = {
      id = c.turn .. "." .. nr, nr = nr, turn = c.turn, kind = "rest", why = "Nobody fights this turn.",
      gain = "Your wounded recover a turn sooner, and nobody is tired any more.", leave = "The enemies attack all the same.",
    }
  end

  -- After it. -----------------------------------------------------------------------------------------------------------
  local function pay_client(c, o)
    for _, e in ipairs(C.own(c).errands) do
      if e.id == o.client then
        local again = (c.clients[e.id] or 0) > 0
        C.effect(c, e.pays, { why = "An errand", site = o.site, side = o.against })
        if again then
          if e.pays.money then C.pay(c, e.pays.money * (BETTER - 1), "A better-paid errand") end
          C.effect(c, e.extra, { why = "An errand", site = o.site, side = o.against })
        end
        c.clients[e.id], c.count.helped = (c.clients[e.id] or 0) + 1, (c.count.helped or 0) + 1
      end
    end
  end
  --- He has done it, or gone and done it by himself.
  function C.give_gift(c, p, id)
    c.gifts = c.gifts or {}
    p.gift, c.gifts[id], p.hunted = id, p.id, nil
    C.say(c, "{name} is known as {gift} now. {text}", { name = p.name, gift = C.gift(id).name, text = C.gift(id).text }, true)
  end

  -- What the ground itself gives for a battle there, held or not.
  local function lessons(c, o, won)
    local lesson = C.site(o.site).gives.lesson
    if won and lesson then
      local eats = C.own(c).eats
      c.lessons = (c.lessons or 0) + (eats and 0 or 1)
      if lesson == "targets" then c.sees_until = c.turn + 4
      elseif lesson == "damage" then
        if eats then C.pay(c, 15, "The towers still work") else c.lessons = c.lessons + 1 end
      elseif lesson == "loot" then C.effect(c, { money = 20, kit = true }, { why = "The ships on the sea bed" })
      elseif lesson == "pools" then
        if eats then C.join(c, "line", 10)
        else for _, side in ipairs(C.enemies(c)) do if C.side(c, side).eats then C.strengthen(c, side, -100) end end end
      elseif lesson == "rival" then
        for _, side in ipairs(C.enemies(c)) do
          local id = C.side(c, side).eats and C.about(c, side)
          if id and not eats then
            C.later(c, { id = "damage", n = 1.2, battles = 3, army = true, text = "You know the weakness of " .. W.data("commanders")[id].name .. "." }, { why = "The Last Lit Window", side = side })
          end
        end
      end
    end
    if o.place == "mother_of_splinters" then
      local found = C.roll(c, "offers", 5)
      if found == 1 then C.effect(c, { kit = "foreign", say = "You have found a weapon on the hulk that isn't from any army you know." }, { why = "The space hulk" })
      elseif found == 2 then C.effect(c, { money = 18, say = "One of the old ships still had something in its hold." }, { why = "The space hulk" })
      elseif found == 3 then C.effect(c, { recruits = 4, say = "Some people from an older war woke up when you came past, and have followed you." }, { why = "The space hulk" })
      elseif found == 4 then C.effect(c, { gone = 2, say = "Two of yours went to look at a noise in the hulk, and didn't come back." }, { why = "something in the space hulk" })
      else C.effect(c, { later = { { id = "health", n = 0.9, text = "Something in the air of the hulk has made everybody ill." } } }, { why = "The space hulk" }) end
    end
    if won and C.site(o.site).gives.ring then C.new_mob(c, "A win in the ring") end
  end

  --- What a battle did to the map and to whoever asked for it.
  function C.offer_over(c, o, result, won)
    local rule, site = C.TYPES[o.type], o.site
    local ctx = { why = BATTLES[o.type].name .. " at " .. C.site_name(site), site = site, side = o.against, result = result }
    local s = c.sites[site]
    c.last_types = { o.type, (c.last_types or {})[1], (c.last_types or {})[2] }
    c.act_fights = (c.act_fights or 0) + (o.op and 1 or 0)
    local plan = C.attack_on(c, site)
    if o.op then C.story_after(c, o, result, won, ctx)
    elseif o.kind == "last" then
      C.ended(c, result, won)
      return
    end
    -- Who has the site now.
    local mine = s.owner == "you"
    if won then
      if plan and plan.side == o.against then C.strengthen(c, plan.side, -C.round(plan.points * 0.7)) end
      if rule.gives_up and mine and o.kind == "relief" then C.take(c, site, o.against)
      elseif not mine and (o.takes or (o.op and not rule.raid)) then
        -- The sites next to it are easier to take now.
        for _, id in ipairs(C.site(site).next) do
          if c.sites[id] and c.sites[id].owner == o.against then c.sites[id].garrison = C.round(c.sites[id].garrison * NEXT_DOOR) end
        end
        if C.take(c, site, "you", C.round(C.full_garrison(c) * STAYS)) then C.say(c, "You hold {site} on {place} now.", names(c, o)) end
        if o.type == "assault_the_line" then s.fortified = nil end
      end
    else
      if o.kind == "relief" or (o.op and mine) then
        local stays = s.rigged and C.go_off(c, site, o.against) or 1
        if plan then C.strengthen(c, plan.side, -C.round(plan.points * (stays < 1 and 0.7 or 0.35))) end
        if C.take(c, site, o.against, plan and C.round(plan.points * 0.4 * stays) or nil) then C.say(c, o.against and "{enemy} have taken {site} on {place} from you." or "You have lost {site} on {place}.", names(c, o)) end
      elseif s.owner == o.against and o.against then s.garrison = s.garrison + 10 end
    end
    -- Whoever was held or hiding there comes along.
    if won then C.effect(c, { found = true }, ctx) end
    if o.kind == "hub" then
      if not won then C.hub_damaged(c) end
      c.hub_attack = nil
    elseif o.kind == "errand" then
      if won then pay_client(c, o) end
    elseif o.kind == "personal" then
      local p = C.person(c, o.person)
      if won and p then C.give_gift(c, p, o.gift) end
    elseif o.kind == "extra" then
      for i, x in ipairs(c.extra) do
        if x.nr == o.extra then
          table.remove(c.extra, i)
          C.effect(c, won and x.win or not won and x.loss or nil, { why = x.why_from or ctx.why, site = site, side = o.against, result = result })
          break
        end
      end
    elseif not o.op then C.effect(c, won and rule.win or not won and rule.loss or nil, ctx) end
    if C.recently(c, s.last, 0) and won and o.type == "battery" then c.stolen_gun = true end
    if won and o.type == "demolition" and (C.tagged(site, "water") or C.tagged(site, "road")) then c.places[o.place].bridge = c.turn end
    -- Heavy fighting leaves its marks.
    if o.points and o.points >= 500 and C.chance(c, "offers", 0.35) then C.damage(c, site, 1) end
    if won and site == "magos_orrins_door" and o.takes and not c.flags.orrins_door then
      c.flags.orrins_door = true
      C.effect(c, { kit = true, say = "You got Magos Orrin's door open, and he has let you have one of his inventions." }, ctx)
    end
    -- You were let go, and whoever was counting on you wasn't.
    if o.type == "hold_the_order" and result.data and result.data.left then
      local most
      for _, id in ipairs(C.held(c, "you")) do if not most or c.sites[id].garrison > c.sites[most].garrison then most = id end end
      if most then
        c.sites[most].garrison = C.round(c.sites[most].garrison * COUNTED_ON)
        C.say(c, "You left before the time was up. The troops at {site} were counting on you, and more than half of them are dead.", { site = C.site_name(most) })
      end
    end
    lessons(c, o, won)
    C.adds(c, "battle", ctx.why)
    C.adds(c, won and "win" or "loss", ctx.why)
    if not o.op then C.adds(c, o.type, ctx.why, won and "win" or "loss") end
    C.goal_after(c, o, result, won)
  end

  --- What happens to an offer that nobody took.
  local function left_alone(c, o)
    local rule = C.TYPES[o.type]
    if o.kind == "attack" and rule.left then
      C.effect(c, rule.left, { why = BATTLES[o.type].name .. ", left alone", site = o.site, side = o.against })
    elseif o.kind == "hub" then
      C.say(c, "{enemy} were in your hub, and nobody stopped them.", names(c, o))
      C.hub_damaged(c)
      c.hub_attack = nil
    elseif o.kind == "personal" then
      local p = C.person(c, o.person)
      if p and C.is_fit(c, p) and C.chance(c, "offers", BY_HIMSELF) then
        if C.chance(c, "offers", 0.5) then
          C.say(c, "{name} went alone, and came back.", { name = p.name })
          C.give_gift(c, p, o.gift)
          C.wound(c, p, 1)
        else
          C.say(c, "{name} went alone, and hasn't come back.", { name = p.name })
          C.left_behind(c, p, o.against, o.site)
        end
      end
    end
  end
  --- The turn's offers are over: `fought` was the one you took.
  function C.close_offers(c, fought)
    for _, o in ipairs(c.offers) do if o.id ~= fought and o.type then left_alone(c, o) end end
    c.offers = {}
    for i = #c.extra, 1, -1 do
      local x = c.extra[i]
      if (x.gone and x.gone <= c.turn + 1) or (x.act and x.act ~= c.act) then
        table.remove(c.extra, i)
        if x.left then C.effect(c, x.left, { why = x.why_from, site = x.site, side = x.side }) end
      end
    end
  end
end
