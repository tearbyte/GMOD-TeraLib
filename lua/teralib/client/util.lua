
TeraLib.util = TeraLib.util or {}

local BASE_SCREEN_HEIGHT = 1080
local BASE_SCREEN_WIDTH = 1920
local BASE_CENTER_X = BASE_SCREEN_WIDTH * 0.5
local BASE_CENTER_Y = BASE_SCREEN_HEIGHT * 0.5
local MAX_COLOR_COMPONENT = 255

local SECONDS_IN_MINUTE = 60
local SECONDS_IN_HOUR = SECONDS_IN_MINUTE * 60
local SECONDS_IN_DAY = SECONDS_IN_HOUR * 24
local SECONDS_IN_MONTH = SECONDS_IN_DAY * 30
local SECONDS_IN_YEAR = SECONDS_IN_DAY * 365

local TIME_UNIT_PREFIX = 'TeraLib.Time.'
local DEFAULT_TIME_UNITS = 2

-- Порядок важен: от старшей единицы к младшей
local TIME_UNITS = {
	{ key = 'Year', seconds = SECONDS_IN_YEAR },
	{ key = 'Month', seconds = SECONDS_IN_MONTH },
	{ key = 'Day', seconds = SECONDS_IN_DAY },
	{ key = 'Hour', seconds = SECONDS_IN_HOUR },
	{ key = 'Minute', seconds = SECONDS_IN_MINUTE },
	{ key = 'Second', seconds = 1 },
}

local scaleH, scaleW = ScrH() / BASE_SCREEN_HEIGHT, ScrW() / BASE_SCREEN_WIDTH

hook.Add( 'OnScreenSizeChanged', 'TeraLib.util.UpdateScreenSize', function()

	scaleH, scaleW = ScrH() / BASE_SCREEN_HEIGHT, ScrW() / BASE_SCREEN_WIDTH

	TeraLib.util.centerX = TeraLib.util.ScrW( BASE_CENTER_X )
	TeraLib.util.centerY = TeraLib.util.ScrH( BASE_CENTER_Y )

	hook.Run( 'TeraLib.vgui.Reload' )

end )

function TeraLib.util.ScrH( height )
	return height * scaleH
end

function TeraLib.util.ScrW( width )
	return width * scaleW
end

TeraLib.util.centerX = TeraLib.util.ScrW( BASE_CENTER_X )
TeraLib.util.centerY = TeraLib.util.ScrH( BASE_CENTER_Y )

local wordsCache = {}

function TeraLib.util.WrapText( text, maxWidth, font )

	surface.SetFont( font )

	wordsCache[ font ] = wordsCache[ font ] or {}
	local cache = wordsCache[ font ]

	local space = cache[ ' ' ]
	if not space then
		space = surface.GetTextSize( ' ' )
		cache[ ' ' ] = space
	end

	local lines = {}

	for paragraph in string.gmatch( text .. '\n', '(.-)\n' ) do
		if paragraph == '' then
			lines[ #lines + 1 ] = ''
			continue
		end

		local line, lineN, lineW = {}, 0, 0

		for word in string.gmatch( paragraph, '%S+' ) do
			local w = cache[ word ]
			if not w then
				w = surface.GetTextSize( word )
				cache[ word ] = w
			end

			if lineN == 0 then
				line[ 1 ] = word
				lineN = 1
				lineW = w
			elseif lineW + space + w <= maxWidth then
				lineN = lineN + 1
				line[ lineN ] = word
				lineW = lineW + space + w
			else
				lines[ #lines + 1 ] = table.concat( line, ' ', 1, lineN )
				line[ 1 ] = word
				lineN = 1
				lineW = w
			end
		end

		if lineN == 0 then continue end
		lines[ #lines + 1 ] = table.concat( line, ' ', 1, lineN )
	end

	return lines

end

function TeraLib.util.ClearWrapCache( font )

	if not font then
		wordsCache = {}
		return
	end

	wordsCache[ font ] = nil

end

function TeraLib.util.InvertColor( color )
	return Color( MAX_COLOR_COMPONENT - color.r, MAX_COLOR_COMPONENT - color.g, MAX_COLOR_COMPONENT - color.b )
end

function TeraLib.util.HoverColor( color )

	local app = TeraLib.vgui.appearance
	return Color(
		math.Clamp( color.r + app.buttonHover.r - app.button.r, 0, MAX_COLOR_COMPONENT ),
		math.Clamp( color.g + app.buttonHover.g - app.button.g, 0, MAX_COLOR_COMPONENT ),
		math.Clamp( color.b + app.buttonHover.b - app.button.b, 0, MAX_COLOR_COMPONENT ),
		color.a
	)

end

local function timeUnitPhrase( unit, value )
	return value .. ' ' .. TeraLib.lang.GetPhrase( TIME_UNIT_PREFIX .. unit.key .. '.' .. TeraLib.lang.GetPluralForm( value ) )
end

-- Форматирует время в секундах в строку вида '2 часа 15 минут'
-- maxUnits ограничивает количество выводимых единиц (по умолчанию 2)
function TeraLib.util.FormatTime( seconds, maxUnits )

	seconds = math.floor( seconds )
	maxUnits = maxUnits or DEFAULT_TIME_UNITS

	local parts, count = {}, 0

	for _, unit in ipairs( TIME_UNITS ) do
		if count >= maxUnits then break end

		local value = math.floor( seconds / unit.seconds )
		if value <= 0 then continue end

		seconds = seconds - value * unit.seconds
		count = count + 1
		parts[ count ] = timeUnitPhrase( unit, value )
	end

	if count == 0 then
		return timeUnitPhrase( TIME_UNITS[ #TIME_UNITS ], 0 )
	end

	return table.concat( parts, ' ' )

end

TeraLib.SetReady( 'util' )
