-- What people say: leaders, companions, your crew, and whoever sits in a bar. A line is picked from who somebody is, what he thinks
-- of you, what has just happened where he is, and what he wants. f.said remembers what has been heard, so that nobody says the same
-- thing again for as long as there is something else to say.
--
--   F.leader_says(f, leader)    F.companion_says(f, person)    F.crew_says(f, person)    F.bar_says(f)      a text of one or two sentences
--   F.COMPANION_LOOKS[id]       who a companion is, as far as you can see it when you meet
--
-- A row is { when(f, x) or nil, "a line", "another" }. x is what everybody there knows: X below.
local W = MnB40k

return function(F, C)
  local AGAIN = 45                                      -- days before a line may be heard again
  local function facts(f, id)
    local p = f.here and f.world.places[f.here.place]
    local x = { place = p, likes = id and F.opinion(f, id) or 0, hungry = p and p.hungry > 2, siege = p and p.siege ~= nil, next = p and f.war.shown == p.id, invaded = f.turn >= F.INVASION,
      eaten = F.eaten(f.world), war = p and p.owner and f.world.factions[p.owner] and F.map.enemies(f.world, p.owner)[1], won = (f.flags.big_win or -99) > f.turn - 12, lost = (f.flags.lost_last or -99) > f.turn - 12,
      rich = p and p.rich > 1.15, poor = p and p.rich < 0.7, famous = f.fame > 150, unknown = f.fame < 40 }
    local last = f.world.news[#f.world.news]
    x.names = { place = p and F.place_name(f, p.id), enemy = x.war and F.faction_name(f, x.war), ship = f.ship.name, you = F.you(f) and F.you(f).name, last = last and last.place and F.place_name(f, last.place), n = x.eaten, crew = F.led(f) }
    return x
  end
  -- A line that hasn't been heard for a while, from the first list that still has one. Without any, the one heard longest ago.
  local function pick(f, x, lists)
    f.said = f.said or {}
    local old, when
    for l, list in ipairs(lists) do
      local fresh = {}
      for r, row in ipairs(list.rows) do
        local from = type(row[1]) == "function" and 2 or 1
        if from == 1 or row[1](f, x) then
          for i = from, #row do
            local key = list.name .. ":" .. r .. ":" .. i
            local said = f.said[key]
            if not said or f.turn - said >= AGAIN then fresh[#fresh + 1] = { key, row[i] }
            elseif not when or said < when then old, when = { key, row[i] }, said end
          end
        end
      end
      local one = F.pick(f, "talk" .. l, fresh)
      if one then old = one break end
    end
    if not old then return "" end
    f.said[old[1]] = f.turn
    return C.fill(old[2], x.names)
  end

  -- Those in charge. How he meets you goes by what he is like and what he thinks of you.
  local function bad(f, x) return x.likes < -15 end
  local function good(f, x) return x.likes >= 25 end
  local function neither(f, x) return x.likes >= -15 and x.likes < 25 end
  local GREET = {
    decent = {
      { bad, "I haven't forgotten what you did. Say what you want, and then go.", "You have some nerve to come here. I'm listening, because I listen to everybody." },
      { neither, "Come in and sit down. What can I do for you?", "I don't know much about you yet. People here say that you pay for what you take, and that's a start." },
      { good, "It's good to see you again. Your name comes up here, and nobody says anything bad about it.", "You've done more for us than most who swore an oath to. Sit down, there's something to eat." },
      { function(f, x) return x.likes >= 25 and x.won end, "I heard about your last fight. I'm glad that you're still walking." },
    },
    ruthless = {
      { bad, "There's a cell with your name over the door. I had it painted.", "You're either brave or badly informed. Be quick." },
      { neither, "I don't care where you come from. Are you useful?", "Everybody who comes through that door wants something. So do I. Let's see whether it fits." },
      { good, "You do what has to be done, and you don't make a face about it. I like that.", "I told my officers to treat you like one of ours. They know what happens if they don't." },
      { function(f) return f.honour > 25 end, "They say that you give money to refugees. It's your money." },
    },
    greedy = {
      { bad, "You owe me more than money. But we can begin with money.", "The last time you were here it was expensive for me. What's different today?" },
      { neither, "Always a pleasure to meet somebody with a ship. Is there anything in it?", "I have twenty minutes, and I usually charge for them." },
      { good, "My favourite captain. What are we going to earn today?", "For you the door is open at any time. My clerk has written it down, so now it's true." },
      { function(f) return f.debt end, "I hear that you have debts. I like people with debts. They get up early." },
    },
    proud = {
      { bad, "I receive you because my position demands it. Don't mistake that for politeness.", "You again. I had hoped that somebody else had dealt with it." },
      { function(f, x) return neither(f, x) and x.unknown end, "I've never heard of you. That can change, if you do something that's worth hearing about.", "My secretary couldn't find your name anywhere. Who are you?" },
      { function(f, x) return neither(f, x) and not x.unknown end, "So that's you. I had imagined somebody taller.", "Your name has reached this office. I haven't decided yet whether that's good news." },
      { good, "There are three captains in this sub-sector whom I would invite to dinner. You're one of them.", "I've mentioned you in my report, by name. That doesn't happen often." },
    },
  }
  -- What is on anybody's mind who has a place to look after.
  local MIND = {
    { function(f, x) return x.next end, "The swarm is coming here, and I have fewer soldiers than I need. Bring me weapons, or take as many people away as you can carry." },
    { function(f, x) return x.siege end, "They're all round us, and nobody gets in or out without paying for it. We can hold out for a few more days." },
    { function(f, x) return x.hungry end, "The stores are empty, and people are standing in front of them from four in the morning. Anybody who brings food can name his price, and I'd rather he didn't.", "We've cut the rations in half. The children still get all of theirs, for as long as that works." },
    { function(f, x) return x.war end, "We're at war with {enemy}. Nobody here can tell you any more how it started.", "Whoever sells anything to {enemy} just now doesn't sell anything here afterwards." },
    { function(f, x) return x.eaten > 0 and x.names.last end, "The swarm has eaten {n} of our neighbours already. We've put more people on the walls, and most of them have never held a rifle.", "Every ship that docks has people from an eaten world on it. We take them in, and I don't know what we'll feed them in the winter." },
    { function(f, x) return x.invaded and x.eaten == 0 end, "Orks have landed, and nobody agrees who should do something about it.", "Since the Orks came, half of my convoys arrive late and the other half don't arrive." },
    { function(f, x) return not x.invaded end, "Business is slow, and everybody quarrels about the borders. In a few years nobody will remember why.", "The miners want more pay, the port wants more taxes, and both of them write to me every day." },
    { function(f, x) return x.rich end, "Things are going well here at the moment. Please don't tell anybody.", "We've built two new docks this year, and both of them are full." },
    { function(f, x) return x.poor end, "Half of the shops on the main street are shut. We need trade, whatever comes in.", "Three raids since last year. Whoever could afford to leave has left." },
  }
  -- What only he says.
  local OWN = {
    governor_hale = { { "My engineers want me to close four more docks. I keep asking them where the ships are supposed to go.", "Prefect Brandt has charged me twice for the same fuel. He says it was a clerk, and it's always the same clerk." } },
    warden_krol = { { "We have four thousand prisoners, and I know what each of them did. Ask me about one of them, and I'll tell you what he deserves.", "The Abbess writes to me about the food in here every month. She can send some." } },
    prefect_brandt = { { "Vesper sets the price of my fuel and then complains when I run out of pipes. I could sell to others.", "Two of my refinery's towers are older than the Imperium's claim to them. If they stop, so does every ship from here to Hollin." } },
    abbess_thorne = { { "We bury eleven people on a quiet day. I still learn all of the names.", "The Warden sends me his dead without any papers. Somebody ought to find out who they were." } },
    commodore_sable = { { "I have nine ships to watch three systems. Captain Falk thinks that eight would do, if they were the right eight.", "Nobody leaves these systems without my signature. You'd be surprised what I've been offered for it." } },
    captain_falk = { { "The Commodore counts medals. I count fuel. That's why we don't talk much.", "There's an old charge against a pilot who wouldn't fire on refugees. I would have done the same, and I've said so in writing." } },
    governor_ulm = { { "I won this palace in a card game. People keep telling that story, and I've stopped enjoying it.", "Calder feeds everybody, and Whitewake sends me bills for the water. We'll see who gives in first." } },
    guildmaster_reyes = { { "Crawler City moves forty kilometres a year, and I have to sign for each of them.", "Water costs me more than wages. If you ever see Governor Orlov, tell him that I said so." } },
    governor_orlov = { { "We melt ice for people who call us peasants. One day I'll turn a tap, and then we'll have a proper conversation.", "I've signed whatever Ulm put in front of me for nine years. I won't do it for a tenth." } },
    magos_ferrin = { { "There are forty-one errors in your ship's engine. I heard them when you docked.", "Colonel Harrak wants rifles, and I want her to bring back the last ones. We've been discussing it since the spring." } },
    colonel_harrak = { { "The jungle takes a soldier every week, and Anvil sends me a form to fill in for each of them.", "My people are the best scouts you can get. They'd follow somebody else than Ferrin tomorrow, if he asked them politely." } },
    governor_lang = { { "There is nothing on that moon. I don't know why people keep asking me about it.", "I pay well, and I pay for silence as well as for work. Some people don't understand the difference." } },
    inquisitor_dace = { { "I ask everybody the same question first: whom have you met since your last port?", "I'm not here for you. If I were, you'd have been told by somebody else." } },
    skarfang = { { "Dem Red Wheel gitz fink dey'z fasta. Dey can be fast when dey'z runnin' away.", "Yer small. Don't matter. Hit somefink big an' come back." } },
    zoggit_redwheel = { { "Red ones go fasta. Yours ain't red. Dat's why I caught ya.", "Skarfang's got a moon. A moon! It don't even drive!" } },
    kaptin_gitbeard = { { "Dis is a embassy. Dat means nobody gets shot 'til after da talkin'.", "Teef first, den da fightin'. We'z professionals." } },
    the_referee = { { "Both sides think that I'm unfair. That's how I know that I did it right.", "I don't have any soldiers. People come here because everybody else does, and that only works as long as they do." } },
    old_marek = { { "I write down every ship. Name, crew, where from, where to. In forty years only two people have asked me to leave them out, and I wrote that down too.", "A Navy cutter stopped here on Tuesday with a crew that wasn't Navy. It's on page nine." } },
    prior_anselm = { { "We don't speak from sunset to sunrise. You came at a good time.", "Somebody has left a box with us for six years. We've never looked. We do shake it now and then." } },
    mother_corbin = { { "Every ship here belonged to somebody. If I asked whom, I'd have a museum.", "I can make your ship look like any other. I can't make it sound like one, so don't fly too close to anybody." } },
    sister_nessa = { { "There's an Ork in bed nine and the man who shot him in bed ten. They play cards.", "Nobody fights here. It's the only rule we have, and I've thrown out a general for it." } },
    the_teller = { { "You owe a favour, or you're owed one, or you're not here on business. Which is it?", "Money is easy to make. A favour from the right person can't be printed." } },
    farmer_gerta = { { "The Governor on the moon is my cousin. We don't send each other cards.", "The first frost came two weeks early. If the medicine doesn't come before the second one, I'll need a longer list of names for the graveyard." } },
    granny_wyck = { { "My husband drew the map, and my son corrected it. That's why I only have the one son left.", "You came in slowly. Good. The fast ones we hear, and then we go and collect the metal." } },
  }

  function F.leader_says(f, id)
    local x = facts(f, id)
    local kind = (F.LEADERS[id] or {})[4] or "decent"
    local lines = { pick(f, x, { { name = "greet_" .. kind, rows = GREET[kind] } }) }
    local own = OWN[id] and { name = "own_" .. id, rows = OWN[id] }
    local mind = { name = "mind", rows = MIND }
    -- What presses comes before what he always wanted to say.
    local first = x.next or x.siege or x.hungry
    lines[2] = pick(f, x, first and { mind, own } or own and { own, mind } or { mind })
    if F.LEADERS[id] and F.FACTIONS[F.LEADERS[id][2]].ork and not first then lines[1] = "" end
    return (table.concat(lines, " "):gsub("^ ", ""))
  end

  -- Companions. ---------------------------------------------------------------------------------------------------------
  F.COMPANION_LOOKS = {
    ottoline_reave = "A gunner with one eye and a Navy coat that has had its buttons cut off. She's looking for a ship that needs somebody at the guns.",
    pask = "A thin man with ink on his fingers. He says he used to be a priest, then a clerk, then a priest again.",
    bosun = "An Ogryn in the remains of a sailor's jacket. He's carried four barrels in from the dock, and nobody asked him to.",
    dr_ilse_venn = "A surgeon with very clean hands. The barman says that she isn't allowed to work anywhere, and that she sewed up his brother.",
    corvin_tace = "An undertaker in a black coat, with a rifle in a long case. There's a coffin beside his table.",
    brother_amiel = "A preacher with a flamer across his knees. The table round him is empty.",
    little_tam = "A boy with a rifle that is too long for him. He says he's nineteen.",
    mags_underhull = "A mechanic who sits as close to the airlock as she can. She's never set foot on a planet, and she doesn't plan to.",
    slate = "A miner who knocks on the wall now and then, and listens.",
    fennimore_quist = "A gentleman in an expensive coat with a hole in each elbow. He's asked for the wine list. There isn't one.",
    ysaura_dane = "A pilot with a burnt glove and a very steady hand. Three captains have offered her work this evening, and all of them bored her.",
    kettle = "A Ratling with a pan on his back. Something in his bag is moving.",
    hollis_marr = "A man who sits very straight. There's a mark on his cap where a Commissar's badge used to be.",
    wick = "A young man who looks at the door a second before somebody comes in.",
    sergeant_anya_brill = "A sergeant without a section. She's reading a list of names, although she knows it by heart.",
    garrick_stile = "An arms dealer in a good suit. He's selling something to the two tables on his left, and something else to the one on his right.",
    seven = "A servitor that somebody has left behind to pay for a bill. It's sweeping the floor, and it's humming.",
    magda_rusk = "A Death Rider from Krieg, in full armour, without a horse. She asks everybody where he got his animals.",
    the_archivist = "An old man who writes without looking up. When you sit down, he crosses out a line and says that you're early.",
    snikrag = "An Ork who's bored. He's got a list, and he's asking people whether they know a Titan.",
    nibs = "A Grot with a cash box on a chain. He's counted your money before you sat down.",
    dakka_dave = "An Ork with a Guardsman's helmet tied to his head. He salutes, and asks which regiment you are.",
    aurelie_voss = "A young woman in very good boots who says that she's an inquisitor's apprentice, and that she got lost.",
    old_joss = "An old man with a stick. He tells whoever sits next to him how each of the last five wars began.",
  }
  local COMPANION = {
    ottoline_reave = { "The third gun pulls to the left. I've told it off.", "We should have more guns. I don't mind which.", "On a Navy ship I'd have been shot for the way we dock. I like it here." },
    pask = { "I have papers that say you're a bishop. In case it comes up.", "That was a lie, what I told you yesterday. This is the truth. Probably.", "I counted the cargo. Twice, and got the same number, so it must be wrong." },
    bosun = { "Bosun moved the crates. Then moved them back. Nice crates.", "Everybody eats? Good. Bosun counted. Everybody is here.", "Little one asleep. Shh." },
    dr_ilse_venn = { "Nobody has died this week. I'd like to keep it that way, so please tell them about the airlock.", "Orks close a wound in half a day. We bandage it and pray. I'd like to know why that is, and nobody lets me look.", "Your pulse is too fast. Sleep more." },
    corvin_tace = { "I've measured everybody. It's just a habit.", "People are kinder to the dead than to each other. You could change that on this ship.", "The one in the coffin would have liked you. He liked everybody who was late." },
    brother_amiel = { "I've blessed the engine. It made a noise that I choose to take as a yes.", "I dream of a village. I'd rather not talk about it before breakfast.", "Faith is easy on a full stomach. Keep feeding them." },
    little_tam = { "I can carry the heavy one. I'm nearly twenty, you know.", "How much does it cost to buy somebody out of a contract? I'm asking for a friend." },
    mags_underhull = { "Hear that? No? Good. That's what it's supposed to sound like.", "Planets don't even have a hull. What if the sky leaks?", "I've named the pumps. The left one is called after you, because it never stops." },
    slate = { "There's a hollow space behind the galley wall. I've knocked. It didn't knock back.", "I sleep better when the engine runs. It's quieter than quiet.", "You can tell a good wall from a bad one by how it answers." },
    fennimore_quist = { "I had a house with forty rooms. I slept in the same one every night, so this isn't very different.", "One doesn't ask what the wine costs. One asks whether there is any." },
    ysaura_dane = { "We flew in a straight line for six hours. I counted my teeth.", "There's a gap in the minefield that nobody's come out of. I keep thinking about the angle." },
    kettle = { "Don't throw the bones away. Never throw the bones away.", "Tonight there's stew. Tomorrow there's the same stew, and it's better." },
    hollis_marr = { "Two of your people were late for their watch. I haven't shot them. I thought you should know that I thought about it.", "Discipline is what's left when nobody's looking.", "I once disobeyed an order. I sleep well, mostly." },
    wick = { "Somebody is going to spill that. No, the other cup.", "I dreamt about a place with a green sky. Have we been there yet?" },
    sergeant_anya_brill = { "They stand better than last week. Still like sheep, but like sheep in a line.", "I read the names every evening. It doesn't take long. That's the trouble with it.", "Don't tell the new ones that it's easy. Somebody told mine that." },
    garrick_stile = { "I could sell that chair twice before we land.", "Peace is bad for business, and war is bad for customers. I'm hoping for something in between.", "You gave it away? For nothing? I have to lie down." },
    seven = { "It's humming. It stops when you look, and starts again when you don't.", "FLOOR IS CLEAN. FLOOR WAS CLEAN. FLOOR WILL BE CLEAN.", "It has put your boots in a row, and a flower in one of them." },
    magda_rusk = { "He was grey, with one white foot. If you see him anywhere, tell me before you tell anybody else.", "I don't ride in vehicles. I stand in them until it's over.", "I dreamt that somebody had fed him. I woke up in a better mood than I should have." },
    the_archivist = { "You're going to ask me what happens on Thursday. Don't.", "I've written down what you had for breakfast. It'll be important later. Not very.", "Page two hundred is missing. I hope that I took it out myself." },
    snikrag = { "Dis one 'ere's crossed out. An' dis one. Dat one got away, da coward.", "When we fightin'? You said after dinner. Dat was dinner." },
    nibs = { "Boss's got forty less dan yesterday. Not me! Port taxes! I wrote it down!", "Payday's in a few days. Just sayin'." },
    dakka_dave = { "Corporal Dave, sir! All present, sir! 'Cept da ones wot ain't!", "Me old regiment had a fing about marchin'. Left, den da uvver one.", "Dere's an Ork on board, sir. I seen 'im in da mirror. Said nuffin', didn't want to scare da lads." },
    aurelie_voss = { "I write letters home. A great many. It's a big family.", "You're different from what they wrote. From what one hears, I mean." },
    old_joss = { "The one before last began over a bridge. Neither side ever used it.", "They always say it'll be over by the harvest. They never say which one." },
  }
  -- What they say about somebody else, while he's on board.
  local ABOUT = {
    little_tam = { "bosun", "Bosun let me sit on his shoulders to fix the lamp. That was for work." },
    fennimore_quist = { "ysaura_dane", "Miss Dane smiled at me today. It may have been the turn." },
    ysaura_dane = { "fennimore_quist", "Tell Quist that I'm married. To anybody." },
    kettle = { "snikrag", "Snikrag ate the brush. He says it needed salt." },
    wick = { "aurelie_voss", "Miss Voss asked me again how I knew that it was her at the door." },
    snikrag = { "nibs", "Nibs owes me a toof. 'E says I owe 'im nine. One of us can count." },
    nibs = { "snikrag", "Is he behind me? Da big one? Don't look. Is he?" },
    old_joss = { "aurelie_voss", "I'll take the quiet corner, if that woman with the boots isn't in it." },
    aurelie_voss = { "wick", "Has young Wick always been like that? I'm only curious." },
  }
  local UPSET = {
    "I'd rather not talk to you today.", "You know what you did.", "I'm still here. Don't ask me why, because I'm asking myself.",
  }
  function F.companion_says(f, p, small)
    local x = facts(f)
    if (p.like or 0) < 8 and p.companion ~= "seven" then return pick(f, x, { { name = "upset", rows = { UPSET } } }) end
    if not small and f.quests[p.companion] and not f.quests[p.companion].done and not (f.said or {})["asked_" .. p.companion] then
      f.said = f.said or {}
      f.said["asked_" .. p.companion] = f.turn
      return F.COMPANIONS[p.companion].wants
    end
    local rows, about = { COMPANION[p.companion] }, ABOUT[p.companion]
    if about then rows[2] = { function() local other = F.who(f, about[1]) return other and not other.at and other.state ~= "taken" end, about[2] } end
    return pick(f, x, { { name = p.companion, rows = rows }, { name = "crew", rows = F.CREW_LINES } })
  end

  -- Anybody of your crew. -------------------------------------------------------------------------------------------------
  F.CREW_LINES = {
    { function(f) return f.starved > 0 end, "We haven't had a proper meal since the day before yesterday. When do we land?", "Somebody has eaten the candles." },
    { function(f) return f.unpaid > 0 end, "They say you'll pay us at the next port. They said that at the last one, too.", "My sister's waiting for the money. I've written to her that it's in the post." },
    { function(f) return f.bodies > 0 end, "They're still lying in the back. Somebody should bury them.", "I shared a bunk with one of those who died. Nobody has taken his boots away yet." },
    { function(f) return F.led(f) > F.can_lead(f) end, "There are so many of us now that half don't know whose orders count.", "I got two different orders this morning, and both of them came from you, they said." },
    { function(f, x) return x.won end, "We talked about that last fight until two in the morning. It gets bigger every time.", "I thought that was it for us, and then they ran. I've never seen so many backs." },
    { function(f, x) return x.lost end, "We could have won that. I keep thinking about the left side.", "Some of us are quieter since the last fight. Give them a few days." },
    { function(f) return f.turn - f.active > 14 end, "I've cleaned my rifle nine times this week. It was clean before.", "Is there any work? It doesn't have to be good work." },
    { function(f) return select(2, F.orks(f)) > 1 and F.orks(f) < 1 end, "One of the Orks asked me what I use my teeth for. I said eating. He was disappointed.", "They snore. All of them, at the same time, in the same rhythm." },
    { function(f) return (f.flags.guests or 0) > 0 end, "The refugees have started to clean the corridors. Nobody asked them to.", "There's a little girl in the hold who's asked me for the name of every bolt." },
    { function(f) return #f.prisoners > 0 end, "One of the prisoners is quite good at cards. That's all I'm saying.", "I don't like it when they look at us from behind the bars. Can't we leave them somewhere?" },
    { function(f) return f.ship.hull < 45 end, "There's a draught on the lower deck. There shouldn't be a draught on a spaceship.", "I've put a bucket under the hole. Then I thought about it, and took the bucket away again." },
    { function(f) return f.morale > 70 end, "I've been on six ships. This is the first one where I've unpacked my bag.", "Somebody's found a guitar. It has two strings, and he knows two songs." },
    { function(f) return f.morale < 30 end, "Some of the others are looking at maps, and not at yours.", "Nobody laughs any more at dinner. I'd do something about that, if I were you." },
    { function(f, x) return x.eaten > 0 end, "My cousin lived on one of the worlds that were eaten. I found that out from a bill.", "Do you think that it knows where we are?" },
    { function(f) return F.has_room(f, "garden") end, "I sit in the garden when I'm off duty. It smells like home, if home was a bean." },
    { "I used to work in a factory that made only left boots. I never found out where the right ones came from.", "If we ever get to Whitewake, I'd like to see the snow. I've been told about it.",
      "I can do that as well, if you ever need somebody. I'm just saying it because nobody asks.", "My mother thinks that I'm a cook. Please don't write to her.", "It's my turn to wash up, and it was my turn yesterday, too.",
      "I've counted the stars from the lower window. I get a different number each time, and I think it's the window.", "I had a dog called Sergeant. Then I got a sergeant, and it was confusing.",
      "Everybody says that the food was worse on their last ship. It can't all be true.", "I've learned to sleep standing up. I can also eat standing up. There's a lot of standing up in this job." },
  }
  local ORK_LINES = {
    { function(f, x) return x.won end, "Dat was a good one! Did ya see me bite 'im?", "I got a new 'elmet. It's still got a bit of 'im in it." },
    { function(f) return f.starved > 0 end, "I'z 'ungry. Dat grot's lookin' tasty.", "No grub? Den who's da smallest?" },
    { function(f) return f.turn - f.active > 10 end, "Boss. Boss. Boss. When we fightin'?", "I'z bored. I hit Gob. Den Gob hit me. Now we'z both bored again." },
    { function(f) return F.you(f) and F.you(f).state == "wounded" end, "Yer lookin' a bit poorly, boss. A bit small. Just sayin'." },
    { function(f) return F.orks(f) < 1 end, "Dem 'umies sleep eight hours! Every day! Wot for?", "I showed da 'umies 'ow to eat wivout a spoon. Dey was impressed." },
    { "I painted da door red. It opens fasta now.", "I found a button. I pressed it. Can't find da door it goes to.", "Dis ship's all right. Could do wiv more dakka on da front. An' da back. An' da middle.", "Wot's dat noise? Oh. It's me belly.",
      "I counted da boyz. Dere's lots.", "Me toof fell out. I'z rich!" },
  }
  --- small: nothing about what he wants from you, for a page that says it already.
  function F.crew_says(f, p, small)
    if p.companion then return F.companion_says(f, p, small) end
    local x = facts(f)
    if F.is_ork(p) then return pick(f, x, { { name = "ork", rows = ORK_LINES } }) end
    return pick(f, x, { { name = "crew", rows = F.CREW_LINES } })
  end

  -- What is said in a bar, before you've paid for anything. ----------------------------------------------------------------
  local BAR = {
    { function(f, x) return x.next end, "Nobody's sitting down. They all drink standing up, with their bags packed.", "The barman is giving the good bottles away. He says that the swarm doesn't drink." },
    { function(f, x) return x.siege end, "The windows are boarded up, and the prices have been crossed out three times." },
    { function(f, x) return x.hungry end, "There's drink, but nothing to eat. A man offers you his coat for a biscuit." },
    { function(f, x) return x.war end, "Somebody has written the name of {enemy} on the dartboard.", "Four soldiers are arguing about whether {enemy} started it." },
    { function(f, x) return x.famous end, "It gets quiet when you come in. Then somebody lifts his glass to the {ship}.", "A boy asks whether you're the one from the song. You didn't know that there was a song." },
    { function(f) return f.honour < -20 end, "The table next to the door gets up and leaves when you sit down.", "The barman puts your drink on the far end of the bar, and doesn't look at you." },
    { function(f, x) return x.eaten > 0 end, "Two families from an eaten world share one table and one bowl.", "Somebody has pinned a list of names to the wall, and people read it before they order." },
    { function(f, x) return x.rich end, "It's full, and loud, and the band has shoes.", "There's a tablecloth. You can't remember when you last saw a tablecloth." },
    { function(f, x) return x.poor end, "Three guests, and one of them is asleep.", "The lamp over the bar has gone out, and nobody has the money for a new one." },
    { "Two pilots are drawing a course on the table with spilled beer.", "Someone is trying to sell a map of a place that isn't there any more.", "The barman has polished the same glass since you came in.", "A woman at the bar has won an anchor in a card game and wants to know what it's worth.",
      "Three dockers are carrying a fourth one home.", "A preacher and a smuggler are having a very polite argument about sin.", "Somebody has left a boot on the bar. Nobody wants to be the one who asks." },
  }
  function F.bar_says(f) return pick(f, facts(f), { { name = "bar", rows = BAR } }) end
end
