--!strict
local Stamina = {}
export type State = {
	Value: number,
	Maximum: number,
	Regen: number,
	Updated: number,
	LastSpend: number,
	Ready: number,
	EvadeUntil: number,
}
Stamina.Cost = 30
Stamina.Cooldown = 0.8
Stamina.Duration = 0.28
Stamina.EvadeTime = 0.22
Stamina.Distance = 14
Stamina.RegenDelay = 1.25
function Stamina.new(agility: number, vitality: number, now: number): State
	local maximum = 80 + math.clamp(agility, 0, 100) * 3
	return {
		Value = maximum,
		Maximum = maximum,
		Regen = 12 + math.clamp(vitality, 0, 100) * 0.5,
		Updated = now,
		LastSpend = now - Stamina.RegenDelay,
		Ready = now,
		EvadeUntil = 0,
	}
end
function Stamina.update(state: State, now: number)
	if now ~= now or math.abs(now) == math.huge or now < state.Updated then
		return
	end
	local start = math.max(state.Updated, state.LastSpend + Stamina.RegenDelay)
	state.Value = math.min(state.Maximum, state.Value + math.max(0, now - start) * state.Regen)
	state.Updated = now
end
function Stamina.spend(state: State, now: number): (boolean, string)
	if now ~= now or math.abs(now) == math.huge or now < state.Updated then
		return false, "Invalid time"
	end
	Stamina.update(state, now)
	if now < state.Ready then
		return false, "Dodge is recovering."
	end
	if state.Value < Stamina.Cost then
		return false, "Not enough stamina to dodge (30 required)."
	end
	state.Value -= Stamina.Cost
	state.LastSpend = now
	state.Ready = now + Stamina.Cooldown
	state.EvadeUntil = now + Stamina.EvadeTime
	return true, ""
end
return table.freeze(Stamina)
