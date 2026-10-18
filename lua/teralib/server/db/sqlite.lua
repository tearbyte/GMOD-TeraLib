
local DRIVER = include( 'teralib/server/db/base.lua' )

DRIVER.dbType = TeraLib.db.types.SQLITE
DRIVER.logCategory = 'DB:SQLite'

function DRIVER:New( config )

	local obj = {}
	return setmetatable( obj, self )

end

function DRIVER:Connect()

	TeraLib.logger:Info( self.logCategory, 'SQLite is always ready' )
	self:callLater( function()
		hook.Run( 'TeraLib.db.Connected', nil )
		self:OnConnectionSuccess()
	end )

end

function DRIVER:KAQuery( query, args, callback )
	self:Query( query, args, callback )
end

-- SQLite runs the query right away, the callback is still called on the next frame like on MySQL
function DRIVER:Query( query, args, callback )

	if args then query = self:BuildQuery( query, args ) end

	local data = sql.QueryTyped( query )

	if data == false then
		local err = sql.LastError()
		TeraLib.logger:Error( self.logCategory, 'Query failed: %s\nSQL: %s', err, query )
		if isfunction( callback ) then self:callLater( callback, {}, err ) end
		return
	end

	if not isfunction( callback ) then return end
	self:callLater( callback, data )

end

function DRIVER:QuerySync( query, args )

	if args then query = self:BuildQuery( query, args ) end

	local data = sql.QueryTyped( query )
	if data ~= false then return data end

	TeraLib.logger:Error( self.logCategory, 'QuerySync failed: %s\nSQL: %s', sql.LastError(), query )

end

-- sql.QueryTyped runs one statement per call, so the transaction is sent statement by statement
function DRIVER:QueryMany( query, args, callback )

	sql.Begin()

	for _, row in ipairs( args ) do
		local statement = self:BuildQuery( query, row )
		if sql.QueryTyped( statement ) ~= false then continue end

		local err = sql.LastError()
		sql.Query( 'ROLLBACK;' )
		TeraLib.logger:Error( self.logCategory, 'QueryMany failed, transaction rolled back: %s\nSQL: %s', err, statement )
		if isfunction( callback ) then self:callLater( callback, {}, err ) end
		return
	end

	sql.Commit()

	if not isfunction( callback ) then return end
	self:callLater( callback, {} )

end

--[[
	Quote a string for a query.
	@param str string
	@param forceNormal boolean - quote as a value ('...'), otherwise as an identifier (`...`) like on MySQL
	@return string
]]--
function DRIVER:Escape( str, forceNormal )

	if forceNormal then return sql.SQLStr( str ) end
	return '`' .. string.gsub( str, '`', '``' ) .. '`'

end

return DRIVER
