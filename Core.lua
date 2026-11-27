-- Treasury: a cleaner loot browser for WoW Forever
local ADDON, T = ...
_G.Treasury = T

local C_Item = C_Item or {}
T.GetItemInfo = C_Item.GetItemInfo or GetItemInfo
T.GetItemInfoInstant = C_Item.GetItemInfoInstant or GetItemInfoInstant
T.GetItemIcon = C_Item.GetItemIconByID or GetItemIcon

---------------------------------------------------------------------------
-- Class / slot helpers
---------------------------------------------------------------------------
T.CLASS_BITS = { WARRIOR=1, PALADIN=2, HUNTER=4, ROGUE=8, PRIEST=16, SHAMAN=64, MAGE=128, WARLOCK=256, DRUID=1024 }
local ARMOR_TYPE = { WARRIOR=4, PALADIN=4, HUNTER=3, SHAMAN=3, ROGUE=2, DRUID=2, PRIEST=1, MAGE=1, WARLOCK=1 }
-- weapon subclasses each class can use
local W = { AXE1=0, AXE2=1, BOW=2, GUN=3, MACE1=4, MACE2=5, POLE=6, SWORD1=7, SWORD2=8, STAFF=10, FIST=13, MISC=14, DAGGER=15, THROWN=16, XBOW=18, WAND=19, FISH=20 }
local function set(...) local t = {} for i = 1, select("#", ...) do t[select(i, ...)] = true end t[W.MISC] = true t[W.FISH] = true return t end
local WEAPONS = {
	WARRIOR = set(W.AXE1,W.AXE2,W.BOW,W.GUN,W.MACE1,W.MACE2,W.POLE,W.SWORD1,W.SWORD2,W.STAFF,W.FIST,W.DAGGER,W.THROWN,W.XBOW),
	PALADIN = set(W.AXE1,W.AXE2,W.MACE1,W.MACE2,W.POLE,W.SWORD1,W.SWORD2),
	HUNTER  = set(W.AXE1,W.AXE2,W.BOW,W.GUN,W.POLE,W.SWORD1,W.SWORD2,W.STAFF,W.FIST,W.DAGGER,W.THROWN,W.XBOW),
	ROGUE   = set(W.BOW,W.GUN,W.MACE1,W.SWORD1,W.FIST,W.DAGGER,W.THROWN,W.XBOW),
	PRIEST  = set(W.MACE1,W.STAFF,W.DAGGER,W.WAND),
	SHAMAN  = set(W.AXE1,W.AXE2,W.MACE1,W.MACE2,W.STAFF,W.FIST,W.DAGGER),
	MAGE    = set(W.SWORD1,W.STAFF,W.DAGGER,W.WAND),
	WARLOCK = set(W.SWORD1,W.STAFF,W.DAGGER,W.WAND),
	DRUID   = set(W.MACE1,W.MACE2,W.POLE,W.STAFF,W.FIST,W.DAGGER),
}
local SHIELD = { WARRIOR=true, PALADIN=true, SHAMAN=true }
local RELIC = { [7]="PALADIN", [8]="DRUID", [9]="SHAMAN" }

-- true / false / nil (nil = unknown yet, item not cached)
function T:UsableByClass(itemID, class)
	local _, _, _, equipLoc, _, classID, subID = T.GetItemInfoInstant(itemID)
	if not classID then return nil end
	if not equipLoc or equipLoc == "" then return true end
	if classID == 4 then -- armor
		if equipLoc == "INVTYPE_CLOAK" then return true end
		if subID == 6 then return SHIELD[class] or false end
		if RELIC[subID] then return RELIC[subID] == class end
		if subID >= 1 and subID <= 4 then return subID == ARMOR_TYPE[class] end
		return true
	elseif classID == 2 then
		return (WEAPONS[class] and WEAPONS[class][subID]) and true or false
	end
	return true
end

T.SLOTS = {
	{ "Any slot" },
	{ "Head", INVTYPE_HEAD=1 }, { "Neck", INVTYPE_NECK=1 }, { "Shoulder", INVTYPE_SHOULDER=1 },
	{ "Back", INVTYPE_CLOAK=1 }, { "Chest", INVTYPE_CHEST=1, INVTYPE_ROBE=1 }, { "Wrist", INVTYPE_WRIST=1 },
	{ "Hands", INVTYPE_HAND=1 }, { "Waist", INVTYPE_WAIST=1 }, { "Legs", INVTYPE_LEGS=1 }, { "Feet", INVTYPE_FEET=1 },
	{ "Finger", INVTYPE_FINGER=1 }, { "Trinket", INVTYPE_TRINKET=1 },
	{ "One-Hand", INVTYPE_WEAPON=1, INVTYPE_WEAPONMAINHAND=1 }, { "Two-Hand", INVTYPE_2HWEAPON=1 },
	{ "Off Hand", INVTYPE_SHIELD=1, INVTYPE_HOLDABLE=1, INVTYPE_WEAPONOFFHAND=1 },
	{ "Ranged", INVTYPE_RANGED=1, INVTYPE_RANGEDRIGHT=1, INVTYPE_THROWN=1, INVTYPE_RELIC=1 },
}
function T:MatchSlot(itemID, slotIdx)
	if not slotIdx or slotIdx <= 1 then return true end
	local _, _, _, equipLoc = T.GetItemInfoInstant(itemID)
	if not equipLoc then return nil end
	return T.SLOTS[slotIdx][equipLoc] == 1
end

---------------------------------------------------------------------------
-- Names / item cache
---------------------------------------------------------------------------
function T:ItemName(id)
	local name = T.GetItemInfo(id)
	if name then TreasuryCache[id] = name return name end
	return TreasuryCache[id] or (T.SeedNames and T.SeedNames[id])
end

function T:FactionName(fid)
	if C_Reputation and C_Reputation.GetFactionDataByID then
		local d = C_Reputation.GetFactionDataByID(fid)
		if d and d.name then return d.name end
	end
	if GetFactionInfoByID then
		local n = GetFactionInfoByID(fid)
		if n then return n end
	end
end

function T:InstName(inst)
	if inst.fid then
		local n = T:FactionName(inst.fid)
		if n then return n end
	end
	return inst.n
end


---------------------------------------------------------------------------
-- Index: every item -> sources (for tooltip + search)
---------------------------------------------------------------------------
local function addSource(id, text)
	local s = T.Sources[id]
	if not s then s = {} T.Sources[id] = s end
	for i = 1, #s do if s[i] == text then return end end
	if #s < 4 then s[#s + 1] = text end
end

function T:BuildIndex()
	T.Sources = {}
	T.AllIDs = {}
	local seen = {}
	local function addID(id) if id and not seen[id] then seen[id] = true T.AllIDs[#T.AllIDs + 1] = id end end
	for _, cat in ipairs(T.Cats) do
		for _, g in ipairs(cat.g) do
			for _, inst in ipairs(g.l) do
				for _, boss in ipairs(inst.b) do
					for _, tab in ipairs(boss.t) do
						for _, e in ipairs(tab.e) do
							local id = e.i
							if e.c then local cr = T.Craft[e.c] id = cr and cr.i end
							if id then
								addID(id)
								if not boss.x then
									local txt
									if cat.k == "dungeons" then txt = boss.n .. " - " .. inst.n
									elseif cat.k == "crafting" then txt = inst.n .. " (" .. boss.n .. ")"
									else txt = inst.n .. " - " .. boss.n end
									addSource(id, txt)
								end
							end
							if e.s and T.Sets[e.s] then
								for _, sid in ipairs(T.Sets[e.s].i) do addID(sid) if not boss.x then addSource(sid, inst.n .. " - " .. boss.n) end end
							end
						end
					end
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Tooltip: "Drops from"
---------------------------------------------------------------------------
local function AddSourceLines(tt, id)
	if not id or not TreasuryDB.tooltip then return end
	local s = T.Sources and T.Sources[id]
	if not s then return end
	tt:AddLine(" ")
	for i = 1, #s do
		tt:AddDoubleLine(i == 1 and "|cffe8c15aTreasury|r" or " ", "|cffcfcfcf" .. s[i] .. "|r")
	end
	if TreasuryDB.wish[id] then tt:AddLine("|cffffd100\226\152\133 On your wishlist|r") end
	tt:Show()
end

local function HookTooltips()
	if TooltipDataProcessor and Enum and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
			if tt == GameTooltip or tt == ItemRefTooltip or tt == T.Tip then AddSourceLines(tt, data and data.id) end
		end)
	else
		for _, tt in ipairs({ GameTooltip, ItemRefTooltip }) do
			tt:HookScript("OnTooltipSetItem", function(self)
				local _, link = self:GetItem()
				local id = link and tonumber(link:match("item:(%d+)"))
				AddSourceLines(self, id)
			end)
		end
	end
end

---------------------------------------------------------------------------
-- Name warm-up so global search knows every item
---------------------------------------------------------------------------
local warmIdx = 1
local function WarmStep()
	local done = 0
	while warmIdx <= #T.AllIDs and done < 25 do
		local id = T.AllIDs[warmIdx]
		if not TreasuryCache[id] then
			local n = T.GetItemInfo(id)
			if n then TreasuryCache[id] = n end
			done = done + 1
		end
		warmIdx = warmIdx + 1
	end
	if warmIdx <= #T.AllIDs then C_Timer.After(0.25, WarmStep) end
end

---------------------------------------------------------------------------
-- Minimap button (no libraries)
---------------------------------------------------------------------------
local function UpdateMinimapPos(btn)
	local a = math.rad(TreasuryDB.minimapAngle or 210)
	btn:ClearAllPoints()
	local r = (Minimap:GetWidth() / 2) + 10 -- sit on the ring like other minimap buttons
	btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function CreateMinimapButton()
	local b = CreateFrame("Button", "TreasuryMinimapButton", Minimap)
	b:SetSize(31, 31)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(8)
	b:RegisterForClicks("AnyUp")
	b:RegisterForDrag("LeftButton")
	b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	bg:SetSize(24, 24) bg:SetPoint("TOPLEFT", 4, -4)
	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetTexture("Interface\\Icons\\INV_Box_02")
	icon:SetSize(17, 17) icon:SetPoint("TOPLEFT", 7, -6)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	-- round the icon; wrapped so a client without mask support can't break the button
	pcall(function()
		if b.CreateMaskTexture then
			local mask = b:CreateMaskTexture()
			mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mask:SetAllPoints(icon)
			icon:AddMaskTexture(mask)
		end
	end)
	local border = b:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetSize(53, 53) border:SetPoint("TOPLEFT")
	b:SetScript("OnClick", function() T:Toggle() end)
	b:SetScript("OnDragStart", function(self)
		self:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local s = Minimap:GetEffectiveScale()
			local cx, cy = GetCursorPosition()
			TreasuryDB.minimapAngle = math.deg(math.atan2(cy / s - my, cx / s - mx))
			UpdateMinimapPos(self)
		end)
	end)
	b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("Treasury")
		GameTooltip:AddLine("|cffcfcfcfClick to open the loot browser.\nDrag to move this button.|r")
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	UpdateMinimapPos(b)
	C_Timer.After(1, function() UpdateMinimapPos(b) end)
	b:Show()
	if TreasuryDB.hideMinimap then b:Hide() end
	T.MinimapButton = b
end

-- Hide AtlasLoot's own minimap button while Treasury is in use
local function HideAtlasLoot()
	local LDBI = LibStub and LibStub("LibDBIcon-1.0", true)
	if LDBI and LDBI.objects then
		for name in pairs(LDBI.objects) do
			if name:find("AtlasLoot") then LDBI:Hide(name) end
		end
	end
	for _, n in ipairs({ "AtlasLootMinimapButton", "LibDBIcon10_AtlasLootClassic", "LibDBIcon10_AtlasLoot" }) do
		if _G[n] then _G[n]:Hide() end
	end
end

---------------------------------------------------------------------------
-- Init
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("GET_ITEM_INFO_RECEIVED")
f:SetScript("OnEvent", function(_, event, arg1, arg2)
	if event == "ADDON_LOADED" and arg1 == ADDON then
		TreasuryDB = TreasuryDB or {}
		TreasuryDB.wish = TreasuryDB.wish or {}
		if TreasuryDB.tooltip == nil then TreasuryDB.tooltip = true end
		TreasuryCache = TreasuryCache or {}
	elseif event == "PLAYER_LOGIN" then
		T.playerClass = select(2, UnitClass("player"))
		T.playerFaction = UnitFactionGroup("player")
		T:BuildIndex()
		HookTooltips()
		CreateMinimapButton()
		HideAtlasLoot()
		C_Timer.After(3, HideAtlasLoot)
		C_Timer.After(10, WarmStep)
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		if arg1 and arg2 ~= false then
			local n = T.GetItemInfo(arg1)
			if n then TreasuryCache[arg1] = n end
		end
		if T.frame and T.frame:IsShown() then T:QueueRefresh() end
	end
end)

SLASH_TREASURY1 = "/treasury"
SlashCmdList.TREASURY = function(msg)
	msg = (msg or ""):lower()
	if msg == "minimap" then
		TreasuryDB.hideMinimap = not TreasuryDB.hideMinimap
		if T.MinimapButton then T.MinimapButton:SetShown(not TreasuryDB.hideMinimap) end
	elseif msg == "tooltip" then
		TreasuryDB.tooltip = not TreasuryDB.tooltip
		print("|cffe8c15aTreasury|r tooltip sources " .. (TreasuryDB.tooltip and "on" or "off"))
	else
		T:Toggle()
	end
end
