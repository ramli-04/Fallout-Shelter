extends RefCounted

# Plans face south. A space leaves the terrain exposed. # wall, + door,
# . timber floor, : stone aisle, = storage rack, * brick hearth.
const DEPOT := [
	"#########          ",
	"#.......#          ",
	"#.==.==.#          ",
	"#.......#          ",
	"#.==.==.#          ",
	"#.......###########",
	"#.................#",
	"#.====...:..====..#",
	"#........:........#",
	"#.====...:..====..#",
	"#........:........#",
	"#........:........#",
	"#........:........#",
	"#########+#########",
]
const WAREHOUSES := [
	[
		"###############",
		"#.............#",
		"#.====.:.====.#",
		"#......:......#",
		"#.====.:.====.#",
		"#......:......#",
		"#####..:..#####",
		"    #..:..#    ",
		"    ###+###    ",
	], [
		"#####     #####",
		"#...#     #...#",
		"#.=.#######.=.#",
		"#.=....:....=.#",
		"#.=.==.:.==.=.#",
		"#......:......#",
		"#.====.:.====.#",
		"#......:......#",
		"#######+#######",
	], [
		"    ###########",
		"    #.........#",
		"    #.===.===.#",
		"#####.........#",
		"#...#..::::::.#",
		"#.*.+..:..#####",
		"#...#..:..#    ",
		"#...#..:..#    ",
		"#######+###    ",
	]
]
const FARMHOUSES := [
	[
		"######     ",
		"#...*#     ",
		"#....######",
		"#....+....#",
		"###+##....#",
		"#.........#",
		"#.........#",
		"#.........#",
		"#####+#####",
	], [
		"  #######  ",
		"  #....*#  ",
		"###.....###",
		"#..#...#..#",
		"#..+...+..#",
		"#..#...#..#",
		"####...####",
		"   #...#   ",
		"   ##+##   ",
	]
]
const COTTAGES := [
	["#########", "#*..#...#", "#...+...#", "#...#...#", "###.#...#", "  #.....#", "  ##+####"],
	["   ######", "   #...*#", "####....#", "#..+....#", "#..#....#", "#..#....#", "####+####"]
]
const CABINS := [
	["#####  ", "#..*#  ", "#...###", "#.....#", "#.....#", "#.....#", "###+###"],
	["  ###  ", "  #*#  ", "###.###", "#.....#", "#.....#", "#.....#", "###+###"]
]
const TIMBER := Color("#c28b55")
const LINEN := Color("#9db9b0")
const OPTIONS := {
	"bed": ["Bed_south", "Bed_north", "Bedroll_south"],
	"seat": ["Armchair_south", "DiningChair_south", "Stool_north"],
	"station": ["TableBrewery_south", "TableButcher_south", "TableTailorHand_south",
		"TableSmithingFueled_south", "TableStonecutter_south", "TableSculpting_south",
		"TableMachining_south", "ResearchBenchSimple_south", "TableStoveFueled_south"],
	"cargo": ["CrateA", "CrateB", "CrateC", "AncientBarrelB", "FermentingBarrel_north"],
	"decor": ["PlantPot", "LampStanding", "SculptureSmallBustA", "Urn", "EndTable_south"]
}
# Layout entries use floor-plan coordinates and a maximum footprint in cells.
const FURNISHINGS := {
	7: [
		[["bed",1,1.5,1,2,LINEN], ["EndTable_south",2,1,1,1,TIMBER],
		 ["Table1x2_east",1.5,4,2,1,TIMBER], ["seat",1,3,1,1,TIMBER],
		 ["Bookcase_south",4.5,3,2,1,TIMBER], ["decor",5,5,1,1]],
		[["bed",1,3.5,1,2,LINEN], ["decor",1,5,1,1],
		 ["BookcaseSmall_south",5,3,1,1,TIMBER], ["Stool_north",5,4,1,1,TIMBER],
		 ["Table1x2_east",4.5,5,2,1,TIMBER]]
	],
	9: [
		[["bed",3,1.5,1,2,LINEN], ["decor",1,3,1,1],
		 ["Couch_south",6.5,1,2,1,LINEN], ["Table2x2_north",6.5,3.5,2,2,TIMBER],
		 ["DiningChair_south",7,2,1,1,TIMBER], ["LampStanding",7,5,1,1]],
		[["bed",1,3.5,1,2,LINEN], ["decor",1,5,1,1],
		 ["TableStoveFueled_south",5,1,3,1], ["Table1x2_east",6.5,4,2,1,TIMBER],
		 ["DiningChair_south",7,2,1,1,TIMBER], ["PlantPot",7,3,1,1]]
	],
	11: [
		[["DoubleBed_south",1.5,1.5,2,2,LINEN], ["EndTable_south",3,1,1,1,TIMBER],
		 ["TableStoveFueled_south",8,3,3,1], ["Bookcase_south",1.5,5,2,1,TIMBER],
		 ["Couch_south",1.5,7,2,1,LINEN], ["Table2x2_north",7.5,5.5,2,2,TIMBER],
		 ["DiningChair_north",8,7,1,1,TIMBER], ["DiningChair_east",6,5,1,1,TIMBER],
		 ["decor",9,7,1,1], ["LampStanding",4,5,1,1]],
		[["bed",1,3.5,1,2,LINEN], ["decor",1,5,1,1],
		 ["bed",9,3.5,1,2,LINEN], ["Dresser_south",8.5,5,2,1,TIMBER],
		 ["Table1x2_east",4.5,1,2,1,TIMBER], ["seat",3,1,1,1,TIMBER],
		 ["BookcaseSmall_south",6,6,1,1,TIMBER], ["LampStanding",4,6,1,1]]
	],
	15: [
		[["station",2,5,3,1], ["ToolCabinet_north",12.5,1,2,1],
		 ["cargo",1,1,1,1], ["cargo",13,5,1,1], ["LampStanding",5,7,1,1]],
		[["station",7,3,3,1], ["cargo",2,1,1,1], ["cargo",12,1,1,1],
		 ["FermentingBarrel_north",3,1,1,1], ["TorchLamp",11,1,1,1],
		 ["AncientBarrelA",1,7,1,1], ["CrateC",13,7,1,1]],
		[["station",11,3,3,1], ["cargo",5,1,1,1], ["cargo",13,1,1,1],
		 ["Table1x2_east",1.5,4,2,1,TIMBER], ["seat",1,5,1,1,TIMBER],
		 ["Bookcase_south",1.5,7,2,1,TIMBER], ["LampStanding",9,7,1,1]]
	]
}

# Roadside outpost. Commas leave the soil exposed, f and | are fence sections.
const PEN := [
	"########",
	"#,,,,,,#",
	"#,,,,,,#",
	"#,,,,,,#",
	"#,,,,,,#",
	"###+####",
]
const YARD := [
	"###########ffff|",
	"#:::::::::#::::|",
	"#:::::::::+::::|",
	"#:::::::::#::::|",
	"#:::::::::######",
	"#:::::::::#::::#",
	"#:::::::::#::::#",
	"#:::::::::#::::#",
	"######+#####+###",
]
const HALL := [
	"      ##########",
	"      #........#",
	"      #........#",
	"      #........#",
	"#######........#",
	"#..............#",
	"#..............#",
	"#............###",
	"#............#  ",
	"########+#####  ",
]
const STORE := [
	"#####+####",
	"#........#",
	"#........#",
	"#........#",
	"#........#",
	"#........#",
	"#........#",
	"##########",
]
const BATTERY_ROOM := [
	"###+###",
	"#:::::#",
	"#:::::#",
	"#:::::#",
	"#:::::#",
	"#######",
]
const BARRACKS := [
	"#########+###########",
	"#..........#........#",
	"#..........#........#",
	"#..........#........#",
	"#..........#........#",
	"#..........#........#",
	"#..........#........#",
	"+..........+........+",
	"#..........#........#",
	"#######+#############",
	"#...................#",
	"#...................#",
	"#...................#",
	"#...................#",
	"#...................#",
	"#####################",
]
