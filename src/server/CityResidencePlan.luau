-- Fixed placements and interior layout data. Local +Z faces the public yard.
local Residential = {}

Residential.CompletedSites = {
	["Noble estate"] = true,
	["West family houses"] = true,
	["East artisan homes"] = true,
}

Residential.Plots = {
	{
		name = "West family hall house",
		site = "West family houses",
		use = "family",
		x = -79,
		z = 290.7,
		halfWidth = 18,
		halfDepth = 13.2,
		west = -98.5,
		east = -59.5,
		north = 273.2,
		south = 304,
	},
	{
		name = "Weaver's house",
		site = "East artisan homes",
		use = "weaver",
		x = 69,
		z = 286,
		halfWidth = 12.5,
		halfDepth = 11,
		west = 55,
		east = 83,
		north = 270.7,
		south = 303,
		roof = "clay",
		seed = 190311,
		rise = 7.4,
		bedding = { 117, 76, 93 },
	},
	{
		name = "Bookbinder's house",
		site = "East artisan homes",
		use = "binder",
		x = 100.5,
		z = 286,
		halfWidth = 12.5,
		halfDepth = 11,
		west = 86.5,
		east = 114.5,
		north = 270.7,
		south = 303,
		roof = "slate",
		seed = 190312,
		rise = 8.1,
		bedding = { 81, 104, 107 },
	},
	{
		name = "Upper Ward manor",
		site = "Noble estate",
		use = "manor",
		x = -72,
		z = 218.8,
		halfWidth = 22,
		halfDepth = 10.5,
		west = -95.5,
		east = -48.5,
		north = 203.75,
		south = 235,
		roof = "slate",
		seed = 190313,
		rise = 8.5,
	},
}

Residential.ArtisanStair = { x = -8.7, width = 6, fromZ = 5.3, toZ = -6.25, count = 16 }
Residential.ManorStair = { x = 8.5, width = 6, fromZ = 5.2, toZ = -5.7, count = 16 }
Residential.Floor = 0.24
Residential.Loft = 10
Residential.Eave = 20.2

local function path(name, site, x1, x2, z1, z2)
	return { name = name, site = site, bounds = { x1 = x1, x2 = x2, z1 = z1, z2 = z2 } }
end

Residential.Paths = {
	path("West side passage", "West family houses", -110, -102, 291.5, 305),
	path("Family south yard", "West family houses", -102, -75.5, 299.9, 305),
	path("Artisans' yard entry", "East artisan homes", 114.6, 120, 291.5, 305),
	path("Shared artisan forecourt", "East artisan homes", 65.8, 114.6, 298, 305),
	path("Weaver's threshold", "East artisan homes", 66.2, 71.8, 297, 298),
	path("Binder's threshold", "East artisan homes", 97.7, 103.3, 297, 298),
	path("Manor entrance court", "Noble estate", -81.5, -63.8, 229.3, 235),
	path("Manor kitchen court", "Noble estate", -63.8, -36, 229.3, 235),
	path("Manor service yard", "Noble estate", -48.5, -36, 214, 229.3),
}

return Residential
