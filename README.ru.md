
# GMOD TeraLib

[English version](README.md)

Библиотека для Garry's Mod с открытым исходным кодом и унифицированными подсистемами для разработки аддонов:

- **VGUI** — набор компонентов с темами (`TeraLibWindow`, `TeraLibColorableButton`, `TeraLibSwitch`, `TeraLibSlider`, `TeraLibListView`, …) и общей цветовой темой, которую игрок настраивает в окне настроек: один цвет текста для всех компонентов и подсветка при наведении, сохраняющая оттенок покрашенных и выбранных элементов. Темы хранятся в локальной SQLite игрока через обёртку над БД.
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

- [API.md](API.md) — полный справочник API
- [LOGGER_GUIDE.md](LOGGER_GUIDE.md) — когда использовать какой уровень логов

## Ссылки

- Steam Workshop — https://steamcommunity.com/sharedfiles/filedetails/?id=3013984464
- Хотите помочь с переводом документации? Пишите: bite.a.tear@gmail.com
