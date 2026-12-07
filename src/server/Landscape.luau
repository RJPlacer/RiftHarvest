local Scenery = require(script.Parent.Scenery)
local Landscape = {}

function Landscape.build(world)
	local terrain = workspace.Terrain
	local function level(x1, x2, z1, z2, material)
		terrain:FillBlock(
			CFrame.new((x1 + x2) / 2, -6, (z1 + z2) / 2),
			Vector3.new(x2 - x1, 12, z2 - z1),
			material
		)
	end
	-- The meadow ends at Z=352; the corridor and valley overlap, at the same elevation.
	level(-112, 112, 348, 512, Enum.Material.Grass)
	level(-100, 100, 504, 764, Enum.Material.Grass)
	level(-8, 8, 348, 756, Enum.Material.Ground)
	-- Keep the clan buildings, farm, river, mine and gathering routes flat.
	for _, area in
		{
			{ -40, 72, 528, 580 },
			{ -64, -44, 520, 736 },
			{ 44, 72, 612, 664 },
		}
	do
		level(area[1], area[2], area[3], area[4], Enum.Material.Ground)
	end
	local grove = Instance.new("Folder")
	grove.Name, grove.Parent = "Grimhorn Foothills", world.root
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { terrain }
	ray.IgnoreWater = true
	local function treeAt(x, z, scale, variant)
		local hit = workspace:Raycast(Vector3.new(x, 25, z), Vector3.new(0, -40, 0), ray)
		if hit then
			Scenery.tree(grove, hit.Position, scale, variant)
		end
	end
	-- Shallow overlapping domes sit on the same land surface, well away from the trail.
	-- Unlike rectangular FillBlock patches, they taper into the continuous meadow.
	for _, side in { -1, 1 } do
		for i = 1, 4 do
			local r = 29 + (i % 3) * 4
			local x = side * (72 + 5 * (i % 2))
			local z = 366 + i * 30 + side * 3
			terrain:FillBall(Vector3.new(x, -r + 3 + i % 2, z), r, Enum.Material.Grass)
		end
	end
	-- Raycast after forming all hills so trunks do not float or disappear in their slopes.
	for _, side in { -1, 1 } do
		for i = 1, 6 do
			local z = 361 + i * 22 + math.sin(i * 3) * 6
			local x = side * (37 + (i * 19) % 50)
			treeAt(x, z, 0.82 + (i % 4) * 0.13, i % 2 + 1)
		end
	end
	Scenery.part(
		grove,
		"Old Grimhorn road",
		Vector3.new(11.5, 0.18, 162),
		CFrame.new(0, 0.22, 431),
		Color3.fromRGB(119, 102, 77),
		Enum.Material.Ground,
		false
	)
end

return Landscape
