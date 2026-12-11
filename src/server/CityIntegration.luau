local Build = require(script.Parent.CityBuildKit)

local Works = {}

function Works.build(root, built, context)
	local profile = Build.model(root, "D10 optimization report")
	local total, collidable, queryable, before, after, touchBefore, touchAfter, edited =
		0, 0, 0, 0, 0, 0, 0, 0
	for _, part in root:GetDescendants() do
		if part:IsA("BasePart") then
			total += 1
			collidable += if part.CanCollide then 1 else 0
			queryable += if part.CanQuery then 1 else 0
			before += if part.CastShadow then 1 else 0
			touchBefore += if part.CanTouch then 1 else 0
			-- Scope the new work to authored cosmetics and hidden, inert anchors.
			if
				part.Anchored
				and not part.CanCollide
				and not part.CanQuery
				and (part.Transparency >= 1 or part:GetAttribute("BudgetDecoration") == true)
			then
				if part.CastShadow or part.CanTouch then
					edited += 1
				end
				part.CastShadow = false
				part.CanTouch = false
			end
			after += if part.CastShadow then 1 else 0
			touchAfter += if part.CanTouch then 1 else 0
		end
	end
	local counts = {
		CityBaseParts = total,
		CityCollidableParts = collidable,
		CityQueryableParts = queryable,
		ShadowCastersBefore = before,
		ShadowCastersAfter = after,
		TouchPartsBefore = touchBefore,
		TouchPartsAfter = touchAfter,
		CosmeticsEdited = edited,
		FortressPasses = context.Fortress.Passed,
		FortressFailures = context.Fortress.Failed,
	}
	for key, value in counts do
		profile:SetAttribute(key, value)
	end
	print(
		string.format(
			"[D10 PROFILE] City parts=%d collision=%d query=%d shadows=%d->%d touch=%d->%d cosmetic edits=%d",
			total,
			collidable,
			queryable,
			before,
			after,
			touchBefore,
			touchAfter,
			edited
		)
	)
	return { Model = profile, Counts = counts, Gate = built[7].Gate }
end

return Works
