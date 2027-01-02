-- Quiet arenas: while a round runs, what doesn't help in it is gone. Back in the waiting room and after the round, but for the map.
local _, ns = ...
local readable = ns.readable

local function fighting()
    return select(2, IsInInstance()) == "arena" and readable(C_PvP.GetActiveMatchState()) == Enum.PvPMatchState.Engaged
end

ns.fighting = fighting

local gone = {} -- [frame] = true while its alpha is held at 0
local held = {} -- frames whose own addon keeps setting the alpha
local function dim(frame, hide)
    if hide then
        gone[frame] = true
        frame:SetAlpha(0)
    elseif gone[frame] then
        gone[frame] = nil
        frame:SetAlpha(1)
    end
end

-- In Solo Shuffle a death ends the round, so there is nothing to release for. In 2v2 and 3v3 there is: a ghost can watch.
hooksecurefunc("StaticPopup_Show", function(which)
    if which == "DEATH" and ns.db and ns.isOn("match") and C_PvP.IsSoloShuffle() then
        StaticPopup_Hide("DEATH")
    end
end)

-- The Chat module hides the game's own windows. Chattynator keeps fading its windows in, so it is answered each time.
-- Typing brings the chat back.
local tabless = {} -- tab bars hidden here
local function chat(hide)
    if ns.hideChat then
        ns.hideChat(hide)
    end
    hide = hide and not readable(ChatFrame1EditBox:HasFocus())
    for _, window in ipairs(ChattynatorHyperlinkHandler and {ChattynatorHyperlinkHandler:GetChildren()} or {}) do
        if hide and not held[window] then
            held[window] = true
            hooksecurefunc(window, "SetAlpha", function(self, alpha)
                if gone[self] and alpha ~= 0 then
                    self:SetAlpha(0)
                end
            end)
        end
        dim(window, hide)
        -- A tab with news shines through the alpha.
        local tabs = window.TabsBar
        if tabs and hide and tabs:IsShown() then
            tabless[tabs] = true
            tabs:Hide()
        elseif tabs and not hide and tabless[tabs] then
            tabless[tabs] = nil
            tabs:Show()
        end
    end
end

-- Its dots ignore the alpha, so the map has to be hidden for real.
local mapHidden = false
local function map(hide)
    -- The game may bring it back by itself, so what counts is whether it shows.
    if hide == mapHidden and not (hide and Minimap:IsShown()) or InCombatLockdown() and Minimap:IsProtected() then
        return
    end
    mapHidden = hide
    Minimap:SetShown(not hide)
end

-- The volume from before is kept in the saved settings, so a logout inside an arena doesn't leave voices muted.
local function muteDialog()
    local db = ns.db
    local mute = db.muteDialog and select(2, IsInInstance()) == "arena"
    local volume = tonumber(C_CVar.GetCVar("Sound_DialogVolume"))
    if mute and not db.dialogBefore and volume ~= 0 then
        db.dialogBefore = volume
        C_CVar.SetCVar("Sound_DialogVolume", "0")
    elseif not mute and db.dialogBefore then
        if volume == 0 then
            C_CVar.SetCVar("Sound_DialogVolume", tostring(db.dialogBefore))
        end
        db.dialogBefore = nil
    end
end

-- The name of the zone, with the lines that hang on it: high up in the world, small below "Select enemy healer" in arenas and
-- below the game's messages in battlegrounds, which stand below the countdown.
local function zoneText()
    local kind = select(2, IsInInstance())
    local arena = kind == "arena"
    local scale = (arena or kind == "pvp") and 0.65 or 1
    ZoneTextFrame:SetScale(scale)
    SubZoneTextFrame:SetScale(scale)
    ZoneTextFrame:ClearAllPoints()
    if kind == "pvp" then
        ZoneTextFrame:SetPoint("CENTER", UIErrorsFrame, "BOTTOM", 0, -14 / scale)
    elseif not arena then
        ZoneTextFrame:SetPoint("CENTER", UIParent, "TOP", 0, -110)
    elseif ns.healerPlace then
        ZoneTextFrame:SetPoint("CENTER", ns.healerPlace, "BOTTOM", 0, -24 / scale)
    else
        ZoneTextFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 125 / scale)
    end
end

ZoneTextFrame:HookScript("OnShow", zoneText) -- the question for the healer may have come since

-- As you come in the game says the name of the place once more, on a banner that would lie on that question. Once is enough.
if PvPObjectiveBannerFrame then
    local banner = PvPObjectiveBannerFrame
    local seat = ns.borrow(banner, function() return select(2, IsInInstance()) == "arena" and ns.healerPlace ~= nil end, function()
        banner:SetPoint("CENTER", ns.healerPlace, "BOTTOM", 0, -36 / banner:GetScale())
    end)
    banner:HookScript("OnShow", function()
        banner:SetScale(select(2, IsInInstance()) == "arena" and 0.65 or 1)
        seat()
        ZoneTextFrame:Hide()
        SubZoneTextFrame:Hide()
    end)
    local QUIET = 8 -- seconds: the game may say it again just after the banner has gone
    ns.nameSaid = -QUIET
    banner:HookScript("OnHide", function() ns.nameSaid = GetTime() end)
    for _, frame in ipairs({ZoneTextFrame, SubZoneTextFrame}) do
        frame:HookScript("OnShow", function()
            if banner:IsShown() or GetTime() - ns.nameSaid < QUIET then
                frame:Hide()
            end
        end)
    end
end

function ns.updateArena()
    muteDialog()
    zoneText()
    local db, on = ns.db, fighting()
    PetFrame:SetIgnoreParentAlpha(true)
    dim(PlayerFrame, on and db.hideOwnFrame and (ns.isOn("party") or ns.isOn("units"))) -- not without another one
    -- The rows below the target can't be reached one by one, so what holds them goes. The strongest buff is on its portrait.
    dim(TargetFrame.TargetFrameContent.TargetFrameContentContextual, on and db.hideTargetAuras)
    -- The game's round, wins and time. Match info has its own, so this follows that switch and not Clean arenas.
    dim(UIWidgetTopCenterContainerFrame, ns.isOn("match") and select(2, IsInInstance()) == "arena")
    chat(on and db.hideChat)
    map(db.hideMap and select(2, IsInInstance()) == "arena")
end

-- The tooltip ends where the action bars do, its health bar included, and stands on the damage meter while that shows. In
-- arenas it is small and faint.
local EDGE_GAP, HEALTH_BAR = 20, 10
function ns.tooltipSpot()
    local bottom = ns.barsBottom()
    local meter = DamageMeterSessionWindow1
    if meter and (ns.roundShown() or meter:IsVisible() and DamageMeter:GetAlpha() > 0) then
        local left, low, width, height = ns.rectOf(meter)
        if left and left + width > UIParent:GetWidth() - 60 and low < bottom + 60 then
            bottom = low + height + 8
        end
    end
    return -EDGE_GAP - ns.edgeTaken(), bottom + HEALTH_BAR
end
-- Open bags take that corner: then it stands on top of them, or beside them where they reach too high.
local TALLEST = 200
local function besideBags(x, y)
    local bags = SlideUIBags
    if not bags or not bags:IsVisible() then
        return x, y
    end
    local left, low, width, height = ns.rectOf(bags)
    local screen = UIParent:GetWidth()
    if left + width < screen + x - TALLEST or left > screen + x or low > y + TALLEST or low + height < y then
        return x, y
    elseif low + height + TALLEST < UIParent:GetHeight() then
        return x, low + height + 8
    end
    return left - screen - 8, y
end
local function seat(tooltip)
    local x, y = besideBags(ns.tooltipSpot())
    local scale = tooltip:GetScale()
    tooltip:ClearAllPoints()
    tooltip:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", x / scale, y / scale)
end
-- The damage meter comes with the first blow, often while the tooltip of the enemy already stands there: it goes up on top then. Bags
-- that open below it do the same.
local satOn, besideOpen
local function bagsOpen()
    return SlideUIBags ~= nil and SlideUIBags:IsVisible()
end
ns.every(0.1, function()
    if satOn and not ns.db.places.tooltip and GameTooltip:IsShown() and GameTooltip:GetAnchorType() == "ANCHOR_NONE" then
        local _, low = ns.tooltipSpot()
        if low > satOn + 1 or bagsOpen() and not besideOpen then
            satOn, besideOpen = math.max(low, satOn), bagsOpen()
            seat(GameTooltip)
        end
    end
end)
local function ownScale()
    return ns.isOn("tooltip") and ns.db.tooltipScale or 1
end
local quiet = false
hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tooltip)
    if tooltip ~= GameTooltip or not ns.db then
        return
    end
    satOn, besideOpen = select(2, ns.tooltipSpot()), bagsOpen()
    if ns.db.quietTooltip and select(2, IsInInstance()) == "arena" then
        quiet = true
        tooltip:SetScale(ownScale() * 0.8)
        tooltip:SetAlpha(0.6)
        seat(tooltip)
    elseif ns.isOn("tooltip") then
        seat(tooltip)
    else
        satOn = nil
    end
end)
-- During a round nothing about players and pets: what counts is on the frames.
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
    if tooltip == GameTooltip and ns.db and ns.db.quietTooltip and fighting() then
        tooltip:Hide()
    end
end)
GameTooltip:HookScript("OnHide", function(self)
    satOn = nil
    if quiet then
        quiet = false
        self:SetScale(ownScale())
        self:SetAlpha(1)
    end
end)

-- Whoever is low blinks on the party frames. Health is secret, so it only sets the alpha around the blinking.
local EDGE = 4
local blinks = {} -- [party frame] = the frame on top of it
local function newBlink(member)
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata(member:GetFrameStrata())
    frame:SetFrameLevel(member:GetFrameLevel() + 20)
    frame:SetAllPoints(member)
    local inner = CreateFrame("Frame", nil, frame)
    inner:SetAllPoints()
    local wash = ns.block(inner, "text")
    wash:SetAllPoints()
    wash:SetAlpha(0.3)
    for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
        local flat = side == "TOP" or side == "BOTTOM"
        local line = ns.block(inner, "text", "OVERLAY")
        line:SetPoint(flat and side .. "LEFT" or "TOP" .. side)
        line:SetPoint(flat and side .. "RIGHT" or "BOTTOM" .. side)
        line[flat and "SetHeight" or "SetWidth"](line, EDGE)
    end
    local blink = inner:CreateAnimationGroup()
    blink:SetLooping("BOUNCE")
    local fade = blink:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.15)
    fade:SetDuration(0.3)
    blink:Play()
    blinks[member] = frame
    return frame
end

local function updateBlinks()
    local db, sample = ns.db, ns.isSample()
    local on = db.partyLow and (sample or ns.forever or select(2, IsInInstance()) == "arena")
    for i = 1, 5 do
        local member = _G["CompactPartyFrameMember" .. i]
        local show = on and member ~= nil and member:IsVisible() and member.unit ~= nil
        local frame = member and (blinks[member] or show and newBlink(member))
        if frame then
            frame:SetShown(show)
            if show then
                frame:SetAlpha(sample and 1 or ns.lowAlpha(member.unit, db.lowPercent))
            end
        end
    end
end
ns.every(0.2, function()
    if ns.db then
        updateBlinks()
    end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PVP_MATCH_STATE_CHANGED")
events:RegisterEvent("PLAYER_TARGET_CHANGED")
events:SetScript("OnEvent", ns.updateArena)
ChatFrame1EditBox:HookScript("OnEditFocusGained", ns.updateArena)
ChatFrame1EditBox:HookScript("OnEditFocusLost", ns.updateArena)
ns.every(1, function()
    if ns.db and (next(gone) or mapHidden or select(2, IsInInstance()) == "arena") then
        ns.updateArena()
    end
end)
