
local HALF = 0.5
local TRACK_HEIGHT = 4
local NOTCH_WIDTH = 2
local NOTCH_HEIGHT = 10
local HANDLE_WIDTH = 12
-- A long integer range would turn the notches into a solid bar
local NOTCH_MIN_SPACING = 6

-- Not self.BaseClass: it points to the wrong class in the inheriting panels
local DSLIDER = baseclass.Get( 'DSlider' )

local PANEL = {}

local function paintHandle( handle, w, h )

	local slider = handle:GetParent()
	local color = slider.handleColor
	if handle:IsHovered() or slider:IsEditing() then color = TeraLib.util.HoverColor( color ) end

	draw.RoundedBox( 0, 0, 0, w, h, color )

end

function PANEL:Init()

	self:SetLockY( HALF )
	self:SetTrapInside( true )

	self.Knob:SetWide( TeraLib.util.ScrW( HANDLE_WIDTH ) )
	self.Knob.Paint = paintHandle

	self.trackColor = TeraLib.vgui.appearance.scrollTrack
	self.notchColor = TeraLib.vgui.appearance.scrollGrip
	self.handleColor = TeraLib.vgui.appearance.button

	self.min = 0
	self.max = 1
	self.value = 0
	self.ready = true

end

function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.trackColor then self.trackColor = data.trackColor end
	if data.notchColor then self.notchColor = data.notchColor end
	if data.handleColor then self.handleColor = data.handleColor end

	if data.values then
		self:SetValues( data.values )
	elseif data.integer then
		local values = {}
		for value = data.min or 0, data.max do
			values[ #values + 1 ] = value
		end
		self:SetValues( values )
	else
		self:SetRange( data.min or 0, data.max or 1, data.decimals )
	end

	if data.value then self:SetValue( data.value ) end
	-- Set after the initial value, so it isn't reported back
	if data.OnChange then self.OnChange = data.OnChange end

end

function PANEL:SetValues( values )

	self.values = values
	self.steps = #values - 1
	self:SetEnabled( self.steps > 0 )
	self:SetValue( values[ 1 ] )

end

function PANEL:SetRange( min, max, decimals )

	self.values = nil
	self.min = min
	self.max = max
	self.decimals = decimals
	self:SetEnabled( true )
	self:SetValue( min )

end

function PANEL:SetValue( value )

	local x
	if self.values then
		local position = table.KeyFromValue( self.values, value ) or 1
		x = self.steps > 0 and ( position - 1 ) / self.steps or 0
	else
		x = ( value - self.min ) / ( self.max - self.min )
	end

	self.silent = true
	self:SetSlideX( math.Clamp( x, 0, 1 ) )
	self.silent = false

end

function PANEL:GetValue()
	return self.value
end

function PANEL:TranslateValues( x, y )

	if not self.values or self.steps == 0 then return x, y end
	return math.Round( x * self.steps ) / self.steps, y

end

function PANEL:OnValueChanged( x )

	if not self.ready then return end

	local value
	if self.values then
		value = self.values[ math.Round( x * self.steps ) + 1 ]
	else
		value = self.min + x * ( self.max - self.min )
		if self.decimals then value = math.Round( value, self.decimals ) end
	end

	if value == self.value then return end

	self.value = value
	if self.silent or not self.OnChange then return end
	self:OnChange( value )

end

function PANEL:PerformLayout( w, h )

	self.Knob:SetTall( h )
	DSLIDER.PerformLayout( self, w, h )

end

function PANEL:Paint( w, h )

	local trackHeight = TeraLib.util.ScrH( TRACK_HEIGHT )
	draw.RoundedBox( 0, 0, ( h - trackHeight ) * HALF, w, trackHeight, self.trackColor )

	if not self.values or self.steps == 0 then return end

	local handleWidth = self.Knob:GetWide()
	local spacing = ( w - handleWidth ) / self.steps
	if spacing < TeraLib.util.ScrW( NOTCH_MIN_SPACING ) then return end

	local notchWidth = TeraLib.util.ScrW( NOTCH_WIDTH )
	local notchHeight = TeraLib.util.ScrH( NOTCH_HEIGHT )
	for position = 0, self.steps do
		draw.RoundedBox( 0, handleWidth * HALF + spacing * position - notchWidth * HALF, ( h - notchHeight ) * HALF, notchWidth, notchHeight, self.notchColor )
	end

end

vgui.Register( 'TeraLibSlider', PANEL, 'DSlider' )
