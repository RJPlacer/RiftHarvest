local Players = game:GetService("Players")
local World = require(script.Parent.World)
local Visual = require(script.Parent.MonsterVisual)
local MonsterService = {}
MonsterService.__index = MonsterService
function MonsterService.new(world, onDeath, emit)
	return setmetatable({ world = world, monsters = {}, onDeath = onDeath, emit = emit }, MonsterService)
end
function MonsterService:spawn(position, boss)
	local model = Instance.new("Model")
	model.Name = if boss then "Fracture Sentinel" else "Rift-touched Wretch"
	model.Parent = self.world.root
	local part = World.part(
		model,
		model.Name,
		if boss then Vector3.new(6, 8, 5) else Vector3.new(3, 5, 3),
		position,
		Color3.fromRGB(92, 68, 112)
	)
	part.CanCollide = false
	model.PrimaryPart = part
	part.Transparency = 1
	local visual = Visual.build(model, part, boss)
	local m = {
		model = model,
		visual = visual,
		part = part,
		home = position,
		hp = if boss then 180 else 65,
		max = if boss then 180 else 65,
		boss = boss,
		ready = 0,
		pending = nil,
		dead = false,
	}
	model:SetAttribute("Health", m.hp)
	model:SetAttribute("MaxHealth", m.max)
	table.insert(self.monsters, m)
	return m
end
function MonsterService:nearest(position, range)
	local best, dist = nil, range
	for _, m in self.monsters do
		local d = (m.part.Position - position).Magnitude
		if not m.dead and d <= dist then
			best, dist = m, d
		end
	end
	return best
end
function MonsterService:damage(m, amount, player)
	if m.dead then
		return
	end
	m.hp = math.max(0, m.hp - amount)
	m.model:SetAttribute("Health", m.hp)
	Visual.health(m)
	if m.hp == 0 then
		m.dead = true
		m.pending = nil
		m.part.Transparency = 1
		Visual.dead(m, true)
		if self.emit then
			self.emit("Shatter", m.part.CFrame)
		end
		m.part.CanQuery = false
		self.onDeath(m, player)
		if not m.boss then
			task.delay(22, function()
				m.hp = m.max
				m.dead = false
				m.ready = 0
				m.part.Transparency = 1
				Visual.dead(m, false)
				Visual.health(m)
				m.part.CanQuery = true
				m.part.Color = Color3.fromRGB(92, 68, 112)
				m.model:PivotTo(CFrame.new(m.home))
				m.model:SetAttribute("Health", m.hp)
			end)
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
		local target, dist = nil, 28
		for _, player in Players:GetPlayers() do
			local c = player.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			local allowed = if m.boss then player:GetAttribute("InRift") else player:GetAttribute("Awakened")
			if allowed and r and h and h.Health > 0 and (r.Position - m.home).Magnitude < 42 then
				local d = (r.Position - m.part.Position).Magnitude
				if d < dist then
					target, dist = player, d
				end
			end
		end
		if m.pending and now >= m.pending.at then
			local pending = m.pending
			m.pending = nil
			m.part.Color = Color3.fromRGB(92, 68, 112)
			local c = pending.player.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if
				r
				and h
				and h.Health > 0
				and (r.Position - m.part.Position).Magnitude <= 7
				and World.visible(c, m.model, m.part.Position)
			then
				local ward = (pending.player:GetAttribute("WardUntil") or 0) > now
				if (pending.player:GetAttribute("DodgeUntil") or 0) > now then
					if self.emit then
						self.emit("Evade", r.CFrame)
					end
				else
					h:TakeDamage((if m.boss then 22 else 12) * (if ward then 0.3 else 1))
					if self.emit then
						self.emit("EnemyImpact", r.CFrame)
					end
				end
			end
		end
		if target and not m.pending then
			local r = target.Character.HumanoidRootPart
			if dist <= 6 and now >= m.ready then
				m.pending = { player = target, at = now + 0.85 }
				if self.emit then
					self.emit("EnemyWindup", m.part.CFrame)
				end
				m.ready = now + 2.2
				m.part.Color = Color3.fromRGB(221, 106, 85)
			elseif dist > 5 then
				local delta =
					Vector3.new(r.Position.X - m.part.Position.X, 0, r.Position.Z - m.part.Position.Z)
				if delta.Magnitude > 0 then
					local new = m.part.Position
						+ delta.Unit * math.min(delta.Magnitude, dt * (if m.boss then 8 else 10))
					m.model:PivotTo(CFrame.lookAt(new, Vector3.new(r.Position.X, new.Y, r.Position.Z)))
				end
			end
		elseif not target and not m.pending then
			local delta = m.home - m.part.Position
			if delta.Magnitude > 0.5 then
				m.model:PivotTo(CFrame.new(m.part.Position + delta.Unit * math.min(delta.Magnitude, dt * 10)))
			end
		end
		Visual.pose(m, now, target ~= nil and dist > 5)
	end
end
return MonsterService
