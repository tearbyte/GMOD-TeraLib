
# TeraLib Core — usage guide

[Русская версия](#русская-версия)

The reference is in [API.md](API.md#core).

## How TeraLib loads

The loader `lua/autorun/!!!___teralib_init.lua` has a prefix that puts it before every other autorun file. By the time your addon's autorun file runs, the whole library — the localization included — is already loaded.

That gives two rules:

- **TeraLib missing now means it isn't installed.** Checking `TeraLib` in your autorun file is reliable.
- **Ready hooks have already run.** A plain `hook.Add( 'TeraLib.Loaded', ... )` misses them, use `TeraLib.OnReady`.

## A loader for your addon

```lua
local ROOT = 'my_addon/'
local SHARED_FILES = { 'init.lua', 'lang.lua' }
local SERVER_FILES = { 'server/data.lua', 'server/net.lua' }
local CLIENT_FILES = { 'client/menu.lua' }

if SERVER then

	for _, name in ipairs( SHARED_FILES ) do
		AddCSLuaFile( ROOT .. name )
	end

	for _, name in ipairs( CLIENT_FILES ) do
		AddCSLuaFile( ROOT .. name )
	end

end

-- TeraLib loads before every other autorun file, so if it's missing now, it's not installed
if not TeraLib then return end

TeraLib.OnReady( 'loaded', 'MyAddon.Init', function()

	for _, name in ipairs( SHARED_FILES ) do
		include( ROOT .. name )
	end

	for _, name in ipairs( SERVER and SERVER_FILES or CLIENT_FILES ) do
		include( ROOT .. name )
	end

end )
```

Send the client files with `AddCSLuaFile` before the TeraLib check: then a missing TeraLib on the server is the only reason for the addon not to work, not missing files on the clients.

## Phases

| Phase | Use it for |
|---|---|
| `loaded` | Including your files, registering phrases |
| `lang` | Code that needs the built-in translations only |
| `db` | Registering `DefaultDB` |
| `util` | Client code that needs `TeraLib.util` (screen scaling) |
| `vgui` | Building your GUI: windows, settings tabs |

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Menu', function()
	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'MyAddon.Title' ), buildMenu() )
end )
```

The `id` is the `hook.Add` identifier: one id — one subscription, calling `OnReady` again with the same id replaces the function.

### `vgui` repeats

The `vgui` phase is reached again after every GUI reload: a theme change, a language change, a resolution change, `teralib_reload_gui`. The TeraLib windows are removed then, so build your GUI **inside** the `vgui` subscription, not once.

### Data isn't ready in `loaded`

`loaded` is reached while the autorun files run, before the map entities exist and before other addons have registered everything. Load data and query databases on `InitPostEntity` (see the [DB guide](DB_GUIDE.md)).

## `IsReady`

`TeraLib.IsReady( phase )` tells whether a phase is reached. Handy when an event can come both before and after the phase:

```lua
-- The server sent the access: build the menu now if the GUI exists, the vgui subscription builds it otherwise
net.Receive( 'MyAddon.Access', function()
	MyAddon.access = net.ReadBool()
	if TeraLib.IsReady( 'vgui' ) then MyAddon.BuildMenu() end
end )
```

## Pitfalls

- **Autorefresh.** Saving a file that calls `OnReady` runs it again, and an already reached phase calls `fn` right away. Settings tabs get duplicated until `teralib_reload_gui`.
- **Don't rename the loader** of TeraLib without the prefix, other addons depend on the load order.
- **Two copies of TeraLib.** A Workshop copy and a local folder load both, and the second one replaces the `TeraLib` table. On a listen server TeraLib doesn't call `resource.AddWorkshop`, so a local development copy isn't replaced by the Workshop one.

---

# Русская версия

Справочник — в [API.md](API.md#core-1).

## Как загружается TeraLib

У загрузчика `lua/autorun/!!!___teralib_init.lua` префикс, который ставит его раньше всех остальных autorun-файлов. Когда выполняется autorun-файл вашего аддона, вся библиотека, включая локализацию, уже загружена.

Отсюда два правила:

- **Если `TeraLib` сейчас нет — она не установлена.** Проверка `TeraLib` в вашем autorun-файле надёжна.
- **Ready-хуки уже отработали.** Обычный `hook.Add( 'TeraLib.Loaded', ... )` их пропустит, используйте `TeraLib.OnReady`.

## Загрузчик для своего аддона

```lua
local ROOT = 'my_addon/'
local SHARED_FILES = { 'init.lua', 'lang.lua' }
local SERVER_FILES = { 'server/data.lua', 'server/net.lua' }
local CLIENT_FILES = { 'client/menu.lua' }

if SERVER then

	for _, name in ipairs( SHARED_FILES ) do
		AddCSLuaFile( ROOT .. name )
	end

	for _, name in ipairs( CLIENT_FILES ) do
		AddCSLuaFile( ROOT .. name )
	end

end

-- TeraLib грузится раньше всех autorun-файлов: если её нет сейчас, она не установлена
if not TeraLib then return end

TeraLib.OnReady( 'loaded', 'MyAddon.Init', function()

	for _, name in ipairs( SHARED_FILES ) do
		include( ROOT .. name )
	end

	for _, name in ipairs( SERVER and SERVER_FILES or CLIENT_FILES ) do
		include( ROOT .. name )
	end

end )
```

Отправляйте клиентские файлы через `AddCSLuaFile` до проверки TeraLib: тогда единственной причиной, по которой аддон не работает, будет отсутствие TeraLib на сервере, а не недостающие файлы у клиентов.

## Фазы

| Фаза | Для чего |
|---|---|
| `loaded` | Подключение своих файлов, регистрация фраз |
| `lang` | Код, которому нужны только встроенные переводы |
| `db` | Регистрация `DefaultDB` |
| `util` | Клиентский код, которому нужен `TeraLib.util` (масштаб экрана) |
| `vgui` | Построение своего GUI: окна, вкладки настроек |

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Menu', function()
	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'MyAddon.Title' ), buildMenu() )
end )
```

`id` — идентификатор `hook.Add`: один id — одна подписка, повторный `OnReady` с тем же id заменяет функцию.

### `vgui` повторяется

Фаза `vgui` достигается заново после каждой перезагрузки GUI: смена темы, языка, разрешения, `teralib_reload_gui`. Окна TeraLib при этом удаляются, поэтому стройте свой GUI **внутри** подписки на `vgui`, а не один раз.

### В `loaded` данные ещё не готовы

`loaded` достигается, пока выполняются autorun-файлы: ещё нет сущностей карты, а другие аддоны могли не всё зарегистрировать. Загружайте данные и обращайтесь к БД на `InitPostEntity` (см. [гайд по БД](DB_GUIDE.md#русская-версия)).

## `IsReady`

`TeraLib.IsReady( phase )` говорит, достигнута ли фаза. Пригодится, когда событие может прийти и до, и после фазы:

```lua
-- Сервер прислал доступ: если GUI уже есть, строим меню сейчас, иначе его построит подписка на vgui
net.Receive( 'MyAddon.Access', function()
	MyAddon.access = net.ReadBool()
	if TeraLib.IsReady( 'vgui' ) then MyAddon.BuildMenu() end
end )
```

## Подводные камни

- **Autorefresh.** Сохранение файла с вызовом `OnReady` выполняет его заново, а уже пройденная фаза сразу вызывает `fn`. Вкладки настроек дублируются до `teralib_reload_gui`.
- **Не переименовывайте загрузчик** TeraLib без префикса, от порядка загрузки зависят другие аддоны.
- **Две копии TeraLib.** Workshop-копия и локальная папка грузятся обе, и вторая подменяет таблицу `TeraLib`. На listen-сервере TeraLib не вызывает `resource.AddWorkshop`, так что локальная копия для разработки не подменяется Workshop-версией.
