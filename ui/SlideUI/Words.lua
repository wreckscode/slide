-- What people write, to click: "inv" invites who wrote it, coordinates mark the spot on the map, "LF1M" starts an answer. A click does
-- the one thing its tooltip says, and nothing is sent before you press Enter. Only what people say, never what we say ourselves.
local _, ns = ...
local readable = ns.readable
local HOME = LE_PARTY_CATEGORY_HOME
local LINK = "addon:SlideUI:"
local LOOK = "|cff6fb1ff|H" .. LINK .. "%s|h[%s]|h|r" -- as web addresses are
local OTHERS = {SAY = true, YELL = true, GUILD = true, OFFICER = true, WHISPER = true, BN_WHISPER = true, CHANNEL = true, COMMUNITIES_CHANNEL = true}
-- With you already, or by you: nobody to invite or to answer.
local OURS = {PARTY = true, PARTY_LEADER = true, RAID = true, RAID_LEADER = true, RAID_WARNING = true, INSTANCE_CHAT = true,
    INSTANCE_CHAT_LEADER = true, WHISPER_INFORM = true, BN_WHISPER_INFORM = true}

-- find(part, at) says from where to where the next one is and what a click on it does. What is a link already stays as it is.
local function weave(text, find)
    local out, at = {}, 1
    while true do
        local from, to = text:find("|H.-|h.-|h", at)
        local part, start = text:sub(at, (from or 0) - 1), 1
        while true do
            local first, last, does = find(part, start)
            out[#out + 1] = part:sub(start, (first or 0) - 1)
            if not first then
                break
            end
            out[#out + 1] = LOOK:format(does, part:sub(first, last))
            start = last + 1
        end
        if not from then
            return table.concat(out)
        end
        out[#out + 1] = text:sub(from, to)
        at = to + 1
    end
end

-- Coordinates

-- Whoever writes them is mostly where you are, so it counts where you were when the line came. Caves and cities inside of a zone have
-- maps of their own, those who write mean the zone.
local been, MOST, LATE = {}, 60, 10 -- {at =, map =}, the newest last, and in how many seconds after a login the game knows it at last
local function zoneOf(map)
    local info = map and C_Map.GetMapInfo(map)
    while info and info.mapType > Enum.UIMapType.Zone and (info.parentMapID or 0) > 0 do
        info = C_Map.GetMapInfo(info.parentMapID)
    end
    return info and info.mapType == Enum.UIMapType.Zone and info.mapID or nil
end
local function noteMap()
    local map = zoneOf(C_Map.GetBestMapForUnit("player")) or 0
    local last = been[#been]
    if last and last.map == 0 and GetTime() - last.at < LATE then
        last.map = map
    elseif not last or last.map ~= map then
        been[#been + 1] = {at = GetTime(), map = map}
        if #been > MOST then
            table.remove(been, 1)
        end
    end
end
local function mapAt(when)
    if not been[1] or been[#been].map == 0 then
        noteMap()
    end
    for i = #been, 1, -1 do
        if been[i].at <= when or i == 1 then
            return been[i].map
        end
    end
end

local names -- [zone in small letters] = map
local function mapNamed(name)
    if not names then
        names = {}
        for _, info in ipairs(C_Map.GetMapChildrenInfo(C_Map.GetFallbackWorldMapID(), Enum.UIMapType.Zone, true) or {}) do
            local key = info.name:lower()
            if not names[key] or not C_Map.CanSetUserWaypointOnMap(names[key]) then
                names[key] = info.mapID
            end
        end
    end
    return names[name:lower()]
end

local function mayMark(map)
    return map and map > 0 and C_Map.CanSetUserWaypointOnMap(map)
end

local function part(text)
    local value = tonumber((text:gsub(",", ".")))
    return value and value > 0 and value <= 100 and value or nil
end

local NUMBER = "(%d+[%.,]?%d*)"
local PAIR = NUMBER .. "([%s,/]+)" .. NUMBER
local LEADS = {"at%s*$", "@%s*$", "coo?rds?:?%s*$", "loc:?%s*$"}
-- Two numbers are a place with a decimal in both, or with a comma between them: "37.4 85.1", "42, 16", "37,4/85,1". Any others only
-- behind "at" or "coords". No places: "5/5", "17:20", "10,15 g", "20, 25, 30".
local function isPlace(before, x, between, y, after)
    local comma, slash = between:find(",", 1, true), between:find("/", 1, true)
    local decimals = (x:find("%d[%.,]%d") and 1 or 0) + (y:find("%d[%.,]%d") and 1 or 0)
    if before:find("[^%s%(%[<@:=\"']$") or before:find("%d:$") or before:find("%d%s*[,/]%s*$") then
        return false
    elseif after:find("^[%w%%:/]") or after:find("^[%.,]%d") or after:find("^%s*[,/]%s*%d") or after:find("^%s*[gskGSK]%f[%W]") or after:find("^%s*gold") then
        return false
    elseif decimals == 2 or comma and (decimals == 1 or #x == 2 and #y == 2) then
        return true
    end
    for _, lead in ipairs(slash and {} or LEADS) do
        if before:lower():find(lead) then
            return true
        end
    end
    return false
end

local function findPlace(when)
    return function(text, at)
        while true do
            local way = text:find("/way%s", at)
            local from, to, x, between, y = text:find(PAIR, at)
            if way and (not from or way < from) then
                local stop, id, name
                _, stop, id, x, between, y = text:find("^/way%s+#(%d+)%s+" .. PAIR, way)
                if not stop then
                    _, stop, name, x, between, y = text:find("^/way%s+(.-)%s*" .. PAIR, way)
                end
                local map = id and tonumber(id) or name and name ~= "" and mapNamed(name) or name == "" and mapAt(when)
                from, to = way, stop
                if stop and y:find("[%.,]$") then
                    to, y = to - 1, y:sub(1, -2)
                end
                x, y = stop and part((x:gsub("[%.,]$", ""))), stop and part(y)
                if x and y and mayMark(map) then
                    return from, to, ("way:%d:%s:%s"):format(map, x, y)
                end
                at = (stop or way + 3) + 1 -- a zone nobody knows by that name: not a place here either
            elseif not from then
                return
            else
                if y:find("[%.,]$") then
                    to, y = to - 1, y:sub(1, -2)
                end
                if x:find(",$") then
                    x, between = x:sub(1, -2), "," .. between
                end
                local map = mapAt(when)
                if part(x) and part(y) and isPlace(text:sub(1, from - 1), x, between, y, text:sub(to + 1)) and mayMark(map) then
                    return from, to, ("way:%d:%s:%s"):format(map, part(x), part(y))
                end
                at = text:find("%D", from) or #text + 1 -- the second number may be the first of the next pair
            end
        end
    end
end

-- Invites

local ASKS = {inv = true, invite = true, reinv = true, reinvite = true, invme = true, invpls = true}
local function findAsk(does)
    return function(text, at)
        for from, word, stop in text:sub(at):gmatch("()(%S+)()") do
            local head = #word:match("^[%(%[\"'%+%*]*")
            local core = word:sub(head + 1):match("^%a+")
            if core and ASKS[core:lower()] and word:sub(head + #core + 1):find("^[%)%]\"'%?!%.,;:%*]*$") then
                return at + from - 1 + head, at + from + head + #core - 2, does
            end
        end
    end
end

local function mayInvite()
    return not IsInGroup(HOME) or UnitIsGroupLeader("player", HOME) or UnitIsGroupAssistant("player")
end

-- A Battle.net friend, as long as they play this game: with which character.
local function friendIn(id)
    local account = C_BattleNet.GetAccountInfoByID(tonumber(id))
    local game = account and account.gameAccountInfo
    return game and game.clientProgram == BNET_CLIENT_WOW and game.wowProjectID == WOW_PROJECT_ID and game.gameAccountID and game or nil
end

-- "LFM", "LF1M DPS", "LF tank"

local ROLES = {}
for word in ("tank tanks heal heals healer healers dps dd dds melee ranged caster casters"):gmatch("%a+") do
    ROLES[word] = true
end
local function findSearch(does)
    return function(text, at)
        while true do
            local from, to, word = text:find("%f[%w]([Ll][Ff]%d*[Mm]?)%f[%W]", at)
            if not from then
                return
            end
            local _, stop, role = text:find("^%s+%d*x?%s*(%a+)", to + 1)
            role = role and ROLES[role:lower()]
            if role or word:find("[Mm]$") then
                return from, role and stop or to, does
            end
            at = to + 1
        end
    end
end

local NAMES = {TANK = "Tank", HEALER = "Heal", DAMAGER = "DPS"}
local PURE = {MAGE = true, WARLOCK = true, ROGUE = true, HUNTER = true}
local function myRole()
    local spec = not ns.forever and C_SpecializationInfo.GetSpecialization()
    local role = spec and select(5, C_SpecializationInfo.GetSpecializationInfo(spec)) or readable(UnitGroupRolesAssigned("player"))
    if NAMES[role] then
        return NAMES[role]
    end
    local _, tank, healer, damage = GetLFGRoles() -- what you ticked in the group finder, if that is one thing
    if (tank and 1 or 0) + (healer and 1 or 0) + (damage and 1 or 0) == 1 then
        return tank and NAMES.TANK or healer and NAMES.HEALER or NAMES.DAMAGER
    end
    return PURE[ns.class] and NAMES.DAMAGER or nil
end
-- "60 Warlock, DPS, inv?", in Retail "Frost Mage, DPS, 642 ilvl, inv?".
function ns.introduce()
    local class, spec = UnitClass("player"), not ns.forever and C_SpecializationInfo.GetSpecialization()
    local parts = {(spec and select(2, C_SpecializationInfo.GetSpecializationInfo(spec)) or UnitLevel("player")) .. " " .. class}
    parts[#parts + 1] = myRole()
    if not ns.forever then
        parts[#parts + 1] = ("%d ilvl"):format(select(2, GetAverageItemLevel()))
    end
    parts[#parts + 1] = "inv?"
    return table.concat(parts, ", ")
end

-- A whole line, event: what kind of line, when: since when it stands there.
function ns.chatWords(text, event, when)
    local kind = type(event) == "string" and event:match("^CHAT_MSG_(.+)")
    if not ns.db.chatWords or not (OTHERS[kind] or OURS[kind]) then
        return text
    end
    local head, said = text:match("^(.-|H%a*player:.-|h.-|h)(.*)$")
    if not head then
        return text
    end
    said = weave(said, findPlace(when))
    local who, friend = head:match("|Hplayer:([^:|]+)"), head:match("|HBNplayer:.-:(%d+):%d+:BN_")
    if not OTHERS[kind] or who and ns.isMe(who) then
        return head .. said
    end
    if mayInvite() and (friend and friendIn(friend) or who and not readable(UnitInParty(who))) then
        said = weave(said, findAsk(friend and "friend:" .. friend or "invite:" .. who))
    end
    if who and not C_ChatInfo.InChatMessagingLockdown() then
        said = weave(said, findSearch("answer:" .. who))
    end
    return head .. said
end

local function nameOf(who)
    return ns.forever and ns.nameKey(who) or Ambiguate(who, "short")
end
local function readWay(rest)
    local map, x, y = rest:match("^(%d+):([%d%.]+):([%d%.]+)$")
    return tonumber(map), tonumber(x), tonumber(y)
end

-- The end of a line of our own, with words that lead to the nearest trainer of that kind (Way.lua). Without our chat nobody would
-- answer a click. The spaces are those at which no line breaks.
function ns.atYourTrainer(kind)
    return ns.isOn("chat") and "at\194\160" .. LOOK:format("nearest:" .. kind, "your\194\160trainer") or "at your trainer"
end

-- Both say whether the link is one of these. done: it was just clicked.
function ns.tipWord(frame, link, done)
    local what, rest = link:match("^" .. LINK .. "(%a+):(.+)$")
    if what == "nearest" then
        GameTooltip:SetOwner(frame, "ANCHOR_CURSOR_RIGHT", 14, 16)
        ns.tipWay(rest, done)
        GameTooltip:Show()
        return true
    end
    local title, does
    if what == "way" then
        local map, x, y = readWay(rest)
        local info = C_Map.GetMapInfo(map)
        title, does = ("%s, %s  %s"):format(x, y, info and info.name or ""), done and ns.signText("check", 13, true) .. " On your map" or "Click: mark it on the map"
    elseif what == "invite" or what == "friend" then
        local friend = what == "friend" and friendIn(rest)
        title, does = "Invite " .. (friend and friend.characterName or what == "invite" and nameOf(rest) or "your friend"), "Click: into your group"
    elseif what == "answer" then
        title, does = "Answer " .. nameOf(rest), "Click: writes it for you, you send it"
    else
        return false
    end
    GameTooltip:SetOwner(frame, "ANCHOR_CURSOR_RIGHT", 14, 16)
    GameTooltip:AddLine(title, 1, 1, 1)
    GameTooltip:AddLine(does, unpack(ns.COLORS[done and "text" or "soft"]))
    GameTooltip:Show()
    return true
end

function ns.clickWord(link)
    local what, rest = link:match("^" .. LINK .. "(%a+):(.+)$")
    if what == "way" or what == "nearest" then
        if what == "way" then
            local map, x, y = readWay(rest)
            C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x / 100, y / 100))
            C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        elseif not ns.startWay(rest) then
            return
        end
        PlaySound(SOUNDKIT.UI_MAP_WAYPOINT_CLICK_TO_PLACE)
        local frame = GameTooltip:IsShown() and GameTooltip:GetOwner()
        if frame then
            ns.tipWord(frame, link, true)
        end
    elseif what == "invite" then
        C_PartyInfo.InviteUnit(rest)
    elseif what == "friend" then
        local friend = friendIn(rest)
        if friend then
            C_BattleNet.InviteFriend(friend.gameAccountID)
        end
    elseif what == "answer" then
        ChatFrameUtil.SendTellWithMessage(rest, ns.introduce())
    end
end

local moved = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS"}) do
    moved:RegisterEvent(event)
end
moved:SetScript("OnEvent", noteMap)
