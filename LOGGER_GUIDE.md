# TeraLib Logger — руководство по использованию

Справочник методов — в [API.md](API.md#logger).

## Уровни логирования и когда их использовать

### 🔍 DEBUG (Уровень 1)
**Когда использовать:**
- Детальная отладочная информация для разработки
- Вывод SQL запросов перед выполнением
- Внутренние состояния объектов
- Трассировка выполнения сложной логики

**Примеры из кода:**
```lua
TeraLib.logger:Debug( 'DB:MySQL', 'Failed query SQL: %s', query )
TeraLib.logger:Debug( 'MyAddon', 'Player state: %s, position: %s', state, pos )
```

**Когда НЕ использовать:**
- В production коде по умолчанию (слишком много шума)
- Для важных событий, которые должны быть видны всегда

---

### ℹ️ INFO (Уровень 2) - **По умолчанию**
**Когда использовать:**
- Успешные подключения к БД
- Инициализация модулей
- Загрузка конфигураций
- Важные этапы работы приложения
- Успешное завершение операций

**Примеры из кода:**
```lua
TeraLib.logger:Info( 'DB:SQLite', 'SQLite is always ready' )
TeraLib.logger:Info( 'DB:MySQL', 'Connection established. Instance: %s', hostInfo )
TeraLib.logger:Info( 'MyAddon', 'Configuration loaded: %d items', count )
```

**Когда НЕ использовать:**
- Для ошибок или предупреждений
- Для слишком частых событий (каждый тик)

---

### ⚠️ WARN (Уровень 3)
**Когда использовать:**
- Retry попытки при временных сбоях
- Использование deprecated функций
- Потенциальные проблемы, которые не критичны
- Неоптимальное использование API
- Недостаточно аргументов, но есть fallback

**Примеры из кода:**
```lua
TeraLib.logger:Warn( 'DB:MySQL', 'Query failed (attempt %d/%d), retrying in %.1fs: %s', attempts, MAX_RETRIES, retryTime, err )
TeraLib.logger:Warn( 'DB:MySQL', 'QuerySync called! This may freeze your server!' )
TeraLib.logger:Warn( 'DB', 'BuildQuery: Not enough arguments for placeholders! Expected %d, got %d', amount, #args )
```

**Когда НЕ использовать:**
- Для нормальной работы (используй INFO)
- Для критических ошибок (используй ERROR/FATAL)

---

### ❌ ERROR (Уровень 4)
**Когда использовать:**
- Ошибки выполнения запросов к БД
- Неудачные попытки подключения
- Ошибки валидации данных
- Исключения, которые обработаны, но важны
- Ошибки, после которых работа может продолжаться

**Примеры из кода:**
```lua
TeraLib.logger:Error( 'DB:MySQL', 'Connection failed: %s', data )
TeraLib.logger:Error( 'DB:MySQL', 'Query failed after %d attempts: %s\nSQL: %s', attempts, err, query )
TeraLib.logger:Error( 'DB:SQLite', 'Query failed to execute: %s', errorMsg )
```

**Особенности:**
- Автоматически выводит stack trace

**Когда НЕ использовать:**
- Для предупреждений (используй WARN)
- Для критических ошибок, после которых работа невозможна (используй FATAL)

---

### 💀 FATAL (Уровень 5)
**Когда использовать:**
- Критические ошибки, после которых работа невозможна
- Отсутствие необходимых драйверов/модулей
- Невозможность инициализации системы
- Критические ошибки конфигурации

**Примеры из кода:**
```lua
TeraLib.logger:Fatal( 'DB', 'No SQL driver connected. How did you even do that?' )
TeraLib.logger:Fatal( 'MyAddon', 'Required dependency not found: %s', dependency )
```

**Особенности:**
- Автоматически выводит stack trace
- Должен использоваться перед `error()` или вместо него
- После FATAL обычно следует прекращение работы модуля

---

## Настройка уровня логирования

### Установка минимального уровня
```lua
-- Показывать всё, включая DEBUG
TeraLib.logger:SetMinLevel( TeraLib.logger.levels.DEBUG )

-- Только важная информация (по умолчанию)
TeraLib.logger:SetMinLevel( TeraLib.logger.levels.INFO )

-- Только предупреждения и ошибки
TeraLib.logger:SetMinLevel( TeraLib.logger.levels.WARN )

-- Только ошибки
TeraLib.logger:SetMinLevel( TeraLib.logger.levels.ERROR )
```

### Рекомендации по окружениям

**Development (разработка):**
```lua
TeraLib.logger:SetMinLevel( TeraLib.logger.levels.DEBUG )
```
- Видны все детали для отладки
- Можно отследить SQL запросы
- Легко найти проблемы

**Staging (тестирование):**
```lua
TeraLib.logger:SetMinLevel( TeraLib.logger.levels.INFO )
```
- Баланс между информативностью и читаемостью
- Видны важные события и ошибки
- Не захламлен отладочной информацией

**Production (боевой сервер):**
```lua
TeraLib.logger:SetMinLevel( TeraLib.logger.levels.WARN )
```
- Только важные предупреждения и ошибки
- Минимальная нагрузка на консоль
- Легко заметить проблемы

---

## Категории логирования

Используй осмысленные категории для группировки логов:

- `'DB'` - общие события БД
- `'DB:MySQL'` - специфичные для MySQL
- `'DB:SQLite'` - специфичные для SQLite
- `'MyAddon'` - твой аддон
- `'MyAddon:Combat'` - подсистема боя
- `'MyAddon:Economy'` - подсистема экономики

**Преимущества:**
- Легко фильтровать логи по категориям
- Понятно, откуда пришло сообщение
- Можно добавить фильтрацию по категориям в будущем

---

## Примеры использования

### Пример 1: Обработка ошибок с retry
```lua
function MyDB:SavePlayer( ply, data )
	self:KAQuery( 'UPDATE players SET data = ? WHERE steamid = ?', { data, ply:SteamID() }, function( results, err )
		if err then
			-- ERROR уровень, т.к. это ошибка, но KAQuery уже попытался retry
			TeraLib.logger:Error( 'MyAddon:DB', 'Failed to save player %s: %s', ply:Nick(), err )
			return
		end

		-- INFO уровень для успешного сохранения
		TeraLib.logger:Info( 'MyAddon:DB', 'Player %s saved successfully', ply:Nick() )
	end )
end
```

### Пример 2: Инициализация модуля
```lua
function MyAddon:Initialize()
	TeraLib.logger:Info( 'MyAddon', 'Initializing...' )

	if not self:LoadConfig() then
		TeraLib.logger:Fatal( 'MyAddon', 'Failed to load configuration file' )
		return false
	end

	TeraLib.logger:Info( 'MyAddon', 'Configuration loaded: %d settings', table.Count( self.Config ) )

	if self.Config.DebugMode then
		TeraLib.logger:SetMinLevel( TeraLib.logger.levels.DEBUG )
		TeraLib.logger:Warn( 'MyAddon', 'Debug mode enabled - performance may be affected' )
	end

	TeraLib.logger:Info( 'MyAddon', 'Initialization complete' )
	return true
end
```

### Пример 3: Deprecated функция
```lua
function MyAddon:OldFunction()
	TeraLib.logger:Warn( 'MyAddon', 'OldFunction() is deprecated, use NewFunction() instead' )
	debug.Trace() -- Показать, откуда вызвали

	return self:NewFunction()
end
```

---

## Формат вывода

```
[TeraLib] 12:34:56: DB:MySQL [ERROR]: Connection failed: ...
```

---

## Цветовая схема в консоли

- **DEBUG**: Серый (150, 150, 150) - незаметный
- **INFO**: Голубой (100, 200, 255) - приятный для глаз
- **WARN**: Жёлтый (255, 200, 0) - привлекает внимание
- **ERROR**: Светло-красный (255, 100, 100) - явная проблема
- **FATAL**: Ярко-красный (255, 0, 0) - критическая проблема

---

## Производительность

**Важно:** Логирование имеет минимальную стоимость, но:

1. DEBUG логи могут создавать много вывода - используй только при разработке
2. Форматирование строк происходит только если уровень достаточный
3. В production используй WARN или выше для минимальной нагрузки
4. Аргументы вызова вычисляются всегда, даже если сообщение отфильтровано

**Плохо:**
```lua
-- Форматирование происходит всегда, даже если не выведется
local msg = string.format( 'Complex data: %s', util.TableToJSON( bigTable ) )
TeraLib.logger:Debug( 'MyAddon', msg )
```

**Лучше:**
```lua
-- string.format пропускается, если DEBUG выключен, но util.TableToJSON всё равно выполнится
TeraLib.logger:Debug( 'MyAddon', 'Complex data: %s', util.TableToJSON( bigTable ) )
```

**Хорошо (для тяжёлых аргументов):**
```lua
-- Тяжёлый аргумент вычисляется только если DEBUG включен
if TeraLib.logger.minLevel <= TeraLib.logger.levels.DEBUG then
	TeraLib.logger:Debug( 'MyAddon', 'Complex data: %s', util.TableToJSON( bigTable ) )
end
```
