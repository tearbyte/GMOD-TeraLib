
local MAX_RETRIES = 5
-- Stack level of the caller: helper -> method -> caller
local CALLER_LEVEL = 3

-- Value is the delay in seconds before the next attempt
local MYSQL_RETRY_REASONS = {
	[ 'MySQL server has gone away' ] = 0.1,
	[ 'Lost connection to MySQL server during query' ] = 0.1,
	[ 'Can\'t connect to local MySQL server through socket' ] = 0.1,
	[ 'Deadlock found when trying to get lock; try restarting transaction' ] = 0.5,
	[ 'Lock wait timeout exceeded; try restarting transaction' ] = 0.5,
	[ 'Too many connections' ] = 1,
	[ 'Out of resources' ] = 1,
}

local DRIVER = {}
DRIVER.__index = DRIVER
DRIVER.logCategory = 'DB'

DRIVER.transaction = {}
DRIVER.transaction.__index = DRIVER.transaction

function DRIVER.transaction:AddQuery( query, args )

	if args then query = self.driver:BuildQuery( query, args ) end
	table.insert( self.queries, query )

end

function DRIVER:New()

	TeraLib.logger:Fatal( 'DB', 'No SQL driver connected. How did you even do that?' )
	error( 'TeraLib FATAL: No SQL driver connected' )

end

function DRIVER:Connect()
end

function DRIVER:OnConnectionFailure( data )
end

function DRIVER:OnConnectionSuccess()
end

function DRIVER:callLater( fn, ... )

	local args, count = { ... }, select( '#', ... )
	timer.Simple( 0, function() fn( unpack( args, 1, count ) ) end )

end

function DRIVER:checkConnected()

	if self.connectCalled then return end
	error( 'TeraLib: ' .. self.logCategory .. ' query without Connect()', CALLER_LEVEL )

end

local warnedQuerySyncCallers = {}

function DRIVER:warnQuerySync()

	local info = debug.getinfo( CALLER_LEVEL, 'Sl' )
	local caller = info.short_src .. ':' .. info.currentline
	if warnedQuerySyncCallers[ caller ] then return end

	warnedQuerySyncCallers[ caller ] = true
	TeraLib.logger:Warn( self.logCategory, 'QuerySync called from %s! This may freeze your server, use Query or KAQuery instead', caller )

end

function DRIVER:MakeTable( tableName, fields, checkExists )

	local isMySQL = self.dbType == TeraLib.db.types.MYSQL
	local values = {}
	for ind, data in ipairs( fields ) do
		local dataType = TeraLib.db.dataTypes[ self.dbType ][ data.type ] or data.type
		local default = data.default

		local value = self:Escape( data.name ) .. ' ' .. dataType .. ( data.len ~= nil and isMySQL and ( '(' .. data.len .. ')' ) or '' ) .. ' '
		if data.unsigned then value = value .. 'UNSIGNED ' end
		if not data.nullable then value = value .. 'NOT NULL ' end
		if data.unique then value = value .. 'UNIQUE ' end
		if data.autoincrement and isMySQL then value = value .. 'AUTO_INCREMENT ' end
		if data.primarykey then value = value .. 'PRIMARY KEY ' end
		if default then value = value .. 'DEFAULT ' .. data.default .. ' ' end

		values[ ind ] = value
	end

	self:KAQuery( 'CREATE TABLE ' .. ( checkExists and 'IF NOT EXISTS ' or ' ' ) .. tableName .. '(' .. table.concat( values, ',' ) .. ');' )

end

function DRIVER:BuildQuery( query, args )

	local count = 0

	local q, amount = query:gsub( '?', function()
		count = count + 1
		local v = args[ count ]

		if v == nil then return 'NULL' end
		if isnumber( v ) then return tostring( v ) end
		if isbool( v ) then return v and '1' or '0' end

		return self:Escape( tostring( v ), true )
	end )

	if #args < amount then
		TeraLib.logger:Warn( 'DB', 'BuildQuery: Not enough arguments for placeholders! Expected %d, got %d', amount, #args )
	end

	return q

end

function DRIVER:KAQuery()
end

function DRIVER:retryOrFail( query, err, callback, attempts, retry )

	local retryTime
	for reason, time in pairs( MYSQL_RETRY_REASONS ) do
		if not err:find( reason, 1, true ) then continue end
		retryTime = time
		break
	end

	if not retryTime or attempts > MAX_RETRIES then
		TeraLib.logger:Error( self.logCategory, 'Query failed after %d attempts: %s\nSQL: %s', attempts, err, query )
		if isfunction( callback ) then callback( {}, err ) end
		return
	end

	TeraLib.logger:Warn( self.logCategory, 'Query failed (attempt %d/%d), retrying in %.1fs: %s', attempts, MAX_RETRIES, retryTime, err )
	TeraLib.logger:Debug( self.logCategory, 'Failed query SQL: %s', query )

	timer.Simple( retryTime, retry )

end

function DRIVER:Query()
end

function DRIVER:QuerySync()
end

function DRIVER:CreateTransaction()
	return setmetatable( { driver = self, queries = {} }, self.transaction )
end

function DRIVER:QueryMany( query, args, callback )

	local tr = self:CreateTransaction()
	for _, row in ipairs( args ) do
		tr:AddQuery( query, row )
	end

	tr:Start( callback )

end

function DRIVER:Disconnect()
end

function DRIVER:Escape()
end

return DRIVER
