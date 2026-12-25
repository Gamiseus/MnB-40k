-- How a written story runs through a campaign: which of its battles are open, what they change, the split, and the last one.
--
-- The battles themselves are in data/stories.lua, and what they do in lua/stories/<story>.lua.
-- Without them there are no story campaigns, and everything else works. A story's file returns
--   not_rivals = { commanders who don't turn up by chance }, safe = { character who can't be lost = true },
--   holds = { sites that are yours at the start }, start = an effect,
--   branches = { id = effect },        what choosing a side of the split does
--   operations = { id = {
--     enemy = "army",                  whom you meet there. Otherwise whoever holds the site
--     versus = { army, origin },       somebody of your own kind, who isn't one of the two enemies
--     when = needs or f(c, C),         until this is true it doesn't appear. missed = true: it can stay away for good
--     why = f(c, C),                   another first line than the design's, when the war has changed it
--     conditions = { ids }, mods = f(c, C) giving mods for this battle
--     win, loss = effects,
--     choice = { { id, name, text, win, loss, when, branch }, ... }, before = true: it is made before the battle
--     both = effect                    whatever the outcome
--   } },
--   operations[id].map = a map          in place of the one the site has
--   operations[id].facts = f(c, C)     what its battle has to know besides C.story_facts: the `more` in it
--   last(c, C, line)                   writes the last battle's lines: line(side, text, why, n, id)
--   ending(c, result, won)             the id of one of the three
--   epilogue(c, C, ending, result)     how it is told, in place of the design's text. nil: the design's
local W = MnB40k

local OPENS_BY = 0.6                       -- by this part of an act all of its battles have been offered

return function(C)
  local function needs(c, test)
    if type(test) == "function" then return test(c, C) end
    return C.meets(c, test)
  end
  --- The story battles of an act that are on your side of the split, in order.
  function C.act_operations(c, act)
    local out, story = {}, C.told(c)
    for _, op in ipairs(story and not c.after and story.list or {}) do
      if op.act == act and (not op.branch or op.branch == c.branch) then out[#out + 1] = op end
    end
    return out
  end
  local function fixed(c, which)
    for _, op in ipairs(C.act_operations(c, c.act)) do if op.fixed == which and not c.done[op.id] then return op end end
  end
  --- Whether the act still has a battle that has to be fought before the next one begins.
  function C.act_open(c) return fixed(c, "last") ~= nil or fixed(c, "first") ~= nil end

  local function open_ones(c)
    local list, length = {}, C.act_length(c) or 1
    local ops = C.act_operations(c, c.act)
    local free = {}
    for _, op in ipairs(ops) do if not op.fixed then free[#free + 1] = op end end
    for i, op in ipairs(free) do
      -- One after another, so that the act has something new to offer for most of its turns.
      local from = 1 + (i - 1) * length * OPENS_BY / #free
      if not c.done[op.id] and c.act_turn >= from and needs(c, op.when) then list[#list + 1] = op end
    end
    return list
  end

  -- What a win brings, without giving away what happens: a sentence for each total that it raises and for each that it lowers.
  local BRINGS = {
    people = { "You bring people to the docks." }, ships = { "You get closer to having enough ships." }, proof = { "You learn more about the distress call." },
    standing = { "Command trusts you more.", "Command trusts you less." }, the_swarms_food = { "The swarm finds more to eat.", "The swarm finds less to eat." },
    mobs = { "Another mob joins you." }, bitz = { "You get parts for the big machine." }, noise = { "The camp gets louder." }, respect = { "The other bosses think more of you.", "The other bosses think less of you." },
    biomatter = { "The swarm eats well." }, alarm = { "The Imperium learns more about you.", "The Imperium loses track of you." }, voice = { "The swarm learns something new." },
    ways_on_board = { "You find a way into the docks." },
  }
  -- And one for what it brings beside them.
  local GIVES = { { "join", "Somebody joins you." }, { "unlock", "New kinds of troops can join you." }, { "money", "It pays well." }, { "kit", "You get a piece of equipment." }, { "sites", "It changes who holds what on the map." },
    { "later", "It makes a later battle easier." }, { "last", "It helps you in the last battle." } }
  local MOST_BRINGS = 3
  local function about(c, op)
    local seen, list, gives = {}, {}, {}
    -- both: it happens after a defeat as well, so it is no reward.
    local function look(e, both)
      for id, n in pairs(e and e.totals or {}) do seen[id] = seen[id] or (type(n) == "number" and n < 0 and 2 or 1) end
      if e and e.per then look(e.per.on) end
      for _, g in ipairs(GIVES) do if e and not both and e[g[1]] and (g[1] ~= "money" or e.money > 0) then gives[g[1]] = true end end
      if e and e.mob then seen.mobs = 1 end
    end
    look(op.win)
    look(op.both, true)
    for _, x in ipairs(op.choice or {}) do look(x.win) look(x.both, true) end
    for _, t in ipairs(C.totals(c)) do 
      local text = seen[t.id] and #list < MOST_BRINGS and BRINGS[t.id] and BRINGS[t.id][seen[t.id]]
      if text then list[#list + 1] = text end
    end
    for _, g in ipairs(GIVES) do if gives[g[1]] and #list < 2 then list[#list + 1] = g[2] end end
    if #list == 0 then return "The story goes on, and later battles are easier for it." end
    return table.concat(list, " ")
  end

  local function offer_for(c, op, must)
    local side
    for _, enemy in ipairs(C.enemies(c)) do if c.sides[enemy].army == op.enemy then side = enemy end end
    local owner = C.owner(c, op.site)
    side = side or (owner and owner ~= "you" and owner) or C.strongest(c)
    local o = { kind = "story", type = op.battle, site = op.site, op = op.id, against = not op.versus and side or nil, must = must }
    if op.versus then o.kin, o.versus = true, C.copy(op.versus) end
    if op.map and (QM == nil or QM.Maps.find(W.id(op.map))) then o.map = op.map end
    o.name, o.why, o.text = op.name, op.why and op.why(c, C) or op.cause, op.text
    if o.why == nil then o.why = op.cause end
    o.gain = about(c, op)
    o.leave = op.fixed and "You can't. The story only goes on once this battle has been fought." or "It waits for you until the act ends. If you haven't fought it by then, it does half the harm of a defeat."
    local plan = C.attack_on(c, op.site)
    if plan and plan.side == o.against then o.commander = plan.commander end
    C.add_offer(c, o, op.conditions)
    for _, m in ipairs(op.mods and op.mods(c, C) or {}) do
      m.side = m.side or "allied"
      o.mods[#o.mods + 1] = m
    end
    if op.choice and op.before then o.choices = C.choices(c, o) end
    return o
  end

  --- The one battle that a turn begins or ends an act with, or the last of a custom campaign. true when there is one.
  function C.fixed_offer(c)
    if c.mode == "custom" then return C.final_offer(c) end
    local op = c.act_turn == 1 and fixed(c, "first") or C.act_ending(c) and (fixed(c, "first") or fixed(c, "last"))
    if not op then return false end
    offer_for(c, op, true)
    return true
  end
  --- Offers the open story battles until there are n of them. Gives how many there are.
  function C.story_offers(c, n)
    local have, there = 0, {}
    for _, o in ipairs(c.offers) do if o.op then have, there[o.op] = have + 1, true end end
    c.wanted_place, c.waiting = nil, 0
    if C.room(c) <= 0 and not c.after then return have end
    for _, op in ipairs(open_ones(c)) do
      local place = c.places[op.place]
      if place and place.lost then
        -- You have been driven out of there, and have to come back first.
        c.wanted_place = c.wanted_place or op.place
        c.waiting = c.waiting + 1
      elseif not there[op.id] then
        if have < n then
          offer_for(c, op)
          have = have + 1
        else c.waiting = c.waiting + 1 end
      end
    end
    return have
  end

  -- What they change. ---------------------------------------------------------------------------------------------------
  --- What a story's battle has to know about the campaign it's in, as plain data: spec.data.story. parts: who plays each character's
  --- part by now, by name. last: the lines of the last battle, when this is it.
  function C.story_facts(c, o)
    local op = C.told(c) and o.op and C.told(c).operations[o.op]
    if not op then return nil end
    local parts = {}
    for id, row in pairs(W.data("characters")) do
      local p = row.army == c.army and C.part(c, id)
      parts[id] = p and p.name or nil
    end
    return {
      flags = C.copy(c.flags), done = C.copy(c.done), chosen = C.copy(c.chosen or {}), branch = c.branch, totals = C.copy(c.totals), parts = parts,
      last = C.is_last(c, o) and C.last_battle(c) or nil, more = op.facts and op.facts(c, C) or nil,
    }
  end
  --- Whether this is the battle that everything before it adds up to.
  function C.is_last(c, o)
    local op = C.told(c) and o.op and C.told(c).operations[o.op]
    return o.kind == "last" or op ~= nil and op.fixed == "last" and op.act == #c.acts
  end
  --- The choices a story battle leaves you with, for a win or a loss: { id, name, text }. won nil: before the battle.
  function C.choices(c, o, won)
    local out, op = {}, C.told(c) and o.op and C.told(c).operations[o.op]
    local function list(any)
      for _, x in ipairs(op and op.choice or {}) do
        local fits = any or won == nil or not x.on or x.on == (won and "win" or "loss")
        if fits and needs(c, x.when) and not (x.branch and x.branch == c.closed) then out[#out + 1] = { id = x.id, name = x.name, text = x.text } end
      end
    end
    list()
    -- When the other side of the split is played, the story goes there whatever happens.
    if #out == 0 and c.closed then list(true) end
    return out
  end
  local function chosen(c, op, o, result, won)
    local list = C.choices(c, o, won)
    if #list == 0 then return nil end
    local want = result.data and result.data.choice or o.choice
    local id
    for _, x in ipairs(list) do if x.id == want then id = x.id end end
    id = id or C.pick(c, "story", list).id
    for _, x in ipairs(op.choice) do if x.id == id then return x end end
  end

  function C.story_after(c, o, result, won, ctx)
    local story, op = C.told(c), C.told(c).operations[o.op]
    ctx.why = op.name
    c.done[op.id] = won and "win" or "loss"
    if op.fixed == "last" and c.act == #c.acts then
      C.ended(c, result, won)
      return
    end
    local pick = chosen(c, op, o, result, won)
    -- The campaign as it stands, for playing the other side of the split later.
    if pick and pick.branch and not c.split then
      local was = c.split_before
      c.split, c.split_before = was, nil
    end
    C.effect(c, won and op.win or not won and op.loss or nil, ctx)
    C.effect(c, op.both, ctx)
    if pick then
      c.chosen = c.chosen or {}
      c.chosen[op.id] = pick.id
      C.effect(c, won and pick.win or not won and pick.loss or nil, ctx)
      C.effect(c, pick.both, ctx)
      if pick.branch then
        c.branch = pick.branch
        C.effect(c, story.branches[pick.branch], { why = op.name, side = o.against })
      end
    end
    C.say(c, won and "{name} is won." or "{name} is lost, and the story goes on.", { name = op.name })
  end
  --- Keeps a copy from before a battle that splits the story.
  function C.before_split(c, o)
    local op = o.op and C.told(c) and C.told(c).operations[o.op]
    if not op or c.split then return end
    for _, x in ipairs(op.choice or {}) do
      if x.branch then
        c.split_before = nil
        local copy = C.copy(c)
        copy.split = nil
        c.split_before = copy
        return
      end
    end
  end

  -- Acts. ---------------------------------------------------------------------------------------------------------------
  --- An act is over: what you never got to counts as half a defeat, promises are broken, and nothing "until the act ends" lasts.
  function C.act_over(c)
    for _, op in ipairs(C.act_operations(c, c.act)) do
      if not c.done[op.id] then
        c.done[op.id] = "skipped"
        if not op.missed or needs(c, op.when) then
          C.effect(c, op.skip or op.loss, { why = op.name .. ", never fought", site = op.site, side = C.strongest(c) }, C.SKIPPED)
          C.say(c, "Nobody ever fought {name}.", { name = op.name })
        end
      end
    end
    C.lose_characters(c)
    C.break_promises(c)
    C.drop_mods(c)
    for _, id in ipairs(C.sites) do
      local s = c.sites[id]
      if s and s.barren_act == c.act then s.barren, s.barren_act = nil, nil end
    end
  end
  --- What the story says as this act begins, { name, text }, or nil when there is none.
  function C.act_text(c)
    for _, act in ipairs(C.told(c) and not c.after and W.data("stories").acts or {}) do if act.army == c.army and act.act == c.act then return act end end
  end
  --- What a side of the split says about itself, by the id of the choice, or nil.
  function C.branch_text(id)
    local branch = W.data("stories").branches and W.data("stories").branches[id]
    return branch and branch.text or nil
  end
  function C.act_begins(c)
    C.open_places(c)
    local act = C.act_text(c)
    C.say(c, act and "Act {n} has begun: {name}." or "Act {n} has begun.", { n = ({ "one", "two", "three", "four" })[c.act], name = act and act.name })
  end
  --- A turn that passes, for what a story counts by turns.
  function C.story_turn(c)
    local story = C.told(c)
    if story and story.turn and not c.after then story.turn(c, C) end
  end

  -- The last battle. ----------------------------------------------------------------------------------------------------
  --- What will stand on the map in the last battle, and why: { side = "allied", "axis" or "both", text, why, n }, line by line.
  --- It reads the totals and what earlier battles have left there, and nothing else, so any campaign can be looked at.
  function C.last_battle(c)
    local out = {}
    local function line(side, text, why, n, id) out[#out + 1] = { side = side, text = text, why = why, n = n, id = id } end
    local story = C.told(c)
    if story then story.last(c, C, line) else C.custom_last(c, line) end
    for _, id in ipairs(C.sorted(c.last)) do
      local l = c.last[id]
      line(l.side, l.text .. (l.part and " Only half as many, because nobody ever fought over it." or ""), l.why, l.n, id)
    end
    for _, id in ipairs(C.sorted(c.rivals)) do
      local r = c.rivals[id]
      if r.met > 0 and r.state ~= "gone" then
        line("axis", W.data("commanders")[id].name .. " is there.", r.beaten > 0 and "Beaten once, and got away." or "Never beaten.", 1, id)
      end
    end
    if (c.hulk or 0) >= 3 and not C.owner(c, "the_engine_that_works") and not c.last.hulk then
      line("axis", "The Mother of Splinters reaches the docks, and whoever is on board comes out.", "Nobody holds the engine that works.", 1, "hulk")
    end
    if C.holds(c, "wardens_keep") then line("allied", "Your reserves can use the prison ships' own gate.", "You hold Wardens' Keep.", 1, "wardens_keep") end
    if C.holds(c, "the_long_stair") then line("allied", "The lifts are yours, so your reserves arrive sooner.", "You hold the Long Stair.", 1, "the_long_stair") end
    local fit = C.round(C.fit_points(c))
    line("allied", ("Your own people who are fit to fight, worth %d points."):format(fit), "Everybody you have brought this far.", fit)
    return out
  end
end
