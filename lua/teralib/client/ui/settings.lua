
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

-- Order matches TeraLib.vgui.SaveColors arguments
local COLOR_FIELDS = {
	{ key = 'base', phrase = 'TeraLib.BaseColor' },
	{ key = 'secondBase', phrase = 'TeraLib.SecondColor' },
	{ key = 'buttonColor', phrase = 'TeraLib.ButtonColor' },
	{ key = 'hover', phrase = 'TeraLib.HoverColor' },
	{ key = 'fraction', phrase = 'TeraLib.Fraction' },
	{ key = 'scrollPanelColor', phrase = 'TeraLib.ScrollPanel', alpha = true },
	{ key = 'scrollHead', phrase = 'TeraLib.ScrollHead', alpha = true },
	{ key = 'selection', phrase = 'TeraLib.Selection' },
	{ key = 'enable', phrase = 'TeraLib.CheckBoxEnable' },
	{ key = 'disable', phrase = 'TeraLib.CheckBoxDisable' },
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
		draw.RoundedBox( 0, 0, 0, w, h, app.base )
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
			local colors = {}
			for i, field in ipairs( COLOR_FIELDS ) do
				colors[ i ] = pending[ field.key ] or false
			end

			-- false keeps the current value, same as nil, but doesn't break unpack
			TeraLib.vgui.SaveColors( unpack( colors, 1, #COLOR_FIELDS ) )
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
			draw.RoundedBox( 0, 0, 0, w, h, app.secondBase )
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


--[[local TEST_LIST_ROW_COUNT = 32
local TEST_LIST_NAMES = {
	'Hellscream', 'BlepNoir', 'Tera', 'Garry', 'Vortex', 'Phantom',
	'Specter', 'Echo', 'Nova', 'Quark', 'Rogue', 'Saber', 'Titan',
	'Vex', 'Wisp', 'Zephyr', 'Astra', 'Bolt', 'Cinder', 'Drift',
}
local TEST_LIST_STATUSES = { 'Online', 'Idle', 'Busy', 'Offline' }
local TEST_LIST_CLASSES = { 'Soldier', 'Medic', 'Engineer', 'Scout', 'Spy', 'Sniper' }
local TEST_LIST_REFRESH_HEIGHT = 28]]

--[[
	Build a row for a single connected player.
	@param ply Player
	@param index number - row index
	@return table - row values
]]--
--[[local function buildPlayerRow( ply, index )

	local isBot = ply:IsBot()
	local teamName = team.GetName( ply:Team() )
	local class = isBot and 'Bot' or ( teamName ~= '' and teamName or 'Player' )
	local kd = string.format( '%d/%d', ply:Frags(), ply:Deaths() )
	local status = isBot and 'Bot' or 'Online'

	return {
		tostring( index ),
		ply:Nick(),
		class,
		tostring( ply:Frags() ),
		kd,
		tostring( ply:Ping() ),
		status,
	}

end]]

--[[
	Generate test rows: real connected players/bots first, then random fillers.
	@param count number - desired total row amount
	@return table - array of row arrays
]]--
--[[local function generateTestRows( count )

	local rows = {}
	local players = player.GetAll()

	for i, ply in ipairs( players ) do
		if i > count then break end
		rows[ i ] = buildPlayerRow( ply, i )
	end

	for i = #rows + 1, count do
		local name = TEST_LIST_NAMES[ math.random( #TEST_LIST_NAMES ) ]
		local suffix = math.random( 100, 9999 )
		local status = TEST_LIST_STATUSES[ math.random( #TEST_LIST_STATUSES ) ]
		local class = TEST_LIST_CLASSES[ math.random( #TEST_LIST_CLASSES ) ]
		local score = math.random( 0, 99999 )
		local kd = string.format( '%d/%d', math.random( 0, 250 ), math.random( 0, 250 ) )
		local ping = math.random( 5, 350 )

		rows[ i ] = {
			tostring( i ),
			name .. '_' .. suffix,
			class,
			tostring( score ),
			kd,
			tostring( ping ),
			status,
		}
	end

	return rows

end]]

TeraLib.OnReady( 'vgui', '__TeraLib.InitSettingsCategories', function()

	local aboutPanel = vgui.Create( 'DPanel' )

	function aboutPanel:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, TeraLib.vgui.appearance.base )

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

	--[[-- ListView demo with random data
	local listPanel = vgui.Create( 'DPanel' )

	function listPanel:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, TeraLib.vgui.appearance.base )
	end

	local refreshButton = TeraLib.vgui.ColorableButton( {
		parent = listPanel,
		text = 'Regenerate random data',
		dock = TOP,
		size = { x = 0, y = TeraLib.util.ScrH( TEST_LIST_REFRESH_HEIGHT ) },
		dockMargin = { TeraLib.util.ScrW( 5 ), TeraLib.util.ScrH( 5 ), TeraLib.util.ScrW( 5 ), TeraLib.util.ScrH( 2 ) },
		fractionOnHover = true,
		fractionType = 1,
	} )

	local listView = TeraLib.vgui.ListView( {
		parent = listPanel,
		dock = FILL,
		dockMargin = { TeraLib.util.ScrW( 5 ), TeraLib.util.ScrH( 3 ), TeraLib.util.ScrW( 5 ), TeraLib.util.ScrH( 5 ) },
		multiSelect = false,
		sortable = true,
		columns = {
			{ name = '#',		width = 30 },
			{ name = 'Player',	width = 180 },
			{ name = 'Class',	width = 100 },
			{ name = 'Score',	width = 80 },
			{ name = 'K/D',		width = 80 },
			{ name = 'Ping',	width = 60 },
			'Status',
		},
		lines = generateTestRows( TEST_LIST_ROW_COUNT ),
		OnRowSelected = function( self, lineId, line )
			print( '[TeraLib.ListView] Selected row #' .. lineId .. ': ' .. line:GetColumnText( 2 ) )
		end,
	} )

	refreshButton.DoClick = function()
		listView:Clear()
		listView:AddLines( generateTestRows( TEST_LIST_ROW_COUNT ) )
	end

	TeraLib.vgui.settings:AddCategory( 'ListView Demo', listPanel )]]

end )