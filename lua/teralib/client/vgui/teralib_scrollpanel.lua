
--[[
	TeraLib ScrollPanel Component
	Scroll panel with custom scrollbar drawing

	Base class: DScrollPanel
	Usage:
		local scroll = vgui.Create( 'TeraLibScrollPanel', parent )
		scroll:SetupFromData( {
			dock = FILL,
			showPos = true
		} )
]]--

local SCROLLBAR_RIGHT_MARGIN = 20
local SHOWPOS_OFFSET = 20

-- Not self.BaseClass, so panels inheriting this one don't call back into it
local DSCROLLPANEL = baseclass.Get( 'DScrollPanel' )

local PANEL = {}

--[[
	Apply the TeraLib look to a vertical scrollbar. Shared with TeraLibListView.
	@param scrollbar Panel - DVScrollBar instance
	@param colors table - optional { track, button, buttonHover, grip }, missing keys use the theme
]]--
function TeraLib.vgui.StyleScrollbar( scrollbar, colors )

	local app = TeraLib.vgui.appearance
	colors = colors or {}

	local trackColor = colors.track or app.scrollTrack
	local buttonColor = colors.button or app.button
	-- Calculated from buttonColor if not given, see TeraLib.util.HoverColor
	local buttonHoverColor = colors.buttonHover
	local gripColor = colors.grip or app.scrollGrip

	function scrollbar:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, trackColor )
	end

	scrollbar.btnUp:SetImage( 'icon16/bullet_arrow_up.png' )
	scrollbar.btnDown:SetImage( 'icon16/bullet_arrow_down.png' )

	local function paintButton( button, w, h )
		draw.RoundedBox( 0, 0, 0, w, h, button:IsHovered() and ( buttonHoverColor or TeraLib.util.HoverColor( buttonColor ) ) or buttonColor )
	end

	scrollbar.btnUp.Paint = paintButton
	scrollbar.btnDown.Paint = paintButton

	function scrollbar.btnGrip:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, self:IsHovered() and TeraLib.util.HoverColor( gripColor ) or gripColor )
	end

end

--[[
	Initialize scroll offset and cached canvas size used by the scrollbar painter.
]]--
function PANEL:Init()

	self.offset = 0
	self.canvasSize = 0

end

--[[
	Configure the panel and restyle the vertical scrollbar.
	@param data table - configuration parameters
		- dock: number - dock mode
		- dockMargin: table {l, t, r, b} - margins; the right margin is overridden
		  with SCROLLBAR_RIGHT_MARGIN to reserve room for the scrollbar
		- dockPadding: table {l, t, r, b} - inner padding
		- size: table {x, y} - explicit size
		- pos: table {x, y} - explicit position
		- lineBkgColor: Color - scrollbar background color
		- buttonColor: Color - up/down button color
		- buttonHoverColor: Color - up/down button color when hovered
		- gripColor: Color - scrollbar grip color
		- fractionColor: Color - filled fraction color when showPos is true
		- showPos: boolean - if true, draws a fraction overlay representing scroll position
]]--
function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	-- Right margin is reserved for the scrollbar
	if data.dockMargin then
		self:DockMargin( data.dockMargin[ 1 ], data.dockMargin[ 2 ], TeraLib.util.ScrW( SCROLLBAR_RIGHT_MARGIN ), data.dockMargin[ 4 ] )
	end

	local scrollbar = self:GetVBar()
	TeraLib.vgui.StyleScrollbar( scrollbar, {
		track = data.lineBkgColor,
		button = data.buttonColor,
		buttonHover = data.buttonHoverColor,
		grip = data.gripColor,
	} )

	if not data.showPos then return end

	-- Scroll position overlay on top of the track
	local trackColor = data.lineBkgColor or TeraLib.vgui.appearance.scrollTrack
	local fractionColor = data.fractionColor or TeraLib.vgui.appearance.accent
	local showPosOffset = TeraLib.util.ScrH( SHOWPOS_OFFSET )
	local scrollPanel = self

	function scrollbar:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, trackColor )
		draw.RoundedBox( 0, 0, 0, w, h * scrollPanel.offset + showPosOffset, fractionColor )
	end

end

--[[
	Callback invoked by DScrollPanel when the user scrolls vertically.
	Caches the canvas size and updates the normalized offset (0..1) used
	by the scrollbar's fraction overlay.
	@param scroll number - current vertical scroll value (negative)
]]--
function PANEL:OnVScroll( scroll )

	-- The base moves the canvas, without it only the scrollbar moves
	DSCROLLPANEL.OnVScroll( self, scroll )

	local _, canvasSize = self:GetCanvas():GetSize()
	self.canvasSize = canvasSize

	if self.canvasSize <= 0 then
		self.offset = 0
		return
	end

	self.offset = -scroll / self.canvasSize

end

vgui.Register( 'TeraLibScrollPanel', PANEL, 'DScrollPanel' )
