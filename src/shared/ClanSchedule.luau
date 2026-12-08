--!strict
local Schedule = {}
export type Phase = "Working" | "Gathering" | "Resting"
function Schedule.phase(hour: number, offset: number): Phase
	local t = (hour - math.clamp(offset, 0, 0.75)) % 24
	if t >= 6 and t < 17 then
		return "Working"
	elseif t >= 17 and t < 20 then
		return "Gathering"
	end
	return "Resting"
end
return Schedule
