local _, EmotesWheel = ...
EmotesWheel:SetAddonOutput()
local ewset = nil
local slotDropdowns = {}
local slotMacros = {}
local slotIcons = {}
local picker = nil
local iconList = nil
local PICKCOLS = 10
local PICKROWS = 7
local PICKSIZE = 36
local RAIDMARKS = 8
local ADDED = "2026-11-20"
local ADDEDMACRO = "2026-12-02"
EmotesWheel.LANGUAGES = {{"English", "enUS"}, {"Deutsch", "deDE"}, {"Español (España)", "esES"}, {"Español (México)", "esMX"}, {"Français", "frFR"}, {"Italiano", "itIT"}, {"한국어", "koKR"}, {"Português (Brasil)", "ptBR"}, {"Русский", "ruRU"}, {"简体中文", "zhCN"}, {"繁體中文", "zhTW"}}
EmotesWheel.LanguageNames = {}
for _, info in ipairs(EmotesWheel.LANGUAGES) do
	EmotesWheel.LanguageNames[info[2]] = info[1]
end

function EmotesWheel:GetLanguage()
	local lang = type(EmotesWheelDB) == "table" and EmotesWheelDB["LANGUAGE"] or nil
	if lang ~= nil and EmotesWheel.LanguageNames[lang] ~= nil then return lang end
	if EmotesWheel.LanguageNames[GetLocale()] ~= nil then return GetLocale() end
	return "enUS"
end

function EmotesWheel:GetLanguageName(lang)
	lang = lang or EmotesWheel:GetLanguage()
	return EmotesWheel.LanguageNames[lang] or lang
end

EmotesWheel.LibTrans = EmotesWheel.Trans
function EmotesWheel:Trans(key, lang, ...)
	return EmotesWheel.LibTrans(self, key, lang or EmotesWheel:GetLanguage(), ...)
end

function EmotesWheel:SetLanguage(lang)
	if EmotesWheel.LanguageNames[lang] == nil or lang == EmotesWheel:GetLanguage() then return end
	EmotesWheelDB = EmotesWheelDB or {}
	if lang == GetLocale() then
		EmotesWheelDB["LANGUAGE"] = nil
	else
		EmotesWheelDB["LANGUAGE"] = lang
	end

	EmotesWheel:RefreshLanguage()
end

function EmotesWheel:RefreshLanguage()
	if ewset ~= nil then
		ewset:RefreshLanguage()
		if ewset.ewRefreshLanguageButton then ewset.ewRefreshLanguageButton() end
	end

	if EmotesWheel.WhatsNew then EmotesWheel.WhatsNew:RefreshLanguage() end
end

local function LanguageMenu(_, root)
	root:CreateTitle(EmotesWheel:Trans("LID_LANGUAGE"))
	for _, info in ipairs(EmotesWheel.LANGUAGES) do
		local lang = info[2]
		root:CreateRadio(format("%s (%s)", info[1], lang), function() return EmotesWheel:GetLanguage() == lang end, function() EmotesWheel:SetLanguage(lang) end)
	end
end

function EmotesWheel:AddLanguageButton(win)
	local parent = win.titleBar or win
	local button
	if EmotesWheel:GetWoWBuild() == "RETAIL" and EmotesWheel:CheckTemplates("WowStyle1DropdownTemplate") then
		button = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
		button:SetScale(0.8)
		button:SetSize(162.5, 25)
		button:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, -1.25)
		button:SetSelectionText(function() return EmotesWheel:GetLanguageName() end)
		button:SetTooltip(function(tooltip) tooltip:SetText(EmotesWheel:Trans("LID_LANGUAGE")) end)
		button:SetupMenu(LanguageMenu)
	else
		button = EmotesWheel:CreateButton(nil, parent)
		button:SetSize(130, 20)
		button:SetPoint("TOPLEFT", parent, "TOPLEFT", 7, -2)
		button.Arrow = button:CreateTexture(nil, "OVERLAY")
		button.Arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
		button.Arrow:SetSize(16, 16)
		button.Arrow:SetPoint("RIGHT", button, "RIGHT", -2, 0)
		button:SetScript("OnClick", function(sel)
			if MenuUtil and MenuUtil.CreateContextMenu then
				MenuUtil.CreateContextMenu(sel, LanguageMenu)
			else
				local current = 1
				for index, info in ipairs(EmotesWheel.LANGUAGES) do
					if info[2] == EmotesWheel:GetLanguage() then current = index end
				end

				EmotesWheel:SetLanguage(EmotesWheel.LANGUAGES[current % #EmotesWheel.LANGUAGES + 1][2])
			end
		end)

		button:SetScript("OnEnter", function(sel)
			GameTooltip:SetOwner(sel, "ANCHOR_RIGHT")
			GameTooltip:SetText(EmotesWheel:Trans("LID_LANGUAGE"))
			GameTooltip:Show()
		end)

		button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	local function RefreshButton()
		button:SetText(EmotesWheel:GetLanguageName())
	end

	RefreshButton()
	win.Language = button
	return RefreshButton
end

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

local function AddCategory(key)
	ewset:AddCategory({
		["label"] = "LID_" .. key,
		["key"] = key,
		["search"] = key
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
end

local function OpenIconPicker(index, onPick)
	if picker == nil then CreatePicker() end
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

	holder.Button:SetScript("OnClick", function() OpenIconPicker(index, function() holder:Refresh() end) end)
	holder:Refresh()
	EmotesWheel.UI:Add(ewset, holder, PICKSIZE + 4, label, true, "SLOT" .. index .. "ICON", ADDEDMACRO)
	return holder
end

local function BuildElements()
	ewset:SuspendLayout()
	ewset:AddSearch()
	AddCategory("GENERAL")
	ewset:AddCheckbox({
		["label"] = "LID_MMBTN",
		["search"] = "MMBTN",
		["value"] = EmotesWheel:GetConfig("MMBTN", true),
		["func"] = function(value)
			EmotesWheel:SetConfig("MMBTN", value)
			if value then
				EmotesWheel:ShowMMBtn("EmotesWheel")
			else
				EmotesWheel:HideMMBtn("EmotesWheel")
			end
		end
	})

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

	if EmotesWheel.WhatsNew then EmotesWheel.WhatsNew:AddSettingsCheckbox(ewset, ADDED) end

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

	AddCategory("WHEEL")
	AddDropdown("DESIGN", EmotesWheel.DESIGNDEFAULT, EmotesWheel:GetDesignChoices(), function() EmotesWheel:BuildWheel() end, nil, ADDED)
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

	AddCategory("EMOTES")
	local choices = EmotesWheel:GetEmoteChoices()
	for i = 1, #EmotesWheel.DEFAULTSLOTS do
		slotDropdowns[i] = AddDropdown("SLOT" .. i, EmotesWheel.DEFAULTSLOTS[i], choices, function()
			EmotesWheel:BuildWheel()
			UpdateSlotRows()
		end, format(EmotesWheel:Trans("LID_SLOT"), i))

		slotIcons[i] = AddIconRow(i)
		slotMacros[i] = ewset:AddEditbox({
			["label"] = format(EmotesWheel:Trans("LID_SLOTMACRO"), i),
			["search"] = "SLOT" .. i .. "MACRO",
			["added"] = ADDEDMACRO,
			["value"] = EmotesWheel:GetSlotMacro(i),
			["func"] = function(value) EmotesWheel:SetConfig("SLOT" .. i .. "MACRO", value) end
		})
	end

	UpdateSlotRows()
	ewset:ResumeLayout()
end

function EmotesWheel:InitSettings()
	ewset = EmotesWheel:CreateUIWindow({
		["name"] = "EmotesWheelSettings",
		["pTab"] = {"CENTER"},
		["width"] = EmotesWheel:GetConfig("WINDOWWIDTH", 600),
		["height"] = EmotesWheel:GetConfig("WINDOWHEIGHT", 520),
		["minWidth"] = 460,
		["minHeight"] = 240,
		["navigation"] = true,
		["onResize"] = function(width, height)
			EmotesWheel:SetConfig("WINDOWWIDTH", width)
			EmotesWheel:SetConfig("WINDOWHEIGHT", height)
		end,
		["getCollapsed"] = function(key) return GetCollapsed(key) end,
		["setCollapsed"] = function(key, collapsed) SetCollapsed(key, collapsed) end,
		["title"] = EmotesWheel:GetSettingsTitle()
	})

	ewset.ewRefreshLanguageButton = EmotesWheel:AddLanguageButton(ewset)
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
		["getSettings"] = function() return ewset end,
		["addLanguageButton"] = function(win) return EmotesWheel:AddLanguageButton(win) end
	})
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function()
	EmotesWheelDB = EmotesWheelDB or {}
	EmotesWheel:SetVersion()
	EmotesWheel:InitWhatsNew()
	EmotesWheel:InitSettings()
	EmotesWheel:InitWheel()
	EmotesWheel:AddSlash("emoteswheel", EmotesWheel.ToggleSettings)
	EmotesWheel:AddSlash("ewheel", EmotesWheel.ToggleSettings)
	EmotesWheel:CreateMinimapButton({
		["name"] = "EmotesWheel",
		["icon"] = EmotesWheel:GetAddonIcon(),
		["dbtab"] = EmotesWheelDB,
		["vTT"] = {{format("|T%s:16:16:0:0|t EmotesWheel", EmotesWheel:GetAddonIcon()), "v" .. EmotesWheel:GetVersion()}, {EmotesWheel:Trans("LID_LEFTCLICK"), EmotesWheel:Trans("LID_OPENSETTINGS")}, {EmotesWheel:Trans("LID_RIGHTCLICK"), EmotesWheel:Trans("LID_OPENSETTINGS")}, {EmotesWheel:Trans("LID_SHIFTRIGHTCLICK"), EmotesWheel:Trans("LID_HIDEMINIMAPBUTTON")}},
		["funcL"] = function() EmotesWheel:ToggleSettings() end,
		["funcR"] = function() EmotesWheel:ToggleSettings() end,
		["funcSR"] = function()
			EmotesWheel:SetConfig("MMBTN", false)
			EmotesWheel:HideMMBtn("EmotesWheel")
		end,
		["dbkey"] = "MMBTN"
	})

	if EmotesWheel:GetConfig("KEYBIND", nil) == nil then EmotesWheel:INFO(EmotesWheel:Trans("LID_NOKEYBIND")) end
	C_Timer.After(2, function() EmotesWheel.WhatsNew:ShowIfNew() end)
end)
