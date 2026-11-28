-- Treasury UI: sidebar + item card grid
local ADDON, T = ...

local W, H = 900, 560
local SIDE_W = 240
local CARD_H = 42
local FONT = "GameFontHighlight"

local GOLD = { 0.91, 0.76, 0.35 }
local BG = { 0.055, 0.055, 0.07, 0.96 }
local PANEL = { 0.085, 0.085, 0.105, 1 }
local LINE = { 0.2, 0.2, 0.24, 1 }

local S = { cat = 1, inst = nil, boss = 1, diff = nil, search = "", myClass = false, slot = 1, view = "browse" }
T.state = S

local CAT_ICONS = {
	dungeons = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
	crafting = "Interface\\Icons\\Trade_BlackSmithing",
	factions = "Interface\\Icons\\INV_Misc_Note_06",
	pvp = "Interface\\Icons\\INV_BannerPVP_02",
	collections = "Interface\\Icons\\INV_Chest_Chain_05",
	wish = "Interface\\Icons\\INV_Misc_Gem_Pearl_04",
}
local GROUP_ORDER = { ["Dungeons"]=1, ["Forever Dungeons"]=2, ["20 Raids"]=3, ["40 Raids"]=4, ["Forever Raids"]=5 }

---------------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------------
local function Skin(f, c, border)
	if not f.SetBackdrop then Mixin(f, BackdropTemplateMixin) end
	f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = border and "Interface\\Buttons\\WHITE8x8" or nil, edgeSize = 1 })
	f:SetBackdropColor(c[1], c[2], c[3], c[4] or 1)
	if border then f:SetBackdropBorderColor(LINE[1], LINE[2], LINE[3], 1) end
end

local function Text(parent, template, size)
	local fs = parent:CreateFontString(nil, "OVERLAY", template or FONT)
	if size then local p, _, fl = fs:GetFont() fs:SetFont(p, size, fl) end
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(false)
	return fs
end

local function QualityHex(q)
	if q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] then
		local c = ITEM_QUALITY_COLORS[q]
		return c.hex or string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
	end
	return "|cffffffff"
end

local function FlatButton(parent, w, h, label)
	local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
	b:SetSize(w, h)
	Skin(b, PANEL, true)
	b.text = Text(b, "GameFontHighlightSmall")
	b.text:SetPoint("CENTER")
	b.text:SetJustifyH("CENTER")
	b.text:SetText(label or "")
	b:SetScript("OnEnter", function(self) if not self.active then self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.7) end end)
	b:SetScript("OnLeave", function(self) if not self.active then self:SetBackdropBorderColor(LINE[1], LINE[2], LINE[3], 1) end end)
	function b:SetActive(on)
		self.active = on
		if on then
			self:SetBackdropColor(GOLD[1] * 0.25, GOLD[2] * 0.25, GOLD[3] * 0.2, 1)
			self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
			self.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
		else
			self:SetBackdropColor(PANEL[1], PANEL[2], PANEL[3], 1)
			self:SetBackdropBorderColor(LINE[1], LINE[2], LINE[3], 1)
			self.text:SetTextColor(0.85, 0.85, 0.85)
		end
	end
	b:SetActive(false)
	return b
end

local function MakeScroll(parent)
	local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
	local child = CreateFrame("Frame", nil, sf)
	child:SetSize(10, 10)
	sf:SetScrollChild(child)
	local bar = sf.ScrollBar or _G[(sf:GetName() or "") .. "ScrollBar"]
	if bar then bar:SetAlpha(0.6) end
	sf.child = child
	return sf
end

local function ItemLink(id)
	local _, link = T.GetItemInfo(id)
	return link
end

---------------------------------------------------------------------------
-- entry building
---------------------------------------------------------------------------
local function CurrentInst()
	local cat = T.Cats[S.cat]
	return cat and S.inst
end

local function PickTab(boss)
	if not boss then return end
	if S.diff then
		for _, t in ipairs(boss.t) do if t.d == S.diff then return t end end
	end
	for _, t in ipairs(boss.t) do if t.d == T.playerFaction then return t end end
	return boss.t[1]
end

local function PassFilters(id, setID)
	if setID then
		if S.myClass then
			local st = T.Sets[setID]
			if st and st.c and st.c ~= 0 and bit.band(st.c, T.CLASS_BITS[T.playerClass] or 0) == 0 then return false end
		end
		return S.slot <= 1
	end
	if not id then return true end
	if S.myClass and T:UsableByClass(id, T.playerClass) == false then return false end
	if T:MatchSlot(id, S.slot) == false then return false end
	return true
end

local function BuildEntries()
	local out = {}
	local function push(e) out[#out + 1] = e end

	if S.view == "search" then
		local q = S.search:lower()
		local n = 0
		for _, id in ipairs(T.AllIDs) do
			local name = T:ItemName(id)
			if name and name:lower():find(q, 1, true) and PassFilters(id) then
				push({ i = id, src = true })
				n = n + 1
				if n >= 200 then break end
			end
		end
		return out, n
	elseif S.view == "wish" then
		local ids = {}
		for id in pairs(TreasuryDB.wish) do ids[#ids + 1] = id end
		table.sort(ids, function(a, b) return (T:ItemName(a) or "") < (T:ItemName(b) or "") end)
		for _, id in ipairs(ids) do if PassFilters(id) then push({ i = id, src = true }) end end
		return out, #out
	elseif S.view == "set" then
		local st = T.Sets[S.setID]
		if st then for _, id in ipairs(st.i) do if PassFilters(id) then push({ i = id }) end end end
		return out, #out
	end

	local inst = CurrentInst()
	if not inst then return out, 0 end
	local boss = inst.b[S.boss]
	local tab = PickTab(boss)
	if not tab then return out, 0 end
	for _, e in ipairs(tab.e) do
		if e.h then
			push({ h = e.h })
		elseif e.rep then
			local fname = T:FactionName(e.rep) or inst.n
			push({ h = fname .. " - " .. (_G["FACTION_STANDING_LABEL" .. e.st] or "") })
		elseif e.fa or e.fh then
			local id = (T.playerFaction == "Horde") and e.fh or e.fa
			if id and PassFilters(id) then push({ i = id }) end
		elseif e.s then
			if PassFilters(nil, e.s) then push({ s = e.s }) end
		elseif e.c then
			local cr = T.Craft[e.c]
			local id = cr and cr.i
			if PassFilters(id) then push({ c = e.c, i = id }) end
		elseif e.i then
			if (not e.side or e.side == T.playerFaction) and PassFilters(e.i) then
				push({ i = e.i, cost = e.cost, amt = e.amt })
			end
		end
	end
	-- drop empty headers
	local clean = {}
	for k, e in ipairs(out) do
		if e.h then
			local nxt = out[k + 1]
			if nxt and not nxt.h then clean[#clean + 1] = e end
		else
			clean[#clean + 1] = e
		end
	end
	local count = 0
	for _, e in ipairs(clean) do if not e.h then count = count + 1 end end
	return clean, count
end

---------------------------------------------------------------------------
-- frame
---------------------------------------------------------------------------
local frame, sideScroll, gridScroll, title, subtitle, countText, searchBox
local catButtons, diffButtons, sideRows, cards, headers = {}, {}, {}, {}, {}
local classBtn, slotBtn, backBtn, slotMenu, emptyText

local function SelectInst(inst)
	if S.inst == inst then
		S.inst = nil -- collapse
	else
		S.inst = inst
		S.boss = 1
		S.diff = nil
	end
	S.view = "browse"
	T:Refresh()
end

local function SideRow(i)
	local r = sideRows[i]
	if r then return r end
	r = CreateFrame("Button", nil, sideScroll.child)
	r:SetHeight(18)
	r.hl = r:CreateTexture(nil, "BACKGROUND")
	r.hl:SetAllPoints()
	r.hl:SetColorTexture(1, 1, 1, 0.06)
	r.hl:Hide()
	r.sel = r:CreateTexture(nil, "BACKGROUND")
	r.sel:SetPoint("TOPLEFT") r.sel:SetPoint("BOTTOMLEFT")
	r.sel:SetWidth(2)
	r.sel:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
	r.text = Text(r, "GameFontHighlightSmall")
	r.text:SetPoint("LEFT", 8, 0)
	r.text:SetPoint("RIGHT", -34, 0)
	r.extra = Text(r, "GameFontDisableSmall")
	r.extra:SetPoint("RIGHT", -4, 0)
	r.extra:SetJustifyH("RIGHT")
	r:SetScript("OnEnter", function(self)
		if self.kind ~= "group" then self.hl:Show() end
		if self.tag then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(self.text:GetText())
			GameTooltip:AddLine(self.tag == "rare" and "Rare spawn - not always there" or "Optional - summoned, event or skippable", 0.8, 0.8, 0.8)
			GameTooltip:Show()
		end
	end)
	r:SetScript("OnLeave", function(self) self.hl:Hide() GameTooltip:Hide() end)
	r:SetScript("OnClick", function(self)
		if self.kind == "inst" then SelectInst(self.data)
		elseif self.kind == "boss" then S.boss = self.data S.diff = nil S.view = "browse" T:Refresh() end
	end)
	sideRows[i] = r
	return r
end

local function RefreshSidebar()
	local cat = T.Cats[S.cat]
	local rows = {}
	if cat then
		local groups = {}
		for _, g in ipairs(cat.g) do groups[#groups + 1] = g end
		if cat.k == "dungeons" then
			table.sort(groups, function(a, b) return (GROUP_ORDER[a.n] or 9) < (GROUP_ORDER[b.n] or 9) end)
		end
		for _, g in ipairs(groups) do
			rows[#rows + 1] = { kind = "group", text = g.n:upper() }
			for _, inst in ipairs(g.l) do
				local lv = inst.lv and (inst.lv[2] .. "-" .. inst.lv[3]) or ""
				rows[#rows + 1] = { kind = "inst", data = inst, text = T:InstName(inst), extra = lv }
				if S.inst == inst then
					for bi, boss in ipairs(inst.b) do
						local tag = T.BossTags and T.BossTags[boss.n]
						local extra = boss.x and "list" or (tag == "rare" and "|cffc0c8d8rare|r") or (tag == "opt" and "|cff6fa8dcoptional|r") or ""
						rows[#rows + 1] = { kind = "boss", data = bi, text = boss.n, extra = extra, tag = tag }
					end
				end
			end
		end
	end
	local y = 0
	local width = SIDE_W - 30
	for i, d in ipairs(rows) do
		local r = SideRow(i)
		r.kind, r.data, r.tag = d.kind, d.data, d.tag
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 0, -y)
		r:SetWidth(width)
		r.text:SetText(d.text or "")
		r.extra:SetText(d.extra or "")
		r.sel:Hide()
		if d.kind == "group" then
			if i > 1 then y = y + 8 end
			r:ClearAllPoints() r:SetPoint("TOPLEFT", 0, -y)
			r.text:SetPoint("LEFT", 4, 0)
			r.text:SetTextColor(0.55, 0.55, 0.6)
			r:EnableMouse(false)
		elseif d.kind == "inst" then
			r.text:SetPoint("LEFT", 8, 0)
			local open = (S.inst == d.data)
			r.text:SetTextColor(open and GOLD[1] or 0.92, open and GOLD[2] or 0.92, open and GOLD[3] or 0.92)
			r:EnableMouse(true)
		else
			r.text:SetPoint("LEFT", 20, 0)
			local sel = (S.view == "browse" and S.boss == d.data)
			if sel then r.sel:Show() end
			r.text:SetTextColor(sel and 1 or 0.72, sel and 0.82 or 0.72, sel and 0.4 or 0.72)
			r:EnableMouse(true)
		end
		r:Show()
		y = y + 18
	end
	for i = #rows + 1, #sideRows do sideRows[i]:Hide() end
	sideScroll.child:SetSize(width, math.max(y, 1))
end

---------------------------------------------------------------------------
-- cards
---------------------------------------------------------------------------
local function ShowCardTooltip(self)
	local e = self.entry
	if not e then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if e.s then
		local st = T.Sets[e.s]
		GameTooltip:AddLine(QualityHex(st and st.q) .. (st and st.n ~= "" and st.n or ("Set " .. e.s)) .. "|r")
		if st then
			for _, id in ipairs(st.i) do
				local n = T:ItemName(id) or ("item:" .. id)
				GameTooltip:AddLine("|T" .. (T.GetItemIcon(id) or 134400) .. ":14|t " .. n, 0.85, 0.85, 0.85)
			end
		end
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Click to view the pieces", 0.5, 0.8, 1)
	elseif e.i then
		GameTooltip:SetHyperlink("item:" .. e.i)
		if e.c then
			local cr = T.Craft[e.c]
			if cr then
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine("Requires skill " .. cr.s, 1, 0.82, 0)
				for _, r in ipairs(cr.r) do
					GameTooltip:AddLine(r[2] .. " x " .. (T:ItemName(r[1]) or ("item:" .. r[1])), 0.85, 0.85, 0.85)
				end
			end
		end
		if e.cost then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("Cost: " .. (e.amt or "?") .. " x " .. (T:ItemName(e.cost) or ("item:" .. e.cost)), 1, 0.82, 0)
		end
		GameTooltip:AddLine("|cff808080Shift-click link  -  Ctrl-click preview  -  Right-click wishlist|r")
	elseif e.c then
		if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(e.c) else GameTooltip:AddLine("Spell " .. e.c) end
	end
	GameTooltip:Show()
end

local function CardClick(self, button)
	local e = self.entry
	if not e then return end
	if e.s and button == "LeftButton" and not IsModifiedClick() then
		S.prevView = S.view
		S.view = "set"
		S.setID = e.s
		T:Refresh()
		return
	end
	local id = e.i
	if not id then return end
	if button == "RightButton" then
		TreasuryDB.wish[id] = (not TreasuryDB.wish[id]) or nil
		T:Refresh()
		return
	end
	local link = ItemLink(id)
	if not link then return end
	if IsModifiedClick("CHATLINK") or IsShiftKeyDown() then
		if ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
	elseif IsModifiedClick("DRESSUP") or IsControlKeyDown() then
		DressUpItemLink(link)
	end
end

local function Card(i)
	local c = cards[i]
	if c then return c end
	c = CreateFrame("Button", nil, gridScroll.child, "BackdropTemplate")
	c:SetHeight(CARD_H)
	Skin(c, PANEL, true)
	c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	c.icon = c:CreateTexture(nil, "ARTWORK")
	c.icon:SetSize(32, 32)
	c.icon:SetPoint("LEFT", 5, 0)
	c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	c.name = Text(c, "GameFontHighlight")
	c.name:SetPoint("TOPLEFT", c.icon, "TOPRIGHT", 8, -2)
	c.name:SetPoint("RIGHT", -22, 0)
	c.sub = Text(c, "GameFontDisableSmall")
	c.sub:SetPoint("BOTTOMLEFT", c.icon, "BOTTOMRIGHT", 8, 2)
	c.sub:SetPoint("RIGHT", -22, 0)
	c.star = c:CreateTexture(nil, "OVERLAY")
	c.star:SetSize(14, 14)
	c.star:SetPoint("TOPRIGHT", -5, -5)
	c.star:SetTexture("Interface\\Common\\ReputationStar")
	c.star:SetTexCoord(0, 0.5, 0, 0.5)
	c:SetScript("OnEnter", function(self)
		self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.8)
		ShowCardTooltip(self)
	end)
	c:SetScript("OnLeave", function(self)
		self:SetBackdropBorderColor(LINE[1], LINE[2], LINE[3], 1)
		GameTooltip:Hide()
	end)
	c:SetScript("OnClick", CardClick)
	cards[i] = c
	return c
end

local function Header(i)
	local h = headers[i]
	if h then return h end
	h = CreateFrame("Frame", nil, gridScroll.child)
	h:SetHeight(24)
	h.text = Text(h, "GameFontNormal")
	h.text:SetPoint("BOTTOMLEFT", 2, 4)
	h.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
	h.line = h:CreateTexture(nil, "ARTWORK")
	h.line:SetHeight(1)
	h.line:SetPoint("LEFT", h.text, "RIGHT", 8, 0)
	h.line:SetPoint("RIGHT")
	h.line:SetColorTexture(LINE[1], LINE[2], LINE[3], 1)
	headers[i] = h
	return h
end

local function SubLine(e)
	if e.src then
		local s = T.Sources[e.i]
		return s and s[1] or ""
	end
	if e.s then
		local st = T.Sets[e.s]
		return "Set  -  " .. (st and #st.i or "?") .. " pieces"
	end
	if e.c then
		local cr = T.Craft[e.c]
		return cr and ("Skill " .. cr.s .. "  -  " .. #cr.r .. " reagents") or ""
	end
	if e.cost then
		return "Cost: " .. (e.amt or "?") .. " |T" .. (T.GetItemIcon(e.cost) or 134400) .. ":12|t"
	end
	local _, _, _, _, _, itype, isub, _, equipLoc = T.GetItemInfo(e.i)
	if equipLoc and equipLoc ~= "" and _G[equipLoc] then
		return _G[equipLoc] .. ((isub and isub ~= "" and isub ~= "Miscellaneous") and (", " .. isub) or "")
	end
	return isub or itype or ""
end

local function RefreshGrid()
	local entries, count = BuildEntries()
	local width = gridScroll:GetWidth() - 6
	local colW = math.floor((width - 8) / 2)
	local y, col, ci, hi = 0, 0, 0, 0
	for _, e in ipairs(entries) do
		if e.h then
			if col == 1 then y = y + CARD_H + 6 col = 0 end
			hi = hi + 1
			local h = Header(hi)
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", 0, -y)
			h:SetWidth(width)
			h.text:SetText(e.h)
			h:Show()
			y = y + 26
		else
			ci = ci + 1
			local c = Card(ci)
			c.entry = e
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", col * (colW + 8), -y)
			c:SetWidth(colW)
			local name, q, icon
			if e.s then
				local st = T.Sets[e.s]
				name = st and st.n ~= "" and st.n or ("Set " .. e.s)
				q = st and st.q
				icon = st and st.i[1] and T.GetItemIcon(st.i[1])
			elseif e.i then
				local n, _, quality, _, _, _, _, _, _, tex = T.GetItemInfo(e.i)
				name = n or T:ItemName(e.i) or ("Item " .. e.i)
				q = quality
				icon = tex or T.GetItemIcon(e.i)
			elseif e.c then
				name = (GetSpellInfo and GetSpellInfo(e.c)) or ("Spell " .. e.c)
				icon = GetSpellTexture and GetSpellTexture(e.c)
			end
			c.icon:SetTexture(icon or 134400)
			c.name:SetText(QualityHex(q) .. (name or "?") .. "|r")
			c.sub:SetText(SubLine(e))
			c.star:SetShown(e.i and TreasuryDB.wish[e.i] and true or false)
			c:Show()
			if col == 0 then col = 1 else col = 0 y = y + CARD_H + 6 end
		end
	end
	if col == 1 then y = y + CARD_H + 6 end
	for i = ci + 1, #cards do cards[i]:Hide() end
	for i = hi + 1, #headers do headers[i]:Hide() end
	gridScroll.child:SetSize(width, math.max(y, 1))
	countText:SetText(count .. " items")
	emptyText:SetShown(#entries == 0)
	if S.view == "wish" then emptyText:SetText("Right-click any item to add it to your wishlist.")
	elseif S.view == "search" then emptyText:SetText("No matches yet. New items get learned as the game caches them.")
	elseif not S.inst then emptyText:SetText("Pick something on the left.")
	else emptyText:SetText("Nothing matches your filters.") end
end

local function RefreshHeader()
	for _, b in ipairs(diffButtons) do b:Hide() end
	backBtn:SetShown(S.view == "set")
	if S.view == "search" then
		title:SetText("Search")
		subtitle:SetText('Results for "' .. S.search .. '"')
		return
	elseif S.view == "wish" then
		title:SetText("Wishlist")
		subtitle:SetText("Items you've starred")
		return
	elseif S.view == "set" then
		local st = T.Sets[S.setID]
		title:SetText(st and st.n ~= "" and st.n or "Item set")
		subtitle:SetText("Set pieces")
		return
	end
	local inst = CurrentInst()
	if not inst then
		title:SetText(T.Cats[S.cat] and T.Cats[S.cat].n or "Treasury")
		subtitle:SetText("")
		return
	end
	local boss = inst.b[S.boss]
	title:SetText(T:InstName(inst))
	local sub = boss and boss.n or ""
	if inst.lv then sub = sub .. "   |cff808080Level " .. inst.lv[2] .. "-" .. inst.lv[3] .. "|r" end
	subtitle:SetText(sub)
	if boss and #boss.t > 1 then
		local cur = PickTab(boss)
		local x = -10
		for i = #boss.t, 1, -1 do
			local t = boss.t[i]
			local b = diffButtons[i]
			if not b then
				b = FlatButton(frame.main, 70, 20)
				b:SetScript("OnClick", function(self) S.diff = self.diff T:Refresh() end)
				diffButtons[i] = b
			end
			b.diff = t.d
			b.text:SetText(t.d)
			b:SetWidth(math.max(56, b.text:GetStringWidth() + 18))
			b:ClearAllPoints()
			b:SetPoint("TOPRIGHT", x, -12)
			x = x - b:GetWidth() - 4
			b:SetActive(t == cur)
			b:Show()
		end
	end
end

function T:Refresh()
	if not frame or not frame:IsShown() then return end
	for i, b in ipairs(catButtons) do
		b:SetActive((S.view == "wish" and b.key == "wish") or (S.view ~= "wish" and S.view ~= "search" and i == S.cat))
	end
	classBtn:SetActive(S.myClass)
	slotBtn.text:SetText(T.SLOTS[S.slot][1])
	slotBtn:SetActive(S.slot > 1)
	RefreshSidebar()
	RefreshHeader()
	RefreshGrid()
end

local pending
function T:QueueRefresh()
	if pending then return end
	pending = true
	C_Timer.After(0.3, function() pending = false T:Refresh() end)
end

local function BuildSlotMenu()
	slotMenu = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	Skin(slotMenu, BG, true)
	slotMenu:SetFrameStrata("DIALOG")
	slotMenu:SetWidth(120)
	slotMenu:SetHeight(#T.SLOTS * 18 + 8)
	slotMenu:SetPoint("TOPLEFT", slotBtn, "BOTTOMLEFT", 0, -2)
	for i, s in ipairs(T.SLOTS) do
		local b = CreateFrame("Button", nil, slotMenu)
		b:SetSize(112, 18)
		b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 18)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints() hl:SetColorTexture(1, 1, 1, 0.08)
		local t = Text(b, "GameFontHighlightSmall")
		t:SetPoint("LEFT", 6, 0)
		t:SetText(s[1])
		b:SetScript("OnClick", function() S.slot = i slotMenu:Hide() T:Refresh() end)
	end
	slotMenu:Hide()
end

local function Build()
	frame = CreateFrame("Frame", "TreasuryFrame", UIParent, "BackdropTemplate")
	frame:SetSize(W, H)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("HIGH")
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	Skin(frame, BG, true)
	tinsert(UISpecialFrames, "TreasuryFrame")
	T.frame = frame

	-- title bar
	local logo = frame:CreateTexture(nil, "ARTWORK")
	logo:SetSize(18, 18)
	logo:SetPoint("TOPLEFT", 12, -10)
	logo:SetTexture("Interface\\Icons\\INV_Box_02")
	logo:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local name = Text(frame, "GameFontNormalLarge")
	name:SetPoint("LEFT", logo, "RIGHT", 8, 0)
	name:SetText("Treasury")
	name:SetTextColor(GOLD[1], GOLD[2], GOLD[3])

	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 2)

	-- sidebar
	local side = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	side:SetPoint("TOPLEFT", 8, -38)
	side:SetPoint("BOTTOMLEFT", 8, 8)
	side:SetWidth(SIDE_W)
	Skin(side, PANEL, true)

	searchBox = CreateFrame("EditBox", nil, side, "BackdropTemplate")
	searchBox:SetSize(SIDE_W - 16, 22)
	searchBox:SetPoint("TOPLEFT", 8, -8)
	Skin(searchBox, BG, true)
	searchBox:SetFontObject("GameFontHighlightSmall")
	searchBox:SetTextInsets(22, 6, 0, 0)
	searchBox:SetAutoFocus(false)
	local mag = searchBox:CreateTexture(nil, "OVERLAY")
	mag:SetSize(12, 12)
	mag:SetPoint("LEFT", 6, 0)
	mag:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
	local ph = Text(searchBox, "GameFontDisableSmall")
	ph:SetPoint("LEFT", 22, 0)
	ph:SetText("Search all loot...")
	searchBox:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	searchBox:SetScript("OnTextChanged", function(self)
		local t = strtrim(self:GetText() or "")
		ph:SetShown(t == "")
		S.search = t
		if #t >= 2 then
			if S.view ~= "search" then S.prevView = S.view end
			S.view = "search"
		elseif S.view == "search" then
			S.view = (S.prevView ~= "search" and S.prevView) or "browse"
		end
		T:Refresh()
	end)

	-- category tabs
	local keys = {}
	for _, c in ipairs(T.Cats) do keys[#keys + 1] = c.k end
	keys[#keys + 1] = "wish"
	local bw = math.floor((SIDE_W - 16 - (#keys - 1) * 4) / #keys)
	for i, k in ipairs(keys) do
		local b = FlatButton(side, bw, 30)
		b:SetPoint("TOPLEFT", 8 + (i - 1) * (bw + 4), -38)
		b.key = k
		local ic = b:CreateTexture(nil, "ARTWORK")
		ic:SetSize(20, 20)
		ic:SetPoint("CENTER")
		ic:SetTexture(CAT_ICONS[k])
		ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		local label = (k == "wish") and "Wishlist" or T.Cats[i].n
		b:HookScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
			GameTooltip:AddLine(label)
			GameTooltip:Show()
		end)
		b:HookScript("OnLeave", function() GameTooltip:Hide() end)
		b:SetScript("OnClick", function()
			searchBox:SetText("")
			if k == "wish" then
				S.view = "wish"
			else
				if S.cat ~= i then S.inst = nil S.boss = 1 end
				S.cat = i
				S.view = "browse"
			end
			T:Refresh()
		end)
		catButtons[i] = b
	end

	sideScroll = MakeScroll(side)
	sideScroll:SetPoint("TOPLEFT", 6, -76)
	sideScroll:SetPoint("BOTTOMRIGHT", -26, 8)

	-- main pane
	local main = CreateFrame("Frame", nil, frame)
	main:SetPoint("TOPLEFT", side, "TOPRIGHT", 8, 0)
	main:SetPoint("BOTTOMRIGHT", -8, 8)
	frame.main = main

	title = Text(main, "GameFontNormalLarge", 18)
	title:SetPoint("TOPLEFT", 6, -8)
	title:SetTextColor(1, 1, 1)
	title:SetPoint("RIGHT", -200, 0)
	subtitle = Text(main, "GameFontHighlight")
	subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
	subtitle:SetTextColor(GOLD[1], GOLD[2], GOLD[3])

	backBtn = FlatButton(main, 60, 20, "< Back")
	backBtn:SetPoint("TOPRIGHT", -10, -12)
	backBtn:SetScript("OnClick", function() S.view = S.prevView or "browse" if S.view == "set" then S.view = "browse" end T:Refresh() end)

	-- filter row
	local filt = CreateFrame("Frame", nil, main, "BackdropTemplate")
	filt:SetPoint("TOPLEFT", 0, -56)
	filt:SetPoint("TOPRIGHT", 0, -56)
	filt:SetHeight(28)
	classBtn = FlatButton(filt, 100, 22, "My class only")
	classBtn:SetPoint("LEFT", 4, 0)
	classBtn:SetScript("OnClick", function() S.myClass = not S.myClass T:Refresh() end)
	slotBtn = FlatButton(filt, 110, 22, "Any slot")
	slotBtn:SetPoint("LEFT", classBtn, "RIGHT", 6, 0)
	slotBtn:SetScript("OnClick", function() slotMenu:SetShown(not slotMenu:IsShown()) end)
	countText = Text(filt, "GameFontDisableSmall")
	countText:SetPoint("RIGHT", -8, 0)
	local sep = main:CreateTexture(nil, "ARTWORK")
	sep:SetHeight(1)
	sep:SetPoint("TOPLEFT", 0, -88)
	sep:SetPoint("TOPRIGHT", 0, -88)
	sep:SetColorTexture(LINE[1], LINE[2], LINE[3], 1)

	gridScroll = MakeScroll(main)
	gridScroll:SetPoint("TOPLEFT", 0, -96)
	gridScroll:SetPoint("BOTTOMRIGHT", -24, 0)

	emptyText = Text(main, "GameFontDisable")
	emptyText:SetPoint("CENTER", gridScroll, "CENTER", 0, 30)
	emptyText:SetJustifyH("CENTER")

	BuildSlotMenu()
	frame:SetScript("OnHide", function() if slotMenu then slotMenu:Hide() end end)

	-- default selection
	local first = T.Cats[1] and T.Cats[1].g[1]
	if first and first.n ~= "Dungeons" then
		for _, g in ipairs(T.Cats[1].g) do if g.n == "Dungeons" then first = g break end end
	end
	S.inst = first and first.l[1]
end

function T:Toggle()
	if not frame then Build() end
	if frame:IsShown() then frame:Hide() else frame:Show() T:Refresh() end
end

---------------------------------------------------------------------------
-- Finding a dungeon by name (for auto-open, Rally Point and TrekTime)
---------------------------------------------------------------------------
local function norm(s)
	s = (s or ""):lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	s = s:gsub("^the ", ""):gsub("[%p]", " "):gsub("%s+", " ")
	return strtrim(s)
end
-- LFG / map names that don't match a loot table name directly
local ALIAS = {
	["scarlet monastery"] = "scarlet monastery graveyard", ["sm"] = "scarlet monastery graveyard",
	["blackrock spire"] = "lower blackrock spire", ["dire maul"] = "dire maul east",
	["sunken temple"] = "temple of atal hakkar", ["stockade"] = "stockade", ["stockades"] = "stockade",
	["ragefire chasm"] = "ragefire", ["deadmines"] = "deadmines",
	["sm graveyard"] = "scarlet monastery graveyard", ["sm library"] = "scarlet monastery library",
	["sm armory"] = "scarlet monastery armory", ["sm cathedral"] = "scarlet monastery cathedral",
	["ubrs"] = "upper blackrock spire", ["lbrs"] = "lower blackrock spire",
}

function T:FindInstance(name, instanceID)
	local cat = T.Cats[1]
	if not cat then return end
	if instanceID then
		for _, g in ipairs(cat.g) do for _, inst in ipairs(g.l) do
			if inst.iid == instanceID then return inst end
		end end
	end
	local q = norm(name)
	if q == "" then return end
	q = ALIAS[q] or q
	local best, bestLen
	for _, g in ipairs(cat.g) do for _, inst in ipairs(g.l) do
		local n = norm(inst.n)
		if n == q then return inst end
		if n:find(q, 1, true) or q:find(n, 1, true) then
			if not best or #n < bestLen then best, bestLen = inst, #n end
		end
	end end
	return best
end

function T:OpenInstance(inst)
	if not inst then return false end
	if not frame then Build() end
	searchBox:SetText("")
	S.cat = 1
	S.inst = inst
	S.boss = 1
	S.diff = nil
	S.view = "browse"
	frame:Show()
	frame:Raise()
	T:Refresh()
	return true
end

-- Public: other addons call this with a dungeon name
function Treasury_OpenDungeon(name)
	return T:OpenInstance(T:FindInstance(name))
end

-- When the window opens inside a dungeon, jump to that dungeon's loot
local lastAutoInstance
local origToggle = T.Toggle
function T:Toggle()
	local opening = not (frame and frame:IsShown())
	if opening and IsInInstance and IsInInstance() then
		local name, itype, _, _, _, _, _, instID = GetInstanceInfo()
		if itype == "party" or itype == "raid" then
			local inst = T:FindInstance(name, instID)
			if inst and lastAutoInstance ~= inst then
				lastAutoInstance = inst
				return T:OpenInstance(inst)
			end
		end
	end
	return origToggle(self)
end
