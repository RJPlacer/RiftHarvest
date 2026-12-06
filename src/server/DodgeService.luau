local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Stamina = require(Shared.Stamina)
local Catalog = require(Shared.Catalog)
local RunService = game:GetService("RunService")
local DodgeService = {}
DodgeService.__index = DodgeService
function DodgeService.new()
	return setmetatable({ states = {}, active = {} }, DodgeService)
end
function DodgeService:state(player, race, now)
	local entry = self.states[player]
	if not entry or entry.race ~= race then
		local stats = Catalog.Races[race]
		entry = {
			race = race,
			value = Stamina.new(if stats then stats.Agility else 0, if stats then stats.Vitality else 0, now),
		}
		self.states[player] = entry
	end
	Stamina.update(entry.value, now)
	return entry.value
end
function DodgeService:cancel(player)
	local active = self.active[player]
	if active then
		active.cancelled = true
		active.finish()
	end
	player:SetAttribute("DodgeUntil", 0)
end
function DodgeService:reset(player)
	self:cancel(player)
	self.states[player] = nil
end
function DodgeService:start(player, race, direction, now)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local h = character and character:FindFirstChildOfClass("Humanoid")
	if
		not root
		or not h
		or h.Health <= 0
		or h.FloorMaterial == Enum.Material.Air
		or h.Sit
		or self.active[player]
	then
		return false, "Dodge needs solid ground and a living character."
	end
	local vector = if direction == "Back"
		then -root.CFrame.LookVector
		elseif direction == "Left" then -root.CFrame.RightVector
		elseif direction == "Right" then root.CFrame.RightVector
		else root.CFrame.LookVector
	vector = Vector3.new(vector.X, 0, vector.Z)
	if vector.Magnitude < 0.01 or vector.Magnitude ~= vector.Magnitude then
		return false, "Invalid dodge direction."
	end
	vector = vector.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local size = Vector3.new(2.4, 3.4, 2.4)
	local obstacle = workspace:Blockcast(root.CFrame, size, vector * 2, params)
	if obstacle then
		return false, "There is no room to dodge that way."
	end
	local allowed, message = Stamina.spend(self:state(player, race, now), now)
	if not allowed then
		return false, message
	end
	local speed, rotate = h.WalkSpeed, h.AutoRotate
	h.WalkSpeed = 0
	h.AutoRotate = false
	-- Only this short movement window is server-owned; the client chooses a direction enum, never distance/speed.
	local ownership = false
	if root:CanSetNetworkOwnership() then
		root:SetNetworkOwner(nil)
		ownership = true
	end
	local active = { cancelled = false, done = false }
	self.active[player] = active
	player:SetAttribute("DodgeUntil", now + Stamina.EvadeTime)
	local connection
	local started = now
	local traveled = 0
	function active.finish()
		if active.done then
			return
		end
		active.done = true
		if connection then
			connection:Disconnect()
		end
		if h.Parent then
			h.WalkSpeed = speed
			h.AutoRotate = rotate
		end
		if root.Parent and ownership then
			root:SetNetworkOwnershipAuto()
		end
		if self.active[player] == active then
			self.active[player] = nil
		end
	end
	connection = RunService.Heartbeat:Connect(function(dt)
		if
			active.cancelled
			or player.Character ~= character
			or not root.Parent
			or h.Health <= 0
			or os.clock() - started >= Stamina.Duration
		then
			active.finish()
			return
		end
		local distance =
			math.min(Stamina.Distance - traveled, math.min(dt, 0.05) * Stamina.Distance / Stamina.Duration)
		if distance <= 0 then
			active.finish()
			return
		end
		local hit = workspace:Blockcast(root.CFrame, size, vector * (distance + 0.5), params)
		if hit then
			distance = math.max(0, math.min(distance, hit.Distance - 0.5))
		end
		if distance > 0 then
			character:PivotTo(character:GetPivot() + vector * distance)
			root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
			traveled += distance
		end
		if hit then
			active.finish()
		end
	end)
	return true, ""
end
return DodgeService
