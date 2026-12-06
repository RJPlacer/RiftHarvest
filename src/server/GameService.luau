local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.Catalog)
local Profile = require(Shared.Profile)
local Rules = require(Shared.Rules)
local World = require(script.Parent.World)
local Appearance = require(script.Parent.Appearance)
local MonsterService = require(script.Parent.MonsterService)
local DodgeService = require(script.Parent.DodgeService)
local GameService = {}
GameService.__index = GameService
function GameService.new(world, data, net)
	local self = setmetatable({
		world = world,
		data = data,
		net = net,
		times = {},
		dodge = DodgeService.new(),
		participants = {},
		riftUntil = 0,
		cooldown = 0,
		boss = nil,
	}, GameService)
	self.monsters = MonsterService.new(world, function(m, killer)
		self:onMonsterDeath(m, killer)
	end, function(kind, origin)
		self.net.Effect:FireAllClients(kind, origin)
	end)
	for _, g in world.guards do
		self.monsters:spawn(g.position, false)
	end
	return self
end
function GameService:body(player)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if root and h and h.Health > 0 then
		return root, h
	end
	return nil, nil
end
function GameService:near(player, part)
	local root = self:body(player)
	return root ~= nil
		and Rules.inRange((root.Position - part.Position).Magnitude, Catalog.InteractionRange)
		and World.visible(player.Character, part, part.Position)
end
function GameService:send(player, message, choose)
	local session = self.data.sessions[player]
	if not session or not player.Parent then
		return
	end
	local p = session.data
	local stamina = self.dodge:state(player, p.Race, os.clock())
	self.net.Snapshot:FireClient(player, {
		Race = p.Race,
		Stamina = stamina.Value,
		MaxStamina = stamina.Maximum,
		DodgeReady = math.max(0, stamina.Ready - os.clock()),
		Role = p.Role,
		XP = p.XP,
		Inventory = p.Inventory,
		Count = Profile.count(p),
		RiftWins = p.RiftWins,
		InRift = self.participants[player] == true,
		RiftSeconds = math.max(0, math.ceil(self.riftUntil - os.clock())),
		BossHealth = if self.boss and not self.boss.dead then self.boss.hp else 0,
		SaveMode = if self.data.cloud then "Cloud test profile" else "Session only - resets on exit",
		Message = message or "",
		Choose = choose == true,
	})
end
function GameService:teleport(player, position)
	self.dodge:cancel(player)
	if player.Character then
		player.Character:PivotTo(CFrame.new(position))
	end
end
function GameService:character(player, character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local h = character:WaitForChild("Humanoid", 10)
	if not root or not h then
		return
	end
	self.participants[player] = nil
	self.dodge:reset(player)
	player:SetAttribute("InRift", false)
	player:SetAttribute("WardUntil", 0)
	local session = self.data.sessions[player]
	if not session then
		return
	end
	local race = session.data.Race
	player:SetAttribute("Awakened", race ~= "")
	if Catalog.Races[race] then
		Appearance.apply(character, race, Catalog.Races[race])
		self:teleport(player, self.world.homes[race])
	else
		self:teleport(player, Vector3.new(0, 5, 19))
	end
	h.Died:Connect(function()
		self.dodge:reset(player)
		self.participants[player] = nil
		player:SetAttribute("InRift", false)
		self:send(player, "You fall. Your carried mana stones remain; the rift offering is lost.")
	end)
	self:send(player, "Awaken at the altar. Discover the source of the fracture.")
end
function GameService:finishRift(victory)
	if not self.boss then
		return
	end
	local boss = self.boss
	self.boss = nil
	local party = self.participants
	self.participants = {}
	self.cooldown = os.clock() + 20
	self.riftUntil = 0
	self.monsters:remove(boss)
	for player in party do
		local root = self:body(player)
		local s = self.data.sessions[player]
		player:SetAttribute("InRift", false)
		if root and s and not s.closing then
			if victory and (root.Position - self.world.arena).Magnitude < 60 then
				-- Entry consumes three common stones, reserving space for the rare reward.
				Profile.add(s.data, "Void_Rare", 1)
				s.data.XP += 100
				s.data.RiftWins += 1
			end
			self:teleport(player, Vector3.new(0, 5, 23))
			self:send(
				player,
				if victory
					then "Fracture sealed. A rare Void stone answers your victory."
					else "The fracture collapses. Return when prepared."
			)
		end
	end
end
function GameService:onMonsterDeath(m, killer)
	if m.boss then
		self:finishRift(true)
		return
	end
	local s = self.data.sessions[killer]
	if s and not s.closing then
		s.data.XP += 20
		self:send(killer, "Wretch defeated. Harvest its exposed mana stones before it reforms.")
	end
end
function GameService:handle(player, action, arg)
	local s = self.data.sessions[player]
	if not s or s.closing or not Rules.validAction(action, arg) then
		return
	end
	local times = self.times[player]
	if not times then
		times = {}
		self.times[player] = times
	end
	local now = os.clock()
	if not Rules.allow(times, if action == "Dodge" then "DodgeRequest" else "Request", now, 0.12) then
		return
	end
	if action == "Sync" then
		self:send(player)
		return
	end
	local root, h = self:body(player)
	if not root then
		return
	end
	local p = s.data
	if action == "ChooseRace" then
		if not self:near(player, self.world.altar) then
			self:send(player, "Approach the Altar of Awakening.")
			return
		end
		if not Profile.choose(p, arg) then
			return
		end
		player:SetAttribute("Awakened", true)
		Appearance.apply(player.Character, arg, Catalog.Races[arg])
		self:teleport(player, self.world.homes[arg])
		self:send(player, "Your ancestry awakens. Follow the path into the infested region.")
		return
	end
	if p.Race == "" then
		self:send(player, "Choose your ancestry at the altar.")
		return
	end
	if action == "Dodge" then
		local accepted, message = self.dodge:start(player, p.Race, arg, now)
		if accepted then
			self.net.Effect:FireAllClients("Dodge", root.CFrame, player.Character)
		else
			self:send(player, message)
		end
		self:send(player)
		return
	end
	if self.dodge.active[player] then
		return
	end
	if action == "Attack" then
		if not Rules.allow(times, "Attack", now, Catalog.AttackCooldown) then
			return
		end
		self.net.Effect:FireAllClients("Strike", root.CFrame, player.Character)
		local m = self.monsters:nearest(root.Position, Catalog.AttackRange)
		if
			m
			and (not m.boss or self.participants[player])
			and World.visible(player.Character, m.model, m.part.Position)
		then
			self.net.Effect:FireAllClients("Impact", m.part.CFrame)
			self.monsters:damage(m, Catalog.Races[p.Race].Power, player)
			if not m.dead then
				self:send(player, m.model.Name .. " | " .. m.hp .. " HP")
			end
		else
			self:send(player, "No enemy within striking distance.")
		end
	elseif action == "Ability" then
		if not Rules.allow(times, "Ability", now, Catalog.AbilityCooldown) then
			self:send(player, "Ancestral ability is recovering (12 seconds).")
			return
		end
		if p.Race == "Elf" then
			h.Health = math.min(h.MaxHealth, h.Health + 35)
		else
			player:SetAttribute("WardUntil", now + 5)
		end
		self.net.Effect:FireAllClients(
			if p.Race == "Elf" then "Heal" else "Ward",
			root.CFrame,
			player.Character
		)
		self:send(
			player,
			if p.Race == "Elf"
				then "Verdant Renewal restores 35 health."
				else "Stoneguard reduces damage for 5 seconds."
		)
	elseif action == "Gather" then
		local node = self.world.nodes[arg]
		if not node or not self:near(player, node.part) then
			return
		end
		if not Rules.allow(times, "Gather", now, 0.7) then
			return
		end
		if now < node.ready then
			self:send(player, "This mana stone is reforming.")
			return
		end
		if self.monsters:nearest(node.part.Position, 24) then
			self:send(player, "The stone is infested. Defeat the nearby Wretch first.")
			return
		end
		if not Profile.add(p, node.item, 1) then
			self:send(player, "Your pack is full (60 stones).")
			return
		end
		node.ready = now + Catalog.NodeCooldown
		node.part.Transparency = 0.75
		self:send(player, "Harvested 1 " .. node.item .. ". Three common stones open the Fractured Gate.")
	elseif action == "EnterRift" then
		if self.participants[player] or not self:near(player, self.world.portal) then
			return
		end
		if now < self.cooldown then
			self:send(player, "The gate is stabilizing. Wait 20 seconds.")
			return
		end
		if not Profile.spendEntry(p) then
			self:send(player, "Offer 3 common Nature/Earth stones to enter.")
			return
		end
		if not self.boss then
			self.boss = self.monsters:spawn(self.world.arena + Vector3.new(0, 2, -14), true)
			self.riftUntil = now + 120
		end
		self.participants[player] = true
		player:SetAttribute("InRift", true)
		self:teleport(player, self.world.arena + Vector3.new(0, 0, 20))
		self:send(player, "Fracture Sentinel: evade its red warning, then strike. You have 120 seconds.")
	elseif action == "Return" then
		local pad = if self.participants[player] then self.world.exit else self.world.returnPads[p.Race]
		if pad and self:near(player, pad) then
			self.participants[player] = nil
			player:SetAttribute("InRift", false)
			self:teleport(player, Vector3.new(0, 5, 23))
			self:send(player, "You return to Ashen Hollow.")
		end
	end
end
function GameService:bind()
	World.prompt(self.world.altar, "Awaken / select race", function(player)
		local s = self.data.sessions[player]
		local times = self.times[player]
		if not times then
			times = {}
			self.times[player] = times
		end
		if not Rules.allow(times, "Altar", os.clock(), 0.5) then
			return
		end
		if s and not s.closing and self:near(player, self.world.altar) then
			self:send(
				player,
				"Choose Elf or Dwarf. Ancestry is permanent for this profile.",
				s.data.Race == ""
			)
		end
	end)
	for id, node in self.world.nodes do
		World.prompt(node.part, "Harvest mana stone", function(p)
			self:handle(p, "Gather", id)
		end)
	end
	for _, pad in self.world.returnPads do
		World.prompt(pad, "Return to village", function(p)
			self:handle(p, "Return")
		end)
	end
	World.prompt(self.world.portal, "Enter rift (3 stones)", function(p)
		self:handle(p, "EnterRift")
	end)
	World.prompt(self.world.exit, "Retreat to village", function(p)
		self:handle(p, "Return")
	end)
	self.net.Request.OnServerEvent:Connect(function(p, action, arg)
		self:handle(p, action, arg)
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(0.1)
			local now = os.clock()
			self.monsters:step(math.min(dt, 0.25), now)
			for _, node in self.world.nodes do
				if node.ready > 0 and now >= node.ready then
					node.ready = 0
					node.part.Transparency = 0
				end
			end
			if self.boss and (now >= self.riftUntil or next(self.participants) == nil) then
				self:finishRift(false)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			for player in self.data.sessions do
				self:send(player)
			end
		end
	end)
end
function GameService:remove(player)
	self.dodge:reset(player)
	self.participants[player] = nil
	self.times[player] = nil
end
return GameService
