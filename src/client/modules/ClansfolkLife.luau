-- Cosmetic local conversation and nearby work gestures. No server requests or player rewards.
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Life = {}

local stories = {
	Mentor = {
		greeting = "Welcome to Grimhorn, traveler. A steady hand and a clear purpose will carry you farther than pride.",
		work = "I teach the combat paths. Use the mentor's original E interaction to choose your role when you are ready.",
		advice = "Follow the valley trail to the guarded stones. Keep enough stamina to dodge or guard, and return before your supplies run out.",
	},
	Smith = {
		greeting = "Mind the hot iron. Every blade begins with ore, patience and a good fire.",
		work = "Mine iron ore, smelt it into ingots, then use the forge to craft equipment. Some recipes require Blacksmith mastery.",
		advice = "Equip your gathering kit or a mining pick in your Bag before entering the mine. A shield needs a compatible one-handed weapon.",
	},
	Cook = {
		greeting = "Come in out of the cold. A full belly is worth more than a fine cloak on a long trail.",
		work = "Bring ingredients to the hearth and use its cooking interaction. More recipes unlock as your cooking mastery grows.",
		advice = "Fish at the river, gather oats at the terraces, and keep provisions in your Bag before venturing beyond the settlement.",
	},
	Refiner = {
		greeting = "The valley remembers the Fracture. These stones still hum with its energy.",
		work = "Use the refinery to combine compatible mana materials and prepare the fusions you have unlocked.",
		advice = "Guarded mana stones are not ordinary ore. Clear the danger first, and carry a compatible gathering tool.",
	},
	Seed = {
		greeting = "Even the toughest warrior depends on a good harvest. Take care of our oats and they will take care of you.",
		work = "Use the seed rack interaction to collect an oat seed when you do not already have one or a planted crop. Tend your personal plot at the terraces.",
		advice = "Water your planted crop and return when it is ready. Rain can help, and Growth Essence can enrich a crop.",
	},
	Keeper = {
		greeting = "A trail ram is a companion, not just a saddle with legs. Treat yours well.",
		work = "Use the stable interaction to fit a trail saddle, register a ram and ride when available.",
		advice = "Riding consumes mount stamina. Rest or feed oats to restore it, and dismount before leaving the valley.",
	},
	Herder = {
		greeting = "Easy now. The crag goats know these hills better than either of us.",
		work = "Bring highland oats and use the goat-care interaction to earn a goat's trust. The companion menu explains the available actions.",
		advice = "Do not chase a skittish goat. Give it room and bring food from the oat terraces.",
	},
}

-- One shoulder angle per style/side. All parts on that limb (including held tools) share its pivot.
local function gesture(style: string, side: number, t: number, state: string): CFrame
	if state == "Walking" then
		local stride = math.sin(t * 7.2) * side
		if style == "Leg" then
			return CFrame.Angles(stride * 0.29, 0, 0)
		end
		return CFrame.Angles(-stride * 0.25, 0, side * 0.025)
	end
	if style == "Leg" then
		return CFrame.identity
	end
	if state ~= "Working" then
		return CFrame.Angles(math.sin(t * 1.4 + side) * 0.035, 0, 0)
	end
	local wave = math.sin(t * 1.6 + side * 0.4)
	if style == "Smith" and side == 1 then
		local stroke = (1 + math.sin(t * 3.2)) * 0.5
		return CFrame.Angles(0.22 + stroke * stroke * 1.25, 0.08, -0.08)
	elseif style == "Cook" and side == 1 then
		return CFrame.Angles(0.55 + math.sin(t * 2.8) * 0.15, math.cos(t * 2.8) * 0.25, -0.12)
	elseif style == "Refiner" then
		return CFrame.Angles(0.62 + math.sin(t * 1.9 + side) * 0.14, side * 0.12, side * 0.12)
	elseif style == "Seed" and side == 1 then
		return CFrame.Angles(0.18 + wave * 0.12, 0, -0.12)
	elseif style == "Herder" or style == "Keeper" then
		return CFrame.Angles(if side == 1 then 0.035 * wave else 0.16 + 0.13 * wave, 0, 0)
	end
	return CFrame.Angles(wave * 0.07, 0, side * 0.025)
end

function Life.start(player: Player)
	local gui = Instance.new("ScreenGui")
	gui.Name = "ClansfolkConversation"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 15
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.50)
	panel.Size = UDim2.new(0.94, 0, 0, 242)
	panel.BackgroundColor3 = Color3.fromRGB(28, 32, 29)
	panel.BorderSizePixel = 0
	panel.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(580, 242)
	limit.Parent = panel
	local border = Instance.new("UIStroke")
	border.Color, border.Thickness = Color3.fromRGB(155, 130, 88), 1.5
	border.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = panel

	local function label(y: number, h: number, size: number, tint: Color3): TextLabel
		local item = Instance.new("TextLabel")
		item.Position, item.Size = UDim2.fromOffset(16, y), UDim2.new(1, -32, 0, h)
		item.BackgroundTransparency = 1
		item.Font, item.TextSize, item.TextColor3 = Enum.Font.Garamond, size, tint
		item.TextWrapped, item.TextXAlignment = true, Enum.TextXAlignment.Left
		item.Parent = panel
		return item
	end
	local title = label(10, 30, 24, Color3.fromRGB(235, 213, 161))
	local role = label(42, 22, 17, Color3.fromRGB(190, 184, 163))
	local words = label(71, 111, 19, Color3.fromRGB(237, 229, 208))
	words.TextYAlignment = Enum.TextYAlignment.Top
	local function button(text: string, x: number, width: number): TextButton
		local item = Instance.new("TextButton")
		item.Position = UDim2.new(x, 5, 1, -49)
		item.Size = UDim2.new(width, -10, 0, 37)
		item.Text, item.TextWrapped = text, true
		item.Font, item.TextSize = Enum.Font.Garamond, 17
		item.TextColor3, item.BackgroundColor3 = Color3.fromRGB(238, 227, 202), Color3.fromRGB(67, 71, 58)
		item.BorderSizePixel = 0
		item.Parent = panel
		return item
	end
	local work = button("Your work", 0, 0.36)
	local advice = button("Local advice", 0.36, 0.39)
	local leave = button("Leave", 0.75, 0.25)
	local active: ProximityPrompt? = nil
	local story = stories.Mentor
	local function close()
		gui.Enabled = false
		active = nil
	end
	leave.Activated:Connect(close)
	work.Activated:Connect(function()
		words.Text = story.work
	end)
	advice.Activated:Connect(function()
		words.Text = story.advice
	end)
	player.CharacterAdded:Connect(close)
	ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
		if who ~= player then
			return
		end
		if prompt.Name ~= "ClansfolkTalk" then
			close()
			return
		end
		local speaker, occupation, style =
			prompt:GetAttribute("ClanSpeaker"),
			prompt:GetAttribute("ClanRole"),
			prompt:GetAttribute("ClanStyle")
		if type(speaker) ~= "string" or type(occupation) ~= "string" or type(style) ~= "string" then
			return
		end
		local found = stories[style]
		if not found then
			return
		end
		story, active = found, prompt
		local model = prompt.Parent and prompt.Parent.Parent
		local motion = model and model:FindFirstChild("ClanMotionRoot")
		local state = motion and motion:GetAttribute("ClanState")
		title.Text, role.Text, words.Text =
			speaker, occupation .. (if type(state) == "string" then "  |  " .. state else ""), story.greeting
		gui.Enabled = true
	end)

	-- Streaming-safe: the replicated tags are queried at a bounded rate, not every render frame.
	-- Original poses are restored when leaving range; no CFrame updates are sent to the server.
	local moving: { [BasePart]: boolean } = {}
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 0.05 then
			return
		end
		elapsed = 0
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local position = if root and root:IsA("BasePart") then root.Position else nil
		if active then
			local parent = active.Parent
			if
				not position
				or not parent
				or not parent:IsA("BasePart")
				or (parent.Position - position).Magnitude > 12
			then
				close()
			end
		end

		local clock = os.clock()
		local seen: { [BasePart]: boolean } = {}
		for _, item in CollectionService:GetTagged("RiftClanGesture") do
			if not item:IsA("BasePart") or not item:IsDescendantOf(workspace) then
				continue
			end
			local model = item.Parent
			local motion = model and model:FindFirstChild("ClanMotionRoot")
			if not motion or not motion:IsA("BasePart") then
				continue
			end
			local home = motion:GetAttribute("ClanHome")
			local rest, pivot = item:GetAttribute("ClanGestureRest"), item:GetAttribute("ClanGesturePivot")
			local side, style = item:GetAttribute("ClanGestureSide"), item:GetAttribute("ClanGestureStyle")
			local state = motion:GetAttribute("ClanState")
			if
				typeof(home) ~= "CFrame"
				or typeof(rest) ~= "CFrame"
				or typeof(pivot) ~= "CFrame"
				or type(side) ~= "number"
				or type(style) ~= "string"
				or type(state) ~= "string"
			then
				continue
			end
			seen[item] = true
			local currentRest = motion.CFrame * home:ToObjectSpace(rest)
			local currentPivot = motion.CFrame * home:ToObjectSpace(pivot)
			if position and (position - motion.Position).Magnitude < 65 then
				item.CFrame = currentPivot
					* gesture(style, side, clock + home.Position.X * 0.07, state)
					* currentPivot:ToObjectSpace(currentRest)
				moving[item] = true
			elseif moving[item] then
				item.CFrame = currentRest
				moving[item] = nil
			end
		end
		for item in moving do
			if not seen[item] then
				moving[item] = nil
			end
		end
	end)
end
return Life
