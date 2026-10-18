
--[[
	TeraLib PoweredBy Component
	Branding panel containing the TeraLib logo, a localized 'powered by' label
	and a button that opens the addon's Workshop page.

	Base class: DPanel
	Usage:
		local poweredBy = vgui.Create( 'TeraLibPoweredBy', parent )
		poweredBy:SetupFromData( {
			dock = BOTTOM,
			background = Color( 40, 40, 40 )
		} )
]]--

local PANEL_WIDTH = 1 -- Ignored, the panel is docked
local PANEL_HEIGHT = 70
local PANEL_PADDING = 3
local PANEL_MARGIN = 5
local LOGO_SIZE = 64
local CHILD_MARGIN = 3
local WORKSHOP_URL = 'https://steamcommunity.com/sharedfiles/filedetails/?id=3013984464'

local PANEL = {}

--[[
	Build the layout: docks the panel to the bottom and creates the logo,
	localized text and Workshop link button as children.
]]--
function PANEL:Init()

	local scrW = TeraLib.util.ScrW
	local scrH = TeraLib.util.ScrH

	-- Base panel setup
	self:SetBackgroundColor( TeraLib.vgui.appearance.secondBase )
	self:Dock( BOTTOM )
	self:SetSize( PANEL_WIDTH, scrH( PANEL_HEIGHT ) )
	self:DockPadding( scrW( PANEL_PADDING ), scrH( PANEL_PADDING ), scrW( PANEL_PADDING ), scrH( PANEL_PADDING ) )
	self:DockMargin( scrW( PANEL_MARGIN ), scrH( PANEL_MARGIN ), scrW( PANEL_MARGIN ), scrH( PANEL_MARGIN ) )

	-- Create child elements
	self.image = vgui.Create( 'TeraLibImage', self )
	self.image:SetupFromData( {
		dock = LEFT,
		dockMargin = { scrW( CHILD_MARGIN ), scrH( CHILD_MARGIN ), scrW( CHILD_MARGIN ), scrH( CHILD_MARGIN ) },
		image = 'teralib/logo',
		size = { x = scrW( LOGO_SIZE ), y = scrW( LOGO_SIZE ) }
	} )

	self.text = vgui.Create( 'TeraLibLabel', self )
	self.text:SetupFromData( {
		dock = TOP,
		dockMargin = { 0, scrH( CHILD_MARGIN ), scrW( CHILD_MARGIN ), scrH( CHILD_MARGIN ) },
		text = TeraLib.lang.GetPhrase( 'TeraLib.poweredby' )
	} )

	self.button = vgui.Create( 'TeraLibColorableButton', self )
	self.button:SetupFromData( {
		dock = BOTTOM,
		dockMargin = { 0, scrH( CHILD_MARGIN ), scrW( CHILD_MARGIN ), scrH( CHILD_MARGIN ) },
		text = TeraLib.lang.GetPhrase( 'TeraLib.download' ),
		fractionOnHover = true,
		DoClick = function() gui.OpenURL( WORKSHOP_URL ) end
	} )

end

--[[
	Configure panel from a data table.
	@param data table - configuration parameters
		- dock: number - dock mode
		- background: Color - background color override
		- font: string - font applied to inner label and button
]]--
function PANEL:SetupFromData( data )

	if not data then return end

	if data.dock then self:Dock( data.dock ) end
	if data.background then self:SetBackgroundColor( data.background ) end

	if not data.font then return end
	self.text:SetFont( data.font )
	self.button:SetFont( data.font )

end

vgui.Register( 'TeraLibPoweredBy', PANEL, 'DPanel' )
