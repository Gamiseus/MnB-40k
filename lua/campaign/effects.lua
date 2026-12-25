-- What anything in a campaign can change, as data. Battles, story battles, events and rivals all use this one list.
--
-- An effect is a table with any of these keys. n / 2 is what a story battle does that was never fought.
--   totals = { people = 500 }          the army's totals. Halved
--   money = 30, strength = -80         yours; the points of the enemy it is about. Halved
--   flags = { name = true }            remembered for the rest of the campaign. Halved, a number is
--   sites = 2                          so many more or fewer sites are yours, near where it happened. Halved, rounded up
--   take = "site", lose = "site"       this one; true: the site it is about
--   damage = 1                         to the site it is about: 0 whole, 3 rubble. barren: turns or "act" without a bonus
--   join = { { "cadian", 8, rank = 3, trait = "local" }, ... }      they come for nothing
--   gone = 6                           so many of the line are lost. Halved
--   characters = { "id" }              they join
--   out = 2                            the leader can't fight for so many battles; who = "character" for somebody else
--   heal = 1, promote = 5              everybody's wounds, so many turns; the newest so many get a promotion
--   kit = "item" or true               a piece of equipment, or one at random; stock = { "vehicle" }: one that needs repair
--   weak = 2                           the enemy it is about can't attack for so many turns
--   turns = 1                          turns lost, once everything else is done. Halved, rounded up
--   later = { { mod... }, ... }        what it changes in battles to come, below. Halved: half as many battles
--   last = { { id, "side", "text", n } }     a line of the last battle: for "allied" or "axis"
--   offer = { ... }                    a battle that wasn't there before, as C.extra_offer takes it
--   unlock = { "unit" }                may be recruited from now on
--   missing = "back" or "lost"         the ones who were taken or are hiding
--   recruits = 5, sees = 3, supplied = true      more who may join; turns in which you see their targets early; food and fuel
--   On the map, for the site or the enemy it is about: hold = 20 (points more in the garrison), shaken = true (the enemy's
--   other sites in that place are easier), closed = 4 (turns nobody can attack it), scouted, tunnels = "shut" or "open",
--   nest (it is burnt out), tower = 6 (money a turn), eat_dead, lose_place, found (the missing there), both = -150 (strength of
--   both enemies), mob (another one joins), lose_vehicle (your fastest), born (the act's creature has hatched)
--   away = { 12, 2 }                   so many of the line can't come for so many battles. mob = 3: so many mobs
--   save = { { mod... }, ... }         kept until you use it in a battle of your choice: C.use
--   drop = "tag"                       ends every mod with that tag
--   slow, sick = true                  until the act ends: trips to other worlds take a turn more; wounds take a battle more
--   run = f(c, C, ctx, share)          for what none of these can say. Only in files, never in something that is saved
--   back = id, back_dead = id          somebody who was caught comes back, or doesn't
--   per = { count = "key", most = 3, on = { ... } }     the effect `on` once for each: result.data[key], or all of them
--
-- A mod is { id, n, side, text }, with side "allied" unless it says "axis", and for how long and where:
--   battles = 3 (1 when nothing is said), act = true (to the end of the act), always = true
--   place, site, army (the enemy's), op (a story battle), type, own = true (only battles for your own sites)
-- W.battle and the muster page read them from spec.data.mods. These are all there are:
local MODS = {
  morale = "everybody's morale at the start, times n",
  health = "everybody's health at the start, times n",
  aim = "how well they shoot, times n",
  damage = "the damage they do, times n",
  monster_damage = "the damage they do to vehicles and monsters, times n",
  monster_health = "the health of their vehicles and monsters, times n",
  melee = "the damage they do up close, times n",
  cover = "how much cover helps them, times n",
  fire = "the damage fire does to them, times n",
  artillery = "the damage of their artillery, times n",
  psychic = "the strength of psychic powers, and how badly they go wrong, times n",
  synapse = "how far synapse reaches, times n",
  feral = "seconds before a brood without synapse turns feral",
  brave = "nobody runs away or loses morale to the army named in `of`, or to anyone",
  unpinned = "nobody can be pinned",
  itch = "how fast the itch builds, times n",
  resource = "n more of the army's battle resource at the start",
  points = "n more points of troops than the battle's size",
  army_share = "their force, times n",
  bring = "n more of the unit named in `unit`, free",
  guest = "somebody comes along who has to be kept alive: `unit` and `name`",
  veterans = "n of their soldiers have two promotions",
  unit_morale = "the morale of the unit in `unit`, times n",
  item = "one free use of the equipment named in n",
  wild = "the unit named in `unit` attacks whoever is closest, friends too",
  obeys = "one mob does exactly what it is told",
  mutinous = "the group of the person in `who` and one of the enemy's don't shoot at each other. `secret`: nobody is told before",
  card = "n free uses of support cards, or of the card named in `card`",
  card_price = "support cards cost n more. `calls`: only those that call in one of these, as in cards.lua",
  cooldown = "how long support cards take to come back, times n. `calls` as above",
  no_cards = "no support cards",
  no_artillery = "no artillery",
  reserves = "reserves arrive n seconds later, earlier below 0",
  no_reserves = "no reserves",
  waves = "n more waves of reserves",
  vehicle = "n more vehicles or monsters may come",
  no_vehicles = "no vehicles",
  no_tanks = "no vehicle heavier than a light walker",
  vehicle_price = "what vehicles cost, times n",
  vehicle_speed = "how fast vehicles are, times n",
  breakdowns = "vehicles and machines break down now and then",
  start = "where they start: `n` is behind, inside (a part of them), trap (half of the others behind them), split, choose, half (the rest comes later), wrong_end",
  no_surprise = "nobody can ambush them or come up behind them",
  condition = "the battle has the condition named in n",
  adapted = "they have an adaptation against the other side",
  detected = "they are seen from further away, times n. `vehicles`: only those",
  hidden = "they are seen from less far, times n",
  copies = "Copied Voice reaches n more groups, or works n times",
  fakes = "how long it takes to see through a false call, times n",
  false_orders = "one section of the other side goes where they want, once",
  shadow = "Shadow in the Warp can be used n more times",
  skill = "the character in `who` can use his skill n more times, 0: not at all",
  skill_time = "the skill of the character in `who` lasts n seconds longer",
  food = "what is eaten in battle counts, times n",
  income = "money for the battle, times n",
  time = "minutes more or less for the side that has to hurry",
  knows = "they know the other side's force and conditions",
  knows_one = "one condition of the enemy is known before you choose",
  vehicle_fire = "their vehicles have flamethrowers",
  yours = "they have the captured weapon named in n, for this battle",
  prepared = "they have brought what stops n: line, vehicles, specialists or cards",
  thief = "their commander steals something within the first minute",
  no_air = "no aircraft",
  spoils = "crates are marked on the map from the start, and what is in them is theirs",
  beast = "a huge animal is on the map and attacks everyone",
  mines = "the site is full of booby traps",
  hurry = "twice as many of them come, for half the time",
  guns = "the shells of old siege guns land on the other side now and then",
}

return function(C)
  C.MODS = MODS

  local function half(n, share) return share == 1 and n or n * share end
  local function whole(n, share) return share == 1 and n or n < 0 and math.floor(n * share) or math.ceil(n * share) end

  local function fits(c, m, offer)
    local against = offer.against and c.sides[offer.against]
    return not (m.act and m.act ~= c.act) and not (m.place and m.place ~= offer.place) and not (m.site and m.site ~= offer.site)
      and not (m.op and m.op ~= offer.op) and not (m.type and m.type ~= offer.type)
      and not (m.army and not (against and against.army == m.army)) and not (m.own and offer.kind ~= "relief" and offer.kind ~= "hub")
  end
  --- Something that changes battles to come, the turn's offers among them. ctx: whose doing it is.
  function C.later(c, mod, ctx, share)
    local m = C.copy(mod)
    m.side = m.side or "allied"
    m.why = ctx and ctx.why
    if m.unit then m.unit = C.unit_id(c, m.unit, m.side) end
    if m.site == true then m.site = ctx.site end
    if m.place == true then m.place = ctx.place or C.place_of(ctx.site) end
    if m.army == true then m.army = ctx.side and c.sides[ctx.side].army end
    if m.act == true then m.act = c.act end
    if not (m.act or m.always or m.op) then m.battles = math.max(1, whole(m.battles or 1, share or 1)) end
    c.later[#c.later + 1] = m
    for _, o in ipairs(c.offers) do
      if o.type and fits(c, m, o) then
        o.mods[#o.mods + 1] = C.copy(m)
        if m.id == "condition" then C.force_condition(o, m) end
      end
    end
  end

  --- What changes this battle: from events and earlier battles, and from the sites that are yours. { id, n, side, why, text }
  function C.mods(c, offer)
    local out = {}
    for _, m in ipairs(c.later) do
      if fits(c, m, offer) then out[#out + 1] = C.copy(m) end
    end
    for _, m in ipairs(C.site_mods(c, offer)) do out[#out + 1] = m end
    for _, m in ipairs(C.standing_mods(c, offer)) do out[#out + 1] = m end
    return out
  end
  --- Uses something you have saved up, in the next battle: an entry of c.saved.
  function C.use(c, index)
    local m = c.saved and table.remove(c.saved, index)
    if not m then return false end
    m.battles = 1
    C.later(c, m, { why = m.why })
    return true
  end
  --- A battle has been fought: what it used up is gone.
  function C.spend_mods(c, offer)
    for i = #c.later, 1, -1 do
      local m = c.later[i]
      if fits(c, m, offer) then
        if m.op then table.remove(c.later, i)
        elseif m.battles then
          m.battles = m.battles - 1
          if m.battles <= 0 then table.remove(c.later, i) end
        end
      end
    end
  end
  --- An act is over, and so is what it lasted for.
  function C.drop_mods(c)
    for i = #c.later, 1, -1 do
      if c.later[i].act == c.act then table.remove(c.later, i) end
    end
  end

  -- Totals. -------------------------------------------------------------------------------------------------------------
  --- The totals this campaign counts: { id, name, start, low, high, text }, in order.
  function C.totals(c)
    local out = {}
    for _, t in ipairs(C.own(c).totals) do
      local eater = false
      for _, side in ipairs(C.ENEMIES) do eater = eater or c.sides[side] ~= nil and C.side(c, side).eats == true end
      if (c.mode == "story" or not t.story) and (eater or not t.eater) then out[#out + 1] = t end
    end
    for _, t in ipairs(C.goal_totals(c)) do out[#out + 1] = t end
    return out
  end
  function C.start_totals(c)
    for _, t in ipairs(C.totals(c)) do c.totals[t.id] = t.start or 0 end
  end
  --- Changes a total and says so. One this campaign doesn't count is left out. The only place that writes a total.
  function C.add(c, id, n, why)
    local was = c.totals[id]
    if not was or n == 0 then return end
    for _, t in ipairs(C.totals(c)) do
      if t.id == id then c.totals[id] = C.clamp(was + n, t.low or 0, t.high) end
    end
    n = c.totals[id] - was
    -- What moved it last, for the page of the totals.
    c.moved = c.moved or {}
    if n ~= 0 then c.moved[id] = { n = n, why = why or "", turn = c.turn } end
    for _, e in ipairs(c.changes) do
      if e.id == id and e.why == why then
        e.n, n = e.n + n, 0
      end
    end
    if n ~= 0 then c.changes[#c.changes + 1] = { id = id, n = n, why = why or "" } end
  end
  --- What the pack says a battle or a turn adds: key is "win", "loss", "rest", "battle", or a battle type with "win"/"loss".
  function C.adds(c, key, why, how)
    local e = C.own(c).adds[key]
    if how then e = e and e[how] end
    if e then C.effect(c, e, { why = why }) end
  end

  -- Effects. ------------------------------------------------------------------------------------------------------------
  local function text_names(c, ctx)
    return { site = ctx.site and C.site_name(ctx.site), enemy = ctx.side and C.called(c, ctx.side) }
  end

  local function on_site(c, e, ctx)
    local s = c.sites[ctx.site]
    if not s then return end
    if e.hold then s.garrison = math.max(0, s.garrison + e.hold) end
    if e.closed then s.closed = c.turn + e.closed end
    if e.scouted then s.scouted = true end
    if e.tunnels then s.tunnels = e.tunnels end
    if e.tower and s.owner == "you" then s.tower = e.tower end
    if e.eat_dead then s.dead, s.last = 0, nil end
    if e.nest and ctx.site == "the_nest" then
      c.flags.nest_cleared = true
      C.say(c, "The Nest is cleared, and nothing comes out of it any more.")
    end
    if e.shaken or e.lose_place then
      for _, id in ipairs(C.sites) do
        if C.place_of(id) == C.place_of(ctx.site) and c.sites[id] then
          if e.shaken and c.sites[id].owner == ctx.side then c.sites[id].garrison = C.round(c.sites[id].garrison * 0.6) end
          if e.lose_place and c.sites[id].owner == "you" then C.take(c, id, ctx.side) end
        end
      end
    end
    if e.found then
      local back = C.those(c, function(q) return (q.held or q.site) == ctx.site and (q.state == "prisoner" or q.state == "hiding") end)
      for _, p in ipairs(back) do C.found(c, p) end
      C.tell_found(c, back)
    end
  end

  --- Does what an effect says. ctx: why (words), and what it is about: site, side (an enemy), result. share: 0.5 for a
  --- battle that was skipped.
  function C.effect(c, e, ctx, share)
    if not e then return end
    ctx, share = ctx or {}, share or 1
    for _, id in ipairs(C.sorted(e.totals or {})) do C.add(c, id, half(e.totals[id], share), ctx.why) end
    if e.money then C.pay(c, whole(e.money, share), ctx.why) end
    if e.strength and ctx.side then C.strengthen(c, ctx.side, whole(e.strength, share)) end
    for id, v in pairs(e.flags or {}) do c.flags[id] = type(v) == "number" and half(v, share) or v end
    if e.sites then C.shift_sites(c, whole(e.sites, share), ctx) end
    if e.take then C.take(c, e.take == true and ctx.site or e.take, "you") end
    if e.lose then
      local site = e.lose == true and ctx.site or e.lose
      if c.sites[site].owner == "you" then C.take(c, site, ctx.side or C.strongest(c)) end
    end
    if e.damage and ctx.site then C.damage(c, ctx.site, e.damage) end
    if e.barren and ctx.site then c.sites[ctx.site].barren = e.barren == "act" and c.turn + 99 or c.turn + e.barren end
    if e.barren == "act" and ctx.site then c.sites[ctx.site].barren_act = c.act end
    for _, j in ipairs(e.join or {}) do C.join(c, j[1], whole(j[2], share), j) end
    if e.gone then C.desert(c, whole(e.gone, share), ctx.why) end
    for _, id in ipairs(e.characters or {}) do C.character(c, id) end
    if e.out then C.lay_up(c, e.who, whole(e.out, share)) end
    if e.heal then C.heal(c, e.heal) end
    if e.promote then C.promote_newest(c, e.promote) end
    if e.kit then C.find_kit(c, e.kit, ctx.why) end
    for _, id in ipairs(e.stock or {}) do C.join(c, id, 1, { damaged = true }) end
    if e.weak and ctx.side then C.weaken(c, ctx.side, whole(e.weak, share)) end
    for _, m in ipairs(e.later or {}) do C.later(c, m, ctx, share) end
    for _, l in ipairs(e.last or {}) do
      c.last[l[1]] = { id = l[1], side = l[2], text = l[3], n = l[4] and half(l[4], share), why = ctx.why, part = share < 1 or nil }
    end
    if e.offer then C.extra_offer(c, e.offer, ctx) end
    for _, id in ipairs(e.unlock or {}) do c.unlocked[id] = true end
    if e.missing then C.settle_missing(c, e.missing) end
    if e.per then
      local p, given = e.per, ctx.result and ctx.result.data and ctx.result.data[e.per.count]
      local n = C.clamp(math.floor(tonumber(given) or p.usual or p.most), 0, p.most)
      for _ = 1, n do C.effect(c, p.on, ctx, share) end
    end
    local caught = e.back and C.person(c, e.back) or e.back_dead and C.person(c, e.back_dead)
    if caught and e.back then C.found(c, caught) elseif caught then C.kill(c, caught, "was caught while scouting", ctx.site) end
    if e.recruits then c.recruits = c.recruits + whole(e.recruits, share) end
    if e.sees then c.sees_until = c.turn + e.sees end
    if e.supplied then c.unfed, c.dry, c.no_fuel, c.hungry = 0, 0, nil, nil end
    if e.both then for _, side in ipairs(C.enemies(c)) do C.strengthen(c, side, e.both) end end
    for _ = 1, e.mob and (e.mob == true and 1 or whole(e.mob, share)) or 0 do C.new_mob(c, ctx.why) end
    if e.away then C.send_away(c, whole(e.away[1], share), e.away[2]) end
    for _, m in ipairs(e.save or {}) do
      c.saved = c.saved or {}
      local kept = C.copy(m)
      kept.why, kept.unit = ctx.why, m.unit and C.unit_id(c, m.unit, m.side)
      c.saved[#c.saved + 1] = kept
    end
    if e.drop then
      for i = #c.later, 1, -1 do if c.later[i].tag == e.drop then table.remove(c.later, i) end end
    end
    if e.slow then c.slow_act = c.act end
    if e.sick then c.sick_act = c.act end
    if e.lose_vehicle then C.lose_vehicle(c, ctx.site) end
    if e.born then c.born = c.act end
    if ctx.site then on_site(c, e, ctx) end
    if e.say then C.say(c, e.say, text_names(c, ctx)) end
    if e.run then e.run(c, C, ctx, share) end
    if e.turns then c.owed = (c.owed or 0) + whole(e.turns, share) end
  end
end
