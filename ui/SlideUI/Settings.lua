-- The settings window, opened with /slide. Built on first use.
local _, ns = ...
local WIDTH, HEIGHT, SIDE, TOP_LINE, FOOT, ROW = 860, 738, 252, 108, 58, 52
local window, pages, controls = nil, {}, {}
local current
local index = {} -- everything the search finds: {name, hint, words, scroll, sheet, y, frame}
ns.ranges = {} -- [setting] = {lowest, highest}
ns.allowed = {} -- [setting] = {{value, ...}, ...}, the only ones there are

-- The list on the left: {group, its icon, pages}, or {nil, nil, {page}} for one that stands there by itself. The names are those of
-- the text on CurseForge and the website. A group only opens and closes there, one at a time, and has no page itself.
-- Inside a group what is most about you comes first, and what belongs together stands together.
-- A page for each module; what is none has its builder in CARDS.
local PAGES = {
    {"General", "all_general", {"look", "calm", "game"}},
    {"Unit frames", "all_frames", {"units", "party", "raid", "clicks", "enemies", "foes"}},
    {nil, nil, {"plates"}},
    {"Action bars", "all_bars", {"actionbars", "blocks", "castbar", "resource", "experience"}},
    {"Alerts and cooldowns", "all_combat", {"calls", "procs", "control", "guard", "running", "health", "denied", "pet", "combat"}},
    {"PvP", "all_pvp", {"sorting", "match", "score", "arena", "nearby", not ns.forever and "app" or nil}},
    {nil, nil, {"minimap"}},
    {nil, nil, {"map"}},
    {nil, nil, {"bags"}},
    {nil, nil, {"chat"}},
    {nil, nil, {"tooltip"}},
    {"Tools", "all_screen", {"fps", "meter", "cursor", "auction", "errors", "others"}},
}
local SHORT = {party = "Party", raid = "Raid", enemies = "Arena", actionbars = "Look and keys", blocks = "Layout"} -- below its group the word needn't stand in every line
if ns.forever then
    table.insert(PAGES, #PAGES, {"World", "all_world", {"needs", "learning", "professions"}})
end
local FIRST = "overview" -- what the window opens on, above the groups
local LAST = {"everyday", "macros", "profiles", "about"} -- below the groups, in none of them
-- What belongs to another page stands there, with a switch of its own if it is a module.
local GUESTS = {tooltip = {"owned"}, fps = {"dungeon", "queue", "flights", "join"}, everyday = {"windows", "gear", "teleports", "spellqueue"}, app = {"recording", "phone"}, profiles = {"share"}, plates = {"dots"}}
local HOST = {}
ns.hostOf = HOST
for host, guests in pairs(GUESTS) do
    for _, key in ipairs(guests) do
        HOST[key] = host
    end
end
-- The movable things of each module. All get the same settings.
local PARTS = {
    queue = {{"queue", "Queues"}}, pet = {{"pet", "Missing"}, {"petheld", "Stunned"}}, combat = {{"combat"}}, nearby = {{"nearby"}}, denied = {{"denied"}}, procs = {{"procs"}}, fps = {{"fps", "FPS and time"}}, dungeon = {{"dungeon"}}, experience = {{"experience"}}, minimap = {{"minimap"}}, tooltip = {{"tooltip"}}, everyday = {{"rolls", "Need or greed"}}, enemies = {{"enemies"}},
    party = {{"party"}}, raid = {{"raid"}}, needs = {{"needs"}}, sorting = {{"healer", "Healer selection"}}, health = {{"health", "Health bar"}, {"low", "Warning"}},
    units = {{"player", "Player"}, {"target", "Target"}, {"focus", "Focus"}}, score = {{"score", "Score"}, {"bases", "Bases"}, {"flag", "Flag carriers"}, {"say", "Calls"}}, foes = {{"versus"}}, bags = {{"bags", "Bags"}, {"bank", "Bank"}},
    calls = {}, resource = {{"resource"}},
    castbar = {{"cast"}},
    control = {{"control", "On you"}, {"healerheld", "On your healer"}}, guard = {{"guard"}}, running = {{"running", "Cooldowns"}, {"buffs", "Short buffs"}},
    match = {{"countdown", "Countdown"}, {"shuffle", "Round score"}},
}
for _, part in ipairs({{"setup", "Your ability"}, {"kick", "Enemy casts"}, {"peel", "Help team"}}) do
    if ns.hasElement(part[1]) then
        table.insert(PARTS.calls, part)
    end
end
ns.moduleOf = {} -- [movable thing] = its module
for module, parts in pairs(PARTS) do
    for _, part in ipairs(parts) do
        ns.moduleOf[part[1]] = module
    end
end
local WORDLESS = {minimap = true, bags = true, resource = true, tooltip = true, everyday = true}
local SOLID = {tooltip = true, everyday = true} -- the game fades them by itself

-- Beside what scrolls, to be pulled with the mouse. right: how far beyond the edge.
local function scrollBar(scroll, right)
    local bar = CreateFrame("Frame", nil, scroll:GetParent())
    bar:SetFrameLevel(scroll:GetFrameLevel() + 20) -- over the page, which would take the click
    bar:SetWidth(16)
    bar:SetPoint("TOPRIGHT", scroll, right, 0)
    bar:SetPoint("BOTTOMRIGHT", scroll, right, 0)
    bar:EnableMouse(true)
    local thumb = ns.block(bar, "edge")
    local most, long, held = 0, 24, nil -- held: where on the thumb the mouse has it
    local function draw()
        local way = scroll:GetHeight() - long
        thumb:SetPoint("TOP", 0, -(most > 0 and scroll:GetVerticalScroll() / most * way or 0))
    end
    local function light()
        thumb:SetColorTexture(unpack(ns.COLORS[(held or bar:IsMouseOver()) and "soft" or "edge"]))
    end
    local function fromTop()
        local _, y = GetCursorPosition()
        return bar:GetTop() - y / bar:GetEffectiveScale()
    end
    local function let()
        held = nil
        bar:SetScript("OnUpdate", nil)
        light()
    end
    local function pull()
        if not IsMouseButtonDown() then
            return let()
        end
        local way = scroll:GetHeight() - long
        scroll:SetVerticalScroll(way > 0 and math.max(0, math.min(1, (fromTop() - held) / way)) * most or 0)
        draw()
    end
    bar:SetScript("OnMouseDown", function()
        local way = scroll:GetHeight() - long
        local at, top = fromTop(), most > 0 and scroll:GetVerticalScroll() / most * way or 0
        held = at >= top and at <= top + long and at - top or long / 2 -- beside the thumb it jumps there
        bar:SetScript("OnUpdate", pull)
        light()
    end)
    bar:SetScript("OnMouseUp", let)
    bar:SetScript("OnHide", let)
    bar:SetScript("OnEnter", light)
    bar:SetScript("OnLeave", light)
    scroll:HookScript("OnShow", function() bar:SetShown(most > 0) end)
    scroll:HookScript("OnHide", function() bar:Hide() end)
    bar:EnableMouseWheel(true)
    bar:SetScript("OnMouseWheel", function(_, delta) scroll:GetScript("OnMouseWheel")(scroll, delta) end)
    scroll.bar = bar
    -- to: where to scroll, else it stays as far as there is something.
    function scroll.fitBar(all, to)
        local seen = scroll:GetHeight()
        most = math.max(0, all - seen)
        scroll:SetVerticalScroll(math.max(0, math.min(most, to or scroll:GetVerticalScroll())))
        bar:SetShown(most > 0 and scroll:IsShown())
        long = math.max(24, seen * math.min(seen / math.max(all, 1), 1))
        thumb:SetSize(6, long)
        draw()
    end
end

local function layout()
    for _, scroll in pairs(pages) do
        local y = 0
        for _, part in ipairs(scroll.sheets) do
            local shown = not part.folded and (not part.view or part.view == scroll.view)
            part.content:SetShown(shown)
            if shown then
                part.top = y
                part.content:SetPoint("TOPLEFT", scroll.content, "TOPLEFT", 0, -y)
                y = y + part.content:GetHeight() + 14
            end
        end
        scroll.content:SetHeight(math.max(y, 1))
        scroll.fitBar(y)
    end
end

local showZones
local function refresh()
    for _, control in ipairs(controls) do
        control()
    end
    layout()
    showZones()
end

local function changed()
    -- First, so an error in some reminder never leaves the switches frozen.
    refresh()
    ns.apply()
end

local function button(parent, label, width, height, click)
    local frame = ns.box(CreateFrame("Button", nil, parent), "raised")
    frame:SetSize(width, height)
    frame.label = ns.text(frame, 13)
    frame.label:SetPoint("CENTER")
    frame.label:SetText(label)
    frame:SetScript("OnClick", click)
    ns.answer(frame)
    return frame
end

ns.button = button

-- An icon instead of the words, which come with the mouse. frame.say(): another icon, other words.
local function iconed(frame, sign, words)
    frame.label:SetAlpha(0)
    frame.wordless = true
    frame.sign = ns.sign(frame, sign, 17)
    frame.sign:SetPoint("CENTER")
    function frame.say(key, text)
        ns.setSign(frame.sign, key)
        frame.label:SetText(text)
        if GameTooltip:IsOwned(frame) then
            GameTooltip:SetText(text, 1, 1, 1)
        end
    end
    frame:HookScript("OnEnter", function()
        GameTooltip:SetOwner(frame, "ANCHOR_TOP")
        GameTooltip:SetText(frame.label:GetText(), 1, 1, 1)
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
    frame.say(sign, words)
    return frame
end

local function light(frame, on, color)
    ns.tint(frame.fill, ns.COLORS[on and (color or "blue") or "raised"])
    local color = ns.COLORS[on and color and "dark" or "text"]
    frame.label:SetTextColor(color[1], color[2], color[3], frame.wordless and 0 or 1) -- a colour alone would bring it back
end
ns.lit = light

local function page(name)
    local scroll = CreateFrame("ScrollFrame", nil, window)
    scroll:SetPoint("TOPLEFT", SIDE + 24, -80)
    scroll:SetPoint("BOTTOMRIGHT", -24, FOOT + 6)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - SIDE - 48, 10)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        scroll:SetVerticalScroll(math.max(0, scroll:GetVerticalScroll() - delta * ROW))
        layout()
    end)
    scroll.content, scroll.sheets, scroll.keys, scroll.places = content, {}, {}, {}
    scrollBar(scroll, 19)
    pages[name] = scroll
    return scroll
end

-- What rows are put on: a frame that grows, and the page it belongs to.
local function sheet(scroll)
    local content = CreateFrame("Frame", nil, scroll.content)
    content:SetSize(scroll.content:GetWidth(), 1)
    local on = {content = content, y = 0, page = scroll, view = scroll.view and 1 or nil} -- guests stand with the first tab
    table.insert(scroll.sheets, on)
    return on
end

local function heading(on, title)
    local text = ns.text(on.content, 20)
    text:SetPoint("TOPLEFT", 0, -on.y - 18)
    text:SetText(title)
    on.y = on.y + 48
    on.content:SetHeight(on.y)
    return text
end

-- Something to know, on two lines. short: on one.
local function tell(on, words, short)
    local note = ns.text(on.content, 13, "soft")
    note:SetPoint("TOPLEFT", 0, -on.y - 6)
    note:SetWidth(on.content:GetWidth())
    note:SetJustifyH("LEFT")
    note:SetWordWrap(true)
    note:SetText(words)
    on.y = on.y + (short and 32 or 46)
    on.content:SetHeight(on.y)
    return note
end

-- The rarer settings of a page, at its end.
-- So the page can put it back. after: what to call then.
local function owns(on, key, after)
    on.page.keys[key] = after or true
end

-- space: what the controls on the right need, the hint ends before them.
local function row(on, name, hint, space)
    local frame = CreateFrame("Frame", nil, on.content)
    local height = hint and ROW or 42
    frame:SetSize(on.content:GetWidth(), height)
    frame:SetPoint("TOPLEFT", 0, -on.y)
    local label = ns.text(frame, 15)
    label:SetPoint("TOPLEFT", 0, hint and -8 or -13)
    label:SetText(name)
    frame.label = label
    index[#index + 1] = {name = name, hint = hint, scroll = on.page, sheet = on, y = on.y, frame = frame}
    if hint then
        local note = ns.text(frame, 12, "soft")
        note:SetPoint("TOPLEFT", 0, -28)
        note:SetText(hint)
        note:SetWidth(on.content:GetWidth() - (space or 90))
        note:SetJustifyH("LEFT")
        frame.note = note
    end
    local line = ns.block(frame, "raised", "BACKGROUND")
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    on.y = on.y + height
    on.content:SetHeight(on.y)
    return frame
end

-- small: for the list on the left.
local function switch(parent, get, set, small)
    local frame
    frame = button(parent, "", small and 30 or 42, small and 16 or 22, function()
        set(not get())
        changed()
    end)
    frame:SetPoint("RIGHT")
    frame.label:Hide()
    local knob = frame:CreateTexture(nil, "ARTWORK")
    knob:SetTexture(ns.ROUND)
    knob:SetSize(small and 10 or 16, small and 10 or 16)
    local OFF, ON, SECONDS = 3, small and 17 or 23, 0.12
    local at, goal
    local function slide(_, passed)
        local step = passed / SECONDS * (ON - OFF)
        at = at < goal and math.min(at + step, goal) or math.max(at - step, goal)
        knob:SetPoint("LEFT", at, 0)
        if at == goal then
            frame:SetScript("OnUpdate", nil)
        end
    end
    controls[#controls + 1] = function()
        local on = get()
        light(frame, on)
        frame.label:SetText(on and "ON" or "OFF")
        ns.tint(knob, ns.COLORS[on and "text" or "soft"])
        goal = on and ON or OFF
        if at and frame:IsVisible() then
            frame:SetScript("OnUpdate", at ~= goal and slide or nil)
        else
            at = goal
            knob:SetPoint("LEFT", at, 0)
        end
    end
    return frame
end

-- How each setting looks, for the small panel in edit mode.
local specs = {}

local function toggle(on, key, name, hint)
    if ns.lacks and ns.lacks[key] then
        return
    end
    owns(on, key)
    specs[key] = {name = name}
    local frame = row(on, name, hint)
    switch(frame, function() return ns.saved[key] end, function(value) ns.db[key] = value end)
    return frame
end

local function percent(value)
    return ("%d%%"):format(value * 100 + 0.5)
end

-- right: how far from the row's right edge. The bar is width wide, the number beside it gets space.
local function dial(frame, get, set, low, high, step, format, right, width, space)
    local value = ns.text(frame, 14)
    value:SetPoint("RIGHT", -right, 0)
    local bar = CreateFrame("Slider", nil, frame)
    bar:SetSize(width, 20)
    bar:SetPoint("RIGHT", -right - space, 0)
    bar:EnableMouse(true)
    bar:SetOrientation("HORIZONTAL")
    local track = ns.block(bar, "track", "BACKGROUND")
    track:SetHeight(4)
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    local thumb = ns.block(bar, "text")
    thumb:SetSize(8, 18)
    bar:SetThumbTexture(thumb)
    local filled = ns.block(bar, "blue", "BORDER")
    filled:SetHeight(4)
    filled:SetPoint("LEFT")
    bar:SetMinMaxValues(low, high)
    bar:SetValueStep(step)
    bar:SetObeyStepOnDrag(true)
    bar:SetScript("OnValueChanged", function(_, new, byUser)
        if byUser then
            set(math.floor(new / step + 0.5) * step)
            changed()
        end
    end)
    controls[#controls + 1] = function()
        local now = get()
        bar:SetValue(now)
        value:SetText(format(now))
        filled:SetWidth(math.max(0.01, (Clamp(now, low, high) - low) / (high - low) * (width - 8)))
    end
end

local function slider(on, key, name, low, high, step, format, hint)
    owns(on, key)
    ns.ranges[key] = {low, high}
    specs[key] = {name = name, low = low, high = high, step = step, format = format}
    dial(row(on, name, hint, 300), function() return ns.saved[key] end, function(value) ns.db[key] = value end, low, high, step, format, 0, 220, 58)
end

local function choice(on, key, name, hint, options, picked, width, now) -- now: says which key the row is for at the moment
    if not now then
        ns.allowed[key] = options
        if ns.lacks and ns.lacks[key] then
            return
        end
        owns(on, key)
        specs[key] = {name = name, options = options, picked = picked}
    end
    now = now or function() return key end
    width = width or 68
    local frame = row(on, name, hint, #options * (width + 6) + 10)
    local entry = index[#index]
    for _, option in ipairs(options) do
        entry.words = (entry.words or "") .. " " .. option[2]
    end
    for i, option in ipairs(options) do
        local pick = button(frame, option[2], width, 26, function()
            ns.db[now()] = option[1]
            changed()
            if picked then
                picked(option[1])
            end
        end)
        pick:SetPoint("RIGHT", (i - #options) * (width + 6), 0)
        controls[#controls + 1] = function() light(pick, ns.saved[now()] == option[1]) end
    end
end

-- A choice as pictures of what each does. options: {value, name, draw(tile), small words below the name}. small: the height of
-- the picture. draw() may return a function that is called with every change, or one of ns.scenes.
-- of: {now, set, can} in place of a setting, if it stands for several at once.
local function pictures(on, key, name, hint, options, small, picked, of)
    if not of then
        ns.allowed[key] = options
        owns(on, key)
        specs[key] = {name = name, options = options, picked = picked}
    end
    local high = (small or 44) + 40 + (options[1][4] and 15 or 0)
    local frame = row(on, name, hint, 0)
    local top, wide = hint and 50 or 36, (on.content:GetWidth() + 8) / #options
    frame:SetHeight(top + high + 12)
    on.y = on.y + top + high + 12 - (hint and ROW or 42)
    on.content:SetHeight(on.y)
    local entry = index[#index]
    for i, option in ipairs(options) do
        entry.words = (entry.words or "") .. " " .. option[2] .. " " .. (option[4] or "")
        local tile = button(frame, option[2], wide - 8, high, function()
            if of then
                of.set(option[1])
            else
                ns.db[key] = option[1]
            end
            changed()
            if picked then
                picked(option[1])
            end
        end)
        tile:SetPoint("TOPLEFT", (i - 1) * wide, -top)
        tile.label:ClearAllPoints()
        tile.label:SetPoint("BOTTOM", 0, option[4] and 24 or 9)
        if option[4] then
            local more = ns.text(tile, 11, "soft")
            more:SetPoint("BOTTOM", 0, 8)
            more:SetText(option[4])
        end
        local picture = CreateFrame("Frame", nil, tile)
        picture:SetSize(wide - 28, small or 44)
        picture:SetPoint("TOP", 0, -10)
        local again = option[3](picture)
        local scene = type(again) == "table" and again
        if scene then -- one of ns.scenes, which moves under the mouse
            again = nil
            local since
            tile:HookScript("OnEnter", function() since = 0 end)
            tile:HookScript("OnLeave", function()
                since = nil
                scene.play(nil)
            end)
            tile:HookScript("OnUpdate", function(_, passed)
                if since then
                    since = since + math.min(passed, 0.05)
                    scene.play(since)
                end
            end)
        end
        controls[#controls + 1] = function()
            if of then
                tile:SetEnabled(of.can(option[1]))
                tile:SetAlpha(of.can(option[1]) and 1 or 0.4)
                ns.chosen(tile, of.now() == option[1])
            else
                ns.chosen(tile, ns.saved[key] == option[1])
            end
            if again then
                again()
            end
        end
    end
    return frame
end

-- Things in an order of their own, dragged into it. what: {name, sign} of each word, read: the words in their order, keep: what to do
-- with a new one. Returns what draws the list again.
function ns.dragList(frame, one, left, top, wide, high)
    local step = high + 4
    local tiles, list = {}, one.read()
    local held, grip, newTile
    local function mouse()
        return -select(2, GetCursorPosition()) / frame:GetEffectiveScale() -- grows downwards, like the places
    end
    -- The words can change: whoever heals has no other healer beside them.
    local function lay()
        for word, tile in pairs(tiles) do
            tile:SetShown(tIndexOf(list, word) ~= nil)
        end
        for i, word in ipairs(list) do
            tiles[word] = tiles[word] or newTile(word)
            tiles[word].number:SetText(i)
            if word ~= held then
                tiles[word]:SetPoint("TOPLEFT", left, -top - (i - 1) * step)
            end
        end
    end
    local function drop()
        if held then
            local tile = tiles[held]
            tile:SetFrameLevel(frame:GetFrameLevel() + 1)
            tile:SetScript("OnUpdate", nil)
            held = nil
            lay()
        end
    end
    function newTile(word)
        local tile = button(frame, one.what[word][1], wide, high)
        tile.label:ClearAllPoints()
        tile.label:SetPoint("LEFT", 76, 0)
        ns.picture(tile, one.what[word][2], math.min(24, high - 10)):SetPoint("CENTER", tile, "LEFT", 52, 0)
        tile.number = ns.text(tile, 15, "soft")
        tile.number:SetPoint("LEFT", 14, 0)
        for i = 0, 5 do -- six dots: can be dragged
            local dot = ns.block(tile, "calm")
            dot:SetSize(3, 3)
            dot:SetPoint("CENTER", tile, "RIGHT", -20 + i % 2 * 6, 6 - math.floor(i / 2) * 6)
        end
        tile:RegisterForDrag("LeftButton")
        tile:SetScript("OnDragStart", function()
            held, grip = word, mouse() - (tIndexOf(list, word) - 1) * step
            tile:SetFrameLevel(frame:GetFrameLevel() + 8)
            tile:SetScript("OnUpdate", function()
                local y = Clamp(mouse() - grip, 0, (#list - 1) * step)
                tile:SetPoint("TOPLEFT", left, -top - y)
                local place = math.floor(y / step + 0.5) + 1
                if list[place] ~= word then
                    table.remove(list, tIndexOf(list, word))
                    table.insert(list, place, word)
                    one.keep(list)
                    lay()
                end
            end)
        end)
        tile:SetScript("OnDragStop", drop)
        tile:HookScript("OnHide", drop)
        return tile
    end
    return function()
        if not held then
            list = one.read()
        end
        lay()
    end
end

-- On a page: one such list, or two beside each other with a name each.
local function order(on, name, hint, lists)
    local HIGH, SPACE = 36, 12
    local TOP = #lists > 1 and 74 or 50
    local wide = (on.content:GetWidth() - SPACE) / 2
    local most = 0
    for _, one in ipairs(lists) do
        owns(on, one.key)
        most = math.max(most, #one.read())
    end
    local frame = row(on, name, hint, 0)
    local high = TOP + most * (HIGH + 4) + 8
    frame:SetHeight(high)
    on.y = on.y + high - ROW
    on.content:SetHeight(on.y)
    for side, one in ipairs(lists) do
        local left = (side - 1) * (wide + SPACE)
        if #lists > 1 then
            local title = ns.text(frame, 13, "soft")
            title:SetPoint("TOPLEFT", left, -52)
            title:SetText(one.name)
        end
        controls[#controls + 1] = ns.dragList(frame, {what = one.what, read = one.read, keep = function(list)
            one.keep(list)
            changed()
        end}, left, TOP, wide, HIGH)
    end
end

-- One line to type into. enter: what the Enter key does.
local function field(on, hint, width, x, y, enter)
    local frame = ns.box(CreateFrame("Frame", nil, on.content), "track")
    frame:SetSize(width, 28)
    frame:SetPoint("TOPLEFT", x, -y)
    local edit = CreateFrame("EditBox", nil, frame)
    edit:SetPoint("TOPLEFT", 9, 0)
    edit:SetPoint("BOTTOMRIGHT", -9, 0)
    edit:SetFont(ns.FONT, 13, "")
    edit:SetTextColor(unpack(ns.COLORS.text))
    edit:SetAutoFocus(false)
    edit.hint = ns.text(frame, 13, "soft")
    edit.hint:SetPoint("LEFT", 10, 0)
    edit.hint:SetText(hint)
    edit:SetScript("OnTextChanged", function() edit.hint:SetShown(edit:GetText() == "") end)
    edit:SetScript("OnEscapePressed", function() edit:ClearFocus() end)
    edit:SetScript("OnEnterPressed", enter)
    return edit
end

local function kitPixels(value)
    return ("%d px"):format(value)
end

local SOUNDS = {{"none", "None"}, {"warning", "Warning"}, {"ready", "Ready"}, {"alarm", "Alarm"}}

-- Tabs in a line, names: what they say. now, pick: the number of the chosen one.
local function tabs(on, names, now, pick)
    local WIDE = 110
    for _, name in ipairs(names) do
        WIDE = #name > 14 and 150 or WIDE
    end
    local line = math.floor((on.content:GetWidth() + 6) / WIDE)
    for i, name in ipairs(names) do
        local tab = button(on.content, name, WIDE - 6, 26, function()
            pick(i)
            refresh()
        end)
        tab:SetPoint("TOPLEFT", ((i - 1) % line) * WIDE, -on.y - math.floor((i - 1) / line) * 32)
        controls[#controls + 1] = function() light(tab, now() == i) end
    end
    on.y = on.y + 4 + math.ceil(#names / line) * 32
    on.content:SetHeight(on.y)
end

-- Which of the movable things of a page its settings are about.
local function partTabs(on, parts)
    local page, names = on.page, {}
    page.at = 1
    function page.chosen()
        return parts[page.at][1]
    end
    function page.choose(key)
        for i, part in ipairs(parts) do
            page.at = part[1] == key and i or page.at
        end
    end
    for i, part in ipairs(parts) do
        names[i] = part[2]
    end
    if #parts > 1 then
        tabs(on, names, function() return page.at end, function(i) page.at = i end)
    end
end

-- On top of a page where each of its things has everything by itself, not only size and place. Then come eachSlider and eachTiles:
-- ending: the setting is <thing><ending>. A tile may be for some of them only: {[thing] = true} as its fifth.
local function each(on)
    on.page.parts = PARTS[on.page.key]
    partTabs(on, on.page.parts)
    on.y = on.y + 6
end

local function eachSlider(on, ending, name, low, high, step, format, hint)
    for _, part in ipairs(on.page.parts) do
        local key = part[1] .. ending
        owns(on, key)
        ns.ranges[key] = {low, high}
        specs[key] = {name = name, low = low, high = high, step = step, format = format}
    end
    local function key() return on.page.chosen() .. ending end
    dial(row(on, name, hint, 300), function() return ns.saved[key()] end, function(value) ns.db[key()] = value end, low, high, step, format, 0, 220, 58)
end

local function eachChoice(on, ending, name, hint, options)
    for _, part in ipairs(on.page.parts) do
        local key = part[1] .. ending
        owns(on, key)
        ns.allowed[key] = options
        specs[key] = {name = name, options = options}
    end
    choice(on, nil, name, hint, options, nil, nil, function() return on.page.chosen() .. ending end)
end

local function eachTiles(on, list)
    local shows = {}
    for i, one in ipairs(list) do
        local only = one[5]
        for _, part in ipairs(on.page.parts) do
            if not only or only[part[1]] then
                owns(on, part[1] .. one[1])
                specs[part[1] .. one[1]] = {name = one[3]}
            end
        end
        shows[i] = {function() return on.page.chosen() .. one[1] end, one[2], one[3], one[4], only and function() return only[on.page.chosen()] == true end}
    end
    ns.kit.tiles(on, shows)
end

-- Tabs that change what the page shows. Returns what to put the settings of each on.
local function views(on, names)
    local scroll, sheets = on.page, {}
    scroll.view = 1
    tabs(on, names, function() return scroll.view end, function(i)
        scroll.view = i
        scroll:SetVerticalScroll(0)
    end)
    for i = 1, #names do
        sheets[i] = sheet(scroll)
        sheets[i].view = i
    end
    return unpack(sheets)
end

-- What comes and goes in a fight all does so in the same way, so its pages lead to that one setting.
local COMING = {calls = true, procs = true, control = true, denied = true, pet = true, combat = true, needs = true}
local elsewhere
-- The same settings for everything that can be moved. More than one: choose which on top.
local abouts = {} -- [key] = the module or card
local function basics(on, key)
    local parts, page = {}, on.page
    for _, from in ipairs({key, unpack(GUESTS[key] or {})}) do
        tAppendAll(parts, abouts[from] and PARTS[from] or {})
    end
    local title = heading(on, #parts == 1 and parts[1][2] and parts[1][2] .. ": size and position" or "Size and position")
    if page.parts then
        controls[#controls + 1] = function() title:SetText(parts[page.at][2] .. ": size and position") end
    else
        partTabs(on, parts)
    end
    local function one(name, ending, low, high)
        for _, part in ipairs(parts) do
            owns(on, part[1] .. ending)
            ns.ranges[part[1] .. ending] = {low, high}
        end
        dial(row(on, name), function() return ns.saved[page.chosen() .. ending] end, function(value)
            ns.saved[page.chosen() .. ending] = value
        end, low, high, 0.05, percent, 0, 220, 58)
    end
    one("Size", "Scale", 0.6, 2)
    if not SOLID[key] then
        one("Opacity", "Alpha", 0.2, 1)
    end
    if not WORDLESS[key] then
        one("Text size", "Text", 0.7, 1.5)
    end
    local place = row(on, "Position")
    local move = iconed(button(place, "", 34, 26, function()
        if ns.hasElement(page.chosen()) then
            ns.editElement(page.chosen())
        end
    end), "move", "Move")
    move:SetPoint("RIGHT")
    local back
    back = iconed(button(place, "", 34, 26, function()
        ns.resetPlace(page.chosen())
        refresh()
        ns.finish(back)
    end), "reload", "Back to its place")
    back:SetPoint("RIGHT", -40, 0)
    for _, part in ipairs(parts) do
        page.places[part[1]] = true
    end
    controls[#controls + 1] = function()
        move:SetAlpha(ns.hasElement(page.chosen()) and ns.canUnlock() and 1 or 0.35)
        ns.usable(back, ns.saved.places[page.chosen()] ~= nil)
    end
    if COMING[key] then
        elsewhere(on, "Animation", "Fade, pop or none, the same for all alerts.", "look", "Alert animation")
    end
end

local function buildQueue(on)
    toggle(on, "queueSmall", "Show as small text", "A line below FPS and ping. Off: a bigger panel.")
    choice(on, "queueSound", "Sound", "Plays when a queue is ready.", SOUNDS, ns.play)
end

local function points(value)
    return ("%d%%"):format(value)
end

local function buildHealth(on)
    if not ns.forever then
        tell(on, "Only shows in arenas. Elsewhere your own frame says the same.", true)
    end
    toggle(on, "health", "Health bar", "Your own health near the middle of the screen.")
    toggle(on, "lowWarning", "Low health warning", "Your health blinks in the middle of the screen when it gets low.")
    slider(on, "lowPercent", "Warn below", 15, 70, 5, points, "Party frames blink from here too.")
    toggle(on, "energy", "Show focus, mana or energy", "A thin line below the health bar. Hidden while full or empty.")
end

local function buildPet(on)
    choice(on, "petSound", "Sound", "Plays when it dies or is missing.", SOUNDS, ns.play)
end

-- A setting that shows what it means: when this happens, you see that. from: a sign or a spell.
local function pictured(on, key, name, hint, from, spell)
    toggle(on, key, name, hint)
    local frame, LEFT = index[#index].frame, 104
    local function show(what, x)
        local one = ns.flatIcon(frame, 34)
        one:SetPoint("LEFT", x, 0)
        if type(what) == "string" then
            one.art:SetTexture(nil)
            local sign = ns.picture(one, what, 26)
            sign:SetPoint("CENTER")
        else
            one.art:SetTexture(C_Spell.GetSpellTexture(what))
        end
    end
    show(from, 0)
    ns.sign(frame, "play", 14, "soft"):SetPoint("LEFT", 38, 0)
    show(spell, 56)
    frame.label:SetPoint("TOPLEFT", LEFT, -8)
    frame.note:SetPoint("TOPLEFT", LEFT, -28)
    frame.note:SetWidth(on.content:GetWidth() - LEFT - 60)
end

local function firstKnown(list)
    local first
    for _, one in ipairs(list) do
        local spell = type(one) == "table" and one[1] or one
        if ns.known(spell) then
            return spell
        end
        first = first or spell
    end
    return first
end

local function buildCalls(on)
    local kit = ns.callSpells
    tell(on, "Left: what happens. Right: the icon you see, and the button on your bar glows.", true)
    if kit.trap then
        pictured(on, "setup", "Crowd control on the enemy healer", "Your stun and trap are ready and the healer is in range.", "healer", 19577)
    else
        pictured(on, "setup", "Crowd control on the enemy healer", "Yours is ready, reaches the healer and would last its full time.", "healer", firstKnown(kit.lock or kit.follow))
    end
    pictured(on, "kick", "A cast to interrupt", "An enemy casts something big and your interrupt is ready.", 118, firstKnown(kit.kick))
    pictured(on, "peel", "A team mate in danger", "Stop the attacker, or protect your team mate.", "health", firstKnown(kit.guard or kit.peel))
    pictured(on, "defend", "You are in danger", "You are low, or an enemy uses big cooldowns on you.", "guard", firstKnown(kit.defend))
    pictured(on, "lastStand", "Stunned and in danger", "You are low, an enemy bursts on you and your trinket is ready.", 853, 336126)
    if kit.purge then
        pictured(on, "tranq", "A strong buff on an enemy", "One you can remove, and the enemy is in range.", 1022, firstKnown(kit.purge))
    end
    if kit.cleanse then
        pictured(on, "cleanse", "A team mate held by magic", "In range, and your dispel is ready.", 853, firstKnown(kit.cleanse))
    end
    heading(on, "After you died")
    pictured(on, "stillReady", "What you could still have pressed", "Your defensives that were ready while you could act.", "dots", firstKnown(kit.defend))
    heading(on, "Sound")
    choice(on, "trapSound", kit.trap and "After your stun: now the trap" or "Crowd control on the enemy healer", nil, SOUNDS, ns.play)
    choice(on, "kickSound", "Your target casts", "Only while your interrupt is ready.", SOUNDS, ns.play)
    heading(on, "Try it out")
    local try = button(row(on, "Your target counts as the enemy healer", "Everywhere outside arenas, until you reload."), "", 68, 26, function()
        ns.db.practice = not ns.saved.practice
        changed()
    end)
    try:SetPoint("RIGHT")
    controls[#controls + 1] = function()
        light(try, ns.saved.practice)
        try.label:SetText(ns.saved.practice and "Stop" or "Start")
    end
    heading(on, "Which abilities")
    if not kit.trap then
        ns.kit.spells(on, "callHold", "On the enemy healer", "What the alert may ask for.")
    end
    ns.kit.spells(on, "callHelp", "For a team mate in danger", "Crowd control on the attacker, or protection.")
    ns.kit.spells(on, "callDefend", "For yourself in danger", "Up to three of your own on top.")
end

local function buildProcs(on)
    owns(on, "ignored")
    slider(on, "procsMax", "Most icons at the same time", 1, 3, 1, function(value) return ("%d"):format(value) end)
    heading(on, ns.forever and "Procs of your class" or "Spells the game lights up")
    local start, heads, lines = on.y, {}, {}
    local LINE, HEAD, open = 34, 38, {[ns.class] = true}
    local empty = ns.text(on.content, 13, "soft")
    empty:SetPoint("TOPLEFT", 0, -start - 10)
    empty:SetText("A spell is listed here once it has lit up for the first time.")
    local classes = {ns.class}
    for who in pairs(ns.PROC_SPELLS) do
        if who ~= ns.class then
            classes[#classes + 1] = who
        end
    end
    table.sort(classes, function(a, b)
        if (a == ns.class) ~= (b == ns.class) then
            return a == ns.class
        end
        return a < b
    end)
    local function newHead(who)
        local head = CreateFrame("Button", nil, on.content)
        head:SetSize(on.content:GetWidth(), HEAD)
        local over = ns.block(head, "raised", "BACKGROUND")
        over:SetAllPoints()
        over:Hide()
        head:SetScript("OnEnter", function() over:Show() end)
        head:SetScript("OnLeave", function() over:Hide() end)
        local art = head:CreateTexture(nil, "ARTWORK")
        art:SetSize(26, 26)
        art:SetPoint("LEFT", 2, 0)
        art:SetAtlas("classicon-" .. who:lower())
        local name = ns.text(head, 15)
        name:SetPoint("LEFT", 40, 0)
        name:SetText(LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[who] or who)
        head.count = ns.text(head, 12, "soft")
        head.count:SetPoint("RIGHT", -34, 0)
        local arrow = ns.sign(head, "play", 16, "soft")
        arrow:SetPoint("RIGHT", -8, 0)
        head:SetScript("OnClick", function()
            open[who] = not open[who]
            refresh()
        end)
        function head.fold() ns.setArrow(arrow, open[who]) end
        return head
    end
    local function newProc()
        local line = CreateFrame("Frame", nil, on.content)
        line:SetSize(on.content:GetWidth(), LINE)
        line.icon = line:CreateTexture(nil, "ARTWORK")
        line.icon:SetSize(26, 26)
        line.icon:SetPoint("LEFT", 40, 0)
        line.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        line.name = ns.text(line, 14)
        line.name:SetPoint("LEFT", 76, 0)
        line.away = ns.text(line, 12, "soft")
        line.away:SetPoint("LEFT", line.name, "RIGHT", 10, 0)
        line.away:SetText("not learned")
        switch(line, function() return line.proc == nil or not ns.db.ignored[line.proc.spells[1]] end, function(value)
            for _, spell in ipairs(line.proc.spells) do
                ns.db.ignored[spell] = not value or nil
            end
            changed()
        end)
        return line
    end
    -- Rows are bound to a place in the list, not to a spell: the list grows while playing.
    controls[#controls + 1] = function()
        local y, used = start, 0
        for _, who in ipairs(classes) do
            local procs = ns.seenProcs(who)
            local lit = 0
            for _, proc in ipairs(procs) do
                lit = lit + (ns.db.ignored[proc.spells[1]] and 0 or 1)
            end
            if #classes > 1 then
                heads[who] = heads[who] or newHead(who)
                heads[who]:SetPoint("TOPLEFT", 0, -y)
                heads[who].count:SetText(("%d of %d"):format(lit, #procs))
                heads[who].fold()
                y = y + HEAD
            end
            empty:SetShown(#classes == 1 and #procs == 0)
            for _, proc in ipairs(open[who] and procs or {}) do
                used = used + 1
                lines[used] = lines[used] or newProc()
                local line = lines[used]
                line.proc = proc
                line:SetPoint("TOPLEFT", 0, -y)
                line.icon:SetTexture(proc.texture)
                local away = who == ns.class and not proc.known
                line.icon:SetAlpha(away and 0.45 or 1)
                line.name:SetText(proc.name)
                line.away:SetShown(away)
                line:Show()
                y = y + LINE
            end
        end
        for i = used + 1, #lines do
            lines[i]:Hide()
        end
        on.content:SetHeight(math.max(y, start + LINE))
    end
    ns.kit.spells(on, "procs", "Also show when ready", "Spells the game never lights up.")
    ns.kit.spells(on, "lit", "Also show while on you", "A buff that means: press something now.")
end

-- Things to switch on and off, each with its picture: {key, sign, name, words that come with the mouse}. What is off is grey and
-- has no tick. Up to five in a row.
-- list: {setting, picture, name, words under the mouse, whether it is there now}. A function as the setting says which one it is now.
local function tiles(on, list)
    local shown = {}
    for _, one in ipairs(list) do
        if not (ns.lacks and ns.lacks[one[1]]) then
            shown[#shown + 1] = one
        end
    end
    local inRow = #shown > 5 and math.ceil(#shown / 2) or #shown
    local wide, HIGH = (on.content:GetWidth() + 8) / inRow, 78
    for i, one in ipairs(shown) do
        local key, tile = one[1], nil
        local function now()
            return type(key) == "function" and key() or key
        end
        local function get()
            return ns.saved[now()]
        end
        if key == now() then
            owns(on, key)
            specs[key] = {name = one[3]}
        end
        tile = button(on.content, one[3], wide - 8, HIGH, function()
            ns.db[now()] = not get()
            changed()
        end)
        local top = -on.y - 8
        local function put(at)
            tile:SetPoint("TOPLEFT", (at - 1) % inRow * wide, top - math.floor((at - 1) / inRow) * (HIGH + 8))
        end
        put(i)
        tile.label:ClearAllPoints()
        tile.label:SetPoint("BOTTOM", 0, 10)
        local picture = ns.picture(tile, one[2], 30)
        picture:SetPoint("TOP", 0, -11)
        local tick = ns.sign(tile, "check", 16, "lightblue")
        tick:SetPoint("TOPRIGHT", -5, -5)
        if one[4] then
            tile:HookScript("OnEnter", function()
                GameTooltip:SetOwner(tile, "ANCHOR_TOP")
                GameTooltip:SetText(one[4], 1, 1, 1, 1, true)
                GameTooltip:Show()
            end)
            tile:HookScript("OnLeave", function() GameTooltip:Hide() end)
        end
        index[#index + 1] = {name = one[3], hint = one[4], scroll = on.page, sheet = on, y = on.y, frame = tile}
        controls[#controls + 1] = function()
            local here = not one[5] or one[5]()
            tile:SetShown(here)
            if not here then
                return
            end
            local at = i
            for before = 1, i - 1 do -- closes up over those that aren't for this one
                at = at - (shown[before][5] and not shown[before][5]() and 1 or 0)
            end
            put(at)
            local lit = get()
            picture:SetDesaturated(not lit)
            picture:SetAlpha(lit and 1 or 0.4)
            tick:SetShown(lit)
            tile.label:SetTextColor(unpack(ns.COLORS[lit and "text" or "soft"]))
        end
    end
    on.y = on.y + math.ceil(#shown / inRow) * (HIGH + 8) + 8
    on.content:SetHeight(on.y)
end

-- What another part replaces has no switch here: the lines on top (Match info) and the game's frames (Player and target).
local function buildArena(on)
    tell(on, "All of this happens by itself in an arena and is undone when you leave.", true)
    heading(on, "What goes away")
    local list = {{"hideMap", "minimap", "Minimap", "Also in the waiting room."},
        {"hideChat", "chat", "Chat", "During the round. It comes back when you start typing."},
        {"hideMeter", "meter", "Damage", "It keeps counting in the background."},
        {"quietTooltip", "tooltip", "Tooltips", "Of players during the round. The others are smaller."},
        {"hideBuffs", "auras", "Buffs", "During the round. Point at the place to see them."},
        {"petNames", "pet", "Pet names", "And threat texts."},
        {"muteDialog", "calls", "Voices", "Your volume comes back after the match."}}
    if not ns.isOn("units") then
        list[8] = {"hideOwnFrame", "units", "Player frame", "The game's own. Your health is on the party frames."}
        list[9] = {"hideTargetAuras", "auras", "Target buffs", "The strongest one stays on its portrait."}
    end
    tiles(on, list)
end

-- On the page of what looks different there: what happens in arenas.
local function inArenas(on, key, words)
    if ns.forever then
        return
    end
    local note = tell(on, words, true)
    controls[#controls + 1] = function()
        note:SetText("In arenas: " .. (ns.db[key] and words or "the same as everywhere") .. " (PvP > Clean arenas)")
    end
end

-- A colour of your own in place of the one from the set.
local function swatch(on, role, name, hint)
    local pick = button(row(on, name, hint), "", 58, 26, function()
        local before = ns.saved.colors[role]
        local r, g, b = unpack(ns.COLORS[role])
        local function set(color)
            ns.saved.colors[role] = color
            ns.applyColors()
            refresh()
        end
        ColorPickerFrame:SetupColorPickerAndShow({r = r, g = g, b = b, hasOpacity = false,
            swatchFunc = function() set({ColorPickerFrame:GetColorRGB()}) end, cancelFunc = function() set(before) end})
        ColorPickerFrame:Raise()
    end)
    pick:SetPoint("RIGHT")
    controls[#controls + 1] = function() ns.tint(pick.fill, ns.COLORS[role]) end
end

-- Two health bars and a cast bar in the look and the colours that stand behind a choice.
local function drawBar(parent, width, height, y, color, full, look)
    local back = ns.block(parent, "dark", "BACKGROUND")
    back:SetSize(width, height)
    back:SetPoint("TOP", 0, y)
    local fill = parent:CreateTexture(nil, "ARTWORK")
    fill:SetTexture(ns.BARS[look] or "Interface\\Buttons\\WHITE8X8")
    fill:SetPoint("TOPLEFT", back)
    fill:SetSize(width * full, height)
    ns.tint(fill, color)
    return back
end
local function lookOf(look)
    return function(frame)
        local wide = frame:GetWidth() - 16
        drawBar(frame, wide, 18, -2, C_ClassColor.GetClassColor(ns.class) and {C_ClassColor.GetClassColor(ns.class):GetRGB()} or ns.COLORS.us, 0.8, look)
        drawBar(frame, wide, 14, -26, ns.COLORS.us, 0.55, look)
    end
end
local function colorsOf(name)
    return function(frame)
        local set, wide = ns.COLOR_SETS[name], frame:GetWidth() - 26
        for i, one in ipairs({{"target", "Target"}, {"low", "Low"}, {"cast", "Cast"}, {"fixed", "Can't kick"}}) do
            local back = drawBar(frame, wide, 14, -(i - 1) * 17, set[one[1]], 1)
            local word = ns.text(frame, 11, "dark")
            word:SetPoint("CENTER", back)
            word:SetText(one[2])
            if one[1] == "fixed" then
                word:SetTextColor(1, 1, 1)
            end
        end
    end
end

local function buildLook(on)
    slider(on, "glass", "Panel background", 0.3, 1, 0.05, percent)
    slider(on, "textSize", "Text size everywhere", 0.7, 1.5, 0.05, percent)
    choice(on, "font", "Font", "Changes after you reload the interface.", {{"game", "Game"}, {"manrope", "Manrope"}, {"narrow", "Narrow"}}, nil, 78)
    toggle(on, "ownFont", "One font everywhere", "Also uses your font in the game's own windows. Turning it off needs a reload.")
    pictures(on, "barLook", "Look of bars", "Health, power and cast bars. Changes after you reload the interface.",
        {{"flat", "Flat", lookOf("flat")}, {"soft", "Soft", lookOf("soft")}})
    pictures(on, "alertMotion", "Alert animation", "How icons for abilities, procs, crowd control and your pet appear. Point at one to see it.",
        {{"fade", "Fade", ns.scenes.comes("fade")}, {"pop", "Pop", ns.scenes.comes("pop")}, {"off", "None", ns.scenes.comes("off")}}, 58)
    toggle(on, "swipe", "Cooldown swipe", "The dark shade running round an icon. The number always stays.")
    heading(on, "Colours")
    owns(on, "colors", ns.applyColors)
    pictures(on, "colorSet", "Colour set", "Where a colour tells something, a sign or a word says the same.", {{"standard", "Standard", colorsOf("standard"), "Full colour vision"},
        {"redgreen", "Red-green blind", colorsOf("redgreen"), "Deutan and protan"}, {"blueyellow", "Blue-yellow blind", colorsOf("blueyellow"), "Tritan"},
        {"strong", "High contrast", colorsOf("strong"), "Bright on dark"}}, 66, function()
        ns.saved.colors = {}
        ns.applyColors()
        refresh()
    end)
    swatch(on, "target", "Your target", "Colour of the line around your target.")
    swatch(on, "low", "Low health", "Colour when you or a team mate is low on health.")
    swatch(on, "cast", "Enemy casts")
    swatch(on, "fixed", "Casts you can't interrupt", "These also have stripes.")
end

function elsewhere(on, name, hint, key, setting) -- setting: down to that one
    button(row(on, name, hint), "Show", 68, 26, function() ns.openPage(key, setting) end):SetPoint("RIGHT")
    table.remove(index)
end

-- A line that opens what lies below it. Returns the line, the words at its right end and the arrow.
local function opener(on, name, hint, click)
    local head = row(on, name, hint, 200)
    local words, arrow = ns.text(head, 13, "soft"), ns.sign(head, "play", 16, "soft")
    words:SetPoint("RIGHT", -32, 0)
    arrow:SetPoint("RIGHT", -6, 0)
    local over = ns.block(head, "raised", "BACKGROUND")
    over:SetAllPoints()
    over:Hide()
    head.cover = CreateFrame("Button", nil, head)
    head.cover:SetAllPoints()
    head.cover:SetScript("OnEnter", function() over:Show() end)
    head.cover:SetScript("OnLeave", function() over:Hide() end)
    head.cover:SetScript("OnClick", function()
        click()
        refresh()
    end)
    return head, words, arrow
end

-- What only few want to change, folded away below one line. Returns what its rows go on. said(): what the line says about it.
-- The search opens it.
local function fold(on, name, hint, said)
    local inner
    local head, words, arrow = opener(on, name, hint, function() inner.folded = not inner.folded end)
    inner = sheet(on.page)
    inner.view, inner.folded, inner.head = on.view, true, head
    controls[#controls + 1] = function()
        words:SetText(said())
        ns.setArrow(arrow, not inner.folded)
    end
    return inner
end

local WHEN = {{"never", "Never", "Nothing fades"}, {"city", "In cities", "Fades in cities and inns"}, {"rest", "Out of combat", "Fades out of combat"}}
local function buildCalm(on)
    local views, says = {}, nil
    for i, one in ipairs(ns.VIEWS) do
        views[i] = {one.value, one[1], one[3]}
    end
    pictures(on, "view", "How much you see", "One choice for the whole screen.", views, 58, nil,
        {now = ns.viewNow, set = ns.setView, can = function(value) return value ~= "own" or ns.saved.ownView ~= nil or ns.viewNow() == "own" end})
    says = tell(on, ns.VIEWS[1][2], true)
    controls[#controls + 1] = function()
        for _, one in ipairs(ns.VIEWS) do
            if one.value == ns.viewNow() then
                says:SetText(one[2])
            end
        end
    end
    local more = fold(on, "Fine-tune", "Change single things. The choice above is My own then.", function()
        for _, one in ipairs(WHEN) do
            if one[1] == ns.saved.fadeWhen then
                return one[3]
            end
        end
    end)
    choice(more, "fadeWhen", "Fade things", "Until you point at them.", WHEN, nil, 104)
    slider(more, "fadeTo", "How visible they stay", 0, 0.95, 0.05, percent)
    heading(more, "What fades")
    tiles(more, {{"fadeBars", "actionbars", "Action bars"}, {"fadeFrames", "units", "Frames"}, {"fadeMap", "minimap", "Minimap"}, {"fadeBuffs", "auras", "Buffs"}, {"fadeMeter", "meter", "Damage"}})
    tell(more, "Nothing fades in arenas and battlegrounds.", true)
    heading(more, "Only under the mouse")
    elsewhere(more, "Action bars", "Keybinds, the outer bars, bag bar and experience.", "actionbars")
    elsewhere(more, "Minimap", "Buttons, zone name and coordinates.", "minimap")
    elsewhere(more, "Chat", "Tabs, and when old messages fade.", "chat")
end

local CARDS
-- Big buttons with a picture that grows under the mouse. list: {sign, name, a few words, click, when it can't be used}.
local function doors(on, list, inRow, HIGH)
    local wide, big = (on.content:GetWidth() + 8) / inRow, HIGH > 110
    for i, one in ipairs(list) do
        local tile = button(on.content, one[2], wide - 8, HIGH, one[4])
        tile:SetPoint("TOPLEFT", (i - 1) % inRow * wide, -on.y - 8 - math.floor((i - 1) / inRow) * (HIGH + 8))
        tile.label:ClearAllPoints()
        tile.label:SetPoint("BOTTOM", 0, big and 38 or 31)
        local size = big and 44 or one[1] == "github" and 32 or 36
        local picture = one[1] == "github" and ns.sign(tile, "github", size) or ns.picture(tile, one[1], size)
        picture:SetPoint("CENTER", tile, "TOP", 0, big and -42 or -31)
        ns.grows(tile, function(scale) picture:SetSize(size * scale, size * scale) end)
        local words = ns.text(tile, 12, "soft")
        words:SetPoint("BOTTOM", 0, big and 18 or 12)
        words:SetText(one[3])
        if one[5] then
            controls[#controls + 1] = function() tile:SetAlpha(one[5]() and 0.4 or 1) end
        end
    end
    on.y = on.y + math.ceil(#list / inRow) * (HIGH + 8) + 8
    on.content:SetHeight(on.y)
end

local function beginSetup()
    if IsInInstance() or InCombatLockdown() then
        ns.tell("The setup can't start now", "Not in combat, arenas, battlegrounds or dungeons.")
        return
    end
    if window then
        window:Hide()
    end
    ns.setUp(true)
end

local function bindKeys()
    if ns.canUnlock() then
        window:Hide()
        window.binding = true
        QuickKeybindFrame:Show()
    end
end

local function busy()
    return not ns.canUnlock()
end

-- What the window opens on: what people come for, in their words, and how to find the rest.
local function buildOverview(on)
    local function to(key)
        return function() ns.openPage(key) end
    end
    doors(on, {
        {"eye", "See everything", "Preview: as in a fight", function()
            if not InCombatLockdown() then
                window:Hide()
            end
            ns.showPreview()
        end, InCombatLockdown},
        {"move", "Move things", "Edit mode: drag them", function()
            ns.setUnlocked(true)
            refresh()
        end, busy},
        {"macros", "Set your keys", "Point at a button, press a key", bindKeys, busy},
        {"calm", "See more or less", "All, balanced or minimal", to("calm")},
        {"look", "Change the look", "Font, colours and bars", to("look")},
        {"lists", "Make a macro", "Pick a spell and who it hits", to("macros")},
    }, 3, 130)
    on.y = on.y + 10
    local function know(sign, words)
        ns.picture(on.content, sign, 24):SetPoint("TOPLEFT", 4, -on.y - 6)
        local text = ns.text(on.content, 13, "soft")
        text:SetPoint("LEFT", on.content, "TOPLEFT", 42, -on.y - 18)
        text:SetText(words)
        on.y = on.y + 36
    end
    know("eye", "Click anything on your screen, and its settings open here.")
    know("search", "Looking for something? Type it into the search on the top left.")
    know("all_general", "The switch beside a name in the list turns that part on or off.")
    on.content:SetHeight(on.y)
end

-- Who made it, with the address to copy: no addon can open a browser.
local function newMaker(parent, words, size)
    local by = CreateFrame("Button", nil, parent)
    by.name = ns.text(by, size, "soft")
    by.name:SetPoint("LEFT")
    by.name:SetText(words)
    by.sign = ns.sign(by, "github", size + 2, "soft")
    by.sign:SetPoint("LEFT", by.name, "RIGHT", 6, 0)
    by:SetSize(by.name:GetStringWidth() + size + 8, 18)
    local function brighten(on)
        by.name:SetTextColor(unpack(ns.COLORS[on and "text" or "soft"]))
        ns.tint(by.sign, ns.COLORS[on and "text" or "soft"])
    end
    by:SetScript("OnEnter", function() brighten(true) end)
    by:SetScript("OnLeave", function() brighten(false) end)
    by:SetScript("OnClick", function() ns.copyText("https://github.com/wreckscode", 80) end)
    return by
end

local PROJECT = "https://github.com/wreckscode/slide"
local function buildAbout(on)
    local name = ns.brandName(on.content, 84)
    name:SetPoint("TOP", 0, -14)
    local version = ns.text(on.content, 14)
    version:SetPoint("TOP", 0, -112)
    version:SetText("Version " .. C_AddOns.GetAddOnMetadata("SlideUI", "Version") .. (ns.forever and " for WoW Forever" or " for Retail"))
    newMaker(on.content, "Made by wreckscode", 13):SetPoint("TOP", 0, -131)
    on.y = 162
    local function address(url)
        return function() ns.copyText(url, 80) end
    end
    doors(on, {
        {"everyday", "What's new", "In short", ns.news.show},
        {"help", "Help", "Copy address", address("https://slide.wreckscode.com/ui/help/")},
        {"all_screen", "Website", "Copy address", address("https://slide.wreckscode.com/")},
        {"github", "GitHub", "Copy address", address(PROJECT)},
        {"chat", "Mistake or wish", "Copy address", function() ns.report() end},
    }, 5, 100)
    on.y = on.y + 6
    local function line(sign, title, hint, label, width, click)
        local frame = row(on, title, hint, 144)
        ns.picture(frame, sign, 26):SetPoint("LEFT", 2, 0)
        frame.label:SetPoint("TOPLEFT", 44, -8)
        frame.note:SetPoint("TOPLEFT", 44, -28)
        button(frame, label, width, 26, click):SetPoint("RIGHT")
    end
    local after = toggle(on, "newsPop", "Show what's new after an update", "Once, in a small window when you log in.")
    ns.picture(after, "everyday", 26):SetPoint("LEFT", 2, 0)
    after.label:SetPoint("TOPLEFT", 44, -8)
    after.note:SetPoint("TOPLEFT", 44, -28)
    line("lists", "All changes", "Every version, every fix. Copies the address, to open in your browser.", "Copy", 78, address(ns.news.everything))
    line("calls", "Run the setup again", "The questions from your first login. Nothing changes until you agree.", "Start", 78, beginSetup)
    line("denied", "Turn off Slide UI", "Brings back everything as it was. Do this before you delete it.", "Turn off", 78, function()
        if IsInInstance() or InCombatLockdown() then
            ns.tell("Not possible right now", "Not in combat, arenas, battlegrounds or dungeons.")
            return
        end
        window:Hide()
        ns.askTurnOff()
    end)
end

local function buildProfiles(on)
    local width = on.content:GetWidth()
    local name, save
    local function add()
        local typed = name:GetText():trim()
        if typed ~= "" then
            ns.addProfile(typed)
            ns.finish(save, nil, "Saved")
        end
    end
    name = field(on, "Name of the new profile", width - 156, 0, 10, add)
    save = button(on.content, "Save as new", 146, 28, add)
    save:SetPoint("TOPRIGHT", 0, -10)
    on.y = 48
    if not ns.forever then
        switch(row(on, "One per specialization", "Remembers a profile for each specialization and switches with you."), ns.perSpec, ns.setPerSpec)
    end
    local rows, START, LINE, sure = {}, on.y + 10, 40, nil
    controls[#controls + 1] = function()
        local names = ns.profileNames()
        for i, profile in ipairs(names) do
            local line = rows[i]
            if not line then
                line = CreateFrame("Frame", nil, on.content)
                line:SetSize(width, LINE)
                line:SetPoint("TOPLEFT", 0, -START - (i - 1) * LINE)
                line.name = ns.text(line, 15)
                line.name:SetPoint("LEFT")
                line.use = button(line, "", 68, 26, function()
                    if line.profile ~= ns.profile() then
                        ns.useProfile(line.profile)
                    end
                end)
                line.use:SetPoint("RIGHT")
                line.out = iconed(button(line, "", 34, 26, function()
                    if sure == line.profile then
                        ns.deleteProfile(line.profile)
                        sure = nil
                    else
                        sure = line.profile
                    end
                    refresh()
                end), "trash", "Delete")
                line.out:SetPoint("RIGHT", -74, 0)
                rows[i] = line
            end
            local used = profile == ns.profile()
            line.profile = profile
            line.name:SetText(profile)
            light(line.use, used)
            line.use.label:SetText(used and "In use" or "Use")
            line.out:SetShown(ns.canDelete(profile))
            line.out.say(sure == profile and "check" or "trash", sure == profile and "Sure?" or "Delete")
            light(line.out, sure == profile, "gold")
            ns.tint(line.out.sign, ns.COLORS[sure == profile and "dark" or "text"])
            line:Show()
        end
        for i = #names + 1, #rows do
            rows[i]:Hide()
        end
        on.content:SetHeight(START + #names * LINE)
    end
end

local build, buildAll
local function buildShare(on)
    local width = on.content:GetWidth()
    local out = field(on, "Your settings as text", width - 156, 0, 10)
    local show = button(on.content, "Show text", 146, 28, function()
        out:SetText(ns.exportProfile())
        out:SetFocus()
        out:HighlightText()
    end)
    show:SetPoint("TOPRIGHT", 0, -10)
    out:SetScript("OnKeyDown", function(_, key)
        if key == "C" and IsControlKeyDown() then
            ns.finish(show, nil, "Copied")
        end
    end)
    local note = ns.text(on.content, 12, "soft")
    note:SetPoint("TOPLEFT", 0, -44)
    note:SetText("Click Show text, then copy it with Ctrl+C.")
    local from, import
    local function take()
        buildAll() -- the sliders know what is allowed
        local settings = ns.readProfile(from:GetText())
        if settings then
            ns.addProfile("Imported", settings)
            ns.finish(import, nil, "Imported")
        else
            from:SetText("")
            from.hint:SetText("That is no profile of Slide UI")
        end
    end
    from = field(on, "Paste a text here", width - 156, 0, 72, take)
    import = button(on.content, "Import as new", 146, 28, take)
    import:SetPoint("TOPRIGHT", 0, -72)
    on.content:SetHeight(110)
end

-- One list at a time, chosen on top. Rows are bound to a place in the list, as it grows and shrinks.
-- A list of spells on the page of what it is about, at its end: it unfolds below its line. Each has one page, from anywhere else
-- kit.elsewhere leads there. What comes from us has a switch, so it can be found again. What you added yourself has a cross.
local function spells(from, key, name, hint)
    local mine, unfolded = nil, false
    for _, list in ipairs(ns.LISTS) do
        mine = list.key == key and list or mine
    end
    local on = sheet(from.page)
    on.view = from.view
    local width = on.content:GetWidth()
    local head, many, arrow = opener(on, name, hint, function() unfolded = not unfolded end)
    head.list = key
    index[#index].words = "spell spells list add remove own " .. mine.name
    index[#index].unfold = function() unfolded = true end
    local body = CreateFrame("Frame", nil, on.content)
    body:SetSize(width, 1)
    body:SetPoint("TOPLEFT", 0, -on.y)
    local START, LINE = 46, 34
    local rows, edit, more, reset = {}, nil, nil, nil
    local function add()
        local typed = edit:GetText():trim()
        local info = typed ~= "" and C_Spell.GetSpellInfo(tonumber(typed) or typed)
        edit:SetText("")
        if info then
            ns.setSpell(key, info.spellID, true)
            edit:ClearFocus()
            changed()
            ns.finish(more, nil, "Added")
        else
            edit.hint:SetText("No such spell")
        end
    end
    edit = field({content = body}, "Spell ID, or the name of one of your spells", width - 84, 0, 10, add)
    more = iconed(button(body, "", 34, 28, add), "add", "Add")
    more:SetPoint("TOPRIGHT", -40, -10)
    reset = iconed(button(body, "", 34, 28, function()
        ns.resetSpells(key)
        changed()
        ns.finish(reset)
    end), "reload", "Reset the list")
    reset:SetPoint("TOPRIGHT", 0, -10)
    local function newSpell(i)
        local line = CreateFrame("Frame", nil, body)
        line:SetSize(width, LINE)
        line:SetPoint("TOPLEFT", 0, -START - (i - 1) * LINE)
        line.icon = line:CreateTexture(nil, "ARTWORK")
        line.icon:SetSize(24, 24)
        line.icon:SetPoint("LEFT")
        line.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        line.name = ns.text(line, 14)
        line.name:SetPoint("LEFT", 34, 0)
        line.number = ns.text(line, 12, "soft")
        line.number:SetPoint("RIGHT", -58, 0)
        line.on = switch(line, function() return ns.spells(key)[line.spell] == true end, function(value) ns.setSpell(key, line.spell, value) end)
        line.out = button(line, "", 26, 24, function()
            ns.setSpell(key, line.spell, false)
            changed()
        end)
        line.out:SetPoint("RIGHT")
        ns.closeSign(line.out, 16)
        return line
    end
    controls[#controls + 1] = function()
        local shows, ours, list, lit = ns.spells(key), {}, {}, 0
        for _, spell in ipairs(mine.spells) do
            ours[spell] = true
            list[#list + 1] = {id = spell, ours = true}
        end
        for spell in pairs(shows) do
            lit = lit + 1
            if not ours[spell] then
                list[#list + 1] = {id = spell}
            end
        end
        many:SetText(#list == 0 and "None yet" or lit == #list and tostring(lit) or lit .. " of " .. #list)
        ns.setArrow(arrow, unfolded)
        body:SetShown(unfolded)
        if not unfolded then
            on.content:SetHeight(on.y)
            return
        end
        for _, spell in ipairs(list) do
            spell.name = C_Spell.GetSpellName(spell.id) or "?"
        end
        table.sort(list, function(a, b)
            if a.ours ~= b.ours then
                return not a.ours
            end
            if a.name ~= b.name then
                return a.name < b.name
            end
            return a.id < b.id
        end)
        for i, spell in ipairs(list) do
            local line = rows[i] or newSpell(i)
            rows[i], line.spell = line, spell.id
            line.icon:SetTexture(C_Spell.GetSpellTexture(spell.id))
            line.name:SetText(spell.name)
            line.number:SetText(spell.id)
            line.on:SetShown(spell.ours == true)
            line.out:SetShown(not spell.ours)
            line.icon:SetAlpha(shows[spell.id] and 1 or 0.45)
            line.name:SetTextColor(unpack(ns.COLORS[shows[spell.id] and "text" or "soft"]))
            line:Show()
        end
        for i = #list + 1, #rows do
            rows[i]:Hide()
        end
        on.content:SetHeight(on.y + START + #list * LINE)
    end
end

-- Edit mode has a panel of its own, so the window is out of the way: which place to show, everything there by name, and what
-- the chosen one is. One group of names is open at a time.
local GROUPS = {
    {"Frames", {{"player", "Your health, power, buffs and debuffs."}, {"target", "Your target, with its cast."}, {"focus", "Your focus, only while you have one."}, {"party", ns.forever and "Your group." or "Your team in the arena."},
        {"raid", ns.forever and "Compact frames for raids of up to 40 players." or "Your team in a battleground."}, {"enemies", "The other team in the arena."}, {"versus", "Enemies in a battleground. Click to target."}, {"flag", "Who carries a flag. Click to target."}, {"say", "Tells your team who comes, and where."}}},
    {"Around you", {{"health", "Your own health near the middle."}, {"resource", ns.forever and "Combo points." or "Combo points, holy power, shards, runes."}, {"low", "Blinks when someone is low."}, {"control", "What holds you, and for how long."}, {"healerheld", "What holds your healer, and for how long."},
        {"cast", "What you cast."}, {"running", "Your big cooldowns that are running."}, {"guard", "Protection on you, and for how long."},
        {"buffs", "Short buffs you have right now."}, {"procs", "Spells of yours that light up."}, {"pet", "Your pet is dead or missing."},
        {"petheld", "Your pet is held or can't reach."}, {"combat", "When a fight starts and ends."}, {"nearby", "A player who can attack you."}, {"denied", "What you pressed is on cooldown."}, {"needs", "What is missing before the next fight."}}},
    {"Alerts", {{"setup", "What to press now, one icon at a time."}, {"kick", "Casts you can interrupt."}, {"peel", "Your healer needs help."}}},
    {"Match", {{"countdown", "Time until the gates open, and who is ready."},
        {"shuffle", "Rounds won and lost, dampening, and when the eyes come."}, {"healer", "Select the enemy healer, if the game doesn't tell."}, {"score", "Who wins the battleground, and when."}}},
    {"Screen", {{"minimap", "Minimap with its buttons."}, {"tooltip", "What the mouse is on."}, {"rolls", "Need or greed, and what you got."}, {"queue", "Time in the queue."}, {"dungeon", ns.forever and "Your time in a dungeon, the loot and its bosses." or "Your time in a dungeon, its bosses, and the Mythic+ timer."}, {"fps", "Frames per second and ping."}, {"experience", ns.forever and "How far to the next level." or "How far to the next level, your honor in a match."}, {"bags", "Your bags."}, {"bank", "Your bank."}}},
}
local LINE, HEAD, TOP, LOW = 24, 28, 92, 164
local editBar, reopen
-- What the panel of an element offers beside size, opacity and texts. The rest is on its page.
local QUICK = {
    player = {"playerLong", "playerIcon", "playerName", "playerFight", "playerHealth"}, target = {"targetLong", "targetIcon", "targetName", "targetHealth"}, focus = {"focusLong", "focusIcon", "focusName", "focusHealth"},
    party = {"partyLong", "partyName", "partyHealth"}, enemies = {"enemiesLong", "enemiesName", "enemiesHealth"},
    health = {"energy"}, low = {"lowPercent"}, control = {"controlSound"}, cast = {"castLong", "castHigh", "castName"},
    setup = {"trapSound"}, kick = {"kickSound"}, nearby = {"nearbySound", "nearbyWeak"}, pet = {"petSound"}, queue = {"queueSmall", "queueSound"}, procs = {"ignored"},
    fps = {"fpsClock"}, dungeon = {"dungeonBosses", "dungeonXP", "dungeonLoot", not ns.forever and "dungeonKey" or nil}, minimap = {"mapTools", "mapZone", "mapCoords"}, bags = {"bagsColumns", "bagsNew", "bagsBoxes", "bagsSort", "bagsOpen"}, bank = {"bankColumns"},
}

-- Everything edit mode can change as it was when it opened.
local was
local function keysOf(key)
    local keys = {}
    for _, ending in ipairs({"Scale", "Alpha", "Text"}) do
        keys[#keys + 1] = key .. ending
    end
    for _, one in ipairs(QUICK[key] or {}) do
        keys[#keys + 1] = one
    end
    return keys
end

local function remember()
    was = {values = {}, places = CopyTable(ns.saved.places)}
    for key in pairs(ns.moduleOf) do
        for _, one in ipairs(keysOf(key)) do
            was.values[one] = {ns.copy(ns.saved[one])}
        end
    end
end

local function samePlace(one, other)
    for i = 1, 4 do
        if not one or not other or one[i] ~= other[i] then
            return one == other
        end
    end
    return true
end

-- Lists are the same if they hold the same.
local function same(one, other)
    if type(one) ~= "table" or type(other) ~= "table" then
        return one == other
    end
    for key, value in pairs(one) do
        if other[key] ~= value then
            return false
        end
    end
    for key in pairs(other) do
        if one[key] == nil then
            return false
        end
    end
    return true
end

-- key: only that element, else all.
local isChanged, revert
function isChanged(key)
    for _, one in ipairs(key and keysOf(key) or {}) do
        if not same(ns.saved[one], was.values[one][1]) then
            return true
        end
    end
    if key then
        return not samePlace(ns.saved.places[key], was.places[key])
    end
    for other in pairs(ns.moduleOf) do
        if isChanged(other) then
            return true
        end
    end
    return false
end

function revert(key)
    if not key then
        for other in pairs(ns.moduleOf) do
            revert(other)
        end
        return
    end
    for _, one in ipairs(keysOf(key)) do
        ns.saved[one] = ns.copy(was.values[one][1])
    end
    ns.saved.places[key] = was.places[key] and CopyTable(was.places[key])
end

local function isDefault(key)
    for _, one in ipairs(keysOf(key)) do
        if not same(ns.saved[one], ns.DEFAULTS[one]) then
            return false
        end
    end
    return ns.saved.places[key] == nil
end

-- The panel beside what you clicked, as in the game's own edit mode.
local SMALL = 300
local oneBar, oneFor
local function smallRow(on, name, high)
    local frame = CreateFrame("Frame", nil, on)
    frame:SetSize(SMALL - 28, high or 34)
    frame:SetPoint("TOPLEFT", 0, -on.y)
    frame.label = ns.text(frame, 13)
    frame.label:SetPoint(high and "TOPLEFT" or "LEFT", 0, high and -6 or 0)
    frame.label:SetText(name)
    on.y = on.y + (high or 34)
    return frame
end

-- The procs of your class as icons, a click switches one off or on. What is off is grey and crossed out.
local function procIcons(on)
    local SIDE, IN_ROW = 38, 6
    local function mine()
        local list = {}
        for _, proc in ipairs(ns.seenProcs()) do
            list[#list + 1] = proc.known and proc or nil
        end
        return list
    end
    local count = #mine()
    if count == 0 then
        return
    end
    local frame = smallRow(on, "Click a spell to switch it off or on", 30 + math.ceil(count / IN_ROW) * (SIDE + 8))
    for i = 1, count do
        local icon = CreateFrame("Button", nil, frame)
        icon:SetSize(SIDE, SIDE)
        icon:SetPoint("TOPLEFT", (i - 1) % IN_ROW * (SIDE + 8), -28 - math.floor((i - 1) / IN_ROW) * (SIDE + 8))
        local art = ns.icon(icon, SIDE)
        art:SetAllPoints()
        local cross = ns.cross(art, SIDE)
        local proc
        icon:SetScript("OnClick", function()
            local off = not ns.db.ignored[proc.spells[1]] or nil
            for _, spell in ipairs(proc.spells) do
                ns.db.ignored[spell] = off
            end
            changed()
        end)
        icon:SetScript("OnEnter", function()
            GameTooltip:SetOwner(icon, "ANCHOR_TOP")
            GameTooltip:SetText(proc.name, 1, 1, 1)
            GameTooltip:Show()
        end)
        icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
        controls[#controls + 1] = function()
            proc = mine()[i]
            icon:SetShown(proc ~= nil)
            if proc then
                local off = ns.db.ignored[proc.spells[1]] == true
                art.texture:SetTexture(proc.texture)
                art.texture:SetDesaturated(off)
                art:SetAlpha(off and 0.6 or 1)
                cross:SetShown(off)
            end
        end
    end
end

local function smallSetting(on, key, spec)
    local function get() return ns.saved[key] end
    local function set(value) ns.db[key] = value end
    if spec.options then
        local frame, width = smallRow(on, spec.name, 58), (SMALL - 28 + 6) / #spec.options
        for i, option in ipairs(spec.options) do
            local pick = button(frame, option[2], width - 6, 26, function()
                set(option[1])
                changed()
                if spec.picked then
                    spec.picked(option[1])
                end
            end)
            pick:SetPoint("TOPLEFT", (i - 1) * width, -26)
            controls[#controls + 1] = function() light(pick, get() == option[1]) end
        end
    elseif spec.low then
        dial(smallRow(on, spec.name), get, set, spec.low, spec.high, spec.step, spec.format, 0, 104, 50)
    else
        switch(smallRow(on, spec.name), get, set)
    end
end

local function smallSettings(key)
    local on = CreateFrame("Frame", nil, oneBar)
    on.y = 0
    on:SetPoint("TOPLEFT", 14, -74)
    local module = ns.moduleOf[key]
    ns.fillPage(module)
    smallSetting(on, key .. "Scale", {name = "Size", low = 0.6, high = 2, step = 0.05, format = percent})
    if not SOLID[module] then
        smallSetting(on, key .. "Alpha", {name = "Opacity", low = 0.2, high = 1, step = 0.05, format = percent})
    end
    if not WORDLESS[module] then
        smallSetting(on, key .. "Text", {name = "Text size", low = 0.7, high = 1.5, step = 0.05, format = percent})
    end
    for _, one in ipairs(QUICK[key] or {}) do
        if one == "ignored" then
            procIcons(on)
        elseif specs[one] then -- some only exist for some classes
            smallSetting(on, one, specs[one])
        end
    end
    on:SetSize(SMALL - 28, on.y)
    return on
end

local function newOneBar()
    oneBar = ns.box(CreateFrame("Frame", "SlideUIEditOne", UIParent), "panel")
    oneBar:SetSize(SMALL, 200)
    oneBar:SetFrameStrata("DIALOG")
    oneBar:EnableMouse(true)
    ns.draggable(oneBar, function(point, x, y)
        oneBar:ClearAllPoints()
        oneBar:SetPoint(point, x, y)
    end)
    oneBar.name, oneBar.what, oneBar.settings = ns.text(oneBar, 17), ns.text(oneBar, 12, "soft"), {}
    oneBar.name:SetPoint("TOPLEFT", 14, -17)
    oneBar.what:SetPoint("TOPLEFT", 14, -44)
    ns.closeSign(button(oneBar, "", 28, 28, function() ns.select(nil) end)):SetPoint("TOPRIGHT", -12, -12)
    local hint = ns.text(oneBar, 12, "soft")
    hint:SetPoint("BOTTOMLEFT", 14, 88)
    hint:SetWidth(SMALL - 28)
    hint:SetJustifyH("LEFT")
    hint:SetWordWrap(true)
    hint:SetText("Drag to move, mouse wheel to resize. Arrow keys: 1 px, with Shift 10 px.")
    local back, fresh
    back = button(oneBar, "Revert changes", 133, 28, function()
        revert(ns.selected())
        ns.placeAll()
        changed()
        ns.finish(back)
    end)
    back:SetPoint("BOTTOMLEFT", 14, 50)
    fresh = button(oneBar, "Reset to default", 133, 28, function()
        local key = ns.selected()
        for _, one in ipairs(keysOf(key)) do
            ns.saved[one] = ns.copy(ns.DEFAULTS[one])
        end
        ns.resetPlace(key)
        changed()
        ns.finish(fresh)
    end)
    fresh:SetPoint("BOTTOMRIGHT", -14, 50)
    function oneBar.showButtons()
        local key = ns.selected()
        ns.usable(back, key ~= nil and isChanged(key) == true)
        ns.usable(fresh, key ~= nil and not isDefault(key))
    end
    controls[#controls + 1] = oneBar.showButtons
    button(oneBar, "More settings", SMALL - 28, 28, function()
        local key = ns.selected()
        ns.setUnlocked(false)
        ns.openPart(key)
    end):SetPoint("BOTTOMLEFT", 14, 14)
end

-- On the side with more room, never on the list.
local function putBeside(frame)
    local wide, high = UIParent:GetWidth(), UIParent:GetHeight()
    local left, bottom, width, height = frame:GetRect()
    local x = left + width / 2 > wide / 2 and left - 20 - SMALL or left + width + 20
    x = math.max(10, math.min(x, wide - SMALL - 10))
    local listLeft, _, listWide = editBar:GetRect()
    if x + SMALL > listLeft - 10 and x < listLeft + listWide + 10 then
        x = listLeft > wide / 2 and listLeft - 10 - SMALL or listLeft + listWide + 10
    end
    oneBar:ClearAllPoints()
    oneBar:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, math.max(oneBar:GetHeight() + 10, math.min(bottom + height, high - 10)))
end

local function showOne(key, name, what)
    if not key then
        if oneBar then
            oneBar:Hide()
        end
        oneFor = nil
        return
    end
    if key == oneFor then
        oneBar.showButtons()
        return
    end
    oneFor = key
    if not oneBar then
        newOneBar()
    end
    local all = oneBar.settings
    local new = not all[key]
    all[key] = all[key] or smallSettings(key)
    for other, settings in pairs(all) do
        settings:SetShown(other == key)
    end
    oneBar.name:SetText(name)
    oneBar.what:SetText(what)
    oneBar:SetHeight(74 + all[key].y + 130)
    putBeside(ns.elementFrame(key))
    oneBar:Show()
    if new then
        refresh()
    end
end
local openGroup = 1

local function newEditBar()
    editBar = ns.box(CreateFrame("Frame", "SlideUIEdit", UIParent), "panel")
    editBar:SetSize(270, 500)
    editBar:SetPoint("RIGHT", -20, 0)
    editBar:SetFrameStrata("DIALOG")
    editBar:EnableMouse(true)
    ns.draggable(editBar, function(point, x, y)
        editBar:ClearAllPoints()
        editBar:SetPoint(point, x, y)
    end)
    local head = ns.text(editBar, 17)
    head:SetPoint("TOPLEFT", 14, -17)
    head:SetText("Edit mode")
    local done = button(editBar, "Done", 64, 28, function() ns.setUnlocked(false, true) end)
    done:SetPoint("TOPRIGHT", -12, -12)
    light(done, true)
    local x = 12
    for _, place in ipairs(ns.PLACES) do
        local pick = button(editBar, place[2], place[3], 26, function()
            ns.setEditPlace(place[1])
            refresh()
        end)
        if x + place[3] > editBar:GetWidth() - 12 then
            x, TOP = 12, TOP + 32 -- a second line, the names begin below it
        end
        pick:SetPoint("TOPLEFT", x, 40 - TOP)
        x = x + place[3] + 6
        controls[#controls + 1] = function() light(pick, ns.editPlace() == place[1]) end
    end

    local info = CreateFrame("Frame", nil, editBar)
    info:SetPoint("BOTTOMLEFT", 14, 0)
    info:SetPoint("BOTTOMRIGHT", -14, 0)
    info:SetHeight(LOW)
    local rule = ns.block(info, "edge")
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 0, -6)
    rule:SetPoint("TOPRIGHT", 0, -6)
    local name, what = ns.text(info, 15), ns.text(info, 12, "soft")
    name:SetPoint("TOPLEFT", 0, -18)
    what:SetPoint("TOPLEFT", 0, -40)
    what:SetWidth(242)
    what:SetJustifyH("LEFT")
    what:SetWordWrap(true)
    local undo = button(info, "Revert all changes", 242, 28, function()
        revert()
        ns.placeAll()
        changed()
    end)
    undo:SetPoint("BOTTOMLEFT", 0, 12)
    local pick = button(info, "Grid", 60, 26, function()
        ns.db.grid = not ns.saved.grid
        changed()
    end)
    pick:SetPoint("BOTTOMLEFT", 0, 48)
    controls[#controls + 1] = function() light(pick, ns.saved.grid) end

    local heads, lines, wasChosen = {}, {}, nil
    for i, group in ipairs(GROUPS) do
        local row = button(editBar, group[1], 246, HEAD - 2, function()
            openGroup = openGroup ~= i and i or nil
            ns.refreshEdit()
        end)
        row.count = ns.text(row, 12, "soft")
        row.count:SetPoint("RIGHT", -10, 0)
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", 10, 0)
        heads[i] = row
    end
    local function line(i)
        if not lines[i] then
            local row = CreateFrame("Button", nil, editBar)
            row:SetSize(246, LINE)
            row.back = ns.block(row, "raised", "BACKGROUND")
            row.back:SetAllPoints()
            row.mark = ns.block(row, "blue")
            row.mark:SetPoint("TOPLEFT")
            row.mark:SetPoint("BOTTOMLEFT")
            row.mark:SetWidth(3)
            row.label = ns.text(row, 13)
            row.label:SetPoint("LEFT", 18, 0)
            row:SetScript("OnClick", function() ns.select(row.key) end)
            row:SetScript("OnEnter", function() ns.hoverElement(row.key) end)
            row:SetScript("OnLeave", function() ns.hoverElement(nil) end)
            lines[i] = row
        end
        return lines[i]
    end
    function ns.refreshEdit()
        if not editBar:IsShown() then
            return
        end
        local there, chosen, over = ns.elements(), ns.selected(), ns.hovered()
        local shown, told, chosenText = over or chosen, nil, ""
        for i, group in ipairs(GROUPS) do
            for _, one in ipairs(group[2]) do
                if one[1] == chosen and chosen ~= wasChosen then
                    openGroup = i -- picked on the screen: its group opens
                end
                told = one[1] == shown and one[2] or told
                chosenText = one[1] == chosen and one[2] or chosenText
            end
        end
        wasChosen = chosen
        local y, used = TOP, 0
        for i, group in ipairs(GROUPS) do
            local count = 0
            for _, one in ipairs(group[2]) do
                count = count + (there[one[1]] and 1 or 0)
            end
            heads[i]:SetShown(count > 0)
            if count > 0 then
                heads[i]:SetPoint("TOPLEFT", 12, -y)
                heads[i].count:SetText(count)
                y = y + HEAD
                for _, one in ipairs(i == openGroup and group[2] or {}) do
                    if there[one[1]] then
                        used = used + 1
                        local row = line(used)
                        row.key = one[1]
                        row.label:SetText(there[one[1]])
                        row.label:SetTextColor(unpack(ns.COLORS[(one[1] == chosen or one[1] == over) and "text" or "soft"]))
                        row.back:SetShown(one[1] == chosen or one[1] == over)
                        row.mark:SetShown(one[1] == chosen)
                        row:SetPoint("TOPLEFT", 12, -y)
                        row:Show()
                        y = y + LINE
                    end
                end
            end
        end
        for i = used + 1, #lines do
            lines[i]:Hide()
        end
        editBar:SetHeight(y + LOW)
        name:SetText(shown and there[shown] or "Nothing chosen")
        what:SetText(shown and (told or "") or "Click something on the screen, or a name above.")
        ns.usable(undo, isChanged() == true)
        showOne(chosen, chosen and there[chosen], chosenText)
    end
    controls[#controls + 1] = ns.refreshEdit

    local ways = {LEFT = {-1, 0}, RIGHT = {1, 0}, UP = {0, 1}, DOWN = {0, -1}}
    editBar:EnableKeyboard(true)
    editBar:SetScript("OnKeyDown", function(_, key)
        if InCombatLockdown() then
            return
        end
        local way = ns.selected() and ways[key]
        editBar:SetPropagateKeyboardInput(not way and key ~= "ESCAPE")
        if way then
            ns.nudge(way[1], way[2])
        elseif key == "ESCAPE" and ns.selected() then
            ns.select(nil) -- first back to everything, then out
        elseif key == "ESCAPE" then
            ns.setUnlocked(false, true)
        end
    end)
end

function ns.refreshEdit() end -- until there is a panel

function ns.showEditBar(on, back)
    if not on then
        if editBar then
            editBar:Hide()
            showOne(nil)
        end
        if reopen and back and window then
            window:Show()
        end
        reopen = nil
        return
    end
    if not editBar then
        newEditBar()
    end
    if window and window:IsShown() then
        reopen = true
        window:Hide()
    end
    if not editBar:IsShown() or not was then
        remember()
    end
    editBar:Show()
    refresh()
end

ns.module({key = "queue", name = "Queues", label = "Time in the queue", text = "How long you have been waiting, below FPS and ping.", switches = {"queue"}, page = buildQueue})
ns.module({key = "health", name = "Health", text = "A health bar near the middle of the screen, and a warning at low health.", switches = {"health", "lowWarning"}, page = buildHealth})
ns.module({key = "calls", name = "Ability alerts", text = "An icon pops up with the ability you should press now.", switches = {"setup", "kick", "peel", "defend", "tranq", "cleanse", "lastStand", "stillReady"}, page = buildCalls,
    wanted = function() return ns.callSpells ~= nil end})
ns.module({key = "pet", name = "Pet", text = "Warns you when your pet is dead, missing or stunned.", switches = {"pet"}, start = function() ns.startPetHeld() end, page = buildPet,
    wanted = function() return ns.class == "HUNTER" or ns.class == "WARLOCK" or ns.class == "DEATHKNIGHT" end})
ns.module({key = "procs", name = "Procs", text = "An icon pops up when a spell of yours is free or stronger for a moment.", switches = {"procs"}, page = buildProcs})
ns.module({key = "arena", name = "Clean arenas", text = "Takes away what distracts you while you are in an arena.", page = buildArena,
    switches = {"hideMap", "hideChat", "hideMeter", "quietTooltip", "petNames", "muteDialog", "hideBuffs", "hideOwnFrame", "hideTargetAuras"}})
-- For the pages of modules that live in files of their own.
ns.kit = {sheet = sheet, pictures = pictures, order = order, each = each, eachSlider = eachSlider, eachChoice = eachChoice, eachTiles = eachTiles, views = views, elsewhere = elsewhere, changed = changed, refresh = refresh, tell = tell, tiles = tiles, inArenas = inArenas, control = function(control) controls[#controls + 1] = control end, spells = spells, owns = owns, switch = switch, heading = heading, row = row, button = button, iconed = iconed, toggle = toggle, dial = dial, slider = slider, choice = choice, percent = percent, pixels = kitPixels, sounds = SOUNDS}

CARDS = {
    overview = {name = "Overview", sign = "teleports", text = "What do you want to do?", page = buildOverview},
    look = {name = "Look", text = "Font, bar style, colours and how see-through the panels are.", page = buildLook},
    calm = {name = "Visibility", text = "See everything all the time, or only what you need right now.", page = buildCalm},
    about = {name = "About", text = "Version, help, the setup, and turning Slide UI off.", page = buildAbout},
    profiles = {name = "Profiles", text = "Save, switch, share and import versions of your settings.", page = buildProfiles},
    app = {name = "Slide Replay app", sign = "replay", text = "What the addon does for the app Slide Replay on your PC."},
    share = {name = "Export and import", text = "Copy your settings as text to share them, or paste someone else's.", page = buildShare},
    macrohelp = {name = "Macro syntax", sign = "lists", text = "For macros you write yourself: what the words mean, and examples to copy.", page = function(on) ns.macroHelp(on) end},
}
function ns.signOf(key)
    return CARDS[key] and CARDS[key].sign or key
end
-- The page such a one opens from. It has no line in the list.
local function above(key)
    return key == "macrohelp" and "macros" or nil
end

local function guests(key)
    local list = {}
    for _, guest in ipairs(GUESTS[key] or {}) do
        list[#list + 1] = abouts[guest]
    end
    return list
end

local function welcome(scroll, guest, place)
    local on = place or sheet(scroll)
    if guest.page then
        heading(on, guest.name)
    end
    if guest.key then
        switch(row(on, guest.label or guest.name, guest.text), function() return ns.isOn(guest.key) end, function(value) ns.setOn(guest.key, value) end)
        for i, entry in ipairs(index) do
            if entry.guest == guest then -- the search finds its switch in place of it
                index[#index].words = entry.name .. " " .. (entry.words or "")
                table.remove(index, i)
                break
            end
        end
    end
    if guest.page then
        guest.page(guest.key and on or sheet(scroll))
    end
end

-- For a page that wants a guest at a certain place and not at its end.
function ns.kit.seat(on, key)
    local scroll = on.page
    scroll.seated = scroll.seated or {}
    scroll.seated[key] = true
    if abouts[key] then
        welcome(scroll, abouts[key], on)
    end
end

local open
local unfolded -- the group in the list that is open
local function fill(scroll)
    if scroll.filled then
        return
    end
    scroll.filled = true
    if scroll.about.page then
        scroll.about.page(sheet(scroll))
    end
    for _, guest in ipairs(guests(scroll.key)) do
        if not (scroll.seated and scroll.seated[guest.key]) then
            welcome(scroll, guest)
        end
    end
    if PARTS[scroll.key] and #PARTS[scroll.key] > 0 then
        basics(sheet(scroll), scroll.key)
    end
    if #scroll.sheets == 0 then
        local on = sheet(scroll)
        local note = ns.text(on.content, 14, "soft")
        note:SetPoint("TOPLEFT", 0, -10)
        note:SetText("Nothing to set here. The switch is in the list on the left.")
        on.content:SetHeight(40)
    end
    if scroll.module then
        controls[#controls + 1] = function()
            local on = ns.isOn(scroll.key)
            for _, guest in ipairs(guests(scroll.key)) do
                on = on or ns.isOn(guest.key)
            end
            scroll.content:SetAlpha((on or ns.stands(scroll.key)) and 1 or 0.7)
        end
    end
end

function buildAll()
    for _, scroll in pairs(pages) do
        fill(scroll)
    end
end

-- For the panel in edit mode, which borrows from the pages.
function ns.fillPage(key)
    if not window then
        build()
    end
    fill(pages[HOST[key] or key])
end

-- What pages were called before, or what else people look for, so the search still finds them.
local ONCE = {overview = "help how start guide tutorial home", calm = "preset minimal everything hide show mouseover fade", clicks = "clique clickcasting heal healing mouseover hovercast bind mouse button wheel key", cursor = "mouse pointer find lost circle", about = "restart setup welcome first login reset uninstall remove disable turn off", calls = "calls weakauras hints notifications rotation press fewer more", blocks = "blocks", control = "cc and cooldowns middle of the screen stunned crowd control on me healer", guard = "middle of the screen", running = "cc and cooldowns middle of the screen your cooldowns", match = "match info middle of the screen", score = "battleground predict", foes = "battleground enemy list", enemies = "enemy frames", party = "player vs. player", raid = "battleground team", errors = "bugs lua", macros = "fading and macros", owned = "who has it alts", calm = "dimming resting city fade out of combat", bars = "fade fading bars", denied = "not ready yet cooldown", everyday = "buffs and loot auto accept",
    sorting = "frame order tab framesort healer tank first middle last", arena = "arena hide", queue = "queue", dungeon = "mythic plus m+ key keystone timer instance boss xp gold warpdeplete", flights = "flight taxi flight master gryphon wyvern", fps = "time clock ping queue buttons join shuffle blitz arena battleground dungeon raid group finder lfg", gear = "gear check", others = ns.forever and "zygor bigwigs guide arrow boss timers" or "zygor guide arrow", windows = "move scale resize game windows drag", spellqueue = "latency lag window key press early", look = "colour color blind colorblind deuteranopia protanopia tritanopia", app = "recording phone"}

local before -- what the last reset of a page took away
local results, search, nav

-- Away from the window it is hardly there, so what shows under it can be seen. Not before the mouse was on it once, not while you
-- type in it, and nothing changes while a mouse button is held.
local AWAY, PULLED, SLOWLY = 0.2, 0.12, 1.25 -- so it takes a second
local pulled, fresh = false, true
local function isTypedIn()
    local frame = GetCurrentKeyBoardFocus()
    while frame and frame ~= window do
        frame = not frame:IsForbidden() and frame:GetParent() or nil
    end
    return frame ~= nil
end
local function fitSight()
    if pulled or IsMouseButtonDown() then
        return
    end
    local here = ns.readable(window:IsMouseOver()) == true
    fresh = fresh and not here
    if here or fresh or isTypedIn() then
        ns.glide(window, 1)
    else
        ns.glide(window, AWAY, SLOWLY)
    end
end

function open(key)
    fresh = true
    key = HOST[key] or key
    local scroll = pages[key]
    if above(key) then
        scroll.line, scroll.group = pages[above(key)].line, pages[above(key)].group
    end
    ns.setSign(window.badge, scroll.about.sign or key)
    current, before, ns.page, unfolded = key, nil, key, scroll.group
    for _, other in pairs(pages) do
        other:SetShown(other == scroll)
    end
    results:Hide()
    fill(scroll)
    window.title:SetText(scroll.about.name)
    window.note:SetText(scroll.about.text)
    refresh()
    nav.arrange()
    nav.reach(scroll.line)
    if ns.isShowing() then
        ns.goTo(key)
        ns.apply()
    end
end

function showZones()
    local place = select(2, IsInInstance())
    local on = window ~= nil and window:IsShown() and not results:IsShown() and not InCombatLockdown() and place ~= "arena" and place ~= "pvp"
        and pages[current] and pages[current].chosen
    xpcall(ns.showZones, geterrorhandler(), on and current or nil, on and on() or nil)
end

-- The search looks at names, hints, choices and the page they are on. Every word has to be there, or what is meant by it: what
-- somebody types on the left, the words we have for it on the right. The first letters are enough.
local MEANT = {transparency = "opacity|see-through", transparent = "opacity|see-through", alpha = "opacity", dim = "fade", dimming = "fade", invisible = "hide|fade", scale = "size", bigger = "size", smaller = "size", font = "text",
    clock = "time", timestamp = "time", bg = "battleground", bgs = "battleground", cc = "control", stun = "control", move = "position", unlock = "position", anchor = "position", drag = "position", kick = "interrupt",
    castbar = "cast bar", hotkey = "key", hotkeys = "key", binding = "key", bindings = "key", absorb = "shield", dispel = "debuffs", hp = "health", life = "health", cd = "cooldown", cds = "cooldown", rested = "experience", xp = "experience",
    aggro = "threat|attacks", dps = "damage meter", details = "damage meter", recount = "damage meter", skada = "damage meter", sarena = "arena frames", gladius = "arena frames", bartender = "action bar", dominos = "action bar",
    plater = "nameplates", platynator = "nameplates", weakauras = "alerts", omnibar = "interrupt", bagnon = "bags", adibags = "bags", baganator = "bags", auctionator = "auction", mapster = "world map", prat = "chat", clique = "click casting",
    healbot = "click casting", vuhdo = "raid frames|click casting", grid = "raid frames", cell = "raid frames", talents = "best players", loadout = "best players", debuff = "debuffs", dots = "debuffs", nameplate = "nameplates",
    map = "minimap", color = "colour", colors = "colour", theme = "colour|look", skin = "look", dark = "background", border = "look", texture = "look of bars", animation = "alert animation", animate = "alert animation", animated = "alert animation",
    motion = "alert animation", transition = "alert animation", audio = "sound", mute = "sound|volume", warning = "alert", notification = "alert", inventory = "bags", vendor = "merchant", junk = "grey", ah = "auction", stacks = "charges",
    enemies = "enemy", friends = "friend", friendly = "friend", teammate = "team mate", coords = "coordinates", ilvl = "item level", dr = "dr", diminishing = "dr", portrait = "icon", range = "range|distance", zoom = "zoom", spacing = "space between", padding = "space between",
    disable = "turn off|hide", uninstall = "turn off", lag = "latency", ms = "latency|ping", combat = "combat|fight", raidframes = "raid frames", minimal = "minimal", whisper = "whispers", percent = "health text", percentage = "health text", value = "health text|prices"}
-- What else a setting is looked for by, for those whose own words don't say it.
local ALSO = {["Alert animation"] = "animations effects appear disappear pop up flash blink speed procs", ["Fade things"] = "opacity hide out of combat", ["How visible they stay"] = "opacity amount", ["Look of bars"] = "texture statusbar style gradient theme health bar",
    ["Cooldown swipe"] = "spiral clock dial darken countdown timer", ["Panel background"] = "opacity see-through dark window glass", ["Text size everywhere"] = "font bigger smaller", ["Colour set"] = "theme colours", ["Camera distance"] = "zoom max", ["Render scale"] = "performance graphics", ["Spell effects"] = "particle density performance graphics fps",
    ["Damage numbers"] = "floating scrolling combat text", ["Nameplate range"] = "distance", ["Keybinds on the buttons"] = "hotkeys keybindings text", ["Names of macros"] = "macro text", ["Glow on the spell to press now"] = "highlight proc", ["Hide bag bar and experience"] = "xp micro bagbar",
    ["Slide UI look for the rest"] = "micro menu tracker objectives skin", ["Order of the bars"] = "layout rows position setup standard twelve button mouse switch change", ["Charges of a spell"] = "stacks count", ["Auto repair"] = "vendor armor durability", ["Sell junk"] = "vendor trash gray autosell", ["Faster loot"] = "autoloot auto quick",
    ["Easy delete"] = "destroy confirm item", ["Auto quests"] = "accept turn in", ["Skip dialogs"] = "gossip npc talk", ["Skip cinematics"] = "movie cutscene video", ["Auto accept"] = "invite summon resurrect party", ["Hide errors"] = "text out of range not ready", ["No screen glow"] = "bloom death effect",
    ["Teleports"] = "portals dungeon", ["Show the time"] = "timestamps", ["Shorter and calmer"] = "filter spam clean", ["Whispers go to"] = "tabs dm private", ["Friends button"] = "social battle.net", ["Show buttons"] = "addon icons", ["Rotate minimap"] = "turn north", ["Show zone name"] = "location area",
    ["Health text"] = "numbers percent hp value", ["Icon"] = "portrait face", ["Your debuffs"] = "dots auras", ["Your interrupt"] = "kick counter silence cast bar", ["Out of range"] = "distance opacity", ["Dispel"] = "cleanse decurse magic curse poison disease", ["Roles"] = "tank healer icon", ["Boss debuffs"] = "auras mechanics",
    ["Who attacks a team mate"] = "targeted threat focus", ["DR icons"] = "diminishing returns", ["DR"] = "diminishing returns", ["Smart Tab targeting"] = "tabtarget next enemy", ["Flag carriers"] = "fc efc", ["Calls"] = "inc incoming", ["Auto release"] = "spirit ghost graveyard",
    ["Bag slots per row"] = "columns width", ["Bank slots per row"] = "columns width", ["Sort bags automatically"] = "cleanup order", ["Auction prices"] = "value worth", ["Show who has it"] = "count warband", ["One per specialization"] = "spec character switch", ["Export and import"] = "share string copy backup",
    ["Run the setup again"] = "wizard install", ["Position"] = "place lock", ["Size"] = "scale bigger smaller large small", ["Width"] = "size wide long", ["Height"] = "size high tall", ["Show focus, mana or energy"] = "resource power", ["Short numbers"] = "format abbreviate",
    ["Time in the queue"] = "timer wait", ["Class icon"] = "friendly", ["Your target"] = "highlight arrow border", ["Low health warning"] = "screen flash red", ["Spell name"] = "text", ["Seconds left"] = "timer text"}
-- They say nothing about what is looked for.
local IDLE = {the = true, a = true, an = true, to = true, ["and"] = true, ["or"] = true, of = true, how = true, i = true, my = true, can = true, ["do"] = true, does = true, is = true, where = true, change = true, setting = true, settings = true, option = true, options = true}
local EVERYWHERE = {Size = true, Opacity = true, ["Text size"] = true, Position = true} -- on so many pages that they come last
local MOST = 60

-- The word without its ending: animations, fading, colored.
local function stem(word)
    for _, ending in ipairs(#word > 4 and {"ing", "ies", "ed", "s"} or {}) do
        if #word - #ending > 2 and word:sub(-#ending) == ending and word:sub(-2) ~= "ss" then
            return word:sub(1, -#ending - 1)
        end
    end
    return word
end

-- Whether one letter too many, too few, wrong or in the wrong place makes one word of the other.
local function isTypo(a, b)
    if math.abs(#a - #b) > 1 then
        return false
    end
    local from = 1
    while from <= #a and a:byte(from) == b:byte(from) do
        from = from + 1
    end
    return a:sub(from + 1) == b:sub(from + 1) or a:sub(from + 1) == b:sub(from) or a:sub(from) == b:sub(from + 1)
        or a:sub(from + 2) == b:sub(from + 2) and a:sub(from, from) == b:sub(from + 1, from + 1) and a:sub(from + 1, from + 1) == b:sub(from, from)
end

local function starts(text, word) -- at the beginning of any word in it
    return (" " .. text):find("[ %(/%-]" .. word:gsub("%p", "%%%0")) ~= nil
end

-- How far an entry is from a word: 0 is its name, nil not at all.
local function away(entry, word, meant)
    if starts(entry.low, word) then
        return entry.low:find(word, 1, true) == 1 and 0 or 1
    end
    for _, other in ipairs(meant) do
        if starts(entry.low, other) then
            return entry.low == other and 1 or 2
        end
    end
    if starts(entry.also, word) then
        return 2.5
    elseif entry.low:find(word, 1, true) then
        return 3
    end
    for _, other in ipairs(meant) do
        if starts(entry.also, other) then
            return 3.5
        end
    end
    if entry.all:find(word, 1, true) then
        return 4
    end
    for _, other in ipairs(meant) do
        if entry.all:find(other, 1, true) then
            return 4.5
        end
    end
end

local known -- [word] = true: all there is to find, for what is mistyped
local function prepareSearch()
    known = known or {}
    for _, entry in ipairs(index) do
        if not entry.all then
            entry.low, entry.also = entry.name:lower(), ((entry.words or "") .. " " .. (ALSO[entry.name] or "")):lower()
            entry.all = table.concat({entry.low, entry.hint or "", entry.also, entry.scroll.about.name, entry.scroll.group}, " "):lower()
            for word in entry.all:gmatch("%a%a%a%a+") do
                known[word] = true
            end
        end
    end
    for word in pairs(MEANT) do
        known[word] = true
    end
end

local function meaningOf(word)
    local list, short = {}, stem(word)
    if short ~= word then
        list[1] = short
    end
    for typed, words in pairs(MEANT) do
        if typed == word or typed == short or #word > 3 and typed:find(word, 1, true) == 1 then
            for one in words:gmatch("[^|]+") do
                list[#list + 1] = one
            end
        end
    end
    return list
end

-- Returns what fits best first, and whether every word was found. If nothing has them all: what has the most.
local function find(typed)
    prepareSearch()
    local words, found, most = {}, {}, 1
    for word in typed:lower():gmatch("%S+") do
        words[#words + 1] = not IDLE[word] and {word, meaningOf(word)} or nil
    end
    if #words == 0 then
        words[1] = {typed:lower(), {}}
    end
    local whole = ""
    for _, one in ipairs(words) do
        whole = whole .. (whole == "" and "" or " ") .. one[1]
    end
    for _, one in ipairs(words) do
        local there = false
        for _, entry in ipairs(index) do
            there = there or away(entry, one[1], one[2]) ~= nil
        end
        for word in pairs(not there and #one[1] > 3 and known or {}) do
            if isTypo(one[1], word) then
                one[2][#one[2] + 1] = word
                tAppendAll(one[2], meaningOf(word))
            end
        end
    end
    for place, entry in ipairs(index) do
        local fits, rank = 0, 0
        for _, one in ipairs(words) do
            local far = away(entry, one[1], one[2])
            fits, rank = fits + (far and 1 or 0), rank + (far or 0)
        end
        if fits >= most then
            if fits > most then
                most = fits
                wipe(found)
            end
            rank = rank + (entry.low == whole and -2 or entry.low:find(whole, 1, true) and -1 or 0) + (EVERYWHERE[entry.name] and 1.5 or entry.frame and 0.25 or 0) + #entry.low * 0.004
            found[#found + 1] = {entry = entry, rank = rank, place = place}
        end
    end
    table.sort(found, function(a, b)
        if a.rank ~= b.rank then
            return a.rank < b.rank
        end
        return a.place < b.place
    end)
    return found, most == #words
end

-- To the page of a setting, down to it, and a light on it for a moment.
local function show(entry)
    search:SetText("")
    search:ClearFocus()
    entry.scroll.view = entry.sheet and entry.sheet.view or entry.scroll.view
    if entry.sheet and entry.sheet.folded then
        entry.sheet.folded = false
    end
    if entry.unfold then
        entry.unfold()
    end
    open(entry.scroll.key)
    if entry.frame then
        entry.scroll:SetVerticalScroll(math.max(0, entry.sheet.top + entry.y - (entry.unfold and 5 or 2) * ROW)) -- a long list may start lower
        layout()
        if not entry.light then
            entry.light = ns.block(entry.frame, "lightblue", "BACKGROUND")
            entry.light:SetPoint("TOPLEFT", -10, -4)
            entry.light:SetPoint("BOTTOMLEFT", -10, 4)
            entry.light:SetWidth(4)
        end
        entry.light:Show()
        C_Timer.After(3, function() entry.light:Hide() end)
    end
end

local function newResults()
    results = page("results")
    pages.results = nil
    results:Hide()
    local lines, found, all = {}, {}, true
    local LINE = 46
    local function layoutResults()
        results.content:SetHeight(math.max(math.min(#found, MOST) * LINE, 1))
        results.fitBar(results.content:GetHeight())
    end
    results:SetScript("OnMouseWheel", function(_, delta)
        results:SetVerticalScroll(math.max(0, results:GetVerticalScroll() - delta * LINE))
        layoutResults()
    end)
    local function look()
        local typed = search:GetText():trim()
        if typed == "" then
            if results:IsShown() then
                open(current)
            end
            return
        end
        buildAll()
        refresh()
        for _, scroll in pairs(pages) do
            scroll:Hide()
        end
        found, all = find(typed)
        for i = 1, math.min(#found, MOST) do
            local line = lines[i]
            if not line then
                line = CreateFrame("Button", nil, results.content)
                line:SetSize(results.content:GetWidth(), LINE)
                line:SetPoint("TOPLEFT", 0, -(i - 1) * LINE)
                local over = ns.block(line, "raised", "BACKGROUND")
                over:SetAllPoints()
                over:Hide()
                line.name, line.where = ns.text(line, 15), ns.text(line, 12, "soft")
                line.sign = ns.picture(line, "look", 26)
                line.sign:SetPoint("LEFT", 10, 0)
                line.name:SetPoint("TOPLEFT", 50, -7)
                line.where:SetPoint("TOPLEFT", 50, -26)
                line:SetScript("OnEnter", function() over:Show() end)
                line:SetScript("OnLeave", function() over:Hide() end)
                line:SetScript("OnClick", function() show(line.entry) end)
                lines[i] = line
            end
            local entry = found[i].entry
            line.entry = entry
            ns.setSign(line.sign, entry.scroll.about.sign or entry.scroll.key)
            line.name:SetText(entry.name)
            line.where:SetText((entry.scroll.group ~= "" and entry.scroll.group .. "  /  " or "") .. entry.scroll.about.name)
            line:Show()
        end
        for i = #found + 1, #lines do
            lines[i]:Hide()
        end
        window.title:SetText("Search")
        ns.setSign(window.badge, "search")
        window.note:SetText(#found == 0 and "Nothing found." or not all and "Nothing has all of these words. The closest:" or #found == 1 and "1 result" or #found .. " results")
        results:SetVerticalScroll(0)
        results:Show()
        layoutResults()
        showZones()
    end
    search = field({content = window}, "Search", SIDE - 36, 18, 64, function()
        if found[1] and results:IsShown() then
            show(found[1].entry)
        end
    end)
    search:HookScript("OnTextChanged", look)
    search:SetPoint("TOPLEFT", 32, 0)
    search.hint:SetPoint("LEFT", 33, 0)
    ns.sign(search:GetParent(), "search", 16, "soft"):SetPoint("LEFT", 9, 0)
    search:SetScript("OnEscapePressed", function()
        search:SetText("")
        search:ClearFocus()
    end)
end

-- All settings of the page as they were delivered. What is switched on, profiles and spell lists stay.
local function resetPage()
    local scroll = pages[current]
    if before then
        for key, value in pairs(before.keys) do
            ns.saved[key] = value[1]
        end
        ns.saved.places = before.places
        before = nil
    else
        fill(scroll)
        before = {keys = {}, places = CopyTable(ns.saved.places)}
        for key in pairs(scroll.keys) do
            before.keys[key] = {ns.saved[key]}
            ns.saved[key] = ns.copy(ns.DEFAULTS[key])
        end
        for key in pairs(scroll.places) do
            ns.saved.places[key] = nil
        end
    end
    ns.placeAll()
    for _, after in pairs(scroll.keys) do
        if after ~= true then
            after()
        end
    end
    changed()
end

function build()
    window = ns.box(CreateFrame("Frame", "SlideUIWindow", UIParent), "panel") -- with a colour of its own it isn't see-through
    window:SetSize(WIDTH, HEIGHT)
    -- To the right, so the pet and proc icons in the middle can be seen.
    window:SetPoint("RIGHT", -10, 0)
    window:SetFrameStrata("DIALOG")
    window:EnableMouse(true)
    ns.appear(window)
    ns.draggable(window, function(point, x, y)
        window:ClearAllPoints()
        window:SetPoint(point, x / window:GetScale(), y / window:GetScale())
        ns.placeStrip()
    end)
    window:HookScript("OnDragStop", function() ns.placeStrip(true) end)
    window.loose = true
    -- With the interface at its largest the screen is lower than the window.
    window:HookScript("OnShow", function()
        window:SetScale(math.min(1, (UIParent:GetWidth() - 20) / WIDTH, (UIParent:GetHeight() - 20) / HEIGHT))
    end)
    window:SetClampedToScreen(false)
    ns.glide(window, 1)
    CreateFrame("Frame", nil, window):SetScript("OnUpdate", fitSight)
    window:HookScript("OnShow", function() fresh = true end)
    window:HookScript("OnShow", ns.freeMiddle)
    window:Hide()
    table.insert(UISpecialFrames, "SlideUIWindow")

    ns.brandName(window, 36):SetPoint("TOPLEFT", 18, -15)
    newMaker(window, "by wreckscode", 12):SetPoint("BOTTOMLEFT", 18, 11)
    local version = ns.text(window, 12, "soft")
    version:SetPoint("BOTTOMLEFT", 18, 32)
    version:SetText("Version " .. C_AddOns.GetAddOnMetadata("SlideUI", "Version"))
    local news = CreateFrame("Button", nil, window)
    news.name = ns.text(news, 12, "lightblue")
    news.name:SetPoint("LEFT")
    news.name:SetText("What's new")
    news.dot = ns.block(news, "lightblue") -- until you have looked
    news.dot:SetSize(6, 6)
    news.dot:SetPoint("LEFT", news.name, "RIGHT", 6, 0)
    news:SetSize(news.name:GetStringWidth() + 14, 18)
    news:SetPoint("LEFT", version, "RIGHT", 12, 0)
    news:SetScript("OnEnter", function() news.name:SetTextColor(unpack(ns.COLORS.text)) end)
    news:SetScript("OnLeave", function() news.name:SetTextColor(unpack(ns.COLORS.lightblue)) end)
    news:SetScript("OnClick", ns.news.show)
    controls[#controls + 1] = function() news.dot:SetShown(ns.news.unread()) end
    local line = ns.block(window, "edge")
    line:SetWidth(1)
    line:SetPoint("TOPLEFT", SIDE, -1)
    line:SetPoint("BOTTOMLEFT", SIDE, 1)
    window.badge = ns.picture(window, "look", 42)
    window.badge:SetPoint("TOPLEFT", SIDE + 24, -20)
    window.title = ns.headline(window, 21)
    window.title:SetPoint("TOPLEFT", SIDE + 80, -18)
    window.note = ns.text(window, 13, "soft")
    window.note:SetPoint("TOPLEFT", SIDE + 80, -47)
    window.note:SetWidth(WIDTH - SIDE - 104)
    window.note:SetJustifyH("LEFT")
    window.note:SetWordWrap(true)
    window.note:SetMaxLines(2)
    ns.closeSign(button(window, "", 26, 26, function() window:Hide() end)):SetPoint("TOPRIGHT", -24, -20)
    local reset
    reset = iconed(button(window, "", 26, 26, function()
        resetPage()
        ns.finish(reset)
    end), "reload", "Reset page")
    reset:SetPoint("TOPRIGHT", -58, -20)
    controls[#controls + 1] = function()
        local searching = results:IsShown()
        reset.say(before and "undo" or "reload", before and "Undo reset" or "Reset page")
        reset:SetShown(not searching and (next(pages[current].keys) or next(pages[current].places)) ~= nil)
    end

    newResults()
    nav = CreateFrame("ScrollFrame", nil, window)
    nav:SetPoint("TOPLEFT", 1, -TOP_LINE)
    nav:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", SIDE - 1, FOOT + 1)
    nav:EnableMouseWheel(true)
    local list = CreateFrame("Frame", nil, nav)
    list:SetSize(SIDE - 2, 1)
    nav:SetScrollChild(list)
    scrollBar(nav, 4)
    local LINE, HEAD = 28, ns.forever and 30 or 32 -- closed, everything fits without scrolling
    local function scrollTo(at)
        nav.fitBar(list:GetHeight(), at)
    end
    nav:SetScript("OnMouseWheel", function(_, delta) scrollTo(nav:GetVerticalScroll() - delta * 3 * LINE) end)
    -- So far that the line can be seen.
    function nav.reach(line)
        local at, seen = nav:GetVerticalScroll(), nav:GetHeight()
        if line.y < at + LINE then
            at = line.y - 2 * LINE
        elseif line.y + 2 * LINE > at + seen then
            at = line.y + 2 * LINE - seen
        end
        scrollTo(at)
    end
    local function newRow(sign, name, height, left, size, signSize)
        local frame = CreateFrame("Button", nil, list)
        frame:SetSize(SIDE - 2, height)
        frame.y = 0
        local icon = ns.picture(frame, sign, signSize)
        icon:SetPoint("CENTER", frame, "LEFT", left, 0)
        frame.label = ns.text(frame, size)
        frame.label:SetPoint("LEFT", left + 19, 0)
        frame.label:SetText(name)
        local over = ns.block(frame, "raised", "BACKGROUND")
        over:SetAllPoints()
        over:Hide()
        frame:SetScript("OnEnter", function() over:Show() end)
        frame:SetScript("OnLeave", function() over:Hide() end)
        return frame, icon
    end
    local function newHead(name, sign)
        local frame = newRow(sign, name, HEAD, 27, 15, 22)
        local arrow = ns.sign(frame, "play", 16, "soft")
        arrow:SetPoint("RIGHT", -18, 0)
        frame:SetScript("OnClick", function()
            unfolded = unfolded ~= name and name or nil
            nav.arrange()
            nav.reach(frame)
        end)
        function frame.fold()
            ns.setArrow(arrow, unfolded == name)
            frame.label:SetTextColor(unpack(ns.COLORS[(unfolded == name or pages[current].group == name) and "text" or "soft"]))
        end
        return frame
    end
    local function newLine(scroll, loose)
        local frame, icon = newRow(scroll.about.sign or scroll.key, SHORT[scroll.key] or scroll.about.name, loose and HEAD or LINE, loose and 27 or 40, loose and 15 or 13, loose and 22 or 18)
        frame:SetScript("OnClick", function()
            search:SetText("")
            open(scroll.key)
        end)
        local flip
        if scroll.module then
            flip = switch(frame, function() return ns.isOn(scroll.key) end, function(value) ns.setOn(scroll.key, value) end, true)
            flip:SetPoint("RIGHT", -14, 0)
        end
        local back, stroke = ns.block(frame, "deepblue", "BACKGROUND"), ns.stroke(frame, 206, frame:GetHeight() - 1)
        back:SetAllPoints()
        back:SetAlpha(0.6)
        stroke:SetPoint("LEFT")
        controls[#controls + 1] = function()
            local on = (current == scroll.key or above(current) == scroll.key) and not results:IsShown()
            local always = ns.stands(scroll.key)
            local away = scroll.module ~= nil and not ns.isOn(scroll.key) and not always
            if flip then
                flip:SetShown(not always)
            end
            back:SetShown(on)
            stroke:SetShown(on)
            icon.colored = not on -- white on the blue
            ns.setSign(icon, scroll.about.sign or scroll.key)
            frame.label:SetTextColor(unpack(ns.COLORS[on and "text" or "soft"]))
            icon:SetDesaturated(away)
            icon:SetAlpha(away and 0.45 or 1)
        end
        return frame
    end
    local modules, groups = {}, {}
    for key, card in pairs(CARDS) do
        abouts[key] = card
    end
    for _, module in ipairs(ns.modules()) do
        modules[module.key], abouts[module.key] = module, module
    end
    local function add(key, group)
        local scroll = page(key)
        scroll.key, scroll.group, scroll.about, scroll.module = key, group, modules[key] or CARDS[key], modules[key]
        index[#index + 1] = {name = scroll.about.name, hint = scroll.about.text, scroll = scroll, words = ONCE[key]}
        for _, guest in ipairs(GUESTS[key] or {}) do
            if abouts[guest] then
                index[#index + 1] = {name = abouts[guest].name, hint = abouts[guest].text, scroll = scroll, words = ONCE[guest], guest = abouts[guest]}
            end
        end
        scroll.line = newLine(scroll, group == "")
    end
    add(FIRST, "")
    for i, about in ipairs(PAGES) do
        local inside = {}
        for _, key in ipairs(about[3]) do
            if (CARDS[key] or modules[key]) and (key ~= "app" or ns.hasApp()) then
                inside[#inside + 1] = key
            end
        end
        groups[i] = {name = about[1], head = about[1] and newHead(about[1], about[2]), inside = inside}
        for _, key in ipairs(inside) do
            add(key, about[1] or "")
        end
    end
    for _, key in ipairs(LAST) do
        add(key, "")
    end
    if modules.macros then
        local help = page("macrohelp")
        help.key, help.about, help.group = "macrohelp", CARDS.macrohelp, pages.macros.group
        index[#index + 1] = {name = help.about.name, hint = help.about.text, scroll = help, words = "macro help guide write manual example"}
    end
    function nav.arrange()
        local y = 0
        local function put(line, shown)
            line:SetShown(shown)
            if shown then
                line.y = y
                line:SetPoint("TOPLEFT", 0, -y)
                y = y + line:GetHeight()
            end
        end
        put(pages[FIRST].line, true)
        y = y + 6
        for _, group in ipairs(groups) do
            local opened = not group.head or group.name == unfolded
            if group.head then
                group.head.fold()
                put(group.head, true)
            end
            for _, key in ipairs(group.inside) do
                put(pages[key].line, opened)
            end
            y = y + (opened and group.head and 8 or 0)
        end
        y = y + 14
        for _, key in ipairs(LAST) do
            put(pages[key].line, true)
        end
        list:SetHeight(y)
    end

    local rule = ns.block(window, "edge")
    rule:SetHeight(1)
    rule:SetPoint("BOTTOMLEFT", 1, FOOT)
    rule:SetPoint("BOTTOMRIGHT", -1, FOOT)
    local show = button(window, "Preview", 108, 30, function()
        if ns.isShowing() then
            ns.endPreview()
        else
            ns.goTo(current)
            ns.showPreview()
        end
    end)
    show:SetPoint("BOTTOMLEFT", SIDE + 24, 14)
    local move = button(window, "", 124, 30, function()
        ns.setUnlocked(not ns.isUnlocked())
        refresh()
    end)
    move:SetPoint("LEFT", show, "RIGHT", 10, 0)
    -- The game's own way to bind keys: point at a button and press one. The settings come back afterwards.
    local bind = button(window, "Quick keybind", 146, 30, bindKeys)
    bind:SetPoint("LEFT", move, "RIGHT", 10, 0)
    QuickKeybindFrame:HookScript("OnHide", function()
        if window.binding then
            window.binding = nil
            window:SetShown(not InCombatLockdown())
        end
    end)
    local eye, arrows, keys = ns.picture(show, "eye", 20), ns.picture(move, "move", 20), ns.picture(bind, "macros", 20)
    for icon, on in pairs({[eye] = show, [arrows] = move, [keys] = bind}) do
        icon:SetPoint("LEFT", 10, 0)
        on.label:SetPoint("CENTER", 11, 0)
    end
    controls[#controls + 1] = function()
        local on = ns.isShowing()
        light(show, on)
        ns.setSign(eye, on and "eye" or "arena")
        move.label:SetText(ns.canUnlock() and "Edit mode" or "Not now")
        bind:SetAlpha(ns.canUnlock() and 1 or 0.4)
    end
    local reload = button(window, "Reload to apply", 122, 30)
    ns.reloads(reload)
    reload:SetPoint("LEFT", bind, "RIGHT", 10, 0)
    light(reload, true)
    controls[#controls + 1] = function() reload:SetShown(ns.needsReload()) end
    window:HookScript("OnShow", function()
        ns.settingsUsed = true
        refresh()
        ns.placeStrip(true)
        ns.glowParts()
    end)
    window:SetScript("OnHide", function()
        search:SetText("")
        showZones()
        ns.browse(false)
        ns.placeStrip(true)
    end)
    CreateFrame("Frame", nil, window):SetScript("OnUpdate", function() ns.browse(true) end)
    open(FIRST)
end

-- Out of edit mode, to the page of a module.
function ns.openPage(key, setting)
    ns.setUnlocked(false)
    if not window then
        build()
    end
    window:Show()
    open(key)
    for _, entry in ipairs(setting and index or {}) do
        if entry.name == setting and entry.scroll == pages[key] then
            show(entry)
        end
    end
end

-- From a click in the preview: the page of that very thing.
function ns.openPart(key)
    if not window then
        build()
    end
    window:Show()
    local home = ns.moduleOf[key] or key
    home = HOST[home] or home
    if pages[home] then
        fill(pages[home])
        if pages[home].choose then
            pages[home].choose(key)
        end
        search:SetText("")
        open(home)
    end
end

-- While a zone is pulled, what lies behind the window can be seen.
function ns.seeThrough(on)
    if window then
        pulled = on
        ns.glide(window, on and PULLED or 1)
    end
end

function ns.refreshSettings()
    if window then
        refresh()
    end
end

function SlideUI_Open()
    if not ns.saved.welcomed and next(ns.saved.modules) == nil then
        ns.welcome(SlideUI_Open)
        return
    end
    if not window then
        build()
    end
    window:SetShown(not window:IsShown())
    local left, low, wide, high = ns.rectOf(window)
    if window:IsShown() and left and (left < 0 or low < 0 or left + wide > UIParent:GetWidth()) then -- pushed out of the way last time
        window:ClearAllPoints()
        window:SetPoint("BOTTOMLEFT", math.max(0, math.min(left, UIParent:GetWidth() - wide)), math.max(0, math.min(low, UIParent:GetHeight() - high)))
    end
end

-- In the game menu (Esc) below AddOns. The game builds its list alone, then the buttons further down make room: one of ours
-- added to that list would block Log Out and Exit Game.
local function menuButton()
    local button = CreateFrame("Button", nil, GameMenuFrame, "MainMenuFrameButtonTemplate")
    ns.menuButton = button
    ns.brandButton(button)
    button:SetScript("OnClick", function()
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION)
        if not InCombatLockdown() then
            HideUIPanel(GameMenuFrame)
        elseif not GameMenuFrame:IsProtected() then
            GameMenuFrame:Hide() -- the game's own way is closed to addons in fights
        end
        if not (window and window:IsShown()) then
            SlideUI_Open()
        end
    end)
    local function insert()
        local list, above = {}, nil
        for other in GameMenuFrame.buttonPool:EnumerateActive() do
            local point, relative, to, x, y = other:GetPoint(1)
            if point then
                list[#list + 1] = {button = other, point = point, relative = relative, to = to, x = x, y = y}
                if other:GetText() == ADDONS then
                    above = list[#list]
                end
            end
        end
        button:SetShown(above ~= nil)
        if not above then
            return
        end
        local height = above.button:GetHeight()
        button:SetSize(above.button:GetSize())
        button:ClearAllPoints()
        button:SetPoint(above.point, above.relative, above.to, above.x, above.y - height)
        for _, other in ipairs(list) do
            if other.y < above.y then
                other.button:SetPoint(other.point, other.relative, other.to, other.x, other.y - height)
            end
        end
        GameMenuFrame:SetHeight(GameMenuFrame:GetHeight() + height)
    end
    hooksecurefunc(GameMenuFrame, "Layout", insert)
    if GameMenuFrame:IsShown() then
        insert()
    end
end

function ns.registerSettings()
    local canvas = CreateFrame("Frame")
    canvas:Hide()
    local note = ns.text(canvas, 15)
    note:SetPoint("TOPLEFT", 16, -20)
    note:SetText("The settings have their own window. Type /slide or click here.")
    ns.gameButton(canvas, "Open settings", 150, 26, function()
        HideUIPanel(SettingsPanel)
        SlideUI_Open()
    end):SetPoint("TOPLEFT", 16, -52)
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(canvas, ns.NAME))
    menuButton()
    -- The former ones still work. The first of them was the guild finder, /guildfinder still opens that.
    SLASH_SLIDEUI1, SLASH_SLIDEUI2, SLASH_SLIDEUI3 = "/slide", unpack(ns.FORMER.commands)
    SlashCmdList.SLIDEUI = function(text)
        local word = text:trim():lower()
        if word == "test" or word == "test off" then
            ns.everything(word == "test")
            ns.reload()
        elseif word == "dummy" or word == "dummy off" then
            ns.setTesting(word == "dummy")
            ns.reload()
        elseif word == "preview" then
            ns.showPreview()
        elseif word == "new" then
            ns.news.show()
        elseif word == "setup" then
            beginSetup()
        elseif word == "errors" then
            ns.showErrors()
        elseif word == "report" then
            ns.report()
        elseif word == "cpu" then
            ns.sayCost()
        elseif word == "cpu parts" then
            ns.measureParts()
        elseif word == "phone" then
            ns.togglePhone()
            refresh()
            ns.tell("Phone alert", ns.isOn("phone") and "On" or "Off")
        else
            SlideUI_Open()
        end
    end
end
