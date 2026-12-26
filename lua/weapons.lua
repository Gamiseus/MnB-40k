-- What a weapon does beyond its table in faction.toml: beams, rounds in flight, fire, acid, overheating, random bursts.
-- W.weapons is the design's numbers, so this file's own table is W.shots.
local M = {}
local W = _G.MnB40k
local ID = W.id("")
local sin, cos, atan2, sqrt, min, max, pi = math.sin, math.cos, math.atan2, math.sqrt, math.min, math.max, math.pi

-- How it looks. ---------------------------------------------------------------------------------------------------------
-- CUSTOM: a beam from the muzzle to where the shot ends, on a hit as on a miss. QuarterMaster draws a line only for a
-- miss, beyond the target. A helper: beam = { color, width, time, glow } on a weapon kind.
W.beams = {
  wh_lasgun = { color = { 1, 0.16, 0.1 }, width = 2, time = 0.12, glow = 8 },
  wh_lascarbine = { color = { 1, 0.2, 0.2 }, width = 1.5, time = 0.09, glow = 6 },
  wh_laspistol = { color = { 1, 0.16, 0.1 }, width = 1.5, time = 0.09, glow = 6 },
  wh_hot_shot_lasgun = { color = { 1, 0.3, 0.12 }, width = 3, time = 0.16, glow = 13 },
  wh_long_las = { color = { 1, 0.14, 0.14 }, width = 2, time = 0.5, glow = 9 },
  wh_lascannon = { color = { 1, 0.22, 0.12 }, width = 6, time = 0.4, glow = 22 },
  wh_meltagun = { color = { 1, 0.55, 0.15 }, width = 5, time = 0.3, glow = 24 },
  wh_warp_blast = { color = { 0.62, 0.45, 1 }, width = 1, time = 0.45, glow = 16 },
  wh_multi_laser = { color = { 1, 0.2, 0.12 }, width = 2, time = 0.09, glow = 8 },
  wh_zzap_gun = { color = { 0.35, 1, 0.3 }, width = 5, time = 0.35, glow = 26 },
}

-- A bullet you can see. It flies as fast as the game's shot takes to hit, and bursts where it ends.
local ROUNDS = {
  wh_bolt_pistol = { color = { 1, 0.75, 0.35 }, size = 2.5, smoke = 0.35, burst = 11 },
  wh_heavy_bolter = { color = { 1, 0.75, 0.35 }, size = 3, smoke = 0.35, burst = 13 },
  wh_autocannon = { color = { 1, 0.85, 0.55 }, size = 3.5, smoke = 0.2, burst = 18 },
  wh_snazzgun = { color = { 1, 0.8, 0.2 }, size = 2, length = 22 },
  wh_ripper_gun = { color = { 1, 0.85, 0.5 }, size = 1.5, length = 16, count = 7, spread = 0.16 },
  wh_shotgun = { color = { 1, 0.85, 0.5 }, size = 1, length = 12, count = 7, spread = 0.2 },
  wh_heavy_stubber = { color = { 1, 0.85, 0.5 }, size = 1.2, length = 22 },
  wh_dakkagun = { color = { 1, 0.8, 0.35 }, size = 1.3, length = 20 },
  wh_grotzooka = { color = { 1, 0.75, 0.35 }, size = 2.5, length = 6, count = 3, spread = 0.12, burst = 16 },
  wh_fleshborer = { color = { 0.45, 0.55, 0.15 }, dark = true, size = 2.5, length = 8, wriggle = 5, burst = 4 },
  wh_devourer = { color = { 0.8, 0.45, 0.5 }, dark = true, size = 1.7, length = 12, wriggle = 4, count = 2, spread = 0.06 },
}

-- What flies as ordnance, by the ordnance's name. `stray`: how much of QuarterMaster's scatter is left at the weapon's range.
local FLIGHTS = {
  plasma_gun = { stray = 0.4, color = { 0.3, 0.65, 1 }, size = 5, glow = 24, burst = 26 },
  plasma_overcharge = { stray = 0, color = { 0.45, 0.8, 1 }, size = 9, glow = 46, burst = 58 },
  grenadier_gauntlet = { stray = 0.4, color = { 0.35, 0.4, 0.25 }, dark = true, size = 3, row = 30 },
  mortar = { stray = 1, color = { 0.25, 0.27, 0.2 }, dark = true, size = 4 },
  missile_launcher = { stray = 0.35, color = { 1, 0.7, 0.3 }, size = 3, length = 14, glow = 12, smoke = true },
  krak_missile = { stray = 0.25, color = { 1, 0.55, 0.2 }, size = 3, length = 14, glow = 14, smoke = true },
  rokkit_launcha = { stray = 1.1, color = { 1, 0.6, 0.2 }, size = 4, length = 13, glow = 14, smoke = true, corkscrew = 13 },
  kustom_mega_slugga = { stray = 0.4, color = { 0.35, 1, 0.3 }, size = 5, glow = 22, burst = 28 },
  kustom_blasta = { stray = 0.4, color = { 0.35, 1, 0.3 }, size = 7, glow = 32, burst = 38 },
  deathspitter = { stray = 0.4, color = { 0.7, 0.85, 0.15 }, dark = true, size = 4, wriggle = 2, burst = 22 },
  venom_cannon = { stray = 0.3, shard = true, color = { 0.3, 1, 0.45 }, size = 3, length = 22, glow = 12, burst = 26 },
  heavy_venom_cannon = { stray = 0.3, shard = true, color = { 0.3, 1, 0.45 }, size = 4, length = 26, glow = 16, burst = 30 },
  barblauncher = { stray = 0.4, color = { 0.55, 0.45, 0.25 }, dark = true, size = 4, wriggle = 3, burst = 40 },
  impaler_cannon = { color = { 0.85, 0.8, 0.6 }, shard = true, size = 3, length = 26, burst = 18 },
  stikka = { stray = 0.5, shard = true, color = { 0.6, 0.42, 0.22 }, size = 2, length = 46 },
  bio_plasma = { stray = 0.4, color = { 0.45, 1, 0.25 }, size = 8, glow = 45, burst = 38 },
  bio_plasmic_cannon = { stray = 0.5, color = { 0.45, 1, 0.35 }, size = 11, glow = 55, burst = 58 },
  spore_mine = { stray = 1, color = { 0.6, 0.5, 0.35 }, dark = true, size = 7, wriggle = 2, burst = 50 },
  card_rokkit = { color = { 1, 0.6, 0.2 }, size = 4, length = 13, glow = 14, smoke = true, corkscrew = 13 },
  card_hunter = { color = { 1, 0.55, 0.2 }, size = 4, length = 22, glow = 18, smoke = true },
  rupture_tick = { stray = 0.15, color = { 0.5, 0.35, 0.2 }, dark = true, size = 5, wriggle = 3 },
  rupture_cannon = { stray = 0.15, color = { 0.8, 1, 0.3 }, size = 6, length = 14, glow = 25, burst = 36 },
  -- A vehicle's guns. How far they stray is said in vehicles.lua.
  battle_cannon = { color = { 1, 0.75, 0.4 }, size = 4, length = 12, glow = 14, smoke = true },
  plasma_cannon = { color = { 0.3, 0.65, 1 }, size = 8, glow = 38, burst = 60 },
  kannon = { color = { 0.3, 0.28, 0.25 }, dark = true, size = 5, smoke = true },
  bubblechukka = { color = { 0.75, 0.5, 1 }, size = 11, glow = 40, wriggle = 7, burst = 55 },
  wurrtower = { color = { 0.35, 1, 0.3 }, size = 7, glow = 42, burst = 48 },
}

-- In place of the game's yellow flash and sparks: a glow of this colour and size, or nothing.
local RED, GREEN = { 1, 0.3, 0.2 }, { 0.4, 1, 0.3 }
local FLASHES = {
  wh_lasgun = { RED, 7 }, wh_lascarbine = { RED, 6 }, wh_laspistol = { RED, 5 }, wh_hot_shot_lasgun = { RED, 10 },
  wh_long_las = { RED, 9 }, wh_lascannon = { { 1, 0.5, 0.4 }, 26 }, wh_meltagun = { { 1, 0.6, 0.2 }, 16 },
  wh_plasma_gun = { { 0.3, 0.65, 1 }, 14, 0.8 }, wh_kustom_mega_slugga = { GREEN, 14 }, wh_kustom_blasta = { GREEN, 18 },
  wh_snazzgun = { { 1, 0.8, 0.15 }, 20 }, wh_warp_blast = { { 0.6, 0.45, 1 }, 18, 0.4 }, wh_bio_plasma = { GREEN, 20 },
  wh_bio_plasmic_cannon = { GREEN, 34, 0.6 }, wh_fleshborer = false, wh_devourer = false, wh_deathspitter = false,
  wh_venom_cannon = false, wh_heavy_venom_cannon = false, wh_barblauncher = false, wh_impaler_cannon = false,
  wh_spore_mine = false, wh_rupture_cannon = false, wh_psychic_scream = false, wh_flamer = false, wh_burna = false,
  wh_flamespurt = false, wh_stikka = false,
  wh_multi_laser = { RED, 12 }, wh_zzap_gun = { GREEN, 30, 0.3 }, wh_plasma_cannon = { { 0.3, 0.65, 1 }, 26, 0.7 },
  wh_bubblechukka = { { 0.75, 0.5, 1 }, 26, 0.4 }, wh_wurrtower = { GREEN, 30, 0.5 }, wh_inferno_cannon = false,
}

-- How far in front of a creature its gun ends, in pixels.
local MUZZLE = { wh_fleshborer = 34, wh_devourer = 34, wh_bio_plasma = 23, wh_warp_blast = 23, wh_spore_mine = 23, wh_psychic_scream = 0 }
-- What people hold: { length, side, blade }.
local HELD = W.data("weapon_hands")
-- How far in front of whoever fires the shot leaves, and how far to his left. The rest of a longer gun lies further back past his hands.
local function muzzle(s, tag)
  local held = not s.creature and HELD[tag:sub(4)]
  if not held then return MUZZLE[tag] or 47, 0 end
  if s.state == "proneFire" then return 0.6 * held.length + 33, 8 end
  return 0.6 * held.length + 5, -3.5
end

-- What it does. ---------------------------------------------------------------------------------------------------------
local FLAMES = {
  wh_flamer = { reach = 110, color = { 1, 0.5, 0.12 } }, wh_burna = { reach = 100, color = { 1, 0.5, 0.12 } },
  wh_big_whoosh = { reach = 230, color = { 1, 0.5, 0.12 } },
  wh_flamespurt = { reach = 130, color = { 0.85, 0.7, 0.1 } }, wh_inferno_cannon = { reach = 205, color = { 1, 0.5, 0.12 } },
}
-- Nobody aims these at anything further off, or a mortar at anything closer.
local REACH = {
  wh_flamer = 130, wh_burna = 115, wh_flamespurt = 150, wh_meltagun = 280, wh_grenadier_gauntlet = 330,
  wh_psychic_scream = 250, wh_kustom_mega_slugga = 450, wh_kustom_blasta = 550, wh_bio_plasma = 450, wh_mortar = 900,
  wh_stikka = 320,
}
local NEAREST = { wh_mortar = 200 }
local SCORCH = { wh_lascannon = 2, wh_meltagun = 1.2 }
local LEAVES = { deathspitter = "acid", barblauncher = "barbs", toxic_lashes = "poison" }
-- What has no row of its own in the design's list.
local PENETRATION = { krak_missile = 3, rupture_tick = 1, bubblechukka = 2, wurrtower = 2, big_bomb = 2, fuel_tanks = 1 }
M.penetration, M.flashes = PENETRATION, FLASHES
-- Blasts that shake the screen. The others are too small and too many for that.
local SHAKES = {
  mortar = true, missile_launcher = true, krak_missile = true, rokkit_launcha = true,
  bio_plasmic_cannon = true, rupture_cannon = true, card_hunter = true, battle_cannon = true, kannon = true,
}

local function distance(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function ours(id) return type(id) == "string" and id:sub(1, #ID) == ID and id:sub(#ID + 1) or nil end

-- Drawing. --------------------------------------------------------------------------------------------------------------
local g = love.graphics
local soft, strip          -- a round and a long glow, brightest in the middle
local function glows()
  local function image(w, h, light)
    local data = love.image.newImageData(w, h)
    data:mapPixel(function(x, y) return 1, 1, 1, light(x, y) end)
    return g.newImage(data)
  end
  soft = image(64, 64, function(x, y) return max(0, 1 - sqrt((x - 31.5) ^ 2 + (y - 31.5) ^ 2) / 32) ^ 1.7 end)
  strip = image(1, 32, function(_, y) return max(0, 1 - math.abs(y - 15.5) / 16) ^ 1.7 end)
end

local function glow(c, alpha, x, y, r)
  g.setBlendMode("add")
  g.setColor(c[1], c[2], c[3], alpha)
  g.draw(soft, x, y, 0, r / 32, r / 32, 32, 32)
  g.setBlendMode("alpha")
end

-- A round in flight: a shard, a worm of a few lumps, or a stub with a bright nose.
local function body(look, x, y, a, alpha)
  local c, half, size = look.color, (look.length or 0) / 2, look.size
  local dx, dy = cos(a), sin(a)
  if look.glow then glow(c, alpha * 0.8, x, y, look.glow) end
  if look.shard then
    local px, py = -dy * size, dx * size
    g.setColor(c[1], c[2], c[3], alpha)
    g.polygon("fill", x + dx * half, y + dy * half, x + px, y + py, x - dx * half, y - dy * half, x - px, y - py)
    g.setColor(1, 1, 1, alpha * 0.7)
    g.setLineWidth(1)
    g.line(x + dx * half, y + dy * half, x - dx * half * 0.6, y - dy * half * 0.6)
  elseif look.dark then
    local lumps = max(1, math.floor(half / size + 0.5) * 2)
    for pass = 1, 2 do
      if pass == 1 then g.setColor(0, 0, 0, alpha * 0.6) else g.setColor(c[1], c[2], c[3], alpha) end
      for i = 1, lumps do
        local at = lumps > 1 and half - (i - 1) / (lumps - 1) * half * 2 or 0
        local off = lumps > 1 and sin(i * 1.8 + x * 0.2) * size * 0.5 or 0
        g.circle("fill", x + dx * at - dy * off, y + dy * at + dx * off, size * (1 - (i - 1) / lumps * 0.4) + (pass == 1 and 1.2 or 0))
      end
    end
  else
    g.setColor(c[1], c[2], c[3], alpha)
    g.setLineWidth(size * 2)
    if half > 0 then g.line(x - dx * half, y - dy * half, x + dx * half, y + dy * half) end
    g.circle("fill", x + dx * half, y + dy * half, size)
    g.setColor(1, 1, 1, alpha * 0.8)
    g.circle("fill", x + dx * half, y + dy * half, size * 0.6)
  end
end

local BURST = 0.25
local function burst(look, x, y, k)
  local c, r = look.color, look.burst * (0.4 + 0.6 * sqrt(k))
  if look.dark then
    g.setColor(c[1], c[2], c[3], (1 - k) * 0.45)
    g.circle("fill", x, y, r * 0.7)
  else
    glow(c, 1 - k, x, y, r * 1.3)
    glow({ 1, 1, 1 }, 1 - k, x, y, r * 0.6)
  end
  g.setColor(c[1], c[2], c[3], 1 - k)
  g.setLineWidth(1.5)
  for i = 1, 7 do
    local a = i * 0.9 + x
    local near, far = 0.5 + 0.2 * sin(i * 5), 1 + 0.25 * sin(i * 3)
    g.line(x + cos(a) * r * near, y + sin(a) * r * near, x + cos(a) * r * far, y + sin(a) * r * far)
  end
end

local function draw_beam(p, age)
  local b, k = W.beams[p.tag], 1 - age / W.beams[p.tag].time
  if k <= 0 then return end
  local c, e = b.color, p.ends[1]
  local dx, dy = e[1] - p.x, e[2] - p.y
  local d = sqrt(dx * dx + dy * dy)
  if p.tag == "wh_warp_blast" then
    g.setLineWidth(1.5)
    for i = 1, math.floor(d / 14) do
      local t = i * 14 / d
      g.setColor(c[1], c[2], c[3], k * 0.6)
      g.circle("line", p.x + dx * t, p.y + dy * t, max(1, 5 + b.glow * 0.5 * (1 - k) + 3 * sin(i * 0.8 + age * 30)))
    end
    return glow(c, k, e[1], e[2], b.glow * 1.5)
  end
  g.setBlendMode("add")
  g.setColor(c[1], c[2], c[3], k * 0.8)
  g.draw(strip, p.x, p.y, atan2(dy, dx), d, b.glow / 16, 0, 16)
  g.setBlendMode("alpha")
  g.setColor(c[1], c[2], c[3], k)
  g.setLineWidth(b.width)
  g.line(p.x, p.y, e[1], e[2])
  g.setColor(1, 0.95, 0.9, k)
  g.setLineWidth(b.width * 0.5)
  g.line(p.x, p.y, e[1], e[2])
  glow(c, k, e[1], e[2], b.glow * 1.4)
end

local function draw_rounds(p, age)
  local look = ROUNDS[p.tag]
  for i, e in ipairs(p.ends) do
    local dx, dy, t = e[1] - p.x, e[2] - p.y, min(1, age / p.flight)
    local x, y, a = p.x + dx * t, p.y + dy * t, atan2(dy, dx)
    if look.smoke then
      local fade = age < p.flight and 1 or 1 - (age - p.flight) / look.smoke
      if fade > 0 then
        g.setColor(0.8, 0.78, 0.75, fade * 0.35)
        g.setLineWidth(look.size)
        g.line(p.x, p.y, x, y)
      end
    end
    if t < 1 then
      local w = look.wriggle and sin(age * 60 + i * 2) * look.wriggle or 0
      if look.smoke then glow({ 1, 0.6, 0.2 }, 1, x - cos(a) * 5, y - sin(a) * 5, look.size * 4) end
      body(look, x - sin(a) * w, y + cos(a) * w, a, 1)
    elseif look.burst and age < p.flight + BURST then
      burst(look, x, y, (age - p.flight) / BURST)
    end
  end
end

local FLAME = 0.5
local function draw_flame(p, age)
  local f, e, k = FLAMES[p.tag], p.ends[1], age / FLAME
  local a = atan2(e[2] - p.y, e[1] - p.x)
  for i = 1, 14 do
    local far = f.reach * i / 14 * min(1, k * 2.5)
    local side = sin(i * 7.3 + p.x + age * 9) * far * 0.2
    local heat = max(0, 1 - i / 14 - k * 0.5)
    glow({ f.color[1], min(1, f.color[2] + heat * 0.5), f.color[3] + heat * 0.4 }, (1 - k) * 0.75,
      p.x + cos(a) * far - sin(a) * side, p.y + sin(a) * far + cos(a) * side, 7 + far * 0.24)
  end
end

local function draw_scream(p, age)
  local k = age / p.total
  g.setLineWidth(2)
  for i = 0, 2 do
    g.setColor(0.7, 0.55, 1, (1 - k) * (0.5 - i * 0.14))
    g.circle("line", p.x, p.y, max(1, p.reach * sqrt(k) - i * 14))
  end
end

-- One shot: where it leaves, where it ends, and how it gets there.
QM.Particles.register("wh_shot", {
  top = true, live = true, setup = function() end,
  draw = function(p)
    local age, flash = p.total - p.lifeSpan, FLASHES[p.tag]
    if not soft then glows() end
    if p.boom then burst(FLIGHTS[p.boom], p.x, p.y, min(1, age / BURST))
    elseif W.beams[p.tag] then draw_beam(p, age)
    elseif ROUNDS[p.tag] then draw_rounds(p, age)
    elseif FLAMES[p.tag] then draw_flame(p, age)
    elseif p.tag == "wh_psychic_scream" then draw_scream(p, age) end
    if flash and age < (flash[3] or 0.08) then glow(flash[1], 1 - age / (flash[3] or 0.08), p.x, p.y, flash[2] * 1.5) end
    g.setColor(1, 1, 1)
  end,
})

QM.Particles.register("wh_smoke", {
  live = true, setup = function(p) p.lifeSpan = 0.9 end,
  draw = function(p)
    local k = p.lifeSpan / 0.9
    g.setColor(0.75, 0.73, 0.7, max(0, k) * 0.35)
    g.circle("fill", p.x, p.y, 4 + (1 - k) * 8)
    g.setColor(1, 1, 1)
  end,
})

-- Rides on the game's own round in flight.
QM.Particles.register("wh_flight", {
  top = true, live = true, setup = function(p) p.lifeSpan, p.age = 6, 0 end,
  update = function(p, dt)
    local round, look = p.round, FLIGHTS[p.tag]
    p.age = p.age + dt
    if round.bounce == 1 or round.walled == 1 or round.lifeSpan <= 0 then p.lifeSpan = -1 return end
    if round.x ~= p.lx or round.y ~= p.ly then
      p.angle = atan2(round.y - (p.ly or round.y), round.x - (p.lx or round.x))
      p.lx, p.ly = round.x, round.y
    end
    local side = look.corkscrew and sin(p.age * 22) * look.corkscrew * min(1, p.age * 4)
      or look.wriggle and sin(p.age * 40) * look.wriggle or 0
    p.x, p.y = round.x - sin(p.angle) * side, round.y + cos(p.angle) * side
    if look.smoke and p.age > 0.08 then QM.Particles.spawn("wh_smoke", p.x + randNbr(5) - 3, p.y + randNbr(5) - 3) end
  end,
  draw = function(p)
    if (p.x - p.fromx) ^ 2 + (p.y - p.fromy) ^ 2 < p.muzzle ^ 2 then return end
    if not soft then glows() end
    body(FLIGHTS[p.tag], p.x, p.y, p.angle or 0, 1)
    g.setColor(1, 1, 1)
  end,
})

QM.Decals.register("wh_scorch", { image = "burnedSpot" })

local function spawn_shot(tag, x, y, ends, flight, seconds)
  local p = QM.Particles.spawn("wh_shot", x, y)
  p.tag, p.ends, p.flight, p.total, p.lifeSpan = tag, ends, flight, seconds, seconds
  return p
end

-- A shot. ---------------------------------------------------------------------------------------------------------------
-- CUSTOM: takes away the flash and sparks the game has just made, or moves them to the muzzle, since they are where its own rifles end.
-- A helper: flash = "none", an image or a place on a weapon.
local AT = { muzzleFlash = 44, muzzleSpark = 30 }
local function flash(s, keep, a, out, left)
  local list = player.particles
  for i = #list, max(1, #list - 12), -1 do
    local p = list[i]
    if AT[p.typez] and not p.wh_moved and math.abs(p.x - s.x) < 40 and math.abs(p.y - s.y) < 40 then
      if keep then
        local on = out - AT[p.typez]
        p.x, p.y, p.wh_moved = p.x + cos(a) * on + sin(a) * left, p.y + sin(a) * on - cos(a) * left, true
      else table.remove(list, i) end
    end
  end
end

-- Where a shot ends: in him, or past him to one side.
local function ending(s, target, hit, spread)
  local a, d = atan2(target.y - s.y, target.x - s.x), distance(s, target)
  if hit == false then
    a = a + (randNbr(2) == 1 and 1 or -1) * (14 + randNbr(26)) / max(d, 60)
    d = d + randNbr(140)
  end
  if spread then a = a + (randNbr(201) - 101) / 100 * spread end
  return { s.x + cos(a) * d, s.y + sin(a) * d }, d
end

--- The picture of one shot from a muzzle at somebody. hit = false: past him. tag is the weapon's.
function M.shot(tag, x, y, target, hit)
  local look, beam = ROUNDS[tag], W.beams[tag]
  local other = FLAMES[tag] and FLAME or tag == "wh_psychic_scream" and 0.6
  if not (look or beam or other or FLASHES[tag]) then return end
  local ends, reach, from = {}, 0, { x = x, y = y }
  for i = 1, look and look.count or 1 do ends[i], reach = ending(from, target, hit, look and look.spread) end
  local flight = reach / 2000
  local seconds = beam and beam.time or look and flight + max(BURST, look.smoke or 0) or other or 0
  local p = spawn_shot(tag, x, y, ends, flight, max(seconds, FLASHES[tag] and FLASHES[tag][3] or 0.08))
  p.reach = reach
  if SCORCH[tag] then QM.Decals.add("wh_scorch", ends[1][1], ends[1][2], math.rad(randNbr(360)), SCORCH[tag]) end
  return p
end
local function show(s, target, hit, tag)
  local a = atan2(target.y - s.y, target.x - s.x)
  local out, left = muzzle(s, tag)
  out = min(out, distance(s, target) * 0.8)
  local x, y = s.x + cos(a) * out + sin(a) * left, s.y + sin(a) * out - cos(a) * left
  flash(s, FLASHES[tag] == nil, a, out, left)
  local p = M.shot(tag, x, y, target, hit)
  if p and tag == "wh_psychic_scream" then p.reach = s.weapon.range end
end

-- CUSTOM: a flame in a soldier's hands. QuarterMaster has one for a vehicle's turret, and the game's flamethrower is a buff
-- that reaches 300 and burns friends. A helper: flame = { range, cone } on a weapon kind, as a turret's gun has it.
local function flame(s, target, reach)
  local d = min(distance(s, target), reach)
  local a = atan2(target.y - s.y, target.x - s.x)
  QM.Fire.spray({ x = s.x, y = s.y, rotation = a - pi / 2, faction = s.faction, by = s },
    { range = reach * 1.2, cone = 16, width = 8, chance = 40, friendly = false, flash = false })
  QM.Fire.start(s.x + cos(a) * d + randNbr(30) - 15, s.y + sin(a) * d + randNbr(30) - 15, { size = 3, time = 6 })
end

-- It hits every enemy in range. The one he aimed at has had the game's own shot already.
local function scream(s, target)
  for _, e in ipairs(player.deployedTroops) do
    if e ~= target and e.faction ~= s.faction and e.dead == 0 and e.health > 10 and distance(s, e) < s.weapon.range then
      QM.Damage.deal(e, randNbr(s.weapon.damage), { kind = "scream", by = s, weapon = s.weapon.tag })
    end
  end
end

--- A plasma gun gets too hot: it burns whoever holds it and has to be cleared.
function M.overheat(s)
  s.weapon.jammed = 1
  floatyText(s, "Overheated!")
  for _ = 1, 8 do QM.Particles.spawn("wh_smoke", s.x + randNbr(24) - 12, s.y + randNbr(24) - 12) end
  QM.Sounds.play("steamSound", 0.8)
  QM.Damage.deal(s, 10 + randNbr(20), { kind = "overheat" })
end

QM.Events.on("soldier_fired", function(s, target, hit)
  local w = s.weapon
  local tag = w.tag
  if not target or tag:sub(1, 3) ~= "wh_" then return end
  show(s, target, hit, tag)
  if FLAMES[tag] then
    flame(s, target, FLAMES[tag].reach)
  elseif tag == "wh_psychic_scream" then
    scream(s, target)
  elseif tag == "wh_plasma_gun" then
    if randNbr(15) == 1 then M.overheat(s) end
  elseif tag == "wh_deffgun" and w.ammo == w.maxAmmo - 1 then
    -- The first shot after loading says how many there are, and they all go at once.
    local n
    repeat n = 3 + randNbr(33) until n ~= w.wh_last
    w.ammo, w.wh_last, s.currentROF = n, n, n
  end
end, "mud_and_blood_40000")

-- The game marks a miss with a bullet's line and a splash of dirt. Ours have shown where they went.
local game_miss = smallArmMiss
function smallArmMiss(shooter, target, angle)
  local tag = shooter.weapon.tag
  if W.beams[tag] or ROUNDS[tag] or FLASHES[tag] == false then return end
  return game_miss(shooter, target, angle)
end

-- CUSTOM: QuarterMaster fires at whatever a soldier sees. A helper: reach = 130 or { 200, 900 } on a weapon kind.
local melee_only = __qm_wk_melee_only
function __qm_wk_melee_only(s, target)
  if melee_only(s, target) then return true end
  local far = REACH[s.weapon.tag]
  if not far then return false end
  far = far * (W.army.rule(s).range or 1)
  local d = distance(s, target)
  if d <= far and d >= (NEAREST[s.weapon.tag] or 0) then return false end
  s.temporaryStop, s.aim = 0, 0
  return true
end

-- Rounds. ---------------------------------------------------------------------------------------------------------------
local function pick_round(s, target, tag)
  if tag == "missile_launcher" and (not target.weapon or target.wh and (target.wh.armour or 0) >= 2) then return "krak_missile" end
  -- A creature's gun is always full, and its rounds are counted in creature.rounds after each shot.
  local left = s.creature and (s.creature.rounds and s.creature.rounds[1] or 2) - 1 or s.weapon and s.weapon.ammo or 0
  if tag == "rupture_cannon" and left > 0 then return "rupture_tick" end
  return tag
end

-- CUSTOM: ordnance from a weapon strays by up to (100 - skill) pixels at any distance. Ours strays less the closer the
-- target is, by the weapon's range. A helper: the ordnance's own `scatter` in place of that, when it has one.
for _, name in ipairs({ "launch", "launchFlat" }) do
  local launch = QM.Ordnance[name]
  QM.Ordnance[name] = function(s, ordnance, x, y, target)
    local tag = ours(ordnance.id)
    local look = tag and FLIGHTS[tag]
    if not look then return launch(s, ordnance, x, y, target) end
    if target and s.weapon then
      local k, d = (look.stray or 0) / s.weapon.range, max(1, distance(s, target))
      local along = look.row and look.row * (s.weapon.ammo % 3 - 1) / d or 0
      x = target.x + (x - target.x) * k * d + (target.x - s.x) * along
      y = target.y + (y - target.y) * k * d + (target.y - s.y) * along
      tag = pick_round(s, target, tag)
      ordnance, look = QM.Ordnance.byId[ID .. tag], FLIGHTS[tag]
    end
    local round = launch(s, ordnance, x, y, target)
    round.trail = ""
    local p = QM.Particles.spawn("wh_flight", round.x, round.y)
    p.tag, p.round, p.fromx, p.fromy = tag, round, round.x, round.y
    p.muzzle = s.weapon and muzzle(s, s.weapon.tag) or 0
    return round
  end
end

QM.Events.on("ordnance_blast", function(id, x, y)
  local tag = ours(id)
  local look = tag and FLIGHTS[tag]
  if not look then return end
  if look.burst then spawn_shot(tag, x, y, {}, 0, BURST).boom = tag end
  if not SHAKES[tag] then screenShake, screenShakeTimer = 0, 0 end
end, "mud_and_blood_40000")

-- Runs before army.lua's, which reads the weapon and the penetration from the source.
QM.Damage.on(function(s, amount, source)
  local tag
  if source.kind == "melee" and source.by and source.by.weapon and not source.by.creature then
    source.weapon = M.blade(source.by)
    tag = source.weapon:match("^wh_(.+)")
  elseif source.kind == "blast" then
    tag = ours(source.weapon)
    source.pen = source.pen or PENETRATION[tag]
  end
  if LEAVES[tag] and amount > 0 then QM.Buffs.give(s, ID .. LEAVES[tag]) end
end, "mud_and_blood_40000:weapons")

-- The game gives some of its enemies an Iron Cross, which helps everybody near them, or a camouflage net to put up.
W.on("soldier_in", function(s) s.ironCross, s.ironCrossSave, s.lootNet = 0, 0, 0 end, "weapons")

W.on("ready", function()
  -- What is thrown, as large as the game's own grenades.
  for name, k in pairs({ frag_grenade = 0.58, krak_grenade = 0.58, smoke_grenade = 0.58, gas_grenade = 0.58, stikkbomb = 0.42 }) do
    local o = QM.Ordnance.byId[ID .. name]
    local image = o and _G[o.sprite]
    if image then QM.Sprites.setScale(image, k) end
  end
end, "weapons")

-- In his hands. ---------------------------------------------------------------------------------------------------------
-- The picture from the side fills a card on a page, and is far too large for whoever reloads, takes cover or strikes with it. It is made
-- smaller round the hand that holds it, for as long as there is a battle.
local function in_hands(on)
  for id, held in pairs(HELD) do
    local image, k = rawget(_G, "side_wh_" .. id), held.side
    if image and k < 1 then QM.Sprites.setTransform(image, on and { offset = { (held.blade and 80 or 64) * (1 - k), (held.blade and 50 or 60) * (1 - k) }, draw_size = { 100 * k, 100 * k } } or nil) end
  end
end
W.on("battle_start", function() in_hands(true) end, "weapons")
W.on("battle_over", function() in_hands(false) end, "weapons")
QM.Events.on("battle_end", function() in_hands(false) end, "mud_and_blood_40000:hands_of_soldiers")

-- Hand to hand. ---------------------------------------------------------------------------------------------------------
--- The tag of what he fights hand to hand with: his weapon, or the second one his unit carries.
function M.blade(s)
  local held = QM.Weapons.get(s.weapon.tag)
  if held and held.ranged == false then return s.weapon.tag end
  local unit = s.wh and (s.wh.character and W.units[s.wh.character] or W.units[s.wh.unit])
  local second = unit and unit.also and "wh_" .. unit.also[1]
  local keys = second and QM.Weapons.get(second)
  return keys and keys.ranged == false and second or s.weapon.tag
end

-- A round that armour on foot sends off: sparks where it struck, a sound, and now and then the words. A vehicle has its own.
local told = setmetatable({}, { __mode = "k" })
W.on("bounced", function(s, source)
  local by = source.by
  if s.faction ~= "allied" and s.flagged <= 0 or not by or by.x > 9999 then return end
  local a = math.atan2(by.y - s.y, by.x - s.x)
  for _ = 1, 3 do
    local p = {}
    addParticle(p, "muzzleSpark", s.x + math.cos(a) * 12, s.y + math.sin(a) * 12, a - math.pi / 2 + (love.math.random() - 0.5) * 2)
    table.insert(player.topParticles, p)
  end
  W.sounds.at("metalHit" .. love.math.random(6), s, 0.6, 1.3)
  if W.now() - (told[s] or -99) > 8 then
    told[s] = W.now()
    floatyText(s, "It bounces off")
  end
end, "weapons")

-- CUSTOM: QuarterMaster reads the melee keys of the gun in his hands. A helper: melee = "<weapon>" on a class or soldier.
for _, name in ipairs({ "damage", "skill", "defense" }) do
  local key = "__qm_wk_melee_" .. name
  local held = _G[key]
  _G[key] = function(s) return held({ weapon = { tag = M.blade(s) } }) end
end

return M
