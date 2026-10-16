local SETTINGS_FILE = 'teralib_settings.json'
local FONT_SIZE_BASE = 18
local FONT_WEIGHT = 5000

-- Initialize global variables
TeraLib.vgui = TeraLib.vgui or {}
TeraLib.vgui.appearance = TeraLib.vgui.appearance or {}
TeraLib.vgui.appearance.PresetData = TeraLib.vgui.appearance.PresetData or { presets = {} }
TeraLib.vgui.appearance.BasicPresetData = {}
TeraLib.vgui.windows = TeraLib.vgui.windows or {}
TeraLib.vgui.Notifications = {}

-- Create font
surface.CreateFont('TeraLibResizableFont', {
	font = 'Roboto-Bold',
	size = TeraLib.util.ScrH( FONT_SIZE_BASE ),
	weight = FONT_WEIGHT
})

--[[
	Save colors to file
	@param base - base color
	@param base2 - second base color
	@param btn - button color
	@param hover - hover color
	@param frac - fraction color
	@param scrp - scroll panel color
	@param scrh - scroll grip color
	@param sel - selection color
	@param en - enabled state color
	@param dis - disabled state color
]]--
local function saveColors( base, base2, btn, hover, frac, scrp, scrh, sel, en, dis )

	local app = TeraLib.vgui.appearance

	app.Base = base or app.Base
	app.SecondBase = base2 or app.SecondBase
	app.ButtonColor = btn or app.ButtonColor
	app.Hover = hover or app.Hover
	app.Fraction = frac or app.Fraction
	app.ScrollPanelColor = scrp or app.ScrollPanelColor
	app.ScrollHead = scrh or app.ScrollHead
	app.Selection = sel or app.Selection
	app.Enable = en or app.Enable
	app.Disable = dis or app.Disable
	app.Anim = SHUTTER

	app.PresetData.cur = {
		Base = app.Base,
		SecondBase = app.SecondBase,
		ButtonColor = app.ButtonColor,
		Hover = app.Hover,
		Fraction = app.Fraction,
		ScrollPanelColor = app.ScrollPanelColor,
		ScrollHead = app.ScrollHead,
		Selection = app.Selection,
		Enable = app.Enable,
		Disable = app.Disable,
		Anim = app.Anim
	}

	file.Write(SETTINGS_FILE, util.TableToJSON(app.PresetData, true))

end

--[[
	Load colors from file or set defaults
]]--
local function reloadColors()

	local app = TeraLib.vgui.appearance

	-- Default colors (Sublime Text 3 theme)
	app.Base = Color( 48, 56, 65 )
	app.SecondBase = Color( 68, 76, 85 )
	app.ButtonColor = Color( 90, 97, 96 )
	app.Hover = Color( 109, 115, 121 )
	app.Fraction = Color( 116, 190, 83 )
	app.ScrollPanelColor = Color( 58, 66, 75, 150 )
	app.ScrollHead = Color( 80, 87, 86, 150 )
	app.Selection = Color( 193, 109, 60 )
	app.Enable = Color( 7, 190, 232 )
	app.Disable = Color( 119, 23, 23 )
	app.Anim = SHUTTER

	-- Load from file if it exists
	if not file.Exists(SETTINGS_FILE, 'DATA') then return end

	local data = util.JSONToTable(file.Read(SETTINGS_FILE, 'DATA'))
	if not data then return end

	app.Base = data.cur.Base or app.Base
	app.SecondBase = data.cur.SecondBase or app.SecondBase
	app.ButtonColor = data.cur.ButtonColor or app.ButtonColor
	app.Hover = data.cur.Hover or app.Hover
	app.Fraction = data.cur.Fraction or app.Fraction
	app.ScrollPanelColor = data.cur.ScrollPanelColor or app.ScrollPanelColor
	app.ScrollHead = data.cur.ScrollHead or app.ScrollHead
	app.Selection = data.cur.Selection or app.Selection
	app.Enable = data.cur.Enable or app.Enable
	app.Disable = data.cur.Disable or app.Disable
	app.PresetData = data

end

-- Built-in preset: Sublime Text 3
local presetSublime = {
	name = 'Sublime Text 3',
	Base = Color(48, 56, 65),
	SecondBase = Color(68, 76, 85),
	ButtonColor = Color(90, 97, 96),
	Hover = Color(109, 115, 121),
	Fraction = Color(116, 190, 83),
	ScrollPanelColor = Color(58, 66, 75, 150),
	ScrollHead = Color(80, 87, 86, 150),
	Selection = Color(193, 109, 60),
	Enable = Color(7, 190, 232),
	Disable = Color(33, 41, 50)
}

table.insert( TeraLib.vgui.appearance.BasicPresetData, presetSublime )

-- Export functions
TeraLib.vgui.SaveColors = saveColors
TeraLib.vgui.ReloadColors = reloadColors
