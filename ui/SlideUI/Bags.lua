-- One window for all bags and one for the bank, sorted into sections, instead of the game's bags and BetterBags.
-- Clicks on items stay the game's own: on every slot lies the game's item button, invisible, and nothing is ever written
-- into it, because a click that reads something an addon wrote may not use the item. All that is seen lies below it.
local _, ns = ...
local SIZE, GAP, PAD, HEAD, FOOT, TITLE = 36, 4, 14, 52, 40, 18
local FULL = 64 -- the bar that says how full it is
local STEP, APART = SIZE + GAP, 14 -- from slot to slot, and between two sections in one row
local LEVELS = {"New", "Gear", "Consumables", "Enhancements", "Materials", "Professions", "Quest", "Other", "Junk"}
local bags, bank -- the two windows
local query, atBank, opened = "", false, false
local pointed -- the bag under the mouse, whose things stay bright
local contents = {} -- [name of the interaction] = true, all that open the bags

local RANK = {}
for i, title in ipairs(LEVELS) do
    RANK[title] = i
end

local CLASSES = {
    Gear = {"Weapon", "Armor"}, Consumables = {"Consumable"}, Enhancements = {"Gem", "ItemEnhancement"},
    Materials = {"Tradegoods", "Reagent"}, Professions = {"Recipe", "Profession"}, Quest = {"Questitem"},
}
local sectionOf = {}

local function nothing() end

local function bagRange(name)
    local list, i = {}, 1
    while Enum.BagIndex[name .. i] do
        list[i], i = Enum.BagIndex[name .. i], i + 1
    end
    return list
end

local function ownBags()
    local list = bagRange("Bag_")
    table.insert(list, 1, Enum.BagIndex.Backpack)
    list[#list + 1] = Enum.BagIndex.ReagentBag
    if ns.forever then
        list[#list + 1] = Enum.BagIndex.Keyring
    end
    return list
end

-- A quiver or a bag for shards takes nothing else.
local function isSpecial(bag)
    return ns.forever and (bag == Enum.BagIndex.Keyring or bag > 0 and (select(2, C_Container.GetContainerNumFreeSlots(bag)) or 0) ~= 0)
end

local function bankBags(kind)
    local list = {}
    for i, tab in ipairs(C_Bank.FetchPurchasedBankTabData(kind) or {}) do
        list[i] = tab.ID
    end
    return list
end

ns.ownBags, ns.bankBags = ownBags, bankBags

-- [bag][slot] = name of the gear set the item belongs to.
local function gearSets()
    local found = {}
    for _, set in ipairs(C_EquipmentSet.GetEquipmentSetIDs()) do
        local name = C_EquipmentSet.GetEquipmentSetInfo(set)
        for _, location in pairs(name and C_EquipmentSet.GetItemLocations(set) or {}) do
            local at = EquipmentManager_GetLocationData(location)
            if (at.isBags or at.isBank) and at.bag and at.slot then
                found[at.bag] = found[at.bag] or {}
                found[at.bag][at.slot] = found[at.bag][at.slot] or name
            end
        end
    end
    return found
end

ns.gearSets = gearSets

-- A bag the game itself sells no junk from.
function ns.sparesJunk(bag)
    if bag == 0 then
        return C_Container.GetBackpackSellJunkDisabled()
    end
    return C_Container.GetBagSlotFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell)
end

-- What you lose the least by selling: {bag, slot, info, worth at a merchant}. Only grey and white items, and never what you still need:
-- tools of professions, what is part of a gear set, what your spells use up, food, quest items, bags, recipes. What the auction house pays
-- more for counts with that.
local GONE = {}
for _, name in ipairs({"Weapon", "Armor", "Tradegoods", "Miscellaneous", "Gem"}) do
    GONE[Enum.ItemClass[name]] = true
end
local POLE, TOOL, ROD = 20, 14, 12 -- kinds of weapons: fishing poles, picks and hammers; and of trade goods: an enchanter's rods
local TOOLS = {[4471] = true, [6206] = true, [9149] = true, [10498] = true, [260811] = true}
local REAGENT = 1 -- kind of Miscellaneous: what spells use up, such as Flash Powder. Blinding Powder is filed as junk, and vials as goods.
if ns.class == "ROGUE" then
    for _, item in ipairs({5530, 3371, 3372, 8925}) do
        TOOLS[item] = true
    end
end
function ns.cheapest()
    local best, least
    local sets = gearSets()
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, ns.sparesJunk(bag) and 0 or C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.quality and info.quality <= 1 and not info.isLocked and not (sets[bag] and sets[bag][slot]) and not TOOLS[info.itemID] then
                local class, kind = select(6, C_Item.GetItemInfoInstant(info.itemID))
                local price = select(11, C_Item.GetItemInfo(info.itemID))
                local tool = class == Enum.ItemClass.Weapon and (kind == POLE or kind == TOOL) or class == Enum.ItemClass.Tradegoods and kind == ROD
                    or class == Enum.ItemClass.Miscellaneous and kind == REAGENT and info.quality > 0
                if price and price > 0 and GONE[class] and not tool and not C_Container.GetContainerItemQuestInfo(bag, slot).isQuestItem then
                    local loss = math.max(price, ns.priceOf(info.itemID) or 0) * info.stackCount
                    if not least or loss < least then
                        best, least = {bag = bag, slot = slot, info = info, worth = price * info.stackCount}, loss
                    end
                end
            end
        end
    end
    return best
end

-- Slots.

local function newSlot(window, bag, slot)
    local view = ns.flatIcon(window.content, SIZE)
    view:SetID(bag)
    view.cooldown:SetReverse(false)
    local top = CreateFrame("Frame", nil, view)
    top:SetAllPoints()
    top:SetFrameLevel(view:GetFrameLevel() + 2)
    view.count = ns.text(top, 13, "text", "THICKOUTLINE")
    view.count:SetPoint("BOTTOMRIGHT", -2, 2)
    -- Starts a quest: the mark the game puts over people who have one, with a shadow, as many icons are yellow themselves.
    view.quest = CreateFrame("Frame", nil, top)
    view.quest:SetSize(SIZE * 0.8, SIZE * 0.8)
    view.quest:SetPoint("TOPRIGHT", SIZE * 0.12, SIZE * 0.06)
    for _, way in ipairs({{-1.5, 0}, {1.5, 0}, {0, 1.5}, {0, -1.5}, {0, 0}}) do
        local on = way[1] == way[2]
        local mark = view.quest:CreateTexture(nil, on and "OVERLAY" or "ARTWORK")
        mark:SetAtlas("QuestNormal")
        mark:SetSize(SIZE * 0.8, SIZE * 0.8)
        mark:SetPoint("CENTER", way[1], way[2])
        if not on then
            mark:SetVertexColor(0, 0, 0, 0.8)
        end
    end
    view.tier = top:CreateTexture(nil, "OVERLAY")
    view.tier:SetSize(15, 15)
    view.tier:SetPoint("TOPRIGHT", -1, -1)

    -- New: a bright rim that breathes.
    view.glow = CreateFrame("Frame", nil, top)
    view.glow:SetAllPoints()
    view.glow:Hide()
    ns.box(view.glow, "gold", "gold")
    view.glow.fill:SetAlpha(0.16)
    local breath = view.glow:CreateAnimationGroup()
    breath:SetLooping("BOUNCE")
    local fade = breath:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.25)
    fade:SetDuration(0.8)
    view.glow:SetScript("OnShow", function() breath:Play() end)

    local button = CreateFrame("ItemButton", nil, view, "ContainerFrameItemButtonTemplate")
    button:SetAllPoints()
    button:SetFrameLevel(view:GetFrameLevel() + 3)
    -- The game darkens what doesn't fit the open window (mail, bank, a spell for an item): that stays.
    local light, dim = button:GetHighlightTexture(), button.ItemContextOverlay
    for _, region in ipairs({button:GetRegions()}) do
        if region ~= light and region ~= dim then
            region:SetAlpha(0)
        end
    end
    light:SetColorTexture(1, 1, 1, 0.18)
    button:RegisterForDrag("LeftButton")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnMouseWheel", nil)
    button:EnableMouseWheel(false)
    button:SetBagID(bag)
    button:SetID(slot)
    button:Show()
    view.button = button
    view.bag, view.slot = bag, slot
    return view
end

local function matches(item)
    return query == "" or item.words:find(query, 1, true) ~= nil
end

-- What the search doesn't mean goes dark. What lies in the bag under the mouse gets a line, the rest steps back a little. pointed: a bag
-- or a single slot, "0_3".
local function shade(view)
    local inside = (pointed == view.bag or pointed == view.bag .. "_" .. view.slot) and view.item.info ~= nil
    if inside and not view.line then
        view.line = ns.outline(view, "text", 2)
        view.line:SetFrameLevel(view:GetFrameLevel() + 2)
    end
    if view.line then
        view.line:SetShown(inside)
    end
    view:SetAlpha(not matches(view.item) and 0.15 or pointed and not inside and 0.45 or 1)
end

local function drawCooldown(view)
    local start, duration = C_Container.GetContainerItemCooldown(view.bag, view.slot)
    start, duration = ns.readable(start), ns.readable(duration)
    if start and duration and start > 0 and duration > 1.5 then
        view.cooldown:SetCooldown(start, duration)
    else
        view.cooldown:Clear()
    end
end

local function drawSlot(view, item)
    local info = item.info
    local quality = info and info.quality or 0
    view.item = item
    view.art:SetTexture(info and info.iconFileID)
    view.art:SetDesaturated(info ~= nil and (info.isLocked or quality == 0) or false)
    view.art:SetAlpha(info and (info.isLocked or quality == 0) and 0.5 or 1)
    if quality > 1 then
        local r, g, b = C_Item.GetItemQualityColor(quality)
        ns.tint(view.rim, {r, g, b})
    else
        ns.tint(view.rim, ns.COLORS[info and "edge" or "track"])
    end
    view.count:SetText(item.level or info and info.stackCount > 1 and info.stackCount or "")
    view.quest:SetShown(item.startsQuest == true)
    view.glow:SetShown(item.isNew == true)
    view.tier:SetShown(item.tier ~= nil)
    if item.tier then
        view.tier:SetAtlas(item.tier)
    end
    shade(view)
    drawCooldown(view)
end

-- Contents.

local function readItem(window, bag, slot, info, sets)
    local _, kind, subKind, _, _, class = C_Item.GetItemInfoInstant(info.itemID)
    local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
    local key = bag .. "_" .. slot
    local name = info.itemName or ""
    local item = {key = key, bag = bag, slot = slot, info = info, name = name, sort = 0}
    item.section = sectionOf[class] or "Other"
    if item.section == "Gear" then
        local location = ItemLocation:CreateFromBagAndSlot(bag, slot)
        item.level = C_Item.DoesItemExist(location) and C_Item.GetCurrentItemLevel(location) or nil
        item.sort = item.level or 0
        if not item.level then
            window.loading = true
            C_Item.RequestLoadItemDataByID(info.itemID)
        end
    else
        local tier = C_TradeSkillUI.GetItemReagentQualityInfo(info.itemID)
        item.tier = tier and tier.iconInventory
    end
    if quest and (quest.isQuestItem or quest.questID) then
        item.section = "Quest"
        item.startsQuest = quest.questID ~= nil and not quest.isActive
    elseif info.quality == 0 then
        item.section = "Junk"
    end
    if sets[bag] and sets[bag][slot] then
        item.section = "Set: " .. sets[bag][slot]
    end
    -- What was new when the window opened stays there until it closes, though pointing at it makes it old.
    if window == bags then
        if window.new[key] ~= info.itemID then
            window.new[key] = C_NewItems.IsNewItem(bag, slot) and info.itemID or nil
        end
        item.isNew = window.new[key] ~= nil
        if item.isNew and ns.db.bagsNew then
            item.section = "New"
        end
    end
    item.words = table.concat({name, kind or "", subKind or "", item.section}, " "):lower()
    return item
end

-- items: [key] = item. free: where to put what is dropped into the window. count of all are free, without the slots that only
-- take one kind of thing: the game calls the bags full too when only the one for reagents has room.
local function read(window)
    local items, free, count, all = {}, nil, 0, 0
    local sets = gearSets()
    window.loading = false
    for _, bag in ipairs(window.bagList()) do
        local special, reagents = window == bags and isSpecial(bag), bag == Enum.BagIndex.ReagentBag
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info then
                local item = readItem(window, bag, slot, info, sets)
                items[item.key] = item
            elseif not special then
                count = count + (reagents and 0 or 1)
                if not free or free.bag == Enum.BagIndex.ReagentBag then
                    free = {bag = bag, slot = slot}
                end
            end
            all = all + ((special or reagents) and 0 or 1)
        end
    end
    return items, free, count, all
end

local function before(a, b)
    if a.sort ~= b.sort then
        return a.sort > b.sort
    elseif a.info.quality ~= b.info.quality then
        return (a.info.quality or 0) > (b.info.quality or 0)
    elseif a.name ~= b.name then
        return a.name < b.name
    elseif a.info.stackCount ~= b.info.stackCount then
        return a.info.stackCount > b.info.stackCount
    end
    return a.key < b.key
end

-- New items come first, then the gear sets, then the rest.
local function rank(title)
    return title == "New" and 0 or RANK[title] or 1
end

-- While the mouse is on the window nothing moves: what is sold leaves a gap and what comes in goes to the end, so a click never
-- meets the wrong item. As soon as it is off, the gaps close and everything stands in its order, new things at the top.
local function arrange(window, items)
    if window.fresh or GetTime() < window.sorting or not window:IsMouseOver() then
        window.sections = {}
    end
    local held = #window.sections > 0
    window.untidy = false
    local known, placed = {}, {}
    for _, section in ipairs(window.sections) do
        known[section.title] = section
        for _, key in ipairs(section.keys) do
            placed[section.title .. key] = true
            window.untidy = window.untidy or not (items[key] and items[key].section == section.title)
        end
    end
    local added, sections = {}, {}
    for _, item in pairs(items) do
        if not placed[item.section .. item.key] then
            added[#added + 1] = item
        end
    end
    window.untidy = window.untidy or held and #added > 0
    table.sort(added, before)
    for _, item in ipairs(added) do
        local section = known[item.section]
        if not section then
            section = {title = item.section, keys = {}}
            known[item.section] = section
            sections[#sections + 1] = section
        end
        table.insert(section.keys, item.key)
    end
    table.sort(sections, function(a, b)
        if rank(a.title) ~= rank(b.title) then
            return rank(a.title) < rank(b.title)
        end
        return a.title < b.title
    end)
    for _, section in ipairs(sections) do
        table.insert(window.sections, section)
    end
    window.fresh = window.loading and GetTime() < window.since + 2
end

-- Drawing.

local function slotAt(window, item, x, y)
    local view = window.slots[item.key]
    if not view then
        view = newSlot(window, item.bag, item.slot)
        window.slots[item.key] = view
    end
    view:ClearAllPoints()
    view:SetPoint("TOPLEFT", x, -y)
    view:Show()
    drawSlot(view, item)
    window.used[item.key] = true
end

local function scrollTo(window, to)
    local all, seen = window.content:GetHeight(), window.scroll:GetHeight()
    to = math.max(0, math.min(to, all - seen))
    window.scroll:SetVerticalScroll(to)
    window.thumb:SetShown(all > seen + 1)
    window.thumb:SetSize(4, seen * math.min(seen / all, 1))
    window.thumb:SetPoint("TOPRIGHT", window.scroll, "TOPRIGHT", 9, -to * seen / all)
end

-- The buttons below the bank need as much room as ten slots.
local LEAST = {bags = 8, bank = 10}
local MAX_COINS = 10
local function columnsOf(window)
    return math.max(ns.db[window.key .. "Columns"], LEAST[window.key])
end

-- taken: where the last button beside it ends. Too narrow for all of it: only the gold.
local function showMoney(window, amount, taken)
    window.money:SetText(GetMoneyString(amount, true))
    if window.money:GetStringWidth() > columnsOf(window) * STEP - GAP + PAD - taken - 8 then
        window.money:SetText(GetMoneyString(amount - amount % 10000, true))
    end
end

-- What you ticked "Show on Backpack" for in the game's list of currencies, left of your gold. No room for all: the last ones stay away.
local function newCoin(window)
    local coin = CreateFrame("Button", nil, window)
    coin:SetHeight(20)
    coin.icon = coin:CreateTexture(nil, "ARTWORK")
    coin.icon:SetSize(15, 15)
    coin.icon:SetPoint("RIGHT")
    coin.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    coin.many = ns.text(coin, 13)
    coin.many:SetPoint("RIGHT", coin.icon, "LEFT", -4, 0)
    coin:SetScript("OnEnter", function()
        GameTooltip:SetOwner(coin, "ANCHOR_TOP")
        GameTooltip:SetCurrencyByID(coin.id)
        GameTooltip:Show()
    end)
    coin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    coin:SetScript("OnClick", function()
        if IsModifiedClick("CHATLINK") then
            ChatFrameUtil.InsertLink(C_CurrencyInfo.GetCurrencyLink(coin.id))
        end
    end)
    return coin
end
local function showCoins(window, taken)
    local coins = window.coins
    local room = columnsOf(window) * STEP - GAP + PAD - taken - 8 - window.money:GetStringWidth()
    local count = 0
    for i = 1, C_CurrencyInfo.GetBackpackCurrencyInfo and MAX_COINS or 0 do
        local info = C_CurrencyInfo.GetBackpackCurrencyInfo(i)
        if not info then
            break
        end
        local coin = coins[count + 1] or newCoin(window)
        coins[count + 1] = coin
        coin.id = info.currencyTypesID
        coin.icon:SetTexture(info.iconFileID)
        coin.many:SetText(BreakUpLargeNumbers(info.quantity))
        coin:SetWidth(coin.many:GetStringWidth() + 19)
        room = room - coin:GetWidth() - 14
        if room < 0 then
            break
        end
        count = count + 1
    end
    -- In the order of the game's list, the last one beside the gold.
    for i, coin in ipairs(coins) do
        coin:SetShown(i <= count)
        coin:ClearAllPoints()
        if i <= count then
            coin:SetPoint("RIGHT", i == count and window.money or coins[i + 1], "LEFT", -14, 0)
        end
    end
end

local function draw(window)
    local items, free, count, all = read(window)
    window.free = free
    arrange(window, items)
    window.used = {}
    local columns = columnsOf(window)
    local width = columns * STEP - GAP
    local x, y, height, used = 0, 0, 0, 0
    local function place(title, list)
        used = used + 1
        local head = window.heads[used] or ns.text(window.content, 12, "soft")
        window.heads[used] = head
        head:SetText(title)
        head:Show()
        local across = math.min(#list, columns)
        local wide = math.max(across * STEP - GAP, math.min(head:GetStringWidth() + 2, width))
        if x > 0 and x + wide > width then
            x, y, height = 0, y + height + 8, 0
        end
        head:ClearAllPoints()
        head:SetPoint("TOPLEFT", x, -y - 1)
        for i, item in ipairs(list) do
            if item then
                slotAt(window, item, x + (i - 1) % columns * STEP, y + TITLE + math.floor((i - 1) / columns) * STEP)
            end
        end
        x = x + wide + APART
        height = math.max(height, TITLE + math.ceil(#list / columns) * STEP - GAP)
    end
    for _, section in ipairs(window.sections) do
        local list = {}
        for i, key in ipairs(section.keys) do
            list[i] = items[key] and items[key].section == section.title and items[key] or false
        end
        place(section.title, list)
    end
    for i = used + 1, #window.heads do
        window.heads[i]:Hide()
    end
    for key, view in pairs(window.slots) do
        if not window.used[key] then
            view:Hide()
        end
    end
    height = math.max(y + height, STEP)
    window.content:SetSize(width, height)
    local low = window.fitOffer and window.fitOffer() or 0
    local most = UIParent:GetHeight() * 0.85 / ns.db[window.key .. "Scale"] - HEAD - FOOT - (window.more or 0) - low
    local seen = math.min(height, most)
    window.scroll:SetPoint("TOPLEFT", PAD, -HEAD - (window.more or 0))
    window.scroll:SetSize(width, seen)
    window.anchor.fit(width + 2 * PAD, seen + HEAD + FOOT + (window.more or 0) + low)
    window.anchor.place()
    scrollTo(window, window.scroll:GetVerticalScroll())
    window.space:SetText(all == 0 and "No tabs" or ("%d / %d"):format(all - count, all))
    window.full:SetShown(all > 0)
    window.full.fill:SetWidth(math.max(FULL * (all > 0 and (all - count) / all or 0), 0.01))
    window.drawMore()
    if ItemButtonUtil.GetItemContext() ~= nil then
        ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged)
    end
end

-- Many events come at once, so everything is drawn once at the end of the frame.
local waiting = false
local function redraw()
    if waiting then
        return
    end
    waiting = true
    C_Timer.After(0, function()
        waiting = false
        for _, window in ipairs({bags, bank}) do
            if window:IsShown() then
                draw(window)
            end
        end
    end)
end

-- Opening and closing.

local function open(window)
    if window:IsShown() then
        return
    end
    window.fresh, window.sorting, window.since, window.new = true, 0, GetTime(), {}
    window.scroll:SetVerticalScroll(0)
    window.anchor:Show()
    window.anchor:Raise() -- the unit frames lie on the same layer
    window:Show()
    draw(window)
end

local function toggle()
    opened = false
    if bags:IsShown() then
        bags:Hide()
    else
        PlaySound(SOUNDKIT.IG_BACKPACK_OPEN)
        open(bags)
    end
end

local function closed(window)
    if window:IsShown() then
        return -- only the whole interface was hidden
    end
    window.anchor:SetShown(ns.isUnlocked())
    if window == bags then
        PlaySound(SOUNDKIT.IG_BACKPACK_CLOSE)
        opened = false
        bags.search:SetText("")
        bags.search:ClearFocus()
        pointed = nil
        for key in pairs(bags.new) do
            local bag, slot = key:match("^(%-?%d+)_(%d+)$") -- the key ring counts below zero
            C_NewItems.RemoveNewItem(tonumber(bag), tonumber(slot))
        end
        -- Not when it opens: things would still move under the mouse. A bag you just emptied would be filled again.
        if ns.db.bagsSort and not bags.emptied and not InCombatLockdown() and not GetCursorInfo() then
            C_Container.SortBags()
        end
        bags.emptied = nil
    end
end

-- Above the window, so it hides nothing in it.
local function tell(button, window, title, ...)
    GameTooltip:SetOwner(button, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint("BOTTOM", window, "TOP", 0, 6)
    GameTooltip:SetPoint("LEFT", button)
    GameTooltip:SetText(title, 1, 1, 1)
    for _, line in ipairs({...}) do
        GameTooltip:AddLine(line, unpack(ns.COLORS.soft))
    end
    GameTooltip:Show()
end

-- place: counted from the right.
local function iconButton(window, sign, title, place, click)
    local button = ns.kit.button(window, "", 26, 26, click)
    button:SetPoint("TOPRIGHT", -PAD - (place - 1) * 30, -13)
    button.sign = ns.sign(button, sign, 18)
    button.sign:SetPoint("CENTER")
    button:HookScript("OnEnter", function() tell(button, window, title) end)
    button:HookScript("OnLeave", function() GameTooltip:Hide() end)
    return button
end

local function newWindow(key, name, title, x, y)
    local anchor = ns.anchor(key, title, x, y, 12 * STEP - GAP + 2 * PAD, 420)
    local window = ns.box(CreateFrame("Frame", name, anchor.body))
    window:Hide()
    window:SetAllPoints()
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", anchor:GetScript("OnDragStart"))
    window:SetScript("OnDragStop", anchor:GetScript("OnDragStop"))
    window.key, window.anchor = key, anchor
    ns.appear(window)
    local function drop()
        if window.free and GetCursorInfo() == "item" then
            C_Container.PickupContainerItem(window.free.bag, window.free.slot)
        end
    end
    window:SetScript("OnReceiveDrag", drop)
    window:SetScript("OnMouseUp", drop)
    window.slots, window.heads, window.used, window.sections, window.new = {}, {}, {}, {}, {}
    window.sorting, window.since = 0, 0
    local scroll = CreateFrame("ScrollFrame", nil, window)
    scroll:SetPoint("TOPLEFT", PAD, -HEAD)
    scroll:SetSize(10, 10)
    window.scroll, window.content = scroll, CreateFrame("Frame", nil, scroll)
    window.content:SetSize(10, 10)
    scroll:SetScrollChild(window.content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) scrollTo(window, scroll:GetVerticalScroll() - delta * STEP) end)
    window.thumb = ns.block(window, "edge")
    window.space = ns.text(window, 13, "soft")
    window.space:SetPoint("BOTTOMLEFT", PAD, 17)
    window.full = CreateFrame("Frame", nil, window)
    window.full:SetSize(FULL, 3)
    window.full:SetPoint("TOPLEFT", window.space, "BOTTOMLEFT", 0, -4)
    ns.block(window.full, "track"):SetAllPoints()
    window.full.fill = ns.block(window.full, "text", "OVERLAY")
    window.full.fill:SetPoint("TOPLEFT")
    window.full.fill:SetPoint("BOTTOMLEFT")
    window.money = ns.text(window, 13)
    window.money:SetPoint("BOTTOMRIGHT", -PAD, 13)
    window.purse = CreateFrame("Frame", nil, window)
    window.purse:SetPoint("TOPLEFT", window.money, -6, 6)
    window.purse:SetPoint("BOTTOMRIGHT", window.money, 6, -6)
    window.purse:SetScript("OnEnter", ns.showGold)
    window.purse:SetScript("OnLeave", function() GameTooltip:Hide() end)
    window.purse:SetMouseClickEnabled(false) -- the window is still pulled there
    window:SetScript("OnHide", closed)
    table.insert(UISpecialFrames, name)
    anchor:SetToplevel(true)
    anchor.strata = "MEDIUM"
    anchor:SetFrameStrata("MEDIUM")
    anchor:Hide()
    return window
end

-- The bags change several times until the game is done, so the tick waits until they are quiet.
local movedAt = 0
local function finishLater(button, tries)
    C_Timer.After(0.4, function()
        if GetTime() - movedAt < 0.4 and tries > 1 then
            finishLater(button, tries - 1)
        else
            ns.finish(button)
        end
    end)
end

local function sort(window, sorter)
    window.fresh = true
    if not InCombatLockdown() then
        window.sorting, movedAt = GetTime() + 2, GetTime()
        sorter()
        finishLater(window.sorts, 12)
    end
    redraw()
end

-- Containers open by themselves, one after the other. With a merchant or the mail open the same call would sell or send the
-- item, so nothing happens while any window of that kind is there. What was in the bags at the login may be kept on purpose:
-- it waits for the button.
local PAUSE, ROOM, TRIES = 0.7, 4, 2 -- seconds between two, free slots that have to stay, then it is locked or not for you
local atLogin, tries, all, waits = nil, {}, false, false

local function boxes()
    local list, free = {}, 0
    for _, bag in ipairs(ownBags()) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if not info then
                free = free + ((bag == Enum.BagIndex.ReagentBag or ns.forever and bag == Enum.BagIndex.Keyring) and 0 or 1)
            elseif info.hasLoot then
                local id = C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(bag, slot))
                local stuck = tries[id] and tries[id].count == info.stackCount and tries[id].times >= TRIES
                if not stuck then
                    list[#list + 1] = {bag = bag, slot = slot, id = id, count = info.stackCount, locked = info.isLocked}
                end
            end
        end
    end
    return list, free
end

-- Over in a moment.
local function isBusy()
    return SpellIsTargeting() or GetCursorInfo() ~= nil or LootFrame:IsShown() or type((UnitCastingInfo("player"))) ~= "nil"
        or type((UnitChannelInfo("player"))) ~= "nil"
end

-- What stands in the way until you change it, in words.
local function whyNot(free)
    local _, place = IsInInstance()
    if free < ROOM then
        return "Not enough room", ("Opening needs %d free slots in your bags."):format(ROOM)
    elseif place == "arena" or place == "pvp" then
        return "Not opened", "Not in arenas and battlegrounds."
    elseif InCombatLockdown() then
        return "Not opened", "Not in a fight."
    elseif UnitIsDeadOrGhost("player") then
        return "Not opened", "Not while you are dead."
    elseif IsStealthed() then
        return "Not opened", "It would end your stealth."
    elseif UnitInVehicle("player") then
        return "Not opened", "Not in a vehicle."
    end
    for _, kind in pairs(Enum.PlayerInteractionType) do
        if kind ~= 0 and C_PlayerInteractionManager.IsInteractingWithNpcOfType(kind) then
            return "Not opened", "Close the other window first."
        end
    end
end

local openSoon

local function openNext()
    waits = false
    local list, free = boxes()
    local due
    for _, box in ipairs(list) do
        local old = atLogin and atLogin[box.id] or 0
        if not box.locked and (all or ns.db.bagsBoxes == "all" or ns.db.bagsBoxes == "new" and atLogin and box.count > old) then
            due = due or box
        end
    end
    if not due then
        all = false
        return
    end
    local title, reason = whyNot(free)
    if title then
        if all then
            all = false
            ns.tell(title, reason)
        end
    elseif isBusy() then
        if all then
            openSoon()
        end
    else
        local tried = tries[due.id]
        if not tried or tried.count ~= due.count then
            tried = {count = due.count, times = 0}
            tries[due.id] = tried
        end
        tried.times = tried.times + 1
        C_Container.UseContainerItem(due.bag, due.slot)
        waits = true
        C_Timer.After(PAUSE, openNext)
    end
end

-- Asked for by everything that may have been in the way before.
function openSoon()
    if not waits then
        waits = true
        C_Timer.After(PAUSE, openNext)
    end
end

local function noteBoxes()
    atLogin = {}
    for _, box in ipairs((boxes())) do
        atLogin[box.id] = box.count
    end
    openSoon()
end
ns.noteBoxes = noteBoxes

-- The bags themselves, folded away above the items.
local BAG = 30
local STRIP = BAG + 20

local function slotOf(bag)
    return bag ~= Enum.BagIndex.Backpack and C_Container.ContainerIDToInventoryID(bag) or nil
end

-- Everything out of one bag into the free slots of the ordinary others. The server may refuse a move, so it looks again until
-- the bag is empty.
local function empty(bag)
    local till = GetTime() + 4
    bags.emptied = true
    local function step()
        if InCombatLockdown() or GetCursorInfo() then
            return
        end
        local free = {}
        for _, other in ipairs(ownBags()) do
            if other ~= bag and other ~= Enum.BagIndex.ReagentBag and not isSpecial(other) then
                for slot = 1, C_Container.GetContainerNumSlots(other) do
                    if not C_Container.GetContainerItemInfo(other, slot) then
                        free[#free + 1] = {other, slot}
                    end
                end
            end
        end
        local left, stuck = false, false
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            left = left or info ~= nil
            if info and not info.isLocked then
                local to = table.remove(free, 1)
                if to then
                    C_Container.PickupContainerItem(bag, slot)
                    C_Container.PickupContainerItem(to[1], to[2])
                else
                    stuck = true
                end
            end
        end
        if stuck then
            UIErrorsFrame:AddMessage("No room for everything in the other bags.", 1, 0.3, 0.3)
        elseif left and GetTime() < till then
            C_Timer.After(0.3, step)
        end
        bags.fresh, bags.sorting = true, GetTime() + 1
        redraw()
    end
    step()
end

local function pointAt(bag)
    pointed = bag
    for key in pairs(bags.used) do
        shade(bags.slots[key])
    end
end

local function newBagButton(strip, bag)
    local view = ns.flatIcon(strip, BAG)
    local slot = slotOf(bag)
    local button = CreateFrame("Button", nil, view)
    button:SetAllPoints()
    button:SetFrameLevel(view:GetFrameLevel() + 3)
    view.size = ns.text(button, 11, "text", "OUTLINE")
    view.size:SetPoint("BOTTOMRIGHT", -2, 2)
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, 0.18)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    local function put()
        if slot then
            PutItemInBag(slot)
        else
            PutItemInBackpack()
        end
    end
    local function take()
        if slot then
            PickupBagFromSlot(slot)
        end
    end
    button:SetScript("OnClick", function(_, which)
        if which == "RightButton" then
            if slot then
                empty(bag)
            end
        elseif GetCursorInfo() then
            put()
        else
            take()
        end
    end)
    button:SetScript("OnDragStart", take)
    button:SetScript("OnReceiveDrag", put)
    local function point()
        local size = C_Container.GetContainerNumSlots(bag)
        local used = size - C_Container.GetContainerNumFreeSlots(bag)
        local item = slot and size > 0 and GetInventoryItemID("player", slot)
        pointAt(used > 0 and bag or nil)
        if size == 0 then
            tell(button, bags, bag == Enum.BagIndex.ReagentBag and "No reagent bag" or "No bag", "Drop one here")
        else
            tell(button, bags, item and C_Item.GetItemNameByID(item) or slot and "Bag" or "Backpack", used == 0 and "Empty" or ("%d / %d"):format(used, size),
                slot and used > 0 and "Right-click to empty" or nil)
        end
    end
    button:SetScript("OnEnter", point)
    button:SetScript("OnLeave", function()
        pointAt(nil)
        GameTooltip:Hide()
    end)
    view.button, view.bag = button, bag
    function view.draw()
        local size = C_Container.GetContainerNumSlots(bag)
        view.art:SetTexture(not slot and "Interface\\Buttons\\Button-Backpack-Up" or size > 0 and GetInventoryItemTexture("player", slot) or nil)
        view.size:SetText(size > 0 and size or "")
        if GameTooltip:GetOwner() == button and GameTooltip:IsShown() then
            point()
        end
    end
    return view
end

local function newStrip(window)
    local strip = CreateFrame("Frame", nil, window)
    strip:SetPoint("TOPLEFT", PAD, -HEAD)
    strip:SetSize(6 * STEP, BAG)
    local rule = ns.block(strip, "edge")
    rule:SetPoint("TOPLEFT", window, PAD, -HEAD - BAG - 10)
    rule:SetPoint("TOPRIGHT", window, -PAD, -HEAD - BAG - 10)
    rule:SetHeight(1)
    strip:Hide()
    strip.views = {}
    for _, bag in ipairs(ownBags()) do
        if not (ns.forever and (bag == Enum.BagIndex.Keyring or bag == Enum.BagIndex.ReagentBag)) then
            local view = newBagButton(strip, bag)
            view:SetPoint("LEFT", #strip.views * (BAG + GAP), 0)
            strip.views[#strip.views + 1] = view
        end
    end
    function window.unfold(on)
        strip:SetShown(on)
        window.more = on and STRIP or nil
        ns.tint(window.folds.sign, ns.COLORS[on and "lightblue" or "text"])
        window.folds.rim:SetShown(on)
        if window:IsShown() then
            redraw()
        end
    end
    window.folds = iconButton(window, "bags", "Bags", 1, function()
        ns.db.bagsRow = not strip:IsShown()
        window.unfold(ns.db.bagsRow)
    end)
    window.folds.rim = ns.outline(window.folds, "lightblue", 0)
    window.folds:ClearAllPoints()
    window.folds:SetPoint("TOPLEFT", PAD, -13)
    window.strip = strip
    window.unfold(ns.db.bagsRow)
end

-- Full bags: a line above the foot names what you lose the least by selling. At a merchant a button sells it, elsewhere it
-- deletes it: grey things at once, anything else asks for a second click. The next one takes the same place, until the bags close.
local OFFER, AGAIN = 44, 0.5
local merchant = false
local function newOffer(window)
    local offer = CreateFrame("Frame", nil, window)
    offer:SetPoint("BOTTOMLEFT", PAD, FOOT)
    offer:SetPoint("BOTTOMRIGHT", -PAD, FOOT)
    offer:SetHeight(OFFER - 8)
    offer.icon = ns.flatIcon(offer, 30)
    offer.icon:SetPoint("LEFT")
    offer.icon.cooldown:Hide()
    offer.name = ns.text(offer, 13, "text")
    offer.name:SetPoint("BOTTOMLEFT", offer.icon, "BOTTOMRIGHT", 8, 0)
    local why = ns.text(offer, 11, "soft")
    why:SetPoint("TOPLEFT", offer.icon, "TOPRIGHT", 8, 0)
    why:SetText("Worth the least")
    offer.name:SetJustifyH("LEFT")
    offer.name:SetWordWrap(false)
    offer.worth = ns.text(offer, 13, "soft")
    offer.sell = ns.kit.button(offer, "Sell", 56, 26, function()
        local one = offer.one
        local now = one and C_Container.GetContainerItemInfo(one.bag, one.slot)
        if not now or now.itemID ~= one.info.itemID or now.isLocked or GetTime() < (offer.till or 0) then
            return
        end
        offer.till = GetTime() + AGAIN -- a double click means only this one
        if merchant then
            C_Container.UseContainerItem(one.bag, one.slot)
        elseif now.quality > 0 and offer.asked ~= C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(one.bag, one.slot)) then
            offer.asked = C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(one.bag, one.slot))
            offer.sell.label:SetText("Sure?")
        elseif not GetCursorInfo() then
            C_Container.PickupContainerItem(one.bag, one.slot)
            local kind, item = GetCursorInfo()
            if kind == "item" and item == one.info.itemID then
                DeleteCursorItem()
            else
                ClearCursor()
            end
        end
    end)
    offer.sell:HookScript("OnLeave", function()
        offer.asked = nil
        offer.sell.label:SetText(merchant and "Sell" or "Delete")
    end)
    offer.sell:SetPoint("RIGHT")
    offer:EnableMouse(true)
    local function point(on)
        pointed = on and offer.one and offer.one.bag .. "_" .. offer.one.slot or nil
        for key in pairs(window.used) do
            shade(window.slots[key])
        end
    end
    offer:SetScript("OnEnter", function()
        point(true)
        tell(offer, window, "Your bags are full", merchant and "Sell this first" or "Delete this or sell it at a merchant")
    end)
    offer:SetScript("OnLeave", function()
        point(false)
        GameTooltip:Hide()
    end)
    offer:Hide()
    window:HookScript("OnHide", function() offer.stays = nil end)
    window.offer = offer
    function window.fitOffer()
        local full = C_Container.CalculateTotalNumberOfFreeBagSlots() == 0
        offer.stays = window:IsShown() and (offer.stays or full)
        local one = ns.db.bagsCheapest and (full or offer.stays) and ns.cheapest() or nil
        offer.one = one
        offer:SetShown(one ~= nil)
        if not one then
            return 0
        end
        offer.icon.art:SetTexture(one.info.iconFileID)
        offer.asked = nil
        offer.sell.label:SetText(merchant and "Sell" or "Delete")
        offer.worth:SetText(GetMoneyString(one.worth, true))
        offer.worth:ClearAllPoints()
        offer.worth:SetPoint("RIGHT", -66, 0)
        offer.name:SetText(one.info.itemName .. (one.info.stackCount > 1 and " x" .. one.info.stackCount or ""))
        offer.name:SetWidth(columnsOf(window) * STEP - GAP - 38 - offer.worth:GetStringWidth() - 76)
        return OFFER
    end
end

local function newBags()
    local window = newWindow("bags", "SlideUIBags", "Bags", 440, 20)
    -- At the lower right, above damage meter and tooltip, until you pull it elsewhere. It stays there while it is open.
    local right, low
    function window.anchor.home()
        if not low or not window:IsShown() then
            right, low = ns.tooltipSpot()
        end
        return "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", right, low
    end
    window.bagList = ownBags
    newStrip(window)
    newOffer(window)
    local openAll = ns.kit.button(window, "", 78, 26, function()
        all = true
        if not waits then
            openNext()
        end
    end)
    window.openAll = openAll
    window.drawMore = function()
        local taken = PAD + FULL
        for _, view in ipairs(window.strip.views) do
            view.draw()
        end
        local count = 0
        for _, box in ipairs((boxes())) do
            count = count + box.count
        end
        openAll:SetShown(count > 0)
        openAll:SetPoint("BOTTOMLEFT", taken + 12, 8)
        taken = taken + (count > 0 and 90 or 0)
        showMoney(window, GetMoney(), taken)
        showCoins(window, taken)
        openAll.label:SetText("Open " .. count)
    end
    window.coins = {}
    iconButton(window, "close", "Close", 1, function() window:Hide() end)
    window.sorts = iconButton(window, "sort", "Sort", 2, function() sort(window, C_Container.SortBags) end)
    local field = ns.box(CreateFrame("Frame", nil, window), "track")
    field:SetPoint("TOPLEFT", PAD + 34, -13)
    field:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", -PAD - 64, -39)
    local search = CreateFrame("EditBox", nil, field)
    search:SetPoint("TOPLEFT", 9, 0)
    search:SetPoint("BOTTOMRIGHT", -28, 0)
    search:SetFont(ns.FONT, 13, "")
    search:SetTextColor(unpack(ns.COLORS.text))
    search:SetAutoFocus(false)
    local hint = ns.text(field, 13, "soft")
    hint:SetPoint("LEFT", 9, 0)
    hint:SetText("Search")
    local function clear()
        search:SetText("")
        search:ClearFocus()
    end
    search:SetScript("OnEscapePressed", clear)
    local wipeOut = CreateFrame("Button", nil, field)
    wipeOut:SetSize(26, 26)
    wipeOut:SetPoint("RIGHT")
    wipeOut:Hide()
    ns.closeSign(wipeOut, 16)
    ns.tint(wipeOut.sign, ns.COLORS.soft)
    ns.answer(wipeOut, wipeOut.sign, ns.COLORS.soft)
    wipeOut:SetScript("OnClick", clear)
    window.clear = wipeOut
    search:SetScript("OnEnterPressed", function() search:ClearFocus() end)
    search:SetScript("OnTextChanged", function()
        query = search:GetText():lower()
        hint:SetShown(query == "")
        wipeOut:SetShown(query ~= "")
        for _, each in ipairs({bags, bank}) do
            for key in pairs(each.used) do
                shade(each.slots[key])
            end
        end
    end)
    window.search = search
    return window
end

-- Bank and warband bank. The game's own panel stays open unseen, because it tells right clicks which bank to fill.

local function setBank(kind)
    bank.kind = kind
    BankPanel:SetBankType(kind)
    ItemButtonUtil.TriggerEvent(ItemButtonUtil.Event.ItemContextChanged)
    bank.fresh, bank.new = true, {}
    bank.scroll:SetVerticalScroll(0)
end

local function depositAll(button)
    local account = Enum.BankType.Account
    local refund = ItemUtil.IteratePlayerInventory(function(location)
        return C_Bank.IsItemAllowedInBankType(account, location) and C_Item.CanBeRefunded(location)
    end)
    if refund then
        StaticPopup_Show("ACCOUNT_BANK_DEPOSIT_ALL_NO_REFUND_CONFIRM", nil, nil, {bankType = account})
    else
        movedAt = GetTime()
        C_Bank.AutoDepositItemsIntoBank(account)
        finishLater(button, 12)
    end
end

local function newBank()
    local window = newWindow("bank", "SlideUIBank", "Bank", -440, 20)
    local character, account = Enum.BankType.Character, Enum.BankType.Account
    window.kind = character
    window.bagList = function() return bankBags(window.kind) end
    window.tabs, window.buy = {}, {}
    for i, tab in ipairs({{character, "Bank"}, {account, "Warband"}}) do
        local button = ns.kit.button(window, tab[2], 84, 26, function()
            setBank(tab[1])
            redraw()
        end)
        button:SetPoint("TOPLEFT", PAD + (i - 1) * 90, -13)
        window.tabs[tab[1]] = button
        -- Only the game's own button may buy, so it gets no click of ours.
        local buy = ns.box(CreateFrame("Button", nil, window, "BankPanelPurchaseButtonScriptTemplate"), "raised")
        ns.answer(buy)
        buy:SetAttribute("overrideBankType", tab[1])
        buy:SetSize(70, 26)
        buy:SetPoint("TOPLEFT", PAD + 180, -13)
        local label = ns.text(buy, 13)
        label:SetPoint("CENTER")
        label:SetText("Buy tab")
        window.buy[tab[1]] = buy
    end
    iconButton(window, "close", "Close", 1, function() C_Bank.CloseBankFrame() end)
    window.sorts = iconButton(window, "sort", "Sort", 2, function()
        sort(window, window.kind == account and C_Container.SortAccountBankBags or C_Container.SortBankBags)
    end)
    local extras = CreateFrame("Frame", nil, window)
    extras:SetSize(10, 26)
    extras:SetPoint("BOTTOMLEFT", PAD + FULL + 12, 8)
    ns.kit.button(extras, "Deposit items", 104, 26, depositAll):SetPoint("LEFT")
    ns.kit.button(extras, "Gold in", 64, 26, function()
        StaticPopup_Show("BANK_MONEY_DEPOSIT", nil, nil, {bankType = account})
    end):SetPoint("LEFT", 110, 0)
    ns.kit.button(extras, "Gold out", 64, 26, function()
        StaticPopup_Show("BANK_MONEY_WITHDRAW", nil, nil, {bankType = account})
    end):SetPoint("LEFT", 180, 0)
    window.drawMore = function()
        for kind, button in pairs(window.tabs) do
            ns.lit(button, kind == window.kind)
            button:SetShown(C_Bank.CanUseBank(kind) == true)
            window.buy[kind]:SetShown(kind == window.kind and C_Bank.FetchNextPurchasableBankTabData(kind) ~= nil)
        end
        extras:SetShown(window.kind == account)
        window.money:SetText("")
        if window.kind == account then
            showMoney(window, C_Bank.FetchDepositedMoney(account), PAD + FULL + 12 + 244)
        end
    end
    return window
end

local function openBank()
    atBank = true
    BankPanel:SetAlpha(0)
    BankPanel:EnableMouse(false)
    BankPanel:EnableKeyboard(false)
    for _, part in ipairs({"MoneyFrame", "AutoDepositFrame", "Header"}) do
        if BankPanel[part] then
            BankPanel[part]:Hide()
        end
    end
    BankPanel:Show()
    local character, account = Enum.BankType.Character, Enum.BankType.Account
    local kind = bank.kind
    if not C_Bank.CanUseBank(kind) then
        kind = kind == character and account or character
    end
    setBank(kind)
    open(bank)
end

local function closeBank()
    atBank = false
    bank:Hide()
    BankPanel:Hide()
end

-- What was there before.

local KEYS = {"OPENALLBAGS", "TOGGLEBACKPACK", "TOGGLEREAGENTBAG", "TOGGLEBAG1", "TOGGLEBAG2", "TOGGLEBAG3", "TOGGLEBAG4"}

local function bindKeys(owner)
    if InCombatLockdown() then
        return
    end
    ClearOverrideBindings(owner)
    for _, command in ipairs(KEYS) do
        for _, key in ipairs({GetBindingKey(command)}) do
            SetOverrideBindingClick(owner, true, key, "SlideUIBagsKey")
        end
    end
end

-- BetterBags stays loaded but no longer opens anything. That lasts until the next reload and saves nothing.
local function quietBetterBags()
    local ace = C_AddOns.IsAddOnLoaded("BetterBags") and LibStub and LibStub("AceAddon-3.0", true)
    local other = ace and ace:GetAddon("BetterBags", true)
    if not other then
        return
    end
    for _, name in ipairs({"ToggleAllBags", "OpenInteractionWindow", "CloseInteractionWindow", "CharacterPanelShown",
            "CharacterPanelHidden", "CloseSpecialWindows"}) do
        other[name] = nothing
    end
    for _, window in pairs(other.Bags or {}) do
        window.Show = nothing
    end
    BetterBags_ToggleBags = toggle -- its key bindings call this
end

local function hideGameBags()
    local attic = CreateFrame("Frame")
    attic:Hide()
    ContainerFrameCombinedBags:SetParent(attic)
    for i = 1, 6 do
        _G["ContainerFrame" .. i]:SetParent(attic)
    end
    BankFrame:SetParent(attic)
    for _, script in ipairs({"OnShow", "OnHide", "OnEvent"}) do
        BankFrame:SetScript(script, nil)
    end
    MainMenuBarBackpackButton:SetScript("OnClick", function()
        if not PutItemInBackpack() then -- says whether an item was on the mouse
            toggle()
        end
    end)
    local held
    for _, name in ipairs({"CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot"}) do
        if _G[name] then
            _G[name]:HookScript("PreClick", function() held = CursorHasItem() end)
            _G[name]:HookScript("OnClick", function()
                if not held then
                    toggle()
                end
            end)
        end
    end
    hooksecurefunc("ToggleAllBags", function(caller)
        if caller == nil then
            toggle()
        end
    end)
    -- Escape hides both windows by itself. The bank has to be told, but not from inside the hiding.
    hooksecurefunc("CloseSpecialWindows", function()
        if atBank then
            C_Bank.CloseBankFrame()
        end
    end)
end

local PLACES = {"TradePartner", "Banker", "CharacterBanker", "AccountBanker", "Merchant", "MailInfo", "Auctioneer", "GuildBanker",
    "ScrappingMachine", "ItemUpgrade"}

local function onEvent(owner, event, first, second)
    if event == "BAG_UPDATE_DELAYED" then
        movedAt = GetTime()
    end
    if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" or event == "LOOT_CLOSED" then
        openSoon()
    end
    if first == Enum.PlayerInteractionType.Merchant and (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE") then
        merchant = event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW"
        redraw()
    end
    if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        if contents[first] and ns.db.bagsOpen and not bags:IsShown() and not GameMenuFrame:IsShown() then
            open(bags)
            opened = true
        end
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        if contents[first] and opened then
            bags:Hide()
        end
    elseif event == "BANKFRAME_OPENED" then
        openBank()
    elseif event == "BANKFRAME_CLOSED" then
        closeBank()
    elseif event == "UPDATE_BINDINGS" or event == "PLAYER_REGEN_ENABLED" then
        bindKeys(owner)
    elseif event == "BAG_UPDATE_COOLDOWN" then
        for _, window in ipairs({bags, bank}) do
            for key in pairs(window:IsShown() and window.used or {}) do
                drawCooldown(window.slots[key])
            end
        end
    elseif event == "LOOT_CLOSED" then
        return
    elseif event == "ITEM_LOCK_CHANGED" then
        if second then
            redraw()
        end
    elseif event == "ITEM_DATA_LOAD_RESULT" then
        if bags.loading or bank.loading then
            redraw()
        end
    else
        redraw()
    end
end

local function start()
    for title, names in pairs(CLASSES) do
        for _, name in ipairs(names) do
            sectionOf[Enum.ItemClass[name]] = title
        end
    end
    for _, name in ipairs(PLACES) do
        local place = Enum.PlayerInteractionType[name]
        if place then
            contents[place] = true
        end
    end
    bags, bank = newBags(), newBank()
    local key = CreateFrame("Button", "SlideUIBagsKey", UIParent)
    key:SetScript("OnClick", toggle)
    quietBetterBags()
    hideGameBags()
    local events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "BANKFRAME_OPENED",
            "BANKFRAME_CLOSED", "UPDATE_BINDINGS", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_DELAYED", "LOOT_CLOSED", "BAG_CONTAINER_UPDATE",
            "BAG_UPDATE_COOLDOWN", "ITEM_LOCK_CHANGED", "ITEM_DATA_LOAD_RESULT", "EQUIPMENT_SETS_CHANGED", "PLAYER_MONEY",
            "BANK_TABS_CHANGED", "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED"}) do
        events:RegisterEvent(event)
    end
    if C_CurrencyInfo.GetBackpackCurrencyInfo then
        events:RegisterEvent("CURRENCY_DISPLAY_UPDATE")
        for _, name in ipairs({"SetCurrencyBackpack", "SetCurrencyBackpackByID"}) do
            if C_CurrencyInfo[name] then
                hooksecurefunc(C_CurrencyInfo, name, function() redraw() end)
            end
        end
    end
    events:SetScript("OnEvent", onEvent)
    ns.every(0.2, function()
        for _, window in ipairs({bags, bank}) do
            if window.untidy and window:IsShown() and not window:IsMouseOver() then
                redraw()
            end
        end
    end)
    bindKeys(events)
    C_Timer.After(4, noteBoxes) -- the bags are not all there at the login
    ns.frameGroups.bags = {update = function()
        for _, window in ipairs({bags, bank}) do
            window.anchor:SetShown(window:IsShown() or ns.isUnlocked())
            window.fresh = true
        end
        redraw()
    end}
end

local function whole(value)
    return ("%d"):format(value)
end

local function page(on)
    local kit = ns.kit
    kit.toggle(on, "bagsNew", "Show new items separately", "New items stand at the top until you close the bags.")
    kit.choice(on, "bagsBoxes", "Open boxes automatically", "New: only boxes you just got.", {{"never", "Never"}, {"new", "New"}, {"all", "All"}})
    kit.toggle(on, "bagsSort", "Sort bags automatically", "Sorts when you close the bags, so nothing moves while you click.")
    kit.toggle(on, "bagsOpen", "Open bags automatically", "At merchants, mail, bank and auction house.")
    kit.toggle(on, "bagsCheapest", "When full, offer what to drop", "The cheapest item goes first. Never tools, quest items, reagents or gear sets.")
    for _, key in ipairs({"bags", "bank"}) do
        kit.slider(on, key .. "Columns", key == "bags" and "Bag slots per row" or "Bank slots per row", LEAST[key], 20, 1, whole)
    end
end

ns.module({key = "bags", name = "Bags", text = "All your bags in one window, and the bank in another.", default = false, start = start, page = page})
