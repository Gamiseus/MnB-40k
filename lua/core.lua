-- Start-up, the army packs and their checks, each unit's look, and what every file shares.
local W = _G.MnB40k or {}
_G.MnB40k = W
local MOD = "mud_and_blood_40000"

--- QuarterMaster's name for something of ours.
function W.id(name) return MOD .. ":" .. name end

--- One line in the log, with the name of the file that says it.
function W.log(text, ...)
  local file = debug.getinfo(2, "S").short_src:match("([%w_]+%.lua)") or "?"
  print(("[%s] %s: %s"):format("MnB40k", file, select("#", ...) > 0 and text:format(...) or text))
end

--- What the player set in config.toml.
function W.option(id)
  local set = QM.settings and QM.settings[MOD]
  return set and set[id]
end

-- What a battle remembers is player.wh, whichever profile is `player` now. In the player's own career, which has no qmMode, we keep
-- nothing: whoever asks there gets a table that is never saved.
local idle = { state = {}, store = {} }
setmetatable(W, {
  __index = function(_, key)
    if key ~= "state" or not player then return nil end
    if not player.wh then
      if not player.qmMode then return idle.state end
      player.wh = {}
    end
    return player.wh
  end,
  __newindex = function(t, key, value)
    if key == "state" then player.wh = value else rawset(t, key, value) end
  end,
})

--- A table that is saved with the profile, for a mode or a campaign. QM.Save hands out copies, so this is the kept one itself.
-- On the map of a scene `player` is the map's own, and the profile is the one it was opened from.
function W.store(name)
  local from = QM.Scenes.on_map() and QM.Scenes.career() or player
  if not (from.qmMode or from.wh) then
    idle.store[name] = idle.store[name] or {}
    return idle.store[name]
  end
  local key = QM.Save.PREFIX .. MOD
  if not (from[key] and from[key][name]) then
    QM.Save.set(MOD, name, {})
    from = player
  end
  return from[key][name]
end

local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end
--- fn(...), which changes what the open profile keeps of ours: when it fails, all of that is again as it was before.
--- Gives true and its first value, or false and the error.
function W.whole(fn, ...)
  local p, key = player, QM.Save.PREFIX .. MOD
  local was = copy(p[key])
  local ok, out = pcall(fn, ...)
  if not ok and p == player and p.gameState ~= 0 then p[key] = was end
  return ok, out
end

function W.other(side) return side == "allied" and "axis" or "allied" end

--- The army that stands on a side in this battle, or nil in a battle that isn't ours.
function W.side(side)
  local sides = player.wh and player.wh.sides
  return sides and sides[side]
end

-- Events. ---------------------------------------------------------------------------------------------------------------
local handlers = {}
local TRIES = 3                    -- one that fails so many times in a row is left out until the next battle
local failing = {}
local function run(h, name, ...)
  if h.fails == TRIES then return end
  local ok, err = pcall(h.fn, ...)
  if ok then h.fails = nil return end
  h.fails = (h.fails or 0) + 1
  failing[h] = true
  W.log("%s of %s failed%s: %s", name, h.owner or "somebody", h.fails == TRIES and " and is left out for this battle" or "", err)
end

--- Something else that has failed, the function t[key]: the same rule. Whether it is left out now.
local fails, taken = {}, {}
function W.fails(t, key)
  local f = fails[t] or {}
  fails[t] = f
  f[key] = (f[key] or 0) + 1
  if f[key] < TRIES then return false end
  if t[key] ~= nil then taken[#taken + 1] = { t = t, key = key, fn = t[key] } end
  t[key] = nil
  return true
end
local function try_again()
  for h in pairs(failing) do h.fails, failing[h] = nil, nil end
  for _, k in ipairs(taken) do k.t[k.key] = k.fn end
  fails, taken = {}, {}
end

function W.on(event, fn, owner)
  handlers[event] = handlers[event] or {}
  table.insert(handlers[event], { fn = fn, owner = owner })
end
function W.emit(event, ...)
  local list = handlers[event]
  for i = 1, list and #list or 0 do run(list[i], event, ...) end
end

-- The battle's clock. ---------------------------------------------------------------------------------------------------
local tasks, waits = {}, {}

--- fn(dt) every so many seconds of battle.
function W.every(seconds, fn, owner)
  -- Each starts at another point of its period, so that they don't all come in one frame.
  tasks[#tasks + 1] = { fn = fn, owner = owner, period = seconds, left = seconds * (#tasks * 0.618 % 1), since = 0 }
end
--- fn once, so many seconds of battle from now.
function W.after(seconds, fn, owner) waits[#waits + 1] = { fn = fn, owner = owner, left = seconds } end
--- Seconds of battle since it began. Saved with it.
function W.now() return W.state.clock or 0 end

local function tick(dt)
  W.state.clock = W.now() + dt
  for i = 1, #tasks do
    local t = tasks[i]
    t.left, t.since = t.left - dt, t.since + dt
    if t.left <= 0 then
      local since = t.since
      t.left, t.since = math.max(0, t.left + t.period), 0
      run(t, "every " .. t.period .. " s", since)
    end
  end
  for i = #waits, 1, -1 do
    local w = waits[i]
    w.left = w.left - dt
    if w.left <= 0 then
      table.remove(waits, i)
      run(w, "after")
    end
  end
end

-- Chance. ---------------------------------------------------------------------------------------------------------------
local MOST = 2147483647
local function first(name)
  local state = W.state
  state.seed = state.seed or love.math.random(MOST - 1)
  local s = state.seed % MOST
  for i = 1, #name do s = (s * 31 + name:byte(i)) % MOST end
  return s * 48271 % MOST + 1
end
--- A stream of its own from the battle's seed: function(n) gives 1 to n, function() 0 to 1. Saved with the battle.
function W.rng(name)
  return function(n)
    local all = W.state.rng or {}
    W.state.rng = all
    local s = (all[name] or first(name)) * 16807 % MOST
    all[name] = s
    if n then return math.floor(s / MOST * n) + 1 end
    return s / MOST
  end
end

-- Data. -----------------------------------------------------------------------------------------------------------------
local tables = {}
--- What data/<name>.lua returns, or an empty table.
function W.data(name)
  if not tables[name] then
    local path = "data/" .. name .. ".lua"
    local text = QM.Files.read(MOD, path)
    if not text then W.log("%s is missing", path) end
    tables[name] = text and assert(loadstring(text, "@" .. MOD .. "/" .. path))() or {}
  end
  return tables[name]
end

--- What a Lua file of the mod returns, or of another one, or nil when it isn't there. For files that not every copy of the mod has.
function W.file(path, mod)
  local text = QM.Files.read(mod or MOD, path)
  return text and assert(loadstring(text, "@" .. (mod or MOD) .. "/" .. path))() or nil
end

local function sorted(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  return keys
end

local Armies = require(MOD .. "/armies")
W.weapons, W.units = W.data("weapons"), W.data("units")
-- W.units[id] finds the monsters that stand on a soldier as well, with monster = true. pairs(W.units) doesn't list them.
local monsters = {}
for id, row in pairs(W.data("vehicles")) do
  if row.stands_on == "soldier" then
    local unit = {}
    for k, v in pairs(row) do unit[k] = v end
    unit.armour, unit.armour_rear = row.armour.front, row.armour.rear
    monsters[id] = unit
  end
end
setmetatable(W.units, { __index = monsters })
for _, pack in pairs(W.armies) do
  pack.problems = {}
  -- What the pack knows of a unit goes on what the design says of it.
  for name, more in pairs(pack.units) do
    local unit = W.units[name]
    for k, v in pairs(unit and more or {}) do unit[k] = v end
  end
end
for _, all in ipairs({ W.units, monsters }) do
  for id, unit in pairs(all) do
    unit.id, unit.class = id, "wh_" .. id
    unit.scale = unit.scale or W.armies[unit.army].scale or 1
    unit.traits = { unit.trait and unit.trait.id }
  end
end

-- Looks. ----------------------------------------------------------------------------------------------------------------
-- A look is named after its folder, "wh:units/guard/cadian/variants/krieg", with "*1.3" behind it when it is drawn
-- larger than painted. That name stands in soldier.modularVariant, which the save keeps.
local L = {}
W.looks = L
local STATES = { "idle", "aim", "fire", "proneAim", "proneFire", "pinned", "pinCover", "dead" }   -- drawn ahead; the rest when they are seen
for i = 1, 10 do STATES[#STATES + 1] = "reload" .. i end
local WORK = 10                    -- what is done on looks in one frame of a battle: ten pieces cut out, or two pictures drawn
local looks, sheets, queue = {}, {}, {}
local live = false                 -- a frame of this battle has been seen
local steps                        -- how much of it is left in this frame; nil: as much as it takes

-- The mod that has a folder: the army's, "units/guard/cadian".
local function home(folder) return Armies.home(folder:match("^[^/]+/([^/]+)")) end
local listed = {}
local function files(folder)
  if not listed[folder] then
    local set = {}
    for _, name in ipairs(QM.Files.list(home(folder), folder)) do set[name] = true end
    listed[folder] = set
  end
  return listed[folder]
end
local function step(work)
  if not steps then return end
  if steps <= 0 then coroutine.yield() end
  if steps then steps = steps - work end          -- none are left to count when somebody wants it at once
end

-- CUSTOM: Modular Soldiers looks for painted sheets in the usual Mods folder and in no zip. It asks this table when it finds nothing.
-- QM checked: QM.Files (used here) reads both. A helper could be: none, it belongs in Modular Soldiers.
local library = { readModFile = function(mod, path)
  step(path:find("parts.png", 1, true) and WORK or 1)
  local bytes = QM.Files.read(mod, path)
  return bytes and love.filesystem.newFileData(bytes, path:match("[^/]+$"))
end }

-- The poses of a body that is drawn larger or smaller than a man, once for each size.
local function family(scale)
  if scale == 1 then return "allied" end
  local name = "wh_size_" .. scale
  if soldierPoses.FAMILY[name] then return name end
  for _, state in ipairs(soldierPoses.ORDER) do
    local pose = soldierPoses.get(state, "allied")
    if pose then
      local own = {}
      for k, v in pairs(pose) do own[k] = v end
      local size = pose.size or { soldierRig.SIZE, soldierRig.SIZE }
      own.scale, own.size = (pose.scale or 1) * scale, { math.ceil(size[1] * scale), math.ceil(size[2] * scale) }
      soldierPoses[state .. "@" .. name] = own
    end
  end
  soldierPoses.addKit(name, "allied", true)
  return name
end

local body = {}
local function load(look)
  if not files(look.folder)["parts.png"] then
    local frames = {}
    for name in pairs(files(look.folder)) do
      local state = name:match("^(.+)%.png$")
      if state then
        step(3)
        frames[state] = QM.Files.image(home(look.folder), look.folder .. "/" .. name)
      end
    end
    look.frames = frames
    return
  end
  local pieces = sheets[look.folder] or modularSoldiers.painted.load(home(look.folder), look.folder)
  sheets[look.folder] = pieces
  local kit = soldierKits.copy(soldierKits.allied)
  kit.name, kit.images = look.name, pieces
  soldierKits[look.name] = kit
  soldierPoses.addKit(look.name, family(look.scale), true)
  modularSoldiers.addVariant(look.name, "allied", look.name)
  for _, state in ipairs(STATES) do
    step(5)
    body.modularVariant, body.state = look.name, state
    L.painted(body)
  end
end

-- Works on a look, for n pictures or to the end.
local function advance(look, n)
  if look.loaded then return end
  look.job = look.job or coroutine.create(load)
  local was = rawget(_G, "modLibrary")
  steps, _G.modLibrary = n, library
  local ok, err = coroutine.resume(look.job, look)
  steps, _G.modLibrary = nil, was
  if ok and coroutine.status(look.job) ~= "dead" then return end
  look.loaded, look.job = true, nil
  if not ok then
    look.frames = {}
    W.log("%s can't be drawn: %s", look.folder, err)
  end
end

local function known(name)
  if looks[name] then return looks[name] end
  local folder, scale = tostring(name):match("^wh:([^*]+)%*?(.*)$")
  local army = folder and folder:match("^units/([^/]+)")
  if not army or not (files(folder)["parts.png"] or files(folder)["idle.png"]) then return nil end
  looks[name] = { name = name, folder = folder, army = army, scale = tonumber(scale) or 1 }
  return looks[name]
end

--- The name of a unit's look. Soldiers of one unit differ by seed where the art has more than one sheet.
function L.of(unit, origin, seed, scale)
  local look = unit.look or unit.id
  local folder = "units/" .. (look:find("/", 1, true) and look or unit.army .. "/" .. look)      -- "guard/cadian": another army's
  if origin and files(folder .. "/variants")[origin .. "/"] then folder = folder .. "/variants/" .. origin
  else
    local mix = files(folder)["mix/"] and sorted(files(folder .. "/mix")) or {}
    local pick = (seed or 0) % (#mix + 1)
    if pick > 0 then folder = folder .. "/mix/" .. mix[pick]:gsub("/$", "") end
  end
  scale = scale or unit.scale
  return "wh:" .. folder .. (scale ~= 1 and "*" .. scale or "")
end

--- Has the pictures ready: at once before a battle is seen, later a few in each frame. in_time: a few at a time in any case,
--- for whoever calls L.work himself.
function L.want(name, in_time)
  local look = known(name)
  if not look or look.loaded then return end
  if not live and not in_time then advance(look)
  elseif not look.queued then
    look.queued = true
    queue[#queue + 1] = look
  end
end
--- Goes on with the looks that wait, by one step.
function L.work()
  if not queue[1] then return end
  advance(queue[1], WORK)
  if queue[1].loaded then table.remove(queue, 1) end
end
--- How many looks aren't ready yet.
function L.waiting() return #queue end
function L.wear(s, name)
  s.modularVariant, s.qmArt = name, false
  L.want(name)
end

-- Somebody of his army lends his look until a soldier's own is ready.
local function stand_in(look)
  local unit, best = look.folder:match("^units/[^/]+/[^/]+"), nil
  for _, other in pairs(looks) do
    if other.loaded and other.army == look.army then
      if other.folder:find(unit, 1, true) then return other end
      best = best or other
    end
  end
  if best then return best end
  advance(look)
  return look
end
local function picture(look, state)
  if not look.loaded then look = stand_in(look) end
  if look.frames then return look.frames[state] or look.frames.idle end
  body.modularVariant, body.state = look.name, state
  return L.painted(body)
end

local SIDE_OF = {}
for tag in ("allied sarge para french grunt"):gmatch("%a+") do SIDE_OF[tag .. "_dead"] = "allied" end
for tag in ("axis officer ss luft fj jager vg volks feld frie crew"):gmatch("%a+") do SIDE_OF[tag .. "_dead"] = "axis" end
-- The bodies that a map or a wreck puts down are of the armies that fight here. For one without a man's shape there is none.
local nothing
local function dress_body(deco)
  local side = W.side(SIDE_OF[deco.name])
  if not side then return end
  local pack = W.armies[side.army]
  local unit = pack and not pack.creatures and W.units[pack.roles.line]
  deco.modularVariant = unit and L.of(unit, side.origin, math.floor(deco.x)) or false
end

local function wrap_looks()
  L.painted = modularSoldiers.variantFrame
  function modularSoldiers.variantFrame(s)
    local look = s and s.modularVariant and known(s.modularVariant)
    if look then return picture(look, s.state) end
    return L.painted(s)
  end
  local game = modularSoldiers.decoFrame
  function modularSoldiers.decoFrame(deco)
    if deco.modularVariant == nil and SIDE_OF[deco.name] then dress_body(deco) end
    local look = deco.modularVariant and known(deco.modularVariant)
    if look then return picture(look, "dead") end
    if deco.modularVariant == false and W.side("allied") then
      nothing = nothing or love.graphics.newImage(love.image.newImageData(1, 1))
      return nothing
    end
    return game(deco)
  end
end

local function wrap_blood()
  local KEEP = { all = 1, some = 0.35, none = 0 }
  local game = spawnBlood
  function _G.spawnBlood(...)
    if W.side("allied") and love.math.random() > (KEEP[W.option("blood")] or 1) then return end
    return game(...)
  end
end

local machines = {}
--- The pictures of a vehicle, as QM.Vehicles.variant takes them: { images, debris }. Read the first time. Beside the game's
--- parts there are Turret_<gun> for each other gun, and _lBody and _rBody for a walker's steps. A mount is painted in its rider's folder.
function L.vehicle(army, id, origin)
  local look = (W.armies[army].heavies[id] or {}).look or id
  local base = (W.data("vehicles")[id] and "vehicles/" or "units/") .. (look:find("/", 1, true) and look or army .. "/" .. look)
  local folder = origin and files(base .. "/variants")[origin .. "/"] and base .. "/variants/" .. origin or base
  if not machines[folder] then
    local out = { images = {}, debris = {} }
    local parts = { ["body.png"] = "Body", ["turret.png"] = "Turret", ["husk.png"] = "_husk", ["step_left.png"] = "_lBody", ["step_right.png"] = "_rBody" }
    for name in pairs(files(folder)) do
      local part = parts[name] or name:match("^turret_(.+)%.png$") and "Turret_" .. name:match("^turret_(.+)%.png$")
      if part then out.images[part] = QM.Files.image(home(folder), folder .. "/" .. name) end
    end
    out.images.Body = out.images.Body or love.graphics.newImage(love.image.newImageData(1, 1))       -- a mount nobody has painted yet
    for _, name in ipairs(sorted(files(base .. "/debris"))) do
      if name:find("%.png$") then out.debris[#out.debris + 1] = QM.Files.image(home(base), base .. "/debris/" .. name) end
    end
    machines[folder] = out
  end
  return machines[folder]
end

local function known_vehicle(army, id)
  local look = W.armies[army].heavies[id].look or id
  return files("vehicles/" .. (look:find("/", 1, true) and look or army .. "/" .. look))["body.png"]
end

-- The packs' check. -----------------------------------------------------------------------------------------------------
local ROLES = { "line", "leader", "heavy", "at", "scout", "elite", "support" }

-- What an army of another mod names and nothing knows. Without a word its author would look for it for hours.
local function check_guest(pack, bad)
  if pack.broken then bad("lua/%s.lua stopped with an error: %s", pack.id, pack.broken) end
  for _, id in ipairs(sorted(pack.data.units)) do
    local unit = W.units[id]
    if unit.trait and not W.army.trait(unit.trait.id) then bad('nothing says what the trait "%s" of %s does. W.trait("%s", {}) does, in lua/%s.lua.', unit.trait.id, id, unit.trait.id, pack.id) end
    for _, skill in ipairs(unit.skills or {}) do
      if not W.army.skill(skill.id) then bad('nothing says what the skill "%s" of %s does. W.skill("%s", {...}) does, in lua/%s.lua.', skill.id, id, skill.id, pack.id) end
    end
  end
  for _, id in ipairs(sorted(pack.data.cards)) do
    if not W.cards.card(id) then bad('nothing says what the support card "%s" does. W.card("%s", {...}) does, in lua/%s.lua.', id, id, pack.id) end
  end
  for _, id in ipairs(sorted(pack.data.vehicles)) do
    local own, guns = pack.heavies[id], {}
    for _, gun in ipairs(own.guns or {}) do guns[#guns + 1] = gun end
    for _, list in pairs(own.choices or {}) do for _, gun in ipairs(list) do guns[#guns + 1] = gun end end
    for _, gun in ipairs(guns) do if not W.vehicles.arm(gun.weapon) then bad('the vehicle %s has the gun "%s", which vehicles don\'t have. MODDING.md lists those they can have.', id, tostring(gun.weapon)) end end
    if not W.vehicles.paces[pack.data.vehicles[id].pace] then bad('the vehicle %s has the pace "%s", and there is no such pace.', id, pack.data.vehicles[id].pace) end
    if not (known_vehicle(pack.id, id)) then bad("the vehicle %s has no body.png in vehicles/%s/%s.", id, pack.id, own.look or id) end
  end
  for name, group in pairs(pack.muster.groups) do
    for _, list in ipairs({ group.units, group.leaders or {}, group.with or {} }) do
      for _, id in ipairs(list) do if not W.muster.item(id) then bad('the group "%s" names "%s", and there is no such unit.', name, tostring(id)) end end
    end
  end
  for name, lines in pairs(pack.muster.templates) do
    for _, line in ipairs(lines) do for _, id in ipairs(line.units) do if not W.muster.item(id) then bad('the force "%s" names "%s", and there is no such unit.', name, tostring(id)) end end end
  end
end

--- What keeps an army from being picked, a list of sentences.
function W.check(pack)
  local out = {}
  local function bad(text, ...) out[#out + 1] = pack.name .. ": " .. text:format(...) end
  if pack.creatures and not rawget(_G, "Creatures") then
    bad("this army needs the mod Modular Creatures, and it isn't loaded.")
    return out
  end
  if pack.guest then check_guest(pack, bad) end
  for _, role in ipairs(ROLES) do
    local id = pack.roles[role]
    if not id then bad('no unit has the role "%s".', role)
    elseif not (W.units[id] and W.units[id].army == pack.id) then bad('the role "%s" is given to "%s", and there is no such unit.', role, id) end
  end
  for _, id in ipairs(sorted(W.units)) do
    local unit = W.units[id]
    if unit.army == pack.id then
      local gun = {}
      if W.weapons[unit.weapon] then weaponCreator(gun, "wh_" .. unit.weapon) end
      if not unit.weapon then bad("%s has no weapon.", id)
      elseif gun.tag ~= "wh_" .. unit.weapon and not pack.creatures then bad('%s has the weapon "%s", and there is no such weapon.', id, unit.weapon) end
      if pack.creatures then
        if not Creatures.kind(W.id(id)) then bad("%s has no creature.", id) end
      elseif not known(L.of(unit)) then bad("%s has no pictures in units/%s/%s.", id, unit.army, unit.look or id) end
      if (unit.text or "") == "" then bad("%s has no text.", id) end
    end
  end
  return out
end

-- The game draws and prints these for a soldier's class, and stops without them.
local function name_class(unit)
  local class, G = unit.class, _G
  G["spec_" .. class] = G["wh_badges_" .. unit.army .. "_" .. unit.id] or G["wh_badges_" .. (unit.look or ""):gsub("/", "_")] or G["wh_badges_" .. unit.army .. "_" .. (unit.look or "")] or spec_rifle
  G["classFrame_" .. class] = classFrame_rifle
  G["specTxt_" .. class] = unit.text or ""
  for i = 1, 3 do
    local skill = unit.skills and unit.skills[i]
    G[class .. "_skill_" .. i] = skill and G["wh_skills_" .. unit.army .. "_" .. skill.id] or rifle_skill_1
    G[class .. "_skillText_" .. i] = skill and skill.name .. ": " .. (skill.text or "") or ""
  end
end

-- The files. ------------------------------------------------------------------------------------------------------------
for _, name in ipairs({ "coop", "ui", "shots", "speed", "decks", "army", "groups", "vehicles", "mounts", "hints", "hands", "cards", "guard", "orks", "ork_acts", "ork_units", "ork_reinforcements", "ork_klans", "ork_bosses", "kustom", "swarm", "muster", "conditions", "battle", "director", "missions", "campaign_battle", "characters", "story_battles", "modes", "campaign", "world", "freeplay", "hub", "screens", "sounds", "music" }) do
  local ok, file = pcall(require, MOD .. "/" .. name)
  if ok then W[name] = file else QM.Log.error("MnB40k", name .. ".lua is left out: " .. tostring(file), MOD) end
end
Armies.rules()

-- The Tyranids' creatures need Modular Creatures. Without it there are none, and nobody to hear a node.
if Creatures then W.synapse = require("mud_and_blood_40000/synapse") end

-- Start-up and the frame. -----------------------------------------------------------------------------------------------
local function start()
  wrap_looks()
  wrap_blood()
  for _, unit in pairs(W.units) do name_class(unit) end
  for _, id in ipairs(sorted(W.armies)) do
    local pack = W.armies[id]
    pack.problems = W.check(pack)
    for _, problem in ipairs(pack.problems) do QM.Log.warn("MnB40k", problem, MOD) end
  end

  -- CUSTOM: the end of each step of a battle, before it is drawn. The game doesn't take this step while it is paused.
  -- QM checked: QM.Events.after knows whole seconds, and soldier_spawned comes a frame after a new soldier was drawn.
  -- A helper could be: an event battle_step(dt).
  local game, frame = runTime0, { fn = W.army.frame, owner = "army" }
  function _G.runTime0(dt, ...)
    game(dt, ...)
    if player.gameState ~= 0 or not W.side("allied") then return end
    run(frame, "the frame")
    tick(dt)
    L.work()
    live = true
  end
  W.emit("ready")
end

QM.Events.on("battle_start", function()
  live = false
  try_again()
  if W.side("allied") then W.emit("battle_start", not W.state.clock) end
end, MOD)
QM.Events.on("battle_end", function() live, waits = false, {} end, MOD)
QM.Events.on("zone_taken", function(zone, side, from) W.emit("zone_taken", zone, side, from) end, MOD)

--- A frame of somebody else's battle of ours, which this window only shows (lua/coop.lua). nil: it is over.
function W.watch(dt)
  if not dt or not W.side("allied") then
    if W.watching then
      W.watching, live = false, false
      W.emit("watch_over")
    end
    return
  end
  if W.watching then live = true             -- what the first picture needs is loaded at once, as in a battle of his own
  else
    W.watching, live = true, false
    W.emit("watch")
  end
  L.work()
end

--- Called at the end of main.lua: the packs are checked once everything has been loaded.
function W.boot()
  local update, started = love.update, false
  function love.update(...)
    if not started then
      started = true
      start()
    end
    return update(...)
  end
end

return W
