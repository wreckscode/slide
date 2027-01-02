-- The way to the nearest who does something for you in WoW Forever: repairs, teaches, has your mail. Who stands where is in Places.lua.
-- The world map has a row of them, and a click on worn gear before the next fight leads to somebody who repairs it.
local _, ns = ...
local readable = ns.readable
local THERE, MOST = 8, 300 -- yards: arrived, and the end of every profession
-- key, picture as the minimap has it, name
local KINDS = {{"r", 136465, "Repair"}, {"c", 136455, "Class trainer"}, {"p", 136463, "Profession trainer"}, {"i", 136458, "Inn"},
    {"m", 136459, "Mailbox"}, {"b", 136453, "Bank"}, {"a", 136452, "Auction house"}, {"s", 136466, "Stable"}}

local places -- {[kind] = {{continent, x, y, name, value, cap}, ...}}, kinds as Places.lua explains them
local function read()
    places = {}
    local side, class = UnitFactionGroup("player") == "Horde" and "2" or "1", tostring((select(3, UnitClass("player"))))
    for continent, x, y, whose, does, name in ns.STANDS:gmatch("(%d+):(%-?%d+):(%-?%d+):(%d):([^:\n]+):([^\n]+)") do
        if whose == "0" or whose == side then
            for kind, value, cap in does:gmatch("(%l)(%d*)/?(%d*)") do
                if kind ~= "c" or value == class then
                    places[kind] = places[kind] or {}
                    table.insert(places[kind], {continent = tonumber(continent), x = tonumber(x), y = tonumber(y), name = name, value = tonumber(value), cap = tonumber(cap)})
                end
            end
        end
    end
end

local function where()
    local x, y, _, continent = UnitPosition("player")
    x, y, continent = readable(x), readable(y), readable(continent)
    if x and y and continent then
        return x, y, continent
    end
end

-- Your professions that aren't at their end: {line, name, skill}
local function professions()
    local mine = {}
    for _, index in pairs({GetProfessions()}) do
        local name, _, skill, _, _, _, line = GetProfessionInfo(index)
        if line and skill < MOST then
            mine[#mine + 1] = {line, name, skill}
        end
    end
    return mine
end

-- What is sold has a level: the best of it you may use has to be there.
local LEVELS = {f = {1, 5, 15, 25, 35, 45}, o = {1, 10, 25, 40}}
LEVELS.w, LEVELS.u = LEVELS.f, LEVELS.o

-- The nearest of a kind as the crow flies, and how many yards. A trainer who has nothing more for you doesn't count.
-- "g17020" is who sells that item, "p164" who teaches that profession.
function ns.nearest(kind)
    local x, y, continent = where()
    if not x then
        return
    end
    if not places then
        read()
    end
    local what, value = kind:match("^(%l)(%d*)$")
    value = tonumber(value)
    local level, skill, wanted = UnitLevel("player"), 0, 0
    for _, one in ipairs(what == "p" and professions() or {}) do
        skill = one[1] == value and one[3] or skill
    end
    for _, one in ipairs(LEVELS[what] or {}) do
        wanted = one <= level and one or wanted
    end
    local best, yards = nil, math.huge
    for _, one in ipairs(places[what] or {}) do
        local fits = one.continent == continent
        if what == "c" then
            fits = fits and one.cap >= level
        elseif what == "p" then
            fits = fits and one.value == value and one.cap > skill
        elseif what == "g" then
            fits = fits and one.value == value
        elseif LEVELS[what] then
            fits = fits and one.value >= wanted
        end
        local far = fits and math.sqrt((one.x - x) ^ 2 + (one.y - y) ^ 2)
        if far and far < yards then
            best, yards = one, far
        end
    end
    return best, best and yards
end

-- What one icon of the row leads to, the nearest first: {kind, name of the profession, who, yards}.
local function targets(kind)
    local list = {}
    for _, one in ipairs(kind == "p" and professions() or {{""}}) do
        local who, yards = ns.nearest(kind .. one[1])
        if who then
            list[#list + 1] = {kind .. one[1], one[2], who, yards}
        end
    end
    table.sort(list, function(one, other) return one[4] < other[4] end)
    return list
end

-- The head of a tooltip: what kind it is and who is the nearest, with a tick at the one that is marked. only: one profession of them.
local function tellNearest(what, marked, only)
    for _, kind in ipairs(KINDS) do
        if kind[1] == what then
            GameTooltip:AddLine(kind[3])
        end
    end
    local found = false
    for _, one in ipairs(targets(what)) do
        if not only or one[1] == only then
            found = true
            local name = one[2] and one[2] .. ": " .. one[3].name or one[3].name
            GameTooltip:AddDoubleLine((marked == one[1] and ns.signText("check", 13, true) .. " " or "") .. name, ("%d yd"):format(one[4]), 1, 1, 1, 1, 1, 1)
        end
    end
    if not found then
        GameTooltip:AddLine(where() and "None on this continent" or "Only outside of instances", 1, 1, 1)
    end
    return found
end

-- The same for a word in the chat that leads there. done: it was just clicked.
function ns.tipWay(kind, done)
    if tellNearest(kind:sub(1, 1), done and kind, kind) and not done then
        GameTooltip:AddLine("Click to show the way")
    end
end

local way -- where to, once it was asked for
local function mark(one)
    local spot = CreateVector2D(one.x, one.y)
    local map, at = C_Map.GetMapPosFromWorldPos(one.continent, spot)
    local info = map and at and C_Map.GetMapInfo(map)
    if info and info.mapType < Enum.UIMapType.Zone then -- the whole continent: rather the zone at that place
        local zone = C_Map.GetMapInfoAtPosition(map, at.x, at.y)
        if zone and zone.mapID ~= map and C_Map.CanSetUserWaypointOnMap(zone.mapID) then
            map, at = C_Map.GetMapPosFromWorldPos(one.continent, spot, zone.mapID)
        end
    end
    if not (map and C_Map.CanSetUserWaypointOnMap(map)) then
        map, at = C_Map.GetMapPosFromWorldPos(one.continent, spot, C_Map.GetBestMapForUnit("player"))
    end
    if map and at and C_Map.CanSetUserWaypointOnMap(map) then
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, at.x, at.y))
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        return map, at
    end
end

local function marked()
    local point = way.map and C_Map.GetUserWaypoint()
    return point and point.uiMapID == way.map and math.abs(point.position.x - way.at.x) < 0.001 and math.abs(point.position.y - way.at.y) < 0.001
end

function ns.endWay()
    if way and marked() then
        C_Map.ClearUserWaypoint()
    end
    way = nil
end

function ns.startWay(kind)
    local one = ns.nearest(kind)
    if one then
        way = {one = one, kind = kind}
        way.map, way.at = mark(one)
        if ns.frameGroups.needs then
            ns.frameGroups.needs.update() -- there at once above your character
        end
    end
    return way and way.map
end

-- The way you are on: its kind, and if the map has that, its picture, its name and who it leads to.
function ns.wayNow()
    for _, kind in ipairs(KINDS) do
        if way and way.kind:sub(1, 1) == kind[1] then
            return way.kind, kind[2], kind[3], way.one.name
        end
    end
    return way and way.kind
end

-- How far it still is and how far to turn to the left, in radians. Nothing once you are there.
function ns.wayLeft(kind)
    if not way or way.kind ~= kind then
        return
    end
    local x, y, continent = where()
    if not x or continent ~= way.one.continent then
        return
    end
    local north, west = way.one.x - x, way.one.y - y
    local yards, facing = math.sqrt(north ^ 2 + west ^ 2), readable(GetPlayerFacing())
    if yards < THERE then
        return ns.endWay()
    end
    return yards, facing and math.atan2(west, north) - facing
end

-- The map asks for a way and never looks again. You are there, or the mark was taken off the map: then it is over.
ns.every(0.5, function()
    if way and way.map and not marked() then
        way = nil
    elseif way then
        ns.wayLeft(way.kind)
    end
end)

function ns.newWayArrow(parent, size)
    local arrow = CreateFrame("Frame", nil, parent)
    arrow:SetSize(size, size)
    local parts = {}
    for side = 0, 8 do
        local part = ns.sign(arrow, "way", size, side < 8 and "dark" or "gold")
        part:SetDrawLayer(side < 8 and "BACKGROUND" or "ARTWORK")
        part:SetPoint("CENTER", side < 8 and 1.3 * math.cos(side * math.pi / 4) or 0, side < 8 and 1.3 * math.sin(side * math.pi / 4) or 0)
        parts[#parts + 1] = part
    end
    function arrow.turn(angle)
        for _, part in ipairs(parts) do
            part:SetRotation(angle)
        end
    end
    return arrow
end

-- The pictures of the minimap, free and with a dark edge.
function ns.wayPicture(parent, size)
    local all, art = {}
    for side = 0, 8 do
        art = parent:CreateTexture(nil, side < 8 and "BACKGROUND" or "ARTWORK")
        art:SetSize(size, size)
        if side < 8 then
            art:SetVertexColor(0, 0, 0, 0.6)
            art:SetPoint("CENTER", 1.2 * math.cos(side * math.pi / 4), 1.2 * math.sin(side * math.pi / 4))
        else
            art:SetPoint("CENTER")
        end
        all[#all + 1] = art
    end
    function parent.set(texture)
        for _, one in ipairs(all) do
            one:SetTexture(texture, nil, nil, "TRILINEAR")
        end
    end
    return art
end

-- The row on the map, as free as the game's own menu: no boxes, brighter under the mouse.
local ICON, STEP, TOP = 22, 31, 12
local function newIcon(row, kind)
    local icon = CreateFrame("Button", nil, row)
    icon:SetSize(ICON, ICON)
    icon.art = ns.wayPicture(icon, ICON)
    icon.set(kind[2])
    local light = icon:CreateTexture(nil, "HIGHLIGHT")
    light:SetTexture(kind[2], nil, nil, "TRILINEAR")
    light:SetAllPoints()
    light:SetBlendMode("ADD")
    light:SetAlpha(0.45)
    icon.light = light
    if kind[1] == "c" then
        icon.dot = ns.goldDot(icon, 15)
        icon.dot:SetPoint("CENTER", 10, 9)
    end
    local marked
    local function tell()
        GameTooltip:SetOwner(icon, "ANCHOR_NONE")
        GameTooltip:SetPoint("TOP", icon, "BOTTOM", 0, -8)
        tellNearest(kind[1], marked)
        if icon.dot and icon.dot:IsShown() then
            local count, cost = ns.atTrainer(UnitLevel("player"))
            GameTooltip:AddDoubleLine(count .. " new to learn", GetMoneyString(cost), 1, 1, 1, 1, 1, 1)
        end
        GameTooltip:Show()
    end
    icon:SetScript("OnEnter", function()
        marked = nil
        tell()
    end)
    icon:SetScript("OnLeave", GameTooltip_Hide)
    icon:SetScript("OnClick", function() -- once more: the next of your professions
        local list, next = targets(kind[1]), 1
        for i, one in ipairs(list) do
            next = one[1] == marked and i % #list + 1 or next
        end
        local map = list[next] and ns.startWay(list[next][1])
        if map then
            marked = list[next][1]
            PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_CLICK_TO_PLACE)
            tell()
            local shown = row.map:GetMapID()
            local info = C_Map.GetMapInfo(shown or 0)
            if shown ~= map and info and info.mapType >= Enum.UIMapType.Zone and not InCombatLockdown() then
                C_Map.OpenWorldMap(map) -- it stands in another zone than the one you look at
            end
        end
    end)
    return icon
end

function ns.newWayRow(map)
    local row, icons = CreateFrame("Frame", nil, map.ScrollContainer), {}
    row.map = map
    row:SetFrameLevel(map.ScrollContainer:GetFrameLevel() + 3000) -- above every pin
    row:SetPoint("TOP", 0, -TOP)
    for _, kind in ipairs(KINDS) do
        if kind[1] ~= "s" or ns.class == "HUNTER" then
            local icon = newIcon(row, kind)
            icon.kind, icons[#icons + 1] = kind[1], icon
        end
    end
    row.icons = icons
    local function shown()
        local list = {}
        for _, icon in ipairs(icons) do
            list[#list + 1] = icon:IsShown() and icon or nil
        end
        return list
    end
    local function rest()
        local list = shown()
        row:SetSize(#list * STEP - STEP + ICON, ICON)
        for i, icon in ipairs(list) do
            icon:ClearAllPoints()
            icon:SetPoint("CENTER", row, "BOTTOMLEFT", ICON / 2 + (i - 1) * STEP, ICON / 2)
        end
    end
    rest()
    local wave = ns.wave({along = "x", away = "down", on = row, inside = map.ScrollContainer, rest = rest, read = function()
        local list = {}
        for i, icon in ipairs(shown()) do
            list[i] = {frame = icon, x = ICON / 2 + (i - 1) * STEP, y = ICON / 2, wide = ICON, high = ICON}
        end
        return list
    end})
    for _, icon in ipairs(icons) do
        icon:HookScript("OnEnter", wave.come)
    end
    row:SetScript("OnHide", wave.stop)
    local function draw()
        row:SetShown(ns.db.mapWays and where() ~= nil and not IsInInstance())
        for _, icon in ipairs(icons) do
            icon:SetShown(icon.kind ~= "p" or #professions() > 0) -- which one should it be otherwise?
            local there = #targets(icon.kind) > 0
            icon.art:SetDesaturated(not there)
            icon:SetAlpha(there and 1 or 0.4)
            if icon.dot then
                local count = ns.atTrainer(UnitLevel("player"))
                icon.dot.say(count)
                icon.dot:SetShown(there and count > 0)
            end
        end
        rest()
    end
    map:HookScript("OnShow", draw)
    return draw
end
