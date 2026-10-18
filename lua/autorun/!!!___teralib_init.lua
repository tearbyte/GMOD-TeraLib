
local LOAD_LINE_WIDTH = 50

local function loadModule( path, client )

	if CLIENT and not client then return end
	if SERVER and client then AddCSLuaFile( 'teralib/' .. path .. '.lua' ) end
	if SERVER and path:find( 'client' ) then return end
	include( 'teralib/' .. path .. '.lua' )

end

local function ljust( str, length, padChar )

	padChar = padChar or ' '
	return str .. string.rep( padChar, math.max( 0, length - #str ) )

end

local CLIENT_MODULES = {
	'util',
	'draw',
	'vgui/colors',
	'vgui/base',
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

local SERVER_MODULES = {
	'db',
	'player_init'
}

local SHARED_MODULES = {
	'lang',
	'enums',
	'logger'
}

TeraLib = {}
TeraLib.WORKSHOP_ID = '3013984464'

function TeraLib.PrintLoad( str )
	print( '| ' .. ljust( str, LOAD_LINE_WIDTH ) .. '|' )
end

local READY_HOOKS = {
	loaded = 'TeraLib.Loaded',
	lang = 'TeraLib.lang.Ready',
	util = 'TeraLib.util.Ready',
	vgui = 'TeraLib.vgui.Ready',
}

local readyPhases = {}

function TeraLib.IsReady( phase )
	return readyPhases[ phase ] == true
end

-- Calls fn right away if the phase is already reached, so subscribers don't depend on autorun load order.
-- Stays subscribed, because some phases (vgui) are reached again on every reload
function TeraLib.OnReady( phase, id, fn )

	hook.Add( READY_HOOKS[ phase ], id, fn )
	if readyPhases[ phase ] then fn() end

end

function TeraLib.SetReady( phase )

	readyPhases[ phase ] = true
	hook.Run( READY_HOOKS[ phase ] )

end

print( '/¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯ TeraLib Loading ¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯¯\\' )

TeraLib.PrintLoad( 'Loading SHARED files...' )
for _, v in ipairs( SHARED_MODULES ) do

	TeraLib.PrintLoad( v .. '.lua' )
	loadModule( v, true )

end

if SERVER then

	resource.AddWorkshop( TeraLib.WORKSHOP_ID )

	TeraLib.PrintLoad( '' )

	TeraLib.PrintLoad( 'Loading SERVERSIDE files...' )

	for _, v in ipairs( SERVER_MODULES ) do
		TeraLib.PrintLoad( 'server/' .. v .. '.lua' )
		loadModule( 'server/' .. v, false )
	end

end

TeraLib.PrintLoad( '' )

TeraLib.PrintLoad( ( CLIENT and 'Loading' or 'Sending' ) .. ' CLIENTSIDE files...' )
for _, v in ipairs( CLIENT_MODULES ) do

	TeraLib.PrintLoad( 'client/' .. v .. '.lua' )
	loadModule( 'client/' .. v, true )

end

print( '\\_________________ TeraLib ready! __________________/' )

TeraLib.SetReady( 'loaded' )
