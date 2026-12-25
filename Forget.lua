local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local Forget = FS.Forget
local W = FS.W

---------------------------------------------------------------------------
-- Forget a character
-- Your own (a deleted alt, say): its stats and history are deleted here, it is no longer sent to
-- anyone, and the addons of guildmates and friends are asked to drop it too.
-- Another player: removed and kept hidden, so the next sync doesn't bring them back.
--   global.forgotten = { [name] = time }   your own characters
--   global.hidden    = { [name] = time }   other players
---------------------------------------------------------------------------

local TELL_DAYS, TELL_MAX = 60, 20 -- how long, and about how many characters, others are told
local ONLINE = 600                 -- someone heard from this recently is not dropped on another's word

local function G() return FS.db.global end

function Forget:CanForget(rec)
    return type(rec) == "table" and not rec.isAccount and rec.fullName ~= nil and rec.fullName ~= FS:GetPlayerKey()
end

local function DropTraces(name)
    local g = G()
    g.characters[name] = nil
    for i = #g.events, 1, -1 do if g.events[i].who == name then table.remove(g.events, i) end end
    local pins = FS.db.profile.pins or {}
    for i = #pins, 1, -1 do if pins[i] == name then table.remove(pins, i) end end
    if FS.db.char.rival == name then FS.db.char.rival = nil end
    if FS.AltMap and FS.AltMap.SetPeer then FS.AltMap:SetPeer(name, nil) end
    FS:Touch()
end

local function Plain(realm) return (tostring(realm or ""):gsub("[%s%-']", "")):lower() end

-- The saved-data entry ("Name - Realm") of one of your characters. nil when it isn't certain.
function Forget:SavedKey(name)
    local short, realm = FS.ShortName(name), tostring(name):match("%-([^%-]*)$")
    local current, found = FS.db.keys and FS.db.keys.char, nil
    for key in pairs(FS.db.sv.char or {}) do
        local n, r = key:match("^(.-) %- (.*)$")
        -- Forever hides realm names, so there the name decides.
        if n == short and key ~= current and (FS.IS_FOREVER or Plain(r) == Plain(realm)) then
            if found then return nil end
            found = key
        end
    end
    return found
end

function Forget:Do(rec)
    if not self:CanForget(rec) then return false end
    local name, g = rec.fullName, G()
    if rec.isMock then
        DropTraces(name)
    elseif rec.isMyChar then
        local key = self:SavedKey(name)
        if key then
            FS.db.sv.char[key] = nil
            if FS.db.sv.profileKeys then FS.db.sv.profileKeys[key] = nil end
        end
        g.forgotten[name] = time()
        DropTraces(name)
    else
        g.hidden[name] = time()
        DropTraces(name)
    end
    FS:QueueUIRefresh()
    return true
end

function Forget:Unhide(name)
    G().hidden[name] = nil
    if FS.Comm.seen then FS.Comm.seen[name] = nil end -- so their very next update counts
end

function Forget:HiddenList()
    local out = {}
    for name in pairs(G().hidden) do out[#out + 1] = name end
    table.sort(out)
    return out
end

-- Should an update about this character be ignored?
function Forget:Ignores(name, stamp)
    local g = G()
    if g.hidden[name] then return true end
    local t = tonumber(g.forgotten[name])
    return t ~= nil and (tonumber(stamp) or 0) <= t -- an old copy of your forgotten alt, passed on by someone
end

-- The forgotten characters to tell others about: { { name, time }, ... } or nil.
function Forget:Payload()
    if FS.db.profile.shareAlts == false then return nil end -- then others aren't told about your alts at all
    local g, out = G(), {}
    for name, t in pairs(g.forgotten) do
        t = tonumber(t) or 0
        if time() - t > TELL_DAYS * 86400 then
            g.forgotten[name] = nil
        elseif not g.characters[name] then -- (it can be back after restoring a backup)
            out[#out + 1] = { name, t }
        end
    end
    table.sort(out, function(a, b) return a[2] > b[2] end)
    for i = #out, TELL_MAX + 1, -1 do out[i] = nil end
    return out[1] and out or nil
end

-- Someone forgot characters of their own. Only believed for characters we know as theirs, and
-- never for one that has been heard from since, or that is online itself right now.
function Forget:Ingest(list, sender, owner)
    if type(list) ~= "table" or type(owner) ~= "string" or owner == "" or owner == "Unknown" then return 0 end
    local chars, removed = G().characters, 0
    for i = 1, math.min(#list, TELL_MAX) do
        local e = list[i]
        local name, t = type(e) == "table" and e[1], type(e) == "table" and tonumber(e[2])
        local rec = type(name) == "string" and #name <= 80 and chars[name]
        if rec and t and name ~= sender and not rec.isMyChar and not rec.isMock and rec.owner == owner then
            local last = tonumber(rec.lastUpdate) or 0
            if last <= t and t <= time() + 60 and (rec.isAlt or time() - last > ONLINE) then
                DropTraces(name)
                removed = removed + 1
            end
        end
    end
    if removed > 0 then FS:QueueUIRefresh() end
    return removed
end

-- Playing a forgotten character again: it simply starts over.
function Forget:Login()
    G().forgotten[FS:GetPlayerKey()] = nil
end

---------------------------------------------------------------------------
-- "Are you sure?"
---------------------------------------------------------------------------

function Forget:Ask(rec, onDone)
    if not self:CanForget(rec) then return end
    local f = self.frame
    if not f then
        f = W.Box(UIParent, "panel")
        self.frame = f
        f:SetSize(430, 170)
        f:SetPoint("CENTER", 0, 60)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:EnableMouse(true)
        f.title = W.Text(f, "GameFontNormalLarge", "CENTER")
        f.title:SetPoint("TOPLEFT", 16, -16)
        f.title:SetPoint("TOPRIGHT", -16, -16)
        f.text = W.Text(f, "GameFontHighlight", "CENTER")
        f.text:SetPoint("TOPLEFT", 20, -46)
        f.text:SetPoint("TOPRIGHT", -20, -46)
        f.text:SetWordWrap(true)
        f.text:SetSpacing(3)
        f.yes = W.Button(f, "Forget Character", 150, 24, function()
            local target, done = f.rec, f.onDone
            f:Hide()
            if target and self:Do(target) then
                FS:Print(string.format(W.T("%s is forgotten."), FS.ShortName(target.fullName)))
                if done then done() end
            end
        end)
        f.yes:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -6, 14)
        f.no = W.Button(f, "Cancel", 150, 24, function() f:Hide() end)
        f.no:SetPoint("BOTTOMLEFT", f, "BOTTOM", 6, 14)
    end
    f.rec, f.onDone = rec, onDone
    f.title:SetText(string.format(W.T("Forget %s?"), W.CharName(rec)))
    f.text:SetText(rec.isMyChar and not rec.isMock
        and W.T("All its stats and history are deleted here, and guildmates and friends are asked to remove it too. This can't be undone, so make a backup first if you're unsure.")
        or W.T("This player is removed and stays hidden. You can show them again under Options > Database Tools."))
    f:Show()
end

---------------------------------------------------------------------------
-- Backup reminder: one line in your own chat, 30 days after your last backup, at most once a week.
---------------------------------------------------------------------------

local REMIND_DAYS, REMIND_AGAIN = 30, 7

function FS.Backup:Remind()
    local g, now = G(), time()
    if FS.db.profile.backupReminder == false then return false end
    if not g.backupSince then g.backupSince = now end -- never made one: count from now
    local last = tonumber(g.lastBackup)
    local days = math.floor((now - (last or tonumber(g.backupSince) or now)) / 86400)
    if days < REMIND_DAYS or now - (tonumber(g.backupAsked) or 0) < REMIND_AGAIN * 86400 then return false end
    g.backupAsked = now
    FS:Print((last and string.format(W.T("Your last backup is %d days old."), days) or W.T("You haven't made a backup yet."))
        .. " " .. W.T("Type /fsync backup to make one. You can turn this reminder off under Options > Database Tools."))
    return true
end
