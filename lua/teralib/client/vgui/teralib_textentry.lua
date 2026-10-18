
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

local PANEL = {}

--[[
	Enable text editing on this entry. Configuration happens in SetupFromData.
]]--
function PANEL:Init()
	self:SetEditable( true )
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
		- OnUpdate: function - callback when text changes
]]--
function PANEL:SetupFromData( data )

	if not data then return end

	if data.dock then self:Dock( data.dock ) end

	if data.dockMargin then
		self:DockMargin( data.dockMargin[ 1 ], data.dockMargin[ 2 ], data.dockMargin[ 3 ], data.dockMargin[ 4 ] )
	end

	if data.size then self:SetSize( data.size.x, data.size.y ) end
	if data.pos then self:SetPos( data.pos.x, data.pos.y ) end
	if data.font then self:SetFont( data.font ) end
	if data.placeholder then self:SetPlaceholderText( data.placeholder ) end
	if data.text then self:SetValue( data.text ) end

	if not data.OnUpdate then return end
	self:SetUpdateOnType( true )
	self.OnValueChange = data.OnUpdate

end

vgui.Register( 'TeraLibTextEntry', PANEL, 'DTextEntry' )
