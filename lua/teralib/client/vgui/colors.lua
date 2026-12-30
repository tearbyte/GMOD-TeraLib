
local LEGACY_SETTINGS_FILE = 'teralib_settings.json'
local THEMES_TABLE = 'teralib_themes'
-- Theme names can't be empty, so it never clashes with a user theme
local CURRENT_THEME_NAME = ''
local FONT_SIZE_BASE = 18
local FONT_WEIGHT = 700
-- Bundled TTF fonts only draw glyphs up to 0xFF on Linux, Arial maps to Liberation Sans there
local FONT_NAME = 'Arial'
local DEFAULT_SWITCH_STYLE = 5 -- Round with a handle
local DEFAULT_HOVER_ANIM = 1
-- Removed option, it became the defaultHover switch
local HOVER_ANIM_REMOVED = 0
local DEFAULT_HOVER_OFF = 0
local DEFAULT_CLICK_SOUND = 1
-- Percent
local ANIM_SPEED_BASE = 100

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

local STYLE_KEYS = {
	'fillStyle',
	'buttonStyle',
	'switchStyle',
	'notifyLayout',
	'anim',
	'hoverAnim',
	'defaultHover',
	'animSpeed',
	'clickSound',
	'notifyStyle',
	'fontSize',
}

local LEGACY_KEYS = {
	base = 'background',
	secondBase = 'surface',
	base2 = 'surface',
	base3 = 'surfaceAlt',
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

local sizedFonts = {}

function TeraLib.vgui.GetFontSize( size )
	return TeraLib.util.ScrH( size * ( TeraLib.vgui.appearance.fontSize or FONT_SIZE_BASE ) / FONT_SIZE_BASE )
end

function TeraLib.vgui.GetAnimTime( seconds )
	return seconds * ANIM_SPEED_BASE / ( TeraLib.vgui.appearance.animSpeed or ANIM_SPEED_BASE )
end

function TeraLib.vgui.CreateFonts()

	surface.CreateFont( TeraLib.vgui.DEFAULT_FONT, {
		font = FONT_NAME,
		size = TeraLib.vgui.GetFontSize( FONT_SIZE_BASE ),
		weight = FONT_WEIGHT,
		-- Cyrillic, otherwise Windows draws it with a fallback font
		extended = true,
	} )
	TeraLib.util.ClearWrapCache( TeraLib.vgui.DEFAULT_FONT )
	table.Empty( sizedFonts )

end

TeraLib.vgui.CreateFonts()

function TeraLib.vgui.GetFont( size )

	local name = sizedFonts[ size ]
	if name then return name end

	name = TeraLib.vgui.DEFAULT_FONT .. size
	surface.CreateFont( name, { font = FONT_NAME, size = TeraLib.vgui.GetFontSize( size ), weight = FONT_WEIGHT, extended = true } )
	TeraLib.util.ClearWrapCache( name )
	sizedFonts[ size ] = name

	return name

end

hook.Add( 'OnScreenSizeChanged', 'TeraLib.vgui.ResetFonts', TeraLib.vgui.CreateFonts )

-- Also the default theme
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
	switchStyle = DEFAULT_SWITCH_STYLE,
	notifyLayout = TeraLib.notify.LAYOUT_CENTER,
	anim = SHUTTER,
	hoverAnim = DEFAULT_HOVER_ANIM,
	defaultHover = DEFAULT_HOVER_OFF,
	animSpeed = ANIM_SPEED_BASE,
	clickSound = DEFAULT_CLICK_SOUND,
	notifyStyle = TeraLib.notify.STYLE_AUTO,
	fontSize = FONT_SIZE_BASE,
}

local themesDB = TeraLib.db:Get( TeraLib.db.BUILTIN_SQLITE )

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

local function rowToTheme( row )

	local theme = { name = row.name }

	for _, key in ipairs( THEME_KEYS ) do
		local default = presetSublime[ key ]
		theme[ key ] = row[ key ] and string.ToColor( row[ key ] ) or Color( default.r, default.g, default.b, default.a )
	end

	for _, key in ipairs( STYLE_KEYS ) do
		theme[ key ] = tonumber( row[ key ] ) or presetSublime[ key ]
	end

	if theme.hoverAnim == HOVER_ANIM_REMOVED then theme.hoverAnim = DEFAULT_HOVER_ANIM end

	return theme

end

local function migrateLegacyTheme( legacy )

	local theme = {}
	for key, value in pairs( legacy ) do
		local camelKey = key:sub( 1, 1 ):lower() .. key:sub( 2 )
		theme[ LEGACY_KEYS[ camelKey ] or camelKey ] = value
	end

	return theme

end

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

local function applyThemeRows( rows )

	local app = TeraLib.vgui.appearance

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

	TeraLib.vgui.CreateFonts()

end

local function saveColors( colors, callback )

	local app = TeraLib.vgui.appearance

	for _, key in ipairs( THEME_KEYS ) do
		app[ key ] = colors[ key ] or app[ key ]
	end

	for _, key in ipairs( STYLE_KEYS ) do
		app[ key ] = colors[ key ] or app[ key ]
	end

	TeraLib.vgui.CreateFonts()

	local tr = themesDB:CreateTransaction()
	tr:AddQuery( 'DELETE FROM ' .. THEMES_TABLE )
	writeTheme( tr, CURRENT_THEME_NAME, app )
	for name, theme in pairs( app.presetData.presets ) do
		writeTheme( tr, name, theme )
	end

	tr:Start( callback )

end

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
