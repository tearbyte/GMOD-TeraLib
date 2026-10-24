
--[[
	TeraLib ColorableButton Component
	Button with customizable colors and animations

	Base class: DLabel
	Features:
		- 5 fraction animation types
		- 2 drawing types (filled and outlined)
		- Hover effects system
		- enabled/disabled states
		- Selection state support

	Usage:
		local btn = vgui.Create( 'TeraLibColorableButton', parent )
		btn:SetupFromData( {
			text = 'Click Me',
			size = { x = 100, y = 30 },
			fractionOnHover = true,
			fractionType = 1,
			DoClick = function( self ) print( 'Clicked!' ) end
		} )
]]--

local ALIGN_CENTER = 5
local HALF = 0.5
local OUTLINED_OVERLAP = 0.51
local STRIPE_WIDTH = 0.33
local STRIPE_SPEED = 1.2
local STRIPE_PERIOD = 1.5
local FRACTION_ANIM_SPEED = 2
local DARKEN_AMOUNT = 20
local TYPE_FILLED = 1
local TYPE_OUTLINED = 2
local DEFAULT_FRACTION_TYPE = 1
local CLICK_SOUND = 'Weapon_AR2.Empty'
local ICON_SIZE_RATIO = 0.7
local ICON_MATERIAL_FLAGS = 'smooth mips'

-- Windows XP style blocks, relative to the button height
local BLOCK_WIDTH_RATIO = 0.6
local BLOCK_GAP_RATIO = 0.2
local BLOCK_PADDING_RATIO = 0.15

-- Not self.BaseClass: TeraLibSwitch inherits this panel, so BaseClass would point back here
local DLABEL = baseclass.Get( 'DLabel' )

local PANEL = {}

-- Button drawing types, the color is set by Paint with surface.SetDrawColor
local BUTTON_TYPES = {
	-- Standard button (filled)
	{
		paint = function( self, w, h )
			surface.DrawRect( 0, 0, w, h )
		end,
		hover = function( self, w, h )
			surface.DrawRect( 0, 0, w, h )
		end,
		selection = function( self, w, h )
			surface.DrawRect( 0, 0, w, h )
		end
	},
	-- Outlined button (no fill)
	{
		paint = function( self, w, h )
			surface.DrawOutlinedRect( 0, 0, w, h )
		end,
		hover = function( self, w, h )
			surface.DrawOutlinedRect( 0, 0, w, h )
		end,
		selection = function( self, w, h )
			surface.DrawOutlinedRect( 0, 0, w, h )
		end
	}
}

-- Move the running stripe, shared by its filled and outlined variants
local function advanceStripe( self )
	self.fraction = ( self.fraction + FrameTime() * STRIPE_SPEED ) % STRIPE_PERIOD
end

local function isBlockFill( self )
	return ( self.fillStyle or TeraLib.vgui.appearance.fillStyle ) == FILL_BLOCKS
end

--[[
	Block grid for the button height. The row is centered, so the space left over is split evenly.
	@param inset number - horizontal inset, the vertical padding if omitted. 0 for the dashed outline edges
	@return number, number, number, number, number - start x, vertical padding, block width, step, count of blocks
]]--
local function blockLayout( w, h, inset )

	local padding = math.max( 1, math.floor( h * BLOCK_PADDING_RATIO ) )
	local width = math.max( 2, math.floor( h * BLOCK_WIDTH_RATIO ) )
	local gap = math.max( 1, math.floor( h * BLOCK_GAP_RATIO ) )
	local step = width + gap
	-- The last block has no gap after it
	local count = math.floor( ( w - ( inset or padding ) * 2 + gap ) / step )
	local startX = math.floor( ( w - ( count * step - gap ) ) * HALF )

	return startX, padding, width, step, count

end

-- Index range of a fill: grows a whole block at a time, any progress shows at least one block
local function fillRange( count, fraction )
	return 0, math.min( math.ceil( count * fraction ), count ) - 1
end

-- Index range of the XP marquee: the blocks under the running stripe, snapped to the grid
local function marqueeRange( startX, step, count, x, length )
	return math.max( math.ceil( ( x - startX ) / step ), 0 ), math.min( math.floor( ( x + length - startX ) / step ), count - 1 )
end

-- The color is already set by Paint, DrawRect is cheaper than RoundedBox per block
local function drawBlocks( startX, padding, width, step, first, last, h )

	local height = h - padding * 2
	for i = first, last do
		surface.DrawRect( startX + i * step, padding, width, height )
	end

end

-- Dashed outline: one pixel dashes on the top and bottom edges
local function drawDashes( startX, width, step, first, last, h )

	for i = first, last do
		local x = startX + i * step
		surface.DrawRect( x, 0, width, 1 )
		surface.DrawRect( x, h - 1, width, 1 )
	end

end

-- Fraction animation types (filled)
local BUTTON_PAINTS = {
	-- 1: Left to right
	function( self, w, h )

		if isBlockFill( self ) then
			local startX, padding, width, step, count = blockLayout( w, h )
			local first, last = fillRange( count, self.fraction )
			drawBlocks( startX, padding, width, step, first, last, h )
			return
		end

		draw.RoundedBox( 0, 0, 0, w * self.fraction, h, self.fractionColor )

	end,
	-- 2: Sides to center
	function( self, w, h )

		draw.RoundedBox( 0, 0, 0, w * HALF * self.fraction, h, self.fractionColor )
		draw.RoundedBox( 0, w * ( 1 - self.fraction * HALF ), 0, w * HALF * self.fraction, h, self.fractionColor )

	end,
	-- 3: Center to sides
	function( self, w, h )

		draw.RoundedBox( 0, w * HALF, 0, w * HALF * self.fraction, h, self.fractionColor )
		draw.RoundedBox( 0, w * HALF * ( 1 - self.fraction ) + 1, 0, ( w + 1 ) * HALF * self.fraction, h, self.fractionColor )

	end,
	-- 4: Bottom to top
	function( self, w, h )
		draw.RoundedBox( 0, 0, h * ( 1 - self.fraction ), w, h * self.fraction, self.fractionColor )
	end,
	-- 5: Running stripe
	function( self, w, h )

		local x = w * self.fraction - w * HALF
		if isBlockFill( self ) then
			local startX, padding, width, step, count = blockLayout( w, h )
			local first, last = marqueeRange( startX, step, count, x, w * STRIPE_WIDTH )
			drawBlocks( startX, padding, width, step, first, last, h )
		else
			draw.RoundedBox( 0, x, 0, w * STRIPE_WIDTH, h, self.fractionColor )
		end

		advanceStripe( self )

	end
}

-- Fraction animation types (outlined)
local BUTTON_TRANSPARENT_PAINTS = {
	-- 1: Left to right
	function( self, w, h )

		if isBlockFill( self ) then
			local startX, _, width, step, count = blockLayout( w, h, 0 )
			local first, last = fillRange( count, self.fraction )
			drawDashes( startX, width, step, first, last, h )
		else
			surface.DrawLine( 0, 0, w * self.fraction, 0 )
			surface.DrawLine( 0, h - 1, w * self.fraction, h - 1 )
		end

		if self.fraction ~= 0 then surface.DrawLine( 0, 0, 0, h ) end
		if self.fraction == 1 then surface.DrawLine( w - 1, 0, w - 1, h ) end

	end,
	-- 2: Sides to center
	function( self, w, h )

		surface.DrawLine( 0, 0, w * HALF * self.fraction, 0 )
		surface.DrawLine( 0, h - 1, w * OUTLINED_OVERLAP * self.fraction, h - 1 )
		surface.DrawLine( w, 0, w * ( 1 - OUTLINED_OVERLAP * self.fraction ), 0 )
		surface.DrawLine( w, h - 1, w * ( 1 - HALF * self.fraction ), h - 1 )
		if self.fraction == 0 then return end
		surface.DrawLine( 0, 0, 0, h )
		surface.DrawLine( w - 1, 0, w - 1, h )

	end,
	-- 3: Center to sides
	function( self, w, h )

		surface.DrawLine( w * HALF, 0, w * HALF * ( 1 - self.fraction ), 0 )
		surface.DrawLine( w * HALF, h - 1, w * HALF * ( 1 - self.fraction ), h - 1 )
		surface.DrawLine( w * HALF, h - 1, w * HALF + w * HALF * self.fraction, h - 1 )
		surface.DrawLine( w * HALF, 0, w * HALF + w * HALF * self.fraction, 0 )
		if self.fraction ~= 1 then return end
		surface.DrawLine( 0, 0, 0, h )
		surface.DrawLine( w - 1, 0, w - 1, h )

	end,
	-- 4: Bottom to top
	function( self, w, h )

		surface.DrawLine( 0, h, 0, h * ( 1 - self.fraction ) )
		surface.DrawLine( w - 1, h, w - 1, h * ( 1 - self.fraction ) )
		if self.fraction == 1 then surface.DrawLine( 0, 0, w, 0 ) end
		if self.fraction ~= 0 then surface.DrawLine( 0, h - 1, w, h - 1 ) end

	end,
	-- 5: Running stripe along the top and bottom edges
	function( self, w, h )

		local x = w * self.fraction - w * HALF
		local length = w * STRIPE_WIDTH

		if isBlockFill( self ) then
			local startX, _, width, step, count = blockLayout( w, h, 0 )
			local first, last = marqueeRange( startX, step, count, x, length )
			drawDashes( startX, width, step, first, last, h )
		else
			surface.DrawLine( x, 0, x + length, 0 )
			surface.DrawLine( x, h - 1, x + length, h - 1 )
		end

		advanceStripe( self )

	end,
}

--[[
	Initialize default state and colors. The drawing type is resolved in Paint.
]]--
function PANEL:Init()

	self:SetMouseInputEnabled( true )
	self:SetContentAlignment( ALIGN_CENTER )
	self:SetFont( TeraLib.vgui.DEFAULT_FONT )
	self:SetText( '' )

	self.fraction = 0
	self.enabled = true
	self.select = false

	self.color = TeraLib.vgui.appearance.button
	-- No hoverColor: the hover is calculated from the current color, see TeraLib.util.HoverColor
	self.fractionColor = TeraLib.vgui.appearance.accent
	self.selectionColor = TeraLib.vgui.appearance.active

	self.fractionOnHover = false
	self.fractionType = nil

end

--[[
	Configure button from a data table.
	@param data table - configuration parameters
		- text: string - button label
		- font: string - font name
		- size: table {x, y}
		- pos: table {x, y}
		- alignment: number - content alignment (1-9, numpad layout)
		- dock: number
		- dockMargin: table {l, t, r, b}
		- buttonColor: Color - base background color
		- hoverColor: Color - color when hovered, TeraLib.util.HoverColor of buttonColor by default
		- fractionColor: Color - color for the fraction animation
		- selectColor: Color - color for the 'select' overlay state
		- DoClick: function(self) - called on click (sound is played automatically)
		- disable: boolean - if true, button is disabled and visually darkened
		- noBgColor: boolean - true outlined, false filled, the button style of the theme if omitted
		- buttonStyle: number - BASIC or TRANSPARENT, overrides the theme button style when noBgColor is omitted
		- fractionType: number 1..5 - animation style for the fraction overlay
		- fractionOnHover: boolean - animate fraction in/out based on hover
		- type: number - 1 filled, >1 outlined fraction draw, follows the button style if omitted
		- think: function(self) - custom Think hook
		- icon: string|IMaterial - square icon on the left side, the text is shifted past it
		- fillStyle: number - FILL_SOLID or FILL_BLOCKS for fraction types 1 and 5, the theme style if omitted.
		  Outlined buttons get dashed edges on the same grid instead of blocks
]]--
function PANEL:SetupFromData( data )

	data.alignment = data.alignment or ALIGN_CENTER

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.text then self:SetText( data.text ) end
	if data.font then self:SetFont( data.font ) end
	self:SetContentAlignment( data.alignment )

	if data.buttonColor then self.color = data.buttonColor end
	if data.hoverColor then self.hoverColor = data.hoverColor end
	if data.fractionColor then self.fractionColor = data.fractionColor end
	if data.selectColor then self.selectionColor = data.selectColor end

	if data.DoClick then
		self.DoClick = function( s )
			s:playClickSound()
			data.DoClick( s )
		end
	end

	if data.disable then self:SetEnabled( not data.disable ) end

	-- nil follows the button style of the theme, so the user's choice applies to every button not set explicitly
	self.noBgColor = data.noBgColor
	self.fractionDrawType = data.type
	self.fractionType = data.fractionType
	self.fractionOnHover = data.fractionOnHover or false

	-- Auto-set fractionType if fractionOnHover is enabled
	if not self.fractionType and self.fractionOnHover then
		self.fractionType = DEFAULT_FRACTION_TYPE
	end


	if data.think then self.customThink = data.think end
	if data.icon then self:SetIcon( data.icon ) end
	if data.fillStyle then self.fillStyle = data.fillStyle end
	if data.buttonStyle then self.buttonStyle = data.buttonStyle end

end

--[[
	Set the icon drawn on the left side of the button.
	@param icon string|IMaterial|nil - material path or material, nil removes the icon
]]--
function PANEL:SetIcon( icon )

	self.iconMaterial = isstring( icon ) and Material( icon, ICON_MATERIAL_FLAGS ) or icon
	self.iconInset = nil
	self:SetTextInset( 0, 0 )
	self:InvalidateLayout()

end

--[[
	Shift the text past the icon. The icon is square and as tall as the button,
	so the inset is the button height; it is only reapplied when the height changes.
]]--
function PANEL:PerformLayout( w, h )

	DLABEL.PerformLayout( self, w, h )

	if not self.iconMaterial or self.iconInset == h then return end
	self.iconInset = h
	self:SetTextInset( h, 0 )

end

--[[
	Play the button click sound. Also used by TeraLibSwitch.
]]--
function PANEL:playClickSound()
	surface.PlaySound( CLICK_SOUND )
end

--[[
	Enable or disable the button. When disabled the click handler is replaced
	with a no-op and the base/hover colors are darkened to convey the state.
	@param enable boolean - true to enable, false to disable
]]--
function PANEL:SetEnabled( enable )

	if self.enabled == enable then return end
	self.enabled = enable

	if enable then
		-- Enable button - restore original click handler and colors
		self.DoClick = self.oldClick
		self.color = self.oldColor
		self.hoverColor = self.oldHoverColor
		return
	end

	self.oldClick = self.DoClick
	self.oldColor = self.color
	self.oldHoverColor = self.hoverColor
	self.DoClick = function() end

	local baseColor = self.color
	self.color = Color(
		math.max( 0, baseColor.r - DARKEN_AMOUNT ),
		math.max( 0, baseColor.g - DARKEN_AMOUNT ),
		math.max( 0, baseColor.b - DARKEN_AMOUNT )
	)
	self.hoverColor = self.color

end

--[[
	Advance the fraction animation in/out based on hover when fractionOnHover is enabled.
	@param hover boolean - whether the button is hovered
]]--
function PANEL:updateFraction( hover )

	if not self.fractionOnHover then return end

	local speed = FrameTime() * FRACTION_ANIM_SPEED

	if hover and self.fraction < 1 then
		self.fraction = self.fraction + speed
	elseif not hover and self.fractionType and self.fractionType > 0 and self.fraction > 0 then
		self.fraction = self.fraction - speed
	end

	self.fraction = math.Clamp( self.fraction, 0, 1 )

end

--[[
	Per-frame update: handles the cursor (hand/no), advances the fraction
	animation when fractionOnHover is enabled and dispatches to a customThink
	callback when one was supplied via SetupFromData.
]]--
function PANEL:Think()

	local hover = self:IsHovered()

	if hover then self:SetCursor( self.enabled and 'hand' or 'no' ) end

	self:updateFraction( hover )

	if self.customThink then self:customThink() end

end

--[[
	Render the button: base or hover background, optional select overlay and
	optional fraction animation overlay.
	@param w number - panel width
	@param h number - panel height
]]--
function PANEL:Paint( w, h )

	-- Resolved every frame, so a theme or preview style change shows without recreating the button
	local outlined = self:isOutlined()
	local buttonType = BUTTON_TYPES[ outlined and TYPE_OUTLINED or TYPE_FILLED ]

	local hovered = self:IsHovered()

	if hovered then
		surface.SetDrawColor( self.hoverColor or TeraLib.util.HoverColor( self.color ) )
		buttonType.hover( self, w, h )
	else
		surface.SetDrawColor( self.color )
		buttonType.paint( self, w, h )
	end

	-- The selection is hovered too, otherwise it would cover the hover
	if self.select then
		surface.SetDrawColor( hovered and TeraLib.util.HoverColor( self.selectionColor ) or self.selectionColor )
		buttonType.selection( self, w, h )
	end

	if not self.fractionType then return end

	local outlinedFraction = outlined
	if self.fractionDrawType then outlinedFraction = self.fractionDrawType > TYPE_FILLED end

	surface.SetDrawColor( self.fractionColor )
	local paints = outlinedFraction and BUTTON_TRANSPARENT_PAINTS or BUTTON_PAINTS
	paints[ self.fractionType ]( self, w, h )

end

-- Text color of the theme instead of the skin one, SetTextColor still overrides it
function PANEL:UpdateColours()
	self:SetTextStyleColor( TeraLib.vgui.appearance.text )
end

-- Explicit noBgColor wins, then the button's own buttonStyle, then the theme
function PANEL:isOutlined()

	if self.noBgColor ~= nil then return self.noBgColor end
	return ( self.buttonStyle or TeraLib.vgui.appearance.buttonStyle ) == TRANSPARENT

end

--[[
	Draw the icon above the fraction overlay, the same layer as the text.
	@param w number - panel width
	@param h number - panel height
]]--
function PANEL:PaintOver( w, h )

	if not self.iconMaterial then return end

	local size = h * ICON_SIZE_RATIO
	local offset = ( h - size ) * HALF

	surface.SetDrawColor( color_white )
	surface.SetMaterial( self.iconMaterial )
	surface.DrawTexturedRect( offset, offset, size, size )

end

vgui.Register( 'TeraLibColorableButton', PANEL, 'DLabel' )
