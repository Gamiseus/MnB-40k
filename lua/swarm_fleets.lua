-- What each hive fleet does on the field, and the enemy commanders of the Tyranids as creatures on it.
-- The fleets' numbers are in factions/tyranids.lua under `origins`, which creature a commander is under `commanders`, and how
-- the machine fights under one under `leanings`.
local W = MnB40k
local A, G, S = W.army, W.groups, W.swarm
local K = S.kit
local PACK = W.armies.tyranids
local OWNER = W.id("swarm_fleets")
local own, on, ours, apart = K.own, K.on, K.ours, K.apart
local cos, max, min, pi, sin, sqrt = math.cos, math.max, math.min, math.pi, math.sin, math.sqrt

-- The numbers. Distances are pixels, times seconds. -------------------------------------------------------------------
local CHARGES = { charge = true, leap = true, rush = true, dive = true, pounce = true }
local AFTER = 1.2                                    -- how long a blow after a charge still counts as one
local EAGER = 10                                     -- between two charges of a brood that nobody asked for
local BELOW = { wait = 60, warns = 2, spot = 160, wide = { 200, 140 }, grows = 40 }       -- the third of Jormungandr
local GUARD = 90                                     -- how far from its spot a monster on guard goes
local CALLER = { first = 30, every = 35, keeps = 14, far = 450, code = 1 }       -- code: what a code word costs you
local RED_REAR = 1.75                                -- Old Red from behind
local PATIENT = {                                    -- The Patient One
  weak = 1.4, strong = 0.7, grows = 420,             -- times what it takes at the start, and after so many seconds
  meal = 15, most = 300,                             -- health for each Biomass its swarm eats, and at most
  hungry = 100, look = 900,                          -- seconds without a meal and no body so near to it
}
local ELEVEN = { learns = 150, takes = 0.4 }         -- wounds of one kind until Subject Eleven has learned it, and what they do then
local CHOIR = { within = 60, back = 60 }             -- seconds in which a second one has to die, and until one has grown back
local BRIDE = 1500                                   -- how far away the Bride of Cinders smells a fire
local UNDERTOW = { 4, 45, 90 }                       -- when each third of its army comes up
-- Nothing digs through the floor of these.
local SOLID = {}
for id in ("warship ships_spine boarding_bays anchorage_deck glacier_steps frozen_harbour listening_post bare_rock foundry_floor assembly_hall hub_guard"):gmatch("%S+") do SOLID[id] = true end
--- Whether nothing can dig on a map.
function S.solid(map) return SOLID[map] == true end

local chance = W.rng("swarm_fleets")
local function army_of(side) return W.side(side) and W.side(side).army end          -- nil while no battle is set up
local function rule_of(side) return army_of(side) == "tyranids" and (PACK.origins or {})[W.side(side).origin] or {} end
local function side_of_swarm(fn)
  for _, side in ipairs({ "allied", "axis" }) do if army_of(side) == "tyranids" then fn(side) end end
end
local function led_by(side) return army_of(side) == "tyranids" and W.side(side).commander or nil end
local function say(text) anounceStuff(text) end

-- Before the battle. ----------------------------------------------------------------------------------------------------
-- Groups that nothing else has a place or a time for.
local function free(e) return not (e.call or e.from or e.at) end
-- A share of a force, in whole groups. Those who lead it by name stay with the others.
local function part(force, share)
  local list = {}
  for _, e in ipairs(force) do if free(e) and e.tag ~= "commander" then list[#list + 1] = e end end
  if #list < 2 then return {} end
  return (W.conditions.kit.halves(list, share))
end
-- The commander comes in the place of others worth as much, or is one the force has already.
local function bring(force, id)
  local def = PACK.commanders[id]
  local name = W.data("commanders")[id].name
  if (def.n or 1) == 1 then
    for _, e in ipairs(force) do
      if e.unit == def.unit and e.n == 1 and not e.leader or e.leader == def.unit then
        e.tag, e.names, e.reserve, e.at, e.call = "commander", { name }, nil, nil, nil
        return
      end
    end
  end
  local left = (def.n or 1) * (W.units[def.unit].cost or 0)
  for i = #force, 1, -1 do
    local points = W.muster.points({ force[i] })
    if points <= left then
      left = left - points
      table.remove(force, i)
    end
  end
  table.insert(force, 1, { unit = def.unit, n = def.n or 1, names = { name }, tag = "commander" })
end
W.on("forces", function(spec, forces)
  side_of_swarm(function(side)
    local force, rule, id = forces[side], rule_of(side), led_by(side)
    if id and PACK.commanders[id] then bring(force, id) end
    if id == "the_undertow" and not SOLID[spec.map] then
      -- All of it, a third at a time.
      local k = 0
      for _, e in ipairs(force) do
        k = k + 1
        e.call, e.from, e.at, e.reserve = "undertow_" .. (e.tag == "commander" and 1 or (k - 1) % #UNDERTOW + 1), nil, nil, nil
      end
      return
    end
    if rule.below and not SOLID[spec.map] then
      for _, e in ipairs(part(force, rule.below)) do e.call, e.reserve = "from_below", nil end
    end
    if rule.waves then
      local which = chance(2) == 1 and "north" or "south"
      for _, e in ipairs(part(force, 0.5)) do e.from, e.at, e.reserve = W.missions.flank(side, which, 0.3, 0.45), rule.waves, nil end
    end
  end)
end, OWNER)

-- Out of the ground. ----------------------------------------------------------------------------------------------------
W.on("group_in", function(g, e)
  local below = e.call == "from_below" or e.call and e.call:find("^undertow_")
  if not below then return end
  for _, s in ipairs(G.men(g)) do
    if s.creature then
      -- Modular Creatures brings it up from there by itself.
      s.creature.arrive = { how = "ground", t = 0 }
      Creatures.Body.put(s, -20)
    end
  end
end, OWNER)
-- Where they do most: behind the middle of the enemies near ours, or ahead of the army when nobody is known.
local function weak_spot(side)
  local toward, x, y, n = side == "allied" and 1 or -1, 0, 0, 0
  for _, e in ipairs(A.all(W.other(side))) do
    if e.flagged > 0 or e.faction == "allied" then x, y, n = x + e.x, y + e.y, n + 1 end
  end
  if n > 0 then return x / n + toward * 200, y / n end
  return W.missions.along(side, 0.5), QM.Camera.height() / 2
end
local function emerge(side, word, x, y)
  local w, h = BELOW.wide[1], BELOW.wide[2]
  x, y = max(200, min(player.endLine - 100, x)), max(90, min(QM.Camera.height() - 90, y))
  W.cards.kit.mark(side, "tunnel_swarm", x, y, BELOW.warns, { r = BELOW.spot })
  return W.missions.call(side, word, { x - w, y - h, x + w, y + h })
end
-- Whoever has been called and finds no room there comes up further out, a little more each second.
local function spread(side)
  for _, w in ipairs(W.state.battle.queue[side]) do
    local word = w.entry.call
    if word and not w.call and (word == "from_below" or word:find("^undertow_")) and type(w.from) == "table" and w.at < W.now() - 2 then
      local b, n = w.from, BELOW.grows
      w.from = { max(60, b[1] - n), max(30, b[2] - n), min(player.endLine - 30, b[3] + n), min(QM.Camera.height() - 30, b[4] + n) }
    end
  end
end
local function waits_below(side) return W.state.battle ~= nil and W.missions.waiting(side, "from_below") > 0 end
W.every(1, function()
  if not W.state.battle then return end
  side_of_swarm(function(side)
    spread(side)
    if waits_below(side) and W.missions.machine(side) and W.now() >= BELOW.wait then emerge(side, "from_below", weak_spot(side)) end
    if led_by(side) == "the_undertow" then
      for i, at in ipairs(UNDERTOW) do
        if W.now() >= at and W.missions.waiting(side, "undertow_" .. i) > 0 and not (W.state.swarm and W.state.swarm["wave" .. i]) then
          K.state()["wave" .. i] = true
          local x, y = weak_spot(side)
          emerge(side, "undertow_" .. i, x, y + (chance() - 0.5) * 300)
        end
      end
    end
  end)
end, OWNER)

-- Behemoth: charges twice as hard, and at whoever it sees. --------------------------------------------------------------
Creatures.on("move_start", function(s, move)
  if CHARGES[move] and s.wh and ours(s) and A.rule(s).charge then own(s).charging = W.now() + 6 end
end, OWNER)
Creatures.on("move_end", function(s, move)
  if CHARGES[move] and s.wh and s.wh.swarm and s.wh.swarm.charging then s.wh.swarm.charging = W.now() + AFTER end
end, OWNER)
W.every(0.5, function()
  side_of_swarm(function(side)
    local eager = rule_of(side).eager
    for _, s in ipairs(eager and A.all(side) or {}) do
      if ours(s) and A.unit(s).follows and s.wh.unit ~= "mucolid_spore" and s.wh.unit ~= "neurogaunt" and s.creature.z < 20 and not own(s).below then
        local o = own(s)
        local foe = o.eager and A.by_id(o.eager)
        if not (foe and A.fit(foe) and apart(s, foe) < eager * 1.5) then
          foe, o.eager = nil, nil
          local least
          A.near(s.x, s.y, eager, function(e, d)
            if (not least or d < least) and (e.stealth or 0) < 100 and (side == "axis" or e.flagged > 0 or d < 400) and los2(s, e) then foe, least = e, d end
          end, W.other(side))
          if foe then
            o.eager = foe.id
            QM.AI.clear(s)
            Creatures.post(s, foe, eager)
          elseif s.creature.post and s.creature.post.id then Creatures.post(s) end
        end
        if foe and apart(s, foe) > 90 and not on(o.rushed) and not Creatures.busy(s) then
          o.rushed = W.now() + EAGER
          s.creature.foe = foe.id
          Creatures.act(s, "rush", foe.x, foe.y, foe)
        end
      end
    end
  end)
end, OWNER)

-- Tiamet: a monster on guard. -------------------------------------------------------------------------------------------
W.on("soldier_in", function(s) if s.creature and s.wh.army == "tyranids" and A.rule(s).guards and A.unit(s).monster then s.wh.lent = { "guard_spot" } end end, OWNER)
W.skill("guard_spot", {
  name = "Guard this spot", text = "It goes there and stays. It's very hard to kill while it does, but it won't leave again.",
  aim = "ground", range = 900, cooldown = 1,
  can = function(s) return not own(s).guards end,
  run = function(s, x, y)
    S.told(s)
    K.send(s, x, y)
    Creatures.post(s, x, y, GUARD)
    own(s).guards = { x = x, y = y }
    local g = G.of(s)
    if g then g.hand = true end                      -- the machine has nothing more to say to it
  end,
  want = function(g)
    local s = A.by_id(g.leader)
    if not s or own(s).guards then return end
    for _, goal in ipairs(W.goals(g.side)) do
      if goal.act == "stand" and (goal.x - s.x) ^ 2 + (goal.y - s.y) ^ 2 < 850 ^ 2 then return 0.65, goal.x, goal.y end
    end
  end,
})
local held = S.held
function S.held(s) return held(s) or s.wh.swarm ~= nil and s.wh.swarm.guards ~= nil end

-- The commanders. -------------------------------------------------------------------------------------------------------
local function commander(side)
  local id = W.state.swarm and W.state.swarm.lords and W.state.swarm.lords[side]
  return id and A.by_id(id)
end
W.on("group_in", function(g, e)
  local id = e.tag == "commander" and led_by(g.side)
  local def = id and PACK.commanders[id]
  if not def then return end
  local st = K.state()
  local choir = {}
  for _, s in ipairs(G.men(g)) do
    if s.wh.unit == def.unit and (id == "the_choir" or not choir[1]) then
      choir[#choir + 1] = s.id
      s.name, s.maxHealth = W.data("commanders")[id].name, s.maxHealth * (def.health or 1)
      s.health, s.wh.commander, s.wh.level = s.maxHealth, id, 3
    end
  end
  st.lords = st.lords or {}
  st.lords[g.side] = choir[1]
  if id == "the_choir" then st.choir = { side = g.side, ids = choir, name = g.name } end
  g.hand = def.own
  g.name = W.data("commanders")[id].name
  -- What beat it the last time.
  if id == "subject_eleven" then
    local KINDS = { vehicles = { "vehicle_gun", "blast" }, cards = { "blast", "fire" }, line = { "shot" }, specialists = { "melee", "fire" } }
    for _, m in ipairs(W.campaign_battle.all("prepared", g.side)) do for _, kind in ipairs(KINDS[m.n] or {}) do st.learned = st.learned or {} st.learned[kind] = ELEVEN.learns end end
  end
end, OWNER)

-- He is dead, or he got away.
local function report(what) if W.state.battle then W.missions.count("commander", what) end end
W.on("soldier_dead", function(s, by)
  -- Who kills nodes: The Long Shadow comes for him.
  if s.creature and s.wh.army == "tyranids" and A.unit(s).node and by and by.wh and by.faction ~= s.faction then own(by).nodes = (own(by).nodes or 0) + 1 end
  local st = W.state.swarm
  if not (st and s.creature and s.wh.commander) then return end
  if s.wh.commander == "the_choir" then
    local c = st.choir
    if not c then return end
    for i, id in ipairs(c.ids) do if id == s.id then table.remove(c.ids, i) break end end
    if c.fell and W.now() - c.fell <= CHOIR.within and not c.broken then
      c.broken, c.grows = true, nil
      say("Two of The Choir are dead, and the others can't grow them back.")
    elseif not c.broken then
      c.fell = W.now()
      c.grows = c.grows or {}
      table.insert(c.grows, W.now() + CHOIR.back)
      say("One of The Choir is dead. The others will grow it back in a minute, unless a second one dies first.")
    end
    if #c.ids > 0 then
      if st.lords[s.faction] == s.id then st.lords[s.faction] = c.ids[1] end
      return
    end
    c.grows = nil
  end
  -- Whether Subject Eleven knew what killed it is for the campaign to say.
  if s.faction == "axis" and s.wh.commander ~= "subject_eleven" then report("dead") end
  if s.wh.commander == "the_caller" then st.voice = nil end
end, OWNER)
W.on("battle_over", function(result)
  local s = led_by("axis") and commander("axis")
  if s and A.fit(s) then
    result.data = result.data or {}
    result.data.commander = result.data.commander or "escaped"
  end
end, OWNER)

local LORD = {}
-- It copies the voices of the other side's officers.
function LORD.the_caller(s, side)
  local st, other = K.state(), W.other(side)
  if W.armies[W.side(other).army].creatures then return end          -- nobody there listens to voices
  st.voice = st.voice or { next = W.now() + CALLER.first }
  local v = st.voice
  if W.now() < v.next then return end
  v.next = W.now() + CALLER.every
  local list = {}
  for _, g in ipairs(G.all(other)) do
    if g.kind ~= "vehicle" and not g.taken and not g.hand and #G.men(g) >= 3 and not W.vehicles.riding(g) then list[#list + 1] = g end
  end
  local g = list[1] and list[chance(#list)]
  if not g then return end
  if v.code then
    if other == "allied" then say(("Somebody has given %s an order without the code word. They stay where they are."):format(g.name)) end
    return
  end
  -- Out into the open, towards it.
  local x, y = G.centre(g)
  local d = max(1, sqrt((s.x - x) ^ 2 + (s.y - y) ^ 2))
  local far = min(CALLER.far, d)
  if G.order(g, { x = x + (s.x - x) / d * far, y = y + (s.y - y) / d * far }) then
    g.still, v.fooled, v.till = W.now() + CALLER.keeps, g.id, W.now() + 6
    if other == "allied" then say(("%s has been given an order in your voice, and it wasn't you"):format(g.name)) end
  end
end
function LORD.old_red(s, side)
  local g, best, least = G.of(s), nil, nil
  for _, e in ipairs(A.all(W.other(side))) do
    local d = apart(s, e)
    if not least or d < least then best, least = e, d end
  end
  if not (g and best) then return end
  if not (g.order and g.order.attack == best.id) then G.order(g, { attack = best }) end
  if least > 130 and least < 650 and not on(own(s).charged) and not Creatures.busy(s) then
    own(s).charged = W.now() + 9
    s.creature.foe = best.id
    Creatures.act(s, "charge", best.x, best.y, best)
  end
end
function LORD.the_patient_one(s, side)
  local st = K.state()
  local p = st.patient or { fed = W.now(), had = st.eaten[side], got = 0 }
  st.patient = p
  local ate = st.eaten[side] - p.had
  if ate > 0 then
    p.fed, p.had = W.now(), st.eaten[side]
    local more = min(ate * PATIENT.meal, PATIENT.most - p.got)
    p.got = p.got + more
    s.maxHealth = s.maxHealth + more
    A.heal(s, more + ate * PATIENT.meal)
  end
  local hungry = W.now() - p.fed > PATIENT.hungry and not Creatures.corpses(s.x, s.y, PATIENT.look)[1]
  if hungry and not W.side(side).hungry and side == "axis" then say("The Patient One has nothing left to eat. It's coming") end
  W.side(side).hungry = hungry or nil
end
function LORD.the_choir(_, side)
  local c = K.state().choir
  if not (c and c.grows) then return end
  for i = #c.grows, 1, -1 do
    local near = c.ids[1] and A.by_id(c.ids[1])
    if W.now() >= c.grows[i] and near and A.fit(near) then
      table.remove(c.grows, i)
      local new = A.spawn("neurotyrant", side, near.x + 60, max(30, near.y - 40), { origin = near.wh.origin, name = near.name, level = 3 })
      if new then
        new.wh.commander = "the_choir"
        c.ids[#c.ids + 1] = new.id
        if G.of(near) then G.join(G.of(near), new) end
        QM.Particles.spawn("wh_dust", new.x, new.y)
      end
    end
  end
end
function LORD.bride_of_cinders(s)
  local g, best, least = G.of(s), nil, BRIDE
  for _, f in ipairs(player.fire) do
    -- Not the ones she has lit herself.
    local d = sqrt((f.x - s.x) ^ 2 + (f.y - s.y) ^ 2)
    if (f.size or 0) > 0 and d > 140 and d < least then best, least = f, d end
  end
  if not g then return end
  if best then
    if not g.order or (g.order.x - best.x) ^ 2 + (g.order.y - best.y) ^ 2 > 120 ^ 2 then G.order(g, { x = best.x, y = best.y }) end
    g.hand = true
  -- Without a fire the machine may use her like anybody else.
  elseif not g.order or (g.order.x - s.x) ^ 2 + (g.order.y - s.y) ^ 2 < 80 ^ 2 then g.hand = nil end
end
-- Whoever has killed the most nodes, or else the most of ours. When he is dead it has nothing more to do here.
function LORD.the_long_shadow(s, side)
  local o = own(s)
  if o.leaves then
    if side == "axis" and s.x > player.endLine - 130 or side == "allied" and s.x < 130 then W.battle.off(s) end
    return
  end
  local foe = o.after and A.by_id(o.after)
  if foe and foe.dead == 0 then
    if not o.purpose then S.purpose(s, foe) end
    return
  end
  if foe then
    o.leaves = true
    say("The Long Shadow has got whom it came for, and leaves.")
    G.order(G.of(s), { x = side == "axis" and player.endLine - 60 or 60, y = s.y })
    return
  end
  local best, most
  for _, e in ipairs(A.all(W.other(side))) do
    if e.wh then
      local n = (e.wh.swarm and e.wh.swarm.nodes or 0) * 1000 + (e.wh.kills or 0) * 10 + (A.unit(e) and A.unit(e).cost or 0) / 10
      if not best or n > most then best, most = e, n end
    end
  end
  if best then
    o.after = best.id
    S.purpose(s, best)
    if best.faction == "allied" then say(("The Long Shadow has come for %s"):format(best.name)) end
  end
end
W.every(1, function()
  side_of_swarm(function(side)
    local s = commander(side)
    local fn = s and LORD[s.wh.commander]
    if fn and A.fit(s) and s.creature then fn(s, side) end
  end)
end, OWNER)

-- Wounds. ---------------------------------------------------------------------------------------------------------------
local BLASTS = { vehicle_gun = "blast", backblast = "blast" }
QM.Damage.on(function(s, amount, source)
  local by = source.by
  if by and by ~= s and by.creature and by.wh and source.kind == "melee" and by.wh.swarm and on(by.wh.swarm.charging) then
    amount = amount * (A.rule(by).charge or 1)
  end
  if not (s.creature and s.wh and s.wh.army == "tyranids") then return amount end
  local rule, o = A.rule(s), s.wh.swarm
  if rule.adapted and by and by.wh and by.faction ~= s.faction then
    amount = amount * rule.adapted[by.wh.army == army_of(W.other(s.faction)) and 1 or 2]
  end
  if o and o.guards and (s.x - o.guards.x) ^ 2 + (s.y - o.guards.y) ^ 2 < (GUARD * 2) ^ 2 then amount = amount * (rule.guards or 1) end
  local lord = s.wh.commander
  if lord == "old_red" and Creatures.side_of(s, source) == "rear" then amount = amount * RED_REAR
  elseif lord == "the_patient_one" then
    amount = amount * (PATIENT.weak + (PATIENT.strong - PATIENT.weak) * min(1, W.now() / PATIENT.grows))
  end
  -- What Subject Eleven has learned, its whole swarm knows.
  if led_by(s.faction) == "subject_eleven" and commander(s.faction) and A.fit(commander(s.faction)) then
    local st = K.state()
    local kind = BLASTS[source.kind] or source.kind
    st.learned = st.learned or {}
    if (st.learned[kind] or 0) >= ELEVEN.learns then return amount * ELEVEN.takes end
    if lord and kind then
      st.learned[kind] = (st.learned[kind] or 0) + amount
      if st.learned[kind] >= ELEVEN.learns and s.faction == "axis" then
        local WORDS = { shot = "bullets", melee = "blades", blast = "explosions", fire = "fire", mine = "mines", gas = "gas" }
        say(("Subject Eleven has learned what %s do. Try something else."):format(WORDS[kind] or "your weapons"):gsub("fire do", "fire does"):gsub("gas do%.", "gas does."))
      end
    end
  end
  return amount
end, OWNER)

-- The player's buttons, and how it looks. ---------------------------------------------------------------------------------
W.on("ready", function()
  if not QM.Hud then return end
  QM.Hud.row(OWNER, { x = 14, y = 150, align = "left", width = 420, size = { 230, 34 } })
  QM.Hud.button(W.id("from_below"), {
    row = OWNER, label = "Come up here", name = "Come up here", target = { kind = "spot", radius = BELOW.spot },
    text = "The third of your swarm that waits under the ground comes up around the spot you click.",
    shown_if = function() return W.side("allied") ~= nil and W.side("allied").army == "tyranids" and waits_below("allied") end,
    on_click = function(at) return emerge("allied", "from_below", at.x, at.y) end,
  })
  QM.Hud.button(W.id("code_word"), {
    row = OWNER, label = "Code word", name = "Agree on a code word",
    text = "The Caller gives your troops orders in your voice. With a code word they know which orders are yours. It costs " .. CALLER.code .. " of what you pay support cards with.",
    shown_if = function()
      local st = W.side("allied") and W.state.swarm
      return st ~= nil and led_by("axis") == "the_caller" and st.voice ~= nil and not st.voice.code
    end,
    enabled_if = function() return W.cards.has("allied") >= CALLER.code, "You can't pay for it now." end,
    on_click = function() return S.code_word("allied") end,
  })
end, OWNER)
--- A side agrees on a code word, so that The Caller's orders do nothing.
function S.code_word(side)
  local st = W.state.swarm
  if not (st and st.voice) or st.voice.code or not W.cards.spend(side, CALLER.code) then return false end
  st.voice.code = true
  return true
end

local g_ = love.graphics
S.draws[#S.draws + 1] = function(s, o, r, now)
  if o.guards then
    for i = 0, 5 do K.arc({ 0.3, 0.85, 0.8 }, 0.75, s, r * 1.2, i * pi / 3, i * pi / 3 + 0.7) end
  end
  if s.wh.commander then
    g_.setLineWidth(2)
    for i = 0, 2 do K.arc(K.RED, 0.85, s, r * 1.3, i * 2 * pi / 3 + now * 0.5, i * 2 * pi / 3 + now * 0.5 + 1.3) end
    g_.setLineWidth(1.5)
    if commander(s.faction) ~= s then return end     -- The Choir has one name between them
    local font, name = g_.getFont(), s.name
    g_.setColor(0, 0, 0, 0.8)
    g_.print(name, s.x - font:getWidth(name) / 2 + 1, s.y + r * 1.4 + 1)
    g_.setColor(1, 0.75, 0.65, 0.95)
    g_.print(name, s.x - font:getWidth(name) / 2, s.y + r * 1.4)
  end
end
S.grounds[#S.grounds + 1] = function(now)
  local st = W.state.swarm
  local c = st and st.choir
  -- One mind.
  for i, id in ipairs(c and c.ids or {}) do
    local a, b = A.by_id(id), A.by_id(c.ids[i % #c.ids + 1])
    if a and b and a ~= b and (a.faction == "allied" or a.flagged > 0) then
      g_.setColor(K.VIOLET[1], K.VIOLET[2], K.VIOLET[3], 0.25 + 0.12 * sin(now * 2 + i))
      g_.line(a.x, a.y, b.x, b.y)
    end
  end
  local v = st and st.voice
  local g = v and on(v.till) and G.get(v.fooled)
  if g and g.side == "allied" then
    for _, s in ipairs(G.men(g)) do
      for i = 1, 3 do K.arc(K.VIOLET, 0.8 - i * 0.2, { x = s.x + 8, y = s.y - 16 }, i * 4, -0.8, 0.8) end
    end
  end
end
