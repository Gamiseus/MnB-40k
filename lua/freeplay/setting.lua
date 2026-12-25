-- Free Play's sub-sector for lua/world.lua: places, goods, factions, leaders and who travels. Names and texts of the places
-- come from the design's data; the numbers are here. A place's `special` is what no other place has: places.lua.
local W = MnB40k

return function(F)
  local BIG, SMALL = W.data("places"), W.data("freeplay").places

  -- price: for one unit, which takes one of the hold's units, or `size` of it. food: what a crew eats. bad: patrols take it.
  F.GOODS = {
    grain = { name = "Grain", price = 10, food = true }, grox = { name = "Grox meat", price = 22, food = true }, biscuit = { name = "Ship's biscuit", price = 13, food = true, size = 0.5 },
    water = { name = "Water", price = 6 }, medicine = { name = "Medicine", price = 60, size = 0.5 }, ore = { name = "Ore", price = 14 }, metal = { name = "Metal", price = 30 },
    fuel = { name = "Fuel", price = 12 }, weapons = { name = "Weapons", price = 80 }, ammunition = { name = "Ammunition", price = 30 }, cloth = { name = "Cloth", price = 20 },
    brandy = { name = "Brandy", price = 45 }, stimms = { name = "Stimms", price = 95, bad = true }, squig_eggs = { name = "Squig eggs", price = 40, bad = true },
    relics = { name = "Relics", price = 150, bad = true }, looted_guns = { name = "Looted guns", price = 16 },
  }

  local vesper, calder, hollin = "vesper", "calder", "hollin"
  local PLACES = {
    vesper_ix = { 170, 330, vesper, 400, 420, dock = "ships", makes = { cloth = 5, brandy = 1.5 }, eats = { grain = 9, water = 5, medicine = 1.2, metal = 2, grox = 1 }, units = "cadian", ruler = "governor_hale", special = "ore_ship" },
    bridle = { 118, 270, vesper, 30, 320, makes = { ore = 5 }, eats = { grain = 2, water = 1, ammunition = 1 }, units = "cadian", ruler = "warden_krol", special = "prison" },
    gants_furnace = { 215, 398, vesper, 60, 360, makes = { fuel = 11 }, eats = { grain = 2, water = 2, metal = 1 }, units = "steel_legion", ruler = "prefect_brandt", special = "fuel" },
    saint_orlans_rest = { 105, 388, vesper, 20, 260, makes = { relics = 0.25, cloth = 1 }, eats = { grain = 1.5, brandy = 0.5 }, units = "krieg", ruler = "abbess_thorne", special = "graves" },
    pilgrim_anchorage = { 228, 285, "navy", 50, 520, dock = "ships", makes = { ammunition = 2.5 }, eats = { grain = 3, water = 3, fuel = 4, metal = 2, medicine = 0.6 }, units = "vostroyan", ruler = "commodore_sable", special = "way_out" },
    harrows_tithe = { 610, 350, calder, 120, 280, makes = { grain = 17, grox = 4 }, eats = { cloth = 2, fuel = 1.5, metal = 1.5 }, units = "mordian", ruler = "governor_ulm", special = "harvest" },
    calders_thirst = { 668, 408, calder, 45, 300, makes = { ore = 9, metal = 1 }, eats = { water = 9, grain = 3, brandy = 0.8, fuel = 1 }, units = "tallarn", ruler = "guildmaster_reyes", special = "crawler" },
    whitewake = { 560, 425, calder, 15, 260, makes = { water = 12 }, eats = { grain = 1.5, fuel = 1.5, brandy = 0.6, cloth = 1 }, units = "valhallan", ruler = "governor_orlov", special = "listening" },
    anvil_secundus = { 490, 105, hollin, 80, 420, makes = { weapons = 2.5, metal = 7, ammunition = 3 }, eats = { ore = 11, grain = 4, fuel = 2, water = 1 }, units = "steel_legion", ruler = "magos_ferrin", special = "archive" },
    thornmere = { 548, 58, hollin, 25, 320, makes = { medicine = 3, stimms = 0.6 }, eats = { ammunition = 2, grain = 2, weapons = 0.5 }, units = "catachan", ruler = "colonel_harrak", special = "guides" },
    lament = { 428, 48, nil, 0, 0, remote = true, dead = true, special = "forbidden" },
    mother_of_splinters = { 356, 232, nil, 0, 0, hidden = true, special = "wrecks" },
    da_big_scrap = { 330, 165, "goffs", 60, 460, orks = true, makes = { metal = 3, squig_eggs = 2 }, eats = { grox = 2, ammunition = 1, fuel = 1 }, units = "goffs", ruler = "skarfang", special = "ork_engines" },
    tollivers_knot = { 262, 335, "free", 12, 170, dock = "ships", makes = { cloth = 1 }, eats = { grain = 1, water = 1, brandy = 0.8, weapons = 0.3 }, units = "free", ruler = "the_referee", special = "referee" },
    halfway = { 395, 345, "free", 1, 120, makes = { fuel = 2 }, eats = { grain = 0.4, brandy = 0.3 }, units = "free", ruler = "old_marek", special = "book" },
    the_candle = { 295, 258, "free", 2, 200, makes = { relics = 0.1 }, eats = { grain = 0.6, cloth = 0.4 }, units = "free", ruler = "prior_anselm", special = "monks" },
    slip = { 268, 438, "free", 8, 170, dock = "ships", makes = { stimms = 0.4 }, eats = { metal = 3, grain = 1, fuel = 1 }, units = "free", ruler = "mother_corbin", special = "repaint" },
    mercy_annexe = { 440, 292, "free", 4, 160, makes = {}, eats = { medicine = 1.6, grain = 1, water = 1 }, units = "free", ruler = "sister_nessa", special = "hospital" },
    grey_market = { 520, 245, "free", 5, 220, makes = { brandy = 1.5, stimms = 0.5 }, eats = { relics = 0.3, squig_eggs = 0.6, grain = 0.8 }, units = "free", ruler = "the_teller", special = "favours" },
    little_harrow = { 688, 322, "free", 3, 110, remote = true, makes = { grain = 5, grox = 2.5 }, eats = { cloth = 0.6, medicine = 0.3, ammunition = 0.4 }, units = "free", ruler = "farmer_gerta", special = "farms" },
    the_teeth = { 415, 440, "free", 1, 140, remote = true, makes = { metal = 1 }, eats = { grain = 0.5, water = 0.5 }, units = "free", ruler = "granny_wyck", special = "mines" },
    ork_embassy = { 392, 128, "freebooterz", 6, 280, orks = true, dock = "ships", makes = { squig_eggs = 1, looted_guns = 0.6 }, eats = { brandy = 1, grox = 1, ammunition = 0.6 }, units = "freebooterz", ruler = "kaptin_gitbeard", special = "embassy" },
    watchpost_iona = { 702, 158, nil, 0, 0, remote = true, small = true, special = "iona" },
    the_quiet_moon = { 602, 185, hollin, 1, 90, remote = true, hidden = true, special = "witnesses" },
  }
  F.PLACES = PLACES
  F.HULK, F.LAMENT, F.EMBASSY, F.SEAT = "mother_of_splinters", "lament", "ork_embassy", "vesper_ix"

  -- called: in a sentence. xenos: whoever hates them hates working for them. law: they search ships and look for wanted people.
  F.FACTIONS = {
    vesper = { name = "Vesper", called = "the government of Vesper", human = true, law = true, imperial = true, army = "guard", origin = "cadian", troops = 260, strongest = 560, restless = 0.3, like = { calder = -28, hollin = -12, navy = 25, goffs = -60, evil_sunz = -60, freebooterz = -20 } },
    calder = { name = "Calder", called = "the government of Calder", human = true, law = true, imperial = true, army = "guard", origin = "mordian", troops = 220, strongest = 480, restless = 0.3, like = { vesper = -28, hollin = -34, navy = 5, goffs = -50, evil_sunz = -60, freebooterz = -20 } },
    hollin = { name = "Hollin", called = "the government of Hollin", human = true, law = true, imperial = true, army = "guard", origin = "steel_legion", troops = 250, strongest = 520, restless = 0.3, like = { vesper = -12, calder = -34, navy = 10, goffs = -60, evil_sunz = -60, freebooterz = -20 } },
    navy = { name = "The Navy", called = "the Navy", human = true, law = true, imperial = true, army = "guard", origin = "vostroyan", troops = 240, strongest = 500, restless = 0.1, like = { vesper = 25, calder = 5, hollin = 10, goffs = -60, evil_sunz = -60, freebooterz = -25 } },
    inquisition = { name = "The Inquisition", called = "the Inquisition", human = true, law = true, imperial = true, army = "guard", origin = "krieg", troops = 100, strongest = 100, wars = false },
    goffs = { name = "The Goffs", called = "the Goffs", ork = true, xenos = true, army = "orks", origin = "goffs", troops = 60, strongest = 640, restless = 1, like = { vesper = -60, calder = -50, hollin = -60, navy = -60, evil_sunz = -45, freebooterz = 0 } },
    evil_sunz = { name = "The Evil Sunz", called = "the Evil Sunz", ork = true, xenos = true, army = "orks", origin = "evil_sunz", troops = 0, strongest = 600, restless = 1, like = { goffs = -45, vesper = -60, calder = -60, hollin = -60, navy = -60 } },
    freebooterz = { name = "The Freebooterz", called = "the Freebooterz", ork = true, xenos = true, army = "orks", origin = "freebooterz", troops = 120, strongest = 260, restless = 0.2, like = { navy = -25, vesper = -20, calder = -20, hollin = -20 } },
    swarm = { name = "The swarm", called = "the swarm", eats = true, xenos = true, army = "tyranids", origin = "leviathan", troops = 0, strongest = 0, wars = false, fierce = true },
    free = { name = "The free ports", called = "the free ports", human = true, army = "guard", origin = "cadian", troops = 40, strongest = 80, wars = false },
    pirates = { name = "Pirates", called = "the pirates", human = true, army = "guard", origin = "cadian", template = "rifle_company", troops = 0, strongest = 0, wars = false },
    yours = { name = "Your faction", called = "your faction", troops = 0, strongest = 700, restless = 0, late = true },
    anybody = { wars = false },
  }

  -- kind: "decent" likes people who keep their word, "ruthless" those who don't care, "greedy" money, "proud" a name.
  -- friend, grudge: another leader. unhappy: can be talked into changing sides. lord: has troops but no place of his own.
  F.LEADERS = {
    governor_hale = { "Governor Sabine Hale", vesper, "vesper_ix", "decent", friend = "abbess_thorne", grudge = "prefect_brandt", head = true },
    warden_krol = { "Warden Viktor Krol", vesper, "bridle", "ruthless", friend = "prefect_brandt", grudge = "abbess_thorne" },
    prefect_brandt = { "Prefect Oskar Brandt", vesper, "gants_furnace", "greedy", friend = "warden_krol", grudge = "governor_hale", unhappy = true },
    abbess_thorne = { "Abbess Yara Thorne", vesper, "saint_orlans_rest", "decent", friend = "governor_hale", grudge = "warden_krol" },
    commodore_sable = { "Commodore Rafe Sable", "navy", "pilgrim_anchorage", "proud", friend = "governor_hale", grudge = "captain_falk", head = true },
    captain_falk = { "Captain Renna Falk", "navy", nil, "decent", grudge = "commodore_sable", lord = true },
    governor_ulm = { "Governor Teodor Ulm", calder, "harrows_tithe", "greedy", friend = "guildmaster_reyes", grudge = "governor_orlov", head = true, rigged = true },
    guildmaster_reyes = { "Guildmaster Halla Reyes", calder, "calders_thirst", "greedy", friend = "governor_ulm", grudge = "governor_orlov" },
    governor_orlov = { "Governor Ivo Orlov", calder, "whitewake", "decent", grudge = "governor_ulm", unhappy = true },
    magos_ferrin = { "Magos Ferrin", hollin, "anvil_secundus", "proud", friend = "governor_lang", grudge = "colonel_harrak", head = true },
    colonel_harrak = { "Colonel Katrin Harrak", hollin, "thornmere", "decent", grudge = "magos_ferrin", unhappy = true },
    governor_lang = { "Governor Ulrich Lang", hollin, "the_quiet_moon", "ruthless", friend = "magos_ferrin", grudge = "colonel_harrak", crime = true },
    inquisitor_dace = { "Inquisitor Maren Dace", "inquisition", nil, "ruthless", head = true, lord = true },
    skarfang = { "Skarfang", "goffs", "da_big_scrap", "ruthless", grudge = "zoggit_redwheel", head = true },
    zoggit_redwheel = { "Boss Zoggit Redwheel", "evil_sunz", nil, "proud", grudge = "skarfang", head = true, lord = true },
    kaptin_gitbeard = { "Kaptin Gitbeard", "freebooterz", "ork_embassy", "greedy", head = true },
    the_referee = { "Tolliver's referee", "free", "tollivers_knot", "decent", head = true }, old_marek = { "Old Marek", "free", "halfway", "decent" },
    prior_anselm = { "Prior Anselm", "free", "the_candle", "decent" }, mother_corbin = { "Mother Corbin", "free", "slip", "greedy" },
    sister_nessa = { "Sister Nessa", "free", "mercy_annexe", "decent" }, the_teller = { "The Teller", "free", "grey_market", "greedy" },
    farmer_gerta = { "Gerta Lang", "free", "little_harrow", "decent" }, granny_wyck = { "Granny Wyck", "free", "the_teeth", "decent" },
  }

  -- Somebody's tree: what a recruit can become with experience, and from there. The first is what a place offers to anybody.
  F.TREES = {
    cadian = { "conscript", conscript = { "cadian" }, cadian = { "sergeant", "special_weapons", "heavy_bolter", "field_medic", "kasrkin" }, sergeant = { "platoon_commander", "commissar" }, special_weapons = { "lascannon" } },
    krieg = { "conscript", conscript = { "krieg" }, krieg = { "sergeant", "krieg_grenadier", "combat_engineer", "heavy_bolter" }, sergeant = { "platoon_commander", "commissar" }, krieg_grenadier = { "rough_rider" } },
    catachan = { "conscript", conscript = { "catachan" }, catachan = { "sergeant", "special_weapons", "ratling", "field_medic" }, sergeant = { "platoon_commander" } },
    steel_legion = { "conscript", conscript = { "cadian" }, cadian = { "sergeant", "missile_gunner", "combat_engineer", "vox_operator" }, sergeant = { "platoon_commander" }, missile_gunner = { "lascannon" } },
    vostroyan = { "conscript", conscript = { "cadian" }, cadian = { "sergeant", "vox_operator", "heavy_bolter", "field_medic" }, sergeant = { "platoon_commander" }, vox_operator = { "officer_of_the_fleet" } },
    free = { "conscript", conscript = { "cadian", "ratling_spotter" }, cadian = { "sergeant", "special_weapons", "combat_engineer", "field_medic" }, ratling_spotter = { "ratling" }, ogryn = { "bullgryn" } },
    goffs = { "gretchin", gretchin = { "slugga_boy" }, slugga_boy = { "nob", "tankbusta", "eavy_boy" }, nob = { "meganob", "bannernob" } },
    freebooterz = { "gretchin", gretchin = { "shoota_boy" }, shoota_boy = { "nob", "loota", "kommando", "flash_git" }, nob = { "meganob" } },
  }
  F.TREES.mordian, F.TREES.tallarn, F.TREES.valhallan = F.TREES.cadian, F.TREES.catachan, F.TREES.cadian

  function F.place_name(f, id)
    local p = f and f.world.places[id]
    return p and p.name or BIG[id] and BIG[id].name or SMALL[id] and SMALL[id].name or id
  end
  function F.place_text(id) return (BIG[id] or SMALL[id] or {}).text end
  function F.faction_name(f, id) return id == "yours" and f and f.realm and f.realm.name or F.FACTIONS[id] and F.FACTIONS[id].called or id end
  function F.leader_name(id) return F.LEADERS[id] and F.LEADERS[id][1] or "somebody" end

  -- Who travels ---------------------------------------------------------------------------------------------------------
  local function invaded(w) return w.hour >= F.INVASION * 24 end
  local function lawless(w) return math.min(8, 4 + (invaded(w) and 1 or 0) + F.eaten(w) * 0.4) end
  local kinds = {
    you = { speed = 150 },
    -- Traders, and whoever hunts them. Strength is in points of troops.
    trader = { speed = 120, aim = "trade", many = function() return 14 end },
    pirate = { speed = 128, see = 42, bold = true, outlaw = true, aim = "prowl", many = lawless },
    patrol = { speed = 135, see = 48, bold = true, aim = "patrol", many = function() return 7 end },
    freebooter = { speed = 125, see = 40, bold = true, aim = "prowl", many = function(w) return invaded(w) and 3 or 1 end },
    inquisitor = { speed = 150, see = 45, aim = "patrol", many = function() return 1 end },
    army = { speed = 85, see = 30, bold = true, aim = "army" },
    swarm = { speed = 60, aim = "army" },
    refugees = { speed = 80, aim = "go" }, convoy = { speed = 90, aim = "go" }, hunter = { speed = 138, aim = "go", bold = true }, guest = { speed = 110, aim = "go" },
  }
  local world
  local function roll(w) return F.World.roll(w, "parties") end
  local function strong(w, low, high) return low + roll(w) * (high - low) end
  for id, born in pairs({
    trader = function(w)
      local from = F.World.pick(w, "parties", world.places(w, function(p) return F.FACTIONS[p.owner or "free"].human and not p.siege end))
      if from then world.add(w, "trader", from.owner, from, { strength = strong(w, 20, 90), room = 30 + F.World.roll(w, "parties", 40) }) end
    end,
    pirate = function(w)
      -- Their hideouts are out in the dark. A place that is poor or hungry has pirates near it.
      local near = F.World.pick(w, "parties", world.places(w, function(p) return p.owner ~= "navy" and (p.rich < 0.95 or p.owner == "free") end))
      if not near then return end
      local turn = roll(w) * 6.283
      world.add(w, "pirate", "pirates", { x = near.x + math.cos(turn) * 60, y = near.y + math.sin(turn) * 60 }, { strength = strong(w, 45, invaded(w) and 260 or 150), home = near.id })
    end,
    patrol = function(w)
      local own = F.World.pick(w, "parties", world.places(w, function(p) return F.FACTIONS[p.owner or "free"].law and not p.siege end))
      if own then world.add(w, "patrol", own.owner, own, { strength = strong(w, 90, 260), home = own.id }) end
    end,
    freebooter = function(w)
      local home = w.places[F.EMBASSY]
      if home.owner == "freebooterz" then world.add(w, "freebooter", "freebooterz", home, { strength = strong(w, 90, 220), home = home.id }) end
    end,
    inquisitor = function(w)
      local from = F.World.pick(w, "parties", world.places(w, function(p) return F.FACTIONS[p.owner or "free"].imperial end))
      if from then world.add(w, "inquisitor", "inquisition", from, { strength = 180, home = from.id }) end
    end,
  }) do kinds[id].born = born end

  local rules = { goods = F.GOODS, places = {}, factions = {}, kinds = kinds }
  for id, p in pairs(PLACES) do
    rules.places[id] = { x = p[1], y = p[2], owner = p[3], people = p[4], troops = p[5], makes = p.makes, eats = p.eats, hidden = p.hidden, remote = p.remote }
  end
  for id, x in pairs(F.FACTIONS) do if not x.late then rules.factions[id] = x end end
  -- The minefield between Slip and Whitewake: only friends of the people in it know the way through.
  rules.areas = { { id = "minefield", x = 415, y = 440, r = 62, speed = 0.3, fast = 1.35, free = function(_, p) return p.map == true end } }

  function rules.speed(w, p) if p.kind == "you" then return F.speed(F.now, w) end end
  function rules.hostile(w, a, b)
    if a.kind == "you" or b.kind == "you" then
      local you, them = a.kind == "you" and a or b, a.kind == "you" and b or a
      return F.is_hostile(F.now, them, you)
    end
    if a.kind == "hunter" or b.kind == "hunter" or a.kind == "guest" or b.kind == "guest" then return false end
    if a.kind == "swarm" or b.kind == "swarm" then return false end
  end
  function rules.meet(_, p, q)
    if p.kind == "you" or q.kind == "you" then return F.meets(F.now, p.kind == "you" and q or p, p.kind ~= "you") end
  end
  function rules.lasts(_, p, q) return F.fight_seen(F.now, p, q) end
  function rules.arrive(_, p, place) F.arrived(F.now, p, place) end
  function rules.assault(_, place, army) return F.assaulted(F.now, place, army) end
  function rules.taken(_, place, from, to) F.was_taken(F.now, place, from, to) end
  function rules.beaten(_, p, by) F.was_beaten(F.now, p, by) end
  function rules.unity(w, id) return F.unity(F.now, id, w) end
  function rules.news(_, what, a, b, place) F.heard(F.now, what, a, b, place) end
  function rules.hour() F.hour(F.now) end
  function rules.day() F.day(F.now) end
  world = F.World.define(rules)
  F.map, F.rules = world, rules
end
