local Preview = require(script.Parent.CityLatePreview)
local Tests = require(script.Parent.CityCompletionAcceptance)

Preview.run("Vaeltharyn Cathedral Precinct", {
	{ Works = require(script.Parent.CityCathedralWorks), Test = Tests.precinct },
})
