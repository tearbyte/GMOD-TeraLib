
--[[
	Apply the layout fields shared by every component's SetupFromData.
	@param panel Panel
	@param data table - configuration parameters
		- dockMargin: table {l, t, r, b}
		- dock: number - dock mode
		- dockPadding: table {l, t, r, b}
		- size: table {x, y}
		- pos: table {x, y}
]]--
function TeraLib.vgui.ApplyBaseData( panel, data )

	if data.dockMargin then panel:DockMargin( unpack( data.dockMargin, 1, 4 ) ) end
	if data.dock then panel:Dock( data.dock ) end
	if data.dockPadding then panel:DockPadding( unpack( data.dockPadding, 1, 4 ) ) end
	if data.size then panel:SetSize( data.size.x, data.size.y ) end
	if data.pos then panel:SetPos( data.pos.x, data.pos.y ) end

end
