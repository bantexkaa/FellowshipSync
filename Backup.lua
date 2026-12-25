local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local Backup = FS.Backup
local W = FS.W

---------------------------------------------------------------------------
-- Backup and restore
-- Everything this computer knows about YOUR characters (plus your settings and your notes)
-- as one block of text to keep in a file. Other players' stats are left out: they come back
-- by themselves when they sync. Passwords and the network key are never included.
--   "FSB1:<checksum>:<text>"   (AceSerializer -> LibDeflate -> printable text)
---------------------------------------------------------------------------

local PREFIX, FORMAT = "FSB1", 1
local MAX_TEXT = 8 * 1024 * 1024
-- The parts of the shared data that belong to you. Lists of other players are not in here.
local GLOBAL_KEYS = { "people", "bets", "wagerResults", "bountyDone", "customWagers", "deathrolls", "raffles", "raffleSettings",
                      "listSort", "marksCarry", "accMilestones", "hideWhatsNew", "setupDone", "hidden", "forgotten" }
Backup.GLOBAL_KEYS = GLOBAL_KEYS

-- A plain copy: only text, numbers, yes/no and tables, never deeper than 12 levels.
local function Copy(v, depth)
    local t = type(v)
    if t == "string" or t == "boolean" then return v end
    if t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then return nil end
        return v
    end
    if t ~= "table" or (depth or 0) > 12 then return nil end
    local out = {}
    for k, x in pairs(v) do
        if type(k) == "string" or type(k) == "number" then out[k] = Copy(x, (depth or 0) + 1) end
    end
    return out
end

-- Drops anything that isn't the kind of value the addon expects there (text where a number belongs...).
local function Fit(data, template)
    if type(data) ~= "table" or type(template) ~= "table" then return data end
    for k, want in pairs(template) do
        local have = data[k]
        if have ~= nil then
            if type(want) == "number" and type(have) == "string" then have = tonumber(have); data[k] = have end
            if type(have) ~= type(want) then data[k] = nil
            elseif type(want) == "table" then Fit(have, want) end
        end
    end
    return data
end

local function Libs()
    return LibStub("AceSerializer-3.0", true), LibStub("LibDeflate", true)
end

local function OwnRecords()
    local out = {}
    for key, rec in pairs(FS.db.global.characters) do
        if rec.isMyChar and not rec.isMock then out[key] = Copy(rec) end
    end
    return out
end

function Backup:Collect()
    FS.Tracker:Snapshot()
    local sv, g = FS.db.sv, FS.db.global
    local own = OwnRecords()
    local data = { app = "FellowshipSync", format = FORMAT, game = FS.GAME, version = FS.VERSION, db = g.dbVersion, t = time(),
                   from = FS.db.keys and FS.db.keys.char, chars = Copy(sv.char or {}), own = own, global = {}, events = {},
                   profiles = Copy(sv.profiles or {}), profileKeys = Copy(sv.profileKeys or {}) }
    for _, key in ipairs(GLOBAL_KEYS) do data.global[key] = Copy(g[key]) end
    for _, ev in ipairs(g.events) do if own[ev.who] then table.insert(data.events, Copy(ev)) end end
    for _, p in pairs(data.profiles) do if type(p) == "table" then p.bnetPassword = nil end end
    return data
end

function Backup:Encode(data)
    local S, D = Libs()
    if not S or not D then return nil end
    local packed = D:CompressDeflate(S:Serialize(data), { level = 6 })
    if not packed then return nil end
    return string.format("%s:%d:%s", PREFIX, D:Adler32(packed), D:EncodeForPrint(packed))
end

function Backup:Export() return self:Encode(self:Collect()) end

-- Reads pasted text. Returns the backup, or nil and what is wrong with it.
function Backup:Read(text)
    local S, D = Libs()
    if not S or not D then return nil, "A library is missing. Reinstall FellowshipSync." end
    if type(text) ~= "string" or #text > MAX_TEXT then return nil, "This is not a FellowshipSync backup." end
    text = text:gsub("%s+", "")
    local prefix, sum, body = text:match("^(FSB%d+):(%d+):(.+)$")
    if not prefix then return nil, "This is not a FellowshipSync backup." end
    if prefix ~= PREFIX then return nil, "This backup was made with a newer version. Update FellowshipSync first." end
    local packed = D:DecodeForPrint(body)
    if not packed or D:Adler32(packed) ~= tonumber(sum) then return nil, "The text is incomplete or damaged. Copy the whole backup and try again." end
    local raw = D:DecompressDeflate(packed)
    local ok, data
    if raw then ok, data = S:Deserialize(raw) end
    if not ok or type(data) ~= "table" or data.app ~= "FellowshipSync" or type(data.chars) ~= "table" then
        return nil, "The text is incomplete or damaged. Copy the whole backup and try again."
    end
    if (tonumber(data.format) or 0) > FORMAT or (tonumber(data.db) or 0) > (tonumber(FS.db.global.dbVersion) or 0) then
        return nil, "This backup was made with a newer version. Update FellowshipSync first."
    end
    if data.game ~= FS.GAME then return nil, "This backup is from another version of World of Warcraft." end
    data = Copy(data)
    data.t = tonumber(data.t) or 0
    for _, part in ipairs({ "chars", "own", "global", "events", "profiles", "profileKeys" }) do
        if type(data[part]) ~= "table" then data[part] = {} end
    end
    for key, c in pairs(data.chars) do if type(c) ~= "table" then data.chars[key] = nil else Fit(c, FS.DEFAULTS.char) end end
    for key, r in pairs(data.own) do if type(r) ~= "table" then data.own[key] = nil end end
    for key, p in pairs(data.profiles) do
        if type(p) ~= "table" then data.profiles[key] = nil else p.bnetPassword = nil; Fit(p, FS.DEFAULTS.profile) end
    end
    Fit(data.global, FS.DEFAULTS.global)
    return data
end

-- "Kima Stormborn - PvE" -> "Kima Stormborn"
local function NameOf(charKey) return tostring(charKey):match("^(.-) %- ") or tostring(charKey) end

-- Blizzard has renamed realms before, and then the game treats you as a brand-new character.
-- If the backup has exactly one character with your name under another realm name, that is you.
function Backup:TargetKey(data, key)
    local mine = FS.db.keys and FS.db.keys.char
    if not mine or key == mine or data.chars[mine] or NameOf(key) ~= NameOf(mine) then return key end
    if FS.db.sv.char and FS.db.sv.char[key] then return key end
    for other in pairs(data.chars) do if other ~= key and NameOf(other) == NameOf(mine) then return key end end
    return mine
end

-- Counters only ever go up, so they tell which copy is the newer one.
local function Newer(saved, now)
    local a, b = 0, 0
    for _, k in ipairs(FS.COUNTER_KEYS) do
        local x, y = tonumber((saved.stats or {})[k]) or 0, tonumber((now.stats or {})[k]) or 0
        if x > y then a = a + 1 elseif y > x then b = b + 1 end
    end
    if a == b then return "same" end
    return a > b and "backup" or "now"
end

-- What restoring would do, character by character: { key, target, state = "new" | "backup" | "same" | "now", ... }
function Backup:Plan(data)
    local out = {}
    local chars = FS.db.sv.char or {}
    for key, saved in pairs(data.chars) do
        local target = self:TargetKey(data, key)
        local now = chars[target]
        table.insert(out, { key = key, target = target, state = now and Newer(saved, now) or "new",
                            kills = tonumber((saved.stats or {}).kills) or 0, killsNow = now and tonumber((now.stats or {}).kills) or 0 })
    end
    table.sort(out, function(a, b) return a.key < b.key end)
    return out
end

-- Adds what is missing; what you already have stays. Of two lists the longer one wins.
local function FillIn(dst, src)
    for k, v in pairs(src) do
        if dst[k] == nil then dst[k] = v
        elseif type(v) == "table" and type(dst[k]) == "table" then
            if #v > 0 or #dst[k] > 0 then
                if #v > #dst[k] then dst[k] = v end
            else FillIn(dst[k], v) end
        end
    end
end

local function KeepPasswords(profiles, old)
    for name, p in pairs(profiles) do
        local was = old and old[name]
        if type(was) == "table" then p.bnetPassword = was.bnetPassword end
    end
    return profiles
end

-- Writes the backup into the saved data. The game must reload afterwards.
-- opts.settings: also bring back your settings. opts.all: also characters whose current data is newer.
function Backup:Apply(data, opts)
    opts = opts or {}
    local undo
    if not opts.undo then
        undo = self:Export()
        if not undo then return false end
    end
    local sv, g = FS.db.sv, FS.db.global
    data = Copy(data)
    sv.char = sv.char or {}
    if opts.undo then
        for key in pairs(sv.char) do if not data.chars[key] then sv.char[key] = nil end end
        for key, rec in pairs(g.characters) do if rec.isMyChar and not data.own[key] then g.characters[key] = nil end end
        for _, key in ipairs(GLOBAL_KEYS) do g[key] = data.global[key] end
    else
        if opts.settings then
            for _, key in ipairs({ "raffleSettings", "hideWhatsNew" }) do if data.global[key] ~= nil then g[key] = data.global[key] end end
        end
        FillIn(g, data.global)
    end
    local count, renamed = 0, nil
    for _, row in ipairs(self:Plan(data)) do
        if opts.undo or opts.all or row.state ~= "now" then
            sv.char[row.target] = data.chars[row.key]
            count = count + 1
            if row.target ~= row.key then renamed = NameOf(row.key) end
        end
    end
    for key, rec in pairs(data.own) do
        local have = g.characters[key]
        if renamed and key ~= FS:GetPlayerKey() and FS.ShortName(key) == renamed then have = rec end -- the old name of this very character
        if opts.undo or not have or (tonumber(rec.lastUpdate) or 0) > (tonumber(have.lastUpdate) or 0) then
            rec.isMyChar, rec.fullName = true, rec.fullName or key
            g.characters[key] = rec
        end
    end
    local ids = {}
    for _, ev in ipairs(g.events) do if ev.id then ids[ev.id] = true end end
    for _, ev in ipairs(data.events) do
        if type(ev) == "table" and ev.id and ev.kind and ev.who and tonumber(ev.t) and not ids[ev.id] then table.insert(g.events, ev) end
    end
    table.sort(g.events, function(a, b) return (tonumber(a.t) or 0) > (tonumber(b.t) or 0) end)
    for i = #g.events, 151, -1 do g.events[i] = nil end
    if (opts.settings or opts.undo) and next(data.profiles) then
        KeepPasswords(data.profiles, sv.profiles)
        sv.profiles = sv.profiles or {}
        for name, p in pairs(data.profiles) do sv.profiles[name] = p end
        sv.profileKeys = sv.profileKeys or {}
        for key, name in pairs(data.profileKeys) do
            if type(name) == "string" and (sv.profiles[name]) then sv.profileKeys[key] = name end
        end
    end
    g.setupDone = true
    g.restoreUndo = undo and { t = time(), text = undo } or nil
    return true, count
end

function Backup:CanUndo() return type(FS.db.global.restoreUndo) == "table" end

function Backup:Undo()
    local u = FS.db.global.restoreUndo
    local data = u and self:Read(u.text)
    if not data then FS:Print(W.T("There is no restore to undo.")) return false end
    self:Apply(data, { undo = true })
    ReloadUI()
    return true
end

---------------------------------------------------------------------------
-- Windows
---------------------------------------------------------------------------

function Backup:ShowExport()
    local text = self:Export()
    if not text then FS:Print(W.T("Could not make a backup.")) return end
    FS.db.global.lastBackup = time()
    local e = W.CopyBox(W.T("Backup") .. "  -  " .. date("%Y-%m-%d"), text)
    e.hint:SetText(W.T("Press Ctrl+C and paste it into a text file you keep. It holds your private notes, so don't post it."))
    return e
end

local STATES = {
    new = { "Not on this computer yet: will be added", "1eff00" },
    backup = { "The backup has more: will be restored", "1eff00" },
    same = { "Same as now", "aaaaaa" },
    now = { "You have newer data now: will be kept", "ffd100" },
}

function Backup:ShowRestore()
    local f = self.window
    if not f then
        f = W.Box(UIParent, "panel")
        self.window = f
        f:SetSize(640, 440)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:EnableMouse(true)
        f.title = W.Text(f, "GameFontNormalLarge")
        f.title:SetPoint("TOPLEFT", 14, -12)
        f.title:SetText(W.T("Restore a Backup"))
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        f.hint = W.Text(f, "GameFontHighlightSmall")
        f.hint:SetPoint("TOPLEFT", 14, -36)
        f.hint:SetPoint("TOPRIGHT", -14, -36)
        f.hint:SetText(W.T("Click in the box and press Ctrl+V to paste your backup."))
        local holder = W.Box(f, "card")
        holder:SetPoint("TOPLEFT", 14, -56)
        holder:SetPoint("TOPRIGHT", -14, -56)
        holder:SetHeight(110)
        local scroll = CreateFrame("ScrollFrame", nil, holder, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 8, -8)
        scroll:SetPoint("BOTTOMRIGHT", -30, 8)
        local box = CreateFrame("EditBox", nil, scroll)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetFontObject(ChatFontNormal)
        box:SetWidth(560)
        box:SetHeight(90)
        if box.SetMaxLetters then box:SetMaxLetters(0) end
        if box.SetMaxBytes then box:SetMaxBytes(0) end
        box:SetScript("OnEscapePressed", function() f:Hide() end)
        box:SetScript("OnTextChanged", function() self:Check() end)
        scroll:SetScrollChild(box)
        holder:EnableMouse(true)
        holder:SetScript("OnMouseDown", function() box:SetFocus() end)
        f.box = box
        f.info = W.Text(f, "GameFontHighlight")
        f.info:SetPoint("TOPLEFT", 14, -178)
        f.info:SetPoint("TOPRIGHT", -14, -178)
        f.info:SetWordWrap(true)
        f.info:SetSpacing(4)
        f.settings = W.Check(f, W.T("Also bring back my settings"), function() end)
        f.settings:SetPoint("BOTTOMLEFT", 14, 68)
        f.all = W.Check(f, W.T("Also replace characters that have newer data now"), function() self:Check() end)
        f.all:SetPoint("BOTTOMLEFT", 14, 44)
        f.go = W.Button(f, W.T("Restore and Reload"), 180, 24, function()
            if not self.found then return end
            local ok, n = self:Apply(self.found, { settings = f.settings:GetChecked() and true or false, all = f.all:GetChecked() and true or false })
            if not ok then FS:Print(W.T("Could not make a safety copy first, so nothing was changed.")) return end
            FS:Print(string.format(W.T("Restored %d characters."), n))
            ReloadUI()
        end)
        f.go:SetPoint("BOTTOMRIGHT", -14, 12)
        f.note = W.Text(f, "GameFontDisableSmall")
        f.note:SetPoint("BOTTOMLEFT", 14, 18)
        f.note:SetText(W.T("A safety copy is kept, so you can undo it afterwards."))
    end
    f.settings:SetChecked(true)
    f.all:SetChecked(false)
    f.box:SetText("")
    f:Show()
    f.box:SetFocus()
    self:Check()
    return f
end

-- Looks at the pasted text and says what restoring it would do.
function Backup:Check()
    local f = self.window
    if not f then return end
    local text = strtrim(f.box:GetText() or "")
    if text ~= self.checked then
        self.checked = text
        self.found, self.problem = nil, nil
        if text ~= "" then self.found, self.problem = self:Read(text) end
    end
    f.go:SetShown(self.found ~= nil)
    f.settings:SetShown(self.found ~= nil)
    f.all:Hide()
    if self.problem then f.info:SetText(W.Color(W.T(self.problem), "ff5555")) return end
    if not self.found then f.info:SetText("") return end
    local lines = { string.format(W.T("Backup from %s, version %s"), W.Color(date("%Y-%m-%d %H:%M", self.found.t), "ffd100"), tostring(self.found.version or "?")) }
    local plan, newer = self:Plan(self.found), false
    for i, row in ipairs(plan) do
        if row.state == "now" then newer = true end
        if i <= 6 then
            local s = STATES[row.state]
            local what, hex = W.T(s[1]), s[2]
            if row.state == "now" and f.all:GetChecked() then what, hex = W.T("You have newer data now: will be REPLACED"), "ff5555" end
            table.insert(lines, W.Color(NameOf(row.key), "ffffff") .. "  " .. W.Color(what, hex)
                .. W.Color(string.format("  (%s: %s / %s)", W.T("Kills"), W.Num(row.kills), W.Num(row.killsNow)), "888888"))
        end
    end
    if #plan > 6 then table.insert(lines, W.Color(string.format(W.T("and %d more"), #plan - 6), "888888")) end
    f.all:SetShown(newer)
    f.info:SetText(table.concat(lines, "\n"))
end
