local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local W, UI, Style = FS.W, FS.UI, FS.Style

---------------------------------------------------------------------------
-- The pieces the big scenes are built from: stone walls, torches, banners,
-- crests, plaques, trophies, gravestones and notes.
-- Everything takes its pictures and colours from the current look.
---------------------------------------------------------------------------

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "MONK", "DRUID", "DEMONHUNTER", "EVOKER" }
local ICONS = { "cup", "helm", "book", "people", "flag", "gear", "skull", "heart", "swords", "hour", "tower", "crown", "paw" }
local PLACE = {}
for file, list in pairs({ Classes = CLASSES, Icons = ICONS }) do
    for i, name in ipairs(list) do PLACE[name] = { file, ((i - 1) % 4) / 4, math.floor((i - 1) / 4) / 4 } end
end

-- Puts a class sign ("MAGE") or an icon ("skull") on a texture.
function W.SetGlyph(tex, name, r, g, b)
    local p = PLACE[name or ""] or PLACE.helm
    tex:SetTexture(Style:Tex(p[1]))
    tex:SetTexCoord(p[2], p[2] + 0.25, p[3], p[3] + 0.25)
    tex:SetVertexColor(r or 1, g or 1, b or 1, 1)
end
function W.IsClass(cls) return PLACE[cls or ""] and PLACE[cls][1] == "Classes" or false end

local function Picture(parent, name, layer, sub)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
    t:SetTexture(Style:Tex(name))
    return t
end
W.Picture = Picture

function W.HexRGB(hex)
    hex = tostring(hex or "ffffff")
    return (tonumber(hex:sub(1, 2), 16) or 255) / 255, (tonumber(hex:sub(3, 4), 16) or 255) / 255, (tonumber(hex:sub(5, 6), 16) or 255) / 255
end

-- Cloth in a class colour, dark enough for light text on top.
function W.ClothColour(cls)
    local r, g, b = W.HexRGB(W.IsClass(cls) and W.ClassHex(cls) or "a03028")
    local light = 0.3 * r + 0.59 * g + 0.11 * b
    local k = math.min(1, 0.36 / math.max(0.05, light))
    return r * k, g * k, b * k
end

---------------------------------------------------------------------------
-- Stone wall that keeps its scale however large the frame is
---------------------------------------------------------------------------

function W.Wall(frame, dark)
    local wall = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    wall:SetPoint("TOPLEFT", 2, -2)
    wall:SetPoint("BOTTOMRIGHT", -2, 2)
    wall:SetTexture(Style:Tex("Wall"), "REPEAT", "REPEAT")
    wall:SetVertexColor(dark or 1, dark or 1, dark or 1, 1)
    frame.wall = wall
    -- shadow under the ceiling and along the floor
    frame.shades = {}
    for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT", -2, 0, 0.75 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 2, 0.85, 0 } }) do
        local t = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
        t:SetTexture("Interface\\Buttons\\WHITE8x8")
        t:SetPoint(p[1], 2, p[3])
        t:SetPoint(p[2], -2, p[3])
        t:SetHeight(70)
        W.Gradient(t, "VERTICAL", { 0.05, 0.035, 0.03 }, p[4], p[5])
        frame.shades[i] = t
    end
    local function Tile()
        local w, h = frame:GetWidth() or 0, frame:GetHeight() or 0
        if w > 0 and h > 0 then wall:SetTexCoord(0, w / 460, 0, h / 460) end
    end
    frame:HookScript("OnSizeChanged", Tile)
    Tile()
    return wall
end

---------------------------------------------------------------------------
-- Fire: a warm light that flickers (Options can turn the movement off)
---------------------------------------------------------------------------

function W.Fire(frame, picture, width, height, glow, strength)
    local t = Picture(frame, picture, "ARTWORK", 2)
    t:SetSize(width, height)
    t.glow = Picture(frame, "Glow", "BACKGROUND", 3)
    t.glow:SetSize(glow, glow)
    t.glow:SetVertexColor(1, 0.55, 0.20, 1)
    if t.glow.SetBlendMode then t.glow:SetBlendMode("ADD") end
    t.glow:SetAlpha(strength or 0.5)
    t.strength = strength or 0.5
    if not frame.fires then
        frame.fires = {}
        local elapsed = 0
        frame:HookScript("OnUpdate", function(_, dt)
            elapsed = elapsed + (dt or 0)
            if elapsed < 0.06 then return end
            elapsed = 0
            local still = FS.db.profile.animate == false
            local now = GetTime()
            for i, fire in ipairs(frame.fires) do
                local k = still and 1 or (1 + 0.13 * math.sin(now * 7 + i * 2.1) + 0.09 * math.sin(now * 17.3 + i))
                fire.glow:SetAlpha(math.min(1, fire.strength * k))
            end
        end)
    end
    table.insert(frame.fires, t)
    return t
end

-- Places the fire; the light sits around the flame.
function W.PlaceFire(fire, point, x, y, flame)
    fire:ClearAllPoints()
    fire:SetPoint(point, x, y)
    fire.glow:ClearAllPoints()
    fire.glow:SetPoint("CENTER", fire, "TOP", 0, -(flame or 0.3) * fire:GetHeight())
end

---------------------------------------------------------------------------
-- Crest: a round shield with a class sign
---------------------------------------------------------------------------

function W.Crest(parent, size)
    local c = CreateFrame("Frame", nil, parent)
    c.field = Picture(c, "Crest", "ARTWORK", 0)
    c.field:SetAllPoints()
    c.glyph = c:CreateTexture(nil, "ARTWORK", nil, 1)
    c.glyph:SetPoint("CENTER")
    c.rim = Picture(c, "CrestRim", "ARTWORK", 2)
    c.rim:SetAllPoints()
    function c:Resize(s) self:SetSize(s, s); self.glyph:SetSize(s * 0.6, s * 0.6) end
    function c:Set(name)
        if W.IsClass(name) then
            local r, g, b = W.HexRGB(W.ClassHex(name))
            self.field:SetVertexColor(r * 0.42, g * 0.42, b * 0.42, 1)
            W.SetGlyph(self.glyph, name, 0.45 + r * 0.55, 0.45 + g * 0.55, 0.45 + b * 0.55)
        else
            self.field:SetVertexColor(0.42, 0.12, 0.10, 1)
            W.SetGlyph(self.glyph, name or "helm", 0.97, 0.85, 0.62)
        end
    end
    c:Resize(size)
    return c
end

---------------------------------------------------------------------------
-- Hanging banner: crest, place, name and value
---------------------------------------------------------------------------

function W.Banner(parent, width, height, big)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    b.shadow = Picture(b, "Banner", "BACKGROUND", 4)
    b.shadow:SetPoint("TOPLEFT", 7, -7)
    b.shadow:SetPoint("BOTTOMRIGHT", 7, -7)
    b.shadow:SetVertexColor(0, 0, 0, 0.5)
    b.cloth = Picture(b, "Banner", "BORDER")
    b.cloth:SetAllPoints()
    b.trim = Picture(b, "BannerTrim", "BORDER", 1)
    b.trim:SetAllPoints()
    b.light = Picture(b, "Banner", "HIGHLIGHT")
    b.light:SetAllPoints()
    b.light:SetVertexColor(1, 0.9, 0.7, 0.18)
    b.crest = W.Crest(b, big and 78 or 62)
    b.crest:SetPoint("TOP", 0, -height * 0.115)
    b.place = W.Text(b, "GameFontNormalLarge", "CENTER")
    b.place:SetPoint("TOP", b.crest, "BOTTOM", 0, -4)
    b.name = W.Text(b, "GameFontNormalLarge", "CENTER")
    b.name:SetPoint("TOP", b.place, "BOTTOM", 0, -4)
    b.value = W.Text(b, "GameFontHighlight", "CENTER")
    b.value:SetPoint("TOP", b.name, "BOTTOM", 0, -6)
    b.note = W.Text(b, "GameFontHighlightSmall", "CENTER")
    b.note:SetPoint("TOP", b.value, "BOTTOM", 0, -4)
    b.big = big
    function b:Set(place, cls, name, value, note)
        self.cloth:SetVertexColor(W.ClothColour(cls))
        self.crest:Set(cls)
        local inner = self:GetWidth() * 0.72
        self.place:SetText(place or "")
        self.name:SetPoint("TOP", (place or "") == "" and self.crest or self.place, "BOTTOM", 0, -4)
        self.name:SetText(name or "")
        W.Fit(self.place, inner, self.big and 26 or 21)
        W.Fit(self.name, inner, self.big and 19 or 16, 10)
        self.value:SetText(value or "")
        W.Fit(self.value, inner, self.big and 16 or 14, 9)
        self.note:SetText(note or "")
        W.Fit(self.note, inner, 11, 8)
    end
    return b
end

---------------------------------------------------------------------------
-- Bronze plaque with one number, and a shield with one trophy
---------------------------------------------------------------------------

function W.Plaque(parent, width, height)
    local p = W.Box(parent, "accent")
    p:SetSize(width, height)
    p.value = W.Text(p, "GameFontNormalLarge", "CENTER")
    p.value:SetPoint("CENTER", 0, 8)
    p.label = W.Text(p, "GameFontNormalSmall", "CENTER")
    p.label:SetPoint("BOTTOM", 0, 8)
    function p:Set(label, value)
        self.label:SetText(label or "")
        self.value:SetText(value or "")
        W.Fit(self.value, self:GetWidth() - 14, 19, 10)
        W.Fit(self.label, self:GetWidth() - 12, 11, 8)
    end
    return p
end

function W.ShieldStat(parent, icon, r, g, b)
    local s = CreateFrame("Frame", nil, parent)
    s:SetSize(240, 58)
    s.field = Picture(s, "Shield", "ARTWORK", 0)
    s.field:SetSize(54, 54)
    s.field:SetPoint("LEFT")
    s.field:SetVertexColor(r, g, b, 1)
    s.glyph = s:CreateTexture(nil, "ARTWORK", nil, 1)
    s.glyph:SetSize(32, 32)
    s.glyph:SetPoint("CENTER", s.field, "CENTER", 0, 2)
    W.SetGlyph(s.glyph, icon, 0.98, 0.92, 0.78)
    s.rim = Picture(s, "ShieldRim", "ARTWORK", 2)
    s.rim:SetAllPoints(s.field)
    s.label = W.Text(s, "GameFontDisableSmall")
    s.label:SetPoint("TOPLEFT", s.field, "TOPRIGHT", 10, -5)
    s.value = W.Text(s, "GameFontHighlight")
    s.value:SetPoint("TOPLEFT", s.label, "BOTTOMLEFT", 0, -3)
    s.value:SetPoint("RIGHT", s, "RIGHT", 0, 0)
    s.extra = W.Text(s, "GameFontNormalSmall")
    s.extra:SetPoint("TOPLEFT", s.value, "BOTTOMLEFT", 0, -3)
    s.extra:SetPoint("RIGHT", s, "RIGHT", 0, 0)
    function s:Set(label, value, extra)
        self.label:SetText(label or "")
        self.value:SetText(value or "")
        self.extra:SetText(extra or "")
    end
    return s
end

---------------------------------------------------------------------------
-- Gravestone and paper note
---------------------------------------------------------------------------

function W.Grave(parent, width, height)
    local g = CreateFrame("Button", nil, parent)
    g:SetSize(width, height)
    g.stone = Picture(g, "Grave", "BORDER")
    g.stone:SetAllPoints()
    g.light = Picture(g, "Grave", "HIGHLIGHT")
    g.light:SetAllPoints()
    g.light:SetVertexColor(1, 0.9, 0.7, 0.15)
    g.glyph = g:CreateTexture(nil, "ARTWORK")
    g.glyph:SetSize(26, 26)
    g.glyph:SetPoint("TOP", 0, -height * 0.13)
    W.SetGlyph(g.glyph, "skull", 0.13, 0.12, 0.11)
    g.name = W.Text(g, "GameFontNormalLarge", "CENTER")
    g.name:SetPoint("TOP", g.glyph, "BOTTOM", 0, -2)
    g.lines = {}
    for i = 1, 3 do
        g.lines[i] = W.Text(g, "GameFontHighlightSmall", "CENTER")
        g.lines[i]:SetPoint("TOP", i == 1 and g.name or g.lines[i - 1], "BOTTOM", 0, i == 1 and -5 or -4)
    end
    g.words = W.Text(g, "GameFontNormalSmall", "CENTER")
    g.words:SetPoint("TOP", g.lines[3], "BOTTOM", 0, -8)
    g.words:SetWidth(width * 0.66)
    g.words:SetWordWrap(true)
    g.words:SetHeight(28)
    if g.words.SetMaxLines then g.words:SetMaxLines(2) end
    function g:Set(name, lines, words)
        local w = self:GetWidth() * 0.66
        self.name:SetText(name or "")
        W.Fit(self.name, w, 18, 10)
        for i, fs in ipairs(self.lines) do fs:SetText(lines[i] or ""); W.Fit(fs, w, 12, 9) end
        self.words:SetText(words or "")
    end
    return g
end

function W.Note(parent, width, height)
    local n = CreateFrame("Button", nil, parent)
    n:SetSize(width, height)
    n.shadow = Picture(n, "Note", "BACKGROUND", 5)
    n.shadow:SetPoint("TOPLEFT", 4, -5)
    n.shadow:SetPoint("BOTTOMRIGHT", 4, -5)
    n.shadow:SetVertexColor(0, 0, 0, 0.55)
    n.paper = Picture(n, "Note", "BORDER")
    n.paper:SetAllPoints()
    n.light = Picture(n, "Note", "HIGHLIGHT")
    n.light:SetAllPoints()
    n.light:SetVertexColor(1, 1, 1, 0.25)
    n.pin = Picture(n, "Crest", "ARTWORK")
    n.pin:SetSize(13, 13)
    n.pin:SetPoint("TOP", 0, -5)
    n.pin:SetVertexColor(0.62, 0.13, 0.10, 1)
    n.head = W.Text(n, "GameFontNormalLarge", "CENTER")
    n.head:SetPoint("TOP", 0, -21)
    n.body = W.Text(n, "GameFontHighlight", "CENTER")
    n.body:SetPoint("TOPLEFT", 14, -44)
    n.body:SetPoint("BOTTOMRIGHT", -14, 26)
    n.body:SetWordWrap(true)
    if n.body.SetJustifyV then n.body:SetJustifyV("TOP") end
    n.foot = W.Text(n, "GameFontHighlightSmall", "CENTER")
    n.foot:SetPoint("BOTTOM", 0, 12)
    -- dark ink; no shadow, it would smear on light paper
    for fs, c in pairs({ [n.head] = { 0.45, 0.09, 0.06 }, [n.body] = { 0.17, 0.11, 0.07 }, [n.foot] = { 0.36, 0.24, 0.13 } }) do
        fs:SetTextColor(c[1], c[2], c[3], 1)
        fs.fsInk = true
        fs:SetShadowColor(0, 0, 0, 0)
    end
    function n:Set(head, body, foot)
        self.head:SetText(head or "")
        W.Fit(self.head, self:GetWidth() - 24, 14, 9)
        self.body:SetText(W.Plain(body or ""))
        self.foot:SetText(W.Plain(foot or ""))
        W.Fit(self.foot, self:GetWidth() - 24, 11, 8)
        for _, fs in ipairs({ self.head, self.body, self.foot }) do fs:SetShadowColor(0, 0, 0, 0) end
    end
    return n
end

---------------------------------------------------------------------------
-- The hero in the alcove: your own character (and group members nearby) in 3D,
-- everyone else as a great shield with their class sign.
---------------------------------------------------------------------------

local function UnitFor(rec)
    local me = FS:GetMyRecord()
    if me and rec.fullName == me.fullName then return "player" end
    if not UnitExists then return nil end
    for _, unit in ipairs({ "party1", "party2", "party3", "party4", "target" }) do
        local ok, found = pcall(function()
            if not UnitExists(unit) or not UnitIsPlayer(unit) then return false end
            local name, realm = UnitName(unit)
            if FS.IsSecret(name) or FS.IsSecret(realm) or type(name) ~= "string" then return false end
            realm = (type(realm) == "string" and realm ~= "") and realm or (FS:GetRealm() or "")
            return rec.fullName == name .. "-" .. realm and (not UnitIsVisible or UnitIsVisible(unit)) and true or false
        end)
        if ok and found then return unit end
    end
end

function W.Alcove(parent, width, height)
    local a = CreateFrame("Frame", nil, parent)
    a:SetSize(width, height)
    a.back = Picture(a, "Alcove", "BACKGROUND", 2)
    a.back:SetAllPoints()
    a.model = CreateFrame("PlayerModel", nil, a)
    a.model:SetPoint("TOPLEFT", width * 0.13, -height * 0.09)
    a.model:SetPoint("BOTTOMRIGHT", -width * 0.13, height * 0.075)
    a.shield = CreateFrame("Frame", nil, a)
    local s = width * 0.62
    a.shield:SetSize(s, s)
    a.shield:SetPoint("CENTER", 0, -height * 0.02)
    a.field = Picture(a.shield, "Shield", "ARTWORK", 0)
    a.field:SetAllPoints()
    a.glyph = a.shield:CreateTexture(nil, "ARTWORK", nil, 1)
    a.glyph:SetSize(s * 0.56, s * 0.56)
    a.glyph:SetPoint("CENTER", 0, s * 0.03)
    a.rim = Picture(a.shield, "ShieldRim", "ARTWORK", 2)
    a.rim:SetAllPoints()
    function a:Set(rec)
        local unit = UnitFor(rec)
        self.unit = unit
        self.model:SetShown(unit ~= nil)
        self.shield:SetShown(unit == nil)
        if unit then
            pcall(function()
                self.model:SetUnit(unit)
                if self.model.SetPortraitZoom then self.model:SetPortraitZoom(0) end
                if self.model.SetFacing then self.model:SetFacing(0.25) end
            end)
        else
            self.field:SetVertexColor(W.ClothColour(rec.cls))
            W.SetGlyph(self.glyph, W.IsClass(rec.cls) and rec.cls or "helm", 0.98, 0.92, 0.78)
        end
    end
    a.model:SetScript("OnShow", function(m) if a.unit then pcall(m.SetUnit, m, a.unit) end end)
    return a
end
