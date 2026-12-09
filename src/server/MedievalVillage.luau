-- [Origins18.2.14] Modular residential architecture and unified streets.
local Scenery = require(script.Parent.Scenery)
local Village = {}
local rock = Color3.fromRGB(105, 108, 100)
local foot = Color3.fromRGB(80, 82, 76)
local oak = Color3.fromRGB(78, 54, 39)
local plaster = Color3.fromRGB(164, 151, 121)
local slate = Color3.fromRGB(64, 70, 72)
local moss = Color3.fromRGB(74, 87, 58)
local wood = Enum.Material.WoodPlanks
local cobble = Enum.Material.Cobblestone
-- kind 1 cottage, 2 Wealden townhouse, 3 stone manor. damage 1/2/3.
function Village.house(parent, name, position, yaw, kind, damage, seed, compact: boolean?)
	local model = Instance.new("Model")
	model.Name, model.Parent = name, parent
	local frame = CFrame.new(position) * CFrame.Angles(0, math.rad(yaw), 0)
	local w = if compact then 17 else ({ 20, 28, 40 })[kind]
	local d = if compact then 14 else ({ 24, 24, 32 })[kind]
	local a, b = w / 2, d / 2
	local floorY = 0.8
	local upper = kind ~= 1 and not compact and damage ~= 3
	local level = floorY + 12
	local eave = if upper then level + 11 else floorY + (if kind == 1 then 9.5 else 12)
	local rise = if compact then 7 else ({ 11, 15, 19 })[kind]
	local bay = if kind == 3 then 12 else 8
	local rng = Random.new(seed)
	local wall = if kind == 3 then rock else plaster:Lerp(rock, rng:NextNumber(0, 0.22))
	local mat = if kind == 3 then cobble else Enum.Material.Plaster
	local count = 0
	local function p(label, x, y, z, sx, sy, sz, color, material, solid, rot: CFrame?)
		assert(sx > 0 and sy > 0 and sz > 0, label)
		local obj = Scenery.part(
			model,
			label,
			Vector3.new(sx, sy, sz),
			frame * CFrame.new(x, y, z) * (rot or CFrame.identity),
			color,
			material,
			solid
		)
		if not solid then
			obj.CastShadow = false
		end
		count += 1
		return obj
	end
	local function box(label, x1, x2, y1, y2, z1, z2, color, material, solid)
		if x2 - x1 < 0.005 or y2 - y1 < 0.005 or z2 - z1 < 0.005 then
			return
		end
		p(
			label,
			(x1 + x2) / 2,
			(y1 + y2) / 2,
			(z1 + z2) / 2,
			x2 - x1,
			y2 - y1,
			z2 - z1,
			color,
			material,
			solid
		)
	end
	local function line(label, x1, y1, z1, x2, y2, z2, width, color, solid)
		local from, to = Vector3.new(x1, y1, z1), Vector3.new(x2, y2, z2)
		local cf = CFrame.lookAt(
			(from + to) / 2,
			to,
			if math.abs((to - from).Unit.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
		)
		local obj = Scenery.part(
			model,
			label,
			Vector3.new(width, width, (to - from).Magnitude),
			frame * cf,
			color,
			Enum.Material.Wood,
			solid
		)
		if not solid then
			obj.CastShadow = false
		end
		count += 1
	end
	box("Deep masonry footing", -a, a, -2, floorY, -b, b, foot, cobble, true)
	box("Raised oak floor", -a + 0.6, a - 0.6, floorY - 0.12, floorY, -b + 0.6, b - 0.6, oak, wood, true)
	local front = -b + (if upper and kind == 2 then 2.5 else 0)
	for i = 1, 2 do
		local h = floorY * i / 2
		box("Stone entry tread", -3, 3, 0, h, -b - 3 + i, -b - 2 + i, rock, cobble, true)
	end
	-- Wall segments around actual openings, not opaque windows on solid walls.
	local function panel(x1, x2, y1, y2, z, opening, lo, hi)
		local thick = 0.65
		if opening and lo > x1 and hi < x2 then
			box("Wall jamb", x1, lo, y1, y2, z - thick / 2, z + thick / 2, wall, mat, true)
			box("Wall jamb", hi, x2, y1, y2, z - thick / 2, z + thick / 2, wall, mat, true)
			local lintel = if opening == "door" then y1 + 8 else y1 + 6
			box("Wall lintel", lo, hi, lintel, y2, z - thick / 2, z + thick / 2, wall, mat, true)
			if opening == "window" then
				box("Window sill wall", lo, hi, y1, y1 + 3, z - thick / 2, z + thick / 2, wall, mat, true)
				box(
					"Projecting stone sill",
					lo - 0.25,
					hi + 0.25,
					y1 + 2.8,
					y1 + 3,
					z - 0.65,
					z + 0.65,
					rock,
					cobble,
					false
				)
				box(
					"Window mullion",
					(lo + hi) / 2 - 0.12,
					(lo + hi) / 2 + 0.12,
					y1 + 3,
					y1 + 6,
					z - 0.2,
					z + 0.2,
					oak,
					wood,
					false
				)
				if damage == 1 then
					local glass = p(
						"Clouded window",
						(lo + hi) / 2,
						y1 + 4.5,
						z,
						hi - lo,
						3,
						0.13,
						Color3.fromRGB(125, 143, 135),
						Enum.Material.Glass,
						false
					)
					glass.Transparency = 0.38
				end
			end
		else
			box("Wall panel", x1, x2, y1, y2, z - thick / 2, z + thick / 2, wall, mat, true)
		end
	end
	local function facade(x1, x2, y1, y2, z, door)
		local mid = (x1 + x2) / 2
		local half = if door then 2.4 else math.min(2, (x2 - x1) * 0.25)
		panel(x1, x2, y1, y2, z, if door then "door" else "window", mid - half, mid + half)
		if kind ~= 3 then
			for _, xx in { x1 + 0.2, x2 - 0.2 } do
				box("Oak facade post", xx - 0.17, xx + 0.17, y1, y2, z - 0.43, z - 0.22, oak, wood, false)
			end
			box("Oak wall plate", x1, x2, y2 - 0.34, y2, z - 0.47, z - 0.21, oak, wood, false)
			if not door and x2 - x1 > 4 then
				line(
					"Diagonal timber brace",
					x1 + 0.3,
					y1 + 0.25,
					z - 0.42,
					mid - half,
					y1 + 2.9,
					z - 0.42,
					0.25,
					oak,
					false
				)
			end
		end
	end
	if damage == 3 then
		-- Collapsed roof/lofts: low broken wall segments, no unreachable upper floors.
		facade(-a, -3, floorY, floorY + 5, front, false)
		box("Broken front wall", 3, a, floorY, floorY + 3, front - 0.33, front + 0.33, wall, mat, true)
		box("Rear ruin", -a, a * 0.25, floorY, floorY + 7, b - 0.65, b, wall, mat, true)
		box("Broken side", -a, -a + 0.65, floorY, floorY + 6, -b, b, wall, mat, true)
		box("Broken side", a - 0.65, a, floorY, floorY + 3, -b, b * 0.25, wall, mat, true)
		for _ = 1, 6 do
			p(
				"Fallen masonry",
				rng:NextNumber(-a + 1, -a + 3),
				floorY + 0.35,
				rng:NextNumber(-b + 3, b - 2),
				1.2,
				0.7,
				1.1,
				rock,
				cobble,
				false,
				CFrame.Angles(0, rng:NextNumber(-1, 1), 0)
			)
		end
	else
		if upper then
			local inner = a - bay
			facade(-a, -inner, floorY, level, front, false)
			facade(-inner, inner, floorY, eave, front, true)
			facade(inner, a, floorY, level, front, false)
			facade(-a, -inner, level, eave, -b, false)
			facade(inner, a, level, eave, -b, false)
			-- Continuous eaves: jettied end bays with a recessed central hall.
			if kind == 2 then
				box("Flying wall plate", -a, a, eave - 0.5, eave, -b - 0.15, -b + 0.35, oak, wood, true)
				for _, x in { -inner, inner } do
					line("Flying plate brace", x, eave - 2.8, front, x, eave - 0.25, -b, 0.4, oak, false)
					box(
						"Jetty bressummer",
						x - 0.25,
						x + 0.25,
						level - 0.6,
						level,
						-b,
						front,
						oak,
						wood,
						true
					)
				end
			end
		else
			facade(-a, -3, floorY, eave, front, false)
			facade(-3, 3, floorY, eave, front, true)
			facade(3, a, floorY, eave, front, false)
		end
		-- Rear openings and end walls enclose the usable interior.
		panel(-a, 0, floorY, eave, b - 0.3, "window", -a * 0.7, -a * 0.3)
		panel(0, a, floorY, eave, b - 0.3, "window", a * 0.3, a * 0.7)
		for _, s in { -1, 1 } do
			box("End wall", s * a - 0.35, s * a + 0.35, floorY, eave, -b, b, wall, mat, true)
		end
		if upper then
			local stairW = 3.4
			local start = -b + 2.0
			local finish = b - 3.4
			local n = 16
			local run = (finish - start) / n
			for _, s in { -1, 1 } do
				local outer = s * (a - 0.55)
				local inner = s * (a - bay + 0.15)
				local stairCenter = s * (a - 2.5)
				local edge = s * (a - 4.25)
				-- End bay bearing beam and two posts; hall remains double height.
				box(
					"Loft bearing beam",
					inner - 0.23,
					inner + 0.23,
					level - 0.8,
					level,
					-b + 0.4,
					b - 0.4,
					oak,
					wood,
					true
				)
				for _, zz in { -b + 1, b - 1 } do
					box(
						"Loft load-bearing post",
						inner - 0.32,
						inner + 0.32,
						floorY,
						level - 0.55,
						zz - 0.32,
						zz + 0.32,
						oak,
						wood,
						true
					)
				end
				box(
					"End bay loft floor",
					math.min(inner, edge),
					math.max(inner, edge),
					level - 0.55,
					level,
					-b + 0.4,
					b - 0.4,
					oak,
					wood,
					true
				)
				box(
					"Loft rear landing",
					math.min(inner, outer),
					math.max(inner, outer),
					level - 0.55,
					level,
					finish,
					b - 0.4,
					oak,
					wood,
					true
				)
				for i = 1, n do
					local top = floorY + 12 * i / n
					local z = start + (i - 0.5) * run
					box(
						"Calculated stair tread",
						stairCenter - stairW / 2,
						stairCenter + stairW / 2,
						top - 0.34,
						top,
						z - run / 2,
						z + run / 2,
						oak,
						wood,
						true
					)
				end
				line(
					"Stair stringer",
					stairCenter - 1.2,
					floorY - 0.3,
					start,
					stairCenter - 1.2,
					level - 0.3,
					finish,
					0.45,
					oak,
					true
				)
				line(
					"Stair stringer",
					stairCenter + 1.2,
					floorY - 0.3,
					start,
					stairCenter + 1.2,
					level - 0.3,
					finish,
					0.45,
					oak,
					true
				)
				line(
					"Loft stairwell rail",
					edge,
					level + 1.8,
					-b + 0.5,
					edge,
					level + 1.8,
					finish,
					0.27,
					oak,
					true
				)
				line(
					"Open hall gallery rail",
					inner,
					level + 1.8,
					-b + 0.5,
					inner,
					level + 1.8,
					b - 0.4,
					0.3,
					oak,
					true
				)
				for z = -b + 1, finish - 0.4, 3 do
					box(
						"Stairwell baluster",
						edge - 0.11,
						edge + 0.11,
						level,
						level + 1.8,
						z - 0.11,
						z + 0.11,
						oak,
						wood,
						true
					)
				end
				for z = -b + 1, b - 1, 3 do
					box(
						"Gallery baluster",
						inner - 0.11,
						inner + 0.11,
						level,
						level + 1.8,
						z - 0.11,
						z + 0.11,
						oak,
						wood,
						true
					)
				end
				box(
					"Loft bed",
					math.min(inner, edge) + 0.3,
					math.max(inner, edge) - 0.3,
					level,
					level + 0.65,
					finish - 4,
					finish - 0.8,
					oak,
					wood,
					false
				)
			end
		end
		-- Roof slope and panel length derived from span and rise. Ridge runs along X.
		local span = b + 1.15
		local angle = math.atan(rise / b)
		local length = span / math.cos(angle)
		local ridge = eave + rise
		local roofTint = if kind == 1 then Color3.fromRGB(143, 112, 63) else slate
		local roofMat = if kind == 1 then Enum.Material.Grass else Enum.Material.Slate
		local roofThickness = if kind == 1 then 1.15 else 0.48
		for _, s in { -1, 1 } do
			local z = s * span / 2
			local y = ridge - span * math.tan(angle) / 2
			if damage == 1 or s < 0 then
				p(
					"Pitched roof plane",
					0,
					y,
					z,
					w + 2.2,
					roofThickness,
					length,
					roofTint,
					roofMat,
					true,
					CFrame.Angles(s * angle, 0, 0)
				)
			else
				local section = (w + 2.2) * 0.33
				for _, x in { -(w + 2.2 - section) / 2, (w + 2.2 - section) / 2 } do
					p(
						"Surviving slate roof",
						x,
						y,
						z,
						section,
						roofThickness,
						length,
						roofTint,
						roofMat,
						true,
						CFrame.Angles(s * angle, 0, 0)
					)
				end
				for x = -a + 1, a - 1, 4 do
					line("Exposed rafter", x, ridge, 0, x, eave, s * b, 0.36, oak, false)
				end
			end
		end
		-- Gable infill courses follow the same roof equation.
		for _, s in { -1, 1 } do
			for i = 0, math.ceil(rise * 2) - 1 do
				local y1 = eave + i * 0.5
				local y2 = math.min(ridge, y1 + 0.5)
				local hz = b * (1 - (y2 - eave) / rise)
				if hz > 0.05 then
					box("Gable infill", s * a - 0.31, s * a + 0.31, y1, y2, -hz, hz, wall, mat, true)
				end
			end
		end
		box("Roof ridge timber", -a - 1.1, a + 1.1, ridge - 0.12, ridge + 0.25, -0.22, 0.22, oak, wood, true)
		-- Chimney above a hearth at the side, outside the stair path.
		local cx = if upper then 0 else -a + 2.3
		local cz = b - 1.7
		box("Hearth base", cx - 1.4, cx + 1.4, floorY, floorY + 0.45, cz - 1.2, cz + 1.0, rock, cobble, true)
		box("Hearth back", cx - 1.4, cx + 1.4, floorY, floorY + 3.4, cz + 0.55, cz + 1.0, rock, cobble, true)
		for _, s in { -1, 1 } do
			box(
				"Hearth jamb",
				cx + s * 1.15 - 0.22,
				cx + s * 1.15 + 0.22,
				floorY,
				floorY + 3.4,
				cz - 0.7,
				cz + 0.55,
				rock,
				cobble,
				true
			)
		end
		box(
			"Chimney stack",
			cx - 1.1,
			cx + 1.1,
			floorY + 3.4,
			ridge + 2.5,
			cz - 0.65,
			cz + 1.0,
			rock,
			cobble,
			true
		)
		box(
			"Chimney coping",
			cx - 1.35,
			cx + 1.35,
			ridge + 2.5,
			ridge + 2.9,
			cz - 0.9,
			cz + 1.25,
			foot,
			cobble,
			true
		)
		box("Abandoned table", -1.5, 1.5, floorY + 1.9, floorY + 2.1, 0.8, 2.4, oak, wood, false)
		for _, x in { -1.2, 1.2 } do
			box("Table leg", x - 0.14, x + 0.14, floorY, floorY + 1.9, 1.4, 1.7, oak, wood, false)
		end
		box("Storage chest", a - 2.9, a - 1.1, floorY, floorY + 1.1, b - 3, b - 1.8, oak, wood, false)
	end
	-- Sparse damp stains near base and beneath the eaves, away from doorways.
	for i = 1, 5 do
		local x = if i % 2 == 0 then -a + 0.5 else a - 0.5
		local z = rng:NextNumber(-b + 1, b - 1)
		p(
			"Low moss staining",
			x,
			0.45,
			z,
			0.14,
			0.28,
			rng:NextNumber(0.7, 1.5),
			moss,
			Enum.Material.Ground,
			false
		)
	end

	-- [Origins18.2.15] Surface details stay within existing plot boundaries.
	-- Independent random stream preserves the original damage layout.
	local detailRng = Random.new(seed + 18215)
	local darkTimber = oak:Lerp(foot, 0.35)
	local weatheredStone = rock:Lerp(foot, 0.4)
	local function cosmetic(label, x, y, z, sx, sy, sz, color, material, rot: CFrame?)
		local obj = p(label, x, y, z, sx, sy, sz, color, material, false, rot)
		obj.CanQuery = false
		obj.CanTouch = false
		return obj
	end
	-- Face patches and irregular exposed masonry, never across door openings.
	for _, side in { -1, 1 } do
		local x = side * (a + (if damage == 3 then -0.02 else 0.36))
		local maxZ = if damage == 3 and side > 0 then b * 0.25 - 0.8 else b - 1
		local maxY = if damage == 3 then (if side > 0 then 2.7 else 5.7) else 8.5
		for j = 1, 5 do
			local z = -b + 1 + (maxZ + b - 1) * j / 6
			local y = floorY + detailRng:NextNumber(0.5, maxY - 0.5)
			cosmetic(
				"Weathered wall patch",
				x,
				y,
				z,
				0.06,
				detailRng:NextNumber(0.35, 0.75),
				detailRng:NextNumber(0.8, 1.6),
				weatheredStone,
				cobble
			)
		end
		-- Low damp patches meet the exterior footing, not the interior floor.
		for j = 1, 3 do
			local z = -b + 1 + (maxZ + b - 1) * j / 4
			cosmetic(
				"Foundation damp moss",
				side * (a + 0.03),
				0.38,
				z,
				0.08,
				0.42,
				1.3,
				moss,
				Enum.Material.Ground
			)
		end
	end
	if damage == 3 then
		-- Resting rubble and snapped posts remain outside the central entry route.
		for j = 1, 4 do
			local z = -b + 2 + j * (b - 3) / 5
			cosmetic(
				"Collapsed wall rubble",
				-a + 1.2,
				floorY + 0.24,
				z,
				1.1,
				0.48,
				0.9,
				weatheredStone,
				cobble,
				CFrame.Angles(0, detailRng:NextNumber(-0.6, 0.6), 0)
			)
		end
		if kind ~= 3 then
			cosmetic(
				"Fallen oak beam",
				-a + 2.3,
				floorY + 0.24,
				-b + 4,
				0.4,
				0.48,
				3.2,
				darkTimber,
				wood,
				CFrame.Angles(0, 0.18, 0)
			)
		end
	else
		-- Door frame is visible without narrowing the original 4.8-stud opening.
		for _, side in { -1, 1 } do
			cosmetic(
				"Weathered door jamb",
				side * 2.57,
				floorY + 4,
				front - 0.39,
				0.32,
				8,
				0.18,
				darkTimber,
				wood
			)
		end
		cosmetic("Door head timber", 0, floorY + 8.18, front - 0.39, 5.46, 0.32, 0.18, darkTimber, wood)
		-- Roof seam strips follow exactly the same slope as the original planes.
		local span = b + 1.15
		local angle = math.atan(rise / b)
		local ridge = eave + rise
		local roofLength = span / math.cos(angle)
		local roofWidth = w + 2.2
		for _, side in { -1, 1 } do
			for j = 1, 5 do
				local x = -roofWidth / 2 + roofWidth * j / 6
				if kind ~= 1 and (damage == 1 or side < 0 or math.abs(x) >= roofWidth * 0.17 + 0.1) then
					cosmetic(
						"Weathered slate seam",
						x,
						ridge - span * math.tan(angle) / 2 + 0.31,
						side * span / 2,
						0.13,
						0.09,
						roofLength - 0.16,
						slate:Lerp(foot, 0.25),
						Enum.Material.Slate,
						CFrame.Angles(side * angle, 0, 0)
					)
				end
			end
		end
		if kind == 2 and upper then
			-- Close the two small returns created by the jettied upper end bays.
			local inner = a - bay
			for _, side in { -1, 1 } do
				box(
					"Jetty hall return infill",
					side * inner - 0.26,
					side * inner + 0.26,
					level,
					eave,
					-b,
					front,
					wall,
					mat,
					true
				)
				cosmetic(
					"Jetty return upright",
					side * inner,
					(level + eave) / 2,
					-b - 0.34,
					0.3,
					eave - level,
					0.2,
					darkTimber,
					wood
				)
			end
		end
		-- Ground-level furnishings tucked beside the front wall, clear of central door and loft stairs.
		local fx = if upper then 3.65 else a - 2.0
		cosmetic("Abandoned low bench", fx, floorY + 0.85, front + 1.4, 1.5, 0.24, 1.1, darkTimber, wood)
		for _, side in { -1, 1 } do
			cosmetic(
				"Bench support",
				fx + side * 0.52,
				floorY + 0.36,
				front + 1.4,
				0.22,
				0.72,
				0.82,
				darkTimber,
				wood
			)
		end
		if kind == 3 then
			cosmetic(
				"Manor woven floor runner",
				0,
				floorY + 0.035,
				front + 4,
				2.4,
				0.07,
				4.8,
				Color3.fromRGB(91, 53, 43),
				Enum.Material.Fabric
			)
		end
	end

	-- [Origins18.2.15.1] Distinct roof silhouettes and architectural massing.
	if damage ~= 3 then
		if kind == 1 then
			-- Thick overlapping thatch courses: outer surface follows the existing roof plane.
			local span = b + 1.15
			local angle = math.atan(rise / b)
			local ridge = eave + rise
			local straw = Color3.fromRGB(155, 119, 64)
			for _, side in { -1, 1 } do
				for j = 1, 7 do
					local distance = span * (j - 0.5) / 7
					local y = ridge - distance * math.tan(angle) + 0.65
					local z = side * distance
					local course = span / (7 * math.cos(angle))
					if damage == 1 or side < 0 then
						cosmetic(
							"Thick thatch course",
							0,
							y,
							z,
							w + 2.15,
							0.52,
							course + 0.1,
							straw:Lerp(foot, j % 3 * 0.09),
							Enum.Material.Grass,
							CFrame.Angles(side * angle, 0, 0)
						)
					else
						local section = (w + 2.2) * 0.33
						for _, x in { -(w + 2.2 - section) / 2, (w + 2.2 - section) / 2 } do
							cosmetic(
								"Surviving thatch course",
								x,
								y,
								z,
								section,
								0.52,
								course + 0.1,
								straw,
								Enum.Material.Grass,
								CFrame.Angles(side * angle, 0, 0)
							)
						end
					end
				end
			end
			cosmetic(
				"Rounded thatch ridge",
				0,
				ridge + 0.58,
				0,
				w + 2.1,
				0.85,
				1.25,
				straw,
				Enum.Material.Grass
			)
			-- Substantial stone plinth on either side of the entrance.
			for _, side in { -1, 1 } do
				local x = side * (a + 3) / 2
				cosmetic(
					"Cottage stone plinth",
					x,
					floorY + 0.85,
					front - 0.38,
					a - 3,
					1.7,
					0.32,
					rock,
					cobble
				)
			end
		elseif kind == 2 and upper then
			-- Projecting end bays and visible supporting brackets within the footprint.
			local inner = a - bay
			for _, side in { -1, 1 } do
				local x = side * (inner + a) / 2
				box(
					"Jetty supported floor",
					x - bay / 2 + 0.4,
					x + bay / 2 - 0.4,
					level - 0.55,
					level,
					-b + 0.35,
					math.min(front, -b + 1.9),
					oak,
					wood,
					true
				)
				cosmetic(
					"Deep jetty fascia",
					x,
					level - 0.4,
					-b - 0.14,
					bay - 0.1,
					0.8,
					0.38,
					darkTimber,
					wood
				)
				for _, offset in { -bay * 0.29, bay * 0.29 } do
					local xx = x + offset
					line(
						"Jetty diagonal support",
						xx,
						level - 3,
						front - 0.16,
						xx,
						level - 0.45,
						-b + 0.12,
						0.46,
						oak,
						false
					)
				end
			end
		elseif kind == 3 then
			-- Broad masonry buttresses at the facade corners, outside the entrance.
			for _, side in { -1, 1 } do
				local x = side * (a - 1.4)
				box(
					"Manor buttress base",
					x - 0.95,
					x + 0.95,
					floorY,
					floorY + 4.8,
					front - 1.25,
					front,
					rock,
					cobble,
					true
				)
				box(
					"Manor buttress upper",
					x - 0.65,
					x + 0.65,
					floorY + 4.8,
					floorY + 8.5,
					front - 0.85,
					front,
					rock,
					cobble,
					true
				)
				cosmetic(
					"Manor stone door pier",
					side * 2.9,
					floorY + 4.1,
					front - 0.42,
					0.65,
					8.2,
					0.55,
					weatheredStone,
					cobble
				)
			end
			cosmetic(
				"Manor dressed stone lintel",
				0,
				floorY + 8.45,
				front - 0.43,
				6.45,
				0.75,
				0.58,
				weatheredStone,
				cobble
			)
		end
	else
		-- Broken wall crowns sit on existing ruin masonry rather than floating.
		for j = 1, 5 do
			local x = 3 + (a - 3) * (j - 0.5) / 5
			local h = 0.35 + (j % 3) * 0.42
			cosmetic(
				"Jagged broken wall crown",
				x,
				floorY + 3 + h / 2,
				front,
				(a - 3) / 5 * 0.82,
				h,
				0.62,
				weatheredStone,
				mat
			)
		end
	end

	model:SetAttribute("ResidentialRevision", "18.2.15.1")

	model:SetAttribute("ResidentialType", kind)
	model:SetAttribute("Deterioration", damage)
	model:SetAttribute("GeneratedParts", count)
	model:SetAttribute("HouseWidth", w)
	model:SetAttribute("HouseDepth", d)
	model:SetAttribute("HouseFront", front)
	model:SetAttribute("HasLoft", upper)
	model.WorldPivot = frame
end

-- Union axis-aligned road rectangles to avoid overlapping/coplanar paving.
-- Outer bridge spans are deliberately omitted; their existing wooden decks stay intact.
function Village.roads(root, streets)
	local group = Instance.new("Folder")
	group.Name, group.Parent = "Unified imperial cobblestone roads", root
	local rects, xs, zs = {}, {}, {}
	for _, r in streets do
		local half = r[5] / 2
		local x1, x2, z1, z2 =
			math.min(r[1], r[3]), math.max(r[1], r[3]), math.min(r[2], r[4]), math.max(r[2], r[4])
		if x1 == x2 then
			x1 -= half
			x2 += half
		else
			z1 -= half
			z2 += half
		end
		table.insert(rects, { x1, x2, z1, z2 })
		xs[x1], xs[x2], zs[z1], zs[z2] = true, true, true, true
	end
	local xList, zList = {}, {}
	for x in xs do
		table.insert(xList, x)
	end
	for z in zs do
		table.insert(zList, z)
	end
	table.sort(xList)
	table.sort(zList)
	local count = 0
	for j = 1, #zList - 1 do
		local z1, z2 = zList[j], zList[j + 1]
		local z = (z1 + z2) / 2
		local startX: number? = nil
		for i = 1, #xList do
			local inside = false
			if i < #xList then
				local x = (xList[i] + xList[i + 1]) / 2
				for _, r in rects do
					if x > r[1] and x < r[2] and z > r[3] and z < r[4] then
						inside = true
						break
					end
				end
			end
			if inside and startX == nil then
				startX = xList[i]
			end
			if not inside and startX ~= nil then
				local finish = xList[i]
				Scenery.part(
					group,
					"Imperial cobblestone surface",
					Vector3.new(finish - startX, 0.26, z2 - z1),
					CFrame.new((finish + startX) / 2, 0.21, z),
					rock,
					Enum.Material.Cobblestone,
					true
				)
				count += 1
				startX = nil
			end
		end
	end
	root:SetAttribute("ImperialRoadSlabs", count)
end
-- Studio-only surface/clearance probes after all world geometry exists.
function Village.audit(root)
	if not game:GetService("RunService"):IsStudio() then
		return
	end
	local floorRay = RaycastParams.new()
	floorRay.FilterType = Enum.RaycastFilterType.Include
	floorRay.FilterDescendantsInstances = { root }
	floorRay.RespectCanCollide = true
	local overlaps = OverlapParams.new()
	overlaps.FilterType = Enum.RaycastFilterType.Include
	overlaps.FilterDescendantsInstances = { root }
	local samples, issues = 0, 0
	local function probe(model, localPosition)
		samples += 1
		local at = model.WorldPivot:PointToWorldSpace(localPosition)
		local hit = workspace:Raycast(at + Vector3.new(0, 0.3, 0), Vector3.new(0, -0.6, 0), floorRay)
		local clear = hit ~= nil and math.abs(hit.Position.Y - at.Y) < 0.15
		for _, item in
			workspace:GetPartBoundsInBox(
				CFrame.new(at + Vector3.new(0, 3.05, 0)),
				Vector3.new(2.5, 5.6, 0.8),
				overlaps
			)
		do
			if item.CanCollide then
				clear = false
				break
			end
		end
		if not clear then
			issues += 1
			warn("[Origins18.2.14] Residential route obstruction", model.Name, at)
		end
	end
	for _, model in root:GetDescendants() do
		if model:IsA("Model") and model:GetAttribute("ResidentialType") ~= nil then
			local front = model:GetAttribute("HouseFront")
			local w = model:GetAttribute("HouseWidth")
			local d = model:GetAttribute("HouseDepth")
			if typeof(front) == "number" and typeof(w) == "number" and typeof(d) == "number" then
				probe(model, Vector3.new(0, 0.8, front + 1.1))
				if model:GetAttribute("HasLoft") == true then
					for _, side in { -1, 1 } do
						probe(model, Vector3.new(side * (w / 2 - 2.5), 12.8, d / 2 - 1.8))
					end
				end
			end
		end
	end
	root:SetAttribute("ResidentialRouteSamples", samples)
	root:SetAttribute("ResidentialRouteObstructions", issues)
	print(
		string.format(
			"[Origins18.2.14] Residential route probes: %d/%d clear; Studio traversal still required",
			samples - issues,
			samples
		)
	)
end
return Village
