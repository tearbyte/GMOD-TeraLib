
TeraLib.util = TeraLib.util or {}

local BASE_SCREEN_HEIGHT = 1080
local BASE_SCREEN_WIDTH = 1920
local BASE_CENTER_X = BASE_SCREEN_WIDTH * 0.5
local BASE_CENTER_Y = BASE_SCREEN_HEIGHT * 0.5
local MAX_COLOR_COMPONENT = 255

local scaleH, scaleW = ScrH() / BASE_SCREEN_HEIGHT, ScrW() / BASE_SCREEN_WIDTH

hook.Add( 'OnScreenSizeChanged', 'TeraLib.util.UpdateScreenSize', function()

	scaleH, scaleW = ScrH() / BASE_SCREEN_HEIGHT, ScrW() / BASE_SCREEN_WIDTH

	TeraLib.util.centerX = TeraLib.util.ScrW( BASE_CENTER_X )
	TeraLib.util.centerY = TeraLib.util.ScrH( BASE_CENTER_Y )

	-- Has to be called after sizes re-init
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

	-- Split the text into paragraphs by the \n line break
	-- Append \n so the pattern also captures the last line
	for paragraph in string.gmatch( text .. '\n', '(.-)\n' ) do
		-- Empty paragraph (e.g. two \n in a row) - just add an empty line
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

		-- Add the remaining words at the end of the paragraph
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

--[[
	Return the inverted (negative) color, alpha is not kept.
	@param color Color
	@return Color
]]--
function TeraLib.util.InvertColor( color )
	return Color( MAX_COLOR_COMPONENT - color.r, MAX_COLOR_COMPONENT - color.g, MAX_COLOR_COMPONENT - color.b )
end

--[[
	Hover color of any element: the color shifted as buttonHover of the theme is shifted from button,
	so a default button gets exactly buttonHover and colored elements keep their tint.
	Called only for the hovered element, so a new Color per frame is cheap.
	@param color Color
	@return Color - alpha is kept
]]--
function TeraLib.util.HoverColor( color )

	local app = TeraLib.vgui.appearance
	return Color(
		math.Clamp( color.r + app.buttonHover.r - app.button.r, 0, MAX_COLOR_COMPONENT ),
		math.Clamp( color.g + app.buttonHover.g - app.button.g, 0, MAX_COLOR_COMPONENT ),
		math.Clamp( color.b + app.buttonHover.b - app.button.b, 0, MAX_COLOR_COMPONENT ),
		color.a
	)

end

TeraLib.SetReady( 'util' )
