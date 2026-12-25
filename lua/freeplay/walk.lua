-- A walk through your ship in Free Play: your own crew sits, sleeps, works and talks there, and the rooms lead to the pages.
-- The inside is that of the Guard's transport ship (lua/hub/guard.lua says who can stand where in it), whatever ship you fly.
-- lua/hub.lua does the same for a campaign, and dresses the people here too.
local W = MnB40k

return function(F, C)
  local UI, H = W.ui, nil
  local PAGE, MOST = "freeplay_walk", 60
  local SPOTS = {
    map = { "Bridge", "The map of the three systems.", false }, people = { "Bunk rooms", "Everybody in your crew.", "freeplay_crew" }, heal = { "Medicae", "Whoever is wounded lies here.", "freeplay_crew" },
    kit = { "Hold and workshop", "What the ship carries, and its rooms.", "freeplay_ship" }, cards = { "Vox room", "What is new in the three systems.", "freeplay_news" }, so_far = { "Notice board", "The jobs you've taken.", "freeplay_jobs" },
    lander = { "Airlock", "The way ashore, when the ship is in a port.", "freeplay_place" }, wall = { "The names", "Everybody you've lost.", false },
  }

  local function gone() if QM.Scenes.on_map() then QM.Scenes.close() end end
  local function out()
    gone()
    if UI.current() == PAGE then UI.back() end
  end
  local function to(id, data)
    gone()
    data = data or {}
    data.army = F.play.army(F.play.game())
    F.play.said = nil
    UI.open(id, data)
  end

  local function people(f, place)
    local out, used, taken = {}, {}, {}
    local function spot(list)
      taken[list] = (taken[list] or 0) + 1
      return list[taken[list]]
    end
    local function put(p, at, does)
      if not at or used[p.id] or #out >= MOST then return end
      used[p.id] = true
      out[#out + 1] = {
        id = "p" .. p.id, person = p, name = p.name, text = p.companion and F.COMPANION_LOOKS[p.companion] or W.units[p.unit].name .. ", rank " .. p.rank .. ".", armed = at.armed == true,
        talk = { name = p.name, text = function() return F.crew_says(f, p) end, choices = { { text = "Ask him more", run = function() to("freeplay_person", { id = p.id }) end }, { text = "Go on your way" } } },
        at = at[1] and { at[1], at[2] } or { at.route[1][1], at.route[1][2] }, face = at[3], route = at.route, pause = 4, speed = 55, does = at.route and "walk" or at.does or does, with = at.with,
      }
    end
    local crew = F.crew(f, function(p) return not p.you and p.state ~= "taken" end)
    table.sort(crew, function(a, b)
      if (a.companion ~= nil) ~= (b.companion ~= nil) then return a.companion ~= nil end
      if a.rank ~= b.rank then return a.rank > b.rank end
      return a.id < b.id
    end)
    for _, p in ipairs(crew) do if p.state == "wounded" then put(p, spot(place.beds), "lie") end end
    for _, p in ipairs(crew) do if p.companion then put(p, spot(place.best), "stand") end end
    -- Friends sit together, and others who sit in the same corner.
    local pair
    for _, p in ipairs(crew) do
      local other = p.bond and C.person(f, p.bond)
      if other and p.id < other.id and not used[p.id] and not used[other.id] and other.state == "fit" and not other.at then
        pair = spot(place.pairs)
        if pair then
          put(p, { pair[1], pair[2], with = "p" .. other.id }, "sit")
          put(other, { pair[3], pair[4], with = "p" .. p.id }, "sit")
        end
      end
    end
    for _, p in ipairs(crew) do put(p, spot(place.posts) or spot(place.crowd), "stand") end
    for i = 1, math.min(#place.refugees, math.ceil((f.flags.guests or 0) / 8)) do
      local at = place.refugees[i]
      out[#out + 1] = { id = "refugee" .. i, unit = "french", name = place.refugee, armed = false, at = { at[1], at[2] }, face = at[3], does = i % 2 == 0 and "stand" or "sit" }
    end
    return out
  end

  local function scene(f, place)
    local spots, you = {}, F.you(f)
    for _, s in ipairs(place.stations) do
      local own = SPOTS[s.id]
      if own then
        spots[#spots + 1] = { id = s.id, name = own[1], text = own[2], at = s.at, box = s.box, r = s.r, stand = s.stand, run = function()
          if s.id == "map" then out() elseif s.id == "lander" and not f.here then return elseif own[3] then to(own[3]) end
        end }
      end
    end
    return {
      title = f.ship.name, map = W.id("hub_guard"), seed = f.seed % 2147483646 + 1, rooms = { { id = "home", box = place.home } }, walls = place.walls,
      you = { at = place.you, name = you.name, armed = false }, people = function() return people(f, place) end, spots = spots,
      enter = function()
        -- CUSTOM: the same as in lua/hub.lua: a scene's map gets battle conditions drawn for it, and one opening in some was at night.
        bcReset()
        for _, p in ipairs(QM.Scenes.people()) do
          local who = p.def.person
          if who then H.dress(p.s, W.units[who.unit], F.play.origin(f, W.units[who.unit]), who.id, who.name, p.def.armed, p.def.route) end
        end
        H.dress(QM.Scenes.you().s, W.units[you.unit], F.play.origin(f, W.units[you.unit]), you.id, you.name, false, true)
      end,
      update = function() for _ = 1, 2 do W.looks.work() end end,
      draw = function(s)
        UI.theme(F.play.army(f))
        if s.talk or s.panel then return end
        for _, spot in ipairs(spots) do
          local at = QM.Scenes.bounds({ def = spot })
          if at and not (s.hot and s.hot.id == spot.id) then
            local x, y = QM.Scenes.to_screen(s, (at[1] + at[3]) / 2, at[4])
            local w = UI.width(spot.name, 16) + 16
            if x > w / 2 and x < 1280 - w / 2 and y > 0 and y < 650 then
              UI.color(UI.colors.dark, .75)
              love.graphics.rectangle("fill", x - w / 2, y + 2, w, 22)
              UI.text(spot.name, x - w / 2, y + 2, w, 16, UI.colors.text, "center", 22)
            end
          end
        end
        UI.color(UI.colors.dark, .8)
        love.graphics.rectangle("fill", 0, 690, 1280, 30)
        UI.text("Walk with a click. Escape goes back to your pages.", 20, 690, 1240, 16, UI.colors.text, "center", 30)
      end,
      input = function(s, what, key)
        if what == "key" and key == "escape" and not (s.talk or s.panel) then out() return true end
      end,
    }
  end

  --- true, or why you can't.
  function F.walk_ready()
    H = W.hub
    return H ~= nil and H.dress ~= nil and QM.Scenes ~= nil and QM.Maps.find(W.id("hub_guard")) ~= nil or "The ship is shut."
  end
  function F.walk(f) if F.walk_ready() == true then to(PAGE) end end
  -- An empty page among ours, so that BACK from whatever was opened in there leads into it again.
  UI.page(PAGE, { draw = function()
    local f = F.play.game()
    if not f or F.walk_ready() ~= true or f.ship.gone then return UI.back() end
    local id = W.id(PAGE)
    QM.Scenes.define(id, scene(f, W.file("lua/hub/guard.lua")))
    local open = QM.Scenes.start(id)
    if open and QM.Scenes.current().id ~= id then
      QM.Scenes.close()
      open = QM.Scenes.open(id)
    end
    if not open then UI.back() end
  end })
end
