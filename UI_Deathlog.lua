local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local Deathlog = FS.Deathlog
local UI, W = FS.UI, FS.W

local ENTRY_H, YARD_H = 62, 236

function Deathlog:Build(parent)
    local f = CreateFrame("Frame", nil, parent)
    self.frame = f
    self.title = W.Text(f, "GameFontNormalLarge")
    self.title:SetPoint("TOPLEFT", 14, -12)
    self.sub = W.Text(f, "GameFontDisableSmall")
    self.sub:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", 0, -1)
    self.sub:SetText("Every death with zone, killer and famous last words (the last thing you said before dying).")
    self.prediction = W.Text(f, "GameFontNormalSmall")
    self.prediction:SetPoint("TOPRIGHT", -36, -44)
    self.prediction:SetWidth(460)

    self.search = W.Search(f, 300, "Search character, owner, killer or zone...", function(q) self.query = q; self:Refresh() end)
    self.search:SetPoint("TOPRIGHT", -36, -12)

    -- The graveyard: the three latest deaths.
    local y = W.Box(f, "card")
    y:SetPoint("TOPLEFT", 14, -66)
    y:SetPoint("TOPRIGHT", -36, -66)
    y:SetHeight(YARD_H)
    W.Wall(y, 0.62)
    y.graves, y.candles = {}, {}
    for i = 1, 3 do
        local g = W.Grave(y, i == 1 and 232 or 212, i == 1 and 222 or 202)
        g:SetScript("OnClick", function(btn) if btn.rec then UI:OpenInspector(btn.rec) end end)
        g:SetScript("OnEnter", function(btn)
            if not btn.rec then return end
            GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
            GameTooltip:AddLine(W.CharName(btn.rec))
            for _, line in ipairs(btn.tip or {}) do GameTooltip:AddLine(line, 1, 1, 1, true) end
            GameTooltip:Show()
        end)
        g:SetScript("OnLeave", function() GameTooltip:Hide() end)
        y.graves[i] = g
    end
    for i, size in ipairs({ 58, 44, 50, 60 }) do y.candles[i] = W.Fire(y, "Candle", size / 2, size, i > 2 and 96 or 150, 0.5) end
    self.yard = y

    self.scroll, self.content = W.ScrollArea(f)
    self.scroll:SetPoint("TOPLEFT", 14, -66 - YARD_H - 10)
    self.scroll:SetPoint("BOTTOMRIGHT", -36, 10)
    self.entries = {}
    self.empty = W.Text(f, "GameFontDisable", "CENTER")
    self.empty:SetPoint("CENTER", self.yard, "CENTER")
    self.empty:SetText("No deaths recorded in this view. Stay safe out there!")
end

-- Latest death in the middle, the two before it on each side.
function Deathlog:Relayout(width)
    if not self.yard then return end
    local step = math.min(330, (width - 50) / 3)
    for i, g in ipairs(self.yard.graves) do
        g:ClearAllPoints()
        g:SetPoint("BOTTOM", ({ 0, -step, step })[i], 3)
    end
    for i, x in ipairs({ -step * 0.5, step * 0.5, -step * 1.5 + 30, step * 1.5 - 30 }) do W.PlaceFire(self.yard.candles[i], "BOTTOM", x, 6, 0.22) end
end

function Deathlog:RefreshYard(deaths)
    for i, g in ipairs(self.yard.graves) do
        local item = deaths[i]
        g:SetShown(item ~= nil)
        g.rec = item and item.rec
        if item then
            local d = item.d
            g:Set(FS.ShortName(item.rec.fullName), {
                d.lvl and (W.T("Level") .. " " .. d.lvl) or W.ClassName(item.rec.cls),
                string.format(W.T("Slain by %s"), W.Plain(d.killer or W.T("Unknown"))),
                (d.zone and d.zone ~= "") and d.zone or W.Date(d.t),
            }, d.words and ('"' .. d.words .. '"') or "")
            g.tip = { string.format(W.T("Slain by %s"), W.Plain(d.killer or W.T("Unknown"))), tostring(d.zone or ""), W.Date(d.t), d.words and ('"' .. d.words .. '"') or nil }
        end
    end
end

function Deathlog:GetEntry(i)
    if self.entries[i] then return self.entries[i] end
    local e = CreateFrame("Button", nil, self.content, "BackdropTemplate")
    e:SetBackdrop(W.FLAT)
    e:SetHeight(ENTRY_H)
    e.date = W.Text(e, "GameFontDisableSmall")
    e.date:SetPoint("TOPLEFT", 10, -7)
    e.zone = W.Text(e, "GameFontDisableSmall", "RIGHT")
    e.zone:SetPoint("TOPRIGHT", -10, -7)
    e.body = W.Text(e, "GameFontHighlight")
    e.body:SetPoint("TOPLEFT", 10, -24)
    e.body:SetPoint("RIGHT", e, "RIGHT", -10, 0)
    e.quote = W.Text(e, "GameFontNormalSmall")
    e.quote:SetPoint("TOPLEFT", 10, -43)
    e.quote:SetPoint("RIGHT", e, "RIGHT", -10, 0)
    e.bar = e:CreateTexture(nil, "ARTWORK")
    e.bar:SetPoint("TOPLEFT")
    e.bar:SetPoint("BOTTOMLEFT")
    e.bar:SetWidth(3)
    e.bar:SetColorTexture(0.8, 0.15, 0.15, 0.9)
    local hl = e:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.2, 0.2, 0.08)
    e:SetScript("OnClick", function(self) if self.rec then UI:OpenInspector(self.rec) end end)
    self.entries[i] = e
    return e
end

function Deathlog:Refresh()
    if self.prediction then
        local line = FS.DeathPrediction and FS.DeathPrediction(FS:GetMyRecord())
        self.prediction:SetText(line and W.Color(line, "ff9a8a") or "")
    end
    if not self.frame then return end
    local scope = UI.currentScope
    self.title:SetText("Deathlog  -  " .. UI.SCOPE_TITLES[scope] .. (FS:IsWeekMode() and " (This Week)" or ""))

    local deaths = {}
    local since = FS:IsWeekMode() and FS:WeekStart() or 0
    for _, rec in ipairs(FS:GetScopeCharacters(scope)) do
        for _, d in ipairs(rec.deathLog or {}) do
            local hay = table.concat({ tostring(rec.fullName), tostring(rec.owner), tostring(d.killer), tostring(d.zone) }, " "):lower()
            local matches = not self.query or self.query == "" or hay:find(self.query, 1, true)
            if (d.t or 0) >= since and matches then
                table.insert(deaths, { rec = rec, d = d })
            end
        end
    end
    table.sort(deaths, function(a, b) return (a.d.t or 0) > (b.d.t or 0) end)
    for i = #deaths, 201, -1 do deaths[i] = nil end

    self:RefreshYard(deaths)
    local width = math.max(600, self.scroll:GetWidth() or 960)
    self.content:SetWidth(width)
    for i, item in ipairs(deaths) do
        local e, rec, d = self:GetEntry(i), item.rec, item.d
        e.rec = rec
        e:SetWidth(width)
        e:ClearAllPoints()
        e:SetPoint("TOPLEFT", 0, -(i - 1) * (ENTRY_H + 6))
        e:SetBackdropColor(0.135, 0.085, 0.075, 0.95)
        e:SetBackdropBorderColor(0.40, 0.19, 0.14, 1)
        e.date:SetText(W.Date(d.t))
        e.zone:SetText(d.zone ~= "" and d.zone or "Unknown zone")
        local killer = W.Color(d.killer or "Unknown", "ff4040")
        if d.kdesc and d.kdesc ~= "" then killer = killer .. W.Color(" (" .. d.kdesc .. ")", "aaaaaa") end
        local owner = rec.owner and W.Color(string.format(" (%s - %s GS)", rec.owner, W.Num(rec.gs)), "888888") or ""
        e.body:SetText(string.format("%s%s%s was killed by %s%s.", W.CharName(rec), owner, W.Badge(rec), killer,
            d.lvl and (" at level " .. d.lvl) or ""))
        if d.words then
            e.quote:SetText(W.Color('Famous last words: "' .. d.words .. '"', "ffd100"))
        else
            e.quote:SetText(W.Color("No last words. They went quietly.", "666666"))
        end
        e:Show()
    end
    for i = #deaths + 1, #self.entries do self.entries[i]:Hide() end
    self.content:SetHeight(math.max(10, #deaths * (ENTRY_H + 6)))
    self.empty:SetShown(#deaths == 0)
end
