
local DRIVER = include( 'teralib/server/db/base.lua' )

DRIVER._type = 1

function DRIVER:New( config )
	local obj = {}
	return setmetatable( obj, self )
end

function DRIVER:Connect()
	TeraLib.Logger:Info( 'DB:SQLite', 'SQLite is always ready' )
	self:OnConnectionSuccess()
end

function DRIVER:KAQuery( query, args, callback )
	self:Query( query, args, callback )
end

function DRIVER:Query( query, args, callback )
	local query_ = self:QuerySync( query, args or {} )

	if isfunction( callback ) then
		callback( query_ )
	end
end

function DRIVER:QuerySync( query, args )
	-- Well, for SQLite in GMOD there's nothing else than just 'querysync'
	query = self:BuildQuery( query, args )
	local resp = sql.Query( query )
	return resp
end

function DRIVER:Escape( str )
	return sql.SQLStr( str )
end

sql.m_strError = nil -- This is required to invoke __newindex

setmetatable( sql, { __newindex = function( table, k, v )
	if ( k == 'm_strError' and v and #v > 0 ) then
		TeraLib.Logger:Error( 'DB:SQLite', 'Query failed to execute: %s', v )
	end
end } )

return DRIVER