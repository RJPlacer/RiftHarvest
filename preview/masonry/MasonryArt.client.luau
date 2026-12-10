-- Studio-only mesh renderer; fallback parts remain visible if mesh creation is unavailable.
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local data = require(script.Parent:WaitForChild("MasonryMeshData"))
local tag = "RiftMasonryB1"
local templates = {}
local meshes = {}
local rendered = {}
local pending = {}
-- B2 uses walls and buttresses, not columns or cornices. Keep two distinct
-- ashlar shapes; colors, sizes and orientations remain independently varied.
-- The B2 Rojo project explicitly names this LocalScript B2MasonryArt.
-- Do not infer the workshop from sibling replication order.
local openingsWorkshop = script.Name == "B2MasonryArt"
if openingsWorkshop then
	local deadline = os.clock() + 30
	while not script.Parent:GetAttribute("B22OpeningTemplatesReady") and os.clock() < deadline do
		task.wait(0.1)
	end
	if not script.Parent:GetAttribute("B22OpeningTemplatesReady") then
		warn(
			"[Origins19.0-B2.2 masonry] Gothic template initialization not ready; retaining all native masonry."
		)
		return
	end
end
local aliases = { AshlarWorn = "Ashlar", AshlarRough = "AshlarChipped" }
local names = {}
if openingsWorkshop then
	names = { "Weathering", "Ashlar", "AshlarChipped" }
else
	for name in data do
		table.insert(names, name)
	end
	table.sort(names)
end
for _, name in names do
	local spec = data[name]
	local ok, err = pcall(function()
		local mesh = AssetService:CreateEditableMesh()
		if not mesh then
			error("EditableMesh memory unavailable")
		end
		meshes[name] = mesh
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
		warn("[Origins19.0-B1.1] Mesh unavailable; fallback retained:", name, err)
		if meshes[name] then
			meshes[name]:Destroy()
			meshes[name] = nil
		end
	end
end
local function attach(p)
	if not p:IsA("BasePart") or rendered[p] or pending[p] then
		return
	end
	local name = p:GetAttribute("MasonryKind")
	if typeof(name) ~= "string" or not p:IsDescendantOf(workspace) then
		return
	end
	if openingsWorkshop then
		name = aliases[name] or name
	end
	if not templates[name] then
		return
	end
	pending[p] = true
	local ok, visual = pcall(function()
		local v = templates[name]:Clone()
		v.Name = "B1 mesh " .. name
		v.Size, v.CFrame, v.Color = p.Size, p.CFrame, p.Color
		v.Material = p.Material
		v.Parent = p
		return v
	end)
	pending[p] = nil
	if ok and visual then
		rendered[p] = visual
		p.LocalTransparencyModifier = 1
	else
		warn("[Origins19.0-B1.1] Clone failed; fallback retained", name)
	end
end
CollectionService:GetInstanceAddedSignal(tag):Connect(attach)
CollectionService:GetInstanceRemovedSignal(tag):Connect(function(p)
	if rendered[p] then
		rendered[p]:Destroy()
		rendered[p] = nil
	end
	if p:IsA("BasePart") then
		p.LocalTransparencyModifier = 0
	end
end)
local function report()
	local total, success, n = 0, 0, 0
	for _ in templates do
		n += 1
	end
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsDescendantOf(workspace) then
			total += 1
			if rendered[p] then
				success += 1
			end
		end
	end
	print(
		string.format(
			"[Origins19.0-B2.2 masonry] Templates %d/%d; rendered %d/%d; fallback %d",
			n,
			#names,
			success,
			total,
			total - success
		)
	)
end
for _, p in CollectionService:GetTagged(tag) do
	attach(p)
end
-- The server creates the exhibit during startup; wait briefly for replicated parts before reporting.
task.delay(5, report)
