-- Flat buffs at the minimap, faster loot and the questions the game asks although the answer is always yes.
local _, ns = ...
local readable = ns.readable

-- Several parts may ask for it. The game's list can't be hidden in a fight, but it can be faded.
local reasons, gone = {}, false
function ns.hideQuests(reason, on)
    reasons[reason] = on or nil
    local hide = next(reasons) ~= nil
    if not hide and not gone then
        return
    end
    ObjectiveTrackerFrame:SetAlpha(hide and 0 or 1)
    if not InCombatLockdown() then
        if hide then
            ObjectiveTrackerFrame:Hide()
        elseif gone then
            ObjectiveTrackerFrame:Show()
        end
        gone = hide
    end
end

-- The game lets everything blink that has less than half a minute left. In a fight that is nearly all of it, so only what lasts
-- long may, such as food or a flask. Its own numbers stay untouched: a changed one would run its code as this addon.
local LONG = 60
local function calmBlink(button)
    local busy = false
    hooksecurefunc(button, "SetAlpha", function()
        local lasts = button.buttonInfo and ns.readable(button.buttonInfo.duration)
        if not busy and not (lasts and lasts > LONG) then
            busy = true
            button:SetAlpha(1)
            busy = false
        end
    end)
end

local BELOW = 5 -- pixels from the icon to its time: the rim has three
local function flatBuffs(frame)
    for _, button in ipairs(frame.auraFrames) do
        if button.Icon and not button.isAuraAnchor and not button.flat then -- anchors have a frame of that name, not a picture
            button.flat = true
            calmBlink(button)
            button.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            local rim = ns.rim(button, button.Icon)
            if frame == DebuffFrame then -- a thin red line in place of the game's thick frame
                rim[1]:SetColorTexture(unpack(ns.COLORS.hostile))
                button.DebuffBorder:SetAlpha(0)
            end
            button.Duration:SetFont(ns.FONT, 11, "OUTLINE")
            -- The game hangs the time right on the icon, where our rim is, and gives the icon its size just before that.
            local busy = false
            local function fit()
                rim.fit()
                local point, icon, on = button.Duration:GetPoint(1)
                if not busy and readable(point) == "TOP" and on == "BOTTOM" then
                    busy = true
                    button.Duration:SetPoint(point, icon, on, 0, -ns.px(button, BELOW))
                    busy = false
                end
            end
            hooksecurefunc(button.Duration, "SetPoint", fit)
            table.insert(ns.boxes, fit)
            fit()
            -- The game rounds seconds down, so the last one is called 0 while the buff still works.
            hooksecurefunc(button, "UpdateDuration", function(_, left)
                left = ns.readable(left)
                if left and left > 0 and left < 90 then
                    button.Duration:SetFormattedText(SECOND_ONELETTER_ABBR, math.ceil(left))
                end
            end)
        end
    end
end

-- Buffs stand left of the minimap with the same upper edge, without it as far from the edges as the FPS. Debuffs below, equally
-- large. Without a buff they are in its place, level with the map: alone further down they look lost.
local GAP, MAP_GAP, DEBUFF_GAP = 20, 13, 16
local function put(frame, x, y)
    local point, _, _, oldX, oldY = frame:GetPoint(1)
    if point ~= "TOPRIGHT" or math.abs(oldX - x) > 0.5 or math.abs(oldY - y) > 0.5 then
        (frame.ClearAllPointsBase or frame.ClearAllPoints)(frame) -- not edit mode's versions, which remember who called
        ;(frame.SetPointBase or frame.SetPoint)(frame, "TOPRIGHT", UIParent, "TOPRIGHT", x, y)
    end
end

local function placeBuffs()
    local editing = EditModeManagerFrame and EditModeManagerFrame:IsShown()
    if editing and IsMouseButtonDown("LeftButton") or InCombatLockdown() and BuffFrame:IsProtected() then
        return
    end
    local right, down, wide, top = GAP, GAP, UIParent:GetWidth(), UIParent:GetHeight()
    local left, low, _, high = nil, nil, nil, nil
    if Minimap:IsVisible() then
        left, low, _, high = ns.rectOf(Minimap)
    end
    if left and left > wide * 0.75 and low > top / 2 then
        right, down = wide - left + MAP_GAP, top - low - high
    end
    -- The arrow that folds them takes room at the edge.
    local arrow = BuffFrame.CollapseAndExpandButton
    arrow:SetAlpha(0)
    arrow:EnableMouse(false)
    put(BuffFrame, arrow:GetWidth() - right, -down)
    local buffs, debuffs = BuffFrame.AuraContainer:GetScale(), DebuffFrame.AuraContainer:GetScale()
    local lowest = nil
    for _, button in ipairs(BuffFrame.auraFrames) do
        if button.Icon and not button.isAuraAnchor and button:IsShown() then
            local _, bottom = ns.rectOf(button)
            lowest = math.min(lowest or bottom or top, bottom or top)
        end
    end
    local scale = buffs / debuffs
    if math.abs(DebuffFrame:GetScale() - scale) > 0.001 then
        DebuffFrame:SetScale(scale)
    end
    put(DebuffFrame, -right / scale, (lowest and lowest - top - DEBUFF_GAP or -down) / scale)
end

-- The text of the chat ends where the action bars do. Below it is only the line to type in.
local function placeChat()
    if IsMouseButtonDown("LeftButton") then
        return
    end
    for _, window in ipairs(ChattynatorHyperlinkHandler and {ChattynatorHyperlinkHandler:GetChildren()} or {}) do
        local lines = window.ScrollingMessagesWrapper
        local _, bottom = nil, nil
        if lines and window:IsVisible() and window:GetNumPoints() == 1 then
            _, bottom = ns.rectOf(lines)
        end
        local up = bottom and ns.barsBottom() - bottom or 0
        if math.abs(up) > 0.5 and math.abs(up) < 80 then
            local point, to, on, x, y = window:GetPoint(1)
            window:SetPoint(point, to, on, x, y + up)
        end
    end
end

local function sayYes(which)
    C_Timer.After(0, function() -- the game may ask only after this event
        local _, dialog = StaticPopup_Visible(which)
        if dialog then
            dialog:GetButton1():Click()
        end
    end)
end

local function isFriend(guid)
    guid = readable(guid)
    return guid and (C_FriendList.IsFriend(guid) or IsGuildMember(guid) or C_BattleNet.GetAccountInfoByGUID(guid) ~= nil)
end

local ANSWERS = {
    LOOT_BIND_CONFIRM = function() sayYes("LOOT_BIND") end,
    CONFIRM_LOOT_ROLL = function() sayYes("CONFIRM_LOOT_ROLL") end,
    PARTY_INVITE_REQUEST = function(_, _, _, _, _, _, _, guid)
        if isFriend(guid) then
            sayYes("PARTY_INVITE")
        end
    end,
    RESURRECT_REQUEST = function(name)
        if not readable(UnitAffectingCombat(name)) then
            for _, which in ipairs({"RESURRECT", "RESURRECT_NO_SICKNESS", "RESURRECT_NO_TIMER"}) do
                sayYes(which)
            end
        end
    end,
    CONFIRM_SUMMON = function()
        if ns.db.everydaySummon and not InCombatLockdown() then
            sayYes("CONFIRM_SUMMON")
        end
    end,
}

local function answer()
    local events = CreateFrame("Frame")
    for event in pairs(ANSWERS) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event, ...)
        if ns.db.everydayYes or event == "CONFIRM_SUMMON" then
            ANSWERS[event](...)
        end
    end)
    if LFDRoleCheckPopup then -- not in WoW Forever
        LFDRoleCheckPopup:HookScript("OnShow", function()
            if ns.db.everydayYes then
                LFDRoleCheckPopupAcceptButton:Click()
            end
        end)
    end
end

-- At a merchant: junk goes, and what is broken gets repaired with your own money.
-- What belongs to a gear set stays, and so does what lies in a bag the game itself sells nothing from. kept: there is some.
local function junk()
    local list, worth, kept, sets = {}, 0, false, ns.gearSets()
    for bag = 0, NUM_BAG_SLOTS do
        local spared = ns.sparesJunk(bag)
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local grey = info and info.quality == Enum.ItemQuality.Poor and not info.hasNoValue and not info.isLocked
            if grey and (spared or sets[bag] and sets[bag][slot]) then
                kept = true
            elseif grey then
                list[#list + 1] = {bag, slot}
                worth = worth + (select(11, C_Item.GetItemInfo(info.itemID)) or 0) * info.stackCount
            end
        end
    end
    return list, worth, kept
end

local function sell()
    local list, worth, kept = junk()
    if #list == 0 then
        return
    end
    if C_MerchantFrame.IsSellAllJunkEnabled() and not kept then
        C_MerchantFrame.SellAllJunkItems()
    else
        for _, place in ipairs(list) do
            C_Container.UseContainerItem(place[1], place[2])
        end
    end
    ns.tell("Junk sold", "+ " .. GetMoneyString(worth))
end

local function repair()
    local cost, needed = GetRepairAllCost()
    if CanMerchantRepair() and needed and cost > 0 and cost <= GetMoney() then
        RepairAllItems()
        ns.tell("Repaired", "- " .. GetMoneyString(cost))
    end
end

local function trade()
    local events = CreateFrame("Frame")
    events:RegisterEvent("MERCHANT_SHOW")
    events:SetScript("OnEvent", function()
        if ns.db.everydaySell then
            sell()
        end
        if ns.db.everydayRepair then
            repair()
        end
    end)
end

-- Red texts at the top say what you see anyway. These few stay.
local ERRORS = {}
for _, name in ipairs({"ERR_INV_FULL", "ERR_QUEST_LOG_FULL", "ERR_PET_SPELL_DEAD", "ERR_NOT_ENOUGH_MONEY"}) do
    if _G[name] then
        ERRORS[_G[name]] = true
    end
end

local AGAIN = 3 -- seconds before the same text comes again, however often you press
local ANSWER = 1.5 -- and how long after a click on an item the game may answer
local group = {}
local function calmErrors()
    local said = {}
    function group.errors()
        UIErrorsFrame[ns.db.everydayErrors and "UnregisterEvent" or "RegisterEvent"](UIErrorsFrame, "UI_ERROR_MESSAGE")
    end
    -- A spell at the mouse that wants an item, such as Disenchant, and a queue you can't join: why it doesn't work is said nowhere else.
    local aimed = 0
    function ns.awaitAnswer()
        aimed = GetTime()
    end
    ns.every(0.1, function()
        if SpellCanTargetItem() or SpellCanTargetItemID() or PVEFrame and PVEFrame:IsShown() and not InCombatLockdown() then
            aimed = GetTime()
        end
    end)
    local events = CreateFrame("Frame")
    events:RegisterEvent("UI_ERROR_MESSAGE")
    events:SetScript("OnEvent", function(_, _, _, message)
        message = readable(message)
        local shown = message == ERR_PET_SPELL_DEAD and ns.isOn("pet") -- as an icon
        if ns.db.everydayErrors and message and (ERRORS[message] or GetTime() - aimed < ANSWER) and not shown and GetTime() - (said[message] or 0) > AGAIN then
            said[message] = GetTime()
            UIErrorsFrame:AddMessage(message, 1, 0.3, 0.3)
        end
    end)
end

-- Whether this bar of the game stays away: experience, honor and reputation have lines of their own, see Experience.lua. Without
-- those your honor still isn't what you look for in the middle of a match.
function ns.ownExperience(container)
    local shown, kinds, place = container.shownBarIndex, StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum, select(2, IsInInstance())
    if not shown then
        return false
    elseif ns.isOn("experience") then
        return shown == kinds.Experience or shown == kinds.Reputation or shown == kinds.Honor
    end
    return shown == kinds.Honor and (place == "pvp" or place == "arena")
end

-- The game's bag bar lies in front of our frames and takes the mouse from them, unseen too. As long as one of them stands on it,
-- it neither shows nor hears a click; the key for the bags still works.
local BAG_BUTTONS = {"MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot",
    "CharacterReagentBag0Slot", "KeyRingButton", "BagBarExpandToggle"}
local onBags, covered, fading, single, tight = {}, false, false, false, false
local function bagBar() -- with our bags only the one button is left of it
    return single and MainMenuBarBackpackButton or BagsBar
end
local function clearBags()
    local over = false
    local left, low, wide, high = ns.rectOf(bagBar())
    for _, one in ipairs(left and onBags or {}) do
        if one.shown() then
            local x, y, width, height = ns.rectOf(one.anchor)
            over = over or x ~= nil and x < left + wide and left < x + width and y < low + high and low < y + height
        end
    end
    if over == covered then
        return
    end
    covered = over
    for _, name in ipairs(BAG_BUTTONS) do
        if _G[name] then
            _G[name]:EnableMouse(not over)
        end
    end
    if not fading then
        BagsBar:SetAlpha(over and 0 or 1)
    end
end

function ns.overBags(anchor, shown)
    if BagsBar and #onBags == 0 then
        ns.every(0.25, clearBags)
    end
    onBags[#onBags + 1] = {anchor = anchor, shown = shown}
end

-- The game's menu and bags keep their own icons, which everybody knows. Only the boxes behind those of the menu go, by alpha: the
-- buttons draw themselves anew with every window that opens, and one picture missing would stop the window as well.
local MENU_BUTTONS = {"Character", "Profession", "PlayerSpells", "Talent", "Spellbook", "Scribe", "Achievement", "Legacy", "QuestLog", "Housing",
    "Guild", "LFD", "Collections", "EJ", "Help", "Store", "MainMenu"}
local function dressMenu()
    for _, name in ipairs(MENU_BUTTONS) do
        local button = _G[name .. "MicroButton"]
        if button then
            button.Background:SetAlpha(0)
            button.PushedBackground:SetAlpha(0)
        end
    end
end

-- The menu swells like a dock, away from the edge of the screen it lies at. Its buttons go back to the very points the game gave them.
local function waveMenu()
    if not (MicroMenu and MicroMenu.Layout) then
        return
    end
    local row = {on = MicroMenu, inside = UIParent, edge = 2}
    function row.may()
        return not (EditModeManagerFrame and EditModeManagerFrame:IsShown())
    end
    function row.read()
        local left, low, wide, high = ns.rectOf(MicroMenu)
        local flat, icons = wide >= high, {}
        row.along = flat and "x" or "y"
        if flat then
            row.away = low + high / 2 < UIParent:GetHeight() / 2 and "up" or "down"
        else
            row.away = left + wide / 2 > UIParent:GetWidth() / 2 and "left" or "right"
        end
        local onLeft, onLow = MicroMenu:GetRect()
        for _, name in ipairs(MENU_BUTTONS) do
            local button = _G[name .. "MicroButton"]
            if button and button:IsShown() and button:GetParent() == MicroMenu then
                local x, y, w, h = button:GetRect()
                icons[#icons + 1] = {frame = button, x = x - onLeft + w / 2, y = y - onLow + h / 2, wide = w, high = h, point = {button:GetPoint()}}
            end
        end
        return icons
    end
    function row.rest(icons)
        for _, one in ipairs(icons) do
            one.frame:ClearAllPoints()
            one.frame:SetPoint(unpack(one.point))
        end
    end
    local wave = ns.wave(row)
    for _, name in ipairs(MENU_BUTTONS) do
        if _G[name .. "MicroButton"] then
            _G[name .. "MicroButton"]:HookScript("OnEnter", wave.come)
        end
    end
    hooksecurefunc(MicroMenu, "Layout", wave.fresh)
end

local FEW = 5 -- free slots: from here on the bag warns, as a few things often come at once
local function dressBags()
    local pack = MainMenuBarBackpackButton
    single = ns.isOn("bags") -- there the bags themselves are in the window
    if single then
        local attic = CreateFrame("Frame")
        attic:Hide()
        for i = 2, #BAG_BUTTONS do
            if _G[BAG_BUTTONS[i]] then
                _G[BAG_BUTTONS[i]]:SetParent(attic)
            end
        end
        -- WoW Forever draws a line between any two of them, and anew with every change.
        local function clearLines()
            for _, key in ipairs({"HorizontalDividersPool", "VerticalDividersPool"}) do
                if BagsBar[key] then
                    for line in BagsBar[key]:EnumerateActive() do
                        line:SetAlpha(0)
                    end
                end
            end
        end
        if BagsBar.UpdateDividers then
            hooksecurefunc(BagsBar, "UpdateDividers", clearLines)
            clearLines()
        end
    end
    -- How many slots are free, in front of the icon. With few left the number moves into a gold dot, which says "!" once the bags are full.
    pack.FreeSlots:SetAlpha(0)
    local top = CreateFrame("Frame", nil, pack)
    top:SetAllPoints()
    top:SetFrameLevel(pack:GetFrameLevel() + 10)
    local free = ns.text(top, 15, "text", "OUTLINE")
    free:SetPoint("BOTTOMRIGHT", -1, 1)
    local mark = ns.goldDot(top, 20)
    mark:SetPoint("CENTER", pack, 15, 15)
    pack.mark = mark
    local function count()
        local many, all = 0, 0
        for bag = 0, NUM_BAG_SLOTS do
            local slots, kind = C_Container.GetContainerNumFreeSlots(bag)
            if kind == 0 then -- not those for arrows or herbs only
                many, all = many + slots, all + C_Container.GetContainerNumSlots(bag)
            end
        end
        tight = many <= FEW and all > 0
        free:SetText(many)
        free:SetShown(not tight)
        mark.say(many == 0 and "!" or many)
        mark:SetShown(tight)
    end
    count()
    pack:HookScript("OnEnter", function()
        local one = tight and ns.cheapest()
        if one and GameTooltip:IsOwned(pack) then
            GameTooltip:AddLine("Worth the least: " .. one.info.itemName .. ", " .. GetMoneyString(one.worth), 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    top:RegisterEvent("BAG_UPDATE_DELAYED")
    top:RegisterEvent("PLAYER_ENTERING_WORLD")
    top:SetScript("OnEvent", count)
end

-- They fade with the action bars. If you want that, the bag bar and experience only show with the mouse on them. The menu stays faint:
-- nobody finds what isn't there.
local LINGER, MENU = 0.1, 0.4
local function fadeCorners()
    local corners = {}
    fading = true
    for _, name in ipairs({"MicroMenuContainer", "BagsBar", "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer"}) do
        if _G[name] then
            local low = name == "MicroMenuContainer" and MENU or 0
            corners[#corners + 1] = {frame = _G[name], alpha = low, low = low, left = 0}
            _G[name]:SetAlpha(low)
        end
    end
    for _, bar in pairs({MicroMenu or false, BagsBar or false}) do -- only WoW Forever puts a frame around them
        for _, name in ipairs({"BorderArt", "BackgroundArt"}) do
            if bar and type(bar[name]) == "table" then
                bar[name]:SetAlpha(0)
            end
        end
    end
    local since, moving = 0, false
    CreateFrame("Frame"):SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if not moving and since < 0.1 then
            return
        end
        elapsed, since, moving = moving and since or math.min(since, 0.02), 0, false
        local editing = EditModeManagerFrame and EditModeManagerFrame:IsShown()
        local faint = ns.barsFaint()
        for _, corner in ipairs(corners) do
            local gone = covered and corner.frame == BagsBar or ns.ownExperience(corner.frame)
            local shows = editing or not gone and (not ns.db.everydayCorners and faint == 1 or (corner.frame == BagsBar and bagBar() or corner.frame):IsMouseOver())
            corner.left = shows and not ns.ownExperience(corner.frame) and LINGER or corner.left - elapsed
            local low = gone and 0 or math.max(corner.low, ns.db.everydayCorners and 0 or faint, ns.isShowing() and ns.FAINT or 0)
            if tight and corner.frame == BagsBar and not gone and not ns.isShowing() and not InCombatLockdown() then
                low = 1
            end
            local goal = corner.left > 0 and 1 or low
            corner.alpha = corner.alpha + Clamp(goal - corner.alpha, -elapsed / ns.FADE, elapsed / ns.FADE)
            moving = moving or corner.alpha ~= goal or corner.left > 0 and corner.left < LINGER
            if corner.frame:GetAlpha() ~= corner.alpha then
                corner.frame:SetAlpha(corner.alpha)
            end
        end
    end)
end

-- Faster loot needs the game's own auto loot. Once, so whoever switches that off in the game's options keeps it off.
local function autoLoot()
    if not ns.db.everydayLoot then
        ns.restoreCVars("everyday", "autoLootDefault")
        ns.saved.autoLoot = nil
    elseif not ns.saved.autoLoot then
        ns.saved.autoLoot = true
        if not GetCVarBool("autoLootDefault") then
            ns.setCVar("everyday", "autoLootDefault", "1")
        end
    end
end

-- Need or greed and "You receive" come where the action bars of the game would end, which is on top of ours. They grow upwards
-- beside the bars, small enough that four of them stay below the target. Where the bars reach too far, above meter and tooltip.
local POPUP, METER, BETWEEN = 0.7, 306, 8 -- METER: how much the damage meter takes at the right, at least
local function meterTakes()
    local meter = DamageMeterSessionWindow1
    local left, low = ns.rectOf(meter and meter:IsVisible() and meter or UIParent)
    local wide = UIParent:GetWidth()
    return left and left > wide / 2 and low < 300 and math.max(METER, wide - left + 8) or METER
end
-- One made up, for the preview.
local function newRoll(parent)
    local roll = ns.box(CreateFrame("Frame", nil, parent), "panel")
    roll:SetPoint("BOTTOM")
    roll:SetSize(280, 62)
    local icon = ns.flatIcon(roll, 42)
    icon:SetPoint("LEFT", 10, 0)
    icon.art:SetTexture("Interface\\Icons\\INV_Sword_39")
    local name, choice = ns.text(roll, 14), ns.text(roll, 12, "soft")
    name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -3)
    name:SetText("Blade of the first dawn")
    name:SetTextColor(0.78, 0.47, 1)
    choice:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 10, 4)
    choice:SetText("Need     Greed     Pass")
    return roll
end
local function placeRolls()
    local anchor = ns.anchor("rolls", "Loot", 0, 0, 280, 300)
    function anchor.home()
        local half = 140 * ns.db.rollsScale
        local x = math.max(392, ns.barsRight() + 8 + half)
        if x + half > UIParent:GetWidth() / 2 - meterTakes() then
            local right, low = ns.tooltipSpot()
            return "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", right, low + 98
        end
        return "BOTTOM", UIParent, "BOTTOM", x, ns.barsBottom()
    end
    local fit, busy, sample = anchor.fit, false, nil
    function anchor.fit(...)
        fit(...)
        local on = ns.isSample("rolls") and not ns.isUnlocked()
        sample = sample or on and newRoll(anchor.body)
        if sample then
            sample:SetShown(on)
            anchor.place()
        end
        -- Four of them would fit, one is there.
        local free = on and anchor:GetHeight() - sample:GetHeight() * anchor.body:GetScale() or 0
        anchor:SetHitRectInsets(0, 0, free, 0)
        anchor.handle:SetPoint("TOPLEFT", 0, -free)
        for i = 1, NUM_GROUP_LOOT_FRAMES or 4 do
            local roll = _G["GroupLootFrame" .. i]
            if roll then
                roll:SetScale(ns.db.rollsScale)
            end
        end
    end
    anchor.fit()
    anchor.place()
    for _, frame in ipairs({GroupLootContainer or false, AlertFrame or false}) do
        if frame then
            local function put()
                if not busy then
                    busy = true
                    anchor.place() -- the bars may have moved
                    frame:ClearAllPoints()
                    frame:SetPoint("BOTTOM", anchor, "BOTTOM")
                    busy = false
                end
            end
            hooksecurefunc(frame, "SetPoint", put) -- the game lines it up again with everything else down there
            put()
        end
    end
    -- The game leaves half a roll free between two of them. Who is gone leaves its place empty, or you would click the wrong one.
    if GroupLootContainer_Update then
        hooksecurefunc("GroupLootContainer_Update", function(container)
            local high = 0
            for i = 1, container.maxIndex or 0 do
                local roll = container.rollFrames[i]
                if roll then
                    roll:ClearAllPoints()
                    roll:SetPoint("BOTTOM", container, "BOTTOM", 0, high / roll:GetScale())
                end
                roll = roll or GroupLootFrame1
                high = high + roll:GetHeight() * roll:GetScale() + BETWEEN
            end
            if high > 0 then
                container:SetHeight(high)
            end
        end)
    end
    if AlertFrame then
        hooksecurefunc(AlertFrame, "AddAlertFrame", function(_, popup) popup:SetScale(POPUP * ns.db.rollsScale) end)
    end
end

-- The game asks for the word before something good is gone for ever. The button stays yours to press.
local function wordThere()
    for _, which in ipairs({"DELETE_GOOD_ITEM", "DELETE_GOOD_QUEST_ITEM"}) do
        local _, dialog = StaticPopup_Visible(which)
        if dialog then
            dialog:GetEditBox():SetText(DELETE_ITEM_CONFIRM_STRING)
            dialog:GetEditBox():ClearFocus() -- or the next Enter would do it
        end
    end
end

-- Some can only be left after a moment, and a ride in a vehicle not at all.
local TRIES = 6
local function noFilm()
    ns.every(0.5, function(ticker)
        if ns.watching() then
            ns.skipFilm()
        else
            ticker:Cancel()
        end
    end, TRIES)
end

local function watch()
    local events = CreateFrame("Frame")
    for _, event in ipairs({"DELETE_ITEM_CONFIRM", "CINEMATIC_START", "PLAY_MOVIE"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event)
        if event == "DELETE_ITEM_CONFIRM" then
            if ns.db.everydayDelete then
                C_Timer.After(0, wordThere)
            end
        elseif ns.db.everydayFilms and not IsShiftKeyDown() then
            noFilm()
        end
    end)
end

-- The glow over everything, the grey of death and the haze of some spells.
local function calmScreen()
    for _, cvar in ipairs({"ffxGlow", "ffxDeath", "ffxNether"}) do
        if ns.db.everydayCalm then
            ns.setCVar("everyday", cvar, "0")
        else
            ns.restoreCVars("everyday", cvar)
        end
    end
end

-- The glitter on a body with loot, which the game leaves out with most graphics settings. Changing those takes it away again.
local SPARKLE = "outlineModeShowLootEffectWhenDisabled"
local function sparkle()
    if not C_CVar.GetCVar(SPARKLE) then
        return
    elseif not ns.db.everydaySparkle then
        ns.restoreCVars("everyday", SPARKLE)
    elseif C_CVar.GetCVar(SPARKLE) ~= "1" then
        ns.setCVar("everyday", SPARKLE, "1")
    end
end

-- The quest list: a fine line in place of the golden banners, our arrow to fold it, flat bars.
local function dressBar(own)
    local bar = own and own.Bar
    if not bar or bar.edge then
        return
    end
    for _, key in ipairs({"BorderLeft", "BorderMid", "BorderRight", "BarFrame", "BarFrame2", "BarFrame3", "IconBG", "BarBG"}) do
        if bar[key] then
            bar[key]:SetTexture(nil)
        end
    end
    bar.edge = {}
    ns.surface(bar)
    ns.back(bar.edge, bar)
    bar.edge.rim:ClearAllPoints()
    bar.edge.rim:SetPoint("TOPLEFT", -2, 2)
    bar.edge.rim:SetPoint("BOTTOMRIGHT", 2, -2)
end

-- The game's own icon in front of each headline: those of its menu, on the quests those of its map.
local ICONS = {ObjectiveTrackerFrame = "UI-HUD-MicroMenu-Questlog-Up", AchievementObjectiveTracker = "UI-HUD-MicroMenu-Achievements-Up",
    ProfessionsRecipeTracker = "UI-HUD-MicroMenu-Professions-Up", InitiativeTasksObjectiveTracker = "UI-HUD-MicroMenu-Housing-Up",
    MonthlyActivitiesObjectiveTracker = "UI-HUD-MicroMenu-AdventureGuide-Up", AdventureObjectiveTracker = "UI-HUD-MicroMenu-AdventureGuide-Up",
    ScenarioObjectiveTracker = "UI-HUD-MicroMenu-Groupfinder-Up", QuestObjectiveTracker = "QuestNormal",
    CampaignQuestObjectiveTracker = "Quest-Campaign-Available", WorldQuestObjectiveTracker = "worldquest-tracker-questmarker",
    BonusObjectiveTracker = "Bonus-Objective-Star"}
local ICON_ROOM = 25
local function addIcon(list, head)
    local atlas = ICONS[list:GetName() or ""]
    local info = atlas and C_Texture.GetAtlasInfo(atlas)
    if not info then
        return
    end
    -- Those of the menu have air around them, the others are only as large as the drawing.
    local high = atlas:find("MicroMenu", 1, true) and 32 or 18
    local icon = head:CreateTexture(nil, "ARTWORK")
    icon:SetAtlas(atlas)
    icon:SetSize(high * info.width / info.height, high)
    icon:SetPoint("CENTER", head, "LEFT", 6 + ICON_ROOM / 2 - 2, 0)
    head.Text:ClearAllPoints()
    head.Text:SetPoint("LEFT", 7 + ICON_ROOM, 0)
    head.Text:SetWidth(head.Text:GetWidth() - ICON_ROOM)
end

local lists = {}
local function dressList(list)
    local head = list and list.Header
    if not head or lists[head] then
        return
    end
    lists[head] = true
    head.Background:SetTexture(nil) -- the game brings its alpha back
    head.Text:SetTextColor(unpack(ns.COLORS.text))
    addIcon(list, head)
    local line = ns.block(head, "soft", "BACKGROUND")
    line:SetPoint("BOTTOMLEFT", 6, 1)
    line:SetPoint("BOTTOMRIGHT", 0, 1)
    line:SetHeight(1)
    line:SetAlpha(0.5)
    local fold = head.MinimizeButton
    for _, art in ipairs({fold:GetNormalTexture(), fold:GetPushedTexture(), fold:GetHighlightTexture()}) do
        art:SetAlpha(0)
    end
    local arrow = ns.sign(CreateFrame("Frame", nil, fold), "play", 14)
    arrow:GetParent():SetAllPoints()
    arrow:SetPoint("CENTER")
    ns.grows(fold, function(scale) arrow:SetScale(scale) end)
    ns.setArrow(arrow, not list.isCollapsed)
    hooksecurefunc(head, "SetCollapsed", function(_, folded) ns.setArrow(arrow, not folded) end)
    if list.GetProgressBar then
        hooksecurefunc(list, "GetProgressBar", function(self, key) dressBar(self.usedProgressBars[key]) end)
        for _, bar in pairs(list.usedProgressBars or {}) do
            dressBar(bar)
        end
    end
end

-- What stands in it besides quests: the stage of a dungeon, raid, scenario or delve, a key with its time, proving grounds, a quest that
-- comes by itself, timers, spells and items. The words and icons stay, their art gives way to a shade that runs out to the right. The game
-- puts new pictures into the same textures with every kind of scenario, and shows and hides them, so only their alpha is ours.
local seen = setmetatable({}, {__mode = "k"}) -- what is dressed already, as the game's frames better get no field of ours
local function isNew(frame)
    local new = frame ~= nil and not seen[frame]
    if new then
        seen[frame] = true
    end
    return new
end

-- moves: an animation of the game brings the alpha back, so the picture itself goes.
local function clear(frame, keep, moves)
    for _, region in ipairs({frame:GetRegions()}) do
        if region:GetObjectType() == "Texture" and not (keep and tContains(keep, region)) then
            region:SetAlpha(0)
            if moves then
                region:SetTexture(nil)
            end
        end
    end
end

local function newShade(frame, on, left, top, right, bottom)
    local shade = CreateFrame("Frame", nil, frame)
    shade:SetFrameLevel(math.max(frame:GetFrameLevel() - 1, 0))
    shade:SetPoint("TOPLEFT", on, left, top)
    shade:SetPoint("BOTTOMRIGHT", on, right, bottom)
    local dark = shade:CreateTexture(nil, "BACKGROUND")
    dark:SetAllPoints()
    dark:SetColorTexture(1, 1, 1)
    dark:SetGradient("HORIZONTAL", CreateColor(0.02, 0.03, 0.05, 0.8), CreateColor(0.02, 0.03, 0.05, 0))
    local line = ns.block(shade, "lightblue", "BORDER")
    line:SetPoint("TOPLEFT")
    line:SetPoint("BOTTOMLEFT")
    line:SetWidth(2)
    return shade
end

local function flatBar(bar, color)
    clear(bar, {bar:GetStatusBarTexture()})
    ns.surface(bar)
    if color then
        bar:SetStatusBarColor(unpack(ns.COLORS[color]))
    end
    local edge = {}
    ns.back(edge, bar)
    edge.rim:ClearAllPoints()
    edge.rim:SetPoint("TOPLEFT", -2, 2)
    edge.rim:SetPoint("BOTTOMRIGHT", 2, -2)
end

local function flatIcon(button, icon)
    for _, art in ipairs({button:GetNormalTexture(), button:GetPushedTexture()}) do
        art:SetAlpha(0)
    end
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ns.rim(button, icon)
end

-- A button with a list that opens beside it: the powers of Torghast and the challenges of a delve.
local function dressPowers(button)
    if not isNew(button) then
        return
    end
    local arrow = button.Arrow
    clear(button, {arrow})
    if button.ThemeOverlay then
        hooksecurefunc(button.ThemeOverlay, "SetVertexColor", function(self) self:SetAlpha(0) end)
    end
    local on = newShade(button, button, 14, -6, -14, 6)
    button:HookScript("OnEnter", function() on:SetAlpha(1) end)
    button:HookScript("OnLeave", function() on:SetAlpha(0.8) end)
    on:SetAlpha(0.8)
    if button.List then
        clear(button.List)
        ns.glassBehind(button.List)
    end
end

-- A bar the game shows for a while and then somewhere else again, where it has to be its own: seen[bar](false) gives it back.
local BARE = {"BG", "BGLeft", "BGRight", "BGCenter", "BorderLeft", "BorderRight", "BorderCenter", "BackgroundGlow", "BarBackground", "LeftLine", "RightLine"}
local function lend(widget, bar, from, to)
    if isNew(bar) then
        local edge = {}
        ns.back(edge, bar)
        for piece, out in pairs({[edge.rim] = 2, [edge.back] = 1}) do
            piece:ClearAllPoints()
            piece:SetPoint("TOPLEFT", from or bar, -out, out)
            piece:SetPoint("BOTTOMRIGHT", to or bar, out, -out)
        end
        seen[bar] = function(flat)
            for _, key in ipairs(BARE) do
                if bar[key] then
                    bar[key]:SetAlpha(flat and 0 or 1)
                end
            end
            edge.rim:SetShown(flat)
            edge.back:SetShown(flat)
        end
        hooksecurefunc(widget, "OnReset", function() seen[bar](false) end)
    end
    seen[bar](true)
end

-- What the game builds from pieces of its own: headers in delves and many scenarios, bars with a number or a time, the points of two
-- sides, a base being taken. It fills them anew with every change. What is a picture and no bar stays as it is.
local function dressWidget(widget)
    if widget.HeaderText and widget.Frame then
        if isNew(widget) then
            newShade(widget, widget.Frame, 4, -4, -4, 4)
            if widget.TimerBar then
                flatBar(widget.TimerBar)
            end
            local function again()
                clear(widget) -- a new colour may bring the alpha back
                widget.HeaderText:SetTextColor(unpack(ns.COLORS.text))
                if widget.TimerBar then
                    ns.surface(widget.TimerBar)
                    widget.TimerBar:SetStatusBarColor(unpack(ns.COLORS.lightblue))
                end
            end
            hooksecurefunc(widget, "Setup", again)
            again()
        end
    elseif widget.LeftBar and widget.LeftBar.BorderCenter then
        lend(widget, widget.LeftBar)
        lend(widget, widget.RightBar)
    elseif widget.BarBackground and widget.NeutralBar then
        lend(widget, widget, widget.LeftBar, widget.RightBar)
    elseif widget.Bar and widget.Bar.BorderCenter then
        lend(widget, widget.Bar)
    end
end

local function dressWidgets(container)
    if container and isNew(container) then
        local function all()
            for _, widget in pairs(container.widgetFrames or {}) do
                dressWidget(widget)
            end
        end
        hooksecurefunc(container, "UpdateWidgetLayout", all)
        all()
    end
end

local function dressStage(stage)
    stage.GlowTexture:SetTexture(nil)
    local shade = newShade(stage, stage, 4, -6, 32, 10)
    local function again()
        clear(stage)
        shade:SetShown(stage.NormalBG:IsShown())
        for _, text in ipairs({stage.Stage, stage.CompleteLabel, stage.Name}) do
            text:SetTextColor(unpack(ns.COLORS.text))
        end
    end
    hooksecurefunc(stage, "UpdateStageBlock", again)
    hooksecurefunc(stage, "UpdateWidgetRegistration", again)
    again()
    dressWidgets(stage.WidgetContainer)
end

local function dressKey(key)
    clear(key)
    newShade(key, key, 14, -10, 0, 0)
    flatBar(key.StatusBar, "lightblue")
    key.Level:SetTextColor(unpack(ns.COLORS.text))
    local function affixes()
        for affix in key.affixPool:EnumerateActive() do
            if isNew(affix) then
                affix.Border:SetAlpha(0)
                ns.rounded({affix.Portrait}, true)
                local ring = ns.ring(affix, 24)
                ns.tint(ring, ns.COLORS.edge)
                ring:Show()
            end
        end
    end
    hooksecurefunc(key, "SetUpAffixes", affixes)
    affixes()
    -- The key goes up by three with two fifths of the time left, by two with one fifth. The bar runs empty to the left.
    local bar, goals = key.StatusBar, {{0.4, "+3"}, {0.2, "+2"}}
    local over = CreateFrame("Frame", nil, bar)
    over:SetAllPoints()
    for _, goal in ipairs(goals) do
        local mark = ns.block(over, "dark", "OVERLAY")
        mark:SetSize(2, bar:GetHeight())
        mark:SetPoint("LEFT", bar:GetWidth() * goal[1] - 1, 0)
    end
    local text = ns.text(key, 12, "text", "OUTLINE")
    text:SetPoint("BOTTOMLEFT", key.TimeLeft, "BOTTOMRIGHT", 10, 1)
    local function chest(_, elapsed)
        local most = ns.readable(key.timeLimit)
        elapsed = ns.readable(elapsed)
        local now
        for _, goal in ipairs(most and elapsed and goals or {}) do
            local left = math.floor(most - elapsed - most * goal[1])
            if left >= 0 then
                now = ("%s  %d:%02d"):format(goal[2], left / 60, left % 60)
                break
            end
        end
        text:SetText(now or "")
    end
    hooksecurefunc(key, "UpdateTime", chest)
end

local function dressGrounds(grounds)
    clear(grounds, {grounds.MedalIcon})
    clear(grounds.CountdownAnimFrame, nil, true)
    newShade(grounds, grounds, -1, -4, 32, 4)
    flatBar(grounds.StatusBar, "lightblue")
    for _, text in ipairs({grounds.WaveLabel, grounds.ScoreLabel}) do
        text:SetTextColor(unpack(ns.COLORS.text))
    end
end

local function dressRewards(toast)
    if isNew(toast) then
        clear(toast, nil, true)
    end
end

local function dressParts(list)
    if list.GetTimerBar then
        local function timers()
            for _, timer in pairs(list.usedTimerBars or {}) do
                if isNew(timer) then
                    flatBar(timer.Bar, "lightblue")
                end
            end
        end
        hooksecurefunc(list, "GetTimerBar", timers)
        timers()
    end
    if list.GetRightEdgeFrame then
        local function items()
            for _, button in pairs(list.usedRightEdgeFrames or {}) do
                if button.icon and button.Glow and isNew(button) then
                    flatIcon(button, button.icon)
                end
            end
        end
        hooksecurefunc(list, "GetRightEdgeFrame", items)
        items()
    end
    if list.LayoutBlock then
        hooksecurefunc(list, "LayoutBlock", function(_, block)
            local quest = block.Contents
            if quest and quest.QuestIconBg and isNew(block) then
                clear(quest, {quest.Exclamation, quest.QuestionMark, quest.Shine, quest.IconShine})
                newShade(quest, quest, 14, -4, 0, 4)
            end
        end)
    end
    if list.AddSpells and list.spellFramePool then
        hooksecurefunc(list, "AddSpells", function()
            for spell in list.spellFramePool:EnumerateActive() do
                if isNew(spell) then
                    flatIcon(spell.SpellButton, spell.SpellButton.Icon)
                end
            end
        end)
    end
    for key, dress in pairs({StageBlock = dressStage, ChallengeModeBlock = dressKey, ProvingGroundsBlock = dressGrounds}) do
        if list[key] then
            xpcall(dress, geterrorhandler(), list[key])
        end
    end
    for _, key in ipairs({"TopWidgetContainerBlock", "BottomWidgetContainerBlock"}) do
        dressWidgets(list[key] and list[key].WidgetContainer)
    end
    for _, key in ipairs({"MawBuffsBlock", "TieredEntranceTraitsBlock"}) do
        if list[key] then
            dressPowers(list[key].Container)
            local stats = list[key].CharacterStatsBlock
            if stats then
                clear(stats)
                clear(stats.ScrollShadows)
                newShade(stats, stats.BG, 4, -4, -4, 4)
            end
        end
    end
end

-- WoW Forever has a window of its own for quests that run out of time.
local function dressTimes()
    clear(QuestTimerFrame.Header)
    QuestTimerFrame.Border:SetAlpha(0)
    newShade(QuestTimerFrame, QuestTimerFrame, 0, -4, 0, 4)
end

-- The same bars at the top of the screen, below the minimap and above your buttons, and the lines of a world quest or a new level,
-- which are gold.
local function blueLine(line)
    line:SetDesaturated(true)
    hooksecurefunc(line, "SetVertexColor", function(_, r, g, b)
        if r == 1 and g == 1 and b == 1 then
            line:SetVertexColor(unpack(ns.COLORS.lightblue))
        end
    end)
    line:SetVertexColor(1, 1, 1)
end

local function dressEvents()
    for _, container in ipairs({UIWidgetTopCenterContainerFrame or false, UIWidgetBelowMinimapContainerFrame or false, UIWidgetPowerBarContainerFrame or false}) do
        if container and container.UpdateWidgetLayout then
            dressWidgets(container)
        end
    end
    local banner, toast = ObjectiveTrackerTopBannerFrame, EventToastManagerFrame
    if banner then
        clear(banner, {banner.BlackBar, banner.UpLine, banner.DownLine}, true)
        blueLine(banner.UpLine)
        blueLine(banner.DownLine)
        banner.Title:SetTextColor(unpack(ns.COLORS.text))
    end
    if toast and toast.GLine then
        blueLine(toast.GLine)
        blueLine(toast.GLine2)
    end
end

-- "All Objectives" says nothing above a single list, so that one moves up into its place. Folded there is none, and it stays.
local ABOVE = 38 -- what the game keeps free for it
local function oneHeadline()
    local all, only, count = ObjectiveTrackerFrame, nil, 0
    for _, list in ipairs(all.modules or {}) do
        if list:GetContentsHeight() > 0 and not (list == ScenarioObjectiveTracker and ns.leadsDungeon()) then
            only, count = list, count + 1
        end
    end
    local alone = count == 1 and only.Header ~= nil
    all.Header:SetAlpha(alone and 0 or 1)
    all.Header.MinimizeButton:EnableMouse(not alone)
    if alone then
        only:SetPoint("TOP", all, "TOP", 0, ABOVE - all.topModulePadding - 2)
    end
end

local function dressQuests()
    ns.oneHeadline = oneHeadline
    dressList(ObjectiveTrackerFrame)
    if ObjectiveTrackerFrame.UpdateHeaderPosition then -- the last thing it does whenever something changes
        hooksecurefunc(ObjectiveTrackerFrame, "UpdateHeaderPosition", oneHeadline)
        if ObjectiveTrackerFrame:HasAnyModules() then
            oneHeadline()
        end
    end
    local function whole(list)
        if list and list.Header and isNew(list) then
            dressList(list)
            dressParts(list)
        end
    end
    for _, list in ipairs(ObjectiveTrackerFrame.modules or {}) do
        whole(list)
    end
    if ObjectiveTrackerFrame.AddModule then
        hooksecurefunc(ObjectiveTrackerFrame, "AddModule", function(_, list) whole(list) end)
    end
    if ScenarioRewardsFrame then
        dressRewards(ScenarioRewardsFrame)
    end
    if ObjectiveTrackerManager then
        hooksecurefunc(ObjectiveTrackerManager, "ShowRewardsToast", function(self)
            if self.rewardsToastPool then
                for toast in self.rewardsToastPool:EnumerateActive() do
                    dressRewards(toast)
                end
            end
        end)
    end
    if QuestTimerFrame then
        dressTimes()
    end
end

-- The large button some quests and bosses give you, and that of a zone.
local function dressSpecials()
    local function square(button, icon)
        if button.flat then
            return
        end
        button.flat = true
        for mask = icon:GetNumMaskTextures(), 1, -1 do
            icon:RemoveMaskTexture(icon:GetMaskTexture(mask))
        end
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", 3, -3)
        icon:SetPoint("BOTTOMRIGHT", -3, 3)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ns.rim(button, icon)
        if button:GetNormalTexture() then
            button:GetNormalTexture():SetAlpha(0)
        end
        for _, text in ipairs({button.HotKey, button.Count}) do
            text:SetFont(ns.FONT, 13, "OUTLINE")
        end
    end
    local extra, zone = ExtraActionButton1, ZoneAbilityFrame
    if extra then
        square(extra, extra.icon)
        extra.style:SetAlpha(0)
    end
    if zone then
        local function each()
            for button in zone.SpellButtonContainer:EnumerateActive() do
                square(button, button.Icon)
            end
        end
        zone.Style:SetAlpha(0)
        each()
        hooksecurefunc(zone, "UpdateDisplayedZoneAbilities", each)
    end
end

-- Both large buttons at once would be side by side, on your cast bar and on your focus: that of the zone goes above the other.
local function stackSpecials()
    local both, extra, zone = ExtraAbilityContainer, ExtraActionBarFrame, ZoneAbilityFrame
    if not (both and extra and zone) then
        return
    end
    if not InCombatLockdown() then
        extra:EnableMouse(false) -- it is five times as wide as its button
    end
    hooksecurefunc(both, "Layout", function()
        if extra:IsShown() and zone:IsShown() then
            zone:ClearAllPoints()
            zone:SetPoint("CENTER", extra, "CENTER", 0, 60)
        end
    end)
    hooksecurefunc(zone, "UpdateDisplayedZoneAbilities", function()
        local count = 0
        for _ in zone.SpellButtonContainer:EnumerateActive() do
            count = count + 1
        end
        zone.SpellButtonContainer:SetScale(math.min(1, 84 / math.max(1, count * 56 - 4)))
    end)
end

-- Raid warnings are 800 wide, across the party and what the boss does next. What some zones show below the minimap would lie on the
-- quests; in battlegrounds Versus.lua has a place for it.
local function clearWay()
    for _, text in ipairs(RaidWarningFrame and {RaidWarningFrame:GetRegions()} or {}) do
        if text:GetObjectType() == "FontString" then
            text:SetWidth(460)
        end
    end
    local bar = UIWidgetBelowMinimapContainerFrame
    if bar then
        ns.borrow(bar, function() return select(2, IsInInstance()) ~= "pvp" and ns.hasLook() end, function()
            bar:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 350, -20)
        end)()
    end
end

local function start()
    answer()
    watch()
    placeRolls()
    calmErrors()
    trade()
    if ns.db.everydayMenu then
        dressMenu()
        waveMenu()
        dressBags()
        xpcall(dressQuests, geterrorhandler())
        xpcall(dressEvents, geterrorhandler())
        xpcall(dressSpecials, geterrorhandler())
        xpcall(ns.dressAsks, geterrorhandler())
    end
    xpcall(stackSpecials, geterrorhandler())
    xpcall(clearWay, geterrorhandler())
    fadeCorners()
    xpcall(ns.startTalk, geterrorhandler())
    function group.update()
        group.errors()
        autoLoot()
        calmScreen()
        sparkle()
    end
    group.update()
    ns.frameGroups.everyday = group
    if C_AddOns.IsAddOnLoaded("Chattynator") then
        ns.every(1, placeChat)
    end
    ObjectiveTrackerFrame.Header.Background:SetAlpha(0)
    local events = CreateFrame("Frame")
    events:RegisterEvent("LOOT_READY")
    events:RegisterEvent("CVAR_UPDATE")
    events:SetScript("OnEvent", function(_, event, cvar)
        if event == "CVAR_UPDATE" then
            if cvar == SPARKLE then
                C_Timer.After(0, sparkle)
            end
            return
        end
        if ns.db.everydayLoot and GetCVarBool("autoLootDefault") ~= IsModifiedClick("AUTOLOOTTOGGLE") then
            for slot = GetNumLootItems(), 1, -1 do
                LootSlot(slot)
            end
        end
    end)
end

ns.module({key = "everyday", name = "Quality of life", text = "Faster loot, automatic repair, selling junk, skipping dialogs and cinematics.", default = false, start = start, page = function(on)
    for _, part in ipairs({
        {"Loot and merchants",
            {"everydayLoot", "Faster loot", "Takes all loot at once without the loot window."},
            C_CVar.GetCVar(SPARKLE) and {"everydaySparkle", "Loot sparkles", "Bodies with loot for you glitter, whatever your graphics settings."} or false,
            {"everydaySell", "Sell junk", "Sells grey items when you open a merchant."},
            {"everydayRepair", "Auto repair", "Repairs all gear at a merchant with your own gold."},
            {"everydayDelete", "Easy delete", "The word is already filled in. You only press the button."}},
        {"Quests and dialogs",
            {"everydayQuests", "Auto quests", "Takes and hands in quests. You choose the reward. Hold Shift to read first."},
            {"everydayTalk", "Skip dialogs", "When there is only one answer. Hold Shift to read it first."},
            {"everydayFilms", "Skip cinematics", "All of them, also new ones. Hold Shift as one starts to watch it."},
            {"everydayYes", "Auto accept", "Role checks, invites from friends and your guild, resurrections, bound loot."},
            {"everydaySummon", "Accept summons", "Takes you there at once, outside of combat."}},
        {"Windows", "windows", "gear", "teleports"},
        {"In combat", "spellqueue",
            {"everydayErrors", "Hide errors", "The red messages. Important ones stay, such as full bags or not enough gold."},
            {"everydayCalm", "No screen glow", "No glow over the picture and no grey when you are dead."}}}) do
        ns.kit.heading(on, part[1])
        for i = 2, #part do
            if type(part[i]) == "table" then
                ns.kit.toggle(on, unpack(part[i]))
            elseif part[i] then
                ns.kit.seat(on, part[i])
            end
        end
    end
end})
ns.module({key = "auras", name = "Buffs and debuffs", text = "The look of your buffs and debuffs next to the minimap.", hidden = true,
    get = function() return ns.isOn("minimap") end, set = function() end, start = function()
    for _, frame in ipairs({BuffFrame, DebuffFrame}) do
        hooksecurefunc(frame, "UpdateAuraButtons", flatBuffs)
        flatBuffs(frame)
    end
    placeBuffs()
    ns.every(0.25, placeBuffs)
end})
