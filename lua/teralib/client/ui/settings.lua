
local PAGE_PADDING = 5
local ROW_HEIGHT = 24
local COLOR_LIST_WIDTH = 260
local SWATCH_PADDING = 4
local ROW_GAP = 2
local NAME_WINDOW_WIDTH = 400
local DEFAULT_THEME_OPTION = 1 -- The first built-in theme
local ALIGNMENT_LEFT = 4
local SETTINGS_WIDTH = 1300
local SETTINGS_HEIGHT = 800
local ABOUT_TEXT_PADDING = 10
local ABOUT_ICON = 'icon16/information.png'
local APPEARANCE_ICON = 'icon16/palette.png'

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
	Copy every theme color from a theme or the appearance table.
	Saved themes come from JSON and may miss newer keys, those fall back to the current theme.
	@param source table
	@return table - { [themeKey] = Color }
]]--
local function copyTheme( source )

	local colors = {}
	for _, field in ipairs( COLOR_FIELDS ) do
		colors[ field.key ] = copyColor( source[ field.key ] or TeraLib.vgui.appearance[ field.key ] )
	end

	return colors

end

local function isUserTheme( theme )
	return theme ~= nil and TeraLib.vgui.appearance.presetData.presets[ theme.name ] == theme
end

local function isBuiltInName( name )

	for _, theme in ipairs( TeraLib.vgui.appearance.basicPresetData ) do
		if theme.name ~= name then continue end
		return true
	end

	return false

end

local function notifyError( text )
	TeraLib.Notify( text, { type = TeraLib.notify.TYPE_ERROR } )
end

-- SaveColors writes user themes together with the colors, an empty table keeps the colors as they are
local function saveUserThemes()
	TeraLib.vgui.SaveColors( {} )
end

local function applyTheme( colors )

	TeraLib.vgui.SaveColors( colors )
	hook.Run( 'TeraLib.vgui.Reload' )
	TeraLib.vgui.ShowSettings( TeraLib.lang.GetPhrase( 'TeraLib.vgui' ) )

end

--[[
	Fill the theme list: built-in themes, then user themes.
	@param combo Panel - TeraLibComboBox
	@param selectName string - theme to select, the first built-in theme if not found
]]--
local function fillThemes( combo, selectName )

	local app = TeraLib.vgui.appearance

	combo:Clear()
	combo:AddChoices( app.basicPresetData )
	combo:AddChoices( app.presetData.presets )

	for id, text in pairs( combo.Choices ) do
		if text ~= selectName then continue end
		combo:ChooseOptionID( id )
		return
	end

	combo:ChooseOptionID( DEFAULT_THEME_OPTION )

end

--[[
	Ask for a new theme name in a small window.
	@param onConfirm function( name ) - called with a non-empty name
]]--
local function askThemeName( onConfirm )

	local pad = TeraLib.util.ScrW( PAGE_PADDING )
	local rowHeight = TeraLib.util.ScrH( ROW_HEIGHT )

	local workspace = TeraLib.vgui.Window( {
		text = TeraLib.lang.GetPhrase( 'TeraLib.NewPreset' ),
		-- Title bar, text entry and button rows, with a gap above, between and below the content
		size = { x = TeraLib.util.ScrW( NAME_WINDOW_WIDTH ), y = rowHeight * 3 + pad * 3 },
		upperFrameHeight = rowHeight,
		center = true,
		isDraggable = true,
	} )

	-- A one-off window, closing removes it instead of hiding
	workspace.Hide = function()
		table.RemoveByValue( TeraLib.vgui.windows, workspace:GetParent() )
		workspace:Remove()
	end

	local entry = TeraLib.vgui.TextEntry( {
		parent = workspace,
		dock = TOP,
		size = { x = 0, y = rowHeight },
		dockMargin = { pad, pad, pad, 0 },
		placeholder = TeraLib.lang.GetPhrase( 'TeraLib.InsertName' ),
	} )

	TeraLib.vgui.ColorableButton( {
		parent = workspace,
		dock = TOP,
		size = { x = 0, y = rowHeight },
		dockMargin = { pad, pad, pad, pad },
		text = TeraLib.lang.GetPhrase( 'TeraLib.Create' ),
		DoClick = function()
			local name = entry:GetValue()
			workspace:Hide()
			if name == '' then return end
			onConfirm( name )
		end,
	} )

	workspace:Show()

end

--[[
	Build the appearance page: theme selector, list of theme colors and one color mixer for the selected color.
	@return Panel
]]--
local function buildAppearancePanel()

	local app = TeraLib.vgui.appearance
	local pad = TeraLib.util.ScrW( PAGE_PADDING )
	local rowHeight = TeraLib.util.ScrH( ROW_HEIGHT )
	local swatchPadding = TeraLib.util.ScrH( SWATCH_PADDING )
	local rowGap = TeraLib.util.ScrH( ROW_GAP )
	-- Contrasts with the row so dark and bright swatches both stay visible
	local swatchOutline = TeraLib.util.InvertColor( app.button )
	local edited = copyTheme( app )
	local selected = COLOR_FIELDS[ 1 ]
	local rows = {}
	local combo, title, mixer

	local panel = vgui.Create( 'DPanel' )

	function panel:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, app.background )
	end

	local function selectField( field )
		selected = field
		for _, row in ipairs( rows ) do
			row.select = row.field == field
		end

		title:SetText( TeraLib.lang.GetPhrase( field.phrase ) )
		mixer:SetAlphaBar( field.alpha or false )
		mixer:SetColor( copyColor( edited[ field.key ] ) )
	end

	local function loadSelectedTheme()
		local _, theme = combo:GetSelected()
		if not theme then return false end
		edited = copyTheme( theme )
		selectField( selected )
		return true
	end

	-- TOP, BOTTOM and side docks have to be created before FILL ones
	TeraLib.vgui.ColorableButton( {
		parent = panel,
		dock = BOTTOM,
		size = { x = 0, y = rowHeight },
		dockMargin = { pad, pad, pad, pad },
		text = TeraLib.lang.GetPhrase( 'TeraLib.SaveColors' ),
		DoClick = function() applyTheme( edited ) end,
	} )

	combo = TeraLib.vgui.ComboBox( {
		parent = panel,
		dock = TOP,
		size = { x = 0, y = rowHeight },
		dockMargin = { pad, pad, pad, 0 },
	} )
	fillThemes( combo )

	local buttonRow = vgui.Create( 'DPanel', panel )
	buttonRow:Dock( TOP )
	buttonRow:SetTall( rowHeight )
	buttonRow:DockMargin( pad, pad, pad, 0 )
	buttonRow:SetPaintBackground( false )

	local themeButtons = {}

	-- Buttons share the row width equally
	function buttonRow:PerformLayout( w, h )
		local count = #themeButtons
		local buttonWidth = ( w - pad * ( count - 1 ) ) / count
		for i, button in ipairs( themeButtons ) do
			button:SetPos( ( i - 1 ) * ( buttonWidth + pad ), 0 )
			button:SetSize( buttonWidth, h )
		end
	end

	local function themeButton( phrase, onClick )
		themeButtons[ #themeButtons + 1 ] = TeraLib.vgui.ColorableButton( {
			parent = buttonRow,
			text = TeraLib.lang.GetPhrase( phrase ),
			DoClick = onClick,
		} )
	end

	themeButton( 'TeraLib.LoadPreset', loadSelectedTheme )

	themeButton( 'TeraLib.LoadPresetAndReset', function()
		if not loadSelectedTheme() then return end
		applyTheme( edited )
	end )

	themeButton( 'TeraLib.NewPreset', function()
		askThemeName( function( name )
			if isBuiltInName( name ) then
				notifyError( { 'TeraLib.Theme.BuiltInName', name } )
				return
			end

			local theme = copyTheme( edited )
			theme.name = name
			app.presetData.presets[ name ] = theme
			saveUserThemes()
			fillThemes( combo, name )
		end )
	end )

	themeButton( 'TeraLib.SavePreset', function()
		local _, theme = combo:GetSelected()
		if not isUserTheme( theme ) then
			notifyError( 'TeraLib.Theme.BuiltInReadOnly' )
			return
		end

		local saved = copyTheme( edited )
		saved.name = theme.name
		app.presetData.presets[ theme.name ] = saved
		saveUserThemes()
		fillThemes( combo, theme.name )
	end )

	themeButton( 'TeraLib.RemovePreset', function()
		local _, theme = combo:GetSelected()
		if not isUserTheme( theme ) then
			notifyError( 'TeraLib.Theme.BuiltInReadOnly' )
			return
		end

		app.presetData.presets[ theme.name ] = nil
		saveUserThemes()
		fillThemes( combo )
	end )

	local body = vgui.Create( 'DPanel', panel )
	body:Dock( FILL )
	body:DockMargin( pad, pad, pad, 0 )
	body:SetPaintBackground( false )

	local list = TeraLib.vgui.ScrollPanel( { parent = body, dock = LEFT, size = { x = TeraLib.util.ScrW( COLOR_LIST_WIDTH ), y = 0 } } )

	for _, field in ipairs( COLOR_FIELDS ) do
		local row = TeraLib.vgui.ColorableButton( {
			parent = list,
			dock = TOP,
			size = { x = 0, y = rowHeight },
			dockMargin = { 0, 0, 0, rowGap },
			text = TeraLib.lang.GetPhrase( field.phrase ),
			alignment = ALIGNMENT_LEFT,
			DoClick = function() selectField( field ) end,
		} )
		row.field = field
		row:SetTextInset( rowHeight + pad, 0 )
		list:AddItem( row )
		rows[ #rows + 1 ] = row

		local swatch = vgui.Create( 'DPanel', row )
		swatch:Dock( LEFT )
		swatch:SetWide( rowHeight - swatchPadding * 2 )
		swatch:DockMargin( swatchPadding, swatchPadding, 0, swatchPadding )
		swatch:SetMouseInputEnabled( false )

		function swatch:Paint( w, h )
			draw.RoundedBox( 0, 0, 0, w, h, edited[ field.key ] )
			surface.SetDrawColor( swatchOutline )
			surface.DrawOutlinedRect( 0, 0, w, h )
		end
	end

	local editor = vgui.Create( 'DPanel', body )
	editor:Dock( FILL )
	editor:DockMargin( pad, 0, 0, 0 )
	editor:DockPadding( pad, pad, pad, pad )

	function editor:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, app.surface )
	end

	title = TeraLib.vgui.Label( { parent = editor, dock = TOP, size = { x = 0, y = rowHeight } } )

	TeraLib.vgui.ColorableButton( {
		parent = editor,
		dock = BOTTOM,
		size = { x = 0, y = rowHeight },
		dockMargin = { 0, pad, 0, 0 },
		text = TeraLib.lang.GetPhrase( 'reset' ),
		DoClick = function()
			edited[ selected.key ] = copyColor( app[ selected.key ] )
			mixer:SetColor( copyColor( edited[ selected.key ] ) )
		end,
	} )

	mixer = vgui.Create( 'DColorMixer', editor )
	mixer:Dock( FILL )
	mixer:SetPalette( false )

	function mixer:ValueChanged( color )
		edited[ selected.key ] = copyColor( color )
	end

	selectField( selected )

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

	function window:AddCategory( name, panel, icon )
		sheet:AddSheets {
			{
				text = name,
				tab = panel,
				icon = icon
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
	TeraLib.vgui.settings:OpenPage( page )

end

TeraLib.OnReady( 'vgui', 'TeraLib.vgui.InitSettingsCategories', function()

	local aboutPanel = vgui.Create( 'DPanel' )

	function aboutPanel:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, TeraLib.vgui.appearance.background )

		-- Rewrap only when the size changes, WrapText is too heavy for every frame
		if self.oldW ~= w or self.oldH ~= h then
			self.oldW, self.oldH = w, h
			self.calculatedText = TeraLib.util.WrapText( TeraLib.lang.GetPhrase( 'TeraLib.Explanation' ), w - TeraLib.util.ScrW( ABOUT_TEXT_PADDING * 2 ), TeraLib.vgui.DEFAULT_FONT )
		end

		draw.DrawCalculatedMultilineText( self.calculatedText, TeraLib.vgui.DEFAULT_FONT, TeraLib.util.ScrW( ABOUT_TEXT_PADDING ), TeraLib.util.ScrH( ABOUT_TEXT_PADDING ) )
	end

	TeraLib.vgui.PoweredBy { parent = aboutPanel }

	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'TeraLib.About' ), aboutPanel, ABOUT_ICON )
	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'TeraLib.vgui' ), buildAppearancePanel(), APPEARANCE_ICON )

end )