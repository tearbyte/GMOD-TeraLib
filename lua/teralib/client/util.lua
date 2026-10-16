TeraLib.util = TeraLib.util or {}

local BASE_SCREEN_HEIGHT = 1080
local BASE_SCREEN_WIDTH = 1920

local scrh, scrw = ScrH(), ScrW()
local mscrh, mscrw = scrh / BASE_SCREEN_HEIGHT, scrw / BASE_SCREEN_WIDTH

hook.Add( 'OnScreenSizeChanged', '__TeraLib.util.UpdateScreenSize', function()
	scrh, scrw = ScrH(), ScrW()
	mscrh, mscrw = scrh / BASE_SCREEN_HEIGHT, scrw / BASE_SCREEN_WIDTH

	TeraLib.util.CenterX = TeraLib.util.ScrW( 960 )
	TeraLib.util.CenterY = TeraLib.util.ScrH( 540 )

	-- Has to be called after sizes re-init
	hook.Run( 'TeraLib.vgui.Reload' )
end )

function TeraLib.util.ScrH( height )
	return height * mscrh
end

function TeraLib.util.ScrW( width )
	return width * mscrw
end

TeraLib.util.CenterX = TeraLib.util.ScrW( 960 )
TeraLib.util.CenterY = TeraLib.util.ScrH( 540 )

local WordsCache = {}

function TeraLib.util.WrapText( text, maxwidth, font )
    surface.SetFont( font )

    WordsCache[ font ] = WordsCache[ font ] or {}
    local cache = WordsCache[ font ]

    local space = cache[ ' ' ]
    if not space then
        space = surface.GetTextSize( ' ' )
        cache[ ' ' ] = space
    end

    local lines = {}

    -- Разбиваем текст на абзацы по символу переноса строки \n
    -- Добавляем \n в конец, чтобы паттерн корректно захватил последнюю строку
    for paragraph in string.gmatch( text .. '\n', '(.-)\n' ) do
        
        -- Если абзац пустой (например, два \n подряд), просто добавляем пустую строку
        if paragraph == "" then
            lines[ #lines + 1 ] = ""
        else
            local line, line_n, line_w = {}, 0, 0

            for word in string.gmatch( paragraph, '%S+' ) do
                local w = cache[ word ]
                if not w then
                    w = surface.GetTextSize( word )
                    cache[ word ] = w
                end

                if line_n == 0 then
                    line[ 1 ] = word
                    line_n = 1
                    line_w = w
                elseif line_w + space + w <= maxwidth then
                    line_n = line_n + 1
                    line[ line_n ] = word
                    line_w = line_w + space + w
                else
                    lines[ #lines + 1 ] = table.concat( line, ' ', 1, line_n )
                    line[ 1 ] = word
                    line_n = 1
                    line_w = w
                end
            end

            -- Добавляем остаток слов в конце абзаца
            if line_n > 0 then
                lines[ #lines + 1 ] = table.concat( line, ' ', 1, line_n )
            end
        end
    end

    return lines
end

function TeraLib.util.ClearWrapCache( font )
	if font then
		WordsCache[ font ] = nil
	else
		WordsCache = {}
	end
end

hook.Run( 'TeraLib.util.Ready' )