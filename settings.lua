local _, EmotesWheel = ...
EmotesWheel:SetAddonOutput()
local ewset = nil
local slotDropdowns = {}
local slotMacros = {}
local slotIcons = {}
local picker = nil
local iconList = nil
local DEFAULT_WIDTH = 660
local DEFAULT_HEIGHT = 540
local MIN_WIDTH = 580
local MIN_HEIGHT = 300
local PICKCOLS = 10
local PICKROWS = 7
local PICKSIZE = 36
local RAIDMARKS = 8
local ADDED = "2026-11-20"
local ADDEDMACRO = "2026-12-02"

function EmotesWheel:ToggleSettings()
	if ewset == nil then return end
	ewset:Toggle()
end

local function GetCollapsed(key)
	if key == nil or type(EmotesWheelDB) ~= "table" then return nil end
	if type(EmotesWheelDB["COLLAPSED"]) ~= "table" then return nil end
	return EmotesWheelDB["COLLAPSED"][key]
end

local function SetCollapsed(key, collapsed)
	if key == nil or type(EmotesWheelDB) ~= "table" then return end
	if type(EmotesWheelDB["COLLAPSED"]) ~= "table" then EmotesWheelDB["COLLAPSED"] = {} end
	EmotesWheelDB["COLLAPSED"][key] = collapsed and true or nil
end

local function AddCategory(key, label, navIcon, navSection)
	ewset:AddCategory({
		["label"] = label or ("LID_" .. key),
		["key"] = key,
		["search"] = key,
		["level"] = 1,
		["navIcon"] = navIcon,
		["navSection"] = navSection
	})
end

local function AddDropdown(key, default, choices, func, label, added)
	return ewset:AddDropdown({
		["label"] = label or ("LID_" .. key),
		["search"] = key,
		["added"] = added,
		["value"] = EmotesWheel:GetConfig(key, default),
		["choices"] = choices,
		["func"] = function(value)
			EmotesWheel:SetConfig(key, value)
			if func then func(value) end
		end
	})
end

local function UpdateSlotRows()
	local count = EmotesWheel:GetSlotCount()
	ewset:SuspendLayout()
	for i, holder in ipairs(slotDropdowns) do
		ewset:SetElementShown(holder, i <= count)
		local isMacro = i <= count and EmotesWheel:GetSlotEmote(i) == EmotesWheel.MACRO
		if slotMacros[i] then ewset:SetElementShown(slotMacros[i], isMacro) end
		if slotIcons[i] then
			ewset:SetElementShown(slotIcons[i], isMacro)
			slotIcons[i]:Refresh()
		end
	end

	ewset:ResumeLayout()
end

local function GetIconList()
	if iconList ~= nil then return iconList end
	iconList = {}
	local seen = {}
	for _, name in ipairs({"GetLooseMacroIcons", "GetLooseMacroItemIcons", "GetMacroIcons", "GetMacroItemIcons"}) do
		local func = _G[name]
		if type(func) == "function" then
			local list = {}
			local ok, result = pcall(func, list)
			if ok and type(result) == "table" then list = result end
			for _, value in ipairs(list) do
				local texture = tonumber(value) or ("Interface\\Icons\\" .. tostring(value))
				if not seen[texture] then
					seen[texture] = true
					tinsert(iconList, texture)
				end
			end
		end
	end
	return iconList
end

local function RefreshPicker()
	local list = GetIconList()
	local current = picker.slot and EmotesWheel:GetConfig("SLOT" .. picker.slot .. "ICON", nil)
	for k, button in ipairs(picker.buttons) do
		local index = picker.offset * PICKCOLS + k
		if index == 1 then
			button.texture = nil
			button.Icon:SetTexture(EmotesWheel:GetEmoteIcon(EmotesWheel.MACRO))
			button.Selected:SetShown(current == nil)
			button:Show()
		elseif index <= RAIDMARKS + 1 then
			button.texture = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. (index - 1)
			button.Icon:SetTexture(button.texture)
			button.Selected:SetShown(current == button.texture)
			button:Show()
		elseif list[index - PICKCOLS] then
			button.texture = list[index - PICKCOLS]
			button.Icon:SetTexture(button.texture)
			button.Selected:SetShown(current == button.texture)
			button:Show()
		else
			button:Hide()
		end
	end
end

local function ApplyPickerTheme()
	if picker == nil then return end
	local p = EmotesWheel:GetUIPalette(EmotesWheel:GetDesign())
	local modern = p.native ~= true
	if picker.nativeChrome then
		for _, obj in ipairs(picker.nativeChrome) do
			if obj.SetAlpha then obj:SetAlpha(modern and 0 or 1) end
		end
	end

	if picker.modernBg then
		picker.modernBg:SetShown(modern)
		if modern then
			picker.modernBorder:Paint(p.windowBorder)
			picker.modernFill:Paint(p.windowBg)
		end
	end

	if picker.Title then picker.Title:SetTextColor(unpack(modern and (p.title or p.textActive) or {1, 0.82, 0})) end
	if picker.Scroll and picker.Scroll.Bg then
		if modern then
			picker.Scroll.Bg:SetColorTexture(unpack(p.trackBg or p.control))
		else
			picker.Scroll.Bg:SetColorTexture(0, 0, 0, 0.4)
		end
	end
end

local function CreatePicker()
	picker = CreateFrame("Frame", "EmotesWheelIconPicker", UIParent, "BasicFrameTemplateWithInset")
	picker:SetSize(PICKCOLS * (PICKSIZE + 4) + 44, PICKROWS * (PICKSIZE + 4) + 52)
	picker:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	picker:SetFrameStrata("DIALOG")
	picker:SetToplevel(true)
	picker:SetClampedToScreen(true)
	picker:EnableMouse(true)
	picker:SetMovable(true)
	picker:RegisterForDrag("LeftButton")
	picker:SetScript("OnDragStart", picker.StartMoving)
	picker:SetScript("OnDragStop", picker.StopMovingOrSizing)
	picker:Hide()
	tinsert(UISpecialFrames, "EmotesWheelIconPicker")
	picker.nativeChrome = {}
	for _, key in ipairs({"Bg", "TitleBg", "TopTileStreaks", "NineSlice", "Inset", "InsetBg"}) do
		if picker[key] then tinsert(picker.nativeChrome, picker[key]) end
	end

	for _, reg in ipairs({picker:GetRegions()}) do
		if reg ~= picker.CloseButton then tinsert(picker.nativeChrome, reg) end
	end

	picker.modernBg = CreateFrame("Frame", nil, picker)
	picker.modernBg:SetAllPoints(picker)
	picker.modernBg:SetFrameLevel(math.max(0, picker:GetFrameLevel()))
	picker.modernBg:EnableMouse(false)
	picker.modernBorder = EmotesWheel.UI:CreateRoundShape(picker.modernBg, "BACKGROUND", -8, EmotesWheel.UI.RADIUS.window, picker.modernBg, 0)
	picker.modernFill = EmotesWheel.UI:CreateRoundShape(picker.modernBg, "BACKGROUND", -7, EmotesWheel.UI.RADIUS.window - 1, picker.modernBg, 1)
	picker.modernBorder:SetShown(true)
	picker.modernFill:SetShown(true)
	picker.modernBg:Hide()
	picker.Title = picker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	picker.Title:SetPoint("TOP", picker, "TOP", 0, -5)
	picker.offset = 0
	picker.buttons = {}
	for row = 1, PICKROWS do
		for col = 1, PICKCOLS do
			local button = CreateFrame("Button", nil, picker)
			button:SetSize(PICKSIZE, PICKSIZE)
			button:SetPoint("TOPLEFT", picker, "TOPLEFT", 12 + (col - 1) * (PICKSIZE + 4), -32 - (row - 1) * (PICKSIZE + 4))
			button.Icon = button:CreateTexture(nil, "ARTWORK")
			button.Icon:SetAllPoints(button)
			button.Selected = button:CreateTexture(nil, "OVERLAY")
			button.Selected:SetTexture("Interface\\Buttons\\CheckButtonHilight")
			button.Selected:SetBlendMode("ADD")
			button.Selected:SetAllPoints(button)
			button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
			button:SetScript("OnClick", function(sel)
				EmotesWheel:SetConfig("SLOT" .. picker.slot .. "ICON", sel.texture)
				EmotesWheel:BuildWheel()
				if picker.onPick then picker.onPick() end
				picker:Hide()
			end)

			tinsert(picker.buttons, button)
		end
	end

	picker.Scroll = CreateFrame("Slider", nil, picker)
	picker.Scroll:SetOrientation("VERTICAL")
	picker.Scroll:SetWidth(16)
	picker.Scroll:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -10, -32)
	picker.Scroll:SetPoint("BOTTOMRIGHT", picker, "BOTTOMRIGHT", -10, 12)
	picker.Scroll.Bg = picker.Scroll:CreateTexture(nil, "BACKGROUND")
	picker.Scroll.Bg:SetAllPoints(picker.Scroll)
	picker.Scroll.Bg:SetColorTexture(0, 0, 0, 0.4)
	picker.Scroll:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
	picker.Scroll:SetValueStep(1)
	picker.Scroll:SetScript("OnValueChanged", function(_, value)
		value = math.floor(value + 0.5)
		if value == picker.offset then return end
		picker.offset = value
		RefreshPicker()
	end)

	picker:EnableMouseWheel(true)
	picker:SetScript("OnMouseWheel", function(_, delta) picker.Scroll:SetValue(picker.offset - delta) end)
	if ewset and ewset.HookScript then ewset:HookScript("OnHide", function() picker:Hide() end) end
	ApplyPickerTheme()
end

local function OpenIconPicker(index, onPick)
	if picker == nil then CreatePicker() end
	ApplyPickerTheme()
	local list = GetIconList()
	local maxOffset = math.max(0, math.ceil((#list + PICKCOLS) / PICKCOLS) - PICKROWS)
	picker.slot = index
	picker.onPick = onPick
	picker.Title:SetText(format(EmotesWheel:Trans("LID_SLOTMACROICON"), index))
	local current = EmotesWheel:GetConfig("SLOT" .. index .. "ICON", nil)
	local offset = 0
	if current ~= nil then
		for i, texture in ipairs(list) do
			if texture == current then
				offset = math.min(maxOffset, math.floor((i + PICKCOLS - 1) / PICKCOLS))
				break
			end
		end
	end

	picker.Scroll:SetMinMaxValues(0, maxOffset)
	picker.Scroll:SetValue(offset)
	picker.offset = offset
	RefreshPicker()
	picker:Show()
	picker:Raise()
end

local function AddIconRow(index)
	local label = format(EmotesWheel:Trans("LID_SLOTMACROICON"), index)
	local holder = CreateFrame("Frame", nil, ewset.content)
	holder:SetSize(math.max(1, ewset.contentWidth - 8), PICKSIZE + 4)
	holder.Button = CreateFrame("Button", nil, holder)
	holder.Button:SetSize(PICKSIZE, PICKSIZE)
	holder.Button:SetPoint("LEFT", holder, "LEFT", 6, 0)
	holder.Button.Icon = holder.Button:CreateTexture(nil, "ARTWORK")
	holder.Button.Icon:SetAllPoints(holder.Button)
	holder.Button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	holder.Label = holder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	holder.Label:SetPoint("LEFT", holder.Button, "RIGHT", 8, 0)
	holder.Label:SetText(label)
	function holder:Refresh()
		holder.Button.Icon:SetTexture(EmotesWheel:GetSlotIcon(index))
	end

	function holder:UpdateLabel()
		local newLabel = format(EmotesWheel:Trans("LID_SLOTMACROICON"), index)
		holder.Label:SetText(newLabel)
		EmotesWheel.UI:SetLabel(holder.uiElement, newLabel)
	end

	function holder:ApplyTheme(p)
		holder.Label:SetTextColor(unpack(p.labelText or p.text))
	end

	holder.Button:SetScript("OnClick", function() OpenIconPicker(index, function() holder:Refresh() end) end)
	holder:Refresh()
	EmotesWheel.UI:Add(ewset, holder, PICKSIZE + 4, label, true, "SLOT" .. index .. "ICON", ADDEDMACRO)
	return holder
end

local function BuildElements()
	ewset:SuspendLayout()
	ewset:AddSearch()

	AddCategory("EMOTES", "LID_EMOTES", "Interface\\Icons\\Ability_Hunter_Pet_Hyena", "LID_NAV_FEATURES")
	local choices = EmotesWheel:GetEmoteChoices()
	for i = 1, #EmotesWheel.DEFAULTSLOTS do
		local slotIndex = i
		local dd = AddDropdown("SLOT" .. slotIndex, EmotesWheel.DEFAULTSLOTS[slotIndex], choices, function()
			EmotesWheel:BuildWheel()
			UpdateSlotRows()
		end, format(EmotesWheel:Trans("LID_SLOT"), slotIndex))

		local origDropUpdate = dd.UpdateLabel
		function dd:UpdateLabel()
			if origDropUpdate then origDropUpdate(self) end
			local text = format(EmotesWheel:Trans("LID_SLOT"), slotIndex)
			self.Label:SetText(text)
			EmotesWheel.UI:SetLabel(self.uiElement, text)
		end

		slotDropdowns[slotIndex] = dd
		slotIcons[slotIndex] = AddIconRow(slotIndex)
		ewset:AddRequirement(slotIcons[slotIndex], dd)
		local macroBox = ewset:AddEditbox({
			["label"] = format(EmotesWheel:Trans("LID_SLOTMACRO"), slotIndex),
			["search"] = "SLOT" .. slotIndex .. "MACRO",
			["added"] = ADDEDMACRO,
			["value"] = EmotesWheel:GetSlotMacro(slotIndex),
			["func"] = function(value) EmotesWheel:SetConfig("SLOT" .. slotIndex .. "MACRO", value) end
		})

		function macroBox:UpdateLabel()
			local text = format(EmotesWheel:Trans("LID_SLOTMACRO"), slotIndex)
			self.Label:SetText(text)
			EmotesWheel.UI:SetLabel(self.uiElement, text)
		end

		slotMacros[slotIndex] = macroBox
		ewset:AddRequirement(macroBox, dd)
	end

	AddCategory("WHEEL", "LID_WHEEL", "Interface\\Icons\\Spell_Shadow_Charm", "LID_NAV_APPEARANCE")
	AddDropdown("POSITION", "CURSOR", {
		{
			["value"] = "CURSOR",
			["label"] = "LID_POSITIONCURSOR"
		},
		{
			["value"] = "CENTER",
			["label"] = "LID_POSITIONCENTER"
		}
	})

	ewset:AddSlider({
		["label"] = "LID_SCALE",
		["search"] = "SCALE",
		["value"] = EmotesWheel:GetConfig("SCALE", 1),
		["min"] = 0.5,
		["max"] = 2,
		["step"] = 0.05,
		["decimals"] = 2,
		["func"] = function(value)
			EmotesWheel:SetConfig("SCALE", value)
			EmotesWheel:BuildWheel()
		end
	})

	ewset:AddSlider({
		["label"] = "LID_SLOTS",
		["search"] = "SLOTS",
		["value"] = EmotesWheel:GetSlotCount(),
		["min"] = 4,
		["max"] = #EmotesWheel.DEFAULTSLOTS,
		["step"] = 1,
		["decimals"] = 0,
		["func"] = function(value)
			EmotesWheel:SetConfig("SLOTS", value)
			EmotesWheel:BuildWheel()
			UpdateSlotRows()
		end
	})

	AddCategory("BEHAVIOR", "LID_NAV_BEHAVIOR", "Interface\\Icons\\Ability_Tracking", "LID_NAV_BEHAVIOR")
	ewset:AddKeybind({
		["label"] = "LID_KEYBIND",
		["search"] = "KEYBIND",
		["added"] = ADDED,
		["value"] = EmotesWheel:GetConfig("KEYBIND", nil),
		["func"] = function(value)
			EmotesWheel:SetConfig("KEYBIND", value)
			EmotesWheel:ApplyKeybind()
		end
	})

	AddDropdown("MODE", "HOLD", {
		{
			["value"] = "HOLD",
			["label"] = "LID_MODEHOLD"
		},
		{
			["value"] = "TOGGLE",
			["label"] = "LID_MODETOGGLE"
		}
	})

	AddCategory("GENERAL", "LID_GENERAL", "Interface\\Icons\\Trade_Engineering", "LID_NAV_ADDON")
	ewset:AddAddonGeneralSettings({
		["getDB"] = function() return EmotesWheelDB end,
		["mmBtnName"] = "EmotesWheel",
		["mmBtnKey"] = "MMBTN",
		["mmBtnDefault"] = true,
		["designAdded"] = "2026-12-28",
		["compAdded"] = "2026-12-28",
		["whatsNew"] = EmotesWheel.WhatsNew,
		["whatsNewAdded"] = ADDED
	})

	UpdateSlotRows()
	ewset:ResumeLayout()
end

function EmotesWheel:InitSettings()
	ewset = EmotesWheel:CreateUIWindow({
		["name"] = "EmotesWheelSettings",
		["pTab"] = {"CENTER"},
		["width"] = math.max(MIN_WIDTH, EmotesWheel:GetConfig("WINDOWWIDTH", DEFAULT_WIDTH)),
		["height"] = math.max(MIN_HEIGHT, EmotesWheel:GetConfig("WINDOWHEIGHT", DEFAULT_HEIGHT)),
		["minWidth"] = MIN_WIDTH,
		["minHeight"] = MIN_HEIGHT,
		["navigation"] = "pages",
		["navWidth"] = 192,
		["design"] = EmotesWheel:GetDesign(),
		["onResize"] = function(width, height)
			EmotesWheel:SetConfig("WINDOWWIDTH", width)
			EmotesWheel:SetConfig("WINDOWHEIGHT", height)
		end,
		["getCollapsed"] = function(key) return GetCollapsed(key) end,
		["setCollapsed"] = function(key, collapsed) SetCollapsed(key, collapsed) end,
		["title"] = EmotesWheel:GetSettingsTitle()
	})

	ewset:AddDiscordFooter("https://discord.gg/SxTnDG6BPy")
	BuildElements()
end

function EmotesWheel:GetSettingsTitle()
	return format("|T%s:16:16:0:0|t EmotesWheel v%s", EmotesWheel:GetAddonIcon(), EmotesWheel:GetVersion())
end

function EmotesWheel:InitWhatsNew()
	EmotesWheelDB["WHATSNEW"] = EmotesWheelDB["WHATSNEW"] or {}
	EmotesWheel.WhatsNew = EmotesWheel:CreateUIWhatsNew({
		["name"] = "EmotesWheelWhatsNew",
		["title"] = EmotesWheel:GetSettingsTitle(),
		["db"] = EmotesWheelDB["WHATSNEW"],
		["since"] = ADDED,
		["getSettings"] = function() return ewset end
	})
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function()
	EmotesWheelDB = EmotesWheelDB or {}
	if type(EmotesWheelDB["DESIGN"]) == "string" then
		EmotesWheelDB["DESIGN"] = string.lower(EmotesWheelDB["DESIGN"])
	end

	EmotesWheel:SetVersion()
	EmotesWheel:InitLanguage({
		["getDB"] = function() return EmotesWheelDB end,
		["key"] = "LANGUAGE",
		["onChange"] = function()
			if picker and picker:IsShown() and picker.slot then
				picker.Title:SetText(format(EmotesWheel:Trans("LID_SLOTMACROICON"), picker.slot))
			end
		end
	})

	EmotesWheel:InitAddonDesign({
		["getDB"] = function() return EmotesWheelDB end,
		["key"] = "DESIGN",
		["default"] = "modern",
		["onChange"] = function()
			EmotesWheel:BuildWheel()
			ApplyPickerTheme()
		end
	})

	EmotesWheel:InitWhatsNew()
	EmotesWheel:InitSettings()
	EmotesWheel:InitWheel()
	EmotesWheel:AddSlash("emoteswheel", EmotesWheel.ToggleSettings)
	EmotesWheel:AddSlash("ewheel", EmotesWheel.ToggleSettings)
	EmotesWheel:CreateMinimapButton({
		["name"] = "EmotesWheel",
		["icon"] = EmotesWheel:GetAddonIcon(),
		["dbtab"] = EmotesWheelDB,
		["addoncompEnabled"] = EmotesWheel:GetConfig("ADDONCOMPARTMENT", true),
		["vTT"] = {{format("|T%s:16:16:0:0|t EmotesWheel", EmotesWheel:GetAddonIcon()), "v" .. EmotesWheel:GetVersion()}, {EmotesWheel:Trans("LID_LEFTCLICK"), EmotesWheel:Trans("LID_OPENSETTINGS")}, {EmotesWheel:Trans("LID_RIGHTCLICK"), EmotesWheel:Trans("LID_OPENSETTINGS")}, {EmotesWheel:Trans("LID_SHIFTRIGHTCLICK"), EmotesWheel:Trans("LID_HIDEMINIMAPBUTTON")}},
		["funcL"] = function() EmotesWheel:ToggleSettings() end,
		["funcR"] = function() EmotesWheel:ToggleSettings() end,
		["funcSR"] = function()
			EmotesWheel:SetConfig("MMBTN", false)
			EmotesWheel:HideMMBtn("EmotesWheel")
			if ewset and ewset.SyncMMBtn then ewset:SyncMMBtn("EmotesWheel", false) end
		end,
		["dbkey"] = "MMBTN"
	})

	if EmotesWheel:GetConfig("KEYBIND", nil) == nil then EmotesWheel:INFO(EmotesWheel:Trans("LID_NOKEYBIND")) end
	C_Timer.After(2, function()
		if EmotesWheel.WhatsNew and not InCombatLockdown() then EmotesWheel.WhatsNew:ShowIfNew() end
	end)
end)
