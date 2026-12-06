local Appearance = {}
function Appearance.apply(character, race, stats)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local head = character:FindFirstChild("Head")
	if not humanoid or not stats then
		return
	end
	humanoid.MaxHealth = stats.Health
	humanoid.Health = stats.Health
	humanoid.WalkSpeed = stats.Speed
	local old = character:FindFirstChild("RacialFeatures")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "RacialFeatures"
	folder.Parent = character
	local function feature(name, size, offset, color)
		if not head then
			return
		end
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CFrame = head.CFrame * offset
		p.Parent = folder
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = p
		weld.Parent = p
	end
	if race == "Elf" then
		for _, sign in { -1, 1 } do
			feature(
				"Ancestral ear",
				Vector3.new(0.22, 0.65, 0.3),
				CFrame.new(sign * 0.65, 0.2, 0) * CFrame.Angles(0, 0, sign * -0.5),
				Color3.fromRGB(190, 171, 139)
			)
		end
	elseif race == "Dwarf" then
		feature(
			"Stonewake beard clasp",
			Vector3.new(0.65, 0.6, 0.3),
			CFrame.new(0, -0.6, -0.45),
			Color3.fromRGB(166, 124, 69)
		)
	end
	local height = humanoid:FindFirstChild("BodyHeightScale")
	local width = humanoid:FindFirstChild("BodyWidthScale")
	if height then
		height.Value = if race == "Dwarf" then 0.85 else 1.05
	end
	if width then
		width.Value = if race == "Dwarf" then 1.1 else 0.9
	end
	character:SetAttribute("Race", race)
	character:SetAttribute("Role", "Warrior")
	for _, attribute in { "Strength", "Agility", "Intellect", "Vitality", "Mana", "Power" } do
		character:SetAttribute(attribute, stats[attribute])
	end
end
return Appearance
