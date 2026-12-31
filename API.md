
# TeraLib — API Reference

[Русская версия](#русская-версия)

Modules: [Core](#core) · [Logger](#logger) · [Lang](#lang) · [Enums](#enums) · [DB](#db) · [Net](#net) · [Notify](#notify) · [PlayerInit](#playerinit) · [Util](#util) · [Draw](#draw) · [VGUI](#vgui)

Practical guides for each module are listed in [README.md](README.md#documentation).

---

## Core

Loader: `lua/autorun/!!!___teralib_init.lua`. The `lua/autorun/` files of all addons are loaded in the alphabetical order of their names; the `!!!___` prefix (`!` comes before digits, letters and `_` in ASCII) puts TeraLib first, so its API and localization are available to other addons while they load. Don't rename the file without the prefix.

Module load order: shared (`logger`, `lang`, `enums`, `rand`, `ghosts`, `db`, `notify`) → server (`net`, `player_init`) → client.

### Local additions

- `TeraLib.rand.FromString( seed )` and `FromKey( seed, key )` return deterministic generators. Pass the generator as the first argument to `Int`, `Float01`, `FloatRange`, `Bool`, `Choice` or `Color`. The readiness phase is `rand`.
- `TeraLib.ghosts.Set( name, data )` creates or updates a preview. Provide `model` and optionally `pos`, `ang`, `skin`, `color`, `material`, `bodygroups`, `poseparams` and `bonemanip`. Use `Remove( name )` or `Clear()` to release previews. The readiness phase is `ghosts`.
- `TeraLib.me` stores the local player after `InitPostEntity`. On the client, `TeraLib.util.FormatTime( seconds, maxUnits )` displays up to two units by default.
- `TeraLib.lang.GetPluralForm( count, lang )` selects a form. Register custom rules with `AddPluralRule( lang, rule )`. Replacing a translation logs its key and source file.
- Window options include `noClose`. Vertical sheets support `buttonMargin` and a per-button `font`.

| Name | Description |
|---|---|
| `TeraLib` | Global table of the library |
| `TeraLib.WORKSHOP_ID` | Steam Workshop ID of the addon |
| `TeraLib.PrintLoad( str )` | Print a line inside the loading log frame |
| `TeraLib.Depends( phases, id, fn, oneShot )` | Run a callback once all dependencies are ready |
| `TeraLib.OnReady( phase, id, fn )` | Subscribe to a ready phase (see below) |
| `TeraLib.IsReady( phase )` | Whether the phase is reached |
| `TeraLib.SetReady( phase )` | Signal a named phase and notify its subscribers |

### Addon dependencies

Pass a phase name or an array of names and a string subscription ID. If all phases are ready, `fn` runs immediately. Otherwise it runs when the last dependency becomes ready. Repeated signals for one phase cannot satisfy another dependency.

By default, each subsequent signal from any listed phase calls `fn` again. Pass `true` as the fourth argument for one call per registration. All hooks for that subscription are removed before the callback runs, even if it calls `SetReady` itself.

```lua
TeraLib.Depends( { 'db', 'lang', 'MyAddon.Database' }, 'MyShop.Init', function()
	MyShop.Init()
end, true )

TeraLib.Depends( 'vgui', 'MyShop.Menu', function()
	MyShop.BuildMenu()
end )
```

A string phase scopes the ID to that phase. For arrays, use a unique group ID. Registering the same group ID again replaces its entire dependency list. The compatibility wrapper `OnReady( phase, id, fn )` calls `Depends( phase, id, fn )`.

### Ready phases

TeraLib loads before other addons, so its Ready hooks run while it loads — before other code gets to `hook.Add`, and a plain subscription just misses them. `TeraLib.OnReady` solves that: if the phase is already reached, `fn` is called right away, and either way the function stays subscribed to the hook of the phase (the `vgui` phase repeats on every GUI reload).

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Menu', function()
	TeraLib.vgui.settings:AddCategory( 'My addon', vgui.Create( 'DPanel' ) )
end )
```

| Phase | Hook | Side | Reached when |
|---|---|---|---|
| `lang` | `TeraLib.lang.Ready` | shared | The built-in translations are loaded |
| `db` | `TeraLib.db.Ready` | shared | The DB module is loaded, the built-in SQLite is registered |
| `util` | `TeraLib.util.Ready` | client | `TeraLib.util` is loaded |
| `loaded` | `TeraLib.Loaded` | shared | All modules are loaded |
| `vgui` | `TeraLib.vgui.Ready` | client | The GUI is created (`InitPostEntity`) and after every GUI reload |

The hooks are kept for compatibility, subscribing to them directly isn't recommended.

#### Custom addon phases

Once TeraLib has loaded, any addon can publish a phase. Use a unique, case-sensitive name such as `MyAddon.Database`. Reserve the built-in names above, plus `rand` and `ghosts`, for TeraLib. Each Lua realm tracks readiness separately.

```lua
-- Consumer, before or after the provider
TeraLib.OnReady( 'MyAddon.Database', 'MyShop.Load', function()
	MyShop.Load()
end )

-- Provider, after initialization
TeraLib.SetReady( 'MyAddon.Database' )
```

Each call to `SetReady` runs subscribers again. Reusing an id replaces the previous handler for that phase. Return nil so other hooks can run. `IsReady` returns false until the first signal.

> Known nuances: autorefresh of a file calling `OnReady` calls `fn` again for an already reached phase (for example, the settings tabs are duplicated until `teralib_reload_gui`); autorefresh of `!!!___teralib_init.lua` resets every flag together with the `TeraLib` table.

---

## Logger

Levelled colored console output. Table: `TeraLib.logger`. File: `lua/teralib/logger.lua` (shared).

How to choose the level is described in [LOGGER_GUIDE.md](LOGGER_GUIDE.md).

| Method | Description |
|---|---|
| `TeraLib.logger:Debug( category, message, ... )` | `DEBUG` level |
| `TeraLib.logger:Info( category, message, ... )` | `INFO` level |
| `TeraLib.logger:Warn( category, message, ... )` | `WARN` level |
| `TeraLib.logger:Error( category, message, ... )` | `ERROR` level, prints a stack trace |
| `TeraLib.logger:Fatal( category, message, ... )` | `FATAL` level, prints a stack trace |
| `TeraLib.logger:Log( level, category, message, ... )` | Output with any level |
| `TeraLib.logger:SetMinLevel( level )` | Minimum printed level (`INFO` by default) |
| `TeraLib.logger.minLevel` | Current minimum level (a field, change it with `SetMinLevel`) |

`message` is a `string.format` format string, `...` are its arguments. The string is formatted only if the level passes the filter, but the arguments are always evaluated.

Levels: `TeraLib.logger.levels` — `DEBUG = 1`, `INFO = 2`, `WARN = 3`, `ERROR = 4`, `FATAL = 5`.

Line format:
```
[TeraLib] 12:34:56: DB:MySQL [ERROR]: Connection failed: ...
```

---

## Lang

Localization subsystem. Table: `TeraLib.lang`. File: `lua/teralib/lang.lua` (shared).

Unlike the stock `language.*`, the module is available on the server too — for example, to build notifications on the server side. The client language follows the `gmod_language` convar.

### `TeraLib.lang.GetPhrase( phrase [, lang] )`

Returns the localized string of the `phrase` key.

Lookup order:
1. The client cache `TeraLib.lang.cache` (client only and only for the current language)
2. `TeraLib.lang[lang]` — the given or the current language (`TeraLib.lang.cur`)
3. `TeraLib.lang.en` — the English fallback
4. The stock `language.GetPhrase` (client only)
5. The `phrase` key itself

| Parameter | Type | Description |
|---|---|---|
| `phrase` | `string` | Phrase key. A non-string is returned as is |
| `lang` | `string` \| `Player` | Optional language code (`'ru'`, `'en'`, …). The current one by default. On the server a player can be passed — the language is taken from their `gmod_language`. The server learns the language of a player on connect: if they change it later, the server keeps the old one until they reconnect |

**Returns:** `string`

---

### `TeraLib.lang.Add( lang, keyPhrase, phrase )`

Registers a translation for the language and clears the client cache.

| Parameter | Type | Description |
|---|---|---|
| `lang` | `string` | Language code (`'ru'`, `'en'`, …) |
| `keyPhrase` | `string` | Key |
| `phrase` | `string` | Localized string |

---

### `TeraLib.lang.Format( text [, lang] )`

Turns a "text" into a string. Every text of the [Notify](#notify) module is described this way.

| Kind of `text` | Result |
|---|---|
| `'Phrase.Key'` | `GetPhrase` — the translation of the key |
| `'Any text'` | The string as is: `GetPhrase` returns it if there is no such key |
| `{ template, args... }` | `template` (a key or any string) with the arguments substituted |

In the template `{1}`, `{2}`… are positional arguments (the table items after the template), `{name}` are named ones. String arguments are inserted **as is** (a player nickname won't turn into the translation of a matching key), tables are resolved recursively — that's how an argument itself is localized, the rest goes through `tostring`. A placeholder without an argument stays in the text.

```lua
TeraLib.lang.Add( 'en', 'MyAddon.Killed', '{killer} killed {1} with {2}' )
TeraLib.lang.Add( 'ru', 'MyAddon.Killed', '{killer} убил {1} из {2}' )

TeraLib.lang.Format( { 'MyAddon.Killed', 'Bob', { 'MyAddon.AR2' }, killer = 'Alice' } )
-- en: Alice killed Bob with the pulse rifle
```

`lang` is the same as in `GetPhrase`, a player can be passed on the server.

**Returns:** `string`

---

### Built-in languages

| Code | Description |
|---|---|
| `en` | English (fallback) |
| `ru` | Russian |
| `uk` | Ukrainian |

---

### Fields and hooks

| Name | Description |
|---|---|
| `TeraLib.lang.cur` | Current language code (always `'en'` on the server) |
| `TeraLib.lang.cache` | Client phrase cache |
| Phase `lang` | The built-in translations are loaded — `TeraLib.OnReady( 'lang', id, fn )` |
| Hook `TeraLib.vgui.Reload` | Run when `gmod_language` changes, rebuilds the GUI |

---

## Enums

File: `lua/teralib/enums.lua`. Global constants, client only.

| Group | Constants |
|---|---|
| Button styles | `BASIC = 1` (filled), `TRANSPARENT = 2` (outlined) — see `buttonStyle` |
| Fraction animations | `LEFTTORIGHT = 1`, `SIDETOCENTER = 2`, `CENTERTOSIDE = 3`, `DOWNTOTOP = 4` (style 5 "running stripe" has no constant) |
| Window animations | `ZEROTOFULL = 1`, `SHUTTER = 2`, `TVLIKE = 3` |
| Switch types | `BOX = 1`, `SQUARE = 2`, `ROUND = 3` (cover only styles 1–3 of 6) |
| Fill styles | `FILL_SOLID = 1`, `FILL_BLOCKS = 2` — solid fill or Windows XP like blocks (see `fillStyle`) |

---

## DB

A database wrapper with a single API over SQLite and MySQL (through MySQLoo). Table: `TeraLib.db`. Files: `lua/teralib/db.lua`, `lua/teralib/db/` (shared, the MySQLoo driver is server only).

The active driver is chosen on load: on the server MySQL if the `mysqloo` binary module is installed, SQLite otherwise; the client always uses SQLite.

Whatever the active driver is, a built-in SQLite instance is created and connected on both sides on every load (`sv.db` on the server, `cl.db` on the client) and registered as `TeraLib.db.BUILTIN_SQLITE` (`'SQLite'`): `TeraLib.db:Get( 'SQLite' )`. Its connection runs the `TeraLib.db.Connected` hook too.

The drivers are interchangeable: the calling code is written once and works on any of them (the remaining differences are in "Driver differences" below). The MySQLoo driver is the reference behavior.

SQLite specifics:
- queries run right away (`sql.QueryTyped`), but the callbacks are called on the next frame, like on MySQL;
- a transaction (`CreateTransaction`, `QueryMany`) runs the queries one by one inside `BEGIN`/`COMMIT` and does `ROLLBACK` on an error;
- the log category is `DB:SQLite`.

### `TeraLib.db`

| Name | Description |
|---|---|
| `TeraLib.db:New( config )` | Creates a DB instance of the active driver |
| `TeraLib.db:GetDriver()` | The active driver (class) |
| `TeraLib.db:GetType()` | Driver type: `TeraLib.db.types.SQLITE` (`1`) or `TeraLib.db.types.MYSQL` (`2`) |
| `TeraLib.db:Register( name, db )` | Stores an instance under a name |
| `TeraLib.db:Get( name )` | Returns a stored instance |
| `TeraLib.db:GetDefaultDB()` | The DB shared by every TeraLib addon: the instance registered as `TeraLib.db.DEFAULT_DB`, or the built-in SQLite if there is none (see below) |
| `TeraLib.db:RegisterDefaultDB( db )` | Registers the instance as `TeraLib.db.DEFAULT_DB` (see below) |
| `TeraLib.db.dataTypes` | Field type conversion tables of each driver |
| `TeraLib.db.BUILTIN_SQLITE` | Name of the built-in SQLite instance: `'SQLite'` |
| `TeraLib.db.DEFAULT_DB` | Name of the shared DB: `'DefaultDB'` |

### Shared DB — `DefaultDB`

To make every TeraLib addon work with one DB (for example, a MySQL shared by several servers), register it with `TeraLib.db:RegisterDefaultDB` in the `db` phase:

```lua
TeraLib.OnReady( 'db', 'MyServer.DefaultDB', function()

	local db = TeraLib.db:New( { host = '127.0.0.1', user = 'root', pass = '', database = 'gmod', port = 3306 } )
	db:Connect()
	TeraLib.db:RegisterDefaultDB( db )

end )
```

Addons get it with `TeraLib.db:GetDefaultDB()`; if `DefaultDB` isn't registered, the built-in SQLite is returned.

> **Registering `DefaultDB` is up to the developer of the server, and so is moving the data.** TeraLib doesn't connect the database for you and doesn't copy anything: the addons that used the built-in SQLite before start with empty tables in the new database. Move their tables from `sv.db` yourself before switching, if the data is needed.

> The `db` phase is reached while TeraLib itself loads, so `OnReady` calls the function right away — in the load order of the autorun files. Call `GetDefaultDB` and initialize your data not while the file loads but on `InitPostEntity`, when every autorun file, the `DefaultDB` registration included, has run.

`config` for MySQL: `{ host, user, pass, database, port }`. SQLite ignores the config.

### Instance methods

| Method | Description |
|---|---|
| `db:Connect()` | Connect. SQLite calls `OnConnectionSuccess` right away |
| `db:Disconnect()` | Disconnect |
| `db:Query( query [, args] [, callback] )` | Asynchronous query. Returns nothing |
| `db:KAQuery( query [, args] [, callback] )` | Query with retries (MySQL: up to `MAX_RETRIES = 5` retries on lost connections, deadlocks and so on; the reasons are `MYSQL_RETRY_REASONS` in `db/base.lua`, transactions use them too) |
| `db:QuerySync( query [, args] )` | Synchronous query, returns the result. Blocks the server until the DB answers — don't use it. Prints a `WARN` with the file and the line once per call site |
| `db:QueryMany( query, argsList [, callback] )` | Runs `query` for every argument set of `argsList` in one transaction through `CreateTransaction`: an error rolls back every query. `results` in the callback is the list of the results of each query |
| `db:CreateTransaction()` | Creates a transaction: `tr:AddQuery( query [, args] )` adds a query, `tr:Start( [callback] )` runs all the queries on the all-or-nothing basis. In the callback `results` is the list of the results of each query in order. Both drivers roll the transaction back on an error. On MySQL the whole transaction is retried on temporary errors (the same reasons and limit as `KAQuery`) |
| `db:MakeTable( name, fields [, checkExists] )` | Cross-driver `CREATE TABLE` |
| `db:BuildQuery( query, args )` | Substitutes `args` into the `?` placeholders |
| `db:Escape( str [, forceNormal] )` | Escapes a string and wraps it in quotes: backticks by default (an identifier), `'` with `forceNormal` (a value). The same on every driver |

Queries and `Escape` work only after `Connect()` and before `Disconnect()`, otherwise there is a `query without Connect()` Lua error on any driver. On MySQL the queries sent right after `Connect()` wait for the connection in the MySQLoo queue.

Callback: `function( results, err )`, called asynchronously on every driver (not earlier than the next frame).
- Success: `results` is an array of rows (`{}` if there are no rows), `err` = `nil`.
- Columns with a `NULL` value are missing from the row.
- Error: `results` = `{}`, `err` is the error text; the error is logged too.

`QuerySync` returns an array of rows (`{}` if there are no rows) or `nil` on an error.

`BuildQuery`: `nil` → `NULL`, numbers as is, `bool` → `1`/`0`, the rest is escaped. Prints a `WARN` if there are fewer arguments than `?`.

### `MakeTable` fields

```lua
db:MakeTable( 'players', {
	{ name = 'id', type = 'INT', unsigned = true, autoincrement = true, primarykey = true },
	{ name = 'steamid', type = 'VARCHAR', len = 32, unique = true },
	{ name = 'money', type = 'BIGINT', default = 0 },
	{ name = 'note', type = 'TEXT', nullable = true },
}, true )
```

| Key | Description |
|---|---|
| `name` | Field name |
| `type` | Type; converted for the driver through `dataTypes` automatically |
| `len` | Length (MySQL only) |
| `unsigned` | `UNSIGNED` |
| `nullable` | Allow `NULL` (`NOT NULL` by default) |
| `unique` | `UNIQUE` |
| `autoincrement` | `AUTO_INCREMENT` (MySQL only) |
| `primarykey` | `PRIMARY KEY` |
| `default` | `DEFAULT` value (inserted as is) |

### Driver callbacks and hooks

| Name | Description |
|---|---|
| `db:OnConnectionSuccess()` | Overridable successful connection callback |
| `db:OnConnectionFailure( err )` | Overridable connection error callback |
| Hook `TeraLib.db.Connected` | `( db )` — connection established, `db` is the TeraLib DB instance |
| Hook `TeraLib.db.Failed` | `( db, err )` — connection error (SQLite doesn't fail) |

### Driver differences

The drivers take and return the same things. Only the value types decided by `sql.QueryTyped` and MySQLoo themselves remain:

| What | MySQLoo | SQLite |
|---|---|---|
| `BIGINT` | a number (precision is lost after 2⁵³) | a number, a string after 2⁵³ |
| `DECIMAL`, `YEAR` | a string | by the SQLite storage class |

Convert numbers explicitly with `tonumber` if a column can be `BIGINT`/`DECIMAL`.

### Example

```lua
local db = TeraLib.db:New( { host = '127.0.0.1', user = 'root', pass = '', database = 'gmod', port = 3306 } )
TeraLib.db:Register( 'MyAddon', db )

function db:OnConnectionSuccess()
	self:Query( 'SELECT * FROM players WHERE steamid = ?', { '76561198000000000' }, function( results, err )
		if err then return end
		PrintTable( results )
	end )
end

db:Connect()
```

Transaction:

```lua
local tr = db:CreateTransaction()
tr:AddQuery( 'UPDATE players SET money = money - ? WHERE steamid = ?', { 100, from } )
tr:AddQuery( 'UPDATE players SET money = money + ? WHERE steamid = ?', { 100, to } )
tr:Start( function( results, err )
	if err then return end -- None of the queries was applied
end )
```

---

## Net

File: `lua/teralib/server/net.lua` (server only). Table: `TeraLib.net`.

### `TeraLib.net.SendTo( target )`

Sends the started net message (instead of `net.Send`/`net.Broadcast`).

| `target` | Receivers |
|---|---|
| `nil` | Every player |
| `Player` | One player |
| `{ Player, ... }` | A list of players |
| `function( ply )` | The players the function returned `true` for |

```lua
net.Start( 'MyAddon.Report' )
net.WriteString( text )
TeraLib.net.SendTo( function( ply ) return ply:IsAdmin() end )
```

---

## PlayerInit

Files: `lua/teralib/client/player_init.lua`, `lua/teralib/server/player_init.lua`.

After `InitPostEntity` the client sends the `TeraLib.playerInit.FullyInitialized` net message, the server runs the hook once per connection:

| Hook | Arguments | Description |
|---|---|---|
| `TeraLib.PlayerFullyInitialized` | `ply` | The player has fully loaded and can receive net messages |

---

## Notify

Chat messages and on-screen notifications. Table: `TeraLib.notify`. File: `lua/teralib/notify.lua` (shared).

The texts use the [`TeraLib.lang.Format`](#teraliblangformat-text--lang) format: a key, any string or a table with substitution. They are translated **on the client of the receiver**: the server sends the key and the arguments, and every player sees the message in their own language.

On the server every function takes `target` as the first argument — whom to send to, in the [`TeraLib.net.SendTo`](#teralibnetsendto-target) format.

### `TeraLib.Chat( [target,] ... )`

A chat message in the `chat.AddText` style: colors, texts and players in any order.

```lua
-- client
TeraLib.Chat( Color( 255, 80, 80 ), { 'MyAddon.Warn', ply:Nick() }, color_white, ' raw text' )

-- server: only admins
TeraLib.Chat( function( ply ) return ply:IsAdmin() end, Color( 255, 80, 80 ), 'MyAddon.AdminNote' )
```

### `TeraLib.Notify( [target,] text [, data] )`

An on-screen notification.

| `data` key | Type | Description |
|---|---|---|
| `type` | `number` | `TeraLib.notify.TYPE_GENERIC` (default), `TYPE_ERROR`, `TYPE_UNDO`, `TYPE_HINT`, `TYPE_CLEANUP`. Match the stock `NOTIFY_*`, which don't exist on the server |
| `length` | `number` | Time on screen in seconds (`5` by default). For a progress notification — when to remove it |
| `style` | `number` | `TeraLib.notify.STYLE_GMOD` (default) or `STYLE_TERALIB` |
| `sound` | `string` \| `false` | Own sound instead of the sound of the type or the style, `false` — no sound |
| `progress` | `any` | Id of a progress notification: it stays until `TeraLib.notify.Kill` or `length`. Another call with the same id updates the text and the fill in place, without a new animation |
| `fraction` | `number` | Fill of the progress bar `0..1`. Without it — an endless running stripe |
| `color` | `Color` | `STYLE_TERALIB` only: background |
| `icon` | `string` \| `IMaterial` | `STYLE_TERALIB` only: icon on the left |
| `avatar` | `Player` \| `string` | `STYLE_TERALIB` only: avatar of a player or a SteamID64, if there is no `icon` |
| `onClick` | `function` \| `string` | `STYLE_TERALIB` only: called on click (with a visible cursor), then the notification slides out. A string is a global path of a function, for example `'MyAddon.OpenMenu'`: that's how a callback can be passed from the server |
| `clickArgs` | `table` | `STYLE_TERALIB` only: arguments of `onClick` |

```lua
-- server: everyone, 30 seconds before restart
TeraLib.Notify( nil, { 'MyAddon.Restart', 30 }, { type = TeraLib.notify.TYPE_HINT } )

-- client: progress
TeraLib.Notify( 'MyAddon.Loading', { progress = 'MyAddon.Load', fraction = 0.5 } )
TeraLib.notify.Kill( 'MyAddon.Load' )
```

| Style | Look |
|---|---|
| `STYLE_AUTO` | Value of the `notifyStyle` theme key only: the style the addon asked for. A player who chose another style in the appearance settings gets it in every notification |
| `STYLE_GMOD` | The stock GMod notification, the sound depends on the type |
| `STYLE_TERALIB` | The TeraLib notification, see [`TeraLib.vgui.Notify`](#teralibvguinotify-data---teralibvguiremovenotification-title): slides in at the bottom right, an icon or an avatar on the left, a bar at the bottom — the time left, the progress fraction or a running stripe. `type` colors the stripe on the left and the bar at the bottom. Hovering pauses the timer. Sound `teralib/notify.mp3` |

### `TeraLib.notify.Kill( [target,] id )`

Removes the progress notification with the id `id`. Works for both styles.

### `TeraLib.vgui.Notify( data )` / `TeraLib.vgui.RemoveNotification( title )`

The `STYLE_TERALIB` implementation (client only), moved from `client/vgui.lua` of the old versions. `TeraLib.Notify` with `STYLE_TERALIB` calls it itself: `progress` → `title`, `length` → `delay`, a progress without `length` → `noTimer`. It can be called directly with a ready text:

| Key | Type | Description |
|---|---|---|
| `text` | `string` | Text. `{timeleft}` in it is replaced with the seconds left until closing (only in notifications with a timer, it stays as is with `noTimer`) |
| `title` | `any` | Key of the notification. While a notification with this `title` is on screen, another call updates it in place: text, timer, bar and background, without an animation and a sound (the icon and the avatar stay). `RemoveNotification( title )` removes it |
| `delay` | `number` | Time on screen (`5` by default), the bar at the bottom fills in this time |
| `noTimer` | `boolean` | Stays until `RemoveNotification`, a running stripe at the bottom |
| `fraction` | `number` | Fixed bar fill `0..1` |
| `type` | `number` | `TeraLib.notify.TYPE_*`: color of the stripe on the left and of the bar at the bottom from the theme — `notifyError`, `notifyHint`, `notifyUndo`, `notifyCleanup`, a generic one uses `accent` |
| `color` | `Color` | Background, the text color is inverted from it |
| `icon` | `string` \| `IMaterial` | Icon on the left |
| `avatar` | `Player` \| `string` | Avatar of a player or a SteamID64, if there is no `icon` |
| `onClick` | `function` \| `string` | Called on click, then the notification slides out. A string is a global path of a function (`'MyAddon.OpenMenu'`) |
| `clickArgs` | `table` | Arguments of `onClick` |
| `sound` | `string` \| `false` | Own sound instead of `teralib/notify.mp3`, `false` — no sound |

`{timeleft}` works through `TeraLib.Notify` too: `TeraLib.lang.Format` leaves it untouched, so it can be written in translations and sent from the server, for example `{ 'Restart in {timeleft} s' }`. The name `timeleft` is reserved — don't use it as a named argument.

Notifications that come before the `vgui` phase (the theme and the layout are loaded from the DB asynchronously on `InitPostEntity`) are queued and shown as soon as the GUI is ready. `RemoveNotification` removes a notification from the queue too.

While the cursor is over a notification (with the C menu open), its timer is paused: the bar and `{timeleft}` don't move. A click on a notification calls `onClick` and removes the notification.

The layout is chosen by the player in "Appearance" (`appearance.notifyLayout`):

| Mode | Look |
|---|---|
| `TeraLib.notify.LAYOUT_BOTTOM` | Like Steam: a stack at the bottom edge of the screen at 75% of the width, grows up, a notification slides in from below |
| `TeraLib.notify.LAYOUT_SIDE` | At the right edge, the bottom of the stack at 80% of the screen height. The space opens first, then the whole card slides in from the right fading in; leaves in reverse order |
| `TeraLib.notify.LAYOUT_CENTER` | Like `LAYOUT_SIDE`, but the stack is centered vertically, new notifications go above the old ones, the stack re-centers smoothly |

The stack is 22% of the screen wide. The height of each notification fits the wrapped text (not less than the 40 px icon at 1080p), the bar at the bottom is 10 px, neighbouring notifications are split by a 2 px separator of the `surface` color, the container itself is transparent. Only the container animates and lays out, once per frame and in whole pixels, so the stack doesn't jitter and there are no gaps between notifications. It's registered in `TeraLib.vgui.windows` and recreated after a GUI reload.

### Net messages

`TeraLib.notify.Chat`, `TeraLib.notify.Notify`, `TeraLib.notify.Kill` — registered by the module.

---

## Util

Table: `TeraLib.util`. File: `lua/teralib/client/util.lua` (client only).

Sizes are given relative to the base resolution 1920×1080.

| Name | Description |
|---|---|
| `TeraLib.util.ScrW( width )` | Converts a width from 1920 to the current resolution |
| `TeraLib.util.ScrH( height )` | Converts a height from 1080 to the current resolution |
| `TeraLib.util.centerX`, `centerY` | Screen center |
| `TeraLib.util.WrapText( text, maxWidth, font )` | Splits a text into lines by width. Respects `\n`. Word widths are cached per font. Returns an array of lines |
| `TeraLib.util.ClearWrapCache( [font] )` | Clears the word width cache of a font or the whole cache |
| `TeraLib.util.InvertColor( color )` | Returns the inverted color (without alpha) |
| `TeraLib.util.HoverColor( color )` | Hover color of an element of any color: `color` shifted as `buttonHover` of the theme is shifted from `button` (alpha is kept). A default button gets exactly `buttonHover`, colored and selected elements keep their tint. Used by every component whose hover color isn't given explicitly |
| Phase `util` | The module is loaded — `TeraLib.OnReady( 'util', id, fn )` |

On a resolution change (`OnScreenSizeChanged`) the values are recalculated and the `TeraLib.vgui.Reload` hook is run.

---

## Draw

An extension of the stock `draw.*`. File: `lua/teralib/client/draw.lua`.

### `draw.DrawCalculatedMultilineText( lines, font, x, y, color, gap, xAlign )`

Draws an array of already wrapped lines.

| Parameter | Type | Default | Description |
|---|---|---|---|
| `lines` | `table` | — | Array of lines (for example, the result of `TeraLib.util.WrapText`) |
| `font` | `string` | `TeraLib.vgui.DEFAULT_FONT` | Font |
| `x` | `number` | — | X position |
| `y` | `number` | — | Y position of the first line |
| `color` | `Color` | `appearance.text` | Text color |
| `gap` | `number` | `FontHeight * 1.2` | Vertical step between the lines |
| `xAlign` | `number` | `TEXT_ALIGN_LEFT` | Alignment: `TEXT_ALIGN_LEFT`, `TEXT_ALIGN_CENTER`, `TEXT_ALIGN_RIGHT` |

> Wrapping is expensive. In `Paint` calculate `lines` once and recalculate them only when the size changes.

---

### `draw.DrawMultilineText( text, font, x, y, maxWidth, color, gap, xAlign )`

Wraps the text by `maxWidth` with `TeraLib.util.WrapText` and calls `DrawCalculatedMultilineText`. The same parameters plus `text` (the source string) and `maxWidth` (the maximum line width in pixels).

---

## VGUI

### General concept

Every component is created with `vgui.Create( 'TeraLib...' )` or with the `TeraLib.vgui.*( data )` wrapper.
Every component takes one `data` table in its `SetupFromData( data )` method.

> **Recommended:** create elements with the `TeraLib.vgui.*( data )` wrapper. It creates the panel with the `data.parent` parent, calls `SetupFromData` and returns the ready object.

The common layout fields `dockMargin`, `dock`, `dockPadding`, `size` and `pos` are parsed by `TeraLib.vgui.ApplyBaseData( panel, data )`. Every component calls it except `TeraLibWindow` and `TeraLibPropertySheetVertical`, which handle `size`/`pos` in their own way. The function can be used in your own components too:

```lua
function PANEL:SetupFromData( data )
	TeraLib.vgui.ApplyBaseData( self, data )
	-- own fields of the component
end
```

Files: `lua/teralib/client/vgui.lua`, `lua/teralib/client/vgui/`.

Default font: `TeraLib.vgui.DEFAULT_FONT` = `'TeraLibResizableFont'` (the system Arial, the metric-compatible Liberation Sans on Linux; 18px relative to 1080p; `extended` is on for Cyrillic).

`TeraLib.vgui.GetFont( size )` returns the name of the same font of another size, `size` is in pixels at 1080p: `TeraLib.vgui.GetFont( 30 )` for a heading. The font is created on the first call and follows the resolution. Use it instead of creating fonts of your own, so every TeraLib addon looks the same.

The fonts follow the text size the player chose in the appearance settings. `TeraLib.vgui.GetFontSize( size )` returns the pixel size of a font of `size` at 1080p with the resolution and that choice applied: use it for a font you have to create yourself, a monospaced one for example. `TeraLib.vgui.CreateFonts()` creates the fonts again, the theme does it on load and on apply.

`TeraLib.vgui.GetAnimTime( seconds )` returns the duration of an animation with the animation speed of the theme applied. `TeraLib.vgui.CLICK_SOUNDS` is the list of the click sounds the theme chooses from.

---

### Theme — `TeraLib.vgui.appearance`

The theme colors are stored in `TeraLib.vgui.appearance` and loaded from the DB asynchronously before the GUI is created.
The settings are kept in the built-in SQLite instance (`TeraLib.db:Get( 'SQLite' )`, `cl.db` on the client), in the `teralib_themes` table: a row per user theme and the row of the current theme with an empty `name`. The columns are the theme keys: colors as `"r g b a"`, styles as numbers. Columns of new keys are added automatically, `NULL` is replaced with the value of the "Sublime Text 3" theme.

If `DATA` has a `teralib_settings.json` of the previous versions, `ReloadColors` moves the current and the user themes from it into the table (the old key names are renamed) and deletes the file.

| Field | Type | Description |
|---|---|---|
| `background` | `Color` | Background of the window and the pages |
| `surface` | `Color` | Surface: window title, sidebar, tab canvas, ComboBox, ListView rows |
| `surfaceAlt` | `Color` | Alternate surface: the header and the even rows of ListView |
| `text` | `Color` | Text of every component: Label, buttons, ListView, ComboBox, TextEntry, notifications, multiline text. If a component is given its own background (`color`), its text is the inversion of that background |
| `button` | `Color` | Button color |
| `buttonHover` | `Color` | Button color on hover. Its shift from `button` sets the hover of every element, see `TeraLib.util.HoverColor` |
| `accent` | `Color` | Accent: button animation, scroll position |
| `active` | `Color` | Color of the active/selected element |
| `scrollTrack` | `Color` | Scrollbar track |
| `scrollGrip` | `Color` | Scrollbar grip |
| `switchOn` | `Color` | Switch turned on |
| `switchOff` | `Color` | Switch turned off |
| `anim` | `number` | Window animation (`ZEROTOFULL`, `SHUTTER` by default, `TVLIKE`) for windows without an explicit `anim`. Saved together with the colors |
| `notifyError`, `notifyHint`, `notifyUndo`, `notifyCleanup` | `Color` | Colors of the left stripe and the bar of `STYLE_TERALIB` notifications by type. A generic notification uses `accent` |
| `fillStyle` | `number` | Fill style of the bars: `FILL_SOLID` or `FILL_BLOCKS` (default). Saved together with the colors |
| `buttonStyle` | `number` | Button style: `BASIC` (filled, default) or `TRANSPARENT` (outlined). Applies to buttons without an explicit `noBgColor` and `type`. Saved together with the colors |
| `switchStyle` | `number` | Switch style `1..6` (`5` by default). Applies to switches without an explicit `type`. Saved together with the colors |
| `hoverAnim` | `number` | Hover animation `1..5` of buttons animated on hover without an explicit `fractionType` (`1` by default). Saved together with the colors |
| `defaultHover` | `number` | `1` animates on hover the buttons without an explicit `fractionOnHover`, `0` doesn't (default). Saved together with the colors |
| `animSpeed` | `number` | Animation speed in percent (`100` by default): the durations of the window, category and hover animations are divided by it, see `TeraLib.vgui.GetAnimTime`. Saved together with the colors |
| `clickSound` | `number` | Index of the click sound in `TeraLib.vgui.CLICK_SOUNDS`, `0` is none (`1` by default). Saved together with the colors |
| `notifyStyle` | `number` | `TeraLib.notify.STYLE_AUTO` (default) keeps the style the addon asked for, `STYLE_GMOD` or `STYLE_TERALIB` replaces it in every notification. Saved together with the colors |
| `fontSize` | `number` | Size of `DEFAULT_FONT` at 1080p (`18` by default), the other TeraLib fonts scale with it, see `TeraLib.vgui.GetFontSize`. Saved together with the colors |
| `notifyLayout` | `number` | Layout and animation of `STYLE_TERALIB` notifications: `TeraLib.notify.LAYOUT_BOTTOM`, `LAYOUT_SIDE` or `LAYOUT_CENTER` (default). Saved together with the colors |
| `presetData` | `table` | `presets` — user themes `{ [name] = theme }` |
| `basicPresetData` | `table` | Built-in themes (now "Sublime Text 3", which also sets every default value: colors and styles) |

---

### `TeraLib.vgui.SaveColors( colors [, callback] )`

Applies the theme colors right away and saves them together with the user themes into the `teralib_themes` table in one transaction. `colors` is a `{ [theme key] = Color }` table, missing keys keep their current values. `callback( results, err )` is called after saving.

```lua
TeraLib.vgui.SaveColors( { background = Color( 30, 30, 30 ), accent = Color( 0, 150, 255 ) } )
```

---

### `TeraLib.vgui.ReloadColors( [callback] )`

Loads the current theme and the user themes from the `teralib_themes` table asynchronously. Before that it creates the table or adds the missing columns and migrates `teralib_settings.json` if it exists (the file is deleted only after a successful transaction). Values missing from the table (`NULL`) are taken from the "Sublime Text 3" theme. `callback()` is called once the colors are applied.

---

### Global animation variables (updated every frame)

| Field | Range | Description |
|---|---|---|
| `TeraLib.vgui.lastFrameTime` | `number` | Time of the last frame (`FrameTime()`) |
| `TeraLib.vgui.second` | `0..1` | Normalized time within the current second |
| `TeraLib.vgui.sineWave` | `-1..1` | A sine wave with a 1 second period |
| `TeraLib.vgui.pulseWave` | `0..1` | Absolute sine — a "pulse" with a 1 second period |

---

### Settings window

Created when the GUI loads. File: `lua/teralib/client/ui/settings.lua`. Built-in tabs: "About TeraLib" and "Appearance" (the theme color editor; "Apply visual scheme" saves the colors and the styles and reloads the GUI). Themes store not only colors but styles too (`fillStyle`, `buttonStyle`, `notifyLayout`): "Load theme" sets both, old themes without styles keep the current values. To the right of the color picker is a live preview: buttons, switches, a scroll panel and a table drawn with the edited, not yet applied colors, the text color included. The list on the left is split into the "Main colors", "Buttons" (the "Block fill" and "Outlined buttons" switches) and "Notifications" (the layout dropdown and the colors of the notification types) sections: the preview shows a style right away, and it's saved together with the colors by "Apply visual scheme". The button style applies to every button whose developer didn't set `noBgColor` and `type` explicitly. The bar of `STYLE_TERALIB` notifications is always filled. The theme list shows the built-in themes first, then the user ones, without headers. Built-in themes are read-only: they can't be overwritten or removed, and a new theme can't take the name of a built-in one — an error notification is shown instead. Also available from the "Desktop" menu (the context menu, C).

| Name | Description |
|---|---|
| `TeraLib.vgui.settings` | Workspace of the settings window |
| `TeraLib.vgui.settings:AddCategory( name, panel [, icon] )` | Add a tab. `icon` is a material path or an `IMaterial` for the tab button |
| `TeraLib.vgui.settings:OpenPage( index )` | Open a tab by index or name |
| `TeraLib.vgui.ShowSettings( [page] )` | Show the window on the `page` tab — an index or a name (1 by default) |
| `TeraLib.vgui.SettingsWindow()` | Create a new settings window (called automatically) |

Your own tabs are added in the `vgui` phase:

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Settings', function()
	local panel = vgui.Create( 'DPanel' )
	TeraLib.vgui.settings:AddCategory( 'My addon', panel, 'icon16/plugin.png' )
end )
```

---

### VGUI hooks and concommands

| Name | Description |
|---|---|
| Phase `vgui` | The GUI is initialized (after `InitPostEntity` and on every reload) — `TeraLib.OnReady( 'vgui', id, fn )` |
| Hook `TeraLib.vgui.Reload` | Call `hook.Run( 'TeraLib.vgui.Reload' [, callback] )` to reload the GUI: the colors are read again, the windows of `TeraLib.vgui.windows` are removed, the settings window is recreated. The colors are read from the DB asynchronously, so the GUI is recreated a few frames later — pass the code that needs the new GUI as `callback` |
| `TeraLib.vgui.windows` | Every created `TeraLibWindow` (registered automatically) — removed on a GUI reload |
| `teralib_settings` | Concommand: open the settings window |
| `teralib_reload_gui` | Concommand: reload the GUI |

---

## VGUI components

---

### TeraLibLabel

**Base class:** `DLabel`

**Wrapper:** `TeraLib.vgui.Label( data )`

A text label with `SetupFromData` support.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `text` | `string` | Label text |
| `size` | `{x, y}` | Size |
| `pos` | `{x, y}` | Position |
| `font` | `string` | Font |
| `alignment` | `number` | Content alignment (1–9, numpad layout) |
| `dock` | `number` | Dock mode (`FILL`, `TOP`, …) |
| `dockMargin` | `{l, t, r, b}` | Dock margins |
| `dockPadding` | `{l, t, r, b}` | Inner padding |

---

### TeraLibImage

**Base class:** `DImage`

**Wrapper:** `TeraLib.vgui.Image( data )`

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `dock` | `number` | Dock mode |
| `dockMargin` | `{l, t, r, b}` | Margins |
| `dockPadding` | `{l, t, r, b}` | Inner padding |
| `size` | `{x, y}` | Size |
| `pos` | `{x, y}` | Position |
| `image` | `string` | Texture path (`'icon16/world.png'`) |
| `material` | `IMaterial` | A material assigned directly (takes priority over `image`) |

---

### TeraLibColorableButton

**Base class:** `DLabel`

**Wrapper:** `TeraLib.vgui.ColorableButton( data )`

A button with configurable colors, 2 drawing types (filled / outlined) and 5 `fraction` animation styles.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `text` | `string` | Button text |
| `font` | `string` | Font |
| `size` | `{x, y}` | Size |
| `pos` | `{x, y}` | Position |
| `alignment` | `number` | Text alignment (`5` — centered by default) |
| `dock` | `number` | Dock mode |
| `dockMargin` | `{l, t, r, b}` | Margins |
| `dockPadding` | `{l, t, r, b}` | Inner padding |
| `buttonColor` | `Color` | Base background color |
| `hoverColor` | `Color` | Color on hover (`TeraLib.util.HoverColor( buttonColor )` by default). A selected button (`select`) is hovered the same way |
| `fractionColor` | `Color` | Color of the animated overlay |
| `selectColor` | `Color` | Color of the "selected" state |
| `DoClick` | `function(self)` | Click handler (the sound is played automatically) |
| `disable` | `boolean` | Disable the button (darkened, clicks are blocked) |
| `noBgColor` | `boolean` | `true` — outlined, `false` — filled. If omitted, the button takes the style from its `buttonStyle` or the theme |
| `buttonStyle` | `number` | `BASIC` or `TRANSPARENT` instead of the theme style when `noBgColor` is omitted |
| `fractionType` | `number 1..5` | Overlay animation style (see below) |
| `fractionOnHover` | `boolean` | Animate the fraction on hover, with the `hoverAnim` of the theme if `fractionType` is omitted. `defaultHover` of the theme if omitted |
| `type` | `number` | `1` — filled fraction, `>1` — outlined fraction. If omitted, follows the button style |
| `think` | `function(self)` | Custom `Think` |
| `icon` | `string` \| `IMaterial` | Square icon on the left (70% of the button height), the text moves right by the button height |
| `fillStyle` | `number` | `FILL_SOLID` or `FILL_BLOCKS` for `fractionType` 1 and 5, from the theme (`appearance.fillStyle`) by default. Blocks: the fill grows by whole blocks, the running stripe becomes a "marquee" of blocks, outlined buttons get a dashed border on the same grid |

#### `fractionType` animation styles

| # | Description |
|---|---|
| 1 | Left to right |
| 2 | From the edges to the center |
| 3 | From the center to the edges |
| 4 | Bottom to top |
| 5 | Running stripe |

#### `SetEnabled( enable: boolean )`

Enables or disables the button. Disabling blocks clicks and darkens the colors; enabling restores the original color and click handler.

#### `SetIcon( icon )`

Sets the icon: a material path (`'icon16/cog.png'`) or an `IMaterial`. `nil` removes the icon and the text shift.

---

### TeraLibSwitch

**Base class:** `TeraLibColorableButton`

**Wrapper:** `TeraLib.vgui.Switch( data )`

A switch with an animated knob and 6 visual styles.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `type` | `number 1..6` | Visual style (see below), the switch style of the theme if omitted |
| `switchStyle` | `number 1..6` | Style instead of the theme style when `type` is omitted |
| `height` | `number` | Switch height; the width is calculated automatically |
| `active` | `boolean` | Initial state |
| `activeColor` | `Color` | Color in the active state |
| `inactiveColor` | `Color` | Color in the inactive state |
| `buttonColor` | `Color` | Knob color; in types 4 and 6 the outline color, their knob takes the state color |
| `color` | `Color` | Fill inside the outline of types 4 and 6, transparent if omitted |
| `noBgColor` | `boolean` | Use `buttonHover`/`surface` instead of `switchOn`/`switchOff` |
| `OnToggle` | `function(self, active)` | Called on toggle |

The other keys are passed to `SetupFromData` of ColorableButton, except `size` (calculated from `height`) and `DoClick` (a click toggles the state).

#### `type` styles

| # | Description |
|---|---|
| 1 | Square without a knob |
| 2 | Rounded rectangle without a knob |
| 3 | Square with a square knob |
| 4 | Square outline with a square knob of the state color |
| 5 | Rounded with a round knob |
| 6 | Rounded outline with a round knob of the state color |

---

### TeraLibScrollPanel

**Base class:** `DScrollPanel`

**Wrapper:** `TeraLib.vgui.ScrollPanel( data )`

A scroll panel with a custom-drawn scrollbar.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `dock` | `number` | Dock mode |
| `dockMargin` | `{l, t, r, b}` | Margins (the right one is reserved for the scrollbar automatically) |
| `dockPadding` | `{l, t, r, b}` | Inner padding |
| `size` | `{x, y}` | Size |
| `pos` | `{x, y}` | Position |
| `lineBkgColor` | `Color` | Scrollbar track background |
| `buttonColor` | `Color` | Color of the up/down buttons |
| `buttonHoverColor` | `Color` | Color of the buttons on hover (`TeraLib.util.HoverColor( buttonColor )` by default). The grip is hovered too |
| `gripColor` | `Color` | Scrollbar grip color |
| `fractionColor` | `Color` | Color of the position indicator (`showPos`) |
| `showPos` | `boolean` | Draw a fill on the track showing the scroll position |

#### `TeraLib.vgui.StyleScrollbar( scrollbar [, colors] )`

Applies the TeraLib look to a vertical scrollbar (`DVScrollBar`). Used by ScrollPanel and ListView, fits the scrollbars of stock panels too. `colors` is an optional `{ track, button, buttonHover, grip }` table, missing keys are taken from the theme, `buttonHover` without it is calculated with `TeraLib.util.HoverColor`.

```lua
TeraLib.vgui.StyleScrollbar( myScrollPanel:GetVBar() )
```

---

### TeraLibComboBox

**Base class:** `DComboBox`

**Wrapper:** `TeraLib.vgui.ComboBox( data )`

A dropdown with a custom-drawn background.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `sort` | `boolean` | Sort the items |
| `color` | `Color` | Background color, the text is its inversion then (the `text` of the theme by default) |
| `font` | `string` | Font |
| `size` | `{x, y}` | Size |
| `pos` | `{x, y}` | Position |
| `dock` | `number` | Dock mode |
| `dockMargin` | `{l, t, r, b}` | Margins |
| `dockPadding` | `{l, t, r, b}` | Inner padding |
| `options` | `table` | `{name = '...', data = ...}` array to fill it with |
| `OnSelect` | `function(self, index, value, data)` | Called when an item is chosen |

#### `AddChoices( choices: table )`

Adds several options from a `{name, data}` array.

---

### TeraLibTextEntry

**Base class:** `DTextEntry`

**Wrapper:** `TeraLib.vgui.TextEntry( data )`

A text input with a placeholder and a change callback.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `text` | `string` | Initial value |
| `placeholder` | `string` | Hint text |
| `font` | `string` | Font |
| `size` | `{x, y}` | Size |
| `pos` | `{x, y}` | Position |
| `dock` | `number` | Dock mode |
| `dockMargin` | `{l, t, r, b}` | Margins |
| `dockPadding` | `{l, t, r, b}` | Inner padding |
| `color` | `Color` | Background (`surface` of the theme by default). The text, the cursor and the placeholder use the `text` of the theme, the inversion of an own background. The selection is `active` |
| `OnUpdate` | `function(self, value)` | Called when the text changes (on every character) |

---

### TeraLibSlider

**Base class:** `DSlider`

**Wrapper:** `TeraLib.vgui.Slider( data )`

A horizontal slider in the theme colors with two modes:

- **Exact** — the handle snaps only to the positions, each position is a value from the `values` translation table. For the values `0, 1, 3` the slider has three positions, the third one is `3`. `integer = true` builds the table from every integer from `min` to `max`. A notch is drawn on each position (if the positions aren't too dense).
- **Smooth** — any value from `min` to `max`, rounded to `decimals` places, like the stock sliders.

```lua
-- Exact: only the allowed skins
TeraLib.vgui.Slider( { parent = panel, dock = TOP, values = { 0, 1, 3 }, value = 1, OnChange = function( self, value ) end } )

-- Smooth: volume with two decimals
TeraLib.vgui.Slider( { parent = panel, dock = TOP, min = 0, max = 1, decimals = 2, value = 0.5, OnChange = function( self, value ) end } )
```

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `size`, `pos`, `dock`, `dockMargin`, `dockPadding` | | Common `ApplyBaseData` fields |
| `values` | `table` | Exact mode: ascending values of the positions (the translation table) |
| `integer` | `boolean` | Exact mode over every integer from `min` to `max` |
| `min` | `number` | Smallest value (`0` by default) |
| `max` | `number` | Largest value (`1` by default) |
| `decimals` | `number` | Smooth mode: decimal places, the value isn't rounded without it |
| `value` | `number` | Initial value, doesn't call `OnChange` |
| `trackColor` | `Color` | Track (`scrollTrack` of the theme by default) |
| `notchColor` | `Color` | Notches of the exact mode (`scrollGrip` of the theme by default) |
| `handleColor` | `Color` | Handle (`button` of the theme by default), `TeraLib.util.HoverColor` of it on hover and while dragging |
| `OnChange` | `function(self, value)` | The user changed the value |

#### Methods

| Method | Description |
|---|---|
| `SetValues( values )` | Switch to the exact mode over the `values` table. With a single value the slider is disabled |
| `SetRange( min, max [, decimals] )` | Switch to the smooth mode |
| `SetValue( value )` | Set the value without `OnChange`. In the exact mode a value missing from the table puts the handle on the first position |
| `GetValue()` | Current value |

---

### TeraLibCategory

**Base class:** `DPanel`

**Wrapper:** `TeraLib.vgui.Category( data )`

A collapsible category: a header button with an arrow and the contents that slide out under it. The contents take the height of their children — dock them to `TOP`. Inside a `ScrollPanel` the scroll is updated together with the slide.

```lua
local category = TeraLib.vgui.Category( { parent = scroll, dock = TOP, text = 'Section', expanded = false } )
TeraLib.vgui.Label( { parent = category:GetContents(), dock = TOP, size = { x = 0, y = rowHeight }, text = 'Item' } )
```

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `size`, `pos`, `dock`, `dockMargin`, `dockPadding` | | Common `ApplyBaseData` fields |
| `text` | `string` | Header text |
| `headerHeight` | `number` | Header height (already scaled), 24 px at 1080p by default |
| `expanded` | `boolean` | Initial state, expanded by default |
| `animTime` | `number` | Slide time in seconds at the normal animation speed (`0.2` by default) |
| `icon` | `string` \| `IMaterial` | Header icon, like `icon` of `TeraLibColorableButton` |
| `buttonColor` | `Color` | Header color (`button` of the theme by default) |
| `contentsColor` | `Color` | Background of the contents (`surface` of the theme by default) |
| `contentsPadding` | `number` | Padding of the contents on every side, already scaled (4 at 1080p by default) |
| `OnToggle` | `function(self, expanded)` | The user expanded or collapsed it |

#### Methods

| Method | Description |
|---|---|
| `GetContents()` | Panel for the contents |
| `AddItem( panel )` | Move a panel into the contents and dock it to `TOP` |
| `SetExpanded( expanded [, instant] )` | Expand or collapse, `instant` — without the slide. Doesn't call `OnToggle` |
| `IsExpanded()` | Current state |
| `Toggle()` | Switch the state like a header click, calls `OnToggle` |

---

### TeraLibListView

**Base class:** `DListView`

**Wrapper:** `TeraLib.vgui.ListView( data )`

A table with a custom-drawn header, rows, selection and scrollbar.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `size` | `{x, y}` | Size |
| `pos` | `{x, y}` | Position |
| `dock` | `number` | Dock mode |
| `dockMargin` | `{l, t, r, b}` | Margins |
| `dockPadding` | `{l, t, r, b}` | Inner padding |
| `font` | `string` | Font of the cells and the headers |
| `color` | `Color` | Panel background, the text is its inversion then (the `text` of the theme by default) |
| `textColor` | `Color` | Text color of the header and the cells, overrides the inversion of `color` |
| `headerColor` | `Color` | Header background (`surfaceAlt` by default) |
| `headerHoverColor` | `Color` | Header background on hover (`TeraLib.util.HoverColor` of its color by default) |
| `lineColor` | `Color` | Color of the odd rows (`surface` by default) |
| `altLineColor` | `Color` | Color of the even rows (`surfaceAlt` by default) |
| `hoverColor` | `Color` | Row color on hover (`TeraLib.util.HoverColor` of the row color by default, so selected rows are hovered too) |
| `selectionColor` | `Color` | Color of the selected row |
| `headerHeight` | `number` | Header height (in screen pixels) |
| `lineHeight` | `number` | Row height (in screen pixels) |
| `multiSelect` | `boolean` | Allow multiple selection |
| `sortable` | `boolean` | Allow sorting by column |
| `columns` | `table` | Array of columns: `string` or `{name, width}` |
| `lines` | `table` | Array of rows: each row is an array of values |
| `OnRowSelected` | `function(self, lineId, line)` | Called when a row is selected |
| `OnRowRightClick` | `function(self, lineId, line)` | Called on a right click on a row |

#### Additional methods

| Method | Description |
|---|---|
| `AddColumn( name [, position] )` | Add a column with automatic styling |
| `AddColumns( columns )` | Add several columns |
| `AddLine( ... )` | Add a row with automatic styling |
| `AddLines( lines )` | Add several rows |

---

### TeraLibPropertySheetVertical

**Base class:** `DPanel`

**Wrapper:** `TeraLib.vgui.PropertySheetVertical( data )`

A vertical tab panel: a side list of tab buttons + the content canvas.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `parent` | `Panel` | Parent panel (used for the automatic size) |
| `size` | `{x, y}` | Explicit content size |
| `list` | `number` | Explicit width of the side list (highest priority) |
| `percent` | `number` | Width of the side list as a fraction of the total width (used if `list` is omitted) |
| `listPos` | `number` | Side of the list (`LEFT` or `RIGHT`) |
| `buttonSize` | `number` | Height of the list buttons |
| `color` | `Color` | Background of the main panel |
| `listColor` | `Color` | Background of the list panel |
| `canvasColor` | `Color` | Background of the title strip of the canvas (`surface` of the theme by default) |
| `contentColor` | `Color` | Background under the title, where the tabs are (`background` of the theme by default). Tabs don't need to draw their own background |
| `selectColor` | `Color` | Color of the active button |

Without `list` and `percent` the list width fits the longest tab button: the text, the icon and the paddings, but not less than 120 px at 1080p. If the buttons don't fit by height, the scrollbar width is added. Recalculated on every `SetSheets` and `AddSheets`, so the tabs of other addons aren't cut either.

#### `SetSheets( buttons )`

Replaces every tab with new ones.

```lua
sheet:SetSheets( {
	{ text = 'Tab 1', tab = panel1, icon = 'icon16/cog.png' },
	{ text = 'Tab 2', tab = panel2 },
	defaultTab = 1
} )
```

`buttons.defaultTab` is the index or the text of the tab opened by default.

An array item: `text`, `tab`, the optional `icon` — the icon of the tab button (like `icon` of `TeraLibColorableButton`) and `DoClick` — an own click handler instead of the default tab switch.

#### `AddSheets( buttons )`

Adds tabs to the existing ones (without removing the current ones). The item format is the same as in `SetSheets`, the numbers continue the current numbering.

#### `OpenPage( index )`

Opens a tab by a numeric index or a text key. The tab names are shared by every addon: adding a tab with a taken name prints a warning in the console, the name opens the new tab, and the old one stays reachable by index only.

#### `SetTitle( text )`

Sets the title text in the canvas.

---

### TeraLibWindow

**Base class:** `EditablePanel`

**Wrapper:** `TeraLib.vgui.Window( data )` — returns the **workspace**, not the window itself

A top-level window with a title, a close button, optional dragging and an open/close animation.

> **Important:** the wrapper returns the `workspace` — the working area of the window. `:Hide()`, `:Show()`, `:Remove()` on the `workspace` control the main window.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `size` | `{x, y}` | Window size |
| `pos` | `{x, y}` | Position |
| `center` | `boolean` | Center on the screen |
| `color` | `Color` | Background color |
| `text` | `string` | Title |
| `font` | `string` | Title font |
| `noUpperFrame` | `boolean` | Don't create the title bar |
| `upperFrameColor` | `Color` | Title bar color |
| `upperFrameHeight` | `number` | Title bar height |
| `isDraggable` | `boolean` | Allow dragging by the title |
| `noPopup` | `boolean` | Don't call `MakePopup()` |
| `anim` | `number 1..3` | Open/close animation (see below), the `anim` of the theme by default |
| `animTime` | `number` | Animation duration in seconds at the normal animation speed (`0.6` by default) |
| `dontHide` | `boolean` | Show the window right after creation (without an animation) |

#### `anim` animations

| # | Name | Description |
|---|---|---|
| 1 | `ZEROTOFULL` | Uniform scaling from the center |
| 2 | `SHUTTER` | The width first, then the height (like turning a TV off) |
| 3 | `TVLIKE` | Opens like `ZEROTOFULL`, closes like `SHUTTER` |

#### Methods

| Method | Description |
|---|---|
| `GetWorkspace()` | Returns the working area (where the content goes) |
| `GetOpenness()` | Returns `opennessX, opennessY` ∈ `[0..1]` |
| `SetOpenness( x, y )` | Force the animation progress without a transition |
| `WindowShow()` | Start the open animation |
| `WindowHide()` | Start the close animation |
| `HideNow()` | Hide instantly without an animation |
| `ShowNow()` | Show instantly without an animation |

---

### TeraLibPoweredBy

**Base class:** `DPanel`

**Wrapper:** `TeraLib.vgui.PoweredBy( data )`

A branding panel with the logo, the "Powered by TeraLib" caption and a link button to the Workshop.

#### `SetupFromData( data )`

| Key | Type | Description |
|---|---|---|
| `dock` | `number` | Dock mode (`BOTTOM` by default) |
| `dockMargin`, `dockPadding`, `size`, `pos` | | Common `ApplyBaseData` fields |
| `background` | `Color` | Background color |
| `font` | `string` | Font of the caption and the button |

---

# Русская версия

Модули: [Core](#core-1) · [Logger](#logger-1) · [Lang](#lang-1) · [Enums](#enums-1) · [DB](#db-1) · [Net](#net-1) · [Notify](#notify-1) · [PlayerInit](#playerinit-1) · [Util](#util-1) · [Draw](#draw-1) · [VGUI](#vgui-1)

Практические гайды по модулям перечислены в [README.md](README.md#документация).

---

## Core

Загрузчик: `lua/autorun/!!!___teralib_init.lua`. Файлы `lua/autorun/` всех аддонов загружаются по алфавиту имени файла; префикс `!!!___` (`!` идёт в ASCII раньше цифр, букв и `_`) ставит TeraLib первой, чтобы её API и локализация были доступны остальным аддонам уже при их загрузке. Не переименовывайте файл без префикса.

Порядок загрузки модулей: shared (`logger`, `lang`, `enums`, `rand`, `ghosts`, `db`, `notify`) → server (`net`, `player_init`) → client.

### Локальные дополнения

- `TeraLib.rand.FromString( seed )` и `FromKey( seed, key )` возвращают воспроизводимые генераторы. Передавайте генератор первым аргументом в `Int`, `Float01`, `FloatRange`, `Bool`, `Choice` или `Color`. Фаза готовности — `rand`.
- `TeraLib.ghosts.Set( name, data )` создаёт или обновляет призрак. Укажите `model` и по необходимости `pos`, `ang`, `skin`, `color`, `material`, `bodygroups`, `poseparams` и `bonemanip`. Для удаления служат `Remove( name )` и `Clear()`. Фаза готовности — `ghosts`.
- `TeraLib.me` хранит локального игрока после `InitPostEntity`. На клиенте `TeraLib.util.FormatTime( seconds, maxUnits )` по умолчанию выводит до двух единиц времени.
- `TeraLib.lang.GetPluralForm( count, lang )` выбирает форму слова. Правила добавляются через `AddPluralRule( lang, rule )`. При замене перевода в журнал попадают ключ и имя файла.
- Окно поддерживает `noClose`, вертикальные вкладки — `buttonMargin` и отдельный `font` для каждой кнопки.

| Имя | Описание |
|---|---|
| `TeraLib` | Глобальная таблица библиотеки |
| `TeraLib.WORKSHOP_ID` | ID аддона в Steam Workshop |
| `TeraLib.PrintLoad( str )` | Печать строки в рамке лога загрузки |
| `TeraLib.Depends( phases, id, fn, oneShot )` | Вызвать функцию после готовности всех зависимостей |
| `TeraLib.OnReady( phase, id, fn )` | Подписка на фазу готовности (см. ниже) |
| `TeraLib.IsReady( phase )` | Достигнута ли фаза |
| `TeraLib.SetReady( phase )` | Отметить готовность именованной фазы и вызвать подписчиков |

### Зависимости аддонов

Передайте имя фазы или массив имён и строковый идентификатор подписки. Если все фазы уже готовы, `fn` вызывается сразу. Иначе первый вызов произойдёт при готовности последней зависимости. Повтор одного сигнала не заменяет недостающую зависимость.

По умолчанию каждый последующий сигнал любой из этих фаз снова вызывает `fn`. Передайте `true` четвёртым аргументом для одного вызова за подписку. Все её хуки снимаются до вызова функции, даже если она сама вызывает `SetReady`.

```lua
TeraLib.Depends( { 'db', 'lang', 'MyAddon.Database' }, 'MyShop.Init', function()
	MyShop.Init()
end, true )

TeraLib.Depends( 'vgui', 'MyShop.Menu', function()
	MyShop.BuildMenu()
end )
```

Для строки идентификатор действует в пределах фазы. Для массива используйте уникальный идентификатор группы. Повторная регистрация группы с тем же идентификатором заменяет весь список зависимостей. `OnReady( phase, id, fn )` сохранён для совместимости и вызывает `Depends( phase, id, fn )`.

### Фазы готовности

TeraLib грузится раньше других аддонов, поэтому её Ready-хуки, вызываемые при загрузке, срабатывают до того, как чужой код успеет сделать `hook.Add`, — обычная подписка их просто пропустит. `TeraLib.OnReady` решает это: если фаза уже достигнута, `fn` вызывается сразу, и в любом случае функция остаётся подписанной на хук фазы (фаза `vgui` повторяется при каждой перезагрузке GUI).

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Menu', function()
	TeraLib.vgui.settings:AddCategory( 'My addon', vgui.Create( 'DPanel' ) )
end )
```

| Фаза | Хук | Сторона | Когда достигается |
|---|---|---|---|
| `lang` | `TeraLib.lang.Ready` | shared | Загружены встроенные переводы |
| `db` | `TeraLib.db.Ready` | shared | Загружен модуль БД, встроенный SQLite зарегистрирован |
| `util` | `TeraLib.util.Ready` | client | Загружен `TeraLib.util` |
| `loaded` | `TeraLib.Loaded` | shared | Загружены все модули |
| `vgui` | `TeraLib.vgui.Ready` | client | GUI создан (`InitPostEntity`) и после каждой перезагрузки GUI |

Хуки сохранены для совместимости, но подписываться на них напрямую не рекомендуется.

#### Собственные фазы аддонов

После загрузки TeraLib любой аддон может объявить свою фазу. Выберите уникальное имя с учётом регистра, например `MyAddon.Database`. Имена из таблицы выше, а также `rand` и `ghosts`, заняты библиотекой. У клиента и сервера независимые состояния готовности.

```lua
-- Подписчик может загрузиться раньше или позже источника
TeraLib.OnReady( 'MyAddon.Database', 'MyShop.Load', function()
	MyShop.Load()
end )

-- Источник сообщает о завершении инициализации
TeraLib.SetReady( 'MyAddon.Database' )
```

Каждый вызов `SetReady` повторно вызывает подписчиков. Повторная подписка с тем же идентификатором заменяет обработчик этой фазы. Возвращайте nil, чтобы не прервать вызов остальных хуков. До первого сигнала `IsReady` возвращает false.

> Известные нюансы: при autorefresh файла с вызовом `OnReady` уже пройденная фаза вызовет `fn` повторно (например, вкладки настроек продублируются до `teralib_reload_gui`); autorefresh `!!!___teralib_init.lua` сбрасывает все флаги вместе с таблицей `TeraLib`.

---

## Logger

Уровневый цветной вывод в консоль. Таблица: `TeraLib.logger`. Файл: `lua/teralib/logger.lua` (shared).

Рекомендации по выбору уровня — в [LOGGER_GUIDE.md](LOGGER_GUIDE.md).

| Метод | Описание |
|---|---|
| `TeraLib.logger:Debug( category, message, ... )` | Уровень `DEBUG` |
| `TeraLib.logger:Info( category, message, ... )` | Уровень `INFO` |
| `TeraLib.logger:Warn( category, message, ... )` | Уровень `WARN` |
| `TeraLib.logger:Error( category, message, ... )` | Уровень `ERROR`, выводит stack trace |
| `TeraLib.logger:Fatal( category, message, ... )` | Уровень `FATAL`, выводит stack trace |
| `TeraLib.logger:Log( level, category, message, ... )` | Вывод с произвольным уровнем |
| `TeraLib.logger:SetMinLevel( level )` | Минимальный выводимый уровень (по умолчанию `INFO`) |
| `TeraLib.logger.minLevel` | Текущий минимальный уровень (поле, меняйте через `SetMinLevel`) |

`message` — строка формата `string.format`, `...` — её аргументы. Форматирование выполняется только если уровень проходит фильтр, но сами аргументы вычисляются всегда.

Уровни: `TeraLib.logger.levels` — `DEBUG = 1`, `INFO = 2`, `WARN = 3`, `ERROR = 4`, `FATAL = 5`.

Формат строки:
```
[TeraLib] 12:34:56: DB:MySQL [ERROR]: Connection failed: ...
```

---

## Lang

Подсистема локализации. Таблица: `TeraLib.lang`. Файл: `lua/teralib/lang.lua` (shared).

В отличие от стандартного `language.*`, модуль доступен и на сервере — например, для формирования уведомлений на серверной стороне. Клиентский язык синхронизируется с конваром `gmod_language`.

### `TeraLib.lang.GetPhrase( phrase [, lang] )`

Возвращает локализованную строку для ключа `phrase`.

Порядок поиска:
1. Клиентский кэш `TeraLib.lang.cache` (только клиент и только для текущего языка)
2. `TeraLib.lang[lang]` — переданный или текущий язык (`TeraLib.lang.cur`)
3. `TeraLib.lang.en` — английский фолбэк
4. Стандартная `language.GetPhrase` (только клиент)
5. Сам ключ `phrase`

| Параметр | Тип | Описание |
|---|---|---|
| `phrase` | `string` | Ключ фразы. Не-строка возвращается как есть |
| `lang` | `string` \| `Player` | Опциональный код языка (`'ru'`, `'en'`, …). По умолчанию — текущий. На сервере можно передать игрока — язык возьмётся из его `gmod_language`. Сервер узнаёт язык игрока при подключении: если сменить язык на ходу, до перезахода на сервере останется старый |

**Возвращает:** `string`

---

### `TeraLib.lang.Add( lang, keyPhrase, phrase )`

Регистрирует перевод для указанного языка и сбрасывает клиентский кэш.

| Параметр | Тип | Описание |
|---|---|---|
| `lang` | `string` | Код языка (`'ru'`, `'en'`, …) |
| `keyPhrase` | `string` | Ключ |
| `phrase` | `string` | Локализованная строка |

---

### `TeraLib.lang.Format( text [, lang] )`

Превращает «текст» в строку. Так описываются все тексты модуля [Notify](#notify-1).

| Вид `text` | Результат |
|---|---|
| `'Phrase.Key'` | `GetPhrase` — перевод ключа |
| `'Произвольный текст'` | Строка как есть: `GetPhrase` возвращает её, если такого ключа нет |
| `{ template, args... }` | `template` (ключ или произвольная строка) с подстановкой аргументов |

В шаблоне `{1}`, `{2}`… — позиционные аргументы (элементы таблицы после шаблона), `{name}` — именованные. Строковые аргументы вставляются **как есть** (ник игрока не превратится в перевод совпавшего ключа), таблицы разбираются рекурсивно — так локализуется сам аргумент, остальное проходит через `tostring`. Плейсхолдер без аргумента остаётся в тексте.

```lua
TeraLib.lang.Add( 'en', 'MyAddon.Killed', '{killer} killed {1} with {2}' )
TeraLib.lang.Add( 'ru', 'MyAddon.Killed', '{killer} убил {1} из {2}' )

TeraLib.lang.Format( { 'MyAddon.Killed', 'Bob', { 'MyAddon.AR2' }, killer = 'Alice' } )
-- ru: Alice убил Bob из импульсной винтовки
```

`lang` — как у `GetPhrase`, на сервере можно передать игрока.

**Возвращает:** `string`

---

### Встроенные языки

| Код | Описание |
|---|---|
| `en` | Английский (фолбэк) |
| `ru` | Русский |
| `uk` | Украинский |

---

### Поля и хуки

| Имя | Описание |
|---|---|
| `TeraLib.lang.cur` | Текущий код языка (на сервере всегда `'en'`) |
| `TeraLib.lang.cache` | Клиентский кэш фраз |
| Фаза `lang` | Встроенные переводы загружены — `TeraLib.OnReady( 'lang', id, fn )` |
| Хук `TeraLib.vgui.Reload` | Вызывается при смене `gmod_language`, перестраивает GUI |

---

## Enums

Файл: `lua/teralib/enums.lua`. Глобальные константы, только клиент.

| Группа | Константы |
|---|---|
| Стили кнопок | `BASIC = 1` (заливка), `TRANSPARENT = 2` (контур) — см. `buttonStyle` |
| Анимации fraction | `LEFTTORIGHT = 1`, `SIDETOCENTER = 2`, `CENTERTOSIDE = 3`, `DOWNTOTOP = 4` (для стиля 5 «бегущая полоска» константы нет) |
| Анимации окна | `ZEROTOFULL = 1`, `SHUTTER = 2`, `TVLIKE = 3` |
| Типы тумблеров | `BOX = 1`, `SQUARE = 2`, `ROUND = 3` (покрывают только стили 1–3 из 6) |
| Стили заполнения | `FILL_SOLID = 1`, `FILL_BLOCKS = 2` — сплошная заливка или блоки, как в Windows XP (см. `fillStyle`) |

---

## DB

Обёртка над БД с единым API для SQLite и MySQL (через MySQLoo). Таблица: `TeraLib.db`. Файлы: `lua/teralib/db.lua`, `lua/teralib/db/` (shared, драйвер MySQLoo — только сервер).

Активный драйвер выбирается при загрузке: на сервере, если установлен бинарный модуль `mysqloo` — MySQL, иначе SQLite; на клиенте всегда SQLite.

Независимо от активного драйвера при каждой загрузке на обеих сторонах создаётся и подключается встроенный экземпляр SQLite (`sv.db` на сервере, `cl.db` на клиенте) и регистрируется под именем `TeraLib.db.BUILTIN_SQLITE` (`'SQLite'`): `TeraLib.db:Get( 'SQLite' )`. Его подключение тоже вызывает хук `TeraLib.db.Connected`.

Драйверы взаимозаменяемы: вызывающий код пишется один раз и работает на любом из них (оставшиеся различия — в разделе «Различия драйверов» ниже). Эталон поведения — драйвер MySQLoo.

Особенности SQLite:
- запросы выполняются сразу (`sql.QueryTyped`), но колбэки вызываются на следующем кадре, как на MySQL;
- транзакция (`CreateTransaction`, `QueryMany`) выполняет запросы по одному внутри `BEGIN`/`COMMIT`, при ошибке делает `ROLLBACK`;
- категория логов — `DB:SQLite`.

### `TeraLib.db`

| Имя | Описание |
|---|---|
| `TeraLib.db:New( config )` | Создаёт экземпляр БД активного драйвера |
| `TeraLib.db:GetDriver()` | Активный драйвер (класс) |
| `TeraLib.db:GetType()` | Тип драйвера: `TeraLib.db.types.SQLITE` (`1`) или `TeraLib.db.types.MYSQL` (`2`) |
| `TeraLib.db:Register( name, db )` | Сохраняет экземпляр под именем |
| `TeraLib.db:Get( name )` | Возвращает сохранённый экземпляр |
| `TeraLib.db:GetDefaultDB()` | Общая БД для всех аддонов TeraLib: экземпляр, зарегистрированный под `TeraLib.db.DEFAULT_DB`, или встроенный SQLite, если такого нет (см. ниже) |
| `TeraLib.db:RegisterDefaultDB( db )` | Регистрирует экземпляр под `TeraLib.db.DEFAULT_DB` (см. ниже) |
| `TeraLib.db.dataTypes` | Таблицы преобразования типов полей для каждого драйвера |
| `TeraLib.db.BUILTIN_SQLITE` | Имя встроенного экземпляра SQLite: `'SQLite'` |
| `TeraLib.db.DEFAULT_DB` | Имя общей БД: `'DefaultDB'` |

### Общая БД — `DefaultDB`

Чтобы все аддоны TeraLib работали с одной БД (например, общий MySQL на несколько серверов), зарегистрируйте её через `TeraLib.db:RegisterDefaultDB` в фазе `db`:

```lua
TeraLib.OnReady( 'db', 'MyServer.DefaultDB', function()

	local db = TeraLib.db:New( { host = '127.0.0.1', user = 'root', pass = '', database = 'gmod', port = 3306 } )
	db:Connect()
	TeraLib.db:RegisterDefaultDB( db )

end )
```

Аддоны получают её через `TeraLib.db:GetDefaultDB()`; если `DefaultDB` не зарегистрирована, возвращается встроенный SQLite.

> **Регистрация `DefaultDB` лежит на разработчике сервера, как и перенос данных.** TeraLib не подключает БД за вас и ничего не копирует: аддоны, которые раньше работали со встроенным SQLite, начнут с пустыми таблицами в новой БД. Если данные нужны, перенесите их таблицы из `sv.db` сами до переключения.

> Фаза `db` достигается ещё при загрузке TeraLib, поэтому `OnReady` вызывает функцию сразу — в порядке загрузки autorun-файлов. Вызывайте `GetDefaultDB` и инициализируйте свои данные не при загрузке файла, а на `InitPostEntity`, когда все autorun-файлы, включая регистрацию `DefaultDB`, уже выполнены.

`config` для MySQL: `{ host, user, pass, database, port }`. SQLite конфиг игнорирует.

### Методы экземпляра

| Метод | Описание |
|---|---|
| `db:Connect()` | Подключиться. Для SQLite сразу вызывает `OnConnectionSuccess` |
| `db:Disconnect()` | Отключиться |
| `db:Query( query [, args] [, callback] )` | Асинхронный запрос. Ничего не возвращает |
| `db:KAQuery( query [, args] [, callback] )` | Запрос с повторами (MySQL: до `MAX_RETRIES = 5` повторов при обрывах соединения, дедлоках и т.п.; список причин — `MYSQL_RETRY_REASONS` в `db/base.lua`, их же использует транзакция) |
| `db:QuerySync( query [, args] )` | Синхронный запрос, возвращает результат. Блокирует сервер до ответа БД — не использовать. Один раз на каждое место вызова пишет `WARN` с файлом и строкой |
| `db:QueryMany( query, argsList [, callback] )` | Выполняет `query` для каждого набора аргументов из `argsList` в одной транзакции через `CreateTransaction`: при ошибке откатываются все запросы. `results` в колбэке — список результатов каждого запроса |
| `db:CreateTransaction()` | Создаёт транзакцию: `tr:AddQuery( query [, args] )` добавляет запрос, `tr:Start( [callback] )` выполняет все запросы по принципу «всё или ничего». В колбэке `results` — список результатов каждого запроса по порядку. При ошибке оба драйвера откатывают транзакцию. На MySQL при временных ошибках (те же причины и лимит, что у `KAQuery`) транзакция повторяется целиком |
| `db:MakeTable( name, fields [, checkExists] )` | Кроссплатформенный `CREATE TABLE` |
| `db:BuildQuery( query, args )` | Подставляет `args` в плейсхолдеры `?` |
| `db:Escape( str [, forceNormal] )` | Экранирует строку и оборачивает в кавычки: по умолчанию в бэктики (идентификатор), с `forceNormal` — в `'` (значение). Одинаково на всех драйверах |

Запросы и `Escape` работают только после `Connect()` и до `Disconnect()`, иначе — Lua-ошибка `query without Connect()` на любом драйвере. На MySQL запросы, отправленные сразу после `Connect()`, ждут подключения в очереди MySQLoo.

Колбэк: `function( results, err )`, на всех драйверах вызывается асинхронно (не раньше следующего кадра).
- Успех: `results` — массив строк (`{}`, если строк нет), `err` = `nil`.
- Колонки со значением `NULL` в строке отсутствуют.
- Ошибка: `results` = `{}`, `err` — текст ошибки; ошибка также пишется в лог.

`QuerySync` возвращает массив строк (`{}`, если строк нет) или `nil` при ошибке.

`BuildQuery`: `nil` → `NULL`, числа — как есть, `bool` → `1`/`0`, остальное экранируется. Если аргументов меньше, чем `?`, пишет `WARN`.

### Поля `MakeTable`

```lua
db:MakeTable( 'players', {
	{ name = 'id', type = 'INT', unsigned = true, autoincrement = true, primarykey = true },
	{ name = 'steamid', type = 'VARCHAR', len = 32, unique = true },
	{ name = 'money', type = 'BIGINT', default = 0 },
	{ name = 'note', type = 'TEXT', nullable = true },
}, true )
```

| Ключ | Описание |
|---|---|
| `name` | Имя поля |
| `type` | Тип; автоматически преобразуется через `dataTypes` под драйвер |
| `len` | Длина (только MySQL) |
| `unsigned` | `UNSIGNED` |
| `nullable` | Разрешить `NULL` (по умолчанию `NOT NULL`) |
| `unique` | `UNIQUE` |
| `autoincrement` | `AUTO_INCREMENT` (только MySQL) |
| `primarykey` | `PRIMARY KEY` |
| `default` | Значение `DEFAULT` (подставляется как есть) |

### Колбэки и хуки драйвера

| Имя | Описание |
|---|---|
| `db:OnConnectionSuccess()` | Переопределяемый колбэк успешного подключения |
| `db:OnConnectionFailure( err )` | Переопределяемый колбэк ошибки подключения |
| Хук `TeraLib.db.Connected` | `( db )` — соединение установлено, `db` — экземпляр БД TeraLib |
| Хук `TeraLib.db.Failed` | `( db, err )` — ошибка подключения (SQLite не падает) |

### Различия драйверов

Принимают и возвращают драйверы одно и то же. Остались только типы значений, которые определяют сами `sql.QueryTyped` и MySQLoo:

| Что | MySQLoo | SQLite |
|---|---|---|
| `BIGINT` | число (точность теряется после 2⁵³) | число, после 2⁵³ — строка |
| `DECIMAL`, `YEAR` | строка | по типу хранения SQLite |

Приводите числа явно через `tonumber`, если колонка может быть `BIGINT`/`DECIMAL`.

### Пример

```lua
local db = TeraLib.db:New( { host = '127.0.0.1', user = 'root', pass = '', database = 'gmod', port = 3306 } )
TeraLib.db:Register( 'MyAddon', db )

function db:OnConnectionSuccess()
	self:Query( 'SELECT * FROM players WHERE steamid = ?', { '76561198000000000' }, function( results, err )
		if err then return end
		PrintTable( results )
	end )
end

db:Connect()
```

Транзакция:

```lua
local tr = db:CreateTransaction()
tr:AddQuery( 'UPDATE players SET money = money - ? WHERE steamid = ?', { 100, from } )
tr:AddQuery( 'UPDATE players SET money = money + ? WHERE steamid = ?', { 100, to } )
tr:Start( function( results, err )
	if err then return end -- Ни один из запросов не применился
end )
```

---

## Net

Файл: `lua/teralib/server/net.lua` (только сервер). Таблица: `TeraLib.net`.

### `TeraLib.net.SendTo( target )`

Отправляет начатое net-сообщение (вместо `net.Send`/`net.Broadcast`).

| `target` | Получатели |
|---|---|
| `nil` | Все игроки |
| `Player` | Один игрок |
| `{ Player, ... }` | Список игроков |
| `function( ply )` | Игроки, для которых функция вернула `true` |

```lua
net.Start( 'MyAddon.Report' )
net.WriteString( text )
TeraLib.net.SendTo( function( ply ) return ply:IsAdmin() end )
```

---

## PlayerInit

Файлы: `lua/teralib/client/player_init.lua`, `lua/teralib/server/player_init.lua`.

Клиент после `InitPostEntity` отправляет net-сообщение `TeraLib.playerInit.FullyInitialized`, сервер один раз на подключение вызывает хук:

| Хук | Аргументы | Описание |
|---|---|---|
| `TeraLib.PlayerFullyInitialized` | `ply` | Игрок полностью загрузился и может принимать net-сообщения |

---

## Notify

Сообщения в чат и уведомления на экране. Таблица: `TeraLib.notify`. Файл: `lua/teralib/notify.lua` (shared).

Тексты — в формате [`TeraLib.lang.Format`](#teraliblangformat-text--lang-1): ключ, произвольная строка или таблица с подстановкой. Перевод выполняется **на клиенте получателя**: сервер отправляет ключ и аргументы, и каждый игрок видит сообщение на своём языке.

На сервере у всех функций первым аргументом идёт `target` — кому отправить, в формате [`TeraLib.net.SendTo`](#teralibnetsendto-target-1).

### `TeraLib.Chat( [target,] ... )`

Сообщение в чат в стиле `chat.AddText`: цвета, тексты и игроки в любом порядке.

```lua
-- client
TeraLib.Chat( Color( 255, 80, 80 ), { 'MyAddon.Warn', ply:Nick() }, color_white, ' raw text' )

-- server: only admins
TeraLib.Chat( function( ply ) return ply:IsAdmin() end, Color( 255, 80, 80 ), 'MyAddon.AdminNote' )
```

### `TeraLib.Notify( [target,] text [, data] )`

Уведомление на экране.

| Ключ `data` | Тип | Описание |
|---|---|---|
| `type` | `number` | `TeraLib.notify.TYPE_GENERIC` (по умолчанию), `TYPE_ERROR`, `TYPE_UNDO`, `TYPE_HINT`, `TYPE_CLEANUP`. Совпадают со стандартными `NOTIFY_*`, которых нет на сервере |
| `length` | `number` | Время на экране в секундах (по умолчанию `5`). У прогресса — через сколько его убрать |
| `style` | `number` | `TeraLib.notify.STYLE_GMOD` (по умолчанию) или `STYLE_TERALIB` |
| `sound` | `string` \| `false` | Свой звук вместо звука типа или стиля, `false` — без звука |
| `progress` | `any` | Id уведомления-прогресса: висит до `TeraLib.notify.Kill` или до `length`. Повторный вызов с тем же id обновляет текст и заполнение на месте, без новой анимации |
| `fraction` | `number` | Заполнение полосы прогресса `0..1`. Без него — бесконечная бегущая полоса |
| `color` | `Color` | Только `STYLE_TERALIB`: фон |
| `icon` | `string` \| `IMaterial` | Только `STYLE_TERALIB`: иконка слева |
| `avatar` | `Player` \| `string` | Только `STYLE_TERALIB`: аватар игрока или SteamID64, если нет `icon` |
| `onClick` | `function` \| `string` | Только `STYLE_TERALIB`: вызывается по клику (при видимом курсоре), после чего уведомление уезжает. Строка — глобальный путь к функции, например `'MyAddon.OpenMenu'`: так колбэк можно передать с сервера |
| `clickArgs` | `table` | Только `STYLE_TERALIB`: аргументы для `onClick` |

```lua
-- server: everyone, 30 seconds before restart
TeraLib.Notify( nil, { 'MyAddon.Restart', 30 }, { type = TeraLib.notify.TYPE_HINT } )

-- client: progress
TeraLib.Notify( 'MyAddon.Loading', { progress = 'MyAddon.Load', fraction = 0.5 } )
TeraLib.notify.Kill( 'MyAddon.Load' )
```

| Стиль | Вид |
|---|---|
| `STYLE_AUTO` | Только значение ключа темы `notifyStyle`: стиль, который запросил аддон. Игрок, выбравший другой стиль в настройках внешнего вида, получает его во всех уведомлениях |
| `STYLE_GMOD` | Стандартное уведомление GMod, звук зависит от типа |
| `STYLE_TERALIB` | Уведомление TeraLib, см. [`TeraLib.vgui.Notify`](#teralibvguinotify-data---teralibvguiremovenotification-title-1): выезжает в правом нижнем углу, слева иконка или аватар, внизу полоса — оставшееся время, доля прогресса или бегущая полоса. `type` красит полоску слева и полосу внизу. Наведение курсора ставит таймер на паузу. Звук `teralib/notify.mp3` |

### `TeraLib.notify.Kill( [target,] id )`

Убирает уведомление-прогресс с id `id`. Работает для обоих стилей.

### `TeraLib.vgui.Notify( data )` / `TeraLib.vgui.RemoveNotification( title )`

Реализация `STYLE_TERALIB` (только клиент), перенесённая из `client/vgui.lua` старых версий. `TeraLib.Notify` со `STYLE_TERALIB` вызывает её сам: `progress` → `title`, `length` → `delay`, прогресс без `length` → `noTimer`. Напрямую можно вызывать с уже готовым текстом:

| Ключ | Тип | Описание |
|---|---|---|
| `text` | `string` | Текст. `{timeleft}` в нём заменяется на число секунд до закрытия (только у уведомлений с таймером, у `noTimer` остаётся как есть) |
| `title` | `any` | Ключ уведомления. Пока уведомление с этим `title` на экране, повторный вызов обновляет его на месте: текст, таймер, полосу и фон, без анимации и звука (иконка и аватар остаются прежними). `RemoveNotification( title )` убирает его |
| `delay` | `number` | Время на экране (по умолчанию `5`), полоса внизу заполняется за это время |
| `noTimer` | `boolean` | Висит до `RemoveNotification`, внизу бегущая полоса |
| `fraction` | `number` | Фиксированное заполнение полосы `0..1` |
| `type` | `number` | `TeraLib.notify.TYPE_*`: цвет полоски слева и полосы внизу из темы — `notifyError`, `notifyHint`, `notifyUndo`, `notifyCleanup`, обычное — `accent` |
| `color` | `Color` | Фон, цвет текста инвертируется от него |
| `icon` | `string` \| `IMaterial` | Иконка слева |
| `avatar` | `Player` \| `string` | Аватар игрока или SteamID64, если нет `icon` |
| `onClick` | `function` \| `string` | Вызывается по клику, затем уведомление уезжает. Строка — глобальный путь к функции (`'MyAddon.OpenMenu'`) |
| `clickArgs` | `table` | Аргументы для `onClick` |
| `sound` | `string` \| `false` | Свой звук вместо `teralib/notify.mp3`, `false` — без звука |

`{timeleft}` работает и через `TeraLib.Notify`: `TeraLib.lang.Format` оставляет его нетронутым, так что его можно писать в переводах и отправлять с сервера, например `{ 'Рестарт через {timeleft} сек' }`. Имя `timeleft` зарезервировано — не используйте его как именованный аргумент.

Уведомления, пришедшие до фазы `vgui` (тема и расположение загружаются из БД асинхронно на `InitPostEntity`), ставятся в очередь и показываются, как только GUI готов. `RemoveNotification` убирает уведомление и из очереди.

Пока курсор над уведомлением (с открытым C-меню), его таймер стоит на паузе: полоса и `{timeleft}` не двигаются. Клик по уведомлению вызывает `onClick` и убирает уведомление.

Расположение выбирает игрок в «Внешнем виде» (`appearance.notifyLayout`):

| Режим | Вид |
|---|---|
| `TeraLib.notify.LAYOUT_BOTTOM` | Как в Steam: стопка у нижнего края экрана с 75% ширины, растёт вверх, уведомление выезжает снизу |
| `TeraLib.notify.LAYOUT_SIDE` | У правого края, низ стопки на 80% высоты экрана. Сначала раздвигается место, затем карточка целиком въезжает справа с проявлением; уходит в обратном порядке |
| `TeraLib.notify.LAYOUT_CENTER` | Как `LAYOUT_SIDE`, но стопка центрирована по вертикали, новые уведомления встают над старыми, стопка плавно перецентрируется |

Ширина стопки — 22% экрана. Высота каждого уведомления подгоняется под перенесённый текст (не меньше иконки 40 px при 1080p), полоса внизу — 10 px, между соседними уведомлениями — разделитель 2 px цвета `surface`, сам контейнер прозрачный. Анимацией и раскладкой управляет только контейнер, один раз за кадр и целыми пикселями, поэтому стопка не дёргается и между уведомлениями нет зазоров. Регистрируется в `TeraLib.vgui.windows` и пересоздаётся после перезагрузки GUI.

### Net-сообщения

`TeraLib.notify.Chat`, `TeraLib.notify.Notify`, `TeraLib.notify.Kill` — регистрируются модулем.

---

## Util

Таблица: `TeraLib.util`. Файл: `lua/teralib/client/util.lua` (только клиент).

Размеры задаются относительно базового разрешения 1920×1080.

| Имя | Описание |
|---|---|
| `TeraLib.util.ScrW( width )` | Пересчёт ширины из 1920 в текущее разрешение |
| `TeraLib.util.ScrH( height )` | Пересчёт высоты из 1080 в текущее разрешение |
| `TeraLib.util.centerX`, `centerY` | Центр экрана |
| `TeraLib.util.WrapText( text, maxWidth, font )` | Разбивает текст на строки по ширине. Учитывает `\n`. Ширины слов кэшируются по шрифту. Возвращает массив строк |
| `TeraLib.util.ClearWrapCache( [font] )` | Сбрасывает кэш ширин слов для шрифта или целиком |
| `TeraLib.util.InvertColor( color )` | Возвращает инвертированный цвет (без альфы) |
| `TeraLib.util.HoverColor( color )` | Цвет при наведении для элемента любого цвета: `color`, сдвинутый так же, как `buttonHover` темы сдвинут от `button` (альфа сохраняется). Обычная кнопка получает ровно `buttonHover`, покрашенные и выбранные элементы сохраняют свой оттенок. Используется всеми компонентами, у которых цвет наведения не задан явно |
| Фаза `util` | Модуль загружен — `TeraLib.OnReady( 'util', id, fn )` |

При смене разрешения (`OnScreenSizeChanged`) значения пересчитываются и вызывается хук `TeraLib.vgui.Reload`.

---

## Draw

Расширение стандартного `draw.*`. Файл: `lua/teralib/client/draw.lua`.

### `draw.DrawCalculatedMultilineText( lines, font, x, y, color, gap, xAlign )`

Отрисовывает уже разбитый на строки массив текста.

| Параметр | Тип | По умолчанию | Описание |
|---|---|---|---|
| `lines` | `table` | — | Массив строк (например, результат `TeraLib.util.WrapText`) |
| `font` | `string` | `TeraLib.vgui.DEFAULT_FONT` | Шрифт |
| `x` | `number` | — | X-позиция |
| `y` | `number` | — | Y-позиция начала первой строки |
| `color` | `Color` | `appearance.text` | Цвет текста |
| `gap` | `number` | `FontHeight * 1.2` | Вертикальный шаг между строками |
| `xAlign` | `number` | `TEXT_ALIGN_LEFT` | Выравнивание: `TEXT_ALIGN_LEFT`, `TEXT_ALIGN_CENTER`, `TEXT_ALIGN_RIGHT` |

> Перенос строк — дорогая операция. В `Paint` считайте `lines` один раз и пересчитывайте только при изменении размера.

---

### `draw.DrawMultilineText( text, font, x, y, maxWidth, color, gap, xAlign )`

Переносит текст по `maxWidth` через `TeraLib.util.WrapText` и вызывает `DrawCalculatedMultilineText`. Параметры те же, плюс `text` (исходная строка) и `maxWidth` (максимальная ширина строки в пикселях).

---

## VGUI

### Общая концепция

Все компоненты создаются через `vgui.Create( 'TeraLib...' )` или через враппер `TeraLib.vgui.*( data )`.
Каждый компонент принимает единую таблицу `data` в методе `SetupFromData( data )`.

> **Рекомендуется** создавать элементы через враппер `TeraLib.vgui.*( data )`. Он создаёт панель с родителем `data.parent`, вызывает `SetupFromData` и возвращает готовый объект.

Общие поля раскладки `dockMargin`, `dock`, `dockPadding`, `size` и `pos` разбирает `TeraLib.vgui.ApplyBaseData( panel, data )`. Её вызывают все компоненты, кроме `TeraLibWindow` и `TeraLibPropertySheetVertical`, у которых `size`/`pos` обрабатываются особым образом. Функцию можно использовать и в собственных компонентах:

```lua
function PANEL:SetupFromData( data )
	TeraLib.vgui.ApplyBaseData( self, data )
	-- собственные поля компонента
end
```

Файлы: `lua/teralib/client/vgui.lua`, `lua/teralib/client/vgui/`.

Шрифт по умолчанию: `TeraLib.vgui.DEFAULT_FONT` = `'TeraLibResizableFont'` (системный Arial, на Linux — совместимый по размерам Liberation Sans; 18px относительно 1080p; `extended` включён для кириллицы).

`TeraLib.vgui.GetFont( size )` возвращает имя того же шрифта другого размера, `size` — в пикселях при 1080p: `TeraLib.vgui.GetFont( 30 )` для заголовка. Шрифт создаётся при первом вызове и следует за разрешением. Используйте его вместо своих шрифтов, чтобы все аддоны TeraLib выглядели одинаково.

Шрифты следуют размеру текста, выбранному игроком в настройках внешнего вида. `TeraLib.vgui.GetFontSize( size )` возвращает размер шрифта `size` при 1080p в пикселях с учётом разрешения и этого выбора: используйте его для шрифта, который приходится создавать самим, например моноширинного. `TeraLib.vgui.CreateFonts()` создаёт шрифты заново, тема делает это при загрузке и применении.

`TeraLib.vgui.GetAnimTime( seconds )` возвращает длительность анимации с учётом скорости анимаций темы. `TeraLib.vgui.CLICK_SOUNDS` — список звуков клика, из которых выбирает тема.

---

### Тема — `TeraLib.vgui.appearance`

Цвета темы хранятся в `TeraLib.vgui.appearance` и загружаются из БД асинхронно перед созданием GUI.
Настройки хранятся во встроенном экземпляре SQLite (`TeraLib.db:Get( 'SQLite' )`, на клиенте это `cl.db`), в таблице `teralib_themes`: по строке на каждую пользовательскую тему и строка текущей темы с пустым `name`. Колонки — ключи темы: цвета в виде `"r g b a"`, стили числами. Колонки новых ключей добавляются автоматически, `NULL` заменяется значением темы «Sublime Text 3».

Если в `DATA` лежит `teralib_settings.json` прошлых версий, `ReloadColors` переносит из него текущую и пользовательские темы в таблицу (старые имена ключей переименовываются) и удаляет файл.

| Поле | Тип | Описание |
|---|---|---|
| `background` | `Color` | Фон окна и страниц |
| `surface` | `Color` | Поверхность: заголовок окна, сайдбар, канвас вкладок, ComboBox, строки ListView |
| `surfaceAlt` | `Color` | Альтернативная поверхность: шапка и чётные строки ListView |
| `text` | `Color` | Текст всех компонентов: Label, кнопки, ListView, ComboBox, TextEntry, уведомления, многострочный текст. Если компоненту задан свой фон (`color`), его текст — инверсия этого фона |
| `button` | `Color` | Цвет кнопки |
| `buttonHover` | `Color` | Цвет кнопки при наведении. Его сдвиг от `button` задаёт подсветку всех элементов, см. `TeraLib.util.HoverColor` |
| `accent` | `Color` | Акцент: анимация кнопок, позиция прокрутки |
| `active` | `Color` | Цвет активного/выбранного элемента |
| `scrollTrack` | `Color` | Дорожка полосы прокрутки |
| `scrollGrip` | `Color` | Ползунок полосы прокрутки |
| `switchOn` | `Color` | Включённый переключатель |
| `switchOff` | `Color` | Выключенный переключатель |
| `anim` | `number` | Анимация окон (`ZEROTOFULL`, `SHUTTER` по умолчанию, `TVLIKE`) без явного `anim`. Сохраняется вместе с цветами |
| `notifyError`, `notifyHint`, `notifyUndo`, `notifyCleanup` | `Color` | Цвета полоски слева и полосы уведомлений `STYLE_TERALIB` по типу. Обычное уведомление использует `accent` |
| `fillStyle` | `number` | Стиль заполнения полос: `FILL_SOLID` или `FILL_BLOCKS` (по умолчанию). Сохраняется вместе с цветами |
| `buttonStyle` | `number` | Стиль кнопок: `BASIC` (заливка, по умолчанию) или `TRANSPARENT` (контур). Действует на кнопки без явного `noBgColor` и `type`. Сохраняется вместе с цветами |
| `switchStyle` | `number` | Стиль переключателей `1..6` (по умолчанию `5`). Действует на переключатели без явного `type`. Сохраняется вместе с цветами |
| `hoverAnim` | `number` | Анимация наведения `1..5` у кнопок, анимируемых при наведении, без явного `fractionType` (по умолчанию `1`). Сохраняется вместе с цветами |
| `defaultHover` | `number` | `1` — анимировать при наведении кнопки без явного `fractionOnHover`, `0` — нет (по умолчанию). Сохраняется вместе с цветами |
| `animSpeed` | `number` | Скорость анимаций в процентах (по умолчанию `100`): на неё делятся длительности анимаций окон, категорий и наведения, см. `TeraLib.vgui.GetAnimTime`. Сохраняется вместе с цветами |
| `clickSound` | `number` | Индекс звука клика в `TeraLib.vgui.CLICK_SOUNDS`, `0` — без звука (по умолчанию `1`). Сохраняется вместе с цветами |
| `notifyStyle` | `number` | `TeraLib.notify.STYLE_AUTO` (по умолчанию) оставляет стиль, который запросил аддон, `STYLE_GMOD` или `STYLE_TERALIB` заменяют его во всех уведомлениях. Сохраняется вместе с цветами |
| `fontSize` | `number` | Размер `DEFAULT_FONT` при 1080p (по умолчанию `18`), остальные шрифты TeraLib масштабируются вместе с ним, см. `TeraLib.vgui.GetFontSize`. Сохраняется вместе с цветами |
| `notifyLayout` | `number` | Расположение и анимация уведомлений `STYLE_TERALIB`: `TeraLib.notify.LAYOUT_BOTTOM`, `LAYOUT_SIDE` или `LAYOUT_CENTER` (по умолчанию). Сохраняется вместе с цветами |
| `presetData` | `table` | `presets` — пользовательские темы `{ [имя] = тема }` |
| `basicPresetData` | `table` | Встроенные темы (сейчас — «Sublime Text 3», она же задаёт все значения по умолчанию: цвета и стили) |

---

### `TeraLib.vgui.SaveColors( colors [, callback] )`

Применяет цвета темы сразу и сохраняет их вместе с пользовательскими темами в таблицу `teralib_themes` одной транзакцией. `colors` — таблица `{ [ключ темы] = Color }`, отсутствующие ключи сохраняют текущие значения. `callback( results, err )` вызывается после сохранения.

```lua
TeraLib.vgui.SaveColors( { background = Color( 30, 30, 30 ), accent = Color( 0, 150, 255 ) } )
```

---

### `TeraLib.vgui.ReloadColors( [callback] )`

Асинхронно загружает текущую тему и пользовательские темы из таблицы `teralib_themes`. Перед этим создаёт таблицу или добавляет недостающие колонки и переносит `teralib_settings.json`, если он есть (файл удаляется только после успешной транзакции). Значения, которых нет в таблице (`NULL`), берутся из темы «Sublime Text 3». `callback()` вызывается, когда цвета применены.

---

### Глобальные переменные анимации (обновляются каждый кадр)

| Поле | Диапазон | Описание |
|---|---|---|
| `TeraLib.vgui.lastFrameTime` | `number` | Время последнего кадра (`FrameTime()`) |
| `TeraLib.vgui.second` | `0..1` | Нормализованное время внутри текущей секунды |
| `TeraLib.vgui.sineWave` | `-1..1` | Синусоида с периодом 1 секунда |
| `TeraLib.vgui.pulseWave` | `0..1` | Абсолютный синус — «пульс» с периодом 1 секунда |

---

### Окно настроек

Создаётся при загрузке GUI. Файл: `lua/teralib/client/ui/settings.lua`. Встроенные вкладки: «О TeraLib» и «Внешний вид» (редактор цветов темы; «Применить визуальную схему» сохраняет цвета и стили и перезагружает GUI). Темы хранят не только цвета, но и стили (`fillStyle`, `buttonStyle`, `notifyLayout`): «Загрузить тему» подставляет и то, и другое, в старых темах без стилей остаются текущие значения. Справа от колорпикера — живой предпросмотр: кнопки, тумблеры, прокрутка и таблица, нарисованные редактируемыми, ещё не применёнными цветами. Список слева разбит на разделы «Основные цвета», «Кнопки» (переключатели «Блочное заполнение» и «Контурные кнопки») и «Уведомления» (выпадающий список расположения и цвета типов уведомлений): предпросмотр сразу показывает стиль, а сохраняется он вместе с цветами по «Применить визуальную схему». Стиль кнопок действует на все кнопки, у которых разработчик не задал `noBgColor` и `type` явно. Полоса уведомлений `STYLE_TERALIB` всегда с заливкой. В списке тем сначала встроенные, затем пользовательские, без заголовков. Встроенные темы только для чтения: их нельзя сохранить поверх или удалить, а новую тему нельзя назвать именем встроенной — вместо этого показывается уведомление-ошибка. Также доступно из меню «Desktop» (контекстное меню, C).

| Имя | Описание |
|---|---|
| `TeraLib.vgui.settings` | Workspace окна настроек |
| `TeraLib.vgui.settings:AddCategory( name, panel [, icon] )` | Добавить вкладку. `icon` — путь к материалу или `IMaterial` для кнопки вкладки |
| `TeraLib.vgui.settings:OpenPage( index )` | Открыть вкладку по индексу или названию |
| `TeraLib.vgui.ShowSettings( [page] )` | Показать окно на вкладке `page` — индекс или название (по умолчанию 1) |
| `TeraLib.vgui.SettingsWindow()` | Создать новое окно настроек (вызывается автоматически) |

Свои вкладки добавляются в фазе `vgui`:

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Settings', function()
	local panel = vgui.Create( 'DPanel' )
	TeraLib.vgui.settings:AddCategory( 'My addon', panel, 'icon16/plugin.png' )
end )
```

---

### Хуки и конкоманды VGUI

| Имя | Описание |
|---|---|
| Фаза `vgui` | GUI инициализирован (после `InitPostEntity` и при каждой перезагрузке) — `TeraLib.OnReady( 'vgui', id, fn )` |
| Хук `TeraLib.vgui.Reload` | Вызовите `hook.Run( 'TeraLib.vgui.Reload' [, callback] )` для перезагрузки GUI: перечитываются цвета, удаляются окна из `TeraLib.vgui.windows`, пересоздаётся окно настроек. Цвета читаются из БД асинхронно, поэтому GUI пересоздаётся через несколько кадров — код, которому нужен новый GUI, передавайте в `callback` |
| `TeraLib.vgui.windows` | Все созданные `TeraLibWindow` (регистрируются автоматически) — удаляются при перезагрузке GUI |
| `teralib_settings` | Конкоманда: открыть окно настроек |
| `teralib_reload_gui` | Конкоманда: перезагрузить GUI |

---

## Компоненты VGUI

---

### TeraLibLabel

**Базовый класс:** `DLabel`

**Враппер:** `TeraLib.vgui.Label( data )`

Текстовая метка с поддержкой `SetupFromData`.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `text` | `string` | Текст метки |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `font` | `string` | Шрифт |
| `alignment` | `number` | Выравнивание содержимого (1–9, раскладка нумпада) |
| `dock` | `number` | Режим стыковки (`FILL`, `TOP`, …) |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы стыковки |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |

---

### TeraLibImage

**Базовый класс:** `DImage`

**Враппер:** `TeraLib.vgui.Image( data )`

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `image` | `string` | Путь к текстуре (`'icon16/world.png'`) |
| `material` | `IMaterial` | Прямое присвоение материала (имеет приоритет над `image`) |

---

### TeraLibColorableButton

**Базовый класс:** `DLabel`

**Враппер:** `TeraLib.vgui.ColorableButton( data )`

Кнопка с настраиваемыми цветами, 2 типами отрисовки (заливка / контур) и 5 стилями анимации `fraction`.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `text` | `string` | Текст кнопки |
| `font` | `string` | Шрифт |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `alignment` | `number` | Выравнивание текста (по умолчанию `5` — по центру) |
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `buttonColor` | `Color` | Базовый цвет фона |
| `hoverColor` | `Color` | Цвет при наведении (по умолчанию `TeraLib.util.HoverColor( buttonColor )`). Выбранная кнопка (`select`) при наведении подсвечивается так же |
| `fractionColor` | `Color` | Цвет анимационного оверлея |
| `selectColor` | `Color` | Цвет состояния «выбрано» |
| `DoClick` | `function(self)` | Обработчик клика (звук проигрывается автоматически) |
| `disable` | `boolean` | Отключить кнопку (визуально затемняется, клик блокируется) |
| `noBgColor` | `boolean` | `true` — контур, `false` — заливка. Если не задан, кнопка берёт стиль из `buttonStyle` кнопки или темы |
| `buttonStyle` | `number` | `BASIC` или `TRANSPARENT` вместо стиля темы, когда `noBgColor` не задан |
| `fractionType` | `number 1..5` | Стиль анимации оверлея (см. ниже) |
| `fractionOnHover` | `boolean` | Анимировать fraction при наведении, анимацией `hoverAnim` темы, если `fractionType` не задан. Без него — `defaultHover` темы |
| `type` | `number` | `1` — заливка fraction, `>1` — контурная fraction. Если не задан, следует стилю кнопки |
| `think` | `function(self)` | Кастомный `Think` |
| `icon` | `string` \| `IMaterial` | Квадратная иконка слева (70% высоты кнопки), текст сдвигается вправо на высоту кнопки |
| `fillStyle` | `number` | `FILL_SOLID` или `FILL_BLOCKS` для `fractionType` 1 и 5, по умолчанию — из темы (`appearance.fillStyle`). Блоки: заполнение растёт целыми блоками, бегущая полоса превращается в «маркизу» из блоков, у контурных кнопок — пунктир по краям на той же сетке |

#### Стили анимации `fractionType`

| № | Описание |
|---|---|
| 1 | Слева направо |
| 2 | С краёв к центру |
| 3 | От центра к краям |
| 4 | Снизу вверх |
| 5 | Бегущая полоска |

#### `SetEnabled( enable: boolean )`

Включает или отключает кнопку. При отключении клик блокируется, цвета затемняются; при включении восстанавливаются исходные цвет и обработчик клика.

#### `SetIcon( icon )`

Устанавливает иконку: путь к материалу (`'icon16/cog.png'`) или `IMaterial`. `nil` убирает иконку и сдвиг текста.

---

### TeraLibSwitch

**Базовый класс:** `TeraLibColorableButton`

**Враппер:** `TeraLib.vgui.Switch( data )`

Тумблер с анимацией ползунка и 6 визуальными стилями.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `type` | `number 1..6` | Визуальный стиль (см. ниже), без него — стиль переключателей темы |
| `switchStyle` | `number 1..6` | Стиль вместо стиля темы, когда `type` не задан |
| `height` | `number` | Высота тумблера; ширина вычисляется автоматически |
| `active` | `boolean` | Начальное состояние |
| `activeColor` | `Color` | Цвет в активном состоянии |
| `inactiveColor` | `Color` | Цвет в неактивном состоянии |
| `buttonColor` | `Color` | Цвет ползунка; у типов 4 и 6 — цвет контура, их ползунок — цвета состояния |
| `color` | `Color` | Заливка внутри контура типов 4 и 6, без неё прозрачно |
| `noBgColor` | `boolean` | Использовать `buttonHover`/`surface` вместо `switchOn`/`switchOff` |
| `OnToggle` | `function(self, active)` | Колбэк при переключении |

Остальные ключи передаются в `SetupFromData` ColorableButton, кроме `size` (вычисляется из `height`) и `DoClick` (клик переключает состояние).

#### Стили `type`

| № | Описание |
|---|---|
| 1 | Квадрат без ползунка |
| 2 | Скруглённый прямоугольник без ползунка |
| 3 | Квадрат с квадратным ползунком |
| 4 | Квадратный контур с квадратным ползунком цвета состояния |
| 5 | Скруглённый с круглым ползунком |
| 6 | Скруглённый контур с круглым ползунком цвета состояния |

---

### TeraLibScrollPanel

**Базовый класс:** `DScrollPanel`

**Враппер:** `TeraLib.vgui.ScrollPanel( data )`

Панель прокрутки с кастомной отрисовкой скроллбара.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы (правый автоматически резервируется под скроллбар) |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `lineBkgColor` | `Color` | Фон дорожки скроллбара |
| `buttonColor` | `Color` | Цвет кнопок вверх/вниз |
| `buttonHoverColor` | `Color` | Цвет кнопок при наведении (по умолчанию `TeraLib.util.HoverColor( buttonColor )`). Ползунок при наведении тоже подсвечивается |
| `gripColor` | `Color` | Цвет ручки скроллбара |
| `fractionColor` | `Color` | Цвет индикатора позиции (`showPos`) |
| `showPos` | `boolean` | Рисовать заливку на дорожке, отражающую позицию скролла |

#### `TeraLib.vgui.StyleScrollbar( scrollbar [, colors] )`

Применяет оформление TeraLib к вертикальному скроллбару (`DVScrollBar`). Используется ScrollPanel и ListView, подходит и для скроллбаров стандартных панелей. `colors` — необязательная таблица `{ track, button, buttonHover, grip }`, отсутствующие ключи берутся из темы, `buttonHover` без него считается через `TeraLib.util.HoverColor`.

```lua
TeraLib.vgui.StyleScrollbar( myScrollPanel:GetVBar() )
```

---

### TeraLibComboBox

**Базовый класс:** `DComboBox`

**Враппер:** `TeraLib.vgui.ComboBox( data )`

Выпадающий список с кастомной отрисовкой фона.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `sort` | `boolean` | Сортировать элементы |
| `color` | `Color` | Цвет фона, текст тогда — его инверсия (по умолчанию `text` темы) |
| `font` | `string` | Шрифт |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `options` | `table` | Массив `{name = '...', data = ...}` для заполнения |
| `OnSelect` | `function(self, index, value, data)` | Колбэк выбора элемента |

#### `AddChoices( choices: table )`

Добавляет несколько опций из массива `{name, data}`.

---

### TeraLibTextEntry

**Базовый класс:** `DTextEntry`

**Враппер:** `TeraLib.vgui.TextEntry( data )`

Поле ввода текста с поддержкой плейсхолдера и колбэка изменения.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `text` | `string` | Начальное значение |
| `placeholder` | `string` | Текст-подсказка |
| `font` | `string` | Шрифт |
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `color` | `Color` | Фон (по умолчанию `surface` темы). Текст, курсор и плейсхолдер — `text` темы, при своём фоне — его инверсия. Выделение — `active` |
| `OnUpdate` | `function(self, value)` | Колбэк при изменении текста (вызывается на каждый символ) |

---

### TeraLibSlider

**Базовый класс:** `DSlider`

**Враппер:** `TeraLib.vgui.Slider( data )`

Горизонтальный ползунок цветов темы с двумя режимами:

- **Точный** — ручка встаёт только на позиции, каждая позиция — значение из таблицы трансляции `values`. Для значений `0, 1, 3` у ползунка три позиции, третья — это `3`. `integer = true` строит таблицу из всех целых от `min` до `max`. На каждой позиции рисуется засечка (если позиции не слишком частые).
- **Плавный** — любое значение от `min` до `max`, округлённое до `decimals` знаков, как у стандартных ползунков.

```lua
-- Точный: только разрешённые скины
TeraLib.vgui.Slider( { parent = panel, dock = TOP, values = { 0, 1, 3 }, value = 1, OnChange = function( self, value ) end } )

-- Плавный: громкость с двумя знаками
TeraLib.vgui.Slider( { parent = panel, dock = TOP, min = 0, max = 1, decimals = 2, value = 0.5, OnChange = function( self, value ) end } )
```

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `size`, `pos`, `dock`, `dockMargin`, `dockPadding` | | Общие поля `ApplyBaseData` |
| `values` | `table` | Точный режим: значения позиций по возрастанию (таблица трансляции) |
| `integer` | `boolean` | Точный режим по всем целым от `min` до `max` |
| `min` | `number` | Наименьшее значение (по умолчанию `0`) |
| `max` | `number` | Наибольшее значение (по умолчанию `1`) |
| `decimals` | `number` | Плавный режим: знаков после запятой, без него значение не округляется |
| `value` | `number` | Начальное значение, `OnChange` не вызывает |
| `trackColor` | `Color` | Дорожка (по умолчанию `scrollTrack` темы) |
| `notchColor` | `Color` | Засечки точного режима (по умолчанию `scrollGrip` темы) |
| `handleColor` | `Color` | Ручка (по умолчанию `button` темы), при наведении и перетаскивании — `TeraLib.util.HoverColor` от неё |
| `OnChange` | `function(self, value)` | Пользователь изменил значение |

#### Методы

| Метод | Описание |
|---|---|
| `SetValues( values )` | Переключить в точный режим по таблице `values`. С одним значением ползунок отключается |
| `SetRange( min, max [, decimals] )` | Переключить в плавный режим |
| `SetValue( value )` | Поставить значение без `OnChange`. В точном режиме значение не из таблицы ставит ручку на первую позицию |
| `GetValue()` | Текущее значение |

---

### TeraLibCategory

**Базовый класс:** `DPanel`

**Враппер:** `TeraLib.vgui.Category( data )`

Сворачиваемая категория: кнопка-заголовок со стрелкой и содержимое, которое выезжает под ней. Содержимое принимает высоту своих дочерних панелей — стыкуйте их к `TOP`. Внутри `ScrollPanel` прокрутка обновляется вместе с анимацией.

```lua
local category = TeraLib.vgui.Category( { parent = scroll, dock = TOP, text = 'Раздел', expanded = false } )
TeraLib.vgui.Label( { parent = category:GetContents(), dock = TOP, size = { x = 0, y = rowHeight }, text = 'Пункт' } )
```

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `size`, `pos`, `dock`, `dockMargin`, `dockPadding` | | Общие поля `ApplyBaseData` |
| `text` | `string` | Текст заголовка |
| `headerHeight` | `number` | Высота заголовка (уже в экранных пикселях), по умолчанию 24 px при 1080p |
| `expanded` | `boolean` | Начальное состояние, по умолчанию развёрнута |
| `animTime` | `number` | Время анимации в секундах при обычной скорости анимаций (по умолчанию `0.2`) |
| `icon` | `string` \| `IMaterial` | Иконка заголовка, как `icon` у `TeraLibColorableButton` |
| `buttonColor` | `Color` | Цвет заголовка (по умолчанию `button` темы) |
| `contentsColor` | `Color` | Фон содержимого (по умолчанию `surface` темы) |
| `contentsPadding` | `number` | Отступ содержимого со всех сторон, уже масштабированный (по умолчанию 4 при 1080p) |
| `OnToggle` | `function(self, expanded)` | Пользователь развернул или свернул её |

#### Методы

| Метод | Описание |
|---|---|
| `GetContents()` | Панель для содержимого |
| `AddItem( panel )` | Перенести панель в содержимое и пристыковать к `TOP` |
| `SetExpanded( expanded [, instant] )` | Развернуть или свернуть, `instant` — без анимации. `OnToggle` не вызывает |
| `IsExpanded()` | Текущее состояние |
| `Toggle()` | Переключить, как клик по заголовку, вызывает `OnToggle` |

---

### TeraLibListView

**Базовый класс:** `DListView`

**Враппер:** `TeraLib.vgui.ListView( data )`

Таблица с кастомной отрисовкой заголовка, строк, выделения и скроллбара.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `size` | `{x, y}` | Размер |
| `pos` | `{x, y}` | Позиция |
| `dock` | `number` | Режим стыковки |
| `dockMargin` | `{l, t, r, b}` | Внешние отступы |
| `dockPadding` | `{l, t, r, b}` | Внутренние отступы |
| `font` | `string` | Шрифт ячеек и заголовков |
| `color` | `Color` | Фон панели, текст тогда — его инверсия (по умолчанию `text` темы) |
| `textColor` | `Color` | Цвет текста заголовка и ячеек, перекрывает инверсию от `color` |
| `headerColor` | `Color` | Фон заголовка (по умолчанию `surfaceAlt`) |
| `headerHoverColor` | `Color` | Фон заголовка при наведении (по умолчанию `TeraLib.util.HoverColor` от его цвета) |
| `lineColor` | `Color` | Цвет нечётных строк (по умолчанию `surface`) |
| `altLineColor` | `Color` | Цвет чётных строк (по умолчанию `surfaceAlt`) |
| `hoverColor` | `Color` | Цвет строки при наведении (по умолчанию `TeraLib.util.HoverColor` от цвета строки, так что подсвечиваются и выбранные строки) |
| `selectionColor` | `Color` | Цвет выбранной строки |
| `headerHeight` | `number` | Высота заголовка (в экранных пикселях) |
| `lineHeight` | `number` | Высота строки (в экранных пикселях) |
| `multiSelect` | `boolean` | Разрешить мульти-выбор |
| `sortable` | `boolean` | Разрешить сортировку по столбцу |
| `columns` | `table` | Массив столбцов: `string` или `{name, width}` |
| `lines` | `table` | Массив строк: каждая строка — массив значений |
| `OnRowSelected` | `function(self, lineId, line)` | Колбэк выбора строки |
| `OnRowRightClick` | `function(self, lineId, line)` | Колбэк ПКМ по строке |

#### Дополнительные методы

| Метод | Описание |
|---|---|
| `AddColumn( name [, position] )` | Добавить столбец с автоматической стилизацией |
| `AddColumns( columns )` | Добавить несколько столбцов |
| `AddLine( ... )` | Добавить строку с автоматической стилизацией |
| `AddLines( lines )` | Добавить несколько строк |

---

### TeraLibPropertySheetVertical

**Базовый класс:** `DPanel`

**Враппер:** `TeraLib.vgui.PropertySheetVertical( data )`

Вертикальная вкладочная панель: боковой список кнопок-вкладок + канвас контента.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `parent` | `Panel` | Родительская панель (используется для авто-размера) |
| `size` | `{x, y}` | Явный размер контента |
| `list` | `number` | Явная ширина бокового списка (наивысший приоритет) |
| `percent` | `number` | Ширина бокового списка как доля от общей ширины (применяется если `list` не задан) |

| `listPos` | `number` | Сторона списка (`LEFT` или `RIGHT`) |
| `buttonSize` | `number` | Высота кнопок в списке |
| `color` | `Color` | Фон главной панели |
| `listColor` | `Color` | Фон панели списка |
| `canvasColor` | `Color` | Фон полосы заголовка канваса (по умолчанию `surface` темы) |
| `contentColor` | `Color` | Фон под заголовком, где лежат вкладки (по умолчанию `background` темы). Вкладкам не нужно рисовать свой фон |
| `selectColor` | `Color` | Цвет активной кнопки |

Без `list` и `percent` ширина списка подстраивается под самую длинную кнопку вкладки: текст, иконка и отступы, но не меньше 120 px при 1080p. Если кнопки не помещаются по высоте, добавляется ширина полосы прокрутки. Пересчитывается при каждом `SetSheets` и `AddSheets`, так что вкладки из других аддонов тоже не обрежутся.

#### `SetSheets( buttons )`

Заменяет все вкладки новыми.

```lua
sheet:SetSheets( {
	{ text = 'Вкладка 1', tab = panel1, icon = 'icon16/cog.png' },
	{ text = 'Вкладка 2', tab = panel2 },
	defaultTab = 1
} )
```

`buttons.defaultTab` — индекс или текст вкладки, открываемой по умолчанию.

Элемент массива: `text`, `tab`, необязательные `icon` — иконка кнопки вкладки (как `icon` у `TeraLibColorableButton`) и `DoClick` — собственный обработчик клика вместо стандартного переключения вкладки.

#### `AddSheets( buttons )`

Добавляет вкладки к уже существующим (без удаления текущих). Формат элементов тот же, что у `SetSheets`, номера продолжают текущую нумерацию.

#### `OpenPage( index )`

Программно открывает вкладку по числовому индексу или текстовому ключу. Названия вкладок общие для всех аддонов: при добавлении вкладки с уже занятым названием в консоль выводится предупреждение, по названию открывается новая вкладка, а старая остаётся доступна только по индексу.

#### `SetTitle( text )`

Устанавливает текст заголовка в канвасе.

---

### TeraLibWindow

**Базовый класс:** `EditablePanel`

**Враппер:** `TeraLib.vgui.Window( data )` — возвращает **workspace**, не само окно

Окно верхнего уровня с заголовком, кнопкой закрытия, опциональным перетаскиванием и анимацией открытия/закрытия.

> **Важно:** враппер возвращает `workspace` — рабочую область окна. Вызовы `:Hide()`, `:Show()`, `:Remove()` на `workspace` управляют главным окном.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `size` | `{x, y}` | Размер окна |
| `pos` | `{x, y}` | Позиция |
| `center` | `boolean` | Центрировать на экране |
| `color` | `Color` | Цвет фона |
| `text` | `string` | Заголовок |
| `font` | `string` | Шрифт заголовка |
| `noUpperFrame` | `boolean` | Не создавать заголовочную полосу |
| `upperFrameColor` | `Color` | Цвет заголовочной полосы |
| `upperFrameHeight` | `number` | Высота заголовочной полосы |
| `isDraggable` | `boolean` | Разрешить перетаскивание за заголовок |
| `noPopup` | `boolean` | Не вызывать `MakePopup()` |
| `anim` | `number 1..3` | Анимация открытия/закрытия (см. ниже), по умолчанию `anim` темы |
| `animTime` | `number` | Длительность анимации в секундах при обычной скорости анимаций (по умолчанию `0.6`) |
| `dontHide` | `boolean` | Показать окно сразу после создания (без анимации) |

#### Анимации `anim`

| № | Имя | Описание |
|---|---|---|
| 1 | `ZEROTOFULL` | Равномерное масштабирование от центра |
| 2 | `SHUTTER` | Сначала ширина, затем высота (как выключение телевизора) |
| 3 | `TVLIKE` | Открытие как `ZEROTOFULL`, закрытие как `SHUTTER` |

#### Методы

| Метод | Описание |
|---|---|
| `GetWorkspace()` | Возвращает рабочую область (куда помещается контент) |
| `GetOpenness()` | Возвращает `opennessX, opennessY` ∈ `[0..1]` |
| `SetOpenness( x, y )` | Принудительно задать прогресс анимации без перехода |
| `WindowShow()` | Запустить анимацию открытия |
| `WindowHide()` | Запустить анимацию закрытия |
| `HideNow()` | Мгновенно скрыть без анимации |
| `ShowNow()` | Мгновенно показать без анимации |

---

### TeraLibPoweredBy

**Базовый класс:** `DPanel`

**Враппер:** `TeraLib.vgui.PoweredBy( data )`

Брендинговая панель с логотипом, подписью «Powered by TeraLib» и кнопкой-ссылкой на Workshop.

#### `SetupFromData( data )`

| Ключ | Тип | Описание |
|---|---|---|
| `dock` | `number` | Режим стыковки (по умолчанию `BOTTOM`) |
| `dockMargin`, `dockPadding`, `size`, `pos` | | Общие поля `ApplyBaseData` |
| `background` | `Color` | Цвет фона |
| `font` | `string` | Шрифт подписи и кнопки |

---
