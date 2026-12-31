
local function loadModule( path, client )

	if CLIENT and not client then return end
	if SERVER and client then AddCSLuaFile( 'teralib/' .. path .. '.lua' ) end
	if SERVER and path:find( 'client' ) then return end
	include( 'teralib/' .. path .. '.lua' )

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
	'vgui/teralib_slider',
	'vgui/teralib_category',
	'vgui/teralib_listview',
	'vgui/teralib_propertysheetvertical',
	'vgui/teralib_window',
	'vgui/teralib_poweredby',
	'vgui/wrappers',
	'ui/settings',
	'ui/notifications',
	'vgui',
	'player_init',
}

local SERVER_MODULES = {
	'net',
	'player_init'
}

local SHARED_MODULES = {
	'logger',
	'lang',
	'enums',
	'rand',
	'ghosts',
	'db',
	'notify'
}

TeraLib = {}
TeraLib.WORKSHOP_ID = '3013984464'

function TeraLib.PrintLoad( str )
	print( '| ' .. str )
end

local READY_HOOKS = {
	loaded = 'TeraLib.Loaded',
	rand = 'TeraLib.rand.Ready',
	ghosts = 'TeraLib.ghosts.Ready',
	lang = 'TeraLib.lang.Ready',
	db = 'TeraLib.db.Ready',
	util = 'TeraLib.util.Ready',
	vgui = 'TeraLib.vgui.Ready',
}

local readyPhases = {}

local function getReadyHook( phase )
	return READY_HOOKS[ phase ] or 'TeraLib.Ready.' .. phase
end

function TeraLib.IsReady( phase )
	return readyPhases[ phase ] == true
end

-- Calls fn right away for a reached phase and stays subscribed: vgui is reached again on every reload
function TeraLib.OnReady( phase, id, fn )

	hook.Add( getReadyHook( phase ), id, fn )
	if readyPhases[ phase ] then fn() end

end

function TeraLib.SetReady( phase )

	readyPhases[ phase ] = true
	hook.Run( getReadyHook( phase ) )

end

print( '/ TeraLib Loading' )

TeraLib.PrintLoad( 'Loading SHARED files...' )
for _, v in ipairs( SHARED_MODULES ) do

	TeraLib.PrintLoad( v .. '.lua' )
	loadModule( v, true )

end

if SERVER then

	-- On a listen server the Workshop copy would replace the local one of the host
	if game.IsDedicated() then resource.AddWorkshop( TeraLib.WORKSHOP_ID ) end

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

print( '\\ TeraLib ready!' )

TeraLib.SetReady( 'loaded' )
