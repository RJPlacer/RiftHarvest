local Appearance = {}
function Appearance.apply(character, race, stats, style, role)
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
	local circlet = if style == "Moss"
		then Color3.fromRGB(108, 148, 105)
		elseif style == "Copper" then Color3.fromRGB(194, 126, 80)
		else Color3.fromRGB(170, 172, 170)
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
	feature("Ancestral circlet", Vector3.new(1.4, 0.18, 0.18), CFrame.new(0, 0.28, -0.53), circlet)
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
	elseif race == "Barbarian" then
		for _, sign in { -1, 1 } do
			feature(
				"Grimhorn ochre stripe",
				Vector3.new(0.29, 0.105, 0.06),
				CFrame.new(sign * 0.4, -0.12, -0.51) * CFrame.Angles(0, 0, sign * 0.32),
				Color3.fromRGB(145, 67, 51)
			)
		end
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if hand then
		local handle = Instance.new("Part")
		handle.Name = "Rift sword grip"
		handle.Size = Vector3.new(0.2, 0.8, 0.2)
		handle.Color = Color3.fromRGB(91, 64, 45)
		handle.CanCollide = false
		handle.CanQuery = false
		handle.CanTouch = false
		handle.Massless = true
		handle.CFrame = hand.CFrame * CFrame.new(0, -0.4, 0)
		handle.Parent = folder
		local grip = Instance.new("Motor6D")
		grip.Name = "RiftGrip"
		grip.Part0 = hand
		grip.Part1 = handle
		grip.C0 = CFrame.new(0, -0.4, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		grip.Parent = handle
		for _, spec in
			{
				{
					"Forged blade",
					Vector3.new(0.32, 2.6, 0.12),
					Vector3.new(0, 1.6, 0),
					Color3.fromRGB(183, 192, 189),
				},
				{
					"Bronze guard",
					Vector3.new(1.1, 0.15, 0.22),
					Vector3.new(0, 0.3, 0),
					Color3.fromRGB(173, 134, 73),
				},
			}
		do
			local p = Instance.new("Part")
			p.Name = spec[1]
			p.Size = spec[2]
			p.Color = spec[4]
			p.Material = Enum.Material.Metal
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.CFrame = handle.CFrame * CFrame.new(spec[3])
			p.Parent = folder
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = p
			w.Parent = p
		end
	end
	local height = humanoid:FindFirstChild("BodyHeightScale")
	local width = humanoid:FindFirstChild("BodyWidthScale")
	if height then
		height.Value = if race == "Dwarf" then 0.85 else 1.05
	end
	if width then
		width.Value = if race == "Barbarian" then 1.13 elseif race == "Dwarf" then 1.1 else 0.9
	end
	character:SetAttribute("Race", race)
	character:SetAttribute("Role", role or "")
	for _, attribute in { "Strength", "Agility", "Intellect", "Vitality", "Mana", "Power" } do
		character:SetAttribute(attribute, stats[attribute])
	end
end
return Appearance
