local addonName, addonTable = ...
local FS = addonTable.FellowshipSync
local Q = FS.Questie
local W = FS.W

---------------------------------------------------------------------------
-- Questie (optional)
-- With Questie installed, the Bestiary shows each enemy's level, rank and zone, and what
-- quest items it drops. Our own data only knows enemies by name, so they are looked up by name.
-- Creature data comes from QuestieDB's public interface; drop chances from Questie itself,
-- which only has them for items used in quests. Everything here is optional and guarded:
-- without Questie, or if a future version changes, the lists simply look as they always did.
---------------------------------------------------------------------------

local CONTRACT = 6            -- the QuestieDB interface version this was written for
local MAX_ZONES, MAX_DROPS = 3, 6
local RANKS = { [1] = "Elite", [2] = "Rare elite", [3] = "Boss", [4] = "Rare" }
Q.RANKS = RANKS

function Q:Lib()
    if self.lib ~= nil then return self.lib or nil end
    if type(GetLibQuestieDB) ~= "function" then return nil end
    local ok, lib = pcall(GetLibQuestieDB, CONTRACT, addonName)
    local npc = ok and type(lib) == "table" and lib.Npc
    self.lib = (type(npc) == "table" and type(npc.IdsByName) == "function" and lib) or false
    return self.lib or nil
end

function Q:Available() return self:Lib() ~= nil end

-- QuestieDB needs a list of every creature name before it can look one up. It is built in small
-- pieces, and only once you open a page that uses it, so the game never stutters.
function Q:Ready()
    if self.ready then return true end
    local lib = self:Lib()
    if not lib or self.building then return false end
    if type(lib.Npc.BuildNameIndexAsync) ~= "function" then self.ready = true return true end
    self.building = coroutine.create(function() lib.Npc.BuildNameIndexAsync(400) end)
    self:Step()
    return self.ready == true
end

function Q:Step()
    local co = self.building
    if not co then return end
    local ok = coroutine.resume(co)
    if not ok then
        self.building, self.lib = nil, false -- something changed in Questie: do without it
    elseif coroutine.status(co) == "dead" then
        self.building, self.ready = nil, true
        FS:QueueUIRefresh()
    else
        FS:ScheduleTimer(function() Q:Step() end, 0.02)
    end
end

local function Read(entity, field, id)
    local fn = entity and entity[field]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, id)
    if ok then return v end
end

function Q:ZoneName(areaId)
    areaId = tonumber(areaId)
    if not areaId or areaId <= 0 or not (C_Map and C_Map.GetAreaInfo) then return nil end
    local ok, name = pcall(C_Map.GetAreaInfo, areaId)
    if ok and type(name) == "string" and name ~= "" and not FS.IsSecret(name) then return name end
end

-- What Questie knows about an enemy: { ids, minLevel, maxLevel, rank, zone } or nil.
-- Several creatures can share a name; levels then cover them all.
function Q:Enemy(name)
    if type(name) ~= "string" or name == "" or not self:Ready() then return nil end
    self.enemies = self.enemies or {}
    local known = self.enemies[name]
    if known ~= nil then return known or nil end
    local npc = self:Lib().Npc
    local ok, ids = pcall(npc.IdsByName, name)
    if not ok or type(ids) ~= "table" or not ids[1] then self.enemies[name] = false return nil end
    local info, zones = { ids = {}, name = name }, {}
    for i, id in ipairs(ids) do
        if i > 20 then break end
        info.ids[i] = id
        -- (levels like 9999 are placeholders in the data)
        local lo, hi = tonumber(Read(npc, "minLevel", id)) or 0, tonumber(Read(npc, "maxLevel", id)) or 0
        if lo > 0 and lo < 200 then info.minLevel = math.min(info.minLevel or lo, lo) end
        if hi > 0 and hi < 200 then info.maxLevel = math.max(info.maxLevel or hi, hi) end
        local rank = tonumber(Read(npc, "rank", id)) or 0
        if RANKS[rank] and not info.rank then info.rank = rank end
        local zone = tonumber(Read(npc, "zoneID", id)) or 0
        if zone > 0 then zones[zone] = (zones[zone] or 0) + 1 end
    end
    local best = 0
    for zone, n in pairs(zones) do
        if n > best or (n == best and zone < (info.zoneID or math.huge)) then best, info.zoneID = n, zone end
    end
    info.zone = self:ZoneName(info.zoneID)
    self.enemies[name] = info
    return info
end

function Q:LevelText(info)
    if not info or not info.minLevel then return "" end
    local hi = info.maxLevel or info.minLevel
    return hi > info.minLevel and (info.minLevel .. "-" .. hi) or tostring(info.minLevel)
end

function Q:RankText(info) return info and info.rank and W.T(RANKS[info.rank]) or "" end

-- The zones an enemy lives in, the busiest first.
function Q:Zones(info)
    if info.zones then return info.zones end
    local npc, count, order, out = self:Lib().Npc, {}, {}, {}
    for _, id in ipairs(info.ids) do
        local spawns = Read(npc, "spawns", id)
        if type(spawns) == "table" then
            for area, points in pairs(spawns) do
                if not count[area] then count[area] = 0; order[#order + 1] = area end
                count[area] = count[area] + (type(points) == "table" and #points or 1)
            end
        end
    end
    table.sort(order, function(a, b)
        if count[a] ~= count[b] then return count[a] > count[b] end
        return a < b
    end)
    local seen = {}
    for _, area in ipairs(order) do
        local name = self:ZoneName(area)
        if name and not seen[name] and #out < MAX_ZONES then seen[name] = true; out[#out + 1] = name end
    end
    if #out == 0 and info.zone then out[1] = info.zone end
    info.zones = out
    return out
end

-- Quest items this enemy drops and how often: { { name, rate } }, best chance first.
function Q:Drops(info)
    if info.drops then return info.drops end
    local lib, loader = self:Lib(), QuestieLoader
    if type(loader) ~= "table" or type(loader.ImportModule) ~= "function" then return {} end
    local ok, db = pcall(loader.ImportModule, loader, "DropDB")
    if not ok or type(db) ~= "table" or type(db.GetItemDroprate) ~= "function" then return {} end
    if type(rawget(db, "tableWowhead")) ~= "table" then return {} end -- Questie is still starting: ask again later
    local rates = {}
    for _, source in ipairs({ "tableWowhead", "tablePserver", "tableCorrections" }) do
        local t = rawget(db, source)
        if type(t) == "table" then
            for item, npcs in pairs(t) do
                if type(npcs) == "table" then
                    for _, id in ipairs(info.ids) do
                        if npcs[id] then
                            local fine, r = pcall(db.GetItemDroprate, item, id)
                            local rate = fine and type(r) == "table" and tonumber(r[1])
                            if rate and rate > 0 then rates[item] = math.max(rates[item] or 0, rate) end
                        end
                    end
                end
            end
        end
    end
    local out = {}
    for item, rate in pairs(rates) do
        local name = Read(lib.Item, "name", item)
        if type(name) == "string" and name ~= "" then out[#out + 1] = { name = name, rate = math.min(100, rate) } end
    end
    table.sort(out, function(a, b)
        if a.rate ~= b.rate then return a.rate > b.rate end
        return a.name < b.name
    end)
    info.drops = out
    return out
end

function Q.RateText(rate)
    if rate >= 10 then return string.format("%d%%", math.floor(rate + 0.5)) end
    if rate >= 0.1 then return string.format("%.1f%%", rate) end
    return "<0.1%"
end

-- Adds what Questie knows to the open tooltip. Returns true if there was anything.
function Q:AddTooltip(name)
    local info = self:Enemy(name)
    if not info then return false end
    local level, rank = self:LevelText(info), self:RankText(info)
    if level ~= "" or rank ~= "" then
        GameTooltip:AddLine((level ~= "" and (W.T("Level") .. " " .. level .. "  ") or "") .. rank, 1, 1, 1)
    end
    local zones = self:Zones(info)
    if #zones > 0 then GameTooltip:AddDoubleLine(W.T("Found in"), table.concat(zones, ", "), 0.7, 0.7, 0.7, 1, 1, 1) end
    local drops = self:Drops(info)
    if #drops > 0 then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(W.T("Drops used in quests"), 1, 0.82, 0)
        for i = 1, math.min(MAX_DROPS, #drops) do
            GameTooltip:AddDoubleLine(drops[i].name, Q.RateText(drops[i].rate), 1, 1, 1, 0.12, 1, 0)
        end
        if #drops > MAX_DROPS then GameTooltip:AddLine(string.format(W.T("and %d more"), #drops - MAX_DROPS), 0.6, 0.6, 0.6) end
    end
    GameTooltip:AddLine(W.T("From Questie"), 0.5, 0.5, 0.5)
    return true
end
