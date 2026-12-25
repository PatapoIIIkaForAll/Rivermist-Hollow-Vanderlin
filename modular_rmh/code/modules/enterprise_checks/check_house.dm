/datum/enterprise_check/survey
	name = "Survey of the premises"
	name_ru = "Осмотр помещений"
	place = CHECK_ON_POLYGON | CHECK_ON_PREMISES

/datum/enterprise_check/survey/conduct()
	var/list/counts = list()
	var/datum/enterprise_stage/polygon/polygon = stage
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		var/purpose = room.get_purpose()
		log_world("ENTERPRISE CHECK: room [room.uid] [room.name] z[room.z] [room.kind] [purpose || "-"] tiles [length(room.turfs)] beds [room.beds] seatings [length(room.seatings)] level [room.level] leader [room.get_leader().uid] at [AREACOORD(room.turfs[1])]")
		CHECK_THAT(room.name, "A room at [AREACOORD(room.turfs[1])] has no name")
		if(purpose)
			counts[purpose]++
	if(istype(polygon))
		for(var/purpose in polygon.blueprint.purposes)
			CHECK_SAME(counts[purpose] || 0, polygon.blueprint.purposes[purpose], "The number of rooms for [purpose]")
	else
		for(var/purpose in list(ENTERPRISE_PURPOSE_GUEST_ROOM, ENTERPRISE_PURPOSE_KITCHEN, ENTERPRISE_PURPOSE_SERVICE_HALL))
			CHECK_THAT(counts[purpose], "The map has no room for [purpose]")
	if(length(enterprise.guest_kinds))
		CHECK_THAT(enterprise.find_note_table(), "There is no bar near the book")
		CHECK_THAT(enterprise.find_seating(TRUE, list()), "Nobody could sit at the bar")
		CHECK_THAT(enterprise.find_seating(FALSE, list()), "There is no free table")
	for(var/datum/enterprise_floor/floor as anything in enterprise.floors)
		if(floor)
			check_plan(floor)
	check_fixtures()
	check_post(ENTERPRISE_PURPOSE_STORAGE, FALSE)
	check_post(ENTERPRISE_PURPOSE_DRINK_STORAGE, TRUE)
	if(length(enterprise.guest_kinds))
		check_ways()
	check_second_survey()

/datum/enterprise_check/survey/proc/check_plan(datum/enterprise_floor/floor)
	var/list/plan = floor.get_plan()
	var/what = "The plan of the floor [floor.z]"
	CHECK_SAME(length(plan["cells"]), plan["width"] * plan["height"], "[what]: the cells")
	CHECK_SAME(length(plan["owners"]), length(plan["cells"]), "[what]: the owners of the cells")
	CHECK_THAT(length(plan["sprites"]) && length(plan["looks"]) && length(plan["icons"]), "[what] is empty")
	for(var/list/look as anything in plan["looks"])
		for(var/number in look)
			CHECK_THAT(number >= 1 && number <= length(plan["sprites"]), "[what]: a look uses the sprite [number]")
	for(var/list/sprite as anything in plan["sprites"])
		var/path = plan["icons"][sprite[1]]
		CHECK_THAT(istext(path) && length(path), "[what]: a sprite has no icon")
		if(fexists(path))
			CHECK_THAT(icon_exists(file(path), sprite[2]), "[what]: there is no state [sprite[2]] in [path]")
	var/drawn = 0
	for(var/cell in plan["cells"])
		if(cell)
			drawn++
	CHECK_THAT(drawn >= length(floor.turfs), "[what] shows [drawn] of [length(floor.turfs)] tiles")
	var/size = length(json_encode(plan))
	CHECK_THAT(size < 60000, "[what] weighs [size]")
	CHECK_SAME(floor.get_plan(), plan, "[what] asked for twice")
	log_world("ENTERPRISE CHECK: plan of the floor [floor.z]: [plan["width"]]x[plan["height"]], [drawn] tiles, [length(plan["sprites"])] sprites, [size] bytes")

/datum/enterprise_check/survey/proc/check_fixtures()
	var/list/looks = list()
	for(var/datum/enterprise_furnishing/family as anything in enterprise.furnishings)
		for(var/kind in family.kinds | family.tiers)
			looks[json_encode(enterprise_look_of(kind))] = family.type
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		for(var/fixture_type in room.inventory)
			var/datum/enterprise_fixture_group/group = room.inventory[fixture_type]
			CHECK_THAT(length(group.name), "[room.name] counts [fixture_type], which has no name")
			if(!group.family)
				var/twin = looks[json_encode(enterprise_look_of(fixture_type))]
				CHECK_THAT(!twin, "[fixture_type] in [room.name] looks like a thing of [twin] and never improves")

/datum/enterprise_check/survey/proc/check_post(purpose, keeps_kegs)
	var/datum/enterprise_room/store = get_room(purpose)
	if(!store)
		return
	CHECK_THAT(store.stock?.post && isturf(store.stock.post.loc), "The room for [purpose] has no buying post")
	CHECK_SAME(!!store.stock?.kegs, keeps_kegs, "The room for [purpose] keeps kegs")

/datum/enterprise_check/survey/proc/check_ways()
	var/turf/entrance = enterprise.get_entrance_turf()
	CHECK_NEEDED(entrance, "There is no way into the house")
	CHECK_THAT(!enterprise.contains(entrance), "The way in starts inside the house")
	var/mob/living/simple_animal/enterprise_patron/walker = invite()
	CHECK_NEEDED(walker, "No guest could be called")
	walker.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/turf/note_table = enterprise.find_note_table()
	CHECK_THAT(note_table && enterprise.get_note_stand(note_table, walker), "A guest cannot walk up to the bar with an order")
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		if(room.template?.seats_patrons)
			for(var/datum/enterprise_seating/seating as anything in room.seatings)
				check_seats(walker, room, seating)
		if(room.template?.lodges_patrons && walker.take_room(room))
			for(var/obj/structure/bed/bed as anything in room.get_interior(/obj/structure/bed))
				CHECK_THAT(walker.can_walk_to(bed), "A guest with the key cannot walk to the bed of [room.name] at [AREACOORD(bed)]")
			walker.vacate()
		CHECK_TICK
	walker.leave()

/datum/enterprise_check/survey/proc/check_seats(mob/living/simple_animal/enterprise_patron/walker, datum/enterprise_room/room, datum/enterprise_seating/seating)
	var/bar = seating.is_bar()
	if(!seating.welcomes(bar))
		return
	for(var/datum/enterprise_fixture/item as anything in seating.chairs)
		var/obj/structure/chair/seat = item.get_present(room)
		if(!seat || (item in seating.staff_chairs) || !seat.can_buckle || length(seat.buckled_mobs) || seating.is_stood_on(seat, walker))
			continue
		CHECK_THAT(walker.can_walk_to(seat), "A guest cannot walk to the seat in [room.name] at [AREACOORD(seat)]")

/datum/enterprise_check/survey/proc/check_second_survey()
	var/before = json_encode(enterprise.get_rooms_data())
	var/fixtures_before = length(enterprise.fixtures)
	enterprise.survey()
	CHECK_SAME(json_encode(enterprise.get_rooms_data()), before, "The rooms after a second survey")
	CHECK_SAME(length(enterprise.fixtures), fixtures_before, "The inventory after a second survey")

/datum/enterprise_check/levels
	name = "Levels of rooms and their furniture"
	name_ru = "Уровни комнат и мебель"

/datum/enterprise_check/levels/get_extras()
	var/list/extras = list()
	for(var/family_type in subtypesof(/datum/enterprise_furnishing))
		var/datum/enterprise_furnishing/family = new family_type
		extras |= family.kinds | family.tiers
		qdel(family)
	return extras

/datum/enterprise_check/levels/conduct()
	var/seatings = count_seatings()
	CHECK_THAT(seatings > 0, "There are no tables with seats")
	for(var/level in list(1, 2, 3, 4, 0, 4, 2, 1))
		for(var/datum/enterprise_room/room as anything in enterprise.rooms)
			room.set_level(level)
		for(var/datum/enterprise_room/room as anything in enterprise.rooms)
			CHECK_SAME(room.level, level, "The level of [room.name]")
			check_room(room, level)
		CHECK_SAME(count_seatings(), seatings, "The number of tables with seats on the level [level]")
		if(level == ENTERPRISE_LEVEL_BARE)
			CHECK_THAT(length(enterprise.bare_floors), "The floors of a bare house are not rough")
		else
			CHECK_SAME(length(enterprise.bare_floors), 0, "The number of rough floors on the level [level]")
		CHECK_TICK
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		CHECK_THAT(!room.set_level(room.level), "[room.name] was raised to the level it already had")
		room.set_level(ENTERPRISE_MAX_LEVEL + 5)
		CHECK_SAME(room.level, ENTERPRISE_MAX_LEVEL, "The level of [room.name] above the last one")

/datum/enterprise_check/levels/proc/count_seatings()
	. = 0
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		. += length(room.seatings)

/datum/enterprise_check/levels/proc/check_room(datum/enterprise_room/room, level)
	for(var/fixture_type in room.inventory)
		var/datum/enterprise_fixture_group/group = room.inventory[fixture_type]
		var/datum/enterprise_furnishing/family = enterprise.get_furnishing(fixture_type)
		CHECK_SAME(group.fixture_type, fixture_type, "The record of [fixture_type] in [room.name]")
		CHECK_SAME(group.get_damaged(), 0, "The damage of [fixture_type] in [room.name] on the level [level]")
		if(family)
			CHECK_SAME(fixture_type, family.get_tier(level), "The furniture of [family.type] in [room.name] on the level [level]")
		for(var/datum/enterprise_fixture/item as anything in group.items)
			var/obj/thing = item.get_thing()
			CHECK_THAT(thing && thing.type == fixture_type, "[room.name] lists [fixture_type] and has [thing?.type || "nothing"]")
			var/obj/structure/table/wood/large_joined/joined = thing
			var/datum/enterprise_furnishing/large_table/ladder = family
			if(istype(joined) && istype(ladder))
				CHECK_SAME(joined.trim, ladder.get_trim(level), "The binding of the large table in [room.name] on the level [level]")
			var/obj/structure/bed/bed = thing
			if(istype(bed))
				CHECK_SAME(!!bed.enterprise_drapes, level >= ENTERPRISE_LEVEL_GOLD, "The drapes of the bed in [room.name] on the level [level]")

/datum/enterprise_check/inventory
	name = "Lost, moved and broken things, repairs"
	name_ru = "Пропажи, перестановки, поломки и починка"

/datum/enterprise_check/inventory/get_extras()
	return list(/obj/machinery/light/fueled/wallfire/candle/l)

/datum/enterprise_check/inventory/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/datum/enterprise_room/room = get_bed_room()
	var/datum/enterprise_room/hall = get_room(ENTERPRISE_PURPOSE_SERVICE_HALL)
	CHECK_NEEDED(room && hall, "There is no room to check")
	CHECK_THAT(room.is_in_order(), "The room is not in order from the start")
	var/obj/structure/bed/bed = room.get_interior(/obj/structure/bed)[1]
	var/obj/structure/closet/closet = room.get_interior(/obj/structure/closet)[1]
	var/bed_type = bed.type
	var/turf/bed_spot = get_turf(bed)
	var/turf/closet_spot = get_turf(closet)

	qdel(bed)
	enterprise.check_rooms(room.get_members())
	CHECK_SAME(room.damaged, 1, "The damage after a bed is lost")
	CHECK_THAT(has_chronicle("damage"), "The loss is not in the chronicle")
	CHECK_THAT(length(room.describe_damage()), "The loss has no description")
	var/obj/structure/stand_in = new bed_type(stage.get_free_turf(room))
	enterprise.check_rooms(room.get_members())
	CHECK_SAME(room.damaged, 0, "The damage after the same bed is brought in")
	qdel(stand_in)

	closet.forceMove(stage.get_free_turf(hall))
	enterprise.check_rooms(room.get_members())
	CHECK_SAME(room.damaged, 2, "The damage with a lost bed and a moved closet")
	CHECK_THAT(is_listed(room, closet.type), "The room does not say that its closet is gone")
	closet.forceMove(closet_spot)
	enterprise.check_rooms(room.get_members())
	CHECK_SAME(room.damaged, 1, "The damage after the closet is back")
	CHECK_THAT(!is_listed(room, closet.type), "The room lists a closet that is in order and never improves")

	var/cost = room.get_repair_cost()
	var/account_cost = room.get_account_repair_cost()
	CHECK_THAT(cost > 0 && account_cost > cost, "The repairs cost [cost] from the book and [account_cost] from the account")
	enterprise.book_balance = cost - 1
	set_bank(owner, account_cost - 1)
	use(room, owner, "repair")
	CHECK_SAME(room.damaged, 1, "The damage after repairs nobody can pay for")
	stage.audience.answer = FALSE
	set_bank(owner, account_cost)
	use(room, owner, "repair")
	CHECK_SAME(get_bank(owner), account_cost, "The account after the owner refused to pay")
	stage.audience.answer = TRUE
	use(room, owner, "repair")
	CHECK_SAME(room.damaged, 0, "The damage after repairs from the account")
	CHECK_SAME(get_bank(owner), 0, "The account after the repairs")
	CHECK_THAT(locate(bed_type) in bed_spot, "The new bed does not stand where the old one did")
	CHECK_THAT(has_chronicle("repair"), "The repairs are not in the chronicle")

	closet = room.get_interior(/obj/structure/closet)[1]
	if(closet.uses_integrity && closet.integrity_failure)
		closet.update_integrity(1)
		if(!closet.obj_broken)
			closet.atom_break()
		if(closet.obj_broken)
			enterprise.check_rooms(room.get_members())
			CHECK_SAME(room.damaged, 1, "The damage after the closet is broken")
			enterprise.book_balance = room.get_repair_cost()
			use(room, owner, "repair")
			CHECK_SAME(room.damaged, 0, "The damage after the closet is mended")
			CHECK_THAT(!closet.obj_broken, "The closet is still broken")
			CHECK_SAME(enterprise.book_balance, 0, "The book after the closet is mended")
	check_whole_house(owner)

/datum/enterprise_check/inventory/proc/is_listed(datum/enterprise_room/room, thing_type)
	for(var/list/line as anything in room.get_contents_data())
		if(line["id"] == "[thing_type]")
			return TRUE
	return FALSE

/datum/enterprise_check/inventory/proc/check_whole_house(mob/living/carbon/human/owner)
	var/list/places = list()
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		room.set_level(ENTERPRISE_LEVEL_SILVER)
		for(var/obj/thing as anything in room.get_interior())
			if(!istype(thing, /obj/structure/door))
				places[enterprise.is_bound(thing)] = "[thing.pixel_x] [thing.pixel_y]"
				qdel(thing)
	enterprise.check_rooms(enterprise.rooms)
	enterprise.book_balance = 1000000
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		if(room.get_leader() != room)
			continue
		if(room.get_team_damaged())
			use(room, owner, "repair")
		CHECK_THAT(room.is_in_order(), "[room.name] is not in order after a full repair: [room.describe_damage()]")
	for(var/datum/enterprise_fixture/item as anything in places)
		var/obj/thing = item.get_thing()
		CHECK_SAME("[thing?.pixel_x] [thing?.pixel_y]", places[item], "The place of [item.fixture_type] on its turf after a full repair")
	if(length(enterprise.guest_kinds))
		CHECK_THAT(enterprise.find_seating(TRUE, list()) && enterprise.find_seating(FALSE, list()), "There is nowhere to sit after a full repair")

/datum/enterprise_check/access
	name = "Who may do what"
	name_ru = "Кому что позволено"

/datum/enterprise_check/access/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), owner)
	var/mob/living/carbon/human/stranger = stage.hire(null, owner)
	CHECK_THAT(enterprise.is_owner(owner) && enterprise.is_manager(owner) && enterprise.is_staff(owner), "The owner is not recognised")
	CHECK_THAT(!enterprise.is_owner(worker) && enterprise.is_staff(worker), "The worker is not recognised")
	CHECK_THAT(!enterprise.is_staff(stranger), "A stranger passes for staff")
	CHECK_THAT(enterprise.can_run_rooms(owner), "The owner cannot run the rooms by the book")
	CHECK_THAT(!enterprise.can_run_rooms(worker), "A worker can run the rooms")
	owner.forceMove(enterprise.get_entrance_turf())
	CHECK_THAT(!enterprise.can_run_rooms(owner), "The owner can run the rooms from the street")
	enterprise.book_balance = 1000000
	var/datum/enterprise_room/room = get_bed_room()
	var/level = room.level
	for(var/mob/living/carbon/human/outsider as anything in list(worker, stranger))
		use(room, outsider, "upgrade")
		use(room, outsider, "repair")
		use(enterprise, outsider, "survey_again")
		use(enterprise, outsider, "call_guest")
	CHECK_SAME(room.level, level, "The level of a room after others asked to raise it")
	CHECK_SAME(enterprise.book_balance, 1000000, "The book after others tried to spend it")
	CHECK_SAME(length(enterprise.patrons), 0, "The guests called by those who may not call them")
	for(var/list/item as anything in enterprise.get_menu_items())
		use(enterprise, stranger, "menu_set", list("id" = item["id"], "listed" = TRUE))
		break
	CHECK_SAME(length(enterprise.menu[ENTERPRISE_MENU_KITCHEN]) + length(enterprise.menu[ENTERPRISE_MENU_BAR]), 0, "The menu written by a stranger")
	enterprise.pressed -= owner.ckey
	CHECK_THAT(enterprise.press(owner, "check"), "The first press does not work")
	CHECK_THAT(!enterprise.press(owner, "check"), "The same button works twice at once")
	CHECK_THAT(enterprise.press(owner, "another check"), "One button blocks the others")
	var/list/owner_window = read_window(enterprise, owner)
	var/list/worker_window = read_window(enterprise, worker)
	for(var/page in enterprise.owner_pages)
		CHECK_THAT(page in owner_window["pages"], "The owner does not see the page [page]")
		CHECK_THAT(!(page in worker_window["pages"]), "A worker sees the page [page]")
	CHECK_THAT(isnull(worker_window["prestige"]), "A worker sees the owner's progress")
