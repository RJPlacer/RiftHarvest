local Scenery = require(script.Parent.Scenery)
local WildlifeVisuals = {}

local umber = Color3.fromRGB(128, 88, 57)
local cream = Color3.fromRGB(216, 189, 141)
local dark = Color3.fromRGB(77, 59, 45)

function WildlifeVisuals.deer(model, root)
	local visual = { parts = {}, limbs = {} }
	local function piece(name, size, offset, color, shape, angle)
		local cf = CFrame.new(offset) * CFrame.Angles(angle or 0, 0, 0)
		local p = Scenery.part(
			model,
			name,
			size,
			root.CFrame * cf,
			color,
			Enum.Material.SmoothPlastic,
			false,
			shape
		)
		table.insert(visual.parts, p)
		return p, cf
	end
	piece("Russet coat", Vector3.new(1.55, 1.37, 2.72), Vector3.new(0, 0.16, 0), umber, Enum.PartType.Ball)
	piece(
		"Deer neck",
		Vector3.new(0.8, 1.42, 0.74),
		Vector3.new(0, 0.87, -1.01),
		umber,
		Enum.PartType.Ball,
		-0.29
	)
	piece("Deer head", Vector3.new(0.73, 0.76, 1.15), Vector3.new(0, 1.51, -1.43), umber, Enum.PartType.Ball)
	piece(
		"Deer muzzle",
		Vector3.new(0.59, 0.45, 0.52),
		Vector3.new(0, 1.34, -1.93),
		cream,
		Enum.PartType.Ball
	)
	piece(
		"Deer tail",
		Vector3.new(0.43, 0.73, 0.35),
		Vector3.new(0, 0.35, 1.35),
		cream,
		Enum.PartType.Ball,
		0.22
	)
	for _, side in { -1, 1 } do
		local antler =
			piece("Deer antler", Vector3.new(0.11, 0.88, 0.12), Vector3.new(side * 0.31, 2.14, -1.13), cream)
		antler.CFrame *= CFrame.Angles(0.3, 0, -side * 0.33)
		local tine =
			piece("Antler tine", Vector3.new(0.1, 0.44, 0.1), Vector3.new(side * 0.48, 2.29, -1.23), cream)
		tine.CFrame *= CFrame.Angles(-0.45, 0, -side * 0.55)
		piece(
			"Deer eye",
			Vector3.new(0.08, 0.13, 0.12),
			Vector3.new(side * 0.35, 1.61, -1.65),
			dark,
			Enum.PartType.Ball
		)
		for _, z in { -0.84, 0.83 } do
			local p, cf =
				piece("Deer leg", Vector3.new(0.23, 1.78, 0.32), Vector3.new(side * 0.51, -1.20, z), dark)
			table.insert(visual.limbs, { part = p, cf = cf, side = if z < 0 then side else -side })
		end
	end
	return visual
end

function WildlifeVisuals.ram(character, root, drop)
	local model = Instance.new("Model")
	model.Name = "Grimhorn trail ram"
	local fleece = Color3.fromRGB(159, 144, 115)
	local function piece(name, size, offset, color, shape, rotation, phase)
		local cf = CFrame.new(offset + Vector3.new(0, -drop, 0)) * (rotation or CFrame.identity)
		local p = Scenery.part(
			model,
			name,
			size,
			root.CFrame * cf,
			color,
			Enum.Material.SmoothPlastic,
			false,
			shape
		)
		p.Anchored = false
		p.Massless = true
		p.RootPriority = -127
		if phase then
			local pivot = cf * CFrame.new(0, 0.56, 0)
			local motor = Instance.new("Motor6D")
			motor.Part0, motor.Part1, motor.C0, motor.C1 = root, p, pivot, CFrame.new(0, 0.56, 0)
			motor.Name = "Trail ram gait"
			motor:SetAttribute("Phase", phase)
			motor.Parent = p
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, p
			weld.Parent = p
		end
		return p
	end
	piece("Shaggy fleece", Vector3.new(2.2, 1.75, 4.05), Vector3.new(0, 0, 0.14), fleece, Enum.PartType.Ball)
	piece(
		"Ram brow",
		Vector3.new(1.4, 1.46, 1.55),
		Vector3.new(0, 0.47, -1.85),
		Color3.fromRGB(139, 119, 91),
		Enum.PartType.Ball
	)
	piece("Ram muzzle", Vector3.new(0.84, 0.67, 0.92), Vector3.new(0, 0.09, -2.46), dark, Enum.PartType.Ball)
	piece(
		"Saddle blanket",
		Vector3.new(1.9, 0.29, 1.93),
		Vector3.new(0, 0.78, 0.2),
		Color3.fromRGB(102, 51, 46)
	)
	piece("Leather saddle", Vector3.new(1.05, 0.29, 1.35), Vector3.new(0, 1, 0.2), dark)
	for _, side in { -1, 1 } do
		for i = 0, 3 do
			local angle = i * math.pi / 3
			piece(
				"Curled ram horn",
				Vector3.new(0.24, 0.58, 0.35),
				Vector3.new(side * 0.71, 0.44 + math.cos(angle) * 0.53, -1.71 + math.sin(angle) * 0.48),
				cream,
				Enum.PartType.Ball,
				CFrame.Angles(angle + 0.7, 0, 0)
			)
		end
		for _, z in { -1.15, 1.31 } do
			piece(
				"Ram leg",
				Vector3.new(0.39, 1.47, 0.52),
				Vector3.new(side * 0.67, -1.09, z),
				dark,
				nil,
				nil,
				if z < 0 then side else -side
			)
		end
	end
	model.Parent = character
	return model
end

return WildlifeVisuals
