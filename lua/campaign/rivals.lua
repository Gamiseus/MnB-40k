-- The enemy commanders: what each is after, who leads which attack, how he gets away and comes back ready for what beat him.
--
-- c.rivals[id] = { side, state = "waiting", "about", "away" (until `back`) or "gone", met, beaten, ready = what beat him,
-- uses = the force that beat you, ... }. One a side is about at a time. The next comes when he is gone for good.
local W = MnB40k

local LEADS = 0.4                          -- how often he leads his side's attack himself
local ESCAPES = { 0.7, 0.45, 0.2 }         -- how often he gets away when you win: the first time, the second, and after that
local HUNTED = 0.5                         -- times that, when the battle was about him
local AWAY = { 4, 7 }                      -- turns until he is back
local NEXT = 6                             -- turns until another commander takes his place
local FIRST = 3                            -- turns before the first ones show up
local STORY_RIVALS = 4                     -- commanders a side in a story
local BOLDER = 0.1                         -- stronger each time he comes back
local PATIENT = 10                         -- turns the Patient One needs to become the strongest army

return function(C)
  local COMMANDERS = W.data("commanders")

  -- Scores for a site, to go with what his army wants anyway.
  local function tags(...)
    local list = { ... }
    return function(_, _, site)
      for _, tag in ipairs(list) do if C.tagged(site, tag) then return 4 end end
      return 0
    end
  end
  local function oldest(c)
    local best
    for _, id in ipairs(C.held(c, "you")) do if not best or c.sites[id].since < c.sites[best].since then best = id end end
    return best
  end
  local function biggest(c)
    local best
    for _, side in ipairs(C.SIDES) do if c.sides[side] and (not best or #C.held(c, side) > #C.held(c, best)) then best = side end end
    return best
  end
  local function eats(c, side) return side and C.side(c, side).eats end

  -- wants(c, side, site): what he is after. may(c, plan): whether he can attack there at all. force: the template he likes.
  -- beaten: what you get when he is gone for good. learns: what a swarm that has eaten him gets instead. ask: a question
  -- for you. after(c, rival, won): what else a battle against him does.
  local RULES = {
    colonel_ansgar_thole = {
      wants = function(c, _, site) return site == oldest(c) and 7 or 0 end, force = "siege_company",
      beaten = { weak = 3, say = "Thole's regiment stays where it is and waits for orders." },
      learns = { id = "artillery", n = 1.15 },
    },
    major_petra_vance = {
      wants = tags("dock", "vox"), force = "rifle_company",
      after = function(c, r, won, offer)
        -- Her brother was with a patrol that disappeared near the docks.
        if won and offer.place == "pilgrim_anchorage" and not r.found then
          r.found, r.state = true, "gone"
          C.say(c, "You have found what is left of a patrol near the docks, and Major Vance's brother is alive. She won't fight you any more.")
        end
      end,
      beaten = { heal = 1 }, learns = { id = "reserves", n = -20 },
    },
    captain_oswin_lisle = {
      wants = tags("fort", "high"), force = "gun_line", twice = "He has been beaten twice, and Command has sent Captain Lisle home.",
      beaten = { totals = { standing = 1 }, money = 20 }, learns = { id = "aim", n = 1.05 },
    },
    uncle_dov_harrak = {
      wants = function(c, _, site) return (C.tagged(site, "cover") or C.place_of(site) == "thornmere") and 4 or 0 end, force = "rifle_company",
      beaten = {}, learns = { id = "hidden", n = 0.9 },
      ask = {
        when = function(c, r) return not eats(c, "you") and not r.asked and C.pick(c, "rivals", C.those(c, function(p) return p.rank >= 2 and C.is_fit(c, p) and not p.character and not p.vehicle and not p.n end)) end,
        text = "Harrak has told you who left his section behind on Thornmere: {name}. He wants {name} handed over.",
        choices = {
          { id = "hand_over", name = "Hand {name} over", text = "You lose {name}, and Harrak fights on your side in one battle.", run = function(c, p, r)
            C.kill(c, p, "was handed over to Dov Harrak")
            r.state = "gone"
            C.later(c, { id = "bring", unit = "line", n = 12, text = "Harrak and his people fight for you." }, { why = "You handed somebody over to Harrak" })
          end },
          { id = "keep", name = "Keep {name}", text = "Nothing happens to {name}, and Harrak comes back.", run = function(c, p, r)
            p.hunted, r.state, r.back = "uncle_dov_harrak", "away", c.turn + AWAY[1]
          end },
        },
      },
    },
    lady_commissar_ione_brack = {
      wants = function(c, _, site) return math.min(6, C.garrison(c, site) / C.full_garrison(c) * 4) end, force = "conscript_regiment",
      beaten = { join = { { "line", 10 } }, say = "Lady-Commissar Brack was taken alive, and half of her convicts have joined you." }, learns = { id = "melee", n = 1.1 },
    },
    brigadier_tolly_marsh = {
      wants = tags("fuel"), force = "tank_troop",
      may = function(c, plan)
        for _, id in ipairs(C.held(c, plan.side)) do if C.tagged(id, "fuel") then return true end end
        return C.tagged(plan.site, "fuel")
      end,
      beaten = { stock = { "tank" }, say = "You have taken one of Brigadier Marsh's tanks where it was parked." }, learns = { id = "monster_damage", n = 1.15 },
    },
    lieutenant_sable = {
      wants = tags("road", "rail"), force = "rifle_company",
      beaten = { money = 40, kit = true, say = "You know where Lieutenant Sable had hidden everything he took." }, learns = { id = "no_surprise", n = true },
    },
    the_old_man_of_slagside = {
      wants = function(_, _, site) return site == "slagside" and 9 or 0 end, force = "conscript_regiment",
      may = function(c, plan) return plan.site ~= "slagside" or C.owner(c, "slagside") ~= nil end,
      turn = function(c)
        -- He only wants everybody out of his town. Leave it alone, and he warns you.
        if not C.holds(c, "slagside") then c.sees_until = c.turn end
      end,
      beaten = { totals = { alarm = 1 }, say = "The Old Man is dead, and his two hundred locals have gone home." }, learns = { id = "hidden", n = 0.95 },
    },
    skarfang = {
      wants = function(c, _, site) return C.owner(c, site) == biggest(c) and 4 or 0 end, force = "boyz",
      beaten = { strength = -200, mob = true, say = "Skarfang's Boyz are looking for a new boss." }, learns = { id = "points", n = 30 },
    },
    kaptin_gitbeard = {
      wants = tags("dock", "loot"), force = "sneaky_gits",
      steals = true, beaten = { totals = { ships = 1 }, money = 30, say = "You have one of Kaptin Gitbeard's ships." }, learns = { id = "income", n = 1.1 },
    },
    boss_zoggit_redwheel = {
      wants = tags("fuel", "road"), force = "speed_mob",
      beaten = { stock = { "wreck", "wreck" }, say = "Redwheel's vehicles are yours. They're wrecked and have to be repaired." }, learns = { id = "vehicle_speed", n = 1.1 },
    },
    mek_boss_fizzgob = {
      wants = tags("parts", "power"), force = "dread_mob",
      after = function(c, _, won)
        if won then C.later(c, { id = "yours", n = "experimental_weapon", text = "You have captured one of Fizzgob's experimental weapons. It will hold for one battle." }, { why = "Taken from Fizzgob" }) end
      end,
      beaten = { kit = true }, learns = { id = "damage", n = 1.05 },
    },
    old_snagrot = {
      wants = tags("cover", "below"), force = "beast_hunt",
      -- He thinks the biggest beast is a Tyranid, and won't get in the way of anybody who fights them.
      may = function(c, plan) return not (C.owner(c, plan.site) == "you" and eats(c, c.last_against)) end,
      beaten = { run = function(c, C)
        if C.unit("squig_herd").army == c.sides.you.army then
          c.unlocked.squig_herd, c.unlocked.squighog_boy = true, true
          C.say(c, "Old Snagrot sells you his squigs from now on.")
        else
          C.pay(c, 30, "Old Snagrot's squigs")
          C.say(c, "A trader has given you a good price for Old Snagrot's squigs.")
        end
      end }, learns = { id = "melee", n = 1.1 },
    },
    da_kernel = {
      wants = tags("vox", "prison"), force = "sneaky_gits",
      beaten = {}, learns = { id = "hidden", n = 0.9 },
      ask = {
        when = function(c, r) return r.state == "gone" and not r.asked and not eats(c, "you") and {} end,
        text = "In Da Kernel's tent you've found letters from an inquisitor, who has been paying him to keep the other Orks busy.",
        choices = {
          { id = "sell", name = "Sell the letters", text = "You get a lot of money for them now.", run = function(c) C.pay(c, 60, "An inquisitor's letters") end },
          { id = "keep", name = "Keep quiet about them", text = "The inquisitor sends you every turn what he would have sent Da Kernel.", run = function(c) c.flags.inquisitor_pays = 5 end },
        },
      },
    },
    nab_the_lender = {
      wants = tags("loot", "parts"), force = "dread_mob",
      turn = function(c, r, side) c.sides[side].boost = 1 + math.min(0.5, (c.count.vehicles_lost or 0) * 0.08) + r.beaten * BOLDER end,
      beaten = { say = "You have your old vehicles back from Nab the Lender. They need repairs." }, wrecks = true, learns = { id = "monster_damage", n = 1.1 },
    },
    two_ead_grok = {
      wants = function() return 0 end, twice_at_once = true, force = "bosspole",
      after = function(c, r, won)
        if won and r.state ~= "gone" and not r.one then
          r.one = true
          C.say(c, "One of the two bosses who call themselves Grok has killed the other and leads the whole army now.")
        end
      end,
      beaten = { weak = 3, strength = -150 }, learns = { id = "points", n = 30 },
    },
    the_caller = {
      wants = tags("vox", "dock", "people"), force = "vanguard", regrows = 8,
      beaten = { say = "The Caller is dead. For a while the swarm can't use your voices." }, learns = { id = "fakes", n = 1.2 },
    },
    old_red = {
      wants = function(c, _, site) return C.owner(c, site) == biggest(c) and 6 or 0 end, force = "crusher",
      may = function(c, plan) return C.owner(c, plan.site) ~= "you" or biggest(c) == "you" end,
      beaten = { later = { { id = "monster_damage", n = 1.1, always = true, text = "You have studied Old Red's body, and your anti-tank weapons do more damage to monsters." } } },
      learns = { id = "monster_health", n = 1.1 },
    },
    the_patient_one = {
      wants = function(c, _, site) return not C.owner(c, site) and 9 or 0 end, force = "synaptic_host",
      may = function(c, plan) return not C.owner(c, plan.site) or plan.starved end,
      turn = function(c, r, side) c.sides[side].boost = c.turn - r.since >= PATIENT and 1.5 or 0.7 end,
      after = function(c, r)
        if r.state ~= "gone" then return end
        for _, id in ipairs(C.held(c, r.side)) do if c.sites[id].since >= r.since then c.sites[id].garrison = 0 end end
      end,
      beaten = { say = "The Patient One is dead, and nobody defends the places it took." }, learns = { id = "synapse", n = 1.15 },
    },
    subject_eleven = {
      wants = function(c, _, site) return C.place_of(site) == c.last_place and 5 or 0 end, force = "synaptic_host", learns_from_you = true,
      beaten = { say = "Subject Eleven had never seen anything like it, and it's gone for good." }, learns = { id = "adapted", n = true },
    },
    the_choir = {
      wants = function(c, side, site) return C.majority(c, C.place_of(site)) == side and 4 or 0 end, force = "synaptic_host",
      beaten = { later = { { id = "synapse", n = 0.75, side = "axis", army = true, always = true, text = "The Choir is dead, and every swarm's synapse reaches a quarter less far." } } },
      learns = { id = "synapse", n = 1.2 },
    },
    bride_of_cinders = {
      wants = function(c, _, site) return (c.sites[site].damage >= 2 or (c.sites[site].burnt or -9) > c.turn - 5) and 7 or 0 end, force = "artillery",
      beaten = { say = "The Bride of Cinders is dead, and burnt sites are worth something again." }, learns = { id = "fire", n = 0.75 },
    },
    the_undertow = {
      wants = function(_, _, site) return (C.tagged(site, "below") or C.tagged(site, "lift")) and 6 or 0 end, force = "from_below",
      may = function(c, plan) return not C.is_solid(c, plan.site) end, shown = 2,
      beaten = { flags = { nothing_below = true }, say = "The Undertow is dead. Nothing comes up from below any more." }, learns = { id = "no_surprise", n = true },
    },
    the_long_shadow = {
      wants = function(c, _, site) return C.place_of(site) == c.last_place and 4 or 0 end, force = "vanguard",
      may = function(_, plan) return plan.watched == nil or plan.watched >= 3 end,
      beaten = { say = "The Long Shadow is dead, and it won't hunt your people any more." }, learns = { id = "damage", n = 1.05 },
    },
  }
  C.RIVAL_RULES = RULES

  -- Who is about. -------------------------------------------------------------------------------------------------------
  function C.start_rivals(c)
    local o, story = c.options, C.told(c)
    for i, side in ipairs(C.enemies(c)) do
      local army, origin, list = c.sides[side].army, c.sides[side].origin, {}
      for id, r in pairs(COMMANDERS) do
        if r.army == army and RULES[id] and not c.rivals[id] and not (story and C.has(story.not_rivals, id)) then list[#list + 1] = r end
      end
      table.sort(list, function(a, b) return a.nr < b.nr end)
      for k = #list, 2, -1 do
        local j = C.roll(c, "rivals", k)
        list[k], list[j] = list[j], list[k]
      end
      -- The one of this regiment, klan or fleet comes first.
      for k, r in ipairs(list) do if r.origin and r.origin == origin then table.insert(list, 1, table.remove(list, k)) break end end
      local n = o.rivals and math.ceil((o.rivals - i + 1) / #C.enemies(c)) or STORY_RIVALS
      for k = 1, math.min(n, #list) do
        c.rivals[list[k].id] = { side = side, state = "waiting", order = k, back = FIRST + i + (k - 1) * NEXT, met = 0, beaten = 0 }
      end
    end
  end
  --- The commander of a side who is about now: his id and what is known of him.
  function C.about(c, side)
    for _, id in ipairs(C.sorted(c.rivals)) do
      local r = c.rivals[id]
      if r.side == side and r.state == "about" then return id, r end
    end
  end
  --- The one you have met most: "your rival".
  function C.rival(c)
    local best
    for _, id in ipairs(C.sorted(c.rivals)) do
      local r = c.rivals[id]
      if r.met > 0 and (r.state == "about" or r.state == "away") and (not best or r.met > c.rivals[best].met) then best = id end
    end
    return best
  end
  function C.rivals_left(c)
    local n = 0
    for _, r in pairs(c.rivals) do if r.state ~= "gone" then n = n + 1 end end
    return n
  end
  function C.cinders(c)
    local r = c.rivals.bride_of_cinders
    return r ~= nil and r.state == "about"
  end

  function C.rivals_turn(c)
    for _, side in ipairs(C.enemies(c)) do
      local id, r = C.about(c, side)
      if not id then
        c.sides[side].boost = nil
        local next_one
        for _, other in ipairs(C.sorted(c.rivals)) do
          local x = c.rivals[other]
          if x.side == side and (x.state == "waiting" or x.state == "away") and x.back <= c.turn and (not next_one or x.back < c.rivals[next_one].back) then next_one = other end
        end
        if next_one then
          id, r = next_one, c.rivals[next_one]
          local text = r.state == "away" and "{name} is back, and prepared for what won you the last battle." or "{name} leads {enemy} in this war now."
          r.state, r.since = "about", c.turn
          C.say(c, text, { name = COMMANDERS[id].name, enemy = C.called(c, side) })
        end
      end
      if id then
        c.sides[side].boost = 1 + r.beaten * BOLDER
        if RULES[id].turn then RULES[id].turn(c, r, side) end
        if id == "the_long_shadow" then r.watched = r.watched or 0 end
      end
    end
    if c.flags.inquisitor_pays then C.pay(c, c.flags.inquisitor_pays, "An inquisitor") end
  end

  -- What the front asks. ------------------------------------------------------------------------------------------------
  --- Whether he leads the attack himself this turn, and whether there are two attacks because of him.
  function C.commander_for(c, side)
    local id, r = C.about(c, side)
    if not id then return nil end
    return C.chance(c, "rivals", LEADS) and id or nil, RULES[id].twice_at_once and not r.one
  end
  function C.commander_wants(c, side, site)
    local id = C.about(c, side)
    return id and RULES[id].wants(c, side, site) or 0
  end
  function C.may_attack(c, plan)
    local id, r = C.about(c, plan.side)
    local rule = id and RULES[id].may
    if not rule then return true end
    plan.watched = r.watched
    local ok = rule(c, plan)
    plan.watched = nil
    return ok and true or false
  end
  --- Whether the map may show what he does after this turn.
  function C.shows_himself(c, side)
    local id = C.about(c, side)
    return id ~= nil and RULES[id].shown ~= nil
  end

  -- Battles against him. ------------------------------------------------------------------------------------------------
  --- What he brings into a battle of his.
  function C.rival_mods(c, offer)
    local out, id = {}, offer.commander
    local r = id and c.rivals[id]
    if not r then return out end
    local name = COMMANDERS[id].name
    if r.ready then out[#out + 1] = { id = "prepared", n = r.ready, side = "axis", why = name .. " remembers what beat him" } end
    if r.beaten > 0 then out[#out + 1] = { id = "veterans", n = 4 * r.beaten, side = "axis", why = name .. " has a stronger guard" } end
    if RULES[id].steals then out[#out + 1] = { id = "thief", n = true, side = "axis", why = name } end
    return out
  end
  --- The force he brings: what beat you the last time, or what he likes.
  function C.rival_force(c, id)
    local r = c.rivals[id]
    return r and r.uses or RULES[id].force
  end
  --- What won a battle for you, in one word: the kind of troops most of your points went into, or your support.
  function C.method(c, result)
    if result.data and result.data.method then return result.data.method end
    local points = { line = 0, vehicles = 0, specialists = 0 }
    for _, body in ipairs(result.people or {}) do
      local u = C.unit(body.unit)
      if u then
        local key = W.data("vehicles")[body.unit] and "vehicles" or (u.mob or u.follows or body.unit == W.armies[c.sides.you.army].roles.line) and "line" or "specialists"
        points[key] = points[key] + (u.cost or 40)
      end
    end
    if #((result.tally or {}).cards or {}) >= 5 then return "cards" end
    return points.vehicles > points.line and "vehicles" or points.specialists > points.line and "specialists" or "line"
  end

  -- He is beaten for good.
  local function beaten(c, id, r)
    local rule, own = RULES[id], C.own(c)
    r.state = "gone"
    local ctx = { why = COMMANDERS[id].name .. " is beaten", side = r.side }
    c.rivals_beaten = (c.rivals_beaten or 0) + 1
    for _, x in pairs(c.rivals) do if x.side == r.side and x.state == "waiting" then x.back = math.max(x.back, c.turn + NEXT) end end
    if own.eats then
      C.pay(c, 40, ctx.why)
      local m = C.copy(rule.learns)
      m.always, m.text = true, "The swarm has eaten " .. COMMANDERS[id].name .. " and learned what he was good at."
      C.later(c, m, ctx)
      C.say(c, "The swarm has eaten {name}, and learned what he was good at.", { name = COMMANDERS[id].name })
      if rule.beaten.weak or rule.beaten.strength then C.effect(c, { weak = rule.beaten.weak, strength = rule.beaten.strength }, ctx) end
      return
    end
    C.say(c, "You have beaten {name} for good.", { name = COMMANDERS[id].name })
    C.effect(c, rule.beaten, ctx)
    if rule.wrecks then
      local n = 0
      for i = #c.dead, 1, -1 do
        local d = c.dead[i]
        if d.vehicle and n < 4 then
          C.join(c, d.unit, 1, { damaged = true, name = d.name })
          table.remove(c.dead, i)
          n = n + 1
        end
      end
    end
  end

  function C.rival_after(c, offer, result, won)
    c.last_against, c.last_place = offer.against, offer.place
    local shadow = c.rivals.the_long_shadow
    if shadow and shadow.state == "about" and (shadow.watched or 0) < 3 then
      shadow.watched = (shadow.watched or 0) + 1
      C.say(c, "Something very large stood at the edge of the map and watched. That was the {n} time.", { n = ({ "first", "second", "third" })[shadow.watched] }, true)
    end
    local id = offer.commander
    local r = id and c.rivals[id]
    if not r or r.state ~= "about" then return end
    local rule = RULES[id]
    r.met = r.met + 1
    if won then
      local how = C.method(c, result)
      r.beaten = r.beaten + 1
      local said = result.data and result.data.commander
      local chance = ESCAPES[math.min(r.beaten, #ESCAPES)] * (offer.type == "decapitation" and HUNTED or 1)
      if rule.learns_from_you then chance = C.has(r.known, how) and 1 or 0 end
      local away = said == "escaped" or (said ~= "dead" and C.chance(c, "rivals", chance))
      if rule.twice and r.beaten >= 2 then
        r.state = "gone"
        c.rivals_beaten = (c.rivals_beaten or 0) + 1
        C.say(c, rule.twice)
        C.effect(c, rule.beaten, { why = COMMANDERS[id].name, side = r.side })
      elseif away then
        r.state, r.back, r.ready = "away", c.turn + C.roll(c, "rivals", AWAY[2] - AWAY[1] + 1) + AWAY[1] - 1, how
        r.known = r.known or {}
        if not C.has(r.known, how) then r.known[#r.known + 1] = how end
        C.say(c, "{name} got away, and will come back prepared for what won you this battle.", { name = COMMANDERS[id].name })
      else
        beaten(c, id, r)
        if rule.regrows and c.options.goal ~= "rivalry" then r.state, r.back = "away", c.turn + rule.regrows end
      end
    else
      r.uses = offer.template
      if id == "the_long_shadow" then
        local best
        for _, p in ipairs(c.people) do if not p.character and not p.vehicle and not p.n and (not best or p.kills > best.kills) then best = p end end
        if best and C.chance(c, "rivals", 0.5) then C.kill(c, best, "was hunted down by the Long Shadow", offer.site, c.sides[r.side].army)
        else
          r.state = "gone"
          C.say(c, "The Long Shadow didn't get whom it came for, and has gone after somebody else.")
        end
      end
    end
    if rule.after then rule.after(c, r, won, offer) end
  end

  --- A question that a commander leaves you with: { id, text, choices }, or nil.
  function C.rival_question(c)
    for _, id in ipairs(C.sorted(c.rivals)) do
      local r, ask = c.rivals[id], RULES[id].ask
      if ask and r.beaten > 0 then
        local who = ask.when(c, r)
        if who then
          r.asked = true
          return id, who
        end
      end
    end
  end
end
