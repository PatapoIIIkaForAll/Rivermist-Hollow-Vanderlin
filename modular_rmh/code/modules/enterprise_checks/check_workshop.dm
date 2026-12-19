/area/indoors/town/enterprise_check
	name = "enterprise check workshop"

/datum/enterprise/check_workshop
	name = "workshop"
	owner_jobs = list(
		/datum/job/artisan,
	)
	manager_jobs = list(
		/datum/job/artisan,
	)
	staff_jobs = list(
		/datum/job/artisan_apprentice,
	)
	ledger_pages = list("overview", "staff", "premises", "prestige")
	owner_pages = list("premises", "prestige")
	premises_hint = "Place the ledger in the enterprise check workshop."
	staff_lock_ids = list(ACCESS_SMITH)
	theft_from = "the workshop"
	theft_from_ru = "мастерской"

/datum/enterprise/check_workshop/is_premises_area(area/place)
	return istype(place, /area/indoors/town/enterprise_check)

/obj/structure/fake_machine/enterprise_ledger/check_workshop
	name = "workshop ledger"
	enterprise_type = /datum/enterprise/check_workshop

/datum/enterprise_blueprint/check_workshop
	enterprise_type = /datum/enterprise/check_workshop
	ledger_type = /obj/structure/fake_machine/enterprise_ledger/check_workshop
	house_area = /area/indoors/town/enterprise_check
	every_purpose = FALSE
	rows = list(
		",,,,,,,,,,,,,,,",
		",######x######,",
		",#BW.#.r...r.#,",
		",#...#.......#,",
		",##s###u######,",
		",#...........#,",
		",#.cTc...L...#,",
		",#...........#,",
		",######D######,",
		",,,,,,,,,,,,,,,",
	)
	areas = list(
		"," = /area/outdoors/town,
	)
	grounds = list(
		"," = /turf/open/floor/cobble,
		"#" = /turf/closed/wall/mineral/wooddark,
	)
	things = list(
		"B" = list(/obj/structure/bed/inn),
		"W" = list(/obj/structure/closet/crate/drawer),
		"r" = list(/obj/structure/rack),
		"c" = list(/obj/structure/chair/wood/alt),
		"T" = list(/obj/structure/table/wood/plain/alto, /obj/item/plate),
		"L" = list(/obj/structure/fake_machine/enterprise_ledger/check_workshop),
	)
	doors = list(
		"s" = list("Workshop's Room", ACCESS_SMITH),
		"u" = list("Workshop's Store", ACCESS_SMITH),
		"x" = list("Workshop's Store", ACCESS_SMITH),
		"D" = list(),
	)
	purposes = list(
		ENTERPRISE_PURPOSE_STAFF_QUARTERS = 1,
		ENTERPRISE_PURPOSE_STORAGE = 1,
		ENTERPRISE_PURPOSE_SERVICE_HALL = 1,
	)
