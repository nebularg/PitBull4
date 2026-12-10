
local PitBull4 = _G.PitBull4
local L = PitBull4.L
local IsValueAccessible = PitBull4.Compat.IsValueAccessible

local EXAMPLE_VALUE = 0.6
local PowerBarColor = _G.PowerBarColor

local PitBull4_PowerBar = PitBull4:NewModule("PowerBar")

PitBull4_PowerBar:SetModuleType("bar")
PitBull4_PowerBar:SetName(L["Power bar"])
PitBull4_PowerBar:SetDescription(L["Show a bar for your primary resource."])
PitBull4_PowerBar.allow_animations = true
PitBull4_PowerBar:SetDefaults({
	position = 2,
	hide_no_mana = false,
	hide_no_power = false,
	use_atlas = false,
})

local units_to_update = {}
-- Blizzard maps numeric power IDs and their string tokens to the same color table.
local token_by_color = {}
for token, info in pairs(PowerBarColor) do
	if type(token) == "string" then
		token_by_color[info] = token
	end
end

local timerFrame = CreateFrame("Frame")
timerFrame:Hide()

local function to_safe_number(value)
	if not IsValueAccessible(value) then
		return nil
	end
	if type(value) == "number" then
		return value
	elseif type(value) == "string" then
		return tonumber(value)
	end
end

function PitBull4_PowerBar:OnEnable()
	self:RegisterEvent("UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT")
	self:RegisterEvent("UNIT_POWER_FREQUENT")
	self:RegisterEvent("UNIT_MAXPOWER", "UNIT_POWER_FREQUENT")
	self:RegisterEvent("UNIT_DISPLAYPOWER")
	self:RegisterEvent("PLAYER_ENTERING_WORLD")
	self:RegisterEvent("UNIT_POWER_BAR_SHOW", "UNIT_DISPLAYPOWER")
	self:RegisterEvent("UNIT_POWER_BAR_HIDE", "UNIT_DISPLAYPOWER")

	timerFrame:Show()
end

function PitBull4_PowerBar:OnDisable()
	timerFrame:Hide()
end

timerFrame:SetScript("OnUpdate", function()
	if next(units_to_update) then
		for frame in PitBull4:IterateFrames() do
			local unit = frame.best_unit or frame.unit
			if unit and units_to_update[unit] then
				PitBull4_PowerBar:Update(frame)
			end
		end
		wipe(units_to_update)
	end
end)

local function get_power_value(unit, hide_no_mana, hide_no_power)
	local ok, result = pcall(function()
		local max = to_safe_number(UnitPowerMax(unit))
		local power_type = to_safe_number(UnitPowerType(unit))

		if hide_no_mana and power_type ~= 0 then
			return nil
		elseif hide_no_power and (not max or max <= 0) then
			return nil
		end

		if not max then
			return nil
		end
		if max == 0 then
			return 0
		end

		local current = to_safe_number(UnitPower(unit))
		if not current then
			return nil
		end
		local value = current / max
		if value < 0 then
			return 0
		elseif value > 1 then
			return 1
		end
		return value
	end)
	if ok then
		return result
	end
	return nil
end

function PitBull4_PowerBar:GetValue(frame)
	if PitBull4:IsInConfigMode() then
		return EXAMPLE_VALUE
	end

	if PitBull4.HasRestrictedUnitData and PitBull4:HasRestrictedUnitData() then
		if frame.force_show then
			return EXAMPLE_VALUE
		end
		return nil
	end

	local unit = frame.best_unit or frame.unit
	local layout_db = self:GetLayoutDB(frame)
	return get_power_value(unit, layout_db.hide_no_mana, layout_db.hide_no_power)
end

function PitBull4_PowerBar:GetRawValue(frame)
	local unit = frame.best_unit or frame.unit
	if not unit then
		return nil, nil
	end
	local power_type = to_safe_number(UnitPowerType(unit))
	local layout_db = self:GetLayoutDB(frame)
	if power_type ~= nil and layout_db.hide_no_mana and power_type ~= 0 then
		return nil, nil
	end
	local maximum = UnitPowerMax(unit, power_type)
	local public_maximum = to_safe_number(maximum)
	if layout_db.hide_no_power and public_maximum ~= nil and public_maximum <= 0 then
		return nil, nil
	end
	return UnitPower(unit, power_type), maximum
end

function PitBull4_PowerBar:GetNativeValue(frame, deficit)
	local unit = frame.best_unit or frame.unit
	local curve = deficit and PitBull4.Compat.GetReverseCurve() or nil
	if unit and UnitPowerPercent and (not deficit or curve) then
		return UnitPowerPercent(unit, nil, false, curve)
	end
end

function PitBull4_PowerBar:GetExampleValue(frame)
	return EXAMPLE_VALUE
end

local function get_unit_power_type(unit)
	local power_type, token, r, g, b = UnitPowerType(unit)
	if not IsValueAccessible(token) then
		token = nil
	end
	if not IsValueAccessible(power_type) then
		power_type = nil
	end
	return power_type, token, r, g, b
end

function PitBull4_PowerBar:GetColor(frame, value)
	if PitBull4:IsInConfigMode() then
		return self:GetExampleColor(frame)
	end

	local power_type, token, r, g, b = get_unit_power_type(frame.best_unit or frame.unit)
	local info = PowerBarColor[token]
	local colors = PitBull4.PowerColors
	local color = token and colors[token]

	if not color then
		-- Some vehicles supply their own RGB instead of a recognized token.
		r, g, b = to_safe_number(r), to_safe_number(g), to_safe_number(b)
		if not (r and g and b) then
			info = PowerBarColor[power_type] or info
			if not info then
				return nil
			end
			local fallback_token = token_by_color[info]
			color = fallback_token and colors[fallback_token]
			r, g, b = info.r, info.g, info.b
		end
	end
	if color then
		r, g, b = color[1], color[2], color[3]
	end

	local atlas = self:GetLayoutDB(frame).use_atlas and info and info.atlas
	return r, g, b, nil, nil, atlas
end

function PitBull4_PowerBar:GetExampleColor(frame)
	return unpack(PitBull4.PowerColors.MANA)
end

function PitBull4_PowerBar:UNIT_POWER_FREQUENT(event, unit, power_type)
	if not IsValueAccessible(unit) or type(unit) ~= "string" then return end
	self:UpdateForUnitID(unit)
	local power_id, power_token = get_unit_power_type(unit)
	if not power_token then
		power_token = token_by_color[PowerBarColor[power_id]]
	end
	-- fix units that have a special power type but update as ENERGY
	if not PowerBarColor[power_token] then
		power_token = "ENERGY"
	end
	if not IsValueAccessible(power_type) or power_token == power_type then
		units_to_update[unit] = true
	end
end

function PitBull4_PowerBar:PLAYER_ENTERING_WORLD()
	self:UpdateAll()
end

function PitBull4_PowerBar:UNIT_DISPLAYPOWER(event, unit)
	if not IsValueAccessible(unit) or type(unit) ~= "string" then
		return
	end
	self:UpdateForUnitID(unit)
	units_to_update[unit] = true
end

PitBull4_PowerBar:SetLayoutOptionsFunction(function(self)
	local function get(info)
		return PitBull4.Options.GetLayoutDB(self)[info[#info]]
	end
	local function set(info, value)
		PitBull4.Options.GetLayoutDB(self)[info[#info]] = value
		PitBull4.Options.UpdateFrames()
	end

	return 'hide_no_mana', {
		name = L["Hide non-mana"],
		desc = L["Hides the power bar if the unit's current power is not mana."],
		type = "toggle",
		get = get,
		set = set,
	}, 'hide_no_power', {
		name = L["Hide non-power"],
		desc = L["Hides the power bar if the unit has no power."],
		type = "toggle",
		get = get,
		set = set,
	}, 'use_atlas', {
		name = L["Use power texture"],
		desc = L["Use the provided power-specific texture if available instead of the set texture."],
		type = "toggle",
		get = get,
		set = set,
	}
end)
