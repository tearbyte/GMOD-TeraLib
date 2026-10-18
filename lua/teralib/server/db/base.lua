
local DRIVER = {}
DRIVER.__index = DRIVER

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

function DRIVER:MakeTable( tableName, fields, checkExists )

	local isMySQL = self.dbType == TeraLib.db.types.MySQL
	local values = ''
	local len = #fields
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

		values = values .. value .. ( len > ind and ',' or '' )
	end

	self:KAQuery( 'CREATE TABLE ' .. ( checkExists and 'IF NOT EXISTS ' or ' ' ) .. tableName .. '(' .. values .. ');' )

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

function DRIVER:Query()
end

function DRIVER:QuerySync()
end

function DRIVER:QueryMany( query, args, callback )

	local queries = { TeraLib.db.dataTypes[ self.dbType ].BeginWord }
	for _, row in ipairs( args ) do
		table.insert( queries, self:BuildQuery( query, row ) .. ';' )
	end
	table.insert( queries, 'COMMIT;' )

	local queryString = table.concat( queries, ' ' )

	self:KAQuery( queryString, nil, callback )

end

function DRIVER:Disconnect()
end

function DRIVER:Escape()
end

return DRIVER
