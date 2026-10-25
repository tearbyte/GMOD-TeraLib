
local PANEL = {}

function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.image then self:SetImage( data.image ) end
	if data.material then self:SetMaterial( data.material ) end

end

vgui.Register( 'TeraLibImage', PANEL, 'DImage' )
