
TeraLib.net = {}

--[[
	Send the started net message.
	@param target Player|table|function|nil - player, list of players, filter function( ply ) or nil for everyone
]]--
function TeraLib.net.SendTo( target )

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
