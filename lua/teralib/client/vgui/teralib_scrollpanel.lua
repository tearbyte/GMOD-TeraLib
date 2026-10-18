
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

local PANEL = {}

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

	if not data then return end

	-- Dock margins (must be set before Dock; right margin reserved for scrollbar)
	if data.dockMargin then
		self:DockMargin( data.dockMargin[ 1 ], data.dockMargin[ 2 ], TeraLib.util.ScrW( SCROLLBAR_RIGHT_MARGIN ), data.dockMargin[ 4 ] )
	end

	if data.dock then self:Dock( data.dock ) end

	if data.dockPadding then
		self:DockPadding( data.dockPadding[ 1 ], data.dockPadding[ 2 ], data.dockPadding[ 3 ], data.dockPadding[ 4 ] )
	end

	if data.size then self:SetSize( data.size.x, data.size.y ) end
	if data.pos then self:SetPos( data.pos.x, data.pos.y ) end

	-- Scrollbar setup
	local scrollbar = self:GetVBar()

	-- Colors
	local lineBkgColor = data.lineBkgColor or TeraLib.vgui.appearance.scrollPanelColor
	local buttonColor = data.buttonColor or TeraLib.vgui.appearance.buttonColor
	local buttonHoverColor = data.buttonHoverColor or TeraLib.vgui.appearance.hover
	local gripColor = data.gripColor or TeraLib.vgui.appearance.scrollHead
	local fractionColor = data.fractionColor or TeraLib.vgui.appearance.fraction
	local showPos = data.showPos or false
	local showPosOffset = TeraLib.util.ScrH( SHOWPOS_OFFSET )

	-- Save reference to panel for offset access
	scrollbar.scrollPanel = self

	-- Scrollbar background drawing
	function scrollbar:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, lineBkgColor )
		if not showPos then return end
		draw.RoundedBox( 0, 0, 0, w, h * self.scrollPanel.offset + showPosOffset, fractionColor )
	end

	-- Button setup
	scrollbar.btnUp:SetImage( 'icon16/bullet_arrow_up.png' )
	scrollbar.btnDown:SetImage( 'icon16/bullet_arrow_down.png' )

	-- Up button drawing
	function scrollbar.btnUp:Paint( w, h )
		local color = self:IsHovered() and buttonHoverColor or buttonColor
		draw.RoundedBox( 0, 0, 0, w, h, color )
	end

	-- Down button drawing
	function scrollbar.btnDown:Paint( w, h )
		local color = self:IsHovered() and buttonHoverColor or buttonColor
		draw.RoundedBox( 0, 0, 0, w, h, color )
	end

	-- Grip drawing
	function scrollbar.btnGrip:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, gripColor )
	end

end

--[[
	Callback invoked by DScrollPanel when the user scrolls vertically.
	Caches the canvas size and updates the normalized offset (0..1) used
	by the scrollbar's fraction overlay.
	@param scroll number - current vertical scroll value (negative)
]]--
function PANEL:OnVScroll( scroll )

	local _, canvasSize = self:GetCanvas():GetSize()
	self.canvasSize = canvasSize

	if self.canvasSize <= 0 then
		self.offset = 0
		return
	end

	self.offset = -scroll / self.canvasSize

end

vgui.Register( 'TeraLibScrollPanel', PANEL, 'DScrollPanel' )
