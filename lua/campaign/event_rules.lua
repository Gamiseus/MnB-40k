-- The cause and the effects of every event, by the event's id. Its words are in data/events.lua.
--
--   when(c)      what it is about, a plain table, or nil when it has no cause now. It is saved with the event
--   talks        true: only for an army that talks and trades
--   about        a line that says who or where it is, "{name}" and so on from the table above
--   again        turns until it can come up again. Without it, once in a campaign
--   rare         its cause is, so it goes before others when it is there
--   bad          somebody who trusts you warns you about it a turn before
--   choices      in the order of the design's: { id, name (the button), text (when the design has none for it), now = an effect,
--                run(c, x, last) for the rest. last is what you chose the time before }
--   parts        what happens later, by name: C.due(c, turns, event, part, x) calls parts[part](c, x)
local W = MnB40k

return function(C)
  local function roll(c, n) return C.roll(c, "events", n) end
  local function chance(c, share) return C.chance(c, "events", share) end
  local function pick(c, list) return C.pick(c, "events", list) end
  local function talks(c, side) return side ~= nil and C.side(c, side).talks ~= false end
  -- Somebody of the roster as an event is about him.
  local function someone(c, test)
    local p = pick(c, C.those(c, function(q) return C.is_fit(c, q) and not q.vehicle and not q.n and not q.character and q.id ~= c.leader and (not test or test(q)) end))
    return p and { id = p.id, name = p.name }
  end
  local function brood(c, test)
    local p = pick(c, C.those(c, function(q) return C.is_fit(c, q) and q.n and (not test or test(q)) end))
    return p and { id = p.id, name = p.name }
  end
  local function with_unit(c, unit) return unit and someone(c, function(p) return p.unit == unit end) end
  local function person(c, x) return C.person(c, x.id) end
  local function later(c, mod, why) C.later(c, mod, { why = why }) end
  local function site(c, id) return { site = id, name = C.site_name(id), place = C.place_name(C.place_of(id)) } end
  local gone = C.part_with
  local MOB = 12                           -- how many a mob is that leaves
  local function new_leader(c, p)
    local old = C.leader(c)
    if old then
      C.wound(c, old, 2)
      c.old_boss = old.id
    end
    c.leader = p.id
    C.say(c, "{name} leads you now.", { name = p.name })
  end
  local function some_site(c, test)
    local out = {}
    for _, id in ipairs(C.sites) do
      if c.sites[id] and C.is_open(c, C.place_of(id)) and test(c.sites[id], id) then out[#out + 1] = id end
    end
    return pick(c, out)
  end
  local function eater(c)
    for _, side in ipairs(C.enemies(c)) do if C.side(c, side).eats then return side end end
  end
  local function own_kind(c)
    for _, side in ipairs(C.enemies(c)) do if c.sides[side].army == c.sides.you.army then return side end end
  end

  local R = {}

  -- To anybody. -----------------------------------------------------------------------------------------------------------
  R.ship_calling_help_soldiers = {
    talks = true, about = "{name} knows the voice.",
    when = function(c) return #c.people > 15 and someone(c) end,
    choices = {
      { id = "send", name = "Send a group", run = function(c, x)
        local ids = { x.id }
        for _, p in ipairs(C.those(c, function(q) return C.is_fit(c, q) and not q.vehicle and not q.n and not q.character and q.id ~= c.leader and q.id ~= x.id end)) do
          if #ids < 5 then ids[#ids + 1] = p.id end
        end
        for _, id in ipairs(ids) do C.wound(c, C.person(c, id), 1, "away") end
        C.due(c, 2, "ship_calling_help_soldiers", "back", { ids = ids, name = x.name })
      end },
      { id = "ignore", name = "Ignore the call", run = function(c, x) person(c, x).low = c.turn + 99 person(c, x).low_act = c.act end },
    },
    parts = {
      back = function(c, x)
        if chance(c, 0.75) then
          C.join(c, "line", 3 + roll(c, 3))
          C.say(c, "The group you sent to the ship is back with {name}, and some of the crew have joined you.", x)
        else
          for _, id in ipairs(x.ids) do
            local p = C.person(c, id)
            if p then C.kill(c, p, "went to help a ship and never came back") end
          end
          C.say(c, "The group you sent to the ship never came back. {name} was with them.", x)
        end
      end,
    },
  }
  R.own_soldiers_stealing_supplies = {
    talks = true, about = "It's {name}.", when = function(c) return c.fought >= 4 and #c.stock + c.money / 40 >= 1 and someone(c) end,
    choices = {
      { id = "punish", name = "Punish him", run = function(c, x) person(c, x).low = c.turn + 3 end },
      { id = "trade", name = "Let him trade for you", run = function(c, x) c.trader = { id = x.id } end },
    },
  }
  R.people_place_hold_starving = {
    again = 12, bad = true, about = "It's {place}.",
    when = function(c)
      if c.unfed < 1 then return nil end
      for _, id in ipairs(C.held(c, "you")) do
        local place = C.place_of(id)
        if C.tagged(id, "people") and C.majority(c, place) == "you" then return { id = place, place = C.place_name(place) } end
      end
    end,
    talks = true,
    choices = {
      { id = "feed", name = "Feed them", text = "It costs you a turn's income.", run = function(c) c.no_income = c.turn + 1 end },
      { id = "refuse", name = "Let them starve", text = "The place gives you no bonus for three turns. The second time, its people start helping the enemy.", run = function(c, x)
        local p = c.places[x.id]
        p.barren, p.starved = c.turn + 3, (p.starved or 0) + 1
        if p.starved >= 2 then
          p.abandoned, c.they_know = true, c.turn + 6
          C.say(c, "The people on {place} have started to help the enemy.", x)
        end
      end },
    },
  }
  R.another_regiment_another_ork = {
    talks = true, about = "They want {name}.", when = function(c) return someone(c, function(p) return p.rank >= 3 end) end,
    choices = {
      { id = "let_go", name = "Let him go", run = function(c, x)
        gone(c, person(c, x))
        C.due(c, 5 + roll(c, 8), "another_regiment_another_ork", "warning", x)
      end },
      { id = "keep", name = "Keep him", run = function(c, x) person(c, x).sulks = 5 end },
    },
    parts = { warning = function(c, x)
      c.sees_until = c.turn + 3
      C.say(c, "{name}, who left you a while ago, has sent you a warning about the next attacks.", x)
    end },
  }
  R.enemies_about_fight_each = {
    again = 15, about = "{one} are going for {name} on {place}, and {two} hold it.",
    when = function(c)
      for _, p in ipairs(c.plans) do
        local owner = C.owner(c, p.site)
        if owner and owner ~= "you" and owner ~= p.side then
          local x = site(c, p.site)
          x.one, x.two = C.called(c, p.side), C.called(c, owner)
          return x
        end
      end
    end,
    choices = {
      { id = "stay_out", name = "Stay out of it", now = { both = -60 } },
      { id = "late", name = "Turn up late", run = function(c, x) C.due(c, 1, "enemies_about_fight_each", "after", x) end },
    },
    parts = { after = function(c, x)
      local owner = C.owner(c, x.site)
      if not owner or owner == "you" then return end
      C.extra_offer(c, {
        type = "assault_the_line", site = x.site, against = owner, points = C.round(C.battle_points(c) / 20) * 10, turns = 2, win = { take = true },
        why = "{enemy} have only just won the fight for {site}, and half of them are dead.", gain = "You take {site} from what's left of them.", leave = "They won't be this weak for long.",
      }, { why = "You turned up late" })
      C.say(c, "The fight for {name} is over, and the winner has half a force left.", x)
    end },
  }
  R.lot_soldiers_ill_because = {
    again = 14, bad = true, talks = true, when = function(c) return #C.those(c, function(p) return not p.vehicle end) >= 60 and {} end,
    choices = {
      { id = "rest", name = "Rest for a turn", text = "It takes a turn, and then everybody is well again.", now = { turns = 1, heal = 1 } },
      { id = "fight", name = "Fight anyway", text = "Everybody starts the next battle with three quarters of their health.", now = { later = { { id = "health", n = 0.75, text = "A lot of them are ill." } } } },
    },
  }
  R.find_crate_nobody_will = {
    talks = true, when = function(c) return c.last_win == c.turn - 1 and {} end,
    choices = {
      { id = "open", name = "Open it", text = "You get a weapon from another army. One time in three its owners turn up in your next battle.", run = function(c)
        C.find_kit(c, "foreign", "A crate")
        if chance(c, 1 / 3) then later(c, { id = "waves", n = 1, side = "axis", text = "The owners of the crate have come to get it back." }, "The crate you opened") end
      end },
      { id = "leave", name = "Leave it alone", text = "Nothing happens.", run = function() end },
    },
  }
  R.rival_enemy_commander_keep = {
    talks = true, again = 20, about = "It's from {name}.",
    when = function(c)
      local id = C.rival(c)
      local r = id and c.rivals[id]
      if not r or r.state ~= "about" or not talks(c, r.side) then return nil end
      return { id = id, side = r.side, name = W.data("commanders")[id].name }
    end,
    choices = {
      { id = "answer", name = "Answer it", run = function(c, x)
        local true_one
        for _, p in ipairs(c.next_plans or {}) do if p.side == x.side then true_one = p.site end end
        local told = chance(c, 0.5) and true_one or some_site(c, function(s) return s.owner == "you" end) or true_one
        if told then
          c.tip = { site = told, turn = c.turn + 1, from = x.id }
          C.say(c, "{name} says that he'll attack {site} next.", { name = x.name, site = C.site_name(told) })
        end
      end },
      { id = "trace", name = "Find out where it came from", run = function(c, x)
        local held = C.held(c, x.side)
        local at = pick(c, held)
        if at then
          C.extra_offer(c, { type = "decapitation", site = at, against = x.side, commander = x.id, turns = 2, why = "{commander} sent his message from {site}. He doesn't know that you know.", gain = "You can get {commander} himself.", leave = "He'll be somewhere else in two turns." }, { why = "A message from your rival" })
        end
      end },
    },
  }
  R.soldiers_havent_got_since = {
    talks = true, about = "They're {name} and {other}.",
    when = function(c)
      local x = someone(c, function(p) return p.left_at ~= nil end)
      local y = x and someone(c, function(p) return p.id ~= x.id and p.battles >= 1 end)
      if y then x.other_id, x.other = y.id, y.name end
      return y and x
    end,
    choices = {
      { id = "split", name = "Split them up", run = function(c, x)
        local p, other = person(c, x), C.person(c, x.other_id)
        c.group = c.group + 1
        p.group = c.group
        if p.friend == other.id then p.friend, other.friend = nil, nil end
      end },
      { id = "keep", name = "Keep them together", run = function(c, x)
        C.person(c, x.other_id).group = person(c, x).group
        x.fought = c.fought + 3
        C.due(c, 3, "soldiers_havent_got_since", "after", x)
      end },
    },
    parts = { after = function(c, x)
      local p, other = person(c, x), C.person(c, x.other_id)
      if not p or not other then return end
      if c.fought < x.fought then C.due(c, 1, "soldiers_havent_got_since", "after", x) return end
      if chance(c, 0.5) then
        p.friend, other.friend, p.together, other.together = other.id, p.id, 8, 8
        C.trait(c, p, "old_friends")
        C.trait(c, other, "old_friends")
        C.say(c, "{name} and {other} are friends now.", x)
      else
        gone(c, p)
        C.say(c, "{name} couldn't stand {other} any longer and has left you.", x)
      end
    end },
  }
  R.going_lose_site_soon = {
    again = 10, about = "It's {name} on {place}.",
    when = function(c)
      for _, p in ipairs(c.plans) do
        local s = c.sites[p.site]
        if s.owner == "you" and not s.fortified and not s.rigged and p.points > C.garrison(c, p.site) * 1.2 then return site(c, p.site) end
      end
    end,
    choices = {
      { id = "fortify", name = "Fortify it", run = function(c, x) c.sites[x.site].fortified, c.sites[x.site].garrison = true, c.sites[x.site].garrison + 50 end },
      { id = "rig", name = "Rig it with explosives", run = function(c, x) c.sites[x.site].rigged = true end },
    },
  }
  R.soldier_army_own_kind = {
    talks = true, when = function(c) return own_kind(c) and c.fought >= 2 and {} end,
    choices = {
      { id = "take", name = "Take him", text = "You see the enemy's targets a turn earlier. One time in four he's a spy, and they see yours.", run = function(c)
        C.join(c, "line", 1, { rank = 2 })
        if chance(c, 0.75) then c.sees_until = c.turn + 10 else c.they_know = c.turn + 10 end
      end },
      { id = "refuse", name = "Send him away", text = "Nothing happens.", run = function() end },
    },
  }
  R.pass_wreckage_battle_werent = {
    talks = true, again = 25, about = "It was at {name} on {place}.",
    when = function(c)
      local id = some_site(c, function(s) return s.fought and s.fought[1] ~= "you" and s.fought[2] and s.fought[2] ~= "you" and (s.last or -9) >= c.turn - 2 end)
      if not id then return nil end
      local x, s = site(c, id), c.sites[id]
      x.loser = C.called(c, s.owner == s.fought[1] and s.fought[2] or s.fought[1])
      return x
    end,
    choices = {
      { id = "search", name = "Search it", text = "It takes a turn. You get a vehicle or a heavy weapon, and find out who lost there.", run = function(c, x)
        if chance(c, 0.5) then C.join(c, "wreck", 1, { damaged = true }) else C.join(c, "heavy", 1) end
        C.say(c, "It was {loser} who lost at {name}.", x)
        C.effect(c, { turns = 1 })
      end },
      { id = "pass", name = "Go on", text = "Nothing happens.", run = function() end },
    },
  }
  R.soldiers_want_stop_bury = {
    talks = true, again = 10, when = function(c) return (c.count.last_lost or 0) >= 4 and c.fought > 0 and not c.buried and {} end,
    choices = {
      { id = "bury", name = "Bury the dead", text = "It takes a turn, and nobody loses morale for those deaths any more.", run = function(c)
        c.buried = true
        for _, p in ipairs(c.people) do p.grief = nil end
        C.effect(c, { turns = 1 })
      end },
      { id = "refuse", name = "Go on", text = "Everybody starts the next three battles with less morale.", now = { later = { { id = "morale", n = 0.9, battles = 3, text = "You didn't let them bury their dead." } } } },
    },
  }
  R.someone_offers_weapon_obviously = {
    talks = true, when = function(c) return c.fought >= 3 and next(C.own(c).kit) ~= nil and {} end,
    choices = {
      { id = "take", name = "Take it", text = "You can use it until its owner finds you.", run = function(c)
        local item = C.find_kit(c, "foreign", "A stolen weapon", true)
        C.due(c, 3 + roll(c, 5), "someone_offers_weapon_obviously", "owner", { item = item, name = W.data("kit").equipment[item].name })
      end },
      { id = "refuse", name = "Send him away", text = "Nothing happens.", run = function() end },
    },
    parts = { owner = function(c, x) c.asking = { id = "the_owner_has_come", x = x } end },
  }
  -- What the stolen weapon leads to. It never comes by itself.
  R.the_owner_has_come = {
    follows = true, text = "The owner of the stolen weapon has found you, and he hasn't come alone. He wants it back: {name}.",
    choices = {
      { id = "give", name = "Give it back", text = "You lose it, and that's the end of it.", run = function(c, x) C.lose_kit(c, x.item) end },
      { id = "pay", name = "Pay him", text = "It costs you 25, and you keep it.", when = function(c) return c.money >= 25 end, run = function(c) C.pay(c, -25, "A stolen weapon") end },
      { id = "fight", name = "Fight him", text = "He turns up in your next battle, and you keep it.", now = { later = { { id = "waves", n = 1, side = "axis", text = "The owner of the stolen weapon has come for it." } } } },
    },
  }
  R.local_guide_says_knows = {
    talks = true, again = 18, when = function(c)
      if #C.held(c, "you") < 1 then return nil end
      local burnt = some_site(c, function(s, id) return C.tagged(id, "people") and s.damage >= 2 and (s.yours or 0) > 0 end)
      return { trap = burnt ~= nil }
    end,
    choices = {
      { id = "follow", name = "Follow him", text = "You start the next battle behind the enemy, unless he has a reason to hate you.", run = function(c, x)
        if x.trap then
          later(c, { id = "start", n = "trap", text = "The guide's home was destroyed because of you. He has led you into a trap." }, "A local guide")
        else later(c, { id = "start", n = "behind", text = "A local guide has shown you a way around the enemy." }, "A local guide") end
      end },
      { id = "decline", name = "Take the usual way", text = "Nothing happens.", run = function() end },
    },
  }
  R.youve_found_good_place = {
    again = 20, about = "It's close to {name} on {place}.",
    when = function(c)
      local id = some_site(c, function(s, i) return s.owner and s.owner ~= "you" and C.beside(c, i, "you") > 0 end)
      return id and site(c, id)
    end,
    choices = {
      { id = "look", name = "Have a look", run = function(c, x)
        local side = eater(c)
        if side and chance(c, 0.5) then
          C.extra_offer(c, { type = "infestation", site = x.site, against = side, turns = 1, must = true, points = 300, win = { strength = -60, money = 10 }, loss = { gone = 4 }, left = { gone = 4 }, why = "The tapping in the walls near {site} was a nest.", gain = "Nobody taps on your walls any more.", leave = "They come out at night and take four of your people." }, { why = "The tapping in the walls" })
          C.say(c, "It was a nest, and now it's awake.")
        else
          C.later(c, { id = "start", n = "inside", site = x.site, text = "There's a tunnel into the site." }, { why = "The tapping in the walls" })
          C.say(c, "There's a tunnel behind the wall, and it leads into {name}.", x)
        end
      end },
      { id = "move_on", name = "Move on", now = { later = { { id = "morale", n = 0.85, text = "Nobody has slept." } } } },
    },
  }
  R.people_place_gave_asking = {
    talks = true, again = 15, about = "They're from {name} on {place}.",
    when = function(c)
      local id = some_site(c, function(s, i) return s.from == "you" and s.owner ~= "you" and C.tagged(i, "people") and not c.promises[i] and not c.places[C.place_of(i)].abandoned end)
      return id and site(c, id)
    end,
    choices = {
      { id = "promise", name = "Promise to come back", run = function(c, x) c.promises[x.site] = c.act end },
      { id = "refuse", name = "Tell them you aren't coming", run = function(c, x) C.join(c, "line", 3, { from = C.place_of(x.site) }) end },
    },
  }
  R.find_diary_belongs_soldiers = {
    talks = true, about = "It belongs to {name}.", when = function(c) return c.fought >= 4 and someone(c) end,
    choices = {
      { id = "read", name = "Read it", run = function(c, x)
        local list = {}
        for _, p in ipairs(C.those(c, function(q) return not q.vehicle and ((q.low or 0) > c.turn or (q.grief or 0) > c.turn or C.has(q.traits, "shaky") ~= nil) end)) do list[#list + 1] = p.name end
        c.breaking = list
        C.say(c, #list > 0 and "The diary says who is close to breaking down: " .. table.concat(list, ", ", 1, math.min(#list, 5)) .. "." or "By the diary, everybody is holding up better than you thought.")
      end },
      { id = "give_back", name = "Give it back unread", run = function(c, x) c.trusts = x.id end },
    },
  }
  R.map_date_sites_arent = {
    talks = true, again = 25, about = "It's the map of {place}.",
    when = function(c)
      local id = some_site(c, function(s, i) return s.owner ~= "you" and (s.yours or 0) == 0 and c.fought > 1 end)
      return id and { id = C.place_of(id), place = C.place_name(C.place_of(id)) }
    end,
    choices = {
      { id = "scout", name = "Spend a turn on scouting", text = "It takes a turn, and your map is right again.", now = { turns = 1 } },
      { id = "go_on", name = "Go with the old map", text = "In your next battle on that world, the briefing shows a different map from the one you fight on.", run = function(c, x)
        C.later(c, { id = "condition", n = "wrong_map", place = x.id, text = "Your map of this world is out of date." }, { why = "An old map" })
      end },
    },
  }
  R.sites_under_attack_only = {
    talks = true, rare = true, again = 12, bad = true, about = "They're {name} and {other}.",
    when = function(c)
      local mine = {}
      for _, p in ipairs(c.plans) do if C.holds(c, p.site) then mine[#mine + 1] = p.site end end
      if #mine < 2 then return nil end
      return { a = mine[1], b = mine[2], name = C.site_name(mine[1]), other = C.site_name(mine[2]) }
    end,
    choices = {
      { id = "first", name = "Keep the fuel for {name}", text = "{other} has to manage by itself.", run = function(c, x) C.out_of_reach(c, x.b) C.due(c, 1, "sites_under_attack_only", "after", { site = x.b, name = x.other }) end },
      { id = "second", name = "Keep the fuel for {other}", text = "{name} has to manage by itself.", run = function(c, x) C.out_of_reach(c, x.a) C.due(c, 1, "sites_under_attack_only", "after", { site = x.a, name = x.name }) end },
    },
    parts = { after = function(c, x)
      if C.holds(c, x.site) then
        c.sites[x.site].barren = c.turn + 3
        C.say(c, "The people at {name} held out without you, and they're angry. You get nothing from there for three turns.", x)
      end
    end },
  }
  R.voice_vox_repeats_something = {
    talks = true, when = function(c) return c.fought >= 3 and {} end,
    choices = {
      { id = "silence", name = "Stay off the vox", text = "You have no artillery or other support cards in the next battle.", now = { later = { { id = "no_cards", n = true, text = "You're staying off the vox." } } } },
      { id = "false_place", name = "Mention a false meeting place", text = "You can ambush whoever turns up there.", run = function(c)
        local id = some_site(c, function(s, i) return s.owner == "you" and C.map_for(c, i, "ambush") ~= nil end) or some_site(c, function(s, i) return C.map_for(c, i, "ambush") ~= nil end)
        C.extra_offer(c, { type = "ambush", site = id, turns = 1, points = 300, win = { weak = 1, strength = -80, money = 10 }, why = "You've mentioned {site} on the vox, and {enemy} are on their way there.", gain = "{enemy} lose whoever they sent, and can't attack next turn.", leave = "They find nobody there and stop listening." }, { why = "A false meeting place" })
      end },
    },
  }
  R.fighting_army_own_kind = {
    talks = true, about = "It's {name}.", when = function(c) return own_kind(c) and someone(c) end,
    choices = {
      { id = "let_him", name = "Let him send a message", run = function(c, x)
        if chance(c, 0.6) then C.later(c, { id = "mutinous", n = true, who = x.id, army = true, text = "He has written to his friend on the other side." }, { why = "A message", side = own_kind(c) }) end
      end },
      { id = "forbid", name = "Forbid it", run = function(c, x)
        if chance(c, 0.6) then C.later(c, { id = "mutinous", n = true, who = x.id, army = true, secret = true, text = "He sent a message anyway." }, { why = "A message you had forbidden", side = own_kind(c) }) end
      end },
    },
  }
  R.youve_held_all_sites = {
    talks = true, again = 10, when = function(c) return c.turn - (c.site_lost or 1) >= 3 and #C.held(c, "you") >= 3 and {} end,
    choices = {
      { id = "game", name = "Let them play a game", text = "Everybody's morale goes up.", now = { later = { { id = "morale", n = 1.1, text = "They've had a day to themselves." } } } },
      { id = "training", name = "Train the newest", text = "Your newest recruits get some experience.", now = { promote = 4 } },
      { id = "sleep", name = "Let them sleep", text = "The lightly wounded are well again.", now = { heal = 1 } },
    },
  }

  -- To the Astra Militarum. -----------------------------------------------------------------------------------------------
  R.new_orders_arrive_theyre = {
    again = 10, when = function(c) return c.fought >= 2 and not c.flags.outlaws and {} end,
    choices = {
      { id = "follow", name = "Follow them", now = { totals = { standing = 1 }, turns = 1 } },
      { id = "argue", name = "Argue", when = function(c) return (c.favours or 0) > 0 end, run = function(c) c.favours = c.favours - 1 end },
      { id = "never_arrived", name = "Say they never arrived", run = function(c)
        c.count.never_arrived = (c.count.never_arrived or 0) + 1
        if c.count.never_arrived >= 3 then
          C.add(c, "standing", -1, "Orders that never arrived")
          C.say(c, "Command has stopped believing that your orders get lost. It counts as a refusal.")
        end
      end },
    },
  }
  R.soldiers_ran_away_last = {
    again = 15, bad = true, about = "It's {name}.", when = function(c) return (c.count.last_lost or 0) >= 3 and someone(c, function(p) return not p.brave and p.rank <= 2 end) end,
    choices = {
      { id = "let_him", name = "Let the Commissar shoot him", run = function(c, x)
        C.kill(c, person(c, x), "was shot by a Commissar for running away")
        later(c, { id = "brave", n = true, battles = 3, text = "Everybody has seen what happens to somebody who runs." }, "The Commissar")
      end },
      { id = "step_in", name = "Step in", run = function(c, x) person(c, x).brave = true end },
    },
  }
  R.six_tanks_delivered_regiment = {
    when = function(c) return c.act >= 2 and {} end,
    choices = {
      { id = "report", name = "Report it", now = { totals = { standing = 1 } } },
      { id = "repaint", name = "Repaint them", run = function(c)
        local tank = C.join(c, "tank", 1)[1]
        c.spares = true
        C.due(c, 6 + roll(c, 6), "six_tanks_delivered_regiment", "counted", { id = tank and tank.id })
      end },
    },
    parts = { counted = function(c, x)
      local p = x.id and C.person(c, x.id)
      c.spares = nil
      if p then gone(c, p) end
      C.say(c, "Somebody from Command has come to count the six tanks. He took back what was left of them.")
    end },
  }
  R.get_box_medals_more = {
    when = function(c) return #c.dead >= 3 and {} end,
    choices = {
      { id = "living", name = "Give them to the living", now = { promote = 3 } },
      { id = "dead", name = "Give them to the dead", run = function(c)
        for _, p in ipairs(c.people) do p.grief = nil end
        later(c, { id = "morale", n = 1.1, battles = 2, text = "The dead have been given medals." }, "A box of medals")
      end },
    },
  }
  R.command_sent_400_recruits = {
    when = function(c) return c.count.lost >= 25 and {} end,
    choices = {
      { id = "all", name = "Take all of them", run = function(c)
        local unit = C.own(c).gets.conscript or "line"
        C.join(c, unit, 24)
        c.unlocked[unit], c.half_price, c.half_price_act = true, { unit }, c.act
        c.recruits = c.recruits + 20
      end },
      { id = "ten", name = "Pick the ten best", run = function(c)
        C.join(c, "line", 10, { rank = 2 })
        C.say(c, "Command has sent the other 390 straight into a battle somewhere else.")
        for _, side in ipairs(C.enemies(c)) do C.strengthen(c, side, -20) end
      end },
    },
  }
  R.regiments_priest_buried_too = {
    about = "It's {name}.", when = function(c) return #c.dead >= 15 and with_unit(c, "ministorum_priest") end,
    choices = {
      { id = "talk", name = "Talk to him", run = function(c, x)
        local p = person(c, x)
        p.faith, p.rank = 1.5, 4
        C.effect(c, { turns = 1 })
      end },
      { id = "busy", name = "Keep him busy", run = function(c, x) c.tired_priest = x.id end },
    },
  }
  R.munitorum_which_supplies_army = {
    again = 25, when = function(c) return c.fought >= 6 and {} end,
    choices = {
      { id = "pay", name = "Pay for them", text = "It costs you 25.", when = function(c) return c.money >= 25 end, run = function(c) C.pay(c, -25, "Boots") end },
      { id = "explain", name = "Explain yourself", text = "An inspector comes along to your next battle, and you have to keep him alive.", now = { later = { { id = "guest", n = true, unit = "leader", name = "The inspector", text = "An inspector from the Munitorum wants to see what happens to all the boots." } } } },
    },
  }
  R.regiment_next_stopped_answering = {
    again = 20, bad = true, when = function(c) return #C.held(c, "you") >= 2 and {} end,
    choices = {
      { id = "patrol", name = "Send a patrol", now = { sees = 4 } },
      { id = "cover", name = "Cover their part as well", now = { sites = 1, later = { { id = "start", n = "split", text = "Part of your force is holding the front of the regiment next to you." } } } },
    },
  }
  R.soldiers_won_valuable_piece = {
    about = "It's {name}.", when = function(c) return c.fought >= 3 and someone(c, function(p) return not p.kit end) end,
    choices = {
      { id = "keep", name = "Let him keep it", text = "He can use it.", run = function(c, x)
        C.find_kit(c, true, "A card game", nil, person(c, x))
        C.equip(c, #c.stock, x.id)
      end },
      { id = "give_back", name = "Make him give it back", text = "The section it came from joins you for one battle.", now = { later = { { id = "bring", unit = "line", n = 8, text = "A section has come to thank you." } } } },
    },
  }
  R.general_wants_visit_front = {
    again = 25, when = function(c) return c.fought >= 5 and {} end,
    choices = {
      { id = "quiet", name = "Show him a quiet part", now = { totals = { standing = 1 } } },
      { id = "fighting", name = "Show him the fighting", run = function(c)
        if chance(c, 0.35) then
          C.add(c, "standing", -1, "A general who died at the front")
          C.say(c, "The general was killed at the front, and Command wants to know why he was there.")
        else
          c.favours = (c.favours or 0) + 1
          C.effect(c, { money = 30, recruits = 6, say = "The general has survived the front, and sends you more supplies." }, { why = "A general's visit" })
        end
      end },
    },
  }
  R.mail_arrived_soldiers_dead = {
    again = 25, when = function(c) return #c.dead >= 5 and {} end,
    choices = {
      { id = "read", name = "Read the letters out", text = "Everybody loses some morale now and fights harder in the next battle.", now = { later = { { id = "morale", n = 0.95, text = "They've heard the letters." }, { id = "damage", n = 1.1, text = "They've heard the letters." } } } },
      { id = "send_back", name = "Send them back with a note", text = "It takes your officers a whole evening, and you have no briefing for the next battle.", run = function(c) c.no_plan = c.turn + 1 later(c, { id = "condition", n = "no_briefing", text = "Your officers spent the evening writing letters." }, "The mail") end },
    },
  }
  R.child_stowed_away_ship = {
    when = function(c) return c.fought >= 4 and {} end,
    choices = {
      { id = "keep", name = "Keep her", run = function(c) c.child = true end },
      { id = "family", name = "Find a family for her", now = { turns = 1, supplied = true, money = 15 } },
    },
  }
  R.navy_owes_strike_orbit = {
    when = function(c) return (c.sites.the_long_deck and (c.sites.the_long_deck.yours or 0) + (c.sites.the_spine.yours or 0) + (c.sites.clamps_one_and_two.yours or 0) + (c.sites.fuel_ring.yours or 0) or 0) > 0 and {} end,
    choices = {
      { id = "now", name = "Use it in the next battle", text = "A strike from orbit in your next battle.", now = { later = { { id = "card", n = 1, card = "orbital_lance", text = "The Navy owes you a strike." } } } },
      { id = "save", name = "Save it", text = "You can call for it before any battle, unless the ship has left by then.", run = function(c) c.strike = true end },
    },
  }

  -- To the Orks. ----------------------------------------------------------------------------------------------------------
  R.boss_asleep_after_big = {
    again = 25, about = "The one with the axe is {name}.",
    when = function(c)
      local boss = C.leader(c)
      return boss and boss.state == "fit" and someone(c, function(p) return p.rank >= 2 end)
    end,
    choices = {
      { id = "shout", name = "Shout", run = function(c, x)
        if chance(c, 0.5) then
          C.wound(c, person(c, x), 2)
          C.say(c, "The boss woke up, fought {name} and won.", x)
        else new_leader(c, person(c, x)) end
      end },
      { id = "quiet", name = "Keep quiet", run = function(c, x)
        if chance(c, 0.8) then
          new_leader(c, person(c, x))
          later(c, { id = "obeys", n = true, text = "The new boss knows that you helped him." }, "A new boss")
        else C.say(c, "The boss woke up by himself, and {name} said that he had only been looking for a place to put his axe.", x) end
      end },
    },
  }
  R.meks_each_built_half = {
    again = 30, when = function(c) return #C.those(c, function(p) return p.unit == C.own(c).gets.engineer end) >= 1 and c.fought >= 4 and {} end,
    choices = {
      { id = "join_up", name = "Make them join it up", now = { later = { { id = "bring", unit = "machine", n = 1, battles = 3, text = "Two halves of a machine that don't quite fit." } } } },
      { id = "keep", name = "Let each keep his half", run = function(c)
        for _, p in ipairs(c.people) do if p.vehicle and p.state == "wounded" then p.back = c.turn end end
        later(c, { id = "vehicle_speed", n = 1.05, battles = 3, text = "Your Meks are happy, and it shows in their work." }, "Two happy Meks")
      end },
    },
  }
  R.boyz_found_lot_red = {
    when = function(c) return #C.those(c, function(p) return p.vehicle end) >= 1 and {} end,
    choices = {
      { id = "leave", name = "Leave it", text = "Your vehicles go faster, and the enemy sees them from further away.", now = { later = { { id = "vehicle_speed", n = 1.15, act = true, text = "They're red." }, { id = "detected", n = 1.3, act = true, vehicles = true, text = "They're red." } } } },
      { id = "scrub", name = "Make him scrub it off", text = "The Boyz sulk, and have less morale for one battle.", now = { later = { { id = "morale", n = 0.9, text = "They're sulking about the paint." } } } },
    },
  }
  R.boyz_says_bigger_fight = {
    again = 20, when = function(c) return #C.enemies(c) >= 1 and {} end,
    choices = {
      { id = "look", name = "Go and look", text = "It takes a turn. Half of the time he's right, and you can join in on either side.", run = function(c)
        if chance(c, 0.5) then
          local at = some_site(c, function(s, i) return s.owner ~= nil and C.place_of(i) ~= c.last_place end) or some_site(c, function(s) return s.owner ~= nil end)
          for _, side in ipairs(C.enemies(c)) do
            C.extra_offer(c, { type = "meeting_engagement", site = at, against = side, turns = 3, win = { totals = { noise = 1 }, money = 25 }, why = "There really is a bigger fight at {site}. You could join in against {enemy}.", gain = "A proper fight, and whatever is lying around afterwards.", leave = "It'll be over soon." }, { why = "A bigger fight" })
          end
        else C.say(c, "There was nobody there. The Boy says it must have moved.") end
        C.effect(c, { turns = 1 })
      end },
      { id = "thump", name = "Thump him", text = "Everybody enjoys watching it, and their itch drops.", now = { later = { { id = "itch", n = 0.6, battles = 2, text = "They've had a good laugh." } } } },
    },
  }
  R.boyz_eaten_too_many = {
    when = function(c) return #C.those(c, function(p) return p.unit == C.own(c).gets.small end) >= 3 and {} end,
    choices = {
      { id = "listen", name = "Listen to them", run = function(c) later(c, { id = "unit_morale", n = 1.4, unit = C.own(c).gets.small, always = true, text = "They have helmets now." }, "The committee") end },
      { id = "eat", name = "Eat the chairman", run = function(c) later(c, { id = "unit_morale", n = 0.7, unit = C.own(c).gets.small, always = true, text = "They remember their chairman." }, "The committee") end },
    },
  }
  R.trader_wants_loot_map = {
    again = 18, about = "It's a map of {place}.",
    when = function(c)
      local o = pick(c, c.offers)
      return o and o.kind == "attack" and { id = o.place, place = C.place_name(o.place) }
    end,
    choices = {
      { id = "pay", name = "Pay him", when = function(c) return c.money >= 15 end, run = function(c, x)
        C.pay(c, -15, "A map")
        C.later(c, { id = "spoils", n = true, place = x.id, text = "The best things are marked on your map." }, { why = "A trader's map" })
      end },
      { id = "take", name = "Just take the map", run = function(c, x)
        C.later(c, { id = "spoils", n = true, place = x.id, text = "The best things are marked on your map." }, { why = "A trader's map" })
        local mine = some_site(c, function(s) return s.owner == "you" end)
        if mine then
          C.effect(c, { hold = -25 }, { site = mine })
          C.say(c, "The trader has told the enemy where your mob at {site} is camped.", { site = C.site_name(mine) })
        end
        c.they_know = c.turn + 2
      end },
    },
  }
  R.squigs_biting_animals_orks = {
    again = 25, when = function(c) return (C.is_hungry(c) or C.holds(c, "squig_town") or c.fought >= 8) and {} end,
    choices = {
      { id = "catch", name = "Catch them", text = "It takes a turn.", now = { turns = 1 } },
      { id = "loose", name = "Call it training", text = "Everyone gets a little experience, and three Boyz get bitten badly enough to miss a battle.", run = function(c)
        for _, p in ipairs(C.those(c, function(q) return C.is_fit(c, q) and not q.vehicle and not q.n end)) do C.learn(c, p, 1) end
        for _ = 1, 3 do
          local x = someone(c)
          if x then C.wound(c, person(c, x), 1) end
        end
      end },
    },
  }
  R.boyz_found_barrel_very = {
    again = 25, when = function(c) return c.last_win == c.turn - 1 and {} end,
    choices = {
      { id = "drink", name = "Drink it before the battle", text = "Nobody can be pinned in the next battle, and nobody can shoot straight.", now = { later = { { id = "unpinned", n = true, text = "They've had a barrel of very old beer." }, { id = "aim", n = 0.75, text = "They've had a barrel of very old beer." } } } },
      { id = "save", name = "Save it for afterwards", text = "The wounded of the next battle recover a battle sooner.", run = function(c) c.beer = true end },
    },
  }
  R.weirdboy_ork_psychic_powers = {
    again = 20, about = "It's {name}.", when = function(c) return with_unit(c, "weirdboy") end,
    choices = {
      { id = "prepare", name = "Get ready for it", text = "It takes a turn.", now = { turns = 1, later = { { id = "cover", n = 1.2, text = "You're ready for something terrible." } } } },
      { id = "ignore", name = "Ignore him", text = "Two times out of three nothing happens.", run = function(c)
        if chance(c, 1 / 3) then later(c, { id = "army_share", n = 1.4, side = "axis", text = "This is what the Weirdboy meant." }, "Something terrible") end
      end },
    },
  }
  R.mobs_hasnt_decent_fight = {
    again = 15, when = function(c) return (c.totals.mobs or 0) >= 2 and {} end,
    choices = {
      { id = "fight", name = "Fight them over it", run = function(c)
        if chance(c, 0.6) then
          C.join(c, "line", 5)
          C.effect(c, { totals = { noise = 1 }, say = "You won, and the mob does what you say again." }, { why = "A fight at the camp" })
        else C.effect(c, { totals = { mobs = -1 }, gone = MOB, say = "You lost, and some of your own Boyz went with them." }, { why = "a fight at the camp" }) end
      end },
      { id = "let_go", name = "Let them go", run = function(c)
        C.effect(c, { totals = { mobs = -1 } }, { why = "A mob that left" })
        local left = 0
        for _, p in ipairs(C.those(c, function(q) return C.is_fit(c, q) and q.unit == W.armies[c.sides.you.army].roles.line and q.id ~= c.leader end)) do
          if left < MOB then gone(c, p) left = left + 1 end
        end
        C.due(c, 6 + roll(c, 8), "mobs_hasnt_decent_fight", "met", {})
      end },
    },
    parts = { met = function(c)
      later(c, { id = "bring", unit = "line", n = 16, text = "The mob that left you is here, larger than before and in a good mood." }, "Old acquaintances")
      C.effect(c, { totals = { mobs = 1 }, say = "You've met the mob that left you. There are more of them now, and they'll fight next to you in the next battle." }, { why = "A mob that came back" })
    end },
  }
  R.prisoners_makes_boyz_laugh = {
    when = function(c) return (c.captives or 0) >= 3 and {} end,
    choices = {
      { id = "keep", name = "Keep him", now = { later = { { id = "itch", n = 0.8, act = true, text = "One of your prisoners makes them laugh." } } } },
      { id = "ransom", name = "Ransom him with the others", run = function(c)
        C.pay(c, c.captives * 4, "Ransom")
        c.captives, c.they_know, c.anger = 0, c.turn + 3, 3
      end },
    },
  }
  R.camp_getting_too_crowded = {
    again = 20, bad = true, when = function(c) return #C.those(c, function(p) return not p.vehicle end) >= 75 and {} end,
    choices = {
      { id = "move", name = "Move the camp", text = "It takes a turn.", now = { turns = 1 } },
      { id = "fight", name = "Let them fight until there's room", text = "You lose about ten Boyz, and the ones who are left are bigger.", run = function(c)
        C.desert(c, 9 + roll(c, 3), "a fight for room at the camp")
        C.effect(c, { promote = 8, totals = { noise = 1 } }, { why = "A fight for room" })
      end },
    },
  }

  -- To the Tyranids. ------------------------------------------------------------------------------------------------------
  local CHANGES = { "faster", "tougher", "sharper", "harder to see", "braver" }
  R.broods_eaten_something_changed = {
    again = 20, about = "It's {name}.", when = function(c) return brood(c, function(p) return not p.better end) end,
    choices = {
      { id = "keep", name = "Keep the change", text = "One random strength and one random weakness.", run = function(c, x)
        local p, better = person(c, x), roll(c, #CHANGES)
        local worse = (better + roll(c, #CHANGES - 1) - 1) % #CHANGES + 1
        p.better, p.worse = CHANGES[better], CHANGES[worse]
        C.say(c, "{name} is {better} now than others of its kind, and less {worse}.", { name = x.name, better = p.better, worse = ({ faster = "fast", tougher = "tough", sharper = "sharp", ["harder to see"] = "hidden", braver = "brave" })[p.worse] })
      end },
      { id = "dissolve", name = "Dissolve the brood", text = "You get its Biomatter back.", run = function(c, x)
        local p = person(c, x)
        C.pay(c, C.unit(p.unit).cost * p.n * 0.7, "A brood that was dissolved")
        gone(c, p)
      end },
    },
  }
  R.group_refugees_walking_straight = {
    again = 15, when = function(c)
      return some_site(c, function(_, id) return C.tagged(id, "people") end) and {}
    end,
    choices = {
      { id = "eat", name = "Eat them now", text = "A little Biomatter now.", now = { money = 14 } },
      { id = "follow", name = "Follow them home", text = "An extra battle with a lot of food in it.", run = function(c)
        C.extra_offer(c, { type = "consume", where = "people", turns = 4, win = { money = 45 }, why = "The refugees have led you to {site}, where the others are hiding.", gain = "A lot of food.", leave = "They move on in a few turns." }, { why = "The refugees you followed" })
      end },
    },
  }
  R.something_swarm_ate_infected = {
    again = 25, when = function(c) return c.fought >= 3 and {} end,
    choices = {
      { id = "empty", name = "Empty the pool", run = function(c) c.pool_closed = c.turn + 1 end },
      { id = "leave", name = "Leave it alone", run = function(c)
        local p = C.join(c, "elite", 1, { rank = 3 })[1]
        p.wild, p.better = true, "tougher"
      end },
    },
  }
  R.lictor_scouts_hasnt_come = {
    again = 25, about = "It's {name}, and the signals come from {site}.",
    when = function(c)
      local x = with_unit(c, W.armies[c.sides.you.army].roles.scout)
      local id = x and some_site(c, function(s) return s.owner and s.owner ~= "you" end)
      if not id then return nil end
      x.at, x.site = id, C.site_name(id)
      return x
    end,
    choices = {
      { id = "go", name = "Go to where they come from", run = function(c, x)
        if chance(c, 0.5) then
          c.sites[x.at].scouted = true
          C.later(c, { id = "knows", n = true, site = x.at, text = "Your scout has been there." }, { why = "A Lictor that came back" })
          C.say(c, "{name} was watching {site}, and has shown you everything about it.", x)
        else
          local p = person(c, x)
          C.wound(c, p, 9, "away")
          C.extra_offer(c, { type = "rescue", site = x.at, turns = 3, points = 300, win = { back = x.id }, left = { back_dead = x.id }, loss = { back_dead = x.id }, why = "{enemy} at {site} have caught one of your scouts, and it's still alive.", gain = "You get it back.", leave = "They won't keep it for long." }, { why = "A scout that didn't come back" })
          C.say(c, "It wasn't {name} that was sending. There are enemies everywhere at {site}, and they have it.", x)
        end
      end },
      { id = "give_up", name = "Give it up", run = function(c, x)
        C.kill(c, person(c, x), "never came back from scouting", x.at)
        later(c, { id = "aim", n = 1.1, side = "axis", text = "They have studied one of your scouts." }, "A Lictor that was given up")
      end },
    },
  }
  R.synapse_creatures_ones_control = {
    about = "They're {name} and {other}.",
    when = function(c)
      local function node(p) return C.unit(p.unit).node and not p.reach and not p.pair end
      local x = someone(c, node)
      local y = x and someone(c, function(p) return node(p) and p.id ~= x.id end)
      if y then x.other_id, x.other = y.id, y.name end
      return y and x
    end,
    choices = {
      { id = "merge", name = "Merge them", run = function(c, x)
        gone(c, C.person(c, x.other_id))
        person(c, x).reach = 2
      end },
      { id = "apart", name = "Keep them apart", run = function(c, x)
        local p, other = person(c, x), C.person(c, x.other_id)
        p.pair, other.pair = other.id, p.id
      end },
    },
  }
  R.bitterly_cold_moving_costs = {
    again = 25, bad = true, when = function(c) return (c.last_place == "whitewake" or c.options.rules.winter or C.is_hungry(c)) and brood(c) end,
    choices = {
      { id = "hibernate", name = "Hibernate", text = "It takes a turn, and the swarm heals completely.", now = { turns = 1, heal = 9 } },
      { id = "move", name = "Keep moving", text = "Your weakest brood dies.", run = function(c)
        local weakest
        for _, p in ipairs(c.people) do if p.n and (not weakest or p.n * C.unit(p.unit).cost < weakest.n * C.unit(weakest.unit).cost) then weakest = p end end
        if weakest then C.kill(c, weakest, "froze to death") end
      end },
    },
  }
  R.youve_found_creature_belongs = {
    when = function(c) return (c.act >= 2 or eater(c)) and {} end,
    choices = {
      { id = "study", name = "Study it", run = function(c)
        c.sees_until = c.turn + 5
      end },
      { id = "eat", name = "Eat it", now = { money = 20 }, run = function(c) c.they_know = c.turn + 5 end },
    },
  }
  R.sel_marchetti_interrogator_studies = {
    again = 25, when = function(c)
      for _, side in ipairs(C.enemies(c)) do if talks(c, side) and C.side(c, side).orders then return {} end end
    end,
    choices = {
      { id = "take", name = "Take the food", now = { money = 10 }, run = function(c) c.they_know = c.turn + 1 end },
      { id = "leave", name = "Leave it alone", run = function(c) c.they_know, c.no_warnings = nil, c.turn + 3 end },
    },
  }
  R.swarm_grown_faster_than = {
    again = 18, bad = true, about = "The brood would be {name}.", when = function(c) return #C.those(c, function(p) return p.n end) >= 4 and (c.money < 30 or C.is_hungry(c)) and brood(c) end,
    choices = {
      { id = "send", name = "Send a brood off", run = function(c, x)
        C.wound(c, person(c, x), 6, "away")
        C.due(c, 6, "swarm_grown_faster_than", "back", x)
      end },
      { id = "hungry", name = "Keep everybody", text = "The whole swarm is weaker in the next battle.", now = { later = { { id = "health", n = 0.85, text = "The swarm is hungry." } } } },
    },
    parts = { back = function(c, x)
      local p = person(c, x)
      if not p then return end
      if chance(c, 0.6) then
        p.n = math.ceil(p.n * 1.5)
        C.say(c, "{name} has come back, and there are more of them than when they left.", x)
      else
        C.kill(c, p, "was sent off to find its own food")
        C.say(c, "{name} hasn't come back.", x)
      end
    end },
  }
  R.failed_experiments_still_alive = {
    again = 30, when = function(c) return c.fought >= 5 and {} end,
    choices = {
      { id = "use", name = "Use it in a battle", text = "It's very strong, and it attacks whatever is closest.", now = { later = { { id = "bring", unit = "monster", n = 1, text = "One of your failed experiments." }, { id = "wild", unit = "monster", n = true, text = "It attacks whatever is closest." } } } },
      { id = "apart", name = "Take it apart", text = "You choose your next adaptation from three instead of two.", run = function(c) c.adapt_more = (c.adapt_more or 0) + 1 end },
    },
  }
  R.enemy_started_burning_dead = {
    again = 25, bad = true, about = "It's at {name}.",
    when = function(c)
      local id = some_site(c, function(s) return s.dead >= 8 and (s.last or -9) >= c.turn - 6 end)
      return id and c.fought >= 4 and site(c, id)
    end,
    choices = {
      { id = "early", name = "Attack a turn early", run = function(c, x)
        C.extra_offer(c, { type = "consume", site = x.site, turns = 0, win = { money = 40, eat_dead = true }, left = { eat_dead = true }, why = "You could be at {site} before {enemy} have burned the bodies, but only with the creatures that have healed by now.", gain = "All the bodies at {site}.", leave = "They burn." }, { why = "The bodies at " .. x.name })
        C.offer_extra_now(c)
      end },
      { id = "leave", name = "Leave the bodies", run = function(c, x)
        C.effect(c, { eat_dead = true }, { site = x.site })
        later(c, { id = "food", n = 0.6, battles = 2, text = "They burn their dead, so you have to eat the living." }, "The enemy burns its dead")
      end },
    },
  }
  R.another_part_swarm_close = {
    again = 30, when = function(c) return c.fought >= 6 and {} end,
    choices = {
      { id = "call", name = "Call it", now = { totals = { alarm = 1 }, later = { { id = "bring", unit = "line", n = 25, text = "Another part of the swarm has heard you." } } } },
      { id = "quiet", name = "Stay quiet", run = function() end },
    },
  }

  -- Not in the design's list: somebody has come back for his job.
  R.the_old_boss_is_back = {
    follows = true, text = "{name} is on his feet again and wants his job back. {other} doesn't want to give it up.",
    choices = {
      { id = "old", name = "Take {name} back", text = "{name} leads you again.", run = function(c, x) C.lead(c, x.id) end },
      { id = "new", name = "Stay with {other}", text = "{other} goes on leading you.", run = function(c) c.old_boss = nil end },
    },
  }

  for id, rule in pairs(R) do rule.id = id end
  C.EVENTS = R
end
