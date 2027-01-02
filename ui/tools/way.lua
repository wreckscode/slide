-- The way to the nearest in WoW Forever: who counts, how far and in which direction, the row on the map, the wave of a row of pictures.
local function is(what, got, want)
    print((got == want and "ok\t" or "FAIL\t") .. "way " .. what .. (got == want and "" or ": " .. tostring(got) .. " ~= " .. tostring(want)))
end
geterrorhandler = function() return function(text) print("FAIL way " .. tostring(text)) end end
local horde, level = UnitFactionGroup, UnitLevel
UnitFactionGroup = function() return "Horde", "Horde" end
ns.STANDS = table.concat({"1:1700:-4400:2:r:Near", "1:1650:-4400:1:r:Of the others", "1:1600:-4000:0:r:Far", "0:1600:-4400:0:r:Another continent",
    "1:1600:-4500:2:c1/5:For beginners", "1:1600:-4700:2:c1/60:For everybody", "1:1600:-4450:2:c2/60:Another class", "1:1605:-4400:2:f1,g17020:Cheap food", "1:1650:-4400:2:f45,w45:Good food", "1:1610:-4400:2:p164/150:Journeyman", "1:1700:-4400:2:p164/300:Artisan", "1:1620:-4400:2:p171/300:Alchemist"}, "\n") .. "\n"
UnitClass = function() return "Warrior", "WARRIOR", 1 end
fire("PLAYER_LOGIN") fire("PLAYER_ENTERING_WORLD") tick(1)
UnitLevel = function() return 20 end
W.facing = 0
local one, yards = ns.nearest("r")
is("the nearest of your side", one and one.name, "Near")
is("how far", yards, 100)
is("a trainer who still has something for you", (ns.nearest("c") or {}).name, "For everybody")
is("nobody", ns.nearest("s"), nil)
ns.startWay("r")
is("the golden mark of the game", W.waypoint ~= nil, true)
local left, turn = ns.wayLeft("r")
is("yards left", left, 100)
is("north, and you look north", math.abs(turn) < 0.001, true)
W.facing = math.pi / 2 -- to the west
left, turn = ns.wayLeft("r")
is("you look west: it is to the right", math.abs(turn + math.pi / 2) < 0.001, true)
W.stands = {1696, -4400, 1}
is("there: it ends", ns.wayLeft("r"), nil)
is("and takes its mark along", W.waypoint, nil)
W.stands, W.facing = {1600, -4400, 1}, 0
ns.startWay("r")
local own = UiMapPoint.CreateFromCoordinates(1, 0.1, 0.1)
W.waypoint = own
ns.endWay()
is("a mark you set yourself stays", W.waypoint, own)
W.waypoint = nil
-- Asked for on the map, where nobody looks again: it ends by itself.
local function later() for _, call in ipairs(timers) do if every[call] == 0.5 and debug.getinfo(call).source:find("Way.lua") then call() end end end
ns.startWay("r") later()
is("on the way: the mark stands", W.waypoint ~= nil and ns.wayLeft("r") ~= nil, true)
W.stands = {1696, -4400, 1} later()
is("there: the mark goes", W.waypoint, nil)
W.stands = {1600, -4400, 1}
is("and nothing leads there later", ns.wayLeft("r"), nil)
ns.startWay("r") W.waypoint = nil later()
is("the mark taken off the map: the way ends", ns.wayLeft("r"), nil)
ns.startWay("r") W.waypoint = own later()
is("your own mark instead: it ends, yours stays", ns.wayLeft("r") == nil and W.waypoint == own, true)
W.waypoint = nil
-- A word in the chat that leads to the trainer.
local isOn = ns.isOn
ns.isOn = function(key) return key == "chat" or isOn(key) end
local link = ns.atYourTrainer("c"):match("|H(.-)|h%[your\194\160trainer%]|h")
GameTooltip.AddLine = function(self, text) self.lines[#self.lines + 1] = text end
GameTooltip.AddDoubleLine = function(self, left, right) self.lines[#self.lines + 1] = left .. " | " .. right end
local function tip(done) GameTooltip.lines = {} ns.tipWord(ChatFrame1, link, done) return table.concat(GameTooltip.lines, " / "):gsub("|T.-|t", "+") end
is("the word says who", (tip()), "Class trainer / For everybody | 300 yd / Click to show the way")
ns.clickWord(link)
is("a click marks the trainer", W.waypoint ~= nil and ns.wayLeft("c"), 300)
is("and says so", (tip(true)), "Class trainer / + For everybody | 300 yd")
local function above()
    ns.frameGroups.needs.update()
    for _, one in ipairs(allobjs) do if one.from == "The way" and one.shown then return one end end
end
is("it stands above your character", above() and above().tip, "Class trainer")
ns.saved.needsWay = false
is("not if you don't want it", above(), nil)
is("the mark stays", W.waypoint ~= nil, true)
ns.saved.needsWay = true
above().scripts.PostClick(above(), "LeftButton", false)
is("a click on it ends the way", above() == nil and W.waypoint == nil, true)
ns.endWay()
W.stands = nil
is("in a dungeon", (tip()), "Class trainer / Only outside of instances")
ns.isOn = function() return false end
is("without our chat it is a plain word", ns.atYourTrainer("c"), "at your trainer")
ns.isOn = isOn
is("no place, no way", ns.nearest("r"), nil)
W.stands = {1600, -4400, 1}
UnitLevel = function() return 60 end
is("food for your level", ns.nearest("f").name, "Good food")
is("who sells a reagent", ns.nearest("g17020").name, "Cheap food")
is("a reagent nobody sells", ns.nearest("g17031"), nil)
GetProfessions = function() return 1 end
local skill = 200
GetProfessionInfo = function() return "Blacksmithing", 1, skill, 300, 0, 0, 164 end
is("a trainer who still teaches you something", ns.nearest("p164").name, "Artisan")
skill = 20
is("a beginner goes to the nearest", ns.nearest("p164").name, "Journeyman")
UnitLevel = function() return 3 end
is("a beginner eats what is there", ns.nearest("f").name, "Cheap food")
UnitFactionGroup, UnitLevel = horde, level

-- The wave: they make room for each other, also when the game has placed them a fraction beside each other.
do
    local on = CreateFrame("Frame", nil, UIParent)
    on:SetSize(400, 40) on:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 300, 100)
    local icons = {}
    for i = 1, 9 do icons[i] = CreateFrame("Button", nil, on) icons[i]:SetSize(30, 30) end
    local seen
    local row row = {on = on, inside = UIParent, rest = function() end, read = function()
        row.along, row.away = "x", "up" -- only now, as with the micro menu
        local list = {}
        for i, icon in ipairs(icons) do list[i] = {frame = icon, x = i * 40, y = 20 + (i % 2) * 0.6, wide = 30, high = 30} end
        seen = list
        return list
    end}
    local wave = ns.wave(row)
    local cursor = GetCursorPosition
    local left, low = on:GetRect()
    GetCursorPosition = function() return (left + 200) * on:GetEffectiveScale(), (low + 20) * on:GetEffectiveScale() end
    wave.come()
    for _ = 1, 30 do for _, o in ipairs(allobjs) do local f = o.scripts.OnUpdate if f and o.shown and debug.getinfo(f).source:find("Wave.lua") then f(o, 0.02) end end end
    is("the one under the mouse is the largest", math.abs(seen[5].now - 1.4) < 0.01, true)
    is("and stays there", math.abs(seen[5].nowX - 200) < 0.5, true)
    local even = true
    for i = 2, 9 do
        local free = seen[i].nowX - seen[i - 1].nowX - 15 * (seen[i].now + seen[i - 1].now)
        even = even and math.abs(free - 10) < 1
    end
    is("the room between them stays the same", even, true)
    GetCursorPosition = cursor
end
