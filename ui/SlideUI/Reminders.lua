-- Reminders on the screen: a dead or missing pet, spells that light up, queue times as text, no pet names in arenas.
-- Health, auras and cooldowns are secret to addons in PvP. UnitIsDead, UnitExists and the button glow are not.
local _, ns = ...
local db
local DEFAULTS = {
    pet = true,
    procs = true,
    queue = true, flights = true,
    petScale = 1, petAlpha = 1, petSound = "none",
    health = false, energy = true, healthScale = 1, healthAlpha = 1,
    hideMap = true, hideChat = true, hideMeter = true, quietTooltip = true, petNames = true, muteDialog = true, hideOwnFrame = true, hideTargetAuras = true, hideBuffs = true,
    partyLow = true, lowWarning = false, lowScale = 1, lowAlpha = 1, lowPercent = 35, enemiesImmune = true, platesImmune = true, platesReturns = true,
    procsScale = 1, procsAlpha = 1, procsMax = 3,
    joinShuffle = true, joinSkirmish = true, joinBlitz = true, joinTwo = true, joinThree = false, joinBattle = true,
    joinEpic = false, joinBrawl = false, joinDungeon = true, joinRaid = true, joinFinder = true,
    queueScale = 1, queueAlpha = 1, queueSound = "none",
    ignored = {}, -- [spell id] = true, procs you switched off
    clicks = {}, -- [specialization or class] = {[key] = spell, "target" or "menu"}
    seen = {}, -- [spell id] = class, procs that ever lit up, listed in the settings
    setup = true, setupScale = 1, setupAlpha = 1, trapSound = "none",
    kick = false, kickScale = 1, kickAlpha = 1,
    peel = false, peelScale = 1, peelAlpha = 1,
    defend = true,
    opening = false, lastStand = false, stillReady = false,
    tranq = false, cleanse = false, -- the first two are the important ones, the rest is an offer
    auctionTips = true, auctionSell = true, auctionCraft = true, auctionOffer = true, auctionAlone = false, auctionSpace = true, auctionCut = 0, auctionHours = 2,
    everydayLoot = true, everydayMenu = true, everydaySparkle = true, everydayYes = true, everydaySummon = false, everydayRelease = true, everydayTab = true, everydaySell = true, everydayRepair = true, othersQuests = true, othersDungeons = true, everydayErrors = true, everydayCorners = false, everydayTalk = true, everydayQuests = false, everydayFilms = false, everydayDelete = true, everydayCalm = false,
    runningScale = 1, runningAlpha = 1, guardScale = 1, guardAlpha = 1, petheldScale = 1, petheldAlpha = 1, combatScale = 1, combatAlpha = 1, nearbyScale = 1, nearbyAlpha = 1, nearbySound = "none", nearbyWeak = false, deniedScale = 1, deniedAlpha = 1, scoreScale = 1, scoreAlpha = 1, basesScale = 1, basesAlpha = 1,
    versusScale = 1, versusAlpha = 1, flagScale = 1, flagAlpha = 1, sayScale = 1, sayAlpha = 1, versus = true, versusMany = "near", flag = true, say = true,
    raidScale = 1, raidAlpha = 1, raidLong = 72, raidHigh = 36, raidNumbers = true, raidFar = 0.45,
    dungeon = true, dungeonScale = 1, dungeonAlpha = 1, dungeonBosses = true, dungeonXP = true, dungeonLoot = true, dungeonKey = true,
    raidOrder = "group", raidRoles = true, raidMana = true, raidTend = true, raidFree = true, raidSaves = true, raidBoss = true,
    healerScale = 1, healerAlpha = 1,
    fpsScale = 1, fpsAlpha = 1, experienceScale = 1, experienceAlpha = 1, buffsScale = 1, buffsAlpha = 1,
    minimapScale = 1, minimapAlpha = 1, tooltipScale = 1, tooltipAlpha = 1, rollsScale = 1, rollsAlpha = 1,
    readyScale = 1, readyAlpha = 1, countdownScale = 1, countdownAlpha = 1, shuffleScale = 1, shuffleAlpha = 1, controlScale = 1, controlAlpha = 1, healerheld = true, healerheldScale = 1, healerheldAlpha = 1, castScale = 1, castAlpha = 1,
    playerScale = 1, playerAlpha = 1, targetScale = 1, targetAlpha = 1, focusScale = 1, focusAlpha = 1, resourceScale = 1, resourceAlpha = 1,
    enemiesScale = 1, enemiesAlpha = 1, partyScale = 1, partyAlpha = 1,
    platesTarget = "both", platesGrow = true, platesSpec = true, platesScale = 1, platesMate = 1, platesPet = true, platesFriends = true, platesMateName = false, platesPetSize = 0.7, meterBack = 0, meterShort = true, meterAlone = true, mapTurns = false, mapPlaces = true, mapFlights = true, mapWays = true, meterRound = true, platesShape = "square", platesCalm = "rogue", platesIcon = "spec", platesNumber = true, platesLong = 270, platesTop = 60, platesMineSize = 34, platesName = false, platesMine = true, platesHigh = 32,
    enemiesReturns = "own", enemiesHealth = "hurt", partyHealth = "hurt", playerHealth = "hurt", targetHealth = "hurt", focusHealth = "hurt", partyAttackers = "none", partySaves = true, enemiesBuffs = true, ownFont = true,
    gameMinionsArena = false, gameMinionsWorld = false, gameGuardiansArena = true, gameGuardiansWorld = false, gamePetsArena = false, gamePetsWorld = true,
    gameTotemsArena = true, gameTotemsWorld = true,
    gameRangeArena = 60, gameRangeWorld = 44, gameDamageArena = false, gameDamageWorld = true, gameDotsArena = false, gameDotsWorld = true, gameHealingArena = false, gameHealingWorld = false,
    bagsOpen = true, bagsCheapest = true, bagsSort = true, bagsNew = true, bagsRow = false, bagsBoxes = "new", bagsColumns = 12, bagsScale = 0.95, bagsAlpha = 1, bankColumns = 12, bankScale = 0.95, bankAlpha = 1,
    glass = 0.8, swipe = true, tooltipGlass = 0.85, editPlace = "arena", newsPop = true, mapZone = "hover", mapTools = "hover", fpsClock = true, queueSmall = true, mapCoords = "hover",
    practice = false, buttonGlow = true, petBarFade = true, petBarFight = 0, hideMacroNames = true,
    barKeys = "always", barPage = true, barCharges = "dashes", blocksGap = 16, blocksWay = "columns", rowsGap = 4, blocksDown = true,
    blockMainActionBar = 1, blockMultiBarBottomLeft = 1, blockMultiBarBottomRight = 2, blockMultiBarRight = 3, blockMultiBarLeft = 4,
    blockMultiBar5 = 0, blockMultiBar6 = 0, blockMultiBar7 = 0, fadeMultiBarLeft = 1, fadeMultiBarRight = 1,
    textSize = 1, fadeWhen = "never", fadeTo = 0.5, fadeBars = true, fadeFrames = true, fadeMap = true, fadeBuffs = true, fadeMeter = true, controlWord = true, controlRoots = false,
    chatSize = 14, chatClock = "short", chatFriends = true, chatFades = true, chatTabs = false, chatTips = true, chatWords = true, chatFade = 10, castLong = 200, castHigh = 22, castName = true, castTime = true, castLate = true, castBatch = "all", teamOrder = "me healer tank damage", enemyHealer = 1, askHealer = true, cursorWhen = "fight", cursorShake = false, cursorSize = 52, castIcon = true, platesStar = true, tooltipLevel = true, tooltipRating = true, tooltipReturns = true, chatWhispers = "both", chatParty = "both", chatRaid = "both", chatInstance = "both", chatGuild = "both", chatJoined = "own", chatLeaves = true, chatReminders = true,
    mapNumbers = true, mapFade = false,
    enemiesLong = 270, enemiesHigh = 56, enemiesName = true, partyOutside = true, raidOutside = true, partyLong = 270, partyHigh = 56, partyName = true,
    playerLong = 270, playerHigh = 56, playerName = false, playerFight = true, targetLong = 270, targetHigh = 56, targetName = true, focusLong = 270, focusHigh = 56, focusName = true,
    playerIcon = true, targetIcon = true, focusIcon = true,
    platesKick = false, enemiesKick = false, targetKick = false, focusKick = false,
    dotsPvP = false,
    colorSet = "standard", colors = {}, font = "manrope", barLook = "flat", alertMotion = "fade",
    controlSound = "none", kickSound = "none",
    places = {},
    buildsBracket = "2v2",
    grid = false,
}
-- WoW Forever is for the open world: the player frame says how healthy you are, and names matter.
if ns.forever then
    DEFAULTS.health, DEFAULTS.lowWarning, DEFAULTS.platesName = false, true, true
    DEFAULTS.petBarFight = 1 -- orders for the pet are clicks there
    for key, value in pairs({
        partyThreat = true, platesThreat = true, threatRole = "auto",
        needsScale = 1, needsAlpha = 1, needsBuffs = true, needsPet = true, needsAmmo = true, needsReagents = true, needsGear = true, needsWay = true, needsFood = true, needsSearch = true,
        needsWorld = true, needsDungeon = true, needsRaid = true, needsPvp = true,
        needsArrows = 200, needsWear = 25, newRanks = true, trainer = true, profSteps = true, profChances = true,
    }) do
        DEFAULTS[key] = value
    end
end
-- Whatever has a size also has a size of its texts.
local sized = {}
for key in pairs(DEFAULTS) do
    sized[#sized + 1] = key:match("^(%a+)Scale$")
end
for _, key in ipairs(sized) do
    DEFAULTS[key .. "Text"] = 1
end
-- Only what is always on the screen fades. Whatever comes up for a while is news, small lines stay readable.
local FADES = {minimap = "fadeMap", player = "fadeFrames", target = "fadeFrames", focus = "fadeFrames", party = "fadeFrames", enemies = "fadeFrames", health = "fadeFrames",
    resource = "fadeFrames", experience = "fadeBars"}
ns.DEFAULTS = DEFAULTS

local function readable(value)
    if issecretvalue and issecretvalue(value) then
        return nil
    end
    return value
end

local SOUNDS = {warning = SOUNDKIT.RAID_WARNING, ready = SOUNDKIT.READY_CHECK, alarm = SOUNDKIT.ALARM_CLOCK_WARNING_3}

function ns.play(sound)
    if SOUNDS[sound] then
        PlaySound(SOUNDS[sound], "Master")
    end
end

local unlocked, preview = false, false
local anchors = {}
local selected, hovered
-- What only shows in some kinds of places. Edit mode and the preview show one place at a time, the rest is everywhere.
local OWN = "world dungeon raid pvp" -- arenas have frames of their own for all of these
local PLACE_OF = {
    units = OWN, player = OWN, target = OWN, focus = OWN, nearby = "world",
    enemies = "arena", party = "arena dungeon", setup = "arena", kick = "arena", peel = "arena", running = "arena",
    shuffle = "arena", healer = "arena", health = "arena", low = "arena",
    score = "pvp", bases = "pvp", versus = "pvp", flag = "pvp", raid = "raid pvp", say = "pvp", dungeon = "dungeon",
}
if ns.forever then
    PLACE_OF = {score = "pvp", bases = "pvp", versus = "pvp", flag = "pvp", raid = "raid pvp", say = "pvp", party = "dungeon", dungeon = "dungeon", nearby = "world", needs = "world"}
end
-- The places to choose from: {place, name, width of its button}.
ns.PLACES = {{"world", "World", 58}, {"dungeon", "Dungeon", 74}, {"arena", "Arena", 58}, {"raid", "Raid", 48}, {"pvp", "Battleground", 100}}
if ns.forever then
    table.remove(ns.PLACES, 3) -- it has no arenas
end
function ns.editPlace()
    for _, place in ipairs(ns.PLACES) do
        if place[1] == db.editPlace then
            return place[1]
        end
    end
    return "world"
end
local function isAt(key, place)
    if key == "combat" and place == "arena" and ns.healerWindow then
        return false -- it stands in the same place, and there never comes at the same time
    end
    return PLACE_OF[key] == nil or PLACE_OF[key]:find(place, 1, true) ~= nil
end
local GRID = 60
local MARGIN = 20 -- what stays free at the edges of the screen; at the bottom it is where the action bars end

local function isSwitchedOff(key)
    local module = ns.moduleOf[key]
    if key == "setup" and (db.defend or db.tranq or db.cleanse or db.lastStand or db.stillReady) then
        return not ns.inUse(module) -- these come up in the same place
    end
    return module ~= nil and not ns.inUse(module) or db[key == "low" and "lowWarning" or key] == false
end

local function isElsewhere(key)
    return not isAt(key, ns.editPlace())
end

local function isAway(key)
    return unlocked and (isElsewhere(key) or isSwitchedOff(key))
end

-- The preview shows what is there together: once flags are carried no gate is left to open, and none is outside of matches.
local function previews(key)
    return preview and not isElsewhere(key) and (key ~= "countdown" or ns.editPlace() == "arena")
end

-- In the preview a click leads to the settings of what shows.
local function leadsOn(key)
    return previews(key) and not unlocked and not isSwitchedOff(key)
end

-- While a page of the settings is open, what it is about shows on the screen, outlined, and can be pulled right there.
-- shown: that module. zone: which of its things is chosen on the page. Never in a fight or a match, see Settings.lua.
local shown, zone
local function shows(key)
    local home = ns.moduleOf[key] or key
    return shown ~= nil and not unlocked and (ns.hostOf[home] or home) == shown
end

local function zoned(key)
    return shows(key) and not isSwitchedOff(key)
end

-- Snapping. All places here are in units of UIParent, counted from its bottom left corner.
local EDGES_OF = {
    "PlayerFrame", "TargetFrame", "FocusFrame", "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarLeft",
    "MultiBarRight", "MultiBar5", "MultiBar6", "MultiBar7", "MinimapCluster", "BuffFrame", "DebuffFrame", "DamageMeter",
    "PlayerCastingBarFrame", "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer",
}

local function pixel()
    local _, height = GetPhysicalScreenSize()
    return 768 / height / UIParent:GetEffectiveScale()
end

local function rectOf(frame)
    local left, bottom, width, height = frame:GetRect()
    if not (readable(left) and readable(bottom) and readable(width) and readable(height)) then
        return nil
    end
    local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return left * scale, bottom * scale, width * scale, height * scale
end

-- Its name stands where it covers neither another one of that page nor its name, best on the left: the settings are on the right.
local function nameBeside(frame, left, low, wide, high)
    local w, h = frame.tag:GetSize()
    local best, least
    for _, spot in ipairs({{left - w - 6, low + (high - h) / 2}, {left + (wide - w) / 2, low + high + 4}, {left + (wide - w) / 2, low - h - 4}, {left + wide + 6, low + (high - h) / 2}}) do
        local x, y = spot[1], spot[2]
        local hits = (x < 0 or y < 0 or x + w > UIParent:GetWidth() or y + h > UIParent:GetHeight()) and 10 or 0
        local function count(x2, y2, w2, h2)
            if x2 and x < x2 + w2 and x2 < x + w and y < y2 + h2 and y2 < y + h then
                hits = hits + 1
            end
        end
        for key, other in pairs(anchors) do
            if other ~= frame and zoned(key) then
                count(rectOf(other))
                if other.named then
                    count(unpack(other.named))
                end
            end
        end
        if not least or hits < least then
            best, least = spot, hits
        end
    end
    frame.named = {best[1], best[2], w, h}
    frame.tag:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", best[1] - left, best[2] - low)
end

-- One axis. Edges meet edges, centres meet centres; the grid takes any of the three, but only if nothing else is close.
-- Returns the new low edge, the line it met and which part of the element met it.
function ns.snapAxis(low, size, screen, targets, reach, grid)
    local parts = {low = low, mid = low + size / 2, high = low + size}
    local best, line, part = reach, nil, nil
    local function try(name, at)
        local distance = math.abs(at - parts[name])
        if distance < best or distance == best and not line then
            best, line, part = distance, at, name
        end
    end
    for _, target in ipairs(targets) do
        if target.mid then
            try("mid", target.at)
        else
            try("low", target.at)
            try("high", target.at)
        end
    end
    if not line and grid then
        for _, name in ipairs({"mid", "low", "high"}) do
            try(name, screen / 2 + math.floor((parts[name] - screen / 2) / grid + 0.5) * grid)
        end
    end
    local new = line and low + line - parts[part] or low
    -- A centre far out would push the element off the screen.
    if new < -0.01 or new + size > screen + 0.01 then
        return low
    end
    return new, line, part
end

-- Kept from the side that snapped, else from the nearest third of the screen, so a new size grows away from there.
local function placeFor(low, size, screen, part)
    local mid = low + size / 2
    part = part or mid < screen / 3 and "low" or mid > screen * 2 / 3 and "high" or "mid"
    if part == "low" then
        return part, low
    elseif part == "high" then
        return part, low + size - screen
    end
    return part, mid - screen / 2
end

local HORIZONTAL, VERTICAL = {low = "LEFT", mid = "", high = "RIGHT"}, {low = "BOTTOM", mid = "", high = "TOP"}
local HOLD = 110
local mover = CreateFrame("Frame", nil, UIParent)
mover:SetAllPoints(UIParent)
mover:SetFrameStrata("DIALOG")
mover:Hide()
local guideX, guideY = ns.block(mover, "text"), ns.block(mover, "text")
local moving

local function targetsFor(frame)
    local across, up = {}, {}
    local function add(left, bottom, width, height, centres)
        for _, at in ipairs({left, left + width}) do
            across[#across + 1] = {at = at}
        end
        for _, at in ipairs({bottom, bottom + height}) do
            up[#up + 1] = {at = at}
        end
        if centres then
            across[#across + 1] = {at = left + width / 2, mid = true}
            up[#up + 1] = {at = bottom + height / 2, mid = true}
        end
    end
    add(0, 0, UIParent:GetWidth(), UIParent:GetHeight(), true)
    local low = ns.barsBottom()
    add(MARGIN, low, UIParent:GetWidth() - 2 * MARGIN, UIParent:GetHeight() - MARGIN - low)
    for key, other in pairs(anchors) do
        if other ~= frame and other:IsVisible() and not isAway(key) then
            local left, bottom, width, height = rectOf(other)
            if left then -- the bags have no place before they are first opened
                add(left, bottom, width, height, true)
            end
        end
    end
    for _, name in ipairs(EDGES_OF) do
        local other = _G[name]
        if other and readable(other:IsVisible()) then
            local left, bottom, width, height = rectOf(other)
            if left then
                add(left, bottom, width, height)
            end
        end
    end
    return across, up
end

mover:SetScript("OnHide", function() ns.seeThrough(false) end)
mover:SetScript("OnUpdate", function(self)
    if not IsMouseButtonDown("LeftButton") or not moving.frame:IsVisible() then
        self:Hide()
        return
    end
    local _, _, width, height = rectOf(moving.frame)
    local wide, high, unit = UIParent:GetWidth(), UIParent:GetHeight(), pixel()
    local cursorX, cursorY = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    local left = math.floor((cursorX / scale - moving.x) / unit + 0.5) * unit
    local bottom = math.floor((cursorY / scale - moving.y) / unit + 0.5) * unit
    if moving.frame.loose then -- may be pushed off the screen, a piece of it stays, and its head
        left = math.max(HOLD - width, math.min(left, wide - HOLD))
        bottom = math.max(HOLD - height, math.min(bottom, high - height))
    else
        left = math.max(0, math.min(left, wide - width))
        bottom = math.max(0, math.min(bottom, high - height))
    end
    local lineX, lineY, partX, partY
    if moving.across and not IsShiftKeyDown() then
        local grid = db.grid and unlocked and GRID * unit or nil
        left, lineX, partX = ns.snapAxis(left, width, wide, moving.across, 10 * unit, grid)
        bottom, lineY, partY = ns.snapAxis(bottom, height, high, moving.up, 10 * unit, grid)
    end
    guideX:SetShown(lineX ~= nil)
    if lineX then
        guideX:SetSize(2 * unit, high)
        guideX:SetPoint("LEFT", lineX - unit, 0)
    end
    guideY:SetShown(lineY ~= nil)
    if lineY then
        guideY:SetSize(wide, 2 * unit)
        guideY:SetPoint("BOTTOM", 0, lineY - unit)
    end
    local x, y
    partX, x = placeFor(left, width, wide, partX)
    partY, y = placeFor(bottom, height, high, partY)
    local point = VERTICAL[partY] .. HORIZONTAL[partX]
    moving.moved(point == "" and "CENTER" or point, x, y)
end)

-- Elements may lie on each other while everything shows. The chosen one counts, else the largest; a click takes the next.
local after -- what a click without a drag goes on to
local function under(frame)
    local list = {}
    for key, other in pairs(anchors) do
        if other == frame or other:IsVisible() and not isAway(key) and (unlocked or zoned(key) or not zoned(frame.key) and (not preview or leadsOn(key))) and other:IsMouseOver() then
            list[#list + 1] = {key = key, frame = other, size = other:GetWidth() * other:GetHeight()}
        end
    end
    table.sort(list, function(a, b)
        if a.size ~= b.size then
            return a.size > b.size
        end
        return a.key < b.key
    end)
    for i, one in ipairs(list) do
        if one.key == selected then
            return one, list[i % #list + 1]
        end
    end
    return list[1]
end

-- For frames with the scale of UIParent. moved(point, x, y) puts the frame there.
function ns.draggable(frame, moved, snaps)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        if snaps and preview and not unlocked and not zoned(frame.key) then
            return
        end
        local cursorX, cursorY = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        local who = snaps and under(frame).frame or frame
        after = nil
        local left, bottom = rectOf(who)
        moving = {frame = who, moved = snaps and who.move or moved, x = cursorX / scale - left, y = cursorY / scale - bottom}
        if snaps and (unlocked or zoned(who.key)) then -- a window like the bags just goes where it is pulled
            moving.across, moving.up = targetsFor(who)
        end
        guideX:Hide()
        guideY:Hide()
        mover:Show()
        ns.seeThrough(zoned(who.key))
    end)
    frame:SetScript("OnDragStop", function()
        mover:Hide()
        ns.refreshEdit()
        if zoned(frame.key) then
            ns.refreshSettings()
        end
    end)
end

local gridFrame = CreateFrame("Frame", nil, UIParent)
gridFrame:SetAllPoints(UIParent)
gridFrame:SetFrameStrata("BACKGROUND")
gridFrame:Hide()
local gridLines = {}

local function updateGrid()
    gridFrame:SetShown(unlocked and db.grid)
    if not gridFrame:IsShown() then
        return
    end
    local unit, used = pixel(), 0
    local wide, high = UIParent:GetWidth(), UIParent:GetHeight()
    local step = GRID * unit
    local function line(upright, offset)
        used = used + 1
        gridLines[used] = gridLines[used] or ns.block(gridFrame, "text")
        local texture, thick = gridLines[used], offset == 0 and 3 * unit or unit
        texture:ClearAllPoints()
        texture:SetSize(upright and thick or wide, upright and high or thick)
        texture:SetPoint("CENTER", upright and offset or 0, upright and 0 or offset)
        texture:SetAlpha(offset == 0 and 0.9 or 0.3)
        texture:Show()
    end
    for i = -math.floor(wide / 2 / step), math.floor(wide / 2 / step) do
        line(true, i * step)
    end
    for i = -math.floor(high / 2 / step), math.floor(high / 2 / step) do
        line(false, i * step)
    end
    for i = used + 1, #gridLines do
        gridLines[i]:Hide()
    end
end

-- The free edge around everything, a little darker, with a line where it ends.
local edgeFrame = CreateFrame("Frame", nil, UIParent)
edgeFrame:SetAllPoints(UIParent)
edgeFrame:SetFrameStrata("BACKGROUND")
edgeFrame:Hide()
local edgeParts = {}
for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
    edgeParts[side] = {shade = ns.block(edgeFrame, "dark"), line = ns.block(edgeFrame, "us", "OVERLAY")}
    edgeParts[side].shade:SetAlpha(0.45)
end

local function updateEdge()
    edgeFrame:SetShown(unlocked)
    if not edgeFrame:IsShown() then
        return
    end
    local wide, high, low, thick = UIParent:GetWidth(), UIParent:GetHeight(), ns.barsBottom(), 2 * pixel()
    local free = high - MARGIN - low
    local function put(side, x, y, width, height, lineX, lineY, lineWidth, lineHeight)
        edgeParts[side].shade:SetPoint("BOTTOMLEFT", x, y)
        edgeParts[side].shade:SetSize(width, height)
        edgeParts[side].line:SetPoint("BOTTOMLEFT", lineX, lineY)
        edgeParts[side].line:SetSize(lineWidth, lineHeight)
    end
    put("TOP", 0, high - MARGIN, wide, MARGIN, MARGIN, high - MARGIN, wide - 2 * MARGIN, thick)
    put("BOTTOM", 0, 0, wide, low, MARGIN, low - thick, wide - 2 * MARGIN, thick)
    put("LEFT", 0, low, MARGIN, free, MARGIN - thick, low, thick, free)
    put("RIGHT", wide - MARGIN, low, MARGIN, free, wide - MARGIN, low, thick, free)
end

-- The anchor keeps scale 1, so a saved place means the same at every size. Everything seen sits in its body.
-- top: it belongs to the upper edge and keeps its distance to that, not to the middle, when the screen has another height than ours.
local TALL = 960
local function anchor(key, title, x, y, width, height, top)
    local relative = top and "TOP" or "CENTER"
    y = top and y - TALL / 2 or y
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(width, height)
    frame:SetFrameStrata("LOW") -- behind the game's windows
    frame:EnableMouse(false)
    frame.key, frame.title = key, title
    frame.move = function(point, left, top)
        db.places[key] = {point, point, left, top}
        frame.place()
    end
    frame.nudge = function(right, up)
        local left, bottom, wide, high = rectOf(frame)
        if left + right < 0 or bottom + up < 0 or left + right + wide > UIParent:GetWidth()
                or bottom + up + high > UIParent:GetHeight() then
            return
        end
        local saved = db.places[key] or frame.home and frame.home() and {"TOPLEFT", "TOPLEFT", left, bottom + high - UIParent:GetHeight()}
            or {"CENTER", relative, x, y}
        db.places[key] = {saved[1], saved[2], saved[3] + right, saved[4] + up}
        frame.place()
    end
    ns.draggable(frame, frame.move, true)
    frame:SetScript("OnMouseDown", function(_, button)
        local one, another = under(frame)
        if leadsOn(one.key) or zoned(one.key) then
            ns.openPart(one.key)
            return
        end
        after = button == "LeftButton" and another or nil
        ns.select(one.key)
    end)
    frame:SetScript("OnMouseUp", function()
        if after then
            ns.select(after.key)
        end
        after = nil
    end)
    frame:SetScript("OnMouseWheel", function(_, delta)
        local one = under(frame).key
        db[one .. "Scale"] = math.min(math.max(db[one .. "Scale"] + delta * 0.05, 0.6), 2)
        ns.select(one)
    end)
    frame:EnableMouseWheel(false)
    frame:SetScript("OnEnter", function() ns.hoverElement(key) end)
    frame:SetScript("OnLeave", function() ns.hoverElement(nil) end)
    frame.place = function()
        if InCombatLockdown() and frame:IsProtected() then
            return
        end
        local saved = db.places[key]
        frame:ClearAllPoints()
        if saved then
            frame:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
        elseif frame.home and frame.home() then -- where it belongs as long as you haven't moved it
            frame:SetPoint(frame.home())
        else
            frame:SetPoint("CENTER", UIParent, relative, x, y)
        end
        -- The name stands on the element, inside where there is no room above, and never runs off the screen.
        local left, low, wide, high = rectOf(frame)
        left, wide = left or 0, wide or 0
        local above = low ~= nil and low + high + 22 < UIParent:GetHeight()
        local side = left + wide / 2 > UIParent:GetWidth() / 2 + 1 and "RIGHT" or "LEFT"
        frame.tag:ClearAllPoints()
        if zoned(key) then
            nameBeside(frame, left, low or 0, wide, high or 0)
        else
            frame.tag:SetPoint((above and "BOTTOM" or "TOP") .. side, frame, "TOP" .. side, 0, 0)
        end
        frame.snap()
    end
    frame.body = CreateFrame("Frame", nil, frame)
    frame.body:SetPoint("CENTER")
    -- Between two pixels every edge is rounded by itself and lines end up one too long. grid: what has to sit on whole pixels.
    frame.grid = frame.body
    frame.snap = function()
        if InCombatLockdown() and frame.body:IsProtected() then
            return
        end
        local aside = (frame.aside or 0) / frame.body:GetScale()
        frame.body:SetPoint("CENTER", 0, aside)
        local left, bottom = frame.grid:GetRect()
        if left and bottom then
            local grid, body = ns.px(frame.grid, 1), ns.px(frame.body, 1)
            left, bottom = left / grid, bottom / grid
            frame.body:SetPoint("CENTER", (math.floor(left + 0.5) - left) * body, aside + (math.floor(bottom + 0.5) - bottom) * body)
        end
    end
    frame.fit = function(newWidth, newHeight)
        width, height = newWidth or width, newHeight or height
        local scale = db[key .. "Scale"]
        frame:SetSize(width * scale, height * scale)
        frame.body:SetSize(width, height)
        frame.body:SetScale(scale)
        frame.body:SetAlpha(db[key .. "Alpha"] * (frame.dim or 1) * (unlocked and selected and selected ~= key and 0.35 or 1))
        frame.snap()
    end
    local handle = CreateFrame("Frame", nil, frame)
    handle:SetAllPoints()
    ns.box(handle, "lightblue", "lightblue")
    local tag = CreateFrame("Frame", nil, handle)
    ns.box(tag, "dark", "lightblue")
    local label = ns.text(tag, 12)
    label:SetPoint("CENTER")
    label:SetText(title)
    tag:SetSize(label:GetStringWidth() + 14, 19)
    handle:Hide()
    frame.handle, frame.tag, frame.label = handle, tag, label
    anchors[key] = frame
    return frame
end

-- Some have lines that hang outside of them, like the pet under the player: frame.lines, by any key.
local function isOver(frame)
    for _, line in pairs(frame.lines or {}) do
        if line:IsVisible() and line:IsMouseOver() then
            return true
        end
    end
    return frame:IsMouseOver()
end

-- While nothing happens, elements step back, until the mouse is on them.
function ns.dimAnchors(calm)
    for key, frame in pairs(anchors) do
        local away = calm and FADES[key] and db[FADES[key]] and not unlocked and not preview and not zoned(key) and not isOver(frame)
        local goal = away and db.fadeTo or 1
        if goal ~= (frame.goal or 1) then
            frame.goal = goal
            ns.startFading()
        end
    end
end

function ns.fadeAnchors(step)
    local busy = false
    for key, frame in pairs(anchors) do
        local now, goal = frame.dim or 1, frame.goal or 1
        if now ~= goal then
            frame.dim = goal > now and math.min(goal, now + step) or math.max(goal, now - step)
            frame.body:SetAlpha(db[key .. "Alpha"] * frame.dim)
            busy = busy or frame.dim ~= goal
        end
    end
    return busy
end

-- Texts are made in one size. What code sets later counts as the new one.
local texts = setmetatable({}, {__mode = "k"})
local function sizeTexts(frame, factor)
    for _, region in ipairs({frame:GetRegions()}) do
        if region:GetObjectType() == "FontString" then
            local file, size, flags = region:GetFont()
            local known = texts[region]
            if file and size and (known or factor ~= 1) then
                if not known or math.abs(size - known.set) > 0.05 then
                    known = {base = size}
                    texts[region] = known
                end
                known.set = known.base * factor
                region:SetFont(file, known.set, flags)
            end
        end
    end
    for _, child in ipairs({frame:GetChildren()}) do
        -- Rows of auras belong to the game once they are secret.
        if child:CanBeAccessedInContext() and not child.follows and child:GetObjectType() ~= "AuraContainer" then
            sizeTexts(child, factor)
        end
    end
end

local WITHOUT = {minimap = true, bags = true, bank = true}
local function fitTexts()
    for key, frame in pairs(anchors) do
        local factor = db.textSize * db[key .. "Text"]
        if not WITHOUT[key] and (factor ~= 1 or frame.sized) then
            frame.sized = true
            sizeTexts(frame.body, factor)
        end
    end
end

function ns.placeAll()
    for _ = 1, 3 do -- some stand on others: the calls on the raid, the raid on your own frame
        for _, frame in pairs(anchors) do
            frame.place()
        end
    end
end

function ns.hasElement(key)
    return anchors[key] ~= nil
end

-- To the place where an element, or anything of a page, shows. Whoever is at one of them already stays there.
function ns.goTo(key)
    if anchors[key] and not PLACE_OF[key] then
        return
    end
    local keys, all = {key}, true
    for other in pairs(PLACE_OF[key] and {} or PLACE_OF) do
        local home = ns.moduleOf[other] or other
        if (ns.hostOf[home] or home) == key then
            keys[#keys + 1] = other
        end
    end
    local now, first = ns.editPlace(), nil
    for _, one in ipairs(keys) do
        all = all and PLACE_OF[one] == nil
        if PLACE_OF[one] and isAt(one, now) then
            return
        end
    end
    for _, place in ipairs(all and {} or ns.PLACES) do
        for _, one in ipairs(keys) do
            first = first or PLACE_OF[one] and isAt(one, place[1]) and place[1] or nil
        end
    end
    db.editPlace = first or db.editPlace
end

-- Edit mode with this one chosen, at the place where it shows.
function ns.editElement(key)
    ns.goTo(key)
    ns.setUnlocked(true)
    if unlocked then
        ns.select(key)
    end
end

local function icon(parent, size)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(size, size)
    local rim = ns.rim(frame, frame)
    table.insert(ns.boxes, function()
        if frame:CanBeAccessedInContext() then -- those in a row of auras are locked while auras are secret
            rim.fit()
        end
    end)
    frame.texture = frame:CreateTexture(nil, "ARTWORK")
    frame.texture:SetAllPoints()
    frame.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return frame
end

-- Pet: specs that fight with one. A pet that died and vanished still counts as dead until a living one is back.
local PET_SPECS = {[253] = true, [255] = true, [252] = true, [265] = true, [266] = true, [267] = true}
local CALL_PET, REVIVE_PET, GRIMOIRE_OF_SACRIFICE = 883, 982, 108503
local SUMMON = {DEATHKNIGHT = 46584, WARLOCK = 688}
local class = select(2, UnitClass("player"))
local petFrame = anchor("pet", "Pet warning", -180, -20, 72, 72)
local petIcon = icon(petFrame.body, 72)
petIcon:SetPoint("CENTER")
ns.glow(petIcon)
local petDied, missingSince = false, nil

-- WoW Forever has no such specs: who has learned to call one fights with one, unless a warlock gave it up for power.
local SUMMONS, DEMONIC_SACRIFICE = {688, 697, 712, 713, 691}, 18788
local function hasPet()
    if not ns.forever then
        local spec = C_SpecializationInfo.GetSpecialization()
        return PET_SPECS[spec and C_SpecializationInfo.GetSpecializationInfo(spec) or 0]
    elseif class ~= "WARLOCK" then
        return class == "HUNTER" and C_SpellBook.IsSpellKnown(CALL_PET)
    end
    for _, spell in ipairs(C_SpellBook.IsSpellKnown(DEMONIC_SACRIFICE) and {} or SUMMONS) do
        if C_SpellBook.IsSpellKnown(spell) then
            return true
        end
    end
end

local function petState()
    local over = select(2, IsInInstance()) == "arena" and (readable(C_PvP.GetActiveMatchState()) or 0) >= Enum.PvPMatchState.PostRound
    if over or UnitIsDeadOrGhost("player") or IsMounted() or UnitInVehicle("player") or UnitOnTaxi("player") then
        missingSince = nil
        return nil
    end
    if readable(UnitExists("pet")) then
        missingSince = nil
        petDied = readable(UnitIsDead("pet")) == true
        return petDied and "dead" or nil
    end
    if not IsInInstance() and not UnitAffectingCombat("player") then
        missingSince = nil
        return nil
    end
    if not hasPet() then
        return nil
    end
    if class == "WARLOCK" and C_SpellBook.IsSpellKnown(GRIMOIRE_OF_SACRIFICE) then
        return nil
    end
    -- The pet is gone for a moment after dismounting and on loading screens.
    missingSince = missingSince or GetTime()
    if GetTime() - missingSince < 2 then
        return nil
    end
    return petDied and "dead" or "missing"
end

local petShown = false

local function updatePet()
    local state = db.pet and petState()
    if state and not petShown then
        ns.play(db.petSound)
    end
    petShown = state and true or false
    if db.pet and (unlocked or preview or shows("pet")) then
        state = "dead"
    end
    petFrame:SetShown(db.pet)
    ns.come(petIcon, state)
    if state then
        local spell = SUMMON[class] or state == "dead" and REVIVE_PET or CALL_PET
        petIcon.texture:SetTexture(C_Spell.GetSpellTexture(spell))
    end
end

-- Health: secret in PvP, so nothing here knows the number. The game draws it: the bar and the text take the secret value,
-- and a curve turns it into an alpha of 1 below the limit and 0 above. That is also why there can't be a sound.
local HEALTH_WIDTH, HEALTH_HEIGHT = 200, 18
local healthFrame = anchor("health", "Health bar", 0, -140, HEALTH_WIDTH + 4, HEALTH_HEIGHT + 4)
local healthBar = CreateFrame("StatusBar", nil, healthFrame.body)
healthBar:SetPoint("TOPLEFT", 2, -2)
healthBar:SetPoint("BOTTOMRIGHT", -2, 2)
ns.surface(healthBar)
local r, g, b = unpack(ns.COLORS.us)
healthBar:SetStatusBarColor(ns.shade(r, g, b, true))
healthBar:SetMinMaxValues(0, 100)
local healthText = ns.text(healthBar, 14, "text", "OUTLINE")
healthText:SetPoint("CENTER")
-- What spells cost, whatever the class calls it. Secret as well.
local energyBar = CreateFrame("StatusBar", nil, healthBar)
energyBar:SetSize(HEALTH_WIDTH, 7)
ns.surface(energyBar)
energyBar:SetMinMaxValues(0, 100)
local healthRim, energyRim = ns.rim(healthBar, healthBar), ns.rim(energyBar, energyBar)
local function fitHealth()
    healthRim.fit()
    energyRim.fit()
    energyBar:SetPoint("TOPLEFT", healthBar, "BOTTOMLEFT", 0, -ns.px(healthBar, 4)) -- both share the rim between them
end
fitHealth()
table.insert(ns.boxes, fitHealth)

local function updateEnergy()
    local kind, token = UnitPowerType("player")
    energyBar:SetStatusBarColor(ns.powerColor(readable(token), ns.class))
    energyBar:SetValue(UnitPowerPercent("player", nil, false, CurveConstants.ScaleTo100))
    energyBar:SetShown(db.energy)
    energyBar:SetAlpha((unlocked or previews("health") or shows("health")) and 1 or ns.powerAlpha("player", kind))
end
-- 1 for a living unit below the percentage, 0 otherwise. The result is secret.
-- soft: fades in between so many percent above and below, so health that goes back and forth there doesn't make it blink.
local curves = {}
function ns.lowAlpha(unit, percent, from, soft)
    from, soft = (from or 0) / 100, (soft or 0) / 100
    local name = percent + from + soft * 100000 -- one number for all three
    local curve = curves[name]
    if not curve then
        curve = C_CurveUtil.CreateCurve()
        curve:SetType(Enum.LuaCurveType.Linear)
        if from > 0 then
            curve:AddPoint(0, 0)
        end
        for _, point in ipairs({{from, 0}, {from + 0.001, 1}, {percent / 100 - soft, 1}, {percent / 100 + soft + 0.001, 0}, {1, 0}}) do
            curve:AddPoint(point[1], point[2])
        end
        curves[name] = curve
    end
    return UnitHealthPercent(unit, true, curve)
end

local lowFrame, lowBeside = anchor("low", "Low health warning", 0, ns.forever and 48 or -140, 100, 28), nil
function lowFrame.home() -- in the place of the health bar, or beside it
    if db.health and not ns.forever then
        return "LEFT", healthFrame, "RIGHT", 8, 0
    end
end
-- Whether it shows is the alpha of a frame of its own around what blinks. On the text itself it didn't hold: setting a colour sets the
-- alpha of a text too, and somebody saw "78%" there with the limit at 35.
local lowShade = CreateFrame("Frame", nil, lowFrame.body)
lowShade:SetAllPoints()
lowShade:SetAlpha(0)
local lowPulse = CreateFrame("Frame", nil, lowShade)
lowPulse:SetAllPoints()
local lowText = ns.text(lowPulse, 26, "low", "THICKOUTLINE")
ns.paint(function() lowText:SetTextColor(unpack(ns.COLORS.low)) end)
lowText:SetPoint("CENTER")
local pulse = lowPulse:CreateAnimationGroup()
pulse:SetLooping("BOUNCE")
local fade = pulse:CreateAnimation("Alpha")
fade:SetFromAlpha(1)
fade:SetToAlpha(0.4)
fade:SetDuration(0.35)

local function updateHealth()
    local sample = unlocked or previews("health") or shows("health")
    local wanted = not UnitIsDeadOrGhost("player") and (ns.forever or select(2, IsInInstance()) == "arena")
    local showBar, showLow = db.health and (sample or wanted), db.lowWarning and (sample or wanted)
    healthFrame:SetShown(showBar)
    lowFrame:SetShown(showLow)
    if lowBeside ~= db.health then
        lowBeside = db.health
        lowFrame.place()
    end
    if not showBar and not showLow then
        pulse:Stop()
        return
    end
    local percent = UnitHealthPercent("player", true, CurveConstants.ScaleTo100)
    updateEnergy()
    healthBar:SetValue(percent)
    healthText:SetFormattedText("%.0f%%", percent)
    if sample then
        lowText:SetText(db.lowPercent .. "%")
    else
        lowText:SetFormattedText("%.0f%%", percent)
    end
    lowShade:SetAlpha(sample and 1 or ns.lowAlpha("player", db.lowPercent))
    if not showLow then
        pulse:Stop()
    elseif not pulse:IsPlaying() then
        pulse:Play()
    end
end

-- Procs: the game itself says which button lights up, for every spec.
local MAX_PROCS, PROC_SIZE = 3, 46
local procRow = {frame = anchor("procs", "Procs", 0, -95, MAX_PROCS * (PROC_SIZE + 6), PROC_SIZE)}
local glowing = {}
local CHEETAH = 186257
-- A proc comes in with a flash and then keeps shimmering.
procRow.icons = ns.symbols(function()
    local frame = CreateFrame("Frame", nil, procRow.frame.body)
    frame:SetSize(PROC_SIZE, PROC_SIZE)
    frame.icon = icon(frame, PROC_SIZE) -- whether you can press it may be secret, so that has an alpha of its own
    frame.icon:SetPoint("CENTER")
    ns.glow(frame.icon)
    local flash = ns.block(frame.icon, "text", "OVERLAY")
    flash:SetAllPoints()
    flash:SetAlpha(0)
    frame.flash = flash:CreateAnimationGroup()
    local light = frame.flash:CreateAnimation("Alpha")
    light:SetFromAlpha(0.45) -- brighter, and for that moment nobody sees which spell it is
    light:SetToAlpha(0)
    light:SetDuration(0.4)
    return frame
end, PROC_SIZE + 6, "CENTER")
local onGlobal = {} -- [spell] = true while only the global cooldown runs

-- A proc for a spell that still recovers is no help. Kill Command lights up under two ids, and only the one you know has a
-- cooldown: every id with that icon is asked.
local function recovers(spell, texture)
    local function waits(one)
        local info = C_Spell.GetSpellCooldown(one)
        return info ~= nil and readable(info.isActive) == true and onGlobal[one] == false
    end
    if waits(spell) then
        return true
    end
    for one, owner in pairs(db.seen) do
        if one ~= spell and owner == class and C_Spell.GetSpellTexture(one) == texture and ns.known(one) and waits(one) then
            return true
        end
    end
    return false
end

local pickedNow, pickedAt = nil, 0 -- asked many times a second, and talents change rarely
local function picked()
    if pickedNow and GetTime() - pickedAt < 2 then
        return pickedNow
    end
    local list = {}
    pickedNow, pickedAt = list, GetTime()
    for spell in pairs(ns.spells("procs")) do
        if ns.known(spell) then
            list[#list + 1] = spell
        end
    end
    table.sort(list)
    return list
end

local function hasEnemy()
    return UnitExists("target") and readable(UnitCanAttack("player", "target")) ~= false and readable(UnitIsDead("target")) ~= true
end

-- Healers look at friends or at nobody: what they heal with needs no enemy.
local function isHealer()
    local spec = not ns.forever and C_SpecializationInfo.GetSpecialization()
    return spec and select(5, C_SpecializationInfo.GetSpecializationInfo(spec)) == "HEALER"
        or readable(UnitGroupRolesAssigned("player")) == "HEALER"
end

-- Procs that are buffs: in the middle, or left of the spells to press if the class has both.
local buffRow, buffKey, buffUnit
local function drawBuffs(on)
    local groups, split = {}, #picked() > 0
    local key = split and "split " or ""
    for _, proc in ipairs(ns.PROC_BUFFS or {}) do
        if not db.ignored[proc.buff] then
            groups[#groups + 1] = {filter = "HELPFUL", count = 1, spells = {[proc.buff] = true}, lit = true, stacks = proc.stacks,
                face = proc.press and C_Spell.GetSpellTexture(proc.press)}
            key = key .. proc.buff .. " "
        end
    end
    local own = {}
    for buff in pairs(ns.spells("lit")) do
        own[#own + 1] = buff
    end
    table.sort(own)
    for _, buff in ipairs(own) do
        groups[#groups + 1] = {filter = "HELPFUL", count = 1, spells = {[buff] = true}, lit = true, stacks = true}
        key = key .. buff .. " "
    end
    if key ~= buffKey then -- what a row holds is fixed once it is built
        if buffRow then
            buffRow:Watch(nil)
        end
        buffRow, buffKey, buffUnit = nil, key, nil
        if #groups > 0 then
            local body = procRow.frame.body
            procRow.split = split
            buffRow = ns.auras(body, PROC_SIZE, split and "LEFT" or "CENTER", groups)
            buffRow:SetSize(MAX_PROCS * (PROC_SIZE + 6), PROC_SIZE)
            if split then
                buffRow:SetPoint("TOPRIGHT", body, "TOP", -5, 0)
            else
                buffRow:SetPoint("CENTER", body)
            end
        end
    end
    local unit = on and "player" or nil
    if buffRow and unit ~= buffUnit then
        buffUnit = unit
        buffRow:Watch(unit)
    end
    return buffRow ~= nil and on
end

local function drawProcs(shown, usable, kept)
    local row = procRow
    local can = {}
    for i, texture in ipairs(shown) do
        can[texture] = usable[i]
    end
    row.frame:SetShown(db.procs or zoned("procs"))
    row.icons.draw(shown, function(i, count)
        return (kept and row.split and i - 0.4 or i - (count + 1) / 2) * (PROC_SIZE + 6)
    end, function(frame, texture, new)
        frame.icon.texture:SetTexture(texture)
        if type(can[texture]) == "nil" then
            frame.icon:SetAlpha(1)
        else
            ns.alphaFrom(frame.icon, can[texture], 1, 0) -- secret or not
        end
        if new and db.alertMotion == "pop" then
            frame.flash:Stop()
            frame.flash:Play()
        end
    end)
end

local function procSamples()
    local kit = ns.callSpells
    return ns.PRESS or class == "HUNTER" and {34026, 193455, 217200} or kit and {kit.kick[1], kit.peel[1], kit.defend[1][1]} or {}
end

-- What would light up.
local function litSamples()
    local list = {}
    for _, proc in ipairs(ns.seenProcs()) do
        local spell = proc.spells[1]
        if proc.known and not db.ignored[spell] then
            list[#list + 1] = proc.texture
        end
    end
    if #list == 0 then
        for i, spell in ipairs(procSamples()) do
            list[i] = C_Spell.GetSpellTexture(spell)
        end
    end
    return list
end

local function updateProcs()
    local shown, usable, textures = {}, {}, {}
    local sample = unlocked or preview or shows("procs")
    if db.procs and sample then
        for i, texture in ipairs(litSamples()) do
            shown[i] = i <= db.procsMax and texture or nil
        end
    elseif db.procs and UnitAffectingCombat("player") and (hasEnemy() or isHealer()) then
        local enemy, lit = hasEnemy(), {unpack(glowing)}
        -- No procs, but your own picks: ready, or with every charge back.
        for _, spell in ipairs(picked()) do
            local charges = C_Spell.GetSpellCharges(spell)
            local running = charges and charges.isActive
            if not charges then
                local info = C_Spell.GetSpellCooldown(spell)
                running = info ~= nil and readable(info.isActive) == true and onGlobal[spell] ~= true
            end
            if readable(running) == false then
                lit[#lit + 1] = spell
            end
        end
        for _, spell in ipairs(lit) do
            -- Kill Command lights up under two ids with one icon.
            local texture = C_Spell.GetSpellTexture(spell)
            local can = C_Spell.IsSpellUsable(spell) -- resources, pet, form
            if readable(can) ~= false and (enemy or C_Spell.IsSpellHelpful(spell)) and not db.ignored[spell] and spell ~= CHEETAH and texture and not recovers(spell, texture) and not textures[texture] and #shown < db.procsMax then
                textures[texture] = true
                table.insert(shown, texture)
                usable[#shown] = can
            end
        end
    end
    drawProcs(shown, usable, drawBuffs(db.procs and not sample))
end

local function noteCooldowns()
    local function note(spell)
        local info = C_Spell.GetSpellCooldown(spell)
        onGlobal[spell] = info and readable(info.isOnGCD) == true or false
    end
    for _, spells in ipairs({glowing, picked()}) do
        for _, spell in ipairs(spells) do
            note(spell)
        end
    end
    for spell, owner in pairs(db.seen) do -- also before it lights up, or the first look would find nothing noted
        if owner == class then
            note(spell)
        end
    end
end

local function glow(spell, on)
    spell = readable(spell)
    if not spell then
        return
    end
    for i = #glowing, 1, -1 do
        if glowing[i] == spell then
            table.remove(glowing, i)
        end
    end
    if on then
        glowing[#glowing + 1] = spell
        db.seen[spell] = class
    end
    updateProcs()
end

-- Queue: a movable panel, one row per queue. The eye is never seen; its button lies unseen on the panel, because only
-- Blizzard's own button may leave a queue.
local ROW_WIDTH, ROW_HEIGHT, ROW_SIGN, PADDING = 344, 50, 42, 12
local queueFrame = anchor("queue", "Queue time", 0, 330, ROW_WIDTH + 2 * PADDING, ROW_HEIGHT, true)
local queuePanel = ns.box(CreateFrame("Frame", nil, queueFrame.body))
queuePanel:SetAllPoints()
local queueRows, queueLines = {}, {}
-- As one line of text it stands under FPS, ping and time and goes along with them.
local LINE_WIDTH, LINE_HEIGHT, LINE_SIGN = 290, 32, 34
-- FPS and time, or the corner where they would be. What belongs to them opens below, above them at the foot of the screen, and
-- to the side that has room.
function ns.clockPlace()
    local left, low, wide, high = 20, UIParent:GetHeight() - 40, 225, 20
    if anchors.fps and rectOf(anchors.fps) then
        left, low, wide, high = rectOf(anchors.fps)
    end
    return left, low, wide, high, left + wide / 2 > UIParent:GetWidth() / 2, low + high / 2 < UIParent:GetHeight() / 2
end
function ns.isOnClock()
    if anchors.fps then
        return anchors.fps:IsVisible() and readable(anchors.fps:IsMouseOver(4, -4, -4, 4)) == true
    end
    local left, low, wide, high = ns.clockPlace()
    local x, y = GetCursorPosition()
    x, y = x / UIParent:GetEffectiveScale(), y / UIParent:GetEffectiveScale()
    return x >= left and x <= left + wide and y >= low and y <= low + high
end
-- A few units for each picture, so things that make room for each other slide.
local PACE = 220
function ns.step(now, goal, passed)
    return now < goal and math.min(now + passed * PACE, goal) or math.max(now - passed * PACE, goal)
end
local AWAY, NEXT = 12, 10 -- from the clock, and from the queue to the buttons
local function atClock()
    return db.queueSmall and not db.places.queue
end
-- What the game may show below the clock: its frames for bosses and the seats of a vehicle. Returns the sides of one in this place.
local BELOW = {"Boss1TargetFrame", "Boss2TargetFrame", "Boss3TargetFrame", "Boss4TargetFrame", "Boss5TargetFrame", "VehicleSeatIndicator"}
local function inTheWay(x, y, w, h)
    for _, name in ipairs(BELOW) do
        local frame, left, low, wide, high = _G[name], nil, nil, nil, nil
        if frame and frame:IsVisible() and frame:GetAlpha() > 0 then
            left, low, wide, high = rectOf(frame)
        end
        if left and x < left + wide and left < x + w and y < low + high and low < y + h then
            return left, left + wide
        end
    end
end
ns.inTheWay = inTheWay
local function belowIt()
    local dungeon = anchors.dungeon
    if (unlocked or preview) and not isAt("dungeon", ns.editPlace()) then
        return nil
    end
    return dungeon and dungeon.waits and dungeon:IsVisible() and not db.places.dungeon and dungeon or nil
end
function queueFrame.home()
    if not db.queueSmall then
        return nil
    end
    local dungeon = belowIt()
    if dungeon then
        local _, _, _, _, onRight, onFoot = ns.clockPlace()
        local side = onRight and "RIGHT" or "LEFT"
        local left, low = rectOf(dungeon)
        if left and not onRight and not onFoot then
            local _, to = inTheWay(left, low - AWAY - queueFrame:GetHeight(), queueFrame:GetWidth(), queueFrame:GetHeight())
            if to then
                return "TOPLEFT", UIParent, "BOTTOMLEFT", to + AWAY, low - AWAY
            end
        end
        return (onFoot and "BOTTOM" or "TOP") .. side, dungeon, (onFoot and "TOP" or "BOTTOM") .. side, 0, onFoot and AWAY or -AWAY
    end
    return ns.clockHome()
end
-- The place right at the clock: for the dungeon, else for the queue.
function ns.clockHome()
    local _, _, _, _, onRight, onFoot = ns.clockPlace()
    local side = onRight and "RIGHT" or "LEFT"
    if anchors.fps and onFoot then
        return "BOTTOM" .. side, anchors.fps, "TOP" .. side, 0, AWAY
    elseif anchors.fps then
        return "TOP" .. side, anchors.fps, "BOTTOM" .. side, 0, -AWAY
    end
    return "TOPLEFT", UIParent, "TOPLEFT", 20, -20
end
function ns.queueRoom()
    return atClock() and queueFrame.waits and queueFrame:IsVisible() and AWAY + queueFrame:GetHeight() or 0
end
function ns.isOnQueue(exactly) -- else with the phone beside it, and the way from the clock and to the buttons
    local over = atClock() and queueFrame.waits and queueFrame:IsVisible() and (exactly and queueFrame.queued and queueFrame:IsMouseOver(0, ns.flying() and LINE_HEIGHT or 0, 0, 0)
        or not exactly and queueFrame:IsMouseOver(16, -16, -6, 36))
    return readable(over) == true
end
-- The place for the buttons (Join.lua): which corner of theirs, where on the screen, and how many lines of the queue are before them.
function ns.belowClock(wide, high)
    local left, low, width, height, onRight, onFoot = ns.clockPlace()
    local queue = atClock() and queueFrame.waits and queueFrame:GetHeight() or 0
    local dungeon = belowIt()
    local used = (queue > 0 and AWAY + queue + NEXT or AWAY) + (dungeon and dungeon:GetHeight() + AWAY or 0)
    local x, y = onRight and left + width or left, onFoot and low + height + used or low - used
    for _ = 1, #BELOW do
        local from, to = inTheWay(onRight and x - wide or x, onFoot and y or y - high, wide, high)
        if not from then
            break
        end
        x = onRight and from - AWAY or to + AWAY
    end
    return (onFoot and "BOTTOM" or "TOP") .. (onRight and "RIGHT" or "LEFT"), x, y, queue
end

-- One sign for each kind, the same here, on the buttons and in the window that lets you in. The game calls Solo Shuffle and the
-- like battlegrounds, so its kind says more than its name.
local KIND_SIGNS = {RATEDSHUFFLE = "shuffle", RATEDSOLORBG = "blitz", ARENASKIRMISH = "all_pvp", BATTLEGROUND = "score", EPIC = "epic", BRAWL = "brawl"}
local TEAM_SIGNS = {[2] = "two", [3] = "three"}
function ns.queueKind(name, kind)
    if kind and kind:find("^BRAWL") then
        return "BRAWL"
    end
    return kind == "BATTLEGROUND" and name == RANDOM_EPIC_BATTLEGROUND and "EPIC" or kind or ""
end
local function battleSign(name, kind, size)
    kind = ns.queueKind(name, kind)
    return KIND_SIGNS[kind] or kind == "ARENA" and TEAM_SIGNS[size] or "all_pvp"
end
-- It jumps in when the queue is a new one, as the answer to the click on that same sign.
local function newQueueSign(parent, size)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(size, size)
    local art = ns.edgedPicture(holder, "all_pvp", size)
    art:SetPoint("CENTER")
    local jump = art:CreateAnimationGroup()
    local grow = jump:CreateAnimation("Scale")
    grow:SetScaleFrom(1.7, 1.7)
    grow:SetScaleTo(1, 1)
    grow:SetDuration(0.3)
    grow:SetSmoothing("OUT")
    local last
    local icon
    function holder.show(queue)
        art:SetShown(not queue.icon)
        if queue.icon then -- a flight: the animal you sit on
            icon = icon or ns.flatIcon(holder, size - 2)
            icon:SetPoint("CENTER")
            icon.art:SetTexture(queue.icon)
        else
            art.say(queue.sign or "all_group")
        end
        if icon then
            icon:SetShown(queue.icon ~= nil)
        end
        if last ~= queue.name then
            last = queue.name
            jump:Stop()
            jump:Play()
        end
    end
    parent:HookScript("OnHide", function() last = nil end)
    return holder
end
-- Beside the queue while your phone will ring. It is switched in the settings, or with /slide phone.
local phone = CreateFrame("Frame", nil, queueFrame.body)
phone:SetSize(26, LINE_HEIGHT)
phone:SetPoint("TOPLEFT", queueFrame.body, "TOPRIGHT", 6, 0)
ns.picture(phone, "phone", 26):SetPoint("CENTER")
phone:SetScript("OnEnter", function()
    GameTooltip:SetOwner(phone, "ANCHOR_RIGHT")
    GameTooltip:SetText("Phone alert is on", 1, 1, 1)
    GameTooltip:AddLine("Slide Companion on your phone rings when a queue is ready.", nil, nil, nil, true)
    GameTooltip:Show()
end)
phone:SetScript("OnLeave", function() GameTooltip:Hide() end)
phone:SetMouseClickEnabled(false)
function ns.updatePhone()
    phone:SetShown(ns.isOn("phone") and queueFrame.queued == true)
end
function ns.togglePhone()
    ns.setOn("phone", not ns.isOn("phone"))
    ns.updatePhone()
end

local function queueRow(i)
    local row = queueRows[i]
    if row then
        return row
    end
    row = CreateFrame("Frame", nil, queueFrame.body)
    row:SetSize(ROW_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", PADDING, -(i - 1) * ROW_HEIGHT - PADDING / 2)
    row.sign = newQueueSign(row, 30)
    row.sign:SetPoint("LEFT", 0, 3)
    row.name = ns.text(row, 18, "text", "OUTLINE")
    row.name:SetPoint("TOPLEFT", ROW_SIGN, -4)
    row.name:SetWidth(ROW_WIDTH - ROW_SIGN - 100)
    row.name:SetJustifyH("LEFT")
    row.time = ns.text(row, 22, "text", "OUTLINE")
    row.time:SetPoint("TOPRIGHT", 0, -2)
    row.note = ns.text(row, 13, "soft", "OUTLINE")
    row.note:SetPoint("TOPLEFT", ROW_SIGN, -25)
    row.track = ns.block(row, "track", "BORDER")
    row.track:SetSize(ROW_WIDTH, 3)
    row.track:SetPoint("BOTTOMLEFT", 0, 4)
    row.bar = ns.block(row, "us")
    row.bar:SetPoint("BOTTOMLEFT", 0, 4)
    queueRows[i] = row
    return row
end

local eye, eyeHidden = QueueStatusButton, false
local placeEye = ns.borrow(eye, function() return eyeHidden end, function() eye:SetPoint("CENTER", queueFrame, "CENTER") end)

local function clock(seconds)
    seconds = math.floor(seconds)
    return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

local function drawRow(i, queue)
    local row = queueRow(i)
    local color, time, note, share = "us", "", "", 0
    if queue.state == "ready" then
        color, time, share = "gold", "READY", 1
        note = queue.left and queue.left > 0 and clock(queue.left) .. " left to enter" or "Enter now"
    elseif queue.state == "accepted" then
        color, time, note = "gold", "READY", "Waiting for the others"
        if queue.players and queue.players.total > 0 then
            share = queue.players.accepted / queue.players.total
            time, note = queue.players.accepted .. " / " .. queue.players.total, "Players ready"
        end
    elseif queue.state == "paused" then
        color, time, note = "soft", "PAUSED", "Goes on after this match"
    elseif queue.state == "waiting" then
        local expected = queue.expected or 0
        time, note = clock(queue.waited), "No estimate"
        if expected > 0 then
            share = math.min(queue.waited / expected, 1)
            note = "Expected ~" .. clock(expected)
            if queue.waited > expected then
                note = note .. ", " .. clock(queue.waited - expected) .. " over"
            end
        end
    elseif queue.state == "flight" then
        time, share = (queue.left and not queue.sure and "~" or "") .. clock(queue.left or queue.spent), queue.share or 0
        note = queue.left and "Until you land" or "In the air"
    elseif queue.word then
        time, note = queue.word, ""
    else
        note = "No times for this queue"
    end
    row.sign.show(queue)
    row.name:SetText(queue.name)
    row.time:SetText(time)
    row.time:SetTextColor(unpack(ns.COLORS[(queue.state == "waiting" or queue.state == "flight") and "text" or color]))
    row.note:SetText(note)
    row.bar:SetColorTexture(unpack(ns.COLORS[color]))
    row.bar:SetSize(math.max(ROW_WIDTH * share, 1), 3)
    row.bar:SetShown(share > 0)
    row:Show()
end

-- The same as text in the look of the FPS: the queue on the left, on the right how long, below it the wait as a bar. Right under
-- the time of day, so nothing here may look like one: the wait is told with its units.
local function long(seconds)
    seconds = math.floor(seconds)
    return seconds < 60 and ("%dsec"):format(seconds) or ("%dmin %dsec"):format(math.floor(seconds / 60), seconds % 60)
end
local function waitWords(queue) -- how long, the share of the wait that is over, the same in short
    if queue.state == "ready" then
        return queue.left and queue.left > 0 and "READY " .. clock(queue.left) or "READY"
    elseif queue.state == "accepted" then
        local players = queue.players
        return players and players.total > 0 and players.accepted .. " / " .. players.total or "READY"
    elseif queue.state == "paused" then
        return "paused"
    elseif queue.state == "flight" then
        if not queue.left then
            return long(queue.spent)
        end
        local about = queue.sure and "" or "~"
        return queue.left < 1 and "landing" or about .. long(queue.left), queue.share, queue.left >= 60 and about .. ("%dmin"):format(queue.left / 60 + 0.5) or nil
    elseif queue.state ~= "waiting" then
        return queue.word or ""
    end
    local seconds, expected = math.floor(queue.waited), queue.expected or 0
    local time = long(seconds)
    if expected <= 0 then
        return time
    end
    local whole = math.max(math.floor(expected / 60 + 0.5), 1)
    return ("%s of ~%dmin"):format(time, whole), math.min(queue.waited / expected, 1),
        seconds >= 60 and ("%d of ~%dmin"):format(seconds / 60, whole) or nil
end
-- Queues have their places from the top. The flight has a line of its own below them, so none of them moves when it begins or ends,
-- and it makes room at once for a queue that comes, or the two would lie on each other. When one goes it slides up.
local flightLine
local function drawLine(i, queue)
    local flies = queue.state == "flight"
    local line = queueLines[i]
    if flies then
        line = flightLine
    end
    if not line then
        line = CreateFrame("Frame", nil, queueFrame.body)
        line:SetSize(LINE_WIDTH, LINE_HEIGHT)
        line:SetPoint("TOPLEFT", 0, -(i - 1) * LINE_HEIGHT)
        line.sign = newQueueSign(line, 26)
        line.sign:SetPoint("LEFT")
        line.name = ns.text(line, 13, "text", "OUTLINE")
        line.name:SetPoint("BOTTOMLEFT", LINE_SIGN, 9)
        line.name:SetJustifyH("LEFT")
        line.name:SetWordWrap(false)
        line.time = ns.text(line, 13, "text", "OUTLINE")
        line.time:SetPoint("BOTTOMRIGHT", 0, 9)
        line.name:SetPoint("BOTTOMRIGHT", line.time, "BOTTOMLEFT", -8, 0)
        line.track = CreateFrame("Frame", nil, line)
        line.track:SetSize(LINE_WIDTH - LINE_SIGN, 3)
        line.track:SetPoint("BOTTOMLEFT", LINE_SIGN, 2)
        local back = ns.block(line.track, "panel", "BACKGROUND")
        back:SetPoint("TOPLEFT", -1, 1)
        back:SetPoint("BOTTOMRIGHT", 1, -1)
        line.bar = ns.block(line.track, "text", "ARTWORK")
        line.bar:SetPoint("LEFT")
        if flies then
            flightLine, line.at = line, (i - 1) * LINE_HEIGHT
            line:SetScript("OnUpdate", function(_, passed)
                if line.at ~= line.goal then
                    line.at = ns.step(line.at, line.goal, passed)
                    line:SetPoint("TOPLEFT", 0, -line.at)
                end
            end)
        else
            queueLines[i] = line
        end
    end
    if flies then
        line.goal = (i - 1) * LINE_HEIGHT
        if not line:IsShown() or line.goal > line.at then
            line.at = line.goal
            line:SetPoint("TOPLEFT", 0, -line.at)
        end
    end
    local time, share, brief = waitWords(queue)
    line.sign.show(queue)
    line.name:SetText(queue.name)
    line.time:SetText(time)
    if brief and line.name:GetUnboundedStringWidth() + line.time:GetStringWidth() + 8 > LINE_WIDTH - LINE_SIGN then
        line.time:SetText(brief) -- a long name has the room of the seconds
    end
    line.time:SetTextColor(unpack(ns.COLORS[(queue.state == "ready" or queue.state == "accepted") and "gold" or "text"]))
    line.track:SetShown(share ~= nil)
    line.bar:SetSize(math.max((LINE_WIDTH - LINE_SIGN) * (share or 0), 1), 3)
    if not line:IsShown() or line.leaving then
        if not line.leaving then
            ns.glide(line, 0)
        end
        line.leaving = nil
        line:Show()
    end
    ns.glide(line, 1)
end

-- One you no longer wait in fades, then the buttons below take its place.
local function dropLine(line)
    if line:IsShown() and not line.leaving then
        line.leaving = true
        ns.glide(line, 0, 0.12)
        C_Timer.After(0.15, function()
            if line.leaving then
                line.leaving = nil
                line:Hide()
                queueFrame:SetShown(queueFrame.waits)
            end
        end)
    end
end

-- Between accepting and entering, the game no longer counts it as a queue that is ready or waiting.
local gathering -- {accepted, total, roles, ends} while the players confirm
-- offer: the queue that was ready last, with name, queue, size, ends, full and where its window stood. entered: since when you
-- wait for the others. small: the window about that is put away for this time.
local wait = {offer = {}}
local lastReady, readySign

local function readyCheck(event, info)
    if event == "PVP_ROLE_POPUP_SHOW" or event == "PVP_ROLE_POPUP_HIDE" and info then
        local accepted, total = info.numPlayersAccepted, info.totalNumPlayers
        for _, role in ipairs(info.roles) do
            accepted, total = accepted + role.totalAccepted, total + role.totalRole
        end
        gathering = {accepted = accepted, total = total, roles = info.roles, ends = event == "PVP_ROLE_POPUP_HIDE" and GetTime() + 5 or nil}
    else
        gathering, wait.entered = nil, nil
    end
end

local function shortName(name)
    return ((name or "Queue"):gsub(": All Arenas$", ""):gsub("Battleground", "BG"))
end

-- What has no window of its own to wait in: your group in the finder, groups you asked, battles in the open world and of pets.
local GROUP_SIGNS = {[1] = "quest", [2] = "dungeon", [3] = "raid", [4] = "all_pvp", [7] = "all_pvp", [8] = "score", [9] = "score",
    [114] = "raid", [116] = "quest", [118] = "score", [121] = "dungeon"} -- by the game's number for the category
local function activity(id)
    local info = id and C_LFGList.GetActivityInfoTable(id)
    return id and C_LFGList.GetActivityFullName(id) or "Group", info and GROUP_SIGNS[info.categoryID] or "all_group"
end
local function addOthers(add)
    if C_LFGList.HasActiveEntryInfo() then
        local entry = C_LFGList.GetActiveEntryInfo()
        local ids = entry and entry.activityIDs or {}
        local name, sign = activity(ids[1])
        add({name = #ids > 1 and ("%s +%d"):format(name, #ids - 1) or name, sign = sign, state = "word", word = "listed"})
    end
    local asked, first = 0, nil
    for _, id in ipairs(C_LFGList.GetApplications()) do
        if select(2, C_LFGList.GetApplicationInfo(id)) == "applied" then
            asked, first = asked + 1, first or id
        end
    end
    if first then
        local info = C_LFGList.GetSearchResultInfo(first)
        local name, sign = activity(info and info.activityIDs[1])
        add({name = name, sign = sign, state = "word", word = asked > 1 and ("%d groups asked"):format(asked) or "asked"})
    end
    for i = 1, MAX_WORLD_PVP_QUEUES do
        local status, name, _, _, expected, since, suspended = GetWorldPVPQueueStatus(i)
        if status == "queued" then
            add({name = name, sign = "epic", state = suspended and "paused" or "waiting", waited = GetTime() - (since or 0) / 1000, expected = (expected or 0) / 1000})
        elseif status == "confirm" then
            add({name = name, sign = "epic", state = "ready"})
        end
    end
    local status, expected, since = C_PetBattles.GetPVPMatchmakingInfo()
    if status == "queued" then
        add({name = "Pet Battle", sign = "pet", state = "waiting", waited = since and GetTime() - since or 0, expected = expected})
    elseif status == "suspended" then
        add({name = "Pet Battle", sign = "pet", state = "paused"})
    elseif status then
        add({name = "Pet Battle", sign = "pet", state = "ready"})
    end
end

local function queues()
    local list, inside, instance = {}, IsInInstance()
    local paused, accepted = false, false
    if gathering and (inside or gathering.ends and GetTime() > gathering.ends) then
        gathering = nil
    end
    local function add(queue)
        list[#list + 1] = queue
    end
    for i = 1, GetMaxBattlefieldID() do
        local status, name, size, _, suspended, kind = GetBattlefieldStatus(i)
        local sign = battleSign(name, kind, size)
        name = shortName(name)
        if status == "confirm" then
            lastReady, readySign = name, sign
            add({name = name, sign = sign, state = "ready", left = GetBattlefieldPortExpiration(i)})
        elseif status == "queued" and suspended then
            if instance == "arena" then
                paused = true
            else
                add({name = name, sign = sign, state = "paused"})
            end
        elseif status == "queued" then
            add({name = name, sign = sign, state = "waiting", waited = (GetBattlefieldTimeWaited(i) or 0) / 1000,
                expected = (GetBattlefieldEstimatedWaitTime(i) or 0) / 1000})
        elseif status and status ~= "none" and status ~= "active" and not inside then
            accepted = name
        end
    end
    -- Right after the click the game may take a moment to count. If it goes on waiting instead, somebody has declined.
    local still = list[1] and list[1].state == "ready" and list[1].name == wait.offer.name
    if wait.entered and (inside or not gathering and (GetTime() > (wait.offer.ends or 0) or GetTime() - wait.entered > 4 and not accepted and not still)) then
        wait.entered = nil
    end
    if gathering or accepted or wait.entered then
        if wait.entered and still then
            table.remove(list, 1)
        end
        if not (list[1] and list[1].state == "ready") then
            table.insert(list, 1, {name = accepted or wait.entered and wait.offer.name or lastReady or "Queue", sign = readySign, state = "accepted", players = gathering})
        end
    end
    for category = 1, NUM_LE_LFG_CATEGORYS do
        local mode = GetLFGMode(category)
        local sign, name = "dungeon", "Dungeon"
        if category == LE_LFG_CATEGORY_RF then
            sign, name = "raid", "Raid Finder"
        elseif category == LE_LFG_CATEGORY_WORLDPVP then
            sign, name = "epic", "World PvP"
        end
        if mode == "queued" then
            local stats = {GetLFGQueueStats(category)}
            local since = stats[17]
            add({name = stats[11] or name, sign = sign, state = "waiting", waited = since and GetTime() - since or 0,
                expected = stats[16]})
        elseif mode == "proposal" then
            add({name = name, sign = sign, state = "ready"})
        elseif mode == "rolecheck" then
            add({name = name, sign = sign, state = "word", word = "role check"})
        elseif mode == "suspended" then
            add({name = name, sign = sign, state = "paused"})
        end
    end
    if not inside then
        addOthers(add)
    end
    -- Whatever else the game's eye is there for.
    if #list == 0 and not paused and not inside and eye:IsShown() then
        add({name = "In queue", state = "other"})
    end
    return list
end

local SAMPLES = {
    {name = ns.forever and "Warsong Gulch" or "Solo Shuffle", sign = ns.forever and "score" or "shuffle", state = "waiting", waited = 192, expected = 300},
    ns.forever and {name = "Deadmines", sign = "dungeon", state = "word", word = "listed"} or {name = "Random Dungeon", sign = "dungeon", state = "ready"},
}
local wasReady = 0

-- Only the game's own button may enter, so while its window is open that one says everything: what it is, the time left, Enter.
local GATHERS = {RATEDSHUFFLE = true, BRAWLSHUFFLE = true, RATEDSOLORBG = true, BRAWLSOLORBG = true} -- into the others you go at once

local function dressReady(dialog)
    -- The game calls Solo Shuffle a battleground, so none of its words stay.
    for _, name in ipairs({"background", "bottomArt", "Border", "label", "instanceInfo", "roleDescription", "roleLabel", "roleIcon",
        "enterButton", "leaveButton", "closeButton"}) do
        if dialog[name] then
            dialog[name]:SetAlpha(0)
        end
    end
    local band = ns.askBand(dialog)
    local enter, leave = dialog.enterButton, dialog.leaveButton
    band.close = dialog.closeButton
    local full, shownFor = 0, nil
    local function refresh()
        local index = dialog.activeIndex
        local seconds = index and GetBattlefieldPortExpiration(index) or 0
        if index ~= shownFor or seconds > full then
            full, shownFor = seconds, index
            local _, name, size, _, _, queue = GetBattlefieldStatus(index or 1)
            wait.offer = {name = shortName(name), queue = queue, size = size}
        end
        wait.offer.full, wait.offer.ends = math.max(full, 1), GetTime() + seconds
        wait.offer.left, wait.offer.low, wait.offer.wide, wait.offer.high = ns.rectOf(dialog)
        wait.entered, wait.small = nil, nil
        band.say({sign = battleSign(wait.offer.name, wait.offer.queue, wait.offer.size), title = wait.offer.name or "",
            answers = {{button = enter, word = "Enter"}, leave:IsShown() and {button = leave, word = "Leave the queue"} or nil}})
        band.time(seconds, wait.offer.full)
    end
    band:HookScript("OnShow", refresh)
    band:SetScript("OnHide", function() shownFor = nil end)
    band:SetScript("OnUpdate", function(_, elapsed)
        refresh()
        band.answer(elapsed)
    end)
    enter:HookScript("OnClick", function()
        wait.entered = GATHERS[wait.offer.queue] and GetTime() or nil
        ns.updateQueue()
    end)
    refresh()
end

-- After Enter: the same band in the same place, a sign for each player where the answers were. The game tells how many have accepted
-- and sometimes who heals, never a name. Put away, the line at the top left goes on with it.
local waiting
local function newWaiting()
    waiting = CreateFrame("Frame", "SlideUIQueueWait", UIParent)
    waiting:Hide()
    waiting:SetFrameStrata("DIALOG")
    waiting:SetSize(306, 150)
    waiting.band = ns.askBand(waiting)
    local away = CreateFrame("Button", nil, waiting.band)
    away:SetSize(30, 30)
    away:SetPoint("CENTER", waiting.band.x)
    local line = ns.block(away, "soft")
    line:SetSize(12, 2)
    line:SetPoint("CENTER")
    ns.grows(away, function(size) line:SetScale(size) end)
    away:HookScript("OnEnter", function()
        GameTooltip:SetOwner(away, "ANCHOR_RIGHT")
        GameTooltip:SetText("Minimize", 1, 1, 1)
        GameTooltip:Show()
    end)
    away:HookScript("OnLeave", function() GameTooltip:Hide() end)
    away:SetScript("OnClick", function()
        wait.small = true
        ns.updateQueue()
    end)
    waiting.away = away
    waiting:SetScript("OnUpdate", function(_, elapsed)
        waiting.band.time((wait.offer.ends or 0) - GetTime(), wait.offer.full or 1)
        waiting.band.answer(elapsed)
    end)
end

-- true for everybody who has accepted, "healer" for a healer who is missing, false for anybody else.
local function whoIsIn(players)
    local list = {}
    for _, role in ipairs(players.roles or {}) do
        for i = 1, role.totalRole do
            list[#list + 1] = i <= role.totalAccepted or role.role == "HEALER" and "healer" or false
        end
    end
    for i = #list + 1, players.total do
        list[i] = i <= players.accepted
    end
    return list
end

local function drawWaiting(queue)
    if not waiting then
        newWaiting()
    end
    if not waiting:IsShown() then
        local known = wait.offer.name == queue.name and wait.offer.ends and wait.offer.ends > GetTime()
        if not known then
            wait.offer = {name = queue.name}
        end
        waiting:ClearAllPoints()
        if wait.offer.low then
            waiting:SetPoint("TOP", UIParent, "BOTTOMLEFT", wait.offer.left + wait.offer.wide / 2, wait.offer.low + wait.offer.high)
        else
            waiting:SetPoint("TOP", 0, -135)
        end
        waiting:Show()
    end
    local list, missing = queue.players and whoIsIn(queue.players) or {}, 0
    for _, is in ipairs(list) do
        missing = missing + (is == true and 0 or 1)
    end
    local signs = #list <= ns.MOST_MARKS and #list or 0
    -- The signs say it already, so words only without them.
    waiting.band.say({sign = battleSign(queue.name, wait.offer.queue, wait.offer.size), title = queue.name, players = signs > 0 and signs or nil,
        more = signs == 0 and (#list == 0 and "Waiting for the others" or missing == 0 and "Everybody is ready" or "Waiting for " .. missing .. " more") or nil})
    waiting.band.marks(signs > 0 and list or {})
end

local readyDressed, proposalDressed = false, false
local function isEntering()
    local dialog = PVPReadyDialog
    if db.queue and LFGDungeonReadyPopup and not proposalDressed then
        proposalDressed = true
        xpcall(ns.dressProposal, geterrorhandler(), LFGDungeonReadyPopup)
    end
    if not db.queue or not dialog then
        return false
    end
    if not readyDressed then
        readyDressed = true
        xpcall(dressReady, geterrorhandler(), dialog)
        dialog:HookScript("OnShow", function() C_Timer.After(0, ns.updateQueue) end)
        dialog:HookScript("OnHide", function() ns.updateQueue() end)
    end
    return dialog:IsShown()
end

-- The game's own count of who has accepted says the same as ours. Unseen, it keeps its sound when somebody declines.
local function hideReadyCheck()
    if PVPReadyPopup then
        PVPReadyPopup:SetAlpha(db.queue and 0 or 1)
        ReadyStatus:EnableMouse(not db.queue)
        ReadyStatus.CloseButton:EnableMouse(not db.queue)
    end
end

local function updateQueue()
    hideReadyCheck()
    local list = db.queue and queues() or {}
    local ready = 0
    for _, queue in ipairs(list) do
        ready = ready + (queue.state == "ready" and 1 or 0)
    end
    if ready > wasReady then
        ns.play(db.queueSound)
    end
    wasReady = ready
    if isEntering() then
        for i = #list, 1, -1 do
            if list[i].state == "ready" then
                table.remove(list, i)
            end
        end
    end
    local first = list[1]
    if first and first.state == "accepted" and not wait.small then
        drawWaiting(table.remove(list, 1))
    elseif waiting then
        waiting:Hide()
    end
    if not (first and first.state == "accepted") then
        wait.small = nil
    end
    local flying = ns.flying()
    local sample = db.queue and #list == 0 and not flying and not (waiting and waiting:IsShown()) and (unlocked or preview or shows("queue"))
    if sample then
        list = SAMPLES
    end
    local queued, small = #list, db.queueSmall
    if flying and not small then
        list[queued + 1] = flying
    end
    local spot = small and (select(3, queueFrame.home())) .. (belowIt() and " dungeon" or "") or ""
    for i, queue in ipairs(list) do
        (small and drawLine or drawRow)(i, queue)
    end
    for i = small and 1 or #list + 1, #queueRows do
        queueRows[i]:Hide()
    end
    for i = small and #list + 1 or 1, #queueLines do
        dropLine(queueLines[i])
    end
    if flying and small then
        drawLine(queued + 1, flying)
    elseif flightLine then
        dropLine(flightLine)
    end
    queuePanel:SetShown(not small)
    queueFrame.queued = queued > 0
    ns.updatePhone()
    queueFrame.waits = queueFrame.queued or flying ~= nil
    queueFrame:SetShown(queueFrame.waits or small and (queueLines[1] ~= nil and queueLines[1].leaving == true or flightLine ~= nil and flightLine.leaving == true))
    local rows = math.max(queued + (flying and 1 or 0), 1)
    queueFrame.fit(small and LINE_WIDTH or ROW_WIDTH + 2 * PADDING, small and rows * LINE_HEIGHT or rows * ROW_HEIGHT + PADDING)
    if spot ~= queueFrame.spot then
        queueFrame.spot = spot
        queueFrame.place()
    end
    if ns.queueRoom() ~= queueFrame.room then -- the bosses above it leave room
        queueFrame.room = ns.queueRoom()
        if belowIt() then
            ns.frameGroups.dungeon.update()
        end
    end
    if db.queue ~= eyeHidden then
        eyeHidden = db.queue
        eye:SetAlpha(eyeHidden and 0 or 1)
        eye.Eye:SetAlpha(eyeHidden and 0 or 1)
        QueueStatusFrame:SetAlpha(eyeHidden and 0 or 1) -- its window says the same once more; a right click still opens the menu
        eye:SetHitRectInsets(0, 0, 0, 0)
    end
    placeEye()
    if eyeHidden then
        local ratio = queueFrame:GetEffectiveScale() / eye:GetEffectiveScale()
        local x = (eye:GetWidth() - queueFrame:GetWidth() * ratio) / 2
        local y = (eye:GetHeight() - queueFrame:GetHeight() * ratio) / 2
        local below = flying and (small and LINE_HEIGHT or ROW_HEIGHT) * ratio or 0 -- a flight has no menu
        eye:SetHitRectInsets(x, x, y, y + below)
    end
    eye:EnableMouse(not eyeHidden or queued > 0 and not sample and not unlocked)
end

ns.updateQueue = updateQueue

-- Red names over ghouls, imps and guardians, and "Losing Threat" in the world, off in arenas only. Totem names stay.
local PET_NAMES = {"UnitNameEnemyPetName", "UnitNameEnemyMinionName", "UnitNameEnemyGuardianName", "threatWorldText"}

local function updateNames()
    if InCombatLockdown() then
        return
    end
    local hide = db.petNames and select(2, GetInstanceInfo()) == "arena"
    if hide and not db.names then
        db.names = {}
        for _, cvar in ipairs(PET_NAMES) do
            db.names[cvar] = C_CVar.GetCVar(cvar)
            C_CVar.SetCVar(cvar, "0")
        end
    elseif not hide and db.names then
        for cvar, value in pairs(db.names) do
            C_CVar.SetCVar(cvar, value)
        end
        db.names = nil
    end
end

ns.anchor, ns.readable, ns.icon, ns.class, ns.updateProcs, ns.rectOf = anchor, readable, icon, class, updateProcs, rectOf

-- key: a module or something of it. Its own page counts too, but where a group plays its real frames say more.
function ns.isSample(key)
    return unlocked or previews(key) or key ~= nil and shows(key) and not ((key == "party" or key == "raid") and IsInGroup())
end

-- Battlegrounds have things where others stand elsewhere.
function ns.isBattleSample()
    return (unlocked or preview) and ns.editPlace() == "pvp" or not unlocked and (shows("score") or shows("foes"))
end

-- Outside arenas the player and target frames stand where the calls have their place in the round. There, and only while
-- both are up, a call moves above or below the frame. In arenas and in edit mode everything is where you put it.
local STEP_ASIDE = {"procs", "setup", "kick", "peel"}
local ABOVE, BELOW = 28, 26 -- room for the auras above and the cast bar below a frame
local function stepAside()
    local out = ns.isOn("units") and not unlocked and (preview and ns.editPlace() or select(2, IsInInstance())) ~= "arena"
    for _, key in ipairs(STEP_ASIDE) do
        local frame, shift = anchors[key], 0
        for _, unit in ipairs(out and frame and not zoned(key) and {"player", "target"} or {}) do
            local block = anchors[unit]
            local x, y, wide, high = rectOf(frame)
            local left, low, width, height = rectOf(block or frame)
            if block and x and left and x < left + width and left < x + wide
                    and y < low + height + ABOVE and low - BELOW < y + high then
                local up, down = low + height + ABOVE - y, y + high - low + BELOW
                shift = up <= down and up or -down
            end
        end
        if frame then
            frame.aside = shift
            frame.snap()
        end
    end
end

-- Only a thin outline, so the screen stays readable. The name comes with the mouse, and stays on the chosen one.
local function drawHandle(key, frame)
    local mine = zoned(key)
    local chosen, over = key == (mine and zone or selected), key == hovered
    frame.handle:SetShown(mine or unlocked and not isAway(key) or over and leadsOn(key))
    frame.handle.fill:SetAlpha(chosen and (mine and 0.08 or 0.2) or over and 0.1 or 0)
    ns.tint(frame.handle.edge, ns.COLORS[chosen and "lightblue" or over and "text" or "soft"], (chosen or over or mine) and 1 or selected and 0.25 or 0.5)
    frame.tag:SetShown(chosen or over or mine)
    ns.tint(frame.tag.fill, ns.COLORS[chosen and "blue" or "dark"])
    frame.tag:SetFrameLevel(over and 510 or 500) -- names lie over every element
end

function ns.elementFrame(key)
    return anchors[key]
end

-- Whether anything of a frame can be seen. What is secret is there.
local function isBlank(value)
    return not (issecretvalue and issecretvalue(value)) and (value == nil or value == "")
end
local function seen(frame)
    if not frame:CanBeAccessedInContext() then
        return true
    end
    if frame:GetObjectType() == "AuraContainer" or readable(frame:IsVisible()) == false or readable(frame:GetAlpha()) == 0 then
        return false
    end
    for _, region in ipairs({frame:GetRegions()}) do
        local kind = region:GetObjectType()
        if readable(region:IsVisible()) ~= false and readable(region:GetAlpha()) ~= 0 and (readable(region:GetWidth()) or 2) > 1
                and (kind == "FontString" and not isBlank(region:GetText()) or kind == "Texture" and not isBlank(region:GetTexture())) then
            return true
        end
    end
    for _, child in ipairs({frame:GetChildren()}) do
        if seen(child) then
            return true
        end
    end
    return false
end

-- With the settings open: which element the mouse is on. on: what the game says lies under the mouse, nil if nothing there wants
-- it. What the page is about already has its outline and can be pulled.
function ns.elementAt(on)
    local best, size
    for key, frame in pairs(anchors) do
        local mine = false
        local up = on
        while up and not mine do
            mine = up == frame
            up = up:GetParent()
        end
        if (mine or not on and isOver(frame)) and frame:IsVisible() and not isSwitchedOff(key) and not zoned(key) then
            local large = frame:GetWidth() * frame:GetHeight()
            if (not size or large < size) and seen(frame.body) then
                best, size = frame, large
            end
        end
    end
    return best
end

-- All of those that can be seen right now.
function ns.seenElements()
    local list = {}
    for key, frame in pairs(anchors) do
        if frame:IsVisible() and not isSwitchedOff(key) and not zoned(key) and seen(frame.body) then
            list[#list + 1] = frame
        end
    end
    return list
end

function ns.hoverElement(key)
    hovered = key
    for name, frame in pairs(anchors) do
        drawHandle(name, frame)
    end
    ns.refreshEdit()
end

-- What edit mode shows right now: [key] = name.
function ns.elements()
    local list = {}
    for key, frame in pairs(anchors) do
        if not isAway(key) then
            list[key] = frame.title
        end
    end
    return list
end

function ns.apply()
    pickedNow = nil
    for key, frame in pairs(anchors) do
        -- Frames that take clicks on players can't be touched in combat.
        if not (InCombatLockdown() and frame:IsProtected()) then
            frame.fit()
            frame:SetFrameStrata(unlocked and "HIGH" or frame.strata or "LOW")
            frame:EnableMouse(unlocked or leadsOn(key) or zoned(key))
            frame:EnableMouseWheel(unlocked)
            -- The preview shows one kind of place, and what belongs to another one is not there.
            local away = isAway(key) or preview and isElsewhere(key) and not zoned(key)
            frame.body:SetShown(not away)
            if away then
                frame:EnableMouse(false)
                frame:EnableMouseWheel(false)
            end
        end
        drawHandle(key, frame)
    end
    -- One by one: what fails in one of them must not leave the others in the preview.
    for _, step in ipairs({stepAside, ns.fitBoxes, ns.fitBacks, ns.fitSwipes, ns.fitGlass, updateGrid, updateEdge, updatePet, updateProcs, updateQueue,
            updateNames, updateHealth, ns.updateCalls or false, ns.updateArena or false, ns.updateBars or false, ns.updatePlates or false,
            ns.updateFrames, ns.updateActionBars or false, ns.updateMiddle, ns.updateChat or false, ns.updateMap or false, fitTexts,
            function() ns.fitDoors(preview == true and not unlocked) end}) do
        if step then
            xpcall(step, geterrorhandler())
        end
    end
end

function ns.isUnlocked()
    return unlocked
end

function ns.canUnlock()
    return not InCombatLockdown() and select(2, IsInInstance()) ~= "arena"
end

-- back: you ended it yourself, so the settings come back. A fight or an arena leaves them closed.
function ns.setUnlocked(value, back)
    unlocked = value and ns.canUnlock()
    if not unlocked then
        selected, hovered = nil, nil
        mover:Hide()
    elseif ns.isShowing() then
        ns.endPreview()
    end
    ns.apply()
    ns.showEditBar(unlocked, back)
end

-- Which place edit mode shows, one of ns.PLACES.
function ns.setEditPlace(place)
    db.editPlace, selected = place, nil
    ns.apply()
    ns.refreshSettings()
end

function ns.select(key)
    selected = unlocked and key or nil -- the bags can be dragged outside of edit mode too, there nothing steps back
    ns.apply()
    ns.refreshSettings()
end

function ns.selected()
    return selected
end

function ns.hovered()
    return hovered
end

function ns.nudge(right, up)
    if selected then
        local step = pixel() * (IsShiftKeyDown() and 10 or 1)
        anchors[selected].nudge(right * step, up * step)
        ns.refreshEdit()
    end
end

function ns.setPreview(value)
    preview = value
    ns.apply()
end

function ns.showZones(module, chosen)
    if shown == module and zone == chosen then
        return
    end
    local before = shown
    shown, zone = module, chosen
    ns.apply()
    for key, frame in pairs(anchors) do
        local own = ns.moduleOf[key]
        own = ns.hostOf[own] or own
        if own and before ~= module and (own == before or own == module) then
            frame.named = nil
            frame.place()
        end
    end
end

function ns.resetPlace(key)
    db.places[key] = nil
    if anchors[key] then
        anchors[key].place()
    end
end

-- Every proc a class can have, those seen so far and what you picked yourself, one entry per name with all its ids.
-- who: of another class.
function ns.seenProcs(who)
    who = who or class
    local byName, list = {}, {}
    local known = {}
    for _, spell in ipairs(ns.PROC_SPELLS[who] or {}) do
        known[spell] = who
    end
    for spell, owner in pairs(db.seen) do
        known[spell] = owner
    end
    for _, spell in ipairs(who == class and picked() or {}) do
        known[spell] = class
    end
    for _, proc in ipairs(who == class and ns.PROC_BUFFS or {}) do
        local name = C_Spell.GetSpellName(proc.buff)
        if name then
            byName[name] = {name = name, texture = C_Spell.GetSpellTexture(proc.press or proc.buff), spells = {proc.buff}, known = true}
            list[#list + 1] = byName[name]
        end
    end
    for spell, owner in pairs(known) do
        local name = owner == who and C_Spell.GetSpellName(spell)
        if name then
            if not byName[name] then
                byName[name] = {name = name, texture = C_Spell.GetSpellTexture(spell), spells = {}}
                list[#list + 1] = byName[name]
            end
            table.insert(byName[name].spells, spell)
        end
    end
    for _, proc in ipairs(list) do
        table.sort(proc.spells)
        for _, spell in ipairs(proc.spells) do
            proc.known = proc.known or who == class and ns.known(spell)
        end
    end
    table.sort(list, function(a, b)
        if (a.known or false) ~= (b.known or false) then
            return a.known
        end
        return a.name < b.name
    end)
    return list
end

local function endSetup()
    if shown then
        ns.showZones(nil)
    end
    if unlocked or preview then
        preview = false
        ns.setUnlocked(false)
        ns.endPreview()
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, spell)
    if event == "PLAYER_LOGIN" then
        if ns.waitsForFormer() then
            return
        end
        SlideUISettings = ns.openProfile(SlideUISettings or {})
        local saved = SlideUISettings
        for key, value in pairs(DEFAULTS) do
            if saved[key] == nil then
                saved[key] = ns.copy(value)
            end
        end
        ns.saved = saved
        if ns.isLeaving() then
            return
        end
        -- Once: a queue panel that was meant to be in the middle, but could not be dragged there.
        local place = saved.places.queue
        if not saved.queueCentred and place and place[1] == "TOPRIGHT"
                and math.abs(place[3] + UIParent:GetWidth() / 2 - queueFrame:GetWidth() * saved.queueScale / 2) < 30 then
            saved.places.queue = {"TOP", "TOP", 0, place[4]}
        end
        saved.queueCentred = true
        -- Once, 24 December: whoever had the suite before gets chat and map in place of the last addons.
        if saved.even and not saved.whole then
            for _, key in ipairs({"chat", "map", "join"}) do
                saved.modules[key] = true
            end
        end
        saved.whole = true
        -- Once, 24 December: and what replaces Auctionator.
        if saved.even and not saved.trades then
            saved.modules.owned, saved.modules.auction = true, true
        end
        saved.trades = true
        -- Once, 25 December: battlegrounds got a team of their own, in the size of the others there.
        if not saved.teamed then
            saved.teamed = true
            if saved.modules and saved.modules.raid == nil and saved.modules.score then
                saved.modules.raid = true
            end
            if saved.raidLong == 84 and saved.raidHigh == 36 then
                saved.raidLong, saved.raidHigh = 72, 32
            end
        end
        -- Once, 28 December: raid frames have a line for icons below the name.
        if not saved.raidLines then
            saved.raidLines = true
            if saved.raidHigh and saved.raidHigh <= 32 then
                saved.raidHigh = saved.raidHigh == 32 and 36 or 32
            end
        end
        -- The game's windows are its own again, and so is the page quests are written on.
        if saved.modules then
            saved.modules.skin = nil
        end
        if saved.questPage then
            C_CVar.SetCVar("questTextContrast", saved.questPage)
            saved.questPage = nil
        end
        -- Once, 24 December: everything steps back while nothing happens, and the chat goes sooner.
        if not saved.calmer then
            saved.calmer = true
            if saved.chatFade == 25 then
                saved.chatFade = 10
            end
        end
        -- Once, 24 December: the queue as small text under them.
        if not saved.queueMoved then
            saved.queueMoved = true
            if saved.queueSmall then
                saved.places.queue = nil
            end
        end
        -- Once, 24 December: the cast bar has a switch and a page of its own.
        if not saved.castMoved then
            saved.castMoved = true
            if saved.modules and saved.modules.castbar == nil then
                saved.modules.castbar = saved.modules.middle
            end
        end
        -- Once, 26 December: one setting for all that fades, in place of three pairs and a switch for each thing.
        if saved.restAll or saved.cityAll then
            local rest, city = saved.restAll or 0.5, saved.cityAll or 0.3
            saved.fadeWhen = rest < 1 and "rest" or city < 1 and "city" or "never"
            saved.fadeTo = rest < 1 and rest or city < 1 and city or 0.5
            for _, key in ipairs({"restAll", "cityAll", "restBars", "cityBars", "restMeter", "cityMeter", "auraDim", "linesStay", "linesBack", "level"}) do
                saved[key] = nil
            end
            for _, key in ipairs(sized) do
                saved[key .. "Dim"] = nil
            end
        end
        -- Once, 24 December: nameplates stay at their owners.
        if not saved.platesStay then
            saved.platesStay = true
            if saved.gameStackArena ~= nil then
                saved.gameStackArena, saved.gameStackWorld = false, false
            end
        end
        -- Once, 24 December: one icon at a time. Casts show on nameplates and frames anyway.
        if not saved.oneCall then
            saved.oneCall, saved.kick, saved.peel = true, false, false
        end
        -- Once, 24 December: Blitz has a queue button too.
        if not saved.soloQueues then
            saved.soloQueues, saved.joinBlitz = true, true
        end
        -- Once, 26 December: a Psyfiend is a guardian for the game. Of the others nothing shows in arenas.
        if not saved.guardians then
            saved.guardians, saved.gameGuardiansArena = true, true
        end
        -- Once, 24 December: wider plates, and buffs and debuffs stay in arenas.
        if not saved.roomy then
            saved.roomy, saved.platesLong = true, 270
        end
        -- Once, 28 December: what has a tab of its own stands in General as well, nobody missed anything there before.
        if not saved.bothChats then
            for _, key in ipairs({"chatWhispers", "chatParty", "chatRaid", "chatInstance", "chatGuild"}) do
                saved[key] = saved[key] == "own" and "both" or saved[key]
            end
        end
        saved.bothChats = true
        -- Once, 28 December: with Minimal the bars at the edge, bags and experience are faint like all the rest, no longer gone.
        if not saved.faintEdge then
            if saved.fadeWhen == "rest" and saved.fadeTo == 0.25 and saved.barKeys == "hover" and saved.fadeMultiBarRight == 0 and saved.fadeMultiBarLeft == 0 and saved.everydayCorners then
                saved.fadeMultiBarRight, saved.fadeMultiBarLeft, saved.everydayCorners = 1, 1, false
            end
            saved.faintEdge = true
        end
        -- Once, 29 December: your interrupt beside a cast is a setting now, and whoever has all alerts keeps it.
        if not saved.kickAsked then
            if not ns.forever and saved.kick and saved.peel and saved.tranq and saved.cleanse and saved.lastStand and saved.stillReady and saved.opening then
                saved.platesKick, saved.enemiesKick, saved.targetKick, saved.focusKick = true, true, true, true
            end
            saved.kickAsked = true
        end
        -- Once, 30 December: 1 stands in the upper row in Retail too, no longer in the lower one like in the game itself.
        if not saved.fromTop then
            saved.blocksDown, saved.fromTop = true, true
        end
        if type(saved.partyAttackers) == "boolean" then
            saved.partyAttackers = saved.partyAttackers and "numbers" or "none"
        end
        if saved.actionKeys == false then
            saved.barKeys = "never"
        end
        saved.actionKeys, saved.hideTimer, saved.gameQueueArena, saved.gameQueueWorld = nil, nil, nil, nil
        db = ns.openSettings(saved)
        ns.applyLook()
        ns.fitGlass()
        for _, frame in pairs(anchors) do
            frame.place()
            frame.fit()
        end
        ns.registerSettings()
        ns.resumeTesting()
        ns.startModules()
        C_Timer.After(6, ns.news.pop)
        ns.oneFont()
        for _, name in ipairs({"PLAYER_ENTERING_WORLD", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW",
                "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", "PVP_ROLE_POPUP_SHOW", "PVP_ROLE_POPUP_HIDE", "PLAYER_JOINED_PVP_MATCH", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
                "UPDATE_BATTLEFIELD_STATUS", "SPELL_UPDATE_COOLDOWN",
                "SPELL_UPDATE_USABLE", "PLAYER_TARGET_CHANGED"}) do
            self:RegisterEvent(name)
        end
        ns.every(0.25, updatePet)
        ns.every(1, updateQueue)
        ns.every(10, ns.checkTesting)
        ns.watchCost()
        ns.watchHitches()
        updateQueue()
        local health = CreateFrame("Frame")
        for _, name in ipairs({"UNIT_HEALTH", "UNIT_MAXHEALTH"}) do
            health:RegisterUnitEvent(name, "player")
        end
        health:SetScript("OnEvent", updateHealth)
        local energy = CreateFrame("Frame")
        for _, name in ipairs({"UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER"}) do
            energy:RegisterUnitEvent(name, "player")
        end
        energy:SetScript("OnEvent", function()
            if healthFrame:IsShown() then
                updateEnergy()
            end
        end)
        updateNames()
    elseif event == "PVP_ROLE_POPUP_SHOW" or event == "PVP_ROLE_POPUP_HIDE" or event == "PLAYER_JOINED_PVP_MATCH" then
        readyCheck(event, spell)
        updateQueue()
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
        glow(spell, true)
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
        glow(spell, false)
    elseif event == "PLAYER_ENTERING_WORLD" then
        petDied = false
        stepAside()
        ns.oneFont()
        if select(2, IsInInstance()) == "arena" then
            endSetup()
        elseif shown then
            ns.refreshSettings() -- in a battleground nothing of ours may stand in for the real thing
        end
        for i = #glowing, 1, -1 do
            if not C_SpellActivationOverlay.IsSpellOverlayed(glowing[i]) then
                table.remove(glowing, i)
            end
        end
        updateNames()
        updateProcs()
        updateHealth()
    elseif event == "UPDATE_BATTLEFIELD_STATUS" then
        updateQueue()
    elseif event == "SPELL_UPDATE_COOLDOWN" then
        if db.procs then
            noteCooldowns()
            if UnitAffectingCombat("player") then
                updateProcs()
            end
        end
    elseif event == "SPELL_UPDATE_USABLE" or event == "PLAYER_TARGET_CHANGED" then
        if UnitAffectingCombat("player") then
            updateProcs()
        end
    else
        if event == "PLAYER_REGEN_DISABLED" then
            endSetup()
        end
        updateNames()
        updateProcs()
        updateQueue()
    end
end)
