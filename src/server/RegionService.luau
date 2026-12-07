local Lighting = game:GetService("Lighting")
local Profile = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Profile)
local World = require(script.Parent.World)
local Region = {}

local requests = {
	Nocthar = { key = "Nocthar", kind = "Travel" },
	Marsh = { key = "Marsh", kind = "Travel" },
	NoctharReturn = { key = "Nocthar", kind = "Return" },
	MarshReturn = { key = "Marsh", kind = "Return" },
	NoctharLore = { key = "Nocthar", kind = "Lore" },
	MarshLore = { key = "Marsh", kind = "Lore" },
}
local recipes = {
	BrewVeil = "VeilTonic",
	FuseAbyss = "AbyssalBlood",
	GloamInlay = "GloamInlay",
	BrewWayleaf = "WayleafRemedy",
	BrewNightleaf = "NightleafElixir",
}

function Region.keyAt(g, position)
	for id, realm in g.world.darkHomelands or {} do
		if math.abs(position.X - realm.center) <= 102.5 and math.abs(position.Z) <= 107.5 then
			return id
		end
	end
	if math.abs(position.X) < 145 and position.Z > -152 and position.Z < 91 then
		return "AshenHollow"
	end
	return ""
end

function Region.action(g, player, session, arg)
	local realms = g.world.darkHomelands
	if not realms or g.participants[player] then
		return
	end
	local p = session.data
	local route = requests[arg]
	if route then
		local realm = realms[route.key]
		if route.kind == "Travel" and g:near(player, realm.route) then
			if not p.Arrived then
				g:send(player, "Visit your own homeland before taking this trail.")
				return
			end
			g:arriveHome(player, realm.race)
			g:send(player, "You reach " .. realm.name .. ". Visit the keeper to learn about the region.")
		elseif route.kind == "Return" then
			if p.Arrived and g:near(player, g.world.returnPads[realm.race]) then
				g:returnToHollow(player)
				g:send(player, "You return to Ashen Hollow.")
			else
				g:send(player, "Approach the open side of the return gate; the route must be clear.")
			end
		elseif route.kind == "Lore" and p.Arrived and g:near(player, realm.record) then
			local result = Profile.regionalQuest(p, route.key)
			local destination = if route.key == "Nocthar"
				then "a Crimson Mana Stone from the vault"
				else "a Void Mana Stone from the sunken shrine"
			local message = if result == "Started"
				then "The keeper asks you to bring " .. destination .. "."
				elseif result == "NeedsStone" then "The keeper is still waiting for " .. destination .. "."
				elseif result == "Reward" then "The keeper records your gift. Earned 50 XP and 6 coin."
				else "The keeper thanks you for your help."
			g:send(player, message)
		end
		return
	end
	if not p.Arrived or (arg ~= "Still" and not recipes[arg]) then
		return
	end
	for _, realm in realms do
		if g:near(player, realm.still) then
			if arg == "Still" then
				g:send(player, "Prepare a remedy or combine Crimson and Void.", false, "VeilStill")
				return
			end
			local made, reason = Profile.craft(p, recipes[arg], "VeilStill")
			if made then
				p.Wildlands.HerbalXP = math.min(100000000, p.Wildlands.HerbalXP + 10)
				if arg == "FuseAbyss" then
					p.Wildlands.AbyssKnown = true
				end
				g:send(
					player,
					"Prepared " .. Profile.Items[recipes[arg]].Name .. ". Herbalism XP +10.",
					false,
					"VeilStill"
				)
			else
				g:send(player, reason or "Bring the required ingredients to this still.", false, "VeilStill")
			end
			return
		end
	end
end

function Region.vampirePower(clockTime, sheltered)
	if clockTime < 6 or clockTime >= 18 then
		return 1.08
	end
	return if sheltered then 1 else 0.90
end

function Region.attackPower(player, root, race)
	if race ~= "Vampire" then
		return 1
	end
	local clockTime = Lighting.ClockTime
	if clockTime < 6 or clockTime >= 18 then
		return Region.vampirePower(clockTime, false)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	params.RespectCanCollide = true
	local roof = workspace:Raycast(root.Position, Vector3.new(0, 44, 0), params)
	return Region.vampirePower(clockTime, roof ~= nil)
end

function Region.miasmaDamage(race, protected)
	return if protected then 0 elseif race == "Ghoul" then 1 else 4
end

function Region.step(g, now)
	local marsh = g.world.darkHomelands.Marsh
	for player, s in g.data.sessions do
		local root, h = g:body(player)
		if
			not root
			or s.closing
			or not s.data.Arrived
			or Region.keyAt(g, root.Position) ~= "Marsh"
			or root.Position.Y > 5
		then
			continue
		end
		for _, pool in marsh.pools do
			local relative = root.Position - pool.Position
			if math.abs(relative.X) <= pool.Size.X / 2 and math.abs(relative.Z) <= pool.Size.Z / 2 then
				local damage = Region.miasmaDamage(s.data.Race, (s.miasmaWardUntil or 0) > now)
				if damage > 0 then
					h:TakeDamage(damage)
				end
				if damage > 0 and now >= (s.miasmaHintAt or 0) then
					s.miasmaHintAt = now + 8
					g:send(
						player,
						"Miasma hurts in the pools. Return to the raised reedwalk or use Veil Tonic."
					)
				end
				break
			end
		end
	end
end

function Region.bind(g)
	local function prompt(part, label, action)
		World.prompt(part, label, function(player)
			g:handle(player, "Region", action)
		end)
	end
	for id, realm in g.world.darkHomelands do
		prompt(realm.route, "Visit homeland", id)
		prompt(g.world.returnPads[realm.race], "Return to Ashen Hollow", id .. "Return")
		prompt(realm.record, "Speak to the keeper", id .. "Lore")
		prompt(realm.still, "Open veil still", "Still")
	end
end

return Region
