-- The start of Free Play: who you were, four questions about your past, names, and how rough it is. And its end.
local W = _G.MnB40k
local UI = W.ui
local X = require("mud_and_blood_40000/pages/freeplay_parts")

local HARSH = {
  { "Gentle", "Whoever fights you brings about a sixth fewer troops than usual." }, { "Normal", "Whoever fights you brings as many troops as you'd expect." }, { "Harsh", "Whoever fights you brings a fifth more troops, and better ones." },
}
local LIVES = {
  { "You survive", "When you go down for good in a battle, you're badly wounded and live." }, { "An heir", "When you die, the best of your crew leads the others, with the same ship and the same enemies.", heir = true },
  { "One life", "When you die, that's the end of the game.", one_life = true },
}

local function list()
  local out = {}
  for id, b in pairs(W.data("freeplay").backgrounds) do if W.freeplay.BACKGROUNDS[id] then out[#out + 1] = { id = id, nr = b.nr, name = b.name, text = b.text } end end
  table.sort(out, function(a, b) return a.nr < b.nr end)
  return out
end
-- "Cadian Shock Trooper (4)", for everybody he starts with.
local function people(rule)
  local out = {}
  for _, c in ipairs(rule.crew) do out[#out + 1] = ("%s (%d)"):format(X.unit(c[1]), c[2]) end
  return table.concat(out, ", ")
end
local function skills(rule, answers)
  local F, sum = W.freeplay, {}
  for id, n in pairs(rule.skills or {}) do sum[id] = n end
  for i, a in ipairs(answers) do for id, n in pairs(F.QUESTIONS[i][a + 1][2]) do sum[id] = (sum[id] or 0) + n end end
  local out = {}
  for _, id in ipairs(F.World.sorted(sum)) do out[#out + 1] = X.words(id) .. " " .. sum[id] end
  return table.concat(out, ", ")
end

UI.page("freeplay_start", {
  enter = function(data)
    data.list = list()
    data.at, data.answers, data.harsh, data.life, data.name, data.ship = 1, { 1, 1, 1, 1 }, 2, 1, "", ""
  end,
  draw = function(data)
    local F = W.freeplay
    local b = data.list[data.at]
    local rule = F.BACKGROUNDS[b.id]
    UI.theme(rule.army or "guard")
    local col, y = UI.colors, 84
    UI.frame("FREE PLAY", "One ship and a crew, in a world that goes on without you.")
    UI.panel(UI.L, y, 330, UI.BOTTOM - y)
    UI.title("WHO YOU WERE", UI.L + 18, y + 10, 294, 21)
    UI.list(#data.list, UI.L + 12, y + 44, 306, UI.BOTTOM - y - 54, 38, function(i, x, ry, w, h, hot)
      UI.box(x, ry, w, h, i == data.at and "on" or hot and "hot" or nil)
      UI.text(data.list[i].name, x + 10, ry, w - 20, 16, i == data.at and col.on or nil, "left", h)
    end, { name = "past", gap = 4, run = function(i) data.at = i end })

    local x, w = 386, 430
    UI.panel(x, y, w, UI.BOTTOM - y)
    UI.portrait(W.units[rule.unit], x + 18, y + 14, 92, 92, rule.origin or "cadian")
    UI.title(b.name, x + 124, y + 14, w - 142, 22)
    UI.text(X.unit(rule.unit), x + 124, y + 70, w - 142, 16, col.label)
    local ty = UI.paragraph(b.text, x + 18, y + 118, w - 36, 16, nil, "left", 200) + 12
    local ship = W.data("freeplay").ships[rule.ship]
    ty = UI.row("Your ship", ship.name, x + 18, ty, w - 36, 16) + 2
    ty = UI.row("Money", X.thrones(rule.money), x + 18, ty, w - 36, 16) + 2
    ty = UI.row("You start at", F.place_name(nil, rule.at), x + 18, ty, w - 36, 16) + 6
    ty = UI.paragraph("With you: " .. people(rule) .. ".", x + 18, ty, w - 36, 16, col.label) + 4
    ty = UI.paragraph("You're good at: " .. skills(rule, data.answers) .. ".", x + 18, ty, w - 36, 16, col.label) + 4
    UI.paragraph(rule.hunt and X.upper(rule.hunt[1]) .. " will come looking for you." or "Nobody is after you yet.", x + 18, ty, w - 36, 16, col.label)

    x, w = 832, UI.R - 832
    UI.panel(x, y, w, UI.BOTTOM - y)
    local ix, iw = x + 18, w - 36
    y = y + 14
    y = UI.field("Your name", data.name, ix, y, iw, function(t) data.name = t end, "Anybody", 22) and y + 40 or y + 40
    UI.field("Ship's name", data.ship, ix, y, iw, function(t) data.ship = t end, ship.name, 20)
    y = y + 48
    for i, q in ipairs(F.QUESTIONS) do
      UI.text(q[1], ix, y, iw, 16, col.label)
      local texts = {}
      for k = 2, #q do texts[k - 1] = q[k][1] end
      UI.dropdown(nil, texts, data.answers[i], ix, y + 22, iw, function(n) data.answers[i] = n end, { name = "question " .. i })
      y = y + 66
    end
    y = y + 6
    local function step(of, key) return data[key] > 1 and function() data[key] = data[key] - 1 end, data[key] < #of and function() data[key] = data[key] + 1 end end
    local less, more = step(HARSH, "harsh")
    UI.stepper("The world is", HARSH[data.harsh][1], ix, y, iw, less, more)
    UI.paragraph(HARSH[data.harsh][2], ix, y + 38, iw, 15, col.label, "left", 40)
    y = y + 84
    less, more = step(LIVES, "life")
    UI.stepper("If you die", LIVES[data.life][1], ix, y, iw, less, more)
    UI.paragraph(LIVES[data.life][2], ix, y + 38, iw, 15, col.label, "left", 44)
    UI.button("BEGIN", UI.R - 240, 666, 240, 46, { state = "main", run = function()
      X.play().begin({ background = b.id, seed = love.math.random(2147483646), name = data.name ~= "" and data.name or nil, ship = data.ship ~= "" and data.ship or nil,
        answers = { unpack(data.answers) }, harsh = data.harsh, heir = LIVES[data.life].heir, one_life = LIVES[data.life].one_life })
    end })
  end,
})

-- The end: what became of everybody.
local HOW = { retired = "YOU STOPPED FLYING", dead = "YOU DIED" }
X.page("freeplay_over", {
  back = function() X.play().save() UI.out() return true end,
  draw = function(f, data, P)
    local o, col = f.over, UI.colors
    UI.frame(HOW[o.how] or "THE END", ("Day %d"):format(o.day))
    UI.paragraph(o.how == "dead" and ("You were in command of the %s, and it ended on day %d: you %s."):format(f.ship.name, o.day, o.words or "were killed")
      or ("You sold the %s's last cargo on day %d, with %s in your pocket. This is what became of the others."):format(f.ship.name, o.day, X.thrones(o.money)), UI.L, 84, 1200, 18, nil, "left", 46)
    local parts = { { "YOUR PEOPLE", o.people, "Nobody who sailed with you for long is still alive to tell about it." }, { "THE PLACES", o.places, "Nothing on any of the worlds is different because of you." }, { "THE WAR", o.war } }
    for i, part in ipairs(parts) do
      local x, w = UI.L + (i - 1) * 405, 390
      UI.panel(x, 138, w, UI.BOTTOM - 138)
      UI.title(part[1], x + 20, 150, w - 40, 22)
      if #part[2] == 0 then UI.paragraph(part[3] or "", x + 20, 190, w - 40, 16, col.label) end
      UI.list(#part[2], x + 20, 190, w - 36, UI.BOTTOM - 200, 46, function(n, lx, ly, lw) UI.paragraph(X.upper(part[2][n]), lx, ly, lw, 16, nil, "left", 44) end, { name = "end " .. i })
    end
    UI.text(("Battles won: %d, lost: %d. Jobs done: %d. Refugees who left your ship alive: %d."):format(f.count.wins, f.count.losses, f.count.jobs, f.count.refugees), 146, 676, 800, 16, col.label)
    UI.button("A NEW GAME", UI.R - 240, 666, 240, 46, { state = "main", run = P.drop })
  end,
})
