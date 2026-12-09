local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.Catalog)
local Profile = require(Shared.Profile)
local Rules = require(Shared.Rules)
local World = require(script.Parent.World)
local Appearance = require(script.Parent.Appearance)
local Weapons = require(script.Parent.Weapons)
local MonsterService = require(script.Parent.MonsterService)
local DodgeService = require(script.Parent.DodgeService)
local Journey = require(script.Parent.JourneyService)
local Wildlands = require(script.Parent.WildlandsService)
local Hunting = require(script.Parent.HuntingService)
local Mount = require(script.Parent.MountService)
local Region = require(script.Parent.RegionService)
local Weather = require(script.Parent.WeatherService)
local Cleric = require(script.Parent.ClericService)
local Assassin = require(script.Parent.AssassinService)
local GameService = {}
GameService.__index = GameService
function GameService.new(world, data, net)
	local self = setmetatable({
		world = world,
		data = data,
		net = net,
		times = {},
		random = Random.new(),
		dodge = DodgeService.new(),
		participants = {},
		drops = {},
		riftUntil = 0,
		cooldown = 0,
		boss = nil,
		weatherStarted = os.clock(),
	}, GameService)
	self.monsters = MonsterService.new(world, function(m, killer)
		self:onMonsterDeath(m, killer)
	end, function(kind, origin)
		self.net.Effect:FireAllClients(kind, origin)
	end, function(player, amount, magical, now)
		local session = self.data.sessions[player]
		if not session or session.closing then
			return 0
		end
		local stats = Journey.stats(session.data)
		local v = Journey.vitals(session, now)
		local defense = if magical then stats.Resistance else stats.Defense
		local multiplier, parried = Rules.guardMultiplier(
			v.BlockUntil,
			v.ParryUntil,
			now,
			magical,
			Profile.shield(session.data) ~= nil
		)
		if parried then
			v.ParryUntil = nil
			local root = self:body(player)
			if root then
				self.net.Effect:FireAllClients("Parry", root.CFrame, player.Character)
			end
		end
		return math.max(1, amount - (defense or 0)) * multiplier
	end)
	for _, g in world.guards do
		self.monsters:spawn(g.position, false, g.kind, false, g.hunt, g.citadel)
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
	if not part then
		return false
	end
	local root = self:body(player)
	return root ~= nil
		and Rules.inRange((root.Position - part.Position).Magnitude, Catalog.InteractionRange)
		and World.visible(player.Character, part, part.Position)
end
function GameService:removeDrop(player, part)
	local drops = self.drops[player]
	if not drops or not drops[part] then
		return
	end
	drops[part] = nil
	part:Destroy()
	if next(drops) == nil then
		self.drops[player] = nil
	end
end
function GameService:claimDrop(player, part)
	local s = self.data.sessions[player]
	local drops = self.drops[player]
	local id = drops and drops[part]
	if not s or s.closing or not id or self.participants[player] or not self:near(player, part) then
		return
	end
	if Profile.add(s.data, id, 1) then
		self:removeDrop(player, part)
		self:send(player, "Recovered " .. Profile.Items[id].Name .. ".")
	else
		self:send(player, "Make room in your pack before picking this up.")
	end
end
function GameService:drop(player, profile, id, root)
	local item = Profile.Items[id]
	if not item or item.Bound or self.participants[player] then
		return
	end
	local drops = self.drops[player] or {}
	local count = 0
	for _ in drops do
		count += 1
	end
	if count >= 3 then
		self:send(player, "Recover an earlier drop before leaving another.")
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	params.RespectCanCollide = true
	local ground = workspace:Raycast(root.Position, Vector3.new(0, -9, 0), params)
	if not ground or ground.Normal.Y < 0.55 then
		self:send(player, "Stand on level ground to drop an item.")
		return
	end
	local equippedWeapon = profile.Equipment.Weapon == id or profile.Equipment.Offhand == id
	local equippedArmor = profile.Equipment.Armor == id
	if equippedArmor then
		Journey.vitals(self.data.sessions[player], os.clock())
	end
	if not Profile.remove(profile, id, 1) then
		return
	end
	local part = World.part(
		self.world.root,
		"Dropped " .. item.Name,
		Vector3.new(1.1, 0.7, 1.1),
		ground.Position + Vector3.new(0, 0.35, 0),
		Color3.fromRGB(164, 126, 84),
		Enum.Material.Fabric
	)
	part.CanCollide = false
	part.CanQuery = false
	self.drops[player] = drops
	drops[part] = id
	World.prompt(part, "Pick up " .. item.Name, function(picker)
		self:claimDrop(picker, part)
	end)
	task.delay(90, function()
		self:removeDrop(player, part)
	end)
	if equippedWeapon then
		local _, humanoid = self:body(player)
		if humanoid then
			self:applyAppearance(player, humanoid)
		end
	elseif equippedArmor then
		self:applyArmor(player)
	end
	self:send(player, "Dropped " .. item.Name .. ". You can recover it for 90 seconds.")
end
function GameService:send(player, message, choose, panel)
	local session = self.data.sessions[player]
	if not session or not player.Parent then
		return
	end
	local p = session.data
	if not session.closing and Profile.ensureGathererKit(p) and (not message or message == "") then
		message = (message and message ~= "" and message .. " " or "")
			.. "Starter Gatherer Kit issued. Equip it from Backpack > Tools to gather."
	end
	local stamina = self.dodge:state(player, p.Race, os.clock())
	local unixTime = os.time()
	local cropStage, cropSeconds = Profile.cropStatus(p, unixTime)
	local pet = self.companions and self.companions[player]
	local mount = Mount.get(self, player)
	local root = self:body(player)
	local sky, skySeconds = "Clear", 0
	if root and not self.participants[player] then
		sky, skySeconds = Weather.at(self, root.Position, os.clock())
	end
	self.net.Snapshot:FireClient(player, {
		Race = p.Race,
		Panel = panel,
		Arrived = p.Arrived,
		Appearance = p.Appearance,
		Equipment = p.Equipment,
		Stats = Journey.stats(p),
		ForgeXP = p.ForgeXP,
		RoleXP = p.RoleXP,
		Quiet = p.Quiet,
		Hunger = Journey.vitals(session, os.clock()).Hunger,
		Mana = Journey.vitals(session, os.clock()).Mana,
		Stamina = stamina.Value,
		MaxStamina = stamina.Maximum,
		DodgeReady = math.max(0, stamina.Ready - os.clock()),
		Role = p.Role,
		VeilStrikeSeconds = math.max(0, math.ceil((session.veilStrikeUntil or 0) - os.clock())),
		XP = p.XP,
		Currency = p.Currency,
		Inventory = p.Inventory,
		ClanQuestProgress = table.clone(p.ClanQuestProgress),
		Count = Profile.count(p),
		RiftWins = p.RiftWins,
		FarmerXP = p.Wildlands.FarmerXP,
		CookXP = p.Wildlands.CookXP,
		MiningXP = p.Wildlands.MiningXP,
		WoodcuttingXP = p.Wildlands.WoodcuttingXP,
		BotanyXP = p.Wildlands.BotanyXP,
		FishingXP = p.Wildlands.FishingXP,
		Region = if root then Region.keyAt(self, root.Position) else "",
		Weather = sky,
		WeatherSeconds = skySeconds,
		WeatherCovered = session.weatherCovered == true,
		Drenched = (session.wetness or 0) >= Weather.DrenchedAt,
		WarmSeconds = math.max(0, math.ceil((session.mealWarmUntil or 0) - os.clock())),
		NoctharQuest = p.Wildlands.NoctharQuest,
		MarshQuest = p.Wildlands.MarshQuest,
		HerbalXP = p.Wildlands.HerbalXP,
		AbyssKnown = p.Wildlands.AbyssKnown,
		HunterXP = p.Wildlands.HunterXP,
		TrailRam = p.Wildlands.TrailRam,
		Mounted = mount ~= nil,
		MountStamina = if mount then mount.stamina else Mount.reserve(session, os.clock()),
		GoatTrust = p.Wildlands.GoatTrust,
		GoatState = if not pet then "At post" elseif pet.following then "Following" else "Staying",
		FishingState = Wildlands.fishingState(session, os.clock()),
		StormFishing = if session.fishing then session.fishing.InStorm else sky == "Storm",
		CampHere = self.camps ~= nil
			and self.camps[player] ~= nil
			and self.camps[player].site == session.campSite,
		Ridge = p.Wildlands.Ridge,
		GrowthKnown = p.Wildlands.GrowthKnown,
		CropStage = cropStage,
		CropSeconds = cropSeconds,
		CropEnriched = p.Wildlands.Enriched,
		InRift = self.participants[player] == true,
		RiftSeconds = math.max(0, math.ceil(self.riftUntil - os.clock())),
		BossHealth = if self.boss and not self.boss.dead then self.boss.hp else 0,
		SaveMode = if self.data.cloud then "Cloud test profile" else "Session only - resets on exit",
		Message = message or "",
		Choose = choose == true,
	})
end
function GameService:teleport(player, position, facing)
	Mount.dismount(self, player)
	self.dodge:cancel(player)
	local session = self.data.sessions[player]
	if session then
		session.fishing = nil
		session.attackEpoch = (session.attackEpoch or 0) + 1
		session.swordStep, session.swordLast = nil, nil
		if session.vitals then
			session.vitals.ParryUntil = nil
			session.vitals.BlockUntil = 0
		end
		session.weatherCovered = nil
		session.veilStrikeUntil = nil
	end
	if player.Character then
		Weapons.stow(player.Character)
		local pose = if facing then CFrame.lookAt(position, position + facing) else CFrame.new(position)
		player.Character:PivotTo(pose)
		if facing and self.net.ArrivalView then
			self.net.ArrivalView:FireClient(player, position, facing)
		end
	end
end
function GameService:returnToHollow(player)
	self:teleport(player, self.world.hollowReturn or Vector3.new(0, 5, 23), self.world.hollowReturnFacing)
end
function GameService:arriveHome(player, race)
	local facing = self.world.homeFacing
	self:teleport(player, self.world.homes[race], facing and facing[race])
end
function GameService:rest(player, panel)
	local s = self.data.sessions[player]
	local _, h = self:body(player)
	if not s or s.closing or not s.data.Arrived or not h then
		return
	end
	local times = self.times[player] or {}
	self.times[player] = times
	local now = os.clock()
	if not Rules.allow(times, "Rest", now, 20) then
		self:send(player, "Rest again in a moment.", false, panel)
		return
	end
	h.Health = math.min(h.MaxHealth, h.Health + 25)
	Journey.vitals(s, now).Mana = Catalog.Races[s.data.Race].Mana
	local stamina = self.dodge:state(player, s.data.Race, now)
	stamina.Value = stamina.Maximum
	self:send(player, "Restored stamina, mana and some health.", false, panel)
end
function GameService:drawWeapon(player, nocked)
	Weapons.draw(player.Character, nocked)
end
function GameService:applyArmor(player)
	local p = self.data.sessions[player].data
	Appearance.armor(player.Character, Profile.armor(p))
end
function GameService:applyAppearance(player, humanoid)
	local p = self.data.sessions[player].data
	local health = humanoid.Health
	Appearance.apply(
		player.Character,
		p.Race,
		Catalog.Races[p.Race],
		p.Appearance,
		p.Role,
		Profile.Items[p.Equipment.Weapon or ""],
		Profile.shield(p)
	)
	humanoid.Health = math.min(health, humanoid.MaxHealth)
	self:applyArmor(player)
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
	player:SetAttribute("RageUntil", 0)
	local session = self.data.sessions[player]
	if not session then
		return
	end
	local race = session.data.Race
	player:SetAttribute("Awakened", race ~= "")
	session.vitals = nil
	session.attackEpoch = (session.attackEpoch or 0) + 1
	session.swordStep, session.swordLast = nil, nil
	session.miasmaWardUntil = nil
	session.wetness = nil
	session.mealWarmUntil = nil
	if Catalog.Races[race] then
		Appearance.apply(
			character,
			race,
			Catalog.Races[race],
			session.data.Appearance,
			session.data.Role,
			Profile.Items[session.data.Equipment.Weapon or ""],
			Profile.shield(session.data)
		)
		self:applyArmor(player)
	end
	if session.data.Arrived and Catalog.Races[race] then
		self:arriveHome(player, race)
	else
		self:teleport(
			player,
			self.world.awakeningSpawn or Vector3.new(0, 5, 19),
			if self.world.awakeningSpawn then Vector3.new(0, 0, -1) else nil
		)
	end
	h.Died:Connect(function()
		Mount.dismount(self, player)
		Weapons.stow(character)
		session.veilStrikeUntil = nil
		session.mealWarmUntil = nil
		local wasInRift = self.participants[player] ~= nil
		self.dodge:reset(player)
		self.participants[player] = nil
		player:SetAttribute("InRift", false)
		self:send(
			player,
			if wasInRift
				then "You fall. Your pack remains, but the rift offering is spent."
				else "You fall. Your pack and character choices remain."
		)
	end)
	self:send(
		player,
		if race == ""
			then "Awaken at the altar. Discover the source of the fracture."
			elseif not session.data.Arrived then "Cross the Ancestral Gate to reach your homeland."
			elseif session.data.Role == "" then "Speak to your homeland's mentor to choose a combat role."
			else "Explore your homeland. The Ancestral Gate remains open when you return to Ashen Hollow."
	)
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
	if self.riftling then
		self.monsters:remove(self.riftling)
		self.riftling = nil
	end
	for player in party do
		local root = self:body(player)
		local s = self.data.sessions[player]
		player:SetAttribute("InRift", false)
		if root and s and not s.closing then
			if victory and (root.Position - self.world.arena).Magnitude < 60 then
				-- Entry consumes three common stones, reserving space for the rare reward.
				Profile.add(s.data, "Void_Rare", 1)
				Profile.add(s.data, "RiftCore", 1)
				s.data.Quest = math.max(s.data.Quest, 4)
				s.data.RoleXP += 100
				s.data.Currency += 12
				s.data.XP += 100
				s.data.RiftWins += 1
			end
			self:returnToHollow(player)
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
	if m.hunt then
		Hunting.leaveRemains(self, m, killer)
		return
	end
	if m.boss then
		self:finishRift(true)
		return
	end
	local s = self.data.sessions[killer]
	if s and not s.closing then
		s.data.XP += 20
		s.data.RoleXP += 20
		s.data.Currency += 2
		if not m.rift or Profile.count(s.data) < Catalog.Capacity - 2 then
			Profile.add(s.data, "RiftHide", 1)
		end
		if m.citadel then
			self:send(killer, "Citadel enemy defeated. You earned experience and coin.")
		else
			self:send(killer, "Wretch defeated. Harvest its exposed mana stones before it reforms.")
		end
	end
end
function GameService:releaseAttack(player, s, root, role, strikePose)
	local p = s.data
	local now = os.clock()
	local v = Journey.vitals(s, now)
	if v.Mana < role.Mana then
		return
	end
	local m = self.monsters:nearest(root.Position, role.Range, function(candidate)
		return (if self.participants[player] then candidate.rift == true else not candidate.rift)
			and World.visible(player.Character, candidate.model, candidate.part.Position)
	end)
	self.net.Effect:FireAllClients(
		strikePose or role.Effect,
		root.CFrame,
		player.Character,
		m and m.part.Position
	)
	if
		m
		and (not m.boss or self.participants[player])
		and World.visible(player.Character, m.model, m.part.Position)
	then
		local impactDelay = if p.Role == "Warrior" or p.Role == "Assassin" then 0 else 0.14
		self.net.Effect:FireAllClients("Impact", m.part.CFrame, nil, impactDelay)
		v.Mana -= role.Mana
		local stats = Journey.stats(p)
		local base = if role.Magic then stats.Magic else stats.Physical
		local rage = if not role.Magic and (player:GetAttribute("RageUntil") or 0) > now then 1.25 else 1
		local daylight = Region.attackPower(player, root, p.Race)
		local veil = stats.VeilStrikeBonus ~= nil and not m.hunt and (s.veilStrikeUntil or 0) > now
		local bonus = if veil then 1 + stats.VeilStrikeBonus / 100 else 1
		if veil then
			s.veilStrikeUntil = nil
			self.net.Effect:FireAllClients("VeilStrike", m.part.CFrame)
		end
		local damage = math.max(
			1,
			math.floor(base * role.Power * rage * daylight * bonus * (if v.Hunger <= 0 then 0.8 else 1) + 0.5)
		)
		local critical = self.random:NextInteger(1, 100) <= stats.Critical
		if critical then
			damage = math.floor(damage * 1.5)
		end
		if not m.hunt and (v.DrainUntil or 0) > now and (v.DrainLeft or 0) > 0 then
			local _, h = self:body(player)
			if h then
				local healed =
					math.min(v.DrainLeft, math.floor(math.min(m.hp, damage) * 0.3), h.MaxHealth - h.Health)
				if healed > 0 then
					v.DrainLeft -= healed
					h.Health += healed
					self.net.Effect:FireAllClients("Heal", root.CFrame, player.Character)
				end
			end
		end
		self.monsters:damage(m, damage, player)
		if not m.dead then
			self:send(
				player,
				(if veil then "Veil " else "")
					.. (if critical then "Critical " else "Hit ")
					.. damage
					.. " | "
					.. m.model.Name
					.. " "
					.. m.hp
					.. " HP"
			)
		end
	else
		self:send(player, "No enemy within striking distance.")
	end
end
function GameService:clanCommissionAnchor(id)
	local w = self.world
	local h = w.highlands
	if not h then
		return nil
	end
	if id == "ClanHrothgar" then
		return w.mentors and w.mentors.Barbarian
	end
	if id == "ClanBrenna" then
		return w.forges and w.forges.Barbarian
	end
	if id == "ClanEirik" then
		return h.refinery
	end
	if id == "ClanSigrid" then
		return h.hearth
	end
	if id == "ClanAstrid" then
		return h.seed
	end
	if id == "ClanTorvald" then
		return h.stable
	end
	if id == "ClanRuna" then
		return h.trough
	end
	return nil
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
			self:send(player, "Approach the Altar of Origins.")
			return
		end
		if not Profile.choose(p, arg) then
			return
		end
		player:SetAttribute("Awakened", true)
		Appearance.apply(player.Character, arg, Catalog.Races[arg], p.Appearance, p.Role)
		s.vitals = nil
		p.Quest = math.max(p.Quest, 1)
		self:send(
			player,
			"Choose a circlet, then follow the road south to the Ancestral Gate in the east meadow.",
			false,
			"Appearance"
		)
		return
	end
	if p.Race == "" then
		self:send(player, "Choose your ancestry at the altar.")
		return
	end
	if action == "Stable" then
		Mount.action(self, player, s, root, h, arg, now)
		if arg == "Ride" and Mount.get(self, player) then
			s.veilStrikeUntil = nil
			Weapons.stow(player.Character)
		end
		return
	end
	if Mount.get(self, player) then
		self:send(player, "Dismount to use this action.")
		return
	end
	if action == "HarvestRemains" then
		Hunting.claim(self, player, s, arg)
		return
	end
	if action == "Region" then
		Region.action(self, player, s, arg)
		return
	end
	if p.Role == "" and (action == "Attack" or action == "EnterRift") then
		self:send(player, "Choose a starter role with your homeland mentor.")
		return
	end
	if action == "Dodge" then
		local accepted, message = self.dodge:start(player, p.Race, arg, now)
		if accepted then
			self.net.Effect:FireAllClients("Dodge", root.CFrame, player.Character, arg)
		else
			self:send(player, message)
			return
		end
		self:send(player)
		return
	end
	if self.dodge.active[player] then
		return
	end
	if action == "Sheathe" then
		if p.Role == "" or not Rules.allow(times, "Sheathe", now, 0.3) then
			return
		end
		s.attackEpoch = (s.attackEpoch or 0) + 1
		s.swordStep, s.swordLast = nil, nil
		Weapons.stow(player.Character)
		self:send(player, "Weapon sheathed. Strike to draw it again.")
	elseif action == "Attack" then
		local role = Catalog.Roles[p.Role]
		if not Rules.allow(times, "Attack", now, role.Speed) then
			return
		end
		local v = Journey.vitals(s, now)
		if v.Mana < role.Mana then
			self:send(player, "Mana is recovering.")
			return
		end
		local origin, roleId, character = root.Position, p.Role, player.Character
		local inRift = self.participants[player]
		local veilReady = s.veilReady
		local attackEpoch, equipped = s.attackEpoch, p.Equipment.Weapon
		local strikePose = role.Effect
		if roleId == "Warrior" then
			s.swordStep = Rules.nextSwordStep(s.swordStep, s.swordLast, now)
			s.swordLast = now
			local weapon = Profile.Items[equipped or ""]
			local axe = weapon and (weapon.WeaponStyle == "Battleaxe" or weapon.WeaponStyle == "Hatchet")
			strikePose = if axe
				then ({ "Strike", "Overhead", "Strike" })[s.swordStep]
				else ({ "Strike", "Overhead", "Thrust" })[s.swordStep]
		end
		self:drawWeapon(player, p.Role == "Archer")
		self.net.Effect:FireAllClients("Prepare", root.CFrame, character, strikePose)
		task.delay(role.Release, function()
			Weapons.nock(character, false)
			local current = self:body(player)
			if
				not current
				or player.Character ~= character
				or self.data.sessions[player] ~= s
				or s.closing
				or s.data.Role ~= roleId
				or s.veilReady ~= veilReady
				or s.attackEpoch ~= attackEpoch
				or s.data.Equipment.Weapon ~= equipped
				or self.dodge.active[player]
				or Mount.get(self, player)
				or self.participants[player] ~= inRift
				or (current.Position - origin).Magnitude > 12
			then
				return
			end
			self:releaseAttack(player, s, current, role, strikePose)
		end)
	elseif action == "VeilStep" then
		Assassin.step(self, player, s, root, now)
	elseif action == "Grace" then
		Cleric.cast(self, player, s, root, h, now)
	elseif action == "Ability" then
		if p.Race == "Ghoul" and (p.Inventory.Essence or 0) < 1 then
			self:send(player, "Undying Hunger needs one Refined Essence.")
			return
		end
		if not Rules.allow(times, "Ability", now, Catalog.AbilityCooldown) then
			self:send(player, "Ancestral ability is recovering (12 seconds).")
			return
		end
		local effect, description
		if p.Race == "Elf" then
			h.Health = math.min(h.MaxHealth, h.Health + 35)
			effect, description = "Heal", "Nature's Embrace restores 35 health."
		elseif p.Race == "Dwarf" then
			player:SetAttribute("WardUntil", now + 5)
			effect, description = "Ward", "Stoneheart reduces damage for 5 seconds."
		elseif p.Race == "Vampire" then
			local v = Journey.vitals(s, now)
			v.DrainUntil, v.DrainLeft = now + 7, 24
			effect, description =
				"Rage", "Crimson Drain restores health when you hit monsters for 7 seconds, up to 24 health."
		elseif p.Race == "Ghoul" then
			Profile.remove(p, "Essence", 1)
			local v = Journey.vitals(s, now)
			v.Hunger = math.min(Catalog.HungerMax, v.Hunger + 20)
			h.Health = math.min(h.MaxHealth, h.Health + 30)
			effect, description =
				"Heal", "Undying Hunger consumes one Refined Essence to restore health and hunger."
		else
			player:SetAttribute("RageUntil", now + 6)
			effect, description = "Rage", "Primal Rage raises physical damage by 25% for 6 seconds."
		end
		self.net.Effect:FireAllClients(effect, root.CFrame, player.Character)
		self:send(player, description)
	elseif action == "Gather" then
		local node = self.world.nodes[arg]
		if
			not p.Arrived
			or not node
			or (node.rift and not self.participants[player])
			or not self:near(player, node.part)
		then
			return
		end
		if not Rules.allow(times, "Gather", now, 0.7) then
			return
		end
		local personalReady: { [string]: number }? = nil
		if node.personal then
			s.gatherReady = s.gatherReady or {}
			personalReady = s.gatherReady
		end
		local ready = if personalReady then personalReady[arg] or 0 else node.ready
		if now < ready then
			self:send(player, "This resource replenishes for you in " .. math.ceil(ready - now) .. "s.")
			return
		end
		if node.gatherKind and not World.visible(player.Character, node.part, node.part.Position) then
			self:send(player, "Move into reach of the exposed resource.")
			return
		end
		if
			not node.safe
			and self.monsters:nearest(node.part.Position, 24, function(candidate)
				return not candidate.hunt
			end)
		then
			self:send(player, "The stone is guarded. Defeat the nearby monster first.")
			return
		end
		-- Real landscape nodes require a compatible owned, equipped gathering tool.
		local amount, requirement
		if node.gatherKind then
			amount, requirement = Profile.gatherYield(p, node.gatherKind, node.item)
		else
			amount = if node.item == "Iron" and p.Equipment.Tool == "MiningPick" then 2 else 1
		end
		if amount <= 0 then
			self:send(
				player,
				requirement
					or "Equip your Starter Gatherer Kit or a compatible specialist tool in Backpack > Tools."
			)
			return
		end
		if self.participants[player] and Profile.count(p) + amount > Catalog.Capacity - 2 then
			self:send(player, "Leave two pack slots free for guardian rewards.")
			return
		end
		if not Profile.add(p, node.item, amount) then
			self:send(player, "Your pack is full (60 items).")
			return
		end
		local profession = if node.gatherKind then Profile.awardGatherXP(p, node.gatherKind) else nil
		if personalReady then
			personalReady[arg] = now + (node.cooldown or Catalog.NodeCooldown)
		else
			node.ready = now + Catalog.NodeCooldown
			node.part.Transparency = 0.75
		end
		if node.gatherKind then
			-- Cancel any earlier attack windup before showing the tool.
			s.attackEpoch = (s.attackEpoch or 0) + 1
			s.swordStep, s.swordLast = nil, nil
			Weapons.stow(player.Character)
			self.net.Effect:FireAllClients(
				"Gather" .. node.gatherKind,
				root.CFrame,
				player.Character,
				node.part.Position
			)
		end
		self:send(
			player,
			"Harvested "
				.. amount
				.. " "
				.. Profile.Items[node.item].Name
				.. "."
				.. (if profession then " " .. profession .. " XP +" .. Profile.GatherXP .. "." else "")
		)
	elseif action == "EnterRift" then
		if self.participants[player] or not self:near(player, self.world.portal) then
			return
		end
		if now < self.cooldown then
			self:send(player, "The gate is stabilizing. Wait 20 seconds.")
			return
		end
		if self.boss and self.riftUntil - now < Catalog.RiftMinimumEntryTime then
			self:send(player, "The fracture is closing. Wait for the next opening. No stones spent.")
			return
		end
		if not Profile.spendEntry(p) then
			self:send(player, "Offer 3 common Nature/Earth stones to enter.")
			return
		end
		if not self.boss then
			self.boss =
				self.monsters:spawn(self.world.arena + Vector3.new(0, 2, -14), true, "Fracture Sentinel")
			self.riftling =
				self.monsters:spawn(self.world.arena + Vector3.new(-12, 0, 6), false, "Riftling", true)
			self.riftUntil = now + Catalog.RiftDuration
		end
		self.participants[player] = true
		player:SetAttribute("InRift", true)
		self:teleport(player, self.world.arena + Vector3.new(0, 0, 20))
		self:send(
			player,
			"Evade the Guardian's warning. " .. math.ceil(self.riftUntil - now) .. " seconds remain."
		)
	elseif action == "Return" then
		local pad = if self.participants[player] then self.world.exit else self.world.returnPads[p.Race]
		if pad and self:near(player, pad) then
			self.participants[player] = nil
			player:SetAttribute("InRift", false)
			self:returnToHollow(player)
			self:send(player, "You return to Ashen Hollow.")
		else
			self:send(player, "Approach the open side of the return gate; the route must be clear.")
		end
	elseif action == "Drop" then
		self:drop(player, p, arg, root)
	elseif action == "ClanQuest" then
		local command, id = string.match(arg, "^(%a+):(%a+)$")
		if
			not id
			or not Profile.ClanQuests[id]
			or (command ~= "Open" and command ~= "Accept" and command ~= "Complete")
		then
			return
		end
		if not p.Arrived or self.participants[player] then
			return
		end
		local anchor = self:clanCommissionAnchor(id)
		if not anchor or not self:near(player, anchor) then
			self:send(player, "Approach the clan commission station.")
			return
		end
		if command == "Open" then
			self:send(player, Profile.ClanQuests[id].Request, false, id)
		else
			local _, message = Profile.clanCommission(p, id, command)
			self:send(player, message, false, id)
		end
	elseif action == "ClanTrade" then
		if not p.Arrived or self.participants[player] then
			self:send(player, "Visit your homeland before trading, and leave any active rift.")
			return
		end
		local offer = Profile.MarketOffers[arg]
		local shop = if offer
			then offer.Shop
			elseif string.sub(arg, 1, 4) == "Open" then string.sub(arg, 5)
			else nil
		if not shop or not Profile.MarketShops[shop] then
			return
		end
		local anchor = self.world.clanMarkets and self.world.clanMarkets[shop]
		if not anchor or not self:near(player, anchor) then
			self:send(player, "Approach the correct Grimhorn market counter.")
			return
		end
		if offer then
			local _, message = Profile.marketTrade(p, arg)
			self:send(player, message, false, shop)
		else
			self:send(player, "Welcome to the Grimhorn market. All prices are per item.", false, shop)
		end
	elseif action == "Wildlands" then
		Wildlands.action(self, player, s, arg, now)
	else
		Journey.action(self, player, s, h, action, arg, now)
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
				"Keeper of Origins: the Fracture broke the world. Choose what you will carry forward.",
				s.data.Race == "",
				if s.data.Race ~= "" and not s.data.Arrived then "Appearance" else nil
			)
		end
	end)
	World.prompt(self.world.originGate, "Cross to your homeland", function(p)
		self:handle(p, "Homeland")
	end)
	if self.world.merchant then
		World.prompt(self.world.merchant, "Speak with Mara", function(player)
			local s = self.data.sessions[player]
			if
				s
				and not s.closing
				and not self.participants[player]
				and self:near(player, self.world.merchant)
			then
				self:send(player, "Keep your voice low. Sound carries in these ruins.", false, "Merchant")
			end
		end)
	end
	for race, mentor in self.world.mentors do
		World.prompt(mentor, "Speak to mentor", function(player)
			local s = self.data.sessions[player]
			if s and s.data.Race == race and s.data.Arrived and self:near(player, mentor) then
				self:send(
					player,
					"Choose a combat role. Blacksmith mastery grows at any forge.",
					false,
					"Role"
				)
			end
		end)
	end
	local function forge(part)
		World.prompt(part, "Open forge", function(player)
			if self:near(player, part) then
				self:send(player, "The forge is ready.", false, "Craft")
			end
		end)
	end
	forge(self.world.villageForge)
	for _, part in self.world.forges do
		forge(part)
	end
	for _, clue in self.world.clues do
		World.prompt(clue.part, "Read the inscription", function(player)
			if self:near(player, clue.part) then
				self:send(player, clue.text)
			end
		end)
	end
	for _, rest in self.world.rests do
		World.prompt(rest, "Rest by the fire", function(player)
			if self:near(player, rest) then
				self:rest(player)
			end
		end)
	end
	for id, node in self.world.nodes do
		local verb = if node.gatherKind == "Wood"
			then "Chop "
			elseif node.gatherKind == "Ore" then "Mine "
			elseif node.gatherKind == "Herb" then "Cut "
			elseif node.gatherKind == "Crystal" then "Extract "
			elseif Profile.Items[node.item].Kind == "Mana Stone" then "Harvest "
			else "Gather "
		local prompt = World.prompt(node.part, verb .. Profile.Items[node.item].Name, function(p)
			self:handle(p, "Gather", id)
		end)
		if node.gatherKind then
			prompt.HoldDuration = if node.gatherKind == "Herb" then 0.7 else 1.1
			prompt.RequiresLineOfSight = true
		end
	end
	for race, pad in self.world.returnPads do
		if race == "Elf" or race == "Dwarf" then
			World.prompt(pad, "Return to village", function(p)
				self:handle(p, "Return")
			end)
		end
	end
	for shop, anchor in self.world.clanMarkets or {} do
		World.prompt(anchor, "Browse goods", function(player)
			self:handle(player, "ClanTrade", "Open" .. shop)
		end)
	end
	for _, id in Profile.ClanQuestOrder do
		local anchor = self:clanCommissionAnchor(id)
		if anchor then
			local prompt = World.prompt(anchor, "Clan commission", function(player)
				self:handle(player, "ClanQuest", "Open:" .. id)
			end)
			prompt.Name = "ClanCommission"
			prompt.ObjectText = Profile.ClanQuests[id].Speaker
			prompt.KeyboardKeyCode = Enum.KeyCode.U
			prompt.GamepadKeyCode = Enum.KeyCode.DPadUp
		end
	end
	Wildlands.bind(self)
	Mount.bind(self)
	Region.bind(self)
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
		local nextRegionTick = 0
		while true do
			local dt = task.wait(0.1)
			local now = os.clock()
			if now >= nextRegionTick then
				nextRegionTick = now + 1
				Region.step(self, now)
				Weather.step(self, now)
			end
			self.monsters:step(math.min(dt, 0.25), now)
			Mount.step(self, math.min(dt, 0.25))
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
	Mount.dismount(self, player)
	Hunting.remove(self, player)
	Wildlands.remove(self, player)
	local drops = self.drops[player]
	if drops then
		for part in drops do
			self:removeDrop(player, part)
		end
	end
	self.dodge:reset(player)
	self.participants[player] = nil
	self.times[player] = nil
end
return GameService
