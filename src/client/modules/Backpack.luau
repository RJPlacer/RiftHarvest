local InventoryView = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").InventoryView)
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
			if child ~= layout then
				child:Destroy()
			end
		end
	end
	local function owned(id)
		return if snapshot and id then snapshot.Inventory[id] or 0 else 0
	end
	local function quick(index)
		if not snapshot or not snapshot.Arrived or snapshot.Mounted or panel.Visible or blocked() then
			return
		end
		local id = slots[index]
		if id then
			local action = InventoryView.action(id, snapshot.Inventory, Profile.Items, snapshot.Role)
			if action then
				request(action, id)
			end
		end
	end
	for index = 1, 6 do
		local b = button(hotbar, "Slot" .. index, tostring(index) .. "\n-", function()
			quick(index)
		end)
		b.ZIndex = 4
		b.LayoutOrder = index
		b.TextSize = if UserInputService.TouchEnabled then 10 else 12
		border(b, muted)
		slotButtons[index] = b
	end
	refreshBar = function()
		hotbar.Visible = snapshot ~= nil
			and snapshot.Arrived
			and not snapshot.Mounted
			and not panel.Visible
			and not blocked()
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
			label(
				detail,
				"Hint",
				"Select an item to inspect, use, equip or assign it to the hotbar.",
				13,
				muted
			)
			return
		end
		local id = selected
		local title =
			label(detail, "ItemName", item.Name .. "  x" .. owned(id), 16, rarity[item.Quality] or paper)
		title.Font = Enum.Font.GothamMedium
		label(
			detail,
			"ItemMeta",
			item.Quality .. "  |  " .. item.Kind .. (if item.Role then "  |  " .. item.Role else ""),
			12,
			muted
		)
		label(detail, "Description", item.Description, 13)
		if item.Element then
			label(
				detail,
				"ElementalProperties",
				string.format(
					"%s | Purity %s | Energy %s | Corruption %s",
					item.Element,
					tostring(item.Purity or "-"),
					tostring(item.Energy or "-"),
					tostring(item.Corruption or "-")
				),
				12,
				muted
			)
		end
		local action = InventoryView.action(id, snapshot.Inventory, Profile.Items, snapshot.Role)
		if action then
			local equipped = item.Slot and snapshot.Equipment[item.Slot] == id
			button(
				detail,
				"PrimaryAction",
				if action == "Use" then "Use " .. item.Name elseif equipped then "Unequip" else "Equip",
				function()
					if
						snapshot
						and InventoryView.action(id, snapshot.Inventory, Profile.Items, snapshot.Role) == action
						and not snapshot.Mounted
					then
						request(action, id)
					end
				end
			)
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
					if
						snapshot
						and InventoryView.assign(
							slots,
							index,
							id,
							snapshot.Inventory,
							Profile.Items,
							snapshot.Role
						)
					then
						refreshBar()
						renderDetail()
					end
				end)
				b.LayoutOrder = index
				if slots[index] == id then
					b.BackgroundColor3 = accent
					b.TextColor3 = ink
				end
			end
		elseif item.Role then
			label(detail, "RoleRestriction", "Requires " .. item.Role .. " to equip.", 12, muted)
		end
		if not item.Bound then
			local drop = button(
				detail,
				"DropItem",
				if pendingDrop == id then "Confirm drop one" else "Drop one",
				function()
					if pendingDrop == id then
						pendingDrop = nil
						if owned(id) > 0 and not snapshot.Mounted then
							request("Drop", id)
						end
					else
						pendingDrop = id
					end
					renderDetail()
				end
			)
			drop.BackgroundColor3 = Color3.fromRGB(80, 48, 43)
			if pendingDrop == id then
				button(detail, "CancelDrop", "Cancel drop", function()
					pendingDrop = nil
					renderDetail()
				end)
			end
		end
		detail.CanvasPosition = oldPosition
	end
	render = function()
		if not panel.Visible then
			return
		end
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
		if not selected or not table.find(ids, selected) then
			selected = nil
			pendingDrop = nil
		end
		if #ids == 0 then
			local empty = label(grid, "Empty", "No matching items", 13, muted)
			empty.AutomaticSize = Enum.AutomaticSize.None
		end
		for index, id in ids do
			local item = Profile.Items[id]
			local equipped = item.Slot and snapshot.Equipment[item.Slot] == id
			local b = button(
				grid,
				"Item_" .. id,
				(symbols[InventoryView.category(item)] or "ITEM")
					.. "  x"
					.. owned(id)
					.. "\n"
					.. item.Name
					.. (if equipped then "\nEquipped" else ""),
				function()
					selected = id
					pendingDrop = nil
					detail.CanvasPosition = Vector2.zero
					render()
				end
			)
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
		if panel.Visible then
			closePanel()
			return
		end
		beforeOpen()
		if blocked() then
			return
		end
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
		isOpen = function()
			return panel.Visible
		end,
		close = closePanel,
		toggle = togglePanel,
		quick = quick,
		refreshVisibility = refreshBar,
		update = function(s)
			local prior = snapshot
			snapshot = s
			if
				panel.Visible
				and (
					not prior
					or prior.Role ~= s.Role
					or prior.Count ~= s.Count
					or not InventoryView.sameMap(prior.Inventory, s.Inventory)
					or not InventoryView.sameMap(prior.Equipment, s.Equipment)
				)
			then
				pendingDrop = nil
				render()
			end
			refreshBar()
		end,
	}
end
return Backpack
