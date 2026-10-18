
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
			{ text = 'Tab 1', tab = panel1 },
			{ text = 'Tab 2', tab = panel2 },
			defaultTab = 1
		} )
]]--

local DEFAULT_LIST_WIDTH = 120
local DEFAULT_BUTTON_HEIGHT = 20
local TITLE_ALIGNMENT_LEFT = 4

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
	self:SetBackgroundColor( TeraLib.vgui.appearance.base )

	-- Settings storage variables
	self.listSize = { x = TeraLib.util.ScrW( DEFAULT_LIST_WIDTH ), y = 0 }
	self.buttonSize = TeraLib.util.ScrH( DEFAULT_BUTTON_HEIGHT )
	self.selectColor = TeraLib.vgui.appearance.selection

end

--[[
	Build the property sheet from a data table.
	@param data table - configuration parameters
		- parent: Panel - required, used as fallback for sizing
		- size: table {x, y} - explicit content size; auto-derived from parent if omitted
		- list: number - explicit width of the side list panel
		- percent: number - alternative side-list width as a fraction of total width
		- listPos: number - dock side for the list (LEFT or RIGHT)
		- buttonSize: number - height of each list button (already scaled)
		- color: Color - main panel background
		- listColor: Color - list panel background
		- canvasColor: Color - canvas background
		- selectColor: Color - active button selection color
]]--
function PANEL:SetupFromData( data )

	if not data then return end

	-- Get size from parent if not specified
	if not data.size then
		data.size = {}
		data.size.x, data.size.y = data.parent:GetSize()
	end

	-- List position (LEFT or RIGHT)
	data.listPos = data.listPos or LEFT

	if data.color then self:SetBackgroundColor( data.color ) end

	-- List size
	self.listSize = {
		x = data.list or ( data.percent and ( data.size.x * data.percent ) ) or TeraLib.util.ScrW( DEFAULT_LIST_WIDTH ),
		y = data.size.y
	}

	-- Button size
	self.buttonSize = data.buttonSize or TeraLib.util.ScrH( DEFAULT_BUTTON_HEIGHT )

	-- Selection color
	self.selectColor = data.selectColor or TeraLib.vgui.appearance.selection

	-- Create list panel
	self.listPanel = vgui.Create( 'DPanel', self )
	self.listPanel:SetBackgroundColor( data.listColor or TeraLib.vgui.appearance.secondBase )
	self.listPanel:Dock( data.listPos )
	self.listPanel:DockMargin( scaleMargin( LIST_MARGIN ) )
	self.listPanel:SetSize( self.listSize.x, self.listSize.y )

	-- Create scrollable list
	self.list = vgui.Create( 'TeraLibScrollPanel', self.listPanel )
	self.list:SetupFromData( { dock = FILL } )
	self.list.buttons = {}

	-- Create canvas (content area)
	self.canvas = vgui.Create( 'DPanel', self )
	self.canvas:SetBackgroundColor( data.canvasColor or TeraLib.vgui.appearance.secondBase )
	self.canvas:Dock( FILL )
	self.canvas:DockMargin( scaleMargin( CANVAS_MARGIN ) )

	-- Canvas title
	self.canvas.title = vgui.Create( 'TeraLibLabel', self.canvas )
	self.canvas.title:SetupFromData( {
		dock = TOP,
		alignment = TITLE_ALIGNMENT_LEFT,
		dockMargin = { scaleMargin( TITLE_MARGIN ) },
		text = TeraLib.lang.GetPhrase( 'TeraLib.ClickToOpen' )
	} )

	-- Reference to main panel for callbacks
	local mainPanel = self

	-- Active tab changed callback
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

	if not ( self.canvas and self.canvas.title ) then return end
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
	Replace all current sheets with the provided list.
	Creates one button per entry, hides each tab by default and optionally
	activates the entry referenced by buttons.defaultTab.
	@param buttons table - array of {text, tab[, icon, DoClick]} entries
		- defaultTab: any - optional key into the array selected on creation
]]--
function PANEL:SetSheets( buttons )

	if not self.list then return end

	self.list.buttons = {}
	self.list:Clear()
	self:SetTitle( TeraLib.lang.GetPhrase( 'TeraLib.ClickToOpen' ) )

	local doClick = makeDoClick( self )

	-- Create buttons
	for i = 1, #buttons do
		local buttonData = buttons[ i ]

		local button = vgui.Create( 'TeraLibColorableButton', self.list )
		button:SetupFromData( {
			size = { x = self.listSize.x, y = self.buttonSize },
			dockMargin = { scaleMargin( BUTTON_MARGIN ) },
			text = buttonData.text or '',
			icon = buttonData.icon,
			dock = TOP,
			DoClick = buttonData.DoClick or function( s ) doClick( s ) end,
			fractionType = LEFTTORIGHT,
			fractionColor = self.selectColor
		} )

		button.num = i
		button.tab = buttonData.tab
		button.tab:SetParent( self.canvas )
		button.tab:Dock( FILL )
		button.tab:Hide()

		self.list.buttons[ i ] = button
		self.list.buttons[ buttonData.text ] = button
		self.list:AddItem( button )
	end

	-- Activate default tab
	if not ( buttons.defaultTab and self.list.buttons[ buttons.defaultTab ] ) then return end

	local defaultBtn = self.list.buttons[ buttons.defaultTab ]
	self.canvas:OnActiveTabChanged( buttons[ buttons.defaultTab ].text, buttons[ buttons.defaultTab ].tab )
	defaultBtn.select = true

end

--[[
	Append additional sheets without removing existing ones.
	@param buttons table - array of {text, tab[, icon]} entries
]]--
function PANEL:AddSheets( buttons )

	if not self.list then return end

	local doClick = makeDoClick( self )

	-- Add new buttons
	for i = 1, #buttons do
		local buttonData = buttons[ i ]

		local button = vgui.Create( 'TeraLibColorableButton', self.list )
		button:SetupFromData( {
			size = { x = self.listSize.x, y = self.buttonSize },
			dockMargin = { scaleMargin( BUTTON_MARGIN ) },
			text = buttonData.text or '',
			icon = buttonData.icon,
			dock = TOP,
			DoClick = function( s ) doClick( s ) end,
			fractionType = LEFTTORIGHT,
			fractionColor = self.selectColor
		} )

		button.num = #self.list.buttons + i
		button.tab = buttonData.tab
		button.tab:SetParent( self.canvas )
		button.tab:Dock( FILL )
		button.tab:Hide()

		self.list.buttons[ #self.list.buttons + 1 ] = button
		self.list.buttons[ buttonData.text ] = button
		self.list:AddItem( button )
	end

end

--[[
	Programmatically activate a sheet by its index or text key.
	@param index number|string - position in the buttons array or its text
]]--
function PANEL:OpenPage( index )

	if not self.list then return end
	local button = self.list.buttons[ index ]
	if not button then return end

	button:DoClick()

end

vgui.Register( 'TeraLibPropertySheetVertical', PANEL, 'DPanel' )
