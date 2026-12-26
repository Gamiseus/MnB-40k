-- Makes a battle out of an offer: the map, the three conditions with their causes, the enemy's force and its points.
-- What doesn't go together is refused by the tags below, never by a rule about one battle.
local W = MnB40k

local AGAIN = 5                            -- battles before a condition can come up again
local ERRAND = W.data("campaign").errand_points
local PERSONAL = 300                       -- points of a personal battle
-- How likely a condition is, by why it can come up.
local CAUSED, OF_PLACE, WEATHER, ANY = 10, 4, 3, 1
local HEAVY_SHARE = 0.6                    -- how often a commander brings the force he likes
local LEVEL = { 1, 2, 2, 3 }               -- how good the machine plays, by act
local DIFFICULTY = { 0.75, 1, 1.25 }       -- times the points of a battle, for what the enemy brings

local function set(text)
  local out = {}
  for word in text:gmatch("%S+") do out[word] = true end
  return out
end
-- What a map has. "sky": something can fly or be shelled there. "solid": nothing can dig through it.
local INDOORS = set "undercity catacombs warship ships_spine boarding_bays cell_blocks foundry_floor assembly_hall"
local NARROW = set "undercity catacombs warship ships_spine cell_blocks"
-- Maps with rooms and doors of their own. Walls of a condition would lie across them.
local ROOMS = set "warship ships_spine boarding_bays"
local WALLS = set "lockdown emergency_bulkheads shifting_decks quarantine_bells wire_everywhere"
local MAPS = {
  road = set "refinery_road canopy_trail crawler_tracks dune_sea silo_row hab_ruins customs_sheds prison_terraces grave_field anchorage_deck scrap_canyons rad_flats drowned_fields harbour_floor grain_sea",
  open = set "anchorage_deck dune_sea bare_rock rad_flats flare_field refinery_road grave_field listening_post crawler_tracks assembly_hall scrap_canyons",
  deck = set "warship boarding_bays ships_spine anchorage_deck frozen_harbour harbour_floor",
  solid = set "warship ships_spine boarding_bays anchorage_deck glacier_steps frozen_harbour listening_post bare_rock foundry_floor assembly_hall",
}
for id, map in pairs(W.data("maps")) do
  for key, test in pairs({ sky = not INDOORS[id], vehicles = not NARROW[id], long = map.shape == "long" or map.shape == "very_long" }) do
    MAPS[key] = MAPS[key] or {}
    MAPS[key][id] = test or nil
  end
end
-- The hubs of the armies are maps as well, for when they are attacked. Found by their id, and in no list of maps to pick from.
local HUBS = {}
for _, pack in pairs(W.armies) do
  local map = pack.hub and pack.hub.map
  if map then
    HUBS[map.id], INDOORS[map.id], MAPS.solid[map.id], MAPS.deck[map.id] = map, map.indoors, map.indoors, map.indoors
    MAPS.road[map.id], MAPS.vehicles[map.id], MAPS.sky[map.id] = true, true, not map.indoors or nil
  end
end
setmetatable(W.data("maps"), { __index = HUBS })
-- Conditions that only make sense under an open sky, or only on these maps.
local OUTSIDE = set "deep_mud overgrown high_ground dead_ground one_clear_road marked_ice loose_scree shell_holed open_sky grounded somebody_elses_guns moving_fire spore_chimneys airborne stormboyz_overhead winged_swarm winged_night guns_in_range contested_drop fresh_off_da_rok machine_graveyard smokestack_street flare_stacks tall_grain loose_herds harvest_time mirage noon walking_dunes glass_desert crawler_on_the_horizon avalanche_bell snow_blind squig_stampede candle_night canopy river_in_flood sunken_graves"
local ONLY_ON = {
  low_tide = set "harbour_floor", cranes_still_working = set "harbour_floor customs_sheds", smokestack_street = set "hab_ruins hive_stair",
  marked_ice = set "frozen_harbour", pack_ice = set "frozen_harbour", under_the_ice = set "frozen_harbour undercity", icebreaker = set "frozen_harbour",
  avalanche_bell = set "glacier_steps listening_post relay_hill", tall_grain = set "grain_sea drowned_fields silo_row", harvest_time = set "grain_sea drowned_fields",
  grain_dust = set "silo_row customs_sheds", broken_dyke = set "drowned_fields grain_sea hab_ruins", the_line_is_moving = set "assembly_hall foundry_floor",
  molten_pour = set "foundry_floor", assembly_complete = set "assembly_hall", rad_leak = set "rad_flats foundry_floor catacombs cell_blocks",
  river_in_flood = set "jungle_delta canopy_trail", canopy = set "canopy_trail jungle_delta temple_clearing", glass_desert = set "rad_flats bare_rock dune_sea",
  walking_dunes = set "dune_sea crawler_tracks", burning_sea = set "tank_farm refinery_road", full_tanks = set "tank_farm", quarry_blast = set "prison_terraces pit_head",
  cell_doors_open = set "cell_blocks prison_terraces", searchlights = set "prison_terraces cell_blocks cathedral_close", echoes = set "prison_terraces pit_head",
  sunken_graves = set "grave_field", open_tombs = set "grave_field catacombs cathedral_close", the_bells_toll = set "cathedral_close grave_field",
  capillary_towers = set "feeding_ground", digestion_pools = set "feeding_ground", bones_of_the_city = set "feeding_ground hab_ruins", last_broadcast = set "hab_ruins",
  frozen_hold = set "catacombs cell_blocks", scrap_slide = set "scrap_canyons", ring_in_the_way = set "ork_camp pit_head", squig_pens_open = set "ork_camp scrap_canyons",
}
-- Conditions that take away what a type of battle needs, by that need.
local TAKES = {
  sky = set "canopy no_sky hallowed_ground grounded", vehicles = set "dry_tanks one_clear_road shell_holed tanks_to_the_rear",
  dark = set "clear_skies snow_blind noon red_dawn heat_shimmer mirage",
}
-- Forces that are mostly vehicles or need soft ground.
local ON_WHEELS = set "armoured_fist tank_troop speed_mob dread_mob"

-- Conditions that end a battle by themselves. A written battle ends by its own tasks.
local DECIDES = { against_the_clock = true, two_at_once = true }

return function(C)
  local CONDITIONS, BATTLES, PLACES, TEMPLATES = W.data("conditions"), W.data("battles"), W.data("places"), W.data("templates")
  local slots, templates = { ground = {}, situation = {}, forces = {} }, {}
  for _, e in pairs(CONDITIONS) do table.insert(slots[e.slot], e) end
  for _, list in pairs(slots) do table.sort(list, function(a, b) return a.nr < b.nr end) end
  for _, t in pairs(TEMPLATES) do
    templates[t.army] = templates[t.army] or {}
    table.insert(templates[t.army], t)
  end
  for _, list in pairs(templates) do table.sort(list, function(a, b) return a.nr < b.nr end) end

  -- The maps a site can be fought on. Where none of its own has been built yet, one that is as open or as closed stands in.
  local own_maps = {}
  local function built(map) return QM == nil or QM.Maps.find(W.id(map)) ~= nil end
  local function maps_of(site)
    if not own_maps[site] then
      local text, out, ids = C.site(site).text, {}, {}
      for _, id in ipairs(text.maps) do if built(id) then out[#out + 1] = id end end
      for id in pairs(#out == 0 and W.data("maps") or {}) do if built(id) and INDOORS[id] == INDOORS[text.maps[1]] then ids[#ids + 1] = id end end
      if ids[1] then
        table.sort(ids)
        out[1] = ids[text.nr * 5 % #ids + 1]
      end
      own_maps[site] = out
    end
    return own_maps[site]
  end
  function C.is_solid(c, site) return MAPS.solid[C.map_of(c, site) or ""] == true end
  --- The map a site is always fought on, unless a type of battle can't use it.
  function C.map_of(c, site)
    local maps = maps_of(site)
    return maps[(c.seed + C.site(site).text.nr) % #maps + 1]
  end

  --- The map of your own hub, or nil while it has none.
  function C.hub_map(c)
    local map = W.armies[c.army].hub.map
    return map and built(map.id) and map.id or nil
  end
  --- A map of the site that has everything the type needs, or nil. A type that the design gives the site only has to
  --- have its sky and its room for vehicles.
  function C.map_for(c, site, type)
    if W.battle_types and not W.battle_types[type] then return nil end          -- nobody can fight it yet
    local text, rule = C.site(site).text, C.TYPES[type]
    local suits = C.has(text.battles, type)
    local function fits(map)
      if W.missions and not W.missions.fits(type, map) then return false end
      for _, need in ipairs(rule.needs or {}) do
        if not MAPS[need][map] and (not suits or need == "sky" or need == "vehicles") then return false end
      end
      return true
    end
    local usual = C.map_of(c, site)
    if fits(usual) then return usual end
    for _, map in ipairs(maps_of(site)) do if fits(map) then return map end end
    -- A battle about getting over a river needs one, whatever the site's own maps have.
    local river
    for id in pairs(W.battle_types and W.battle_types[type].river and W.data("maps") or {}) do
      if built(id) and fits(id) and (not river or id < river) then river = id end
    end
    return river
  end

  --- The points of a battle: by act and how far it is, or what a custom campaign has set.
  function C.battle_points(c, kind)
    if kind == "errand" then return ERRAND end
    local size = c.options.size
    if type(size) == "number" then return size end
    local act = W.data("campaign").acts[c.act]
    local length = C.act_length(c) or 20
    local part = C.clamp((c.act_turn - 1) / math.max(1, length - 1), 0, 1)
    local points = C.round((act.points[1] + (act.points[2] - act.points[1]) * part) / 10) * 10
    return kind == "personal" and math.min(points, PERSONAL) or points
  end

  --- The force an enemy brings to a map: what his commander likes, or one of his army's.
  function C.template_for(c, side, map, commander)
    local army = side and c.sides[side].army
    local list = {}
    local liked = commander and C.rival_force(c, commander)
    for _, t in ipairs(templates[army] or {}) do
      local ok = not (NARROW[map] and ON_WHEELS[t.id]) and not (t.id == "from_below" and (MAPS.solid[map] or c.flags.nothing_below))
      if ok then
        if t.id == liked and C.chance(c, "battle", HEAVY_SHARE) then return t.id end
        list[#list + 1] = t.id
      end
    end
    return C.pick(c, "battle", list)
  end

  -- Conditions. ---------------------------------------------------------------------------------------------------------
  --- Whether a condition can come with an offer at all, whatever its cause. x: C.view of the offer, when you have it.
  function C.allowed(c, e, offer, x)
    if W.conditions and not W.conditions.may(e.id) then return false end         -- nothing would happen
    if offer.op and DECIDES[e.id] then return false end
    local mine = c.sides.you.army
    x = x or C.view(c, offer)
    if C.has(e.never_for, mine) or (x.enemy and C.has(e.never_against, x.enemy)) then return false end
    if (e.army and e.army ~= mine) or (e.enemy and e.enemy ~= x.enemy) then return false end
    if (e.place and e.place ~= offer.place) or (e.places and not C.has(e.places, offer.place)) then return false end
    if e.pool == "weather" and not e.places and not C.CAUSES[e.id] then return false end
    if INDOORS[offer.map] and ((e.pool == "weather" and e.id ~= "pumps_off") or OUTSIDE[e.id]) then return false end
    if ROOMS[offer.map] and WALLS[e.id] then return false end
    if ONLY_ON[e.id] and not ONLY_ON[e.id][offer.map] then return false end
    local rule = C.TYPES[offer.type]
    for _, need in ipairs(rule and rule.needs or {}) do if TAKES[need] and TAKES[need][e.id] then return false end end
    if rule and rule.dark and TAKES.dark[e.id] then return false end
    if e.enemy and offer.kin and offer.against == nil and e.pool ~= "meeting" then return false end
    return true
  end

  -- One for a slot. used: the tags that are taken. avoid: an id not to draw.
  local function draw(c, offer, slot, used, x, avoid)
    local s, list = c.sites[offer.site], {}
    -- First what hasn't come up lately, then anything with a cause, and at last anything that can be there without one.
    for pass = 1, 3 do
      for _, e in ipairs(slots[slot]) do
        if not used[e.tag] and e.id ~= avoid and (pass > 1 or not c.recent[e.id] or c.fought - c.recent[e.id] >= AGAIN) and C.allowed(c, e, offer, x) then
          local cause = C.CAUSES[e.id]
          if e.enemy and not offer.against then cause = nil end
          local caused = cause and cause(c, offer, s, x)
          if caused or not cause or (pass == 3 and e.pool ~= "war" and e.id ~= "wrong_map") then
            local weight = caused and CAUSED or e.pool == "place" and OF_PLACE or e.pool == "weather" and WEATHER or ANY
            list[#list + 1] = { weight = weight, e = e, caused = caused and true or nil }
          end
        end
      end
      if #list > 0 then break end
    end
    if #list == 0 then return nil end
    local pick = C.weighted(c, "battle", list)
    used[pick.e.tag] = true
    return { id = pick.e.id, why = (pick.caused or not C.CAUSES[pick.e.id]) and pick.e.why or nil, caused = pick.caused }
  end

  --- The three conditions of an offer: { id, why, caused }. fixed: ids that a story battle or an event sets.
  function C.conditions(c, offer, fixed)
    local out, used, filled, x = {}, {}, {}, C.view(c, offer)
    local function put(id, why)
      local e = CONDITIONS[id]
      if e and not filled[e.slot] then
        filled[e.slot] = { id = id, why = why or e.why, caused = true }
        used[e.tag] = true
      end
    end
    for _, id in ipairs(fixed or {}) do put(id) end
    for _, m in ipairs(offer.mods or {}) do if m.id == "condition" then put(m.n, m.text or m.why) end end
    for _, slot in ipairs({ "situation", "forces", "ground" }) do
      if not filled[slot] then filled[slot] = draw(c, offer, slot, used, x) end
    end
    for _, slot in ipairs({ "ground", "situation", "forces" }) do out[#out + 1] = filled[slot] end
    return out
  end
  --- The map that the briefing shows: another one than you'll fight on, when yours is out of date.
  function C.shown_map(o)
    local wrong, ids = false, {}
    for _, e in ipairs(o.conditions) do wrong = wrong or e.id == "wrong_map" end
    for id in pairs(wrong and W.data("maps") or {}) do if id ~= o.map and built(id) then ids[#ids + 1] = id end end
    table.sort(ids)
    return ids[(o.points + #o.site * 7) % math.max(1, #ids) + 1] or o.map
  end
  --- A condition that something has made certain takes the place of the one in its slot.
  function C.force_condition(offer, m)
    local e = CONDITIONS[m.n]
    for i, old in ipairs(offer.conditions) do
      if CONDITIONS[old.id].slot == e.slot then offer.conditions[i] = { id = m.n, why = m.text or m.why, caused = true } end
    end
  end
  --- Pays to have one of the three replaced. Not for a story battle.
  function C.swap(c, offer, index)
    offer = C.offer(c, offer.id)
    local old = offer and not offer.op and offer.conditions[index]
    if not old or not C.can_pay(c, C.own(c).prices.swap) then return false end
    local used = {}
    for i, e in ipairs(offer.conditions) do if i ~= index then used[CONDITIONS[e.id].tag] = true end end
    local new = draw(c, offer, CONDITIONS[old.id].slot, used, C.view(c, offer), old.id)
    if not new then return false end
    C.pay(c, -C.own(c).prices.swap, "Another condition")
    offer.conditions[index] = new
    return true
  end
  --- Remembers what came up, so that it doesn't again for a while.
  function C.remember_conditions(c, offer)
    for _, e in ipairs(offer.conditions) do
      c.recent[e.id] = c.fought
      if e.id == "yours_now" then c.stolen_gun = nil end
      if e.id == "captured_guns" then c.sites[offer.site].left_guns = nil end
      if e.id == "debt_called_in" then c.count.helped = 0 end
    end
  end

  --- Fills an offer that has its site, kind, type and enemy with everything a battle needs.
  function C.prepare(c, offer, fixed)
    offer.place = C.place_of(offer.site)
    offer.map = offer.map or C.map_for(c, offer.site, offer.type) or C.map_of(c, offer.site)
    offer.points = offer.points or C.battle_points(c, offer.kind)
    if offer.against then offer.template = offer.template or C.template_for(c, offer.against, offer.map, offer.commander) end
    if offer.kin then
      local kin = C.kin(c)
      offer.versus = offer.versus or kin
      offer.versus.template = offer.versus.template or kin.template
    end
    offer.mods = C.mods(c, offer)
    offer.conditions = C.conditions(c, offer, fixed)
    -- What of it you know before you choose.
    local tally, known = C.tally(c), {}
    for _, m in ipairs(offer.mods) do
      if m.id == "knows" and m.side == "allied" then known = { true, true, true } end
      if m.id == "knows_one" then known[3] = true end
    end
    if tally.shows.condition then known[1] = true end
    -- One of the cards the enemy has with him.
    offer.card = nil
    if tally.shows.card and offer.against then offer.card = C.pick(c, "battle", W.muster.cards(c.sides[offer.against].army, 0)) end
    if C.has_built(c, "listening_post") then known[3] = true end
    offer.known = { known[1] or false, known[2] or false, known[3] or false }
    return offer
  end
  --- Whether the enemy of an offer is likely to bring tanks or anything like them. Without a known kind of force it is.
  function C.tanks(c, offer)
    for _, m in ipairs(offer.mods) do if m.side == "axis" and m.id == "no_vehicles" then return false end end
    local them = offer.versus or c.sides[offer.against]
    local template = offer.template or offer.versus and offer.versus.template
    return not template or W.muster.brings_armour(them.army, template)
  end
  --- Another warband of your own kind, for a fight among yourselves.
  function C.kin(c)
    local army, list = c.sides.you.army, {}
    for id, o in pairs(W.data("origins")) do if o.army == army and id ~= c.sides.you.origin then list[#list + 1] = id end end
    table.sort(list)
    return { army = army, origin = C.pick(c, "battle", list), template = C.pick(c, "battle", (function()
      local ids = {}
      for _, t in ipairs(templates[army] or {}) do if not (ON_WHEELS[t.id]) then ids[#ids + 1] = t.id end end
      return ids
    end)()) }
  end

  --- The battle for W.battle.start. opts: force = entries (or C.force picks one), cards, choice (for a story battle that
  --- asks before it starts).
  function C.spec(c, offer, opts)
    offer = C.offer(c, type(offer) == "table" and offer.id or offer)
    if not offer then return nil end
    opts = opts or {}
    offer.choice = opts.choice or offer.choice
    local you, them = c.sides.you, offer.versus or c.sides[offer.against]
    local conditions = {}
    for i, e in ipairs(offer.conditions) do conditions[i] = e.id end
    local force = C.copy(opts.force or C.force(c, offer))
    -- Everybody goes in as who he is, and what he has learned with him.
    for _, e in ipairs(force) do
      e.names, e.levels = {}, {}
      for i, id in ipairs(e.roster or {}) do
        local p = C.person(c, id)
        for k = i, p and p.n or i do e.names[k], e.levels[k] = p and p.name or nil, p and p.rank or nil end
      end
    end
    local theirs = offer.points * (DIFFICULTY[c.options.difficulty or 2])
    for _, m in ipairs(offer.mods) do
      if m.side == "axis" and m.id == "army_share" then theirs = theirs * m.n elseif m.side == "axis" and m.id == "points" then theirs = theirs + m.n end
    end
    -- The other enemy that is after the same site.
    local third
    for _, p in ipairs(offer.type == "three_way_war" and c.plans or {}) do
      if p.site == offer.site and p.side ~= offer.against and c.sides[p.side] then third = { army = c.sides[p.side].army, origin = c.sides[p.side].origin } end
    end
    local s, next_battle = c.sites[offer.site], offer.op and C.told(c) and C.told(c).operations[offer.op].next_battle
    return {
      mode = "campaign", type = offer.type, map = offer.map, place = offer.place, seed = (c.seed * 7919 + c.turn * 104729 + offer.nr * 31) % 2147483646 + 1,
      size = offer.points, conditions = conditions,
      sides = {
        allied = { army = you.army, origin = you.origin, points = C.muster_points(c, offer), cards = opts.cards, force = force, adaptations = #c.adaptations > 0 and C.copy(c.adaptations) or nil },
        axis = {
          army = them.army, origin = them.origin, points = C.round(theirs), template = offer.template or (offer.versus and offer.versus.template),
          commander = offer.commander, level = LEVEL[c.act], next = next_battle,
        },
      },
      data = {
        offer = offer.id, turn = c.turn, act = c.act, kind = offer.kind, site = offer.site, op = offer.op, choice = offer.choice, damage = s.damage, eaten = (c.places[offer.place] or {}).eaten,
        mods = C.copy(offer.mods), against = offer.against, people = C.sheets(c, force), third = third,
      },
    }
  end
  --- The sentence a type of battle has in the design about where it comes from, for the briefing.
  function C.type_text(type) return BATTLES[type].name, BATTLES[type].text, BATTLES[type].cause end
  C.PLACES = PLACES
end
