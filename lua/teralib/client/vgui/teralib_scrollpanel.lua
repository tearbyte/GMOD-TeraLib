
local SCROLLBAR_RIGHT_MARGIN = 20
local SHOWPOS_OFFSET = 20

-- Not self.BaseClass, so the inheriting panels don't call back into it
local DSCROLLPANEL = baseclass.Get( 'DScrollPanel' )

local PANEL = {}

function TeraLib.vgui.StyleScrollbar( scrollbar, colors )

	local app = TeraLib.vgui.appearance
	colors = colors or {}

	local trackColor = colors.track or app.scrollTrack
	local buttonColor = colors.button or app.button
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

function PANEL:Init()

	self.offset = 0
	self.canvasSize = 0

end

function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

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

	local trackColor = data.lineBkgColor or TeraLib.vgui.appearance.scrollTrack
	local fractionColor = data.fractionColor or TeraLib.vgui.appearance.accent
	local showPosOffset = TeraLib.util.ScrH( SHOWPOS_OFFSET )
	local scrollPanel = self

	function scrollbar:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, trackColor )
		draw.RoundedBox( 0, 0, 0, w, h * scrollPanel.offset + showPosOffset, fractionColor )
	end

end

function PANEL:OnVScroll( scroll )

	-- Without the base only the scrollbar moves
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
