
TeraLib.db = {
	registered = {},
	types = { SQLITE = 1, MYSQL = 2 },
	-- If we need to transform...
	dataTypes = {
		-- SQLite
		{
			beginWord = 'BEGIN;',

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
			beginWord = 'START TRANSACTION;',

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

function TeraLib.db:New( dbData )
	return self.activeDriver:New( dbData )
end

function TeraLib.db:GetType()
	return self.activeType
end

local hasMySQLoo = util.IsBinaryModuleInstalled( 'mysqloo' )
TeraLib.PrintLoad( 'MySQLoo is ' .. ( hasMySQLoo and '' or 'NOT ' ) .. 'installed' )

if hasMySQLoo then

	TeraLib.PrintLoad( 'Loading MySQLoo driver...' )
	TeraLib.db.activeDriver = include( 'teralib/server/db/mysqloo.lua' )
	goto setType

end

--[[local hasTMySQL = util.IsBinaryModuleInstalled( 'tmysql' ) -- I... Why did I even put it here? I don't use tmysql
TeraLib.PrintLoad( 'TMySQL is ' .. ( hasMySQLoo and '' or 'NOT') .. ' installed' )
if hasTMySQL then
	TeraLib.PrintLoad( 'Connecting TMySQL driver...' )
	TeraLib.PrintLoad( 'Loading TMySQL...' )
	goto setType
end]]

TeraLib.PrintLoad( 'Fallback to built-in SQLite driver' )
TeraLib.db.activeDriver = include( 'teralib/server/db/sqlite.lua' )

::setType::
TeraLib.db.activeType = TeraLib.db.activeDriver.dbType
TeraLib.PrintLoad( 'SQL driver type loaded: ' .. ( TeraLib.db:GetType() == TeraLib.db.types.SQLITE and 'SQLite' or 'MySQL' ) )
