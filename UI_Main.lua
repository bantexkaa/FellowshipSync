local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local UI = FS.UI
local W = FS.W

UI.FONT_PATHS = {
    ["Standard Modern"] = "Fonts\\FRIZQT__.TTF",
    ["Classic WoW"]     = "Fonts\\ARIALN.TTF",
    ["Quest Log"]       = "Fonts\\MORPHEUS.TTF",
    ["Combat Damage"]   = "Fonts\\SKURRI.TTF",
    ["Vanilla Chat"]    = "Fonts\\2002.TTF"
}

UI.CLASS_COLORS = {
    WARRIOR = "c79c6e",
    PALADIN = "f58cba",
    HUNTER  = "abd473",
    ROGUE   = "fff569",
    PRIEST  = "ffffff",
    MAGE    = "40c7eb",
    WARLOCK = "8787ed",
    SHAMAN  = "0070de",
    DRUID   = "ff7d0a"
}

-- Uses the game's own class colours, so Death Knight, Monk, Demon Hunter and
-- Evoker are coloured too, and shows the localized class name.
UI.currentScope = "solo"
UI.timeMode = "all"

-- Main-tab groups (each page stays a module; groups just bundle them).
UI.GROUPS = {
    { label = "Leaderboards", icon = "cup", mods = { "Dashboard", "Combat", "Misc", "FactionWar" } },
    { label = "Players",      icon = "helm",  mods = { "Profiles", "Records", "Progress" } },
    { label = "History",      icon = "book",         mods = { "Deathlog", "Chronicle" } },
    { label = "Fellowship",   icon = "people", mods = { "FellowshipUI" } },
    { label = "Guild",        icon = "flag",          mods = { "GuildUI" } },
    { label = "Options",      icon = "gear",          mods = { "Options" } },
}

-- The tabs, in order. Each module implements :Build(parent) -> sets .frame, and :Refresh().
UI.VIEWS = {
    { label = "Hall of Fame", mod = "Dashboard" },
    { label = "Deathlog",     mod = "Deathlog" },
    { label = "Combat",       mod = "Combat" },
    { label = "Misc & Gear",  mod = "Misc" },
    { label = "Profiles",     mod = "Profiles" },
    { label = "Faction War",  mod = "FactionWar" },
    { label = "Chronicle",    mod = "Chronicle" },
    { label = "Fellowship",   mod = "FellowshipUI" },
    { label = "Records",      mod = "Records" },
    { label = "Progress",     mod = "Progress" },
    { label = "Guild",        mod = "GuildUI" },
    { label = "Options",      mod = "Options" },
}
UI.SCOPES = {
    { id = "solo",    label = "My Characters" },
    { id = "guild",   label = "Guild" },
    { id = "network", label = "Network" },
    { id = "netaccs", label = "Accounts" },
}
UI.SCOPE_TITLES = { solo = "My Characters", guild = "Guild", network = "Full Network", netaccs = "Network Accounts" }

function UI:FormatClassText(cls)
    return W.Color(W.ClassName(cls), W.ClassHex(cls))
end

function UI:GetActiveFont()
    local name = FS.db and FS.db.profile.font or "Standard Modern"
    return self.FONT_PATHS[name] or "Fonts\\FRIZQT__.TTF"
end

-- The window: a header across the top, a rail with the main pages on the left, the page beside it.
UI.PAGE_WIDTH = 1010 -- the narrowest a page gets
UI.RAIL, UI.HEADER = 100, 50
local EDGE = 9 -- the bronze frame
UI.MIN_WIDTH, UI.MIN_HEIGHT = UI.PAGE_WIDTH + UI.RAIL + 2 * EDGE + 14, 820
local LEFT = EDGE + UI.RAIL + 7
UI.PAGE_LEFT = LEFT
function UI:ContentWidth()
    return math.max(self.MIN_WIDTH, self.MainFrame and self.MainFrame:GetWidth() or 0) - (self.MIN_WIDTH - self.PAGE_WIDTH)
end

-- The parts with a fixed place follow the window's width.
function UI:Relayout()
    if not self.MainFrame or not self.groupTabs then return end
    for _, bar in ipairs(W.subTabBars or {}) do bar:Stretch(self:ContentWidth() - self.PAGE_WIDTH) end
    -- pages that place their cards by hand
    for _, page in ipairs({ FS.FactionWar, FS.Inspector, FS.FellowshipUI, FS.Records, FS.Dashboard, FS.Deathlog, FS.Combat, FS.GuildUI }) do
        if page and page.frame and page.Relayout then page:Relayout(self:ContentWidth()) end
    end
end

function UI:InitializeFrame()
    if self.MainFrame then return end
    local pos = FS.db.profile.framePos

    local f = CreateFrame("Frame", "FellowshipSyncMainFrame", UIParent, "BackdropTemplate")
    f:SetSize(self.MIN_WIDTH, self.MIN_HEIGHT)
    if pos then
        f:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3])
    else
        f:SetPoint("CENTER")
    end
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, _, x, y = self:GetPoint()
        FS.db.profile.framePos = { point, x, y } -- current profile, even after switching
    end)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent", function(self) if self:IsShown() then self:Hide(); FS:Print("Window closed for combat.") end end)
    f:Hide()
    tinsert(UISpecialFrames, "FellowshipSyncMainFrame")
    self.MainFrame = f
    -- Resizable from the bottom-right corner (never smaller than the design size).
    local size = FS.db.profile.windowSize
    if size and tonumber(size[1]) and tonumber(size[2]) then
        f:SetSize(math.max(self.MIN_WIDTH, size[1]), math.max(self.MIN_HEIGHT, size[2]))
    end
    f:SetResizable(true)
    if f.SetResizeBounds then f:SetResizeBounds(self.MIN_WIDTH, self.MIN_HEIGHT, 2400, 1600)
    elseif f.SetMinResize then f:SetMinResize(self.MIN_WIDTH, self.MIN_HEIGHT); f:SetMaxResize(2400, 1600) end
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -11, 11)
    grip:SetFrameLevel(f:GetFrameLevel() + 45)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        FS.db.profile.windowSize = { math.floor(f:GetWidth()), math.floor(f:GetHeight()) }
        UI:RefreshActiveTab()
    end)
    self.resizeGrip = grip

    -- Header: name, All-Time / This Week, scope filter, close.
    local head = CreateFrame("Frame", nil, f, "BackdropTemplate")
    head:SetPoint("TOPLEFT", EDGE, -EDGE)
    head:SetPoint("TOPRIGHT", -EDGE, -EDGE)
    head:SetHeight(self.HEADER)
    head.line = head:CreateTexture(nil, "ARTWORK")
    head.line:SetPoint("BOTTOMLEFT")
    head.line:SetPoint("BOTTOMRIGHT")
    head.line:SetHeight(2)
    self.header = head
    local rail = CreateFrame("Frame", nil, f, "BackdropTemplate")
    rail:SetPoint("TOPLEFT", head, "BOTTOMLEFT")
    rail:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", EDGE, EDGE)
    rail:SetWidth(self.RAIL)
    rail.line = rail:CreateTexture(nil, "ARTWORK")
    rail.line:SetPoint("TOPRIGHT")
    rail.line:SetPoint("BOTTOMRIGHT")
    rail.line:SetWidth(2)
    self.rail = rail

    local logo = head:CreateTexture(nil, "ARTWORK")
    logo:SetSize(34, 34)
    logo:SetPoint("LEFT", 14, 1)
    logo:SetTexture("Interface\\AddOns\\FellowshipSync\\Media\\Logo")
    self.logo = logo
    local title = W.Text(head, "GameFontHighlightLarge", nil, 21)
    title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
    title:SetText("FellowshipSync")
    self.titleText = title
    local version = W.Text(rail, "GameFontDisableSmall", "CENTER")
    version:SetPoint("BOTTOM", -1, 10)
    version:SetText("v" .. FS.VERSION)

    self.timeButtons = {}
    local prev
    for _, t in ipairs({ { id = "all", label = "All-Time" }, { id = "week", label = "This Week" } }) do
        local b = W.Button(head, t.label, 86, 26, function() UI:SetTimeMode(t.id) end)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", -1, 0) else b:SetPoint("RIGHT", head, "RIGHT", -(4 * 115 + 50 + 20 + 85), 1) end
        b.id = t.id
        table.insert(self.timeButtons, b)
        prev = b
    end

    self.scopeButtons = {}
    prev = nil
    for _, s in ipairs(self.SCOPES) do
        local b = W.Button(head, s.label, 116, 26, function() UI:SetScope(s.id) end)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", -1, 0) else b:SetPoint("LEFT", self.timeButtons[2], "RIGHT", 20, 0) end
        b.id = s.id
        table.insert(self.scopeButtons, b)
        prev = b
    end

    local close = CreateFrame("Button", nil, head, "UIPanelCloseButton")
    close:SetPoint("RIGHT", -6, 1)
    close:SetScript("OnClick", function() f:Hide() end)

    -- Main pages on the rail: six groups; a group with several pages gets a section row above the page.
    self.modIndex = {}
    for i, v in ipairs(self.VIEWS) do self.modIndex[v.mod] = i end
    self.groupOf, self.lastInGroup = {}, {}
    for g, group in ipairs(self.GROUPS) do
        for _, mod in ipairs(group.mods) do if self.modIndex[mod] then self.groupOf[self.modIndex[mod]] = g end end
    end
    for i in ipairs(self.VIEWS) do -- anything not grouped gets its own group
        if not self.groupOf[i] then
            table.insert(self.GROUPS, { label = self.VIEWS[i].label, mods = { self.VIEWS[i].mod } })
            self.groupOf[i] = #self.GROUPS
        end
    end
    self.groupTabs = {}
    for g, group in ipairs(self.GROUPS) do
        local tab = W.Button(rail, group.label, self.RAIL - 2, 82, function() UI:SelectGroup(g) end)
        tab:SetPoint("TOPLEFT", rail, "TOPLEFT", 0, -8 - (g - 1) * 83)
        tab.text:ClearAllPoints()
        tab.text:SetPoint("BOTTOMLEFT", 2, 12)
        tab.text:SetPoint("BOTTOMRIGHT", -2, 12)
        tab.icon = tab:CreateTexture(nil, "ARTWORK")
        tab.icon:SetSize(40, 40)
        tab.icon:SetPoint("TOP", 0, -10)
        tab.mark = tab:CreateTexture(nil, "OVERLAY") -- bronze strip on the open page
        tab.mark:SetPoint("TOPLEFT")
        tab.mark:SetPoint("BOTTOMLEFT")
        tab.mark:SetWidth(4)
        function tab:UpdateLook()
            local skin = FS.Style:Skin()
            local look = self.active and skin.buttonActive or skin.button
            local bd = FS.Style:StoneBackdrop(0)
            if self.appliedBackdrop ~= bd then self:SetBackdrop(bd); self.appliedBackdrop = bd end
            FS.Style:Fill(self, self.active and { look.bg[1] * 0.72, look.bg[2] * 0.72, look.bg[3] * 0.72 } or skin.rail, self.active and 1 or 0)
            self.text:SetTextColor(look.text[1], look.text[2], look.text[3], 1)
            local c = self.active and skin.text.heading or skin.roles.accent[2]
            W.SetGlyph(self.icon, group.icon or "helm", c[1], c[2], c[3])
            self.mark:SetColorTexture(look.edge[1], look.edge[2], look.edge[3], self.active and 1 or 0)
            self.lip:SetColorTexture(0, 0, 0, 0)
        end
        tab:UpdateLook()
        self.groupTabs[g] = tab
    end
    -- Section row: the pages of the selected group
    self.tabs = {}
    for i, v in ipairs(self.VIEWS) do
        local b = W.Button(f, v.label, 126, 24, function() UI:SelectTab(i) end)
        b:Hide()
        self.tabs[i] = b
    end
    -- Search everything
    self.globalSearch = W.Search(f, 240, "Search everything...", function(q) FS.GlobalSearch:Show(q) end)
    self.globalSearch:SetPoint("TOPRIGHT", f, "TOPRIGHT", -EDGE - 7, -EDGE - self.HEADER - 7)
    -- One "?" in the top bar explains whichever page and section is open (it never overlaps page content).
    local help = W.Button(f, "?", 24, 24)
    help:SetPoint("RIGHT", self.globalSearch, "LEFT", -8, 0)
    help:SetScript("OnEnter", function(btn)
        local view = UI.inspecting and FS.Inspector or FS[UI.VIEWS[UI.currentTab].mod]
        local mod = UI.inspecting and "Inspector" or UI.VIEWS[UI.currentTab].mod
        GameTooltip:SetOwner(btn, "ANCHOR_BOTTOMLEFT")
        GameTooltip:AddLine(W.Plain(view and view.title and view.title.GetText and view.title:GetText() or W.T(UI.VIEWS[UI.currentTab].label)), 1, 0.82, 0)
        GameTooltip:AddLine(FS.HelpText(mod, view and view.current), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    help:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.helpButton = help

    -- Content area, news ticker and status line.
    local content = W.Box(f, "panel")
    content:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT, -EDGE - self.HEADER - 38)
    content:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -EDGE - 7, EDGE + 32)
    self.ContentFrame = content
    -- Share / Export for whatever you're looking at
    self.shareButton = W.Button(f, "Share", 80, 22, function() FS.Share:ShareCurrent() end)
    self.shareButton:SetPoint("BOTTOMLEFT", LEFT, EDGE + 5)
    self.exportButton = W.Button(f, "Export", 80, 22, function() FS.Share:ExportCurrent() end)
    self.exportButton:SetPoint("LEFT", self.shareButton, "RIGHT", 4, 0)

    self.statusText = W.Text(f, "GameFontDisableSmall", "RIGHT")
    self.statusText:SetPoint("BOTTOMRIGHT", -EDGE - 24, EDGE + 11)
    self.statusText:SetWidth(260)

    if FS.Extras.BuildTicker then FS.Extras:BuildTicker(f) end

    for _, v in ipairs(self.VIEWS) do
        local mod = FS[v.mod]
        if mod and mod.Build then
            mod:Build(content)
            if mod.frame then mod.frame:SetAllPoints(content); mod.frame:Hide() end

        end
    end
    FS.Inspector:Build(content)
    FS.Inspector.frame:SetAllPoints(content)
    FS.Inspector.frame:Hide()

    self:Relayout()
    f:HookScript("OnSizeChanged", function() UI:Relayout() end)

    self.currentTab = 1
    self:ApplyTheme()
    self:SetScope(self.currentScope, true)
    self:SetTimeMode(self.timeMode, true)
    self:SelectTab(1)
end

function UI:ApplyWindowLook()
    local Style = FS.Style
    local skin = Style:Skin()
    self.header:SetBackdrop(Style:StoneBackdrop(0))
    Style:Fill(self.header, skin.header)
    self.rail:SetBackdrop(Style:StoneBackdrop(0))
    Style:Fill(self.rail, skin.rail)
    local e = skin.buttonActive.edge
    self.header.line:SetColorTexture(e[1] * 0.85, e[2] * 0.85, e[3] * 0.85, 1)
    self.rail.line:SetColorTexture(e[1] * 0.6, e[2] * 0.6, e[3] * 0.6, 1)
end

function UI:ApplyTheme()
    if not self.MainFrame then return end
    FS.Style:ApplyMain()      -- frame, stone, shadow, scale
    self:ApplyWindowLook()    -- header and rail
    W.Reskin()                -- cards, panels, buttons, sub-tab strips
    FS.Style:ApplyFonts()     -- font and outline everywhere
    if FS.Extras.ApplyTickerVisibility then FS.Extras:ApplyTickerVisibility() end
    self:UpdateButtons()
    self:RefreshActiveTab()
end

function UI:UpdateButtons()
    for _, b in ipairs(self.scopeButtons or {}) do b:SetActive(b.id == self.currentScope) end
    for _, b in ipairs(self.timeButtons or {}) do b:SetActive(b.id == self.timeMode) end
    local group = self.groupOf and self.groupOf[self.currentTab] or 1
    for g, t in ipairs(self.groupTabs or {}) do t:SetActive(g == group and not self.inspecting) end
    -- section row: the selected group's pages (only when it has more than one)
    local x = 0
    local mods = self.GROUPS[group] and self.GROUPS[group].mods or {}
    for i, b in ipairs(self.tabs or {}) do
        local inGroup = self.groupOf[i] == group and #mods > 1
        b:SetShown(inGroup)
        if inGroup then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", self.MainFrame, "TOPLEFT", LEFT + x, -EDGE - self.HEADER - 7)
            x = x + 125
            b:SetActive(i == self.currentTab and not self.inspecting)
        end
    end
    -- Unread guild notices show on the Guild group.
    for g, grp in ipairs(self.GROUPS or {}) do
        for _, mod in ipairs(grp.mods) do
            if mod == "GuildUI" and self.groupTabs and self.groupTabs[g] then
                local unread = FS.Officer.UnreadNotices and FS.Officer:UnreadNotices() or 0
                self.groupTabs[g].text:SetText(unread > 0 and string.format("%s (%d)", W.T(grp.label), unread) or W.T(grp.label))
            end
        end
    end
end

function UI:SelectGroup(g)
    local group = self.GROUPS[g]
    if not group then return end
    self:SelectTab(self.lastInGroup[g] or self.modIndex[group.mods[1]] or 1)
end

function UI:SetScope(scope, silent)
    self.currentScope = scope or "solo"
    self:UpdateButtons()
    if not silent then self:RefreshActiveTab() end
end

function UI:SetTimeMode(mode, silent)
    self.timeMode = mode or "all"
    self:UpdateButtons()
    if not silent then self:RefreshActiveTab() end
end

function UI:HideAllViews()
    for _, v in ipairs(self.VIEWS) do
        local mod = FS[v.mod]
        if mod and mod.frame then mod.frame:Hide() end
    end
    if FS.Inspector.frame then FS.Inspector.frame:Hide() end
end

function UI:SelectTab(index)
    self.currentTab = index or 1
    if self.groupOf and self.groupOf[self.currentTab] then self.lastInGroup[self.groupOf[self.currentTab]] = self.currentTab end
    self.inspecting = false
    self:HideAllViews()
    local mod = FS[self.VIEWS[self.currentTab].mod]
    if mod and mod.frame then mod.frame:Show() end
    self:UpdateButtons()
    self:RefreshActiveTab()
end

-- Opens the deep-dive inspector for a character (or an account's best character).
function UI:OpenInspector(rec, context)
    if not rec then return end
    if rec.isAccount then rec = rec.bestChar or rec.chars and rec.chars[1] end
    if not rec then return end
    self.inspecting = true
    self:HideAllViews()
    FS.Inspector.frame:Show()
    FS.Inspector:Load(rec, context)
    self:UpdateButtons()
end

function UI:CloseInspector()
    self:SelectTab(self.currentTab)
end

function UI:RefreshActiveTab()
    if not self.MainFrame then return end
    local count = #FS:GetFilteredCharacters(self.currentScope)
    self.statusText:SetText(string.format("%s  |  %d %s  |  %s", self.SCOPE_TITLES[self.currentScope] or "",
        count, self.currentScope == "netaccs" and "accounts" or "characters",
        self.timeMode == "week" and "This Week" or "All-Time"))
    if FS.Extras.RefreshTicker then FS.Extras:RefreshTicker() end
    if self.inspecting then
        FS.Inspector:Refresh()
        return
    end
    local mod = FS[self.VIEWS[self.currentTab].mod]
    if mod and mod.Refresh then mod:Refresh() end
end
