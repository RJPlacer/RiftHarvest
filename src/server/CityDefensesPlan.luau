local Plan = {}
Plan.WestX = -233
Plan.EastX = 237
Plan.WallNodes = { 149, 151, 159, 197, 310, 390, 502, 550, 551 }
Plan.WallHeight = 10
Plan.SouthZ = 556
Plan.SouthGrade = -10
Plan.PassageWidth = 22
Plan.GateZ = 552.5
Plan.Lift = 10.85
Plan.Stair = { x = -24, fromZ = 534, toZ = 550.85, width = 6, steps = 15 }
Plan.Completed = {
	"Northwest wall shoulder",
	"Northeast wall shoulder",
	"West wall corridor",
	"East wall corridor",
	"South wall west of gate",
	"South wall east of gate",
	"South city gate",
}
return Plan
