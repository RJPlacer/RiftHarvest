--!strict
local Rules = {}
function Rules.finite(n: any): boolean
	return type(n) == "number" and n == n and math.abs(n) < math.huge
end
function Rules.inRange(distance: number, maximum: number): boolean
	return Rules.finite(distance) and distance >= 0 and distance <= maximum
end
function Rules.allow(times: { [string]: number }, key: string, now: number, interval: number): boolean
	if not Rules.finite(now) then
		return false
	end
	local previous = times[key]
	if previous and now - previous < interval then
		return false
	end
	times[key] = now
	return true
end
-- Accepted attacks choose their move on the server, not from client payloads.
function Rules.nextSwordStep(previous: number?, last: number?, now: number): number
	if previous == nil or last == nil or now - last > 1.5 or now < last then
		return 1
	end
	return previous % 3 + 1
end

-- A successful physical parry consumes its short window, leaving normal guard.
function Rules.guardMultiplier(
	blockUntil: number,
	parryUntil: number?,
	now: number,
	magical: boolean,
	shielded: boolean?
): (number, boolean)
	if blockUntil <= now then
		return 1, false
	end
	if not magical and parryUntil ~= nil and parryUntil > now then
		return 0.15, true
	end
	return if shielded and not magical then 0.20 else 0.35, false
end

function Rules.validAction(action: any, arg: any): boolean
	if type(action) ~= "string" or #action > 16 then
		return false
	end
	if action == "ChooseRace" then
		return arg == "Elf" or arg == "Dwarf" or arg == "Barbarian" or arg == "Vampire" or arg == "Ghoul"
	end
	if action == "Dodge" then
		return arg == "Forward" or arg == "Back" or arg == "Left" or arg == "Right"
	end
	if action == "Gather" then
		return type(arg) == "string" and #arg <= 32
	end
	if action == "Stable" then
		return arg == "Menu" or arg == "Fit" or arg == "Ride" or arg == "Dismount" or arg == "Feed"
	end
	if action == "Trade" then
		return arg == "BuyRation" or arg == "SellHide"
	end
	if
		action == "Style"
		or action == "Role"
		or action == "Equip"
		or action == "Drop"
		or action == "Craft"
		or action == "Use"
		or action == "ClanQuest"
		or action == "ClanTrade"
		or action == "Wildlands"
		or action == "Region"
		or action == "HarvestRemains"
	then
		return type(arg) == "string" and #arg > 0 and #arg <= 32
	end
	return arg == nil
		and (
			action == "Sync"
			or action == "Attack"
			or action == "Ability"
			or action == "Grace"
			or action == "VeilStep"
			or action == "EnterRift"
			or action == "Return"
			or action == "Homeland"
			or action == "Block"
			or action == "Sheathe"
			or action == "Quiet"
		)
end
return table.freeze(Rules)
