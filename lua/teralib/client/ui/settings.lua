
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
local PREVIEW_WIDTH = 320
local PREVIEW_CARD_ROWS = 4
local PREVIEW_FILL_ROWS = 2 -- Progress bar and running stripe
local PREVIEW_PROGRESS_SPEED = 0.25 -- Progress loops per second
local STYLE_SWITCH_TYPE = 5 -- Round knob

-- Indexed by TeraLib.notify.LAYOUT_*
local NOTIFY_LAYOUT_PHRASES = {
	'TeraLib.NotifyLayout.Bottom',
	'TeraLib.NotifyLayout.Side',
	'TeraLib.NotifyLayout.Center',
}
local FRACTION_FILL = 1
local FRACTION_STRIPE = 5
local PREVIEW_SCROLL_HEIGHT = 130
local PREVIEW_SCROLL_ROWS = 8
local PREVIEW_LIST_ROWS = 15
local PREVIEW_INDEX_WIDTH = 40
local PREVIEW_SWITCH_TYPES = { 3, 5 } -- Square and round knob

local COLOR_FIELDS = {
	{ key = 'background', phrase = 'TeraLib.Color.Background' },
	{ key = 'surface', phrase = 'TeraLib.Color.Surface' },
	{ key = 'surfaceAlt', phrase = 'TeraLib.Color.SurfaceAlt' },
	{ key = 'text', phrase = 'TeraLib.Color.Text' },
	{ key = 'button', phrase = 'TeraLib.Color.Button' },
	{ key = 'buttonHover', phrase = 'TeraLib.Color.ButtonHover' },
	{ key = 'accent', phrase = 'TeraLib.Color.Accent' },
	{ key = 'active', phrase = 'TeraLib.Color.Active' },
	{ key = 'scrollTrack', phrase = 'TeraLib.Color.ScrollTrack', alpha = true },
	{ key = 'scrollGrip', phrase = 'TeraLib.Color.ScrollGrip', alpha = true },
	{ key = 'switchOn', phrase = 'TeraLib.Color.SwitchOn' },
	{ key = 'switchOff', phrase = 'TeraLib.Color.SwitchOff' },
	-- Shown in the notifications section of the list
	{ key = 'notifyError', phrase = 'TeraLib.Color.NotifyError', notify = true },
	{ key = 'notifyHint', phrase = 'TeraLib.Color.NotifyHint', notify = true },
	{ key = 'notifyUndo', phrase = 'TeraLib.Color.NotifyUndo', notify = true },
	{ key = 'notifyCleanup', phrase = 'TeraLib.Color.NotifyCleanup', notify = true },
}

local function copyColor( color )
	return Color( color.r, color.g, color.b, color.a )
end

-- The preview keeps references to the edited colors, so they are changed in place instead of replaced
local function assignColor( target, source )
	target.r, target.g, target.b, target.a = source.r, source.g, source.b, source.a
end

--[[
	Copy every theme color from a theme or the appearance table.
	Saved themes come from JSON and may miss newer keys, those fall back to the current theme.
	@param source table
	@return table - { [themeKey] = Color }
]]--
local function copyTheme( source )

	local app = TeraLib.vgui.appearance
	local theme = {}

	for _, field in ipairs( COLOR_FIELDS ) do
		theme[ field.key ] = copyColor( source[ field.key ] or app[ field.key ] )
	end

	for _, key in ipairs( TeraLib.vgui.THEME_STYLE_KEYS ) do
		theme[ key ] = source[ key ] or app[ key ]
	end

	return theme

end

--[[
	Set the text color of every descendant that has text.
	@param panel Panel
	@param color Color
]]--
local function applyTextColor( panel, color )

	for _, child in ipairs( panel:GetChildren() ) do
		if child.SetTextColor then child:SetTextColor( color ) end
		applyTextColor( child, color )
	end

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

	-- Saving and reloading are asynchronous, the settings are shown again once the GUI is rebuilt
	TeraLib.vgui.SaveColors( colors, function()
		hook.Run( 'TeraLib.vgui.Reload', function()
			TeraLib.vgui.ShowSettings( TeraLib.lang.GetPhrase( 'TeraLib.vgui' ) )
		end )
	end )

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
	Build the live preview: components drawn with the edited, not yet applied colors.
	Components keep references to the passed Color objects, so editing them in place updates the preview.
	@param parent Panel
	@param colors table - { [themeKey] = Color }, edited in place by the color mixer
	@return Panel
]]--
local function buildPreview( parent, colors )

	local pad = TeraLib.util.ScrW( PAGE_PADDING )
	local rowHeight = TeraLib.util.ScrH( ROW_HEIGHT )
	local rowSize = { x = 0, y = rowHeight }
	local switches = {}
	local buttons = {}

	local preview = vgui.Create( 'DPanel', parent )
	preview:Dock( RIGHT )
	preview:SetWide( TeraLib.util.ScrW( PREVIEW_WIDTH ) )
	preview:DockMargin( pad, 0, 0, 0 )
	preview:DockPadding( pad, pad, pad, pad )

	function preview:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, colors.background )
	end

	local appliedTextColor

	function preview:Think()
		-- Switch recolors itself only while its knob moves
		for _, switch in ipairs( switches ) do
			switch:updateActiveColor()
		end

		-- Labels copy their text color when it's set, the edited one is given to every text again on change
		local text = colors.text
		if appliedTextColor and appliedTextColor.r == text.r and appliedTextColor.g == text.g and appliedTextColor.b == text.b and appliedTextColor.a == text.a then return end

		appliedTextColor = copyColor( text )
		applyTextColor( self, text )
	end

	local function previewButton( card, phrase, extra )

		local data = {
			parent = card,
			dock = TOP,
			size = rowSize,
			dockMargin = { 0, 0, 0, pad },
			text = TeraLib.lang.GetPhrase( phrase ),
			buttonColor = colors.button,
			hoverColor = colors.buttonHover,
			fractionColor = colors.accent,
			selectColor = colors.active,
			fractionOnHover = true,
			fillStyle = colors.fillStyle,
			buttonStyle = colors.buttonStyle,
		}
		if extra then table.Merge( data, extra ) end

		local button = TeraLib.vgui.ColorableButton( data )
		buttons[ #buttons + 1 ] = button
		return button

	end

	TeraLib.vgui.Label( { parent = preview, dock = TOP, size = rowSize, text = TeraLib.lang.GetPhrase( 'TeraLib.Preview' ) } )

	local card = vgui.Create( 'DPanel', preview )
	card:Dock( TOP )
	card:DockPadding( pad, pad, pad, 0 )
	-- Three buttons and the switch row, each with a gap below
	card:SetTall( ( rowHeight + pad ) * PREVIEW_CARD_ROWS + pad )

	function card:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, colors.surface )
	end

	previewButton( card, 'TeraLib.Color.Button' )
	previewButton( card, 'TeraLib.Color.Active' ).select = true
	previewButton( card, 'TeraLib.Color.ButtonHover', { noBgColor = true, type = TRANSPARENT } )

	local switchRow = vgui.Create( 'DPanel', card )
	switchRow:Dock( TOP )
	switchRow:SetTall( rowHeight )
	switchRow:SetPaintBackground( false )

	for _, switchType in ipairs( PREVIEW_SWITCH_TYPES ) do
		for _, active in ipairs( { false, true } ) do
			switches[ #switches + 1 ] = TeraLib.vgui.Switch( {
				parent = switchRow,
				dock = LEFT,
				dockMargin = { 0, 0, pad, 0 },
				type = switchType,
				height = rowHeight,
				active = active,
				activeColor = colors.switchOn,
				inactiveColor = colors.switchOff,
				buttonColor = colors.button,
			} )
		end
	end

	local fillCard = vgui.Create( 'DPanel', preview )
	fillCard:Dock( TOP )
	fillCard:DockMargin( 0, pad, 0, 0 )
	fillCard:DockPadding( pad, pad, pad, 0 )
	fillCard:SetTall( ( rowHeight + pad ) * PREVIEW_FILL_ROWS + pad )

	function fillCard:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, colors.surface )
	end

	previewButton( fillCard, 'TeraLib.FillBlocks', {
		text = '',
		fractionOnHover = false,
		fractionType = FRACTION_FILL,
		think = function( s ) s.fraction = ( RealTime() * PREVIEW_PROGRESS_SPEED ) % 1 end,
	} )
	previewButton( fillCard, 'TeraLib.FillBlocks', { text = '', fractionOnHover = false, fractionType = FRACTION_STRIPE } )

	local scroll = TeraLib.vgui.ScrollPanel( {
		parent = preview,
		dock = TOP,
		size = { x = 0, y = TeraLib.util.ScrH( PREVIEW_SCROLL_HEIGHT ) },
		dockMargin = { 0, pad, 0, 0 },
		lineBkgColor = colors.scrollTrack,
		gripColor = colors.scrollGrip,
		buttonColor = colors.button,
		buttonHoverColor = colors.buttonHover,
	} )

	function scroll:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, colors.surface )
	end

	for i = 1, PREVIEW_SCROLL_ROWS do
		scroll:AddItem( previewButton( scroll, 'TeraLib.Color.ScrollTrack', { text = i .. '. ' .. TeraLib.lang.GetPhrase( 'TeraLib.Color.ScrollTrack' ) } ) )
	end

	local lines = {}
	for i = 1, PREVIEW_LIST_ROWS do
		lines[ i ] = { i, TeraLib.lang.GetPhrase( 'noname' ) }
	end

	local listView = TeraLib.vgui.ListView( {
		parent = preview,
		dock = FILL,
		dockMargin = { 0, pad, 0, 0 },
		color = colors.surface,
		textColor = colors.text,
		headerColor = colors.surfaceAlt,
		lineColor = colors.surface,
		altLineColor = colors.surfaceAlt,
		selectionColor = colors.active,
		columns = { { name = '#', width = TeraLib.util.ScrW( PREVIEW_INDEX_WIDTH ) }, TeraLib.lang.GetPhrase( 'TeraLib.Color.SurfaceAlt' ) },
		lines = lines,
	} )

	TeraLib.vgui.StyleScrollbar( listView.VBar, {
		track = colors.scrollTrack,
		button = colors.button,
		buttonHover = colors.buttonHover,
		grip = colors.scrollGrip,
	} )

	-- Called by the style switches in the color list, the preview buttons switch right away
	function preview:applyStyles()
		for _, button in ipairs( buttons ) do
			button.fillStyle = colors.fillStyle
			button.buttonStyle = colors.buttonStyle
		end
	end

	return preview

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
	local combo, title, mixer, preview, fillSwitch, outlineSwitch, layoutCombo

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

		local source = copyTheme( theme )
		for _, field in ipairs( COLOR_FIELDS ) do
			assignColor( edited[ field.key ], source[ field.key ] )
		end

		for _, key in ipairs( TeraLib.vgui.THEME_STYLE_KEYS ) do
			edited[ key ] = source[ key ]
		end

		-- Setting active directly doesn't call OnToggle, so the preview is updated here
		fillSwitch.active = edited.fillStyle == FILL_BLOCKS
		outlineSwitch.active = edited.buttonStyle == TRANSPARENT
		layoutCombo:ChooseOptionID( edited.notifyLayout )
		preview:applyStyles()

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

	-- Section header of the list, the first one has no gap above
	local function sectionHeader( phrase, first )
		list:AddItem( TeraLib.vgui.Label( {
			parent = list,
			dock = TOP,
			size = { x = 0, y = rowHeight },
			dockMargin = { pad, first and 0 or pad, 0, rowGap },
			text = TeraLib.lang.GetPhrase( phrase ),
		} ) )
	end

	-- Row of a theme color: the swatch of the edited color and the name, a click opens it in the mixer
	local function colorRow( field )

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

	sectionHeader( 'TeraLib.Section.Colors', true )

	for _, field in ipairs( COLOR_FIELDS ) do
		if field.notify then continue end
		colorRow( field )
	end

	--[[
		Style row: looks like the color rows, with a switch in place of the swatch. Applied with the colors.
		@param phrase string
		@param active boolean
		@param onToggle function( active ) - updates the edited styles
	]]--
	local function styleRow( phrase, active, onToggle )

		local row = TeraLib.vgui.ColorableButton( {
			parent = list,
			dock = TOP,
			size = { x = 0, y = rowHeight },
			dockMargin = { 0, 0, 0, rowGap },
			text = TeraLib.lang.GetPhrase( phrase ),
			alignment = ALIGNMENT_LEFT,
		} )
		list:AddItem( row )

		local switch = TeraLib.vgui.Switch( {
			parent = row,
			dock = LEFT,
			dockMargin = { swatchPadding, swatchPadding, 0, swatchPadding },
			type = STYLE_SWITCH_TYPE,
			height = rowHeight - swatchPadding * 2,
			active = active,
			OnToggle = function( _, state )
				onToggle( state )
				preview:applyStyles()
			end,
		} )

		-- The whole row toggles it, without the row's own click sound on top of the switch one
		switch:SetMouseInputEnabled( false )
		row.DoClick = function() switch:DoClick() end
		row:SetTextInset( switch:GetWide() + swatchPadding + pad, 0 )

		return switch

	end

	sectionHeader( 'TeraLib.Section.Buttons' )

	fillSwitch = styleRow( 'TeraLib.FillBlocks', edited.fillStyle == FILL_BLOCKS, function( active )
		edited.fillStyle = active and FILL_BLOCKS or FILL_SOLID
	end )

	outlineSwitch = styleRow( 'TeraLib.ButtonsOutlined', edited.buttonStyle == TRANSPARENT, function( active )
		edited.buttonStyle = active and TRANSPARENT or BASIC
	end )

	sectionHeader( 'TeraLib.Section.Notifications' )

	-- Notification layout, applied with the colors: the GUI reload recreates the notification container
	local layouts = {}
	for i, phrase in ipairs( NOTIFY_LAYOUT_PHRASES ) do
		layouts[ i ] = { name = TeraLib.lang.GetPhrase( phrase ), data = i }
	end

	layoutCombo = TeraLib.vgui.ComboBox( {
		parent = list,
		dock = TOP,
		size = { x = 0, y = rowHeight },
		dockMargin = { 0, 0, 0, rowGap },
		-- Keep the LAYOUT_* order instead of the alphabetical one
		sort = false,
		options = layouts,
	} )
	layoutCombo:ChooseOptionID( edited.notifyLayout )
	layoutCombo.OnSelect = function( _, _, _, layout ) edited.notifyLayout = layout end
	list:AddItem( layoutCombo )

	for _, field in ipairs( COLOR_FIELDS ) do
		if not field.notify then continue end
		colorRow( field )
	end

	preview = buildPreview( body, edited )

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
			assignColor( edited[ selected.key ], app[ selected.key ] )
			mixer:SetColor( copyColor( edited[ selected.key ] ) )
		end,
	} )

	mixer = vgui.Create( 'DColorMixer', editor )
	mixer:Dock( FILL )
	mixer:SetPalette( false )

	function mixer:ValueChanged( color )
		assignColor( edited[ selected.key ], color )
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