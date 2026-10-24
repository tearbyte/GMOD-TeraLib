
local NET_NAME = 'TeraLib.playerInit.FullyInitialized'

util.AddNetworkString( NET_NAME )

local initialized = {}

net.Receive( NET_NAME, function( len, ply )

	local sid = ply:SteamID64()
	if initialized[ sid ] then return end

	initialized[ sid ] = true
	hook.Run( 'TeraLib.PlayerFullyInitialized', ply )

end )

hook.Add( 'PlayerDisconnected', 'TeraLib.playerInit.Cleanup', function( ply )
	initialized[ ply:SteamID64() ] = nil
end )

-- The listen server host doesn't get PlayerDisconnected on retry, every new connection starts here
hook.Add( 'PlayerInitialSpawn', 'TeraLib.playerInit.Reset', function( ply )
	initialized[ ply:SteamID64() ] = nil
end )
