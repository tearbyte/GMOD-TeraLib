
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

local ANIMS = {
	-- ZEROTOFULL
	function( self )

		local frt = TeraLib.vgui.lastFrameTime / TeraLib.vgui.GetAnimTime( self.animTime )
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

	-- SHUTTER
	function( self )

		local frt = TeraLib.vgui.lastFrameTime / TeraLib.vgui.GetAnimTime( self.animTime )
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
		if self.center then self:SetPos( TeraLib.util.centerX - targetW * HALF, TeraLib.util.centerY - targetH * HALF ) end

	end,

	-- TVLIKE
	function( self )

		local frt = TeraLib.vgui.lastFrameTime / TeraLib.vgui.GetAnimTime( self.animTime )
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

function PANEL:Init()

	self.open = false
	self.size = { 0, 0 }
	self.pos = nil
	self.center = false
	self.animTime = DEFAULT_ANIM_TIME
	self.opennessX = 0
	self.opennessY = 0

	self.isDragging = false
	self.offsetX = 0
	self.offsetY = 0

	self.drawWindow = vgui.Create( 'DPanel', self )
	self.drawWindow:Dock( FILL )
	self.drawWindow:SetBackgroundColor( TeraLib.vgui.appearance.background )

	self.workspace = vgui.Create( 'DPanel', self )
	self.workspace:SetBackgroundColor( color_transparent )
	self.workspace:Dock( FILL )

	self.workspace.parent = self.drawWindow
	self.workspace.Hide = function( s ) self:WindowHide() end
	self.workspace.Show = function( s ) self:WindowShow() end
	self.workspace.Remove = function( s ) self:Remove() end

end

function PANEL:SetupFromData( data )

	if data.size then
		self:SetSize( data.size.x, data.size.y )
		self.size = { data.size.x, data.size.y }
		self.workspace.size = { data.size.x, data.size.y }
		self.opennessX = 1
		self.opennessY = 1
	end

	if data.pos then
		self:SetPos( data.pos.x, data.pos.y )
		self.pos = data.pos
	end

	if data.center then
		self:Center()
		self.center = true
	end

	if data.color then self.drawWindow:SetBackgroundColor( data.color ) end

	if not data.noPopup then self:MakePopup() end

	if not data.noUpperFrame then
		self:buildUpperFrame( data )
	end

	self.anim = ANIMS[ data.anim or TeraLib.vgui.appearance.anim ]
	self.animTime = data.animTime or DEFAULT_ANIM_TIME

	if not data.dontHide then self:HideNow() end

	table.insert( TeraLib.vgui.windows, self )

end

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

	self.title = vgui.Create( 'TeraLibLabel', self.upperFrame )
	self.title:SetupFromData( {
		dock = LEFT,
		dockMargin = { margX, margY, TeraLib.util.ScrW( TITLE_RIGHT_MARGIN ), margY },
		size = { x = upfX * TITLE_WIDTH_RATIO, y = upfY - TeraLib.util.ScrH( TITLE_INNER_PADDING ) },
		font = data.font,
		text = data.text or '',
		alignment = TITLE_ALIGNMENT_LEFT
	} )

	if not data.noClose then
		self.closeButton = vgui.Create( 'TeraLibColorableButton', self.upperFrame )
		self.closeButton:SetupFromData( {
			text = 'X',
			font = data.font,
			size = { x = upfY, y = upfY },
			dock = RIGHT,
			DoClick = function() self.workspace:Hide() end
		} )
	end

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

function PANEL:GetWorkspace()
	return self.workspace
end

function PANEL:GetOpenness()
	return self.opennessX, self.opennessY
end

function PANEL:SetOpenness( x, y )

	self.opennessX = x
	self.opennessY = y

end

function PANEL:WindowShow()

	self.open = true
	self:Think()

end

function PANEL:WindowHide()
	self.open = false
end

function PANEL:HideNow()

	self.open = false
	self:SetOpenness( 0, 0 )
	self:Hide()

end

function PANEL:ShowNow()

	self.open = true
	self:SetOpenness( 1, 1 )
	self:Show()

end

function PANEL:Think()

	if self.anim then
		self:anim()
	elseif self.open then
		self:Show()
	else
		self:Hide()
	end

	if not self.isDragging then return end
	local x, y = gui.MousePos()
	self:SetPos( x - self.offsetX, y - self.offsetY )

end

vgui.Register( 'TeraLibWindow', PANEL, 'EditablePanel' )
