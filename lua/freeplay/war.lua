-- The war that goes on without you, and what you can do in it: the invasion, the swarm that eats one place after another,
-- leaders, contracts, an oath, debates, sieges, a faction of your own.
-- f.war = { eats = the day the swarm eats next, next = the place, shown, party, last, heads = { faction = leader }, rulers, gone, talk }.
return function(F, C)
  local EVERY, WARNING = 20, 9                          -- days between two meals, and how long before it they are on their way
  local SWARM, GROWS, GROWN = 430, 38, 10               -- its strength at the first, what each meal adds, and how many meals do
  local CONTRACT, PATIENCE = 60, 30                     -- days of a contract, and how long a faction waits to see you fight
  local OATH, OATH_FAME, TALKED = 45, 90, 25            -- what they have to think of you
  local WORDS = {
    war = "{a} and {b} are at war.", peace = "{a} and {b} have made peace, for now.", taken = "{a} have taken {place} from {b}.", taken_first = "{a} have taken {place}.",
    destroyed = "The swarm has eaten {place}. Nothing is left of it.", siege = "{a} have surrounded {place}.", held = "{place} has held out against {b}.", march = "{a} are sending an army to {place}.",
  }
  local ALWAYS = { war = true, peace = true, taken = true, destroyed = true }

  function F.eaten(w)
    local n = 0
    for _, p in pairs(w.places) do if p.gone then n = n + 1 end end
    return n
  end
  -- Leaders. ------------------------------------------------------------------------------------------------------------
  function F.head(f, faction)
    if f.war.heads[faction] then return f.war.heads[faction] end
    for _, id in ipairs(C.sorted(F.LEADERS)) do if F.LEADERS[id][2] == faction and F.LEADERS[id].head and not f.war.gone[id] then return id end end
  end
  --- Whoever is in charge of a place: the one it always had, or the head of those who took it.
  function F.ruler(f, place)
    local p = f.world.places[place]
    if not p or not p.owner then return nil end
    if f.war.rulers[place] then return f.war.rulers[place] end
    local rule = F.PLACES[place]
    if rule and rule.ruler and not f.war.gone[rule.ruler] and p.owner == rule[3] then return rule.ruler end
    return F.head(f, p.owner)
  end
  --- How well a faction fights: its leaders' friends and grudges, and what is said about them. Around 1.
  function F.unity(f, faction)
    local n = 1
    if not f or not f.war or not faction then return n end
    for id, l in pairs(F.LEADERS) do
      if l[2] == faction and not f.war.gone[id] then
        local grudge, friend = F.LEADERS[l.grudge or ""], F.LEADERS[l.friend or ""]
        if grudge and grudge[2] == faction and not f.war.gone[l.grudge] then n = n - 0.05 end
        if friend and friend[2] == faction and not f.war.gone[l.friend] then n = n + 0.02 end
        n = n + C.clamp((f.war.talk[id] or 0) / 400, -0.08, 0.05)
      end
    end
    return C.clamp(n, 0.7, 1.1)
  end
  function F.replace_leader(f, id)
    f.war.gone[id] = f.turn
    F.say(f, "{name} is dead. Somebody else is in charge now.", { name = F.leader_name(id) })
  end

  -- News. ---------------------------------------------------------------------------------------------------------------
  local function hears(f)
    return F.business(f, "well") or F.has_room(f, "vox_room") or f.flags.kin or (f.flags.sees_all or 0) > f.turn
  end
  F.hears = hears
  function F.heard(f, what, a, b, place)
    if not f or not f.war or not WORDS[what] then return end
    if not ALWAYS[what] and not f.holds[place or ""] and not hears(f) then return end
    local key = what == "taken" and not b and "taken_first" or what
    F.say(f, WORDS[key], { a = a and F.faction_name(f, a), b = b and F.faction_name(f, b), place = place and F.place_name(f, place) }, what == "march")
  end
  --- What the war is like, in one sentence.
  function F.war_word(f)
    local w, worst, high = f.world, nil, 0
    for _, id in ipairs(C.sorted(w.factions)) do
      local n = #F.map.enemies(w, id)
      if n > high then worst, high = id, n end
    end
    if not worst then return "No two factions are at war at the moment." end
    return C.fill("Of all the factions, {who} have the most enemies: {n}.", { who = F.faction_name(f, worst), n = high })
  end
  --- Who is close to war with whom: pairs of factions, for whoever sits in with the referee.
  function F.tempers(f)
    local out, ids = {}, C.sorted(f.world.factions)
    if (f.flags.hears_wars or 0) <= f.turn and not hears(f) then return out end
    for i, a in ipairs(ids) do
      for k = i + 1, #ids do
        local n = F.map.likes(f.world, a, ids[k])
        if n <= -30 and not F.map.at_war(f.world, a, ids[k]) and F.rules.factions[a] and F.FACTIONS[a].wars ~= false and F.FACTIONS[ids[k]].wars ~= false then out[#out + 1] = { a = a, b = ids[k], n = n } end
      end
    end
    return out
  end

  -- The swarm. ----------------------------------------------------------------------------------------------------------
  --- Where it goes next: to the most people with the fewest soldiers, and rather near than far. So a garrison sends it elsewhere.
  function F.choose_next(f)
    local from, best, high = f.world.places[f.war.last or F.LAMENT], nil, 0
    for _, p in ipairs(F.map.places(f.world, function(q) return q.owner ~= nil end)) do
      local n = (p.people + 25) / (p.troops * (p.walls and 1 + p.walls or 1) + 60) / (170 + F.World.apart(from, p))
      if n > high then best, high = p.id, n end
    end
    f.war.next = best
    return best
  end
  function F.reveal(f)
    if f.turn < F.INVASION then return end
    f.war.shown = f.war.next or F.choose_next(f)
    F.say(f, "The swarm is heading for {place}.", { place = F.place_name(f, f.war.shown) })
  end
  local function crowd(f, from)
    -- Whoever got out goes to the next place, which gets fuller and hungrier.
    local to = F.map.nearest(f.world, from, function(q) return q.owner ~= nil and not F.PLACES[q.id].orks and not q.siege end)
    if not to then return end
    local people = from.people
    F.map.add(f.world, "refugees", "free", from, { strength = 5, people = people * 0.35 })
    local party = f.world.parties[f.world.next_id - 1]
    F.map.go(f.world, party, { place = to.id })
  end
  local function eat(f)
    local w, id = f.world, f.war.next
    local place, n = w.places[id], F.eaten(w)
    f.war.eats, f.war.last = f.turn + EVERY, id
    local free = place.owner and #F.map.enemies(w, place.owner) == 0
    local won = F.World.fight(w, { n = (SWARM + GROWS * math.min(GROWN, n)) * (f.war.weak or 1) }, { n = math.max(1, place.troops), lead = F.unity(f, place.owner) * (free and 1.2 or 1), supply = place.hungry > 0 and 0.8 or 1 }, 1.1 + (place.walls or 0))
    f.war.weak = nil
    if won then
      crowd(f, place)
      if f.holds[id] then F.lose_hold(f, id, "eaten") end
      F.map.destroy(w, id)
      F.place_gone(f, id)
    else
      place.troops, place.rich = place.troops * 0.5, math.max(0.3, place.rich - 0.15)
      f.war.last = f.war.last ~= id and f.war.last or nil
      F.say(f, "The swarm came to {place}, and {place} is still there.", { place = F.place_name(f, id) })
    end
    if f.war.party then
      local p = w.parties[f.war.party]
      if p then F.map.remove(w, p) end
    end
    f.war.party, f.war.shown = nil, nil
    -- Nobody is left to trade with, work for or hide with.
    if not F.next_port(f, id) then return F.finish(f, "eaten") end
    F.choose_next(f)
    if f.flags.knows_swarm and f.flags.knows_swarm > f.turn then f.war.shown = f.war.next end
  end
  --- The port that is nearest to a place, or nil when none is left.
  function F.next_port(f, id)
    local p = F.map.nearest(f.world, f.world.places[id], function(q) return q.owner ~= nil end)
    return p and p.id
  end
  --- A place is no more: whoever was there, and whatever was to be done there.
  function F.place_gone(f, id)
    if f.here and f.here.place == id then
      f.here = nil
      F.party(f).at = nil
    end
    for _, p in ipairs(C.those(f, function(q) return q.at == id end)) do F.wait_for(f, p, F.next_port(f, id)) end
    for _, p in ipairs(F.those_taken(f)) do if p.held == id then p.held = F.prison(f, p.by) end end
    if f.captive and f.captive.place == id then f.captive.since = f.turn - 99 end
    F.jobs_gone(f, id)
  end
  local function swarm_day(f)
    local w, war = f.world, f.war
    if f.turn < F.INVASION then return end
    if not war.next or w.places[war.next].gone or not w.places[war.next].owner then F.choose_next(f) end
    if not war.next then return end
    if f.turn == war.eats - WARNING then
      F.choose_next(f)
      if f.flags.knows_swarm and f.flags.knows_swarm > f.turn or F.has_mod(f, "warned") then F.reveal(f) end
      local from = w.places[war.last or F.LAMENT]
      local p = F.map.add(w, "swarm", "swarm", { x = from.x, y = from.y }, { strength = SWARM * 0.7 + GROWS * F.eaten(w) })
      war.party = p.id
      F.map.go(w, p, { place = war.next })
      F.say(f, "The swarm is on its way to somewhere.")
    elseif f.turn >= war.eats then
      if f.here and f.here.place == war.next and not war.fought and not F.stops(f) and #F.fit(f) > 0 and not f.here.out then
        war.fought = true
        F.start_event(f, "swarm_comes", { place = war.next }, true)
      elseif not F.stops(f) or not (f.here and f.here.place == war.next) then
        war.fought = nil
        eat(f)
      end
    end
  end
  function F.RUN.swarm_held(f, ctx)
    f.war.weak, f.world.places[ctx.place].troops = 0.45, f.world.places[ctx.place].troops * 1.3
    F.effect(f, { think = { ["$place"] = 35, ["$ruler"] = 20 }, fame = 40, honour = 5 }, ctx)
  end
  function F.RUN.swarm_out(f, ctx)
    F.take_guests(f, 60)
    F.think(f, ctx.place, 10)
    f.busy = nil
  end

  local function invasion(f)
    local w = f.world
    w.places[F.HULK].hidden = nil
    w.factions.goffs.troops, w.factions.evil_sunz.troops = 480, 300
    for _, id in ipairs({ "goffs", "evil_sunz" }) do
      for _, other in ipairs({ "vesper", "calder", "hollin", "navy" }) do if id == "goffs" or other ~= "hollin" then F.map.war(w, id, other) end end
    end
    -- The Evil Sunz come out of the hulk and need somewhere to stand.
    local army = F.map.add(w, "army", "evil_sunz", w.places[F.HULK], { strength = 760 })
    army.at = nil
    F.map.go(w, army, { place = "gants_furnace" })
    F.say(f, "Orks have come out of the warp in a hulk made of forty ships, and something followed them. The war has begun.")
    F.choose_next(f)
  end

  function F.start_war(f)
    f.war = { eats = F.ORE_SHIP + 6, heads = {}, rulers = {}, gone = {}, talk = {}, wins = 0 }
  end
  -- Contracts and oaths. ------------------------------------------------------------------------------------------------
  local function head_here(f) return F.inside(f) and F.ruler(f, f.here.place) end
  function F.realm_enemy(f, faction)
    if f.realm and F.map.at_war(f.world, "yours", faction) then return true end
    local mine = f.oath and f.oath.faction or f.contract and f.contract.faction
    return mine ~= nil and F.map.at_war(f.world, mine, faction)
  end
  --- What a contract with whoever holds this place would pay in a week, or nil.
  function F.contract_offer(f)
    local owner = F.inside(f) and F.place(f).owner
    if not owner or f.contract or f.oath or f.realm or #F.map.enemies(f.world, owner) == 0 or (f.opinion[owner] or 0) < 0 or f.fame < 30 then return nil end
    return C.round(50 + f.fame * 0.35 + F.points(f) * 0.45)
  end
  function F.sign(f)
    local pay = F.contract_offer(f)
    if not pay then return false end
    f.contract = { faction = F.place(f).owner, pay = pay, til = f.turn + CONTRACT, last = f.turn, was = {} }
    for id in pairs(f.world.factions) do f.contract.was[id] = f.opinion[id] or 0 end
    if F.FACTIONS[f.contract.faction].xenos then F.deed(f, "xenos") end
    return true
  end
  local function end_contract(f, well)
    local c = f.contract
    f.contract = nil
    -- It was a job: factions forget it. Leaders and places don't.
    for _, id in ipairs(C.sorted(c.was)) do if id ~= c.faction then f.opinion[id] = math.max(f.opinion[id] or 0, c.was[id]) end end
    F.think(f, c.faction, well and 12 or -15)
    if not well then F.deed(f, "broke_promise") else F.deed(f, "kept_promise") end
    F.say(f, well and "Your contract with {who} is over. Nobody holds the war against you, because it was a job." or "Your contract with {who} is over. They paid for a soldier and hardly saw one.", { who = F.faction_name(f, c.faction) })
  end
  function F.quit_contract(f) if f.contract then end_contract(f, false) return true end return false end

  --- Swears loyalty to whoever is the head of the faction here. false and why not.
  function F.swear(f)
    local leader = head_here(f)
    local faction = leader and F.place(f).owner
    if not leader or leader ~= F.head(f, faction) or faction == "free" then return false, "Nobody here could take your oath." end
    if f.oath or f.realm then return false, "You've sworn loyalty already." end
    if (f.opinion[faction] or 0) < OATH and (f.opinion[leader] or 0) < OATH or f.fame < OATH_FAME then return false, "They don't know you well enough." end
    f.contract = nil
    f.oath = { faction = faction, to = leader, since = f.turn, next = f.turn + 25 }
    -- Land: a place of theirs that nobody runs, or money for an outpost.
    local free
    for _, p in ipairs(F.map.of(f.world, faction)) do if F.ruler(f, p.id) == leader and F.PLACES[p.id] and F.PLACES[p.id].ruler ~= leader and not f.holds[p.id] then free = p.id end end
    if free then F.own_place(f, free, nil, faction) else F.effect(f, { money = 1500, goods = { metal = 15 }, say = "They have no land to give you, so they've paid for an outpost." }) end
    F.think(f, leader, 10)
    F.deed(f, F.FACTIONS[faction].xenos and "xenos" or "kept_promise")
    return true
  end
  --- Breaks it. They won't forget that, and what they gave you is worth a war.
  function F.leave_oath(f)
    local o = f.oath
    if not o then return false end
    f.oath = nil
    F.think(f, o.faction, -55)
    F.think(f, o.to, -60)
    F.honour(f, -10)
    F.deed(f, "broke_promise")
    for id, h in pairs(f.holds) do if h.fief then h.fief = nil F.map.take(f.world, id, "free") F.lose_hold(f, id) end end
    return true
  end
  --- You're where your lord wants you, in time.
  local function answer_call(f)
    local call = f.oath and f.oath.call
    if not call or not f.here or f.here.place ~= call.place then return end
    f.oath.call = nil
    F.think(f, f.oath.faction, 8)
    F.think(f, f.oath.to, 8)
    F.pay(f, 80 + F.points(f) * 0.6, "The campaign")
    F.deed(f, "kept_promise")
    F.active(f)
    if f.world.places[call.place].siege and not F.stops(f) then F.join_siege(f, "defend") end
  end
  local function oath_day(f)
    local o = f.oath
    if not o then return end
    if o.call and o.call.til <= f.turn then
      o.call = nil
      F.think(f, o.faction, -15)
      F.think(f, o.to, -15)
      F.say(f, "{who} called you to war, and you didn't come.", { who = F.leader_name(o.to) })
    elseif not o.call and f.turn >= o.next and #F.map.enemies(f.world, o.faction) > 0 then
      local own = F.map.of(f.world, o.faction)
      if #own == 0 then f.oath = nil F.say(f, "There is nobody left you've sworn anything to.") return end
      local to = own[1]
      for _, p in ipairs(own) do if p.siege then to = p end end
      o.call, o.next = { place = to.id, til = f.turn + 12 }, f.turn + 40
      F.say(f, "{who} calls you to {place}. You have twelve days.", { who = F.leader_name(o.to), place = F.place_name(f, to.id) })
      f.flags.tithe_due = f.turn
    end
    if f.turn % 30 == 0 and not f.debate then
      F.open_debate(f, "campaign", nil)
    end
  end

  -- Debates. ------------------------------------------------------------------------------------------------------------
  --- about: "land" (who gets a place), "campaign" (who leads the next one) or "peace". Two leaders want different things.
  function F.open_debate(f, about, place)
    local faction = f.oath and f.oath.faction or f.realm and "yours"
    if not faction then return end
    local list = {}
    for _, id in ipairs(C.sorted(F.LEADERS)) do if F.LEADERS[id][2] == faction and not f.war.gone[id] then list[#list + 1] = id end end
    if #list < 2 then
      if about == "land" and place then F.own_place(f, place, nil, f.oath and faction or nil) end
      return
    end
    local a = table.remove(list, F.roll(f, "politics", #list))
    local b = table.remove(list, F.roll(f, "politics", #list))
    if about == "campaign" and #F.map.enemies(f.world, faction) > 0 and F.chance(f, "politics", 0.4) then about = "peace" end
    f.debate = { about = about, place = place, one = a, two = b, til = f.turn + 15, rest = list }
    F.say(f, about == "land" and "{one} and {two} both want {place}." or about == "peace" and "{one} wants peace, and {two} doesn't." or "{one} and {two} both want to lead the next campaign.",
      { one = F.leader_name(a), two = F.leader_name(b), place = place and F.place_name(f, place) })
  end
  --- You speak for "one", "two" or, about land or a campaign, for yourself: "me". Whoever loses holds it against you.
  function F.speak_for(f, who)
    local d = f.debate
    if not d or who == "me" and d.about == "peace" then return false end
    f.debate = nil
    local weight = 0.5 + 0.03 * F.skill(f, "talking") + 0.03 * F.job_skill(f, "talker") + f.fame / 2500
    if who == "me" then weight = weight - 0.25 + (f.opinion[d.one] or 0) / 500 + (f.opinion[d.two] or 0) / 500 end
    local won = F.chance(f, "politics", math.min(0.9, weight))
    local other = who == "one" and "two" or "one"
    if who == "me" then
      F.think(f, d.one, won and -12 or -3)
      F.think(f, d.two, won and -12 or -3)
    else
      F.think(f, d[who], 12)
      F.think(f, d[other], won and -14 or -5)
    end
    local best = won and who or who == "me" and "one" or other
    local loser, winner = best == "one" and d.two or d.one, best ~= "me" and d[best] or nil
    f.war.talk[loser] = (f.war.talk[loser] or 0) - 10
    local faction = f.oath and f.oath.faction or "yours"
    if d.about == "land" and d.place then
      if best == "me" then F.own_place(f, d.place, nil, f.oath and faction or nil) else f.war.rulers[d.place] = winner end
    elseif d.about == "campaign" then
      F.map.march(f.world, faction)
      if best == "me" then F.fame(f, 12) F.pay(f, 200, "The campaign") end
    elseif d.about == "peace" and best == "one" then
      local enemy = F.map.enemies(f.world, faction)[1]
      if enemy then F.map.peace(f.world, faction, enemy) F.deed(f, "made_peace") end
    end
    return true, won
  end

  -- Talking to those in charge. -----------------------------------------------------------------------------------------
  --- Talks the one in charge here into changing sides: to those you've sworn to, or to you.
  function F.persuade(f)
    local id = head_here(f)
    local to = f.oath and f.oath.faction or f.realm and "yours"
    local l = id and F.LEADERS[id]
    if not l or not to or F.place(f).owner == to or id == F.head(f, F.place(f).owner) then return false, "He has nothing to gain." end
    if (f.opinion[id] or 0) < (l.unhappy and 20 or 55) then return false, "He doesn't trust you enough." end
    if (f.war.asked or 0) > f.turn then return false, "Not again so soon." end
    f.war.asked = f.turn + 15
    if not F.chance(f, "politics", 0.3 + 0.06 * F.skill(f, "talking") + 0.05 * F.job_skill(f, "talker") + (l.unhappy and 0.2 or 0)) then
      F.think(f, F.place(f).owner, -20)
      return false, "He has told others that you asked."
    end
    local place, from = f.here.place, F.place(f).owner
    F.map.take(f.world, place, to)
    f.war.rulers[place] = id
    F.map.war(f.world, from, to)
    F.fame(f, 30)
    return true
  end
  local function pair(f)
    local ids = C.sorted(f.world.factions)
    for i, a in ipairs(ids) do
      for k = i + 1, #ids do
        local b = ids[k]
        if F.map.at_war(f.world, a, b) and (f.opinion[a] or 0) >= TALKED * 0.4 and (f.opinion[b] or 0) >= TALKED * 0.4 then return a, b end
      end
    end
  end
  function F.can_mediate(f) return pair(f) ~= nil or "You'd have to be on good terms with two sides that are at war." end
  --- Gets two factions at war to one table. Two that stop fighting each other have troops to spare against the swarm.
  function F.mediate(f)
    local a, b = pair(f)
    if not a then return false end
    if F.chance(f, "politics", 0.4 + 0.06 * F.skill(f, "talking") + 0.08 * F.job_skill(f, "talker") + math.max(0, f.honour) / 400) then
      F.map.peace(f.world, a, b, 90)
      F.effect(f, { think = { [a] = 10, [b] = 10 }, fame = 25, honour = 5, deed = { "made_peace", "talked" } })
      return true
    end
    F.think(f, a, -3)
    F.think(f, b, -3)
    F.deed(f, "talked")
    F.say(f, "They talked for a day, and went home angry.")
    return false
  end

  -- Sieges. -------------------------------------------------------------------------------------------------------------
  --- Nobody likes attacking his own side: morale drops with everybody who comes from there.
  function F.own_side(f, faction)
    local rule, n = F.FACTIONS[faction], 0
    for _, p in ipairs(F.crew(f)) do if p.of == faction or rule and rule.imperial and not F.is_ork(p) and not p.merc then n = n + 1 end end
    if n > 0 then F.mood(f, "They had to fight their own side", -math.min(16, 4 + 16 * n / math.max(1, #f.people)), 14) end
  end
  function F.besiege(f)
    local p = F.place(f)
    if not p or not p.owner or p.owner == "yours" or f.holds[p.id] or p.siege or f.oath and not F.map.at_war(f.world, f.oath.faction, p.owner) then return false end
    f.siege, p.siege = { place = p.id, since = f.turn }, { by = f.party, faction = f.oath and f.oath.faction or "yours", since = f.turn }
    f.here.out = "You've surrounded this place."
    F.think(f, p.owner, -40)
    F.think(f, F.ruler(f, p.id), -40)
    F.own_side(f, p.owner)
    F.strength(f)
    return true
  end
  function F.end_siege(f)
    local p = f.siege and f.world.places[f.siege.place]
    f.siege = nil
    if p and p.siege and p.siege.by == f.party then F.map.lift(f.world, p) end
  end
  --- Goes in. After days without food there are fewer who shoot back.
  function F.storm(f)
    local p = f.siege and f.world.places[f.siege.place]
    if not p or F.stops(f) then return false end
    F.meet_battle(f, { faction = p.owner, points = math.max(60, p.troops * (p.hungry > 0 and 0.85 or 1.1) * (1 + (p.walls or 0) * 0.4)), type = "storm_the_stronghold", why = "You've surrounded this place, and now you're going in." }, { place = p.id, siege = { place = p.id, attack = true } })
    return true
  end
  --- Joins a siege that is going on here: "defend" or "attack".
  function F.join_siege(f, side)
    local p = F.place(f)
    local army = p and p.siege and f.world.parties[p.siege.by]
    if not army or army.kind == "you" or F.stops(f) then return false end
    local enemy = side == "defend" and army.faction or p.owner
    if side ~= "defend" then F.own_side(f, enemy) end
    F.meet_battle(f, { faction = enemy, points = side == "defend" and army.strength * 0.7 or p.troops * 0.9, type = side == "defend" and "relief" or "assault_the_line", why = side == "defend" and "The people here can't hold out much longer without you." or "Somebody else has started this siege, and could use your help.", think = -12 },
      { place = p.id, siege = { place = p.id, attack = side ~= "defend", helps = side == "defend" and p.owner or army.faction } })
    return true
  end
  function F.siege_fought(f, s, won)
    local w, p = f.world, f.world.places[s.place]
    if p.gone then return end
    if s.hold then                                      -- a place of yours was stormed while you were there
      local army = p.siege and w.parties[p.siege.by]
      if won then
        if army then F.map.remove(w, army) end
      elseif army then F.map.storm(w, p) end
    elseif s.helps then
      local army = p.siege and w.parties[p.siege.by]
      if won then
        F.effect(f, { think = { [s.helps] = 15, [s.attack and F.head(f, s.helps) or F.ruler(f, s.place) or s.helps] = 25 }, fame = 12 })
        if not s.attack then F.think(f, s.place, 30) if army then army.strength = army.strength * 0.4 F.map.lift(w, p) F.map.go(w, army, { place = army.home or s.place }) end
        elseif army then F.map.take(w, s.place, army.faction, army.strength * 0.5) F.map.remove(w, army) end
      end
    elseif s.attack then
      f.siege = nil
      if won then
        local faction = f.oath and f.oath.faction
        F.fame(f, 45)
        f.flags.shelled = f.turn
        if faction then
          F.map.take(w, s.place, faction, 60)
          F.open_debate(f, "land", s.place)
        else F.own_place(f, s.place, 60) end
      elseif p.siege and p.siege.by == f.party then F.map.lift(w, p) end
    end
  end
  --- An army is about to storm a place: when it's yours and you're there, it's your battle.
  function F.assaulted(f, place, army)
    if army.kind == "you" then return true end
    if not f.holds[place.id] or not f.here or f.here.place ~= place.id or F.stops(f) then return false end
    F.meet_battle(f, { faction = army.faction, points = army.strength, type = "siege", why = "They've starved this place long enough, and now they're coming in." }, { place = place.id, siege = { place = place.id, hold = true } })
    return true
  end
  function F.was_taken(f, id, from, to)
    if not f then return end
    f.war.rulers[id] = nil
    if f.holds[id] and to ~= "yours" and to ~= f.holds[id].fief then F.lose_hold(f, id) end
    if f.backs and from == f.backs.faction then f.backs.wins = f.backs.wins + 1 end
    if f.siege and f.siege.place == id then f.siege = nil end
    if f.oath and to == f.oath.faction and not f.debate and not (f.here and f.here.place == id) then F.open_debate(f, "land", id) end
  end
  function F.was_beaten(f, p, by)
    if not f then return end
    if p.kind == "convoy" and p.job then F.job_party_lost(f, p) end
    if by and by.kind == "you" and p.kind == "army" and f.backs and p.faction == f.backs.faction then f.backs.wins = f.backs.wins + 1 end
    if p.kind == "swarm" then f.war.eats, f.war.party = f.war.eats + 25, nil end
  end
  function F.arrived(f, p, place)
    if p.kind == "you" then F.arrive_at(f, place) return end
    if p.kind == "refugees" then
      local to = f.world.places[place]
      to.people = to.people + (p.people or 0)
      for good, n in pairs(to.eats) do if F.GOODS[good].food or good == "water" or good == "medicine" then to.eats[good] = n * 1.12 end end
      f.world.parties[p.id] = nil
    elseif p.kind == "convoy" then F.job_party_there(f, p) f.world.parties[p.id] = nil end
  end

  -- A faction of your own. ----------------------------------------------------------------------------------------------
  --- A legal claim to rule makes others take you seriously.
  function F.claim(f, n, why)
    f.claims = f.claims or {}
    for _, c in ipairs(f.claims) do if c.why == why then return end end
    f.claims[#f.claims + 1] = { n = n, why = why }
  end
  function F.right_to_rule(f)
    local n = f.fame * 0.03 + math.max(0, f.honour) * 0.1
    for _, c in ipairs(f.claims or {}) do n = n + c.n end
    return math.min(100, n)
  end
  --- What else gives you a claim: a clerk's stamp at Tolliver's Knot, or a head of a faction who thinks a lot of you.
  function F.ask_claim(f)
    local leader = head_here(f)
    if not leader then return false end
    if f.here.place == "tollivers_knot" and f.money >= 800 then F.pay(f, -800, "A claim") F.claim(f, 20, "The referee's ruling") return true end
    if leader == F.head(f, F.place(f).owner) and (f.opinion[leader] or 0) >= 60 then F.claim(f, 25, F.leader_name(leader) .. "'s word") return true end
    return false
  end
  --- You're nobody's any more. It takes a place of your own.
  function F.declare(f, name)
    if f.realm then return false end
    local own
    for id, h in pairs(f.holds) do if not own or id < own then own = id end h.keep = true end
    if not own then return false, "You need a place of your own first." end
    local w, right, was = f.world, F.right_to_rule(f), f.oath
    f.realm, f.oath, f.contract = { name = name or "your faction", since = f.turn }, nil, nil
    if not w.factions.yours then F.map.add_faction(w, "yours", { troops = 0, strongest = F.FACTIONS.yours.strongest }) end
    w.factions.yours.troops = 120
    for _, id in ipairs(C.sorted(f.holds)) do
      local h = f.holds[id]
      h.fief, h.keep = nil, nil
      if w.places[id].owner ~= "yours" then F.map.take(w, id, "yours") f.holds[id] = f.holds[id] or h end
    end
    for _, id in ipairs(C.sorted(w.factions)) do
      if id ~= "yours" and F.FACTIONS[id].wars ~= false then
        F.map.like(w, id, "yours", right - 55 + (f.opinion[id] or 0) * 0.5)
        if was and was.faction == id then F.map.war(w, "yours", id) F.think(f, id, -50) end
      end
    end
    F.fame(f, 60)
    F.say(f, "You answer to nobody now.")
    return true
  end
  --- Helps somebody who thinks that he should be in charge. It takes three victories over his faction, or a place of theirs.
  function F.back(f, leader)
    local l = F.LEADERS[leader]
    if not l or f.backs or l[2] == "free" or leader == F.head(f, l[2]) or f.war.gone[leader] or (f.opinion[leader] or 0) < 30 then return false end
    f.backs = { leader = leader, faction = l[2], wins = 0 }
    F.think(f, leader, 20)
    F.think(f, F.head(f, l[2]), -45)
    return true
  end
  local function backs_day(f)
    local b = f.backs
    if not b then return end
    if f.war.gone[b.leader] or not F.map.alive(f.world, b.faction) then f.backs = nil return end
    if b.wins >= 3 then
      f.backs, f.war.heads[b.faction] = nil, b.leader
      F.think(f, b.leader, 60)
      F.think(f, b.faction, 40)
      f.realm = f.realm
      if not f.oath and not f.realm then f.oath = { faction = b.faction, to = b.leader, since = f.turn, next = f.turn + 40, hand = true } end
      F.fame(f, 60)
      F.say(f, "{name} is in charge now, and you're his right hand.", { name = F.leader_name(b.leader) })
    end
  end
  F.RUN.backs_win = function(f) if f.backs then f.backs.wins = f.backs.wins + 1 end end
  --- A fight for the one you back: his faction's troops, where you are.
  function F.rise(f)
    if not f.backs or not f.here or F.place(f).owner ~= f.backs.faction or (f.war.rose or 0) > f.turn then return false end
    f.war.rose = f.turn + 8
    F.meet_battle(f, { faction = f.backs.faction, points = math.max(120, F.place(f).troops * 0.6), type = "street_by_street", why = F.leader_name(f.backs.leader) .. " says that he should be in charge, and you're here to say it louder.", think = -4, win = { run = "backs_win", fame = 10 } }, { place = f.here.place })
    return true
  end

  -- A day. --------------------------------------------------------------------------------------------------------------
  function F.place_changes(f, id, e)
    local p = id and f.world.places[id]
    if not p or p.gone then return end
    if e.rich then p.rich = C.clamp(p.rich + e.rich, 0.2, 2) end
    if e.troops then p.troops = math.max(0, p.troops + e.troops) end
    if e.people then p.people = math.max(0.1, p.people * (1 + e.people)) end
    for _, g in ipairs(C.sorted(e.stock or {})) do p.stock[g] = math.max(0, (p.stock[g] or 0) + e.stock[g] * math.max(1, p.eats[g] or 0)) if F.GOODS[g].food and e.stock[g] > 0 then p.hungry = 0 end end
  end
  function F.war_day(f)
    local w = f.world
    if f.turn == F.INVASION then invasion(f) end
    if f.turn == F.ORE_SHIP and f.flags.captain ~= "warned" then F.say(f, "An ore ship has docked at Vesper and says that Lament is calling for help. Nobody lives on Lament.") end
    swarm_day(f)
    -- The army of a leader you've locked up doesn't march.
    for _, p in ipairs(f.prisoners) do
      local fac = p.leader and w.factions[F.LEADERS[p.leader][2]]
      if fac then fac.troops = math.min(fac.troops, fac.most * 0.4) end
    end
    if f.contract then
      local c = f.contract
      if (f.fought or 0) >= c.last then c.last = math.max(c.last, f.fought or 0) end
      if f.turn % 7 == 0 then F.pay(f, c.pay, "Your contract") end
      if f.turn >= c.til or not F.map.alive(w, c.faction) then end_contract(f, true)
      elseif f.turn - c.last > PATIENCE then end_contract(f, false) end
    end
    if f.oath and f.oath.hand and f.turn % 7 == 0 then F.pay(f, 180, "The right hand") end
    oath_day(f)
    if f.here and not f.here.out then answer_call(f) end
    backs_day(f)
    if f.debate and f.debate.til <= f.turn then
      f.war.talk[f.debate.two] = (f.war.talk[f.debate.two] or 0) - 10
      if f.debate.place then f.war.rulers[f.debate.place] = f.debate.one end
      f.debate = nil
    end
    -- A siege of yours: it feeds nobody, and you have to stay.
    if f.siege and (not f.here or f.here.place ~= f.siege.place) then F.end_siege(f) end
    -- Your lord wants the tithe now and then, and a hideout breeds more pirates than it should.
    for id, til in pairs(f.banned) do if til <= f.turn then f.banned[id] = nil end end
    for _, id in ipairs({ "vesper", "calder", "hollin", "navy" }) do
      -- Little by little they forget the small things, good and bad.
      if (f.opinion[id] or 0) ~= 0 and f.turn % 10 == 0 then f.opinion[id] = f.opinion[id] * 0.98 end
    end
  end
end
