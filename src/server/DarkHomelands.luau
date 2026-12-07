local Scenery = require(script.Parent.Scenery)
local Homelands = {}

local palettes = {
	Nocthar = {
		x = -650,
		race = "Vampire",
		name = "Nocthar Vale",
		earth = Color3.fromRGB(67, 62, 75),
		stone = Color3.fromRGB(79, 72, 90),
		glow = Color3.fromRGB(187, 72, 109),
		stoneId = "Crimson_Common",
		herb = "Nightleaf",
	},
	Marsh = {
		x = 650,
		race = "Ghoul",
		name = "The Hollow Marshes",
		earth = Color3.fromRGB(74, 94, 75),
		stone = Color3.fromRGB(80, 105, 95),
		glow = Color3.fromRGB(147, 104, 229),
		stoneId = "Void_Common",
		herb = "Bogreed",
	},
}

function Homelands.build(world, World)
	local result = {}
	for id, theme in palettes do
		local domain = Instance.new("Model")
		domain.Name = theme.name
		domain.Parent = world.root
		local dusk = id == "Nocthar"
		local function at(x, y, z)
			return Vector3.new(theme.x + x, y, z)
		end
		local function box(name, x, y, z, sx, sy, sz, color, material)
			return World.part(
				domain,
				name,
				Vector3.new(sx, sy, sz),
				at(x, y, z),
				color or theme.stone,
				material
			)
		end
		local function sign(name, x, z, label)
			local p = box(name, x, 1.55, z, 2.4, 3, 1.5)
			World.label(p, label)
			return p
		end
		local function glow(name, x, y, z, sx, sy, sz, color)
			local p = box(name, x, y, z, sx, sy, sz, color or theme.glow, Enum.Material.Neon)
			p.CanCollide = false
			p.CanQuery = false
			return p
		end
		local function node(name, x, z, item, safe)
			local p = glow(name, x, 1.5, z, 1.15, 2.3, 1.35)
			p.CFrame *= CFrame.Angles(0, 0.15, 0.23)
			world.nodes[id .. item .. z] = { part = p, item = item, ready = 0, safe = safe }
			return p
		end
		box("Homeland ground", 0, -1, 0, 205, 2, 215, theme.earth, Enum.Material.Ground)
		box(
			if dusk then "Cobblestone avenue" else "Raised reedwalk",
			0,
			0.23,
			4,
			8,
			0.46,
			154,
			theme.stone,
			if dusk then Enum.Material.Cobblestone else Enum.Material.WoodPlanks
		)
		for _, side in { -1, 1 } do
			for i = 1, 6 do
				local x = side * (62 + i % 3 * 7)
				Scenery.rock(domain, at(x, 0, 64 - i * 23), 1.9 + i % 4, i)
				if dusk and i % 2 == 1 then
					Scenery.tree(domain, at(x - side * 10, 0, 69 - i * 22), 1 + i * 0.065, i)
				end
			end
		end
		local haze = {}
		if dusk then
			-- Roofed courtyards remain usable in daylight. Open shoulders allow side entry.
			for _, side in { -1, 1 } do
				for _, z in { 42, 25, 8 } do
					box("Nocthar stone pier", side * 11, 5.1, z, 1.6, 10.2, 2)
				end
				local roof = box("Slate arcade roof", side * 6, 11, 25, 13.5, 0.9, 37)
				roof.CFrame *= CFrame.Angles(0, 0, -side * 0.21)
				for i = 1, 4 do
					local trunk = box(
						"Crimson orchard trunk",
						side * (25 + i * 4),
						3.2,
						22 - i * 8,
						0.9,
						6.5,
						0.9,
						Color3.fromRGB(73, 46, 58),
						Enum.Material.Wood
					)
					trunk.CFrame *= CFrame.Angles(0, 0, side * 0.2)
					local crown = box(
						"Crimson orchard crown",
						side * (25 + i * 4),
						6.8,
						22 - i * 8,
						7.8,
						4.6,
						7,
						Color3.fromRGB(122, 45, 67),
						Enum.Material.Grass
					)
					crown.Shape = Enum.PartType.Ball
					crown.CanCollide = false
				end
				box("Vault buttress", side * 12, 5, -52, 5, 10, 24)
			end
			box("Sealed vault roof", 0, 7.2, -59, 28, 1.4, 30)
			glow("Red vault glass", 0, 9.2, -45, 2, 4.1, 0.25)
		else
			for _, pond in { { -29, 17, 36, 32 }, { 29, -20, 37, 28 }, { -29, -48, 38, 25 } } do
				local pool = box(
					"Miasma pool",
					pond[1],
					0.2,
					pond[2],
					pond[3],
					0.28,
					pond[4],
					Color3.fromRGB(88, 120, 102),
					Enum.Material.Glass
				)
				pool.CanCollide = false
				pool.CanQuery = false
				table.insert(haze, pool)
				for i = 1, 9 do
					local reed = box(
						"Reeds",
						pond[1] + (i % 3 - 1) * 12,
						1,
						pond[2] + (i // 3 - 1) * 9,
						0.2,
						2.2,
						0.2,
						Color3.fromRGB(160, 161, 89),
						Enum.Material.Grass
					)
					reed.CanCollide = false
					reed.CanQuery = false
				end
			end
			for _, side in { -1, 1 } do
				for _, z in { 42, 32, 22 } do
					box(
						"Stilt house support",
						side * 15,
						2.5,
						z,
						0.7,
						5,
						0.7,
						Color3.fromRGB(82, 68, 48),
						Enum.Material.Wood
					)
				end
				box(
					"Marsh shelter roof",
					side * 12,
					5.05,
					33,
					7.1,
					0.38,
					24,
					Color3.fromRGB(117, 110, 68),
					Enum.Material.WoodPlanks
				)
				box("Sunken shrine pillar", side * 7, 3.35, -64, 2.4, 6.7, 2.4)
			end
			box("Sunken shrine lintel", 0, 6.4, -64, 16.6, 1.1, 2.7)
			glow("Violet shrine seal", 0, 6.4, -62.45, 1.4, 1.45, 0.18)
			sign("Reedwalk warning", 9, 7, "MAY CAUSE MIASMA\nStay on the raised path")
		end
		world.homes[theme.race] = at(0, 5, 48)
		world.returnPads[theme.race] = sign(
			if dusk then "Nocthar waystone" else "Hollow Marshes waystone",
			-8,
			55,
			"RETURN TO ASHEN HOLLOW"
		)
		world.mentors[theme.race] =
			sign(if dusk then "Nocthar nightwarden" else "Hollow reedwarden", 8, 39, "CHOOSE YOUR ROLE")
		world.forges[theme.race] =
			sign(if dusk then "Redglass forge" else "Bog-iron forge", 12, 26, "PUBLIC FORGE")
		table.insert(
			world.rests,
			sign(if dusk then "Veiled courtyard bench" else "Raised reedwalk bench", -8, 34, "REST HERE")
		)
		local record = sign(
			if dusk then "Vault keeper's ledger" else "Keeper of the reedwalk",
			-9,
			22,
			if dusk then "VAULT KEEPER'S REQUEST" else "REEDWALK REQUEST"
		)
		local still = sign(
			if dusk then "Nocthar veil still" else "Hollow veil still",
			10,
			12,
			"VEIL STILL\nPrepare remedies and fusion"
		)
		glow("Veil still vessel", 10, 3.14, 12, 0.48, 0.54, 0.48)
		local guard = if dusk then "Crimson Vault Wraith" else "Hollow Marsh Wretch"
		table.insert(world.guards, { position = at(0, 3, -56), kind = guard })
		for i, z in { -61, -65, -69 } do
			node(if dusk then "Crimson deposit" else "Void deposit", (i - 2) * 5, z, theme.stoneId, false)
		end
		node(
			if dusk then "Nightleaf patch" else "Silver bogreed patch",
			if dusk then -18 else 13,
			1,
			theme.herb,
			true
		)
		local route = World.part(
			world.root,
			if dusk then "Nocthar trail marker" else "Hollow Marshes trail marker",
			Vector3.new(2.5, 3.8, 1.65),
			Vector3.new(if dusk then -14 else 14, 1.9, 155),
			theme.stone
		)
		World.label(route, theme.name .. "\nVisit the homeland")
		result[id] = {
			race = theme.race,
			name = theme.name,
			route = route,
			record = record,
			still = still,
			pools = haze,
			center = theme.x,
		}
	end
	return result
end

return Homelands
