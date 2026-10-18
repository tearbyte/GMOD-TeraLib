
--[[
	Create a component with data.parent as parent and configure it via SetupFromData.
	@param class string - registered VGUI class name
	@param data table - creation parameters
	@return Panel
]]--
local function createFromData( class, data )

	local panel = vgui.Create( class, data.parent )
	panel:SetupFromData( data )
	return panel

end

--[[
	Component wrappers: TeraLib.vgui.<Name>( data ) creates TeraLib<Name>,
	see SetupFromData of each component for the data fields.
]]--
function TeraLib.vgui.Label( data )
	return createFromData( 'TeraLibLabel', data )
end

function TeraLib.vgui.Image( data )
	return createFromData( 'TeraLibImage', data )
end

function TeraLib.vgui.ColorableButton( data )
	return createFromData( 'TeraLibColorableButton', data )
end

function TeraLib.vgui.Switch( data )
	return createFromData( 'TeraLibSwitch', data )
end

function TeraLib.vgui.ScrollPanel( data )
	return createFromData( 'TeraLibScrollPanel', data )
end

function TeraLib.vgui.ComboBox( data )
	return createFromData( 'TeraLibComboBox', data )
end

function TeraLib.vgui.TextEntry( data )
	return createFromData( 'TeraLibTextEntry', data )
end

function TeraLib.vgui.ListView( data )
	return createFromData( 'TeraLibListView', data )
end

function TeraLib.vgui.PropertySheetVertical( data )
	return createFromData( 'TeraLibPropertySheetVertical', data )
end

-- Returns the workspace, not the frame itself
function TeraLib.vgui.Window( data )
	return createFromData( 'TeraLibWindow', data ):GetWorkspace()
end

-- All fields are optional, so data can be omitted
function TeraLib.vgui.PoweredBy( data )
	return createFromData( 'TeraLibPoweredBy', data or {} )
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
