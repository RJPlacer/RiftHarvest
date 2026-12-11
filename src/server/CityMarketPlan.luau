-- Coordinates describe an intact ward. Local building +Z is south.
local Market = {}

local function rect(x1, x2, z1, z2)
	return { x1 = x1, x2 = x2, z1 = z1, z2 = z2 }
end

Market.Floor = 0.18
Market.LodgingFloor = 10.6
Market.Stair = { fromX = 1.6, toX = -11, z = -4.6, width = 6, steps = 16 }
Market.Inn = { site = "Inn and stable yard", x = -68.5, z = 461.75, w = 16, d = 8.2, eave = 21, rise = 6.8 }

Market.Lodging = {
	dividerX = 5.8,
	westRoomZ = 3.1,
	westDoorX = -3.5,
	eastDoorZ = 0.75,
	doorWidth = 5.4,
}
Market.Stable = { site = Market.Inn.site, x = -97.5, z = 457.75, w = 5.5, d = 4.3, eave = 9, rise = 3.2 }
Market.Hall = { site = "Merchant hall", x = 76, z = 461.5, w = 22, d = 8.4, eave = 12.7, rise = 6.2 }

Market.Stalls = {
	{ name = "Orchard stall", x = -21, z = 418, facing = 1, cloth = { 156, 117, 65 }, stock = "fruit" },
	{ name = "Pottery stall", x = -21, z = 453.2, facing = 1, cloth = { 99, 124, 111 }, stock = "pots" },
	{ name = "Wool and linen stall", x = 21, z = 418, facing = -1, cloth = { 133, 75, 70 }, stock = "cloth" },
}

Market.Aisles = {
	rect(-11, 11, 410, 463),
	rect(-31, 31, 429, 443),
}

Market.Paths = {
	{ name = "Inn public approach", bounds = rect(-64.3, -55.7, 443, 454) },
	{ name = "Inn service yard", bounds = rect(-108, -74, 470, 477) },
	{ name = "Stable handling yard", bounds = rect(-108, -90, 461.6, 470) },
	{ name = "Hall public approach", bounds = rect(60.2, 68.8, 443, 453.6) },
	{ name = "Merchant loading court", bounds = rect(98, 112, 454.25, 469.75) },
}

return Market
