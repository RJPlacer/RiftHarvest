--!strict
-- Cooperative, server-owned chapter progress. Only actual refinery sales count.
type Project = { Title: string, Need: number, Why: string }
export type State = { Delivered: number, Completed: number }

return function(config: { TownProjects: { Project } })
	local Town = {}
	local totalNeeded = 0
	for _, project in config.TownProjects do totalNeeded += project.Need end

	function Town.new(): State
		return { Delivered = 0, Completed = 0 }
	end

	function Town.deliver(state: State, amount: number): boolean
		if amount ~= amount or amount == math.huge or amount <= 0 or amount % 1 ~= 0 then return false end
		local before = state.Delivered
		state.Delivered = math.min(totalNeeded, state.Delivered + amount)
		local threshold = 0
		state.Completed = 0
		for _, project in config.TownProjects do
			threshold += project.Need
			if state.Delivered >= threshold then state.Completed += 1 end
		end
		return state.Delivered > before
	end

	function Town.status(state: State)
		local project = config.TownProjects[state.Completed + 1]
		local previous = 0
		for index = 1, state.Completed do previous += config.TownProjects[index].Need end
		return {
			Title = if project then project.Title else "Town restored!",
			Why = if project then project.Why else "The bridge is open and the residents are home. Explore the restored town. Chapter one is complete!",
			Current = if project then state.Delivered - previous else totalNeeded,
			Target = if project then project.Need else totalNeeded,
			Completed = state.Completed,
			TotalProjects = #config.TownProjects,
			Finished = project == nil,
		}
	end

	return table.freeze(Town)
end
