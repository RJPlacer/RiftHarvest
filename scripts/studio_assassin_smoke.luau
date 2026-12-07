-- Checks the native weapon mounts and applies the damage path to a real registered monster.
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
	local limbNames = if kind == "R15"
		then { "RightHand", "UpperTorso", "LowerTorso" }
		else { "Right Arm", "Torso" }
	for _, name in limbNames do
		local limb = Instance.new("Part")
		limb.Name, limb.Anchored, limb.CanQuery, limb.Position, limb.Parent = name, true, false, position, c
	end
	c.Parent = workspace
	return c, root
end
local gearLengths = { Elf = 1.34, Dwarf = 1.09, Barbarian = 1.62, Vampire = 1.51, Ghoul = 1.21 }
for _, kind in { "R6", "R15" } do
	for _, race in Catalog.RaceOrder do
		local character = rig(kind, Vector3.new(0, 150, 0))
		local gear = Instance.new("Folder")
		gear.Parent = character
		Weapons.mount(character, gear, race, "", nil)
		assert(#gear:GetChildren() == 0)
		Weapons.mount(character, gear, race, "Assassin", nil)
		local grip = gear.RiftDaggerGrip.RiftGrip
		assert(gear:GetAttribute("WeaponName") == Catalog.StarterGear[race].Assassin)
		assert(grip.Part0.Name == (if kind == "R6" then "Torso" else "LowerTorso"))
		assert(math.abs(gear["Dagger blade"].Size.Y - gearLengths[race] * 0.78) < 0.002)
		Weapons.draw(character, false)
		assert(grip.Part0.Name == (if kind == "R6" then "Right Arm" else "RightHand"))
		local spine = gear["Dagger blade"]
		local relative = gear.RiftDaggerGrip.CFrame:PointToObjectSpace(spine.Position)
		assert(relative.Y > 0, "dagger blade faces down in the hand")
		Weapons.stow(character)
		assert(gear:GetAttribute("WeaponDrawn") == false)
		character:Destroy()
	end
end
print("RIFT_ASSASSIN_GEAR_PASS")

local data = { sessions = {}, cloud = false }
local snapshots = {}
local service = require(folder.GameService).new(world, data, {
	Snapshot = {
		FireClient = function(_, p, snapshot)
			snapshots[p] = snapshot
		end,
	},
	Effect = { FireAllClients = function() end },
})
service.random = {
	NextInteger = function()
		return 100
	end,
}
local profile = Profile.new()
assert(Profile.choose(profile, "Elf"))
profile.Arrived = true
profile.RoleXP = 240
local session = { data = profile }
local mentor = world.mentors.Elf
local c, root = rig("R15", mentor.Position + Vector3.new(0, 2, 6))
local player = { Character = c, Parent = true, attributes = {} }
function player:GetAttribute(key)
	return self.attributes[key]
end
function player:SetAttribute(key, value)
	self.attributes[key] = value
end
data.sessions[player] = session
local function action(name, arg)
	service.times[player] = {}
	service:handle(player, name, arg)
end
assert(service:near(player, mentor))
action("Role", "Assassin")
assert(profile.Role == "Assassin" and snapshots[player].Stats.VeilStrikeBonus == 40)
local forge = world.forges.Elf
c:PivotTo(CFrame.new(forge.Position + Vector3.new(0, 2, 6)))
assert(
	Profile.add(profile, "IronIngot", 1)
		and Profile.add(profile, "Essence", 1)
		and Profile.add(profile, "RiftHide", 1)
)
action("Craft", "GloamsteelDirk")
action("Equip", "GloamsteelDirk")
assert(snapshots[player].Stats.WeaponName == "Gloamsteel Dirk" and snapshots[player].Stats.WeaponSynergy == 3)
local at = Vector3.new(0, 150, 0)
c:PivotTo(CFrame.new(at))
local enemy = service.monsters:spawn(at + Vector3.new(0, 0, -6), false, "Veil probe shade")
local wall = World.part(world.root, "Veil probe wall", Vector3.new(7, 7, 1), at + Vector3.new(0, 0, -3))
local role = Catalog.Roles.Assassin
-- The live probe primes the window through the real dodge. This probe isolates the hit with fixed geometry.
session.veilStrikeUntil = os.clock() + Catalog.VeilStep.Window
service:releaseAttack(player, session, root, role)
assert(enemy.hp == 65 and session.veilStrikeUntil)
wall:Destroy()
local power = snapshots[player].Stats.Physical
service:releaseAttack(player, session, root, role)
local first = math.floor(power * role.Power * 1.4 + 0.5)
assert(enemy.hp == 65 - first and not session.veilStrikeUntil)
service:releaseAttack(player, session, root, role)
assert(enemy.hp == 65 - first - math.floor(power * role.Power + 0.5))
c:Destroy()
world.root:Destroy()
print("RIFT_ASSASSIN_ENGINE_COMPLETE")
