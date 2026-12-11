local Plan = require("../src/server/RegionalE1Plan")
local Profile = require("../src/server/RegionalTerrainProfile")
local Woodland = require("../src/server/RegionalE2Plan")

local field = Profile.create(Plan)
local old = Profile.trees(Plan, field)
local sites = Woodland.sites(Plan, field, old)
local repeatSites = Woodland.sites(Plan, Profile.create(Plan), old)
assert(
	#sites > 0 and #sites <= Woodland.TreeBudget and #sites == #repeatSites,
	"Bounded deterministic forest"
)
local added, replaced = 0, 0
for i, site in sites do
	local again = repeatSites[i]
	assert(
		site.x == again.x
			and site.z == again.z
			and site.species == again.species
			and site.height == again.height,
		"Deterministic placement"
	)
	assert(Woodland.safe(Plan, field, site.x, site.z, 4), "Woodland terrain and reservation clearance")
	assert(field.column(site.x, site.z).roadEdge >= Woodland.Buffer + 4, "Road shoulder stays clear")
	if site.replace then
		replaced += 1
	else
		added += 1
		for _, prior in old do
			assert(
				(site.x - prior.x) ^ 2 + (site.z - prior.z) ^ 2 >= Woodland.Spacing ^ 2,
				"New trees avoid existing E1 trees"
			)
		end
		for j = 1, i - 1 do
			local other = sites[j]
			assert(
				(site.x - other.x) ^ 2 + (site.z - other.z) ^ 2 >= Woodland.Spacing ^ 2,
				"New trees avoid previously accepted sites"
			)
		end
	end
end
assert(added <= Woodland.NewTreeBudget, "New tree budget")
print(string.format("PASS E2 plan: %d upgrades, %d new sites", replaced, added))
