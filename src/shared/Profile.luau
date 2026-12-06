--!strict
local Profile = {}
export type Data = {
	Version: number,
	Race: string,
	Role: string,
	XP: number,
	RiftWins: number,
	Inventory: { [string]: number },
}
function Profile.new(): Data
	return { Version = 1, Race = "", Role = "Warrior", XP = 0, RiftWins = 0, Inventory = {} }
end
function Profile.decode(raw: any): Data?
	if type(raw) ~= "table" or raw.Version ~= 1 then
		return nil
	end
	if raw.Race ~= "" and raw.Race ~= "Elf" and raw.Race ~= "Dwarf" then
		return nil
	end
	if raw.Role ~= "Warrior" then
		return nil
	end
	local out = Profile.new()
	out.Race = raw.Race
	for _, key in { "XP", "RiftWins" } do
		local n = raw[key]
		if type(n) ~= "number" or n ~= n or n < 0 or n > 100000000 or n % 1 ~= 0 then
			return nil
		end
	end
	out.XP, out.RiftWins = raw.XP, raw.RiftWins
	if type(raw.Inventory) ~= "table" then
		return nil
	end
	for key, amount in raw.Inventory do
		if key ~= "Nature_Common" and key ~= "Earth_Common" and key ~= "Void_Rare" then
			return nil
		end
		if type(amount) ~= "number" or amount ~= amount or amount < 0 or amount > 60 or amount % 1 ~= 0 then
			return nil
		end
		out.Inventory[key] = amount
	end
	if Profile.count(out) > 60 then
		return nil
	end
	return out
end
function Profile.count(data: Data): number
	local count = 0
	for _, amount in data.Inventory do
		count += amount
	end
	return count
end
function Profile.add(data: Data, item: string, amount: number): boolean
	if item ~= "Nature_Common" and item ~= "Earth_Common" and item ~= "Void_Rare" then
		return false
	end
	if
		amount ~= amount
		or amount % 1 ~= 0
		or amount < 1
		or amount > 60
		or Profile.count(data) + amount > 60
	then
		return false
	end
	data.Inventory[item] = (data.Inventory[item] or 0) + amount
	return true
end
function Profile.choose(data: Data, race: string): boolean
	if data.Race ~= "" or (race ~= "Elf" and race ~= "Dwarf") then
		return false
	end
	data.Race = race
	return true
end
function Profile.spendEntry(data: Data): boolean
	local nature, earth = data.Inventory.Nature_Common or 0, data.Inventory.Earth_Common or 0
	if nature + earth < 3 then
		return false
	end
	local used = math.min(3, nature)
	data.Inventory.Nature_Common = nature - used
	data.Inventory.Earth_Common = earth - (3 - used)
	return true
end
return table.freeze(Profile)
