local CollectionService = game:GetService("CollectionService")
local Scenery = require(script.Parent.Scenery)
local WildlifeVisuals = require(script.Parent.WildlifeVisuals)
local Visual = {}
local function monsterParts(model, root, boss)
	local scale = if boss then 1.6 else 1
	local limbs = {}
	local parts = {}
	local bark = if boss then Color3.fromRGB(78, 83, 92) else Color3.fromRGB(89, 80, 75)
	local violet = if model.Name == "Crimson Vault Wraith"
		then Color3.fromRGB(219, 67, 114)
		elseif model.Name == "Hollow Marsh Wretch" then Color3.fromRGB(91, 199, 160)
		else Color3.fromRGB(172, 105, 224)
	local function piece(name, size, offset, color, shape)
		local cf = CFrame.new(offset * scale)
		local p = Scenery.part(
			model,
			name,
			size * scale,
			root.CFrame * cf,
			color,
			Enum.Material.Slate,
			false,
			shape
		)
		table.insert(parts, p)
		return p, cf
	end
	piece("Riven torso", Vector3.new(2.5, 2.6, 1.35), Vector3.new(0, 0.2, 0), bark)
	piece(
		"Jagged breastplate",
		Vector3.new(1.7, 1.8, 0.5),
		Vector3.new(0, 0.3, -0.8),
		Color3.fromRGB(57, 62, 67)
	)
	piece(
		"Tattered waist sash",
		Vector3.new(2.6, 0.4, 1.6),
		Vector3.new(0, -1.2, 0),
		Color3.fromRGB(73, 62, 66)
	)
	piece(
		"Hanging tabard",
		Vector3.new(0.9, 1.3, 0.12),
		Vector3.new(0, -1.8, -0.75),
		Color3.fromRGB(104, 76, 106)
	)
	local core = piece("Fracture heart", Vector3.new(0.6, 1.05, 0.3), Vector3.new(0, 0.45, -1.1), violet)
	core.Material = Enum.Material.Neon
	piece(
		"Skull",
		Vector3.new(1.7, 1.4, 1.4),
		Vector3.new(0, 2.1, 0),
		Color3.fromRGB(144, 139, 117),
		Enum.PartType.Ball
	)
	piece("Jaw", Vector3.new(1.15, 0.35, 0.8), Vector3.new(0, 1.55, -0.5), bark)
	for _, side in { -1, 1 } do
		local eye =
			piece("Burning eye", Vector3.new(0.32, 0.2, 0.15), Vector3.new(side * 0.4, 2.2, -0.67), violet)
		eye.Material = Enum.Material.Neon
		local arm, cf = piece("Claw arm", Vector3.new(0.8, 2.7, 0.8), Vector3.new(side * 1.7, -0.15, 0), bark)
		table.insert(limbs, { part = arm, cf = cf, side = side, arm = true })
		local leg, lcf =
			piece("Stalking leg", Vector3.new(0.8, 2.3, 0.9), Vector3.new(side * 0.7, -2, 0.1), bark)
		table.insert(limbs, { part = leg, cf = lcf, side = -side, arm = false })
		local horn =
			piece("Antler shard", Vector3.new(0.35, 1.6, 0.4), Vector3.new(side * 0.85, 3, 0.1), bark)
		horn.CFrame *= CFrame.Angles(0, 0, side * -0.45)
		for j = 1, 2 do
			local shard = piece(
				"Corrupted shoulder shard",
				Vector3.new(0.5, 0.8 + j * 0.35, 0.5),
				Vector3.new(side * (1.2 + j * 0.3), 1.6, 0.2),
				if boss then violet else bark
			)
			shard.CFrame *= CFrame.Angles(0, 0, -side * (0.3 + j * 0.2))
		end
	end
	return { limbs = limbs, parts = parts, core = core, restColor = violet }
end
function Visual.build(model, root, boss, hunt)
	local visual = if hunt then WildlifeVisuals.deer(model, root) else monsterParts(model, root, boss)
	local scale = if boss then 1.6 elseif hunt then 0.84 else 1
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(155, 43)
	board.StudsOffset = Vector3.new(0, 4.8 * scale, 0)
	board.MaxDistance = 65
	board.Parent = root
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(1, 0, 0, 24)
	name.Font = Enum.Font.Garamond
	name.TextSize = 17
	name.TextColor3 = Color3.fromRGB(238, 221, 213)
	name.TextStrokeTransparency = 0.4
	name.Text = model.Name
	name.Parent = board
	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, -16, 0, 5)
	track.Position = UDim2.fromOffset(8, 28)
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Color3.fromRGB(43, 37, 45)
	track.Parent = board
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(187, 106, 139)
	fill.BorderSizePixel = 0
	fill.Parent = track
	CollectionService:AddTag(model, "RiftMonster")
	visual.fill, visual.board = fill, board
	return visual
end
function Visual.pose(m, now, moving)
	if m.visual.core then
		m.visual.core.Color = if m.pending then Color3.fromRGB(245, 111, 82) else m.visual.restColor
	end
	for _, limb in m.visual.limbs do
		local angle = if m.pending and limb.arm
			then -1.3
			else math.sin(now * 7) * 0.38 * limb.side * (if moving then 1 else 0.12)
		limb.part.CFrame = m.part.CFrame
			* limb.cf
			* CFrame.Angles(angle, 0, if limb.arm then limb.side * 0.12 else 0)
	end
end
function Visual.health(m)
	m.visual.fill.Size = UDim2.fromScale(math.clamp(m.hp / m.max, 0, 1), 1)
end
function Visual.dead(m, dead)
	for _, part in m.visual.parts do
		part.Transparency = if dead then 1 else 0
	end
	m.visual.board.Enabled = not dead
end
return Visual
