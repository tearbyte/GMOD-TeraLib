
local NET_CHAT = 'TeraLib.notify.Chat'
local NET_NOTIFY = 'TeraLib.notify.Notify'
local NET_KILL = 'TeraLib.notify.Kill'

-- Values match the stock NOTIFY_* enums, which don't exist on the server
TeraLib.notify = {
	TYPE_GENERIC = 0,
	TYPE_ERROR = 1,
	TYPE_UNDO = 2,
	TYPE_HINT = 3,
	TYPE_CLEANUP = 4,

	-- The style the addon asked for, see notifyStyle of the theme
	STYLE_AUTO = 0,
	STYLE_GMOD = 1,
	STYLE_TERALIB = 2,

	LAYOUT_BOTTOM = 1,
	LAYOUT_SIDE = 2,
	LAYOUT_CENTER = 3,
}

if SERVER then

	util.AddNetworkString( NET_CHAT )
	util.AddNetworkString( NET_NOTIFY )
	util.AddNetworkString( NET_KILL )

	function TeraLib.Chat( target, ... )

		net.Start( NET_CHAT )
		net.WriteTable( { ... } )
		TeraLib.net.SendTo( target )

	end

	function TeraLib.Notify( target, text, data )

		net.Start( NET_NOTIFY )
		net.WriteType( text )
		net.WriteTable( data or {} )
		TeraLib.net.SendTo( target )

	end

	function TeraLib.notify.Kill( target, id )

		net.Start( NET_KILL )
		net.WriteType( id )
		TeraLib.net.SendTo( target )

	end

	return

end

local DEFAULT_LENGTH = 5
local GENERIC_SOUND = 'buttons/button15.wav'

local TYPE_SOUNDS = {
	[ TeraLib.notify.TYPE_GENERIC ] = GENERIC_SOUND,
	[ TeraLib.notify.TYPE_ERROR ] = 'buttons/button10.wav',
	[ TeraLib.notify.TYPE_UNDO ] = GENERIC_SOUND,
	[ TeraLib.notify.TYPE_HINT ] = GENERIC_SOUND,
	[ TeraLib.notify.TYPE_CLEANUP ] = GENERIC_SOUND,
}

function TeraLib.Chat( ... )

	local args = { ... }
	local count = select( '#', ... )

	for i = 1, count do
		local arg = args[ i ]
		if IsColor( arg ) or not ( isstring( arg ) or istable( arg ) ) then continue end
		args[ i ] = TeraLib.lang.Format( arg )
	end

	chat.AddText( unpack( args, 1, count ) )

end

function TeraLib.Notify( text, data )

	data = data or {}
	local message = TeraLib.lang.Format( text )

	local style = TeraLib.vgui.appearance.notifyStyle
	if style == TeraLib.notify.STYLE_AUTO then style = data.style end

	if style == TeraLib.notify.STYLE_TERALIB then
		TeraLib.vgui.Notify( {
			text = message,
			title = data.progress,
			delay = data.length,
			noTimer = data.progress ~= nil and data.length == nil,
			fraction = data.fraction,
			type = data.type,
			color = data.color,
			icon = data.icon,
			avatar = data.avatar,
			onClick = data.onClick,
			clickArgs = data.clickArgs,
			sound = data.sound,
		} )
		return
	end

	if data.progress == nil then
		local notifyType = data.type or TeraLib.notify.TYPE_GENERIC
		notification.AddLegacy( message, notifyType, data.length or DEFAULT_LENGTH )
		if data.sound ~= false then surface.PlaySound( data.sound or TYPE_SOUNDS[ notifyType ] ) end
		return
	end

	local id = data.progress
	notification.AddProgress( id, message, data.fraction )

	if not data.length then return end
	timer.Simple( data.length, function() notification.Kill( id ) end )

end

function TeraLib.notify.Kill( id )

	notification.Kill( id )
	TeraLib.vgui.RemoveNotification( id )

end

net.Receive( NET_CHAT, function()

	local args = net.ReadTable()
	TeraLib.Chat( unpack( args, 1, table.maxn( args ) ) )

end )

net.Receive( NET_NOTIFY, function()
	TeraLib.Notify( net.ReadType(), net.ReadTable() )
end )

net.Receive( NET_KILL, function()
	TeraLib.notify.Kill( net.ReadType() )
end )
