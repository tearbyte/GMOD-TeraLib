
local NET_NAME = 'TeraLib.playerInit.FullyInitialized'

hook.Add( 'InitPostEntity', 'TeraLib.playerInit.Notify', function()

	net.Start( NET_NAME )
	net.SendToServer()

end )
