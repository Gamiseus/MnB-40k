-- A saved campaign that another version of the mod has made. What isn't in this one any more gets a stand-in or goes, and what is
-- new since then gets its first value. A campaign of this version comes out as it went in.
local W = MnB40k

local PAID = 60                            -- for a vehicle that isn't there any more

return function(C)
  -- What the ids in a saved entry have to be. Whatever else an entry says is numbers and words.
  local KNOWN = {
    site = C.site, place = function(id) return C.PLACES[id] end,
    type = function(id) return C.TYPES[id] and W.data("battles")[id] end, map = function(id) return W.data("maps")[id] end,
    template = function(id) return W.data("templates")[id] end, commander = function(id) return C.RIVAL_RULES[id] end,
    event = function(id) return C.EVENTS[id] end, unit = C.unit, item = function(id) return W.data("kit").equipment[id] end,
    card = function(id) return W.data("cards")[id] end, gift = function(id) return C.gift(id) or type(id) == "table" end,
  }
  -- An event may have the name of a site or a place under the same key.
  local function whole(e)
    for key, known in pairs(KNOWN) do if type(e[key]) == "string" and e[key]:match("^[%l%d_]+$") and not known(e[key]) then return false end end
    return true
  end
  -- What an event is about: a person by his number, or a site, a place or a commander by its id.
  local function about(x) return whole(x) and (type(x.at) ~= "string" or C.site(x.at)) and (type(x.id) ~= "string" or C.site(x.id) or C.PLACES[x.id] or C.RIVAL_RULES[x.id] or C.unit(x.id)) end
  local function sift(list, keep) for i = #(list or {}), 1, -1 do if not keep(list[i]) then table.remove(list, i) end end end
  -- The same for a table by ids.
  local function sift_ids(t, keep) for _, id in ipairs(C.sorted(t or {})) do if not keep(id) then t[id] = nil end end end
  local function condition(id) return W.data("conditions")[id] ~= nil end

  local function mend_offer(c, o)
    local op = o.op and C.told(c)
    if not whole(o) or o.op and not (op and op.operations[o.op]) then return false end
    for _, e in ipairs(o.conditions or {}) do if not condition(e.id) then return false end end
    sift(o.mods, function(m) return C.MODS[m.id] ~= nil and whole(m) and (m.id ~= "condition" or condition(m.n)) end)
    return true
  end
  local function mend_people(c)
    local line, gone = C.unit_id(c, "line"), {}
    local kit, traits, characters = W.data("kit").equipment, W.data("campaign").traits, W.data("characters")
    for _, p in ipairs(c.people) do
      if p.character and not characters[p.character] then p.character = nil end
      if p.plays and not characters[p.plays] then p.plays = nil end
      if not C.unit(p.unit) then
        if p.vehicle then gone[#gone + 1] = p else p.unit, p.n = line, C.own(c).broods and (p.n or 1) or nil end
      end
      if p.kit and not kit[p.kit] then p.kit, p.kit_owner = nil, nil end
      if p.gift and not C.gift(p.gift) then p.gift = nil end
      sift(p.traits, function(id) return traits[id] ~= nil end)
      if p.held and not C.site(p.held) or p.state == "hiding" and not C.site(p.site or "") then p.state, p.gone = "fit", nil end
      for _, key in ipairs({ "site", "held", "left_at", "at" }) do if p[key] and not C.site(p[key]) then p[key] = nil end end
      if p.from and not C.PLACES[p.from] then p.from = nil end
    end
    for _, p in ipairs(gone) do
      C.part_with(c, p)
      C.pay(c, PAID, p.name .. " isn't there any more")
    end
    for _, d in ipairs(c.dead) do if not C.unit(d.unit) then d.unit = line end end
  end
  local function mend_front(c)
    sift_ids(c.places, function(id) return C.PLACES[id] end)
    sift_ids(c.sites, C.site)
    sift_ids(c.promises, C.site)
    local systems = c.options.systems
    for _, id in ipairs(C.sites) do
      local place = C.place_of(id)
      if not systems or systems[C.system_of(place)] then
        c.places[place] = c.places[place] or { open = C.opens[place] <= c.act }
        c.sites[id] = c.sites[id] or C.new_site()
      end
    end
    if not c.places[c.home or ""] then c.home = C.place_of(C.held(c, "you")[1] or C.sorted(c.sites)[1]) end
    if c.last_place and not C.PLACES[c.last_place] then c.last_place = nil end
    for _, key in ipairs({ "last_site", "lost_at", "won_at" }) do if c[key] and not C.site(c[key]) then c[key] = nil end end
    for _, key in ipairs({ "tip", "hub_attack", "prize" }) do if c[key] and not whole(c[key]) then c[key] = nil end end
  end

  --- Makes a campaign fit for this version. false when one of its armies can't be played now: then it stays as it is.
  function C.mend(c)
    for _, side in pairs(c.sides) do if not W.armies[side.army] or #(W.armies[side.army].problems or {}) > 0 then return false end end
    for key, value in pairs(C.blank()) do if c[key] == nil then c[key] = value end end
    for _, side in pairs(c.sides) do
      if side.origin and not C.has(C.options().origins(side.army), side.origin) then side.origin = C.options().origins(side.army)[1] end
    end
    mend_front(c)
    sift_ids(c.rivals, function(id) return C.RIVAL_RULES[id] and W.data("commanders")[id] end)
    for _, r in pairs(c.rivals) do if r.uses and not KNOWN.template(r.uses) then r.uses = nil end end
    for _, key in ipairs({ "plans", "next_plans", "extra", "stock" }) do sift(c[key], whole) end
    sift(c.due, function(d) return whole(d) and C.EVENTS[d.event].parts and C.EVENTS[d.event].parts[d.part] and about(d.x) end)
    for _, list in ipairs({ c.later, c.saved or {} }) do
      sift(list, function(m) return C.MODS[m.id] ~= nil and whole(m) and (m.id ~= "condition" or condition(m.n)) end)
    end
    sift_ids(c.improvements, function(id) return W.data("campaign").improvements[id] end)
    sift_ids(c.unlocked, C.unit)
    sift(c.adaptations, function(id) return W.data("kit").adaptations[id] ~= nil end)
    if c.adapting then
      for _, id in ipairs(c.adapting) do if not W.data("kit").adaptations[id] then c.adapting = nil break end end
    end
    mend_people(c)
    if c.asking and not (C.EVENTS[c.asking.id] and about(c.asking.x)) then c.asking = nil end
    if c.coming and not C.EVENTS[c.coming] then c.coming = nil end
    local e = c.event
    if e and not (about(e.x or {}) and (e.rival and C.RIVAL_RULES[e.rival] and C.RIVAL_RULES[e.rival].ask or C.EVENTS[e.id])) then c.event = nil end
    -- One battle that can't be fought any more, and the turn has others.
    for _, o in ipairs(c.over and {} or c.offers) do
      if not mend_offer(c, o) then
        C.make_offers(c)
        c.taken = nil
        break
      end
    end
    if c.split then C.mend(c.split) end
    return true
  end
end
