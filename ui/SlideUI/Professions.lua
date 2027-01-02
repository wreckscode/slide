-- Professions in WoW Forever: how far each one is, when the next step can be learned, and what disenchanting an item yields.
local _, ns = ...
local readable = ns.readable
local DISENCHANT = 13262
local GATHERING = {[182] = true, [186] = true, [393] = true}
local BOOKS = {[129] = true, [185] = true, [356] = true} -- first aid, cooking, fishing
-- [where it ends now] = {from this skill on, at this level}
local STEPS = {[75] = {50, 10}, [150] = {125, 20}, [225] = {200, 35}}

-- All of yours: {name, icon, line, skill, most, step = what teaches the next one, once it can be learned}.
function ns.professions()
    local list = {}
    for _, index in pairs({GetProfessions()}) do
        local name, icon, skill, most, _, _, line = GetProfessionInfo(index)
        local one = {name = name, icon = icon, line = line, skill = skill, most = most}
        local step = STEPS[most]
        if step then
            local from, level = unpack(step)
            local how = "at your trainer"
            if BOOKS[line] then
                level = most == 225 and level or 0
                from = most == 225 and 225 or from
                how = most == 75 and how or most == 150 and "in a book" or "with a quest"
            elseif GATHERING[line] then
                level = 0
            end
            one.step = skill >= from and UnitLevel("player") >= level and how or nil
        end
        list[#list + 1] = one
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

function ns.professionLines(tooltip)
    local list = ns.isOn("professions") and ns.saved.profSteps and ns.professions() or {}
    if #list == 0 then
        return
    end
    tooltip:AddLine(" ")
    tooltip:AddLine("Professions", 1, 1, 1)
    for _, one in ipairs(list) do
        tooltip:AddDoubleLine(one.name, ("%d / %d"):format(one.skill, one.most))
        if one.step then
            tooltip:AddLine("Next step " .. one.step, unpack(ns.COLORS.gold))
        end
    end
end

-- Once when a step can be learned and once when the points run out, also over logins.
local function noteSteps()
    if not ns.saved.profSteps then
        return
    end
    local all, me = SlideUIProfiles.steps or {}, UnitGUID("player")
    SlideUIProfiles.steps = all
    all[me] = all[me] or {}
    for _, one in ipairs(ns.professions()) do
        local full = one.skill >= one.most
        local note = full and one.most + 1 or one.most
        if one.step and (all[me][one.line] or 0) < note then
            all[me][one.line] = note
            ns.tell(one.name .. " " .. one.skill .. "/" .. one.most, (full and "No more points until you learn the next step " or "The next step waits ")
                .. one.step:gsub("^at your trainer$", ns.atYourTrainer("p" .. one.line)))
        end
    end
end

-- What disenchanting an item yields, in WoW Forever. In Retail old items have other levels, and nobody knows the chances of the new ones.
-- The levels are those of the game's data. The chances it doesn't tell: these are the known ones of
-- Classic, warcraft.wiki.gg/wiki/Disenchanting_tables. {up to this item level, dust, least, most, essence, least, most, shard}
local GREEN = {{15, 10940, 1, 2, 10938, 1, 2}, {20, 10940, 2, 3, 10939, 1, 2, 10978}, {25, 10940, 4, 6, 10998, 1, 2, 10978}, {30, 11083, 1, 2, 11082, 1, 2, 11084},
    {35, 11083, 2, 5, 11134, 1, 2, 11138}, {40, 11137, 1, 2, 11135, 1, 2, 11139}, {45, 11137, 2, 5, 11174, 1, 2, 11177}, {50, 11176, 1, 2, 11175, 1, 2, 11178},
    {55, 11176, 2, 5, 16202, 1, 2, 14343}, {60, 16204, 1, 2, 16203, 1, 2, 14344}, {99, 16204, 2, 5, 16203, 2, 3, 14344}}
local CHANCES = {[15] = {80, 20, 0}, [25] = {75, 15, 10}} -- of dust, essence and shard from armour. Weapons have the first two the other way round
local BLUE = {{25, 10978}, {30, 11084}, {35, 11138}, {40, 11139}, {45, 11177}, {50, 11178}, {55, 14343}, {99, 14344}}
local NEXUS = 20725
local PURPLE = {{45, 11177, 2, 4}, {50, 11178, 2, 4}, {55, 14343, 2, 4}, {60, NEXUS, 1, 1}, {99, NEXUS, 1, 2}}
local WORN = {INVTYPE_BODY = true, INVTYPE_TABARD = true}
-- KEEPS BEGIN: what can't be, by tools/keeps.py: each number is the step from the one before, to the base of 36.
local KEEPS = "3k6 55d 1 1 ow b3 20o uz k 1 1 4 1 3 m 2 1 l 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 ra 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1t 1 5t 1 1 1 1 1 1 1 1 1 ee 1 1 1 2 2 1 1 1 3 1 1 1 1 1 2 1 1 3 1 1 1 1 1 4 70 2 w 26 1 1 1 2 1 2 1 1 1 1 1 2 3 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 2 2 1 2 1 5q 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 5o 1 1 1 1 3 6 2 1 1 55 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 5l 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 3f 1p 1 7 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 7 1 1 1 1 1 f 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 g 5 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 6 l 16 3f 1 1 h 1 1 1 1 1 1 3 3 1 1 1 1 1 1 1 17 1 hf 1 1 1 1 1 1x 1 6 1 1 1 1 1 1 1 1 1 1 1 1 1 1 38 1u 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 41 2 1 1 1 u3 l 1 3 1s 1 1 1 1 1 2 1 1 1 2 1 2i 9 3 1 1 1 1 1 2 1 1 1 2 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 8v 1 10 1 7 1 1 1 1 1 1 1 1 1 1 1 1 1 8 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 3o 1 1 1 1 1 8 1 1 1 1 1 2h c gdt 3sg 3fdk 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 5wt 1l6 1jj aeb 69 avo 2g 2 3 44 f1c xn 19g 53 1 1 1 2 1 1 1 2 1 1 1 1 1 1 1 k 1 4 1 9 2w 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 k 1 1 1 7 9m 1 1 1 1 1 1 1 1 2 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 2 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 3 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 7 2 1 1 1 1 1 1 1 1 1 1 1 1 1 2 2 1 2 3 3 2 6 1 1 3 4 2 1 3 1 1 1 4 1 1 1 6 1 6 6 1 1 6 1 2 1 1 1 1 1 1 7 5 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 3 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 3 2 4 1 3 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 cx 1 2 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 7 1 1 2 1 1 1 fv 1 1 1 48 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 3 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 4e 1 1 1 o 1 87 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 5r 1 d0 er 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 5z 1 1 1 1 1 1y 1gb 1 8m 1 2hc 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 2 1 1 1 1 1 1 2sk 1qz 1 1 1 1 1 1 1 1 k 19z"
-- KEEPS END
local keeps
local function isKept(id)
    if not ns.forever then
        return false
    end
    if not keeps then
        local at = 0
        keeps = {}
        for step in KEEPS:gmatch("%w+") do
            at = at + tonumber(step, 36)
            keeps[at] = true
        end
    end
    return keeps[id] == true
end

local function rowFor(list, level)
    for _, row in ipairs(list) do
        if level <= row[1] then
            return row
        end
    end
end

-- {{chance in percent, item, least, most}, ...}, nil for what can't be disenchanted.
function ns.yields(item)
    local id, _, _, place, _, class = C_Item.GetItemInfoInstant(item)
    local quality, level = select(3, C_Item.GetItemInfo(item)), C_Item.GetDetailedItemLevelInfo(item)
    local weapon = class == Enum.ItemClass.Weapon
    if not (quality and level) or not weapon and class ~= Enum.ItemClass.Armor or WORN[place] or isKept(id) then
        return nil
    end
    local row
    if quality == Enum.ItemQuality.Uncommon and level >= 5 then
        row = rowFor(GREEN, level)
        if not row then
            return nil
        end
        local chances = CHANCES[row[1]] or weapon and level > 50 and {75, 22, 3} or {75, 20, 5}
        local list = {{weapon and chances[2] or chances[1], row[2], row[3], row[4]}, {weapon and chances[1] or chances[2], row[5], row[6], row[7]}}
        if row[8] then
            list[3] = {chances[3], row[8], 1, 1}
        end
        table.sort(list, function(a, b) return a[1] > b[1] end)
        return list
    elseif quality == Enum.ItemQuality.Rare then
        row = rowFor(BLUE, level)
        return row and (level > 55 and {{99.5, row[2], 1, 1}, {0.5, NEXUS, 1, 1}} or {{100, row[2], 1, 1}})
    elseif quality == Enum.ItemQuality.Epic and level >= 40 then
        row = rowFor(PURPLE, level)
        return row and {{100, row[2], row[3], row[4]}}
    end
end

-- What that brings on average, and nil as long as a price is missing. The chance for one in two hundred doesn't count then.
function ns.yieldWorth(list)
    local sum = 0
    for _, one in ipairs(list) do
        local price = ns.priceOf(one[2])
        if not price and one[1] >= 1 then
            return nil
        end
        sum = sum + (price or 0) * one[1] / 100 * (one[3] + one[4]) / 2
    end
    return sum
end

local function money(amount)
    return GetMoneyString(math.floor(amount), true)
end

local function told(tooltip, data)
    if not ns.forever or not ns.saved.profChances or tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip or not tooltip:CanBeAccessedInContext() or not ns.known(DISENCHANT) then
        return nil
    end
    local link = readable(data.hyperlink) or readable(data.id)
    return link and ns.yields(link), link
end

-- What brings most: "apart", "vendor" or "auction". nil as long as a price is missing. What is bound only has the merchant.
local CUT = 0.95 -- the auction house keeps the rest
function ns.bestWay(tooltip, data)
    local list, link = told(tooltip, data)
    local worth = list and ns.yieldWorth(list)
    if not worth then
        return nil
    end
    local place = readable(data.guid) and C_Item.GetItemLocation(data.guid)
    local bound = place and place:IsValid() and C_Item.IsBound(place) or select(14, C_Item.GetItemInfo(link)) == Enum.ItemBind.OnAcquire
    local auction, vendor = not bound and ns.priceOf(C_Item.GetItemInfoInstant(link)) or nil, select(11, C_Item.GetItemInfo(link)) or 0
    if not auction and not bound then
        return nil
    end
    worth, auction = worth * CUT, (auction or 0) * CUT
    return worth > math.max(auction, vendor) and "apart" or vendor > auction and "vendor" or "auction"
end

-- What comes out, below that line: icons with how many and how likely, and while Shift is held their names and what one of them costs.
-- Icons with numbers on them are no text, so a blank line of the tooltip keeps the room free and they lie on it.
local ROOM = "|TInterface\\AddOns\\SlideUI\\signs:1:%d:0:0:1024:1024:960:1024:448:512|t" -- nothing is drawn at that place of the picture
local INDENT = 20 -- as far in as the words above
local function newYields(tooltip)
    local row = CreateFrame("Frame", nil, tooltip)
    row.slots = {}
    for i = 1, 3 do
        local slot = {icon = row:CreateTexture(nil, "ARTWORK")}
        slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        for _, part in ipairs({"chance", "count", "name", "price"}) do
            slot[part] = ns.text(row, 12, part == "count" and "text" or "soft", part == "count" and "THICKOUTLINE" or nil)
        end
        row.slots[i] = slot
    end
    local function put(part, ...)
        part:ClearAllPoints()
        part:SetPoint(...)
    end
    function row.draw()
        local all, line, full = row.list, row.line, IsShiftKeyDown()
        local font, size = line:GetFont()
        size = math.floor(size + 0.5)
        local icon, step = full and size + 2 or size * 2 - 2, size + 4
        local tall = full and #all * step or icon
        local at, wide, chances = INDENT, 0, 0
        for i, slot in ipairs(row.slots) do
            if all[i] then
                slot.chance:SetFont(font, size, "")
                slot.chance:SetText(all[i][1] .. "%")
                chances = math.max(chances, slot.chance:GetStringWidth())
            end
        end
        for i, slot in ipairs(row.slots) do
            local one = all[i]
            slot.icon:SetShown(one ~= nil)
            slot.chance:SetShown(one ~= nil)
            slot.count:SetShown(one ~= nil and not full and one[4] > 1)
            slot.name:SetShown(one ~= nil and full)
            slot.price:SetShown(one ~= nil and full)
            if one then
                local count = one[3] == one[4] and tostring(one[3]) or one[3] .. "-" .. one[4]
                local price = ns.priceOf(one[2])
                slot.name:SetFont(font, size, "")
                slot.price:SetFont(font, size, "")
                slot.count:SetFont(font, size - 1, "THICKOUTLINE")
                slot.icon:SetTexture(C_Item.GetItemIconByID(one[2]) or 134400)
                slot.icon:SetSize(icon, icon)
                slot.count:SetText(count)
                slot.name:SetText((one[4] > 1 and count .. " " or "") .. (C_Item.GetItemNameByID(one[2]) or "..."))
                slot.price:SetText(price and (one[4] > 1 and "each  " or "") .. money(price) or "no price yet")
                if full then
                    local x, y = INDENT + chances + 6, (#all / 2 - i + 0.5) * step
                    put(slot.chance, "RIGHT", row, "LEFT", INDENT + chances, y)
                    put(slot.icon, "LEFT", x, y)
                    put(slot.name, "LEFT", x + icon + 6, y)
                    put(slot.price, "RIGHT", 0, y)
                    wide = math.max(wide, x + icon + 6 + slot.name:GetStringWidth() + 18 + slot.price:GetStringWidth())
                else
                    put(slot.icon, "LEFT", at, 0)
                    put(slot.count, "BOTTOMRIGHT", slot.icon, 1, 0)
                    put(slot.chance, "LEFT", slot.icon, "RIGHT", 5, 0)
                    wide = at + icon + 5 + slot.chance:GetStringWidth()
                    at = wide + 14
                end
            end
        end
        line:SetText(ROOM:format(math.ceil(wide)) .. ("\n "):rep(math.ceil(tall / size) - 1))
        row:SetSize(math.max(wide, tooltip:GetWidth() - 20), math.max(line:GetStringHeight(), tall))
        row.full = full
    end
    row:RegisterEvent("MODIFIER_STATE_CHANGED")
    row:SetScript("OnEvent", function()
        if row:IsVisible() and row.full ~= IsShiftKeyDown() then
            row.draw()
            tooltip:Show() -- fits the box to it
        end
    end)
    tooltip:HookScript("OnTooltipCleared", function() row:Hide() end)
    tooltip:HookScript("OnSizeChanged", function() -- the prices end where those above do
        if row:IsShown() then
            row:SetWidth(tooltip:GetWidth() - 20)
        end
    end)
    return row
end

local yields = {} -- [tooltip]
function ns.disenchantTip(tooltip, data)
    local list = told(tooltip, data)
    if not list then
        return
    end
    local worth = ns.yieldWorth(list)
    local sure = #list == 1 and list[1][3] == list[1][4]
    if not ns.endsWithPrice(tooltip) then
        tooltip:AddLine(" ")
    end
    ns.tipPrice(tooltip, "apart", "Disenchant", worth and (sure and "" or "~") .. money(worth) or ns.softText("no price yet"), ns.bestWay(tooltip, data) == "apart")
    tooltip:AddLine(" ")
    local line = _G[tooltip:GetName() .. "TextLeft" .. tooltip:NumLines()]
    local row = yields[tooltip] or newYields(tooltip)
    yields[tooltip], row.list, row.line = row, list, line
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", line, "TOPLEFT")
    row.draw()
    row:Show()
end

local function start()
    ns.onItemTip(2, ns.disenchantTip)
    if ProfessionMicroButton then
        ProfessionMicroButton:HookScript("OnEnter", function()
            if GameTooltip:IsOwned(ProfessionMicroButton) then
                ns.professionLines(GameTooltip)
                GameTooltip:Show()
            end
        end)
    end
    local waiting = false
    local events = CreateFrame("Frame")
    for _, event in ipairs({"SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function()
        if not waiting then
            waiting = true
            C_Timer.After(2, function()
                waiting = false
                noteSteps()
            end)
        end
    end)
end

ns.module({key = "professions", name = "Professions", text = "Shows how far your professions are, and tells you when to learn the next step.", start = start, page = function(on)
    local kit = ns.kit
    kit.toggle(on, "profSteps", "Tell me the next step", "A chat message. Point at the professions button to see all skills.")
    if ns.forever then
        kit.toggle(on, "profChances", "What disenchanting yields", "For enchanters, on items. Hold Shift for names and prices.")
    end
end})
