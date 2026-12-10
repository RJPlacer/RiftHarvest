-- [Origins19.0-A] Cemetery vertical slice. Existing Seraph sculpture is reused.
local Scenery = require(script.Parent.Scenery)
local Seraph = require(script.Parent.SeraphSculpture)
local Crypt = require(script.Parent.LastLightCrypt)
local Landscape = require(script.Parent.LastLightLandscape)
local CollectionService = game:GetService("CollectionService")
local Cemetery = {}
local stone = Color3.fromRGB(113, 115, 108)
local pale = Color3.fromRGB(158, 152, 137)
local dark = Color3.fromRGB(65, 71, 71)
local iron = Color3.fromRGB(51, 48, 44)
local oak = Color3.fromRGB(74, 57, 46)
local moss = Color3.fromRGB(72, 94, 52)
local purple = Color3.fromRGB(163, 100, 235)
local rock = Enum.Material.Cobblestone
local limestone = Enum.Material.Limestone
local origin = Vector3.new(-650, 0, -1065)
function Cemetery.build(parent)
	local rng = Random.new(190001)
	local activeParent: Instance? = nil
	local function p(name, x, y, z, w, h, d, c, m, solid, rotation: CFrame?, shape: Enum.PartType?)
		local obj = Scenery.part(
			activeParent or parent,
			name,
			Vector3.new(w, h, d),
			CFrame.new(origin + Vector3.new(x, y, z)) * (rotation or CFrame.identity),
			c,
			m,
			solid,
			shape
		)
		if not solid then
			obj.CastShadow = false
		end
		return obj
	end

	local function beginMesh(name)
		local model = Instance.new("Model")
		model.Name = "Carved " .. name
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model.Parent = parent
		activeParent = model
		return model
	end
	local function finishMesh(model, kind, at, size, color)
		local anchor = p("Mesh anchor", at.X, at.Y, at.Z, size.X, size.Y, size.Z, color, limestone, false)
		anchor.Transparency = 1
		model.PrimaryPart = anchor
		activeParent = nil
		model:SetAttribute("CemeteryMeshKind", kind)
		CollectionService:AddTag(model, "RiftCemeteryA2")
	end
	local function beam(name, a, b, w, c, m, solid)
		local delta = b - a
		if delta.Magnitude < 0.01 then
			return
		end
		local up = if math.abs(delta.Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
		local obj = Scenery.part(
			parent,
			name,
			Vector3.new(w, w, delta.Magnitude),
			CFrame.lookAt(origin + (a + b) / 2, origin + b, up),
			c,
			m,
			solid
		)
		if not solid then
			obj.CastShadow = false
		end
	end
	local function light(host, c, range, power)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = c, range, power, false
		l.Parent = host
	end
	local function lamp(x, z, y, lit)
		p("Carved memorial lamp plinth", x, y + 0.4, z, 2.6, 0.8, 2.6, stone, rock, true)
		p("Memorial lantern pillar", x, y + 2.15, z, 1.1, 2.7, 1.1, pale, limestone, true)
		p("Iron lantern base", x, y + 3.6, z, 1.35, 0.2, 1.35, iron, Enum.Material.Metal, false)
		local flame = p(
			"Amber glass lantern",
			x,
			y + 4.1,
			z,
			0.86,
			0.85,
			0.86,
			if lit then Color3.fromRGB(255, 187, 107) else dark,
			if lit then Enum.Material.Neon else Enum.Material.Glass,
			false
		)
		for _, dx in { -0.52, 0.52 } do
			for _, dz in { -0.52, 0.52 } do
				p(
					"Lantern cage",
					x + dx,
					y + 4.12,
					z + dz,
					0.12,
					1.05,
					0.12,
					iron,
					Enum.Material.Metal,
					false
				)
			end
		end
		p("Lantern cap", x, y + 4.72, z, 1.5, 0.2, 1.5, iron, Enum.Material.Metal, false)
		if lit then
			light(flame, flame.Color, 24, 1.5)
		end
	end
	-- Clear the old grass surface only inside the cemetery, not surrounding roads.
	local terrain = workspace.Terrain
	terrain:FillBlock(CFrame.new(origin + Vector3.new(0, 0, 0)), Vector3.new(144, 8, 136), Enum.Material.Air)
	p(
		"Cemetery supported ground",
		0,
		-2.15,
		0,
		144,
		5.3,
		136,
		Color3.fromRGB(104, 101, 80),
		Enum.Material.Ground,
		true
	)
	local grade = 0.5
	local function path(x1, x2, z1, z2, y)
		p(
			"Weathered processional paving",
			(x1 + x2) / 2,
			y - 0.2,
			(z1 + z2) / 2,
			x2 - x1,
			0.4,
			z2 - z1,
			stone,
			rock,
			true
		)
	end
	-- Connected, nonoverlapping cross route with offset side aisles and burial courts.
	path(-5, 5, -61, 68, 0.78)
	path(-60, -5, 37, 45, 0.78)
	path(5, 60, 37, 45, 0.78)
	path(-60, -54, -47, 37, 0.78)
	path(54, 60, -47, 37, 0.78)
	path(-54, -5, -47, -40, 0.78)
	path(5, 54, -47, -40, 0.78)
	path(-54, -5, -4, 3, 0.78)
	path(5, 54, -4, 3, 0.78)
	-- Irregular raised borders on four burial courts, not in the path network.
	for _, s in { -1, 1 } do
		for _, z in { -22, 20 } do
			p(
				"Raised burial garden",
				s * 30,
				0.68,
				z,
				44,
				0.36,
				30,
				Color3.fromRGB(92, 102, 70),
				Enum.Material.Ground,
				true
			)
			for _, edge in { -1, 1 } do
				p(
					"Burial court stone retaining course",
					s * 30,
					0.66,
					z + edge * 14.9,
					44,
					0.5,
					0.6,
					stone,
					rock,
					true
				)
			end
		end
	end
	local function ivy(x, y, z, seed)
		local r = Random.new(seed)
		for i = 1, 6 do
			local yy = y - i * 0.8
			if yy > grade then
				local dx = math.sin(i * 1.6) * 0.45
				p(
					"Hanging ivy leaf cluster",
					x + dx,
					yy,
					z,
					0.65 + r:NextNumber(0, 0.35),
					0.75,
					0.32,
					moss:Lerp(Color3.fromRGB(111, 124, 68), r:NextNumber()),
					Enum.Material.LeafyGrass,
					false,
					CFrame.Angles(0, 0, dx * 0.55)
				)
			end
		end
	end
	local function pillar(x, z, height)
		p("Pillar footing", x, grade + 0.38, z, 5.5, 0.76, 5.5, dark, rock, true)
		p("Pillar base molding", x, grade + 1.02, z, 4.8, 0.52, 4.8, pale, limestone, true)
		p(
			"Recessed limestone pier",
			x,
			grade + 1.28 + (height - 2.5) / 2,
			z,
			3.5,
			height - 2.5,
			3.5,
			stone,
			limestone,
			true
		)
		for _, dx in { -1.4, 1.4 } do
			p(
				"Engaged pillar shaft",
				x + dx,
				grade + height / 2,
				z + 1.73,
				0.7,
				height - 2.1,
				0.75,
				pale,
				limestone,
				false
			)
		end
		p("Pillar capital", x, grade + height - 0.85, z, 4.5, 0.65, 4.5, pale, limestone, true)
		p("Pillar cornice", x, grade + height - 0.25, z, 5.15, 0.55, 5.15, stone, rock, true)
	end
	-- Two circular arcs form a pointed Gothic opening, 12 studs wide at spring line.
	local function arch(cx, z, half, spring, thickness, depth)
		local radius = 2 * half
		local rise = math.sqrt(3) * half
		for _, side in { -1, 1 } do
			for i = 1, 10 do
				local t = (i - 0.5) * math.pi / 30
				local x = side * (-half + (radius + thickness / 2) * math.cos(t))
				local y = spring + (radius + thickness / 2) * math.sin(t)
				local angle = side * t
				p(
					"Gothic carved voussoir",
					cx + x,
					y,
					z,
					thickness,
					(radius + thickness / 2) * math.pi / 30 + 0.08,
					depth,
					pale:Lerp(stone, 0.13 * (i % 3)),
					limestone,
					true,
					CFrame.Angles(0, 0, angle)
				)
			end
		end
		p(
			"Gothic arch keystone",
			cx,
			spring + rise + thickness * 0.62,
			z,
			1.1,
			2.0,
			depth + 0.3,
			pale,
			limestone,
			true
		)
	end
	for _, s in { -1, 1 } do
		pillar(s * 8, 65, 10)
		-- Iron gate leaves are swung inwards along Z; the central route is open.
		for i = 0, 6 do
			local z = 63 - i * 1.05
			p(
				"Open wrought iron gate spear",
				s * 6.4,
				4.0,
				z,
				0.23,
				6.9,
				0.23,
				iron,
				Enum.Material.Metal,
				true
			)
			p(
				"Gate spear finial",
				s * 6.4,
				7.58,
				z,
				0.48,
				0.55,
				0.38,
				iron,
				Enum.Material.Metal,
				false,
				CFrame.Angles(0, 0, math.pi / 4)
			)
		end
		for _, y in { 1.2, 4.5, 6.8 } do
			beam(
				"Iron leaf rail",
				Vector3.new(s * 6.4, y, 56.5),
				Vector3.new(s * 6.4, y, 63.3),
				0.25,
				iron,
				Enum.Material.Metal,
				true
			)
		end
		beam(
			"Gate diagonal iron brace",
			Vector3.new(s * 6.4, 1.2, 63),
			Vector3.new(s * 6.4, 6.8, 57),
			0.24,
			iron,
			Enum.Material.Metal,
			false
		)
		-- Existing sculpted winged guardians, supported by a stepped masonry pedestal.
		p("Guardian monument foundation", s * 23, 0.9, 55, 15, 0.8, 12, stone, rock, true)
		p("Guardian monument plinth", s * 23, 2.0, 55, 11, 1.5, 9, pale, limestone, true)
		Seraph.build(parent, origin + Vector3.new(s * 23, 4.24, 55))
		lamp(s * 12, 56, grade, true)
		ivy(s * 8, 9, 67.1, 1900 + s)
	end
	local entranceMesh = beginMesh("Arch")
	arch(0, 65, 6, 9, 1.7, 3.6)
	finishMesh(
		entranceMesh,
		"Arch",
		Vector3.new(0, 9, 65) + Vector3.new(0.00000, 5.93788, 0.14500),
		Vector3.new(15.39993, 11.82340, 3.89000),
		pale
	)
	-- Piers and low ruined wall segments: missing courses are actual missing geometry.
	local function boundary(x1, z1, x2, z2)
		local a, b = Vector3.new(x1, 0, z1), Vector3.new(x2, 0, z2)
		local n = math.ceil((b - a).Magnitude / 12)
		for i = 0, n do
			local at = a:Lerp(b, i / n)
			local h = if i % 5 == 3 then 3.4 else 5.1
			p("Boundary pier base", at.X, 0.9, at.Z, 2.8, 0.8, 2.8, stone, rock, true)
			p(
				"Weathered boundary pier",
				at.X,
				1.3 + (h - 1.3) / 2,
				at.Z,
				2.1,
				h - 1.3,
				2.1,
				stone,
				rock,
				true
			)
			p("Boundary coping", at.X, h + 0.17, at.Z, 2.65, 0.34, 2.65, pale, limestone, true)
			if i < n then
				local nextAt = a:Lerp(b, (i + 1) / n)
				local mid = (at + nextAt) / 2
				local len = (nextAt - at).Magnitude - 2.1
				local yaw = math.atan2(nextAt.X - at.X, nextAt.Z - at.Z)
				local low = if i % 5 == 3 then 0.9 else 2.0
				p(
					"Ruined perimeter stone course",
					mid.X,
					grade + low / 2,
					mid.Z,
					1.6,
					low,
					len,
					stone,
					rock,
					true,
					CFrame.Angles(0, yaw, 0)
				)
				if i % 5 ~= 3 then
					p(
						"Perimeter wall coping",
						mid.X,
						grade + low + 0.13,
						mid.Z,
						2,
						0.26,
						len,
						pale,
						limestone,
						true,
						CFrame.Angles(0, yaw, 0)
					)
					for j = 1, 5 do
						local q = at:Lerp(nextAt, j / 6)
						p(
							"Iron fence picket",
							q.X,
							3.7,
							q.Z,
							0.16,
							2.5,
							0.16,
							iron,
							Enum.Material.Metal,
							true
						)
					end
					beam(
						"Iron boundary rail",
						at + Vector3.new(0, 4.6, 0),
						nextAt + Vector3.new(0, 4.6, 0),
						0.19,
						iron,
						Enum.Material.Metal,
						true
					)
				end
			end
		end
	end
	boundary(-70, -66, -7, -66)
	boundary(7, -66, 70, -66)
	boundary(-70, -66, -70, 65)
	boundary(70, -66, 70, 65)
	boundary(-70, 65, -11, 65)
	boundary(11, 65, 70, 65)
	local function inscription(host, text)
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.SizingMode, gui.PixelsPerStud =
			Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 28
		gui.MaxDistance, gui.LightInfluence, gui.Parent = 35, 0.65, host
		local label = Instance.new("TextLabel")
		label.Size, label.BackgroundTransparency, label.TextScaled = UDim2.fromScale(1, 1), 1, true
		label.Text, label.Font, label.TextColor3, label.Parent = text, Enum.Font.Garamond, pale, gui
	end
	for _, side in { -1, 1 } do
		for court = 1, 2 do
			local z = if court == 1 then 34 else -8
			local x = side * 10.8
			p("Burial district sign foot", x, 0.94, z, 2.5, 0.88, 1.4, stone, rock, true)
			local panel =
				p("Burial district inscription", x, 2.2, z, 3.0, 1.7, 0.6, dark, Enum.Material.Slate, false)
			inscription(
				panel,
				if side < 0
					then (if court == 1 then "CITIZENS" else "FALLEN SOLDIERS")
					else (if court == 1 then "GUARDIANS" else "NOBLE FAMILIES")
			)
		end
	end
	local markerSpecs = {
		Cross = {
			size = Vector3.new(3.04000, 3.65000, 1.09000),
			center = Vector3.new(0.00000, 1.82500, 0.03500),
		},
		Rounded = {
			size = Vector3.new(3.46000, 3.96000, 1.04000),
			center = Vector3.new(0.00000, 1.98000, 0.00000),
		},
		Pointed = {
			size = Vector3.new(3.36000, 4.25000, 1.11500),
			center = Vector3.new(0.00000, 2.12500, 0.04750),
		},
		Broken = {
			size = Vector3.new(3.34000, 2.94000, 1.02000),
			center = Vector3.new(0.00000, 1.47000, 0.00000),
		},
	}
	local graveCount = 0
	for _, s in { -1, 1 } do
		for court = 1, 2 do
			local zc = if court == 1 then 20 else -22
			for col = 1, 3 do
				for row = 1, 2 do
					graveCount += 1
					local x = s * (16 + (col - 1) * 13) + rng:NextNumber(-1.1, 1.1)
					local z = zc + (row - 1.5) * 13 + rng:NextNumber(-1.1, 1.1)
					local y = 0.86
					local kind = (graveCount + court) % 4
					local tint = stone:Lerp(pale, rng:NextNumber(0, 0.25))
					p("Grave foundation", x, y + 0.22, z, 5.1, 0.44, 8.0, tint, rock, true)
					p("Grave slab", x, y + 0.52, z, 4.6, 0.3, 7.45, dark, Enum.Material.Slate, true)
					local hz = z - 3.0
					local meshKind = if kind == 0 or (s < 0 and court == 2 and row == 1)
						then "Cross"
						elseif kind == 1 then "Rounded"
						elseif kind == 2 then "Pointed"
						else "Broken"
					local markerModel = beginMesh(meshKind)

					if kind == 0 or (s < 0 and court == 2 and row == 1) then
						p("Soldier stone cross", x, y + 2.45, hz, 0.7, 3.5, 0.8, pale, limestone, true)
						p("Cross arms", x, y + 3.2, hz, 2.75, 0.65, 0.8, pale, limestone, true)
					elseif kind == 1 then
						local h = p(
							"Rounded memorial headstone",
							x,
							y + 2.0,
							hz,
							3.15,
							2.6,
							0.75,
							tint,
							limestone,
							true
						)
						p(
							"Rounded carved crown",
							x,
							y + 3.2,
							hz,
							0.75,
							3.15,
							3.15,
							tint,
							limestone,
							false,
							CFrame.Angles(0, math.pi / 2, 0),
							Enum.PartType.Cylinder
						)
						inscription(h, "REMEMBERED")
					elseif kind == 2 then
						local h =
							p("Gothic grave marker", x, y + 2.0, hz, 3.0, 2.6, 0.75, tint, limestone, true)
						p(
							"Pointed memorial crown",
							x,
							y + 3.78,
							hz,
							1.95,
							1.95,
							0.74,
							pale,
							limestone,
							false,
							CFrame.Angles(0, 0, math.pi / 4)
						)
						inscription(h, "LAST LIGHT")
					else
						p(
							"Broken leaning headstone",
							x,
							y + 1.7,
							hz,
							3.0,
							2.0,
							0.75,
							tint,
							limestone,
							true,
							CFrame.Angles(0, 0, 0.28)
						)
						p(
							"Fallen headstone fragment",
							x + 1.35,
							y + 0.25,
							z + 1.5,
							1.4,
							0.5,
							1.3,
							tint,
							rock,
							false,
							CFrame.Angles(0, 0.5, 0)
						)
					end

					local spec = markerSpecs[meshKind]
					finishMesh(
						markerModel,
						meshKind,
						Vector3.new(x, y + 0.67, hz) + spec.center,
						spec.size,
						tint
					)
					if s > 0 and court == 2 then
						p("Noble sarcophagus chest", x, y + 1.05, z, 4.2, 1.4, 6.8, tint, limestone, true)
						p(
							"Sarcophagus projecting lid",
							x,
							y + 1.86,
							z,
							4.65,
							0.38,
							7.25,
							pale,
							limestone,
							true
						)
						p("Sarcophagus ridge", x, y + 2.13, z, 2.9, 0.25, 6.25, pale, limestone, false)
					end
					p(
						"Moss at damp grave edge",
						x + 2.05,
						y + 0.72,
						z + 2.0,
						0.8,
						0.12,
						1.8,
						moss,
						Enum.Material.Ground,
						false
					)
					Scenery.flowers(parent, origin + Vector3.new(x + 3.4, y, z + 2.8), 19000 + graveCount)
					if graveCount % 3 == 0 then
						p(
							"Wax candle base",
							x - 1.5,
							y + 0.75,
							z + 2.4,
							0.28,
							0.28,
							0.28,
							pale,
							Enum.Material.SmoothPlastic,
							false
						)
						p(
							"Extinguished candle wick",
							x - 1.5,
							y + 0.92,
							z + 2.4,
							0.05,
							0.12,
							0.05,
							iron,
							Enum.Material.SmoothPlastic,
							false
						)
					end
				end
			end
		end
	end
	-- Two hollow mausoleums, with real open doorways, accessible interior and stone roof courses.
	for _, s in { -1, 1 } do
		local x = s * 30
		p("Mausoleum plinth", x, 0.85, -56, 19, 0.7, 16, stone, rock, true)
		p("Mausoleum rear masonry", x, 6.0, -63, 18, 9.6, 1.5, stone, rock, true)
		for _, side in { -1, 1 } do
			p("Mausoleum side wall", x + side * 8.2, 6.0, -56, 1.6, 9.6, 14, stone, rock, true)
			p("Mausoleum front jamb", x + side * 5.7, 6.0, -49, 5.1, 9.6, 1.6, stone, rock, true)
			p("Mausoleum engaged column", x + side * 6.6, 5.9, -47.8, 1.2, 9.4, 1.3, pale, limestone, true)
		end
		p("Mausoleum doorway lintel", x, 9.45, -49, 6.3, 2.7, 1.6, stone, rock, true)
		p("Mausoleum stone cornice", x, 11, -56, 19, 0.55, 16, pale, limestone, true)
		for i = 1, 4 do
			p(
				"Mausoleum stepped stone roof",
				x,
				11.275 + i * 0.55,
				-56,
				19 - i * 2.2,
				1.1,
				16 - i * 1.7,
				stone,
				rock,
				true
			)
		end
		p("Interior stone coffin", x, 2.1, -59, 4.7, 1.8, 6.0, pale, limestone, true)
		p("Coffin lid", x, 3.17, -59, 5.1, 0.34, 6.35, dark, Enum.Material.Slate, true)
		p("Mausoleum threshold", x, 0.99, -47.4, 6.0, 0.44, 2.3, pale, limestone, true)
		lamp(x + s * 9.5, -47, grade, true)
		ivy(x + s * 7, 9.6, -47.9, 190 + s)
	end
	-- Twisted trees with visible roots, clustered at the perimeter, not through graves.
	for _, s in { -1, 1 } do
		for j = 1, 3 do
			local x, z = s * 64, -28 + (j - 1) * 32
			local h = 15 + j * 2
			beam(
				"Ancient twisted trunk",
				Vector3.new(x, grade, z),
				Vector3.new(x + s * 1.1, h * 0.62, z + 0.9),
				2.2,
				oak,
				Enum.Material.Wood,
				true
			)
			beam(
				"Broken upper trunk",
				Vector3.new(x + s * 1.1, h * 0.62, z + 0.9),
				Vector3.new(x - s * 0.5, h, z),
				1.35,
				oak,
				Enum.Material.Wood,
				false
			)
			for i = 1, 4 do
				local angle = i * 2.4 + j
				local v = Vector3.new(math.cos(angle), 0, math.sin(angle))
				local base = Vector3.new(x, grade + 0.6, z)
				beam(
					"Exposed roots",
					base,
					base + v * 3.4 - Vector3.new(0, 0.6, 0),
					0.56,
					oak,
					Enum.Material.Wood,
					false
				)
				local a = Vector3.new(x + s * 0.5, h * 0.55 + i * 0.7, z)
				local b = a + v * 4 + Vector3.new(0, 3.1, 0)
				beam("Twisted bough", a, b, 0.62, oak, Enum.Material.Wood, false)
				beam(
					"Broken twig",
					b,
					b + v * 2 + Vector3.new(0, 1.8, 0),
					0.27,
					oak,
					Enum.Material.Wood,
					false
				)
			end
		end
		for j = 1, 7 do
			local z = -53 + j * 14
			local x = s * (65 + rng:NextNumber(-1, 1))
			p(
				"Fallen perimeter masonry",
				x,
				0.88,
				z,
				1.4,
				0.76,
				1.1,
				stone,
				rock,
				false,
				CFrame.Angles(0, rng:NextNumber(-1, 1), 0.12)
			)
			p(
				"Mushroom stem",
				x + s * 1.3,
				0.75,
				z + 1.4,
				0.18,
				0.5,
				0.18,
				pale,
				Enum.Material.SmoothPlastic,
				false
			)
			p(
				"Woodland mushroom cap",
				x + s * 1.3,
				1.03,
				z + 1.4,
				0.68,
				0.32,
				0.68,
				Color3.fromRGB(125, 79, 68),
				Enum.Material.SmoothPlastic,
				false,
				nil,
				Enum.PartType.Ball
			)
		end
		for _, z in { 15, -24 } do
			local x = s * 9
			p("Rune stone foundation", x, 0.9, z, 2.5, 0.8, 2.5, dark, rock, true)
			local crystal = p(
				"Carved violet memorial crystal",
				x,
				2.5,
				z,
				1.0,
				2.4,
				1.0,
				purple,
				Enum.Material.Neon,
				false,
				CFrame.Angles(0, math.pi / 4, 0)
			)
			light(crystal, purple, 18, 0.9)
		end
	end
	-- Low mist emitters use a built-in texture; no external asset IDs or server update loop.
	for _, x in { -44, 44 } do
		local host =
			p("Low cemetery mist anchor", x, 1.1, -10, 1, 1, 1, stone, Enum.Material.SmoothPlastic, false)
		host.Transparency = 1
		local mist = Instance.new("ParticleEmitter")
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.Color = ColorSequence.new(Color3.fromRGB(183, 180, 192))
		mist.Size = NumberSequence.new(8, 15)
		mist.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.35, 0.88),
			NumberSequenceKeypoint.new(1, 1),
		})
		mist.Rate, mist.Lifetime, mist.Speed = 2, NumberRange.new(4, 7), NumberRange.new(0.3, 0.7)
		mist.SpreadAngle = Vector2.new(20, 20)
		mist.Parent = host
	end
	-- [Origins19.0-A2] Repeated architectural profiles instead of one flat facade.
	for _, side in { -1, 1 } do
		local x = side * 30
		-- An inset entry framed by carved columns, bases and an archivolt.
		for _, edge in { -1, 1 } do
			local xx = x + edge * 4.25
			p("Carved mausoleum column base", xx, 1.63, -47.65, 1.75, 0.42, 1.65, pale, limestone, true)
			p("Mausoleum fluted column", xx, 4.95, -47.65, 0.78, 6.2, 0.78, pale, limestone, false)
			p("Mausoleum capital", xx, 8.18, -47.65, 1.55, 0.58, 1.55, pale, limestone, false)
			for i = 1, 3 do
				p(
					"Vertical column flute",
					xx + (i - 2) * 0.23,
					4.95,
					-47.22,
					0.075,
					5.8,
					0.075,
					dark,
					limestone,
					false
				)
			end
		end
		-- Relief mouldings remain outside the existing clear doorway.
		for _, y in { 2.25, 7.9, 10.62 } do
			for _, edge in { -1, 1 } do
				p(
					"Projecting ashlar facade course",
					x + edge * 5.85,
					y,
					-48.08,
					4.25,
					0.3,
					0.42,
					pale,
					limestone,
					false
				)
			end
		end
		p("Mausoleum carved pediment base", x, 11.5, -48.0, 14, 0.42, 1.15, pale, limestone, false)
		for j = 1, 8 do
			local course = 3.4 / 8
			local width = 14 * (1 - j / 9)
			p(
				"Solid pediment infill",
				x,
				11.71 + (j - 0.5) * course,
				-48.1,
				width,
				course,
				0.92,
				stone,
				limestone,
				false
			)
		end
		for _, edge in { -1, 1 } do
			beam(
				"Sloping pediment molding",
				Vector3.new(x + edge * 7, 11.55, -47.8),
				Vector3.new(x, 15.1, -47.8),
				0.62,
				pale,
				limestone,
				false
			)
		end
		p("Gable memorial cross", x, 13.65, -47.48, 0.46, 2.2, 0.42, pale, limestone, false)
		p("Gable cross arms", x, 13.98, -47.48, 1.7, 0.42, 0.42, pale, limestone, false)
		-- Sidewall base and cornice give depth to the silhouette without blocking entry.
		for _, edge in { -1, 1 } do
			p(
				"Mausoleum side plinth molding",
				x + edge * 9.05,
				1.65,
				-56,
				0.42,
				0.55,
				13.4,
				dark,
				rock,
				false
			)
			p(
				"Mausoleum side cornice molding",
				x + edge * 9.05,
				9.8,
				-56,
				0.42,
				0.48,
				13.4,
				pale,
				limestone,
				false
			)
		end
		-- Broken benches at the side of the forecourt, clear of guardians and paving.
		local bx = side * 40
		p("Memorial bench seat", bx, 2.12, 50, 5.2, 0.38, 1.6, pale, limestone, true)
		for _, edge in { -1, 1 } do
			p("Bench carved stone foot", bx + edge * 1.8, 1.21, 50, 0.75, 1.42, 1.4, stone, limestone, true)
		end
		-- Recessed dark seams and irregular curb stones are shallow, not colliders.
		for j = 0, 24 do
			local zz = -58 + j * 4.9
			local width = 0.65 + 0.13 * math.sin(j * 1.7)
			p(
				"Worn processional border stone",
				side * 4.48,
				0.805,
				zz,
				width,
				0.05,
				4.65,
				pale:Lerp(stone, (j % 4) * 0.13),
				limestone,
				false
			)
		end
		-- Grounded, small plant groups in the perimeter belt rather than the paths.
		for j = 1, 6 do
			local zz = -45 + j * 13.2
			local xx = side * 61.8
			Scenery.flowers(parent, origin + Vector3.new(xx, grade, zz), 190200 + j + (side + 1) * 10)
			p(
				"Damp mossy fieldstone",
				xx + side * 0.65,
				0.74,
				zz + 1.25,
				1.4,
				0.48,
				1.05,
				moss,
				rock,
				false,
				CFrame.Angles(0, j, 0),
				Enum.PartType.Ball
			)
		end
	end

	parent:SetAttribute("CemeteryRevision", "19.0-A2")
	parent:SetAttribute("GraveCount", graveCount)
	-- Verify structural route surfaces at runtime; these are not a substitute for actual traversal.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { parent }
	params.RespectCanCollide = true
	local samples, issues = 0, 0
	for z = -58, 66, 4 do
		samples += 1
		local hit = workspace:Raycast(origin + Vector3.new(0, 6, z), Vector3.new(0, -6, 0), params)
		if not hit or math.abs(hit.Position.Y - 0.78) > 0.16 then
			issues += 1
		end
	end
	parent:SetAttribute("RouteSamples", samples)
	parent:SetAttribute("RouteSurfaceIssues", issues)
	Crypt.build(parent)
	Landscape.build(parent)
	parent:SetAttribute("CryptRevision", "19.0-A3")
	-- [Origins19.0-A3] Existing cemetery revision retained for A2 asset compatibility.
	print(
		string.format(
			"[Origins19.0-A1] cemetery graves=%d central path surfaces=%d/%d",
			graveCount,
			samples - issues,
			samples
		)
	)
end
return Cemetery
