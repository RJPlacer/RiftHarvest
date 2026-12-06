local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CollectionService = game:GetService("CollectionService")
local Catalog = require(Shared.Catalog)
local Profile = require(Shared.Profile)
local World = require(script.Parent.World)
local Wildlife = require(script.Parent.WildlifeVisuals)
local Mount = {}
local maxStamina = 100

local function inValley(root)
	local p = root.Position
	return math.abs(p.X) < 92 and p.Z > 507 and p.Z < 748 and p.Y > -4 and p.Y < 30
end

function Mount.get(g, player)
	return g.mounts and g.mounts[player]
end

function Mount.reserve(session, now)
	return math.min(
		maxStamina,
		(session.mountReserve or maxStamina) + math.max(0, now - (session.mountReserveAt or now)) * 4
	)
end

function Mount.dismount(g, player)
	local mount = Mount.get(g, player)
	if not mount then
		return
	end
	g.mounts[player] = nil
	local s = g.data.sessions[player]
	if s then
		s.mountReserve = mount.stamina
		s.mountReserveAt = os.clock()
	end
	CollectionService:RemoveTag(mount.character, "RiftMounted")
	if mount.humanoid.Parent then
		mount.humanoid.HipHeight = mount.hipHeight
		mount.humanoid.WalkSpeed = mount.walkSpeed
		mount.humanoid.JumpHeight = mount.jumpHeight
		mount.humanoid.JumpPower = mount.jumpPower
	end
	mount.model:Destroy()
end

function Mount.action(g, player, s, root, humanoid, action, now)
	if action == "Dismount" then
		if Mount.get(g, player) then
			Mount.dismount(g, player)
			g:send(player, "Dismounted. Your trail ram returns to the stable.")
		end
		return
	end
	local stable = g.world.highlands.stable
	if not s.data.Arrived or g.participants[player] or not g:near(player, stable) then
		return
	end
	if action == "Menu" then
		g:send(player, "Fit a trail saddle to claim a Grimhorn ram.", false, "Stable")
	elseif action == "Fit" then
		local fitted = Profile.fitSaddle(s.data)
		g:send(
			player,
			if fitted
				then "Your trail ram is registered at the stable."
				else "A new trail saddle is required.",
			false,
			"Stable"
		)
	elseif action == "Feed" and s.data.Wildlands.TrailRam and not Mount.get(g, player) then
		if Mount.reserve(s, now) >= maxStamina then
			g:send(player, "Your trail ram is fully rested.", false, "Stable")
		elseif Profile.remove(s.data, "HighlandOats", 1) then
			s.mountReserve, s.mountReserveAt = maxStamina, now
			g:send(player, "The oats restore all mount stamina.", false, "Stable")
		else
			g:send(player, "Bring one highland oat to feed your ram.", false, "Stable")
		end
	elseif action == "Ride" and s.data.Wildlands.TrailRam and not Mount.get(g, player) then
		local character = player.Character
		g.mounts = g.mounts or {}
		local raise = 1.45
		local model =
			Wildlife.ram(character, root, if humanoid.RigType == Enum.HumanoidRigType.R6 then 2.12 else 1.95)
		g.mounts[player] = {
			model = model,
			character = character,
			humanoid = humanoid,
			stamina = Mount.reserve(s, now),
			hipHeight = humanoid.HipHeight,
			jumpHeight = humanoid.JumpHeight,
			jumpPower = humanoid.JumpPower,
			walkSpeed = Catalog.Races[s.data.Race].Speed,
		}
		s.fishing = nil
		humanoid.HipHeight += raise
		humanoid.JumpHeight, humanoid.JumpPower = 0, 0
		CollectionService:AddTag(character, "RiftMounted")
		g:send(player, "Mounted. Ride with movement controls. Press X or tap Dismount to return your ram.")
	end
end

function Mount.step(g, dt)
	for player, mount in g.mounts or {} do
		local root = g:body(player)
		if not root or player.Character ~= mount.character or not inValley(root) then
			Mount.dismount(g, player)
		else
			local planarSpeed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			local moving = planarSpeed > 3
			mount.stamina = math.clamp(mount.stamina + dt * (if moving then -9 else 12), 0, maxStamina)
			mount.humanoid.WalkSpeed = mount.walkSpeed + (if mount.stamina > 0 then 7 else 0)
		end
	end
end

function Mount.bind(g)
	World.prompt(g.world.highlands.stable, "Open trail stable", function(player)
		g:handle(player, "Stable", "Menu")
	end)
end
return Mount
