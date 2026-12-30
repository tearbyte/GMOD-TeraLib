
local DEFAULT_LIST_WIDTH = 120
local DEFAULT_BUTTON_HEIGHT = 20
local TITLE_ALIGNMENT_LEFT = 4
local BUTTON_TEXT_PADDING = 8

-- TeraLibScrollPanel doesn't override PerformLayout
local DSCROLLPANEL = baseclass.Get( 'DScrollPanel' )

local LIST_MARGIN = { 3, 3, 2, 3 }
local CANVAS_MARGIN = { 1, 3, 3, 3 }
local TITLE_MARGIN = { 8, 3, 3, 5 }
local MARGIN_X = 1
local MARGIN_Y = 2
local MARGIN_BOTTOM = 4
local BUTTON_MARGIN = { 1, 1, 1, 2 }

local PANEL = {}

local function scaleMargin( margin )
	return TeraLib.util.ScrW( margin[ 1 ] ), TeraLib.util.ScrH( margin[ 2 ] ), TeraLib.util.ScrW( margin[ 3 ] ), TeraLib.util.ScrH( margin[ 4 ] )
end

function PANEL:Init()

	self:Dock( FILL )
	self:SetBackgroundColor( TeraLib.vgui.appearance.background )

	self.listSize = { x = TeraLib.util.ScrW( DEFAULT_LIST_WIDTH ), y = 0 }
	self.buttonSize = TeraLib.util.ScrH( DEFAULT_BUTTON_HEIGHT )
	self.selectColor = TeraLib.vgui.appearance.active

end

function PANEL:SetupFromData( data )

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

	self.buttonMargin = { scaleMargin( BUTTON_MARGIN ) }
	if data.buttonMargin then
		local x, y = data.buttonMargin[ MARGIN_X ], data.buttonMargin[ MARGIN_Y ]
		self.buttonMargin = { x, y, x, self.buttonMargin[ MARGIN_BOTTOM ] }
	end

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

	self.canvas = vgui.Create( 'DPanel', self )
	self.canvas.titleColor = data.canvasColor or TeraLib.vgui.appearance.surface
	self.canvas.contentColor = data.contentColor or TeraLib.vgui.appearance.background
	self.canvas:Dock( FILL )
	self.canvas:DockMargin( scaleMargin( CANVAS_MARGIN ) )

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

	local mainPanel = self

	function self.canvas:OnActiveTabChanged( title, tab )
		if self.activeTab then self.activeTab:Hide() end
		mainPanel:SetTitle( title or '' )
		self.activeTab = tab
		self.activeTab:Dock( FILL )
		tab:Show()
	end

end

function PANEL:SetTitle( text )
	self.canvas.title:SetText( text or '' )
end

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

function PANEL:updateListWidth()

	local scrollbar = self.list:GetVBar()
	local width = self.contentWidth + ( scrollbar.Enabled and scrollbar:GetWide() or 0 )
	width = math.max( width, TeraLib.util.ScrW( DEFAULT_LIST_WIDTH ) )

	-- SetWide relayouts the list, which calls this again
	if self.listPanel:GetWide() == width then return end
	self.listPanel:SetWide( width )

end

function PANEL:measureButton( button, hasIcon )

	surface.SetFont( button:GetFont() )
	local textWidth = surface.GetTextSize( button:GetText() )
	local marginLeft, _, marginRight = unpack( self.buttonMargin )

	return textWidth + ( hasIcon and self.buttonSize or 0 ) + TeraLib.util.ScrW( BUTTON_TEXT_PADDING ) * 2 + marginLeft + marginRight

end

function PANEL:createSheetButton( buttonData, doClick )

	local button = vgui.Create( 'TeraLibColorableButton', self.list )
	button:SetupFromData( {
		size = { x = self.listSize.x, y = self.buttonSize },
		dockMargin = self.buttonMargin,
		font = buttonData.font,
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

function PANEL:AddSheets( buttons )

	local doClick = makeDoClick( self )
	for i = 1, #buttons do
		self:createSheetButton( buttons[ i ], doClick )
	end

end

function PANEL:OpenPage( index )

	local button = self.list.buttons[ index ]
	if not button then return end

	button:DoClick()

end

vgui.Register( 'TeraLibPropertySheetVertical', PANEL, 'DPanel' )
