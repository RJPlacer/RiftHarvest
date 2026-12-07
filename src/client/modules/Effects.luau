local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local CombatPose = require(script.Parent.CombatPose)
local Effects = {}
local folder = Instance.new("Folder")
folder.Name = "Local Rift Effects"
folder.Parent = workspace
local random = Random.new()
local function piece(name, size, cf, color, lifetime, shape)
	if #folder:GetChildren() > 160 then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	p.Parent = folder
	Debris:AddItem(p, lifetime)
	return p
end
local function tween(p, duration, goal)
	if p then
		TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
			:Play()
	end
end
local function ring(cf, color, radius, duration)
	for i = 1, 16 do
		local a = i * math.pi / 8
		local p = piece(
			"Expanding sigil",
			Vector3.new(0.12, 0.12, radius * 0.38),
			cf * CFrame.Angles(0, a, 0) * CFrame.new(radius, 0, 0),
			color,
			duration
		)
		tween(
			p,
			duration,
			{ CFrame = cf * CFrame.Angles(0, a, 0) * CFrame.new(radius * 1.7, 0, 0), Transparency = 1 }
		)
	end
end
local function motes(cf, color, count, rise)
	for _ = 1, count do
		local at = cf
			* CFrame.new(random:NextNumber(-2.7, 2.7), random:NextNumber(-1, 2), random:NextNumber(-2.7, 2.7))
		local p = piece("Mana mote", Vector3.new(0.17, 0.35, 0.17), at, color, 0.8)
		tween(p, 0.75, {
			CFrame = at
				* CFrame.new(random:NextNumber(-1, 1), rise, random:NextNumber(-1, 1))
				* CFrame.Angles(1, 2, 1),
			Transparency = 1,
			Size = Vector3.new(0.05, 0.05, 0.05),
		})
	end
end
function Effects.play(kind, cf, character, destination)
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - cf.Position).Magnitude > 220 then
		return
	end
	local green = Color3.fromRGB(128, 228, 158)
	local gold = Color3.fromRGB(239, 189, 103)
	if kind == "Prepare" then
		CombatPose.play(character, destination)
	elseif kind == "Impact" and type(destination) == "number" and destination > 0 then
		task.delay(destination, function()
			Effects.play("Impact", cf)
		end)
	elseif kind == "Strike" or kind == "Dagger" then
		local dagger = kind == "Dagger"
		local radius = if dagger then 2.8 else 4.2
		local tint = if dagger then Color3.fromRGB(211, 192, 248) else Color3.fromRGB(239, 230, 188)
		for i = 1, 12 do
			local a = -1.25 + i * 0.21
			local localCF = CFrame.new(math.sin(a) * radius, 0.6 + math.cos(a) * 0.4, -math.cos(a) * radius)
			local p = piece(
				if dagger then "Dagger crescent" else "Sword crescent",
				Vector3.new(0.14, 0.12, 0.95),
				cf * localCF * CFrame.Angles(0, -a + math.pi / 2, 0),
				tint,
				0.24
			)
			if p then
				p.Transparency = 0.1 + i * 0.025
			end
			tween(p, 0.22, { Transparency = 1, Size = Vector3.new(0.03, 0.03, 0.4) })
		end
	elseif kind == "Overhead" then
		local tint = Color3.fromRGB(239, 230, 188)
		for i = 1, 10 do
			local a = -0.95 + i * 0.19
			local at = cf
				* CFrame.new(0.18, 0.5 + math.sin(a) * 3, -math.cos(a) * 3.8)
				* CFrame.Angles(-a, 0, 0)
			local p = piece("Overhead arc", Vector3.new(0.16, 0.14, 0.85), at, tint, 0.24)
			tween(p, 0.22, { Transparency = 1 })
		end
	elseif kind == "Thrust" then
		local p = piece(
			"Thrust trail",
			Vector3.new(0.12, 0.12, 4.1),
			cf * CFrame.new(0.2, 0.7, -2.8),
			Color3.fromRGB(239, 230, 188),
			0.19
		)
		tween(p, 0.17, { Transparency = 1, Size = Vector3.new(0.04, 0.04, 0.8) })
	elseif kind == "Parry" then
		motes(cf * CFrame.new(0, 0.6, -1.8), Color3.fromRGB(250, 217, 135), 8, 1.5)
	elseif kind == "Arrow" or kind == "Spell" or kind == "Radiance" then
		local grip = character
			and character:FindFirstChild(
				if kind == "Arrow"
					then "RiftBowGrip"
					elseif kind == "Radiance" then "Grace lantern"
					else "Focus stone",
				true
			)
		local at = if grip and grip:IsA("BasePart")
			then grip.Position
			else cf.Position + Vector3.new(0, 0.8, 0)
		local to = destination or (at + cf.LookVector * 14)
		if (to - at).Magnitude < 0.1 then
			return
		end
		local launch = CFrame.lookAt(at, to)
		local flight = to - at
		if kind == "Arrow" then
			for _, spec in
				{
					{
						"Arrow shaft",
						Vector3.new(0.06, 0.06, 1.7),
						0,
						Enum.Material.Wood,
						Color3.fromRGB(148, 102, 53),
					},
					{
						"Arrowhead",
						Vector3.new(0.16, 0.12, 0.25),
						-0.93,
						Enum.Material.Metal,
						Color3.fromRGB(209, 225, 218),
					},
					{
						"Arrow fletching",
						Vector3.new(0.1, 0.22, 0.3),
						0.67,
						Enum.Material.Fabric,
						Color3.fromRGB(231, 216, 181),
					},
				}
			do
				local part = piece(spec[1], spec[2], launch * CFrame.new(0, 0, spec[3]), spec[5], 0.27)
				if part then
					part.Material = spec[4]
					TweenService:Create(
						part,
						TweenInfo.new(0.14, Enum.EasingStyle.Linear),
						{ Position = part.Position + flight }
					):Play()
					task.delay(0.14, function()
						tween(part, 0.10, { Transparency = 1 })
					end)
				end
			end
		else
			local light = if kind == "Radiance"
				then Color3.fromRGB(255, 220, 124)
				else Color3.fromRGB(177, 131, 255)
			local projectile = piece(kind, Vector3.new(0.22, 0.22, 1.4), launch, light, 0.25)
			tween(projectile, 0.19, { Position = to, Transparency = 1 })
		end
	elseif kind == "GraceCast" then
		CombatPose.play(character, "Grace")
		ring(cf * CFrame.new(0, -2.5, 0), gold, 3.2, 0.68)
	elseif kind == "GraceHeal" then
		motes(cf, Color3.fromRGB(255, 230, 152), 9, 3.4)
	elseif kind == "Heal" then
		ring(cf * CFrame.new(0, -2.5, 0), green, 2.4, 0.75)
		motes(cf, green, 18, 4)
	elseif kind == "Rage" then
		local ochre = Color3.fromRGB(229, 116, 71)
		ring(cf * CFrame.new(0, -2.5, 0), ochre, 2.7, 0.65)
		motes(cf, ochre, 12, 3)
	elseif kind == "Ward" then
		ring(cf * CFrame.new(0, -2.5, 0), gold, 2.8, 0.8)
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local bubble =
			piece("Stoneguard barrier", Vector3.new(6.5, 7.5, 6.5), cf, gold, 5, Enum.PartType.Ball)
		if bubble then
			bubble.Transparency = 0.8
			if root then
				bubble.Anchored = false
				bubble.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = bubble
				weld.Parent = bubble
			end
			task.delay(4.5, function()
				tween(bubble, 0.45, { Transparency = 1 })
			end)
		end
		motes(cf, gold, 12, 2)
	elseif kind == "VeilStrike" then
		motes(cf, Color3.fromRGB(197, 153, 243), 10, 2.7)
	elseif kind == "Dodge" or kind == "VeilStep" then
		local pose = if destination == "Back"
			then "DodgeBack"
			elseif destination == "Left" then "DodgeLeft"
			elseif destination == "Right" then "DodgeRight"
			else "Dodge"
		CombatPose.play(character, pose)
		local veil = kind == "VeilStep"
		local color = if veil then Color3.fromRGB(136, 95, 188) else Color3.fromRGB(164, 199, 205)
		for i = 1, 3 do
			task.delay(i * 0.055, function()
				local r = character and character:FindFirstChild("HumanoidRootPart")
				if not r then
					return
				end
				local ghost = piece(
					if veil then "Veil afterimage" else "Dodge afterimage",
					Vector3.new(2, 3.8, 1),
					r.CFrame,
					color,
					0.3
				)
				if ghost then
					ghost.Transparency = 0.6
				end
				tween(ghost, 0.28, { Transparency = 1 })
			end)
		end
	elseif kind == "EnemyWindup" or kind == "HeavyWindup" then
		ring(
			cf * CFrame.new(0, -2.5, 0),
			Color3.fromRGB(229, 100, 77),
			if kind == "HeavyWindup" then 8 else 4.5,
			if kind == "HeavyWindup" then 1.15 else 0.85
		)
	elseif kind == "Evade" then
		ring(cf, Color3.fromRGB(162, 219, 231), 1, 0.3)
	else
		motes(
			cf,
			if kind == "EnemyImpact"
				then Color3.fromRGB(218, 113, 100)
				elseif kind == "Shatter" then Color3.fromRGB(178, 124, 230)
				else gold,
			10,
			if kind == "Shatter" then 3 else 1
		)
	end
end
function Effects.start(remote)
	remote.OnClientEvent:Connect(Effects.play)
end
return Effects
