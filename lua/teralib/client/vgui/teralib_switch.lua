
--[[
	TeraLib Switch Component
	Toggle switch with animation and various styles

	Base class: TeraLibColorableButton
	Usage:
		local switch = vgui.Create( 'TeraLibSwitch', parent )
		switch:SetupFromData( {
			type = 3,
			height = 30,
			active = false,
			OnToggle = function( self, active ) print( 'Toggled:', active ) end
		} )
]]--

local HALF = 0.5
-- Knob of the filled styles, of the height
local KNOB_PADDING = 0.05
-- Knob of the outlined styles: a square or a circle of the state color with a gap from the outline
local OUTLINED_KNOB_PADDING = 0.18
local KNOB_WIDTH_MULTIPLIER = 2
local ARC_SEGMENTS = 16 -- Per half of a circle
local POS_ACTIVE = 0.5
local POS_INACTIVE = 0
local POS_STEP = 0.05
local POS_NORMALIZE = 2

-- Switch styles by type
local SHAPES = {
	{ handle = false, round = false, outlined = false }, -- 1: plain square
	{ handle = false, round = true, outlined = false }, -- 2: plain circle
	{ handle = true, round = false, outlined = false }, -- 3: square with a knob
	{ handle = true, round = false, outlined = true }, -- 4: square outline with a knob
	{ handle = true, round = true, outlined = false }, -- 5: round with a knob
	{ handle = true, round = true, outlined = true }, -- 6: round outline with a knob
}

--[[
	Points of a capsule, a circle if w == h. Convex, clockwise for surface.DrawPoly:
	the right end from the top down, then the left end from the bottom up.
	Every capsule has the same point count, so the points of two capsules pair up.
	@return table - { { x, y, baseX }, ... }, baseX keeps x for the knob shifting
]]--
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

-- Move a cached knob polygon to the knob position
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

--[[
	Initialize the switch state (inactive by default) and default colors.
	Inherits ColorableButton initialization first.
]]--
function PANEL:Init()

	self.BaseClass.Init( self )

	self.active = false
	self.butPos = POS_INACTIVE
	self.switchHeight = self:GetTall()

	self.activeColorTarget = TeraLib.vgui.appearance.switchOn
	self.inactiveColorTarget = TeraLib.vgui.appearance.switchOff
	self.activeColor = Color( 0, 0, 0 ) -- Own object, mutated in place by updateActiveColor
	self.buttonColor = TeraLib.vgui.appearance.button

	self:updateActiveColor()

end

--[[
	Configure the switch from a data table.
	@param data table - configuration parameters
		- type: number 1..6 - visual style (1-2 plain, 3-6 with sliding knob), the switch style of the theme if omitted
		- switchStyle: number 1..6 - overrides the theme switch style when type is omitted
		- height: number - switch height (width is auto-derived from the style)
		- noBgColor: boolean - use buttonHover/surface colors instead of switchOn/switchOff
		- activeColor: Color - color used when the switch is active
		- inactiveColor: Color - color used when the switch is inactive
		- buttonColor: Color - knob color
		- color: Color - fill inside the outline of the outlined styles, transparent if omitted
		- active: boolean - initial state
		- OnToggle: function(self, active) - callback when state changes
]]--
function PANEL:SetupFromData( data )

	self.switchType = data.type
	self.switchStyle = data.switchStyle
	-- Whole pixels, so the width is exactly twice the height and the gaps of the knob match on every side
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

	-- Call parent SetupFromData for base parameters
	-- But without DoClick since we override it
	local doClick = data.DoClick
	data.DoClick = nil
	self.BaseClass.SetupFromData( self, data )
	data.DoClick = doClick

end

-- Explicit type wins, then the switch's own switchStyle, then the theme
function PANEL:getType()
	return self.switchType or self.switchStyle or TeraLib.vgui.appearance.switchStyle
end

-- Knob styles are twice as wide as high, plain ones are square
function PANEL:getSize()

	local h = self.switchHeight
	return { x = SHAPES[ self:getType() ].handle and h * KNOB_WIDTH_MULTIPLIER or h, y = h }

end

--[[
	Toggle the switch state and fire OnToggle.
]]--
function PANEL:DoClick()

	self.active = not self.active
	if self.OnToggle then self:OnToggle( self.active ) end
	self:playClickSound()

end

--[[
	Per-frame update: follow a style change of the theme, animate the knob position
	and interpolate the active color between activeColorTarget and inactiveColorTarget.
]]--
function PANEL:Think()

	if self:IsHovered() then self:SetCursor( 'hand' ) end

	-- The width depends on the style, so a style change of the theme resizes the switch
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

	-- Color only changes while the knob moves
	if self.butPos == oldPos then return end
	self:updateActiveColor()

end

--[[
	Interpolate activeColor between inactiveColorTarget and activeColorTarget by the knob position.
	Writes into the existing Color instead of creating a new one every frame.
]]--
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

--[[
	Cache the geometry of the style, it only changes with the size and the style.
	Round parts are polygons: draw.RoundedBox scales its corner texture and gives polygonal circles at small sizes.
	@param w number - panel width
	@param h number - panel height
]]--
function PANEL:PerformLayout( w, h )

	self.BaseClass.PerformLayout( self, w, h )

	self.layoutType = self:getType()
	local shape = SHAPES[ self.layoutType ]

	-- Whole pixels with the size taken from the padding: otherwise the rounding gives a different gap above and below
	self.handlePadding = math.Round( h * ( shape.outlined and OUTLINED_KNOB_PADDING or KNOB_PADDING ) )
	self.handleSize = h - self.handlePadding * 2

	if not shape.round then return end

	self.track = capsulePoints( 0, 0, w, h )
	-- 1px lines along the last pixels of the panel, like the outline of the buttons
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

--[[
	Draw the style the geometry was laid out for.
	@param w number - panel width
	@param h number - panel height
]]--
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
