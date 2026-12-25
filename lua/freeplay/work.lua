-- Work: every job comes from something that has gone wrong in the world, ends well or badly, and changes that.
-- f.jobs = { { id, kind, from, client, to, til, pay, advance, item, size, loaded, bad, hidden, back, ready, party } }.
local W = MnB40k

return function(F, C)
  local TEXTS = W.data("freeplay").jobs
  local OFFERS, ADVANCE, PENALTY = 3, 0.25, 0.15        -- jobs on a terminal, and shares of the pay
  local AT_ONCE = 6                                     -- jobs you can have

  -- Places for a job. ---------------------------------------------------------------------------------------------------
  -- Nobody sends you where they wouldn't let you dock.
  local function elsewhere(f, from, test)
    local list = F.map.places(f.world, function(p)
      return p.id ~= from and p.owner ~= nil and not p.siege and p.id ~= f.war.next and (not test or test(p, f)) and F.kept_out(f, p.id) == nil
    end)
    local one = F.pick(f, "jobs", list)
    return one and one.id
  end
  -- Those who have work for others. Whoever flies an Ork ship works for Orks as well.
  local function humans(p, f)
    return F.PLACES[p.id] ~= nil and (f ~= nil and F.ship_rule(f).ork or not F.PLACES[p.id].orks and p.owner ~= "goffs" and p.owner ~= "evil_sunz")
  end
  local function lawful(p) return humans(p) and F.FACTIONS[p.owner].law == true end
  local function far(f, a, b) return F.World.apart(f.world.places[a], f.world.places[b]) end
  local function pirates_near(f, id)
    for _, p in ipairs(F.map.parties(f.world, function(q) return q.kind == "pirate" end)) do if F.World.apart(p, f.world.places[id]) < 110 then return p end end
  end

  -- What may go into the hold for somebody else, and what the event about it needs: `item` is what it looks for.
  local FREIGHT = {
    { "coffins", "Six dead soldiers have to go home to their families on {to}.", 6, 1 }, { "bone", "The faithful on {to} have paid for a saint's finger bone.", 1, 1.3 }, { "mail", "The mail for {to} has been lying here for weeks.", 3, 0.9 },
    { "servitor", "Somebody on {to} has bought a servitor.", 2, 1 }, { "plant", "A collector on {to} wants a jungle plant, with its pot.", 5, 1.3 }, { "crates", "Forty crates for a merchant on {to}.", 14, 1 },
    { "rifles", "The governor of {to} has ordered rifles, and doesn't say what for.", 12, 1.5 }, { "grox_alive", "Six live grox for {to}.", 14, 1.3 }, { "water", "The wells on {to} are dry again.", 24, 1.2 },
  }
  local ONLY = { water = "calders_thirst" }

  -- nr: its line in the design's list for the group. cause(f, id): what is wrong there: { why, to, pay, days, ... } or nil.
  -- ways: how it can be done, at `to`: { text, skill =, base =, with = a post, cost =, goods =, days =, fight =, tow =, only = f(f, j), does = effect
  --   on top, fails = effect when the skill wasn't enough, end_ = "fail" }. auto: arriving is enough. back: you're paid where it began.
  -- done, undone: what it changes for `to` (ctx.place) when it's done or left.
  local K = {
    escort = {
      group = "moving_things", nr = 1, convoy = true, any = true,
      cause = function(f, id)
        local p = f.world.places[id]
        local to = elsewhere(f, id, function(q) return humans(q) and (q.hungry > 0 or q.rich < 1.05) and F.World.apart(p, q) < 380 end)
        return humans(p) and to and { why = "A convoy for {to} won't leave without somebody beside it, because the last one never arrived.", to = to, pay = 130 + far(f, id, to) * 0.5, days = 14 }
      end,
      ways = { { "Fly beside it until it's there.", near = true }, { "Fly ahead and clear the way.", ahead = true, fight = { faction = "pirates", points = 110, type = "ambush", why = "They were waiting for the convoy, and found you." } } },
      done = { place = { stock = { grain = 12, water = 10 }, rich = 0.04 } }, undone = { place = { stock = { grain = -6 }, rich = -0.06 } },
    },
    letter = {
      group = "moving_things", nr = 2, auto = true,
      cause = function(f, id) local to = elsewhere(f, id, humans) return to and { why = "Somebody here has a letter for {to}, and doesn't trust the vox.", to = to, pay = 55 + far(f, id, to) * 0.3, days = 10, size = 0 } end,
      ways = { { "Deliver it." }, { "Open it on the way, and sell what's in it.", any = true, does = { money = 160, honour = -5, deed = { "lied", "broke_promise" } }, end_ = "fail" } },
      done = { think = { ["$to"] = 2 } }, undone = {},
    },
    smuggle = {
      group = "moving_things", nr = 3, auto = true, crime = true,
      cause = function(f, id)
        local to = elsewhere(f, id, lawful)
        return to and (f.world.places[id].owner == "free" or F.opinion(f, id) > 20) and { why = "A few crates and two quiet passengers have to get to {to} without customs noticing.", to = to, pay = 220 + far(f, id, to) * 0.6, days = 16, size = 8, bad = true }
      end,
      ways = { { "Fly in as if nothing was wrong." }, { "Pay customs to look the other way.", cost = 90, any = true, does = { mod = { { "searches", 0, 12 } } }, goes_on = true } },
      done = { honour = -1 }, undone = {},
    },
    ghost_ship = {
      group = "moving_things", nr = 4, back = true,
      cause = function(f, id) local to = elsewhere(f, id) return to and { why = "A ship is drifting near {to}. Its lamps are on, and nobody answers.", to = to, pay = 260 + far(f, id, to) * 0.4, days = 18 } end,
      ways = {
        { "Put four people on board and fly it home.", skill = "piloting", base = 0.55, with = "pilot", fails = { wound = 1, days = 2 } }, { "Tow it.", tow = true, does = { fuel = -6 } },
        { "Search it first. Something has eaten the crew.", fight = { faction = "swarm_or_pirates", points = 90, type = "boarding_action", why = "Somebody is still on board, and it isn't the crew.", win = { goods = { metal = 8 } } } },
      },
      done = { think = { ["$client"] = 3 } }, undone = {},
    },
    lost_patrol = {
      group = "finding_things", nr = 1, back = true,
      cause = function(f, id) local to = lawful(f.world.places[id]) and elsewhere(f, id) return to and { why = "Twelve soldiers went out towards {to} and haven't been heard of for a week.", to = to, pay = 230, days = 16 } end,
      ways = { { "Follow their tracks.", skill = "stealth", base = 0.4, with = "scout", days = 1, fails = { days = 2 }, again = true }, { "Answer their distress call, and whoever is waiting beside it.", fight = { faction = "pirates", points = 130, type = "lost_patrols", why = "The patrol is alive, and somebody has been using it as bait." } } },
      done = { client_place = { troops = 30 }, chance = { 0.5, { join = { { "cadian", 2, rank = 2 } } } } }, undone = { client_place = { troops = -15 } },
    },
    relic = {
      group = "finding_things", nr = 2, back = true,
      cause = function(f, id) local to = (id == "saint_orlans_rest" or id == "the_candle" or F.PLACES[id] and F.PLACES[id].dock and F.chance(f, "jobs", 0.3)) and elsewhere(f, id, function(q) return q.owner == "free" or F.PLACES[q.id].orks end) return to and { why = "A relic has been stolen, and somebody on {to} is asking what such a thing is worth.", to = to, pay = 280, days = 18 } end,
      ways = { { "Buy it.", cost = 160 }, { "Take it while he sleeps.", skill = "stealth", base = 0.35, fails = { wound = 1, ban = 15 } }, { "Ask for it with your whole crew behind you.", fight = { faction = "pirates", points = 100, type = "retrieve", why = "He has friends, and they'd like to keep the relic." } } },
      done = { think = { saint_orlans_rest = 6, the_candle = 4 } }, undone = { honour = -1 },
    },
    water_thief = {
      group = "finding_things", nr = 3, here = true,
      cause = function(f, id) local p = f.world.places[id] return humans(p) and (p.eats.water or 0) >= 1 and { why = "Somebody takes water from the town's well at night.", to = id, pay = 120, days = 8 } end,
      ways = { { "Watch the well for two nights, and hand them over.", days = 2, skill = "stealth", base = 0.6, with = "scout", does = { deed = "punished", honour = -1 }, fails = {} , again = true }, { "Ask around. It's a family with a sick child, and they'd rather pay than be found.", skill = "talking", base = 0.55, does = { deed = "let_off", honour = 4 }, fails = {} } },
      done = { place = { rich = 0.03, stock = { water = 4 } } }, undone = { place = { rich = -0.03, stock = { water = -6 } } },
    },
    hidden_man = {
      group = "finding_things", nr = 4, back = true,
      cause = function(f, id) local to = elsewhere(f, id) return to and { why = "{client} is looking for a man who doesn't want to be found. Somebody in a bar may know more, or the book at Halfway.", to = to, pay = 300, days = 26, hidden = true } end,
      ways = { { "Bring him along.", fight = { faction = "pirates", points = 85, type = "hunt", why = "He knew that somebody would come, and he isn't alone." } }, { "Tell him who is looking for him, and say that you never found him.", does = { honour = 6, deed = "lied", think = { ["$to"] = 8 }, chance = { 0.3, { join = { { "ratling_spotter", 1, rank = 3 } } } } }, end_ = "fail" } },
      done = { count = "bounties" }, undone = {},
    },
    harvest = {
      group = "fighting", nr = 1, here = true,
      cause = function(f, id) local p = f.world.places[id] return humans(p) and (p.makes.grain or 0) > 2 and { why = "The harvest is ready, and pirates know it as well as the farmers do.", to = id, pay = 170, days = 7 } end,
      ways = { { "Stand between them and the grain.", fight = { faction = "pirates", points = 120, type = "hold_the_line", why = "They've come for the harvest." } }, { "Show the farmers how to dig a trench and hold a rifle.", days = 3, skill = "tactics", base = 0.45, with = "trainer", does = { place = { troops = 20 } }, fails = { place = { people = -0.02 } } } },
      done = { place = { stock = { grain = 25 }, rich = 0.05 } }, undone = { place = { stock = { grain = -40 }, rich = -0.08 } },
    },
    hideout = {
      group = "fighting", nr = 2,
      cause = function(f, id) local p = pirates_near(f, id) return p and { why = "There's a pirates' hideout near {to}, and ships have stopped coming.", to = id, pay = 210, days = 12, party = p.id } end,
      ways = { { "Go in.", fight = { faction = "pirates", points = 140, type = "storm_the_stronghold", why = "This is where they sleep, eat and keep what they've taken.", win = { goods = { brandy = 3 } } } }, { "Blow up their fuel at night, and let them walk home.", skill = "stealth", base = 0.35, does = { deed = "explosives" }, fails = { wound = 2 } } },
      done = { run = "hideout_gone", place = { rich = 0.05 } }, undone = { place = { rich = -0.06 } },
    },
    bounty = {
      group = "fighting", nr = 3, back = true,
      cause = function(f, id) local to = elsewhere(f, id) return to and F.FACTIONS[f.world.places[id].owner].law and { why = "He led the last raid on this town. {client} wants him, dead or alive, and he was seen near {to}.", to = to, pay = 260, days = 18 } end,
      ways = { { "Dead.", fight = { faction = "pirates", points = 125, type = "decapitation", why = "He won't come along by himself." } }, { "Alive. It pays a third more.", skill = "stealth", base = 0.3, with = "scout", times = 1.33, does = { deed = "punished" }, fails = { wound = 1 }, again = true } },
      done = { count = "bounties", client_place = { rich = 0.03 } }, undone = { client_place = { rich = -0.04 } },
    },
    wall = {
      group = "fighting", nr = 4, urgent = true,
      cause = function(f, id)
        for _, p in ipairs(F.map.places(f.world, function(q) return q.siege ~= nil and q.owner == f.world.places[id].owner end)) do
          return { why = "{to} is surrounded. An army is on its way, and somebody has to hold the wall until it's there.", to = p.id, pay = 420, days = 9 }
        end
      end,
      ways = { { "Hold the wall.", fight = { siege = true, points = 190, type = "hold_the_line", why = "The people on this wall haven't slept for days." } }, { "Get twelve units of ammunition in at night.", goods = { ammunition = 12 }, skill = "stealth", base = 0.6, fails = { wound = 2 } } },
      done = { run = "relieved", think = { ["$to"] = 20 } }, undone = { place = { troops = -40 } },
    },
    officer = {
      group = "fighting", name = "Catching an officer alive", back = true,
      cause = function(f, id)
        local owner = f.world.places[id].owner
        local enemy = F.pick(f, "jobs", F.map.enemies(f.world, owner))
        local to = enemy and elsewhere(f, id, function(q) return q.owner == enemy end)
        return to and { why = "{client} is losing a war, and wants to talk to one of the other side's officers. Alive.", to = to, pay = 380, days = 20, enemy = enemy }
      end,
      ways = { { "Take him out of his own camp.", fight = { enemy = true, points = 170, type = "decapitation", why = "The officer is here, and so are his people." } }, { "Wait where he drinks.", skill = "stealth", base = 0.25, with = "scout", days = 2, fails = { wound = 1, ban = 30 } } },
      done = { run = "officer_caught" }, undone = {},
    },
    meeting = {
      group = "talking", nr = 1,
      cause = function(f, id)
        local w, a = f.world, f.world.places[id].owner
        for _, b in ipairs(C.sorted(w.factions)) do
          if b ~= a and F.FACTIONS[b].human and F.FACTIONS[b].wars ~= false and F.FACTIONS[a].wars ~= false and F.map.likes(w, a, b) < -20 then
            local to = elsewhere(f, id, function(q) return q.owner == b end)
            if to then return { why = "{client} would talk to whoever holds {to}, if somebody else asked first.", to = to, pay = 210, days = 16, enemy = b } end
          end
        end
      end,
      ways = { { "Carry the invitation, and find the right words for it.", skill = "talking", base = 0.45, with = "talker", does = { deed = "talked" }, fails = {} }, { "Pay for a dinner on Mercy Annexe, where nobody can shoot.", cost = 120, does = { deed = "talked", think = { mercy_annexe = 4 } } } },
      done = { run = "they_met" }, undone = { run = "they_didnt" },
    },
    debt = {
      group = "talking", nr = 2, back = true,
      cause = function(f, id) local to = elsewhere(f, id, humans) return to and { why = "Somebody on {to} owes {client} money and has stopped answering.", to = to, pay = 170, days = 14 } end,
      ways = { { "Talk to him until he pays.", skill = "talking", base = 0.45, with = "talker", fails = {}, again = true }, { "Bring five people who look like they mean it.", does = { honour = -5, think = { ["$to"] = -8 } } }, { "He can't pay. Do it for him.", cost = 90, does = { honour = 6, deed = "gave_away", think = { ["$to"] = 10 } } } },
      done = { think = { ["$client"] = 2 } }, undone = {},
    },
    freedom = {
      group = "talking", nr = 3,
      cause = function(f, id) local to = F.PLACES.bridle and not f.world.places.bridle.gone and id ~= "bridle" and "bridle" return to and humans(f.world.places[id]) and { why = "A family has collected 300 Thrones for a man who's locked up on {to}. They don't know how one asks.", to = to, pay = 150, days = 16 } end,
      ways = { { "Hand over the money.", does = { think = { bridle = 2 } } }, { "Haggle, and keep what's left.", skill = "talking", base = 0.5, does = { money = 140, honour = -3, deed = "haggled" }, fails = { days = 2 }, again = true }, { "Leave the money with the family, and get him out at night.", skill = "stealth", base = 0.3, does = { honour = 7, think = { ["$client"] = 10 } }, fails = { ban = 25 } } },
      done = { honour = 1, deed = "brought_home" }, undone = { honour = -4 },
    },
    rumour = {
      group = "talking", nr = 4, here = true, crime = true,
      cause = function(f, id)
        local r = F.ruler(f, id)
        local other = r and F.LEADERS[r] and F.LEADERS[r].grudge
        return other and not f.war.gone[other] and { why = "{client} would like people to say something about {other}. It doesn't have to be true.", to = id, pay = 140, days = 12, other = other }
      end,
      ways = { { "Tell it in the bar until somebody tells it to you.", days = 1, skill = "talking", base = 0.6, does = { deed = "lied" }, fails = { fame = -3 } }, { "Pay a singer.", cost = 40, does = { deed = "lied" } }, { "Print it.", only = function(f) return F.business(f, "printing_press") ~= nil or "You have no printing press." end, does = { fame = 3 } } },
      done = { run = "rumour_spreads", honour = -3 }, undone = {},
    },
    slander = {
      group = "talking", nr = 5, here = true,
      cause = function(f, id) local r = F.ruler(f, id) return r and F.PLACES[id] and { why = "People are saying things about {client}, and he wants to know who began it.", to = id, pay = 130, days = 10 } end,
      ways = { { "Drink with everybody who has told it.", days = 1, skill = "talking", base = 0.5, with = "talker", fails = {}, again = true }, { "Say that it was a sailor who has left.", does = { deed = "lied", honour = -2 } } },
      done = { think = { ["$ruler"] = 6 } }, undone = {},
    },
    militia = {
      group = "building", nr = 1, here = true,
      cause = function(f, id) local p = f.world.places[id] return humans(p) and p.troops < p.full * 0.8 and { why = "Half of the garrison is gone. The people here want to defend themselves, and don't know how.", to = id, pay = 190, days = 12 } end,
      ways = { { "Drill them for four days.", days = 4, skill = "tactics", base = 0.75, with = "trainer", fails = {} , again = true }, { "Leave two of your own people here to do it.", people = 2 }, { "Give them eight units of weapons and a leaflet.", goods = { weapons = 8 }, does = { deed = "gave_away" } } },
      done = { place = { troops = 60 }, think = { ["$place"] = 8 } }, undone = {},
    },
    dam = {
      group = "building", nr = 2, here = true,
      cause = function(f, id) local p = f.world.places[id] return (id == "harrows_tithe" or id == "whitewake" or id == "thornmere") and (p.rich < 0.98 or pirates_near(f, id) ~= nil) and { why = "The dam has a hole in it, and somebody shoots at everyone who goes near.", to = id, pay = 230, days = 9 } end,
      ways = { { "Keep them busy while your people pour concrete.", fight = { faction = "pirates", points = 135, type = "hold_the_breach", why = "The dam won't mend itself, and they won't stop shooting." } }, { "Work at night, without lamps.", days = 3, skill = "engineering", base = 0.4, with = "engineer", does = { deed = "repaired" }, fails = { wound = 1 }, again = true } },
      done = { place = { rich = 0.1, stock = { grain = 10 } } }, undone = { place = { rich = -0.12, people = -0.04 } },
    },
    mast = {
      group = "building", nr = 3,
      cause = function(f, id) local to = elsewhere(f, id, function(q) return humans(q) and not f.flags["mast_" .. q.id] and q.people < 50 end) return to and { why = "Nobody can hear {to}, and {to} can't hear anybody. It needs a mast.", to = to, pay = 200, days = 20 } end,
      ways = { { "Build it, with eight units of your own metal.", goods = { metal = 8 }, days = 1, does = { deed = "repaired" } }, { "Build it from what's lying about.", days = 3, skill = "engineering", base = 0.4, with = "engineer", fails = { days = 1 }, again = true } },
      done = { run = "mast_stands", place = { rich = 0.06 } }, undone = {},
    },
    move_town = {
      group = "building", nr = 4,
      cause = function(f, id)
        local to = f.turn > F.INVASION and f.war.next
        return to and to ~= id and f.world.places[to] and humans(f.world.places[to]) and f.world.places[to].people >= 5 and { why = "The swarm is heading for {to}. Half of the people there would live if they left now, and they won't.", to = to, pay = 240, days = 15 }
      end,
      ways = { { "Tell them what you've seen.", skill = "talking", base = 0.45, with = "talker", does = { honour = 4, deed = "told_truth" }, fails = {}, again = true }, { "Tell them that it's worse, and that it's tonight.", does = { deed = "lied", honour = -3, place = { rich = -0.1 } } } },
      done = { run = "town_moves", fame = 10 }, undone = { honour = -1 },
    },
    sabotage = {
      group = "crime", nr = 1, crime = true, back = true,
      cause = function(f, id) local to = elsewhere(f, id, function(q) return humans(q) and F.PLACES[q.id].dock == "ships" end) return to and f.honour < 30 and { why = "A rival's ship is lying at {to}. {client} would pay to have it lie there longer.", to = to, pay = 300, days = 16 } end,
      ways = { { "Loosen what holds the engine.", skill = "stealth", base = 0.35, with = "engineer", fails = { ban = 40, honour = -3 } }, { "Pay somebody who sleeps on board.", cost = 100 }, { "Blow up its engine.", fight = { faction = "pirates", points = 105, type = "sabotage", why = "The ship has guards, and you have explosives." } } },
      done = { honour = -7, place = { rich = -0.03 } }, undone = {},
    },
    rob_convoy = {
      group = "crime", nr = 2, crime = true, convoy = true, any = true,
      cause = function(f, id) local to = f.honour < 10 and f.world.places[id].owner == "free" and elsewhere(f, id, humans) return to and { why = "You could guard the next convoy to {to}. Somebody else would pay you more for what's in it.", to = to, pay = 380, days = 14 } end,
      ways = { { "Let their guns jam, and take the crates.", near = true, skill = "stealth", base = 0.6, fails = { hunt = { "the convoy's owner", 90, 110 } } }, { "Take it by force.", near = true, fight = { faction = "free", points = 90, type = "convoy", why = "The convoy's own guards have understood what's happening." } }, { "Guard it after all.", there = true, does = { honour = 6, deed = "kept_promise" }, times = 0.4 } },
      done = { honour = -10, goods = { cloth = 8, medicine = 3 }, place = { stock = { medicine = -6, grain = -6 }, rich = -0.05 }, deed = "broke_promise" }, undone = {},
    },
    wrong_man = {
      group = "crime", nr = 3, crime = true,
      cause = function(f, id) return #f.prisoners > 0 and id ~= "bridle" and not f.world.places.bridle.gone and { why = "Somebody ought to be in prison and isn't. {client} doesn't mind who sits there in his place, and you have a prisoner.", to = "bridle", pay = 340, days = 18 } end,
      ways = { { "Hand him over under the other name.", prisoner = true, skill = "talking", base = 0.6, does = { deed = { "lied", "sold_prisoners" } }, fails = { ban = 40, think = { bridle = -15 } } }, { "Let your prisoner go, and tell the wardens who paid you.", prisoner = true, does = { honour = 8, money = 60, think = { bridle = 10, ["$client"] = -30 }, deed = "told_truth" }, end_ = "fail" } },
      done = { honour = -10, hunt = { "the prisoner's brother", 100, 90 } }, undone = {},
    },
    sell_planet = {
      group = "crime", nr = 4, crime = true,
      cause = function(f, id) local to = f.fame > 60 and f.honour < 20 and elsewhere(f, id, lawful) return to and { why = "Watchpost Iona belongs to nobody. Somebody here would buy it from you, and somebody on {to} would as well.", to = to, pay = 700, days = 20 } end,
      ways = { { "Sell it to both.", skill = "talking", base = 0.55, does = { deed = { "lied", "broke_promise" }, honour = -15, later = { { 25, { hunt = { "somebody who owns half a planet", 150, 140 }, think = { ["$client"] = -40, ["$to"] = -40 }, say = "The two people who own the same planet have met." } } } }, fails = { honour = -8, hunt = { "somebody who nearly owned a planet", 90, 90 } } }, { "Sell it to one of them, and give the other his money back.", times = 0.4, does = { honour = 1 } } },
      done = {}, undone = {},
    },
    freight = {
      group = "moving_things", name = "Bringing freight to where it belongs", auto = true,
      cause = function(f, id)
        local item = F.pick(f, "jobs", FREIGHT)
        local to = ONLY[item[1]] or elsewhere(f, id, humans)
        if not to or to == id or f.world.places[to].gone or item[1] == "rifles" and not lawful(f.world.places[to]) or item[3] > F.space(f) and F.chance(f, "jobs", 0.7) then return nil end
        return { why = item[2], to = to, item = item[1], size = item[3], pay = (70 + far(f, id, to) * 0.35 + item[3] * 4) * item[4], days = 13 }
      end,
      ways = { { "Deliver it." }, { "Sell it to somebody else.", any = true, docked = true, does = { money = 170, honour = -7, deed = "broke_promise" }, end_ = "fail" } },
      done = { think = { ["$to"] = 2 } }, undone = {},
    },
    supplies = {
      group = "moving_things", name = "Bringing food to a place that starves",
      cause = function(f, id)
        for _, p in ipairs(F.map.places(f.world, function(q) return q.hungry > 1 and q.id ~= id and not q.siege and humans(q) end)) do
          return { why = "{to} has lost its food. {client} pays for twenty units of grain, and doesn't ask where they come from.", to = p.id, pay = 400, days = 14 }
        end
      end,
      ways = { { "Bring twenty units of grain.", goods = { grain = 20 } }, { "Bring ten units of ship's biscuit.", goods = { biscuit = 10 } }, { "Bring twelve units of grox.", goods = { grox = 12 } } },
      done = { think = { ["$to"] = 15 }, fame = 6, place = { stock = { grain = 14 }, rich = 0.06 } }, undone = { place = { rich = -0.05, people = -0.05 } },
    },
    favour = {
      group = "talking", name = "A favour for the Grey Market", favour = true,
      ways = { { "Do what they ask, and don't ask back.", days = 1 }, { "Pay them, in money, twice what it was worth.", cost = 500 } },
      done = { think = { grey_market = 8 } }, undone = { think = { grey_market = -35 }, ban = 90, hunt = { "the Grey Market", 80, 130 } },
    },
  }
  F.JOBS = K
  local groups = {}
  for id, g in pairs(TEXTS) do groups[id] = g end
  for id, k in pairs(K) do k.name = k.name or groups[k.group].jobs[k.nr] end

  function F.job(f, id) for i, j in ipairs(f.jobs) do if j.id == id then return j, i end end end
  local function context(j) return { place = j.to, to = j.to, client = j.client, job = j.id, name = j.other and F.leader_name(j.other), why = K[j.kind].name } end
  F.job_context = context
  --- The words of a job: { name, why, to, days, pay, ways = { { text, can, why } } } for a page.
  function F.job_text(f, j)
    local k, out = K[j.kind], {}
    for i, way in ipairs(k.ways) do
      local can, why = F.can_do(f, j, i)
      out[i] = { text = way[1], can = can, why = why, points = F.way_points(f, way), chance = way.skill and F.job_chance(f, way) or nil }
    end
    return {
      name = k.name, why = C.fill(j.why, { to = F.place_name(f, j.to), client = F.names(f, { client = j.client }).client, other = j.other and F.leader_name(j.other) }),
      to = j.hidden and "nobody knows where" or F.place_name(f, j.to), left = j.til and j.til - f.turn or j.days, pay = j.pay, advance = j.advance, back = k.back and j.from or nil, ways = out,
    }
  end

  -- Offers. -------------------------------------------------------------------------------------------------------------
  function F.make_jobs(f, id)
    local out, kinds, place = {}, {}, f.world.places[id]
    if place.siege or not F.PLACES[id] and not place.owner then return out end
    for _, kind in ipairs(C.sorted(K)) do if K[kind].cause then kinds[#kinds + 1] = kind end end
    local client = F.ruler(f, id) or id
    -- Somebody who never pays you in advance again, or never again at all.
    if f.flags["never_" .. client] or F.has_mod(f, "no_hire") then return out end
    local rich = (0.7 + 0.3 * place.rich) * (1 + math.min(0.6, f.fame / 700)) * (1 + C.clamp(F.opinion(f, id), 0, 60) / 300) * F.times(f, "pay")
    local tries = 0
    while #out < OFFERS and #kinds > 0 and tries < 12 do
      tries = tries + 1
      local kind = table.remove(kinds, F.roll(f, "jobs", #kinds))
      local j = (not K[kind].crime or f.honour < 45) and K[kind].cause(f, id)
      if j then
        j.kind, j.from, j.client = kind, id, client
        j.pay = C.round(j.pay * rich / 5) * 5
        j.advance = F.has_mod(f, "advance") and 0 or C.round(j.pay * ADVANCE)
        out[#out + 1] = j
      end
    end
    return out
  end
  local function begin(f, j)
    f.job_nr = (f.job_nr or 0) + 1
    j.id, j.til = f.job_nr, f.turn + j.days
    f.jobs[#f.jobs + 1] = j
    if (j.size or 0) > 0 then j.loaded = true end
    if K[j.kind].convoy then
      local from = f.world.places[j.from]
      j.convoy = F.map.add(f.world, "convoy", "free", from, { strength = 60, job = j.id }).id
      F.map.go(f.world, f.world.parties[j.convoy], { place = j.to })
    end
    F.pay(f, j.advance or 0, "In advance")
    F.active(f)
  end
  function F.take_job(f, index)
    local j = f.here and f.here.jobs[index]
    if not j then return false end
    if #f.jobs >= AT_ONCE then return false, "You have enough to do." end
    if (j.size or 0) > F.space(f) then return false, "There's no room for it in the hold." end
    table.remove(f.here.jobs, index)
    F.did(f)
    begin(f, j)
    return true, j
  end
  function F.favour_job(f)
    local to = elsewhere(f, "grey_market")
    if not to then return end
    begin(f, { kind = "favour", from = "grey_market", client = "the_teller", to = to, pay = 0, advance = 0, days = 16, why = "The Grey Market wants its favour now: somebody on {to} has to be given a parcel, and nobody may see it." })
    F.say(f, "The Grey Market wants its favour. You have sixteen days to be on {place}.", { place = F.place_name(f, to) })
  end

  -- Doing it. -----------------------------------------------------------------------------------------------------------
  function F.job_chance(f, way) return C.clamp((way.base or 0.5) + 0.06 * F.skill(f, way.skill) + 0.07 * (way.with and F.job_skill(f, way.with) or 0), 0.05, 0.95) end
  --- How strong whoever you'd have to fight is, in points: more once the war has gone on and you're known.
  function F.way_points(f, way) return way.fight and C.round(way.fight.points * (0.6 + math.min(1.4, f.turn / 260 + f.fame / 900))) or nil end
  function F.can_do(f, j, index)
    local k = K[j.kind]
    local way = k.ways[index]
    if f.captive or F.stops(f) then return false, "Not now." end
    if j.ready then return false, "You only have to go back." end
    if way.near then
      local c = f.world.parties[j.convoy or 0]
      if not c or F.World.apart(c, F.party(f)) > 40 then return false, "You have to be near the convoy." end
      if #way == 1 and not way.skill and not way.fight then return false, "It isn't there yet." end
    elseif not way.any and not way.ahead and (j.hidden or not F.place(f) or F.place(f).id ~= j.to) then return false, j.hidden and "You don't know where he is." or "You have to be on " .. F.place_name(f, j.to) .. "." end
    if way.there then return false, "It isn't there yet." end
    if way.docked and not f.here then return false, "You have to be in a port." end
    if way.ahead and (F.party(f).at or j.cleared) then return false, j.cleared and "The way is clear." or "You have to be on the way." end
    if way.cost and f.money < way.cost then return false, "You can't pay for it." end
    if way.tow and not F.ship_rule(f).tow then return false, "Your ship can't tow another." end
    if way.people and #F.fit(f) <= way.people + 1 then return false, "You don't have enough people." end
    if way.prisoner and #f.prisoners == 0 then return false, "You have no prisoner." end
    if way.only then local ok = way.only(f, j) if ok ~= true then return false, ok end end
    for _, g in ipairs(C.sorted(way.goods or {})) do if (f.ship.cargo[g] or 0) < way.goods[g] then return false, ("You need %d units of %s."):format(way.goods[g], F.GOODS[g].name:lower()) end end
    if j.tried and j.tried > f.turn then return false, "Try again in a few days." end
    return true
  end
  local function over(f, j) local _, i = F.job(f, j.id) if i then table.remove(f.jobs, i) end end
  local function changes(f, j, e)
    if not e then return end
    local ctx = context(j)
    F.effect(f, e.client_place and { place = e.client_place } or {}, { place = j.from })
    if e.count then f.count[e.count] = (f.count[e.count] or 0) + 1 end
    local rest = {}
    for key, v in pairs(e) do if key ~= "client_place" and key ~= "count" then rest[key] = v end end
    F.effect(f, rest, ctx)
  end
  function F.job_done(f, j, times)
    local k = K[j.kind]
    if k.back and not j.ready then
      j.ready, j.times = true, times
      F.say(f, "That's done. {client} pays you on {place}.", { client = F.names(f, { client = j.client }).client, place = F.place_name(f, j.from) })
      if F.place(f) and F.place(f).id == j.from then return F.job_done(f, j) end
      return
    end
    over(f, j)
    local pay = j.pay * (times or j.times or 1) * (j.share or 1) * ((k.done or {}).count == "bounties" and F.times(f, "bounty") or 1) - (j.advance or 0)
    F.pay(f, pay, k.name)
    f.count.jobs = f.count.jobs + 1
    f.streak = (f.streak or 0) + 1
    if f.streak >= 5 then F.unmod(f, "no_advance") end
    F.think(f, j.client, 5)
    F.think(f, j.from, 3)
    F.fame(f, 3)
    F.gain(f, 22)
    F.active(f)
    F.deed(f, "kept_promise")
    changes(f, j, k.done)
    F.say(f, "{job}: done.", { job = k.name }, true)
  end
  function F.job_fails(f, j, quietly)
    local k = K[j.kind]
    over(f, j)
    f.count.failed, f.streak = f.count.failed + 1, 0
    if not quietly then
      F.pay(f, -math.min(f.money, (j.advance or 0) + j.pay * PENALTY), "A job that went wrong")
      F.think(f, j.client, -8)
      F.think(f, j.from, -4)
      F.deed(f, "broke_promise")
      f.flags.walked = { client = j.client, pay = j.pay, day = f.turn }
    end
    F.unload_convoy(f, j)
    changes(f, j, k.undone)
    F.say(f, "{job}: it went wrong.", { job = k.name }, true)
  end
  function F.unload_convoy(f, j)
    local c = j.convoy and f.world.parties[j.convoy]
    if c then c.job = nil end
  end
  --- Does a job one way. true when it went well or a battle waits, false and why when it can't be done.
  function F.do_job(f, id, index)
    local j = F.job(f, id)
    if not j then return false end
    local ok, why = F.can_do(f, j, index)
    if not ok then return false, why end
    local way, ctx = K[j.kind].ways[index], context(j)
    if way.cost then F.pay(f, -way.cost, K[j.kind].name) end
    for _, g in ipairs(C.sorted(way.goods or {})) do F.load(f, g, -way.goods[g]) end
    if way.days then f.busy = F.World.now(f.world) + way.days end
    if way.people then for _ = 1, way.people do local p = F.fit(f)[#F.fit(f)] if p and not p.you then F.wait_for(f, p, j.to) end end end
    if way.prisoner then table.remove(f.prisoners, 1) end
    if way.fight then
      local b = C.copy(way.fight)
      if b.enemy then b.faction = j.enemy elseif b.siege then
        local s = f.world.places[j.to].siege
        b.faction = s and s.faction or "pirates"
        b.siege = nil
      end
      j.way = index
      b.points = F.way_points(f, way)
      F.meet_battle(f, b, { place = not way.ahead and not way.near and j.to or nil, job = j.id, client = j.client })
      return true
    end
    if way.skill and not F.chance(f, "work", F.job_chance(f, way)) then
      F.effect(f, way.fails, ctx)
      if way.again then j.tried = f.turn + 3 F.say(f, "It didn't work. You can try again in a few days.", nil, true) else F.job_fails(f, j) end
      return true, "failed"
    end
    F.effect(f, way.does, ctx)
    if way.goes_on then j.bribed = true return true end
    if way.end_ == "fail" then F.job_fails(f, j) else F.job_done(f, j, way.times) end
    return true
  end
  --- The battle of a job has been fought.
  function F.job_fought(f, id, won)
    local j = F.job(f, id)
    if not j then return end
    local way = K[j.kind].ways[j.way]
    if not won then j.tried = f.turn + 4 if K[j.kind].here or K[j.kind].urgent then F.job_fails(f, j) end return end
    F.effect(f, way.does, context(j))
    if way.ahead then j.cleared = true else F.job_done(f, j, way.times) end
  end
  --- You're in a port: what only had to get here is delivered, and whoever owes you pays.
  function F.deliver(f)
    for i = #f.jobs, 1, -1 do
      local j = f.jobs[i]
      local k = j and K[j.kind]
      if j and (k.auto and j.to == f.here.place or j.ready and j.from == f.here.place) then F.job_done(f, j) end
    end
  end
  function F.job_party_there(f, party)
    local j = party.job and F.job(f, party.job)
    if not j then return end
    if j.kind == "rob_convoy" then
      F.effect(f, K.rob_convoy.ways[3].does)
      over(f, j)
      F.pay(f, j.pay * 0.4 - j.advance, "Escorting a convoy")
    elseif j.cleared or F.World.apart(F.party(f), f.world.places[j.to]) < 60 then F.job_done(f, j)
    else F.job_fails(f, j) end
  end
  function F.job_party_lost(f, party)
    local j = F.job(f, party.job)
    if j then F.say(f, "The convoy to {place} is lost.", { place = F.place_name(f, j.to) }) F.job_fails(f, j) end
  end
  --- What an event does to a job: "fail", "drop" (nobody minds), "done", or { pay = times, late = days }.
  function F.job_changes(f, id, what)
    local j = F.job(f, id)
    if not j then return end
    if what == "fail" then F.job_fails(f, j) elseif what == "drop" then over(f, j) elseif what == "done" then F.job_done(f, j)
    else
      j.share = (j.share or 1) * (what.pay or 1)
      j.til = j.til - (what.late or 0)
      if what.item then j.item = what.item end
    end
  end
  function F.give_up(f, id) local j = F.job(f, id) if j then F.job_fails(f, j) return true end return false end
  --- A place is gone, and the jobs that were about it.
  function F.jobs_gone(f, id)
    for i = #f.jobs, 1, -1 do
      local j = f.jobs[i]
      if j and j.to == id and not j.ready then
        if j.item == "mail" then f.flags.dead_mail = { pay = j.pay } end
        over(f, j)
        F.unload_convoy(f, j)
      elseif j and j.from == id then
        if j.ready then over(f, j) else j.from = j.to end
      end
    end
  end
  function F.jobs_day(f)
    for i = #f.jobs, 1, -1 do
      local j = f.jobs[i]
      if j and j.til < f.turn then F.job_fails(f, j) end
    end
  end

  -- What some of them change. -------------------------------------------------------------------------------------------
  function F.RUN.hideout_gone(f, ctx)
    local w = f.world
    for _, p in ipairs(F.map.parties(w, function(q) return q.kind == "pirate" and (q.home == ctx.place or F.World.apart(q, w.places[ctx.place]) < 70) end)) do F.map.remove(w, p) end
  end
  function F.RUN.relieved(f, ctx)
    local p = f.world.places[ctx.place]
    local army = p.siege and f.world.parties[p.siege.by]
    if army then
      army.strength = army.strength * 0.5
      F.map.lift(f.world, p)
      F.map.go(f.world, army, { place = army.home or ctx.place })
    end
  end
  function F.RUN.officer_caught(f, ctx)
    local owner = f.world.places[ctx.place].owner
    local fac = f.world.factions[owner or ""]
    if fac then fac.troops = fac.troops * 0.75 end
  end
  local function two(f, ctx)
    local a = ctx.client and F.LEADERS[ctx.client] and F.LEADERS[ctx.client][2]
    return a, f.world.places[ctx.place].owner
  end
  function F.RUN.they_met(f, ctx)
    local a, b = two(f, ctx)
    if a and b then
      F.map.like(f.world, a, b, 22)
      if F.map.at_war(f.world, a, b) and F.chance(f, "politics", 0.5) then F.map.peace(f.world, a, b) F.deed(f, "made_peace") end
    end
  end
  function F.RUN.they_didnt(f, ctx) local a, b = two(f, ctx) if a and b then F.map.like(f.world, a, b, -8) end end
  function F.RUN.rumour_spreads(f, ctx)
    local grudge = ctx.client and F.LEADERS[ctx.client] and F.LEADERS[ctx.client].grudge
    if grudge then f.war.talk[grudge] = (f.war.talk[grudge] or 0) - 15 F.think(f, grudge, -5) end
  end
  function F.RUN.mast_stands(f, ctx) f.flags["mast_" .. ctx.place] = true f.flags.sees_all = math.max(f.flags.sees_all or 0, f.turn + 10) F.think(f, ctx.place, 10) end
  function F.RUN.town_moves(f, ctx)
    local w, p = f.world, f.world.places[ctx.place]
    local half = p.people / 2
    p.people = half
    F.map.add(w, "refugees", "free", p, { strength = 5, people = half * 0.9 })
    local to = F.map.nearest(w, p, function(q) return q.owner ~= nil and humans(q) end)
    if to then F.map.go(w, w.parties[w.next_id - 1], { place = to.id }) end
    F.think(f, ctx.place, 12)
    F.choose_next(f)
  end
end
