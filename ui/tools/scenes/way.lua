-- Worn gear leads to somebody who repairs it, and the row on the world map to everybody else.
-- covers: Way Places Wave Needs
-- games: forever
-- server: tele name Slidetest Crossroads
Scene(function()
    stand("IsResting", function() return true end)
    stand("GetInventoryItemDurability", function(slot) if slot == INVSLOT_CHEST then return 1, 100 end end)
    local function worn()
        for _, button in ipairs({SlideNS.elementFrame("needs").body:GetChildren()}) do
            if button:IsObjectType("Button") and button:IsShown() and button.from == "Damaged gear" then return button end
        end
    end
    local function spot(frame)
        local x, y = frame:GetCenter()
        local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        return ("%d %d"):format(x * scale / UIParent:GetWidth() * 2560, 1440 - y * scale / UIParent:GetHeight() * 1440)
    end
    if not till("the reminder is there", 5, worn) then return end
    local one, yards = SlideNS.nearest("r")
    note("nearest", one and one.name, yards, GetPlayerFacing())
    shot()
    hand("click " .. spot(worn()))
    till("the golden mark is set", 5, function() return C_Map.HasUserWaypoint() end)
    stand("IsResting", function() return false end) wait(1.5)
    is("out of the inn it goes on", SlideNS.wayLeft("r") ~= nil and worn() ~= nil, true)
    note("way", SlideNS.wayLeft("r"))
    hand("move 1280 1300") wait(0.5) shot()
    ToggleWorldMap() wait(1)
    till("the map is there", 5, function() return WorldMapFrame:IsShown() end)
    shot()
    local row
    for _, child in ipairs({WorldMapFrame.ScrollContainer:GetChildren()}) do
        if child.icons then row = child end
    end
    is("the row on the map", row ~= nil and row:IsVisible(), true)
    if row then
        hand("move " .. spot(row.icons[4])) wait(1) shot()
        hand("click " .. spot(row.icons[4])) wait(1) shot()
        is("a mark on the inn", C_Map.HasUserWaypoint(), true)
    end
    C_Map.ClearUserWaypoint()
    if WorldMapFrame:IsShown() then ToggleWorldMap() end
    wait(0.5)
    -- Two professions: the row says for which, and a second click takes the next.
    stand("GetProfessions", function() return 1, 2 end)
    stand("GetProfessionInfo", function(index)
        if index == 1 then return "Blacksmithing", 1, 80, 150, 0, 0, 164 end
        return "Tailoring", 1, 20, 75, 0, 0, 197
    end)
    ToggleWorldMap() wait(1)
    local trainer
    for _, icon in ipairs(row and row.icons or {}) do if icon.kind == "p" then trainer = icon end end
    is("the profession trainer is there", trainer ~= nil and trainer:IsVisible(), true)
    if trainer then
        hand("move " .. spot(trainer)) wait(1) shot()
        hand("click " .. spot(trainer)) wait(1) shot()
        is("a mark on a trainer", C_Map.HasUserWaypoint(), true)
    end
    C_Map.ClearUserWaypoint()
end)
