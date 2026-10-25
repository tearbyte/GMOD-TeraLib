
local PANEL_WIDTH = 1 -- Ignored, the panel is docked
local PANEL_PADDING = 3
local PANEL_MARGIN = 5
local LOGO_SIZE = 96
local CHILD_MARGIN = 3
local PANEL_HEIGHT = LOGO_SIZE + ( CHILD_MARGIN + PANEL_PADDING ) * 2
local WORKSHOP_URL = 'https://steamcommunity.com/sharedfiles/filedetails/?id=' .. TeraLib.WORKSHOP_ID

local PANEL = {}

function PANEL:Init()

	local scrW = TeraLib.util.ScrW
	local scrH = TeraLib.util.ScrH

	self:SetBackgroundColor( TeraLib.vgui.appearance.surface )
	self:Dock( BOTTOM )
	self:SetSize( PANEL_WIDTH, scrH( PANEL_HEIGHT ) )
	self:DockPadding( scrW( PANEL_PADDING ), scrH( PANEL_PADDING ), scrW( PANEL_PADDING ), scrH( PANEL_PADDING ) )
	self:DockMargin( scrW( PANEL_MARGIN ), scrH( PANEL_MARGIN ), scrW( PANEL_MARGIN ), scrH( PANEL_MARGIN ) )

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
		DoClick = function() gui.OpenURL( WORKSHOP_URL ) end
	} )

end

function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.background then self:SetBackgroundColor( data.background ) end

	if not data.font then return end
	self.text:SetFont( data.font )
	self.button:SetFont( data.font )

end

vgui.Register( 'TeraLibPoweredBy', PANEL, 'DPanel' )
