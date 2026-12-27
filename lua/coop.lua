-- With the mod Mud and Blood Co-op (its table is the global mnbCoop): what goes to the other players of a battle of ours, and
-- what their windows do by themselves. Without that mod nothing here is used.
--
-- The host plays the battle, and everybody else gets its state and draws it. W.watching is true on such a window, from W.watch in
-- lua/core.lua. W.every, W.after and most events of a battle never come there, and its `player` is a copy, so nothing may be
-- commanded on it: our buttons are hidden, and the files that take clicks and keys ask W.watching.
local W = MnB40k
local MOD = "mud_and_blood_40000"
local M = {}

-- What only the host's rules read is never sent ("host"). "slow" is sent every now and then: it is shown, but not to the second.
-- "down" and "up" are seconds, which the co-op lets run on the others' windows. A number: how far it may be off.
-- A field that somebody begins to draw has to be taken out here.
local SYNC = {
  battle = { wh = { director = "host", rng = "host", seed = "host", clock = "up", battle = { queue = "host" } } },
  units = {
    targetx = "slow", targety = "slow",
    wh = { busy = "host", post = "host" },
    -- h, where a creature looks, is always its rotation and a quarter turn: turned() below.
    creature = { cool = "host", goal = "host", spd = "host", h = "host", z = 4,
      move = { way = "host", traced = "host", wait = "host", t = "down", x = 8, y = 8 } },
    creatureLinks = { ["#"] = { targetx = "host", targety = "host", t = "up" } },
  },
  lists = { qmDeco = { left = "slow" } },            -- how long a creature's marks on the ground still stay
}

local function turned()
  for _, s in ipairs(player.deployedTroops) do
    if type(s.creature) == "table" and s.rotation then s.creature.h = s.rotation + math.pi / 2 end
  end
end

-- Every button and portrait of ours is somebody's command, but for the decks of a ship, which are a view. This file comes first,
-- so the others make theirs through here.
local function commands_only()
  local prefix, view = MOD .. ":", MOD .. ":deck_"
  for _, kind in ipairs({ "button", "portraits", "clickable" }) do
    local make = QM.Hud[kind]
    QM.Hud[kind] = function(id, t)
      if type(id) == "string" and type(t) == "table" and id:sub(1, #prefix) == prefix and id:sub(1, #view) ~= view and t.where == nil then
        t.where = function() return not W.watching end
      end
      return make(id, t)
    end
  end
end

W.on("ready", function()
  local coop = rawget(_G, "mnbCoop")
  if type(coop) ~= "table" then return end
  if QM.Hud then commands_only() end
  local ext = rawget(_G, "mnbCoopExtensions") or {}
  _G.mnbCoopExtensions = ext
  local function list(name) ext[name] = ext[name] or {} return ext[name] end
  table.insert(list("sync"), SYNC)
  table.insert(list("watchFrame"), turned)
  table.insert(list("watchFrame"), W.watch)
  table.insert(list("watchOver"), function() W.watch(nil) end)
  -- Our sounds are made of several recordings and picked by chance. A teammate gets the name and the spot, and his window makes them.
  if type(coop.battle) == "table" and coop.battle.cue then
    list("cues")[MOD] = W.sounds.hear
    W.sounds.share(coop.battle, list("sourceNames"))
  end
end, "coop")

return M
