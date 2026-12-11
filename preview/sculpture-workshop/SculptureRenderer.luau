-- Data format v1: 3 i16 positions + 3 i16 normals per vertex, then 3 u16 indices per face.
-- Centering each mesh explicitly preserves the authored outline relative to the exhibit anchor.
local Renderer = { BudgetError = "EditableMesh memory budget exhausted" }
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")

function Renderer.create(spec, anchor, fixedSize)
	local packed = EncodingService:Base64Decode(buffer.fromstring((string.gsub(spec.data, "%s", ""))))
	local triangleStart = spec.vertices * 12
	assert(buffer.len(packed) == triangleStart + spec.triangles * 6, "Invalid S1 geometry buffer")
	local center = Vector3.new(table.unpack(spec.center))
	local scratch = AssetService:CreateEditableMesh()
	if not scratch then
		error(Renderer.BudgetError, 0)
	end
	local mesh = scratch
	local part
	local ok, message = pcall(function()
		local vertices, normals = table.create(spec.vertices), table.create(spec.vertices)
		for i = 1, spec.vertices do
			local offset = (i - 1) * 12
			local point = Vector3.new(
				buffer.readi16(packed, offset),
				buffer.readi16(packed, offset + 2),
				buffer.readi16(packed, offset + 4)
			) / 1024
			local normal = Vector3.new(
				buffer.readi16(packed, offset + 6),
				buffer.readi16(packed, offset + 8),
				buffer.readi16(packed, offset + 10)
			).Unit
			vertices[i] = mesh:AddVertex(point - center)
			normals[i] = mesh:AddNormal(normal)
		end
		for i = 1, spec.triangles do
			local offset = triangleStart + (i - 1) * 6
			local a, b, c =
				buffer.readu16(packed, offset) + 1,
				buffer.readu16(packed, offset + 2) + 1,
				buffer.readu16(packed, offset + 4) + 1
			local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
			mesh:SetFaceNormals(face, { normals[a], normals[b], normals[c] })
			if i % 2048 == 0 then
				task.wait()
			end
		end
		-- A mutable mesh reserves topology storage. Keep an exact fixed-size copy
		-- for display and release the mutable allocation before building the next group.
		if fixedSize then
			mesh = AssetService:CreateEditableMeshAsync(Content.fromObject(scratch), { FixedSize = true })
			if not mesh then
				error(Renderer.BudgetError, 0)
			end
			scratch:Destroy()
			scratch = nil
		end
		part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
		})
		part.Name = spec.name
		part.CFrame = anchor * CFrame.new(center)
		part.Color = Color3.fromRGB(table.unpack(spec.color))
		part.Material = Enum.Material[spec.material]
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	end)
	if not ok then
		if part then
			part:Destroy()
		end
		if scratch then
			scratch:Destroy()
		end
		if mesh and mesh ~= scratch then
			mesh:Destroy()
		end
		error(message, 0)
	end
	return part, mesh
end

return Renderer
