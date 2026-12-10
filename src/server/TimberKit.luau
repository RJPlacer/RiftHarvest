-- B5.1: purpose-driven family residence; single stair and connected front gallery.
local Kit = {}
local oak = Color3.fromRGB(74, 53, 38)
local endGrain = Color3.fromRGB(112, 82, 55)
local plaster = Color3.fromRGB(203, 187, 153)
local floorTint = Color3.fromRGB(122, 91, 63)
local iron = Color3.fromRGB(56, 54, 49)
local Players = game:GetService("Players")
local Masonry = require(script.Parent.MasonryKit)
local Roof = require(script.Parent.RoofKit)
local Interior = require(script.Parent.InteriorKit)

local function part(parent, name, frame, size, color, material, solid)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, frame, size
	p.Color, p.Material = color, material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, solid, solid, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function group(parent, name)
	local m = Instance.new("Model")
	m.Name, m.Parent = name, parent
	return m
end
function Kit.beam(parent, frame, a, b, width, depth, name, solid)
	local delta = b - a
	assert(delta.Magnitude > 0.01, "Zero length timber")
	local up = if math.abs(delta.Unit:Dot(Vector3.zAxis)) < 0.01 then Vector3.zAxis else Vector3.yAxis
	return part(
		parent,
		name,
		frame * CFrame.lookAt((a + b) / 2, b, up),
		Vector3.new(width, depth, delta.Magnitude),
		oak,
		Enum.Material.Wood,
		solid
	)
end
local function wood(parent, name, frame, size, solid, tint)
	local position = frame.Position
	local grain = (math.sin(position.X * 1.73 + position.Y * 2.31 + position.Z * 0.81) + 1) * 0.5
	return part(
		parent,
		name,
		frame,
		size,
		tint or oak:Lerp(endGrain, grain * 0.22),
		Enum.Material.Wood,
		solid
	)
end
-- End-grain pegs face both sides of the timber plane; purely decorative.
local function peg(parent, frame, x, y, z)
	local p = wood(
		parent,
		"Oak joinery peg",
		frame * CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0),
		Vector3.new(0.09, 0.15, 0.15),
		false,
		endGrain
	)
	p.Shape = Enum.PartType.Cylinder
end
local function floor(parent, frame, x1, x2, z1, z2, top, name)
	return part(
		parent,
		name,
		frame * CFrame.new((x1 + x2) / 2, top - 0.28, (z1 + z2) / 2),
		Vector3.new(x2 - x1, 0.56, z2 - z1),
		floorTint,
		Enum.Material.WoodPlanks,
		true
	)
end
-- One framed panel, in local XY; an optional rectangular opening is omitted from the infill.
-- Studs, rails and braces remain on the wall plane, never inside its opening.
function Kit.panel(parent, frame, width, height, opening)
	assert(width >= 2 and height >= 2, "Invalid panel")
	local model = group(parent, "Oak framing and lime plaster")
	local left, right = -width / 2, width / 2
	local cutsX, cutsY = { left, right }, { 0, height }
	if opening then
		assert(
			opening.x1 > left and opening.x2 < right and opening.y1 >= 0 and opening.y2 < height,
			"Invalid opening"
		)
		table.insert(cutsX, 2, opening.x1)
		table.insert(cutsX, 3, opening.x2)
		if opening.y1 > 0 then
			table.insert(cutsY, #cutsY, opening.y1)
		end
		table.insert(cutsY, #cutsY, opening.y2)
	end
	for i = 1, #cutsX - 1 do
		for j = 1, #cutsY - 1 do
			local x1, x2, y1, y2 = cutsX[i], cutsX[i + 1], cutsY[j], cutsY[j + 1]
			local x, y = (x1 + x2) / 2, (y1 + y2) / 2
			if not opening or x <= opening.x1 or x >= opening.x2 or y <= opening.y1 or y >= opening.y2 then
				part(
					model,
					"Lime plaster infill",
					frame * CFrame.new(x, y, 0),
					Vector3.new(x2 - x1, y2 - y1, 0.42),
					plaster:Lerp(
						floorTint,
						((i + j) % 3) * 0.055
							+ (math.sin(frame.Position.X + frame.Position.Z * 0.63) + 1) * 0.025
					),
					Enum.Material.Concrete,
					true
				)
			end
		end
	end
	for _, x in { left, right } do
		wood(
			model,
			"Principal post",
			frame * CFrame.new(x, height / 2, 0),
			Vector3.new(0.56, height, 0.66),
			true
		)
		for _, side in { -1, 1 } do
			for _, y in { 0.48, height - 0.48 } do
				peg(model, frame, x, y, side * 0.34)
			end
		end
	end
	wood(model, "Wall plate", frame * CFrame.new(0, height - 0.25, 0), Vector3.new(width, 0.5, 0.64), true)
	local function rail(x1, x2, y)
		wood(
			model,
			"Framing rail",
			frame * CFrame.new((x1 + x2) / 2, y, 0),
			Vector3.new(x2 - x1, 0.38, 0.58),
			false
		)
	end
	if opening then
		for _, x in { opening.x1 - 0.19, opening.x2 + 0.19 } do
			wood(
				model,
				"Opening jamb",
				frame * CFrame.new(x, height / 2, 0),
				Vector3.new(0.38, height, 0.64),
				true
			)
			for _, side in { -1, 1 } do
				peg(model, frame, x, opening.y2 + 0.19, side * 0.33)
				if opening.y1 > 0.3 then
					peg(model, frame, x, opening.y1 - 0.19, side * 0.33)
				end
			end
		end
		rail(opening.x1, opening.x2, opening.y2 + 0.19)
		if opening.y1 > 0 then
			rail(opening.x1, opening.x2, opening.y1 - 0.19)
		end
		rail(left, opening.x1, 0.22)
		rail(opening.x2, right, 0.22)
		for _, bounds in { { left, opening.x1 }, { opening.x2, right } } do
			local x1, x2 = bounds[1], bounds[2]
			if x2 - x1 > 1.2 then
				Kit.beam(
					model,
					frame,
					Vector3.new(x1 + 0.25, 0.45, 0),
					Vector3.new(x2 - 0.25, math.min(height - 0.5, 3.4), 0),
					0.38,
					0.57,
					"Diagonal brace",
					false
				)
			end
		end
	else
		rail(left, right, 0.22)
		rail(left, right, height * 0.48)
		local n = math.max(1, math.floor(width / 3))
		for i = 1, n - 1 do
			wood(
				model,
				"Intermediate stud",
				frame * CFrame.new(left + width * i / n, height / 2, 0),
				Vector3.new(0.33, height, 0.55),
				false
			)
		end
		for _, s in { -1, 1 } do
			Kit.beam(
				model,
				frame,
				Vector3.new(s * (width / 2 - 0.3), 0.5, 0),
				Vector3.new(s * width * 0.13, height * 0.48, 0),
				0.36,
				0.6,
				"Diagonal brace",
				false
			)
		end
	end
	return model
end
function Kit.window(parent, frame, width, height)
	local m = group(parent, "Timber mullioned window")
	-- Projecting frame and sill, with a secondary mullion face and visible pegged joints.
	for _, side in { -1, 1 } do
		wood(
			m,
			"Window outer jamb",
			frame * CFrame.new(side * (width / 2 + 0.09), height / 2, 0),
			Vector3.new(0.25, height + 0.32, 0.8),
			false
		)
		for _, face in { -1, 1 } do
			peg(m, frame, side * (width / 2 + 0.09), height - 0.12, face * 0.41)
		end
	end
	wood(
		m,
		"Projecting window head",
		frame * CFrame.new(0, height + 0.13, 0),
		Vector3.new(width + 0.55, 0.26, 0.89),
		false
	)
	for i = 1, 3 do
		local x = -width / 2 + i * width / 4
		wood(m, "Carved mullion", frame * CFrame.new(x, height / 2, 0), Vector3.new(0.23, height, 0.46), true)
	end
	wood(m, "Window crossrail", frame * CFrame.new(0, height * 0.52, 0), Vector3.new(width, 0.24, 0.48), true)
	wood(
		m,
		"Projecting sill",
		frame * CFrame.new(0, -0.13, 0),
		Vector3.new(width + 0.55, 0.29, 1.02),
		true,
		endGrain
	)
	local guard = part(
		m,
		"Window safety collision",
		frame * CFrame.new(0, height / 2, 0),
		Vector3.new(width, height, 0.1),
		oak,
		Enum.Material.Wood,
		true
	)
	guard.Transparency, guard.CastShadow = 1, false
	return m
end
function Kit.door(parent, frame, width, height)
	local m = group(parent, "Working oak entrance")
	local leaf = group(m, "Ledged plank door")
	local hinge = frame * CFrame.new(-width / 2, 0, 0)
	local backing = wood(
		leaf,
		"Solid door",
		hinge * CFrame.new(width / 2, height / 2, 0),
		Vector3.new(width - 0.07, height - 0.08, 0.28),
		true,
		floorTint
	)
	leaf.PrimaryPart = backing
	for i = 1, 7 do
		wood(
			leaf,
			"Door plank",
			hinge * CFrame.new((i - 0.5) * width / 7, height / 2, 0.18),
			Vector3.new(width / 7 - 0.035, height - 0.12, 0.13),
			false,
			floorTint:Lerp(oak, (i % 3) * 0.14)
		)
	end
	for _, y in { 1.2, height - 1.2 } do
		part(
			leaf,
			"Iron hinge strap",
			hinge * CFrame.new(width / 2, y, 0.28),
			Vector3.new(width * 0.86, 0.2, 0.12),
			iron,
			Enum.Material.Metal,
			false
		)
	end
	for _, side in { -1, 1 } do
		part(
			leaf,
			"Iron handle",
			hinge * CFrame.new(width - 0.65, height * 0.43, side * 0.32),
			Vector3.new(0.16, 0.52, 0.18),
			iron,
			Enum.Material.Metal,
			false
		)
	end
	local closed = hinge:ToObjectSpace(leaf:GetPivot())
	local opened = false
	local controls = {}
	local function toggle()
		-- The door swings toward local +Z; keep the full swept rectangle clear.
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local v = frame:PointToObjectSpace(root.Position)
				if
					math.abs(v.X) <= width / 2 + 1.3
					and v.Z >= -1.25
					and v.Z <= width + 1.25
					and v.Y > -2
					and v.Y < height + 2
				then
					print("[Origins19.0-B3] Step clear of the door swing and press E again")
					return
				end
			end
		end
		opened = not opened
		leaf:PivotTo(hinge * CFrame.Angles(0, if opened then -math.pi / 2 else 0, 0) * closed)
		m:SetAttribute("Open", opened)
		for _, control in controls do
			control.ActionText = if opened then "Close door" else "Open door"
		end
	end
	for _, side in { -1, 1 } do
		local p = wood(
			m,
			"Door interaction anchor",
			frame * CFrame.new(0, 2.8, side * (width + 2)),
			Vector3.new(0.3, 0.3, 0.3),
			false
		)
		p.Transparency, p.CastShadow = 1, false
		local control = Instance.new("ProximityPrompt")
		control.ActionText, control.ObjectText = "Open door", "Wealden oak entrance"
		control.MaxActivationDistance, control.RequiresLineOfSight = 8, false
		control.Parent = p
		control.Triggered:Connect(toggle)
		table.insert(controls, control)
	end
	m:SetAttribute("Open", false)
	return m
end
local function rail(parent, frame, x1, x2, z1, z2, y)
	local a, b = Vector3.new(x1, y + 2.55, z1), Vector3.new(x2, y + 2.55, z2)
	Kit.beam(parent, frame, a, b, 0.34, 0.4, "Guard rail", true)
	local n = math.max(1, math.ceil((b - a).Magnitude / 1.4))
	for i = 0, n do
		local v = a:Lerp(b, i / n)
		wood(
			parent,
			"Guard baluster",
			frame * CFrame.new(v.X, y + 1.3, v.Z),
			Vector3.new(0.23, 2.6, 0.23),
			true
		)
	end
end
-- A three-bay Wealden-inspired house. All walk surfaces use native server geometry.
function Kit.wealden(parent, frame)
	local m = group(parent, "Wealden hall house / three bays")
	local ground, upper, eave = 0.7, 9.4, 18.2
	local rear = -13.2
	local front = 8
	local jetty = 9.8
	local halfWell = 3.2
	local stairX = -14.5
	local galleryBack, galleryFront = 1.0, 5.8
	local stairWidth = 6.0
	local stairStart, stairEnd, steps = 3.0, -8.7, 14
	local stairRun = (stairStart - stairEnd) / steps
	local stairRise = (upper - ground) / steps
	local hallFront = 6.0
	local probes = {}
	local function probe(x, y, z)
		table.insert(probes, Vector3.new(x, y, z))
	end
	-- Reuse B1 stone foundations. No EditableMesh renderer is required in this preview.
	for _, s in { -1, 1 } do
		Masonry.wall(
			m,
			frame * CFrame.new(0, -1.5, if s == 1 then front - 0.3 else rear + 0.3),
			36,
			2,
			1.1,
			190300 + s
		)
		Masonry.wall(
			m,
			frame * CFrame.new(s * 17.7, -1.5, (front + rear) / 2) * CFrame.Angles(0, math.pi / 2, 0),
			front - rear - 1.7,
			2,
			1.1,
			190310 + s
		)
	end
	floor(m, frame, -18, 18, rear, front, ground, "Continuous ground floor")
	floor(m, frame, -3.2, 3.2, 8, 11, 0.35, "Entrance timber step")
	local function panelAt(x, z, y, yaw, w, h, opening)
		return Kit.panel(m, frame * CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0), w, h, opening)
	end
	local windowOpening = { x1 = -2.0, x2 = 2.0, y1 = 2.8, y2 = 5.5 }
	for _, s in { -1, 1 } do
		local x = s * 12
		panelAt(x, 8, ground, 0, 12, upper - ground, windowOpening)
		Kit.window(m, frame * CFrame.new(x, ground + 2.8, 8), 4, 2.7)
		panelAt(x, 9.8, upper, 0, 12, eave - upper, windowOpening)
		Kit.window(m, frame * CFrame.new(x, upper + 2.8, 9.8), 4, 2.7)
		panelAt(x, rear, ground, 0, 12, upper - ground, windowOpening)
		Kit.window(m, frame * CFrame.new(x, ground + 2.8, rear), 4, 2.7)
		panelAt(x, rear, upper, 0, 12, eave - upper, windowOpening)
		Kit.window(m, frame * CFrame.new(x, upper + 2.8, rear), 4, 2.7)
		panelAt(s * 18, (front + rear) / 2, ground, math.pi / 2, front - rear, upper - ground, nil)
		panelAt(s * 18, (jetty + rear) / 2, upper, math.pi / 2, jetty - rear, eave - upper, windowOpening)
		Kit.window(
			m,
			frame * CFrame.new(s * 18, upper + 2.8, (jetty + rear) / 2) * CFrame.Angles(0, math.pi / 2, 0),
			4,
			2.7
		)
		-- Upper rooms follow the family's circulation plan, not facade symmetry.
		if s < 0 then
			-- Keep the six-stud stair near the outer wall; the inner gallery is 5.3 studs wide.
			floor(m, frame, -18, stairX - halfWell, rear, jetty, upper, "Outer stair edge closure")
			floor(m, frame, stairX + halfWell, -6, rear, jetty, upper, "Wide left chamber circulation")
			floor(
				m,
				frame,
				stairX - halfWell,
				stairX + halfWell,
				rear,
				stairEnd,
				upper,
				"Stair upper landing"
			)
			floor(
				m,
				frame,
				stairX - halfWell,
				stairX + halfWell,
				stairStart,
				jetty,
				upper,
				"Left sleeping bay floor"
			)
			local stairs = group(m, "Open oak staircase with twin stringers")
			for i = 1, steps do
				local top = ground + stairRise * i
				local z = stairStart - (i - 0.5) * stairRun
				-- Native collidable treads; the space below is deliberately open.
				wood(
					stairs,
					"Open oak stair tread",
					frame * CFrame.new(stairX, top - 0.145, z),
					Vector3.new(stairWidth, 0.29, stairRun + 0.035),
					true,
					floorTint:Lerp(oak, (i % 4) * 0.045)
				)
				wood(
					stairs,
					"Tread nosing",
					frame * CFrame.new(stairX, top - 0.10, z + stairRun / 2),
					Vector3.new(stairWidth + 0.05, 0.19, 0.10),
					false,
					endGrain
				)
				for _, offset in { -2.3, 0, 2.3 } do
					probe(stairX + offset, top, z)
				end
			end
			for _, edge in { -1, 1 } do
				local xx = stairX + edge * (stairWidth / 2 - 0.25)
				Kit.beam(
					stairs,
					frame,
					Vector3.new(xx, ground + 0.06, stairStart - stairRun / 2),
					Vector3.new(xx, upper - 0.54, stairEnd + stairRun / 2),
					0.40,
					0.50,
					"Continuous oak stair stringer",
					false
				)
				local railX = stairX + edge * (halfWell - 0.05)
				local firstY, lastY = ground + stairRise, upper
				local firstZ, lastZ = stairStart - stairRun / 2, stairEnd + stairRun / 2
				Kit.beam(
					stairs,
					frame,
					Vector3.new(railX, firstY + 2.55, firstZ),
					Vector3.new(railX, lastY + 2.55, lastZ),
					0.28,
					0.32,
					"Sloping oak handrail",
					true
				)
				for _, i in { 1, 4, 7, 10, 14 } do
					local z = stairStart - (i - 0.5) * stairRun
					local y = ground + stairRise * i
					wood(
						stairs,
						"Stair handrail newel",
						frame * CFrame.new(railX, y + 1.27, z),
						Vector3.new(0.28, 2.54, 0.28),
						true
					)
				end
				-- Upper guard rails stay outside the walking lane. Rear end is open.
				if edge == 1 then
					rail(m, frame, stairX + halfWell, stairX + halfWell, stairEnd, stairStart, upper)
				end
			end
			rail(m, frame, stairX - halfWell, stairX + halfWell, stairStart, stairStart, upper)
			for _, z in { -12.3, -10.8, -9.4 } do
				for _, offset in { -2.3, 0, 2.3 } do
					probe(stairX + offset, upper, z)
				end
			end
			for _, z in { 3.7, 5.0, 6.6 } do
				for _, offset in { -2.3, 0, 2.3 } do
					probe(stairX + offset, ground, z)
				end
			end
			for _, xx in { -7.5, -10, -12.5, stairX } do
				probe(xx, ground, 4.7)
			end
			for _, z in { -10.8, -5, 0, 3.4 } do
				for _, xx in { -10, -7.5 } do
					probe(xx, upper, z)
				end
			end
		else
			-- The former second stairwell becomes a continuous sleeping/storage floor.
			floor(m, frame, 6, 18, rear, jetty, upper, "Continuous right chamber floor")
			for _, z in { -10.8, -5, 0, 3.4 } do
				for _, xx in { 7.5, 10, 14.5 } do
					probe(xx, upper, z)
				end
			end
		end
		-- Stop the hall-side guard at the gallery opening; both rooms remain connected.
		rail(m, frame, s * 6, s * 6, rear + 0.4, galleryBack, upper)
		-- Jetty fascia and projecting joists below the upper floor.
		wood(
			m,
			"Jetty bressummer",
			frame * CFrame.new(x, upper - 0.48, 9.55),
			Vector3.new(12.45, 0.78, 0.74),
			false
		)
		wood(
			m,
			"Jetty fascia molding",
			frame * CFrame.new(x, upper - 0.13, 9.76),
			Vector3.new(12.45, 0.18, 0.28),
			false,
			endGrain
		)
		for i = 0, 6 do
			local xx = x - 5.55 + i * 1.85
			wood(
				m,
				"Exposed jetty joist",
				frame * CFrame.new(xx, upper - 0.46, 8.7),
				Vector3.new(0.48, 0.54, 2.65),
				false,
				endGrain
			)
		end
		for _, xx in { x - 5.5, x, x + 5.5 } do
			Kit.beam(
				m,
				frame,
				Vector3.new(xx, upper - 2.1, 8.05),
				Vector3.new(xx, upper - 1.15, 8.55),
				0.48,
				0.58,
				"Jetty knee bracket lower",
				false
			)
			Kit.beam(
				m,
				frame,
				Vector3.new(xx, upper - 1.15, 8.55),
				Vector3.new(xx, upper - 0.5, 9.55),
				0.48,
				0.58,
				"Jetty knee bracket upper",
				false
			)
		end
		-- Close the short return from the recessed hall facade to each upper jetty.
		panelAt(s * 6, (hallFront + 9.8) / 2, upper, math.pi / 2, 9.8 - hallFront, eave - upper, nil)
		panelAt(s * 6, (hallFront + 8) / 2, ground, math.pi / 2, 8 - hallFront, upper - ground, nil)
		-- Keep the lower hall-to-end-bay passages open, with posts only at the front/rear.
		for _, z in { rear + 0.5, hallFront } do
			wood(
				m,
				"Hall principal post",
				frame * CFrame.new(s * 6, (ground + eave) / 2, z),
				Vector3.new(0.72, eave - ground, 0.72),
				true
			)
		end
	end
	-- Hall-edge girders and intermediate posts give the upper floors a visible load path.
	-- Keep the posts away from the front stair approach and the principal transverse aisle.
	for _, side in { -1, 1 } do
		wood(
			m,
			"Upper bay edge girder",
			frame * CFrame.new(side * 6, upper - 0.28, (rear + hallFront) / 2),
			Vector3.new(0.62, 0.56, hallFront - rear),
			true
		)
		wood(
			m,
			"Upper floor support post",
			frame * CFrame.new(side * 6, (ground + upper - 0.56) / 2, -6.8),
			Vector3.new(0.58, upper - 0.56 - ground, 0.58),
			true
		)
	end
	-- A front gallery spans between the end bays, behind the existing hall window.
	-- Rear hearth and tall central hall stay open. The floor and its edge beams share the same depth.
	floor(m, frame, -6, 6, galleryBack, galleryFront, upper, "Connecting upper front gallery")
	for _, z in { galleryBack + 0.15, galleryFront - 0.15 } do
		wood(
			m,
			"Gallery spanning oak beam",
			frame * CFrame.new(0, upper - 0.28, z),
			Vector3.new(12.6, 0.56, 0.3),
			true
		)
	end
	for i = 1, 5 do
		wood(
			m,
			"Gallery cross joist",
			frame * CFrame.new(-6 + i * 2, upper - 0.44, (galleryBack + galleryFront) / 2),
			Vector3.new(0.28, 0.24, galleryFront - galleryBack),
			false
		)
	end
	rail(m, frame, -6, 6, galleryBack, galleryBack, upper)
	-- No front rail is needed: the original exterior hall wall closes that side.
	for _, z in { 2.1, 3.4, 4.8 } do
		for _, xx in { -5, -2.5, 0, 2.5, 5 } do
			probe(xx, upper, z)
		end
	end
	for _, z in { 2.1, 3.4, 4.8 } do
		probe(0, ground, z)
	end
	-- Central hall facade: a square-headed door below a tall mullioned hall window.
	panelAt(0, hallFront, ground, 0, 12, upper - ground, { x1 = -2.3, x2 = 2.3, y1 = 0, y2 = 6.8 })
	Kit.door(m, frame * CFrame.new(0, ground, hallFront), 4.6, 6.8)
	panelAt(0, hallFront, upper, 0, 12, eave - upper, { x1 = -3.2, x2 = 3.2, y1 = 1.0, y2 = 6.2 })
	Kit.window(m, frame * CFrame.new(0, upper + 1, hallFront), 6.4, 5.2)
	-- B5: rear hall wall follows the hearth and flue plan, not the old decorative chimney.
	panelAt(0, rear, ground, 0, 12, upper - ground, { x1 = -3.15, x2 = 3.15, y1 = 0, y2 = 5.62 })
	panelAt(0, rear, upper, 0, 4.8, eave - upper, nil)
	for _, side in { -1, 1 } do
		panelAt(side * 4.2, rear, upper, 0, 3.6, eave - upper, { x1 = -1.05, x2 = 1.05, y1 = 1.8, y2 = 5.0 })
		Kit.window(m, frame * CFrame.new(side * 4.2, upper + 1.8, rear), 2.1, 3.2)
	end
	-- Continuous front plate flies over the recessed hall; braces spring from the end bays.
	wood(
		m,
		"Continuous flying wall plate",
		frame * CFrame.new(0, eave - 0.18, 9.8),
		Vector3.new(36.7, 0.65, 0.72),
		false
	)
	for _, s in { -1, 1 } do
		Kit.beam(
			m,
			frame,
			Vector3.new(s * 6, eave - 3.9, 9.8),
			Vector3.new(s * 1.9, eave - 0.2, 9.8),
			0.58,
			0.62,
			"Flying plate brace",
			false
		)
		-- Short truss ties at eaves, never crossing lower walking space.
		wood(
			m,
			"Hall tie beam",
			frame * CFrame.new(s * 6, eave - 0.45, (jetty + rear) / 2),
			Vector3.new(0.65, 0.72, jetty - rear + 0.7),
			false
		)
	end
	-- B4 roof envelope remains unchanged; the single-stair interior is planned first.
	local run, ridgeZ = (jetty - rear) / 2, (jetty + rear) / 2
	local rise = run
	local ridgeY = eave + rise
	-- Furnish the approved floor plan before completing the external roof envelope.
	local stackHeight = ridgeY + 1.8 - ground
	local hearth = Interior.hearth(m, frame * CFrame.new(0, ground, rear), stackHeight)
	Interior.furnish(m, frame, ground, upper)
	local roof = Roof.gable(m, frame, 36, eave, jetty, rear, rise, "clay", true, 190400)
	-- Close both gables under the new pitch. Narrow courses stay behind the rake timbers.
	for _, side in { -1, 1 } do
		for i = 1, 40 do
			local h = rise / 40
			local y = eave + (i - 0.5) * h
			local w = 2 * run * (1 - (i - 0.5) / 40)
			part(
				m,
				"Gable plaster infill",
				frame * CFrame.new(side * 18, y, ridgeZ),
				Vector3.new(0.42, h + 0.01, w),
				plaster,
				Enum.Material.Concrete,
				true
			)
		end
		for _, zSide in { -1, 1 } do
			Kit.beam(
				m,
				frame,
				Vector3.new(side * 18.15, eave, ridgeZ + zSide * run),
				Vector3.new(side * 18.15, ridgeY, ridgeZ),
				0.48,
				0.5,
				"Gable rake timber",
				false
			)
			Kit.beam(
				m,
				frame,
				Vector3.new(side * 18.15, eave + 0.3, ridgeZ + zSide * run * 0.62),
				Vector3.new(side * 18.15, eave + rise * 0.66, ridgeZ),
				0.39,
				0.44,
				"Gable diagonal brace",
				false
			)
		end
		wood(
			m,
			"Gable king post",
			frame * CFrame.new(side * 18.15, eave + rise / 2, ridgeZ),
			Vector3.new(0.56, rise, 0.5),
			false
		)
	end
	m:SetAttribute("RoofRevision", "19.0-B4")
	m:SetAttribute("RoofTileCount", roof:GetAttribute("RoofTileCount"))
	print(
		string.format(
			"[Origins19.0-B4] Roof pitch %.1f degrees; %d shingles; connected rear chimney ready",
			roof:GetAttribute("RoofPitchDegrees"),
			roof:GetAttribute("RoofTileCount")
		)
	)
	for _, x in { -4, 0, 4 } do
		probe(x, ground, 0)
		probe(x, ground, -4)
	end
	-- Furnished hall approach and aisle are also part of acceptance.
	for _, z in { -9.8, -8.8, -6.5, -2.5, 2.5 } do
		probe(0, ground, z)
		probe(2.1, ground, z)
	end
	-- Ground route into the food bay, and upper route to both front sleeping areas.
	for _, xx in { 4, 6.5, 8.5 } do
		probe(xx, ground, -4)
	end
	for _, xx in { -10, -8, 8, 10, 12.5 } do
		probe(xx, upper, 4.6)
	end
	-- Check floor surfaces and vertical clearance, independent of client mesh budgets.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { m }
	params.RespectCanCollide = true
	local failures, headroom = 0, 0
	for _, localPoint in probes do
		local pos = frame:PointToWorldSpace(localPoint)
		local hit = workspace:Raycast(pos + frame.UpVector * 0.18, -frame.UpVector * 0.42, params)
		if not hit or (hit.Position - pos).Magnitude > 0.12 then
			failures += 1
		end
		if workspace:Raycast(pos + frame.UpVector * 0.22, frame.UpVector * 7.78, params) then
			headroom += 1
		end
	end
	-- Sample the open throat and flue with connected segments after all geometry exists.
	local points = { Vector3.new(0, ground + 3.8, rear - 1.10) }
	for i = 1, 7 do
		table.insert(points, Vector3.new(0, ground + 4.69 + (i - 0.5) * 0.46, rear - 1.10 - 1.62 * i / 7))
	end
	table.insert(points, Vector3.new(0, ground + stackHeight + 0.62, rear - 2.72))
	local flueFailures = 0
	for i = 2, #points do
		local a = frame:PointToWorldSpace(points[i - 1])
		local b = frame:PointToWorldSpace(points[i])
		if workspace:Raycast(a, b - a, params) then
			flueFailures += 1
		end
	end
	hearth:SetAttribute("FlueProbeFailures", flueFailures)
	m:SetAttribute("InteriorRevision", "19.0-B5.1")
	m:SetAttribute("PrimaryStairCount", 1)
	m:SetAttribute("GalleryDepth", galleryFront - galleryBack)
	m:SetAttribute("LeftUpperCirculationWidth", -6 - (stairX + halfWell))
	m:SetAttribute("FlueProbeFailures", flueFailures)
	print(
		string.format(
			"[Origins19.0-B5.1] Connected flue probe failures %d/%d; inspect furnished house and hearth control",
			flueFailures,
			#points - 1
		)
	)
	m:SetAttribute("FloorProbeCount", #probes)
	m:SetAttribute("FloorProbeFailures", failures)
	m:SetAttribute("HeadroomProbeFailures", headroom)
	m:SetAttribute("TimberRevision", "19.0-B5.1")
	print(
		string.format(
			"[Origins19.0-B5.1] floor failures %d/%d; headroom failures %d/%d; walk single stair, gallery and both chambers",
			failures,
			#probes,
			headroom,
			#probes
		)
	)
	return m
end
return Kit
