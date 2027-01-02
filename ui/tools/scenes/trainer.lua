-- A new level: the word in the chat leads to the trainer, and the world map says how much there is to learn.
-- covers: Learning Way Words Needs
-- games: forever
-- server: character level Slidetest 19
-- server: tele name Slidetest Crossroads
Scene(function()
    local ns = SlideNS
    local function spot(frame, right, up)
        local left, low, wide, high = frame:GetRect()
        high = up and up * 2 or high
        local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local x, y = (left + (right or wide / 2)) * scale / UIParent:GetWidth(), (low + high / 2) * scale / UIParent:GetHeight()
        return ("%d %d"):format(x * 2560, 1440 - y * 1440)
    end
    local function tipSays(words)
        for i = 1, GameTooltip:IsShown() and GameTooltip:NumLines() or 0 do
            for _, side in ipairs({"Left", "Right"}) do
                local text = _G["GameTooltip" .. "Text" .. side .. i]:GetText()
                if text and text:find(words, 1, true) then return true end
            end
        end
        return false
    end
    C_Map.ClearUserWaypoint()
    hand("move 1280 1300")
    server("levelup 1")
    local word
    till("the line with the word", 8, function()
        for _, line in ipairs(ChatFrame1.visibleLines or {}) do
            word = line:IsShown() and (line:GetText() or ""):find("SlideUI:nearest:c", 1, true) and line or word
        end
        return word
    end)
    if not word then return end
    wait(1.5)
    note("line", (word:GetText():gsub("|T.-|t", "")))
    local lines = word:GetNumLines()
    is("the word is in one piece", lines == 1 or not word:GetText():find("your trainer"), true)
    local at = spot(word, lines > 1 and 90 or word:GetStringWidth() - 40, 8)
    hand("move " .. at)
    till("the word says who", 5, function() return tipSays((ns.nearest("c") or {}).name) end)
    shot()
    hand("click " .. at)
    till("a click marks it", 5, function() return C_Map.HasUserWaypoint() and ns.wayLeft("c") end)
    is("and says so", tipSays("Click to show the way"), false)
    shot()
    hand("move 1280 1300")
    local lead
    till("the way stands above you", 3, function()
        for _, button in ipairs({ns.elementFrame("needs").body:GetChildren()}) do lead = button.from == "The way" and button:IsShown() and button or lead end
        return lead
    end)
    wait(0.7) shot()
    hand("move " .. spot(lead)) wait(1) shot()
    hand("click " .. spot(lead))
    till("a click on it ends the way", 5, function() return not C_Map.HasUserWaypoint() and not (lead:IsShown() and lead.from == "The way") end)
    hand("move 1280 1300")
    ToggleWorldMap() wait(1.2)
    local icon
    for _, child in ipairs({WorldMapFrame.ScrollContainer:GetChildren()}) do
        for _, one in ipairs(child.icons or {}) do icon = one.kind == "c" and one or icon end
    end
    is("the number on the trainer", icon.dot:IsShown() and tonumber(icon.dot.label:GetText()), (ns.atTrainer(UnitLevel("player"))))
    shot()
    hand("move " .. spot(icon)) wait(1)
    is("and what it costs", tipSays("new to learn"), true)
    shot()
    hand("move 1280 1300")
    ToggleWorldMap()
    server("levelup " .. 60 - UnitLevel("player")) wait(1)
end)
