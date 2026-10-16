
local function loadModule(path, client)
	if CLIENT and not client then return end
	if SERVER and client then AddCSLuaFile( 'teralib/' .. path .. '.lua' ) end
	if SERVER and path:find('client') then return end
	include( 'teralib/' .. path .. '.lua' )
end

local function ljust(str, length, padChar)
	padChar = padChar or ' '
	return str .. string.rep(padChar, math.max(0, length - #str))
end

local clientModules = {
	'globals',
	'net',
	'util',
	'draw',
	'vgui/colors',
	'vgui/teralib_label',
	'vgui/teralib_image',
	'vgui/teralib_colorablebutton',
	'vgui/teralib_switch',
	'vgui/teralib_combobox',
	'vgui/teralib_scrollpanel',
	'vgui/teralib_textentry',
	'vgui/teralib_listview',
	'vgui/teralib_propertysheetvertical',
	'vgui/teralib_window',
	'vgui/teralib_poweredby',
	'vgui/wrappers',
	'ui/settings',
	'vgui',
	'player_init',
}

local serverModules = {
	'globals',
	'net',
	'db',
	'player_init',
}

local sharedModules = {
	'lang',
	'enums',
	'tables',
	'util',
	'logger',
}

TeraLib = {}

function TeraLib.PrintLoad( str )
	print( '| ' .. ljust( str, 50 ) .. '|' )
end

print( '/¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯ TeraLib Loading ¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯\\')

TeraLib.PrintLoad( 'Loading SHARED files...' )
for k, v in ipairs( sharedModules ) do
	TeraLib.PrintLoad( v .. '.lua' )
	loadModule( v, true )
end

if SERVER then
	resource.AddWorkshop( '3013984464' )

	TeraLib.PrintLoad( '' )

	TeraLib.PrintLoad( 'Loading SERVERSIDE files...' )

	for k, v in ipairs( serverModules ) do
		TeraLib.PrintLoad( 'server/' .. v .. '.lua' )
		loadModule( 'server/' .. v, false )
	end
end

TeraLib.PrintLoad( '' )

TeraLib.PrintLoad( ( CLIENT and 'Loading' or 'Sending' ) .. ' CLIENTSIDE files...' )
for k, v in ipairs( clientModules ) do
	TeraLib.PrintLoad( 'client/' .. v .. '.lua' )
	loadModule( 'client/' .. v, true )
end

print( '\\_________________ TeraLib ready! __________________/')

hook.Run( 'TeraLib.Loaded' )