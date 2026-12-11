local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return
end

local catalog = require(ReplicatedStorage:WaitForChild("SculptureCatalog"))
local data = require(script.Parent:WaitForChild("SculptureMeshData"))
local renderer = require(script.Parent:WaitForChild("SculptureRenderer"))
local root = workspace:WaitForChild("Sculpture Workshop", 30)
if not root then
	warn("[S1 RESULT] Workshop did not replicate")
	return
end

local exhibits = {}
for _, statue in catalog.Statues do
	local model = root:WaitForChild(statue.key)
	local label = model:WaitForChild("Label anchor")
	table.insert(exhibits, {
		key = statue.key,
		title = statue.title,
		model = model,
		origin = model:WaitForChild("Mesh origin"),
		label = label,
		status = label:WaitForChild("Exhibit"):WaitForChild("Frame"):WaitForChild("Status"),
	})
end

local function loadExhibit(exhibit, fixedSize)
	exhibit.status.Text = "Building local mesh"
	local artwork = Instance.new("Folder")
	artwork.Name = "Local sculpture"
	local meshes = {}
	local triangles = 0
	local ok, message = pcall(function()
		for _, partData in data[exhibit.key] do
			local part, mesh = renderer.create(partData, exhibit.origin.CFrame, fixedSize)
			table.insert(meshes, mesh)
			triangles += partData.triangles
			part.Parent = artwork
		end
		assert(exhibit.model:IsDescendantOf(workspace), "Exhibit removed during render")
		artwork.Parent = exhibit.model
	end)
	local function release()
		for _, mesh in meshes do
			mesh:Destroy()
		end
		table.clear(meshes)
	end
	if not ok then
		artwork:Destroy()
		release()
		exhibit.status.Text = "Mesh unavailable · check Output"
		warn("[S1 SCULPTURE] EditableMesh failed for", exhibit.key, message)
		return false, message
	end
	artwork.Destroying:Once(release)
	exhibit.unload = function()
		artwork:Destroy()
		-- Free the quota now, even if Destroying signals are deferred.
		release()
		exhibit.unload = nil
	end
	exhibit.status.Text = "Mesh ready"
	print(string.format("[S1 SCULPTURE] %s | %d groups | %d triangles", exhibit.key, #meshes, triangles))
	return true, #meshes
end

local function inspectOneAtATime(first)
	local active
	local loading = false
	local function inspect(exhibit)
		if loading or active == exhibit then
			return
		end
		loading = true
		if active then
			active.unload()
			active.status.Text = "Use Inspect to load"
			active.prompt.Enabled = true
			active = nil
		end
		exhibit.prompt.Enabled = false
		local ok = loadExhibit(exhibit, false)
		if ok then
			active = exhibit
		else
			exhibit.prompt.Enabled = true
		end
		loading = false
	end

	warn(
		"[S1 RESULT] Client mesh budget reached. Use Inspect at each exhibit to view one sculpture at a time."
	)
	for _, exhibit in exhibits do
		if exhibit.unload then
			exhibit.unload()
		end
		exhibit.status.Text = "Use Inspect to load"
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Inspect"
		prompt.ObjectText = exhibit.title
		prompt.MaxActivationDistance = 11
		prompt.RequiresLineOfSight = false
		prompt.Parent = exhibit.label
		exhibit.prompt = prompt
		prompt.Triggered:Connect(function()
			inspect(exhibit)
		end)
	end
	inspect(first)
end

local rendered, totalGroups = 0, 0
for _, exhibit in exhibits do
	local ok, result = loadExhibit(exhibit, true)
	if ok then
		rendered += 1
		totalGroups += result
	elseif result == renderer.BudgetError then
		inspectOneAtATime(exhibit)
		return
	end
end
print(string.format("[S1 RESULT] %d/%d sculptures ready | %d mesh groups", rendered, #exhibits, totalGroups))
