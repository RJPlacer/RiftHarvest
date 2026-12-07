local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.Catalog)
local Profile = require(Shared.Profile)
local Rules = require(Shared.Rules)
local Weather = require(script.Parent.WeatherService)
local Journey = {}

local function atForge(g, player)
	if g:near(player, g.world.villageForge) then
		return true
	end
	for _, forge in g.world.forges do
		if g:near(player, forge) then
			return true
		end
	end
	return false
end

function Journey.stats(p)
	local race = Catalog.Races[p.Race]
	if not race then
		return {}
	end
	local weapon = Profile.Items[p.Equipment.Weapon or ""]
	if weapon and weapon.Role and weapon.Role ~= p.Role then
		weapon = nil
	end
	local armor = Profile.Items[p.Equipment.Armor or ""]
	local mastery = math.min(4, math.floor(p.RoleXP / 120))
	local role = Catalog.Roles[p.Role]
	local usesMagic = role and role.Magic
	local weaponRole = weapon and weapon.Role and Catalog.Roles[weapon.Role]
	local magicWeapon = weaponRole and weaponRole.Magic
	local starter = Catalog.StarterGear[p.Race][p.Role]
	local synergy = if starter and (not weapon or not weapon.Ancestry or weapon.Ancestry == p.Race)
		then Catalog.AncestralGearBonus
		else 0
	local focusPower = if weapon and magicWeapon then weapon.Power or 0 else 0
	return {
		Strength = race.Strength,
		Vitality = race.Vitality,
		Dexterity = race.Dexterity,
		Agility = race.Agility,
		Intelligence = race.Intellect,
		Wisdom = race.Wisdom,
		Endurance = race.Endurance,
		Perception = race.Perception,
		Luck = race.Luck,
		Affinity = race.Affinity,
		Health = race.Health,
		Mana = race.Mana,
		Physical = race.Power
			+ (if weapon and not magicWeapon then weapon.Power or 0 else 0)
			+ mastery
			+ (if usesMagic then 0 else synergy),
		Magic = race.Intellect + race.Wisdom + mastery + focusPower + (if usesMagic then synergy else 0),
		RoleRank = mastery,
		GracePower = if p.Role == "Cleric"
			then Catalog.Grace.BaseHealing + race.Wisdom + mastery * Catalog.Grace.HealingPerRank
			else nil,
		VeilStrikeBonus = if p.Role == "Assassin"
			then Catalog.VeilStep.BaseBonus + mastery * Catalog.VeilStep.BonusPerRank
			else nil,
		WeaponName = if weapon and (weapon.Ancestry or weapon.Role) then weapon.Name else starter,
		WeaponSynergy = synergy,
		Defense = math.floor(race.Vitality / 5) + (if armor then armor.Defense or 0 else 0),
		Resistance = math.floor(race.Wisdom / 3),
		Speed = race.Speed,
		Critical = math.min(20, math.floor((race.Dexterity + race.Luck) / 4)),
		Capacity = Catalog.Capacity,
	}
end

function Journey.vitals(s, now)
	local p = s.data
	local stats = Catalog.Races[p.Race]
	local maxMana = if stats then stats.Mana else 0
	if not s.vitals then
		s.vitals = { Mana = maxMana, Hunger = Catalog.HungerMax, Updated = now, BlockUntil = 0 }
	end
	local v = s.vitals
	local dt = math.clamp(now - v.Updated, 0, 5)
	v.Updated = now
	local recoveryTime = math.min(dt, math.max(0, now - (v.BacklashUntil or 0)))
	v.Mana = math.min(maxMana, v.Mana + recoveryTime * 4)
	if p.Arrived then
		local loss = if p.Race == "Barbarian" then 0.06 else 0.075
		if (s.wetness or 0) >= Weather.DrenchedAt then
			loss += 0.16
		end
		v.Hunger = math.max(0, v.Hunger - dt * loss)
	end
	return v
end

function Journey.action(g, player, s, h, action, arg, now)
	local p, w = s.data, g.world
	local v = Journey.vitals(s, now)
	local function say(message, panel)
		g:send(player, message, false, panel)
	end
	if action == "Style" and Profile.Styles[arg] and not p.Arrived and g:near(player, w.altar) then
		p.Appearance = arg
		g:applyAppearance(player, h)
		say("The Keeper records your appearance.", "Appearance")
	elseif action == "Homeland" and g:near(player, w.originGate) then
		if g.participants[player] then
			return
		end
		local firstVisit = not p.Arrived
		p.Arrived = true
		p.Quest = math.max(p.Quest, 2)
		g:teleport(player, w.homes[p.Race])
		if firstVisit and (p.Inventory.Ration or 0) == 0 then
			Profile.add(p, "Ration", 2)
		end
		say(
			if p.Role == ""
				then "Speak to your homeland's mentor to choose a combat role."
				else "You return to " .. Catalog.Races[p.Race].Homeland .. "."
		)
	elseif
		action == "Role"
		and p.Arrived
		and p.Role == ""
		and Profile.Roles[arg]
		and g:near(player, w.mentors[p.Race])
	then
		p.Role = arg
		p.Quest = math.max(p.Quest, 3)
		g:applyAppearance(player, h)
		say(
			if arg == "Cleric"
				then "Cleric selected. Use Strike for radiance and R or Grace to heal."
				elseif arg == "Assassin" then "Assassin selected. Use R or Veil Step, then Strike a monster."
				else arg .. " selected. Follow the trail to the corrupted stones."
		)
	elseif action == "Equip" then
		local item = Profile.Items[arg]
		if Profile.equip(p, arg) then
			if item.Slot == "Weapon" then
				g:applyAppearance(player, h)
			end
			say("Equipment updated.")
		elseif item and item.Role then
			say("This weapon requires the " .. item.Role .. " role.")
		end
	elseif action == "Craft" then
		local equippedWeapon = p.Equipment.Weapon
		if g.participants[player] or not atForge(g, player) then
			say("Use a forge to craft.")
		elseif Profile.craft(p, arg) then
			p.ForgeXP += if p.Race == "Dwarf" then 15 else 10
			if p.Equipment.Weapon ~= equippedWeapon then
				g:applyAppearance(player, h)
			end
			say("Forged " .. Profile.Items[Profile.Recipes[arg].Item].Name .. ".", "Craft")
		else
			say("Recipe unavailable. Check materials and equipment ownership.", "Craft")
		end
	elseif
		action == "Use"
		and (
			arg == "Ration"
			or arg == "Tonic"
			or arg == "OatPorridge"
			or arg == "GrilledFish"
			or arg == "GrilledVenison"
			or arg == "VeilTonic"
			or arg == "AbyssalBlood"
		)
	then
		if not Rules.allow(g.times[player], "Use", now, 1) or not Profile.remove(p, arg, 1) then
			return
		end
		if arg == "Ration" then
			v.Hunger = math.min(Catalog.HungerMax, v.Hunger + 40)
		elseif arg == "OatPorridge" then
			v.Hunger = math.min(Catalog.HungerMax, v.Hunger + 55)
		elseif arg == "GrilledFish" then
			v.Hunger = math.min(Catalog.HungerMax, v.Hunger + 48)
		elseif arg == "GrilledVenison" then
			v.Hunger = math.min(Catalog.HungerMax, v.Hunger + 60)
		end
		if arg == "Tonic" then
			v.Mana = math.min(Catalog.Races[p.Race].Mana, v.Mana + 25)
		end
		if arg == "AbyssalBlood" then
			v.Mana = math.min(Catalog.Races[p.Race].Mana, v.Mana + 30)
			v.BacklashUntil = now + 12
			say("Abyssal Blood restores mana. Backlash pauses mana recovery for 12 seconds.")
			return
		elseif arg == "VeilTonic" then
			s.miasmaWardUntil = now + 50
			v.BacklashUntil = nil
			say("Veil Tonic clears backlash and wards off marsh miasma for 50 seconds.")
			return
		end
		h.Health = math.min(h.MaxHealth, h.Health + (if arg == "Tonic" then 25 else 8))
		say("Used " .. Profile.Items[arg].Name .. ".")
	elseif action == "Block" and p.Role ~= "" and Rules.allow(g.times[player], "Block", now, 1.2) then
		local stamina = g.dodge:state(player, p.Race, now)
		if stamina.Value < 12 then
			say("Blocking requires 12 stamina.")
			return
		end
		stamina.Value -= 12
		stamina.LastSpend = now
		v.BlockUntil = now + 0.65
		local root = g:body(player)
		g:drawWeapon(player, false)
		g.net.Effect:FireAllClients("Prepare", root.CFrame, player.Character, "Guard")
		say("Guard raised.")
	elseif action == "Quiet" then
		p.Quiet = not p.Quiet
		say(if p.Quiet then "Butterfly effects hidden." else "Butterfly effects visible.")
	end
end
return Journey
