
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
local KNOB_OUTER_PADDING = 0.05
local KNOB_OUTER_SIZE = 0.9
local KNOB_INNER_PADDING = 0.15
local KNOB_INNER_SIZE = 0.7
local KNOB_TYPE_THRESHOLD = 2
local KNOB_WIDTH_MULTIPLIER = 2
local POS_ACTIVE = 0.5
local POS_INACTIVE = 0
local POS_STEP = 0.05
local POS_NORMALIZE = 2
local DEFAULT_SWITCH_TYPE = 1

local PANEL = {}

-- Switch drawing types
local SWITCH_PAINTS = {
	-- 1: Plain square
	function( self, w, h )
		draw.RoundedBox( 0, 0, 0, w, h, self.activeColor )
	end,
	-- 2: Plain with rounded corners
	function( self, w, h )
		draw.RoundedBox( h * HALF, 0, 0, w, h, self.activeColor )
	end,
	-- 3: Switch with knob (square)
	function( self, w, h )

		draw.RoundedBox( 0, 0, 0, w, h, self.activeColor )
		draw.RoundedBox( 0, h * KNOB_OUTER_PADDING + self.butPos * w, h * KNOB_OUTER_PADDING, h * KNOB_OUTER_SIZE, h * KNOB_OUTER_SIZE, self.buttonColor )

	end,
	-- 4: Switch with double knob (square)
	function( self, w, h )

		draw.RoundedBox( 0, 0, 0, w, h, self.bgColor )
		draw.RoundedBox( 0, h * KNOB_OUTER_PADDING + self.butPos * w, h * KNOB_OUTER_PADDING, h * KNOB_OUTER_SIZE, h * KNOB_OUTER_SIZE, self.buttonColor )
		draw.RoundedBox( 0, h * KNOB_INNER_PADDING + self.butPos * w, h * KNOB_INNER_PADDING, h * KNOB_INNER_SIZE, h * KNOB_INNER_SIZE, self.activeColor )

	end,
	-- 5: Switch with knob (rounded)
	function( self, w, h )

		draw.RoundedBox( h * HALF, 0, 0, w, h, self.activeColor )
		draw.RoundedBox( h * HALF, h * KNOB_OUTER_PADDING + self.butPos * w, h * KNOB_OUTER_PADDING, h * KNOB_OUTER_SIZE, h * KNOB_OUTER_SIZE, self.buttonColor )

	end,
	-- 6: Switch with double knob (rounded)
	function( self, w, h )

		draw.RoundedBox( h * HALF, 0, 0, w, h, self.bgColor )
		draw.RoundedBox( h * HALF, h * KNOB_OUTER_PADDING + self.butPos * w, h * KNOB_OUTER_PADDING, h * KNOB_OUTER_SIZE, h * KNOB_OUTER_SIZE, self.buttonColor )
		draw.RoundedBox( h * HALF, h * KNOB_INNER_PADDING + self.butPos * w, h * KNOB_INNER_PADDING, h * KNOB_INNER_SIZE, h * KNOB_INNER_SIZE, self.activeColor )

	end,
}

--[[
	Initialize the switch state (inactive by default), default colors and the
	active draw type. Inherits ColorableButton initialization first.
]]--
function PANEL:Init()

	-- Call parent Init
	self.BaseClass.Init( self )

	-- Switch state variables
	self.active = false
	self.butPos = POS_INACTIVE

	-- Default colors
	self.activeColorTarget = TeraLib.vgui.appearance.switchOn
	self.inactiveColorTarget = TeraLib.vgui.appearance.switchOff
	self.activeColor = Color( 0, 0, 0 ) -- Own object, mutated in place by updateActiveColor
	self.buttonColor = TeraLib.vgui.appearance.button
	self.bgColor = TeraLib.vgui.appearance.surface

	-- Switch type
	self.switchType = DEFAULT_SWITCH_TYPE

	self:updateActiveColor()

end

--[[
	Configure the switch from a data table.
	@param data table - configuration parameters
		- type: number 1..6 - visual style (1-2 plain, 3-6 with sliding knob)
		- height: number - switch height (width is auto-derived from type)
		- noBgColor: boolean - use buttonHover/surface colors instead of switchOn/switchOff
		- activeColor: Color - color used when the switch is active
		- inactiveColor: Color - color used when the switch is inactive
		- buttonColor: Color - knob color
		- color: Color - background color (used by double-knob types)
		- active: boolean - initial state
		- OnToggle: function(self, active) - callback when state changes
]]--
function PANEL:SetupFromData( data )

	-- Switch type
	data.type = data.type or DEFAULT_SWITCH_TYPE
	self.switchType = data.type

	-- Size depends on type
	if data.type > KNOB_TYPE_THRESHOLD then
		-- Knob types - width is twice the height
		data.size = { x = data.height * KNOB_WIDTH_MULTIPLIER, y = data.height }
	else
		-- Plain types - square
		data.size = { x = data.height, y = data.height }
	end

	-- Colors
	if data.noBgColor then
		self.activeColorTarget = data.activeColor or TeraLib.vgui.appearance.buttonHover
		self.inactiveColorTarget = data.inactiveColor or TeraLib.vgui.appearance.surface
	else
		self.activeColorTarget = data.activeColor or TeraLib.vgui.appearance.switchOn
		self.inactiveColorTarget = data.inactiveColor or TeraLib.vgui.appearance.switchOff
	end

	if data.buttonColor then self.buttonColor = data.buttonColor end
	if data.color then self.bgColor = data.color end

	-- Initial state
	self.active = data.active or false

	self.butPos = self.active and POS_ACTIVE or POS_INACTIVE
	self:updateActiveColor()

	-- Callback
	self.OnToggle = data.OnToggle

	-- Call parent SetupFromData for base parameters
	-- But without DoClick since we override it
	local doClick = data.DoClick
	data.DoClick = nil
	self.BaseClass.SetupFromData( self, data )
	data.DoClick = doClick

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
	Per-frame update: animate the knob position and interpolate the active color
	between activeColorTarget and inactiveColorTarget based on the knob progress.
]]--
function PANEL:Think()

	if self:IsHovered() then self:SetCursor( 'hand' ) end

	local oldPos = self.butPos

	-- Knob position animation
	if self.active and self.butPos < POS_ACTIVE then
		self.butPos = self.butPos + POS_STEP
	elseif not self.active and self.butPos > POS_INACTIVE then
		self.butPos = self.butPos - POS_STEP
	end

	-- Clamp butPos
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
	Dispatch to the active draw routine selected by switchType.
	@param w number - panel width
	@param h number - panel height
]]--
function PANEL:Paint( w, h )
	SWITCH_PAINTS[ self.switchType ]( self, w, h )
end

vgui.Register( 'TeraLibSwitch', PANEL, 'TeraLibColorableButton' )
