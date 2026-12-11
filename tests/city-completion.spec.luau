local City = require("../src/server/CityPlan")
local Cathedral = require("../src/server/CityCathedralPlan")
local Defense = require("../src/server/CityDefensesPlan")
local Crofts = require("../src/server/CityOutskirtsPlan")
local Streets = require("../src/server/CityStreetPlan")

local function contained(outer, inner)
	return City.contains(outer, inner.x1, inner.z1) and City.contains(outer, inner.x2, inner.z2)
end
local function roof(plot)
	return City.rect(
		plot.x - plot.w - 1.55,
		plot.x + plot.w + 1.55,
		plot.z - plot.d - 1.6,
		plot.z + plot.d + 1.6
	)
end

local yard = City.rect(-215, -150, 447, 497)
assert(contained(Cathedral.Cathedral, roof(Cathedral.Nave)), "Cathedral must fit its approved site")
assert(contained(yard, roof(Cathedral.Chapel)), "Vigil chapel must fit the burial reservation")
assert(
	City.grade(Cathedral.Nave.z) == City.grade(Cathedral.Chapel.z),
	"Processional crossing must stay level"
)
local choir = Cathedral.Choir
assert(choir.width >= 6 and choir.x2 - choir.x1 >= 4.5, "Choir stair and deep landing are required")
assert(
	(choir.y - Cathedral.Nave.floor) / choir.steps <= 0.68,
	"Choir tread heights must be within the walking target"
)
assert((choir.stairFrom - choir.x2) / choir.steps >= 0.74, "Choir treads must have walking depth")

assert(Defense.WallNodes[1] > City.Fortress.z2, "Curtain should start beyond the C9 meadow")
assert(Defense.PassageWidth >= City.RoadClasses.axis.width, "Gate must accept the existing cart axis")
assert(
	Defense.Lift >= 8 and Defense.GateZ < Defense.SouthZ,
	"Gate must clear the ground route and patrol deck"
)
assert(
	Defense.SouthGrade == City.grade(Defense.SouthZ),
	"Gate and wall foundation sit on the established road datum"
)
assert(
	Streets.CulvertCap.z1 <= Defense.SouthZ and Streets.CulvertCap.z2 >= Defense.SouthZ,
	"South wall must span over the existing culvert"
)
assert(
	Defense.Stair.width >= 6 and Defense.Stair.toZ < Defense.SouthZ,
	"Patrol stair needs a distinct landing before the deck"
)
assert(
	Crofts.Seam == City.Ground[1].z2 and Crofts.Grade == City.grade(Crofts.Seam),
	"Farm road meets the south apron flush"
)
assert(Crofts.Road.z1 == Crofts.Seam and Crofts.Road.z2 == Crofts.EndZ, "Farm road reaches the perimeter")
assert(
	City.overlaps(Crofts.CrossLane, Crofts.Road) and not City.overlaps(Crofts.Field, Crofts.Road),
	"Fields sit off the through route and beside the cross lane"
)
assert(
	not City.overlaps(roof(Crofts.Barn), Crofts.Road) and not City.overlaps(roof(Crofts.House), Crofts.Road),
	"Farm buildings remain outside the main cart route"
)

print("PASS: D6-D10 parcels, stair clearances, gate axis, culvert and croft links")
