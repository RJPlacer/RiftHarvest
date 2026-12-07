-- Uses native R6 and R15 parts, then tests the mentor, forge and support skill against world collision.
task.wait(2)
local folder = game:GetService("ServerScriptService"):WaitForChild("RiftServer")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(shared.Catalog)
local Profile = require(shared.Profile)
local Weapons = require(folder.Weapons)
local World = require(folder.World)
local world = World.build()
local function rig(kind, position)
	local c = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name, root.Anchored, root.Position, root.Parent = "HumanoidRootPart", true, position, c
	c.PrimaryPart = root
	local humanoid = Instance.new("Humanoid")
	humanoid.Parent = c
	for _, name in if kind == "R15" then { "RightHand", "UpperTorso" } else { "Right Arm", "Torso" } do
		local limb = Instance.new("Part")
		limb.Name, limb.Anchored, limb.CanQuery, limb.Position, limb.Parent = name, true, false, position, c
	end
	c.Parent = workspace
	return c, humanoid
end

local counts = { Elf = 7, Dwarf = 4, Barbarian = 6, Vampire = 3, Ghoul = 5 }
for _, kind in { "R6", "R15" } do
	for _, race in Catalog.RaceOrder do
		local character = rig(kind, Vector3.new(0, 150, 0))
		local gear = Instance.new("Folder")
		gear.Parent = character
		Weapons.mount(character, gear, race, "", nil)
		assert(#gear:GetChildren() == 0, "wayfarer starts unarmed")
		Weapons.mount(character, gear, race, "Cleric", nil)
		local grip = gear.RiftCrozierGrip.RiftGrip
		assert(grip.Part0.Name == (if kind == "R6" then "Torso" else "UpperTorso"))
		assert(gear:GetAttribute("WeaponName") == Catalog.StarterGear[race].Cleric)
		local frames = 0
		for _, part in gear:GetChildren() do
			if part.Name == "Crozier lantern frame" then
				frames += 1
			end
		end
		assert(frames == counts[race] and gear:FindFirstChild("Grace lantern"), "wrong lantern geometry")
		Weapons.draw(character, false)
		assert(grip.Part0.Name == (if kind == "R6" then "Right Arm" else "RightHand"))
		Weapons.stow(character)
		assert(gear:GetAttribute("WeaponDrawn") == false)
		character:Destroy()
	end
end
print("RIFT_CLERIC_GEAR_PASS")

local data = { sessions = {}, cloud = false }
local messages = {}
local effects = {}
local service = require(folder.GameService).new(world, data, {
	Snapshot = {
		FireClient = function(_, p, message)
			messages[p] = message
		end,
	},
	Effect = {
		FireAllClients = function(_, kind)
			table.insert(effects, kind)
		end,
	},
})
local function add(id, race, at)
	local c, humanoid = rig("R15", at)
	local p = { UserId = id, Character = c, Parent = true, attributes = {} }
	function p:GetAttribute(key)
		return self.attributes[key]
	end
	function p:SetAttribute(key, value)
		self.attributes[key] = value
	end
	local profile = Profile.new()
	assert(Profile.choose(profile, race))
	profile.Arrived = true
	data.sessions[p] = { data = profile }
	return p, profile, humanoid
end
local mentor = world.mentors.Elf
local caster, profile, h = add(1, "Elf", mentor.Position + Vector3.new(0, 2, 6))
local function action(name, arg)
	service.times[caster] = {}
	service:handle(caster, name, arg)
end
assert(service:near(caster, mentor))
action("Role", "Cleric")
assert(profile.Role == "Cleric" and messages[caster].Stats.WeaponName == "Dewlight Crozier")
local forge = world.forges.Elf
caster.Character:PivotTo(CFrame.new(forge.Position + Vector3.new(0, 2, 6)))
assert(service:near(caster, forge))
assert(Profile.add(profile, "IronIngot", 2) and Profile.add(profile, "Essence", 1))
action("Craft", "DawnboundCrozier")
action("Equip", "DawnboundCrozier")
assert(messages[caster].Stats.WeaponName == "Dawnbound Crozier")
assert(messages[caster].Stats.WeaponSynergy == 3 and profile.ForgeXP == 10)

local at = Vector3.new(0, 150, 0)
caster.Character:PivotTo(CFrame.new(at))
local ally, _, recipient = add(2, "Dwarf", at + Vector3.new(6, 0, 0))
local behindWall, _, hidden = add(3, "Ghoul", at + Vector3.new(-8, 0, 0))
local wall = World.part(world.root, "Support probe wall", Vector3.new(1, 8, 8), at + Vector3.new(-4, 0, 0))
h.Health, recipient.Health, hidden.Health = 40, 35, 18
action("Grace")
assert(
	h.Health == 72 and recipient.Health == 67 and hidden.Health == 18,
	"healing or real obstruction is wrong"
)
assert(effects[#effects - 2] == "GraceCast" and effects[#effects] == "GraceHeal")
local used = data.sessions[caster].graceReady
action("Grace")
assert(recipient.Health == 67 and used == data.sessions[caster].graceReady)
wall:Destroy()
caster.Character:Destroy()
ally.Character:Destroy()
behindWall.Character:Destroy()
world.root:Destroy()
print("RIFT_CLERIC_ENGINE_COMPLETE")
