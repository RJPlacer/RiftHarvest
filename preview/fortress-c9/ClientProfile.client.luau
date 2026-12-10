-- Local-only measurement, not a server FPS estimate. F8 repeats a sample.
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local UserInputService = game:GetService("UserInputService")
local root = workspace:WaitForChild("C9 Fallen Fortress", 60)
if not root then
	warn("[C9 CLIENT] Fortress root unavailable; sample skipped")
	return
end
local deadline = os.clock() + 60
while not root:GetAttribute("C9Ready") and os.clock() < deadline do
	task.wait(0.2)
end
if not root:GetAttribute("C9Ready") then
	warn("[C9 CLIENT] Fortress build not ready; sample skipped")
	return
end
local running = false
local function sample()
	if running then
		return
	end
	running = true
	local mode = root:GetAttribute("C9Mode") or "Unknown"
	local camera = workspace.CurrentCamera
	local start = if camera then tostring(camera.CFrame.Position) else "unknown"
	local elapsed, frames, worst = 0, 0, 0
	local samples = {}
	while elapsed < 10 do
		local dt = RunService.PreRender:Wait()
		elapsed += dt
		frames += 1
		worst = math.max(worst, dt)
		table.insert(samples, dt)
	end
	table.sort(samples)
	local p95 = samples[math.max(1, math.ceil(#samples * 0.95))] * 1000
	local loadedParts = 0
	for _, obj in root:GetDescendants() do
		if obj:IsA("BasePart") then
			loadedParts += 1
		end
	end
	print(
		string.format(
			"[C9 CLIENT %s] %.2f FPS | p95 %.2f ms | worst %.2f ms | session memory %.1f MB | streamed parts %d | camera start %s",
			mode,
			frames / elapsed,
			p95,
			worst * 1000,
			Stats:GetTotalMemoryUsageMb(),
			loadedParts,
			start
		)
	)
	running = false
end
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.F8 then
		task.spawn(sample)
	end
end)
task.wait(10)
sample()
