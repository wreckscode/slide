-- In a city, for a mage (./who.sh forever MAGE): no reagents, and a click shows the way to who sells them. Nothing about food, mages make their own.
-- covers: Needs Way Places
-- games: forever
-- server: tele name Slidetest Orgrimmar
Scene(function()
    stand("GetInventoryItemDurability", function() return 100, 100 end)
    local function spot(frame)
        local x, y = frame:GetCenter()
        local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        return ("%d %d"):format(x * scale / UIParent:GetWidth() * 2560, 1440 - y * scale / UIParent:GetHeight() * 1440)
    end
    local function lacking(from)
        for _, button in ipairs({SlideNS.elementFrame("needs").body:GetChildren()}) do
            if button:IsObjectType("Button") and button:IsShown() and button.from == from then return button end
        end
    end
    C_Map.ClearUserWaypoint()
    if select(2, UnitClass("player")) ~= "MAGE" then note("only for a mage", "./who.sh forever MAGE") return end
    for bag = 0, 4 do -- what other scenes left in the bags
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local item = C_Container.GetContainerItemInfo(bag, slot)
            if item and (item.itemID == 17020 or select(6, C_Item.GetItemInfoInstant(item.itemID)) == Enum.ItemClass.Consumable) then
                server("additem " .. item.itemID .. " -" .. item.stackCount) wait(0.3)
            end
        end
    end
    wait(1.5)
    is("nothing about food", lacking("Food and water"), nil)
    for _, from in ipairs({"Reagents"}) do
        if till(from .. " is lacking", 8, function() return lacking(from) end) then
            local button = lacking(from)
            wait(0.5)
            note(from, button.tip, button.does, button.who and button.who[1], button.who and button.who[2])
            hand("move " .. spot(button))
            till("the mouse is there", 8, function() return GameTooltip:IsOwned(button) end)
            wait(0.3) shot()
            hand("click " .. spot(button))
            till("the way there", 5, function() return C_Map.HasUserWaypoint() end)
            hand("move 1280 1300") wait(0.7) shot()
            hand("click " .. spot(lacking(from)))
            till("a second click ends it", 5, function() return not C_Map.HasUserWaypoint() end)
        end
    end
end)
