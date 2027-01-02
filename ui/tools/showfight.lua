-- The preview: one place at a time, with and without the settings, what a click on it does, and all that ends it.
local FOREVER, SHOTS = os.getenv("FOREVER") == "1", os.getenv("SHOTS")
local function is(name, got, want)
    print((got == want and "ok\t" or "FAIL\t") .. (FOREVER and "Forever " or "") .. "fight " .. name .. (got == want and "" or ": " .. tostring(got) .. " ~= " .. tostring(want)))
end
geterrorhandler = function() return function(text) print("FAIL fight " .. tostring(text)) end end
C_AddOns.LoadAddOn = C_AddOns.LoadAddOn or function() end
MultiBarLeft = MultiBarLeft or CreateFrame("Frame", nil, UIParent)
BARPARTS()
GAMEWINDOW()
SlideUISettings = {welcomed = true, modules = {}, places = {}}
for _, module in ipairs(ns.modules()) do SlideUISettings.modules[module.key] = module.key ~= "map" and module.key ~= "meter" end
W.names = {player = "Tessa", target = "Boar", pet = "Stinker"}
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
tick(1)
for _, o in ipairs(allobjs) do if o.parent == UIParent and o.strata == "DIALOG" then o.shown = false end end

local function parts()
    local list = {}
    for _, o in ipairs(allobjs) do
        if o.key and o.title and o.nudge and o.scripts.OnMouseDown and visible(o) and o:IsMouseEnabled() then list[#list + 1] = o end
    end
    return list
end
local function fights() return ns.isSample("procs") == true end
is("nothing of it before", fights(), false)
for i, name in ipairs({"MainActionBar", "Minimap", "BuffFrame"}) do
    _G[name] = _G[name] or CreateFrame("Frame", name, UIParent)
    _G[name]:SetSize(200, 60) _G[name]:SetPoint("CENTER", 0, 80 * i) _G[name]:Show() _G[name].IsVisible = nil
end
do -- No DRs to show is no icon, never an empty one.
    local draw, wrong = ns.sampleReturns, 0
    function ns.sampleReturns(icons, list)
        draw(icons, list)
        for i, icon in ipairs(icons) do wrong = wrong + (icon:IsShown() and not (list and list[i]) and 1 or 0) end
    end
    for _, on in ipairs({false, true}) do ns.db.platesReturns = on ns.showPreview() tick(1) ns.showPreview() tick(1) end
    is("no empty DRs", wrong, 0)
    ns.sampleReturns = draw
end
ns.showPreview()
is("it shows", ns.isShowing() and fights(), true)
do
    local plates = 0
    for _, o in ipairs(allobjs) do if o.cast and o.around ~= nil and o.big and visible(o) then plates = plates + 1 end end
    is("one nameplate, your target", plates, 1)
end
is("without the settings", SlideUIWindow ~= nil and visible(SlideUIWindow), false)
-- One place at a time: what never shows together doesn't here either.
local function has(...)
    local keys, list = {}, {}
    for _, one in ipairs(parts()) do keys[one.key] = true end
    for _, key in ipairs({...}) do list[#list + 1] = keys[key] and key or "-" end
    return table.concat(list, " ")
end
for _, place in ipairs(ns.PLACES) do
    click(place[2])
    is(place[1] .. ": its button is lit", ns.editPlace(), place[1])
    if place[1] == "world" then
        is("world: target, no opponents, no battleground", has("target", "enemies", "score"), "target - -")
    elseif place[1] == "dungeon" then
        is("dungeon: your group and your own frame, no opponents", has("party", "player", "enemies", "raid", "countdown"), "party player - - -")
        local rows = 0
        for _, block in ipairs(ns.frameGroups.party.blocks) do rows = rows + (visible(block.click) and 1 or 0) end
        is("dungeon: everybody but you", rows, 4)
    elseif place[1] == "arena" then
        is("arena: opponents, no target frame", has("target", "enemies", "score"), "- enemies -")
        local rows = 0
        for _, block in ipairs(ns.frameGroups.party.blocks) do rows = rows + (visible(block.click) and 1 or 0) end
        is("arena: three in the team", rows, 3)
    elseif place[1] == "raid" then
        is("raid: no score", has("raid", "target", "score", "party"), "raid target - -")
        is("raid: 25 of them", ns.raidSize(), 25)
    else
        is("battleground: a team of ten", ns.raidSize(), 10)
        is("battleground: the raid, no opponents of an arena", has("raid", "enemies"), "raid -")
        is("battleground: your target too, and no gate left to open", has("target", "focus", "countdown"), "target focus -")
    end
    is(place[1] .. ": something without a place of its own", has("procs"), "procs")
    local function clear(when)
        local under, l, b, w, h = {}, ns.rectOf(SlideUIStrip)
        for _, one in ipairs(parts()) do
            local l2, b2, w2, h2 = ns.rectOf(one)
            if l2 and l < l2 + w2 and l2 < l + w and b < b2 + h2 and b2 < b + h then under[#under + 1] = one.key end
        end
        is(place[1] .. when .. ": its line covers nothing", table.concat(under, " "), "")
        for i, one in ipairs(parts()) do
            local l1, b1, w1, h1 = ns.rectOf(one)
            for j, two in ipairs(parts()) do
                local l2, b2, w2, h2 = ns.rectOf(two)
                if one.key == "raid" and two.key ~= "raid" and l1 and l2 and l1 < l2 + w2 - 1 and l2 < l1 + w1 - 1 and b1 < b2 + h2 - 1 and b2 < b1 + h1 - 1 then
                    is(place[1] .. when .. ": the raid lies on nothing", two.key, "nothing")
                end
            end
        end
    end
    clear("")
    if place[1] == "raid" or place[1] == "pvp" then
        for _, many in ipairs(ns.RAID_SIZES) do
            click(tostring(many))
            local seen = 0
            for _, block in ipairs(ns.frameGroups.raid.blocks) do seen = seen + (visible(block.click) and 1 or 0) end
            is(place[1] .. ": so many show", seen, many)
            clear(" with " .. many)
            if SHOTS then
                ns.hoverElement(nil)
                svg(SHOTS .. "preview_" .. place[1] .. many .. (FOREVER and "_forever" or "") .. ".svg", 1.5)
            end
        end
        click(place[1] == "raid" and "25" or "10")
    end
    if SHOTS then
        ns.hoverElement(({world = "target", dungeon = "party", arena = "enemies", raid = "raid", pvp = "score"})[place[1]])
        svg(SHOTS .. "preview_" .. place[1] .. (FOREVER and "_forever" or "") .. ".svg", 1.5)
    end
end
click(FOREVER and "World" or "Arena")
local all, keys = parts(), {}
for _, one in ipairs(all) do keys[one.key] = true end
is("more than one thing to click", #all > 5, true)
if FOREVER then
    for _, key in ipairs({"enemies", "kick", "peel", "shuffle", "arena"}) do is("no " .. key .. " there", keys[key], nil) end
end
local led = 0
for _, one in ipairs(all) do
    one.IsMouseOver = function() return true end
    one.scripts.OnMouseDown(one, "LeftButton")
    one.IsMouseOver = nil
    local home = ns.moduleOf[one.key] or one.key
    if visible(SlideUIWindow) and ns.page == (ns.hostOf[home] or home) then led = led + 1 else print("FAIL fight " .. one.key .. " leads to " .. tostring(ns.page)) end
    if SHOTS and one.key == "target" then svg(SHOTS .. (FOREVER and "showfight_page_forever" or "showfight_page") .. ".svg", 1.5) end
    SlideUIWindow:Hide()
    if not ns.isShowing() or not fights() then is("the fight goes on behind the page of " .. one.key, false, true) end
end
is("every click opens the page of that very thing", led, #all)
-- What belongs to the game opens its page too, with either button, and says what it is only under the mouse.
do
    local function doors() local list = {} for _, o in ipairs(allobjs) do if o.of and o.page and visible(o) then list[#list + 1] = o end end return list end
    for _, name in ipairs({"MainActionBar", "ChatFrame1", "Minimap", "BuffFrame"}) do
        local found for _, door in ipairs(doors()) do if door.of == name then found = door end end
        is("a pane over " .. name, found ~= nil, true)
        if found then
            is("unseen", visible(found.edge), false)
            found.scripts.OnEnter(found) is("outlined under the mouse", visible(found.edge), true) found.scripts.OnLeave(found)
            found.scripts.OnMouseDown(found, "RightButton")
            is("and opens its page", visible(SlideUIWindow) and (ns.page == found.page or ns.hostOf[found.page] == ns.page), true)
            SlideUIWindow:Hide()
        end
    end
    is("a nameplate too", (function() for _, door in ipairs(doors()) do if door.page == "plates" then return true end end end)(), true)
    ns.fitDoors(false)
    is("none without the fight", #doors(), 0)
    ns.apply()
end
click("Done")
is("Done ends it", ns.isShowing() or fights(), false)
ns.showPreview() SlideUIStrip:Hide()
is("Esc ends it", ns.isShowing() or fights(), false)
is("Esc knows it", tContains(UISpecialFrames, "SlideUIStrip"), true)
ns.showPreview() SlideUI_Open() SlideUIStrip:Hide() SlideUIWindow:Hide()
is("Esc with a page open", ns.isShowing() or fights(), false)
ns.showPreview() SlideUI_Open() SlideUIWindow:Hide() SlideUIStrip:Hide()
is("and in the other order", ns.isShowing() or fights(), false)
ns.showPreview() SlideUI_Open() click("Preview")
is("Preview in the settings ends it too", ns.isShowing() or fights(), false)
click("Preview")
is("and starts the very same", ns.isShowing() and fights(), true)
SlideUIWindow:Hide()
is("which stays without the settings", ns.isShowing() and fights(), true)
ns.openPage("raid")
is("a page takes it to its place", ns.editPlace(), "raid")
ns.openPage("units")
is("which has these frames too", ns.editPlace(), "raid")
ns.openPage("nearby")
is("and back", ns.editPlace(), "world")
ns.openPage("bags")
is("a page without one leaves it", ns.editPlace(), "world")
SlideUIWindow:Hide()
SlideUIStrip:Hide()
ns.showPreview() SlideUI_Open() click("Edit mode")
is("Edit mode ends it", ns.isShowing(), false)
ns.setUnlocked(false)
SlideUIWindow:Hide()
ns.showPreview()
SlideUIStrip.scripts.OnEvent(SlideUIStrip, "PLAYER_REGEN_DISABLED")
is("a real fight ends it", ns.isShowing() or fights(), false)
ns.showPreview()
W.combat = true
fire("PLAYER_REGEN_DISABLED")
is("whoever hears of it first", ns.isShowing() or fights(), false)
ns.showPreview()
is("and none starts in one", ns.isShowing() or fights(), false)
W.combat = false
