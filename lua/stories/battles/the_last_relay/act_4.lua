-- The fourth act of the Guard's story, with the battle that everything before it adds up to. ../the_last_relay.lua puts the acts together.
-- HOW.md says what a table can hold.
local W = MnB40k
local A, G, B, S = W.army, W.groups, W.battle, W.story_battles
local K = W.file("lua/stories/battles/the_last_relay/kit.lua")
local g = love and love.graphics
local cos, sin, max, min, floor, ceil = math.cos, math.sin, math.max, math.min, math.floor, math.ceil
local paint, box = K.paint, K.box

-- Homecoming. The streets of the first act, with what has grown under them. ------------------------------------------------------------------
local RIOT = "secondmiddle"
local homecoming = {
  told = {
    brief = { "marrec", "The lifts are at the top of the Long Stair, and the way there goes through the Lower Habs. You know those streets. You've knocked on the doors. Take them back, block by block, because everybody who's left on Vesper has to walk through them tomorrow." },
    win = { "marrec", "The way is open, and then the last doors opened too. Six thousand people. They'd heard us in the spring, and they weren't sure, so they waited to see whether we'd come back. Write that down somewhere. We came back." },
    loss = { "marrec", "We can't use the streets, so everybody goes up the outside of the Long Stair, in the open, one behind the other. It'll take two days longer, and all of Vesper can see us do it." },
  },
  tune = { every = 55, floor = 4 },
  change = { blocks = { text = "Clear all nine blocks. You can only take one that lies beside a block you hold.", wins = "The way to the lifts is open." }, time = { text = { false, "More of them are coming up from the Sump." }, wins = { "", "There are too many of them, and the streets are theirs." } } },
  people = {
    under = { unit = "broodlord", side = "axis", with = { { "genestealer", 6 } }, at = { 0.55, 0.3 }, group = "What lived under the flat", scale = true, wait = true },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "Nine blocks. You've been here before, so I won't draw you a map." },
      { "quill", "Somebody's painted a number on every door we opened. The other doors have got claw marks." },
    } },
    { on = "start", when = { lost = "headcount" }, say = { "holt", "Those are the flats that we never got to. Something has moved in. Burn the nests, or it won't stop." } },
    { on = "start", when = { lost = "the_harbourmaster" }, say = { "pell", "There's shouting in the middle of the district. It's people, Captain. They're the ones Ormund sold places to, and they've found out that there are ships." } },
    { on = function(m) return m.own.calm end, say = { { "Somebody in the crowd", "You've got a list? And we're on it? All of us? Say my name, then. Go on. Read it." }, { "marrec", "Halden Brice. Page nine. You're between your sister and your sister's cat." } } },
    { on = function(m) return m.own.mine == 3 end, say = { "A voice behind a door", "Is it the same soldiers? Ask them what they said last time.", "whispering" } },
    { id = "under", on = function(m) return W.now() >= m.minutes(m.tune.floor) end, run = function(m)
      local x, y = S.spot(m, { 0.55, 0.3 }, 60)
      m.own.hole = { x = x, y = y }
    end, enter = "under", say = {
      { "Captain Hanne Vould", "This is the Good Measure. We have 31 alive. Please, is anybody there?", "from under the street" },
      { "pell", "It's the flat. The empty one. It isn't empty now." },
    } },
    { on = function(m) return m.own.mine == 7 end, say = { "marrec", "Look at the windows. No, the ones behind us. They've put the lamps on." } },
  },
  setup = function(m)
    local own, f = m.own, S.facts()
    own.mine, own.nests = 0, {}
    if f.done.headcount and f.done.headcount ~= "win" then
      for i, at in ipairs({ { 0.36, 0.22 }, { 0.7, 0.78 } }) do
        local x, y = S.spot(m, { at[1], at[2], door = true }, 80)
        own.nests[i] = "nest" .. i
        m.add_thing({ id = own.nests[i], name = "Nest", side = "axis", x = x, y = y, r = 110, health = 240, next = W.now() + 25 * i })
      end
      m.add("destroy", { id = "nests", things = own.nests, text = { "Destroy the two nests in the flats you never reached. More of them come out until then.", false } })
    end
    if f.done.the_harbourmaster and f.done.the_harbourmaster ~= "win" then
      local z = m.zone(RIOT)
      z.locked, z.note, own.riot = true, "a riot", { x = (z.box[1] + z.box[3]) / 2, y = (z.box[2] + z.box[4]) / 2 }
      m.add("work", { id = "calm", spots = { { x = own.riot.x - 150, y = own.riot.y, name = "The crowd" } }, seconds = 14, open = true, r = 170,
        text = { "Harbourmaster Ormund's customers are fighting in the street, and nobody can hold that block. Somebody has to stand there and talk to them.", false } })
    end
  end,
  worked = function(m, t)
    if t.id ~= "calm" then return end
    m.zone(RIOT).locked, m.zone(RIOT).note, m.own.calm = nil, nil, true
  end,
  zone = function(m)
    local n = 0
    for _, z in ipairs(W.state.mission.zones) do if z.owner == "allied" then n = n + 1 end end
    m.own.mine = max(m.own.mine, n)
  end,
  tick = function(m)
    for _, id in ipairs(m.own.nests) do
      local t = m.thing(id)
      if not t.gone and W.now() >= t.next then
        t.next = W.now() + m.tune.every
        K.come(m, { x = t.x + 90, y = t.y }, { { "termagant", 6 } })
      end
    end
  end,
  draw = function(m)
    local own = m.own
    if own.hole then K.hole(own.hole.x, own.hole.y, 58) end
    for _, id in ipairs(own.nests) do
      local t = m.thing(id)
      for i = 0, 7 do
        paint(t.gone and 0.1 or 0.33, t.gone and 0.09 or 0.17, t.gone and 0.09 or 0.23)
        g.ellipse("fill", t.x + cos(i * 0.785) * 48, t.y + sin(i * 0.785) * 38, 30, 22)
      end
      if not t.gone then paint(0.62, 0.36, 0.3) g.ellipse("fill", t.x, t.y, 34 + sin(W.now() * 3) * 3, 26) end
    end
    if own.riot then m.crowd(own.calm and own.riot.x - 420 or own.riot.x, own.riot.y, 50) end
    -- A lamp for each block that people have come home to.
    for _, z in ipairs(W.state.mission.zones) do if z.owner == "allied" and z.box then K.glow(z.box[1] + 160, z.box[2] + 60, 90, 1, 0.8, 0.45) end end
  end,
}

-- Every Working Gun. A duel, and then the guns have to go on the barge. ------------------------------------------------------------------------
local every_working_gun = {
  told = {
    brief = { "marrec", "There are forty siege guns on the Proving Ground that nobody has aimed since before I was born. Eight of them would fit on the barge. The Orks want them as well, and they've started to try them out. Win the argument, and then load up. Mind your ears." },
    win = { "marrec", "Eight guns on the barge. They fire once, all together, whenever you say so. The barge captain asked what happens after that, and I told him that he'd probably want a new barge." },
    loss = { "marrec", "They've got the guns. They can't aim them either, but they've never let that stop them. Expect shells on the Long Deck." },
  },
  tune = { load = 24, helped = 11 },
  change = { guns_allied = { text = "Your guns shoot at every gun you have seen. Knock out all three of the Orks' before they do that to yours.", wins = false }, guns_axis = { wins = { "", "Your guns are gone, and the Orks have the rest of them." } } },
  people = {
    servitors = { unit = "combat_servitor", n = 4, at = { 0.05, 0.62 }, name = "Servitor Nine of Nine", group = "Magos Orrin's servitors", when = { flag = "orrin" } },
  },
  moments = {
    { on = "start", say = {
      { "quill", "The sights are a hundred years old, and somebody's eaten the manual. Just point it at the noise." },
      { "marrec", "They can't hit what they haven't seen, and neither can you. Somebody has to go and look." },
    } },
    { on = "start", when = { flag = "orrin" }, say = { "Magos Orrin", "I am sending four servitors. They will load whatever you wish. You will not ask me about the ore. That is the whole of our conversation.", "over the vox" } },
    { on = { "minute", 2 }, say = { "holt", "That last shell came out sideways. I've asked the crew to stand on the other side." } },
    { id = "won", on = { "done", "guns_allied" }, run = function(m)
      local spots = {}
      m.close(m.task("look_allied"), "done")
      for i = 1, 3 do
        local t = m.thing("gun_allied" .. i)
        if not t.gone then spots[#spots + 1] = { x = t.x, y = t.y + 40, name = "Load the gun" } end
      end
      m.add("work", { id = "load", spots = spots, seconds = S.facts().flags.orrin and m.tune.helped or m.tune.load, r = 100,
        text = { S.facts().flags.orrin and "Load your guns onto the barge. Orrin's servitors are quick at it, but somebody has to stay at each gun." or "Load your guns onto the barge. Somebody has to stay at each gun for a good while.", false },
        wins = { "Eight of the guns are on the barge.", "" } })
      m.troops("axis", floor(m.size * 0.3), nil, W.now() + 4)
      m.troops("axis", floor(m.size * 0.2), m.flank("allied", "south", 0.4, 0.5), W.now() + 30)
    end, say = {
      { "marrec", "That's theirs quiet. Now get ours on the barge, before they walk over here to complain." },
      { "pell", "They're walking over, Captain. Quite a lot of them." },
    } },
    { on = { "got", "load", 1 }, say = { "quill", "One on board. It's still warm. I burnt my sandwich on it. No, it was meant to." } },
  },
  draw = function(m)
    local x, y = m.along("allied", -0.02), QM.Camera.height() * 0.62
    box(x, y, 190, 330, 0.29, 0.31, 0.3)
    for i = -3, 3 do paint(0.19, 0.2, 0.2) g.rectangle("fill", x - 90, y + i * 46 - 2, 180, 4) end
    for i = 1, m.task("load") and m.task("load").got or 0 do box(x, y - 160 + i * 80, 120, 16, 0.2, 0.23, 0.17) end
  end,
}

-- Pell's Frequency. He keeps it talking, and it comes to see who it's talking to. --------------------------------------------------------------
local GENERATORS = { "first", "second", "third" }
local TALK = {
  { 0.6, { "The call", "Please, is anybody there?" }, { "pell", "Yes. I'm here. What's your name?" } },
  { 1.8, { "The call", "My name is. My name is. What's your name?", "in a child's voice" }, { "pell", "I asked first. What did you have for breakfast?" } },
  { 3, { "The call", "Corin. It might snow. Corin, come to the door, it's cold out here.", "in his mother's voice" }, { "pell", "She'd never have let me go out without a scarf. Try again." } },
  { 5.6, { "The call", "What are you? You are loud. You are loud like us.", "in no voice at all" }, { "pell", "That's not one it has copied. That's it. That's the thing itself." } },
}
local pells_frequency = {
  told = {
    brief = { "marrec", "The call stops while somebody is talking to it. So Pell wants to talk to it. He says that it knows his name already, so he may as well introduce himself. He needs the mast, two of three generators, and nobody standing on him. I've run out of reasons to say no." },
    win = { "marrec", "The frequency is quiet. I've never heard anything as loud as that. The stones were hanging in the air round him for the last two minutes, and he didn't notice. All of us did. Nobody has said the word yet." },
    loss = { "marrec", "Pell is alive. But it kept him talking for longer than he kept it, and people talk about their friends. It has everybody's name now. Mine too. It says it quite well." },
  },
  own = true,
  strength = { 0.9, 1.1 },
  tune = { caller = 4 },
  deal = {
    allied = { { 0.45, from = "second" }, { 0.3, from = "third" }, { 0.25, from = "first" } },
    axis = { { 0.25 }, { 0.25, at = 1.6, from = { "north", 0.93, 1 } }, { 0.25, at = 3.4, from = { "south", 0.93, 1 } }, { 0.25, at = 5.4 } },
  },
  zones = {
    { id = "first", name = "Generator 1", at = "first", owner = "allied", take = 10 }, { id = "second", name = "Generator 2", at = "second", owner = "allied", take = 10 },
    { id = "third", name = "Generator 3", at = "third", owner = "allied", take = 10 },
  },
  people = {
    pell = { unit = "pell", instead = "vox_operator", at = { 0.42, 0.3 }, group = "Pell, at the mast", ally = true, hold = true },
    caller = { unit = "caller", side = "axis", at = { 0.97, 0.26 }, name = "The Caller", group = "The Caller", wait = true },
  },
  tasks = {
    { "hold", id = "power", zones = GENERATORS, need = 2, grace = 40, minutes = 8, text = "Keep two of the three generators running while Pell talks to the swarm.",
      wins = "The frequency is clear.", loses = "The mast has no power, and the swarm has done most of the talking." },
    { "survive", id = "pell", who = { "pell" }, least = 1, text = "Keep whoever is at the transmitter on his feet.", loses = "Nobody is talking to the swarm any more." },
  },
  moments = {
    { on = "start", say = {
      { "pell", "Is it on? It's on. Right. I've written some questions down." },
      { "marrec", "You can stop whenever you like. You know that." },
      { "pell", "No, ma'am. That's just what I can't do." },
    } },
    { on = { "minute", TALK[1][1] }, say = { TALK[1][2], TALK[1][3] } }, { on = { "minute", TALK[2][1] }, say = { TALK[2][2], TALK[2][3] } },
    { on = { "minute", TALK[3][1] }, say = { TALK[3][2], TALK[3][3] } }, { on = { "minute", TALK[4][1] }, say = { TALK[4][2], TALK[4][3] } },
    { id = "caller", on = function(m) return W.now() >= m.minutes(m.tune.caller) end, enter = "caller", add = {
      "kill", id = "caller", who = { "caller" }, name = "The Caller", text = "The Caller has come to see who it's talking to. Kill it if you can, and keep it away from the mast.",
    }, say = {
      { "pell", "It's stopped asking where I am." },
      { "holt", "Then it knows. All eyes on the mast!" },
    } },
    { on = { "done", "caller" }, count = { "commander", "dead" }, say = { { "holt", "It's dead. It asked me to help it, in my sister's voice, and I shot it again." }, { "pell", "There are others that talk. But that was the one that listened." } } },
    { id = "stones", on = function(m) return m.task("power").got >= m.task("power").seconds * 0.7 end, run = function(m) m.own.stones = true end, say = {
      { "quill", "Captain, the gravel. Look at the gravel. It's going up." },
      { "marrec", "I can see it. Nobody say anything. Let him finish." },
    } },
    { on = { "left", "power", 25 }, when = { flag = "renn_shot" }, say = { "holt", "I know what that is, and I know what I have to do about it. I did it once this month already." } },
    { on = { "left", "power", 25 }, when = { no_flag = "renn_shot" }, say = { "holt", "There's a lot of wind up here today. That's what I saw. Wind." } },
  },
  setup = function(m)
    m.count("commander", "escaped")
    local own, s = m.own, S.who("pell")
    local x, y = S.spot(m, { 0.42, 0.3 }, 70)
    own.mast = { x = x, y = y }
    if not s then return end
    -- He may have come with the player's own people. Here he sits at the mast.
    G.leave(s)
    local group = G.make("allied", "solo", s, { s })
    group.name, group.third = s.name .. ", at the mast", true
    s.maxHealth, s.health = s.maxHealth * 4, s.health * 4          -- the mast's sandbags
    G.fire(group, "hold")
    s.x, s.y, s.targetx, s.targety = x + 46, y + 40, x + 46, y + 40
    G.send(s, s.x, s.y)
  end,
  tick = function()
    local s = S.who("pell")
    local group = s and G.of(s)
    if group then group.still = W.now() + 2 end
  end,
  goals = function(m, side, goal)
    local s, it = S.who("pell"), S.who("caller")
    if side == "axis" and s and it then goal({ id = "caller:pell", x = s.x, y = s.y, r = 60, act = "kill", target = s.id, weight = 8, who = { it.id } }) end
  end,
  draw = function(m)
    for i, id in ipairs(GENERATORS) do
      local z = m.zone(id)
      local on = z.owner == "allied"
      box(z.x, z.y, 104, 66, 0.4, 0.37, 0.28)
      for k = -1, 1 do paint(0.16, 0.16, 0.15) g.circle("fill", z.x + k * 30, z.y, 13 + (on and sin(W.now() * 9 + i + k) or 0)) end
      if on then K.glow(z.x, z.y, 150, 0.5, 0.8, 1) end
    end
    local p = m.own.mast
    box(p.x, p.y, 70, 70, 0.34, 0.35, 0.33)
    for i = 1, 3 do paint(0.58, 0.59, 0.56) g.rectangle("line", p.x - 9 * i, p.y - 9 * i, 18 * i, 18 * i) end
    for k = 0, 2 do local r = (W.now() * 70 + k * 100) % 300 paint(0.55, 0.85, 1, 0.4 * (1 - r / 300)) g.circle("line", p.x, p.y, r) end
    if not m.own.stones then return end
    for i = 0, 17 do
      local a, far = i * 2.4 + W.now() * 0.35, 60 + i * 7
      local x, y = p.x + 46 + cos(a) * far, p.y + 40 + sin(a) * far * 0.7
      paint(0, 0, 0, 0.3)
      g.ellipse("fill", x, y + 26, 6, 3)
      paint(0.55, 0.53, 0.5)
      g.circle("fill", x, y + sin(W.now() * 2 + i) * 6, 4 + i % 3 * 2, 6)
    end
  end,
}

-- Holt's Company. Thousands sing, and while they do, whatever leads the broods can't be heard. ----------------------------------------------------
local holts_company = {
  told = {
    brief = { "marrec", "The last pilgrim ships need one more day. There are thousands of people in the basilica, singing, and the swarm goes stupid when they do. A few soldiers could hold the steps for that long. Holt has offered. He had already packed. I noticed that he hadn't packed much." },
    win = { "marrec", "Three thousand pilgrims are on their way, and we've won a day. The last message from the basilica was Holt. He said that they'd got to the second verse, and that he didn't know the words, but he was singing." },
    loss = { "marrec", "Half of them got away. The doors held for longer than anybody had asked them to. Nobody saw him fall. The pilgrims say that they could still hear him, for a good while, when the singing had stopped." },
  },
  own = true,
  strength = { 0.75, 1.3 },
  tune = { hymn = 34, lasts = 9, silence = 4 },
  deal = {
    allied = { { 0.8, from = "second" }, { 0.2, from = "first" } },
    axis = { { 0.25 }, { 0.2, at = 1.4, from = { "north", 0.94, 1 } }, { 0.2, at = 2.8, from = { "south", 0.94, 1 } }, { 0.2, at = 4.4 }, { 0.15, at = 6.2, from = { "north", 0.94, 1 } } },
  },
  zones = { { id = "position", name = "The basilica", at = "second", owner = "allied", take = 15 } },
  people = {
    holt = { unit = "holt", instead = "commissar", at = { 0.52, 0.52 }, group = "Commissar Holt" },
    priest = { unit = "ministorum_priest", at = { 0.46, 0.44 }, name = "Mother Cantor Ede", group = "The cantor", ally = true },
  },
  tasks = {
    { "hold", id = "order", zones = { "position" }, grace = 40, minutes = 8.5, text = "Hold the basilica until the last pilgrim ships are away. While the people inside are singing, the swarm's leaders lose their broods again and again.",
      wins = "The last pilgrim ships are away.", loses = "The basilica has fallen, and only half of the pilgrims are away." },
  },
  moments = {
    { on = "start", say = {
      { "holt", "I've asked for one section. I didn't give an order, because I wanted to see who would stand up. You all did, so we drew lots." },
      { "Mother Cantor Ede", "We'll begin with the Long Litany, Commissar. It has a hundred and forty verses. Will that be enough?" },
      { "holt", "Begin with a slow one." },
    } },
    { on = function(m) return m.own.hymn end, say = { "holt", "Look at them. The big one is shouting, and nobody's listening. Now! While they sing!" } },
    { id = "silence", on = function(m) return W.now() >= m.minutes(m.tune.silence) end, run = function(m)
      m.own.silent = true
      m.say("The singing has stopped")
      QM.Sounds.play("crateDestroyed", 0.8)
    end, add = { "work", id = "sing", spots = { { 0.44, 0.52, name = "The choir" } }, seconds = 8, open = true, r = 110, text = "The great window has fallen in, and the people inside have stopped singing. Somebody has to go in and get them started again." }, say = {
      { "Mother Cantor Ede", "They can't, Commissar. They're looking at the window. I've lost my place." },
      { "holt", "I don't sing. Somebody go in there who does." },
    } },
    { on = { "done", "sing" }, run = function(m) m.own.silent = nil end, say = {
      { "One of your soldiers", "Er. How does it go? The one about the lamp?" },
      { "Mother Cantor Ede", "Verse sixty-one! From the lamp! All of you, for this young man!" },
    } },
    { on = { "left", "order", 45 }, say = { "pell", "The last ship is asking for the time, Commissar. They want to put it in the log. Who held the door, and until when.", "over the vox" } },
  },
  setup = function(m)
    m.own.next = W.now() + 25
    m.count("left", false)
  end,
  tick = function(m)
    local own, z = m.own, m.zone("position")
    if own.silent or z.owner ~= "allied" or W.now() < own.next then return end
    own.next, own.hymn, own.sung = W.now() + m.tune.hymn, true, W.now() + m.tune.lasts
    local priest = S.who("priest") or A.all("allied")[1]
    -- As when Pell jams them: no leader is heard.
    W.state.jam = { side = "allied", till = own.sung, by = priest and priest.id }
  end,
  draw = function(m)
    local z, own = m.zone("position"), m.own
    local on = own.sung and W.now() < own.sung
    m.crowd(z.x - 210, z.y, 60)
    for i = 0, 6 do
      local lit = own.silent and 0.25 or 1
      box(z.x - 330 + i * 40, z.y - 130, 20, 44, (0.3 + i % 3 * 0.3) * lit, 0.35 * lit, (0.75 - i % 3 * 0.25) * lit)
    end
    if on then
      for k = 0, 3 do
        local r = (W.now() * 260 + k * 260) % 1040
        paint(1, 0.86, 0.45, 0.3 * (1 - r / 1040))
        g.setLineWidth(4)
        g.circle("line", z.x - 210, z.y, r)
        g.setLineWidth(1)
      end
    end
  end,
}

-- Gate Seven. They are calm, as long as nobody screams. ---------------------------------------------------------------------------------------------
local CARTS = { { -400, -210 }, { -170, 240 }, { 90, -250 }, { 300, 210 }, { 460, -120 } }
local gate_seven = {
  told = {
    brief = { "marrec", "There are twelve thousand people at Gate Seven, and they're calm, because I told them that there's room. Get them on board before anybody does the sum. There's something else. Baggage carts have been arriving that nobody remembers packing. Look in them. Quietly." },
    win = { "marrec", "Everybody we have room for is on board, and Gate Seven is shut. A boy asked me whether the ship is safe. I'd looked in every cart myself, so I could say yes." },
    loss = { "marrec", "It took one scream. Four thousand people, and most of them weren't touched by anything but each other. And one of the ships left with its holds unsearched." },
  },
  own = true,
  strength = { 0.75, 1 },
  tune = { board = 10.5, bursts = 2.8, every = 1.1, near = 520, scares = 0.15, calms = 3 },
  deal = {
    allied = { { 0.7, from = "landing" }, { 0.3, from = "second" } },
    axis = { { 0.3, at = 1 }, { 0.35, at = 3, from = { "north", 0.92, 1 } }, { 0.35, at = 5.5, from = { "south", 0.92, 1 } } },
  },
  zones = { { id = "gate", name = "Gate Seven", at = "landing", owner = "allied", take = 12 } },
  tasks = {
    { "hold", id = "gate", zones = { "gate" }, grace = 30, text = "Hold Gate Seven. People go on board while no enemy stands there.", loses = "You have lost Gate Seven, with people still waiting." },
    { "work", id = "panic", side = "axis", spots = {}, need = 100, seconds = 1, text = { false, "The crowd is calm. Every enemy near the gate frightens them, and soldiers beside them calm them down. At 100 they run." }, wins = { "", "There was a panic at Gate Seven." } },
  },
  moments = {
    { on = "start", say = {
      { "marrec", "One at a time, no pushing, and smile. If you can't smile, look bored. Bored is good." },
      { "toll", "I'll count them in. Nobody panics while they're being counted. It would spoil the number." },
    } },
    { on = "start", when = { flag = "crowd" }, say = { "pell", "The ones from the other worlds have come through here too, Captain. It's twice as many as we were told." } },
    { on = function(m) return m.own.found end, say = { { "quill", "Don't open that one. It's breathing. I've stolen a lot of luggage, and luggage doesn't breathe." }, { "holt", "Quietly. Quietly, and all at once." } } },
    { on = function(m) return m.own.burst end, say = { "toll", "Eyes on me, everybody! On me! Four hundred and six, four hundred and seven, what lovely shoes!" } },
    { id = "floor", on = { "minute", 5.5 }, run = function(m)
      local z = m.zone("gate")
      local x, y = m.free(z.x + 40, z.y + 60, 50)
      m.own.hole = { x = x, y = y }
      K.come(m, m.own.hole, { { "genestealer", 4 } })
    end, say = { { "pell", "Something's knocking. It isn't at the door, Captain. It's under it." } } },
    { on = function(m) return m.task("panic").got >= 60 end, say = { "marrec", "They're starting to look at each other. Get somebody in among them, now." } },
    { on = function(m) return m.own.aboard >= m.own.all * 0.6 end, say = { "A boy with a cat", "Is this ship safe? Did you look? Did you look in all the boxes?" } },
  },
  setup = function(m)
    local own, z, rng = m.own, m.zone("gate"), W.rng("story")
    z.r = 300
    own.all, own.aboard, own.panic, own.next = S.facts().flags.crowd and 36 or 24, 0, 0, W.now() + 20
    m.add("work", { id = "people", spots = {}, seconds = 1, need = own.all, text = { "Get everybody on board. The last of them only go when all the carts have been searched, and nothing that was in them is still alive.", false },
      wins = { "Everybody is on board, and Gate Seven is shut.", "" } })
    local spots = {}
    for i, d in ipairs(CARTS) do
      local x, y = m.free(z.x + d[1], z.y + d[2], 60)
      spots[i] = { x = x, y = y, name = "A baggage cart" }
    end
    m.add("work", { id = "carts", spots = spots, seconds = 5, text = { "Search the five baggage carts. Whatever is in them comes out by itself if you wait.", false } })
    -- Three of the five.
    own.bad, own.burst_at = { true, true, true }, {}
    table.insert(own.bad, rng(4), false)
    table.insert(own.bad, rng(5), false)
    for i = 1, 5 do own.burst_at[i] = m.minutes(m.tune.bursts + i * m.tune.every) end
  end,
  worked = function(m, t, i)
    if t.id ~= "carts" or not m.own.bad[i] then return end
    m.own.found, m.own.bad[i] = true, false
    K.come(m, t.spots[i], { { "genestealer", 3 } })
  end,
  tick = function(m, dt)
    local own, z, carts = m.own, m.zone("gate"), m.task("carts")
    for i, p in ipairs(carts.spots) do
      if own.bad[i] and W.now() >= own.burst_at[i] and K.come(m, p, { { "genestealer", 4 } }) then
        own.bad[i], own.burst, p.done, carts.got, own.panic = false, true, true, carts.got + 1, own.panic + 8
        m.say("Something has come out of the baggage")
      end
    end
    local foes, own_side = S.count(z, m.tune.near, "axis"), S.count(z, m.tune.near, "allied")
    own.panic = max(0, min(100, own.panic + (min(6, foes) * m.tune.scares - (foes == 0 and own_side >= 5 and m.tune.calms or 0)) * dt))
    m.task("panic").got = floor(own.panic)
    if foes > 0 or z.owner ~= "allied" or W.now() < own.next then return end
    local left = 0
    for _, s in ipairs(A.all("axis")) do if s.wh.unit == "genestealer" then left = left + 1 end end
    local clear = carts.state == "done" and left == 0
    if own.aboard >= own.all - 3 and not clear then return end
    own.next, own.aboard = W.now() + m.tune.board, own.aboard + 1
    m.task("people").got = own.aboard
  end,
  draw = function(m)
    local z, own = m.zone("gate"), m.own
    box(z.x - 40, z.y - 150, 300, 40, 0.36, 0.38, 0.4)
    paint(0.95, 0.8, 0.3)
    g.rectangle("fill", z.x - 90, z.y - 140, 100, 20)
    for i, p in ipairs(m.task("carts").spots) do
      if not p.done then
        local shakes = own.bad[i] and floor(W.now() * 1.3 + i) % 6 == 0 and sin(W.now() * 60) * 2 or 0
        box(p.x + shakes, p.y, 92, 52, 0.32, 0.27, 0.2)
        for k = 0, 3 do box(p.x + shakes - 30 + k * 20, p.y - 6 + k % 2 * 12, 22, 18, 0.3 + k * 0.1, 0.25, 0.3 - k * 0.05) end
      end
    end
    if own.hole then K.hole(own.hole.x, own.hole.y, 50) end
    -- They stand closer together the more they are afraid.
    m.crowd(z.x - 40, z.y - 40, (own.all - own.aboard) * 2)
    if own.panic > 0 then
      paint(0.05, 0.05, 0.05, 0.8)
      g.rectangle("fill", z.x - 142, z.y + 60, 204, 12)
      paint(1, 0.8 - own.panic / 140, 0.2)
      g.rectangle("fill", z.x - 140, z.y + 62, own.panic * 2, 8)
    end
  end,
}

-- Last Transmission. Two ends of one deck, and what everything before it has put there. --------------------------------------------------------------
local SHIPS, MAST = { 0.13, 0.5, r = 360 }, { 0.54, 0.5, r = 250 }
local TUNNELS = { { 0.24, 0.14 }, { 0.3, 0.86 }, { 0.36, 0.16 } }
local MONSTERS = { "carnifex", "screamer_killer", "haruspex", "exocrine" }
local function n_of(id) local l = S.left(id) return l and (l.n or 1) or 0 end
local function has(side, id) local l = S.left(id) return l ~= nil and l.side == side end
local function left(id, side) return function() return has(side or "axis", id) end end
-- Who says what, once both ends have been decided.
local function decided(m)
  local load, warning, own = m.task("load"), m.task("warning"), m.own
  if load.state == "open" or warning.state == "open" or own.last then return end
  own.last = true
  if load.state == "failed" and warning.state == "failed" then return m.over("axis", { "", "Neither the ships nor the warning got away." }) end
  if load.state == "failed" then return m.over("axis", { "", "The warning has gone out, but the ships are still at the docks." }) end
  if warning.state == "failed" then return m.over("axis", { "", "The ships are away, but nobody has heard the warning." }) end
  -- Somebody has to go on talking. Whoever is nearest does.
  local spot, best, least = warning.spots[1], nil, 1e9
  for _, s in ipairs(A.all("allied")) do
    local d = K.apart(s, spot)
    if not s.wh.uncounted and d < least then best, least = s, d end
  end
  if best then
    G.leave(best)
    local group = G.make("allied", "solo", best, { best })
    group.name, group.third, own.stays = best.name .. ", at the transmitter", true, best.id
    G.order(group, { x = spot.x, y = spot.y })
    m.count("stays", best.name)
  end
  -- Whoever is at the ships already doesn't count.
  local far = {}
  for _, s in ipairs(A.all("allied")) do if s.id ~= own.stays and not s.wh.uncounted and m.share_of("allied", s.x) > 0.25 then far[#far + 1] = s.id end end
  m.add("reach", { id = "home", who = #far > 2 and far or nil, place = "edge", leaves = true, need = max(1, floor(#far / 3)), name = "The last ship",
    text = { "Fight your way back to the last ship, at your own end of the deck. A third of those who are still far away have to get on board before it leaves." .. (best and " " .. best.name .. " stays at the transmitter." or ""), false },
    wins = { "The warning has been sent, and the last ship is away.", "" } })
  m.add("survive", { id = "leaves", seconds = m.minutes(3), least = 0, text = { "The last ship waits as long as it can.", false }, wins = { "The warning has been sent, and the last ship is away without you.", "" } })
  m.call("axis", "last", m.flank("allied", "north", 0.24, 0.34))
end
-- A mob of Orks from somewhere, on its way to one of the two ends.
local function mob(at, to, boss) return { unit = boss or "nob", side = "axis", origin = "goffs", with = { { "slugga_boy", 7 }, { "shoota_boy", 4 } }, at = at, goes = to, group = "Orks", scale = true, wait = true } end
local last_transmission = {
  told = {
    brief = { "marrec", "This is all of it. The ships are at one end of the Long Deck, and the transmitter is at the other. The moment we start loading, everything will come. Hold both ends. When it's done, somebody has to stay at the transmitter and keep it talking. Don't look at me like that. We'll see who's nearest." },
    win = { "marrec", "Everybody's aboard. I've got the list here. I'm going to read it out, all of it, and it's going to take the whole night. And if anybody hears a call for help on the way, we'll ask them what they had for breakfast." },
    loss = { "marrec", "This is Captain Marrec, on the Long Deck. If you can hear this, then somebody has kept a set switched on. Thank you. Ask questions first. Please, ask questions first." },
  },
  own = true,
  strength = { 0.9, 1.15 },
  tune = { ship = 2, monsters = 8, dig = 80, guns = 55, lies = 80, shot = 0.25 },
  deal = {
    allied = { { 0.45, from = { "road", 0.44, 0.52 } }, { 0.35, from = { "road", 0.06, 0.14 } }, { 0.2, from = { "road", 0.28, 0.34 } } },
    axis = { { 0.25 }, { 0.2, at = 1.6, from = { "north", 0.72, 0.8 } }, { 0.2, at = 3.4, from = { "south", 0.3, 0.38 } }, { 0.2, at = 5.4 }, { 0.15, call = "last" } },
  },
  zones = { { id = "ships", name = "The ships", at = SHIPS, owner = "allied", take = 15 }, { id = "mast", name = "The transmitter", at = MAST, owner = "allied", take = 15 } },
  people = {
    toll = { unit = "toll", instead = "field_medic", at = { 0.12, 0.6 }, group = "Sister Aune", when = left("toll", "allied") },
    okoro = { unit = "okoro", instead = "sergeant", at = { 0.42, 0.4 }, with = { { "cadian", 8 } }, group = "Okoro's section", when = left("okoro_there", "allied") },
    guns = { unit = "heavy_bolter", n = 2, at = { 0.55, 0.38 }, group = "The guns that point inwards", when = left("barricades", "allied") },
    orks_1 = mob({ 0.96, 0.2 }, { 0.58, 0.4 }), orks_2 = mob({ 0.96, 0.8 }, { 0.58, 0.6 }), orks_more = mob({ 0.96, 0.5 }, { 0.6, 0.5 }, "meganob"),
    orks_hole = mob({ 0.3, 0.1 }, { 0.16, 0.42 }), orks_hulk = mob({ 0.22, 0.9 }, { 0.14, 0.6 }, "meganob"),
  },
  moments = {
    { on = "start", say = {
      { "marrec", "Ships behind you, transmitter in front. Whatever wants one of them has to go past us." },
      { "pell", "The warning's running. Somebody has to stay with it, or it stops." },
    } },
    { on = "start", when = left("papers", "allied"), say = { "quill", "Sahansun's papers worked. The Navy saluted, and I've already filled half of the first ship." } },
    { on = "start", when = left("barricades", "allied"), say = { "holt", "Barricades, and two guns that point the right way. Somebody on Gant's Furnace had a good day once." } },
    { on = "start", when = left("no_cover"), say = { "holt", "There isn't a crate on this deck to stand behind. Then stand behind me." } },
    { on = { "minute", 1.2 }, when = left("trucks", "allied"), say = { "The reeve", "Forty trucks from Harrow, Captain, and my mother is driving the first one. Mind your feet." } },
    { on = { "minute", 1.2 }, when = left("militia", "allied"), say = { "The reeve", "Sixty from Harrow Town. We held a bridge once. This is only a wide one." } },
    { on = { "minute", 1 }, when = left("caller"), say = { "The call", "All sections, this is Captain Marrec. Leave the transmitter. Leave it. Leave it.", "in Marrec's voice" } },
    { on = { "minute", 1.4 }, when = left("caller"), say = { "marrec", "That isn't me. If it sounds like me and it doesn't make a joke, it isn't me!" } },
    { on = { "minute", 2.4 }, enter = { "orks_1" }, say = { "An Ork boss", "DERE'S DA WAY OUT, LADZ! AN' LOOK, DERE'S A FIGHT IN IT!" } },
    { on = { "minute", 3.6 }, when = left("hole"), enter = "orks_hole", say = { "quill", "They're coming through the hole in the dry dock. Nobody ever found a door that big." } },
    { on = { "minute", 4.4 }, when = function() return has("allied", "gate") or has("allied", "okoro") end, run = function(m)
      B.reinforce("allied", { { unit = "cadian", n = 9, leader = "sergeant" }, { unit = "cadian", n = 9, leader = "sergeant" } })
      m.own.reserves = true
    end, say = { "okoro", "The prison ships are in. It turns out that a gate which nobody thinks of is the best one there is." } },
    { on = { "minute", 4.8 }, when = left("hulk"), enter = "orks_hulk", say = { "pell", "It's the hulk. It's right outside. I can see Orks at the windows, Captain, and they're waving." } },
    { on = { "minute", 5.6 }, when = left("more_orks"), enter = "orks_more", say = { "An Ork boss", "WE GOT DA SHOUTA WORKIN'! EVERYBODY'S COMIN'!" } },
    { on = { "minute", 6.5 }, enter = "orks_2" },
    { on = function(m) return m.own.monster == 1 end, say = { "holt", "That's what it made out of the harvest. We've been feeding that for three months." } },
    { on = { "got", "load", 1 }, say = { "toll", "The first ship is away. I counted them in. I'm not going to say the number yet, it's bad luck." } },
    { id = "stow", on = { "got", "load", 1 }, when = left("stowaways"), run = function(m)
      local z = m.zone("ships")
      K.come(m, { x = z.x - 120, y = z.y + 140 }, { { "genestealer", 5 } })
      m.own.stow = W.now() + m.minutes(1.8)
    end, add = { "work", id = "clear", spots = { { 0.11, 0.62, name = "The ship from Gate Seven" } }, seconds = 12, text = "Something came on board at Gate Seven. Clear that ship before it leaves, or nobody on it will arrive." }, say = {
      { "toll", "There's no noise from the third hold. There were eight hundred people in there, and there's no noise." },
    } },
    { on = { "failed", "clear" }, say = { "toll", "It's gone. It left on time. I'm taking ten thousand off the list, and I'd like nobody to talk to me for a moment." } },
    { on = { "minute", 2 }, when = left("navy"), say = { "pell", "The Navy is shooting at our ships! They think that we're the ones who are infected. They won't stop until they've heard the warning." } },
    { on = function(m) return m.task("warning").spots[1].got and m.task("warning").spots[1].got > m.task("warning").seconds * 0.5 end, when = function(f) return f.totals.proof and f.totals.proof >= 3 end, say = {
      { "A freighter's captain", "This is the Hopeful Second. We hear you. We were on our way to that call. We've got children on board. We're turning round.", "over the vox" },
    } },
    { on = function(m) return m.task("warning").spots[1].got and m.task("warning").spots[1].got > m.task("warning").seconds * 0.5 end, when = function(f) return (f.totals.proof or 0) < 3 end, say = {
      { "A freighter's captain", "Says who? You've no papers and no proof, and there are people asking for help out here. We're going to look.", "over the vox" },
    } },
    { on = { "failed", "load" }, say = { "marrec", "We've lost the ships. Then the warning has to get out. Everybody to the transmitter!" } },
    { on = { "failed", "warning" }, say = { "marrec", "The transmitter's gone. Then get these people out. Everybody back to the ships!" } },
    { on = { "done", "warning" }, when = { flag = "tesk" }, say = { "Mira Tesk", "Ask it something it can't have heard. I've put that at the end, twice. They can keep answering. That's the point of it." } },
    { on = { "done", "warning" }, say = { "pell", "It's out. They've all got it. If we stop talking now, the call starts again, and the ships are still in range." } },
    { on = { "done", "load" }, say = { "toll", "That's everybody. Now I'll say the number. No. I'll say it when you're on board as well." } },
    { id = "stays", on = function(m) return m.own.stays end, say = {
      { "Whoever is at the transmitter", "Go on, Captain. It's just asked me what my name is. I'm going to spell it, very slowly." },
      { "marrec", "Everybody else, back to the ship. That's an order, and it's the last one." },
    } },
  },
  setup = function(m)
    local own, f = m.own, S.facts()
    local more = f.more or { ships = 3, each = 10000, people = 20000, minutes = 6, food = 0 }
    local aboard = n_of("on_board")
    own.each, own.people = more.each, min(more.people, more.ships * more.each)
    own.away, own.progress, own.monster = min(aboard, own.people), has("allied", "papers") and 0.5 or 0, 0
    own.food, own.holes = min(m.tune.monsters, more.food), {}
    for i = 1, min(3, floor(n_of("tunnels"))) do
      local x, y = S.spot(m, TUNNELS[i], 60)
      own.holes[i] = { x = x, y = y, next = m.minutes(1 + i * 0.7) }
    end
    m.count("away", own.away)
    m.count("loaded", false)
    m.count("warned", false)
    m.add("work", { id = "load", spots = {}, seconds = 1, need = max(1, ceil((own.people - own.away) / own.each)),
      text = { ("Keep the enemy away from the ships. Two are loaded at a time, and there are %d people to get on board."):format(own.people - own.away), false } })
    local z = m.zone("mast")
    m.add("work", { id = "warning", spots = { { x = z.x, y = z.y + 70, name = "The transmitter" } }, seconds = m.minutes(more.minutes), open = true, r = 130,
      text = { ("Send the warning. Somebody has to stay at the transmitter. It takes %g minutes."):format(floor(m.minutes(more.minutes) / 6 + 0.5) / 10), false } })
    m.add("hold", { id = "hold_ships", zones = { "ships" }, grace = 50, text = { false, false } })
    m.add("hold", { id = "hold_mast", zones = { "mast" }, grace = 50, text = { false, false } })
    if has("allied", "barricades") then
      for i = -3, 3 do if i ~= 0 then
        local x, y = m.free(z.x + 260, z.y + i * 105, 20)
        QM.Map.place("prop", x, y, { image = "brestWall", size = 8, cover = { shape = "box", value = 60, width = 130, length = 100 } })
      end end
    end
    -- Some of them stand at the ships, and the others come when there's room.
    local n = floor(n_of("militia"))
    if n > 0 then
      local _, group = m.put("allied", { { "conscript", min(20, n) } }, S.spot(m, { 0.2, 0.36 }))
      group.name = "Harrow Town's militia"
      for _ = 1, floor((n - 20) / 20) do B.reinforce("allied", { { unit = "conscript", n = 20, at = m.minutes(2) } }) end
    end
  end,
  done = function(m, t)
    if t.id == "load" then m.count("loaded", true) elseif t.id == "warning" then m.count("warned", true) end
    if t.id == "load" or t.id == "warning" then decided(m) end
  end,
  failed = function(m, t)
    if t.id == "hold_ships" and m.task("load").state == "open" then m.close(m.task("load"), "failed")
    elseif t.id == "hold_mast" and m.task("warning").state == "open" then m.close(m.task("warning"), "failed")
    elseif t.id == "load" or t.id == "warning" then decided(m) end
  end,
  gone = function(m, side)
    if side == "axis" then return false end
    if m.own.stays then return "allied", { "The warning has been sent, and the last ship is away without you.", "" } end
    if m.task("load").state == "done" then return "axis", { "", "The ships are away, but nobody has heard the warning." } end
    if m.task("warning").state == "done" then return "axis", { "", "The warning has gone out, but the ships are still at the docks." } end
    return "axis", { "", "Neither the ships nor the warning got away." }
  end,
  tick = function(m, dt)
    local own, z, load, now = m.own, m.zone("ships"), m.task("load"), W.now()
    -- The ships, two at a time.
    if load.state == "open" and z.owner == "allied" and not z.contested then
      local fast = has("allied", "trucks") and 1.5 or 1
      own.progress = own.progress + dt * fast * min(2, load.need - load.got) / m.minutes(m.tune.ship)
      if own.progress >= load.got + 1 then
        load.got = load.got + 1
        local full = min(own.each, own.people - own.away)
        local hit = has("axis", "navy") and m.task("warning").state ~= "done"
        own.away = own.away + floor(full * (hit and 1 - m.tune.shot or 1))
        own.people = own.people - (hit and ceil(full * m.tune.shot) or 0)
        m.count("away", own.away)
        m.say(hit and "A ship is away, and the Navy has hit it" or "A ship is away")
      end
    end
    local clear = m.task("clear")
    if clear and clear.state == "open" and now >= own.stow then
      own.away = max(0, own.away - own.each)
      m.count("away", own.away)
      m.close(clear, "failed")
    end
    -- What the swarm has eaten, one after another. There's no end to the rest of it either.
    if own.monster < own.food and now >= m.minutes(1.8 + own.monster * 0.9) and B.room("axis") > 0 then
      own.monster = own.monster + 1
      local x, y = S.spot(m, { 0.95, 0.2 + own.monster * 0.37 % 0.6 }, 80)
      m.park("axis", MONSTERS[(own.monster - 1) % #MONSTERS + 1], x, y)
    end
    if m.waiting("axis") - m.waiting("axis", "last") == 0 and m.fit("axis") < m.size / 25 and not own.stays then m.troops("axis", floor(m.size * 0.3)) end
    for i, h in ipairs(own.holes) do
      if now >= h.next then
        h.next = now + m.tune.dig
        K.come(m, { x = h.x + 60, y = h.y }, i % 2 == 0 and { { "warrior_melee", 1 }, { "hormagaunt", 6 } } or { { "termagant", 7 } })
      end
    end
    local rng, kit = W.rng("story"), W.cards.kit
    if has("axis", "their_guns") and now >= (own.shells or 45) then
      own.shells = now + m.tune.guns
      local at = m.zone(rng(2) == 1 and "ships" or "mast")
      local x, y = at.x + rng(500) - 250, at.y + rng(500) - 250
      kit.mark("axis", "basilisk", x, y, 5, { r = 180 })
      for i = 1, 4 do kit.drop("axis", 5 + i * 0.6, "card_basilisk", x + rng(300) - 150, y + rng(300) - 150) end
    end
    if has("axis", "caller") and now >= (own.lie or 70) then
      own.lie = now + m.tune.lies
      local list = {}
      for _, group in ipairs(G.all("allied")) do if group.kind ~= "vehicle" and not group.third and group.leader then list[#list + 1] = group end end
      local group = list[1] and list[rng(#list)]
      local s = group and A.by_id(group.leader)
      if s then
        local x, y = S.spot(m, { 0.34, rng(2) == 1 and 0.16 or 0.84 })
        if W.campaign_battle.false_order("axis", x, y, 1) > 0 then S.say("The call", s.name .. ", you're needed at the hatch. Bring everybody. It's an order.", "in Marrec's voice") end
      end
    end
  end,
  goals = function(m, side, goal)
    if side ~= "axis" or not m.own.stays then return end
    local s = A.by_id(m.own.stays)
    if s and A.fit(s) then goal({ id = "talker", x = s.x, y = s.y, r = 250, act = "kill", target = s.id, weight = 2 }) end
  end,
  draw = function(m)
    local z, p, load, own = m.zone("ships"), m.zone("mast"), m.task("load"), m.own
    for _, h in ipairs(own.holes) do K.hole(h.x, h.y, 54) end
    -- The two that are being loaded, each as full as it is.
    for i = 0, min(1, load.need - load.got - 1) do
      local y = z.y - 215 + i * 430
      local share = max(0, min(1, (own.progress - load.got) / min(2, max(1, load.need - load.got))))
      paint(0.07, 0.07, 0.08)
      g.polygon("fill", z.x - 270, y - 62, z.x + 180, y - 68, z.x + 262, y, z.x + 180, y + 68, z.x - 270, y + 62)
      paint(0.33, 0.35, 0.36)
      g.polygon("fill", z.x - 264, y - 56, z.x + 177, y - 62, z.x + 252, y, z.x + 177, y + 62, z.x - 264, y + 56)
      for k = 0, 7 do box(z.x - 220 + k * 50, y, 30, 40, k / 8 < share and 0.95 or 0.16, k / 8 < share and 0.8 or 0.17, k / 8 < share and 0.4 or 0.19) end
      paint(1, 0.6, 0.25, 0.35 + 0.25 * sin(W.now() * 8 + i))
      g.circle("fill", z.x - 272, y - 26, 14)
      g.circle("fill", z.x - 272, y + 26, 14)
    end
    if load.state == "open" then m.crowd(z.x + 30, z.y, min(70, 14 * (load.need - load.got))) end
    box(p.x, p.y, 84, 84, 0.3, 0.32, 0.33)
    for i = 1, 4 do paint(0.6, 0.62, 0.6) g.rectangle("line", p.x - 9 * i, p.y - 9 * i, 18 * i, 18 * i) end
    if m.task("warning").state ~= "failed" and (m.task("warning").spots[1].busy or own.stays) then
      for k = 0, 3 do local r = (W.now() * 150 + k * 150) % 600 paint(0.55, 0.9, 1, 0.45 * (1 - r / 600)) g.circle("line", p.x, p.y, r) end
    end
  end,
  buttons = { {
    id = "barrage", label = "All eight guns", target = { kind = "spot", radius = 300 }, text = "The eight siege guns from the Proving Ground fire once, all of them at the same place. It takes them six seconds.",
    shown = function(m) return has("allied", "barrage") and not m.own.fired end,
    press = function(m, at)
      m.own.fired = true
      local rng, kit = W.rng("story"), W.cards.kit
      kit.mark("allied", "basilisk", at.x, at.y, 6, { r = 300, after = 5 })
      kit.hear("farShot", at.x, at.y)
      for i = 1, 2 * floor(n_of("barrage")) do kit.drop("allied", 6 + i * 0.3, "card_basilisk", at.x + rng(500) - 250, at.y + rng(500) - 250) end
    end,
  } },
}

return {
  homecoming = homecoming, every_working_gun = every_working_gun, pells_frequency = pells_frequency, holts_company = holts_company, gate_seven = gate_seven,
  last_transmission = last_transmission,
}
