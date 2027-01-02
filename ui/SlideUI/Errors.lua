-- Notes the errors of all addons instead of the game's window in the middle of the screen: a sign on the minimap, and a list to
-- copy. Early in the list of files, so it hears what goes wrong while the rest is read in. Kept in SlideUIProfiles.errors.
local _, ns = ...
local MOST, LOCALS = 60, 1500 -- how many are kept, letters of the local values
local session, list, byText = time(), {}, {} -- newest last
local seen, busy = 0, false -- seen: how many of this session you have looked at
local before = geterrorhandler()

local function plain(value)
    if type(value) == "nil" or issecretvalue(value) then
        return nil
    end
    return tostring(value)
end

local function fresh()
    local errors = {}
    for _, one in ipairs(list) do
        if one.session == session then
            errors[#errors + 1] = one
        end
    end
    return errors
end

local function showSign()
    if ns.updateSigns then
        ns.updateSigns()
    end
end

local function note(message, stack, locals)
    local known = byText[message]
    if known then
        for i = #list, 1, -1 do
            if list[i] == known then
                table.remove(list, i)
            end
        end
    end
    local one = {message = message, stack = plain(stack), locals = (plain(locals) or ""):sub(1, LOCALS), count = 1, time = time(), session = session}
    list[#list + 1], byText[message] = one, one
    if #list > MOST then
        byText[table.remove(list, 1).message] = nil
    end
    C_Timer.After(0, showSign)
end

-- The same one again only counts: some come with every frame.
local function again(message)
    local known = byText[message]
    if known and known.session == session then
        known.count, known.time = known.count + 1, time()
        return true
    end
    return false
end

local function grab(message)
    message = plain(message) or "An error whose text is secret"
    if busy or again(message) then
        return
    end
    busy = true
    local height = GetErrorCallstackHeight()
    local level = height and GetCallstackHeight() - height + 1 or 3
    note(message, debugstack(level), debuglocals(level, true))
    busy = false
end

local events = CreateFrame("Frame")
local function forbidden(event, addon, call)
    local message = ("%s: %s called %s"):format(event, plain(addon) or "?", plain(call) or "?")
    if not again(message) then
        note(message, debugstack(3))
    end
end
events:SetScript("OnEvent", function(_, event, first, second, stack, locals)
    if event ~= "SCRIPT_ERROR" then
        forbidden(event, first, second)
    else
        local message = plain(second) or "An error whose text is secret"
        if not again(message) then
            note(message, stack, locals)
        end
    end
end)

-- While BugGrabber runs it hears everything first, and two would only take it from each other.
if not BugGrabber then
    if C_ScriptErrors then -- the game's coming way
        events:RegisterEvent("SCRIPT_ERROR")
    else
        seterrorhandler(grab)
    end
end

function ns.errorSign()
    local errors, lines = fresh(), {}
    for i = #errors, math.max(#errors - 4, 1), -1 do
        lines[#lines + 1] = errors[i].message:gsub("Interface/AddOns/", ""):sub(1, 90)
    end
    local new = #errors - seen
    return new > 0 and (new == 1 and "1 addon error" or new .. " addon errors"), lines
end

local function whole(one)
    return ("%s   %dx\n%s\n%s"):format(date("%d.%m. %H:%M", one.time), one.count, one.message, one.stack or "")
end

-- What a report has to say anyway.
local function about()
    local language = GetLocale()
    return ("Slide UI %s, %s %s, %s, level %d%s"):format(C_AddOns.GetAddOnMetadata("SlideUI", "Version"), ns.forever and "WoW Forever" or "Retail",
        (GetBuildInfo()), ns.class, UnitLevel("player"), language == "enUS" and "" or ", " .. language)
end

-- The page for mistakes and wishes. Behind the # stands what it fills in by itself, packed: the line above and the last errors of
-- Slide UI, those of other addons are nobody's business there. A browser never sends that part of an address anywhere.
local PAGE, LAST, LONG, DAY = "https://slide.wreckscode.com/report/", 3, 900, 86400
function ns.report()
    local texts = {about()}
    for i = #list, 1, -1 do
        local one = list[i]
        if #texts <= LAST and time() - one.time < DAY and (one.message .. (one.stack or "")):find("SlideUI", 1, true) then
            texts[#texts + 1] = whole(one):gsub("Interface/AddOns/", ""):sub(1, LONG)
        end
    end
    local packed = C_EncodingUtil.EncodeBase64(C_EncodingUtil.CompressString(table.concat(texts, "\n\n")))
    local address = PAGE .. "#" .. packed:gsub("%+", "-"):gsub("/", "_"):gsub("=", "")
    ns.copyText(address, math.min(64 + math.ceil(#address / 70) * 16, 300))
end

function ns.showErrors()
    if #list == 0 then
        if BugGrabber then
            ns.tell("BugGrabber has them", "It collects all errors while it is on.")
        else
            ns.tell("No errors", "Nothing went wrong.")
        end
        return
    end
    local texts = {about()}
    for i, one in ipairs(list) do
        texts[i + 1] = whole(one)
    end
    ns.copyText(table.concat(texts, "\n\n"), 420)
    seen = #fresh()
    showSign()
end

local function start()
    if BugGrabber then
        return
    end
    local kept = SlideUIProfiles.errors or {}
    for _, one in ipairs(kept ~= list and list or {}) do -- what went wrong before the login
        kept[#kept + 1] = one
    end
    while #kept > MOST do
        table.remove(kept, 1)
    end
    SlideUIProfiles.errors, list = kept, kept
    wipe(byText)
    for _, one in ipairs(list) do
        byText[one.message] = one
    end
    for _, event in ipairs({"ADDON_ACTION_FORBIDDEN", "ADDON_ACTION_BLOCKED"}) do
        GameEvent.UnregisterInternalEvent(event) -- its window asks to switch the addon off
        events:RegisterEvent(event)
    end
end

-- Off: the game's own window again.
local function stop()
    events:UnregisterAllEvents()
    if not BugGrabber and not C_ScriptErrors then
        seterrorhandler(before)
    end
end

ns.module({key = "errors", name = "Addon errors", label = "Collect addon errors", text = "In place of the game's window. A sign at the minimap shows there are some.", start = start, stop = stop, page = function(on)
    local kit, LINE, rows = ns.kit, 44, {}
    local wide = on.content:GetWidth()
    local count = ns.text(on.content, 13, "soft")
    count:SetPoint("TOPLEFT", 0, -on.y - 16)
    local copy = kit.button(on.content, "Copy all", 84, 26, function() ns.showErrors() end)
    copy:SetPoint("TOPRIGHT", -90, -on.y - 10)
    local forget
    forget = kit.button(on.content, "Delete", 84, 26, function()
        wipe(list)
        wipe(byText)
        seen = 0
        showSign()
        ns.refreshSettings()
        ns.finish(forget)
    end)
    forget:SetPoint("TOPRIGHT", 0, -on.y - 10)
    local top = on.y + 46
    -- The newest first. A click copies that one.
    kit.control(function()
        count:SetText(#list == 0 and "No errors" or #list == 1 and "1 error" or #list .. " errors")
        ns.usable(copy, #list > 0)
        ns.usable(forget, #list > 0)
        for i = 1, #list do
            local row = rows[i]
            if not row then
                row = ns.box(CreateFrame("Button", nil, on.content), "raised")
                row:SetSize(wide, LINE - 6)
                row:SetPoint("TOPLEFT", 0, -top - (i - 1) * LINE)
                row.what = ns.text(row, 12)
                row.what:SetPoint("LEFT", 10, 0)
                row.what:SetWidth(wide - 130)
                row.what:SetHeight(30)
                row.what:SetJustifyH("LEFT")
                row.what:SetWordWrap(true)
                row.when = ns.text(row, 12, "soft")
                row.when:SetPoint("RIGHT", -10, 0)
                row:SetScript("OnClick", function() ns.copyText(whole(row.one), 420) end)
                ns.answer(row)
                rows[i] = row
            end
            local one = list[#list + 1 - i]
            row.one = one
            row.what:SetText((one.message:gsub("Interface/AddOns/", "")))
            row.when:SetText(("%dx  %s"):format(one.count, date("%d.%m. %H:%M", one.time)))
            row:Show()
        end
        for i = #list + 1, #rows do
            rows[i]:Hide()
        end
        on.content:SetHeight(top + #list * LINE)
    end)
end})
