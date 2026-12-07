local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Profile = require(Shared.Profile)
local World = require(script.Parent.World)
local Highlands = require(script.Parent.Highlands)
local Weather = require(script.Parent.WeatherService)
local Wildlands = {}

local farmActions = { Plant = true, Water = true, Enrich = true, Harvest = true }
local campActions = { Camp1 = 1, Camp2 = 2 }

function Wildlands.fishingState(session, now)
	local cast = session.fishing
	if not cast or now > cast.Expires then
		return "Idle"
	end
	return if now < cast.BiteAt then "Waiting" else "Bite"
end

local function clearCamp(g, player)
	local camp = g.camps and g.camps[player]
	if camp then
		g.camps[player] = nil
		camp.model:Destroy()
	end
end

function Wildlands.remove(g, player)
	clearCamp(g, player)
	Wildlands.stable(g, player)
end

function Wildlands.stable(g, player)
	local pet = g.companions and g.companions[player]
	if pet then
		g.companions[player] = nil
		pet.model:Destroy()
	end
end

local function companionAction(g, player, session, action, now)
	local w = g.world.highlands
	local profile = session.data
	if action == "FeedGoat" or action == "CallGoat" or action == "GoatPost" then
		if not g:near(player, w.trough) then
			return
		end
	elseif action == "StableGoat" or action == "StayGoat" or action == "FollowGoat" then
		local pet = g.companions and g.companions[player]
		if not pet or not g:near(player, pet.model.PrimaryPart) then
			return
		end
	end
	local message = "A familiar goat comes to this post for highland oats."
	if action == "FeedGoat" then
		if profile.Wildlands.GoatTrust == 3 then
			message = "Your crag goat already trusts you."
		elseif now < (session.nextGoatFeed or 0) then
			message = "Give the goat a moment before feeding again."
		elseif Profile.remove(profile, "HighlandOats", 2) then
			profile.Wildlands.GoatTrust += 1
			session.nextGoatFeed = now + 8
			message = if profile.Wildlands.GoatTrust == 3
				then "You have bonded with a crag goat. Call it at the post."
				else "The goat eats two oats and grows more comfortable around you."
		else
			message = "Bring two highland oats from the terraces."
		end
	elseif action == "CallGoat" then
		g.companions = g.companions or {}
		if profile.Wildlands.GoatTrust < 3 then
			message = "Earn the goat's trust first."
		elseif g.companions[player] then
			message = "Your companion is already in the valley."
		else
			local pet = w.goat:Clone()
			pet.Name = "Tamed crag goat"
			pet:PivotTo(CFrame.new(w.trough.Position + Vector3.new(3.7, 0.15, 1.8)))
			pet.Parent = w.goat.Parent
			World.label(pet.PrimaryPart, "CRAG GOAT COMPANION")
			g.companions[player] = { model = pet, following = true }
			message = "Your crag goat follows you around the valley."
		end
	elseif action == "StableGoat" then
		Wildlands.stable(g, player)
		message = "Your crag goat returns to the feeding post."
	elseif action == "StayGoat" or action == "FollowGoat" then
		g.companions[player].following = action == "FollowGoat"
		message = if action == "StayGoat" then "Your companion stays here." else "Your companion follows."
	end
	g:send(player, message, false, "Companion")
end

local function stepCompanions(g, dt)
	for player, pet in g.companions or {} do
		local root = g:body(player)
		if not root or math.abs(root.Position.X) > 93 or root.Position.Z < 501 or root.Position.Z > 755 then
			Wildlands.stable(g, player)
		elseif pet.following then
			local pivot = pet.model:GetPivot()
			local behind = root.CFrame * CFrame.new(2.2, 0, 5.1)
			local delta = (behind.Position - pivot.Position) * Vector3.new(1, 0, 1)
			if delta.Magnitude > 2.25 then
				local step = delta.Unit
					* math.min(delta.Magnitude, if delta.Magnitude > 50 then delta.Magnitude else 13 * dt)
				local nextPosition = pivot.Position + step
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { player.Character, pet.model }
				params.RespectCanCollide = true
				local blocked = workspace:Blockcast(pivot, Vector3.new(1.2, 1.1, 1.65), step, params)
				if not blocked then
					pet.model:PivotTo(CFrame.lookAt(nextPosition, nextPosition + delta.Unit))
				end
			end
		end
	end
end

local function prepare(g, player, p, recipeId, station, panel)
	local made, failure = Profile.craft(p, recipeId, station)
	if not made then
		g:send(player, failure or "Check the required ingredients in your pack.", false, panel)
		return
	end
	if recipeId == "Growth" then
		p.Wildlands.GrowthKnown = true
	end
	local recipe = Profile.Recipes[recipeId]
	local message = "Prepared " .. Profile.Items[recipe.Item].Name .. "."
	if recipe.CookXP then
		message ..= " Cook XP +" .. recipe.CookXP .. "."
	end
	g:send(player, message, false, panel)
end

local function actAtCamp(g, player, session, action)
	local site = session.campSite
	if not site or not g:near(player, site) then
		return
	end
	g.camps = g.camps or {}
	local camp = g.camps[player]
	if action == "Pitch" then
		if camp then
			g:send(player, "You already have a camp. Pack it up first.", false, "Camp")
			return
		end
		for _, other in g.camps do
			if other.site == site then
				g:send(player, "Someone is using this clearing.", false, "Camp")
				return
			end
		end
		if not Profile.remove(session.data, "CampKit", 1) then
			g:send(player, "Make a Trail Camp Kit at the clan hearth.", false, "Camp")
			return
		end
		local model, warmth = Highlands.buildCamp(g.world.root, site, World)
		local newCamp = { site = site, model = model, warmth = warmth }
		g.camps[player] = newCamp
		task.delay(180, function()
			if g.camps[player] == newCamp then
				clearCamp(g, player)
			end
		end)
		g:send(player, "Camp pitched for three minutes.", false, "Camp")
	elseif camp and camp.site == site then
		if action == "PackCamp" then
			clearCamp(g, player)
			g:send(player, "Camp packed away.", false, "Camp")
		elseif action == "CampRest" then
			g:rest(player, "Camp")
		elseif Profile.Recipes[action] and Profile.Recipes[action].CookXP then
			prepare(g, player, session.data, action, "Hearth", "Camp")
		end
	end
end

local function fish(g, player, session, action, now)
	local p = session.data
	local state = Wildlands.fishingState(session, now)
	if action == "Fish" then
		g:send(player, "Cast your line and reel when the float dips.", false, "Fishing")
	elseif p.Equipment.Tool ~= "FishingRod" then
		session.fishing = nil
		g:send(player, "Craft a Riverwood Rod at the hearth and equip it from your pack.", false, "Fishing")
	elseif action == "Cast" then
		if state ~= "Idle" or now < (session.fishingCooldown or 0) then
			return
		end
		local storm = Weather.at(g, g.world.highlands.dock.Position, now) == "Storm"
		local biteAt = now + g.random:NextInteger(22, 36) / 10
		session.fishing = { BiteAt = biteAt, Expires = biteAt + 1.65, InStorm = storm }
		g:send(player, "Line cast. Watch your float.", false, "Fishing")
	elseif session.fishing then
		local cast = session.fishing
		session.fishing = nil
		session.fishingCooldown = now + 1
		if state ~= "Bite" then
			g:send(
				player,
				if state == "Waiting" then "Too early. Cast again." else "The fish slipped away.",
				false,
				"Fishing"
			)
			return
		end
		local rareChance = Profile.perchChance(p.Wildlands.FishingXP)
		if cast.InStorm then
			rareChance += 15
		end
		local item = if g.random:NextInteger(1, 100) <= rareChance then "RiverPerch" else "HighlandTrout"
		if Profile.add(p, item, 1) then
			p.Wildlands.FishingXP = math.min(100000000, p.Wildlands.FishingXP + 10)
			g:send(player, "Caught " .. Profile.Items[item].Name .. ". Fishing XP +10.", false, "Fishing")
		else
			g:send(player, "Your pack is full.", false, "Fishing")
		end
	end
end

function Wildlands.action(g, player, session, action, now)
	local w = g.world.highlands
	local p = session.data
	local recipe = Profile.Recipes[action]
	if not w or g.participants[player] then
		return
	end
	if not p.Arrived then
		if action == "Travel" and g:near(player, w.gate) then
			g:send(player, "Visit your ancestral homeland before taking the Grimhorn trail.")
		end
		return
	end
	if action == "Travel" and g:near(player, w.gate) then
		g:arriveHome(player, "Barbarian")
		g:send(player, "Grimhorn Highlands. Gather oat seed and visit the terraces.")
	elseif action == "Leave" then
		if g:near(player, g.world.returnPads.Barbarian) then
			g:returnToHollow(player)
			g:send(player, "You return to Ashen Hollow.")
		else
			g:send(player, "Approach the open side of the Grimhorn return gate; the route must be clear.")
		end
	elseif action == "Seed" and g:near(player, w.seed) then
		-- The rack gives a replacement only when the player has no seed or standing crop.
		if p.Wildlands.Planted or (p.Inventory.HighlandSeed or 0) > 0 then
			g:send(player, "You already have a seed or a planted crop.")
		elseif Profile.add(p, "HighlandSeed", 1) then
			g:send(player, "Oat seed gathered. Take it to the terraces.")
		else
			g:send(player, "Make room for one seed in your pack.")
		end
	elseif action == "Field" and g:near(player, w.field) then
		g:send(player, "This terrace gives you a personal plot.", false, "Field")
	elseif farmActions[action] and g:near(player, w.field) then
		g:send(player, Profile.farm(p, action, os.time()), false, "Field")
	elseif action == "Watch" and g:near(player, w.watch) then
		if not p.Wildlands.Ridge then
			p.Wildlands.Ridge = true
			p.XP = math.min(100000000, p.XP + 15)
		end
		g:send(player, "Old Watch discovered. The clans left this cairn to warn travelers of the scar above.")
	elseif action == "Hearth" and g:near(player, w.hearth) then
		g:send(player, "The clan hearth is lit.", false, "Hearth")
	elseif action == "Refinery" and g:near(player, w.refinery) then
		g:send(
			player,
			"Combine Nature and Earth for Growth, or Earth and Storm for Magnetism.",
			false,
			"Refinery"
		)
	elseif (action == "Fish" or action == "Cast" or action == "Reel") and g:near(player, w.dock) then
		fish(g, player, session, action, now)
	elseif campActions[action] then
		local site = w.campSites and w.campSites[campActions[action]]
		if site and g:near(player, site) then
			session.campSite = site
			g:send(player, "This clearing is suitable for a temporary camp.", false, "Camp")
		end
	elseif action == "Pitch" or action == "PackCamp" or action == "CampRest" then
		actAtCamp(g, player, session, action)
	elseif
		action == "GoatPost"
		or action == "FeedGoat"
		or action == "CallGoat"
		or action == "StableGoat"
		or action == "StayGoat"
		or action == "FollowGoat"
	then
		companionAction(g, player, session, action, now)
	elseif recipe and (recipe.Station == "Hearth" or recipe.Station == "Refinery") then
		local station = recipe.Station
		local part = if station == "Refinery" then w.refinery else w.hearth
		if g:near(player, part) then
			prepare(g, player, p, action, station, station)
		elseif recipe.CookXP then
			actAtCamp(g, player, session, action)
		end
	end
end

function Wildlands.bind(g)
	local w = g.world.highlands
	local function prompt(part, label, action)
		World.prompt(part, label, function(player)
			g:handle(player, "Wildlands", action)
		end)
	end
	prompt(w.gate, "Travel to Grimhorn", "Travel")
	prompt(g.world.returnPads.Barbarian, "Return to Ashen Hollow", "Leave")
	prompt(w.seed, "Gather oat seed", "Seed")
	prompt(w.field, "Tend your plot", "Field")
	prompt(w.watch, "Examine cairn", "Watch")
	prompt(w.hearth, "Cook a meal", "Hearth")
	prompt(w.refinery, "Open refinery", "Refinery")
	prompt(w.dock, "Fish at the dock", "Fish")
	prompt(w.trough, "Care for crag goats", "GoatPost")
	for i, site in w.campSites do
		prompt(site, "Use clearing", "Camp" .. i)
	end
	task.spawn(function()
		while w.goat.Parent do
			local dt = task.wait(0.25)
			Highlands.moveGoat(w, math.min(0.4, dt), os.clock())
			stepCompanions(g, math.min(0.4, dt))
		end
	end)
end

return Wildlands
