-- What has to be true in the campaign for a condition to come up: one small function each, by the condition's id.
--
-- f(c, o, s, x): o is the offer (site, place, kind, type, map, against, commander), s the site as it stands, and x what is
-- asked often: { mine = you hold the site, enemy = the other army's id, eater = it eats, held = turns its owner has had it,
-- tally = C.tally, met = what has happened between you and that army }. True, or false when the cause isn't there. The words
-- for the briefing are the design's ("why" in data/conditions.lua). A condition without a function here has a cause that a
-- campaign can't see, so the place, the armies and the weather decide.
local W = MnB40k

local DARK = { "night", "flares", "eclipse", "red_dawn", "low_sun", "candle_night", "power_to_the_lamps", "lights_failing", "winged_night" }

return function(C)
  local function tagged(...)
    local list = { ... }
    return function(_, o)
      for _, tag in ipairs(list) do if C.tagged(o.site, tag) then return true end end
      return false
    end
  end
  local function recently(turn, c, n) return turn ~= nil and turn >= c.turn - n end
  local function holds(site) return function(c) return C.holds(c, site) end end
  local function any_held(c, side, tag)
    for _, id in ipairs(C.held(c, side)) do if C.tagged(id, tag) then return true end end
    return false
  end
  local function beside(c, o, side, tag)
    for _, id in ipairs(C.site(o.site).next) do
      if C.owner(c, id) == side and (not tag or C.tagged(id, tag)) then return true end
    end
    return false
  end
  local function had(id, n) return function(c) return (c.count[id] or 0) >= (n or 1) end end
  local function unit_count(c, test)
    local n = 0
    for _, p in ipairs(c.people) do if p.state == "fit" and test(C.unit(p.unit), p) then n = n + 1 end end
    return n
  end

  local F = {
    -- The ground --------------------------------------------------------------------------------------------------------
    spore_fall = function(c, o, s, x) return x.eater and s.owner == o.against and x.held >= 3 end,
    flares = function(c, o) return C.TYPES[o.type] and C.TYPES[o.type].dark == true end,
    deep_mud = function(c, o, s) return s.battles >= 2 and not C.tagged(o.site, "rail") end,
    promethium_leak = tagged("fuel"),
    vermin = function(c, o, s) return s.owner == nil end,
    hallowed_ground = tagged("shrine"),
    old_minefield = function(c, o, s) return s.battles > 0 and s.from ~= nil end,
    shell_holed = function(c, o, s) return s.damage >= 1 and s.battles >= 2 end,
    moving_fire = function(c, o, s) return recently(s.burnt, c, 2) end,
    flooded = function(c, o, s) return s.flooded == true or C.tagged(o.site, "water") end,
    one_clear_road = function(c, o, s) return s.damage >= 2 end,
    rotten_floors = function(c, o, s) return s.damage >= 1 and C.tagged(o.site, "town") end,
    unexploded = function(c, o, s) return s.battles >= 1 and s.damage >= 1 end,
    wire_everywhere = function(c, o, s, x) return not x.mine and s.owner ~= nil and x.held >= 3 end,
    overgrown = function(c, o) return o.place == "thornmere" or C.tagged(o.site, "cover") end,
    loose_scree = function(c, o) return C.tagged(o.site, "mine") or C.has({ "glacier_steps", "scrap_canyons", "prison_terraces" }, o.map) ~= nil end,
    live_rails = tagged("rail"),
    dead_ground = function(c, o) return o.place == "harrows_tithe" or o.place == "calders_thirst" end,
    tunnels_below = function(c, o, s) return s.tunnels ~= "shut" and (C.tagged(o.site, "below") or C.tagged(o.site, "mine") or C.tagged(o.site, "bodies")) end,
    machine_graveyard = function(c, o, s) return (s.wrecks or 0) > 0 or o.place == "da_big_scrap" end,
    marked_ice = function(c, o) return o.map == "frozen_harbour" end,
    sick_ground = function(c, o) return o.place == "anvil_secundus" or o.map == "rad_flats" end,
    live_pylons = tagged("power"),
    supply_litter = function(c, o) return recently(c.convoy_lost, c, 4) and C.tagged(o.site, "road") end,
    high_ground = tagged("high"),
    yesterdays_dead = function(c, o, s) return recently(s.last, c, 1) end,
    people_in_the_way = function(c, o, s) return C.tagged(o.site, "people") and s.from ~= nil and c.turn - s.since <= 2 end,
    old_lines = function(c, o, s) return C.tagged(o.site, "fort") or C.tagged(o.site, "guns") or s.battles >= 3 end,
    -- Places whose condition somebody can switch off.
    quarantine_bells = function(c) return not C.holds(c, "customs_row") end,
    the_signal_is_loud = function(c) return not C.holds(c, "relay_hill") end,
    lifts_running = function(c, o) return o.site == "the_long_stair" end,
    broken_dyke = function(c) return not C.holds(c, "the_dykes") end,
    water_rights = function(c) return not C.holds(c, "the_wells") end,
    
    -- The situation -----------------------------------------------------------------------------------------------------
    delaying_action = function(c, o, s, x) return beside(c, o, "you") and x.tally.recruits > 0 and o.kind == "relief" end,
    local_militia = function(c, o, s, x) return C.tagged(o.site, "people") and (x.mine or x.tally.has.militia and o.place == "harrows_tithe") end,
    head_on = function(c, o, s) return s.owner == nil end,
    surrounded = function(c, o, s, x) return x.mine and o.against ~= nil and C.beside(c, o.site, o.against) >= 2 end,
    late_arrival = function(c, o) return c.last_place ~= nil and C.system_of(c.last_place) ~= C.system_of(o.place) and not C.holds(c, "tithe_station") end,
    they_knew = function(c) return (c.they_know or 0) >= c.turn and (c.no_warnings or 0) < c.turn end,
    we_knew = function(c, o, s, x) return x.tally.has.sees ~= nil and o.against ~= nil and x.enemy ~= nil and not x.eater end,
    no_briefing = function(c) return (c.no_plan or 0) >= c.turn end,
    not_a_shot = function(c, o, s, x) return not x.mine and x.tally.has.hides ~= nil and C.place_of(x.tally.has.hides) == o.place end,
    split_force = function(c, o, s, x) return not x.mine and C.beside(c, o.site, "you") >= 2 end,
    broken_column = function(c, o) return o.type == "pursuit" or (c.won_against == o.against and recently(c.last_win, c, 1) and o.kind == "attack") end,
    somebody_elses_guns = function(c, o)
      for _, id in ipairs(C.site(o.site).next) do if C.attack_on(c, id) then return true end end
      return false
    end,
    leave_nobody = function(c, o, s) return recently(s.last, c, 3) and s.last_won == false end,
    leader_missing = function(c, o) return o.kind == "attack" and C.beside(c, o.site, "you") == 0 and c.leader ~= nil end,
    they_have_one_of_ours = function(c, o) return #C.those(c, function(p) return p.state == "prisoner" and p.with == o.against end) > 0 end,
    all_night_to_dig = function(c, o, s, x) return not x.mine and s.from ~= nil and s.owner ~= nil and x.held >= 1 and x.held <= 2 end,
    overstretched = function(c, o) return o.against ~= nil and C.beside(c, o.site, o.against) == 0 end,
    worn_out = function(c, o) return c.count.no_rest >= 3 and recently((c.met[o.against] or {}).last, c, 1) end,
    feint = function(c, o, s, x) return o.kind == "relief" and x.met.beaten > 0 end,
    bait = function(c, o) return (c.count.looted or 0) >= 3 and o.kind == "attack" end,
    a_minutes_peace = function(c) return (c.count.last_wounded or 0) >= 8 end,
    known_face = function(c, o) return o.commander ~= nil end,
    deserters = function(c, o, s, x) return c.count.streak <= -2 or x.met.streak >= 3 end,
    skeleton_force = function(c, o) return #c.plans == 0 end,
    everything_we_have = function(c, o, s, x) return o.commander ~= nil and x.mine end,
    wrong_map = function() return false end,                  -- only an event brings it
    listening_in = function(c, o) return beside(c, o, "you", "vox") or (C.tagged(o.site, "vox") and C.holds(c, o.site)) end,
    bad_signal = function(c, o) return c.count.sites_lost ~= nil and not any_held(c, "you", "vox") end,
    second_wave = function(c, o) return o.against ~= nil and C.beside(c, o.site, o.against) >= 2 end,
    vox_blackout = function(c, o, s) return C.tagged(o.site, "vox") and s.damage >= 1 end,
    empty_racks = function(c) return recently(c.convoy_lost, c, 3) end,
    once_each = function(c) return c.count.no_rest >= 6 end,
    open_sky = tagged("air", "dock"),
    grounded = function(c, o) return o.place == "thornmere" and not C.holds(c, "the_burn") end,
    guns_in_range = function(c, o) return beside(c, o, "you", "guns") or (o.against ~= nil and beside(c, o, o.against, "guns")) end,
    no_beds_left = function(c) return #C.those(c, function(p) return p.state == "wounded" and not p.vehicle end) >= 10 end,
    field_hospital = tagged("medicine"),
    dry_tanks = function(c) return C.is_dry(c) end,
    spare_parts = tagged("parts"),
    somebody_selling = tagged("loot", "town"),
    good_food = function(c, o, s, x) return x.tally.has.harrows_tithe ~= nil or x.tally.has.the_slaughter_yards ~= nil end,
    last_crate = function(c, o, s) return s.battles >= 3 end,
    good_batch = holds("the_pour"),
    mixed_bag = function(c, o, s) return s.battles >= 3 or o.site == "slagside" end,
    cut_off = function(c, o, s, x) return x.mine and C.beside(c, o.site, "you") == 0 end,
    priority_target = function(c, o, s, x) return x.met.lost >= 2 end,
    rationed = function(c) return C.is_hungry(c) or C.is_dry(c) end,

    -- What your war has done ----------------------------------------------------------------------------------------------
    hatch_you_left_open = function(c, o, s) return s.tunnels == "open" end,
    hatch_you_shut = function(c, o, s) return s.tunnels == "shut" end,
    hes_back = function(c, o) return o.commander ~= nil and c.rivals[o.commander].ready ~= nil end,
    their_last_hero = function(c, o, s, x) return (x.met.heroes or 0) > 0 end,
    hungry_column = function(c) return C.is_hungry(c) end,
    well_fed = function(c, o, s, x) return x.tally.has.harrows_tithe ~= nil or x.tally.has.gants_furnace ~= nil end,
    volunteers = function(c, o) return c.places[o.place] ~= nil and (c.places[o.place].saved or 0) > 0 end,
    nobody_opens_a_door = function(c, o) return c.places[o.place] ~= nil and c.places[o.place].abandoned == true end,
    known_by_name = function(c) return #C.those(c, function(p) return C.has(p.traits, "marked") ~= nil and C.is_fit(c, p) end) > 0 end,
    green_replacements = function(c)
      local new, all = 0, 0
      for _, p in ipairs(c.people) do
        if p.state == "fit" and not p.vehicle then all, new = all + 1, new + (p.battles == 0 and 1 or 0) end
      end
      return c.count.lost >= 12 and new * 3 >= all
    end,
    old_hands = function(c, o, s) return (s.yours or 0) >= 2 end,
    same_trenches = function(c, o, s) return (s.yours or 0) >= 1 and s.damage >= 1 end,
    captured_guns = function(c, o, s) return s.left_guns == true end,
    yours_now = function(c) return c.stolen_gun == true end,
    burnt_bridge = function(c, o) return c.places[o.place] ~= nil and recently(c.places[o.place].bridge, c, 12) end,
    their_supplies_burn = function(c, o) return recently((c.sides[o.against or "one"] or {}).sabotaged, c, 2) end,
    sleepless = function(c) return c.count.no_rest >= 4 end,
    rested = function(c) return recently(c.rested, c, 1) end,
    theyve_learned = function(c) return (c.count.same_card or 0) >= 3 end,
    debt_called_in = function(c) return (c.count.helped or 0) >= 2 end,

    -- Your army -----------------------------------------------------------------------------------------------------------
    full_strength = function(c) return (c.count.light_losses or 0) >= 3 end,
    whiteshields = function(c) return c.count.lost >= 60 end,
    inspection = function(c) return c.count.streak >= 4 end,
    clear_vox = function(c, o)
      for _, id in ipairs(C.held(c, "you")) do if C.place_of(id) == o.place and C.tagged(id, "vox") then return true end end
      return false
    end,
    letters_from_home = function(c) return c.turn % 9 == 0 end,
    no_officers = function(c)
      local lead = W.armies[c.sides.you.army].roles.leader
      return #C.those(c, function(p) return p.unit == lead and p.state == "wounded" end) >= 2
    end,
    penal_detail = function(c) return C.majority(c, "bridle") == "you" end,
    armour_attached = function(c) return (c.totals.standing or 0) >= 4 end,
    fire_plan = function(c, o)
      for _, id in ipairs(C.site(o.site).next) do if C.holds(c, id) and c.turn - c.sites[id].since >= 2 then return true end end
      return false
    end,
    sappers_forward = function(c, o, s, x) return x.mine and s.fortified == true end,
    priest_on_the_line = function(c) return any_held(c, "you", "shrine") end,
    overlapping_fire = function(c) return c.fought > 0 and (c.count.last_lost or 0) <= 2 and (c.count.last_brought or 0) >= 15 end,
    lost_company = function(c, o, s) return s.from ~= nil and s.from ~= "you" and s.owner ~= "you" and s.dead >= 6 end,
    rough_passage = function(c, o) return C.beside(c, o.site, "you") == 0 and o.kind == "attack" end,
    the_quota = function(c) return c.count.no_rest >= 5 end,
    nobody_is_coming = function(c, o)
      for _, p in ipairs(c.plans) do if p.site ~= o.site and C.holds(c, p.site) then return true end end
      return false
    end,
    big_breakfast = function(c) return recently(c.last_win, c, 1) and not C.is_hungry(c) end,
    no_breakfast = function(c) return C.is_hungry(c) or #c.people > 110 end,
    two_bosses = function(c) return recently(c.mob_joined, c, 2) end,
    da_boss_iz_watchin = function(c) return c.count.streak >= 3 end,
    grot_uprising = had("small_lost", 12),
    borrowed_tanks = function(c) return recently(c.wreck_joined, c, 5) end,
    too_many_meks = holds("mek_row"),
    loot_first = function(c) return c.money < 20 end,
    proppa_sneaky = function(c) return c.rivals.da_kernel ~= nil and c.rivals.da_kernel.state == "gone" or c.flags.kernel_friend == true end,
    squigs_for_everybody = holds("squig_town"),
    beef = function(c) return recently(c.last_win, c, 1) and (c.totals.mobs or 0) >= 3 end,
    fresh_off_da_rok = function(c) return (c.totals.noise or 0) >= 5 end,
    doks_day_off = function(c) return #C.those(c, function(p) return p.state == "wounded" end) >= 12 end,
    best_seats = function(c) return (c.totals.mobs or 0) >= 4 end,
    biggest_hat = function(c, o, s, x) return (x.met.heroes or 0) > 0 and (s.yours or 0) > 0 end,
    go_on_then = function(c) return c.count.streak < 0 end,
    fresh_from_the_pool = function(c) return c.money < 15 and c.fought > 0 end,
    starved = function(c) return C.is_hungry(c) or (c.count.lean or 0) >= 2 end,
    gorged = function(c) return (c.count.last_eaten or 0) >= 40 end,
    one_mind = function(c) return unit_count(c, function(u) return u.node end) <= 1 end,
    many_voices = function(c) return unit_count(c, function(u) return u.node end) > unit_count(c, function(u) return u.follows end) end,
    trail_of_scent = function(c, o) return C.beside(c, o.site, "you") > 0 and unit_count(c, function(u) return u.id == W.armies[c.sides.you.army].roles.scout end) > 0 end,
    hibernating = function(c, o, s) return s.from == "you" or (s.yours or 0) >= 2 end,
    feral_tide = function(c, o, s, x) return x.mine and x.held >= 4 end,
    old_prey = function(c, o, s, x) return x.met.beaten >= 3 end,
    brood_mother = function(c, o, s, x) return x.mine and s.tower ~= nil end,
    burrowers = function(c, o)
      for _, id in ipairs(C.site(o.site).next) do if C.holds(c, id) and c.turn - c.sites[id].since >= 3 then return true end end
      return false
    end,
    acid_blood = function(c, o, s, x) return x.met.fought >= 3 and W.armies[x.enemy].control == "mob" end,
    silent_approach = function(c) return (c.totals.alarm or 0) >= 6 end,
    changing_skin = function(c) return c.last_against ~= nil and c.before_last ~= nil and c.last_against ~= c.before_last end,
    wounded_node = function(c)
      return #C.those(c, function(p) return p.state == "wounded" and C.unit(p.unit).node and p.back == c.turn + 1 end) > 0
    end,
    ripper_tide = function(c, o, s) return s.dead >= 15 end,
    last_of_the_tendril = function(c, o) return C.beside(c, o.site, "you") == 0 end,

    -- Theirs --------------------------------------------------------------------------------------------------------------
    gun_line = function(c, o, s, x) return not x.mine and x.held >= 2 end,
    registered_targets = function(c, o, s, x) return s.damage >= 1 and (s.fought or {})[1] == o.against end,
    commissars = function(c, o, s, x) return x.met.beaten >= 1 end,
    armoured_fist = function(c, o) return any_held(c, o.against, "fuel") end,
    snipers_in_the_ruins = function(c) return c.count.wins >= 12 end,
    fortress_company = tagged("fort"),
    counter_attack = function(c, o) return C.majority(c, o.place) == o.against end,
    airborne = function(c, o)
      for _, id in ipairs(C.held(c, o.against)) do if C.place_of(id) == o.place and (C.tagged(id, "dock") or C.tagged(id, "air")) then return true end end
      return false
    end,
    tank_ace = function(c, o, s, x) return (x.met.aces or 0) > 0 end,
    minefields_marked = function(c, o, s, x) return not x.mine and x.held >= 2 and c.count.no_rest >= 1 end,
    short_of_everything = function(c, o) return recently(c.sides[o.against].sabotaged, c, 5) end,
    vox_relay = function(c, o) return not any_held(c, o.against, "vox") end,
    conscript_wave = function(c, o, s, x) return x.met.killed >= 120 end,
    final_protective_fire = function(c, o, s, x) return not x.mine and C.beside(c, o.site, o.against) == 0 end,
    green_tide = function(c, o, s, x) return not x.mine and x.held >= 6 end,
    speed_freeks = function(c, o) return o.commander == "boss_zoggit_redwheel" or o.template == "speed_mob" end,
    kommandos_about = function(c, o, s, x) return x.mine and x.held >= 3 end,
    dread_mob = function(c, o, s, x) return not x.mine and x.held >= 4 and C.tagged(o.site, "parts") end,
    da_big_red_button = function(c, o, s, x) return x.met.beaten >= 2 end,
    nob_squad = function(c, o, s, x) return (x.met.heroes or 0) > 0 end,
    drums_in_the_distance = function(c, o, s, x) return x.met.streak <= -2 end,
    looted_armour = had("vehicles_lost"),
    fightin_over_loot = function(c, o, s, x) return not x.mine and x.held <= 1 and C.tagged(o.site, "loot") end,
    rokkits = function(c) return unit_count(c, function(_, p) return p.vehicle end) >= 3 end,
    squig_stampede = function(c, o) return C.owner(c, "squig_town") == o.against end,
    stormboyz_overhead = function(c, o, s, x) return x.met.beaten >= 2 end,
    bubblechukka = function(c, o) return (c.count.same_card or 0) >= 1 and c.last_against == o.against end,
    cant_be_bothered = function(c, o, s, x) return not x.mine and x.held >= 5 and s.battles == 0 end,
    endless = function(c, o, s, x) return not x.mine and x.held >= 3 and s.damage == 0 end,
    lictor_loose = function(c, o) return c.last_against == o.against end,
    under_your_feet = function(c, o) return not c.flags.nothing_below and beside(c, o, o.against, "below") end,
    living_artillery = function(c, o, s, x) return x.mine and s.fortified == true end,
    alpha_beast = function(c, o, s, x) return (x.met.aces or 0) > 0 end,
    psychic_scream = function(c, o, s, x) return (x.met.psykers or 0) > 0 end,
    spore_chimneys = function(c, o) return C.majority(c, o.place) == o.against end,
    hidden_among_us = function(c, o, s) return C.tagged(o.site, "people") and s.from == o.against end,
    it_remembers = function(c, o) return c.last_against == o.against and c.last_place == o.place end,
    adapted = function(c, o, s, x) return (c.count.same_method or 0) >= 3 end,
    genestealer_night = function(c, o) return o.place == "mother_of_splinters" end,
    winged_swarm = function(c, o)
      for _, p in ipairs(c.next_plans or {}) do if p.side == o.against and C.place_of(p.site) == o.place then return true end end
      return false
    end,
    the_node_runs = had("nodes_killed", 3),
    feeding_frenzy = function(c, o) return not any_held(c, o.against, "food") and not any_held(c, o.against, "bodies") end,

    -- The two of you ------------------------------------------------------------------------------------------------------
    friendly_fire = function(c) return c.flags.outlaws == true end,
    thin_line = function(c, o, s, x) return x.mine and C.beside(c, o.site, o.against) >= 1 end,
    ladz_at_the_wire = function(c, o, s, x) return x.mine and (s.held_alone ~= nil or s.fortified == true) end,
    wounded_boss = function(c, o) return o.commander ~= nil and c.rivals[o.commander].beaten > 0 end,
    stolen_standard = function(c, o, s) return s.from == "you" end,
    loud_enough_for_two = function(c, o, s, x) return x.met.streak <= -1 or C.beside(c, o.site, o.against) >= 3 end,
    hold_the_pyres = function(c, o, s, x) return x.met.fought >= 2 end,
    nerves = function(c, o, s, x) return x.met.fought <= 3 end,
    last_magazine = function(c, o) return c.last_against == o.against and recently((c.met[o.against] or {}).last, c, 1) and c.before_last == o.against end,
    synaptic_static = function(c, o, s, x) return x.met.fought >= 8 and any_held(c, "you", "vox") end,
    shooting_gallery = function(c, o, s, x) return not x.mine and x.held >= 3 end,
    officers_hat = had("heroes_killed"),
    nice_tanks = function(c) return c.count.vehicles_lost > 0 end,
    tunnel_under = function(c, o, s, x) return not x.mine and C.beside(c, o.site, "you") > 0 end,
    whose_waaagh = function(c) return (c.totals.noise or 0) >= 5 end,
    crunchy_ones = function(c, o, s, x) return x.met.beaten >= 1 end,
    dead_bugs = function(c, o, s, x) return x.met.killed >= 40 end,
    no_shouting_back = function(c, o, s, x) return x.met.fought <= 3 end,
    spores_in_the_beer = function(c, o) return C.majority(c, o.place) == o.against end,
    soft_shells = function(c, o, s, x) return x.met.beaten >= 2 end,
    voice_in_the_vox = function(c) return (c.totals.voice or 0) >= 1 end,
    burning_ground = function(c, o, s, x) return x.met.fought >= 3 or (c.totals.alarm or 0) >= 3 end,
    the_officers_mind = function(c, o) return o.commander ~= nil end,
    shelter_full = function(c, o) return C.eaten(c) > 0 and C.tagged(o.site, "people") end,
    too_much_noise = function(c, o) return o.against ~= nil and C.beside(c, o.site, o.against) >= 2 end,
    green_spores = function(c, o, s) return s.dead >= 6 end,
    cannibals = function(c, o) return C.majority(c, o.place) == nil end,
    pool_war = tagged("nest"),
    one_survives = function(c, o) return o.against ~= nil and c.sides[o.against].origin == c.sides.you.origin end,
  }
  C.CAUSES = F

  --- What the causes ask often about an offer.
  function C.view(c, offer)
    local s = c.sites[offer.site]
    local against = offer.against and c.sides[offer.against]
    local met = c.met[offer.against] or { fought = 0, beaten = 0, lost = 0, streak = 0, killed = 0 }
    return {
      mine = s.owner == "you", enemy = offer.kin and c.sides.you.army or against and against.army, eater = offer.against and C.side(c, offer.against).eats,
      held = c.turn - s.since, tally = C.tally(c), met = met,
    }
  end

  --- Whether a battle is fought in the dark.
  function C.is_dark(offer)
    if C.TYPES[offer.type] and C.TYPES[offer.type].dark then return true end
    for _, e in ipairs(offer.conditions or {}) do if C.has(DARK, e.id) then return true end end
    return false
  end

  --- Writes down what a battle was, for the causes, for what unlocks new troops, and for the events.
  function C.count_battle(c, offer, result, won)
    local n, s, tally = c.count, c.sites[offer.site], result.tally or {}
    s.battles, s.last, s.last_won, s.yours = s.battles + 1, c.turn, won, (s.yours or 0) + 1
    local axis, allied = (result.sides or {}).axis or {}, (result.sides or {}).allied or {}
    s.dead = s.dead + C.round(((axis.dead or 0) + (allied.dead or 0)) / 2)
    s.wrecks = (s.wrecks or 0) + (tally.vehicles or 0)
    s.fought = { "you", offer.against }
    if won then c.won_at, c.won_against, c.last_win, c.lost_at = offer.site, offer.against, c.turn, nil
    else c.lost_at, c.won_at, c.won_against = offer.site, nil, nil end
    c.before_last = c.last_against
    local met = c.met[offer.against or "kin"] or { fought = 0, beaten = 0, lost = 0, streak = 0, killed = 0, heroes = 0, psykers = 0 }
    c.met[offer.against or "kin"] = met
    met.fought, met.last, met.killed = met.fought + 1, c.turn, met.killed + (axis.dead or 0)
    if won then met.beaten, met.streak = met.beaten + 1, math.max(1, met.streak + 1)
    else met.lost, met.streak = met.lost + 1, math.min(-1, met.streak - 1) end
    met.aces = (met.aces or 0) + (tally.aces or 0)
    met.heroes, met.psykers = met.heroes + (tally.leaders or 0), met.psykers + (tally.psykers_lost or 0)
    n.light_losses = (allied.dead or 0) <= 3 and (n.light_losses or 0) + 1 or 0
    n.last_eaten = axis.dead or 0
    n.lean = (axis.dead or 0) < 10 and (n.lean or 0) + 1 or 0
    if offer.type == "convoy" and not won then c.convoy_lost = c.turn end
    if won and (offer.type == "sabotage" or offer.type == "battery") and offer.against then c.sides[offer.against].sabotaged = c.turn end
    if won and C.has({ "loot_run", "scavenge", "retrieve", "race" }, offer.type) then n.looted = (n.looted or 0) + 1 end
    if not won and result.outcome == "withdraw" then s.left_guns = true end
    if won and C.tagged(offer.site, "people") then c.places[offer.place].saved = (c.places[offer.place].saved or 0) + 1 end
    -- What the battle counted: see ARCHITECTURE, section 6.
    for id, key in pairs({
      vehicles = "vehicles_killed", leaders = "heroes_killed", nodes = "nodes_killed", psykers = "psykers_killed", air = "air_seen", fire = "fire_seen",
      tunnels = "tunnels_used", nodes_lost = "nodes_sniped", small_lost = "small_lost",
    }) do n[key] = (n[key] or 0) + (tally[id] or 0) end
    local scout = W.armies[c.sides.you.army].roles.scout
    if won then
      for _, body in ipairs(result.people or {}) do
        if body.unit == scout then n.scout_wins = (n.scout_wins or 0) + 1 break end
      end
    end
    local method = C.method(c, result)
    n.same_method = method == c.last_method and (n.same_method or 1) + 1 or 1
    c.last_method = method
    local card = (tally.cards or {})[1]
    n.same_card = card and card == c.last_card and (n.same_card or 0) + 1 or 0
    c.last_card = card
  end

  -- For the offers: a test of a tag, a neighbour, somebody's sites.
  C.any_held = any_held
  C.recently = function(c, turn, n) return recently(turn, c, n) end
end
