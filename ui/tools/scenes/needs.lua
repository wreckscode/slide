-- The reminders above the character, clicked by hand: broken gear shows the way (more in way.lua).
-- covers: Needs
-- games: forever
Scene(function()
    local function on(word)
        for _, button in ipairs({SlideNS.elementFrame("needs").body:GetChildren()}) do
            if button:IsObjectType("Button") and button:IsShown() and button.from == word then
                local x, y = button:GetCenter()
                local scale = button:GetEffectiveScale() / UIParent:GetEffectiveScale()
                return ("click %d %d"):format(x * scale / UIParent:GetWidth() * 2560, 1440 - y * scale / UIParent:GetHeight() * 1440)
            end
        end
    end
    local worn = INVSLOT_CHEST
    for slot = 1, 18 do if GetInventoryItemLink("player", slot) and GetInventoryItemDurability(slot) then worn = slot end end
    note("worn", GetInventoryItemLink("player", worn))
    stand("IsResting", function() return true end)
    stand("GetInventoryItemDurability", function(slot) if slot == worn then return 1, 100 end end)
    till("the reminder is there", 5, function() return on("Damaged gear") end)
    shot()
    hand((on("Damaged gear"):gsub("click", "move"))) -- why it is there, and below it what the game says
    till("the reason stands in the tooltip", 3, function() return GameTooltip:IsVisible() and GameTooltipTextLeft1:GetText() == "Repair your gear" end)
    is("nothing beside it", ShoppingTooltip1:IsShown(), false)
    is("the game's lines stand below it", GameTooltip:NumLines() > 3, true)
    shot()
    hand(on("Damaged gear"))
    till("the way is shown", 5, function() return SlideNS.wayLeft("r") ~= nil end)
    shot() wait(0.5)
    hand(on("Damaged gear"))
    till("a second click ends it", 5, function() return SlideNS.wayLeft("r") == nil end)
end)
