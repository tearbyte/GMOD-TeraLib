
local SETTINGS_FILE = 'teralib_settings.json'
local FONT_SIZE_BASE = 18
local FONT_WEIGHT = 5000

local THEME_KEYS = {
	'background',
	'surface',
	'surfaceAlt',
	'button',
	'buttonHover',
	'accent',
	'active',
	'scrollTrack',
	'scrollGrip',
	'switchOn',
	'switchOff',
}

-- Initialize global variables
TeraLib.vgui = TeraLib.vgui or {}
TeraLib.vgui.appearance = TeraLib.vgui.appearance or {}
TeraLib.vgui.appearance.presetData = TeraLib.vgui.appearance.presetData or { presets = {} }
TeraLib.vgui.appearance.basicPresetData = {}
TeraLib.vgui.windows = TeraLib.vgui.windows or {}
TeraLib.vgui.notifications = {}
TeraLib.vgui.DEFAULT_FONT = 'TeraLibResizableFont'

-- Create font
surface.CreateFont( TeraLib.vgui.DEFAULT_FONT, {
	font = 'Roboto-Bold',
	size = TeraLib.util.ScrH( FONT_SIZE_BASE ),
	weight = FONT_WEIGHT
} )

-- Built-in preset: Sublime Text 3, also used as the default theme
local presetSublime = {
	name = 'Sublime Text 3',
	background = Color( 48, 56, 65 ),
	surface = Color( 68, 76, 85 ),
	surfaceAlt = Color( 58, 66, 75 ),
	button = Color( 90, 97, 96 ),
	buttonHover = Color( 109, 115, 121 ),
	accent = Color( 116, 190, 83 ),
	active = Color( 193, 109, 60 ),
	scrollTrack = Color( 58, 66, 75, 150 ),
	scrollGrip = Color( 80, 87, 86, 150 ),
	switchOn = Color( 7, 190, 232 ),
	switchOff = Color( 33, 41, 50 )
}

--[[
	Save colors to file
	@param colors table - { [themeKey] = Color }, missing keys keep the current value
]]--
local function saveColors( colors )

	local app = TeraLib.vgui.appearance

	app.Anim = SHUTTER
	app.presetData.cur = { Anim = app.Anim }

	for _, key in ipairs( THEME_KEYS ) do
		app[ key ] = colors[ key ] or app[ key ]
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
