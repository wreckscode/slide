-- Enemy frames in arenas, party frames there and in every other group. Both are the same block, mirrored: spec icon towards the middle of the screen, then
-- health and trinket. Diminishing returns stand on the inner side of the enemies, what protects a mate on the inner side of theirs.
-- The button below takes clicks and can't change in combat. All that is seen sits in its view, which can.
local _, ns = ...
local readable, alphaFrom = ns.readable, ns.alphaFrom
local GAP, WIDE, POWER = 5, 9, 5
local BELOW, LESS = 44, 10 -- room for the cast bar below a frame, and how much smaller protections are than it is high
local PET, PET_CONTROL = 24, 38
local TEND = 26 -- what a healer has below each mate
local PIXEL = 2 / 3 -- the drafts count pixels on a 1440p screen
local TRINKET, DR_SECONDS, DR_ICONS = 336126, 20, 4
local TICK = 0.2
local ROWS = {party = 4, enemies = 3}
local TEAM = 3 -- of the rows, in arenas: there you stand among them, elsewhere you have a frame of your own

local function inArena()
    return select(2, IsInInstance()) == "arena"
end

local returns = {{}, {}, {}} -- by arena number: running diminishing returns {source, kind, immune, start, seconds}
local unseen = {} -- [arena unit] = true while the game can't see it
local groups = {}
ns.frameGroups = groups -- whatever has an update() here is drawn anew when settings change

local notFull
local function notFullCurve()
    if not notFull then
        notFull = C_CurveUtil.CreateCurve()
        notFull:SetType(Enum.LuaCurveType.Linear)
        for _, point in ipairs({{0, 1}, {0.994, 1}, {0.995, 0}, {1, 0}}) do
            notFull:AddPoint(point[1], point[2])
        end
    end
    return notFull
end
ns.notFullCurve = notFullCurve

-- Icons and their auras are finished when they are built, so a new height needs a reload. The width doesn't.
local built = {}
function ns.frameSize(key)
    built[key] = built[key] or ns.saved[key .. "High"]
    return ns.saved[key .. "Long"], built[key]
end

function ns.newHeights()
    for key, height in pairs(built) do
        if ns.saved[key .. "High"] ~= height then
            return true
        end
    end
    return false
end

local kinds = {} -- the kinds of diminishing returns, {number, name}
for name, number in pairs(Enum.SpellDiminishCategory) do
    kinds[#kinds + 1] = {number, name}
end
table.sort(kinds, function(one, other) return one[1] < other[1] end)

-- Which kind it is stays secret in arenas, but its number may go into a bar. So the icons of all kinds lie on top of each other,
-- each the fill of a bar that is empty below its number and full from it on: the uppermost full one is the right one.
local function newKinds(icon)
    local window = CreateFrame("Frame", nil, icon)
    ns.inset(window, icon)
    window:SetClipsChildren(true) -- a bar shows the whole picture, with the edge icons are drawn without
    local size = icon:GetWidth() / 0.84
    for i, kind in ipairs(kinds) do
        local bar = CreateFrame("StatusBar", nil, window)
        bar:SetSize(size, size)
        bar:SetPoint("CENTER")
        bar:SetFrameLevel(icon:GetFrameLevel() + 1 + i)
        bar:SetMinMaxValues(kind[1] - 1, kind[1])
        window[i] = bar
    end
    function window:Draw(number)
        for i, kind in ipairs(kinds) do
            local bar, texture = window[i], ns.returnTexture(kind[2])
            if bar.drawn ~= texture then
                bar.drawn = texture
                bar:SetStatusBarTexture(texture)
            end
            bar:SetValue(number)
        end
    end
    return window
end

local function newReturn(view, HEIGHT)
    local icon = ns.flatIcon(view, HEIGHT)
    icon.kinds = newKinds(icon)
    local above = icon:GetFrameLevel() + 2 + #kinds
    icon.cooldown:SetFrameLevel(above + 1)
    icon.cooldown.bare = true
    icon.cooldown:SetDrawSwipe(false)
    -- What is still bright is what is left: half of it, cut across, when the next one lasts half as long, nothing when they are immune.
    for _, name in ipairs({"half", "full"}) do
        local shade = CreateFrame("Frame", nil, icon)
        ns.inset(shade, icon)
        shade:SetFrameLevel(above)
        local dark = ns.block(shade, "dark")
        dark:SetAlpha(0.8)
        dark:SetAllPoints()
        if name == "half" then -- the fourth corner drawn in to the middle leaves the upper left triangle
            -- On a dark picture half dark looks like all dark, so what is left is lit up as well.
            local light = ns.block(shade, "text")
            light:SetBlendMode("ADD")
            light:SetAlpha(0.3)
            light:SetAllPoints()
            local function cut()
                local x, y = shade:GetWidth() / 2, shade:GetHeight() / 2
                dark:SetVertexOffset(LOWER_RIGHT_VERTEX or 4, -x, y)
                light:SetVertexOffset(UPPER_LEFT_VERTEX or 1, x, -y)
            end
            shade:SetScript("OnSizeChanged", cut)
            cut()
        end
        icon[name] = shade
    end
    icon:Hide()
    return icon
end
ns.newReturn = newReturn

-- On arena frames and nameplates alike. Says how many are seen.
function ns.drawReturns(icons, running)
    for i, icon in ipairs(icons) do
        local entry = running[i]
        icon:SetShown(entry ~= nil)
        if entry then
            icon.kinds:SetShown(entry.kind ~= nil)
            if entry.kind ~= nil then
                icon.kinds:Draw(entry.kind)
            else
                icon.art:SetTexture(entry.texture)
            end
            if entry.start then
                icon.cooldown:SetCooldown(entry.start, entry.seconds)
            else
                icon.cooldown:Clear()
            end
            alphaFrom(icon.full, entry.immune, 1, 0)
            alphaFrom(icon.half, entry.immune, 0, 1)
        end
    end
    return math.min(#icons, #running)
end

function ns.sampleReturns(icons, list) -- {{kind, immune}, ...}
    for i, icon in ipairs(icons) do
        local entry = list and list[i] or nil -- the list may be false
        icon:SetShown(entry ~= nil)
        if entry then
            icon.kinds:Draw(Enum.SpellDiminishCategory[entry[1]])
            icon.cooldown:Clear()
            icon.full:SetAlpha(entry[2] and 1 or 0)
            icon.half:SetAlpha(entry[2] and 0 or 1)
        end
    end
end

-- Under the mouse the rim is bright, so it is clear whom a mouseover macro hits. The line for the target lies around it.
function ns.hover(click, frame)
    local lines, width = {}, ns.px(frame, 2)
    for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
        local flat = side == "TOP" or side == "BOTTOM"
        local line = ns.block(frame, "text", "OVERLAY")
        line:SetPoint(flat and side .. "LEFT" or "TOP" .. side)
        line:SetPoint(flat and side .. "RIGHT" or "BOTTOM" .. side)
        line[flat and "SetHeight" or "SetWidth"](line, width)
        line:Hide()
        lines[#lines + 1] = line
    end
    local function show(on)
        for _, line in ipairs(lines) do
            line:SetShown(on)
        end
    end
    click:HookScript("OnEnter", function() show(true) end)
    click:HookScript("OnLeave", function() show(false) end)
end

-- What every unit frame has: click, icon, health with shield, power line, name, number and the two outlines.
function ns.unitBlock(name, parent, own, key)
    local inner, outer = own and "RIGHT" or "LEFT", own and "LEFT" or "RIGHT"
    local WIDTH, HEIGHT = ns.frameSize(key)
    local click = CreateFrame("Button", name, parent, "SecureUnitButtonTemplate")
    click:SetSize(HEIGHT + GAP + WIDTH, HEIGHT)
    ns.clickable(click, own)
    click:SetAttribute("*type1", "target")
    click:SetAttribute("*type2", own and "togglemenu" or "focus")
    click:Hide()
    local view = CreateFrame("Frame", nil, click)
    view:SetAllPoints()
    view:EnableMouse(false)
    local block = {click = click, view = view, own = own, key = key}
    block.icon = ns.flatIcon(view, HEIGHT)
    block.icon:SetPoint(inner)
    block.icon.cooldown:Hide()
    local bar = ns.bar(view, WIDTH, HEIGHT, key)
    bar:SetPoint(outer)
    bar.fill:SetMinMaxValues(0, 100)
    block.bar = bar
    ns.addShield(block, bar)
    ns.addHeals(block, bar)
    local top = CreateFrame("Frame", nil, bar)
    top:SetAllPoints()
    top:SetFrameLevel(block.shield:GetFrameLevel() + 2)
    block.mana = CreateFrame("StatusBar", nil, top)
    local edge = ns.px(bar, 3)
    block.mana:SetPoint("BOTTOMLEFT", bar, edge, edge)
    block.mana:SetPoint("BOTTOMRIGHT", bar, -edge, edge)
    block.mana:SetHeight(POWER)
    ns.surface(block.mana)
    block.mana:SetStatusBarColor(ns.powerColor())
    block.mana:SetMinMaxValues(0, 100)
    -- It lies over the full health, as it comes and goes by an alpha nobody may read.
    local back = block.mana:CreateTexture(nil, "BACKGROUND")
    back:SetColorTexture(0.07, 0.08, 0.1)
    back:SetPoint("BOTTOMLEFT")
    back:SetPoint("TOPRIGHT", 0, ns.px(bar, 2)) -- a fine line between it and the health
    block.mana:Hide()
    -- Sign, name and number stand in the middle of the health. While the line below shows they stand higher by half of it: what
    -- pushes them up is a bar nobody sees, as its value may be secret.
    local push = CreateFrame("StatusBar", nil, top)
    local lift = POWER + ns.px(bar, 2)
    push:SetOrientation("VERTICAL")
    push:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    push:SetSize(1, 2 * lift)
    push:SetPoint("LEFT", bar, "BOTTOMLEFT")
    push:SetAlpha(0)
    push:SetMinMaxValues(-1, 1)
    push:SetValue(0)
    local words = CreateFrame("Frame", nil, top)
    words:SetPoint("TOPRIGHT", bar)
    words:SetPoint("BOTTOMLEFT", push:GetStatusBarTexture(), "TOPLEFT")
    function block.setPower(alpha) -- 0 or 1, may be secret
        block.mana:SetAlpha(alpha)
        push:SetValue(alpha)
    end
    block.name = ns.text(words, 19, "text", "OUTLINE")
    block.name:SetPoint("LEFT", 13, 0)
    local extra = 0 -- how much wider than the 270 the texts were made for
    local before = 0 -- what stands in front of the name takes so much of its room
    block.name:SetJustifyH("LEFT")
    local function fitName()
        local how, sign = ns.saved[key .. "Health"], block.healer:IsShown()
        local width = how == "both" and (sign and 109 or 135) or (block.pointed or how == "number") and 135 or sign and 150 or 175
        block.name:SetWidth(width + extra - before)
    end
    function block.nameAfter(room)
        before = room
        block.name:SetPoint("LEFT", 13 + room, 0)
        fitName()
    end
    block.healer = ns.healerSign(words, 26)
    block.healer:SetPoint("LEFT", 9, 0)
    function block.setHealer(on)
        block.healer:SetShown(on)
        block.name:SetPoint("LEFT", on and 39 or 13, 0)
        fitName()
    end
    block.setHealer(false)
    block.number = ns.text(words, 25, "text", "OUTLINE")
    block.number:SetPoint("RIGHT", -12, 0)
    block.exact = ns.text(words, 15, "text", "OUTLINE")
    block.exact:SetPoint("RIGHT", block.number, "LEFT", -8, 0)
    block.dead = ns.text(words, 19, "soft", "OUTLINE")
    block.dead:SetPoint("RIGHT", -12, 0)
    block.dead:SetText("Dead")
    block.dead:Hide()
    block.low = ns.outline(bar, "low")
    block.low:Show()
    block.low:SetAlpha(0)
    ns.hover(click, bar)
    ns.hover(click, block.icon)
    ns.unitTip(click)
    -- Under the mouse the health itself instead of the percentage.
    local function point(on)
        block.pointed = on
        fitName()
        if block.unit and not ns.isSample() and readable(UnitExists(block.unit)) then
            ns.drawHealth(block)
        end
    end
    click:HookScript("OnEnter", function() point(true) end)
    click:HookScript("OnLeave", function() point(false) end)
    -- Around icon and bar like the rim under the mouse.
    block.targets = {ns.outline(bar, "target", 2), ns.outline(block.icon, "target", 2)}
    for _, line in ipairs(block.targets) do
        line:Show()
        line:SetAlpha(0)
    end
    block.focus = ns.corners(view, 8)
    block.mark = ns.raidMark(view, block.icon, 24)
    if own then -- on the other end of the bar: above the icon ends what holds the pet of the row before, beside it stand the attackers
        block.mark:SetPoint("CENTER", bar, "TOPLEFT", 10, 0)
    end
    if ns.forever then
        block.level = ns.levelBox(view, 18, true)
        block.level:SetFrameLevel(block.icon:GetFrameLevel() + 3) -- below crowd control
    end
    -- Width and names as the settings say. The click can't change in fights.
    function block.fit()
        block.name:SetAlpha(ns.saved[key .. "Name"] and 1 or 0)
        for _, line in ipairs(block.targets) do
            line.stretch(ns.reach(view, GAP, 2))
        end
        if InCombatLockdown() then
            return
        end
        local width, bare = ns.saved[key .. "Long"], ns.saved[key .. "Icon"] == false
        local whole = HEIGHT + GAP + width
        extra = (bare and whole or width) - 270
        click:SetSize(whole, HEIGHT)
        block.icon:SetAlpha(bare and 0 or 1) -- the bar takes its room, so nothing else moves
        bar:SetWidth(bare and whole or width)
        if block.level then -- in the corner of the icon, without one below its place
            block.level:ClearAllPoints()
            block.level:SetPoint(bare and "TOP" or "BOTTOMRIGHT", block.icon, bare and "BOTTOM" or "BOTTOMRIGHT", bare and 0 or -5, bare and -5 or 4)
        end
        point(block.pointed)
    end
    block.fit()
    return block
end

-- Who it is, in the game's own tooltip at its usual place.
function ns.unitTip(click, calm) -- calm: not in fights
    click:HookScript("OnEnter", function()
        local unit = click:GetAttribute("unit")
        if unit and readable(UnitExists(unit)) and not ns.isSample() and not (calm and InCombatLockdown()) then
            GameTooltip_SetDefaultAnchor(GameTooltip, click)
            GameTooltip:SetUnit(unit)
        end
    end)
    click:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- The health in words, on: what has the number, and beside it the exact one if there is room for both. Under the mouse always the
-- exact one. unit: nil for a sample. Health may be secret: only handed on, never looked at.
function ns.healthText(on, key, unit, percent)
    local how = ns.saved[key .. "Health"]
    local both = how == "both" and on.exact ~= nil
    local alone = not both and (how == "number" or on.pointed == true)
    local health = unit and UnitHealth or function() return percent * 4850 end
    if alone then
        on.number:SetText(ns.short(health(unit)))
    else
        on.number:SetFormattedText("%.0f", percent)
    end
    if on.exact then
        on.exact:SetShown(both)
        if both then
            on.exact:SetText(ns.short(health(unit)))
        end
    end
    if alone or how == "percent" or how == "both" then
        on.number:SetAlpha(1)
    elseif how == "off" then
        on.number:SetAlpha(0)
    elseif unit then
        on.number:SetAlpha(UnitHealthPercent(unit, true, notFullCurve()))
    else
        on.number:SetAlpha(percent < 100 and 1 or 0)
    end
end

-- One narrow bar with a click: a pet below its owner, the target's target.
function ns.unitLine(name, unit, parent, width, height, key)
    local click = CreateFrame("Button", name, parent, "SecureUnitButtonTemplate")
    click:SetSize(width, height)
    ns.clickable(click, unit:find("pet$") ~= nil)
    click:SetAttribute("unit", unit)
    click:SetAttribute("*type1", "target")
    click:SetAttribute("*type2", "togglemenu")
    local bar = ns.bar(click, width, height, key)
    bar:SetAllPoints()
    bar.fill:SetMinMaxValues(0, 100)
    local top = CreateFrame("Frame", nil, bar.fill) -- above the colour of the bar
    top:SetAllPoints()
    bar.name = ns.text(top, 14, "text", "OUTLINE")
    bar.name:SetPoint("LEFT", 6, 0)
    bar.name:SetWidth(width - 12)
    bar.name:SetJustifyH("LEFT")
    bar.name:SetShown(unit ~= "pet")
    bar.number = ns.text(top, 16, "text", "OUTLINE")
    bar.number:SetPoint("RIGHT", -12, 0)
    bar.number:SetShown(unit == "pet")
    ns.hover(click, bar)
    ns.unitTip(click)
    function bar.draw()
        if not UnitExists(unit) then
            return
        end
        if unit ~= "pet" then
            ns.nameUnit(bar.name, unit)
        end
        if unit == "pet" then -- as its owner: blue would be read as mana
            ns.classColor(bar.fill, "player")
        else
            ns.unitColor(bar.fill, unit)
        end
        local health = UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)
        bar.fill:SetValue(health)
        ns.healthText(bar, key, unit, health)
        if unit == "pet" and not bar.pointed and ns.saved[key .. "Health"] == "hurt" and not ns.inFight() then
            bar.number:SetAlpha(0)
        end
    end
    local function point(on)
        bar.pointed = on
        bar.draw()
    end
    click:HookScript("OnEnter", function() point(true) end)
    click:HookScript("OnLeave", function() point(false) end)
    function bar.long(wide)
        click:SetWidth(wide)
        bar.name:SetWidth(wide - 12)
    end
    bar.click, bar.unit = click, unit
    return bar
end

local function newBlock(group, row)
    local own = group.own
    local inner, outer = own and "RIGHT" or "LEFT", own and "LEFT" or "RIGHT"
    local out = own and -1 or 1
    local block = ns.unitBlock("SlideUI" .. group.key .. row, group.holder, own, group.key)
    local WIDTH, HEIGHT = ns.frameSize(group.key)
    local SAVE = HEIGHT - LESS
    block.click:SetPoint("TOP", 0, -(row - 1) * (HEIGHT + BELOW))
    local view, bar = block.view, block.bar
    block.trinket = ns.flatIcon(view, HEIGHT)
    block.trinket:SetPoint(inner, bar, outer, out * GAP, 0)
    block.trinket.art:SetTexture(C_Spell.GetSpellTexture(TRINKET))
    block.trinket.cooldown:SetReverse(false) -- dark while it is gone
    block.trinket:SetShown(not own)
    -- Crowd control takes the place of the icon while it lasts.
    block.control = ns.auras(view, HEIGHT, "RIGHT", {{filter = "HARMFUL|CROWD_CONTROL", count = 1}})
    block.control:SetPoint("TOPLEFT", block.icon)
    block.control:SetFrameLevel(block.icon:GetFrameLevel() + 6)
    if not own then
        -- Disarms, below real crowd control.
        block.disarm = ns.auras(view, HEIGHT, "RIGHT", {{filter = "HARMFUL|!CROWD_CONTROL", count = 1, spells = ns.spells("control")}})
        block.disarm:SetPoint("TOPLEFT", block.icon)
        block.disarm:SetFrameLevel(block.icon:GetFrameLevel() + 4)
    end
    if own then
        -- In Forever the game marks none of them, and for a mate far away it may take every buff for one.
        block.saves = ns.auras(view, SAVE, "RIGHT", ns.forever and {{filter = "HELPFUL", count = 2, spells = ns.spells("friends"), lit = true}} or {{filter = "HELPFUL|BIG_DEFENSIVE", count = 2, lit = true}, {filter = "HELPFUL|EXTERNAL_DEFENSIVE|!BIG_DEFENSIVE", count = 2, lit = true},
            {filter = "HELPFUL|!BIG_DEFENSIVE|!EXTERNAL_DEFENSIVE", count = 1, spells = ns.spells("friends"), lit = true}}, "TOP")
        block.saves:SetPoint("TOPLEFT", block.icon, "TOPRIGHT", WIDE, -(HEIGHT - SAVE) / 2)
        block.saveSamples = {}
        for i = 1, 2 do
            block.saveSamples[i] = ns.flatIcon(view, SAVE)
            block.saveSamples[i]:SetPoint("LEFT", block.icon, "RIGHT", WIDE + (i - 1) * (SAVE + ns.LIT_GAP), 0)
            ns.runningGlow(block.saveSamples[i])
            block.saveSamples[i]:Hide()
        end
        block.sample = ns.flatIcon(view, HEIGHT)
        block.sample:SetPoint("CENTER", block.icon)
        block.sample:SetFrameLevel(block.icon:GetFrameLevel() + 6)
        block.sample.count = ns.text(block.sample, HEIGHT * 0.45, "text", "OUTLINE")
        block.sample.count:SetPoint("CENTER")
        block.sample:Hide()
        -- For healers: their own healing on this mate, and on the other side what they can take off.
        block.tend = ns.auras(view, TEND, "RIGHT", {{filter = "HELPFUL|PLAYER", count = 5, spells = ns.spells("hots")}}, "BOTTOM")
        block.tend:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -5)
        block.free = ns.auras(view, TEND, "LEFT", {{filter = "HARMFUL|!CROWD_CONTROL|RAID_PLAYER_DISPELLABLE", count = 2, edge = "us"}}, "BOTTOM")
        block.free:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -5)
        if not ns.forever then -- where the trinket is in arenas
            block.boss = ns.bossDebuffs(view, HEIGHT, "LEFT")
            block.boss:SetPoint("TOPRIGHT", block.trinket)
            block.boss.hidden:SetPoint("RIGHT", block.trinket, "LEFT", -GAP, 0)
        end
        if ns.forever then
            block.aggro = ns.attackedLine(bar, block.shield:GetFrameLevel() + 1)
        end
        block.tendSamples = {}
        for i = 1, 3 do
            local icon = ns.flatIcon(view, TEND)
            icon:SetPoint(i < 3 and "TOPLEFT" or "TOPRIGHT", bar, i < 3 and "BOTTOMLEFT" or "BOTTOMRIGHT", i < 3 and (i - 1) * (TEND + 5) or 0, -5)
            if i == 3 then
                ns.outline(icon, "us", 0):Show()
            end
            icon:Hide()
            block.tendSamples[i] = icon
        end
        -- The enemies that have this mate as their target, as their numbers or as the icons of their specs.
        block.attackers = {}
        for i = 1, 3 do
            local tab = ns.box(CreateFrame("Frame", nil, view), "dark")
            tab:SetSize(24, 20)
            tab:SetPoint("CENTER", bar, "TOPRIGHT", -20 - (3 - i) * 28, 0)
            tab:SetFrameLevel(view:GetFrameLevel() + 12)
            local number = ns.text(tab, 16, "text")
            number:SetPoint("CENTER")
            number:SetText(i)
            tab:SetAlpha(0)
            tab.icon = ns.flatIcon(view, 26)
            tab.icon:SetPoint("CENTER", tab)
            tab.icon:SetFrameLevel(tab:GetFrameLevel())
            tab.icon.cooldown:Hide()
            tab.icon:SetAlpha(0)
            block.attackers[i] = tab
        end
    else
        block.cast = ns.castBar(view, HEIGHT + GAP + WIDTH, ns.CAST, group.key)
        block.cast:SetPoint("TOPLEFT", block.icon, "BOTTOMLEFT", 0, -3)
        -- Protections, burst and Precognition, outside of the trinket.
        block.buffs = ns.auras(view, HEIGHT, "RIGHT", {{filter = "HELPFUL|BIG_DEFENSIVE", count = 1, lit = true}, {filter = "HELPFUL|EXTERNAL_DEFENSIVE|!BIG_DEFENSIVE", count = 1, lit = true},
            {filter = "HELPFUL|IMPORTANT|!BIG_DEFENSIVE|!EXTERNAL_DEFENSIVE", count = 2, lit = true}}, "TOP")
        block.buffs:SetPoint("TOPLEFT", block.trinket, "TOPRIGHT", WIDE, 0)
        block.lock = ns.lockIcon(block.icon, HEIGHT)
        block.immune = ns.immuneSign(block.icon, HEIGHT)
        block.sure = ns.precognition(block.icon, HEIGHT)
        block.returns = {}
        for i = 1, DR_ICONS do
            block.returns[i] = newReturn(view, HEIGHT)
            block.returns[i]:SetPoint("RIGHT", block.icon, "LEFT", -WIDE - (i - 1) * (HEIGHT + GAP), 0)
        end
    end
    return block
end

local function drawHealth(block)
    local unit = block.unit
    local dead = readable(UnitIsDeadOrGhost(unit)) == true
    local health = UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)
    block.bar.fill:SetValue(health)
    if dead then
        block.number:SetAlpha(0)
        block.exact:Hide()
    else
        ns.healthText(block, block.key, unit, health)
    end
    block.dead:SetShown(dead)
    block.low:SetAlpha(block.own and ns.db.partyLow and not dead and ns.lowAlpha(unit, ns.db.lowPercent) or 0)
    ns.drawShield(block, unit)
    if block.own then
        block.heal:SetMinMaxValues(0, block.prediction:GetMissingHealth())
        block.heal:SetValue((block.prediction:GetIncomingHeals()))
    end
    block.eaten:SetMinMaxValues(0, block.prediction:GetCurrentHealth())
    block.eaten:SetValue((block.prediction:GetHealAbsorbs()))
end

ns.drawHealth = drawHealth

-- Whatever this one spends, in its colour.
local function drawPower(block)
    local kind, token = UnitPowerType(block.unit)
    block.mana:SetStatusBarColor(ns.powerColor(readable(token), readable((select(2, UnitClass(block.unit))))))
    block.mana:SetValue(UnitPowerPercent(block.unit, kind, false, CurveConstants.ScaleTo100))
    block.setPower(ns.powerAlpha(block.unit, kind)) -- without it the health takes the room
end
ns.drawPower = drawPower

local function drawMana(block)
    if ns.forever then
        drawPower(block)
    elseif block.isHealer then
        block.mana:SetValue(UnitPowerPercent(block.unit, Enum.PowerType.Mana, false, CurveConstants.ScaleTo100))
        block.setPower(ns.powerAlpha(block.unit, Enum.PowerType.Mana))
    end
end

local function drawTarget(block)
    local same = ns.sameUnit(block.unit, "target")
    local is = not same and C_Secrets.CanCompareUnitTokens(block.unit, "target") and UnitIsUnit(block.unit, "target")
    for _, line in ipairs(block.targets) do
        if same then
            line:SetAlpha(1)
        else
            alphaFrom(line, is, 1, 0)
        end
    end
    ns.drawFocus(block.focus, block.unit)
end
ns.drawTarget = drawTarget

-- A healer behind a mate is no news, so only the others count.
local function drawAttackers(block)
    local way = ns.saved.partyAttackers
    local on = way ~= "none" and inArena()
    local enemies = on and ns.enemies() or {}
    for i, tab in ipairs(block.attackers) do
        local enemy = enemies[i]
        tab:SetAlpha(0)
        tab.icon:SetAlpha(0)
        if enemy and not enemy.healer and not unseen[enemy.unit] and UnitExists(enemy.unit) then
            if way == "icons" then
                ns.specIcon(tab.icon, enemy.unit, tonumber(enemy.unit:match("%d+")))
            end
            ns.showIfTargets(way == "icons" and tab.icon or tab, enemy.unit, block.unit)
        end
    end
end

local function healing()
    if ns.forever then
        return true -- everybody has only one spec, and many can heal or dispel a little
    end
    local spec = C_SpecializationInfo.GetSpecialization()
    return spec and select(5, C_SpecializationInfo.GetSpecializationInfo(spec)) == "HEALER" or false
end

local function drawTrinket(block)
    if ns.forever then
        return
    end
    local duration = C_PvP.GetArenaCrowdControlDuration(block.unit)
    local spell = C_PvP.GetArenaCrowdControlInfo(block.unit) -- returns nothing at all outside arenas
    if duration and type(spell) ~= "nil" then
        block.trinket.cooldown:SetCooldownFromDurationObject(duration)
    end
end

local function drawReturns(block)
    ns.drawReturns(block.returns, returns[block.index] or {})
end

-- Who is too far away gets fainter: a mate for your heals, an enemy for the spell your class reaches them with. By alpha: the click
-- on the pet hangs on it, which makes it untouchable in fights. Before the gates open nobody is: nobody can be reached yet.
local FAR = 0.6
local function drawView(block)
    local unit, there = block.unit, UnitExists(block.unit)
    if inArena() and readable(C_PvP.GetActiveMatchState()) ~= Enum.PvPMatchState.Engaged then
        block.view:SetAlpha((there or block.known) and 1 or 0)
        return
    end
    if not there or unseen[unit] then
        block.view:SetAlpha((there or block.known) and 0.5 or 0)
        return
    end
    if block.own and not ns.sameUnit(unit, "player") then
        local near, asked = UnitInRange(unit) -- both secret, and only the first can go into an alpha
        if issecretvalue(asked) or asked then
            alphaFrom(block.view, near, 1, FAR)
            return
        end
    elseif not block.own and block.key == "enemies" then
        block.view:SetAlpha(ns.reaches(unit) == false and FAR or 1)
        return
    end
    block.view:SetAlpha(1)
end

-- How many enemies there must be. In a skirmish the game names no specs before the gates open, but at the levers it counts both
-- teams, and the queue knows the size of a team.
local levers
local function enemyCount()
    if not inArena() then
        return 0
    end
    local _, both = ns.topLine("^%s*(%d+)%s*/%s*(%d+)")
    levers = both and math.ceil(both / 2) or levers
    local size = levers or 0
    for i = 1, levers and 0 or GetMaxBattlefieldID() do
        local status, _, team = GetBattlefieldStatus(i)
        size = status == "active" and math.max(size, readable(team) or 0) or size
    end
    return math.min(3, math.max(size, GetNumArenaOpponentSpecs()))
end

local function drawUnit(block)
    local unit, index = block.unit, block.index
    local there = UnitExists(unit)
    local info = index and GetNumArenaOpponentSpecs() >= index and UnitFrameUtil.GetArenaOpponentSpecDisplayInfo(index)
    local seen = block.seen == unit
    block.known = info or seen or index and index <= enemyCount()
    drawView(block)
    if there or info or not seen then
        ns.specIcon(block.icon, unit, index)
    end
    block.setHealer(block.isHealer)
    block.mana:SetShown(block.isHealer or ns.forever)
    if not (block.isHealer or ns.forever) then
        block.setPower(0)
    end
    block.mark:Draw(there and unit or nil)
    if not there then
        -- Whoever vanishes keeps the last health seen.
        if block.known and not seen then
            block.name:SetText(info and "" or "Not seen yet") -- a spec icon says it all
            if info then
                block.bar.fill:SetStatusBarColor(ns.shade(info.barColorR, info.barColorG, info.barColorB))
            else
                block.bar.fill:SetStatusBarColor(0.45, 0.45, 0.45)
                block.icon.art:SetTexture(134400) -- the question mark
                block.icon.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                block.icon:Show()
            end
            block.bar.fill:SetValue(100)
            block.number:SetAlpha(0)
            block.dead:Hide()
            block.shield:SetValue(0)
            block.eaten:SetValue(0)
            block.over:SetAlpha(0)
        end
        return
    end
    block.seen = unit
    if block.level then
        block.level:Draw(unit)
        block.aggro:Draw(unit)
    end
    ns.nameUnit(block.name, unit)
    ns.classColor(block.bar.fill, unit)
    drawHealth(block)
    drawMana(block)
    drawTarget(block)
    drawTrinket(block)
end

-- Blizzard's own arena frames get the diminishing returns, hidden or not. They are copied when one starts.
local function drawIndex(index)
    for _, block in ipairs(groups.enemies and groups.enemies.blocks or {}) do
        if block.index == index and not groups.enemies.sample then
            drawReturns(block)
        end
    end
end

local function startReturn(index, source, seconds)
    if source.isEditModePreview or not inArena() then
        return
    end
    local running, entry = returns[index], nil
    for _, other in ipairs(running) do
        if other.source == source then
            entry = other
        end
    end
    if not entry then
        entry = {source = source}
        running[#running + 1] = entry
    end
    entry.kind = source:GetCategory() -- secret
    entry.immune = source.ImmunityIndicator:IsShown()
    entry.start, entry.seconds = GetTime(), readable(seconds) or DR_SECONDS
    drawIndex(index)
end

local function endReturns()
    for index, running in ipairs(returns) do
        for i = #running, 1, -1 do
            if GetTime() >= running[i].start + running[i].seconds then
                table.remove(running, i)
                drawIndex(index)
            end
        end
    end
end

function ns.returnsOf(unit)
    return returns[tonumber(unit and unit:match("^arena(%d)"))] or {}
end

local ears = CreateFrame("Frame", nil, UIParent) -- shown but invisible: a hidden tray hears nothing
ears:SetAlpha(0)
local watched = {}
local function watchReturns()
    for index = 1, 3 do
        local member = _G["CompactArenaFrameMember" .. index]
        local tray = member and member.SpellDiminishStatusTray
        if tray and not sArena and tray:GetParent() ~= ears and not InCombatLockdown() then
            tray:SetParent(ears)
        end
        if tray and not watched[tray] then
            watched[tray] = true
            local function look()
                for _, source in ipairs({tray:GetChildren()}) do
                    if source.Icon and source.Cooldown and source.ImmunityIndicator and not watched[source] then
                        watched[source] = true
                        hooksecurefunc(source.Cooldown, "SetCooldown", function(_, _, seconds) startReturn(index, source, seconds) end)
                        hooksecurefunc(source.ImmunityIndicator, "SetShown", function(_, immune)
                            for _, entry in ipairs(returns[index]) do
                                if entry.source == source then
                                    entry.immune = immune
                                    drawIndex(index)
                                end
                            end
                        end)
                    end
                end
            end
            hooksecurefunc(tray, "CreateTrayItemForCategory", look)
            look()
        end
    end
end

-- While testing, the target of the open world stands in for an enemy.
local function wanted(group)
    if ns.forever then
        return IsInGroup() and not IsInRaid()
    end
    return inArena() or group.own and ns.saved.partyOutside and IsInGroup() and not IsInRaid() or not group.own and ns.testing() and not IsInInstance()
end

local SAMPLES = {
    party = {
        {class = "HUNTER", spec = 253, name = "Tessa", health = 74, heal = 0.4, shield = 0.5, saves = {186265, 53480}},
        {class = "SHAMAN", spec = 264, name = "Morrak", health = 100, healer = true, mana = 82, control = 118, count = 4},
        {class = "DEATHKNIGHT", spec = 251, name = "Dredge", health = 28, low = true, eaten = 0.3, attacked = true, control = 408, count = 2},
    },
    group = {
        {class = "WARRIOR", spec = 73, name = "Grodan", health = 74, heal = 0.4, saves = {871, 1022}},
        {class = "SHAMAN", spec = 264, name = "Morrak", health = 100, healer = true, mana = 82},
        {class = "MAGE", spec = 64, name = "Thessa", health = 28, low = true, eaten = 0.3},
        {class = "DEATHKNIGHT", spec = 251, name = "Dredge", health = 92, shield = 0.5},
    },
    enemies = {
        {class = "PRIEST", spec = 257, name = "Selwyn", health = 92, healer = true, mana = 72, focus = true, returns = {{"Incapacitate", false}, {"Stun", true}}},
        {class = "PALADIN", spec = 70, name = "Grodan", health = 16, target = true, returns = {{"Stun", false}}},
        {class = "DRUID", spec = 102, name = "Thessa", health = 100, cast = 33786},
    },
}

if ns.forever then
    SAMPLES.party = {
        {class = "WARRIOR", name = "Dredge", health = 74, heal = 0.4, saves = {871, 1022}, mana = 45},
        {class = "PRIEST", name = "Selwyn", health = 100, healer = true, mana = 82, control = 118, count = 4},
        {class = "HUNTER", name = "Tessa", health = 28, low = true, eaten = 0.3, mana = 60},
        {class = "MAGE", name = "Morrak", health = 92, shield = 0.5, mana = 35},
    }
end

-- [class] = two of its own heals and something it could dispel, for the preview.
local TENDED = {DRUID = {774, 33763, 589}, PRIEST = {194384, 139, 980}, PALADIN = {156322, 53563, 589}, SHAMAN = {61295, 974, 980},
    MONK = {119611, 124682, 589}, EVOKER = {366155, 364343, 589}}
ns.TENDED = ns.TENDED or TENDED
TENDED = ns.TENDED
local function sampleOrder(key)
    local list = {unpack(SAMPLES[key])}
    if key == "enemies" then
        return ns.withHealerAt(list)
    end
    local places, tank = {}, SAMPLES.group[1]
    for i, data in ipairs(list) do
        places[data] = i + 10 * ns.placeOf(data == SAMPLES.party[1] and not ns.forever and "me" or data.healer and "healer" or data == tank and "tank" or "damage")
    end
    table.sort(list, function(a, b) return places[a] < places[b] end)
    return list
end

local function drawSample(group)
    local tended = group.own and healing() and TENDED[ns.class]
    local outside = group.own and not ns.forever and ns.editPlace() ~= "arena"
    local samples = sampleOrder(outside and "group" or group.key)
    local foes = group.own and not ns.forever and not outside and sampleOrder("enemies")
    for row, block in ipairs(group.blocks) do
        local data = samples[row]
        block.click:SetShown(data ~= nil)
        data = data or samples[1]
        block.unit, block.index, block.isHealer = nil, nil, data.healer == true
        block.isYou = not ns.forever and data == SAMPLES.party[1]
        block.view:Show()
        block.view:SetAlpha(1)
        block.icon:Show()
        ns.noSpec(block.icon)
        ns.sampleIcon(block.icon.art, data.class, data.spec)
        block.bar.fill:SetStatusBarColor(ns.classShade(data.class))
        block.bar.fill:SetValue(data.health)
        block.name:SetText(data.name)
        ns.healthText(block, group.key, nil, data.health)
        block.dead:Hide()
        block.shield:SetMinMaxValues(0, 1)
        block.shield:SetValue(data.shield or 0)
        block.heal:SetMinMaxValues(0, 1)
        block.heal:SetValue(data.heal or 0)
        block.eaten:SetMinMaxValues(0, 1)
        block.eaten:SetValue(data.eaten or 0)
        block.focus:SetAlpha(data.focus and 1 or 0)
        block.mark:Draw(nil)
        if block.level then
            block.level:Sample("24")
            block.aggro:SetShown(row == 1 and ns.saved.partyThreat)
        end
        block.setHealer(block.isHealer)
        block.mana:SetShown(block.isHealer or ns.forever)
        block.setPower((block.isHealer or ns.forever) and 1 or 0)
        block.mana:SetStatusBarColor(ns.powerColor("MANA", data.class))
        block.mana:SetValue(data.mana or 0)
        block.low:SetAlpha(data.low and ns.db.partyLow and 1 or 0)
        for _, line in ipairs(block.targets) do
            line:SetAlpha(data.target and 1 or 0)
        end
        block.trinket.cooldown:Clear()
        block.trinket:SetShown(not ns.forever and not outside)
        block.control:Watch(nil)
        if group.own then
            if block.boss then
                block.boss:Watch(nil)
            end
            block.saves:Watch(nil)
            block.tend:Watch(nil)
            block.free:Watch(nil)
            for i, icon in ipairs(block.tendSamples) do
                icon:SetShown(tended ~= nil and tended ~= false and not block.isYou) -- your pet stands below you
                icon.art:SetTexture(tended and C_Spell.GetSpellTexture(tended[i]) or nil)
            end
            for i, tab in ipairs(block.attackers) do
                local foe, way = foes and foes[i], ns.saved.partyAttackers
                local on = data.attacked and foe and not foe.healer
                tab:SetAlpha(on and way == "numbers" and 1 or 0)
                tab.icon:SetAlpha(on and way == "icons" and 1 or 0)
                if foe then
                    ns.noSpec(tab.icon)
                    tab.icon:Show()
                    ns.sampleIcon(tab.icon.art, foe.class, foe.spec)
                end
            end
            for i, icon in ipairs(block.saveSamples) do
                icon:SetShown(data.saves ~= nil and ns.saved.partySaves)
                icon.art:SetTexture(data.saves and C_Spell.GetSpellTexture(data.saves[i]))
            end
            block.sample:SetShown(data.control ~= nil)
            if data.control then
                block.sample.art:SetTexture(C_Spell.GetSpellTexture(data.control))
                block.sample.count:SetText(data.count)
            end
        else
            block.cast:SetUnit(nil)
            block.buffs:Watch(nil)
            block.disarm:Watch(nil)
            block.lock:Hide()
            block.sure:Hide()
            if data.cast then
                block.cast:Sample(C_Spell.GetSpellName(data.cast) or "", C_Spell.GetSpellTexture(data.cast), 0.55)
            end
            ns.sampleReturns(block.returns, data.returns)
        end
    end
end

-- The own pet hangs below the own row and is hidden with it. Outside arenas it is below your own frame.
local function placePet(group, sample)
    local line, home = group.pet, nil
    for _, block in ipairs(group.blocks) do
        if not sample and block.unit == "player" or sample and block.isYou then
            home = block
        end
    end
    if not home then
        if line.home ~= false then
            line.home, line.sample = false, nil
            line.control:Watch(nil)
            UnregisterUnitWatch(line.click)
            line.click:Hide()
        end
        return
    end
    if home ~= line.home then
        line.home = home
        line.click:SetParent(home.click)
        line.click:ClearAllPoints()
        line.click:SetPoint("TOPLEFT", home.bar, "BOTTOMLEFT", 0, -4)
    end
    if sample ~= line.sample then
        line.sample = sample
        line.control:Watch(not sample and "pet" or nil)
        if sample then
            UnregisterUnitWatch(line.click)
            line.click:Show()
            line.fill:SetStatusBarColor(ns.classShade(SAMPLES.party[1].class))
            line.fill:SetValue(64)
            ns.healthText(line, "party", nil, 64)
        else
            RegisterUnitWatch(line.click)
        end
    end
    if not sample then
        line.draw()
    end
end

local function shows(name)
    return not (name == "saves" and not ns.saved.partySaves or name == "buffs" and not ns.saved.enemiesBuffs)
end

-- For someone the game can't see its aura lists show icons that aren't theirs, so they stay empty until that player is back.
local function watchAuras(block)
    block.away = block.unit ~= nil and readable(UnitIsVisible(block.unit)) == false
    local unit = not unseen[block.unit or ""] and not (block.own and block.away) and block.unit or nil
    for _, name in ipairs({"control", "saves", "buffs", "disarm"}) do
        if block[name] then
            block[name]:Watch(shows(name) and unit or nil)
        end
    end
    if block.own then
        if block.boss then
            block.boss:Watch(not inArena() and unit or nil)
        end
        local tend = healing()
        block.tend:Watch(tend and unit or nil)
        block.free:Watch(tend and unit or nil)
    end
end

-- Outside arenas the rows fill from below, in the same order: whoever plays with you alone is right above your own frame then.
local function stand(group, count)
    local free = group.own and count and not inArena() and #group.blocks - count or 0
    if free ~= group.free then
        group.free = free
        local _, height = ns.frameSize(group.key)
        for row, block in ipairs(group.blocks) do
            block.click:SetPoint("TOP", 0, -(row - 1 + free) * (height + BELOW))
        end
    end
end

-- Gives every row its unit. Buttons can't change in combat, so then it waits for the next time.
local function assign(group, again)
    local locked = InCombatLockdown()
    if group.own then
        group.holder:SetAlpha(locked and IsInRaid() and not wanted(group) and 0 or 1) -- became a raid in the middle of a fight
    end
    if locked then
        return
    end
    local sample = ns.isSample(group.own and "party" or "enemies") and ns.editPlace()
    if sample ~= group.sample then
        group.sample, again = sample, true
        for _, block in ipairs(group.blocks) do
            block.click:EnableMouse(not sample) -- so it can be dragged
        end
        if group.pet then
            group.pet.click:EnableMouse(not sample)
        end
    end
    group.fit()
    if sample then
        stand(group)
        if again then
            drawSample(group)
            if group.pet then
                group.pet.sample = nil
                placePet(group, true)
            end
        end
        return
    end
    local units = not wanted(group) and {} or not group.own and ns.enemies() or inArena() and ns.team() or ns.mates()
    stand(group, #units)
    for row, block in ipairs(group.blocks) do
        local entry = units[row]
        local unit, healer = entry and entry.unit, entry ~= nil and entry.healer == true
        if again or unit ~= block.unit or healer ~= block.isHealer then
            block.unit, block.isHealer, block.seen = unit, healer, nil
            block.index = unit and tonumber(unit:match("^arena(%d)"))
            block.click:SetAttribute("unit", unit)
            block.click:SetShown(unit ~= nil)
            watchAuras(block)
            if group.own then
                block.trinket:SetShown(inArena())
                block.sample:Hide()
                for _, list in ipairs({block.saveSamples, block.tendSamples}) do
                    for _, icon in ipairs(list) do
                        icon:Hide()
                    end
                end
            else
                block.cast:SetUnit(unit)
                block.lock:Draw(unit)
                drawReturns(block)
            end
            if unit then
                block.trinket.cooldown:Clear()
                C_PvP.RequestCrowdControlSpell(unit)
                drawUnit(block)
            end
        end
    end
    if group.pet then
        placePet(group, false)
    end
end

local attic = CreateFrame("Frame")
attic:Hide()
local homes = {} -- [frame of the game] = its parent before

-- What these frames replace. The game's own move to a hidden parent in arenas and back afterwards: parts of them, like the
-- trinket and the target line, ignore the alpha. sArena only turns invisible, as the diminishing returns run through it.
local function store(frames, arena)
    if InCombatLockdown() then
        return
    end
    for _, frame in ipairs(frames) do
        if frame and arena and frame:GetParent() ~= attic then
            homes[frame] = frame:GetParent()
            frame:SetParent(attic)
        elseif frame and not arena and homes[frame] then
            frame:SetParent(homes[frame])
            homes[frame] = nil
        end
    end
end

-- The game's panel for marks and countdowns lies at the edge of the screen, folded away. Beside our frames it is only hinted at, so
-- one still finds it, and comes with the mouse. The numbers of the groups come out right there.
local HINT, fading = 0.3, false
function ns.fadeTab()
    if fading or not CompactRaidFrameManager then
        return
    end
    fading = true
    ns.every(0.1, function()
        local tab, party, raid = CompactRaidFrameManager, groups.party, ns.frameGroups.raid
        local ours = party and wanted(party) or raid and raid.live
        local alpha = ours and tab.collapsed and not tab:IsMouseOver() and (raid and raid.margin and raid.margin.there and 0 or HINT) or 1
        if math.abs(tab:GetAlpha() - alpha) > 0.01 then
            tab:SetAlpha(alpha)
        end
    end)
end

local function hideOld(group)
    local arena = inArena()
    if not group.own then
        for _, frame in ipairs({sArena or false, CompactArenaFrame or false}) do
            if frame and (arena or group.faded) then
                frame:SetAlpha(arena and 0 or 1)
            end
        end
        group.faded = arena
        for i = 1, arena and 3 or 0 do
            for _, name in ipairs({"sArenaEnemyFrame", "CompactArenaFrameMember"}) do
                local old = _G[name .. i]
                if old and not InCombatLockdown() and old:IsMouseEnabled() then
                    old:EnableMouse(false)
                end
            end
        end
        if not sArena then
            store({CompactArenaFrame or false}, arena)
        end
    else
        store({CompactPartyFrame or false, PartyFrame or false}, wanted(group))
        store({CompactRaidFrameManager or false}, arena or ns.forever and wanted(group)) -- marks and countdowns are in there
        store({CompactRaidFrameContainer or false}, arena)
    end
end

local UNIT_EVENTS = {
    UNIT_HEALTH = drawHealth, UNIT_MAXHEALTH = drawHealth, UNIT_ABSORB_AMOUNT_CHANGED = drawHealth,
    UNIT_HEAL_PREDICTION = drawHealth, UNIT_HEAL_ABSORB_AMOUNT_CHANGED = drawHealth,
    UNIT_POWER_FREQUENT = drawMana, UNIT_MAXPOWER = drawMana, UNIT_NAME_UPDATE = drawUnit, UNIT_CONNECTION = drawUnit,
}

if ns.forever then
    UNIT_EVENTS.UNIT_DISPLAYPOWER, UNIT_EVENTS.UNIT_LEVEL = drawMana, drawUnit
end

local function start(key, title, own)
    local anchor = ns.anchor(key, title, own and -450 or 450, 73, 221, 171)
    local beside
    if own then
        function anchor.home()
            if beside then
                return "CENTER", UIParent, "CENTER", beside - 450, 73
            end
        end
    end
    anchor.place()
    anchor.fit()
    local group = {key = key, own = own, anchor = anchor, blocks = {}}
    groups[key] = group
    if own then
        ns.fadeTab()
    end
    group.holder = CreateFrame("Frame", nil, group.anchor.body)
    group.holder:SetPoint("CENTER")
    group.holder:SetScale(PIXEL)
    anchor.grid = group.holder
    local WIDTH, HEIGHT = ns.frameSize(key)
    local fitted
    function group.fit()
        if InCombatLockdown() then
            return
        end
        local arena = inArena()
        if group.sample then
            arena = group.sample == "arena"
        end
        local rows = own and arena and TEAM or ROWS[key]
        local wide, high = HEIGHT + GAP + ns.saved[key .. "Long"], rows * HEIGHT + (rows - 1) * BELOW
        if fitted ~= wide .. " " .. rows then
            fitted = wide .. " " .. rows
            group.holder:SetSize(wide, high)
            anchor.fit(math.floor(wide * PIXEL + 0.5), math.floor(high * PIXEL + 0.5))
        end
        if own then
            local across, up = anchor:GetSize()
            local now = ns.metersBeside(UIParent:GetWidth() / 2 - 450 - across / 2, UIParent:GetHeight() / 2 + 73 - up / 2, up)
            if now ~= beside then
                beside = now
                anchor.place()
            end
        end
    end
    group.fit()
    for row = 1, ROWS[key] do
        group.blocks[row] = newBlock(group, row)
    end
    if own then
        ns.overBags(anchor, function() return group.blocks[1].unit ~= nil end)
    end
    if own and not ns.forever then
        group.pet = ns.unitLine("SlideUIPartyPet", "pet", group.blocks[1].click, WIDTH, PET, key)
        anchor.lines = {group.pet.click}
        -- Its crowd control stands below the icon of its owner.
        group.pet.control = ns.auras(group.pet.click, PET_CONTROL, "RIGHT", {{filter = "HARMFUL|CROWD_CONTROL", count = 1}})
        group.pet.control:SetPoint("TOPLEFT", group.pet.click, "TOPRIGHT", GAP, 0)
    end
    local function each(call)
        if group.sample then
            return
        end
        for _, block in ipairs(group.blocks) do
            if block.unit then
                call(block)
            end
        end
    end
    local events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "RAID_TARGET_UPDATE", "PLAYER_SPECIALIZATION_CHANGED", "ARENA_OPPONENT_UPDATE", "ARENA_COOLDOWNS_UPDATE", "PLAYER_REGEN_ENABLED",
            "ARENA_PREP_OPPONENT_SPECIALIZATIONS", "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "PLAYER_ENTERING_WORLD", "PVP_MATCH_STATE_CHANGED", "UNIT_PET"}) do
        events:RegisterEvent(event)
    end
    local function hear(_, event, unit, reason)
        unit = readable(unit)
        if unit == "pet" or event == "UNIT_PET" then
            if group.pet and not group.sample then
                group.pet.draw()
            end
        elseif UNIT_EVENTS[event] then
            each(function(block)
                if block.unit == unit then
                    UNIT_EVENTS[event](block)
                end
            end)
        elseif event == "PLAYER_TARGET_CHANGED" then
            each(function(block)
                if block.unit == "target" then
                    block.cast:SetUnit("target")
                    for _, name in ipairs({"control", "buffs", "disarm"}) do
                        block[name]:Again()
                    end
                    drawUnit(block)
                else
                    drawTarget(block)
                end
            end)
        elseif event == "PLAYER_FOCUS_CHANGED" then
            each(drawTarget)
        elseif event == "RAID_TARGET_UPDATE" then
            each(function(block) block.mark:Draw(UnitExists(block.unit) and block.unit or nil) end)
        elseif event == "ARENA_COOLDOWNS_UPDATE" then
            each(drawTrinket)
        else
            if event == "ARENA_OPPONENT_UPDATE" and unit then
                unseen[unit] = reason ~= "seen" or nil
            elseif event == "PLAYER_ENTERING_WORLD" or event == "ARENA_PREP_OPPONENT_SPECIALIZATIONS" then
                wipe(unseen)
                levers = event ~= "PLAYER_ENTERING_WORLD" and levers or nil
                for _, running in ipairs(returns) do
                    wipe(running)
                end
                assign(group, true)
            end
            if not own then
                watchReturns()
            end
            hideOld(group)
            assign(group)
            each(drawUnit)
            if not own or event == "PLAYER_SPECIALIZATION_CHANGED" or event == "GROUP_ROSTER_UPDATE" then
                each(watchAuras)
            end
        end
    end
    ns.unitEvents(UNIT_EVENTS, own and (ns.forever and {"party1", "party2", "party3", "party4"} or {"player", "party1", "party2", "party3", "party4", "pet"}) or {"arena1", "arena2", "arena3", "target"}, hear)
    events:SetScript("OnEvent", hear)
    ns.every(TICK, function()
        hideOld(group)
        assign(group)
        if not own then
            local count = enemyCount()
            if count ~= group.count then
                group.count = count
                each(drawUnit)
            end
            endReturns()
            ns.drawLockouts()
        end
        each(drawTarget)
        each(drawView)
        if not own then
            each(function(block)
                block.sure:Draw(block.unit)
                block.immune:Hold(ns.saved.enemiesImmune and ns.untouchable(block.unit))
            end)
        end
        if not InCombatLockdown() then
            each(drawMana) -- between two rounds it is filled up without an event
        end
        if own then
            each(function(block)
                if (readable(UnitIsVisible(block.unit)) == false) ~= block.away then
                    watchAuras(block)
                end
            end)
        end
        if own and ns.forever then
            each(function(block) block.aggro:Draw(block.unit) end)
        elseif own then
            each(drawAttackers)
        end
    end)
    group.update = function()
        group.fit()
        for _, block in ipairs(group.blocks) do
            block.fit()
            if not own then
                block.cast:Fit(ns.CAST, HEIGHT + GAP + ns.saved.enemiesLong)
            end
        end
        if group.pet and not InCombatLockdown() then
            group.pet.click:SetWidth(ns.saved.partyLong)
        end
        assign(group, true)
    end
    if not own then
        ns.setCVar("enemies", "spellDiminishPVPEnemiesEnabled", "1")
        ns.setCVar("enemies", "pvpFramesDisplayClassColor", "1") -- the color before the gates open comes from there, red without it
        watchReturns()
        ns.onImmune(function(is, texture)
            each(function(block)
                if ns.saved.enemiesImmune and is(block.unit) then
                    block.immune:Flash(texture)
                end
            end)
        end)
    end
    assign(group, true)
end

function ns.updateFrames()
    for _, group in pairs(groups) do
        xpcall(group.update, geterrorhandler())
    end
end

function ns.drawLockouts()
    for _, block in ipairs(groups.enemies and not groups.enemies.sample and groups.enemies.blocks or {}) do
        block.lock:Draw(block.unit)
    end
end

ns.HEALTH = {"Health text", "Hurt: hidden at full health.",
    {{"off", "Off"}, {"hurt", "Hurt"}, {"percent", "86%"}, {"number", "412K"}, {"both", "Both"}}}

ns.KICK = {"Your interrupt", "Beside a cast you can stop, once it is ready and in range."}

-- The settings of party and arena frames.
function ns.framePage(key)
    return function(on)
        local kit = ns.kit
        if key == "party" and not ns.forever then
            kit.toggle(on, "partyOutside", "Also outside arenas", "In dungeons and in the open world. Off: the game's own frames there.")
        end
        kit.slider(on, key .. "Long", "Width", 180, 400, 10, kit.pixels)
        kit.slider(on, key .. "High", "Height", 40, 72, 2, kit.pixels, "Changes after you reload the interface.")
        local shows = {{key .. "Name", "names", "Names"}}
        if key == "party" then
            tAppendAll(shows, {{"partyLow", "health", "Blink when low", (ns.forever and "" or "Yours blinks too. ") .. "The limit is set under Alerts and cooldowns > Health."},
                {"partySaves", "guard", "Defensives", "Lit icons beside a team mate, such as Divine Shield."}})
            if ns.forever then
                shows[#shows + 1] = {"partyThreat", "crowd", "Aggro", "A glowing line around who is being attacked. Also in raids."}
            end
        else
            tAppendAll(shows, {{"enemiesImmune", "guard", "Immune", "A crossed out shield on their icon."},
                {"enemiesBuffs", "running", "Cooldowns", "Lit icons beside an enemy: defensives, burst and immunities."}, {"enemiesKick", "castbar", unpack(ns.KICK)}})
        end
        kit.heading(on, "What it shows")
        kit.tiles(on, shows)
        kit.choice(on, key .. "Health", unpack(ns.HEALTH))
        if key == "party" then
            if not ns.forever then
                local function drawn(way)
                    return function(frame)
                        local bar = ns.block(frame, "calm")
                        bar:SetSize(96, 22)
                        bar:SetPoint("CENTER", 0, -6)
                        for i, foe in ipairs({{"PALADIN", 70}, {"DRUID", 102}}) do
                            local x = -40 + i * 28
                            if way == "icons" then
                                local icon = ns.flatIcon(frame, 24)
                                icon:SetPoint("CENTER", bar, "TOPRIGHT", x - 28, 0)
                                icon.cooldown:Hide()
                                ns.sampleIcon(icon.art, foe[1], foe[2])
                            elseif way == "numbers" then
                                local box = ns.box(CreateFrame("Frame", nil, frame), "dark")
                                box:SetSize(22, 18)
                                box:SetPoint("CENTER", bar, "TOPRIGHT", x - 28, 0)
                                local number = ns.text(box, 14)
                                number:SetPoint("CENTER")
                                number:SetText(i + 1)
                            end
                        end
                    end
                end
                kit.pictures(on, "partyAttackers", "Who attacks a team mate", "On their frame in arenas. Healers are left out.",
                    {{"none", "Off", drawn("none")}, {"numbers", "Numbers", drawn("numbers")}, {"icons", "Spec icons", drawn("icons")}}, 40)
            end
            if ns.forever then
                ns.orderPage(on)
            else
                kit.elsewhere(on, "Order of your team", "Set under PvP > Targeting, together with the enemies.", "sorting")
            end
            kit.elsewhere(on, "Which defensives", "The same ones as under Defensives on me.", "guard")
            kit.spells(on, "hots", "Which heals", "Your own heals below each frame, in raids too.")
        else
            kit.elsewhere(on, "Order of the enemies", "Set under PvP > Targeting, together with your team.", "sorting")
            local function drawn(way)
                return function(frame)
                    local before = ns.db.enemiesReturns
                    ns.db.enemiesReturns = way
                    for i, kind in ipairs({"Stun", "Incapacitate", "Root"}) do
                        local icon = ns.flatIcon(frame, 36)
                        icon:SetPoint("CENTER", (i - 2) * 42, 0)
                        icon.cooldown:Hide()
                        icon.art:SetTexture(ns.returnTexture(kind))
                    end
                    ns.db.enemiesReturns = before
                end
            end
            kit.pictures(on, "enemiesReturns", "DR icons", "Your own stun, trap and root, or the same on every class.",
                {{"own", "Your class", drawn("own")}, {"same", "Always the same", drawn("same")}})
            kit.spells(on, "kicks", "Which interrupts", "Yours, to show on an enemy whether one hit.")
        end
    end
end

ns.module({key = "enemies", name = "Arena frames", text = "The enemies in arenas: health, trinket, casts and diminishing returns.", default = false,
    start = function() start("enemies", "Arena frames", false) ns.watchKicks() end, page = ns.framePage("enemies")})
ns.module({key = "party", name = "Party frames", text = ns.forever and "Frames of your group, outside and in dungeons. Not in raids." or "Your group, in arenas, dungeons and outside: health, crowd control and, in arenas, trinkets.", default = false,
    start = function() start("party", "Party frames", true) end, page = ns.framePage("party")})
