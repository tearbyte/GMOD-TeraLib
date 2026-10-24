
local DRIVER = include( 'teralib/db/base.lua' )

DRIVER.dbType = TeraLib.db.types.SQLITE
DRIVER.logCategory = 'DB:SQLite'

-- sql.QueryTyped runs one statement per call, so the transaction is sent statement by statement
function DRIVER.transaction:Start( callback )

	local driver = self.driver
	driver:checkConnected()

	local results = {}

	sql.Begin()

	for i, query in ipairs( self.queries ) do
		results[ i ] = sql.QueryTyped( query )
		if results[ i ] ~= false then continue end

		local err = sql.LastError()
		sql.Query( 'ROLLBACK;' )
		TeraLib.logger:Error( driver.logCategory, 'Transaction failed, rolled back: %s\nSQL: %s', err, query )
		if isfunction( callback ) then driver:callLater( callback, {}, err ) end
		return
	end

	sql.Commit()

	if not isfunction( callback ) then return end
	driver:callLater( callback, results )

end

function DRIVER:New( config )

	local obj = {}
	return setmetatable( obj, self )

end

function DRIVER:Connect()

	self.connectCalled = true
	TeraLib.logger:Info( self.logCategory, 'SQLite is always ready' )
	self:callLater( function()
		hook.Run( 'TeraLib.db.Connected', self )
		self:OnConnectionSuccess()
	end )

end

function DRIVER:Disconnect()
	self.connectCalled = false
end

function DRIVER:KAQuery( query, args, callback )
	self:Query( query, args, callback )
end

-- SQLite runs the query right away, the callback is still called on the next frame like on MySQL
function DRIVER:Query( query, args, callback )

	self:checkConnected()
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

	self:checkConnected()
	self:warnQuerySync()

	if args then query = self:BuildQuery( query, args ) end

	local data = sql.QueryTyped( query )
	if data ~= false then return data end

	TeraLib.logger:Error( self.logCategory, 'QuerySync failed: %s\nSQL: %s', sql.LastError(), query )

end

--[[
	Quote a string for a query.
	@param str string
	@param forceNormal boolean - quote as a value ('...'), otherwise as an identifier (`...`) like on MySQL
	@return string
]]--
function DRIVER:Escape( str, forceNormal )

	self:checkConnected()
	if forceNormal then return sql.SQLStr( str ) end
	return '`' .. string.gsub( str, '`', '``' ) .. '`'

end

return DRIVER
