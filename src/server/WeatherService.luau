local Profile = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Profile)
local Region = require(script.Parent.RegionService)
local Weather = { DrenchedAt = 60 }

local highlandCycle = {
	{ sky = "Clear", seconds = 100 },
	{ sky = "Rain", seconds = 75 },
	{ sky = "Clear", seconds = 65 },
	{ sky = "Storm", seconds = 55 },
}
local marshCycle = {
	{ sky = "Mist", seconds = 65 },
	{ sky = "Clear", seconds = 50 },
	{ sky = "Rain", seconds = 65 },
	{ sky = "Clear", seconds = 45 },
}

local function schedule(cycle)
	local duration = 0
	for _, phase in cycle do
		duration += phase.seconds
	end
	return function(elapsed)
		local remaining = math.max(0, elapsed) % duration
		for _, phase in cycle do
			if remaining < phase.seconds then
				return phase.sky, math.ceil(phase.seconds - remaining)
			end
			remaining -= phase.seconds
		end
		return "Clear", 0
	end
end

local highlandSky = schedule(highlandCycle)
local marshSky = schedule(marshCycle)
local precipitation = { Rain = 10, Storm = 15 }

function Weather.at(g, position, now)
	local elapsed = now - g.weatherStarted
	if g.world.highlands and math.abs(position.X) <= 220 and position.Z >= 504 and position.Z <= 864 then
		return highlandSky(elapsed)
	end
	if Region.keyAt(g, position) == "Marsh" then
		return marshSky(elapsed)
	end
	return "Clear", 0
end

local function shelterAt(g, position)
	local highlands = g.world.highlands
	if highlands and (position - highlands.hearth.Position).Magnitude <= 10 then
		return true
	end
	for _, camp in g.camps or {} do
		if camp.model.Parent and (position - camp.warmth).Magnitude <= 6 then
			return true
		end
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { g.world.root, workspace.Terrain }
	params.RespectCanCollide = true
	return workspace:Raycast(position, Vector3.new(0, 28, 0), params) ~= nil
end

function Weather.exposure(wetness, sky, drying, seconds, rainExposure)
	local rain = precipitation[sky]
	local change = if drying then -25 elseif rain then rain * (rainExposure or 1) else -12
	return math.clamp(wetness + change * seconds, 0, 100)
end

function Weather.step(g, now)
	local seconds = math.clamp(now - (g.lastWeatherTick or g.weatherStarted), 0, 2)
	g.lastWeatherTick = now
	local valleySky = highlandSky(now - g.weatherStarted)
	local watering = g.world.highlands and precipitation[valleySky] and g.lastValleyRain ~= true
	g.lastValleyRain = precipitation[valleySky] ~= nil
	local timestamp = os.time()

	for player, session in g.data.sessions do
		local p = session.data
		if session.closing or not p.Arrived then
			continue
		end
		if watering then
			Profile.waterCrop(p, timestamp)
		end
		local root = g:body(player)
		if not root or g.participants[player] then
			session.weatherCovered = false
			session.wetness = 0
			continue
		end
		local sky = Weather.at(g, root.Position, now)
		local wetness = session.wetness or 0
		local covered = (precipitation[sky] ~= nil or wetness > 0) and shelterAt(g, root.Position)
		session.weatherCovered = covered
		local warm = (session.mealWarmUntil or 0) > now
		local armor = Profile.armor(p)
		session.wetness =
			Weather.exposure(wetness, sky, covered or warm, seconds, armor and armor.RainExposure)
	end
end

return Weather
