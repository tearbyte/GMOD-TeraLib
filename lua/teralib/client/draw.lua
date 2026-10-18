
local DEFAULT_FONT = 'TeraLibResizableFont'
local LINE_GAP_MULTIPLIER = 1.2
local MAX_ALPHA = 255
local ALIGN_CENTER_MULTIPLIER = 0.5
local ALIGN_RIGHT_MULTIPLIER = 1

local TEST_FRAME_WIDTH = 400
local TEST_FRAME_HEIGHT = 600
local TEST_TEXT_PADDING = 5

function draw.DrawCalculatedMultilineText( lines, font, x, y, color, gap, xAlign )

	font = font or DEFAULT_FONT
	gap = gap or draw.GetFontHeight( font ) * LINE_GAP_MULTIPLIER
	color = color or color_white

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

	font = font or DEFAULT_FONT
	draw.DrawCalculatedMultilineText(
		TeraLib.util.WrapText( text, maxWidth, font ),
		font, x, y, color, gap, xAlign
	)

end

concommand.Add( 'teralib_test_draw', function()

	if SERVER then return end

	local fr = vgui.Create( 'DFrame' )
	fr:SetSize( TEST_FRAME_WIDTH, TEST_FRAME_HEIGHT )
	fr:Center()
	fr:MakePopup()

	local text = 'Этот текст должен отображать возможность TeraLib работать с текстом и автоматическим его переносом по строкам. Всё, что вы видите сейчас - это одна строка, переданная аргументом в функцию отрисовки и обработанная автоматически, никто переносы не расставлял'

	local lines
	local panel = vgui.Create( 'DPanel', fr )
	panel:Dock( FILL )

	function panel:Paint( w, h )
		lines = lines or TeraLib.util.WrapText( text, w - TEST_TEXT_PADDING * 2, DEFAULT_FONT )
		draw.DrawCalculatedMultilineText( lines, nil, TEST_TEXT_PADDING, TEST_TEXT_PADDING, color_white )
	end

end )
