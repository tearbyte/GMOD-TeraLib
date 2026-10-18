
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

	-- Set default font
	self:SetFont( 'TeraLibResizableFont' )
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

	if not data then return end

	if data.text then self:SetText( data.text ) end
	if data.size then self:SetSize( data.size.x, data.size.y ) end
	if data.pos then self:SetPos( data.pos.x, data.pos.y ) end
	if data.font then self:SetFont( data.font ) end
	if data.alignment then self:SetContentAlignment( data.alignment ) end
	if data.dock then self:Dock( data.dock ) end

	if not data.dockMargin then return end
	self:DockMargin( data.dockMargin[ 1 ], data.dockMargin[ 2 ], data.dockMargin[ 3 ], data.dockMargin[ 4 ] )

end

-- Register component in VGUI system
-- Name: 'TeraLibLabel'
-- Base class: 'DLabel'
vgui.Register( 'TeraLibLabel', PANEL, 'DLabel' )
