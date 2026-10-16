
require( 'mysqloo' )
local _driver = mysqloo

local DRIVER = include( 'teralib/server/db/base.lua' )

DRIVER._type = 2

DRIVER.RetryReasons = {
	['MySQL server has gone away'] = 0.1,
	['Lost connection to MySQL server during query'] = 0.1,
	['Can\'t connect to local MySQL server through socket'] = 0.1,
	['Deadlock found when trying to get lock; try restarting transaction'] = 0.5,
	['Lock wait timeout exceeded; try restarting transaction'] = 0.5,
	['Too many connections'] = 1,
	['Out of resources'] = 1,
}

DRIVER.MaxRetries = 5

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
	self.connection = _driver.connect( self.host, self.user, self.pass, self.database, self.port )

	self.connection.onConnectionFailed = function( db, data )
		TeraLib.Logger:Error( 'DB:MySQL', 'Connection failed: %s', data )
		hook.Run( 'TeraLib.DB.Failed', db, data )
		self:OnConnectionFailure( data )
	end
	self.connection.onConnected = function()
		TeraLib.Logger:Info( 'DB:MySQL', 'Connection established. Instance: %s', self.connection:hostInfo() )
		hook.Run( 'TeraLib.DB.Connected', db )
		self:OnConnectionSuccess()
	end

	self.connection:setAutoReconnect( true )
	self.connection:connect()
end

function DRIVER:KAQuery( query, args, callback, attempts ) -- Keepalive query, tries a few times because sometime DB conn succ

	if args then query = self:BuildQuery( query, args ) end

	attempts = attempts or 1
	local query_ = self.connection:query( query )
	query_.onError = function( _, err )
		local shouldRetry = false
		local retryTime = 0.1

		for reason, time in pairs( self.RetryReasons ) do
			if not err:find( reason ) then continue end
			shouldRetry = true
			retryTime = time
			break
		end

		if not shouldRetry or attempts > self.MaxRetries then
			TeraLib.Logger:Error( 'DB:MySQL', 'Query failed after %d attempts: %s\nSQL: %s', attempts, err, query )
			if isfunction( callback ) then callback( {}, err ) end
			return
		end

		TeraLib.Logger:Warn( 'DB:MySQL', 'Query failed (attempt %d/%d), retrying in %.1fs: %s', attempts, self.MaxRetries, retryTime, err )
		TeraLib.Logger:Debug( 'DB:MySQL', 'Failed query SQL: %s', query )

		timer.Simple( retryTime, function()
			self:KAQuery( query, nil, callback, attempts + 1 ) -- Yeah, query is sanitized for next iteration
		end)
	end

	function query_.onSuccess( _, results )
		if not isfunction( callback ) then return end
		callback( results )
	end

	query_:start()
	return query_
end

function DRIVER:Query( query, args, callback )

	if args then query = self:BuildQuery( query, args ) end

	local query_ = self.connection:query( query )

	function query_.onError(_, err )
		TeraLib.Logger:Error( 'DB:MySQL', 'Query failed: %s\nSQL: %s', err, query )
		if not isfunction( callback ) then return end

		callback( {}, err )
	end

	function query_.onSuccess(_, results)
		if not isfunction( callback ) then return end

		callback( results )
	end

	query_:start()
	return query_
end

function DRIVER:QuerySync( query, args ) -- Really. Don't use that. This is just for cases when you're too lazy to rewrite your code
	TeraLib.Logger:Warn( 'DB:MySQL', 'QuerySync called! This may freeze your server!' )
	TeraLib.Logger:Warn( 'DB:MySQL', 'Avoid using QuerySync, use Query or KAQuery instead!' )

	debug.Trace() -- Just in case if you forgot where it is

	-- Again. You can. But you SHOULDN'T
	query = self:BuildQuery( query, args )

	local query_ = self.connection:query( query )

	function query_.onError( _, err )
		TeraLib.Logger:Error( 'DB:MySQL', 'QuerySync failed: %s\nSQL: %s', err, query )
	end

	query_:start()
	query_:wait(true)

	return query_:getData()
end

function DRIVER:Disconnect()
	self.connection:disconnect( true )
end

function DRIVER:Escape( str, forcenormal )
	local quotes = forcenormal and '\'' or '`'
	return quotes .. self.connection:escape( str ) .. quotes
end

return DRIVER