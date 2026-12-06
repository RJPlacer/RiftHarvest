--!strict
local Stamina = require("../src/shared/Stamina")
local Rules = require("../src/shared/Rules")
local count = 0
local function check(ok: boolean, name: string)
	assert(ok, name)
	count += 1
	print("PASS " .. name)
end
local elf = Stamina.new(14, 9, 0)
local dwarf = Stamina.new(7, 13, 0)
check(elf.Maximum == 122 and dwarf.Maximum == 101, "Agility determines stamina capacity")
check(elf.Regen == 16.5 and dwarf.Regen == 18.5, "Vitality determines regeneration")
check(Stamina.spend(elf, 0) and elf.Value == 92, "dodge costs exactly 30 stamina")
check(elf.EvadeUntil == 0.22 and elf.Ready == 0.8, "bounded evade and cooldown windows")
check(not Stamina.spend(elf, 0.1) and elf.Value == 92, "spam cannot spend or extend evade")
Stamina.update(elf, 1)
check(elf.Value == 92, "no regeneration during exhaustion delay")
Stamina.update(elf, 1.75)
check(math.abs(elf.Value - 100.25) < 0.00001, "regeneration starts only after delay boundary")
Stamina.update(elf, 100)
check(elf.Value == elf.Maximum, "regeneration caps at maximum")
local empty = Stamina.new(0, 0, 0)
check(Stamina.spend(empty, 0) and Stamina.spend(empty, 0.8), "consecutive affordable dodges")
check(
	not Stamina.spend(empty, 1.6) and empty.Value == 20,
	"exhaustion refuses dodge without negative stamina"
)
local oldEvade = empty.EvadeUntil
check(
	not Stamina.spend(empty, 1.7) and empty.EvadeUntil == oldEvade,
	"exhausted requests cannot grant invulnerability"
)
local before = empty.Value
check(
	not Stamina.spend(empty, 0 / 0) and not Stamina.spend(empty, math.huge),
	"nonfinite time cannot mutate stamina"
)
Stamina.update(empty, 0)
check(empty.Value == before, "backwards time cannot regenerate")
Stamina.update(empty, 4)
check(Stamina.spend(empty, 4), "regenerated stamina allows later dodge")
check(
	Rules.validAction("Dodge", "Left") and Rules.validAction("Dodge", "Forward"),
	"bounded direction enums accepted"
)
check(
	not Rules.validAction("Dodge", { Distance = 999 })
		and not Rules.validAction("Dodge", "Teleport")
		and not Rules.validAction("Dodge", nil),
	"client distance/speed and malformed dodge requests rejected"
)
print(string.format("%d stamina checks passed", count))
