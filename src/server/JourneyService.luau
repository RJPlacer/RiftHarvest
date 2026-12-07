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
	local armor = Profile.armor(p)
	local armorAffinity = armor and armor.ArmorAffinity
	local matchingArmor = armorAffinity ~= nil and armorAffinity.Races[p.Race] == true
	local bonusDefense = if matchingArmor and armorAffinity then armorAffinity.Defense or 0 else 0
	local bonusResistance = if matchingArmor and armorAffinity then armorAffinity.Resistance or 0 else 0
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
		WeaponName = if weapon and (weapon.Ancestry or weapon.Role or p.Role == "Warrior")
			then weapon.Name
			else starter,
		WeaponSynergy = synergy,
		ArmorName = armor and armor.Name,
		ArmorAffinity = if bonusDefense > 0
			then "+" .. bonusDefense .. " Defense"
			elseif bonusResistance > 0 then "+" .. bonusResistance .. " Resistance"
			else nil,
		Defense = math.floor(race.Vitality / 5) + (if armor then armor.Defense or 0 else 0) + bonusDefense,
		Resistance = math.floor(race.Wisdom / 3)
			+ (if armor then armor.Resistance or 0 else 0)
			+ bonusResistance,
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
	local armor = Profile.armor(p)
	local recoveryRate = if armor and armor.ManaRecovery then 4 * armor.ManaRecovery else 4
	v.Mana = math.min(maxMana, v.Mana + recoveryTime * recoveryRate)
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
	local used = if action == "Use" then Profile.Items[arg] else nil
	local meal = used and used.Meal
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
		g:arriveHome(player, p.Race)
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
			if item.Slot == "Weapon" or item.Slot == "Offhand" then
				s.attackEpoch = (s.attackEpoch or 0) + 1
				s.swordStep, s.swordLast = nil, nil
				v.BlockUntil, v.ParryUntil = 0, nil
				g:applyAppearance(player, h)
			elseif item.Slot == "Armor" then
				g:applyArmor(player)
			end
			say("Equipment updated.")
		elseif item and item.Slot == "Offhand" then
			say("A shield requires Warrior and an equipped one-handed weapon.")
		elseif item and item.Role then
			say("This weapon requires the " .. item.Role .. " role.")
		end
	elseif action == "Trade" then
		if not p.Arrived or g.participants[player] or not g:near(player, w.merchant) then
			return
		end
		if arg == "BuyRation" then
			if p.Currency < 2 then
				say("A ration costs two coins.", "Merchant")
			elseif Profile.add(p, "Ration", 1) then
				p.Currency -= 2
				say("Mara hands you a trail ration.", "Merchant")
			else
				say("Make space in your bag before buying a ration.", "Merchant")
			end
		elseif arg == "SellHide" then
			if p.Currency >= 100000000 then
				say("Your coin purse is full.", "Merchant")
			elseif Profile.remove(p, "RiftHide", 1) then
				p.Currency += 1
				say("Mara pays one coin for the hide.", "Merchant")
			else
				say("Bring a Rift Hide if you want to sell one.", "Merchant")
			end
		end
	elseif action == "Craft" then
		if g.participants[player] or not atForge(g, player) then
			say("Use a forge to craft.")
			return
		end
		local equippedWeapon, equippedArmor = p.Equipment.Weapon, p.Equipment.Armor
		local made, reason = Profile.craft(p, arg)
		if not made then
			say(reason or "Recipe unavailable. Check materials and equipment ownership.", "Craft")
			return
		end
		local recipe = Profile.Recipes[arg]
		if not recipe.Smelting then
			p.ForgeXP = math.min(100000000, p.ForgeXP + (if p.Race == "Dwarf" then 15 else 10))
		end
		if p.Equipment.Weapon ~= equippedWeapon then
			g:applyAppearance(player, h)
		elseif p.Equipment.Armor ~= equippedArmor then
			g:applyArmor(player)
		end
		say(
			(if recipe.Smelting then "Smelted " else "Forged ")
				.. Profile.Items[recipe.Item].Name
				.. "."
				.. (if recipe.Smelting then " Smelting grants no Blacksmith XP." else ""),
			"Craft"
		)
	elseif action == "Use" and (meal or arg == "Tonic" or arg == "VeilTonic" or arg == "AbyssalBlood") then
		if not Rules.allow(g.times[player], "Use", now, 1) or not Profile.remove(p, arg, 1) then
			return
		end
		if meal then
			v.Hunger = math.min(Catalog.HungerMax, v.Hunger + meal.Hunger)
			if meal.Mana then
				v.Mana = math.min(Catalog.Races[p.Race].Mana, v.Mana + meal.Mana)
			end
			if meal.Warmth then
				s.mealWarmUntil = now + meal.Warmth
			end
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
		local healing = if meal then meal.Health else 25
		h.Health = math.min(h.MaxHealth, h.Health + healing)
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
		local shield = Profile.shield(p)
		v.ParryUntil = if p.Role == "Warrior" and not shield then now + 0.20 else nil
		local root = g:body(player)
		g:drawWeapon(player, false)
		g.net.Effect:FireAllClients(
			"Prepare",
			root.CFrame,
			player.Character,
			if shield then "ShieldGuard" else "Guard"
		)
		say(
			if shield
				then "Shield raised. Physical damage reduced by 80%."
				elseif p.Role == "Warrior" then "Parry window open. Guard follows."
				else "Guard raised."
		)
	elseif action == "Quiet" then
		p.Quiet = not p.Quiet
		say(if p.Quiet then "Butterfly effects hidden." else "Butterfly effects visible.")
	end
end
return Journey
