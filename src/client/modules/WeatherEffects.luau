local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local WeatherEffects = {}

local palettes = {
	Mist = { fog = Color3.fromRGB(158, 180, 166), distance = 145, brightness = -0.025, rate = 0 },
	Rain = { fog = Color3.fromRGB(111, 137, 154), distance = 220, brightness = -0.07, rate = 110 },
	Storm = { fog = Color3.fromRGB(89, 111, 139), distance = 155, brightness = -0.13, rate = 175 },
}

function WeatherEffects.start()
	local player = Players.LocalPlayer
	local fogStart, fogEnd, fogColor = Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "Local weather colors"
	tint.Enabled = false
	tint.Parent = Lighting
	local volume = Instance.new("Part")
	volume.Name = "Local rainfall"
	volume.Size = Vector3.new(33, 0.15, 33)
	volume.Transparency = 1
	volume.Anchored = true
	volume.CanCollide = false
	volume.CanQuery = false
	volume.CanTouch = false
	volume.CastShadow = false
	volume.Parent = workspace

	local rain = Instance.new("ParticleEmitter")
	rain.Name = "Rain streaks"
	rain.Enabled = false
	rain.Color = ColorSequence.new(Color3.fromRGB(190, 215, 233))
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Shape = Enum.ParticleEmitterShape.Box
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Lifetime = NumberRange.new(0.32, 0.43)
	rain.Speed = NumberRange.new(47, 65)
	rain.Size = NumberSequence.new(0.48)
	rain.Squash = NumberSequence.new(-0.8)
	rain.LightEmission = 0.1
	rain.Transparency = NumberSequence.new(0.35, 0.68)
	rain.Parent = volume

	local previousSky, previousCover
	local function follow()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return false
		end
		volume.Position = root.Position + Vector3.new(0, 19, 0)
		return true
	end

	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		if not rain.Enabled then
			return
		end
		elapsed += dt
		if elapsed >= 0.09 then
			elapsed = 0
			if not follow() then
				rain.Enabled = false
				previousSky = nil
			end
		end
	end)

	return function(sky, covered)
		if sky == previousSky and covered == previousCover then
			return
		end
		previousSky, previousCover = sky, covered
		local palette = palettes[sky]
		tint.Enabled = palette ~= nil
		if palette then
			tint.Brightness = palette.brightness
			tint.Saturation = -0.12
			Lighting.FogStart = 25
			Lighting.FogEnd = palette.distance
			Lighting.FogColor = palette.fog
			rain.Rate = palette.rate * (if UserInputService.TouchEnabled then 0.65 else 1)
			rain.Acceleration = Vector3.new(if sky == "Storm" then 22 else 10, -14, 3)
		else
			Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor = fogStart, fogEnd, fogColor
		end
		local raining = palette ~= nil and palette.rate > 0 and not covered
		rain.Enabled = raining and follow()
		if raining and not rain.Enabled then
			previousSky = nil
		end
		if not rain.Enabled then
			rain:Clear()
		end
	end
end

return WeatherEffects
