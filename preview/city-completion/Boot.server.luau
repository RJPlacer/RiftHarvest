local Preview = require(script.Parent.CityLatePreview)
local Tests = require(script.Parent.CityCompletionAcceptance)

Preview.run("Vaeltharyn Integrated City", {
	{ Works = require(script.Parent.CityCathedralWorks), Test = Tests.precinct },
	{ Works = require(script.Parent.CityDefensesWorks), Test = Tests.defenses },
	{ Works = require(script.Parent.CityOutskirtsWorks), Test = Tests.outskirts },
	{ Works = require(script.Parent.CityWeathering), Test = Tests.weathering },
	{ Works = require(script.Parent.CityIntegration), Test = Tests.integration },
})
