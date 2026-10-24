
--[[
	TeraLib PropertySheetVertical Component
	Vertical tab panel

	Base class: DPanel
	Usage:
		local sheet = vgui.Create( 'TeraLibPropertySheetVertical', parent )
		sheet:SetupFromData( {
			list = 100,
			buttonSize = 20
		} )
		sheet:SetSheets( {
			{ text = 'Tab 1', tab = panel1, icon = 'icon16/cog.png' },
			{ text = 'Tab 2', tab = panel2 },
			defaultTab = 1
		} )
]]--

local DEFAULT_LIST_WIDTH = 120
local DEFAULT_BUTTON_HEIGHT = 20
local TITLE_ALIGNMENT_LEFT = 4
local BUTTON_TEXT_PADDING = 8

-- TeraLibScrollPanel doesn't override PerformLayout, the DScrollPanel one does the layout
local DSCROLLPANEL = baseclass.Get( 'DScrollPanel' )

-- Margins in base screen units: left, top, right, bottom
local LIST_MARGIN = { 3, 3, 2, 3 }
local CANVAS_MARGIN = { 1, 3, 3, 3 }
local TITLE_MARGIN = { 8, 3, 3, 5 }
local BUTTON_MARGIN = { 1, 1, 1, 2 }

local PANEL = {}

--[[
	Scale a base-units margin table to the current screen size.
	@param margin table - { left, top, right, bottom }
	@return number, number, number, number
]]--
local function scaleMargin( margin )
	return TeraLib.util.ScrW( margin[ 1 ] ), TeraLib.util.ScrH( margin[ 2 ] ), TeraLib.util.ScrW( margin[ 3 ] ), TeraLib.util.ScrH( margin[ 4 ] )
end

--[[
	Initialize defaults: docks the panel as FILL and seeds list size,
	button size and selection color from the active theme.
]]--
function PANEL:Init()

	self:Dock( FILL )
	self:SetBackgroundColor( TeraLib.vgui.appearance.background )

	self.listSize = { x = TeraLib.util.ScrW( DEFAULT_LIST_WIDTH ), y = 0 }
	self.buttonSize = TeraLib.util.ScrH( DEFAULT_BUTTON_HEIGHT )
	self.selectColor = TeraLib.vgui.appearance.active

end

--[[
	Build the property sheet from a data table.
	@param data table - configuration parameters
		- parent: Panel - required, used as fallback for sizing
		- size: table {x, y} - explicit content size; auto-derived from parent if omitted
		- list: number - explicit width of the side list panel
		- percent: number - alternative side-list width as a fraction of total width
		  Without list and percent the side list widens to fit the longest button
		- listPos: number - dock side for the list (LEFT or RIGHT)
		- buttonSize: number - height of each list button (already scaled)
		- color: Color - main panel background
		- listColor: Color - list panel background
		- canvasColor: Color - background of the title strip, surface of the theme by default
		- contentColor: Color - background under the title where the tabs are, background of the theme by default
		- selectColor: Color - active button selection color
]]--
function PANEL:SetupFromData( data )

	-- Get size from parent if not specified
	if not data.size then
		data.size = {}
		data.size.x, data.size.y = data.parent:GetSize()
	end

	data.listPos = data.listPos or LEFT

	if data.color then self:SetBackgroundColor( data.color ) end

	self.listSize = {
		x = data.list or ( data.percent and ( data.size.x * data.percent ) ) or TeraLib.util.ScrW( DEFAULT_LIST_WIDTH ),
		y = data.size.y
	}

	self.buttonSize = data.buttonSize or TeraLib.util.ScrH( DEFAULT_BUTTON_HEIGHT )

	self.autoWidth = not ( data.list or data.percent )
	self.contentWidth = 0

	self.selectColor = data.selectColor or TeraLib.vgui.appearance.active

	self.listPanel = vgui.Create( 'DPanel', self )
	self.listPanel:SetBackgroundColor( data.listColor or TeraLib.vgui.appearance.surface )
	self.listPanel:Dock( data.listPos )
	self.listPanel:DockMargin( scaleMargin( LIST_MARGIN ) )
	self.listPanel:SetSize( self.listSize.x, self.listSize.y )

	self.list = vgui.Create( 'TeraLibScrollPanel', self.listPanel )
	self.list:SetupFromData( { dock = FILL } )
	self.list.buttons = {}

	if self.autoWidth then
		local sheet = self
		function self.list:PerformLayout( w, h )
			DSCROLLPANEL.PerformLayout( self, w, h )
			sheet:updateListWidth()
		end
	end

	-- Create canvas (content area)
	self.canvas = vgui.Create( 'DPanel', self )
	self.canvas.titleColor = data.canvasColor or TeraLib.vgui.appearance.surface
	self.canvas.contentColor = data.contentColor or TeraLib.vgui.appearance.background
	self.canvas:Dock( FILL )
	self.canvas:DockMargin( scaleMargin( CANVAS_MARGIN ) )

	-- The title strip on top of the darker content, tabs without their own background get the content color
	local titleBottomMargin = select( 4, scaleMargin( TITLE_MARGIN ) )
	function self.canvas:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, self.contentColor )
		draw.RoundedBox( 0, 0, 0, w, self.title:GetY() + self.title:GetTall() + titleBottomMargin, self.titleColor )
	end

	self.canvas.title = vgui.Create( 'TeraLibLabel', self.canvas )
	self.canvas.title:SetupFromData( {
		dock = TOP,
		alignment = TITLE_ALIGNMENT_LEFT,
		dockMargin = { scaleMargin( TITLE_MARGIN ) },
		text = TeraLib.lang.GetPhrase( 'TeraLib.ClickToOpen' )
	} )

	-- Reference to main panel for callbacks
	local mainPanel = self

	function self.canvas:OnActiveTabChanged( title, tab )
		if self.activeTab then self.activeTab:Hide() end
		mainPanel:SetTitle( title or '' )
		self.activeTab = tab
		self.activeTab:Dock( FILL )
		tab:Show()
	end

end

--[[
	Update the canvas title label.
	@param text string - new title text (nil clears it)
]]--
function PANEL:SetTitle( text )
	self.canvas.title:SetText( text or '' )
end

--[[
	Build a doClick callback for a sheet button.
	@param sheet Panel - this property sheet panel
	@return function
]]--
local function makeDoClick( sheet )

	return function( btn )
		for _, listBtn in ipairs( sheet.list.buttons ) do
			listBtn.select = false
		end

		btn.select = true
		sheet.canvas:OnActiveTabChanged( btn:GetText(), btn.tab )

		if not btn.tab.OnOpen then return end
		btn.tab:OnOpen()
	end

end

--[[
	Widen the side list to the widest button, never below the default width.
	The scrollbar takes width from the buttons, so it is added while the scrollbar is enabled.
	Called after the list layout, where DScrollPanel enables or disables the scrollbar.
]]--
function PANEL:updateListWidth()

	local scrollbar = self.list:GetVBar()
	local width = self.contentWidth + ( scrollbar.Enabled and scrollbar:GetWide() or 0 )
	width = math.max( width, TeraLib.util.ScrW( DEFAULT_LIST_WIDTH ) )

	-- SetWide relayouts the list, which calls this again
	if self.listPanel:GetWide() == width then return end
	self.listPanel:SetWide( width )

end

--[[
	Width a sheet button needs to show its text without clipping:
	text, icon (as wide as the button is tall), text padding and button margins.
	@param button Panel - sheet button
	@param hasIcon boolean
	@return number
]]--
function PANEL:measureButton( button, hasIcon )

	surface.SetFont( button:GetFont() )
	local textWidth = surface.GetTextSize( button:GetText() )
	local marginLeft, _, marginRight = scaleMargin( BUTTON_MARGIN )

	return textWidth + ( hasIcon and self.buttonSize or 0 ) + TeraLib.util.ScrW( BUTTON_TEXT_PADDING ) * 2 + marginLeft + marginRight

end

--[[
	Create a list button for a sheet and attach its tab to the canvas.
	Shared by SetSheets and AddSheets.
	@param buttonData table - {text, tab[, icon, DoClick]}
	@param doClick function - default click handler from makeDoClick
]]--
function PANEL:createSheetButton( buttonData, doClick )

	local button = vgui.Create( 'TeraLibColorableButton', self.list )
	button:SetupFromData( {
		size = { x = self.listSize.x, y = self.buttonSize },
		dockMargin = { scaleMargin( BUTTON_MARGIN ) },
		text = buttonData.text or '',
		icon = buttonData.icon,
		dock = TOP,
		DoClick = buttonData.DoClick or doClick,
		fractionType = LEFTTORIGHT,
		fractionColor = self.selectColor
	} )

	button.num = #self.list.buttons + 1

	-- Text keys are shared by all addons, a duplicate overrides the key of the existing sheet
	local existing = self.list.buttons[ buttonData.text ]
	if existing then
		TeraLib.logger:Warn( 'VGUI', TeraLib.lang.GetPhrase( 'TeraLib.Warn.DuplicateSheet' ), buttonData.text, button.num, existing.num )
	end

	button.tab = buttonData.tab
	button.tab:SetParent( self.canvas )
	button.tab:Dock( FILL )
	button.tab:Hide()

	self.list.buttons[ button.num ] = button
	self.list.buttons[ buttonData.text ] = button
	self.list:AddItem( button )

	if not self.autoWidth then return end
	self.contentWidth = math.max( self.contentWidth, self:measureButton( button, buttonData.icon ~= nil ) )
	self:updateListWidth()

end

--[[
	Replace all current sheets with the provided list.
	Creates one button per entry, hides each tab by default and optionally
	activates the entry referenced by buttons.defaultTab.
	@param buttons table - array of {text, tab[, icon, DoClick]} entries
		- defaultTab: any - optional key into the array selected on creation
]]--
function PANEL:SetSheets( buttons )

	self.list.buttons = {}
	self.list:Clear()
	self.contentWidth = 0
	self:SetTitle( TeraLib.lang.GetPhrase( 'TeraLib.ClickToOpen' ) )

	local doClick = makeDoClick( self )
	for i = 1, #buttons do
		self:createSheetButton( buttons[ i ], doClick )
	end

	if not ( buttons.defaultTab and self.list.buttons[ buttons.defaultTab ] ) then return end

	local defaultBtn = self.list.buttons[ buttons.defaultTab ]
	self.canvas:OnActiveTabChanged( buttons[ buttons.defaultTab ].text, buttons[ buttons.defaultTab ].tab )
	defaultBtn.select = true

end

--[[
	Append additional sheets without removing existing ones.
	@param buttons table - array of {text, tab[, icon, DoClick]} entries
]]--
function PANEL:AddSheets( buttons )

	local doClick = makeDoClick( self )
	for i = 1, #buttons do
		self:createSheetButton( buttons[ i ], doClick )
	end

end

--[[
	Programmatically activate a sheet by its index or text key.
	@param index number|string - position in the buttons array or its text
]]--
function PANEL:OpenPage( index )

	local button = self.list.buttons[ index ]
	if not button then return end

	button:DoClick()

end

vgui.Register( 'TeraLibPropertySheetVertical', PANEL, 'DPanel' )
