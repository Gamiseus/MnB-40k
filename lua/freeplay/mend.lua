-- A saved game that another version of the mod has made. What isn't in this one any more gets a stand-in or goes, and what is new
-- since then gets its first value. A game of this version comes out as it went in.
local W = MnB40k

return function(F, C)
  local PAID = 40                                       -- for a room that isn't there any more

  local function sift(list, keep) for i = #(list or {}), 1, -1 do if not keep(list[i]) then table.remove(list, i) end end end
  local function sift_ids(t, keep) for _, id in ipairs(C.sorted(t or {})) do if not keep(id) then t[id] = nil end end end
  local function goods(cargo) sift_ids(cargo, function(id) return F.GOODS[id] end) end

  local function mend_world(f)
    local w, rules = f.world, F.rules
    for _, id in ipairs(C.sorted(rules.factions)) do
      if id ~= "anybody" and not rules.factions[id].late and not w.factions[id] then F.map.add_faction(w, id, rules.factions[id]) end
    end
    sift_ids(w.factions, function(id) return id == "yours" or rules.factions[id] end)
    for _, a in pairs(w.factions) do for _, key in ipairs({ "like", "war", "truce" }) do sift_ids(a[key], function(id) return w.factions[id] end) end end
    -- An outpost of yours is a place that the rules don't know.
    sift_ids(w.places, function(id) return rules.places[id] or w.places[id].name end)
    for _, id in ipairs(C.sorted(rules.places)) do if not w.places[id] then F.map.found(w, id, rules.places[id]) end end
    for _, p in pairs(w.places) do
      if p.owner and not w.factions[p.owner] then p.owner = "free" end
      for _, key in ipairs({ "stock", "makes", "eats" }) do goods(p[key]) end
      for _, g in ipairs(C.sorted(F.GOODS)) do p.stock[g] = p.stock[g] or F.map.wants(p, g) end
    end
    for _, id in ipairs(C.sorted(w.parties)) do
      local p = w.parties[id]
      if id ~= f.party and (not rules.kinds[p.kind] or p.faction and not w.factions[p.faction]) then F.map.remove(w, p)
      else
        goods(p.cargo)
        for _, key in ipairs({ "at", "home", "siege" }) do if p[key] and not w.places[p[key]] then p[key] = nil end end
        if p.goal and p.goal.place and not w.places[p.goal.place] then p.goal = nil end
      end
    end
  end

  local function mend_crew(f)
    local line = W.armies[f.sides.you.army].roles.line
    local kit, traits = W.data("kit").equipment, W.data("campaign").traits
    for _, p in ipairs(f.people) do
      if not C.unit(p.unit) then p.unit = line end
      if p.companion and not F.COMPANIONS[p.companion] then p.companion = nil end
      if p.kit and not kit[p.kit] then p.kit, p.kit_owner = nil, nil end
      if p.of and not F.TREES[p.of] and not F.FACTIONS[p.of] then p.of = "free" end
      sift(p.traits, function(id) return traits[id] ~= nil end)
      if p.by and not F.FACTIONS[p.by] then p.by = "pirates" end
      if p.held and not f.world.places[p.held] then p.held = F.prison(f, p.by) end
      if p.at and p.at ~= "away" and not f.world.places[p.at] then p.at = nil end
    end
    for _, d in ipairs(f.dead) do if not C.unit(d.unit) then d.unit = line end end
    sift_ids(f.quests, function(id) return F.COMPANIONS[id] or F.GOALS[id] end)
    sift_ids(f.posts, function(id) return F.POSTS[id] end)
  end
  local function mend_ship(f)
    local s = f.ship
    if not F.SHIPS[s.kind] then s.kind = F.BACKGROUNDS[f.you.background].ship or "cutter" end
    goods(s.cargo)
    goods(f.costs)
    sift(s.rooms, function(r)
      if F.ROOMS[r.id] then return true end
      F.pay(f, PAID, "A room that isn't there any more")
    end)
  end
  local function mend_port(f, here)
    sift(here.jobs, function(j) return F.JOBS[j.kind] and f.world.places[j.to] and (not j.from or f.world.places[j.from]) end)
    sift(here.recruits, function(r) return C.unit(r.unit) ~= nil and (not r.of or F.TREES[r.of] ~= nil or F.FACTIONS[r.of] ~= nil) end)
    sift(here.ships, function(s) return F.SHIPS[s.kind] ~= nil end)
    sift(here.bar, function(id) return F.COMPANIONS[id] ~= nil end)
  end

  --- Makes a game fit for this version. false when its army can't be played now: then it stays as it is.
  function F.mend(f)
    local you = f.sides.you
    if not W.armies[you.army] or #(W.armies[you.army].problems or {}) > 0 then return false end
    for key, value in pairs(F.blank()) do if f[key] == nil then f[key] = value end end
    if not F.BACKGROUNDS[f.you.background] then
      f.you.background = you.army == "orks" and "freebooter_ork" or "guard_deserter"
      f.options.background = f.you.background
    end
    if you.origin and not W.data("origins")[you.origin] then you.origin = F.BACKGROUNDS[f.you.background].origin or "cadian" end
    mend_world(f)
    mend_crew(f)
    mend_ship(f)
    sift_ids(f.seen, function(id) return f.world.places[id] end)
    for _, here in pairs(f.seen) do mend_port(f, here) end
    local at = F.party(f).at
    if f.here and not f.world.places[f.here.place] then f.here = nil elseif f.here then mend_port(f, f.here) end
    if not at then f.here = nil elseif not f.here then F.arrive_at(f, at) end
    sift(f.jobs, function(j) return F.JOBS[j.kind] and f.world.places[j.to] and (not j.from or f.world.places[j.from]) end)
    sift(f.later, function(l) return not l.event or F.EVENTS[l.event] ~= nil end)
    sift(f.hunts, function(h) return not h.faction or f.world.factions[h.faction] ~= nil end)
    sift(f.prisoners, function(p) return not p.faction or f.world.factions[p.faction] ~= nil end)
    sift_ids(f.businesses, function(id) return F.BUSINESSES[id] and f.world.places[f.businesses[id].place] end)
    for _, key in ipairs({ "next", "shown", "last" }) do if f.war[key] and not f.world.places[f.war[key]] then f.war[key] = nil end end
    sift_ids(f.holds, function(id) return f.world.places[id] end)
    for _, key in ipairs({ "contract", "oath" }) do if f[key] and not f.world.factions[f[key].faction] then f[key] = nil end end
    if f.event and not F.EVENTS[f.event.id] then f.event = nil end
    if f.captive and not f.world.places[f.captive.place] then f.captive = nil end
    local b = f.battle
    if b then
      if b.faction and not F.FACTIONS[b.faction] then b.faction, b.army, b.origin = "pirates", "guard", "cadian" end
      if not W.data("origins")[b.origin] then b.origin = F.FACTIONS[b.faction].origin or "cadian" end
      if b.template and not W.data("templates")[b.template] then b.template = nil end
      if b.place and not f.world.places[b.place] then b.place = nil end
      for _, id in ipairs(b.conditions or {}) do if not W.data("conditions")[id] then b.conditions = nil break end end
      if not W.data("battles")[b.type] then b.type = "meeting_engagement" F.map_for_battle(f, b) elseif not W.data("maps")[b.map] then F.map_for_battle(f, b) end
    end
    return true
  end
end
