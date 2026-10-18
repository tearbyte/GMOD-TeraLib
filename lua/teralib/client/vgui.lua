
local DESKTOP_WINDOW_SIZE = 1
local TWO_PI = math.pi * 2

-- Initialization
TeraLib.vgui = TeraLib.vgui or {
	windows = {},
	LastFrameTime = 0,
	Second = 0,
	SineWave = 0,
	PulseWave = 0,
}

-- Register in Desktop Windows
list.Set( 'DesktopWindows', 'teralib', {
	title = 'TeraLib',
	icon = 'materials/teralib/logo.png',
	width = DESKTOP_WINDOW_SIZE,
	height = DESKTOP_WINDOW_SIZE,
	onewindow = false,
	init = TeraLib.vgui.ShowSettings
} )

-- GUI load/reload function
local function loadGUI()

	-- Reload colors
	TeraLib.vgui.ReloadColors()

	-- Remove old windows
	for i = 1, #TeraLib.vgui.windows do
		local wind = TeraLib.vgui.windows[ i ]
		if ispanel( wind ) then wind:Remove() end
		TeraLib.vgui.windows[ i ] = nil
	end

	TeraLib.vgui.settings = TeraLib.vgui.SettingsWindow()

	TeraLib.SetReady( 'vgui' )

	TeraLib.vgui.Ready = true

end

local function unifiedThink()

	if not TeraLib.vgui then return end

	TeraLib.vgui.LastFrameTime = FrameTime()
	TeraLib.vgui.Second = ( ( TeraLib.vgui.Second or 0 ) + TeraLib.vgui.LastFrameTime ) % 1

	-- Both lasts 1 second
	TeraLib.vgui.SineWave = math.sin( TeraLib.vgui.Second * TWO_PI ) -- -1.0 <> 1.0
	TeraLib.vgui.PulseWave = math.abs( math.sin( TeraLib.vgui.Second * math.pi ) ) -- 0.0 <> 1.0

end

-- Console commands
concommand.Add( 'teralib_settings', TeraLib.vgui.ShowSettings )
concommand.Add( 'teralib_reload_gui', loadGUI )

-- Hooks
hook.Add( 'Think', 'TeraLib.vgui.UnifiedThink', unifiedThink )
hook.Add( 'InitPostEntity', 'TeraLib.vgui.ReloadGUI', loadGUI )
hook.Add( 'TeraLib.vgui.Reload', 'TeraLib.vgui.ReloadGUI', loadGUI )
hook.Add( 'TeraLibReloadGUI', 'TeraLib.vgui.ReloadGUI', loadGUI )
