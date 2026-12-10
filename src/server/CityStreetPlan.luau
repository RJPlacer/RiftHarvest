-- Public works within the D1 road and land reservations. +Z is downhill here.
local Streets = {}

local function rect(x1, x2, z1, z2)
	return { x1 = x1, x2 = x2, z1 = z1, z2 = z2 }
end

local function drain(name, bounds, upstream, downstream)
	return { name = name, bounds = bounds, upstream = upstream, downstream = downstream }
end

Streets.Channel = {
	drain("Upper stone runnel", rect(222, 228, 398, 502), -4.42, -5.2),
	drain("Sloping eastern ditch", rect(222, 228, 502, 539), -5.2, -10.25),
	drain("Basin inlet", rect(220, 228, 539, 543), -10.25, -10.45),
	drain("Settling basin", rect(188, 220, 539, 548), -10.4, -11.45),
	drain("Culvert inlet", rect(211, 217, 548, 550), -11.45, -11.75),
	drain("Covered culvert", rect(211, 217, 550, 562), -11.75, -12.1),
	drain("South outfall", rect(211, 217, 562, 582), -12.1, -12.55),
}

Streets.Court = rect(78, 108, 401, 423)
Streets.Crossing = rect(222, 228, 480.5, 487.5)
Streets.CrossingApproach = rect(206, 222, 481, 487)
Streets.CulvertCap = rect(211, 217, 550, 562)
Streets.Cistern = { x = 95, z = 410 }
Streets.Hitch = { x = 26, z = 450 }
Streets.Lanterns = {
	{ name = "Upper approach lamp", x = -15, z = 207 },
	{ name = "Market junction lamp", x = -36, z = 425 },
	{ name = "Cistern court lamp", x = 104, z = 419 },
}
Streets.CompletedSites = {
	["Market square"] = true,
	["Public cistern court"] = true,
	["Drainage easement"] = true,
	["Settling and outfall reserve"] = true,
}

function Streets.invert(section, z)
	local fraction = (z - section.bounds.z1) / (section.bounds.z2 - section.bounds.z1)
	return section.upstream + (section.downstream - section.upstream) * fraction
end

return Streets
