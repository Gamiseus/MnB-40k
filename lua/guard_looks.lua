-- How the Guard's skills look: what stands on the field, and what is round those who are under something.
local W = MnB40k
local A, O = W.army, W.guard
local N, has, machine = O.units.numbers, O.units.has, O.units.machine
local MOD = "mud_and_blood_40000"
local cos, sin, max, min, pi = math.cos, math.sin, math.max, math.min, math.pi
local ground, above = {}, {}           -- by what it is: function(thing, now)

local g = love.graphics
local function glow(r, gr, b, alpha, x, y, size)
  g.setBlendMode("add")
  g.setColor(r, gr, b, alpha)
  O.soft(x, y, size)
  g.setBlendMode("alpha")
end
local function fade(t, now) return min(1, (now - t.from) * 4, (t.till - now) * 4) end
O.looks = { ground = ground, above = above, glow = glow, fade = fade }

function ground.target(t, now)
  if t.side == "axis" then g.setColor(1, 0.25, 0.18, 0.8) else g.setColor(1, 0.85, 0.35, 0.8) end
  g.setLineWidth(2)
  g.circle("line", t.x, t.y, t.r)
  g.circle("line", t.x, t.y, max(2, t.r * max(0, t.lands - now) / max(0.1, t.lands - t.from)))
  g.line(t.x - 8, t.y, t.x + 8, t.y)
  g.line(t.x, t.y - 8, t.x, t.y + 8)
end
function above.charge(t, now)
  g.setColor(1, 1, 1)
  g.draw(QM.Files.image(MOD, "assets/weapons/top_wh_melta_charge.png"), t.x, t.y, 0, 0.5, 0.5, 50, 50)
  if (t.till - now) * 5 % 1 < 0.5 then glow(1, 0.35, 0.1, 1, t.x, t.y - 8, 26) end
end
function above.mark(t, now)
  local r = 24 + 3 * sin(now * 6)
  g.setColor(1, 0.2, 0.15, 0.95)
  g.setLineWidth(2)
  g.circle("line", t.x, t.y, r)
  for i = 0, 3 do
    local a = i * pi / 2 + now * 0.6
    g.line(t.x + cos(a) * r * 0.6, t.y + sin(a) * r * 0.6, t.x + cos(a) * r * 1.4, t.y + sin(a) * r * 1.4)
  end
end
function above.flames(t, now)
  local k = (now - t.from) / 0.7
  for i = 1, 26 do
    local d = t.r * i / 26 * min(1, k * 3)
    local a = t.a + sin(i * 7.3 + now * 20) * 0.32
    glow(1, 0.55 - i / 26 * 0.25, 0.12, (1 - k) * 0.8, t.x + cos(a) * d, t.y + sin(a) * d, 12 + d * 0.2)
  end
end
function above.glow(t, now) glow(0.3, 0.65, 1, fade(t, now), t.x, t.y, 60) end
function above.blessed(t, now)
  g.setLineWidth(2)
  for i = 0, 11 do
    local a = i * pi / 6 + now * 0.5
    g.setColor(1, 0.75, 0.3, 0.6 + 0.3 * sin(now * 4 + i))
    g.arc("line", "open", t.x, t.y, 74, a, a + 0.3)
  end
  glow(1, 0.7, 0.25, 0.22, t.x, t.y, 105)
end
function above.saved(t, now)
  local k = (now - t.from) / 0.8
  g.setColor(1, 0.85, 0.45, 1 - k)
  g.setLineWidth(4)
  g.circle("line", t.x, t.y, 74 + 40 * k)
end
function above.backlash(t, now)
  local k = (now - t.from) / 0.8
  for i = 1, 9 do
    local a = i * 0.7 + now * 8
    glow(0.75, 0.3, 1, 1 - k, t.x + cos(a) * 30 * k, t.y + sin(a) * 30 * k, 18)
  end
end
function above.dome(t, now)
  local left, f = max(0, t.health) / t.full, fade(t, now)
  local struck = max(0, 1 - (now - t.hit) * 3)
  g.setColor(0.35, 0.65, 1, (0.1 + 0.1 * left + 0.2 * struck) * f)
  g.circle("fill", t.x, t.y, t.r)
  glow(0.4, 0.7, 1, 0.25 * f, t.x - t.r * 0.3, t.y - t.r * 0.35, t.r * 0.8)
  g.setLineWidth(3)
  g.setColor(0.6, 0.85, 1, (0.4 + 0.5 * left) * f)
  g.circle("line", t.x, t.y, t.r)
  if struck > 0 then glow(0.8, 0.95, 1, struck, t.x + cos(t.angle) * t.r, t.y + sin(t.angle) * t.r, 40) end
  -- The more it has taken, the more cracks run across it.
  g.setLineWidth(1.5)
  g.setColor(0.9, 0.97, 1, 0.8 * f)
  for i = 1, math.floor((1 - left) * 8 + 0.5) do
    local a, points = i * 2.4, {}
    for k = 0, 4 do
      local d = t.r * (1 - k * 0.17)
      points[#points + 1] = t.x + cos(a + sin(i * 5 + k * 2) * 0.14) * d
      points[#points + 1] = t.y + sin(a + sin(i * 5 + k * 2) * 0.14) * d
    end
    g.line(points)
  end
end
function above.maelstrom(t, now)
  local f = fade(t, now)
  glow(0.45, 0.25, 0.9, 0.5 * f, t.x, t.y, t.r * 1.3)
  g.setLineWidth(2.5)
  for arm = 0, 4 do
    local points = {}
    for k = 0, 12 do
      local a = arm * 2 * pi / 5 + now * 5 + k * 0.28
      points[#points + 1], points[#points + 2] = t.x + cos(a) * t.r * (1 - k / 13), t.y + sin(a) * t.r * (1 - k / 13)
    end
    g.setColor(0.75, 0.6, 1, 0.8 * f)
    g.line(points)
  end
  if now * 9 % 1 < 0.35 then
    local a = math.floor(now * 9) * 2.4
    g.setColor(1, 1, 1, f)
    g.line(t.x, t.y, t.x + cos(a) * 40, t.y + sin(a) * 30, t.x + cos(a + 0.3) * 70, t.y + sin(a + 0.3) * 70, t.x + cos(a) * t.r, t.y + sin(a) * t.r)
  end
end

QM.Particles.register("wh_up", {                              -- somebody is better off than he was
  top = true, live = true, setup = function(p) p.lifeSpan = 1 end, update = function(p, dt) p.y = p.y - 25 * dt end,
  draw = function(p)
    local k = max(0, p.lifeSpan)
    if p.heart then                                           -- his courage, not his health
      g.setColor(1, 0.85, 0.35, k)
      g.polygon("fill", p.x, p.y - 28, p.x + 9, p.y - 16, p.x + 4, p.y - 16, p.x + 4, p.y - 8, p.x - 4, p.y - 8, p.x - 4, p.y - 16, p.x - 9, p.y - 16)
      return g.setColor(1, 1, 1)
    end
    g.setColor(0.5, 1, 0.5, k)
    g.rectangle("fill", p.x - 2, p.y - 26, 5, 15)
    g.rectangle("fill", p.x - 7, p.y - 21, 15, 5)
    g.setColor(1, 1, 1)
  end,
})

local function here() return W.side("allied") and W.state.guard end
local function draw(which)
  local st, now = here(), W.now()
  if not st then return end
  for _, t in ipairs(st.things) do if which[t.what] and now < t.till then which[t.what](t, now) end end
  g.setColor(1, 1, 1)
end
QM.Draw.take("decals", function(list, _, _, pass)
  pass(list)
  draw(ground)
  if not here() then return end
  -- A glow under whoever can't be stopped just now, and a bare plate under one who should be dead.
  for _, s in ipairs(player.deployedTroops) do
    local o = s.dead == 0 and s.health > 10 and s.wh and s.wh.guard
    if o and o.lasting and O.seen(s) then
      if has(s, "not_one_step") then glow(1, 0.12, 0.08, o.doomed and 0.95 or 0.4, s.x, s.y, o.doomed and 44 or 32) end
      if has(s, "litany") then glow(1, 0.75, 0.3, 0.6, s.x, s.y, 34) end
      if has(s, "stimms") then glow(0.3, 1, 0.4, 0.55 + 0.25 * sin(W.now() * 9), s.x, s.y, 34) end
      if has(s, "breach") then
        local a = s.rotation - pi / 2                          -- two chevrons behind him, one after the other
        for i = 0, 1 do
          local d = 20 + i * 9 + W.now() * 16 % 9
          local x, y = s.x + cos(a) * d, s.y + sin(a) * d
          g.setColor(1, 0.55, 0.2, 0.9 - i * 0.35)
          g.setLineWidth(3)
          g.line(x + cos(a + 0.9) * 10, y + sin(a + 0.9) * 10, x, y, x + cos(a - 0.9) * 10, y + sin(a - 0.9) * 10)
        end
      end
      if has(s, "hold_fast") then
        g.setColor(1, 0.8, 0.35, 0.8)
        g.setLineWidth(2)
        g.arc("line", "open", s.x, s.y, 21, -pi / 3 + (s.rotation + pi / 2), pi / 3 + (s.rotation + pi / 2))
      end
    end
  end
  g.setColor(1, 1, 1)
end, W.id("guard_units"))
QM.Camera.on_map(function()
  if not here() then return end
  draw(above)
  for _, s in ipairs(player.deployedTroops) do
    local o = s.dead == 0 and s.health > 10 and s.wh and s.wh.guard
    if o and O.seen(s) then
      if o.aims then
        local e = o.aims.machine and machine(o.aims.id) or A.by_id(o.aims.id)
        local k = min(1, (W.now() - o.aims.from) / N.take_your_time.takes)
        if e then
          g.setColor(1, 0.15, 0.1, 0.25 + 0.6 * k)
          g.setLineWidth(1 + 1.5 * k)
          g.line(s.x, s.y, e.x, e.y)
          g.circle("line", e.x, e.y, 45 - 28 * k)
        end
      elseif o.picked then
        local e = A.by_id(o.picked.id)
        if e then above.mark({ x = e.x, y = e.y }, W.now()) end
      end
      if o.job and o.job.ready and o.job.takes >= 1.5 then
        local k = 1 - (o.job.ready - W.now()) / o.job.takes
        g.setColor(0, 0, 0, 0.7)
        g.rectangle("fill", s.x - 16, s.y + 24, 32, 5)
        g.setColor(1, 0.85, 0.35)
        g.rectangle("fill", s.x - 15, s.y + 25, 30 * max(0, min(1, k)), 3)
      end
    end
  end
  g.setColor(1, 1, 1)
end, W.id("guard_units"))
