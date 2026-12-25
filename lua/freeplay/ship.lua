-- Your ship: what it can carry, how fast it is, its rooms, and what breaks. f.ship = { kind, name, hull, fuel, cargo, rooms }.
-- A room is { id, level, shut = day } and takes one of the ship's places, except those that came with an event (`extra`).
local W = MnB40k

return function(F, C)
  local TEXTS = W.data("freeplay").ships
  local HOLD, BASE_HOLD, TANK, BASE_TANK = 22, 8, 30, 30
  local PER_FUEL = 150                     -- how far one unit of fuel goes
  local BUNKS = { 6, 9, 12 }
  local FIGHTER, SIGHT = 700, 70
  F.LOOK = 300                             -- what Slip asks for a new look

  -- speed and burn are times, hull is what it can take. land: needs no dock. quiet: patrols let it pass. rich: looks it.
  F.SHIPS = {
    barge = { price = 3600, speed = 0.78, hull = 110, burn = 1, guns = 20, rooms = { "cargo_hold", "cargo_hold", "cargo_hold", "cargo_hold", "bunk_room" }, hold = 1.25 },
    cutter = { price = 3400, speed = 1.4, hull = 70, burn = 0.8, guns = 20, rooms = { "cargo_hold" } },
    old_lander = { price = 4000, speed = 1, hull = 100, burn = 1, guns = 25, land = true, rooms = { "cargo_hold", "cargo_hold" } },
    pilgrim_hauler = { price = 7500, speed = 0.82, hull = 130, burn = 1.2, guns = 15, quiet = true, rooms = { "cargo_hold", "chapel" } },
    gun_tug = { price = 6000, speed = 0.95, hull = 160, burn = 1.8, guns = 110, tow = true, rooms = { "cargo_hold", "armoury" } },
    ork_lander = { price = 3200, speed = 1, hull = 120, burn = 1.2, guns = 60, ork = true, rooms = { "cargo_hold" } },
    the_heirs_yacht = { price = 6500, speed = 1.2, hull = 45, burn = 0.9, guns = 5, rich = true, mood = 6, rooms = { "cargo_hold", "guest_cabin" } },
    salvage_claw = { price = 5200, speed = 0.9, hull = 110, burn = 1.1, guns = 30, salvage = true, rooms = { "cargo_hold", "cargo_hold", "workshop" } },
  }
  -- What each room is for. `most`: how many of it help. Everything else is read where it counts, by its key here.
  F.ROOMS = {
    bunk_room = { "Bunk room", 220, "Sleeps six people, nine after an upgrade and twelve after a second." },
    cargo_hold = { "Cargo hold", 160, "Room for 22 more units of cargo." },
    medical_bay = { "Medical bay", 450, "Your wounded recover in three days in place of five.", most = 1 },
    ward = { "Ward", 380, "A quarter fewer of those who go down in a battle die of it.", most = 1, saves = 0.75 },
    brig = { "Brig", 260, "Holds eight prisoners, and few of them escape.", cells = 8 },
    chapel = { "Chapel", 280, "Morale is higher, unless your crew is mostly Orks.", most = 1 },
    fighting_ring = { "Fighting ring", 200, "Morale is higher when there are Orks in your crew, and they fight less in their bunk rooms.", most = 1 },
    garden = { "Garden", 300, "Grows a little food, and it's something else to eat.", food = 1 },
    kitchen = { "Kitchen", 240, "Your crew needs a tenth less food, and likes it better.", most = 1, mood = 3 },
    second_kitchen = { "Second kitchen", 200, "People who can't stand each other eat in different rooms.", most = 1 },
    mess_hall = { "Mess hall", 260, "Morale is higher.", most = 1, mood = 4 },
    second_engine = { "Second engine", 700, "A quarter faster, and burns a third more fuel.", most = 2, speed = 1.25, burn = 1.33 },
    fuel_tank = { "Fuel tank", 180, "Room for 30 more units of fuel.", tank = 30 },
    hidden_hold = { "Hidden hold", 420, "Hides twelve units of cargo from anyone who searches the ship.", hides = 12 },
    armoury = { "Armoury", 400, "Your people do a tenth more damage, and a battle uses half the ammunition.", most = 1 },
    gun_deck = { "Gun deck", 800, "Guns for the ship itself. Few pirates attack it, and boarders lose people before they're on board.", guns = 80 },
    armour_plates = { "Armour plates", 500, "The ship takes two thirds of the damage.", most = 2, armour = 0.67 },
    workshop = { "Workshop", 420, "Repairs the ship while it flies, and new rooms cost a tenth less.", most = 1, repair = 2 },
    training_room = { "Training room", 380, "Everybody who isn't wounded gains a little experience.", most = 1, xp = 0.04 },
    library = { "Library", 300, "You learn a quarter faster yourself.", most = 1 },
    scanner = { "Scanner", 450, "You see other ships from twice as far away.", most = 1 },
    vox_room = { "Vox room", 360, "You hear the prices of every open port, and news when it happens.", most = 1 },
    cold_store = { "Cold store", 200, "Your dead are kept until you can bury them, and meat doesn't spoil.", most = 1 },
    stable = { "Stable", 260, "Room for animals. Whoever rides one gains experience every day.", most = 1 },
    officers_quarters = { "Officers' quarters", 420, "You can lead eight more people.", most = 2, lead = 8 },
    guest_cabin = { "Guest cabin", 300, "Passengers pay for the way to wherever you're going.", fare = 45 },
    trophy_room = { "Trophy room", 250, "People take twice as long to forget you.", most = 1 },
    lander_bay = { "Lander bay", 480, "You can land where there is no dock.", most = 1 },
    fighter_bay = { "Fighter bay", 520, "Room for a fighter. It flies in one battle, and then you have to buy another one.", most = 1 },
    still = { "Still", 220, "Makes a little brandy from grain.", most = 1, mood = 1 },
    vault = { "Vault", 340, "Whoever robs you doesn't find most of your money.", most = 1 },
  }

  function F.ship_rule(f) return F.SHIPS[f.ship.kind] end
  local function works(f, r) return not r.shut or r.shut <= F.today(f) end
  --- How many rooms of a kind work.
  function F.count_rooms(f, id)
    local n = 0
    for _, r in ipairs(f.ship.rooms) do if r.id == id and works(f, r) then n = n + 1 end end
    return n
  end
  function F.has_room(f, id) return F.count_rooms(f, id) > 0 end
  -- What the rooms add up to for a key, or multiply to.
  local function sum(f, key, times)
    local n, seen = times and 1 or 0, {}
    for _, r in ipairs(f.ship.rooms) do
      local rule = F.ROOMS[r.id]
      seen[r.id] = (seen[r.id] or 0) + 1
      if rule[key] and works(f, r) and seen[r.id] <= (rule.most or 99) then n = times and n * rule[key] or n + rule[key] end
    end
    return n
  end
  F.rooms_sum = sum

  function F.bunks(f)
    local n = TEXTS[f.ship.kind].bunks
    for _, r in ipairs(f.ship.rooms) do if r.id == "bunk_room" and works(f, r) then n = n + BUNKS[r.level or 1] end end
    return n + (f.ship.more_bunks or 0) + F.fleet_bunks(f)
  end
  function F.free_rooms(f)
    local n = TEXTS[f.ship.kind].rooms
    for _, r in ipairs(f.ship.rooms) do if not r.extra then n = n - 1 end end
    return n
  end
  function F.capacity(f)
    return math.floor((BASE_HOLD + HOLD * F.count_rooms(f, "cargo_hold")) * (F.ship_rule(f).hold or 1))
  end
  function F.cargo(f)
    local n = (f.bodies + (f.flags.guests or 0)) * 0.5
    for g, k in pairs(f.ship.cargo) do n = n + k * (F.GOODS[g].size or 1) end
    for _, j in ipairs(f.jobs) do if j.loaded then n = n + (j.size or 0) end end
    return n
  end
  function F.space(f) return math.max(0, F.capacity(f) - F.cargo(f)) end
  function F.tank(f) return BASE_TANK + sum(f, "tank") end
  --- Puts n units on board, or takes them out with n below 0. What there is no room for stays behind. Gives how many it was.
  function F.load(f, good, n)
    local cargo = f.ship.cargo
    local have = cargo[good] or 0
    if n > 0 then n = math.min(n, F.space(f) / (F.GOODS[good].size or 1)) else n = -math.min(have, -n) end
    have = have + n
    cargo[good] = have > 0.01 and have or nil
    return math.abs(n)
  end
  --- What people from another ship can see: what is hidden isn't there. { good = n }
  function F.found_cargo(f)
    local out, hides = {}, sum(f, "hides")
    for _, g in ipairs(C.sorted(f.ship.cargo)) do
      if F.GOODS[g].bad then
        local n = math.max(0, f.ship.cargo[g] - hides)
        hides = math.max(0, hides - f.ship.cargo[g])
        if n > 0 then out[g] = n end
      end
    end
    for _, j in ipairs(f.jobs) do
      if j.loaded and j.bad then
        if hides >= (j.size or 1) then hides = hides - (j.size or 1) else out[#out + 1] = j.id end
      end
    end
    return out
  end

  function F.guns(f) return F.ship_rule(f).guns + sum(f, "guns") end
  --- How fast you are. Big crews, a full hold, prisoners and low morale all slow you down.
  function F.speed(f, w)
    if f.busy and f.busy > F.World.now(w or f.world) or f.captive or f.battle then return 0 end
    return F.fastest(f)
  end
  --- The same, whatever keeps you where you are.
  function F.fastest(f)
    local n = 150 * F.ship_rule(f).speed * sum(f, "speed", true) * F.times(f, "speed")
    n = n * (1 - 0.25 * math.min(1, F.cargo(f) / math.max(1, F.capacity(f)))) * (1 - math.min(0.2, 0.0015 * #f.people)) * (1 - math.min(0.2, 0.01 * #f.prisoners))
    if f.morale < 25 then n = n * 0.85 end
    if f.ship.hull < 35 then n = n * 0.8 end
    if f.ship.fuel <= 0 then n = n * 0.25 end
    return n * (1 + 0.03 * F.skill(f, "piloting"))
  end
  --- What a trip burns: the fuel for so far.
  function F.fuel_for(f, far) return far / PER_FUEL * F.ship_rule(f).burn * sum(f, "burn", true) * F.times(f, "fuel_use") end
  function F.burn(f, days)
    local was = f.ship.fuel
    f.ship.fuel = math.max(0, was - F.fuel_for(f, F.speed(f) * days))
    if was > 0 and f.ship.fuel == 0 then
      if f.ship.cargo.fuel then f.ship.fuel = F.load(f, "fuel", -math.min(15, f.ship.cargo.fuel))
      else F.say(f, "The tank is empty, and the ship is drifting along with what's left in the pipes.") end
    end
  end
  function F.hull(f, n)
    if n < 0 then n = n * sum(f, "armour", true) * F.times(f, "ship_damage") end
    f.ship.hull = C.clamp(f.ship.hull + n, 1, F.ship_rule(f).hull)
  end

  -- Building. -----------------------------------------------------------------------------------------------------------
  local function cheaper(f) return (F.has_room(f, "workshop") and 0.9 or 1) * (F.business(f, "mine") and 2 / 3 or 1) * (1 - 0.03 * F.skill(f, "engineering")) end
  function F.room_price(f, id, level) return C.round(F.ROOMS[id][2] * (level and level > 1 and 0.7 or 1) * cheaper(f)) end
  function F.add_room(f, id, extra)
    f.ship.rooms[#f.ship.rooms + 1] = { id = id, level = 1, extra = extra and F.free_rooms(f) < 1 or nil }
  end
  --- A new room, in a port with a dock for ships. false and why not.
  function F.build_room(f, id)
    if not F.at_yard(f) then return false, "There's no shipyard here." end
    if F.free_rooms(f) < 1 then return false, "The ship has no room left." end
    local price = F.room_price(f, id)
    if f.money < price then return false, "You can't pay for it." end
    F.pay(f, -price, F.ROOMS[id][1])
    F.add_room(f, id)
    return true
  end
  --- Takes a room out, for nothing. Whoever slept there needs another bunk.
  function F.clear_room(f, index)
    if not F.at_yard(f) or not f.ship.rooms[index] then return false end
    if f.ship.rooms[index].id == "bunk_room" and F.sleepers(f) > F.bunks(f) - BUNKS[f.ship.rooms[index].level or 1] then return false, "Somebody sleeps there." end
    table.remove(f.ship.rooms, index)
    F.drop_too_much(f)
    return true
  end
  function F.upgrade_room(f, index)
    local r = f.ship.rooms[index]
    if not F.at_yard(f) or not r or r.id ~= "bunk_room" or (r.level or 1) >= #BUNKS then return false end
    local price = F.room_price(f, r.id, 2)
    if f.money < price then return false, "You can't pay for it." end
    F.pay(f, -price, "A bigger bunk room")
    r.level = (r.level or 1) + 1
    return true
  end
  function F.drop_too_much(f)
    for _, g in ipairs(C.sorted(f.ship.cargo)) do
      local over = F.cargo(f) - F.capacity(f)
      if over > 0 then F.load(f, g, -math.ceil(over / (F.GOODS[g].size or 1))) end
    end
  end
  function F.repair_price(f) return C.round((F.ship_rule(f).hull - f.ship.hull) * 5 * cheaper(f)) + (f.ship.parts and 120 or 0) + (F.shut_count(f) * 40) end
  --- Mends everything a yard can mend.
  function F.repair(f)
    if not F.at_yard(f) then return false, "There's no shipyard here." end
    local price = F.repair_price(f)
    if f.money < price then return false, "You can't pay for it." end
    F.pay(f, -price, "Repairs")
    f.ship.hull, f.ship.parts = F.ship_rule(f).hull, nil
    F.unmod(f, "engine")
    for _, r in ipairs(f.ship.rooms) do r.shut = nil end
    return true
  end
  function F.shut_count(f)
    local n = 0
    for _, r in ipairs(f.ship.rooms) do if not works(f, r) then n = n + 1 end end
    return n
  end
  --- n rooms can't be used for some days, those that hurt least first.
  function F.shut_rooms(f, n, days)
    for i = #f.ship.rooms, 1, -1 do
      local r = f.ship.rooms[i]
      if n > 0 and works(f, r) then r.shut, n = F.today(f) + days, n - 1 end
    end
    F.drop_too_much(f)
  end
  function F.wreck_rooms(f, n)
    for _ = 1, n do if #f.ship.rooms > 1 then table.remove(f.ship.rooms) end end
    F.drop_too_much(f)
  end
  --- What another ship costs you here, with yours in exchange.
  function F.ship_price(f, kind, stolen)
    return C.round(F.SHIPS[kind].price * (stolen and 0.7 or 1) - (f.ship.gone and 0 or F.ship_rule(f).price * 0.6 * (0.4 + 0.6 * f.ship.hull / F.ship_rule(f).hull)))
  end
  --- Changes ships. What doesn't fit stays behind, and nobody does.
  function F.change_ship(f, kind, name)
    local old = f.ship
    if TEXTS[kind].bunks + 60 < F.sleepers(f) then return false, "Your crew wouldn't fit." end
    f.ship = { kind = kind, name = name or TEXTS[kind].name, hull = F.SHIPS[kind].hull, fuel = old and math.max(12, old.fuel or 0) or 20, cargo = old and old.cargo or {}, rooms = {}, look = 0 }
    for _, id in ipairs(F.SHIPS[kind].rooms) do F.add_room(f, id) end
    -- Rooms that can be moved come along: bunks as long as they are needed.
    while F.sleepers(f) > F.bunks(f) and F.free_rooms(f) > 0 do F.add_room(f, "bunk_room") end
    f.ship.fuel = math.min(f.ship.fuel, F.tank(f))
    F.drop_too_much(f)
    return true
  end
  function F.buy_ship(f, kind)
    local offer
    for i, o in ipairs(f.here and f.here.ships or {}) do if o.kind == kind then offer = i end end
    if not offer then return false, "Nobody sells one here." end
    local price = F.ship_price(f, kind, f.here.ships[offer].stolen)
    if f.money < price then return false, "You can't pay for it." end
    local old = f.ship.kind
    local ok, why = F.change_ship(f, kind, f.here.ships[offer].name)
    if not ok then return false, why end
    F.pay(f, -price, "A new ship")
    f.here.ships[offer] = { kind = old }
    return true
  end

  --- A fighter for the bay, for one battle.
  function F.buy_fighter(f)
    if not F.at_yard(f) or not F.has_room(f, "fighter_bay") or f.ship.fighter or f.money < FIGHTER then return false end
    F.pay(f, -FIGHTER, "A fighter")
    f.ship.fighter = true
    return true
  end
  --- What is left of a battle for this place, for whoever comes first with a ship that can take wrecks apart.
  function F.salvage(f)
    local p = F.place(f)
    if not p or not p.fought or f.turn - p.fought > 10 or not F.ship_rule(f).salvage then return false end
    p.fought = nil
    F.load(f, "metal", 22)
    F.load(f, "looted_guns", 6)
    f.busy = F.World.now(f.world) + 1
    F.active(f)
    return true
  end
  --- How far you see other parties.
  function F.sight(f) return SIGHT * (F.has_room(f, "scanner") and 2 or 1) * (1 + 0.2 * F.job_skill(f, "scout")) end

  --- A day on board: food grows, the workshop repairs, rats and calves eat.
  function F.ship_day(f)
    if f.ship.gone then return end
    local repair = sum(f, "repair") + F.job_skill(f, "engineer")
    if repair > 0 and f.ship.hull < F.ship_rule(f).hull then F.hull(f, repair) end
    local grown = sum(f, "food")
    if grown > 0 then F.load(f, "grain", grown) end
    if F.has_room(f, "still") and (f.ship.cargo.grain or 0) > 1 then
      F.load(f, "grain", -0.6)
      F.load(f, "brandy", 0.2)
    end
    -- Food keeps for a while. Biscuit keeps for months.
    if f.ship.cargo.grain then F.load(f, "grain", -f.ship.cargo.grain * (f.flags.rats and 0.05 or 0.004)) end
    if f.ship.cargo.grox and not F.has_room(f, "cold_store") then F.load(f, "grox", -f.ship.cargo.grox * 0.01) end
    -- An Ork engine is faster, and sometimes it burns.
    if f.ship.ork_engine and F.party(f).goal and F.chance(f, "ship", 0.025) then
      F.hull(f, -8)
      F.say(f, "The Ork engine has caught fire again. It's out now.", nil, true)
    end
  end
end
