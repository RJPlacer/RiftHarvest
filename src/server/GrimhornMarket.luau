-- Fixed staffed market counters; no new remote, player-run shop, or shared stock.
local Scenery = require(script.Parent.Scenery)
local Clansfolk = require(script.Parent.GrimhornClansfolk)
local Market = {}
local timber = Color3.fromRGB(105, 74, 48)
local plank = Color3.fromRGB(151, 112, 74)
local stone = Color3.fromRGB(112, 112, 107)
local iron = Color3.fromRGB(72, 78, 81)
local supplies = Color3.fromRGB(181, 157, 103)

function Market.build(world, World)
	local market = Instance.new("Folder")
	market.Name, market.Parent = "Grimhorn market row", world.root
	local anchors = {}
	local stalls = {
		{
			id = "MarketGeneral",
			name = "Leif",
			label = "GENERAL SUPPLIES",
			z = 588,
			dye = Color3.fromRGB(89, 124, 100),
		},
		{
			id = "MarketGear",
			name = "Freya",
			label = "EQUIPMENT TRADER",
			z = 602,
			dye = Color3.fromRGB(118, 64, 56),
		},
		{
			id = "MarketFood",
			name = "Solveig",
			label = "FOOD SUPPLIER",
			z = 616,
			dye = Color3.fromRGB(96, 109, 141),
		},
	}
	for _, entry in stalls do
		local stall = Instance.new("Model")
		stall.Name, stall.Parent = entry.name .. " market stall", market
		local origin = Vector3.new(15.5, 0.55, entry.z)
		local function piece(name, x, y, z, sx, sy, sz, color, material, solid, rotation)
			return Scenery.part(
				stall,
				name,
				Vector3.new(sx, sy, sz),
				CFrame.new(origin + Vector3.new(x, y, z)) * (rotation or CFrame.identity),
				color,
				material,
				solid
			)
		end
		-- Leave the main road to the west and goat pasture to the east open.
		piece("Stone stall foundation", 0, -0.22, 0, 9, 1.16, 10, stone, Enum.Material.Cobblestone, true)
		piece("Market floor", 0, 0.44, 0, 8.8, 0.24, 9.8, plank, Enum.Material.WoodPlanks, true)
		for i = 1, 3 do
			local rise = 0.32 * i
			piece(
				"Market entry step",
				-7.8 + i,
				0.15 + rise / 2 - origin.Y,
				0,
				1.1,
				rise,
				7,
				stone,
				Enum.Material.Slate,
				true
			)
		end
		for _, x in { -3.9, 3.9 } do
			for _, z in { -4.4, 4.4 } do
				piece("Timber stall post", x, 3.65, z, 0.6, 6.4, 0.6, timber, Enum.Material.Wood, true)
			end
		end
		for _, z in { -4.45, 4.45 } do
			piece("Roof cross beam", 0, 6.75, z, 8.8, 0.35, 0.42, timber, Enum.Material.Wood, true)
		end
		for i = 1, 8 do
			local z = -4.6 + (i - 0.5) * 1.15
			piece(
				"Market canvas stripe",
				0,
				7.05,
				z,
				9.5,
				0.20,
				1.16,
				if i % 2 == 0 then entry.dye else supplies,
				Enum.Material.Fabric,
				false,
				CFrame.Angles(0, 0, 0.07)
			)
		end
		-- A waist-height counter; the invisible prompt stays on its open customer side.
		piece("Counter", -0.45, 2.47, 0, 1.8, 0.28, 7.2, plank, Enum.Material.WoodPlanks, true)
		for _, z in { -2.8, 2.8 } do
			piece("Counter leg", -0.45, 1.43, z, 0.45, 1.75, 0.45, timber, Enum.Material.Wood, true)
			piece("Display crate", 2.7, 1.06, z, 1.35, 1, 1.45, timber, Enum.Material.WoodPlanks, true)
		end
		for i = 1, 3 do
			local z = -2.2 + i * 1.1
			local shade = if entry.id == "MarketGear"
				then iron
				elseif entry.id == "MarketFood" then supplies
				else timber
			piece(
				"Decorative goods",
				-0.25,
				2.84,
				z,
				0.62,
				0.46,
				0.72,
				shade,
				if entry.id == "MarketGear" then Enum.Material.Metal else Enum.Material.Wood,
				false
			)
		end
		local lamp = piece(
			"Market lantern",
			-3.6,
			5.2,
			-3.8,
			0.52,
			0.7,
			0.52,
			Color3.fromRGB(255, 188, 109),
			Enum.Material.Neon,
			false
		)
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness, glow.Parent = lamp.Color, 18, 1.4, lamp
		Clansfolk.vendor(stall, entry.name, origin + Vector3.new(1.9, 0.56, 0), entry.dye)
		local anchor =
			piece(entry.name, -2.7, 3.15, 0, 0.3, 0.3, 0.3, timber, Enum.Material.SmoothPlastic, false)
		anchor.Transparency = 1
		anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = false, false, false
		World.label(anchor, entry.name .. "\n" .. entry.label)
		local label = anchor:FindFirstChildOfClass("BillboardGui")
		if label then
			label.MaxDistance = 36
			label.StudsOffset = Vector3.new(0, 2.9, 0)
		end
		anchors[entry.id] = anchor
	end
	return anchors
end
return Market
