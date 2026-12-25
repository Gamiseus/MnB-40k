-- Finds the armies: factions/<army>.lua in this mod, and in every mod that requires it. A pack from another mod brings under
-- `data` what data/ has for ours, and gets what it leaves out from the plain rules below. One that can't work is refused with
-- a sentence for each thing that is wrong, before any other file sees it. W.check in core.lua looks at the rest.
local W = MnB40k
local MOD = "mud_and_blood_40000"
local M = {}
local REFUSED = {}                 -- the sentences, for the page where an army is chosen
W.armies, W.refused = {}, REFUSED

-- What a row has to say, by kind. A row is one thing of `data`: a unit, a weapon, a card.
local NEEDS = {
  units = { name = "string", text = "string", cost = "number", hp = "number", cbt = "number", speed = "number", morale = "number", armour = "number", weapon = "string" },
  vehicles = { name = "string", text = "string", cost = "number", hp = "number", armour = "table", pace = "string", stands_on = "table" },
  weapons = { name = "string", range = "number", damage = "number", penetration = "number", magazine = "number" },
  cards = { name = "string", text = "string", price = "number", cools = "number" },
  origins = { name = "string", text = "string" }, commanders = { name = "string", text = "string" }, templates = { name = "string", text = "string" },
}
local PACK = {
  name = "string", roles = "table", data = "table", units = "table", heavies = "table", plays = "table", difficulty = "number", control = "string",
  purse = "table", doctrine = "table", muster = "table", names = "table", hub = "table", redoubt = "table", campaign = "table", theme = "table", finds = "table",
  ranks = "table", grades = "table", tanks = "table", flamers = "string", commanders = "table", origins = "table", leanings = "table", cards = "table", scale = "number", voice = "string",
}

local function sorted(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  return keys
end
local function fill(t, plain) for k, v in pairs(plain) do if t[k] == nil then t[k] = v end end return t end

-- What keeps a pack from another mod out, a list of sentences.
local function faults(pack, id)
  local out = {}
  local function bad(text, ...) out[#out + 1] = text:format(...) end
  local function types(t, needs, what, all)
    for _, key in ipairs(sorted(needs)) do
      local is = type(t[key])
      if is == "nil" and all then bad('%s has no "%s", which should be a %s.', what, key, needs[key])
      elseif is ~= "nil" and is ~= needs[key] then bad('"%s" of %s should be a %s, and it is a %s.', key, what, needs[key], is) end
    end
  end
  if type(pack) ~= "table" then return { "the file has to return a table, as the template does." } end
  types(pack, PACK, "the pack")
  if out[1] then return out end
  if pack.id ~= id then bad('its id is "%s", and it has to be "%s" like the name of the file.', tostring(pack.id), id) end
  if W.armies[id] then bad('there already is an army with the id "%s".', id) end
  if not pack.name then bad('the pack has no "name".') end
  if not (pack.data and type(pack.data.units) == "table" and next(pack.data.units)) then bad('it has no units. They go into "data", under "units".') return out end
  for _, kind in ipairs(sorted(pack.data)) do
    local rows = pack.data[kind]
    if not NEEDS[kind] or type(rows) ~= "table" then bad('"data" can\'t have "%s". It can have units, vehicles, weapons, cards, origins, commanders and templates.', tostring(kind))
    else
      for _, name in ipairs(sorted(rows)) do
        local row, what = rows[name], ('"%s" in %s'):format(tostring(name), kind)
        if type(row) ~= "table" or not tostring(name):find("^%l[%l%d_]*$") then bad("%s has to be a table, with an id of lower case letters, digits and underscores.", what)
        else
          types(row, NEEDS[kind], what, true)
          local there = kind == "units" and "vehicles" or kind == "vehicles" and "units"
          if W.data(kind)[name] or there and W.data(there)[name] then bad("%s has an id that is taken. Use another one.", what) end
          if row.trait ~= nil and not (type(row.trait) == "table" and row.trait.name and row.trait.text) then bad("the trait of %s needs a name and a text.", what) end
          if row.skills ~= nil and type(row.skills) ~= "table" then bad("the skills of %s have to be a list.", what)
          else
            for i, skill in ipairs(row.skills or {}) do
              if type(skill) ~= "table" or not (skill.id and skill.name and skill.text) then bad("skill %d of %s needs an id, a name and a text.", i, what) end
            end
          end
        end
      end
    end
  end
  local drives
  for _, row in pairs(pack.data.vehicles or {}) do drives = drives or type(row) == "table" and row.seats and not row.reinforcement end
  if not drives then bad('it needs a vehicle with "seats" in "data" under "vehicles". Convoys, Breach Line and some other battles send one.') end
  if pack.creatures then bad("an army of creatures can't come from another mod.") end
  for _, name in ipairs(sorted(pack.data.vehicles or {})) do
    local row, own = pack.data.vehicles[name], (pack.heavies or {})[name]
    if type(own) ~= "table" or type(own.guns or own.choices) ~= "table" then bad('the vehicle "%s" needs an entry in "heavies" that says where its guns are.', name) end
    if type(row) == "table" and type(row.armour) == "table" and not (row.armour.front and row.armour.rear) then bad('the armour of the vehicle "%s" needs "front" and "rear".', name) end
    if type(row) == "table" and type(row.stands_on) == "table" and not (row.stands_on.allied and row.stands_on.axis) then bad('"stands_on" of the vehicle "%s" needs a vehicle of the game for "allied" and one for "axis".', name) end
  end
  for _, list in ipairs({ { "units", pack.units, { "units" } }, { "heavies", pack.heavies, { "vehicles", "units" } }, { "origins", pack.origins, { "origins" } }, { "commanders", pack.commanders, { "commanders" } } }) do
    for _, name in ipairs(sorted(list[2] or {})) do
      local found
      for _, kind in ipairs(list[3]) do found = found or (pack.data[kind] or {})[name] end
      if not found then bad('"%s" names "%s", and there is no such thing in "data".', list[1], tostring(name)) end
    end
  end
  if not next(pack.data.origins or {}) then bad('it needs at least one origin (its regiments, clans or whatever they are), in "data" under "origins".') end
  for _, role in ipairs({ "line", "leader", "heavy", "at", "scout", "elite", "support" }) do
    local unit = (pack.roles or {})[role]
    if not unit or not pack.data.units[unit] then bad('the role "%s" %s.', role, unit and ('is given to "%s", and there is no such unit'):format(tostring(unit)) or "has no unit") end
  end
  return out
end

-- What a pack says and none of ours does: most of the time a key that was typed wrong. Its own rules may read it, so it's only a warning.
local function strange(pack)
  local known = {}
  local function learn(kind, t) known[kind] = known[kind] or {} for key in pairs(t) do known[kind][key] = true end end
  learn("the pack", PACK) learn("the pack", { id = 1 })
  for _, ours in pairs(W.armies) do if ours.mod == MOD then
    learn("the pack", ours)
    for _, more in pairs(ours.units) do learn("units", more) end
    for _, more in pairs(ours.heavies) do learn("heavies", more) end
  end end
  for kind in pairs(NEEDS) do for _, row in pairs(W.data(kind)) do learn("data." .. kind, row) end end
  local function look(kind, t, what)
    for _, key in ipairs(sorted(t)) do
      if not known[kind][key] then
        QM.Log.warn("MnB40k", ('%s: nothing of ours reads "%s" in %s. It may be a typing mistake.'):format(pack.name, tostring(key), what), MOD)
      end
    end
  end
  look("the pack", pack, "the pack")
  for _, kind in ipairs({ "units", "heavies" }) do for id, row in pairs(pack[kind] or {}) do look(kind, row, ("%s.%s"):format(kind, id)) end end
  for kind, rows in pairs(pack.data) do for id, row in pairs(rows) do look("data." .. kind, row, ("data.%s.%s"):format(kind, id)) end end
end

-- What a pack leaves out. Everything here can be said in the pack, and then that counts.
local function plain_rules(pack)
  local data, roles = pack.data, pack.roles
  for _, kind in ipairs(sorted(NEEDS)) do
    data[kind] = data[kind] or {}
    for id, row in pairs(data[kind]) do
      row.id, row.army = id, pack.id
      if row.trait then row.trait.id = row.trait.id or id end
    end
  end
  fill(pack, {
    units = {}, heavies = {}, cards = {}, origins = {}, plays = {}, difficulty = 2, control = "section", theme = { look = "plain" },
    names = {}, scale = 1, doctrine = {}, redoubt = {}, muster = {}, purse = {}, hub = {}, campaign = {}, finds = {},
  })
  fill(pack.names, { first = {}, last = {} })
  fill(pack.doctrine, { moves = "bounds" })
  fill(pack.purse, { name = "Supplies", start = 3, most = 10, every = 45 })
  fill(pack.hub, { people = "Barracks", kit = "Armoury", wall = "Wall of names" })
  -- Breach Line and some others ask for a commander by name.
  if not next(data.commanders) then
    local id = pack.id .. "_commander"
    data.commanders[id] = { id = id, army = pack.id, name = data.units[roles.leader].name, text = "Leads the " .. pack.name .. "." }
  end
  pack.commanders = pack.commanders or {}
  for id in pairs(data.commanders) do pack.commanders[id] = pack.commanders[id] or {} end
  local cars = sorted(data.vehicles)
  table.sort(cars, function(a, b) return data.vehicles[a].cost > data.vehicles[b].cost end)
  local top, small = cars[1], cars[#cars]
  fill(pack.campaign, { units = { tank = top, wreck = small, machine = small, monster = top }, called = "the " .. pack.name })
  if not pack.campaign.force then
    pack.campaign.force = { { roles.line, 20 }, { roles.leader, 2 } }
    for _, role in ipairs({ "heavy", "at", "scout", "support", "elite" }) do table.insert(pack.campaign.force, { roles[role], 1 }) end
  end
  pack.tanks = pack.tanks or { top, small }
  for _, id in ipairs(cars) do pack.heavies[id].scale = pack.heavies[id].scale or 1 end
  for _, def in pairs(pack.commanders) do
    def.unit = def.unit or roles.leader
    def.health = def.health or 2 * (data.units[def.unit] or { hp = 100 }).hp
  end
  for _, row in pairs(data.commanders) do row.origin = row.origin or sorted(data.origins)[1] end
  fill(pack.finds, { guns = { data.units[roles.elite].weapon }, heavy = data.units[roles.heavy].weapon })

  local muster = fill(pack.muster, { units = {}, vehicles = { { 200, 1 }, { 600, 4 } }, wants = {}, answers = { { units = { roles.at } } }, motor_pool = cars, origins = {}, templates = {} })
  muster.groups = muster.groups or { squad = { units = { roles.line }, size = { 5, 10 }, leaders = { roles.leader }, leader = "must" } }
  if not muster.templates.first then
    muster.templates.first = {
      { units = { roles.line }, always = true, groups = 3, n = { 5, 10 }, weight = 3 }, { units = { roles.at }, groups = 1 }, { units = { roles.heavy }, groups = 1, weight = 1 },
      { units = cars, groups = 1, weight = 1 },
    }
  end
  if not next(data.templates) then data.templates[pack.id .. "_force"] = { id = pack.id .. "_force", army = pack.id, name = "Mixed force", text = "Some of everything they have." } end
  for id in pairs(data.templates) do muster.templates[id] = muster.templates[id] or muster.templates.first end

  fill(pack.redoubt, {
    why = "You are holding the post so that everybody else can get away.", score = { each = 500, text = "%d people have got away.", none = "Nobody has got away yet." },
    builds = {
      { id = "wire", kind = "wire", name = "Barbed wire", price = 1, text = "A stretch of barbed wire. Whoever walks into it is stuck for a while." },
      { id = "bags", kind = "bags", name = "Sandbags", price = 1, text = "Three walls in a line. Soldiers behind them are hard to hit from the front." },
      { id = "gun", kind = "gun", name = "Gun pit", price = 4, text = "A heavy gun that shoots at every enemy within 560 pixels until somebody destroys it." },
    },
    leaders = { roles.leader }, people = {},
  })
  local function steps(names, plain)
    local out = {}
    for i, name in ipairs(plain) do out[i] = { id = pack.id .. i, name = names and names[i] or name } end
    return out
  end
  W.data("grades")[pack.id] = {
    ranks = steps(pack.ranks, { "Recruit", "Soldier", "Corporal", "Veteran" }),
    grades = steps(pack.grades, { "Lieutenant", "Captain", "Major", "Colonel", "Brigadier", "General", "Marshal", "High Marshal" }),
  }
end

-- Its rows go behind ours, in the order of their nr, or else of their ids.
local function join(pack)
  for kind in pairs(NEEDS) do
    local all, rows, last = W.data(kind), pack.data[kind], 0
    for _, row in pairs(all) do last = math.max(last, row.nr or 0) end
    local ids = sorted(rows)
    table.sort(ids, function(a, b)
      local x, y = rows[a].nr or 1e6, rows[b].nr or 1e6
      return x < y or x == y and a < b
    end)
    for i, id in ipairs(ids) do rows[id].nr, all[id] = last + i, rows[id] end
  end
end

--- The mod an army's files are in.
function M.home(army) return W.armies[army] and W.armies[army].mod or MOD end

local function read(mod, id)
  local ok, pack = pcall(W.file, "factions/" .. id .. ".lua", mod)
  if mod == MOD then
    assert(ok, pack)
    pack.mod, W.armies[id] = mod, pack
    return
  end
  local wrong = ok and faults(pack, id) or { "the file can't be read: " .. tostring(pack) }
  for _, text in ipairs(wrong) do
    REFUSED[#REFUSED + 1] = ("%s (%s/factions/%s.lua): %s"):format(ok and type(pack) == "table" and tostring(pack.name) or id, mod, id, text)
    QM.Log.error("MnB40k", REFUSED[#REFUSED], mod)
  end
  if wrong[1] then return end
  strange(pack)
  plain_rules(pack)
  join(pack)
  pack.mod, pack.guest, W.armies[id] = mod, true, pack
end
local function packs(mod)
  for _, name in ipairs(QM.Files.list(mod, "factions")) do
    local id = name:match("^(%l[%l%d_]*)%.lua$")
    if id then read(mod, id) end
  end
end

packs(MOD)
for _, mod in ipairs(QM.Files.mods()) do
  for _, needed in ipairs(mod.id ~= MOD and mod.needs or {}) do if needed == MOD then packs(mod.id) end end
end

--- What the other mods' armies do that no pack can say: lua/<army>.lua of each, after all files of ours.
function M.rules()
  for id, pack in pairs(W.armies) do
    if pack.guest then
      local ok, err = pcall(W.file, "lua/" .. id .. ".lua", pack.mod)
      if not ok then pack.broken = tostring(err) end
    end
  end
end

return M
