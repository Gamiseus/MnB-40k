-- The characters of the stories on the field: who each is there, and what makes them hard to lose. What each of them can do is in
-- characters/guard.lua, characters/orks.lua and characters/tyranids.lua, their numbers and skills in data/characters.lua, and which unit
-- each stands on in the pack's `characters`: he has that unit's look, trait and skills, and one skill more, which comes first.
--
-- No wound kills a character: he goes down. Anybody who gets to him can get him up, once in a battle. After that he is out until it's over.
-- soldier.wh.character is his id, soldier.wh.out is true from then on, and soldier.wh.person is what these files remember of him.
-- In the result whoever was down is "wounded", also when he stands again, and then marks.up_again says so. "missing": he was left lying.
local W = MnB40k
local A, G = W.army, W.groups
local C = {}
local MOD, OWNER = "mud_and_blood_40000", W.id("characters")
local max, min, sin, sqrt, pi = math.max, math.min, math.sin, math.sqrt, math.pi

-- The numbers. Distances in pixels, times in seconds. -------------------------------------------------------------------
local HELP = { comes = 260, near = 60, takes = 4, share = 0.25 }     -- comes: from how far off somebody goes to him by himself
local STEP = 0.5
local DOWN = 10                        -- the game's: from here on somebody lies there
C.ONCE = 1e6                           -- the cooldown of what can be done once in a battle

-- Who they are. ---------------------------------------------------------------------------------------------------------
-- W.units[id] finds them, and pairs(W.units) doesn't list them, like the monsters. `base`: the unit he is to everybody else.
local rows = getmetatable(W.units).__index
for _, pack in pairs(W.armies) do
  for id, more in pairs(pack.characters or {}) do
    local base, unit = W.units[more.unit], {}
    for k, v in pairs(W.data("characters")[id]) do unit[k] = v end
    unit.base, unit.look, unit.class, unit.scale, unit.body = base.id, base.look or base.id, base.class, base.scale, base.body
    unit.node, unit.traits, unit.trait = base.node, base.traits, { text = more.trait }
    unit.skills = { unit.skill, unpack(base.skills or {}) }
    rows[id] = unit
  end
end

--- What these files remember of a soldier. Saved with him.
function C.own(s)
  s.wh.person = s.wh.person or {}
  return s.wh.person
end
local own = C.own
function C.on(till) return till ~= nil and till > W.now() end
function C.is(s, id) return s.wh ~= nil and s.wh.character == id end
function C.apart(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
function C.seen(s) return s.faction == "allied" or (s.flagged or 0) > 0 end
local here = {}                        -- every character on the field as of the last look, those who are down too
--- The character with this id who is fit, on a side.
function C.find(id, side)
  for _, s in ipairs(here) do if C.is(s, id) and s.faction == side and A.fit(s) then return s end end
end
--- fn(s, own, dt) twice a second for a character who is fit.
local ticks = {}
function C.tick(id, fn) ticks[id] = fn end
--- His skill, with the name and the text of the design and the icon of another one until it has its own.
function C.skill(id, icon, def)
  local row = W.data("characters")[id]
  def.name, def.text, def.use, def.level = row.skill.name, row.skill.text, 1, 1
  if def.run then W.skill(row.skill.id, def) end
  W.on("ready", function()
    local prefix = "wh_skills_" .. row.army .. "_"
    _G[prefix .. row.skill.id] = rawget(_G, prefix .. row.skill.id) or rawget(_G, prefix .. icon)
  end, OWNER)
end
--- What happens in place of going down: fn(s, amount, source) gives what is left of the wound.
C.instead = {}
--- And fn(s, by, how) when he has gone down. how: the kind of the last wound.
C.fallen = {}

W.characters = C
for _, name in ipairs({ "guard", "orks", "tyranids" }) do require(MOD .. "/characters/" .. name) end

-- Down in place of dead. ------------------------------------------------------------------------------------------------
-- After all others have had their say about a wound, Modular Creatures too, which joins them when the game has loaded.
local function hold(s, amount, source)
  local id = s.wh and s.wh.character
  if not id or s.dead ~= 0 then return end
  if C.instead[id] then return C.instead[id](s, amount, source) end
  if s.health <= DOWN then return 0 end
  if s.health - amount > DOWN then return end
  own(s).how, own(s).by = source.kind, source.by and source.by.id
  s.noBleed, s.frangibled, s.onFire = 1, 0, 0
  if not s.creature then return s.health - DOWN / 2 end
  -- CUSTOM: a creature that lies wounded. Modular Creatures has it for a whole kind (body.downed) and for nobody alone.
  -- It has Creatures.down(s) for one alone now, which does all of this; give back 0 after it. Creatures.up(s, health) gets it
  -- up again, with a picture, in place of the lines in A.raise below. So this can go.
  Creatures.stop(s)
  Creatures.Body.put(s, 0, "down")
  s.creature.downed, s.creature.burn, s.creature.fall, s.creature.hidden = true, nil, nil, nil
  return s.health - DOWN
end
W.on("ready", function() QM.Damage.on(hold, OWNER) end, OWNER)

local function tell(s, ours, theirs) if s.faction == "allied" then W.missions.say(ours:format(s.name)) elseif theirs then W.missions.say(theirs:format(s.name)) end end
W.on("soldier_down", function(s)
  local id = s.wh.character
  if not id then return end
  local p, g = own(s), G.of(s)
  p.downs, p.helped, p.helper = (p.downs or 0) + 1, nil, nil
  if C.fallen[id] then C.fallen[id](s, p.by and A.by_id(p.by), p.how) end
  if p.downs == 1 then
    tell(s, "%s is down. Anybody who gets there can help.", "%s is down")
    return
  end
  s.wh.out = true
  if g and g.fallen == s.id then g.fallen = nil end
  G.leave(s)
  tell(s, "%s is down again, and out of this battle.", "%s is out of this battle")
end, OWNER)

local raise = A.raise
function A.raise(s, share, by)
  if s.wh.out or not raise(s, share, by) then return false end
  if s.wh.character then
    s.noBleed, s.onFire = 0, 0
    if s.creature then
      s.creature.downed, s.creature.burn = nil, nil
      Creatures.Body.put(s, 0)
    end
    s.wh.marks = s.wh.marks or {}
    s.wh.marks.up_again = true
    tell(s, "%s is up again. That works only once in a battle.")
  end
  return true
end

-- Whoever stands beside him helps, and when nobody does, the nearest who has nothing better to do comes.
local function let_go(m)
  m.wh.busy = nil
  QM.AI.clear(m)
  if m.creature then Creatures.post(m) end
end
local function help(s, dt)
  local p, friend = own(s), nil
  A.near(s.x, s.y, HELP.near, function(m)
    friend = m.pinned == 0 and m.wh ~= nil and m or nil
    return friend ~= nil
  end, s.faction)
  local m = p.helper and A.by_id(p.helper)
  if friend then
    p.helped = (p.helped or 0) + dt
    A.busy(friend, STEP * 2)
    if p.helped < HELP.takes then return end
    p.helped, p.helper = nil, nil
    A.raise(s, HELP.share, friend)
    if m and A.fit(m) then let_go(m) end
    return
  end
  p.helped = p.helped and p.helped > dt and p.helped - dt or nil          -- one who is pushed aside doesn't begin again
  if not (m and A.fit(m) and m.pinned == 0 and C.apart(m, s) < HELP.comes * 1.5) then
    local least
    m = nil
    A.near(s.x, s.y, HELP.comes, function(o, d)
      -- Of a swarm only those who follow somebody: the others stay where they were sent.
      if o.wh and o.pinned == 0 and o.playerControlled ~= 1 and not A.busy(o) and (not o.creature or A.unit(o).follows) and (not least or d < least) then m, least = o, d end
    end, s.faction)
    p.helper = m and m.id
  end
  if not m then return end
  A.busy(m, STEP * 2)
  local o = QM.AI.order(m)
  if not (o and o.move and (o.move.x - s.x) ^ 2 + (o.move.y - s.y) ^ 2 < 100) then
    if m.creature then Creatures.post(m, s.x, s.y, 25) end
    QM.AI.move(m, s.x, s.y, true)
  end
end

W.every(STEP, function(dt)
  here = {}
  for _, s in ipairs(player.deployedTroops) do if s.dead == 0 and s.wh and s.wh.character then here[#here + 1] = s end end
  for _, s in ipairs(here) do
    if A.fit(s) then
      if ticks[s.wh.character] then ticks[s.wh.character](s, own(s), dt) end
      -- What can't be done again has no button any more.
      for i = #(s.wh.carries or {}), 1, -1 do
        if (s.wh.cool and s.wh.cool[s.wh.carries[i]] or 0) > W.now() + C.ONCE / 2 then table.remove(s.wh.carries, i) end
      end
    elseif not s.wh.out then help(s, dt) end
  end
end, OWNER)
-- The game sets fire to somebody who lies there too, and then he gets up and runs about at 5 health for good.
W.every(0, function()
  for _, s in ipairs(here) do
    local p = own(s)
    if s.creature or s.dead ~= 0 then -- Modular Creatures looks after its own
    elseif A.fit(s) then
      if s.onFire == 0 then p.pace = s.speed end
    elseif s.onFire ~= 0 or s.state ~= "dead" then
      if s.onFire ~= 0 then s.speed = p.pace or s.speed end
      s.onFire, s.state, s.moving, s.targetx, s.targety = 0, "dead", 0, s.x, s.y
    end
  end
end, OWNER)
W.on("soldier_in", function(s)
  if not s.wh.character then return end
  here[#here + 1], own(s).pace = s, s.speed
end, OWNER)
W.on("battle_start", function() here = {} end, OWNER)

-- Whoever got up again needs his time afterwards all the same.
W.on("battle_over", function(result)
  for _, b in ipairs(result.people) do
    if b.state == "fit" and b.marks and b.marks.up_again then
      local side = result.sides[b.side]
      b.state, side.alive, side.down = "wounded", side.alive - 1, side.down + 1
    end
  end
end, OWNER)

-- His name, and where he lies. ------------------------------------------------------------------------------------------
W.on("ready", function()
  QM.Draw.at("lights", function()
    if not W.side("allied") then return end
    local g, now = love.graphics, W.now()
    for _, s in ipairs(here) do
      if s.dead == 0 and C.seen(s) then
        local down, p = not A.fit(s), own(s)
        g.setFont(QM.UI.font(16))
        local text = s.name .. (s.wh.out and ", out" or down and ", down" or "")
        g.setColor(0, 0, 0, 0.85)
        g.printf(text, s.x - 119, s.y - 57, 240, "center")
        if down then g.setColor(1, 0.45, 0.35) else g.setColor(1, 0.85, 0.45) end
        g.printf(text, s.x - 120, s.y - 58, 240, "center")
        if down and not s.wh.out then
          g.setLineWidth(3)
          g.setColor(1, 0.3, 0.2, 0.55 + 0.35 * sin(now * 5))
          g.circle("line", s.x, s.y, 26)
          if p.helped then
            g.setColor(0.5, 1, 0.5)
            g.arc("line", "open", s.x, s.y, 31, -pi / 2, -pi / 2 + 2 * pi * min(1, p.helped / HELP.takes))
          end
        end
      end
    end
    g.setColor(1, 1, 1)
  end, OWNER)
end, OWNER)

return C
