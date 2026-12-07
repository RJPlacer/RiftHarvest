--!strict
local InventoryView = {}
local qualities: { [string]: number } = {
	Common = 1,
	Uncommon = 2,
	Rare = 3,
	Epic = 4,
	Legendary = 5,
	Mythic = 6,
	Primordial = 7,
}
InventoryView.Categories = table.freeze({ "All", "Gear", "Materials", "Energy", "Food", "Tools" })
function InventoryView.category(item: any): string
	if item.Kind == "Weapon" or item.Kind == "Armor" then
		return "Gear"
	elseif item.Kind == "Mana Stone" or item.Kind == "Raw Essence" or item.Kind == "Rift Core" then
		return "Energy"
	elseif item.Kind == "Food" then
		return "Food"
	elseif item.Kind == "Tool" then
		return "Tools"
	end
	return "Materials"
end
function InventoryView.sameMap(a: { [string]: any }, b: { [string]: any }): boolean
	for key, value in a do
		if b[key] ~= value then
			return false
		end
	end
	for key, value in b do
		if a[key] ~= value then
			return false
		end
	end
	return true
end
function InventoryView.list(
	inventory: { [string]: number },
	definitions: { [string]: any },
	filter: string,
	query: string,
	sortMode: string
): { string }
	local ids: { string } = {}
	local needle = string.lower(query)
	for id, amount in inventory do
		local item = definitions[id]
		if
			amount > 0
			and item
			and (filter == "All" or InventoryView.category(item) == filter)
			and (needle == "" or string.find(string.lower(item.Name), needle, 1, true))
		then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		if sortMode == "Rarity" then
			local qa, qb = qualities[definitions[a].Quality] or 0, qualities[definitions[b].Quality] or 0
			if qa ~= qb then
				return qa > qb
			end
		elseif sortMode == "Quantity" and inventory[a] ~= inventory[b] then
			return inventory[a] > inventory[b]
		end
		local na, nb = string.lower(definitions[a].Name), string.lower(definitions[b].Name)
		if na == nb then
			return a < b
		end
		return na < nb
	end)
	return ids
end
-- This decides only which existing remote to request. The server still validates every action.
function InventoryView.action(
	id: string,
	inventory: { [string]: number },
	definitions: { [string]: any },
	role: string
): string?
	local item = definitions[id]
	if not item or (inventory[id] or 0) <= 0 then
		return nil
	end
	if item.Slot and (not item.Role or item.Role == role) then
		return "Equip"
	end
	if item.Kind == "Food" then
		return "Use"
	end
	return nil
end
function InventoryView.assign(
	slots: { [number]: string },
	slot: number,
	id: string,
	inventory: { [string]: number },
	definitions: { [string]: any },
	role: string
): boolean
	if
		slot % 1 ~= 0
		or slot < 1
		or slot > 6
		or not InventoryView.action(id, inventory, definitions, role)
	then
		return false
	end
	if slots[slot] == id then
		slots[slot] = nil
		return true
	end
	for index = 1, 6 do
		if slots[index] == id then
			slots[index] = nil
		end
	end
	slots[slot] = id
	return true
end
return table.freeze(InventoryView)
