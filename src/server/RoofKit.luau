-- B4 roof construction. Local +Z is the front; ridge runs along local X.
-- A native continuous deck owns collision. Tile courses and timber detail are cosmetic.
local Roof = {}
local oak = Color3.fromRGB(74, 53, 38)
local oakEdge = Color3.fromRGB(111, 80, 53)
local masonry = Color3.fromRGB(121, 115, 102)
local trim = Color3.fromRGB(157, 146, 126)
local palettes = {
	clay = {
		Color3.fromRGB(119, 72, 51),
		Color3.fromRGB(137, 83, 60),
		Color3.fromRGB(101, 62, 47),
		Color3.fromRGB(145, 96, 70),
		Color3.fromRGB(112, 77, 58),
	},
	slate = {
		Color3.fromRGB(76, 82, 82),
		Color3.fromRGB(92, 95, 92),
		Color3.fromRGB(64, 71, 75),
		Color3.fromRGB(104, 105, 97),
	},
	wood = {
		Color3.fromRGB(111, 84, 58),
		Color3.fromRGB(95, 70, 48),
		Color3.fromRGB(127, 97, 68),
		Color3.fromRGB(83, 65, 49),
	},
}
local function part(parent, name, cf, size, tint, material, solid)
	local p = Instance.new("Part")
	p.Name, p.CFrame, p.Size = name, cf, size
	p.Color, p.Material = tint, material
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
-- width is the wall-to-wall house width, front/rear are the eave wall-plate positions.
-- style is clay, slate, or wood. detail is true for individual tiles; false for broad courses.
function Roof.gable(parent, frame, width, eave, front, rear, rise, style, detail, seed)
	assert(width >= 8 and front > rear and rise > 2, "Invalid gable roof dimensions")
	local palette = assert(palettes[style], "Unknown roof material")
	local material = if style == "wood" then Enum.Material.Wood else Enum.Material.Slate
	local m = group(parent, "B4 medieval gable roof / " .. style)
	local rng = Random.new(seed)
	local run, ridgeZ = (front - rear) / 2, (front + rear) / 2
	local ridgeY = eave + rise
	local angle = math.atan2(rise, run)
	local total = (run + 1.15) / math.cos(angle)
	local across = width + 2.6
	local n = math.ceil(total / 1.65)
	local pitch = total / n
	local tileCount = 0
	for _, side in { -1, 1 } do
		local rotation = CFrame.Angles(side * angle, 0, 0)
		local function at(x, distance, normal)
			return frame * CFrame.new(x, ridgeY, ridgeZ) * rotation * CFrame.new(0, normal, side * distance)
		end
		part(
			m,
			"Continuous structural roof deck",
			at(0, total / 2, 0),
			Vector3.new(across, 0.36, total + 0.06),
			oak,
			Enum.Material.WoodPlanks,
			true
		)
		-- Tiles are staggered between courses and overlap downslope by 0.18 studs.
		-- Higher courses sit slightly proud so the overlap cannot z-fight.
		for row = 0, n - 1 do
			local start = row * pitch
			local finish = math.min(total, start + pitch + 0.18)
			local elevation = 0.26 + (n - row) * 0.012
			local cuts = { -across / 2 }
			if detail then
				local cols = math.ceil(across / 2.4)
				local span = across / cols
				local offset = if row % 2 == 0 then 0 else span / 2
				for col = 0, cols - 1 do
					local x = -across / 2 + col * span + offset
					if x > -across / 2 + 0.42 and x < across / 2 - 0.42 then
						table.insert(cuts, x)
					end
				end
			end
			table.insert(cuts, across / 2)
			for col = 1, #cuts - 1 do
				local a, b = cuts[col], cuts[col + 1]
				local tint = palette[rng:NextInteger(1, #palette)]
				part(
					m,
					"Overlapping roof shingle",
					at((a + b) / 2, (start + finish) / 2, elevation),
					Vector3.new(b - a - 0.055, 0.18, finish - start),
					tint,
					material,
					false
				)
				tileCount += 1
			end
		end
		-- Rafters below the deck, following the same pitch, and a full-length fascia.
		local rafters = math.ceil(width / 3.2)
		for i = 0, rafters do
			local x = -width / 2 + width * i / rafters
			part(
				m,
				"Exposed oak rafter",
				at(x, total / 2, -0.42),
				Vector3.new(0.37, 0.46, total + 0.08),
				oak,
				Enum.Material.Wood,
				false
			)
			part(
				m,
				"Exposed rafter tail",
				at(x, total - 0.11, -0.42),
				Vector3.new(0.39, 0.49, 0.26),
				oakEdge,
				Enum.Material.Wood,
				false
			)
		end
		part(
			m,
			"Continuous eave fascia",
			at(0, total - 0.09, -0.27),
			Vector3.new(across + 0.18, 0.76, 0.32),
			oakEdge,
			Enum.Material.Wood,
			false
		)
		for _, edge in { -1, 1 } do
			part(
				m,
				"Gable bargeboard",
				at(edge * (across / 2 + 0.035), total / 2, -0.04),
				Vector3.new(0.29, 0.72, total + 0.14),
				oak,
				Enum.Material.Wood,
				false
			)
		end
	end
	-- Continuous ridge support beneath overlapping round ridge caps.
	part(
		m,
		"Oak ridge beam",
		frame * CFrame.new(0, ridgeY - 0.46, ridgeZ),
		Vector3.new(width + 0.8, 0.6, 0.65),
		oak,
		Enum.Material.Wood,
		false
	)
	local caps = math.ceil(across / 2.1)
	local capWidth = across / caps
	for i = 1, caps do
		local p = part(
			m,
			"Rounded ridge cap",
			frame * CFrame.new(-across / 2 + (i - 0.5) * capWidth, ridgeY + 0.43, ridgeZ),
			Vector3.new(capWidth + 0.06, 0.76, 0.76),
			palette[(i - 1) % #palette + 1],
			material,
			false
		)
		p.Shape = Enum.PartType.Cylinder
	end
	m:SetAttribute("RoofPitchDegrees", math.deg(angle))
	m:SetAttribute("RoofTileCount", tileCount)
	m:SetAttribute("RoofStyle", style)
	m:SetAttribute("RoofRevision", "19.0-B4")
	return m
end
-- Exterior end-gable chimney. Ground supported, not placed over the stairs or hall.
-- This is a capped decorative stack; a functional hearth and flue are B5 work.
function Roof.chimney(parent, frame, width, ridgeY, ridgeZ)
	local m = group(parent, "Ground-supported exterior masonry chimney")
	local x = width / 2 + 1.7
	local function block(name, y, w, h, d, tint)
		return part(
			m,
			name,
			frame * CFrame.new(x, y, ridgeZ),
			Vector3.new(w, h, d),
			tint,
			Enum.Material.Limestone,
			true
		)
	end
	block("Chimney foundation", 0.2, 4.2, 0.4, 4.6, trim)
	block("Lower chimney masonry", 4.2, 3.5, 7.6, 4.0, masonry)
	block("Chimney shoulder molding", 8.0, 3.6, 0.38, 4.1, trim)
	local top = ridgeY + 2.2
	block("Continuous chimney shaft", (8 + top) / 2, 2.8, top - 8, 3.0, masonry)
	local rng = Random.new(190401)
	for row = 0, math.floor((top - 0.6) / 1.1) - 1 do
		local y = 0.95 + row * 1.1
		local w, d = if y < 8 then 3.5 else 2.8, if y < 8 then 4.0 else 3.0
		for _, side in { -1, 1 } do
			for col = 0, 1 do
				local z = ridgeZ + (col - 0.5) * d / 2
				local tint = masonry:Lerp(trim, rng:NextNumber(0.05, 0.38))
				part(
					m,
					"Chimney ashlar facing",
					frame * CFrame.new(x + side * (w / 2 + 0.035), y, z),
					Vector3.new(0.14, 1.0, d / 2 - 0.07),
					tint,
					Enum.Material.Limestone,
					false
				)
				part(
					m,
					"Chimney ashlar facing",
					frame * CFrame.new(x + (col - 0.5) * w / 2, y, ridgeZ + side * (d / 2 + 0.035)),
					Vector3.new(w / 2 - 0.07, 1.0, 0.14),
					tint,
					Enum.Material.Limestone,
					false
				)
			end
		end
	end
	block("Projecting chimney crown", top + 0.23, 3.35, 0.46, 3.55, trim)
	block("Chimney cap", top + 0.64, 2.9, 0.36, 3.1, masonry)
	m:SetAttribute("DecorativeOnly", true)
	return m
end
return Roof
