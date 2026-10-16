TeraLib.Logger = TeraLib.Logger or {}

TeraLib.Logger.Levels = {
	DEBUG = 1,
	INFO = 2,
	WARN = 3,
	ERROR = 4,
	FATAL = 5,
}

TeraLib.Logger.MinLevel = TeraLib.Logger.Levels.INFO

TeraLib.Logger.Colors = {
	[TeraLib.Logger.Levels.DEBUG] = Color(150, 150, 150),
	[TeraLib.Logger.Levels.INFO] = Color(100, 200, 255),
	[TeraLib.Logger.Levels.WARN] = Color(255, 200, 0),
	[TeraLib.Logger.Levels.ERROR] = Color(255, 100, 100),
	[TeraLib.Logger.Levels.FATAL] = Color(255, 0, 0),
}

TeraLib.Logger.Prefixes = {
	[TeraLib.Logger.Levels.DEBUG] = '[DEBUG]',
	[TeraLib.Logger.Levels.INFO] = '[INFO]',
	[TeraLib.Logger.Levels.WARN] = '[WARN]',
	[TeraLib.Logger.Levels.ERROR] = '[ERROR]',
	[TeraLib.Logger.Levels.FATAL] = '[FATAL]',
}

function TeraLib.Logger:Log( level, category, message, ... )
	if level < self.MinLevel then return end

	local prefix = self.Prefixes[level] or '[UNKNOWN]'
	local color = self.Colors[level] or Color(255, 255, 255)
	local timestamp = os.date('%H:%M:%S')

	local formatted = string.format(message, ...)
	local fullMessage = string.format('[TeraLib] %s: %s %s: %s', timestamp, category, prefix, formatted)

	MsgC(color, fullMessage .. '\n')

	if level >= self.Levels.ERROR then
		debug.Trace()
	end
end

function TeraLib.Logger:Debug( category, message, ... )
	self:Log(self.Levels.DEBUG, category, message, ... )
end

function TeraLib.Logger:Info( category, message, ... )
	self:Log(self.Levels.INFO, category, message, ... )
end

function TeraLib.Logger:Warn( category, message, ... )
	self:Log(self.Levels.WARN, category, message, ... )
end

function TeraLib.Logger:Error( category, message, ... )
	self:Log(self.Levels.ERROR, category, message, ... )
end

function TeraLib.Logger:Fatal( category, message, ... )
	self:Log(self.Levels.FATAL, category, message, ... )
end

function TeraLib.Logger:SetMinLevel( level )
	self.MinLevel = level
	self:Info('Logger', 'Minimum log level set to %s', self.Prefixes[level])
end

if not TeraLib.PrintLoad then
	function TeraLib.PrintLoad( message )
		TeraLib.Logger:Info('Core', message)
	end
end