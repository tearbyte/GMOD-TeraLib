
--[[
	TeraLib ListView Component
	Tabular list view with custom drawing of header, rows, selection and scrollbar.

	Base class: DListView
	Usage:
		local listView = vgui.Create( 'TeraLibListView', parent )
		listView:SetupFromData( {
			columns = {
				{ name = 'Name', width = 120 },
				'Value',
			},
			lines = {
				{ 'Foo', '1' },
				{ 'Bar', '2' },
			},
			OnRowSelected = function( self, lineId, line )
				print( 'Selected row', lineId )
			end,
		} )
]]--

local DEFAULT_HEADER_HEIGHT = 22
local DEFAULT_LINE_HEIGHT = 20
local TEXT_INSET_X = 6

local PANEL = {}

--[[
	Apply styling and custom Paint to a header column.
	DListView_Column is a DPanel containing a Header DButton.
	@param column Panel - DListView_Column instance
	@param listView Panel - parent TeraLibListView
]]--
local function applyStyleToColumn( column, listView )

	local header = column.Header

	header:SetFont( listView.lineFont )
	header:SetTextInset( TeraLib.util.ScrW( TEXT_INSET_X ), 0 )

	function header:Paint( w, h )
		local color = listView.headerColor
		if self:IsDown() then color = listView.selectionColor end
		if self:IsHovered() then color = listView.headerHoverColor or TeraLib.util.HoverColor( color ) end

		draw.RoundedBox( 0, 0, 0, w, h, color )
	end

	function header:UpdateColours( skin )
		self:SetTextStyleColor( listView.textColor )
	end

	-- Make sure the column wrapper does not draw its own skinned background behind the header
	function column:Paint( w, h ) end

end

--[[
	Apply styling and custom Paint to a single line.
	@param line Panel - DListView_Line instance
	@param listView Panel - parent TeraLibListView
]]--
local function applyStyleToLine( line, listView )

	function line:Paint( w, h )
		-- m_bAlt is set by DListView:DataLayout based on visible position.
		-- m_bSelected is the AccessorFunc-backed field for selection state.
		local color = self.m_bAlt and listView.altLineColor or listView.lineColor
		if self.m_bSelected then color = listView.selectionColor end
		-- Hovered over its own color, so selected rows show the hover too
		if self:IsHovered() then color = listView.hoverColor or TeraLib.util.HoverColor( color ) end

		draw.RoundedBox( 0, 0, 0, w, h, color )
	end

	-- The text is drawn by the cells, the skin colors them on its own
	local function updateCellColours( cell )
		cell:SetTextStyleColor( listView.textColor )
	end

	for _, cell in pairs( line.Columns ) do
		if not cell.SetFont then continue end
		cell:SetFont( listView.lineFont )
		cell.UpdateColours = updateCellColours
	end

end

function PANEL:Init()

	self.bgColor = TeraLib.vgui.appearance.surface
	self.headerColor = TeraLib.vgui.appearance.surfaceAlt
	self.lineColor = TeraLib.vgui.appearance.surface
	self.altLineColor = TeraLib.vgui.appearance.surfaceAlt
	-- No hoverColor and headerHoverColor: the hover is calculated from the current color, see TeraLib.util.HoverColor
	self.selectionColor = TeraLib.vgui.appearance.active
	self.lineFont = TeraLib.vgui.DEFAULT_FONT
	self.textColor = TeraLib.vgui.appearance.text

	self:SetHeaderHeight( TeraLib.util.ScrH( DEFAULT_HEADER_HEIGHT ) )
	self:SetDataHeight( TeraLib.util.ScrH( DEFAULT_LINE_HEIGHT ) )

	TeraLib.vgui.StyleScrollbar( self.VBar )

end

--[[
	Configure ListView from a data table.
	@param data table - configuration parameters
		- size: table {x, y}
		- pos: table {x, y}
		- dock: number
		- dockMargin: table {l, t, r, b}
		- dockPadding: table {l, t, r, b}
		- font: string - font for cells and headers
		- color: Color - panel background, the text is inverted from it
		- textColor: Color - text of the header and the cells, the theme text by default
		- headerColor: Color
		- headerHoverColor: Color - TeraLib.util.HoverColor of the header color by default
		- lineColor: Color - color of odd rows
		- altLineColor: Color - color of even rows
		- hoverColor: Color - color when row is hovered, TeraLib.util.HoverColor of the row color by default
		- selectionColor: Color - color when row is selected
		- headerHeight: number - in screen units (already scaled)
		- lineHeight: number - in screen units (already scaled)
		- multiSelect: boolean
		- sortable: boolean
		- columns: table - list of column descriptors
			Each item is either a string (name) or { name, width }.
		- lines: table - list of line value arrays.
		- OnRowSelected: function( self, lineId, line )
		- OnRowRightClick: function( self, lineId, line )
]]--
function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.font then self.lineFont = data.font end

	if data.color then
		self.bgColor = data.color
		-- A custom background may not suit the theme text color
		self.textColor = TeraLib.util.InvertColor( self.bgColor )
	end

	if data.textColor then self.textColor = data.textColor end

	if data.headerColor then self.headerColor = data.headerColor end
	if data.headerHoverColor then self.headerHoverColor = data.headerHoverColor end
	if data.lineColor then self.lineColor = data.lineColor end
	if data.altLineColor then self.altLineColor = data.altLineColor end
	if data.hoverColor then self.hoverColor = data.hoverColor end
	if data.selectionColor then self.selectionColor = data.selectionColor end

	if data.headerHeight then self:SetHeaderHeight( data.headerHeight ) end
	if data.lineHeight then self:SetDataHeight( data.lineHeight ) end

	if data.multiSelect ~= nil then self:SetMultiSelect( data.multiSelect ) end
	if data.sortable ~= nil then self:SetSortable( data.sortable ) end

	if data.columns then self:AddColumns( data.columns ) end
	if data.lines then self:AddLines( data.lines ) end

	if data.OnRowSelected then self.OnRowSelected = data.OnRowSelected end
	if data.OnRowRightClick then self.OnRowRightClick = data.OnRowRightClick end

end

--[[
	Add a single column. Wraps base AddColumn to apply styling.
	@param name string - column name
	@param position number - optional position
	@return Panel - DListView_Column
]]--
function PANEL:AddColumn( name, position )

	local column = self.BaseClass.AddColumn( self, name, position )
	applyStyleToColumn( column, self )
	return column

end

--[[
	Add multiple columns from a list.
	@param columns table - list of strings or { name = ..., width = ... }
]]--
function PANEL:AddColumns( columns )

	for _, col in ipairs( columns ) do
		local name, width

		if istable( col ) then
			name = col.name or ''
			width = col.width
		else
			name = tostring( col )
		end

		local column = self:AddColumn( name )
		if not width then continue end
		column:SetFixedWidth( TeraLib.util.ScrW( width ) )
	end

end

--[[
	Add a single line. Wraps base AddLine to apply styling.
]]--
function PANEL:AddLine( ... )

	local line = self.BaseClass.AddLine( self, ... )
	applyStyleToLine( line, self )
	return line

end

--[[
	Add multiple lines from a list of value arrays.
	@param lines table - list of arrays, one per row
]]--
function PANEL:AddLines( lines )

	for _, lineData in ipairs( lines ) do
		self:AddLine( unpack( lineData ) )
	end

end

function PANEL:Paint( w, h )
	draw.RoundedBox( 0, 0, 0, w, h, self.bgColor )
end

vgui.Register( 'TeraLibListView', PANEL, 'DListView' )
