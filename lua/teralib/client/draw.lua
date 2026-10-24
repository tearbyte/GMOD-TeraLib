
local LINE_GAP_MULTIPLIER = 1.2
local MAX_ALPHA = 255
local ALIGN_CENTER_MULTIPLIER = 0.5
local ALIGN_RIGHT_MULTIPLIER = 1

function draw.DrawCalculatedMultilineText( lines, font, x, y, color, gap, xAlign )

	font = font or TeraLib.vgui.DEFAULT_FONT
	gap = gap or draw.GetFontHeight( font ) * LINE_GAP_MULTIPLIER
	color = color or TeraLib.vgui.appearance.text

	surface.SetFont( font )
	surface.SetTextColor( color.r, color.g, color.b, color.a or MAX_ALPHA )

	local cy = y

	if not xAlign or xAlign == TEXT_ALIGN_LEFT then
		for i = 1, #lines do
			surface.SetTextPos( x, cy )
			surface.DrawText( lines[ i ] )
			cy = cy + gap
		end
		return
	end

	local mult = xAlign == TEXT_ALIGN_CENTER and ALIGN_CENTER_MULTIPLIER or ALIGN_RIGHT_MULTIPLIER
	for i = 1, #lines do
		local tw = surface.GetTextSize( lines[ i ] )
		surface.SetTextPos( x - tw * mult, cy )
		surface.DrawText( lines[ i ] )
		cy = cy + gap
	end

end

function draw.DrawMultilineText( text, font, x, y, maxWidth, color, gap, xAlign )

	font = font or TeraLib.vgui.DEFAULT_FONT
	draw.DrawCalculatedMultilineText(
		TeraLib.util.WrapText( text, maxWidth, font ),
		font, x, y, color, gap, xAlign
	)

end

