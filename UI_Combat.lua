local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local Combat = FS.Combat
local UI, W = FS.UI, FS.W

local BOARDS = {
    { id = "deaths",  label = "Deaths",         key = "deaths",  title = "Total Deaths per Character" },
    { id = "kills",   label = "Kills",          key = "kills",   title = "Total Kills per Character" },
    { id = "duels",   label = "Duels",          key = "duelsWon", title = "Duels Won / Lost" },
    { id = "mobs",    label = "Enemies (Mobs)", title = "Bestiary: Enemies Slain" },
    { id = "raids",   label = "Dungeons & Raids", title = "Dungeon & Raid Log" },
    { id = "damage",  label = "Damage",         key = "damage",  title = "Total Damage Done" },
    { id = "healing", label = "Healing",        key = "healing", title = "Total Healing Done" },
    { id = "crit",    label = "Largest Hit",    key = "crit",    title = "Largest Single Hit (Blizzard statistic)" },
}

-- The trophy wall above the bestiary: the enemy you clicked (or the most slain one).
local TROPHY_H = 168

function Combat:BuildTrophy(f)
    local t = W.Box(f, "card")
    t:SetPoint("TOPLEFT", 14, -76)
    t:SetPoint("TOPRIGHT", -36, -76)
    t:SetHeight(TROPHY_H)
    W.Wall(t, 0.8)
    t.torch = W.Fire(t, "Torch", 48, 96, 190, 0.55)
    W.PlaceFire(t.torch, "RIGHT", -46, 0, 0.32)
    t.board = W.Picture(t, "Trophy", "ARTWORK", 0)
    t.board:SetSize(146, 146)
    t.board:SetPoint("LEFT", 20, 0)
    t.glyph = t:CreateTexture(nil, "ARTWORK", nil, 3)
    t.glyph:SetSize(80, 80)
    t.glyph:SetPoint("CENTER", t.board, "CENTER", 0, 2)
    W.SetGlyph(t.glyph, "skull", 0.96, 0.88, 0.70)
    t.name = W.Text(t, "GameFontNormalHuge")
    t.name:SetPoint("TOPLEFT", 186, -18)
    t.sub = W.Text(t, "GameFontHighlight")
    t.sub:SetPoint("TOPLEFT", t.name, "BOTTOMLEFT", 0, -5)
    t.sub:SetWidth(600)
    t.plaques = {}
    for i = 1, 3 do t.plaques[i] = W.Plaque(t, 190, 62) end
    self.trophy = t
end

function Combat:Relayout(width)
    if not self.trophy then return end
    local pw = (width - 50 - 186 - 134 - 20) / 3
    for i, p in ipairs(self.trophy.plaques) do
        p:SetWidth(pw)
        p:ClearAllPoints()
        p:SetPoint("BOTTOMLEFT", 186 + (i - 1) * (pw + 10), 16)
    end
end

function Combat:RefreshTrophy()
    local t = self.trophy
    local rows = self.mobRows or {}
    local pick = rows[1]
    for _, r in ipairs(rows) do if r.enemy == self.pickedEnemy then pick = r break end end
    t:SetShown(self.current == "mobs" and pick ~= nil)
    self.mobList.frame:SetPoint("TOPLEFT", 14, pick and -76 - TROPHY_H - 10 or -76)
    if not pick then return end
    local info = self.withQuestie and FS.Questie:Enemy(pick.enemy) or nil
    t.name:SetText(pick.enemy)
    W.Fit(t.name, 600, 24, 14)
    local parts = {}
    if info then
        local level, rank = FS.Questie:LevelText(info), FS.Questie:RankText(info)
        if W.Plain(level) ~= "" then table.insert(parts, W.T("Level") .. " " .. W.Plain(level)) end
        if rank ~= "" then table.insert(parts, W.Plain(rank)) end
        if info.zone and info.zone ~= "" then table.insert(parts, info.zone) end
    end
    t.sub:SetText(#parts > 0 and table.concat(parts, "  -  ") or W.T("Click an enemy in the list to hang its trophy here."))
    t.plaques[1]:Set(W.T("Times Slain"), W.Num(pick.count))
    t.plaques[2]:Set(W.T("Slayers"), W.Num(pick.slayers))
    t.plaques[3]:Set(W.T("Top Slayer"), FS.ShortName(pick.top.rec.fullName) .. " (" .. W.Num(pick.top.count) .. ")")
end

function Combat:Build(parent)
    local f = CreateFrame("Frame", nil, parent)
    self.frame = f
    self.current = "deaths"

    local items = {}
    for _, b in ipairs(BOARDS) do table.insert(items, { id = b.id, label = b.label }) end
    self.tabs = W.SubTabs(f, items, 980, function(id) self.current = id; self:Refresh() end)
    self.tabs:SetPoint("TOPLEFT", 14, -10)

    self.title = W.Text(f, "GameFontNormalLarge")
    self.title:SetPoint("TOPLEFT", 14, -46)
    self.search = W.Search(f, 260, "Search character or owner...", function(q) self.query = q; self:Refresh() end)
    self.search:SetPoint("TOPRIGHT", -36, -44)

    self.charList = W.List(f, {
        { label = "#", width = 36 },
        { label = "Character", width = 380 },
        { label = "Class", width = 110 },
        { label = "Value", width = 170, justify = "RIGHT" },
        { label = "", width = 190, justify = "RIGHT" },
    }, { onClick = function(rec) UI:OpenInspector(rec, self.lastRecs) end })
    local mobColumns = {
        { label = "#", width = 40 },
        { label = "Enemy", width = 330 },
        { label = "Times Slain", width = 120, justify = "RIGHT" },
        { label = "Slayers", width = 70, justify = "RIGHT" },
        { label = "Top Slayer", width = 310, justify = "RIGHT" },
    }
    self.withQuestie = FS.Questie:Available() -- with Questie: level, rank and zone too
    if self.withQuestie then
        mobColumns[2].width, mobColumns[5].width = 230, 220
        table.insert(mobColumns, 3, { label = "Level", width = 130 })
        table.insert(mobColumns, 4, { label = "Zone", width = 170 })
    end
    self.mobList = W.List(f, mobColumns, { noTooltip = true, onTip = function(row, data)
        if not self.withQuestie or not data.enemy or not FS.Questie:Enemy(data.enemy) then return false end
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:AddLine(data.enemy, 1, 0.82, 0)
        return FS.Questie:AddTooltip(data.enemy)
    end, onPick = function(data) if data.enemy then self.pickedEnemy = data.enemy; self:RefreshTrophy() end end,
    emptyText = "No kills recorded yet. Enemies count when they die near you (target or nameplate) and you or your group tagged them." })
    self.raidList = W.List(f, {
        { label = "#", width = 36 }, { label = "Boss", width = 210 }, { label = "Instance", width = 170 },
        { label = "Kills", width = 60, justify = "RIGHT" }, { label = "Wipes", width = 60, justify = "RIGHT" },
        { label = "Fastest Kill", width = 170, justify = "RIGHT" }, { label = "First Kill", width = 170, justify = "RIGHT" },
    }, { onClick = function(rec) UI:OpenInspector(rec) end,
         emptyText = "No boss fights recorded yet. Every boss kill and wipe in dungeons and raids is logged automatically." })
    self.raidList.frame:SetPoint("TOPLEFT", 14, -76)
    self.raidList.frame:SetPoint("BOTTOMRIGHT", -12, 10)
    self.bestiary = W.Text(f, "GameFontHighlightSmall")
    self.bestiary:SetPoint("LEFT", self.title, "RIGHT", 16, 0)
    self.bestiary:SetPoint("RIGHT", self.search, "LEFT", -12, 0)
    self:BuildTrophy(f)
    for _, l in ipairs({ self.charList, self.mobList }) do
        l.frame:SetPoint("TOPLEFT", 14, l == self.mobList and -76 - TROPHY_H - 10 or -76)
        l.frame:SetPoint("BOTTOMRIGHT", -12, 10)
    end
end

if FS.IS_FOREVER then -- the game doesn't tell addons your largest hit there
    for i = #BOARDS, 1, -1 do if BOARDS[i].id == "crit" then table.remove(BOARDS, i) end end
end

local function BoardById(id)
    for _, b in ipairs(BOARDS) do if b.id == id then return b end end
end

function Combat:Refresh()
    if not self.frame then return end
    local board = BoardById(self.current)
    self.charList:SetBoard(board.id)
    self.tabs:Select(self.current, true)
    self.title:SetText(board.title .. "  -  " .. UI.SCOPE_TITLES[UI.currentScope] .. (FS:IsWeekMode() and " (This Week)" or ""))
    self.bestiary:SetText("")
    self.raidList.frame:Hide()
    self.trophy:Hide()
    if board.id == "mobs" then return self:RefreshMobs() end
    if board.id == "raids" then return self:RefreshRaids() end
    local hint = (board.id == "damage" or board.id == "healing") and FS.Meter:Hint()
    if hint then self.bestiary:SetText(W.Color(hint, "ff8800")) end

    self.mobList.frame:Hide()
    self.charList.frame:Show()
    local recs = {}
    for _, r in ipairs(FS:GetFilteredCharacters(UI.currentScope)) do
        if W.Matches(r, self.query) then table.insert(recs, r) end
    end
    FS:SortByStat(recs, board.key)
    self.lastRecs = recs

    local extraLabel = ({ deaths = "K/D Ratio", kills = "K/D Ratio", duels = "Win Rate", damage = "Healing",
                          healing = "Damage", crit = "Total Damage" })[board.id] or ""
    self.charList:SetColumnLabel(4, board.id == "duels" and "Won / Lost" or (FS.STATS[board.key] and FS.STATS[board.key].label) or "Value")
    self.charList:SetColumnLabel(5, extraLabel)

    local rows = {}
    for i, r in ipairs(recs) do
        local value = W.FormatStat(board.key, FS:GetValue(r, board.key))
        local extra = ""
        if board.id == "deaths" or board.id == "kills" then
            extra = string.format("%.2f", FS:GetValue(r, "kills") / math.max(1, FS:GetValue(r, "deaths")))
        elseif board.id == "duels" then
            local won, lost = FS:GetValue(r, "duelsWon"), FS:GetValue(r, "duelsLost")
            value = W.Num(won) .. " / " .. W.Num(lost)
            extra = (won + lost) > 0 and string.format("%d%%", math.floor(won / (won + lost) * 100 + 0.5)) or "-"
        elseif board.id == "damage" then extra = W.Short(FS:GetValue(r, "healing"))
        elseif board.id == "healing" then extra = W.Short(FS:GetValue(r, "damage"))
        elseif board.id == "crit" then extra = W.Short(FS:GetValue(r, "damage")) end
        rows[i] = {
            rec = r, isSelf = r.isMyChar and UI.currentScope ~= "solo",
            cells = { W.Rank(i), W.Label(r), r.isAccount and "" or UI:FormatClassText(r.cls), W.RankValue(i, value), extra },
        }
    end
    self.charList:SetRows(rows)
end

function Combat:RefreshMobs()
    self.charList.frame:Hide()
    self.mobList.frame:Show()
    local totals, slayers, top = {}, {}, {}
    local kills = 0
    for _, r in ipairs(FS:GetScopeCharacters(UI.currentScope)) do
        for name, count in pairs(r.mobs or {}) do
            totals[name] = (totals[name] or 0) + count
            slayers[name] = (slayers[name] or 0) + 1
            kills = kills + count
            if not top[name] or count > top[name].count then top[name] = { rec = r, count = count } end
        end
    end
    local list, kinds = {}, 0
    local Known = function(name) return self.withQuestie and FS.Questie:Enemy(name) or nil end
    for name, count in pairs(totals) do
        kinds = kinds + 1
        local info = Known(name)
        if not self.query or self.query == "" or name:lower():find(self.query, 1, true)
            or (info and info.zone and info.zone:lower():find(self.query, 1, true)) then
            table.insert(list, { name = name, count = count })
        end
    end
    table.sort(list, function(a, b)
        if a.count == b.count then return a.name < b.name end
        return a.count > b.count
    end)
    self.bestiary:SetText(string.format("%s enemy types discovered  -  %s kills", W.Color(W.Num(kinds), "ffd100"), W.Color(W.Num(kills), "ffd100")))

    local rows = {}
    for i, m in ipairs(list) do
        local t = top[m.name]
        rows[i] = { enemy = m.name, count = m.count, slayers = slayers[m.name], top = t, cells = { W.Rank(i), W.Color(m.name, "ffd100"), W.RankValue(i, W.Num(m.count)), W.Num(slayers[m.name]),
                              W.CharName(t.rec) .. W.Color(" (" .. W.Num(t.count) .. ")", "888888") } }
        if self.withQuestie then
            local info = Known(m.name)
            local level, rank = FS.Questie:LevelText(info), FS.Questie:RankText(info)
            table.insert(rows[i].cells, 3, rank ~= "" and (level .. "  " .. W.Color(rank, "ff8000")) or level)
            table.insert(rows[i].cells, 4, info and info.zone or "")
            rows[i].sv = { [3] = info and (info.maxLevel or info.minLevel) or nil }
        end
    end
    self.mobRows = rows
    self:RefreshTrophy()
    self.mobList:SetRows(rows)
end

-- Every boss in view: kills and wipes (each group member counts their own), the
-- fastest kill and who killed it first. The "Wall of Shame" names the top wiper.
function Combat:RefreshRaids()
    self.charList.frame:Hide()
    self.mobList.frame:Hide()
    self.raidList.frame:Show()
    local bosses, wipers = {}, {}
    local kills, wipes = 0, 0
    for _, r in ipairs(FS:GetScopeCharacters(UI.currentScope)) do
        for name, e in pairs(r.encounters or {}) do
            local b = bosses[name]
            if not b then
                b = { name = name, instance = e.instance, kills = 0, wipes = 0 }
                bosses[name] = b
            end
            b.kills, b.wipes = b.kills + (e.kills or 0), b.wipes + (e.wipes or 0)
            kills, wipes = kills + (e.kills or 0), wipes + (e.wipes or 0)
            if e.best and (not b.best or e.best < b.best) then b.best, b.bestRec = e.best, r end
            if e.first and (not b.first or e.first < b.first) then b.first, b.firstRec = e.first, r end
            wipers[r] = (wipers[r] or 0) + (e.wipes or 0)
        end
    end
    local list = {}
    for _, b in pairs(bosses) do
        local hay = (b.name .. " " .. tostring(b.instance)):lower()
        if not self.query or self.query == "" or hay:find(self.query, 1, true) then table.insert(list, b) end
    end
    table.sort(list, function(a, b)
        if a.kills ~= b.kills then return a.kills > b.kills end
        return a.name < b.name
    end)
    local shame, shameN = nil, 0
    for r, n in pairs(wipers) do if n > shameN then shame, shameN = r, n end end
    self.bestiary:SetText(string.format("%s bosses  -  %s kills  -  %s wipes%s", W.Color(W.Num(#list), "ffd100"),
        W.Color(W.Num(kills), "1eff00"), W.Color(W.Num(wipes), "ff5555"),
        shame and ("   Wall of Shame: " .. W.CharName(shame) .. W.Color(" (" .. W.Num(shameN) .. " wipes)", "ff5555")) or ""))
    local rows = {}
    for i, b in ipairs(list) do
        rows[i] = { rec = b.firstRec or b.bestRec, cells = {
            W.Rank(i), W.Color(b.name, "ff8000"), W.Color(b.instance or "?", "aaaaaa"), W.Num(b.kills),
            b.wipes > 0 and W.Color(W.Num(b.wipes), "ff5555") or "0",
            b.best and (W.FightTime(b.best) .. "  " .. W.CharName(b.bestRec)) or W.Color("-", "666666"),
            b.firstRec and (W.CharName(b.firstRec) .. W.Color(" " .. date("%d.%m", b.first), "888888")) or W.Color("-", "666666") } }
    end
    self.raidList:SetRows(rows)
end
