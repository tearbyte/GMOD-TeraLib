
-- Sizes in base 1920x1080 units
local POS_X_RATIO = 0.75
local WIDTH_RATIO = 0.22
local SLIDE_SPEED = 150 -- Base pixels per second
local CONTENT_MARGIN = 8
local ICON_SIZE = 40
local BAR_HEIGHT = 10
local SEPARATOR_HEIGHT = 2 -- Screen pixels between neighbouring notifications
local SIDE_MARGIN = 16
local SIDE_BOTTOM_RATIO = 0.8
local SIDE_SLIDE_SPEED = 3 -- Card widths per second
local HALF = 0.5
local MAX_ALPHA = 255
local TYPE_STRIPE_WIDTH = 4
local LINE_GAP_MULTIPLIER = 1.2

local DEFAULT_DELAY = 5
local AVATAR_SIZE = 128
local FRACTION_FILL = 1
local FRACTION_STRIPE = 5
local SOUND = 'teralib/notify.mp3'
local TIME_LEFT = '{timeleft}'

local TYPE_COLOR_KEYS = {
	[ TeraLib.notify.TYPE_GENERIC ] = 'accent',
	[ TeraLib.notify.TYPE_ERROR ] = 'notifyError',
	[ TeraLib.notify.TYPE_HINT ] = 'notifyHint',
	[ TeraLib.notify.TYPE_UNDO ] = 'notifyUndo',
	[ TeraLib.notify.TYPE_CLEANUP ] = 'notifyCleanup',
}

TeraLib.vgui.notifications = {}
local pendingNotifications = {}

local LAYOUT_ANCHORS = {
	[ TeraLib.notify.LAYOUT_BOTTOM ] = function( height ) return ScrH() - height end,
	[ TeraLib.notify.LAYOUT_SIDE ] = function( height ) return math.Round( ScrH() * SIDE_BOTTOM_RATIO ) - height end,
	[ TeraLib.notify.LAYOUT_CENTER ] = function( height ) return math.Round( ( ScrH() - height ) * HALF ) end,
}

local CONTAINER = {}

function CONTAINER:animate( panel, slotStep, slideStep )

	if not self.sideSlide then
		panel.height = math.Approach( panel.height, panel.retracting and 0 or panel.fullHeight, slotStep )
		return not ( panel.retracting and panel.height == 0 )
	end

	if panel.retracting then
		if panel.slide > 0 then
			panel.slide = math.Approach( panel.slide, 0, slideStep )
		else
			panel.height = math.Approach( panel.height, 0, slotStep )
		end

		return panel.height > 0
	end

	panel.height = math.Approach( panel.height, panel.fullHeight, slotStep )
	if panel.height == panel.fullHeight then
		panel.slide = math.Approach( panel.slide, 1, slideStep )
	end

	return true

end

function CONTAINER:Think()

	-- The context menu turns off mouse input of the container after our hook, so it's turned on here
	if not self:IsMouseInputEnabled() then self:SetMouseInputEnabled( true ) end

	local frameTime = FrameTime()
	local slotStep = self.slideSpeed * frameTime
	local slideStep = SIDE_SLIDE_SPEED * frameTime
	local now = CurTime()
	local delta = now - ( self.lastTime or now )
	local children = self:GetChildren()
	local count = #children
	local width = self:GetWide()
	local y = 0
	local previousHeight, previousX

	self.lastTime = now
	self.separatorCount = 0

	for n = 1, count do
		local panel = children[ self.newestOnTop and count - n + 1 or n ]

		if panel.endTime and panel.content:IsHovered() then
			panel.endTime = panel.endTime + delta
		end

		if panel.endTime and not panel.retracting and now >= panel.endTime then
			panel:Retract()
		end

		if panel.textTemplate then panel:updateTimeLeft( now ) end

		if not self:animate( panel, slotStep, slideStep ) then
			panel:Remove()
			continue
		end

		local height = math.Round( panel.height )

		local contentX = self.sideSlide and math.Round( width * ( 1 - panel.slide ) ) or 0
		local contentY = self.sideSlide and 0 or height - panel.fullHeight

		-- The separator shrinks with a sliding neighbour, so it never jumps in or out
		if previousHeight then
			local separator = math.min( SEPARATOR_HEIGHT, previousHeight, height )
			self.separatorCount = self.separatorCount + 1
			self.separatorX[ self.separatorCount ] = math.max( previousX, contentX )
			self.separatorY[ self.separatorCount ] = y
			self.separatorHeight[ self.separatorCount ] = separator
			y = y + separator
		end

		if panel.layoutY ~= y or panel.layoutHeight ~= height or panel.layoutX ~= contentX then
			panel.layoutY, panel.layoutHeight, panel.layoutX = y, height, contentX
			panel:SetPos( 0, y )
			panel:SetTall( height )
			panel.content:SetPos( contentX, contentY )
			if self.sideSlide then panel.content:SetAlpha( panel.slide * MAX_ALPHA ) end
		end

		y = y + height
		previousHeight, previousX = height, contentX
	end

	if self.layoutHeight == y then return end
	self.layoutHeight = y
	self:SetTall( y )
	self:SetPos( self.posX, self.anchorY( y ) )

end

function CONTAINER:Paint( w )

	surface.SetDrawColor( TeraLib.vgui.appearance.surface )
	for i = 1, self.separatorCount do
		local x = self.separatorX[ i ]
		surface.DrawRect( x, self.separatorY[ i ], w - x, self.separatorHeight[ i ] )
	end

end

vgui.Register( 'TeraLibNotificationContainer', CONTAINER, 'DPanel' )

local function getContainer()

	local container = TeraLib.vgui.notifyPanel
	if IsValid( container ) then return container end

	container = vgui.Create( 'TeraLibNotificationContainer' )
	TeraLib.vgui.notifyPanel = container
	TeraLib.vgui.notifications = {}
	table.insert( TeraLib.vgui.windows, container )

	local layout = TeraLib.vgui.appearance.notifyLayout
	local width = ScrW() * WIDTH_RATIO

	container.sideSlide = layout ~= TeraLib.notify.LAYOUT_BOTTOM
	container.newestOnTop = layout == TeraLib.notify.LAYOUT_CENTER
	container.anchorY = LAYOUT_ANCHORS[ layout ]
	container.posX = container.sideSlide and ScrW() - width - TeraLib.util.ScrW( SIDE_MARGIN ) or ScrW() * POS_X_RATIO
	container.slideSpeed = TeraLib.util.ScrH( SLIDE_SPEED )
	container.layoutHeight = 0
	container.separatorY = {}
	container.separatorHeight = {}
	container.separatorX = {}
	container.separatorCount = 0

	container:SetSize( width, 0 )
	container:SetPos( container.posX, container.anchorY( 0 ) )

	container.defaultParent = container:GetParent()
	if IsValid( g_ContextMenu ) and g_ContextMenu:IsVisible() then
		container:SetParent( g_ContextMenu )
	end

	return container

end

-- The context menu is a fullscreen popup taking all mouse input, the container lives inside it while it's open
hook.Add( 'OnContextMenuOpen', 'TeraLib.vgui.NotificationsToContextMenu', function()

	local container = TeraLib.vgui.notifyPanel
	if not IsValid( container ) then return end

	container:SetParent( g_ContextMenu )
	container:MoveToFront()

end )

hook.Add( 'OnContextMenuClose', 'TeraLib.vgui.NotificationsFromContextMenu', function()

	local container = TeraLib.vgui.notifyPanel
	if not IsValid( container ) then return end
	container:SetParent( container.defaultParent )

end )

local CONTENT = {}

-- Drawn here, so the measured height always matches the drawn lines
function CONTENT:Paint( w, h )

	local panel = self.notification
	draw.RoundedBox( 0, 0, 0, w, h, panel.bgColor )
	draw.RoundedBox( 0, 0, 0, panel.stripeWidth, h, panel.typeColor )
	draw.DrawCalculatedMultilineText( panel.lines, TeraLib.vgui.DEFAULT_FONT, panel.textX, panel.margin, panel.textColor, panel.lineGap )

end

function CONTENT:OnMousePressed()
	self.notification:click()
end

vgui.Register( 'TeraLibNotificationContent', CONTENT, 'DPanel' )

local function resolveFunction( path )

	local value = _G
	for part in string.gmatch( path, '[^.]+' ) do
		value = value[ part ]
	end

	return value

end

local NOTIFICATION = {}

function NOTIFICATION:click()

	if self.retracting then return end

	if self.onClick then
		local callback = isstring( self.onClick ) and resolveFunction( self.onClick ) or self.onClick
		callback( unpack( self.clickArgs or {} ) )
	end

	self:Retract()

end

function NOTIFICATION:Retract()

	self.retracting = true
	if self.title == nil or TeraLib.vgui.notifications[ self.title ] ~= self then return end
	TeraLib.vgui.notifications[ self.title ] = nil

end

function NOTIFICATION:setText( text )

	local font = TeraLib.vgui.DEFAULT_FONT
	surface.SetFont( font )
	local _, fontHeight = surface.GetTextSize( 'W' )

	self.lineGap = fontHeight * LINE_GAP_MULTIPLIER
	self.lines = TeraLib.util.WrapText( text, self.textWidth, font )

	local textHeight = ( #self.lines - 1 ) * self.lineGap + fontHeight
	local fullHeight = math.ceil( math.max( textHeight, self.iconSize ) + self.margin * 2 + self.barHeight )
	if fullHeight == self.fullHeight then return end

	self.fullHeight = fullHeight
	self.content:SetTall( fullHeight )
	self.layoutHeight = nil

end

function NOTIFICATION:updateTimeLeft( now )

	local seconds = math.max( math.ceil( self.endTime - now ), 0 )
	if seconds == self.shownSeconds then return end

	self.shownSeconds = seconds
	self:setText( string.Replace( self.textTemplate, TIME_LEFT, tostring( seconds ) ) )

end

local function barTimerThink( bar )

	local panel = bar.notification
	bar.fraction = 1 - ( panel.endTime - CurTime() ) / panel.delay

end

function NOTIFICATION:applyData( data )

	self.bgColor = data.color or TeraLib.vgui.appearance.background
	self.textColor = data.color and TeraLib.util.InvertColor( data.color ) or TeraLib.vgui.appearance.text
	self.typeColor = TeraLib.vgui.appearance[ TYPE_COLOR_KEYS[ data.type or TeraLib.notify.TYPE_GENERIC ] ]

	self.onClick = data.onClick
	self.clickArgs = data.clickArgs
	self.content:SetCursor( data.onClick and 'hand' or 'arrow' )

	self.delay = data.delay or DEFAULT_DELAY
	self.endTime = not data.noTimer and CurTime() + self.delay or nil

	local bar = self.bar
	-- The outlined button style of the theme doesn't apply to the bar
	bar:SetupFromData( {
		noBgColor = false,
		type = BASIC,
		fractionColor = self.typeColor,
		fractionType = ( data.noTimer and not data.fraction ) and FRACTION_STRIPE or FRACTION_FILL,
	} )
	bar.customThink = ( self.endTime and not data.fraction ) and barTimerThink or nil
	bar.fraction = data.fraction or 0

	self.shownSeconds = nil
	self.textTemplate = ( self.endTime and string.find( data.text, TIME_LEFT, 1, true ) ) and data.text or nil

	if self.textTemplate then
		self:updateTimeLeft( CurTime() )
		return
	end

	self:setText( data.text )

end

vgui.Register( 'TeraLibNotification', NOTIFICATION, 'DPanel' )

local function addIcon( panel, data )

	local holder = vgui.Create( 'DPanel', panel.content )
	holder:SetPos( panel.stripeWidth + panel.margin, panel.margin )
	holder:SetSize( panel.iconSize, panel.iconSize )
	holder:SetPaintBackground( false )
	holder:SetMouseInputEnabled( false )

	if data.icon then
		TeraLib.vgui.Image( {
			parent = holder,
			dock = FILL,
			image = isstring( data.icon ) and data.icon or nil,
			material = not isstring( data.icon ) and data.icon or nil,
		} )
		return
	end

	local avatar = vgui.Create( 'AvatarImage', holder )
	avatar:Dock( FILL )

	-- SteamID64 comes as a string from the server and as a number from older callers
	if isstring( data.avatar ) or isnumber( data.avatar ) then
		avatar:SetSteamID( tostring( data.avatar ), AVATAR_SIZE )
		return
	end

	avatar:SetPlayer( data.avatar, AVATAR_SIZE )

end

function TeraLib.vgui.Notify( data )

	-- The theme with the layout is loaded asynchronously, earlier notifications wait for it
	if not TeraLib.IsReady( 'vgui' ) then
		pendingNotifications[ #pendingNotifications + 1 ] = data
		return
	end

	-- A retracting notification is already out of the registry
	local existing = data.title ~= nil and TeraLib.vgui.notifications[ data.title ]
	if IsValid( existing ) then
		existing:applyData( data )
		return
	end

	if data.sound ~= false then surface.PlaySound( data.sound or SOUND ) end

	local container = getContainer()
	local width = container:GetWide()

	local panel = vgui.Create( 'TeraLibNotification', container )
	panel:SetSize( width, 0 )
	panel:SetPaintBackground( false )
	panel.height = 0
	panel.slide = 0

	panel.margin = TeraLib.util.ScrH( CONTENT_MARGIN )
	panel.barHeight = TeraLib.util.ScrH( BAR_HEIGHT )
	panel.iconSize = ( data.icon or data.avatar ) and TeraLib.util.ScrH( ICON_SIZE ) or 0
	panel.stripeWidth = TeraLib.util.ScrW( TYPE_STRIPE_WIDTH )
	panel.textX = panel.stripeWidth + panel.margin + ( panel.iconSize > 0 and panel.iconSize + panel.margin or 0 )
	panel.textWidth = width - panel.textX - panel.margin

	local content = vgui.Create( 'TeraLibNotificationContent', panel )
	content:SetWide( width )
	content.notification = panel
	panel.content = content

	if data.title ~= nil then
		panel.title = data.title
		TeraLib.vgui.notifications[ data.title ] = panel
	end

	panel.bar = TeraLib.vgui.ColorableButton( { parent = content, dock = BOTTOM, size = { x = 0, y = panel.barHeight } } )
	panel.bar.notification = panel
	panel.bar:SetMouseInputEnabled( false )

	if panel.iconSize > 0 then
		addIcon( panel, data )
	end

	panel:applyData( data )
	content:SetPos( 0, -panel.fullHeight )

end

function TeraLib.vgui.RemoveNotification( title )

	for i = #pendingNotifications, 1, -1 do
		if pendingNotifications[ i ].title ~= title then continue end
		table.remove( pendingNotifications, i )
	end

	local panel = TeraLib.vgui.notifications[ title ]
	if not IsValid( panel ) then return end
	panel:Retract()

end

TeraLib.OnReady( 'vgui', 'TeraLib.vgui.ShowPendingNotifications', function()

	local pending = pendingNotifications
	pendingNotifications = {}

	for _, data in ipairs( pending ) do
		TeraLib.vgui.Notify( data )
	end

end )
