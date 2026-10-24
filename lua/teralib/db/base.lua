
local MAX_RETRIES = 5
-- Stack level of the code that called a driver method from a helper: helper -> method -> caller
local CALLER_LEVEL = 3

-- MySQL server errors worth retrying, value is the delay in seconds before the next attempt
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

-- Transaction class, every driver adds its own Start( callback )
DRIVER.transaction = {}
DRIVER.transaction.__index = DRIVER.transaction

function DRIVER.transaction:AddQuery( query, args )

	if args then query = self.driver:BuildQuery( query, args ) end
	table.insert( self.queries, query )

end

function DRIVER:New() -- This will FOR SURE be replaced, if everything is alright

	TeraLib.logger:Fatal( 'DB', 'No SQL driver connected. How did you even do that?' )
	error( 'TeraLib FATAL: No SQL driver connected' )

end

function DRIVER:Connect()
end

function DRIVER:OnConnectionFailure( data )
end

function DRIVER:OnConnectionSuccess()
end

--[[
	Call a function on the next frame. Synchronous drivers use it to call back
	the same way as asynchronous ones, so the calling code works with any driver.
	@param fn function
	@param ... - arguments for fn
]]--
function DRIVER:callLater( fn, ... )

	local args, count = { ... }, select( '#', ... )
	timer.Simple( 0, function() fn( unpack( args, 1, count ) ) end )

end

--[[
	Raise an error if Connect() wasn't called or Disconnect() was, the same on every driver.
]]--
function DRIVER:checkConnected()

	if self.connectCalled then return end
	error( 'TeraLib: ' .. self.logCategory .. ' query without Connect()', CALLER_LEVEL )

end

local warnedQuerySyncCallers = {}

--[[
	Warn once per call site that QuerySync blocks the server.
]]--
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

--[[
	Shared error handling for MySQL KAQuery and transactions: retry if the error is
	temporary, otherwise log it and pass it to the callback.
	@param query string - already built SQL, for the log
	@param err string - error message from the driver
	@param callback function - query callback
	@param attempts number - attempts made so far
	@param retry function - runs the next attempt
]]--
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

--[[
	Create a transaction: queries added with AddQuery run all or nothing on Start.
	@return table - transaction with AddQuery( query [, args] ) and Start( [callback] ),
		callback( results, err ) gets the list of results of every query
]]--
function DRIVER:CreateTransaction()
	return setmetatable( { driver = self, queries = {} }, self.transaction )
end

--[[
	Run the query for every set of args in one transaction.
	@param query string
	@param args table - list of args tables
	@param callback function|nil - see CreateTransaction
]]--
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
