-- What the Guard's characters can do. characters.lua has who they are and what happens when one goes down.
local W = MnB40k
local A, G, O = W.army, W.groups, W.guard
local C, U, K = W.characters, W.guard.units, W.conditions.kit
local OWNER = W.id("characters_guard")
local own, on, is, apart, find = C.own, C.on, C.is, C.apart, C.find
local max, min, sin, pi = math.max, math.min, math.sin, math.pi
local chance = W.rng("characters")
local function longer(s) return W.campaign_battle.longer(s) end

-- The numbers. Distances in pixels, times in seconds. -------------------------------------------------------------------
local ORDERS = 10                      -- how much longer Marrec's last
local HOLT = { lasts = 10, reach = 450, takes = 0.5, firm = 200 }
local PELL = { lasts = 10, reach = 600, hears = 700 }
local QUILL = { takes = 2, stops = 20, aimed = 130, reach = 700, near = 45, beside = 80 }
local ITEMS = { "melta_charge", "patch_up", "stimms", "smoke_grenade", "krak_grenade", "booby_trap" }      -- what he may have found
local TOLL = { lasts = 10, reach = 220, takes = 2, share = 0.5 }
local OKORO = { range = 320, waits = 3.6 }
-- Weapons that miss a piece when it's gone.
local HEAVY = {}
for id in ("heavy_bolter lascannon mortar missile_launcher autocannon heavy_stubber deffgun big_shoota rokkit_launcha barblauncher "
  .. "impaler_cannon heavy_venom_cannon bio_plasmic_cannon rupture_cannon"):gmatch("%S+") do HEAVY["wh_" .. id] = true end

--- How many of the enemies a side sees are near him, and the nearest.
local function close(view, s, reach) return O.close(view, s, reach) end
local function first(g, id) return O.first(g, id) end

-- Captain Marrec: Orders that last, and one for everybody. --------------------------------------------------------------
-- An officer inside a vehicle gives them from it.
local function giver(s)
  if s.weapon then return s end
  for _, m in ipairs(s.wh and s.wh.riders and W.vehicles.aboard(s) or {}) do if is(m, "marrec") then return m end end
  return s
end
local reach = O.reach
function O.reach(s)
  local m = giver(s)
  if is(m, "marrec") and own(m).everybody then return 1e5 end
  local n = reach(s)
  return find("pell", s.faction) and max(n, PELL.reach) or n
end
local order = O.order
function O.order(s, id)
  local heard, m = order(s, id), giver(s)
  if is(m, "marrec") then
    for _, one in ipairs(heard) do
      local now = one.wh.guard and one.wh.guard.order
      if now then now.till = now.till + ORDERS end
    end
    if own(m).everybody then
      own(m).everybody = nil
      W.emit("all_sections", m, #heard)
    end
  end
  return heard
end
C.skill("marrec", "rally", {
  aim = "none", cooldown = C.ONCE, shouts = true, can = function(s) return O.can_speak(s) end,
  run = function(s)
    own(s).everybody = true
    -- The Order itself comes next, so none of hers has to wait.
    for id in pairs(W.data("orders").orders) do if s.wh.cool then s.wh.cool[id] = nil end end
    O.hear("whistle", s)
    O.say(s, "All sections!")
  end,
  want = function(g, view)
    local s = first(g, "all_sections")
    if not s or #view.seen < 5 then return end
    local far, all = 0, 0
    for _, m in ipairs(A.all(g.side)) do
      if O.guard(m) then
        all = all + 1
        if apart(m, s) > O.reach(s) then far = far + 1 end
      end
    end
    if far >= 6 then return 0.5 + 0.4 * far / all end
  end,
})

-- Commissar Holt: nobody runs near him, and he draws their fire. --------------------------------------------------------
O.firm[#O.firm + 1] = function(s)
  local holt = find("holt", s.faction)
  return holt ~= nil and apart(s, holt) <= HOLT.firm
end
C.tick("holt", function(s, p)
  O.own(s).executed = 1e12             -- he never shoots one of his own
  if not p.behind then return end
  local over = not on(p.behind)
  if over then p.behind = nil end
  A.near(s.x, s.y, HOLT.reach * (over and 3 or 1), function(e)
    if e.creature then
      if not over then e.creature.foe = s.id end
    elseif not over then QM.AI.target(e, s)
    else
      local told = QM.AI.order(e)
      if told and told.target == s then QM.AI.target(e, nil) end
    end
  end, W.other(s.faction))
  for _, v in ipairs(player.deployedVehicles) do
    if v.faction ~= s.faction and v.wh and v.dead ~= 1 then
      if over then if v.wh.attack == s.id then v.wh.attack = nil end
      elseif apart(v, s) <= HOLT.reach then v.wh.attack = v.wh.attack or s.id end
    end
  end
  if not over then s.flagged = max(s.flagged, 2) end
end)
C.skill("holt", "martyr", {
  aim = "none", cooldown = 45, shouts = true, reach = function() return HOLT.reach end,
  run = function(s)
    O.unpin(s)
    own(s).behind = W.now() + HOLT.lasts + longer(s)
    O.hear("whistle", s)
    O.say(s, "Behind me!")
  end,
  want = function(g, view)
    local s = first(g, "behind_me")
    if not s or s.health < s.maxHealth * 0.5 or close(view, s, HOLT.reach) < 3 then return end
    -- Worth it while others near him would be shot at.
    local n = 0
    A.near(s.x, s.y, 250, function(m) if m ~= s then n = n + 1 end end, g.side)
    if n >= 3 then return 0.7 end
  end,
})

-- Vox-Corporal Pell: he hears nodes coming, and can fill every channel with noise. ----------------------------------------
-- W.state.jam: { side = who does it, till, by }
local function jams(side)
  local jam = W.state.jam
  return jam ~= nil and jam.side ~= side and on(jam.till) and jam or nil
end
local speaks = O.can_speak
function O.can_speak(s) return not jams(s.faction) and speaks(s) end
-- Synapse knows broods that are dazed: they hear nobody until it is over.
local function cut_off(jam)
  local left = math.ceil(jam.till - W.now())
  for _, m in ipairs(Creatures and A.all(W.other(jam.side)) or {}) do
    if m.creature and m.wh.army == "tyranids" and m.creature.node then
      m.creature.node, m.creature.called, m.creature.relay, m.creature.dazed, m.creature.deaf = nil, nil, nil, left, 3
      m.creature.feral = A.unit(m).follows or nil
      W.swarm.kit.own(m).dazed = true
    end
  end
end
W.every(0.5, function()
  local jam = W.state.jam
  if not jam then return end
  if on(jam.till) then cut_off(jam) else W.state.jam = nil end
end, OWNER)
C.tick("pell", function(s)
  A.near(s.x, s.y, PELL.hears, function(e) if A.unit(e) and A.unit(e).node then K.show(s.faction, e, 1.5) end end, W.other(s.faction))
end)
C.skill("pell", "say_again", {
  aim = "none", cooldown = 60,
  run = function(s)
    local till = W.now() + PELL.lasts + longer(s)
    W.state.jam = { side = s.faction, till = till, by = s.id }
    local book = W.cards.kit.book(W.other(s.faction))
    book.silent = max(book.silent or 0, till)
    cut_off(W.state.jam)
    O.pose(s, "call", 2)
    O.hear("call_guard", s)
    O.say(s, "Jamming!")
    if s.faction == "axis" then W.missions.say("Somebody is jamming the vox. No Orders and no support for ten seconds") end
  end,
  want = function(g, view)
    local s = first(g, "jam")
    if s and #view.seen >= 6 and close(view, s, 900) >= 4 then return 0.65 end
  end,
})

-- Quill: something he has found, and something he takes. ------------------------------------------------------------------
W.on("soldier_in", function(s)
  if not is(s, "quill") or own(s).item then return end
  own(s).item = ITEMS[chance(#ITEMS)]
  table.insert(s.wh.carries, own(s).item)
end, OWNER)
C.tick("quill", function(s, p)
  if p.item and s.wh.cool and s.wh.cool[p.item] then
    for i, id in ipairs(s.wh.carries) do if id == p.item then table.remove(s.wh.carries, i) break end end
    p.item = false
  end
end)
-- The nearest vehicle or heavy weapon of the enemy near a spot, and whether it's a vehicle.
local function works_there(side, x, y, r)
  local v, d = U.foe_vehicle(side, x, y, r)
  if v and not v.wh then v = nil end
  A.near(x, y, r, function(e, far)
    if e.wh and (HEAVY[e.weapon.tag] or HEAVY["wh_" .. tostring(A.unit(e) and A.unit(e).weapon)]) and C.seen(e) and (not v or far < d) then v, d = e, far end
  end, W.other(side))
  return v, v ~= nil and v.weapon == nil
end
C.skill("quill", "ambush", {
  aim = "ground", range = QUILL.reach, cooldown = 45,
  can = function(s, x, y) return works_there(s.faction, x, y, QUILL.aimed) ~= nil end,
  run = function(s, x, y)
    local v, car = works_there(s.faction, x, y, QUILL.aimed)
    O.own(s).slip = nil
    U.work(s, {
      what = "spare_parts", id = v.id, machine = car or nil, x = v.x, y = v.y, reach = car and QUILL.beside or QUILL.near, takes = QUILL.takes, till = W.now() + 25,
      sound = "jamFix",
    })
    U.hide(s, true)
  end,
  want = function(g)
    local s = first(g, "spare_parts")
    local v = s and works_there(g.side, s.x, s.y, QUILL.reach)
    if v then return 0.8, v.x, v.y end
  end,
})
O.steps[#O.steps + 1] = function(s, o)
  if not is(s, "quill") then return end
  local steals = o.job ~= nil and o.job.what == "spare_parts"
  if steals then U.hide(s, true) elseif own(s).steals then U.hide(s, false) end
  own(s).steals = steals or nil
end
U.done.spare_parts = function(s, j)
  local v = j.machine and U.machine(j.id) or not j.machine and A.by_id(j.id)
  if not v then return end
  local till = W.now() + QUILL.stops + longer(s)
  if j.machine then v.wh.jammed = max(v.wh.jammed or 0, till) end
  v.wh.robbed = till
  if v.creature then
    -- A creature fires its guns itself, each at its own time.
    local body = Creatures.Field.body(v)
    body.guns = body.guns or {}
    for i in ipairs(Creatures.kind(Creatures.of(v)).weapons or {}) do body.guns[i] = { t = till - W.now(), left = 0 } end
  end
  if C.seen(v) then floatyText(v, "A piece is missing") end
  O.say(s, "Nobody will miss it")
end
-- CUSTOM: a gun that doesn't fire for a while. QM checked: QM.AI.fire(who, "hold") isn't saved and the group's own rule replaces it.
-- A helper could be: a buff number that stops a soldier's gun.
W.on("ready", function()
  for _, name in ipairs({ "weaponFiring", "weaponFiring2" }) do
    local game = _G[name]
    _G[name] = function(i, ...)
      local s = player.deployedTroops[i]
      if s and s.wh and on(s.wh.robbed) then return end
      return game(i, ...)
    end
  end
end, OWNER)

-- Sister Toll: quicker than other medics, and nobody near her dies for a while. -------------------------------------------
O.steps[#O.steps + 1] = function(s, o, now)
  local j = is(s, "toll") and o.job
  if not j or j.what ~= "raise" or j.takes == TOLL.takes then return end
  j.takes = TOLL.takes
  if j.ready then j.ready = min(j.ready, now + j.takes) end
end
local raised = U.done.raise
U.done.raise = function(s, j)
  if not is(s, "toll") then return raised(s, j) end
  local m = A.by_id(j.id)
  if not (m and A.raise(m, TOLL.share, s)) then return end
  own(s).saved = (own(s).saved or 0) + 1
  O.say(s, "That's " .. own(s).saved)
  if O.seen(m) then QM.Particles.spawn("wh_up", m.x, m.y) end
end
local function kept(s)
  local toll = find("toll", s.faction)
  return toll ~= nil and on(own(toll).not_yet) and apart(s, toll) <= TOLL.reach
end
C.skill("toll", "litany", {
  aim = "none", cooldown = 60, reach = function() return TOLL.reach end,
  run = function(s)
    own(s).not_yet = W.now() + TOLL.lasts + longer(s)
    O.hear("buffSound", s)
    O.say(s, "Not yet!")
  end,
  want = function(g, view)
    local s = first(g, "not_yet")
    if not s or close(view, s, 500) < 3 then return end
    local n, hurt = 0, 0
    A.near(s.x, s.y, TOLL.reach, function(m)
      n = n + 1
      if m.health < m.maxHealth * 0.6 then hurt = hurt + 1 end
    end, g.side)
    if n >= 4 then return min(1, 0.4 + hurt / n) end
  end,
})

-- Every wound, before characters.lua asks whether it would be the last.
QM.Damage.on(function(s, amount)
  if not s.wh then return end
  if is(s, "holt") and on(own(s).behind) then amount = amount * HOLT.takes end
  if s.health > 11 and s.health - amount < 11 and kept(s) then
    if C.seen(s) and not s.wh.kept then floatyText(s, "Not yet") end
    s.wh.kept = true
    return s.health - 11
  end
  return amount
end, OWNER)

-- Sergeant Okoro: nobody of his is pinned, and they go through a building together. ---------------------------------------
C.tick("okoro", function(s, p)
  local g, mine = G.of(s), {}
  for _, m in ipairs(g and G.men(g) or { s }) do
    if O.guard(m) and m.weapon then
      mine[tostring(m.id)] = true
      O.hold(m, "never_pinned", true)
      if m.pinned == 1 then O.unpin(m) end
    end
  end
  for id in pairs(p.men or {}) do
    local m = not mine[id] and A.by_id(tonumber(id))
    if m then O.hold(m, "never_pinned", false) end
  end
  p.men = mine
end)
C.fallen.okoro = function(s)
  for id in pairs(own(s).men or {}) do
    local m = A.by_id(tonumber(id))
    if m then O.hold(m, "never_pinned", false) end
  end
  own(s).men = nil
end
local WINDOWS = { { 0.25, 0 }, { 0.75, 1 }, { 1, 0.5 }, { 0, 0.5 }, { 0.75, 0 }, { 0.25, 1 } }
local frag = U.throw("frag_grenade")
C.skill("okoro", "clear_it", {
  aim = "ground", range = OKORO.range, cooldown = 60,
  can = function(_, x, y) return U.near_shelter(x, y) ~= nil end,
  run = function(s, x, y)
    local b, g, ids = U.near_shelter(x, y), G.of(s), {}
    if g and (g.order or g.march) then G.stop(g) end
    local men = {}
    for _, m in ipairs(g and G.men(g) or { s }) do
      if O.guard(m) and m.weapon and m.pinned == 0 then men[#men + 1], ids[#ids + 1] = m, m.id end
    end
    for _, m in ipairs(men) do
      A.busy(m, OKORO.waits)
      O.face(m, { x = b.x + b.width / 2, y = b.y + b.length / 2 })
      O.pose(m, "aim", OKORO.waits - 0.3)
    end
    for i, w in ipairs(WINDOWS) do
      frag(men[(i - 1) % #men + 1], max(b.x + 25, min(b.x + b.width - 25, b.x + b.width * w[1])), max(b.y + 25, min(b.y + b.length - 25, b.y + b.length * w[2])))
    end
    O.later(OKORO.waits, "everyone_in", { men = ids, x = b.x + b.width / 2, y = b.y + b.length / 2 })
    O.hear("whistle", s)
    O.say(s, "Everyone in!")
  end,
  want = function(g, view)
    local s = first(g, "everyone_in")
    for _, e in ipairs(s and #G.men(g) >= 3 and view.seen or {}) do if apart(s, e) < OKORO.range and U.shelter(e.x, e.y) then return 1, e.x, e.y end end
  end,
})
function O.later_do.everyone_in(j)
  for _, id in ipairs(j.men) do
    local m = A.by_id(id)
    if m and A.fit(m) and U.near_shelter(j.x, j.y) then A.skill("clear_it").run(m, j.x, j.y) end
  end
end

-- What is drawn. --------------------------------------------------------------------------------------------------------
local g_ = love.graphics
W.on("ready", function()
  QM.Camera.on_map(function()
    if not W.side("allied") then return end
    local now = W.now()
    for _, side in ipairs({ "allied", "axis" }) do
      local holt, toll = find("holt", side), find("toll", side)
      if holt and on(own(holt).behind) and C.seen(holt) then
        g_.setLineWidth(3)
        for i = 0, 2 do
          -- Rings that close in on him: this is where they aim.
          local k = 1 - (now * 0.7 + i / 3) % 1
          g_.setColor(1, 0.35, 0.2, 0.7 * (1 - k))
          g_.circle("line", holt.x, holt.y, 18 + 90 * k)
        end
      end
      if toll and on(own(toll).not_yet) and C.seen(toll) then
        g_.setColor(1, 0.9, 0.6, 0.1)
        g_.circle("fill", toll.x, toll.y, TOLL.reach)
        g_.setColor(1, 0.9, 0.6, 0.6 + 0.2 * sin(now * 4))
        g_.setLineWidth(2)
        g_.circle("line", toll.x, toll.y, TOLL.reach)
      end
    end
    local jam = W.state.jam
    local pell = jam and on(jam.till) and A.by_id(jam.by)
    if pell and C.seen(pell) then
      g_.setLineWidth(2)
      for i = 0, 3 do
        local k = (now * 0.8 + i / 4) % 1
        g_.setColor(0.6, 0.85, 1, 0.6 * (1 - k))
        g_.arc("line", "open", pell.x, pell.y, 20 + 160 * k, i * 1.6 + now, i * 1.6 + now + 1.1)
      end
    end
    -- A crossed-out circle over whatever misses a piece.
    local function robbed(v, y)
      if not (v.wh and on(v.wh.robbed) and v.dead ~= 1 and C.seen(v)) then return end
      g_.setColor(1, 0.6, 0.2, 0.95)
      g_.setLineWidth(2)
      g_.circle("line", v.x, v.y - y, 8)
      g_.line(v.x - 6, v.y - y + 6, v.x + 6, v.y - y - 6)
    end
    for _, v in ipairs(player.deployedVehicles) do robbed(v, 60) end
    for _, side in ipairs({ "allied", "axis" }) do for _, s in ipairs(A.all(side)) do robbed(s, 34) end end
    g_.setColor(1, 1, 1)
  end, OWNER)
end, OWNER)
