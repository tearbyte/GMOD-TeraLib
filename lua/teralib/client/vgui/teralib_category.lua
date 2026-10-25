
--[[
	TeraLib Category Component
	Collapsible category: a header button and contents that slide out under it.
	The contents take the height of their children, put them docked to TOP.

	Base class: DPanel
	Usage:
		local category = TeraLib.vgui.Category( {
			parent = scroll,
			dock = TOP,
			text = 'Section',
			expanded = true,
		} )
		TeraLib.vgui.Label( { parent = category:GetContents(), dock = TOP, text = 'Item' } )
]]--

local DEFAULT_HEADER_HEIGHT = 24
local DEFAULT_ANIM_TIME = 0.2
local DEFAULT_CONTENTS_PADDING = 4
local ALIGNMENT_LEFT = 4
local ARROW_SIZE_RATIO = 0.3 -- Of the header height
local ARROW_MARGIN_RATIO = 0.5 -- From the right edge, of the header height
local HALF = 0.5
local ARROW_TURN = math.pi * HALF -- Pointing right when collapsed, down when expanded

local PANEL = {}

-- Arrow on the right of the header, turns with the openness
local function paintArrow( header, w, h )

	header:basePaintOver( w, h )

	local category = header:GetParent()
	local size = h * ARROW_SIZE_RATIO
	local cx, cy = w - h * ARROW_MARGIN_RATIO - size * HALF, h * HALF
	local angle = category.openness * ARROW_TURN
	local cos, sin = math.cos( angle ), math.sin( angle )

	-- A triangle pointing right, turned around its center
	local points = {}
	for i, point in ipairs( { { size * HALF, 0 }, { -size * HALF, size * HALF }, { -size * HALF, -size * HALF } } ) do
		points[ i ] = { x = cx + point[ 1 ] * cos - point[ 2 ] * sin, y = cy + point[ 1 ] * sin + point[ 2 ] * cos }
	end

	draw.NoTexture()
	surface.SetDrawColor( TeraLib.vgui.appearance.text )
	surface.DrawPoly( points )

end

function PANEL:Init()

	self:SetPaintBackground( false )

	self.expanded = true
	self.openness = 1
	self.animTime = DEFAULT_ANIM_TIME

	self.header = TeraLib.vgui.ColorableButton( {
		parent = self,
		dock = TOP,
		size = { x = 0, y = TeraLib.util.ScrH( DEFAULT_HEADER_HEIGHT ) },
		alignment = ALIGNMENT_LEFT,
		DoClick = function() self:Toggle() end,
	} )
	self.header:SetTextInset( TeraLib.util.ScrW( DEFAULT_HEADER_HEIGHT ) * HALF, 0 )
	self.header.basePaintOver = self.header.PaintOver
	self.header.PaintOver = paintArrow

	local padding = TeraLib.util.ScrH( DEFAULT_CONTENTS_PADDING )
	self.contents = vgui.Create( 'DPanel', self )
	self.contents:Dock( TOP )
	self.contents:DockPadding( padding, padding, padding, padding )

	-- New children change the height of the contents
	local category = self
	function self.contents:OnChildAdded()
		category:InvalidateLayout()
	end

	-- Resolved every frame, so a theme change shows without recreating the category
	function self.contents:Paint( w, h )
		draw.RoundedBox( 0, 0, 0, w, h, category.contentsColor or TeraLib.vgui.appearance.surface )
	end

end

--[[
	Configure from data table
	@param data table - configuration parameters
		- size, pos, dock, dockMargin, dockPadding - base layout fields
		- text: string - header text
		- headerHeight: number - header height (already scaled), 24 at 1080p by default
		- expanded: boolean - initial state, expanded by default
		- animTime: number - slide time in seconds at the normal animation speed of the theme, 0.2 by default
		- icon: string|IMaterial - header icon, see TeraLibColorableButton
		- buttonColor: Color - header color, button of the theme by default
		- contentsColor: Color - background of the contents, surface of the theme by default
		- contentsPadding: number - padding of the contents on every side (already scaled), 4 at 1080p by default
		- OnToggle: function( self, expanded ) - called when the user expands or collapses it
]]--
function PANEL:SetupFromData( data )

	TeraLib.vgui.ApplyBaseData( self, data )

	if data.text then self.header:SetText( data.text ) end
	if data.headerHeight then self.header:SetTall( data.headerHeight ) end
	if data.animTime then self.animTime = data.animTime end
	if data.icon then self.header:SetIcon( data.icon ) end
	if data.buttonColor then self.header.color = data.buttonColor end
	if data.contentsColor then self.contentsColor = data.contentsColor end
	if data.contentsPadding then self.contents:DockPadding( data.contentsPadding, data.contentsPadding, data.contentsPadding, data.contentsPadding ) end
	if data.expanded ~= nil then self:SetExpanded( data.expanded, true ) end
	if data.OnToggle then self.OnToggle = data.OnToggle end

end

-- Panel to put the contents in, dock them to TOP
function PANEL:GetContents()
	return self.contents
end

--[[
	Move a panel into the contents.
	@param panel Panel
]]--
function PANEL:AddItem( panel )

	panel:SetParent( self.contents )
	panel:Dock( TOP )

end

--[[
	@param expanded boolean
	@param instant boolean|nil - without the slide
]]--
function PANEL:SetExpanded( expanded, instant )

	self.expanded = expanded
	if instant then self.openness = expanded and 1 or 0 end
	self:InvalidateLayout()

end

function PANEL:IsExpanded()
	return self.expanded
end

-- Expand or collapse by the user, calls OnToggle
function PANEL:Toggle()

	self:SetExpanded( not self.expanded )
	if self.OnToggle then self:OnToggle( self.expanded ) end

end

--[[
	The parent and its parent are laid out again on every height change:
	a scroll panel sizes its canvas in its own layout, not in the layout of the canvas.
]]--
function PANEL:invalidateParents()

	local parent = self:GetParent()
	if not IsValid( parent ) then return end

	parent:InvalidateLayout()
	local grandParent = parent:GetParent()
	if IsValid( grandParent ) then grandParent:InvalidateLayout() end

end

function PANEL:Think()

	local target = self.expanded and 1 or 0
	if self.openness == target then return end

	self.openness = math.Approach( self.openness, target, FrameTime() / TeraLib.vgui.GetAnimTime( self.animTime ) )
	self:InvalidateLayout()

end

function PANEL:PerformLayout( w, h )

	-- The contents take the height of their docked children
	self.contents:InvalidateLayout( true )
	local _, childrenHeight = self.contents:ChildrenSize()
	local _, _, _, paddingBottom = self.contents:GetDockPadding()
	self.contents:SetTall( childrenHeight + paddingBottom )

	-- Whole pixels, a fractional height would lay the parents out again without a real change
	local height = math.Round( self.header:GetTall() + self.contents:GetTall() * self.openness )
	if h == height then return end

	self:SetTall( height )
	self:invalidateParents()

end

vgui.Register( 'TeraLibCategory', PANEL, 'DPanel' )
