-- The tooltip of a player as the game builds it: emptied, our lines, those of the game that ours don't say, then what comes after.
-- FOREVER=1: level, race and class are one line of the game there. SHOTS=folder/ draws the kinds beside each other.
local function is(what, got, want)
    print((got == want and "ok\t" or "FAIL\t") .. (W.forever and "Forever " or "") .. "tooltip " .. what .. (got == want and "" or ": " .. tostring(got) .. " ~= " .. tostring(want)))
end
geterrorhandler = function() return function(text) print("FAIL tooltip " .. tostring(text)) end end
local T = GameTooltip
local left, right, count, least, foot = {}, {}, 0, 0, 0
for i = 1, 14 do
    left[i], right[i] = i == 1 and GameTooltipTextLeft1 or T:CreateFontString(), T:CreateFontString()
    _G["GameTooltipTextLeft" .. i], _G["GameTooltipTextRight" .. i] = left[i], right[i]
    left[i]:SetFontObject(i == 1 and GameTooltipHeaderText or GameTooltipText)
    right[i]:SetFontObject(GameTooltipText)
    if i > 1 then
        left[i]:ClearAllPoints()
        left[i]:SetPoint("TOPLEFT", left[i - 1], "BOTTOMLEFT", 0, -2)
    end
end
function T:NumLines() return count end
function T:SetMinimumWidth(w) least = w end
function T:SetPadding(_, bottom) foot = bottom end
function T:ClearLines()
    count = 0
    for i = 1, #left do left[i]:Hide() right[i]:Hide() end
    if self.scripts.OnTooltipCleared then self.scripts.OnTooltipCleared(self) end
end
function T:AddLine(text, r, g, b)
    count = count + 1
    left[count]:SetText(text) left[count]:SetTextColor(r or 1, g or 0.82, b or 0) left[count]:Show()
end
function T:AddDoubleLine(text, other, r, g, b, r2, g2, b2)
    self:AddLine(text, r, g, b)
    right[count]:SetText(other) right[count]:SetTextColor(r2, g2, b2) right[count]:Show()
end
local function high(line) return line.size * 1.2 end
for _, line in ipairs(left) do
    function line:GetHeight() return high(self) end
    local font = line.SetFontObject
    function line:SetFontObject(object) font(self, object) self:SetTextColor(1, 1, 1) end -- the game's brings its colour along
end
local function lay()
    local wide, tall = least, 18
    for i = 1, count do
        local w = left[i]:GetStringWidth() + 20 + (right[i].shown and 40 + right[i]:GetStringWidth() or 0)
        wide, tall = math.max(wide, w), tall + high(left[i]) + 2
        left[i].h = high(left[i])
    end
    T:SetSize(wide, tall + foot)
    for i = 1, count do
        right[i]:ClearAllPoints()
        right[i]:SetPoint("BOTTOMRIGHT", left[i], "BOTTOMLEFT", wide - 20, 0)
    end
end
local show = T.Show
function T:Show() show(self) lay() end
local data
local function point(at)
    data = at or data
    T:ClearLines()
    W.pre(T, data)
    for _, line in ipairs(data.lines) do
        if not W.line(T, line) then T:AddLine(line.leftText, 1, 1, 1) end
    end
    if W.after then T:AddLine(W.after, 1, 1, 1) end -- another addon
    W.post(T, data)
    T:Show()
end
local function plain(text) return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function says()
    local out = {}
    for i = 1, count do
        out[i] = plain(left[i].text) .. (right[i].shown and ">" .. right[i].text or "")
    end
    return table.concat(out, "/")
end
local function ink(line) local c = line.c return ("%02x%02x%02x"):format(c[1] * 255 + 0.5, c[2] * 255 + 0.5, c[3] * 255 + 0.5) end

W.inst, W.combat, W.inspect = nil, false, true
SlideUISettings = {welcomed = true, modules = {}, places = {}}
for _, module in ipairs(ns.modules()) do
    SlideUISettings.modules[module.key] = module.key == "tooltip"
end
fire("PLAYER_LOGIN") fire("PLAYER_ENTERING_WORLD") tick(1)
local FOREVER = W.forever
local CLASS, RACE, SPEC, LEVELS = "Shaman", "Tauren", "Elemental", FOREVER and "60" or "90"
local BEHIND = FOREVER and " Blackhand" or "" -- there it is the last name
local who = {name = "Selwyn", realm = "Blackhand", full = "Star Savior Selwyn", guild = "Phoenix Reborn", side = "Horde", friend = true}
W.guids = {me = "player", g1 = "mouseover"}
W.plates = {mouseover = {name = "Selwyn", class = "SHAMAN", player = true}}
function UnitName(u) if u == "mouseover" then return who.name, who.realm end return "Tessa" end
function UnitPVPName() return who.full end
function UnitClass() return who.class or CLASS, "SHAMAN" end
function UnitRace() return RACE, RACE end
function UnitFactionGroup() return who.side, who.side == "Horde" and FACTION_HORDE or FACTION_ALLIANCE end
function UnitIsFriend() return who.friend == true end
function UnitCanAttack() return who.foe == true end
function GetGuildInfo() return who.guild, "Member", 3 end
-- What the game writes about them.
local function lines(extra)
    local list = {}
    local function put(text) if text then list[#list + 1] = {type = 0, leftText = text} end end
    put((who.full or who.name) .. (who.realm and "-" .. who.realm or ""))
    put(who.guild and who.guild .. (who.realm and "-" .. who.realm or ""))
    put(who.standing)
    if FOREVER then
        put(("Level %s %s %s (Player)"):format(who.level or LEVELS, RACE, CLASS))
    else
        put(("Level %s %s (Player)"):format(who.level or LEVELS, RACE))
        put(who.line or SPEC .. " " .. CLASS)
    end
    put(who.side)
    put(extra)
    return {guid = "g1", lines = list}
end
who.standing = "Friendly"
local spec = FOREVER and CLASS or SPEC .. " " .. CLASS
local level = "Level " .. LEVELS .. " Tauren"
local event for _, o in ipairs(allobjs) do if o.scripts.OnEvent and debug.getinfo(o.scripts.OnEvent).source:find("Tooltip.lua") then event = o end end
local function small()
    for _, o in ipairs(allobjs) do
        if o.kind == "text" and o.parent == T and o.font == SlideUITipRealm and visible(o) then return o end
    end
end

W.asked = nil
point(lines())
is("all parts in their order", says(), "Star Savior/Selwyn" .. BEHIND .. "/Phoenix Reborn/ /" .. spec .. "> /" .. level .. "/Horde  ·  Friendly")
is("the realm small behind the name", small() and small().text, not FOREVER and "-Blackhand" or nil)
is("title in gold", ink(left[1]), "ffcf33")
is("name in the colour of the class", ink(left[2]), ink(left[5]))
is("the title is smaller, the name larger", left[1].size < 12 and left[2].size > 14, true)
is("faction red, a friend green", left[7].text:find("|cffff5a4dHorde|r", 1, true) ~= nil and left[7].text:find("|cff5fe08aFriendly|r", 1, true) ~= nil, true)
is("asked for the item level", W.asked, "mouseover")
do
    local after, asks = C_Timer.After, 0
    C_Timer.After = function(...) asks = asks + 1 return after(...) end
    point() point()
    is("drawn again: not asked again at once", asks, 0)
    C_Timer.After = after
end
local function apart()
    if FOREVER then return small() == nil end
    local x, y, w, h = rect(left[2])
    local x2, y2, w2 = rect(small())
    local tx, _, tw = rect(T)
    return x2 >= x + left[2]:GetStringWidth() and x2 + small():GetStringWidth() <= tx + tw - 9 and y2 >= y - 0.1
end
is("name and realm side by side, inside the box", apart(), true)
who.name, who.full = "Wwwwwwwwwwww", "Star Savior Wwwwwwwwwwww" who.realm = "Aggra (Português)" point(lines())
is("the longest of both too", apart(), true)
who.name, who.full, who.realm = "Selwyn", "Star Savior Selwyn", "Blackhand"

W.level, W.rated = 289.4, true point(lines())
event.scripts.OnEvent(event, "INSPECT_READY", W.SECRET)
is("nothing from a secret", says():find("289", 1, true), nil)
event.scripts.OnEvent(event, "INSPECT_READY", "g1")
local late = says()
is("the item level comes into its place", late:find(">289/", 1, true) ~= nil, true)
is("ratings only in Retail", (late:find("1840", 1, true) ~= nil), not FOREVER)
W.asked = nil point()
is("drawn again: the same", says(), late)
is("and not asked again", W.asked, nil)
is("the item level is bright", ink(right[5]), "eceef2")

-- As much air below the last line as above the first: the health bar takes some of it.
do
    local bar = GameTooltipStatusBar
    local was = bar.shown
    bar.shown = true point()
    is("room for the health bar", foot, 4)
    bar.shown = false point()
    is("none without it", foot, 0)
    bar.shown = true point() T:ClearLines()
    is("and none for the next one", foot, 0)
    bar.shown = was point()
end

-- Afterwards the lines are those of the game again.
T:ClearLines()
is("fonts back", left[1].font == GameTooltipHeaderText and left[2].font == GameTooltipText and left[4].font == GameTooltipText, true)
is("no realm left, no width kept", small() == nil and least, 0)
is("others keep a line that says Horde", W.line(T, {type = 0, leftText = "Horde"}), nil)
is("other tooltips are none of our business", W.line(ShoppingTooltip1 or {}, {type = 0, leftText = "Horde"}), nil)

-- The other kinds.
who.full = "Selwyn, Champion of the Frozen Wastes" point(lines())
is("a title behind the name", says():match("^[^/]+/[^/]+"), "Champion of the Frozen Wastes/Selwyn" .. BEHIND)
who.full = "Selwyn the Patient" point(lines())
is("one with a small letter", says():match("^[^/]+/[^/]+"), "the Patient/Selwyn" .. BEHIND)
if FOREVER then -- the game writes both names with a sign of its own between them, and no title is no line
    local between = Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR
    for what, full in pairs({["with a title"] = "Star Savior Selwyn" .. between .. "Blackhand", ["with a space"] = "Star Savior Selwyn Blackhand", ["with one behind"] = "Selwyn" .. between .. "Blackhand, Star Savior"}) do
        who.full = full point(lines())
        is("both names " .. what, says():match("^[^/]+/[^/]+"), "Star Savior/Selwyn Blackhand")
    end
    for _, full in ipairs({"Selwyn" .. between .. "Blackhand", "Selwyn Blackhand", "Selwyn"}) do
        who.full = full point(lines())
        is("both names and no title: one line", says():match("^[^/]+/[^/]+"), "Selwyn Blackhand/Phoenix Reborn")
        is("and no room for one", left[1].size > 14, true)
    end
    who.full, who.realm = "Champion Thrall Black", "Black" who.name = "Thrall" point(lines())
    is("a name that is in the title too", says():match("^[^/]+/[^/]+"), "Champion/Thrall Black")
    who.full = "Blackrock Hero Thrall" .. between .. "Black" point(lines())
    is("the title stays whole", says():match("^[^/]+/[^/]+"), "Blackrock Hero/Thrall Black")
    who.name, who.realm = "Selwyn", "Blackhand"
end
who.full, who.guild, who.realm = "Selwyn", nil, nil point(lines())
is("no title, guild or realm: no gaps", says():match("^Selwyn/ /" .. spec) ~= nil and small() == nil, true)
is("no empty place left in front of a title", (function() who.full = "Selwyn the Patient" point(lines()) local text = left[1].text who.full = "Selwyn" point(lines()) return text end)(), "the Patient")
is("the first line is the name", left[1].size > 14 and ink(left[1]) == ink(left[3]), true)
who.side, who.friend, who.foe, who.standing = "Alliance", false, true, "Hostile" point(lines())
is("an enemy: blue and red", left[5].text, "|cff5aa9ffAlliance|r  ·  |cffff5a4dHostile|r")
who.standing = nil point(lines())
is("where the game doesn't say so", plain(left[5].text), "Alliance  ·  Hostile")
who.foe, who.standing = false, "Neutral" point(lines())
is("neither: gold", left[5].text, "|cff5aa9ffAlliance|r  ·  |cffffcf33Neutral|r")
who.standing = nil point(lines())
is("nothing said, nothing made up", plain(left[5].text), "Alliance")
who.side = "Neutral" point(lines())
is("without a faction", says():find("Neutral", 1, true) ~= nil, true) -- the game's own line stays
who.side, who.friend, who.standing, who.level = "Horde", true, "Friendly", "??" point(lines())
is("too high to tell", says():find("/Level ?? Tauren/", 1, true) ~= nil, true)
who.level = nil point(lines())
is("the level is bright, its word is not", left[4].text, "Level |cffeceef2" .. LEVELS .. " Tauren|r")
W.after = "Raider score 3120" point(lines("PvP")) W.after = nil
is("what else there is stays, below", says():match("Horde  ·  Friendly.*"):gsub("/[^/]*1840[^/]*", ""), "Horde  ·  Friendly/PvP/Raider score 3120")
ns.db.tooltipLevel = false point(lines())
is("without item level", says():find(">", 1, true), nil) ns.db.tooltipLevel = true
if not FOREVER then
    who.line = CLASS point(lines())
    is("the game knows no spec: ours", says():find("/Spec Shaman>289", 1, true) ~= nil, true) who.line = nil
end

-- Secret names (arenas): as the game has it, only with the colours.
who.guild = "Phoenix Reborn"
local name, class = UnitName, UnitClass
UnitName = function() return W.SECRET, W.SECRET end
local at = lines() point(at)
is("a secret name: the game's own lines", count, #at.lines)
is("in the game's fonts", left[1].font == GameTooltipHeaderText and left[2].font == GameTooltipText, true)
UnitName = name
UnitClass = function() return W.SECRET, W.SECRET end point(lines()) is("a secret class too", count, #at.lines) UnitClass = class
at = lines() for _, line in ipairs(at.lines) do line.leftText = W.SECRET end point(at)
is("secret lines too", count, #at.lines)
W.plates.mouseover.player = nil point({guid = "g1", lines = {{type = 0, leftText = "Hogger"}, {type = 0, leftText = "Level 11 Elite"}}})
is("creatures stay as they are", says(), "Hogger/Level 11 Elite")
W.plates.mouseover.player = true

if SHOTS or os.getenv("SHOTS") then
    T:ClearAllPoints() T:SetPoint("CENTER")
    who.full, who.realm = "Star Savior Selwyn", "Blackhand"
    point(lines()) svg(os.getenv("SHOTS") .. "tip_" .. (FOREVER and "forever" or "retail") .. ".svg", 3)
end
do
    local bags = SlideUIBags or CreateFrame("Frame", "SlideUIBags", UIParent)
    local function corner() T:ClearAllPoints() GameTooltip_SetDefaultAnchor(T, UIParent) local at = T.pts.BOTTOMRIGHT return at[3], at[4] end
    bags:Hide()
    local x, y = corner()
    bags:ClearAllPoints() bags:SetSize(440, 300) bags:SetPoint("BOTTOMRIGHT", x, y) bags:Show()
    local _, up = corner()
    is("on top of the open bags", up >= y + 300, true)
    bags:SetSize(440, 900)
    local aside, low = corner()
    is("beside bags that reach too high", aside <= x - 440 and low == y, true)
    bags:ClearAllPoints() bags:SetSize(440, 300) bags:SetPoint("TOPLEFT", 0, 0)
    local a, b = corner()
    is("where it was with bags elsewhere", a == x and b == y, true)
    bags:Hide()
    -- An enemy under the mouse, the first blow, and the damage meter comes up below it.
    local spot, kind = ns.tooltipSpot, T.GetAnchorType
    function T:GetAnchorType() return "ANCHOR_NONE" end
    T:Show() corner()
    local meter = 80
    function ns.tooltipSpot() local right, low = spot() return right, low + meter end
    local function tick() for _, call in ipairs(timers) do if every[call] == 0.1 then call() end end end
    tick()
    is("goes up when the damage meter comes", T.pts.BOTTOMRIGHT[4], y + 80)
    meter = 0 tick()
    is("and stays there when it goes", T.pts.BOTTOMRIGHT[4], y + 80)
    -- It stands there, and the bags open below it.
    corner()
    bags:ClearAllPoints() bags:SetSize(440, 300) bags:SetPoint("BOTTOMRIGHT", x, y) bags:Show() tick()
    is("bags open below it: it goes on top of them", T.pts.BOTTOMRIGHT[4] >= y + 300, true)
    bags:Hide() tick()
    is("and stays there when they close", T.pts.BOTTOMRIGHT[4] >= y + 300, true)
    T:Hide() ns.tooltipSpot, T.GetAnchorType = spot, kind
end
print("tooltip done")
