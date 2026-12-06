--!strict
local Profile = {}
type Item = {
	Name: string,
	Kind: string,
	Quality: string,
	Description: string,
	Element: string?,
	Purity: number?,
	Energy: number?,
	Corruption: number?,
	Slot: string?,
	Power: number?,
	Defense: number?,
	Unique: boolean?,
}
type Recipe = { Item: string, Cost: { [string]: number } }
local items: { [string]: Item } = {
	Nature_Common = {
		Name = "Nature Mana Stone",
		Kind = "Mana Stone",
		Element = "Nature",
		Quality = "Common",
		Purity = 70,
		Energy = 10,
		Corruption = 4,
		Description = "Offer at a rift or refine at a forge.",
	},
	Earth_Common = {
		Name = "Earth Mana Stone",
		Kind = "Mana Stone",
		Element = "Earth",
		Quality = "Common",
		Purity = 70,
		Energy = 10,
		Corruption = 4,
		Description = "Offer at a rift or refine at a forge.",
	},
	Void_Rare = {
		Name = "Void Mana Stone",
		Kind = "Mana Stone",
		Element = "Void",
		Quality = "Rare",
		Purity = 82,
		Energy = 30,
		Corruption = 18,
		Description = "A crystal left by a rift guardian.",
	},
	RiftCore = {
		Name = "Awakened Rift Core",
		Kind = "Rift Core",
		Element = "Void",
		Quality = "Rare",
		Purity = 85,
		Energy = 45,
		Corruption = 12,
		Description = "Proof that you survived the First Fracture.",
	},
	Essence = {
		Name = "Refined Essence",
		Kind = "Raw Essence",
		Quality = "Uncommon",
		Energy = 15,
		Description = "Concentrated energy for forging.",
	},
	RiftHide = {
		Name = "Rift Hide",
		Kind = "Resource",
		Quality = "Common",
		Description = "Salvaged material for crafting.",
	},
	Iron = {
		Name = "Bog Iron",
		Kind = "Resource",
		Quality = "Common",
		Description = "Ore recovered along the old mining trails.",
	},
	Herbs = {
		Name = "Wayleaf",
		Kind = "Resource",
		Quality = "Common",
		Description = "A hardy herb that grows near old camps.",
	},
	Ration = {
		Name = "Trail Ration",
		Kind = "Food",
		Quality = "Common",
		Description = "Restores hunger and a little health.",
	},
	Tonic = {
		Name = "Wayleaf Tonic",
		Kind = "Food",
		Quality = "Common",
		Description = "Restores health and mana.",
	},
	IronBlade = {
		Name = "Iron Blade",
		Kind = "Weapon",
		Quality = "Uncommon",
		Slot = "Weapon",
		Power = 5,
		Unique = true,
		Description = "Adds physical damage.",
	},
	HardenedBlade = {
		Name = "Hardened Blade",
		Kind = "Weapon",
		Quality = "Rare",
		Slot = "Weapon",
		Power = 9,
		Unique = true,
		Description = "An essence-forged improvement to the Iron Blade.",
	},
	WardCoat = {
		Name = "Ward Coat",
		Kind = "Armor",
		Quality = "Uncommon",
		Slot = "Armor",
		Defense = 4,
		Unique = true,
		Description = "Reduces incoming damage.",
	},
	MiningPick = {
		Name = "Mining Pick",
		Kind = "Tool",
		Quality = "Uncommon",
		Slot = "Tool",
		Unique = true,
		Description = "Adds one ore to iron deposits while equipped.",
	},
}
Profile.Items = table.freeze(items)
local recipes: { [string]: Recipe } = {
	RefineNature = { Item = "Essence", Cost = { Nature_Common = 2 } },
	RefineEarth = { Item = "Essence", Cost = { Earth_Common = 2 } },
	IronBlade = { Item = "IronBlade", Cost = { Iron = 2, RiftHide = 1 } },
	HardenedBlade = { Item = "HardenedBlade", Cost = { IronBlade = 1, Essence = 1 } },
	WardCoat = { Item = "WardCoat", Cost = { RiftHide = 2, Iron = 1 } },
	MiningPick = { Item = "MiningPick", Cost = { Iron = 2 } },
	Tonic = { Item = "Tonic", Cost = { Herbs = 2 } },
	Ration = { Item = "Ration", Cost = { Herbs = 1 } },
}
Profile.Recipes = table.freeze(recipes)
local styles: { [string]: boolean } = { Ash = true, Moss = true, Copper = true }
local roles: { [string]: boolean } = { Warrior = true, Archer = true, Mage = true }
Profile.Styles = table.freeze(styles)
Profile.Roles = table.freeze(roles)
export type Data = {
	Version: number,
	Race: string,
	Role: string,
	XP: number,
	RiftWins: number,
	Inventory: { [string]: number },
	Equipment: { [string]: string },
	Appearance: string,
	Arrived: boolean,
	ForgeXP: number,
	RoleXP: number,
	Currency: number,
	Quest: number,
	Quiet: boolean,
}
function Profile.new(): Data
	return {
		Version = 2,
		Race = "",
		Role = "",
		XP = 0,
		RiftWins = 0,
		Inventory = {},
		Equipment = {},
		Appearance = "Ash",
		Arrived = false,
		ForgeXP = 0,
		RoleXP = 0,
		Currency = 0,
		Quest = 0,
		Quiet = false,
	}
end
local function validCount(n: any, maximum: number): boolean
	return type(n) == "number" and n >= 0 and n <= maximum and n % 1 == 0
end
function Profile.decode(raw: any): Data?
	if type(raw) ~= "table" or (raw.Version ~= 1 and raw.Version ~= 2) then
		return nil
	end
	if raw.Race ~= "" and raw.Race ~= "Elf" and raw.Race ~= "Dwarf" then
		return nil
	end
	if raw.Role ~= "" and not (type(raw.Role) == "string" and Profile.Roles[raw.Role]) then
		return nil
	end
	local out = Profile.new()
	out.Race, out.Role = raw.Race, raw.Role
	if raw.Version == 1 then
		out.Arrived = out.Race ~= ""
		if not out.Arrived then
			out.Role = ""
		end
	else
		if
			type(raw.Arrived) ~= "boolean"
			or type(raw.Quiet) ~= "boolean"
			or type(raw.Appearance) ~= "string"
			or not Profile.Styles[raw.Appearance]
		then
			return nil
		end
		for _, key in { "ForgeXP", "RoleXP", "Currency", "Quest" } do
			if not validCount(raw[key], 100000000) then
				return nil
			end
		end
		out.Arrived, out.Quiet, out.Appearance = raw.Arrived, raw.Quiet, raw.Appearance
		out.ForgeXP, out.RoleXP, out.Currency, out.Quest = raw.ForgeXP, raw.RoleXP, raw.Currency, raw.Quest
	end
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
		local item = if type(key) == "string" then Profile.Items[key] else nil
		if not item then
			return nil
		end
		if not validCount(amount, if item.Unique then 1 else 60) then
			return nil
		end
		out.Inventory[key] = amount
	end
	if Profile.count(out) > 60 then
		return nil
	end
	if raw.Version == 2 then
		if type(raw.Equipment) ~= "table" then
			return nil
		end
		for slot, id in raw.Equipment do
			local item = if type(id) == "string" then Profile.Items[id] else nil
			if not item or item.Slot ~= slot or (out.Inventory[id] or 0) < 1 then
				return nil
			end
			out.Equipment[slot] = id
		end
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
	local definition = Profile.Items[item]
	if not definition or (definition.Unique and (data.Inventory[item] or 0) + amount > 1) then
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
function Profile.remove(data: Data, id: string, amount: number): boolean
	if not validCount(amount, 60) or amount == 0 or (data.Inventory[id] or 0) < amount then
		return false
	end
	local left = data.Inventory[id] - amount
	if left > 0 then
		data.Inventory[id] = left
	else
		data.Inventory[id] = nil
	end
	local item = Profile.Items[id]
	if left == 0 and item and item.Slot and data.Equipment[item.Slot] == id then
		data.Equipment[item.Slot] = nil
	end
	return true
end
function Profile.equip(data: Data, id: string): boolean
	local item = Profile.Items[id]
	if not item or not item.Slot or (data.Inventory[id] or 0) < 1 then
		return false
	end
	if data.Equipment[item.Slot] == id then
		data.Equipment[item.Slot] = nil
	else
		data.Equipment[item.Slot] = id
	end
	return true
end
function Profile.craft(data: Data, id: string): boolean
	local recipe = Profile.Recipes[id]
	if not recipe then
		return false
	end
	if Profile.Items[recipe.Item].Unique and (data.Inventory[recipe.Item] or 0) > 0 then
		return false
	end
	for material, amount in recipe.Cost do
		if (data.Inventory[material] or 0) < amount then
			return false
		end
	end
	for material, amount in recipe.Cost do
		Profile.remove(data, material, amount)
	end
	return Profile.add(data, recipe.Item, 1)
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
