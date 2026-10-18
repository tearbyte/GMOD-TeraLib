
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

local MAX_COLOR_COMPONENT = 255

local PANEL = {}

--[[
	Apply the default TeraLib font and seed the background color from the active theme.
]]--
function PANEL:Init()

	self:SetFont( 'TeraLibResizableFont' )
	self.bgColor = TeraLib.vgui.appearance.secondBase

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

	if not data then return end

	if data.sort ~= nil then self:SetSortItems( data.sort ) end

	-- Background color (and invert for text)
	if data.color then
		self.bgColor = data.color
	end

	self:SetColor( Color(
		MAX_COLOR_COMPONENT - self.bgColor.r,
		MAX_COLOR_COMPONENT - self.bgColor.g,
		MAX_COLOR_COMPONENT - self.bgColor.b
	) )

	-- Dock margins (must be set before Dock)
	if data.dockMargin then
		self:DockMargin( data.dockMargin[ 1 ], data.dockMargin[ 2 ], data.dockMargin[ 3 ], data.dockMargin[ 4 ] )
	end

	if data.dock then self:Dock( data.dock ) end

	if data.dockPadding then
		self:DockPadding( data.dockPadding[ 1 ], data.dockPadding[ 2 ], data.dockPadding[ 3 ], data.dockPadding[ 4 ] )
	end

	if data.size then self:SetSize( data.size.x, data.size.y ) end
	if data.pos then self:SetPos( data.pos.x, data.pos.y ) end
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
	draw.RoundedBox( 0, 0, 0, w, h, self.bgColor )
end

vgui.Register( 'TeraLibComboBox', PANEL, 'DComboBox' )
