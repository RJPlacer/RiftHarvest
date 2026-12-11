local City = require(script.Parent.CityPlan)
local Build = require(script.Parent.CityBuildKit)

local Works = {}
local damp = Color3.fromRGB(93, 101, 71)
local moss = Color3.fromRGB(86, 112, 66)

local function surfaceTrace(parent, name, x, z, size, angle, color)
	local y = City.grade(z) + 0.038
	local patch = Build.part(
		parent,
		name,
		CFrame.new(x, y, z) * CFrame.Angles(0, angle, 0),
		size,
		color,
		Enum.Material.Ground,
		false
	)
	patch:SetAttribute("BudgetDecoration", true)
	return patch
end

function Works.build(root, built)
	local weathered = Build.model(root, "Weathered city details")
	local barn = built[8].Barn
	local frame = barn.Frame
	-- The north corner of the old storage stall loses its completed roof bay.
	local collapsed = barn.CollapseBay
	assert(collapsed and collapsed.Parent == barn.Model, "Missing intact barn roof bay")
	collapsed:Destroy()
	barn.Model:SetAttribute("LostRoofBay", "North roof bay 1")

	local fall = Build.model(weathered, "Fallen roof in the unused storage stall")
	for _, timber in
		{
			{ x = -12.55, z = -6.7, angle = 0.42, length = 3.05, pitch = 0.12 },
			{ x = -11.1, z = -5.0, angle = -0.32, length = 3.7, pitch = -0.08 },
		}
	do
		local part = Build.part(
			fall,
			"Grounded fallen rafter",
			frame * CFrame.new(timber.x, 0.40, timber.z) * CFrame.Angles(timber.pitch, timber.angle, 0),
			Vector3.new(0.35, 0.36, timber.length),
			Build.Timber,
			Enum.Material.Wood,
			false
		)
		part.CastShadow = true
	end
	for i = 1, 6 do
		local x = -14.15 + i * 0.61
		local z = -7.5 + (i % 3) * 0.86
		Build.part(
			fall,
			"Lapped roof fragment",
			frame * CFrame.new(x, 0.24, z) * CFrame.Angles(0.03, 0.23 * i, 0.05),
			Vector3.new(0.92, 0.14, 1.18),
			Color3.fromRGB(120, 95, 64),
			Enum.Material.WoodPlanks,
			false
		)
	end
	Build.part(
		weathered,
		"Rain stain directly under the failed bay",
		frame * CFrame.new(-12, 0.177, -4.65),
		Vector3.new(4.35, 0.021, 6.25),
		Color3.fromRGB(88, 78, 61),
		Enum.Material.WoodPlanks,
		false
	)
	for _, trace in
		{
			{ -214, 456.3, 0.8 },
			{ -213.5, 479.5, 1.5 },
			{ -190.4, 487, 0.2 },
			{ -206.75, 392.85, -0.58 },
			{ -190, 393.85, 0.6 },
			{ 171.75, 467.9, 0.19 },
			{ 222.8, 451, -0.1 },
			{ -221.5, 473, -0.3 },
		}
	do
		surfaceTrace(
			weathered,
			"Moss on a sheltered damp edge",
			trace[1],
			trace[2],
			Vector3.new(1.35, 0.035, 0.89),
			trace[3],
			moss
		)
		surfaceTrace(
			weathered,
			"Old runoff mark",
			trace[1] + 0.28,
			trace[2] + 0.46,
			Vector3.new(0.9, 0.019, 0.42),
			trace[3] + 0.15,
			damp
		)
	end
	return { Model = weathered, Barn = barn }
end

return Works
