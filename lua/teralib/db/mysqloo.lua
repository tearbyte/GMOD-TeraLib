
require( 'mysqloo' )
local mysqlDriver = mysqloo

local DRIVER = include( 'teralib/db/base.lua' )

DRIVER.dbType = TeraLib.db.types.MYSQL

DRIVER.logCategory = 'DB:MySQL'

-- The failed MySQLoo transaction is already rolled back, every attempt builds a new one
function DRIVER.transaction:Start( callback, attempts )

	local driver = self.driver
	driver:checkConnected()

	local transaction = driver.connection:createTransaction()
	for _, query in ipairs( self.queries ) do
		transaction:addQuery( driver.connection:query( query ) )
	end

	attempts = attempts or 1

	function transaction.onError( _, err )
		driver:retryOrFail( table.concat( self.queries, ';\n' ), err, callback, attempts, function()
			self:Start( callback, attempts + 1 )
		end )
	end

	function transaction.onSuccess( _, results )
		if not isfunction( callback ) then return end

		callback( results )
	end

	transaction:start()

end

function DRIVER:New( config )

	local obj = {
		host = config.host,
		user = config.user,
		pass = config.pass,
		database = config.database,
		port = config.port
	}

	return setmetatable( obj, self )

end

function DRIVER:Connect()

	-- MySQLoo queues queries started while connecting
	self.connectCalled = true
	self.connection = mysqlDriver.connect( self.host, self.user, self.pass, self.database, self.port )

	self.connection.onConnectionFailed = function( _, data )
		TeraLib.logger:Error( 'DB:MySQL', 'Connection failed: %s', data )
		hook.Run( 'TeraLib.db.Failed', self, data )
		self:OnConnectionFailure( data )
	end
	self.connection.onConnected = function()
		TeraLib.logger:Info( 'DB:MySQL', 'Connection established. Instance: %s', self.connection:hostInfo() )
		hook.Run( 'TeraLib.db.Connected', self )
		self:OnConnectionSuccess()
	end

	self.connection:setAutoReconnect( true )
	self.connection:connect()

end

function DRIVER:KAQuery( query, args, callback, attempts ) -- Keepalive query, retries a few times

	self:checkConnected()
	if args then query = self:BuildQuery( query, args ) end

	attempts = attempts or 1
	local queryObj = self.connection:query( query )
	queryObj.onError = function( _, err )
		self:retryOrFail( query, err, callback, attempts, function()
			self:KAQuery( query, nil, callback, attempts + 1 )
		end )
	end

	function queryObj.onSuccess( _, results )
		if not isfunction( callback ) then return end
		callback( results )
	end

	queryObj:start()

end

function DRIVER:Query( query, args, callback )

	self:checkConnected()
	if args then query = self:BuildQuery( query, args ) end

	local queryObj = self.connection:query( query )

	function queryObj.onError( _, err )
		TeraLib.logger:Error( 'DB:MySQL', 'Query failed: %s\nSQL: %s', err, query )
		if not isfunction( callback ) then return end

		callback( {}, err )
	end

	function queryObj.onSuccess( _, results )
		if not isfunction( callback ) then return end

		callback( results )
	end

	queryObj:start()

end

function DRIVER:QuerySync( query, args ) -- Blocks the server, don't use it

	self:checkConnected()
	self:warnQuerySync()

	if args then query = self:BuildQuery( query, args ) end

	local queryObj = self.connection:query( query )
	local failed = false

	function queryObj.onError( _, err )
		failed = true
		TeraLib.logger:Error( 'DB:MySQL', 'QuerySync failed: %s\nSQL: %s', err, query )
	end

	queryObj:start()
	queryObj:wait( true )

	if failed then return end
	return queryObj:getData()

end

function DRIVER:Disconnect()

	self.connectCalled = false
	self.connection:disconnect( true )

end

function DRIVER:Escape( str, forceNormal )

	self:checkConnected()
	local quotes = forceNormal and '\'' or '`'
	return quotes .. self.connection:escape( str ) .. quotes

end

return DRIVER
