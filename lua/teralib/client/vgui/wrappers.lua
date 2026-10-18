
--[[
	Label wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.Label( data )

	local panel = vgui.Create( 'TeraLibLabel', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	Image wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.Image( data )

	local panel = vgui.Create( 'TeraLibImage', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	ColorableButton wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.ColorableButton( data )

	local panel = vgui.Create( 'TeraLibColorableButton', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	Switch wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.Switch( data )

	local panel = vgui.Create( 'TeraLibSwitch', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	Window wrapper
	@param data table - creation parameters
	@return Panel - created panel (workspace, not the frame itself)
]]--
function TeraLib.vgui.Window( data )

	local panel = vgui.Create( 'TeraLibWindow' )
	panel:SetupFromData( data )
	return panel:GetWorkspace()

end

--[[
	ScrollPanel wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.ScrollPanel( data )

	local panel = vgui.Create( 'TeraLibScrollPanel', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	ComboBox wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.ComboBox( data )

	local panel = vgui.Create( 'TeraLibComboBox', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	TextEntry wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.TextEntry( data )

	local panel = vgui.Create( 'TeraLibTextEntry', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	ListView wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.ListView( data )

	local panel = vgui.Create( 'TeraLibListView', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	PropertySheetVertical wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.PropertySheetVertical( data )

	local panel = vgui.Create( 'TeraLibPropertySheetVertical', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	PoweredBy wrapper
	@param data table - creation parameters
	@return Panel - created panel
]]--
function TeraLib.vgui.PoweredBy( data )

	data = data or {}
	local panel = vgui.Create( 'TeraLibPoweredBy', data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	Notification function (no wrapper needed since it returns nothing)
	@param data table - notification parameters
]]--
function TeraLib.vgui.Notify( data )
	surface.PlaySound( 'TeraLib/notify.mp3' )
end

--[[
	Remove notification by index
	@param index - notification index or name
]]--
function TeraLib.vgui.RemoveNotification( index )
	TeraLib.vgui.notifications[ index ] = nil
end