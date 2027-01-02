-- What the settings open on: the list on the left fits closed, every big button leads somewhere, and About.
local FOREVER = os.getenv("FOREVER") == "1"
local function is(what, got, want)
    print((got == want and "ok\t" or "FAIL\t") .. (FOREVER and "Forever " or "") .. "overview " .. what .. (got == want and "" or ": " .. tostring(got) .. " ~= " .. tostring(want)))
end
geterrorhandler = function() return function(text) print("FAIL overview " .. tostring(text)) end end
W.names = setmetatable({}, {__index = function(_, unit) return unit end})
W.inst = nil
SlideUISettings = {welcomed = true, modules = {}, places = {}}
fire("PLAYER_LOGIN") fire("PLAYER_ENTERING_WORLD") tick(1)
local function inside(o, root) while o and o ~= root do o = o.parent end return o == root end
local function find(word)
    for _, o in ipairs(allobjs) do
        if o.label and o.label ~= o and o.label.text == word and o.scripts.OnClick and visible(o) and inside(o, SlideUIWindow) then return o end
    end
end
local function click(word)
    local one = assert(find(word), "no button " .. word)
    one.scripts.OnClick(one, "LeftButton")
end
local function begin()
    if ns.isShowing() then ns.endPreview() end
    ns.setUnlocked(false) QuickKeybindFrame:Hide()
    ns.openPage("overview")
end
SlashCmdList.SLIDEUI("")
is("comes first", SlideUIWindow.title.text, "Overview")
local lines, low, first = 0, math.huge, nil
for _, o in ipairs(allobjs) do
    if o.y and o.label and o.label ~= o and o.scripts.OnClick and o.w == 250 and inside(o, SlideUIWindow) and visible(o) then
        lines = lines + 1
        low = math.min(low, (select(2, rect(o))))
        first = first or o
    end
end
local nav = first.parent.parent
is("the list is folded", lines, FOREVER and 18 or 17)
is("and all of it in view", low >= (select(2, rect(nav))) - 0.01 and first.parent:GetHeight() <= nav:GetHeight(), true)
is("on every screen", SlideUIWindow:GetHeight() <= 768 - 20, true)
for word, title in pairs({["See more or less"] = "Visibility", ["Change the look"] = "Look", ["Make a macro"] = "Macro builder"}) do
    begin() click(word)
    is(word, SlideUIWindow.shown and SlideUIWindow.title.text, title)
end
-- What leads somewhere has the sign of the page it leads to, and no two things the same.
local function signs(root) local list = {} for _, o in ipairs(allobjs) do if o.kind == "tex" and tostring(o.file):find("signs") and visible(o) and o.colored and inside(o, root) then list[#list + 1] = table.concat(o.coords or {}, " ") end end return list end
do
    local seen, twice, wrong = {}, "", ""
    begin()
    for _, word in ipairs({"See everything", "Move things", "Set your keys", "See more or less", "Change the look", "Make a macro"}) do
        local sign = signs(find(word))[1] or "none"
        twice, seen[sign] = twice .. (seen[sign] and word or ""), true
    end
    is("a sign for each", twice, "")
    for _, word in ipairs({"See more or less", "Change the look", "Make a macro"}) do
        begin()
        local sign = signs(find(word))[1]
        click(word)
        wrong = wrong .. (table.concat(SlideUIWindow.badge.coords, " ") == sign and "" or word)
    end
    is("the sign of its page", wrong, "")
end
begin() click("See everything") is("preview", ns.isShowing() and not SlideUIWindow.shown, true)
begin() click("Move things") is("edit mode", ns.isUnlocked(), true)
begin() click("Set your keys") is("keys", QuickKeybindFrame.shown and not SlideUIWindow.shown, true)
QuickKeybindFrame:Hide() is("and back", SlideUIWindow.shown, true)
begin() W.combat = true click("See everything") is("no preview in a fight, the window stays", SlideUIWindow.shown and not ns.isShowing(), true)
click("Set your keys") is("no keys either", QuickKeybindFrame.shown and true or false, false) W.combat = false
local copied, copy = nil, ns.copyText
ns.copyText = function(text) copied = text end
for word, address in pairs({Help = "https://slide.wreckscode.com/ui/help/", Website = "https://slide.wreckscode.com/", GitHub = "https://github.com/wreckscode/slide"}) do
    ns.openPage("about") copied = nil click(word)
    is(word, copied, address)
end
do -- mistake or wish: the address carries what the game knows, and only our own errors
    local stack = "[Interface/AddOns/SlideUI/Way.lua]:232: in function <x>"
    local function grabbed(message, where) local keep = debugstack debugstack = function() return where end W.grab(message) debugstack = keep end
    grabbed("Interface/AddOns/SlideUI/Way.lua:232: bad argument", stack) grabbed("Interface/AddOns/Other/Other.lua:1: nothing of ours", "[Interface/AddOns/Other/Other.lua]:1") grabbed("taint?>+/=", stack)
    ns.openPage("about") copied = nil click("Mistake or wish")
    is("the page for it", copied:sub(1, 37), "https://slide.wreckscode.com/report/#")
    local said = copied:sub(38)
    is("version and class come first", said:find("^Slide UI %S+, " .. (ns.forever and "WoW Forever" or "Retail") .. " [%d.]+, %u+, level %d+") ~= nil, true)
    is("our error is in it", said:find("SlideUI_Way.lua:232: bad argument", 1, true) ~= nil, true)
    is("those of others aren't", said:find("nothing of ours", 1, true), nil)
    is("nothing an address breaks at", said:find("[+/=]"), nil)
    copied = nil SlashCmdList.SLIDEUI("report") is("/slide report", copied ~= nil, true)
end
do -- what /slide setup and /slide errors say when there is nothing to open
    local said, tell, setUp, started = nil, ns.tell, ns.setUp, false
    ns.tell, ns.setUp = function(title) said = title end, function() started = true end
    W.combat = true SlashCmdList.SLIDEUI("setup") W.combat = false
    is("no setup in a fight, and it says so", tostring(said) .. tostring(started), "The setup can't start nowfalse")
    said = nil SlashCmdList.SLIDEUI("setup") is("the setup", started and said == nil, true)
    ns.tell, ns.setUp = tell, setUp
end
ns.openPage("about") copied = nil
for _, o in ipairs(allobjs) do if o.kind == "text" and o.text == "Made by wreckscode" and visible(o) then o.parent.scripts.OnClick(o.parent) end end
is("who made it", copied, "https://github.com/wreckscode")
ns.copyText = copy
ns.openPage("about") click("What's new") is("what's new", SlideUINews.shown, true) SlideUINews:Hide()
-- Blizzard's rules for addons: none may ask for money in the game.
local asks
for _, o in ipairs(allobjs) do
    local text = o.kind == "text" and (o.text or ""):lower() or ""
    if text:find("donat") or text:find("ko%-fi") or text:find("paypal") or text:find("sponsor") then asks = text end
end
is("asks for no money", asks, nil)
print("overview done")
