-- Professions in WoW Forever: the next step, and the head of the bags.
local function is(what, got, want)
    print((got == want and "ok\t" or "FAIL\t") .. "professions " .. what .. (got == want and "" or ": " .. tostring(got) .. " ~= " .. tostring(want)))
end
geterrorhandler = function() return function(text) print("FAIL professions " .. tostring(text)) end end
local said, errors = {}, {}
local cuisine, leather = {"Cooking", 1, 60, 75, 1, 0, 185}, {"Leatherworking", 2, 49, 75, 1, 0, 165}
W.professions = {cuisine, leather}
UnitLevel = function() return W.own or 9 end
W.known = {[13262] = true, [1804] = true}
C_Spell.GetSpellName = function(id) return ({[13262] = "Disenchant", [1804] = "Pick Lock"})[id] or "Spell " .. id end
local held = {}
local function put(slot, name, quality, class, level, more)
    held[slot] = {itemID = slot, itemName = name, quality = quality, class = class, level = level, iconFileID = 135000 + slot, stackCount = 1, more = more}
end
put(1, "Old Sword", 2, 2, 20) put(2, "Fine Robe", 3, 4, 25) put(3, "Linen", 1, 7, 5) put(4, "Boots of the Owl", 2, 4, 12)
put(5, "Guild Tabard", 2, 4, 1, "INVTYPE_TABARD") put(6, "Iron Lockbox", 2, 15, 25, "Locked") put(7, "Open Lockbox", 2, 15, 25) put(8, "Set Ring", 2, 4, 30)
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end
C_Container.GetContainerItemInfo = function(bag, slot) return bag == 0 and held[slot] or nil end
C_Item.GetItemInfo = function(id) local one = held[id] if one then return one.itemName, nil, one.quality, one.level, 1, "", "", 1, one.more or "", 1, 0, one.class end end
C_Item.GetItemInfoInstant = function(id) local one = held[id] if one then return id, "", "", one.more or "", 1, one.class, 0 end end
C_Item.GetItemGUID = function(at) return "Item-" .. tostring(at.slotIndex or at.slot or at[2]) end
ItemLocation = {CreateFromBagAndSlot = function(_, bag, slot) return {slot = slot} end}
C_Item.GetItemQualityColor = function(quality) if quality == 3 then return 0, 0.44, 0.87 end return 0.12, 1, 0 end
C_TooltipInfo.GetBagItem = function(_, slot) return {lines = {{leftText = held[slot].more or "x"}}} end
C_EquipmentSet.GetItemLocations = function() return {"ring"} end
EquipmentManager_GetLocationData = function() return {isBags = true, bag = 0, slot = 8} end
Enum.ItemQuality = {Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4}
Enum.ItemClass = setmetatable({Weapon = 2, Armor = 4}, {__index = Enum.ItemClass})
SPELL_FAILED_CANT_BE_DISENCHANTED = "Item cannot be disenchanted"
fire("PLAYER_LOGIN")
ns.tell = function(title, detail) said[#said + 1] = title .. " | " .. tostring(detail):gsub("\194\160", " "):gsub("|c%x+|Haddon:SlideUI:nearest:(p%d+)|h%[(.-)%]|h|r", "<%1 %2>") end
local isOn = ns.isOn
ns.isOn = function(key) return key == "chat" or isOn(key) end
local events
for _, one in ipairs(allobjs) do
    local act = one.scripts.OnEvent
    if act and not (one.events and one.events.UNIT_SPELLCAST_STOP) and debug.getinfo(act).source:find("Professions.lua", 1, true) then events = one end
end
local function send(...) events.scripts.OnEvent(events, ...) end
send("PLAYER_ENTERING_WORLD") send("SKILL_LINES_CHANGED")


is("said once", table.concat(said, ";"), "Cooking 60/75 | The next step waits at <p185 your trainer>")
W.own, leather[3] = 10, 50
send("SKILL_LINES_CHANGED")
is("the other one later", said[2], "Leatherworking 50/75 | The next step waits at <p165 your trainer>")
leather[3] = 75
send("SKILL_LINES_CHANGED") send("SKILL_LINES_CHANGED")
is("at its end, once", #said .. said[3], "3Leatherworking 75/75 | No more points until you learn the next step at <p165 your trainer>")
cuisine[3], cuisine[4] = 130, 150
is("a book", ns.professions()[1].step, "in a book")
cuisine[3], cuisine[4], W.own = 225, 225, 30
is("too young for the quest", ns.professions()[1].step, nil)
W.own = 35
is("a quest", ns.professions()[1].step, "with a quest")
cuisine[3], cuisine[4] = 300, 300
is("all learned", ns.professions()[1].step, nil)

-- The head of the bag window: bags, search, sort, close.
do
    W.bags = {[0] = held}
    ns.setOn("bags", true)
    ns.startModules()
    ToggleAllBags()
    local bags = SlideUIBags
    is("the bags open", bags ~= nil and visible(bags), true)
    local folds, search, sorts = {rect(bags.folds)}, {rect(bags.search)}, {rect(bags.sorts)}
    is("bags left of the search, sorting right of it", folds[1] < search[1] and search[1] < sorts[1], true)
    is("nothing left of the window that worked through them", SlideUIApart or SlideUITakeApart, nil)
    checkPicture("the bags of an enchanter")
    if os.getenv("PIC") then
        for _, one in ipairs(allobjs) do if one.parent == UIParent and one ~= bags.anchor then one.shown = false end end
        svg(os.getenv("PIC") .. "baghead.svg", 2)
    end
    ns.db.bagsColumns = 8
    ns.frameGroups.bags.update()
    bags.unfold(true)
    checkPicture("the narrow bags of an enchanter")
    if os.getenv("PIC") then
        svg(os.getenv("PIC") .. "baghead8.svg", 2)
    end
end
