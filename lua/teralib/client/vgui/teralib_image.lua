
--[[
	TeraLib Image Component
	Thin DImage wrapper that supports the unified SetupFromData configuration table.

	Base class: DImage
	Usage:
		local img = vgui.Create( 'TeraLibImage', parent )
		img:SetupFromData( {
			image = 'teralib/logo',
			size = { x = 64, y = 64 },
			dock = LEFT
		} )
]]--

local PANEL = {}

--[[
	Configure image from a data table.
	@param data table - configuration parameters
		- dock: number - dock mode (FILL, TOP, BOTTOM, LEFT, RIGHT)
		- dockMargin: table {left, top, right, bottom} - dock margins
		- size: table {x, y} - explicit size in pixels
		- image: string - texture path (e.g. 'icon16/world.png')
		- material: IMaterial - direct material assignment (overrides image)
]]--
function PANEL:SetupFromData( data )

	if not data then return end

	-- Dock (must be set first)
	if data.dock then self:Dock( data.dock ) end

	-- Dock margins
	if data.dockMargin then
		self:DockMargin( data.dockMargin[ 1 ], data.dockMargin[ 2 ], data.dockMargin[ 3 ], data.dockMargin[ 4 ] )
	end

	if data.size then self:SetSize( data.size.x, data.size.y ) end
	if data.image then self:SetImage( data.image ) end
	if data.material then self:SetMaterial( data.material ) end

end

vgui.Register( 'TeraLibImage', PANEL, 'DImage' )
