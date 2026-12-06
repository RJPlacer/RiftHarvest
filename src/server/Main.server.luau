--!nonstrict
-- Only this server owns player balances, node reserves, cooldowns, and purchases.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Economy = require(ReplicatedStorage.Shared.Economy)(Config)
local Town = require(ReplicatedStorage.Shared.Town)(Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local World = require(script.Parent.World)
local world = World.build(Config)
local sessions = {}
local town = Town.new()
World.updateTown(world, town.Completed)

local net = Instance.new("Folder")
net.Name = "RiftNet"
net:SetAttribute("PulseEpoch", workspace:GetServerTimeNow())
local action = Instance.new("RemoteEvent")
action.Name = "Action"
action.Parent = net
local feedback = Instance.new("RemoteEvent")
feedback.Name = "Feedback"
feedback.Parent = net

local function pulseNow()
	return Rules.pulse(workspace:GetServerTimeNow() - net:GetAttribute("PulseEpoch"), Config.PulsePeriod, Config.PulseDuration)
end

local function send(player, message, openShop)
	local session = sessions[player]
	if not session then return end
	local profile = session.Profile
	session.Coins.Value = profile.Coins
	feedback:FireClient(player, {
		Coins = profile.Coins,
		Energy = profile.Energy,
		ToolLevel = profile.ToolLevel,
		BagLevel = profile.BagLevel,
		TotalSold = profile.TotalSold,
		Town = Town.status(town),
	}, message, openShop == true)
end

local function nearby(player, target)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then return false end
	return Rules.inRange((root.Position - target.Position).Magnitude, Config.InteractDistance)
end

local function handle(player, name, target)
	local session = sessions[player]
	if not session then return end
	local profile, timers = session.Profile, session.Timers
	local now = os.clock()
	if name == "Sync" then
		if Rules.allow(timers, "Sync", now, 1) then send(player) end
	elseif name == "Gather" then
		-- Never trust a client-supplied quantity, price, cooldown, or arbitrary part.
		if typeof(target) ~= "Instance" then return end
		local node = world.NodeByPart[target]
		if not node or node.Remaining <= 0 or not nearby(player, node.Part) then return end
		if not Rules.allow(timers, "Gather", now, Config.GatherCooldown) then return end
		local gained = Economy.gather(profile, node.Remaining, pulseNow())
		if gained <= 0 then send(player, "Tank full! Visit the gold refinery.") return end
		node.Remaining -= gained
		if node.Remaining == 0 then node.ReadyAt = now + Config.NodeRespawnSeconds end
		World.updateNode(node, pulseNow())
		send(player, "+" .. tostring(gained) .. " energy")
	elseif name == "Sell" then
		if not Rules.allow(timers, "Station", now, Config.ActionCooldown) then return end
		if not nearby(player, world.Sell) then send(player, "Move closer to the gold refinery.") return end
		local delivered = profile.Energy
		local earned = Economy.sell(profile)
		local previous = town.Completed
		local changed = Town.deliver(town, delivered)
		if changed then
			World.updateTown(world, town.Completed)
			for other in sessions do
				if other ~= player then
					send(other, if town.Completed > previous then "Town repair complete! Check your mission." else nil)
				end
			end
		end
		local message = if earned > 0 then "Delivered " .. delivered .. " energy / earned " .. earned .. " coins." else "Gather energy first."
		if town.Completed > previous then
			message = if town.Completed == #Config.TownProjects then "Town restored! The bridge is now open." else Config.TownProjects[town.Completed].Title .. " / complete!"
		end
		send(player, message)
	elseif name == "OpenShop" then
		if not Rules.allow(timers, "Station", now, Config.ActionCooldown) then return end
		if not nearby(player, world.Shop) then send(player, "Move closer to the blue workshop.") return end
		send(player, "Choose your next upgrade.", true)
	elseif name == "BuyTool" or name == "BuyBag" then
		if not Rules.allow(timers, "Station", now, Config.ActionCooldown) then return end
		if not nearby(player, world.Shop) then send(player, "Move closer to the blue workshop.") return end
		local _, message = Economy.buy(profile, if name == "BuyTool" then "Tool" else "Bag")
		send(player, message, true)
	end
end

-- Rate limit before inspecting the payload. All routes also share action cooldowns.
action.OnServerEvent:Connect(function(player, name, target)
	local session = sessions[player]
	if not session or not Rules.allow(session.Timers, "Remote", os.clock(), Config.RemoteCooldown) then return end
	if typeof(name) ~= "string" then return end
	if name ~= "Sync" and name ~= "Gather" and name ~= "Sell" and name ~= "OpenShop" and name ~= "BuyTool" and name ~= "BuyBag" then return end
	handle(player, name, target)
end)

for _, node in world.Nodes do
	node.Prompt.Triggered:Connect(function(player) handle(player, "Gather", node.Part) end)
	World.updateNode(node, false)
end
world.SellPrompt.Triggered:Connect(function(player) handle(player, "Sell") end)
world.ShopPrompt.Triggered:Connect(function(player) handle(player, "OpenShop") end)

local function joined(player)
	if sessions[player] then return end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = stats
	stats.Parent = player
	sessions[player] = { Profile = Economy.new(), Timers = {}, Coins = coins }
	-- Client requests Sync after connecting its listener; no race with initial UI load.
end
Players.PlayerAdded:Connect(joined)
Players.PlayerRemoving:Connect(function(player) sessions[player] = nil end)
for _, player in Players:GetPlayers() do joined(player) end
net.Parent = ReplicatedStorage

task.spawn(function()
	local previousPulse = false
	while true do
		local pulse, seconds = pulseNow()
		local now = os.clock()
		for _, node in world.Nodes do
			if node.Remaining == 0 and now >= node.ReadyAt then
				node.Remaining = Config.NodeEnergy
				World.updateNode(node, pulse)
			elseif pulse ~= previousPulse then
				World.updateNode(node, pulse)
			end
		end
		world.Rift.Color = if pulse then Color3.fromRGB(195, 143, 255) else Color3.fromRGB(108, 123, 255)
		world.RiftLabel.Text = if pulse then "PULSE ACTIVE\n2x gather / " .. seconds .. "s" else "NEXT PULSE\n" .. seconds .. "s"
		previousPulse = pulse
		task.wait(0.25)
	end
end)

print("[Rift Harvest] Ready. Session-only progress; no DataStore calls.")
