-- What's new: a small window once after an update, the page behind it, and that it belongs to the version the change log is at.
local FOREVER = os.getenv("FOREVER") == "1"
local function is(name, got, want)
    print((got == want and "ok\t" or "FAIL\t") .. (FOREVER and "Forever " or "") .. "news " .. name .. (got == want and "" or ": " .. tostring(got) .. " ~= " .. tostring(want)))
end
geterrorhandler = function() return function(text) print("FAIL news " .. tostring(text)) end end
C_AddOns.LoadAddOn = C_AddOns.LoadAddOn or function() end
SlideUISettings = {welcomed = true, modules = {bags = true}, places = {}}
SlideUIProfiles = nil
fire("PLAYER_LOGIN")
local log = io.open((debug.getinfo(1, "S").source:gsub("^@", ""):gsub("tools/news.lua$", "")) .. "CHANGELOG.md"):read("*a")
is("of the coming version", ns.news.version, log:match("\n## (%S+)"))
local list = ns.news.list()
is("more than one page of it", #list > 5, true)

for _, one in ipairs(list) do
    is(one.name .. ": fits before the arrow", #one.text <= 38, true)
end

local place, inside = IsInInstance, true
IsInInstance = function() return inside, inside and "party" or "none" end
ns.news.pop()
is("not in a dungeon", SlideUINews, nil)
inside = false
ns.openPage("raid")
ns.news.pop()
is("waits while the settings are open", SlideUINews and SlideUINews.shown or false, false)
SlideUIWindow:Hide()
for _ = 1, 8 do tick(1) end
if not (SlideUINews and SlideUINews.shown) then ns.news.pop() end
is("a small window", visible(SlideUINews), true)
ns.openPage("raid")
is("goes when the settings open", SlideUINews.shown, false)
is("and is still unread then", ns.news.unread(), true)
SlideUIWindow:Hide()
SlideUINews:Show()
checkPicture("the small window")
if os.getenv("PIC") then
    local hidden = {}
    for _, o in ipairs(allobjs) do if o.parent == UIParent and o ~= SlideUINews and o.shown then o.shown = false hidden[#hidden + 1] = o end end
    for _ = 1, 20 do tick(0.05) end
    SlideUINews.alpha = 1
    svg(os.getenv("PIC") .. (FOREVER and "newspop_forever" or "newspop") .. ".svg", 2)
    for _, o in ipairs(hidden) do o.shown = true end
end
is("Esc closes it", tContains(UISpecialFrames, "SlideUINews"), true)
is("still unread", ns.news.unread(), true)
SlideUINews.scripts.OnEvent(SlideUINews, "PLAYER_REGEN_DISABLED")
is("gone for a fight", SlideUINews.shown, false)
ns.news.pop()
is("and only once", SlideUINews.shown, false)
IsInInstance = place
SlideUINews:Show()
for _, o in ipairs(allobjs) do if o.parent == SlideUINews and o.name and o.name.text == list[1].name then o.scripts.OnClick(o) break end end
is("a line leads to its page", visible(SlideUIWindow) and ns.page, list[1].page)
is("and closes it", SlideUINews.shown, false)

-- Five at a time, the rest behind a click.
local function shows(what)
    for _, o in ipairs(allobjs) do if o.kind == "text" and o.text == what and visible(o) then return true end end
    return false
end
local function page()
    local names = {}
    for _, one in ipairs(list) do if shows(one.name) then names[#names + 1] = one.name end end
    return names
end
local function press(what)
    for _, o in ipairs(allobjs) do
        if o.kind == "text" and o.text == what and visible(o) and o.parent.scripts.OnClick then return o.parent.scripts.OnClick(o.parent) end
    end
    error("nothing to press: " .. what)
end
local function turnTo(at)
    for turned = 1, math.ceil(at / 5) - 1 do press(#list - turned * 5 .. " more") end
end
SlideUIWindow:Hide()
SlideUIProfiles.newsRead, SlideUIProfiles.newsFor = nil, nil
SlashCmdList.SLIDEUI("new")
is("asked for by hand", visible(SlideUINews), true)
is("five first", #page() .. page()[1], "5" .. list[1].name)
is("says how many are left", shows(#list - 5 .. " more") and not shows("Back"), true)
local tall = SlideUINews:GetHeight()
if os.getenv("PIC") then SlideUINews.alpha = 1 svg(os.getenv("PIC") .. (FOREVER and "newsone_forever" or "newsone") .. ".svg", 2) end
checkPicture("the first page")
press(#list - 5 .. " more")
is("then the others", #page() .. page()[1], math.min(#list - 5, 5) .. list[6].name)
is("and back", shows("Back") and not shows(#list - 5 .. " more"), true)
if os.getenv("PIC") then svg(os.getenv("PIC") .. (FOREVER and "newstwo_forever" or "newstwo") .. ".svg", 2) end
checkPicture("the second page")
press("Back")
is("the first page again", page()[1], list[1].name)
turnTo(#list)
is("the last page has the rest", #page() .. page()[#page()], (#list - 1) % 5 + 1 .. list[#list].name)
is("no taller than it has to be", SlideUINews:GetHeight() < tall, #list % 5 ~= 0)
for _ = 1, math.ceil(#list / 5) - 1 do press("Back") end
is("nobody has read it yet", ns.news.unread(), true)
SlideUINews:Hide()
tick(0.1)
is("read once it is closed", ns.news.unread(), false)
is("closed it is gone", SlideUIWindow.shown, false)

-- From About, and closed back to it.
ns.openPage("about")
if os.getenv("PIC") then svg(os.getenv("PIC") .. (FOREVER and "newsabout_forever" or "newsabout") .. ".svg", 1.5) end
checkPicture("About")
press("What's new")
is("in place of the settings", SlideUINews.shown and not SlideUIWindow.shown, true)
SlideUINews:Hide()
tick(0.1)
is("closed: About again", visible(SlideUIWindow) and ns.page, "about")
press("What's new")
SlideUINews.scripts.OnEvent(SlideUINews, "PLAYER_REGEN_DISABLED")
tick(0.1)
is("a fight: nothing comes back", SlideUINews.shown or SlideUIWindow.shown, false)

-- Every line leads somewhere.
for i, one in ipairs(list) do
    ns.openPage("about")
    ns.news.show()
    turnTo(i)
    press(one.name)
    tick(0.1)
    if one.page == "preview" then
        is("the preview starts", SlideUIStrip and SlideUIStrip.shown, true)
        SlideUIStrip:Hide()
    else
        is(one.name .. " leads to its page", visible(SlideUIWindow) and ns.page == (ns.hostOf[one.page] or one.page), true)
    end
    is(one.name .. ": the window is gone", SlideUINews.shown, false)
end
SlideUIWindow:Hide()

SlideUIProfiles.newsTold, SlideUIProfiles.newsRead, ns.saved.newsPop = "0.1", "0.1", false
ns.news.pop()
is("no window if you don't want it", SlideUINews.shown, false)
is("the dot in the settings is still there", ns.news.unread(), true)
SlideUIProfiles.newsTold, SlideUIProfiles.newsRead, ns.saved.newsPop = nil, nil, true
ns.saved.welcomed, ns.saved.modules = nil, {}
ns.news.pop()
is("nothing for somebody new", SlideUINews.shown or ns.news.unread(), false)

-- Whoever skips versions sees what came in between, and no more than that.
local function after(read, version)
    ns.news.version = version or log:match("\n## (%S+)")
    SlideUIProfiles.newsFor, SlideUIProfiles.newsSince, SlideUIProfiles.newsRead = nil, nil, read
    local names = {}
    for _, one in ipairs(ns.news.list()) do names[#names + 1] = one.name end
    return table.concat(names, ", ")
end
local latest = (FOREVER and "New spells to learn, " or "") .. "Last 3 seconds, DRs on nameplates, Full bags" .. (FOREVER and ", Find a vendor, World map" or "")
local newest = latest .. ", Casts you can't kick, " .. (FOREVER and "Icons above your character, Raid frames" or "Save your team mates, Raid frames")
is("from the version before", after("0.8.7"), latest)
is("one version skipped", after("0.8.5"), newest)
is("two versions skipped", after("0.8.3"), newest .. ", Dungeons, Settings open?" .. (FOREVER and ", Reminders" or ""))
is("far behind or never read: all of it", after("0.8.2") == after(nil) and #ns.news.list(), #list)
ns.news.read()
is("it stays full after reading", #ns.news.list(), #list)
after("0.8.7")
ns.news.show()
is("few: nothing to turn", #page() == (FOREVER and 5 or 3) and not shows("Back"), true)
if os.getenv("PIC") then svg(os.getenv("PIC") .. (FOREVER and "newsfew_forever" or "newsfew") .. ".svg", 2) end
SlideUINews:Hide()
is("0.8.10 is newer than 0.8.9", after("0.8.10", "0.8.11"), "")
SlideUIProfiles.newsTold, SlideUIProfiles.newsRead, SlideUIProfiles.newsFor = "0.8.10", "0.8.10", "0.8.10"
ns.news.version, ns.saved.welcomed, ns.saved.newsPop = "0.8.11", true, true
SlideUINews:Hide()
ns.news.pop()
is("no window for nothing but fixes", SlideUINews.shown or ns.news.unread(), false)
ns.news.show()
is("by hand it shows what was", #page(), 5)
SlideUINews:Hide()
