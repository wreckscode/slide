-- What Calls.lua works with, per class. Of a list the first spell that is known counts, so every spec finds its own;
-- what nobody has learned simply never shows.
-- kick: stops a cast. lock: keeps their healer busy. peel: on whoever attacks a mate. guard: on the mate, {spell, own = false}
-- where it can't be cast on oneself. defend: {spell, how far below the set percentage}, heal = true for one that only heals.
-- purge: {spell, what it takes off an enemy}. cleanse: takes magic off a mate.
-- burst: {[your big cooldown] = seconds it lasts}. follow: what then holds their healer once lock is used up. These have no
-- cooldown, or are too dear to be called for all the time, so they are only asked for while you burst.
-- Checked against the arena guides of every spec on skill-capped.com and what the best 3v3 players have learned (murlok.io),
-- patch 12.1.
local _, ns = ...
local MAGIC, ENRAGE, BOTH = {Magic = true}, {Enrage = true}, {Magic = true, Enrage = true}

ns.callSpells = ({
    DEATHKNIGHT = {kick = {47528}, lock = {221562}, follow = {47476}, burst = {[51271] = 12, [1233448] = 15, [42650] = 30}, peel = {221562, 207167},
        defend = {{48707, 0}, {48792, 20}, {55233, 10}, {48743, 30, heal = true}}},
    DEMONHUNTER = {kick = {183752}, lock = {217832}, peel = {217832, 179057, 1234195}, guard = {{196718}},
        defend = {{198589, 0}, {204021, 0}}, purge = {{278326, MAGIC}}},
    DRUID = {kick = {106839, 78675}, lock = {5211, 99}, follow = {33786}, burst = {[102560] = 20, [194223] = 15, [102543] = 20}, peel = {5211, 99}, guard = {{102342}},
        defend = {{22812, 0}, {61336, 25}, {1261867, 15}}, purge = {{2908, ENRAGE}}, cleanse = {88423}},
    EVOKER = {kick = {351338}, lock = {360806}, peel = {360806}, guard = {{357170}},
        defend = {{363916, 0}}, cleanse = {360823}},
    HUNTER = {kick = {147362, 187707}, peel = {213691}, guard = {{53480, pet = true}}, trap = true, follow = {356719}, burst = {[19574] = 15, [288613] = 15, [1250646] = 8},
        defend = {{264735, 0}, {109304, 15, heal = true}, {186265, 40}}, purge = {{19801, BOTH}}},
    MAGE = {kick = {2139}, lock = {31661}, follow = {118}, burst = {[190319] = 10, [365350] = 15, [205021] = 6}, peel = {118}, defend = {{342245, 10}, {110959, 10}, {45438, 40}}, purge = {{30449, MAGIC}}},
    MONK = {kick = {116705}, lock = {115078}, peel = {115078, 119381}, guard = {{116849}},
        defend = {{122470, 0}, {115203, 20}}, cleanse = {115450}},
    PALADIN = {kick = {96231}, lock = {853}, peel = {853, 115750}, guard = {{6940, own = false}, {1022}, {204018}},
        defend = {{498, 0}, {403876, 0}, {31850, 10}, {86659, 20}, {642, 40}, {633, 45, heal = true}}, cleanse = {4987}},
    PRIEST = {kick = {15487}, lock = {88625, 8122}, follow = {15487}, burst = {[228260] = 20}, peel = {88625, 8122},
        guard = {{33206, own = false}, {47788, own = false}}, -- on oneself they are a defensive like any other
        defend = {{47585, 20}, {33206, 15}, {47788, 35}, {19236, 15, heal = true}}, purge = {{528, MAGIC}}, cleanse = {527}},
    ROGUE = {kick = {1766}, lock = {2094, 408}, peel = {2094, 408},
        defend = {{5277, 0}, {31224, 15}, {185311, 10, heal = true}}, purge = {{5938, ENRAGE}}},
    SHAMAN = {kick = {57994}, lock = {51514, 305483}, peel = {305483, 51514}, guard = {{98008}},
        defend = {{108271, 0}, {409293, 35}}, purge = {{378773, MAGIC}, {370, MAGIC}}, cleanse = {77130}},
    WARLOCK = {kick = {19647, 119910, 132409, 89766, 119914}, lock = {6789}, follow = {5782}, burst = {[205180] = 20, [265187] = 15, [1122] = 30, [442726] = 20},
        peel = {6789, 5484}, defend = {{108416, 0}, {104773, 10}, {212295, 25}}},
    WARRIOR = {kick = {6552}, lock = {107570}, peel = {107570, 5246}, guard = {{3411, own = false}},
        defend = {{118038, 0}, {184364, 0}, {871, 0}, {97462, 25}}},
})[ns.class]

-- What Ability alerts may ask for, to be changed on its page. The stun and trap of hunters belong together and stay as they are.
if ns.callSpells and not ns.forever then
    local kit = ns.callSpells
    local function flat(...)
        local all, seen = {}, {}
        for _, list in ipairs({...}) do
            for _, entry in ipairs(list) do
                local spell = type(entry) == "table" and entry[1] or entry
                if not seen[spell] then
                    seen[spell], all[#all + 1] = true, spell
                end
            end
        end
        return all
    end
    if not kit.trap then
        ns.addList({key = "callHold", name = "Alerts: crowd control", text = "What to press on the enemy healer.", spells = flat(kit.lock or {}, kit.follow or {})})
    end
    ns.addList({key = "callHelp", name = "Alerts: help for your team", text = "What to press when a team mate is in danger.", spells = flat(kit.peel, kit.guard or {})})
    ns.addList({key = "callDefend", name = "Alerts: defensives", text = "What to press when you are in danger.", spells = flat(kit.defend)})
end

-- How far you reach, for the enemy frames: the first you know. Ranged specs their usual spell, melee a stun, a throw or a kick.
ns.reachSpells = ({
    DEATHKNIGHT = {47541}, DEMONHUNTER = {185123, 204157, 217832}, DRUID = {106839, 8921}, EVOKER = {361469}, HUNTER = {147362, 259495},
    MAGE = {116}, MONK = {115078}, PALADIN = {20271}, PRIEST = {585}, ROGUE = {2094}, SHAMAN = {188196}, WARLOCK = {234153}, WARRIOR = {107570},
})[ns.class]

-- Which of your own spells stands for a kind of diminishing returns, so the icon says what of yours is shortened. The first you
-- know counts, else the first. Kinds your class has nothing for get a spell everybody knows, as all do if you want the same
-- icons on every class.
local COMMON = {Stun = 408, Incapacitate = 118, Disorient = 5782, Silence = 15487, Root = 122, Disarm = 236077, AoEKnockback = 132469, Taunt = 355}
local RETURNS = ({
    DEATHKNIGHT = {Stun = {221562}, Disorient = {207167}, Silence = {47476}},
    DEMONHUNTER = {Stun = {179057, 1234195}, Incapacitate = {217832}, Disorient = {207684}, Silence = {202137}},
    DRUID = {Stun = {5211, 22570}, Incapacitate = {99, 2637}, Disorient = {33786}, Root = {102359, 339}, AoEKnockback = {132469}},
    EVOKER = {Disorient = {360806}, Root = {358385}},
    HUNTER = {Stun = {19577}, Incapacitate = {187650}, Root = {162487}},
    MAGE = {Incapacitate = {118}, Disorient = {31661}, Root = {122}},
    MONK = {Stun = {119381}, Incapacitate = {115078}, Disarm = {233759}},
    PALADIN = {Stun = {853}, Disorient = {115750}},
    PRIEST = {Incapacitate = {88625}, Disorient = {8122}, Silence = {15487}},
    ROGUE = {Stun = {408}, Incapacitate = {6770}, Disorient = {2094}, Disarm = {207777}},
    SHAMAN = {Stun = {192058, 305483}, Incapacitate = {51514}, Root = {51485}, AoEKnockback = {51490}},
    WARLOCK = {Stun = {30283}, Incapacitate = {6789}, Disorient = {5782}},
    WARRIOR = {Stun = {107570, 46968}, Disorient = {5246}, Disarm = {236077}},
})[ns.class] or {}

-- The same for tooltips, for the spells of all classes: [spell] = its kind. tools/returns.py compares it with the game.
local KINDS = {
    Stun = {408, 1833, 853, 5211, 22570, 163505, 30283, 89766, 119381, 107570, 46968, 132168, 179057, 211881, 221562, 108194, 192058, 305483, 19577, 64044, 20549, 255654, 1234195, 109248, 474421, 202246, 202335, 205630, 385952, 389794, 210128},
    Incapacitate = {118, 51514, 6770, 1776, 2637, 99, 20066, 115078, 187650, 3355, 213691, 217832, 6789, 88625, 710, 383121, 113724, 107079, 9484, 353082},
    Disorient = {5782, 8122, 5246, 2094, 33786, 31661, 605, 5484, 6358, 207167, 207684, 360806, 115750, 1513, 10326, 205364, 198898},
    Silence = {15487, 47476, 202137, 215652}, Root = {339, 102359, 122, 162487, 358385, 51485, 212638, 370965, 1246167, 116095}, Disarm = {236077, 233759, 207777, 209749, 407028},
    AoEKnockback = {51490, 132469, 108199, 357214},
}
local WORDS = {Stun = "stuns", Incapacitate = "incapacitates", Disorient = "disorients and fears", Silence = "silences", Root = "roots", Disarm = "disarms", AoEKnockback = "knockbacks"}
local kindOf = {}
for kind, spells in pairs(KINDS) do
    for _, spell in ipairs(spells) do
        kindOf[spell] = kind
    end
end
-- Polymorph and Hex are a spell of its own for every animal, and new ones keep coming. All have the same name.
local ANIMALS = {118, 51514}
local function kindBy(spell)
    if spell and not kindOf[spell] then
        local name = C_Spell.GetSpellName(spell)
        for _, one in ipairs(ANIMALS) do
            if name and name == C_Spell.GetSpellName(one) then
                kindOf[spell] = kindOf[one]
            end
        end
    end
    return kindOf[spell] or ""
end

function ns.returnWords(spell)
    return WORDS[kindBy(spell)]
end

function ns.returnKind(spell)
    return Enum.SpellDiminishCategory[kindBy(spell)]
end

function ns.returnTexture(kind)
    local spells = ns.db.enemiesReturns == "own" and RETURNS[kind or ""] or nil
    if not spells then
        return COMMON[kind or ""] and C_Spell.GetSpellTexture(COMMON[kind]) or nil
    end
    for _, spell in ipairs(spells) do
        if C_SpellBook.IsSpellKnown(spell) or C_SpellBook.IsSpellKnown(spell, Enum.SpellBookSpellBank.Pet) then
            return C_Spell.GetSpellTexture(spell)
        end
    end
    return C_Spell.GetSpellTexture(spells[1])
end
