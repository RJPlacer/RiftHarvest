local Weapons = {}
local oak = Color3.fromRGB(100, 67, 41)
local bronze = Color3.fromRGB(181, 132, 71)
local silver = Color3.fromRGB(195, 207, 207)
local wood = Enum.Material.Wood
local metal = Enum.Material.Metal

function Weapons.mount(character, folder, race, role)
	local kind = if role == "Archer" or (role == "" and race == "Elf")
		then "Bow"
		elseif role == "Mage" then "Staff"
		elseif role == "Warrior" then "Sword"
		else ""
	if kind == "" then
		return
	end
	local side = if kind == "Bow" then "Left" else "Right"
	local hand = character:FindFirstChild(side .. "Hand") or character:FindFirstChild(side .. " Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local function part(name, size, at, color, material, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = at
		p.Color = color
		p.Material = material
		if shape then
			p.Shape = shape
		end
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.RootPriority = -127
		p.Parent = folder
		return p
	end
	local offset = CFrame.new(if kind == "Bow" then -0.15 else 0.18, -hand.Size.Y * 0.5 + 0.13, -0.19)
	if kind == "Sword" then
		-- The blade extends above and forward of the hand.
		offset *= CFrame.Angles(-0.48, 0, -0.26)
	elseif kind == "Staff" then
		offset *= CFrame.Angles(-0.22, 0, -0.18)
	end
	local handle =
		part("Rift" .. kind .. "Grip", Vector3.new(0.23, 0.72, 0.23), hand.CFrame * offset, oak, wood)
	local grip = Instance.new("Motor6D")
	grip.Name = "RiftGrip"
	grip.Part0 = hand
	grip.Part1 = handle
	grip.C0 = offset
	grip.Parent = handle
	local function fitted(name, size, at, color, material, shape)
		local p = part(name, size, handle.CFrame * at, color, material, shape)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = p
		weld.Parent = p
	end
	local function strip(name, from, to, width, tint, material)
		fitted(
			name,
			Vector3.new(width, width, (to - from).Magnitude),
			CFrame.lookAt((from + to) / 2, to),
			tint,
			material
		)
	end
	if kind == "Sword" then
		fitted("Forged blade", Vector3.new(0.34, 2.28, 0.14), CFrame.new(0, 1.52, 0), silver, metal)
		fitted("Bronze guard", Vector3.new(0.88, 0.14, 0.24), CFrame.new(0, 0.36, 0), bronze, metal)
		fitted("Sword pommel", Vector3.new(0.28, 0.19, 0.27), CFrame.new(0, -0.37, 0), bronze, metal)
	elseif kind == "Bow" then
		for _, sign in { -1, 1 } do
			local inner = Vector3.new(0, sign * 0.32, 0)
			local knee = Vector3.new(0, sign * 0.91, 0.21)
			local tip = Vector3.new(0, sign * 1.49, 0.46)
			strip("Yew stave", inner, knee, 0.2, oak, wood)
			strip("Bow recurve", knee, tip, 0.13, bronze, wood)
			strip(
				"Bowstring",
				tip,
				Vector3.new(0, 0, 0.46),
				0.035,
				Color3.fromRGB(221, 214, 184),
				Enum.Material.Fabric
			)
		end
	else
		fitted("Ashwood staff", Vector3.new(0.19, 3.1, 0.19), CFrame.new(0, 0.55, 0), oak, wood)
		fitted("Staff crown", Vector3.new(0.48, 0.23, 0.45), CFrame.new(0, 2.1, 0), bronze, metal)
		fitted(
			"Focus stone",
			Vector3.new(0.38, 0.48, 0.38),
			CFrame.new(0, 2.37, 0),
			Color3.fromRGB(183, 146, 220),
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
	end
end

return Weapons
