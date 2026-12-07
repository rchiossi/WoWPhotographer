-- WoWPhotographer: photo mode for WoW Forever (Interface 16001, Mainline-style API).
-- One key hides the whole UI (like ALT+Z) plus nameplates, unit names and chat bubbles.
-- A second key takes a screenshot. Both keys are bound from Options > Key Bindings > AddOns
-- or from this addon's own page under Options > AddOns.

local ADDON_NAME, ns = ...

-- Key binding labels (read by the game's Key Bindings screen; see Bindings.xml).
BINDING_HEADER_WOWPHOTOGRAPHER = "WoWPhotographer"
BINDING_NAME_WOWPHOTOGRAPHER_TOGGLE = "Toggle photo mode (hide UI, nameplates and names)"
BINDING_NAME_WOWPHOTOGRAPHER_SCREENSHOT = "Take screenshot"

local BINDING_ACTIONS = { "WOWPHOTOGRAPHER_TOGGLE", "WOWPHOTOGRAPHER_SCREENSHOT" }

-- CVars set to "0" while photo mode is on. Any CVar this client does not have is skipped,
-- so names that only exist on some builds are harmless.
local CVAR_GROUPS = {
	hideNameplates = {
		"nameplateShowEnemies",
		"nameplateShowFriends",
		"nameplateShowFriendlyNPCs",
		"nameplateShowFriendlyPlayers",
		"nameplateShowEnemyPlayers",
		"nameplateShowSelf",
		"nameplateShowAll",
		"SoftTargetNameplateEnemy",
		"SoftTargetNameplateFriend",
		"SoftTargetNameplateInteract",
	},
	hideNames = {
		"UnitNameOwn",
		"UnitNameNPC",
		"UnitNameHostleNPC",
		"UnitNameHostileNPC",
		"UnitNameEnemyNPC",
		"UnitNameInteractiveNPC",
		"UnitNameFriendlySpecialNPCName",
		"UnitNameNonCombatCreatureName",
		"UnitNameFriendlyPlayerName",
		"UnitNameFriendlyMinionName",
		"UnitNameFriendlyPetName",
		"UnitNameFriendlyGuardianName",
		"UnitNameFriendlyTotemName",
		"UnitNameEnemyPlayerName",
		"UnitNameEnemyMinionName",
		"UnitNameEnemyPetName",
		"UnitNameEnemyGuardianName",
		"UnitNameEnemyTotemName",
		"UnitNamePlayerGuild",
		"UnitNamePlayerPVPTitle",
		"UnitNameGuildTitle",
	},
	hideChatBubbles = {
		"chatBubbles",
		"chatBubblesParty",
	},
}
local GROUP_ORDER = { "hideNameplates", "hideNames", "hideChatBubbles" }

-- On top of the fixed lists above, every CVar whose name matches one of these patterns is
-- also turned off, so settings that only exist on this client (or were renamed) are caught.
local CVAR_PATTERNS = {
	hideNameplates = { "^nameplateshow", "^softtargetnameplate", "^softtargeticon" },
	hideNames = { "^unitname" },
	hideChatBubbles = { "^chatbubbles" },
}
-- Never touch these: turning them to 0 would show more, not less.
local CVAR_EXCLUDE = {
	unitnameforcehideminus = true,
}

local scannedCVars -- group -> list of names, built once per session
local function ScanCVars()
	scannedCVars = {}
	for group in pairs(CVAR_PATTERNS) do
		scannedCVars[group] = {}
	end
	if not (C_Console and C_Console.GetAllCommands) then
		return
	end
	local ok, commands = pcall(C_Console.GetAllCommands)
	if not ok or type(commands) ~= "table" then
		return
	end
	for _, info in ipairs(commands) do
		local name = info.command
		if type(name) == "string" then
			local lower = strlower(name)
			if not CVAR_EXCLUDE[lower] then
				for group, patterns in pairs(CVAR_PATTERNS) do
					for _, pattern in ipairs(patterns) do
						if strfind(lower, pattern) then
							tinsert(scannedCVars[group], name)
							break
						end
					end
				end
			end
		end
	end
end

local function CVarsForGroup(group)
	if not scannedCVars then
		ScanCVars()
	end
	local list, seen = {}, {}
	for _, source in ipairs({ CVAR_GROUPS[group], scannedCVars[group] }) do
		for _, name in ipairs(source) do
			local key = strlower(name)
			if not seen[key] and not CVAR_EXCLUDE[key] then
				seen[key] = true
				tinsert(list, name)
			end
		end
	end
	return list
end

local DEFAULTS = {
	hideUI = true,
	hideNameplates = true,
	hideNames = true,
	hideChatBubbles = true,
}

local db
local pendingToggle = false

local GetCVarValue = (C_CVar and C_CVar.GetCVar) or GetCVar
local SetCVarValue = (C_CVar and C_CVar.SetCVar) or SetCVar

local function Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffWoWPhotographer:|r " .. tostring(msg))
end

local function SetUIShown(shown)
	if type(SetUIVisibility) == "function" then
		SetUIVisibility(shown)
	elseif shown then
		UIParent:Show()
	else
		UIParent:Hide()
	end
end

-- CVars --------------------------------------------------------------------

local function HideCVars()
	db.savedCVars = db.savedCVars or {}
	for _, group in ipairs(GROUP_ORDER) do
		if db[group] then
			for _, name in ipairs(CVarsForGroup(group)) do
				local current = GetCVarValue(name)
				if current ~= nil and db.savedCVars[name] == nil then
					db.savedCVars[name] = current
					if current ~= "0" then
						pcall(SetCVarValue, name, "0")
					end
				end
			end
		end
	end
end

local function RestoreCVars()
	if not db.savedCVars then
		return
	end
	for name, value in pairs(db.savedCVars) do
		if GetCVarValue(name) ~= value then
			pcall(SetCVarValue, name, value)
		end
	end
	db.savedCVars = {}
end

-- Photo mode -----------------------------------------------------------------

local function EnterPhotoMode()
	db.active = true -- saved, so a /reload or crash while hidden still restores CVars
	HideCVars()
	if db.hideUI then
		SetUIShown(false)
	end
end

local function ExitPhotoMode()
	RestoreCVars()
	if not UIParent:IsShown() then
		SetUIShown(true)
	end
	db.active = false
end

local eventFrame = CreateFrame("Frame")

function WoWPhotographer_Toggle()
	if not db then
		return
	end
	-- Hiding UIParent and changing nameplate CVars are blocked for addons in combat,
	-- so wait until combat ends. ALT+Z still works in combat if you need the UI back.
	if InCombatLockdown() then
		pendingToggle = not pendingToggle
		if pendingToggle then
			eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
			Print("In combat: photo mode will toggle when combat ends.")
		else
			Print("Pending toggle cancelled.")
		end
		return
	end
	if db.active then
		ExitPhotoMode()
	else
		EnterPhotoMode()
	end
end

function WoWPhotographer_Screenshot()
	Screenshot()
end

-- Options panel ----------------------------------------------------------------

local function BuildSettings()
	if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnCategory) then
		return
	end

	local category, layout = Settings.RegisterVerticalLayoutCategory("WoWPhotographer")
	ns.category = category

	local checkboxes = {
		{ "hideUI", "Hide the interface", "Hide the whole UI, like ALT+Z." },
		{ "hideNameplates", "Hide nameplates", "Turn off enemy, friendly and personal nameplates." },
		{ "hideNames", "Hide player and NPC names", "Turn off the floating names above players, NPCs, pets and yourself." },
		{ "hideChatBubbles", "Hide chat bubbles", "Turn off speech bubbles above characters." },
	}
	local ok, err = pcall(function()
		for _, info in ipairs(checkboxes) do
			local key, label, tooltip = info[1], info[2], info[3]
			local setting = Settings.RegisterAddOnSetting(
				category, "WoWPhotographer_" .. key, key, db, type(true), label, DEFAULTS[key])
			Settings.CreateCheckbox(category, setting, tooltip)
		end
	end)
	if not ok then
		Print("Could not add option checkboxes: " .. tostring(err))
	end

	ok, err = pcall(function()
		if CreateSettingsListSectionHeaderInitializer then
			layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Key bindings"))
		end
		if CreateKeybindingEntryInitializer and C_KeyBindings and C_KeyBindings.GetBindingIndex then
			for _, action in ipairs(BINDING_ACTIONS) do
				local index = C_KeyBindings.GetBindingIndex(action)
				if index then
					local initializer = CreateKeybindingEntryInitializer(index, true)
					initializer:AddSearchTags(GetBindingName(action))
					layout:AddInitializer(initializer)
				end
			end
		end
	end)
	if not ok then
		Print("Could not add key binding buttons (use Options > Key Bindings > AddOns): " .. tostring(err))
	end

	Settings.RegisterAddOnCategory(category)
end

local function OpenOptions()
	if ns.category and Settings and Settings.OpenToCategory then
		Settings.OpenToCategory(ns.category:GetID())
	else
		Print("Options panel not available. Bind keys under Options > Key Bindings > AddOns.")
	end
end

-- Events -------------------------------------------------------------------------

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
		WoWPhotographerDB = WoWPhotographerDB or {}
		db = WoWPhotographerDB
		for key, value in pairs(DEFAULTS) do
			if db[key] == nil then
				db[key] = value
			end
		end
		db.savedCVars = db.savedCVars or {}
		self:UnregisterEvent("ADDON_LOADED")
	elseif event == "PLAYER_LOGIN" then
		-- If the game closed or reloaded while photo mode was on, put the names back.
		if db.active or next(db.savedCVars) then
			RestoreCVars()
			db.active = false
		end
		BuildSettings()
	elseif event == "PLAYER_REGEN_ENABLED" then
		self:UnregisterEvent("PLAYER_REGEN_ENABLED")
		if pendingToggle then
			pendingToggle = false
			WoWPhotographer_Toggle()
		end
	end
end)

-- Slash commands -----------------------------------------------------------------

SLASH_WOWPHOTOGRAPHER1 = "/wowphoto"
SLASH_WOWPHOTOGRAPHER2 = "/wphoto"
SlashCmdList.WOWPHOTOGRAPHER = function(msg)
	msg = strlower(strtrim(msg or ""))
	if msg == "" or msg == "toggle" then
		WoWPhotographer_Toggle()
	elseif msg == "shot" or msg == "screenshot" then
		WoWPhotographer_Screenshot()
	elseif msg == "options" or msg == "config" then
		OpenOptions()
	elseif msg == "cvars" then
		-- Lists every setting photo mode controls, with its current value, for troubleshooting.
		for _, group in ipairs(GROUP_ORDER) do
			for _, name in ipairs(CVarsForGroup(group)) do
				local value = GetCVarValue(name)
				if value ~= nil then
					Print(group .. ": " .. name .. " = " .. value)
				end
			end
		end
	elseif msg == "restore" then
		ExitPhotoMode()
		Print("UI and name settings restored.")
	else
		Print("/wowphoto [toggle | shot | options | restore | cvars]")
	end
end
