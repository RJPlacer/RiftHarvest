-- Server-authoritative cosmetic routines. Station interactions remain unchanged.
local Lighting = game:GetService("Lighting")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Schedule = require(ReplicatedStorage:WaitForChild("Shared").ClanSchedule)
local Scenery = require(script.Parent.Scenery)
local Routines = {}
local wood = Color3.fromRGB(105, 77, 54)
local dark = Color3.fromRGB(68, 48, 36)
local stone = Color3.fromRGB(101, 107, 106)
local slate = Color3.fromRGB(68, 82, 87)
local linen = Color3.fromRGB(193, 174, 138)
local red = Color3.fromRGB(121, 63, 49)
local function block(parent, name, at, size, color, material, solid, rotation)
	return Scenery.part(
		parent,
		name,
		size,
		CFrame.new(at) * (rotation or CFrame.identity),
		color,
		material,
		solid
	)
end
local function lamp(parent, at)
	local flame = block(
		parent,
		"Lodge lantern",
		at,
		Vector3.new(0.45, 0.65, 0.45),
		Color3.fromRGB(255, 186, 105),
		Enum.Material.Neon,
		false
	)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Brightness, glow.Range, glow.Parent = flame.Color, 1.7, 19, flame
end
local function lodge(parent, x, count)
	local z = 533
	local model = Instance.new("Model")
	model.Name, model.Parent = "Grimhorn sleeping lodge", parent
	local function p(name, xx, yy, zz, sx, sy, sz, tint, material, solid, rotation)
		return block(
			model,
			name,
			Vector3.new(x + xx, yy, z + zz),
			Vector3.new(sx, sy, sz),
			tint,
			material,
			solid,
			rotation
		)
	end
	p("Lodge masonry footing", 0, 0.36, 0, 23, 0.72, 22, stone, Enum.Material.Cobblestone, true)
	p("Lodge plank floor", 0, 0.76, 0, 22, 0.08, 21.4, wood, Enum.Material.WoodPlanks, true)
	for i = 1, 2 do
		local h = i * 0.4
		p(
			"Lodge entry step",
			0,
			h / 2,
			11 + (2 - i + 0.5) * 1.25,
			7.8,
			h,
			1.3,
			stone,
			Enum.Material.Slate,
			true
		)
	end
	for _, side in { -1, 1 } do
		p("Lodge sill", side * 11, 1.6, 0, 0.85, 1.6, 21.8, stone, Enum.Material.Cobblestone, true)
		p("Lodge upper wall", side * 11, 5.7, 0, 0.8, 2.4, 21.8, wood, Enum.Material.WoodPlanks, true)
		for _, zz in { -10, -3.5, 3.5, 10 } do
			p("Lodge oak frame", side * 11, 4, zz, 0.95, 6.4, 0.95, dark, Enum.Material.Wood, true)
		end
		for _, zz in { -6.8, 0, 6.8 } do
			p("Window sill", side * 11, 2.45, zz, 1.15, 0.22, 5.6, wood, Enum.Material.Wood, true)
			p("Window mullion", side * 11, 3.55, zz, 0.26, 2.05, 0.3, dark, Enum.Material.Wood, false)
		end
		p("Front gable wing", side * 7.5, 3.9, 10.65, 7, 6.2, 0.8, wood, Enum.Material.WoodPlanks, true)
		local rise, run = 7.8, 12.2
		p(
			"Steep lodge roof",
			side * run / 2,
			7.1 + rise / 2,
			0,
			math.sqrt(run * run + rise * rise),
			0.58,
			24,
			slate,
			Enum.Material.Slate,
			true,
			CFrame.Angles(0, 0, -side * math.atan(rise / run))
		)
		for _, zz in { -11.7, 11.7 } do
			Scenery.beam(
				model,
				"Gable verge",
				Vector3.new(x + side * run, 7.1, z + zz),
				Vector3.new(x, 14.9, z + zz),
				0.58,
				dark,
				true
			)
		end
		lamp(model, Vector3.new(x + side * 4.5, 4.9, z + 11.2))
	end
	p("Back wall", 0, 3.9, -10.65, 22.4, 6.2, 0.8, wood, Enum.Material.WoodPlanks, true)
	p("Door header", 0, 7, 10.65, 8.2, 0.8, 0.85, dark, Enum.Material.Wood, true)
	p("Ridge timber", 0, 15, 0, 0.8, 0.8, 24.5, dark, Enum.Material.Wood, true)
	-- Fill both high gables with stepped timber courses rather than leaving the attic open.
	for _, side in { -1, 1 } do
		for i = 0, 7 do
			local width = 22 * (1 - (i + 0.5) / 8)
			p(
				"Gable plank course",
				0,
				7.1 + (i + 0.5) * 0.95,
				side * 10.65,
				width,
				0.96,
				0.65,
				wood,
				Enum.Material.WoodPlanks,
				true
			)
		end
	end
	lamp(model, Vector3.new(x, 5.9, z))
	local destinations = {}
	for i = 1, count do
		local side = if i % 2 == 0 then 1 else -1
		local zz = if i <= 2 then -4.7 else 3.3
		local bx = side * 7.6
		p("Bed timber frame", bx, 1.32, zz, 3.1, 0.85, 6.2, dark, Enum.Material.Wood, true)
		p("Bed mattress", bx, 1.84, zz, 2.85, 0.35, 5.9, linen, Enum.Material.Fabric, true)
		p("Wool bedcover", bx, 2.04, zz + 0.75, 2.9, 0.15, 4.2, red, Enum.Material.Fabric, false)
		p("Pillow", bx, 2.11, zz - 2.05, 2.2, 0.29, 1.1, linen, Enum.Material.Fabric, false)
		p("Bed headboard", bx, 2, zz - 3.08, 3.15, 1.9, 0.38, wood, Enum.Material.Wood, true)
		p("Personal foot chest", bx, 1.39, zz + 3.6, 2.6, 1.15, 0.95, wood, Enum.Material.WoodPlanks, true)
		table.insert(destinations, Vector3.new(x + side * 3.4, 0.80, z + zz))
	end
	return destinations
end

local function yard(parent)
	local at = Vector3.new(86, 0.15, 553)
	for i = 1, 10 do
		local a = i * math.pi * 2 / 10
		block(
			parent,
			"Common fire ring",
			at + Vector3.new(math.cos(a) * 1.5, 0.28, math.sin(a) * 1.5),
			Vector3.new(0.9, 0.56, 0.85),
			stone,
			Enum.Material.Rock,
			true
		)
	end
	local ember = block(
		parent,
		"Common hearth",
		at + Vector3.new(0, 0.3, 0),
		Vector3.new(1.8, 0.4, 1.8),
		Color3.fromRGB(230, 115, 50),
		Enum.Material.Neon,
		false
	)
	local fire = Instance.new("Fire")
	fire.Heat, fire.Size, fire.Parent = 4, 3, ember
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Parent = ember.Color, 23, 2.6, ember
	for _, side in { -1, 1 } do
		local x = side * 10
		block(
			parent,
			"Common bench seat",
			at + Vector3.new(x, 1.22, 0),
			Vector3.new(1.7, 0.3, 5.8),
			wood,
			Enum.Material.WoodPlanks,
			true
		)
		for _, zz in { -2, 2 } do
			block(
				parent,
				"Bench leg",
				at + Vector3.new(x, 0.55, zz),
				Vector3.new(0.8, 1.1, 0.7),
				dark,
				Enum.Material.Wood,
				true
			)
		end
	end
	return at
end

local function state(model: Model, root: BasePart, value: string)
	if root:GetAttribute("ClanState") == value then
		return
	end
	root:SetAttribute("ClanState", value)
	local head = model:FindFirstChild("Head")
	local sign = head and head:FindFirstChild("ClanNameplate")
	local label = sign and sign:FindFirstChild("Status")
	local name = root:GetAttribute("ClanName")
	if label and label:IsA("TextLabel") and type(name) == "string" then
		label.Text = name .. "\n" .. value
	end
end

local function move(
	model: Model,
	root: BasePart,
	goal: Vector3,
	params: RaycastParams,
	stillWanted: () -> boolean
): boolean
	local path = PathfindingService:CreatePath({
		AgentRadius = 1.6,
		AgentHeight = 5.3,
		AgentCanJump = false,
		WaypointSpacing = 4,
	})
	local ok = pcall(function()
		path:ComputeAsync(root.Position + Vector3.new(0, 2, 0), goal + Vector3.new(0, 2, 0))
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success or not model.Parent or not stillWanted() then
		path:Destroy()
		return false
	end
	local points = path:GetWaypoints()
	path:Destroy()
	state(model, root, "Walking")
	local function advance(target: Vector3): boolean
		local deadline = os.clock() + 12
		while model.Parent and stillWanted() and os.clock() < deadline do
			local dt = math.min(task.wait(0.12), 0.2)
			if not model.Parent or not stillWanted() then
				return false
			end
			local from = root.Position
			local delta = (target - from) * Vector3.new(1, 0, 1)
			if delta.Magnitude <= 0.32 then
				return true
			end
			local direction = delta.Unit
			local step = direction * math.min(delta.Magnitude, dt * 4.2)
			local nextXZ = from + step
			-- Ground probe is local, never a ray from above a roof; reject deep water and cliffs.
			local floor = workspace:Raycast(nextXZ + Vector3.new(0, 1.25, 0), Vector3.new(0, -3.5, 0), params)
			if
				not floor
				or floor.Material == Enum.Material.Water
				or math.abs(floor.Position.Y - from.Y) > 1.05
			then
				return false
			end
			local nextPos = Vector3.new(nextXZ.X, floor.Position.Y + 0.015, nextXZ.Z)
			local side = Vector3.new(-direction.Z, 0, direction.X)
			-- A short three-height, three-width clearance probe guards against furniture/walls.
			-- Other NPCs are non-queryable; they do not block this route.
			for _, height in { 1.2, 3, 4.75 } do
				for _, width in { -0.85, 0, 0.85 } do
					local hit = workspace:Raycast(
						from + Vector3.new(0, height, 0) + side * width,
						nextPos - from + direction * 0.8,
						params
					)
					if hit then
						return false
					end
				end
			end
			model:PivotTo(CFrame.lookAt(nextPos, nextPos + direction))
		end
		return false
	end
	for _, waypoint in points do
		if waypoint.Action == Enum.PathWaypointAction.Jump or not advance(waypoint.Position) then
			return false
		end
	end
	return advance(goal)
end

function Routines.start(world)
	local group = world.root:FindFirstChild("Grimhorn Clansfolk", true)
	if not group then
		return
	end
	local housing = Instance.new("Folder")
	housing.Name, housing.Parent = "Grimhorn clan quarters", world.root
	local beds = lodge(housing, 72, 4)
	for _, bed in lodge(housing, 104, 3) do
		table.insert(beds, bed)
	end
	local common = yard(housing)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { world.root, workspace.Terrain }
	params.RespectCanCollide = true
	params.IgnoreWater = false
	local order = { Mentor = 1, Smith = 2, Cook = 3, Refiner = 4, Seed = 5, Keeper = 6, Herder = 7 }
	-- Spawn after World.build returns, allowing pathfinding navigation data to initialize.
	for _, npc in group:GetChildren() do
		if not npc:IsA("Model") then
			continue
		end
		local root = npc.PrimaryPart
		if not root then
			continue
		end
		local style = root:GetAttribute("ClanOccupation")
		local home = root:GetAttribute("ClanHome")
		if type(style) ~= "string" or typeof(home) ~= "CFrame" then
			continue
		end
		local i = order[style]
		if not i then
			continue
		end
		local bed = beds[i]
		local angle = (i - 1) * 2 * math.pi / 7
		local meeting = common + Vector3.new(math.cos(angle) * 6.3, 0, math.sin(angle) * 6.3)
		local offset = (i - 1) * 0.11
		task.spawn(function()
			task.wait(4 + i * 0.4)
			while npc.Parent do
				local phase = Schedule.phase(Lighting.ClockTime, offset)
				local goal = if phase == "Working"
					then home.Position
					elseif phase == "Gathering" then meeting
					else bed
				local planar = (root.Position - goal) * Vector3.new(1, 0, 1)
				local reached = planar.Magnitude <= 0.65 and math.abs(root.Position.Y - goal.Y) <= 1.2
				if not reached then
					reached = move(npc, root, goal, params, function()
						return Schedule.phase(Lighting.ClockTime, offset) == phase
					end)
				end
				if not npc.Parent then
					break
				end
				if reached then
					if phase == "Working" and root:GetAttribute("ClanState") ~= phase then
						npc:PivotTo(CFrame.new(root.Position) * home.Rotation)
					elseif phase == "Gathering" and root:GetAttribute("ClanState") ~= phase then
						npc:PivotTo(
							CFrame.lookAt(root.Position, Vector3.new(common.X, root.Position.Y, common.Z))
						)
					end
					state(npc, root, phase)
					task.wait(3 + i * 0.1)
				else
					-- Stay in the last safe spot; retry later rather than teleport through walls.
					state(npc, root, "Waiting")
					task.wait(10 + i * 0.5)
				end
			end
		end)
	end
end
return Routines
