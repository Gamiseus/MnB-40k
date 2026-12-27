-- What is heard: our cues, how many of them play at once, whose voice speaks in a battle, and who calls which cue.
-- The cues themselves are in lua/sounds/cues.lua.
--
--   W.sounds.play(name, volume, pitch)      a cue, or else a sound of the game's by its name. False: nothing was started
--   W.sounds.at(name, spot, volume, pitch)  the same, quieter with the distance of spot.x, spot.y from the middle of the screen, and
--                                           from the side it is on
--   W.sounds.far(name, spot, volume)        the same for a warning, which is heard across the whole map
--   W.sounds.hear(name, volume, pitch, spot)   what play does for this window only; the other players of a co-op battle don't hear it
--   W.sounds.share(battle, names)           lua/coop.lua, once: from now on the others hear what is played
--   W.sounds.peak(name)                     seconds from a cue's beginning to where it is loudest, for what has to be on time
--   W.sounds.weapon(id)                     the global that has a weapon's shot, for whoever plays _G[name]:clone() as the game does
--   W.sounds.page(look)                     a page has been opened, or the battle before it was won or lost
--   W.sounds.heard                          nil, or a table that counts what is started, by name
local W = _G.MnB40k
local MOD, OWNER = "mud_and_blood_40000", W.id("sounds")
local C = require(MOD .. "/sounds/cues")
local M = {}
local min, max, random = math.min, math.max, love.math.random

local MOST = 36                    -- of ours at once. LÖVE can play 64, and the game has steps, hits and engines of its own
local QUIET = 0.04                 -- what is quieter than this isn't started

-- The cues' sounds. -----------------------------------------------------------------------------------------------------
local cues = {}                    -- by name: the cue with its layers, each { sources, volume, pitch, delay }
local folders = {}
local function files_of(folder)
  if not folders[folder] then
    folders[folder] = {}
    for _, file in ipairs(QM.Files.list(MOD, "sounds/" .. folder)) do
      local base, kind = file:match("^(.+)%.(%w+)$")
      if kind == "wav" or kind == "ogg" then folders[folder][base] = file end
    end
  end
  return folders[folder]
end
local function files(path)
  local folder, name = path:match("^(.*)/([^/]+)$")
  local all, out = files_of(folder), {}
  local function add(file)
    if not file then return false end
    local full = "sounds/" .. folder .. "/" .. file
    local ok, source = pcall(function()
      return love.audio.newSource(love.sound.newSoundData(love.filesystem.newFileData(QM.Files.read(MOD, full), full)), "static")
    end)
    if ok then out[#out + 1] = source else W.log("%s can't be read: %s", full, source) end
    return true
  end
  add(all[name])
  local n = 1
  while add(all[name .. n]) do n = n + 1 end
  return out[1] and out
end
-- The game's sounds of a name: the one, or its whole set.
local function games(names)
  local out = {}
  for _, name in ipairs(type(names) == "table" and names or { names }) do
    local info = QM.Sounds.find(name)
    for i = 1, info and info.set and info.count or 1 do out[#out + 1] = rawget(_G, info and info.set and name .. i or name) end
  end
  return out[1] and out
end
local function load_cue(name, def)
  local own = def.file and files(def.file)
  local layers = own and { { own, def.volume or 1, def.pitch or 1, 0 } } or {}
  for _, l in ipairs(own and {} or def.game or {}) do
    local sources = games(l[1])
    if sources then layers[#layers + 1] = { sources, l[2] or 1, l[3] or 1, l[4] or 0 } end
  end
  cues[name] = { name = name, own = own ~= nil, layers = layers, most = def.most or 4, cut = not own and def.cut, gap = def.gap or 0.03, voice = def.voice, last = -9, loud = 0 }
end

-- Playing. --------------------------------------------------------------------------------------------------------------
local playing = {}                 -- { cue, volume, from, sources, waits }
local clock = love.timer.getTime
-- With the co-op, each cue goes to the other players by its name and spot, and the recordings it is made of here don't go as well.
local coop
local function sound(s)
  if not coop then return s:play() end
  local unheard, own = coop.unheard, coop.localSound
  coop.unheard, coop.localSound = true, W.watching or own
  s:play()
  coop.unheard, coop.localSound = unheard, own
end
local TOGETHER = 400               -- of one cue in a moment, two that are nearer to each other than this are one to somebody far away
local HERE = { click = true, page = true }        -- what the pages of this window sound like
local function send(name, place, volume, pitch)
  local cue = coop and not W.watching and cues[name]
  if not cue or HERE[name:match("^%a+")] then return end
  local now, x, y = clock(), place and place.x or 0, place and place.y or 0
  if cue.sent and now - cue.sent < cue.gap and (cue.x - x) ^ 2 + (cue.y - y) ^ 2 < TOGETHER ^ 2 then return end
  cue.sent, cue.x, cue.y = now, x, y
  coop.cue(MOD, name, place, volume or 1, pitch or 1)
end
local function still(p)
  if p.waits then return true end
  for _, s in ipairs(p.sources) do if s:isPlaying() then return true end end
  return false
end
local function stop(i)
  for _, s in ipairs(playing[i].sources) do s:stop() end
  table.remove(playing, i)
end
-- From the left or the right, by where it is on the screen. Only a recording in mono can come from somewhere.
local ASIDE = 0.85                 -- at the edge of the screen and beyond
local function aside(source, spot)
  if not spot or source:getChannelCount() ~= 1 then return end
  local left, right = QM.Camera.to_map(0, 360), QM.Camera.to_map(1280, 360)
  local p = max(-1, min(1, (spot.x - (left + right) / 2) / ((right - left) / 2))) * ASIDE
  source:setRelative(true)
  source:setPosition(p, 0, -math.sqrt(1 - p * p))
end
local function start(cue, volume, pitch, spot)
  if cue.voice then volume = volume * (W.option("voices") or 100) / 100 end
  local now = clock()
  if volume < QUIET or not cue.layers[1] then return false end
  if now - cue.last < cue.gap and (volume <= cue.loud or cue.gap > 0.03) then return false end
  -- Whatever has ended makes room, then the quietest: of its own kind when that is full, of all when everything is.
  local same, own_quiet, quiet = 0, nil, nil
  for i = #playing, 1, -1 do
    if not still(playing[i]) then table.remove(playing, i) end
  end
  for i, p in ipairs(playing) do
    if not quiet or p.volume < playing[quiet].volume then quiet = i end
    if p.cue == cue then
      same = same + 1
      if not own_quiet or p.volume < playing[own_quiet].volume then own_quiet = i end
    end
  end
  local out = same >= cue.most and own_quiet or #playing >= MOST and quiet
  if out then
    if playing[out].volume >= volume then return false end
    stop(out)
  end
  cue.last, cue.loud = now, volume
  local p = { cue = cue, volume = volume, from = now, sources = {} }
  pitch = (pitch or 1) * (0.95 + random() * 0.1)
  for i, l in ipairs(cue.layers) do
    local s = l[1][random(#l[1])]:clone()
    s:setLooping(false)
    s:setVolume(max(0, min(1, l[2] * volume)))
    s:setPitch(l[3] * pitch)
    aside(s, spot)
    p.sources[i] = s
    if l[4] > 0 then
      p.waits = p.waits or {}
      p.waits[#p.waits + 1] = { source = s, at = now + l[4] }
    else sound(s) end
  end
  playing[#playing + 1] = p
  if M.heard then M.heard[cue.name] = (M.heard[cue.name] or 0) + 1 end
  return true
end
-- Late layers begin, and what is cut short fades.
local FADE = 0.2
local function frame()
  local now = clock()
  for i = #playing, 1, -1 do
    local p = playing[i]
    for k = p.waits and #p.waits or 0, 1, -1 do
      if now >= p.waits[k].at then
        sound(p.waits[k].source)
        table.remove(p.waits, k)
      end
    end
    if p.waits and not p.waits[1] then p.waits = nil end
    local over = p.cue.cut and now - p.from - p.cue.cut or 0
    if over >= FADE then stop(i)
    elseif over > 0 then
      for k, s in ipairs(p.sources) do s:setVolume(max(0, min(1, p.cue.layers[k][2] * p.volume)) * (1 - over / FADE)) end
    end
  end
end

-- The longer somebody has been in the war, the less he says: this is the chance for each rank that he answers an order aloud.
local ANSWERS = { 1, 0.75, 0.5, 0.25 }
local function says_nothing(cue)
  if cue.name ~= "guard_answer" then return false end
  local g = W.hands and W.hands.selected()[1]
  local s = g and g.leader and W.army.by_id(g.leader)
  return s ~= nil and s.wh ~= nil and random() > (ANSWERS[s.wh.level or 1] or 1)
end
function M.hear(name, volume, pitch, spot)
  if (volume or 1) >= QUIET then W.hints.heard(name, spot) end
  if cues[name] then return start(cues[name], volume or 1, pitch, spot) end
  local source = QM.Sounds.play(name, volume)
  if source and pitch then source:setPitch(pitch) end
  return source ~= nil
end
function M.play(name, volume, pitch)
  send(name, nil, volume, pitch)
  return M.hear(name, volume, pitch)
end
function M.at(name, spot, volume, pitch)
  send(name, spot, volume, pitch)
  local loud = stepScale(spot) * (volume or 1)
  return loud > 0 and M.hear(name, loud, pitch, spot)
end
function M.far(name, spot, volume)
  send(name, { x = spot.x, y = spot.y, k = "e" }, volume)
  local x, y = QM.Camera.to_map(640, 360)
  return M.hear(name, max(0.08, 1 - math.sqrt((spot.x - x) ^ 2 + (spot.y - y) ^ 2) / 2200) * volume, nil, spot)
end

function M.peak(name) return C[name] and cues[name] and cues[name].own and C[name].peak or 0 end

-- What stands in a global of the game's: it is cloned, gets a volume and is played, as a source is. How loud it will be is
-- known only then, and so whether there is room for it.
local Stand = {}
local shooter                      -- whose shot the game is firing
local function nothing() return false end
Stand.__index = function(_, key) return Stand[key] or nothing end
local function stand(cue, volume, pitch) return setmetatable({ cue = cue or false, times = volume or 1, high = pitch or 1, loud = 1, bent = 1, place = false }, Stand) end
function Stand:clone() return stand(self.cue, self.times, self.high) end
function Stand:setVolume(v)
  self.loud = v
  self.place = coop and coop.takePlace(v) or false              -- the game has just asked how loud it is at a spot
end
function Stand:getVolume() return self.loud end
function Stand:setPitch(p) self.bent = p end
function Stand:play()
  if not self.cue or says_nothing(self.cue) then return false end
  send(self.cue.name, self.place or nil, self.place and self.times or self.loud * self.times, self.high * self.bent)
  return start(self.cue, self.loud * self.times, self.high * self.bent, shooter)
end

function Stand:at(spot)
  if not self.cue then return false end
  send(self.cue.name, spot, self.times, self.high)
  return start(self.cue, stepScale(spot) * self.times, self.high, spot)
end

function M.weapon(id) return "sound_wh_" .. id end
local function load_weapons()
  for id, def in pairs(C.weapons) do
    local own = "weapon_" .. id
    load_cue(own, { file = "weapons/" .. id, most = C[def[1]] and C[def[1]].most })
    local mine = cues[own].layers[1] ~= nil
    -- A family's own file has its name, and nobody bends it for the weapon it is named after.
    _G[M.weapon(id)] = mine and def[1] ~= id and stand(cues[own]) or stand(cues[def[1]], def[2], def[3])
  end
end
-- CUSTOM: every weapon that is made gets its sound here, from the hook in lua/sounds/hook.lua. QM checked: `sound` of [[weapons]]
-- takes a file or a game sound's name, and stops at nothing: with 200 rifles there are 200 sources. A helper could be a limit
-- for each sound, near ones first.
function M.arm(gun)
  local id = type(gun.tag) == "string" and gun.tag:match("^wh_(.+)$")
  if id and C.weapons[id] then gun.sound = M.weapon(id) end
end

-- Voices. ---------------------------------------------------------------------------------------------------------------
-- CUSTOM: whose voice each of the game's lines has, for one battle. QM checked: [voices] and [sound_lines] hold for the whole
-- session. A helper could be QM.Sounds.voices(side, lines), and nil to give the game's back.
local lines                        -- the game's sounds to stand in for: { name, what for (nil: nothing of ours), side } or { name, small }
local kept
local function list_lines()
  lines = {}
  local what = {}
  for occasion, sets in pairs(C.occasions) do for set in sets:gmatch("%S+") do what[set] = occasion end end
  local speech = {}
  for name in C.speech:gmatch("%S+") do speech[name] = true end
  for _, s in ipairs(QM.Sounds.catalogue()) do
    local folder = tostring(s.slot):match("vo/(%a+)")
    if tostring(s.slot):find("vo/", 1, true) or speech[s.name] then
      for i = 1, s.set and s.count or 1 do
        lines[#lines + 1] = { name = s.set and s.name .. i or s.name, what = what[s.name], side = folder == "axis" and "axis" or "allied" }
      end
    end
  end
  -- The small noises are kept as they are, but for how many there are.
  for set in C.small.sets:gmatch("%S+") do
    local info = QM.Sounds.find(set)
    if info then
      load_cue(set, { game = { { set, 1 } }, most = C.small.most })
      for i = 1, info.set and info.count or 1 do lines[#lines + 1] = { name = info.set and set .. i or set, small = set } end
    end
  end
end
local function give_back()
  for name, source in pairs(kept or {}) do _G[name] = source end
  kept = nil
end
-- Whose voice an army has: its own, or the one its pack asks for.
local function voice(side) return W.armies[W.side(side).army].voice or W.side(side).army end
local function give_voices()
  give_back()
  kept = {}
  for _, l in ipairs(lines) do
    local speaks = l.what and C.speaks[voice(l.side)]
    local cue = l.small or speaks and speaks[l.what]
    kept[l.name] = _G[l.name]
    _G[l.name] = stand(cue and cues[cue])
  end
end
--- What Orks say above their heads they also shout. lua/orks.lua calls it with the line's id.
local ALOUD = { bellow = "ork_bellow", waaagh = "ork_bellow" }
function W.voice(s, id)
  local unit = W.army.unit(s)
  M.at(ALOUD[id] or "ork_shout", s, 1, unit and max(0.8, min(1.7, 1 / (unit.scale or 1) ^ 1.5)))
end

-- Who calls what. -------------------------------------------------------------------------------------------------------
local function middle(side)
  local x, y, n = 0, 0, 0
  for _, s in ipairs(W.army.all(side)) do x, y, n = x + s.x, y + s.y, n + 1 end
  return { x = x / max(1, n), y = y / max(1, n) }
end
W.on("card_played", function(side, _, x, y)
  local call = "call_" .. W.side(side).army
  if side == "allied" then M.play(call, 0.8) else M.at(call, x and { x = x, y = y } or middle(side), 0.6) end
end, OWNER)
W.on("waaagh_stage", function(side, stage) M.play("waaagh_stage", side == "allied" and 0.3 + stage * 0.2 or 0.15 + stage * 0.12, 0.9 + stage * 0.08) end, OWNER)
W.on("waaagh", function(side, what, g)
  if what == "on" then M.play("ork_waaagh", 1)
  elseif what == "over" then M.at("ork_grunt", middle(side), 0.8) end
end, OWNER)
W.on("shadow", function()
  -- The whole battle is muffled until it falls: lua/swarm.lua, hush.
  W.after(max(0, W.state.swarm.shadow.falls - W.now()) + 0.1, function() M.play("shadow", 1) end, OWNER)
end, OWNER)
W.on("redoubt_wave", function() M.play("wave_" .. voice("axis"), 0.8) end, OWNER)

-- The game starts an engine for each vehicle, a source in a global of its own. Ours is that one bent, or a recording in its place.
local tuned = setmetatable({}, { __mode = "k" })
local engines = {}
local function engine_of(id)
  if engines[id] == nil then engines[id] = files("vehicles/engine_" .. id) or false end
  return engines[id] and engines[id][1]
end
function M.share(battle, names)
  coop = battle
  -- A loop is sent by the name of the global it stands in on every machine.
  for file in pairs(files_of("vehicles")) do
    local id = file:match("^engine_(.+)$")
    local engine = id and engine_of(id)
    if engine then
      local name = "sound_wh_engine_" .. id
      _G[name], names[engine] = engine, name
    end
  end
end
W.every(1, function()
  for _, v in ipairs(player.deployedVehicles) do
    local id = v.wh and not tuned[v] and v.wh.unit
    if id then
      tuned[v] = true
      local own = engine_of(id)
      for loop in C.loops:gmatch("%S+") do
        local source = rawget(_G, loop .. v.id)
        if source and own then
          local engine = own:clone()
          engine:setLooping(true)
          engine:setVolume(source:getVolume())
          if source:isPlaying() then engine:play() end
          source:stop()
          _G[loop .. v.id] = engine
        elseif source then source:setPitch(C.engines[id] or C.engines[W.units[id] and W.units[id].army or W.data("vehicles")[id].army] or 1) end
      end
    end
  end
end, OWNER)

-- What a battle came to is heard when the page after it opens, in place of the game's own tune for it.
local ended
W.on("battle_over", function(result)
  ended = (result.outcome == "win" and "win_" or "loss_") .. voice("allied")
end, OWNER)
function M.page(look)
  if ended then
    love.audio.stop()
    M.play(ended, 0.9)
  else M.play("page_" .. look, 0.7) end
  ended = nil
end

local use = W.army.use
function W.army.use(s, id, ...)
  local done = use(s, id, ...)
  local def = done and C.skills[id]
  if def then M.at(def[1], s, def[2], def[3]) end
  return done
end

-- The game's own sound of a blow says nothing of what it was struck with.
QM.Damage.on(function(s, amount, source)
  local by = source.kind == "melee" and source.by
  local unit = by and by.wh and W.army.unit(by)
  if unit then
    local id = not by.creature and by.weapon and W.shots.blade(by):match("^wh_(.+)$") or unit.weapon
    if C.weapons[id] then _G[M.weapon(id)]:at(s) end
  end
  return amount
end, OWNER)

local OURS = "^" .. MOD .. ":(.+)$"
local function wrap_blasts()
  local blast = createExplosion
  function _G.createExplosion(tag, x, y, ...)
    local id = type(tag) == "string" and tag:match(OURS)
    local def = id and C.blasts[id]
    if def then M.at(def[1], { x = x, y = y }, def[2], def[3]) end
    return blast(tag, x, y, ...)
  end
end

-- The game plays a shot without saying whose it is.
local function wrap_shots()
  local function done(...) shooter = nil return ... end
  for _, name in ipairs({ "weaponFiring", "weaponFiring2" }) do
    local game = _G[name]
    _G[name] = function(i, ...)
      shooter = player.deployedTroops[i]
      return done(game(i, ...))
    end
  end
end

-- A voice for the creatures whose files give them none.
local function creature_voices()
  -- The framework plays sound lines by name. One from Lua, because [sound_lines] takes none that replaces no sound of the game's.
  for name in pairs(files_of("creatures")) do
    local set = name:match("^(%a+)1$")
    local paths, n = {}, 1
    while set and folders.creatures[set .. n] do
      paths[n] = { path = QM.Files.path(MOD, "sounds/creatures/" .. folders.creatures[set .. n]) }
      n = n + 1
    end
    if paths[1] then QM.Sounds.line(W.id(set), { files = paths }, MOD, MOD) end
  end
  for id, unit in pairs(W.units) do
    local kind = unit.army == "tyranids" and Creatures.kind(W.id(id))
    if kind and not kind.voice then
      local health = unit.hp or 100
      local voice = {}
      for what, v in pairs(C.creatures[health < 100 and "small" or health < 400 and "middle" or "large"]) do
        voice[what] = { W.id(v[1]), v[2], pitch = { v[3] * 0.9, v[3] * 1.1 }, every = what == "idle" and 9 or what == "hurt" and 1 or 0, chance = what == "idle" and 0.4 or 1 }
      end
      Creatures.tune(W.id(id), { voice = voice }, W.id("voices"))
    end
  end
end

W.on("ready", function()
  for name, def in pairs(C) do if type(def) == "table" and (def.file or def.game) then load_cue(name, def) end end
  load_weapons()
  list_lines()
  wrap_blasts()
  wrap_shots()
  if Creatures then creature_voices() end
end, OWNER)
W.on("battle_start", give_voices, OWNER)
QM.Events.on("battle_end", give_back, MOD)
local update = love.update
function love.update(...)
  frame()
  return update(...)
end

return M
