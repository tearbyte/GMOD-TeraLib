
local DRIVER = include( 'teralib/server/db/base.lua' )

DRIVER.dbType = TeraLib.db.types.SQLite

function DRIVER:New( config )

	local obj = {}
	return setmetatable( obj, self )

end

function DRIVER:Connect()

	TeraLib.logger:Info( 'DB:SQLite', 'SQLite is always ready' )
	self:OnConnectionSuccess()

end

function DRIVER:KAQuery( query, args, callback )
	self:Query( query, args, callback )
end

function DRIVER:Query( query, args, callback )

	local result = self:QuerySync( query, args or {} )

	if not isfunction( callback ) then return end
	callback( result )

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

setmetatable( sql, { __newindex = function( tbl, k, v )

	if k ~= 'm_strError' or not v or #v == 0 then return end
	TeraLib.logger:Error( 'DB:SQLite', 'Query failed to execute: %s', v )

end } )

return DRIVER
