-- What Free Play's pages share: the frame with the day and the money, the line that says what came of something, and rows
-- for people, prices and causes.
local W = _G.MnB40k
local UI = W.ui
local g = love.graphics
local X = { BOTTOM = 604 }                -- the line about what came of it stands below

function X.play() return W.freeplay.play end
function X.thrones(n) return ("%d Thrones"):format(n) end
function X.days(n) return n < 0.0625 and "1 hour" or n < 0.95 and ("%d hours"):format(math.floor(n * 24 + .5)) or n < 1.05 and "1 day" or (n < 9.95 and "%.1f days" or "%.0f days"):format(n) end
function X.whole_days(n) return n == 1 and "1 day" or n .. " days" end
function X.upper(s) return (s:gsub("^%l", string.upper)) end
--- An id as words: "field_medic" is "Field medic".
function X.words(id) return X.upper((id:gsub("_", " "))) end
function X.unit(id) return W.units[id] and W.units[id].name or X.words(id) end

--- A page of a game that has one: draw(f, data). It leaves again when the game is gone.
function X.page(id, def)
  local draw = def.draw
  function def.draw(data)
    local P = X.play()
    local f = P and P.game()
    if not f then return UI.back() end
    draw(f, data, P)
  end
  local back, enter = def.back, def.enter
  if back then function def.back(data) return not X.play().leaving and back(data) end end
  function def.enter(data)
    local P = X.play()
    local f = P and P.game()
    if enter and f then enter(f, data, P) end
  end
  UI.page(id, def)
end
function X.frame(f, title) UI.frame(title, ("Day %d     %s"):format(f.turn, X.thrones(f.money))) end
function X.open(id, data)
  data = data or {}
  data.army = X.play().army(X.play().game())
  X.play().said = nil
  UI.open(id, data)
end

--- What the last thing you did has changed, in two lines above the bottom.
function X.said()
  local col, list = UI.colors, X.play().said or {}
  local text, bad, money = {}, false, 0
  for _, l in ipairs(list) do
    if l.money then money = money + l.money else text[#text + 1], bad = l.text, bad or l.bad end
  end
  if money ~= 0 then text[#text + 1] = (money > 0 and "You get %d Thrones." or "You pay %d Thrones."):format(math.abs(money)) end
  if text[1] then UI.paragraph(table.concat(text, " "), UI.L, X.BOTTOM + 6, 1200, 17, bad and col.bad or col.on, "left", 42) end
end

--- A button that says in a tip why it can't be pressed, or what it does. can: true, or a sentence.
function X.button(label, x, y, w, h, can, run, tip, more)
  more = more or {}
  local off = can ~= true and can ~= nil
  if UI.button(label, x, y, w, h, { state = off and "off" or more.state, name = more.name, run = run }) and (tip or type(can) == "string") then
    UI.tip(more.title or label, type(can) == "string" and can or tip or "")
  end
end
function X.heading(text, x, y, w) UI.title(text, x, y, w, 20) return y + 32 end
--- { text, n } lines, with what they add in front.
function X.causes(list, x, y, w, bottom)
  for i, c in ipairs(list) do
    local tall = UI.height(c.text, w - 54, 16)
    if y + tall > bottom then UI.text(("And %d more."):format(#list - i + 1), x + 54, y, w - 54, 16, UI.colors.label) return y + 20 end
    UI.text(("%+d"):format(c.n < 0 and math.ceil(c.n - .5) or math.floor(c.n + .5)), x, y, 44, 16, c.n < 0 and UI.colors.bad or UI.colors.on, "right")
    y = UI.paragraph(c.text, x + 54, y, w - 54, 16) + 3
  end
  return y
end

function X.state(f, p)
  local F = W.freeplay
  if p.state == "taken" then return "Prisoner on " .. F.place_name(f, p.held), true end
  if p.at == "away" then return "Away with a job of his own" end
  if p.waits then return "Waits on " .. F.place_name(f, p.at) end
  if p.at then return (F.runs_business(f, p) and "Runs your business on " or "Guards ") .. F.place_name(f, p.at) end
  if p.state == "wounded" then return "Wounded for " .. X.whole_days(math.max(1, math.ceil(p.back - f.turn))), true end
  if F.useless(f, p) then return "Has no experience yet" end
  return "Fit"
end
--- Somebody in a list: his picture, his name, what he is, how he is.
function X.person(f, p, x, y, w, h, state, more)
  local col = UI.colors
  UI.box(x, y, w, h, state)
  if W.units[p.unit] then UI.portrait(W.units[p.unit], x + 5, y + 5, h - 10, h - 10, X.play().origin(f, W.units[p.unit])) end
  local tx, tw = x + h + 6, w - h - 14
  UI.text(p.you and p.name .. ", you" or p.name, tx, y + 4, tw, 17, (p.companion or p.you) and col.on or nil)
  UI.text(X.unit(p.unit) .. ", rank " .. p.rank, tx, y + 25, tw, 15, col.label)
  local text, bad = X.state(f, p)
  if h > 62 then UI.text(text .. (more and ". " .. more or ""), tx, y + 44, tw, 15, bad and col.bad or more and col.on or col.label) end
end
--- What you are to somebody, in a word, and as a bar from the middle.
local WORDS = { { -60, "Hated" }, { -25, "Disliked" }, { -8, "Not trusted" }, { 8, "A stranger" }, { 25, "Respected" }, { 55, "Liked" }, { 999, "Trusted" } }
function X.thinks(n) for _, w in ipairs(WORDS) do if n < w[1] then return w[2] end end end
function X.opinion(n, x, y, w)
  local col, mid = UI.colors, x + w / 2
  UI.color(col.dark)
  g.rectangle("fill", x, y, w, 9)
  UI.color(n < 0 and col.bad or col.fill)
  local long = (w / 2 - 1) * math.min(1, math.abs(n) / 100)
  g.rectangle("fill", n < 0 and mid - long or mid, y + 1, long, 7)
  UI.color(col.light)
  g.rectangle("fill", mid - 1, y - 2, 2, 13)
end
return X
