
require( 'mysqloo' )
local mysqlDriver = mysqloo

local DRIVER = include( 'teralib/server/db/base.lua' )

DRIVER.dbType = TeraLib.db.types.MYSQL

DRIVER.logCategory = 'DB:MySQL'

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

	self.connection = mysqlDriver.connect( self.host, self.user, self.pass, self.database, self.port )

	self.connection.onConnectionFailed = function( db, data )
		TeraLib.logger:Error( 'DB:MySQL', 'Connection failed: %s', data )
		hook.Run( 'TeraLib.db.Failed', db, data )
		self:OnConnectionFailure( data )
	end
	self.connection.onConnected = function( db )
		TeraLib.logger:Info( 'DB:MySQL', 'Connection established. Instance: %s', self.connection:hostInfo() )
		hook.Run( 'TeraLib.db.Connected', db )
		self:OnConnectionSuccess()
	end

	self.connection:setAutoReconnect( true )
	self.connection:connect()

end

function DRIVER:KAQuery( query, args, callback, attempts ) -- Keepalive query, tries a few times because sometime DB conn succ

	if args then query = self:BuildQuery( query, args ) end

	attempts = attempts or 1
	local queryObj = self.connection:query( query )
	queryObj.onError = function( _, err )
		self:retryOrFail( query, err, callback, attempts )
	end

	function queryObj.onSuccess( _, results )
		if not isfunction( callback ) then return end
		callback( results )
	end

	queryObj:start()
	return queryObj

end

function DRIVER:Query( query, args, callback )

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
	return queryObj

end

function DRIVER:QuerySync( query, args ) -- Really. Don't use that. This is just for cases when you're too lazy to rewrite your code

	TeraLib.logger:Warn( 'DB:MySQL', 'QuerySync called! This may freeze your server!' )
	TeraLib.logger:Warn( 'DB:MySQL', 'Avoid using QuerySync, use Query or KAQuery instead!' )

	debug.Trace() -- Just in case if you forgot where it is

	-- Again. You can. But you SHOULDN'T
	query = self:BuildQuery( query, args )

	local queryObj = self.connection:query( query )

	function queryObj.onError( _, err )
		TeraLib.logger:Error( 'DB:MySQL', 'QuerySync failed: %s\nSQL: %s', err, query )
	end

	queryObj:start()
	queryObj:wait( true )

	return queryObj:getData()

end

function DRIVER:Disconnect()
	self.connection:disconnect( true )
end

function DRIVER:Escape( str, forceNormal )

	local quotes = forceNormal and '\'' or '`'
	return quotes .. self.connection:escape( str ) .. quotes

end

return DRIVER
