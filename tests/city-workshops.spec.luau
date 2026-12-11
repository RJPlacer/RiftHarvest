local City = require("../src/server/CityPlan")
local Plan = require("../src/server/CityWorkshopPlan")
local Streets = require("../src/server/CityStreetPlan")

local site
for _, candidate in City.Sites do
	if candidate.name == Plan.Site then
		site = candidate
		break
	end
end
assert(site and site.entry, "Workshop parcel must have a delivery street entry")
local roof = City.rect(
	Plan.X - Plan.HalfWidth - 1.5,
	Plan.X + Plan.HalfWidth + 1.5,
	Plan.Z - Plan.HalfDepth - 1.65,
	Plan.Z + Plan.HalfDepth + 1.65
)
assert(
	City.contains(site.bounds, roof.x1, roof.z1) and City.contains(site.bounds, roof.x2, roof.z2),
	"Roof must fit within the workshop parcel"
)
assert(Plan.X - Plan.HalfWidth - 4.3 > site.bounds.x1, "Chimney footing exceeds parcel")
assert(Plan.Z + Plan.Trough.z + 1 <= site.bounds.z2, "Trough exceeds parcel")
assert(City.contains(Plan.Court, site.entry.x, site.entry.z), "Court must meet the existing frontage")
assert(City.grade(Plan.Court.z1) == -4 and City.grade(Plan.Court.z2) == -4, "Court is flat")
assert(not City.overlaps(Plan.Court, City.Fortress), "Workshop court must avoid the fortress reservation")
for _, drain in Streets.Channel do
	assert(not City.overlaps(Plan.Court, drain.bounds), "Workshop court must avoid D2 drainage")
end
assert(Plan.ForgeDoorX + 3 < 0 and Plan.JoineryDoorX - 3 > 0, "Doors must lead to separate work bays")
assert(Plan.advance("Idle", "Heat", false) == nil, "Cold hearth must reject heating")
assert(Plan.advance("Idle", "Quench", true) == nil, "A fitting cannot be quenched first")
assert(Plan.advance("Hot", "Heat", true) == nil, "Another worker cannot overwrite a fitting")
assert(Plan.advance("Finished", "Hammer", true) == nil, "Finished work stays until reset")
local stage = "Idle"
for _, action in { "Heat", "Hammer", "Quench", "Clear" } do
	stage = assert(Plan.advance(stage, action, true), "Invalid fitting action in sequence: " .. action)
end
assert(stage == "Idle", "A full fitting cycle must return the station to idle")
print("PASS: D5 workshop parcel, shared court, access, drainage and fitting sequence")
