-- What scenarios, Standing Orders, The Long Vigil and the live events share while they are played.
local W = MnB40k
local A, G, B = W.army, W.groups, W.battle
local K = W.conditions.kit
local Panel = require("mud_and_blood_40000/modes/panel")
local S = {}
local floor, max, min, sqrt, cos, sin, pi = math.floor, math.max, math.min, math.sqrt, math.cos, math.sin, math.pi
local WATCHED = 160                    -- an enemy this near keeps somebody from his work
local REACH = 45                       -- how near he has to be to a body to pick it up

S.kit, S.Panel = K, Panel
S.rng = W.rng("special")
function S.high() return QM.Camera.height() end
function S.run() return W.missions.now() end
function S.over() return W.state.result ~= nil end
function S.win(text) if not S.over() then B.finish("win", text) end end
function S.lose(text) if not S.over() then B.finish("loss", text) end end
--- One of a table by the player's army, or its plain one: { guard = "...", "..." }.
function S.by(t) return type(t) == "table" and (t[W.side("allied").army] or t[1]) or t end
function S.pack(side) return W.armies[W.side(side).army] end
function S.shuffle(list, rng)
  for i = #list, 2, -1 do
    local k = (rng or S.rng)(i)
    list[i], list[k] = list[k], list[i]
  end
  return list
end

--- How many of a side stand within r of a spot.
function S.count(x, y, r, side)
  local n = 0
  A.near(x, y, r, function() n = n + 1 end, side)
  return n
end
--- How long a side has been at work at a spot: true once it is long enough. No enemy may be near. c.at_work remembers it.
function S.work(c, key, x, y, side, seconds, dt, r)
  c.at_work = c.at_work or {}
  local there = S.count(x, y, r or 70, side) > 0 and S.count(x, y, WATCHED, W.other(side)) == 0
  local got = there and (c.at_work[key] or 0) + dt or nil
  c.at_work[key] = got
  if got and got >= seconds then c.at_work[key] = nil return true end
  return false
end
function S.worked(c, key, seconds) return (c.at_work and c.at_work[key] or 0) / seconds end

--- Asks the player something: def.panels[name](c, m) gives the title, the text and the options. The battle waits.
function S.ask(c, name) c.asks = c.asks or {} table.insert(c.asks, name) end
--- The first thing in a battle: its rules (how, in special.lua), which wait until they have been read.
S.HOW = function()
  local def = W.conditions.rules()
  return { title = W.special.name(def.id):upper(), text = table.concat(def.how, "\n\n"), options = { { label = "Begin" } } }
end
Panel.make("special", function()
  local def, c = W.conditions.rules()
  local name, m = c and c.asks and c.asks[1], S.run()
  if not name or not m then return end
  local view = def.panels[name](c, m)
  for _, o in ipairs(view.options) do
    local run = o.run
    o.run = function()
      table.remove(c.asks, 1)
      if run then run() end
    end
  end
  return view
end)
W.every(0.25, function()
  local _, c = W.conditions.rules()
  if c and c.asks and c.asks[1] and not S.over() and not Panel.showing("special") then Panel.open("special") end
end, W.id("special"))

--- The cheapest unit of an army that can shoot and may be bought.
function S.cheapest(army)
  local best
  for id, u in pairs(W.units) do
    local gun = u.army == army and u.cost and u.weapon and W.weapons[u.weapon]
    if gun and type(gun.range) == "number" and (not best or u.cost < best.cost or u.cost == best.cost and id < best.id) then best = u end
  end
  return best.id
end
--- n people of one unit as entries of ten.
function S.tens(unit, n, more)
  local out = {}
  for i = 1, math.ceil(n / 10) do
    local e = { unit = unit, n = min(10, n - (i - 1) * 10) }
    for k, v in pairs(more or {}) do e[k] = v end
    out[i] = e
  end
  return out
end
--- An army's vehicles on the ground, or its monsters, the cheapest first.
function S.machines(army)
  local out = {}
  for _, v in pairs(W.data("vehicles")) do if v.army == army and v.cost and not v.flies then out[#out + 1] = v end end
  table.sort(out, function(a, b) if a.cost ~= b.cost then return a.cost < b.cost end return a.id < b.id end)
  return out
end
--- The dearest of them for so many points, or the cheapest there is.
function S.machine_for(army, points)
  local best
  for _, v in ipairs(S.machines(army)) do if not best or v.cost <= points then best = v end end
  return best
end
--- What somebody's death says about him: whether he led others.
function S.led(s)
  local g = G.of(s)
  return g ~= nil and g.leader == s.id and #g.members > 1 or W.muster.leads(s.wh.unit, s.wh.origin) and true or false
end
function S.is_psyker(s)
  local u = A.unit(s)
  for _, k in ipairs(u and u.skills or {}) do if tostring(k.id):find("psy") or tostring(k.text):find("sychic") or tostring(k.text):find("mind") then return true end end
  return false
end

-- Bodies that somebody carries. c.fallen has those on the ground: { x, y, side, led, psyker }, and soldier.wh.body what he has on his back.
function S.falls(c, s)
  c.fallen = c.fallen or {}
  if s.wh.body then
    c.fallen[#c.fallen + 1] = s.wh.body
    s.wh.body.x, s.wh.body.y, s.wh.body = s.x, s.y, nil
  end
  if s.y < 9000 then c.fallen[#c.fallen + 1] = { x = floor(s.x), y = floor(s.y), side = s.faction, led = S.led(s), psyker = S.is_psyker(s) or nil } end
  if #c.fallen > 120 then table.remove(c.fallen, 1) end
end
local function lift(p)
  local best, near
  for _, b in ipairs(Panel.bodies()) do
    local d = K.apart(b, p.x, p.y)
    if d < 80 and (not near or d < near) then best, near = b, d end
  end
  if best then best.take() end
end
--- The player's people pick up whoever lies beside them and hand him over within r of a place: gives(body) is called for each.
function S.haul(c, place, r, gives, wants)
  for _, s in ipairs(A.all("allied")) do
    local body = s.wh and s.wh.body
    if body then
      if K.apart(s, place.x, place.y) <= r then
        s.wh.body = nil
        gives(body)
      end
    elseif not s.wh.ride then
      for i, p in ipairs(c.fallen or {}) do
        if K.apart(s, p.x, p.y) <= REACH and K.apart(p, place.x, place.y) > r - 10 and (not wants or wants(p)) then
          s.wh.body = table.remove(c.fallen, i)
          lift(p)
          break
        elseif K.apart(p, place.x, place.y) <= r and (not wants or wants(p)) then
          lift(p)
          gives(table.remove(c.fallen, i))
          break
        end
      end
    end
  end
end
--- Bodies near a side's people that they eat, one for each of them every few seconds: gives(body, s).
function S.eat(c, side, gives)
  for _, s in ipairs(A.all(side)) do
    if (s.wh.full or 0) <= W.now() then
      for i, p in ipairs(c.fallen or {}) do
        if K.apart(s, p.x, p.y) <= 60 then
          s.wh.full = W.now() + 3
          lift(p)
          gives(table.remove(c.fallen, i), s)
          break
        end
      end
    end
  end
end

-- A second enemy. -----------------------------------------------------------------------------------------------------------------
-- The game knows two sides, so the second enemy stands on the player's side while it fights the first one, as in Three-Way War
-- (types/bigger.lua), and nobody commands it. It goes over to the machine when it turns against the player.
local TAG = { allied = "grunt", axis = "axis" }
local function thirds()
  local out = {}
  for _, g in ipairs(G.all()) do if g.third then out[#out + 1] = g end end
  return out
end
function S.is_third(s)
  local g = s.wh and G.of(s)
  return g ~= nil and g.third == true
end
--- Puts a soldier on the other side as he stands.
function S.turn_soldier(s, side)
  s.faction, s.targetPointer, s.aim, s.playerControlled, s.npc = side, 0, 0, 0, side == "axis" and 1 or s.npc
  if not s.creature then s.tag = TAG[side] end
  QM.AI.clear(s)
end
--- c.third = { army, origin, with = the side it stands on }.
function S.second_enemy(c, m, army, origin, points, box)
  c.third = { army = army, origin = origin, with = "allied" }
  W.state.third = army
  local entries = W.modes.last_redoubt.build_force(army, origin, points, { vehicles = 0 })
  local before = #W.state.battle.people
  for i, e in ipairs(entries) do
    local units = { { e.unit, e.n } }
    if e.leader then table.insert(units, 1, { e.leader, 1 }) end
    for _, id in ipairs(e.with or {}) do units[#units + 1] = { id, 1 } end
    if not W.muster.is_vehicle(e.unit) then
      local x, y = K.free(box[1] + (box[3] - box[1]) * ((i * 0.37) % 1), box[2] + (box[4] - box[2]) * ((i - 0.5) / #entries))
      local _, g = m.put("allied", units, x, y, origin)
      if g then g.third, g.still = true, W.now() + 1e6 end
    end
  end
  for i = before + 1, #W.state.battle.people do W.state.battle.people[i].side = "axis" end
end
function S.turn_third(c, side)
  if c.third.with == side then return end
  c.third.with = side
  for _, g in ipairs(thirds()) do
    g.side, g.order = side, nil
    for _, id in ipairs(g.members) do
      local s = A.by_id(id)
      if s then S.turn_soldier(s, side) end
    end
  end
end
--- How many are left: the player's own, the first enemy's and the second one's.
function S.three(c)
  local n = { allied = 0, axis = 0, third = 0 }
  for _, side in ipairs(K.SIDES) do
    for _, s in ipairs(A.all(side)) do
      local who = S.is_third(s) and "third" or side
      n[who] = n[who] + 1
    end
    n[side] = n[side] + W.vehicles.count(side)
  end
  return n
end
--- Its groups go for the nearest of those they fight. Call it every few seconds.
function S.lead_third(c)
  local foe = W.other(c.third.with)
  for _, g in ipairs(thirds()) do
    local x, y = G.centre(g)
    local best, near
    for _, s in ipairs(x and A.all(foe) or {}) do
      local d = not S.is_third(s) and K.apart(s, x, y)
      if d and (not near or d < near) then best, near = s, d end
    end
    if best then
      g.still = nil
      G.order(g, { x = floor(best.x), y = floor(best.y) })
      g.still = W.now() + 1e6
    end
  end
end

-- On the ground and the screen. ---------------------------------------------------------------------------------------------------
local g = love.graphics
S.GOLD, S.RED, S.BLUE, S.GREY = { 1, 0.86, 0.4 }, { 1, 0.4, 0.3 }, W.colours.allied, { 0.75, 0.75, 0.72 }
function S.ring(x, y, r, colour, share)
  g.setLineWidth(3)
  g.setColor(colour[1], colour[2], colour[3], 0.55)
  g.circle("line", x, y, r, 40)
  if share and share > 0 then
    g.setLineWidth(8)
    g.setColor(colour)
    g.arc("line", "open", x, y, r, -pi / 2, -pi / 2 + 2 * pi * min(1, share), 40)
  end
  g.setLineWidth(1)
end
--- A spot with a name, and how far the work there has got.
function S.spot(c, key, p, name, r, seconds, colour)
  S.ring(p.x, p.y, r, colour or S.GOLD, seconds and S.worked(c, key, seconds))
  K.label(name, p.x, p.y - r - 26, colour or S.GOLD)
end
--- Marks over whoever carries a body.
function S.loads()
  for _, s in ipairs(A.all("allied")) do
    if s.wh and s.wh.body then
      g.setColor(0.08, 0.05, 0.05)
      g.ellipse("fill", s.x, s.y - 26, 13, 7)
      g.setColor(0.72, 0.4, 0.34)
      g.ellipse("fill", s.x, s.y - 26, 10, 5)
    end
  end
end
function S.clock(seconds)
  seconds = max(0, math.ceil(seconds))
  return ("%d:%02d"):format(floor(seconds / 60), seconds % 60)
end
--- Everything outside some lights is dark: lights = { { x, y, r }, ... }.
function S.lit(lights, x, y)
  for _, l in ipairs(lights) do if not l.off and (l.x - x) ^ 2 + (l.y - y) ^ 2 <= l.r * l.r then return true end end
  return false
end
--- Whoever stands outside a stretch of the map is taken to its edge.
function S.box_round(x, y, w, h) return { x - w / 2, y - h / 2, x + w / 2, y + h / 2 } end

--- Buildings fall as in Rotten Floors.
S.houses, S.buildings, S.collapse = K.houses, K.buildings, K.collapse
return S
