local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Catalog)
local Journal = {}
function Journal.new(gui, request, Profile, beforeOpen)
	local ink = Color3.fromRGB(26, 30, 28)
	local paper = Color3.fromRGB(232, 222, 191)
	local accent = Color3.fromRGB(142, 124, 81)
	local function button(parent, title, callback)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -8, 0, 38)
		b.BackgroundColor3 = Color3.fromRGB(53, 58, 48)
		b.TextColor3 = paper
		b.TextSize = 16
		b.TextWrapped = true
		b.Font = Enum.Font.Garamond
		b.Text = title
		b.BorderSizePixel = 0
		b.Parent = parent
		b.Activated:Connect(callback)
		return b
	end
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.94, 0.88)
	panel.BackgroundColor3 = ink
	panel.Visible = false
	panel.ZIndex = 8
	panel.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(510, 650)
	limit.Parent = panel
	local border = Instance.new("UIStroke")
	border.Color = accent
	border.Parent = panel
	local close = button(panel, "Close", function()
		panel.Visible = false
	end)
	close.Position = UDim2.fromOffset(4, 4)
	close.ZIndex = 9
	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(10, 48)
	scroll.Size = UDim2.new(1, -20, 1, -56)
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 5
	scroll.ZIndex = 9
	scroll.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = scroll
	local snapshot, tab
	local cropLabel
	local function label(content)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, -8, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.Garamond
		l.TextColor3 = paper
		l.TextSize = 18
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = content
		l.ZIndex = 10
		l.Parent = scroll
		return l
	end
	local function choose(title, callback)
		local b = button(scroll, title, callback)
		b.ZIndex = 10
	end
	local function costText(recipe)
		local cost = {}
		for item, n in recipe.Cost do
			local have = snapshot.Inventory[item] or 0
			table.insert(
				cost,
				Profile.Items[item].Name
					.. " "
					.. have
					.. "/"
					.. n
					.. (if have >= n then " (ready)" else " (missing)")
			)
		end
		table.sort(cost)
		return table.concat(cost, " + ")
	end
	local function rankProgress(name, xp, thresholds)
		local rank = Profile.rank(xp, thresholds)
		local nextRank = thresholds[rank + 1]
		return name .. " rank " .. rank .. " | " .. xp .. (if nextRank then "/" .. nextRank else "") .. " XP"
	end
	local function cookProgress()
		return rankProgress("Cook", snapshot.CookXP, Profile.CookThresholds)
	end
	local function blacksmithProgress()
		return rankProgress("Blacksmith", snapshot.ForgeXP, Profile.BlacksmithThresholds)
	end
	local function herbalistProgress()
		return rankProgress("Herbalist", snapshot.HerbalXP, Profile.HerbalistThresholds)
	end
	local function recipeLock(recipe)
		return Profile.recipeLock(recipe, snapshot.ForgeXP, snapshot.HerbalXP, snapshot.CookXP)
	end
	local function inlayRecipe(id, namespace)
		local recipe = Profile.Recipes[id]
		local item = Profile.Items[recipe.Item]
		local locked = recipeLock(recipe)
		if locked then
			label(item.Name .. " | " .. locked)
		else
			choose("Refine " .. item.Name, function()
				request(namespace, id)
			end)
		end
		label(costText(recipe) .. "\n" .. item.Description)
	end
	local function cookingMenu()
		label(cookProgress())
		local rank = Profile.cookRank(snapshot.CookXP)
		for _, id in Profile.CookingRecipes do
			local recipe = Profile.Recipes[id]
			local item = Profile.Items[recipe.Item]
			local title = if id == "GrilledTrout"
				then "Grill Highland Trout"
				elseif id == "GrilledPerch" then "Grill Copperfin Perch"
				else "Cook " .. item.Name
			local required = recipe.CookRank
			if required and rank < required then
				label(item.Name .. " | Requires Cook rank " .. required)
			else
				choose(title, function()
					request("Wildlands", id)
				end)
			end
			label(costText(recipe) .. "\n" .. item.Description)
		end
	end

	local draw
	local function open(nextTab)
		if beforeOpen then
			beforeOpen()
		end
		tab = if nextTab == "Pack" then "Journal" else nextTab
		panel.Visible = true
		draw()
		scroll.CanvasPosition = Vector2.zero
	end
	draw = function()
		cropLabel = nil
		for _, child in scroll:GetChildren() do
			if child ~= layout then
				child:Destroy()
			end
		end
		if not snapshot then
			return
		end
		if tab == "Role" then
			if snapshot.Role ~= "" then
				label("Your combat role is " .. snapshot.Role .. ".")
				return
			end
			label("Choose your combat role")
			for _, info in
				{
					{ "Warrior", "Close-range sword combat" },
					{
						"Archer",
						if snapshot.Race == "Elf"
							then "Longbow combat | Suggested for Elves"
							else "Longbow combat",
					},
					{ "Mage", "Ranged spells that use mana" },
					{ "Cleric", "Ranged radiance and group healing" },
					{ "Assassin", "Fast dagger strikes and stamina-based movement" },
				}
			do
				local starters = Catalog.StarterGear[snapshot.Race]
				local title = info[1] .. "  |  " .. (if starters then starters[info[1]] else info[2])
				choose(title, function()
					request("Role", info[1])
					panel.Visible = false
				end)
			end
			label("Cleric casts radiance and heals nearby allies with Beacon of Grace.")
			label("Assassin uses a dagger and Veil Step for an empowered follow-up strike.")
			label("A starter suited to your ancestry grants +3 power in its role.")
			label("Train as a Blacksmith alongside your combat role by crafting at a forge.")
		elseif tab == "Appearance" then
			label("The Keeper of Origins")
			label(
				"Choose a circlet before crossing the Ancestral Gate. Current finish: " .. snapshot.Appearance
			)
			for _, style in { "Ash", "Moss", "Copper" } do
				choose(style, function()
					request("Style", style)
				end)
			end
		elseif tab == "Field" then
			label("Grimhorn oat terrace")
			label("Farmer XP " .. snapshot.FarmerXP)
			label(
				if snapshot.FarmerXP >= Profile.FarmerBonusXP
					then "Mastery adds one oat at harvest."
					else "At " .. Profile.FarmerBonusXP .. " Farmer XP, harvest one extra oat."
			)
			local stage = snapshot.CropStage
			cropLabel = label(stage)
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			local function farm(text, action)
				choose(text, function()
					request("Wildlands", action)
				end)
			end
			if stage == "Empty" then
				farm("Plant an oat seed", "Plant")
			elseif stage == "Needs water" then
				if not snapshot.CropEnriched and (snapshot.Inventory.GrowthEssence or 0) > 0 then
					farm("Enrich with one Growth Essence", "Enrich")
				end
				farm("Water the oats", "Water")
				label("The start of a rain spell also waters planted oats.")
			elseif stage == "Ready" then
				farm("Harvest oats and seed", "Harvest")
			end
		elseif tab == "Fishing" then
			label("Grimhorn river dock | Fishing XP " .. snapshot.FishingXP)
			if snapshot.StormFishing then
				label("Copperfin perch bite more often in storms.")
			end
			if snapshot.FishingState == "Bite" then
				label("BITE! Reel now.")
			elseif snapshot.FishingState == "Waiting" then
				label("Float steady. Wait for a bite.")
			elseif snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			local idle = snapshot.FishingState == "Idle"
			choose(if idle then "Cast line" else "Reel in", function()
				request("Wildlands", if idle then "Cast" else "Reel")
			end)
		elseif tab == "VeilStill" then
			label(herbalistProgress())
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			label("Nightleaf + Silver Bogreed. Veil Tonic protects against miasma and clears backlash.")
			choose("Brew Veil Tonic", function()
				request("Region", "BrewVeil")
			end)
			label(
				"Crimson + Void. Abyssal Blood restores 30 mana and stops natural mana recovery for 12 seconds."
			)
			choose("Fuse Abyssal Blood", function()
				request("Region", "FuseAbyss")
			end)
			label("Wayleaf Remedy | 2 Wayleaf + 1 Silver Bogreed | Restores 35 health.")
			choose("Brew Wayleaf Remedy", function()
				request("Region", "BrewWayleaf")
			end)
			label("Nightleaf Elixir | 2 Nightleaf + 1 Refined Essence | Herbalist rank 1 | Restores 45 mana.")
			choose("Brew Nightleaf Elixir", function()
				request("Region", "BrewNightleaf")
			end)
			inlayRecipe("GloamInlay", "Region")
		elseif tab == "Stable" then
			label("Grimhorn trail stable")
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			if snapshot.Mounted then
				choose("Dismount and return the ram", function()
					request("Stable", "Dismount")
				end)
			elseif snapshot.TrailRam then
				label("Trail ram registered. Resting at the stable restores stamina.")
				choose("Ride your trail ram", function()
					panel.Visible = false
					request("Stable", "Ride")
				end)
				choose("Feed one oat to restore stamina", function()
					request("Stable", "Feed")
				end)
			else
				label("Forge a trail saddle from one deer hide and two riverwood.")
				choose("Fit one trail saddle", function()
					request("Stable", "Fit")
				end)
			end
		elseif tab == "Companion" then
			label("Crag goat | Trust " .. snapshot.GoatTrust .. "/3")
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			local actions = if snapshot.GoatTrust < 3
				then { { "Offer two oats at the post", "FeedGoat" } }
				elseif snapshot.GoatState == "At post" then { { "Call goat from the post", "CallGoat" } }
				else {
					if snapshot.GoatState == "Following"
						then { "Stay here", "StayGoat" }
						else { "Follow me", "FollowGoat" },
					{ "Send back to the post", "StableGoat" },
				}
			for _, action in actions do
				choose(action[1], function()
					request("Wildlands", action[2])
				end)
			end
		elseif tab == "Camp" then
			label("Riverside camp")
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			if snapshot.CampHere then
				choose("Rest by the fire", function()
					request("Wildlands", "CampRest")
				end)
				choose("Pack up", function()
					request("Wildlands", "PackCamp")
				end)
				cookingMenu()
			else
				choose("Pitch camp with one Trail Camp Kit", function()
					request("Wildlands", "Pitch")
				end)
			end
		elseif tab == "Hearth" or tab == "Refinery" then
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			if tab == "Hearth" then
				choose("Craft Riverwood Rod | 2 riverwood", function()
					request("Wildlands", "FishingRod")
				end)
				choose("Craft Trail Camp Kit | 3 riverwood", function()
					request("Wildlands", "CampKit")
				end)
				cookingMenu()
			else
				label(
					"Growth Essence\n1 Nature stone + 1 Earth stone\nStable at the Grimhorn refinery. Enrich one planted crop before watering."
				)
				choose("Refine Growth Essence", function()
					request("Wildlands", "Growth")
				end)
				label(blacksmithProgress())
				inlayRecipe("Magnetism", "Wildlands")
				inlayRecipe("BriarInlay", "Wildlands")
			end
		elseif Profile.ClanQuests[tab] then
			local quest = Profile.ClanQuests[tab]
			local stage = (snapshot.ClanQuestProgress or {})[tab] or 0
			label(quest.Speaker .. " | " .. quest.Title)
			label(if stage == 2 then "Relationship: Trusted" else "Relationship: Acquaintance")
			label(quest.Request)
			label("Reward: " .. quest.Coins .. " coins | " .. quest.XP .. " XP")
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			if stage == 0 then
				choose("Accept commission", function()
					request("ClanQuest", "Accept:" .. tab)
				end)
			elseif stage == 1 then
				local id = quest.Item
				if id then
					label(
						Profile.Items[id].Name
							.. ": "
							.. (snapshot.Inventory[id] or 0)
							.. " / "
							.. quest.Amount
					)
				end
				choose("Report completion", function()
					request("ClanQuest", "Complete:" .. tab)
				end)
			else
				label("Completed. Thank you for helping Grimhorn.")
			end
		elseif Profile.MarketShops[tab] then
			label(Profile.MarketShops[tab] .. " | " .. snapshot.Currency .. " coins")
			label("Trade one item at a time. Goods are delivered to your bag.")
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			local ids = {}
			for id, offer in Profile.MarketOffers do
				if offer.Shop == tab then
					table.insert(ids, id)
				end
			end
			table.sort(ids)
			for _, buying in { true, false } do
				label(if buying then "BUY GOODS" else "SELL GOODS")
				for _, id in ids do
					local offer = Profile.MarketOffers[id]
					if offer.Buy ~= buying then
						continue
					end
					local item = Profile.Items[offer.Item]
					local have = snapshot.Inventory[offer.Item] or 0
					local description = (if buying then "Buy " else "Sell ")
						.. item.Name
						.. " | "
						.. offer.Price
						.. " coins | Own: "
						.. have
					if buying and item.Unique and have > 0 then
						label(description .. " — Already owned")
					elseif buying and snapshot.Currency < offer.Price then
						label(description .. " — Not enough coins")
					elseif not buying and have == 0 then
						label(description .. " — Nothing to sell")
					else
						choose(description, function()
							request("ClanTrade", id)
						end)
					end
				end
			end
		elseif tab == "Merchant" then
			label("Mara the Wayfarer | " .. snapshot.Currency .. " coins")
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			if snapshot.Arrived then
				choose("Buy a Trail Ration | 2 coins", function()
					request("Trade", "BuyRation")
				end)
				choose("Sell a Rift Hide | 1 coin", function()
					request("Trade", "SellHide")
				end)
			else
				label("Visit your homeland through the Ancestral Gate to begin trading.")
			end
		elseif tab == "Craft" then
			label(blacksmithProgress())
			label(
				"Smelt 1 Iron Ore into 1 Iron Ingot here before forging equipment. Smelting grants no Blacksmith XP."
			)
			if snapshot.Message ~= "" then
				label(snapshot.Message)
			end
			local ids = {}
			for id, recipe in Profile.Recipes do
				if not recipe.Station then
					table.insert(ids, id)
				end
			end
			table.sort(ids)
			for _, id in ids do
				local recipe = Profile.Recipes[id]
				local item = Profile.Items[recipe.Item]
				local locked = recipeLock(recipe)
				if locked then
					label(item.Name .. " | " .. locked)
				else
					choose((if recipe.Smelting then "Smelt " else "Craft ") .. item.Name, function()
						request("Craft", id)
					end)
				end
				label(
					costText(recipe)
						.. (if item.Role then " | " .. item.Role else "")
						.. (if recipe.Upgrades then "\n" .. item.Description else "")
				)
			end
		elseif tab == "Professions" then
			choose("Back to journal", function()
				open("Journal")
			end)
			for _, profession in { "Mining", "Woodcutting", "Botany" } do
				local xp = snapshot[profession .. "XP"]
				local rank = Profile.rank(xp, Profile.GatherThresholds)
				local title = ({ "Novice", "Apprentice", "Journeyman" })[rank + 1]
				label(
					rankProgress(profession, xp, Profile.GatherThresholds)
						.. " | "
						.. title
						.. "\n+"
						.. rank
						.. " yield per harvest. Successful eligible gathering grants 5 XP."
				)
			end
			label(
				"Equip specialist tools in Bag > Tools: Forester Hatchet for trees, Herbalist Knife for herbs, Tempered Mining Pick for ore. Each yields 3 before mastery. Crystals grant no mastery XP or bonus yield."
			)
			label(
				"Botany trains by gathering plants. Herbalism trains separately by preparing remedies at a veil still."
			)
			label(
				"Irondeep's Lower Gallery has Mithril. Bring an equipped Tempered Mining Pick and 50 Mining XP."
			)
			label(cookProgress())
			label(
				"Cook at the clan hearth or your campfire. Rank 1 unlocks Copperfin Chowder. Rank 2 unlocks Wayleaf Venison Stew."
			)
			label(
				"Farmer XP "
					.. snapshot.FarmerXP
					.. "\nHarvest at the Grimhorn terraces. At "
					.. Profile.FarmerBonusXP
					.. " XP, each harvest yields one extra oat."
			)
			label(
				string.format(
					"Fishing XP %d\nFish at the Grimhorn dock. Base copperfin chance %d%%, higher in storms.",
					snapshot.FishingXP,
					Profile.perchChance(snapshot.FishingXP)
				)
			)
			label("Hunter XP " .. snapshot.HunterXP .. "\nDress eligible remains on the Windstep game trail.")
			label(
				blacksmithProgress()
					.. "\nCraft at a forge. Rank 1 unlocks Briar armor. Rank 2 unlocks Gloam armor."
			)
			label(
				herbalistProgress()
					.. "\nPrepare remedies at a veil still. Rank 1 unlocks Nightleaf Elixir and Gloam Inlay."
			)
		elseif tab ~= "Character" then
			label("Travel journal")
			choose("Professions", function()
				open("Professions")
			end)
			if snapshot.GoatTrust == 3 then
				choose("Crag goat | " .. snapshot.GoatState, function()
					open("Companion")
				end)
			end
			if snapshot.Race ~= "" then
				choose(
					if snapshot.Quiet then "Show butterfly effects" else "Hide butterfly effects",
					function()
						request("Quiet")
					end
				)
			end
			label("Role XP " .. snapshot.RoleXP .. "   |   Blacksmith XP " .. snapshot.ForgeXP)
			if snapshot.HunterXP > 0 then
				label("Hunter XP " .. snapshot.HunterXP)
			end
			if snapshot.HerbalXP > 0 then
				label("Herbalism XP " .. snapshot.HerbalXP)
			end
			label("GRIMHORN COMMISSIONS")
			local completed = 0
			for _, id in Profile.ClanQuestOrder do
				local q = Profile.ClanQuests[id]
				local progress = (snapshot.ClanQuestProgress or {})[id] or 0
				if progress == 2 then
					completed += 1
				end
				label(
					q.Speaker
						.. " - "
						.. q.Title
						.. " | "
						.. (
							if progress == 2
								then "Trusted"
								elseif progress == 1 then "Accepted"
								else "Available"
						)
				)
			end
			label(
				"Trusted clansfolk: "
					.. completed
					.. " / "
					.. #Profile.ClanQuestOrder
					.. ". Press U at a clan station to accept or complete a commission."
			)
			if snapshot.NoctharQuest > 0 then
				label(
					if snapshot.NoctharQuest == 2
						then "Nocthar vault request completed"
						else "Nocthar request | Bring one Crimson Mana Stone to the keeper"
				)
			end
			if snapshot.MarshQuest > 0 then
				label(
					if snapshot.MarshQuest == 2
						then "Hollow Reedwalk request completed"
						else "Hollow request | Bring one Void Mana Stone to the keeper"
				)
			end
			if snapshot.AbyssKnown then
				label("Discovered Abyssal Blood from Crimson and Void")
			end
			if snapshot.FarmerXP > 0 or snapshot.Ridge or snapshot.GrowthKnown then
				label("Grimhorn Highlands  |  Farmer XP " .. snapshot.FarmerXP)
				if snapshot.Ridge then
					label("Landmark discovered: The Old Watch")
				end
				if snapshot.GrowthKnown then
					label("Discovered Growth Essence from Nature and Earth")
				end
			end
			choose("Forge recipes", function()
				open("Craft")
			end)
			label("Open Bag [B] for equipment, items and consumables.")
		else
			label(
				"Character | "
					.. (if snapshot.Race == "" then "Unawakened" else snapshot.Race)
					.. " / "
					.. (if snapshot.Role == "" then "Wayfarer" else snapshot.Role)
			)
			label("Role XP " .. snapshot.RoleXP)
			for _, slot in { "Weapon", "Offhand", "Armor", "Tool" } do
				local item = Profile.Items[snapshot.Equipment[slot] or ""]
				if item then
					label(slot .. ": " .. item.Name)
				end
			end
			local a = snapshot.Stats
			if a.GracePower then
				local spell = Catalog.Grace
				label(
					string.format(
						"Beacon of Grace | Rank %d/4\nR / Grace heals you and up to %d nearby allies for %d health. %d mana, %ds cooldown.",
						a.RoleRank,
						spell.Allies,
						a.GracePower,
						spell.Mana,
						spell.Cooldown
					)
				)
			end
			if a.VeilStrikeBonus then
				local step = Catalog.VeilStep
				label(
					string.format(
						"Veil Step | Rank %d/4\nR / Veil Step evades forward for 30 stamina. Your next monster hit gains %d%% damage within %ds. %ds cooldown.",
						a.RoleRank,
						a.VeilStrikeBonus,
						step.Window,
						step.Cooldown
					)
				)
			end
			if a.WeaponName then
				label(
					a.WeaponName
						.. (
							if a.WeaponSynergy > 0
								then " | Ancestral synergy +"
									.. a.WeaponSynergy
									.. (if Catalog.Roles[snapshot.Role].Magic then " magic" else " physical")
								else ""
						)
				)
			end
			if a.ArmorName then
				label(
					a.ArmorName
						.. (if a.ArmorAffinity then " | Ancestral armor bonus " .. a.ArmorAffinity else "")
				)
			end
			if a.Strength then
				label(
					string.format(
						"STR %d  VIT %d  DEX %d  AGI %d  INT %d\nWIS %d  END %d  PER %d  LUK %d  %s",
						a.Strength,
						a.Vitality,
						a.Dexterity,
						a.Agility,
						a.Intelligence,
						a.Wisdom,
						a.Endurance,
						a.Perception,
						a.Luck,
						a.Affinity
					)
				)
				label(
					string.format(
						"Physical %d  Magic %d  Defense %d  Resistance %d  Critical %d%%",
						a.Physical,
						a.Magic,
						a.Defense,
						a.Resistance,
						a.Critical
					)
				)
			end
			label("Manage equipped gear in Bag [B].")
		end
	end
	local function toggleTab(nextTab)
		if panel.Visible and tab == nextTab then
			panel.Visible = false
		else
			open(nextTab)
		end
	end
	local function nav(name, key, nextTab, y)
		local b = button(gui, name .. " [" .. key .. "]", function()
			toggleTab(nextTab)
		end)
		b.Size = UDim2.fromOffset(80, 30)
		b.Position = UDim2.new(1, -92, 0, y)
		b.TextSize = 14
	end
	nav("Journal", "J", "Journal", 46)
	nav("Character", "C", "Character", 114)
	nav("Mastery", "K", "Professions", 148)
	return {
		close = function()
			panel.Visible = false
		end,
		toggle = toggleTab,
		onVisibilityChanged = function(callback)
			panel:GetPropertyChangedSignal("Visible"):Connect(callback)
		end,
		isOpen = function()
			return panel.Visible
		end,
		update = function(s)
			local previous = snapshot
			snapshot = s
			if s.Panel then
				open(s.Panel)
			elseif
				panel.Visible
				and previous
				and (
					previous.Count ~= s.Count
					or ((tab == "Merchant" or Profile.MarketShops[tab]) and (previous.Currency ~= s.Currency or previous.Arrived ~= s.Arrived))
					or previous.Role ~= s.Role
					or previous.ForgeXP ~= s.ForgeXP
					or previous.CookXP ~= s.CookXP
					or previous.MiningXP ~= s.MiningXP
					or previous.WoodcuttingXP ~= s.WoodcuttingXP
					or previous.BotanyXP ~= s.BotanyXP
					or previous.FarmerXP ~= s.FarmerXP
					or previous.FishingXP ~= s.FishingXP
					or previous.HunterXP ~= s.HunterXP
					or previous.HerbalXP ~= s.HerbalXP
					or previous.Quiet ~= s.Quiet
					or previous.CropStage ~= s.CropStage
					or previous.Ridge ~= s.Ridge
					or previous.GrowthKnown ~= s.GrowthKnown
					or (tab == "Fishing" and (previous.FishingState ~= s.FishingState or previous.StormFishing ~= s.StormFishing))
					or (tab == "Camp" and previous.CampHere ~= s.CampHere)
					or (tab == "Companion" and previous.GoatState ~= s.GoatState)
					or previous.RoleXP ~= s.RoleXP
					or previous.NoctharQuest ~= s.NoctharQuest
					or previous.MarshQuest ~= s.MarshQuest
					or previous.AbyssKnown ~= s.AbyssKnown
					or previous.Equipment.Weapon ~= s.Equipment.Weapon
					or previous.Equipment.Armor ~= s.Equipment.Armor
					or previous.Equipment.Tool ~= s.Equipment.Tool
				)
			then
				draw()
			end
			if cropLabel and s.CropStage == "Growing" then
				cropLabel.Text = "Growing  |  " .. s.CropSeconds .. "s to harvest"
			end
		end,
	}
end
return Journal
