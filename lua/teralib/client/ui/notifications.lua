
--[[
	TeraLib styled notifications, ported from the vgui.lua implementation (9d3b07d .. 830f9cf).
	A container in the bottom right corner grows upwards while notifications slide in by height.
	Each notification has a bottom ColorableButton bar: the time left, or a running stripe for noTimer ones,
	an optional icon or avatar on the left and the text.

	Unlike the old version the container alone animates and lays out the notifications once per frame
	with whole pixels. The old one let every notification move itself and the container offset in their
	own Think, with Dock TOP applied a frame later and fractional heights rounded separately, so the stack
	jittered and showed gaps. Notification content is built once at full height and only revealed,
	so docking and text wrapping don't rerun every animation frame.
]]--

local BASE_HEIGHT = 100
local POS_X_RATIO = 0.75
local WIDTH_RATIO = 0.22
local CONTAINER_ALPHA = 105
local SLIDE_SPEED = 150 -- Base pixels per second
local CONTENT_MARGIN = 8
local ICON_INSET = 20 -- The icon is BASE_HEIGHT - ICON_INSET wide
local DEFAULT_DELAY = 5
local TEXT_ALIGNMENT = 7
local AVATAR_SIZE = 128
local FRACTION_FILL = 1
local FRACTION_STRIPE = 5
local SOUND = 'teralib/notify.mp3'
local TIME_LEFT = '{timeleft}' -- Replaced with the seconds left in timed notifications

TeraLib.vgui.notifications = {} -- [ title ] = notification panel

local CONTAINER = {}

--[[
	Animate and lay out the notifications in one pass: oldest at the top, whole pixel heights
	stacked without gaps, the container sized to their sum and kept on the bottom screen edge.
]]--
function CONTAINER:Think()

	local step = self.slideSpeed * FrameTime()
	local now = CurTime()
	local y = 0

	for _, panel in ipairs( self:GetChildren() ) do
		if panel.endTime and not panel.retracting and now >= panel.endTime then
			panel:Retract()
		end

		if panel.textTemplate then panel:updateTimeLeft( now ) end

		panel.height = math.Approach( panel.height, panel.retracting and 0 or self.notifyHeight, step )

		if panel.retracting and panel.height == 0 then
			panel:Remove()
			continue
		end

		local height = math.Round( panel.height )
		if panel.layoutY ~= y or panel.layoutHeight ~= height then
			panel.layoutY, panel.layoutHeight = y, height
			panel:SetPos( 0, y )
			panel:SetTall( height )
			-- Content is anchored to the bottom, so it slides up into view
			panel.content:SetPos( 0, height - self.notifyHeight )
		end

		y = y + height
	end

	if self.layoutHeight == y then return end
	self.layoutHeight = y
	self:SetTall( y )
	self:SetPos( self.posX, ScrH() - y )

end

vgui.Register( 'TeraLibNotificationContainer', CONTAINER, 'DPanel' )

--[[
	Get the container, creating it after the first use or a GUI reload.
	It is registered in TeraLib.vgui.windows, so a GUI reload removes it together with its notifications.
	@return Panel
]]--
local function getContainer()

	local container = TeraLib.vgui.notifyPanel
	if IsValid( container ) then return container end

	container = vgui.Create( 'TeraLibNotificationContainer' )
	TeraLib.vgui.notifyPanel = container
	TeraLib.vgui.notifications = {}
	table.insert( TeraLib.vgui.windows, container )

	container.posX = ScrW() * POS_X_RATIO
	container.notifyHeight = TeraLib.util.ScrH( BASE_HEIGHT )
	container.slideSpeed = TeraLib.util.ScrH( SLIDE_SPEED )
	container.layoutHeight = 0

	container:SetPos( container.posX, ScrH() )
	container:SetSize( ScrW() * WIDTH_RATIO, 0 )
	container:SetBackgroundColor( ColorAlpha( TeraLib.vgui.appearance.background, CONTAINER_ALPHA ) )

	return container

end

local NOTIFICATION = {}

function NOTIFICATION:Retract()

	self.retracting = true
	if self.title == nil or TeraLib.vgui.notifications[ self.title ] ~= self then return end
	TeraLib.vgui.notifications[ self.title ] = nil

end

--[[
	Put the seconds left into the text. SetText relayouts the wrapped label,
	so the text is only changed when the whole number of seconds changes.
	@param now number - CurTime()
]]--
function NOTIFICATION:updateTimeLeft( now )

	local seconds = math.max( math.ceil( self.endTime - now ), 0 )
	if seconds == self.shownSeconds then return end

	self.shownSeconds = seconds
	self.label:SetText( string.Replace( self.textTemplate, TIME_LEFT, tostring( seconds ) ) )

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

	self.content:SetBackgroundColor( data.color or TeraLib.vgui.appearance.background )

	self.delay = data.delay or DEFAULT_DELAY
	self.endTime = not data.noTimer and CurTime() + self.delay or nil

	local bar = self.bar
	bar:SetupFromData( { fractionType = ( data.noTimer and not data.fraction ) and FRACTION_STRIPE or FRACTION_FILL } )
	bar.customThink = ( self.endTime and not data.fraction ) and barTimerThink or nil
	bar.fraction = data.fraction or 0

	self.shownSeconds = nil
	self.textTemplate = ( self.endTime and string.find( data.text, TIME_LEFT, 1, true ) ) and data.text or nil

	if self.textTemplate then
		self:updateTimeLeft( CurTime() )
		return
	end

	self.label:SetText( data.text )

end

vgui.Register( 'TeraLibNotification', NOTIFICATION, 'DPanel' )

--[[
	Add the icon or avatar on the left side of the notification content.
	@param content Panel - full height content panel
	@param data table - see TeraLib.vgui.Notify
]]--
local function addIcon( content, data )

	local size = content:GetTall() - TeraLib.util.ScrH( ICON_INSET )
	local marginX, marginY = TeraLib.util.ScrW( CONTENT_MARGIN ), TeraLib.util.ScrH( CONTENT_MARGIN )

	local holder = vgui.Create( 'DPanel', content )
	holder:Dock( LEFT )
	holder:SetSize( size, size )
	holder:DockMargin( marginX, marginY, marginX, marginY )
	holder:SetPaintBackground( false )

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
		- color: Color - background
		- icon: string|IMaterial - icon on the left side
		- avatar: Player|string|number - player or SteamID64, used when there is no icon
		- sound: string - overrides the TeraLib sound
]]--
function TeraLib.vgui.Notify( data )

	-- A retracting notification is already out of the registry, so a new one slides in instead
	local existing = data.title ~= nil and TeraLib.vgui.notifications[ data.title ]
	if IsValid( existing ) then
		existing:applyData( data )
		return
	end

	surface.PlaySound( data.sound or SOUND )

	local container = getContainer()
	local width = container:GetWide()

	-- The notification only clips, its content keeps the full size during the slide
	local panel = vgui.Create( 'TeraLibNotification', container )
	panel:SetSize( width, 0 )
	panel:SetPaintBackground( false )
	panel.height = 0

	local content = vgui.Create( 'DPanel', panel )
	content:SetSize( width, container.notifyHeight )
	content:SetPos( 0, -container.notifyHeight )
	content:SetBackgroundColor( data.color or TeraLib.vgui.appearance.background )
	panel.content = content

	if data.title ~= nil then
		panel.title = data.title
		TeraLib.vgui.notifications[ data.title ] = panel
	end

	panel.bar = TeraLib.vgui.ColorableButton( { parent = content, dock = BOTTOM } )
	panel.bar.notification = panel

	if data.icon or data.avatar then
		addIcon( content, data )
	end

	local margin = TeraLib.util.ScrW( CONTENT_MARGIN )
	panel.label = TeraLib.vgui.Label( {
		parent = content,
		dock = FILL,
		dockMargin = { margin, margin, margin, margin },
		alignment = TEXT_ALIGNMENT,
	} )
	panel.label:SetWrap( true )

	panel:applyData( data )

end

--[[
	Slide out the notification with the given title.
	@param title any
]]--
function TeraLib.vgui.RemoveNotification( title )

	local panel = TeraLib.vgui.notifications[ title ]
	if not IsValid( panel ) then return end
	panel:Retract()

end
