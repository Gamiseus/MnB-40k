-- Music on our pages and in the hubs, one track after another with a pause between. Battles have none.
-- The tracks are files in music/. Without a file its list is shorter, and without any the game's own music goes on.
-- The game's option for music turns ours off as well, and "Music" among this mod's options says how loud it is.
local W = _G.MnB40k
local MOD = "mud_and_blood_40000"
local M = {}
local max, min = math.max, math.min

M.lists = {
  menu = { "menu" },
  freeplay = { "freeplay1", "freeplay2" },
  guard = { "guard1", "guard2" }, orks = { "orks1", "orks2" }, tyranids = { "tyranids1", "tyranids2" },
}
-- Pages with a list of their own. The others keep what is playing: they belong to more than one mode.
local PAGES = {
  front = "menu", armies = "menu", campaign_start = "menu", skirmish = "menu", last_redoubt = "menu", breach_line = "menu", special = "menu", records = "menu",
  war_map = "war", place = "war", briefing = "war", what_changed = "war", came_up = "war", barracks = "war", armoury = "war", garrison = "war", war_so_far = "war", campaign_away = "war",
  hub = "war", hub_people = "war", hub_cards = "war",
}
local PAUSE = 7                    -- seconds without music between two tracks, and while a won or lost battle is heard
local FADE = 1.5                   -- seconds

local list, track, name, loud = nil, nil, nil, 0     -- the list that plays, its source and file, and how far it has faded in
local turn, rest = {}, 0
local held                         -- the game's menu music was playing before ours

local function war()
  local mode = W.modes.campaign
  local c = mode and mode.current and mode.current()
  return c and M.lists[c.army] and c.army or "menu"
end
-- Which list belongs here, nil for none. false: not on a page or in a place of ours at all.
local function wanted()
  if QM.Scenes.on_map() then
    local id = (QM.Scenes.current() or {}).id or ""
    return id:find("hub_", 1, true) and war() or id:find(MOD, 1, true) and "freeplay" or nil
  end
  if player.gameState == 0 then return nil end
  if not W.ui.showing() then return false end
  local id = W.ui.current() or ""
  if id:find("^freeplay") then return "freeplay" end
  local what = PAGES[id]
  return what == "war" and war() or what or list or "menu"
end

local function start(of)
  local names = M.lists[of]
  for _ = 1, #names do
    turn[of] = (turn[of] or 0) % #names + 1
    local file = "music/" .. names[turn[of]] .. ".ogg"
    local ok, source = pcall(function() return love.audio.newSource(love.filesystem.newFileData(QM.Files.read(MOD, file), file), "stream") end)
    if ok then
      track, name, loud = source, names[turn[of]], 0
      track:setVolume(0)
      track:play()
      return true
    end
  end
end
local function stop()
  if track then track:stop() end
  track, name, loud = nil, nil, 0
end
local function the_games(on)
  if type(mnbMusic) ~= "userdata" then return end
  if on then
    if held and player.option_music == 1 and not mnbMusic:isPlaying() then mnbMusic:play() end
    held = nil
  elseif mnbMusic:isPlaying() then
    mnbMusic:pause()
    held = true
  end
end

--- What plays now: the list and the file, or nil.
function M.playing() if track then return list, name end end

local function frame(dt)
  local volume = player.option_music == 1 and (W.option("our_music") or 60) / 100 or 0
  local want = volume > 0 and wanted()
  if want then rest = max(0, rest - dt) end
  -- Another list, or none: this one goes quiet first.
  if track and (not want or want ~= list) then
    loud = loud - dt / FADE
    if loud <= 0 or volume == 0 or want == nil then stop() rest = 0 else track:setVolume(loud * volume) end
  elseif track then
    if track:isPlaying() then
      loud = min(1, loud + dt / FADE)
      track:setVolume(loud * volume)
    else                           -- it is over, or everything was stopped for a battle's end
      stop()
      rest = PAUSE
    end
  elseif want and (rest == 0 or want ~= list) then
    list = want
    if not start(want) then rest = 60 end
  end
  if track then the_games(false)
  elseif want == false then the_games(true)
  elseif want == nil and player.gameState == 0 then held = nil end      -- the game starts its own again after a battle
end

W.on("ready", function()
  local update = love.update
  function love.update(dt, ...)
    frame(dt)
    return update(dt, ...)
  end
end, W.id("music"))

return M
