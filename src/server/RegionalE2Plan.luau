-- E2 only extends the western woodland allocation; no native terrain writes.
local Woodland = {}
Woodland.Seed = 190902
Woodland.Bounds = { x1 = -256, x2 = -106, z1 = 1060, z2 = 1290 }
Woodland.TreeBudget = 60
Woodland.NewTreeBudget = 36
Woodland.PartBudget = 3400
Woodland.Spacing = 10.5
Woodland.Buffer = 10

local function noise01(x, z, salt)
	local n = math.sin(x * 127.1 + z * 311.7 + salt * 74.7 + Woodland.Seed * 0.057) * 43758.5453
	return n - math.floor(n)
end
Woodland.random01 = noise01

local function inside(bounds, x, z, margin)
	return x >= bounds.x1 + margin
		and x <= bounds.x2 - margin
		and z >= bounds.z1 + margin
		and z <= bounds.z2 - margin
end

function Woodland.safe(plan, field, x, z, radius)
	if not inside(Woodland.Bounds, x, z, radius) then
		return false
	end
	for _, zone in plan.Zones do
		if zone.name ~= "Western woodland" and inside(zone, x, z, -radius - 3) then
			return false
		end
	end
	for _, sign in plan.Signs do
		if (x - sign[1]) ^ 2 + (z - sign[2]) ^ 2 < (radius + 5) ^ 2 then
			return false
		end
	end
	local c = field.column(x, z)
	if c.water or c.material ~= "Grass" or c.caveWidth > 0 or c.roadEdge < Woodland.Buffer + radius then
		return false
	end
	if c.height < -12 or c.height > 48 then
		return false
	end
	for _, offset in { { radius, 0 }, { -radius, 0 }, { 0, radius }, { 0, -radius } } do
		local edge = field.column(x + offset[1], z + offset[2])
		if
			edge.water
			or edge.caveWidth > 0
			or edge.roadEdge < Woodland.Buffer
			or math.abs(edge.height - c.height) > 3.4
		then
			return false
		end
	end
	return true
end

local function farEnough(positions, x, z, spacing)
	for _, p in positions do
		if (p.x - x) ^ 2 + (p.z - z) ^ 2 < spacing ^ 2 then
			return false
		end
	end
	return true
end

local function site(field, x, z, replace)
	local c = field.column(x, z)
	local r = noise01(x, z, 7)
	local species = if c.height < 14
		then "Riverwood"
		elseif c.height > 22 or r < 0.28 then "Scots pine"
		else "Oak"
	local h = (if species == "Scots pine" then 17 else 13) + noise01(x, z, 8) * 6
	return {
		x = x,
		z = z,
		y = c.height,
		species = species,
		height = h,
		yaw = noise01(x, z, 9) * math.pi * 2,
		replace = replace,
	}
end

function Woodland.sites(plan, field, oldTrees)
	local sites = {}
	for _, old in oldTrees do
		if #sites >= Woodland.TreeBudget then
			break
		end
		if Woodland.safe(plan, field, old.x, old.z, 4) then
			table.insert(sites, site(field, old.x, old.z, true))
		end
	end
	if #sites >= Woodland.TreeBudget then
		return sites
	end
	local added = 0
	local b = Woodland.Bounds
	for z0 = b.z1 + 7, b.z2 - 15, 12 do
		for x0 = b.x1 + 7, b.x2 - 15, 12 do
			local x = x0 + noise01(x0, z0, 1) * 8
			local z = z0 + noise01(x0, z0, 2) * 8
			-- Keep small glades instead of filling every cell.
			local glade = ((x + 174) / 17) ^ 2 + ((z - 1198) / 21) ^ 2 < 1
			if
				not glade
				and noise01(x0, z0, 3) > 0.14
				and Woodland.safe(plan, field, x, z, 4)
				and farEnough(oldTrees, x, z, Woodland.Spacing)
				and farEnough(sites, x, z, Woodland.Spacing)
			then
				table.insert(sites, site(field, x, z, false))
				added += 1
				if added >= Woodland.NewTreeBudget or #sites >= Woodland.TreeBudget then
					return sites
				end
			end
		end
	end
	return sites
end

return Woodland
