
local function createFromData( class, data )

	local panel = vgui.Create( class, data.parent )
	panel:SetupFromData( data )
	return panel

end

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

function TeraLib.vgui.Slider( data )
	return createFromData( 'TeraLibSlider', data )
end

function TeraLib.vgui.Category( data )
	return createFromData( 'TeraLibCategory', data )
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

function TeraLib.vgui.PoweredBy( data )
	return createFromData( 'TeraLibPoweredBy', data or {} )
end
