-- [Origins19.0-A1]

-- [Origins19.0] Standalone architectural development build. No gameplay state is moved.
local Kingdom = {}
local OriginsChurch = require(script.Parent.OriginsChurch)
local Cemetery = require(script.Parent.LastLightCemetery)
local CemeteryLandscape = require(script.Parent.LastLightLandscape)
local Scenery = require(script.Parent.Scenery)
local terrain = workspace.Terrain
local stone = Color3.fromRGB(99, 91, 91)
local dark = Color3.fromRGB(64, 58, 68)
local trim = Color3.fromRGB(139, 125, 115)
local oak = Color3.fromRGB(63, 41, 39)
local plaster = Color3.fromRGB(167, 149, 122)
local slate = Color3.fromRGB(53, 55, 71)
local straw = Color3.fromRGB(126, 97, 61)
local moss = Color3.fromRGB(61, 77, 51)
local glow = Color3.fromRGB(167, 89, 240)
local rock = Enum.Material.Cobblestone
local wood = Enum.Material.WoodPlanks
local function group(parent, name)
	local f = Instance.new("Folder")
	f.Name, f.Parent = name, parent
	return f
end
local function part(parent, name, cf, size, color, material, solid)
	assert(size.X > 0 and size.Y > 0 and size.Z > 0, name)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, solid, solid, false
	p.CastShadow = solid
	p.Color, p.Material = color, material
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function emitLight(host, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = color, range, brightness, false
	light.Parent = host
	return light
end
local function localBuilder(parent, frame)
	local function box(name, x, y, z, w, h, d, color, material, solid, rotation: CFrame?)
		return part(
			parent,
			name,
			frame * CFrame.new(x, y, z) * (rotation or CFrame.identity),
			Vector3.new(w, h, d),
			color,
			material,
			solid
		)
	end
	local function beam(name, a, b, width, color, material, solid)
		local delta = b - a
		assert(delta.Magnitude > 0.01, name)
		local up = if math.abs(delta.Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
		return part(
			parent,
			name,
			frame * CFrame.lookAt((a + b) / 2, b, up),
			Vector3.new(width, width, delta.Magnitude),
			color,
			material,
			solid
		)
	end
	return box, beam
end
local function block(parent, name, x, y, z, w, h, d, color, mat, solid)
	return part(parent, name, CFrame.new(x, y, z), Vector3.new(w, h, d), color, mat, solid)
end
local function fill(x1, x2, z1, z2, y1, y2, material)
	-- Keep each native terrain operation small and aligned to the four-stud voxel grid.
	for x = x1, x2 - 1, 256 do
		for z = z1, z2 - 1, 256 do
			local xx, zz = math.min(x + 256, x2), math.min(z + 256, z2)
			terrain:FillBlock(
				CFrame.new((x + xx) / 2, (y1 + y2) / 2, (z + zz) / 2),
				Vector3.new(xx - x, y2 - y1, zz - z),
				material
			)
		end
		task.wait()
	end
end
local function stair(box, name, x, z, direction, length, rise, width, base)
	local n = math.ceil(rise / 0.65)
	local tread = length / n
	for i = 1, n do
		local h = rise * i / n
		box(
			name,
			x,
			base + h / 2,
			z + direction * (i - 0.5) * tread,
			width,
			h,
			tread + 0.025,
			stone,
			rock,
			true
		)
	end
end
local function roof(box, beam, w, d, eave, rise, damage, kind)
	local span = d / 2 + 1.3
	local angle = math.atan(rise / (d / 2))
	local thick = if kind == 1 then 1.3 else 0.58
	local shade = if kind == 1 then straw else slate
	local mat = if kind == 1 then Enum.Material.Grass else Enum.Material.Slate
	local width = w + 2.6
	local len = span / math.cos(angle)
	local ridge = eave + rise
	for _, side in { -1, 1 } do
		local cy = ridge - span * math.tan(angle) / 2
		if damage == 1 or side == -1 then
			box(
				"Pitched roof",
				0,
				cy,
				side * span / 2,
				width,
				thick,
				len,
				shade,
				mat,
				true,
				CFrame.Angles(side * angle, 0, 0)
			)
			-- Broad overlapping courses change the roof silhouette without individual tile instances.
			for j = 1, 5 do
				local z = span * (j - 0.5) / 5
				box(
					"Weathered roof course",
					0,
					ridge - z * math.tan(angle) + thick * 0.53,
					side * z,
					width,
					0.24,
					len / 5 + 0.22,
					shade:Lerp(dark, j * 0.028),
					mat,
					false,
					CFrame.Angles(side * angle, 0, 0)
				)
			end
		else
			for _, x in { -width * 0.34, width * 0.34 } do
				box(
					"Surviving roof section",
					x,
					cy,
					side * span / 2,
					width * 0.32,
					thick,
					len,
					shade,
					mat,
					true,
					CFrame.Angles(side * angle, 0, 0)
				)
			end
			for x = -w / 2 + 2, w / 2 - 2, 5 do
				beam(
					"Exposed rafter",
					Vector3.new(x, ridge, 0),
					Vector3.new(x, eave, side * d / 2),
					0.48,
					oak,
					wood,
					false
				)
			end
		end
		-- Stepped masonry gables close the ends beneath the sloped roof.
		for j = 1, 8 do
			local h = rise / 8
			local hz = d / 2 * (1 - j / 8)
			if hz > 0.1 then
				box(
					"Gable infill",
					side * w / 2,
					eave + (j - 0.5) * h,
					0,
					0.75,
					h,
					2 * hz,
					if kind == 3 then stone else plaster,
					if kind == 3 then rock else Enum.Material.Plaster,
					true
				)
			end
		end
	end
	box(
		"Ridge cap",
		0,
		ridge + 0.14,
		0,
		width,
		thick + 0.15,
		if kind == 1 then 1.9 else 0.8,
		shade,
		mat,
		true
	)
end
local function dwelling(parent, name, x, z, yaw, kind, damage, seed, use)
	local model = Instance.new("Model")
	model.Name, model.Parent = name, parent
	local box, beam = localBuilder(model, CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0))
	local rng = Random.new(seed)
	local w = ({ 22, 32, 42 })[kind] + (seed % 3) * 2
	local d = ({ 23, 27, 34 })[kind]
	local a, b = w / 2, d / 2
	local upper = kind ~= 1 and damage ~= 3
	local h = if kind == 1 then 10 else 13
	local eave = if upper then h + 12 else h
	local rise = ({ 10, 17, 20 })[kind]
	local front = -b + (if kind == 2 and upper then 3 else 0)
	local wall = if kind == 3
		then stone:Lerp(trim, rng:NextNumber(0, 0.18))
		else plaster:Lerp(trim, rng:NextNumber(0, 0.25))
	local mat = if kind == 3 then rock else Enum.Material.Plaster
	box("Masonry foundation", 0, -0.8, 0, w, 2.6, d, stone, rock, true)
	box(
		"Raised floor",
		0,
		0.65,
		0,
		w - 0.8,
		0.3,
		d - 0.8,
		if kind == 3 then trim else oak,
		if kind == 3 then rock else wood,
		true
	)
	box("Entry step", 0, 0.2, -b - 0.8, 6, 0.4, 1.6, trim, rock, true)
	box("Threshold", 0, 0.4, -b + 0.2, 6, 0.8, 1.0, trim, rock, true)
	local function wallSpan(x1, x2, y1, y2, zz, opening)
		local mid = (x1 + x2) / 2
		local half = if opening == "door" then 2.5 else math.min(2.5, (x2 - x1) * 0.24)
		local bottom = if opening == "door" then y1 else y1 + 3.0
		local top = if opening == "door" then y1 + 8.2 else math.min(y1 + 7, y2 - 0.5)
		if top <= bottom or x2 - x1 <= half * 2 + 0.3 then
			box("Wall remnant", mid, (y1 + y2) / 2, zz, x2 - x1, y2 - y1, 0.8, wall, mat, true)
			return
		end
		for _, s in { -1, 1 } do
			local lo, hi = if s == -1 then x1 else mid + half, if s == -1 then mid - half else x2
			box("Wall jamb", (lo + hi) / 2, (y1 + y2) / 2, zz, hi - lo, y2 - y1, 0.8, wall, mat, true)
			box(
				"Opening frame",
				mid + s * (half + 0.16),
				(bottom + top) / 2,
				zz - 0.48,
				0.32,
				top - bottom,
				0.32,
				if kind == 3 then trim else oak,
				if kind == 3 then rock else wood,
				false
			)
		end
		box("Wall lintel", mid, (top + y2) / 2, zz, half * 2, y2 - top, 0.8, wall, mat, true)
		if bottom > y1 then
			box("Window base", mid, (bottom + y1) / 2, zz, half * 2, bottom - y1, 0.8, wall, mat, true)
			box("Window sill", mid, bottom, zz - 0.2, half * 2 + 0.5, 0.35, 1.25, trim, rock, false)
			box("Window mullion", mid, (bottom + top) / 2, zz, 0.18, top - bottom, 0.25, oak, wood, false)
		end
		box(
			"Opening lintel",
			mid,
			top + 0.16,
			zz - 0.48,
			half * 2 + 0.7,
			0.32,
			0.32,
			if kind == 3 then trim else oak,
			if kind == 3 then rock else wood,
			false
		)
	end
	if damage == 3 then
		-- Open ruins retain a walkable entrance and no suspended floor or roof.
		for _, s in { -1, 1 } do
			for j = 1, 4 do
				local len = d / 4
				local height = 2 + rng:NextInteger(0, 7)
				box(
					"Broken side wall",
					s * (a - 0.4),
					0.8 + height / 2,
					-b + (j - 0.5) * len,
					0.8,
					height,
					len,
					wall,
					mat,
					true
				)
			end
		end
		box("Collapsed rear wall", -a / 3, 3, b - 0.4, w * 0.6, 4.4, 0.8, wall, mat, true)
		for _, s in { -1, 1 } do
			box("Broken doorway wing", s * (a + 3) / 2, 2.8, -b, (a - 3), 4, 0.8, wall, mat, true)
			for j = 1, 4 do
				box(
					"Fallen masonry",
					s * (a - 2),
					1.15,
					-b + 2 + j * 3,
					1.6,
					0.7,
					1.25,
					stone,
					rock,
					false,
					CFrame.Angles(0, rng:NextNumber(-1, 1), 0)
				)
			end
		end
		beam(
			"Fallen roof timber",
			Vector3.new(-a + 2, 1.2, -b + 3),
			Vector3.new(-a + 4, 1.2, 2),
			0.75,
			oak,
			wood,
			false
		)
	else
		wallSpan(-3, 3, 0.8, eave, front, "door")
		if kind == 2 then
			for _, s in { -1, 1 } do
				local lo, hi = if s < 0 then -a else 3, if s < 0 then -3 else a
				wallSpan(lo, hi, 0.8, h, front, "window")
				wallSpan(lo, hi, h, eave, -b, "window")
				box("Jetty return", s * 3, h + 6, -b + 1.5, 0.65, 12, 3, wall, mat, true)
				box(
					"Projecting oak jetty",
					(lo + hi) / 2,
					h - 0.3,
					-b + 1.5,
					hi - lo,
					0.6,
					3.8,
					oak,
					wood,
					true
				)
				for _, xx in { lo + 0.7, hi - 0.7 } do
					beam(
						"Load bearing jetty brace",
						Vector3.new(xx, h - 3, front),
						Vector3.new(xx, h - 0.25, -b),
						0.45,
						oak,
						wood,
						true
					)
				end
			end
			box("Flying plate", 0, eave - 0.35, -b, w, 0.7, 0.7, oak, wood, true)
		else
			if upper then
				wallSpan(-a, -3, 0.8, h, front, "window")
				wallSpan(3, a, 0.8, h, front, "window")
				wallSpan(-a, -3, h, eave, front, "window")
				wallSpan(3, a, h, eave, front, "window")
			else
				wallSpan(-a, -3, 0.8, eave, front, "window")
				wallSpan(3, a, 0.8, eave, front, "window")
			end
		end
		for _, s in { -1, 1 } do
			local lo, hi = if s < 0 then -a else 0, if s < 0 then 0 else a
			if upper then
				wallSpan(lo, hi, 0.8, h, b - 0.4, "window")
				wallSpan(lo, hi, h, eave, b - 0.4, "window")
			else
				wallSpan(lo, hi, 0.8, eave, b - 0.4, "window")
			end
		end
		for _, s in { -1, 1 } do
			box("End wall", s * (a - 0.4), (eave + 0.8) / 2, 0, 0.8, eave - 0.8, d, wall, mat, true)
			if kind == 3 then
				for _, zz in { -b + 3, b - 3 } do
					box("Stone buttress", s * (a + 0.7), 4.8, zz, 1.4, 9.6, 2.8, stone, rock, true)
					box("Buttress coping", s * (a + 0.55), 9.8, zz, 1.65, 0.4, 3.1, trim, rock, true)
				end
			else
				for _, zz in { -b + 0.6, 0, b - 0.6 } do
					box(
						"End timber post",
						s * (a + 0.03),
						eave / 2 + 0.4,
						zz,
						0.36,
						eave - 0.8,
						0.46,
						oak,
						wood,
						false
					)
				end
				beam(
					"Side diagonal timber",
					Vector3.new(s * (a + 0.05), 1, -b + 1),
					Vector3.new(s * (a + 0.05), h - 0.6, -1),
					0.32,
					oak,
					wood,
					false
				)
			end
		end
		if kind ~= 3 then
			for _, s in { -1, 1 } do
				for _, xx in { s * 3.3, s * (a - 0.5) } do
					box(
						"Facade oak upright",
						xx,
						(h + 0.8) / 2,
						front - 0.48,
						0.46,
						h - 0.8,
						0.35,
						oak,
						wood,
						false
					)
				end
				beam(
					"Facade knee brace",
					Vector3.new(s * (a - 0.7), h - 3, front - 0.5),
					Vector3.new(s * (a - 3.2), h - 0.4, front - 0.5),
					0.38,
					oak,
					wood,
					false
				)
			end
			box("Front wall plate", 0, h - 0.4, front - 0.5, w, 0.5, 0.4, oak, wood, false)
		end
		if upper then
			-- Loft occupies the left bay; straight stair has an open arrival at its rear landing.
			local sw = 4.2
			local sx = -a + 3
			local start = -b + 3.5
			local finish = b - 4.0
			local run = (finish - start) / math.ceil((h - 0.8) / 0.65)
			local n = math.ceil((h - 0.8) / 0.65)
			for i = 1, n do
				local top = 0.8 + (h - 0.8) * i / n
				box(
					"Loft stair tread",
					sx,
					top - 0.25,
					start + (i - 0.5) * run,
					sw,
					0.5,
					run + 0.025,
					oak,
					wood,
					true
				)
			end
			beam(
				"Stair stringer",
				Vector3.new(sx - 1.5, 0.55, start),
				Vector3.new(sx - 1.5, h - 0.25, finish),
				0.45,
				oak,
				wood,
				true
			)
			beam(
				"Stair stringer",
				Vector3.new(sx + 1.5, 0.55, start),
				Vector3.new(sx + 1.5, h - 0.25, finish),
				0.45,
				oak,
				wood,
				true
			)
			local edge = sx + sw / 2 + 0.25
			local endX = if kind == 2 then -3.4 else a - 0.6
			box("Loft main floor", (edge + endX) / 2, h - 0.3, 0, endX - edge, 0.6, d - 1.1, oak, wood, true)
			box(
				"Stair arrival landing",
				sx,
				h - 0.3,
				(finish + b - 0.55) / 2,
				sw + 0.4,
				0.6,
				b - 0.55 - finish,
				oak,
				wood,
				true
			)
			beam(
				"Stairwell rail",
				Vector3.new(edge, h + 1.8, -b + 0.65),
				Vector3.new(edge, h + 1.8, finish - 0.35),
				0.3,
				oak,
				wood,
				true
			)
			for zz = -b + 1, finish - 0.6, 4 do
				box("Rail post", edge, h + 0.9, zz, 0.23, 1.8, 0.23, oak, wood, true)
			end
			if kind == 2 then
				beam(
					"Open hall rail",
					Vector3.new(endX, h + 1.8, -b + 0.65),
					Vector3.new(endX, h + 1.8, b - 0.65),
					0.32,
					oak,
					wood,
					true
				)
				for zz = -b + 1, b - 1, 4 do
					box("Hall gallery post", endX, h + 0.9, zz, 0.25, 1.8, 0.25, oak, wood, true)
				end
			end
			for _, zz in { -b + 1, b - 1 } do
				box("Loft bearing post", endX - 0.4, (h + 0.8) / 2, zz, 0.6, h - 0.8, 0.6, oak, wood, true)
			end
			box(
				"Loft bed",
				(edge + endX) / 2,
				h + 0.5,
				b - 2.5,
				math.min(3, endX - edge - 0.2),
				1,
				3.2,
				oak,
				wood,
				false
			)
		end
		roof(box, beam, w, d, eave, rise, damage, kind)
		local cx = a - 3
		box("Stone chimney", cx, (eave + rise + 2) / 2, b - 2.4, 2.5, eave + rise + 2, 2.5, stone, rock, true)
		box("Chimney coping", cx, eave + rise + 2.2, b - 2.4, 3.2, 0.45, 3.2, trim, rock, true)
		box("Hearth", cx, 1.2, b - 4, 3.2, 0.8, 2.0, trim, rock, true)
		-- Actual warm light attached to a wall-mounted iron support beside the hearth.
		box("Hearth sconce support", cx - 1.8, 4.4, b - 1.1, 0.5, 0.4, 1.0, dark, Enum.Material.Metal, false)
		local ember = box(
			"Hearth ember light",
			cx - 1.8,
			4.7,
			b - 1.55,
			0.48,
			0.48,
			0.48,
			Color3.fromRGB(255, 170, 85),
			Enum.Material.Neon,
			false
		)
		emitLight(ember, ember.Color, 15, 1.1)
		if use == "Residence" then
			if kind == 1 then
				box("Cottage sleeping pallet", a - 2.4, 1.05, -b + 4.7, 2.8, 0.5, 4.8, oak, wood, false)
				box(
					"Worn wool blanket",
					a - 2.4,
					1.36,
					-b + 4.7,
					2.5,
					0.15,
					4,
					Color3.fromRGB(116, 103, 83),
					Enum.Material.Fabric,
					false
				)
				box("Cottage wall shelf", a - 0.8, 3.1, 0.5, 1, 0.25, 3, oak, wood, false)
				for j = 1, 3 do
					local pot = box(
						"Earthenware jar",
						a - 0.8,
						3.55,
						j - 1.5,
						0.65,
						0.65,
						0.65,
						Color3.fromRGB(141, 94, 70),
						Enum.Material.Slate,
						false
					)
					pot.Shape = Enum.PartType.Ball
				end
			elseif kind == 2 then
				box("Wealden hall trestle table", 3.9, 2.75, 0, 2.5, 0.32, 6.5, oak, wood, false)
				for _, zz in { -2.4, 2.4 } do
					box("Trestle support", 3.9, 1.72, zz, 1.9, 1.72, 0.38, oak, wood, false)
				end
				box("Hall bench", 6.1, 1.5, 0, 0.95, 0.32, 6.2, oak, wood, false)
				for _, zz in { -2.4, 2.4 } do
					box("Bench leg", 6.1, 1.1, zz, 0.35, 0.6, 0.35, oak, wood, false)
				end
				box("Hall chest", a - 2.2, 1.45, -b + 5, 2.2, 1.3, 3.2, oak, wood, false)
			else
				box(
					"Manor woven carpet",
					0,
					0.835,
					-b + 7,
					3.6,
					0.07,
					8,
					Color3.fromRGB(102, 44, 58),
					Enum.Material.Fabric,
					false
				)
				box("Manor side chamber partition", a - 7, 4.2, -b + 4, 0.7, 6.8, 7.2, stone, rock, true)
				box("Manor bed base", a - 3.8, 1.3, -b + 5, 3.4, 1, 5.6, oak, wood, false)
				box(
					"Manor bedding",
					a - 3.8,
					1.9,
					-b + 5,
					3.15,
					0.24,
					5.2,
					Color3.fromRGB(132, 106, 112),
					Enum.Material.Fabric,
					false
				)
				box("Manor bed headboard", a - 3.8, 2.45, -b + 2.35, 3.5, 2.3, 0.3, oak, wood, false)
				for j = 1, 3 do
					box("Manor cabinet shelf", a - 0.85, 1.3 + j * 1.35, 2, 1.3, 0.25, 4.8, oak, wood, false)
				end
			end
		elseif use == "Warehouse" then
			for j = 1, 4 do
				box("Abandoned cargo crate", a - 3, 1.75, -b + 4 + j * 3.2, 2.3, 1.9, 2.5, oak, wood, false)
			end
		elseif use == "Forge" then
			box("Anvil base", a - 4, 1.4, 0, 2.1, 1.2, 2.1, oak, wood, true)
			box("Cold anvil", a - 4, 2.25, 0, 3.0, 0.6, 1.25, dark, Enum.Material.Metal, false)
		elseif use == "Tavern" then
			box("Long tavern counter", a - 3, 2.2, 0, 2.0, 2.8, 9, oak, wood, true)
			box("Long bench", 3.5, 1.5, 0, 1.1, 1.4, 5, oak, wood, false)
		elseif use == "Bakery" then
			box("Stone bake oven", a - 4, 2.6, 1, 4, 3.6, 3, stone, rock, true)
			box("Baker workbench", a - 4, 2.2, -3, 3.2, 2.8, 2, oak, wood, false)
		elseif use == "Merchant" then
			for i = 1, 3 do
				box("Empty merchant shelf", a - 1.3, 1.5 + i * 1.4, 0, 1.2, 0.24, 7, oak, wood, false)
			end
		elseif use == "Apothecary" then
			box("Herbalist counter", a - 3, 2.3, 0, 2.2, 3, 7, oak, wood, true)
			for j = 1, 4 do
				box(
					"Empty clay vessel",
					a - 3,
					4.0,
					-2.5 + j,
					0.65,
					0.5,
					0.65,
					trim,
					Enum.Material.Slate,
					false
				)
			end
		else
			box("Abandoned table", 3.8, 2.7, 1.5, 2.6, 0.3, 3.0, oak, wood, false)
			for _, s in { -1, 1 } do
				box("Table leg", 3.8 + s * 0.9, 1.7, 1.5, 0.25, 1.8, 0.3, oak, wood, false)
			end
			box("Storage chest", a - 3, 1.45, 0, 1.5, 1.3, 2.1, oak, wood, false)
		end
	end
	for _, s in { -1, 1 } do
		for j = 1, 3 do
			box(
				"Damp foundation stain",
				s * (a + 0.025),
				0.4,
				-b + 3 + j * (d - 6) / 4,
				0.06,
				0.6,
				2.3,
				moss,
				Enum.Material.Ground,
				false
			)
		end
	end
	model:SetAttribute("Architecture", ({ "Cottage", "Wealden", "Manor" })[kind])
	model:SetAttribute("Damage", damage)
end
local function bridge(parent, frame)
	local box = localBuilder(parent, frame)
	-- Local radial axis Z. Water begins at -72, ends at +72; deck reaches 24 into both banks.
	box("High stone bridge deck", 0, 22.5, 0, 30, 3, 192, trim, rock, true)
	for _, x in { -14.1, 14.1 } do
		box("Bridge parapet", x, 25.5, 0, 1.8, 3, 192, stone, rock, true)
	end
	for _, z in { -88, -48, 0, 48, 88 } do
		box("Deep bridge pier", 0, -2, z, 30, 48, 8, stone, rock, true)
		box("Pier capital", 0, 17.5, z, 34, 4, 12, trim, rock, true)
	end
	-- Four arch bays: masonry fills above a semicircular opening, never a solid wall across it.
	for _, center in { -68, -24, 24, 68 } do
		local radius = if math.abs(center) > 50 then 16 else 20
		local dx = radius / 6
		for i = -6, 5 do
			local z = (i + 0.5) * dx
			local bottom = 2 + math.sqrt(math.max(0, radius ^ 2 - (math.abs(z) - dx / 2) ^ 2)) * 0.78
			for _, x in { -12, 12 } do
				box(
					"Arch spandrel",
					x,
					(bottom + 21) / 2,
					center + z,
					4.5,
					21 - bottom,
					dx + 0.04,
					stone,
					rock,
					true
				)
			end
		end
	end
	stair(box, "Inner bridge approach", 0, -192, 1, 96, 24, 26, 0)
	stair(box, "Outer bridge approach", 0, 192, -1, 96, 24, 26, 0)
	for _, x in { -14.1, 14.1 } do
		for _, z in { -72, -24, 24, 72 } do
			box("Bridge lantern stone pedestal", x, 27.5, z, 1.4, 1, 1.4, trim, rock, true)
			box("Bridge lantern iron post", x, 29.5, z, 0.45, 3, 0.45, dark, Enum.Material.Metal, false)
			local flame = box(
				"Bridge lantern flame",
				x,
				31.2,
				z,
				0.8,
				0.8,
				0.8,
				Color3.fromRGB(255, 180, 92),
				Enum.Material.Neon,
				false
			)
			emitLight(flame, flame.Color, 25, 1.6)
			box("Bridge lantern cap", x, 31.75, z, 1.2, 0.25, 1.2, dark, Enum.Material.Metal, false)
		end
	end
end
local function wall(parent, frame, length)
	local box, beam = localBuilder(parent, frame)
	local inside = if frame.Position.X + frame.Position.Z > 0 then -1 else 1
	local span = (length - 34) / 2
	local deckY = 96
	for _, s in { -1, 1 } do
		box("Massive curtain masonry", s * (17 + span / 2), 47, 0, span, 98, 14, stone, rock, true)
		-- Outer battlements leave a continuous 10-stud-wide wall walk.
		for j = 1, math.floor(span / 18) do
			local x = s * (17 + (j - 0.5) * span / math.floor(span / 18))
			box("Weathered merlon", x, 98.1, -inside * 5.8, 8, 4.2, 2.4, trim, rock, true)
		end
		for j = 1, math.floor(span / 45) do
			local x = s * (17 + (j - 0.5) * span / math.floor(span / 45))
			box("Curtain buttress", x, 29, -inside * 9, 9, 58, 7, dark, rock, true)
		end
		box(
			"Curtain outer parapet",
			s * (17 + span / 2),
			97.05,
			-inside * 5.8,
			span,
			2.1,
			1.5,
			stone,
			rock,
			true
		)
		-- Two inner guards leave a six-stud stair arrival opening centered at x=67.
		box(
			"Curtain inner parapet",
			s * (17 + 64) / 2,
			97.05,
			inside * 5.8,
			64 - 17,
			2.1,
			1.5,
			stone,
			rock,
			true
		)
		box(
			"Curtain inner parapet",
			s * (70 + length / 2) / 2,
			97.05,
			inside * 5.8,
			length / 2 - 70,
			2.1,
			1.5,
			stone,
			rock,
			true
		)
		box("Gate tower", s * 34, 56, 0, 25, 116, 30, stone, rock, true)
		box("Tower cornice", s * 34, 114, 0, 29, 4, 34, trim, rock, true)
		for _, xx in { -1, 1 } do
			box("Tower battlement", s * 34 + xx * 10, 119, 0, 8, 6, 31, stone, rock, true)
		end
		-- Supported straight flight parallel to wall: 192 half-stud risers over 200 studs.
		-- The inner wall is not crossed until the top landing.
		local z = inside * 18
		local run = 200 / 192
		for i = 1, 192 do
			local h = i * 0.5
			local x = s * (270 - (i - 0.5) * run)
			box("Accessible curtain stair tread", x, h / 2, z, run + 0.025, h, 10, stone, rock, true)
		end
		box("Curtain stair landing support", s * 67, 47, z, 6, 94, 10, stone, rock, true)
		box("Curtain stair landing", s * 67, deckY - 1, z, 6, 2, 10, trim, rock, true)
		box("Curtain access bridge", s * 67, deckY - 1, inside * 9.0, 6, 2, 18, trim, rock, true)
		-- The connector reaches the wall walk through the intentional parapet opening.
		for _, edge in { -1, 1 } do
			local zz = z + edge * 4.8
			beam(
				"Supported stair handrail",
				Vector3.new(s * 270, 2, zz),
				Vector3.new(s * 70, 98, zz),
				0.42,
				oak,
				wood,
				true
			)
			for j = 0, 12 do
				local t = j / 12
				box(
					"Stair guard post",
					s * (270 - t * 200),
					2 + t * 96 - 0.7,
					zz,
					0.42,
					1.4,
					0.42,
					oak,
					wood,
					true
				)
			end
		end
		for _, x in { 64.3, 69.7 } do
			box("Landing bridge parapet", s * x, 97.1, inside * 9, 0.6, 2.2, 8, stone, rock, true)
		end
		box("Landing outer guard", s * 67, 97.1, inside * 22.7, 6, 2.2, 0.6, stone, rock, true)
		box("Landing end guard", s * 64.3, 97.1, inside * 18, 0.6, 2.2, 10, stone, rock, true)
		-- Separate terminal guard avoids walking into the solid gatehouse placeholder.
		box("Wall walk end guard", s * 47.1, 97.2, 0, 0.7, 2.4, 10, stone, rock, true)
	end
	box("High gate lintel", 0, 78, 0, 34, 36, 14, stone, rock, true)
	for j = 0, 6 do
		local x = (j - 3) * 4.8
		local height = 48 + math.sqrt(math.max(0, 16 ^ 2 - x ^ 2)) * 0.55
		box("Gate arch masonry", x, (height + 60) / 2, 0, 4.85, 60 - height, 14, trim, rock, true)
	end
end
local function church(parent)
	-- [Origins19.0-restoration] Reuse the original detailed church, including
	-- OriginsSanctuary's hollow bourdon bell, stairs, pews and Seraph sculpture.
	local model = Instance.new("Model")
	model.Name, model.Parent = "Restored Church of Origins", parent
	local origin = Vector3.new(-470, 0, -1060)
	-- Church.build excavates its original-size terrain volume at this offset.
	-- Put the foundation back after its terrain cut, then move the completed model.
	OriginsChurch.build(model, origin)
	model.WorldPivot = CFrame.identity
	model:ScaleTo(1.5)
	model:PivotTo(CFrame.new(origin + Vector3.new(0, 0.5, 0)))
	local box = localBuilder(parent, CFrame.new(origin))
	box("Supported church precinct plinth", -12, -1.4, -29, 112, 4.0, 130, stone, rock, true)
	-- Floor top from original nave: 0.57*1.5+0.5 = 1.355.
	box("Church entrance stair lower", 0, 0.3, 38, 14, 0.6, 2.5, trim, rock, true)
	box("Church entrance stair upper", 0, 0.6, 35.5, 14, 1.2, 2.5, trim, rock, true)
	box("Church entry landing", 0, 0.62, 29, 14, 1.24, 10.5, trim, rock, true)
	box("Church approach flagstones", 0, 0.3, 67, 12, 0.6, 56, trim, rock, true)
	model:SetAttribute("RestoredOriginalBourdon", true)
end
local function cemetery(parent)
	Cemetery.build(parent)
end
local function citadel(parent)
	local box, beam = localBuilder(parent, CFrame.new(0, 0, -940))
	box("Royal mountain terrace", 0, 19, 0, 280, 38, 200, stone, Enum.Material.Rock, true)
	box("Royal courtyard paving", 0, 39, 0, 280, 2, 200, trim, rock, true)
	-- South stair starts beyond the terrace and terminates flush with the courtyard surface.
	stair(box, "Grand citadel stair", 0, 200, -1, 100, 40, 36, 0)
	for _, x in { -125, 125 } do
		for _, z in { -85, 85 } do
			box("Bastion foundation", x, 68, z, 30, 56, 30, stone, rock, true)
			box("Bastion capital", x, 97, z, 34, 3, 34, trim, rock, true)
			for i = 1, 7 do
				local width = 34 * (1 - i / 8)
				box(
					"Royal spire course",
					x,
					98.5 + (i - 0.5) * 6,
					z,
					width,
					6,
					width,
					slate,
					Enum.Material.Slate,
					true
				)
			end
		end
		box("Citadel side curtain", x, 54, 0, 12, 28, 146, stone, rock, true)
		box("South curtain wing", x / 2 + math.sign(x) * 11, 54, 85, 103, 28, 12, stone, rock, true)
	end
	box("Northern curtain", 0, 54, -85, 220, 28, 12, stone, rock, true)
	-- Keep a generous southern gate, open to the courtyard.
	box("Royal gate header", 0, 65, 85, 44, 6, 12, trim, rock, true)
	local hall = group(parent, "Royal throne hall")
	local hb, hbeam = localBuilder(hall, CFrame.new(0, 40, -970))
	hb("Hall rear wall", 0, 22, -35, 100, 44, 5, stone, rock, true)
	for _, s in { -1, 1 } do
		hb("Hall side wall", s * 48, 22, 0, 4, 44, 70, stone, rock, true)
		hb("Hall entrance wing", s * 29, 22, 35, 40, 44, 4, stone, rock, true)
		for j = 1, 4 do
			hb("Throne hall pier", s * 42, 19, -27 + j * 12, 4, 38, 4, trim, rock, true)
		end
	end
	hb("Hall doorway lintel", 0, 34, 35, 18, 20, 4, stone, rock, true)
	roof(hb, hbeam, 100, 70, 44, 32, 1, 3)
	hb("Throne dais", 0, 1, -25, 24, 2, 16, trim, rock, true)
	hb("Throne seat", 0, 4, -28, 6, 4, 5, trim, rock, true)
	hb("Throne back", 0, 8, -30, 6, 9, 1.5, trim, rock, true)
	hb(
		"Faded royal carpet",
		0,
		0.08,
		8,
		9,
		0.16,
		48,
		Color3.fromRGB(101, 42, 55),
		Enum.Material.Fabric,
		false
	)
	-- Suspended supernatural fragments intentionally float; ordinary architecture is supported.
	for i = 1, 9 do
		local a = i * math.pi * 2 / 9
		local at = Vector3.new(math.cos(a) * 20, 174 + math.sin(a * 2) * 15, -940 + math.sin(a) * 16)
		part(
			parent,
			"Fractured mana shard",
			CFrame.new(at) * CFrame.Angles(a, 0, a * 0.7),
			Vector3.new(2.5, 15 + i, 3),
			glow,
			Enum.Material.Neon,
			false
		)
	end
	beam(
		"Royal entry cross beam",
		Vector3.new(-16, 68.7, 85),
		Vector3.new(16, 68.7, 85),
		1.8,
		oak,
		wood,
		true
	)
end
local function farm(parent, x, z)
	local box, beam = localBuilder(parent, CFrame.new(x, 0, z))
	for i = 1, 9 do
		box(
			"Abandoned furrow",
			-46 + i * 9,
			0.15,
			0,
			6,
			0.3,
			70,
			Color3.fromRGB(82, 64, 52),
			Enum.Material.Ground,
			false
		)
	end
	for _, s in { -1, 1 } do
		for j = 1, 7 do
			box("Broken field fence post", s * 48, 2, -36 + j * 10, 0.7, 4, 0.7, oak, wood, true)
		end
		for j = 1, 5 do
			box("Surviving field fence rail", s * 48, 2.4, -31 + j * 10, 0.5, 0.5, 9, oak, wood, true)
		end
	end
	box("Mill stone base", 0, 13, 56, 16, 26, 16, stone, rock, true)
	box("Mill roof", 0, 28, 56, 18, 4, 18, slate, Enum.Material.Slate, true)
	box("Mill axle", 0, 23, 46, 3, 3, 5, oak, wood, true)
	box("Barn stone base", -71, 0.5, 5, 24, 1, 40, stone, rock, true)
	for _, side in { -1, 1 } do
		box("Barn side wall", -71 + side * 11.5, 7, 5, 1, 14, 40, oak, wood, true)
		box("Barn entrance jamb", -71 + side * 8.5, 7, -15, 7, 14, 1, oak, wood, true)
	end
	box("Barn entrance lintel", -71, 12, -15, 10, 4, 1, oak, wood, true)
	box("Barn back wall", -71, 7, 25, 24, 14, 1, oak, wood, true)
	local barnBox, barnBeam = localBuilder(parent, CFrame.new(x - 71, 0, z + 5))
	roof(barnBox, barnBeam, 24, 40, 14, 9, 2, 1)
	for i = 1, 4 do
		local a = i * math.pi / 2 + 0.45
		local tip = Vector3.new(math.cos(a) * 19, 23 + math.sin(a) * 19, 44)
		beam("Broken mill sail spar", Vector3.new(0, 23, 44), tip, 0.8, oak, wood, false)
		box(
			"Faded mill sail",
			tip.X * 0.62,
			23 + (tip.Y - 23) * 0.62,
			44,
			if i % 2 == 0 then 2.5 else 3.5,
			11,
			0.3,
			plaster,
			Enum.Material.Fabric,
			false,
			CFrame.Angles(0, 0, a - math.pi / 2)
		)
	end
end
local function deadTree(parent, x, z, seed)
	local rng = Random.new(seed)
	local box, beam = localBuilder(parent, CFrame.new(x, 0, z))
	local h = rng:NextNumber(11, 19)
	box("Dead tree trunk", 0, h / 2, 0, 1.6, h, 1.6, oak, Enum.Material.Wood, true)
	for i = 1, 4 do
		local a = i * 2.4
		local tip = Vector3.new(math.cos(a) * 5, h * (0.65 + i * 0.09), math.sin(a) * 5)
		beam("Twisted dead bough", Vector3.new(0, h * 0.55, 0), tip, 0.65, oak, Enum.Material.Wood, false)
	end
end
local function lamp(parent, x, z, lit: boolean?)
	local box = localBuilder(parent, CFrame.new(x, 0, z))
	box("Stone lamp footing", 0, 0.5, 0, 2.2, 1, 2.2, stone, rock, true)
	box("Iron lamp post", 0, 4.5, 0, 0.55, 8, 0.55, dark, Enum.Material.Metal, true)
	box("Lantern support arm", 0, 8.4, 1.1, 0.55, 0.55, 2.5, dark, Enum.Material.Metal, true)
	box("Hanging lantern chain", 0, 7.75, 2.15, 0.2, 1.1, 0.2, dark, Enum.Material.Metal, false)
	box("Lantern iron cap", 0, 7.15, 2.15, 1.3, 0.3, 1.3, dark, Enum.Material.Metal, false)
	local bulb = box(
		"Amber lantern",
		0,
		6.55,
		2.15,
		0.9,
		0.9,
		0.9,
		Color3.fromRGB(245, 157, 69),
		Enum.Material.Neon,
		false
	)
	if lit then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 174, 92)
		light.Range, light.Brightness, light.Shadows = 28, 1.6, false
		light.Parent = bulb
	end
end
function Kingdom.build()
	assert(not workspace:FindFirstChild("FallenKingdomReborn"), "Kingdom already built")
	local root = group(workspace, "FallenKingdomReborn")
	root:SetAttribute("DevelopmentStage", "19.0-A5 cemetery acceptance preparation")
	root:SetAttribute("CityWidth", 1800)
	root:SetAttribute("CityLength", 2460)
	root:SetAttribute("MoatWidth", 144)
	root:SetAttribute("BridgeLength", 192)
	-- Place an arrival pad before yielding during terrain generation.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Kingdom preview arrival"
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.Position = Vector3.new(0, 0.85, 75)
	spawn.Anchored, spawn.Neutral, spawn.CanCollide = true, true, true
	spawn.Parent = root
	-- The isolated preview intentionally owns its terrain. Never call this in the live world.
	fill(-900, 900, -1232, 1232, -32, -4, Enum.Material.Ground)
	fill(-900, 900, -1232, 1232, -4, 0, Enum.Material.Grass)
	fill(-1044, -900, -1376, 1376, -32, -24, Enum.Material.Rock)
	fill(900, 1044, -1376, 1376, -32, -24, Enum.Material.Rock)
	fill(-900, 900, -1376, -1232, -32, -24, Enum.Material.Rock)
	fill(-900, 900, 1232, 1376, -32, -24, Enum.Material.Rock)
	fill(-1044, -900, -1376, 1376, -24, -4, Enum.Material.Water)
	fill(900, 1044, -1376, 1376, -24, -4, Enum.Material.Water)
	fill(-900, 900, -1376, -1232, -24, -4, Enum.Material.Water)
	fill(-900, 900, 1232, 1376, -24, -4, Enum.Material.Water)
	fill(-1320, -1044, -1652, 1652, -32, 0, Enum.Material.Grass)
	fill(1044, 1320, -1652, 1652, -32, 0, Enum.Material.Grass)
	fill(-1044, 1044, -1652, -1376, -32, 0, Enum.Material.Grass)
	fill(-1044, 1044, 1376, 1652, -32, 0, Enum.Material.Grass)
	local defenses = group(root, "Four monumental gates and moat bridges")
	for _, side in { -1, 1 } do
		wall(defenses, CFrame.new(0, 0, side * 1230), 1800)
		wall(defenses, CFrame.new(side * 900, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), 2460)
		bridge(defenses, CFrame.new(0, 0, side * 1304) * CFrame.Angles(0, if side > 0 then 0 else math.pi, 0))
		bridge(defenses, CFrame.new(side * 972, 0, 0) * CFrame.Angles(0, side * math.pi / 2, 0))
	end
	local roads = group(root, "Royal roads and district lanes")
	local rectangles = {}
	local function road(x1, x2, z1, z2)
		assert(x2 > x1 and z2 > z1, "Invalid road rectangle")
		table.insert(rectangles, { x1, x2, z1, z2 })
	end
	local function removeGrass(x1, x2, z1, z2)
		local region = Region3.new(Vector3.new(x1, -4, z1), Vector3.new(x2, 4, z2)):ExpandToGrid(4)
		terrain:ReplaceMaterial(region, 4, Enum.Material.Grass, Enum.Material.Ground)
	end
	local function surfaceRoads()
		-- Union all paving into horizontal bands, so crossings never z-fight.
		local bounds = {}
		for _, r in rectangles do
			bounds[r[3]], bounds[r[4]] = true, true
		end
		local zs = {}
		for z in bounds do
			table.insert(zs, z)
		end
		table.sort(zs)
		local count = 0
		for i = 1, #zs - 1 do
			local z1, z2 = zs[i], zs[i + 1]
			local spans = {}
			for _, r in rectangles do
				if r[3] <= z1 and r[4] >= z2 then
					table.insert(spans, { r[1], r[2] })
				end
			end
			table.sort(spans, function(a, b)
				return a[1] < b[1]
			end)
			local merged = {}
			for _, r in spans do
				local last = merged[#merged]
				if last and r[1] <= last[2] then
					last[2] = math.max(last[2], r[2])
				else
					table.insert(merged, r)
				end
			end
			for _, r in merged do
				removeGrass(r[1], r[2], z1, z2)
				block(
					roads,
					"Raised imperial cobblestone street",
					(r[1] + r[2]) / 2,
					-0.1,
					(z1 + z2) / 2,
					r[2] - r[1],
					3.0,
					z2 - z1,
					Color3.fromRGB(137, 130, 119),
					rock,
					true
				)
				count += 1
			end
		end
		root:SetAttribute("ConnectedPavingSlabs", count)
	end
	-- Main cross and district lanes. Surfaces are segmented rather than layered at intersections.
	road(-18, 18, -740, -55)
	road(-18, 18, 55, 1112)
	road(-780, -55, -18, 18)
	road(55, 780, -18, 18)
	for _, s in { -1, 1 } do
		for _, z in { -870, -300, 205, 300, 870 } do
			road(math.min(s * 18, s * 750), math.max(s * 18, s * 750), z - 9, z + 9)
		end
		for _, x in { 300, 590 } do
			for _, range in { { -861, -309 }, { 309, 861 } } do
				road(s * x - 9, s * x + 9, range[1], range[2])
			end
		end
		road(s * 170 - 9, s * 170 + 9, -1110, -879)
		road(math.min(s * 18, s * 170), math.max(s * 18, s * 170), -1119, -1101)
		road(s * 470 - 9, s * 470 + 9, -966, -879)
		road(s * 500 - 9, s * 500 + 9, 879, 940)
	end
	road(-18, 18, -1119, -1080)
	-- Close the church, cemetery, district and bridge approach gaps.
	road(-659, -641, -997, -879)
	road(-650, -470, -879, -861)
	local homes = group(root, "Residential districts")
	local shops = group(root, "Commercial and artisan quarter")
	local n = 0
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			for col = 1, 4 do
				local x = sx * ({ 250, 350, 540, 640 })[col]
				local yaw = if (col % 2 == 1 and sx > 0) or (col % 2 == 0 and sx < 0) then -90 else 90
				for row = 1, 6 do
					n += 1
					local z = sz * (350 + (row - 1) * 90)
					local kind = 1 + (n + row + col) % 3
					local damage = if n % 7 == 0 then 3 elseif n % 3 == 0 then 2 else 1
					removeGrass(x - 21, x + 21, z - 26, z + 26)
					dwelling(
						homes,
						({ "Cottage", "Wealden house", "Stone manor" })[kind] .. " " .. n,
						x,
						z,
						yaw,
						kind,
						damage,
						19000 + n,
						"Residence"
					)
					local lane = sx * (if col <= 2 then 300 else 590)
					local door = x + math.sign(lane - x) * (({ 23, 27, 34 })[kind] / 2 + 1.6)
					local near = lane - math.sign(lane - x) * 9
					road(math.min(door, near), math.max(door, near), z - 3, z + 3)
					if row % 2 == 0 then
						lamp(homes, lane + math.sign(x - lane) * 13, z + 24, true)
					end
					if n % 8 == 0 then
						task.wait()
					end
				end
			end
		end
	end
	local count = 0
	for _, sx in { -1, 1 } do
		for _, z in { 145, 265 } do
			for col = 1, 6 do
				count += 1
				local use = ({ "Forge", "Tavern", "Bakery", "Merchant", "Apothecary", "Warehouse" })[col]
				local x = sx * (155 + (col - 1) * 95)
				local yaw = if z < 205 then 180 else 0
				removeGrass(x - 25, x + 25, z - 20, z + 20)
				dwelling(
					shops,
					"Abandoned " .. use .. " " .. count,
					x,
					z,
					yaw,
					if col % 2 == 0 then 3 else 2,
					if count % 4 == 0 then 2 else 1,
					20000 + count,
					use
				)
				local edge = z + math.sign(205 - z) * 19
				local near = 205 - math.sign(205 - z) * 9
				road(x - 3, x + 3, math.min(edge, near), math.max(edge, near))
				if count % 6 == 0 then
					task.wait()
				end
			end
		end
	end
	removeGrass(-535, -405, -1155, -1022)
	removeGrass(-708, -592, -1118, -1012)
	church(group(root, "Church of Origins - architectural preview"))
	cemetery(group(root, "Last Light Cemetery"))
	citadel(group(root, "Mountain royal stronghold"))
	local army = group(root, "Abandoned military quarter")
	for i = 1, 3 do
		local hall = group(army, ({ "Royal barracks", "Armory", "Guardhouse" })[i])
		local ab, abeam = localBuilder(hall, CFrame.new(310 + i * 90, 0, -1030))
		ab("Masonry plinth", 0, -0.5, 0, 62, 1.4, 38, stone, rock, true)
		ab("Stone rear wall", 0, 8, -18, 62, 16, 2, stone, rock, true)
		for _, side in { -1, 1 } do
			ab("Hall side wall", side * 30, 8, 0, 2, 16, 38, stone, rock, true)
			ab("Entry wing", side * 19, 8, 18, 24, 16, 2, stone, rock, true)
			for j = 1, 3 do
				ab("Weapon rack post", side * 25, 3, -11 + j * 6, 0.6, 6, 0.6, oak, wood, true)
			end
			ab("Weapon rack rail", side * 25, 4, 1, 0.5, 0.5, 14, oak, wood, true)
		end
		ab("Entry arch lintel", 0, 13, 18, 14, 6, 2, trim, rock, true)
		roof(ab, abeam, 62, 38, 16, 13, if i == 3 then 2 else 1, 3)
		for j = 1, 4 do
			ab(
				if i == 1 then "Abandoned bunk" else "Empty equipment chest",
				-21 + j * 8,
				1.0,
				-12,
				5,
				1.8,
				3,
				oak,
				wood,
				false
			)
		end
	end
	for i = 1, 5 do
		local x = 390 + i * 29
		block(army, "Training post footing", x, 0.25, -935, 4, 0.5, 4, stone, rock, true)
		block(army, "Weathered training dummy", x, 3.5, -935, 1, 7, 1, oak, wood, true)
		block(army, "Training dummy crossbar", x, 4.7, -935, 4, 0.8, 0.8, oak, wood, false)
	end
	for _, x in { -520, 520 } do
		farm(group(root, "Abandoned farmland"), x, 1005)
	end
	local plaza = group(root, "Ancestral plaza - noninteractive preview")
	local disk = block(plaza, "Raised circular plaza", 0, 0.6, 0, 1.2, 108, 108, stone, rock, true)
	disk.Shape = Enum.PartType.Cylinder
	disk.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	for _, yaw in { 0, math.pi / 2, math.pi, -math.pi / 2 } do
		local stepBox = localBuilder(plaza, CFrame.Angles(0, yaw, 0))
		stepBox("Plaza lower tread", 0, 0.3, -55.5, 16, 0.6, 3, trim, rock, true)
		stepBox("Plaza upper tread", 0, 0.6, -52.5, 16, 1.2, 3, trim, rock, true)
	end
	local box = localBuilder(plaza, CFrame.new(0, 1.2, 0))
	for _, s in { -1, 1 } do
		box("Ancestral gate pier", s * 12, 17, 0, 8, 34, 9, stone, rock, true)
		box("Gate pier capital", s * 12, 34.5, 0, 10, 3, 11, trim, rock, true)
	end
	box("Ancestral arch crown", 0, 34, 0, 18, 7, 9, stone, rock, true)
	box("Dormant violet gate surface", 0, 16, 0, 14, 28, 0.7, glow, Enum.Material.Neon, false).Transparency =
		0.53
	local landscape = group(root, "Abandoned fantasy landscape")
	-- Continuous grounded terrain underneath the enlarged outer mountain ranges.
	fill(-1550, 1550, -2250, -1652, -32, 0, Enum.Material.Grass)
	fill(-1850, -1320, -1652, 1652, -32, 0, Enum.Material.Grass)
	fill(1320, 1850, -1652, 1652, -32, 0, Enum.Material.Grass)
	for _, side in { -1, 1 } do
		local x1, x2 = side * 844 - 12, side * 844 + 12
		for _, range in { { -980, -140 }, { 140, 980 } } do
			fill(x1, x2, range[1], range[2], -12, 0, Enum.Material.Air)
			fill(x1, x2, range[1], range[2], -12, -4, Enum.Material.Water)
			for _, edge in { x1 - 0.6, x2 + 0.6 } do
				block(
					landscape,
					"Canal retaining wall",
					edge,
					-3.8,
					(range[1] + range[2]) / 2,
					1.2,
					8.4,
					range[2] - range[1],
					stone,
					rock,
					true
				)
			end
		end
		for _, z in { -600, 600 } do
			block(landscape, "Canal footbridge", side * 844, 0.5, z, 30, 1, 7, trim, rock, true)
			for _, edge in { -3.1, 3.1 } do
				block(
					landscape,
					"Canal bridge guard",
					side * 844,
					2,
					z + edge,
					30,
					2,
					0.55,
					stone,
					rock,
					true
				)
			end
		end
	end
	for _, s in { -1, 1 } do
		for i = 1, 12 do
			deadTree(landscape, s * (790 + i % 2 * 22), -790 + i * 130, 22000 + i)
			deadTree(landscape, s * (103 + i % 2 * 24), -680 + i * 112, 23000 + i)
		end
		-- Outer mountain ranges are backed by native terrain, never bridge approaches.
		for i = 1, 4 do
			local x = s * (420 + (i - 1) * 245)
			local radius = 185 + (i % 3) * 38
			terrain:FillBall(Vector3.new(x, 35 + i * 12, -1880 - (i % 2) * 125), radius, Enum.Material.Rock)
			terrain:FillBall(Vector3.new(x + 45 * s, 8, -1760), 115, Enum.Material.Grass)
			task.wait()
		end
		for i = 1, 4 do
			local z = -900 + (i - 1) * 530
			terrain:FillBall(Vector3.new(s * 1650, 12, z), 160 + (i % 2) * 45, Enum.Material.Rock)
			terrain:FillBall(Vector3.new(s * 1540, 0, z + 100), 95, Enum.Material.Grass)
			task.wait()
		end
		for i = 1, 5 do
			lamp(landscape, s * 27, 90 + i * 125, true)
		end
		for i = 1, 4 do
			local x, z = s * (110 + i * 12), -190 + i * 78
			block(landscape, "Corrupted stone base", x, 1.3, z, 7, 2.6, 6, dark, Enum.Material.Rock, true)
			for j = 1, 3 do
				local height = 2.6 * j
				local tilt = (j - 2) * 0.26
				local crystal = part(
					landscape,
					"Violet mana stone",
					CFrame.new(x + (j - 2) * 1.5, 2.6 + height * math.cos(tilt) / 2, z)
						* CFrame.Angles(0, 0, tilt),
					Vector3.new(1.4, height, 1.4),
					glow,
					Enum.Material.Neon,
					false
				)
				if j == 3 then
					emitLight(crystal, glow, 30, 1.9)
				end
			end
		end
	end
	-- Fill the open green strips rather than the plot/road interiors.
	-- Bounded vegetation count; native grass provides the background cover.
	local rng = Random.new(19021)
	for _, s in { -1, 1 } do
		for i = 1, 16 do
			local z = -755 + (i - 1) * 100
			local function clearOfStreet(zz)
				for _, cross in { -870, -300, 0, 205, 300, 870 } do
					if math.abs(zz - cross) < 35 then
						return false
					end
				end
				return true
			end
			if clearOfStreet(z) then
				Scenery.tree(landscape, Vector3.new(s * 710, 0, z), 1.5 + (i % 3) * 0.24, 1 + i % 2)
			end
			if clearOfStreet(z + 27) then
				Scenery.tree(landscape, Vector3.new(s * 755, 0, z + 27), 1.2 + (i % 3) * 0.16, 1)
			end
			for j = 1, 5 do
				local x = s * (730 + rng:NextNumber(-9, 9))
				local zz = z + rng:NextNumber(-15, 15)
				for k = 1, 3 do
					part(
						landscape,
						"Wild grass blade",
						CFrame.new(x + k * 0.35, 0.75, zz) * CFrame.Angles(0, k * 1.9, (k - 2) * 0.22),
						Vector3.new(0.2, 1.5, 0.75),
						Color3.fromRGB(98, 117, 72),
						Enum.Material.Grass,
						false
					)
				end
				if j % 2 == 0 then
					Scenery.flowers(landscape, Vector3.new(x, 0, zz), 19000 + i * 20 + j)
				end
			end
		end
		for i = 1, 10 do
			local z = -650 + (i - 1) * 130
			if math.abs(z) > 35 then
				lamp(landscape, s * 25, z, true)
			end
		end
		for i = 1, 6 do
			lamp(landscape, s * (100 + i * 100), 28, true)
		end
	end
	surfaceRoads()
	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 12
	lighting.Brightness = 2.8
	lighting.ExposureCompensation = 0.15
	lighting.Ambient = Color3.fromRGB(125, 121, 135)
	lighting.OutdoorAmbient = Color3.fromRGB(164, 162, 178)
	lighting.FogStart, lighting.FogEnd = 1600, 6000
	lighting.FogColor = Color3.fromRGB(190, 198, 217)
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density, atmosphere.Haze, atmosphere.Glare = 0.12, 0.15, 0.03
	atmosphere.Color, atmosphere.Decay = Color3.fromRGB(209, 219, 242), Color3.fromRGB(139, 122, 164)
	atmosphere.Parent = lighting
	local correction = Instance.new("ColorCorrectionEffect")
	correction.TintColor = Color3.fromRGB(249, 245, 255)
	correction.Saturation, correction.Contrast = -0.03, 0.02
	correction.Parent = lighting
	-- Studio-only inspection modes: no unrestricted live-game admin command.
	local function mode(night)
		lighting.ClockTime = if night then 0 else 12
		lighting.Brightness = if night then 2.5 else 2.8
		lighting.ExposureCompensation = if night then 0.25 else 0.15
		lighting.Ambient = if night then Color3.fromRGB(95, 88, 123) else Color3.fromRGB(125, 121, 135)
		lighting.OutdoorAmbient = if night
			then Color3.fromRGB(120, 127, 160)
			else Color3.fromRGB(164, 162, 178)
		atmosphere.Density = if night then 0.18 else 0.12
		atmosphere.Haze = if night then 0.5 else 0.15
	end
	if game:GetService("RunService"):IsStudio() then
		for i = 1, 2 do
			local control = block(
				root,
				if i == 1 then "Sunny daylight" else "Readable moonlight",
				if i == 1 then -10 else 10,
				1.2,
				86,
				2,
				2.4,
				2,
				trim,
				rock,
				false
			)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText, prompt.ObjectText = control.Name, "Studio lighting control"
			prompt.RequiresLineOfSight, prompt.Parent = false, control
			local night = i == 2
			prompt.Triggered:Connect(function()
				mode(night)
			end)
		end
	end
	local tours = group(root, "Preview inspection waypoints (not gameplay portals)")
	local destinations = {
		{ name = "Church of Origins", at = Vector3.new(-470, 5, -1000) },
		{ name = "Last Light Cemetery", at = Vector3.new(-650, 5, -987) },
		{ name = "Royal courtyard", at = Vector3.new(0, 44, -860) },
		{ name = "Residential district", at = Vector3.new(300, 4, 440) },
		{ name = "Commercial quarter", at = Vector3.new(345, 4, 205) },
		{ name = "South high bridge", at = Vector3.new(0, 28, 1304) },
		{ name = "Farmland", at = Vector3.new(520, 4, 950) },
	}
	local function marker(name, x, z, target, base)
		local p = block(
			tours,
			name,
			x,
			base + 1.5,
			z,
			2.5,
			3,
			2.5,
			Color3.fromRGB(112, 88, 145),
			Enum.Material.Slate,
			false
		)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Inspect " .. name
		prompt.ObjectText = "Preview shortcut"
		prompt.MaxActivationDistance = 11
		prompt.RequiresLineOfSight = false
		prompt.Parent = p
		prompt.Triggered:Connect(function(player)
			local character = player.Character
			if character and character:FindFirstChild("HumanoidRootPart") then
				character:PivotTo(CFrame.new(target))
			end
		end)
	end
	for i, destination in destinations do
		local name = destination.name
		local target = destination.at
		marker(name, if i <= 4 then -25 else 25, 78 + ((i - 1) % 4) * 7, target, 0)
		marker("Return to plaza", target.X + 5, target.Z, Vector3.new(0, 4, 75), target.Y - 4)
	end
	-- [Origins19.0-A4] Audit only after all geometry and inspection markers exist.
	local cemeteryRoot = root:FindFirstChild("Last Light Cemetery")
	if cemeteryRoot then
		-- [Origins19.0-A5] Finish the entrance only after royal roads exist.
		CemeteryLandscape.finish(cemeteryRoot)
		CemeteryLandscape.audit(cemeteryRoot)
	end
	root:SetAttribute("ResidentialCount", n)
	root:SetAttribute("CommercialCount", count)
	local total = 0
	for _, obj in root:GetDescendants() do
		if obj:IsA("BasePart") then
			total += 1
		end
	end
	root:SetAttribute("GeneratedPartCount", total)
	print(
		string.format(
			"[Origins19.0 preview] houses=%d shops=%d parts=%d; runtime and mobile acceptance pending",
			n,
			count,
			total
		)
	)
	return root
end
return Kingdom
