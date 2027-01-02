-- The look: flat dark blocks with a grey rim. In fights a light blue for your side, orange for the enemy, gold for what needs a
-- hand. In windows the blue of the sign (brand/README.md) for buttons and for what is on or chosen.
local _, ns = ...

-- Everything that is done again and again goes through here, so /slide cpu parts can say what each costs. By the line that asked.
ns.repeating = {}
function ns.every(seconds, call, times)
    local ticker = C_Timer.NewTicker(seconds, call, times)
    local where = debugstack(2, 1, 0):match("([%w_]+%.lua[^%d]*%d+)")
    if where then
        ns.repeating[where:gsub("%.lua[^%d]*", ":")] = {call = call, seconds = seconds, ticker = ticker}
    end
    return ticker
end
-- WoW Forever runs the same interface with classic classes: Forever.lua has what differs.
ns.forever = WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
local FOLDER = "Interface\\AddOns\\SlideUI\\"
ns.NAME, ns.ICON = "Slide UI", FOLDER .. "icon"

ns.COLORS = {
    panel = {0.055, 0.06, 0.074}, raised = {0.105, 0.114, 0.135}, edge = {0.19, 0.205, 0.235}, track = {0.2, 0.216, 0.25},
    text = {0.925, 0.933, 0.949}, soft = {0.64, 0.663, 0.71}, dark = {0.078, 0.086, 0.102},
    calm = {0.45, 0.47, 0.51}, us = {0.435, 0.694, 1}, them = {1, 0.627, 0.302}, gold = {1, 0.812, 0.2},
    hostile = {0.86, 0.2, 0.18}, -- creatures that attack; much darker than the yellow of peaceful ones
    -- Only for windows: in fights the blue would be too close to grey and purple with some colour blindness (tools/colors.py).
    blue = {0.184, 0.42, 1}, lightblue = {0.498, 0.651, 1}, paleblue = {0.663, 0.769, 1}, deepblue = {0.078, 0.161, 0.42},
}

-- What you may choose yourself: the look of a few things that say something, the font and the surface of bars. Colours change at
-- once, font and surface after a reload. A set only sets the colours that have to be told apart.
ns.FONT = STANDARD_TEXT_FONT
ns.BAR = "Interface\\Buttons\\WHITE8X8"
ns.ROUND = FOLDER .. "round"
ns.FONTS = {manrope = FOLDER .. "Manrope.ttf", narrow = "Fonts\\ARIALN.TTF"}
ns.BARS = {soft = FOLDER .. "bar_soft.tga"}
-- Told apart with every kind of colour blindness they are made for (measured with a simulation, tools/colors.py).
ns.COLOR_SETS = {
    standard = {target = {0.925, 0.933, 0.949}, low = {1, 0.812, 0.2}, cast = {1, 0.627, 0.302}, fixed = {0.9, 0.13, 0.2}, attack = {1, 0.29, 0.29}},
    redgreen = {target = {1, 1, 1}, low = {1, 0.86, 0.1}, cast = {0.25, 0.62, 1}, fixed = {0.85, 0.25, 0.05}, attack = {1, 0.29, 0.29}},
    blueyellow = {target = {1, 1, 1}, low = {1, 0.32, 0.32}, cast = {0.1, 0.78, 0.72}, fixed = {0.72, 0.1, 0.5}, attack = {0.8, 0.25, 1}},
    strong = {target = {1, 1, 1}, low = {1, 0.95, 0}, cast = {1, 0.45, 0}, fixed = {0.72, 0.1, 1}, attack = {1, 0.29, 0.29}},
}
for role, color in pairs(ns.COLOR_SETS.standard) do
    ns.COLORS[role] = {unpack(color)}
end

local painted = {}
-- paint(): puts such a colour on, now and whenever it changes.
function ns.paint(paint)
    painted[#painted + 1] = paint
    paint()
end

function ns.applyColors()
    local set = ns.COLOR_SETS[ns.saved.colorSet] or ns.COLOR_SETS.standard
    for role, color in pairs(set) do
        color = ns.saved.colors[role] or color
        for i = 1, 3 do
            ns.COLORS[role][i] = color[i]
        end
    end
    for _, paint in ipairs(painted) do
        paint()
    end
end

function ns.tint(region, color, alpha)
    region:SetVertexColor(color[1], color[2], color[3], alpha or 1)
end

-- Screen pixels in units of the frame.
function ns.px(frame, count)
    local _, height = GetPhysicalScreenSize()
    return count * 768 / height / frame:GetEffectiveScale()
end

-- Windows and panels are all as see-through as each other: one setting for the lot. What opens on top of them stays nearly solid,
-- or two texts would lie over each other. Tooltips have a setting of their own.
local ON_TOP = 0.97
local glass, onTop = {}, {}
local function fitFill(fill)
    local alpha = ns.saved and ns.saved.glass or 1
    if onTop[fill] == "tooltip" then
        alpha = ns.saved and ns.saved.tooltipGlass or 1
    elseif onTop[fill] then
        alpha = math.max(alpha, ON_TOP)
    end
    fill:SetAlpha(alpha)
end

function ns.fitGlass()
    for _, fill in ipairs(glass) do
        fitFill(fill)
    end
end

function ns.glass(fill, top)
    glass[#glass + 1] = fill
    onTop[fill] = top
    fitFill(fill)
end

-- Square, with a rim of two pixels on the screen. The rim is four lines, so a faint fill has nothing behind it.
-- Without a colour it is a window, see above.
local boxes = {}
ns.boxes = boxes
function ns.box(frame, fill, edge, top)
    frame.fill = frame:CreateTexture(nil, "BACKGROUND")
    frame.fill:SetColorTexture(1, 1, 1)
    frame.fill:SetAllPoints()
    ns.tint(frame.fill, ns.COLORS[fill or "panel"])
    if not fill then
        ns.glass(frame.fill, top)
    end
    local lines, drawn = {}, nil
    for _, side in ipairs({"TOP", "BOTTOM", "LEFT", "RIGHT"}) do
        local flat = side == "TOP" or side == "BOTTOM"
        local line = frame:CreateTexture(nil, "BORDER")
        line:SetColorTexture(1, 1, 1)
        line:SetPoint(flat and side .. "LEFT" or "TOP" .. side)
        line:SetPoint(flat and side .. "RIGHT" or "BOTTOM" .. side)
        lines[side] = line
    end
    frame.edge = {SetVertexColor = function(_, ...)
        for _, line in pairs(lines) do
            line:SetVertexColor(...)
        end
    end}
    ns.tint(frame.edge, ns.COLORS[edge or "edge"])
    local function fit()
        local width = ns.px(frame, 2)
        if width ~= drawn then
            drawn = width
            lines.TOP:SetHeight(width)
            lines.BOTTOM:SetHeight(width)
            lines.LEFT:SetWidth(width)
            lines.RIGHT:SetWidth(width)
        end
    end
    fit()
    frame:HookScript("OnShow", fit)
    boxes[#boxes + 1] = fit
    return frame
end

-- The same behind a frame of the game, which gets no field of ours.
function ns.glassBehind(owner, top)
    local holder = CreateFrame("Frame", nil, owner)
    holder:SetAllPoints()
    holder:SetFrameLevel(math.max(owner:GetFrameLevel() - 1, 0)) -- never over its text
    return ns.box(holder, nil, nil, top)
end

-- What can be clicked gets a bright rim under the mouse, everywhere the same. rest(): its colour without the mouse, else grey.
function ns.answer(button, edge, rest)
    button:HookScript("OnEnter", function() ns.tint(edge or button.edge, ns.COLORS.text) end)
    button:HookScript("OnLeave", function() ns.tint(edge or button.edge, rest or ns.COLORS.edge) end)
    if edge or not button.fill then
        return
    end
    -- Pressed, it is lit at once and fades when let go.
    local press = button:CreateTexture(nil, "ARTWORK", nil, -8)
    press:SetAllPoints()
    press:SetColorTexture(1, 1, 1)
    press:SetAlpha(0)
    local group = press:CreateAnimationGroup()
    local fade = group:CreateAnimation("Alpha")
    fade:SetFromAlpha(0.16)
    fade:SetToAlpha(0)
    fade:SetDuration(0.25)
    button:HookScript("OnMouseDown", function()
        group:Stop()
        press:SetAlpha(0.16)
    end)
    button:HookScript("OnMouseUp", function()
        press:SetAlpha(0)
        group:Play()
    end)
end

-- A button that has nothing to do is faint and can't be clicked.
function ns.usable(button, on)
    button:SetEnabled(on)
    button:SetAlpha(on and 1 or 0.35)
    if not on then
        ns.tint(button.edge, ns.COLORS.edge) -- it doesn't hear the mouse leave any more
    end
end

-- A window of ours comes softly, and is there to be used from the first moment.
function ns.appear(window)
    local group = window:CreateAnimationGroup()
    local fade = group:CreateAnimation("Alpha")
    fade:SetFromAlpha(0)
    fade:SetToAlpha(1)
    fade:SetDuration(0.15)
    window:HookScript("OnShow", function()
        group:Stop()
        group:Play()
    end)
end

-- A number that wants something from you, on the corner of an icon: how many slots are free, how much there is to learn.
function ns.goldDot(parent, size)
    local mark = CreateFrame("Frame", nil, parent)
    mark:SetSize(size, size)
    mark:Hide()
    local rim, dot, inset = mark:CreateTexture(nil, "BACKGROUND"), mark:CreateTexture(nil, "ARTWORK"), size * 0.075
    rim:SetAllPoints()
    rim:SetColorTexture(0, 0, 0)
    dot:SetPoint("TOPLEFT", inset, -inset)
    dot:SetPoint("BOTTOMRIGHT", -inset, inset)
    dot:SetColorTexture(unpack(ns.COLORS.gold))
    ns.rounded({rim, dot}, true)
    local font = math.floor(size * 0.7 + 0.5)
    mark.label = ns.text(mark, font, "dark")
    mark.label:SetPoint("CENTER", -0.3, -0.3)
    local bold = ns.text(mark, font, "dark") -- an outline would close the "!"
    bold:SetPoint("CENTER", 0.3, -0.3)
    function mark.say(what)
        local long = #tostring(what) > 1
        mark:SetSize(long and size * 1.2 or size, long and size * 1.2 or size)
        for _, text in ipairs({mark.label, bold}) do
            local file, _, flags = text:GetFont()
            text:SetFont(file, long and font * 0.85 or font, flags)
            text:SetText(what)
        end
    end
    ns.appear(mark)
    return mark
end

-- Our windows in the middle of the screen, never two at once: what only tells something waits for the others, and goes when one opens.
function ns.isMiddleFree()
    for _, name in ipairs({"SlideUICard", "SlideUIWindow", "SlideUIStrip", "SlideUIStage"}) do
        if _G[name] and _G[name]:IsShown() then
            return false
        end
    end
    return true
end
function ns.freeMiddle()
    for _, name in ipairs({"SlideUINews", "SlideUICard"}) do
        if _G[name] and _G[name]:IsShown() then
            _G[name].pushed = true
            _G[name]:Hide()
            _G[name].pushed = nil
        end
    end
end

-- Everything comes and goes at one pace.
ns.FADE = 0.2
ns.FAINT = 0.4 -- what is only there under the mouse, in the preview
local gliding, driver = {}, CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(_, passed)
    for region, way in pairs(gliding) do
        local step = passed / (way.pace or ns.FADE)
        way.now = way.now < way.goal and math.min(way.now + step, way.goal) or math.max(way.now - step, way.goal)
        region:SetAlpha(way.now)
        if way.now == way.goal then
            gliding[region] = nil
        end
    end
    driver:SetShown(next(gliding) ~= nil)
end)
local rested = setmetatable({}, {__mode = "k"})
-- pace: seconds from unseen to fully there, where it should be slower.
function ns.glide(region, goal, pace)
    local way = rested[region]
    if not way then
        rested[region] = {now = goal, goal = goal}
        region:SetAlpha(goal)
    elseif way.goal ~= goal then
        way.goal, way.pace, gliding[region] = goal, pace, way
        driver:Show()
    elseif not gliding[region] then
        region:SetAlpha(goal) -- the game may have changed it
    end
end

-- What tells you something in a fight comes and goes like this, as chosen on the page Look: "fade", "pop" (all there at once, too
-- large, and jumps into its size) or "off". Coming is quick, as it has to be seen at once. Asked for again and again, only a change does something: frame.there
-- is what was asked for last, while it leaves it is still shown. The frame's alpha is used up by this: a secret one belongs on a frame
-- inside it. at once: without any of it.
local COMES, GOES = 0.1, 0.15
ns.POP = {{1.5, 0.92, 0.12}, {0.92, 1, 0.08}} -- from which size to which, in how many seconds
local coming, mover = {}, CreateFrame("Frame") -- [frame] = how much of it is seen
mover:Hide()
mover:SetScript("OnUpdate", function(_, passed)
    local gone = {}
    for frame, seen in pairs(coming) do
        seen = frame.there and math.min(seen + passed / COMES, 1) or math.max(seen - passed / GOES, 0)
        coming[frame] = seen > 0 and seen < 1 and seen or nil
        if seen == 0 then
            gone[#gone + 1] = frame
        else
            frame:SetAlpha(seen)
        end
    end
    mover:SetShown(next(coming) ~= nil)
    for _, frame in ipairs(gone) do -- only now, as hiding one may ask for others
        frame:Hide()
        frame:SetAlpha(1)
    end
end)
local function pop(frame) -- the frame has to be shown: what is hidden plays nothing
    if not frame.popping then
        frame.popping = frame:CreateAnimationGroup()
        for order, step in ipairs(ns.POP) do
            local size = frame.popping:CreateAnimation("Scale")
            size:SetOrder(order)
            size:SetScaleFrom(step[1], step[1])
            size:SetScaleTo(step[2], step[2])
            size:SetDuration(step[3])
        end
    end
    frame.popping:Stop()
    frame.popping:Play()
end
function ns.come(frame, on, atOnce)
    on = on and true or false
    if frame.there == on and not (atOnce and coming[frame]) then
        return
    end
    local new = frame.there == nil
    frame.there = on
    if atOnce or ns.db.alertMotion == "off" or not on and (new or not frame:IsVisible()) then
        coming[frame] = nil
        frame:SetAlpha(1)
        frame:SetShown(on)
        return
    end
    if on and ns.db.alertMotion == "pop" then
        local leaving = coming[frame]
        coming[frame] = nil
        frame:SetAlpha(1)
        frame:SetShown(true)
        if not leaving then
            pop(frame)
        end
        return
    end
    coming[frame] = coming[frame] or on and 0 or 1
    frame:SetAlpha(coming[frame])
    frame:SetShown(true)
    mover:Show()
end

-- What stands in a row glides to its new place, a jump would look like something new. x: from the point of its parent. wait: until what
-- has gone makes room. What isn't there yet is put there at once, or comes along from where a new one would have stood before.
local GLIDES = 0.15
local sliding, slider = {}, CreateFrame("Frame") -- [frame] = {point, where it is, where it goes, seconds left, seconds to wait}
local places = setmetatable({}, {__mode = "k"})
slider:Hide()
slider:SetScript("OnUpdate", function(_, passed)
    for frame, way in pairs(sliding) do
        local now = math.max(passed - way.wait, 0)
        way.wait = math.max(way.wait - passed, 0)
        local part = math.min(now / way.left, 1)
        way.x, way.left = way.x + (way.to - way.x) * part, way.left - now
        if part == 1 then
            way.x, sliding[frame] = way.to, nil
        end
        frame:SetPoint(way.point, way.x, 0)
    end
    slider:SetShown(next(sliding) ~= nil)
end)
function ns.slide(frame, point, x, wait, from)
    local way = places[frame]
    if not way then
        way = {point = point}
        places[frame] = way
    end
    if not frame.there then
        way.x, way.to = from or x, from or x
        sliding[frame] = nil
        frame:SetPoint(point, way.x, 0)
    end
    if way.to ~= x then
        way.to, way.left, way.wait = x, GLIDES, wait and ns.db.alertMotion ~= "off" and GOES or 0
        sliding[frame] = way
        slider:Show()
    end
end
-- A row of symbols, each with a frame of its own for as long as it is there. make() builds one. draw(names, xOf, fill): what there is,
-- xOf(i, count) where, fill(frame, name, new) what it shows. They keep their order, new ones come last. What goes leaves its place
-- first, then the others close up. A new one comes in beside the last one, or in place of what is leaving if nothing stays, so nothing
-- lies on anything else while they make room.
-- Returns the names in their order.
function ns.symbols(make, step, point)
    local row, order, at, names = {frames = {}}, {}, {}, {}
    local function take(name)
        local empty
        for _, frame in ipairs(row.frames) do
            if not frame.there and names[frame] == name and frame:IsShown() then
                return frame, false -- it was just leaving
            end
            empty = empty or not frame.there and not frame:IsShown() and frame
        end
        if not empty then
            empty = make()
            ns.come(empty, false)
            row.frames[#row.frames + 1] = empty
        end
        names[empty] = name
        return empty, true
    end
    function row.draw(wanted, xOf, fill)
        local there, list, held = {}, {}, {}
        for _, name in ipairs(wanted) do
            there[name] = true
        end
        for _, name in ipairs(order) do
            if there[name] then
                list[#list + 1], held[name], there[name] = name, at[name], nil
            else
                ns.come(at[name], false)
            end
        end
        for _, name in ipairs(wanted) do
            if there[name] then
                list[#list + 1], there[name] = name, nil
            end
        end
        local leaving, last -- leaving: where the first of them stands
        for _, frame in ipairs(row.frames) do
            if not frame.there and frame:IsShown() then
                leaving = math.min(leaving or math.huge, places[frame].x)
            end
        end
        for i, name in ipairs(list) do
            local frame, new = held[name], false
            local from = not frame and (last and last + step or i == 1 and leaving) or nil
            if not frame then
                frame, new = take(name)
                held[name] = frame
            end
            ns.slide(frame, point, xOf(i, #list), leaving, from)
            last = (from or frame.there) and places[frame].x or nil
            ns.come(frame, true)
            fill(frame, name, new)
        end
        order, at = list, held
        return list
    end
    return row
end

-- After a change of size, so the rims stay two pixels.
function ns.fitBoxes()
    for _, fit in ipairs(boxes) do
        fit()
    end
end

ns.earlyTexts = {}
function ns.text(frame, size, color, outline)
    local text = frame:CreateFontString(nil, "OVERLAY")
    text:SetFont(ns.FONT, size, outline or "")
    text:SetTextColor(unpack(ns.COLORS[color or "text"]))
    text:SetWordWrap(false)
    if ns.earlyTexts then
        ns.earlyTexts[text] = true
    end
    return text
end

-- The painted letters of the name, only for the one title on top of a window, everything below it is plain: they have no letters but the English ones.
ns.BRUSH = FOLDER .. "slide-brush.ttf"
function ns.headline(frame, size)
    local text = ns.text(frame, size)
    if ns.earlyTexts then
        ns.earlyTexts[text] = nil
    end
    pcall(text.SetFont, text, ns.BRUSH, size, "") -- the game only finds new files after a restart, until then it stays plain
    return text
end

-- 39.1M, 118K, 54.3K. The number may be secret. The game's own steps depend on the language and go up to 39102 K.
local STEPS = {}
for _, step in ipairs({{1e9, "B", 1e8, 10}, {1e8, "M", 1e6, 1}, {1e6, "M", 1e5, 10}, {1e5, "K", 1e3, 1}, {1e3, "K", 100, 10},
    {1e-6, "", 1, 1}}) do -- the last one only cuts what is behind the point
    STEPS[#STEPS + 1] = {breakpoint = step[1], abbreviation = step[2], significandDivisor = step[3], fractionDivisor = step[4], abbreviationIsGlobal = false}
end
local short = {config = CreateAbbreviateConfig(STEPS)}
function ns.short(number)
    return AbbreviateNumbers(number, short)
end

-- White text stands on bars. A colour too light for it is darkened until white is three times as bright; the icon beside it
-- keeps the full colour. Secret colours stay as they are. bare: for a bar without the grey veil of ns.bar.
local VEIL, THICK, ENOUGH = 0.27, 0.28, 3
ns.VEIL = {VEIL, VEIL, VEIL, THICK}
local WEIGHTS, shades = {0.2126, 0.7152, 0.0722}, {}
function ns.contrast(r, g, b, bare)
    local sum, thick = 0.05, bare and 0 or THICK
    for i, value in ipairs({r, g, b}) do
        value = value * (1 - thick) + VEIL * thick
        sum = sum + WEIGHTS[i] * (value <= 0.04045 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4)
    end
    return 1.05 / sum
end
function ns.shade(r, g, b, bare)
    if issecretvalue(r) then
        return r, g, b
    end
    local key = ("%.3f %.3f %.3f %s"):format(r, g, b, tostring(bare))
    local part = shades[key] or 1
    while ns.contrast(r * part, g * part, b * part, bare) < ENOUGH do
        part = part - 0.01
    end
    shades[key] = part
    return r * part, g * part, b * part
end
function ns.classShade(class)
    return ns.shade(C_ClassColor.GetClassColor(class):GetRGB())
end

-- The surface of a bar. Those built before the settings are there get theirs later.
local early = {}
function ns.surface(bar)
    bar:SetStatusBarTexture(ns.BAR)
    if early then
        early[#early + 1] = bar
    end
end

-- Once at login, before the modules start. Languages with letters of their own keep the game's font.
local OWN_LETTERS = {koKR = true, zhCN = true, zhTW = true}
function ns.applyLook()
    ns.FONT = not OWN_LETTERS[GetLocale()] and ns.FONTS[ns.saved.font] or STANDARD_TEXT_FONT
    ns.BAR = ns.BARS[ns.saved.barLook] or ns.BAR
    for _, bar in ipairs(early) do
        bar:SetStatusBarTexture(ns.BAR)
    end
    for text in pairs(ns.earlyTexts) do
        local _, size, flags = text:GetFont()
        text:SetFont(ns.FONT, size, flags)
    end
    early, ns.earlyTexts = nil, nil
    ns.lookUsed = {ns.saved.font, ns.saved.barLook}
    ns.applyColors()
end

-- One font everywhere, in the game's own windows too: addons leave others behind in its font objects. Sizes stay.
function ns.oneFont()
    if not ns.saved.ownFont then
        return
    end
    local changed
    for _, name in ipairs(GetFonts()) do
        local object = _G[name]
        local member = object and object.GetFontObjectForAlphabet and object:GetFontObjectForAlphabet("roman")
        if member then
            local file, size, flags = member:GetFont()
            if file and file ~= ns.FONT and size > 0 then
                member:SetFont(ns.FONT, size, flags)
                changed = true
            end
        end
    end
    -- What lay under the mouse while loading has its tooltip already, as wide as its text was before.
    if changed and GameTooltip:IsShown() then
        GameTooltip:Show()
    end
end

-- The game's own proc glow. Its alpha may be secret, so it is a frame of its own.
function ns.glow(frame, over)
    local glow = CreateFrame("Frame", nil, frame)
    glow:SetPoint("CENTER", over or frame, "CENTER")
    local width, height = (over or frame):GetSize()
    glow:SetSize(width * 1.4, height * 1.4)
    local texture = glow:CreateTexture(nil, "OVERLAY")
    texture:SetAllPoints()
    texture:SetAtlas("UI-HUD-ActionBar-Proc-Loop-Flipbook")
    local loop = texture:CreateAnimationGroup()
    loop:SetLooping("REPEAT")
    local flip = loop:CreateAnimation("FlipBook")
    flip:SetDuration(1)
    flip:SetFlipBookRows(6)
    flip:SetFlipBookColumns(5)
    flip:SetFlipBookFrames(30)
    glow:SetScript("OnShow", function()
        loop:Play()
    end)
    loop:Play()
    return glow
end

function ns.block(frame, color, layer)
    local texture = frame:CreateTexture(nil, layer or "ARTWORK")
    texture:SetColorTexture(unpack(ns.COLORS[color]))
    return texture
end

-- Icons in one picture, 16 across and 8 down, drawn by tools/icons.py in this order. Below them the same once more in colour.
local SIGNS = "all_general all_pvp all_group all_world all_combat all_screen all_windows all_bars all_frames look calm edit profiles share game errors enemies party raid score match calls builds arena sorting queue join recording phone needs learning middle denied combat procs health resource pet lists units plates castbar auras minimap experience fps meter windows map chat bags tooltip owned auction actionbars macros blocks bars everyday gear teleports others search move eye reload sort close dots play check professions apart nearby undo add trash off vendor warband github down won lost control guard running about crowd shuffle blitz two three power healer friend calmed replay bnet far clicks talk quest film blur names number percent music person book talents scroll help tank aggro dungeon epic brawl calendar more flight way"
local signAt, signs = {}, 0
for key in SIGNS:gmatch("%S+") do
    signAt[key], signs = signs, signs + 1
end
function ns.setSign(texture, key)
    local column, line = signAt[key] % 16, math.floor(signAt[key] / 16)
    line = line + (texture.colored and 8 or 0)
    texture:SetTexCoord(column / 16, (column + 1) / 16, line / 16, (line + 1) / 16)
end
-- An arrow to the right, down for what is open, back to the left, or up. Turned by its corners: the picture holds all icons.
function ns.setArrow(texture, down, back, up)
    ns.setSign(texture, "play")
    local column, line = signAt.play % 16, math.floor(signAt.play / 16)
    local left, right, top, bottom = column / 16, (column + 1) / 16, line / 16, (line + 1) / 16
    if down then
        texture:SetTexCoord(left, bottom, right, bottom, left, top, right, top)
    elseif back then
        texture:SetTexCoord(right, left, top, bottom)
    elseif up then
        texture:SetTexCoord(right, bottom, left, bottom, right, top, left, top)
    end
end
function ns.sign(frame, key, size, color)
    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetTexture(FOLDER .. "signs", nil, nil, "TRILINEAR")
    ns.setSign(texture, key)
    texture:SetSize(size, size)
    ns.tint(texture, ns.COLORS[color or "text"])
    return texture
end

-- That one with a dark edge, so it can be seen on any ground. It stands in a frame of its own; frame.say(key) shows another.
function ns.edgedPicture(parent, key, size)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(size, size)
    local parts = {}
    for side = 0, 7 do
        local dark = ns.sign(frame, key, size, "dark")
        dark:SetDrawLayer("BACKGROUND")
        dark:SetPoint("CENTER", 1.3 * math.cos(side * math.pi / 4), 1.3 * math.sin(side * math.pi / 4))
        parts[#parts + 1] = dark
    end
    parts[#parts + 1] = ns.picture(frame, key, size)
    parts[#parts]:SetPoint("CENTER")
    function frame.say(other)
        for _, part in ipairs(parts) do
            ns.setSign(part, other)
        end
    end
    return frame
end

-- The same icon in colours of its own.
function ns.picture(frame, key, size)
    local texture = ns.sign(frame, key, size)
    texture.colored = true
    ns.setSign(texture, key)
    texture:SetVertexColor(1, 1, 1)
    return texture
end

-- That icon inside a line of text.
function ns.signText(key, size, white)
    local column, line = signAt[key] % 16 * 64, (math.floor(signAt[key] / 16) + (white and 0 or 8)) * 64
    return ("|T%ssigns:%d:%d:0:0:1024:1024:%d:%d:%d:%d|t"):format(FOLDER, size, size, column, column + 64, line, line + 64)
end

-- The cross that closes a window or takes something away.
function ns.closeSign(button, size)
    button.sign = ns.sign(button, "close", size or 18)
    button.sign:SetPoint("CENTER")
    return button
end

-- The sign with the name, high units high.
function ns.brandName(parent, high)
    local frame = CreateFrame("Frame", nil, parent)
    local wide = high * 243 / 68
    local art = frame:CreateTexture(nil, "ARTWORK")
    art:SetTexture(FOLDER .. (high < 45 and "name_small" or "name"))
    art:SetTexCoord(0, 457 / 512, 0, 1)
    art:SetSize(wide, high)
    art:SetPoint("LEFT")
    frame:SetSize(wide, high)
    return frame
end

-- The painted name in the middle of one of the game's own buttons, as high as the words on the others.
function ns.brandButton(button)
    local art = button:CreateTexture(nil, "OVERLAY")
    art:SetTexture(FOLDER .. "name_button")
    art:SetTexCoord(0, 1, 0, 55 / 64)
    art:SetSize(107, 23)
    art:SetPoint("CENTER")
end

-- One pull of the brush, once in a window and never on what is on the screen in a fight. stroke.pull(part): only so far, 0 to 1.
function ns.stroke(parent, wide, high, color)
    local stroke = parent:CreateTexture(nil, "BACKGROUND", nil, 3)
    stroke:SetTexture(FOLDER .. "stroke", nil, nil, "TRILINEAR")
    stroke:SetSize(wide, high)
    ns.tint(stroke, color or ns.COLORS.blue)
    function stroke.widen(now)
        wide = now
    end
    function stroke.pull(part)
        part = math.max(part, 0.01)
        stroke:SetWidth(wide * part)
        stroke:SetTexCoord(0, part, 0, 1)
    end
    return stroke
end

-- Everything we say in the chat: our sign, what happened, and the rest a little quieter.
function ns.tell(title, detail)
    local function paint(text, color)
        local r, g, b = unpack(color)
        return ("|cff%02x%02x%02x%s|r"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5, text)
    end
    print(("%s %s%s"):format(ns.signText("replay", 18), paint(title, ns.COLORS.text), detail and "  " .. paint(detail, ns.COLORS.soft) or ""))
end

-- What stands inside the game's own windows is made of the game's own parts.
function ns.gameButton(parent, label, width, height, click)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, height)
    button:SetText(label)
    button.label = button:GetFontString()
    button:SetScript("OnClick", click)
    return button
end

-- Something is done, said on the button that did it: it lights up, a gleam runs across, and a tick jumps in beside a word.
-- The same on our buttons and on those in the game's look. Small ones only have room for the tick.
local GLEAM, LEAVE = 36, 0.3
local function newFinish(button)
    local done = CreateFrame("Frame", nil, button)
    local inset = button.edge and 2 or 4
    done:SetPoint("TOPLEFT", inset, -inset + 1)
    done:SetPoint("BOTTOMRIGHT", -inset, inset - 1)
    done:SetClipsChildren(true)
    done:SetIgnoreParentAlpha(true) -- a reset leaves its own button dim
    done:Hide()
    local groups = {}
    local function move(region, kind, seconds)
        local group = region:CreateAnimationGroup()
        local step = group:CreateAnimation(kind)
        step:SetDuration(seconds)
        groups[#groups + 1] = group
        return step, group
    end

    local light = done:CreateTexture(nil, "BACKGROUND")
    light:SetAllPoints()
    light:SetColorTexture(unpack(ns.COLORS[button.edge and "lightblue" or "gold"])) -- blue on the game's red would be pink
    light:SetBlendMode("ADD")
    light:SetAlpha(0)
    local fade = move(light, "Alpha", 0.9)
    fade:SetFromAlpha(0.6)
    fade:SetToAlpha(0)
    fade:SetSmoothing("OUT")

    local line = ns.block(done, button.edge and "paleblue" or "gold")
    line:SetHeight(2)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")

    local gleam = CreateFrame("Frame", nil, done)
    gleam:SetSize(GLEAM, button:GetHeight())
    gleam:SetPoint("RIGHT", done, "LEFT")
    for i, side in ipairs({"LEFT", "RIGHT"}) do
        local half = gleam:CreateTexture(nil, "OVERLAY")
        half:SetSize(GLEAM / 2, button:GetHeight())
        half:SetPoint(side)
        half:SetColorTexture(1, 1, 1)
        half:SetBlendMode("ADD")
        half:SetGradient("HORIZONTAL", CreateColor(0.8, 0.88, 1, i == 1 and 0 or 0.5), CreateColor(0.8, 0.88, 1, i == 1 and 0.5 or 0))
    end
    local run = move(gleam, "Translation", 0.6)
    run:SetStartDelay(0.1)
    run:SetOffset(button:GetWidth() + GLEAM, 0)
    run:SetSmoothing("IN_OUT")

    done.word = button.edge and ns.text(done, 13) or ns.gameText(done)
    done.tick = ns.sign(done, "check", 15)
    local jump = move(done.tick, "Scale", 0.25)
    jump:SetScaleFrom(1.8, 1.8)
    jump:SetScaleTo(1, 1)
    jump:SetSmoothing("OUT")

    local out, leave = move(done, "Alpha", LEAVE)
    out:SetFromAlpha(1)
    out:SetToAlpha(0)
    leave:SetToFinalAlpha(true)

    done:SetScript("OnHide", function() -- also when its window closes
        done:Hide()
        for _, region in ipairs({button.label or false, button.sign or false}) do
            if region then
                region:Show()
            end
        end
    end)
    function done.play(seconds, word)
        done:Hide()
        local wide = button.label and button:GetWidth() >= 60
        done.word:SetText(wide and word or "")
        done.word:SetPoint("CENTER", 9, 0)
        done.tick:ClearAllPoints()
        if wide then
            done.tick:SetPoint("RIGHT", done.word, "LEFT", -4, 0)
        else
            done.tick:SetPoint("CENTER")
        end
        for _, region in ipairs({button.label or false, button.sign or false}) do
            if region then
                region:Hide()
            end
        end
        out:SetStartDelay(seconds - LEAVE)
        done:SetAlpha(1)
        done:Show()
        for _, group in ipairs(groups) do
            group:Stop()
            group:Play()
        end
        local turn = (done.turn or 0) + 1
        done.turn = turn
        C_Timer.After(seconds, function()
            if done.turn == turn then
                done:Hide()
            end
        end)
    end
    return done
end

-- The one button a window is there for. It glows softly by itself. Under the mouse it lights up and grows a little and a
-- gleam runs over it, pressed it gives way with a flash and waves around it. All is drawn on button.skin, so the button
-- itself stays where it is, also a secure one. ears: a button of the game below, whose mouse it follows.
local GLOW = 0.012
function ns.shine(button, wide, high, ears)
    ears = ears or button
    button:SetSize(wide, high)
    local skin = CreateFrame("Frame", nil, button)
    skin:SetSize(wide, high)
    skin:SetPoint("CENTER")
    ns.box(skin, "blue", "blue")
    button.skin = skin
    button.front = CreateFrame("Frame", nil, skin) -- words and sign, the light stays behind them
    button.front:SetAllPoints()
    button.label = ns.text(button.front, 17)
    button.label:SetPoint("CENTER")
    local glow, waves = {}, {}
    for i = 1, 12 do
        local layer = button:CreateTexture(nil, "BACKGROUND", nil, -8)
        layer:SetColorTexture(unpack(ns.COLORS.blue))
        layer:SetAlpha(GLOW)
        layer:SetPoint("TOPLEFT", skin, -2 * i, 2 * i)
        layer:SetPoint("BOTTOMRIGHT", skin, 2 * i, -2 * i)
        glow[i] = layer
    end
    for i = 1, 2 do
        local wave = CreateFrame("Frame", nil, button)
        ns.box(wave, "lightblue", "lightblue")
        wave.fill:Hide()
        wave:SetPoint("CENTER")
        wave:Hide()
        waves[i] = wave
    end
    local face = CreateFrame("Frame", nil, skin)
    face:SetAllPoints()
    face:SetClipsChildren(true)
    local light = face:CreateTexture(nil, "BACKGROUND")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1)
    light:SetAlpha(0)
    local gleam = CreateFrame("Frame", nil, face)
    gleam:SetSize(GLEAM, high)
    gleam:Hide()
    for i, side in ipairs({"LEFT", "RIGHT"}) do
        local half = gleam:CreateTexture(nil, "BACKGROUND")
        half:SetSize(GLEAM / 2, high)
        half:SetPoint(side)
        half:SetColorTexture(1, 1, 1)
        half:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, i == 1 and 0 or 0.7), CreateColor(1, 1, 1, i == 1 and 0.7 or 0))
    end
    skin:SetFrameLevel(button:GetFrameLevel() + 2)
    face:SetFrameLevel(skin:GetFrameLevel() + 1)
    gleam:SetFrameLevel(skin:GetFrameLevel() + 2)
    button.front:SetFrameLevel(skin:GetFrameLevel() + 10)

    local over, down, near, press, time, run, hit = false, false, 0, 0, 0, 0, nil
    ears:HookScript("OnEnter", function() over, run = true, 0 end)
    ears:HookScript("OnLeave", function() over, down = false, false end)
    ears:HookScript("OnMouseDown", function() down, hit = true, 0 end) -- not when let go: a reload would swallow it
    ears:HookScript("OnMouseUp", function() down = false end)
    button:HookScript("OnHide", function()
        over, down, near, press, hit = false, false, 0, 0, nil
        for _, wave in ipairs(waves) do -- the window often goes with the press, and one on its way would stand there next time
            wave:Hide()
        end
    end)
    button:HookScript("OnUpdate", function(_, passed)
        passed = math.min(passed, 0.05)
        time, run = time + passed, run + passed
        near = near + ((over and 1 or 0) - near) * math.min(1, passed * 12)
        press = press + ((down and 1 or 0) - press) * math.min(1, passed * 30)
        skin:SetScale(1 + 0.05 * near - 0.05 * press)
        local strength = GLOW + 0.006 * math.sin(time * 2.2) + near * (0.034 + 0.008 * math.sin(time * 5))
        for _, layer in ipairs(glow) do
            layer:SetAlpha(strength)
        end
        local flash = 0
        if hit then
            hit = hit + passed
            flash = math.max(0, 1 - hit / 0.3)
            for i, wave in ipairs(waves) do
                local part = (hit - (i - 1) * 0.1) / 0.5
                wave:SetShown(part > 0 and part < 1)
                if part > 0 and part < 1 then
                    local far = 60 * (1 - (1 - part) ^ 3)
                    wave:SetSize(wide + far, high + far)
                    wave:SetAlpha((1 - part) * 0.9)
                end
            end
            hit = hit < 0.7 and hit or nil
        end
        light:SetAlpha(0.22 * near + 0.6 * flash)
        local part = run % 1.8 / 0.7 -- at once under the mouse, then again and again
        gleam:SetShown(over and part < 1)
        gleam:SetPoint("LEFT", -GLEAM + part * (wide + GLEAM), 0)
        if button.sign then
            button.sign:SetPoint("RIGHT", button.label, "LEFT", -5 + 4 * near, 0)
        end
    end)
end

function ns.finish(button, seconds, word)
    if button:IsVisible() then
        button.done = button.done or newFinish(button)
        button.done.play(seconds or 1.4, word or "Done")
    end
end

-- Before the button is needed for the next thing.
function ns.endFinish(button)
    if button.done then
        button.done:Hide()
    end
end

function ns.gameLit(button, on)
    button:SetNormalFontObject(on and GameFontHighlight or GameFontNormal)
    if on then
        button:LockHighlight()
    else
        button:UnlockHighlight()
    end
end

function ns.gameText(parent, font)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    text:SetWordWrap(false)
    return text
end

-- One of the game's windows around a frame, its title above it.
local TITLE = 21
function ns.gamePanel(frame, title)
    local back = CreateFrame("Frame", nil, frame, "DefaultPanelTemplate")
    back:SetPoint("TOPLEFT", -6, TITLE)
    back:SetPoint("BOTTOMRIGHT", 2, -2)
    back:SetFrameLevel(math.max(frame:GetFrameLevel() - 1, 0))
    back:SetTitle(title)
    -- The game's panel lets through what lies behind it.
    local solid = back:CreateTexture(nil, "BACKGROUND", nil, -8)
    solid:SetColorTexture(0.07, 0.065, 0.06)
    solid:SetPoint("TOPLEFT", 7, -20)
    solid:SetPoint("BOTTOMRIGHT", -3, 3)
    return back
end

-- options: {value, name}. get() says which one it is, set(value) takes another.
function ns.gameChoice(parent, width, options, get, set)
    local choice = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    choice:SetWidth(width)
    choice:SetupMenu(function(_, root)
        for _, option in ipairs(options) do
            root:CreateRadio(option[2], function(value) return get() == value end, function(value)
                choice.shows = value
                set(value)
            end, option[1])
        end
    end)
    choice.shows = get()
    function choice.follow() -- set somewhere else
        if choice.shows ~= get() then
            choice.shows = get()
            choice:GenerateMenu()
        end
    end
    return choice
end

-- The border of the game's action buttons instead of our own.
function ns.gameRim(icon, size)
    icon.rim:SetAlpha(0)
    local border = CreateFrame("Frame", nil, icon)
    border:SetAllPoints()
    border:SetFrameLevel(icon:GetFrameLevel() + 2)
    border.line = border:CreateTexture(nil, "OVERLAY")
    border.line:SetAtlas("UI-HUD-ActionBar-IconFrame")
    border.line:SetPoint("TOPLEFT")
    border.line:SetSize(size * 46 / 45, size)
    border.over = border:CreateTexture(nil, "OVERLAY", nil, 1)
    border.over:SetAtlas("UI-HUD-ActionBar-IconFrame-Mouseover")
    border.over:SetAllPoints(border.line)
    border.over:Hide()
    return border
end
