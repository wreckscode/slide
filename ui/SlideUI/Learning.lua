-- What a new level brings in WoW Forever: what your trainer has for you, from TrainerData.lua. And a new rank takes the place of
-- the old one on the action bars, but only of the one that was the highest until then: a lower rank somebody put there on
-- purpose stays.
local _, ns = ...
local readable = ns.readable
local SLOTS, MOST, HONORED = 180, 8, 6

local offers
local function has(list, wanted)
    for one in list:gmatch("[^/]+") do
        if one == wanted then
            return true
        end
    end
    return false
end

-- Only what your race and side can learn. The game loads names and ranks on demand, so it is asked for them early.
local function readOffers()
    local race, side = tostring((select(3, UnitRace("player")))), UnitFactionGroup("player")
    offers = {}
    for entry in ns.TRAINING:gmatch("%S+") do
        local level, spell, cost, rest = entry:match("^(%d+):(%d+):(%d+)(.*)$")
        local one = {level = tonumber(level), spell = tonumber(spell), cost = tonumber(cost), needs = {}}
        local mine = true
        for kind, value in rest:gmatch(":(%l)([^:]*)") do
            if kind == "n" then
                for id in value:gmatch("%d+") do
                    one.needs[#one.needs + 1] = tonumber(id)
                end
            elseif kind == "t" then
                one.talent = tonumber(value)
            elseif kind == "r" then
                mine = mine and has(value, race)
            elseif kind == "f" then
                mine = mine and value == side
            elseif kind == "s" then
                one.skill, one.points = value:match("(%d+)/(%d+)")
            elseif kind == "p" then
                one.pet = value
            elseif kind == "w" then
                one.cities = value
            elseif kind == "o" then
                one.portal = true
            else
                one.quest = true
            end
        end
        if mine then
            offers[#offers + 1] = one
            C_Spell.RequestLoadSpellData(one.spell)
        end
    end
end

local function inBook(spell)
    local bank = Enum.SpellBookSpellBank.Player
    return C_SpellBook.IsSpellInSpellBook(spell, bank, false) or C_SpellBook.IsSpellKnown(spell, bank)
end

-- What your pets have learned, by character: a demon that isn't here can't be asked, and a hunter's pet lists it only in the
-- window of Beast Training. petSeen: the kinds of pets it is really known of, "Pet" for a hunter.
local function noted(key)
    SlideUIProfiles[key] = SlideUIProfiles[key] or {}
    local me = UnitGUID("player")
    SlideUIProfiles[key][me] = SlideUIProfiles[key][me] or {}
    return SlideUIProfiles[key][me]
end

-- The spell each demon has from the start, and the one that calls it.
local DEMONS = {{"Imp", 3110, 688}, {"Voidwalker", 3716, 697}, {"Succubus", 7814, 712}, {"Felhunter", 19505, 691}}
local function readPets()
    local bank, there, many = Enum.SpellBookSpellBank.Pet, {}, C_SpellBook.HasPetSpells()
    for slot = 1, many or 0 do
        local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
        local name = item and readable(item.name)
        if name then
            there[name], there[name .. (readable(item.subName) or "")] = true, true
        end
    end
    for _, one in ipairs(offers) do
        local name = one.pet and C_Spell.GetSpellName(one.spell)
        if one.pet and (C_SpellBook.IsSpellInSpellBook(one.spell, bank, false) or name and there[name .. (C_Spell.GetSpellSubtext(one.spell) or "")]) then
            noted("petSpells")[one.spell] = true
        end
    end
    for _, demon in ipairs(ns.class == "WARLOCK" and DEMONS or {}) do
        if there[C_Spell.GetSpellName(demon[2]) or ""] then
            noted("petSeen")[demon[1]] = true
        end
    end
end

-- The window leaves out what your pet has already unless its filter says otherwise, and that would look as if you had never learned it.
local FILTERS, reading = {"available", "unavailable", "used"}, false
local function readBeastTraining(event)
    if reading or C_Trainer.GetTrainerType() ~= Enum.TrainerType.Pet or event == "TRAINER_UPDATE" and noted("petSeen").Pet then
        return
    end
    reading = true -- each change of a filter is told as an update
    local before = {}
    for _, filter in ipairs(FILTERS) do
        before[filter] = GetTrainerServiceTypeFilter(filter) and true or false
        if not before[filter] then
            SetTrainerServiceTypeFilter(filter, true)
        end
    end
    local book, many = noted("petSpells"), GetNumTrainerServices()
    for i = 1, many do
        local data = C_TooltipInfo.GetTrainerService(i)
        local spell = data and readable(data.id)
        if spell then
            book[spell] = true
        end
    end
    if many > 0 then
        noted("petSeen").Pet = true
    end
    for filter, on in pairs(before) do
        if not on then
            SetTrainerServiceTypeFilter(filter, false)
        end
    end
    reading = false
end

-- Whether it is known what this kind of pet can do. A demon you can't call yet has certainly learned nothing.
local function isSure(kind)
    if noted("petSeen")[kind] then
        return true
    end
    for _, demon in ipairs(DEMONS) do
        if demon[1] == kind then
            return not inBook(demon[3])
        end
    end
    return false
end

local function rankOf(spell)
    return tonumber((readable(C_Spell.GetSpellSubtext(spell)) or ""):match("%d+"))
end
-- The highest ranks are in books that no trainer has. By its name the game finds the highest one you know.
local function hasHigher(spell)
    local name = readable(C_Spell.GetSpellName(spell))
    local mine = name and C_Spell.GetSpellInfo(name)
    local rank, best = rankOf(spell), mine and inBook(mine.spellID) and rankOf(mine.spellID)
    return rank and best and best > rank
end

-- Many a rank leaves the book when the next one comes, so whoever has a rank has all before it.
local function knownSpells()
    local known, pets, ranks = {}, noted("petSpells"), {}
    for i = #offers, 1, -1 do
        local one = offers[i]
        local kind = one.pet and one.pet .. (C_Spell.GetSpellName(one.spell) or one.spell)
        if known[one.spell] or one.pet and (pets[one.spell] or ranks[kind]) or not one.pet and (inBook(one.spell) or hasHigher(one.spell)) then
            if kind then
                ranks[kind] = true
            end
            known[one.spell] = true
            for _, id in ipairs(one.needs) do
                known[id] = true
            end
        end
    end
    return known
end

-- What can be learned at this level, what it costs, and the next level with something new.
function ns.toLearn(level)
    if not offers then
        readOffers()
    end
    local known, now, cost, later = knownSpells(), {}, 0, {}
    for _, one in ipairs(offers) do
        if not known[one.spell] and not one.pet and not one.cities and (not one.talent or known[one.talent] or inBook(one.talent)) then
            if one.level <= level then
                now[#now + 1] = one
                cost = cost + one.cost
            elseif not later[1] or later[1].level == one.level then
                later[#later + 1] = one
            end
        end
    end
    return now, cost, later
end

local function lacksSkill(one)
    local skill = one.skill and C_SkillInfo.GetSkillLineInfoByID(tonumber(one.skill))
    return one.skill and (skill and skill.rank or 0) < tonumber(one.points)
end

-- How much of it the class trainer has for you right now, and what that costs. Quests and those who teach portals have the rest.
function ns.atTrainer(level)
    local count, cost = 0, 0
    for _, one in ipairs(ns.isOn("learning") and ns.saved.trainer and ns.toLearn(level) or {}) do
        if not (one.quest or one.portal or lacksSkill(one)) then
            count, cost = count + 1, cost + one.cost
        end
    end
    return count, cost
end

-- Everything there is still to learn, in the order of the book: {title, note, list}. What a pet can learn stands with its level,
-- behind your own, and only once it is known what it has.
function ns.allToLearn(level)
    local groups, known, now, cost, byLevel, talents, weapons = {}, knownSpells(), {}, 0, {}, {}, {}
    local function group(name, list, note)
        if #list > 0 then
            groups[#groups + 1] = {title = name, note = note, list = list}
        end
    end
    local function sort(one)
        if known[one.spell] then
            return
        elseif one.cities then
            weapons[#weapons + 1] = one
        elseif one.talent and not known[one.talent] and not inBook(one.talent) then
            talents[#talents + 1] = one
        elseif one.level <= level then
            if not one.pet or isSure(one.pet) then
                now[#now + 1] = one
                cost = cost + one.cost
            end
        else
            byLevel[one.level] = byLevel[one.level] or {}
            table.insert(byLevel[one.level], one)
        end
    end
    for _, pets in ipairs({false, true}) do
        for _, one in ipairs(offers) do
            if (one.pet ~= nil) == pets then
                sort(one)
            end
        end
    end
    group("Ready to learn", now, cost > 0 and GetMoneyString(cost) or nil)
    for later = level + 1, GetMaxPlayerLevel() do
        group("Level " .. later, byLevel[later] or {})
    end
    group("Weapons", weapons)
    group("Only with the talent", talents)
    return groups
end

-- Until its window was open once or your demon was here, nobody knows what your pet can do already.
function ns.petHint()
    if ns.class == "HUNTER" then
        return not isSure("Pet") and "Pet: open Beast Training once" or nil
    end
    local names = {}
    for _, demon in ipairs(ns.class == "WARLOCK" and DEMONS or {}) do
        if not isSure(demon[1]) then
            names[#names + 1] = demon[1]
        end
    end
    return #names > 0 and "Call once to see its spells: " .. table.concat(names, ", ") or nil
end

-- The cities that like you well enough to take less.
function ns.cheaperAt()
    local names = {}
    for _, id in ipairs(ns.TRAINER_SIDES[UnitFactionGroup("player")] or {}) do
        local faction = C_Reputation.GetFactionDataByID(id)
        if faction and readable(faction.reaction) and faction.reaction >= HONORED then
            names[#names + 1] = faction.name
        end
    end
    return names
end

local function title(one)
    local name, rank = C_Spell.GetSpellName(one.spell) or "...", C_Spell.GetSpellSubtext(one.spell)
    return rank and rank ~= "" and name .. " (" .. rank .. ")" or name
end

function ns.learnPrice(one)
    if one.quest then
        return "Quest"
    end
    if lacksSkill(one) then
        return "Skill " .. one.points
    end
    return GetMoneyString(one.cost)
end

local function add(tooltip, head, list)
    tooltip:AddLine(" ")
    tooltip:AddLine(head, 1, 1, 1)
    for i = 1, math.min(#list, MOST) do
        tooltip:AddDoubleLine(title(list[i]), ns.learnPrice(list[i]))
    end
    if #list > MOST then
        tooltip:AddLine((#list - MOST) .. " more")
    end
end

function ns.trainerLines(tooltip)
    if not ns.isOn("learning") or not ns.saved.trainer then
        return
    end
    local now, cost, later = ns.toLearn(UnitLevel("player"))
    if #now > 0 then
        add(tooltip, cost > 0 and "To learn now, " .. GetMoneyString(cost) or "To learn now", now)
    end
    if #later > 0 then
        add(tooltip, "At level " .. later[1].level, later)
    end
end

local highest -- [name] = the highest rank you know
local function readRanks()
    local list, bank = {}, Enum.SpellBookSpellBank.Player
    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
        for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
            local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
            if item and item.itemType == Enum.SpellBookItemType.Spell and item.spellID and not item.isPassive
                    and not C_SpellBook.IsSpellBookItemLowRank(slot, bank) then
                list[item.name] = item.spellID
            end
        end
    end
    return list
end

local due = false
local function renew()
    if InCombatLockdown() or GetCursorInfo() then
        due = true
        return
    end
    due = false
    local before, now = highest, readRanks()
    if not next(now) then
        return
    end
    highest = now
    local newer = {}
    for name, spell in pairs(before or {}) do
        if now[name] and now[name] ~= spell then
            newer[spell] = now[name]
        end
    end
    if not ns.saved.newRanks or not next(newer) then
        return
    end
    for slot = 1, SLOTS do
        local kind, spell = GetActionInfo(slot)
        if kind == "spell" and newer[spell] then
            C_Spell.PickupSpell(newer[spell])
            PlaceAction(slot)
            ClearCursor()
        end
    end
end

ns.module({key = "learning", name = "New spells", text = "Puts new spell ranks on your bars, and lists what you can learn.", start = function()
    readOffers()
    ns.trainerPages()
    if SpellbookMicroButton then -- the experience line is gone at the highest level
        SpellbookMicroButton:HookScript("OnEnter", function()
            if GameTooltip:IsOwned(SpellbookMicroButton) then
                ns.trainerLines(GameTooltip)
                GameTooltip:Show()
            end
        end)
    end
    local waiting = false
    local events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_LEVEL_UP", "SPELLS_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "TRAINER_SHOW", "TRAINER_UPDATE"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", function(_, event, level)
        if event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
            readBeastTraining(event)
        elseif event == "PLAYER_LEVEL_UP" then
            local count, cost = ns.atTrainer(readable(level) or UnitLevel("player"))
            if count > 0 then
                ns.tell(count .. " new to learn", GetMoneyString(cost) .. " " .. ns.atYourTrainer("c"))
            end
        elseif not waiting and (event ~= "PLAYER_REGEN_ENABLED" or due) then
            waiting = true
            C_Timer.After(1, function() -- a rank comes with a whole burst of these
                waiting = false
                readPets()
                renew()
            end)
        end
    end)
end, page = function(on)
    ns.kit.toggle(on, "newRanks", "Put new ranks on your bars", "Replaces the old highest rank. Lower ranks you placed yourself stay.")
    ns.kit.toggle(on, "trainer", "Show what your trainer teaches", "At the experience line, the spellbook button and on the world map.")
end})
