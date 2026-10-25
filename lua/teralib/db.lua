
TeraLib.db = {
	-- Name of the built-in SQLite instance in TeraLib.db:Get
	BUILTIN_SQLITE = 'SQLite',
	-- Name of the shared database for all TeraLib addons, see TeraLib.db:GetDefaultDB
	DEFAULT_DB = 'DefaultDB',
	registered = {},
	types = { SQLITE = 1, MYSQL = 2 },
	-- If we need to transform...
	dataTypes = {
		-- SQLite
		{
			INT = 'INTEGER',
			INTEGER = 'INTEGER',
			TINYINT = 'INTEGER',
			SMALLINT = 'INTEGER',
			MEDIUMINT = 'INTEGER',
			BIGINT = 'INTEGER',
			YEAR = 'INTEGER',
			INT1 = 'INTEGER',
			INT2 = 'INTEGER',
			INT3 = 'INTEGER',
			INT4 = 'INTEGER',
			INT8 = 'INTEGER',

			CHARACTER = 'TEXT',
			VARCHAR = 'TEXT',
			VARYING = 'TEXT',
			NCHAR = 'TEXT',
			NVARCHAR = 'TEXT',
			TEXT = 'TEXT',
			CLOB = 'TEXT',
			DATE = 'TEXT',
			TIME = 'TEXT',
			DATETIME = 'TEXT',
			TIMESTAMP = 'TEXT',
			LONGTEXT = 'TEXT',

			BLOB = 'BLOB',
			LONGBLOB = 'BLOB',
			JSON = 'BLOB',
			BINARY = 'BLOB',

			REAL = 'REAL',
			DOUBLE = 'REAL',
			FLOAT = 'REAL',

			NUMERIC = 'NUMERIC',
			DECIMAL = 'NUMERIC',
			BOOLEAN = 'NUMERIC',
		},
		-- MySQL
		{
			BOOL = 'TINYINT',
			BOOLEAN = 'TINYINT',
			CHARACTER = 'VARCHAR',
			FIXED = 'DECIMAL',
			FLOAT4 = 'FLOAT',
			FLOAT8 = 'DOUBLE',
			INT1 = 'TINYINT',
			INT2 = 'SMALLINT',
			INT3 = 'MEDIUMINT',
			INT4 = 'INT',
			INT8 = 'BIGINT',
			LONG = 'MEDIUMTEXT',
			MIDDLEINT = 'MEDIUMINT',
			NUMERIC = 'DECIMAL',
		},
	}
}

function TeraLib.db:GetDriver()
	return self.activeDriver
end

function TeraLib.db:Register( name, body )
	self.registered[ name ] = body
end

function TeraLib.db:Get( name )
	return self.registered[ name ]
end

-- Shared database registered as DEFAULT_DB, the built-in SQLite if there is none
function TeraLib.db:GetDefaultDB()
	return self.registered[ self.DEFAULT_DB ] or self.registered[ self.BUILTIN_SQLITE ]
end

--[[
	Register the shared database returned by GetDefaultDB, in the db phase.
	Connecting it and moving the data of the addons from the built-in SQLite is up to the developer
	@param db table - instance from TeraLib.db:New
]]--
function TeraLib.db:RegisterDefaultDB( db )

	self:Register( self.DEFAULT_DB, db )
	TeraLib.logger:Info( 'DB', 'The default database is registered' )

end

function TeraLib.db:New( dbData )
	return self.activeDriver:New( dbData )
end

function TeraLib.db:GetType()
	return self.activeType
end

if SERVER then
	AddCSLuaFile( 'teralib/db/base.lua' )
	AddCSLuaFile( 'teralib/db/sqlite.lua' )
end

local sqliteDriver = include( 'teralib/db/sqlite.lua' )

local function selectDriver()

	-- MySQLoo is a server binary module, the client always uses SQLite
	if CLIENT then return sqliteDriver end

	local hasMySQLoo = util.IsBinaryModuleInstalled( 'mysqloo' )
	TeraLib.PrintLoad( 'MySQLoo is ' .. ( hasMySQLoo and '' or 'NOT ' ) .. 'installed' )

	if not hasMySQLoo then
		TeraLib.PrintLoad( 'Fallback to built-in SQLite driver' )
		return sqliteDriver
	end

	TeraLib.PrintLoad( 'Loading MySQLoo driver...' )
	return include( 'teralib/db/mysqloo.lua' )

end

TeraLib.db.activeDriver = selectDriver()
TeraLib.db.activeType = TeraLib.db.activeDriver.dbType
TeraLib.PrintLoad( 'SQL driver type loaded: ' .. ( TeraLib.db:GetType() == TeraLib.db.types.SQLITE and 'SQLite' or 'MySQL' ) )

-- Built-in SQLite database on both sides whatever the active driver is: sv.db on the server, cl.db on the client
local builtinDB = sqliteDriver:New()
builtinDB:Connect()
TeraLib.db:Register( TeraLib.db.BUILTIN_SQLITE, builtinDB )

TeraLib.SetReady( 'db' )
