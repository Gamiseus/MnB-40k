-- Events between battles: which one comes up, what you may choose, and what happens later because of it.
--
-- c.event = { id, text, about, choices = { { id, name, text } }, x = what it is about, last = what you chose the time before }.
local W = MnB40k

local CHANCE = { { 40, 0.6 }, { 80, 0.45 }, { 160, 0.35 } }   -- of an event in a turn, by the length of the campaign
local ENDLESS = 0.3

return function(C)
  local TEXTS = W.data("events")
  local rules = require("mud_and_blood_40000/campaign/event_rules")
  if jit then jit.off(rules, true) end
  rules(C)
  local ids = C.sorted(C.EVENTS)
  table.sort(ids, function(a, b) return (TEXTS[a] and TEXTS[a].nr or 99) < (TEXTS[b] and TEXTS[b].nr or 99) end)

  --- So many turns from now, `part` of an event happens.
  function C.due(c, turns, event, part, x) c.due[#c.due + 1] = { turn = c.turn + turns, event = event, part = part, x = x or {} } end
  function C.come_due(c)
    local now = {}
    for i = #c.due, 1, -1 do if c.due[i].turn <= c.turn then table.insert(now, 1, table.remove(c.due, i)) end end
    for _, d in ipairs(now) do C.EVENTS[d.event].parts[d.part](c, d.x) end
    -- Promises that have been kept.
    for _, id in ipairs(C.sorted(c.promises)) do
      if C.holds(c, id) then
        c.promises[id] = nil
        C.join(c, "line", 8, { from = C.place_of(id) })
        C.say(c, "You promised to come back to {site}, and you did. Some of the people there have joined you.", { site = C.site_name(id) })
      end
    end
    if c.strike and C.chance(c, "events", 0.08) then
      c.strike = nil
      C.say(c, "The ship that owed you a strike from orbit has left.")
    end
  end
  function C.break_promises(c)
    for _, id in ipairs(C.sorted(c.promises)) do
      if c.promises[id] == c.act then
        c.promises[id] = nil
        c.places[C.place_of(id)].abandoned = true
        C.say(c, "You promised to come back to {site}, and you didn't. Nobody on {place} will help you again.", { site = C.site_name(id), place = C.place_name(C.place_of(id)) })
      end
    end
    if c.half_price_act == c.act then c.half_price, c.half_price_act = nil, nil end
    for _, p in ipairs(c.people) do if p.low_act == c.act then p.low, p.low_act = nil, nil end end
  end

  local function pose(c, rule, x)
    local design = TEXTS[rule.id] or {}
    local e = { id = rule.id, text = C.fill(rule.text or design.text, x), x = x, choices = {} }
    if rule.about then e.about = C.fill(rule.about, x) end
    e.last = c.seen[rule.id] and c.seen[rule.id].choice
    for i, choice in ipairs(rule.choices) do
      if not choice.when or choice.when(c, x) then
        e.choices[#e.choices + 1] = { id = choice.id, name = C.fill(choice.name, x), text = C.fill(design.choices and design.choices[i] or choice.text or "", x) }
      end
    end
    c.event = e
  end

  local function possible(c)
    local out, own = {}, C.own(c)
    for _, id in ipairs(ids) do
      local rule, text, seen = C.EVENTS[id], TEXTS[id], c.seen[id]
      if text and (not text.army or text.army == c.sides.you.army) and not (rule.talks and own.talks == false)
        and (not seen or (rule.again and c.turn - seen.turn >= rule.again)) then
        local x = rule.when(c)
        if x then out[#out + 1] = { rule = rule, x = x, weight = (seen and 1 or 3) * (rule.rare and 5 or 1) } end
      end
    end
    return out
  end
  --- The event of a turn, if there is one: first what follows from something you did, then one that has a cause.
  function C.draw_event(c)
    c.event = nil
    if c.over then return end
    if c.asking then
      local a = c.asking
      c.asking = nil
      pose(c, C.EVENTS[a.id], a.x)
      return
    end
    local rival, x = C.rival_question(c)
    if rival then
      c.event = { id = "rival", rival = rival, text = C.fill(C.RIVAL_RULES[rival].ask.text, x), choices = {}, x = { id = x.id, name = x.name } }
      for i, choice in ipairs(C.RIVAL_RULES[rival].ask.choices) do c.event.choices[i] = { id = choice.id, name = C.fill(choice.name, x), text = C.fill(choice.text, x) } end
      return
    end
    local old = c.old_boss and C.person(c, c.old_boss)
    local boss = C.leader(c)
    if old and boss and old.state == "fit" and old.id ~= boss.id then
      c.old_boss = nil
      pose(c, C.EVENTS.the_old_boss_is_back, { id = old.id, name = old.name, other = boss.name })
      return
    end
    if c.coming then
      local coming = c.coming
      c.coming = nil
      local again = C.EVENTS[coming].when(c)
      if again then
        pose(c, C.EVENTS[coming], again)
        return
      end
    end
    if C.must(c) then return end
    local chance = ENDLESS
    for i = #CHANCE, 1, -1 do if c.length and c.length <= CHANCE[i][1] then chance = CHANCE[i][2] end end
    if not C.chance(c, "events", chance) then return end
    local list = possible(c)
    if #list == 0 then return end
    local e = C.weighted(c, "events", list)
    local friend = c.trusts and C.person(c, c.trusts)
    if e.rule.bad and friend then
      c.coming, c.trusts = e.rule.id, nil
      C.say(c, "{name} trusts you, and warns you that something is about to go wrong: {text}", { name = friend.name, text = TEXTS[e.rule.id].text:match("^.-%.") })
      return
    end
    pose(c, e.rule, e.x)
  end

  --- Does what you chose. false when there is no such choice.
  function C.choose(c, id)
    local e = c.event
    local offered = false
    for _, choice in ipairs(e.choices) do offered = offered or choice.id == id end
    if not offered then return false end
    local rule = e.rival and C.RIVAL_RULES[e.rival].ask or C.EVENTS[e.id]
    local last = c.seen[e.id] and c.seen[e.id].choice
    c.event = nil
    if not e.rival then c.seen[e.id] = { turn = c.turn, choice = id, n = (c.seen[e.id] and c.seen[e.id].n or 0) + 1 } end
    for _, choice in ipairs(rule.choices) do
      if choice.id == id then
        C.effect(c, choice.now, { why = "What you decided" })
        if e.rival then
          local p = e.x.id and C.person(c, e.x.id)
          choice.run(c, p, c.rivals[e.rival])
        elseif choice.run then choice.run(c, e.x, last) end
      end
    end
    return true
  end

  --- One of the turn's offers can't be reached any more, because of what you decided.
  function C.out_of_reach(c, site)
    for i, o in ipairs(c.offers) do if o.site == site and o.kind == "relief" then table.remove(c.offers, i) return end end
  end
  --- An offer that an event has just made joins this turn's.
  function C.offer_extra_now(c)
    local x = c.extra[#c.extra]
    local rest = table.remove(c.offers)
    -- It takes the place of an attack when there is no room.
    if #c.offers >= 5 then
      for i = #c.offers, 1, -1 do if c.offers[i].kind == "attack" then table.remove(c.offers, i) break end end
      for i, o in ipairs(c.offers) do o.nr, o.id = i, c.turn .. "." .. i end
    end
    C.show_extra(c, x)
    if rest then
      rest.nr = #c.offers + 1
      rest.id = c.turn .. "." .. rest.nr
      c.offers[rest.nr] = rest
    end
  end

  --- Calls for the strike that the Navy owes you, or for a favour from command. For the next battle.
  function C.call_strike(c)
    if not c.strike then return false end
    c.strike = nil
    C.later(c, { id = "card", n = 1, card = "orbital_lance", text = "The Navy owes you a strike." }, { why = "A strike from orbit" })
    return true
  end
  function C.call_favour(c)
    if (c.favours or 0) < 1 then return false end
    c.favours = c.favours - 1
    C.later(c, { id = "card", n = 1, card = C.own(c).gets.favour, text = "Command owed you a favour." }, { why = "A favour" })
    return true
  end

  --- What a battle does to events that wait for one.
  function C.event_after(c, offer, result)
    for _, m in ipairs(offer.mods) do
      if m.id == "guest" and result.data and result.data.guest == "dead" then
        C.add(c, "standing", -1, "The inspector was killed")
        C.say(c, "{name} was killed in the battle, and command isn't pleased.", { name = m.name })
      end
    end
    local priest = c.tired_priest and C.person(c, c.tired_priest)
    if priest and (c.count.last_lost or 0) >= 8 then
      c.tired_priest = nil
      C.part_with(c, priest)
      C.say(c, "{name} has buried too many people, and has left you.", { name = priest.name })
    end
    if c.child and offer.kind == "hub" then
      c.child = nil
      C.later(c, { id = "morale", n = 0.8, act = true, text = "The child wasn't safe with you." }, { why = "The hub was attacked" })
      C.say(c, "The child was in the hub when it was attacked. Nobody talks about it.")
    end
  end
end
