-- Client-only butterflies: bounded count and 30 Hz update, with streaming-aware anchor discovery.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Ambient = {}
function Ambient.start()
	local hidden = false
	local folder = Instance.new("Folder")
	folder.Name = "Local meadow butterflies"
	folder.Parent = workspace
	local entries = {}
	local random = Random.new(63017)
	local function part(name, size, color)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = folder
		return p
	end
	local function add(anchor)
		if entries[anchor] then
			return
		end
		local count = 0
		for _ in entries do
			count += 1
		end
		if count >= 5 then
			return
		end
		local swarm = {}
		for i = 1, 2 do
			local color = if i == 1 then Color3.fromRGB(233, 181, 83) else Color3.fromRGB(178, 157, 220)
			table.insert(swarm, {
				body = part("Butterfly body", Vector3.new(0.1, 0.1, 0.45), Color3.fromRGB(55, 44, 37)),
				left = part("Butterfly left wing", Vector3.new(0.6, 0.04, 0.5), color),
				right = part("Butterfly right wing", Vector3.new(0.6, 0.04, 0.5), color),
				phase = random:NextNumber(0, 10),
				index = i,
			})
		end
		entries[anchor] = swarm
	end
	local function remove(anchor)
		local swarm = entries[anchor]
		if not swarm then
			return
		end
		for _, b in swarm do
			b.body:Destroy()
			b.left:Destroy()
			b.right:Destroy()
		end
		entries[anchor] = nil
	end
	CollectionService:GetInstanceAddedSignal("RiftButterflyAnchor"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("RiftButterflyAnchor"):Connect(remove)
	for _, anchor in CollectionService:GetTagged("RiftButterflyAnchor") do
		add(anchor)
	end
	local elapsed, step = 0, 0
	RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		step += dt
		if step < 1 / 30 then
			return
		end
		step = 0
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		for anchor, swarm in entries do
			if not anchor:IsDescendantOf(workspace) then
				remove(anchor)
				continue
			end
			local visible = not hidden and (camera.CFrame.Position - anchor.Position).Magnitude < 145
			for _, b in swarm do
				b.body.Transparency = if visible then 0 else 1
				b.left.Transparency = b.body.Transparency
				b.right.Transparency = b.body.Transparency
				if not visible then
					continue
				end
				local t = elapsed + b.phase
				local at = anchor.Position
					+ Vector3.new(math.sin(t * 0.43) * 5, math.sin(t * 1.6) * 0.8, math.cos(t * 0.55) * 4)
				local facing = CFrame.new(at) * CFrame.Angles(0, t * 0.6, 0)
				local flap = math.sin(t * 18) * 0.85
				b.body.CFrame = facing
				b.left.CFrame = facing
					* CFrame.new(-0.12, 0, 0)
					* CFrame.Angles(0, 0, flap)
					* CFrame.new(-0.28, 0, 0)
				b.right.CFrame = facing
					* CFrame.new(0.12, 0, 0)
					* CFrame.Angles(0, 0, -flap)
					* CFrame.new(0.28, 0, 0)
			end
		end
	end)
	return function(value)
		hidden = value == true
	end
end
return Ambient
