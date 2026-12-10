-- Conservative C9 pass: no part removal, transform changes, or collision-envelope changes.
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Kit = {}

local function count(root)
	local result = {
		Instances = 0,
		Parts = 0,
		Collidable = 0,
		Queryable = 0,
		Touchable = 0,
		ShadowParts = 0,
		InvisibleShadowParts = 0,
		Lights = 0,
		EnabledLights = 0,
		ShadowLights = 0,
		EnabledShadowLights = 0,
		Prompts = 0,
		Unanchored = 0,
	}
	for _, obj in root:GetDescendants() do
		result.Instances += 1
		if obj:IsA("BasePart") then
			result.Parts += 1
			if obj.CanCollide then
				result.Collidable += 1
			end
			if obj.CanQuery then
				result.Queryable += 1
			end
			if obj.CanTouch then
				result.Touchable += 1
			end
			if not obj.Anchored then
				result.Unanchored += 1
			end
			if obj.CastShadow then
				result.ShadowParts += 1
				if obj.Transparency == 1 then
					result.InvisibleShadowParts += 1
				end
			end
		elseif obj:IsA("Light") then
			result.Lights += 1
			if obj.Enabled then
				result.EnabledLights += 1
			end
			if obj.Shadows then
				result.ShadowLights += 1
				if obj.Enabled then
					result.EnabledShadowLights += 1
				end
			end
		elseif obj:IsA("ProximityPrompt") then
			result.Prompts += 1
		end
	end
	return result
end

function Kit.apply(root, citadel, optimize)
	local before = count(root)
	local snapshot = {}
	local touchChanges, invisibleShadowChanges, lightChanges = 0, 0, 0
	for _, obj in root:GetDescendants() do
		if obj:IsA("BasePart") then
			snapshot[obj] = {
				obj.CFrame,
				obj.Size,
				obj.CanCollide,
				obj.CanQuery,
				obj.Transparency,
				obj.Color,
				obj.Material,
				obj.Anchored,
				obj.Parent,
			}
			if optimize and obj.Anchored and not obj:IsA("SpawnLocation") then
				-- Accepted source has no Touched/TouchEnded listeners. Keep solid and query flags.
				if not obj.CanCollide and not obj.CanQuery and obj.CanTouch then
					obj.CanTouch = false
					touchChanges += 1
				end
				if obj.Transparency == 1 and obj.CastShadow then
					obj.CastShadow = false
					invisibleShadowChanges += 1
				end
			end
		end
	end
	-- Two supplementary rear Great Hall lanterns retain their exact illumination,
	-- but no longer calculate their own shadows. Front lanterns and all other rooms
	-- (especially underground and ancestral lights) remain unchanged.
	local hall = citadel:FindFirstChild("Great Hall")
	if optimize and hall then
		for _, obj in hall:GetDescendants() do
			if obj:IsA("PointLight") and obj.Shadows then
				local fixture = obj.Parent
				if
					fixture
					and fixture:IsA("BasePart")
					and fixture.Name == "Lantern"
					and math.abs(fixture.Position.Z + 78) < 0.1
				then
					obj.Shadows = false
					lightChanges += 1
				end
			end
		end
	end
	local mismatches = 0
	for obj, state in snapshot do
		if
			obj.CFrame ~= state[1]
			or obj.Size ~= state[2]
			or obj.CanCollide ~= state[3]
			or obj.CanQuery ~= state[4]
			or obj.Transparency ~= state[5]
			or obj.Color ~= state[6]
			or obj.Material ~= state[7]
			or obj.Anchored ~= state[8]
			or obj.Parent ~= state[9]
		then
			mismatches += 1
		end
	end
	local after = count(root)
	return {
		Before = before,
		After = after,
		GeometryMismatches = mismatches,
		TouchChanges = touchChanges,
		InvisibleShadowChanges = invisibleShadowChanges,
		LightChanges = lightChanges,
	}
end

function Kit.publish(report, profile, mode, buildMs, optimizationMs)
	local folder = Instance.new("Folder")
	folder.Name = "PerformanceProfile"
	folder:SetAttribute("Mode", mode)
	folder:SetAttribute("GenerationMs", buildMs)
	folder:SetAttribute("OptimizationAndAuditMs", optimizationMs)
	folder:SetAttribute("TouchChanges", profile.TouchChanges)
	folder:SetAttribute("InvisibleShadowChanges", profile.InvisibleShadowChanges)
	folder:SetAttribute("LightChanges", profile.LightChanges)
	folder:SetAttribute("GeometryMismatches", profile.GeometryMismatches)
	for key, value in profile.Before do
		local final = profile.After[key]
		folder:SetAttribute("Before" .. key, value)
		folder:SetAttribute("After" .. key, final)
		folder:SetAttribute("Delta" .. key, final - value)
		print(
			string.format("[C9 PROFILE %s] %s: %d -> %d (delta %+d)", mode, key, value, final, final - value)
		)
	end
	folder.Parent = report
	print(
		string.format("[C9 BUILD %s] generation %.1f ms; audit/pass %.1f ms", mode, buildMs, optimizationMs)
	)
	return folder
end

function Kit.sampleServer(profileFolder, mode)
	-- Separate from build/check timings. One idle ten-second sample, after warmup.
	task.spawn(function()
		task.wait(10)
		local elapsed, frames, worst = 0, 0, 0
		local samples = {}
		while elapsed < 10 do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			frames += 1
			worst = math.max(worst, dt)
			table.insert(samples, dt)
		end
		table.sort(samples)
		local p95 = samples[math.max(1, math.ceil(#samples * 0.95))] * 1000
		local memory = Stats:GetTotalMemoryUsageMb()
		profileFolder:SetAttribute("ServerHeartbeatHz", frames / elapsed)
		profileFolder:SetAttribute("ServerP95Ms", p95)
		profileFolder:SetAttribute("ServerWorstMs", worst * 1000)
		profileFolder:SetAttribute("ServerSessionMemoryMB", memory)
		print(
			string.format(
				"[C9 SERVER %s] %.2f Hz | p95 %.2f ms | worst %.2f ms | session memory %.1f MB",
				mode,
				frames / elapsed,
				p95,
				worst * 1000,
				memory
			)
		)
	end)
end
return Kit
