
local HALF = 0.5
-- Of the height
local KNOB_PADDING = 0.05
local OUTLINED_KNOB_PADDING = 0.18
local KNOB_WIDTH_MULTIPLIER = 2
local ARC_SEGMENTS = 16 -- Per half of a circle
local POS_ACTIVE = 0.5
local POS_INACTIVE = 0
local POS_STEP = 0.05
local POS_NORMALIZE = 2

local SHAPES = {
	{ handle = false, round = false, outlined = false }, -- 1: plain square
	{ handle = false, round = true, outlined = false }, -- 2: plain circle
	{ handle = true, round = false, outlined = false }, -- 3: square with a knob
	{ handle = true, round = false, outlined = true }, -- 4: square outline with a knob
	{ handle = true, round = true, outlined = false }, -- 5: round with a knob
	{ handle = true, round = true, outlined = true }, -- 6: round outline with a knob
}

local function capsulePoints( x, y, w, h )

	local radius = h * HALF
	local points = {}

	for i = 0, ARC_SEGMENTS * 2 + 1 do
		local right = i <= ARC_SEGMENTS
		local step = right and i or i - ARC_SEGMENTS - 1
		local angle = ( step / ARC_SEGMENTS - HALF ) * math.pi + ( right and 0 or math.pi )
		local pointX = x + ( right and w - radius or radius ) + math.cos( angle ) * radius

		points[ #points + 1 ] = { x = pointX, y = y + radius + math.sin( angle ) * radius, baseX = pointX }
	end

	return points

end

local function shiftPoints( points, offset )

	for _, point in ipairs( points ) do
		point.x = point.baseX + offset
	end

end

local function drawPoly( points, color )

	surface.SetDrawColor( color )
	surface.DrawPoly( points )

end

local PANEL = {}

function PANEL:Init()

	self.BaseClass.Init( self )

	self.active = false
	self.butPos = POS_INACTIVE
	self.switchHeight = self:GetTall()

	self.activeColorTarget = TeraLib.vgui.appearance.switchOn
	self.inactiveColorTarget = TeraLib.vgui.appearance.switchOff
	self.activeColor = Color( 0, 0, 0 ) -- Mutated in place by updateActiveColor
	self.buttonColor = TeraLib.vgui.appearance.button

	self:updateActiveColor()

end

function PANEL:SetupFromData( data )

	self.switchType = data.type
	self.switchStyle = data.switchStyle
	-- Whole pixels, so the width is exactly twice the height
	self.switchHeight = math.Round( data.height )
	data.size = self:getSize()

	if data.noBgColor then
		self.activeColorTarget = data.activeColor or TeraLib.vgui.appearance.buttonHover
		self.inactiveColorTarget = data.inactiveColor or TeraLib.vgui.appearance.surface
	else
		self.activeColorTarget = data.activeColor or TeraLib.vgui.appearance.switchOn
		self.inactiveColorTarget = data.inactiveColor or TeraLib.vgui.appearance.switchOff
	end

	if data.buttonColor then self.buttonColor = data.buttonColor end
	if data.color then self.bgColor = data.color end

	self.active = data.active or false

	self.butPos = self.active and POS_ACTIVE or POS_INACTIVE
	self:updateActiveColor()

	self.OnToggle = data.OnToggle

	-- Without DoClick, the switch overrides it
	local doClick = data.DoClick
	data.DoClick = nil
	self.BaseClass.SetupFromData( self, data )
	data.DoClick = doClick

end

function PANEL:getType()
	return self.switchType or self.switchStyle or TeraLib.vgui.appearance.switchStyle
end

function PANEL:getSize()

	local h = self.switchHeight
	return { x = SHAPES[ self:getType() ].handle and h * KNOB_WIDTH_MULTIPLIER or h, y = h }

end

function PANEL:DoClick()

	self.active = not self.active
	if self.OnToggle then self:OnToggle( self.active ) end
	self:playClickSound()

end

function PANEL:Think()

	if self:IsHovered() then self:SetCursor( 'hand' ) end

	if self:getType() ~= self.layoutType then
		local size = self:getSize()
		self:SetSize( size.x, size.y )
		self:InvalidateLayout()
	end

	local oldPos = self.butPos

	if self.active and self.butPos < POS_ACTIVE then
		self.butPos = self.butPos + POS_STEP
	elseif not self.active and self.butPos > POS_INACTIVE then
		self.butPos = self.butPos - POS_STEP
	end

	self.butPos = math.Clamp( self.butPos, POS_INACTIVE, POS_ACTIVE )

	if self.butPos == oldPos then return end
	self:updateActiveColor()

end

function PANEL:updateActiveColor()

	local butPosNormalized = self.butPos * POS_NORMALIZE
	local invNormalized = 1 - butPosNormalized
	local activeTarget = self.activeColorTarget
	local inactiveTarget = self.inactiveColorTarget
	local color = self.activeColor

	color.r = activeTarget.r * butPosNormalized + inactiveTarget.r * invNormalized
	color.g = activeTarget.g * butPosNormalized + inactiveTarget.g * invNormalized
	color.b = activeTarget.b * butPosNormalized + inactiveTarget.b * invNormalized

end

function PANEL:PerformLayout( w, h )

	self.BaseClass.PerformLayout( self, w, h )

	self.layoutType = self:getType()
	local shape = SHAPES[ self.layoutType ]

	-- Whole pixels, otherwise the rounding gives different gaps above and below
	self.handlePadding = math.Round( h * ( shape.outlined and OUTLINED_KNOB_PADDING or KNOB_PADDING ) )
	self.handleSize = h - self.handlePadding * 2

	if not shape.round then return end

	self.track = capsulePoints( 0, 0, w, h )
	-- Along the last pixels of the panel, like the outline of the buttons
	self.outline = shape.outlined and capsulePoints( 0, 0, w - 1, h - 1 ) or nil
	self.handle = capsulePoints( self.handlePadding, self.handlePadding, self.handleSize, self.handleSize )

end

function PANEL:paintSquare( shape, w, h, offset )

	if not shape.outlined then
		draw.RoundedBox( 0, 0, 0, w, h, self.activeColor )
	else
		if self.bgColor then draw.RoundedBox( 0, 0, 0, w, h, self.bgColor ) end
		surface.SetDrawColor( self.buttonColor )
		surface.DrawOutlinedRect( 0, 0, w, h )
	end

	if not shape.handle then return end
	draw.RoundedBox( 0, self.handlePadding + offset, self.handlePadding, self.handleSize, self.handleSize, shape.outlined and self.activeColor or self.buttonColor )

end

function PANEL:paintRound( shape, offset )

	draw.NoTexture()

	if not shape.outlined then
		drawPoly( self.track, self.activeColor )
	else
		if self.bgColor then drawPoly( self.track, self.bgColor ) end
		surface.SetDrawColor( self.buttonColor )
		local outline = self.outline
		for i = 1, #outline do
			local from, to = outline[ i ], outline[ i % #outline + 1 ]
			surface.DrawLine( from.x, from.y, to.x, to.y )
		end
	end

	if not shape.handle then return end
	shiftPoints( self.handle, offset )
	drawPoly( self.handle, shape.outlined and self.activeColor or self.buttonColor )

end

function PANEL:Paint( w, h )

	if not self.layoutType then return end

	local shape = SHAPES[ self.layoutType ]
	local offset = self.butPos * w

	if shape.round then
		self:paintRound( shape, offset )
	else
		self:paintSquare( shape, w, h, offset )
	end

end

vgui.Register( 'TeraLibSwitch', PANEL, 'TeraLibColorableButton' )
