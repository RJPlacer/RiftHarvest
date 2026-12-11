local Plan = {}

local function rect(x1, x2, z1, z2)
	return { x1 = x1, x2 = x2, z1 = z1, z2 = z2 }
end

Plan.Cathedral = rect(-215, -150, 391, 424)
Plan.Cemetery = rect(-215, -150, 447, 497)
Plan.Nave = { x = -184, z = 407.5, w = 23, d = 12, floor = 0.18, eave = 19.3, rise = 9.8, entry = 5 }
Plan.Choir = { x1 = -23, x2 = -15.5, y = 9.65, stairFrom = -4.1, stairZ = -8.8, width = 6, steps = 15 }
Plan.Chapel = { x = -201, z = 476, w = 8.4, d = 7, eave = 10, rise = 4.2 }
Plan.Paths = {
	{ name = "Cathedral forecourt", bounds = rect(-184.25, -173.75, 419.5, 429) },
	{ name = "Cemetery central walk", bounds = rect(-183, -175, 443, 494) },
	{ name = "Cemetery chapel approach", bounds = rect(-192.6, -175, 472.4, 479.6) },
}
return Plan
