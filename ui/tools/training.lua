-- Writes SlideUI/TrainerData.lua: what the class trainers of WoW Forever teach, from the addon What's Training? (MIT License).
-- Run it after a patch: luajit tools/training.lua <folder of WhatsTraining> > SlideUI/TrainerData.lua
local from = (...) .. "/"
local CLASSES = {"DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR"}
local wt = {ClassData = {}}
function wt.forClass(class)
    wt.ClassData[class] = wt.ClassData[class] or {}
    return wt.ClassData[class]
end
local function run(file)
    assert(loadfile(from .. "Classes/Camelot/" .. file .. ".lua"))("WhatsTraining", wt)
end
for _, class in ipairs(CLASSES) do
    run(class:sub(1, 1) .. class:sub(2):lower())
end
wt.currentClass = "HUNTER"
run("HunterPets")
run("QuestSpells")
run("WarlockTomes")
run("TrainerFactions")
-- The masters of weapons stand in a file for all versions, which picks the right ones by itself.
wt.isForever = function() return true end
GetLocale = function() return "enUS" end
tinsert = table.insert
assert(loadfile(from .. "Classes/WeaponSkills.lua"))("WhatsTraining", wt)
run("WeaponSkills")

local pets = {}
local function gather(list)
    for key, value in pairs(list or {}) do
        if type(value) == "table" then
            gather(value)
        elseif type(value) == "number" then
            pets[value] = true
        end
        if type(key) == "number" and key > 1000 then
            pets[key] = true
        end
    end
end
gather(wt.ClassData.HUNTER.petAbilityIds)
assert(next(pets), "no pet abilities")

print("-- Made by tools/training.lua, not by hand: what the class trainers of WoW Forever teach. The numbers come from the addon")
print("-- What's Training? by Sveng, MIT License, see WhatsTraining-LICENSE.txt.")
print("-- level:spell:cost, then what it takes: n the ranks before, t a talent, r races, f the side, s a skill and how much of it, q from a quest,")
print("-- p for a pet or demon, w a weapon and the city of its master, o from those who teach portals.")
print("local _, ns = ...")
print("ns.TRAINING = ({")
for _, class in ipairs(CLASSES) do
    local data, before, out = wt.ClassData[class], {}, {}
    for _, group in ipairs(data.overriddenGroups or {}) do
        for _, ranks in ipairs(type(group[1]) == "table" and group or {group}) do
            for i = 2, #ranks do
                before[ranks[i]] = ranks[i - 1]
            end
        end
    end
    for level, spells in pairs(data.spellsByLevel) do
        for _, spell in ipairs(spells) do
            do
                local need, seen = {}, {}
                for _, id in ipairs(spell.requiredIds or {}) do
                    need[#need + 1], seen[id] = id, true
                end
                if before[spell.id] and not seen[before[spell.id]] then
                    need[#need + 1] = before[spell.id]
                end
                local races = spell.races or spell.race and {spell.race}
                local skill = spell.skills and spell.skills[1]
                out[#out + 1] = {level, spell.id, ("%d:%d:%d"):format(level, spell.id, spell.cost)
                    .. (#need > 0 and ":n" .. table.concat(need, "/") or "") .. (spell.requiredTalentId and ":t" .. spell.requiredTalentId or "")
                    .. (races and ":r" .. table.concat(races, "/") or "") .. (spell.faction and ":f" .. spell.faction or "")
                    .. (skill and ":s" .. skill.skill .. "/" .. skill.level or "")
                    .. (class == "HUNTER" and pets[spell.id] and ":pPet" or "")
                    .. (class == "MAGE" and spell.faction and ":o" or "")} -- nothing else of theirs is for one side only
            end
        end
    end
    for id, ways in pairs(wt.QuestSpells[class] or {}) do
        for _, way in ipairs(ways) do
            out[#out + 1] = {way.level, id, ("%d:%d:0:r%s:q"):format(way.level, id, table.concat(way.races, "/"))}
        end
    end
    for level, tomes in pairs(data.tomesByLevel or {}) do
        for _, tome in ipairs(tomes) do
            if tome.family ~= "Incubus" then -- the same books as for the succubus
                local spell = assert(data.tomeTaughtSpells[tome.itemId], "a book that teaches nothing")
                out[#out + 1] = {level, spell, ("%d:%d:%d:p%s"):format(level, spell, tome.cost, tome.family)}
            end
        end
    end
    for id, weapon in pairs(wt.WeaponSkills) do
        for side, masters in pairs(weapon.classes[class] and weapon.trainers or {}) do
            local cities, seen = {}, {}
            for _, master in ipairs(masters) do
                if not seen[master.zone] then
                    seen[master.zone] = true
                    cities[#cities + 1] = master.zone
                end
            end
            table.sort(cities)
            if #cities > 0 then
                local level = weapon.level or 1
                out[#out + 1] = {level, id, ("%d:%d:%d:f%s:w%s"):format(level, id, weapon.cost or 1000, side, table.concat(cities, "/"))}
            end
        end
    end
    table.sort(out, function(a, b)
        if a[1] ~= b[1] then return a[1] < b[1] end
        if a[2] ~= b[2] then return a[2] < b[2] end
        return a[3] < b[3]
    end)
    for i, one in ipairs(out) do
        out[i] = one[3]
    end
    print(("    %s = \"%s\","):format(class, table.concat(out, " ")))
end
print("})[ns.class]")
print("-- The cities whose trainers teach this class: from Honored on they take less.")
print("ns.TRAINER_SIDES = ({")
for _, class in ipairs(CLASSES) do
    local sides = {}
    for _, side in ipairs({"Alliance", "Horde"}) do
        sides[#sides + 1] = side .. " = {" .. table.concat(wt.TrainerFactions.roles[class][side], ", ") .. "}"
    end
    print(("    %s = {%s},"):format(class, table.concat(sides, ", ")))
end
print("})[ns.class]")
