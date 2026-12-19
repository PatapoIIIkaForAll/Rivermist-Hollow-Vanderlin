/datum/enterprise_blueprint
	abstract_type = /datum/enterprise_blueprint
	var/enterprise_type
	var/ledger_type
	var/list/rows = list()
	var/width = 0
	var/height = 0
	var/margin = 6
	var/every_purpose = TRUE
	var/house_area
	var/house_floor = /turf/open/floor/ruinedwood
	var/street_area = /area/outdoors/town
	var/street_key = ","
	var/spare_key = "."
	var/list/areas = list()
	var/list/grounds = list()
	var/list/things = list()
	var/list/doors = list()
	var/list/fences = list()
	var/list/purposes = list()

/datum/enterprise_blueprint/New()
	height = length(rows)
	width = height ? length(rows[1]) : 0

/datum/enterprise_blueprint/proc/get_key(column, row)
	if(column < 1 || row < 1 || column > width || row > height)
		return street_key
	return copytext(rows[row], column, column + 1)

/datum/enterprise_blueprint/proc/get_ground(key)
	return grounds[key] || house_floor

/datum/enterprise_blueprint/proc/get_area_type(key)
	return areas[key] || house_area

/datum/enterprise_blueprint/proc/find_unknown_keys()
	var/list/unknown = list()
	for(var/row in 1 to height)
		for(var/column in 1 to width)
			var/key = get_key(column, row)
			if(key != spare_key && !areas[key] && !grounds[key] && !things[key] && !doors[key] && !fences[key])
				unknown |= key
	return unknown

/proc/get_enterprise_blueprint(enterprise_type)
	var/static/list/blueprints
	if(!blueprints)
		blueprints = list()
		for(var/datum/enterprise_blueprint/blueprint_type as anything in subtypesof(/datum/enterprise_blueprint))
			if(!IS_ABSTRACT(blueprint_type))
				blueprints[initial(blueprint_type.enterprise_type)] = new blueprint_type
	return blueprints[enterprise_type]

/datum/enterprise_blueprint/tavern
	enterprise_type = /datum/enterprise/tavern
	ledger_type = /obj/structure/fake_machine/enterprise_ledger/tavern
	house_area = /area/indoors/town/rmh/tavern
	rows = list(
		",,,,,,,,,,,,,,,,,,,,,,,",
		",#####################,",
		",#B.#B.#B.#B.#b..#o.k#,",
		",#W.#W.#W.#W.#...#h.t#,",
		",##1##2##3##4##s###i##,",
		",#........f.........v#,",
		",#...................#,",
		",#.cTc..cTc..........#,",
		",#...................#,",
		",#.............SC....#,",
		",#.cTc..cTc....SC....#,",
		",#.............SC.L..#,",
		",#.............SC....#,",
		",#..q................#,",
		",##p###e##D###u###w###,",
		",#mzz#__l,,,#r.r#g..g#,",
		",#zzz#__l,,,#...#....#,",
		",#zzz#jjJ,,,#...#....#,",
		",#####,,,,,,##x#######,",
		",,,,,,,,,,,,,,,,,,,,,,,",
	)
	areas = list(
		"," = /area/outdoors/town,
		"_" = /area/outdoors/town,
		"j" = /area/outdoors/town,
		"l" = /area/outdoors/town,
		"J" = /area/outdoors/town,
		"m" = /area/under/town/rmh/basement/bdsm,
		"z" = /area/under/town/rmh/basement/bdsm,
	)
	grounds = list(
		"," = /turf/open/floor/cobble,
		"#" = /turf/closed/wall/mineral/wooddark,
	)
	things = list(
		"B" = list(/obj/structure/bed/inn),
		"W" = list(/obj/structure/closet/crate/drawer),
		"b" = list(/obj/structure/bed/inn),
		"o" = list(/obj/machinery/light/fueled/oven/south),
		"h" = list(/obj/machinery/light/fueled/hearth),
		"k" = list(/obj/item/weapon/knife/cleaver),
		"t" = list(/obj/structure/table/wood/plain/alto),
		"f" = list(/obj/machinery/light/fueled/wallfire/candle),
		"v" = list(/obj/structure/fake_machine/vendor),
		"c" = list(/obj/structure/chair/wood/alt),
		"T" = list(/obj/structure/table/wood/plain/alto, /obj/item/plate),
		"S" = list(/obj/structure/chair/stool),
		"C" = list(/obj/structure/table/wood/plain/alto),
		"L" = list(/obj/structure/fake_machine/enterprise_ledger/tavern),
		"q" = list(/obj/structure/questboard/tavern),
		"m" = list(/obj/structure/stripper_pole),
		"r" = list(/obj/structure/rack),
		"g" = list(/obj/structure/fermentation_keg),
	)
	doors = list(
		"1" = list("Room I", "roomi"),
		"2" = list("Room II", "roomii"),
		"3" = list("Room III", "roomiii"),
		"4" = list("Room IV", "roomiv"),
		"s" = list("Staff's Room", ACCESS_INN),
		"i" = list("Kitchen", ACCESS_INN),
		"p" = list("Den", ACCESS_INN),
		"u" = list("Warehouse", ACCESS_INN),
		"w" = list("Drinks Cellar", ACCESS_INN),
		"x" = list("Warehouse", ACCESS_INN),
		"e" = list(),
		"D" = list(),
	)
	fences = list(
		"j" = list(SOUTH),
		"l" = list(EAST),
		"J" = list(SOUTH, EAST),
	)
	purposes = list(
		ENTERPRISE_PURPOSE_GUEST_ROOM = 4,
		ENTERPRISE_PURPOSE_STAFF_QUARTERS = 1,
		ENTERPRISE_PURPOSE_KITCHEN = 1,
		ENTERPRISE_PURPOSE_STORAGE = 1,
		ENTERPRISE_PURPOSE_DRINK_STORAGE = 1,
		ENTERPRISE_PURPOSE_SERVICE_HALL = 1,
		ENTERPRISE_PURPOSE_HORNY_ROOM = 1,
		ENTERPRISE_PURPOSE_TERRACE = 1,
	)
