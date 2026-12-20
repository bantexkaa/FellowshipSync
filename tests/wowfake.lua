-- Test kit (shared with Steamwheedle Exchange): a fake World of Warcraft (Forever, Interface 16001) for texlua.
-- Loads the addon from its .toc with the real Ace3 libraries, then lets tests fire events,
-- click buttons and inspect frames. Unknown game globals are logged (WOW.missing), not invented.
--
-- usage: local WOW = dofile("wowfake.lua"); WOW.load(addonDir); WOW.login()
local WOW = {}
_G.WOW = WOW
known = {} -- game globals that may be nil (checked further down)
WOW.clock = 1000
WOW.missing, WOW.errors, WOW.chat, WOW.frames = {}, {}, {}, {}
WOW.afters, WOW.hooks = {}, {}
local realPrint = print
WOW.realPrint = realPrint
WOW.quiet = os.getenv("SWX_VERBOSE") == nil

---------------------------------------------------------------------------
-- Lua 5.1 / WoW globals
---------------------------------------------------------------------------
unpack = table.unpack
issecretvalue = function() return false end
canaccessvalue = function() return true end
loadstring = load
getn = function(t) return #t end
strmatch, strfind, strsub, strlen, strlower, strupper, strrep, strbyte, strchar =
    string.match, string.find, string.sub, string.len, string.lower, string.upper, string.rep, string.byte, string.char
format, gsub, gmatch, strjoin = string.format, string.gsub, string.gmatch, function(sep, ...) return table.concat({ ... }, sep) end
tinsert, tremove, tconcat, sort = table.insert, table.remove, table.concat, table.sort
floor, ceil, max, min, abs, sqrt, random = math.floor, math.ceil, math.max, math.min, math.abs, math.sqrt, math.random
mod = math.fmod
bit = { band = function(a, b) return a & b end, bor = function(a, b) return a | b end, lshift = function(a, b) return a << b end,
        rshift = function(a, b) return a >> b end, bxor = function(a, b) return a ~ b end }
math.pow = function(a, b) return a ^ b end
string.gfind = string.gmatch
table.getn = function(t) return #t end
table.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
wipe = table.wipe
function strlenutf8(s) return utf8.len(s) or #s end
function strtrim(s, chars)
    if chars then local p = "[" .. chars:gsub("%p", "%%%0") .. "]"; return (s:gsub("^" .. p .. "+", ""):gsub(p .. "+$", "")) end
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end
function strsplit(sep, s, n)
    if s == nil then return nil end
    local out, start = {}, 1
    while true do
        if n and #out == n - 1 then out[#out + 1] = s:sub(start); break end
        local a, b = s:find(sep, start, true)
        if not a then out[#out + 1] = s:sub(start); break end
        out[#out + 1] = s:sub(start, a - 1)
        start = b + 1
    end
    return table.unpack(out)
end
function strsplittable(sep, s) return { strsplit(sep, s) } end
function tContains(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
function tInvert(t) local o = {} for k, v in pairs(t) do o[v] = k end return o end
function CopyTable(t) local o = {} for k, v in pairs(t) do o[k] = type(v) == "table" and CopyTable(v) or v end return o end
function Mixin(o, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do o[k] = v end end return o end
function CreateFromMixins(...) return Mixin({}, ...) end
function GetCurrentRegion() return 3 end
function GetCurrentRegionName() return "EU" end
function GetLocale() return "enUS" end
function geterrorhandler() return function(e) e = debug.traceback(tostring(e), 2); WOW.errors[#WOW.errors + 1] = e; if not WOW.quiet then realPrint("ERRORHANDLER", e) end end end
function seterrorhandler() end
function securecallfunction(fn, ...) return fn(...) end
function securecall(fn, ...) if type(fn) == "string" then fn = _G[fn] end return fn(...) end
function issecurevariable() return false end
function issecure() return false end
function InCombatLockdown() return WOW.combat == true end
function debugstack() return debug.traceback() end
function debugprofilestop() return os.clock() * 1000 end
function GetFramerate() return 60 end
function IsLoggedIn() return WOW.loggedIn == true end
function GetBuildInfo() return "1.60.1", "99999", "Dec 1 2026", 16001 end
function GetAddOnMetadata(_, key) return key == "Version" and WOW.tocVersion or nil end
C_AddOns = {
    GetAddOnMetadata = GetAddOnMetadata,
    IsAddOnLoaded = function(name) return WOW.loadedAddons and WOW.loadedAddons[name] or false end,
    LoadAddOn = function() return false end,
    GetAddOnEnableState = function() return 0 end,
    DoesAddOnExist = function() return false end,
}
IsAddOnLoaded = C_AddOns.IsAddOnLoaded
LoadAddOn = C_AddOns.LoadAddOn
function hooksecurefunc(a, b, c)
    local t, name, fn
    if type(a) == "string" then t, name, fn = _G, a, b else t, name, fn = a, b, c end
    local orig = t[name]
    WOW.hooks[#WOW.hooks + 1] = { t = t, name = name, fn = fn }
    if type(orig) == "function" then
        t[name] = function(...) local r = { orig(...) }; fn(...); return table.unpack(r) end
    end
end

---------------------------------------------------------------------------
-- Time
---------------------------------------------------------------------------
local realTime = os.time
function time(t) if t then return realTime(t) end return 1800000000 + math.floor(WOW.clock) end
function GetTime() return WOW.clock end
function GetServerTime() return time() end
function date(fmt, t) return os.date(fmt, t or time()) end
C_DateAndTime = { GetCurrentCalendarTime = function() local d = os.date("*t", time()) return { year = d.year, month = d.month, monthDay = d.day, hour = d.hour, minute = d.min, weekday = d.wday } end,
                  GetServerTimeLocal = function() return time() end }
C_Timer = {}
function C_Timer.After(s, fn) WOW.afters[#WOW.afters + 1] = { at = WOW.clock + (s or 0), fn = fn } end
function C_Timer.NewTimer(s, fn)
    local t = { Cancel = function(self) self.dead = true end, IsCancelled = function(self) return self.dead end }
    WOW.afters[#WOW.afters + 1] = { at = WOW.clock + (s or 0), fn = function() if not t.dead then fn(t) end end, timer = t }
    return t
end
function C_Timer.NewTicker(s, fn, n)
    local t = { Cancel = function(self) self.dead = true end, IsCancelled = function(self) return self.dead end }
    local count = 0
    local function step()
        if t.dead then return end
        count = count + 1
        fn(t)
        if not n or count < n then WOW.afters[#WOW.afters + 1] = { at = WOW.clock + s, fn = step, timer = t } end
    end
    WOW.afters[#WOW.afters + 1] = { at = WOW.clock + s, fn = step, timer = t }
    return t
end

-- Run timers that are due (repeat until nothing new is due). advance: seconds to move the clock.
function WOW.run(advance)
    local target = WOW.clock + (advance or 0)
    for _ = 1, 2000 do
        local due, idx
        for i, a in ipairs(WOW.afters) do
            if a.at <= target and (not due or a.at < due.at) then due, idx = a, i end
        end
        if not due then break end
        table.remove(WOW.afters, idx)
        if due.at > WOW.clock then WOW.clock = due.at end
        local prev = WOW.inClick
        WOW.inClick = false -- timers are never a click
        WOW.call("timer", due.fn)
        WOW.inClick = prev
    end
    WOW.clock = math.max(WOW.clock, target)
    WOW.update(0)
end
-- OnUpdate for shown frames
function WOW.update(dt)
    WOW.flushSizes()
    for _, f in ipairs(WOW.frames) do
        local s = rawget(f, "_scripts").OnUpdate
        if s and f:IsVisible() then WOW.call("OnUpdate", s, f, dt or 0.1) end
    end
end

---------------------------------------------------------------------------
-- Error capture
---------------------------------------------------------------------------
function WOW.call(where, fn, ...)
    local r = { xpcall(fn, debug.traceback, ...) }
    if not r[1] then
        WOW.errors[#WOW.errors + 1] = where .. ": " .. tostring(r[2])
        if not WOW.quiet then realPrint("ERROR in " .. where .. ": " .. tostring(r[2])) end
        return false
    end
    return true, table.unpack(r, 2)
end
function WOW.takeErrors() local e = WOW.errors; WOW.errors = {}; return e end

---------------------------------------------------------------------------
-- Chat
---------------------------------------------------------------------------
function print(...)
    local t = {}
    for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
    local line = table.concat(t, " ")
    WOW.chat[#WOW.chat + 1] = line
    if not WOW.quiet then realPrint("[chat] " .. line) end
end
local function stripColor(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", ""):gsub("|T.-|t", "")) end
WOW.plain = stripColor
function WOW.chatHas(s) for _, l in ipairs(WOW.chat) do if stripColor(l):find(s, 1, true) then return true end end return false end
function WOW.clearChat() WOW.chat = {} end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
local Widget = {}
WOW.Widget = Widget
WOW.VERBS = {}
for v in ("Set Get Is Has Can Enable Disable Register Unregister Clear Create Update Refresh Start Stop Play Reset Lock Unlock " ..
          "Add Remove Hook Show Hide Adjust Apply Release Acquire Init Layout Mark Click Scroll Fade Toggle Select Open Close " ..
          "Save Load Flash Cancel Finish Run Draw Resize Attach Detach Highlight Unhighlight Lower Raise Stop Pause Resume " ..
          "Insert Paste Copy Make Calculate Do Execute Fire Trigger Notify"):gmatch("%a+") do WOW.VERBS[v] = true end
local POINTS = { TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 },
                 RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 } }

local function newWidget(kind, name, parent, template)
    local w = setmetatable({ _scripts = {}, _shown = true, _events = {}, _points = {}, _kind = kind, _props = {},
                             _children = {}, _regions = {}, _name = name, _parent = parent, _alpha = 1, _scale = 1,
                             _level = parent and ((rawget(parent, "_level") or 0) + 1) or 0, _strata = "MEDIUM" }, Widget)
    if name then
        if parent and name:find("$parent", 1, true) then name = name:gsub("%$parent", parent:GetName() or "") ; w._name = name end
        _G[name] = w
    end
    if parent then table.insert(rawget(parent, "_children"), w) end
    WOW.frames[#WOW.frames + 1] = w
    return w
end
WOW.newWidget = newWidget

Widget.__index = function(t, k)
    local m = rawget(Widget, k)
    if m ~= nil then return m end
    if type(k) ~= "string" then return nil end
    -- like the real client: a field nobody set is nil. Only CamelCase names are methods.
    if not k:match("^[A-Z]") then return nil end
    -- a method only if it starts like one; CamelCase child frames (CraftingPage...) are nil
    local verb = k:match("^%u%l+")
    if not WOW.VERBS[verb] then return nil end
    -- generic setters / getters for things the tests don't care about
    if k:match("^Set") then
        local prop = k:sub(4)
        return function(self, a, ...) rawget(self, "_props")[prop] = a; return true end
    elseif k:match("^Get") then
        local prop = k:sub(4)
        return function(self) return rawget(self, "_props")[prop] end
    elseif k:match("^Is") or k:match("^Has") or k:match("^Can") then
        return function() return false end
    end
    return function() end
end

function Widget:GetName() return self._name end
function Widget:GetDebugName() return self._name or tostring(self) end
function Widget:GetObjectType() return self._kind end
function Widget:IsObjectType(k) return self._kind == k or k == "Frame" and self._kind ~= "FontString" and self._kind ~= "Texture" end
function Widget:IsForbidden() return false end
function Widget:GetParent() return self._parent end
function Widget:SetParent(p)
    local old = self._parent
    if old then for i, c in ipairs(old._children) do if c == self then table.remove(old._children, i) break end end end
    self._parent = p
    if p then table.insert(p._children, self) end
end
function Widget:GetChildren() return table.unpack(self._children) end
function Widget:GetNumChildren() return #self._children end
function Widget:GetRegions() return table.unpack(self._regions) end

-- events
function Widget:RegisterEvent(e) self._events[e] = true end
function Widget:RegisterUnitEvent(e) self._events[e] = true end
function Widget:UnregisterEvent(e) self._events[e] = nil end
function Widget:UnregisterAllEvents() self._events = {} end
function Widget:IsEventRegistered(e) return self._events[e] == true end
function Widget:RegisterForClicks() end
function Widget:RegisterForDrag() end

-- scripts
function Widget:SetScript(k, fn) self._scripts[k] = fn end
function Widget:GetScript(k) return self._scripts[k] end
function Widget:HasScript() return true end
function Widget:HookScript(k, fn)
    local old = self._scripts[k]
    if old then self._scripts[k] = function(...) old(...); fn(...) end else self._scripts[k] = fn end
end
local function runScript(f, k, ...)
    local s = f._scripts[k]
    if s then return WOW.call((f._name or f._kind) .. ":" .. k, s, f, ...) end
end
WOW.runScript = runScript

-- visibility
function Widget:IsShown() return self._shown end
function Widget:IsVisible()
    local f = self
    while f do
        if not f._shown then return false end
        f = f._parent
    end
    return true
end
local function visChanged(f, before)
    local now = f:IsVisible()
    if now ~= before then
        runScript(f, now and "OnShow" or "OnHide")
        for _, c in ipairs(f._children) do if c._shown then visChanged(c, before) end end
    end
end
function Widget:Show()
    if self._shown then return end
    local before = self:IsVisible()
    self._shown = true
    visChanged(self, before)
end
function Widget:Hide()
    if not self._shown then return end
    local before = self:IsVisible()
    self._shown = false
    visChanged(self, before)
end
function Widget:SetShown(on) if on then self:Show() else self:Hide() end end

-- size and anchors
-- like the client: OnSizeChanged only when the size really changes, on the next frame
WOW.sizeQueue = {}
local function sized(f, w, h)
    if f._w == w and f._h == h then return end
    f._w, f._h = w, h
    if f._scripts.OnSizeChanged then WOW.sizeQueue[f] = true end
end
function Widget:SetSize(w, h) sized(self, w, h or w) end
function Widget:SetWidth(w) sized(self, w, self._h) end
function Widget:SetHeight(h) sized(self, self._w, h) end
-- frames sized by their anchors: OnSizeChanged when the computed size changes
local function anchoredChanges()
    for _, f in ipairs(WOW.frames) do
        if f._scripts.OnSizeChanged and next(f._points) and f:IsVisible() then
            local _, _, w, h = WOW.rect(f)
            if w and (f._lastW ~= w or f._lastH ~= h) then
                local first = f._lastW == nil
                f._lastW, f._lastH = w, h
                if not first then WOW.sizeQueue[f] = true end
            end
        end
    end
end
function WOW.flushSizes()
    for _ = 1, 20 do
        anchoredChanges()
        local q = WOW.sizeQueue
        if next(q) == nil then return end
        WOW.sizeQueue = {}
        for f in pairs(q) do local _, _, w, h = WOW.rect(f) runScript(f, "OnSizeChanged", w or f._w, h or f._h) end
    end
end
function Widget:SetPoint(p, rel, rp, x, y)
    if rel ~= nil and type(rel) ~= "table" and type(rel) ~= "string" and type(rel) ~= "number" then
        error("SetPoint: bad relative frame (" .. type(rel) .. ")", 2)
    end
    if type(rel) == "number" then rel, rp, x, y = nil, nil, rel, rp end
    if type(rel) == "string" then rel = _G[rel] end
    if rel == nil and type(rp) ~= "string" then rel = self._parent end
    if type(rp) == "number" then rp, x, y = nil, rp, x end
    self._points[p] = { rel = rel or self._parent, rp = rp or p, x = x or 0, y = y or 0 }
end
function Widget:SetAllPoints(rel)
    rel = rel or self._parent
    self._points.TOPLEFT = { rel = rel, rp = "TOPLEFT", x = 0, y = 0 }
    self._points.BOTTOMRIGHT = { rel = rel, rp = "BOTTOMRIGHT", x = 0, y = 0 }
end
function Widget:ClearAllPoints() self._points = {} end
function Widget:ClearPoint(p) self._points[p] = nil end
function Widget:GetNumPoints() local n = 0 for _ in pairs(self._points) do n = n + 1 end return n end
function Widget:GetPoint(i)
    local n = 0
    for p, a in pairs(self._points) do
        n = n + 1
        if n == (i or 1) then return p, a.rel, a.rp, a.x, a.y end
    end
end

-- Rectangle on screen (left, bottom, width, height), worked out from anchors. nil if it can't be.
local screenW, screenH = 1920, 1080
WOW.screen = { screenW, screenH }
function WOW.rect(f, depth)
    depth = depth or 0
    if depth > 40 then return nil end
    if f._name == "UIParent" or f._name == "WorldFrame" then return 0, 0, screenW, screenH end
    local L, R, T, B, CX, CY
    for p, a in pairs(f._points) do
        local rel = type(a.rel) == "table" and a.rel or UIParent
        local rl, rb, rw, rh = WOW.rect(rel, depth + 1)
        if rl then
            local fx, fy = POINTS[a.rp][1], POINTS[a.rp][2]
            local x, y = rl + rw * fx + a.x, rb + rh * fy + a.y
            local px, py = POINTS[p][1], POINTS[p][2]
            if px == 0 then L = x elseif px == 1 then R = x else CX = x end
            if py == 0 then B = y elseif py == 1 then T = y else CY = y end
        end
    end
    local w, h = f._w, f._h
    if (w == nil or w == 0) and f._kind == "FontString" then w = #stripColor(f._text or "") * 6 end
    if (h == nil or h == 0) and f._kind == "FontString" then h = 12 end
    local width = (L and R) and (R - L) or w
    local height = (T and B) and (T - B) or h
    if not width or not height then return nil end
    local left = L or (R and R - width) or (CX and CX - width / 2)
    local bottom = B or (T and T - height) or (CY and CY - height / 2)
    if not left or not bottom then
        if next(f._points) == nil then return nil end
        return nil
    end
    return left, bottom, width, height
end
function Widget:GetWidth() local _, _, w = WOW.rect(self) return w or self._w or 0 end
function Widget:GetHeight() local _, _, _, h = WOW.rect(self) return h or self._h or 0 end
function Widget:GetSize() return self:GetWidth(), self:GetHeight() end
function Widget:GetLeft() local l = WOW.rect(self) return l end
function Widget:GetRight() local l, _, w = WOW.rect(self) return l and l + w end
function Widget:GetBottom() local _, b = WOW.rect(self) return b end
function Widget:GetTop() local _, b, _, h = WOW.rect(self) return b and b + h end
function Widget:GetCenter() local l, b, w, h = WOW.rect(self) if l then return l + w / 2, b + h / 2 end end
function Widget:GetRect() return WOW.rect(self) end
function Widget:GetEffectiveScale() return 1 end
function Widget:GetScale() return self._scale end
function Widget:SetScale(s) self._scale = s end
function Widget:GetAlpha() return self._alpha end
function Widget:SetAlpha(a) self._alpha = a end
function Widget:GetEffectiveAlpha() return self._alpha end
function Widget:IsMouseOver() return false end
function Widget:GetFrameLevel() return self._level end
function Widget:SetFrameLevel(l) self._level = l end
function Widget:GetFrameStrata() return self._strata end
function Widget:SetFrameStrata(s) self._strata = s end
function Widget:Raise() self._level = self._level + 1 end
function Widget:Lower() end

-- creation of children
function Widget:CreateFontString(name, layer, template)
    local fs = newWidget("FontString", name, self, template)
    table.insert(self._regions, fs)
    fs._layer = layer
    return fs
end
function Widget:CreateTexture(name, layer, template, sub)
    local t = newWidget("Texture", name, self, template)
    table.insert(self._regions, t)
    t._layer = layer
    return t
end
function Widget:CreateMaskTexture(name) return self:CreateTexture(name) end
function Widget:CreateLine(name) return self:CreateTexture(name) end
function Widget:CreateAnimationGroup()
    local g = newWidget("AnimationGroup", nil, nil)
    g.CreateAnimation = function() return newWidget("Animation") end
    g.Play = function(s) s._playing = true; runScript(s, "OnPlay") end
    g.Stop = function(s) s._playing = false end
    g.IsPlaying = function(s) return s._playing == true end
    return g
end

-- text
function Widget:SetText(t) self._text = t ~= nil and tostring(t) or nil; if self._kind == "EditBox" then runScript(self, "OnTextChanged", false) end end
function Widget:SetFormattedText(f, ...) self:SetText(string.format(f, ...)) end
function Widget:GetText() return self._text end
function Widget:GetStringWidth() return #stripColor(self._text or "") * 6 end
function Widget:GetUnboundedStringWidth() return self:GetStringWidth() end
function Widget:GetTextWidth() return self:GetStringWidth() end
function Widget:GetTextHeight() return 12 end
function Widget:GetStringHeight() return 12 end
function Widget:GetLineHeight() return 12 end
function Widget:GetNumLines() return 1 end
function Widget:IsTruncated() return false end
function Widget:SetFont(path, size, flags) self._font = { path, size, flags }; return true end
function Widget:GetFont() local f = self._font or { "Fonts\\FRIZQT__.TTF", 12, "" } return f[1], f[2], f[3] end
function Widget:SetFontObject(o) self._fontObject = o end
function Widget:GetFontObject() return self._fontObject end
function Widget:SetTextColor(r, g, b, a) self._color = { r, g, b, a } end
function Widget:GetTextColor() local c = self._color or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
function Widget:SetVertexColor(r, g, b, a) self._vcolor = { r, g, b, a } end
function Widget:GetVertexColor() local c = self._vcolor or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
function Widget:SetTexture(t) self._texture = t; return true end
function Widget:GetTexture() return self._texture end
function Widget:SetColorTexture(r, g, b, a) self._ctex = { r, g, b, a } end
function Widget:SetAtlas(a) self._atlas = a; return true end
function Widget:SetTexCoord(...) self._tc = { ... } end
function Widget:SetNormalTexture(t) self._normal = t end
function Widget:GetNormalTexture() if not self._normalTex then self._normalTex = self:CreateTexture() end return self._normalTex end
function Widget:GetHighlightTexture() if not self._hlTex then self._hlTex = self:CreateTexture() end return self._hlTex end
function Widget:GetPushedTexture() if not self._pTex then self._pTex = self:CreateTexture() end return self._pTex end
function Widget:GetCheckedTexture() if not self._cTex then self._cTex = self:CreateTexture() end return self._cTex end
function Widget:GetFontString() if not self._fs then self._fs = self:CreateFontString() end return self._fs end

-- buttons, checks, edit boxes, sliders, bars
function Widget:Enable() self._disabled = false end
function Widget:Disable() self._disabled = true end
function Widget:SetEnabled(on) self._disabled = not on end
function Widget:IsEnabled() return not self._disabled end
function Widget:SetChecked(on) self._checked = on and true or false end
function Widget:GetChecked() return self._checked == true end
function Widget:Click(button)
    if self._disabled then return end
    if self._kind == "CheckButton" then self._checked = not self._checked end
    local prev = WOW.inClick
    WOW.inClick = true -- a hardware click: buying, posting and mail are allowed in here
    runScript(self, "PreClick", button or "LeftButton", true)
    runScript(self, "OnClick", button or "LeftButton", true)
    runScript(self, "PostClick", button or "LeftButton", true)
    WOW.inClick = prev
end
function Widget:SetMinMaxValues(a, b) self._min, self._max = a, b end
function Widget:GetMinMaxValues() return self._min or 0, self._max or 1 end
function Widget:SetValue(v) self._value = v; runScript(self, "OnValueChanged", v, true) end
function Widget:GetValue() return self._value or 0 end
function Widget:SetFocus() self._focus = true; runScript(self, "OnEditFocusGained") end
function Widget:ClearFocus() if self._focus then self._focus = false; runScript(self, "OnEditFocusLost") end end
function Widget:HasFocus() return self._focus == true end
function Widget:GetNumber() return tonumber(self._text) or 0 end
function Widget:SetNumber(n) self:SetText(tostring(n)) end
function Widget:HighlightText() end
function Widget:Insert(t) self:SetText((self._text or "") .. t) end
function Widget:GetCursorPosition() return #(self._text or "") end
function Widget:SetVerticalScroll(v) self._vscroll = v end
function Widget:GetVerticalScroll() return self._vscroll or 0 end
function Widget:GetVerticalScrollRange() return 0 end
function Widget:SetScrollChild(c) self._scrollChild = c; c:SetParent(self) end
function Widget:GetScrollChild() return self._scrollChild end
function Widget:SetMovable() end
function Widget:SetResizable() end
function Widget:StartMoving() end
function Widget:StopMovingOrSizing() end
function Widget:EnableMouse(on) self._mouse = on end
function Widget:IsMouseEnabled() return self._mouse == true end
function Widget:EnableMouseWheel() end
function Widget:EnableKeyboard() end
function Widget:SetPropagateKeyboardInput() end
function Widget:SetClampedToScreen() end
function Widget:SetToplevel() end
function Widget:SetUserPlaced() end
function Widget:SetDontSavePosition() end
function Widget:SetHitRectInsets() end
function Widget:SetBackdrop(b) self._backdrop = b end
function Widget:SetBackdropColor(...) self._bdcolor = { ... } end
function Widget:SetBackdropBorderColor(...) self._bdborder = { ... } end
function Widget:ApplyBackdrop() end
-- models
function Widget:SetUnit(u) self._unit = u end
function Widget:SetModel() end
function Widget:SetCamera() end
function Widget:SetPortraitZoom() end
function Widget:RefreshUnit() end

function CreateFrame(kind, name, parent, template, id)
    if parent == nil and name ~= "UIParent" and UIParent then parent = UIParent end
    local f = newWidget(kind or "Frame", name, parent, template)
    if template and type(template) == "string" and template:find("BackdropTemplate") then f._backdropTemplate = true end
    if kind == "GameTooltip" then WOW.tooltipMethods(f) end
    if kind == "EditBox" then f._text = "" end
    if id then f._id = id end
    if type(template) == "string" and template:find("UIDropDownMenuTemplate") then
        -- the named pieces Blizzard's dropdown template makes (AceGUI's Dropdown uses them)
        local n = f:GetName() or ""
        for _, part in ipairs({ "Left", "Middle", "Right" }) do
            local t = f:CreateTexture(n .. part)
            if n ~= "" then _G[n .. part] = t end
        end
        local btn = CreateFrame("Button", n ~= "" and (n .. "Button") or nil, f)
        btn:SetSize(24, 24)
        local txt = f:CreateFontString(n ~= "" and (n .. "Text") or nil)
        f.Button, f.Text = btn, txt
    end
    return f
end
function Widget:SetID(i) self._id = i end
function Widget:GetID() return self._id or 0 end

-- Find shown frames, buttons, texts
function WOW.allVisible(kind)
    local out = {}
    for _, f in ipairs(WOW.frames) do if (not kind or f._kind == kind) and f:IsVisible() then out[#out + 1] = f end end
    return out
end
-- The visible button whose label contains text (labels can be a child font string)
function WOW.labelOf(f)
    local t = rawget(f, "_text")
    if t then return stripColor(t) end
    for _, r in ipairs(rawget(f, "_regions")) do
        if r._kind == "FontString" and r._text and r._text ~= "" then return stripColor(r._text) end
    end
    local fs = rawget(f, "text")
    if type(fs) == "table" and rawget(fs, "_text") then return stripColor(fs._text) end
    return nil
end
function WOW.findButton(text, opts)
    opts = opts or {}
    local hits = {}
    for _, f in ipairs(WOW.frames) do
        if f._kind ~= "FontString" and f._kind ~= "Texture" and f._scripts.OnClick and (opts.hidden or f:IsVisible()) then
            local l = WOW.labelOf(f)
            if l and (opts.exact and l == text or not opts.exact and l:find(text, 1, true)) then hits[#hits + 1] = f end
        end
    end
    return hits[#hits], hits
end
function WOW.click(text, button, opts)
    local b = type(text) == "table" and text or WOW.findButton(text, opts)
    if not b then error("no visible button with '" .. tostring(text) .. "'", 2) end
    b:Click(button)
    return b
end
function WOW.textOnScreen(s)
    for _, f in ipairs(WOW.frames) do
        if f._kind == "FontString" and f._text and f:IsVisible() and stripColor(f._text):find(s, 1, true) then return f end
    end
end

---------------------------------------------------------------------------
-- Tooltips
---------------------------------------------------------------------------
function WOW.tooltipMethods(tt)
    tt._lines = {}
    tt.AddLine = function(s, l) table.insert(s._lines, stripColor(l or "")) end
    tt.AddDoubleLine = function(s, l, r) table.insert(s._lines, stripColor(l or "") .. " = " .. stripColor(r or "")) end
    tt.ClearLines = function(s) s._lines = {} end
    tt.NumLines = function(s) return #s._lines end
    tt.SetOwner = function(s, owner) s._owner = owner; s._lines = {} end
    tt.GetOwner = function(s) return s._owner end
    tt.SetText = function(s, t) s._lines = { stripColor(t or "") } end
    tt.SetItemByID = function(s, id) s._item = id; s._lines = { GetItemInfo(id) or "?" }; WOW.tooltipItem(s, id) end
    tt.SetHyperlink = function(s, link) local id = tonumber(tostring(link):match("item:(%d+)")); if id then s:SetItemByID(id) end end
    tt.SetBagItem = function(s, bag, slot) local i = C_Container.GetContainerItemInfo(bag, slot); if i then s:SetItemByID(i.itemID) end end
    tt.GetItem = function(s) if s._item then return GetItemInfo(s._item), "item:" .. s._item, s._item end end
    tt.Show = function(s) s._shown = true end
    tt.FadeOut = function(s) s:Hide() end
    tt.SetMinimumWidth = function() end
    tt.AddTexture = function() end
    tt.SetUnit = function(s, u) s._unit = u end
    tt.GetUnit = function(s) return s._unit end
end
function WOW.tooltipText(tt) return table.concat((tt or GameTooltip)._lines or {}, "\n") end
WOW.tooltipPostCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) table.insert(WOW.tooltipPostCalls, { kind = kind, fn = fn }) end }
function WOW.tooltipItem(tt, id)
    for _, pc in ipairs(WOW.tooltipPostCalls) do
        if pc.kind == Enum.TooltipDataType.Item or pc.kind == "ALL" then
            WOW.call("tooltip", pc.fn, tt, { type = Enum.TooltipDataType.Item, id = id, lines = {} })
        end
    end
end

---------------------------------------------------------------------------
-- Fonts, colours, constants
---------------------------------------------------------------------------
local function fontObject(name)
    local o = newWidget("Font", name)
    o.GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end
    o.SetFont = function() end
    o.GetTextColor = function() return 1, 1, 1, 1 end
    return o
end
function CreateFont(name) return fontObject(name) end
for _, n in ipairs({ "GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge", "GameFontHighlight", "GameFontHighlightSmall",
                     "GameFontHighlightLarge", "GameFontDisable", "GameFontDisableSmall", "GameFontNormalHuge", "GameFontWhite",
                     "GameFontRed", "GameFontGreen", "NumberFontNormal", "ChatFontNormal", "SystemFont_Shadow_Med1",
                     "GameFontHighlightSmallLeft", "GameFontNormalLeft", "GameFontHighlightLeft", "GameFontNormalMed3",
                     "GameTooltipText", "GameTooltipTextSmall", "GameTooltipHeaderText" }) do fontObject(n) end
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
UNIT_NAME_FONT, DAMAGE_TEXT_FONT, NAMEPLATE_FONT = STANDARD_TEXT_FONT, STANDARD_TEXT_FONT, STANDARD_TEXT_FONT
local function color(r, g, b, a)
    return { r = r, g = g, b = b, a = a or 1, GetRGB = function(s) return s.r, s.g, s.b end, GetRGBA = function(s) return s.r, s.g, s.b, s.a end,
             WrapTextInColorCode = function(_, t) return t end, GenerateHexColor = function() return "ffffffff" end,
             colorStr = "ffffffff" }
end
function CreateColor(r, g, b, a) return color(r, g, b, a) end
RAID_CLASS_COLORS = {}
LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE = {}, {}
for _, c in ipairs({ "WARRIOR", "HUNTER", "WARLOCK", "ROGUE", "DRUID", "MAGE", "PRIEST", "SHAMAN", "PALADIN" }) do
    RAID_CLASS_COLORS[c] = color(0.8, 0.6, 0.4)
    RAID_CLASS_COLORS[c].colorStr = "ffc69b6d"
    LOCALIZED_CLASS_NAMES_MALE[c] = c:sub(1, 1) .. c:sub(2):lower()
    LOCALIZED_CLASS_NAMES_FEMALE[c] = LOCALIZED_CLASS_NAMES_MALE[c]
end
ITEM_QUALITY_COLORS = {}
for q = 0, 7 do ITEM_QUALITY_COLORS[q] = color(1, 1, 1); ITEM_QUALITY_COLORS[q].hex = "|cffffffff" end
NORMAL_FONT_COLOR, HIGHLIGHT_FONT_COLOR, RED_FONT_COLOR, GREEN_FONT_COLOR, GRAY_FONT_COLOR, YELLOW_FONT_COLOR =
    color(1, .82, 0), color(1, 1, 1), color(1, .1, .1), color(.1, 1, .1), color(.5, .5, .5), color(1, 1, 0)
ITEM_CLASSES_ALLOWED = "Classes: %s"
FONT_COLOR_CODE_CLOSE = "|r"
NORMAL_FONT_COLOR_CODE, HIGHLIGHT_FONT_COLOR_CODE, RED_FONT_COLOR_CODE, GREEN_FONT_COLOR_CODE, GRAY_FONT_COLOR_CODE =
    "|cffffd200", "|cffffffff", "|cffff2020", "|cff20ff20", "|cff808080"
LIGHTYELLOW_FONT_COLOR_CODE, ORANGE_FONT_COLOR_CODE, YELLOW_FONT_COLOR_CODE = "|cffffff9a", "|cffff7f3f", "|cffffff00"
ITEM_SOULBOUND, ITEM_BIND_ON_PICKUP = "Soulbound", "Binds when picked up"
SELL_PRICE = "Sell Price"
MAX_PLAYER_LEVEL = 60
NUM_BAG_SLOTS, NUM_TOTAL_EQUIPPED_BAG_SLOTS, NUM_BANKBAGSLOTS = 4, 5, 6
BACKPACK_CONTAINER, BANK_CONTAINER, REAGENTBAG_CONTAINER = 0, -1, 5
ATTACHMENTS_MAX_SEND, ATTACHMENTS_MAX_RECEIVE = 12, 16
INBOXITEMS_TO_DISPLAY = 7
AUCTION_HOUSE_CUT = 0.05
COPPER_PER_SILVER, SILVER_PER_GOLD, COPPER_PER_GOLD = 100, 100, 10000
OKAY, CANCEL, YES, NO, ACCEPT, CLOSE = "Okay", "Cancel", "Yes", "No", "Accept", "Close"
ERR_AUCTION_STARTED = "Auction created."
ERR_AUCTION_SOLD_S = "A buyer has been found for your auction of %s."
ERR_AUCTION_EXPIRED_S = "Your auction of %s has expired."
ERR_AUCTION_REMOVED_S = "Your auction of %s has been cancelled."
ERR_MAIL_SENT = "Mail sent."
AUCTION_SOLD_MAIL_SUBJECT = "Auction successful: %s"
AUCTION_EXPIRED_MAIL_SUBJECT = "Auction expired: %s"
AUCTION_REMOVED_MAIL_SUBJECT = "Auction cancelled: %s"
AUCTION_OUTBID_MAIL_SUBJECT = "Outbid on %s"
AUCTION_WON_MAIL_SUBJECT = "Auction won: %s"
LOOT_ITEM_SELF = "You receive loot: %s."
LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
LOOT_ITEM_PUSHED_SELF = "You receive item: %s."
LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d."
LOOT_MONEY_SPLIT = "Your share of the loot is %s."
YOU_LOOT_MONEY = "You loot %s"
COMBATLOG_XPGAIN_FIRSTPERSON = "%s dies, you gain %d experience."
COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED = "You gain %d experience."
ERR_QUEST_REWARD_MONEY_S = "Received %s."
GOLD_AMOUNT, SILVER_AMOUNT, COPPER_AMOUNT = "%d Gold", "%d Silver", "%d Copper"
SKILL_RANK_UP = "Your skill in %s has increased to %d."
TRADESKILL_LOG_FIRSTPERSON = "You create %s."
CHAT_MSG_SYSTEM = "System"
Enum = {
    UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 },
    AuctionHouseSortOrder = { Price = 0, Name = 1, Level = 2, Bid = 3, Buyout = 4 },
    AuctionHouseFilter = {},
    AuctionHouseTimeLeftBand = { Short = 0, Medium = 1, Long = 2, VeryLong = 3 },
    AuctionStatus = { Active = 0, Sold = 1 },
    ItemCommodityStatus = { Unknown = 0, Item = 1, Commodity = 2 },
    AuctionHouseNotification = {},
    CraftingReagentType = { Modifying = 0, Basic = 1, Finishing = 2 },
    BagIndex = { Backpack = 0, Bag_1 = 1, Bag_2 = 2, Bag_3 = 3, Bag_4 = 4, ReagentBag = 5, Bank = -1, BankBag_1 = 6 },
    TooltipDataType = { Item = 0, Unit = 2 },
    ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
    ItemClass = { Consumable = 0, Container = 1, Weapon = 2, Gem = 3, Armor = 4, Reagent = 5, Projectile = 6, Tradegoods = 7,
                  Recipe = 9, Quiver = 11, Questitem = 12, Key = 13, Miscellaneous = 15 },
    TradeskillRelativeDifficulty = { Optimal = 0, Medium = 1, Easy = 2, Trivial = 3 },
    PlayerInteractionType = { Banker = 8, MailInfo = 17, Auctioneer = 21, Merchant = 5, Trainer = 7, GuildBanker = 10, TradeSkillMaster = 0 },
}
EXPANSION_NAME0 = "Classic"
CLASS_SORT_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
FACTION_HORDE, FACTION_ALLIANCE = "Horde", "Alliance"

---------------------------------------------------------------------------
-- Standard UI frames
---------------------------------------------------------------------------
UIParent = newWidget("Frame", "UIParent")
UIParent._w, UIParent._h = screenW, screenH
WorldFrame = newWidget("Frame", "WorldFrame")
UISpecialFrames = {}
UIPanelWindows = {}
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", UIParent)
GameTooltip:Hide()
for i = 1, 40 do
    GameTooltip["TextLeft" .. i] = GameTooltip:CreateFontString("GameTooltipTextLeft" .. i)
    GameTooltip["TextRight" .. i] = GameTooltip:CreateFontString("GameTooltipTextRight" .. i)
end
ItemRefTooltip = CreateFrame("GameTooltip", "ItemRefTooltip", UIParent)
ShoppingTooltip1 = CreateFrame("GameTooltip", "ShoppingTooltip1", UIParent)
GameTooltip_SetDefaultAnchor = function(tt, owner) tt:SetOwner(owner) end
GameTooltip_Hide = function() GameTooltip:Hide() end
DEFAULT_CHAT_FRAME = CreateFrame("Frame", "ChatFrame1", UIParent)
DEFAULT_CHAT_FRAME.AddMessage = function(_, m) print(m) end
SELECTED_CHAT_FRAME = DEFAULT_CHAT_FRAME
ChatFrame1EditBox = CreateFrame("EditBox", "ChatFrame1EditBox", UIParent)
function ChatEdit_GetActiveWindow() return nil end
function ChatEdit_InsertLink() return false end
function ChatFrame_OpenChat() end
function ChatFrame_AddMessageEventFilter() end
Minimap = CreateFrame("Frame", "Minimap", UIParent)
Minimap:SetSize(140, 140)
Minimap.GetZoom = function() return 0 end
Minimap.SetZoom = function() end
Minimap.GetZoomLevels = function() return 6 end
Minimap.GetViewRadius = function() return 200 end
C_Minimap = C_Minimap or { GetViewRadius = function() return 200 end }
WOW.cvars = WOW.cvars or { minimapZoom = "0", minimapInsideZoom = "0" }
Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -20)
MinimapCluster = CreateFrame("Frame", "MinimapCluster", UIParent)
GetMinimapShape = function() return "ROUND" end
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
WorldMapFrame.ScrollContainer = CreateFrame("Frame", nil, WorldMapFrame)
WorldMapFrame.ScrollContainer.Child = CreateFrame("Frame", nil, WorldMapFrame.ScrollContainer)
WorldMapFrame.GetMapID = function() return 1411 end
WorldMapFrame.AddDataProvider = function() end
WorldMapFrame:Hide()
-- Map canvas pieces used by HereBeDragons-Pins and the addon's map layers
WorldMapFrame.pinPools = {}
WorldMapFrame.dataProviders = {}
function WorldMapFrame:GetCanvas() return self.ScrollContainer.Child end
function WorldMapFrame:GetCanvasContainer() return self.ScrollContainer end
function WorldMapFrame:AddDataProvider(p) self.dataProviders[p] = true; if p.OnAdded then p:OnAdded(self) end end
function WorldMapFrame:RemoveDataProvider(p) self.dataProviders[p] = nil end
function WorldMapFrame:GetCanvasScale() return 1 end
function WorldMapFrame:GetCanvasZoomPercent() return 0 end
function WorldMapFrame:AcquirePin(template, ...)
    local pool = self.pinPools[template]
    local pin = pool and pool:Acquire() or CreateFrame("Frame", nil, self:GetCanvas())
    pin.owningMap, pin.pinTemplate = self, template
    if pin.OnAcquired then pin:OnAcquired(...) end
    pin:Show()
    return pin
end
function WorldMapFrame:RemoveAllPinsByTemplate(template)
    local pool = self.pinPools[template]
    if pool then pool:ReleaseAll() end
end
function WorldMapFrame:EnumeratePinsByTemplate(template)
    local pool = self.pinPools[template]
    if pool then return pool:EnumerateActive() end
    return pairs({})
end
WorldMapFrame.ScrollContainer.GetCanvasScale = function() return 1 end
WorldMapFrame.ScrollContainer.Child:SetSize(1000, 667)
WorldMapFrame.ScrollContainer:SetSize(1000, 667)
function CreateFramePool(kind, parent, template, resetter)
    local pool = { active = {}, inactive = {}, parent = parent, resetFunc = resetter }
    function pool:Acquire()
        local f = table.remove(self.inactive)
        local new = false
        if not f then
            new = true
            local make = self.createFunc or self.creationFunc
            f = make and make(self) or CreateFrame(kind or "Frame", nil, self.parent)
        end
        self.active[f] = true
        return f, new
    end
    function pool:Release(f)
        if not self.active[f] then return false end
        self.active[f] = nil
        local reset = self.resetFunc or self.resetterFunc
        if reset then reset(self, f) else f:Hide(); f:ClearAllPoints() end
        table.insert(self.inactive, f)
        return true
    end
    function pool:ReleaseAll() for f in pairs(self.active) do self:Release(f) end end
    function pool:EnumerateActive() return pairs(self.active) end
    function pool:GetNumActive() local n = 0 for _ in pairs(self.active) do n = n + 1 end return n end
    return pool
end
CreateUnsecuredFramePool = CreateFramePool
SettingsPanel = CreateFrame("Frame", "SettingsPanel", UIParent)
SettingsPanel:Hide()
InterfaceOptionsFrame = nil
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name) return { GetID = function() return name end, ID = name, frame = frame } end,
    RegisterCanvasLayoutSubcategory = function(_, frame, name) return { GetID = function() return name end, ID = name } end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function(id) WOW.openedSettings = id end,
    GetCategory = function(id) return { GetID = function() return id end, ID = id } end,
    RegisterVerticalLayoutCategory = function(name) return { GetID = function() return name end, ID = name } end,
}
AddonCompartmentFrame = { RegisterAddon = function() end }
StaticPopupDialogs = {}
function StaticPopup_Show(which, a, b, data)
    WOW.popup = { which = which, data = data, a = a, b = b }
    return newWidget("Frame")
end
function StaticPopup_Hide() WOW.popup = nil end
function PlaySound() end
function PlaySoundFile() end
SOUNDKIT = setmetatable({}, { __index = function() return 1 end })
function UIErrorsFrame_AddMessage() end
UIErrorsFrame = CreateFrame("Frame", "UIErrorsFrame", UIParent)
UIErrorsFrame.AddMessage = function() end
function RaidNotice_AddMessage() end
RaidWarningFrame = CreateFrame("Frame", "RaidWarningFrame", UIParent)
function FlashClientIcon() end
function IsShiftKeyDown() return WOW.shift == true end
function IsControlKeyDown() return WOW.ctrl == true end
function IsAltKeyDown() return WOW.alt == true end
function IsModifiedClick() return false end
function GetCursorPosition() return 500, 500 end
function GetCursorInfo() return WOW.cursor and "item" or nil, WOW.cursor end
function ClearCursor() WOW.cursor = nil end
function CursorHasItem() return WOW.cursor ~= nil end
function GetScreenWidth() return screenW end
function GetScreenHeight() return screenH end
function GetPhysicalScreenSize() return screenW, screenH end
function ToggleFrame(f) if f:IsShown() then f:Hide() else f:Show() end end
function ShowUIPanel(f) f:Show() end
function HideUIPanel(f) f:Hide() end
function CloseDropDownMenus() end
function EasyMenu() end
MenuUtil = nil
function SetPortraitTexture() end
function SetPortraitToTexture() end
function ReloadUI() WOW.reloaded = true end
function Screenshot() end
function GetBindingKey() return nil end
function SetBinding() return true end
function SaveBindings() end
function GetCVar(n) return WOW.cvars and WOW.cvars[n] end
function SetCVar(n, v) WOW.cvars = WOW.cvars or {}; WOW.cvars[n] = v end
function GetCVarBool() return false end
C_CVar = { GetCVar = GetCVar, SetCVar = SetCVar, GetCVarBool = GetCVarBool }
function IsInGuild() return WOW.guild ~= nil end
function GetGuildInfo() if WOW.guild then return WOW.guild, "Member", 3 end end
function GetNumGuildMembers() return 0, 0, 0 end
function GuildRoster() end
C_GuildInfo = { GuildRoster = function() end, CanEditOfficerNote = function() return false end }
function IsInGroup() return false end
function IsInRaid() return false end
function GetNumGroupMembers() return 0 end
function IsInInstance() return false, "none" end
function GetInstanceInfo() return "Durotar", "none", 0, "", 5, 0, false, 1 end
function GetZoneText() return WOW.zone or "Durotar" end
function GetRealZoneText() return GetZoneText() end
function GetSubZoneText() return WOW.subzone or "Razor Hill" end
function GetMinimapZoneText() return GetSubZoneText() end
C_Map = {
    GetBestMapForUnit = function() return WOW.mapID or 1411 end,
    GetMapInfo = function(id) return { mapID = id, name = WOW.zone or "Durotar", mapType = 3, parentMapID = 1414 } end,
    GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function() return 0.5, 0.5 end } end,
    GetMapChildrenInfo = function() return {} end,
    GetWorldPosFromMapPos = function(_, pos) local x, y = pos and pos.x or 0, pos and pos.y or 0; return 1, CreateVector2D(x * 1000, y * 1000) end,
    GetMapGroupID = function() return nil end,
    GetMapGroupMembersInfo = function() return nil end,
    GetMapRectOnMap = function() return 0, 1, 0, 1 end,
    GetMapWorldSize = function() return 1000, 1000 end,
    GetMapArtID = function() return 1 end,
}
function CreateVector2D(x, y)
    local v = { x = x, y = y }
    function v:GetXY() return self.x, self.y end
    function v:SetXY(a, b2) self.x, self.y = a, b2 end
    return v
end
MapCanvasDataProviderMixin = { OnAdded = function(self, map) self.owningMap = map end, OnRemoved = function() end,
    GetMap = function(self) return self.owningMap end, RemoveAllData = function() end, RefreshAllData = function() end }
MapCanvasPinMixin = { OnLoad = function() end, SetPosition = function() end, GetMap = function(self) return self.owningMap end,
    UseFrameLevelType = function() end, SetScalingLimits = function() end }
C_ChatInfo = { SendAddonMessage = function(...) WOW.addonMessages = WOW.addonMessages or {}; table.insert(WOW.addonMessages, { ... }) return true end,
               RegisterAddonMessagePrefix = function() return true end, IsAddonMessagePrefixRegistered = function() return true end }
SendAddonMessage = C_ChatInfo.SendAddonMessage
function SendChatMessage(msg, kind, _, target) WOW.sentChat = WOW.sentChat or {}; table.insert(WOW.sentChat, { msg, kind, target }) end
function BNGetNumFriends() return 0, 0 end
BNFeaturesEnabledAndConnected = function() return false end
C_BattleNet = { GetFriendAccountInfo = function() return nil end }
C_FriendList = { GetNumFriends = function() return 0 end }
C_PlayerInteractionManager = { IsInteractingWithNpcOfType = function(t) return WOW.interaction == t end }
C_Spell = { GetSpellInfo = function(id) return { name = "Spell " .. tostring(id), iconID = 1 } end,
            GetSpellName = function(id) return "Spell " .. tostring(id) end, GetSpellTexture = function() return 1 end,
            IsSpellUsable = function() return true end, GetSpellCooldown = function() return { startTime = 0, duration = 0 } end }
function GetSpellInfo(id) return "Spell " .. tostring(id), nil, 1, 0, 0, 0, id end
function GetSpellCooldown() return 0, 0, 1 end
function IsSpellKnown(id) return WOW.knownSpells and WOW.knownSpells[id] or false end
IsPlayerSpell = IsSpellKnown
function CastSpellByName(n) WOW.cast = n end
function UnitCastingInfo() return nil end
function UnitChannelInfo() return nil end

---------------------------------------------------------------------------
-- The player and the world: items, bags, money
---------------------------------------------------------------------------
WOW.player = { name = "Kimwar", realm = "TestRealm", class = "WARRIOR", race = "Orc", level = 23, faction = "Horde", money = 125000, xp = 1000, maxxp = 5000 }
function UnitName(u)
    if u == "player" then return WOW.player.name, nil end
    if u == "target" and WOW.target then return WOW.target.name end
    return nil
end
function UnitNameUnmodified(u) return UnitName(u) end
function UnitPVPName(u) return UnitName(u) end
function UnitFullName(u) if u == "player" then return WOW.player.name, WOW.player.realm end end
function GetRealmName() return WOW.player.realm end
function GetNormalizedRealmName() return (WOW.player.realm:gsub("[%s%-]", "")) end
function UnitFactionGroup(u) return WOW.player.faction, WOW.player.faction end
function UnitClass(u) local c = WOW.player.class return LOCALIZED_CLASS_NAMES_MALE[c], c, 1 end
function UnitClassBase() return WOW.player.class, 1 end
function UnitRace() return WOW.player.race, WOW.player.race, 2 end
function UnitSex() return 2 end
function UnitLevel(u) if u == "player" then return WOW.player.level end return WOW.target and WOW.target.level or 1 end
function UnitXP() return WOW.player.xp end
function UnitXPMax() return WOW.player.maxxp end
function GetXPExhaustion() return nil end
function GetCurrentTitle() return 0 end
CLASS_ICON_TCOORDS = setmetatable({}, { __index = function() return { 0, 0.25, 0, 0.25 } end })
function GetTitleName() return nil end
function GetMaxPlayerLevel() return 60 end
function GetSpellBaseCooldown() return 0, 0 end
function BreakUpLargeNumbers(n) local s = tostring(math.floor(n or 0)) local r = s:reverse():gsub("(%d%d%d)", "%1,"):reverse() return (r:gsub("^,", "")) end
function UnitGUID(u) if u == "player" then return "Player-1-0000AAAA" end if WOW.target and u == "target" then return WOW.target.guid end end
function UnitExists(u) return u == "player" or (u == "target" and WOW.target ~= nil) end
function UnitIsPlayer(u) return u == "player" end
function UnitIsDead() return false end
function UnitIsDeadOrGhost() return false end
function UnitIsFriend() return false end
function UnitCanAttack() return true end
function UnitAffectingCombat() return WOW.combat == true end
function UnitHealth() return 100 end
function UnitHealthMax() return 100 end
function UnitPower() return 100 end
function UnitPowerMax() return 100 end
function UnitCreatureType() return "Beast" end
function UnitClassification() return "normal" end
function UnitIsTapDenied() return false end
function UnitPosition() return 0, 0, 0, 1 end
function UnitOnTaxi() return false end
function IsMounted() return false end
function IsResting() return false end
function IsFlying() return false end
function IsSwimming() return false end
function IsStealthed() return false end
function GetMoney() return WOW.player.money end
function GetCoinTextureString(c) c = math.floor(c or 0) return string.format("%dg %ds %dc", c // 10000, (c % 10000) // 100, c % 100) end
GetMoneyString = GetCoinTextureString
C_CurrencyInfo = { GetCoinTextureString = GetCoinTextureString, GetCurrencyInfo = function() return nil end }
function GetNumSkillLines() return 0 end
function GetSkillLineInfo() return nil end
function GetProfessions() return nil end
function GetProfessionInfo() return nil end
function GetInventoryItemID(_, slot) return WOW.equipped and WOW.equipped[slot] end
function GetInventoryItemLink(_, slot) local id = GetInventoryItemID("player", slot) return id and WOW.link(id) end
function GetInventorySlotInfo(name) return ({ HeadSlot = 1, NeckSlot = 2, ShoulderSlot = 3, ShirtSlot = 4, ChestSlot = 5, WaistSlot = 6,
    LegsSlot = 7, FeetSlot = 8, WristSlot = 9, HandsSlot = 10, Finger0Slot = 11, Finger1Slot = 12, Trinket0Slot = 13, Trinket1Slot = 14,
    BackSlot = 15, MainHandSlot = 16, SecondaryHandSlot = 17, RangedSlot = 18, TabardSlot = 19, Bag0Slot = 20 })[name] or 0 end
function GetInventoryItemDurability() return 50, 100 end
function GetInventoryItemQuality() return 2 end
function GetAverageItemLevel() return 20, 20 end
function UnitStat() return 20, 20 end
function UnitArmor() return 300, 300 end
function GetCombatRating() return 0 end
function GetCritChance() return 5 end
function GetSpellBonusDamage() return 0 end
function UnitAttackPower() return 50, 0, 0 end
function GetRepairAllCost() return 0, false end

-- Item database: id -> { name, quality, level, minLevel, class, subclass, stack, equipLoc, vendor, bind }
WOW.items = {
    [2589] = { "Linen Cloth", 1, 5, 0, 7, 5, 200, "", 13, 0 },
    [2996] = { "Bolt of Linen Cloth", 1, 10, 0, 7, 5, 200, "", 25, 0 },
    [4238] = { "Linen Bag", 1, 10, 0, 1, 0, 1, "INVTYPE_BAG", 100, 0 },
    [2320] = { "Coarse Thread", 1, 5, 0, 7, 11, 200, "", 2, 0 },
    [2770] = { "Copper Ore", 1, 10, 0, 7, 7, 20, "", 5, 0 },
    [2840] = { "Copper Bar", 1, 10, 0, 7, 7, 200, "", 10, 0 },
    [4305] = { "Bolt of Silk Cloth", 1, 20, 0, 7, 5, 200, "", 100, 0 },
    [15010] = { "Ringed Plate Vambraces", 2, 30, 25, 4, 4, 1, "INVTYPE_WRIST", 700, 2 },
    [15011] = { "Scaled Mail Gloves", 2, 25, 20, 4, 3, 1, "INVTYPE_HAND", 500, 2 },
    [15012] = { "Silky Robe", 2, 25, 20, 4, 1, 1, "INVTYPE_CHEST", 400, 2 },
    [858] = { "Lesser Healing Potion", 1, 13, 3, 0, 1, 5, "", 5, 0 },
    [4306] = { "Silk Cloth", 1, 20, 0, 7, 5, 200, "", 37, 0 },
    [3576] = { "Tin Bar", 1, 20, 0, 7, 7, 200, "", 25, 0 },
    [15009] = { "Feral Shoulders", 2, 26, 21, 4, 2, 1, "INVTYPE_SHOULDER", 600, 2 },
    [2140] = { "Carving Knife", 1, 5, 1, 2, 15, 1, "INVTYPE_WEAPON", 30, 0 },
    [7073] = { "Broken Fang", 0, 5, 0, 15, 0, 5, "", 6, 0 },
    [10940] = { "Strange Dust", 2, 10, 0, 7, 12, 20, "", 0, 0 },
    [10938] = { "Lesser Magic Essence", 2, 10, 0, 7, 12, 10, "", 0, 0 },
    [6948] = { "Hearthstone", 1, 1, 0, 15, 0, 1, "", 0, 1 },
    [5771] = { "Pattern: Linen Bag", 1, 10, 0, 9, 2, 1, "", 50, 0 },
    [190001] = { "Scroll: KWYJIBO", 1, 10, 0, 0, 4, 1, "", 0, 0 },
    [190002] = { "Scroll of Rat Familiar", 1, 10, 0, 0, 4, 1, "", 0, 0 },
    [955] = { "Scroll of Intellect", 1, 5, 1, 0, 4, 5, "", 10, 0 },
    [2447] = { "Peacebloom", 1, 5, 0, 7, 9, 20, "", 1, 0 },
    [765] = { "Silverleaf", 1, 5, 0, 7, 9, 20, "", 1, 0 },
    [118] = { "Minor Healing Potion", 1, 5, 1, 0, 1, 5, "", 5, 0 },
    [2318] = { "Light Leather", 1, 10, 0, 7, 6, 20, "", 15, 0 },
    [783] = { "Light Hide", 1, 10, 0, 7, 6, 20, "", 4, 0 },
}
WOW.items[2589.5] = nil
function WOW.addItem(id, t) WOW.items[id] = t end
function WOW.link(id)
    local i = WOW.items[id]
    if not i then return nil end
    return "|cffffffff|Hitem:" .. id .. "::::::::23:::::|h[" .. i[1] .. "]|h|r"
end
local CLASSNAMES = { [0] = "Consumable", [1] = "Container", [2] = "Weapon", [3] = "Gem", [4] = "Armor", [5] = "Reagent", [6] = "Projectile",
                     [7] = "Trade Goods", [9] = "Recipe", [11] = "Quiver", [12] = "Quest", [13] = "Key", [15] = "Miscellaneous" }
local function idOf(x)
    if type(x) == "number" then return x end
    if type(x) == "string" then
        local id = tonumber(x:match("item:(%d+)"))
        if id then return id end
        for k, v in pairs(WOW.items) do if v[1] == x then return k end end
    end
end
function GetItemInfo(x)
    local id = idOf(x)
    local i = id and WOW.items[id]
    if not i then return nil end
    if WOW.notCached and WOW.notCached[id] then return nil end
    return i[1], WOW.link(id), i[2], i[3], i[4], CLASSNAMES[i[5]] or "Miscellaneous", "Sub", i[7], i[8], 134400 + id % 100, i[9], i[5], i[6], i[10], 0, nil, false
end
function GetItemInfoInstant(x)
    local id = idOf(x)
    local i = id and WOW.items[id]
    if not i then return nil end
    return id, CLASSNAMES[i[5]], "Sub", i[8], 134400, i[5], i[6]
end
function GetItemCount(x, bank)
    local id = idOf(x)
    local n = 0
    for bag, slots in pairs(WOW.bags) do
        if bag >= 0 and bag <= 5 or bank then
            for _, s in pairs(slots) do if s.itemID == id then n = n + s.stackCount end end
        end
    end
    return n
end
function GetItemIcon() return 134400 end
function GetItemQualityColor(q) return 1, 1, 1, "ffffffff" end
function GetItemClassInfo(c) return CLASSNAMES[c] end
function GetItemSubClassInfo(c, s) return "Sub " .. tostring(c) .. ":" .. tostring(s) end
function GetItemSpell() return nil end
function GetItemStats() return {} end
function IsEquippableItem(x) local i = WOW.items[idOf(x) or 0] return i and i[8] ~= "" and i[8] ~= "INVTYPE_BAG" end
function GetDetailedItemLevelInfo(x) local i = WOW.items[idOf(x) or 0] return i and i[3] end
function IsUsableItem() return true end
C_Item = {
    GetItemInfo = GetItemInfo, GetItemInfoInstant = GetItemInfoInstant, GetItemCount = GetItemCount, GetItemIconByID = GetItemIcon,
    GetItemQualityByID = function(x) local i = WOW.items[idOf(x) or 0] return i and i[2] end,
    GetItemNameByID = function(x) local i = WOW.items[idOf(x) or 0] if i and not (WOW.notCached and WOW.notCached[idOf(x)]) then return i[1] end end,
    GetItemLinkByGUID = function() return nil end,
    RequestLoadItemDataByID = function(id) WOW.requested = WOW.requested or {}; WOW.requested[id] = true end,
    DoesItemExistByID = function(x) return WOW.items[idOf(x) or 0] ~= nil end,
    IsItemDataCachedByID = function(x) return not (WOW.notCached and WOW.notCached[idOf(x)]) end,
    GetItemClassInfo = GetItemClassInfo, GetItemSubClassInfo = GetItemSubClassInfo,
    GetDetailedItemLevelInfo = GetDetailedItemLevelInfo, GetItemQualityColor = function() return { r = 1, g = 1, b = 1, hex = "|cffffffff" } end,
    IsEquippableItem = IsEquippableItem, GetItemSpell = GetItemSpell, GetItemStats = GetItemStats,
    IsBound = function(loc) local s = loc and WOW.bags[loc.bag] and WOW.bags[loc.bag][loc.slot] return s and s.isBound or false end,
    GetStackCount = function(loc) local s = loc and WOW.bags[loc.bag] and WOW.bags[loc.bag][loc.slot] return s and s.stackCount or 0 end,
    DoesItemExist = function(loc) return loc and WOW.bags[loc.bag] and WOW.bags[loc.bag][loc.slot] ~= nil end,
    GetItemID = function(loc) local s = loc and WOW.bags[loc.bag] and WOW.bags[loc.bag][loc.slot] return s and s.itemID end,
    LockItem = function() end, UnlockItem = function() end,
    GetItemLink = function(loc) local s = loc and WOW.bags[loc.bag] and WOW.bags[loc.bag][loc.slot] return s and WOW.link(s.itemID) end,
    IsItemInRange = function() return false end,
    GetItemMaxStackSizeByID = function(x) local i = WOW.items[idOf(x) or 0] return i and i[7] end,
}
ItemLocation = { CreateFromBagAndSlot = function(_, b, s) return { bag = b, slot = s, IsValid = function() return true end,
                                                                     GetBagAndSlot = function() return b, s end, IsBagAndSlot = function() return true end } end }
Item = { CreateFromItemID = function(_, id) return { ContinueOnItemLoad = function(_, fn) fn() end, GetItemName = function() return GetItemInfo(id) end,
                                                      GetItemID = function() return id end, IsItemEmpty = function() return WOW.items[id] == nil end } end,
         CreateFromItemLink = function(_, l) return Item:CreateFromItemID(idOf(l)) end }

-- Bags: WOW.bags[bag][slot] = { itemID, stackCount, isBound, isLocked }
WOW.bagSize = { [0] = 16, [1] = 10, [2] = 10, [3] = 10, [4] = 10, [5] = 0, [-1] = 24, [6] = 10 }
WOW.bags = { [0] = {}, [1] = {}, [2] = {}, [3] = {}, [4] = {}, [5] = {}, [-1] = {}, [6] = {} }
function WOW.give(id, n, bag, opts)
    opts = opts or {}
    for b = bag or 0, bag or 4 do
        for s = 1, WOW.bagSize[b] or 0 do
            if not WOW.bags[b][s] then
                WOW.bags[b][s] = { itemID = id, stackCount = n or 1, isBound = opts.bound or false, isLocked = false,
                                   quality = WOW.items[id] and WOW.items[id][2] }
                return b, s
            end
        end
    end
    error("bags full")
end
function WOW.clearBags() for b in pairs(WOW.bags) do WOW.bags[b] = {} end end
local function slotInfo(b, s)
    local x = WOW.bags[b] and WOW.bags[b][s]
    if not x then return nil end
    local i = WOW.items[x.itemID] or {}
    return { itemID = x.itemID, stackCount = x.stackCount, isBound = x.isBound, isLocked = x.isLocked, quality = i[2], iconFileID = 134400,
             hyperlink = WOW.link(x.itemID), hasNoValue = (i[9] or 0) == 0, isReadable = false, isFiltered = false }
end
C_Container = {
    GetContainerNumSlots = function(b) return WOW.bagSize[b] or 0 end,
    GetContainerNumFreeSlots = function(b) local n = 0 for s = 1, WOW.bagSize[b] or 0 do if not WOW.bags[b][s] then n = n + 1 end end return n, 0 end,
    GetContainerItemInfo = slotInfo,
    GetContainerItemID = function(b, s) local x = slotInfo(b, s) return x and x.itemID end,
    GetContainerItemLink = function(b, s) local x = slotInfo(b, s) return x and x.hyperlink end,
    PickupContainerItem = function(b, s)
        WOW.pickedUp = WOW.pickedUp or {}; table.insert(WOW.pickedUp, { b, s })
        local c = WOW.cursor
        if c and c[3] and not WOW.bags[b][s] then
            -- put a split stack down in an empty slot
            local src = WOW.bags[c[1]][c[2]]
            src.stackCount = src.stackCount - c[3]
            WOW.bags[b][s] = { itemID = src.itemID, stackCount = c[3], isBound = src.isBound, isLocked = false, quality = src.quality }
            WOW.cursor = nil
            C_Timer.After(0.1, function() WOW.fire("BAG_UPDATE_DELAYED") end)
            return
        end
        if c and not WOW.bags[b][s] then
            WOW.bags[b][s] = WOW.bags[c[1]][c[2]]; WOW.bags[c[1]][c[2]] = nil; WOW.cursor = nil
            return
        end
        WOW.cursor = { b, s }
    end,
    UseContainerItem = function(b, s) WOW.used = WOW.used or {}; table.insert(WOW.used, { b, s })
        if WOW.interaction == Enum.PlayerInteractionType.Merchant then local x = WOW.bags[b][s]; if x then
            local i = WOW.items[x.itemID]; WOW.player.money = WOW.player.money + (i and i[9] or 0) * x.stackCount; WOW.bags[b][s] = nil end end end,
    SplitContainerItem = function(b, s, n) WOW.split = { b, s, n }; WOW.cursor = { b, s, n } end,
    GetBagName = function(b) return "Bag " .. b end,
    SortBags = function() end,
    GetContainerItemCooldown = function() return 0, 0, 0 end,
    ContainerIDToInventoryID = function(b) return 19 + b end,
    GetBagSlotFlag = function() return false end,
    GetItemCooldown = function() return 0, 0, 0 end,
}
for k, v in pairs(C_Container) do if not _G[k] then _G[k] = v end end
function GetContainerNumSlots(b) return C_Container.GetContainerNumSlots(b) end
function DeleteCursorItem() if WOW.cursor then local b, s = WOW.cursor[1], WOW.cursor[2]; WOW.deleted = WOW.bags[b][s]; WOW.bags[b][s] = nil; WOW.cursor = nil end end
function PickupItem() end
function EquipItemByName() end
function UseItemByName() end

---------------------------------------------------------------------------
-- Merchant
---------------------------------------------------------------------------
WOW.merchant = { { id = 2320, price = 10, stack = 1, avail = -1 }, { id = 5771, price = 5000, stack = 1, avail = 1 } }
function GetMerchantNumItems() return WOW.interaction == Enum.PlayerInteractionType.Merchant and #WOW.merchant or 0 end
function GetMerchantItemID(i) return WOW.merchant[i] and WOW.merchant[i].id end
function GetMerchantItemInfo(i)
    local m = WOW.merchant[i]
    if not m then return nil end
    return WOW.items[m.id] and WOW.items[m.id][1], 134400, m.price, m.stack, m.avail, true, true, false
end
function GetMerchantItemLink(i) return WOW.merchant[i] and WOW.link(WOW.merchant[i].id) end
function BuyMerchantItem(i, n) WOW.bought = WOW.bought or {}; table.insert(WOW.bought, { i, n }) end
function GetMerchantItemMaxStack() return 200 end
function CanMerchantRepair() return false end
function RepairAllItems() end
function GetBuybackItemInfo() return nil end
function GetNumBuybackItems() return 0 end
C_MerchantFrame = { GetBuybackItemID = function() return nil end, IsMerchantItemRefundable = function() return false end,
                    GetNumJunkItems = function() return 0 end, SellAllJunkItems = function() WOW.soldJunk = true end }
MerchantFrame = CreateFrame("Frame", "MerchantFrame", UIParent)
MerchantFrame:SetSize(340, 440); MerchantFrame:SetPoint("TOPLEFT", 20, -100); MerchantFrame:Hide()
function CloseMerchant() MerchantFrame:Hide() end

---------------------------------------------------------------------------
-- Trainer
---------------------------------------------------------------------------
WOW.trainer = {}
function GetNumTrainerServices() return #WOW.trainer end
function GetTrainerServiceInfo(i) local t = WOW.trainer[i] if t then return t.name, t.rank or "", t.kind or "available", false end end
function GetTrainerServiceCost(i) local t = WOW.trainer[i] return t and t.cost or 0, 0 end
function GetTrainerServiceSkillReq(i) local t = WOW.trainer[i] if t then return t.prof or "Tailoring", t.skill or 1, true end end
function GetTrainerServiceLevelReq() return 1 end
function GetTrainerServiceItemLink() return nil end
function GetTrainerServiceDescription() return "" end
function GetTrainerGreetingText() return "" end
function IsTradeskillTrainer() return true end
function BuyTrainerService(i) WOW.trained = i end
function SetTrainerServiceTypeFilter() end
function GetTrainerServiceTypeFilter() return true end
function UnitIsTrainer() return true end
ClassTrainerFrame = nil

---------------------------------------------------------------------------
-- Professions (modern C_TradeSkillUI)
---------------------------------------------------------------------------
WOW.prof = { name = "Tailoring", skill = 75, max = 150, open = false, recipes = {
    [2963] = { name = "Bolt of Linen Cloth", learned = true, output = 2996, reagents = { { 2589, 2 } }, difficulty = "easy" },
    [3755] = { name = "Linen Bag", learned = false, output = 4238, reagents = { { 2996, 3 }, { 2320, 3 } }, difficulty = "optimal" },
    [2385] = { name = "Brown Linen Vest", learned = true, output = 2568, reagents = { { 2996, 1 }, { 2320, 1 } }, difficulty = "trivial" },
} }
WOW.items[2568] = { "Brown Linen Vest", 1, 10, 5, 4, 1, 1, "INVTYPE_CHEST", 15, 0 }
local DIFF = { optimal = 0, medium = 1, easy = 2, trivial = 3 }
C_TradeSkillUI = {
    IsTradeSkillReady = function() return WOW.prof.open end,
    IsDataSourceChanging = function() return false end,
    GetBaseProfessionInfo = function() return { professionName = WOW.prof.name, skillLevel = WOW.prof.skill, maxSkillLevel = WOW.prof.max, professionID = 197 } end,
    GetChildProfessionInfo = function() return { professionName = WOW.prof.name, skillLevel = WOW.prof.skill, maxSkillLevel = WOW.prof.max } end,
    GetProfessionInfoBySkillLineID = function() return { professionName = WOW.prof.name, skillLevel = WOW.prof.skill, maxSkillLevel = WOW.prof.max } end,
    GetTradeSkillLine = function() return 197, WOW.prof.name, WOW.prof.skill, WOW.prof.max end,
    GetAllRecipeIDs = function() local t = {} for id in pairs(WOW.prof.recipes) do t[#t + 1] = id end table.sort(t) return t end,
    GetFilteredRecipeIDs = function() return C_TradeSkillUI.GetAllRecipeIDs() end,
    GetRecipeInfo = function(id)
        local r = WOW.prof.recipes[id]
        if not r then return nil end
        return { recipeID = id, name = r.name, learned = r.learned, craftable = true, relativeDifficulty = DIFF[r.difficulty] or 0,
                 numAvailable = 5, icon = 134400, categoryID = 1, type = "recipe" }
    end,
    GetRecipeSchematic = function(id)
        local r = WOW.prof.recipes[id]
        if not r then return nil end
        local slots = {}
        for _, rg in ipairs(r.reagents) do slots[#slots + 1] = { reagentType = 1, quantityRequired = rg[2], reagents = { { itemID = rg[1] } } } end
        return { recipeID = id, outputItemID = r.output, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = slots, name = r.name }
    end,
    GetRecipeItemLink = function(id) local r = WOW.prof.recipes[id] return r and WOW.link(r.output) end,
    GetRecipeOutputItemData = function(id) local r = WOW.prof.recipes[id] return r and { itemID = r.output, hyperlink = WOW.link(r.output) } end,
    GetRecipeCooldown = function() return nil end,
    GetRecipeNumReagents = function(id) return #WOW.prof.recipes[id].reagents end,
    GetRecipeReagentInfo = function(id, i) local rg = WOW.prof.recipes[id].reagents[i] return WOW.items[rg[1]][1], 134400, rg[2], GetItemCount(rg[1]) end,
    GetRecipeReagentItemLink = function(id, i) return WOW.link(WOW.prof.recipes[id].reagents[i][1]) end,
    CraftRecipe = function(id, n) WOW.crafted = WOW.crafted or {}; table.insert(WOW.crafted, { id, n or 1 }) end,
    OpenTradeSkill = function() return true end,
    CloseTradeSkill = function() WOW.prof.open = false end,
    IsTradeSkillLinked = function() return false end,
    IsTradeSkillGuild = function() return false end,
    IsNPCCrafting = function() return false end,
    GetCategoryInfo = function() return { name = "General" } end,
    GetCraftableCount = function() return 5 end,
    SetRecipeRepeatCount = function() end,
    GetRecipeRepeatCount = function() return 1 end,
    GetProfessionChildSkillLineID = function() return 197 end,
    GetTradeSkillDisplayName = function() return WOW.prof.name end,
}
C_Spell.GetSpellCastCount = function() return 0 end
ProfessionsFrame = CreateFrame("Frame", "ProfessionsFrame", UIParent)
ProfessionsFrame:SetSize(940, 640); ProfessionsFrame:SetPoint("TOPLEFT", 20, -80); ProfessionsFrame:Hide()
ProfessionsFrame.CraftingPage = CreateFrame("Frame", nil, ProfessionsFrame)
ProfessionsFrame.CraftingPage:SetAllPoints(ProfessionsFrame)
ProfessionsFrame.CraftingPage.CreateAllButton = CreateFrame("Button", nil, ProfessionsFrame.CraftingPage)
ProfessionsFrame.CraftingPage.CreateAllButton:SetSize(80, 22)
ProfessionsFrame.CraftingPage.CreateAllButton:SetPoint("BOTTOMRIGHT", -200, 10)
ProfessionsFrame.CraftingPage.CreateButton = CreateFrame("Button", nil, ProfessionsFrame.CraftingPage)
ProfessionsFrame.CraftingPage.CreateButton:SetSize(80, 22)
ProfessionsFrame.CraftingPage.CreateButton:SetPoint("BOTTOMRIGHT", -100, 10)
ProfessionsFrame.CraftingPage.SchematicForm = CreateFrame("Frame", nil, ProfessionsFrame.CraftingPage)
ProfessionsFrame.CraftingPage.SchematicForm.GetRecipeInfo = function() return C_TradeSkillUI.GetRecipeInfo(2963) end
ProfessionsFrame.CraftingPage.RecipeList = CreateFrame("Frame", nil, ProfessionsFrame.CraftingPage)
TradeSkillFrame = nil

---------------------------------------------------------------------------
-- Auction house
---------------------------------------------------------------------------
WOW.ah = { commodities = {}, items = {}, owned = {}, sent = {}, posted = {}, bought = {}, cancelled = {} }
function WOW.ahListing(id, price, qty, opts)
    local c = WOW.items[id] and WOW.items[id][7] > 1
    if c then
        WOW.ah.commodities[id] = WOW.ah.commodities[id] or {}
        table.insert(WOW.ah.commodities[id], { itemID = id, unitPrice = price, quantity = qty or 1, auctionID = #WOW.ah.sent + 900000, containsOwnerItem = opts and opts.own or false, numOwnerItems = opts and opts.own and qty or 0 })
        table.sort(WOW.ah.commodities[id], function(a, b) return a.unitPrice < b.unitPrice end)
    else
        WOW.ah.items[id] = WOW.ah.items[id] or {}
        table.insert(WOW.ah.items[id], { itemKey = { itemID = id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }, buyoutAmount = price, bidAmount = nil,
                                         quantity = qty or 1, auctionID = 800000 + #WOW.ah.items[id], containsOwnerItem = false, timeLeft = 2, owners = { "Someone" } })
        table.sort(WOW.ah.items[id], function(a, b) return a.buyoutAmount < b.buyoutAmount end)
    end
end
function WOW.isCommodity(id) return WOW.items[id] and WOW.items[id][7] > 1 end
AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
AuctionHouseFrame:SetSize(800, 538); AuctionHouseFrame:SetPoint("TOPLEFT", 20, -100); AuctionHouseFrame:Hide()
AuctionHouseFrame.displayMode = nil
AuctionHouseFrame.Tabs = {}
for i = 1, 3 do
    local t = CreateFrame("Button", "AuctionHouseFrameTab" .. i, AuctionHouseFrame)
    t:SetSize(80, 30); t:SetPoint("TOPLEFT", AuctionHouseFrame, "BOTTOMLEFT", (i - 1) * 85, 2)
    AuctionHouseFrame.Tabs[i] = t
end
AuctionHouseFrame.numTabs = 3
AuctionHouseFrameBuyTab, AuctionHouseFrameSellTab, AuctionHouseFrameAuctionsTab = AuctionHouseFrame.Tabs[1], AuctionHouseFrame.Tabs[2], AuctionHouseFrame.Tabs[3]
for i = 4, 20 do known["AuctionHouseFrameTab" .. i] = true end
AuctionHouseFrame.SearchBar = CreateFrame("Frame", nil, AuctionHouseFrame)
AuctionHouseFrame.SearchBar.SearchBox = CreateFrame("EditBox", nil, AuctionHouseFrame.SearchBar)
AuctionHouseFrame.SearchBar.StartSearch = function() end
AuctionHouseFrame.SetDisplayMode = function(s, m) s.displayMode = m end
AuctionHouseFrame.GetDisplayMode = function(s) return s.displayMode end
AuctionHouseFrame.IsDisplayMode = function(s, m) return s.displayMode == m end
AuctionHouseFrameDisplayMode = { Buy = "Buy", ItemBuy = "ItemBuy", CommoditiesBuy = "CommoditiesBuy", ItemSell = "ItemSell", CommoditiesSell = "CommoditiesSell", Auctions = "Auctions" }
AuctionHouseFrame.CommoditiesBuyFrame = CreateFrame("Frame", nil, AuctionHouseFrame)
AuctionHouseFrame.ItemBuyFrame = CreateFrame("Frame", nil, AuctionHouseFrame)
AuctionHouseFrame.ItemSellFrame = CreateFrame("Frame", nil, AuctionHouseFrame)
AuctionHouseFrame.CommoditiesSellFrame = CreateFrame("Frame", nil, AuctionHouseFrame)
AuctionHouseFrame.AuctionsFrame = CreateFrame("Frame", nil, AuctionHouseFrame)
AuctionHouseFrame.BrowseResultsFrame = CreateFrame("Frame", nil, AuctionHouseFrame)
function PanelTemplates_SetTab(f, i) f.selectedTab = i end
function PanelTemplates_TabResize() end
function PanelTemplates_SetNumTabs(f, n) f.numTabs = n end
function PanelTemplates_DeselectTab() end
function PanelTemplates_SelectTab() end
function PanelTemplates_UpdateTabs() end

local function hw(name)
    -- hardware-event APIs: only allowed straight from a click
    if WOW.inClick == false then
        WOW.blocked = WOW.blocked or {}
        table.insert(WOW.blocked, name)
        -- fired right away, inside the call (BugSack shows the caller's stack)
        WOW.fire("ADDON_ACTION_BLOCKED", WOW.addonName, name .. "()")
        return false
    end
    return true
end
WOW.hw = hw
C_AuctionHouse = {
    IsThrottledMessageSystemReady = function() return true end,
    MakeItemKey = function(id, lvl, suffix) return { itemID = id, itemLevel = lvl or 0, itemSuffix = suffix or 0, battlePetSpeciesID = 0 } end,
    GetItemKeyInfo = function(k) local i = WOW.items[k.itemID] if i then return { itemID = k.itemID, itemName = i[1], quality = i[2], isCommodity = WOW.isCommodity(k.itemID), iconFileID = 134400 } end end,
    GetItemKeyFromItem = function(loc) local s = WOW.bags[loc.bag][loc.slot] return C_AuctionHouse.MakeItemKey(s.itemID) end,
    SendSearchQuery = function(key, sorts, separate) table.insert(WOW.ah.sent, key.itemID)
        C_Timer.After(0.3, function()
            if WOW.isCommodity(key.itemID) then WOW.fire("COMMODITY_SEARCH_RESULTS_UPDATED", key.itemID)
            else WOW.fire("ITEM_SEARCH_RESULTS_UPDATED", key) end
        end) end,
    SendBrowseQuery = function(q) WOW.ah.browse = q; C_Timer.After(0.3, function() WOW.fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end) end,
    GetBrowseResults = function() local out = {}
        for id in pairs(WOW.ah.commodities) do out[#out + 1] = { itemKey = C_AuctionHouse.MakeItemKey(id), minPrice = WOW.ah.commodities[id][1].unitPrice, totalQuantity = 1 } end
        for id, l in pairs(WOW.ah.items) do out[#out + 1] = { itemKey = C_AuctionHouse.MakeItemKey(id), minPrice = l[1].buyoutAmount, totalQuantity = #l } end
        return out end,
    HasFullBrowseResults = function() return true end,
    RequestMoreBrowseResults = function() end,
    SearchForItemKeys = function() end,
    ReplicateItems = function() WOW.ah.replicated = true; C_Timer.After(1, function() WOW.fire("REPLICATE_ITEM_LIST_UPDATE") end) end,
    GetNumReplicateItems = function() local n = 0 for _, l in pairs(WOW.ah.commodities) do n = n + #l end for _, l in pairs(WOW.ah.items) do n = n + #l end return n end,
    GetReplicateItemInfo = function(i)
        local n = 0
        for id, l in pairs(WOW.ah.commodities) do for _, r in ipairs(l) do n = n + 1 if n == i + 1 then
            return WOW.items[id][1], 134400, r.quantity, WOW.items[id][2], true, 1, nil, 0, 0, 0, r.unitPrice * r.quantity, 0, false, "Seller", nil, nil, nil, false, id, true end end end
        for id, l in pairs(WOW.ah.items) do for _, r in ipairs(l) do n = n + 1 if n == i + 1 then
            return WOW.items[id][1], 134400, r.quantity, WOW.items[id][2], true, 1, nil, 0, 0, 0, r.buyoutAmount, 0, false, "Seller", nil, nil, nil, false, id, true end end end
    end,
    GetReplicateItemLink = function(i) return nil end,
    GetReplicateItemTimeLeft = function() return 2 end,
    GetNumCommoditySearchResults = function(id) return #(WOW.ah.commodities[id] or {}) end,
    HasFullCommoditySearchResults = function() return true end,
    RequestMoreCommoditySearchResults = function() return false end,
    GetCommoditySearchResultInfo = function(id, i) return (WOW.ah.commodities[id] or {})[i] end,
    GetCommoditySearchResultsQuantity = function(id) local s = 0 for _, r in ipairs(WOW.ah.commodities[id] or {}) do s = s + r.quantity end return s end,
    GetNumItemSearchResults = function(k) return #(WOW.ah.items[k.itemID] or {}) end,
    HasFullItemSearchResults = function() return true end,
    RequestMoreItemSearchResults = function() return false end,
    GetItemSearchResultInfo = function(k, i) return (WOW.ah.items[k.itemID] or {})[i] end,
    GetItemSearchResultsQuantity = function(k) return #(WOW.ah.items[k.itemID] or {}) end,
    StartCommoditiesPurchase = function(id, qty)
        if not hw("C_AuctionHouse.StartCommoditiesPurchase") then return end
        WOW.ah.pending = { id = id, qty = qty }
        C_Timer.After(0.2, function()
            local left, cost = qty, 0
            for _, r in ipairs(WOW.ah.commodities[id] or {}) do local n = math.min(left, r.quantity); cost = cost + n * r.unitPrice; left = left - n; if left == 0 then break end end
            WOW.fire("COMMODITY_PRICE_UPDATED", math.floor(cost / math.max(qty, 1)), cost)
        end) end,
    ConfirmCommoditiesPurchase = function(id, qty)
        if not hw("C_AuctionHouse.ConfirmCommoditiesPurchase") then return end
        table.insert(WOW.ah.bought, { id = id, qty = qty })
        C_Timer.After(0.2, function() WOW.fire("COMMODITY_PURCHASE_SUCCEEDED") end) end,
    CancelCommoditiesPurchase = function() WOW.ah.pending = nil end,
    PlaceBid = function(auctionID, price)
        if not hw("C_AuctionHouse.PlaceBid") then return end
        table.insert(WOW.ah.bought, { auctionID = auctionID, price = price })
        C_Timer.After(0.2, function() WOW.fire("AUCTION_HOUSE_PURCHASE_COMPLETED", auctionID) end) end,
    PostItem = function(loc, dur, qty, bid, buyout)
        if not hw("C_AuctionHouse.PostItem") then return end
        table.insert(WOW.ah.posted, { bag = loc.bag, slot = loc.slot, qty = qty, buyout = buyout, duration = dur })
        WOW.bags[loc.bag][loc.slot] = nil
        C_Timer.After(0.2, function() WOW.fire("AUCTION_HOUSE_AUCTION_CREATED", 1) end) end,
    PostCommodity = function(loc, dur, qty, unit)
        if not hw("C_AuctionHouse.PostCommodity") then return end
        table.insert(WOW.ah.posted, { bag = loc.bag, slot = loc.slot, qty = qty, unit = unit, duration = dur })
        local s = WOW.bags[loc.bag][loc.slot]
        if s then s.stackCount = s.stackCount - qty; if s.stackCount <= 0 then WOW.bags[loc.bag][loc.slot] = nil end end
        C_Timer.After(0.2, function() WOW.fire("AUCTION_HOUSE_AUCTION_CREATED", 1) end) end,
    CalculateItemDeposit = function() return 15 end,
    CalculateCommodityDeposit = function(_, _, qty) return 3 * (qty or 1) end,
    GetItemCommodityStatus = function(loc) local s = WOW.bags[loc.bag][loc.slot] return s and (WOW.isCommodity(s.itemID) and 2 or 1) or 0 end,
    CancelAuction = function(id) if not hw("C_AuctionHouse.CancelAuction") then return end table.insert(WOW.ah.cancelled, id)
        C_Timer.After(0.2, function() WOW.fire("AUCTION_CANCELED", id) end) end,
    CanCancelAuction = function() return true end,
    GetCancelCost = function() return 0 end,
    QueryOwnedAuctions = function() C_Timer.After(0.2, function() WOW.fire("OWNED_AUCTIONS_UPDATED") end) end,
    GetNumOwnedAuctions = function() return #WOW.ah.owned end,
    GetOwnedAuctionInfo = function(i) return WOW.ah.owned[i] end,
    GetOwnedAuctions = function() return WOW.ah.owned end,
    GetAuctionItemSubClasses = function() return {} end,
    GetTimeLeftBandInfo = function() return 0 end,
    CloseAuctionHouse = function() WOW.closeAH() end,
    GetQuoteDurationRemaining = function() return 30 end,
    IsSellItemValid = function() return true end,
    GetAvailablePostCount = function(loc) local s = WOW.bags[loc.bag][loc.slot] return s and s.stackCount or 0 end,
    HasSearchResults = function() return true end,
    GetAuctionInfoByID = function() return nil end,
    FavoritesAreAvailable = function() return false end,
    GetMaxCommoditySearchResultPrice = function() return 0 end,
}

---------------------------------------------------------------------------
-- Mail
---------------------------------------------------------------------------
WOW.inbox = {}
WOW.mailSent = {}
WOW.sendAttach = {}
MailFrame = CreateFrame("Frame", "MailFrame", UIParent)
MailFrame:SetSize(384, 512); MailFrame:SetPoint("TOPLEFT", 20, -100); MailFrame:Hide()
InboxFrame = CreateFrame("Frame", "InboxFrame", MailFrame)
SendMailFrame = CreateFrame("Frame", "SendMailFrame", MailFrame)
SendMailFrame:Hide()
SendMailNameEditBox = CreateFrame("EditBox", "SendMailNameEditBox", SendMailFrame)
SendMailSubjectEditBox = CreateFrame("EditBox", "SendMailSubjectEditBox", SendMailFrame)
SendMailBodyEditBox = CreateFrame("EditBox", "SendMailBodyEditBox", SendMailFrame)
SendMailMoney = CreateFrame("Frame", "SendMailMoney", SendMailFrame)
SendMailMailButton = CreateFrame("Button", "SendMailMailButton", SendMailFrame)
MailFrameTab1 = CreateFrame("Button", "MailFrameTab1", MailFrame)
MailFrameTab2 = CreateFrame("Button", "MailFrameTab2", MailFrame)
OpenMailFrame = CreateFrame("Frame", "OpenMailFrame", UIParent); OpenMailFrame:Hide()
function MailFrameTab_OnClick(_, tab) if tab == 2 then InboxFrame:Hide(); SendMailFrame:Show() else SendMailFrame:Hide(); InboxFrame:Show() end end
function MoneyInputFrame_SetCopper(f, c) WOW.sendMoney = c end
function MoneyInputFrame_GetCopper() return WOW.sendMoney or 0 end
function SetSendMailMoney(c) WOW.sendMoney = c; return true end
function GetSendMailPrice() return 30 * math.max(1, #WOW.sendAttach) end
function SetSendMailCOD() end
function ClearSendMail() WOW.sendAttach, WOW.sendMoney = {}, 0 end
function GetSendMailMoney() return WOW.sendMoney or 0 end
function GetInboxNumItems() return #WOW.inbox, #WOW.inbox end
function GetInboxHeaderInfo(i)
    local m = WOW.inbox[i]
    if not m then return nil end
    return nil, nil, m.sender, m.subject, m.money or 0, m.cod or 0, m.days or 29, m.items and #m.items or 0, m.read or false,
           false, false, false, m.gm or false
end
function GetInboxText(i) local m = WOW.inbox[i] return m and m.body or "" end
function GetInboxItem(i, a) local m = WOW.inbox[i] local it = m and m.items and m.items[a] if it then return WOW.items[it[1]][1], it[1], 134400, it[2], 1, false end end
function GetInboxItemLink(i, a) local m = WOW.inbox[i] local it = m and m.items and m.items[a] return it and WOW.link(it[1]) end
function GetInboxInvoiceInfo(i) local m = WOW.inbox[i] if m and m.invoice then local v = m.invoice return v.kind, v.item, v.player, v.bid, v.buyout, v.deposit, v.cut, 0, 0, 0, v.qty end end
function TakeInboxMoney(i) local m = WOW.inbox[i] if m then WOW.player.money = WOW.player.money + (m.money or 0); m.money = 0
    C_Timer.After(0.1, function() WOW.fire("MAIL_INBOX_UPDATE") end) end end
function TakeInboxItem(i, a) local m = WOW.inbox[i] if m and m.items and m.items[a] then local it = table.remove(m.items, a); WOW.give(it[1], it[2])
    C_Timer.After(0.1, function() WOW.fire("MAIL_INBOX_UPDATE"); WOW.fire("BAG_UPDATE_DELAYED") end) end end
function AutoLootMailItem(i) local m = WOW.inbox[i] if m then while m.items and #m.items > 0 do TakeInboxItem(i, 1) end TakeInboxMoney(i) end end
function DeleteInboxItem(i) table.remove(WOW.inbox, i) C_Timer.After(0.1, function() WOW.fire("MAIL_INBOX_UPDATE") end) end
function ReturnInboxItem(i) table.remove(WOW.inbox, i) end
function InboxItemCanDelete() return true end
function CheckInbox() C_Timer.After(0.1, function() WOW.fire("MAIL_INBOX_UPDATE") end) end
function GetSendMailItem(i) local a = WOW.sendAttach[i] if a then local s = a.slot return WOW.items[s.itemID][1], s.itemID, 134400, s.stackCount, 1 end end
function GetSendMailItemLink(i) local a = WOW.sendAttach[i] return a and WOW.link(a.slot.itemID) end
function ClickSendMailItemButton(i, clear)
    if clear then WOW.sendAttach[i] = nil return end
    if WOW.cursor then
        local b, s = WOW.cursor[1], WOW.cursor[2]
        WOW.sendAttach[i] = { bag = b, slot = WOW.bags[b][s] }
        WOW.cursor = nil
    end
end
function SendMail(name, subject, body)
    if not hw("SendMail") then return end
    local items = {}
    for i = 1, 12 do local a = WOW.sendAttach[i] if a then items[#items + 1] = { a.slot.itemID, a.slot.stackCount }
        for s, x in pairs(WOW.bags[a.bag]) do if x == a.slot then WOW.bags[a.bag][s] = nil end end end end
    table.insert(WOW.mailSent, { to = name, subject = subject, body = body, items = items, money = WOW.sendMoney or 0 })
    WOW.player.money = WOW.player.money - (WOW.sendMoney or 0) - 30 * math.max(1, #items)
    WOW.sendAttach, WOW.sendMoney = {}, 0
    C_Timer.After(0.2, function() WOW.fire("MAIL_SEND_SUCCESS"); WOW.fire("BAG_UPDATE_DELAYED") end)
end
function CloseMail() if MailFrame:IsShown() then MailFrame:Hide() end end
function HasNewMail() return false end
function GetLatestThreeSenders() return nil end

---------------------------------------------------------------------------
-- Guild bank, bank, quests, loot, misc
---------------------------------------------------------------------------
GuildBankFrame = nil
function GetNumGuildBankTabs() return 0 end
function GetCurrentGuildBankTab() return 1 end
function GetGuildBankTabInfo() return nil end
function GetGuildBankItemInfo() return nil end
function GetGuildBankItemLink() return nil end
function GetGuildBankMoney() return 0 end
function QueryGuildBankTab() end
C_Bank = { CanUseBank = function() return true end }
BankFrame = CreateFrame("Frame", "BankFrame", UIParent); BankFrame:Hide()
function GetNumQuestChoices() return WOW.questChoices and #WOW.questChoices or 0 end
function GetQuestItemLink(_, i) return WOW.questChoices and WOW.link(WOW.questChoices[i]) end
function GetQuestItemInfo(_, i) local id = WOW.questChoices and WOW.questChoices[i] if id then return WOW.items[id][1], 134400, 1, 1, true, id end end
function GetNumQuestRewards() return 0 end
function GetQuestLogRewardMoney() return 0 end
function GetRewardMoney() return 0 end
QuestInfoRewardsFrame = CreateFrame("Frame", "QuestInfoRewardsFrame", UIParent)
QuestInfoItem1 = CreateFrame("Button", "QuestInfoItem1", QuestInfoRewardsFrame)
QuestInfoItem2 = CreateFrame("Button", "QuestInfoItem2", QuestInfoRewardsFrame)
C_QuestLog = { IsQuestFlaggedCompleted = function() return false end, GetNumQuestLogEntries = function() return 0 end, GetInfo = function() return nil end,
               GetQuestIDForLogIndex = function() return nil end }
function GetNumLootItems() return 0 end
function GetLootSlotInfo() return nil end
function GetLootSlotLink() return nil end
function GetLootSlotType() return 1 end
function LootSlot() end
function GetLootSourceInfo() return nil end
LootFrame = CreateFrame("Frame", "LootFrame", UIParent); LootFrame:Hide()
C_Loot = {}
function CombatLogGetCurrentEventInfo() return nil end
C_TooltipInfo = { GetItemByID = function(id) local i = WOW.items[id] if not i then return nil end
    local lines = { { leftText = i[1] } }
    if WOW.mageOnly and WOW.mageOnly[id] then lines[#lines + 1] = { leftText = "Classes: Mage" } end
    return { lines = lines } end,
    GetBagItem = function(b, s) local x = WOW.bags[b] and WOW.bags[b][s] return x and C_TooltipInfo.GetItemByID(x.itemID) end,
    GetHyperlink = function(l) return C_TooltipInfo.GetItemByID(idOf(l)) end }
TooltipUtil = { GetDisplayedItem = function(tt) return tt.GetItem and tt:GetItem() end, SurfaceArgs = function() end }
C_LFGList = {}
C_PetJournal = { GetNumPets = function() return 0, 0 end }
C_MountJournal = { GetNumMounts = function() return 0 end, GetMountIDs = function() return {} end }
C_Calendar = {}
C_Seasons = { HasActiveSeason = function() return false end, GetActiveSeason = function() return nil end }
C_GameRules = { IsHardcoreActive = function() return false end }
C_Engraving = nil
C_Reputation = { GetNumFactions = function() return 0 end }
function GetNumFactions() return 0 end
function GetFactionInfo() return nil end
function GetNumCompanions() return 0 end
C_UnitAuras = { GetAuraDataByIndex = function() return nil end, GetPlayerAuraBySpellID = function() return nil end }
function UnitBuff() return nil end
function UnitAura() return nil end
C_StableInfo = nil
C_EquipmentSet = { GetEquipmentSetIDs = function() return {} end }
function GetNumTalentTabs() return 3 end
function GetTalentTabInfo(i) return "Tab" .. i, nil, 0 end
C_SpecializationInfo = { GetSpecialization = function() return 1 end }
function GetSpecialization() return 1 end
function GetActiveTalentGroup() return 1 end
function GetPrimaryTalentTree() return 1 end
C_Container.GetContainerItemQuestInfo = function() return { isQuestItem = false } end
Constants = { CurrencyConsts = {} }
EventRegistry = { RegisterCallback = function() end, TriggerEvent = function() end, RegisterFrameEventAndCallback = function() end }
EventUtil = { ContinueOnAddOnLoaded = function(_, fn) fn() end, RegisterOnceFrameEventAndCallback = function() end }
ScrollUtil = nil
DevTools_Dump = function() end
C_AreaPoiInfo = {}
C_TaxiMap = {}
function NumTaxiNodes() return 0 end
function TakeTaxiNode() end
function TaxiNodeCost() return 0 end
function TaxiNodeName() return "" end
function GetGameTime() return 12, 0 end
function GetSessionTime() return 0 end
function RequestTimePlayed() end
function GetAchievementInfo() return nil end
function GetStatistic() return "0" end
C_PlayerInfo = { GetPlayerMythicPlusRatingSummary = function() return nil end, IsPlayerNPERestricted = function() return false end }
C_ClassColor = { GetClassColor = function(c) return RAID_CLASS_COLORS[c] end }
GetClassColor = function(c) local col = RAID_CLASS_COLORS[c] or color(1, 1, 1) return col.r, col.g, col.b, col.colorStr end
C_CreatureInfo = { GetClassInfo = function() return nil end }
function GetNumClasses() return 9 end
function GetClassInfo(i) local c = CLASS_SORT_ORDER[i] return LOCALIZED_CLASS_NAMES_MALE[c], c, i end
C_XMLUtil = nil
C_Texture = { GetAtlasInfo = function() return nil end }
C_StorePublic = { IsEnabled = function() return false end }
C_Console = {}
C_Minimap = { GetNumTrackingTypes = function() return 0 end }
function GetNumTrackingTypes() return 0 end
function GetTrackingInfo() return nil end
function GetTrackingTexture() return nil end
C_Minimap.GetTrackingInfo = function() return nil end
C_SpellBook = { GetNumSpellBookSkillLines = function() return 0 end }
function GetNumSpellTabs() return 0 end
function GetSpellTabInfo() return nil end
function GetSpellBookItemName() return nil end
function IsUsableSpell() return true end
BOOKTYPE_SPELL = "spell"
C_VoiceChat = {}
C_TTSSettings = {}
C_Social = {}
C_Housing = nil
ColorPickerFrame = CreateFrame("Frame", "ColorPickerFrame", UIParent); ColorPickerFrame:Hide()
OpacitySliderFrame = CreateFrame("Slider", "OpacitySliderFrame", ColorPickerFrame)
function GameTooltip_AddBlankLineToTooltip() end
function SetItemRef() end
function HandleModifiedItemClick() return false end
function DressUpItemLink() end
function IsDressableItem() return false end
SlashCmdList = {}
hash_SlashCmdList = {}
function WOW.slash(cmd)
    local word, rest = cmd:match("^(/%S+)%s*(.*)$")
    for k, fn in pairs(SlashCmdList) do
        for i = 1, 10 do
            local s = _G["SLASH_" .. k .. i]
            if not s then break end
            if s:lower() == word:lower() then return WOW.call("slash " .. cmd, fn, rest, ChatFrame1EditBox) end
        end
    end
    error("no slash command " .. word)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
function WOW.fire(e, ...)
    if e == "ADDON_ACTION_BLOCKED" or e == "ADDON_ACTION_FORBIDDEN" then WOW.blockedEvents = (WOW.blockedEvents or 0) + 1 end
    local list = {}
    for _, f in ipairs(WOW.frames) do if f._events[e] and f._scripts.OnEvent then list[#list + 1] = f end end
    local prev = WOW.inClick
    WOW.inClick = false -- nor are events
    for _, f in ipairs(list) do WOW.call(e, f._scripts.OnEvent, f, e, ...) end
    WOW.inClick = prev
end
WOW.fire2 = WOW.fire

-- Open / close the game's own windows the way the client does
function WOW.openMail()
    WOW.interaction = Enum.PlayerInteractionType.MailInfo
    MailFrame:Show(); InboxFrame:Show()
    WOW.fire("MAIL_SHOW")
    WOW.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", Enum.PlayerInteractionType.MailInfo)
    WOW.fire("MAIL_INBOX_UPDATE")
    WOW.run(0.5)
end
function WOW.closeMail()
    WOW.interaction = nil
    MailFrame:Hide()
    WOW.fire("MAIL_CLOSED")
    WOW.fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", Enum.PlayerInteractionType.MailInfo)
    WOW.run(0.5)
end
function WOW.openAH()
    WOW.interaction = Enum.PlayerInteractionType.Auctioneer
    AuctionHouseFrame:Show()
    AuctionHouseFrame.displayMode = AuctionHouseFrameDisplayMode.Buy
    WOW.fire("AUCTION_HOUSE_SHOW")
    WOW.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", Enum.PlayerInteractionType.Auctioneer)
    WOW.run(0.5)
end
function WOW.closeAH()
    WOW.interaction = nil
    AuctionHouseFrame:Hide()
    WOW.fire("AUCTION_HOUSE_CLOSED")
    WOW.fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", Enum.PlayerInteractionType.Auctioneer)
    WOW.run(0.5)
end
function WOW.openMerchant()
    WOW.interaction = Enum.PlayerInteractionType.Merchant
    MerchantFrame:Show()
    WOW.fire("MERCHANT_SHOW")
    WOW.run(0.5)
end
function WOW.closeMerchant()
    WOW.interaction = nil
    MerchantFrame:Hide()
    WOW.fire("MERCHANT_CLOSED")
    WOW.run(0.5)
end
function WOW.openProfession()
    WOW.prof.open = true
    ProfessionsFrame:Show()
    WOW.fire("TRADE_SKILL_SHOW")
    WOW.fire("TRADE_SKILL_LIST_UPDATE")
    WOW.fire("TRADE_SKILL_DATA_SOURCE_CHANGED")
    WOW.run(0.5)
end
function WOW.closeProfession()
    WOW.prof.open = false
    ProfessionsFrame:Hide()
    WOW.fire("TRADE_SKILL_CLOSE")
    WOW.run(0.5)
end
function WOW.openTrainer()
    WOW.interaction = Enum.PlayerInteractionType.Trainer
    WOW.fire("TRAINER_SHOW")
    WOW.run(0.5)
end

---------------------------------------------------------------------------
-- Loading: .toc and .xml with <Script> and <Include>
---------------------------------------------------------------------------
local function readFile(p) local f = io.open(p, "rb") if not f then return nil end local s = f:read("a") f:close() return s end
local function dirOf(p) return p:match("^(.*)[/\\]") or "." end
local function norm(p) return (p:gsub("\\", "/")) end

local addonName, addonNS = os.getenv("WOW_ADDON") or "FellowshipSync", {}
WOW.addonName = addonName
local here = debug.getinfo(1, "S").source:match("^@(.*)/") or "."
WOW.ns = addonNS
local function runLua(path)
    local chunk, err = loadfile(path)
    if not chunk then error("load " .. path .. ": " .. tostring(err)) end
    local ok, e = xpcall(chunk, debug.traceback, addonName, addonNS)
    if not ok then error("running " .. path .. ": " .. tostring(e)) end
end
local function runXml(path)
    local s = assert(readFile(path), "missing " .. path)
    s = s:gsub("<!%-%-.-%-%->", "")
    local base = dirOf(path)
    for tag, file in s:gmatch("<(%a+)%s+file%s*=%s*\"([^\"]+)\"") do
        local p = base .. "/" .. norm(file)
        if tag == "Script" then runLua(p) elseif tag == "Include" then runXml(p) end
    end
end
WOW.loadedFiles = {}
function WOW.load(dir)
    WOW.dir = dir
    local tocName = os.getenv("WOW_TOC") or (addonName .. "_Camelot.toc")
    local toc = readFile(dir .. "/" .. tocName) or readFile(dir .. "/" .. addonName .. ".toc")
    assert(toc, "no toc in " .. dir)
    WOW.tocVersion = toc:match("## Version:%s*(%S+)")
    for line in toc:gmatch("[^\r\n]+") do
        line = line:gsub("^%s+", ""):gsub("%s+$", "")
        if line ~= "" and not line:match("^#") then
            local p = dir .. "/" .. norm(line)
            if not readFile(p) and line:match("^Libs[/\\]") then p = here .. "/libs/" .. norm(line):gsub("^Libs/", "") end
            WOW.loadedFiles[#WOW.loadedFiles + 1] = line
            if p:match("%.xml$") then runXml(p) else runLua(p) end
        end
    end
    WOW.loadedAddons = { [addonName] = true }
    WOW.fire("ADDON_LOADED", addonName)
    WOW.run(0)
end

function WOW.login()
    WOW.loggedIn = true
    WOW.fire("PLAYER_LOGIN")
    WOW.fire("PLAYER_ENTERING_WORLD", true, false)
    WOW.fire("BAG_UPDATE_DELAYED")
    WOW.fire("PLAYER_MONEY")
    WOW.run(6)
end

-- Saved variables survive a "reload": keep the tables, run the addon again on them
function WOW.savedVariables() return { FellowshipSyncDB = _G.FellowshipSyncDB } end

---------------------------------------------------------------------------
-- Strict globals: reading an unknown game global is logged, then behaves like the real
-- client (nil). Lower-case names and addon globals are ignored.
---------------------------------------------------------------------------
known = known or {}
for k, v in pairs({ LibStub = true, FellowshipSyncDB = true, OpenMap = true, OpenMapAPI = true,
                TradeSkillFrame = true, RegionalUniqueNamesEnabled = true, GetNumGuildTradeSkill = true,
                Auctionator = true, TSM_API = true, TradeSkillMasterDB = true, AUCTIONATOR_PRICE_DATABASE = true,
                LibDBIcon = true, ElvUI = true, OneForAll = true }) do known[k] = v end
setmetatable(_G, { __index = function(_, k)
    if type(k) == "string" and k:match("^[A-Z]") and not known[k] then
        local where = debug.getinfo(2, "Sl")
        local src = where and where.short_src or "?"
        if not src:find("libs/", 1, true) and not src:find("Libs/", 1, true) and not src:find("wowfake", 1, true)
            and not src:match("t_[%w_]+%.lua$") and not src:match("lib%.lua$") and src ~= "[C]" then
            WOW.missing[k] = (WOW.missing[k] or 0) + 1
            WOW.missingAt = WOW.missingAt or {}
            WOW.missingAt[k] = WOW.missingAt[k] or (src:match("[^/]+/[^/]+$") or src) .. ":" .. tostring(where.currentline)
        end
    end
    return nil
end })
function WOW.missingReport()
    local t = {}
    for k, n in pairs(WOW.missing) do t[#t + 1] = string.format("%s (%dx, first at %s)", k, n, WOW.missingAt[k] or "?") end
    table.sort(t)
    return t
end

return WOW
