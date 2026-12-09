-- [Origins19.0-A3] Walk-in crypt north of the existing burial courts.
local Scenery = require(script.Parent.Scenery)
local Crypt = {}
local origin = Vector3.new(-650, 0, -1065)
local rock = Enum.Material.Cobblestone
local limestone = Enum.Material.Limestone
local stone = Color3.fromRGB(102, 106, 105)
local trim = Color3.fromRGB(156, 151, 137)
local dark = Color3.fromRGB(59, 64, 70)
local violet = Color3.fromRGB(160, 105, 239)
function Crypt.build(parent)
	local model = Instance.new("Model")
	model.Name, model.Parent = "Crypt of the Last Light", parent
	local function p(name, x, y, z, w, h, d, c, m, solid, rot: CFrame?)
		local obj = Scenery.part(
			model,
			name,
			Vector3.new(w, h, d),
			CFrame.new(origin + Vector3.new(x, y, z)) * (rot or CFrame.identity),
			c,
			m,
			solid
		)
		if not solid then
			obj.CastShadow = false
		end
		return obj
	end
	-- Excavation is aligned to the four-stud terrain voxel grid in world space.
	-- Leave the north curtain wall and existing burial courts untouched.
	local function excavate(x1, x2, y1, y2, z1, z2)
		local lo = origin + Vector3.new(x1, y1, z1)
		local hi = origin + Vector3.new(x2, y2, z2)
		local region = Region3.new(lo, hi):ExpandToGrid(4)
		workspace.Terrain:FillBlock(region.CFrame, region.Size, Enum.Material.Air)
	end
	excavate(-7, 7, -18, 4, -104, -76)
	excavate(-19, 19, -20, 4, -144, -104)
	-- Entrance landing extends the original central path beyond the rear wall.
	p("Crypt approach flagstones", 0, -1.61, -68.5, 10, 4.78, 15, stone, rock, true)
	p("Approach excavation shoulder", 0, -0.3, -75.5, 20, 0.6, 1, stone, rock, true)
	local top, bottom, n, run = 0.78, -14, 28, 1
	for i = 1, n do
		local y = top + (bottom - top) * i / n
		p(
			"Descending crypt stair",
			0,
			(y - 17) / 2,
			-76 - (i - 0.5) * run,
			10,
			y + 17,
			run,
			stone:Lerp(trim, (i % 3) * 0.08),
			rock,
			true
		)
	end
	-- Side retaining walls and continuous parapets keep surface visitors out of the trench.
	for _, s in { -1, 1 } do
		p("Stair retaining masonry", s * 6, -7.0, -90, 2, 20, 28, stone, rock, true)
		p("Stair parapet coping", s * 6, 3.2, -90, 2.4, 0.4, 28, trim, limestone, true)
		for i = 1, 3 do
			local z = -76 - i * 7
			local y = top + (bottom - top) * i * 7 / n + 4
			p("Stair sconce wall bracket", s * 4.75, y, z, 0.5, 0.3, 0.65, stone, rock, false)
			local flame = p(
				"Stair sconce amber glass",
				s * 4.55,
				y + 0.45,
				z,
				0.45,
				0.6,
				0.45,
				Color3.fromRGB(255, 183, 104),
				Enum.Material.Neon,
				false
			)
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = flame.Color, 20, 1.3, false
			light.Parent = flame
		end
		p("Excavation shoulder coping", s * 8.5, -0.15, -89.5, 3.0, 0.9, 29, stone, rock, true)
		p("Underground chamber side wall", s * 18, -7, -124, 2, 14, 40, stone, rock, true)
	end
	p("Crypt floor", 0, -15, -124, 38, 2, 40, stone, rock, true)
	p("Crypt rear wall", 0, -7, -143, 36, 14, 2, stone, rock, true)
	for _, s in { -1, 1 } do
		p("Crypt entry wall wing", s * 12, -7, -105, 12, 14, 2, stone, rock, true)
	end
	p("Crypt doorway lintel", 0, -1.5, -105, 12, 3, 2, trim, limestone, true)
	p("Crypt roof structural slab", 0, -0.8, -125, 44, 2.2, 44, stone, rock, true)
	-- Buttressed, arched nave: all arches above a six-stud clear walking envelope.
	for _, z in { -110, -120, -130, -140 } do
		for _, s in { -1, 1 } do
			p("Crypt column plinth", s * 12, -13.5, z, 3.0, 1, 3, trim, limestone, true)
			p("Crypt engaged column", s * 12, -9.5, z, 1.8, 7, 1.8, trim, limestone, true)
			p("Crypt capital", s * 12, -5.65, z, 2.7, 0.7, 2.7, trim, limestone, true)
		end
		-- Elliptical arch ribs: points and beams, no collision on ornament.
		for i = 1, 14 do
			local a = (i - 1) * math.pi / 14
			local b = i * math.pi / 14
			local v1 = Vector3.new(12 * math.cos(a), -5.3 + 3.35 * math.sin(a), z)
			local v2 = Vector3.new(12 * math.cos(b), -5.3 + 3.35 * math.sin(b), z)
			local q = Scenery.part(
				model,
				"Vault rib",
				Vector3.new(0.66, 0.8, (v2 - v1).Magnitude + 0.1),
				CFrame.lookAt(origin + (v1 + v2) / 2, origin + v2),
				trim,
				limestone,
				false
			)
			q.CastShadow = false
		end
	end
	-- Side burial niches leave the central aisle and column aisles open.
	for _, s in { -1, 1 } do
		for i = 1, 3 do
			local z = -115 - (i - 1) * 10
			local x = s * 15.1
			p("Crypt sarcophagus footing", x, -13.65, z, 4.1, 0.7, 6.0, dark, rock, true)
			p("Crypt carved sarcophagus", x, -12.6, z, 3.7, 1.4, 5.4, stone, limestone, true)
			p("Crypt lid molding", x, -11.7, z, 4.25, 0.4, 5.9, trim, limestone, true)
			p("Crypt lid ridge", x, -11.38, z, 2.6, 0.25, 5.1, trim, limestone, false)
		end
		for _, z in { -110, -125, -138 } do
			local x = s * 9
			p("Memorial light stone footing", x, -13.6, z, 2.3, 0.8, 2.3, stone, rock, true)
			p("Memorial light shaft", x, -12.0, z, 1, 2.4, 1, trim, limestone, true)
			local lamp = p(
				"Bound violet crystal",
				x,
				-10.0,
				z,
				0.9,
				1.6,
				0.9,
				violet,
				Enum.Material.Neon,
				false,
				CFrame.Angles(0, math.pi / 4, 0)
			)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = violet, 24, 1.6, false
			l.Parent = lamp
		end
		-- Distinct mausoleum furnishings: stone bench and candle shelf, clear of the doorway.
		local x = s * 30
		p("Mausoleum wall bench", x + 5.8, 2.05, -55, 1.8, 0.4, 4.8, trim, limestone, true)
		for _, edge in { -1, 1 } do
			p("Mausoleum bench foot", x + 5.8, 1.5, -55 + edge * 1.65, 1.4, 0.7, 0.65, stone, limestone, true)
		end
		p("Memorial shelf", x - 6.55, 3.7, -57, 2.6, 0.35, 3.4, trim, limestone, false)
		for _, edge in { -1, 1 } do
			p(
				"Shelf stone corbel",
				x - 7.0,
				3.25,
				-57 + edge * 1.15,
				1.2,
				0.65,
				0.55,
				stone,
				limestone,
				false
			)
		end
		local candle = p(
			"Mausoleum vigil flame",
			x - 5.8,
			4.12,
			-57,
			0.25,
			0.48,
			0.25,
			Color3.fromRGB(255, 185, 105),
			Enum.Material.Neon,
			false
		)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = candle.Color, 12, 0.8, false
		l.Parent = candle
	end
	-- Surface roof memorial marks the underground destination without a floating portal.
	p("Crypt memorial pedestal", 0, 1.15, -136, 7, 1.7, 5, stone, rock, true)
	p("Crypt memorial upright", 0, 3.8, -136, 0.8, 3.6, 0.8, trim, limestone, true)
	p("Crypt memorial arms", 0, 4.4, -136, 3.1, 0.65, 0.8, trim, limestone, true)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model, workspace.Terrain }
	params.RespectCanCollide = true
	local issues = 0
	for i = 1, n do
		local y = top + (bottom - top) * i / n
		local pos = origin + Vector3.new(0, y, -76 - (i - 0.5) * run)
		local hit = workspace:Raycast(pos + Vector3.new(0, 0.25, 0), Vector3.new(0, -0.5, 0), params)
		if not hit or math.abs(hit.Position.Y - pos.Y) > 0.12 then
			issues += 1
		end
	end
	for z = -108, -140, -4 do
		local pos = origin + Vector3.new(0, bottom, z)
		local hit = workspace:Raycast(pos + Vector3.new(0, 0.25, 0), Vector3.new(0, -0.5, 0), params)
		if not hit or math.abs(hit.Position.Y - pos.Y) > 0.12 then
			issues += 1
		end
	end
	model:SetAttribute("CryptRouteSurfaceIssues", issues)
	print(string.format("[Origins19.0-A3] Crypt surface issues: %d; playtest descent and return", issues))
end
return Crypt
