
TeraLib.rand = TeraLib.rand or {}

local UINT32_LIMIT = 4294967296
local HASH_SEED = 5381
local HASH_MULTIPLIER = 33
local FLOAT_PRECISION = 1000000
local DEFAULT_CHANCE = 0.5
local COLOR_LIMIT = 256

local XORSHIFT_A = 13
local XORSHIFT_B = 17
local XORSHIFT_C = 5

local bxor, lshift, rshift = bit.bxor, bit.lshift, bit.rshift
local byte = string.byte

local function simpleHash( str )

	local hash = HASH_SEED

	for i = 1, #str do
		hash = ( hash * HASH_MULTIPLIER + byte( str, i ) ) % UINT32_LIMIT
	end

	return hash

end

local function seededRandom( seed )

	seed = seed % UINT32_LIMIT
	if seed == 0 then seed = 1 end

	return function()
		seed = bxor( seed, lshift( seed, XORSHIFT_A ) ) % UINT32_LIMIT
		seed = bxor( seed, rshift( seed, XORSHIFT_B ) )
		seed = bxor( seed, lshift( seed, XORSHIFT_C ) ) % UINT32_LIMIT

		return seed
	end

end

local function randomFromString( str )
	return seededRandom( simpleHash( str ) )
end

local function randomFromKey( baseStr, key )
	return seededRandom( simpleHash( baseStr .. '_' .. key ) )
end

local function randInt( rng, min, max )
	return min + ( rng() % ( max - min + 1 ) )
end

local function randFloat01( rng )
	return ( rng() % FLOAT_PRECISION ) / FLOAT_PRECISION
end

local function randFloatRange( rng, min, max )
	return min + randFloat01( rng ) * ( max - min )
end

local function randBool( rng, chance )
	return randFloat01( rng ) < ( chance or DEFAULT_CHANCE )
end

local function randChoice( rng, tbl )
	return tbl[ randInt( rng, 1, #tbl ) ]
end

local function randColor( rng, alpha )
	return Color( rng() % COLOR_LIMIT, rng() % COLOR_LIMIT, rng() % COLOR_LIMIT, alpha or COLOR_LIMIT - 1 )
end

TeraLib.rand.SimpleHash = simpleHash
TeraLib.rand.SeededRandom = seededRandom
TeraLib.rand.FromString = randomFromString
TeraLib.rand.FromKey = randomFromKey
TeraLib.rand.Int = randInt
TeraLib.rand.Float01 = randFloat01
TeraLib.rand.FloatRange = randFloatRange
TeraLib.rand.Bool = randBool
TeraLib.rand.Choice = randChoice
TeraLib.rand.Color = randColor

TeraLib.SetReady( 'rand' )
