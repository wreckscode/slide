-- Runs the addon outside WoW: luajit tools/test_addon.lua from the repository's folder.
local failed = false
local function is(name, a, b)
    failed = failed or a ~= b
    print(a == b and "ok" or "FAIL", name, a == b and "" or tostring(a) .. " ~= " .. tostring(b))
end
local frames, W = {}, {cvars = {}}
local M = {}
M.__index = function(_, key) return M[key] end
local function new(kind, parent)
    local o = setmetatable({kind = kind, parent = parent, shown = true, scripts = {}, events = {}}, M)
    frames[#frames + 1] = o
    return o
end
for _, name in ipairs({"SetSize", "SetPoint", "SetTexture", "SetFrameStrata", "SetFrameLevel", "SetScale", "SetBackdrop", "SetBackdropColor",
        "SetBackdropBorderColor", "EnableMouse", "SetMovable", "SetClampedToScreen", "RegisterForDrag", "StartMoving", "StopMovingOrSizing"}) do
    M[name] = function() end
end
function M:SetScript(name, f) self.scripts[name] = f end
function M:RegisterEvent(event) self.events[event] = true end
function M:Show()
    if not self.shown then
        self.shown = true
        for _, o in ipairs(frames) do
            if (o == self or o.parent == self) and o.scripts.OnShow then o.scripts.OnShow(o) end
        end
    end
end
function M:Hide() self.shown = false end
function M:SetShown(on) if on then self:Show() else self:Hide() end end
function M:IsShown() return self.shown end
function M:SetText(text) self.text = text end
function M:CreateTexture() return new("texture", self) end
function M:CreateFontString() return new("text", self) end
function M:SetColorTexture(r, _, _, a) self.color = a > 0 and r or nil end
CreateFrame = function(kind, name, parent)
    local o = new(kind, parent)
    if name then _G[name] = o end
    return o
end
UIParent, Minimap, UISpecialFrames, SlashCmdList = new("Frame"), new("Frame"), {}, {}
GetInstanceInfo = function() return "", W.inst, nil, nil, nil, nil, nil, W.zone end
C_Timer = {After = function(wait, f) if wait == 2 then W.later = f elseif wait == 5 then W.again = f end end}
UnitGUID = function() return "Player-1-02" end
C_CVar = {GetCVar = function(n) return W.cvars[n] end, SetCVar = function(n, v) W.cvars[n] = v end}
InCombatLockdown = function() return false end
LoggingCombat = function(on)
    if W.stuck then return false end
    if on ~= nil then W.log = on end
    return W.log == true
end
issecretvalue = function() return false end
time = function() return W.now or os.time() end
Enum = {PvPMatchState = {Engaged = 3}, UIWidgetVisualizationType = {DoubleStatusBar = 3}}
C_PvP = {GetActiveMatchState = function() return W.state end, IsRatedArena = function() return true end, IsRatedSoloShuffle = function() return false end,
    IsSoloRBG = function() return W.blitz == true end, IsRatedBattleground = function() return false end, IsInBrawl = function() return false end,
    GetScoreInfo = function(i) return {guid = "Player-1-0" .. i, rating = 2000 + i, ratingChange = -i, prematchMMR = 1900} end}
GetNumBattlefieldScores = function() return 2 end
RequestBattlefieldScoreData = function() end
GetMaxBattlefieldID = function() return 1 end
GetBattlefieldStatus = function() return W.queue and "confirm" or "none", nil, nil, nil, nil, W.queue end
GetBattlefieldPortExpiration = function() return 38 end
GetPhysicalScreenSize = function() return 2560, 1440 end
Screenshot = function() end

SlideReplayDB = {"1700000000|Player-1-0A:1:2:3"}
SlideReplayOptions = {phone = false, recording = true}
for file in io.lines("addon/SlideReplay/SlideReplay.toc") do
    if file:find("%.lua") then
        assert(loadfile("addon/SlideReplay/" .. file))("SlideReplay", {})
    end
end
local function fire(event, ...)
    for _, o in ipairs(frames) do
        if o.events[event] then o.scripts.OnEvent(o, event, ...) end
    end
end
local on, sign = SlideReplay, SlideReplay.sign
fire("ADDON_LOADED", "Other") 
fire("ADDON_LOADED", "SlideReplay") fire("PLAYER_LOGIN")
is("phone stays off as it was", on.IsOn("phone"), false)
is("recording stays on", on.IsOn("recording"), true)
on.SetOn("phone", true) fire("ADDON_LOADED", "SlideReplay") is("switches stay", on.IsOn("phone"), true)
W.inst = "arena" fire("PLAYER_ENTERING_WORLD")
is("combat log on in arenas", W.log, true) is("with details", W.cvars.advancedCombatLogging, "1") is("no sign while it writes", sign.shown, false)
W.stuck = true fire("PLAYER_ENTERING_WORLD") fire("PLAYER_ENTERING_WORLD") is("sign warns", sign.shown, true)
W.state = 3 fire("PLAYER_ENTERING_WORLD") is("not during a match", sign.shown, false)
W.state, W.stuck, W.log = nil, nil, nil
on.SetOn("recording", false) fire("PLAYER_ENTERING_WORLD") is("off writes no log", W.log, nil)
fire("PVP_MATCH_COMPLETE") fire("UPDATE_BATTLEFIELD_SCORE") is("off writes no ratings", #SlideReplayDB, 1)
on.SetOn("recording", true) fire("UPDATE_BATTLEFIELD_SCORE") fire("UPDATE_BATTLEFIELD_SCORE")
is("one line per match", #SlideReplayDB, 2)
is("the format the app reads", SlideReplayDB[2]:match("^%d%d%d%d%d%d%d%d%d+|(.*)$"), "Player-1-01:2001:-1:1900,Player-1-02:2002:-2:1900")
local function bits()
    local s = ""
    for _, o in ipairs(frames) do s = s .. (o.color or "") end
    return s
end
W.later() is("rating change, -2", bits(), "110100" .. "1000000000010" .. "0111111111101")
W.later = nil fire("UPDATE_BATTLEFIELD_SCORE") is("told once", W.later, nil)
W.queue = "RATEDSHUFFLE" fire("UPDATE_BATTLEFIELD_STATUS") is("queue pop, Solo Shuffle, 38 seconds", bits(), "100110" .. "010100110" .. "101011001")
W.queue = nil fire("UPDATE_BATTLEFIELD_STATUS")
on.SetOn("phone", false) W.queue = "ARENA" fire("UPDATE_BATTLEFIELD_STATUS") is("no alert, still a marker", bits(), "100110" .. "000100110" .. "111011001")
is("short command", SLASH_SLIDEREPLAY1, "/slidereplay") SlashCmdList.SLIDEREPLAY("") is("own window", SlideReplayWindow.shown, true)
local switch
for _, o in ipairs(frames) do if o.label and o.label.text == "OFF" then switch = o end end
switch.scripts.OnClick() is("switch", on.IsOn("phone") and switch.label.text, "ON")
-- Battlegrounds: the score and the bases as they change, then the scoreboard. My own side is the Horde.
W.queue = nil
GetBattlefieldArenaFaction = function() return 0 end
C_UIWidgetManager = {GetTopCenterWidgetSetID = function() return 1 end, GetAllWidgetsBySetID = function() return {{widgetID = 9, widgetType = 1}, {widgetID = 7, widgetType = 3}} end,
    GetDoubleStatusBarWidgetVisualizationInfo = function(id) return id == 7 and {leftBarValue = W.alliance, rightBarValue = W.horde, leftBarMax = 1500} end}
C_Map = {GetBestMapForUnit = function() return 112 end}
C_AreaPoiInfo = {GetAreaPOIForMap = function() return {1, 2, 3} end, GetAreaPOIInfo = function(_, id)
    return id == 1 and {name = "Mage Tower", textureIndex = W.tower} or id == 2 and {name = "Draenei; Ruins", atlasName = W.ruins} or {name = "Graveyard", textureIndex = 7} end}
GetNumClasses = function() return 2 end
GetClassInfo = function(i) return "", ({"WARRIOR", "HUNTER"})[i], i end
C_SpecializationInfo = {GetNumSpecializationsForClassID = function() return 3 end}
GetSpecializationInfoForClassID = function(class, i) return class * 100 + i end
GetSpecializationInfoByID = function(id, sex) return id, ({[201] = {"Tierherr", "Tierherrin"}, [102] = {"Furor", "Furor"}})[id] and ({[201] = {"Tierherr", "Tierherrin"}, [102] = {"Furor", "Furor"}})[id][sex - 1] or "?" end
C_PvP.GetScoreInfo = function(i)
    return i == 1 and {guid = "Player-1-02", name = "Me", faction = 0, classToken = "HUNTER", talentSpec = "Tierherrin", killingBlows = 3, honorableKills = 20, deaths = 2,
        damageDone = 5000000.4, healingDone = 7, rating = 1800, ratingChange = -14, prematchMMR = 1850, stats = {{name = "Bases taken", pvpStatValue = 2}}}
        or {guid = "Player-1-07", name = "Other-Realm", faction = 1, classToken = "WARRIOR", talentSpec = "Furor", killingBlows = 1, honorableKills = 9, deaths = 4,
        damageDone = 100, healingDone = 0, rating = 1700, ratingChange = 12, prematchMMR = 1800, stats = {}} end
W.inst, W.zone, W.now, W.log, W.blitz, W.alliance, W.horde, W.tower, W.ruins = "pvp", 968, 1800000000, nil, true, 0, 0, 6, "eots_cappts-lefticon2-state0"
local before = #SlideReplayDB
fire("PLAYER_ENTERING_WORLD") is("combat log on in battlegrounds", W.log, true)
W.now, W.alliance = W.now + 60, 5 W.again() W.state = 3
W.now, W.alliance, W.horde, W.tower = W.now + 65, 10, 0, 9 W.again()
W.now = W.now + 5 W.again()
W.now, W.horde, W.tower, W.ruins = W.now + 5, 20, 11, "eots_cappts-righticon2-state1" W.again()
W.now, W.ruins = W.now + 60, "eots_cappts-righticon2-state2" W.again()
is("nothing is written while it runs", #SlideReplayDB, before)
W.now, W.later = W.now + 300, nil fire("PVP_MATCH_COMPLETE", 0, 420) fire("UPDATE_BATTLEFIELD_SCORE") fire("UPDATE_BATTLEFIELD_SCORE")
is("one line for a battleground", #SlideReplayDB, before + 1)
is("score, bases and scoreboard", SlideReplayDB[before + 1], "B1|1800000000|1800000495|968|2|0|0|1500|125:0:10;135:20:10|125:4:Mage Tower;135:2:Mage Tower;135:3:Draenei  Ruins;195:1:Draenei  Ruins|2:Bases taken|"
    .. "Player-1-02:0:HUNTER:201:3:20:2:5000000:7:1800:-14:1850:Me;Player-1-07:1:WARRIOR:102:1:9:4:100:0:1700:12:1800:Other-Realm")
W.later() is("won, Blitz, -14", bits(), "101010" .. "01" .. "10" .. "1000000001110" .. "1001" .. "0111111110001")
W.inst = nil fire("PLAYER_ENTERING_WORLD") is("leaving after the end adds nothing", #SlideReplayDB, before + 1)
W.inst, W.now, W.blitz, W.horde = "pvp", 1800001000, false, 40 fire("PLAYER_ENTERING_WORLD") W.inst = nil fire("PLAYER_ENTERING_WORLD")
is("left before the end: no winner, no players", SlideReplayDB[before + 2], "B1|1800001000|0|968|0|0||1500|0:40:10|0:2:Mage Tower;0:1:Draenei  Ruins||")
for i = 1, 45 do
    W.inst, W.now, W.horde = "pvp", W.now + 1000, i fire("PLAYER_ENTERING_WORLD") W.inst = nil fire("PLAYER_ENTERING_WORLD")
end
local kept, arenas = 0, 0
for _, line in ipairs(SlideReplayDB) do if line:sub(1, 3) == "B1|" then kept = kept + 1 else arenas = arenas + 1 end end
is("only the last battlegrounds stay", kept, 40) is("arenas all stay", arenas, before)
W.inst, W.horde, W.later = "pvp", 99, nil fire("PLAYER_ENTERING_WORLD") fire("PLAYER_LOGOUT") is("/reload keeps the first part", SlideReplayDB[#SlideReplayDB]:match("|(%d+:99:10)|"), "0:99:10")
on.SetOn("recording", false) W.log = nil fire("PLAYER_ENTERING_WORLD") fire("PVP_MATCH_COMPLETE", 1, 10) fire("UPDATE_BATTLEFIELD_SCORE")
is("switched off: no log in battlegrounds", W.log, nil) is("and no word", W.later, nil)
on.SetOn("recording", true) W.inst, W.now, W.state = nil, nil, nil
local small = #SlideReplayDB
-- The same file inside Slide UI: quiet until switched on, idle beside the small addon.
assert(loadfile("addon/SlideReplay/Replay.lua"))("SlideUI", {}) is("idle beside the small addon", SlideReplay, on)
SlideReplay, frames = nil, {}
assert(loadfile("addon/SlideReplay/Replay.lua"))("SlideUI", {}) on = SlideReplay
fire("ADDON_LOADED", "SlideUI") fire("PLAYER_LOGIN")
W.queue = nil fire("UPDATE_BATTLEFIELD_STATUS") W.queue = "ARENA" fire("UPDATE_BATTLEFIELD_STATUS")
is("without the app: no picture", bits(), "") is("and no recording", on.IsOn("recording"), false)
on.SetOn("phone", true) W.queue = nil fire("UPDATE_BATTLEFIELD_STATUS") W.queue = "ARENA" fire("UPDATE_BATTLEFIELD_STATUS")
is("switched on: marker", bits(), "100110" .. "100100110" .. "011011001")
on.SetOn("recording", true) fire("PVP_MATCH_COMPLETE") fire("UPDATE_BATTLEFIELD_SCORE")
is("ratings in its own file", #SlideUIDB == 1 and #SlideReplayDB, small)
-- Slide UI brings the same file along. It lies beside this folder in the shared repository.
local function read(path) local file = io.open(path) return file and file:read("*a") end
local theirs = read("../ui/SlideUI/Replay.lua")
if theirs then is("Slide UI has the same file", theirs == read("addon/SlideReplay/Replay.lua"), true) end
-- Slide UI there as well. Both files as they are, what WoW saves and loads in between, and either addon deleted.
do
    local kept, there, open = {}, nil, nil
    local VARIABLES = {SlideReplay = "SlideReplayOptions", SlideUI = "SlideUIOptions"}
    local function copy(value)
        if type(value) ~= "table" then return value end
        local new = {}
        for key, one in pairs(value) do new[key] = copy(one) end
        return new
    end
    local function play(...) -- log in with these addons
        there, frames, SlideReplay, SlideReplay_Open, SlashCmdList, SlideUIProfiles, SlideUI_Open = {}, {}, nil, nil, {}, {list = {}}, function() open = "Slide UI" end
        local ns = {module = function() end, FORMER = {appCommands = {}}}
        for _, name in ipairs({...}) do
            there[name] = true
            for _, file in ipairs(name == "SlideUI" and {"../ui/SlideUI/Replay.lua", "../ui/SlideUI/App.lua"} or {"addon/SlideReplay/Replay.lua", "addon/SlideReplay/Options.lua"}) do
                assert(loadfile(file))(name, ns)
            end
            _G[VARIABLES[name]] = copy(kept[name])
            fire("ADDON_LOADED", name)
        end
        fire("PLAYER_LOGIN")
        if there.SlideUI then ns.adoptReplay() end
        return SlideReplay.IsOn("recording"), SlideReplay.IsOn("phone")
    end
    local function choose(key, on)
        W.now = (W.now or 1800000000) + 10
        SlideReplay.SetOn(key, on)
    end
    local function quit()
        for name in pairs(there) do kept[name] = copy(_G[VARIABLES[name]]) end
    end
    local function both(name, on, phone, a, b) is(name, tostring(a) .. " " .. tostring(b), tostring(on) .. " " .. tostring(phone)) end
    both("Slide UI alone: off", false, false, play("SlideUI")) quit()
    both("the small one comes: it records", true, true, play("SlideReplay", "SlideUI"))
    SlashCmdList.SLIDEREPLAY("") is("the settings are in Slide UI", open, "Slide UI")
    choose("phone", false) quit()
    both("Slide UI deleted: goes on as it was", true, false, play("SlideReplay"))
    choose("phone", true) quit()
    both("Slide UI is back: what was chosen without it stays", true, true, play("SlideReplay", "SlideUI")) quit()
    both("the small one deleted: goes on as it was", true, true, play("SlideUI"))
    choose("phone", false) quit()
    both("the small one is back: what was chosen without it stays", true, false, play("SlideReplay", "SlideUI")) quit()
    play("SlideReplay") W.inst, W.log = "arena", nil fire("PLAYER_ENTERING_WORLD") is("the log is on without Slide UI", W.log, true) W.inst = nil
    play("SlideUI") W.inst, W.log = "arena", nil fire("PLAYER_ENTERING_WORLD") is("and without the small one", W.log, true) W.inst = nil
end
is("the same number as the app", read("addon/SlideReplay/SlideReplay.toc"):match("## Version: (%S+)"), read("CHANGELOG.md"):match("\n## (%d%S+)"))
os.exit(failed and 1 or 0)
