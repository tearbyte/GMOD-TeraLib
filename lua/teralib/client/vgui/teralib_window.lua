
--[[
	TeraLib Window Component
	Themed top-level window with title bar, close button, optional dragging
	and three open/close animation styles. The 'workspace' child returned by
	GetWorkspace() is what callers should treat as the window's content area;
	calling :Hide(), :Show() and :Remove() on it controls the host window.

	Base class: EditablePanel
	Usage:
		local window = vgui.Create( 'TeraLibWindow' )
		window:SetupFromData( {
			text = 'Hello',
			size = { x = 600, y = 400 },
			center = true,
			isDraggable = true
		} )
		local workspace = window:GetWorkspace()
]]--

local DEFAULT_ANIM_TIME = 0.6
local MIN_FRAME_HEIGHT_PX = 4
local UPPER_FRAME_HEIGHT = 30
local MARGIN_X_RATIO = 0.01
local MARGIN_X_MIN = 2
local MARGIN_Y_RATIO = 0.2
local MARGIN_Y_OFFSET = 4
local TITLE_WIDTH_RATIO = 0.6
local TITLE_INNER_PADDING = 4
local TITLE_RIGHT_MARGIN = 2
local TITLE_ALIGNMENT_LEFT = 4
local ANIM_SPEED_FAST = 2
local ANIM_SPEED_MEDIUM = 1.5
local HALF = 0.5

local PANEL = {}

--[[
	Window open/close animations. Each entry is invoked every Think tick while
	the window is open or closing and is responsible for tweaking the window's
	size and position via the 'openness' fields (opennessX, opennessY) which are
	normalized to the [0..1] range.

	1: ZEROTOFULL - uniform scale on both axes from the center.
	2: SHUTTER    - expands width first, then height (mimics a TV shutting off).
	3: TVLIKE     - uses ZEROTOFULL when opening and SHUTTER when closing.
]]--
local ANIMS = {
	-- 1: Uniform increase/decrease
	-- ZEROTOFULL
	function( self )

		local frt = TeraLib.vgui.LastFrameTime / ( self.animTime or DEFAULT_ANIM_TIME )
		local ox, oy = self.opennessX, self.opennessY

		if self.open then
			self:Show()
			if ox < 1 then ox = ox + frt end
			if oy < 1 then oy = oy + frt end
			if ox > 1 then ox = 1 end
			if oy > 1 then oy = 1 end
		else
			if ox > 0 then ox = ox - frt end
			if oy > 0 then oy = oy - frt end
			if ox < 0 then ox = 0 end
			if oy < 0 then oy = 0 end
		end

		self.opennessX, self.opennessY = ox, oy

		if ox == 1 and oy == 1 then return end
		if ox == 0 and oy == 0 then self:Hide() end

		local targetW, targetH = self.size[ 1 ], self.size[ 2 ]
		self:SetSize( targetW * ox, targetH * oy )
		if self.pos then self:SetPos( self.pos.x + targetW * HALF * ( 1 - ox ), self.pos.y + targetH * HALF * ( 1 - oy ) ) end
		if self.center then self:Center() end

	end,

	-- 2: Height first, then width
	-- SHUTTER
	function( self )

		local frt = TeraLib.vgui.LastFrameTime / ( self.animTime or DEFAULT_ANIM_TIME )
		local ox, oy = self.opennessX, self.opennessY
		local targetW, targetH = self.size[ 1 ], self.size[ 2 ]
		local minOy = targetH > 0 and ( TeraLib.util.ScrH( MIN_FRAME_HEIGHT_PX ) / targetH ) or 0

		if self.open then
			self:Show()
			if oy < minOy then oy = minOy end
			if ox < 1 then ox = ox + frt * ANIM_SPEED_FAST end
			if oy < 1 and ox == 1 then oy = oy + frt * ANIM_SPEED_FAST end
			if ox > 1 then ox = 1 end
			if oy > 1 then oy = 1 end
		else
			if oy > minOy then
				oy = oy - frt * ANIM_SPEED_FAST
				if oy < minOy then oy = minOy end
			end
			if oy <= minOy and ox > 0 then
				ox = ox - frt * ANIM_SPEED_MEDIUM
				if ox < 0 then ox = 0 end
			end
		end

		self.opennessX, self.opennessY = ox, oy

		if ox == 1 and oy == 1 then return end

		self:SetSize( targetW * ox, targetH * oy )
		if ox == 0 and oy <= minOy then self:Hide() end
		if self.pos then self:SetPos( self.pos.x, self.pos.y ) end
		if self.center then self:SetPos( TeraLib.util.CenterX - targetW * HALF, TeraLib.util.CenterY - targetH * HALF ) end

	end,

	-- 3: Show from first func, Hide from second
	-- TVLIKE
	function( self )

		local frt = TeraLib.vgui.LastFrameTime / ( self.animTime or DEFAULT_ANIM_TIME )
		local ox, oy = self.opennessX, self.opennessY
		local targetW, targetH = self.size[ 1 ], self.size[ 2 ]
		local minOy = targetH > 0 and ( TeraLib.util.ScrH( MIN_FRAME_HEIGHT_PX ) / targetH ) or 0

		if self.open then
			self:Show()
			if ox < 1 then ox = ox + frt end
			if oy < 1 then oy = oy + frt end
			if ox > 1 then ox = 1 end
			if oy > 1 then oy = 1 end
		else
			if oy > minOy then
				oy = oy - frt * ANIM_SPEED_FAST
				if oy < minOy then oy = minOy end
			end
			if oy <= minOy and ox > 0 then
				ox = ox - frt * ANIM_SPEED_MEDIUM
				if ox < 0 then ox = 0 end
			end
		end

		self.opennessX, self.opennessY = ox, oy

		if ox == 1 and oy == 1 then return end

		self:SetSize( targetW * ox, targetH * oy )
		if ox == 0 and oy <= minOy then self:Hide() end
		if self.pos then self:SetPos( self.pos.x + targetW * HALF * ( 1 - ox ), self.pos.y + targetH * HALF * ( 1 - oy ) ) end
		if self.center then self:Center() end

	end
}

--[[
	Initialize default state (animation flags, dragging variables) and build
	the internal panels (drawWindow background and the workspace child).
]]--
function PANEL:Init()

	-- Animation variables
	self.open = false
	self.size = { 0, 0 }
	self.pos = nil
	self.center = false
	self.animTime = DEFAULT_ANIM_TIME
	self.opennessX = 0
	self.opennessY = 0

	-- Dragging variables
	self.isDragging = false
	self.offsetX = 0
	self.offsetY = 0

	-- Build window structure
	self.drawWindow = vgui.Create( 'DPanel', self )
	self.drawWindow:Dock( FILL )
	self.drawWindow:SetBackgroundColor( TeraLib.vgui.appearance.background )

	-- Workspace (working area)
	self.workspace = vgui.Create( 'DPanel', self )
	self.workspace:SetBackgroundColor( color_transparent )
	self.workspace:Dock( FILL )

	-- Override workspace methods to control the main panel
	self.workspace.parent = self.drawWindow
	self.workspace.Hide = function( s ) self:WindowHide() end
	self.workspace.Show = function( s ) self:WindowShow() end
	self.workspace.Remove = function( s ) self:Remove() end

end

--[[
	Configure the window from a data table.
	@param data table - configuration parameters
		- size: table {x, y} - window size in pixels
		- pos: table {x, y} - explicit screen position
		- center: boolean - center on screen and keep centered while animating
		- color: Color - main background color override
		- text: string - title text
		- font: string - font for the title and close button
		- noUpperFrame: boolean - skip building the title bar
		- upperFrameColor: Color - title bar background
		- upperFrameHeight: number - title bar height (already scaled)
		- isDraggable: boolean - allow dragging by the title bar
		- noPopup: boolean - skip MakePopup()
		- anim: number - animation index (defaults to current theme's Anim)
		- animTime: number - duration of the open/close animation in seconds
		- dontHide: boolean - keep the window visible right after creation
]]--
function PANEL:SetupFromData( data )

	if not data then return end

	-- Size
	if data.size then
		self:SetSize( data.size.x, data.size.y )
		self.size = { data.size.x, data.size.y }
		self.workspace.size = { data.size.x, data.size.y }
		self.opennessX = 1
		self.opennessY = 1
	end

	-- Position and centering
	if data.pos then
		self:SetPos( data.pos.x, data.pos.y )
		self.pos = data.pos
	end

	if data.center then
		self:Center()
		self.center = true
	end

	-- Background color
	if data.color then self:SetBackgroundColor( data.color ) end

	-- MakePopup
	if not data.noPopup then self:MakePopup() end

	-- Upper frame
	if not data.noUpperFrame then
		self:buildUpperFrame( data )
	end

	-- Animation and timings
	self.anim = ANIMS[ data.anim or TeraLib.vgui.appearance.Anim ]
	self.animTime = data.animTime or DEFAULT_ANIM_TIME

	-- Hide by default
	if not data.dontHide then self:HideNow() end

	-- Register in windows list
	table.insert( TeraLib.vgui.windows, self )

end

--[[
	Build the title bar (upper frame), title label and close button.
	@param data table - the SetupFromData parameters
]]--
function PANEL:buildUpperFrame( data )

	local windX, _ = self:GetSize()

	self.upperFrame = vgui.Create( 'DPanel', self )
	self.upperFrame:SetSize( windX, data.upperFrameHeight or TeraLib.util.ScrH( UPPER_FRAME_HEIGHT ) )
	self.upperFrame:Dock( TOP )
	self.upperFrame:SetBackgroundColor( data.upperFrameColor or TeraLib.vgui.appearance.surface )

	local upfX, upfY = self.upperFrame:GetSize()
	local marginXMin = TeraLib.util.ScrW( MARGIN_X_MIN )
	local margX = upfX * MARGIN_X_RATIO > marginXMin and upfX * MARGIN_X_RATIO or marginXMin
	local margY = upfY * MARGIN_Y_RATIO - TeraLib.util.ScrH( MARGIN_Y_OFFSET )

	-- Title
	self.title = vgui.Create( 'TeraLibLabel', self.upperFrame )
	self.title:SetupFromData( {
		dock = LEFT,
		dockMargin = { margX, margY, TeraLib.util.ScrW( TITLE_RIGHT_MARGIN ), margY },
		size = { x = upfX * TITLE_WIDTH_RATIO, y = upfY - TeraLib.util.ScrH( TITLE_INNER_PADDING ) },
		font = data.font,
		text = data.text or '',
		alignment = TITLE_ALIGNMENT_LEFT
	} )

	-- Close button
	self.closeButton = vgui.Create( 'TeraLibColorableButton', self.upperFrame )
	self.closeButton:SetupFromData( {
		text = 'X',
		font = data.font,
		size = { x = upfY, y = upfY },
		dock = RIGHT,
		DoClick = function() self.workspace:Hide() end
	} )

	-- Dragging
	if not data.isDraggable then return end

	self.upperFrame.OnMousePressed = function( s, keyCode )
		if keyCode ~= MOUSE_LEFT then return end
		s:SetCursor( 'sizeall' )
		local x, y = s:ScreenToLocal( gui.MousePos() )
		self.offsetX, self.offsetY = x, y
		self.isDragging = true
	end

	self.upperFrame.OnMouseReleased = function( s )
		s:SetCursor( 'arrow' )
		self.isDragging = false
	end

end

--[[
	Return the inner workspace panel that hosts user content.
	@return Panel
]]--
function PANEL:GetWorkspace()
	return self.workspace
end

--[[
	Return the current animation progress on each axis.
	@return number, number - opennessX, opennessY (each in [0..1])
]]--
function PANEL:GetOpenness()
	return self.opennessX, self.opennessY
end

--[[
	Force a specific animation progress without triggering a transition.
	@param x number - opennessX value in [0..1]
	@param y number - opennessY value in [0..1]
]]--
function PANEL:SetOpenness( x, y )

	self.opennessX = x
	self.opennessY = y

end

--[[
	Start the show animation (called by workspace:Show()).
]]--
function PANEL:WindowShow()

	self.open = true
	self:Think()

end

--[[
	Start the hide animation (called by workspace:Hide()).
]]--
function PANEL:WindowHide()
	self.open = false
end

--[[
	Immediately hide the window with no animation.
]]--
function PANEL:HideNow()

	self.open = false
	self:SetOpenness( 0, 0 )
	self:Hide()

end

--[[
	Immediately show the window fully open with no animation.
]]--
function PANEL:ShowNow()

	self.open = true
	self:SetOpenness( 1, 1 )
	self:Show()

end

--[[
	Per-frame update: drives the open/close animation and applies the
	drag-to-move behaviour when the title bar is held down.
]]--
function PANEL:Think()

	-- Animation
	if self.anim then
		self:anim()
	elseif self.open then
		self:Show()
	else
		self:Hide()
	end

	-- Dragging
	if not self.isDragging then return end
	local x, y = gui.MousePos()
	self:SetPos( x - self.offsetX, y - self.offsetY )

end

vgui.Register( 'TeraLibWindow', PANEL, 'EditablePanel' )
