
local DEFAULT_HEADER_HEIGHT = 22
local DEFAULT_LINE_HEIGHT = 20
local TEXT_INSET_X = 6

local PANEL = {}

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

	function column:Paint( w, h ) end

end

local function applyStyleToLine( line, listView )

	function line:Paint( w, h )
		local color = self.m_bAlt and listView.altLineColor or listView.lineColor
		if self.m_bSelected then color = listView.selectionColor end
		if self:IsHovered() then color = listView.hoverColor or TeraLib.util.HoverColor( color ) end

		draw.RoundedBox( 0, 0, 0, w, h, color )
	end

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
	self.selectionColor = TeraLib.vgui.appearance.active
	self.lineFont = TeraLib.vgui.DEFAULT_FONT
	self.textColor = TeraLib.vgui.appearance.text

	self:SetHeaderHeight( TeraLib.util.ScrH( DEFAULT_HEADER_HEIGHT ) )
	self:SetDataHeight( TeraLib.util.ScrH( DEFAULT_LINE_HEIGHT ) )

	TeraLib.vgui.StyleScrollbar( self.VBar )

end

function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.font then self.lineFont = data.font end

	if data.color then
		self.bgColor = data.color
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

function PANEL:AddColumn( name, position )

	local column = self.BaseClass.AddColumn( self, name, position )
	applyStyleToColumn( column, self )
	return column

end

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

function PANEL:AddLine( ... )

	local line = self.BaseClass.AddLine( self, ... )
	applyStyleToLine( line, self )
	return line

end

function PANEL:AddLines( lines )

	for _, lineData in ipairs( lines ) do
		self:AddLine( unpack( lineData ) )
	end

end

function PANEL:Paint( w, h )
	draw.RoundedBox( 0, 0, 0, w, h, self.bgColor )
end

vgui.Register( 'TeraLibListView', PANEL, 'DListView' )
