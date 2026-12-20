-- Test stand-in for LibDBIcon-1.0 (the real library is fetched by the packager at release).
local lib = LibStub:NewLibrary("LibDBIcon-1.0", 99)
if not lib then return end
lib.objects, lib.db = {}, {}
function lib:Register(name, obj, db)
    local b = CreateFrame("Button", "LibDBIcon10_" .. name, Minimap)
    b.dataObject, b.db = obj, db
    b:SetScript("OnClick", function(self, button) if obj.OnClick then obj.OnClick(self, button) end end)
    b:SetScript("OnEnter", function(self) if obj.OnTooltipShow then GameTooltip:SetOwner(self, "ANCHOR_NONE"); obj.OnTooltipShow(GameTooltip); GameTooltip:Show() end end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.objects[name] = b
    if db and db.hide then b:Hide() else b:Show() end
end
function lib:IsRegistered(name) return self.objects[name] ~= nil end
function lib:Show(name) local b = self.objects[name]; if b then b:Show() end end
function lib:Hide(name) local b = self.objects[name]; if b then b:Hide() end end
function lib:Refresh(name, db) local b = self.objects[name]; if b and db then if db.hide then b:Hide() else b:Show() end end end
function lib:GetMinimapButton(name) return self.objects[name] end
function lib:Lock() end
function lib:Unlock() end
