-- Ashen Hollow's street plan. X/Z coordinates; +Z leads south toward Grimhorn.
-- Cottages are 30x24 studs before rotation; roofs extend slightly farther.
local Plan = {}
-- [Origins18.2.4] Independent western church precinct, beyond the perimeter moat.
Plan.ChurchX, Plan.ChurchZ = -336, 144
Plan.Houses = {
	{ -97, 106, -90 },
	{ -49, 106, 90 },
	{ -97, 151, -90 },
	{ -49, 151, 90 },
	{ -97, 196, -90 },
	{ -49, 196, 90 },
	{ 54, 202, -90 },
	{ 102, 202, 90 },
}
-- Each street has a purpose: residential, chapel, market, plaza or eastern district.
-- { x1, z1, x2, z2, width }; all segments are axis-aligned.
Plan.Roads = {
	-- Reconnect the former church site to the northern and western royal roads.
	{ 0, -92, 0, 82, 14 },
	{ -58, 15, 48, 15, 14 },
	-- Western drawbridge road -> southbound side lane -> church forecourt.
	{ -272, 15, -272, 228, 12 },
	{ -336, 228, -272, 228, 12 },
	{ -117, 15, -117, -89, 6 },
	{ -89, 15, -89, 5, 6 },
	{ -73, 54, 0, 54, 6 },
	{ -58, 5, -58, 54, 6 },
	{ 0, 54, 48, 54, 7 },
	{ 37, 47, 37, 54, 6 },

	{ -73, 15, -73, 218, 10 },
	{ -73, 40, -58, 40, 7 },
	{ -58, 23, -58, 40, 7 },
	{ -73, 82, 0, 82, 8 },
	{ -73, 128, 0, 128, 8 },
	{ 0, 120, 22, 120, 11 },
	{ 0, 82, 48, 82, 8 },
	{ 48, -92, 48, 82, 8 },
	{ 0, -92, 48, -92, 8 },
	{ 44, 82, 44, 98, 8 },
	{ 48, 76, 62, 76, 6 },
	{ 62, 65, 62, 76, 5 },
	{ 44, 142, 44, 174, 8 },
	{ 0, 174, 78, 174, 10 },
	{ 78, 174, 78, 222, 10 },
	{ 104, -35, 112, -35, 6 },
	{ 0, 110, -17, 110, 6 },
	-- Short paths align with all eight front doors.
	{ -73, 106, -82, 106, 5 },
	{ -73, 106, -64, 106, 5 },
	{ -73, 151, -82, 151, 5 },
	{ -73, 151, -64, 151, 5 },
	{ -73, 196, -82, 196, 5 },
	{ -73, 196, -64, 196, 5 },
	{ 78, 202, 69, 202, 5 },
	{ 78, 202, 87, 202, 5 },
}
Plan.PlazaX, Plan.PlazaZ = 44, 120
Plan.PlazaRadius = 22
Plan.PlazaHeight = 1.2

local function inRect(x, z, x1, x2, z1, z2, margin)
	return x >= x1 - margin and x <= x2 + margin and z >= z1 - margin and z <= z2 + margin
end

function Plan.reserved(x, z, margin)
	-- Extra canopy clearance on the precinct and its connecting lane.
	if
		inRect(x, z, Plan.ChurchX - 48, Plan.ChurchX + 48, Plan.ChurchZ - 68, Plan.ChurchZ + 88, margin + 12)
		or inRect(x, z, -278, -266, 15, 234, margin + 10)
		or inRect(x, z, -342, -266, 222, 234, margin + 10)
	then
		return true
	end
	-- Central First Fracture clearing: keep random scenery off the ruined plaza.
	if x * x + (z - 94) ^ 2 <= (18 + margin) ^ 2 then
		return true
	end
	if inRect(x, z, -106, -72, -48, 5, margin) or inRect(x, z, -156, -80, -164, -84, margin) then
		return true
	end
	for _, home in Plan.Houses do
		if inRect(x, z, home[1] - 16, home[1] + 16, home[2] - 18, home[2] + 18, margin) then
			return true
		end
	end
	for _, street in Plan.Roads do
		local w = street[5] / 2
		if
			inRect(
				x,
				z,
				math.min(street[1], street[3]) - w,
				math.max(street[1], street[3]) + w,
				math.min(street[2], street[4]) - w,
				math.max(street[2], street[4]) + w,
				margin
			)
		then
			return true
		end
	end
	return (x - Plan.PlazaX) ^ 2 + (z - Plan.PlazaZ) ^ 2 <= (28 + margin) ^ 2
		or inRect(x, z, -8, 8, 80, 228, margin)
		or inRect(x, z, 28, 72, 36, 68, margin)
		or inRect(x, z, -44, 44, -64, 52, margin)
end
return Plan
