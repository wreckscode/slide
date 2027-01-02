-- WoW Forever (FOREVER=1 CLASS=MAGE): everything switched on, alone, in a group of five and in a fight, in a dungeon and in a raid.
local class, failed = os.getenv("CLASS"), {}
local function is(name, a, b)
    print(a == b and "ok" or "FAIL", "Forever " .. class .. " " .. name, a == b and "" or tostring(a) .. " ~= " .. tostring(b))
end
geterrorhandler = function()
    return function(text)
        text = tostring(text):gsub("\n.*", "")
        if not failed[text] then
            failed[text] = true
            print("FAIL Forever " .. class .. ": " .. text)
        end
    end
end
Clamp = Clamp or function(value, low, high) return math.min(math.max(value, low), high) end
C_AddOns.LoadAddOn = C_AddOns.LoadAddOn or function() end
C_UIWidgetManager = C_UIWidgetManager or {GetTopCenterWidgetSetID = function() return 1 end, GetAllWidgetsBySetID = function() return {} end}
UIWidgetTopCenterContainerFrame.widgetFrames = {}
MultiBarLeft = MultiBarLeft or CreateFrame("Frame", nil, UIParent)
BARPARTS()
GAMEWINDOW()
local function run(call, ...)
    xpcall(call, geterrorhandler(), ...)
end
local size, raid = 0, false
-- An event for the frames of one file: fire() only reaches Reminders.lua.
local function send(file, event, ...)
    for i = 1, #allobjs do
        local frame = allobjs[i]
        local call = frame.scripts.OnEvent
        if call and debug.getinfo(call).source:find("/" .. file .. ".lua") then
            run(call, frame, event, ...)
        end
    end
end
IsInGroup, IsInRaid = function() return size > 0 end, function() return raid end
GetNumGroupMembers = function() return size > 0 and size + 1 or 0 end
local exists = UnitExists
function UnitExists(unit)
    local mate = unit:match("^party(%d)$")
    if mate then
        return tonumber(mate) <= size
    end
    return exists(unit)
end
W.names = {player = "Me", party1 = "One", party2 = "Two", party3 = "Three", party4 = "Four", target = "Kobold"}
W.level.party1, W.level.target, W.unitKind.target = 14, -1, "elite"

local known = {}
for _, module in ipairs(ns.modules()) do
    known[module.key] = true
end
for _, key in ipairs({"calls", "match", "builds", "arena", "sorting", "enemies", "recording", "phone"}) do
    is("without " .. key, known[key], nil)
    is(key .. " is off", ns.isOn(key), false)
end
is("resource only for rogues and druids", known.resource == true, class == "ROGUE" or class == "DRUID")
SlideUISettings = {modules = {}}
for key in pairs(known) do
    SlideUISettings.modules[key] = key ~= "map" -- needs a window that only tests.lua builds
end
run(fire, "PLAYER_LOGIN")
run(fire, "PLAYER_ENTERING_WORLD")
local function play()
    for _ = 1, 3 do
        run(tick, 1)
        for i = 1, #allobjs do
            local frame = allobjs[i]
            local call = frame.shown and frame.scripts.OnUpdate
            if call and debug.getinfo(call).source:find("SlideUI") then
                run(call, frame, 0.1)
            end
        end
    end
end
local group = ns.frameGroups.party
local function rows()
    local list = {}
    for _, block in ipairs(group.blocks) do
        list[#list + 1] = block.unit
    end
    return table.concat(list, " ")
end
play()
is("alone no party frames", rows(), "")
is("the game's party frames stay alone", CompactPartyFrame == nil or CompactPartyFrame:GetParent() ~= nil, true)
size = 4
run(fire, "GROUP_ROSTER_UPDATE")
play()
is("all four mates", rows(), "party1 party2 party3 party4")
do
    local block = group.blocks[2]
    is("icons of a mate in sight", block.saves.unit, "party2")
    W.away.party2 = true tick(1)
    is("none of one far away", block.saves.unit .. block.control.unit .. block.tend.unit .. block.free.unit, "nonenonenonenone")
    is("the others stay", group.blocks[1].saves.unit, "party1")
    W.away.party2 = nil tick(1)
    is("back in sight", block.saves.unit, "party2")
end
is("the name alone", group.blocks[1].name.text, "One")
do -- the level in the corner of the icon, without a number for whoever has your own
    local level, isPlayer, top, leads = W.level.player, UnitIsPlayer, GameRulesUtil.IsPlayerAtEffectiveMaxLevel, UnitIsGroupLeader
    UnitIsGroupLeader = function() return true end
    local function tell(event, ...) -- everybody who listens, in the game's way
        for _, o in ipairs(allobjs) do
            local heard = o.scripts.OnEvent and (o.events and o.events[event] or o.heard and o.heard[event])
            if heard then run(o.scripts.OnEvent, o, event, ...) end
        end
    end
    UnitIsPlayer = function(unit) return unit ~= "target" end
    W.level.player, W.level.party2, W.level.party3, W.level.party4 = 13, 13, 12, 14
    for i = 1, 4 do tell("UNIT_LEVEL", "party" .. i) end
    local function said()
        local list = {}
        for i, block in ipairs(group.blocks) do
            list[i] = visible(block.level) and block.level.text.text or "-"
        end
        return table.concat(list, " ")
    end
    is("levels of the mates", said(), "14 - 12 14")
    W.level.player = 14
    tell("UNIT_LEVEL", "player")
    is("after your next level", said(), "- 13 12 -")
    for _, block in ipairs(group.blocks) do
        if visible(block.level) then
            local x, y, w, h = rect(block.level)
            local ix, iy, iw, ih = rect(block.icon)
            is("the level lies on the icon", x >= ix and y >= iy and x + w <= ix + iw and y + h <= iy + ih, true)
        end
    end
    local box = ns.levelBox(UIParent, 18, true)
    GameRulesUtil.IsPlayerAtEffectiveMaxLevel = function() return false end
    box:Draw("player") is("your own while you grow", box.shown and box.text.text, "14")
    GameRulesUtil.IsPlayerAtEffectiveMaxLevel = function() return true end
    box:Draw("player") is("none at the highest", box.shown, false)
    W.level.target, W.unitKind.target = 14, nil
    box:Draw("target") is("a creature always has one", box.shown and box.text.text, "14")
    W.level.target, W.unitKind.target = -1, "elite"
    box:Draw("target") is("far above you: two question marks where a face is", box.shown and box.text.text, "??")
    local small = ns.levelBox(UIParent, 18)
    small:Draw("target") is("and a skull at a nameplate", small.shown and small.text.text:find("Skull:24") ~= nil, true)
    W.level.target, W.unitKind.target = 14, nil
    ns.saved.partyIcon = false ns.apply() play()
    local block = group.blocks[2]
    local _, y, _, h = rect(block.level)
    local _, by = rect(block.click)
    is("without the icon it stands below", visible(block.level) and y + h <= by, true)
    ns.saved.partyIcon = true ns.apply()
    W.level.player, W.level.party2, W.level.party3, W.level.party4, W.level.target, W.unitKind.target = level, nil, nil, nil, -1, "elite"
    UnitIsPlayer, GameRulesUtil.IsPlayerAtEffectiveMaxLevel, UnitIsGroupLeader = isPlayer, top, leads
    run(fire, "GROUP_ROSTER_UPDATE") play()
end
is("no trinket", group.blocks[1].trinket.shown, false)
is("everybody's power", group.blocks[3].mana.shown, true)
W.combat, size = true, 2
run(fire, "GROUP_ROSTER_UPDATE")
play()
is("nothing moves in a fight", rows(), "party1 party2 party3 party4")
W.combat = false
play()
is("two are left", rows(), "party1 party2")
is("they stand at the bottom, right above you", math.abs(select(2, rect(group.blocks[2].click)) - select(2, rect(group.holder))) < 1, true)
W.inst = "party"
run(fire, "PLAYER_ENTERING_WORLD")
play()
is("the same in dungeons", rows(), "party1 party2")
raid = true
W.roster = {1, 1, 3, 3, 3}
send("Raid", "GROUP_ROSTER_UPDATE")
play()
is("not in a raid", rows(), "")
local raiders = ns.frameGroups.raid
is("a button for everybody who may come", #raiders.blocks, 40)
local function corner(index)
    local x, y = rect(raiders.blocks[index].click)
    local left, top = rect(raiders.blocks[1].click)
    return math.floor(x - left + 0.5) .. " " .. math.floor(top - y + 0.5)
end
is("same group beside each other", corner(2), "76 0")
is("the next group below, the empty one takes no room", corner(3) .. ", " .. corner(5), "0 40, 152 40")
is("a free place for who comes in a fight", corner(6), "152 0")
is("names in the raid", raiders.blocks[4].name.text, "raid4")
do
    local seen = {}
    for i, text in ipairs(raiders.numbers) do seen[i] = text:IsShown() and text.text or "-" end
    is("which group is which, the empty one isn't there", table.concat(seen), "13------")
    local x, _, wide = rect(raiders.numbers[1])
    is("the number is clear of the first one", x + wide <= rect(raiders.blocks[1].click), true)
end
W.threat = {raid4 = 3}
play()
is("who is attacked", raiders.blocks[4].aggro.shown, true)
is("who is not", raiders.blocks[3].aggro.shown, false)
do -- a glowing line around the bar; the sign of the role and the name keep their place
    local block, role = raiders.blocks[4], UnitGroupRolesAssigned
    local wide = block.name:GetWidth()
    UnitGroupRolesAssigned = function(unit) return unit == "raid4" and "TANK" or role(unit) end
    send("Raid", "GROUP_ROSTER_UPDATE") play()
    is("a tank keeps the shield", block.aggro.shown and visible(block.role) and block.role.alpha ~= 0, true)
    local named = block.name:GetWidth()
    W.threat = {} play()
    is("the name has the same room", block.name:GetWidth(), named)
    is("no line without a creature", visible(block.aggro), false)
    W.threat = {raid4 = 3} play()
    local parts, x, y, w, h = 0, rect(block.bar)
    local most = 0
    for _, o in ipairs(allobjs) do
        if o.parent == block.aggro and visible(o) then
            local px, py, pw, ph = rect(o)
            parts, most = parts + 1, math.max(most, x - px, y - py, px + pw - x - w, py + ph - y - h)
        end
    end
    is("a line and its glow", parts, 4 * 12)
    local bx, _, bw = rect(raiders.blocks[1].bar)
    local nx = rect(raiders.blocks[2].bar)
    is("it touches no other frame", most > 0 and most <= nx - bx - bw + 0.01, true)
    UnitGroupRolesAssigned = role
    send("Raid", "GROUP_ROSTER_UPDATE") play()
    is("back to where it was", block.name:GetWidth(), wide)
    ns.saved.partyThreat = false play()
    is("switched off", block.aggro.shown, false)
    ns.saved.partyThreat = true play()
end
W.threat = {}
W.combat = true
W.roster[6] = 1
send("Raid", "GROUP_ROSTER_UPDATE")
play()
is("whoever comes in a fight is drawn", raiders.blocks[6].name.text, "raid6")
W.combat, W.roster = false, {}
raid, size, W.inst = false, 0, nil
run(fire, "PLAYER_ENTERING_WORLD")

W.target = true
is("far above you", ns.levelText("target"), "??+")
W.level.target, W.unitKind.target = 9, "rare"
is("a rare one", ns.levelText("target"), "9R")
run(fire, "PLAYER_TARGET_CHANGED")
play()

-- The preview shows sample raiders, and none of them stays.
do
    local function raiders()
        local n = 0
        for _, block in ipairs(ns.frameGroups.raid.blocks) do n = n + (visible(block.click) and 1 or 0) end
        return n
    end
    do -- the sign of a fight
    local was, sign = UnitAffectingCombat, nil
    for i = 1, 60 do
        local name, value = debug.getupvalue(ns.frameGroups.units.update, i)
        if name == "blocks" then sign = value.player.fight end
    end
    UnitAffectingCombat = function() return true end
    run(ns.frameGroups.units.update)
    is("crossed swords in a fight", sign.shown, true)
    ns.saved.playerFight = false
    run(ns.frameGroups.units.update)
    is("not if you switched them off", sign.shown, false)
    ns.saved.playerFight = true
    UnitAffectingCombat = function() return false end
    run(ns.frameGroups.units.update)
    is("and none after it", sign.shown, false)
    UnitAffectingCombat = was
end
do -- first and last name
    local was, text = UnitName, ns.text(UIParent, 12)
    UnitName = function(unit) if unit == "player" then return "Tessa", "Stormscale" elseif unit == "target" then return "Tessa", "Capped" end return "Wolf" end
    ns.nameUnit(text, "target")
    is("both names", text.text, "Tessa Capped")
    ns.nameUnit(text, "pet")
    is("creatures have one", text.text, "Wolf")
    is("me", ns.isMe("Tessa-Stormscale") and ns.isMe("Tessa Stormscale"), true)
    is("somebody with my first name", ns.isMe("Tessa Capped") or ns.isMe(nil), false)
    is("not the same", ns.sameUnit("target", "player"), false)
    is("one key for both ways", ns.nameKey("Tessa-Stormscale"), ns.nameKey("Tessa Stormscale"))
    UnitName = was
end
run(ns.setPreview, true)
    is("no raiders where you are alone", raiders(), 0)
    run(ns.setEditPlace, "pvp")
    is("raiders in the preview", raiders(), 10)
    run(ns.setEditPlace, "world")
    run(ns.setPreview, false)
    is("none after it", raiders(), 0)
end

-- Only the highest rank of a kick counts.
is("no kick known", ns.kickReady(), nil)
local names = C_Spell.GetSpellName
C_Spell.GetSpellName = function(spell) return spell >= 1766 and spell <= 1769 and "Kick" or names(spell) end
W.known = {[1766] = true, [1769] = true}
local time = GetTime()
GetTime = function() return time + 10 end
is("kick ready", ns.kickReady(), true)
W.cd[1769] = "cd"
is("kick gone, a lower rank is no kick", ns.kickReady(), false)
W.cd[1769] = nil
-- What you add or take away on the page counts too.
W.known = {[1769] = true, [12345] = true}
time = time + 10
ns.setSpell("kicks", 12345, true)
W.cd[1769] = "cd"
is("a kick you added", ns.kickReady(), true)
time = time + 10
ns.setSpell("kicks", 12345, false)
is("and took away again", ns.kickReady(), false)
W.cd[1769], W.known = nil, nil

if known.resource then
    W.combat, W.combo, W.form = true, 3, class == "DRUID" and 1 or nil
    for _, frame in ipairs(allobjs) do
        local call = frame.scripts.OnEvent
        if call and debug.getinfo(call).source:find("/Resource.lua") then
            run(call, frame, "COMBO_TARGET_CHANGED")
        end
    end
    local fields, full = 0, 0
    for _, o in ipairs(allobjs) do
        if o.kind == "StatusBar" and o.h == 10 and o.mark and visible(o) then
            fields, full = fields + 1, full + (o.v >= o.hi and 1 or 0)
        end
    end
    is("points on the target", full .. " of " .. fields, "3 of 5")
    W.combat = false
end

-- Threat on a nameplate, seen by somebody who tanks and somebody who doesn't. Secret answers must go through.
do
    local plate = {bar = CreateFrame("Frame", nil, UIParent)}
    setmetatable(plate, {__index = CreateFrame("Frame", nil, UIParent)})
    ns.questSign(plate)
    ns.threatSigns(plate)
    local player, fights = UnitIsPlayer, UnitAffectingCombat
    UnitIsPlayer, UnitAffectingCombat, size = function() return false end, function() return true end, 4
    local function signs(role, has, share)
        ns.saved.threatRole, W.tanking = role, {has, share}
        run(ns.drawThreat, plate, "target")
        return plate.aggro.alpha > 0 and plate.aggro.text or plate.percent.alpha > 0 and plate.percent.text or ""
    end
    is("on you", signs("other", true, 100), "On you")
    is("how close you are", signs("other", false, 72), "72%")
    is("a tank has it", signs("tank", true, 100), "")
    is("a tank lost it", signs("tank", false, 40), "Lost")
    is("a tank was never on it", signs("tank", nil), "Lost")
    W.tapped = true
    is("a tank and somebody else's creature", signs("tank", nil) .. signs("tank", false, 40), "")
    W.tapped = nil
    is("a tank and one of the own group", signs("tank", false, 40), "Lost")
    signs("other", W.SECRET, 72)
    size = 0
    is("alone it says nothing", signs("other", true, 100), "")
    UnitIsPlayer, UnitAffectingCombat, ns.saved.threatRole, W.tanking = player, fights, "auto", nil
end

-- The trainer: what there is now and next, and a new rank only where the highest was.
do
    local now, cost, later = ns.toLearn(60)
    is("something for every class", #now > 60 and cost > 100000 and #later == 0, true)
    local lines = {}
    ns.trainerLines({AddLine = function(_, text) lines[#lines + 1] = text end, AddDoubleLine = function(_, a, b) assert(a and b) lines[#lines + 1] = a end})
    is("it is in the tooltip", #lines > 4, true)
    -- Quests teach some of them: they stay in the list, but the trainer has nothing to do with them.
    local quests, count, paid = 0, 0, 0
    for _, one in ipairs(now) do
        if one.quest then quests = quests + 1 else count, paid = count + 1, paid + one.cost end
    end
    is("some come from quests", quests > 0, class ~= "DRUID" and class ~= "SHAMAN") -- the stand-in is a human
    is("the cost without them", cost, paid)
    local tell, told = ns.tell, nil
    ns.tell = function(title, detail) told = title .. ", " .. detail end
    send("Learning", "PLAYER_LEVEL_UP", 60)
    local there, costs = 0, 0 -- neither quests nor portals nor what takes more skill
    for _, one in ipairs(now) do
        if not one.quest and not one.portal and not ns.learnPrice(one):find("^Skill") then there, costs = there + 1, costs + one.cost end
    end
    is("a new level counts what the trainer teaches", told, there .. " new to learn, " .. GetMoneyString(costs) .. " " .. ns.atYourTrainer("c"))
    is("portals are somewhere else", count > there, class == "MAGE" or count > there and ns.TRAINING:find(":s%d") ~= nil)
    do -- a rank from a book that no trainer has: the ranks before it are no news
        local one, info, name, rank, learned = nil, C_Spell.GetSpellInfo, C_Spell.GetSpellName, C_Spell.GetSpellSubtext, W.learned
        for _, other in ipairs(now) do one = one or not other.quest and not other.portal and not other.skill and other end
        C_Spell.GetSpellName = function(id) return (id == one.spell or id == 999999) and "Booked" or name(id) end
        C_Spell.GetSpellSubtext = function(id) return id == 999999 and "Rank 9" or id == one.spell and "Rank 8" or rank(id) end
        C_Spell.GetSpellInfo = function(id) if id == "Booked" then return {spellID = 999999} end return info(id) end
        W.learned = setmetatable({[999999] = true}, {__index = learned})
        local found = false
        for _, other in ipairs((ns.toLearn(60))) do found = found or other == one end
        is("a higher rank from a book", found, false)
        C_Spell.GetSpellSubtext = function(id) return id == 999999 and "Rank 7" or id == one.spell and "Rank 8" or rank(id) end
        for _, other in ipairs((ns.toLearn(60))) do found = found or other == one end
        is("a lower one: still to learn", found, true)
        C_Spell.GetSpellInfo, C_Spell.GetSpellName, C_Spell.GetSpellSubtext, W.learned = info, name, rank, learned
    end
    ns.saved.trainer = false
    is("switched off: nothing to count", ns.atTrainer(60), 0)
    ns.saved.trainer = true
    ns.tell = tell
    -- At the highest level there is no experience line any more.
    local owned, level, add = GameTooltip.IsOwned, UnitLevel, GameTooltip.AddLine
    GameTooltip.IsOwned = function(_, by) return by == SpellbookMicroButton end
    UnitLevel = function() return 60 end
    local head
    GameTooltip.AddLine = function(_, text) head = head or type(text) == "string" and text:match("^To learn now") end
    SpellbookMicroButton.scripts.OnEnter(SpellbookMicroButton)
    is("the list is on the spellbook button too", head, "To learn now")
    GameTooltip.IsOwned, UnitLevel, GameTooltip.AddLine = owned, level, add
    if class == "MAGE" then
        local function open(level, spell)
            for _, one in ipairs((ns.toLearn(level))) do
                if one.spell == spell then return true end
            end
            return false
        end
        is("the second rank", open(6, 143), true)
        is("not before its level", open(5, 143), false)
        W.learned = {[145] = true}
        is("whoever has the third has the second", open(12, 143), false)
        is("a talent's ranks need the talent", open(60, 12505), false)
        W.learned[11366] = true
        is("then they are there", open(60, 12505), true)
        W.learned = nil
    end
    W.book = {{"Fireball", 143}}
    W.actions = {[1] = 143, [2] = 133}
    send("Learning", "SPELLS_CHANGED")
    play()
    W.book = {{"Fireball", 145}}
    send("Learning", "SPELLS_CHANGED")
    play()
    is("the new rank is on the bar", W.actions[1], 145)
    is("a lower one stays", W.actions[2], 133)
    W.actions, W.book = nil, nil
end

-- The pages in the spellbook: every page can be turned to, narrow and wide, and the page goes with the game's tabs.
do
    BOOK()
    send("TrainerPages", "ADDON_LOADED")
    local book = PlayerSpellsFrame.SpellBookFrame
    local function tabs(file)
        for _, o in ipairs(allobjs) do
            if o.icon and o.Light and visible(o) and (o.icon.file == file) then return o end
        end
    end
    local tab = tabs("Interface\\Icons\\INV_Misc_Book_11")
    is("a tab of its own", tab ~= nil, true)
    is("behind the last one", (rect(tab)) >= (rect(book.CategoryTabSystem.tabs[5])) + 44, true)
    tab.scripts.OnClick(tab)
    local function count(word)
        local n = 0
        for _, o in ipairs(allobjs) do
            if type(o.text) == "string" and o.text:find(word) and visible(o) then n = n + 1 end
        end
        return n
    end
    is("a page is open", count("^Page 1 / %d+$"), 1)
    is("what is ready comes first", count("^Ready to learn$"), 1)
    local groups = {}
    for _, group in ipairs(ns.allToLearn(1)) do groups[group.title:match("^%a+")] = #group.list end
    is("weapons", (groups.Weapons or 0) > 2, true)
    is("later levels", (groups.Level or 0) > 0, true)
    local mixed, alone = false, false
    for _, group in ipairs(ns.allToLearn(1)) do
        local own, pet = false, false
        for _, one in ipairs(group.list) do
            own, pet = own or not one.pet, pet or one.pet ~= nil
        end
        mixed = mixed or own and pet
        alone = alone or group.title:find("Grimoire") ~= nil
    end
    is("pets stand with their level", mixed and not alone, class == "HUNTER" or class == "WARLOCK")
    -- What a pet has learned: nothing is asked for until it is known, and what the window leaves out counts too.
    local most = 60
    local function pets(kind)
        local list = {}
        for _, group in ipairs(ns.allToLearn(most)) do
            for _, one in ipairs(group.title == "Ready to learn" and group.list or {}) do
                if one.pet == kind then list[#list + 1] = one.spell end
            end
        end
        return #list
    end
    if class == "WARLOCK" then
        is("a demon that can't be called has everything to learn", pets("Imp") > 5, true)
        W.known = {[688] = true}
        is("never seen here: it asks for nothing", pets("Imp"), 0)
        is("and says how to change that", ns.petHint(), "Call once to see its spells: Imp")
        local count, item, name, rank = C_SpellBook.HasPetSpells, C_SpellBook.GetSpellBookItemInfo, C_Spell.GetSpellName, C_Spell.GetSpellSubtext
        local names, ranks = {[3110] = "Firebolt", [7799] = "Firebolt", [7800] = "Firebolt", [7801] = "Firebolt", [6307] = "Blood Pact"}, {[7799] = "Rank 2", [7800] = "Rank 3", [7801] = "Rank 4", [6307] = "Rank 1"}
        local there = {{"Firebolt", "Rank 3"}}
        C_Spell.GetSpellName, C_Spell.GetSpellSubtext = function(id) return names[id] or name(id) end, function(id) return ranks[id] or rank(id) end
        C_SpellBook.HasPetSpells = function() return #there end
        C_SpellBook.GetSpellBookItemInfo = function(i, bank) if bank == Enum.SpellBookSpellBank.Pet then return {name = there[i][1], subName = there[i][2], spellID = 1} end return item(i, bank) end
        send("Learning", "SPELLS_CHANGED")
        tick(2)
        local open = {}
        for _, group in ipairs(ns.allToLearn(most)) do for _, one in ipairs(group.list) do open[one.spell] = true end end
        is("seen: what it has and all below is done, the rest is open", tostring(open[7799]) .. tostring(open[7800]) .. tostring(open[7801]) .. tostring(open[6307]), "nilniltruetrue")
        is("no more hint", ns.petHint(), nil)
        C_SpellBook.HasPetSpells, C_SpellBook.GetSpellBookItemInfo, C_Spell.GetSpellName, C_Spell.GetSpellSubtext = count, item, name, rank
        W.known, SlideUIProfiles.petSpells, SlideUIProfiles.petSeen = nil, nil, nil
    elseif class == "HUNTER" then
        is("Beast Training never opened: it asks for nothing", pets("Pet"), 0)
        is("and says so", ns.petHint(), "Pet: open Beast Training once")
        local all, on = {{4187, "used"}, {24545, "used"}, {4188, "available"}}, {available = true, unavailable = true, used = false}
        local function shown() local list = {} for _, one in ipairs(all) do if on[one[2]] then list[#list + 1] = one[1] end end return list end
        local kind, service = C_Trainer.GetTrainerType, C_TooltipInfo.GetTrainerService
        C_Trainer.GetTrainerType = function() return Enum.TrainerType.Pet end
        GetNumTrainerServices = function() return #shown() end
        C_TooltipInfo.GetTrainerService = function(i) return {id = shown()[i]} end
        GetTrainerServiceTypeFilter = function(filter) return on[filter] end
        SetTrainerServiceTypeFilter = function(filter, want) on[filter] = want send("Learning", "TRAINER_UPDATE") end
        send("Learning", "TRAINER_SHOW")
        is("what your pet has already counts", tostring(SlideUIProfiles.petSpells[UnitGUID("player")][24545]) .. tostring(SlideUIProfiles.petSeen[UnitGUID("player")].Pet), "truetrue")
        is("the filter is as it was", tostring(on.used), "false")
        is("now it asks for the rest", pets("Pet") > 5 and ns.petHint(), nil)
        C_Trainer.GetTrainerType, C_TooltipInfo.GetTrainerService = kind, service
        SlideUIProfiles.petSpells, SlideUIProfiles.petSeen = nil, nil
    end
    book:SetTab(1)
    is("the game's tab closes it", count("^Page %d+ / %d+$"), 0)
    tab.scripts.OnClick(tab)
    is("open again", count("^Page 1 / %d+$"), 1)
    local over = tabs(book.CategoryTabSystem.tabs[1].Icon.file)
    is("the open tab of the game can be clicked", over ~= nil, true)
    over.scripts.OnClick(over)
    is("and leads back", count("^Page %d+ / %d+$"), 0)
end

-- Which spells share their diminishing returns there.
for spell, words in pairs({[853] = "stuns", [408] = "no other stun", [10890] = "fears", [118] = "incapacitates", [1499] = "incapacitates", [2094] = "nil", [6789] = "nil"}) do
    is("returns of " .. spell, tostring(ns.returnWords(spell)), words)
end

-- A quest enemy: the number comes from the game's own tooltip, and only from your own lines.
do
    local player, related, lines, guid = UnitIsPlayer, true, nil, 0
    UnitIsPlayer = function() return false end
    C_QuestLog.UnitIsRelatedToActiveQuest = function() return related end
    C_TooltipInfo.GetUnit = function() return {lines = lines} end
    local own = UnitGUID
    UnitGUID = function(u) return u == "nameplate9" and "Creature-" .. guid or own(u) end
    local function quest(...)
        guid, lines = guid + 1, {...}
        return ns.questOf("nameplate9")
    end
    local kinds = Enum.TooltipDataLineType
    local function goal(text, completed) return {type = kinds.QuestObjective, leftText = text, completed = completed} end
    C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetQuestIDForLogIndex = function() return 1 end, function() return 7 end
    C_QuestLog.GetQuestObjectives = function() return {{text = "1/4 Tusks", type = "item"}, {text = "3/8 Boars slain", type = "monster"}} end
    local fights = UnitCanAttack
    UnitCanAttack = function() return true end
    is("a sword", select(2, quest(goal(" - 3/8 Boars slain"))), "monster")
    is("a bag", select(2, quest(goal(" - 1/4 Tusks"))), "item")
    is("anything else", select(2, quest(goal(" - 0/1 Altar seen"))), "other")
    UnitCanAttack = function() return false end
    is("somebody to talk to", select(2, quest(goal(" - 3/8 Boars slain"))), "other")
    UnitCanAttack = fights
    is("how many", quest({type = kinds.QuestTitle, leftText = "Boars"}, goal("3/8 Boars slain")), "3/8")
    is("the open one of two", quest(goal("8/8 Boars slain"), goal("1/4 Tusks")), "1/4")
    is("all done", quest(goal("8/8 Boars slain")), false)
    is("only a mate's", quest({type = kinds.QuestPlayer, leftText = "Somebody"}, goal("3/8 Boars slain")), false)
    is("percent", quest(goal("Forest cleared: 40%")), "40%")
    is("without a number", quest(goal("Kill the chief")), "")
    related = false
    is("no quest", quest(goal("3/8 Boars slain")), false)
    is("secret", (function() related = W.SECRET return quest(goal("3/8 Boars slain")) end)(), false)
    UnitIsPlayer, UnitGUID, C_TooltipInfo.GetUnit = player, own, nil
end

-- What is missing before a fight. The picture is one thing, the button to click lies on it.
local function asker(word)
    for _, o in ipairs(allobjs) do
        if o.word and o.icon and visible(o) and o.word.text == word then
            for _, button in ipairs(allobjs) do
                if button ~= o and button.parent == o.parent and button.attr and visible(button) and button.pts.TOPLEFT and button.pts.TOPLEFT[3] == o.pts.TOPLEFT[3] then
                    return button
                end
            end
        end
    end
end
local function needs()
    play()
    local words = {}
    for _, o in ipairs(allobjs) do
        if o.word and o.icon and visible(o) then
            words[#words + 1] = o.word.text
        end
    end
    return table.concat(words, " ")
end
do
    W.pet, W.target = false, false
    is("nothing missing", needs(), class == "HUNTER" and "0" or "")
    W.known = {[6673] = true, [1459] = true, [1243] = true, [687] = true, [1126] = true, [13165] = true, [324] = true}
    local buff = ({MAGE = 1, PRIEST = 1, WARLOCK = 1, DRUID = 1, HUNTER = 1, SHAMAN = 1, WARRIOR = 1})[class]
    -- Nothing in the quiver is a 0 in the game, and that one has no icon.
    if class == "HUNTER" then
        local own, arrow = GetInventoryItemID, nil
        GetInventoryItemID = function(_, slot) return slot == 0 and 0 or nil end needs()
        for _, o in ipairs(allobjs) do if o.word and o.icon and visible(o) and o.word.text == "0" then arrow = o.icon.art.file end end
        is("an empty quiver: an arrow", arrow, "item:2512")
        local pictureOf = C_Item.GetItemIconByID -- an item the game hasn't loaded yet has no picture
        C_Item.GetItemIconByID = function() end needs()
        for _, o in ipairs(allobjs) do if o.word and o.icon and visible(o) and o.word.text == "0" then arrow = o.icon.art.file end end
        is("a picture that isn't there yet: a question mark, never black", arrow, 134400)
        C_Item.GetItemIconByID = pictureOf needs()
        GetInventoryItemID = own
    end
    is("a buff is missing", needs(), (class == "HUNTER" and "0 " or "") .. (buff and "Buff" or "")) -- what was there keeps its place
    local free, cheapest = C_Container.CalculateTotalNumberOfFreeBagSlots, ns.cheapest
    C_Container.CalculateTotalNumberOfFreeBagSlots = function() return 0 end
    ns.cheapest = function() return {worth = 7, info = {iconFileID = 4242, itemName = "Rusty Sword"}} end
    is("bags full: said at the bag, not here", needs():find("Bags full", 1, true), nil)
    -- Every reminder says why it is there, and those of an item or a spell what it is.
    needs()
    for _, button in ipairs(allobjs) do
        if button.does and button.from and visible(button) and button.scripts.OnEnter then
            local add, first = GameTooltip.AddLine, nil
            GameTooltip.AddLine, GameTooltip.appended = function(_, text) first = first or text end, nil
            button.scripts.OnEnter(button)
            GameTooltip.AddLine = add
            is("a reason: " .. button.from, (button.tip or "") ~= "", true)
            if button.from == "Which buffs" then
                is("the buff itself below the reason", tostring(first) .. "|" .. tostring((GameTooltip.appended or ""):match("^%a+")), "This buff is missing|GetSpellByID")
            end
        end
    end
    local owned, add, head, under, was = GameTooltip.IsOwned, GameTooltip.AddLine, nil, nil, nil
    GameTooltip.IsOwned = function(_, by) return by == under end
    GameTooltip.AddLine = function(_, text) head = head or text end
    for _, o in ipairs(allobjs) do
        if not under and type(o.tip) == "string" and o.does and visible(o) then under, was, o.tip = o, o.tip, "Another one" end
    end
    needs()
    is("another one under a still mouse: the tooltip goes with it", under and head, was)
    GameTooltip.IsOwned, GameTooltip.AddLine = owned, add
    C_Container.CalculateTotalNumberOfFreeBagSlots, ns.cheapest = free, cheapest
    W.worn = 10
    is("worn gear on the road: the game shows it", needs():match("%d+%%"), nil)
    local road = IsResting
    IsResting = function() return true end
    ns.saved.needsFood = false -- each in a place of its own is another check
    is("worn gear in a city", needs():match("%d+%%"), "10%")
    for _, o in ipairs(allobjs) do
        if o.tip == "Repair your gear" and o.shown then
            is("a click on it doesn't open the character while somebody near repairs", o:GetAttribute("clickbutton"), nil)
            o.scripts.PostClick(o, "LeftButton")
            is("it shows the way", W.waypoint ~= nil and needs():match("%d+ yd") ~= nil, true)
            IsResting = function() return false end
            is("and keeps showing it on the way there", needs():match("%d+ yd") ~= nil, true)
            o.scripts.PostClick(o, "LeftButton")
            IsResting = function() return true end
            is("and a second one ends it", W.waypoint == nil and needs():match("%d+%%"), "10%")
        end
    end
    ns.saved.needsFood, ns.saved.needsGear = true, false
    needs()
    if ns.class ~= "MAGE" then
        for _, o in ipairs(allobjs) do
            if type(o.tip) == "string" and o.tip:find("^Food runs low") and o.shown then
                o.scripts.PostClick(o, "LeftButton")
                IsResting = function() return false end
                is("the way to food goes on out of the inn", needs():match("%d+ yd") ~= nil and W.waypoint ~= nil, true)
                ns.endWay()
                is("and without a way nothing is said there", needs():match("^0$"), nil)
                IsResting = function() return true end
                break
            end
        end
    end
    ns.saved.needsFood, ns.saved.needsGear = false, true
    local at = W.stands
    W.stands = nil
    needs()
    for _, o in ipairs(allobjs) do
        if o.tip == "Repair your gear" and o.shown then
            is("where the game tells no place it opens the character", CharacterMicroButton ~= nil and o:GetAttribute("clickbutton") == CharacterMicroButton, true)
        end
    end
    IsResting, ns.saved.needsFood = road, true
    W.stands = at
    send("Needs", "PLAYER_REGEN_DISABLED") -- comes just before the lock
    W.combat = true
    is("never in a fight", needs(), "")
    W.combat = false
    send("Needs", "PLAYER_REGEN_ENABLED")
    W.worn, W.known = nil, nil
end

-- What the click does: the best armor you know or else the one worn last, and what belongs on a weapon.
do
    local function click(word)
        play()
        local o = asker(word)
        if o then
            return o.attr.spell or o.attr.item, o.attr["target-slot"]
        end
    end
    local function all(...)
        W.known = {}
        for _, spell in ipairs({...}) do W.known[spell] = true end
    end
    local best = {MAGE = {428741, 6117, 7302, 168}, WARLOCK = {403619, 706, 687}, PALADIN = {465, 7294, 19746}, SHAMAN = {324, 408510}}
    local mine = best[class]
    if mine then
        all(unpack(mine))
        is("the best one you know", click("Buff"), "Spell" .. mine[1])
        W.buffed = {["Spell" .. mine[2]] = true}
        is("one is enough", click("Buff"), nil)
        W.buffed = nil
        is("the one worn last", click("Buff"), "Spell" .. mine[2])
        all(mine[1])
        is("unless you don't know it any more", click("Buff"), "Spell" .. mine[1])
    end
    if class == "WARLOCK" then
        all(19028)
        is("Soul Link without a demon", click("Buff"), nil)
        W.pet = true
        is("Soul Link with one", click("Buff"), "Spell19028")
        W.pet = false
    elseif class == "WARRIOR" then
        all(6673)
        local usable = C_Spell.IsSpellUsable
        C_Spell.IsSpellUsable = function() return false end
        is("no shout without rage", click("Buff"), nil)
        C_Spell.IsSpellUsable = function() return true end
        is("with some, there is", click("Buff"), "Spell6673")
        C_Spell.IsSpellUsable = usable
    elseif class == "DRUID" then
        all(467)
        is("thorns", click("Buff"), "Spell467")
        ns.setSpell("needs", 467, false)
        is("switched off in the list", click("Buff"), nil)
        all(467, 5697)
        local before = ns.listsChanged
        ns.setSpell("needs", 5697, true)
        is("one of your own", click("Buff"), "Spell5697")
        is("without a reload", ns.listsChanged, before)
        ns.resetSpells("needs")
    elseif class == "PRIEST" then
        all(14752)
        is("spirit", click("Buff"), "Spell14752")
    end
    if class == "PALADIN" then
        all(19740)
        is("a blessing", click("Buff"), "Spell19740")
        all(25780)
        is("Righteous Fury is for tanks", click("Buff"), nil)
        ns.saved.threatRole = "tank"
        is("and for them it is there", click("Buff"), "Spell25780")
        ns.saved.threatRole = "auto"
    end
    local bags, item, about = W.bags, GetInventoryItemID, C_Item.GetItemInfoInstant
    local kind = 15
    GetInventoryItemID = function(_, slot) return slot == 16 and 7001 or nil end
    C_Item.GetItemInfoInstant = function(id) if id == 7001 then return id, "", "", "", 1, 2, kind end return about(id) end
    local function carry(...)
        W.bags = {[0] = {size = 8}}
        for i, id in ipairs({...}) do W.bags[0][i] = {id = id, name = "Item " .. id, quality = 1, class = 0} end
    end
    W.known = {}
    if class == "ROGUE" then
        all(2842)
        carry(3775, 6947, 6949)
        is("the best poison in the bags", table.concat({click("Poison")}, " on "), "0 3 on 16")
        GetInventoryItemID = function(_, slot) return slot == 17 and 7001 or nil end
        is("and on the other hand", table.concat({click("Poison")}, " on "), "0 3 on 17")
        GetInventoryItemID = function(_, slot) return slot == 16 and 7001 or nil end
        W.tooHigh = {[6949] = true}
        is("that you can use", click("Poison"), "0 2")
        carry()
        play()
        is("none left: only the sign", needs() .. tostring(click("Poison")), "Poisonnil")
    elseif class == "WARRIOR" then
        carry(2862, 3239, 2863)
        is("a stone for a blade", table.concat({click("Weapon")}, " on "), "0 3 on 16")
        kind = 4
        is("and for a mace", click("Weapon"), "0 2")
        kind = 13
        is("none for a fist", click("Weapon"), nil)
        carry()
        kind = 15
        is("without a stone nothing", needs(), "")
    elseif class == "SHAMAN" then
        all(8017, 8024)
        is("the last enchant you know", click("Weapon"), "Spell8024")
    end
    W.oiled = true
    is("already on it", click("Weapon") or click("Poison"), nil)
    W.oiled, W.tooHigh, W.known, W.bags, GetInventoryItemID, C_Item.GetItemInfoInstant = nil, nil, nil, bags, item, about
end

-- Something to eat and to drink: the best you may use, only what is not full, and one key for both.
do
    local FOODS = { -- [item] = {spell, its name, how much, level, price}
        [8101] = {433, "Spell433", "Restores 61 health over 18 sec. Must remain seated while eating.", 1, 1},
        [8102] = {434, "Spell433", "Restores 1,392 health over 30 sec.", 35, 200},
        [8103] = {434, "Spell433", "Restores 1392 health over 30 sec.", 35, 0},
        [8104] = {435, "Spell433", "Restores 2148 health over 30 sec.", 90, 400},
        [8105] = {430, "Spell430", "Restores 151 mana over 18 sec.", 1, 1},
        [8106] = {436, "Odd Fish", "Eat me.", 1, 1},
    }
    local bags, about, spellOf, text = W.bags, C_Item.GetItemInfo, C_Item.GetItemSpell, C_Spell.GetSpellDescription
    local power, powerMax, level, rest = UnitPower, UnitPowerMax, UnitLevel, IsResting
    C_Item.GetItemSpell = function(id) local one = FOODS[id] if one then return one[2], one[1] end end
    C_Item.GetItemInfo = function(id)
        local one = FOODS[id]
        if one then return "Item", "", 1, 1, one[4], "", "", 20, "", id, one[5] end
        return about(id)
    end
    C_Spell.GetSpellDescription = function(spell)
        for _, one in pairs(FOODS) do if one[1] == spell and (spell ~= 434 or W.comma ~= (one[5] == 0)) then return one[3] end end
        return text(spell)
    end
    local mana, most = 20, 100
    UnitLevel = function() return 40 end
    UnitPower, UnitPowerMax = function() return mana end, function(_, kind) return kind == Enum.PowerType.Mana and most or 100 end
    IsResting = function() return W.town or false end
    local function carry(...)
        W.bags = {[0] = {size = 8}}
        for i, id in ipairs({...}) do W.bags[0][i] = {id = id, name = "Item " .. id, quality = 1, class = 0, count = 3} end
    end
    local function drink()
        play()
        local o = asker("Drink")
        return o and o.attr.macrotext
    end
    local function key()
        SlideUIEat.scripts.PreClick(SlideUIEat)
        local does = SlideUIEat.attr.macrotext:gsub("\n", " ")
        SlideUIEat.scripts.PostClick(SlideUIEat)
        is("the key does nothing afterwards", SlideUIEat.attr.macrotext, "")
        return does
    end
    W.known, W.pet = {}, false
    for _, comma in ipairs({true, false}) do
        W.comma = comma
        carry(8101, 8102, 8103, 8104, 8106, 8105)
        is("the key: the best you may use, the free one first", key(), "/use item:8103 /use item:8105")
    end
    is("low mana: the sign", drink(), "/use item:8105")
    mana = 60
    is("not that low: no sign, but the key", tostring(drink()) .. key(), "nil/use item:8103 /use item:8105")
    mana = 100
    is("full: only food", key(), "/use item:8103")
    mana = W.SECRET
    is("secret mana: no sign, but the key", tostring(drink()) .. key(), "nil/use item:8103 /use item:8105")
    mana, W.buffed = 20, {Spell433 = true}
    is("eating already: only water", key(), "/use item:8105")
    W.buffed = {Spell430 = true}
    is("drinking already", tostring(drink()) .. key(), "nil/use item:8103")
    W.buffed, most = nil, 0
    is("no mana, no water", tostring(drink()) .. key(), "nil/use item:8103")
    most = 100
    send("Needs", "PLAYER_REGEN_DISABLED") -- comes just before the lock
    W.combat = true
    is("never in a fight", drink(), nil)
    W.combat = false
    send("Needs", "PLAYER_REGEN_ENABLED")
    mana = 100
    carry(8106)
    is("nothing to eat, nothing happens", key(), "")
    W.town = true
    carry(8101, 8105)
    is("in town: runs low", select(2, needs():gsub("%f[%d]3%f[%D]", "")), class == "MAGE" and 0 or 2)
    carry(8101, 8101, 8105, 8105)
    is("enough of both", needs():find("6"), nil)
    if class == "WARLOCK" then
        W.known = {[693] = true}
        is("no soul shards in town, nobody sells them", needs():find("%f[%d]0%f[%D]"), nil)
    end
    W.town, W.bags, W.known, W.comma = nil, bags, nil, nil
    C_Item.GetItemInfo, C_Item.GetItemSpell, C_Spell.GetSpellDescription = about, spellOf, text
    UnitPower, UnitPowerMax, UnitLevel, IsResting = power, powerMax, level, rest
end

-- Too near to shoot and too far to strike, and who may attack you.
do
    local range, item = C_Spell.IsSpellInRange, C_Item.IsItemInRange
    local far
    C_Spell.IsSpellInRange = function(spell) if spell == 75 then return far >= 8 and far <= 35 end return far <= 5 end
    C_Item.IsItemInRange = function() return far <= 10 end
    for _, one in ipairs({{3, false}, {6, true}, {20, false}, {50, false}}) do
        far = one[1]
        is("dead zone at " .. far, ns.isTooNear("target"), class == "HUNTER" and one[2])
    end
    C_Spell.IsSpellInRange, C_Item.IsItemInRange = range, item
    local flagged, free = UnitIsPVP, UnitIsPVPFreeForAll
    local side, marks = UnitFactionGroup, W.marks
    local function crest()
        ns.apply()
        for _, o in ipairs(allobjs) do
            local name = o.kind == "tex" and visible(o) and tostring(o.atlas) or ""
            local which = name:match("SmallCircle%-(%a+)$") or name:match("PVP%-(FFA)Icon$")
            if which then return which, o.parent end
        end
        return "none"
    end
    local function marked()
        for _, o in ipairs(allobjs) do if o.heard and o.heard.RAID_TARGET_UPDATE and o.scripts.OnEvent then o.scripts.OnEvent(o, "RAID_TARGET_UPDATE") end end
    end
    ns.setPreview(false)
    UnitIsPVP, UnitIsPVPFreeForAll = function() return false end, function() return false end
    is("peaceful: no crest", (crest()), "none")
    UnitIsPVP = function() return true end
    local which, tile = crest()
    is("others may attack you: the crest of your side", which, "Alliance")
    UnitFactionGroup = function() return "Horde", "Horde" end
    is("and of the other", (crest()), "Horde")
    W.marks = nil marked() local before = {rect(tile)}
    W.marks = {player = 8} marked()
    local after = {rect(tile)}
    local swords, own
    for i = 1, 60 do
        local name, value = debug.getupvalue(ns.frameGroups.units.update, i)
        if name == "blocks" then own, swords = value.player, value.player.fight end
    end
    local busy, named = UnitAffectingCombat, ns.saved.playerName
    local function apartFrom(what) -- the crossed swords stand beside the crest, never under it
        ns.apply()
        local x, y, w, h = rect(tile)
        local sx, sy, _, sh = rect(swords)
        is(what .. ": the swords are free", visible(swords) and (sx >= x + w - 0.1 or sy + sh <= y or sy >= y + h), true)
        local bx, by, bw, bh = rect(own.bar)
        local _, low, _, line = rect(own.mana)
        is(what .. ": nothing of the crest stands over", x > bx and x + w < bx + bw and y > low + line and y + h < by + bh, true)
    end
    local mark = {rect(own.mark)}
    UnitAffectingCombat = function() return true end
    ns.saved.playerName = false
    apartFrom("crest and raid mark")
    W.marks = nil marked()
    apartFrom("crest alone")
    if os.getenv("SHOTS") and class == "WARLOCK" then
        print("CREST", rect(tile))
        svg(os.getenv("SHOTS") .. "crest.svg", 1.5)
    end
    W.marks = {player = 8} marked()
    UnitAffectingCombat, ns.saved.playerName = busy, named
    ns.apply()
    is("a raid mark leaves the crest where it is", after[1], before[1])
    is("and stands beside it", visible(own.mark) and mark[1] >= after[1] + after[3] and mark[2] + mark[4] <= after[2] + after[4], true)
    do -- your own name begins after both and still ends before the number
        ns.saved.playerName = true ns.apply()
        local x, _, w = rect(own.name)
        is("the name is free of them", visible(own.name) and x >= mark[1] + mark[3] and x + w <= rect(own.number), true)
        ns.saved.playerName = named ns.apply()
        local free = own.name:GetWidth()
        UnitIsPVP = function() return false end ns.apply()
        local mx, my, mw, mh = rect(own.mark)
        local bx, by, bw, bh = rect(own.bar)
        is("without the crest the mark is on the edge again", math.abs(my + mh / 2 - by - bh) < 0.1 and mx + mw / 2 < bx + bw / 4, true)
        is("and the name has its room", own.name:GetWidth() > free, true)
        UnitIsPVP = function() return true end ns.apply()
    end
    W.marks = marks marked()
    is("without the mark the crest stays", rect(tile), before[1])
    UnitIsPVPFreeForAll = function() return true end
    is("everybody against everybody", (crest()), "FFA")
    UnitFactionGroup = side
    UnitIsPVP, UnitIsPVPFreeForAll = flagged, free
end

-- The pet: only who can call one is reminded.
local function reminded()
    W.pet, W.combat, W.inst = false, true, "party"
    for _ = 1, 4 do
        time = time + 3
        play()
    end
    local seen = false
    for _, o in ipairs(allobjs) do
        seen = seen or (o.file == "spell:883" or o.file == "spell:688") and visible(o)
    end
    W.combat, W.inst = false, nil
    return seen
end
is("no pet learned yet", reminded(), false)
W.known = {[883] = true, [688] = true}
is("a pet is missing", reminded(), class == "HUNTER" or class == "WARLOCK")
if class == "WARLOCK" then
    W.known[18788] = true
    is("given up for power", reminded(), false)
end
W.known = nil

is("menu and bags can be seen, the game's experience can't: it has a line of its own", MicroMenuContainer.alpha .. BagsBar.alpha .. MainStatusTrackingBarContainer.alpha, "110")
ns.db.everydayCorners = true
play()
is("hidden if you want that, the menu only turns faint", MicroMenuContainer.alpha .. " " .. BagsBar.alpha, "0.4 0")
do -- else they fade with the bars, but never as far as that nobody finds the menu
    local when, to = ns.saved.fadeWhen, ns.saved.fadeTo
    ns.saved.everydayCorners, ns.saved.fadeWhen, ns.saved.fadeTo = false, "rest", 0.25
    play()
    is("faint with the bars", MicroMenuContainer.alpha .. " " .. BagsBar.alpha, "0.4 0.25")
    ns.saved.everydayCorners, ns.saved.fadeWhen, ns.saved.fadeTo = true, when, to
    play()
end
W.over = MicroMenuContainer
play()
is("the menu comes with the mouse", MicroMenuContainer.alpha, 1)
W.over = MainStatusTrackingBarContainer
play()
is("the game's experience doesn't", MainStatusTrackingBarContainer.alpha, 0)
W.over = nil
local blocks
for i = 1, 60 do
    local name, value = debug.getupvalue(ns.frameGroups.units.update, i)
    blocks = name == "blocks" and value or blocks
end
is("no focus sign on yourself", blocks.player.focus.shown, false)
local line = ns.elementFrame("experience")
local view
for _, frame in ipairs(allobjs) do
    view = frame.parent == line.body and frame.fill and frame or view
end
is("experience has a thin line", view.shown ~= false and line:GetHeight() < 10, true)
W.maxLevel = true
run(ns.frameGroups.experience.update)
is("gone at the highest level", view.shown, false)
local function fame()
    for _, frame in ipairs(allobjs) do
        if frame.parent == line.body and frame.fill and frame ~= view then return frame end
    end
end
is("nothing tracked, no second line", fame().shown, false)
W.faction = {factionID = 47, name = "Ironforge", reaction = 5, currentReactionThreshold = 3000, nextReactionThreshold = 9000, currentStanding = 3693}
run(ns.frameGroups.experience.update)
local _, alone = rect(fame())
W.maxLevel = nil
run(ns.frameGroups.experience.update)
local _, below = rect(fame())
local _, above = rect(view)
is("the tracked reputation shows", visible(fame()), true)
is("below the experience", below < above - 4, true)
is("both end above the menu buttons", ns.barsBottom() - below < 13.5, true)
is("in its place at the highest level", alone > below - 0.1, true)
W.faction = nil
run(ns.frameGroups.experience.update)
is("gone when no longer tracked", fame().shown, false)
do -- "Standard": three rows in the middle and two bars at the right edge, which have nothing to do with the line below the rows
    local keep, before, made, has, block = SlideUIProfiles.edge, {}, {}, C_ActionBar.HasAction, ns.saved.blockMultiBarRight
    local function put(name, i, x, y)
        local button = _G[name .. i]
        if not button then button = CreateFrame("Button", nil, UIParent) _G[name .. i] = button made[#made + 1] = name .. i end
        before[button] = {button.pts, button.shown, button.w, button.h}
        button:SetSize(36, 36) button:ClearAllPoints() button:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x, y) button:Show()
    end
    local wide, high = UIParent:GetSize()
    for i = 1, 12 do
        put("ActionButton", i, wide / 2 + (i - 7) * 37.8, 48.6)
        put("MultiBarRightButton", i, wide - 40, high / 2 + (6 - i) * 37.8)
        put("MultiBarLeftButton", i, wide - 77.8, high / 2 + (6 - i) * 37.8)
    end
    SlideUIProfiles.edge = 2
    run(ns.frameGroups.experience.update)
    tick(1)
    local x, y, w, h = rect(view)
    is("the experience is as wide as the rows", math.floor(x - wide / 2 + 0.5) .. " " .. math.floor(w + 0.5), "-227 452")
    is("and has air to the bars and to the menu", ns.barsBottom() - y - h >= 3 and y >= 34.5 + 3, true)
    C_ActionBar.HasAction, SlideUIProfiles.edge, ns.saved.blockMultiBarRight = has, keep, block
    for button, was in pairs(before) do button.pts, button.shown, button.w, button.h = unpack(was) end
    for _, name in ipairs(made) do _G[name]:Hide() _G[name] = nil end
    MOVES = (MOVES or 0) + 1
    run(ns.frameGroups.experience.update)
end

run(ns.setEditPlace, "dungeon")
run(ns.setPreview, true)
play()
is("preview with four", group.blocks[4].name.text, "Morrak")
is("classes, not specs", group.blocks[1].icon.art.atlas, "classicon-priest")
run(ns.setPreview, false)
run(ns.setUnlocked, true)
play()
is("everything in one place", visible(group.blocks[1].name) and visible(ns.elementFrame("player")), true)
run(ns.setUnlocked, false)
for key, value in pairs(ns.DEFAULTS) do
    local other
    if type(value) == "boolean" then
        other = not value
    elseif type(value) == "number" then
        other = ns.ranges[key] and ns.ranges[key][2] or value
    end
    if other ~= nil then
        ns.db[key] = other
        run(ns.apply)
        ns.db[key] = value
    end
end
run(ns.apply)
play()

-- The settings are lost, the chat windows are not: they are taken again, and what is there twice goes.
do
    local before = W.wins
    W.wins = {}
    local function window(name, list) W.wins[#W.wins + 1] = {name = name, list = list, shown = true} end
    window("General", {"SAY", "PARTY", "PARTY_LEADER"}) window("Log", {}) window("Voice", {})
    for _ = 1, 2 do window(PARTY, {"PARTY", "PARTY_LEADER"}) end
    window("Trade", {"PARTY", "PARTY_LEADER"})
    for i = 7, 10 do W.wins[i] = {name = "", list = {}, shown = false} end
    SlideUIProfiles.chatTabs = nil
    for _, module in ipairs(ns.modules()) do
        if module.key == "chat" then module.stop() end
    end
    SlideUIProfiles.chatTabs = {[UnitGUID("player")] = {party = 5}}
    for _, module in ipairs(ns.modules()) do
        if module.key == "chat" then module.stop() end
    end
    play()
    play()
    is("no window of ours is left", W.wins[4].shown or W.wins[5].shown, false)
    is("one of your own stays", W.wins[6].shown, true)
    W.wins = before
end

-- Your own pet has a sign, the pets of others are never seen, whoever switched their plates on.
do
    local pet = class == "HUNTER" or class == "WARLOCK"
    W.cvars.nameplateShowFriendlyPlayerPets, W.inst, W.combat, ns.saved.petBefore = "0", nil, false, nil
    run(ns.updatePlates)
    is("the game shows pets", W.cvars.nameplateShowFriendlyPlayerPets, pet and "1" or "0")
    do -- the settings of somebody else in between
        local before = ns.saved
        ns.openSettings(ns.readProfile(ns.exportProfile()))
        ns.db.platesPet = false
        run(ns.updatePlates)
        is("after an import the pets go back as well", W.cvars.nameplateShowFriendlyPlayerPets, "0")
        ns.openSettings(before)
        ns.saved.petBefore = nil
        run(ns.updatePlates)
    end
    W.inst = "party"
    send("Nameplates", "PLAYER_ENTERING_WORLD")
    is("not in dungeons", W.cvars.nameplateShowFriendlyPlayerPets, "0")
    W.inst = nil
    local attack, same = UnitCanAttack, ns.sameUnit
    UnitCanAttack = function() return false end
    ns.sameUnit = function(a, b) return a == "nameplate5" and b == "pet" end
    local plate = PLATE("nameplate5", {name = "Bear", friend = true})
    send("Nameplates", "NAME_PLATE_UNIT_ADDED", "nameplate5")
    local sign
    for _, o in ipairs(allobjs) do
        if o.parent == plate and o.look then sign = o end
    end
    is("a sign over the pet", sign ~= nil and sign.icon ~= nil and sign.icon.shown, true)
    send("Nameplates", "NAME_PLATE_UNIT_REMOVED", "nameplate5")
    ns.sameUnit = function() return false end
    run(ns.updatePlates)
    for name, owned in pairs({["Guard"] = false, ["Something of a player"] = true}) do
        plate = PLATE("nameplate5", {name = name, friend = true, owned = owned})
        send("Nameplates", "NAME_PLATE_UNIT_ADDED", "nameplate5")
        is(name .. ": the game's plate", plate.UnitFrame.alpha, owned and 0 or 1)
        send("Nameplates", "NAME_PLATE_UNIT_REMOVED", "nameplate5")
    end
    do -- a player of the other side is no mate, one of your own is
        local player, side = UnitIsPlayer, UnitFactionGroup
        UnitIsPlayer = function() return true end
        for _, other in ipairs({"Horde", "Alliance"}) do
            UnitFactionGroup = function(unit) local mine = unit == "player" and "Alliance" or other return mine, mine end
            plate = PLATE("nameplate5", {name = "Stranger", friend = true})
            send("Nameplates", "NAME_PLATE_UNIT_ADDED", "nameplate5")
            local star = false
            for _, o in ipairs(allobjs) do
                if o.parent == plate and o.star and visible(o) then star = true end
            end
            is("a sign over somebody of the " .. other, star, other == "Alliance")
            send("Nameplates", "NAME_PLATE_UNIT_REMOVED", "nameplate5")
        end
        UnitIsPlayer, UnitFactionGroup = player, side
    end
    W.plates.nameplate5, UnitCanAttack, ns.sameUnit = nil, attack, same
end

-- The arrows at a creature are equally close to what is next to them, whatever its level: the level on the left, the line on the right.
do
    local attack, same, player, getPlate, level = UnitCanAttack, ns.sameUnit, UnitIsPlayer, C_NamePlate.GetNamePlateForUnit, W.level.nameplate7
    UnitCanAttack, UnitIsPlayer = function() return true end, function() return false end
    ns.sameUnit = function() return false end
    for _, wide in ipairs({9, 24}) do
        W.level.nameplate7 = wide
        local plate = PLATE("nameplate7", {name = "Pygmy Tide Crawler"})
        C_NamePlate.GetNamePlateForUnit = function(unit) return (unit == "target" or unit == "nameplate7") and plate or nil end
        send("Nameplates", "NAME_PLATE_UNIT_ADDED", "nameplate7")
        send("Nameplates", "PLAYER_TARGET_CHANGED")
        local frame
        for _, o in ipairs(allobjs) do if o.parent == plate and o.arrows then frame = o end end
        is("a creature has a plate of ours", frame ~= nil and frame.level.text.text, tostring(wide))
        for look, there in pairs({both = "truetrue", line = "falsetrue", arrows = "truefalse", none = "falsefalse"}) do
            ns.db.platesTarget = look
            run(ns.updatePlates)
            is("the target as chosen, " .. look, tostring(frame.arrows[1].parts[5].shown) .. tostring(frame.target.parts[1].shown), there)
        end
        ns.db.platesTarget = "both"
        run(ns.updatePlates)
        local x, _, w = rect(frame.bar)
        local left, _, leftWide = rect(frame.arrows[1])
        local right = rect(frame.arrows[2])
        local number, _, numberWide = rect(frame.level)
        local lineAt, _, lineWide = rect(frame.target)
        is("both arrows equally close, level " .. wide, math.abs((number - left - leftWide) - (right - lineAt - lineWide)) < 0.1, true)
        is("the level between arrow and bar", number >= left + leftWide and number + numberWide <= x, true)
        is("and close", right - x - w < 8, true)
        ns.db.platesTarget = "arrows"
        run(ns.updatePlates)
        is("without the line as close to the bar itself", math.abs((rect(frame.arrows[2])) - x - w - (number - left - leftWide)) < 0.1, true)
        ns.db.platesTarget = "both"
        run(ns.updatePlates)
        if os.getenv("SHOTS") then
            local others = {}
            for _, o in ipairs(allobjs) do
                if (o.parent == UIParent or not o.parent) and o ~= UIParent and o ~= plate and o ~= frame and o.shown then
                    others[#others + 1], o.shown = o, false
                end
            end
            plate.alpha, frame.alpha = 1, 1
            svg(os.getenv("SHOTS") .. "creature" .. wide .. ".svg", 1.5)
            for _, o in ipairs(others) do o.shown = true end
        end
        send("Nameplates", "NAME_PLATE_UNIT_REMOVED", "nameplate7")
    end
    UnitCanAttack, ns.sameUnit, UnitIsPlayer, C_NamePlate.GetNamePlateForUnit, W.level.nameplate7 = attack, same, player, getPlate, level
end

-- What stands beside the nameplate of your target: nothing lies on the arrows.
do
    ns.setPreview(true)
    run(ns.updatePlates)
    local seen = 0
    for _, o in ipairs(allobjs) do
        if o.arrows and o.quest and visible(o) then
            seen = seen + 1
            o.target:Hide()
            is("without a target the quest sign is at the bar", o.quest.pts.LEFT[1] == o.bar, true)
            o.target:Show()
            is("behind the arrow of the target", o.quest.pts.LEFT[1] == o.arrows[2], true)
            is("the dead zone is a sign for hunters only", o.near ~= nil, class == "HUNTER")
            if o.near then
                local x, _, w = rect(o.near)
                is("left of everything", x + w <= rect(o.arrows[1]), true)
            end
        end
    end
    -- Whatever shows beside the bar just now: both arrows stand right at it, none leaves room for what isn't there.
    local place
    local function search(call, deep)
        for i = 1, 60 do
            local name, value = debug.getupvalue(call, i)
            if not name or place then return end
            if name == "placeArrows" then place = value elseif type(value) == "function" and deep < 4 and debug.getinfo(value).source:find("/Nameplates.lua") then search(value, deep + 1) end
        end
    end
    search(ns.updatePlates, 1)
    local keep = {ns.db.platesSpec, ns.db.platesTarget, ns.db.platesCalm}
    for _, spec in ipairs({true, false}) do
        for _, look in ipairs({"both", "arrows"}) do
            for _, calm in ipairs({"always", "never"}) do
                ns.db.platesSpec, ns.db.platesTarget, ns.db.platesCalm = spec, look, calm
                run(ns.updatePlates)
                for _, o in ipairs(allobjs) do
                    if o.arrows and o.quest and visible(o) then
                        for _, level in ipairs({true, false}) do
                            o.level:SetShown(level)
                            run(place, o)
                            local function gap(side) -- to the nearest thing between arrow and bar
                                local x, _, w = rect(o.arrows[side == "left" and 1 or 2])
                                local least = 1000
                                for _, part in ipairs({o.bar, o.icon, o.level, o.calm, unpack(o.returns)}) do
                                    if visible(part) and not (part == o.icon and not spec) then
                                        local px, _, pw = rect(part)
                                        least = math.min(least, side == "left" and px - x - w or x - px - pw)
                                    end
                                end
                                return least
                            end
                            local what = ("icon %s, %s, sap %s, level %s"):format(tostring(spec), look, calm, tostring(level))
                            is("arrows right at what shows: " .. what, gap("left") > 0 and gap("left") < 5 and gap("right") > 0 and gap("right") < 5, true)
                        end
                        o.level:Show()
                    end
                end
            end
        end
    end
    ns.db.platesSpec, ns.db.platesTarget, ns.db.platesCalm = unpack(keep)
    run(ns.updatePlates)
    is("plates to look at", seen > 0, true)
    ns.setPreview(false)
    run(ns.updatePlates)
end

-- Damage still to come: from the text of the spell, tick by tick, off when it was resisted, never against players.
do
    local parts = {IsInInstance, UnitGUID, UnitIsPlayer, UnitCanAttack, UnitIsDeadOrGhost, C_Spell.GetSpellDescription, UnitChannelInfo, W.target}
    W.target, W.inst, W.combat = true, nil, false
    UnitGUID = function(unit) return unit == "target" and "Creature-1" or unit end
    UnitIsPlayer, UnitCanAttack, UnitIsDeadOrGhost = function() return W.versus or false end, function() return true end, function() return false end
    UnitChannelInfo = function() end
    local text
    C_Spell.GetSpellDescription = function() return text end
    local now, clock = GetTime(), GetTime
    GetTime = function() return now end
    local line = ns.dotLine(ns.bar(UIParent, 200, 20, "plates"), 2, 20)
    line:Set("target")
    local cast = 0
    local function dot(words)
        cast, text = cast + 1, words
        for _, o in ipairs(allobjs) do
            local call = o.events and o.events.UNIT_SPELLCAST_SENT and o.scripts.OnEvent
            if call and debug.getinfo(call).source:find("/Dots.lua") then
                run(call, o, "UNIT_SPELLCAST_SENT", "player", "Kobold", "cast" .. cast, 100 + cast)
                run(call, o, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast" .. cast, 100 + cast)
            end
        end
        return line.clip.shown and line.eats.v or 0
    end
    local function near(name, a, b) is(name, math.floor(a * 10 + 0.5), math.floor(b * 10 + 0.5)) end
    near("a whole DoT", dot("Causes 1,200 Shadow damage over 18 sec."), 1200)
    is("the skull hears about it", line.reach.v, 1200)
    is("against the hidden health", line.reach.hi, W.SECRET)
    near("the hit before it does not count", dot("Burns for 11 Fire damage and then an additional 20 Fire damage over 15 sec.") , 1220)
    is("an area counts for nobody", dot("Burns all enemies in the area for 90 Fire damage over 8 sec."), 1220)
    is("no DoT, no change", dot("Hurls a bolt for 50 Shadow damage."), 1220)
    now = now + 9.1
    line.draw(now)
    near("half of it gone", line.eats.v, 600 + 8)
    W.versus = true
    line.draw(now)
    is("not against players", line.clip.shown, false)
    ns.db.dotsPvP = true
    line.draw(now)
    is("unless you want it", line.clip.shown, true)
    ns.db.dotsPvP, W.versus = false, false
    local guid = UnitGUID -- where the game hides who somebody is
    UnitGUID = function() return W.SECRET end
    for _, unit in ipairs({"arena1", "targettarget", "focus", "party1", "mouseover"}) do
        send("Dots", "UNIT_COMBAT", unit, "WOUND", "", 5, 32) -- run() tells of an error
    end
    UnitGUID = guid
    now = now + 30
    line.draw(now)
    is("over", line.clip.shown, false)
    dot("30 Nature damage over 15 sec.")
    send("Dots", "UNIT_COMBAT", "target", "MISS", "", 0, 1)
    line.draw(now)
    is("somebody's swing misses", line.clip.shown, true)
    send("Dots", "UNIT_COMBAT", "target", "RESIST", "", 0, 8)
    line.draw(now)
    is("resisted", line.clip.shown, false)
    now = now + 60
    line.draw(now)
    dot("20 Nature damage over 15 sec.") -- an arrow that flies for 1.2 seconds
    local shot = now
    for tick = 1, 4 do
        now = shot + 1.2 + tick * 3
        send("Dots", "UNIT_COMBAT", "target", "WOUND", "", 0, 1)
        send("Dots", "UNIT_COMBAT", "target", "WOUND", "", 0, 8)
        line.draw(now)
        near("after tick " .. tick .. " of a late one", line.clip.shown and line.eats.v or 0, 20 - tick * 4)
    end
    now = shot + 15.6
    line.draw(now)
    near("its last tick still comes", line.clip.shown and line.window.shown and line.eats.v or 0, 4)
    now = shot + 16.7
    line.draw(now)
    is("then it is over", line.clip.shown, false)
    line:Set(nil)
    GetTime = clock
    IsInInstance, UnitGUID, UnitIsPlayer, UnitCanAttack, UnitIsDeadOrGhost, C_Spell.GetSpellDescription, UnitChannelInfo, W.target = unpack(parts, 1, 8)
end

-- The icons over the target tell what they are, and clicks go through them.
do
    ns.setOn("units", true) ns.startModules()
    local seen, wrong = 0, 0
    for _, o in ipairs(allobjs) do
        if o.filter and o.tipAt then
            seen = seen + 1
            wrong = wrong + ((o.motion ~= true or o.mouse ~= false) and 1 or 0)
        elseif o.filter and o.motion then
            wrong = wrong + 1
        end
    end
    is("icons with a tooltip", seen >= 18, true)
    is("they leave the clicks alone", wrong, 0)
end

-- Procs: those that are buffs are filled by the game, the others show once they can be pressed.
do
    local function rows()
        local list = {}
        for _, o in ipairs(allobjs) do
            if o.groups and o.unit == "player" and o.groups[1] and o.groups[1].w == 46 then list[#list + 1] = o end
        end
        return list
    end
    run(ns.updateProcs)
    local procs = ns.PROC_BUFFS or {}
    is("a row for the procs", #rows(), #procs > 0 and 1 or 0)
    is("every class has procs", #procs > 0 or class == "WARRIOR", true)
    if #procs > 0 then
        is("one icon each", #rows()[1].groups, #procs)
        is("it can be seen", visible(rows()[1]), true)
        ns.db.ignored[procs[1].buff] = true
        run(ns.updateProcs)
        is("one switched off", rows()[1] and #rows()[1].groups or 0, #procs - 1)
        ns.db.ignored[procs[1].buff] = nil
        run(ns.updateProcs)
        is("and on again", #rows()[1].groups, #procs)
        ns.db.procs = false
        run(ns.updateProcs)
        is("all off", #rows(), 0)
        ns.db.procs = true
        run(ns.updateProcs)
    end
    local seen = {}
    for _, proc in ipairs(ns.seenProcs()) do seen[proc.spells[1]] = true end
    for _, proc in ipairs(procs) do is("in the settings " .. proc.buff, seen[proc.buff], true) end
end

-- Small numbers, as damage per second is on low levels, have nothing behind the point.
is("short numbers", table.concat({ns.short(279.35714285714), ns.short(0.4), ns.short(999.9), ns.short(3911), ns.short(54321)}, " "), "279 0 999 3.9K 54.3K")

-- After a change of target or focus the icons over the bar are read anew, also in a fight.
do
    local fight = W.combat
    W.combat = true
    for _, unit in ipairs({"target", "focus"}) do
        local row
        for _, o in ipairs(allobjs) do
            if o.groups and o.unit == unit and o.Again then row = o end
        end
        local steps, hide, show, set = {}, row.Hide, row.Show, row.SetUnit
        function row:Hide() steps[#steps + 1] = "hide" hide(self) end
        function row:Show() steps[#steps + 1] = "show" show(self) end
        function row:SetUnit(u) steps[#steps + 1] = u set(self, u) end
        local last -- the module may have been started twice by now
        for _, o in ipairs(allobjs) do
            local call = o.scripts and o.scripts.OnEvent
            if call and debug.getinfo(call).source:find("Units.lua") and o.events and o.events.UNIT_PET then last = o end
        end
        last.scripts.OnEvent(last, unit == "target" and "PLAYER_TARGET_CHANGED" or "PLAYER_FOCUS_CHANGED")
        is("new " .. unit, table.concat(steps, " "), "none " .. unit .. " hide show")
        is("it stays with the " .. unit, row.unit == unit and row.shown ~= false, true)
        row.Hide, row.Show, row.SetUnit = nil, nil, nil
    end
    W.combat = fight
end

-- No power looks like the health of its class.
do
    local function color(...) return ("%.1f %.1f %.1f"):format(ns.powerColor(...)) end
    is("mana is bright", color("MANA", "WARLOCK"), "0.2 0.9 1.0")
    is("another one for mages", color("MANA", "MAGE") ~= color("MANA", "WARLOCK"), true)
    is("hidden: like mana", color(nil, nil), color("MANA", "PRIEST"))
    is("energy of a rogue", color("ENERGY", "ROGUE") ~= color("ENERGY", "DRUID"), true)
end

-- 1 to 4 above 5 to 8.
do
    local bar, keep, before = CreateFrame("Frame", nil, UIParent), MainActionBar, ns.saved.blocksDown
    bar:SetSize(200, 100) bar:SetPoint("BOTTOMLEFT", 300, 100)
    bar.shownButtonContainers = {}
    for i = 1, 8 do
        local box = CreateFrame("Frame", nil, bar)
        box:SetSize(45, 45)
        box:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", (i - 1) % 4 * 50, i > 4 and 50 or 0)
        bar.shownButtonContainers[i] = box
    end
    MainActionBar = bar
    local function low(i) local _, y = ns.rectOf(bar.shownButtonContainers[i]) return math.floor(y + 0.5) end
    ns.saved.blocksDown = true
    run(ns.placeBlocks) run(ns.placeBlocks)
    is("first row on top", low(1) - low(5), 50)
    is("the same column", (ns.rectOf(bar.shownButtonContainers[6])), (ns.rectOf(bar.shownButtonContainers[2])))
    ns.saved.blocksDown = false
    run(ns.placeBlocks) run(ns.placeBlocks)
    is("as the game has it", low(5) - low(1), 50)
    local on, shape = ns.isOn, ns.barShape
    ns.saved.blocksDown = true
    ns.isOn, ns.barShape = function(key) return key ~= "blocks" and on(key) end, function() return "mouse" end
    for _, o in ipairs(allobjs) do local f = o.scripts.OnEvent if f and debug.getinfo(f).source:find("BarBlocks") then f(o, "PLAYER_ENTERING_WORLD") end end
    run(ns.turnBars)
    is("without the layout part too", low(1) - low(5), 50)
    ns.isOn, ns.barShape = on, shape
    MainActionBar, ns.saved.blocksDown = keep, before
end

-- The world map: dungeons and ships on it, at their place and size whatever the zoom.
do
    local canvas = CreateFrame("Frame", nil, UIParent) canvas:SetSize(1000, 600)
    local map, zoom, here = CreateFrame("Frame", nil, UIParent), 1, 1434
    WorldMapFrame, map.ScrollContainer, map.BlackoutFrame = map, CreateFrame("Frame", nil, map), CreateFrame("Frame", nil, map)
    map.BorderFrame = {TitleContainer = CreateFrame("Frame", nil, map)}
    map.BorderFrame.TitleContainer.TitleText = map:CreateFontString()
    function map:GetCanvas() return canvas end
    function map:GetCanvasScale() return zoom end
    function map:GetMapID() return here end
    function map:EnumeratePinsByTemplate() return function() end end
    function map:OnMapChanged() end
    function map:OnCanvasScaleChanged() end
    function map:GetPinFrameLevelsManager() return {GetValidFrameLevel = function(_, name) return name == "PIN_FRAME_LEVEL_FLIGHT_POINT" and 2013 or 0 end} end
    local taxi, flights, side = C_TaxiMap, {}, UnitFactionGroup
    Enum.FlightPathFaction = {Neutral = 0, Horde = 1, Alliance = 2}
    C_TaxiMap = {ShouldMapShowTaxiNodes = function() return W.gameFlies or false end, GetTaxiNodesForMap = function() return flights end}
    C_ChatInfo = C_ChatInfo or {} C_ChatInfo.CancelEmote = C_ChatInfo.CancelEmote or function() end
    Enum.UIMapType = {World = 1, Continent = 2}
    CreateVector2D = function(x, y) return {x = x, y = y} end
    GetRealZoneText = function(id) return "Dungeon " .. id end
    local info, position = C_Map.GetMapInfo, C_Map.GetMapPosFromWorldPos
    C_Map.GetMapInfo = function(id) return {mapType = id == 947 and 1 or 3, name = "Zone " .. id} end
    -- Stranglethorn, with the numbers of the game's own table.
    C_Map.GetMapPosFromWorldPos = function(continent, at)
        if continent == 0 then return 1434, {x = (2220.8 - at.y) / 6381, y = (-11168.7 - at.x) / 4254} end
    end
    for _, module in ipairs(ns.modules()) do if module.key == "map" then module.start() end end
    local function seen()
        local list = {}
        for _, o in ipairs(allobjs) do if o.parent == canvas and o.names and o.shown then list[#list + 1] = o end end
        return list
    end
    map:OnMapChanged()
    local all, words = seen(), {}
    for _, icon in ipairs(all) do for _, name in ipairs(icon.names) do words[name] = icon end end
    is("the new dungeon in the jungle", words["Dungeon 2970"] ~= nil and words["Dungeon 2970"].art.atlas, "dungeon")
    is("no raid that isn't open", words["Dungeon 309"], nil)
    is("the ship", words["Ship to Zone 1413"] ~= nil and words["Ship to Zone 1413"].art.atlas, "flightmasterferry")
    is("both zeppelins, one spot, one icon", words["Ship to Zone 1411"] ~= nil and words["Ship to Zone 1411"], words["Ship to Zone 1420"])
    is("nothing of other zones", words["Dungeon 329"], nil)
    local ship = words["Ship to Zone 1413"]
    is("at its place", math.floor(ship.x / 10 + 0.5) .. " " .. math.floor(-ship.y / 6 + 0.5), "26 73")
    zoom = 2 map:OnCanvasScaleChanged()
    is("closer: the same size", seen()[1].scale, 0.5)
    local jungle = C_Map.GetMapPosFromWorldPos
    C_Map.GetMapPosFromWorldPos = function(continent, at) if continent == 0 then return 1415, {x = (16000 - at.y) / 35200, y = (7466 - at.x) / 23466} end end
    here = 1415 map:OnMapChanged()
    local cities = {}
    for _, icon in ipairs(seen()) do if icon.art.atlas:find("^poi") then cities[#cities + 1] = icon.art.atlas .. " " .. icon.names[1] end end
    is("whose city it is", table.concat(cities, " | "), "poi-alliance Zone 1455, Alliance | poi-alliance Zone 1453, Alliance | poi-horde Zone 1458, Horde")
    here = 1453 map:OnMapChanged()
    is("not on its own map", (function() for _, icon in ipairs(seen()) do if tContains(icon.names, "Zone 1453, Alliance") then return "there" end end end)(), nil)
    C_Map.GetMapPosFromWorldPos = jungle
    here = 947 map:OnMapChanged() is("not on the whole world", #seen(), 0)
    here = 1434 ns.saved.mapPlaces = false ns.updateMap() is("switched off", #seen(), 0) ns.saved.mapPlaces = true
    -- Flight points of your own side and the neutral ones.
    ns.updateMap()
    is("above what is explored", seen()[1].level or seen()[1]:GetFrameLevel(), 2013)
    local function flight(node, name, faction, x, new) return {nodeID = node, name = name, faction = faction, position = {x = x, y = 0.9}, atlasName = "own" .. faction, isUndiscovered = new or false} end
    flights = {flight(18, "Booty Bay, Stranglethorn", 1, 0.1), flight(4, "Sentinel Hill, Westfall", 2, 0.2), flight(80, "Ratchet, The Barrens", 0, 0.3, true), flight(3206, "zzOLD", 0, 0.4), flight(23, "Orgrimmar", 1, -0.4)}
    local function flying() ns.updateMap() local list = {} for _, icon in ipairs(seen()) do for _, name in ipairs(icon.names) do if name:find("^Flight") then list[#list + 1] = name .. " " .. icon.art.atlas end end end return table.concat(list, " | ") end
    local own, other = "Flight to Booty Bay own1", "Flight to Sentinel Hill own2"
    is("flights of your side", flying(), (side("player") == "Horde" and own or other) .. " | Flight to Ratchet, not discovered yet TaxiNode_Undiscovered")
    for _, icon in ipairs(seen()) do if icon.names[1]:find("^Ship to Zone 1413") then flights[1].position = {x = icon.x / canvas:GetWidth() / zoom, y = -icon.y / canvas:GetHeight() / zoom} end end
    is("beside the ship, not below it", flying():find(side("player") == "Horde" and own or "Ratchet", 1, true) ~= nil and (side("player") ~= "Horde" or seen()[#seen() - 1].names[1] == "Flight to Booty Bay"), true)
    ns.saved.mapPlaces = false is("they have a switch of their own", #seen() > 0 and flying():find("Ratchet") ~= nil, true) ns.saved.mapPlaces = true
    W.gameFlies = true is("not where the game shows them", flying(), "") W.gameFlies = nil
    ns.saved.mapFlights = false is("switched off", flying(), "") ns.saved.mapFlights = true
    C_TaxiMap = taxi
    C_Map.GetMapInfo, C_Map.GetMapPosFromWorldPos = info, position
end

-- The macro generator: no numbers, and what holds you back can be ended, whatever its rank.
do
    local book, lines, line, ranged, macros = W.book, C_SpellBook.GetNumSpellBookSkillLines, C_SpellBook.GetSpellBookSkillLineInfo, C_Spell.SpellHasRange, W.macros
    C_SpellBook.GetNumSpellBookSkillLines = function() return 2 end
    C_SpellBook.GetSpellBookSkillLineInfo = function(i) return {itemIndexOffset = i - 1, numSpellBookItems = 1} end
    C_Spell.SpellHasRange = function(id) return id ~= 1020 end
    W.book, W.macros = {{"General", 1}, {"One", 133}}, {}
    local info = C_Map.GetMapInfo
    C_Map.GetMapInfo = function() end
    if not SlideUIWindow or not visible(SlideUIWindow) then SlideUI_Open() end
    ns.openPage("macros")
    local function tiles(id)
        W.book = {{"General", 1}, {"One", id}}
        ns.refreshSettings()
        local list = {}
        for _, o in ipairs(allobjs) do
            if visible(o) and o.tick and (o.who or o.label) and (o.alpha or 1) == 1 then list[#list + 1] = o.who and o.who.name or o.label.text end
        end
        return table.concat(list, ", ")
    end
    is("a macro for an enemy", tiles(133), "Target, Mouseover, Focus, Nobody there: your target, Stop casting first, Shift: your focus")
    is("one for a mate", tiles(1022), "Target, Mouseover, Focus, You, Nobody there: your target, Stop casting first, Shift: yourself")
    is("a shield that can be ended", tiles(1020), "Stop casting first, Press again to end it")
    C_Map.GetMapInfo = info
    W.book, C_SpellBook.GetNumSpellBookSkillLines, C_SpellBook.GetSpellBookSkillLineInfo, C_Spell.SpellHasRange, W.macros = book, lines, line, ranged, macros
end

-- The auction house: the whole list at once, page by page where that doesn't come, and our tab behind those of other addons.
do
    local house, now, due = AUCTIONHOUSE(), GetTime(), {}
    local clock, later = GetTime, C_Timer.After
    GetTime = function() return now end
    C_Timer.After = function(seconds, f) due[#due + 1] = {now + seconds, f} end
    local function pass(seconds)
        now = now + seconds
        for i = #due, 1, -1 do
            if due[i][1] <= now then table.remove(due, i)[2]() end
        end
    end
    is("switched on", ns.isOn("auction"), true)
    local list, asked, events = {{500, 10, 900, 0}, {500, 5, 250, 0}, {500, 1, 0, 0}, {501, 1, 70, 1}, {502, 1, 7, 0}}, 0, nil
    C_AuctionHouse.ReplicateItems = function() asked = asked + 1 end
    C_AuctionHouse.GetNumReplicateItems = function() return #list end
    C_AuctionHouse.GetReplicateItemInfo = function(i) local one = list[i + 1] return nil, nil, one[2], 1, true, 1, nil, 0, 0, one[3], 0, nil, nil, nil, nil, one[4], one[1], false end
    debugprofilestop = debugprofilestop or function() return 0 end
    for _, o in ipairs(allobjs) do if o.scripts.OnEvent and debug.getinfo(o.scripts.OnEvent).source:find("/Auction.lua") then events = o end end
    local other = CreateFrame("Button", nil, house)
    other:SetSize(120, house.AuctionsTab:GetHeight()) other:SetPoint("LEFT", house.AuctionsTab, "RIGHT", 3, 0)
    is("hears the auction house", events ~= nil, true)
    events.scripts.OnEvent(events, "AUCTION_HOUSE_SHOW") pass(0) pass(2)
    local tab = SlideUIAuction.tab
    local left, _, wide = ns.rectOf(other)
    is("our tab stands behind the other one", math.abs(ns.rectOf(tab) - left - wide - 3) < 0.5, true)
    tab.scripts.OnClick(tab) is("open", visible(SlideUIAuction), true)
    other.scripts.OnClick(other) is("a page of another addon closes it", visible(SlideUIAuction), false)
    house:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)
    local scan for _, o in ipairs(allobjs) do if o.label and o.label.text == "Scan" and visible(o) then scan = o end end
    local function read() for _, o in ipairs(allobjs) do if o.scripts.OnUpdate and visible(o) and debug.getinfo(o.scripts.OnUpdate).source:find("/Auction.lua") then o.scripts.OnUpdate(o, 0.02) end end end
    W.browse, SlideUIStock.wholeAt = nil, nil
    scan.scripts.OnClick(scan)
    is("the whole list is asked for", asked, 1) is("no pages yet", W.browse, nil) is("the button stops it", scan.label.text, "Stop") pass(4) SlideUIAuctionScan.scripts.OnUpdate(SlideUIAuctionScan, 0) is("the wait counts", SlideUIAuctionScan.far.text, "5%")
    events.scripts.OnEvent(events, "REPLICATE_ITEM_LIST_UPDATE") read()
    is("the cheapest of each", ns.priceOf(500), 50) is("not what is sold", ns.priceOf(501), nil) is("read at once", ns.priceOf(502), 7)
    is("done", scan.label.text, "Scan")
    scan.scripts.OnClick(scan) is("within the quarter of an hour", asked, 1) is("page by page", W.browse ~= nil, true)
    scan.scripts.OnClick(scan)
    W.browse, SlideUIStock.wholeAt = nil, nil
    scan.scripts.OnClick(scan) pass(7.9) SlideUIAuctionScan.scripts.OnUpdate(SlideUIAuctionScan, 0.02) pass(1) is("it doesn't come: pages", W.browse ~= nil, true)
    local function far() return tonumber(SlideUIAuctionScan.far.text:match("^(%d+)%%")) end
    is("pages go on where the wait ended", far(), 9)
    C_AuctionHouse.SendBrowseQuery({}) is("your own search doesn't end it", scan.label.text ~= "Scan", true)
    events.scripts.OnEvent(events, "REPLICATE_ITEM_LIST_UPDATE") read() is("late but whole", scan.label.text, "Scan")
    is("it says that it is done", SlideUIAuctionScan.text.text:find("All prices are fresh", 1, true) ~= nil, true)
    pass(7) SlideUIAuctionScan.scripts.OnUpdate(SlideUIAuctionScan, 0) is("and goes", visible(SlideUIAuctionScan), false)
    GetTime, C_Timer.After = clock, later
    house:Hide()
end

-- What a recipe costs and brings (in its window: recipes.lua). Linen 1s each, thread from the merchant, the bag 10s in the auction house.
do
    local recipe, info, instant, named, out = ProfessionsUtil.GetRecipeSchematic, C_Item.GetItemInfo, C_Item.GetItemInfoInstant, C_Item.GetItemNameByID, C_TradeSkillUI.GetRecipeOutputItemData
    local slots = {{required = true, quantityRequired = 3, reagents = {{itemID = 2996}}}, {required = true, quantityRequired = 2, reagents = {{itemID = 2320}}}, {required = false, quantityRequired = 1, reagents = {{itemID = 77}}}}
    ProfessionsUtil.GetRecipeSchematic = function() return {reagentSlotSchematics = slots, quantityMin = 1, quantityMax = 1} end
    C_Item.GetItemInfo = function(id) return "Thing", nil, 1, 1, 1, "", "", 20, "", 1, 50, 1, 0, id == "item:4239" and W.bind or 0 end
    C_Item.GetItemInfoInstant = function(link) return tonumber(tostring(link):match("%d+")), "", "", "", 1, 1 end
    C_Item.GetItemNameByID = function(id) return "Item " .. id end
    C_TradeSkillUI.GetRecipeOutputItemData = function() return {itemID = 4238, hyperlink = W.made or "item:4238"} end
    local list = SlideUIStock.prices.Forever.list
    list[2996], list[4238], list[4239] = 100, 1000, 1000
    local sum = ns.recipePrice(1, "item:4238")
    is("materials, thread from the merchant", sum.cost, 320) is("worth after the share", sum.worth, 950) is("from the auction house", sum.how, "auction")
    W.bind = Enum.ItemBind.OnAcquire
    sum = ns.recipePrice(1, "item:4239")
    is("what you can't sell there goes to the merchant", sum.how .. sum.worth, "vendor50")
    slots[4] = {required = true, quantityRequired = 1, reagents = {{itemID = 88}}}
    is("a price that is missing is said", ns.recipePrice(1, "item:4238").unknown, 1)
    slots[4] = nil
    ProfessionsUtil.GetRecipeSchematic, C_Item.GetItemInfo, C_Item.GetItemInfoInstant, C_Item.GetItemNameByID, C_TradeSkillUI.GetRecipeOutputItemData = recipe, info, instant, named, out
end

-- Several crafts one after the other: which one it is, and the time for all or for this one.
do
    local cast, rest, duration = UnitCastingInfo, C_TradeSkillUI.GetRemainingRecasts, ns.castOf
    local remaining, spell = 23, 2963
    UnitCastingInfo = function(unit) if unit == "player" and spell then return "Bolt", "Bolt", 1, 1000, 4000, true, "id", false, spell end end
    C_TradeSkillUI.GetRemainingRecasts = function() return remaining end
    local out, about = C_TradeSkillUI.GetRecipeOutputItemData, C_TradeSkillUI.GetRecipeInfo
    C_TradeSkillUI.GetRecipeOutputItemData, C_TradeSkillUI.GetRecipeInfo = function() end, function() end
    is("nothing known about a recipe: the icon of the spell", select(4, ns.castOf("player")), 1)
    C_TradeSkillUI.GetRecipeOutputItemData = function(id) return id == 2963 and {icon = 77} or {} end
    is("a recipe has the icon of what it makes", select(4, ns.castOf("player")), 77)
    spell = 7421 C_TradeSkillUI.GetRecipeInfo = function() return {icon = 78} end
    is("without an item its own", select(4, ns.castOf("player")), 78)
    spell, C_TradeSkillUI.GetRecipeOutputItemData, C_TradeSkillUI.GetRecipeInfo = 2963, out, about
    ns.castOf = function() return {GetRemainingDuration = function() return 2 end}, 1, "Bolt", 1, false end
    local own for _, o in ipairs(allobjs) do if o.scripts.OnEvent and debug.getinfo(o.scripts.OnEvent).source:find("/Middle.lua") and (function() for i = 1, 20 do if debug.getupvalue(o.scripts.OnEvent, i) == "noteBatch" then return true end end end)() then own = o end end
    is("the cast bar listens", own ~= nil, true)
    local function find(text) for _, o in ipairs(allobjs) do if o.text == text and visible(o) then return o end end end
    local ticks
    for _, o in ipairs(allobjs) do if o.scripts.OnUpdate and debug.getinfo(o.scripts.OnUpdate).source:find("/Middle.lua") then for i = 1, 20 do if debug.getupvalue(o.scripts.OnUpdate, i) == "each" then ticks = o end end end end
    local clock for i = 1, 20 do local name, value = debug.getupvalue(ticks.scripts.OnUpdate, i) if name == "clock" then clock = value end if name == "bar" then value:Show() value.unit = "player" for frame = 1, 9 do value = value and value.parent if value and value ~= UIParent then value:Show() end end end end
    own.scripts.OnEvent(own, "UNIT_SPELLCAST_START") ticks.scripts.OnUpdate(ticks, 0.1)
    is("the first of all", find("1 / 24") ~= nil, true) is("until the last", clock.text, "1:11")
    remaining = 21 own.scripts.OnEvent(own, "UNIT_SPELLCAST_START") is("the third", find("3 / 24") ~= nil, true)
    ns.saved.castBatch = "one" ticks.scripts.OnUpdate(ticks, 0.1) is("only this one", clock.text, "2.0")
    ns.saved.castBatch = "off" own.scripts.OnEvent(own, "UNIT_SPELLCAST_START") is("switched off", find("3 / 24"), nil) ns.saved.castBatch = "all"
    -- A long name has all the room between count and time, gets smaller first, and never touches either.
    local bar, count for i = 1, 20 do local name, value = debug.getupvalue(ticks.scripts.OnUpdate, i) if name == "bar" then bar = value elseif name == "count" then count = value end end
    local function lay(name) UnitCastingInfo = function(unit) if unit == "player" then return name, name, 1, 1000, 4000, true, "id", false, spell end end own.scripts.OnEvent(own, "UNIT_SPELLCAST_START") bar.name:SetText(name) bar:FitName() end
    local function free() local left, _, wide = ns.rectOf(bar.name) local at, _, long = ns.rectOf(count) return left >= at + long + 2 and left + wide <= ns.rectOf(clock) end
    ns.saved.castBatch = "one" remaining = 21
    lay("Bolt") is("a short name in its size", bar.name.size, ns.db.castHigh * 0.6) is("beside the count and the time", free(), true)
    lay("Robe of the Archmage") is("a long one gets smaller", bar.name.size < ns.db.castHigh * 0.6 and bar.name.size > ns.db.castHigh * 0.5, true) is("and still touches neither", free(), true)
    ns.saved.castTime = false lay("Bolt") is("no time: room up to the end", bar.name:GetWidth() > 100, true) ns.saved.castTime = true
    ns.saved.castBatch = "all"
    own.scripts.OnEvent(own, "UPDATE_TRADESKILL_CAST_STOPPED") remaining = 0
    own.scripts.OnEvent(own, "UNIT_SPELLCAST_START") is("a single one isn't counted", find("1 / 1"), nil)
    UnitCastingInfo, C_TradeSkillUI.GetRemainingRecasts, ns.castOf = cast, rest, duration
end

-- What disenchanting yields: chances, prices, and whether selling is better. Dust 22s, essence 3g, shard 6g.
do
    local info, instant, level, named, known, place = C_Item.GetItemInfo, C_Item.GetItemInfoInstant, C_Item.GetDetailedItemLevelInfo, C_Item.GetItemNameByID, ns.known, C_Item.GetItemLocation
    local quality, high, class, bind = 2, 63, Enum.ItemClass.Armor, 0
    C_Item.GetItemInfo = function() return "Runecloth Shoulders", nil, quality, high, 58, "", "", 1, "", 1, 9000, class, 1, bind end
    C_Item.GetItemInfoInstant = function(link) return tonumber(tostring(link):match("%d+")), "", "", "INVTYPE_SHOULDER", 1, class end
    C_Item.GetDetailedItemLevelInfo = function() return high end
    C_Item.GetItemNameByID = function(id) return ({[16204] = "Illusion Dust", [16203] = "Greater Eternal Essence", [14344] = "Large Brilliant Shard"})[id] or "Item " .. id end
    ns.known = function(spell) return spell == 13262 or known(spell) end
    local list = SlideUIStock.prices.Forever.list
    list[16204], list[16203], list[14344], list[13867] = 2200, 30000, 60000, 5000
    local got = ns.yields("item:13867")
    is("three things", #got, 3) is("dust first from armour", got[1][1] .. " " .. got[1][2] .. " " .. got[1][3] .. "-" .. got[1][4], "75 16204 2-5")
    is("on average", math.floor(ns.yieldWorth(got)), math.floor(2200 * 3.5 * 0.75 + 30000 * 2.5 * 0.2 + 60000 * 0.05))
    local lines, raw = {}, ""
    local tip = GameTooltip
    local double, line, number, shift = tip.AddDoubleLine, tip.AddLine, tip.NumLines, W.shift
    tip.NumLines = function() return #lines end
    local below = tip:CreateFontString() -- the blank line below that for disenchanting
    below:SetFont("", 12, "")
    local names = {}
    for i = 1, 20 do names[i], _G["GameTooltipTextLeft" .. i] = _G["GameTooltipTextLeft" .. i] or false, below end
    local function row() -- what lies on that line, from left to right or, with Shift, from top to bottom
        local list, slots = {}, nil
        for _, o in ipairs(allobjs) do if o.slots and o.parent == tip then slots = visible(o) and o.slots end end
        for i, slot in ipairs(slots or {}) do
            if visible(slot.icon) then
                local out = {}
                for _, part in ipairs({"count", "chance", "name", "price"}) do
                    if visible(slot[part]) then out[#out + 1] = (slot[part].text:gsub("|T.-|t", "")) end
                end
                list[#list + 1] = table.concat(out, " ")
            end
        end
        return table.concat(list, ", ")
    end
    tip.AddDoubleLine = function(_, a, b) raw = raw .. b lines[#lines + 1] = a:gsub("|T.-|t", "") .. " | " .. b:gsub("|T.-|t", "+") end
    tip.AddLine = function(_, a) lines[#lines + 1] = a end
    -- All of ours in the order in which the game calls it: prices, then what disenchanting brings.
    local post
    for i = 1, 20 do
        local name, value = debug.getupvalue(ns.onItemTip, i)
        post = name == "tips" and value or post
    end
    local auctionator = C_AddOns.IsAddOnLoaded
    C_AddOns.IsAddOnLoaded = function(name) return name ~= "Auctionator" and auctionator(name) end
    local function tell(tooltip, data) for i = 1, 2 do post[i](tooltip, data) end end
    tell(tip, {id = 13867, hyperlink = "item:13867"})
    local all = table.concat(lines, "\n")
    is("how many and how likely", row(), "2-5 75%, 2-3 20%, 5%")
    is("right below the prices", all:find("Auction[^\n]*\n *Disenchant") ~= nil, true)
    do
        local before = below.text
        W.shift = true
        for _, o in ipairs(allobjs) do if o.slots and o.scripts.OnEvent then o.scripts.OnEvent(o, "MODIFIER_STATE_CHANGED", "LSHIFT", 1) end end
        is("with Shift names and the price of one", row(), "75% 2-5 Illusion Dust each  0g 22s, 20% 2-3 Greater Eternal Essence each  3g 0s, 5% Large Brilliant Shard 6g 0s")
        is("in a higher line", select(2, below.text:gsub("\n", "")) > select(2, before:gsub("\n", "")), true)
        W.shift = shift
        for _, o in ipairs(allobjs) do if o.slots and o.scripts.OnEvent then o.scripts.OnEvent(o, "MODIFIER_STATE_CHANGED", "LSHIFT", 0) end end
        is("short again after it", row() .. below.text, "2-5 75%, 2-3 20%, 5%" .. before)
        if tip.scripts.OnTooltipCleared then tip.scripts.OnTooltipCleared(tip) end
        is("gone with the tooltip", row(), "")
    end
    is("the tick is one that can be seen, in white", raw:find("signs:13:13:0:0:1024:1024:384:448:256:320|t", 1, true) ~= nil, true)
    local function order(text) local out = {} for name in text:gmatch("(%a+) |") do if name == "Vendor" or name == "Auction" or name == "Disenchant" then out[#out + 1] = name end end return table.concat(out, " ") end
    is("the better way with a tick", (all:find("Disenchant | + ~", 1, true) and all:find("Auction | 0g 50s", 1, true)) ~= nil and select(2, all:gsub("| %+", "")) == 1, true)
    is("the prices first, then disenchanting", order(all), "Auction Disenchant")
    list[13867], lines = 500000, {} tell(tip, {id = 13867, hyperlink = "item:13867"}) is("or selling", table.concat(lines, "\n"):find("Auction | + 50g", 1, true) ~= nil, true)
    is("then without one below", select(2, table.concat(lines, "\n"):gsub("| %+", "")), 1)
    -- With the merchant, whose price the game itself hands over.
    list[13867], lines = nil, {}
    local paid
    for i = 1, 20 do
        local name, value = debug.getupvalue(post[1], i)
        paid = name == "pays" and value or paid
    end
    paid[tip] = 9000 list[13867] = 5000 tell(tip, {id = 13867, hyperlink = "item:13867"})
    is("vendor, auction, disenchanting", order(table.concat(lines, "\n")), "Vendor Auction Disenchant")
    is("no line without a price", table.concat(lines, "\n"):find("| \n"), nil)
    paid[tip], list[13867], lines = 9000, nil, {} tell(tip, {id = 13867, hyperlink = "item:13867"})
    is("without a price from the auction house that line is missing", order(table.concat(lines, "\n")), "Vendor Disenchant")
    list[13867], lines = 5000, {}
    list[16203], lines = nil, {} tell(tip, {id = 13867, hyperlink = "item:13867"}) all = table.concat(lines, "\n")
    is("no average without all prices", all:find("Disenchant | |cff%x+no price yet") ~= nil and not all:find("+", 1, true), true)
    C_AddOns.IsAddOnLoaded = auctionator
    list[16203] = 30000
    class = Enum.ItemClass.Weapon is("essence first from weapons", ns.yields("item:13867")[1][2], 16203)
    quality = 3 is("a shard from blue ones", ns.yields("item:13867")[1][2], 14344)
    high, lines, list[11178] = 50, {}, 10000 tell(tip, {id = 13867, hyperlink = "item:13867"})
    is("nothing to average with only one thing", table.concat(lines, "\n"):find("Disenchant | + 1g", 1, true) ~= nil and row(), "100%") high = 63
    quality = 4 high = 66 is("crystals from epic ones", ns.yields("item:13867")[1][2], 20725)
    is("not what can't be", ns.yields("item:12584"), nil)
    quality = 1 is("nor white ones", ns.yields("item:13867"), nil) quality = 2
    ns.saved.profChances, lines = false, {} tell(tip, {id = 13867, hyperlink = "item:13867"}) is("switched off", order(table.concat(lines, "\n")), "Auction") ns.saved.profChances = true
    tip.AddDoubleLine, tip.AddLine, tip.NumLines = double, line, number
    for i, name in ipairs(names) do _G["GameTooltipTextLeft" .. i] = name or nil end
    C_Item.GetItemInfo, C_Item.GetItemInfoInstant, C_Item.GetDetailedItemLevelInfo, C_Item.GetItemNameByID, ns.known, C_Item.GetItemLocation = info, instant, level, named, known, place
end
