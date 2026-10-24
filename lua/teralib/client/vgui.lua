
local DESKTOP_WINDOW_SIZE = 1
local TWO_PI = math.pi * 2

-- Initialization, TeraLib.vgui itself is already created by enums.lua
TeraLib.vgui.lastFrameTime = 0
TeraLib.vgui.second = 0
TeraLib.vgui.sineWave = 0
TeraLib.vgui.pulseWave = 0

list.Set( 'DesktopWindows', 'teralib', {
	title = 'TeraLib',
	icon = 'materials/teralib/logo.png',
	width = DESKTOP_WINDOW_SIZE,
	height = DESKTOP_WINDOW_SIZE,
	onewindow = false,
	init = TeraLib.vgui.ShowSettings
} )

--[[
	Load the theme and rebuild the GUI. Colors are read from the DB asynchronously, so the GUI is built a few frames later
	@param callback function|nil - called once the GUI is rebuilt
]]--
local function loadGUI( callback )

	TeraLib.vgui.ReloadColors( function()
		for i = 1, #TeraLib.vgui.windows do
			local wind = TeraLib.vgui.windows[ i ]
			if ispanel( wind ) then wind:Remove() end
			TeraLib.vgui.windows[ i ] = nil
		end

		TeraLib.vgui.settings = TeraLib.vgui.SettingsWindow()

		TeraLib.SetReady( 'vgui' )
		if callback then callback() end
	end )

end

local function unifiedThink()

	TeraLib.vgui.lastFrameTime = FrameTime()
	TeraLib.vgui.second = ( TeraLib.vgui.second + TeraLib.vgui.lastFrameTime ) % 1

	-- Both lasts 1 second
	TeraLib.vgui.sineWave = math.sin( TeraLib.vgui.second * TWO_PI ) -- -1.0 <> 1.0
	TeraLib.vgui.pulseWave = math.abs( math.sin( TeraLib.vgui.second * math.pi ) ) -- 0.0 <> 1.0

end

concommand.Add( 'teralib_settings', TeraLib.vgui.ShowSettings )
-- Console command passes the player as the first argument, it isn't a callback
concommand.Add( 'teralib_reload_gui', function() loadGUI() end )

hook.Add( 'Think', 'TeraLib.vgui.UnifiedThink', unifiedThink )
hook.Add( 'InitPostEntity', 'TeraLib.vgui.ReloadGUI', loadGUI )
hook.Add( 'TeraLib.vgui.Reload', 'TeraLib.vgui.ReloadGUI', loadGUI )
