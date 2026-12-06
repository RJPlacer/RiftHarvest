local Profile = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Profile)
local World = require(script.Parent.World)
local Hunting = {}

local function clear(g, id)
	local pile = g.remains[id]
	if not pile then
		return
	end
	g.remains[id] = nil
	pile.part:Destroy()
end

function Hunting.leaveRemains(g, m, killer)
	local claims = {}
	for player, damage in m.contributors do
		local session = g.data.sessions[player]
		if session and not session.closing and (player == killer or damage >= m.max * 0.2) then
			claims[player] = true
		end
	end
	if next(claims) == nil then
		return
	end
	g.remains = g.remains or {}
	g.nextRemainsId = (g.nextRemainsId or 0) + 1
	local id = tostring(g.nextRemainsId)
	local p = m.part.Position
	local part = World.part(
		g.world.root,
		"Windstep tracks and remains",
		Vector3.new(2, 0.42, 2.25),
		Vector3.new(p.X, 0.45, p.Z),
		Color3.fromRGB(182, 152, 108),
		Enum.Material.Fabric
	)
	part.CanCollide = false
	part.CanQuery = false
	part:SetAttribute("HarvestId", id)
	g.remains[id] = { part = part, claims = claims }
	World.prompt(part, "Dress the deer", function(player)
		g:handle(player, "HarvestRemains", id)
	end)
	task.delay(40, function()
		clear(g, id)
	end)
	for player in claims do
		g:send(player, "Hunt complete. Gather your share from the remains.")
	end
end

function Hunting.claim(g, player, session, id)
	local pile = g.remains and g.remains[id]
	if not pile or not g:near(player, pile.part) then
		return
	end
	if not pile.claims[player] then
		g:send(player, "You do not have a share of these remains.")
		return
	end
	if not Profile.harvestDeer(session.data) then
		g:send(player, "Make room for both the hide and venison.")
		return
	end
	pile.claims[player] = nil
	if next(pile.claims) == nil then
		clear(g, id)
	end
	g:send(player, "Gathered venison and hide. Hunter XP +10.")
end

function Hunting.remove(g, player)
	for _, creature in g.monsters.monsters or {} do
		if creature.contributors then
			creature.contributors[player] = nil
		end
	end
	for id, pile in g.remains or {} do
		pile.claims[player] = nil
		if next(pile.claims) == nil then
			clear(g, id)
		end
	end
end

return Hunting
