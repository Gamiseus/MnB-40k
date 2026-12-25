-- Called by faction.toml for every weapon the game makes.
return { on_weapon_created = function(gun) if MnB40k.sounds then MnB40k.sounds.arm(gun) end end }
