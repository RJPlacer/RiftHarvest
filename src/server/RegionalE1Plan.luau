-- Regional planning data. Coordinates are X east, +Z south, Y up in studs.
local Plan = {}

Plan.Seed = 190901
Plan.Cell = 4
Plan.Chunk = 64
Plan.Bounds = { x1 = -416, x2 = 416, z1 = 740, z2 = 1524, y1 = -64, y2 = 152 }
Plan.Join = { x = 0, z = 740, y = -9.98, width = 20, apronEnd = 764 }
Plan.Bridge = { x = -88, z1 = 928, z2 = 994, y = -4, width = 22 }
Plan.WaterY = -15
Plan.TreeBudget = 208
Plan.TreeCell = 18

local function point(x, z, y)
	return { x = x, z = z, y = y }
end

local function route(name, width, tier, points)
	return { name = name, halfWidth = width / 2, tier = tier, points = points }
end

Plan.Junction = point(-104, 1108, 4)
Plan.WoodlandTrailhead = point(-171, 1128, 10)
local junction = Plan.Junction
local woodlandFork = point(-205, 1173, 17)
local mineMouth = point(-296, 1210, 24)

Plan.Routes = {
	route("South trade road", 20, 1, {
		point(0, 740, -9.98),
		point(0, 788, -9.98),
		point(-34, 835, -8),
		point(-74, 891, -6),
		point(-88, 928, -4),
		point(-88, 994, -4),
		point(-101, 1047, 1),
		junction,
	}),
	route("Woodland loop", 10, 2, {
		junction,
		Plan.WoodlandTrailhead,
		woodlandFork,
		point(-237, 1230, 20),
		point(-187, 1268, 19),
		point(-126, 1232, 15),
		point(-104, 1173, 9),
		junction,
	}),
	route("Western mine approach", 10, 3, {
		woodlandFork,
		point(-247, 1178, 19),
		point(-273, 1203, 23),
		mineMouth,
	}),
	route("Wetland margin trail", 9, 2, {
		junction,
		point(-48, 1134, 4),
		point(10, 1148, 0),
		point(70, 1176, -5),
		point(128, 1187, -8),
		point(181, 1192, -8),
	}),
	route("Frontier approach", 10, 3, {
		junction,
		point(-73, 1175, 9),
		point(-40, 1231, 13),
		point(-10, 1295, 16),
		point(50, 1336, 22),
	}),
}

Plan.Cave = {
	points = {
		point(-290, 1209, 24),
		mineMouth,
		point(-314, 1214, 24),
		point(-332, 1224, 23.6),
		point(-353, 1227, 23.6),
	},
	radius = 10.8,
	height = 17.2,
}

-- The channel path continues through the lake and on to the east outlet.
Plan.River = {
	{ x = -416, z = 1024, radius = 12.0 },
	{ x = -282, z = 984, radius = 9.6 },
	{ x = -170, z = 967, radius = 12.2 },
	{ x = -88, z = 961, radius = 13.6 },
	{ x = 0, z = 971, radius = 12.0 },
	{ x = 82, z = 1003, radius = 16.2 },
	{ x = 150, z = 1059, radius = 14.8 },
	{ x = 210, z = 1092, radius = 17.2 },
	{ x = 284, z = 1099, radius = 11.3 },
	{ x = 350, z = 1118, radius = 10.2 },
	{ x = 416, z = 1109, radius = 12.2 },
}
Plan.Lake = { x = 210, z = 1092, rx = 93, rz = 68, angle = 0.16 }

-- Elongated, rotated masses build overlapping ridges, saddles and rocky shoulders.
Plan.Ridges = {
	{ x = -327, z = 1287, rx = 91, rz = 186, angle = -0.26, rise = 105 },
	{ x = -260, z = 1387, rx = 119, rz = 120, angle = 0.34, rise = 86 },
	{ x = -338, z = 1410, rx = 79, rz = 108, angle = -0.27, rise = 76 },
	{ x = 328, z = 1297, rx = 102, rz = 166, angle = -0.20, rise = 84 },
	{ x = 247, z = 1390, rx = 109, rz = 88, angle = 0.59, rise = 55 },
	{ x = -240, z = 846, rx = 97, rz = 91, angle = 0.37, rise = 30 },
	{ x = 286, z = 856, rx = 123, rz = 108, angle = -0.48, rise = 36 },
	{ x = 22, z = 1453, rx = 101, rz = 67, angle = -0.31, rise = 31 },
}

Plan.Zones = {
	{
		name = "South apron",
		x1 = -75,
		x2 = 75,
		z1 = 740,
		z2 = 856,
		tier = 1,
		use = "Staging and safe trade road",
	},
	{
		name = "Western woodland",
		x1 = -256,
		x2 = -106,
		z1 = 1060,
		z2 = 1290,
		tier = 2,
		use = "Riverwood and woodland wildlife",
	},
	{
		name = "Wetland habitat",
		x1 = 86,
		x2 = 323,
		z1 = 1063,
		z2 = 1211,
		tier = 2,
		use = "Reeds, shallow-water wildlife and a dry approach",
	},
	{
		name = "Iron seam",
		x1 = -363,
		x2 = -328,
		z1 = 1214,
		z2 = 1240,
		tier = 3,
		use = "Future mining inside the western ridge",
	},
	{
		name = "Outpost reserve",
		x1 = -31,
		x2 = 14,
		z1 = 1278,
		z2 = 1312,
		tier = 3,
		use = "Future abandoned road watch and retreat point",
	},
	{
		name = "Ancestral shrine reserve",
		x1 = -186,
		x2 = -166,
		z1 = 1239,
		z2 = 1258,
		tier = 2,
		use = "Future woodland landmark above the river",
	},
	{
		name = "Ridge overlook reserve",
		x1 = -265,
		x2 = -237,
		z1 = 1314,
		z2 = 1342,
		tier = 3,
		use = "Future trail with a view across the valley",
	},
	{
		name = "Infested wildlands reserve",
		x1 = 16,
		x2 = 280,
		z1 = 1305,
		z2 = 1470,
		tier = 4,
		use = "Future expedition branch behind the outpost",
	},
}

Plan.Signs = {
	{ 14.5, 780, "South road\nRiver bridge and woodland" },
	{ -121, 1094, "Regional junction\nForest west / lake east" },
	{ -245, 1193, "Western mine\nFollow the hillside track" },
	{ 170, 1201, "Wetland lookout\nKeep to the dry margin" },
	{ 1, 1293, "Old road watch\nOutpost reservation" },
	{ 59, 1336, "Infested frontier\nExpedition reservation" },
}

return Plan
