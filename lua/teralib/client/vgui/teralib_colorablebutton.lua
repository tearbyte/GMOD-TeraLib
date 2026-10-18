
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

local PANEL = {}

-- Button drawing types
local BUTTON_TYPES = {
	-- Standard button (filled)
	{
		paint = function( self, w, h )
			draw.RoundedBox( 0, 0, 0, w, h, self.color )
		end,
		hover = function( self, w, h )
			draw.RoundedBox( 0, 0, 0, w, h, self.hoverColor )
		end,
		selection = function( self, w, h )
			draw.RoundedBox( 0, 0, 0, w, h, self.selectionColor )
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

-- Fraction animation types (filled)
local BUTTON_PAINTS = {
	-- 1: Left to right
	function( self, w, h )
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

		draw.RoundedBox( 0, w * self.fraction - w * HALF, 0, w * STRIPE_WIDTH, h, self.fractionColor )
		self.fraction = ( self.fraction + FrameTime() * STRIPE_SPEED ) % STRIPE_PERIOD

	end
}

-- Fraction animation types (outlined)
local BUTTON_TRANSPARENT_PAINTS = {
	-- 1: Left to right
	function( self, w, h )

		surface.DrawLine( 0, 0, w * self.fraction, 0 )
		surface.DrawLine( 0, h - 1, w * self.fraction, h - 1 )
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
}

--[[
	Initialize default state, color set and clear all paint hooks. Final
	hooks (basicPaint, hoverPaint, selectionPaint, fractionPaint) are
	assigned by SetupFromData based on the requested type.
]]--
function PANEL:Init()

	-- Base setup
	self:SetMouseInputEnabled( true )
	self:SetContentAlignment( ALIGN_CENTER )
	self:SetFont( TeraLib.vgui.DEFAULT_FONT )
	self:SetText( '' )

	-- State variables
	self.fraction = 0
	self.enabled = true
	self.select = false

	-- Default colors
	self.color = TeraLib.vgui.appearance.button
	self.hoverColor = TeraLib.vgui.appearance.buttonHover
	self.fractionColor = TeraLib.vgui.appearance.accent
	self.selectionColor = TeraLib.vgui.appearance.active

	-- Drawing functions (set in SetupFromData)
	self.hoverPaint = nil
	self.basicPaint = nil
	self.selectionPaint = nil
	self.fractionPaint = nil

	-- Animation settings
	self.fractionOnHover = false
	self.fractionType = nil
	self.noBgColor = false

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
		- hoverColor: Color - color when hovered
		- fractionColor: Color - color for the fraction animation
		- selectColor: Color - color for the 'select' overlay state
		- DoClick: function(self) - called on click (sound is played automatically)
		- disable: boolean - if true, button is disabled and visually darkened
		- noBgColor: boolean - use the outlined drawing type
		- fractionType: number 1..5 - animation style for the fraction overlay
		- fractionOnHover: boolean - animate fraction in/out based on hover
		- type: number - 1 filled, >1 outlined fraction draw
		- think: function(self) - custom Think hook
]]--
function PANEL:SetupFromData( data )

	-- Default alignment
	data.alignment = data.alignment or ALIGN_CENTER

	-- Base parameters from Label
	if data.text then self:SetText( data.text ) end
	if data.size then self:SetSize( data.size.x, data.size.y ) end
	if data.pos then self:SetPos( data.pos.x, data.pos.y ) end
	if data.font then self:SetFont( data.font ) end
	self:SetContentAlignment( data.alignment )
	if data.dock then self:Dock( data.dock ) end

	if data.dockMargin then
		self:DockMargin( data.dockMargin[ 1 ], data.dockMargin[ 2 ], data.dockMargin[ 3 ], data.dockMargin[ 4 ] )
	end

	-- Colors
	if data.buttonColor then self.color = data.buttonColor end
	if data.hoverColor then self.hoverColor = data.hoverColor end
	if data.fractionColor then self.fractionColor = data.fractionColor end
	if data.selectColor then self.selectionColor = data.selectColor end

	-- DoClick with sound
	if data.DoClick then
		self.DoClick = function( s )
			s:playClickSound()
			data.DoClick( s )
		end
	end

	-- enabled/disabled state
	if data.disable then self:SetEnabled( not data.disable ) end

	-- Drawing type configuration
	self.noBgColor = data.noBgColor or false
	self.fractionType = data.fractionType
	self.fractionOnHover = data.fractionOnHover or false

	-- Auto-set fractionType if fractionOnHover is enabled
	if not self.fractionType and self.fractionOnHover then
		self.fractionType = DEFAULT_FRACTION_TYPE
	end

	-- Choose drawing type
	local buttonType = BUTTON_TYPES[ self.noBgColor and TYPE_OUTLINED or TYPE_FILLED ]
	self.hoverPaint = buttonType.hover
	self.basicPaint = buttonType.paint
	self.selectionPaint = buttonType.selection

	-- Choose fraction animation type: outlined for type > 1, filled otherwise
	if self.fractionType then
		local paints = ( data.type and data.type > TYPE_FILLED ) and BUTTON_TRANSPARENT_PAINTS or BUTTON_PAINTS
		self.fractionPaint = paints[ self.fractionType ]
	end

	-- Custom Think function
	if data.think then self.customThink = data.think end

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

	-- Disable button
	self.oldClick = self.DoClick
	self.oldColor = self.color
	self.oldHoverColor = self.hoverColor
	self.DoClick = function() end

	-- Darken colors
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

	-- Cursor
	if hover then self:SetCursor( self.enabled and 'hand' or 'no' ) end

	self:updateFraction( hover )

	-- Custom Think logic
	if self.customThink then self:customThink() end

end

--[[
	Render the button: base or hover background, optional select overlay and
	optional fraction animation overlay.
	@param w number - panel width
	@param h number - panel height
]]--
function PANEL:Paint( w, h )

	local hover = self:IsHovered()

	-- Base or hover drawing
	if hover then
		surface.SetDrawColor( self.hoverColor )
		self:hoverPaint( w, h )
	else
		surface.SetDrawColor( self.color )
		self:basicPaint( w, h )
	end

	-- Selection state drawing
	if self.select then
		surface.SetDrawColor( self.selectionColor )
		self:selectionPaint( w, h )
	end

	-- Fraction animation drawing
	if not ( self.fractionType and self.fractionPaint ) then return end
	surface.SetDrawColor( self.fractionColor )
	self:fractionPaint( w, h )

end

-- Component registration
vgui.Register( 'TeraLibColorableButton', PANEL, 'DLabel' )
