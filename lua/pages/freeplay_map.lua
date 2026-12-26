-- The live map of Free Play: three systems, your ship on its way, and everybody else who travels in sight of it.
-- Time runs only while this page is on the screen and nothing lies over it. A click on a place, a ship or the empty sky sets a
-- course. Space stops time and lets it run again, 1 and 2 are the two speeds, and the wheel or the buttons change the view.
local W = _G.MnB40k
local UI = W.ui
local X = require("mud_and_blood_40000/pages/freeplay_parts")
local g = love.graphics
local sin, cos, pi, floor, min, max, abs = math.sin, math.cos, math.pi, math.floor, math.min, math.max, math.abs

local MX, MY, MW, MH = UI.L, 84, 860, 512
local PX, PW = 920, UI.R - 920
local EASE = 7                            -- how fast the view follows
local BURST = 1.4                         -- seconds that a fight can be seen
local VIEWS = {
  { id = "all", name = "ALL", x = 396, y = 238, k = 1.19 }, { id = "vesper", name = "VESPER", x = 200, y = 342, k = 2.35 }, { id = "calder", name = "CALDER", x = 622, y = 352, k = 2.35 },
  { id = "hollin", name = "HOLLIN", x = 500, y = 112, k = 2.35 }, { id = "ship", name = "SHIP", k = 3 },
}
-- The stars stand beside the places of their system.
local SUNS = { { 146, 356, 15, { 255, 214, 130 } }, { 624, 396, 15, { 255, 168, 96 } }, { 500, 70, 13, { 206, 224, 255 } } }
local BIG = { vesper_ix = 13, harrows_tithe = 12, anvil_secundus = 12, calders_thirst = 11, whitewake = 11, thornmere = 11, gants_furnace = 11, lament = 10, bridle = 8, saint_orlans_rest = 9 }
local KIND = {
  trader = "A trader", pirate = "Pirates", patrol = "A patrol", freebooter = "Freebooterz", inquisitor = "The Inquisitor's ship", army = "An army", swarm = "The swarm",
  refugees = "Refugees", convoy = "A convoy", hunter = "Somebody who is looking for you", guest = "A ship",
}

-- The sky behind it: stars in three depths, and clouds. ----------------------------------------------------------------------
local stars, clouds
local function sky(cx, cy, k)
  UI.color(UI.colors.dark)
  g.rectangle("fill", MX, MY, MW, MH)
  if not stars then
    stars, clouds = {}, {}
    for i = 1, 240 do stars[i] = { i * 0.618034 % 1 * MW, i * 0.754877 % 1 * MH, 0.03 + 0.09 * (i % 3), .22 + .5 * (i * 0.377 % 1), i % 11 == 0 and 2 or 1 } end
    for i = 1, 14 do clouds[i] = { 60 + i * 0.618 % 1 * 700, 20 + i * 0.7548 % 1 * 460, 90 + i * 37 % 110, i * 1.3 } end
    -- One soft blot, drawn large and small.
    local blot = love.image.newImageData(64, 64)
    blot:mapPixel(function(x, y)
      local far = math.sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2) / 31.5
      return 1, 1, 1, max(0, 1 - far) ^ 2
    end)
    clouds.image = g.newImage(blot)
    clouds.image:setFilter("linear", "linear")
  end
  UI.color(UI.colors.light, .16)
  for _, c in ipairs(clouds) do
    g.draw(clouds.image, MX + MW / 2 + (c[1] - cx) * k * .8, MY + MH / 2 + (c[2] - cy) * k * .8, c[4], c[3] * k / 32, c[3] * k / 46, 32, 32)
  end
  local t = love.timer.getTime()
  for i = 1, #stars do
    local s = stars[i]
    g.setColor(1, 1, 1, i % 17 == 0 and s[4] * (.6 + .4 * sin(t * 2 + i)) or s[4])
    g.rectangle("fill", MX + (s[1] - cx * k * s[3]) % MW, MY + (s[2] - cy * k * s[3]) % MH, s[5], s[5])
  end
end

-- What each kind of ship looks like: a shape that points to the right, about twenty pixels long.
local SHAPES = {
  you = { { 11, 0, -7, -8, -3, 0 }, { 11, 0, -3, 0, -7, 8 } }, trader = { { 8, -3, 8, 3, -8, 5, -8, -5 } }, pirate = { { 10, 0, -8, -7, -4, 0 }, { 10, 0, -4, 0, -8, 7 } },
  patrol = { { 10, 0, 0, -5, -9, -5, -9, 5, 0, 5 } }, army = { { 12, 0, 2, -8, -10, -8, -10, 8, 2, 8 }, { -12, -6, -15, -6, -15, 6, -12, 6 } },
  refugees = { { 6, 0, 0, -5, -6, 0, 0, 5 } }, convoy = { { 12, -4, 12, 4, 4, 4, 4, -4 }, { 2, -4, 2, 4, -6, 4, -6, -4 }, { -8, -4, -8, 4, -16, 4, -16, -4 } },
}
SHAPES.freebooter, SHAPES.hunter, SHAPES.inquisitor, SHAPES.guest = SHAPES.pirate, SHAPES.pirate, SHAPES.patrol, SHAPES.trader
--- A ship at x, y, with its engine burning while it moves.
local function ship(kind, x, y, a, size, colour, alpha, moves, seed)
  g.push()
  g.translate(x, y)
  if kind == "swarm" then
    -- Many small bodies round one another.
    UI.color(colour, alpha)
    local t = love.timer.getTime()
    for i = 1, 12 do
      local r = (3 + i % 4 * 3.2) * size
      local at = i * 2.4 + t * (i % 2 == 0 and .7 or -.5)
      g.circle("fill", cos(at) * r, sin(at) * r * .8, (1.6 + i % 3 * .7) * size)
    end
    g.pop()
    return
  end
  g.rotate(a)
  g.scale(size, size)
  if moves then
    local long = 9 + 5 * sin(love.timer.getTime() * 23 + seed)
    UI.color(UI.colors.on, alpha * .8)
    g.polygon("fill", -8, -2.5, -8, 2.5, -8 - long, 0)
  end
  for _, s in ipairs(SHAPES[kind] or SHAPES.trader) do
    UI.color(UI.colors.dark, alpha)
    g.setLineWidth(3 / size)
    g.polygon("line", s)
    UI.color(colour, alpha)
    g.polygon("fill", s)
  end
  g.setLineWidth(1)
  g.pop()
end

-- Where a name stands so that it covers no other: under its place, over it, or beside it. For each size of the map once.
local placed = {}
local function radius(id, k) return max(BIG[id] and 8 or 6.5, (BIG[id] or 7) * k * .66) end
-- cx, cy: the middle of the map, when the view doesn't move.
local function names(f, k, cx, cy)
  local n = 0
  for _, p in pairs(f.world.places) do if not p.hidden then n = n + 1 end end
  local key = ("%.2f:%d:%s:%s"):format(k, n, f.sides.you.army, cx or "")
  if placed.key == key then return placed end
  placed = { key = key }
  local F, boxes, list = W.freeplay, {}, {}
  for id, p in pairs(f.world.places) do if not p.hidden then list[#list + 1] = { id = id, p = p, r = radius(id, k) } end end
  for _, s in ipairs(SUNS) do local r = s[3] * k * .8 boxes[#boxes + 1] = { s[1] * k - r, s[2] * k - r, 2 * r, 2 * r } end
  if cx then boxes[#boxes + 1] = { cx * k - MW / 2, cy * k - MH / 2, 104, 174 } end
  for _, e in ipairs(list) do boxes[#boxes + 1] = { e.p.x * k - e.r - 3, e.p.y * k - e.r - 3, 2 * e.r + 6, 2 * e.r + 6 } end
  table.sort(list, function(a, b)
    if a.r ~= b.r then return a.r > b.r end
    return a.id < b.id
  end)
  for _, e in ipairs(list) do
    local w, x, y = UI.width(F.place_name(f, e.id), 15) + 8, e.p.x * k, e.p.y * k
    -- Over and under it, a name may move aside to stay on the map.
    local mid = x - w / 2
    if cx then mid = max(cx * k - MW / 2 + 4, min(cx * k + MW / 2 - 4 - w, mid)) end
    for _, at in ipairs({ { mid, y + e.r + 5 }, { mid, y - e.r - 26 }, { x + e.r + 6, y - 10 }, { x - e.r - w - 6, y - 10 }, { x + e.r + 6, y - 20 }, { x + e.r + 6, y } }) do
      local free = not cx or at[1] > cx * k - MW / 2 + 3 and at[1] + w < cx * k + MW / 2 - 3 and at[2] > cy * k - MH / 2 + 3 and at[2] + 20 < cy * k + MH / 2 - 3
      for _, b in ipairs(free and boxes or {}) do if at[1] < b[1] + b[3] and b[1] < at[1] + w and at[2] < b[2] + b[4] and b[2] < at[2] + 20 then free = false break end end
      if free then
        boxes[#boxes + 1] = { at[1], at[2], w, 20 }
        placed[e.id] = { at[1] - x, at[2] - y, w }
        break
      end
    end
  end
  return placed
end
local function mark(text, x, y, w, colour)
  if x < MX + 2 or x + w > MX + MW - 2 or y < MY + 2 or y + 20 > MY + MH - 2 then return end
  UI.color(UI.colors.dark, .75)
  g.rectangle("fill", floor(x), floor(y), w, 20)
  UI.text(text, x + 4, y, w - 8, 15, colour, "center", 20)
end

-- What is known about a place or a ship, for a tip. ------------------------------------------------------------------------
local function tell_place(f, p)
  local F, you = W.freeplay, W.freeplay.party(f)
  local rows, text = {}, ""
  if p.gone then return UI.tip(F.place_name(f, p.id), "The swarm has eaten it. Nothing is left.") end
  if p.owner then rows[#rows + 1] = { "Held by", X.upper(F.faction_name(f, p.owner):gsub("^the ", "")) } end
  if p.owner then rows[#rows + 1] = { "To them you're", X.thinks(F.opinion(f, p.id)):lower() } end
  if you.at == p.id then text = "You are here."
  else
    local days = F.map.days(f.world, you, p)
    rows[#rows + 1] = { "It takes", X.days(days) }
    rows[#rows + 1] = { "Fuel", ("%.0f of your %.0f"):format(F.fuel_for(f, days * F.speed(f)), f.ship.fuel) }
  end
  for _, j in ipairs(f.jobs) do
    local to = j.ready and j.from or not j.hidden and j.to
    if to == p.id then text = text .. (text ~= "" and "\n" or "") .. F.job_text(f, j).name .. (j.ready and ": you're paid here." or ": you have to be here within " .. X.whole_days(max(0, j.til - f.turn)) .. ".") end
  end
  local out = F.kept_out(f, p.id)
  if out then text = text .. (text ~= "" and "\n" or "") .. out end
  if p.siege then text = text .. (text ~= "" and "\n" or "") .. "There's an army around it." end
  if p.hungry > 2 then text = text .. (text ~= "" and "\n" or "") .. "People there have nothing to eat." end
  UI.tip(F.place_name(f, p.id), text, rows)
end
local function doing(f, p)
  local F, goal = W.freeplay, p.goal
  local foe = p.fight and f.world.parties[p.fight.with]
  if foe then return "They're fighting " .. F.party_name(f, foe) .. ". Fly there to help one side." end
  if p.siege then return "They have surrounded " .. F.place_name(f, p.siege) .. "." end
  if goal and goal.party == F.party(f).id then return "They're coming for you." end
  if p.flees then return "They're running from somebody." end
  if goal and goal.party then return "They're chasing somebody." end
  if goal and goal.place then return "They're on the way to " .. F.place_name(f, goal.place) .. "." end
  return "They're looking round."
end
local function tell_party(f, p)
  local F, you = W.freeplay, W.freeplay.party(f)
  local rows = { { "Strength", ("%d points"):format(p.strength) }, { "Yours", ("%d points"):format(F.strength(f)) }, { "Speed", ("%.0f, you %.0f"):format(F.map.speed(f.world, p), F.speed(f)) } }
  if p.faction ~= "pirates" and p.kind ~= "swarm" and F.FACTIONS[p.faction] then table.insert(rows, 1, { "They belong to", F.faction_name(f, p.faction):gsub("^the government of ", "") }) end
  UI.tip(p.name and X.upper(p.name) or KIND[p.kind] or "A ship", doing(f, p) .. (F.is_hostile(f, p, you) and " They would attack you." or ""), rows)
end

-- The map. ------------------------------------------------------------------------------------------------------------------
local function dashes(x1, y1, x2, y2)
  local dx, dy = x2 - x1, y2 - y1
  local long = math.sqrt(dx * dx + dy * dy)
  if long < 1 then return end
  dx, dy = dx / long, dy / long
  for at = love.timer.getTime() * 16 % 16, long, 16 do
    local to = min(long, at + 7)
    g.line(x1 + dx * at, y1 + dy * at, x1 + dx * to, y1 + dy * to)
  end
end
local function view_of(data, f)
  local v, you = VIEWS[data.view], W.freeplay.party(f)
  return v.x or you.x, v.y or you.y, v.k
end
local function draw_map(f, data, P, dt)
  local F, col, w = W.freeplay, UI.colors, f.world
  local you, t = F.party(f), love.timer.getTime()
  -- The view glides to where it should be.
  local vx, vy, vk = view_of(data, f)
  local ease = data.cam and min(1, dt * EASE) or 1
  data.cam = data.cam or { vx, vy, vk }
  local cam = data.cam
  cam[1], cam[2], cam[3] = cam[1] + (vx - cam[1]) * ease, cam[2] + (vy - cam[2]) * ease, cam[3] + (vk - cam[3]) * ease
  if abs(cam[3] - vk) < .01 then cam[3] = vk end
  local cx, cy, k = cam[1], cam[2], cam[3]
  local ox, oy = MX + MW / 2 - cx * k, MY + MH / 2 - cy * k
  local function sx(v) return ox + v * k end
  local function sy(v) return oy + v * k end
  local function inside(x, y, r) return x > MX - r and x < MX + MW + r and y > MY - r and y < MY + MH + r end

  g.setScissor(MX, MY, MW, MH)
  sky(cx, cy, k)
  -- An empty spot is a course too. The keyboard goes from place to place.
  local _, open = UI.hit(MX, MY, MW, MH, { name = "sky", still = true, run = function()
    local mx, my = love.mouse.getPosition()
    P.go({ x = W.freeplay.World.clamp((mx - ox) / k, 60, 740), y = W.freeplay.World.clamp((my - oy) / k, 10, 480) })
  end })
  data.open = open ~= nil
  for _, s in ipairs(SUNS) do
    local x, y, r = sx(s[1]), sy(s[2]), s[3] * k * .62
    if inside(x, y, 300 * k) then
      UI.color(col.light, .3)
      for i = 1, 3 do g.circle("line", x, y, i * 38 * k, 72) end
      for i = 3, 1, -1 do UI.color(s[4], .1 * i) g.circle("fill", x, y, r * (1.15 + .3 * (4 - i) + .03 * sin(t + i))) end
      UI.color(s[4])
      g.circle("fill", x, y, r)
    end
  end
  -- The old minefield.
  local mines = F.rules.areas[1]
  if inside(sx(mines.x), sy(mines.y), mines.r * k) then
    UI.color(col.bad, .3)
    g.circle("line", sx(mines.x), sy(mines.y), mines.r * k, 72)
    UI.color(col.bad, .55)
    for i = 1, 46 do
      local a, far = i * 2.4, math.sqrt(i / 46) * mines.r * .94
      g.rectangle("fill", sx(mines.x + cos(a) * far) - 1, sy(mines.y + sin(a) * far) - 1, 3, 3)
    end
  end
  -- How far you see.
  local sight, all = F.sight(f), F.hears(f)
  UI.color(col.text, .05)
  g.circle("fill", sx(you.x), sy(you.y), sight * k, 72)
  UI.color(col.text, .22)
  g.circle("line", sx(you.x), sy(you.y), sight * k, 72)

  -- The way that lies before you.
  local wants = P.waits_for() or you.goal
  local to = wants and (wants.place and w.places[wants.place] or wants.party and w.parties[wants.party] or wants)
  if to and to.x then
    UI.color(col.on, .8)
    g.setLineWidth(2)
    if you.via then dashes(sx(you.x), sy(you.y), sx(you.via.x), sy(you.via.y)) dashes(sx(you.via.x), sy(you.via.y), sx(to.x), sy(to.y))
    else dashes(sx(you.x), sy(you.y), sx(to.x), sy(to.y)) end
    g.setLineWidth(1)
    if not (wants.place or wants.party) then g.circle("line", sx(to.x), sy(to.y), 6 + 1.5 * sin(t * 4)) end
  end

  -- Places, with whatever is going on there.
  local labels, wanted = names(f, vk, VIEWS[data.view].x, VIEWS[data.view].y), {}
  for _, j in ipairs(f.jobs) do
    local at = j.ready and j.from or not j.hidden and j.to
    if at then wanted[at] = true end
  end
  for i, id in ipairs(data.ids) do
    local p = w.places[id]
    local x, y, r = sx(p.x), sy(p.y), radius(id, k)
    if not p.hidden and inside(x, y, 70) then
      if p.gone then
        UI.color(col.light, .5)
        g.circle("line", x, y, r)
        for n = 1, 7 do g.circle("fill", x + cos(n * 2.4) * r * .6, y + sin(n * 2.4) * r * .6, r * .16) end
      else UI.world(id, x, y, r) end
      if p.siege then
        UI.color(col.bad, .55 + .4 * sin(t * 4))
        g.setLineWidth(3)
        g.circle("line", x, y, r + 7)
        g.setLineWidth(1)
      elseif p.owner == "yours" or f.holds[id] then UI.color(col.on) g.circle("line", x, y, r + 5) end
      if f.war.shown == id then UI.warning(x - 9, y - r - 24, 18) end
      if wanted[id] then
        UI.color(col.dark) g.rectangle("fill", x + r - 1, y - r - 14, 4, 17)
        UI.color(col.on) g.rectangle("fill", x + r, y - r - 13, 2, 15) g.polygon("fill", x + r + 2, y - r - 13, x + r + 14, y - r - 9, x + r + 2, y - r - 5)
      end
      if inside(x, y, -10) then
        local hot = UI.hit(x - r - 7, y - r - 7, 2 * r + 14, 2 * r + 14, { name = F.place_name(f, id), run = function() P.go({ place = id }) end })
        if hot then
          UI.color(col.text)
          g.setLineWidth(2)
          g.circle("line", x, y, r + 4)
          g.setLineWidth(1)
          tell_place(f, p)
        end
        local l = labels[id]
        if l and abs(k - vk) < .05 then mark(F.place_name(f, id), x + l[1], y + l[2], l[3], hot and col.on or p.gone and col.dim or col.text) end
      end
    end
  end

  -- Everybody else in sight. They come into view and fade out of it, and whoever is gone between two places has lost a fight.
  local seen = data.seen
  for id, s in pairs(seen) do s.old = true end
  for id, p in pairs(w.parties) do
    if p ~= you and (not p.at or p.siege) then
      local dx, dy = p.x - you.x, p.y - you.y
      local far = math.sqrt(dx * dx + dy * dy)
      local alpha = all and 1 or min(1, (sight - far) / 6)
      local x, y = sx(p.x), sy(p.y)
      if alpha > 0 then
        local s = seen[id]
        if not s then s = { x = p.x, y = p.y, a = id % 7, n = p.strength } seen[id] = s end
        s.old = false
        local mx, my = p.x - s.x, p.y - s.y
        local moved = mx * mx + my * my > 1e-7
        if moved then
          local a = math.atan2(my, mx)
          s.a = s.a + ((a - s.a + pi) % (2 * pi) - pi) * min(1, dt * 9)
        end
        -- Whoever has lost a good part of his strength since the last look has been in a fight.
        if p.strength < s.n * .9 then data.bursts[#data.bursts + 1] = { x = p.x, y = p.y, t = t } end
        s.x, s.y, s.n = p.x, p.y, p.strength
        if inside(x, y, 20) then
          local hostile = p.kind ~= "swarm" and F.is_hostile(f, p, you)
          local size = max(.8, k * .36) * (p.kind == "army" and 1.2 or 1) * (p.kind == "swarm" and 1.6 or 1)
          if p.siege then x, y = x + 16 * size, y - 14 * size end
          -- Two who fight stand side by side, with crossed blades between them.
          local foe = p.fight and w.parties[p.fight.with]
          if foe then
            local left = p.id < foe.id
            if left then
              local r = 7 + sin(t * 6)
              UI.color(col.bad, alpha)
              g.setLineWidth(3)
              g.line(x - r, y - r - 18, x + r, y + r - 18)
              g.line(x + r, y - r - 18, x - r, y + r - 18)
              g.setLineWidth(1)
            end
            x = x + (left and -15 or 15) * size
          end
          ship(p.kind, x, y, s.a, size, (hostile or p.kind == "swarm") and col.bad or (p.kind == "trader" or p.kind == "refugees") and col.label or col.text, alpha, moved, id)
          if hostile and p.goal and p.goal.party == you.id then
            UI.color(col.bad, .7)
            g.setLineWidth(2)
            dashes(x, y, sx(you.x), sy(you.y))
            g.setLineWidth(1)
          end
          if inside(x, y, -12) and UI.hit(x - 12 * size, y - 12 * size, 24 * size, 24 * size, { name = "party " .. id, run = function() P.go({ party = id }) end }) then
            UI.color(col.text)
            g.circle("line", x, y, 15 * size)
            tell_party(f, p)
          end
        end
      end
    end
  end
  for id, s in pairs(seen) do
    if s.old then
      if not w.parties[id] and P.pace > 0 and select(2, F.map.nearest(w, s)) > 8 then data.bursts[#data.bursts + 1] = { x = s.x, y = s.y, t = t } end
      seen[id] = nil
    end
  end
  for i = #data.bursts, 1, -1 do
    local b = data.bursts[i]
    local age = (t - b.t) / BURST
    if age >= 1 then table.remove(data.bursts, i) else
      for n = 1, 9 do
        local a, r = n * 2.4 + b.x, (4 + n % 3 * 5) * age * 2.2
        UI.color(n % 2 == 0 and col.on or col.text, 1 - age)
        g.circle("fill", sx(b.x) + cos(a) * r, sy(b.y) + sin(a) * r, 3.5 * (1 - age) + 1)
      end
    end
  end

  -- You.
  local x, y = sx(you.x), sy(you.y)
  local mx, my = you.x - (data.x or you.x), you.y - (data.y or you.y)
  local moved = mx * mx + my * my > 1e-7
  if moved then data.a = data.a + ((math.atan2(my, mx) - data.a + pi) % (2 * pi) - pi) * min(1, dt * 9) end
  data.x, data.y = you.x, you.y
  local size = max(1.05, k * .42)
  if you.at then x, y = x + 15 * size, y - 13 * size end
  if not f.ship.gone then ship("you", x, y, you.at and -.6 or data.a, size, col.on, 1, moved, 1) end
  g.setScissor()
  UI.color(col.light)
  g.rectangle("line", MX + .5, MY + .5, MW - 1, MH - 1)
  for i, v in ipairs(VIEWS) do
    UI.button(v.name, MX + 8, MY + 8 + (i - 1) * 32, 88, 28, { name = "view " .. v.id, state = i == data.view and "on" or nil, run = function() data.view = i end })
  end
end

-- Beside it: the ship, and what is to be done. -----------------------------------------------------------------------------
local function where(f, P)
  local F, you = W.freeplay, W.freeplay.party(f)
  local goal = P.waits_for() or you.goal
  if F.busy(f) then return "You're busy for another " .. X.days(f.busy - F.World.now(f.world)) .. (goal and ", and then you leave." or ".") end
  if you.at then return "Your ship is at " .. F.place_name(f, you.at) .. "." end
  if not goal then return "Your ship is lying still. Click a place, a ship or the empty sky to set a course." end
  local to = goal.place and f.world.places[goal.place] or goal.party and f.world.parties[goal.party] or goal
  local days = to and to.x and F.map.days(f.world, you, to) or 0
  if goal.party then return "You're following " .. (f.world.parties[goal.party] and (KIND[f.world.parties[goal.party].kind] or "a ship"):gsub("^%u", string.lower) or "nobody") .. "." end
  return (goal.place and "On the way to " .. F.place_name(f, goal.place) or "On the way") .. ", for another " .. X.days(days) .. "."
end
local function draw_side(f, data, P)
  local F, col = W.freeplay, UI.colors
  UI.panel(PX, MY, PW, UI.BOTTOM - MY)
  local x, w, y = PX + 18, PW - 36, MY + 12
  UI.title(f.ship.name, x, y, w, 21)
  y = UI.paragraph(where(f, P), x, y + 28, w, 16, col.label, "left", 62)
  y = MY + 106
  for i, b in ipairs({ { "STOP", 0, "Space stops time and lets it run again." }, { "FLY", 1, "A day takes a minute. Key 1." }, { "FAST", 2, "A day takes fourteen seconds. It slows down when somebody comes after you. Key 2." } }) do
    if UI.button(b[1], x + (i - 1) * (w + 6) / 3, y, (w + 6) / 3 - 6, 34, { state = P.pace == b[2] and "on" or nil, run = function() P.set_pace(b[2]) end }) then UI.tip(b[1], b[3]) end
  end
  y = y + 42
  if f.here and F.party(f).at then
    UI.button("GO ASHORE", x, y, w, 40, { state = "main", run = function() P.next(true) end })
    y = y + 48
  else
    local by = P.chased(f)
    if by then y = UI.paragraph((KIND[by.kind] or "Somebody") .. (by.kind == "pirate" and " are" or " is") .. " coming after you, " .. X.days(F.World.apart(by, F.party(f)) / max(20, F.map.speed(f.world, by))) .. " away.", x, y, w, 16, col.bad, "left", 62) + 6 end
  end
  local days, kinds = F.food_left(f)
  local rule = F.ship_rule(f)
  local function row(name, value, bad)
    UI.text(name, x, y, 110, 16, col.label)
    UI.text(value, x + 110, y, w - 110, 16, bad and col.bad or nil, "right")
    y = y + 21
  end
  row("Food", days > 99 and "More than enough" or days <= 0 and "None left" or ("%s, %d %s"):format(X.days(max(0, days)), kinds, kinds == 1 and "kind" or "kinds"), days < 4)
  row("Fuel", ("%.0f of %.0f"):format(f.ship.fuel, F.tank(f)), f.ship.fuel < 6)
  row("Speed", ("%.0f"):format(F.speed(f)))
  row("Crew", ("%d, you can lead %d"):format(F.led(f), F.can_lead(f)), F.led(f) > F.can_lead(f))
  for _, b in ipairs({ { "Morale", f.morale / 100 }, { "Ship", f.ship.hull / rule.hull } }) do
    UI.text(b[1], x, y, 100, 16, col.label)
    UI.bar(x + 110, y + 4, w - 110, 11, b[2], b[2] < .3 and col.bad or nil)
    y = y + 21
  end
  y = X.heading("YOUR JOBS", x, y + 8, w)
  if #f.jobs == 0 then UI.paragraph("Nobody is waiting for you. Ports have a terminal with paid work.", x, y, w, 16, col.label, "left", 62) return end
  -- A long name takes two lines.
  local tall = 46
  for _, j in ipairs(f.jobs) do if UI.width(F.job_text(f, j).name, 15) > w - 34 then tall = 62 end end
  UI.list(#f.jobs, x, y, w, UI.BOTTOM - y - 10, tall, function(i, lx, ly, lw, lh, hot)
    local j = f.jobs[i]
    local t = F.job_text(f, j)
    UI.box(lx, ly, lw, lh, hot and "hot" or nil)
    local below = UI.text(t.name, lx + 8, ly + 3, lw - 16, 16)
    UI.text((j.ready and "Paid on " .. F.place_name(f, j.from) or X.upper(t.to)) .. ", " .. X.whole_days(max(0, t.left)), lx + 8, below + 1, lw - 16, 15, t.left < 3 and col.bad or col.label)
    if hot then UI.tip(t.name, t.why) end
  end, { name = "jobs", run = function(i) X.open("freeplay_jobs", { id = f.jobs[i].id }) end })
end

X.page("freeplay_map", {
  space = true,
  enter = function(f, data)
    data.view, data.seen, data.bursts, data.a, data.ids = data.view or 1, {}, {}, -.6, W.freeplay.World.sorted(f.world.places)
  end,
  back = function()
    X.play().save()
    return false
  end,
  key = function(key, data)
    local P = X.play()
    if key == "space" then P.toggle() elseif key == "1" or key == "2" then P.set_pace(tonumber(key))
    elseif key == "pageup" or key == "+" or key == "=" then data.view = min(#VIEWS, data.view + 1)
    elseif key == "pagedown" or key == "-" then data.view = max(1, data.view - 1) else return false end
    return true
  end,
  wheel = function(dy, data)
    if dy < 0 then data.view = 1 return end
    if data.view ~= 1 then data.view = #VIEWS return end
    -- Closer, to the system under the mouse.
    local mx, my = love.mouse.getPosition()
    local best, near
    for i = 2, 4 do
      local x, y = MX + MW / 2 + (VIEWS[i].x - VIEWS[1].x) * VIEWS[1].k - mx, MY + MH / 2 + (VIEWS[i].y - VIEWS[1].y) * VIEWS[1].k - my
      if not best or x * x + y * y < near then best, near = i, x * x + y * y end
    end
    data.view = best
  end,
  draw = function(f, data, P)
    local dt = love.timer.getDelta()
    -- An outpost is a place that wasn't there before.
    if #data.ids ~= data.count then data.ids = W.freeplay.World.sorted(f.world.places) data.count = #data.ids end
    X.frame(f, "THE THREE SYSTEMS")
    draw_map(f, data, P, dt)
    draw_side(f, data, P)
    -- What has been heard, the newest first.
    local y, col = MY + MH + 7, UI.colors
    for i = 1, 2 do
      local l = P.lines[i]
      if l then UI.text(("Day %d: %s"):format(l.day, l.text), MX + 2, y, MW - 4, 15, i == 1 and love.timer.getTime() - l.at < 6 and col.on or col.label) y = y + 19 end
    end
    local bx = 146
    for _, b in ipairs({ { "CREW", "freeplay_crew", 110 }, { "SHIP", "freeplay_ship", 110 }, { "JOBS", "freeplay_jobs", 110 }, { "WHAT YOU OWN", "freeplay_owned", 190 }, { "NEWS", "freeplay_news", 110 } }) do
      UI.button(b[1], bx, 668, b[3], 40, { run = function() X.open(b[2]) end })
      bx = bx + b[3] + 7
    end
    UI.button("SAVE AND LEAVE", UI.R - 190, 668, 190, 40, { run = function() P.save() UI.out() end })
    if data.open then P.step(dt) end
  end,
})
return X
