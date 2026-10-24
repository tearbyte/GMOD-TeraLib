
--[[
	TeraLib Label Component
	Simple text label with simplified configuration via data table

	Base class: DLabel
	Usage:
		local label = vgui.Create( 'TeraLibLabel', parent )
		label:SetupFromData( {
			text = 'Hello World',
			size = { x = 100, y = 20 },
			font = 'DermaDefault',
			alignment = 5
		} )

	Or via wrapper (backward compatibility):
		local label = TeraLib.vgui.Label( {
			parent = frame,
			text = 'Hello World',
			size = { x = 100, y = 20 }
		} )
]]--

local PANEL = {}

--[[
	Panel initialization
	Called automatically when created via vgui.Create
]]--
function PANEL:Init()

	self:SetFont( TeraLib.vgui.DEFAULT_FONT )
	self:SetText( '' )

end

--[[
	Configure panel from data table
	@param data table - configuration parameters
		- text: string - label text
		- size: table {x, y} - label size
		- pos: table {x, y} - label position
		- font: string - font
		- alignment: number - alignment (1-9, numpad layout)
		- dock: number - dock mode (FILL, TOP, BOTTOM, LEFT, RIGHT)
		- dockMargin: table {left, top, right, bottom} - dock margins
]]--
function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.text then self:SetText( data.text ) end
	if data.font then self:SetFont( data.font ) end
	if data.alignment then self:SetContentAlignment( data.alignment ) end

end

-- Text color of the theme instead of the skin one, SetTextColor still overrides it
function PANEL:UpdateColours()
	self:SetTextStyleColor( TeraLib.vgui.appearance.text )
end

vgui.Register( 'TeraLibLabel', PANEL, 'DLabel' )
