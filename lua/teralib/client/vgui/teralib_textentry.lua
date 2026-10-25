
local PLACEHOLDER_ALPHA = 120
local TEXT_INSET_X = 3 -- Same offset as DTextEntry draws its text with
local HALF = 0.5

local PANEL = {}

function PANEL:Init()

	self:SetEditable( true )
	self:SetFont( TeraLib.vgui.DEFAULT_FONT )
	self:setColors( TeraLib.vgui.appearance.surface, TeraLib.vgui.appearance.text )

end

function PANEL:setColors( bgColor, textColor )

	self.bgColor = bgColor
	self.textColor = textColor
	self.placeholderColor = ColorAlpha( textColor, PLACEHOLDER_ALPHA )

end

function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.color then self:setColors( data.color, TeraLib.util.InvertColor( data.color ) ) end
	if data.font then self:SetFont( data.font ) end
	if data.placeholder then self:SetPlaceholderText( data.placeholder ) end
	if data.text then self:SetValue( data.text ) end

	if not data.OnUpdate then return end
	self:SetUpdateOnType( true )
	self.OnValueChange = data.OnUpdate

end

function PANEL:Paint( w, h )

	draw.RoundedBox( 0, 0, 0, w, h, self.bgColor )

	local placeholder = self:GetPlaceholderText()
	if placeholder and self:GetText() == '' then
		draw.SimpleText( placeholder, self:GetFont(), TEXT_INSET_X, h * HALF, self.placeholderColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
	end

	self:DrawTextEntryText( self.textColor, TeraLib.vgui.appearance.active, self.textColor )

end

vgui.Register( 'TeraLibTextEntry', PANEL, 'DTextEntry' )
