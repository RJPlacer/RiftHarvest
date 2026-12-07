local Scenery = require(script.Parent.Scenery)
local Landscape = {}

function Landscape.build(world)
	local terrain = workspace.Terrain
	-- Include the meadow edge and the valley entrance so the two surfaces overlap.
	terrain:FillBlock(CFrame.new(0, -6, 432), Vector3.new(224, 12, 256), Enum.Material.Ground)
	local grove = Instance.new("Folder")
	grove.Name, grove.Parent = "Grimhorn Foothills", world.root
	for _, side in { -1, 1 } do
		terrain:FillBlock(CFrame.new(side * 69, -3.8, 420), Vector3.new(104, 8, 186), Enum.Material.Grass)
		terrain:FillBlock(CFrame.new(side * 81, -3.8, 579), Vector3.new(28, 8, 142), Enum.Material.Grass)
		for i = 1, 5 do
			local r = 26 + i % 3 * 6
			local x, z = side * (67 + 10 * (i % 2)), 342 + 35 * i + side * 7
			terrain:FillBall(Vector3.new(x, -r + 4 + i % 3, z), r, Enum.Material.Grass)
			Scenery.tree(grove, Vector3.new(x + side * 12, 0.15, z - 18), 0.95 + i % 3 * 0.17, i % 2 + 1)
			Scenery.tree(grove, Vector3.new(side * (24 + i % 3 * 7), 0.2, z + 8), 0.82 + i % 2 * 0.13, 2)
		end
	end
	-- Pick fields beyond buildings, paths and the bridge cutout for animated grass.
	for _, patch in
		{
			{ 157, 74, 83, 77 },
			{ -161, 24, 98, 82 },
			{ -156, 118, 96, 64 },
			{ 126, 224, 64, 132 },
		}
	do
		terrain:FillBlock(
			CFrame.new(patch[1], -3.65, patch[2]),
			Vector3.new(patch[3], 8, patch[4]),
			Enum.Material.Grass
		)
	end
	for _, p in
		{
			Vector3.new(-149, 0, 22),
			Vector3.new(156, 0, 56),
			Vector3.new(-171, 0, 111),
			Vector3.new(137, 0, 237),
		}
	do
		terrain:FillBall(Vector3.new(p.X, -21, p.Z), 26, Enum.Material.Grass)
		Scenery.tree(grove, p + Vector3.new(10, 2.8, 1), 1.25, if p.X < 0 then 1 else 2)
	end
	-- Paint a continuous valley trail without adding a second collision surface.
	Scenery.part(
		grove,
		"Old Grimhorn road",
		Vector3.new(11.5, 0.18, 238),
		CFrame.new(0, 0.41, 400),
		Color3.fromRGB(119, 102, 77),
		Enum.Material.Ground,
		false
	)
end

return Landscape
