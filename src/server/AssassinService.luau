local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Catalog)
local Assassin = {}

function Assassin.step(g, player, session, root, now)
	if session.data.Role ~= "Assassin" or not session.data.Arrived then
		return
	end
	local remaining = (session.veilReady or 0) - now
	if remaining > 0 then
		g:send(player, "Veil Step is ready in " .. math.ceil(remaining) .. "s.")
		return
	end
	local accepted, message = g.dodge:start(player, session.data.Race, "Forward", now)
	if not accepted then
		g:send(player, message)
		return
	end
	session.veilReady = now + Catalog.VeilStep.Cooldown
	session.veilStrikeUntil = now + Catalog.VeilStep.Window
	g.net.Effect:FireAllClients("VeilStep", root.CFrame, player.Character)
	g:send(
		player,
		"Veil Step empowers your next hit against a monster for " .. Catalog.VeilStep.Window .. "s."
	)
end

return Assassin
