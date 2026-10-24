
# GMOD TeraLib

[Русская версия](README.ru.md)

An open source Garry's Mod library with unified subsystems for addon development:

- **VGUI** — a set of themeable components (`TeraLibWindow`, `TeraLibColorableButton`, `TeraLibSwitch`, `TeraLibSlider`, `TeraLibListView`, …) with a shared colour theme the player can customise in the settings window: one text colour for every component and a hover that keeps the tint of coloured and selected elements. Themes are stored in the player's local SQLite database through the DB wrapper.
- **Lang** — shared (client + server) localisation with `en` / `ru` / `uk` built in.
- **DB** — a database wrapper with a single API over SQLite and MySQL (MySQLoo is picked automatically when installed), with transactions on both drivers. A built-in SQLite instance is always available on both client and server as `TeraLib.db:Get( 'SQLite' )`, and `TeraLib.db:GetDefaultDB()` gives a database shared by every TeraLib addon (a registered `DefaultDB`, the built-in SQLite otherwise).
- **Logger** — levelled, coloured console logging.
- **Net** — `TeraLib.net.SendTo` sends a net message to a player, a list of players, players matching a filter function or everyone.
- **Notify** — chat messages and on-screen notifications that can be sent from the server and are translated on each client with placeholder substitution.
- **Utils** — screen-relative sizing, text wrapping, multiline text drawing, a reliable `TeraLib.PlayerFullyInitialized` hook.

## Installation

Subscribe on the [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3013984464) or drop this folder into `garrysmod/addons/`.

A dedicated server adds the Workshop item to clients automatically (`resource.AddWorkshop`). A listen server skips it, so the Workshop copy doesn't replace a local one of the host. For MySQL support, install the [MySQLoo](https://github.com/FredyH/MySQLoo) binary module.

## Quick start

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.OpenMenu', function()
	local workspace = TeraLib.vgui.Window( {
		text = 'My addon',
		size = { x = TeraLib.util.ScrW( 600 ), y = TeraLib.util.ScrH( 400 ) },
		center = true,
	} )

	TeraLib.vgui.ColorableButton( {
		parent = workspace,
		text = TeraLib.lang.GetPhrase( 'reset' ),
		dock = TOP,
		fractionOnHover = true,
		DoClick = function() print( 'Clicked!' ) end,
	} )

	-- Windows are created hidden, Show() plays the open animation
	workspace:Show()
end )
```

Console commands: `teralib_settings` opens the settings window, `teralib_reload_gui` rebuilds the GUI.

## Project structure

```
lua/
├── autorun/!!!___teralib_init.lua    loader, prefixed to load before other addons
└── teralib/
    ├── enums.lua, lang.lua, logger.lua, notify.lua    shared
    ├── db.lua                             shared: driver selection, built-in SQLite instance + TeraLib.db
    ├── db/                                base / sqlite drivers (shared), mysqloo driver (server)
    ├── server/
    │   ├── net.lua                        TeraLib.net.SendTo
    │   └── player_init.lua
    └── client/
        ├── util.lua, draw.lua, player_init.lua
        ├── vgui.lua                       GUI lifecycle, hooks, concommands
        ├── vgui/                          colours, base helpers, components, wrappers
        └── ui/                            settings window, styled notifications
```

## Documentation

- [API.md](API.md) — full API reference (in Russian)
- [LOGGER_GUIDE.md](LOGGER_GUIDE.md) — when to use each log level (in Russian)

## Links

- Steam Workshop — https://steamcommunity.com/sharedfiles/filedetails/?id=3013984464
- Want to help translate the docs? Contact me: bite.a.tear@gmail.com
