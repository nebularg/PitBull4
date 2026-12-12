-- Offline fixtures only; this file is never loaded by Warcraft.
local root = arg[1] or "PitBull4/"
local passed = 0

local function check(condition, message)
	assert(condition, message)
	passed = passed + 1
end

local function equal(actual, expected, message)
	check(actual == expected, message or "unexpected value")
end

local function close(actual, expected, message)
	check(type(actual) == "number" and math.abs(actual - expected) < 1e-8, message)
end

local function load_in(path, env, ...)
	local chunk, message = loadfile(path, "t", env)
	assert(chunk, message)
	return chunk(...)
end

local function read(path)
	local file = io.open(path, "rb")
	if not file then return nil end
	local text = file:read("*a")
	file:close()
	return text
end

local function fixture(project, expansion, modern)
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.WOW_PROJECT_MAINLINE, env.WOW_PROJECT_CLASSIC = 1, 2
	env.WOW_PROJECT_BURNING_CRUSADE_CLASSIC = 5
	env.WOW_PROJECT_WRATH_CLASSIC = 11
	env.WOW_PROJECT_CATACLYSM_CLASSIC, env.WOW_PROJECT_MISTS_CLASSIC = 14, 19
	env.WOW_PROJECT_CAMELOT, env.WOW_PROJECT_ID = 18, project
	env.LE_EXPANSION_CLASSIC, env.LE_EXPANSION_MISTS_OF_PANDARIA = 0, 4
	env.LE_EXPANSION_LEGION, env.LE_EXPANSION_DRAGONFLIGHT = 6, 9
	env.GetClassicExpansionLevel = function() return expansion end
	env.ClassicExpansionAtLeast = function(level) return expansion >= level end
	env.GetExpansionLevel = function() return expansion end
	env.canaccessvalue = function() return true end
	env.UnitExists = function(unit) return unit == "player" end
	-- CreateFromMixins is a native client function in the updated sources.
	env.CreateFromMixins = function(...)
		local result = {}
		for index = 1, select("#", ...) do
			for key, value in pairs(select(index, ...)) do result[key] = value end
		end
		return result
	end
	env.C_EventUtils = { IsEventValid = function(event)
		return event ~= "MAJOR_FACTION_RENOWN_LEVEL_CHANGED" or modern
	end }
	env.hook_calls = 0
	env.hooksecurefunc = function()
		env.hook_calls = env.hook_calls + 1
		error("ReputationBar attempted to hook a shared Blizzard function")
	end
	local namespace = {}
	load_in(root .. "Compat.lua", env, "PitBull4", namespace)
	env.watched = {
		name = "Test faction", reaction = 5, currentReactionThreshold = 3000,
		nextReactionThreshold = 6000, currentStanding = 3900, factionID = 72,
	}
	env.C_Reputation = {
		GetWatchedFactionData = function() return env.watched end,
		IsFactionParagon = function() return env.paragon == true end,
		GetFactionParagonInfo = function() return 1250, 1000, 1, env.reward end,
		IsMajorFaction = function() return env.major == true end,
	}
	if not modern then
		env.GetWatchedFactionInfo = function()
			local data = env.watched
			if not data then return nil end
			return data.name, data.reaction, data.currentReactionThreshold,
				data.nextReactionThreshold, data.currentStanding, data.factionID
		end
		env.MainMenuBar_UpdateExperienceBars = function() end
	end
	env.C_GossipInfo = { GetFriendshipReputation = function()
		return { friendshipFactionID = 0 }
	end }
	env.C_MajorFactions = { GetMajorFactionData = function()
		return { renownLevelThreshold = 2500 }
	end }
	local module = { enabled = true, events = {}, updates = 0 }
	for _, method in ipairs({ "SetModuleType", "SetName", "SetDescription", "SetDefaults" }) do
		module[method] = function() end
	end
	function module:SetLayoutOptionsFunction() end
	function module:IsEnabled() return self.enabled end
	function module:RegisterEvent(event, method) self.events[event] = method or event end
	function module:UpdateForUnitID(unit)
		equal(unit, "player", "only player reputation frames are refreshed")
		self.updates = self.updates + 1
		self.last_value = self:GetValue({ unit = "player" })
		self.last_color = { self:GetColor({ unit = "player" }, self.last_value) }
	end
	function module:Fire(event, ...)
		local method = self.events[event]
		if method then self[method](self, event, ...) end
	end
	env.PitBull4 = {
		Compat = namespace.Compat,
		L = setmetatable({}, { __index = function(_, key) return key end }),
		ReactionColors = { [5] = { 0.1, 0.8, 0.1 }, [8] = { 0, 0.6, 1 },
			paragon = { 0.8, 0.6, 0.1 } },
		NewModule = function(_, name)
			equal(name, "ReputationBar", "loads the application module")
			return module
		end,
	}
	return env, module
end

local function load_module(env, module)
	load_in(root .. "Modules/ReputationBar/ReputationBar.lua", env)
	if module.OnInitialize then module:OnInitialize() end
end

for _, case in ipairs({
	{ 1, 11, true }, { 18, 0, true }, { 2, 0, false }, { 5, 1, false },
	{ 11, 2, false }, { 14, 3, false }, { 19, 4, false },
}) do
	local env, module = fixture(case[1], case[2], case[3])
	load_module(env, module)
	module:OnEnable()
	equal(env.hook_calls, 0, "startup does not need a Blizzard bar manager or hook")
	equal(module.updates, 0, "initial world data is not queried early")
	module:Fire("UPDATE_FACTION")
	equal(module.updates, 0, "pre-world faction events wait for world entry")
	module:Fire("PLAYER_ENTERING_WORLD")
	equal(module.updates, 1, "world entry refreshes immediately")
	close(module.last_value, 0.3, "native/legacy reputation fraction")
	equal(module.last_color[2], 0.8, "native/legacy faction color")
	equal(module:GetValue({ unit = "target" }), nil, "other units have no reputation bar")
	env.watched.currentStanding = 4500
	module:Fire("UPDATE_FACTION")
	close(module.last_value, 0.5, "reputation gains refresh without any Blizzard bars")
	env.watched = nil
	module:Fire("UPDATE_FACTION")
	equal(module.last_value, nil, "unwatching clears the reputation value")
	equal(#module.last_color, 0, "unwatching clears the reputation color")
	env.watched = { name = "New faction", reaction = 8, currentReactionThreshold = 0,
		nextReactionThreshold = 1000, currentStanding = 200, factionID = 47 }
	module:Fire("UPDATE_FACTION")
	close(module.last_value, case[2] >= 4 and 1 or 0.2, "switching watched factions refreshes")
	equal(module.last_color[3], 1, "new faction color is applied")
	local before = module.updates
	module:Fire("PLAYER_LEAVING_WORLD")
	module:Fire("UPDATE_FACTION")
	equal(module.updates, before, "loading-screen faction events do not read world data")
	module:Fire("PLAYER_ENTERING_WORLD")
	equal(module.updates, before + 1, "world entry restores faction updates")
	before = module.updates
	module.enabled = false
	module:OnDisable()
	module:Fire("UPDATE_FACTION")
	module:Fire("PLAYER_ENTERING_WORLD")
	equal(module.updates, before, "disabled module cannot refresh through stale callbacks")
	env.PitBull4.world_ready = true
	module.enabled = true
	module:OnEnable()
	equal(module.updates, before + 1, "enabling after world entry refreshes immediately")
	before = module.updates
	module:Fire("MAJOR_FACTION_RENOWN_LEVEL_CHANGED")
	equal(module.updates, before + (case[3] and 1 or 0), "renown event follows client capability")
	if case[2] >= 6 then
		env.paragon = true
		module:Fire("UPDATE_FACTION")
		close(module.last_value, 0.25, "paragon fraction is preserved")
		equal(module.last_color[1], 0.8, "paragon color is preserved")
		env.reward = true
		module:Fire("UPDATE_FACTION")
		close(module.last_value, 1.25, "unclaimed paragon reward is preserved")
		env.paragon, env.major = false, true
		module:Fire("MAJOR_FACTION_RENOWN_LEVEL_CHANGED")
		close(module.last_value, 0.08, "renown threshold refreshes through its native event")
	end
	env.PitBull4.leaving_world = true
	module:OnDisable()
	before = module.updates
	module:OnEnable()
	equal(module.updates, before, "enabling during a loading screen waits for world entry")
	module:Fire("PLAYER_ENTERING_WORLD")
	equal(module.updates, before + 1, "event order does not depend on the core callback running first")
	equal(env.hook_calls, 0, "all reputation updates leave shared functions alone")
end

-- Execute both reported caller paths from the supplied, unchanged FrameXML.
-- Frame fixtures are intentionally narrow and do not emulate secure hooks.
local original_source_runs = 0
for index = 2, #arg do
	local client_root = arg[index]:gsub("/$", "") .. "/"
	local manager_path
	for _, relative in ipairs({
		"Blizzard_ActionBar/Shared/StatusTrackingManager.lua",
		"Blizzard_ActionBar/StatusTrackingManager.lua",
		"Blizzard_StatusTrackingBar/Shared/StatusTrackingManager.lua",
	}) do
		if read(client_root .. relative) then manager_path = client_root .. relative; break end
	end
	assert(manager_path, "missing supplied StatusTrackingManager.lua")
	local env, module = fixture(1, 11, true)
	local constants_path = manager_path:gsub("StatusTrackingManager.lua$", "StatusTrackingBarConstants.lua")
	if read(constants_path) then load_in(constants_path, env) end
	load_in(manager_path, env)
	local native_update = env.StatusTrackingManagerMixin.UpdateBarsShown
	check(type(native_update) == "function", "supplied native update method still exists")
	local manager = setmetatable({ barContainers = {}, shownBarIndices = {} },
		{ __index = env.StatusTrackingManagerMixin })
	env.StatusTrackingBarManager = manager
	load_module(env, module)
	module:OnEnable()
	module:Fire("PLAYER_ENTERING_WORLD")
	equal(manager.UpdateBarsShown, native_update, "PitBull preserves the native method")
	local before = module.updates
	local old_indices = manager.shownBarIndices
	local ok, message = pcall(manager.OnEvent, manager, "CVAR_UPDATE")
	check(ok, "original CVAR_UPDATE path failed: " .. tostring(message))
	check(manager.shownBarIndices ~= old_indices, "original native bar update executed")
	equal(module.updates, before, "CVar-only native layout updates do not trigger reputation work")
	local xml_path = client_root .. "Blizzard_OverrideActionBar/OverrideActionBar.xml"
	local xml = assert(read(xml_path), "missing supplied OverrideActionBar.xml")
	local exp_bar = assert(xml:match('<StatusBar name="%$parentExpBar"(.-)</StatusBar>'),
		"missing original override experience bar")
	local event_script = assert(exp_bar:match("<OnEvent>(.-)</OnEvent>"),
		"missing original override experience OnEvent")
	local chunk = assert(load("return function(self, event, ...) " .. event_script .. " end",
		"@" .. xml_path .. ":ExpBar_OnEvent", "t", env))
	local override_event = chunk()
	local override_bar = { text_updates = 0, TextStatusBarOnEvent = function(self)
		self.text_updates = self.text_updates + 1
	end }
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE" }) do
		old_indices = manager.shownBarIndices
		ok, message = pcall(override_event, override_bar, event)
		check(ok, "original " .. event .. " override path failed: " .. tostring(message))
		check(manager.shownBarIndices ~= old_indices, "override event reaches original native update")
	end
	old_indices = manager.shownBarIndices
	override_event(override_bar, "CVAR_UPDATE")
	equal(override_bar.text_updates, 1, "native override text handling remains intact")
	equal(manager.shownBarIndices, old_indices, "native override text event keeps its own branch")
	equal(module.updates, before, "override XP updates do not trigger reputation work")
	module:Fire("UPDATE_FACTION")
	equal(module.updates, before + 1, "reputation updates independently of native bars")
	equal(manager.UpdateBarsShown, native_update, "faction changes preserve native method identity")
	equal(env.hook_calls, 0, "original caller paths have no PitBull reputation hook")
	original_source_runs = original_source_runs + 1
end

print(string.format("Reputation bar: %d assertions passed; %d original client-source runs",
	passed, original_source_runs))
