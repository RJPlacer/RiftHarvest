-- Vaeltharyn master plan. X east, +Z south; distances and elevations are in studs.
local Plan = {}

function Plan.rect(x1, x2, z1, z2)
	return { x1 = x1, x2 = x2, z1 = z1, z2 = z2 }
end

local rect = Plan.rect
Plan.Fortress = rect(-132, 132, -160, 129)
Plan.Ground = {
	rect(-242, 242, 129, 588), -- City terraces and the south approach
	rect(-182, -132, -160, 129), -- Western maintenance verge
	rect(132, 182, -160, 129), -- Eastern shoulder
	rect(-182, 182, -208, -160), -- Northern escape meadow
}

Plan.Grades = {
	{ z = -208, y = 0 },
	{ z = 151, y = 0 },
	{ z = 197, y = 6 },
	{ z = 310, y = 6 },
	{ z = 390, y = -4 },
	{ z = 502, y = -4 },
	{ z = 550, y = -10 },
	{ z = 588, y = -10 },
}

Plan.RoadClasses = {
	axis = { width = 22, priority = 5 },
	street = { width = 14, priority = 4 },
	service = { width = 12, priority = 3 },
	lane = { width = 8, priority = 2 },
	verge = { width = 8, priority = 1 },
}

Plan.Nodes = {
	Keep = { x = 0, z = 129 },
	Upper = { x = 0, z = 250 },
	Market = { x = 0, z = 436 },
	Service = { x = 0, z = 484 },
	Gate = { x = 0, z = 556 },
	Outskirts = { x = 0, z = 584 },
	WestUpper = { x = -126, z = 250 },
	WestLane = { x = -126, z = 288 },
	WestMarket = { x = -126, z = 436 },
	WestService = { x = -126, z = 484 },
	Cathedral = { x = -215, z = 436 },
	WestAlley = { x = -194, z = 288 },
	EastUpper = { x = 138, z = 250 },
	EastLane = { x = 138, z = 288 },
	EastMarket = { x = 138, z = 436 },
	EastService = { x = 138, z = 484 },
	EastAlley = { x = 210, z = 288 },
	Workshop = { x = 206, z = 484 },
	Outfall = { x = 206, z = 534 },
	WestTurn = { x = -126, z = 170 },
	VergeTurn = { x = -156, z = 170 },
	NorthWest = { x = -156, z = -194 },
	NorthMeadow = { x = -13, z = -194 },
	NorthSeam = { x = -13, z = -160 },
}

local function road(name, class, from, to)
	return { name = name, class = class, from = from, to = to }
end

Plan.Roads = {
	road("Royal approach", "axis", "Keep", "Upper"),
	road("Market approach", "axis", "Upper", "Market"),
	road("Gate Street", "axis", "Market", "Service"),
	road("South Gate approach", "axis", "Service", "Gate"),
	road("Outskirts road", "axis", "Gate", "Outskirts"),
	road("Upper cross street west", "street", "Upper", "WestUpper"),
	road("Upper cross street east", "street", "Upper", "EastUpper"),
	road("West residential street", "street", "WestUpper", "WestLane"),
	road("West district street", "street", "WestLane", "WestMarket"),
	road("West market service", "service", "WestMarket", "WestService"),
	road("Cathedral approach", "street", "WestMarket", "Cathedral"),
	road("Cathedral cross street", "street", "WestMarket", "Market"),
	road("Merchant cross street", "street", "Market", "EastMarket"),
	road("Rear market service west", "service", "WestService", "Service"),
	road("Rear market service east", "service", "Service", "EastService"),
	road("East residential street", "street", "EastUpper", "EastLane"),
	road("East district street", "street", "EastLane", "EastMarket"),
	road("East market service", "service", "EastMarket", "EastService"),
	road("Workshop deliveries", "service", "EastService", "Workshop"),
	road("Waterworks maintenance lane", "lane", "Workshop", "Outfall"),
	road("Future west alley", "lane", "WestLane", "WestAlley"),
	road("Future east alley", "lane", "EastLane", "EastAlley"),
	road("Upper verge path", "verge", "WestUpper", "WestTurn"),
	road("Meadow approach", "verge", "WestTurn", "VergeTurn"),
	road("Western maintenance verge", "verge", "VergeTurn", "NorthWest"),
	road("Northern meadow path", "verge", "NorthWest", "NorthMeadow"),
	road("Escape exit approach", "verge", "NorthMeadow", "NorthSeam"),
}

-- Existing meadow approach bends west around the C9 screen before reaching the new path.
Plan.EscapeLink = {
	{ x = 0, z = -153 },
	{ x = -13, z = -153 },
	Plan.Nodes.NorthSeam,
}

Plan.Market = rect(-31, 31, 410, 463)
Plan.Spawn = { x = -18, z = 573 }

Plan.Districts = {
	{ name = "Upper Ward", bounds = rect(-114, -24, 201, 243), access = "Upper", color = { 194, 165, 103 } },
	{
		name = "West Housing",
		bounds = rect(-115, -42, 267, 309),
		access = "WestLane",
		color = { 175, 180, 112 },
	},
	{
		name = "East Housing",
		bounds = rect(41, 125, 264, 309),
		access = "EastLane",
		color = { 175, 180, 112 },
	},
	{
		name = "Market Ward",
		bounds = rect(-116, 125, 398, 477),
		access = "Market",
		color = { 206, 168, 100 },
	},
	{
		name = "Cathedral Precinct",
		bounds = rect(-223, -145, 390, 501),
		access = "Cathedral",
		color = { 168, 154, 200 },
	},
	{
		name = "Workshop Ward",
		bounds = rect(158, 218, 445, 478),
		access = "Workshop",
		color = { 186, 127, 95 },
	},
	{ name = "Waterworks", access = "Outfall", color = { 117, 176, 174 } },
	{ name = "City Defenses", access = "Gate", color = { 163, 177, 190 } },
}

local function entry(roadName, x, z, toX, toZ, width)
	return { road = roadName, x = x, z = z, toX = toX, toZ = toZ, width = width }
end

local function site(name, district, bounds, purpose, access, kind)
	return {
		name = name,
		district = district,
		bounds = bounds,
		purpose = purpose,
		entry = access,
		kind = kind or "Building",
	}
end

Plan.Sites = {
	site(
		"Noble estate",
		"Upper Ward",
		rect(-105, -35, 203.75, 235), -- Allow for the projecting north chimney crowns.
		"Household hall, stair, kitchens and service yard",
		entry("Upper cross street west", -68, 235, -68, 250, 8)
	),
	site(
		"West family houses",
		"West Housing",
		rect(-110, -55, 273, 305),
		"Street doors, halls, sleeping lofts and rear courts",
		entry("West district street", -110, 295, -126, 295, 7)
	),
	site(
		"East artisan homes",
		"East Housing",
		rect(52, 120, 270, 306),
		"Ground-floor workrooms, family rooms and stairs",
		entry("East district street", 120, 295, 138, 295, 7)
	),
	site(
		"Market square",
		"Market Ward",
		Plan.Market,
		"Stall rows around a clear public crossing",
		nil,
		"Square"
	),
	site(
		"Inn and stable yard",
		"Market Ward",
		rect(-108, -47, 451, 473),
		"Common room, lodging stair and a separate stable yard",
		entry("West market service", -108, 464, -126, 464, 8)
	),
	site(
		"Merchant hall",
		"Market Ward",
		rect(42, 112, 450, 473),
		"Trade hall with weighing space, stockroom and cart access",
		entry("East market service", 112, 462, 138, 462, 8)
	),
	site(
		"Public cistern court",
		"Market Ward",
		rect(75, 111, 398, 423),
		"Covered water storage, collection court and maintenance access",
		entry("Merchant cross street", 93, 423, 93, 436, 6),
		"Water"
	),
	site(
		"Cathedral",
		"Cathedral Precinct",
		rect(-215, -150, 391, 424),
		"Nave, aisles, sacristy and a stair to a future upper level",
		entry("Cathedral approach", -179, 424, -179, 436, 9)
	),
	site(
		"Cathedral burial ground",
		"Cathedral Precinct",
		rect(-215, -150, 447, 497),
		"Burial plots and a processional walk facing the cathedral",
		entry("Cathedral approach", -179, 447, -179, 436, 8),
		"Open"
	),
	site(
		"Smithy and workshops",
		"Workshop Ward",
		rect(166, 211, 451, 474),
		"Ventilated forge bay, workbenches, quench yard and fuel store",
		entry("Workshop deliveries", 194, 474, 194, 484, 8)
	),
	site(
		"Drainage easement",
		"Waterworks",
		rect(220, 230, 398, 543),
		"Downhill ditch alignment with room for maintenance access",
		nil,
		"Water"
	),
	site(
		"Settling and outfall reserve",
		"Waterworks",
		rect(169, 220, 538, 550),
		"Land for a settling basin and southward discharge",
		entry("Waterworks maintenance lane", 206, 538, 206, 529, 6),
		"Water"
	),
	site(
		"Northwest wall shoulder",
		"City Defenses",
		rect(-228, -165, 149, 160),
		"Future curtain alignment beside the western verge",
		nil,
		"Wall"
	),
	site(
		"Northeast wall shoulder",
		"City Defenses",
		rect(153, 232, 149, 160),
		"Future curtain alignment on the eastern shoulder",
		nil,
		"Wall"
	),
	site(
		"West wall corridor",
		"City Defenses",
		rect(-238, -228, 149, 550),
		"Footings, wall walk and inspection clearances",
		nil,
		"Wall"
	),
	site(
		"East wall corridor",
		"City Defenses",
		rect(232, 242, 149, 550),
		"Footings and a wall walk clear of the drainage easement",
		nil,
		"Wall"
	),
	site(
		"South wall west of gate",
		"City Defenses",
		rect(-238, -15, 550, 562),
		"Carts enter through the reserved gate opening",
		nil,
		"Wall"
	),
	site(
		"South wall east of gate",
		"City Defenses",
		rect(15, 242, 550, 562),
		"Wall walk and internal patrol access",
		nil,
		"Wall"
	),
	site(
		"South city gate",
		"City Defenses",
		rect(-15, 15, 550, 562),
		"Gate passage, guard spaces and access to the wall walk",
		nil,
		"Gate"
	),
}

function Plan.contains(bounds, x, z)
	return x >= bounds.x1 and x <= bounds.x2 and z >= bounds.z1 and z <= bounds.z2
end

function Plan.overlaps(a, b)
	return a.x1 < b.x2 and b.x1 < a.x2 and a.z1 < b.z2 and b.z1 < a.z2
end

function Plan.grade(z)
	for i = 2, #Plan.Grades do
		local low, high = Plan.Grades[i - 1], Plan.Grades[i]
		if z <= high.z then
			local t = math.max(0, (z - low.z) / (high.z - low.z))
			return low.y + (high.y - low.y) * t
		end
	end
	return Plan.Grades[#Plan.Grades].y
end

function Plan.roadBounds(segment)
	local a, b = Plan.Nodes[segment.from], Plan.Nodes[segment.to]
	local half = Plan.RoadClasses[segment.class].width / 2
	if a.x == b.x then
		return rect(a.x - half, a.x + half, math.min(a.z, b.z), math.max(a.z, b.z))
	end
	return rect(math.min(a.x, b.x), math.max(a.x, b.x), a.z - half, a.z + half)
end

function Plan.accessBounds(entrance)
	local half = entrance.width / 2
	if entrance.x == entrance.toX then
		return rect(
			entrance.x - half,
			entrance.x + half,
			math.min(entrance.z, entrance.toZ),
			math.max(entrance.z, entrance.toZ)
		)
	end
	return rect(
		math.min(entrance.x, entrance.toX),
		math.max(entrance.x, entrance.toX),
		entrance.z - half,
		entrance.z + half
	)
end

return Plan
