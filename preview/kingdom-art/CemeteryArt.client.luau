-- Phase A2: local-only mesh art. Collision remains on the authoritative native geometry.
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local data = require(script.Parent:WaitForChild("CemeteryMeshData"))
local tag = "RiftCemeteryA2"
local templates = {}
local live = {}
local editable = {}
for name, spec in data do
	local ok, err = pcall(function()
		local mesh = AssetService:CreateEditableMesh()
		if not mesh then
			error("Editable mesh memory budget unavailable")
		end
		editable[name] = mesh
		local ids = {}
		for i, v in spec.vertices do
			ids[i] = mesh:AddVertex(Vector3.new(v[1], v[2], v[3]))
		end
		for _, t in spec.triangles do
			local face = mesh:AddTriangle(ids[t[1]], ids[t[2]], ids[t[3]])
			local a, b, c = spec.vertices[t[1]], spec.vertices[t[2]], spec.vertices[t[3]]
			local normal = (Vector3.new(b[1], b[2], b[3]) - Vector3.new(a[1], a[2], a[3])):Cross(
				Vector3.new(c[1], c[2], c[3]) - Vector3.new(a[1], a[2], a[3])
			).Unit
			local id = mesh:AddNormal(normal)
			mesh:SetFaceNormals(face, { id, id, id })
		end
		local template = AssetService:CreateMeshPartAsync(
			Content.fromObject(mesh),
			{ CollisionFidelity = Enum.CollisionFidelity.Box }
		)
		template.Anchored, template.CanCollide, template.CanQuery, template.CanTouch =
			true, false, false, false
		template.Material = Enum.Material.Limestone
		templates[name] = template
	end)
	if not ok then
		warn("[Origins19.0-A2] Mesh unavailable; original geometry retained:", name, err)
		if editable[name] then
			editable[name]:Destroy()
			editable[name] = nil
		end
	end
end
-- [Origins19.0-A5] Report currently streamed models, not the whole server population.
local reportQueued = false
local function report()
	if reportQueued then
		return
	end
	reportQueued = true
	task.delay(2, function()
		reportQueued = false
		local visible, mesh, fallback = 0, 0, 0
		for _, model in CollectionService:GetTagged(tag) do
			if model:IsA("Model") and model:IsDescendantOf(workspace) then
				visible += 1
				local visual = live[model]
				if visual and visual.Parent == model then
					mesh += 1
				else
					fallback += 1
				end
			end
		end
		print(
			string.format(
				"[Origins19.0-A5] Streamed cemetery models: %d | custom meshes: %d | native fallback: %d",
				visible,
				mesh,
				fallback
			)
		)
	end)
end
local function attach(model)
	if live[model] or not model:IsA("Model") then
		return
	end
	local anchor = model:FindFirstChild("Mesh anchor") or model:WaitForChild("Mesh anchor", 4)
	if not anchor or not anchor:IsA("BasePart") then
		return
	end
	if live[model] or not model:IsDescendantOf(workspace) or not CollectionService:HasTag(model, tag) then
		return
	end
	local name = model:GetAttribute("CemeteryMeshKind")
	if typeof(name) ~= "string" then
		return
	end
	local template = templates[name]
	if not template or not model:IsDescendantOf(workspace) then
		return
	end
	local ok, visual = pcall(function()
		return template:Clone()
	end)
	if not ok or not visual then
		warn("[Origins19.0-A2] Mesh clone failed; native geometry retained", name)
		return
	end
	visual.Name = "A2 carved mesh " .. name
	visual.CFrame = anchor.CFrame
	visual.Size = anchor.Size
	visual.Color = anchor.Color
	visual.Parent = model
	live[model] = visual
	for _, part in model:GetDescendants() do
		if
			part:IsA("BasePart")
			and part ~= anchor
			and part ~= visual
			and part.Name ~= "Fallen headstone fragment"
		then
			part.LocalTransparencyModifier = 1
		elseif part:IsA("SurfaceGui") then
			-- Keep native inscriptions as authored. Their anchors are unchanged.
			part.Enabled = true
		end
	end
end
CollectionService:GetInstanceAddedSignal(tag):Connect(function(model)
	task.defer(function()
		attach(model)
		report()
	end)
end)
CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)
	report()
	local visual = live[model]
	if visual then
		visual:Destroy()
		live[model] = nil
		for _, child in model:GetDescendants() do
			if child:IsA("BasePart") and child.Name ~= "Mesh anchor" then
				child.LocalTransparencyModifier = 0
			end
		end
	end
end)
for _, model in CollectionService:GetTagged(tag) do
	attach(model)
end
report()
local n = 0
for _ in templates do
	n += 1
end
print(string.format("[Origins19.0-A2] %d reusable mesh templates available; inspect actual client view", n))
