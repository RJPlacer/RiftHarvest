local RunService = game:GetService("RunService")
local ArrivalCamera = {}

function ArrivalCamera.bind(player, remote)
	local binding = "RiftHarvestArrivalView"
	remote.OnClientEvent:Connect(function(destination, forward)
		RunService:UnbindFromRenderStep(binding)
		local deadline = os.clock() + 1.25
		RunService:BindToRenderStep(binding, Enum.RenderPriority.Camera.Value + 1, function()
			local camera = workspace.CurrentCamera
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if os.clock() > deadline then
				RunService:UnbindFromRenderStep(binding)
			elseif
				camera
				and root
				and (root.Position - destination).Magnitude < 9
				and camera.CameraType == Enum.CameraType.Custom
			then
				RunService:UnbindFromRenderStep(binding)
				local focus = camera.Focus.Position
				if (focus - root.Position).Magnitude > 10 then
					focus = root.Position + Vector3.new(0, 1.5, 0)
				end
				local distance = (camera.CFrame.Position - camera.Focus.Position).Magnitude
				if distance < 1 then
					camera.CFrame = CFrame.lookAt(camera.CFrame.Position, camera.CFrame.Position + forward)
				else
					local rise = math.sin(math.rad(12)) * distance
					local eye = focus - forward * math.cos(math.rad(12)) * distance + Vector3.new(0, rise, 0)
					camera.CFrame = CFrame.lookAt(eye, focus)
					camera.Focus = CFrame.new(focus)
				end
			end
		end)
	end)
end

return ArrivalCamera
