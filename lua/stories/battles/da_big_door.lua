-- The battles of the Orks' story, by id: one file for each act in da_big_door/, and what they share in kit.lua there.
-- Not in the repository, because they give the story away. What a table can hold is at the top of lua/story_battles.lua, and how one is
-- made in lua/stories/HOW.md.
local W = MnB40k
local DIR = "lua/stories/battles/da_big_door/"
local out, kit = {}, W.file(DIR .. "kit.lua")
for act = 1, 4 do
  for id, battle in pairs(W.file(DIR .. "act_" .. act .. ".lua")(kit)) do out[id] = battle end
end
return out
