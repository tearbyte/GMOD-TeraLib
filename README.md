
# GMOD TeraLib

[Русская версия](#русская-версия)

An open source Garry's Mod library with unified subsystems for addon development:

- **VGUI** — a set of themeable components (`TeraLibWindow`, `TeraLibColorableButton`, `TeraLibSwitch`, `TeraLibSlider`, `TeraLibCategory`, `TeraLibListView`, …) with a shared colour theme the player can customise in the settings window: one text colour for every component and a hover that keeps the tint of coloured and selected elements. Themes are stored in the player's local SQLite database through the DB wrapper.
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

Every document is in English with the Russian version at the end.

- [API.md](API.md) — full API reference

Guides — when and how to use each module, examples and pitfalls:

- [CORE_GUIDE.md](CORE_GUIDE.md) — loading, ready phases, a loader for your addon
- [LANG_GUIDE.md](LANG_GUIDE.md) — phrases, templates, the language of a player on the server
- [DB_GUIDE.md](DB_GUIDE.md) — the shared DB, queries, transactions, driver differences
- [NET_GUIDE.md](NET_GUIDE.md) — sending to groups of players, `PlayerFullyInitialized`, safe receiving
- [NOTIFY_GUIDE.md](NOTIFY_GUIDE.md) — chat, notifications, progress, click actions
- [LOGGER_GUIDE.md](LOGGER_GUIDE.md) — when to use each log level
- [UTIL_GUIDE.md](UTIL_GUIDE.md) — sizes for any resolution, text wrapping, colors
- [VGUI_GUIDE.md](VGUI_GUIDE.md) — components, windows, settings tabs, the theme, your own components

## Links

- Steam Workshop — https://steamcommunity.com/sharedfiles/filedetails/?id=3013984464
- Want to help translate the docs? Contact me: bite.a.tear@gmail.com

---

# Русская версия

Библиотека для Garry's Mod с открытым исходным кодом и унифицированными подсистемами для разработки аддонов:

- **VGUI** — набор компонентов с темами (`TeraLibWindow`, `TeraLibColorableButton`, `TeraLibSwitch`, `TeraLibSlider`, `TeraLibCategory`, `TeraLibListView`, …) и общей цветовой темой, которую игрок настраивает в окне настроек: один цвет текста для всех компонентов и подсветка при наведении, сохраняющая оттенок покрашенных и выбранных элементов. Темы хранятся в локальной SQLite игрока через обёртку над БД.
- **Lang** — общая (клиент + сервер) локализация со встроенными `en` / `ru` / `uk`.
- **DB** — обёртка над БД с единым API для SQLite и MySQL (MySQLoo выбирается автоматически, если установлен), с транзакциями на обоих драйверах. Встроенный экземпляр SQLite всегда доступен на клиенте и сервере как `TeraLib.db:Get( 'SQLite' )`, а `TeraLib.db:GetDefaultDB()` даёт БД, общую для всех аддонов TeraLib (зарегистрированную `DefaultDB`, иначе встроенный SQLite).
- **Logger** — уровневый цветной вывод в консоль.
- **Net** — `TeraLib.net.SendTo` отправляет net-сообщение игроку, списку игроков, игрокам по функции-фильтру или всем.
- **Notify** — сообщения в чат и уведомления на экране, которые можно отправлять с сервера: они переводятся на каждом клиенте с подстановкой аргументов.
- **Утилиты** — размеры относительно экрана, перенос текста, отрисовка многострочного текста, надёжный хук `TeraLib.PlayerFullyInitialized`.

## Установка

Подпишитесь в [Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3013984464) или положите эту папку в `garrysmod/addons/`.

Выделенный сервер сам добавляет предмет Workshop клиентам (`resource.AddWorkshop`). Listen-сервер это пропускает, чтобы Workshop-копия не подменяла локальную у хоста. Для поддержки MySQL установите бинарный модуль [MySQLoo](https://github.com/FredyH/MySQLoo).

## Быстрый старт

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

	-- Окна создаются скрытыми, Show() проигрывает анимацию открытия
	workspace:Show()
end )
```

Консольные команды: `teralib_settings` открывает окно настроек, `teralib_reload_gui` пересобирает GUI.

## Структура

```
lua/
├── autorun/!!!___teralib_init.lua    загрузчик, префикс — чтобы грузиться раньше других аддонов
└── teralib/
    ├── enums.lua, lang.lua, logger.lua, notify.lua    общие
    ├── db.lua                             общий: выбор драйвера, встроенный SQLite + TeraLib.db
    ├── db/                                драйверы base / sqlite (общие), mysqloo (сервер)
    ├── server/
    │   ├── net.lua                        TeraLib.net.SendTo
    │   └── player_init.lua
    └── client/
        ├── util.lua, draw.lua, player_init.lua
        ├── vgui.lua                       жизненный цикл GUI, хуки, консольные команды
        ├── vgui/                          цвета, базовые функции, компоненты, обёртки
        └── ui/                            окно настроек, уведомления
```

## Документация

Каждый документ написан на английском, русская версия — в конце.

- [API.md](API.md#русская-версия) — полный справочник API

Гайды — когда и как использовать каждый модуль, примеры и подводные камни:

- [CORE_GUIDE.md](CORE_GUIDE.md#русская-версия) — загрузка, фазы готовности, загрузчик своего аддона
- [LANG_GUIDE.md](LANG_GUIDE.md#русская-версия) — фразы, шаблоны, язык игрока на сервере
- [DB_GUIDE.md](DB_GUIDE.md#русская-версия) — общая БД, запросы, транзакции, различия драйверов
- [NET_GUIDE.md](NET_GUIDE.md#русская-версия) — отправка группам игроков, `PlayerFullyInitialized`, безопасный приём
- [NOTIFY_GUIDE.md](NOTIFY_GUIDE.md#русская-версия) — чат, уведомления, прогресс, действия по клику
- [LOGGER_GUIDE.md](LOGGER_GUIDE.md#русская-версия) — когда использовать какой уровень логов
- [UTIL_GUIDE.md](UTIL_GUIDE.md#русская-версия) — размеры для любого разрешения, перенос текста, цвета
- [VGUI_GUIDE.md](VGUI_GUIDE.md#русская-версия) — компоненты, окна, вкладки настроек, тема, свои компоненты

## Ссылки

- Steam Workshop — https://steamcommunity.com/sharedfiles/filedetails/?id=3013984464
- Хотите помочь с переводом документации? Пишите: bite.a.tear@gmail.com
