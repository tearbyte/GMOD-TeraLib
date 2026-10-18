
local UNKNOWN_PREFIX = '[UNKNOWN]'

TeraLib.logger = TeraLib.logger or {}

TeraLib.logger.levels = {
	DEBUG = 1,
	INFO = 2,
	WARN = 3,
	ERROR = 4,
	FATAL = 5,
}

TeraLib.logger.MinLevel = TeraLib.logger.levels.INFO

TeraLib.logger.colors = {
	[ TeraLib.logger.levels.DEBUG ] = Color( 150, 150, 150 ),
	[ TeraLib.logger.levels.INFO ] = Color( 100, 200, 255 ),
	[ TeraLib.logger.levels.WARN ] = Color( 255, 200, 0 ),
	[ TeraLib.logger.levels.ERROR ] = Color( 255, 100, 100 ),
	[ TeraLib.logger.levels.FATAL ] = Color( 255, 0, 0 ),
}

TeraLib.logger.prefixes = {
	[ TeraLib.logger.levels.DEBUG ] = '[DEBUG]',
	[ TeraLib.logger.levels.INFO ] = '[INFO]',
	[ TeraLib.logger.levels.WARN ] = '[WARN]',
	[ TeraLib.logger.levels.ERROR ] = '[ERROR]',
	[ TeraLib.logger.levels.FATAL ] = '[FATAL]',
}

function TeraLib.logger:Log( level, category, message, ... )

	if level < self.MinLevel then return end

	local prefix = self.prefixes[ level ] or UNKNOWN_PREFIX
	local color = self.colors[ level ] or color_white
	local timestamp = os.date( '%H:%M:%S' )

	local formatted = string.format( message, ... )
	local fullMessage = string.format( '[TeraLib] %s: %s %s: %s', timestamp, category, prefix, formatted )

	MsgC( color, fullMessage .. '\n' )

	if level < self.levels.ERROR then return end
	debug.Trace()

end

function TeraLib.logger:Debug( category, message, ... )
	self:Log( self.levels.DEBUG, category, message, ... )
end

function TeraLib.logger:Info( category, message, ... )
	self:Log( self.levels.INFO, category, message, ... )
end

function TeraLib.logger:Warn( category, message, ... )
	self:Log( self.levels.WARN, category, message, ... )
end

function TeraLib.logger:Error( category, message, ... )
	self:Log( self.levels.ERROR, category, message, ... )
end

function TeraLib.logger:Fatal( category, message, ... )
	self:Log( self.levels.FATAL, category, message, ... )
end

function TeraLib.logger:SetMinLevel( level )

	self.MinLevel = level
	self:Info( 'Logger', 'Minimum log level set to %s', self.prefixes[ level ] )

end

if not TeraLib.PrintLoad then

	function TeraLib.PrintLoad( message )
		TeraLib.logger:Info( 'Core', message )
	end

end
