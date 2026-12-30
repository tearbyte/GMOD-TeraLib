
TeraLib.ghosts = TeraLib.ghosts or {}
TeraLib.ghosts.buffer = TeraLib.ghosts.buffer or {}

local DEFAULT_MATERIAL = 'models/shiny'
local MAX_CHANNEL = 255
local DEFAULT_COLOR = Color( MAX_CHANNEL, MAX_CHANNEL, MAX_CHANNEL, MAX_CHANNEL )

local material
local color = Color( DEFAULT_COLOR.r, DEFAULT_COLOR.g, DEFAULT_COLOR.b, DEFAULT_COLOR.a )

-- Индивидуальные переопределения, чтобы они переживали CreateOrUpdate
local colorOverrides = {}
local materialOverrides = {}

local function applyColor( ghost, name )

	local col = colorOverrides[ name ] or color

	-- Альфа работает только в TRANSALPHA, поэтому режим выставляется вместе с цветом
	ghost:SetRenderMode( col.a < MAX_CHANNEL and RENDERMODE_TRANSALPHA or RENDERMODE_NORMAL )
	ghost:SetColor( col )

end

local function applyMaterial( ghost, name )
	ghost:SetMaterial( materialOverrides[ name ] or material or '' )
end

-- На сервере призрак - обычная неосязаемая энтити, видимая всем игрокам
local function createGhost( model )

	if CLIENT then
		local ghost = ents.CreateClientProp()
		ghost:SetModel( model )
		ghost:SetNoDraw( false )
		ghost:Spawn()

		return ghost
	end

	local ghost = ents.Create( 'prop_dynamic' )
	ghost:SetModel( model )
	ghost:Spawn()
	ghost:SetSolid( SOLID_NONE )
	ghost:SetMoveType( MOVETYPE_NONE )
	ghost:SetCollisionGroup( COLLISION_GROUP_IN_VEHICLE )
	ghost:DrawShadow( false )

	return ghost

end

local function resetGhost( ghost )

	local numBg = ghost:GetNumBodyGroups()

	for i = 0, numBg - 1 do
		ghost:SetBodygroup( i, 0 )
	end

	local numBones = ghost:GetBoneCount() or 0

	for i = 0, numBones - 1 do
		ghost:ManipulateBoneAngles( i, angle_zero )
		ghost:ManipulateBonePosition( i, vector_origin )
	end

end

local function applyBoneManip( ghost, bonemanip )

	for boneIndex, boneData in pairs( bonemanip ) do
		if isvector( boneData ) then
			ghost:ManipulateBonePosition( boneIndex, boneData )
			continue
		end

		if isangle( boneData ) then
			ghost:ManipulateBoneAngles( boneIndex, boneData )
			continue
		end

		if not istable( boneData ) then continue end

		if boneData.ang then
			ghost:ManipulateBoneAngles( boneIndex, boneData.ang )
		end

		if boneData.pos then
			ghost:ManipulateBonePosition( boneIndex, boneData.pos )
		end
	end

end

function TeraLib.ghosts.Get( name )
	return TeraLib.ghosts.buffer[ name ]
end

function TeraLib.ghosts.GetColor( name )
	return name and colorOverrides[ name ] or color
end

function TeraLib.ghosts.GetMaterial( name )
	return name and materialOverrides[ name ] or material
end

-- newColor может содержать альфа-канал. Без name цвет становится общим для всех призраков
function TeraLib.ghosts.SetColor( newColor, name )

	newColor = newColor or DEFAULT_COLOR
	newColor = Color( newColor.r, newColor.g, newColor.b, newColor.a or MAX_CHANNEL )

	if name then
		colorOverrides[ name ] = newColor

		local ghost = TeraLib.ghosts.buffer[ name ]
		if IsValid( ghost ) then
			applyColor( ghost, name )
		end

		return
	end

	color = newColor

	for ghostName, ghost in pairs( TeraLib.ghosts.buffer ) do
		if not IsValid( ghost ) then continue end
		applyColor( ghost, ghostName )
	end

end

function TeraLib.ghosts.SetMaterial( newMaterial, name )

	if name then
		materialOverrides[ name ] = newMaterial

		local ghost = TeraLib.ghosts.buffer[ name ]
		if IsValid( ghost ) then
			applyMaterial( ghost, name )
		end

		return
	end

	material = newMaterial or DEFAULT_MATERIAL

	for ghostName, ghost in pairs( TeraLib.ghosts.buffer ) do
		if not IsValid( ghost ) then continue end
		applyMaterial( ghost, ghostName )
	end

end

function TeraLib.ghosts.Set( name, data )

	local ghost = TeraLib.ghosts.buffer[ name ]

	if not IsValid( ghost ) or ghost:GetModel() ~= data.model then
		if IsValid( ghost ) then
			ghost:Remove()
		end

		ghost = createGhost( data.model )
		TeraLib.ghosts.buffer[ name ] = ghost
	end

	ghost:SetPos( data.pos or vector_origin )
	ghost:SetAngles( data.ang or angle_zero )

	if data.color then
		colorOverrides[ name ] = data.color
	end

	if data.material then
		materialOverrides[ name ] = data.material
	end

	applyColor( ghost, name )
	applyMaterial( ghost, name )

	resetGhost( ghost )

	if data.bodygroups then
		for bgIndex, bgValue in pairs( data.bodygroups ) do
			ghost:SetBodygroup( bgIndex, bgValue )
		end
	end

	if data.skin then
		ghost:SetSkin( data.skin )
	end

	if data.poseparams then
		for paramName, paramValue in pairs( data.poseparams ) do
			ghost:SetPoseParameter( paramName, paramValue )
		end

		ghost:InvalidateBoneCache()
	end

	if data.bonemanip then
		applyBoneManip( ghost, data.bonemanip )
	end

	return ghost

end

function TeraLib.ghosts.Remove( name )

	local ghost = TeraLib.ghosts.buffer[ name ]

	if IsValid( ghost ) then
		ghost:Remove()
	end

	TeraLib.ghosts.buffer[ name ] = nil
	colorOverrides[ name ] = nil
	materialOverrides[ name ] = nil

end

-- ghostData - таблица вида [ name ] = data. Призраки, которых в ней нет, удаляются
function TeraLib.ghosts.CreateOrUpdate( ghostData )

	for name, data in pairs( ghostData ) do
		if not data.model then continue end
		TeraLib.ghosts.Set( name, data )
	end

	for name in pairs( TeraLib.ghosts.buffer ) do
		if ghostData[ name ] then continue end
		TeraLib.ghosts.Remove( name )
	end

end

function TeraLib.ghosts.Clear()

	for name in pairs( TeraLib.ghosts.buffer ) do
		TeraLib.ghosts.Remove( name )
	end

	TeraLib.ghosts.buffer = {}

end

hook.Add( 'ShutDown', 'TeraLib.ghosts.Cleanup', TeraLib.ghosts.Clear )

TeraLib.SetReady( 'ghosts' )
