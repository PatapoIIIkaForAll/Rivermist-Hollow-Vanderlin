/**
 * Find a compatible, living partner, if we're also alone.
 */
/datum/ai_behavior/find_partner
	/// Range to look.
	var/range = 7
	/// Maximum number of children
	var/max_children = 3
	/// How many living animals of his kind, grown and young, a level may hold before a male stops looking
	var/max_herd = 200

/datum/ai_behavior/find_partner/perform(seconds_per_tick, datum/ai_controller/controller, target_key, partner_types_key, child_types_key)
	. = ..()
	var/custom_max_children = controller.blackboard[BB_MAX_CHILDREN]
	if(!isnull(custom_max_children))
		max_children = custom_max_children
	var/mob/pawn_mob = controller.pawn
	var/list/partner_types = controller.blackboard[partner_types_key]
	var/list/child_types = controller.blackboard[child_types_key]
	var/mob/living/living_pawn = controller.pawn

	var/children = 0
	var/mob/living/partner
	for(var/mob/living/other in oview(range, pawn_mob))

		if(children >= max_children)
			finish_action(controller, FALSE)
			return

		if(other.stat != CONSCIOUS) //Check if it's conscious FIRST.
			continue

		if(is_type_in_list(other, child_types)) //Check for children SECOND.
			children++
			continue

		// Males carry no list of young, so young are also known by what they grow into.
		if(isanimal(other))
			var/mob/living/simple_animal/possible_young = other
			if(is_path_in_list(possible_young.adult_growth, partner_types))
				children++
				continue

		// Keep counting young after a partner is found: she may stand closer than they do.
		if(partner)
			continue

		if(!is_type_in_list(other, partner_types) || !HAS_TRAIT(other, TRAIT_MOB_BREEDER))
			continue

		if(other.ckey)
			continue

		if(!other.ai_controller?.blackboard[BB_BREED_READY])
			continue

		if(isanimal(other))
			var/mob/living/simple_animal/other_animal = other
			if(SEND_SIGNAL(other_animal, COMSIG_MOB_RETURN_HUNGER) < 25)
				continue

		if(other.gender != living_pawn.gender && !(other.flags_1 & HOLOGRAM_1)) //Better safe than sorry ;_;
			partner = other

	if(!partner || children >= max_children || herd_is_full(living_pawn, partner_types))
		finish_action(controller, FALSE)
		return

	controller.set_blackboard_key(target_key, partner)
	finish_action(controller, TRUE)

/// Whether the pawn's level already holds as many animals of his kind as it may. Walks every mob on the level, so ask it last.
/datum/ai_behavior/find_partner/proc/herd_is_full(mob/living/pawn, list/partner_types)
	var/turf/pawn_turf = get_turf(pawn)
	if(!pawn_turf)
		return FALSE
	var/herd = 0
	for(var/mob/living/simple_animal/animal in SSmobs.mobs_by_zlevel[pawn_turf.z])
		if(animal.stat == DEAD)
			continue
		if(!is_type_in_list(animal, partner_types) && !is_path_in_list(animal.adult_growth, partner_types))
			continue
		herd++
		if(herd >= max_herd)
			return TRUE
	return FALSE


/**
 * Reproduce.
 */
/datum/ai_behavior/make_babies
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH

/datum/ai_behavior/make_babies/setup(datum/ai_controller/controller, target_key, child_types_key)
	. = ..()
	var/atom/target = controller.blackboard[target_key]
	if(!target)
		return FALSE
	set_movement_target(controller, target)

/datum/ai_behavior/make_babies/perform(seconds_per_tick, datum/ai_controller/controller, target_key, child_types_key)
	. = ..()
	var/mob/target = controller.blackboard[target_key]
	if(QDELETED(target) || target.stat != CONSCIOUS)
		finish_action(controller, FALSE, target_key)
		return
	var/mob/living/simple_animal/hostile/living_pawn = controller.pawn
	//living_pawn.set_combat_mode(FALSE)
	living_pawn.cmode = FALSE
	living_pawn.AttackingTarget(target)
	finish_action(controller, TRUE, target_key)

/datum/ai_behavior/make_babies/finish_action(datum/ai_controller/controller, succeeded, target_key)
	. = ..()
	controller.clear_blackboard_key(target_key)
	if(!succeeded)
		return
	var/mob/living/living_pawn = controller.pawn
	if(QDELETED(living_pawn)) // pawn can be null at this point
		return
	living_pawn.cmode = initial(living_pawn.cmode)
