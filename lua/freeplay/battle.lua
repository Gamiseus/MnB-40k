-- Fights: who catches whom on the way, the battle that comes of it, what it costs, and what happens when you lose.
--
-- f.battle = { why, faction, army, origin, points, type, map, place, win, loss, party, job, quest, siege, ctx, beside } waits for F.apply.
-- beside = { id, name, kind, faction, unit, n, points }: somebody whose fight you have joined, and who has people of his own in it.
-- Whoever lost it and lives goes on: robbed, or f.captive = { by, place, since, ransom }.
local W = MnB40k

return function(F, C)
  local PLACES = W.data("places")
  local DECKS = { "warship", "boarding_bays", "ships_spine", "anchorage_deck" }
  -- Where nobody has built sites: what it looks like there.
  local GROUND = {
    tollivers_knot = DECKS, halfway = { "tank_farm" }, the_candle = { "catacombs", "cathedral_close" }, slip = { "assembly_hall", "boarding_bays" }, mercy_annexe = DECKS, grey_market = { "undercity" },
    little_harrow = { "grain_sea", "silo_row" }, the_teeth = { "scrap_canyons", "bare_rock" }, ork_embassy = { "ork_camp", "bare_rock" }, watchpost_iona = { "listening_post", "relay_hill" }, the_quiet_moon = { "bare_rock", "cell_blocks" },
  }
  local USUAL = { "meeting_engagement", "hold_the_line", "breakthrough" }
  local AMMUNITION = 9                                  -- people to one unit of it in a battle
  local LOOT, GUNS = 2.2, 22                            -- Thrones and looted guns for the points a beaten enemy had
  local DEATH = 0.35                                    -- of those who die in a battle, how many a medic of the first rank would have saved, for each rank half of it
  local EASY = 1.15                                     -- so much stronger, and your crew can do it without you
  local QUIET, FIRST = 6, 10                            -- days after pirates have caught you in which no others do, and in the first month
  local FIGHT = 18                                      -- hours that a fight between two others goes on when you can see it
  local HELD = 45                                       -- days until they let you go, whatever happens

  local function rough(f) return ({ 0.85, 1, 1.2 })[f.options.harsh] or 1 end

  -- What it takes. ------------------------------------------------------------------------------------------------------
  --- A battle is due. b: { why, faction, points or even = times your own, type, win, loss, think = what its faction thinks of you for it, fair }
  function F.meet_battle(f, b, ctx)
    ctx = ctx or {}
    local faction = b.faction or "pirates"
    if faction == "swarm_or_pirates" then faction = f.turn >= F.INVASION and "swarm" or "pirates" end
    local rule = F.FACTIONS[faction]
    local points = b.even and F.points(f) * b.even or b.points * rough(f)
    f.battle = {
      why = b.why, faction = faction, army = rule.army or "guard", origin = rule.origin or "cadian", template = rule.template, points = C.round(C.clamp(points, 40, 900) / 5) * 5,
      type = b.type or "meeting_engagement", place = b.place or ctx.place, win = b.win, loss = b.loss, think = b.think, fair = b.fair, party = ctx.party, job = ctx.job, quest = ctx.quest, siege = ctx.siege,
      ctx = { place = ctx.place, client = ctx.client, person = ctx.person, job = ctx.job, name = ctx.name }, no = (f.count.wins + f.count.losses + 1),
    }
    F.map_for_battle(f, f.battle)
    if f.stop == nil then f.world.stop = true end
    return f.battle
  end
  --- The map, and a type that can be played on it.
  function F.map_for_battle(f, b)
    if b.place and PLACES[b.place] and b.type ~= "boarding_action" then
      local sites = {}
      for id, s in pairs(PLACES[b.place].sites) do sites[#sites + 1] = { id = id, nr = s.nr, suits = C.has(s.battles, b.type) and 0 or 1 } end
      table.sort(sites, function(x, y) if x.suits ~= y.suits then return x.suits < y.suits end return x.nr < y.nr end)
      for _, type in ipairs({ b.type, USUAL[1], USUAL[2], USUAL[3] }) do
        for _, s in ipairs(sites) do
          local map = C.map_for(f, s.id, type)
          if map then b.map, b.type, b.site = map, type, s.id return end
        end
      end
    end
    local maps = b.place and GROUND[b.place] or DECKS
    for _, type in ipairs({ b.type, USUAL[1], USUAL[2], USUAL[3] }) do
      for i = 1, #maps do
        local map = maps[(b.no + i) % #maps + 1]
        if not W.battle_types or W.battle_types[type] and (not W.missions or W.missions.fits(type, map)) then b.map, b.type = map, type return end
      end
    end
    b.map = maps[1]
  end

  -- Whoever goes in, in groups of their kind. first: the ids that start, the others come when there's room.
  local function force(f, first)
    local groups, order, out = {}, {}, {}
    local go = {}
    for _, id in ipairs(first or f.first or {}) do go[id] = true end
    local some = next(go) ~= nil
    for _, p in ipairs(F.crew(f, function(q) return q.state == "fit" and not F.useless(f, q) or q.companion and q.state == "wounded" and go[q.id] end)) do
      local later = some and not go[p.id]
      local key = p.unit .. (later and "+" or "")
      if not groups[key] then
        groups[key] = { unit = p.unit, reserve = later or nil, list = {} }
        order[#order + 1] = key
      end
      table.insert(groups[key].list, p)
    end
    -- Somebody who can lead a kind of group goes with one, as long as there is one: a sergeant with his section, a Nob with his mob.
    -- You go in on your own, so that you can be ordered about without anybody else.
    local function leader(g)
      for _, id in ipairs(W.muster and W.muster.rule(g.unit).leaders or {}) do
        local from = groups[id .. (g.reserve and "+" or "")]
        for i, p in ipairs(from and from ~= g and from.list or {}) do if not p.you then return table.remove(from.list, i) end end
      end
    end
    local function entries(g)
      local most = W.muster and math.max(1, (select(2, W.muster.size(g.unit, f.sides.you.origin)))) or 1
      for i = 1, #g.list, most do
        local e, boss = { unit = g.unit, n = 0, roster = {}, names = {}, levels = {}, reserve = g.reserve }, leader(g)
        local function add(p) local k = #e.roster + 1 e.roster[k], e.names[k], e.levels[k] = p.id, p.name, p.rank end
        if boss then e.leader = boss.unit add(boss) end
        for k = i, math.min(#g.list, i + most - 1) do
          e.n = e.n + 1
          add(g.list[k])
        end
        out[#out + 1] = e
      end
    end
    for _, led in ipairs({ true, false }) do
      for _, key in ipairs(order) do
        if (W.muster ~= nil and W.muster.rule(groups[key].unit).leaders ~= nil) == led then entries(groups[key]) end
      end
    end
    return out
  end
  -- What the ship, the crew's mood and what you have learned change in a battle: the campaign's ids (effects.lua).
  local function mods(f, b)
    local out = {}
    local function add(id, n, text, side) out[#out + 1] = { id = id, n = n, side = side or "allied", text = text } end
    if f.morale > 75 then add("morale", 1.15, "Your crew is in high spirits") elseif f.morale < 30 then add("morale", 0.8, "Your crew has had enough") end
    if F.has_room(f, "armoury") then add("damage", 1.1, "Your armoury") end
    if (f.ship.cargo.ammunition or 0) < 1 then add("damage", 0.75, "There's hardly any ammunition left") end
    if F.reward(f, "bosun") then add("brave", true, "The bell from Bosun's ship") end
    if F.reward(f, "magda_rusk") and F.who(f, "magda_rusk").state == "fit" then add("bring", 4, "Magda Rusk has her horse back") out[#out].unit = "rough_rider" end
    if (f.guides or 0) > 0 then add("no_surprise", true, "Your guides from Thornmere") end
    if f.flags.weapon and b.faction == "swarm" then add("monster_damage", 1.5, "The weapon that your people prayed for") add("damage", 1.25, "The weapon that your people prayed for") end
    if f.ship.fighter and (F.has_room(f, "fighter_bay")) then add("card", 1, "Your fighter, once") out[#out].card = "lightning_strike" end
    if f.flags.squigs then add("bring", f.flags.squigs, "Squigs that were left over") out[#out].unit = "squig_herd" end
    if f.flags.calf_grown and not b.place then add("morale", 1.1, "The grox is on your side") end
    if b.beside then add("bring", b.beside.n, "You have help from " .. b.beside.name) out[#out].unit = b.beside.unit end
    local boost = F.unity(f, b.faction)
    if boost < 0.95 then add("morale", boost, "Their leaders can't stand each other", "axis") end
    return out
  end

  --- The battle that waits, as W.battle.start takes it. opts: force = entries, first = ids that go in first, cards.
  function F.spec(f, opts)
    local b = f.battle
    if not b then return nil end
    opts = opts or {}
    local own = opts.force or force(f, opts.first)
    local points = C.round(F.points(f)) + F.fleet_points(f)
    return {
      mode = "freeplay", type = b.type, map = b.map, place = b.place, seed = (f.seed * 7919 + b.no * 104729 + f.turn) % 2147483646 + 1,
      size = math.max(100, C.round(math.max(points, b.points) / 10) * 10), conditions = opts.conditions or {},
      sides = {
        allied = { army = f.sides.you.army, origin = f.sides.you.origin, points = points, cards = opts.cards, force = own },
        axis = { army = b.army, origin = b.origin, points = b.points, template = b.template, level = C.clamp(1 + math.floor(f.turn / 90) + (f.options.harsh - 2), 1, 4) },
      },
      data = { battle = b.no, why = b.why, faction = b.faction, site = b.site, mods = mods(f, b), people = C.sheets(f, own) },
    }
  end
  local function on_your_side(f) return F.points(f) + F.fleet_points(f) + (f.battle.beside and f.battle.beside.points or 0) end
  --- Whether it looks easy enough to leave it to your crew.
  function F.easy(f) return f.battle ~= nil and on_your_side(f) >= f.battle.points * EASY end
  --- Your crew fights without you, and loses more people that way. false when it isn't easy. any: also then.
  function F.auto(f, any)
    if not f.battle or not any and not F.easy(f) then return false end
    local b, own = f.battle, on_your_side(f)
    local won, lost = F.World.fight(f.world, { n = own, lead = 1 + 0.03 * F.skill(f, "tactics"), supply = 0.8 + 0.4 * f.morale / 100 }, { n = b.points })
    lost = lost * 1.4
    local people = {}
    for _, p in ipairs(F.fit(f)) do
      local r = F.roll(f, "battles")
      people[#people + 1] = { unit = p.unit, roster = p.id, side = "allied", state = p.you and "fit" or r < lost * 0.35 and "dead" or r < lost and "wounded" or "fit", kills = F.roll(f, "battles", 4) == 1 and 1 or 0, by = "was killed" }
    end
    return F.apply(f, { outcome = won and "win" or "withdraw", alone = true, people = people })
  end

  -- What came of it. ----------------------------------------------------------------------------------------------------
  local function saved(f) return math.min(0.85, DEATH * 0.5 * F.job_skill(f, "medic")) end
  local function dead_or_not(f, p, r)
    local wounded_before = p.state == "wounded"
    if p.companion and not wounded_before then return F.wound(f, p, 8) end
    if F.chance(f, "medic", saved(f)) or F.has_room(f, "ward") and F.chance(f, "medic", 0.25) then return F.wound(f, p, 8) end
    F.dies(f, p, r.by or "was killed")
  end
  --- The result of a battle: who is hurt, what you won, and what follows from it. nil when none was waiting.
  function F.apply(f, result)
    local b = f.battle
    if not b then return nil end
    F.now = f
    f.battle, f.stop, f.fought = nil, nil, f.turn
    F.active(f)
    local won, own, ran = result.outcome == "win", F.points(f) + F.fleet_points(f), result.outcome == "withdraw"
    local use = #F.fit(f) / AMMUNITION * (F.has_room(f, "armoury") and 0.5 or 1)
    F.load(f, "ammunition", -use)
    f.guides, f.flags.squigs = (f.guides or 0) > 1 and f.guides - 1 or nil, nil
    if f.ship.fighter then f.ship.fighter = nil end
    local you_down, missing = false, {}
    for _, r in ipairs(result.people or {}) do
      local p = (r.side or "allied") == "allied" and type(r.roster) == "number" and C.person(f, r.roster)
      if p then
        p.battles, p.kills = p.battles + 1, p.kills + (r.kills or 0)
        C.learn(f, p, 1 + (r.kills or 0) / 6)
        if r.state == "dead" then
          if p.you then you_down = true F.you_die(f, r.by or "was killed") else dead_or_not(f, p, r) end
        elseif r.state == "wounded" then
          p.downs = p.downs + 1
          if p.you then you_down = true end
          F.wound(f, p)
        elseif r.state == "missing" then missing[#missing + 1] = p end
      end
    end
    C.tell_promotions(f)
    f.promoted, f.marked = nil, nil
    if f.over then return { news = f.news, changes = f.changes } end
    local rule, odds = F.FACTIONS[b.faction], C.clamp(b.points / math.max(40, own), 0.3, 3)
    if rule.xenos then F.deed(f, "fought_xenos") end
    if (b.type == "demolition" or b.type == "sabotage") then F.deed(f, "explosives") end
    f.flags["list_" .. (b.faction == "pirates" and "pirates" or b.army)] = true
    if F.who(f, "snikrag") and won then C.learn(f, F.who(f, "snikrag"), 1.5) end
    if b.think then F.think(f, b.faction, b.think) end
    if won then
      f.count.wins, f.flags.lost_last = f.count.wins + 1, nil
      F.fame(f, 6 * odds * odds + 2)
      F.gain(f, 14 + 18 * odds)
      F.mood(f, "You won", math.min(9, 3 + 3 * odds), 10)
      F.deed(f, "bold")
      F.pay(f, b.points * LOOT * F.times(f, "loot") * (b.fair and 0.4 or 1), "Loot")
      F.load(f, "looted_guns", math.floor(b.points / GUNS))
      if not rule.eats then F.take_prisoners(f, math.floor(b.points / 70 + F.roll(f, "battles")), b.faction) end
      -- A tug tows the wreck home, and a claw takes it apart where it lies.
      if not b.place and (F.ship_rule(f).tow or F.ship_rule(f).salvage) then F.load(f, "metal", 9) end
      f.flags.big_win = odds >= 1 and f.turn or f.flags.big_win
      for _, p in ipairs(missing) do F.wound(f, p) end
      if rule.ork and F.chance(f, "battles", 0.3) and b.type == "boarding_action" then f.flags.spores = f.turn end
      if rule.eats and F.has_room(f, "cold_store") and f.bodies > 0 then f.flags.rippers = f.turn end
    else
      f.count.losses, f.flags.lost_last = f.count.losses + 1, f.turn
      F.mood(f, ran and "You ran" or "You lost", -7, 12)
      F.fame(f, -3)
      F.gain(f, 8)
      if ran then
        F.deed(f, "ran")
        F.hull(f, -10)
        if #f.jobs > 0 or b.siege then f.flags.ran_from = f.turn end
      end
    end
    local party = b.party and f.world.parties[b.party]
    if party then
      if won then F.was_beaten(f, party, F.party(f)) F.map.remove(f.world, party) else party.strength, party.tired = party.strength * 0.75, f.world.hour + 120 end
    end
    if b.beside then F.stood_beside(f, b, won) end
    if f.you and result.data and result.data.dared then f.flags.dared = result.data.dared end
    if won then F.effect(f, b.win, b.ctx) else F.effect(f, b.loss, b.ctx) end
    if b.job then F.job_fought(f, b.job, won) end
    if b.quest then F.quest_fight(f, b.quest, won) end
    if b.siege then F.siege_fought(f, b.siege, won) end
    if not won and not ran and not b.fair and not f.over then F.beaten(f, b, missing, you_down) end
    if not won and ran then for _, p in ipairs(missing) do F.capture(f, p, b.faction) end if missing[1] then F.deed(f, "left_behind") end end
    F.strength(f)
    return { news = f.news, changes = f.changes }
  end

  -- Joining in. ---------------------------------------------------------------------------------------------------------
  function F.upper(s) return (s:gsub("^%l", string.upper)) end
  --- What somebody on the map is called: "Pirates", "a trader", or his faction.
  function F.party_name(f, p)
    return p.name or ({ trader = "the traders", pirate = "the pirates", convoy = "the people of the convoy", refugees = "the refugees", inquisitor = "the Inquisitor's people", swarm = "the swarm", hunter = "the hunters" })[p.kind]
      or (F.faction_name(f, p.faction):gsub("^the government of ", "the soldiers of "))
  end
  --- Two others have met, and will fight. Gives how many hours it lasts when you're near enough to see it, and tells you.
  function F.fight_seen(f, a, b)
    if not f or f.captive or f.ship.gone or F.World.apart(a, F.party(f)) > F.sight(f) then return nil end
    F.say(f, "{one} and {two} are fighting near you. You can fly there and help one of them.", { one = F.upper(F.party_name(f, a)), two = F.party_name(f, b) })
    return FIGHT
  end
  --- You fight for one of two who are at it: his people are on the field with yours.
  function F.help_in_fight(f, friend, enemy)
    local rule = F.FACTIONS[friend.faction] or {}
    local unit = W.armies[rule.army or "guard"].roles.line
    F.own_side(f, enemy.faction)
    F.meet_battle(f, { faction = enemy.faction, points = math.max(40, enemy.strength), type = "boarding_action", think = enemy.kind ~= "pirate" and -10 or -3,
      why = C.fill("You have joined a fight on the side of {who}.", { who = F.party_name(f, friend) }) }, { party = enemy.id })
    f.battle.beside = { id = friend.id, name = F.party_name(f, friend), kind = friend.kind, faction = friend.faction, unit = unit, n = C.clamp(C.round(friend.strength * 0.6 / W.units[unit].cost), 4, 24), points = C.round(friend.strength * 0.6) }
  end
  --- It is over. Whoever you helped remembers it, more so when it went well.
  function F.stood_beside(f, b, won)
    local w, him = f.world, b.beside
    local p, name = f.world.parties[him.id], { name = him.name }
    if him.faction == "pirates" then F.honour(f, -3) elseif him.kind ~= "army" then F.honour(f, 3) end
    F.think(f, him.faction, won and 14 or 6)
    if F.head(f, him.faction) then F.think(f, F.head(f, him.faction), won and 10 or 4) end
    if won then
      F.fame(f, 6)
      if him.kind == "trader" or him.kind == "convoy" then F.pay(f, 60 + him.points * 0.8, "Thanks") end
      F.say(f, "You have won the fight for {name}, and they won't forget it.", name)
      if p then F.map.part(w, p) p.friend, p.strength = true, p.strength * 0.8 end
    else
      F.say(f, "{name} lost the fight although you helped them. They know that you tried.", { name = F.upper(him.name) })
      if p then F.map.remove(w, p) end
    end
  end

  -- Losing. -------------------------------------------------------------------------------------------------------------
  --- Where somebody's prisoners are kept: Bridle, as long as it stands, or the nearest place of theirs. Pirates bring them to Slip.
  function F.prison(f, faction)
    local w, bridle = f.world, f.world.places.bridle
    if faction == "pirates" and not w.places.slip.gone then return "slip" end
    if not bridle.gone and (not faction or not F.FACTIONS[faction].ork) then return "bridle" end
    local near = F.map.nearest(w, F.party(f), function(p) return p.owner == faction end) or F.map.nearest(w, F.party(f), function(p) return p.owner ~= nil end)
    return near and near.id or F.EMBASSY
  end
  function F.capture(f, p, faction)
    if F.FACTIONS[faction].eats then return F.dies(f, p, "wasn't found again") end
    p.state, p.held, p.by, p.gone, p.back = "taken", F.prison(f, faction), faction, f.turn + (p.companion and 9999 or 90), nil
    F.say(f, "{name} is a prisoner on {place}.", { name = p.name, place = F.place_name(f, p.held) })
  end
  --- Somebody of yours who is locked up, in that place or by that army.
  function F.taken(f, place, army)
    for _, p in ipairs(f.people) do
      if p.state == "taken" and (not place or p.held == place) and (not army or F.FACTIONS[p.by or "pirates"].army == army) then return p end
    end
  end
  function F.set_free(f, p)
    p.state, p.held, p.by, p.gone = "fit", nil, nil, nil
    F.wound(f, p, 2)
    F.say(f, "{name} is free.", { name = p.name })
    if p.like then F.companion_likes(f, p.companion, 25) end
    F.deed(f, "brought_home")
  end
  --- Gets somebody out by force or without being seen: "sneak" or "fight". Everybody of yours in there comes out with him.
  function F.break_out(f, how)
    local place = f.here and f.here.place
    local p = place and F.taken(f, place)
    if not p then return false end
    local owner = f.world.places[place].owner
    if how == "sneak" and F.chance(f, "customs", 0.25 + 0.07 * F.skill(f, "stealth") + 0.05 * F.job_skill(f, "scout")) then
      while p do F.set_free(f, p) p = F.taken(f, place) end
      return true
    end
    F.meet_battle(f, { faction = owner, points = math.max(80, f.world.places[place].troops * (how == "sneak" and 0.35 or 0.5)), type = how == "sneak" and "infiltration" or "rescue", why = "Your people are locked up here.", think = -15, win = { run = "all_out", fame = 15 } }, { place = place })
    return true
  end
  function F.RUN.all_out(f, ctx)
    local p = F.taken(f, ctx.place)
    while p do F.set_free(f, p) p = F.taken(f, ctx.place) end
  end
  local function rob(f, share)
    F.pay(f, -f.money * (F.has_room(f, "vault") and 0.1 or share), "Taken from you")
    for _, g in ipairs(C.sorted(f.ship.cargo)) do if g ~= "grain" then F.load(f, g, -f.ship.cargo[g] * share) end end
  end
  --- You lost, and were found on the field. The swarm takes no prisoners, so you hide.
  function F.beaten(f, b, missing, down)
    local eaten = F.FACTIONS[b.faction].eats
    for _, p in ipairs(missing) do F.capture(f, p, b.faction) end
    F.hull(f, -25)
    if eaten then
      local n = math.floor(#F.fit(f) * 0.3 * (1 - saved(f)))
      F.hurt(f, n, "was left behind when the swarm came")
      F.load(f, "grain", -(f.ship.cargo.grain or 0) * 0.5)
      f.busy = F.World.now(f.world) + 4
      F.say(f, "You hid for four days, with whoever else got out.")
      return
    end
    rob(f, 0.4)
    local mate = F.companions(f)[1]
    if mate and F.chance(f, "battles", 0.25) and mate.state == "fit" then F.capture(f, mate, b.faction) end
    if b.faction == "pirates" and F.chance(f, "battles", 0.2) and not F.party(f).at then
      f.ship.gone = true
      F.say(f, "They took your ship as well. Stolen ships end up at Slip.")
      F.put_at(f, "slip")
    elseif down or F.chance(f, "battles", 0.4) then F.arrest(f, b.faction)
    else F.say(f, "They took what they wanted and left you alive.") end
  end
  --- Puts you and your crew into a port, whatever way you got there.
  function F.put_at(f, id)
    local you, p = F.party(f), f.world.places[id]
    if p.gone or p.hidden then p = F.map.nearest(f.world, you, function(q) return q.owner ~= nil end) or p end
    you.goal, you.via, you.at, you.x, you.y = nil, nil, p.id, p.x, p.y
    F.arrive_at(f, p.id)
  end
  --- Somebody locks you up.
  function F.arrest(f, by)
    if f.captive then return end
    f.captive = { by = by, place = F.prison(f, by), since = f.turn, ransom = C.round(150 + f.fame * 0.8 + math.min(600, f.money * 0.25)) }
    F.say(f, "You're a prisoner of {who} on {place}.", { who = F.faction_name(f, by), place = F.place_name(f, f.captive.place) })
    F.put_at(f, f.captive.place)
  end
  local function free(f, text)
    f.captive, f.stop = nil, nil
    F.say(f, text)
    F.put_at(f, F.party(f).at)
    f.banned[f.here.place] = nil
  end
  function F.pay_ransom(f)
    if not f.captive or f.money < f.captive.ransom then return false end
    F.pay(f, -f.captive.ransom, "Your ransom")
    if F.FACTIONS[f.captive.by].law then f.opinion[f.captive.by] = math.max(-40, f.opinion[f.captive.by] or 0) end
    free(f, "You're free, and poorer.")
    return true
  end
  --- Tries to get out. When it fails, nobody forgets to lock the door for ten days.
  function F.escape(f)
    local c = f.captive
    if not c or (c.tried and c.tried > f.turn) then return false end
    if F.chance(f, "customs", 0.22 + 0.07 * F.skill(f, "stealth") + (f.you.background == "escaped_prisoner" and 0.15 or 0)) then
      free(f, "You're out, and your ship is where you left it.")
      F.fame(f, 6)
      if F.FACTIONS[c.by].law then F.think(f, c.by, -5) end
      return true
    end
    c.tried = f.turn + 10
    return false
  end
  function F.captive_day(f)
    for _, p in ipairs(F.those_taken(f)) do
      if p.gone <= f.turn then F.dies(f, p, "died in prison") f.bodies = math.max(0, f.bodies - 1) end
    end
    if f.captive and f.turn - f.captive.since >= HELD then
      local by = f.captive.by
      if F.FACTIONS[by].law then f.opinion[by] = math.max(-40, f.opinion[by] or 0) end
      free(f, "They needed the cell for somebody else, and let you go.")
    end
  end
  function F.those_taken(f) return C.those(f, function(p) return p.state == "taken" end) end

  -- On the way. ---------------------------------------------------------------------------------------------------------
  --- How strong others think you are.
  function F.strength(f)
    local you = F.party(f)
    you.strength = F.points(f) + F.guns(f) + F.fleet_points(f)
    return you.strength
  end
  function F.is_hostile(f, them, you)
    if f.captive or f.ship.gone or them.friend or them.kind == "trader" or them.kind == "convoy" or them.kind == "refugees" then return false end
    local seen = (f.ship.look or 0) <= f.turn
    if (f.quiet or 0) > f.turn and (them.kind == "pirate" or them.kind == "freebooter") then return false end
    if them.kind == "pirate" then
      if (f.opinion.pirates or 0) >= 30 then return false end
      return F.ship_rule(f).rich or them.id % 5 ~= 0
    end
    if them.kind == "hunter" then return true end
    if them.kind == "freebooter" then return f.sides.you.army ~= "orks" and not F.ship_rule(f).ork and (f.opinion.freebooterz or 0) < 5 end
    if them.kind == "patrol" or them.kind == "inquisitor" then return seen and (F.wanted(f, them.faction) or F.has_mod(f, "hunted")) or F.realm_enemy(f, them.faction) end
    if them.kind == "army" then return F.realm_enemy(f, them.faction) end
    return false
  end
  --- You meet another party. chased: it came to you. true: the world needn't do anything about it.
  function F.meets(f, party, chased)
    if F.stops(f) or f.captive then return true end
    if chased and F.party(f).map and F.near_mines(f) then return true end
    F.strength(f)
    local other = not chased and party.fight and f.world.parties[party.fight.with]
    if other then
      F.start_event(f, "two_fighting", { party = party.id, other = other.id, n = C.round(party.strength), m = C.round(other.strength) }, true)
      return true
    end
    party.tired = f.world.hour + 60
    local hostile = F.is_hostile(f, party, F.party(f))
    if chased and hostile then f.quiet = f.turn + (f.turn < 30 and FIRST or QUIET) end
    if chased and hostile then
      -- Whoever keeps a good look-out isn't surprised.
      if F.chance(f, "events", math.min(0.7, 0.08 * F.job_skill(f, "scout") + (F.has_room(f, "scanner") and 0.15 or 0)) + (1 - F.times(f, "ambush")) * 0.5 + (F.has_mod(f, "warned") and 0.35 or 0)) and party.kind ~= "hunter" then
        F.say(f, "You saw them first, and went another way.", nil, true)
        return true
      end
      F.start_event(f, "caught", { party = party.id, name = party.name, n = C.round(party.strength) }, true)
    elseif party.kind == "patrol" and not hostile and chased then return true
    else F.start_event(f, "hail", { party = party.id, n = C.round(party.strength) }, true) end
    return true
  end
  function F.near_mines(f) return F.World.apart(F.party(f), F.rules.areas[1]) < F.rules.areas[1].r end

  -- Those who are after you. ----------------------------------------------------------------------------------------------
  function F.hunt(f, who, days, strength, faction)
    f.hunts[#f.hunts + 1] = { who = who, til = f.turn + days, strength = strength or 100, faction = faction or "pirates", next = f.turn + 28 + F.roll(f, "hunts", 25) }
  end
  function F.hunters_hour(f)
    local w, you = f.world, F.party(f)
    if w.hour % 8 ~= 0 then return end
    for _, p in ipairs(F.map.parties(w, function(q) return q.kind == "hunter" end)) do
      -- They come to where you are, and give up after a while.
      if you.at or f.captive or w.hour > p.til or (f.ship.look or 0) > f.turn or F.near_mines(f) and you.map then
        if w.hour > p.til or you.at then F.map.remove(w, p) end
      elseif not p.goal then F.map.go(w, p, { party = you.id }) end
    end
    if f.captive or F.has_mod(f, "dead") then return end
    for i = #f.hunts, 1, -1 do
      local h = f.hunts[i]
      if h.til <= f.turn then table.remove(f.hunts, i)
      elseif h.next <= f.turn and not you.at and you.goal then
        -- They bring what they think is enough: more, once you're known.
        local strength = math.min(h.strength * (1 + f.turn / 250), F.strength(f) * 1.35 + 20)
        local turn = F.roll(f, "hunts") * 6.283
        local p = F.map.add(w, "hunter", h.faction, { x = you.x + math.cos(turn) * 70, y = you.y + math.sin(turn) * 70 }, { strength = strength, name = h.who, til = w.hour + 60, hunt = true })
        F.map.go(w, p, { party = you.id })
        h.next = f.turn + 45 + F.roll(f, "hunts", 40)
      end
    end
  end
end
