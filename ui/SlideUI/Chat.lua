-- The game's own chat windows with as little on the screen as possible: bare text that fades, tabs and a back only under the
-- mouse, short lines and no junk. What is drawn changes, the messages themselves stay the game's, as some are secret in
-- arenas. A secret line keeps its text and only gets our font.
local _, ns = ...
local readable = ns.readable
local FONT, SPACE, SIDE = "SlideUIChatFont", 4, 10
local BACK = 0.9 -- behind the text while the mouse is on it
local LINK = "addon:SlideUI:url:"
local windows = {} -- [chat frame] = what belongs to it
local hidden = false
local font, copyBox

local SHORT = {PARTY = "P", RAID = "R", INSTANCE_CHAT = "I", GUILD = "G", OFFICER = "O"}
local WHISPER = 30 -- seconds one stays at least
local WHISPERS = {CHAT_MSG_WHISPER = true, CHAT_MSG_WHISPER_INFORM = true, CHAT_MSG_BN_WHISPER = true, CHAT_MSG_BN_WHISPER_INFORM = true}

-- Each of these gets a tab the moment somebody writes there: {key, name, setting, kinds of messages, category of the group}
local CHANNELS = {
    {"party", "PARTY", "chatParty", {"PARTY", "PARTY_LEADER"}, LE_PARTY_CATEGORY_HOME},
    {"raid", "RAID", "chatRaid", {"RAID", "RAID_LEADER"}, LE_PARTY_CATEGORY_HOME},
    {"instance", "INSTANCE_CHAT", "chatInstance", {"INSTANCE_CHAT", "INSTANCE_CHAT_LEADER"}, LE_PARTY_CATEGORY_INSTANCE},
    {"guild", "GUILD", "chatGuild", {"GUILD", "OFFICER"}},
}
-- The keys of channels you joined yourself, such as "World", begin with this. The game's own ones, Trade for instance, stay in General.
local JOINED = "#"

local function hears(id, name)
    local heard = {GetChatWindowChannels(id)}
    for i = 1, #heard, 2 do
        if heard[i]:upper() == name:upper() then
            return true
        end
    end
    return false
end

-- Whether you gave it a window yourself. Ours stand alone and are called like the channel.
local function hasWindow(name)
    for id = 3, NUM_CHAT_WINDOWS do
        local title, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(id)
        if (shown or docked) and (docked or title ~= name) and hears(id, name) then
            return true
        end
    end
    return false
end

-- Those above, and behind them the joined ones as {key, name, setting, {}, nil, name}.
local function eachChannel()
    local all, own = {unpack(CHANNELS)}, (SlideUIProfiles.chatTabs or {})[UnitGUID("player")] or {}
    local names, heard = {}, {GetChatWindowChannels(1)}
    for key in pairs(own) do
        if key:sub(1, 1) == JOINED then
            names[#names + 1] = key:sub(2)
        end
    end
    for i = 1, #heard, 2 do -- name, number of the zone's channel or 0. Those of communities have a name of their own kind
        if heard[i + 1] == 0 and not heard[i]:find("^Community:") and not own[JOINED .. heard[i]] and not hasWindow(heard[i]) then
            names[#names + 1] = heard[i]
        end
    end
    table.sort(names)
    for _, name in ipairs(names) do
        all[#all + 1] = {JOINED .. name, name, "chatJoined", {}, nil, name}
    end
    return all
end

local function titleOf(channel)
    return channel[6] or _G[channel[2]]
end

local closed = {} -- [key] = true for a channel whose tab you closed: it is never quiet there, so it stays closed until the next login

local tabbed, showing = {}, nil -- [key] = true while its tab is there, and the chat frame of the one that is open
local MODES = {own = "popout", both = "popout_and_inline", general = "inline"} -- the game opens the tabs of whispers itself

-- The links a tooltip can show. With any other kind the game breaks off.
local TIPS = {item = true, spell = true, enchant = true, talent = true, pvptal = true, quest = true, achievement = true, currency = true, keystone = true}

local function shortChannel(target, rest)
    local short = target:match("^channel:(%d+)") or SHORT[target:upper()]
    return short and ("|Hchannel:%s|h[%s]|h"):format(target, short) .. rest or nil
end

local function linkUrl(word)
    -- "h[" is the start of a link that is there already.
    local at = not word:find("^h%[") and (word:find("https?://%w") or word:find("^[%(%[\"]*www%.%w") or word:find("^[%(%[\"]*%w[%w%-%.]*%.%a%a+/%w"))
    if not at then
        return nil
    end
    at = word:find("%w", at)
    local before, url = word:sub(1, at - 1), word:sub(at)
    local clean = url:gsub("[%.,;:!%?%)%]'\"]+$", "")
    return ("%s|cff6fb1ff|H%s%s|h[%s]|h|r%s"):format(before, LINK, clean, clean, url:sub(#clean + 1))
end

local function plain(text)
    return (text:gsub("%p", "%%%0"))
end

-- The game's sentences in the language of the game. what: "" matches them, "(.-)" also hands out what is filled in.
-- Second: which of them stands where, as other languages turn them round (%2$s before %1$s).
local function sentence(name, what)
    local text, order, count = _G[name], {}, 0
    if type(text) ~= "string" then
        return nil
    end
    for number in text:gmatch("%%(%d?)%$?[%d%.]*[sd]") do
        count = count + 1
        order[tonumber(number) or count] = count
    end
    return "^" .. plain(text):gsub("%%%%[%d%%%$]*[sd]", what), order
end
local function inOrder(short, order)
    return (short:gsub("%%(%d)", function(number) return "%" .. (order[tonumber(number)] or number) end))
end

-- "You receive loot: x" is "+ x", "Reputation with x increased by 5." is "x +5", "x whispers: hi" is "x: hi".
local gains, standings, voices, online, offline
-- The other sentences of the game that say little with many words, the longer ones first.
local SHORTER = {
    {"COMBATLOG_XPGAIN_EXHAUSTION1", "+ %2 XP  %1"}, {"COMBATLOG_XPGAIN_FIRSTPERSON", "+ %2 XP  %1"},
    {"COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED", "+ %1 XP"}, {"ERR_QUEST_REWARD_EXP_I", "+ %1 XP"}, {"ERR_ZONE_EXPLORED_XP", "%1  + %2 XP"},
    {"ERR_ZONE_EXPLORED", "%1"}, {"COMBATLOG_HONORAWARD", "+ %1 Honor"}, {"COMBATLOG_HONORGAIN", "+ %3 Honor  %1"},
    {"ERR_QUEST_REWARD_MONEY_S", "+ %1"}, {"LOOT_MONEY_SPLIT", "+ %1"}, {"LOOT_ITEM_BONUS_ROLL_SELF", "+ %1"}, {"LOOT_CURRENCY_REFUND", "+ %1 x%2"},
    {"LOOT_ITEM_REFUND", "+ %1"}, {"CURRENCY_LOST_FROM_DEATH", "- %1 x%2"}, {"ERR_SKILL_UP_SI", "%1 %2"}, {"ERR_FRIEND_OFFLINE_S", "%1 offline"},
    {"ERR_AUCTION_SOLD_S", "Sold: %1"}, {"ERR_AUCTION_WON_S", "Won: %1"}, {"ERR_AUCTION_OUTBID_S", "Outbid: %1"}, {"ERR_AUCTION_EXPIRED_S", "Not sold: %1"},
}
local function readSentences()
    gains, standings, voices = {}, {}, {}
    online = type(ERR_FRIEND_ONLINE_SS) == "string" and ERR_FRIEND_ONLINE_SS:match("|h([^|]+)$")
    offline = type(ERR_FRIEND_OFFLINE_S) == "string" and ERR_FRIEND_OFFLINE_S:match("^%%s(.+)$")
    for _, name in ipairs({"LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_CREATED_SELF", "CURRENCY_GAINED", "YOU_LOOT_MONEY"}) do
        gains[#gains + 1] = type(_G[name]) == "string" and _G[name]:match("^([^%%]+)%%s") or nil
    end
    for name, sign in pairs({FACTION_STANDING_INCREASED = "+", FACTION_STANDING_INCREASED_ACCOUNT_WIDE = "+", FACTION_STANDING_DECREASED = "-"}) do
        local pattern, order = sentence(name, "(.-)")
        if pattern then
            standings[#standings + 1] = {order[2] == 1 and pattern or pattern:gsub("%(%.%-%)(%%%.)$", "(%%d+)%1"), inOrder("%1 " .. sign .. "%2", order)}
        end
    end
    for _, short in ipairs(SHORTER) do
        local pattern, order = sentence(short[1], "(.-)")
        if pattern then
            standings[#standings + 1] = {pattern .. "$", inOrder(short[2], order)}
        end
    end
    for _, name in ipairs({"CHAT_SAY_GET", "CHAT_YELL_GET", "CHAT_WHISPER_GET", "CHAT_BN_WHISPER_GET"}) do
        voices[#voices + 1] = type(_G[name]) == "string" and _G[name]:match("^%%s(.+)$") or nil
    end
end

-- A friend of yours came or went: the name is enough, without the game's sign and the character they play.
local function shortFriend(text)
    for _, last in ipairs({online or nil, offline or nil}) do
        if text:sub(-#last) == last and text:find("|HBNplayer", 1, true) then
            return (text:gsub("^|T.-|t%s*", ""):gsub("(|HBNplayer%a*:.-|h%[.-%]).-|h", "%1|h"))
        end
    end
    return text
end

local function shortSentence(text)
    for _, head in ipairs(gains) do
        if text:sub(1, #head) == head then
            return "+ " .. text:sub(#head + 1)
        end
    end
    for _, standing in ipairs(standings) do
        local short, found = text:gsub(standing[1], standing[2])
        if found > 0 then
            return short
        end
    end
    if online and text:sub(-#online) == online then
        return text:sub(1, -#online - 1) .. " online"
    end
    for _, voice in ipairs(voices) do
        local from, to = text:find("|h" .. voice, 1, true)
        if from then
            return text:sub(1, from + 1) .. ": " .. text:sub(to + 1)
        end
    end
    return text
end

-- Names stand out from what is said. Some class colours are too dark for text, those are lifted until they can be read.
local BRIGHT = 0.55
local FRIEND_NAME = {0.51, 0.773, 1} -- the game's own colour for Battle.net
local function nameColor(r, g, b)
    local light = 0.3 * r + 0.59 * g + 0.11 * b
    local lift = light < BRIGHT and (BRIGHT - light) / (1 - light) or 0
    local function part(value)
        return (value + (1 - value) * lift) * 255 + 0.5
    end
    return ("|cff%02x%02x%02x"):format(part(r), part(g), part(b))
end

local function playerName(link, name)
    return link .. name:gsub("|cff(%x%x)(%x%x)(%x%x)", function(r, g, b)
        return nameColor(tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255)
    end) .. "|h"
end

-- Real names are hidden from us as |Kq1|k, in the link as well.
local function friendName(link, name, rest)
    return ("%s%s %s%s|r%s"):format(link, ns.signText("bnet", ns.db.chatSize + 1), nameColor(unpack(FRIEND_NAME)), name, rest)
end

-- mine: a line of yours in the tab of one person, whose name is on the tab already.
function ns.chatText(text, mine, event, when)
    if not gains then
        readSentences()
    end
    text = shortFriend(text)
    text = text:gsub("|Hchannel:([^|]-)|h%[[^%]]*%]|h(%s?)", shortChannel)
    if mine then
        text = text:gsub("^.-|H%a*player%a*:.-|h.-|h", nameColor(C_ClassColor.GetClassColor(ns.class):GetRGB()) .. "You|r", 1)
    end
    text = text:gsub("(|HBNplayer%a*:.-|h)%[(.-)%](.-|h)", friendName)
    text = text:gsub("(|H%a*player:[^|]*|h)%[(.-)%]|h", playerName)
    return (ns.chatWords(shortSentence(text), event, when):gsub("[^%s|]+", linkUrl))
end

-- What nobody needs to read. Each kind has its switch.
local REMINDERS = {"ONLINE_SAFETY_NOTICE", "GUILD_MOTD_TEMPLATE", "GREAT_VAULT_REWARDS_WAITING", "ERR_ENDEAVOR_REWARD_AVAILABLE", "MARKED_AFK",
    "MARKED_AFK_MESSAGE", "CLEARED_AFK", "MARKED_DND", "CLEARED_DND", "ERR_BG_PLAYER_JOINED_SS", "ERR_BG_PLAYER_LEFT_S", "ERR_INSTANCE_GROUP_ADDED_S",
    "ERR_QUEST_ACCEPTED_S", "ERR_LEARN_ABILITY_S", "ERR_LEARN_SPELL_S", "ERR_LEARN_PASSIVE_S", "ERR_SPELL_UNLEARNED_S", "ERR_PET_LEARN_ABILITY_S",
    "ERR_PET_LEARN_SPELL_S", "ERR_PET_SPELL_UNLEARNED_S", "DRUNK_MESSAGE_OTHER1", "DRUNK_MESSAGE_OTHER2", "DRUNK_MESSAGE_OTHER3", "DRUNK_MESSAGE_OTHER4",
    "ERR_INSTANCE_GROUP_REMOVED_S", "ERR_INSTANCE_GROUP_JOINED_WITH_PARTY", "ERR_INSTANCE_GROUP_JOINED_WITH_RAID", "ERR_CROSS_FACTION_GROUP_JOINED",
    "ERR_LEGACY_RAID_DIFFICULTY_CHANGED_S", "ERR_RAID_DIFFICULTY_CHANGED_S", "ERR_DUNGEON_DIFFICULTY_CHANGED_S", "ERR_PLAYER_DIFFICULTY_CHANGED_S",
    "ERR_SET_LOOT_PERSONAL", "ERR_SET_LOOT_GROUP", "ERR_SET_LOOT_NBG", "ERR_SET_LOOT_MASTER", "ERR_SET_LOOT_ROUNDROBIN", "ERR_SET_LOOT_FREEFORALL",
    "ERR_SET_LOOT_THRESHOLD_S", "ERR_PLAYER_JOINED_BATTLE_D", "ERR_PLAYER_LEFT_BATTLE_D", "ERR_PLAYERS_JOINED_BATTLE_D", "ERR_PLAYERS_LEFT_BATTLE_D",
    "ERR_PLAYERLIST_JOINED_BATTLE", "ERR_PLAYERLIST_LEFT_BATTLE", "ERR_EXHAUSTION_RESTED", "ERR_EXHAUSTION_WELLRESTED", "ERR_EXHAUSTION_NORMAL"}
local MINE = {"LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_CREATED_SELF", "LOOT_ITEM_BONUS_ROLL_SELF"}
local THEIRS = {"LOOT_ITEM", "LOOT_ITEM_PUSHED", "LOOT_ITEM_BONUS_ROLL"}
local REPEAT = 300 -- seconds in which the same words of the same person don't show again
local patterns = {}

local function isOneOf(text, names)
    for _, name in ipairs(names) do
        if patterns[name] == nil then
            patterns[name] = sentence(name, ".-") or false
        end
        if patterns[name] and text:find(patterns[name]) then
            return true
        end
    end
    return false
end
function ns.isOwnLoot(text)
    return isOneOf(text, MINE)
end

local said, swept = {}, 0 -- [who and what] = {line, time}
local function isRepeat(text, who, line)
    local now, key = GetTime(), who .. "\n" .. text
    if now - swept > REPEAT then
        swept = now
        for old, before in pairs(said) do
            if now - before.time > REPEAT then
                said[old] = nil
            end
        end
    end
    local before = said[key]
    if before and before.line ~= line and now - before.time < REPEAT then
        return true
    end
    -- Every window asks about the same line.
    said[key] = before and before.line == line and before or {line = line, time = now}
    return false
end

local JUNK = {
    CHAT_MSG_SYSTEM = function(text) return ns.db.chatReminders and isOneOf(text, REMINDERS) end,
    CHAT_MSG_CHANNEL_NOTICE = function() return ns.db.chatReminders end,
    CHAT_MSG_LOOT = function(text) return ns.db.chatReminders and not isOneOf(text, MINE) and isOneOf(text, THEIRS) end,
    CHAT_MSG_ACHIEVEMENT = function(_, who) return ns.db.chatReminders and not ns.isMe(who) end,
    CHAT_MSG_MONSTER_SAY = function() return ns.db.chatReminders end,
    CHAT_MSG_MONSTER_YELL = function() return ns.db.chatReminders end,
    CHAT_MSG_CHANNEL = function(text, who, line) return ns.db.chatReminders and isRepeat(text, who, line) end,
    CHAT_MSG_YELL = function(text, who, line) return ns.db.chatReminders and isRepeat(text, who, line) end,
    -- Who comes and goes is for General, not for what you two talk about.
    CHAT_MSG_BN_INLINE_TOAST_ALERT = function(what, _, _, frame) return ns.db.chatReminders and frame.isTemporary and (what == "FRIEND_ONLINE" or what == "FRIEND_OFFLINE") end,
}

-- The game only asks about lines that aren't secret.
local function isJunk(frame, event, text, who, _, _, _, _, _, _, _, _, line)
    return JUNK[event](text, who, line, frame) == true
end

-- In arenas those lines are secret and pass every filter, so the windows don't listen to the kinds at all: who joins and
-- leaves, the countdown, who is ready, pings, what the NPCs say. What people say comes by other ways.
local MATCH = {"CHAT_MSG_SYSTEM", "CHAT_MSG_BG_SYSTEM_NEUTRAL", "CHAT_MSG_PING", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL"}
local function hushMatch()
    local hush = ns.db.chatReminders and select(2, IsInInstance()) == "arena"
    for frame, window in pairs(windows) do
        window.hushed = window.hushed or {}
        for _, event in ipairs(window.log and {} or MATCH) do
            if hush and frame:IsEventRegistered(event) then
                frame:UnregisterEvent(event)
                window.hushed[event] = true
            elseif not hush and window.hushed[event] then
                frame:RegisterEvent(event)
                window.hushed[event] = nil
            end
        end
    end
end

-- The game logs into its voice chat by itself and complains when that fails, in the chat and in red on the screen.
local function hushVoice()
    if ChannelFrame then
        ChannelFrame[ns.db.chatReminders and "UnregisterEvent" or "RegisterEvent"](ChannelFrame, "VOICE_CHAT_ERROR")
    end
end

-- Some are written straight into the window, past every filter.
local function sweep()
    hushVoice()
    local voice = VOICE_CHAT_ERROR_CODE_FORMATTER:match("^[^%%]+")
    for frame, window in pairs(windows) do
        if not window.log and ns.db.chatReminders then
            frame:RemoveMessagesByPredicate(function(message)
                local text = readable(message)
                return type(text) == "string" and (voice and text:find(voice, 1, true) or isOneOf(text, {"ONLINE_SAFETY_NOTICE", "GUILD_MOTD_TEMPLATE"})) and true or false
            end)
        end
    end
end

-- Few and calm colours instead of the game's many. What is news about you is quiet, what people say is not.
local QUIET = {0.64, 0.663, 0.71}
local CALM = {SAY = {0.925, 0.933, 0.949}, YELL = {1, 0.627, 0.302}, EMOTE = {0.8, 0.76, 0.7}, TEXT_EMOTE = {0.8, 0.76, 0.7}, PARTY = {0.56, 0.76, 1},
    PARTY_LEADER = {0.56, 0.76, 1}, INSTANCE_CHAT = {1, 0.75, 0.53}, INSTANCE_CHAT_LEADER = {1, 0.75, 0.53}, RAID = {1, 0.75, 0.53}, RAID_LEADER = {1, 0.75, 0.53},
    GUILD = {0.62, 0.85, 0.66}, OFFICER = {0.62, 0.85, 0.66}, WHISPER = {1, 0.812, 0.2}, WHISPER_INFORM = {0.85, 0.72, 0.35},
    BN_WHISPER = {1, 0.812, 0.2}, BN_WHISPER_INFORM = {0.85, 0.72, 0.35}, CHANNEL = {0.78, 0.8, 0.84}, MONSTER_SAY = QUIET, MONSTER_YELL = QUIET,
    MONSTER_EMOTE = QUIET, RAID_WARNING = {1, 0.812, 0.2}}

-- In the tab of one person everything is a whisper, so there it needs no colour. What you wrote is quieter.
local MINE_QUIET = {0.74, 0.76, 0.8}

-- A line of an unknown kind keeps its colour as a mere hint.
local function colorOf(info, single)
    local event = info.extraData and readable(info.extraData[4])
    local kind = type(event) == "string" and event:match("^CHAT_MSG_(.+)")
    if single and WHISPERS[event] then
        return unpack(kind:find("INFORM") and MINE_QUIET or CALM.SAY)
    elseif kind then
        return unpack(CALM[kind] or QUIET)
    end
    local r, g, b = readable(info.r), readable(info.g), readable(info.b)
    if r and g and b then
        return 0.3 * r + 0.52, 0.3 * g + 0.53, 0.3 * b + 0.56
    elseif type(info.r) == "nil" then
        return unpack(QUIET)
    end
    return info.r, info.g, info.b
end

local CLOCKS = {short = "%H:%M", long = "%H:%M:%S"}
local function clockOf(info)
    return date(CLOCKS[ns.db.chatClock] or CLOCKS.short, time() - math.floor(GetTime() - info.timestamp))
end
local CLOCK = "|cff8f949f%s|r   " -- in front of each line, quieter than all that is said

-- Every line goes by its own age, so a busy channel doesn't keep all the others. Whispers have a time of their own.
local FADING = 1.5 -- seconds from there to gone
local moving, quick = false, false -- something in the chat is on its way, and something comes: that has to be smooth
local due = math.huge -- when the next line starts to go
local function fadeLines(frame, window)
    local now = GetTime()
    for i, line in ipairs(frame.visibleLines) do
        local info = line.messageInfo
        if info then
            local event = info.extraData and readable(info.extraData[4])
            local stay = event ~= nil and WHISPERS[event] and math.max(WHISPER, ns.db.chatFade) or ns.db.chatFade
            local own = math.min(1, math.max(0, 1 - (now - math.max(info.timestamp + stay, window.awake)) / FADING))
            local alpha = window.cut[line] and 0 or not ns.db.chatFades and 1 or math.max(own, window.open)
            moving = moving or alpha > 0 and alpha < 1
            if own == 1 then
                due = math.min(due, math.max(info.timestamp + stay, window.awake))
            end
            line:SetAlpha(alpha)
            if window.bands[i] then
                window.bands[i]:SetAlpha(alpha)
            end
        end
    end
end

-- Runs after the game has drawn its lines, which starts them over each time. The newest is line 1, at the bottom.
local function drawLines(frame)
    local window = windows[frame]
    for i, line in ipairs(frame.visibleLines) do
        local info = line.messageInfo
        local band = window.bands[i]
        if info and not band then
            band = ns.block(window.marks, "text", "BACKGROUND")
            band:SetPoint("TOPLEFT", line, "TOPLEFT", -6, 0)
            band:SetPoint("BOTTOMLEFT", line, "BOTTOMLEFT", -6, 0)
            band:SetWidth(3)
            window.bands[i] = band
        end
        if info then
            line:SetFontObject(font)
            line:SetIndentedWordWrap(true) -- so it is seen where the next one begins
            line:SetTextColor(colorOf(info, frame.isTemporary))
            local event = info.extraData and readable(info.extraData[4])
            local text = readable(info.message)
            if type(text) == "string" then
                text = ns.chatText(text, frame.isTemporary and WHISPERS[event] and event:find("INFORM") ~= nil, event, info.timestamp)
                if window.channel and window.channel:sub(1, 1) == JOINED then -- its name is on the tab
                    text = text:gsub("|Hchannel:[^|]*|h%[[^%]]*%]|h%s?", "", 1)
                end
                line:SetText((ns.db.chatClock ~= "off" and CLOCK:format(clockOf(info)) or "") .. text)
            end
            band:SetShown(event ~= nil and WHISPERS[event] == true and not frame.isTemporary) -- in a tab of its own all are
            band:SetColorTexture(unpack(ns.COLORS.gold))
        elseif band then
            band:Hide()
        end
    end
    -- No half lines under the tabs. Where a line sits is secret if its text is.
    local top = readable(frame:GetTop())
    for _, line in ipairs(frame.visibleLines) do
        local high = line.messageInfo and readable(line:GetTop())
        window.cut[line] = high ~= nil and top ~= nil and high > top + 1
    end
    fadeLines(frame, window)
end

-- A row of drawn keys and what they do, from the left. Returns where the next may begin.
local function newKeys(parent, x, names, does)
    for _, name in ipairs(names) do
        local key = ns.box(CreateFrame("Frame", nil, parent), "dark")
        local label = ns.text(key, 12, "text")
        label:SetPoint("CENTER")
        label:SetText(name)
        key:SetSize(math.max(24, math.ceil(label:GetStringWidth()) + 14), 24)
        key:SetPoint("LEFT", x, 0)
        x = x + key:GetWidth() + 4
    end
    local word = ns.text(parent, 13, "soft")
    word:SetPoint("LEFT", x + 3, 0)
    word:SetText(does)
    return x + 3 + word:GetStringWidth() + 22
end

-- Whether something is marked: putting in nothing takes that away, so the text gets shorter.
local function isMarked(edit)
    local text = edit:GetText()
    edit:Insert("")
    local marked = edit:GetText() ~= text
    if marked then
        edit:SetText(text)
    end
    return marked
end

local function newCopyBox()
    local box = ns.box(CreateFrame("Frame", "SlideUICopy", UIParent), "panel") -- to be read, so not see-through
    box:SetPoint("CENTER")
    box:SetFrameStrata("FULLSCREEN_DIALOG") -- over the settings, which open it too
    box:EnableMouse(true)
    table.insert(UISpecialFrames, "SlideUICopy")
    box:SetScript("OnShow", ns.freeMiddle)
    local function newHint(does)
        local keys = CreateFrame("Frame", nil, box)
        keys:SetSize(300, 24)
        keys:SetPoint("TOPLEFT", 14, -8)
        newKeys(keys, newKeys(keys, 0, {"Ctrl", "C"}, does), {"Esc"}, "Close")
        return keys
    end
    local plain, web = newHint("Copy"), newHint("Copy, then paste it into your browser")
    local done = CreateFrame("Frame", nil, box)
    done:SetAllPoints(plain)
    done:Hide()
    local tick = ns.sign(done, "check", 22, "lightblue")
    tick:SetPoint("LEFT")
    local copied = ns.text(done, 15, "text")
    copied:SetPoint("LEFT", tick, "RIGHT", 6, 0)
    copied:SetText("Copied")
    -- Copied is copied: it says so for a moment and goes.
    local leave = box:CreateAnimationGroup()
    local fade = leave:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0)
    fade:SetStartDelay(0.6)
    fade:SetDuration(0.2)
    leave:SetToFinalAlpha(true) -- else it lights up once more before it is hidden
    leave:SetScript("OnFinished", function() box:Hide() end)
    box:HookScript("OnShow", function()
        leave:Stop()
        box:SetAlpha(1)
        plain:SetShown(not box.web)
        web:SetShown(box.web)
        done:Hide()
    end)
    ns.closeSign(ns.kit.button(box, "", 24, 24, function() box:Hide() end)):SetPoint("TOPRIGHT", -10, -8)
    local scroll = CreateFrame("ScrollFrame", nil, box)
    scroll:SetPoint("TOPLEFT", 14, -42)
    scroll:SetPoint("BOTTOMRIGHT", -14, 12)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFont(ns.FONT, 13, "")
    edit:SetTextColor(unpack(ns.COLORS.text))
    edit:SetSize(572, 20)
    edit:SetScript("OnEscapePressed", function() box:Hide() end)
    edit:SetScript("OnKeyDown", function(_, key)
        if key ~= "C" or not IsControlKeyDown() then
            return
        end
        C_Timer.After(0, function() -- the game has copied by then
            if box:IsShown() and (box.whole or isMarked(edit)) then
                plain:Hide()
                web:Hide()
                done:Show()
                leave:Stop()
                leave:Play()
            end
        end)
    end)
    edit:SetScript("OnMouseDown", function() box.whole = false end) -- a click takes the mark away
    scroll:SetScrollChild(edit)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        scroll:SetVerticalScroll(math.max(0, math.min(scroll:GetVerticalScrollRange(), scroll:GetVerticalScroll() - delta * 60)))
    end)
    box.edit, box.scroll = edit, scroll
    ns.appear(box)
    return box
end

-- All of it is marked, so one press is enough. Who wants less marks it with the mouse.
local function copy(text, height)
    copyBox = copyBox or newCopyBox()
    copyBox:SetSize(600, height)
    copyBox.edit:SetText(text)
    copyBox.whole = true
    copyBox.web = text:find("^https://") ~= nil
    copyBox:Hide() -- it may still be on its way out
    copyBox:Show()
    copyBox.edit:SetFocus()
    copyBox.edit:SetCursorPosition(#text)
    copyBox.edit:HighlightText()
end

ns.copyText = copy

local function copyWindow(frame)
    local lines = {}
    frame:ForEachMessage(function(info)
        local text = readable(info.message)
        if type(text) == "string" then
            table.insert(lines, 1, clockOf(info) .. " " .. C_StringUtil.StripHyperlinks(text, false, true))
        end
    end)
    copy(table.concat(lines, "\n"), 420)
end

local function isTyping(frame)
    return readable(frame.editBox:HasFocus()) == true
end

local function clear(...)
    for i = 1, select("#", ...) do
        local texture = select(i, ...)
        if texture then
            texture:SetTexture(nil)
        end
    end
end

local FRIEND = 18 -- the sign of a Battle.net friend
local WIDEST, LONGEST = 110, 160 -- a tab whose name is secret, and the longest of one
local TAB_GAP, TAB_NEAR, TAB_HIGH, TAB_ROW = 22, 14, 14, 28 -- the name has half the gap on each side, less with many tabs
local ABOVE = 6 -- from the text to the row of tabs
local DOTS = 18 -- how wide the three dots are
local STROKE, PULL = 22, 0.25 -- how high the blue behind the front one is, and how long it takes to come
local TUCKED, MOST_TUCKED, MARGIN = 150, 280, 12 -- how wide the box is for what has no room, and the air beside its names
local placeTabs, placeFriends
-- Pulled across like the brush from left to right when a tab comes to the front.
local function showStroke(window, front)
    if window.front == front then
        return
    end
    window.front, window.pulled = front, front and 0 or nil
    window.used = GetTime()
    window.stroke:SetShown(front)
    window.plate:SetScript("OnUpdate", front and function(plate, passed)
        window.pulled = math.min(window.pulled + passed / PULL, 1)
        window.stroke.pull(1 - (1 - window.pulled) ^ 3)
        if window.pulled == 1 then
            plate:SetScript("OnUpdate", nil)
        end
    end or nil)
end
-- Something new behind it: the same brush in gold, which swells and fades like the game's own light there.
local function newCall(parent)
    local call = ns.stroke(parent, 1, STROKE, ns.COLORS.gold)
    call:SetAlpha(0.7)
    call:Hide()
    local pulse = call:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(0.7)
    fade:SetToAlpha(0.12)
    fade:SetDuration(0.75)
    fade:SetSmoothing("IN_OUT")
    function call.say(on)
        call:SetShown(on)
        if on and not pulse:IsPlaying() then -- the game stops it with whatever hides the tab
            pulse:Play()
        end
    end
    return call
end
-- What is on a tab. With little room a person has only the first name there: "Hakke" for "Hakke Atshi" or "Hakke-Everlook".
local function showName(window)
    local name = window.log and "Log" or window.tab.Text:GetText()
    local whole = window.short and readable(name)
    if whole and window.person and not whole:find("|", 1, true) then
        name = whole:match("^[^%s%-]+") or name
    end
    window.name:SetText(name)
end

local function dressTab(window, tab)
    clear(tab.Left, tab.Middle, tab.Right, tab.ActiveLeft, tab.ActiveMiddle, tab.ActiveRight, tab.HighlightLeft,
        tab.HighlightMiddle, tab.HighlightRight, tab.glow)
    local flash = _G[tab:GetName() .. "Flash"]
    if flash then
        clear(flash:GetRegions())
    end
    window.tab = tab
    tab:SetScript("OnEnter", nil) -- only says that it is a tab
    -- The game fades the tab with all that is in it, down to a fifth, so the name we show is not in it.
    tab.Text:SetAlpha(0)
    if tab.conversationIcon then
        tab.conversationIcon:SetAlpha(0)
    end
    local head = CreateFrame("Frame", nil, tab:GetParent())
    head:SetAllPoints(tab)
    head:SetFrameStrata("MEDIUM")
    window.head = head
    -- Only the name, in the bar on top of the sheet. The one in front lies on the stroke, as in the settings.
    window.plate = CreateFrame("Frame", nil, head)
    window.plate:SetFrameLevel(head:GetFrameLevel())
    window.plate:SetHeight(TAB_ROW)
    window.name = ns.text(window.plate, 13, "text", "OUTLINE")
    window.name:SetHeight(TAB_HIGH)
    window.name:SetJustifyH("LEFT")
    window.name:SetPoint("LEFT", TAB_GAP / 2, 0)
    showName(window)
    window.call = newCall(window.plate) -- unread, until the tab is clicked
    window.friend = ns.picture(window.plate, "bnet", FRIEND)
    window.friend:SetPoint("RIGHT", window.name, "LEFT", -1, 0)
    window.friend:Hide()
    window.stroke = ns.stroke(window.plate, 1, STROKE)
    window.stroke:Hide()
    window.light = ns.block(window.plate, "text", "BACKGROUND") -- in the box, under the mouse
    window.light:SetPoint("TOPLEFT", 4, -2)
    window.light:SetPoint("BOTTOMRIGHT", -4, 2)
    window.light:SetAlpha(0.12)
    window.light:Hide()
    window.used = GetTime()
end

-- The sheet with the tabs on top. A window that was pulled out has a bar of its own, and the game puts its tab a little lower.
local function fitBar(window, low)
    if window.low == low then
        return
    end
    window.low = low
    window.panel:SetPoint("TOPLEFT", -SIDE, ABOVE + TAB_ROW)
    window.plate:SetPoint("BOTTOMLEFT", 0, low)
    window.plate:SetPoint("BOTTOMRIGHT", 0, low)
end

-- Whether what is new there may call.
local function isLoud(window)
    return not window.channel or window.channel:sub(1, 1) ~= JOINED or window.named == true
end
local function setNews(window, count)
    local before = window.news
    window.news = count
    window.named = count > 0 and window.named or nil
    window.used = count > before and isLoud(window) and GetTime() or window.used
    window.call.say(count > 0 and isLoud(window))
    if window.tucked and count > before then
        placeTabs(GENERAL_CHAT_DOCK)
    end
end

-- The game forgets what was typed with every reload. Kept are commands of addons and /reload: chat is nobody's business on the
-- disk, and the game refuses its own protected commands once an addon has had them in its hands.
local KEEP = 20
local ours = {["/reload"] = true}
local function isOurs(command)
    if ours[command] == nil then
        ours[command] = false
        for name, value in pairs(_G) do
            if type(name) == "string" and name:find("^SLASH_") and type(value) == "string" and value:lower() == command and not issecurevariable(name) then
                ours[command] = true
                break
            end
        end
    end
    return ours[command]
end

-- The game's own protected commands can't come back through an addon: it would refuse them.
local barred
local function isBarred(command)
    if not barred then
        barred = {}
        for _, name in ipairs({"LOGOUT", "QUIT", "TARGET_MARKER"}) do
            local i = 1
            while _G["SLASH_" .. name .. i] do
                barred[_G["SLASH_" .. name .. i]:lower()] = true
                i = i + 1
            end
        end
    end
    return barred[command] or IsSecureCmd(command)
end

local function put(list, text)
    for i = #list, 1, -1 do
        if list[i] == text then
            table.remove(list, i)
        end
    end
    list[#list + 1] = text
    if #list > KEEP then
        table.remove(list, 1)
    end
end

local typed = {} -- oldest first
local sent = function() end
local function remember(_, text)
    sent()
    text = readable(text)
    if type(text) ~= "string" then
        return
    end
    local command = text:match("^/%S+")
    command = command and command:lower()
    if command and isBarred(command) then
        return
    end
    put(typed, text)
    if command and isOurs(command) then
        put(SlideUIProfiles.typed, text)
    end
end

-- While chat is locked in a match, only commands of addons can be sent this way.
local function canReturn(text)
    local command = text:match("^/%S+")
    return not C_ChatInfo.InChatMessagingLockdown() or command ~= nil and isOurs(command:lower())
end

-- at: which line stands there, one beyond the last is what you were typing yourself.
local function recall(edit)
    SlideUIProfiles.typed = SlideUIProfiles.typed or {}
    for _, text in ipairs(SlideUIProfiles.typed) do
        put(typed, text)
        edit:AddHistoryLine(text)
    end
    local at, draft
    hooksecurefunc(edit, "AddHistoryLine", remember)
    edit:SetAltArrowKeyMode(false)
    edit:HookScript("OnKeyDown", function(_, key)
        local way = key == "UP" and -1 or key == "DOWN" and 1
        if not way or AutoCompleteBox:IsShown() then
            return
        end
        at = at or #typed + 1
        local goal = at + way
        while typed[goal] and not canReturn(typed[goal]) do
            goal = goal + way
        end
        if goal < 1 or goal > #typed + 1 then
            return
        end
        if at > #typed then
            draft = readable(edit:GetText()) or ""
        end
        at = goal
        local text = typed[at] or draft or ""
        edit:SetText(text)
        edit:SetCursorPosition(#text)
    end)
    local function forget()
        at, draft = nil, nil
    end
    edit:HookScript("OnEditFocusLost", forget)
    edit:HookScript("OnHide", forget)
    hooksecurefunc(edit, "AddHistoryLine", forget)
end

-- Right below the sheet and as wide, its text in line with the messages (the game puts it 15 in).
local function dressEdit(edit, panel)
    local name = edit:GetName()
    clear(_G[name .. "Left"], _G[name .. "Mid"], _G[name .. "Right"], edit.focusLeft, edit.focusMid, edit.focusRight)
    local flat = CreateFrame("Frame", nil, edit)
    flat:SetPoint("TOPLEFT", panel, "BOTTOMLEFT")
    flat:SetPoint("TOPRIGHT", panel, "BOTTOMRIGHT")
    flat:SetHeight(28)
    flat:SetFrameLevel(math.max(edit:GetFrameLevel() - 1, 0))
    ns.block(flat, "raised", "BACKGROUND"):SetAllPoints()
    edit:ClearAllPoints()
    edit:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", SIDE - 15, 2)
    edit:SetPoint("TOPRIGHT", panel, "BOTTOMRIGHT", 0, 2)
    flat:Hide()
    edit:HookScript("OnEditFocusGained", function() flat:Show() end)
    edit:HookScript("OnEditFocusLost", function() flat:Hide() end)
end

local function isFriend(frame)
    return frame.isTemporary and readable(frame.chatType) == "BN_WHISPER"
end

-- The channel a window belongs to. Not before the game has built it: until then it is docked or not there.
local function channelOf(frame)
    local window = windows[frame]
    return window and window.channel and frame:IsShown() and not frame.isDocked and window.channel or nil
end

local function isFront(frame)
    if channelOf(frame) then
        return showing == frame
    end
    return frame:IsVisible() == true and not (showing and frame.isDocked)
end

-- Those windows are always there and listening, out of sight. The open one lies on top of General, its tab after the game's own.
local AWAY = -3000
local function placeChannels()
    for _, channel in ipairs(eachChannel()) do
        for frame, window in pairs(windows) do
            if channelOf(frame) == channel[1] then
                local tab = window.tab
                frame:SetClampedToScreen(false)
                frame:SetFrameLevel(20)
                frame:ClearAllPoints()
                if showing == frame then
                    frame:SetAllPoints(ChatFrame1)
                else
                    frame:SetSize(ChatFrame1:GetSize())
                    frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", AWAY, 0)
                end
                if not tabbed[channel[1]] then
                    tab:ClearAllPoints()
                    tab:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", AWAY, 0)
                end
            end
        end
    end
end

local function showChannel(frame)
    if showing ~= frame then
        showing = frame
        placeChannels()
        ns.hideChat(hidden)
    end
end

local function closeChannel(frame)
    local key = windows[frame].channel
    tabbed[key], closed[key] = nil, key:sub(1, 1) == JOINED or nil
    setNews(windows[frame], 0)
    if showing == frame then
        showing = nil
    end
    placeTabs(GENERAL_CHAT_DOCK)
    ns.hideChat(hidden)
end

-- Left opens it, any other button closes it until somebody writes again.
local function dressChannel(frame, tab)
    tab:RegisterForClicks("LeftButtonUp")
    tab:RegisterForDrag()
    tab:SetScript("OnDoubleClick", nil)
    tab:HookScript("OnClick", function()
        if channelOf(frame) then
            showChannel(frame)
        end
    end)
    tab:HookScript("OnMouseUp", function(_, button)
        if button ~= "LeftButton" and channelOf(frame) then
            closeChannel(frame)
        end
    end)
end

local function adoptChannels()
    for key, id in pairs((SlideUIProfiles.chatTabs or {})[UnitGUID("player")] or {}) do
        local frame = _G["ChatFrame" .. id]
        local window = windows[frame]
        if window and not window.channel then
            dressChannel(frame, window.tab)
        end
        if window then
            window.channel = key
        end
    end
    placeTabs(GENERAL_CHAT_DOCK)
end

local attic
-- How wide a tab would like to be. The name of a whisper can be secret.
local function wishOf(window, sign, gap)
    showName(window)
    window.name:SetWidth(0)
    local width = readable(window.name:GetStringWidth())
    return (width and math.ceil(width) + gap + sign or WIDEST), width == nil
end

-- What has no room in the bar waits behind three dots, in a box above them for as long as the mouse is there, as at the minimap. The
-- tabs in it are the real ones, so a click there is the game's too.
local more
local function newMore()
    more = CreateFrame("Button", nil, UIParent)
    more:SetFrameStrata("MEDIUM")
    more:SetSize(DOTS + TAB_NEAR, TAB_ROW)
    more.art = CreateFrame("Frame", nil, more)
    more.art:SetSize(DOTS, DOTS)
    more.art:SetPoint("LEFT", TAB_NEAR / 2, 0)
    more.sign = ns.sign(more.art, "more", 22)
    more.sign:SetPoint("CENTER")
    more.call = newCall(more)
    more.call.widen(DOTS + TAB_NEAR - 2)
    more.call.pull(1)
    more.call:SetPoint("LEFT", 1, 0)
    more.box = ns.box(CreateFrame("Frame", nil, UIParent), "panel")
    more.box:SetFrameStrata("HIGH")
    more.box:SetPoint("BOTTOMLEFT", more, "TOPLEFT", 0, 2)
    more.box:SetClampedToScreen(true)
    more.box:EnableMouse(true)
    more.box:Hide()
    more:SetScript("OnEnter", function() more.box:Show() end)
    more:SetScript("OnClick", function() more.box:Show() end)
    more:Hide()
    local gone = 0
    ns.every(0.1, function()
        local on = not hidden and more:IsVisible() and readable(more:IsMouseOver()) == true
        if on then
            more.box:Show()
        end
        gone = (on or readable(more.box:IsMouseOver(4, -4, -4, 4)) == true or Menu.GetManager():GetOpenMenu()) and 0 or gone + 1
        if gone >= 3 or not more:IsShown() then
            more.box:Hide()
        end
    end)
end

-- All tabs in one bar on top of the sheet, each as wide as its name. With too little room they move together first, then the names
-- get short, then only those stay that were used last: General and the open one always, the combat log goes first. The bar ends
-- before the button for your friends.
local TIGHT = {{TAB_GAP, false}, {TAB_NEAR, false}, {TAB_NEAR, true}}
local friends
local function rankOf(window, frame, dock)
    return frame == (dock.primary or ChatFrame1) and math.huge or isFront(frame) and 1e12 or window.log and -1 or window.used
end
local function seat(one, parent, gap, x, y, width)
    local window, name = one.window, one.window.name
    local tab, tucked = window.tab, parent == more.box
    window.tucked = tucked
    tab:SetParent(parent) -- the game keeps most of them in a frame that cuts off
    tab:ClearAllPoints()
    tab:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", x, y)
    tab:SetSize(width, TAB_ROW)
    name:ClearAllPoints()
    name:SetPoint("LEFT", gap / 2 + one.sign, 0)
    if one.cut then
        name:SetWidth(width - gap - one.sign)
    end
    window.call.widen(tucked and width - 8 or width + 1)
    window.call.pull(1)
    window.call:SetPoint("LEFT", tucked and 4 or 1, 0)
    window.stroke.widen(width + gap / 2 - 5) -- its rough end is beyond the name
    window.stroke:SetPoint("LEFT", 1, 0)
    window.stroke.pull(1 - (1 - (window.pulled or 1)) ^ 3)
end
function placeTabs(dock)
    if dock ~= GENERAL_CHAT_DOCK then
        return
    end
    if not more then
        newMore()
    end
    placeChannels()
    local all, people = {}, {} -- whispers stand behind all channels
    for _, frame in ipairs(dock.DOCKED_CHAT_FRAMES) do
        if windows[frame] then
            table.insert(frame.isTemporary and people or all, {frame = frame})
        end
    end
    for _, channel in ipairs(eachChannel()) do
        for frame in pairs(windows) do
            if channelOf(frame) == channel[1] and tabbed[channel[1]] then
                all[#all + 1] = {frame = frame}
            end
        end
    end
    tAppendAll(all, people)
    local text = readable((dock.primary or ChatFrame1):GetWidth()) or 0 -- the row itself is wider, by the game's scroll bar
    local taken = friends and ns.db.chatFriends and friends:GetWidth() + TAB_GAP / 2 or 0
    local function size(one, gap, short, most)
        one.window, one.sign = windows[one.frame], isFriend(one.frame) and FRIEND or 0
        one.window.short, one.window.person = short, one.frame.isTemporary
        local wish, secret = wishOf(one.window, one.sign, gap)
        one.wish, one.cut = math.min(wish, most), secret or wish > most
        return one.wish
    end
    local function measure(gap, short)
        local sum = 0
        for _, one in ipairs(all) do
            sum = sum + size(one, gap, short, LONGEST)
        end
        return sum <= text - taken + gap
    end
    local gap, fits = TAB_GAP, false
    for _, step in ipairs(TIGHT) do
        if not fits then
            gap, fits = step[1], measure(step[1], step[2])
        end
    end
    local tucked = {}
    if not fits then
        for i, one in ipairs(all) do
            one.rank, one.place = rankOf(one.window, one.frame, dock), i
        end
        local ranked = {unpack(all)}
        table.sort(ranked, function(a, b)
            if a.rank ~= b.rank then
                return a.rank > b.rank
            end
            return a.place < b.place
        end)
        local room = text - taken + gap - DOTS - TAB_NEAR
        for _, one in ipairs(ranked) do
            room = room - one.wish
            one.tucked = room < 0 and one.rank < 1e12
            if one.tucked then
                room = -1 -- nobody less important slips in
                tucked[#tucked + 1] = one
            end
        end
    end
    dock.overflowButton:Hide()
    local x = 0
    for _, one in ipairs(all) do
        if not one.tucked then
            seat(one, dock, gap, x - gap / 2, 0, one.wish)
            x = x + one.wish
        end
    end
    more:SetShown(#tucked > 0)
    more:ClearAllPoints()
    more:SetPoint("BOTTOMLEFT", dock, "BOTTOMLEFT", x - gap / 2, 0)
    -- Whole names in the box, who wrote last at the bottom, right above the dots.
    local wide = TUCKED
    for _, one in ipairs(tucked) do
        wide = math.max(wide, size(one, 2 * MARGIN, false, MOST_TUCKED))
    end
    for i, one in ipairs(tucked) do
        seat(one, more.box, 2 * MARGIN, 0, 4 + (i - 1) * TAB_ROW, wide)
    end
    more.box:SetSize(wide, #tucked * TAB_ROW + 8)
    placeFriends()
end

-- Whether something in there is unread, and as faint or bright as the tabs beside it.
local function showMore(docked, gone)
    local news = false
    for _, window in pairs(windows) do
        news = news or window.tucked and window.news > 0 and isLoud(window)
    end
    more.call.say(news == true)
    ns.tint(more.sign, ns.COLORS[(news or more.box:IsShown()) and "text" or "soft"])
    more:SetAlpha(gone and 0 or (news or ns.db.chatTabs or more.box:IsShown()) and 1 or docked)
    more:EnableMouse(not hidden)
end

-- How high the tabs reach above the text, for what stands above the chat.
function ns.chatTabs()
    return ABOVE + TAB_ROW
end

-- The game's own button for the list of friends, as one more word in the row of the tabs, at its other end: how many are online.
local FRIENDS = 15
local function newFriends()
    friends = CreateFrame("Frame", nil, UIParent)
    friends:SetSize(FRIENDS + 14, TAB_ROW)
    friends:SetFrameStrata("MEDIUM")
    friends.sign = ns.sign(friends, "bnet", FRIENDS, "soft")
    friends.sign:SetPoint("LEFT")
    friends.count = ns.text(friends, 13, "soft", "OUTLINE")
    friends.count:SetPoint("LEFT", friends.sign, "RIGHT", 4, 0)
    local button = QuickJoinToastButton
    button:SetParent(friends)
    for _, region in ipairs({button:GetRegions()}) do
        region:SetParent(attic)
    end
    local function put()
        button:ClearAllPoints()
        button:SetAllPoints(friends)
    end
    put()
    hooksecurefunc(button, "SetPoint", function(_, _, to) -- the game lines it up with its alerts
        if to ~= friends then
            put()
        end
    end)
    -- Its news about groups would come up where the tabs are.
    button:UnregisterAllEvents()
    button:HookScript("OnShow", function() button:UnregisterAllEvents() end)
    local function light(on)
        ns.tint(friends.sign, ns.COLORS[on and "text" or "soft"])
        friends.count:SetTextColor(unpack(ns.COLORS[on and "text" or "soft"]))
    end
    button:HookScript("OnEnter", function() light(true) end)
    button:HookScript("OnLeave", function() light(false) end)
    local function count()
        local many, wide = readable(button.FriendCount:GetText()) or "0", friends:GetWidth()
        friends.count:SetText(many)
        friends:SetWidth(FRIENDS + 4 + math.ceil(friends.count:GetStringWidth()))
        if friends:GetWidth() ~= wide then
            placeTabs(GENERAL_CHAT_DOCK)
        end
    end
    hooksecurefunc(button, "UpdateDisplayedFriendCount", count)
    button:UpdateDisplayedFriendCount()
    count()
    -- "Has come online" and what else pops up there stands on that button for the game. So it goes above the first tab, where it is without us.
    if ChatAlertFrame and ChatAlertFrame.UpdateAnchors then
        hooksecurefunc(ChatAlertFrame, "UpdateAnchors", function(self)
            for _, system in ipairs(self.alertFrameSubSystems) do
                local popup = system.anchorFrame
                if popup and popup ~= button and popup:IsShown() and select(2, popup:GetPoint()) == button then
                    popup:ClearAllPoints()
                    popup:SetPoint("BOTTOMLEFT", ChatFrame1, "TOPLEFT", 0, ABOVE + TAB_ROW + 4)
                end
            end
        end)
    end
end

function placeFriends()
    if friends then
        friends:SetPoint("BOTTOMRIGHT", ChatFrame1, "TOPRIGHT", 0, ABOVE)
        friends:SetShown(ns.db.chatFriends)
    end
end

-- The combat log has a bar of its own between tabs and text, which pushes both apart. Its filters are in the tab's menu too.
local function dropLogBar()
    local bar = CombatLogQuickButtonFrame_Custom
    if not bar or bar:GetParent() == attic then
        return
    end
    bar:SetParent(attic)
    bar:SetHeight(0.001) -- the game goes by its height
    ChatFrame2.Background:SetPoint("TOPLEFT", ChatFrame2, "TOPLEFT", -2, 3)
    ChatFrame2.Background:SetPoint("TOPRIGHT", ChatFrame2, "TOPRIGHT", 15, 3)
    if ChatFrame2.isDocked then
        ChatFrame2:ClearAllPoints()
        ChatFrame2:SetAllPoints(ChatFrame1)
    end
end

local function dress(frame)
    local name = frame:GetName()
    local window = {bands = {}, cut = {}, awake = GetTime(), shown = 1, open = 0, hover = 0, held = 0, news = 0, log = frame == ChatFrame2}
    windows[frame] = window
    for _, texture in ipairs(CHAT_FRAME_TEXTURES) do
        clear(_G[name .. texture])
    end
    for _, part in ipairs({"buttonFrame", "ScrollBar", "ScrollToBottomButton"}) do
        if frame[part] then
            frame[part]:SetParent(attic)
        end
    end
    local panel = CreateFrame("Frame", nil, frame)
    -- The tabs belong to another frame and stay above it. Fixed, else it comes along when the game lifts the chat.
    panel:SetFrameStrata("BACKGROUND")
    panel:SetFixedFrameStrata(true)
    panel:SetFrameLevel(0)
    panel:SetFixedFrameLevel(true)
    -- Only a shade under tabs and text, without a line around it.
    panel:SetPoint("BOTTOMRIGHT", SIDE, -6)
    local shade = panel:CreateTexture(nil, "BACKGROUND")
    shade:SetColorTexture(1, 1, 1)
    shade:SetAllPoints()
    ns.tint(shade, ns.COLORS.panel)
    ns.glass(shade)
    panel:SetAlpha(0)
    window.panel = panel
    -- Down to the newest line.
    local newest = CreateFrame("Button", nil, frame)
    newest:SetSize(30, 30)
    newest:SetPoint("BOTTOMRIGHT", 0, 2)
    local badge = newest:CreateTexture(nil, "BACKGROUND")
    badge:SetTexture("Interface\\AddOns\\SlideUI\\round")
    badge:SetVertexColor(unpack(ns.COLORS.edge))
    badge:SetAllPoints()
    ns.sign(newest, "down", 24):SetPoint("CENTER", 0, -1)
    newest:SetScript("OnEnter", function() badge:SetVertexColor(unpack(ns.COLORS.soft)) end)
    newest:SetScript("OnLeave", function() badge:SetVertexColor(unpack(ns.COLORS.edge)) end)
    newest:SetScript("OnClick", function() frame:ScrollToBottom() end)
    newest:Hide()
    window.newestButton = newest
    dressTab(window, _G[name .. "Tab"])
    window.tab:HookScript("OnClick", function()
        if not channelOf(frame) then
            showChannel(nil)
        end
    end)
    dressEdit(frame.editBox, panel)
    recall(frame.editBox)
    if window.log then
        return
    end
    local marks = CreateFrame("Frame", nil, frame)
    marks:SetPoint("TOPLEFT", -SIDE, 0)
    marks:SetPoint("BOTTOMRIGHT")
    marks:SetClipsChildren(true)
    window.marks = marks
    -- In the corner of the sheet, only while the mouse is near it.
    local button = CreateFrame("Button", nil, frame)
    button:SetSize(44, 20)
    button:SetPoint("TOPRIGHT", SIDE - 4, 2)
    ns.block(button, "panel", "BACKGROUND"):SetAllPoints() -- over the text of a long line
    local label = ns.text(button, 12, "soft")
    label:SetPoint("CENTER")
    label:SetText("Copy")
    button:SetScript("OnEnter", function() label:SetTextColor(unpack(ns.COLORS.text)) end)
    button:SetScript("OnLeave", function() label:SetTextColor(unpack(ns.COLORS.soft)) end)
    button:SetScript("OnClick", function() copyWindow(frame) end)
    button.label = label
    button:Hide()
    window.copyButton = button
    frame:SetSpacing(SPACE)
    frame:SetFading(false)
    frame:SetMaxLines(500)
    frame:AddOnDisplayRefreshedCallback(drawLines)
end

local function dressAll()
    for _, name in ipairs(CHAT_FRAMES) do
        local frame = _G[name]
        if frame and not windows[frame] then
            dress(frame)
        end
    end
end

local function towards(now, goal, step)
    return now < goal and math.min(now + step, goal) or math.max(now - step, goal)
end

local AFTER = 1.5 -- seconds all of it stays once the mouse has left, before it fades: gone after three
-- Nothing is hidden for real, as showing and hiding belongs to the game: text and tabs only lose their alpha.
local function step(frame, window, passed, typing)
    local wasOpen, wasShown, wasHover = window.open, window.shown, window.hover
    local sample = ns.isSample()
    local over = readable(frame:IsMouseOver(ABOVE + TAB_ROW, -34, -SIDE, SIDE)) == true or more ~= nil and more.box:IsShown()
    local gone = hidden and not typing
    local open = over or typing or sample or not frame:AtBottom()
    window.open = towards(window.open, open and 1 or 0, passed / ns.FADE)
    if window.open == 1 then
        window.awake = GetTime() + AFTER
    end
    local shown = true
    if window.log then -- as a whole: its lines belong to the game
        local newest = frame.visibleLines[1] and frame.visibleLines[1].messageInfo
        shown = open or not ns.db.chatFades or GetTime() < math.max(window.awake, newest and newest.timestamp + ns.db.chatFade or 0)
    else
        fadeLines(frame, window)
    end
    window.shown = gone and 0 or towards(window.shown, shown and 1 or 0, passed / (shown and ns.FADE or FADING))
    local near = over or typing or sample
    if near and window.hover == 1 then
        window.held = GetTime() + AFTER
    end
    local stays = near or GetTime() < window.held
    window.hover = gone and 0 or towards(window.hover, stays and 1 or 0, passed / (stays and ns.FADE or FADING))
    frame.FontStringContainer:SetAlpha(window.shown)
    window.panel:SetAlpha(window.hover * BACK)
    moving = moving or window.open ~= wasOpen or window.shown ~= wasShown or window.hover ~= wasHover
    quick = quick or window.open > wasOpen or window.shown > wasShown or window.hover > wasHover
    window.newestButton:SetShown(not gone and not frame:AtBottom())
    if window.marks then
        window.marks:SetAlpha(window.shown)
        window.copyButton:SetShown(not gone and over)
        window.copyButton:SetAlpha(readable(window.copyButton:IsMouseOver(8, -20, -40, 8)) == true and 1 or 0)
    end
end

-- A docked window that isn't in front is hidden, its tab is not.
local function stepTab(frame, window, hover, gone)
    local front = isFront(frame)
    if window.news > 0 and (front or not window.tab:IsShown()) then -- read, or closed: the game uses the window again for others
        setNews(window, 0)
    end
    local news = window.news > 0
    local tab, head = window.tab, window.head
    if head:GetParent() ~= tab:GetParent() then -- docked, in the box or pulled out
        head:SetParent(tab:GetParent())
        head:SetFrameStrata(window.tucked and "HIGH" or "MEDIUM")
        head:SetFrameLevel(tab:GetParent():GetFrameLevel() + 3)
    end
    local alpha = gone and 0 or (news and isLoud(window) or ns.db.chatTabs or window.tucked) and 1 or hover
    tab.Text:SetAlpha(0)
    local channel = channelOf(frame)
    local inBar = frame.isDocked or channel
    window.tucked = inBar and window.tucked
    fitBar(window, inBar and 0 or 3)
    head:SetShown(tab:IsShown() and (not channel or tabbed[channel] == true))
    head:SetAlpha(alpha)
    window.short = window.short and inBar
    showName(window)
    window.name:SetTextColor(unpack(ns.COLORS[(front or news or readable(tab:IsMouseOver()) == true) and "text" or "soft"]))
    showStroke(window, front)
    window.call.say(news and isLoud(window))
    window.friend:SetShown(isFriend(frame) == true)
    window.light:SetShown(window.tucked == true and readable(tab:IsMouseOver()) == true)
    if front and window.tucked then -- picked in the box: into the bar with it
        more.box:Hide()
        placeTabs(GENERAL_CHAT_DOCK)
    end
end

-- All docked windows are one to the eye: the one that comes to the front goes on where the last one was, so the sheet behind them
-- stays.
local leading
local function lead(window)
    for _, key in ipairs(leading and leading ~= window and {"open", "shown", "hover", "held", "awake"} or {}) do
        window[key] = leading[key]
    end
    leading = window
end

local function update(passed)
    moving, quick, due = false, false, math.huge
    local docked, typing = 0, false
    -- In the game's classic chat style the box of the first window writes for all of them.
    for frame in pairs(windows) do
        typing = typing or isTyping(frame)
    end
    for frame, window in pairs(windows) do
        local front = isFront(frame)
        frame.FontStringContainer:SetShown(front or not frame:IsVisible())
        if not front then
            window.panel:SetAlpha(0)
            window.newestButton:Hide()
            if window.marks then
                window.marks:SetAlpha(0)
                window.copyButton:Hide()
            end
        else
            local inBar = frame.isDocked or channelOf(frame)
            if inBar then
                lead(window)
            end
            step(frame, window, passed, typing)
            if inBar then
                docked = math.max(docked, window.hover)
            end
        end
    end
    for frame, window in pairs(windows) do
        stepTab(frame, window, (frame.isDocked or channelOf(frame)) and docked or window.hover, hidden and not typing)
    end
    if more then
        showMore(docked, hidden and not typing)
    end
    if friends then -- like the tabs beside it
        friends:SetAlpha(hidden and not typing and 0 or ns.db.chatTabs and 1 or docked)
        QuickJoinToastButton:EnableMouse(not hidden)
    end
end

-- Whether you type or the mouse is on the chat.
local function isUsed()
    local over = false
    for frame in pairs(windows) do
        if isTyping(frame) then
            return "typing"
        end
        over = over or (more and more.box:IsShown() or frame:IsVisible() and readable(frame:IsMouseOver(ABOVE + TAB_ROW, -34, -SIDE, SIDE)) == true) and "over"
    end
    return over
end

function ns.hideChat(hide)
    local before = moving or hidden ~= (hide == true)
    hidden = hide == true
    update(0)
    moving = moving or before -- called again and again in a round: what is on its way goes on
end

local function newFont()
    local members = {}
    for i, alphabet in ipairs({"roman", "korean", "simplifiedchinese", "traditionalchinese", "russian"}) do
        local file = ChatFontNormal:GetFontObjectForAlphabet(alphabet):GetFont()
        members[i] = {alphabet = alphabet, file = alphabet == "roman" and ns.FONT or file, height = ns.db.chatSize, flags = "OUTLINE"}
    end
    font = CreateFontFamily(FONT, members)
    font:SetJustifyH("LEFT")
    font:SetSpacing(SPACE)
end

-- These windows are some of the game's ten. Only its list of windows is written, the game builds them itself: what an addon
-- builds there could not show the secret lines of a match.
local function listen(id, kind, on)
    if tContains({GetChatWindowMessages(id)}, kind) ~= on then
        (on and AddChatWindowMessages or RemoveChatWindowMessages)(id, kind)
    end
end

local function isUsedWindow(id)
    local _, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(id)
    return shown or docked
end

local function freeWindow(own)
    for id = 4, NUM_CHAT_WINDOWS do -- before are General, the log and the voice
        if not isUsedWindow(id) and not tContains(own, id) then
            return id
        end
    end
end

local function hear(id, name, on)
    if hears(id, name) ~= on then
        (on and AddChatWindowChannel or RemoveChatWindowChannel)(id, name)
    end
end

-- Ours from before the settings were lost: exactly the same name and messages, by itself on the screen.
local function isLeftOver(id, name, kinds, joined)
    local title, _, _, _, _, _, shown, locked, docked = GetChatWindowInfo(id)
    local heard = {GetChatWindowMessages(id)}
    if title ~= name or not shown or not locked or docked or #heard ~= #kinds or joined and not hears(id, joined) then
        return false
    end
    for _, kind in ipairs(kinds) do
        if not tContains(heard, kind) then
            return false
        end
    end
    return true
end

local function dropWindow(id)
    SetChatWindowShown(id, false)
    SetChatWindowDocked(id, nil)
    for _, kind in ipairs({GetChatWindowMessages(id)}) do
        listen(id, kind, false)
    end
    local heard = {GetChatWindowChannels(id)}
    for i = 1, #heard, 2 do
        hear(id, heard[i], false)
    end
end

-- all: every channel back into General, if it was there before. Returns whether the windows on the screen are not yet as wanted.
local function writeWindows(all)
    local who, stale = UnitGUID("player"), false
    SlideUIProfiles.chatHeard = SlideUIProfiles.chatHeard or {}
    if not all and not SlideUIProfiles.chatHeard[who] and not next((SlideUIProfiles.chatTabs or {})[who] or {}) then
        SlideUIProfiles.chatHeard[who] = {GetChatWindowMessages(1)}
    end
    local heard = all and SlideUIProfiles.chatHeard[who]
    SlideUIProfiles.chatTabs = SlideUIProfiles.chatTabs or {}
    local own = SlideUIProfiles.chatTabs[who] or {}
    SlideUIProfiles.chatTabs[who] = own
    if SlideUIProfiles.partyTab then -- 0.5.3 had one for the party that was always there
        own.party = own.party or SlideUIProfiles.partyTab[who]
        SlideUIProfiles.partyTab[who] = nil
    end
    local taken = {}
    for _, id in pairs(own) do
        taken[#taken + 1] = id
    end
    for _, channel in ipairs(eachChannel()) do
        local key, name, setting, kinds, joined = channel[1], titleOf(channel), channel[3], channel[4], channel[6]
        local mode = all and "general" or ns.saved[setting]
        local id = own[key]
        for other = 4, NUM_CHAT_WINDOWS do
            if not tContains(taken, other) and isLeftOver(other, name, kinds, joined) then
                if id or mode == "general" then
                    dropWindow(other)
                    stale = true
                else
                    id = other
                    taken[#taken + 1] = other
                end
            end
        end
        if mode ~= "general" then
            id = id or freeWindow(taken)
            if id then
                own[key] = id
                if not tContains(taken, id) then
                    taken[#taken + 1] = id
                end
                for _, kind in ipairs({GetChatWindowMessages(id)}) do
                    listen(id, kind, tContains(kinds, kind))
                end
                for _, kind in ipairs(kinds) do
                    listen(id, kind, true)
                end
                local heard = {GetChatWindowChannels(id)}
                for i = 1, #heard, 2 do
                    hear(id, heard[i], joined ~= nil and heard[i]:upper() == joined:upper())
                end
                if joined then
                    hear(id, joined, true)
                end
                SetChatWindowName(id, name)
                SetChatWindowLocked(id, true)
                SetChatWindowDocked(id, nil)
                SetChatWindowShown(id, true)
                stale = stale or channelOf(_G["ChatFrame" .. id]) ~= key
            else
                mode = "general" -- all ten are in use
            end
        elseif id then
            dropWindow(id)
            own[key] = nil
            stale = true
        end
        if id or mode ~= "general" then -- else General stays as it is
            for _, kind in ipairs(kinds) do
                local here = mode ~= "own" and (not heard or tContains(heard, kind))
                listen(1, kind, here)
                stale = stale or ChatFrame1:IsEventRegistered("CHAT_MSG_" .. kind) ~= here
            end
            if joined then
                hear(1, joined, mode ~= "own")
                stale = stale or ChatFrame1:ContainsChannel(joined) ~= (mode ~= "own")
            end
        end
    end
    return stale
end

-- Where the shade behind the chat begins, while it stands in its corner: what stands above it begins there too.
function ns.chatEdge()
    local left = ns.isOn("chat") and ns.rectOf(ChatFrame1)
    left = left and left - SIDE * ChatFrame1:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return left and left >= 0 and left < 80 and left or nil
end

-- With the click on "Quick start", so that its reload is the only one.
function ns.fitChat()
    if ns.isOn("chat") then
        writeWindows()
    end
end

-- The windows as they were before us. Returns whether there was something to do.
function ns.chatBack()
    local who = UnitGUID("player")
    local ours = next((SlideUIProfiles.chatTabs or {})[who] or {}) ~= nil
    if ours then
        writeWindows(true)
    end
    (SlideUIProfiles.chatHeard or {})[who] = nil
    return ours
end

-- chosen: just now in the settings. Else what is missing simply comes with the next login.
local function sayWindows(all, chosen)
    writeWindows(all)
    adoptChannels()
    C_Timer.After(1, function()
        if writeWindows(all) and chosen then
            ns.tell("One more /reload", "Then the chat tabs change.")
        end
    end)
end

-- Somebody wrote: the tab is there from now on, and says how many until it was looked at. A channel you joined is never quiet, so there
-- the name only gets brighter, and the gold is for when somebody names you.
local sentAt = 0
local function isNamed(text)
    local name = UnitName("player"):match("^%S+"):lower()
    local from, to = (type(text) == "string" and text:lower() or ""):find(name, 1, true)
    return from ~= nil and not text:sub(from - 1, from - 1):find("[%a\128-\255]") and not text:sub(to + 1, to + 1):find("[%a\128-\255]")
end
local function noteChannel(key, who, text)
    local joined = key:sub(1, 1) == JOINED
    if closed[key] then
        return
    end
    for frame, window in pairs(windows) do
        if channelOf(frame) == key then
            who = readable(who)
            local mine = who and ns.isMe(who) or not who and GetTime() - sentAt < 1
            if not mine and not isFront(frame) then
                window.named = window.named or joined and isNamed(readable(text))
                setNews(window, window.news + 1)
            end
            if not tabbed[key] then
                tabbed[key] = true
                placeTabs(GENERAL_CHAT_DOCK)
            end
        end
    end
end

-- Out of the group: its tab goes. If General doesn't have the same, not while something in it is unread or it is open.
local function leaveChannels()
    for _, channel in ipairs(CHANNELS) do -- the joined ones have no group
        for frame, window in pairs(windows) do
            if ns.db.chatLeaves and tabbed[channel[1]] and channel[5] and channelOf(frame) == channel[1] and (ns.db[channel[3]] == "both" or window.news == 0 and showing ~= frame) and not IsInGroup(channel[5]) then
                closeChannel(frame)
            end
        end
    end
end

-- The key of a joined channel that has a window, however its name is written.
local function keyOf(name)
    for key in pairs((SlideUIProfiles.chatTabs or {})[UnitGUID("player")] or {}) do
        if key:upper() == (JOINED .. name):upper() then
            return key
        end
    end
end

local function leaveJoined(name)
    local key = keyOf(name)
    if not key or GetChannelName(name) ~= 0 then -- only for a moment, and in it again
        return
    end
    for frame, window in pairs(windows) do
        if window.channel == key then
            closeChannel(frame)
        end
    end
    local own = SlideUIProfiles.chatTabs[UnitGUID("player")]
    dropWindow(own[key])
    own[key], closed[key] = nil, nil
end

local settled = false -- whether the game's list of windows is there
-- Joined just now. The game builds the window, so the tab comes with the next reload.
local function meetJoined()
    local before = {}
    for key in pairs((SlideUIProfiles.chatTabs or {})[UnitGUID("player")] or {}) do
        before[key] = true
    end
    writeWindows()
    adoptChannels()
    for key in pairs(SlideUIProfiles.chatTabs[UnitGUID("player")]) do
        if not before[key] and key:sub(1, 1) == JOINED then
            ns.tell("One more /reload", ("Then \"%s\" has a tab of its own."):format(key:sub(2)))
        end
    end
end

function ns.updateChat()
    if font then -- else the chat is still the game's
        ns.setCVar("chat", "whisperMode", MODES[ns.db.chatWhispers])
        hushVoice()
        hushMatch()
    end
    for frame in pairs(windows) do
        frame.editBox:SetAltArrowKeyMode(false)
    end
    for _, alphabet in ipairs(font and {"roman", "korean", "simplifiedchinese", "traditionalchinese", "russian"} or {}) do
        local member = font:GetFontObjectForAlphabet(alphabet)
        local file, size = member:GetFont()
        if size and math.abs(size - ns.db.chatSize) > 0.1 then
            member:SetFont(file, ns.db.chatSize, "OUTLINE")
        end
    end
end

local function start()
    if C_AddOns.IsAddOnLoaded("Chattynator") then
        return
    end
    attic = CreateFrame("Frame")
    attic:Hide()
    newFont()
    -- Names in their class colour, also those that are secret: the game does it by itself.
    if C_CVar.GetCVar("chatClassColorOverride") ~= "0" then
        ns.setCVar("chat", "chatClassColorOverride", "0")
    end
    if C_CVar.GetCVar("showTimestamps") ~= "none" then
        ns.setCVar("chat", "showTimestamps", "none")
    end
    dressAll()
    adoptChannels()
    hooksecurefunc("FCF_OpenTemporaryWindow", function()
        dressAll()
        placeTabs(GENERAL_CHAT_DOCK)
    end)
    ns.setCVar("chat", "whisperMode", MODES[ns.db.chatWhispers])
    sent = function() sentAt = GetTime() end
    local talk, keys = CreateFrame("Frame"), {}
    for _, channel in ipairs(CHANNELS) do
        for _, kind in ipairs(channel[4]) do
            keys["CHAT_MSG_" .. kind] = channel[1]
            talk:RegisterEvent("CHAT_MSG_" .. kind)
        end
    end
    talk:RegisterEvent("GROUP_LEFT")
    talk:RegisterEvent("CHAT_MSG_CHANNEL")
    talk:RegisterEvent("CHAT_MSG_CHANNEL_NOTICE")
    talk:SetScript("OnEvent", function(_, event, what, who, _, _, _, _, zone, _, name)
        if keys[event] then
            noteChannel(keys[event], who)
        elseif event ~= "GROUP_LEFT" then
            name = readable(name)
            if type(name) ~= "string" or readable(zone) ~= 0 then
                return
            elseif event == "CHAT_MSG_CHANNEL" then
                local key = keyOf(name)
                if key then
                    noteChannel(key, who, what)
                end
            elseif readable(what) == "YOU_LEFT" then
                C_Timer.After(2, function() leaveJoined(name) end)
            elseif settled and not keyOf(name) then
                C_Timer.After(1, meetJoined) -- the game notes it in General first
            end
        else
            C_Timer.After(1, leaveChannels)
        end
    end)
    -- The game puts its windows back where they were.
    for _, name in ipairs({"FCF_SetTabPosition", "FCF_RestorePositionAndDimensions"}) do
        hooksecurefunc(name, function(frame)
            if channelOf(frame) then
                placeChannels()
            end
        end)
    end
    hooksecurefunc("FCF_SelectDockFrame", function() showChannel(nil) end)
    hooksecurefunc("FCFDock_SelectWindow", function() ns.hideChat(hidden) end) -- drawn at once, not with the next look
    -- Whispers: the game says when one came and when it was answered. What it notes on the tab differs from version to version.
    hooksecurefunc("FCF_StartAlertFlash", function(frame)
        if windows[frame] and not isFront(frame) then
            setNews(windows[frame], windows[frame].news + 1)
        end
    end)
    hooksecurefunc("FCF_StopAlertFlash", function(frame)
        if windows[frame] then
            setNews(windows[frame], 0)
        end
    end)
    C_Timer.After(3, function() -- the game's list of windows comes late
        settled = true
        sayWindows()
    end)
    dropLogBar()
    EventUtil.ContinueOnAddOnLoaded("Blizzard_CombatLog", dropLogBar)
    hooksecurefunc("FCFDock_UpdateTabs", placeTabs)
    placeTabs(GENERAL_CHAT_DOCK)
    hushVoice()
    for event in pairs(JUNK) do
        ChatFrameUtil.AddMessageEventFilter(event, isJunk)
    end
    local entered = CreateFrame("Frame")
    entered:RegisterEvent("PLAYER_ENTERING_WORLD")
    entered:RegisterEvent("UPDATE_CHAT_WINDOWS") -- here the game makes its windows listen again
    entered:SetScript("OnEvent", function(_, event)
        C_Timer.After(0, hushMatch)
        if event == "PLAYER_ENTERING_WORLD" and not IsInInstance() then
            C_Timer.After(1, sweep)
            C_Timer.After(5, sweep)
        end
    end)
    for _, button in ipairs({ChatFrameMenuButton, ChatFrameChannelButton}) do
        button:SetParent(attic)
    end
    newFriends()
    placeFriends()
    EventRegistry:RegisterCallback("SetItemRef", function(_, link)
        local url = type(readable(link)) == "string" and link:match("^" .. LINK .. "(.+)")
        if url then
            copy(url, 78)
        elseif type(readable(link)) == "string" then
            ns.clickWord(link)
        end
    end, windows)
    EventRegistry:RegisterCallback("ChatFrame.OnHyperlinkEnter", function(_, frame, link)
        link = readable(link)
        if hidden or type(link) ~= "string" or ns.tipWord(frame, link) then
            return
        end
        if ns.db.chatTips and TIPS[link:match("^%a+")] then
            GameTooltip:SetOwner(frame, "ANCHOR_CURSOR_RIGHT", 14, 16)
            GameTooltip:SetHyperlink(link)
            GameTooltip:Show()
        end
    end, windows)
    EventRegistry:RegisterCallback("ChatFrame.OnHyperlinkLeave", function(_, frame)
        if GameTooltip:IsOwned(frame) then
            GameTooltip:Hide()
        end
    end, windows)
    -- Smooth while something moves, else a look now and then is enough.
    local clock, since, rested, used = CreateFrame("Frame"), 0, 0, false
    clock:SetScript("OnUpdate", function(_, passed)
        since, rested = since + passed, rested + passed
        if quick or since > ((moving or used) and 0.04 or 0.1) then
            local now = isUsed()
            if moving or now ~= used or rested > 0.5 or GetTime() >= due then
                update(since)
                rested, used = 0, now
            end
            since = 0
        end
    end)
    for frame, window in pairs(windows) do
        if window.marks and frame:IsVisible() then
            drawLines(frame) -- what was written before the login was done
        end
    end
    update(0)
end

local function page(on)
    local kit = ns.kit
    local where = {{"own", "Own tab"}, {"both", "Both"}, {"general", "General"}}
    kit.tell(on, "Choose where messages appear. Right-click a whisper or group tab to close it.", true)
    kit.inArenas(on, "hideChat", "hidden until you start typing")
    kit.choice(on, "chatWhispers", "Whispers go to", "A tab for each person, General, or both.", where, ns.updateChat)
    for _, channel in ipairs({{"chatParty", "Party", "Its tab opens with the first message."}, {"chatRaid", "Raid"}, {"chatInstance", "Instance", "Arenas, battlegrounds and dungeons."}, {"chatGuild", "Guild"}, {"chatJoined", "Joined channels", "Such as World. A right click on its tab closes it."}}) do
        kit.choice(on, channel[1], channel[2], channel[3], where, function()
            if font then
                sayWindows(nil, true)
            end
        end)
    end
    kit.toggle(on, "chatLeaves", "Close group tabs when you leave", "Party, raid and instance. The next message opens them again.")
    kit.choice(on, "chatClock", "Show the time", "In front of each message.", {{"off", "Off"}, {"short", "14:05"}, {"long", "14:05:32"}}, function()
        for frame, window in pairs(windows) do
            if window.marks and frame:IsVisible() then
                drawLines(frame)
            end
        end
    end)
    kit.toggle(on, "chatFriends", "Friends button", "How many are online, beside the tabs. Click it for the list.", function() placeTabs(GENERAL_CHAT_DOCK) end)
    kit.slider(on, "chatSize", "Text size", 10, 22, 1, kit.pixels)
    local function seconds(value)
        return ("%d s"):format(value)
    end
    kit.toggle(on, "chatTabs", "Always show the tabs", "Off: only while you point at the chat, or when something new is there.")
    kit.toggle(on, "chatTips", "Tooltip for what is posted", "Point at an item, a spell or a quest and it opens at your mouse.")
    kit.toggle(on, "chatWords", "Click what people write", "An \"inv\" invites, 42, 16 marks the map, LFM starts an answer.", function()
        for frame, window in pairs(windows) do
            if window.marks and frame:IsVisible() then
                drawLines(frame)
            end
        end
    end)
    kit.toggle(on, "chatFades", "Fade old messages", "Point at the chat to see them again.")
    kit.slider(on, "chatFade", "Fade messages after", 5, 120, 5, seconds)
    kit.toggle(on, "chatReminders", "Shorter and calmer", "Short lines for loot, no system messages, no loot of others, no repeats.")
end

ns.module({key = "chat", name = "Chat", text = "A clean chat: short lines, old ones fade, tabs show on mouseover.", default = false, start = start, stop = function()
    local who = UnitGUID("player")
    if next((SlideUIProfiles.chatTabs or {})[who] or {}) or SlideUIProfiles.partyTab and SlideUIProfiles.partyTab[who] then
        C_Timer.After(3, function() sayWindows(true) end)
    end
end, page = page})
