-- What is missing before the next fight in WoW Forever, one icon each with a word below: your own buffs, a weapon without its poison,
-- a pet that isn't happy, low mana, ammunition, reagents, worn gear. A click casts the buff, feeds the pet or lets
-- you drink. Never in fights: the buttons can't change there, and nothing of this can be helped then.
local _, ns = ...
local readable = ns.readable
local MOST, SIZE, GAP = 5, 38, 14
local ARROW_SIZE = 22
local FEED, FED, POISONS, AMMO, ARROW = 6991, 1539, 2842, 0, 2512
-- What each class wears for longer than a fight, checked against all its spells there. Any of a line is enough, the first one you
-- know is cast. Spells of any rank, compared by name. again: rather the one you wore last. pet: only while yours is there. tank:
-- only for whoever has that role. rage: only while there is some for it. WoW Forever has some under other numbers than the game
-- they come from. Left out is what only some fights want, such as Shadow Protection: whoever wants it adds it to the list.
local BUFFS = {
    WARRIOR = {{6673, 403215, again = true, rage = true}, {461475}},
    MAGE = {{1459, 23028}, {428741, 6117, 7302, 168, again = true}},
    PRIEST = {{1243, 21562}, {588}, {14752, 27681}, {15473}, {2652, 18137}},
    WARLOCK = {{403619, 706, 687, again = true}, {19028, pet = true}},
    DRUID = {{1126, 21849}, {467}},
    HUNTER = {{13165, 13163, 5118, 13159, 13161, 20043, 415423, 469145}, {19506}, {409580}},
    SHAMAN = {{324, 408510, 408514, again = true}},
    -- Blessings, then auras.
    PALADIN = {{19740, 19742, 20217, 25782, 25894, 25898, again = true}, {465, 7294, 19746, 20218, 19876, 19888, 19891, again = true},
        {25780, tank = true}},
}
if ns.forever and BUFFS[ns.class] then
    local all = {}
    for _, line in ipairs(BUFFS[ns.class]) do
        for _, spell in ipairs(line) do
            all[#all + 1] = spell
        end
    end
    ns.addList({key = "needs", name = "Buffs", spells = all})
end
local ENCHANTS = {8017, 8024, 8033, 8232} -- what a shaman puts on a weapon
-- What a rogue and a warrior put on it, the best at the end: wound, mind-numbing, crippling, deadly and instant poison. Stones by
-- what they are for.
local POISON_ITEMS = {10918, 10920, 10921, 10922, 5237, 6951, 9186, 3775, 3776, 2892, 2893, 8984, 8985, 20844, 6947, 6949, 6950, 8926, 8927, 8928}
local SHARP, BLUNT = {2862, 2863, 2871, 7964, 12404, 18262}, {3239, 3240, 3241, 7965, 12643}
local STONES = {}
for _, kind in ipairs({"Axe1H", "Axe2H", "Sword1H", "Sword2H", "Polearm", "Dagger"}) do
    STONES[Enum.ItemWeaponSubclass[kind]] = SHARP
end
for _, kind in ipairs({"Mace1H", "Mace2H", "Staff"}) do
    STONES[Enum.ItemWeaponSubclass[kind]] = BLUNT
end
-- {items of which one is enough, the spell that eats them, how many there should be}. Only what somebody in a city sells: a warlock's
-- soul shards come from fights.
local REAGENTS = {
    MAGE = {{{17020}, 23028, 5}, {{17031}, 3561, 2}, {{17031}, 3567, 2}},
    PRIEST = {{{17028, 17029}, 21562, 5}},
    PALADIN = {{{21177}, 25782, 20}, {{17033}, 19752, 1}},
    SHAMAN = {{{17030}, 20608, 1}},
    DRUID = {{{17021, 17026}, 21849, 5}},
    ROGUE = {{{5140}, 1856, 3}},
}
local anchor, buttons = nil, {} -- what is clicked, unseen, as only that can't change in a fight
local pictures -- what is seen

local function knows(spell)
    local name = C_Spell.GetSpellName(spell)
    return ns.known(spell) or name ~= nil and C_Spell.GetSpellInfo(name) ~= nil -- by name only what is in your book, in any rank
end

local function wornLast()
    SlideUIProfiles.wornBuffs = SlideUIProfiles.wornBuffs or {}
    local me = UnitGUID("player")
    SlideUIProfiles.wornBuffs[me] = SlideUIProfiles.wornBuffs[me] or {}
    return SlideUIProfiles.wornBuffs[me]
end

local function fits(line)
    return not (line.pet and (not readable(UnitExists("pet")) or readable(UnitIsDead("pet"))))
        and not (line.tank and ns.saved.threatRole ~= "tank" and readable(UnitGroupRolesAssigned("player")) ~= "TANK")
end

-- The lines above, and one for each spell you added yourself.
local lines, linesAt
local function linesNow(on)
    if linesAt ~= ns.listsAt then
        lines, linesAt = {}, ns.listsAt
        local ours = {}
        for i, line in ipairs(BUFFS[ns.class] or {}) do
            lines[i] = line
            for _, spell in ipairs(line) do
                ours[spell] = true
            end
        end
        for spell in pairs(on) do
            if not ours[spell] then
                lines[#lines + 1] = {spell}
            end
        end
    end
    return lines
end

local function addBuffs(list)
    local last, on = wornLast(), BUFFS[ns.class] and ns.spells("needs") or {}
    for i, line in ipairs(linesNow(on)) do
        local cast, there = line.again and last[i] and on[last[i]] and knows(last[i]) and last[i] or nil, false
        for _, spell in ipairs(line) do
            cast = cast or on[spell] and knows(spell) and spell or nil
            if not there and ns.ownBuff(spell) then
                there = true
                if line.again and knows(spell) then
                    last[i] = spell
                end
            end
        end
        if cast and not there and fits(line) and (not line.rage or C_Spell.IsSpellUsable(cast)) then
            local name = C_Spell.GetSpellName(cast)
            list[#list + 1] = {icon = C_Spell.GetSpellTexture(cast), word = "Buff", tip = "This buff is missing", about = {"Spell", cast}, from = "Which buffs", act = {type = "spell", spell = name, unit = "player"}}
        end
    end
end

-- The best of these items you may use: where it lies, as the click wants it, its icon and its number.
local function carried(ids)
    local best, at, icon, id = 0, nil, nil, nil
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local item = C_Container.GetContainerItemInfo(bag, slot)
            local rank = item and not item.isLocked and tIndexOf(ids, item.itemID) or 0
            if rank > best and C_Item.IsUsableItem(item.itemID) then
                best, at, icon, id = rank, bag .. " " .. slot, item.iconFileID, item.itemID
            end
        end
    end
    return at, icon, id
end

local function addWeapon(list, slot, hand, words)
    local weapon = GetInventoryItemID("player", slot)
    if not weapon or select(6, C_Item.GetItemInfoInstant(weapon)) ~= Enum.ItemClass.Weapon then
        return
    end
    local icon, word, act, about
    local function put(ids)
        local at, art, id = carried(ids)
        if at then
            icon, act, about = art, {type = "item", item = at, ["target-slot"] = slot}, {"Item", id}
        end
    end
    if ns.class == "ROGUE" and knows(POISONS) then
        icon, word, about = C_Spell.GetSpellTexture(POISONS), "Poison", {"Spell", POISONS}
        put(POISON_ITEMS)
    elseif ns.class == "WARRIOR" then -- only with a stone in the bags
        word = "Weapon"
        put(STONES[select(7, C_Item.GetItemInfoInstant(weapon))] or {})
    elseif ns.class == "SHAMAN" and hand == Enum.WeaponSlot.MainHand then
        for _, spell in ipairs(ENCHANTS) do
            if knows(spell) then
                icon, word, about = C_Spell.GetSpellTexture(spell), "Weapon", {"Spell", spell}
                act = {type = "spell", spell = C_Spell.GetSpellName(spell)}
            end
        end
    end
    if not icon then
        return
    end
    for _, one in ipairs(C_Item.GetWeaponEnchantInfo(hand)) do
        if readable(one.hasEnchant) ~= false then
            return
        end
    end
    list[#list + 1] = {icon = icon, word = word, tip = words, about = about, from = "Buffs", act = act}
end

-- The best food your pet eats: bag, slot, icon and number.
local function petFood()
    local best, bag, slot, icon, id
    for one = 0, NUM_BAG_SLOTS do
        for place = 1, C_Container.GetContainerNumSlots(one) do
            local item = C_Container.GetContainerItemInfo(one, place)
            if item and not item.isLocked and C_PetInfo.CanPetEatItem(item.itemID) then
                local level = select(4, C_Item.GetItemInfo(item.itemID)) or 0
                if not best or level > best then
                    best, bag, slot, icon, id = level, one, place, item.iconFileID, item.itemID
                end
            end
        end
    end
    return bag, slot, icon, id
end

local function addPet(list)
    if ns.class ~= "HUNTER" or not readable(UnitExists("pet")) or readable(UnitIsDead("pet")) or not knows(FEED) then
        return
    end
    local mood = readable((C_PetInfo.GetPetHappiness()))
    local effect = C_Spell.GetSpellName(FED)
    if not mood or mood > 2 or effect and C_UnitAuras.GetAuraDataBySpellName("pet", effect, "HELPFUL") then
        return
    end
    local bag, slot, icon, id = petFood()
    list[#list + 1] = {icon = icon or C_Spell.GetSpellTexture(FEED), word = bag and "Feed" or "No food", from = "Unhappy pet", tip = mood == 1 and "Your pet is unhappy" or "Your pet is only content",
        about = id and {"Item", id} or {"Spell", FEED},
        act = bag and {type = "spell", spell = C_Spell.GetSpellName(FEED), ["target-bag"] = bag, ["target-slot"] = slot} or nil}
end

-- The best to eat and to drink you may use, by the first number in the text of its spell, and of the same the cheaper one: what a
-- mage made costs nothing. Food that does something else has other spells and is never taken.
local FOOD, DRINK, THIRSTY, FEW = {433, 1248382}, {430}, 40, 5
local function named(spells)
    local names = {}
    for _, spell in ipairs(spells) do
        names[C_Spell.GetSpellName(spell) or ""] = true
    end
    names[""] = nil
    return names
end

local function meal(spells)
    local names, best, cheap, item, icon, count = named(spells), 0, 0, nil, nil, 0
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local one = C_Container.GetContainerItemInfo(bag, slot)
            local name, spell
            if one then
                name, spell = C_Item.GetItemSpell(one.itemID)
            end
            if name and names[name] then
                local level, _, _, _, _, _, price = select(5, C_Item.GetItemInfo(one.itemID))
                if (level or 0) <= UnitLevel("player") then
                    local text = readable(C_Spell.GetSpellDescription(spell)) or ""
                    local worth = tonumber((text:gsub("(%d)[,.](%d%d%d)", "%1%2"):match("%d+"))) or 0
                    count = count + one.stackCount
                    if not item or worth > best or worth == best and (price or 0) < cheap then
                        best, cheap, item, icon = worth, price or 0, one.itemID, one.iconFileID
                    end
                end
            end
        end
    end
    return item, icon, count
end

local function usesMana()
    return (readable(UnitPowerMax("player", Enum.PowerType.Mana)) or 0) > 0
end

local function isAt(spells)
    for name in pairs(named(spells)) do
        if C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL") then
            return true
        end
    end
    return false
end

-- Whether mana is below this many percent. If the game keeps it to itself, it counts as low.
local function isThirsty(percent)
    local now, most = readable(UnitPower("player", Enum.PowerType.Mana)), UnitPowerMax("player", Enum.PowerType.Mana)
    return usesMana() and (not now or now / most * 100 < percent) and not isAt(DRINK)
end

-- Your health is always secret, so only mana can remind you, and the key eats without asking whether you are hurt.
local function addDrink(list)
    if readable(UnitPower("player", Enum.PowerType.Mana)) and isThirsty(THIRSTY) then
        local item, icon = meal(DRINK)
        if item then
            list[#list + 1] = {icon = icon, word = "Drink", tip = "Your mana is low", about = {"Item", item}, from = "Food and water", act = {type = "macro", macrotext = "/use item:" .. item}}
        end
    end
end

-- A click shows the way to who has it: icon, arrow above it, distance below. Where nobody is known what the click did before stays.
local led = {} -- the kinds asked for in this round
local leading
local function leads(one, kind)
    local yards, turn = ns.wayLeft(kind)
    local who, far = ns.nearest(kind)
    led[kind] = true
    if yards then
        one.led = true
        one.word, one.turn, one.kind, one.act, one.says, one.run = ("%d yd"):format(yards), turn, kind, {}, "Click to end the way", ns.endWay
    elseif who then
        one.act, one.says, one.who = {}, "Click to show the way", {who.name, ("%d yd"):format(far)}
        one.run = function()
            leading = kind
            ns.startWay(kind)
        end
    end
    return one
end

local function addSupplies(list)
    for _, one in ipairs({{FOOD, ns.class ~= "MAGE", "Food", "f"}, {DRINK, usesMana() and ns.class ~= "MAGE", "Water", "w"}}) do
        local item, icon, count = meal(one[1])
        if one[2] and count < FEW then
            list[#list + 1] = leads({name = one[3], icon = icon or C_Spell.GetSpellTexture(one[1][1]), word = tostring(count), tip = ("%s runs low: %d of %d"):format(one[3], count, FEW),
                about = item and {"Item", item} or nil, from = "Food and water", act = {}, says = false}, one[4])
        end
    end
end

-- The key for it. What it does is chosen at the moment it is pressed.
local function newKey()
    local key = CreateFrame("Button", "SlideUIEat", UIParent, "SecureActionButtonTemplate")
    key:RegisterForClicks("AnyUp")
    key:SetAttribute("useOnKeyDown", false)
    key:SetAttribute("type", "macro")
    key:SetScript("PreClick", function()
        if not InCombatLockdown() then
            local lines = {}
            for _, one in ipairs({{FOOD, not isAt(FOOD)}, {DRINK, isThirsty(100)}}) do
                local item = one[2] and meal(one[1])
                lines[#lines + 1] = item and "/use item:" .. item or nil
            end
            key:SetAttribute("macrotext", table.concat(lines, "\n"))
        end
    end)
    key:SetScript("PostClick", function()
        if not InCombatLockdown() then
            key:SetAttribute("macrotext", "")
        end
    end)
end

-- The game's own button opens the window, so nothing of it is ours. What has no click of its own opens the bags.
local function opens(name, what)
    return {type = "click", clickbutton = _G[name]}, "Click to open your " .. what
end

local function addAmmo(list)
    if ns.class ~= "HUNTER" or not UnitUsesAmmo("player") then
        return
    end
    local item = GetInventoryItemID("player", AMMO) or 0 -- 0 as well with nothing there
    local count = item > 0 and C_Item.GetItemCount(item) or 0
    if count < ns.saved.needsArrows then
        local act, says = opens("CharacterMicroButton", "character")
        local gun = GetInventoryItemID("player", INVSLOT_RANGED)
        local bullets = gun and select(7, C_Item.GetItemInfoInstant(gun)) == Enum.ItemWeaponSubclass.Guns
        list[#list + 1] = leads({name = "ammo", icon = C_Item.GetItemIconByID(item > 0 and item or ARROW), word = tostring(count), from = "Ammunition", act = act, says = says,
            tip = ("Ammunition runs low: %d of %d"):format(count, ns.saved.needsArrows), about = item > 0 and {"Item", item} or nil}, bullets and "u" or "o")
    end
end

local function addReagents(list)
    for _, need in ipairs(REAGENTS[ns.class] or {}) do
        local items, spell, least = unpack(need)
        local count = 0
        for _, item in ipairs(items) do
            count = count + C_Item.GetItemCount(item)
        end
        if count < least and knows(spell) then
            list[#list + 1] = leads({name = "reagent" .. items[1], icon = C_Item.GetItemIconByID(items[1]), word = tostring(count), about = {"Item", items[1]}, from = "Reagents",
                tip = ("For %s: %d of %d"):format(C_Spell.GetSpellName(spell) or "", count, least), act = {}, says = false}, "g" .. items[1])
        end
    end
end

-- The search for herbs or ore goes out when you die, and nobody notices. Quiet while anything is searched for, as that was your choice.
local SEARCHES = {2383, 2580}
local function addSearch(list)
    local lost
    for _, spell in ipairs(SEARCHES) do
        lost = lost or knows(spell) and spell
    end
    for i = 1, lost and C_Minimap.GetNumTrackingTypes() or 0 do
        local one = C_Minimap.GetTrackingInfo(i)
        if one and one.active and one.type == "spell" then
            return
        end
    end
    if lost then
        local name = C_Spell.GetSpellName(lost)
        list[#list + 1] = {icon = C_Spell.GetSpellTexture(lost), word = "Search", tip = "This search is off", about = {"Spell", lost}, from = "Herbs and ore", act = {type = "spell", spell = name}}
    end
end

local function addGear(list)
    local worst, slot = 100, nil
    for one = INVSLOT_FIRST_EQUIPPED, INVSLOT_LAST_EQUIPPED do
        local now, most = GetInventoryItemDurability(one)
        if now and most and most > 0 and now / most * 100 < worst then
            worst, slot = now / most * 100, one
        end
    end
    if slot and worst < ns.saved.needsWear then
        local act, says = opens("CharacterMicroButton", "character")
        local one = {name = "gear", icon = GetInventoryItemTexture("player", slot) or 132341, word = ("%d%%"):format(worst), tip = "Repair your gear", about = {"Slot", slot}, from = "Damaged gear", act = act, says = says}
        leads(one, "r")
        list[#list + 1] = one
    end
end

-- The way you asked for in the chat or on the world map. Where a reminder leads there already, that one has the arrow.
local function addWay(list)
    local kind, picture, name, who = ns.wayNow()
    local yards, turn = ns.wayLeft(kind)
    if yards and picture and not led[kind] then
        table.insert(list, 1, {name = "way", picture = picture, word = ("%d yd"):format(yards), tip = name, from = "The way", turn = turn, kind = kind,
            act = {}, says = "Click to end the way", who = {who, ("%d yd"):format(yards)}, run = ns.endWay})
    end
end

-- What somebody sells or repairs shows in cities and inns only: on the road nothing can be done about it, and for worn gear the
-- game has its own sign there. A way you are on stays until its end.
local function addInTown(list, add, town)
    if not town and not ns.wayNow() then
        return
    end
    local some = {}
    add(some)
    for _, one in ipairs(some) do
        if town or one.led then
            list[#list + 1] = one
        end
    end
end

local SAMPLES = {{icon = 135932, word = "Buff"}, {icon = 132165, word = "Feed"}, {icon = 132382, word = "120"}, {icon = 132341, word = "18%"}}
local PLACES = {none = "needsWorld", party = "needsDungeon", raid = "needsRaid", pvp = "needsPvp"}

local function wanted()
    wipe(led)
    if ns.isSample("needs") then
        return ns.isBattleSample() and not ns.isUnlocked() and {} or SAMPLES
    end
    local list = {}
    local _, place = IsInInstance()
    if ns.saved[PLACES[place] or "needsWorld"] == false then
        return list
    end
    if place == "pvp" and ns.readable(C_PvP.GetActiveMatchState()) == Enum.PvPMatchState.Engaged then
        return list -- the bases and the flags are there now
    end
    if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") or UnitInVehicle("player") or TalkingHeadFrame and TalkingHeadFrame:IsShown() or ns.isAsked() then
        return list -- somebody who talks stands in the same place, and so does a question
    end
    local saved, town, riding = ns.saved, IsResting(), IsMounted()
    if not town and not riding then
        if saved.needsBuffs then
            addBuffs(list)
            addWeapon(list, INVSLOT_MAINHAND, Enum.WeaponSlot.MainHand, "Nothing on your main hand")
            addWeapon(list, INVSLOT_OFFHAND, Enum.WeaponSlot.OffHand, "Nothing on your off hand")
        end
        if saved.needsPet then
            addPet(list)
        end
        if saved.needsFood then
            addDrink(list)
        end
        if saved.needsSearch and place == "none" then
            addSearch(list)
        end
    end
    if saved.needsFood then
        addInTown(list, addSupplies, town)
    end
    if saved.needsAmmo then
        addAmmo(list)
    end
    if saved.needsReagents then
        addInTown(list, addReagents, town)
    end
    if saved.needsGear then
        addInTown(list, addGear, town)
    end
    if leading and not led[leading] then -- you have it now
        if ns.wayLeft(leading) then
            ns.endWay()
        end
        leading = nil
    end
    if saved.needsWay then
        addWay(list)
    end
    return list
end

local ACTS = {"type", "clickbutton", "macrotext", "spell", "item", "unit", "target-bag", "target-slot"}
local function clear()
    for _, button in ipairs(buttons) do
        button:Hide()
    end
    pictures.draw({})
end

local function placeOf(i, count)
    return (MOST - count) * (SIZE + GAP) / 2 + (i - 1) * (SIZE + GAP)
end

local function update()
    if InCombatLockdown() then
        return
    end
    local names, named = {}, {}
    for i, one in ipairs(wanted()) do
        local name = one.name or tostring(one.icon)
        while named[name] do
            name = name .. "+" -- two with the same icon
        end
        if i <= MOST then
            names[i], named[name] = name, one
        end
    end
    names = pictures.draw(names, placeOf, function(picture, name)
        picture.icon:SetShown(not named[name].picture)
        picture.free:SetShown(named[name].picture ~= nil)
        picture.free.set(named[name].picture)
        picture.icon.art:SetTexture(named[name].icon or 134400) -- never black: the game may not know the item yet, the next look does
        picture.word:SetText(named[name].word)
        picture.leads(named[name].turn, named[name].kind)
    end)
    for i, button in ipairs(buttons) do
        local one = named[names[i]]
        if one then
            local act, says = one.act, one.says == nil and "Click" or one.says
            if not act then
                act, says = opens("MainMenuBarBackpackButton", "bags")
            end
            local id, before = one.about and one.about[2], button.about and button.about[2]
            local news = button.tip ~= one.tip or id ~= before or button.does ~= says
            button.tip, button.does, button.from, button.about = one.tip, says, one.from, one.about
            button.run, button.who, button.leads = one.run, one.who, one.turn ~= nil
            if news and GameTooltip:IsOwned(button) then
                button:GetScript("OnEnter")() -- the mouse rests there while another one takes the place
            end
            for _, name in ipairs(ACTS) do
                button:SetAttribute(name, act[name])
            end
            button:SetPoint("TOPLEFT", placeOf(i, #names), 0)
        end
        button:SetShown(one ~= nil)
        button:EnableMouse(not ns.isSample("needs"))
    end
end

local function newPicture()
    local picture = CreateFrame("Frame", nil, anchor.body)
    picture:SetSize(SIZE, SIZE)
    picture.icon = ns.flatIcon(picture, SIZE)
    picture.icon:SetAllPoints()
    picture.icon.art:SetBlockingLoadsRequested(true) -- there at once instead of black for a moment
    picture.icon.cooldown:Hide()
    picture.free = CreateFrame("Frame", nil, picture)
    picture.free:SetAllPoints()
    ns.wayPicture(picture.free, SIZE)
    picture.word = ns.text(picture, 12, "text", "OUTLINE")
    picture.word:SetPoint("TOP", picture, "BOTTOM", 0, -3)
    -- Where to go, once you asked for the way: above the icon, which stays where it is.
    local arrow = ns.newWayArrow(picture, ARROW_SIZE)
    arrow:SetPoint("BOTTOM", picture, "TOP", 0, 2)
    arrow:Hide()
    arrow:SetScript("OnUpdate", function()
        local yards, turn = ns.wayLeft(arrow.kind)
        if turn then
            arrow.turn(turn)
            picture.word:SetText(("%d yd"):format(yards))
        end
    end)
    function picture.leads(turn, kind)
        arrow.kind = kind or "r"
        if turn then
            arrow.turn(turn)
        end
        arrow:SetShown(turn ~= nil)
    end
    return picture
end

-- Why it is there, and below that what the game says about the item or spell. An item it doesn't know yet comes later: it would
-- begin its tooltip anew then, without our line.
local function explain(button)
    GameTooltip:SetOwner(button, "ANCHOR_TOP", 0, button.leads and ARROW_SIZE + 6 or 6)
    GameTooltip:AddLine(button.tip or "", 1, 0.82, 0)
    local kind, id = unpack(button.about or {})
    if kind == "Item" and not C_Item.IsItemDataCachedByID(id) then
        Item:CreateFromItemID(id):ContinueOnItemLoad(function()
            if GameTooltip:IsOwned(button) and button.about and button.about[2] == id then
                explain(button)
            end
        end)
    elseif kind == "Slot" then
        GameTooltip:AppendInfo("GetInventoryItem", "player", id)
    elseif kind then
        GameTooltip:AppendInfo("Get" .. kind .. "ByID", id)
    end
    if button.who then
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(button.who[1], button.who[2], 1, 1, 1, 1, 1, 1)
    end
    if button.does ~= false then
        GameTooltip:AddLine(button.does or "Click")
    end
    GameTooltip:Show()
    GameTooltip_HideShoppingTooltips(GameTooltip) -- else what you wear stands beside itself
end

local function newButton()
    local button = CreateFrame("Button", nil, anchor.body, "SecureActionButtonTemplate")
    button:SetSize(SIZE, SIZE)
    button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    button:SetScript("OnEnter", function() explain(button) end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetScript("PostClick", function(_, _, down)
        if button.run and not down then
            button.run()
            update()
        end
    end)
    button:Hide()
    return button
end

ns.module({key = "needs", name = "Before the next fight", text = "Reminds you of missing buffs, a hungry pet, low supplies and broken gear.", start = function()
    anchor = ns.anchor("needs", "Before the next fight", 0, 270, MOST * (SIZE + GAP) - GAP, SIZE + 18, true)
    anchor.place()
    anchor.fit()
    anchor.setting = function() -- of the icon under the mouse
        for _, button in ipairs(buttons) do
            if button:IsShown() and button:IsMouseOver(0, -18) then
                return button.from
            end
        end
    end
    pictures = ns.symbols(newPicture, SIZE + GAP, "TOPLEFT")
    for i = 1, MOST do
        buttons[i] = newButton()
    end
    newKey()
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_REGEN_DISABLED") -- the last moment they can be hidden
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            clear()
        else
            update()
        end
    end)
    ns.every(1, update)
    ns.frameGroups.needs = {update = update}
end, page = function(on)
    local kit = ns.kit
    local hunter = ns.class == "HUNTER"
    local list = {{"needsBuffs", "auras", "Buffs", "Also poisons and weapon enchants. Not in cities and inns."},
        {"needsReagents", "vendor", "Reagents", "In cities and inns, where you can buy them."}, {"needsGear", "gear", "Damaged gear", "In cities and inns, where you can repair it."},
        {"needsFood", "needs", "Food and water", "Low mana after a fight. In cities and inns when you carry less than 5."},
        {"needsSearch", "map", "Herbs and ore", "When you know Find Herbs or Find Minerals and search for nothing, as after a death. Not in cities and inns."}}
    if hunter then
        list[#list + 1] = {"needsPet", "pet", "Unhappy pet", "Click the reminder to feed it."}
        list[#list + 1] = {"needsAmmo", "enemies", "Ammunition"}
    end
    list[#list + 1] = {"needsWay", "minimap", "The way", "To whoever you clicked in the chat or on the world map, until you are there."}
    kit.heading(on, "What it reminds you of")
    kit.tiles(on, list)
    kit.heading(on, "Where it shows")
    kit.tiles(on, {{"needsWorld", "all_world", "World"}, {"needsDungeon", "dungeon", "Dungeon"}, {"needsRaid", "raid", "Raid"}, {"needsPvp", "all_pvp", "Battleground", "Until the gates open."}})
    kit.tell(on, "Set the key Eat and drink in the game's keybindings to use the best you carry.", true)
    if hunter then
        kit.slider(on, "needsArrows", "Ammunition below", 50, 1000, 50, function(value) return tostring(value) end)
    end
    kit.slider(on, "needsWear", "Durability below", 5, 60, 5, function(value) return value .. "%" end)
    if BUFFS[ns.class] then
        kit.spells(on, "needs", "Which buffs", "Switch off what you don't want, or add another one of yours.")
    end
end})
