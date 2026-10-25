
local PANEL = {}

function PANEL:Init()

	self:SetFont( TeraLib.vgui.DEFAULT_FONT )
	self.bgColor = TeraLib.vgui.appearance.surface

end

function PANEL:SetupFromData( data )

	if data.sort ~= nil then self:SetSortItems( data.sort ) end

	local textColor = TeraLib.vgui.appearance.text
	if data.color then
		self.bgColor = data.color
		textColor = TeraLib.util.InvertColor( self.bgColor )
	end

	self:SetColor( textColor )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.font then self:SetFont( data.font ) end
	if data.options then self:AddChoices( data.options ) end
	if data.OnSelect then self.OnSelect = data.OnSelect end

end

function PANEL:AddChoices( choices )

	for _, opt in pairs( choices ) do
		self:AddChoice( opt.name, opt.data or opt )
	end

end

function PANEL:Paint( w, h )
	draw.RoundedBox( 0, 0, 0, w, h, self:IsHovered() and TeraLib.util.HoverColor( self.bgColor ) or self.bgColor )
end

function PANEL:OpenMenu( ... )

	self.BaseClass.OpenMenu( self, ... )

	-- OpenMenu doesn't create a menu without choices
	local menu = self.Menu
	if not IsValid( menu ) then return end

	local app = TeraLib.vgui.appearance
	local bgColor = app.button
	local textColor = app.text
	local font = self:GetFont()

	function menu:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, bgColor )
	end

	TeraLib.vgui.StyleScrollbar( menu:GetVBar() )

	for _, option in ipairs( menu:GetCanvas():GetChildren() ) do
		-- Spacers are plain panels without text
		if not option.SetTextColor then
			function option:Paint( w, h )
				draw.RoundedBox( 0, 0, 0, w, h, app.background )
			end
			continue
		end

		option:SetFont( font )
		option:SetTextColor( textColor )

		function option:Paint( w, h )
			if self:IsHovered() then draw.RoundedBox( 0, 0, 0, w, h, TeraLib.util.HoverColor( bgColor ) ) end
			surface.SetDrawColor( app.background )
			surface.DrawLine( 0, h - 1, w, h - 1 )
		end
	end

end

vgui.Register( 'TeraLibComboBox', PANEL, 'DComboBox' )
