
local NET_NAME = 'TeraLib:PlayerFullyInitialized'

util.AddNetworkString( NET_NAME )

local initialized = {}

net.Receive( NET_NAME, function( len, ply )

	if not IsValid( ply ) then return end

	local sid = ply:SteamID64()
	if initialized[ sid ] then return end

	initialized[ sid ] = true
	hook.Run( 'PlayerFullyInitialized', ply )

end )

hook.Add( 'PlayerDisconnected', 'TeraLib:PlayerInit:Cleanup', function( ply )

	if not IsValid( ply ) then return end
	initialized[ ply:SteamID64() ] = nil

end )
