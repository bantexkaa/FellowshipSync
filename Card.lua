local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local Card = FS.Card
local W = FS.W

---------------------------------------------------------------------------
-- Character card: one character's highlights on a card made for a screenshot.
-- Opens from a character's profile, from My Records, or with /fsync card. It only uses what the
-- profile already shows, and leaves out wealth and current location, since a card is for posting.
---------------------------------------------------------------------------

local WIDTH, TILE_H, LINE_H = 440, 52, 20
local HEIGHT = 440

local function Top(t)
    local best, n
    for name, count in pairs(type(t) == "table" and t or {}) do
        count = tonumber(count) or 0
        if count > 0 and (not n or count > n or (count == n and tostring(name) < tostring(best))) then best, n = name, count end
    end
    return best, n
end

local function BossKills(rec)
    local kills = 0
    for _, e in pairs(type(rec.encounters) == "table" and rec.encounters or {}) do kills = kills + (tonumber(e.kills) or 0) end
    return kills
end

local function V(rec, key) return FS:GetValue(rec, key, "all") end

-- The big numbers, in order of preference. The first six that aren't zero are shown.
local TILES = {
    { "Playtime", function(r) return tonumber(r.playtime) or 0 end, W.Duration },
    { "Total Kills", function(r) return V(r, "kills") end },
    { "Deaths", function(r) return V(r, "deaths") end },
    { "Quests Done", function(r) return V(r, "quests") end },
    { "Boss Kills", BossKills },
    { "Total Distance", function(r) return V(r, "travelTotal") end, W.Distance },
    { FS.POINTS.long, function(r) return FS.HAS_POINTS and (tonumber(r.legacy) or 0) or 0 end },
    { "Fish Caught", function(r) return V(r, "fish") end },
    { "Critters Butchered", function(r) return V(r, "critters") end },
    { "Total Jumps", function(r) return V(r, "jumps") end },
    { "Days Played", function(r) return tonumber(r.daysPlayed) or 0 end },
}

-- Everything the card says, as plain data: { name, sub, titles, tiles = { { label, value } }, lines = { { label, value } } }
function Card:Data(rec)
    local T = W.T
    local d = { rec = rec, tiles = {}, lines = {} }
    d.name = FS.ShortName(rec.fullName)
    d.sub = string.format("%s %s %s %s", T("Level"), tostring(rec.level or "?"), rec.race or "", W.ClassName(rec.cls)):gsub("%s+", " ")
    d.guild = rec.guildName and ("<" .. rec.guildName .. ">") or ""
    local titles = FS.Progress.TitlesFor and FS.Progress:TitlesFor(rec.fullName) or {}
    d.title = titles[1] and T(titles[1]) or nil
    for _, tile in ipairs(TILES) do
        local n = tile[2](rec)
        if n > 0 and #d.tiles < 6 then table.insert(d.tiles, { T(tile[1]), W.Plain((tile[3] or W.Num)(n)) }) end
    end
    local function Line(label, value, extra)
        if value and value ~= "" then table.insert(d.lines, { T(label), tostring(value), extra or "" }) end
    end
    local enemy, kills = Top(rec.mobs)
    Line("Favourite enemy", enemy, enemy and (W.Num(kills) .. " " .. T("slain")))
    local nemesis, deaths = Top(rec.killers)
    Line("Nemesis", nemesis, nemesis and (W.Num(deaths) .. "x"))
    local zone = type(rec.zones) == "table" and rec.zones[1]
    if type(zone) == "table" and type(zone[1]) == "string" then Line("Favourite zone", zone[1], W.Plain(W.Duration(zone[2]))) end
    local together = {}
    for key, b in pairs(type(rec.bonds) == "table" and rec.bonds or {}) do together[key] = type(b) == "table" and b.time or 0 end
    local friend, seconds = Top(together)
    Line("Best companion", friend and FS.ShortName(friend), friend and W.Plain(W.Duration(seconds)))
    if (tonumber(rec.longestLife) or 0) > 0 then Line("Longest life", W.Plain(W.Duration(rec.longestLife))) end
    if (tonumber(rec.bestStreak) or 0) > 1 then Line("Best streak", string.format(T("%s days in a row"), W.Num(rec.bestStreak))) end
    while #d.lines > 6 do table.remove(d.lines) end
    return d
end

-- The same as text, for Discord and the like.
function Card:Text(rec)
    local d = self:Data(rec)
    local out = { d.name .. (d.title and (" - " .. d.title) or ""), d.sub .. (d.guild ~= "" and ("  " .. d.guild) or ""), "" }
    for _, t in ipairs(d.tiles) do table.insert(out, t[1] .. ": " .. t[2]) end
    if #d.lines > 0 then table.insert(out, "") end
    for _, l in ipairs(d.lines) do table.insert(out, l[1] .. ": " .. l[2] .. (l[3] ~= "" and (" (" .. l[3] .. ")") or "")) end
    table.insert(out, "")
    table.insert(out, "FellowshipSync, " .. date("%Y-%m-%d"))
    return table.concat(out, "\n")
end

function Card:Build()
    if self.frame then return end
    -- A dark sheet over the whole screen, only while the picture is taken.
    local sheet = CreateFrame("Frame", nil, UIParent)
    sheet:SetAllPoints(UIParent)
    sheet:SetFrameStrata("FULLSCREEN")
    local dark = sheet:CreateTexture(nil, "BACKGROUND")
    dark:SetAllPoints()
    dark:SetColorTexture(0.02, 0.02, 0.03, 1)
    sheet:Hide()
    self.sheet = sheet

    local f = W.Box(UIParent, "panel")
    self.frame = f
    f:SetSize(WIDTH, HEIGHT)
    f:SetPoint("CENTER", 0, 20)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    if f.SetClampRectInsets then f:SetClampRectInsets(0, 0, 0, -36) end -- keep the buttons on the screen too

    f.band = f:CreateTexture(nil, "ARTWORK")
    f.band:SetPoint("TOPLEFT", 5, -5)
    f.band:SetPoint("TOPRIGHT", -5, -5)
    f.band:SetHeight(4)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetSize(60, 60)
    f.icon:SetPoint("TOPLEFT", 18, -22)
    f.name = W.Text(f, "GameFontNormalHuge")
    f.name:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 14, -2)
    f.name:SetPoint("RIGHT", f, "RIGHT", -16, 0)
    f.sub = W.Text(f, "GameFontHighlight")
    f.sub:SetPoint("TOPLEFT", 92, -48)
    f.sub:SetPoint("TOPRIGHT", -16, -48)
    f.guild = W.Text(f, "GameFontHighlightSmall")
    f.guild:SetPoint("TOPLEFT", 92, -68)
    f.guild:SetPoint("TOPRIGHT", -16, -68)

    f.tiles = {}
    local tw = (WIDTH - 32 - 16) / 3
    for i = 1, 6 do
        local t = W.Box(f, "pill", true)
        t:SetSize(tw, TILE_H)
        t:SetPoint("TOPLEFT", 16 + ((i - 1) % 3) * (tw + 8), -98 - math.floor((i - 1) / 3) * (TILE_H + 8))
        t.value = W.Text(t, "GameFontNormalLarge", "CENTER")
        t.value:SetPoint("TOPLEFT", 4, -9)
        t.value:SetPoint("TOPRIGHT", -4, -9)
        t.label = W.Text(t, "GameFontDisableSmall", "CENTER")
        t.label:SetPoint("BOTTOMLEFT", 4, 8)
        t.label:SetPoint("BOTTOMRIGHT", -4, 8)
        f.tiles[i] = t
    end
    f.lines = {}
    for i = 1, 6 do
        local y = -230 - (i - 1) * (LINE_H + 6)
        local l = { label = W.Text(f, "GameFontDisableSmall"), value = W.Text(f, "GameFontHighlight", "RIGHT") }
        l.label:SetPoint("TOPLEFT", 20, y)
        l.value:SetPoint("TOPRIGHT", -20, y + 1)
        l.value:SetWidth(WIDTH - 160)
        f.lines[i] = l
    end
    f.foot = W.Text(f, "GameFontDisableSmall", "CENTER")
    f.foot:SetPoint("BOTTOM", 0, 14)

    -- The buttons hang below the card, so they are easy to leave out of the picture.
    local bar = CreateFrame("Frame", nil, f)
    bar:SetSize(WIDTH, 26)
    bar:SetPoint("TOP", f, "BOTTOM", 0, -8)
    f.bar = bar
    local shot = W.Button(bar, "Take Screenshot", 126, 24, function() self:Shoot() end)
    shot:SetPoint("LEFT", 0, 0)
    local text = W.Button(bar, "Copy as Text", 104, 24, function() if self.rec then W.CopyBox(self.data.name, self:Text(self.rec)) end end)
    text:SetPoint("LEFT", shot, "RIGHT", 6, 0)
    local chat = W.Button(bar, "Share in Chat", 104, 24, function() self:ShareInChat() end)
    chat:SetPoint("LEFT", text, "RIGHT", 6, 0)
    local close = W.Button(bar, "Close", 88, 24, function() f:Hide() end)
    close:SetPoint("LEFT", chat, "RIGHT", 6, 0)
    f:SetScript("OnHide", function() sheet:Hide(); bar:Show() end)
    f:Hide()
end

-- One chat line with the best numbers.
function Card:ShareInChat()
    if not self.rec then return end
    local d, parts = self.data, {}
    for i = 1, math.min(5, #d.tiles) do parts[i] = d.tiles[i][1] .. " " .. d.tiles[i][2] end
    self.frame:Hide() -- the share window opens in the same spot
    FS.Share:Open(string.format("%s (%s): %s", d.name, d.sub, table.concat(parts, ", ")))
end

-- Only the card on a dark background, then everything comes back.
function Card:Shoot()
    local f = self.frame
    if self.shooting or not Screenshot then return end
    self.shooting = true
    f.bar:Hide()
    self.sheet:Show()
    if GameTooltip then GameTooltip:Hide() end
    FS:ScheduleTimer(function() pcall(Screenshot) end, 0.2)
    FS:ScheduleTimer(function()
        self.shooting = false
        self.sheet:Hide()
        f.bar:Show()
        FS:Print(W.T("The card is saved in your World of Warcraft Screenshots folder."))
    end, 1.2)
end

function Card:Show(rec)
    if not rec or rec.isAccount and not rec.bestChar then FS:Print(W.T("No character to show yet.")) return end
    if rec.isAccount then rec = rec.bestChar end
    self:Build()
    local f, d = self.frame, self:Data(rec)
    self.rec, self.data = rec, d
    local hex = W.ClassHex(rec.cls)
    f.band:SetColorTexture(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, 1)
    local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[rec.cls or ""]
    if coords then
        f.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        f.icon:SetTexCoord(unpack(coords))
    else
        f.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        f.icon:SetTexCoord(0, 1, 0, 1)
    end
    f.name:SetText(W.CharName(rec))
    f.sub:SetText(d.sub)
    f.guild:SetText((d.title and W.Color(d.title, "ffd100") or "") .. ((d.title and d.guild ~= "") and "   " or "") .. d.guild)
    for i, t in ipairs(f.tiles) do
        local v = d.tiles[i]
        t:SetShown(v ~= nil)
        if v then
            t.value:SetText(v[2])
            t.label:SetText(v[1])
            W.AccentText(t.value)
        end
    end
    local top = #d.tiles > 3 and 0 or (TILE_H + 8) -- one row of numbers: close the gap
    for i, l in ipairs(f.lines) do
        local v = d.lines[i]
        l.label:SetShown(v ~= nil)
        l.value:SetShown(v ~= nil)
        if v then
            local y = -230 + top - (i - 1) * (LINE_H + 6)
            l.label:ClearAllPoints()
            l.label:SetPoint("TOPLEFT", 20, y)
            l.value:ClearAllPoints()
            l.value:SetPoint("TOPRIGHT", -20, y + 1)
            l.label:SetText(v[1])
            l.value:SetText(v[2] .. (v[3] ~= "" and W.Color("  " .. v[3], "aaaaaa") or ""))
        end
    end
    f:SetHeight(230 - top + #d.lines * (LINE_H + 6) + 34)
    f.foot:SetText("FellowshipSync  -  " .. date("%Y-%m-%d"))
    f:Show()
end
