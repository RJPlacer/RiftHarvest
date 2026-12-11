-- Standalone client-side visual proof. Do not use for hundreds of runtime statues.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local data = require(ReplicatedStorage:WaitForChild("GuardianMeshData"))

local ok, result = pcall(function()
    local mesh = AssetService:CreateEditableMesh()
    assert(mesh, "EditableMesh allocation failed (check memory budget and permissions)")
    local centerY = data.CenterY
    local vertexIds = table.create(#data.Vertices)
    local normalIds = table.create(#data.Normals)
    for i, row in ipairs(data.Vertices) do
        vertexIds[i] = mesh:AddVertex(Vector3.new(row[1], row[2] - centerY, row[3]))
    end
    for i, row in ipairs(data.Normals) do
        normalIds[i] = mesh:AddNormal(Vector3.new(row[1], row[2], row[3]).Unit)
    end
    for _, row in ipairs(data.Triangles) do
        local face = mesh:AddTriangle(vertexIds[row[1]], vertexIds[row[2]], vertexIds[row[3]])
        local ns = row
        mesh:SetFaceNormals(face, { normalIds[ns[1]], normalIds[ns[2]], normalIds[ns[3]] })
    end
    local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
        CollisionFidelity = Enum.CollisionFidelity.Box,
        RenderFidelity = Enum.RenderFidelity.Precise,
    })
    part.Name = "Last Light Robed Guardian"
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.Material = Enum.Material.Limestone
    part.Color = Color3.fromRGB(155, 151, 139)
    part.CFrame = CFrame.new(0, centerY, 0)
    part.Parent = workspace
    return part
end)
if ok then
    print(string.format("[ROBED GUARDIAN] PASS: %d vertices, %d triangles; client mesh created", #data.Vertices, #data.Triangles))
else
    warn("[ROBED GUARDIAN] FAIL: " .. tostring(result))
end
