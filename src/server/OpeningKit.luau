-- B2: reusable Gothic openings. All dimensions are in studs; frame origin is at threshold.
local Kit = {}
local CollectionService = game:GetService("CollectionService")
local stone = Color3.fromRGB(129, 123, 111)
local trim = Color3.fromRGB(168, 156, 136)
local oak = Color3.fromRGB(88, 59, 38)
local iron = Color3.fromRGB(54, 53, 49)
local glass = Color3.fromRGB(151, 192, 199)
-- Equilateral pointed arch, inset to avoid the chord-shaped native stone proxies.
local function profileTop(span, spring, x)
	local a = span / 2
	return spring + math.sqrt(math.max(0, (2 * a) ^ 2 - (a + math.abs(x)) ^ 2))
end
local function clearance(span)
	return math.max(0.09, span * 0.018)
end
local tag = "RiftOpeningsB2"
local function group(parent, name)
	local model = Instance.new("Model")
	model.Name, model.Parent = name, parent
	return model
end
local function part(parent, name, frame, size, color, material, solid)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, frame, size
	p.Color, p.Material = color, material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, solid, solid, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function stonePart(parent, name, frame, size, color, solid)
	return part(parent, name, frame, size, color, Enum.Material.Limestone, solid)
end
-- Pointed equilateral arch: inner radius 2a, outer radius 2.24a.
-- Geometry profiles are generated from the same exact mathematical curves in the OBJ library.
function Kit.arch(parent, frame, span, spring, depth)
	assert(span >= 3 and spring >= 3 and depth >= 0.8, "Invalid arch dimensions")
	local m = group(parent, "Pointed Gothic opening")
	local a = span / 2
	local thickness = a * 0.24
	local outerRise = math.sqrt(2.24 ^ 2 - 1) * a
	for _, s in { -1, 1 } do
		local x = s * (a + thickness / 2)
		stonePart(
			m,
			"Masonry jamb",
			frame * CFrame.new(x, spring / 2, 0),
			Vector3.new(thickness, spring, depth),
			stone,
			true
		)
		for _, z in { -1, 1 } do
			stonePart(
				m,
				"Jamb inset molding",
				frame * CFrame.new(x, spring / 2, z * (depth / 2 + 0.07)),
				Vector3.new(thickness * 0.56, spring, 0.18),
				trim,
				false
			)
		end
		stonePart(
			m,
			"Jamb plinth",
			frame * CFrame.new(x, 0.22, 0),
			Vector3.new(thickness + 0.22, 0.44, depth + 0.36),
			trim,
			true
		)
		stonePart(
			m,
			"Jamb base molding",
			frame * CFrame.new(x, 0.49, 0),
			Vector3.new(thickness + 0.12, 0.16, depth + 0.24),
			stone,
			false
		)
		for _, face in { -1, 1 } do
			local z = face * (depth / 2 + 0.13)
			stonePart(
				m,
				"Jamb raised outer molding",
				frame * CFrame.new(x + s * thickness * 0.22, spring / 2, z),
				Vector3.new(thickness * 0.19, spring - 0.65, 0.18),
				trim,
				false
			)
		end
		stonePart(
			m,
			"Springing capital",
			frame * CFrame.new(x, spring - 0.16, 0),
			Vector3.new(thickness + 0.2, 0.32, depth + 0.22),
			trim,
			false
		)
	end
	local ring = group(m, "Segmented arch ring")
	local anchor = stonePart(
		ring,
		"Mesh anchor",
		frame * CFrame.new(0, spring + outerRise / 2, 0),
		Vector3.new(2 * 2.24 * a - 2 * a, outerRise, depth),
		trim,
		false
	)
	anchor.Transparency, anchor.CastShadow = 1, false
	ring:SetAttribute("OpeningKind", "PointedRing")
	-- Native voussoir proxies stay collidable; only their visual layer is replaced by the mesh.
	for _, s in { -1, 1 } do
		for j = 0, 9 do
			local f0, f1 = j / 10, (j + 1) / 10
			local function center(f)
				local inner = math.pi - (math.pi / 3) * f
				local outer = math.pi - (math.pi - math.acos(-1 / 2.24)) * f
				return Vector3.new(
					s * a * (1 + (2 * math.cos(inner) + 2.24 * math.cos(outer)) / 2),
					spring + a * (2 * math.sin(inner) + 2.24 * math.sin(outer)) / 2,
					0
				)
			end
			local p, q = center(f0), center(f1)
			local d = q - p
			local rot = math.atan2(d.Y, d.X)
			local obj = stonePart(
				ring,
				"Native voussoir",
				frame * CFrame.new((p + q) / 2) * CFrame.Angles(0, 0, rot),
				Vector3.new(d.Magnitude + 0.035, thickness * 0.93, depth * 0.96),
				stone:Lerp(trim, (j % 3) * 0.15),
				true
			)
			obj:SetAttribute("OpeningFallback", true)
			-- Two bands on each exposed face; neither projects into the clear opening.
			for _, face in { -1, 1 } do
				local outward = Vector3.new(-math.sin(rot), math.cos(rot), 0) * -s
				for _, band in { 0.10, 0.32 } do
					local pos = (p + q) / 2
						+ outward * thickness * band
						+ Vector3.new(0, 0, face * (depth / 2 + 0.07))
					stonePart(
						ring,
						"Raised archivolt molding",
						frame * CFrame.new(pos) * CFrame.Angles(0, 0, rot),
						Vector3.new(d.Magnitude + 0.045, thickness * 0.17, 0.16),
						trim,
						false
					)
				end
			end
		end
	end
	CollectionService:AddTag(ring, tag)
	return m
end
-- Four-lobed tracery, with an open center, plus slender window mullions.
function Kit.window(parent, frame, span, sill, spring, depth)
	local m = group(parent, "Gothic tracery window")
	Kit.arch(m, frame * CFrame.new(0, sill, 0), span, spring, depth)
	stonePart(
		m,
		"Window sill",
		frame * CFrame.new(0, sill - 0.15, 0),
		Vector3.new(span * 1.34, 0.3, depth + 0.48),
		trim,
		true
	)
	local foil = group(m, "Quatrefoil tracery")
	local diameter = span * 0.53
	local centerY = sill + spring + span * 0.25
	local anchor = stonePart(
		foil,
		"Mesh anchor",
		frame * CFrame.new(0, centerY, 0),
		Vector3.new(diameter, diameter, depth * 0.56),
		trim,
		false
	)
	anchor.Transparency, anchor.CastShadow = 1, false
	foil:SetAttribute("OpeningKind", "Quatrefoil")
	for j = 0, 23 do
		local function point(t)
			local theta = t * 2 * math.pi / 24
			local r = (0.78 + 0.17 * math.cos(4 * theta)) * diameter / 2
			return Vector3.new(math.cos(theta) * r, math.sin(theta) * r + centerY, 0)
		end
		local p, q = point(j), point(j + 1)
		local d = q - p
		local obj = stonePart(
			foil,
			"Native tracery segment",
			frame * CFrame.new((p + q) / 2) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)),
			Vector3.new(d.Magnitude + 0.04, diameter * 0.09, depth * 0.54),
			trim,
			false
		)
		obj:SetAttribute("OpeningFallback", true)
	end
	CollectionService:AddTag(foil, tag)
	for _, s in { -1, 1 } do
		local x = s * span * 0.23
		local h = centerY - diameter * 0.35 - sill
		stonePart(
			m,
			"Slender mullion",
			frame * CFrame.new(x, sill + h / 2, 0),
			Vector3.new(span * 0.065, h, depth * 0.55),
			trim,
			true
		)
	end
	-- Glass sits inside the stone profile, behind the tracery; no rectangular pane extends outside the arch.
	local glazing = group(m, "Leaded Gothic glazing")
	local inset = clearance(span)
	local half = span / 2 - inset
	local count = 64
	local pitch = 2 * half / count
	for j = 0, count - 1 do
		local x0 = -half + j * pitch
		local x1 = x0 + pitch
		local top = sill + profileTop(span, spring, math.max(math.abs(x0), math.abs(x1))) - inset
		local bottom = sill + 0.04
		local pane = part(
			glazing,
			"Fitted glass pane",
			frame * CFrame.new((x0 + x1) / 2, (bottom + top) / 2, 0),
			Vector3.new(pitch, top - bottom, 0.10),
			glass,
			Enum.Material.Glass,
			true
		)
		pane.Transparency, pane.Reflectance, pane.CastShadow = 0.38, 0.06, false
	end
	-- Lead came lattice clipped to the lower rectangular portion; stone tracery stays visible above.
	local function came(x0, y0, x1, y1)
		local p, q = Vector3.new(x0, y0, 0), Vector3.new(x1, y1, 0)
		local d = q - p
		if d.Magnitude < 0.06 then
			return
		end
		part(
			glazing,
			"Diamond lead came",
			frame * CFrame.new((p + q) / 2) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)),
			Vector3.new(d.Magnitude, 0.045, 0.13),
			iron,
			Enum.Material.Metal,
			false
		)
	end
	local step = math.max(0.55, span / 7)
	local low, high = sill + 0.06, sill + spring - 0.06
	for _, slope in { -1, 1 } do
		for k = -math.ceil((spring + half) / step), math.ceil((spring + half) / step) do
			local b = sill + k * step
			local xa, xb = (low - b) / slope, (high - b) / slope
			local x0, x1 = math.max(-half, math.min(xa, xb)), math.min(half, math.max(xa, xb))
			if x1 > x0 then
				came(x0, b + slope * x0, x1, b + slope * x1)
			end
		end
	end
	m:SetAttribute("Glazed", true)
	-- A window is not a player entrance; invisible barrier behind open tracery.
	local barrier = stonePart(
		m,
		"Window opening collision",
		frame * CFrame.new(0, sill + spring / 2, 0),
		Vector3.new(span, spring, 0.22),
		stone,
		true
	)
	barrier.Transparency, barrier.CastShadow = 1, false
	return m
end
local function prompt(parent, frame, text, callback)
	local p = part(
		parent,
		"Inspection control",
		frame,
		Vector3.new(0.5, 0.5, 0.5),
		iron,
		Enum.Material.Metal,
		false
	)
	p.Transparency = 1
	local control = Instance.new("ProximityPrompt")
	control.ActionText, control.ObjectText = text, "B2 workshop control"
	control.MaxActivationDistance, control.RequiresLineOfSight = 12, false
	control.Parent = p
	control.Triggered:Connect(callback)
	return control
end
-- Do not close a moving demonstration opening while an avatar occupies its swept area.
local function occupied(frame, span, height, depth)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	for _, p in
		workspace:GetPartBoundsInBox(
			frame * CFrame.new(0, height / 2, 0),
			Vector3.new(span, height, depth),
			params
		)
	do
		local model = p:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			return true
		end
	end
	return false
end
-- Door leaves use pivot-relative authored poses, not physics hinges.
function Kit.door(parent, frame, span, height, depth)
	local m = group(parent, "Double oak door")
	Kit.arch(m, frame, span, height, depth)
	local leaves = {}
	for _, s in { -1, 1 } do
		local leaf = group(m, "Oak leaf")
		local hinge = frame * CFrame.new(s * span / 2, 0, 0)
		local w = span / 2
		local inset = clearance(span)
		local usable = w - inset - 0.025
		local center = -s * (inset + usable / 2)
		local bottom = 0.06
		local strips = 48
		local pitch = usable / strips
		-- Each narrow solid strip is fitted to the same inner arch profile. No rectangular backing.
		for j = 0, strips - 1 do
			local near = inset + j * pitch
			local far = near + pitch
			local x = -s * (near + far) / 2
			local top = profileTop(span, height, w - near) - inset
			local color = oak:Lerp(trim, 0.035 * (math.floor(j / 8) % 3))
			local panel = part(
				leaf,
				"Fitted oak plank",
				hinge * CFrame.new(x, (bottom + top) / 2, 0),
				Vector3.new(pitch, top - bottom, 0.32),
				color,
				Enum.Material.WoodPlanks,
				true
			)
			if j == 0 then
				leaf.PrimaryPart = panel
			end
		end
		-- Vertical seams and ironwork on both faces, all within the fitted silhouette.
		for j = 1, 5 do
			local near = inset + j * usable / 6
			local top = profileTop(span, height, w - near) - inset - 0.04
			for _, face in { -1, 1 } do
				part(
					leaf,
					"Oak board seam",
					hinge * CFrame.new(-s * near, (bottom + top) / 2, face * 0.166),
					Vector3.new(0.025, top - bottom, 0.022),
					oak:Lerp(iron, 0.5),
					Enum.Material.Wood,
					false
				)
			end
		end
		for _, face in { -1, 1 } do
			for _, y in { height * 0.19, height * 0.52, height * 0.83 } do
				part(
					leaf,
					"Forged hinge strap",
					hinge * CFrame.new(center, y, face * 0.22),
					Vector3.new(usable * 0.91, 0.24, 0.12),
					iron,
					Enum.Material.Metal,
					false
				)
				for j = 1, 4 do
					part(
						leaf,
						"Iron rivet",
						hinge * CFrame.new(-s * (inset + j * usable / 5), y, face * 0.30),
						Vector3.new(0.12, 0.12, 0.08),
						iron,
						Enum.Material.Metal,
						false
					)
				end
			end
			local hx = -s * (inset + usable * 0.83)
			local hy = height * 0.42
			part(
				leaf,
				"Handle backplate",
				hinge * CFrame.new(hx, hy, face * 0.23),
				Vector3.new(0.28, 0.38, 0.12),
				iron,
				Enum.Material.Metal,
				false
			)
			for j = 0, 11 do
				local a, b = j * math.pi / 6, (j + 1) * math.pi / 6
				local p = Vector3.new(hx + 0.19 * math.cos(a), hy - 0.14 + 0.19 * math.sin(a), face * 0.34)
				local q = Vector3.new(hx + 0.19 * math.cos(b), hy - 0.14 + 0.19 * math.sin(b), face * 0.34)
				local d = q - p
				part(
					leaf,
					"Iron ring pull",
					hinge * CFrame.new((p + q) / 2) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)),
					Vector3.new(d.Magnitude + 0.02, 0.055, 0.055),
					iron,
					Enum.Material.Metal,
					false
				)
			end
		end
		table.insert(
			leaves,
			{ model = leaf, hinge = hinge, closed = hinge:ToObjectSpace(leaf:GetPivot()), side = s }
		)
	end
	-- The leaves swing toward local +Z. Keep the threshold and actual swept side
	-- clear; the opposite approach must remain usable for closing the doors.
	local opened = false
	local controls = {}
	local sweepMin = -0.8
	local sweepMax = span / 2 + 0.85
	local sweepDepth = sweepMax - sweepMin
	local sweepFrame = frame * CFrame.new(0, 0, (sweepMin + sweepMax) / 2)
	local function toggle()
		if occupied(sweepFrame, span * 1.30 + 1, height + span * 0.866 + 1, sweepDepth) then
			print(
				"[Origins19.0-B2.2] Door movement blocked: step clear of the threshold and swinging leaves, then press E."
			)
			return
		end
		opened = not opened
		for _, leaf in leaves do
			leaf.model:PivotTo(
				leaf.hinge
					* CFrame.Angles(0, if opened then leaf.side * math.rad(105) else 0, 0)
					* leaf.closed
			)
		end
		for _, control in controls do
			control.ActionText = if opened then "Close doors" else "Open doors"
		end
		m:SetAttribute("Open", opened)
	end
	-- Separate interaction points on either approach, beyond the swept area.
	for _, side in { -1, 1 } do
		local control = prompt(m, frame * CFrame.new(0, 3, side * (span / 2 + 2.5)), "Open doors", toggle)
		control.ObjectText = if side < 0 then "Door / rear approach" else "Door / front approach"
		table.insert(controls, control)
	end
	m:SetAttribute("Open", false)
	m:SetAttribute("FittedGothicDoor", true)
	return m
end
-- Gate is raised as one model. Rails and bars remain anchored; no moving physics assemblies.
function Kit.portcullis(parent, frame, span, height, depth)
	local m = group(parent, "Raised iron portcullis")
	Kit.arch(m, frame, span, height + 1.4, depth)
	local gate = group(m, "Iron lattice")
	local width = span - 0.25
	local gateZ = -depth / 2 - 0.55
	local barrier = part(
		gate,
		"Closed gate collision",
		frame * CFrame.new(0, height / 2, gateZ),
		Vector3.new(width, height, 0.18),
		iron,
		Enum.Material.Metal,
		true
	)
	barrier.Transparency, barrier.CastShadow = 1, false
	for j = 0, 8 do
		local x = -width / 2 + j * width / 8
		part(
			gate,
			"Vertical iron bar",
			frame * CFrame.new(x, height / 2 + 0.2, gateZ),
			Vector3.new(0.21, height - 0.1, 0.25),
			iron,
			Enum.Material.Metal,
			true
		)
	end
	for _, y in { 0.65, height * 0.36, height * 0.7, height - 0.15 } do
		part(
			gate,
			"Horizontal iron rail",
			frame * CFrame.new(0, y, gateZ),
			Vector3.new(width + 0.22, 0.24, 0.28),
			iron,
			Enum.Material.Metal,
			true
		)
	end
	for _, s in { -1, 1 } do
		part(
			m,
			"Guide channel",
			frame * CFrame.new(s * (span / 2 + 0.12), height + 0.5, gateZ),
			Vector3.new(0.24, height * 2 + 1, 0.6),
			iron,
			Enum.Material.Metal,
			false
		)
	end
	-- Clear passage under the raised gate. Workshop towers are supplied by the caller.
	local closed = gate:GetPivot()
	local raised = false
	local control
	control = prompt(m, frame * CFrame.new(span / 2 + 1, 3, 2), "Raise gate", function()
		if raised and occupied(frame * CFrame.new(0, 0, gateZ), span + 1, height + 1, 2.5) then
			return
		end
		raised = not raised
		gate:PivotTo(closed + frame.UpVector * (if raised then height + 0.7 else 0))
		control.ActionText = if raised then "Lower gate" else "Raise gate"
		m:SetAttribute("Open", raised)
	end)
	m:SetAttribute("Open", false)
	return m
end
return Kit
