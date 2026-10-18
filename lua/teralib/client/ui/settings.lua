
local COLOR_CELL_WIDTH = 300
local COLOR_CELL_HEIGHT = 280
local COLOR_CELL_SPACE = 10
local COLOR_CELL_PADDING = 5
local COLOR_LABEL_HEIGHT = 20
local COLOR_BUTTON_HEIGHT = 24
local SETTINGS_WIDTH = 1300
local SETTINGS_HEIGHT = 800
local ABOUT_TEXT_PADDING = 10
local DEFAULT_FONT = 'TeraLibResizableFont'

local COLOR_FIELDS = {
	{ key = 'background', phrase = 'TeraLib.Color.Background' },
	{ key = 'surface', phrase = 'TeraLib.Color.Surface' },
	{ key = 'surfaceAlt', phrase = 'TeraLib.Color.SurfaceAlt' },
	{ key = 'button', phrase = 'TeraLib.Color.Button' },
	{ key = 'buttonHover', phrase = 'TeraLib.Color.ButtonHover' },
	{ key = 'accent', phrase = 'TeraLib.Color.Accent' },
	{ key = 'active', phrase = 'TeraLib.Color.Active' },
	{ key = 'scrollTrack', phrase = 'TeraLib.Color.ScrollTrack', alpha = true },
	{ key = 'scrollGrip', phrase = 'TeraLib.Color.ScrollGrip', alpha = true },
	{ key = 'switchOn', phrase = 'TeraLib.Color.SwitchOn' },
	{ key = 'switchOff', phrase = 'TeraLib.Color.SwitchOff' },
}

local function copyColor( color )
	return Color( color.r, color.g, color.b, color.a )
end

--[[
	Build the appearance page: one color mixer per theme color and an apply button.
	@return Panel
]]--
local function buildAppearancePanel()

	local app = TeraLib.vgui.appearance
	local pending = {}
	local padX, padY = TeraLib.util.ScrW( COLOR_CELL_PADDING ), TeraLib.util.ScrH( COLOR_CELL_PADDING )
	local buttonHeight = TeraLib.util.ScrH( COLOR_BUTTON_HEIGHT )
	local resetText = TeraLib.lang.GetPhrase( 'reset' )

	local panel = vgui.Create( 'DPanel' )

	function panel:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, app.background )
	end

	-- BOTTOM docks have to be created before FILL ones
	TeraLib.vgui.ColorableButton( {
		parent = panel,
		text = TeraLib.lang.GetPhrase( 'TeraLib.SaveColors' ),
		dock = BOTTOM,
		size = { x = 0, y = buttonHeight },
		dockMargin = { padX, padY, padX, padY },
		fractionOnHover = true,
		DoClick = function()
			TeraLib.vgui.SaveColors( pending )
			hook.Run( 'TeraLib.vgui.Reload' )
			TeraLib.vgui.ShowSettings( TeraLib.lang.GetPhrase( 'TeraLib.vgui' ) )
		end,
	} )

	local scroll = TeraLib.vgui.ScrollPanel( { parent = panel, dock = FILL } )

	local layout = scroll:Add( 'DIconLayout' )
	layout:Dock( FILL )
	layout:DockMargin( padX, padY, padX, padY )
	layout:SetSpaceX( TeraLib.util.ScrW( COLOR_CELL_SPACE ) )
	layout:SetSpaceY( TeraLib.util.ScrH( COLOR_CELL_SPACE ) )

	for _, field in ipairs( COLOR_FIELDS ) do
		local cell = layout:Add( 'DPanel' )
		cell:SetSize( TeraLib.util.ScrW( COLOR_CELL_WIDTH ), TeraLib.util.ScrH( COLOR_CELL_HEIGHT ) )
		cell:DockPadding( padX, padY, padX, padY )

		function cell:Paint( w, h )
			draw.RoundedBox( 0, 0, 0, w, h, app.surface )
		end

		TeraLib.vgui.Label( {
			parent = cell,
			text = TeraLib.lang.GetPhrase( field.phrase ),
			dock = TOP,
			size = { x = 0, y = TeraLib.util.ScrH( COLOR_LABEL_HEIGHT ) },
		} )

		local mixer

		TeraLib.vgui.ColorableButton( {
			parent = cell,
			text = resetText,
			dock = BOTTOM,
			size = { x = 0, y = buttonHeight },
			dockMargin = { 0, padY, 0, 0 },
			fractionOnHover = true,
			DoClick = function()
				mixer:SetColor( copyColor( app[ field.key ] ) )
				pending[ field.key ] = nil
			end,
		} )

		mixer = vgui.Create( 'DColorMixer', cell )
		mixer:Dock( FILL )
		mixer:SetPalette( false )
		mixer:SetAlphaBar( field.alpha or false )
		mixer:SetColor( copyColor( app[ field.key ] ) )

		function mixer:ValueChanged( color )
			pending[ field.key ] = copyColor( color )
		end
	end

	return panel

end

function TeraLib.vgui.SettingsWindow()

	local window = TeraLib.vgui.Window( {
		text = TeraLib.lang.GetPhrase( 'TeraLib.Settings' ),
		size = {
			x = TeraLib.util.ScrW( SETTINGS_WIDTH ),
			y = TeraLib.util.ScrH( SETTINGS_HEIGHT ),
		},
		center = true,
	} )

	local sheet = TeraLib.vgui.PropertySheetVertical( {
		parent = window
	} )

	function window:AddCategory( name, panel )
		sheet:AddSheets {
			{
				text = name,
				tab = panel
			}
		}
	end

	function window:OpenPage( index )
		sheet:OpenPage( index )
	end

	return window

end

function TeraLib.vgui.ShowSettings( page )

	if not IsValid( TeraLib.vgui.settings ) then return end
	-- Console command passes the player as the first argument
	page = ( isnumber( page ) or isstring( page ) ) and page or 1
	TeraLib.vgui.settings:Show()
	TeraLib.vgui.settings:OpenPage( page or 1 )

end

TeraLib.OnReady( 'vgui', 'TeraLib.vgui.InitSettingsCategories', function()

	local aboutPanel = vgui.Create( 'DPanel' )

	function aboutPanel:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, TeraLib.vgui.appearance.background )

		-- Rewrap only when the size changes, WrapText is too heavy for every frame
		if self.oldW ~= w or self.oldH ~= h then
			self.oldW, self.oldH = w, h
			self.calculatedText = TeraLib.util.WrapText( TeraLib.lang.GetPhrase( 'TeraLib.Explanation' ), w - TeraLib.util.ScrW( ABOUT_TEXT_PADDING * 2 ), DEFAULT_FONT )
		end

		draw.DrawCalculatedMultilineText( self.calculatedText, DEFAULT_FONT, TeraLib.util.ScrW( ABOUT_TEXT_PADDING ), TeraLib.util.ScrH( ABOUT_TEXT_PADDING ) )
	end

	TeraLib.vgui.PoweredBy { parent = aboutPanel }

	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'TeraLib.About' ), aboutPanel )
	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'TeraLib.vgui' ), buildAppearancePanel() )

end )