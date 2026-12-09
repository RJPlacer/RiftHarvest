-- Renewable, accessible resources in all five free homelands.
local GrimhornTerrain = require(script.Parent.GrimhornTerrain)
local Resources = {}
local stone = Color3.fromRGB(83, 89, 88)
local oreColor = Color3.fromRGB(146, 112, 81)
local bark = Color3.fromRGB(95, 70, 46)
type Region = {
	id: string,
	name: string,
	mine: Vector3,
	wood: Vector3,
	herbs: Vector3,
	tree: string,
	mineName: string,
	vein: string,
	leaf: Color3,
	special: string?,
	specialAt: Vector3?,
}
local regions: { Region } = {
	{
		id = "Elf",
		name = "Sylvaris",
		mine = Vector3.new(-338, 0, -10048),
		wood = Vector3.new(-415, 0, -9990),
		herbs = Vector3.new(-401, 0, -10024),
		tree = "Silverleaf timber tree",
		mineName = "Sylvaris rootstone quarry",
		vein = "Rootstone iron seam",
		leaf = Color3.fromRGB(101, 145, 90),
	},
	{
		id = "Dwarf",
		name = "Irondeep",
		mine = Vector3.new(308, 0, -38),
		wood = Vector3.new(229, 0, 6),
		herbs = Vector3.new(239, 0, -35),
		tree = "Irondeep pine",
		mineName = "Irondeep ore gallery",
		vein = "Mountain iron seam",
		leaf = Color3.fromRGB(73, 106, 77),
	},
	{
		id = "Barbarian",
		name = "Grimhorn",
		mine = GrimhornTerrain.MineCenter,
		wood = Vector3.new(-27, 0, 592),
		herbs = Vector3.new(-13, 0, 611),
		tree = "Highland riverwood tree",
		mineName = "Grimhorn iron mine",
		vein = "Highland iron seam",
		leaf = Color3.fromRGB(119, 135, 66),
	},
	{
		id = "Vampire",
		name = "Nocthar",
		mine = Vector3.new(-600, 0, -24),
		wood = Vector3.new(-694, 0, 36),
		herbs = Vector3.new(-669, 0, -22),
		tree = "Crimson orchard tree",
		mineName = "Nocthar redstone mine",
		vein = "Redstone iron seam",
		leaf = Color3.fromRGB(119, 53, 70),
		special = "Nightleaf",
		specialAt = Vector3.new(-667, 0, -9),
	},
	{
		id = "Ghoul",
		name = "Hollow Marshes",
		mine = Vector3.new(705, 0, 36),
		wood = Vector3.new(594, 0, 45),
		herbs = Vector3.new(673, 0, 51),
		tree = "Marsh willow",
		mineName = "Hollow Marshes raised iron gallery",
		vein = "Bog-iron seam",
		leaf = Color3.fromRGB(96, 119, 64),
		special = "Bogreed",
		specialAt = Vector3.new(674, 0, 10),
	},
}

function Resources.build(world, World)
	local parent = Instance.new("Folder")
	parent.Name = "Renewable resource sites"
	parent.Parent = world.root
	local function block(group, name, size, at, color, material, solid)
		local p = World.part(group, name, size, at, color, material)
		p.CanCollide = solid == true
		p.CanQuery = solid == true
		return p
	end
	local function register(id, part, item, kind, seconds)
		assert(not world.nodes[id], "Duplicate resource id: " .. id)
		world.nodes[id] = {
			part = part,
			item = item,
			ready = 0,
			safe = true,
			personal = true,
			gatherKind = kind,
			cooldown = seconds,
		}
	end
	local function sign(group, text, at)
		local board = block(
			group,
			"Timber trail sign",
			Vector3.new(5.8, 2.1, 0.24),
			at + Vector3.new(0, 2.76, 0),
			Color3.fromRGB(69, 52, 37),
			Enum.Material.WoodPlanks,
			false
		)
		for _, side in { -1, 1 } do
			block(
				group,
				"Sign post",
				Vector3.new(0.28, 3.7, 0.3),
				at + Vector3.new(side * 2.55, 1.85, -0.16),
				bark,
				Enum.Material.Wood,
				false
			)
		end
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local surface = Instance.new("SurfaceGui")
			surface.Face, surface.SizingMode, surface.PixelsPerStud =
				face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60
			surface.LightInfluence, surface.MaxDistance = 0.45, 62
			surface.Parent = board
			local label = Instance.new("TextLabel")
			label.Position, label.Size = UDim2.fromScale(0.06, 0.08), UDim2.fromScale(0.88, 0.84)
			label.BackgroundTransparency, label.TextScaled, label.TextWrapped = 1, true, true
			label.Font, label.TextColor3, label.Text = Enum.Font.Garamond, Color3.fromRGB(239, 224, 188), text
			label.Parent = surface
		end
	end
	local function boulder(group, size, cf, tint)
		local rock = block(group, "Weathered outcrop", size, cf.Position, tint, Enum.Material.Rock, false)
		rock.Shape, rock.CFrame = Enum.PartType.Ball, cf
	end
	local function rockFace(group, size, cf, tint)
		local slab = Instance.new("WedgePart")
		slab.Name = "Fractured rock face"
		slab.Size, slab.CFrame, slab.Color = size, cf, tint
		slab.Material = Enum.Material.Rock
		slab.Anchored, slab.CanCollide, slab.CanQuery, slab.CanTouch = true, false, false, false
		slab.Parent = group
	end
	local function lantern(group, at, top)
		local bronze = Color3.fromRGB(76, 57, 39)
		local flame = block(
			group,
			"Lantern flame",
			Vector3.new(0.48, 0.64, 0.48),
			at,
			Color3.fromRGB(255, 189, 107),
			Enum.Material.Neon,
			false
		)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = flame.Color, 18, 1.9
		light.Parent = flame
		for _, y in { -0.38, 0.38 } do
			block(
				group,
				"Iron lantern cap",
				Vector3.new(0.78, 0.14, 0.78),
				at + Vector3.new(0, y, 0),
				bronze,
				Enum.Material.Metal,
				false
			)
		end
		local chain = top - at.Y - 0.45
		block(
			group,
			"Lantern hanger",
			Vector3.new(0.11, chain, 0.11),
			at + Vector3.new(0, 0.45 + chain / 2, 0),
			bronze,
			Enum.Material.Metal,
			false
		)
	end
	local function tree(group, region, index, at)
		-- Lower trunk is the interaction target, not a loose pickup or canopy.
		local trunk = block(
			group,
			region.tree,
			Vector3.new(4.9, 1.8, 1.8),
			at + Vector3.new(0, 2.15, 0),
			bark,
			Enum.Material.Wood,
			true
		)
		trunk.Shape = Enum.PartType.Cylinder
		trunk.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		local height = 11 + index % 3
		local upper = block(
			group,
			"Upper trunk",
			Vector3.new(height - 4.3, 1.35, 1.35),
			at + Vector3.new(0, (height + 4.3) / 2, 0),
			bark,
			Enum.Material.Wood,
			true
		)
		upper.Shape = Enum.PartType.Cylinder
		upper.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		local pine = region.id == "Dwarf"
		for limb = 1, 3 do
			local angle = index * 1.47 + limb * (2 * math.pi / 3)
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local base = at + Vector3.new(0, height - 4 + limb * 0.85, 0)
			local tip = base
				+ direction * (if pine then 2.25 else 3.1)
				+ Vector3.new(0, if pine then 0.65 else 1.8, 0)
			local branch = block(
				group,
				"Branch",
				Vector3.new(0.64, 0.64, (tip - base).Magnitude),
				(base + tip) / 2,
				bark,
				Enum.Material.Wood,
				false
			)
			branch.CFrame = CFrame.lookAt(branch.Position, tip)
			local crown = block(
				group,
				"Canopy",
				if pine then Vector3.new(5.4, 2.9, 4.2) else Vector3.new(7, 4.6 + limb % 2, 5.1),
				tip + direction * 0.5 + Vector3.new(0, 0.8, 0),
				region.leaf:Lerp(
					if limb == 2 then Color3.fromRGB(153, 156, 100) else Color3.fromRGB(45, 49, 42),
					0.16
				),
				Enum.Material.LeafyGrass,
				false
			)
			crown.Shape = Enum.PartType.Ball
			crown.CFrame *= CFrame.Angles(0.11 * limb, angle, 0)
		end
		local top = block(
			group,
			"Crown",
			if pine then Vector3.new(4.5, 6.2, 4.5) else Vector3.new(6.6, 5.2, 6),
			at + Vector3.new(0, height + 2.4, 0),
			region.leaf,
			Enum.Material.LeafyGrass,
			false
		)
		top.Shape = Enum.PartType.Ball
		for _, side in { -1, 1 } do
			local root = block(
				group,
				"Exposed tree root",
				Vector3.new(0.58, 0.43, 1.95),
				at + Vector3.new(side, 0.12, side * 0.3),
				bark,
				Enum.Material.Wood,
				false
			)
			root.CFrame *= CFrame.Angles(0, side * 0.85 + index * 0.27, 0)
		end
		register(region.id .. "Wood" .. index, trunk, "Riverwood", "Wood", 25)
	end
	local function herb(group, region, index, at, item)
		local tint = if item == "Nightleaf"
			then Color3.fromRGB(124, 77, 141)
			elseif item == "Bogreed" then Color3.fromRGB(159, 179, 160)
			else Color3.fromRGB(103, 158, 83)
		local name = if item == "Nightleaf"
			then "Nightleaf"
			elseif item == "Bogreed" then "Silver bogreed"
			else "Wayleaf"
		local stem = block(
			group,
			name .. " plant",
			Vector3.new(0.35, 1.7, 0.35),
			at + Vector3.new(0, 0.85, 0),
			tint,
			Enum.Material.Grass,
			false
		)
		for j = 1, 5 do
			local angle = j * math.pi * 2 / 5
			local blade = block(
				group,
				name .. " leaf",
				Vector3.new(0.3, 1.35, 0.7),
				at + Vector3.new(math.cos(angle) * 0.6, 0.6 + (j % 2) * 0.35, math.sin(angle) * 0.6),
				tint,
				Enum.Material.Grass,
				false
			)
			blade.CFrame *= CFrame.Angles(0, -angle, -0.72)
		end
		register(region.id .. item .. index, stem, item, "Herb", 25)
	end
	local function lowerGallery(group, c)
		local gallery = Instance.new("Folder")
		gallery.Name = "Irondeep Lower Gallery"
		gallery.Parent = group
		local rock, mithril = Color3.fromRGB(54, 66, 78), Color3.fromRGB(117, 224, 230)
		local function wall(name, size, offset)
			return block(gallery, name, size, c + offset, rock, Enum.Material.Rock, true)
		end
		for _, side in { -1, 1 } do
			wall("Upper gallery arch pier", Vector3.new(6, 10, 3), Vector3.new(side * 7, 5, -20))
			wall("Passage wall", Vector3.new(3, 10, 16), Vector3.new(side * 5.5, 5, -28))
			wall("Lower gallery arch pier", Vector3.new(8, 10, 3), Vector3.new(side * 8, 5, -35))
			wall("Lower gallery rock wall", Vector3.new(3, 10, 34), Vector3.new(side * 12, 5, -51))
			for i, z in { -39, -52, -65 } do
				rockFace(
					gallery,
					Vector3.new(2.4, 5 + i, 3.7 + i % 2),
					CFrame.new(c + Vector3.new(side * 10.15, 3.15, z))
						* CFrame.Angles(0.14 * i, side * math.pi / 2, 0.12 * side),
					rock:Lerp(Color3.fromRGB(106, 110, 116), 0.12 * i)
				)
				boulder(
					gallery,
					Vector3.new(3.1, 2.2, 3.5 + i * 0.5),
					CFrame.new(c + Vector3.new(side * 9.75, 0.8, z + 0.8))
						* CFrame.Angles(0, i * 0.7, side * 0.19),
					rock:Lerp(Color3.fromRGB(95, 99, 104), 0.24)
				)
			end
		end
		wall("Passage ceiling", Vector3.new(14, 3, 16), Vector3.new(0, 11.5, -28))
		wall("Lower gallery vault", Vector3.new(27, 3, 36), Vector3.new(0, 11.5, -51))
		wall("Lower gallery back wall", Vector3.new(27, 10, 3), Vector3.new(0, 5, -68))
		block(
			gallery,
			"Worn lower gallery floor",
			Vector3.new(21, 0.48, 47),
			c + Vector3.new(0, 0, -44),
			Color3.fromRGB(91, 102, 109),
			Enum.Material.Slate,
			true
		)
		for _, z in { -24, -31, -41, -54, -65 } do
			lantern(gallery, c + Vector3.new(0, 7.8, z), c.Y + 10)
		end
		for _, z in { -31, -37, -43, -49, -55, -61 } do
			local sleeper = block(
				gallery,
				"Cart track sleeper",
				Vector3.new(4.15, 0.12, 0.5),
				c + Vector3.new(0, 0.19, z),
				bark,
				Enum.Material.WoodPlanks,
				false
			)
			sleeper.CFrame *= CFrame.Angles(0, 0.045 * math.sin(z), 0)
		end
		for _, side in { -1, 1 } do
			block(
				gallery,
				"Cart track rail",
				Vector3.new(0.18, 0.1, 34),
				c + Vector3.new(side * 1.35, 0.29, -46),
				Color3.fromRGB(76, 69, 58),
				Enum.Material.Metal,
				false
			)
		end
		for i, z in { -46, -60 } do
			local side = if i == 1 then -1 else 1
			local seam = block(
				gallery,
				"Mithril seam",
				Vector3.new(0.8, 3, 4.2),
				c + Vector3.new(side * 10.25, 2.9, z),
				rock,
				Enum.Material.Rock,
				false
			)
			seam.Transparency = 1
			for j = -1, 1 do
				boulder(
					gallery,
					Vector3.new(0.66, 1.55, 1.95),
					seam.CFrame
						* CFrame.new(side * 0.17, j * 0.42, j * 0.72)
						* CFrame.Angles(-0.51 + j * 0.15, 0, 0),
					rock:Lerp(mithril, 0.13)
				)
			end
			for j = -2, 2 do
				local vein = block(
					gallery,
					"Exposed mithril vein",
					Vector3.new(0.27, 0.11 + 0.035 * (j % 3), 0.75 + 0.25 * (j % 2)),
					seam.Position + Vector3.new(-side * 0.11, j * 0.43, j * 0.58),
					if j == 0 then mithril else mithril:Lerp(rock, 0.32),
					if j == 0 then Enum.Material.Neon else Enum.Material.Metal,
					false
				)
				vein.CFrame *= CFrame.Angles(-0.55 + j * 0.18, side * 0.11 * j, 0)
			end
			register("IrondeepMithril" .. i, seam, "MithrilOre", "Ore", 90)
		end
		sign(
			gallery,
			"LOWER GALLERY\nMithril: Apprentice Mining + Tempered Pick",
			c + Vector3.new(-6.5, 0, -17)
		)
	end
	local function highlandMine(group, region)
		local c = region.mine
		local rock = Color3.fromRGB(72, 77, 90)
		local purple = Color3.fromRGB(192, 113, 224)
		-- Stone is generated as a true hollow terrain mountain. These parts supply visible ore,
		-- light and supports only; they never form a rectangular room or block a mining ray.
		for _, side in { -1, 1 } do
			for i = 1, 4 do
				local z = -23 + (i - 1) * 11
				local width = GrimhornTerrain.caveWidth(z)
				local centerX = GrimhornTerrain.caveOffset(z)
				local x = centerX + side * (width - 5)
				local seam = block(
					group,
					region.vein,
					Vector3.new(1, 2.7, 3.3),
					c + Vector3.new(x, 2.8, z),
					rock,
					Enum.Material.Rock,
					false
				)
				seam.Transparency = 1
				boulder(
					group,
					Vector3.new(4.8, 5.6, 6.4),
					CFrame.new(c + Vector3.new(x + side * 2.65, 2.2, z))
						* CFrame.Angles(0.16, 0.3 * side, 0.18 * side),
					rock
				)
				for j = -2, 2 do
					local ore = block(
						group,
						"Exposed highland iron vein",
						Vector3.new(0.38, 0.38 + (j % 3) * 0.12, 0.85 + (j % 2) * 0.4),
						seam.Position + Vector3.new(-side * 0.35, j * 0.44, j * 0.62),
						oreColor:Lerp(Color3.fromRGB(184, 161, 136), 0.35),
						Enum.Material.Metal,
						false
					)
					ore.CFrame *= CFrame.Angles(j * 0.22, 0.18, side * 0.16)
				end
				register(region.id .. "Ore" .. (if side < 0 then i else i + 4), seam, "Iron", "Ore", 35)
			end
			-- Decorative crystal clusters are deliberately different from harvestable iron.
			-- No new rewards, mana nodes or progression shortcuts are introduced.
			for i, z in { -29, -8, 17 } do
				local x = GrimhornTerrain.caveOffset(z) + side * (GrimhornTerrain.caveWidth(z) - 5.8)
				for j = 1, 3 do
					local crystal = block(
						group,
						"Inert violet crystal",
						Vector3.new(0.75 + j * 0.15, 1.9 + j * 0.55, 0.8 + j * 0.14),
						c + Vector3.new(x + side * 0.7, 1.2 + j * 0.4, z + (j - 2) * 1.25),
						purple:Lerp(Color3.fromRGB(229, 184, 247), j * 0.12),
						Enum.Material.Neon,
						false
					)
					crystal.CFrame *= CFrame.Angles(0.18 * j, i * 0.6, side * (0.25 + j * 0.07))
					if j == 2 then
						local light = Instance.new("PointLight")
						light.Color, light.Range, light.Brightness, light.Parent = purple, 17, 1.0, crystal
					end
				end
			end
		end
		for _, z in { -18, 7, 26 } do
			local x = GrimhornTerrain.caveOffset(z)
			for _, side in { -1, 1 } do
				block(
					group,
					"Tall cavern timber support",
					Vector3.new(0.9, 11.5, 0.9),
					c + Vector3.new(x + side * 10, 5.75, z),
					bark,
					Enum.Material.Wood,
					true
				)
			end
			block(
				group,
				"Tall cavern crossbeam",
				Vector3.new(21, 0.9, 1),
				c + Vector3.new(x, 11.5, z),
				bark,
				Enum.Material.Wood,
				true
			)
			lantern(group, c + Vector3.new(x, 9.8, z), c.Y + 11.05)
		end
		sign(group, "GRIMHORN CRYSTAL CAVERN\\nIron seams are ready to mine", c + Vector3.new(-6, 0, 35))
	end
	local function mine(group, region)
		if region.id == "Barbarian" then
			highlandMine(group, region)
			return
		end
		local c = region.mine
		local localStone = stone:Lerp(region.leaf, 0.10)
		-- Open entrance at positive Z, walkable floor, no hidden teleport.
		for _, side in { -1, 1 } do
			block(
				group,
				"Mine rock wall",
				Vector3.new(3.4, 10, 40),
				c + Vector3.new(side * 10, 5, 0),
				localStone,
				Enum.Material.Rock,
				true
			)
			boulder(
				group,
				Vector3.new(7.9, 10.7, 8.1),
				CFrame.new(c + Vector3.new(side * 10.55, 4.05, 20.3))
					* CFrame.Angles(0.28, side * 0.8, side * 0.32),
				localStone:Lerp(Color3.fromRGB(126, 128, 119), 0.2)
			)
			boulder(
				group,
				Vector3.new(6.3, 4.4, 6.4),
				CFrame.new(c + Vector3.new(side * 13.15, 1.55, 21.1))
					* CFrame.Angles(0.13, side * 0.62, 0.21 * side),
				localStone:Lerp(Color3.fromRGB(51, 53, 50), 0.22)
			)
			for i = 1, 4 do
				local z = -13 + (i - 1) * 8
				local seam = block(
					group,
					region.vein,
					Vector3.new(0.9, 2.8, 3.2),
					c + Vector3.new(side * 8.05, 2.7, z),
					localStone,
					Enum.Material.Rock,
					false
				)
				seam.Transparency = 1
				for j = 1, 3 do
					local nugget = block(
						group,
						"Exposed iron band",
						Vector3.new(0.35, 0.36 + 0.05 * j, 0.69 + 0.14 * j),
						seam.Position + Vector3.new(side * 0.11, (j - 2) * 0.63, (j - 2) * 0.6),
						oreColor:Lerp(Color3.fromRGB(171, 153, 126), j * 0.13),
						Enum.Material.Metal,
						false
					)
					nugget.Shape = Enum.PartType.Ball
					nugget.CFrame *= CFrame.Angles(0.2, 0, j * 0.17)
				end
				register(region.id .. "Ore" .. (if side < 0 then i else i + 4), seam, "Iron", "Ore", 35)
			end
		end
		if region.id == "Dwarf" then
			lowerGallery(group, c)
			sign(group, "IRONDEEP MINE\nEast to the ore gallery", Vector3.new(267, 0, -15))
		else
			block(
				group,
				"Mine back wall",
				Vector3.new(20, 10, 3),
				c + Vector3.new(0, 5, -20),
				stone,
				Enum.Material.Rock,
				true
			)
		end
		block(
			group,
			"Stone mine roof",
			Vector3.new(23.4, 3, 41),
			c + Vector3.new(0, 11.5, 0),
			stone,
			Enum.Material.Rock,
			true
		)
		for i, x in { -6.5, 0.5, 7.2 } do
			boulder(
				group,
				Vector3.new(10.8, 3.7 + 0.7 * i, 11.2),
				CFrame.new(c + Vector3.new(x, 11.5 + 0.22 * i, 17.65))
					* CFrame.Angles(0.11 * i, 0.35 * i, (i - 2) * 0.22),
				localStone:Lerp(Color3.fromRGB(108, 109, 103), i * 0.17)
			)
		end
		block(
			group,
			"Packed mine floor",
			Vector3.new(17, 0.48, 40),
			c + Vector3.new(0, 0, 0),
			Color3.fromRGB(116, 100, 81),
			Enum.Material.Ground,
			true
		)
		-- Keep supports between or beyond the ore seams so they leave a clear mining approach.
		for _, z in { -17, -1, 15 } do
			for _, side in { -1, 1 } do
				block(
					group,
					"Timber mine support",
					Vector3.new(0.7, 9, 0.7),
					c + Vector3.new(side * 7, 4.5, z),
					bark,
					Enum.Material.Wood,
					true
				)
			end
			block(
				group,
				"Timber roof brace",
				Vector3.new(15, 0.8, 0.8),
				c + Vector3.new(0, 8.8, z),
				bark,
				Enum.Material.Wood,
				true
			)
			lantern(group, c + Vector3.new(0, 7.6, z), c.Y + 8.4)
		end
		sign(group, region.mineName .. "\nMine iron with your kit", c + Vector3.new(-5, 0, 23))
	end
	for _, region in regions do
		local group = Instance.new("Folder")
		group.Name = region.name .. " resources"
		group.Parent = parent
		mine(group, region)
		for i = 1, 8 do
			local x = ((i - 1) % 4 - 1.5) * 8
			local z = if i <= 4 then -7 else 7
			if region.id == "Barbarian" then
				local offset = if i <= 4
					then Vector3.new(if i % 2 == 0 then 3 else -15, 0, if i <= 2 then 3 else 33)
					else Vector3.new(60 + (i % 2) * 18, 0, if i <= 6 then 78 else 94)
				tree(group, region, i, region.wood + offset)
			else
				tree(group, region, i, region.wood + Vector3.new(x, 0, z))
			end
		end
		sign(group, region.name .. " woodland\nChop Riverwood", region.wood + Vector3.new(0, 0, 13))
		if region.id == "Barbarian" then
			sign(group, "UPPER HIGHLAND GROVE\nChop Riverwood", Vector3.new(29, 0, 663))
		end
		for i = 1, 6 do
			herb(
				group,
				region,
				i,
				region.herbs + Vector3.new(((i - 1) % 3 - 1) * 3.5, 0, if i <= 3 then -2.5 else 2.5),
				"Herbs"
			)
		end
		if region.special and region.specialAt then
			for i = 1, 4 do
				herb(
					group,
					region,
					i,
					region.specialAt + Vector3.new(((i - 1) % 2 - 0.5) * 4, 0, if i <= 2 then -2 else 2),
					region.special
				)
			end
		end
	end
	-- Existing mana deposits retain their guard, rift and shared-depletion logic.
	-- Every real world node is explicitly classified; no pickup-only bypass.
	for _, node in world.nodes do
		if not node.gatherKind then
			node.gatherKind = "Crystal"
		end
	end
end
return Resources
