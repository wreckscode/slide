-- What's new: the handful of things a player wants to know about the coming version, each a few words and the way to it. Only real
-- features, never a fix or another order of something: rather two lines than five. Everything else stands in CHANGELOG.md. Most
-- people skip versions, so the lines of older ones stay and everybody sees what came since the version they read about last, five
-- at a time. Written for somebody who only plays with it and knows none of our names: what they see and what they get from it.
-- A test compares the version with the change log.
local _, ns = ...
local news = {version = "0.8.10", everything = "https://github.com/wreckscode/slide/blob/main/ui/CHANGELOG.md", rest = "Bug fixes and improvements"} -- rest: all that is no feature, in one line; nil if there is nothing
ns.news = news

-- {since which version, page, name, a few words, its icon if it isn't that of the page, in which game only}, the newest first
local LIST = {
    {"0.8.10", "learning", "New spells to learn", "One click finds your trainer", nil, "forever"},
    {"0.8.8", "look", "Last 3 seconds", "Numbers turn gold and grow", "queue"},
    {"0.8.8", "plates", "DRs on nameplates", "See if your next stun lasts shorter"},
    {"0.8.8", "bags", "Full bags", "A warning, and one click makes room"},
    {"0.8.8", "needs", "Find a vendor", "Click a reminder, follow the arrow", nil, "forever"},
    {"0.8.8", "map", "World map", "One click finds trainer, inn or bank", nil, "forever"},
    {"0.8.7", "plates", "Casts you can't kick", "Striped, and you see which spell it is", "castbar"},
    {"0.8.6", "calls", "Save your team mates", "More alerts for when to stun or fear", nil, "retail"},
    {"0.8.6", "needs", "Icons above your character", "Click one to fix what is missing", nil, "forever"},
    {"0.8.6", "raid", "Raid frames", "Names are easier to read"},
    {"0.8.5", "dungeon", "Dungeons", ns.forever and "Your time, loot and bosses" or "Bosses and Mythic+ timer"},
    {"0.8.4", "overview", "Settings open?", "Click anything on your screen", "eye"},
    {"0.8.4", "needs", "Reminders", "Choose where they show", nil, "forever"},
    {"0.8.3", "auction", "Price scan", "All prices at once", nil, "forever"},
    {"0.8.3", "join", "Queue buttons", "Point at FPS and time", nil, "retail"},
    {"0.8.3", "calm", "How much you see", "All, balanced or minimal"},
    {"0.8.3", "bags", "What to sell", "The cheapest item in your bags"},
    {"0.8.3", "preview", "Preview", "Click anything to change it", "eye"},
    {"0.8.3", "party", "Party and raid frames", "Now everywhere", nil, "retail"},
}

local function isNewer(version, than)
    local ours, theirs = version:gmatch("%d+"), than:gmatch("%d+")
    while true do
        local a, b = tonumber(ours() or ""), tonumber(theirs() or "")
        if a ~= b then
            return (a or 0) > (b or 0)
        elseif not a then
            return false
        end
    end
end

-- What they had read about before this version came. It has to outlast the reading, or the page would be empty the second time.
local function readBefore()
    local kept = SlideUIProfiles
    if kept.newsFor ~= news.version then
        kept.newsFor, kept.newsSince = news.version, kept.newsRead
    end
    return kept.newsSince
end

function news.list(all)
    local list, before = {}, not all and readBefore()
    for _, one in ipairs(LIST) do
        if one[6] ~= (ns.forever and "retail" or "forever") and (not before or one[1] == news.version or isNewer(one[1], before)) then
            list[#list + 1] = {page = one[2], name = one[3], text = one[4], sign = one[5] or ns.signOf(one[2])}
        end
    end
    return list
end

function news.unread()
    return SlideUIProfiles.newsRead ~= news.version
end

function news.read()
    SlideUIProfiles.newsRead = news.version
end

function news.go(one)
    if one.page == "preview" then
        ns.showPreview()
    else
        ns.openPart(one.page)
    end
end

local WIDE, LINE, FIVE = 330, 44, 5
local card
local function newLine(at)
    local line = CreateFrame("Button", nil, card)
    line:SetSize(WIDE - 2, LINE)
    line:SetPoint("TOPLEFT", 1, -60 - (at - 1) * LINE)
    local over = ns.block(line, "raised", "BACKGROUND")
    over:SetAllPoints()
    over:Hide()
    line.picture = ns.picture(line, "everyday", 24)
    line.picture:SetPoint("CENTER", line, "LEFT", 30, 0)
    line.name = ns.text(line, 14)
    line.name:SetPoint("TOPLEFT", 56, -5)
    line.words = ns.text(line, 12, "soft")
    line.words:SetPoint("TOPLEFT", 56, -23)
    ns.sign(line, "play", 14, "soft"):SetPoint("RIGHT", -16, 0)
    line:SetScript("OnEnter", function() over:Show() end)
    line:SetScript("OnLeave", function() over:Hide() end)
    line:SetScript("OnClick", function()
        card.back = nil
        card:Hide()
        news.go(line.one)
    end)
    return line
end

-- What turns the page: a word with an arrow, at the left or at the right of the lower edge.
local function newTurn(back)
    local turn = CreateFrame("Button", nil, card)
    turn:SetSize(WIDE / 2 - 1, 37)
    turn:SetPoint(back and "BOTTOMLEFT" or "BOTTOMRIGHT", back and 1 or -1, 1)
    local arrow = ns.sign(turn, "play", 14)
    ns.setArrow(arrow, nil, back)
    arrow:SetPoint(back and "LEFT" or "RIGHT", back and 16 or -16, 0)
    turn.name = ns.text(turn, 13)
    turn.name:SetPoint(back and "LEFT" or "RIGHT", back and 36 or -36, 0)
    local over = ns.block(turn, "raised", "BACKGROUND")
    over:SetAllPoints()
    over:Hide()
    turn:SetScript("OnEnter", function() over:Show() end)
    turn:SetScript("OnLeave", function() over:Hide() end)
    turn:SetScript("OnClick", function() card.fill(card.page + (back and -1 or 1)) end)
    return turn
end

local function newCard()
    card = ns.box(CreateFrame("Frame", "SlideUINews", UIParent), "panel")
    card:Hide()
    card:SetFrameStrata("DIALOG")
    card:EnableMouse(true)
    card:SetPoint("TOP", 0, -110)
    table.insert(UISpecialFrames, "SlideUINews")
    ns.brandName(card, 32):SetPoint("TOPLEFT", 16, -14)
    local title = ns.text(card, 14, "soft")
    title:SetPoint("LEFT", card, "TOPLEFT", 146, -35)
    title:SetText("What's new")
    ns.closeSign(ns.button(card, "", 26, 26, function() card:Hide() end)):SetPoint("TOPRIGHT", -10, -10)
    local rest, bug = ns.text(card, 12, "soft"), ns.picture(card, "errors", 24)
    rest:SetText(news.rest or "")
    rest:SetShown(news.rest ~= nil)
    bug:SetShown(news.rest ~= nil)
    local edge = ns.block(card, "raised")
    edge:SetHeight(1)
    edge:SetPoint("BOTTOMLEFT", 1, 38)
    edge:SetPoint("BOTTOMRIGHT", -1, 38)
    local lines, back, more = {}, newTurn(true), newTurn(false)
    function card.fill(page)
        local list, first = card.list, (page - 1) * FIVE
        card.page = page
        local count = math.min(FIVE, #list - first)
        for i = 1, math.max(count, #lines) do
            lines[i] = lines[i] or newLine(i)
            local one = list[first + i]
            lines[i]:SetShown(i <= count)
            if i <= count then
                lines[i].one = one
                ns.setSign(lines[i].picture, one.sign)
                lines[i].name:SetText(one.name)
                lines[i].words:SetText(one.text)
            end
        end
        local y = 60 + count * LINE
        rest:SetPoint("LEFT", card, "TOPLEFT", 57, -y - 17)
        bug:SetPoint("CENTER", card, "TOPLEFT", 31, -y - 17)
        y = y + (news.rest and 34 or 0) + 10
        local left = #list - first - count
        back:SetShown(page > 1)
        back.name:SetText("Back")
        more:SetShown(left > 0)
        more.name:SetText(left .. " more")
        edge:SetShown(#list > FIVE)
        card:SetSize(WIDE, y + (#list > FIVE and 38 or 0))
    end
    ns.appear(card)
    card:RegisterEvent("PLAYER_REGEN_DISABLED")
    card:SetScript("OnEvent", function()
        card.back = nil
        card:Hide()
    end)
    card:HookScript("OnHide", function()
        if not card.pushed then -- else nobody has read it, and the settings still say so
            news.read()
            if card.back then
                C_Timer.After(0, function() ns.openPage("about") end) -- not while Esc still goes through what is open
            end
        end
        card.back = nil
    end)
end

-- From the settings it takes their place, and closed it gives it back. If there is nothing new, it shows what was.
function news.show()
    if not card then
        newCard()
    end
    ns.freeMiddle()
    local settings = SlideUIWindow and SlideUIWindow:IsShown()
    if settings then
        SlideUIWindow:Hide()
    end
    card.back = settings
    card.list = news.list()
    if #card.list == 0 then
        card.list = news.list(true)
    end
    card.fill(1)
    card:Show()
end

-- Once after an update, on the first character and only where nothing is going on. Whoever is new knows nothing older, so for them
-- there is no news.
function news.pop()
    if SlideUIProfiles.newsTold == news.version or InCombatLockdown() or IsInInstance() then
        return
    elseif not ns.isMiddleFree() then
        C_Timer.After(5, news.pop)
        return
    end
    SlideUIProfiles.newsTold = news.version
    readBefore()
    if not ns.saved.welcomed and next(ns.saved.modules) == nil then
        news.read()
    elseif #news.list() == 0 then -- nothing but fixes: no reason to open a window
        news.read()
    elseif ns.saved.newsPop then
        news.show()
    end
end
