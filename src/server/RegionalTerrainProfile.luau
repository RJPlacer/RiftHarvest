-- Deterministic profile shared by the voxel writer, placement and offline checks.
local Profile = {}

local function blend(a, b, amount)
	return a + (b - a) * amount
end

local function smooth(low, high, value)
	local t = math.clamp((value - low) / (high - low), 0, 1)
	return t * t * (3 - 2 * t)
end

local function segments(points, halfWidth)
	local lines = {}
	for i = 2, #points do
		local a, b = points[i - 1], points[i]
		local dx, dz = b.x - a.x, b.z - a.z
		table.insert(lines, {
			start = a,
			finish = b,
			dx = dx,
			dz = dz,
			inverseLengthSquared = 1 / (dx * dx + dz * dz),
			halfWidth = halfWidth,
		})
	end
	return lines
end

local function nearest(lines, x, z, preferWide)
	local best, distance, progress = nil, math.huge, 0
	local bestClearance = math.huge
	for _, leg in lines do
		local rx, rz = x - leg.start.x, z - leg.start.z
		local t = math.clamp((rx * leg.dx + rz * leg.dz) * leg.inverseLengthSquared, 0, 1)
		local dx, dz = rx - t * leg.dx, rz - t * leg.dz
		local d = math.sqrt(dx * dx + dz * dz)
		local clearance = d - (if preferWide then leg.halfWidth else 0)
		if clearance < bestClearance then
			best, distance, progress, bestClearance = leg, d, t, clearance
		end
	end
	return best, distance, progress
end

local function ellipse(site)
	local sinAngle, cosAngle = math.sin(site.angle), math.cos(site.angle)
	return function(x, z)
		local dx, dz = x - site.x, z - site.z
		local run = (dx * cosAngle - dz * sinAngle) / site.rx
		local cross = (dx * sinAngle + dz * cosAngle) / site.rz
		return math.sqrt(run * run + cross * cross)
	end
end

function Profile.create(plan)
	local bounds, join = plan.Bounds, plan.Join
	local seed = plan.Seed / 1019
	local ridges = {}
	for _, ridge in plan.Ridges do
		table.insert(ridges, { shape = ellipse(ridge), rise = ridge.rise })
	end
	local roads = {}
	for _, route in plan.Routes do
		for _, leg in segments(route.points, route.halfWidth) do
			table.insert(roads, leg)
		end
	end
	local river = segments(plan.River, 0)
	local cave = segments(plan.Cave.points, 0)
	local lake = ellipse(plan.Lake)

	local function roadAt(x, z)
		local leg, distance, t = nearest(roads, x, z, true)
		return blend(leg.start.y, leg.finish.y, t), distance - leg.halfWidth
	end

	local function caveAt(x, z)
		local leg, distance, t = nearest(cave, x, z, false)
		local radius = plan.Cave.radius + math.noise(x / 18, z / 21, seed + 6) * 2.0
		local rim = radius - distance
		if rim < -2 then
			return nil, nil, 0
		end
		local floor = blend(leg.start.y, leg.finish.y, t)
		local arch = math.sqrt(math.max(0, 1 - (distance / radius) ^ 2))
		local height = 6.5 + (plan.Cave.height - 6.5) * arch
		height += math.noise(x / 16, z / 19, seed + 9) * 1.15
		return floor, floor + height, smooth(-2, 2, rim)
	end

	local function column(x, z)
		local foundation = -7 + (z - bounds.z1) * 0.021
		local broad = math.noise(x / 94, z / 112, seed) * 17
		local banks = math.noise(x / 31, z / 41, seed + 3) * 6
		local hill = 0
		for _, ridge in ridges do
			local weight = math.max(0, 1 - ridge.shape(x, z) ^ 1.65)
			hill += weight ^ 1.7 * ridge.rise
		end
		local rockRelief = math.noise(x / 16, z / 20, seed + 2) * 12 * smooth(9, 56, hill)
		local ground = foundation + broad + banks + math.min(hill, 126) + rockRelief

		local rimDistance = math.min(x - bounds.x1, bounds.x2 - x, bounds.z2 - z)
		ground = blend(-33, ground, smooth(6, 78, rimDistance))
		local apronHeight = blend(join.y, -29, smooth(112, 185, math.abs(x)))
		ground = blend(apronHeight, ground, smooth(join.z + 9, join.z + 58, z))

		local roadHeight, roadEdge = roadAt(x, z)
		ground = blend(ground, roadHeight, 1 - smooth(4, 23, roadEdge))
		if math.abs(x - join.x) <= join.width / 2 + 3 and z < join.apronEnd then
			-- Let the engineered seam sit above the smoothed native shoulder.
			ground = math.min(ground, join.y - 0.98 * (1 - smooth(join.z + 13, join.apronEnd, z)))
		end

		local leg, distance, t = nearest(river, x, z, false)
		local riverRadius = blend(leg.start.radius, leg.finish.radius, t)
		riverRadius += math.noise(x / 43, z / 47, seed + 5) * 4.3
		local channelEdge = riverRadius - distance
		local shoreline = (1 - lake(x, z)) * plan.Lake.rz
		shoreline += math.noise(x / 37, z / 40, seed + 7) * 6.0
		local waterEdge = math.max(channelEdge, shoreline)
		local cut = smooth(-12, 0.4, waterEdge)
		local basinDepth = 2.2 + smooth(0, 28, shoreline) * 9.0
		local riverDepth = 2.2 + smooth(0, 15, channelEdge) * 6.4
		local bed = plan.WaterY - math.max(basinDepth, riverDepth)
		ground = blend(ground, bed, cut)
		ground = math.min(ground, blend(-33, bounds.y2, smooth(0, 20, rimDistance)))
		local water = if waterEdge >= -1.2 and ground < plan.WaterY then plan.WaterY else nil

		local material = "Grass"
		if waterEdge > -8 and ground < plan.WaterY + 5 then
			material = if shoreline > -7 then "Mud" else "Sand"
		elseif roadEdge <= 0.8 then
			material = "Ground"
		elseif hill >= 51 and (hill > 80 or rockRelief > -1.7) then
			material = if rockRelief < -0.8 then "Slate" else "Rock"
		end

		local floor, ceiling, width
		if x <= plan.Cave.points[1].x + 18 and z >= 1188 and z <= 1248 then
			floor, ceiling, width = caveAt(x, z)
		end
		return {
			height = ground,
			water = water,
			material = material,
			roadEdge = roadEdge,
			caveFloor = floor,
			caveCeiling = ceiling,
			caveWidth = width or 0,
			shore = shoreline,
		}
	end

	return { column = column, roadAt = roadAt, caveAt = caveAt }
end

-- Cells can contain both solid and liquid occupancy at the shoreline.
function Profile.voxel(column, y, size)
	local top = math.min(y + size, column.height)
	local occupied = math.clamp((top - y) / size, 0, 1)
	local floor, ceiling = column.caveFloor, column.caveCeiling
	if floor and ceiling and occupied > 0 then
		local bore = math.max(0, math.min(top, ceiling) - math.max(y, floor))
		occupied = math.max(0, occupied - bore * column.caveWidth / size)
	end

	local liquid = 0
	if column.water then
		liquid = math.max(0, math.min(1, (column.water - y) / size) - occupied)
	end
	if occupied < 1 / 256 then
		occupied = 0
	end
	local material = if occupied == 0
		then "Air"
		elseif y + size < column.height - 10 then "Rock"
		else column.material
	return material, occupied, liquid
end

local function random01(x, z, salt, seed)
	local value = math.sin(x * 127.1 + z * 311.7 + salt * 74.7 + seed * 0.057) * 43758.5453
	return value - math.floor(value)
end

function Profile.trees(plan, field)
	local placements = {}
	local cell, bounds = plan.TreeCell, plan.Bounds
	for z0 = bounds.z1 + 36, bounds.z2 - 65, cell do
		for x0 = bounds.x1 + 38, bounds.x2 - 40, cell do
			local x = x0 + random01(x0, z0, 1, plan.Seed) * cell
			local z = z0 + random01(x0, z0, 2, plan.Seed) * cell
			local sample = field.column(x, z)
			local western = math.max(0, 1 - (((x + 189) / 117) ^ 2 + ((z - 1170) / 184) ^ 2))
			local eastern = math.max(0, 1 - (((x - 137) / 134) ^ 2 + ((z - 1260) / 140) ^ 2))
			local northern = math.max(0, 1 - (((x - 12) / 215) ^ 2 + ((z - 864) / 79) ^ 2))
			local density = 0.04 + 0.71 * western + 0.37 * eastern + 0.27 * northern
			if
				not sample.water
				and sample.roadEdge > 9
				and sample.caveWidth == 0
				and sample.height > -13
				and sample.height < 53
				and sample.material == "Grass"
				and random01(x0, z0, 3, plan.Seed) < density
			then
				-- Reject steeply sloped patches before allocating any scenery.
				local slope = math.max(
					math.abs(field.column(x + 3, z).height - field.column(x - 3, z).height),
					math.abs(field.column(x, z + 3).height - field.column(x, z - 3).height)
				)
				if slope <= 3.8 then
					table.insert(placements, {
						x = x,
						z = z,
						height = 10 + random01(x0, z0, 4, plan.Seed) * 9,
						yaw = random01(x0, z0, 5, plan.Seed) * 2 * math.pi,
						pine = western > 0.12 or sample.height > 22,
					})
					if #placements == plan.TreeBudget then
						return placements
					end
				end
			end
		end
	end
	return placements
end

return Profile
