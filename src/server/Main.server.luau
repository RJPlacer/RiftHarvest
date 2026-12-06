local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local World = require(script.Parent.World)
local DataService = require(script.Parent.DataService)
local GameService = require(script.Parent.GameService)
local net = Instance.new("Folder")
net.Name = "RiftNet"
net.Parent = ReplicatedStorage
for _, name in { "Request", "Snapshot", "Effect" } do
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = net
end
local data = DataService.new()
local gameService = GameService.new(World.build(), data, net)
gameService:bind()
data:start()
local function added(player)
	local s, message = data:load(player)
	if not s then
		player:Kick(message)
		return
	end
	if not player.Parent then
		data:close(player)
		return
	end
	player.CharacterAdded:Connect(function(c)
		gameService:character(player, c)
	end)
	-- Avatar accessories load asynchronously; reapply appearance without changing health.
	player.CharacterAppearanceLoaded:Connect(function(c)
		local session = data.sessions[player]
		local h = c:FindFirstChildOfClass("Humanoid")
		if session and h then
			local health = h.Health
			local stats = require(ReplicatedStorage.Shared.Catalog).Races[session.data.Race]
			require(script.Parent.Appearance).apply(
				c,
				session.data.Race,
				stats,
				session.data.Appearance,
				session.data.Role
			)
			h.Health = math.min(h.MaxHealth, health)
		end
	end)
	if player.Character then
		task.spawn(function()
			gameService:character(player, player.Character)
		end)
	end
end
Players.PlayerAdded:Connect(added)
for _, player in Players:GetPlayers() do
	task.spawn(added, player)
end
Players.PlayerRemoving:Connect(function(p)
	gameService:remove(p)
	data:close(p)
end)
game:BindToClose(function()
	local pending = 0
	for p in data.sessions do
		pending += 1
		task.spawn(function()
			data:close(p)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)
print("[RiftHarvest] Chapter II: The Wildlands slice initialized. Cloud saves: " .. tostring(data.cloud))

local Lighting = game:GetService("Lighting")
task.spawn(function()
	while task.wait(5) do
		Lighting.ClockTime = (Lighting.ClockTime + 0.1) % 24
	end
end)
