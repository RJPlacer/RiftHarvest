local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Profile = require(Shared.Profile)
local World = require(script.Parent.World)
local Highlands = require(script.Parent.Highlands)
local Wildlands = {}

local farmActions = { Plant = true, Water = true, Enrich = true, Harvest = true }
local recipeActions = { Porridge = "Hearth", Growth = "Refinery" }

function Wildlands.action(g, player, session, action)
	local w = g.world.highlands
	local p = session.data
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
		g:teleport(player, g.world.homes.Barbarian)
		g:send(player, "Grimhorn Highlands. Gather oat seed and visit the terraces.")
	elseif action == "Leave" and g:near(player, g.world.returnPads.Barbarian) then
		g:teleport(player, Vector3.new(0, 5, 23))
		g:send(player, "You return to Ashen Hollow.")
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
		g:send(player, "Nature and Earth form stable Growth Essence.", false, "Refinery")
	elseif recipeActions[action] then
		local station = recipeActions[action]
		local part = if station == "Refinery" then w.refinery else w.hearth
		if not g:near(player, part) then
			return
		end
		if Profile.craft(p, action, station) then
			if action == "Growth" then
				p.Wildlands.GrowthKnown = true
			end
			g:send(
				player,
				"Prepared " .. Profile.Items[Profile.Recipes[action].Item].Name .. ".",
				false,
				station
			)
		else
			g:send(player, "Check the required ingredients in your pack.", false, station)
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
	task.spawn(function()
		while w.goat.Parent do
			local dt = task.wait(0.25)
			Highlands.moveGoat(w, math.min(0.4, dt), os.clock())
		end
	end)
end

return Wildlands
