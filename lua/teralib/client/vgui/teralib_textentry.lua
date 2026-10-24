
--[[
	TeraLib TextEntry Component
	Text input field with placeholder and callback support

	Base class: DTextEntry
	Usage:
		local entry = vgui.Create( 'TeraLibTextEntry', parent )
		entry:SetupFromData( {
			placeholder = 'Enter text...',
			text = 'Default value',
			OnUpdate = function( self, value ) print( 'New value:', value ) end
		} )
]]--

local PLACEHOLDER_ALPHA = 120
local TEXT_INSET_X = 3 -- Same offset as DTextEntry draws its text with
local HALF = 0.5

local PANEL = {}

--[[
	Enable text editing, apply the default TeraLib font and the theme colors. Configuration happens in SetupFromData.
]]--
function PANEL:Init()

	self:SetEditable( true )
	self:SetFont( TeraLib.vgui.DEFAULT_FONT )
	self:setColors( TeraLib.vgui.appearance.surface, TeraLib.vgui.appearance.text )

end

--[[
	Set the background and the text color, used for the cursor and the dimmed placeholder too.
	@param bgColor Color
	@param textColor Color
]]--
function PANEL:setColors( bgColor, textColor )

	self.bgColor = bgColor
	self.textColor = textColor
	self.placeholderColor = ColorAlpha( textColor, PLACEHOLDER_ALPHA )

end

--[[
	Configure from data table
	@param data table - configuration parameters
		- text: string - initial value
		- placeholder: string - placeholder text
		- font: string - font
		- size: table {x, y} - size
		- pos: table {x, y} - position
		- dock: number - dock mode
		- dockMargin: table {left, top, right, bottom} - margins
		- color: Color - background, surface of the theme by default
		- OnUpdate: function - callback when text changes
]]--
function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	-- A custom background may not suit the theme text color
	if data.color then self:setColors( data.color, TeraLib.util.InvertColor( data.color ) ) end
	if data.font then self:SetFont( data.font ) end
	if data.placeholder then self:SetPlaceholderText( data.placeholder ) end
	if data.text then self:SetValue( data.text ) end

	if not data.OnUpdate then return end
	self:SetUpdateOnType( true )
	self.OnValueChange = data.OnUpdate

end

-- Replaces the white skin of DTextEntry with the theme colors
function PANEL:Paint( w, h )

	draw.RoundedBox( 0, 0, 0, w, h, self.bgColor )

	local placeholder = self:GetPlaceholderText()
	if placeholder and self:GetText() == '' then
		draw.SimpleText( placeholder, self:GetFont(), TEXT_INSET_X, h * HALF, self.placeholderColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER )
	end

	self:DrawTextEntryText( self.textColor, TeraLib.vgui.appearance.active, self.textColor )

end

vgui.Register( 'TeraLibTextEntry', PANEL, 'DTextEntry' )
