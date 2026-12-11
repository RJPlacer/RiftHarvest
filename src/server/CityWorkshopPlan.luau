local Workshop = {}

Workshop.Site = "Smithy and workshops"
Workshop.X = 189.5
Workshop.Z = 462.25
Workshop.HalfWidth = 16
Workshop.HalfDepth = 8.25
Workshop.Eave = 12.8
Workshop.Rise = 6.3
Workshop.Floor = 0.16
Workshop.ForgeDoorX = -8.3
Workshop.JoineryDoorX = 6.1
Workshop.HearthZ = -3.45
Workshop.Anvil = { x = -7.65, z = -1.35 }
Workshop.Trough = { x = -13.25, z = 10.5 }
Workshop.Court = { x1 = 173.4, x2 = 207, z1 = 470.5, z2 = 478 }

local steps = {
	Heat = { before = "Idle", after = "Hot" },
	Hammer = { before = "Hot", after = "Shaped" },
	Quench = { before = "Shaped", after = "Finished" },
	Clear = { before = "Finished", after = "Idle" },
}

function Workshop.advance(stage, action, lit)
	local step = steps[action]
	if step and step.before == stage and (action ~= "Heat" or lit) then
		return step.after
	end
	return nil
end

return Workshop
