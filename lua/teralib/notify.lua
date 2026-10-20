
--[[
	TeraLib notifications: chat messages and on-screen notifications.
	Texts are resolved on the receiving client by TeraLib.lang.Format, so every player gets them in their own language:
		'Phrase.Key' or 'Raw text'
		{ 'Phrase.Key', 'positional arg', name = 'named arg', { 'Nested.Key' } }
]]--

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

	STYLE_GMOD = 1,
	STYLE_TERALIB = 2,

	-- Position and animation of STYLE_TERALIB notifications, chosen by the player in the appearance settings
	LAYOUT_BOTTOM = 1,
	LAYOUT_SIDE = 2,
	LAYOUT_CENTER = 3,
}

if SERVER then

	util.AddNetworkString( NET_CHAT )
	util.AddNetworkString( NET_NOTIFY )
	util.AddNetworkString( NET_KILL )

	--[[
		Send the started net message.
		@param target Player|table|function|nil - player, list of players, filter function( ply ) or nil for everyone
	]]--
	local function sendTo( target )

		if target == nil then
			net.Broadcast()
			return
		end

		if not isfunction( target ) then
			net.Send( target )
			return
		end

		local recipients = {}
		for _, ply in ipairs( player.GetAll() ) do
			if not target( ply ) then continue end
			recipients[ #recipients + 1 ] = ply
		end

		net.Send( recipients )

	end

	--[[
		Print a message in the chat of the target players, chat.AddText style.
		@param target - see sendTo
		@param ... - Colors, texts and players in any order
	]]--
	function TeraLib.Chat( target, ... )

		net.Start( NET_CHAT )
		net.WriteTable( { ... } )
		sendTo( target )

	end

	--[[
		Show a notification to the target players, see the client TeraLib.Notify for data.
		@param target - see sendTo
		@param text string|table
		@param data table|nil
	]]--
	function TeraLib.Notify( target, text, data )

		net.Start( NET_NOTIFY )
		net.WriteType( text )
		net.WriteTable( data or {} )
		sendTo( target )

	end

	--[[
		Remove a progress notification of the target players.
		@param target - see sendTo
		@param id any - progress notification id
	]]--
	function TeraLib.notify.Kill( target, id )

		net.Start( NET_KILL )
		net.WriteType( id )
		sendTo( target )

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


--[[
	Print a message in the chat, chat.AddText style.
	@param ... - Colors, texts (see TeraLib.lang.Format) and players in any order
]]--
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

--[[
	Show a notification.
	@param text string|table - see TeraLib.lang.Format
	@param data table|nil - optional parameters
		- type: number - TeraLib.notify.TYPE_*, TYPE_GENERIC by default
		- length: number - seconds on screen, 5 by default. For progress: removes it after this time
		- style: number - TeraLib.notify.STYLE_*, STYLE_GMOD by default
		- sound: string|false - overrides the sound of the type or style, false for no sound
		- progress: any - id of a progress notification, shown until TeraLib.notify.Kill or length.
			Calling Notify again with the same id updates its text and fraction
		- fraction: number - progress bar fill 0..1, an endless running bar if omitted
		STYLE_TERALIB only, see TeraLib.vgui.Notify:
		- color: Color - background
		- icon: string|IMaterial - icon on the left side
		- avatar: Player|string - player or SteamID64, used when there is no icon
		- onClick: function|string - called on click, a global function path string works from the server
		- clickArgs: table - arguments for onClick
]]--
function TeraLib.Notify( text, data )

	data = data or {}
	local message = TeraLib.lang.Format( text )

	-- Progress becomes a titled notification: noTimer until Kill, or timed when a length is given
	if data.style == TeraLib.notify.STYLE_TERALIB then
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

--[[
	Remove a progress notification of any style.
	@param id any - progress notification id
]]--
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
