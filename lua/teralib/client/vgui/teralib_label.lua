
local PANEL = {}

function PANEL:Init()

	self:SetFont( TeraLib.vgui.DEFAULT_FONT )
	self:SetText( '' )

end

function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.text then self:SetText( data.text ) end
	if data.font then self:SetFont( data.font ) end
	if data.alignment then self:SetContentAlignment( data.alignment ) end

end

function PANEL:UpdateColours()
	self:SetTextStyleColor( TeraLib.vgui.appearance.text )
end

vgui.Register( 'TeraLibLabel', PANEL, 'DLabel' )
