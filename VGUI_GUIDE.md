
# TeraLib VGUI and Enums — usage guide

[Русская версия](#русская-версия)

The reference is in [API.md](API.md#vgui) and [API.md](API.md#enums).

## Creating components

Every component is created by a wrapper that takes one data table:

```lua
local button = TeraLib.vgui.ColorableButton( {
	parent = panel,
	dock = TOP,
	size = { x = 0, y = rowHeight },
	dockMargin = { 0, 0, 0, pad },
	text = TeraLib.lang.GetPhrase( 'MyAddon.Save' ),
	DoClick = function() MyAddon.Save() end,
} )
```

- `dock`, `dockMargin`, `dockPadding`, `size` and `pos` work the same in every component.
- **Dock order matters:** create `TOP`, `BOTTOM` and side docks before `FILL` ones, otherwise `FILL` takes the space first.
- Stock Derma panels mix with TeraLib ones freely; give them the theme colors in `Paint`.

## Build in the `vgui` phase

The GUI is rebuilt on a theme change, a language change, a resolution change and `teralib_reload_gui`. Every `TeraLibWindow` is removed then, and the `vgui` phase is reached again. Build your windows and settings tabs inside the subscription:

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Menu', function()
	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'MyAddon.Title' ), MyAddon.BuildMenu(), 'icon16/cog.png' )
end )
```

`Panel:Remove()` takes effect at the end of the frame. During a reload the old panels are still valid when the `vgui` phase runs, so `IsValid( oldPanel )` can't tell whether the GUI was rebuilt. Remember the settings window your tab was added to instead:

```lua
local menuSettings

TeraLib.OnReady( 'vgui', 'MyAddon.Menu', function()

	if menuSettings == TeraLib.vgui.settings then return end

	menuSettings = TeraLib.vgui.settings
	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'MyAddon.Title' ), MyAddon.BuildMenu() )

end )
```

TeraLib can't remove a settings tab: to hide one (for example, the access was taken away), run `hook.Run( 'TeraLib.vgui.Reload' )` and don't add it in the next `vgui` phase.

## Windows

`TeraLib.vgui.Window( data )` returns the **workspace** — put the content there. `:Show()`, `:Hide()` and `:Remove()` of the workspace control the window.

```lua
local workspace

local function open()

	-- The window is removed on a GUI reload, so it's built again on the next open
	if not IsValid( workspace ) then
		workspace = TeraLib.vgui.Window( { text = 'My addon', size = { x = TeraLib.util.ScrW( 800 ), y = TeraLib.util.ScrH( 600 ) }, center = true } )
		MyAddon.FillWindow( workspace )
	end

	workspace:Show()

end
```

Windows are created hidden: `Show()` plays the open animation, the close button hides the window without removing it.

## Theme colors

- **Read colors from `TeraLib.vgui.appearance` when drawing,** don't copy them: the editor changes the color objects, and a reload replaces them.
- **Text needs nothing:** Label, buttons, ListView, ComboBox and TextEntry use the `text` color of the theme. `SetTextColor` still overrides it for a single label.
- **A custom background (`color`) inverts the text** of ComboBox, ListView and TextEntry — pass `textColor` (ListView) when the inversion doesn't fit.
- **Hover with `TeraLib.util.HoverColor`** in your own `Paint`, so your elements react like the components (see the [Util guide](UTIL_GUIDE.md)).
- **Tabs of `PropertySheetVertical` don't need a background:** the canvas draws the darker `background` under the title. `SetPaintBackground( false )` on your tab panels is enough.

## Picking a component

| Need | Component | Notes |
|---|---|---|
| Text | `Label` | `alignment` 1–9 like the numpad |
| A button | `ColorableButton` | `fractionOnHover` animates it, `select = true` marks it as chosen, `icon` adds an icon |
| On/off | `Switch` | `OnToggle( self, active )`; setting `switch.active` directly doesn't call it — handy to revert a switch |
| A number from a set | `Slider` | `values` — only the given values, `integer = true` — every integer from `min` to `max`, without them — smooth with `decimals` |
| A choice from a list | `ComboBox` | `options = { { name, data } }`, `OnSelect( self, index, value, data )` |
| Text input | `TextEntry` | `OnUpdate` runs on every character |
| A table | `ListView` | Override `Paint` of a line for your own row colors, `OnMousePressed` of a line for your own clicks |
| A scrolled list of panels | `ScrollPanel` | Add the children with `scroll:AddItem( panel )` |
| A collapsible group | `Category` | Put the children into `category:GetContents()` docked to `TOP`, the height follows them |
| Tabs | `PropertySheetVertical` | `SetSheets` / `AddSheets`, `OpenPage` by index or name |
| A window | `Window` | Returns the workspace |

A slider with the allowed values only:

```lua
TeraLib.vgui.Slider( {
	parent = panel,
	dock = TOP,
	size = { x = 0, y = rowHeight },
	values = { 0, 1, 3 }, -- three positions, the third one is 3
	value = currentSkin,
	OnChange = function( _, value ) RunConsoleCommand( 'cl_playerskin', value ) end,
} )
```

## Enums

Global constants of the client, used by the components:

- `BASIC`, `TRANSPARENT` — filled or outlined buttons (`buttonStyle`);
- `FILL_SOLID`, `FILL_BLOCKS` — solid or Windows XP like block fill (`fillStyle`);
- `LEFTTORIGHT`, `SIDETOCENTER`, `CENTERTOSIDE`, `DOWNTOTOP` — `fractionType` 1–4 (5, the running stripe, has no constant);
- `ZEROTOFULL`, `SHUTTER`, `TVLIKE` — window animations (`anim`);
- `BOX`, `SQUARE`, `ROUND` — switch types 1–3.

Use the constants instead of the numbers, and the code stays readable.

## Your own components

```lua
local PANEL = {}

function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )
	if data.color then self.color = data.color end

end

function PANEL:Paint( w, h )
	draw.RoundedBox( 0, 0, 0, w, h, self.color or TeraLib.vgui.appearance.surface )
end

vgui.Register( 'MyAddonCard', PANEL, 'DPanel' )
```

- Parse the common fields with `TeraLib.vgui.ApplyBaseData`.
- Call base methods through `baseclass.Get( 'BaseName' )`, not `self.BaseClass`: in panels inheriting yours it points to the wrong class.
- For a `DLabel` based component take the theme text in `UpdateColours`: `self:SetTextStyleColor( TeraLib.vgui.appearance.text )`.

---

# Русская версия

Справочник — в [API.md](API.md#vgui-1) и [API.md](API.md#enums-1).

## Создание компонентов

Каждый компонент создаётся обёрткой, которая принимает одну таблицу данных:

```lua
local button = TeraLib.vgui.ColorableButton( {
	parent = panel,
	dock = TOP,
	size = { x = 0, y = rowHeight },
	dockMargin = { 0, 0, 0, pad },
	text = TeraLib.lang.GetPhrase( 'MyAddon.Save' ),
	DoClick = function() MyAddon.Save() end,
} )
```

- `dock`, `dockMargin`, `dockPadding`, `size` и `pos` работают одинаково во всех компонентах.
- **Порядок стыковки важен:** создавайте `TOP`, `BOTTOM` и боковые элементы раньше `FILL`, иначе `FILL` займёт место первым.
- Стандартные панели Derma свободно смешиваются с панелями TeraLib; задавайте им цвета темы в `Paint`.

## Стройте в фазе `vgui`

GUI пересобирается при смене темы, языка, разрешения и по `teralib_reload_gui`. Все `TeraLibWindow` при этом удаляются, а фаза `vgui` достигается заново. Стройте свои окна и вкладки настроек внутри подписки:

```lua
TeraLib.OnReady( 'vgui', 'MyAddon.Menu', function()
	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'MyAddon.Title' ), MyAddon.BuildMenu(), 'icon16/cog.png' )
end )
```

`Panel:Remove()` срабатывает в конце кадра. Во время перезагрузки старые панели ещё валидны, когда выполняется фаза `vgui`, поэтому `IsValid( oldPanel )` не скажет, пересобран ли GUI. Вместо этого запоминайте окно настроек, в которое добавлена вкладка:

```lua
local menuSettings

TeraLib.OnReady( 'vgui', 'MyAddon.Menu', function()

	if menuSettings == TeraLib.vgui.settings then return end

	menuSettings = TeraLib.vgui.settings
	TeraLib.vgui.settings:AddCategory( TeraLib.lang.GetPhrase( 'MyAddon.Title' ), MyAddon.BuildMenu() )

end )
```

TeraLib не умеет удалять вкладку настроек: чтобы скрыть её (например, у игрока отобрали доступ), вызовите `hook.Run( 'TeraLib.vgui.Reload' )` и не добавляйте её в следующей фазе `vgui`.

## Окна

`TeraLib.vgui.Window( data )` возвращает **workspace** — содержимое кладите туда. `:Show()`, `:Hide()` и `:Remove()` у workspace управляют окном.

```lua
local workspace

local function open()

	-- Окно удаляется при перезагрузке GUI, поэтому при следующем открытии строится заново
	if not IsValid( workspace ) then
		workspace = TeraLib.vgui.Window( { text = 'My addon', size = { x = TeraLib.util.ScrW( 800 ), y = TeraLib.util.ScrH( 600 ) }, center = true } )
		MyAddon.FillWindow( workspace )
	end

	workspace:Show()

end
```

Окна создаются скрытыми: `Show()` проигрывает анимацию открытия, кнопка закрытия скрывает окно, не удаляя его.

## Цвета темы

- **Берите цвета из `TeraLib.vgui.appearance` в момент отрисовки,** не копируйте их: редактор меняет объекты цветов, а перезагрузка заменяет их.
- **Для текста ничего не нужно:** Label, кнопки, ListView, ComboBox и TextEntry берут цвет `text` темы. `SetTextColor` по-прежнему перекрывает его для отдельной метки.
- **Свой фон (`color`) инвертирует текст** у ComboBox, ListView и TextEntry — передайте `textColor` (ListView), если инверсия не подходит.
- **Подсветку делайте через `TeraLib.util.HoverColor`** в своём `Paint`, чтобы элементы реагировали как компоненты (см. [гайд по Util](UTIL_GUIDE.md#русская-версия)).
- **Вкладкам `PropertySheetVertical` не нужен фон:** канвас сам рисует более тёмный `background` под заголовком. Достаточно `SetPaintBackground( false )` у ваших панелей-вкладок.

## Какой компонент взять

| Нужно | Компонент | Заметки |
|---|---|---|
| Текст | `Label` | `alignment` 1–9 как на нумпаде |
| Кнопка | `ColorableButton` | `fractionOnHover` анимирует её, `select = true` отмечает выбранной, `icon` добавляет иконку |
| Вкл/выкл | `Switch` | `OnToggle( self, active )`; прямое присвоение `switch.active` его не вызывает — удобно, чтобы вернуть переключатель |
| Число из набора | `Slider` | `values` — только заданные значения, `integer = true` — все целые от `min` до `max`, без них — плавно с `decimals` |
| Выбор из списка | `ComboBox` | `options = { { name, data } }`, `OnSelect( self, index, value, data )` |
| Ввод текста | `TextEntry` | `OnUpdate` срабатывает на каждый символ |
| Таблица | `ListView` | Переопределите `Paint` строки для своих цветов строк, `OnMousePressed` строки — для своих кликов |
| Прокручиваемый список панелей | `ScrollPanel` | Добавляйте дочерние панели через `scroll:AddItem( panel )` |
| Сворачиваемая группа | `Category` | Кладите дочерние панели в `category:GetContents()` с `Dock( TOP )`, высота подстроится под них |
| Вкладки | `PropertySheetVertical` | `SetSheets` / `AddSheets`, `OpenPage` по индексу или названию |
| Окно | `Window` | Возвращает workspace |

Ползунок только по разрешённым значениям:

```lua
TeraLib.vgui.Slider( {
	parent = panel,
	dock = TOP,
	size = { x = 0, y = rowHeight },
	values = { 0, 1, 3 }, -- три позиции, третья — это 3
	value = currentSkin,
	OnChange = function( _, value ) RunConsoleCommand( 'cl_playerskin', value ) end,
} )
```

## Enums

Глобальные константы клиента, которые используют компоненты:

- `BASIC`, `TRANSPARENT` — кнопки с заливкой или контурные (`buttonStyle`);
- `FILL_SOLID`, `FILL_BLOCKS` — сплошная заливка или блоками, как в Windows XP (`fillStyle`);
- `LEFTTORIGHT`, `SIDETOCENTER`, `CENTERTOSIDE`, `DOWNTOTOP` — `fractionType` 1–4 (у 5, бегущей полоски, константы нет);
- `ZEROTOFULL`, `SHUTTER`, `TVLIKE` — анимации окна (`anim`);
- `BOX`, `SQUARE`, `ROUND` — типы переключателей 1–3.

Используйте константы вместо чисел — так код остаётся читаемым.

## Свои компоненты

```lua
local PANEL = {}

function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )
	if data.color then self.color = data.color end

end

function PANEL:Paint( w, h )
	draw.RoundedBox( 0, 0, 0, w, h, self.color or TeraLib.vgui.appearance.surface )
end

vgui.Register( 'MyAddonCard', PANEL, 'DPanel' )
```

- Общие поля разбирайте через `TeraLib.vgui.ApplyBaseData`.
- Вызывайте базовые методы через `baseclass.Get( 'ИмяБазы' )`, а не `self.BaseClass`: в наследниках вашей панели он указывает не на тот класс.
- В компоненте на основе `DLabel` берите текст темы в `UpdateColours`: `self:SetTextStyleColor( TeraLib.vgui.appearance.text )`.
