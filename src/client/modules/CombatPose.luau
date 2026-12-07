local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local CombatPose = {}

local function angles(x, y, z)
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local tracks = {
	Strike = {
		{ 0, {} },
		{
			0.13,
			{
				right = angles(116, 28, 40),
				rightElbow = angles(32, 0, 0),
				left = angles(31, 0, -21),
				core = angles(-6, -27, -7),
				grip = angles(0, 0, 16),
			},
		},
		{
			0.21,
			{
				right = angles(91, -43, -29),
				rightElbow = angles(10, 0, 0),
				left = angles(48, -10, -22),
				core = angles(12, 32, 5),
				grip = angles(-25, 0, -18),
			},
		},
		{
			0.35,
			{
				right = angles(73, -46, -39),
				rightElbow = angles(18, 0, 0),
				left = angles(31, -8, -16),
				core = angles(7, 22, 5),
				grip = angles(-11, 0, -9),
			},
		},
		{ 0.58, {} },
	},
	Arrow = {
		{ 0, {} },
		{
			0.17,
			{
				left = angles(86, -11, -6),
				right = angles(86, -26, 15),
				rightElbow = angles(42, 0, 0),
				core = angles(0, 18, 0),
				grip = angles(-83, 0, 12),
			},
		},
		{
			0.30,
			{
				left = angles(91, -14, -5),
				right = angles(74, 17, 36),
				rightElbow = angles(93, 0, 0),
				core = angles(0, 29, 0),
				grip = angles(-88, 0, 13),
			},
		},
		{
			0.38,
			{
				left = angles(93, -14, -5),
				right = angles(59, 25, 46),
				rightElbow = angles(74, 0, 0),
				core = angles(0, 26, 0),
				grip = angles(-86, 0, 12),
			},
		},
		{ 0.69, {} },
	},
	Spell = {
		{ 0, {} },
		{
			0.22,
			{
				right = angles(65, 12, 19),
				rightElbow = angles(45, 0, 0),
				left = angles(69, 0, -29),
				leftElbow = angles(28, 0, 0),
				core = angles(-8, -16, 0),
				grip = angles(-64, 0, 1),
			},
		},
		{
			0.28,
			{
				right = angles(105, -13, 9),
				rightElbow = angles(9, 0, 0),
				left = angles(78, 9, -21),
				core = angles(16, 11, 0),
				grip = angles(-67, 0, -8),
			},
		},
		{
			0.44,
			{
				right = angles(82, -7, 13),
				left = angles(59, 0, -17),
				core = angles(10, 6, 0),
				grip = angles(-56, 0, -6),
			},
		},
		{ 0.73, {} },
	},
	Radiance = {
		{ 0, {} },
		{
			0.22,
			{
				right = angles(77, 8, 27),
				rightElbow = angles(38, 0, 0),
				left = angles(30, 7, -35),
				grip = angles(-53, 0, -16),
			},
		},
		{
			0.32,
			{
				right = angles(111, -14, 16),
				rightElbow = angles(11, 0, 0),
				left = angles(47, -14, -48),
				core = angles(8, 9, 0),
				grip = angles(-79, 0, -14),
			},
		},
		{ 0.50, { right = angles(84, -1, 17), left = angles(31, 0, -39), grip = angles(-57, 0, -14) } },
		{ 0.76, {} },
	},
	Grace = {
		{ 0, {} },
		{
			0.18,
			{
				right = angles(73, 14, 31),
				rightElbow = angles(47, 0, 0),
				left = angles(77, 13, -23),
				leftElbow = angles(36, 0, 0),
				core = angles(5, 0, 0),
				grip = angles(-38, 0, -7),
			},
		},
		{
			0.38,
			{
				right = angles(136, 5, 33),
				left = angles(122, 0, -45),
				leftElbow = angles(8, 0, 0),
				core = angles(-9, 0, 0),
				grip = angles(-62, 0, -16),
			},
		},
		{ 0.57, { right = angles(97, 5, 24), left = angles(68, 0, -29), grip = angles(-39, 0, -16) } },
		{ 0.87, {} },
	},
	Dagger = {
		{ 0, {} },
		{
			0.10,
			{
				right = angles(34, 16, -33),
				rightElbow = angles(54, 0, 0),
				left = angles(25, 0, -31),
				core = angles(3, 21, 0),
				grip = angles(-36, 0, 12),
			},
		},
		{
			0.18,
			{
				right = angles(108, -26, 4),
				rightElbow = angles(8, 0, 0),
				left = angles(47, 9, -23),
				core = angles(17, -26, 0),
				grip = angles(-70, 4, -17),
			},
		},
		{
			0.34,
			{
				right = angles(68, -11, 10),
				left = angles(26, 4, -29),
				core = angles(6, -16, 0),
				grip = angles(-43, 0, -11),
			},
		},
		{ 0.52, {} },
	},
	Guard = {
		{ 0, {} },
		{
			0.10,
			{
				right = angles(76, -22, -11),
				rightElbow = angles(42, 0, 0),
				left = angles(72, 18, 9),
				leftElbow = angles(43, 0, 0),
				core = angles(12, -8, 0),
				grip = angles(-42, 0, -26),
			},
		},
		{
			0.61,
			{
				right = angles(76, -22, -11),
				rightElbow = angles(42, 0, 0),
				left = angles(72, 18, 9),
				leftElbow = angles(43, 0, 0),
				core = angles(12, -8, 0),
				grip = angles(-42, 0, -26),
			},
		},
		{ 0.76, {} },
	},
	Dodge = {
		{ 0, {} },
		{ 0.09, { core = angles(23, 0, 0), right = angles(25, -4, 7), left = angles(23, 4, -7) } },
		{ 0.32, {} },
	},
}

local boneNames: { [string]: { string } } = {
	right = { "RightShoulder", "Right Shoulder" },
	left = { "LeftShoulder", "Left Shoulder" },
	rightElbow = { "RightElbow" },
	leftElbow = { "LeftElbow" },
	core = { "Waist", "RootJoint" },
	grip = { "RiftGrip" },
}
local mountedBones: { [string]: { string } } = {
	right = boneNames.right,
	left = boneNames.left,
	rightElbow = boneNames.rightElbow,
	leftElbow = boneNames.leftElbow,
	core = boneNames.core,
	rightHip = { "RightHip", "Right Hip" },
	leftHip = { "LeftHip", "Left Hip" },
	rightKnee = { "RightKnee" },
	leftKnee = { "LeftKnee" },
}
local sitting = {
	right = angles(48, -15, 7),
	left = angles(48, 15, -7),
	rightElbow = angles(49, 0, 0),
	leftElbow = angles(49, 0, 0),
	rightHip = angles(36, 0, 21),
	leftHip = angles(36, 0, -21),
	rightKnee = angles(-62, 0, 0),
	leftKnee = angles(-62, 0, 0),
}
local active = {}

local function stop(character)
	local pose = active[character]
	if not pose then
		return
	end
	for _, state in pose.joints do
		local joint = state.joint
		if joint.Parent and joint.Transform == state.last then
			joint.Transform = state.base
		end
	end
	active[character] = nil
end

function CombatPose.play(character, kind)
	local mounted = kind == "Mounted"
	local frames = if mounted then { { 0, sitting }, { 1, sitting } } else tracks[kind]
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not frames or not humanoid or humanoid.Health <= 0 then
		return
	end
	stop(character)
	local joints = {}
	for id, names in pairs(if mounted then mountedBones else boneNames) do
		for _, name in names do
			local joint = character:FindFirstChild(name, true)
			if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
				joints[id] = { joint = joint, base = joint.Transform }
				break
			end
		end
	end
	active[character] =
		{ time = os.clock(), frames = frames, joints = joints, humanoid = humanoid, mounted = mounted }
end

local function sit(character)
	CombatPose.play(character, "Mounted")
end
CollectionService:GetInstanceAddedSignal("RiftMounted"):Connect(sit)
CollectionService:GetInstanceRemovedSignal("RiftMounted"):Connect(function(character)
	if active[character] and active[character].mounted then
		stop(character)
	end
end)
for _, character in CollectionService:GetTagged("RiftMounted") do
	sit(character)
end

RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	for character, pose in active do
		local elapsed = now - pose.time
		if pose.mounted then
			elapsed = math.min(elapsed, 0.5)
		end
		local frames = pose.frames
		local duration = frames[#frames][1]
		if not character.Parent or pose.humanoid.Health <= 0 or elapsed >= duration then
			stop(character)
			continue
		end
		local index = 2
		while elapsed >= frames[index][1] do
			index += 1
		end
		local a, b = frames[index - 1], frames[index]
		local alpha = (elapsed - a[1]) / (b[1] - a[1])
		alpha = alpha * alpha * (3 - 2 * alpha)
		local weight = math.min(elapsed / 0.06, (duration - elapsed) / 0.10, 1)
		if pose.mounted then
			local root = character:FindFirstChild("HumanoidRootPart")
			local ram = character:FindFirstChild("Grimhorn trail ram")
			if ram and not pose.gait then
				pose.gait = {}
				for _, part in ram:GetDescendants() do
					if part:IsA("Motor6D") then
						table.insert(pose.gait, part)
					end
				end
			end
			if root and pose.gait then
				local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
				pose.step = (pose.step or 0) + math.min(dt, 0.05) * speed * 0.55
				for _, leg in pose.gait do
					leg.Transform = CFrame.Angles(
						math.sin(pose.step) * math.min(speed / 25, 0.46) * (leg:GetAttribute("Phase") or 1),
						0,
						0
					)
				end
			end
		end
		for key, state in pose.joints do
			local joint = state.joint
			if not joint.Parent then
				continue
			end
			local rotation = (a[2][key] or CFrame.identity):Lerp(b[2][key] or CFrame.identity, alpha)
			local attachment = if joint:IsA("AnimationConstraint") then joint.Attachment0 else nil
			local axes = if joint:IsA("Motor6D")
				then joint.C0.Rotation
				elseif attachment then attachment.CFrame.Rotation
				else CFrame.identity
			if joint.Transform ~= state.last then
				state.base = joint.Transform
			end
			local posed = CFrame.new(state.base.Position) * axes:Inverse() * rotation * axes
			state.last = state.base:Lerp(posed, weight)
			joint.Transform = state.last
		end
	end
end)

return CombatPose
