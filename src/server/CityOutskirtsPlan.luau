local Plan = {}

local function rect(x1, x2, z1, z2)
	return { x1 = x1, x2 = x2, z1 = z1, z2 = z2 }
end
Plan.Seam = 588
Plan.EndZ = 740
Plan.Grade = -10
Plan.EdgeX = 124
Plan.Road = rect(-10, 10, 588, 740)
Plan.CrossLane = rect(-82, 82, 623, 632)
Plan.House = { x = 49, z = 650, w = 12.7, d = 8.4, eave = 11.1, rise = 5.1 }
Plan.Barn = { x = -49, z = 657, w = 15, d = 9, eave = 11.3, rise = 5.0 }
Plan.Field = rect(26, 115, 670, 727)
Plan.Well = { x = 20, z = 642 }
Plan.Paths = {
	rect(45.3, 52.7, 632, 641.7),
	rect(-53.5, -44.5, 632, 648.1),
	rect(-53.5, -44.5, 666, 675),
	rect(18, 22, 632, 639),
}
return Plan
