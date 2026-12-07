local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Catalog)
local Weapons = {}
local wood = Enum.Material.Wood
local metal = Enum.Material.Metal
local armed = setmetatable({}, { __mode = "k" })
local styles = {
	Elf = {
		timber = Color3.fromRGB(63, 105, 77),
		trim = Color3.fromRGB(182, 211, 137),
		edge = Color3.fromRGB(215, 233, 222),
		blade = Vector3.new(0.27, 2.65, 0.12),
		daggerLength = 1.34,
		daggerTip = 0.12,
		bow = 1.16,
		stem = 3.15,
		lanternSides = 7,
		lanternWidth = 0.44,
		focus = Color3.fromRGB(119, 237, 180),
	},
	Dwarf = {
		timber = Color3.fromRGB(71, 63, 57),
		trim = Color3.fromRGB(211, 148, 68),
		edge = Color3.fromRGB(157, 174, 184),
		blade = Vector3.new(0.59, 1.91, 0.19),
		daggerLength = 1.09,
		daggerTip = 0,
		bow = 0.84,
		stem = 2.49,
		lanternSides = 4,
		lanternWidth = 0.37,
		focus = Color3.fromRGB(240, 166, 82),
	},
	Barbarian = {
		timber = Color3.fromRGB(106, 64, 46),
		trim = Color3.fromRGB(204, 170, 123),
		edge = Color3.fromRGB(168, 177, 191),
		blade = Vector3.new(0.66, 4.05, 0.23),
		daggerLength = 1.62,
		daggerTip = -0.13,
		bow = 1.22,
		stem = 3.57,
		lanternSides = 6,
		lanternWidth = 0.55,
		focus = Color3.fromRGB(168, 162, 237),
	},
	Vampire = {
		timber = Color3.fromRGB(72, 34, 55),
		trim = Color3.fromRGB(171, 69, 100),
		edge = Color3.fromRGB(173, 164, 189),
		blade = Vector3.new(0.32, 2.41, 0.14),
		daggerLength = 1.51,
		daggerTip = 0,
		bow = 1.11,
		stem = 3.32,
		lanternSides = 3,
		lanternWidth = 0.56,
		focus = Color3.fromRGB(225, 82, 127),
	},
	Ghoul = {
		timber = Color3.fromRGB(77, 94, 67),
		trim = Color3.fromRGB(143, 174, 125),
		edge = Color3.fromRGB(154, 181, 166),
		blade = Vector3.new(0.51, 2.03, 0.17),
		daggerLength = 1.21,
		daggerTip = 0.23,
		bow = 0.93,
		stem = 2.86,
		lanternSides = 5,
		lanternWidth = 0.48,
		focus = Color3.fromRGB(97, 222, 171),
	},
}

local function attach(state, drawn)
	state.grip.Part0 = if drawn then state.hand else state.torso
	state.grip.C0 = if drawn then state.drawOffset else state.stowOffset
	state.grip.Transform = CFrame.identity
	state.grip.Part1.Parent:SetAttribute("WeaponDrawn", drawn)
end

function Weapons.mount(character, folder, race, role, equipped, shield)
	armed[character] = nil
	local kind = if role == "Archer"
		then "Bow"
		elseif role == "Mage" then "Staff"
		elseif role == "Cleric" then "Crozier"
		elseif role == "Assassin" then "Dagger"
		elseif role == "Warrior" then (if equipped
				and (equipped.WeaponStyle == "Battleaxe" or equipped.WeaponStyle == "Hatchet")
			then "Axe"
			else "Sword")
		else ""
	if kind == "" then
		return
	end
	local side = if kind == "Bow" then "Left" else "Right"
	local hand = character:FindFirstChild(side .. "Hand") or character:FindFirstChild(side .. " Arm")
	local upper = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local greatblade = kind == "Sword" and not equipped and race == "Barbarian"
	local heavyAxe = kind == "Axe" and equipped and equipped.WeaponStyle == "Battleaxe"
	local heavy = greatblade or heavyAxe
	local waistWeapon = ((kind == "Sword" or kind == "Axe") and not heavy) or kind == "Dagger"
	local torso = if waistWeapon then character:FindFirstChild("LowerTorso") or upper else upper
	if not hand or not hand:IsA("BasePart") or not torso or not torso:IsA("BasePart") then
		return
	end
	if equipped and equipped.Role and equipped.Role ~= role then
		equipped = nil
	end
	local style = styles[(equipped and equipped.Ancestry) or race]
	local oak, bronze, silver = style.timber, style.trim, style.edge
	folder:SetAttribute("WeaponName", if equipped then equipped.Name else Catalog.StarterGear[race][role])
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
	elseif kind == "Dagger" then
		offset *= CFrame.Angles(-0.32, 0, -0.12)
	elseif kind == "Staff" or kind == "Crozier" then
		offset *= CFrame.Angles(-0.22, 0, -0.18)
	end
	local stowOffset = if heavy
		then CFrame.new(0.15, -0.65, 0.5 * torso.Size.Z + 0.28) * CFrame.Angles(0, 0, -0.72)
		elseif waistWeapon then CFrame.new(0.5 * torso.Size.X + 0.16, 0.24, 0.10) * CFrame.Angles(
			math.rad(150),
			0,
			-0.20
		)
		else CFrame.new(0.10, 0.08, 0.5 * torso.Size.Z + 0.26) * CFrame.Angles(
			0,
			0,
			if kind == "Bow" then -0.66 else 0.56
		)
	local handle = part(
		"Rift" .. kind .. "Grip",
		if heavy then Vector3.new(0.27, 1.16, 0.27) else Vector3.new(0.23, 0.72, 0.23),
		torso.CFrame * stowOffset,
		oak,
		wood
	)
	local grip = Instance.new("Motor6D")
	grip.Name = "RiftGrip"
	grip.Part1 = handle
	grip.Parent = handle
	local function fitted(name, size, at, color, material, shape)
		local p = part(name, size, handle.CFrame * at, color, material, shape)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = handle
		weld.Part1 = p
		weld.Parent = p
		return p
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
		local shoulder = if greatblade then 0.61 else 0.38
		local blade = if not greatblade and race == "Barbarian"
			then Vector3.new(0.42, 2.5, 0.18)
			else style.blade
		fitted("Forged blade", blade, CFrame.new(0, shoulder + blade.Y / 2, 0), silver, metal)
		if greatblade then
			fitted(
				"Greatblade fuller",
				Vector3.new(0.12, style.blade.Y * 0.83, 0.03),
				CFrame.new(0, shoulder + style.blade.Y * 0.45, -0.13),
				bronze,
				metal
			)
		end
		fitted(
			"Guard",
			Vector3.new(0.74 + style.blade.X * 0.38, 0.14, 0.25),
			CFrame.new(0, if greatblade then 0.59 else 0.36, 0),
			bronze,
			metal
		)
		fitted(
			"Sword pommel",
			Vector3.new(0.28, 0.22, 0.27),
			CFrame.new(0, if greatblade then -0.59 else -0.37, 0),
			bronze,
			metal,
			if race == "Elf" then Enum.PartType.Ball else Enum.PartType.Block
		)
		if style == styles.Elf then
			for _, sign in { -1, 1 } do
				fitted(
					"Leaf quillon",
					Vector3.new(0.37, 0.10, 0.18),
					CFrame.new(sign * 0.33, 0.49, 0) * CFrame.Angles(0, 0, sign * 0.53),
					bronze,
					metal
				)
			end
		end
	elseif kind == "Axe" then
		local length = if heavyAxe then 3.3 else 1.95
		local crown = length - 0.45
		fitted("Axe haft", Vector3.new(0.23, length, 0.23), CFrame.new(0, length / 2 - 0.42, 0), oak, wood)
		fitted("Axe collar", Vector3.new(0.36, 0.38, 0.36), CFrame.new(0, crown, 0), bronze, metal)
		local headSides: { number } = if heavyAxe then { -1, 1 } else { 1 }

		for _, sideSign in ipairs(headSides) do
			local width = if heavyAxe then 0.92 else 0.64
			fitted(
				"Axe head",
				Vector3.new(width, if heavyAxe then 1.32 else 0.94, 0.24),
				CFrame.new(sideSign * width * 0.55, crown - 0.08, 0),
				silver,
				metal
			)
			fitted(
				"Axe cutting edge",
				Vector3.new(0.12, if heavyAxe then 1.38 else 1.0, 0.27),
				CFrame.new(sideSign * width * 1.08, crown - 0.08, 0),
				Color3.fromRGB(222, 230, 235),
				metal
			)
		end
	elseif kind == "Dagger" then
		local length = style.daggerLength
		local width = style.blade.X * 0.56 + 0.14
		local trim = if equipped and equipped.Role == "Assassin"
			then Color3.fromRGB(161, 134, 224)
			else bronze
		local bevel = if race == "Vampire" or race == "Ghoul" then style.focus else silver
		fitted("Dagger guard", Vector3.new(width + 0.19, 0.11, 0.19), CFrame.new(0, 0.33, 0), trim, metal)
		fitted("Dagger pommel", Vector3.new(0.23, 0.14, 0.23), CFrame.new(0, -0.32, 0), trim, metal)
		fitted(
			"Dagger blade",
			Vector3.new(width, length * 0.78, 0.14),
			CFrame.new(0, 0.36 + length * 0.39, 0),
			silver,
			metal
		)
		local tip = Vector3.new(style.daggerTip, 0.36 + length, 0)
		for _, sign in { -1, 1 } do
			local shoulder = Vector3.new(sign * width / 2, 0.36 + length * 0.72, 0)
			strip("Dagger bevel", shoulder, tip, 0.07, bevel, metal)
		end
		strip(
			"Dagger fuller",
			Vector3.new(0, 0.45, -0.08),
			Vector3.new(0, 0.33 + length * 0.74, -0.08),
			0.05,
			trim,
			metal
		)
	elseif kind == "Bow" then
		for _, sign in { -1, 1 } do
			local inner = Vector3.new(0, sign * 0.32, 0)
			local knee = Vector3.new(0, sign * 0.91 * style.bow, 0.21)
			local tip = Vector3.new(0, sign * 1.49 * style.bow, 0.46)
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
	elseif kind == "Crozier" then
		local crown = 0.30 + style.stem / 2
		local head = crown + 0.51
		local upgraded = equipped and equipped.Role == "Cleric"
		local rim = if upgraded then Color3.fromRGB(245, 212, 137) else bronze
		fitted("Crozier shaft", Vector3.new(0.2, style.stem, 0.2), CFrame.new(0, 0.30, 0), oak, wood)
		fitted("Crozier ferrule", Vector3.new(0.34, 0.21, 0.32), CFrame.new(0, crown, 0), rim, metal)
		fitted(
			"Crozier ferrule",
			Vector3.new(0.3, 0.2, 0.29),
			CFrame.new(0, 0.3 - style.stem / 2, 0),
			bronze,
			metal
		)
		local function framePoint(index)
			local angle = index / style.lanternSides * math.pi * 2
			return Vector3.new(math.sin(angle) * style.lanternWidth, head + math.cos(angle) * 0.54, 0)
		end
		for index = 1, style.lanternSides do
			strip("Crozier lantern frame", framePoint(index - 1), framePoint(index), 0.11, rim, metal)
		end
		fitted(
			"Grace lantern",
			Vector3.new(0.27, 0.38, 0.23),
			CFrame.new(0, head, 0) * CFrame.Angles(0, 0, if race == "Dwarf" then math.pi / 4 else 0),
			style.focus,
			Enum.Material.Neon,
			if race == "Dwarf" or race == "Vampire" then Enum.PartType.Block else Enum.PartType.Ball
		)
	else
		local crown = 0.55 + style.stem / 2
		fitted("Staff", Vector3.new(0.21, style.stem, 0.21), CFrame.new(0, 0.55, 0), oak, wood)
		fitted("Staff crown", Vector3.new(0.48, 0.23, 0.45), CFrame.new(0, crown, 0), bronze, metal)
		fitted(
			"Focus stone",
			Vector3.new(0.38, 0.48, 0.38),
			CFrame.new(0, crown + 0.27, 0),
			style.focus,
			Enum.Material.Neon,
			if style == styles.Dwarf then Enum.PartType.Block else Enum.PartType.Ball
		)
	end
	if shield and equipped and equipped.ShieldCompatible and role == "Warrior" then
		local forearm = character:FindFirstChild("LeftLowerArm") or character:FindFirstChild("Left Arm")
		if forearm and forearm:IsA("BasePart") then
			local shieldAt = forearm.CFrame
				* CFrame.new(-0.18, -0.06, -0.38)
				* CFrame.Angles(0, math.pi / 2, 0)
			local function disk(name, size, shift, tint, material)
				local diskPart = part(
					name,
					size,
					shieldAt * CFrame.new(shift, 0, 0),
					tint,
					material,
					Enum.PartType.Cylinder
				)
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = forearm, diskPart
				weld.Parent = diskPart
			end
			disk("Shield iron rim", Vector3.new(0.21, 2.25, 2.25), 0, silver, metal)
			disk("Shield oak face", Vector3.new(0.25, 2.03, 2.03), 0, oak, wood)
			disk("Shield boss", Vector3.new(0.44, 0.58, 0.58), 0.13, bronze, metal)
		end
	end
	local arrow = {}
	if kind == "Bow" then
		local quiverBase = upper.CFrame
			* CFrame.new(0.55, 0.12, 0.5 * upper.Size.Z + 0.43)
			* CFrame.Angles(0, 0, 0.44)
		local quiver = part("Quiver", Vector3.new(0.41, 1.75, 0.39), quiverBase, oak, Enum.Material.Fabric)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = upper, quiver
		weld.Parent = quiver
		for _, x in { -0.10, 0.09 } do
			local spare = part(
				"Quiver arrow",
				Vector3.new(0.07, 0.74, 0.07),
				quiverBase * CFrame.new(x, 1, 0),
				bronze,
				wood
			)
			local pin = Instance.new("WeldConstraint")
			pin.Part0, pin.Part1 = quiver, spare
			pin.Parent = spare
		end
		arrow = {
			fitted(
				"Nocked arrow",
				Vector3.new(0.05, 0.05, 1.58),
				CFrame.new(0.07, 0.14, -0.28),
				bronze,
				wood
			),
			fitted(
				"Nocked arrowhead",
				Vector3.new(0.15, 0.12, 0.23),
				CFrame.new(0.07, 0.14, -1.1),
				silver,
				metal
			),
			fitted(
				"Nocked fletching",
				Vector3.new(0.07, 0.17, 0.25),
				CFrame.new(0.07, 0.14, 0.37),
				silver,
				Enum.Material.Fabric
			),
		}
		for _, p in arrow do
			p.Transparency = 1
		end
	end
	local state = {
		hand = hand,
		torso = torso,
		grip = grip,
		stowOffset = stowOffset,
		drawOffset = offset,
		arrow = arrow,
	}
	armed[character] = state
	attach(state, false)
end

function Weapons.nock(character, visible)
	local state = armed[character]
	if not state then
		return
	end
	for _, p in state.arrow do
		p.Transparency = if visible then 0 else 1
	end
end

function Weapons.stow(character)
	local state = character and armed[character]
	if not state or not state.grip.Parent then
		return
	end
	state.untilTime = nil
	Weapons.nock(character, false)
	attach(state, false)
end

function Weapons.draw(character, nocked)
	local state = armed[character]
	if not state or not state.grip.Parent then
		return
	end
	if not state.untilTime then
		attach(state, true)
	end
	state.untilTime = os.clock() + 2.8
	local untilTime = state.untilTime
	Weapons.nock(character, nocked)
	task.delay(2.8, function()
		if armed[character] == state and state.untilTime == untilTime then
			Weapons.stow(character)
		end
	end)
end

return Weapons
