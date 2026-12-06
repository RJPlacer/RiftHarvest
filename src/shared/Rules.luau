--!strict
local Rules = {}

function Rules.inRange(distance: number, maximum: number): boolean
	-- NaN fails distance >= 0; infinity fails distance <= maximum.
	return distance >= 0 and distance <= maximum
end

function Rules.allow(timestamps: { [string]: number }, key: string, now: number, interval: number): boolean
	local previous = timestamps[key]
	if previous ~= nil and now - previous < interval then return false end
	timestamps[key] = now
	return true
end

function Rules.pulse(elapsed: number, period: number, duration: number): (boolean, number)
	local phase = elapsed % period
	local active = phase >= period - duration
	return active, math.ceil(if active then period - phase else period - duration - phase)
end

return table.freeze(Rules)
