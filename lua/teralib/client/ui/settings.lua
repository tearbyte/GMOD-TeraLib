function TeraLib.vgui.SettingsWindow()

	local window = TeraLib.vgui.Window( {
		text = TeraLib.lang.GetPhrase( 'TeraLib.Settings' ),
		size = {
			x = TeraLib.util.ScrW( 1300 ),
			y = TeraLib.util.ScrH( 800 ),
		},
		center = true,
	} )

	local sheet = TeraLib.vgui.PropertySheetVertical({
		parent = window
	})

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
	if not IsValid( TeraLib.vgui.Settings ) then return end
	page = isnumber( page ) and page or 1
	TeraLib.vgui.Settings:Show()
	TeraLib.vgui.Settings:OpenPage( page or 1 )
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

hook.Add( 'TeraLib.vgui.Ready', '__TeraLib.InitSettingsCategories', function()

	local aboutPanel = vgui.Create( 'DPanel' )

	function aboutPanel:Paint( w, h )

		draw.RoundedBox( 0, 0, 0, w, h, TeraLib.vgui.appearance.Base )

		if self.calculatedText then
			draw.DrawCalculatedMultilineText( self.calculatedText, 'TeraLibResizableFont', TeraLib.util.ScrW( 10 ), TeraLib.util.ScrH( 10 ) )
		end

		if self.oldw == w and self.oldh == h then
			self.calculatedText = TeraLib.util.WrapText( TeraLib.lang.GetPhrase( 'TeraLib.Explanation' ), w - TeraLib.util.ScrW( 20 ), 'TeraLibResizableFont' )
			return
		end

		self.oldw = w
		self.oldh = h

	end

	TeraLib.vgui.PoweredBy { parent = aboutPanel }

	TeraLib.vgui.Settings:AddCategory( TeraLib.lang.GetPhrase( 'TeraLib.About' ), aboutPanel )

	--[[-- ListView demo with random data
	local listPanel = vgui.Create( 'DPanel' )

	function listPanel:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, TeraLib.vgui.appearance.Base )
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

	TeraLib.vgui.Settings:AddCategory( 'ListView Demo', listPanel )]]
end )