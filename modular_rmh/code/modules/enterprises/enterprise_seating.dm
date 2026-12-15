/datum/enterprise_fixture
	var/table_use

/datum/enterprise_fixture/proc/judge_table(obj/structure/table/table)
	var/static/list/private_tables = typecacheof(list(
		/obj/structure/table/wood/counter,
		/obj/structure/table/wood/bar,
		/obj/structure/table/map,
	))
	var/static/list/dining = typecacheof(list(
		/obj/item/reagent_containers/food,
		/obj/item/plate,
		/obj/item/reagent_containers/glass/bowl,
		/obj/item/reagent_containers/glass/cup,
		/obj/item/reagent_containers/glass/carafe,
		/obj/item/reagent_containers/glass/bottle,
		/obj/item/kitchen/spoon,
		/obj/item/kitchen/fork,
		/obj/item/tablecloth,
	))
	var/static/list/ignored = typecacheof(list(
		/obj/effect,
		/obj/structure/table,
		/obj/structure/chair,
		/obj/item/candle,
		/obj/item/weapon/knife,
		/obj/machinery/light,
		/obj/structure/fluff/railing,
		/obj/structure/fluff/walldeco,
		/obj/structure/fluff/littlebanners,
		/obj/structure/fluff/canopy,
		/obj/structure/fluff/clutter/shrub,
		/obj/structure/flora,
		/obj/structure/flowerpot,
	))
	if(private_tables[table.type])
		return ENTERPRISE_TABLE_PRIVATE
	var/judged
	for(var/obj/thing in get_turf(table))
		if(thing.invisibility || ignored[thing.type])
			continue
		if(dining[thing.type])
			return ENTERPRISE_TABLE_DINING
		judged = ENTERPRISE_TABLE_PRIVATE
	return judged

/datum/enterprise_seating
	var/use
	var/near_ledger = FALSE
	var/list/datum/enterprise_fixture/staff_chairs = list()

/datum/enterprise_seating/proc/judge(list/turf/bar_turfs)
	use = null
	for(var/datum/enterprise_fixture/table as anything in tables)
		if(table.table_use == ENTERPRISE_TABLE_DINING)
			use = ENTERPRISE_TABLE_DINING
		else if(table.table_use == ENTERPRISE_TABLE_PRIVATE && !use)
			use = ENTERPRISE_TABLE_PRIVATE
	staff_chairs = list()
	var/turf/ledger_turf = get_nearest_ledger()
	near_ledger = ledger_turf && get_ledger_distance(ledger_turf) <= ENTERPRISE_SEATING_LEDGER_REACH
	if(!ledger_turf || !has_table_in(bar_turfs))
		return
	for(var/datum/enterprise_fixture/seat as anything in chairs)
		if(faces_ledger(seat, ledger_turf))
			staff_chairs += seat

/datum/enterprise_seating/proc/get_nearest_ledger()
	var/turf/best
	var/best_distance = INFINITY
	for(var/obj/structure/fake_machine/enterprise_ledger/ledger as anything in room.enterprise.ledgers)
		var/turf/spot = get_turf(ledger)
		var/distance = spot ? get_ledger_distance(spot) : INFINITY
		if(distance < best_distance)
			best = spot
			best_distance = distance
	return best

/datum/enterprise_seating/proc/get_ledger_distance(turf/ledger_turf)
	. = INFINITY
	for(var/datum/enterprise_fixture/table as anything in tables)
		if(table.home.z == ledger_turf.z)
			. = min(., get_dist(table.home, ledger_turf))

/datum/enterprise_seating/proc/faces_ledger(datum/enterprise_fixture/seat, turf/ledger_turf)
	for(var/datum/enterprise_fixture/table as anything in tables)
		var/across_x = seat.home.x - table.home.x
		var/across_y = seat.home.y - table.home.y
		if(seat.home.z != table.home.z || abs(across_x) + abs(across_y) != 1)
			continue
		if((ledger_turf.x - table.home.x) * across_x + (ledger_turf.y - table.home.y) * across_y > 0)
			return TRUE
	return FALSE

/datum/enterprise_seating/proc/has_table_in(list/turf/group)
	for(var/datum/enterprise_fixture/table as anything in tables)
		if(table.home in group)
			return TRUE
	return FALSE

/datum/enterprise_seating/proc/welcomes(bar)
	return bar || (!near_ledger && use != ENTERPRISE_TABLE_PRIVATE)

/datum/enterprise_seating/proc/get_rank()
	return (use == ENTERPRISE_TABLE_DINING ? 0 : ENTERPRISE_SEATING_PLAIN_RANK) + length(chairs)

/datum/enterprise_seating/proc/get_distance_rank(atom/from)
	var/turf/start = get_turf(from)
	var/datum/enterprise_fixture/first = length(tables) ? tables[1] : null
	var/turf/spot = first?.home
	if(!start || !spot)
		return INFINITY
	var/distance = max(abs(spot.x - start.x), abs(spot.y - start.y))
	return spot.z == start.z ? distance : distance + ENTERPRISE_PATRON_OTHER_FLOOR_PENALTY

/datum/enterprise/proc/get_bar_turfs()
	var/turf/bar_turf = find_note_table()
	return bar_turf ? get_table_group(bar_turf) : list()

/datum/enterprise/proc/find_seating(bar, list/claimed, mob/living/asking, nearest = FALSE)
	var/list/datum/enterprise_seating/found = list()
	var/list/turf/bar_turfs = get_bar_turfs()
	var/mob/living/simple_animal/enterprise_patron/walker = asking
	var/datum/enterprise_seating/avoided = istype(walker) ? walker.avoided_seating?.resolve() : null
	for(var/datum/enterprise_room/room as anything in rooms)
		if(!room.template?.seats_patrons)
			continue
		for(var/datum/enterprise_seating/seating as anything in room.seatings)
			if(seating == avoided || seating.has_table_in(bar_turfs) != bar || !seating.welcomes(bar) || !seating.get_free_chair(claimed, asking))
				continue
			if(bar || seating.is_free())
				found += seating
	shuffle_inplace(found)
	for(var/attempt in 1 to min(length(found), ENTERPRISE_PATRON_SEAT_TRIES))
		var/datum/enterprise_seating/best
		var/best_rank
		for(var/datum/enterprise_seating/seating as anything in found)
			var/rank = nearest ? seating.get_distance_rank(asking) : seating.get_rank()
			if(!best || rank < best_rank)
				best = seating
				best_rank = rank
		found -= best
		if(!istype(walker) || walker.can_walk_to(best.get_free_chair(claimed, asking)))
			return best
	return null

/datum/enterprise/proc/get_table_group(turf/start)
	var/list/turf/group = list(start)
	var/position = 1
	while(position <= length(group))
		var/turf/current = group[position]
		position++
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(current, direction)
			if(next && !(next in group) && (locate(/obj/structure/table) in next) && contains(next))
				group += next
	return group

/datum/enterprise/proc/find_note_table()
	var/turf/best
	var/best_distance = INFINITY
	for(var/obj/structure/fake_machine/enterprise_ledger/ledger as anything in ledgers)
		var/turf/origin = get_turf(ledger)
		if(!origin)
			continue
		var/list/turf/checked = list()
		for(var/obj/structure/table/table in range(ENTERPRISE_ORDER_NOTE_REACH, origin))
			var/turf/spot = get_turf(table)
			if(!spot || spot.z != origin.z || (spot in checked) || !contains(spot))
				continue
			var/list/turf/group = get_table_group(spot)
			checked += group
			if(length(group) < ENTERPRISE_ORDER_NOTE_TABLE_MIN)
				continue
			for(var/turf/piece as anything in group)
				var/distance = get_dist(origin, piece)
				if(distance < best_distance)
					best = piece
					best_distance = distance
	return best

/datum/enterprise/proc/get_note_stand(turf/table_turf, atom/near)
	var/list/turf/spots = list()
	for(var/direction in GLOB.cardinals)
		var/turf/spot = get_step(table_turf, direction)
		if(!spot || isclosedturf(spot) || !contains(spot) || spot.is_blocked_turf(FALSE) || (locate(/obj/structure/table) in spot))
			continue
		spots[spot] = get_dist(spot, near) + ((locate(/obj/structure/chair) in spot) ? ENTERPRISE_ORDER_CHAIR_PENALTY : 0)
	var/mob/living/simple_animal/enterprise_patron/walker = near
	while(length(spots))
		var/turf/best
		for(var/turf/spot as anything in spots)
			if(!best || spots[spot] < spots[best])
				best = spot
		if(!istype(walker) || walker.can_walk_to(best))
			return best
		spots -= best
	return null

/mob/living/simple_animal/enterprise_patron/proc/can_walk_to(atom/target)
	var/turf/start = get_turf(src)
	var/turf/end = get_turf(target)
	if(!start || !end)
		return FALSE
	if(start == end)
		return TRUE
	return length(AStar(src, end, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), ENTERPRISE_PATRON_PATH_REACH, ENTERPRISE_PATRON_PATH_REACH, 0)) > 0
