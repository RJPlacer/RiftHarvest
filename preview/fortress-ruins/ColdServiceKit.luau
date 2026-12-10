-- C6: service buildings. Local +X faces the courtyard; all primary aisles stay at Y=0.
local Kit = {}
local stone = Color3.fromRGB(145, 136, 120)
local trim = Color3.fromRGB(181, 168, 145)
local oak = Color3.fromRGB(92, 62, 40)
local lightOak = Color3.fromRGB(126, 89, 58)
local iron = Color3.fromRGB(62, 62, 59)
local slate = Color3.fromRGB(84, 88, 83)
local linen = Color3.fromRGB(207, 195, 169)
local wool = Color3.fromRGB(94, 110, 86)
local clay = Color3.fromRGB(155, 95, 64)
local soot = Color3.fromRGB(51, 47, 43)
local function model(parent, name, purpose)
	local result = Instance.new("Model")
	result.Name = name
	result:SetAttribute("Purpose", purpose)
	result.Parent = parent
	return result
end
local function part(parent, name, cf, size, tint, material, solid)
	local result = Instance.new("Part")
	result.Name, result.CFrame, result.Size = name, cf, size
	result.Color, result.Material = tint, material
	result.Anchored, result.CanCollide, result.CanQuery, result.CanTouch = true, solid, solid, false
	result.TopSurface, result.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	result.Parent = parent
	return result
end
local function box(parent, frame, name, x, y, z, w, h, d, tint, material, solid)
	return part(parent, name, frame * CFrame.new(x, y, z), Vector3.new(w, h, d), tint, material, solid)
end
local function timber(parent, frame, name, x, y, z, w, h, d, solid)
	return box(parent, frame, name, x, y, z, w, h, d, oak, Enum.Material.Wood, solid)
end
local function beam(parent, frame, name, a, b, w, h, tint, material, solid)
	return part(
		parent,
		name,
		frame * CFrame.lookAt((a + b) / 2, b),
		Vector3.new(w, h, (b - a).Magnitude),
		tint,
		material,
		solid
	)
end
local function prompt(parent, frame, object, action)
	local anchor = box(
		parent,
		frame,
		"Interaction anchor",
		0,
		0,
		0,
		0.2,
		0.2,
		0.2,
		iron,
		Enum.Material.SmoothPlastic,
		false
	)
	anchor.Transparency = 1
	local control = Instance.new("ProximityPrompt")
	control.ObjectText, control.ActionText = object, action
	control.MaxActivationDistance = 7
	control.RequiresLineOfSight = false
	control.Parent = anchor
	return control
end
local function lantern(parent, frame, x, z)
	timber(parent, frame, "Lantern wall bracket", x, 6.4, z, 0.25, 0.25, 0.9, false)
	local glow = box(
		parent,
		frame,
		"Amber lantern",
		x,
		6,
		z,
		0.42,
		0.62,
		0.42,
		Color3.fromRGB(255, 181, 81),
		Enum.Material.Neon,
		false
	)
	for _, dx in { -0.28, 0.28 } do
		for _, dz in { -0.28, 0.28 } do
			box(
				parent,
				frame,
				"Lantern iron cage",
				x + dx,
				6,
				z + dz,
				0.08,
				0.8,
				0.08,
				iron,
				Enum.Material.Metal,
				false
			)
		end
	end
	for _, y in { 5.59, 6.41 } do
		box(parent, frame, "Lantern iron cap", x, y, z, 0.68, 0.12, 0.68, iron, Enum.Material.Metal, false)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = Color3.fromRGB(255, 195, 121), 1.35, 17
	light.Parent = glow
end
local function worktable(parent, frame, name, x, z, w, d)
	local result = model(parent, name, "Raised work surface with trestle supports")
	box(result, frame, "Oak plank top", x, 2.7, z, w, 0.32, d, lightOak, Enum.Material.WoodPlanks, true)
	for _, dx in { -1, 1 } do
		for _, dz in { -1, 1 } do
			timber(
				result,
				frame,
				"Table leg",
				x + dx * (w / 2 - 0.4),
				1.27,
				z + dz * (d / 2 - 0.36),
				0.38,
				2.54,
				0.38,
				true
			)
		end
	end
	timber(result, frame, "Lengthwise stretcher", x, 0.65, z, w - 0.5, 0.28, 0.28, false)
	return result
end
local function bench(parent, frame, x, z, w)
	timber(parent, frame, "Bench seat", x, 1.5, z, w, 0.28, 1.1, true)
	for _, dx in { -1, 1 } do
		timber(parent, frame, "Bench trestle", x + dx * (w / 2 - 0.4), 0.68, z, 0.42, 1.36, 0.88, true)
	end
end
local function chest(parent, frame, x, z)
	local result =
		model(parent, "Iron-bound supply chest", "Individual equipment storage; inspect the contents")
	timber(result, frame, "Chest body", x, 0.65, z, 2.6, 1.3, 1.6, true)
	local hinge = frame * CFrame.new(x, 1.3, z - 0.8)
	local lid = part(
		result,
		"Hinged lid",
		hinge * CFrame.new(0, 0.12, 0.8),
		Vector3.new(2.72, 0.24, 1.72),
		lightOak,
		Enum.Material.WoodPlanks,
		false
	)
	for _, dx in { -0.9, 0.9 } do
		box(
			result,
			frame,
			"Chest iron strap",
			x + dx,
			0.69,
			z + 0.82,
			0.12,
			1.32,
			0.06,
			iron,
			Enum.Material.Metal,
			false
		)
	end
	local control = prompt(result, frame * CFrame.new(x, 1.6, z + 1.1), "Supply chest", "Open lid")
	local opened = false
	control.Triggered:Connect(function()
		opened = not opened
		lid.CFrame = hinge
			* CFrame.Angles(if opened then math.rad(-95) else 0, 0, 0)
			* CFrame.new(0, 0.12, 0.8)
		-- The visual lid never pushes a player during interaction.
		lid.CanCollide = false
		lid.CanQuery = false
		result:SetAttribute("Open", opened)
		control.ActionText = if opened then "Close lid" else "Open lid"
	end)
	result:SetAttribute("Open", false)
end
local function bed(parent, frame, x, z, side)
	local result = model(parent, "Soldier's bunk", "Sleeping accommodation with individual chest")
	for _, dx in { -1, 1 } do
		for _, dz in { -1, 1 } do
			timber(result, frame, "Bed post", x + dx * 1.42, 0.85, z + dz * 2.55, 0.25, 1.7, 0.25, true)
		end
	end
	timber(result, frame, "Bed platform", x, 0.9, z, 3, 0.35, 5.4, true)
	timber(result, frame, "Headboard", x, 1.25, z + side * 2.62, 3, 1.45, 0.22, true)
	box(result, frame, "Straw mattress", x, 1.25, z, 2.86, 0.36, 5.12, linen, Enum.Material.Fabric, true)
	box(
		result,
		frame,
		"Wool blanket",
		x,
		1.48,
		z - side * 0.6,
		2.9,
		0.15,
		3.68,
		wool,
		Enum.Material.Fabric,
		false
	)
	box(
		result,
		frame,
		"Linen pillow",
		x,
		1.53,
		z + side * 1.83,
		2.4,
		0.35,
		0.9,
		linen,
		Enum.Material.Fabric,
		false
	)
end
local function barrel(parent, frame, x, z)
	local result = model(parent, "Staved oak barrel", "Stored water or dry provisions; decorative contents")
	local body = box(
		result,
		frame,
		"Barrel body",
		x,
		1.35,
		z,
		2.7,
		2.25,
		2.25,
		lightOak,
		Enum.Material.WoodPlanks,
		true
	)
	body.Shape = Enum.PartType.Cylinder
	body.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	for _, y in { 0.45, 1.35, 2.25 } do
		local hoop = box(
			result,
			frame,
			"Iron barrel hoop",
			x,
			y,
			z,
			0.14,
			2.34,
			2.34,
			iron,
			Enum.Material.Metal,
			false
		)
		hoop.Shape = Enum.PartType.Cylinder
		hoop.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
end
local function crate(parent, frame, x, y, z)
	timber(parent, frame, "Provision crate", x, y + 0.88, z, 2.6, 1.76, 2.25, true)
	for _, side in { -1, 1 } do
		box(
			parent,
			frame,
			"Crate edge band",
			x + side * 1.18,
			y + 0.88,
			z,
			0.18,
			1.8,
			2.29,
			lightOak,
			Enum.Material.Wood,
			false
		)
	end
end
local function rack(parent, frame, x, z, kind)
	local result = model(parent, kind, "Organized storage with a clear approach")
	for _, dx in { -2.8, 2.8 } do
		timber(result, frame, "Rack upright", x + dx, 2.65, z, 0.3, 5.3, 1.25, true)
	end
	for _, y in { 0.35, 2, 3.65 } do
		timber(result, frame, "Rack shelf", x, y, z, 5.9, 0.24, 1.7, true)
		for _, dx in { -1.9, 0, 1.9 } do
			if kind == "Provision shelving" then
				local pot = box(
					result,
					frame,
					"Earthenware jar",
					x + dx,
					y + 0.48,
					z,
					0.75,
					0.75,
					0.75,
					clay,
					Enum.Material.SmoothPlastic,
					false
				)
				pot.Shape = Enum.PartType.Ball
				box(
					result,
					frame,
					"Jar neck",
					x + dx,
					y + 0.91,
					z,
					0.35,
					0.24,
					0.35,
					clay,
					Enum.Material.SmoothPlastic,
					false
				)
			else
				box(
					result,
					frame,
					"Folded equipment cloth",
					x + dx,
					y + 0.24,
					z,
					1.15,
					0.25,
					0.82,
					wool,
					Enum.Material.Fabric,
					false
				)
			end
		end
	end
end
local function weaponRack(parent, frame, x, z)
	local result = model(parent, "Weapon inspection rack", "Decorative stored arms; no equipping system")
	for _, dx in { -3.3, 3.3 } do
		timber(result, frame, "Rack upright", x + dx, 2.8, z, 0.38, 5.6, 0.65, true)
	end
	for _, y in { 0.65, 3.8 } do
		timber(result, frame, "Rack crossbar", x, y, z, 7, 0.3, 0.55, true)
	end
	for i = 1, 5 do
		local sx = x + (i - 3) * 1.13
		timber(result, frame, "Spear shaft", sx, 2.65, z - 0.4, 0.13, 4.7, 0.13, false)
		box(
			result,
			frame,
			"Iron spear head",
			sx,
			5.12,
			z - 0.4,
			0.28,
			0.6,
			0.12,
			iron,
			Enum.Material.Metal,
			false
		)
	end
end
local function armoryDoor(parent, frame)
	local result =
		model(parent, "Armory security doors", "Manually secured entrance; starts open for inspection")
	local leaves = {}
	for _, side in { -1, 1 } do
		local hinge = frame * CFrame.new(19, 0, side * 4.5)
		local leaf = model(result, "Oak door leaf", "Hinged plank construction")
		local leafFrame = hinge * CFrame.new(0, 0, -side * 2.19)
		for i = 1, 6 do
			box(
				leaf,
				leafFrame,
				"Vertical oak plank",
				0,
				4.3,
				(i - 3.5) * 0.73,
				0.3,
				8.5,
				0.73,
				oak:Lerp(lightOak, (i % 3) * 0.08),
				Enum.Material.WoodPlanks,
				true
			)
		end
		for _, y in { 1.6, 6.5 } do
			for _, face in { -1, 1 } do
				box(
					leaf,
					leafFrame,
					"Iron strap",
					face * 0.19,
					y,
					0,
					0.08,
					0.25,
					4.2,
					iron,
					Enum.Material.Metal,
					false
				)
			end
		end
		box(
			leaf,
			leafFrame,
			"Iron pull",
			0.29,
			3.8,
			-side * 1.55,
			0.26,
			0.35,
			0.25,
			iron,
			Enum.Material.Metal,
			false
		)
		table.insert(
			leaves,
			{ object = leaf, hinge = hinge, offset = hinge:ToObjectSpace(leaf:GetPivot()), side = side }
		)
	end
	local barrier = box(
		result,
		frame,
		"Closed door collision",
		19,
		4.3,
		0,
		0.35,
		8.6,
		9,
		iron,
		Enum.Material.SmoothPlastic,
		false
	)
	barrier.Transparency = 1
	barrier.CastShadow = false
	local controls = {
		prompt(result, frame * CFrame.new(12.5, 3, 0), "Armory doors", "Close doors"),
		prompt(result, frame * CFrame.new(24.5, 3, 0), "Armory doors", "Close doors"),
	}
	local opened = true
	local function apply()
		for _, leaf in leaves do
			leaf.object:PivotTo(
				leaf.hinge * CFrame.Angles(0, if opened then leaf.side * math.pi / 2 else 0, 0) * leaf.offset
			)
		end
		barrier.CanCollide, barrier.CanQuery = not opened, not opened
		result:SetAttribute("Open", opened)
		for _, control in controls do
			control.ActionText = if opened then "Close doors" else "Open doors"
		end
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { result }
	local function toggle()
		for _, hit in
			workspace:GetPartBoundsInBox(frame * CFrame.new(17, 4.5, 0), Vector3.new(7, 9, 10), overlap)
		do
			local character = hit:FindFirstAncestorOfClass("Model")
			if character and character:FindFirstChildOfClass("Humanoid") then
				return
			end
		end
		opened = not opened
		apply()
	end
	for _, control in controls do
		control.Triggered:Connect(toggle)
	end
	apply()
	return result
end
local function hearth(parent, frame)
	-- Exterior-supported stack at X=-22; open firebox faces the room through the rear wall.
	local result =
		model(parent, "Kitchen hearth and chimney", "Cooking and smoke extraction; visual fire control")
	local function masonryBlock(name, x, y, z, w, h, d, tint)
		return box(result, frame, name, x, y, z, w, h, d, tint, Enum.Material.Limestone, true)
	end
	masonryBlock("Chimney foundation", -21.4, -0.3, 9, 7, 0.6, 7, trim)
	masonryBlock("Stone hearth apron", -20.1, 0.09, 9, 9, 0.18, 6, trim)
	masonryBlock("Soot-black firebox back", -24, 2.5, 9, 0.75, 5, 6, soot)
	for _, side in { -1, 1 } do
		masonryBlock("Firebox cheek", -21.1, 2.5, 9 + side * 2.65, 5.8, 5, 0.7, stone)
	end
	-- Smoke chamber roof has a real rectangular aperture centered at X=-22, Z=9.
	masonryBlock("Front hearth lintel", -19.7, 5.35, 9, 3, 0.7, 6, trim)
	masonryBlock("Rear smoke chamber cap", -23.65, 5.35, 9, 1.7, 0.7, 6, stone)
	for _, side in { -1, 1 } do
		masonryBlock("Smoke chamber side cap", -22, 5.35, 9 + side * 1.9, 1.6, 0.7, 2.2, stone)
	end
	local function ring(y0, y1, outer, tint)
		local hole = 1.6
		local wall = (outer - hole) / 2
		local h = y1 - y0
		for _, side in { -1, 1 } do
			masonryBlock(
				"Open flue ashlar course",
				-22 + side * (hole / 2 + wall / 2),
				(y0 + y1) / 2,
				9,
				wall,
				h,
				outer,
				tint
			)
			masonryBlock(
				"Open flue ashlar course",
				-22,
				(y0 + y1) / 2,
				9 + side * (hole / 2 + wall / 2),
				hole,
				h,
				wall,
				tint
			)
		end
	end
	for i = 1, 14 do
		ring(5.7 + (i - 1), 5.7 + i, 3.4, stone:Lerp(trim, (i % 3) * 0.08))
	end
	ring(19.7, 20.2, 4.0, trim)
	for i = 1, 4 do
		timber(
			result,
			frame,
			"Fuel log",
			-20.5 + i * 0.3,
			0.42,
			9 + (i % 2 - 0.5) * 0.7,
			1.5,
			0.4,
			0.4,
			false
		)
	end
	local anchor = box(
		result,
		frame,
		"Fire effect",
		-20,
		0.8,
		9,
		0.2,
		0.2,
		0.2,
		soot,
		Enum.Material.SmoothPlastic,
		false
	)
	anchor.Transparency = 1
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 4, 5
	fire.Enabled = false
	fire.Parent = anchor
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = Color3.fromRGB(255, 168, 81), 2.5, 18
	light.Enabled = false
	light.Parent = anchor
	local outlet = box(
		result,
		frame,
		"Smoke outlet",
		-22,
		20.5,
		9,
		0.2,
		0.2,
		0.2,
		soot,
		Enum.Material.SmoothPlastic,
		false
	)
	outlet.Transparency = 1
	local smoke = Instance.new("Smoke")
	smoke.Color, smoke.Opacity, smoke.RiseVelocity, smoke.Size = Color3.fromRGB(143, 139, 132), 0.18, 5, 3
	smoke.Enabled = false
	smoke.Parent = outlet
	local control = prompt(result, frame * CFrame.new(-14.5, 2.6, 9), "Cooking hearth", "Light fire")
	local lit = false
	result:SetAttribute("Lit", false)
	control.Triggered:Connect(function()
		lit = not lit
		fire.Enabled, light.Enabled, smoke.Enabled = lit, lit, lit
		result:SetAttribute("Lit", lit)
		control.ActionText = if lit then "Extinguish fire" else "Light fire"
	end)
	-- Cauldron hangs from an iron beam supported by the firebox cheeks.
	box(
		result,
		frame,
		"Hearth crane crossbar",
		-19.4,
		4.4,
		9,
		0.17,
		0.17,
		5.4,
		iron,
		Enum.Material.Metal,
		false
	)
	box(result, frame, "Cauldron hanger", -19.4, 3.5, 9, 0.12, 1.8, 0.12, iron, Enum.Material.Metal, false)
	local pot = box(
		result,
		frame,
		"Iron cooking cauldron",
		-19.4,
		2.35,
		9,
		1.55,
		1.15,
		1.55,
		iron,
		Enum.Material.Metal,
		false
	)
	pot.Shape = Enum.PartType.Ball
	return result
end
local function shell(parent, frame, masonry, kind, seed)
	local result = model(
		parent,
		"Stone enclosure and timber roof",
		"Load-bearing masonry around an already planned interior"
	)
	-- A flush floor is supported by the ground; no steps across delivery thresholds.
	box(result, frame, "Stone floor", 0, -0.18, 0, 39.6, 0.36, 31.6, trim, Enum.Material.Cobblestone, true)
	local function wall(name, cf, w, h, baseY)
		local section = model(result, name, "Load-bearing wall section")
		masonry.wall(section, frame * cf * CFrame.new(0, baseY, 0), w, h, 1.5, seed, false)
	end
	local function longitudinal(name, x, z, w, h, baseY)
		wall(name, CFrame.new(x, 0, z), w, h, baseY)
	end
	local function transverse(name, x, z, w, h, baseY)
		wall(name, CFrame.new(x, 0, z) * CFrame.Angles(0, math.pi / 2, 0), w, h, baseY)
	end
	-- Entrance has a real lintel and broad stone jambs; doors are not decorative rectangles in arches.
	for _, side in { -1, 1 } do
		transverse("Entrance side masonry", 19, side * 10, 11, 11, 0)
	end
	transverse("Entrance lintel and upper wall", 19, 0, 9, 2.5, 8.5)
	-- Rear wall is interrupted for the kitchen firebox; other buildings have a continuous rear wall.
	if kind == "Kitchens" then
		transverse("Rear wall below hearth lintel", -19, -4.75, 21.5, 11, 0)
		-- 3.5-stud end pier is constructed directly rather than calling MasonryKit with width <4.
		box(
			result,
			frame,
			"Rear corner pier",
			-19,
			5.5,
			13.75,
			1.5,
			11,
			3.5,
			stone,
			Enum.Material.Limestone,
			true
		)
		transverse("Masonry above firebox", -19, 9, 6, 5.4, 5.6)
	else
		transverse("Rear masonry", -19, 0, 31, 11, 0)
	end
	-- Side walls: two practical window openings per side. Security bars for armory, glazed elsewhere.
	for _, side in { -1, 1 } do
		local z = side * 15
		for _, segment in { { -15.75, 6.5 }, { 0, 17 }, { 15.75, 6.5 } } do
			longitudinal("Window wall pier", segment[1], z, segment[2], 11, 0)
		end
		for _, x in { -10.5, 10.5 } do
			longitudinal("Window sill masonry", x, z, 4, 3.2, 0)
			longitudinal("Window head masonry", x, z, 4, 3.8, 7.2)
			box(
				result,
				frame,
				"Projecting stone sill",
				x,
				3.2,
				z,
				4.5,
				0.25,
				2.05,
				trim,
				Enum.Material.Limestone,
				true
			)
			for _, dx in { -1.75, 1.75 } do
				timber(result, frame, "Window jamb", x + dx, 5.2, z, 0.25, 4, 0.38, false)
			end
			for _, y in { 3.35, 7.05 } do
				timber(result, frame, "Window horizontal frame", x, y, z, 3.75, 0.24, 0.38, false)
			end
			if kind == "Armory" then
				for _, dx in { -1.2, -0.6, 0, 0.6, 1.2 } do
					box(
						result,
						frame,
						"Security window bar",
						x + dx,
						5.2,
						z,
						0.14,
						3.7,
						0.18,
						iron,
						Enum.Material.Metal,
						true
					)
				end
			else
				for _, dx in { -0.85, 0.85 } do
					local pane = box(
						result,
						frame,
						"Leaded window glass",
						x + dx,
						5.2,
						z,
						1.66,
						3.55,
						0.10,
						Color3.fromRGB(167, 192, 185),
						Enum.Material.Glass,
						true
					)
					pane.Transparency, pane.Reflectance, pane.CastShadow = 0.42, 0.04, false
					timber(
						result,
						frame,
						"Window horizontal lead bar",
						x + dx,
						5.2,
						z,
						1.66,
						0.08,
						0.16,
						false
					)
				end
				timber(result, frame, "Window central mullion", x, 5.2, z, 0.16, 3.7, 0.3, false)
			end
		end
	end
	-- Tie beams at the eaves, rafters above the 8-stud headroom envelope.
	local eave, ridge, half = 11, 17, 15.8
	for _, x in { -17, -9, 0, 9, 17 } do
		timber(result, frame, "Roof tie beam", x, 10.75, 0, 0.48, 0.5, 30.4, true)
		for _, side in { -1, 1 } do
			beam(
				result,
				frame,
				"Roof rafter",
				Vector3.new(x, ridge - 0.45, 0),
				Vector3.new(x, eave - 0.45, side * 15),
				0.4,
				0.48,
				oak,
				Enum.Material.Wood,
				true
			)
		end
	end
	for _, side in { -1, 1 } do
		local a, b = Vector3.new(0, ridge, 0), Vector3.new(0, eave, side * half)
		local slope = (b - a).Magnitude
		-- Roof extends only to X +/-20.4; chimney shaft is entirely beyond that edge.
		local cf = CFrame.lookAt((a + b) / 2, b)
		part(
			result,
			"Continuous slate roof deck",
			frame * cf,
			Vector3.new(40.8, 0.42, slope),
			slate,
			Enum.Material.Slate,
			true
		)
		for row = 1, 8 do
			local t = (row - 0.5) / 8
			local center = a:Lerp(b, t) + Vector3.new(0, 0.29, 0)
			local count = 12
			for i = 1, count do
				local x = -20.4 + (i - 0.5) * 40.8 / count
				part(
					result,
					"Overlapping slate tile",
					frame * CFrame.new(x, center.Y, center.Z) * cf.Rotation,
					Vector3.new(40.8 / count - 0.035, 0.17, slope / 8 + 0.12),
					slate:Lerp(stone, ((row + i) % 4) * 0.05),
					Enum.Material.Slate,
					false
				)
			end
		end
		for _, x in { -19, 19 } do
			for j = 0, 11 do
				local z0, z1 = half * j / 12, half * (j + 1) / 12
				local height = (ridge - eave) * (1 - z1 / half)
				if height > 0.05 then
					box(
						result,
						frame,
						"Stepped gable infill",
						x,
						eave + height / 2,
						side * (z0 + z1) / 2,
						1.5,
						height,
						z1 - z0,
						stone,
						Enum.Material.Limestone,
						true
					)
				end
			end
			beam(
				result,
				frame,
				"Gable rake trim",
				Vector3.new(x, ridge, 0),
				Vector3.new(x, eave, side * half),
				0.4,
				0.42,
				trim,
				Enum.Material.Limestone,
				false
			)
		end
	end
	box(result, frame, "Slate ridge cap", 0, ridge + 0.25, 0, 41, 0.45, 0.85, trim, Enum.Material.Slate, true)
end
function Kit.build(parent, masonry)
	local results = {}
	for index, entry in
		{
			{ "Barracks", -64, 28, "Rest and equipment close to defensive stairs" },
			{ "Armory", -64, -12, "Secure equipment near the barracks" },
			{ "Kitchens", 64, 28, "Prepare meals near provisions and service routes" },
			{ "Stores", 64, -12, "Receive and distribute food and supplies" },
		}
	do
		local name, x, z, purpose = entry[1], entry[2], entry[3], entry[4]
		local frame = CFrame.new(x, 0, z) * CFrame.Angles(0, if x < 0 then 0 else math.pi, 0)
		local building = model(parent, name, purpose)
		results[name] = building
		building:SetAttribute("FootprintWidth", 40)
		building:SetAttribute("FootprintDepth", 32)
		local furnishings =
			model(building, "Furnished interior", "All furniture sits outside the primary entrance aisle")
		if name == "Barracks" then
			for _, side in { -1, 1 } do
				for _, bx in { -13, -5, 3, 11 } do
					bed(furnishings, frame, bx, side * 10.5, side)
					chest(furnishings, frame, bx, side * 6.5)
				end
			end
			bench(furnishings, frame, -16, 0, 3) -- rear end, beyond the center aisle probe
		elseif name == "Armory" then
			for _, rx in { -11, 2, 12 } do
				weaponRack(furnishings, frame, rx, -12.8)
			end
			worktable(furnishings, frame, "Equipment inspection table", -4, 9, 9, 3.5)
			rack(furnishings, frame, 11, 12.8, "Equipment shelving")
			chest(furnishings, frame, -13, 11.5)
			armoryDoor(building, frame)
		elseif name == "Kitchens" then
			hearth(building, frame)
			worktable(furnishings, frame, "Daylit preparation table", -4, 10, 9, 3.2)
			worktable(furnishings, frame, "Serving table", 7, -9, 10, 3.2)
			rack(furnishings, frame, -11, -13, "Provision shelving")
			barrel(furnishings, frame, 13, 12)
			barrel(furnishings, frame, 9, 12)
			for _, px in { -6, -3, 0 } do
				local bowl = box(
					furnishings,
					frame,
					"Preparation bowl",
					px,
					3.02,
					10,
					0.9,
					0.3,
					0.9,
					clay,
					Enum.Material.SmoothPlastic,
					false
				)
				bowl.Shape = Enum.PartType.Ball
			end
		else
			for _, side in { -1, 1 } do
				for _, bx in { -12, -7, -2 } do
					barrel(furnishings, frame, bx, side * 11)
				end
				for _, cx in { 4, 8, 12 } do
					crate(furnishings, frame, cx, 0, side * 11)
					if cx ~= 8 then
						crate(furnishings, frame, cx, 1.76, side * 11)
					end
				end
				rack(furnishings, frame, -9, side * 6.6, "Provision shelving")
			end
			for _, sx in { -16, -13 } do
				local sack = box(
					furnishings,
					frame,
					"Grain sack",
					sx,
					1.05,
					8,
					2.4,
					2.1,
					2.1,
					linen,
					Enum.Material.Fabric,
					true
				)
				sack.Shape = Enum.PartType.Ball
			end
		end
		shell(building, frame, masonry, name, 190600 + index)
		lantern(building, frame, 15, -13.7)
		lantern(building, frame, -15, 13.7)
	end
	return results
end
return Kit
