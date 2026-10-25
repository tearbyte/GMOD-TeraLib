
# TeraLib Util and Draw — usage guide

[Русская версия](#русская-версия)

The reference is in [API.md](API.md#util) and [API.md](API.md#draw).

## Sizes for any resolution

Design the GUI for 1920×1080 and convert every size:

```lua
local PADDING = 5
local ROW_HEIGHT = 24

local pad = TeraLib.util.ScrW( PADDING ) -- horizontal sizes and paddings
local rowHeight = TeraLib.util.ScrH( ROW_HEIGHT ) -- vertical sizes
```

- Keep the base values as constants and convert them **when the GUI is built**, not at file load: a resolution change recalculates `TeraLib.util` and reloads the GUI, so the panels are rebuilt with the new sizes.
- TeraLib components already take most sizes in base units (`ListView` column widths, for example) — check the reference before converting twice.

## Wrapping text

`TeraLib.util.WrapText( text, maxWidth, font )` splits a text into lines that fit `maxWidth`, keeping `\n`. Word widths are cached per font, but wrapping a long text every frame is still expensive. Wrap again only when the size changes:

```lua
function panel:Paint( w, h )

	if self.wrappedWidth ~= w then
		self.wrappedWidth = w
		self.lines = TeraLib.util.WrapText( self.text, w, TeraLib.vgui.DEFAULT_FONT )
	end

	draw.DrawCalculatedMultilineText( self.lines, TeraLib.vgui.DEFAULT_FONT, 0, 0 )

end
```

`draw.DrawMultilineText` wraps and draws in one call — fine for a text drawn once, not for `Paint`.

If you change the font itself (create it again with another size), clear its cache with `TeraLib.util.ClearWrapCache( font )`.

## Colors

- `draw.DrawCalculatedMultilineText` uses the `text` color of the theme by default — pass a color only when the text has to differ.
- `TeraLib.util.HoverColor( color )` gives the hover version of any color: the color shifted as `buttonHover` of the theme is shifted from `button`. Use it for your own hovered elements, so they react like the TeraLib components and keep their tint:

```lua
function row:Paint( w, h )

	local color = self.isForbidden and TeraLib.vgui.appearance.switchOff or TeraLib.vgui.appearance.surface
	if self:IsHovered() then color = TeraLib.util.HoverColor( color ) end

	draw.RoundedBox( 0, 0, 0, w, h, color )

end
```

`HoverColor` makes a new `Color` per call — call it only for the hovered element, as above, not for every element every frame.

- `TeraLib.util.InvertColor( color )` is the negative of a color, handy for a text on a custom background.

## Pitfalls

- **`TeraLib.util` is client only.** Shared files must not call it at load.
- **Don't cache converted sizes in file-level constants.** Constants are the base values, the converted ones live in the build function.
- **Wrap once per size,** not per frame.

---

# Русская версия

Справочник — в [API.md](API.md#util-1) и [API.md](API.md#draw-1).

## Размеры для любого разрешения

Проектируйте GUI под 1920×1080 и пересчитывайте каждый размер:

```lua
local PADDING = 5
local ROW_HEIGHT = 24

local pad = TeraLib.util.ScrW( PADDING ) -- горизонтальные размеры и отступы
local rowHeight = TeraLib.util.ScrH( ROW_HEIGHT ) -- вертикальные размеры
```

- Храните базовые значения в константах и пересчитывайте их **при построении GUI**, а не при загрузке файла: смена разрешения пересчитывает `TeraLib.util` и перезагружает GUI, и панели строятся заново с новыми размерами.
- Компоненты TeraLib сами принимают многие размеры в базовых единицах (например, ширину колонок `ListView`) — проверьте справочник, чтобы не пересчитать дважды.

## Перенос текста

`TeraLib.util.WrapText( text, maxWidth, font )` разбивает текст на строки, помещающиеся в `maxWidth`, с учётом `\n`. Ширины слов кэшируются по шрифту, но переносить длинный текст каждый кадр всё равно дорого. Переносите заново только при изменении размера:

```lua
function panel:Paint( w, h )

	if self.wrappedWidth ~= w then
		self.wrappedWidth = w
		self.lines = TeraLib.util.WrapText( self.text, w, TeraLib.vgui.DEFAULT_FONT )
	end

	draw.DrawCalculatedMultilineText( self.lines, TeraLib.vgui.DEFAULT_FONT, 0, 0 )

end
```

`draw.DrawMultilineText` переносит и рисует за один вызов — годится для текста, который рисуется один раз, но не для `Paint`.

Если меняете сам шрифт (создаёте его заново с другим размером), сбросьте его кэш через `TeraLib.util.ClearWrapCache( font )`.

## Цвета

- `draw.DrawCalculatedMultilineText` по умолчанию берёт цвет `text` темы — передавайте цвет, только если текст должен отличаться.
- `TeraLib.util.HoverColor( color )` даёт цвет при наведении для любого цвета: исходный цвет, сдвинутый так же, как `buttonHover` темы сдвинут от `button`. Используйте его для своих элементов с подсветкой, чтобы они реагировали как компоненты TeraLib и сохраняли свой оттенок:

```lua
function row:Paint( w, h )

	local color = self.isForbidden and TeraLib.vgui.appearance.switchOff or TeraLib.vgui.appearance.surface
	if self:IsHovered() then color = TeraLib.util.HoverColor( color ) end

	draw.RoundedBox( 0, 0, 0, w, h, color )

end
```

`HoverColor` создаёт новый `Color` на каждый вызов — вызывайте его только для элемента под курсором, как выше, а не для каждого элемента каждый кадр.

- `TeraLib.util.InvertColor( color )` — негатив цвета, удобно для текста на своём фоне.

## Подводные камни

- **`TeraLib.util` есть только на клиенте.** Общие файлы не должны вызывать его при загрузке.
- **Не кэшируйте пересчитанные размеры в константах файла.** Константы — это базовые значения, пересчитанные живут в функции построения.
- **Переносите текст один раз на размер,** а не каждый кадр.
