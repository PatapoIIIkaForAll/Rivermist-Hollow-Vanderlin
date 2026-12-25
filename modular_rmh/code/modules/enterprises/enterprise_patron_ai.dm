/datum/ai_controller/enterprise_folk/patron
	planning_subtrees = list(
		/datum/ai_planning_subtree/enterprise_folk_speak,
		/datum/ai_planning_subtree/enterprise_patron_trouble,
		/datum/ai_planning_subtree/enterprise_patron_watch,
		/datum/ai_planning_subtree/enterprise_patron/find_table/order,
		/datum/ai_planning_subtree/enterprise_patron/leave,
		/datum/ai_planning_subtree/enterprise_patron/find_bar,
		/datum/ai_planning_subtree/enterprise_patron/find_table,
		/datum/ai_planning_subtree/enterprise_patron/find_room,
	)

/datum/ai_planning_subtree/enterprise_patron
	var/goal
	var/walk_type = /datum/ai_behavior/enterprise_patron_walk

/datum/ai_planning_subtree/enterprise_patron/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/simple_animal/enterprise_patron/patron = controller.pawn
	if(!istype(patron) || !patron.enterprise || patron.get_goal() != goal)
		return
	switch(patron.goal_stage)
		if(ENTERPRISE_PATRON_STAGE_STAY)
			if(world.time >= patron.stay_until)
				patron.next_goal()
			return SUBTREE_RETURN_FINISH_PLANNING
		if(ENTERPRISE_PATRON_STAGE_SEEK)
			var/turf/target = find_target(patron)
			if(QDELETED(patron) || patron.get_goal() != goal || patron.goal_stage != ENTERPRISE_PATRON_STAGE_SEEK)
				return SUBTREE_RETURN_FINISH_PLANNING
			if(!target)
				nothing_found(patron)
				return SUBTREE_RETURN_FINISH_PLANNING
			controller.set_blackboard_key(BB_ENTERPRISE_PATRON_TARGET, target)
			patron.goal_stage = ENTERPRISE_PATRON_STAGE_WALK
			patron.moved_at = world.time
			if(!patron.walk_until)
				patron.walk_until = world.time + patron.walk_time
		if(ENTERPRISE_PATRON_STAGE_WALK)
			if(world.time >= patron.walk_until || patron.is_stuck())
				patron.give_up()
				return SUBTREE_RETURN_FINISH_PLANNING
			if(patron.seat_lost())
				patron.goal_stage = ENTERPRISE_PATRON_STAGE_SEEK
				patron.stop_walking()
				return SUBTREE_RETURN_FINISH_PLANNING
	controller.queue_behavior(walk_type, BB_ENTERPRISE_PATRON_TARGET)
	return SUBTREE_RETURN_FINISH_PLANNING

/datum/ai_planning_subtree/enterprise_patron/proc/find_target(mob/living/simple_animal/enterprise_patron/patron)
	return null

/datum/ai_planning_subtree/enterprise_patron/proc/nothing_found(mob/living/simple_animal/enterprise_patron/patron)
	patron.next_goal()

/datum/ai_planning_subtree/enterprise_patron/leave
	goal = ENTERPRISE_PATRON_GOAL_LEAVE
	walk_type = /datum/ai_behavior/enterprise_patron_walk/out

/datum/ai_planning_subtree/enterprise_patron/leave/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/simple_animal/enterprise_patron/patron = controller.pawn
	if(!istype(patron) || !patron.enterprise)
		return
	if(!length(patron.goals))
		patron.depart()
	return ..()

/datum/ai_planning_subtree/enterprise_patron/leave/find_target(mob/living/simple_animal/enterprise_patron/patron)
	patron.claim_seat(null)
	return patron.enterprise.get_exit_turf(patron) || patron.origin

/datum/ai_planning_subtree/enterprise_patron/leave/nothing_found(mob/living/simple_animal/enterprise_patron/patron)
	patron.leave()

/datum/ai_planning_subtree/enterprise_patron/find_bar
	goal = ENTERPRISE_PATRON_GOAL_BAR

/datum/ai_planning_subtree/enterprise_patron/find_bar/find_target(mob/living/simple_animal/enterprise_patron/patron)
	var/datum/enterprise/house = patron.enterprise
	var/datum/enterprise_seating/bar = house.find_seating(TRUE, house.get_claimed_seats(patron), patron)
	return patron.claim_seat(bar?.get_free_chair(house.get_claimed_seats(patron), patron))

/datum/ai_planning_subtree/enterprise_patron/find_bar/nothing_found(mob/living/simple_animal/enterprise_patron/patron)
	patron.complain(ENTERPRISE_PATRON_LINE_NO_BAR)
	if(!patron.leaving)
		patron.next_goal()

/datum/ai_planning_subtree/enterprise_patron/find_table
	goal = ENTERPRISE_PATRON_GOAL_TABLE

/datum/ai_planning_subtree/enterprise_patron/find_table/find_target(mob/living/simple_animal/enterprise_patron/patron)
	var/datum/enterprise/house = patron.enterprise
	for(var/attempt in 1 to ENTERPRISE_PATRON_SEAT_TRIES)
		if(patron.table_set)
			break
		var/datum/enterprise_seating/free_set = house.find_seating(FALSE, house.get_claimed_seats(patron), patron, patron.slip_stay > 0)
		if(!free_set || patron.get_goal() != goal)
			return null
		patron.take_seat(free_set)
	return patron.claim_seat(patron.table_set?.get_free_chair(house.get_claimed_seats(patron), patron))

/datum/ai_planning_subtree/enterprise_patron/find_table/nothing_found(mob/living/simple_animal/enterprise_patron/patron)
	if(!patron.slip_stay)
		patron.complain(ENTERPRISE_PATRON_LINE_NO_TABLE)
	if(!patron.leaving)
		patron.next_goal()

/datum/ai_planning_subtree/enterprise_patron/find_room
	goal = ENTERPRISE_PATRON_GOAL_ROOM

/datum/ai_planning_subtree/enterprise_patron/find_room/find_target(mob/living/simple_animal/enterprise_patron/patron)
	var/datum/enterprise_room/free_room = patron.lodging || patron.enterprise.find_free_room()
	if(!free_room || (free_room != patron.lodging && !patron.take_room(free_room)))
		return null
	var/list/claimed = patron.enterprise.get_claimed_seats(patron)
	for(var/obj/structure/bed/bed as anything in free_room.get_interior(/obj/structure/bed))
		if(!(bed in claimed) && !patron.seat_blocked(bed))
			return patron.claim_seat(bed)
	patron.claim_seat(null)
	for(var/turf/open/floor in free_room.turfs)
		if(!floor.is_blocked_turf(TRUE))
			return floor
	return null

/datum/ai_planning_subtree/enterprise_patron/find_room/nothing_found(mob/living/simple_animal/enterprise_patron/patron)
	patron.complain(ENTERPRISE_PATRON_LINE_NO_ROOM)
	if(!patron.leaving)
		patron.next_goal()

/datum/ai_behavior/enterprise_patron_walk
	required_distance = 0
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/datum/ai_behavior/enterprise_patron_walk/setup(datum/ai_controller/controller, target_key)
	. = ..()
	var/atom/target = controller.blackboard[target_key]
	if(QDELETED(target))
		return FALSE
	controller.movement_path = null
	controller.clear_blackboard_key(BB_FUTURE_MOVEMENT_PATH)
	set_movement_target(controller, target)

/datum/ai_behavior/enterprise_patron_walk/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	. = ..()
	finish_action(controller, TRUE, target_key)

/datum/ai_behavior/enterprise_patron_walk/finish_action(datum/ai_controller/controller, succeeded, target_key)
	. = ..()
	controller.clear_blackboard_key(BB_ENTERPRISE_PATRON_TARGET)
	var/mob/living/simple_animal/enterprise_patron/patron = controller.pawn
	if(!istype(patron) || QDELETED(patron) || patron.goal_stage != ENTERPRISE_PATRON_STAGE_WALK)
		return
	if(succeeded)
		patron.arrive()
	else if(controller.ai_status == AI_STATUS_OFF)
		patron.goal_stage = ENTERPRISE_PATRON_STAGE_SEEK
	else
		patron.give_up()

/datum/ai_behavior/enterprise_patron_walk/out
	required_distance = 1
