local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.Catalog)
local Rules = require(Shared.Rules)
local Journey = require(script.Parent.JourneyService)
local World = require(script.Parent.World)
local Cleric = {}

function Cleric.cast(g, player, session, root, humanoid, now)
	if session.data.Role ~= "Cleric" or not session.data.Arrived then
		return
	end
	local spell = Catalog.Grace
	local ready = session.graceReady or 0
	if ready > now then
		g:send(player, "Beacon of Grace is ready in " .. math.ceil(ready - now) .. "s.")
		return
	end
	local vitals = Journey.vitals(session, now)
	if vitals.Mana < spell.Mana then
		g:send(player, "Beacon of Grace needs " .. spell.Mana .. " mana.")
		return
	end

	local inRift = g.participants[player] == true
	local allies = {}
	for ally, other in g.data.sessions do
		if
			ally == player
			or other.closing
			or not other.data.Arrived
			or (g.participants[ally] == true) ~= inRift
		then
			continue
		end
		local allyRoot, health = g:body(ally)
		if allyRoot and health.Health < health.MaxHealth then
			local distance = (root.Position - allyRoot.Position).Magnitude
			if
				Rules.inRange(distance, spell.Range)
				and World.visible(player.Character, ally.Character, allyRoot.Position)
			then
				table.insert(allies, {
					player = ally,
					root = allyRoot,
					humanoid = health,
					fraction = health.Health / health.MaxHealth,
					distance = distance,
				})
			end
		end
	end
	table.sort(allies, function(a, b)
		if a.fraction ~= b.fraction then
			return a.fraction < b.fraction
		end
		if a.distance ~= b.distance then
			return a.distance < b.distance
		end
		return a.player.UserId < b.player.UserId
	end)

	local needsHealing = humanoid.Health < humanoid.MaxHealth
	if not needsHealing and #allies == 0 then
		g:send(player, "No wounded allies within reach.")
		return
	end
	vitals.Mana -= spell.Mana
	session.graceReady = now + spell.Cooldown
	g:drawWeapon(player, false)
	g.net.Effect:FireAllClients("GraceCast", root.CFrame, player.Character)

	local power = Journey.stats(session.data).GracePower
	if needsHealing then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + power)
		g.net.Effect:FireAllClients("GraceHeal", root.CFrame)
	end
	for i = 1, math.min(#allies, spell.Allies) do
		local ally = allies[i]
		ally.humanoid.Health = math.min(ally.humanoid.MaxHealth, ally.humanoid.Health + power)
		g.net.Effect:FireAllClients("GraceHeal", ally.root.CFrame)
		g:send(ally.player, "Beacon of Grace restored your health.")
	end
	g:send(player, "Beacon of Grace restored health.")
end

return Cleric
