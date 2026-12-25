local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local UI, W = FS.UI, FS.W
local Style = FS.Style

---------------------------------------------------------------------------
-- Appearance: the look (stone, frames, colours, headings) and the text font.
-- Fonts from LibSharedMedia-3.0 are added when another addon provides it
-- (SharedMedia, ElvUI, ...).
---------------------------------------------------------------------------

local WHITE = "Interface\\Buttons\\WHITE8x8"
local STANDARD_FONT = "Fonts\\FRIZQT__.TTF"

-- The looks themselves are data files (Skin_WarHall.lua is the first one).
Style.SKINS = Style.SKINS or {}
function Style:Skin()
    local id = FS.db and FS.db.profile.skin
    for _, skin in ipairs(self.SKINS) do if skin.id == id then return skin end end
    return self.SKINS[1]
end
function UI:GetActivePalette() return Style:Skin().palette end
function Style:Tex(name) return self:Skin().dir .. name end

---------------------------------------------------------------------------
-- Catalogues
---------------------------------------------------------------------------

Style.FONTS = {
    { "Standard Modern", "Fonts\\FRIZQT__.TTF" },
    { "Classic WoW", "Fonts\\ARIALN.TTF" },
    { "Quest Log", "Fonts\\MORPHEUS.TTF" },
    { "Combat Damage", "Fonts\\SKURRI.TTF" },
    { "Vanilla Chat", "Fonts\\2002.TTF" },
    { "Vanilla Chat Bold", "Fonts\\2002B.TTF" },
    { "Storybook", "Fonts\\K_Pagetext.TTF" },
    { "Impact", "Fonts\\K_Damage.TTF" },
    { "Friz Quadrata Cyrillic", "Fonts\\FRIZQT___CYR.TTF" },
    { "Morpheus Cyrillic", "Fonts\\MORPHEUS_CYR.TTF" },
    { "Skurri Cyrillic", "Fonts\\SKURRI_CYR.TTF" },
}
Style.OUTLINES = { { "none", "No outline" }, { "OUTLINE", "Outline" }, { "THICKOUTLINE", "Thick outline" },
                   { "MONOCHROME", "Pixel (monochrome)" }, { "OUTLINE, MONOCHROME", "Pixel outline" } }
local function LSM() return LibStub and LibStub("LibSharedMedia-3.0", true) end

-- Names for a dropdown: built-in entries first, then SharedMedia ones not already listed.
local function Names(builtin, mediaType)
    local names, seen = {}, {}
    for _, e in ipairs(builtin) do table.insert(names, e[1]); seen[e[1]] = true end
    local lsm = LSM()
    if lsm and lsm.List then
        local extra = {}
        for _, name in ipairs(lsm:List(mediaType) or {}) do if not seen[name] then table.insert(extra, name) end end
        table.sort(extra)
        for _, name in ipairs(extra) do table.insert(names, name) end
    end
    return names
end
function Style:FontNames() return Names(self.FONTS, "font") end

local function Find(list, name) for _, e in ipairs(list) do if e[1] == name then return e end end end

-- A font that this game version doesn't ship would make text disappear: test it first.
Style.validFont = {}
function Style:IsValidFont(path)
    if self.validFont[path] == nil then
        self.probe = self.probe or UIParent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        local ok, result = pcall(self.probe.SetFont, self.probe, path, 12, "")
        self.validFont[path] = ok and result ~= false
    end
    return self.validFont[path]
end

function Style:FontPath(name)
    local e = Find(self.FONTS, name)
    local path = e and e[2]
    if not path and LSM() then path = LSM():Fetch("font", name, true) end
    if path and self:IsValidFont(path) then return path end
    return STANDARD_FONT
end

---------------------------------------------------------------------------
-- Headings use the look's own font where it has the letters; everything else
-- (Cyrillic, Chinese, Korean names...) stays in the chosen text font.
---------------------------------------------------------------------------

function Style:HasHeadingLetters(text)
    -- Latin letters are at most two bytes, starting with C2-C9; the bullet is the only longer sign used.
    text = tostring(text or ""):gsub("|T.-|t", ""):gsub("\226\128\162", "")
    return not text:find("[\202-\255]")
end

function Style:HeadingFont(text)
    local path = self:Skin().headingFont
    if path and self:HasHeadingLetters(text) and self:IsValidFont(path) then return path end
    return W.FontPath()
end

---------------------------------------------------------------------------
-- Drawing: stone, edges and inner lines
---------------------------------------------------------------------------

local STONE = {}
-- Stone background with a straight edge of the given width (tinted by SetBackdropColor).
function Style:StoneBackdrop(size)
    local key = self:Skin().id .. size
    if not STONE[key] then
        STONE[key] = { bgFile = self:Tex("Slate"), tile = true, tileSize = 256, edgeFile = size > 0 and WHITE or nil, edgeSize = size > 0 and size or nil,
                       insets = { left = size, right = size, top = size, bottom = size } }
    end
    return STONE[key]
end

local STONE_TONE = 0.78 -- the stone texture's average brightness
function Style:Fill(frame, c, a) frame:SetBackdropColor(math.min(1, c[1] / STONE_TONE), math.min(1, c[2] / STONE_TONE), math.min(1, c[3] / STONE_TONE), a or 1) end

-- A rectangle of four thin textures, "inset" pixels inside the frame.
function Style:Lines(frame, key, inset, size, c, layer, sub)
    frame.fsLines = frame.fsLines or {}
    local l = frame.fsLines[key]
    if not l then
        l = {}
        for i = 1, 4 do l[i] = frame:CreateTexture(nil, layer or "BORDER", nil, sub or 0) end
        l[1]:SetPoint("TOPLEFT", inset, -inset); l[1]:SetPoint("TOPRIGHT", -inset, -inset); l[1]:SetHeight(size)
        l[2]:SetPoint("BOTTOMLEFT", inset, inset); l[2]:SetPoint("BOTTOMRIGHT", -inset, inset); l[2]:SetHeight(size)
        l[3]:SetPoint("TOPLEFT", inset, -inset - size); l[3]:SetPoint("BOTTOMLEFT", inset, inset + size); l[3]:SetWidth(size)
        l[4]:SetPoint("TOPRIGHT", -inset, -inset - size); l[4]:SetPoint("BOTTOMRIGHT", -inset, inset + size); l[4]:SetWidth(size)
        frame.fsLines[key] = l
    end
    for i, t in ipairs(l) do -- lit from the upper left
        local k = (i == 1 or i == 3) and 1 or 0.72
        t:SetColorTexture(c[1] * k, c[2] * k, c[3] * k, c[4] or 1)
        t:SetShown(true)
    end
    return l
end
function Style:HideLines(frame, key)
    for _, t in ipairs(frame.fsLines and frame.fsLines[key] or {}) do t:Hide() end
end

-- The layered bronze frame around windows.
local FRAME = { { 0, 2, { 0.045, 0.035, 0.03 } }, { 2, 3, { 0.62, 0.44, 0.22 } }, { 5, 1, { 0.93, 0.76, 0.46 } }, { 6, 2, { 0.10, 0.065, 0.04 } }, { 8, 1, { 0.45, 0.31, 0.15 } } }
Style.FRAME_WIDTH = 9
function Style:BronzeFrame(frame, corners)
    for i, f in ipairs(FRAME) do self:Lines(frame, "frame" .. i, f[1], f[2], f[3], "BORDER", i) end
    if not corners then return end
    if not frame.fsCorners then
        local top = CreateFrame("Frame", nil, frame)
        top:SetAllPoints()
        top:SetFrameLevel((frame:GetFrameLevel() or 1) + 40)
        frame.fsCorners = {}
        for i, c in ipairs({ { "TOPLEFT", -3, 3, 0, 1, 0, 1 }, { "TOPRIGHT", 3, 3, 1, 0, 0, 1 }, { "BOTTOMLEFT", -3, -3, 0, 1, 1, 0 }, { "BOTTOMRIGHT", 3, -3, 1, 0, 1, 0 } }) do
            local t = top:CreateTexture(nil, "OVERLAY")
            t:SetSize(corners, corners)
            t:SetPoint(c[1], c[2], c[3])
            t:SetTexCoord(c[4], c[5], c[6], c[7])
            frame.fsCorners[i] = t
        end
    end
    for _, t in ipairs(frame.fsCorners) do t:SetTexture(self:Tex("Corner")) end
end

---------------------------------------------------------------------------
-- Applying
---------------------------------------------------------------------------

function Style:ApplyRole(frame, role)
    if role == "window" then -- a window of its own: opaque stone in a bronze frame
        local bd = self:StoneBackdrop(0)
        if frame.appliedBackdrop ~= bd then frame:SetBackdrop(bd); frame.appliedBackdrop = bd end
        self:Fill(frame, self:Skin().window)
        self:BronzeFrame(frame)
        return
    end
    local r = self:Skin().roles[role] or self:Skin().roles.card
    local size = r[3]
    local bd = self:StoneBackdrop(size)
    if frame.appliedBackdrop ~= bd then frame:SetBackdrop(bd); frame.appliedBackdrop = bd end
    self:Fill(frame, r[1], role == "panel" and 0.96 or 1)
    frame:SetBackdropBorderColor(r[2][1], r[2][2], r[2][3], 1)
    if r[4] and not frame.flatBox then self:Lines(frame, "inner", size, 1, r[4])
    else self:HideLines(frame, "inner") end
end

function Style:ApplyInput(box)
    local c = self:Skin().input
    box:SetBackdrop(W.FLAT)
    box:SetBackdropColor(c.bg[1], c.bg[2], c.bg[3], 0.95)
    box:SetBackdropBorderColor(c.edge[1], c.edge[2], c.edge[3], 1)
end

function Style:ApplyMain()
    local f = UI.MainFrame
    if not f then return end
    local p, skin = FS.db.profile, self:Skin()
    f:SetScale(tonumber(p.uiScale) or 1)
    f:SetBackdrop(self:StoneBackdrop(0))
    self:Fill(f, skin.window, tonumber(p.bgAlpha) or 0.98)
    self:BronzeFrame(f, 44)
    W.SetGlow(f, "shadow", { 0, 0, 0 }, p.shadow ~= false and 0.65 or 0, 16, false)
end

function Style:ApplyToast(t)
    local skin = self:Skin()
    t:SetBackdrop(self:StoneBackdrop(0))
    self:Fill(t, skin.window, 0.98)
    self:BronzeFrame(t)
    W.SetGlow(t, "shadow", { 0, 0, 0 }, 0.6, 10, false)
end

-- Font of one text: headings in the look's font, the rest in the chosen one.
function Style:ApplyFont(fs)
    local _, size = fs:GetFont()
    size = fs.fsSize or tonumber(size) or 12
    if fs.fsHeading then
        local ok, done = pcall(fs.SetFont, fs, self:HeadingFont(fs:GetText()), size, "")
        if ok and done ~= false then fs:SetShadowColor(0, 0, 0, fs.fsInk and 0 or 1); fs:SetShadowOffset(1, -1) return end
    end
    pcall(fs.SetFont, fs, W.FontPath(), size, W.FontFlags())
end
function Style:ApplyFonts()
    for fs in pairs(W.texts) do self:ApplyFont(fs) end
end
