-- Why each type of battle comes up in a campaign, and what it changes. The design's own words for both are in
-- data/battles.lua ("cause"). A type that has no cause on the map isn't offered.
--
--   on      what it is about: "theirs" (a site of an enemy), "empty", "attacked" (yours, and an enemy is coming this turn)
--           or "yours" (yours, and nobody is coming)
--   when    f(c, x) with x = { site, s, side = the enemy, plan }: true when its cause is there. Without one it always is
--   weight  how often, 1 when nothing is said. needs: what the map has to have, see generator.lua
--   why     the briefing's first line. gain, leave: what you get and what happens without you, where the usual isn't true
--   win, loss   effects, on top of the site changing hands. raid = true: the site doesn't. gives_up = true: it is lost anyway
--   errand  a small force can do it. kin = true: the other side is of your own army. dark = true: it is fought at night

return function(C)
  local function tagged(...)
    local list = { ... }
    return function(_, x)
      for _, tag in ipairs(list) do if C.tagged(x.site, tag) then return true end end
      return false
    end
  end
  local function both(a, b) return function(c, x) return a(c, x) and b(c, x) end end
  local function held_for(n) return function(c, x) return c.turn - x.s.since >= n end end
  local function near(n) return function(c, x) return C.beside(c, x.site, "you") >= n end end
  local function strong(share) return function(c, x) return C.garrison(c, x.site) >= C.full_garrison(c) * share end end
  -- Whether some of yours are inside already.
  local function prepared(c, site)
    for _, m in ipairs(c.later) do if m.site == site and m.id == "start" then return true end end
    return false
  end
  local function alone(c, x) return C.beside(c, x.site, "you") == 0 end
  local function eater(c, x) return x.side ~= nil and C.side(c, x.side).eats == true end

  local T = {
    -- Attack ------------------------------------------------------------------------------------------------------------
    breakthrough = {
      on = { "theirs" }, when = alone, needs = { "long" },
      why = "To get to {site}, behind the front, you have to go through {enemy}.",
    },
    meeting_engagement = {
      on = { "empty" }, weight = 2, why = "Nobody holds {site}, and {enemy} are on their way there as well.",
      leave = "{enemy} walk in without a fight.",
    },
    assault_the_line = {
      on = { "theirs" }, when = held_for(2), weight = 1.5, win = { damage = 1 },
      why = "{enemy} have held {site} for {turns} turns and have dug in.",
    },
    storm_the_stronghold = {
      on = { "theirs" }, when = function(c, x) return C.tagged(x.site, "fort") or strong(1)(c, x) and tagged("guns", "power", "dock", "town", "prison")(c, x) end,
      why = "{enemy} have shut themselves in at {site}, behind walls and a lot of guns.",
      win = { shaken = true }, gain = "You take {site}, and {enemy} at the other sites on {place} lose heart.",
    },
    bridgehead = {
      on = { "theirs", "empty" }, when = tagged("water"), why = "There's water between you and {site}, and {enemy} are watching the crossings.",
      win = { shaken = true }, loss = { damage = 1 }, gain = "You take {site}, and the sites behind it are easier to attack.",
    },
    street_by_street = {
      on = { "theirs" }, when = tagged("town"), weight = 1.5, why = "{enemy} are in the streets of {site}, and it only counts as yours when you hold all of it.",
      win = { money = 10 },
    },
    trench_raid = {
      on = { "theirs" }, when = strong(0.8), raid = true, dark = true, errand = true,
      why = "{enemy} at {site} are too strong for you, but they have maps and orders there that you need.",
      gain = "You know what {enemy} bring to your next battle against them.",
      win = { later = { { id = "knows", n = true, army = true, text = "You have read their orders." } } },
    },
    boarding_action = {
      on = { "theirs" }, needs = { "deck" }, weight = 2, why = "{enemy} hold {site}. You can't shell it without losing what's inside.",
      loss = { closed = 4 }, leave = "{enemy} keep it, and its doors stay shut to you.",
    },
    drop_assault = {
      on = { "theirs" }, when = function(c, x) return alone(c, x) and held_for(3)(c, x) end, needs = { "sky" }, weight = 1.5,
      why = "{enemy} are too strong around {site}, so you'd have to land in the middle of them.", win = { hold = 30 },
    },
    decapitation = {
      on = { "theirs" }, when = function(c, x) return C.about(c, x.side) ~= nil end, commander = true, weight = 1.5,
      why = "{commander} has been seen at {site}, close to the front.",
      gain = "Without {commander}, {enemy} attack less until somebody takes over.", leave = "{commander} moves on, and you don't know where.",
      win = { weak = 1 }, raid = true,
    },

    -- Defence -----------------------------------------------------------------------------------------------------------
    hold_the_line = {
      on = { "attacked" }, weight = 2, why = "{enemy} are coming for {site} with everything they have.", win = { weak = 2 },
      gain = "You keep {site}, and {enemy} are too weak to attack anybody for two turns.",
    },
    last_stand = {
      on = { "attacked" }, when = function(c, x) return x.plan.points > C.garrison(c, x.site) * 1.8 and (C.tagged(x.site, "people") or C.tagged(x.site, "loot") or C.tagged(x.site, "food")) end,
      gives_up = true, weight = 0.8, why = "{site} can't be held against {enemy}, but there are people and supplies behind it that have to be moved first.",
      gain = "You save the people and the supplies. You lose {site} either way.", win = { money = 25, strength = -80, recruits = 5 },
    },
    rearguard = {
      on = { "attacked" }, when = function(c, x) return (c.lost_at and C.place_of(c.lost_at) == C.place_of(x.site)) or c.count.streak < 0 end,
      weight = 2, why = "You lost the last battle, your army is pulling back past {site}, and {enemy} are right behind it.",
      gain = "You keep {site}, and your wounded get away in time to recover.", win = { heal = 1 }, loss = { gone = 4 },
    },
    relief = {
      on = { "attacked" }, when = function(c, x) return alone(c, x) and C.beside(c, x.site, x.side) >= 2 end, weight = 3,
      why = "Your troops at {site} are cut off and still holding out against {enemy}.",
      gain = "The soldiers there join you as veterans.", win = { join = { { "line", 4, rank = 3 } } },
    },
    siege = {
      on = { "attacked" }, when = function(c, x) return alone(c, x) or C.is_hungry(c) end, weight = 1.5,
      why = "Nothing gets through to {site} any more, and {enemy} have all the time they need.",
      gain = "You keep {site}, and {enemy} have no artillery left for the rest of the act.",
      win = { later = { { id = "no_artillery", n = true, side = "axis", army = true, act = true, text = "They used up their artillery in the siege." } } },
    },
    evacuation = {
      on = { "attacked" }, when = tagged("people"), gives_up = true, needs = { "sky" }, weight = 0.8,
      why = "{enemy} are about to take {site}, and there are still people in it.",
      gain = "Everybody you get out comes with you. You lose {site} either way.", win = { recruits = 8 },
    },
    night_watch = {
      on = { "attacked" }, when = eater, weight = 1.5, dark = true, why = "Something attacks {site} every night, and there are people there you can't leave alone.",
      gain = "You keep {site}, find the nest by daylight and burn it. {enemy} can't attack for two turns.", win = { weak = 2, strength = -60 },
    },
    hold_the_breach = {
      on = { "attacked" }, when = function(_, x) return x.s.damage >= 1 end, weight = 1.2,
      why = "{enemy} have blown a hole in the walls of {site}, and their whole army is coming through it.",
      gain = "You keep {site}, and the hole is closed.", leave = "If the troops there can't hold, {enemy} have a way into everything you hold on {place}.",
      win = { damage = -1 }, loss = { lose_place = true },
    },

    -- Movement ----------------------------------------------------------------------------------------------------------
    convoy = {
      on = { "yours" }, when = function(c, x) return (c.unfed > 0 or c.dry > 0) and near(1)(c, x) end, needs = { "vehicles", "road" }, weight = 2, errand = true,
      why = "Your sites have been cut off from food and fuel, and the last supplies for {site} are waiting at the other end of the road.",
      gain = "Your army has supplies again.", leave = "Your army goes on without supplies.", win = { supplied = true, money = 12 }, loss = { strength = 50 },
    },
    fighting_withdrawal = {
      on = { "attacked" }, when = alone, gives_up = true, weight = 0.7, needs = { "long" },
      why = "You've gone too far. {enemy} are behind you, and {site} can't be held.",
      gain = "Everybody gets home with a lot of experience. You lose {site} either way.", win = { promote = 6 },
    },
    pursuit = {
      on = { "theirs" }, when = function(c, x) return c.won_against == x.side and c.won_at and C.place_of(c.won_at) == C.place_of(x.site) end, raid = true, weight = 3, errand = true,
      why = "You've just beaten {enemy}, and the survivors are running past {site}.",
      gain = "{enemy} have a lot fewer troops for their next attacks.", leave = "They get away and fight again.", win = { strength = -140 },
    },
    infiltration = {
      on = { "theirs" }, when = function(c, x) return strong(0.7)(c, x) and not prepared(c, x.site) end, raid = true, errand = true,
      why = "{enemy} are guarding {site} well, but a few of your troops could get in without being seen.",
      gain = "Your next battle at {site} starts with some of your troops already inside.",
      win = { later = { { id = "start", n = "inside", site = true, text = "Some of your troops are already inside." } } },
    },
    lost_patrols = {
      on = { "yours", "theirs", "empty" }, when = function(c, x) return c.lost_at ~= nil and C.place_of(c.lost_at) == C.place_of(x.site) end, raid = true, weight = 2, errand = true,
      why = "Six of your groups were scattered in the last battle and are lost around {site}.",
      gain = "Everybody you find comes back with some experience.", leave = "They have to find their own way.", win = { found = true, promote = 3 }, loss = { gone = 3 },
    },
    ambush = {
      on = { "attacked" }, when = function(c, x) return C.tally(c).has.sees ~= nil or (c.sees_until or 0) >= c.turn or C.tagged(x.site, "cover") end, weight = 1.5, errand = true,
      why = "You know which way {enemy} will come to {site}, so you can be there before them.",
      gain = "You keep {site}, and the next attack of {enemy} doesn't happen.", win = { weak = 1, strength = -80 },
    },
    walked_into_it = {
      on = { "theirs", "empty" }, when = function(c, x) return near(1)(c, x) and not x.s.scouted and c.count.streak > 0 end, raid = true, weight = 0.5,
      why = "A patrol of yours went to {site} without scouting it first, and {enemy} were waiting.",
      gain = "You get the patrol out, and learn how {enemy} knew. You see their targets early for three turns.",
      leave = "The patrol doesn't come back.", win = { sees = 3 }, loss = { gone = 4 }, left = { gone = 4 },
    },
    crossing = {
      on = { "theirs", "empty" }, when = both(near(1), tagged("water", "road", "open")), why = "The only way to {site} is in the open, and {enemy} are watching it.",
    },

    -- Raids -------------------------------------------------------------------------------------------------------------
    retrieve = {
      on = { "theirs", "empty" }, when = tagged("loot", "shrine", "vox", "parts", "medicine"), raid = true, errand = true,
      why = "There's something at {site} that would be useful to you, and {enemy} haven't found it yet.",
      gain = "A piece of equipment.", leave = "{enemy} find it.", win = { kit = true }, loss = { strength = 20 },
    },
    sabotage = {
      on = { "theirs" }, when = tagged("fuel", "parts", "vox", "power", "guns", "food"), raid = true, weight = 1.3, errand = true,
      why = "{enemy} are getting what they need from {site}, and it could be stopped.",
      gain = "{enemy} have a lot less to attack with, and no support cards at the start of the next battle.", leave = "{enemy} grow stronger.",
      win = { strength = -160, damage = 1, later = { { id = "cooldown", n = 1.5, side = "axis", army = true, battles = 2, text = "You sabotaged their depot." } } },
    },
    demolition = {
      on = { "theirs" }, when = alone, raid = true, why = "You can't hold {site}, and {enemy} mustn't have it.",
      gain = "Nobody gets anything from {site} for the rest of the act.", win = { damage = 2, barren = "act", strength = -40 },
    },
    seal = {
      on = { "yours", "attacked" }, when = function(c, x) return x.s.tunnels ~= "shut" and not c.flags.nothing_below and (C.tagged(x.site, "below") or C.tagged(x.site, "bodies") or C.tagged(x.site, "mine")) end, errand = true,
      why = "Creatures and raiders keep coming out of the ground at {site}. There are five tunnels.",
      gain = "Nothing comes up from below at {site} any more.", leave = "The tunnels stay open, and {enemy} can use them.",
      win = { tunnels = "shut", hold = 15 }, loss = { tunnels = "open", hold = -20 }, left = { tunnels = "open" },
    },
    rescue = {
      on = { "theirs", "empty" }, when = tagged("people", "prison", "medicine"), raid = true, errand = true,
      why = "{enemy} are keeping people at {site}, and are going to move them soon.",
      gain = "The people you free are grateful, and some of them want to fight.", leave = "They're taken away.", win = { recruits = 6, found = true },
    },
    scavenge = {
      on = { "theirs", "empty", "yours" }, when = function(c, x) return tagged("loot", "dock", "parts")(c, x) or (x.s.last or -9) >= c.turn - 2 end, raid = true, errand = true,
      why = "There are supplies lying around at {site}, and {enemy} are after them too.",
      gain = "You keep what you carry off.", leave = "{enemy} carry it off and use it against you.", win = { money = 22 }, loss = { strength = 60 }, left = { strength = 30 },
    },
    power_struggle = {
      on = { "theirs", "empty" }, when = tagged("power", "vox", "water"), weight = 1.5, why = "The machines at {site} work for whoever runs them, and at the moment that's {enemy}.",
    },
    reconnaissance = {
      on = { "theirs" }, when = function(c, x) return not x.s.scouted and strong(0.7)(c, x) end, raid = true, errand = true,
      why = "You want to attack {site}, and you don't know what {enemy} have there.",
      gain = "You know the conditions and part of the enemy before your next battle at {site}.",
      win = { scouted = true, later = { { id = "knows", n = true, site = true, text = "Your scouts have been here." } } },
    },

    -- Bigger battles ----------------------------------------------------------------------------------------------------
    hunt = {
      on = { "yours" }, when = function(c, x) return c.turn - x.s.since >= 2 end, weight = 0.8, errand = true,
      why = "Something is killing your garrison at {site}, and nobody has seen it by daylight.",
      gain = "Your garrison is safe, and you go on getting the bonus of {site}.", leave = "You get nothing from {site} for three turns.",
      win = { money = 8 }, loss = { barren = 3, hold = -20 }, left = { barren = 3 },
    },
    clash_of_armour = {
      on = { "theirs", "empty" }, when = tagged("open", "road", "high", "guns"), needs = { "vehicles", "open" }, weight = 1.3,
      why = "The ground at {site} is too open for infantry, so {enemy} have sent their heaviest.",
      gain = "You take {site}, and {enemy} have to repair their vehicles first before they can use them again.",
      win = { later = { { id = "no_vehicles", n = true, side = "axis", army = true, battles = 2, text = "Their vehicles are being repaired." } } },
    },
    battery = {
      on = { "theirs" }, when = near(2), needs = { "sky" }, raid = true, why = "The artillery of {enemy} at {site} can reach three of your sites.",
      gain = "Their guns are silent, and one of them is yours for the next battle.", leave = "{enemy} go on shelling you.",
      win = { strength = -80, damage = 1, later = { { id = "card", n = 1, text = "You have captured a gun." } } },
      loss = { later = { { id = "guns", n = 1, side = "axis", army = true, battles = 2, text = "Their artillery is still in range." } } },
      left = { later = { { id = "guns", n = 1, side = "axis", army = true, battles = 1, text = "Their artillery is in range." } } },
    },
    supply_war = {
      on = { "yours", "theirs", "empty" }, when = tagged("road", "rail", "dock"), needs = { "vehicles", "road" }, raid = true,
      why = "You and {enemy} both need the road past {site}, and only one of you will get supplies through.",
      gain = "Your support cards come back faster in your next three battles.", leave = "{enemy} get their supplies through.",
      win = { supplied = true, later = { { id = "cooldown", n = 0.7, battles = 3, text = "Your carriers got through." } } },
      loss = { later = { { id = "cooldown", n = 0.7, side = "axis", army = true, battles = 3, text = "Their carriers got through." } } },
      left = { strength = 40 },
    },
    infestation = {
      on = { "theirs", "empty", "yours" }, when = function(c, x) return C.tagged(x.site, "nest") or (eater(c, x) and (x.s.owner == x.side and c.turn - x.s.since >= 3 or C.tagged(x.site, "below"))) end, weight = 2,
      why = "There's a nest at {site} that has been left alone for too long, and new creatures come out of it every turn.",
      gain = "No more creatures come from {site}.", leave = "The nest grows.", win = { strength = -120, nest = true }, left = { strength = 30 },
    },
    three_way_war = {
      on = { "theirs" }, when = function(c, x) return C.attack_on(c, x.site) ~= nil end, weight = 5,
      why = "{enemy} hold {site}, and {other} are about to attack it as well.",
      gain = "You take {site}, and both of your enemies have lost the army they sent.", win = { both = -150 },
    },

    -- What only one army fights -----------------------------------------------------------------------------------------
    the_big_push = {
      on = { "theirs" }, when = function(c, x) return near(2)(c, x) and c.count.wins >= 3 end, needs = { "sky" }, weight = 1.2,
      why = "Command wants a breakthrough at {site} and is using every gun it has.", gain = "You take {site} and one more next to it.",
      win = { sites = 1 }, loss = { later = { { id = "no_artillery", n = true, battles = 3, text = "The guns have used up their shells in the big push." } } },
    },
    hold_the_order = {
      on = { "attacked" }, weight = 0.8, why = "Command has ordered you to hold {site} until a set time, to keep {enemy} busy.",
      gain = "Command trusts you more, and its plan works.", win = { strength = -60 },
    },
    count_the_living = {
      on = { "theirs", "empty" }, when = tagged("people"), weight = 1.5, needs = { "sky" }, why = "There are still people in {site}, and it's going to be shelled.",
      gain = "The people you find come with you, and some of them want to fight.", leave = "The shelling starts, and nobody has looked for them.", win = { recruits = 6, damage = 1 }, left = { damage = 1 }, raid = true,
    },
    tank_column = {
      on = { "yours", "theirs" }, when = tagged("road", "open", "cover"), needs = { "vehicles", "road" }, raid = true, weight = 0.8,
      why = "Tanks are needed further on, the road past {site} is mined, and {enemy} are waiting next to it.",
      gain = "Three tanks fight for you in your next battle on {place}.", leave = "The tanks don't get through.",
      win = { later = { { id = "vehicle", n = 3, place = true, text = "The tanks you brought through are here." } } },
    },
    burn_the_fields = {
      on = { "theirs", "attacked", "yours" }, when = both(tagged("food", "bodies", "fuel"), eater), raid = true,
      why = "{enemy} grow by eating what's at {site}, and you can't carry it away.",
      gain = "{enemy} find nothing to eat there.", leave = "The swarm eats it.", win = { strength = -140, damage = 1, barren = 6 }, left = { strength = 40 },
    },
    proppa_scrap = {
      on = { "yours" }, kin = true, weight = 1.5, why = "Two mobs have met at {site}, and there's nobody else around to fight.",
      gain = "The winner gets the other mob.", leave = "They shout at each other and go home.", win = { mob = true }, loss = { gone = 5 },
    },
    loot_run = {
      on = { "theirs" }, when = tagged("loot", "food", "parts", "fuel", "dock"), raid = true, needs = { "road" }, weight = 1.5,
      why = "{enemy} have a lot of loot at {site}, and hardly anybody is guarding it.", gain = "All the loot you can carry.", leave = "Somebody else gets it.",
      win = { money = 32 },
    },
    krump_da_boss = {
      on = { "yours" }, when = function(c) return c.fought >= 2 end, kin = true, why = "Another boss has turned up at {site} and says that he's in charge.",
      gain = "His Boyz join you.", leave = "Some of your Boyz believe him.", win = { mob = true }, loss = { gone = 6 }, left = { gone = 3 },
    },
    build_it_bigger = {
      on = { "yours" }, when = tagged("parts", "power", "loot"), why = "One of your Meks wants to build something large, and the only place with the parts for it is {site}.",
      gain = "You have the machine in this battle and the next three.", leave = "The Mek sulks.",
      win = { later = { { id = "bring", unit = "machine", n = 1, battles = 3, text = "The machine your Mek has built." } } },
    },
    race = {
      on = { "yours", "empty" }, when = tagged("road", "open"), needs = { "vehicles", "road" }, kin = true, raid = true, why = "Another mob has bet you that it gets to the loot at {site} first.",
      gain = "The loot, and the loser's fastest vehicle.", leave = "They call you slow.", win = { money = 18, stock = { "wreck" } }, loss = { lose_vehicle = true },
    },
    consume = {
      on = { "theirs", "empty", "yours" }, when = function(c, x) return x.s.dead >= 8 or C.tagged(x.site, "bodies") or (x.s.last or -9) >= c.turn - 2 end, raid = true, weight = 1.5, errand = true,
      why = "There has been a big battle at {site}, and nobody has collected the dead.", gain = "Food for the swarm.", leave = "{enemy} burn the bodies.",
      win = { money = 28, eat_dead = true }, left = { eat_dead = true },
    },
    root_the_towers = {
      on = { "yours" }, when = function(_, x) return not x.s.tower end, why = "The swarm wants to stay on {place}, and its towers would grow well at {site}.",
      gain = "The towers feed the swarm every turn until somebody takes {site}.", leave = "Nothing grows there.", win = { tower = 6 },
    },
    vanguard = {
      on = { "theirs" }, when = strong(0.7), raid = true, weight = 1.2, errand = true,
      why = "The garrison at {site} is about to call for help.", gain = "No reserves come when you attack {site}.", leave = "The call goes out.",
      win = { hold = -30, later = { { id = "no_reserves", n = true, side = "axis", site = true, text = "Their call for help never went out." } } }, left = { hold = 25 },
    },
    drown_them = {
      on = { "theirs" }, when = strong(0.9), why = "{enemy} have more guns at {site} than you can fight in the normal way.",
      gain = "You take {site}, and eat the creatures you lost.", win = { money = 15 },
    },
    birth = {
      on = { "yours", "attacked" }, when = function(c) return c.money >= 30 and c.born ~= c.act end, weight = 0.7,
      why = "The swarm has put a lot of food into one creature at {site}, and {enemy} have found out.",
      gain = "You have a monster for the rest of the act.", leave = "It never hatches.",
      win = { born = true, later = { { id = "bring", unit = "monster", n = 1, act = true, text = "The creature that hatched." } } }, loss = { money = -30 }, left = { money = -10 },
    },
  }
  C.TYPES = T
end
