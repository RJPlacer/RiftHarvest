local Profile = require(script.Parent.RegionalTerrainProfile)

local TerrainWriter = {}
local materials = {
	Air = Enum.Material.Air,
	Grass = Enum.Material.Grass,
	Ground = Enum.Material.Ground,
	Mud = Enum.Material.Mud,
	Sand = Enum.Material.Sand,
	Rock = Enum.Material.Rock,
	Slate = Enum.Material.Slate,
}

-- Assemble exactly one grid-aligned chunk. Sampling the same world column at a
-- chunk boundary gives the same profile as sampling it from a larger allocation.
local function channels(plan, profile, x1, x2, z1, z2)
	local cell, bounds = plan.Cell, plan.Bounds
	local xs, ys, zs = (x2 - x1) / cell, (bounds.y2 - bounds.y1) / cell, (z2 - z1) / cell
	local solidMaterial, solidOccupancy, liquidOccupancy =
		table.create(xs), table.create(xs), table.create(xs)
	for i = 1, xs do
		local columns = table.create(zs)
		local x = x1 + (i - 0.5) * cell
		for k = 1, zs do
			columns[k] = profile.column(x, z1 + (k - 0.5) * cell)
		end
		local byYMaterial, byYSolid, byYLiquid = table.create(ys), table.create(ys), table.create(ys)
		for j = 1, ys do
			local y = bounds.y1 + (j - 1) * cell
			local rowMaterial, rowSolid, rowLiquid = table.create(zs), table.create(zs), table.create(zs)
			for k = 1, zs do
				local material, solid, liquid = Profile.voxel(columns[k], y, cell)
				rowMaterial[k], rowSolid[k], rowLiquid[k] = materials[material], solid, liquid
			end
			byYMaterial[j], byYSolid[j], byYLiquid[j] = rowMaterial, rowSolid, rowLiquid
		end
		solidMaterial[i], solidOccupancy[i], liquidOccupancy[i] = byYMaterial, byYSolid, byYLiquid
	end
	return {
		SolidMaterial = solidMaterial,
		SolidOccupancy = solidOccupancy,
		LiquidOccupancy = liquidOccupancy,
	}
end

function TerrainWriter.write(terrain, plan, profile)
	local bounds, cell, chunk = plan.Bounds, plan.Cell, plan.Chunk
	assert(cell == 4 and chunk % cell == 0, "The regional writer requires native terrain grid alignment")
	for _, edge in bounds do
		assert(edge % cell == 0, "Every regional terrain bound must be grid-aligned")
	end
	assert(bounds.z1 == plan.Join.z, "Terrain must begin on the protected city join")
	local chunks, voxels = 0, 0
	for z1 = bounds.z1, bounds.z2 - cell, chunk do
		for x1 = bounds.x1, bounds.x2 - cell, chunk do
			local x2, z2 = math.min(x1 + chunk, bounds.x2), math.min(z1 + chunk, bounds.z2)
			local region = Region3.new(Vector3.new(x1, bounds.y1, z1), Vector3.new(x2, bounds.y2, z2))
			terrain:WriteVoxelChannels(region, cell, channels(plan, profile, x1, x2, z1, z2))
			local size = region.Size / cell
			voxels += size.X * size.Y * size.Z
			chunks += 1
			if chunks % 5 == 0 then
				task.wait()
			end
		end
	end
	return { Chunks = chunks, Voxels = voxels }
end

return TerrainWriter
