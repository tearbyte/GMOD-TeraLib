
local NET_NAME = 'TeraLib:PlayerFullyInitialized'

hook.Add( 'InitPostEntity', 'TeraLib:PlayerInit:Notify', function()

	net.Start( NET_NAME )
	net.SendToServer()

end )
