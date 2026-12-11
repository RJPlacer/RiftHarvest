local City = require(script.Parent.CityPlan)
local Plan = require(script.Parent.CityWorkshopPlan)
local Masonry = require(script.Parent.MasonryKit)
local Timber = require(script.Parent.TimberKit)
local Interior = require(script.Parent.InteriorKit)
local Roof = require(script.Parent.RoofKit)

local Works = {}
local oak = Color3.fromRGB(93, 67, 46)
local iron = Color3.fromRGB(66, 63, 62)
local stone = Color3.fromRGB(138, 129, 113)
local brass = Color3.fromRGB(153, 125, 77)
local floor = Plan.Floor
local halfWidth, halfDepth = Plan.HalfWidth, Plan.HalfDepth

local function model(parent, name)
	local instance = Instance.new("Model")
	instance.Name = name
	instance.Parent = parent
	return instance
end

local function part(parent, frame, name, size, color, material, solid)
	local instance = Instance.new("Part")
	instance.Name, instance.CFrame, instance.Size = name, frame, size
	instance.Color, instance.Material = color, material
	instance.Anchored, instance.CanCollide, instance.CanQuery, instance.CanTouch = true, solid, solid, false
	instance.TopSurface, instance.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	instance.Parent = parent
	return instance
end

local function wood(parent, frame, name, size)
	return part(parent, frame, name, size, oak, Enum.Material.Wood, true)
end

local function ashlar(parent, frame, width, height, thickness)
	if width >= 4 and height >= 2 and thickness >= 1 then
		Masonry.wall(parent, frame, width, height, thickness, 190518, false)
	else
		part(
			parent,
			frame * CFrame.new(0, height / 2, 0),
			"Dressed masonry",
			Vector3.new(width, height, thickness),
			stone,
			Enum.Material.Limestone,
			true
		)
	end
end

local function jambWall(parent, frame, width, height, center, openingWidth, sill, head)
	local left, right = center - openingWidth / 2, center + openingWidth / 2
	ashlar(parent, frame * CFrame.new((left - width / 2) / 2, 0, 0), left + width / 2, height, 1.1)
	ashlar(parent, frame * CFrame.new((right + width / 2) / 2, 0, 0), width / 2 - right, height, 1.1)
	if sill > 0 then
		ashlar(parent, frame * CFrame.new(center, 0, 0), openingWidth, sill, 1.1)
	end
	ashlar(parent, frame * CFrame.new(center, head, 0), openingWidth, height - head, 1.1)
end

local function glazed(parent, frame, width, height)
	local window = Timber.window(parent, frame, width, height)
	part(
		window,
		frame * CFrame.new(0, height / 2, 0),
		"Leaded workshop glass",
		Vector3.new(width, height, 0.07),
		Color3.fromRGB(158, 178, 163),
		Enum.Material.Glass,
		true
	).Transparency =
		0.46
end

local function timberWindow(parent, frame, bay, x, span, sill, top)
	Timber.panel(
		parent,
		frame,
		bay,
		Plan.Eave - floor,
		{ x1 = x - span / 2, x2 = x + span / 2, y1 = sill, y2 = top }
	)
	glazed(parent, frame * CFrame.new(x, sill, 0), span, top - sill)
end

local function entrance(parent, frame, name)
	local door = Timber.door(parent, frame, 6, 8.9)
	door.Name = name
	for _, object in door:GetDescendants() do
		if object:IsA("ProximityPrompt") then
			object.ObjectText = name
		end
	end
	return { Model = door, Frame = frame }
end

local function markerSign(parent, frame, name)
	for _, x in { -2, 2 } do
		wood(parent, frame * CFrame.new(x, 0.47, -0.35), "Sign bracket", Vector3.new(0.15, 0.16, 0.82))
	end
	local board = wood(parent, frame, "Workshop signboard", Vector3.new(6.1, 1.1, 0.15))
	local surface = Instance.new("SurfaceGui")
	surface.Face, surface.PixelsPerStud = Enum.NormalId.Back, 35
	surface.Parent = board
	local text = Instance.new("TextLabel")
	text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	text.Text, text.Font, text.TextScaled = name, Enum.Font.Garamond, true
	text.TextColor3 = Color3.fromRGB(238, 221, 190)
	text.Parent = surface
end

local function lamp(parent, frame, reach)
	wood(
		parent,
		frame * CFrame.new(0, reach / 2 + 0.17, 0),
		"Lantern suspension",
		Vector3.new(0.13, reach, 0.13)
	)
	local lampPart = part(
		parent,
		frame,
		"Shielded workshop lantern",
		Vector3.new(0.61, 0.8, 0.61),
		brass,
		Enum.Material.Metal,
		false
	)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range = Color3.fromRGB(255, 199, 136), 1.8, 18
	light.Parent = lampPart
end

local function building(parent, f)
	local height = Plan.Eave - floor
	part(
		parent,
		f * CFrame.new(0, floor - 0.24, 0),
		"Masonry bearing floor",
		Vector3.new(2 * halfWidth + 0.16, 0.48, 2 * halfDepth + 0.16),
		stone,
		Enum.Material.Cobblestone,
		true
	)

	-- West room is masonry. East framing bears on the same continuous plinth.
	local front = f * CFrame.new(0, floor, halfDepth)
	local back = f * CFrame.new(0, floor, -halfDepth)
	jambWall(parent, front * CFrame.new(-8, 0, 0), 16, height, Plan.ForgeDoorX + 8, 6, 0, 8.9)
	jambWall(parent, back * CFrame.new(-8, 0, 0), 16, height, 0, 5.1, 4.2, 8.9)
	glazed(parent, back * CFrame.new(-8, 4.2, 0), 5.1, 4.7)
	local x = Plan.JoineryDoorX - 8
	Timber.panel(
		parent,
		front * CFrame.new(8, 0, 0),
		16,
		height,
		{ x1 = x - 3, x2 = x + 3, y1 = 0, y2 = 8.9 }
	)
	timberWindow(parent, back * CFrame.new(8, 0, 0), 16, 2.45, 6, 3.2, 8.5)

	local west = f * CFrame.new(-halfWidth, floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
	local east = f * CFrame.new(halfWidth, floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
	jambWall(parent, west, 2 * halfDepth, height, -Plan.HearthZ, 6.3, 0, 5.62)
	timberWindow(parent, east, 2 * halfDepth, 2.2, 5.4, 3, 8.4)
	local divider = f * CFrame.new(0, floor, 0) * CFrame.Angles(0, math.pi / 2, 0)
	ashlar(parent, divider, 2 * halfDepth, height, 1.3)
	local roof = Roof.gable(
		parent,
		f,
		2 * halfWidth,
		Plan.Eave,
		halfDepth,
		-halfDepth,
		Plan.Rise,
		"slate",
		true,
		190519
	)

	-- Join the two gables and the firewall to the roof profile.
	for _, wallX in { -halfWidth, 0, halfWidth } do
		for i = 1, 20 do
			local level = (i - 0.5) / 20
			part(
				parent,
				f * CFrame.new(wallX, Plan.Eave + Plan.Rise * level, 0),
				"Gable infill",
				Vector3.new(
					if wallX == 0 then 1.3 else 0.54,
					Plan.Rise / 20 + 0.012,
					2 * halfDepth * (1 - level)
				),
				stone,
				Enum.Material.Limestone,
				true
			)
		end
	end
	for _, bay in { -8, 9 } do
		wood(
			parent,
			f * CFrame.new(bay, Plan.Eave - 0.34, 0),
			"Roof tie on bearing plates",
			Vector3.new(0.48, 0.62, 2 * halfDepth)
		)
		lamp(parent, f * CFrame.new(bay, 9, 0), Plan.Eave - 9.8)
	end
	local doors = {
		entrance(parent, front * CFrame.new(Plan.ForgeDoorX, 0, 0), "Smithy entrance"),
		entrance(parent, front * CFrame.new(Plan.JoineryDoorX, 0, 0), "Joinery entrance"),
	}
	markerSign(parent, front * CFrame.new(Plan.ForgeDoorX, 9.75, 0.85), "Smithy")
	markerSign(parent, front * CFrame.new(Plan.JoineryDoorX, 9.75, 0.85), "Joinery")
	return doors, roof, west * CFrame.new(-Plan.HearthZ, 0, 0)
end

local function prompt(parent, frame, objectName, action, key)
	local anchor = part(
		parent,
		frame,
		action .. " control",
		Vector3.new(0.18, 0.18, 0.18),
		oak,
		Enum.Material.Wood,
		false
	)
	anchor.Transparency, anchor.CastShadow = 1, false
	local control = Instance.new("ProximityPrompt")
	control.ObjectText, control.ActionText = objectName, action
	control.MaxActivationDistance, control.RequiresLineOfSight = 5.5, true
	control.KeyboardKeyCode = key or Enum.KeyCode.E
	control.Parent = anchor
	return control
end

local function forge(parent, f, fireFrame)
	local hearth = Interior.hearth(parent, fireFrame, Plan.Eave + Plan.Rise + 0.8)
	hearth.Name = "Smithy forge and exterior flue"
	local fireControl = hearth:FindFirstChildWhichIsA("ProximityPrompt", true)
	fireControl.ObjectText = "Smithy forge"

	local bellows = f * CFrame.new(-12.7, 0, -6.7)
	wood(parent, bellows * CFrame.new(0, 0.7, 0), "Bellows support", Vector3.new(1.85, 1.4, 1.5))
	part(
		parent,
		bellows * CFrame.new(0, 1.65, 0),
		"Folded leather bellows",
		Vector3.new(1.67, 0.55, 1.3),
		Color3.fromRGB(89, 69, 52),
		Enum.Material.Fabric,
		true
	)
	wood(
		parent,
		bellows * CFrame.new(0.33, 2.08, 0) * CFrame.Angles(0, 0, 0.2),
		"Bellows lever",
		Vector3.new(2.5, 0.18, 0.28)
	)

	local a = f * CFrame.new(Plan.Anvil.x, 0, Plan.Anvil.z)
	local support = wood(
		parent,
		a * CFrame.new(0, 1.08, 0) * CFrame.Angles(0, 0, math.pi / 2),
		"Anvil stump",
		Vector3.new(2.16, 1.48, 1.48)
	)
	support.Shape = Enum.PartType.Cylinder
	part(
		parent,
		a * CFrame.new(0, 2.23, 0),
		"Anvil heel and base",
		Vector3.new(1.55, 0.35, 1.04),
		iron,
		Enum.Material.Metal,
		true
	)
	part(
		parent,
		a * CFrame.new(0, 2.58, 0),
		"Anvil waist",
		Vector3.new(1.2, 0.48, 0.88),
		iron,
		Enum.Material.Metal,
		true
	)
	part(
		parent,
		a * CFrame.new(0, 2.96, 0),
		"Anvil face",
		Vector3.new(2.78, 0.36, 1.03),
		iron,
		Enum.Material.Metal,
		true
	)
	part(
		parent,
		a * CFrame.new(1.58, 2.95, 0),
		"Anvil horn",
		Vector3.new(0.7, 0.29, 0.65),
		iron,
		Enum.Material.Metal,
		false
	)
	Interior.shelf(parent, f * CFrame.new(-4.15, floor, -6.95))

	local bin = f * CFrame.new(-18.05, 0, 4.95)
	for _, side in { -1, 1 } do
		part(
			parent,
			bin * CFrame.new(side * 1.13, 0.83, 0),
			"Stone charcoal bin wall",
			Vector3.new(0.24, 1.66, 3.15),
			stone,
			Enum.Material.Limestone,
			true
		)
	end
	part(
		parent,
		bin * CFrame.new(0, 0.69, 0),
		"Covered charcoal reserve",
		Vector3.new(2.25, 1.37, 2.88),
		Color3.fromRGB(64, 59, 53),
		Enum.Material.Slate,
		true
	)
	wood(
		parent,
		bin * CFrame.new(0, 1.72, 0) * CFrame.Angles(0.1, 0, 0),
		"Rain cover over charcoal",
		Vector3.new(2.72, 0.18, 3.32)
	)

	local trough = f * CFrame.new(Plan.Trough.x, 0, Plan.Trough.z)
	part(
		parent,
		trough * CFrame.new(0, 0.36, 0),
		"Quench trough base",
		Vector3.new(3.4, 0.72, 2),
		stone,
		Enum.Material.Limestone,
		true
	)
	for _, side in { -1, 1 } do
		part(
			parent,
			trough * CFrame.new(side * 1.55, 0.97, 0),
			"Quench end wall",
			Vector3.new(0.3, 0.52, 2),
			stone,
			Enum.Material.Limestone,
			true
		)
		part(
			parent,
			trough * CFrame.new(0, 0.97, side * 0.87),
			"Quench side wall",
			Vector3.new(2.8, 0.52, 0.26),
			stone,
			Enum.Material.Limestone,
			true
		)
	end
	part(
		parent,
		trough * CFrame.new(0, 0.94, 0),
		"Quench water",
		Vector3.new(2.82, 0.09, 1.48),
		Color3.fromRGB(94, 141, 149),
		Enum.Material.Glass,
		false
	).Transparency =
		0.32

	local station = model(parent, "Shared hinge fitting station")
	local stages = {
		Hot = part(
			station,
			fireFrame * CFrame.new(0, 0.37, 1.1),
			"Heated blank",
			Vector3.new(1, 0.13, 0.48),
			Color3.fromRGB(249, 132, 68),
			Enum.Material.Neon,
			false
		),
		Shaped = part(
			station,
			a * CFrame.new(-0.1, 3.2, 0),
			"Shaped fitting",
			Vector3.new(1.1, 0.13, 0.65),
			Color3.fromRGB(198, 110, 73),
			Enum.Material.Metal,
			false
		),
		Finished = part(
			station,
			trough * CFrame.new(1.37, 1.28, 0),
			"Finished hinge fitting",
			Vector3.new(0.7, 0.12, 0.62),
			Color3.fromRGB(145, 151, 151),
			Enum.Material.Metal,
			false
		),
	}
	local controls = {
		Heat = prompt(
			station,
			fireFrame * CFrame.new(0, 2.45, 3.1),
			"Smithy forge",
			"Heat blank",
			Enum.KeyCode.F
		),
		Hammer = prompt(station, a * CFrame.new(0, 3.65, 0.5), "Smithy anvil", "Shape hinge"),
		Quench = prompt(station, trough * CFrame.new(0.9, 2.05, 0), "Quench trough", "Quench fitting"),
		Clear = prompt(station, trough * CFrame.new(0.9, 2.05, 0), "Quench trough", "Reset demonstration"),
	}

	local stage = "Idle"
	local function sync()
		station:SetAttribute("Stage", stage)
		for name, workpiece in stages do
			workpiece.Transparency = if stage == name then 0 else 1
		end
		for action, control in controls do
			control.Enabled = Plan.advance(stage, action, hearth:GetAttribute("Lit")) ~= nil
		end
	end
	local function act(action)
		local nextStage = Plan.advance(stage, action, hearth:GetAttribute("Lit"))
		if not nextStage then
			return false
		end
		stage = nextStage
		sync()
		return true
	end
	for action, control in controls do
		control.Triggered:Connect(function()
			act(action)
		end)
	end
	hearth:GetAttributeChangedSignal("Lit"):Connect(sync)
	sync()
	return { Hearth = hearth, Frame = fireFrame, Model = station, Controls = controls, Act = act }
end

local function joinery(parent, f)
	local bench = f * CFrame.new(11, 0, -5.45)
	wood(parent, bench * CFrame.new(0, 2.74, 0), "Joinery workbench", Vector3.new(6.3, 0.26, 1.8))
	for _, x in { -2.42, 2.42 } do
		wood(parent, bench * CFrame.new(x, 1.27, 0), "Workbench trestle", Vector3.new(0.34, 2.54, 1.35))
	end
	wood(parent, bench * CFrame.new(0, 0.92, 0), "Workbench stretcher", Vector3.new(5.2, 0.26, 0.31))
	Interior.shelf(parent, f * CFrame.new(13.95, floor, 4.75) * CFrame.Angles(0, -math.pi / 2, 0))
	for i = 0, 3 do
		wood(
			parent,
			bench * CFrame.new(0.96, 2.94 + i * 0.12, -0.24),
			"Plane-dressed board",
			Vector3.new(3.5, 0.1, 0.2)
		)
	end

	local vise = model(parent, "Working joiner's vise")
	local mount = bench * CFrame.new(-2, 3.04, 0.8)
	wood(vise, mount, "Fixed vise jaw", Vector3.new(1.1, 0.44, 0.32))
	local jaw = wood(vise, mount * CFrame.new(0, 0, 0.78), "Moving vise jaw", Vector3.new(1.1, 0.44, 0.28))
	part(
		vise,
		mount * CFrame.new(0, -0.13, 0.42),
		"Vise screw",
		Vector3.new(0.16, 0.16, 1.05),
		iron,
		Enum.Material.Metal,
		false
	)
	local control = prompt(vise, mount * CFrame.new(0, 0.88, 0.65), "Joiner's vise", "Clamp timber")
	local function setClosed(closed)
		jaw.CFrame = mount * CFrame.new(0, 0, if closed then 0.35 else 0.78)
		vise:SetAttribute("Clamped", closed)
		control.ActionText = if closed then "Release timber" else "Clamp timber"
	end
	control.Triggered:Connect(function()
		setClosed(not vise:GetAttribute("Clamped"))
	end)
	setClosed(false)
	return { Model = vise, Prompt = control, Jaw = jaw, SetClosed = setClosed }
end

function Works.addPaths(terrain)
	table.insert(terrain.Surfaces, {
		name = "Paved workshop delivery court",
		bounds = Plan.Court,
		style = { Color3.fromRGB(142, 128, 108), Enum.Material.Cobblestone },
		priority = 2.65,
	})
	terrain.CompletedSites[Plan.Site] = true
end

function Works.build(parent)
	local workshop = model(parent, "Smithy and joinery")
	local f = CFrame.new(Plan.X, City.grade(Plan.Z), Plan.Z)
	local doors, roof, fireFrame = building(workshop, f)
	return {
		Model = workshop,
		Frame = f,
		Doors = doors,
		Roof = roof,
		Forge = forge(workshop, f, fireFrame),
		Vise = joinery(workshop, f),
	}
end

return Works
