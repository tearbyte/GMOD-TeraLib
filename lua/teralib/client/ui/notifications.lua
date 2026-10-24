
--[[
	TeraLib styled notifications, ported from the vgui.lua implementation (9d3b07d .. 830f9cf).
	A container in the bottom right corner grows upwards while notifications slide in by height.
	Each notification has a thin bottom ColorableButton bar: the time left, or a running stripe for noTimer ones,
	an optional icon or avatar on the left and the text. Its height fits the wrapped text.

	Unlike the old version the container alone animates and lays out the notifications once per frame
	with whole pixels. The old one let every notification move itself and the container offset in their
	own Think, with Dock TOP applied a frame later and fractional heights rounded separately, so the stack
	jittered and showed gaps. Notification content is built at full height and only revealed,
	so docking and text wrapping don't rerun every animation frame.
]]--

-- Sizes in base 1920x1080 units
local POS_X_RATIO = 0.75
local WIDTH_RATIO = 0.22
local SLIDE_SPEED = 150 -- Base pixels per second
local CONTENT_MARGIN = 8
local ICON_SIZE = 40
local BAR_HEIGHT = 10
local SEPARATOR_HEIGHT = 2 -- Screen pixels between neighbouring notifications
local SIDE_MARGIN = 16
local SIDE_BOTTOM_RATIO = 0.8 -- Bottom of the side stack, above the HUD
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
local TIME_LEFT = '{timeleft}' -- Replaced with the seconds left in timed notifications

-- Theme color of the left stripe and the bar by notification type
local TYPE_COLOR_KEYS = {
	[ TeraLib.notify.TYPE_GENERIC ] = 'accent',
	[ TeraLib.notify.TYPE_ERROR ] = 'notifyError',
	[ TeraLib.notify.TYPE_HINT ] = 'notifyHint',
	[ TeraLib.notify.TYPE_UNDO ] = 'notifyUndo',
	[ TeraLib.notify.TYPE_CLEANUP ] = 'notifyCleanup',
}

TeraLib.vgui.notifications = {} -- [ title ] = notification panel
-- Data of the notifications that came before the GUI is ready, shown in the vgui phase
local pendingNotifications = {}

-- Vertical anchor of the stack for its total height, by TeraLib.notify.LAYOUT_*
local LAYOUT_ANCHORS = {
	-- Bottom edge of the screen, the stack grows upwards
	[ TeraLib.notify.LAYOUT_BOTTOM ] = function( height ) return ScrH() - height end,
	[ TeraLib.notify.LAYOUT_SIDE ] = function( height ) return math.Round( ScrH() * SIDE_BOTTOM_RATIO ) - height end,
	-- Centered, so the stack recenters smoothly while the slots open and close
	[ TeraLib.notify.LAYOUT_CENTER ] = function( height ) return math.Round( ( ScrH() - height ) * HALF ) end,
}

local CONTAINER = {}

--[[
	Bottom layout: the slot grows and reveals the content anchored to its bottom.
	Side layouts: the slot opens empty first and the card slides in from the right,
	on retract the card slides out first and the slot closes after.
	@return boolean - false once a retracting notification is fully gone
]]--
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

--[[
	Animate and lay out the notifications in one pass with whole pixels: oldest at the top,
	or newest at the top in the centered layout, separators between neighbours,
	the container sized to their sum and anchored by the layout.
]]--
function CONTAINER:Think()

	-- Opening the context menu turns off mouse input of the container moved into it, after our hook runs,
	-- so it is turned back on here instead of in OnContextMenuOpen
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

		-- Hovering pauses the timer, so a long text can be read with the cursor on it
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

		-- Side layouts slide the card in from the right, the bottom one reveals it from below
		local contentX = self.sideSlide and math.Round( width * ( 1 - panel.slide ) ) or 0
		local contentY = self.sideSlide and 0 or height - panel.fullHeight

		-- The separator shrinks with a sliding neighbour, so it never jumps in or out, and only covers
		-- the width both neighbouring cards already cover, so it never shows next to an empty slot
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

-- Transparent, so an opening slot stays empty, only the separators between the cards are drawn
function CONTAINER:Paint( w )

	surface.SetDrawColor( TeraLib.vgui.appearance.surface )
	for i = 1, self.separatorCount do
		local x = self.separatorX[ i ]
		surface.DrawRect( x, self.separatorY[ i ], w - x, self.separatorHeight[ i ] )
	end

end

vgui.Register( 'TeraLibNotificationContainer', CONTAINER, 'DPanel' )

--[[
	Get the container, creating it after the first use or a GUI reload.
	It is registered in TeraLib.vgui.windows, so a GUI reload removes it together with its notifications,
	and the next one picks up the layout chosen in the appearance settings.
	@return Panel
]]--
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
	-- Reused every frame instead of a table per separator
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

-- The context menu is a fullscreen popup and takes all mouse input, so while it is open
-- the container lives inside it to stay hoverable and clickable. Both cover the screen from 0, 0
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

-- The text is drawn here instead of a wrapped DLabel, so the measured height always matches the drawn lines
function CONTENT:Paint( w, h )

	local panel = self.notification
	draw.RoundedBox( 0, 0, 0, w, h, panel.bgColor )
	draw.RoundedBox( 0, 0, 0, panel.stripeWidth, h, panel.typeColor )
	draw.DrawCalculatedMultilineText( panel.lines, TeraLib.vgui.DEFAULT_FONT, panel.textX, panel.margin, panel.textColor, panel.lineGap )

end

-- Clickable while the cursor is visible, e.g. with the context menu open
function CONTENT:OnMousePressed()
	self.notification:click()
end

vgui.Register( 'TeraLibNotificationContent', CONTENT, 'DPanel' )

--[[
	Find a function by its global path, e.g. 'MyAddon.OpenMenu'. Lets the server pass a click callback by name.
	@param path string
	@return function
]]--
local function resolveFunction( path )

	local value = _G
	for part in string.gmatch( path, '[^.]+' ) do
		value = value[ part ]
	end

	return value

end

local NOTIFICATION = {}

--[[
	Call the click callback with clickArgs and slide out. A retracting notification ignores clicks,
	so the callback runs once.
]]--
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

--[[
	Wrap the text and fit the notification height to it, never below the icon.
	The container slides the notification to the new height.
	@param text string
]]--
function NOTIFICATION:setText( text )

	local font = TeraLib.vgui.DEFAULT_FONT
	surface.SetFont( font )
	local _, fontHeight = surface.GetTextSize( 'W' )

	self.lineGap = fontHeight * LINE_GAP_MULTIPLIER
	self.lines = TeraLib.util.WrapText( text, self.textWidth, font )

	-- The last line takes the font height, not the full gap
	local textHeight = ( #self.lines - 1 ) * self.lineGap + fontHeight
	local fullHeight = math.ceil( math.max( textHeight, self.iconSize ) + self.margin * 2 + self.barHeight )
	if fullHeight == self.fullHeight then return end

	self.fullHeight = fullHeight
	self.content:SetTall( fullHeight )
	-- Makes the container reposition the content for the new height
	self.layoutHeight = nil

end

--[[
	Put the seconds left into the text, only when the whole number of seconds changes.
	@param now number - CurTime()
]]--
function NOTIFICATION:updateTimeLeft( now )

	local seconds = math.max( math.ceil( self.endTime - now ), 0 )
	if seconds == self.shownSeconds then return end

	self.shownSeconds = seconds
	self:setText( string.Replace( self.textTemplate, TIME_LEFT, tostring( seconds ) ) )

end

-- The timer bar fills up while the notification is shown. Shared by all bars instead of a closure per notification
local function barTimerThink( bar )

	local panel = bar.notification
	bar.fraction = 1 - ( panel.endTime - CurTime() ) / panel.delay

end

--[[
	Apply the text, timer, bar and background. Used on creation and when a notification
	with the same title is still shown, so it is updated in place without a new slide.
	@param data table - see TeraLib.vgui.Notify
]]--
function NOTIFICATION:applyData( data )

	self.bgColor = data.color or TeraLib.vgui.appearance.background
	-- A custom background may not suit the theme text color
	self.textColor = data.color and TeraLib.util.InvertColor( data.color ) or TeraLib.vgui.appearance.text
	self.typeColor = TeraLib.vgui.appearance[ TYPE_COLOR_KEYS[ data.type or TeraLib.notify.TYPE_GENERIC ] ]

	self.onClick = data.onClick
	self.clickArgs = data.clickArgs
	self.content:SetCursor( data.onClick and 'hand' or 'arrow' )

	self.delay = data.delay or DEFAULT_DELAY
	self.endTime = not data.noTimer and CurTime() + self.delay or nil

	local bar = self.bar
	-- Always filled, the outlined button style of the theme doesn't apply to the notification bar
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

--[[
	Add the icon or avatar in the top left corner of the notification content.
	@param panel Panel - notification
	@param data table - see TeraLib.vgui.Notify
]]--
local function addIcon( panel, data )

	local holder = vgui.Create( 'DPanel', panel.content )
	holder:SetPos( panel.stripeWidth + panel.margin, panel.margin )
	holder:SetSize( panel.iconSize, panel.iconSize )
	holder:SetPaintBackground( false )
	-- Clicks and hover go to the content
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

--[[
	Show a styled notification. TeraLib.Notify with STYLE_TERALIB calls it with the resolved text.
	@param data table - parameters
		- text: string - notification text, {timeleft} shows the seconds left in timed notifications
		- title: any - key of the notification. While one with the same title is shown, it is updated
		  in place: text, timer, bar and background, the icon and avatar stay
		- delay: number - seconds on screen, 5 by default
		- noTimer: boolean - stay until RemoveNotification with a running stripe instead of the timer
		- fraction: number - fixed bar fill 0..1 instead of the timer or stripe
		- type: number - TeraLib.notify.TYPE_*, colors the left stripe and the bar
		- color: Color - background, the text color is inverted from it
		- onClick: function|string - called on click, a string is a global function path like 'MyAddon.OpenMenu'
		  so the server can pass it. The notification slides out after the click
		- clickArgs: table - arguments for onClick
		- icon: string|IMaterial - icon on the left side
		- avatar: Player|string|number - player or SteamID64, used when there is no icon
		- sound: string|false - overrides the TeraLib sound, false for no sound
]]--
function TeraLib.vgui.Notify( data )

	-- The theme, and the layout with it, is loaded asynchronously: earlier notifications wait for it
	if not TeraLib.IsReady( 'vgui' ) then
		pendingNotifications[ #pendingNotifications + 1 ] = data
		return
	end

	-- A retracting notification is already out of the registry, so a new one slides in instead
	local existing = data.title ~= nil and TeraLib.vgui.notifications[ data.title ]
	if IsValid( existing ) then
		existing:applyData( data )
		return
	end

	if data.sound ~= false then surface.PlaySound( data.sound or SOUND ) end

	local container = getContainer()
	local width = container:GetWide()

	-- The notification only clips, its content keeps the full size during the slide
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
	-- Clicks and hover go to the content
	panel.bar:SetMouseInputEnabled( false )

	if panel.iconSize > 0 then
		addIcon( panel, data )
	end

	panel:applyData( data )
	content:SetPos( 0, -panel.fullHeight )

end

--[[
	Slide out the notification with the given title.
	@param title any
]]--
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
