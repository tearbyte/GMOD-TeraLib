
local SETTINGS_FILE = 'teralib_settings.json'
local FONT_SIZE_BASE = 18
local FONT_WEIGHT = 5000

local THEME_KEYS = {
	'base',
	'secondBase',
	'buttonColor',
	'hover',
	'fraction',
	'scrollPanelColor',
	'scrollHead',
	'selection',
	'enable',
	'disable',
}

-- Initialize global variables
TeraLib.vgui = TeraLib.vgui or {}
TeraLib.vgui.appearance = TeraLib.vgui.appearance or {}
TeraLib.vgui.appearance.presetData = TeraLib.vgui.appearance.presetData or { presets = {} }
TeraLib.vgui.appearance.basicPresetData = {}
TeraLib.vgui.windows = TeraLib.vgui.windows or {}
TeraLib.vgui.notifications = {}

-- Create font
surface.CreateFont( 'TeraLibResizableFont', {
	font = 'Roboto-Bold',
	size = TeraLib.util.ScrH( FONT_SIZE_BASE ),
	weight = FONT_WEIGHT
} )

-- Built-in preset: Sublime Text 3, also used as the default theme
local presetSublime = {
	name = 'Sublime Text 3',
	base = Color( 48, 56, 65 ),
	secondBase = Color( 68, 76, 85 ),
	buttonColor = Color( 90, 97, 96 ),
	hover = Color( 109, 115, 121 ),
	fraction = Color( 116, 190, 83 ),
	scrollPanelColor = Color( 58, 66, 75, 150 ),
	scrollHead = Color( 80, 87, 86, 150 ),
	selection = Color( 193, 109, 60 ),
	enable = Color( 7, 190, 232 ),
	disable = Color( 33, 41, 50 )
}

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

	app.base = base or app.base
	app.secondBase = base2 or app.secondBase
	app.buttonColor = btn or app.buttonColor
	app.hover = hover or app.hover
	app.fraction = frac or app.fraction
	app.scrollPanelColor = scrp or app.scrollPanelColor
	app.scrollHead = scrh or app.scrollHead
	app.selection = sel or app.selection
	app.enable = en or app.enable
	app.disable = dis or app.disable
	app.Anim = SHUTTER

	app.presetData.cur = { Anim = app.Anim }
	for _, key in ipairs( THEME_KEYS ) do
		app.presetData.cur[ key ] = app[ key ]
	end

	file.Write( SETTINGS_FILE, util.TableToJSON( app.presetData, true ) )

end

--[[
	Load colors from file or set defaults
]]--
local function reloadColors()

	local app = TeraLib.vgui.appearance

	-- Default colors (Sublime Text 3 theme)
	for _, key in ipairs( THEME_KEYS ) do
		local color = presetSublime[ key ]
		app[ key ] = Color( color.r, color.g, color.b, color.a )
	end
	app.Anim = SHUTTER

	-- Load from file if it exists
	if not file.Exists( SETTINGS_FILE, 'DATA' ) then return end

	local data = util.JSONToTable( file.Read( SETTINGS_FILE, 'DATA' ) )
	if not data then return end

	for _, key in ipairs( THEME_KEYS ) do
		app[ key ] = data.cur[ key ] or app[ key ]
	end
	app.presetData = data

end

table.insert( TeraLib.vgui.appearance.basicPresetData, presetSublime )

-- Export functions
TeraLib.vgui.SaveColors = saveColors
TeraLib.vgui.ReloadColors = reloadColors
