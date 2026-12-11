local City = require(script.Parent.CityPlan)

local Checks = {}

function Checks.new(parent, phase, reportName)
	local report = Instance.new("Folder")
	report.Name = reportName
	report.Parent = parent
	local passed, failed, samples = 0, 0, 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.RespectCanCollide = true

	local function set(name, result, detail)
		report:SetAttribute(name, result)
		if result then
			passed += 1
		else
			failed += 1
			warn(string.format("[D%d FAIL] %s | %s", phase, name, detail))
		end
	end

	local function point(frame, x, y, z)
		samples += 1
		local expected = frame:PointToWorldSpace(Vector3.new(x, y, z))
		local origin = expected + Vector3.new(0, 0.17, 0)
		local floor = workspace:Raycast(origin, Vector3.new(0, -0.38, 0), params)
		local ceiling = workspace:Raycast(origin, Vector3.new(0, 7.83, 0), params)
		return floor ~= nil
			and math.abs(floor.Position.Y - expected.Y) < 0.09
			and (ceiling == nil or ceiling.Position.Y >= expected.Y + 8 - 0.002)
	end

	local function walk(frame, x1, z1, x2, z2, halfWidth, height)
		local vector = Vector2.new(x2 - x1, z2 - z1)
		local normal = Vector2.new(-vector.Y, vector.X).Unit
		local intervals = math.max(1, math.ceil(vector.Magnitude / 1.4))
		local clear = true
		for i = 0, intervals do
			for _, side in { -1, 0, 1 } do
				local sample = Vector2.new(x1, z1) + vector * (i / intervals) + normal * (side * halfWidth)
				local y = if type(height) == "number" then height else height(sample.Y)
				local supported = point(frame, sample.X, y, sample.Y)
				clear = clear and supported
			end
		end
		return clear
	end

	local function finish()
		report:SetAttribute("Passed", passed)
		report:SetAttribute("Failed", failed)
		report:SetAttribute("Samples", samples)
		print(
			string.format(
				"[D%d RESULT] %d PASS / %d FAIL (%d circulation samples)",
				phase,
				passed,
				failed,
				samples
			)
		)
		return failed
	end

	return { Set = set, Point = point, Walk = walk, Params = params, Finish = finish }
end

function Checks.envelope(model, area)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			if not part.Anchored then
				return false, part.Name
			end
			if not part.CanCollide and part.Transparency >= 1 then
				continue
			end
			local f, h = part.CFrame, part.Size / 2
			local r, u, l = f.RightVector, f.UpVector, f.LookVector
			local x = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z
			local z = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z
			if
				not City.contains(area, f.X - x + 0.02, f.Z - z + 0.02)
				or not City.contains(area, f.X + x - 0.02, f.Z + z - 0.02)
			then
				return false, part.Name
			end
		end
	end
	return true, ""
end

function Checks.prompts(model)
	local count = 0
	for _, item in model:GetDescendants() do
		if item:IsA("ProximityPrompt") and item.Enabled then
			count += 1
		end
	end
	return count
end

return Checks
