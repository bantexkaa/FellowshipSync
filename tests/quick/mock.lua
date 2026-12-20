-- Compact mock of the WoW client for FellowshipSync (load, click through, measure).
local M = { events = {}, frameEvents = {}, timers = {}, outbox = {}, chat = {}, printed = {}, widgets = {} }
MOCK = M
local GAME = os.getenv("GAME") or "retail"
M.game = GAME
local BUILDS = { retail = { "12.0.5", 120005, 90 }, forever = { "1.60.1", 16001, 60 }, era = { "1.15.9", 11509, 60 },
                 tbc = { "2.5.6", 20506, 70 }, mists = { "5.5.4", 50504, 90 } }
local B = BUILDS[GAME]
M.maxLevel = B[3]

-- Anything not mocked below is a harmless callable stand-in that returns nil.
local NILS = { issecretvalue = true, BugGrabber = true, LibStub = false, ElvUI = true, WOW_PROJECT_CAMELOT = GAME ~= "forever",
               TooltipDataProcessor = true, Settings = true, InterfaceOptions_AddCategory = true }
local function Stub()
    return setmetatable({}, { __call = function() return nil end,
        __index = function(t, k) local s = Stub(); rawset(t, k, s); return s end })
end
setmetatable(_G, { __index = function(t, k)
    if type(k) ~= "string" or NILS[k] then return nil end
    if k:match("^[A-Z]") then local s = Stub(); rawset(t, k, s); return s end
end })

-- Lua helpers WoW provides
function strtrim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
tinsert, tremove, format, floor, ceil, max, min, abs = table.insert, table.remove, string.format, math.floor, math.ceil, math.max, math.min, math.abs
function strsplit(sep, s) local out = {} for part in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[#out + 1] = part end return table.unpack(out) end
function strjoin(sep, ...) return table.concat({ ... }, sep) end
function Ambiguate(n) return n end
unpack = table.unpack
bit = load([[return { band = function(a, b) return a & b end, bor = function(a, b) return a | b end, bxor = function(a, b) return a ~ b end,
  bnot = function(a) return ~a & 0xFFFFFFFF end, lshift = function(a, n) return (a << n) & 0xFFFFFFFF end,
  rshift = function(a, n) return (a & 0xFFFFFFFF) >> n end }]])()
time, date = os.time, os.date
function debugprofilestop() return os.clock() * 1000 end
function GetTime() return os.clock() end
function hooksecurefunc(a, b, c)
    local tbl, name, fn = _G, a, b
    if type(a) == "table" then tbl, name, fn = a, b, c end
    local orig = tbl[name]
    tbl[name] = function(...) local r = { orig and orig(...) } fn(...) return table.unpack(r) end
end

-- Game identity
WOW_PROJECT_ID = GAME == "forever" and 18 or 1
if GAME == "forever" then WOW_PROJECT_CAMELOT = 18 end
function GetBuildInfo() return B[1], "70000", "", B[2] end
function GetLocale() return M.locale or "enUS" end
function GetCurrentRegion() return 3 end
function GetMaxPlayerLevel() return B[3] end
M.units = { player = { name = "Kima", level = B[3], guid = "Player-1-0001" } }
local function U(u) return M.units[u] end
function UnitName(u) local x = U(u); if x then return x.name, (GAME == "forever" and u == "player") and "Stormborn" or nil end end
function UnitGUID(u) local x = U(u); return x and x.guid end
function UnitLevel(u) local x = U(u); return x and x.level or 0 end
function UnitClass(u) return "Paladin", "PALADIN", 2 end
function UnitRace() return "Orc", "Orc" end
function UnitFactionGroup() return "Horde", "Horde" end
function UnitExists(u) return U(u) ~= nil end
function UnitIsPlayer(u) return u == "player" end
function UnitIsUnit(a, b) return a == b end
function UnitIsDeadOrGhost() return false end
function UnitHealth() return 100 end
function UnitHealthMax() return 100 end
function UnitXP() return 0 end
function UnitXPMax() return 1000 end
function GetXPExhaustion() return 0 end
function GetRealmName() return "Test Realm" end
function GetNormalizedRealmName() return "TestRealm" end
function GetRealZoneText() return "Orgrimmar" end
function GetSubZoneText() return "" end
function GetZoneText() return "Orgrimmar" end
function GetMoney() return 123456 end
function IsInGuild() return true end
function GetGuildInfo() return "Fellowship", "Officer", 1 end
function GetNumGuildMembers() return 0 end
function IsInGroup() return false end
function IsInRaid() return false end
function GetNumGroupMembers() return 0 end
function InCombatLockdown() return false end
function IsInInstance() return false, "none" end
function GetCursorPosition() return 0, 0 end
function GetScreenWidth() return 1920 end
function GetScreenHeight() return 1080 end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
function UpdateAddOnMemoryUsage() end
function GetAddOnMemoryUsage() return 2048 end
function GetAchievementInfo() return nil end
function GetStatistic() return nil end
function GetCategoryList() return {} end
function GetNumSkillLines() return 0 end
function GetProfessions() return nil end
RAID_CLASS_COLORS = {}
for _, c in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID", "DEATHKNIGHT", "MONK", "DEMONHUNTER", "EVOKER" }) do
    RAID_CLASS_COLORS[c] = { r = 0.8, g = 0.6, b = 0.4, colorStr = "ffcc9966" }
end
LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE = {}, {}
for c in pairs(RAID_CLASS_COLORS) do
    local n = c:sub(1, 1) .. c:sub(2):lower()
    LOCALIZED_CLASS_NAMES_MALE[c], LOCALIZED_CLASS_NAMES_FEMALE[c] = n, n
end
UISpecialFrames, SlashCmdList = {}, {}
C_Timer = { After = function(_, fn) table.insert(M.timers, { fn = fn }) end, NewTicker = function() return { Cancel = function() end } end }
C_ChatInfo = { SendChatMessage = function(msg, ch) table.insert(M.chat, { msg, ch }) end }
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) table.insert(M.printed, m) end }
function print(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end table.insert(M.printed, table.concat(t, " ")) end

-- Frames ------------------------------------------------------------------
local Methods = {}
local function NewObj(kind, parent)
    local o = setmetatable({ __kind = kind, __parent = parent, __shown = true, __scripts = {}, __w = 0, __h = 0 }, {
        __index = function(t, k)
            local m = Methods[k]
            if m then return m end
            if type(k) == "string" and k:match("^[A-Z]") then return function() end end
        end })
    return o
end
M.NewObj = NewObj
function Methods:Show() local was = self:IsShown(); self.__shown = true; if not was and self.__scripts.OnShow then self.__scripts.OnShow(self) end end
function Methods:Hide() local was = self.__shown; self.__shown = false; if was and self.__scripts.OnHide then self.__scripts.OnHide(self) end end
function Methods:SetShown(v) if v then self:Show() else self:Hide() end end
function Methods:IsShown() return self.__shown end
function Methods:IsVisible() local f = self while f do if not f.__shown then return false end f = f.__parent end return true end
function Methods:SetScript(n, fn) self.__scripts[n] = fn end
function Methods:GetScript(n) return self.__scripts[n] end
function Methods:HookScript(n, fn) local o = self.__scripts[n]; self.__scripts[n] = o and function(...) o(...); fn(...) end or fn end
function Methods:HasScript() return true end
function Methods:Fire(n, ...) local fn = self.__scripts[n]; if fn then return fn(self, ...) end end
function Methods:Click(button) return self:Fire("OnClick", button or "LeftButton") end
function Methods:SetText(t) self.__text = t ~= nil and tostring(t) or nil; if self.__kind == "EditBox" and self.__scripts.OnTextChanged then self.__scripts.OnTextChanged(self, false) end end
function Methods:GetText() return self.__text end
function Methods:SetFormattedText(f, ...) self.__text = string.format(f, ...) end
function Methods:GetStringWidth() return #(tostring(self.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) * 6 end
function Methods:GetStringHeight() return 12 end
function Methods:IsTruncated() return false end
function Methods:SetFont(path, size, flags) self.__font = { path, size or 12, flags or "" } return true end
function Methods:GetFont() local f = self.__font or { "Fonts\\FRIZQT__.TTF", 12, "" } return f[1], f[2], f[3] end
function Methods:SetSize(w, h) self.__w, self.__h = w or 0, h or 0 end
function Methods:SetWidth(w) self.__w = w or 0 end
function Methods:SetHeight(h) self.__h = h or 0 end
function Methods:GetWidth() return self.__w end
function Methods:GetHeight() return self.__h end
function Methods:GetSize() return self.__w, self.__h end
function Methods:SetPoint(...) self.__points = self.__points or {}; table.insert(self.__points, { ... }) end
function Methods:ClearAllPoints() self.__points = {} end
function Methods:GetPoint(i) local p = (self.__points or {})[i or 1]; if p then return p[1], p[2], p[3], p[4], p[5] end end
function Methods:GetParent() return self.__parent end
function Methods:SetParent(p) self.__parent = p end
function Methods:GetName() return self.__name end
function Methods:GetFrameLevel() return self.__level or 1 end
function Methods:SetFrameLevel(l) self.__level = l end
function Methods:GetFrameStrata() return self.__strata or "MEDIUM" end
function Methods:SetFrameStrata(s) self.__strata = s end
function Methods:GetEffectiveScale() return 1 end
function Methods:GetScale() return 1 end
function Methods:IsMouseOver() return M.mouseOver == self end
function Methods:SetChecked(v) self.__checked = v and true or false end
function Methods:GetChecked() return self.__checked end
function Methods:HasFocus() return false end
function Methods:GetNumber() return tonumber(self.__text) or 0 end
function Methods:GetMinMaxValues() return 0, 1 end
function Methods:GetValue() return self.__value or 0 end
function Methods:SetValue(v) self.__value = v end
function Methods:RegisterEvent(e) M.frameEvents[e] = M.frameEvents[e] or {}; table.insert(M.frameEvents[e], self) end
function Methods:CreateFontString() return NewObj("FontString", self) end
function Methods:CreateTexture() return NewObj("Texture", self) end
function Methods:CreateLine() return NewObj("Line", self) end
function Methods:CreateMaskTexture() return NewObj("Texture", self) end
function Methods:CreateAnimationGroup()
    local ag = { playing = false }
    function ag:CreateAnimation() return setmetatable({}, { __index = function() return function() end end }) end
    function ag:SetLooping() end
    function ag:Play() self.playing = true end
    function ag:Stop() self.playing = false end
    function ag:IsPlaying() return self.playing end
    return ag
end
function Methods:GetCanvas() return self.__canvas end
function Methods:GetMapID() return 1429 end
function Methods:GetCanvasScale() return 1 end
function Methods:GetUnit() return nil end
function Methods:NumLines() return 0 end
function Methods:GetChildren() return end
function Methods:GetRegions() return end
function Methods:SetResizeBounds() end
M.frames = {}
function CreateFrame(kind, name, parent)
    local f = NewObj(kind, parent)
    f.__name = name
    if name then _G[name] = f end
    table.insert(M.frames, f)
    return f
end
UIParent = CreateFrame("Frame", "UIParent")
UIParent.__w, UIParent.__h = 1920, 1080
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", UIParent)
Minimap = CreateFrame("Frame", "Minimap", UIParent)
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
WorldMapFrame.__shown = false
WorldMapFrame.__canvas = CreateFrame("Frame", nil, WorldMapFrame)

-- Events ------------------------------------------------------------------
function M.Fire(ev, ...)
    for _, h in ipairs(M.events[ev] or {}) do
        local fn = h.handler
        if type(fn) == "string" then h.target[fn](h.target, ev, ...)
        elseif type(fn) == "function" then fn(ev, ...)
        elseif h.target[ev] then h.target[ev](h.target, ev, ...) end
    end
    for _, f in ipairs(M.frameEvents[ev] or {}) do local s = f.__scripts.OnEvent; if s then s(f, ev, ...) end end
end
function M.RunTimers(times)
    for _ = 1, times or 1 do
        local list = M.timers
        M.timers = {}
        for _, t in ipairs(list) do pcall(t.fn) ; if t.repeating then table.insert(M.timers, t) end end
    end
end

-- Ace3 ---------------------------------------------------------------------
local libs = {}
function LibStub(name, silent) local l = libs[name]; if not l and not silent then error("library missing: " .. tostring(name)) end return l end
NILS.LibStub = nil

local AceEvent = {}
function AceEvent:RegisterEvent(ev, handler)
    M.events[ev] = M.events[ev] or {}
    table.insert(M.events[ev], { target = self, handler = handler })
end
function AceEvent:UnregisterEvent(ev)
    for i = #(M.events[ev] or {}), 1, -1 do if M.events[ev][i].target == self then table.remove(M.events[ev], i) end end
end
function AceEvent:RegisterMessage() end
function AceEvent:SendMessage() end
function AceEvent:Embed(t) t.RegisterEvent, t.UnregisterEvent = AceEvent.RegisterEvent, AceEvent.UnregisterEvent; return t end
libs["AceEvent-3.0"] = AceEvent
local AceTimer = {}
function AceTimer:ScheduleTimer(fn, delay, ...)
    local obj, args = self, { ... }
    local t = { fn = function() if type(fn) == "string" then obj[fn](obj, table.unpack(args)) else fn(table.unpack(args)) end end }
    table.insert(M.timers, t); return t
end
function AceTimer:ScheduleRepeatingTimer(fn, delay, ...)
    local t = AceTimer.ScheduleTimer(self, fn, delay, ...); t.repeating = true; t.delay = delay; return t
end
function AceTimer:CancelTimer(t) if t then t.repeating = false; t.fn = function() end end end
function AceTimer:CancelAllTimers() end
local AceComm = {}
function AceComm:RegisterComm(prefix, handler) self.__commPrefix, self.__commHandler = prefix, handler end
function AceComm:SendCommMessage(prefix, text, dist, target) table.insert(M.outbox, { prefix, text, dist, target }) end
local AceConsole = {}
function AceConsole:Print(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end table.insert(M.printed, table.concat(t, " ")) end
function AceConsole:RegisterChatCommand(cmd, fn) SlashCmdList[cmd] = fn end
local MIXINS = { ["AceEvent-3.0"] = AceEvent, ["AceTimer-3.0"] = AceTimer, ["AceComm-3.0"] = AceComm, ["AceConsole-3.0"] = AceConsole }
libs["AceTimer-3.0"], libs["AceComm-3.0"], libs["AceConsole-3.0"] = AceTimer, AceComm, AceConsole
local AceAddon = { addons = {} }
function AceAddon:NewAddon(name, ...)
    local a = { name = name }
    for i = 1, select("#", ...) do for k, v in pairs(MIXINS[select(i, ...)] or {}) do if k ~= "Embed" then a[k] = v end end end
    self.addons[name] = a
    return a
end
function AceAddon:GetAddon(name) return self.addons[name] end
libs["AceAddon-3.0"] = AceAddon

local function DeepCopy(v) if type(v) ~= "table" then return v end local t = {} for k, x in pairs(v) do t[k] = DeepCopy(x) end return t end
local AceDB = {}
function AceDB:New(sv, defaults, defaultProfile)
    local db = { profiles = { Default = DeepCopy(defaults.profile or {}) }, current = "Default", callbacks = {} }
    db.profile, db.char, db.global = db.profiles.Default, DeepCopy(defaults.char or {}), DeepCopy(defaults.global or {})
    db.defaults = defaults
    function db:GetCurrentProfile() return self.current end
    function db:GetProfiles() local t = {} for k in pairs(self.profiles) do t[#t + 1] = k end return t end
    function db:SetProfile(n) self.profiles[n] = self.profiles[n] or DeepCopy(self.defaults.profile); self.current = n; self.profile = self.profiles[n]; for _, cb in ipairs(self.callbacks) do local fn = cb[1][cb[2]]; if fn then fn(cb[1], cb[3], self, n) end end end
    function db:CopyProfile(n) self.profiles[self.current] = DeepCopy(self.profiles[n]); self.profile = self.profiles[self.current] end
    function db:DeleteProfile(n) self.profiles[n] = nil end
    function db:ResetProfile() self.profiles[self.current] = DeepCopy(self.defaults.profile); self.profile = self.profiles[self.current] end
    db.RegisterCallback = function(target, ev, method) table.insert(db.callbacks, { target, method or ev, ev }) end
    return db
end
libs["AceDB-3.0"] = AceDB

-- AceSerializer: Lua literals
local function Ser(v)
    local t = type(v)
    if t == "string" then return string.format("%q", v) end
    if t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
    if t == "table" then
        local parts = {}
        for k, x in pairs(v) do if type(x) ~= "function" and type(x) ~= "userdata" then parts[#parts + 1] = "[" .. Ser(k) .. "]=" .. Ser(x) end end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return "nil"
end
libs["AceSerializer-3.0"] = {
    Serialize = function(_, ...) local parts = {} for i = 1, select("#", ...) do parts[i] = Ser((select(i, ...))) end return "return " .. table.concat(parts, ",") end,
    Deserialize = function(_, s) local fn = load(s); if not fn then return false end return true, fn() end,
}

-- AceGUI: widgets that remember values and fire callbacks
local AceGUI = {}
function AceGUI:Create(kind)
    local w = NewObj("AceGUI", nil)
    w.kind, w.callbacks, w.children = kind, {}, {}
    w.frame = CreateFrame("Frame")
    w.content = CreateFrame("Frame")
    table.insert(M.widgets, w)
    function w:SetCallback(ev, fn) self.callbacks[ev] = fn end
    function w:Fire(ev, ...) local fn = self.callbacks[ev]; if fn then return fn(self, ev, ...) end end
    function w:AddChild(c) table.insert(self.children, c) end
    function w:ReleaseChildren() self.children = {} end
    function w:SetValue(v) self.value = v; if self.kind == "CheckBox" then self.__checked = v end end
    function w:GetValue() return self.value end
    function w:SetText(t) self.__text = t end
    function w:GetText() return self.__text end
    function w:SetLabel(t) self.label = t end
    function w:SetList(l) self.list = l end
    function w:SetTabs(t) self.tabs = t end
    function w:SelectTab(v) self.selected = v; self:Fire("OnGroupSelected", v) end
    return w
end
libs["AceGUI-3.0"] = AceGUI
M.libs = libs
