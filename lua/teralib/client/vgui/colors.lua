
local LEGACY_SETTINGS_FILE = 'teralib_settings.json'
local THEMES_TABLE = 'teralib_themes'
-- Row of the theme in use, theme names can't be empty so it never clashes with a user theme
local CURRENT_THEME_NAME = ''
local FONT_SIZE_BASE = 18
local FONT_WEIGHT = 700
-- A system font: on Linux fontconfig maps Arial to the metric-compatible Liberation Sans.
-- Bundled TTF fonts are avoided, the Linux client only draws their glyphs up to 0xFF, so Cyrillic fell back to another font
local FONT_NAME = 'Arial'

local THEME_KEYS = {
	'background',
	'surface',
	'surfaceAlt',
	'text',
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

-- Theme keys of legacy settings files. The oldest files have them in PascalCase, they are matched with the first letter lowered
local LEGACY_KEYS = {
	base = 'background',
	secondBase = 'surface',
	buttonColor = 'button',
	hover = 'buttonHover',
	fraction = 'accent',
	selection = 'active',
	scrollPanelColor = 'scrollTrack',
	scrollHead = 'scrollGrip',
	enable = 'switchOn',
	disable = 'switchOff',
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
	text = Color( 220, 220, 220 ),
	button = Color( 90, 97, 96 ),
	buttonHover = Color( 109, 115, 121 ),
	accent = Color( 116, 190, 83 ),
	active = Color( 193, 109, 60 ),
	scrollTrack = Color( 58, 66, 75, 150 ),
	scrollGrip = Color( 80, 87, 86, 150 ),
	switchOn = Color( 7, 190, 232 ),
	switchOff = Color( 150, 0, 0 ),
	notifyError = Color( 220, 70, 70 ),
	notifyHint = Color( 70, 150, 230 ),
	notifyUndo = Color( 230, 170, 50 ),
	notifyCleanup = Color( 150, 150, 150 ),
	fillStyle = FILL_BLOCKS,
	buttonStyle = BASIC,
	notifyLayout = TeraLib.notify.LAYOUT_CENTER,
}

-- Built-in SQLite instance, cl.db
local themesDB = TeraLib.db:Get( TeraLib.db.BUILTIN_SQLITE )

--[[
	Create the themes table and add the columns of theme keys it doesn't have yet,
	so keys added in newer versions read as NULL in old rows
	@param callback function
]]--
local function createThemesTable( callback )

	themesDB:MakeTable( THEMES_TABLE, { { name = 'name', type = 'TEXT', primarykey = true } }, true )

	themesDB:Query( 'PRAGMA table_info( ' .. THEMES_TABLE .. ' )', {}, function( columns )
		local existing = {}
		for _, column in ipairs( columns ) do
			existing[ column.name ] = true
		end

		local tr = themesDB:CreateTransaction()

		for _, key in ipairs( THEME_KEYS ) do
			if existing[ key ] then continue end
			tr:AddQuery( 'ALTER TABLE ' .. THEMES_TABLE .. ' ADD COLUMN ' .. key .. ' TEXT' )
		end

		for _, key in ipairs( STYLE_KEYS ) do
			if existing[ key ] then continue end
			tr:AddQuery( 'ALTER TABLE ' .. THEMES_TABLE .. ' ADD COLUMN ' .. key .. ' INTEGER' )
		end

		tr:Start( callback )
	end )

end

--[[
	Add a theme row to a transaction, keys missing in the theme are written as NULL
	@param tr table - transaction from CreateTransaction
	@param name string
	@param theme table - { [themeKey] = Color, [styleKey] = number }
]]--
local function writeTheme( tr, name, theme )

	local columns, values = { 'name' }, { name }

	for _, key in ipairs( THEME_KEYS ) do
		if theme[ key ] == nil then continue end
		columns[ #columns + 1 ] = key
		values[ #values + 1 ] = string.FromColor( theme[ key ] )
	end

	for _, key in ipairs( STYLE_KEYS ) do
		if theme[ key ] == nil then continue end
		columns[ #columns + 1 ] = key
		values[ #values + 1 ] = tonumber( theme[ key ] )
	end

	local placeholders = string.rep( '?, ', #values - 1 ) .. '?'
	tr:AddQuery( 'INSERT OR REPLACE INTO ' .. THEMES_TABLE .. ' ( ' .. table.concat( columns, ', ' ) .. ' ) VALUES ( ' .. placeholders .. ' )', values )

end

--[[
	Build a theme from a table row, NULL values get the defaults of the Sublime Text 3 theme
	@param row table
	@return table
]]--
local function rowToTheme( row )

	local theme = { name = row.name }

	for _, key in ipairs( THEME_KEYS ) do
		local default = presetSublime[ key ]
		theme[ key ] = row[ key ] and string.ToColor( row[ key ] ) or Color( default.r, default.g, default.b, default.a )
	end

	for _, key in ipairs( STYLE_KEYS ) do
		theme[ key ] = tonumber( row[ key ] ) or presetSublime[ key ]
	end

	return theme

end

--[[
	Rename the keys of a theme from a legacy settings file to the current ones
	@param legacy table
	@return table
]]--
local function migrateLegacyTheme( legacy )

	local theme = {}
	for key, value in pairs( legacy ) do
		local camelKey = key:sub( 1, 1 ):lower() .. key:sub( 2 )
		theme[ LEGACY_KEYS[ camelKey ] or camelKey ] = value
	end

	return theme

end

--[[
	Move the current and user themes from the legacy settings file to the themes table.
	The file is deleted only after a successful transaction, otherwise it is tried again on the next load
	@param callback function
]]--
local function migrateLegacyFile( callback )

	if not file.Exists( LEGACY_SETTINGS_FILE, 'DATA' ) then return callback() end

	local data = util.JSONToTable( file.Read( LEGACY_SETTINGS_FILE, 'DATA' ) )
	if not data then return callback() end

	local tr = themesDB:CreateTransaction()
	writeTheme( tr, CURRENT_THEME_NAME, migrateLegacyTheme( data.cur ) )
	for name, theme in pairs( data.presets ) do
		writeTheme( tr, tostring( name ), migrateLegacyTheme( theme ) )
	end

	tr:Start( function( _, err )
		if err then return callback() end

		file.Delete( LEGACY_SETTINGS_FILE )
		TeraLib.logger:Info( 'vgui', 'Themes are moved from %s to the %s table', LEGACY_SETTINGS_FILE, THEMES_TABLE )
		callback()
	end )

end

--[[
	Apply the rows of the themes table: the current theme to TeraLib.vgui.appearance, the rest as user themes
	@param rows table
]]--
local function applyThemeRows( rows )

	local app = TeraLib.vgui.appearance

	app.anim = SHUTTER
	app.presetData = { presets = {} }

	local current = {}
	for _, row in ipairs( rows ) do
		if row.name == CURRENT_THEME_NAME then
			current = row
			continue
		end

		app.presetData.presets[ row.name ] = rowToTheme( row )
	end

	local theme = rowToTheme( current )

	for _, key in ipairs( THEME_KEYS ) do
		app[ key ] = theme[ key ]
	end

	for _, key in ipairs( STYLE_KEYS ) do
		app[ key ] = theme[ key ]
	end

end

--[[
	Apply colors and save them with the user themes to the themes table
	@param colors table - { [themeKey] = Color }, missing keys keep the current value
	@param callback function|nil - callback( results, err ) once saved
]]--
local function saveColors( colors, callback )

	local app = TeraLib.vgui.appearance

	app.anim = SHUTTER

	for _, key in ipairs( THEME_KEYS ) do
		app[ key ] = colors[ key ] or app[ key ]
	end

	for _, key in ipairs( STYLE_KEYS ) do
		app[ key ] = colors[ key ] or app[ key ]
	end

	local tr = themesDB:CreateTransaction()
	tr:AddQuery( 'DELETE FROM ' .. THEMES_TABLE )
	writeTheme( tr, CURRENT_THEME_NAME, app )
	for name, theme in pairs( app.presetData.presets ) do
		writeTheme( tr, name, theme )
	end

	tr:Start( callback )

end

--[[
	Load colors and user themes from the themes table, the current theme defaults to Sublime Text 3.
	Creates or updates the table and migrates a legacy settings file first
	@param callback function|nil - called once the colors are loaded
]]--
local function reloadColors( callback )

	createThemesTable( function()
		migrateLegacyFile( function()
			themesDB:Query( 'SELECT * FROM ' .. THEMES_TABLE, {}, function( rows )
				applyThemeRows( rows )
				if callback then callback() end
			end )
		end )
	end )

end

table.insert( TeraLib.vgui.appearance.basicPresetData, presetSublime )

TeraLib.vgui.SaveColors = saveColors
TeraLib.vgui.ReloadColors = reloadColors
