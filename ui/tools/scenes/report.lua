-- Mistake or wish: one address with version, class and the last errors of Slide UI, and where it goes.
-- covers: Errors Chat
Scene(function()
    local list = SlideUIProfiles.errors
    local ours = {message = "Interface/AddOns/SlideUI/Way.lua:232: made up, Größe", stack = "[Interface/AddOns/SlideUI/Way.lua]:232: in function <x>", count = 3, time = time(), session = 0}
    local other = {message = "Interface/AddOns/Other/Other.lua:1: nothing of ours", stack = "[Interface/AddOns/Other/Other.lua]:1", count = 1, time = time(), session = 0}
    list[#list + 1] = ours
    list[#list + 1] = other
    SlashCmdList.SLIDEUI("report")
    wait(0.5)
    for i = #list, 1, -1 do
        if list[i] == ours or list[i] == other then table.remove(list, i) end
    end
    local address = SlideUICopy.edit:GetText()
    local packed = address:match("^https://slide%.wreckscode%.com/report/#([%w_-]+)$")
    is("nothing an address breaks at", packed ~= nil, true)
    if packed then
        packed = packed:gsub("-", "+"):gsub("_", "/")
        local text = C_EncodingUtil.DecompressString(C_EncodingUtil.DecodeBase64(packed .. ("="):rep(-#packed % 4)))
        is("our error is in it", text:find("made up, Größe", 1, true) ~= nil, true)
        is("those of others aren't", text:find("nothing of ours", 1, true), nil)
        note("first line", text:match("^[^\n]+"))
    end
    note("address", address)
    is("all of it is in sight", SlideUICopy.scroll:GetVerticalScrollRange() < 1, true)
    shot()
    SlideUICopy:Hide()
end)
