"""RiftHarvest Chapter II: Backpack / Character / Mastery / local hotbar.
Run from C:\\RiftHarvest after committing the Storm update.
No automatic Git commit/push or cloud changes. Existing UI and server rules preserved.
"""
from pathlib import Path
import subprocess
import sys

ROOT = Path.cwd()
NEW = {
    'src/shared/InventoryView.luau': r'''--!strict
local InventoryView = {}
local qualities: { [string]: number } = {
	Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Primordial = 7,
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
function InventoryView.list(inventory: { [string]: number }, definitions: { [string]: any }, filter: string, query: string, sortMode: string): { string }
	local ids: { string } = {}
	local needle = string.lower(query)
	for id, amount in inventory do
		local item = definitions[id]
		if amount > 0 and item and (filter == "All" or InventoryView.category(item) == filter)
			and (needle == "" or string.find(string.lower(item.Name), needle, 1, true)) then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		if sortMode == "Rarity" then
			local qa, qb = qualities[definitions[a].Quality] or 0, qualities[definitions[b].Quality] or 0
			if qa ~= qb then return qa > qb end
		elseif sortMode == "Quantity" and inventory[a] ~= inventory[b] then
			return inventory[a] > inventory[b]
		end
		local na, nb = string.lower(definitions[a].Name), string.lower(definitions[b].Name)
		if na == nb then return a < b end
		return na < nb
	end)
	return ids
end
-- This decides only which existing remote to request. The server still validates every action.
function InventoryView.action(id: string, inventory: { [string]: number }, definitions: { [string]: any }, role: string): string?
	local item = definitions[id]
	if not item or (inventory[id] or 0) <= 0 then return nil end
	if item.Slot and (not item.Role or item.Role == role) then return "Equip" end
	if item.Kind == "Food" then return "Use" end
	return nil
end
function InventoryView.assign(slots: { [number]: string }, slot: number, id: string, inventory: { [string]: number }, definitions: { [string]: any }, role: string): boolean
	if slot % 1 ~= 0 or slot < 1 or slot > 6 or not InventoryView.action(id, inventory, definitions, role) then
		return false
	end
	if slots[slot] == id then
		slots[slot] = nil
		return true
	end
	for index = 1, 6 do
		if slots[index] == id then slots[index] = nil end
	end
	slots[slot] = id
	return true
end
return table.freeze(InventoryView)
''',
    'src/client/modules/Backpack.luau': r'''local InventoryView = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").InventoryView)
local UserInputService = game:GetService("UserInputService")
local Backpack = {}

function Backpack.new(gui, request, Profile, Catalog, beforeOpen, blocked)
	local ink = Color3.fromRGB(26, 30, 28)
	local surface = Color3.fromRGB(42, 47, 41)
	local accent = Color3.fromRGB(164, 139, 85)
	local paper = Color3.fromRGB(232, 222, 191)
	local muted = Color3.fromRGB(171, 170, 150)
	local rarity = {
		Common = Color3.fromRGB(155, 158, 149),
		Uncommon = Color3.fromRGB(122, 185, 117),
		Rare = Color3.fromRGB(104, 168, 226),
		Epic = Color3.fromRGB(177, 130, 226),
		Legendary = Color3.fromRGB(222, 171, 82),
		Mythic = Color3.fromRGB(224, 113, 124),
		Primordial = Color3.fromRGB(112, 218, 208),
	}
	local symbols = { Gear = "GEAR", Materials = "MAT", Energy = "MANA", Food = "USE", Tools = "TOOL" }
	local function round(parent, radius)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius or 5)
		corner.Parent = parent
	end
	local function border(parent, color)
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = color or accent
		stroke.Parent = parent
		return stroke
	end
	local function button(parent, name, title, callback)
		local b = Instance.new("TextButton")
		b.Name = name
		b.Size = UDim2.new(1, 0, 0, 32)
		b.BackgroundColor3 = surface
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamMedium
		b.TextColor3 = paper
		b.TextSize = 13
		b.TextWrapped = true
		b.Text = title
		b.ZIndex = 11
		b.Parent = parent
		round(b)
		b.Activated:Connect(callback)
		return b
	end
	local function label(parent, name, title, size, color)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, -8, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.Font = Enum.Font.Gotham
		l.TextColor3 = color or paper
		l.TextSize = size or 13
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = title
		l.ZIndex = 11
		l.Parent = parent
		return l
	end
	local function scroller(parent, name)
		local s = Instance.new("ScrollingFrame")
		s.Name = name
		s.BackgroundTransparency = 1
		s.BorderSizePixel = 0
		s.ScrollBarThickness = 5
		s.CanvasSize = UDim2.new()
		s.AutomaticCanvasSize = Enum.AutomaticSize.Y
		s.ScrollingDirection = Enum.ScrollingDirection.Y
		s.ZIndex = 10
		s.Parent = parent
		return s
	end
	local panel = Instance.new("Frame")
	panel.Name = "BackpackPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.94, 0.91)
	panel.BackgroundColor3 = ink
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Active = true
	panel.ZIndex = 10
	panel.Parent = gui
	round(panel, 9)
	border(panel)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(700, 650)
	limit.Parent = panel
	local header = label(panel, "BackpackTitle", "BACKPACK", 18)
	header.AutomaticSize = Enum.AutomaticSize.None
	header.Position = UDim2.fromOffset(12, 5)
	header.Size = UDim2.new(1, -102, 0, 34)
	header.Font = Enum.Font.Garamond
	local filters = scroller(panel, "Categories")
	filters.Position = UDim2.fromOffset(10, 44)
	filters.Size = UDim2.new(1, -20, 0, 36)
	filters.ScrollingDirection = Enum.ScrollingDirection.X
	filters.AutomaticCanvasSize = Enum.AutomaticSize.X
	filters.ScrollBarThickness = 3
	local filterLayout = Instance.new("UIListLayout")
	filterLayout.FillDirection = Enum.FillDirection.Horizontal
	filterLayout.Padding = UDim.new(0, 5)
	filterLayout.SortOrder = Enum.SortOrder.LayoutOrder
	filterLayout.Parent = filters
	local search = Instance.new("TextBox")
	search.Name = "SearchItems"
	search.Position = UDim2.fromOffset(10, 85)
	search.Size = UDim2.new(1, -126, 0, 31)
	search.BackgroundColor3 = surface
	search.BorderSizePixel = 0
	search.ClearTextOnFocus = false
	search.PlaceholderText = "Search items..."
	search.PlaceholderColor3 = muted
	search.Text = ""
	search.TextColor3 = paper
	search.Font = Enum.Font.Gotham
	search.TextSize = 13
	search.ZIndex = 11
	search.Parent = panel
	round(search)
	local grid = scroller(panel, "ItemGrid")
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellPadding = UDim2.fromOffset(6, 6)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = grid
	local detail = scroller(panel, "ItemDetails")
	local detailLayout = Instance.new("UIListLayout")
	detailLayout.Padding = UDim.new(0, 5)
	detailLayout.SortOrder = Enum.SortOrder.LayoutOrder
	detailLayout.Parent = detail
	local divider = Instance.new("Frame")
	divider.BackgroundColor3 = accent
	divider.BackgroundTransparency = 0.5
	divider.BorderSizePixel = 0
	divider.ZIndex = 10
	divider.Parent = panel
	local function reflow()
		local wide = panel.AbsoluteSize.Y < 375 and panel.AbsoluteSize.X >= 480
		if wide then
			grid.Position = UDim2.fromOffset(10, 123)
			grid.Size = UDim2.new(0.52, -17, 1, -132)
			detail.Position = UDim2.new(0.52, 5, 0, 123)
			detail.Size = UDim2.new(0.48, -15, 1, -132)
			divider.Position = UDim2.new(0.52, -1, 0, 123)
			divider.Size = UDim2.new(0, 1, 1, -132)
		else
			grid.Position = UDim2.fromOffset(10, 123)
			grid.Size = UDim2.new(1, -20, 0.59, -129)
			detail.Position = UDim2.new(0, 10, 0.59, 6)
			detail.Size = UDim2.new(1, -20, 0.41, -14)
			divider.Position = UDim2.new(0, 10, 0.59, 0)
			divider.Size = UDim2.new(1, -20, 0, 1)
		end
		local width = grid.AbsoluteSize.X
		local columns = if width >= 510 then 4 elseif width >= 350 then 3 else 2
		gridLayout.CellSize = UDim2.new(1 / columns, -8, 0, 88)
	end
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(reflow)
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local width = grid.AbsoluteSize.X
		local columns = if width >= 510 then 4 elseif width >= 350 then 3 else 2
		gridLayout.CellSize = UDim2.new(1 / columns, -8, 0, 88)
	end)
	reflow()

	local hotbar = Instance.new("Frame")
	hotbar.Name = "RiftHotbar"
	hotbar.AnchorPoint = Vector2.new(0.5, 1)
	hotbar.Position = UDim2.new(0.5, 0, 1, -16)
	hotbar.Size = UDim2.new(if UserInputService.TouchEnabled then 0.52 else 0.8, 0, 0, 54)
	hotbar.BackgroundColor3 = ink
	hotbar.BackgroundTransparency = 0.15
	hotbar.BorderSizePixel = 0
	hotbar.Visible = false
	hotbar.ZIndex = 3
	hotbar.Parent = gui
	round(hotbar)
	local barLimit = Instance.new("UISizeConstraint")
	barLimit.MaxSize = Vector2.new(460, 54)
	barLimit.Parent = hotbar
	local barLayout = Instance.new("UIGridLayout")
	barLayout.CellSize = UDim2.new(1 / 6, -4, 1, -4)
	barLayout.CellPadding = UDim2.fromOffset(3, 0)
	barLayout.FillDirectionMaxCells = 6
	barLayout.SortOrder = Enum.SortOrder.LayoutOrder
	barLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	barLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	barLayout.Parent = hotbar

	local snapshot
	local selected
	local filter = "All"
	local sortMode = "Name"
	local pendingDrop
	local slots = {}
	local slotButtons = {}
	local filterButtons = {}
	local render, renderDetail, refreshBar, togglePanel
	local function clearChildren(parent, layout)
		for _, child in parent:GetChildren() do
			if child ~= layout then child:Destroy() end
		end
	end
	local function owned(id)
		return if snapshot and id then snapshot.Inventory[id] or 0 else 0
	end
	local function quick(index)
		if not snapshot or not snapshot.Arrived or snapshot.Mounted or panel.Visible or blocked() then return end
		local id = slots[index]
		if id then
			local action = InventoryView.action(id, snapshot.Inventory, Profile.Items, snapshot.Role)
			if action then request(action, id) end
		end
	end
	for index = 1, 6 do
		local b = button(hotbar, "Slot" .. index, tostring(index) .. "\n-", function() quick(index) end)
		b.ZIndex = 4
		b.LayoutOrder = index
		b.TextSize = if UserInputService.TouchEnabled then 10 else 12
		border(b, muted)
		slotButtons[index] = b
	end
	refreshBar = function()
		hotbar.Visible = snapshot ~= nil and snapshot.Arrived and not snapshot.Mounted and not panel.Visible and not blocked()
		for index, b in slotButtons do
			local id = slots[index]
			local item = id and Profile.Items[id]
			local quantity = owned(id)
			b.Text = tostring(index) .. "\n" .. (if item then item.Name .. " x" .. quantity else "-")
			b.TextColor3 = if quantity > 0 then paper else muted
			b.BackgroundColor3 = if quantity > 0 then surface else ink
		end
	end
	local function closePanel()
		pendingDrop = nil
		panel.Visible = false
		search:ReleaseFocus()
		refreshBar()
	end
	local close = button(panel, "CloseBackpack", "Close", closePanel)
	close.Position = UDim2.new(1, -80, 0, 8)
	close.Size = UDim2.fromOffset(70, 30)
	local sort = button(panel, "SortItems", "Sort: Name", function()
		sortMode = if sortMode == "Name" then "Rarity" elseif sortMode == "Rarity" then "Quantity" else "Name"
		render()
	end)
	sort.Position = UDim2.new(1, -106, 0, 85)
	sort.Size = UDim2.fromOffset(96, 31)
	for index, name in InventoryView.Categories do
		local b = button(filters, "Filter" .. name, name, function()
			filter = name
			pendingDrop = nil
			grid.CanvasPosition = Vector2.zero
			render()
		end)
		b.LayoutOrder = index
		b.Size = UDim2.fromOffset(if name == "Materials" then 78 else 65, 30)
		filterButtons[name] = b
	end

	renderDetail = function()
		local oldPosition = detail.CanvasPosition
		clearChildren(detail, detailLayout)
		local item = selected and Profile.Items[selected]
		if not item or owned(selected) <= 0 then
			selected = nil
			pendingDrop = nil
			label(detail, "Hint", "Select an item to inspect, use, equip or assign it to the hotbar.", 13, muted)
			return
		end
		local id = selected
		local title = label(detail, "ItemName", item.Name .. "  x" .. owned(id), 16, rarity[item.Quality] or paper)
		title.Font = Enum.Font.GothamMedium
		label(detail, "ItemMeta", item.Quality .. "  |  " .. item.Kind .. (if item.Role then "  |  " .. item.Role else ""), 12, muted)
		label(detail, "Description", item.Description, 13)
		if item.Element then
			label(detail, "ElementalProperties", string.format("%s | Purity %s | Energy %s | Corruption %s", item.Element, tostring(item.Purity or "-"), tostring(item.Energy or "-"), tostring(item.Corruption or "-")), 12, muted)
		end
		local action = InventoryView.action(id, snapshot.Inventory, Profile.Items, snapshot.Role)
		if action then
			local equipped = item.Slot and snapshot.Equipment[item.Slot] == id
			button(detail, "PrimaryAction", if action == "Use" then "Use " .. item.Name elseif equipped then "Unequip" else "Equip", function()
				if snapshot and InventoryView.action(id, snapshot.Inventory, Profile.Items, snapshot.Role) == action and not snapshot.Mounted then
					request(action, id)
				end
			end)
			label(detail, "AssignHint", "Quick access: choose a slot (tap again to clear).", 12, muted)
			local row = Instance.new("Frame")
			row.Name = "AssignSlots"
			row.Size = UDim2.new(1, -8, 0, 32)
			row.BackgroundTransparency = 1
			row.ZIndex = 11
			row.Parent = detail
			local layout = Instance.new("UIGridLayout")
			layout.CellSize = UDim2.new(1 / 6, -4, 1, 0)
			layout.CellPadding = UDim2.fromOffset(4, 0)
			layout.FillDirectionMaxCells = 6
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = row
			for index = 1, 6 do
				local b = button(row, "Assign" .. index, tostring(index), function()
					if snapshot and InventoryView.assign(slots, index, id, snapshot.Inventory, Profile.Items, snapshot.Role) then
						refreshBar()
						renderDetail()
					end
				end)
				b.LayoutOrder = index
				if slots[index] == id then b.BackgroundColor3 = accent; b.TextColor3 = ink end
			end
		elseif item.Role then
			label(detail, "RoleRestriction", "Requires " .. item.Role .. " to equip.", 12, muted)
		end
		if not item.Bound then
			local drop = button(detail, "DropItem", if pendingDrop == id then "Confirm drop one" else "Drop one", function()
				if pendingDrop == id then
					pendingDrop = nil
					if owned(id) > 0 and not snapshot.Mounted then request("Drop", id) end
				else
					pendingDrop = id
				end
				renderDetail()
			end)
			drop.BackgroundColor3 = Color3.fromRGB(80, 48, 43)
			if pendingDrop == id then
				button(detail, "CancelDrop", "Cancel drop", function() pendingDrop = nil; renderDetail() end)
			end
		end
		detail.CanvasPosition = oldPosition
	end
	render = function()
		if not panel.Visible then return end
		sort.Text = "Sort: " .. sortMode
		for name, b in filterButtons do
			b.BackgroundColor3 = if name == filter then accent else surface
			b.TextColor3 = if name == filter then ink else paper
		end
		clearChildren(grid, gridLayout)
		if not snapshot then
			header.Text = "BACKPACK | Loading..."
			renderDetail()
			return
		end
		header.Text = string.format("BACKPACK  %d/%d", snapshot.Count, Catalog.Capacity)
		local ids = InventoryView.list(snapshot.Inventory, Profile.Items, filter, search.Text, sortMode)
		if not selected or not table.find(ids, selected) then selected = nil; pendingDrop = nil end
		if #ids == 0 then
			local empty = label(grid, "Empty", "No matching items", 13, muted)
			empty.AutomaticSize = Enum.AutomaticSize.None
		end
		for index, id in ids do
			local item = Profile.Items[id]
			local equipped = item.Slot and snapshot.Equipment[item.Slot] == id
			local b = button(grid, "Item_" .. id, (symbols[InventoryView.category(item)] or "ITEM") .. "  x" .. owned(id) .. "\n" .. item.Name .. (if equipped then "\nEquipped" else ""), function()
				selected = id
				pendingDrop = nil
				detail.CanvasPosition = Vector2.zero
				render()
			end)
			b.LayoutOrder = index
			b.TextSize = 12
			b.BackgroundColor3 = if selected == id then Color3.fromRGB(68, 61, 44) else surface
			b.TextColor3 = rarity[item.Quality] or paper
			local stroke = border(b, if selected == id then accent else rarity[item.Quality] or muted)
			stroke.Thickness = if selected == id then 2 else 1
		end
		renderDetail()
	end
	search:GetPropertyChangedSignal("Text"):Connect(function()
		pendingDrop = nil
		grid.CanvasPosition = Vector2.zero
		render()
	end)
	togglePanel = function()
		if panel.Visible then closePanel(); return end
		beforeOpen()
		if blocked() then return end
		panel.Visible = true
		pendingDrop = nil
		reflow()
		render()
		refreshBar()
	end
	local toggle = button(gui, "BackpackToggle", "Bag [B]", togglePanel)
	toggle.Position = UDim2.new(1, -92, 0, 80)
	toggle.Size = UDim2.fromOffset(80, 30)
	toggle.ZIndex = 2
	return {
		isOpen = function() return panel.Visible end,
		close = closePanel,
		toggle = togglePanel,
		quick = quick,
		refreshVisibility = refreshBar,
		update = function(s)
			local prior = snapshot
			snapshot = s
			if panel.Visible and (not prior or prior.Role ~= s.Role or prior.Count ~= s.Count or not InventoryView.sameMap(prior.Inventory, s.Inventory) or not InventoryView.sameMap(prior.Equipment, s.Equipment)) then
				pendingDrop = nil
				render()
			end
			refreshBar()
		end,
	}
end
return Backpack
''',
}

# Patches deliberately use stable anchors shared by the alchemy and Storm revisions.
# Each anchor must occur exactly once before anything is written.
def replace_once(text, old, new, path):
    n = text.count(old)
    if n != 1:
        raise RuntimeError(f'{path}: expected one matching anchor, got {n}. No changes written.')
    return text.replace(old, new, 1)


def patch_main(text, path):
    def r(old, new):
        nonlocal text
        text = replace_once(text, old, new, path)
    r('local ContextActionService = game:GetService("ContextActionService")', 'local ContextActionService = game:GetService("ContextActionService")\nlocal UserInputService = game:GetService("UserInputService")')
    r('local journal = require(modules:WaitForChild("Journal")).new(gui, function(action, arg)\n\tnet.Request:FireServer(action, arg)\nend, Profile)', '''local backpack
local function request(action, arg)
	net.Request:FireServer(action, arg)
end
local journal = require(modules:WaitForChild("Journal")).new(gui, request, Profile, function()
	if backpack then backpack.close() end
end)''')
    r('local awakened = false', '''backpack = require(modules:WaitForChild("Backpack")).new(gui, request, Profile, Catalog, function()
	journal.close()
end, function()
	return selection.Visible or journal.isOpen()
end)
journal.onVisibilityChanged(backpack.refreshVisibility)
selection:GetPropertyChangedSignal("Visible"):Connect(function()
	if selection.Visible then backpack.close(); journal.close() end
	backpack.refreshVisibility()
end)
local keys = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6 }
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() or selection.Visible then return end
	if input.KeyCode == Enum.KeyCode.B then backpack.toggle()
	elseif input.KeyCode == Enum.KeyCode.J then journal.toggle("Journal")
	elseif input.KeyCode == Enum.KeyCode.C then journal.toggle("Character")
	elseif input.KeyCode == Enum.KeyCode.K then journal.toggle("Professions")
	elseif keys[input.KeyCode] then backpack.quick(keys[input.KeyCode]) end
end)
local awakened = false''')
    r('or selection.Visible or journal.isOpen() or not awakened then', 'or selection.Visible or journal.isOpen() or backpack.isOpen() or not awakened then')
    r('\tjournal.update(s)\n', '\tjournal.update(s)\n\tbackpack.update(s)\n')
    # HUD already shows pack quantities. Make the route discoverable without losing original information.
    r('"Pack %d/60 | Nature %d | Earth %d | Void %d"', '"Bag [B] %d/60 | Nature %d | Earth %d | Void %d"')
    return text


def patch_journal(text, path):
    def r(old, new):
        nonlocal text
        text = replace_once(text, old, new, path)
    r('function Journal.new(gui, request, Profile)', 'function Journal.new(gui, request, Profile, beforeOpen)')
    r('button(panel, "Close journal", function()', 'button(panel, "Close", function()')
    r('\t\t\ttable.insert(cost, n .. " " .. Profile.Items[item].Name)', '\t\t\tlocal have = snapshot.Inventory[item] or 0\n\t\t\ttable.insert(cost, Profile.Items[item].Name .. " " .. have .. "/" .. n .. (if have >= n then " (ready)" else " (missing)"))')
    r('\tlocal function open(nextTab)\n\t\ttab = nextTab', '\tlocal function open(nextTab)\n\t\tif beforeOpen then beforeOpen() end\n\t\ttab = if nextTab == "Pack" then "Journal" else nextTab')
    r('choose("Back to pack", function()\n\t\t\t\topen("Pack")', 'choose("Back to journal", function()\n\t\t\t\topen("Journal")')
    # Preserve the existing complete quest/station UI, but separate the stats branch from lore.
    r('\t\telse\n\t\t\tlabel("Travel journal")', '\t\telseif tab ~= "Character" then\n\t\t\tlabel("Travel journal")')
    r('\t\t\tlocal a = snapshot.Stats\n', '''			choose("Forge recipes", function()
				open("Craft")
			end)
			label("Open Bag [B] for equipment, items and consumables.")
		else
			label("Character | " .. (if snapshot.Race == "" then "Unawakened" else snapshot.Race) .. " / " .. (if snapshot.Role == "" then "Wayfarer" else snapshot.Role))
			label("Role XP " .. snapshot.RoleXP)
			for _, slot in { "Weapon", "Armor", "Tool" } do
				local item = Profile.Items[snapshot.Equipment[slot] or ""]
				if item then label(slot .. ": " .. item.Name) end
			end
			local a = snapshot.Stats
''')
    start = '\t\t\tchoose("Forge recipes", function()\n\t\t\t\topen("Craft")\n\t\t\tend)\n\t\t\tlabel("Pack  " .. snapshot.Count .. " / 60")'
    end = '\n\t\tend\n\tend\n\tlocal toggle = button(gui, "Journal", function()'
    if text.count(start) != 1 or text.count(end) != 1:
        raise RuntimeError(f'{path}: pack block changed; no changes written.')
    a = text.index(start)
    b = text.index(end, a)
    text = text[:a] + '\t\t\tlabel("Manage equipped gear in Bag [B].")' + text[b:]
    r('''	local toggle = button(gui, "Journal", function()
		if panel.Visible then
			panel.Visible = false
		else
			open("Pack")
		end
	end)
	toggle.Size = UDim2.fromOffset(80, 30)
	toggle.Position = UDim2.new(1, -92, 0, 46)
	return {
		isOpen = function()''', '''	local function toggleTab(nextTab)
		if panel.Visible and tab == nextTab then
			panel.Visible = false
		else
			open(nextTab)
		end
	end
	local function nav(name, key, nextTab, y)
		local b = button(gui, name .. " [" .. key .. "]", function() toggleTab(nextTab) end)
		b.Size = UDim2.fromOffset(80, 30)
		b.Position = UDim2.new(1, -92, 0, y)
		b.TextSize = 14
	end
	nav("Journal", "J", "Journal", 46)
	nav("Character", "C", "Character", 114)
	nav("Mastery", "K", "Professions", 148)
	return {
		close = function() panel.Visible = false end,
		toggle = toggleTab,
		onVisibilityChanged = function(callback) panel:GetPropertyChangedSignal("Visible"):Connect(callback) end,
		isOpen = function()''')
    r('or (tab == "Pack" and s.Message == "Equipment updated.")', '''or previous.RoleXP ~= s.RoleXP
					or previous.NoctharQuest ~= s.NoctharQuest
					or previous.MarshQuest ~= s.MarshQuest
					or previous.AbyssKnown ~= s.AbyssKnown
					or previous.Equipment.Weapon ~= s.Equipment.Weapon
					or previous.Equipment.Armor ~= s.Equipment.Armor
					or previous.Equipment.Tool ~= s.Equipment.Tool''')
    return text


def patch_tests(text, path):
    anchor = 'print(string.format("%d core checks passed", count))'
    tests = '''local InventoryView = require("../src/shared/InventoryView")
local bag = Profile.new()
assert(Profile.add(bag, "Iron", 3))
assert(Profile.add(bag, "Ration", 2))
assert(Profile.add(bag, "Nature_Common", 1))
assert(Profile.add(bag, "GrimhornFocus", 1))
check(InventoryView.category(Profile.Items.Iron) == "Materials" and InventoryView.category(Profile.Items.Nature_Common) == "Energy" and InventoryView.category(Profile.Items.Ration) == "Food", "backpack category mapping")
local results = InventoryView.list(bag.Inventory, Profile.Items, "Materials", "iron", "Name")
check(#results == 1 and results[1] == "Iron", "backpack combines category and plain text search")
results = InventoryView.list(bag.Inventory, Profile.Items, "All", "%", "Name")
check(#results == 0, "search treats pattern characters literally")
results = InventoryView.list(bag.Inventory, Profile.Items, "All", "", "Quantity")
check(results[1] == "Iron" and results[2] == "Ration", "backpack sorts by descending quantity")
results = InventoryView.list(bag.Inventory, Profile.Items, "All", "", "Rarity")
check(results[1] == "GrimhornFocus", "backpack sorts higher rarity first")
local quickSlots: { [number]: string } = {}
check(InventoryView.assign(quickSlots, 1, "Ration", bag.Inventory, Profile.Items, "Mage") and quickSlots[1] == "Ration", "hotbar assigns an owned consumable")
check(InventoryView.assign(quickSlots, 2, "Ration", bag.Inventory, Profile.Items, "Mage") and quickSlots[1] == nil and quickSlots[2] == "Ration", "hotbar moves an item without duplicate slots")
check(not InventoryView.assign(quickSlots, 7, "Ration", bag.Inventory, Profile.Items, "Mage") and not InventoryView.assign(quickSlots, 3, "Iron", bag.Inventory, Profile.Items, "Mage"), "hotbar refuses invalid slots and materials")
check(InventoryView.action("GrimhornFocus", bag.Inventory, Profile.Items, "Warrior") == nil and InventoryView.action("GrimhornFocus", bag.Inventory, Profile.Items, "Mage") == "Equip", "hotbar respects equipment role restrictions")
assert(Profile.remove(bag, "Ration", 2))
check(InventoryView.action("Ration", bag.Inventory, Profile.Items, "Mage") == nil, "empty hotbar assignment cannot request item use")
check(InventoryView.sameMap({ Iron = 3 }, { Iron = 3 }) and not InventoryView.sameMap({ Iron = 3 }, { Ration = 3 }), "backpack detects same-count inventory changes")
check(InventoryView.assign(quickSlots, 4, "GrimhornFocus", bag.Inventory, Profile.Items, "Mage") and InventoryView.assign(quickSlots, 4, "GrimhornFocus", bag.Inventory, Profile.Items, "Mage") and quickSlots[4] == nil, "assigning the same hotbar slot again clears it")
'''
    return replace_once(text, anchor, tests + anchor, path)


def patch_docs(text, path):
    heading = '## Backpack, character and quick access'
    if heading in text:
        raise RuntimeError(f'{path}: Backpack documentation already present.')
    return text.rstrip() + '\n\n' + heading + '''

Open **Bag (B)** for item stacks, capacity, rarity, categories, search, sorting and item details. Use food and potions or equip compatible gear directly from the bag. Dropping an unbound item requires a second explicit confirmation. **Character (C)** shows attributes, equipped items and role abilities. **Journal (J)** retains travel, lore, quests, discoveries and station interactions; **Mastery (K)** opens profession progress. Crafting costs show owned/required quantities. Station proximity and all inventory transactions are still validated by the server.

Select a consumable or compatible equippable item and choose one of six slots in the item details. Tap the slot or press 1–6 when the menus are closed. Assigning the same item to another slot moves it; choosing its current slot clears it. Depleted items remain assigned with a zero count until replaced or reacquired. Quick access is disabled while mounted and while menus are open. Assignments are local to this play session; no profile schema change, persistent hotbar, drag-and-drop or custom item artwork is included in this first UI pass. Item tiles use category markers and rarity colors.

Acceptance: open each menu by button and keyboard, search and sort, consume food and check the server's quantity update, equip and unequip, test incompatible role gear, assign/move/clear six slots, exhaust a stack, verify station menus close the bag, verify drop confirmation and cancellation, confirm existing crafting and quest routes, and test phone portrait and landscape controls. Run the automated checks and inspect Studio Output before committing. The new shared tests exercise categories, sorting, filtering, ownership-aware quick actions and slot assignment; they do not replace Studio UI testing.
'''

PATCHES = {
    'src/client/Main.client.luau': patch_main,
    'src/client/modules/Journal.luau': patch_journal,
    'tests/core.spec.luau': patch_tests,
    'docs/WILDLANDS.md': patch_docs,
}


def main():
    if not (ROOT / 'default.project.json').is_file() or not (ROOT / '.git').exists():
        raise RuntimeError('Run this from the RiftHarvest Git project folder (C:\\RiftHarvest).')
    # Only check paths this script edits, so an unrelated downloaded updater is harmless.
    targets = list(PATCHES) + list(NEW)
    status = subprocess.check_output(['git', 'status', '--porcelain', '--', *targets], cwd=ROOT, text=True).strip()
    if status:
        raise RuntimeError('Affected project files have uncommitted changes. Commit/review them first, then rerun.\n' + status)
    originals = {}
    updates = {}
    for name, fn in PATCHES.items():
        p = ROOT / name
        originals[name] = p.read_bytes()
        updates[name] = fn(originals[name].decode('utf-8').replace('\r\n', '\n'), name)
    for name, value in NEW.items():
        if (ROOT / name).exists():
            raise RuntimeError(f'{name} already exists; refusing to overwrite.')
        updates[name] = value
    # Apply only after all anchors and conflicts have been validated. Roll back on formatter failure.
    try:
        for name, value in updates.items():
            (ROOT / name).write_bytes(value.encode('utf-8'))
        formatter = ROOT / '.tools' / 'stylua.exe'
        if formatter.is_file():
            subprocess.run([str(formatter), *[n for n in updates if n.endswith('.luau')]], cwd=ROOT, check=True)
            print('StyLua formatting completed.')
        else:
            print('StyLua not found: format the affected files before verification.')
    except Exception:
        for name, contents in originals.items():
            (ROOT / name).write_bytes(contents)
        for name in NEW:
            (ROOT / name).unlink(missing_ok=True)
        raise
    for name in updates:
        print('Updated:', name)
    print('\nApplied locally. Run: python scripts/check.py')
    print('Review git diff and playtest before committing. No commit or push performed.')


if __name__ == '__main__':
    try:
        main()
    except (OSError, RuntimeError, subprocess.CalledProcessError) as exc:
        print('Update stopped:', exc, file=sys.stderr)
        sys.exit(1)
