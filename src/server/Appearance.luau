local Weapons = require(script.Parent.Weapons)
local Appearance = {}
local armorColors = {
	Briar = {
		plate = Color3.fromRGB(66, 88, 64),
		trim = Color3.fromRGB(180, 148, 75),
		gem = Color3.fromRGB(148, 224, 140),
	},
	Gloam = {
		plate = Color3.fromRGB(60, 47, 74),
		trim = Color3.fromRGB(143, 113, 161),
		gem = Color3.fromRGB(222, 94, 143),
	},
	Mithril = {
		plate = Color3.fromRGB(58, 81, 102),
		trim = Color3.fromRGB(174, 205, 219),
		gem = Color3.fromRGB(128, 236, 240),
	},
}

function Appearance.armor(character, equipped)
	local old = character:FindFirstChild("ArmorFeatures")
	if old then
		old:Destroy()
	end
	local colors = equipped and armorColors[equipped.ArmorStyle]
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not colors or not torso or not torso:IsA("BasePart") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "ArmorFeatures"
	folder:SetAttribute("ArmorName", equipped.Name)
	folder.Parent = character
	local function mount(name, size, offset, color, material)
		local part = Instance.new("Part")
		part.Name, part.Size, part.CFrame, part.Color, part.Material =
			name, size, torso.CFrame * offset, color, material
		part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow, part.Massless =
			false, false, false, false, true
		part.Parent = folder
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = torso, part, part
	end
	local chest = torso.Size
	local front = -chest.Z / 2 - 0.09
	for _, side in { -1, 1 } do
		mount(
			"Ward coat panel",
			Vector3.new(chest.X * 0.36, chest.Y * 0.58, 0.16),
			CFrame.new(side * chest.X * 0.2, -chest.Y * 0.04, front) * CFrame.Angles(0, 0, side * 0.12),
			colors.plate,
			Enum.Material.Fabric
		)
		mount(
			"Ward coat trim",
			Vector3.new(0.12, chest.Y * 0.62, 0.18),
			CFrame.new(side * chest.X * 0.4, -chest.Y * 0.04, front) * CFrame.Angles(0, 0, side * 0.14),
			colors.trim,
			Enum.Material.Metal
		)
	end
	mount(
		"Ward coat inlay",
		Vector3.new(0.25, 0.25, 0.12),
		CFrame.new(0, chest.Y * 0.16, front - 0.10) * CFrame.Angles(0, 0, math.pi / 4),
		colors.gem,
		Enum.Material.Neon
	)
end
function Appearance.apply(character, race, stats, style, role, equipped, shield)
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
	if race == "Vampire" or race == "Ghoul" then
		local vampire = race == "Vampire"
		local eye = if vampire then Color3.fromRGB(208, 68, 102) else Color3.fromRGB(92, 207, 162)
		for _, side in { -1, 1 } do
			feature(
				"Ancestral eyes",
				Vector3.new(0.21, 0.13, 0.038),
				CFrame.new(side * 0.23, 0.09, -0.53),
				eye
			)
			if vampire then
				feature(
					"Nocthar fang",
					Vector3.new(0.095, 0.18, 0.055),
					CFrame.new(side * 0.14, -0.27, -0.52),
					Color3.fromRGB(238, 232, 220)
				)
			else
				feature(
					"Marsh crystal streak",
					Vector3.new(0.13, 0.29, 0.065),
					CFrame.new(side * 0.37, -0.21, -0.50) * CFrame.Angles(0, 0, side * 0.43),
					eye
				)
			end
		end
	end
	Weapons.mount(
		character,
		folder,
		race,
		role,
		if equipped and (equipped.Role == role or (not equipped.Role and role == "Warrior"))
			then equipped
			else nil,
		shield
	)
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
