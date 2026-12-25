-- Free Play as it is played: the game that is kept, time while the map is open, which page comes when, and its battles.
-- W.store("freeplay") = { f }, in a profile of its own. Loaded by freeplay.lua when there is a game around the rules.
--
--   P.game()              the game, or nil                P.begin(options)      a new one in its place
--   P.next()              opens whatever needs an answer now    P.act(fn)       does something from a page, then that
--   P.go(goal)            sets off, and lets time run     P.step(dt)            a frame of the map
local W = MnB40k

return function(F, C)
  local UI, A = W.ui, W.army
  local P = { pace = 0, lines = {} }
  local PACES = { 1 / 60, 1 / 14 }                     -- days in a second: the usual, and fast
  local KEPT, FIRST = 60, 60                           -- lines the map remembers, and people who go in first when nobody is picked
  local last = 1                                       -- the pace before the last stop
  local want                                           -- where to, once the ship may leave
  local PAGES = { over = "freeplay_over", battle = "freeplay_battle", event = "freeplay_event", captive = "freeplay_captive" }

  function P.game()
    local f = W.store("freeplay").f
    if f and F.now ~= f then F.resume(f) end
    return f
  end
  function P.save() QM.Mode.save() end
  function P.army(f) return f.sides.you.army end
  function P.origin(f, unit)
    local own = f.sides.you
    return unit.army == own.army and own.origin or unit.army == "orks" and "goffs" or "cadian"
  end

  --- The news since the last time, with money that came or went: { text, money }. The map goes on showing them for a while.
  function P.take()
    local f, out = P.game(), {}
    local money = f.changes
    for _, text in ipairs(F.read(f)) do out[#out + 1] = { text = text } end
    for _, m in ipairs(money) do out[#out + 1] = { text = m.why or "Money", money = m.n } end
    for _, l in ipairs(out) do
      l.at, l.day = love.timer.getTime(), f.turn
      if not l.money then table.insert(P.lines, 1, l) end
      if #P.lines > KEPT then P.lines[#P.lines] = nil end
    end
    return out
  end

  --- Opens the page of whatever needs an answer, or the port you have come to.
  function P.next(arrived)
    local f = P.game()
    local id = PAGES[F.stops(f) or ""]
    if not id and arrived and f.here then id = "freeplay_place" end
    -- After it, the ship flies on as it did before.
    if id then
      if P.pace > 0 then P.was, P.pace = P.pace, 0 end
    elseif P.was and UI.current() == "freeplay_map" then
      if F.party(f).goal then P.pace = P.was end
      P.was = nil
    end
    if id and UI.current() ~= id then UI.open(id, { army = P.army(f) }) end
    P.save()
    return id ~= nil
  end
  --- Closes a page that otherwise stays until it has been answered.
  function P.leave_page()
    P.leaving = true
    UI.back()
    P.leaving = nil
  end
  --- Something is done on a page: fn(f) gives false and why not, or whatever it has to say. What came of it is in P.said.
  function P.act(fn)
    local f = P.game()
    P.take()
    local busy = f.busy
    local ok, why = fn(f)
    P.said = P.take()
    if F.busy(f) and f.busy ~= busy then P.said[#P.said + 1] = { text = "It takes until day " .. math.ceil(f.busy) .. ". Let time run on the map." } end
    if type(why) == "string" and ok == false then table.insert(P.said, 1, { text = why, bad = true }) end
    P.next()
    return ok
  end

  -- One of the world's rules that fails does nothing this time, and the world goes on.
  local told = {}
  for name, rule in pairs(F.rules) do
    if type(rule) == "function" then
      F.rules[name] = function(...)
        local ok, answer = pcall(rule, ...)
        if ok then return answer end
        if not told[name] then W.log("error: the rule %s of Free Play failed: %s", name, answer) end
        told[name] = true
      end
    end
  end

  -- Time. ---------------------------------------------------------------------------------------------------------------
  --- 0 stops it, 1 is the usual, 2 is fast.
  function P.set_pace(n)
    if n > 0 then last = n end
    P.pace = n
  end
  function P.toggle() P.set_pace(P.pace == 0 and last or 0) end
  --- Sets a course. When something still takes days, the ship leaves once it's over.
  function P.go(goal)
    local f = P.game()
    want = nil
    if goal.place and f.here and f.here.place == goal.place then return P.next(true) end
    if F.busy(f) and not F.stops(f) and not f.ship.gone then want = goal P.set_pace(last) return true end
    local ok, why = F.travel(f, goal)
    if ok then P.set_pace(last) else P.said = { { text = why or "You can't go there.", bad = true } } end
    return ok, why
  end
  function P.waits_for() return want end

  --- Who is after you now: the nearest ship in sight that follows yours.
  function P.chased(f)
    local you, best, near = F.party(f), nil, 0
    if you.at then return nil end
    for _, p in pairs(f.world.parties) do
      if p.goal and p.goal.party == you.id and F.is_hostile(f, p, you) then
        local d = F.World.apart(p, you)
        if d < F.sight(f) * 1.5 and (not best or d < near) then best, near = p, d end
      end
    end
    return best
  end

  --- A frame of the map. Time stands still wherever else you are, because nobody calls this there.
  function P.step(dt)
    local f = P.game()
    if P.pace == 0 then return end
    local you = F.party(f)
    local under_way, day = you.goal ~= nil, f.turn
    F.step(f, math.min(dt, 0.1) * PACES[P.pace])
    if #f.news > 0 or #f.changes > 0 then P.take() end
    if f.stop then return P.next(f.stop == "arrived") end
    if want and not F.busy(f) then
      local goal = want
      P.go(goal)
    elseif under_way and not you.goal then
      P.pace = 0
      if not you.at then table.insert(P.lines, 1, { text = "The ship has stopped.", at = love.timer.getTime(), day = f.turn }) end
    end
    -- Whoever starts to follow you at full speed gets the player's attention.
    local by = P.chased(f)
    if by and P.hunter ~= by.id and P.pace == 2 then P.pace = 1 end
    P.hunter = by and by.id
    if f.turn ~= day and f.turn % 5 == 0 then P.save() end
  end

  -- The game that is kept. ------------------------------------------------------------------------------------------------
  function P.show()
    local f = P.game()
    UI.close()
    if not f then return UI.open("freeplay_start") end
    P.pace, P.said = 0, nil
    UI.open("freeplay_map", { army = P.army(f) })
    local b = W.store("freeplay")
    if b.after then UI.open("freeplay_after", { army = P.army(f) }) else P.next(f.here ~= nil) end
  end
  function P.begin(options)
    local f, why = F.new(options)
    if not f then return false, why end
    W.store("freeplay").f, W.store("freeplay").after = f, nil
    P.lines, P.failed = {}, nil
    P.take()
    P.save()
    P.show()
    return true
  end
  function P.drop()
    W.store("freeplay").f, W.store("freeplay").after = nil, nil
    P.save()
    P.show()
  end
  function F.open() return W.battle.open("freeplay") end

  -- Battles. ----------------------------------------------------------------------------------------------------------------
  --- Three conditions for the place, drawn once for a battle.
  function P.conditions(f)
    local b = f.battle
    if not b.conditions then
      b.conditions = {}
      local spec = F.spec(f)
      for i, c in ipairs(W.conditions.draw(spec, { rng = function(n) return F.roll(f, "conditions", n) end })) do b.conditions[i] = c.id end
    end
    return b.conditions
  end
  --- Who can come: everybody who is well, and companions even when they're hurt.
  function P.can_come(f)
    return F.crew(f, function(p) return p.state == "fit" and not F.useless(f, p) or p.companion ~= nil and p.state == "wounded" end)
  end
  --- Who goes in first when nothing has been picked: those who are well, the best before the others.
  function P.first(f)
    local list, out = F.crew(f, function(p) return p.state == "fit" and not F.useless(f, p) end), {}
    table.sort(list, function(a, b)
      if a.you ~= b.you then return a.you == true end
      if a.rank ~= b.rank then return a.rank > b.rank end
      return a.id < b.id
    end)
    for i = 1, math.min(FIRST, #list) do out[list[i].id] = true end
    return out
  end
  --- first: { [id] = true }.
  function P.fight(first, cards)
    local f, ids = P.game(), {}
    for _, p in ipairs(P.can_come(f)) do if first[p.id] then ids[#ids + 1] = p.id end end
    local spec = F.spec(f, { first = ids, cards = cards, conditions = P.conditions(f) })
    P.save()
    local ok, why = W.battle.start(spec)
    if ok then return true end
    -- The crew can still do it without you.
    P.failed = f.battle.no
    P.show()
    UI.tell("THE BATTLE CAN'T BE FOUGHT", why)
    return false
  end
  --- What a battle has left to tell: kept, so that closing the game doesn't lose it.
  -- What a battle cost comes before everything else: before is how many were dead when it began.
  local function tell(why, outcome, before)
    local f = P.game()
    local lines, dead, hurt = P.take(), #f.dead - before, 0
    for _, p in ipairs(F.crew(f)) do if p.state == "wounded" then hurt = hurt + 1 end end
    if dead > 0 or hurt > 0 then
      table.insert(lines, 1, { text = (dead == 0 and "Nobody died" or dead == 1 and "One of your people died" or dead .. " of your people died")
        .. (hurt == 0 and ", and nobody is wounded." or hurt == 1 and ", and one is wounded." or ", and " .. hurt .. " are wounded.") })
    end
    W.store("freeplay").after = { lines = lines, why = why, outcome = outcome }
    P.save()
  end
  --- Whether the other side can be put on a field: the swarm needs the mod Modular Creatures.
  function P.playable(f) return P.failed ~= f.battle.no and #W.armies[f.battle.army].problems == 0 end
  function P.auto()
    local f = P.game()
    local why = f.battle.why
    P.take()
    local wins, dead = f.count.wins, #f.dead
    if not F.auto(f, not P.playable(f)) then return false end
    tell(why, f.count.wins > wins and "win" or "withdraw", dead)
    P.show()
    return true
  end
  --- Nobody is left who could fight.
  function P.give_in()
    local f = P.game()
    local why = f.battle.why
    P.take()
    F.apply(f, { outcome = "loss", people = {} })
    tell(why, "loss", #f.dead)
    P.show()
  end
  function P.after() return W.store("freeplay").after end
  function P.go_on()
    W.store("freeplay").after = nil
    P.leave_page()
    P.next()
  end

  -- An Ork captain who is badly hurt on the field can be challenged, and whoever beats him claims the ship afterwards.
  local OWNER = W.id("freeplay")
  local function in_battle(id)
    local b = W.state.battle
    if not b or b.spec.mode ~= "freeplay" or W.state.result or W.side("allied").army ~= "orks" then return nil end
    for _, p in ipairs(b.people) do if id and p.id == id or not id and p.roster == P.game().you.id then return p, A.by_id(p.id) end end
  end
  W.every(1, function(dt)
    local _, you = in_battle()
    if you then you.wh.captain = true end
    if you and A.fit(you) and not (W.state.battle.data and W.state.battle.data.dared) then W.orks.dares(you, dt) end
  end, OWNER)
  local function lost_to(s)
    local by = s and in_battle(s.id)
    if by and by.roster then
      local b = W.state.battle
      b.data = b.data or {}
      b.data.dared = by.roster
      W.missions.now().say(by.name .. " has beaten the captain")
    end
  end
  W.on("ork_act", function(side, what, how, t)
    local _, you = in_battle()
    if side == "allied" and what == "takeover" and how == "over" and you and t.b == you.id and t.won and t.won ~= you.id then lost_to(A.by_id(t.won)) end
  end, OWNER)
  W.on("ork_boss", function(_, s, old, won)
    local _, you = in_battle()
    if won and you and old == you then lost_to(s) end
  end, OWNER)

  W.battle.mode("freeplay", {
    profile = "freeplay", name = "Free Play", text = "A crew and a ship in three star systems, and nobody who tells you where to go.",
    home = P.show,
    mend = function() local f = W.store("freeplay").f if f then F.resume(f) F.mend(f) end end,
    done = function(result)
      local f = P.game()
      -- A result that was told before comes a second time when the game was closed in between.
      if f and f.battle and f.battle.no == result.spec.data.battle then
        P.take()
        local dead = #f.dead
        F.apply(f, result)
        tell(result.spec.data.why, result.outcome, dead)
      end
      P.show()
      if P.after() then UI.open("debrief", { result = result, army = result.spec.sides.allied.army, on = true }) end
    end,
  })
  F.play = P
end
