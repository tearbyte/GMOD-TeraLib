
local NET_NAME = 'TeraLib.playerInit.FullyInitialized'

util.AddNetworkString( NET_NAME )

local initialized = {}

net.Receive( NET_NAME, function( len, ply )

	if not IsValid( ply ) then return end

	local sid = ply:SteamID64()
	if initialized[ sid ] then return end

	initialized[ sid ] = true
	hook.Run( 'TeraLib.PlayerFullyInitialized', ply )

end )

hook.Add( 'PlayerDisconnected', 'TeraLib.playerInit.Cleanup', function( ply )

	if not IsValid( ply ) then return end
	initialized[ ply:SteamID64() ] = nil

end )
