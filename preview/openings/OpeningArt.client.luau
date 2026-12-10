-- Studio-only mesh art; retain authoritative native collision.
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local data = require(script.Parent:WaitForChild("OpeningMeshData"))
local tag = "RiftOpeningsB2"
local templates, meshes, live, pending = {}, {}, {}, {}
for _, name in { "PointedRing", "Quatrefoil" } do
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
		warn("[Origins19.0-B2.2 openings] Mesh unavailable; native fallback retained", name, err)
		if meshes[name] then
			meshes[name]:Destroy()
			meshes[name] = nil
		end
	end
end
script.Parent:SetAttribute("B22OpeningTemplatesReady", true)
local function attach(m)
	if not m:IsA("Model") or live[m] or pending[m] then
		return
	end
	pending[m] = true
	local anchor = m:FindFirstChild("Mesh anchor") or m:WaitForChild("Mesh anchor", 4)
	local name = m:GetAttribute("OpeningKind")
	if
		not anchor
		or not anchor:IsA("BasePart")
		or typeof(name) ~= "string"
		or not templates[name]
		or not m:IsDescendantOf(workspace)
	then
		pending[m] = nil
		return
	end
	local ok, visual = pcall(function()
		local v = templates[name]:Clone()
		v.Name = "B2 mesh " .. name
		v.Size, v.CFrame, v.Color = anchor.Size, anchor.CFrame, anchor.Color
		v.Parent = m
		return v
	end)
	pending[m] = nil
	if ok and visual then
		live[m] = visual
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("OpeningFallback") == true then
				p.LocalTransparencyModifier = 1
			end
		end
	else
		warn("[Origins19.0-B2.2 openings] Clone failed; fallback retained", name)
	end
end
CollectionService:GetInstanceAddedSignal(tag):Connect(attach)
CollectionService:GetInstanceRemovedSignal(tag):Connect(function(m)
	if live[m] then
		live[m]:Destroy()
		live[m] = nil
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("OpeningFallback") == true then
			p.LocalTransparencyModifier = 0
		end
	end
end)
for _, m in CollectionService:GetTagged(tag) do
	task.defer(attach, m)
end
task.delay(5, function()
	local n, total, rendered = 0, 0, 0
	for _ in templates do
		n += 1
	end
	for _, m in CollectionService:GetTagged(tag) do
		if m:IsDescendantOf(workspace) then
			total += 1
			if live[m] then
				rendered += 1
			end
		end
	end
	print(
		string.format(
			"[Origins19.0-B2.2 openings] Templates %d/2; rendered %d/%d; fallback %d",
			n,
			rendered,
			total,
			total - rendered
		)
	)
end)
