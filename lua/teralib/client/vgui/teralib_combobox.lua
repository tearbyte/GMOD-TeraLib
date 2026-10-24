
--[[
	TeraLib ComboBox Component
	Dropdown list with custom drawing

	Base class: DComboBox
	Usage:
		local combo = vgui.Create( 'TeraLibComboBox', parent )
		combo:SetupFromData( {
			options = {
				{ name = 'Option 1', data = 1 },
				{ name = 'Option 2', data = 2 }
			},
			OnSelect = function( self, index, value, data ) print( 'Selected:', value ) end
		} )
]]--

local PANEL = {}

--[[
	Apply the default TeraLib font and seed the background color from the active theme.
]]--
function PANEL:Init()

	self:SetFont( TeraLib.vgui.DEFAULT_FONT )
	self.bgColor = TeraLib.vgui.appearance.surface

end

--[[
	Configure from data table
	@param data table - configuration parameters
		- sort: boolean - whether to sort items
		- color: Color - background color
		- font: string - font
		- size: table {x, y} - size
		- pos: table {x, y} - position
		- dock: number - dock mode
		- dockMargin: table {left, top, right, bottom} - dock margins
		- dockPadding: table {left, top, right, bottom} - inner padding
		- options: table - options array to add
		- OnSelect: function - callback on option select
]]--
function PANEL:SetupFromData( data )

	if data.sort ~= nil then self:SetSortItems( data.sort ) end

	-- Text color of the theme, inverted from a custom background that may not suit it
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

--[[
	Add multiple options
	@param choices table - options array {name = '...', data = ...}
]]--
function PANEL:AddChoices( choices )

	for _, opt in pairs( choices ) do
		self:AddChoice( opt.name, opt.data or opt )
	end

end

--[[
	Draw the combobox background using bgColor (set by Init or SetupFromData).
	@param w number - panel width
	@param h number - panel height
]]--
function PANEL:Paint( w, h )
	draw.RoundedBox( 0, 0, 0, w, h, self:IsHovered() and TeraLib.util.HoverColor( self.bgColor ) or self.bgColor )
end

--[[
	Open the dropdown and restyle it: DComboBox creates a default skinned DMenu on every open.
]]--
function PANEL:OpenMenu( ... )

	self.BaseClass.OpenMenu( self, ... )

	-- OpenMenu doesn't create a menu when there are no choices
	local menu = self.Menu
	if not IsValid( menu ) then return end

	local app = TeraLib.vgui.appearance
	-- Differs from the field background so the menu doesn't look like its continuation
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
