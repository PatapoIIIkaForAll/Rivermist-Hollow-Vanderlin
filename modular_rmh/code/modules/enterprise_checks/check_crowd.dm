/datum/enterprise_check/crowd
	name = "Guests who come at once do not stop each other"
	name_ru = "Гости, пришедшие разом, не мешают друг другу"
	needs = list("guest_kinds")
	place = CHECK_ON_POLYGON | CHECK_ON_PREMISES

/datum/enterprise_check/crowd/conduct()
	fill_menu()
	check_stand()
	check_notes()
	check_squeeze()
	check_stools()

/datum/enterprise_check/crowd/proc/check_stand()
	var/mob/living/simple_animal/enterprise_patron/guest = invite()
	guest.ai_controller.set_ai_status(AI_STATUS_OFF)
	var/alist/ways = enterprise.get_door_ways(guest)
	var/list/turf/pieces = enterprise.get_bar_turfs()
	var/turf/stand = enterprise.find_bar_stand(guest)
	CHECK_NEEDED(stand, "There is nowhere to leave an order")
	CHECK_THAT(!isnull(ways[stand]), "The place for an order cannot be reached from the door")
	var/nearest = INFINITY
	for(var/turf/piece as anything in pieces)
		for(var/direction in GLOB.cardinals)
			var/turf/beside = get_step(piece, direction)
			if(!isnull(ways[beside]))
				nearest = min(nearest, ways[beside])
	CHECK_THAT(ways[stand] <= nearest + ENTERPRISE_HALL_DETOUR, "The place for an order is [ways[stand]] steps from the door, the bar is [nearest]")
	var/list/mob/living/simple_animal/enterprise_patron/queue = list()
	for(var/number in 1 to 10)
		var/mob/living/simple_animal/enterprise_patron/other = invite()
		other.ai_controller.set_ai_status(AI_STATUS_OFF)
		queue += other
		stand = enterprise.find_bar_stand(other)
		CHECK_THAT(stand && enterprise.contains(stand) && !(locate(/obj/structure/door) in stand), "The guest [number] would leave the order at [AREACOORD(stand)], outside or in a doorway")
		other.forceMove(stand)
	clear_guests()

/datum/enterprise_check/crowd/proc/check_notes()
	var/list/mob/living/simple_animal/enterprise_patron/group = list()
	for(var/kind in list(/mob/living/simple_animal/enterprise_patron/knight, /mob/living/simple_animal/enterprise_patron/merchant, /mob/living/simple_animal/enterprise_patron))
		group += invite(kind, list(ENTERPRISE_PATRON_GOAL_ORDER))
	var/started = world.time
	var/settled = wait_until(CALLBACK(src, PROC_REF(all_wait), group), 40 SECONDS)
	log_world("ENTERPRISE CHECK: three guests at once: [settled ? "all at their tables" : "stuck"] in [(world.time - started) / 10] s")
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in group)
		CHECK_NEEDED(!QDELETED(guest), "A guest who came with others has gone")
		CHECK_THAT(is_waiting(guest), "The [guest.guest_kind] who came with others has not ordered: [guest.get_goal()], [guest.goal_stage] at [AREACOORD(guest)], the mood is [guest.guest_mood] because of [guest.mood_cause]")
		CHECK_THAT(guest.mood_cause != ENTERPRISE_MOOD_CAUSE_SEAT, "The [guest.guest_kind] who came with others is upset about the seat")
	clear_guests()

/datum/enterprise_check/crowd/proc/is_waiting(mob/living/simple_animal/enterprise_patron/guest)
	return !QDELETED(guest) && guest.goal_stage == ENTERPRISE_PATRON_STAGE_STAY && guest.meal_order?.state == ENTERPRISE_ORDER_STATE_WAIT

/datum/enterprise_check/crowd/proc/all_wait(list/group)
	for(var/guest in group)
		if(!is_waiting(guest))
			return FALSE
	return TRUE

/datum/enterprise_check/crowd/proc/check_squeeze()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	guest.ai_controller.set_ai_status(AI_STATUS_OFF)
	guest.goal_stage = ENTERPRISE_PATRON_STAGE_WALK
	var/mood = guest.guest_mood
	guest.give_up()
	CHECK_THAT(guest.slipping && (guest.pass_flags & PASSMOB), "A guest whose way is shut does not try to squeeze through")
	CHECK_SAME(guest.guest_mood, mood, "The mood of a guest whose way is shut for the first time")
	CHECK_SAME(guest.goal_stage, ENTERPRISE_PATRON_STAGE_SEEK, "What a guest does after the first failure")
	guest.moved_at = world.time
	CHECK_THAT(!guest.is_stuck(), "A guest who has just moved counts as stuck")
	guest.moved_at = world.time - ENTERPRISE_STUCK_TIME
	CHECK_THAT(guest.is_stuck(), "A guest who stands still on the way does not count as stuck")
	guest.goal_stage = ENTERPRISE_PATRON_STAGE_WALK
	guest.give_up()
	CHECK_THAT(!guest.slipping && !(guest.pass_flags & PASSMOB), "A guest keeps walking through people")
	CHECK_SAME(guest.guest_mood, mood - 1, "The mood of a guest who could not get through")
	guest.leave()

/datum/enterprise_check/crowd/proc/check_stools()
	var/stools = 0
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		for(var/datum/enterprise_seating/seating as anything in room.seatings)
			if(room.template?.seats_patrons && seating.is_bar())
				for(var/datum/enterprise_fixture/fixture as anything in seating.chairs - seating.staff_chairs)
					var/obj/structure/chair/stool = fixture.get_present(room)
					if(stool?.can_buckle)
						stools++
	CHECK_NEEDED(stools, "There are no stools at the bar")
	for(var/number in 1 to stools)
		CHECK_THAT(enterprise.has_free_place(TRUE), "The bar of [stools] stools is full after [number - 1] guests on the way")
		var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_BAR))
		guest.ai_controller.set_ai_status(AI_STATUS_OFF)
	CHECK_THAT(!enterprise.has_free_place(TRUE), "One more guest is let in than there are stools ([stools])")
	clear_guests()

/datum/enterprise_check/prank_pace
	name = "How often guests act up"
	name_ru = "Как часто гости чудят"
	needs = list("guest_kinds", "shift_types")

/datum/enterprise_check/prank_pace/conduct()
	fill_menu()
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), stage.get_spot_by(enterprise.ledgers[1]))
	enterprise.calm_until = 0
	var/datum/enterprise_shift/shift = open_shift("bar", worker)
	CHECK_NEEDED(shift, "The shift did not start")
	CHECK_THAT(enterprise.calm_until >= world.time + ENTERPRISE_PRANK_MIN - 1 SECONDS, "Guests may act up right after the start of a shift")
	CHECK_THAT(enterprise.calm_until <= world.time + ENTERPRISE_PRANK_MAX, "The first prank is too far away")
	var/list/mob/living/simple_animal/enterprise_patron/rowdies = list()
	for(var/number in 1 to 2)
		var/mob/living/simple_animal/enterprise_patron/guest = bring_seated_guest(shift)
		CHECK_NEEDED(guest, "The guest has not sat down")
		guest.rowdy = TRUE
		guest.pastimes = list()
		guest.stay_until = INFINITY
		rowdies += guest
	var/mob/living/simple_animal/enterprise_patron/first = rowdies[1]
	var/mob/living/simple_animal/enterprise_patron/second = rowdies[2]
	CHECK_THAT(!first.think_of_prank(), "A guest acts up while the house is calm")
	enterprise.calm_until = 0
	CHECK_THAT(first.think_of_prank(), "A rowdy guest does nothing when the time has come")
	CHECK_THAT(enterprise.calm_until >= world.time + ENTERPRISE_PRANK_MIN - 1 SECONDS, "The house is not calm after a prank")
	CHECK_THAT(!second.think_of_prank(), "Two guests act up one after another")
	end_shift(shift)
