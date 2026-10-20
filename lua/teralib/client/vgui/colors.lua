
local SETTINGS_FILE = 'teralib_settings.json'
local FONT_SIZE_BASE = 18
local FONT_WEIGHT = 700
-- A system font: on Linux fontconfig maps Arial to the metric-compatible Liberation Sans.
-- Bundled TTF fonts are avoided, the Linux client only draws their glyphs up to 0xFF, so Cyrillic fell back to another font
local FONT_NAME = 'Arial'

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
	'notifyError',
	'notifyHint',
	'notifyUndo',
	'notifyCleanup',
}

-- Non-color theme settings, saved and loaded together with the colors
local STYLE_KEYS = {
	'fillStyle',
	'buttonStyle',
	'notifyLayout',
}

TeraLib.vgui = TeraLib.vgui or {}
TeraLib.vgui.appearance = TeraLib.vgui.appearance or {}
TeraLib.vgui.appearance.presetData = TeraLib.vgui.appearance.presetData or { presets = {} }
TeraLib.vgui.appearance.basicPresetData = {}
TeraLib.vgui.windows = TeraLib.vgui.windows or {}
TeraLib.vgui.DEFAULT_FONT = 'TeraLibResizableFont'
TeraLib.vgui.THEME_STYLE_KEYS = STYLE_KEYS

surface.CreateFont( TeraLib.vgui.DEFAULT_FONT, {
	font = FONT_NAME,
	size = TeraLib.util.ScrH( FONT_SIZE_BASE ),
	weight = FONT_WEIGHT,
	-- Glyphs outside Latin-1, Cyrillic included, otherwise Windows draws them with a fallback font
	extended = true,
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
	switchOff = Color( 33, 41, 50 ),
	notifyError = Color( 220, 70, 70 ),
	notifyHint = Color( 70, 150, 230 ),
	notifyUndo = Color( 230, 170, 50 ),
	notifyCleanup = Color( 150, 150, 150 ),
	fillStyle = FILL_BLOCKS,
	buttonStyle = BASIC,
	notifyLayout = TeraLib.notify.LAYOUT_CENTER,
}

--[[
	Save colors to file
	@param colors table - { [themeKey] = Color }, missing keys keep the current value
]]--
local function saveColors( colors )

	local app = TeraLib.vgui.appearance

	app.anim = SHUTTER
	app.presetData.cur = { anim = app.anim }

	for _, key in ipairs( THEME_KEYS ) do
		app[ key ] = colors[ key ] or app[ key ]
		app.presetData.cur[ key ] = app[ key ]
	end

	for _, key in ipairs( STYLE_KEYS ) do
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
	app.anim = SHUTTER

	-- Default styles, also from the Sublime Text 3 theme
	for _, key in ipairs( STYLE_KEYS ) do
		app[ key ] = presetSublime[ key ]
	end

	-- Load from file if it exists
	if not file.Exists( SETTINGS_FILE, 'DATA' ) then return end

	local data = util.JSONToTable( file.Read( SETTINGS_FILE, 'DATA' ) )
	if not data then return end

	for _, key in ipairs( THEME_KEYS ) do
		app[ key ] = data.cur[ key ] or app[ key ]
	end
	for _, key in ipairs( STYLE_KEYS ) do
		app[ key ] = data.cur[ key ] or app[ key ]
	end
	app.presetData = data

end

table.insert( TeraLib.vgui.appearance.basicPresetData, presetSublime )

TeraLib.vgui.SaveColors = saveColors
TeraLib.vgui.ReloadColors = reloadColors
