local Players = game:GetService("Players")
local World = require(script.Parent.World)
local Visual = require(script.Parent.MonsterVisual)
local MonsterService = {}
MonsterService.__index = MonsterService
function MonsterService.new(world, onDeath, emit, mitigate)
	return setmetatable(
		{ world = world, monsters = {}, onDeath = onDeath, emit = emit, mitigate = mitigate },
		MonsterService
	)
end
-- [Origins18.2] Existing combat service, distinct encounter profiles.
-- Routes are local offsets from the validated 18.1 spawn positions.
-- Each waypoint remains on the same level and is checked by citadelStepAllowed.
local CITADEL_PROFILES = {
	["Fallen Royal Guard"] = {
		health = 80,
		damage = 13,
		speed = 9,
		cooldown = 2.4,
		windup = 0.9,
		respawn = 30,
		patrol = { Vector3.new(-3, 0, 0), Vector3.new(3, 0, 0), Vector3.zero },
	},
	["Throne Hall Revenant"] = {
		health = 95,
		damage = 16,
		speed = 8,
		cooldown = 2.6,
		windup = 1,
		respawn = 36,
		patrol = { Vector3.new(-5, 0, 0), Vector3.new(4, 0, 0), Vector3.zero },
	},
	["Dungeon Gaoler"] = {
		health = 110,
		damage = 18,
		speed = 6.5,
		cooldown = 3,
		windup = 1.2,
		respawn = 40,
		patrol = { Vector3.new(0, 0, -4), Vector3.new(0, 0, 4), Vector3.zero },
	},
	["Crypt Watcher"] = {
		health = 75,
		damage = 11,
		speed = 11,
		cooldown = 1.9,
		windup = 0.75,
		respawn = 28,
		patrol = { Vector3.new(0, 0, -5), Vector3.new(0, 0, 5), Vector3.zero },
	},
}

function MonsterService:spawn(position, boss, kind, rift, hunt, citadel)
	local model = Instance.new("Model")
	model.Name = kind or (if boss then "Fracture Sentinel" else "Rift-touched Wretch")
	model.Parent = self.world.root
	local part = World.part(
		model,
		model.Name,
		if boss then Vector3.new(6, 8, 5) elseif hunt then Vector3.new(1.7, 2.6, 3.1) else Vector3.new(3, 5, 3),
		position,
		Color3.fromRGB(92, 68, 112)
	)
	part.CanCollide = false
	model.PrimaryPart = part
	part.Transparency = 1
	local visual = Visual.build(model, part, boss, hunt)
	local profile = if citadel then CITADEL_PROFILES[model.Name] else nil
	local health = if profile then profile.health elseif boss then 180 elseif hunt then 52 else 65
	local m = {
		model = model,
		visual = visual,
		part = part,
		home = position,
		hp = health,
		max = health,
		hunt = hunt == true,
		citadel = citadel == true,
		citadelProfile = profile,
		patrolIndex = 1,
		patrolWait = 0,
		citadelReturning = false,
		contributors = if hunt then {} else nil,
		boss = boss,
		rift = boss or rift == true,
		ready = 0,
		pending = nil,
		dead = false,
	}
	model:SetAttribute("Health", m.hp)
	model:SetAttribute("MaxHealth", m.max)
	if m.citadel then
		model:SetAttribute("CitadelEncounter", true)
	end
	table.insert(self.monsters, m)
	return m
end
function MonsterService:nearest(position, range, eligible)
	local best, dist = nil, range
	for _, m in self.monsters do
		local d = (m.part.Position - position).Magnitude
		if not m.dead and d <= dist and (not eligible or eligible(m)) then
			best, dist = m, d
		end
	end
	return best
end

-- [Origins18.1] Flat-level citadel enemies must stay on their own floor.
local function citadelStepAllowed(world, m, at)
	if (at - m.home).Magnitude > 10.5 then
		return false
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { world.root }
	ray.RespectCanCollide = true
	local ground = m.home.Y - 3.15
	for _, offset in
		{
			Vector3.zero,
			Vector3.new(-1.6, 0, -1.6),
			Vector3.new(-1.6, 0, 1.6),
			Vector3.new(1.6, 0, -1.6),
			Vector3.new(1.6, 0, 1.6),
		}
	do
		local hit = workspace:Raycast(at + offset, Vector3.new(0, -4.5, 0), ray)
		if not hit or math.abs(hit.Position.Y - ground) > 0.15 then
			return false
		end
		if
			hit.Instance.Name ~= "Citadel flagstone terrace"
			and hit.Instance.Name ~= "Underground flagstone floor"
		then
			return false
		end
	end
	return true
end

function MonsterService:move(m, direction, distance, character)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if character then { m.model, character } else { m.model }
	params.RespectCanCollide = true
	local size = if m.citadel
		then Vector3.new(3.6, 5.8, 3.6)
		else Vector3.new(m.part.Size.X * 0.8, 2.5, m.part.Size.Z * 0.8)
	local origin = m.part.Position
	-- Prefer a direct step, then slide along either side of an obstruction.
	for _, turn in { 0, -0.82, 0.82, -1.35, 1.35 } do
		local step = CFrame.Angles(0, turn, 0):VectorToWorldSpace(direction) * distance
		local nextPosition = origin + step
		if
			(not m.citadel or citadelStepAllowed(self.world, m, nextPosition))
			and not workspace:Blockcast(CFrame.new(origin), size, step, params)
		then
			m.model:PivotTo(CFrame.lookAt(nextPosition, nextPosition + direction))
			return true
		end
	end
	return false
end
-- A chase takes priority over patrols. Return home before restarting the route.
-- A blocked waypoint is skipped after four seconds rather than forcing movement.
-- All steps reuse the existing collision sweep and supported-floor checks.
local function patrolCitadel(service, m, dt, now)
	local profile = m.citadelProfile
	if now < m.patrolWait then
		return false
	end
	local destination = if m.citadelReturning then m.home else m.home + profile.patrol[m.patrolIndex]
	local delta = (destination - m.part.Position) * Vector3.new(1, 0, 1)
	if delta.Magnitude <= 0.35 then
		if m.citadelReturning then
			m.citadelReturning = false
			m.patrolIndex = 1
		else
			m.patrolIndex = m.patrolIndex % #profile.patrol + 1
		end
		m.patrolDeadline = nil
		m.patrolWait = now + 0.7
		return false
	end
	m.patrolDeadline = m.patrolDeadline or now + 4
	if now >= m.patrolDeadline then
		if not m.citadelReturning then
			m.patrolIndex = m.patrolIndex % #profile.patrol + 1
		end
		m.patrolDeadline = nil
		m.patrolWait = now + 0.6
		return false
	end
	return service:move(m, delta.Unit, math.min(delta.Magnitude, dt * 3.5, 0.8))
end

function MonsterService:damage(m, amount, player)
	if m.dead then
		return
	end
	if m.contributors and player then
		m.contributors[player] = (m.contributors[player] or 0) + math.min(amount, m.hp)
	end
	m.hp = math.max(0, m.hp - amount)
	m.model:SetAttribute("Health", m.hp)
	Visual.health(m)
	if m.hp == 0 then
		m.dead = true
		m.pending = nil
		m.part.Transparency = 1
		Visual.dead(m, true)
		if self.emit and not m.hunt then
			self.emit("Shatter", m.part.CFrame)
		end
		m.part.CanQuery = false
		self.onDeath(m, player)
		if m.contributors then
			table.clear(m.contributors)
		end
		if not m.rift then
			task.delay(
				if m.citadelProfile then m.citadelProfile.respawn elseif m.hunt then 50 else 22,
				function()
					m.hp = m.max
					m.dead = false
					m.ready = 0
					m.patrolIndex = 1
					m.patrolWait = 0
					m.patrolDeadline = nil
					m.citadelReturning = false
					m.part.Transparency = 1
					Visual.dead(m, false)
					Visual.health(m)
					m.part.CanQuery = true
					m.part.Color = Color3.fromRGB(92, 68, 112)
					m.model:PivotTo(CFrame.new(m.home))
					m.model:SetAttribute("Health", m.hp)
				end
			)
		end
	end
end
function MonsterService:remove(m)
	m.dead = true
	m.model:Destroy()
	local i = table.find(self.monsters, m)
	if i then
		table.remove(self.monsters, i)
	end
end
function MonsterService:step(dt, now)
	for _, m in self.monsters do
		if m.dead then
			continue
		end
		local target, dist = nil, if m.citadel then 14 else 28
		for _, player in Players:GetPlayers() do
			local c = player.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			local allowed = if m.rift then player:GetAttribute("InRift") else player:GetAttribute("Awakened")
			if allowed and r and h and h.Health > 0 and (r.Position - m.home).Magnitude < 42 then
				local d = (r.Position - m.part.Position).Magnitude
				if
					d < dist
					and (
						not m.citadel
						or (
							math.abs(r.Position.Y - m.home.Y) <= 3.5
							and (r.Position - m.home).Magnitude <= 14
							and World.visible(c, m.model, m.part.Position)
						)
					)
				then
					target, dist = player, d
				end
			end
		end
		if m.hunt then
			local offset = m.home - m.part.Position
			local moving = false
			if target and offset.Magnitude < 23 then
				local at = target.Character.HumanoidRootPart.Position
				local away = (m.part.Position - at) * Vector3.new(1, 0, 1)
				if away.Magnitude > 0.1 then
					moving = self:move(m, away.Unit, dt * 11.5, target.Character)
				end
			elseif not target and offset.Magnitude > 1 then
				local flat = offset * Vector3.new(1, 0, 1)
				if flat.Magnitude > 0.1 then
					moving = self:move(m, flat.Unit, math.min(flat.Magnitude, dt * 5))
				end
			end
			Visual.pose(m, now, moving)
			continue
		end
		if m.pending and now >= m.pending.at then
			local pending = m.pending
			m.pending = nil
			m.part.Color = Color3.fromRGB(92, 68, 112)
			local c = pending.player.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			local strong = pending.strong
			local range = if strong then 12 else 7
			if
				r
				and h
				and h.Health > 0
				and (r.Position - m.part.Position).Magnitude <= range
				and (not m.rift or pending.player:GetAttribute("InRift"))
				and (not m.citadel or (pending.player:GetAttribute("Awakened") and math.abs(
					r.Position.Y - m.home.Y
				) <= 3.5 and (r.Position - m.home).Magnitude <= 16))
				and World.visible(c, m.model, m.part.Position)
			then
				local ward = (pending.player:GetAttribute("WardUntil") or 0) > now
				if (pending.player:GetAttribute("DodgeUntil") or 0) > now then
					if self.emit then
						self.emit("Evade", r.CFrame)
					end
				else
					local damage = if m.citadelProfile
						then m.citadelProfile.damage
						elseif strong then 33
						elseif m.boss then 22
						else 12
					if self.mitigate then
						damage = self.mitigate(pending.player, damage, strong, now)
					end
					h:TakeDamage(damage * (if ward then 0.3 else 1))
					if self.emit then
						self.emit("EnemyImpact", r.CFrame)
					end
				end
			end
		end
		local patrolMoving = false
		if target and m.citadelProfile then
			m.citadelReturning = true
			m.patrolDeadline = nil
			m.patrolWait = 0
		end
		if target and not m.pending then
			local r = target.Character.HumanoidRootPart
			if dist <= 6 and now >= m.ready then
				m.swings = (m.swings or 0) + 1
				local strong = m.boss and m.hp <= m.max / 2 and m.swings % 2 == 0
				m.pending = {
					player = target,
					at = now
						+ (if m.citadelProfile then m.citadelProfile.windup elseif strong then 1.15 else 0.85),
					strong = strong,
				}
				if self.emit then
					self.emit(if strong then "HeavyWindup" else "EnemyWindup", m.part.CFrame)
				end
				m.ready = now + (if m.citadelProfile then m.citadelProfile.cooldown else 2.2)
				m.part.Color = Color3.fromRGB(221, 106, 85)
			elseif dist > 5 then
				local delta =
					Vector3.new(r.Position.X - m.part.Position.X, 0, r.Position.Z - m.part.Position.Z)
				if delta.Magnitude > 0 then
					self:move(
						m,
						delta.Unit,
						if m.citadelProfile
							then math.min(delta.Magnitude, dt * m.citadelProfile.speed, 0.8)
							else math.min(delta.Magnitude, dt * (if m.boss then 8 else 10)),
						target.Character
					)
				end
			end
		elseif not target and not m.pending and m.citadelProfile then
			patrolMoving = patrolCitadel(self, m, dt, now)
		elseif not target and not m.pending then
			local delta = m.home - m.part.Position
			if delta.Magnitude > 0.5 then
				local flat = Vector3.new(delta.X, 0, delta.Z)
				if flat.Magnitude > 0.5 then
					self:move(m, flat.Unit, math.min(flat.Magnitude, dt * 10))
				end
			elseif not m.boss and now % 12 < 2 then
				local angle = now * 0.5 + m.home.X
				self:move(m, Vector3.new(math.cos(angle), 0, math.sin(angle)), dt * 2)
			end
		end
		Visual.pose(m, now, patrolMoving or (target ~= nil and dist > 5))
	end
end
return MonsterService
