-- Diminishing returns on nameplates outside arenas: your own crowd control, when it lands, when it is over, when nothing works any more.
local FOREVER = os.getenv("FOREVER") == "1"
local function is(what, got, want)
    print((got == want and "ok\t" or "FAIL\t") .. (FOREVER and "Forever " or "") .. "returns " .. what .. (got == want and "" or ": " .. tostring(got) .. " ~= " .. tostring(want)))
end
geterrorhandler = function() return function(text) print("FAIL returns " .. tostring(text)) end end
SlideUISettings = {welcomed = true, modules = {}, places = {}}
W.inst, W.target = nil, false
fire("PLAYER_LOGIN") fire("PLAYER_ENTERING_WORLD") tick(1)
ns.setOn("plates", true) ns.startModules()
local plates, ears = nil, {}
for _, o in ipairs(allobjs) do
    local f = o.scripts.OnEvent
    local from = f and debug.getinfo(f).source or ""
    if from:find("Returns.lua") then ears[#ears + 1] = o elseif f and not o.parent and from:find("Nameplates.lua") then plates = o end
end
local function send(event, ...) for _, o in ipairs(ears) do o.scripts.OnEvent(o, event, ...) end end
PLATE("nameplate1", {name = "Selwyn", class = "MAGE", player = true})
plates.scripts.OnEvent(plates, "NAME_PLATE_UNIT_ADDED", "nameplate1")
local on, spell = {}, 118
C_UnitAuras.GetUnitAuraInstanceIDs = function(_, filter) return filter:find("PLAYER") and on or {} end
C_UnitAuras.GetAuraDataByAuraInstanceID = function() return {spellId = spell, expirationTime = GetTime() + 60} end
local function first() return ns.ownReturns("nameplate1")[1] end
local function land(id) on = {id} send("UNIT_AURA", "nameplate1") end
local function over() on = {} send("UNIT_AURA", "nameplate1") end
is("nothing yet", first(), nil)
if not FOREVER then -- every animal is a spell of its own
    local name = C_Spell.GetSpellName
    C_Spell.GetSpellName = function(id) return (id == 118 or id == 321395) and "Polymorph" or name(id) end
    is("polymorph into another animal", ns.returnWords(321395), "incapacitates")
    is("any other spell", ns.returnWords(321396), nil)
    C_Spell.GetSpellName = name
end
land(1)
is("it is there at once", first() ~= nil, true)
is("the next one is shorter", first().immune, false)
-- Only in the open and in battlegrounds.
local place = IsInInstance
local function drawn(where)
    IsInInstance = function() return where ~= "none", where end
    plates.scripts.OnEvent(plates, "NAME_PLATE_UNIT_REMOVED", "nameplate1")
    plates.scripts.OnEvent(plates, "NAME_PLATE_UNIT_ADDED", "nameplate1")
    IsInInstance = place
    local many = 0
    for _, o in ipairs(allobjs) do
        if type(o.returns) == "table" and o.returns[1] and visible(o) then
            for _, icon in ipairs(o.returns) do many = many + (icon.shown and 1 or 0) end
        end
    end
    return many
end
for _, one in ipairs({{"arena", 0}, {"party", 0}, {"pvp", 1}, {"none", 1}, {"arena", 0}}) do is("drawn: " .. one[1], drawn(one[1]), one[2]) end
drawn("none")
is("no time while it holds", first().start, nil)
over()
is("the time runs once it is over", first().seconds, 20)
land(2) over()
is("the second", first().immune, not FOREVER)
land(3) over()
is("the third", first().immune, true)
is("still one icon", #ns.ownReturns("nameplate1"), 1)
spell = 408
land(4)
is("a stun is another", #ns.ownReturns("nameplate1"), 2)
over() tick(21)
is("gone after its time", #ns.ownReturns("nameplate1"), 0)

-- Where the game keeps the auras to itself, their number and your own cast have to do.
C_UnitAuras.GetUnitAuraInstanceIDs = function() error("access") end
W.held = {nameplate1 = 1}
send("UNIT_AURA", "nameplate1")
is("somebody else's crowd control doesn't count", #ns.ownReturns("nameplate1"), 0)
W.held = {} send("UNIT_AURA", "nameplate1")
send("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 118)
W.held = {nameplate1 = 1} send("UNIT_AURA", "nameplate1")
is("yours does", #ns.ownReturns("nameplate1"), 1)
W.held = {} send("UNIT_AURA", "nameplate1")
is("and runs once it is over", first() and first().seconds, 20)
over() tick(40)

-- And where it says nothing at all, your cast at them has to do, unless it missed.
W.held = {} W.target = true
local exists = UnitExists
UnitExists = function(unit) return unit == "target" or exists(unit) end
UnitCanAttack, UnitIsPlayer = function() return true end, function() return true end
UnitGUID = function() return "Player-1" end
local function cast(missed)
    send("UNIT_SPELLCAST_SENT", "player", "Selwyn", "cast", 118)
    if missed then send("UNIT_COMBAT", "target", "RESIST") end
    send("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 118)
    tick(0.5)
end
cast(true)
is("missed", #ns.ownReturns("target"), 0)
tick(1) cast()
is("landed", #ns.ownReturns("target"), 1)
local one = ns.ownReturns("target")[1]
is("until it can no longer run", one and one.seconds, FOREVER and 35 or 28)
tick(1) cast()
is("the next one", one and one.times, 2)
